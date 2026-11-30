import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'meal_real_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'manual meal uses one frozen UUID, clears draft only after receipt',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      final result = await rig.store.confirm();
      expect(result?.id, 77);
      expect(rig.store.draft, isNull);
      expect(rig.service.saves, 1);
      expect(rig.mutations, 1);
      expect(rig.service.lastPayload?['idRequisicao'], isA<String>());
      expect(rig.storage.receipts.values.single['mealId'], 77);
    },
  );
  test(
    'storage failure preserves invalid input and blocks remote writes',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.storage.fail = true;
      await rig.store.confirm();
      expect(rig.service.saves, 0);
      expect(rig.store.draft, isNotNull);
      expect(rig.store.storageWarning, isNotNull);
    },
  );
  test(
    'lost confirmation response recovers by UUID with no second POST',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.service.failAfterSave = true;
      await rig.store.confirm();
      expect(rig.store.locked, isTrue);
      final id = rig.store.draft!.frozen!['idRequisicao'];
      await rig.store.recover();
      expect(rig.service.saves, 1);
      expect(rig.store.draft, isNull);
      expect(rig.storage.receipts.values.single['requestId'], id);
    },
  );
  test('GET failure never permits a confirmation retry', () async {
    final rig = await RealMealRig.create();
    await rig.manual();
    rig.service.saveError = mealTimeout;
    await rig.store.confirm();
    rig.service.lookupError = mealTimeout;
    await rig.store.retryOperation();
    expect(rig.service.saves, 1);
    expect(rig.store.locked, isTrue);
  });
  test(
    'explicit retry after 404 preserves UUID and complete payload',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.service.saveError = mealTimeout;
      await rig.store.confirm();
      final frozen = cloneMeal(rig.store.draft!.frozen!);
      rig.service.lookupError = mealRequestMissing;
      rig.service.saveError = null;
      await rig.store.retryOperation();
      expect(rig.service.saves, 2);
      expect(rig.service.lastPayload, frozen);
    },
  );
  test(
    'unconfirmed operation cannot be edited or silently discarded',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.service.saveError = mealTimeout;
      await rig.store.confirm();
      final item = rig.store.draft!.items.single;
      rig.store.removeItem(item.key);
      await rig.store.discard();
      expect(rig.store.draft!.items, hasLength(1));
      expect(rig.store.locked, isTrue);
    },
  );
  test(
    'valid IA and TBCA prefill independently from pending food; null confidence accepted',
    () async {
      final rig = await RealMealRig.create();
      await rig.photo();
      final items = rig.store.draft!.items;
      expect(items.map((i) => i.source), ['TBCA', 'IAEstimada', 'Pendente']);
      expect(items[1].validate(), isNull);
      expect(items[1].toRequest()['analiseItemId'], 'uuid-toast');
      expect(items[2].resolved, isFalse);
      expect(await rig.store.confirm(), isNull);
      expect(rig.service.saves, 0);
      rig.store.removeItem(items[2].key);
      expect(await rig.store.confirm(), isNotNull);
    },
  );
  test(
    'catalog replacement keeps grams and discards old IA reference',
    () async {
      final rig = await RealMealRig.create();
      await rig.photo();
      final item = rig.store.draft!.items[1];
      rig.store.putItem(
        rig.store.fromFood(
          CatalogFood({'id': 6, 'nome': 'Pão torrado'}),
          grams: item.grams,
        ),
        replacing: item.key,
      );
      final changed = rig.store.draft!.items[1];
      expect(changed.grams, '40');
      expect(changed.toRequest().containsKey('analiseItemId'), isFalse);
      expect(changed.source, 'TBCA');
    },
  );
  test(
    'refreshing same analysis preserves user adjustments by result identity',
    () async {
      final rig = await RealMealRig.create();
      await rig.photo();
      rig.store.draft!.items.first.grams = '157,2';
      rig.store.changed();
      await rig.store.refreshAnalysis();
      expect(rig.store.draft!.items.first.grams, '157,2');
    },
  );
  test(
    'reprocessing clears stale item IDs even when food names are identical',
    () async {
      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(state: 6);
      await rig.photo();
      await rig.store.reprocess();
      expect(rig.service.retries, 1);
      expect(rig.store.draft!.items, isEmpty);
      rig.service.analysisValue = analysisTestPayload(
        stamp: 'new-result',
        foods: [
          {
            'itemId': 'new-toast-id',
            'nome': 'Torrada',
            'gramasEstimados': 40,
            'fonteDados': 'IAEstimada',
            'estimativaConcluida': true,
          },
        ],
      );
      await rig.store.refreshAnalysis();
      expect(rig.store.draft!.items.single.analysisItemId, 'new-toast-id');
    },
  );
  test('provider retry deadline is respected', () async {
    final rig = await RealMealRig.create();
    rig.service.analysisValue = {
      ...analysisTestPayload(state: 6),
      'falha': {
        'mensagem': 'Aguarde',
        'tentarNovamenteEmUtc': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      },
    };
    await rig.photo();
    await rig.store.reprocess();
    expect(rig.service.retries, 0);
    expect(rig.store.canRetry, isFalse);
  });
  test('unknown upload is looked up, not automatically sent again', () async {
    final rig = await RealMealRig.create();
    rig.service.uploadError = mealTimeout;
    await rig.photo();
    expect(rig.store.locked, isTrue);
    expect(rig.service.uploads, 1);
    rig.service.lookupError = mealTimeout;
    await rig.store.retryOperation();
    expect(rig.service.uploads, 1);
    rig.service.lookupError = null;
    await rig.store.recover();
    expect(rig.store.analysis!.id, 44);
    expect(rig.store.locked, isFalse);
  });
  test('failed replacement selection preserves previous valid image', () async {
    final rig = await RealMealRig.create();
    await rig.store.restore();
    await rig.store.selectPhoto(MealPhotoSource.gallery);
    final first = rig.store.photo;
    rig.picker.selected = null;
    await rig.store.selectPhoto(MealPhotoSource.camera);
    expect(rig.store.photo, same(first));
  });
  test(
    'restore preserves invalid text, order and encrypted draft owner',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.store.draft!.items.first.grams = 'inválido';
      await rig.store.persist();
      final next = await RealMealRig.create(
        auth: rig.auth,
        storage: rig.storage,
      );
      await next.store.restore();
      expect(next.store.draft!.items.first.grams, 'inválido');
      expect(next.store.draft!.owner, rig.auth.sessionInfo!.userId);
    },
  );
  test(
    'session expiration hides draft and allows same authenticated user to resume',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      final owner = rig.store.draft!.owner;
      await rig.auth.handleUnauthorized();
      expect(rig.store.draft, isNull);
      expect(rig.storage.drafts[owner], isNotNull);
    },
  );
  test(
    'explicit logout clears draft and late POST cannot repopulate the UI',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      final owner = rig.store.draft!.owner;
      rig.service.pendingSave = Completer<MealNutrition>();
      final sending = rig.store.confirm();
      await Future<void>.delayed(Duration.zero);
      await rig.auth.logout();
      rig.service.pendingSave!.complete(MealNutrition(mealTestPayload()));
      await sending;
      expect(rig.store.draft, isNull);
      expect(rig.store.completed, isNull);
      expect(rig.mutations, 0);
      expect(rig.storage.drafts[owner], isNull);
    },
  );
  test(
    'editing keeps IDs/version and omits unmodified manual nutrients',
    () async {
      final rig = await RealMealRig.create();
      final meal = MealNutrition(
        mealTestPayload(
          items: [
            {
              'id': 201,
              'descricao': 'Caseiro',
              'gramas': 80,
              'fonteDados': 'Manual',
              'nutrientes': [
                {
                  'codigo': 'ENERGIA_KCAL',
                  'quantidadePor100g': 120,
                  'unidade': 'kcal',
                },
              ],
            },
          ],
        ),
      );
      await rig.store.beginEdit(meal);
      final item = rig.store.draft!.items.single;
      item.grams = '100';
      final request = rig.store.draft!.request();
      expect(request['versao'], meal.version);
      expect(item.toRequest()['id'], 201);
      expect(item.toRequest().containsKey('nutrientesManuaisPor100g'), isFalse);
      item.manualChanged = true;
      item.values.clear();
      expect(item.toRequest()['nutrientesManuaisPor100g'], isEmpty);
    },
  );
  test('edit conflict cannot resend over a different server version', () async {
    final rig = await RealMealRig.create();
    await rig.store.beginEdit(MealNutrition(mealTestPayload()));
    rig.store.draft!.items.single.grams = '200';
    rig.service.saveError = const ApiException(
      type: ApiErrorType.conflict,
      statusCode: 409,
      message: 'Versão alterada',
    );
    await rig.store.confirm();
    rig.service.saved = MealNutrition(mealTestPayload(version: 'newer'));
    await rig.store.retryOperation();
    expect(rig.service.saves, 1);
    expect(rig.store.locked, isTrue);
  });
  test(
    'deletion reconciles missing resource and refreshes only after confirmation',
    () async {
      final rig = await RealMealRig.create();
      final result = await rig.store.deleteMeal(
        MealNutrition(mealTestPayload()),
      );
      expect(result, isTrue);
      expect(rig.service.deletes, 1);
      expect(rig.mutations, 1);
      expect(rig.store.draft, isNull);
    },
  );
  testWidgets(
    'preview debounce sends one meal request and excludes pending foods',
    (tester) async {
      final rig = await RealMealRig.create();
      await rig.photo();
      rig.store.draft!.items.first.grams = '170';
      rig.store.changed();
      await tester.pump(const Duration(milliseconds: 200));
      rig.store.draft!.items.first.grams = '180';
      rig.store.changed();
      await tester.pump(const Duration(milliseconds: 400));
      expect(rig.service.previewReads, 1);
      expect(mealObjects(rig.service.lastPayload!['itens']), hasLength(2));
      expect(rig.store.partial, isTrue);
    },
  );
  testWidgets('stale preview response cannot override newer user intent', (
    tester,
  ) async {
    final rig = await RealMealRig.create();
    await rig.manual();
    rig.service.pendingPreview = Completer<MealNutrition>();
    await tester.pump(const Duration(milliseconds: 400));
    rig.store.draft!.items.first.grams = '200';
    rig.store.changed();
    rig.service.pendingPreview!.complete(MealNutrition(mealTestPayload()));
    await tester.pump();
    expect(rig.store.preview, isNull);
    rig.service.pendingPreview = null;
    await tester.pump(const Duration(milliseconds: 400));
    expect(rig.store.preview, isNotNull);
  });
  testWidgets('polling pauses off-screen and never overlaps', (tester) async {
    final rig = await RealMealRig.create();
    rig.service.analysisValue = analysisTestPayload(state: 3);
    await rig.photo();
    rig.service.pendingRead = Completer<MealAnalysis>();
    rig.store.setVisible(true);
    await tester.pump(const Duration(seconds: 10));
    expect(rig.service.reads, 1);
    rig.store.setVisible(false);
    rig.service.pendingRead!.complete(
      MealAnalysis(analysisTestPayload(state: 3)),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 8));
    expect(rig.service.reads, 1);
    rig.service.pendingRead = null;
    rig.store.setVisible(true);
    await tester.pump();
    expect(rig.service.reads, 2);
    rig.store.setVisible(false);
  });
  testWidgets('enabled notices follow an off-screen analysis once', (
    tester,
  ) async {
    final rig = await RealMealRig.create();
    rig.service.analysisValue = analysisTestPayload(state: 3);
    rig.store.setAnalysisNotificationsEnabled(true);
    await rig.photo();

    rig.store.setResumed(false);
    rig.service.analysisValue = analysisTestPayload();
    await tester.pump(const Duration(seconds: 4));
    expect(rig.service.reads, 0);
    expect(rig.store.takeReadyNotice(), isNull);

    rig.store.setResumed(true);
    await tester.pump();
    final notice = rig.store.takeReadyNotice()!;
    expect(notice.analysisId, 44);
    expect(rig.store.canOpenReadyNotice(notice), isTrue);
    expect(rig.service.reads, 1);

    await rig.store.refreshAnalysis();
    expect(rig.store.takeReadyNotice(), isNull);
    await rig.auth.logout();
    expect(rig.store.canOpenReadyNotice(notice), isFalse);
  });

  testWidgets('disabling notices silences a result already being read', (
    tester,
  ) async {
    final rig = await RealMealRig.create();
    rig.service.analysisValue = analysisTestPayload(state: 3);
    rig.store.setAnalysisNotificationsEnabled(true);
    await rig.photo();
    final response = Completer<MealAnalysis>();
    rig.service.pendingRead = response;
    await tester.pump(const Duration(seconds: 2));
    expect(rig.service.reads, 1);

    rig.store.setAnalysisNotificationsEnabled(false);
    response.complete(MealAnalysis(analysisTestPayload()));
    await tester.pump();
    expect(rig.store.analysis?.state, MealAnalysisState.awaitingConfirmation);
    expect(rig.store.draft?.items, isNotEmpty);
    expect(rig.store.takeReadyNotice(), isNull);
    rig.store.setAnalysisNotificationsEnabled(true);
    expect(rig.store.takeReadyNotice(), isNull);
    await tester.pump(const Duration(milliseconds: 400));
  });
  test('manual trace, absent and zero have distinct JSON meanings', () {
    final item = MealDraftItem(
      key: 'a',
      name: 'Molho',
      grams: '40',
      resolved: true,
      values: {'ENERGIA_KCAL': '0', 'PROTEINAS_G': ''},
      traces: {'SODIO_MG'},
    );
    final nutrients = mealObjects(item.toRequest()['nutrientesManuaisPor100g']);
    expect(nutrients, hasLength(2));
    expect(nutrients.first['quantidadePor100g'], 0);
    expect(nutrients.last['possuiTrace'], isTrue);
    expect(nutrients.last['quantidadePor100g'], isNull);
  });
  test(
    'lost PUT response is reconciled by content and version, without another write',
    () async {
      final rig = await RealMealRig.create();
      await rig.store.beginEdit(MealNutrition(mealTestPayload()));
      rig.store.draft!.items.single.grams = '190';
      rig.service.failAfterSave = true;
      await rig.store.confirm();
      expect(rig.store.locked, isTrue);
      await rig.store.recover();
      expect(rig.store.draft, isNull);
      expect(rig.service.saves, 1);
    },
  );
  test(
    'late identification response cannot reopen a cancelled analysis',
    () async {
      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(state: 3);
      await rig.photo();
      final delayed = Completer<MealAnalysis>();
      rig.service.pendingRead = delayed;
      final read = rig.store.refreshAnalysis();
      await Future<void>.delayed(Duration.zero);
      rig.service.pendingRead = null;
      await rig.store.cancelAnalysis();
      delayed.complete(MealAnalysis(analysisTestPayload()));
      await read;
      expect(rig.store.analysis!.state, MealAnalysisState.cancelled);
      expect(rig.store.draft!.items, isEmpty);
    },
  );
  test(
    'photo with no food returns no fabricated item or confirmation',
    () async {
      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(foods: []);
      await rig.photo();
      expect(rig.store.draft!.items, isEmpty);
      expect(await rig.store.confirm(), isNull);
      expect(rig.service.saves, 0);
    },
  );
  test(
    'known rejected creation unlocks its draft instead of trapping it as uncertain',
    () async {
      final rig = await RealMealRig.create();
      await rig.manual();
      rig.service.saveError = const ApiException(
        type: ApiErrorType.conflict,
        origin: ApiErrorOrigin.api,
        statusCode: 409,
        message: 'Análise expirou',
      );
      await rig.store.confirm();
      expect(rig.store.locked, isFalse);
      expect(rig.store.error, 'Análise expirou');
    },
  );
  test('known numeric aggregate remains visible alongside traces', () {
    final n = MealNutrient({
      'quantidade': 20,
      'unidade': 'mg',
      'possuiTrace': true,
      'completo': false,
    });
    expect(n.display, '20 mg + traços');
  });
  test(
    'HTTP 429 reprocessing keeps retry deadline without treating rejection as an uncertain write',
    () async {
      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(state: 6);
      await rig.photo();
      rig.service.retryError = const ApiException(
        type: ApiErrorType.rateLimited,
        origin: ApiErrorOrigin.api,
        statusCode: 429,
        message: 'Quota',
        headers: {'retry-after': '60'},
      );
      await rig.store.reprocess();
      expect(rig.store.locked, isFalse);
      expect(rig.store.canRetry, isFalse);
      await rig.store.reprocess();
      expect(rig.service.retries, 1);
    },
  );
}
