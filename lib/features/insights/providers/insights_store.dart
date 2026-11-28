import 'package:flutter/foundation.dart';

import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../data/insights_service.dart';
import '../models/insights_models.dart';

class InsightsStore extends ChangeNotifier {
  InsightsStore(this._service, this._auth) : _token = _auth.token {
    _auth.addListener(_sessionChanged);
  }

  final InsightsService _service;
  final AuthStore _auth;
  String? _token;
  int _request = 0;
  InsightsPeriod period = InsightsPeriod.week;
  InsightsSummary? summary;
  bool loading = false;
  String? error;
  InsightsRecommendations? recommendations;
  bool recommendationsLoading = false;
  String? recommendationsError;
  int _recommendationsRequest = 0;

  void _sessionChanged() {
    if (_auth.isAuthenticated && _auth.token == _token) return;
    _token = _auth.token;
    _request++;
    _recommendationsRequest++;
    period = InsightsPeriod.week;
    summary = null;
    loading = false;
    error = null;
    recommendations = null;
    recommendationsLoading = false;
    recommendationsError = null;
    notifyListeners();
  }

  Future<void> refreshRecommendations() async {
    if (!_auth.isAuthenticated || _token == null) return;
    final request = ++_recommendationsRequest;
    recommendationsLoading = true;
    recommendationsError = null;
    notifyListeners();
    try {
      final result = await _service.recommendations();
      if (request == _recommendationsRequest) recommendations = result;
    } catch (failure) {
      if (request == _recommendationsRequest) {
        recommendationsError = FailureMessages.message(
          failure,
          operation: FailureOperation.load,
          subject: 'as recomendações',
        );
      }
    } finally {
      if (request == _recommendationsRequest) {
        recommendationsLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> select(InsightsPeriod value) async {
    if (period == value) return;
    period = value;
    summary = null;
    await refresh();
  }

  Future<void> refresh() async {
    if (!_auth.isAuthenticated || _token == null) return;
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.summary(period);
      if (request == _request) summary = result;
    } catch (failure) {
      if (request == _request) {
        error = FailureMessages.message(
          failure,
          operation: FailureOperation.load,
          subject: 'a evolução',
        );
      }
    } finally {
      if (request == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _request++;
    _recommendationsRequest++;
    _auth.removeListener(_sessionChanged);
    super.dispose();
  }
}
