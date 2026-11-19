import 'package:flutter/material.dart';

import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/tonal_card.dart';
import '../../auth/models/user_model.dart';
import '../models/profile_models.dart';

/// Apenas formatação de valores da API; não calcula metas ou suas vigências.
abstract final class ProfileFormat {
  static String number(double value) =>
      value.toString().replaceFirst(RegExp(r'\.0$'), '').replaceFirst('.', ',');

  static String unit(String unit) => switch (unit) {
    'litros' => 'L',
    'mililitros' => 'mL',
    'horas' => 'h',
    'minutos' => 'min',
    _ => unit,
  };

  static String value(ProfileGoal goal) =>
      '${number(goal.target)} ${unit(goal.unit)}';

  static String periodicity(ProfileGoal goal) =>
      goal.periodicity == 1 ? 'Diária' : 'Semanal';

  static String date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String validity(ProfileGoal goal) => goal.end == null
      ? 'Desde ${date(goal.start)} · sem data final'
      : '${date(goal.start)} a ${date(goal.end!)}';
}

class ProfileIdentity extends StatelessWidget {
  const ProfileIdentity({
    required this.user,
    required this.onHealth,
    super.key,
  });

  final UserModel user;
  final VoidCallback onHealth;

  String get _initials {
    final words = user.displayName.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return '?';
    return words.length == 1
        ? words.first.characters.first.toUpperCase()
        : '${words.first.characters.first}${words.last.characters.first}'
              .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = scheme.tertiary;
    final name = user.displayName.trim();
    return TonalCard(
      key: const Key('profile.identity'),
      accent: scheme.primary,
      color: scheme.surfaceContainer,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: 0.12),
                  border: Border.all(
                    color: scheme.primary.withValues(alpha: 0.2),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.11),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Text(
                  _initials,
                  textScaler: TextScaler.noScaling,
                  style: textTheme.headlineLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            name.isEmpty ? 'Sua conta' : name,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: TextButton.icon(
              key: const Key('profile.identity.health'),
              onPressed: onHealth,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Dados de saúde', textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileHealthStatus extends StatelessWidget {
  const ProfileHealthStatus({
    required this.exists,
    required this.onHealth,
    super.key,
  });

  final bool exists;
  final VoidCallback onHealth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent = scheme.tertiary;
    return TonalCard(
      key: const Key('profile.health.status'),
      onTap: onHealth,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TonalIcon(
            icon: exists
                ? Icons.check_circle_outline_rounded
                : Icons.person_outline_rounded,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dados de saúde', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  exists
                      ? 'Dados de saúde cadastrados'
                      : 'Dados de saúde ainda não preenchidos',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  exists ? 'Revisar dados' : 'Preencher dados',
                  style: textTheme.labelLarge?.copyWith(color: scheme.primary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ],
      ),
    );
  }
}

class ProfileGoalsOverview extends StatelessWidget {
  const ProfileGoalsOverview({
    required this.goals,
    required this.onGoals,
    super.key,
  });

  final ProfileGoals goals;
  final ValueChanged<String?> onGoals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Seu ponto de partida', style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('profile.goals.edit'),
            onPressed: () => onGoals(null),
            icon: const Icon(Icons.tune_rounded, size: 20),
            label: const Text('Ajustar metas'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                constraints.maxWidth >= 320 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 18
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final habit in ['agua', 'sono'])
                  SizedBox(
                    width: width,
                    child: _GoalCard(
                      habit: habit,
                      goal: goals.activeFor(habit),
                      onTap: () => onGoals(habit),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        _NutritionGoalsCard(goals: goals, onTap: () => onGoals('alimentacao')),
        if (goals.scheduled.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text('Metas agendadas', style: textTheme.titleMedium),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final goal in goals.scheduled) ...[
            _ScheduledGoal(goal: goal, onTap: () => onGoals(goal.habit)),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

class _NutritionGoalsCard extends StatelessWidget {
  const _NutritionGoalsCard({required this.goals, required this.onTap});
  final ProfileGoals goals;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.extension<AppFeatureColors>()!.meal;
    final current = goals.nutrition?.current;
    final scheduled = goals.nutrition?.scheduled;
    return TonalCard(
      key: const Key('profile.goal.alimentacao'),
      accent: accent,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TonalIcon(icon: Icons.restaurant_outlined, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Metas de alimentação',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  current?.hasTargets == true
                      ? '${current!.targetCount} ${current.targetCount == 1 ? 'alvo diário definido' : 'alvos diários definidos'}'
                      : 'Calorias e nutrientes · opcionais',
                  style: theme.textTheme.bodyMedium,
                ),
                if (scheduled != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Agendamento para ${ProfileFormat.date(scheduled.start)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  current?.hasTargets == true
                      ? 'Ajustar metas'
                      : 'Definir metas',
                  style: theme.textTheme.labelLarge?.copyWith(color: accent),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.habit,
    required this.goal,
    required this.onTap,
  });

  final String habit;
  final ProfileGoal? goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent =
        theme.extension<AppFeatureColors>()?.forType(habit) ?? scheme.primary;
    final label = habit == 'agua' ? 'Meta de água' : 'Meta de sono';
    return TonalCard(
      key: Key('profile.goal.$habit'),
      onTap: onTap,
      accent: accent,
      color: scheme.surfaceContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TonalIcon(
            icon: habit == 'agua'
                ? Icons.water_drop_outlined
                : Icons.bedtime_outlined,
            color: accent,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(label, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (goal != null) ...[
            Text(ProfileFormat.value(goal!), style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Vigente · ${ProfileFormat.periodicity(goal!)}',
              style: textTheme.labelLarge?.copyWith(color: accent),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(ProfileFormat.validity(goal!), style: textTheme.bodySmall),
          ] else ...[
            Text('Ainda sem meta vigente', style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Definir meta',
              style: textTheme.labelLarge?.copyWith(color: accent),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduledGoal extends StatelessWidget {
  const _ScheduledGoal({required this.goal, required this.onTap});

  final ProfileGoal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent =
        theme.extension<AppFeatureColors>()?.forType(goal.habit) ??
        scheme.primary;
    return TonalCard(
      key: Key('profile.goal.scheduled.${goal.id}'),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TonalIcon(icon: Icons.event_outlined, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.habit == 'agua' ? 'Água · Agendada' : 'Sono · Agendada',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${ProfileFormat.value(goal)} · ${ProfileFormat.periodicity(goal)}',
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  goal.end == null
                      ? 'A partir de ${ProfileFormat.date(goal.start)} · sem data final'
                      : '${ProfileFormat.date(goal.start)} a ${ProfileFormat.date(goal.end!)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ],
      ),
    );
  }
}

class ProfileEditorial extends StatelessWidget {
  const ProfileEditorial({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final accent =
        theme.extension<AppFeatureColors>()?.editorial ?? scheme.tertiary;
    return TonalCard(
      accent: accent,
      color: scheme.surfaceContainer,
      glow: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TonalIcon(icon: Icons.all_inclusive_rounded, color: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Constância no seu tempo',
                  style: textTheme.titleSmall?.copyWith(color: accent),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Sua rotina se constrói um dia por vez, respeitando seu ritmo e suas pausas.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileAdjustments extends StatelessWidget {
  const ProfileAdjustments({
    required this.onHealth,
    required this.onPriorities,
    required this.onGoals,
    required this.onSettings,
    super.key,
  });

  final VoidCallback onHealth;
  final VoidCallback onPriorities;
  final VoidCallback onGoals;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final colors = theme.extension<AppFeatureColors>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text('Preferências e ajustes', style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.lg),
        TonalCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _AdjustmentRow(
                label: 'Dados de saúde e preferências',
                icon: Icons.tune_rounded,
                color: scheme.primary,
                onTap: onHealth,
                action: 'health',
              ),
              _AdjustmentRow(
                label: 'Prioridades',
                icon: Icons.flag_outlined,
                color: scheme.tertiary,
                onTap: onPriorities,
                action: 'priorities',
              ),
              _AdjustmentRow(
                label: 'Metas',
                icon: Icons.track_changes_rounded,
                color: colors?.sleep ?? scheme.primary,
                onTap: onGoals,
                action: 'goals',
              ),
              _AdjustmentRow(
                label: 'Configurações',
                icon: Icons.settings_outlined,
                color: colors?.editorial ?? scheme.tertiary,
                onTap: onSettings,
                action: 'settings',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.action,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        key: Key('profile.adjust.$action'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              TonalIcon(icon: icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(label, style: textTheme.bodyLarge)),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
