import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../auth/providers/auth_store.dart';
import '../data/meal_analysis_service.dart';
import '../data/meal_photo_picker.dart';
import '../models/meal_models.dart';

/// One in-memory draft for the current session. No meals are recorded here.
class MealFlowStore extends ChangeNotifier {
  MealFlowStore({
    required AuthStore authStore,
    required MealPhotoPicker photoPicker,
    required MealAnalysisService analysisService,
    required MealSimulationSettings simulationSettings,
  }) : _auth = authStore,
       _picker = photoPicker,
       _service = analysisService,
       _settings = simulationSettings {
    _sessionToken = _auth.isAuthenticated ? _auth.token : null;
    _auth.addListener(_authChanged);
  }

  final AuthStore _auth;
  final MealPhotoPicker _picker;
  final MealAnalysisService _service;
  final MealSimulationSettings _settings;
  String? _sessionToken;
  MealPhoto? _photo;
  MealAnalysisSnapshot? _analysis;
  String? _error;
  Timer? _pollTimer;
  int _generation = 0;
  bool _disposed = false, _picking = false, _changingAnalysis = false;
  bool _polling = false, _visible = false, _resumed = true;
  bool _checkedInterrupted = false, _checkingInterrupted = false;

  MealPhoto? get photo => _photo;
  MealAnalysisSnapshot? get analysis => _analysis;
  String? get error => _error;
  bool get picking => _picking;
  bool get changingAnalysis => _changingAnalysis;
  bool get busy => _picking || _changingAnalysis || _checkingInterrupted;
  bool get hasDraft => _photo != null;
  MealSimulationScenario get scenario => _settings.scenario;

  bool _current(int generation) =>
      !_disposed &&
      generation == _generation &&
      _auth.isAuthenticated &&
      _sessionToken != null &&
      _sessionToken == _auth.token;

  void _authChanged() {
    final token = _auth.isAuthenticated ? _auth.token : null;
    if (_sessionToken == token) return;
    _sessionToken = token;
    _clear();
    _visible = false;
    _settings.scenario = MealSimulationScenario.success;
    notifyListeners();
  }

  void _clear() {
    ++_generation;
    _pollTimer?.cancel();
    _pollTimer = null;
    _photo = null;
    _analysis = null;
    _error = null;
    _picking = _changingAnalysis = _polling = _checkingInterrupted = false;
  }

  Future<void> checkInterruptedCapture() async {
    if (_checkedInterrupted || busy || !_current(_generation)) return;
    _checkedInterrupted = true;
    _checkingInterrupted = true;
    final generation = _generation;
    notifyListeners();
    try {
      final interrupted = await _picker.clearInterruptedCapture();
      if (_current(generation) && interrupted) {
        _error =
            'A captura anterior foi interrompida. Escolha ou fotografe novamente sua refeição.';
      }
    } catch (_) {
      if (_current(generation)) {
        _error =
            'Não foi possível recuperar a seleção anterior. Escolha uma nova foto.';
      }
    } finally {
      if (_current(generation)) {
        _checkingInterrupted = false;
        notifyListeners();
      }
    }
  }

  Future<bool> selectPhoto(
    MealPhotoSource source, {
    MealCameraCapture? captureCamera,
    bool replaceAnalysis = false,
  }) async {
    if (busy || !_current(_generation)) return false;
    if (_analysis != null && !replaceAnalysis) return false;
    var generation = _generation;
    _picking = true;
    _error = null;
    notifyListeners();
    try {
      final selected = await _picker.pick(source, captureCamera: captureCamera);
      if (!_current(generation) || selected == null) return false;
      final previous = _analysis;
      if (previous != null &&
          previous.state != MealAnalysisState.cancelled &&
          previous.state != MealAnalysisState.expired) {
        await _service.cancel(previous.id);
        if (!_current(generation)) return false;
      }
      // A cancelled/failed picker preserves both the previous photo and run.
      generation = ++_generation;
      _pollTimer?.cancel();
      _polling = false;
      _analysis = null;
      _photo = selected;
      return true;
    } on MealPhotoException catch (error) {
      if (_current(generation)) _error = error.message;
      return false;
    } catch (_) {
      if (_current(generation)) {
        _error =
            'Não foi possível trocar a foto. Sua seleção anterior foi mantida.';
      }
      return false;
    } finally {
      if (_current(generation)) {
        _picking = false;
        notifyListeners();
      }
    }
  }

