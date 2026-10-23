import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../auth/providers/auth_store.dart';
import '../models/record_editor_outcome.dart';
import '../models/record_models.dart';
import '../providers/records_store.dart';

void showRecordFeedback(BuildContext context, RecordEditorOutcome outcome) {
  final record = outcome.record;
  if (record == null) return;
  final store = context.read<RecordsStore>();
  final auth = context.read<AuthStore>();
  final token = auth.token;
  bool current() =>
      context.mounted && auth.isAuthenticated && auth.token == token;
  final label = outcome.created ? 'Registro salvo.' : 'Registro atualizado.';
  final undo = outcome.created && record.habit == RecordHabit.water;
  AppFeedback.show(
    context,
    outcome.refreshPending ? '$label Atualização dos dados pendente.' : label,
    kind: outcome.refreshPending
        ? AppFeedbackKind.warning
        : AppFeedbackKind.success,
    isCurrent: current,
    actionLabel: undo
        ? 'Desfazer'
        : outcome.refreshPending
        ? 'Atualizar'
        : null,
    onAction: undo
        ? () async {
            if (!current()) return;
            final result = await store.delete(record);
            if (!context.mounted || !current()) return;
            AppFeedback.show(
              context,
              result.confirmed
                  ? result.refreshPending
                        ? 'Registro desfeito. Atualização pendente.'
                        : 'Registro desfeito.'
                  : result.error ??
                        'Não foi possível desfazer. Consulte os registros.',
              kind: !result.confirmed
                  ? AppFeedbackKind.error
                  : result.refreshPending
                  ? AppFeedbackKind.warning
                  : AppFeedbackKind.success,
              isCurrent: current,
            );
          }
        : outcome.refreshPending
        ? () {
            if (current()) store.retryUpdates();
          }
        : null,
  );
}
