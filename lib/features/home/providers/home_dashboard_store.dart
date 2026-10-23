import 'dart:async';

import 'package:flutter/foundation.dart';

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
  DateTime? _day;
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
    } else {
      final reference = _referenceDay();
      if (home.date == null && meals.summaryDate == null) _day = null;
      if (reference != null && !_same(_day, reference)) {
        final changedDay = _day != null;
        _day = reference;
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
    notifyListeners();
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
  }

  Future<void> retrySleep() => date == null
      ? refresh(force: true)
      : home.loadSleepForDate(date!, force: true);

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    home.removeListener(_changed);
    meals.removeListener(_changed);
    _auth.removeListener(_changed);
    super.dispose();
  }
}
