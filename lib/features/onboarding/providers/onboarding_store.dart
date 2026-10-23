import 'package:flutter/foundation.dart';

import '../../../core/errors/failure_messages.dart';
import '../data/onboarding_service.dart';

class OnboardingStore extends ChangeNotifier {
  OnboardingStore(this._service);
  final OnboardingService _service;

  bool loading = false;
  bool busy = false;
  String? error;
  Set<String> priorities = {};
  Map<String, dynamic>? profile;
  Map<String, dynamic>? goals;

  Future<bool> load() async {
    if (loading) return false;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.priorities(),
        _service.profile(),
        _service.goals(),
      ]);
      priorities = (results[0]['tipos'] as List? ?? const [])
          .whereType<String>()
          .toSet();
      profile = results[1]['perfil'] is Map<String, dynamic>
          ? results[1]['perfil'] as Map<String, dynamic>
          : null;
      goals = results[2];
      return true;
    } catch (cause) {
      error = FailureMessages.message(
        cause,
        operation: FailureOperation.load,
        subject: 'sua configuração',
      );
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> savePriorities(Set<String> types) => _save(() async {
    await _service.savePriorities(types.toList()..sort());
    priorities = {...types};
  });

  Future<bool> saveProfile(Map<String, dynamic> body) => _save(() async {
    profile = await _service.saveProfile(body);
  });

  Future<bool> saveGoals(Map<String, dynamic> body) => _save(() async {
    goals = await _service.saveGoals(body);
  });

  Future<bool> _save(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (cause) {
      error = _message(cause);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _message(Object cause) =>
      FailureMessages.message(cause, operation: FailureOperation.save);
}
