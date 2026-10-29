import 'package:flutter/material.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_feature_colors.dart';
import 'editor_feature_surface.dart';

class PrioritySelection extends StatelessWidget {
  const PrioritySelection({
    super.key,
    required this.selectedTypes,
    required this.onChanged,
  });
  final Set<String> selectedTypes;
  final ValueChanged<Set<String>> onChanged;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final features = theme.extension<AppFeatureColors>()!;
    return Column(
      children: [
        for (final option in const [
          (
            'agua',
            'Hidratação',
            'Equilíbrio e fluidez',
            Icons.water_drop_outlined,
          ),
          ('sono', 'Sono', 'Descanso e recuperação', Icons.nightlight_outlined),
          (
            'alimentacao',
            'Alimentação',
            'Nutrição no seu ritmo',
            Icons.restaurant_outlined,
          ),
        ]) ...[
          _card(
            context,
            theme,
            scheme,
            features.forType(option.$1),
            option.$1,
            option.$2,
            option.$3,
            option.$4,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Widget _card(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    Color color,
    String type,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final selected = selectedTypes.contains(type);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, ${selected ? 'selecionado' : 'não selecionado'}',
      child: EditorFeatureSurface(
        accent: color,
        active: selected,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              final next = {...selectedTypes};
              selected ? next.remove(type) : next.add(type);
              onChanged(next);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final separateSubtitle =
                      editorTextWidth(
                        context,
                        subtitle,
                        theme.textTheme.bodySmall!,
                      ) >
                      constraints.maxWidth - 40 - 28 - AppSpacing.lg;
                  final subtitleWidget = Text(
                    subtitle,
                    style: theme.textTheme.bodySmall,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(
                                AppRadii.control,
                              ),
                            ),
                            child: Icon(icon, color: color, size: 22),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: theme.textTheme.titleMedium),
                                if (!separateSubtitle) subtitleWidget,
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? color
                                  : scheme.surfaceContainerHigh,
                              border: Border.all(
                                color: selected ? color : scheme.outline,
                              ),
                            ),
                            child: Icon(
                              selected
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              size: 18,
                              color: selected
                                  ? scheme.surface
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (separateSubtitle) ...[
                        const SizedBox(height: AppSpacing.sm),
                        subtitleWidget,
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
