import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/home_models.dart';
import 'home_format.dart';

Color homeHabitColor(ThemeData theme, HomeHabit habit) {
  final colors = theme.extension<AppFeatureColors>();
  return switch (habit) {
    HomeHabit.water => colors?.water ?? theme.colorScheme.tertiary,
    HomeHabit.sleep => colors?.sleep ?? theme.colorScheme.primary,
  };
}

IconData homeHabitIcon(HomeHabit habit) => switch (habit) {
  HomeHabit.water => Icons.water_drop_outlined,
  HomeHabit.sleep => Icons.bedtime_outlined,
};

String homeHabitLabel(HomeHabit habit) => switch (habit) {
  HomeHabit.water => 'Hidratação',
  HomeHabit.sleep => 'Sono',
};

double _textWidth(BuildContext context, String text, TextStyle? style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: MediaQuery.boldTextOf(context)
          ? style?.copyWith(fontWeight: FontWeight.bold)
          : style,
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

class HomeCard extends StatelessWidget {
  const HomeCard({
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class HomeBadge extends StatelessWidget {
  const HomeBadge({required this.label, this.color, super.key});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = color ?? scheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: foreground,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class HomeHero extends StatelessWidget {
  const HomeHero({required this.empty, required this.onSummary, super.key});
  final bool empty;
  final VoidCallback onSummary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final surface = scheme.surfaceContainerLow;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.hero),
      child: ColoredBox(
        color: surface,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: Image.asset(
                AppImages.homeHero,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surface.withValues(alpha: 0.05),
                      surface.withValues(alpha: 0.18),
                      surface.withValues(alpha: 0.96),
                      surface,
                    ],
                    stops: const [0, 0.25, 0.65, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 110),
                  Text(
                    empty
                        ? 'Seu dia começa com um registro.'
                        : 'Seu ritmo começa agora',
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    empty
                        ? 'Suas metas, no seu ritmo.'
                        : 'Seus registros e metas de hoje.',
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: onSummary,
                      child: const Wrap(
                        spacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.center,
                        children: [
                          Text('Ver resumo de hoje'),
                          Icon(Icons.arrow_downward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: AppSpacing.lg,
              right: AppSpacing.lg,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text('No seu ritmo'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeQuickCards extends StatelessWidget {
  const HomeQuickCards({
    required this.data,
    required this.onHabit,
    required this.onUnavailable,
    this.onMeal,
    super.key,
  });
  final HomeData data;
  final ValueChanged<HomeHabit> onHabit;
  final ValueChanged<String> onUnavailable;
  final VoidCallback? onMeal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final children = <Widget>[
      for (final habit in data.priorities.visibleHabits)
        _HabitCard(habit: habit, data: data, onTap: () => onHabit(habit)),
      _PendingCard(
        label: 'Refeição',
        icon: Icons.restaurant_outlined,
        onTap: onMeal ?? () => onUnavailable('Refeições'),
      ),
      _PendingCard(
        label: 'Mais',
        icon: Icons.grid_view_rounded,
        onTap: () => onUnavailable('Mais opções'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.priorities.usesSuggestions) ...[
          HomeCard(
            color: scheme.surfaceContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sugestões para começar', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Ainda sem prioridades definidas. Veja os resumos de Água e Sono como sugestões.',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        Semantics(
          header: true,
          child: Text('Seu dia em foco', style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            // Inclui o texto real, a escala do aparelho e os insets do card.
            // Quando não cabe, uma coluna evita fragmentar rótulos e valores.
            final contentWidth = [
              _textWidth(context, 'Hidratação', textTheme.titleMedium),
              _textWidth(context, 'Ver resumo', textTheme.labelLarge),
              _textWidth(context, 'Refeição', textTheme.titleMedium),
              _textWidth(
                    context,
                    data.priorities.usesSuggestions ? 'Sugestão' : 'Prioridade',
                    textTheme.labelLarge?.copyWith(fontSize: 14),
                  ) +
                  AppSpacing.lg,
              for (final habit in data.priorities.visibleHabits)
                _textWidth(
                  context,
                  habit == HomeHabit.water
                      ? HomeFormat.water(data.water!.consumedMl)
                      : HomeFormat.sleep(data.sleep!.totalMinutes),
                  textTheme.titleLarge,
                ),
            ].reduce(math.max);
            final minCardWidth = contentWidth + AppSpacing.lg * 2;
            final columns =
                (constraints.maxWidth - AppSpacing.lg) / 2 >= minCardWidth
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - AppSpacing.lg * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.lg,
              children: [
                for (final child in children)
                  SizedBox(width: width, child: child),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.data,
    required this.onTap,
  });
  final HomeHabit habit;
  final HomeData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final color = homeHabitColor(theme, habit);
    final count = habit == HomeHabit.water
        ? data.water!.recordCount
        : data.sleep!.recordCount;
    final value = habit == HomeHabit.water
        ? HomeFormat.water(data.water!.consumedMl)
        : HomeFormat.sleep(data.sleep!.totalMinutes);
    return HomeCard(
      key: Key('home.quick.${habit.apiType}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 140),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(homeHabitIcon(habit), color: color, size: 28),
            const SizedBox(height: AppSpacing.md),
            HomeBadge(
              label: data.priorities.usesSuggestions
                  ? 'Sugestão'
                  : 'Prioridade',
              color: color,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(homeHabitLabel(habit), style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              count == 0 ? 'Sem registros hoje' : value,
              style: count == 0 ? textTheme.bodyMedium : textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Ver resumo',
              style: textTheme.labelLarge?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Semantics(
      label: label,
      button: true,
      child: HomeCard(
        key: Key('home.pending.$label'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: scheme.onSurfaceVariant, size: 28),
              const SizedBox(height: AppSpacing.md),
              Text(label, style: textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeContextCard extends StatelessWidget {
  const HomeContextCard({
    required this.habit,
    required this.onSummary,
    super.key,
  });
  final HomeHabit habit;
  final VoidCallback onSummary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final color = homeHabitColor(theme, habit);
    final photo = Image.asset(
      habit == HomeHabit.water
          ? AppImages.drinkingWaterAlternate
          : AppImages.sleeping,
      fit: BoxFit.cover,
      cacheWidth:
          (MediaQuery.sizeOf(context).width *
                  MediaQuery.devicePixelRatioOf(context))
              .round(),
      excludeFromSemantics: true,
    );
    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NO SEU RITMO',
            style: textTheme.labelLarge?.copyWith(color: color),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            habit == HomeHabit.water
                ? 'Acompanhe sua hidratação'
                : 'Dê espaço ao seu descanso',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Um olhar para seus registros ajuda a acompanhar sua rotina.',
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: onSummary,
            child: const Text('Consultar resumo'),
          ),
        ],
      ),
    );
    return HomeCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minTextWidth = MediaQuery.textScalerOf(context).scale(220);
          final stacked =
              constraints.maxWidth - 88 - AppSpacing.lg * 2 < minTextWidth;
          return stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 160, child: photo),
                    content,
                  ],
                )
              : Row(
                  children: [
                    SizedBox(width: 88, height: 200, child: photo),
                    Expanded(child: content),
                  ],
                );
        },
      ),
    );
  }
}

class HomeInsightCard extends StatelessWidget {
  const HomeInsightCard({required this.onUnavailable, super.key});
  final VoidCallback onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return HomeCard(
      color: scheme.surfaceContainer,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.1,
              child: Image.asset(
                AppImages.waterMoleculeFull,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HomeBadge(label: 'Rotina'),
                const SizedBox(height: AppSpacing.lg),
                Text('Um passo de cada vez', style: textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                const Text('Acompanhe seus registros, um dia de cada vez.'),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: onUnavailable,
                  child: const Text('Ver insights'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
