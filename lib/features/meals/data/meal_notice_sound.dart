import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('com.movemind.app.movemind/notifications');

Future<void> playMealNoticeSound() async {
  if (kIsWeb) return;
  try {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        await _channel.invokeMethod<void>('playMealNoticeSound');
      case TargetPlatform.iOS:
        await SystemSound.play(SystemSoundType.click);
      default:
        await SystemSound.play(SystemSoundType.alert);
    }
  } on PlatformException {
    // O aviso visual continua disponível se o áudio do aparelho falhar.
  } on MissingPluginException {
    // A ponte nativa do Android pode estar ausente em testes Flutter.
  }
}