  void selectScenario(MealSimulationScenario value) {
    if (busy || _analysis != null || !_current(_generation)) return;
    _settings.scenario = value;
    notifyListeners();
  }

  Future<bool> start() async {
    final selected = _photo;
    if (busy ||
        selected == null ||
        _analysis != null ||
        !_current(_generation)) {
      return false;
    }
    final generation = ++_generation;
    _changingAnalysis = true;
    _error = null;
    notifyListeners();
    try {
      final snapshot = await _service.start(selected);
      if (!_current(generation)) return false;
      _analysis = snapshot;
      return true;
    } on MealAnalysisException catch (error) {
      if (_current(generation)) _error = error.message;
      return false;
    } catch (_) {
      if (_current(generation)) {
        _error = 'Não foi possível iniciar a prévia. Tente novamente.';
      }
      return false;
    } finally {
      if (_current(generation)) {
        _changingAnalysis = false;
        notifyListeners();
        _schedulePoll();
      }
    }
  }

  void setAnalysisVisible(bool value) {
    _visible = value;
    _pollTimer?.cancel();
    if (value && _resumed) unawaited(refreshAnalysis());
  }

  void setAppResumed(bool value) {
    _resumed = value;
    _pollTimer?.cancel();
    if (value && _visible) unawaited(refreshAnalysis());
  }

  void _schedulePoll() {
    _pollTimer?.cancel();
    if (!_disposed &&
        _visible &&
        _resumed &&
        !busy &&
        (_analysis?.isProcessing ?? false)) {
      _pollTimer = Timer(const Duration(seconds: 2), refreshAnalysis);
    }
  }

  Future<void> refreshAnalysis() async {
    final snapshot = _analysis;
    if (_polling ||
        busy ||
        !_visible ||
        !_resumed ||
        snapshot == null ||
        !snapshot.isProcessing ||
        !_current(_generation)) {
      return;
    }
    final generation = _generation;
    _polling = true;
    _pollTimer?.cancel();
    try {
      final updated = await _service.get(snapshot.id);
      if (!_current(generation) || _analysis?.id != snapshot.id) return;
      _analysis = updated;
      _error = null;
      notifyListeners();
    } on MealAnalysisException catch (error) {
      if (_current(generation)) {
        _error = error.message;
        notifyListeners();
      }
    } catch (_) {
      if (_current(generation)) {
        _error = 'Não foi possível atualizar a análise. Sua foto foi mantida.';
        notifyListeners();
      }
    } finally {
      if (_current(generation)) {
        _polling = false;
        _schedulePoll();
      }
    }
  }

  Future<bool> cancel() async {
    final snapshot = _analysis;
    if (busy || snapshot == null || !_current(_generation)) return false;
    final generation = ++_generation;
    _pollTimer?.cancel();
    _polling = false;
    _changingAnalysis = true;
    _error = null;
    notifyListeners();
    try {
      final cancelled = await _service.cancel(snapshot.id);
      if (!_current(generation)) return false;
      _analysis = cancelled;
      return true;
    } catch (_) {
      if (_current(generation)) {
        _error = 'Não foi possível cancelar. Tente novamente.';
      }
      return false;
    } finally {
      if (_current(generation)) {
        _changingAnalysis = false;
        notifyListeners();
        _schedulePoll();
      }
    }
  }

  Future<bool> reprocess() async {
    final snapshot = _analysis;
    if (busy || snapshot?.canReprocess != true || !_current(_generation)) {
      return false;
    }
    final generation = ++_generation;
    _changingAnalysis = true;
    _error = null;
    notifyListeners();
    try {
      final updated = await _service.reprocess(snapshot!.id);
      if (!_current(generation)) return false;
      _analysis = updated;
      return true;
    } on MealAnalysisException catch (error) {
      if (_current(generation)) _error = error.message;
      return false;
    } catch (_) {
      if (_current(generation)) {
        _error = 'Não foi possível repetir a análise. Tente novamente.';
      }
      return false;
    } finally {
      if (_current(generation)) {
        _changingAnalysis = false;
        notifyListeners();
        _schedulePoll();
      }
    }
  }

  Future<bool> discard() async {
    if (busy || !_current(_generation)) return false;
    final snapshot = _analysis;
    if (snapshot != null &&
        snapshot.state != MealAnalysisState.cancelled &&
        snapshot.state != MealAnalysisState.expired &&
        !await cancel()) {
      return false;
    }
    if (!_current(_generation)) return false;
    _clear();
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _pollTimer?.cancel();
    _auth.removeListener(_authChanged);
    super.dispose();
  }
}
