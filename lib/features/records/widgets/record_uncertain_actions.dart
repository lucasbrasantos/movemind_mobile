import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../models/record_models.dart';
import '../models/record_review_request.dart';

/// A history review is pushed above the form so the draft stays intact.
class RecordUncertainActions extends StatelessWidget {
  const RecordUncertainActions({
    required this.habit,
    required this.onPermitNewSend,
    this.date,
    super.key,
  });
  final RecordHabit habit;
  final VoidCallback onPermitNewSend;
  final DateTime? date;
  Future<void> _confirm(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar outro registro?'),
        content: const Text(
          'Confira o histórico primeiro. Se o registro anterior tiver sido salvo, um novo envio criará outro registro.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Permitir novo envio'),
          ),
        ],
      ),
    );
    if (context.mounted && confirm == true) onPermitNewSend();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () => Navigator.pushNamed(
          context,
          AppRoutes.recordsReview,
          arguments: RecordReviewRequest(habit, date ?? brasiliaNow()),
        ),
        child: const Text('Consultar registros'),
      ),
      TextButton(
        onPressed: () => _confirm(context),
        child: const Text('Já conferi; permitir novo envio'),
      ),
    ],
  );
}
