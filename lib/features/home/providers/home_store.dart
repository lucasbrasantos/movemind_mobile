import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../auth/models/user_model.dart';
import '../../auth/providers/auth_store.dart';
import '../data/home_service.dart';
import '../models/home_models.dart';

enum HomeStatus { initial, loading, ready, error }

class HomeStore extends ChangeNotifier {
  HomeStore({required HomeService service, required AuthStore authStore})
    : _service = service,
      _authStore = authStore {
    _readSession();
    _authStore.addListener(_onAuthChanged);
  }

  final HomeService _service;
  final AuthStore _authStore;
  int? _userId;
  String? _sessionToken;
  int _generation = 0;
  bool _disposed = false;
  Future<void>? _pending;
  HomeStatus _status = HomeStatus.initial;
  HomeData? _data;
  String? _errorMessage;

  HomeStatus get status => _status;
  HomeData? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == HomeStatus.loading;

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
    _pending = null;
    _data = null;
    _errorMessage = null;
    _status = HomeStatus.initial;
    notifyListeners();
  }

  Future<void> refresh({bool force = false}) {
    if (_disposed || _userId == null || !_authStore.isAuthenticated) {
      return Future.value();
    }
    final pending = _pending;
    // Depois de um PUT confirmado do Perfil, uma consulta iniciada antes da
    // gravação não pode satisfazer a atualização nem publicar dados antigos.
    if (pending != null && !force) return pending;
    final generation = ++_generation;
    _data = null;
    _errorMessage = null;
    _status = HomeStatus.loading;
    notifyListeners();
    return _pending = _load(generation);
  }

  bool _isCurrent(int generation) =>
      !_disposed &&
      generation == _generation &&
      _authStore.isAuthenticated &&
      _userId != null;

  Future<void> _load(int generation) async {
    try {
      final initial = await Future.wait<Object>([
        _service.user(),
        _service.priorities(),
        _service.water(),
      ]);
      if (!_isCurrent(generation)) return;
      final user = initial[0] as UserModel;
      final priorities = initial[1] as HomePriorities;
      final water = initial[2] as HomeWaterSummary;
      if (user.id != _userId ||
          water.date.isBefore(water.goalPeriod.start) ||
          water.date.isAfter(water.goalPeriod.end)) {
        throw _inconsistentData();
      }

      // O resumo de água fornece a data mesmo quando só Sono foi priorizado.
      // Isso evita duplicar no Flutter o calendário de negócio da API.
      final habits = priorities.visibleHabits;
      final sleep = habits.contains(HomeHabit.sleep)
          ? await _service.sleep(water.date)
          : null;
      if (!_isCurrent(generation)) return;
      if (sleep != null &&
          (sleep.start != water.date ||
              sleep.end != water.date ||
              !sleep.goalPeriods.any(
                (period) =>
                    !water.date.isBefore(period.start) &&
                    !water.date.isAfter(period.end),
              ))) {
        throw _inconsistentData();
      }
      _data = HomeData(
        user: user,
        priorities: priorities,
        date: water.date,
        water: habits.contains(HomeHabit.water) ? water : null,
        sleep: sleep,
      );
      _status = HomeStatus.ready;
    } on ApiException catch (error) {
      if (!_isCurrent(generation)) return;
      _status = HomeStatus.error;
      _errorMessage = switch (error.type) {
        ApiErrorType.connection ||
        ApiErrorType.timeout => 'Confira sua conexão e tente novamente.',
        _ => 'Não foi possível carregar seus resumos. Tente novamente.',
      };
    } catch (_) {
      if (!_isCurrent(generation)) return;
      _status = HomeStatus.error;
      _errorMessage =
          'Não foi possível carregar seus resumos. Tente novamente.';
    } finally {
      if (_isCurrent(generation)) {
        _pending = null;
        notifyListeners();
      }
    }
  }

  static ApiException _inconsistentData() => const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'A API retornou resumos inconsistentes.',
  );

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _authStore.removeListener(_onAuthChanged);
    super.dispose();
  }
}
