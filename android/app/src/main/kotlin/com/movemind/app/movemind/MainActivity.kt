package com.movemind.app.movemind

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private companion object {
        const val REMINDER_CHANNEL = "movemind_reminders"
        const val SOUND_CHANNEL = "com.movemind.app.movemind/notifications"
    }

    private val notificationAudio = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()
    private var foregroundRingtone: Ringtone? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                REMINDER_CHANNEL,
                "Lembretes do MoveMind",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION), notificationAudio)
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "playForegroundSound" || call.method == "playMealNoticeSound") {
                    try {
                        playForegroundSound(useReminderChannel = call.method == "playForegroundSound")
                        result.success(null)
                    } catch (_: RuntimeException) {
                        result.error("notification_sound_unavailable", null, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun playForegroundSound(useReminderChannel: Boolean) {
        val notifications = getSystemService(NotificationManager::class.java)
        val audio = getSystemService(AudioManager::class.java)
        if ((useReminderChannel && !notifications.areNotificationsEnabled()) ||
            audio.ringerMode != AudioManager.RINGER_MODE_NORMAL ||
            audio.getStreamVolume(AudioManager.STREAM_NOTIFICATION) == 0
        ) {
            return
        }

        val sound = if (useReminderChannel && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = notifications.getNotificationChannel(REMINDER_CHANNEL) ?: return
            if (channel.importance < NotificationManager.IMPORTANCE_DEFAULT) return
            val filter = notifications.currentInterruptionFilter
            if (filter != NotificationManager.INTERRUPTION_FILTER_ALL &&
                !(filter == NotificationManager.INTERRUPTION_FILTER_PRIORITY && channel.canBypassDnd())
            ) {
                return
            }
            channel.sound ?: return
        } else {
            if (notifications.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) return
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
        val defaultType = RingtoneManager.getDefaultType(sound)
        val ringtoneUri = if (defaultType >= 0) {
            RingtoneManager.getActualDefaultRingtoneUri(this, defaultType) ?: return
        } else {
            sound
        }
        val ringtone = RingtoneManager.getRingtone(this, ringtoneUri) ?: return
        foregroundRingtone?.stop()
        ringtone.audioAttributes = notificationAudio
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) ringtone.isLooping = false
        foregroundRingtone = ringtone
        ringtone.play()
    }

    override fun onDestroy() {
        foregroundRingtone?.stop()
        super.onDestroy()
    }
}
