import '../models/home_models.dart';

abstract final class HomeFormat {
  static String number(num value, {int decimals = 2}) => value
      .toStringAsFixed(decimals)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', ',');

  static String water(num milliliters) => '${number(milliliters / 1000)} L';

  static String sleep(num minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes - hours * 60;
    if (hours == 0) return '${number(remainder)} min';
    if (remainder == 0) return '$hours h';
    return '$hours h ${number(remainder)} min';
  }

  static String percentage(num value) => '${number(value, decimals: 1)}%';

  static String shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  static String today(DateTime date) {
    const months = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    return 'Hoje, ${date.day} de ${months[date.month - 1]}';
  }

  static String goalLabel(HomeGoalPeriod period) =>
      switch (period.periodicity) {
        GoalPeriodicity.daily => 'Meta diária',
        GoalPeriodicity.weekly => 'Meta semanal',
        GoalPeriodicity.mixed => 'Meta do período',
      };

  static String goalDates(HomeGoalPeriod period) => period.start == period.end
      ? shortDate(period.start)
      : '${shortDate(period.start)} a ${shortDate(period.end)}';

  static String goalSource(HomeGoalPeriod period) =>
      period.configuredGoal && period.defaultGoalApplied
      ? 'Meta com referência padrão'
      : period.defaultGoalApplied
      ? 'Referência padrão'
      : period.configuredGoal
      ? 'Meta configurada'
      : 'Meta informada';
}
