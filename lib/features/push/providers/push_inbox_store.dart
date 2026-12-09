import 'package:flutter/foundation.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../data/push_api_service.dart';
import '../models/push_inbox.dart';

class PushInboxStore extends ChangeNotifier {
  PushInboxStore(this._api, this._auth) : _token = _auth.token {
    _auth.addListener(_sessionChanged);
  }

  final PushApiService _api;
  final AuthStore _auth;
  String? _token;
  List<PushInboxItem> _items = const [];
  int _unread = 0, _loadVersion = 0;
  int? _cursor;
  Future<void> _writes = Future.value();
  Future<void> _mealWrites = Future.value();
  final _pendingMealNotices = <(int, String), bool>{};
  bool _loaded = false, _loading = false, _changing = false, _disposed = false;
  String? _error;

  List<PushInboxItem> get items => _items;
  int get unread => _unread;
  bool get loaded => _loaded;
  bool get loading => _loading;
  bool get changing => _changing;
  bool get hasMore => _cursor != null;
  String? get error => _error;

  Future<void> refresh({int? expectedId}) => _load(expectedId: expectedId);

  Future<void> recordMealReady(
    int analysisId,
    String completedAtUtc, {
    bool read = false,
  }) {
    final token = _token;
    if (token == null || !_current(token)) return Future.value();
    final key = (analysisId, completedAtUtc);
    _pendingMealNotices[key] = read || _pendingMealNotices[key] == true;
    return refresh();
  }

  Future<void> _flushMealNotices(String token) =>
      _mealWrites = _mealWrites.then((_) async {
        if (!_current(token)) return;
        for (final entry in _pendingMealNotices.entries.toList()) {
          if (!_current(token)) return;
          final (analysisId, completedAtUtc) = entry.key;
          try {
            await _api.recordMealReady(
              analysisId,
              completedAtUtc,
              token,
              read: entry.value,
            );
          } catch (error) {
            if (error is! ApiException ||
                !error.isApiNotFound('meal_ready_notice_unavailable')) {
              continue;
            }
          }
          if (_current(token) &&
              _pendingMealNotices[entry.key] == entry.value) {
            _pendingMealNotices.remove(entry.key);
          }
        }
      });

  Future<void> loadMore() async {
    if (!_loading && _cursor != null) await _load(before: _cursor);
  }

  Future<void> _load({int? before, int? expectedId}) async {
    final token = _token;
    if (token == null || !_auth.isAuthenticated || _disposed) return;
    final version = ++_loadVersion;
    bool isCurrent() => _current(token) && version == _loadVersion;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      if (before == null && _pendingMealNotices.isNotEmpty) {
        await _flushMealNotices(token);
        if (!isCurrent()) return;
      }
      var page = await _api.inbox(before: before);
      // O evento do Firebase pode anteceder a confirmação da API.
      for (final delay in [300, 750]) {
        if (!isCurrent() ||
            expectedId == null ||
            page.items.any((item) => item.id == expectedId)) {
          break;
        }
        await Future<void>.delayed(Duration(milliseconds: delay));
        if (!isCurrent()) return;
        page = await _api.inbox(before: before);
      }
      if (!isCurrent()) return;
      _items = List.unmodifiable(
        before == null ? page.items : [..._items, ...page.items],
      );
      _unread = page.unread;
      _cursor = page.nextCursor;
      _loaded = true;
      if (_pendingMealNotices.isNotEmpty) {
        _error =
            'Um aviso de análise ainda precisa ser salvo. Atualize para tentar novamente.';
      }
    } catch (error) {
      if (isCurrent()) {
        _error = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'as notificações',
        );
      }
    } finally {
      if (isCurrent()) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> markRead(int id) => _update(
    (token) => _api.read(id, token),
    expectedId: _items.any((item) => item.id == id) ? null : id,
  );

  Future<void> updateAll({required bool archive}) async {
    if (_items.isEmpty) return;
    final throughId = _items.first.id;
    await _update(
      (token) => _api.updateInbox(throughId, token, archive: archive),
    );
  }

  Future<void> _update(
    Future<void> Function(String token) change, {
    int? expectedId,
  }) {
    final token = _token;
    if (token == null || !_current(token)) return Future.value();
    _writes = _writes.then((_) async {
      if (!_current(token)) return;
      _changing = true;
      _error = null;
      notifyListeners();
      try {
        await change(token);
        if (_current(token)) await refresh(expectedId: expectedId);
      } catch (error) {
        if (_current(token)) {
          _error = FailureMessages.message(
            error,
            operation: FailureOperation.save,
            subject: 'as notificações',
          );
        }
      } finally {
        if (_current(token)) {
          _changing = false;
          notifyListeners();
        }
      }
    });
    return _writes;
  }

  bool _current(String token) =>
      !_disposed && _token == token && _auth.isAuthenticated;

  void _sessionChanged() {
    if (_token == _auth.token) return;
    _token = _auth.token;
    _loadVersion++;
    _writes = Future.value();
    _mealWrites = Future.value();
    _pendingMealNotices.clear();
    _items = const [];
    _unread = 0;
    _cursor = null;
    _loaded = false;
    _loading = false;
    _changing = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
