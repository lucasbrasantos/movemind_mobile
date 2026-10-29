import '../models/home_models.dart';

abstract final class HomeFormat {
  static String number(num value, {int decimals = 2}) {
    final fixed = value.toStringAsFixed(decimals);
    return (decimals == 0 ? fixed : fixed.replaceFirst(RegExp(r'\.?0+$'), ''))
        .replaceAll('.', ',');
  }

  static String water(num milliliters) => '${number(milliliters / 1000)} L';

  static String sleep(num minutes) {
    final hours = minutes ~/ 60;
    final remainder = minutes - hours * 60;
    if (hours == 0) return '${number(remainder)}min';
    if (remainder == 0) return '${hours}h';
    return '${hours}h ${number(remainder)}min';
  }

  static String percentage(num value) => '${number(value, decimals: 1)}%';

  static String shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  static String weekday(DateTime date) => const [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ][date.weekday - 1];

  static String date(DateTime date) => today(date).replaceFirst('Hoje, ', '');

  static String grouped(num value, {int decimals = 2}) {
    final parts = number(value, decimals: decimals).split(',');
    final integer = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return parts.length > 1 ? '$integer,${parts[1]}' : integer;
  }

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
        GoalPeriodicity.mixed => 'Meta mista',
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
