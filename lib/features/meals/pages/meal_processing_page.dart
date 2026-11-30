import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_tokens.dart';
import '../models/meal_models.dart';
import '../providers/meal_notice_settings.dart';
import '../providers/meal_store.dart';
import '../widgets/meal_preview_widgets.dart';
import '../widgets/nutrition_widgets.dart';

class MealProcessingPage extends StatefulWidget {
  const MealProcessingPage({super.key});
  @override
  State<MealProcessingPage> createState() => _MealProcessingPageState();
}

class _MealProcessingPageState extends State<MealProcessingPage>
    with WidgetsBindingObserver {
  MealStore? _store;
  bool _navigationQueued = false;
  Timer? _retryClock;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _retryClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _store?.analysis?.state == MealAnalysisState.failed) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final store = context.read<MealStore>();
      _store = store;
      store.addListener(_changed);
      await store.restore();
      if (!mounted) return;
      store.setVisible(true);
      _changed();
    });
  }

  void _changed() {
    final store = _store;
    if (!mounted ||
        store == null ||
        _navigationQueued ||
        store.locked ||
        store.busy) {
      return;
    }
    if (store.analysis?.state != MealAnalysisState.awaitingConfirmation &&
        store.completed == null) {
      return;
    }
    _navigationQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (store.locked ||
          store.busy ||
          ModalRoute.of(context)?.isCurrent != true ||
          (store.analysis?.state != MealAnalysisState.awaitingConfirmation &&
              store.completed == null)) {
        _navigationQueued = false;
        return;
      }
      Navigator.pushReplacementNamed(
        context,
        store.completed == null ? AppRoutes.mealReview : AppRoutes.mealDetail,
        arguments: store.completed?.id,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _store?.setResumed(state == AppLifecycleState.resumed);
  String _title(MealStore store) {
    final a = store.analysis;
    if (a == null) {
      return store.busy ? 'Preparando sua foto' : 'Consultar envio';
    }
    return switch (a.state) {
      MealAnalysisState.receivingImage => 'Recebendo sua foto',
      MealAnalysisState.pending => 'Aguardando processamento',
      MealAnalysisState.processing => switch (a.stage) {
        'Catalogo' => 'Consultando o catálogo',
        'Correlacao' => 'Conferindo correspondências',
        'Estimativa' => 'Estimando nutrientes',
        _ => 'Identificando seu prato',
      },
      MealAnalysisState.awaitingConfirmation => 'Análise concluída',
      MealAnalysisState.failed => 'Não foi possível concluir',
      MealAnalysisState.cancelled => 'Análise cancelada',
      MealAnalysisState.expired => 'Esta análise expirou',
      MealAnalysisState.confirmed => 'Refeição registrada',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = context.watch<MealStore>();
    final willNotify = context.watch<MealNoticeSettings?>()?.enabled == true;
    final a = store.analysis;
    final running = a?.processing == true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return MealFrame(
      title: 'Análise da refeição',
      children: [
        if (store.photo != null)
          MealPhotoView(photo: store.photo, height: 240)
        else if (a != null)
          MealPrivatePhoto(id: a.id, analysis: true, height: 240),
        if (running)
          Center(
            child: reduced
                ? const Icon(Icons.hourglass_top_rounded, size: 40)
                : const CircularProgressIndicator(),
          ),
        AnimatedSwitcher(
          duration: reduced ? Duration.zero : AppMotion.standard,
          child: Text(
            _title(store),
            key: ValueKey(_title(store)),
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        Text(
          !running
              ? 'A análise e suas correções podem ser retomadas nesta conta.'
              : willNotify
              ? 'Pode continuar usando o aplicativo. Avisaremos quando a análise estiver pronta para revisão.'
              : 'Pode continuar usando o aplicativo. Seu prato ainda não foi registrado.',
          textAlign: TextAlign.center,
        ),
        const MealFlowMessages(),
        if (a?.failureMessage != null) MealNotice(a!.failureMessage!),
        if (a?.retryAt != null && !store.canRetry)
          Text(
            'Nova tentativa disponível após ${a!.retryAt!.toLocal().hour.toString().padLeft(2, '0')}:${a.retryAt!.toLocal().minute.toString().padLeft(2, '0')}.',
          ),
        if (a?.canReprocess == true && !store.locked)
          FilledButton(
            onPressed: store.busy || !store.canRetry ? null : store.reprocess,
            child: const Text('Tentar análise novamente'),
          ),
        if (store.error != null && !store.locked)
          OutlinedButton(
            onPressed: store.busy ? null : store.refreshAnalysis,
            child: const Text('Consultar análise'),
          ),
        if (running)
          OutlinedButton(
            onPressed: store.busy
                ? null
                : () async {
                    if (await confirmMealAction(
                      context,
                      'Cancelar análise?',
                      'A foto deixará de ser analisada. Nenhuma refeição será registrada.',
                    )) {
                      await store.cancelAnalysis();
                    } else {
                      _changed();
                    }
                  },
            child: const Text('Cancelar análise'),
          ),
        if (a?.state == MealAnalysisState.cancelled ||
            a?.state == MealAnalysisState.expired)
          FilledButton(
            onPressed: store.busy
                ? null
                : () async {
                    await store.discard();
                    if (context.mounted && !store.hasDraft) {
                      Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.mealEntry,
                      );
                    }
                  },
            child: const Text('Voltar ao registro'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(running ? 'Continuar depois' : 'Voltar'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _retryClock?.cancel();
    _store?.removeListener(_changed);
    _store?.setVisible(false);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
