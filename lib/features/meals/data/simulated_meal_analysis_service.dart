import '../models/meal_models.dart';
import 'meal_analysis_service.dart';

/// No HTTP, uploads or inference. The clock advances the demonstration only.
class SimulatedMealAnalysisService implements MealAnalysisService {
  SimulatedMealAnalysisService({
    required MealSimulationSettings settings,
    DateTime Function()? clock,
  }) : _settings = settings,
       _clock = clock ?? DateTime.now;

  final MealSimulationSettings _settings;
  final DateTime Function() _clock;
  _SimulationRun? _run;
  int _nextId = 1;

  @override
  Future<MealAnalysisSnapshot> start(MealPhoto photo) async {
    _run = _SimulationRun(_nextId++, _clock(), _settings.scenario);
    return _snapshot(_run!);
  }

  @override
  Future<MealAnalysisSnapshot> get(int id) async => _snapshot(_find(id));

  @override
  Future<MealAnalysisSnapshot> cancel(int id) async {
    final run = _find(id)..cancelled = true;
    return _snapshot(run);
  }

  @override
  Future<MealAnalysisSnapshot> reprocess(int id) async {
    final run = _find(id);
    if (!_snapshot(run).canReprocess) {
      throw const MealAnalysisException('Esta análise não pode ser repetida.');
    }
    // Retrying the recoverable-failure scenario succeeds, with the same ID/photo.
    _run = _SimulationRun(run.id, _clock(), MealSimulationScenario.success);
    return _snapshot(_run!);
  }

  _SimulationRun _find(int id) {
    final run = _run;
    if (run == null || run.id != id) {
      throw const MealAnalysisException(
        'Esta prévia não está mais disponível.',
      );
    }
    return run;
  }

  MealAnalysisSnapshot _snapshot(_SimulationRun run) {
    MealAnalysisSnapshot state(
      MealAnalysisState value, [
      MealAnalysisStage? stage,
    ]) => MealAnalysisSnapshot(id: run.id, state: value, stage: stage);
    if (run.cancelled) return state(MealAnalysisState.cancelled);
    final elapsed = _clock().difference(run.started).inMilliseconds;
    if (elapsed < 1000) return state(MealAnalysisState.receivingImage);
    if (run.scenario == MealSimulationScenario.expiration && elapsed >= 6000) {
      return state(MealAnalysisState.expired);
    }
    if (run.scenario == MealSimulationScenario.recoverableFailure &&
        elapsed >= 8000) {
      return MealAnalysisSnapshot(
        id: run.id,
        state: MealAnalysisState.failed,
        canReprocess: true,
        failureMessage: 'O serviço de análise está indisponível agora.',
      );
    }
    final pendingDuration = run.scenario == MealSimulationScenario.slow
        ? 45000
        : 3000;
    if (elapsed < pendingDuration) return state(MealAnalysisState.pending);
    final processing = elapsed - pendingDuration;
    if (processing < 4000) {
      return state(
        MealAnalysisState.processing,
        MealAnalysisStage.identification,
      );
    }
    if (processing < 7000) {
      return state(MealAnalysisState.processing, MealAnalysisStage.catalog);
    }
    if (processing < 10000) {
      return state(MealAnalysisState.processing, MealAnalysisStage.correlation);
    }
    if (run.scenario == MealSimulationScenario.withEstimation &&
        processing < 14000) {
      return state(MealAnalysisState.processing, MealAnalysisStage.estimation);
    }
    return state(MealAnalysisState.awaitingConfirmation);
  }
}

class _SimulationRun {
  _SimulationRun(this.id, this.started, this.scenario);
  final int id;
  final DateTime started;
  final MealSimulationScenario scenario;
  bool cancelled = false;
}
