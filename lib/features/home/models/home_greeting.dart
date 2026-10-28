/// Civil Brasília components, matching the app's existing date convention.
abstract final class HomeGreeting {
  static String salutation(DateTime date) => switch (date.hour) {
    >= 5 && < 12 => 'Bom dia',
    >= 12 && < 18 => 'Boa tarde',
    _ => 'Boa noite',
  };
  static String text(DateTime date, String? displayName) {
    final name = displayName?.trim().split(RegExp(r'\s+')).first;
    return name == null || name.isEmpty
        ? '${salutation(date)}!'
        : '${salutation(date)}, $name';
  }

  static DateTime nextBoundary(DateTime now) => switch (now.hour) {
    < 5 => DateTime.utc(now.year, now.month, now.day, 5),
    < 12 => DateTime.utc(now.year, now.month, now.day, 12),
    < 18 => DateTime.utc(now.year, now.month, now.day, 18),
    _ => DateTime.utc(now.year, now.month, now.day + 1, 5),
  };
}
