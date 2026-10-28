import 'dart:async';

import 'package:flutter/foundation.dart';
import '../../../core/errors/failure_messages.dart';
import '../../records/models/record_models.dart';

import '../../auth/providers/auth_store.dart';
import '../../meals/models/nutrition_models.dart';
import '../../meals/providers/meal_store.dart';
import '../models/home_models.dart';
import 'home_store.dart';

/// Coordena apenas a apresentação dos resumos. Metas e nutrientes vêm da API.
class HomeDashboardStore extends ChangeNotifier {
  HomeDashboardStore({
    required this.home,
    required this.meals,
    required AuthStore auth,
  }) : _auth = auth,
       _token = auth.token {
    home.addListener(_changed);
    meals.addListener(_changed);
    auth.addListener(_changed);
  }

  final HomeStore home;
  final MealStore meals;
  final AuthStore _auth;
  String? _token;
  DateTime? _day, _latestDay;
  MealNutrition? _latestMeal;
  String? latestMealError;
  bool latestMealLoading = false,
      _latestLoaded = false,
      _latestDirty = true,
      _latestQueued = false;
  int _latestGeneration = 0, _homeRevision = -1, _mealRevision = -1;
  Future<void>? _latestPending;
  MealNutrition? get latestMeal => _same(_latestDay, date) ? _latestMeal : null;
  bool get latestMealEmpty =>
      _latestLoaded &&
      !latestMealLoading &&
      latestMealError == null &&
      latestMeal == null;
  int _generation = 0;
  bool _busy = false, _disposed = false, _alignmentQueued = false;
  Future<void>? _pending;

  DateTime? get date => _day ?? _referenceDay();
  bool get updating => _busy;
  bool get initial =>
      date == null &&
      home.status == HomeStatus.initial &&
      meals.dailySummary == null;
  HomeWaterSummary? get water =>
      _same(home.water?.date, date) ? home.water : null;
  HomeSleepSummary? get sleep =>
      _same(home.sleep?.start, date) && _same(home.sleep?.end, date)
      ? home.sleep
      : null;
  Json? get nutrition =>
      _same(meals.summaryDate, date) ? meals.dailySummary : null;
  bool get waterLoading => home.waterLoading || (_busy && water == null);
  bool get sleepLoading => home.sleepLoading || (_busy && sleep == null);
  bool get mealLoading => meals.summaryLoading || (_busy && nutrition == null);
  bool get hasRecords =>
      (water?.recordCount ?? 0) > 0 ||
      (sleep?.recordCount ?? 0) > 0 ||
      ((nutrition?['quantidadeRegistros'] as int?) ?? 0) > 0;

