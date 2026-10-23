import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../shared/widgets/focused_editor_frame.dart';
import '../../../../shared/widgets/app_feedback.dart';
import '../../../auth/providers/auth_store.dart';
import '../../providers/profile_store.dart';

// Compatibility for the three existing Profile editors.
typedef ProfileEditorFrame = FocusedEditorFrame;

Future<void> closeProfileEditor(
  BuildContext context,
  String? warning, {
  bool saved = true,
}) async {
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  if (saved) {
    final store = context.read<ProfileStore>();
    final auth = context.read<AuthStore>();
    final token = auth.token;
    AppFeedback.show(
      context,
      warning ?? 'Alterações salvas.',
      kind: warning == null ? AppFeedbackKind.success : AppFeedbackKind.warning,
      isCurrent: () => auth.isAuthenticated && auth.token == token,
      actionLabel: warning == null ? null : 'Atualizar',
      onAction: warning == null ? null : store.refresh,
    );
  }
  Navigator.of(context).pop(true);
}
