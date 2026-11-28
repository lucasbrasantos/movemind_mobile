import '../../push/models/push_notice.dart';

const reminderDayLabels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

enum ReminderKind {
  water('agua', 'Água', 'Beber água', PushDestination.water),
  sleep('sono', 'Sono', 'Preparar para dormir', PushDestination.sleep),
  food(
    'alimentacao',
    'Alimentação',
    'Registrar refeição',
    PushDestination.food,
  ),
  custom('personalizado', 'Personalizado', '', PushDestination.custom);

  const ReminderKind(this.key, this.label, this.defaultTitle, this.destination);

  final String key, label, defaultTitle;
  final PushDestination destination;

  static ReminderKind parse(Object? value) =>
      values.firstWhere((kind) => kind.key == value);
}

class ReminderDraft {
  const ReminderDraft({
    required this.kind,
    required this.title,
    required this.message,
    required this.times,
    required this.days,
    required this.onceOn,
    this.creationKey,
  });

  final ReminderKind kind;
  final String title;
  final String? message;
  final List<String> times;
  final List<int> days;
  final DateTime? onceOn;
  final String? creationKey;

  Map<String, Object?> toJson() => {
    'tipo': kind.key,
    'titulo': title,
    'mensagem': message,
    'horarios': times,
    'diasSemana': days,
    'dataUnica': onceOn?.toIso8601String().split('T').first,
    if (creationKey != null) 'chaveCadastro': creationKey,
  };
}

class Reminder {
  Reminder.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      active = json['ativo'] as bool,
      nextAt = _date(json['proximoEnvioEmBrasilia']),
      draft = ReminderDraft(
        kind: ReminderKind.parse(json['tipo']),
        title: json['titulo'] as String,
        message: json['mensagem'] as String?,
        times: List<String>.from(json['horarios'] as List),
        days: List<int>.from(json['diasSemana'] as List),
        onceOn: _date(json['dataUnica']),
      );

  final int id;
  final ReminderDraft draft;
  final bool active;
  final DateTime? nextAt;

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);
}

class ReminderAgenda {
  const ReminderAgenda._(this.paused, this.today, this.reminders);

  ReminderAgenda.fromJson(Map<String, dynamic> json)
    : paused = json['pausados'] as bool,
      today = DateTime.parse(json['hoje'] as String),
      reminders = (json['lembretes'] as List)
          .map((item) => Reminder.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);

  final bool paused;
  final DateTime today;
  final List<Reminder> reminders;

  ReminderAgenda withPause(bool paused) =>
      ReminderAgenda._(paused, today, reminders);

  Reminder? get next {
    if (paused) return null;
    for (final reminder in reminders) {
      if (reminder.nextAt != null) return reminder;
    }
    return null;
  }
}
