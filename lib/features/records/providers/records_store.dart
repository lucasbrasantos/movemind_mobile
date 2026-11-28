import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../../home/models/home_models.dart';
import '../../sleep/data/sleep_service.dart';
import '../../sleep/models/sleep_record.dart';
import '../../water/data/water_service.dart';
import '../../water/models/water_record.dart';
import '../../meals/data/meal_service.dart';
import '../../meals/models/nutrition_models.dart';
import '../models/record_models.dart';

enum RecordsStatus { initial, loading, ready, error }

class RecordsFeed {
  RecordsFeed(this.range, {this.rollingDays = 1, this.byWakeDate = false});
  final bool byWakeDate;
  int? rollingDays;
  double scrollOffset = 0;
  HomeWaterSummary? water;
  HomeSleepSummary? sleep;
  Json? nutrition;
  bool dayLoading = false, dayVisited = false;
  String? dayError;
  int _dayGeneration = 0;
  Future<bool>? _dayPending;
  RecordRange range;
  List<HabitRecord> _items = [];
  List<HabitRecord> get items => List.unmodifiable(_items);
  RecordsStatus status = RecordsStatus.initial;
  String? error;
  int page = 0, totalItems = 0, totalPages = 0;
  bool loadingMore = false, dirty = false;
  int _generation = 0;
  Future<bool>? _pending;
  bool get hasMore => page < totalPages;

  DateTime dateTimeFor(HabitRecord item) =>
      byWakeDate && item is SleepRecord ? item.end : item.dateTime;

  bool includes(HabitRecord item) {
    final day = recordDay(dateTimeFor(item));
    return !day.isBefore(range.start) && !day.isAfter(range.end);
  }
}

class RecordMutation<T extends HabitRecord> {
  const RecordMutation({
    this.confirmed = false,
    this.record,
    this.error,
    this.uncertain = false,
    this.refreshPending = false,
  });
  final bool confirmed, uncertain, refreshPending;
  final T? record;
  final String? error;
}

/// State shared by the focused forms and the lazy history tab. No disk cache
/// or queued writes: all confirmed mutations come from the authenticated API.
class RecordsStore extends ChangeNotifier {
  RecordsStore({
    required WaterService water,
    required SleepService sleep,
    required AuthStore authStore,
    required Future<bool> Function() refreshHome,
    MealService? meals,
    DateTime Function()? clock,
  }) : _water = water,
       _meals = meals,
       _sleep = sleep,
       _auth = authStore,
       _refreshHome = refreshHome,
       _clock = clock ?? brasiliaNow {
    _readSession();
    _resetFeeds();
    _auth.addListener(_sessionChanged);
  }
  final WaterService _water;
  final MealService? _meals;
  final SleepService _sleep;
  final AuthStore _auth;
  final Future<bool> Function() _refreshHome;
  final DateTime Function() _clock;
  final Map<RecordHabit, RecordsFeed> _feeds = {};
  final Map<RecordHabit, Set<RecordsFeed>> _reviewFeeds = {};
  final Set<String> _busy = {};
  int? _owner;
  String? _token;
  int _session = 0, _summaryGeneration = 0, _updateRevision = 0;
  bool _disposed = false;
  HomeWaterSummary? waterSummary;
  bool summaryLoading = false;
  String? summaryError, refreshWarning;
  Future<bool>? _summaryPending;

  RecordsFeed feed(RecordHabit habit) => _feeds[habit]!;
  DateTime get today => recordDay(_clock());
  bool isBusy(RecordHabit habit, int? id) => _busy.contains(_key(habit, id));
  String _key(RecordHabit habit, int? id) => '${habit.name}:${id ?? 'new'}';
  void _readSession() {
    _owner = _auth.isAuthenticated
        ? _auth.sessionInfo?.userId ?? _auth.user?.id
        : null;
    _token = _auth.isAuthenticated ? _auth.token : null;
  }

  Iterable<RecordsFeed> _allFeeds(RecordHabit habit) sync* {
    yield feed(habit);
    yield* _reviewFeeds[habit] ?? <RecordsFeed>{};
  }

  RecordsFeed openReview(
    RecordHabit habit,
    DateTime date, {
    bool byWakeDate = false,
  }) {
    final view = RecordsFeed(
      RecordRange(date, date),
      rollingDays: null,
      byWakeDate: habit == RecordHabit.sleep && byWakeDate,
    );
    (_reviewFeeds[habit] ??= {}).add(view);
    return view;
  }

  void closeReview(RecordHabit habit, RecordsFeed view) {
    if (_reviewFeeds[habit]?.remove(view) != true) return;
    ++view._generation;
    ++view._dayGeneration;
  }

