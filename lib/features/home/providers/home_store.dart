import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/models/user_model.dart';
import '../../auth/providers/auth_store.dart';
import '../data/home_service.dart';
import '../models/home_models.dart';

enum HomeStatus { initial, loading, ready, error }

class HomeStore extends ChangeNotifier {
  int get refreshRevision => _generation;
  HomeStore({
    required HomeService service,
    required AuthStore authStore,
    DateTime Function()? clock,
  }) : _service = service,
       _authStore = authStore,
       _clock = clock ?? DateTime.now {
    _readSession();
    _authStore.addListener(_onAuthChanged);
  }

  final HomeService _service;
  final AuthStore _authStore;
  final DateTime Function() _clock;
  int? _userId;
  String? _sessionToken;
  int _generation = 0, _sleepRevision = 0, _waterGeneration = -1;
  bool _disposed = false, _started = false;
  Future<void>? _pending, _sleepPending;
  DateTime? _sleepRequestedDate, _observedDay;
  UserModel? _user;
  HomePriorities? _priorities;
  HomeWaterSummary? _water;
  HomeSleepSummary? _sleep;
  DateTime? _date;

  UserModel? get user => _user;
  HomePriorities? get priorities => _priorities;
  HomeWaterSummary? get water => _water;
  HomeSleepSummary? get sleep => _sleep;
  DateTime? get date => _date;
  bool userLoading = false, prioritiesLoading = false;
  bool waterLoading = false, sleepLoading = false;
  String? userError, prioritiesError, waterError, sleepError;

  bool get isLoading =>
      userLoading || prioritiesLoading || waterLoading || sleepLoading;

  HomeStatus get status {
    if (!_started) return HomeStatus.initial;
    if (isLoading) return HomeStatus.loading;
    if (errorMessage != null) return HomeStatus.error;
    return HomeStatus.ready;
  }

  String? get errorMessage =>
      userError ?? prioritiesError ?? waterError ?? sleepError;

  // Compatibilidade com consumidores anteriores. Os cards novos usam estados
  // independentes sem esperar identidade/prioridades para mostrar os resumos.
  HomeData? get data {
    final valueUser = _user, valuePriorities = _priorities, valueDate = _date;
    if (valueUser == null || valuePriorities == null || valueDate == null) {
      return null;
    }
    return HomeData(
      user: valueUser,
      priorities: valuePriorities,
      date: valueDate,
      water: _water,
      sleep: _sleep,
    );
  }

  void _readSession() {
    _userId = _authStore.isAuthenticated
        ? _authStore.sessionInfo?.userId ?? _authStore.user?.id
        : null;
    _sessionToken = _authStore.isAuthenticated ? _authStore.token : null;
  }

  void _onAuthChanged() {
    final previousUser = _userId, previousToken = _sessionToken;
    _readSession();
    if (previousUser == _userId && previousToken == _sessionToken) return;
    ++_generation;
    ++_sleepRevision;
    _pending = _sleepPending = null;
    _user = null;
    _priorities = null;
    _clearDailySnapshot();
    _started = false;
    _clearLoading();
    userError = prioritiesError = waterError = sleepError = null;
    _notify();
  }

  Future<void> refresh({bool force = false}) {
    if (_disposed || _userId == null || !_authStore.isAuthenticated) {
      return Future.value();
    }
    _discardExpiredSnapshot();
    final pending = _pending;
    if (pending != null && !force) return pending;
    final generation = ++_generation;
    ++_sleepRevision;
    _sleepPending = null;
    _waterGeneration = -1;
    _started = true;
    userError = prioritiesError = waterError = sleepError = null;
    userLoading = prioritiesLoading = waterLoading = sleepLoading = true;
    _notify();
    return _pending = _load(generation);
  }

  bool _isCurrent(int generation) {
    if (_disposed ||
        generation != _generation ||
        !_authStore.isAuthenticated ||
        _userId == null) {
      return false;
    }
    // Uma resposta iniciada antes da virada civil não restaura o dia anterior,
    // mesmo se a tela ainda não tiver disparado a próxima atualização.
    if (_discardExpiredSnapshot()) {
      waterError = 'O dia mudou. Atualize os resumos para continuar.';
      sleepError = waterError;
      _notify();
      return false;
    }
    return true;
  }

  Future<void> _load(int generation) async {
    await Future.wait([
      _loadUser(generation),
      _loadPriorities(generation),
      _loadWater(generation),
    ]);
    if (_isCurrent(generation)) {
      _pending = null;
      _notify();
    }
  }

  Future<void> _loadUser(int generation) async {
    try {
      final value = await _service.user();
      if (!_isCurrent(generation)) return;
      if (value.id != _userId) throw _inconsistentData();
      _user = value;
    } catch (error) {
      if (_isCurrent(generation)) userError = _message(error);
    } finally {
      if (_isCurrent(generation)) {
        userLoading = false;
        _notify();
      }
    }
  }

