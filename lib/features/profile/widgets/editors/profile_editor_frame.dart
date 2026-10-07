import 'package:flutter/material.dart';
import '../../../../shared/widgets/focused_editor_frame.dart';

// Compatibility for the three existing Profile editors.
typedef ProfileEditorFrame = FocusedEditorFrame;

Future<void> closeProfileEditor(BuildContext context, String? warning) async {
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  if (warning != null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(warning)));
  }
  Navigator.of(context).pop(true);
}
