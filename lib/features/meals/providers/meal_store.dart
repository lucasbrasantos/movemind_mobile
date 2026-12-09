import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/failure_messages.dart';
import '../../auth/providers/auth_store.dart';
import '../../records/models/record_models.dart';
import '../data/meal_draft_storage.dart';
import '../data/meal_photo_normalizer.dart';
import '../data/meal_photo_picker.dart';
import '../data/meal_service.dart';
import '../models/meal_models.dart';
import '../models/nutrition_models.dart';

typedef MealReadyNotice = ({
  int analysisId,
  String result,
  String? completedAtUtc,
});

/// Real flow. A draft is local intent; only a server receipt is a meal.
class MealStore extends ChangeNotifier {
  int _mutationRevision = 0;
  int get mutationRevision => _mutationRevision;
  MealStore({
    required this.service,
    required AuthStore auth,
    required MealDraftStorage storage,
    required MealPhotoPicker picker,
    required MealPhotoNormalizer normalizer,
    Future<void> Function()? onMutation,
    DateTime Function()? clock,
  }) : _auth = auth,
       _storage = storage,
       _picker = picker,
       _normalizer = normalizer,
       _onMutation = onMutation,
       _summaryClock = clock ?? DateTime.now {
    _readOwner();
    _auth.addListener(_authChanged);
  }
  final MealService service;
  final AuthStore _auth;
  final MealDraftStorage _storage;
  final MealPhotoPicker _picker;
  final MealPhotoNormalizer _normalizer;
  final Future<void> Function()? _onMutation;
  final DateTime Function() _summaryClock;
  final _uuid = const Uuid();
  int? _owner;
  String? _token;
  int _generation = 0, _previewGeneration = 0;
  bool _disposed = false, _restored = false, _polling = false;
  bool _visible = false, _resumed = true, _checkedCapture = false;
  bool _notifyWhenReady = false;
  MealReadyNotice? _readyNotice;
  DateTime? _pollRetryAt;
  Timer? _poll, _previewTimer;
  MealDraft? draft;
  MealPhoto? photo, _uploadPhoto;
  MealAnalysis? analysis;
  MealNutrition? preview, completed;
  String? error, storageWarning, previewError, refreshWarning;
  DateTime? retryAt;
  bool busy = false, restoring = false, previewLoading = false;
  bool editConflict = false;
  String? _notifiedVersion;
  Future<void>? _restoring;
  Json? dailySummary;
  DateTime? _summaryDate;
  DateTime? _summaryObservedDay;
  String? _summaryRequestKey;
  String? summaryError;
  bool summaryLoading = false;
  DateTime? get summaryDate => _summaryDate;
  bool get summaryUpdating => summaryLoading && dailySummary != null;
  int _summaryGeneration = 0, _analysisRevision = 0;
  Future<void>? _summaryPending;
  bool _retryAllowed = false;
  bool get locked => draft?.operation != null;
  bool get ready => _restored && !restoring;
  bool get hasDraft => draft != null;
  bool get editing => draft?.editing == true;
  bool get partial =>
      draft?.items.any((i) => i.validate() != null) == true ||
      preview?.complete != true;
  bool get canRetry =>
      analysis?.canReprocess == true &&
      !(retryAt ?? analysis?.retryAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .isAfter(DateTime.now().toUtc());
  bool _current(int g) =>
      !_disposed &&
      g == _generation &&
      _owner != null &&
      _auth.isAuthenticated &&
      _auth.token == _token;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _readOwner() {
    _owner = _auth.isAuthenticated
        ? _auth.sessionInfo?.userId ?? _auth.user?.id
        : null;
    _token = _auth.isAuthenticated ? _auth.token : null;
  }

  void _authChanged() {
    final oldOwner = _owner, oldToken = _token;
    _readOwner();
    if (oldOwner == _owner && oldToken == _token) return;
    // An expired session hides the form but keeps its encrypted draft. Explicit
    // logout from an authenticated session removes that owner's local intent.
    if (oldOwner != null && _auth.status == AuthStatus.unauthenticated) {
      unawaited(_storage.clear(oldOwner).catchError((Object _) {}));
    }
    ++_generation;
    ++_analysisRevision;
    ++_summaryGeneration;
    dailySummary = null;
    _summaryDate = null;
    _summaryObservedDay = null;
    _summaryRequestKey = null;
    summaryError = null;
    summaryLoading = false;
    _summaryPending = null;
    ++_previewGeneration;
    _poll?.cancel();
    _previewTimer?.cancel();
    final oldPhoto = _uploadPhoto;
    if (oldPhoto != null) unawaited(_release(oldPhoto));
    draft = null;
    photo = _uploadPhoto = null;
    analysis = null;
    preview = completed = null;
    editConflict = false;
    _notifiedVersion = null;
    _readyNotice = null;
    _pollRetryAt = null;
    error = storageWarning = previewError = refreshWarning = null;
    _restored = false;
    _restoring = null;
    restoring = busy = _polling = previewLoading = false;
    _visible = false;
    _notify();
  }

  Future<void> _release(MealPhoto value) async {
    try {
      await _normalizer.release(value);
    } catch (_) {}
  }

  String _message(Object e) =>
      e is MealPhotoException ? e.message : FailureMessages.message(e);
  bool _uncertain(Object e) => e is! ApiException || e.uncertainWrite;
  bool _notFound(Object e, String code) =>
      e is ApiException && e.isApiNotFound(code);

  Future<void> restore() {
    if (_restored || !_current(_generation)) return Future.value();
    return _restoring ??= _restore(_generation);
  }

  Future<void> _restore(int g) async {
    restoring = true;
    _notify();
    try {
      final stored = await _storage.read(_owner!);
      if (!_current(g)) return;
      draft = stored == null ? null : MealDraft.fromJson(stored, _owner!);
      _restored = true;
      if (draft != null) {
        final receipt = await _storage.lastReceipt(_owner!);
        if (!_current(g)) return;
        if (receipt != null &&
            draft!.frozen?['idRequisicao'] != null &&
            receipt['requestId'] == draft!.frozen!['idRequisicao']) {
          completed = await service.get(receipt['mealId'] as int);
          if (!_current(g)) return;
          await _storage.clear(_owner!);
          if (!_current(g)) return;
          draft = null;
        } else {
          await recover();
          if (!_current(g)) return;
          if (draft?.hadPhoto == true &&
              draft?.analysisId == null &&
              draft?.uploadId == null &&
              draft?.items.isEmpty == true) {
            error =
                'A foto não foi enviada. Selecione-a novamente para continuar.';
          }
        }
      }
      if (!_checkedCapture) {
        _checkedCapture = true;
        if (await _picker.clearInterruptedCapture() && _current(g)) {
          error =
              'Uma captura foi interrompida. Escolha a foto novamente; ela não foi associada a este registro.';
        }
      }
    } catch (e) {
      if (_current(g)) {
        storageWarning =
            'Não foi possível restaurar o rascunho protegido. Tente abrir novamente.';
      }
    } finally {
      if (_current(g)) {
        restoring = false;
        _restoring = null;
        _notify();
      }
    }
  }

  void _newDraft() {
    draft ??= MealDraft(owner: _owner!, date: recordTimestamp(brasiliaNow()));
    completed = null;
  }

  Future<bool> persist() async {
    final value = draft, g = _generation;
    if (value == null || !_current(g)) return false;
    try {
      await _storage.write(value.owner, value.toJson());
      if (!_current(g)) return false;
      storageWarning = null;
      return true;
    } catch (_) {
      if (_current(g)) {
        storageWarning =
            'Seu formulário está em memória, mas não foi salvo no aparelho. Operações ficam bloqueadas até salvar o rascunho.';
        _notify();
      }
      return false;
    }
  }

  void changed({bool metadata = false}) {
    if (locked || busy || draft == null || !_current(_generation)) return;
    if (metadata) draft!.metadataEdited = true;
    error = null;
    unawaited(persist());
    _schedulePreview();
    _notify();
  }

  Future<bool> selectPhoto(
    MealPhotoSource source, {
    MealCameraCapture? captureCamera,
  }) async {
    if (!_restored) await restore();
    if (!_restored) return false;
    if (busy || locked || draft?.analysisId != null || !_current(_generation)) {
      return false;
    }
    busy = true;
    error = null;
    final g = _generation;
    _notify();
    try {
      final selected = await _picker.pick(source, captureCamera: captureCamera);
      if (!_current(g) || selected == null) return false;
      _newDraft();
      draft!.hadPhoto = true;
      photo = selected;
      await persist();
      return _current(g);
    } catch (e) {
      if (_current(g)) error = _message(e);
      return false;
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
      }
    }
  }