  Future<void> _loadPriorities(int generation) async {
    try {
      final value = await _service.priorities();
      if (_isCurrent(generation)) _priorities = value;
    } catch (error) {
      if (_isCurrent(generation)) prioritiesError = _message(error);
    } finally {
      if (_isCurrent(generation)) {
        prioritiesLoading = false;
        _notify();
      }
    }
  }

  Future<void> _loadWater(int generation) async {
    DateTime? resolvedDate;
    try {
      final value = await _service.water();
      if (!_isCurrent(generation)) return;
      _adoptDate(value.date);
      _water = value;
      _waterGeneration = generation;
      resolvedDate = value.date;
    } catch (error) {
      if (_isCurrent(generation)) {
        waterError = _message(error);
        sleepError = 'Não foi possível atualizar a data do resumo de sono.';
      }
    } finally {
      if (_isCurrent(generation)) {
        waterLoading = false;
        if (resolvedDate == null) sleepLoading = false;
        _notify();
      }
    }
    if (_isCurrent(generation) && resolvedDate != null) {
      await _requestSleep(resolvedDate, generation);
    }
  }

  /// Recebe a data civil validada de outro resumo da API (Alimentação).
  /// Uma Água válida no ciclo prevalece; um snapshot com erro não ancora uma
  /// nova consulta. Não usa o intervalo padrão do endpoint de Sono.
  Future<void> loadSleepForDate(DateTime fallbackDate, {bool force = false}) {
    if (_disposed || _userId == null || !_authStore.isAuthenticated) {
      return Future.value();
    }
    _discardExpiredSnapshot();
    final generation = _generation;
    if (waterLoading) {
      return (_pending ?? Future<void>.value()).then<void>((_) async {
        if (!_isCurrent(generation)) return;
        await loadSleepForDate(fallbackDate, force: force);
      });
    }
    final anchor = _waterGeneration == generation && waterError == null
        ? _water?.date
        : null;
    final target = _civilDay(anchor ?? fallbackDate);
    if (target.year < 1 || target.year > 9999) return Future.value();
    _adoptDate(target);
    if (!force &&
        sleepError == null &&
        _sleep?.start == target &&
        _sleep?.end == target) {
      return Future.value();
    }
    _started = true;
    return _requestSleep(target, generation, force: force);
  }

  Future<void> _requestSleep(
    DateTime target,
    int generation, {
    bool force = false,
  }) {
    if (!force && _sleepPending != null && _sleepRequestedDate == target) {
      return _sleepPending!;
    }
    final revision = ++_sleepRevision;
    _sleepRequestedDate = target;
    sleepLoading = true;
    sleepError = null;
    _notify();
    return _sleepPending = _loadSleep(target, generation, revision);
  }

  Future<void> _loadSleep(DateTime target, int generation, int revision) async {
    bool current() =>
        _isCurrent(generation) && revision == _sleepRevision && _date == target;
    try {
      final value = await _service.sleep(target);
      if (!current()) return;
      if (value.start != target || value.end != target) {
        throw _inconsistentData();
      }
      _sleep = value;
    } catch (error) {
      if (current()) sleepError = _message(error);
    } finally {
      if (current()) {
        sleepLoading = false;
        _sleepPending = null;
        _notify();
      }
    }
  }

  DateTime _businessDay() {
    final value = _clock().toUtc().subtract(const Duration(hours: 3));
    return _civilDay(value);
  }

  static DateTime _civilDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  bool _discardExpiredSnapshot() {
    final today = _businessDay();
    final changed = _observedDay != null && _observedDay != today;
    if (changed) {
      ++_generation;
      ++_sleepRevision;
      _pending = _sleepPending = null;
      _clearDailySnapshot();
      _clearLoading();
    }
    _observedDay = today;
    return changed;
  }

  void _adoptDate(DateTime value) {
    final target = _civilDay(value);
    if (_date != target) {
      ++_sleepRevision;
      _water = null;
      _sleep = null;
      _sleepPending = null;
      _sleepRequestedDate = null;
    }
    _date = target;
    _observedDay = _businessDay();
  }

  void _clearDailySnapshot() {
    _water = null;
    _sleep = null;
    _date = null;
    _observedDay = null;
    _sleepRequestedDate = null;
    _waterGeneration = -1;
  }

  void _clearLoading() {
    userLoading = prioritiesLoading = waterLoading = sleepLoading = false;
  }

  String _message(Object error) => FailureMessages.message(
    error,
    operation: FailureOperation.load,
    subject: 'seus resumos',
  );

  static ApiException _inconsistentData() => const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'A API retornou resumos inconsistentes.',
  );

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    ++_sleepRevision;
    _authStore.removeListener(_onAuthChanged);
    super.dispose();
  }
}
