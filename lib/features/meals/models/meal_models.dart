enum MealPhotoSource { camera, gallery }

/// Temporary picker output, valid only within the current authenticated session.
class MealPhoto {
  const MealPhoto({required this.path, required this.source});
  final String path;
  final MealPhotoSource source;
}

enum MealAnalysisState {
  receivingImage,
  pending,
  processing,
  awaitingConfirmation,
  confirmed,
  failed,
  cancelled,
  expired,
}

enum MealAnalysisStage { identification, catalog, correlation, estimation }

class MealAnalysisSnapshot {
  const MealAnalysisSnapshot({
    required this.id,
    required this.state,
    this.stage,
    this.canReprocess = false,
    this.failureMessage,
  });
  final int id;
  final MealAnalysisState state;
  final MealAnalysisStage? stage;
  final bool canReprocess;
  final String? failureMessage;

  bool get isProcessing => switch (state) {
    MealAnalysisState.receivingImage ||
    MealAnalysisState.pending ||
    MealAnalysisState.processing => true,
    _ => false,
  };
}

enum MealSimulationScenario {
  success,
  withEstimation,
  slow,
  recoverableFailure,
  expiration,
}

/// Preview-only settings. Never sent as part of a future API request.
class MealSimulationSettings {
  MealSimulationScenario scenario = MealSimulationScenario.success;
}
