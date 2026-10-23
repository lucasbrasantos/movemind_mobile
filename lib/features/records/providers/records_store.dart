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
import '../models/record_models.dart';

enum RecordsStatus { initial, loading, ready, error }

class RecordsFeed {
  RecordsFeed(this.range);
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
  DateTime get today => recordDay(waterSummary?.date ?? _clock());
  bool isBusy(RecordHabit habit, int? id) => _busy.contains(_key(habit, id));
  String _key(RecordHabit habit, int? id) => '${habit.name}:${id ?? 'new'}';
  void _readSession() {
    _owner = _auth.isAuthenticated
        ? _auth.sessionInfo?.userId ?? _auth.user?.id
        : null;
    _token = _auth.isAuthenticated ? _auth.token : null;
  }

  void _resetFeeds() {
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

  Future<bool> ensureLoaded(RecordHabit habit) {
    final current = feed(habit);
    if (current.status == RecordsStatus.ready && !current.dirty) {
      return Future.value(true);
    }
    return refresh(habit);
  }

  Future<bool> setRange(RecordHabit habit, RecordRange range) {
    final current = feed(habit);
    current.range = range;
    current._items = [];
    current.page = current.totalItems = current.totalPages = 0;
    return refresh(habit, force: true);
  }

  Future<bool> refresh(RecordHabit habit, {bool force = false}) {
    if (!_current(_session)) return Future.value(false);
    final current = feed(habit);
    if (current._pending != null && !force) return current._pending!;
    final generation = ++current._generation;
    current.loadingMore = false;
    current.status = RecordsStatus.loading;
    current.error = null;
    _notify();
    return current._pending = _load(habit, current, generation, _session, 1);
  }

  Future<bool> loadMore(RecordHabit habit) {
    final current = feed(habit);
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
        RecordHabit.sleep => await _sleep.list(current.range, page: page),
        RecordHabit.meal => await _meals!.list(current.range, page: page),
      };
      if (!valid()) return false;
      if (result.page != page) throw invalidRecordData();
      final items = page == 1 ? <HabitRecord>[] : [...current._items];
      final ids = items.map((item) => item.id).toSet();
      for (final item in result.items) {
        if (item.dateTime.isBefore(current.range.start) ||
            !item.dateTime.isBefore(
              current.range.end.add(const Duration(days: 1)),
            )) {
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
      final current = feed(habit);
      final updateRevision = ++_updateRevision;
      final visited = current.status != RecordsStatus.initial;
      // Apply only facts confirmed by the mutation response. Totals stay hidden
      // while dirty; pagination and aggregates are still read from the API.
      current._items = [
        for (final item in current._items)
          if (item.id != record.id)
            item
          else if (!deleting &&
              !record.dateTime.isBefore(current.range.start) &&
              record.dateTime.isBefore(
                current.range.end.add(const Duration(days: 1)),
              ))
            record,
      ];
      current._items.sort((a, b) {
        final date = b.dateTime.compareTo(a.dateTime);
        return date == 0 ? b.id.compareTo(a.id) : date;
      });
      ++current._generation;
      current._pending = null;
      current.loadingMore = false;
      current.dirty = true;
      final updates = <Future<bool>>[
        if (visited) refresh(habit, force: true),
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
        feed(habit).error = message;
        feed(habit).dirty = true;
      }
      return RecordMutation(uncertain: uncertain, error: message);
    } finally {
      if (_current(session)) {
        _busy.remove(key);
        _notify();
      }
    }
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
    final current = feed(RecordHabit.meal);
    ++current._generation;
    current._pending = null;
    current.loadingMore = false;
    current.dirty = true;
    final visited = current.status != RecordsStatus.initial;
    final results = await Future.wait([
      if (visited) refresh(RecordHabit.meal, force: true),
      _refreshHomeSafely(session),
    ]);
    if (!_current(session)) return;
    if (results.any((v) => !v)) {
      refreshWarning = 'Refeição confirmada. Atualização dos dados pendente.';
      _notify();
      throw StateError('Atualização pendente');
    }
    refreshWarning = null;
    _notify();
  }

  Future<bool> retryUpdates() async {
    final session = _session;
    final updateRevision = ++_updateRevision;
    if (!_current(session)) return false;
    final successful = (await Future.wait([
      for (final habit in RecordHabit.values)
        if (feed(habit).status != RecordsStatus.initial)
          refresh(habit, force: true),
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