  static bool _same(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;
  static DateTime _civil(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  DateTime? _referenceDay() {
    final water = home.water;
    if (water != null && home.waterError == null && !home.waterLoading) {
      return _civil(water.date);
    }
    if (meals.summaryDate != null &&
        meals.summaryError == null &&
        !meals.summaryLoading) {
      return _civil(meals.summaryDate!);
    }
    return home.date == null && meals.summaryDate == null ? null : _day;
  }

  void _changed() {
    if (_disposed) return;
    if (_token != _auth.token || !_auth.isAuthenticated) {
      _token = _auth.token;
      ++_generation;
      _day = null;
      _busy = false;
      _pending = null;
      _clearLatest();
    } else {
      if (_homeRevision != home.refreshRevision ||
          _mealRevision != meals.mutationRevision) {
        _homeRevision = home.refreshRevision;
        _mealRevision = meals.mutationRevision;
        _latestDirty = true;
        ++_latestGeneration;
        _latestPending = null;
        latestMealLoading = false;
      }
      final reference = _referenceDay();
      if (home.date == null && meals.summaryDate == null) {
        _day = null;
        if (_latestDay != null) _clearLatest();
      }
      if (reference != null && !_same(_day, reference)) {
        final changedDay = _day != null;
        _day = reference;
        _clearLatest();
        if (changedDay && !_busy) _queueAlignment();
      }
      // Leituras após uma gravação também podem retornar o dia padrão do
      // servidor. Alinhar mesmo quando a data de Água não precisou mudar.
      if (!_busy &&
          reference != null &&
          !meals.summaryLoading &&
          meals.summaryError == null &&
          meals.summaryDate != null &&
          !_same(meals.summaryDate, reference)) {
        _queueAlignment();
      }
    }
    if (!_busy &&
        _auth.isAuthenticated &&
        date != null &&
        !home.waterLoading &&
        !meals.summaryLoading &&
        (_latestDirty || !_same(_latestDay, date))) {
      _queueLatest();
    }
    notifyListeners();
  }

  void _clearLatest() {
    ++_latestGeneration;
    _latestPending = null;
    _latestDay = null;
    _latestMeal = null;
    latestMealError = null;
    latestMealLoading = false;
    _latestLoaded = false;
    _latestDirty = true;
  }

  void _queueLatest() {
    if (_latestQueued) return;
    _latestQueued = true;
    scheduleMicrotask(() {
      _latestQueued = false;
      if (!_disposed &&
          _auth.isAuthenticated &&
          !_busy &&
          !home.waterLoading &&
          !meals.summaryLoading) {
        unawaited(loadLatestMeal());
      }
    });
  }

  Future<void> loadLatestMeal({bool force = false}) {
    final day = date;
    if (_disposed || !_auth.isAuthenticated || day == null) {
      return Future.value();
    }
    if (_latestPending != null && !force) return _latestPending!;
    if (!_same(_latestDay, day)) _clearLatest();
    if (!force && _latestLoaded && !_latestDirty) return Future.value();
    _latestDay = day;
    _latestDirty = false;
    latestMealError = null;
    if (nutrition?['quantidadeRegistros'] == 0 &&
        meals.summaryError == null &&
        !meals.summaryLoading) {
      _latestMeal = null;
      _latestLoaded = true;
      latestMealLoading = false;
      notifyListeners();
      return Future.value();
    }
    final generation = ++_latestGeneration;
    latestMealLoading = true;
    notifyListeners();
    return _latestPending = _loadLatest(day, generation, _token);
  }

  Future<void> _loadLatest(DateTime day, int generation, String? token) async {
    bool valid() =>
        !_disposed &&
        _auth.isAuthenticated &&
        _auth.token == token &&
        _token == token &&
        generation == _latestGeneration &&
        _same(date, day);
    try {
      final result = await meals.service.list(
        RecordRange(day, day),
        pageSize: 1,
      );
      if (!valid()) return;
      if (result.page != 1 ||
          result.pageSize != 1 ||
          result.items.length > 1 ||
          result.items.any((item) => !_same(item.dateTime, day))) {
        throw invalidRecordData();
      }
      _latestMeal = result.items.firstOrNull;
    } catch (error) {
      if (valid()) {
        latestMealError = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'a última refeição',
        );
      }
    } finally {
      if (valid()) {
        _latestLoaded = true;
        latestMealLoading = false;
        _latestPending = null;
        notifyListeners();
      }
    }
  }

  void _queueAlignment() {
    if (_alignmentQueued) return;
    _alignmentQueued = true;
    scheduleMicrotask(() {
      _alignmentQueued = false;
      if (!_disposed && _auth.isAuthenticated) unawaited(refresh());
    });
  }

  Future<void> refresh({bool force = false}) {
    if (_disposed || !_auth.isAuthenticated) return Future.value();
    if (_pending != null && !force) return _pending!;
    final generation = ++_generation;
    _busy = true;
    notifyListeners();
    final operation = _load(generation, force);
    _pending = operation;
    return operation;
  }

  bool _current(int generation) =>
      !_disposed &&
      generation == _generation &&
      _auth.isAuthenticated &&
      _token == _auth.token;

  Future<void> _load(int generation, bool force) async {
    try {
      await Future.wait([
        home.refresh(force: force),
        meals.loadSummary(force: force),
      ]);
      if (!_current(generation)) return;
      final day = _referenceDay();
      if (day == null) return;
      _day = day;
      notifyListeners();
      if (home.waterError != null || home.water == null) {
        await home.loadSleepForDate(day, force: true);
      }
      if (!_current(generation)) return;
      if (!_same(meals.summaryDate, day) && meals.summaryError == null) {
        await meals.loadSummary(force: true, date: day);
      }
      if (_current(generation)) await loadLatestMeal(force: true);
    } finally {
      if (_current(generation)) {
        _busy = false;
        _pending = null;
        notifyListeners();
      }
    }
  }

  Future<void> retryMeals() async {
    final generation = _generation;
    await meals.loadSummary(force: true, date: date);
    if (_current(generation) &&
        (home.waterError != null || home.water == null) &&
        meals.summaryDate != null) {
      _day = _civil(meals.summaryDate!);
      await home.loadSleepForDate(_day!, force: true);
    }
    if (_current(generation)) await loadLatestMeal(force: true);
  }

  Future<void> retrySleep() => date == null
      ? refresh(force: true)
      : home.loadSleepForDate(date!, force: true);

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    ++_latestGeneration;
    home.removeListener(_changed);
    meals.removeListener(_changed);
    _auth.removeListener(_changed);
    super.dispose();
  }
}
