import 'package:flutter/material.dart';
import '../../../../app/app_images.dart';
import '../../../../app/theme/app_feature_colors.dart';
import '../../../../app/theme/app_tokens.dart';
import 'editor_feature_surface.dart';

/// Callers retain their own draft, validation and persistence.
class HealthFields extends StatelessWidget {
  const HealthFields({
    super.key,
    required this.weight,
    required this.height,
    required this.objective,
    required this.notes,
    required this.usagePreferences,
    required this.onChanged,
    required this.onPreferencesChanged,
    this.enabled = true,
    this.preferencesText,
  });
  final TextEditingController weight, height, objective, notes;
  final TextEditingController? preferencesText;
  final Set<String> usagePreferences;
  final VoidCallback onChanged;
  final ValueChanged<Set<String>> onPreferencesChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final fields = [
              _number(
                weight,
                'Peso (kg)',
                'Ex.: 72,0',
                Icons.monitor_weight_outlined,
              ),
              _number(height, 'Altura (cm)', 'Ex.: 175', Icons.height_rounded),
            ];
            final minWidth =
                editorTextWidth(
                  context,
                  'Altura (cm)',
                  theme.textTheme.bodyLarge!,
                ) +
                AppSpacing.lg * 2 +
                minimumTouchTarget;
            return (constraints.maxWidth - AppSpacing.md) / 2 >= minWidth
                ? Row(
                    children: [
                      Expanded(child: fields[0]),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: fields[1]),
                    ],
                  )
                : Column(
                    children: [
                      fields[0],
                      const SizedBox(height: AppSpacing.lg),
                      fields[1],
                    ],
                  );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Objetivo principal', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Escolha uma ideia ou escreva do seu jeito.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: objective,
          builder: (context, value, _) => Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final suggestion in const [
                'Cuidar da alimentação',
                'Dormir melhor',
                'Beber mais água',
                'Organizar minha rotina',
              ])
                ChoiceChip(
                  label: Text(suggestion),
                  selected: value.text == suggestion,
                  onSelected: !enabled
                      ? null
                      : (_) {
                          FocusManager.instance.primaryFocus?.unfocus();
                          objective.value = TextEditingValue(
                            text: suggestion,
                            selection: TextSelection.collapsed(
                              offset: suggestion.length,
                            ),
                          );
                          onChanged();
                        },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _text(
          objective,
          'Objetivo principal',
          'Escreva seu objetivo',
          maxLength: 255,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Preferências de uso', style: theme.textTheme.titleMedium),
        Text(
          'Guardadas para personalização futura.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        UsagePreferenceSelection(
          selectedPreferences: usagePreferences,
          enabled: enabled,
          onChanged: onPreferencesChanged,
        ),
        if (preferencesText != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Preferências em texto (opcional)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          _text(
            preferencesText!,
            'Preferências em texto',
            'Conte como prefere usar o app',
            lines: 3,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Algo mais que devemos considerar?',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Opcional. Compartilhe apenas o que desejar.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        _text(
          notes,
          'Informações adicionais (opcional)',
          'Você pode contar um pouco mais aqui.',
          lines: 3,
        ),
      ],
    );
  }

  Widget _number(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon,
  ) => TextField(
    controller: controller,
    enabled: enabled,
    onChanged: (_) => onChanged(),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
    ),
  );

  Widget _text(
    TextEditingController controller,
    String label,
    String hint, {
    int lines = 1,
    int maxLength = 512,
  }) => Semantics(
    label: label,
    child: TextField(
      key: ValueKey('health.$label'),
      controller: controller,
      enabled: enabled,
      onChanged: (_) => onChanged(),
      textAlign: TextAlign.start,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: lines > 1 ? TextInputType.multiline : TextInputType.text,
      textInputAction: lines > 1
          ? TextInputAction.newline
          : TextInputAction.done,
      minLines: lines,
      maxLines: lines > 1 ? 6 : 2,
      maxLength: maxLength,
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 2,
        counterText: '',
        contentPadding: const EdgeInsets.all(AppSpacing.lg),
      ),
    ),
  );
}

class UsagePreferenceSelection extends StatelessWidget {
  const UsagePreferenceSelection({
    super.key,
    required this.selectedPreferences,
    required this.onChanged,
    this.enabled = true,
  });
  final Set<String> selectedPreferences;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final items = [
      (
        'lembretes_discretos',
        'Lembretes discretos',
        Icons.notifications_none_rounded,
        AppImages.sleeping,
        colors.sleep,
      ),
      (
        'registros_rapidos',
        'Registros rápidos',
        Icons.bolt_rounded,
        AppImages.healthyFoodPrimary,
        colors.meal,
      ),
      (
        'ritmo_livre',
        'Ritmo livre',
        Icons.spa_outlined,
        AppImages.waterEditorial,
        colors.water,
      ),
      (
        'foco_matinal',
        'Foco matinal',
        Icons.wb_sunny_outlined,
        AppImages.drinkingWaterAlternate,
        colors.meal,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns =
            constraints.maxWidth >= 260 &&
            MediaQuery.textScalerOf(context).scale(14) <= 20;
        final width = twoColumns
            ? (constraints.maxWidth - AppSpacing.md) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Builder(
                  builder: (context) {
                    final selected = selectedPreferences.contains(item.$1);
                    void toggle() {
                      final next = {...selectedPreferences};
                      selected ? next.remove(item.$1) : next.add(item.$1);
                      onChanged(next);
                    }

                    return Semantics(
                      key: ValueKey('preference.${item.$1}'),
                      button: true,
                      selected: selected,
                      enabled: enabled,
                      label: item.$2,
                      onTap: enabled ? toggle : null,
                      excludeSemantics: true,
                      child: Material(
                        color: selected
                            ? item.$5.withValues(alpha: .13)
                            : scheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.control),
                          side: BorderSide(
                            color: selected ? item.$5 : scheme.outlineVariant,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: enabled ? toggle : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: 72,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      item.$4,
                                      fit: BoxFit.cover,
                                      excludeFromSemantics: true,
                                      cacheWidth: 400,
                                    ),
                                    ColoredBox(
                                      color: scheme.scrim.withValues(
                                        alpha: .15,
                                      ),
                                    ),
                                    Positioned(
                                      left: AppSpacing.sm,
                                      top: AppSpacing.sm,
                                      child: CircleAvatar(
                                        radius: 18,
                                        backgroundColor: scheme.surface,
                                        child: Icon(
                                          item.$3,
                                          color: item.$5,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    if (selected)
                                      Positioned(
                                        right: AppSpacing.sm,
                                        top: AppSpacing.sm,
                                        child: CircleAvatar(
                                          radius: 14,
                                          backgroundColor: scheme.surface,
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            color: item.$5,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Text(
                                  item.$2,
                                  style: theme.textTheme.labelLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
