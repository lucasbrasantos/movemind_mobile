import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../auth/models/user_model.dart';
import '../../auth/providers/auth_store.dart';
import '../data/profile_service.dart';
import '../models/profile_models.dart';

enum ProfileStatus { initial, loading, ready, error }

class ProfileStore extends ChangeNotifier {
  ProfileStore({
    required ProfileService service,
    required AuthStore authStore,
    Future<void> Function()? onSaved,
  }) : _service = service,
       _authStore = authStore,
       _onSaved = onSaved {
    _readSession();
    _authStore.addListener(_onAuthChanged);
  }

  final ProfileService _service;
  final AuthStore _authStore;
  final Future<void> Function()? _onSaved;
  int? _userId;
  String? _sessionToken;
  int _generation = 0;
  bool _disposed = false;
  Future<void>? _pendingLoad;
  ProfileStatus _status = ProfileStatus.initial;
  ProfileData? _data;
  String? _errorMessage;
  bool _isSaving = false;
  String? _saveError;
  String? _refreshWarning;

  ProfileStatus get status => _status;
  ProfileData? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ProfileStatus.loading;
  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

  /// A successful PUT must not be presented as a failed save if refresh fails.
  String? get refreshWarning => _refreshWarning;

  void _readSession() {
    _userId = _authStore.isAuthenticated
        ? _authStore.sessionInfo?.userId ?? _authStore.user?.id
        : null;
    _sessionToken = _authStore.isAuthenticated ? _authStore.token : null;
  }

  void _onAuthChanged() {
    final previousUser = _userId;
    final previousToken = _sessionToken;
    _readSession();
    if (previousUser == _userId && previousToken == _sessionToken) return;
    ++_generation;
    _pendingLoad = null;
    _data = null;
    _errorMessage = null;
    _saveError = null;
    _refreshWarning = null;
    _isSaving = false;
    _status = ProfileStatus.initial;
    if (!_disposed) notifyListeners();
  }

  bool _isCurrent(int generation) =>
      !_disposed &&
      generation == _generation &&
      _authStore.isAuthenticated &&
      _userId != null &&
      _authStore.token == _sessionToken;

  Future<void> ensureLoaded() => _data != null ? Future.value() : refresh();

  Future<void> refresh() {
    if (_disposed ||
        _userId == null ||
        !_authStore.isAuthenticated ||
        _isSaving) {
      return Future.value();
    }
    final pending = _pendingLoad;
    if (pending != null) return pending;
    final completer = Completer<void>();
    _pendingLoad = completer.future;
    final generation = ++_generation;
    _status = ProfileStatus.loading;
    _errorMessage = null;
    _refreshWarning = null;
    notifyListeners();
    _load(generation).then(completer.complete);
    return completer.future;
  }

  Future<ProfileData> _fetchData() async {
    final values = await Future.wait<Object?>([
      _service.user(),
      _service.health(),
      _service.priorities(),
      _service.goals(),
    ]);
    final user = values[0] as UserModel;
    if (user.id != _userId) throw invalidProfileData();
    return ProfileData(
      user: user,
      health: values[1] as HealthProfile?,
      priorities: values[2] as Set<String>,
      goals: values[3] as ProfileGoals,
    );
  }

  Future<void> _load(int generation) async {
    try {
      final loaded = await _fetchData();
      if (!_isCurrent(generation)) return;
      _data = loaded;
      _status = ProfileStatus.ready;
    } catch (error) {
      if (!_isCurrent(generation)) return;
      _status = ProfileStatus.error;
      _errorMessage = _loadMessage(error);
    } finally {
      if (_isCurrent(generation)) {
        _pendingLoad = null;
        notifyListeners();
      }
    }
  }

  Future<bool> saveHealth(HealthProfile draft) => _save(() async {
    final health = await _service.saveHealth(draft);
    return (ProfileData current) => current.withHealth(health);
  });

  Future<bool> savePriorities(Set<String> draft) => _save(() async {
    final priorities = await _service.savePriorities(draft);
    return (ProfileData current) => current.withPriorities(priorities);
  });

  Future<bool> saveGoal(String habit, GoalInput input) => _save(() async {
    await _service.saveGoal(habit, input);
    // Only GET /metas determines the current/scheduled classification and the
    // adjusted end of the previous version. Never infer them in Flutter.
    return null;
  });

  Future<bool> _save(
    Future<ProfileData Function(ProfileData)?> Function() write,
  ) async {
    if (_disposed ||
        !_authStore.isAuthenticated ||
        _data == null ||
        isLoading ||
        _isSaving) {
      return false;
    }
    final generation = ++_generation;
    _isSaving = true;
    _saveError = null;
    _refreshWarning = null;
    notifyListeners();
    try {
      final apply = await write();
      if (!_isCurrent(generation)) return false;
      if (apply != null) _data = apply(_data!);
    } catch (error) {
      if (!_isCurrent(generation)) return false;
      _saveError = error is ApiException
          ? error.message
          : 'Não foi possível salvar. Tente novamente.';
      _isSaving = false;
      notifyListeners();
      return false;
    }

    // From here on the API has confirmed persistence. Refresh failures are
    // reported separately, and retry only performs GETs (not another PUT).
    try {
      final loaded = await _fetchData();
      if (!_isCurrent(generation)) return false;
      _data = loaded;
      _status = ProfileStatus.ready;
      _errorMessage = null;
    } catch (_) {
      if (!_isCurrent(generation)) return false;
      _refreshWarning =
          'Alterações salvas. Não foi possível atualizar os dados; tente atualizar novamente.';
    }
    if (!_isCurrent(generation)) return false;
    try {
      await _onSaved?.call();
    } catch (_) {
      if (_isCurrent(generation)) {
        _refreshWarning =
            'Alterações salvas. Não foi possível atualizar os resumos; tente atualizar novamente.';
      }
    }
    if (!_isCurrent(generation)) return false;
    _isSaving = false;
    notifyListeners();
    return true;
  }

  String _loadMessage(Object error) =>
      error is ApiException &&
          (error.type == ApiErrorType.connection ||
              error.type == ApiErrorType.timeout)
      ? 'Confira sua conexão e tente novamente.'
      : 'Não foi possível carregar seu perfil. Tente novamente.';

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _authStore.removeListener(_onAuthChanged);
    super.dispose();
  }
}
