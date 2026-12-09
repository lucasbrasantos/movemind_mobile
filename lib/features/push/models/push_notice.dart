import 'package:firebase_messaging/firebase_messaging.dart';

enum PushDestination {
  water,
  sleep,
  food,
  mealReady,
  medication,
  custom,
  test,
  general,
}

PushDestination pushDestination(Object? type) => switch (type) {
  'water_reminder' => PushDestination.water,
  'sleep_reminder' => PushDestination.sleep,
  'food_reminder' => PushDestination.food,
  'meal_analysis_ready' => PushDestination.mealReady,
  'medication_reminder' => PushDestination.medication,
  'custom_reminder' => PushDestination.custom,
  'push_test' => PushDestination.test,
  _ => PushDestination.general,
};

class PushNotice {
  const PushNotice({
    required this.userId,
    required this.destination,
    this.messageId,
    this.notificationId,
    this.title,
    this.body,
    this.sentAt,
  });

  final int userId;
  final PushDestination destination;
  final String? messageId, title, body;
  final int? notificationId;
  final DateTime? sentAt;

  static PushNotice? fromMessage(RemoteMessage message) {
    final data = message.data;
    if (data.containsKey('route') || data.containsKey('arguments')) return null;
    final recipient = data['usuarioId'];
    final userId = recipient is String ? int.tryParse(recipient) : null;
    final destination = pushDestination(data['type']);
    if (userId == null ||
        userId <= 0 ||
        destination == PushDestination.general) {
      return null;
    }
    final rawId = data['notificacaoId'];
    final id = rawId is String ? int.tryParse(rawId) : null;
    return PushNotice(
      userId: userId,
      destination: destination,
      messageId: message.messageId,
      notificationId: id != null && id > 0 ? id : null,
      title: message.notification?.title,
      body: message.notification?.body,
      sentAt: message.sentTime?.toLocal(),
    );
  }
}
