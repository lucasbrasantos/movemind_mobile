import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';

Future<void> showHomeUnavailable(
  BuildContext context,
  String feature,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: const Text('Ainda não implementado'),
    content: Text(
      '$feature: esta funcionalidade ainda não foi implementada. Por enquanto, você pode consultar seus resumos na Home.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(dialogContext).pop(),
        child: const Text('Entendi'),
      ),
    ],
  ),
);

// A Home é o único destino real nesta entrega. Perfil abre o modal da sessão;
// os destinos pendentes explicam sua indisponibilidade, sem seleção de abas.
const _navigationLabelSize = 12.0;
const _navigationIconBoxSize = 32.0;

class HomeNavigation extends StatelessWidget {
  const HomeNavigation({
    required this.onHome,
    required this.onProfile,
    required this.onUnavailable,
    super.key,
  });
  final VoidCallback onHome;
  final VoidCallback onProfile;
  final ValueChanged<String> onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const labels = ['Hoje', 'Registros', 'Registrar', 'Insights', 'Perfil'];
    const icons = [
      Icons.calendar_today_rounded,
      Icons.history_rounded,
      Icons.add_rounded,
      Icons.insights_outlined,
      Icons.person_outline_rounded,
    ];
    // Os nomes continuam nos tooltips e na semântica quando não cabem.
    final scaler = MediaQuery.textScalerOf(context);
    final baseLabelStyle = theme.textTheme.labelLarge?.copyWith(
      fontSize: _navigationLabelSize,
      height: 1.3,
    );
    final labelStyle = MediaQuery.boldTextOf(context)
        ? baseLabelStyle?.copyWith(fontWeight: FontWeight.bold)
        : baseLabelStyle;
    final labelWidth = labels
        .map((label) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: labelStyle),
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        })
        .reduce((a, b) => a > b ? a : b);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.hero),
        ),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth =
                  constraints.maxWidth / labels.length - AppSpacing.xs * 2;
              final showLabels =
                  scaler.scale(_navigationLabelSize) <= 18 &&
                  labelWidth <= availableWidth;
              return Row(
                children: [
                  for (var index = 0; index < labels.length; index++)
                    Expanded(
                      child: _HomeNavigationItem(
                        label: labels[index],
                        icon: icons[index],
                        selected: index == 0,
                        emphasized: index == 2,
                        showLabel: showLabels,
                        onTap: switch (index) {
                          0 => onHome,
                          4 => onProfile,
                          _ => () => onUnavailable(labels[index]),
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HomeNavigationItem extends StatelessWidget {
  const _HomeNavigationItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.emphasized,
    required this.showLabel,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final bool emphasized;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('home.nav.$label'),
              borderRadius: BorderRadius.circular(AppRadii.control),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: minimumTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: _navigationIconBoxSize,
                        height: _navigationIconBoxSize,
                        decoration: BoxDecoration(
                          color: emphasized
                              ? scheme.primary
                              : selected
                              ? scheme.primary.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            emphasized
                                ? _navigationIconBoxSize
                                : AppRadii.control,
                          ),
                        ),
                        child: Icon(
                          icon,
                          size: 22,
                          color: emphasized
                              ? scheme.onPrimary
                              : selected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      if (showLabel) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: textTheme.labelLarge?.copyWith(
                            fontSize: _navigationLabelSize,
                            height: 1.3,
                            color: selected
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
