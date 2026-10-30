import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_feature_colors.dart';
import '../theme/app_navigation_theme.dart';
import '../theme/app_tokens.dart';
import '../../shared/widgets/metric_text.dart';
import '../../features/records/models/quick_record_action.dart';

enum RadialRecordAction {
  water,
  meal,
  sleep,
  more;

  QuickRecordAction? get record => switch (this) {
    water => QuickRecordAction.water,
    meal => QuickRecordAction.meal,
    sleep => QuickRecordAction.sleep,
    more => null,
  };
}

/// Anchored to the actual central control, including its projected touch area.
class RegisterRadialMenu extends StatelessWidget {
  const RegisterRadialMenu({super.key, required this.anchor});
  final Rect anchor;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppFeatureColors>()!;
    final nav = theme.extension<AppNavigationTheme>()!;
    final size = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top + AppSpacing.lg;
    final style = theme.textTheme.labelLarge!;
    final items = [
      (
        RadialRecordAction.water,
        'Água',
        Icons.water_drop_rounded,
        colors.water,
      ),
      (
        RadialRecordAction.meal,
        'Refeição',
        Icons.restaurant_rounded,
        colors.meal,
      ),
      (RadialRecordAction.sleep, 'Sono', Icons.bedtime_rounded, colors.sleep),
      (RadialRecordAction.more, 'Outros', Icons.add_rounded, scheme.tertiary),
    ];
    final labelWidth = items
        .map((i) => MetricText.width(context, i.$2, style))
        .reduce(math.max);
    final optionWidth = math.max(72.0, labelWidth + AppSpacing.lg);
    final textPainter = TextPainter(
      text: TextSpan(text: 'Refeição', style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final optionHeight =
        52 + AppSpacing.sm + textPainter.height + AppSpacing.sm;
    textPainter.dispose();
    final radiusX = (size.width - AppSpacing.lg * 2 - optionWidth) / 2;
    final lowerTop = anchor.top - optionHeight - AppSpacing.lg;
    final upperTop = lowerTop - optionHeight - AppSpacing.md;
    final useArc =
        radiusX * .9 >= optionWidth + AppSpacing.sm && upperTop >= safeTop;
    final animation = MediaQuery.disableAnimationsOf(context)
        ? const AlwaysStoppedAnimation(1.0)
        : ModalRoute.of(context)!.animation!;
    Widget option(int index) {
      final item = items[index];
      return FocusTraversalOrder(
        order: NumericFocusOrder(index.toDouble()),
        child: TextButton(
          key: Key('register.radial.${item.$1.name}'),
          onPressed: () => Navigator.pop(context, item.$1),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            foregroundColor: item.$4,
            minimumSize: const Size(minimumTouchTarget, minimumTouchTarget),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: item.$4, width: 1.5),
                ),
                child: Icon(item.$3, color: item.$4, size: 28),
              ),
              const SizedBox(height: AppSpacing.sm),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: style.copyWith(color: scheme.onSurface),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: 'Menu de registro',
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            key: const Key('register.radial.menu'),
            children: [
              if (useArc)
                for (var i = 0; i < items.length; i++)
                  AnimatedBuilder(
                    animation: animation,
                    builder: (context, child) {
                      final t = Curves.easeOutCubic.transform(
                        animation.value.clamp(0.0, 1.0),
                      );
                      final x = switch (i) {
                        0 => -radiusX,
                        1 => -radiusX * .45,
                        2 => radiusX * .45,
                        _ => radiusX,
                      };
                      final target = Offset(
                        anchor.center.dx + x - optionWidth / 2,
                        i == 1 || i == 2 ? upperTop : lowerTop,
                      );
                      final start =
                          anchor.center -
                          Offset(optionWidth / 2, optionHeight / 2);
                      final position = Offset.lerp(start, target, t)!;
                      return Positioned(
                        left: position.dx,
                        top: position.dy,
                        width: optionWidth,
                        child: Opacity(
                          opacity: t,
                          child: Transform.scale(
                            scale: .8 + .2 * t,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: option(i),
                  ),
              if (!useArc)
                Positioned(
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  top: safeTop,
                  bottom: size.height - anchor.top + AppSpacing.md,
                  child: Material(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'O que você quer registrar?',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final two =
                                  (constraints.maxWidth - AppSpacing.lg) / 2 >=
                                  optionWidth;
                              final width = two
                                  ? (constraints.maxWidth - AppSpacing.lg) / 2
                                  : constraints.maxWidth;
                              return Wrap(
                                spacing: AppSpacing.lg,
                                runSpacing: AppSpacing.lg,
                                children: [
                                  for (var i = 0; i < items.length; i++)
                                    SizedBox(width: width, child: option(i)),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: anchor.left,
                top: anchor.top,
                width: anchor.width,
                height: anchor.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [nav.registerStart, nav.registerEnd],
                    ),
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: .7),
                      width: 1,
                    ),
                  ),
                  child: IconButton(
                    key: const Key('register.radial.close'),
                    tooltip: 'Fechar menu de registro',
                    onPressed: () => Navigator.pop(context),
                    icon: AnimatedBuilder(
                      animation: animation,
                      builder: (context, child) => Transform.rotate(
                        angle: math.pi / 4 * animation.value,
                        child: child,
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
