import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../../profile/providers/nutrition_suggestion_store.dart';
import '../data/onboarding_service.dart';

class OnboardingStore extends ChangeNotifier {
  OnboardingStore(
    this._service, {
    AuthStore? auth,
    Future<void> Function()? onSaved,
  }) : _auth = auth,
       _onSaved = onSaved {
    _token = auth?.token;
    auth?.addListener(_authChanged);
  }
  final OnboardingService _service;
  final AuthStore? _auth;
  final Future<void> Function()? _onSaved;
  String? _token;
  int _revision = 0;
  bool _disposed = false;
  bool loading = false, busy = false;
  String? error, refreshWarning;
  Set<String> priorities = {};
  Map<String, dynamic>? profile, goals;
  final _confirmed = <String, String>{};
  final _uncertain = <String, Map<String, dynamic>>{};
  bool get uncertain => _uncertain.isNotEmpty;
  bool get canEstimate => _auth != null;
  bool confirmed(String scope, Map<String, dynamic> body) =>
      _confirmed[scope] == jsonEncode(body);

  NutritionSuggestionStore createSuggestionStore() =>
      NutritionSuggestionStore(auth: _auth!, request: _service.suggest);

  bool _current(int revision) =>
      !_disposed &&
      revision == _revision &&
      (_auth == null || _auth.isAuthenticated && _auth.token == _token);
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _authChanged() {
    final token = _auth!.isAuthenticated ? _auth.token : null;
    if (token == _token) return;
    _token = token;
    ++_revision;
    loading = busy = false;
    error = refreshWarning = null;
    priorities = {};
    profile = goals = null;
    _confirmed.clear();
    _uncertain.clear();
    _notify();
  }

  Future<bool> load() async {
    if (_disposed ||
        loading ||
        busy ||
        (_auth != null && !_auth.isAuthenticated)) {
      return false;
    }
    final revision = ++_revision;
    loading = true;
    error = null;
    _notify();
    try {
      final results = await Future.wait([
        _service.priorities(),
        _service.profile(),
        _service.goals(),
      ]);
      if (!_current(revision)) return false;
      priorities = (results[0]['tipos'] as List? ?? const [])
          .whereType<String>()
          .toSet();
      profile = results[1]['perfil'] is Map<String, dynamic>
          ? results[1]['perfil'] as Map<String, dynamic>
          : null;
      goals = results[2];
      // Consulta explícita reconcilia gravações incertas sem repetir PUT.
      for (final entry in _uncertain.entries) {
        if (_matches(entry.key, entry.value)) {
          _confirmed[entry.key] = jsonEncode(entry.value);
        }
      }
      _uncertain.clear();
      return true;
    } catch (cause) {
      if (_current(revision)) {
        error = FailureMessages.message(
          cause,
          operation: FailureOperation.load,
          subject: 'sua configuração',
        );
      }
      return false;
    } finally {
      if (_current(revision)) {
        loading = false;
        _notify();
      }
    }
  }

  bool _matches(String scope, Map<String, dynamic> body) {
    if (scope == 'food') {
      final resource = goals?['alimentacao'];
      if (resource is! Map<String, dynamic>) return false;
      return [
        resource['vigente'],
        resource['agendada'],
      ].whereType<Map<String, dynamic>>().any(
        (g) =>
            g['inicio'] == body['dataInicio'] &&
            [
              'caloriasKcal',
              'proteinasG',
              'carboidratosDisponiveisG',
              'gordurasG',
            ].every((k) => g[k] == body[k]),
      );
    }
    if (scope == 'agua' || scope == 'sono') {
      final input = body[scope] as Map<String, dynamic>;
      final candidates = [
        goals?[scope],
        ...((goals?['agendadas'] as List?) ?? []),
      ];
      return candidates.whereType<Map<String, dynamic>>().any(
        (g) =>
            (g['tipoHabitoNome'] as String?)?.toLowerCase() == scope &&
            g['inicio'] == input['dataInicio'] &&
            g['valorAlvo'] == input['valorAlvo'] &&
            g['unidade'] == input['unidade'] &&
            g['periodicidade'] == input['periodicidade'] &&
            g['fim'] == input['dataFim'],
      );
    }
    return false;
  }

  Future<bool> savePriorities(Set<String> types) => _save(
    'priorities',
    {'tipos': types.toList()..sort()},
    () => _service.savePriorities(types.toList()..sort()),
    (_) => priorities = {...types},
  );
  Future<bool> saveProfile(Map<String, dynamic> body) => _save(
    'profile',
    body,
    () => _service.saveProfile(body),
    (result) => profile = result,
  );
  Future<bool> saveGoals(Map<String, dynamic> body) {
    final scope = body['agua'] != null ? 'agua' : 'sono';
    return _save(
      scope,
      body,
      () => _service.saveGoals(body),
      (result) => goals = result,
    );
  }

  Future<bool> saveFoodGoals(Map<String, dynamic> body) => _save(
    'food',
    body,
    () => _service.saveFoodGoals(body),
    (result) => goals = {...?goals, 'alimentacao': result},
  );

  Future<bool> _save(
    String scope,
    Map<String, dynamic> body,
    Future<Map<String, dynamic>> Function() action,
    void Function(Map<String, dynamic>) apply,
  ) async {
    if (_disposed ||
        busy ||
        loading ||
        uncertain ||
        (_auth != null && !_auth.isAuthenticated)) {
      return false;
    }
    final fingerprint = jsonEncode(body);
    if (_confirmed[scope] == fingerprint) return true;
    final revision = ++_revision;
    busy = true;
    error = refreshWarning = null;
    _notify();
    try {
      final result = await action();
      if (!_current(revision)) return false;
      apply(result);
      _confirmed[scope] = fingerprint;
    } catch (cause) {
      if (!_current(revision)) return false;
      if (cause is ApiException &&
          (cause.uncertainWrite || cause.type == ApiErrorType.conflict)) {
        _uncertain[scope] = Map.of(body);
        error =
            'Não foi possível confirmar esta alteração. Consulte a configuração atual antes de salvar novamente; seu rascunho foi mantido.';
      } else {
        error = FailureMessages.message(
          cause,
          operation: FailureOperation.save,
        );
      }
      busy = false;
      _notify();
      return false;
    }
    try {
      await _onSaved?.call();
    } catch (_) {
      if (_current(revision)) {
        refreshWarning =
            'Configuração salva. A atualização dos resumos está pendente.';
      }
    }
    if (!_current(revision)) return false;
    busy = false;
    _notify();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    _auth?.removeListener(_authChanged);
    super.dispose();
  }
}
