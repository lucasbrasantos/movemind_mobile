import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../data/profile_service.dart';
import '../models/nutrition_goal_models.dart';
import 'nutrition_suggestion_store.dart';

/// A separate resource keeps an older server's unavailable food-goals endpoint
/// from preventing profile, water, sleep or the food-consumption summary.
class NutritionGoalsStore extends ChangeNotifier {
  NutritionGoalsStore({
    ProfileService? service,
    ProfileService Function()? serviceFactory,
    required AuthStore auth,
    required Future<void> Function() onSaved,
  }) : assert((service == null) != (serviceFactory == null)),
       _service = service,
       _serviceFactory = serviceFactory,
       _auth = auth,
       _onSaved = onSaved {
    _token = auth.isAuthenticated ? auth.token : null;
    auth.addListener(_authChanged);
  }
  ProfileService? _service;
  final ProfileService Function()? _serviceFactory;
  ProfileService get _requestService => _service ??= _serviceFactory!();
  final AuthStore _auth;
  final Future<void> Function() _onSaved;
  String? _token;
  int _revision = 0;
  bool _disposed = false;
  Future<void>? _pending;
  Future<void>? _pendingUpdates;
  NutritionGoals? data;
  NutritionSuggestionStore createSuggestionStore() => NutritionSuggestionStore(
    auth: _auth,
    request: _requestService.suggestNutritionGoals,
  );
  bool loading = false,
      saving = false,
      updating = false,
      uncertain = false,
      conflict = false;
  String? error, saveError, refreshWarning;

  void _authChanged() {
    final token = _auth.isAuthenticated ? _auth.token : null;
    if (token == _token) return;
    _token = token;
    ++_revision;
    _pending = null;
    _pendingUpdates = null;
    data = null;
    loading = saving = updating = uncertain = conflict = false;
    error = saveError = refreshWarning = null;
    _notify();
  }

  bool _current(int revision) =>
      !_disposed &&
      revision == _revision &&
      _token != null &&
      _auth.isAuthenticated &&
      _auth.token == _token;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({bool force = false}) {
    if (updating) return _pendingUpdates ?? Future.value();
    return _beginLoad(force: force);
  }

  Future<void> _beginLoad({bool force = false}) {
    if (_disposed || _token == null || saving) return Future.value();
    if (!force && _pending != null) return _pending!;
    final revision = ++_revision;
    loading = true;
    error = null;
    _notify();
    return _pending = _load(revision);
  }

  Future<void> _load(int revision) async {
    try {
      final value = await _requestService.nutritionGoals();
      if (!_current(revision)) return;
      data = value;
      uncertain = conflict = false;
    } catch (failure) {
      if (!_current(revision)) return;
      error = FailureMessages.message(
        failure,
        operation: FailureOperation.load,
        subject: 'as metas alimentares',
      );
    } finally {
      if (_current(revision)) {
        loading = false;
        _pending = null;
        _notify();
      }
    }
  }

  Future<bool> save(NutritionGoalInput input) async {
    if (_disposed ||
        _token == null ||
        data == null ||
        loading ||
        saving ||
        updating ||
        uncertain ||
        conflict) {
      return false;
    }
    final revision = ++_revision;
    saving = true;
    saveError = refreshWarning = null;
    _notify();
    try {
      final result = await _requestService.saveNutritionGoals(input);
      if (!_current(revision)) return false;
      data = result;
    } catch (failure) {
      if (!_current(revision)) return false;
      uncertain = failure is ApiException && failure.uncertainWrite;
      conflict =
          failure is ApiException && failure.type == ApiErrorType.conflict;
      saveError =
          failure is ApiException && failure.type == ApiErrorType.conflict
          ? 'As metas foram alteradas em outro lugar. Consulte a versão atual e revise seu rascunho antes de salvar.'
          : uncertain
          ? 'Não foi possível confirmar a gravação. Consulte as metas antes de tentar salvar novamente; seu rascunho foi mantido.'
          : FailureMessages.message(failure, operation: FailureOperation.save);
      saving = false;
      _notify();
      return false;
    }
    // PUT is confirmed. A failed refresh is a pending read, never another write.
    try {
      await _onSaved();
    } catch (_) {
      if (_current(revision)) {
        refreshWarning =
            'Metas salvas. A atualização dos resumos está pendente.';
      }
    }
    if (!_current(revision)) return false;
    saving = false;
    _notify();
    return true;
  }

  Future<void> retryUpdates() {
    if (_disposed || _token == null || saving) return Future.value();
    final pending = _pendingUpdates;
    if (pending != null) return pending;
    final completer = Completer<void>();
    _pendingUpdates = completer.future;
    updating = true;
    _notify();
    unawaited(
      _retryUpdates().then(
        (_) {
          _finishUpdates(completer.future);
          completer.complete();
        },
        onError: (Object failure, StackTrace stack) {
          _finishUpdates(completer.future);
          completer.completeError(failure, stack);
        },
      ),
    );
    return completer.future;
  }

  void _finishUpdates(Future<void> pending) {
    if (!identical(_pendingUpdates, pending)) return;
    _pendingUpdates = null;
    updating = false;
    _notify();
  }

  Future<void> _retryUpdates() async {
    final revision = _revision;
    await _beginLoad(force: true);
    // load increments the revision; session changes still reject this callback.
    final loadedRevision = revision + 1;
    if (!_current(loadedRevision) || error != null) {
      return;
    }
    try {
      await _onSaved();
      if (_current(loadedRevision)) refreshWarning = null;
    } catch (_) {
      if (_current(loadedRevision)) {
        refreshWarning =
            'Metas salvas. A atualização dos resumos está pendente.';
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    _auth.removeListener(_authChanged);
    super.dispose();
  }
}
