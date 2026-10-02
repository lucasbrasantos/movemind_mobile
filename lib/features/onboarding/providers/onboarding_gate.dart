import 'package:flutter/foundation.dart';

import '../../../core/storage/onboarding_storage.dart';
import '../../auth/providers/auth_store.dart';

class OnboardingGate extends ChangeNotifier {
  OnboardingGate({
    required AuthStore authStore,
    required OnboardingStorage storage,
    required this.enabled,
    required this.force,
  }) : _authStore = authStore,
       _storage = storage {
    _authStore.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthStore _authStore;
  final OnboardingStorage _storage;
  final bool enabled;
  final bool force;
  int? _userId;
  bool _ready = false;
  bool _show = false;
  int _generation = 0;

  bool readyFor(int? userId) =>
      !enabled || (userId != null && _userId == userId && _ready);
  bool get shouldShow => enabled && _show;

  void _onAuthChanged() {
    final userId = _authStore.status == AuthStatus.authenticated
        ? _authStore.sessionInfo?.userId
        : null;
    if (userId == _userId) return;
    _userId = userId;
    _ready = false;
    _show = false;
    final generation = ++_generation;
    notifyListeners();
    if (userId == null) return;
    if (!enabled) {
      _ready = true;
      notifyListeners();
      return;
    }
    _resolve(userId, generation);
  }

  Future<void> _resolve(int userId, int generation) async {
    bool complete;
    try {
      complete = await _storage.isComplete(userId);
    } catch (_) {
      complete = false;
    }
    if (generation != _generation) return;
    _show = force || !complete;
    _ready = true;
    notifyListeners();
  }

  Future<bool> complete() async {
    final userId = _userId;
    if (userId == null) return false;
    final generation = _generation;
    try {
      await _storage.markComplete(userId);
    } catch (_) {
      return false;
    }
    if (userId != _userId || generation != _generation) return false;
    _show = false;
    notifyListeners();
    return true;
  }

  void continueLater() {
    _show = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authStore.removeListener(_onAuthChanged);
    super.dispose();
  }
}
