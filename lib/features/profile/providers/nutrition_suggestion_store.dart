import 'package:flutter/foundation.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../models/nutrition_suggestion.dart';

/// Uma instância por formulário: dados transitórios não atravessam os fluxos.
class NutritionSuggestionStore extends ChangeNotifier {
  NutritionSuggestionStore({
    required AuthStore auth,
    required Future<NutritionSuggestion> Function(NutritionSuggestionInput)
    request,
  }) : _auth = auth,
       _request = request {
    _token = auth.token;
    auth.addListener(_authChanged);
  }
  final AuthStore _auth;
  final Future<NutritionSuggestion> Function(NutritionSuggestionInput) _request;
  String? _token;
  bool _disposed = false;
  int _revision = 0;
  bool loading = false;
  String? error;
  NutritionSuggestion? data;

  void _authChanged() {
    if (_auth.token == _token && _auth.isAuthenticated) return;
    _token = _auth.isAuthenticated ? _auth.token : null;
    clear();
  }

  void clear() {
    ++_revision;
    loading = false;
    error = null;
    data = null;
    if (!_disposed) notifyListeners();
  }

  Future<bool> estimate(NutritionSuggestionInput input) async {
    if (_disposed || loading || !_auth.isAuthenticated || _auth.token != _token) {
      return false;
    }
    final revision = ++_revision;
    loading = true;
    error = null;
    data = null;
    notifyListeners();
    bool current() =>
        !_disposed &&
        revision == _revision &&
        _auth.isAuthenticated &&
        _auth.token == _token;
    try {
      final result = await _request(input);
      if (!current()) return false;
      data = result;
      return true;
    } catch (failure) {
      if (current()) {
        error = FailureMessages.message(
          failure,
          operation: FailureOperation.load,
          subject: 'a estimativa. Você pode configurar manualmente',
        );
      }
      return false;
    } finally {
      if (current()) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    _auth.removeListener(_authChanged);
    super.dispose();
  }
}