  Future<bool> startAnalysis() async {
    if (busy || photo == null || locked || !_current(_generation)) return false;
    final g = _generation;
    busy = true;
    error = null;
    _notify();
    try {
      final normalized = await _normalizer.normalize(photo!);
      if (!_current(g)) {
        await _release(normalized);
        return false;
      }
      _uploadPhoto = normalized;
      _newDraft();
      draft!.uploadId = _uuid.v4();
      draft!.operation = 'upload';
      if (!await persist()) return false;
      final result = await service.upload(normalized.path, draft!.uploadId!);
      if (!_current(g)) return false;
      await _acceptUpload(result, g);
      return _current(g);
    } catch (e) {
      if (_current(g)) {
        if (draft?.operation == 'upload') {
          if (_uncertain(e)) {
            error =
                'Envio sem confirmação. Consulte a operação antes de reenviar.';
          } else {
            draft!.operation = null;
            draft!.uploadId = null;
            await persist();
            error = _message(e);
          }
        } else {
          error = _message(e);
        }
      }
      return false;
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
        _schedulePoll();
      }
    }
  }

  Future<void> _acceptUpload(MealAnalysis result, int generation) async {
    analysis = result;
    _pollRetryAt = null;
    draft!.analysisId = result.id;
    draft!.operation = null;
    await persist();
    if (!_current(generation)) return;
    _applyAnalysis();
    await persist();
  }

  void setVisible(bool value) {
    _visible = value;
    if (value && _canPoll && _pollRetryAt == null) {
      unawaited(refreshAnalysis());
    } else {
      _schedulePoll();
    }
  }

  void setResumed(bool value) {
    if (_resumed == value) return;
    _resumed = value;
    if (_canPoll && _pollRetryAt == null) {
      unawaited(refreshAnalysis());
    } else {
      _schedulePoll();
    }
  }

  void setAnalysisNotificationsEnabled(bool value) {
    if (_notifyWhenReady == value) return;
    _notifyWhenReady = value;
    if (!value) _readyNotice = null;
    _schedulePoll();
  }

  bool canOpenReadyNotice(MealReadyNotice notice) =>
      _current(_generation) &&
      !locked &&
      draft?.analysisId == notice.analysisId &&
      draft?.appliedResult == notice.result &&
      analysis?.id == notice.analysisId &&
      analysis?.state == MealAnalysisState.awaitingConfirmation;

  MealReadyNotice? takeReadyNotice() {
    if (busy || restoring) return null;
    final notice = _readyNotice;
    _readyNotice = null;
    return notice != null && canOpenReadyNotice(notice) ? notice : null;
  }

  bool get _canPoll =>
      _resumed &&
      (_visible || _notifyWhenReady) &&
      !_polling &&
      analysis?.processing == true &&
      (error == null || _notifyWhenReady && _pollRetryAt != null) &&
      !locked &&
      !busy;

  void _schedulePoll() {
    _poll?.cancel();
    if (!_canPoll) return;
    const interval = Duration(seconds: 2);
    final backoff = _pollRetryAt?.difference(DateTime.now());
    _poll = Timer(
      backoff != null && backoff > interval ? backoff : interval,
      refreshAnalysis,
    );
  }

  Future<void> refreshAnalysis() async {
    if (_polling ||
        busy ||
        draft?.analysisId == null ||
        !_current(_generation)) {
      return;
    }
    final g = _generation,
        id = draft!.analysisId!,
        revision = _analysisRevision;
    bool currentRead() =>
        _current(g) && draft?.analysisId == id && revision == _analysisRevision;
    _polling = true;
    try {
      final value = await service.analysis(id);
      if (!currentRead()) return;
      if (value.id != id) throw invalidRecordData();
      analysis = value;
      error = null;
      _pollRetryAt = null;
      _applyAnalysis();
      await persist();
    } catch (e) {
      if (currentRead()) {
        error = _message(e);
        _pollRetryAt = null;
        if (e is ApiException) {
          retryAt = e.retryAt();
          if (switch (e.type) {
            ApiErrorType.server ||
            ApiErrorType.timeout ||
            ApiErrorType.connection ||
            ApiErrorType.rateLimited => true,
            _ => false,
          }) {
            _pollRetryAt =
                retryAt ?? DateTime.now().add(const Duration(seconds: 15));
          }
        }
      }
    } finally {
      if (_current(g)) {
        _polling = false;
        _notify();
        _schedulePoll();
      }
    }
  }

  Future<MealAnalysis?> readAnalysisForNotice(
    int id,
    String completedAtUtc, {
    bool restoreDraft = false,
  }) async {
    final generation = _generation;
    if (!_current(generation)) return null;
    if (restoreDraft) await (_restoring ?? restore());
    if (!_current(generation)) return null;
    try {
      final result = await service.analysis(id);
      if (!_current(generation)) return null;
      if (result.id != id) throw invalidRecordData();
      return result.state == MealAnalysisState.confirmed ||
              result.completedAtUtc == completedAtUtc
          ? result
          : null;
    } catch (error) {
      if (!_current(generation) ||
          _notFound(error, 'meal_analysis_not_found')) {
        return null;
      }
      rethrow;
    }
  }

  Future<bool> prepareAnalysisReview(MealAnalysis result) async {
    final generation = _generation;
    if (!_current(generation) ||
        !ready ||
        busy ||
        locked ||
        result.state != MealAnalysisState.awaitingConfirmation ||
        (hasDraft && draft?.analysisId != result.id)) {
      return false;
    }

    ++_analysisRevision;
    _poll?.cancel();
    _newDraft();
    draft!.analysisId = result.id;
    analysis = result;
    error = null;
    _applyAnalysis(sendNotice: false);
    final appliedDraft = draft;
    await persist();
    if (!_current(generation) || !identical(draft, appliedDraft)) return false;
    _notify();
    return true;
  }

  void _applyAnalysis({bool sendNotice = true}) {
    final value = analysis, current = draft;
    if (value == null ||
        current == null ||
        value.state != MealAnalysisState.awaitingConfirmation) {
      return;
    }
    // The server item UUIDs identify this result. Names are never identity keys.
    final finalizedAt = value.completedAtUtc;
    final stamp = jsonEncode([
      finalizedAt,
      value.foods.map((i) => i.itemId).toList(),
    ]);
    if (current.appliedResult == stamp) return;
    current.items = [
      for (final food in value.foods)
        MealDraftItem(
          key: _uuid.v4(),
          name: food.principal?.name ?? food.name,
          foodId: !food.needsReview ? food.principal?.id : null,
          analysisItemId: food.itemId,
          grams: food.grams == null ? '' : mealAmount(food.grams, precision: 3),
          source: food.estimated
              ? 'IAEstimada'
              : food.principal != null && !food.needsReview
              ? 'TBCA'
              : 'Pendente',
          resolved:
              food.estimated || food.principal != null && !food.needsReview,
          reason: food.reason,
          confidence: food.confidence,
        ),
    ];
    current.appliedResult = stamp;
    if (sendNotice && _notifyWhenReady && current.analysisId == value.id) {
      _readyNotice = (
        analysisId: value.id,
        result: stamp,
        completedAtUtc: finalizedAt,
      );
    }
    if (!current.metadataEdited) {
      current.category =
          value.json['categoriaSugerida'] as String? ?? current.category;
      current.notes =
          value.json['observacoesSugeridas'] as String? ?? current.notes;
      current.date = value.json['dataHoraSugerida'] as String? ?? current.date;
    }
    _schedulePreview();
  }

  Future<void> cancelAnalysis() async {
    if (busy || analysis == null || !_current(_generation)) return;
    final g = _generation;
    ++_analysisRevision;
    busy = true;
    _poll?.cancel();
    _previewTimer?.cancel();
    ++_previewGeneration;
    _notify();
    try {
      draft!.operation = 'cancel';
      if (!await persist()) return;
      await service.cancel(analysis!.id);
      if (!_current(g)) return;
      analysis = await service.analysis(analysis!.id);
      if (!_current(g)) return;
      draft!.operation = null;
      draft!.items.clear();
      preview = null;
      await persist();
      error = null;
    } catch (e) {
      if (_current(g)) {
        error =
            'Consulte o estado para verificar o cancelamento. ${_message(e)}';
      }
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
      }
    }
  }

  Future<void> reprocess() async {
    if (busy || locked || !canRetry || !_current(_generation)) return;
    final g = _generation;
    ++_analysisRevision;
    busy = true;
    error = null;
    _notify();
    try {
      draft!.reprocessId = _uuid.v4();
      draft!.operation = 'reprocess';
      if (!await persist()) return;
      final value = await service.reprocess(analysis!.id, draft!.reprocessId!);
      if (!_current(g)) return;
      analysis = value;
      draft!.items.clear();
      draft!.appliedResult = null;
      draft!.operation = null;
      preview = null;
      retryAt = null;
      _pollRetryAt = null;
      _applyAnalysis();
      await persist();
    } catch (e) {
      if (_current(g)) {
        if (!_uncertain(e)) {
          draft!.operation = null;
          await persist();
        }
        error = _message(e);
        if (e is ApiException) retryAt = e.retryAt();
      }
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
        _schedulePoll();
      }
    }
  }

  Future<void> beginManual() async {
    if (!_restored) await restore();
    if (!_restored) return;
    if (locked || busy || !_current(_generation)) return;
    _newDraft();
    await persist();
    _notify();
  }

  void putItem(MealDraftItem item, {String? replacing}) {
    if (busy || locked || !_current(_generation)) return;
    _newDraft();
    final index = draft!.items.indexWhere((i) => i.key == replacing);
    if (index < 0) {
      draft!.items.add(item);
    } else {
      item.id = draft!.items[index].id;
      draft!.items[index] = item;
    }
    changed();
  }

  MealDraftItem fromFood(CatalogFood food, {String grams = ''}) =>
      MealDraftItem(
        key: _uuid.v4(),
        foodId: food.id,
        name: food.name,
        grams: grams,
        source: 'TBCA',
        resolved: true,
      );
  MealDraftItem manualItem() => MealDraftItem(key: _uuid.v4(), resolved: true);
  void removeItem(String key) {
    if (busy || locked) return;
    draft?.items.removeWhere((i) => i.key == key);
    changed();
  }

  void _schedulePreview() {
    final revision = ++_previewGeneration;
    _previewTimer?.cancel();
    preview = null;
    previewError = null;
    if (draft == null ||
        locked ||
        !draft!.items.any((i) => i.validate() == null)) {
      previewLoading = false;
      return;
    }
    previewLoading = true;
    _previewTimer = Timer(
      const Duration(milliseconds: 400),
      () => _loadPreview(revision, _generation),
    );
  }

  Future<void> _loadPreview(int revision, int g) async {
    if (!_current(g) || draft == null || locked) return;
    try {
      final value = await service.preview(
        draft!.request(resolvedOnly: true),
        id: draft!.mealId,
      );
      if (_current(g) && revision == _previewGeneration) {
        preview = value;
        previewError = null;
        editConflict = false;
      }
    } catch (e) {
      if (_current(g) && revision == _previewGeneration) {
        previewError = _message(e);
        editConflict = e is ApiException && e.statusCode == 409;
      }
    } finally {
      if (_current(g) && revision == _previewGeneration) {
        previewLoading = false;
        _notify();
      }
    }
  }

  void retryPreview() {
    _schedulePreview();
    _notify();
  }

  Future<bool> beginEdit(MealNutrition meal) async {
    if (!_restored) await restore();
    if (!_restored) return false;
    if (hasDraft || busy || !_current(_generation)) return false;
    draft =
        MealDraft(owner: _owner!, date: meal.json['dataHoraRegistro'] as String)
          ..mealId = meal.id
          ..version = meal.version
          ..description = meal.description
          ..category = meal.category ?? ''
          ..notes = meal.notes ?? ''
          ..metadataEdited = true;
    draft!.items = [
      for (final item in meal.items)
        MealDraftItem(
          key: _uuid.v4(),
          id: item.id,
          foodId: item.foodId,
          name: item.name,
          grams: mealAmount(item.grams, precision: 3),
          source: item.source,
          notes: item.notes ?? '',
          resolved: true,
          values: {
            for (final n in item.nutrients)
              if (mealNutrients.containsKey(n.code) && n.per100 != null)
                n.code: '${n.per100}',
          },
          traces: {
            for (final n in item.nutrients)
              if (n.trace && mealNutrients.containsKey(n.code)) n.code,
          },
        ),
    ];
    final success = await persist();
    _schedulePreview();
    _notify();
    return success;
  }

  Future<MealNutrition?> confirm() async {
    if (busy || locked || draft == null || !_current(_generation)) return null;
    error = draft!.validate();
    if (error != null) {
      _notify();
      return null;
    }
    final payload = draft!.request();
    if (!editing) payload['idRequisicao'] = _uuid.v4();
    draft!.frozen = mealObject(jsonDecode(jsonEncode(payload)));
    draft!.operation = editing ? 'update' : 'confirm';
    return _sendFrozen();
  }

  Future<MealNutrition?> _sendFrozen() async {
    final g = _generation;
    if (busy || draft?.frozen == null || !_current(g)) return null;
    busy = true;
    error = null;
    _previewTimer?.cancel();
    _notify();
    try {
      if (!await persist()) return null;
      final value = await service.save(draft!.frozen!, id: draft!.mealId);
      if (!_current(g)) return null;
      await _confirmed(value, g);
      return value;
    } catch (e) {
      if (_current(g)) {
        if (e is ApiException && e.statusCode == 409 && editing) {
          editConflict = true;
        }
        if (!_uncertain(e) &&
            e is ApiException &&
            (e.type != ApiErrorType.conflict || !editing)) {
          draft!.operation = null;
          draft!.frozen = null;
          await persist();
        }
        error = _uncertain(e)
            ? 'A gravação pode ter sido concluída. Consulte a operação; não envie outra refeição.'
            : _message(e);
      }
      return null;
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
      }
    }
  }

  Future<void> _confirmed(MealNutrition value, int g) async {
    completed = value;
    // A failed receipt write leaves the frozen operation available for GET
    // recovery; it never presents the confirmed POST as safe to repeat.
    try {
      await _storage.receipt(_owner!, value.id, value.requestId);
      if (!_current(g)) return;
      await _storage.clear(_owner!);
      if (!_current(g)) return;
      final old = _uploadPhoto;
      draft = null;
      photo = _uploadPhoto = null;
      analysis = null;
      preview = null;
      ++_previewGeneration;
      _poll?.cancel();
      if (old != null) unawaited(_release(old));
    } catch (_) {
      if (!_current(g)) return;
      storageWarning =
          'O servidor confirmou a refeição. Não foi possível concluir a limpeza local; consulte a operação para sincronizar o recibo.';
    }
    final receiptVersion = '${value.id}:${value.version}';
    if (_notifiedVersion == receiptVersion) return;
    _notifiedVersion = receiptVersion;
    try {
      await _refreshAfterMutation();
    } catch (_) {
      if (_current(g)) {
        refreshWarning =
            'Refeição confirmada. Atualização dos resumos pendente.';
      }
    }
  }

  /// Read before any explicit retry. A 404 lookup is an observation, never an
  /// automatic permission to resend a request whose response was lost.
  Future<void> recover() async {
    if (busy || draft == null || !_current(_generation)) return;
    final g = _generation;
    busy = true;
    error = null;
    _retryAllowed = false;
    _notify();
    try {
      final current = draft!;
      if (current.operation == 'confirm') {
        final value = await service.byRequest(
          current.frozen!['idRequisicao'] as String,
        );
        if (_current(g)) await _confirmed(value, g);
      } else if (current.operation == 'update') {
        final value = await service.get(current.mealId!);
        if (!_current(g)) return;
        if (_matches(current.frozen!, value)) {
          await _confirmed(value, g);
        } else if (value.version == current.version) {
          _retryAllowed = true;
          error =
              'A edição ainda não foi identificada. Você pode consultar novamente ou reenviar o conteúdo preservado.';
        } else {
          error =
              'A refeição tem outra versão. Abra a versão atual antes de refazer as alterações.';
        }
      } else if (current.operation == 'delete') {
        await service.get(current.mealId!);
        if (_current(g)) _retryAllowed = true;
        if (_current(g)) {
          error =
              'A refeição ainda existe. Consulte novamente ou confirme outra tentativa de exclusão.';
        }
      } else if (current.analysisId != null) {
        final value = await service.analysis(current.analysisId!);
        if (!_current(g)) return;
        analysis = value;
        if (value.state == MealAnalysisState.confirmed &&
            value.mealId != null) {
          final meal = await service.get(value.mealId!);
          if (_current(g)) await _confirmed(meal, g);
        } else {
          if (current.operation == 'cancel' &&
              value.state == MealAnalysisState.cancelled) {
            current.operation = null;
            current.items.clear();
          }
          if (current.operation == 'reprocess') {
            if (value.processing ||
                value.state == MealAnalysisState.awaitingConfirmation) {
              current.operation = null;
              current.items.clear();
              current.appliedResult = null;
            } else {
              _retryAllowed = true;
              error =
                  'Consulte novamente ou repita explicitamente o reprocessamento com a mesma identificação.';
            }
          }
          if (current.operation == 'cancel' &&
              value.state != MealAnalysisState.confirmed) {
            _retryAllowed = true;
          }
          _applyAnalysis();
          await persist();
          _schedulePreview();
        }
      } else if (current.uploadId != null) {
        final value = await service.analysisByRequest(current.uploadId!);
        if (_current(g)) await _acceptUpload(value, g);
      } else {
        _schedulePreview();
      }
    } catch (e) {
      if (_current(g)) {
        if (_notFound(e, 'meal_not_found') && draft?.operation == 'delete') {
          await _storage.clear(_owner!);
          if (!_current(g)) return;
          draft = null;
          await _refreshAfterMutation();
        } else if (_notFound(
              e,
              draft?.analysisId == null
                  ? 'meal_analysis_request_not_found'
                  : 'meal_analysis_not_found',
            ) &&
            draft?.operation == 'upload') {
          _retryAllowed = _uploadPhoto != null;
          error = _uploadPhoto == null
              ? 'Envio não localizado. Após descartar esta operação, selecione a foto novamente.'
              : 'Envio ainda não localizado. Consulte novamente ou reenvie a mesma foto.';
        } else if (_notFound(e, 'meal_request_not_found') &&
            draft?.operation == 'confirm') {
          _retryAllowed = true;
          error =
              'Confirmação ainda não localizada. Consulte novamente ou reenvie o conteúdo preservado.';
        } else {
          error = _message(e);
        }
      }
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
        _schedulePoll();
      }
    }
  }

  Future<void> retryOperation() async {
    if (busy || !_current(_generation)) return;
    await recover();
    if (busy || draft == null || !_current(_generation) || !_retryAllowed) {
      return;
    }
    if (draft!.operation == 'reprocess' && !canRetry) return;
    if (draft!.operation == 'confirm' || draft!.operation == 'update') {
      await _sendFrozen();
      return;
    }
    final g = _generation;
    busy = true;
    error = null;
    _notify();
    try {
      if (!await persist()) return;
      if (draft!.operation == 'upload' && _uploadPhoto != null) {
        final value = await service.upload(
          _uploadPhoto!.path,
          draft!.uploadId!,
        );
        if (_current(g)) await _acceptUpload(value, g);
      } else if (draft!.operation == 'reprocess') {
        final value = await service.reprocess(
          draft!.analysisId!,
          draft!.reprocessId!,
        );
        if (_current(g)) {
          analysis = value;
          draft!.operation = null;
          draft!.appliedResult = null;
          draft!.items.clear();
          _pollRetryAt = null;
          _applyAnalysis();
          await persist();
        }
      } else if (draft!.operation == 'cancel') {
        await service.cancel(draft!.analysisId!);
        if (_current(g)) {
          draft!.operation = null;
          await persist();
        }
      } else if (draft!.operation == 'delete') {
        await service.delete(draft!.mealId!);
        if (_current(g)) {
          await _storage.clear(_owner!);
          if (_current(g)) {
            draft = null;
            await _refreshAfterMutation();
          }
        }
      }
    } catch (e) {
      if (_current(g)) error = _message(e);
    } finally {
      if (_current(g)) {
        busy = false;
        _notify();
        _schedulePoll();
      }
    }
  }

  bool _matches(Json payload, MealNutrition value) {
    if (payload['descricao'] != value.description ||
        payload['categoria'] != value.category ||
        payload['observacoes'] != value.notes ||
        recordTimestamp(
              DateTime.parse(payload['dataHoraRegistro'] as String),
            ) !=
            recordTimestamp(value.dateTime)) {
      return false;
    }
    final wanted = mealObjects(payload['itens']);
    if (wanted.length != value.items.length) return false;
    final unused = value.items.toList();
    for (final item in wanted) {
      final index = unused.indexWhere(
        (v) =>
            (item['id'] == null || v.id == item['id']) &&
            v.foodId == item['alimentoId'] &&
            v.name == item['descricao'] &&
            v.grams == mealNumber(item['gramas']) &&
            v.notes == item['observacoes'] &&
            _manualMatches(item, v),
      );
      if (index < 0) return false;
      unused.removeAt(index);
    }
    return true;
  }

  bool _manualMatches(Json item, NutritionItem actual) {
    if (!item.containsKey('nutrientesManuaisPor100g')) return true;
    final expected = mealObjects(item['nutrientesManuaisPor100g']);
    if (actual.source != 'Manual' ||
        expected.length != actual.nutrients.length) {
      return false;
    }
    return expected.every(
      (e) => actual.nutrients.any(
        (n) =>
            n.code == e['codigo'] &&
            n.per100 == mealNumber(e['quantidadePor100g']) &&
            n.trace == (e['possuiTrace'] == true),
      ),
    );
  }

  Future<bool> deleteMeal(MealNutrition meal) async {
    if (busy || hasDraft || !_current(_generation)) {
      error = 'Conclua ou descarte o rascunho atual antes de excluir.';
      _notify();
      return false;
    }
    draft = MealDraft(owner: _owner!, date: recordTimestamp(meal.dateTime))
      ..mealId = meal.id
      ..version = meal.version
      ..operation = 'delete';
    await retryOperation();
    return draft == null;
  }

  Future<void> discard() async {
    if (busy || !_current(_generation)) return;
    // Unknown confirmations/updates/deletions must be reconciled, not forgotten.
    if (locked && draft!.operation != 'upload') {
      error = 'Consulte a operação pendente antes de descartar.';
      _notify();
      return;
    }
    final g = _generation;
    ++_analysisRevision;
    try {
      if (analysis != null &&
          analysis!.state != MealAnalysisState.confirmed &&
          analysis!.state != MealAnalysisState.expired &&
          analysis!.state != MealAnalysisState.cancelled) {
        await cancelAnalysis();
        if (!_current(g) || locked) return;
      }
      await _storage.clear(_owner!);
      if (!_current(g)) return;
      ++_generation;
      ++_previewGeneration;
      _poll?.cancel();
      _previewTimer?.cancel();
      final old = _uploadPhoto;
      if (old != null) unawaited(_release(old));
      draft = null;
      photo = _uploadPhoto = null;
      analysis = null;
      preview = completed = null;
      error = previewError = storageWarning = null;
      previewLoading = false;
      _notify();
    } catch (e) {
      if (_current(g)) {
        error = _message(e);
        _notify();
      }
    }
  }

  Future<bool> reloadEditedMeal() async {
    if (busy || !editing || !_current(_generation)) return false;
    final g = _generation;
    try {
      final latest = await service.get(draft!.mealId!);
      if (!_current(g)) return false;
      await _storage.clear(_owner!);
      if (!_current(g)) return false;
      draft = null;
      editConflict = false;
      return await beginEdit(latest);
    } catch (e) {
      if (_current(g)) {
        error = _message(e);
        _notify();
      }
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _poll?.cancel();
    _previewTimer?.cancel();
    _auth.removeListener(_authChanged);
    super.dispose();
  }

  Future<void> loadSummary({bool force = false, DateTime? date}) {
    if (!_current(_generation)) return Future.value();
    _discardExpiredSummary();
    final day = date == null ? null : recordDay(date);
    final key = day == null ? 'server-day' : recordDate(day);
    if (!force && _summaryPending != null && _summaryRequestKey == key) {
      return _summaryPending!;
    }
    final revision = ++_summaryGeneration;
    final owner = _owner!, token = _token!;
    // Keep a snapshot identified by its validated date while refreshing. The
    // dashboard compares that date with its anchor before showing it. An
    // explicit day switch clears it immediately, including after failed reads.
    if (day != null && day != _summaryDate) {
      dailySummary = null;
      _summaryDate = null;
    }
    _summaryRequestKey = key;
    summaryLoading = true;
    summaryError = null;
    _notify();
    if (!_current(_generation) || revision != _summaryGeneration) {
      return Future.value();
    }
    return _summaryPending = _loadSummary(revision, day, owner, token);
  }

  /// A goal edit does not change the meal, draft, photo or latest-meal query.
  Future<bool> refreshNutritionGoals() async {
    final owner = _owner, token = _token;
    await loadSummary(force: true, date: _summaryDate);
    return !_disposed &&
        owner == _owner &&
        token == _token &&
        _auth.isAuthenticated &&
        _auth.token == token &&
        summaryError == null;
  }

  void clearPendingManual() {
    if (busy || locked || draft == null) return;
    draft!.pendingManual = null;
    draft!.pendingReplacing = null;
    changed();
  }

  Future<void> _loadSummary(
    int revision,
    DateTime? requestedDay,
    int owner,
    String token,
  ) async {
    // Draft discard increments _generation too. Summary identity belongs to the
    // session/day instead and must still settle after an unrelated discard.
    bool current() {
      if (_disposed ||
          revision != _summaryGeneration ||
          !_auth.isAuthenticated ||
          _owner != owner ||
          _token != token ||
          _auth.token != token) {
        return false;
      }
      if (_discardExpiredSummary()) {
        _notify();
        return false;
      }
      return true;
    }

    try {
      final value = await service.summary(requestedDay);
      if (!current()) return;
      final day = validateMealSummary(value);
      if (requestedDay != null && day != requestedDay) {
        throw invalidRecordData();
      }
      dailySummary = value;
      _summaryDate = day;
    } catch (e) {
      if (current()) summaryError = _message(e);
    } finally {
      if (current()) {
        summaryLoading = false;
        _summaryPending = null;
        _notify();
      }
    }
  }

  bool _discardExpiredSummary() {
    final now = _summaryClock().toUtc().subtract(const Duration(hours: 3));
    final day = recordDay(now);
    final changed = _summaryObservedDay != null && _summaryObservedDay != day;
    _summaryObservedDay = day;
    if (!changed) return false;
    ++_summaryGeneration;
    dailySummary = null;
    _summaryDate = null;
    _summaryRequestKey = null;
    _summaryPending = null;
    summaryLoading = false;
    summaryError =
        'O dia mudou. Atualize o resumo de alimentação para continuar.';
    return true;
  }

  Future<void> _refreshAfterMutation() async {
    ++_mutationRevision;
    _notify();
    // Both domains invalidate their pending GETs before accepting refreshed data.
    final g = _generation;
    try {
      await Future.wait([
        loadSummary(force: true),
        if (_onMutation != null) _onMutation(),
      ]);
      if (!_current(g)) return;
      refreshWarning = summaryError == null
          ? null
          : 'Operação confirmada. Atualização dos resumos pendente.';
    } catch (_) {
      if (_current(g)) {
        refreshWarning = 'Operação confirmada. Atualização dos dados pendente.';
      }
    }
    if (_current(g)) _notify();
  }

  Future<void> retryUpdates() => _refreshAfterMutation();
  Future<void> retryStorage() async {
    if (!_restored) {
      await restore();
    } else {
      await persist();
    }
  }
}