  void _resetFeeds() {
    _reviewFeeds.clear();
    for (final habit in RecordHabit.values) {
      _feeds[habit] = RecordsFeed(RecordRange.days(_clock(), 1));
    }
  }

  void _sessionChanged() {
    final owner = _owner, token = _token;
    _readSession();
    if (owner == _owner && token == _token) return;
    _session++;
    _summaryGeneration++;
    _busy.clear();
    waterSummary = null;
    summaryLoading = false;
    summaryError = refreshWarning = null;
    _summaryPending = null;
    _resetFeeds();
    _notify();
  }

  bool _current(int session) =>
      !_disposed &&
      _session == session &&
      _owner != null &&
      _auth.isAuthenticated &&
      _auth.token == _token;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> ensureLoaded(
    RecordHabit habit, {
    RecordsFeed? view,
    bool force = false,
  }) {
    final current = view ?? feed(habit);
    final days = current.rollingDays;
    final now = recordDay(_clock());
    if (days != null && current.range.end != now) {
      return setRange(
        habit,
        RecordRange.days(now, days),
        view: current,
        rollingDays: days,
      );
    }
    if (force) return refresh(habit, view: current, force: true);
    if (current.status == RecordsStatus.ready && !current.dirty) {
      return Future.value(true);
    }
    return refresh(habit, view: current);
  }

  Future<bool> setRange(
    RecordHabit habit,
    RecordRange range, {
    RecordsFeed? view,
    int? rollingDays,
  }) {
    final current = view ?? feed(habit);
    current.rollingDays = rollingDays;
    current.scrollOffset = 0;
    ++current._dayGeneration;
    current._dayPending = null;
    current.water = null;
    current.sleep = null;
    current.nutrition = null;
    current.dayLoading = false;
    current.dayError = null;
    current.range = range;
    current._items = [];
    current.page = current.totalItems = current.totalPages = 0;
    return refresh(habit, force: true, view: current);
  }

  Future<bool> refresh(
    RecordHabit habit, {
    bool force = false,
    RecordsFeed? view,
  }) {
    if (!_current(_session)) return Future.value(false);
    final current = view ?? feed(habit);
    if (current._pending != null && !force) return current._pending!;
    final generation = ++current._generation;
    current.loadingMore = false;
    current.status = RecordsStatus.loading;
    current.error = null;
    _notify();
    return current._pending = _load(habit, current, generation, _session, 1);
  }

  Future<bool> loadMore(RecordHabit habit, {RecordsFeed? view}) {
    final current = view ?? feed(habit);
    if (!_current(_session) ||
        current._pending != null ||
        !current.hasMore ||
        current.dirty) {
      return Future.value(false);
    }
    final generation = ++current._generation;
    current.loadingMore = true;
    current.error = null;
    _notify();
    return current._pending = _load(
      habit,
      current,
      generation,
      _session,
      current.page + 1,
    );
  }

  Future<bool> _load(
    RecordHabit habit,
    RecordsFeed current,
    int generation,
    int session,
    int page,
  ) async {
    bool valid() => _current(session) && current._generation == generation;
    try {
      final RecordPage<HabitRecord> result = switch (habit) {
        RecordHabit.water => await _water.list(current.range, page: page),
        RecordHabit.sleep => await _sleep.list(
          current.range,
          page: page,
          byWakeDate: current.byWakeDate,
        ),
        RecordHabit.meal => await _meals!.list(current.range, page: page),
      };
      if (!valid()) return false;
      if (result.page != page) throw invalidRecordData();
      final items = page == 1 ? <HabitRecord>[] : [...current._items];
      final ids = items.map((item) => item.id).toSet();
      for (final item in result.items) {
        if (!current.includes(item)) {
          throw invalidRecordData();
        }
        if (ids.add(item.id)) items.add(item);
      }
      current._items = items;
      current.page = result.page;
      current.totalItems = result.totalItems;
      current.totalPages = result.totalPages;
      current.status = RecordsStatus.ready;
      current.dirty = false;
      return true;
    } catch (error) {
      if (!valid()) return false;
      current.status = current._items.isEmpty
          ? RecordsStatus.error
          : RecordsStatus.ready;
      current.error = _message(
        error,
        'Não foi possível carregar os registros.',
      );
      return false;
    } finally {
      if (valid()) {
        current._pending = null;
        current.loadingMore = false;
        _notify();
      }
    }
  }

