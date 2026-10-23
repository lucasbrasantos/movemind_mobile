import 'package:flutter/material.dart';
import '../../app/theme/app_feature_colors.dart';
import '../../app/theme/app_tokens.dart';

enum AppFeedbackKind { success, info, warning, error }

/// Presentation only. Call after a confirmed outcome, never from HTTP or build.
abstract final class AppFeedback {
  static void clear(BuildContext context) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.clearSnackBars();
    messenger?.removeCurrentSnackBar();
  }

  static void show(
    BuildContext context,
    String message, {
    AppFeedbackKind kind = AppFeedbackKind.success,
    String? actionLabel,
    VoidCallback? onAction,
    bool Function()? isCurrent,
  }) {
    if (!context.mounted || isCurrent?.call() == false) return;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accessible = MediaQuery.accessibleNavigationOf(context);
    final withAction = actionLabel != null && onAction != null;
    final accent = switch (kind) {
      AppFeedbackKind.success => scheme.tertiary,
      AppFeedbackKind.info => scheme.primary,
      AppFeedbackKind.warning =>
        theme.extension<AppFeatureColors>()?.editorial ?? scheme.primary,
      AppFeedbackKind.error => scheme.error,
    };
    final messenger = ScaffoldMessenger.of(context);
    clear(context);
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        persist: false,
        duration: Duration(
          seconds: accessible ? (withAction ? 12 : 8) : (withAction ? 8 : 4),
        ),
        backgroundColor: scheme.surfaceContainerHigh,
        elevation: 2,
        margin: const EdgeInsets.all(AppSpacing.lg),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        content: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                switch (kind) {
                  AppFeedbackKind.success => Icons.check_circle_outline_rounded,
                  AppFeedbackKind.info => Icons.info_outline_rounded,
                  AppFeedbackKind.warning => Icons.update_rounded,
                  AppFeedbackKind.error => Icons.error_outline_rounded,
                },
                color: accent,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        action: withAction
            ? SnackBarAction(
                label: actionLabel,
                textColor: accent,
                onPressed: () {
                  if (isCurrent?.call() != false) onAction();
                },
              )
            : null,
      ),
      snackBarAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: AppMotion.standard,
              reverseDuration: AppMotion.fast,
            ),
    );
  }
}
