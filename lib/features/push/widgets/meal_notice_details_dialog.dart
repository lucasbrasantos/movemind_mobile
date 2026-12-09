import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/errors/failure_messages.dart';
import '../../meals/models/meal_models.dart';
import '../../meals/models/nutrition_models.dart';
import '../../meals/providers/meal_store.dart';
import '../models/push_inbox.dart';
import 'push_details_dialog.dart';

class MealNoticeDetailsDialog extends StatefulWidget {
  const MealNoticeDetailsDialog({
    required this.notice,
    required this.meals,
    super.key,
  });

  final PushInboxItem notice;
  final MealStore meals;

  @override
  State<MealNoticeDetailsDialog> createState() =>
      _MealNoticeDetailsDialogState();
}

class _MealNoticeDetailsDialogState extends State<MealNoticeDetailsDialog> {
  MealAnalysis? _analysis;
  String? _failure, _blocked;
  bool _loading = false;

  RouteSettings? get _destination => switch (_analysis?.state) {
    MealAnalysisState.awaitingConfirmation => const RouteSettings(
      name: AppRoutes.mealReview,
    ),
    MealAnalysisState.confirmed when (_analysis?.mealId ?? 0) > 0 =>
      RouteSettings(name: AppRoutes.mealDetail, arguments: _analysis!.mealId),
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool open = false}) async {
    if (_loading) return;
    final notice = widget.notice;
    final meals = widget.meals;
    final id = notice.analysisId;
    final completedAt = notice.analysisCompletedAtUtc;
    if (id == null || completedAt == null) return;
    final restoreDraft =
        open && _analysis?.state == MealAnalysisState.awaitingConfirmation;
    setState(() {
      _loading = true;
      _failure = _blocked = null;
    });
    try {
      final result = await meals.readAnalysisForNotice(
        id,
        completedAt,
        restoreDraft: restoreDraft,
      );
      if (!mounted) return;
      _analysis = result;
      final destination = _destination;
      if (!open ||
          destination == null ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      if (destination.name == AppRoutes.mealReview &&
          !await meals.prepareAnalysisReview(result!)) {
        _blocked = meals.hasDraft && meals.draft?.analysisId != id
            ? 'Você tem outro rascunho em andamento. Conclua ou descarte-o em Alimentação para abrir esta revisão.'
            : meals.storageWarning ??
                  'Não foi possível abrir a revisão agora. Tente novamente.';
        return;
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, destination);
      }
    } catch (error) {
      if (mounted) {
        _analysis = null;
        _failure = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'a análise',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    final destination = _destination;
    final failure = _failure;
    final blocked = _blocked;
    return PushDetailsDialog(
      destination: notice.destination,
      title: notice.title,
      body: notice.body,
      sentAt: notice.sentAt,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loading && destination == null)
            const LinearProgressIndicator(semanticsLabel: 'Consultando análise')
          else if (destination != null) ...[
            if (blocked != null) ...[
              Text(blocked),
              const SizedBox(height: AppSpacing.sm),
            ],
            FilledButton.icon(
              onPressed: _loading ? null : () => _load(open: true),
              icon: const Icon(Icons.arrow_forward_rounded, size: 19),
              label: Text(
                destination.name == AppRoutes.mealReview
                    ? 'Revisar refeição'
                    : 'Ver refeição registrada',
                textAlign: TextAlign.center,
              ),
            ),
          ] else if (failure != null) ...[
            Text(failure),
            OutlinedButton(
              onPressed: _load,
              child: const Text('Tentar novamente'),
            ),
          ] else
            const Text('Esta análise não está mais disponível.'),
        ],
      ),
    );
  }
}
