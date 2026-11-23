import 'package:flutter/foundation.dart';

import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../data/reminder_api_service.dart';
import '../models/reminder.dart';

class ReminderStore extends ChangeNotifier {
  ReminderStore(this._api, this._auth) : _token = _auth.token {
    _auth.addListener(_sessionChanged);
  }

  final ReminderApiService _api;
  final AuthStore _auth;
  String? _token;
  ReminderAgenda? _agenda;
  String? _loadError, _writeError;
  Future<void>? _pendingRead;
  int _readVersion = 0;
  bool _saving = false, _disposed = false;

  ReminderAgenda? get agenda => _agenda;
  String? get loadError => _loadError;
  String? get writeError => _writeError;
  bool get loading => _pendingRead != null;
  bool get saving => _saving;

  Future<void> refresh() {
    final token = _token;
    if (token == null || !_isCurrent(token)) return Future.value();
    return _pendingRead ?? _load(token);
  }

  Future<void> _load(String token) {
    final version = ++_readVersion;
    _loadError = null;
    final operation = _fetch(token, version);
    _pendingRead = operation;
    notifyListeners();
    return operation;
  }

  Future<void> _fetch(String token, int version) async {
    bool current() => _isCurrent(token) && _readVersion == version;
    try {
      final result = await _api.getAgenda();
      if (current()) _agenda = result;
    } catch (error) {
      if (current()) {
        _loadError = FailureMessages.message(
          error,
          operation: FailureOperation.load,
          subject: 'os lembretes',
        );
      }
    } finally {
      if (current()) {
        _pendingRead = null;
        notifyListeners();
      }
    }
  }

  Future<bool> save(ReminderDraft draft, {int? id}) =>
      _write(() => _api.save(draft, id: id));

  Future<bool> setActive(Reminder reminder, bool active) =>
      _write(() => _api.setActive(reminder.id, active));

  Future<bool> setPaused(bool paused) => _write(
    () => _api.setPaused(paused),
    onConfirmed: () => _agenda = _agenda?.withPause(paused),
  );

  Future<bool> remove(Reminder reminder) =>
      _write(() => _api.remove(reminder.id));

  Future<bool> _write(
    Future<void> Function() operation, {
    VoidCallback? onConfirmed,
  }) async {
    final token = _token;
    if (token == null || _saving || !_isCurrent(token)) return false;
    _saving = true;
    _writeError = null;
    notifyListeners();
    try {
      await operation();
      if (!_isCurrent(token)) return false;
      onConfirmed?.call();
      // Descarte qualquer leitura que começou antes da alteração confirmada.
      await _load(token);
      return _isCurrent(token);
    } catch (error) {
      if (_isCurrent(token)) {
        _writeError = FailureMessages.message(
          error,
          operation: FailureOperation.save,
          subject: 'a alteração',
        );
      }
      return false;
    } finally {
      if (_isCurrent(token)) {
        _saving = false;
        notifyListeners();
      }
    }
  }

  bool _isCurrent(String token) =>
      !_disposed && _token == token && _auth.isAuthenticated;

  void _sessionChanged() {
    if (_token == _auth.token) return;
    _token = _auth.token;
    _agenda = null;
    _loadError = null;
    _writeError = null;
    _pendingRead = null;
    _saving = false;
    _readVersion++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
