import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../auth/providers/auth_store.dart';
import '../data/firebase_push_service.dart';
import '../data/push_api_service.dart';
import '../data/push_device_storage.dart';
import '../models/push_notice.dart';

class PushStore extends ChangeNotifier {
  PushStore(
    this._service,
    this._auth,
    this._api, {
    PushDeviceStorage storage = const PushDeviceStorage(),
  }) : _storage = storage,
       _sessionToken = _auth.token {
    _auth.addListener(_sessionChanged);
  }

  final FirebasePushService _service;
  final AuthStore _auth;
  final PushApiService _api;
  final PushDeviceStorage _storage;
  final _openedIds = <String>{};
  final _foregroundIds = <Object>{};
  String? _sessionToken;
  PushNotice? _pendingOpen, _foreground;
  bool _disposed = false, _busy = false, _failed = false;
  AuthorizationStatus? _permission;
  String? _installationId;
  String? _deviceKey, _logoutToken;
  bool _enabled = false, _sdkUnregistered = false;
  Future<void> _syncQueue = Future.value();
  ({String token, String? fid})? _lastSynced;

  bool get busy => _busy;
  bool get failed => _failed;
  AuthorizationStatus? get permission => _permission;
  String? get installationId => _installationId;
  bool get enabled => _enabled;
  bool get registered =>
      _enabled &&
      allowed &&
      _installationId != null &&
      _lastSynced == (token: _auth.token, fid: _installationId);
  bool get allowed =>
      _permission == AuthorizationStatus.authorized ||
      _permission == AuthorizationStatus.provisional;

  Future<void> refresh() => _refresh();
  Future<void> setEnabled(bool value) => _refresh(enable: value);
  Future<void> requestPermission() => _refresh(request: true);
  Future<void> playForegroundSound() => _service.playForegroundSound();

  Future<void> _refresh({bool? enable, bool request = false}) async {
    if (_busy || _disposed) return;
    _busy = true;
    _failed = false;
    notifyListeners();
    try {
      if (_deviceKey == null) {
        final device = await _storage.read();
        _deviceKey = device.installationKey;
        _enabled = device.enabled;
      }
      if (_disposed) return;
      if (enable != null && enable != _enabled) {
        await _storage.saveEnabled(enable);
        _enabled = enable;
        if (!enable) {
          _pendingOpen = null;
          _foreground = null;
        }
      }
      await _service.start(
        onForeground: _onForeground,
        onOpened: _onOpened,
        onRegistration: _onRegistration,
        onError: _onError,
      );
      if (_disposed) return;
      _permission = await _service.permission(
        request: _enabled && (request || enable == true),
      );
      if (_disposed) return;
      if (_enabled && allowed) {
        _sdkUnregistered = false;
        final pendingSync = _syncQueue;
        await _service.updateRegistration(allowed: true);
        await (pendingSync == _syncQueue ? _sync() : _syncQueue);
      } else {
        _installationId = null;
        await Future.wait([
          _sync(),
          if (allowed && !_sdkUnregistered)
            _service.unregister().then((_) => _sdkUnregistered = true)
          else
            _service.updateRegistration(allowed: false),
        ]);
      }
    } catch (_) {
      _failed = true;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  bool belongsToSession(PushNotice notice) =>
      _enabled &&
      _logoutToken == null &&
      _auth.isAuthenticated &&
      _auth.token != null &&
      _auth.sessionInfo?.userId == notice.userId;

  PushNotice? takeOpen() {
    final notice = _pendingOpen;
    _pendingOpen = null;
    return notice != null && belongsToSession(notice) ? notice : null;
  }

  PushNotice? takeForeground() {
    final notice = _foreground;
    _foreground = null;
    return notice != null && belongsToSession(notice) ? notice : null;
  }

  void _onOpened(RemoteMessage message) {
    if (_disposed) return;
    final notice = PushNotice.fromMessage(message);
    if (notice == null || (!_restoring && !belongsToSession(notice))) {
      return;
    }
    final id = notice.messageId;
    if (id != null) {
      if (!_openedIds.add(id)) return;
      if (_openedIds.length > 32) _openedIds.remove(_openedIds.first);
    }
    _pendingOpen = notice;
    notifyListeners();
  }

  void _onForeground(RemoteMessage message) {
    if (_disposed || message.notification == null) return;
    final notice = PushNotice.fromMessage(message);
    if (notice == null || !belongsToSession(notice)) return;
    final id = notice.notificationId ?? notice.messageId;
    if (id != null) {
      if (!_foregroundIds.add(id)) return;
      if (_foregroundIds.length > 32) {
        _foregroundIds.remove(_foregroundIds.first);
      }
    }
    _foreground = notice;
    notifyListeners();
  }

  void _onRegistration(String? installationId) {
    if (_disposed || !_enabled || !allowed) return;
    _installationId = installationId;
    notifyListeners();
    unawaited(_sync());
  }

  void _onError() {
    if (_disposed) return;
    _failed = true;
    notifyListeners();
  }

  bool get _restoring =>
      _auth.status == AuthStatus.initializing ||
      _auth.status == AuthStatus.initializationFailed;

  Future<void> _sync() {
    final token = _auth.token;
    final deviceKey = _deviceKey;
    if (_disposed ||
        !_auth.isAuthenticated ||
        token == null ||
        deviceKey == null ||
        _logoutToken == token ||
        _permission == null) {
      return Future.value();
    }
    final op = _syncQueue.then((_) async {
      if (_disposed || _auth.token != token || _logoutToken == token) return;
      final fid = _enabled && allowed ? _installationId : null;
      if (_enabled && allowed && fid == null) return;
      final next = (token: token, fid: fid);
      if (_lastSynced == next) return;
      try {
        if (fid == null) {
          await _api.unregister(deviceKey, token);
        } else {
          await _api.register(deviceKey, fid, token);
        }
        if (!_disposed && _auth.token == token && _logoutToken != token) {
          _lastSynced = next;
        }
      } catch (_) {
        if (!_disposed && _auth.token == token && _logoutToken != token) {
          _failed = true;
        }
      }
      if (!_disposed) notifyListeners();
    });
    _syncQueue = op;
    return op;
  }

  Future<void> detachForLogout() async {
    final token = _auth.token;
    final key = _deviceKey;
    if (token == null || key == null) return;
    _logoutToken = token;
    _pendingOpen = null;
    _foreground = null;
    final detach = _syncQueue.then((_) async {
      try {
        await _api.unregister(key, token);
      } catch (_) {
        if (!_disposed && _auth.token == token && allowed) {
          try {
            await _service.unregister();
          } catch (_) {}
        }
      }
    });
    _syncQueue = detach;
    await detach.timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  void _sessionChanged() {
    final previous = _sessionToken;
    if ((previous != null && previous != _auth.token) ||
        (!_restoring && !_auth.isAuthenticated)) {
      _pendingOpen = null;
      _foreground = null;
      _openedIds.clear();
      _foregroundIds.clear();
    }
    _sessionToken = _auth.token;
    if (previous == _sessionToken) return;
    _logoutToken = null;
    _lastSynced = null;
    if (_auth.isAuthenticated) {
      unawaited(_busy ? _sync() : refresh());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _auth.removeListener(_sessionChanged);
    unawaited(_service.dispose());
    super.dispose();
  }
}
