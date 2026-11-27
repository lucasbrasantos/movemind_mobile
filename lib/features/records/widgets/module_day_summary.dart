import 'package:flutter/material.dart';
import '../../home/widgets/home_habit_cards.dart';
import '../../meals/widgets/meal_home_summary.dart';
import '../models/record_models.dart';
import '../providers/records_store.dart';

class ModuleDaySummary extends StatelessWidget {
  const ModuleDaySummary({
    required this.habit,
    required this.feed,
    required this.onRetry,
    super.key,
  });
  final RecordHabit habit;
  final RecordsFeed feed;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    if (feed.range.start != feed.range.end) return const SizedBox.shrink();
    return switch (habit) {
      RecordHabit.water => HomeWaterCard(
        scope: 'module',
        showRegister: false,
        summary: feed.water,
        date: feed.range.start,
        loading: feed.dayLoading,
        updating: feed.dayLoading,
        error: feed.dayError,
        onRetry: onRetry,
        onRegister: () {},
      ),
      RecordHabit.sleep => HomeSleepCard(
        scope: 'module',
        byWakeDate: feed.byWakeDate,
        showRegister: false,
        summary: feed.sleep,
        date: feed.range.start,
        loading: feed.dayLoading,
        updating: feed.dayLoading,
        error: feed.dayError,
        onRetry: onRetry,
        onRegister: () {},
      ),
      RecordHabit.meal => MealHomeSummary(
        scope: 'module',
        showRegister: false,
        data: feed.nutrition,
        loading: feed.dayLoading,
        updating: feed.dayLoading,
        error: feed.dayError,
        onRetry: onRetry,
        onRegister: () {},
      ),
    };
  }
}
