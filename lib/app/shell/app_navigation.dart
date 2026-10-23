import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

const _navigationLabelSize = 12.0;
const _navigationIconBoxSize = 32.0;

class AppNavigation extends StatelessWidget {
  const AppNavigation({
    required this.onHome,
    required this.profileSelected,
    required this.onProfile,
    required this.onUnavailable,
    this.recordsSelected = false,
    this.onRecords,
    this.onRegister,
    super.key,
  });
  final bool profileSelected;
  final bool recordsSelected;
  final VoidCallback? onRecords, onRegister;
  final VoidCallback onHome;
  final VoidCallback onProfile;
  final ValueChanged<String> onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    const radius = BorderRadius.vertical(
      top: Radius.circular(AppRadii.hero),
    );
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
    final navigation = DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer.withValues(
          alpha: highContrast
              ? 1
              : theme.brightness == Brightness.dark
              ? AppGlass.darkOpacity
              : AppGlass.lightOpacity,
        ),
        borderRadius: radius,
        border: Border.all(
          color: highContrast
              ? scheme.outline
              : scheme.outlineVariant.withValues(alpha: AppGlass.borderOpacity),
        ),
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
                      child: _AppNavigationItem(
                        label: labels[index],
                        icon: icons[index],
                        selected: profileSelected
                            ? index == 4
                            : recordsSelected
                            ? index == 1
                            : index == 0,
                        emphasized: index == 2,
                        showLabel: showLabels,
                        onTap: switch (index) {
                          0 => onHome,
                          1 => onRecords ?? () => onUnavailable(labels[index]),
                          2 => onRegister ?? () => onUnavailable(labels[index]),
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
    return ClipRRect(
      borderRadius: radius,
      child: highContrast
          ? navigation
          : BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: AppGlass.blur,
                sigmaY: AppGlass.blur,
              ),
              child: navigation,
            ),
    );
  }
}

class _AppNavigationItem extends StatelessWidget {
  const _AppNavigationItem({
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
