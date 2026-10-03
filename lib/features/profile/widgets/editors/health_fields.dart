import 'package:flutter/material.dart';
import '../../../../app/theme/app_tokens.dart';
import 'editor_feature_surface.dart';

/// Common controls; callers own the draft, validation and persistence.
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
              _field(weight, 'Peso (kg)', hint: 'Ex.: 72,0', numeric: true),
              _field(height, 'Altura (cm)', hint: 'Ex.: 175', numeric: true),
            ];
            final minWidth =
                editorTextWidth(
                  context,
                  'Altura (cm)',
                  theme.textTheme.bodyLarge!,
                ) +
                AppSpacing.lg * 2;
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
        const SizedBox(height: AppSpacing.lg),
        _field(
          objective,
          'Objetivo principal',
          hint: 'Ex.: cuidar da minha rotina',
          maxLength: 255,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Preferências de uso', style: theme.textTheme.titleMedium),
        Text(
          'Guardadas para personalização futura.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        UsagePreferenceSelection(
          selectedPreferences: usagePreferences,
          onChanged: enabled ? onPreferencesChanged : (_) {},
        ),
        if (preferencesText != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _field(
            preferencesText!,
            'Preferências em texto (opcional)',
            maxLines: 3,
            maxLength: 512,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        _field(
          notes,
          'Algo mais que devemos considerar? (opcional)',
          hint: 'Compartilhe apenas se desejar',
          maxLines: 3,
          maxLength: 512,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Use apenas o que se sentir confortável em compartilhar.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool numeric = false,
    int maxLines = 1,
    int? maxLength,
  }) => TextField(
    controller: controller,
    enabled: enabled,
    onChanged: (_) => onChanged(),
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : maxLines > 1
        ? TextInputType.multiline
        : TextInputType.text,
    maxLines: maxLines,
    maxLength: maxLength,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
    ),
  );
}

class UsagePreferenceSelection extends StatelessWidget {
  const UsagePreferenceSelection({
    super.key,
    required this.selectedPreferences,
    required this.onChanged,
  });
  final Set<String> selectedPreferences;
  final ValueChanged<Set<String>> onChanged;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final pref in const [
            ('lembretes_discretos', 'Lembretes discretos'),
            ('registros_rapidos', 'Registros rápidos'),
            ('ritmo_livre', 'Ritmo livre'),
            ('foco_matinal', 'Foco matinal'),
          ])
            _chip(
              context,
              theme,
              scheme,
              pref.$1,
              pref.$2,
              constraints.maxWidth,
            ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    String id,
    String label,
    double maxWidth,
  ) {
    final selected = selectedPreferences.contains(id);
    final labelStyle = theme.textTheme.labelMedium!;
    const indicatorSize = 16.0;
    const contentInsets = indicatorSize + AppSpacing.xs * 3;
    final constrainLabel =
        editorTextWidth(context, label, labelStyle) + contentInsets > maxWidth;
    final labelWidget = Text(
      label,
      style: labelStyle,
      softWrap: constrainLabel,
    );
    void togglePreference() {
      final next = {...selectedPreferences};
      selected ? next.remove(id) : next.add(id);
      onChanged(next);
    }

    return Semantics(
      key: ValueKey('preference.$id'),
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: togglePreference,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.12)
            : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: 0.55)
                : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: togglePreference,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: minimumTouchTarget,
              minWidth: minimumTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: indicatorSize,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (constrainLabel)
                    Flexible(fit: FlexFit.loose, child: labelWidget)
                  else
                    labelWidget,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
