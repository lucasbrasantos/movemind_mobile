import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  final label = outcome.created ? 'Registro salvo.' : 'Registro atualizado.';
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 8),
      content: Text(
        outcome.refreshPending
            ? '$label Atualização dos dados pendente.'
            : label,
      ),
      action: outcome.created && record.habit == RecordHabit.water
          ? SnackBarAction(
              label: 'Desfazer',
              onPressed: () async {
                if (!auth.isAuthenticated || auth.token != token) return;
                final result = await store.delete(record);
                if (!context.mounted ||
                    !auth.isAuthenticated ||
                    auth.token != token) {
                  return;
                }
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      result.confirmed
                          ? result.refreshPending
                                ? 'Registro desfeito. Atualização pendente.'
                                : 'Registro desfeito.'
                          : result.error ??
                                'Não foi possível desfazer. Consulte os registros.',
                    ),
                  ),
                );
              },
            )
          : outcome.refreshPending
          ? SnackBarAction(
              label: 'Atualizar',
              onPressed: () {
                if (auth.isAuthenticated && auth.token == token) {
                  store.retryUpdates();
                }
              },
            )
          : null,
    ),
  );
}