  Future<bool> loadDaySummary(
    RecordHabit habit, {
    RecordsFeed? view,
    bool force = false,
  }) {
    if (!_current(_session)) return Future.value(false);
    final current = view ?? feed(habit);
    if (current.range.start != current.range.end) {
      ++current._dayGeneration;
      current._dayPending = null;
      current.water = null;
      current.sleep = null;
      current.nutrition = null;
      current.dayError = null;
      current.dayLoading = false;
      return Future.value(true);
    }
    if (!force && current._dayPending != null) return current._dayPending!;
    current.dayVisited = true;
    current.dayLoading = true;
    current.dayError = null;
    final generation = ++current._dayGeneration;
    _notify();
    return current._dayPending = _loadDay(habit, current, generation, _session);
  }

  Future<bool> _loadDay(
    RecordHabit habit,
    RecordsFeed view,
    int generation,
    int session,
  ) async {
    final day = view.range.start;
    bool valid() =>
        _current(session) &&
        view._dayGeneration == generation &&
        view.range.start == day &&
        view.range.end == day;
    try {
      switch (habit) {
        case RecordHabit.water:
          final value = await _water.summary(date: day);
          if (!valid()) return false;
          if (recordDay(value.date) != day) throw invalidRecordData();
          view.water = value;
        case RecordHabit.sleep:
          final value = await _sleep.summary(day, byWakeDate: view.byWakeDate);
          if (!valid()) return false;
          if (recordDay(value.start) != day || recordDay(value.end) != day) {
            throw invalidRecordData();
          }
          view.sleep = value;
        case RecordHabit.meal:
          final value = await _meals!.summary(day);
          if (!valid()) return false;
          if (validateMealSummary(value) != day) throw invalidRecordData();
          view.nutrition = value;
      }
      return true;
    } catch (error) {
      if (valid()) {
        view.dayError = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'o resumo',
        );
      }
      return false;
    } finally {
      if (valid()) {
        view.dayLoading = false;
        view._dayPending = null;
        _notify();
      }
    }
  }

  Future<bool> loadWaterSummary({bool force = false}) {
    if (!_current(_session)) return Future.value(false);
    if (_summaryPending != null && !force) return _summaryPending!;
    final generation = ++_summaryGeneration;
    summaryLoading = true;
    summaryError = null;
    _notify();
    return _summaryPending = _loadSummary(generation, _session);
  }

  Future<bool> _loadSummary(int generation, int session) async {
    bool valid() => _current(session) && generation == _summaryGeneration;
    try {
      final summary = await _water.summary();
      if (!valid()) return false;
      waterSummary = summary;
      return true;
    } catch (error) {
      if (valid()) {
        summaryError = _message(
          error,
          'Não foi possível atualizar o progresso.',
        );
      }
      return false;
    } finally {
      if (valid()) {
        summaryLoading = false;
        _summaryPending = null;
        _notify();
      }
    }
  }

  Future<RecordMutation<WaterRecord>> saveWater(WaterDraft draft, {int? id}) {
    final error = draft.validate();
    if (error != null) return Future.value(RecordMutation(error: error));
    return _write(
      RecordHabit.water,
      id,
      () => _water.save(draft, id: id),
      creating: id == null,
    );
  }

  Future<RecordMutation<SleepRecord>> saveSleep(SleepDraft draft, {int? id}) {
    final error = draft.validate();
    if (error != null) return Future.value(RecordMutation(error: error));
    return _write(
      RecordHabit.sleep,
      id,
      () => _sleep.save(draft, id: id),
      creating: id == null,
    );
  }

  Future<RecordMutation<HabitRecord>> delete(HabitRecord record) =>
      _write(record.habit, record.id, () async {
        switch (record.habit) {
          case RecordHabit.water:
            await _water.delete(record.id);
          case RecordHabit.sleep:
            await _sleep.delete(record.id);
          case RecordHabit.meal:
            throw StateError('Use a operação recuperável de alimentação.');
        }
        return record;
      }, deleting: true);

  Future<RecordMutation<T>> _write<T extends HabitRecord>(
    RecordHabit habit,
    int? id,
    Future<T> Function() write, {
    bool creating = false,
    bool deleting = false,
  }) async {
    final session = _session, key = _key(habit, id);
    if (!_current(session) || !_busy.add(key)) return const RecordMutation();
    refreshWarning = null;
    _notify();
    try {
      final record = await write();
      if (!_current(session)) return const RecordMutation();
      if (record.habit != habit || id != null && record.id != id) {
        throw invalidRecordData();
      }
      final updateRevision = ++_updateRevision;
      final updates = <Future<bool>>[
        ..._invalidateHabit(habit, record: record, deleting: deleting),
        if (habit == RecordHabit.water && waterSummary != null)
          loadWaterSummary(force: true),
        _refreshHomeSafely(session),
      ];
      final successful = (await Future.wait(updates)).every((value) => value);
      if (!_current(session)) return const RecordMutation();
      if (updateRevision == _updateRevision) {
        refreshWarning = successful
            ? null
            : 'Operação confirmada. Atualização dos dados pendente.';
      }
      return RecordMutation(
        confirmed: true,
        record: record,
        refreshPending: !successful,
      );
    } catch (error) {
      if (!_current(session)) return const RecordMutation();
      final uncertain =
          creating && (error is! ApiException || error.uncertainWrite);
      final message = uncertain
          ? 'Não foi possível confirmar o registro. Ele pode ter sido salvo; consulte o histórico antes de enviar novamente.'
          : FailureMessages.message(
              error,
              operation: deleting
                  ? FailureOperation.remove
                  : FailureOperation.save,
            );
      if (deleting) {
        // The notice may disappear; the unresolved operation stays discoverable
        // in the history. Its retry action only reads the server.
        for (final current in _allFeeds(habit)) {
          current.error = message;
          current.dirty = true;
        }
      }
      return RecordMutation(uncertain: uncertain, error: message);
    } finally {
      if (_current(session)) {
        _busy.remove(key);
        _notify();
      }
    }
  }

  List<Future<bool>> _invalidateHabit(
    RecordHabit habit, {
    HabitRecord? record,
    bool deleting = false,
  }) {
    final updates = <Future<bool>>[];
    for (final current in _allFeeds(habit)) {
      final visited = current.status != RecordsStatus.initial;
      if (record != null) {
        current._items = [
          for (final item in current._items)
            if (item.id != record.id)
              item
            else if (!deleting && current.includes(record))
              record,
        ];
        current._items.sort((a, b) {
          final date = current.dateTimeFor(b).compareTo(current.dateTimeFor(a));
          return date == 0 ? b.id.compareTo(a.id) : date;
        });
      }
      ++current._generation;
      current._pending = null;
      current.loadingMore = false;
      current.dirty = true;
      if (visited) updates.add(refresh(habit, force: true, view: current));
      if (current.dayVisited) {
        updates.add(loadDaySummary(habit, force: true, view: current));
      }
    }
    return updates;
  }

  Future<bool> _refreshHomeSafely(int session) async {
    if (!_current(session)) return false;
    try {
      return await _refreshHome();
    } catch (_) {
      return false;
    }
  }

  Future<void> mealMutationConfirmed() async {
    final session = _session;
    if (!_current(session)) return;
    final revision = ++_updateRevision;
    final results = await Future.wait([
      ..._invalidateHabit(RecordHabit.meal),
      _refreshHomeSafely(session),
    ]);
    if (!_current(session)) return;
    if (revision != _updateRevision) return;
    if (results.any((v) => !v)) {
      refreshWarning = 'Refeição confirmada. Atualização dos dados pendente.';
      _notify();
      throw StateError('Atualização pendente');
    }
    refreshWarning = null;
    _notify();
  }

  /// Targets only change daily summaries. Preserve historical pages, filters,
  /// scroll positions and pending editor drafts; no meal mutation is emitted.
  Future<bool> nutritionGoalsChanged() async {
    final session = _session;
    if (!_current(session)) return false;
    final reads = <Future<bool>>[];
    for (final current in _allFeeds(RecordHabit.meal)) {
      ++current._dayGeneration;
      current._dayPending = null;
      if (current.dayVisited) {
        reads.add(loadDaySummary(RecordHabit.meal, view: current, force: true));
      }
    }
    final results = await Future.wait(reads);
    return _current(session) && results.every((value) => value);
  }

  Future<bool> retryUpdates() async {
    final session = _session;
    final updateRevision = ++_updateRevision;
    if (!_current(session)) return false;
    final successful = (await Future.wait([
      for (final habit in RecordHabit.values)
        for (final current in _allFeeds(habit)) ...[
          if (current.status != RecordsStatus.initial)
            refresh(habit, force: true, view: current),
          if (current.dayVisited)
            loadDaySummary(habit, force: true, view: current),
        ],
      if (waterSummary != null || summaryError != null)
        loadWaterSummary(force: true),
      _refreshHomeSafely(session),
    ])).every((value) => value);
    if (!_current(session)) return false;
    if (updateRevision == _updateRevision) {
      refreshWarning = successful
          ? null
          : 'Operação confirmada. Atualização dos dados pendente.';
    }
    _notify();
    return successful;
  }

  String _message(Object error, String fallback) =>
      FailureMessages.message(error);
  @override
  void dispose() {
    _disposed = true;
    _session++;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
