import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../providers/auth_store.dart';

class AuthFeedback extends StatefulWidget {
  const AuthFeedback({super.key, this.error, this.notice});
  final String? error, notice;
  @override
  State<AuthFeedback> createState() => _AuthFeedbackState();
}

class _AuthFeedbackState extends State<AuthFeedback> {
  @override
  void initState() {
    super.initState();
    _queueNotice();
  }

  @override
  void didUpdateWidget(AuthFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notice != widget.notice) _queueNotice();
  }

  void _queueNotice() {
    final notice = widget.notice;
    if (notice == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.notice != notice) return;
      if (context.read<AuthStore>().consumeNotice(notice)) {
        AppFeedback.show(context, notice, kind: AppFeedbackKind.info);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final error = widget.error;
    return error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                ),
              ),
            ),
          );
  }
}
