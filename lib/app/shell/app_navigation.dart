import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_navigation_theme.dart';
import '../theme/app_tokens.dart';

class AppNavigation extends StatelessWidget {
  const AppNavigation({
    required this.onHome,
    required this.profileSelected,
    required this.onProfile,
    required this.onUnavailable,
    this.recordsSelected = false,
    this.insightsSelected = false,
    this.onInsights,
    this.onRecords,
    this.onRegister,
    this.registerAnchorKey,
    super.key,
  });
  final GlobalKey? registerAnchorKey;
  final bool profileSelected;
  final bool recordsSelected, insightsSelected;
  final VoidCallback? onRecords, onRegister, onInsights;
  final VoidCallback onHome;
  final VoidCallback onProfile;
  final ValueChanged<String> onUnavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final material =
        theme.extension<AppNavigationTheme>() ??
        (theme.brightness == Brightness.dark
            ? AppNavigationTheme.dark
            : AppNavigationTheme.light);
    final highContrast = MediaQuery.highContrastOf(context);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final labelStyle = theme.textTheme.labelLarge!.copyWith(
      fontSize: AppNavigationMetrics.labelSize,
      height: 1.3,
      fontWeight: MediaQuery.boldTextOf(context)
          ? FontWeight.bold
          : FontWeight.w600,
    );
    const labels = ['Hoje', 'Histórico', 'Registrar', 'Insights', 'Perfil'];
    const icons = [
      Icons.calendar_today_rounded,
      Icons.history_rounded,
      Icons.add_rounded,
      Icons.insights_outlined,
      Icons.person_outline_rounded,
    ];
    final labelSizes = labels
        .map((label) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: labelStyle),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final size = painter.size;
          painter.dispose();
          return size;
        })
        .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final regularWidth =
            (constraints.maxWidth -
                AppSpacing.sm * 2 -
                AppNavigationMetrics.registerDiameter) /
            4;
        // Em escala alta os nomes continuam nos tooltips e na semântica.
        // Ocultá-los é preferível a reduzir ou cortar a fonte escolhida.
        final showLabels = labelSizes.asMap().entries.every(
          (entry) =>
              entry.value.width <=
              (entry.key == 2
                      ? AppNavigationMetrics.registerDiameter
                      : regularWidth) -
                  AppSpacing.xs,
        );
        final labelHeight = showLabels
            ? labelSizes
                  .map((size) => size.height)
                  .reduce((a, b) => a > b ? a : b)
            : 0.0;
        const labelTop =
            AppNavigationMetrics.registerProjection +
            AppNavigationMetrics.iconDiameter +
            AppSpacing.xs;
        final height =
            (showLabels
                ? labelTop + labelHeight
                : AppNavigationMetrics.registerProjection +
                      AppNavigationMetrics.iconDiameter) +
            AppSpacing.sm +
            safeBottom;

        final panel = DecoratedBox(
          key: const Key('app.navigation.glass'),
          decoration: BoxDecoration(
            color: highContrast ? scheme.surface : material.panel,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.hero),
            ),
            border: Border.all(
              color: highContrast ? scheme.outline : material.border,
            ),
            gradient: highContrast
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [material.reflection, Colors.transparent],
                    stops: const [0, 0.5],
                  ),
          ),
        );

        return SizedBox(
          key: const Key('app.navigation.bounds'),
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                top: AppNavigationMetrics.registerProjection,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadii.hero),
                  ),
                  child: highContrast
                      ? panel
                      : BackdropFilter(
                          filter: ImageFilter.blur(
                            sigmaX: material.blur,
                            sigmaY: material.blur,
                          ),
                          child: panel,
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  top: 6,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var index = 0; index < labels.length; index++)
                      SizedBox(
                        width: index == 2
                            ? AppNavigationMetrics.registerDiameter
                            : regularWidth,
                        child: _AppNavigationItem(
                          label: labels[index],
                          icon: icons[index],
                          selected: profileSelected
                              ? index == 4
                              : insightsSelected
                              ? index == 3
                              : recordsSelected
                              ? index == 1
                              : index == 0,
                          emphasized: index == 2,
                          anchorKey: index == 2 ? registerAnchorKey : null,
                          labelStyle: labelStyle,
                          showLabel: showLabels,
                          material: material,
                          onTap: switch (index) {
                            0 => onHome,
                            1 =>
                              onRecords ?? () => onUnavailable(labels[index]),
                            2 =>
                              onRegister ?? () => onUnavailable(labels[index]),
                            3 =>
                              onInsights ?? () => onUnavailable(labels[index]),
                            4 => onProfile,
                            _ => () => onUnavailable(labels[index]),
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
    required this.labelStyle,
    required this.material,
    required this.onTap,
    this.anchorKey,
  });
  final Key? anchorKey;
  final String label;
  final IconData icon;
  final bool selected, emphasized, showLabel;
  final TextStyle labelStyle;
  final AppNavigationTheme material;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final color = selected ? scheme.tertiary : scheme.onSurfaceVariant;
    final diameter = emphasized
        ? AppNavigationMetrics.registerDiameter
        : AppNavigationMetrics.iconDiameter;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: emphasized
                    ? 0
                    : AppNavigationMetrics.registerProjection,
              ),
              Container(
                key: anchorKey,
                width: diameter,
                height: diameter,
                decoration: emphasized
                    ? BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            material.registerStart,
                            material.registerEnd,
                          ],
                        ),
                        boxShadow: highContrast
                            ? null
                            : [
                                BoxShadow(
                                  color: scheme.shadow.withValues(alpha: 0.28),
                                  offset: const Offset(0, 5),
                                  blurRadius: 12,
                                ),
                              ],
                        border: highContrast
                            ? Border.all(color: scheme.onSurface, width: 2)
                            : null,
                      )
                    : null,
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: Key('home.nav.$label'),
                    customBorder: const CircleBorder(),
                    onTap: onTap,
                    child: Icon(
                      icon,
                      size: emphasized ? 34 : 25,
                      color: emphasized ? Colors.white : color,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: emphasized
                    ? AppNavigationMetrics.registerProjection +
                          AppNavigationMetrics.iconDiameter +
                          AppSpacing.xs -
                          AppNavigationMetrics.registerDiameter
                    : AppSpacing.xs,
              ),
              if (showLabel)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: labelStyle.copyWith(color: color),
                  ),
                ),
              if (selected) ...[
                const SizedBox(height: 2),
                Container(
                  width: 14,
                  height: 2,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
