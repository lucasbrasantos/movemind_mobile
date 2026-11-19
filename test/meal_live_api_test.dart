import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/meals/data/meal_service.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:uuid/uuid.dart';

/// Opt-in: the caller must verify movemind_temp1 before enabling this test.
/// Credentials are passed through the process environment, never the repository.
void main() {
  final enabled = Platform.environment['MOVEMIND_MEALS_E2E'] == 'true';
  test(
    'real API photo → analysis → preview → confirm → history → edit → delete',
    () async {
      String? token;
      final client = ApiClient(
        baseUrl:
            Platform.environment['MOVEMIND_E2E_URL'] ?? 'http://127.0.0.1:5013',
        timeout: const Duration(seconds: 30),
        tokenProvider: () => token,
        onUnauthorized: () async {},
      );
      final service = MealService(
        client,
        uploadTimeout: const Duration(seconds: 90),
      );
      final auth = await client.post(
        '/api/v1/auth/login',
        body: {
          'email': Platform.environment['MOVEMIND_E2E_EMAIL'],
          'senha': Platform.environment['MOVEMIND_E2E_PASSWORD'],
        },
      );
      expect(auth.isRequestSuccessful, isTrue);
      token = mealObject(auth.payload)['token'] as String;
      final request = const Uuid().v4();
      final uploaded = await service.upload(
        File('assets/images/healthy-food-1.jpg').absolute.path,
        request,
      );
      expect(uploaded.id, greaterThan(0));
      expect((await service.analysisByRequest(request)).id, uploaded.id);
      int? mealId;
      var analysis = uploaded;
      try {
        final deadline = DateTime.now().add(const Duration(minutes: 6));
        while (analysis.processing && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(seconds: 2));
          analysis = await service.analysis(uploaded.id);
        }
        expect(
          analysis.state,
          MealAnalysisState.awaitingConfirmation,
          reason: analysis.failureMessage ?? 'A análise não concluiu no prazo',
        );
        final photo = await service.photo(analysis.id, analysis: true);
        expect(Uri.parse(photo['url'] as String).scheme, 'https');
        final items = <Json>[];
        for (final food in analysis.foods) {
          if (food.grams == null) continue;
          if (food.principal != null && !food.needsReview) {
            items.add({'alimentoId': food.principal!.id, 'gramas': food.grams});
          } else if (food.estimated) {
            items.add({
              'analiseItemId': food.itemId,
              'descricao': food.name,
              'gramas': food.grams,
            });
          }
        }
        // A real reviewer resolves unresolved food manually; there is no invented
        // catalog candidate or nutrient calculation in this client test.
        if (items.isEmpty) {
          items.add({
            'descricao': 'Porção revisada no teste',
            'gramas': 100,
            'nutrientesManuaisPor100g': [],
          });
        }
        final draft = {
          'analiseId': analysis.id,
          'descricao': 'Validação mobile etapa 2',
          'dataHoraRegistro': recordTimestamp(brasiliaNow()),
          'itens': items,
        };
        final preview = await service.preview(draft);
        expect(preview.items.length, items.length);
        final confirm = {...draft, 'idRequisicao': const Uuid().v4()};
        final meal = await service.save(confirm);
        mealId = meal.id;
        expect((await service.byRequest(meal.requestId!)).id, meal.id);
        expect((await service.save(confirm)).id, meal.id);
        expect((await service.get(meal.id)).items.length, items.length);
        final history = await service.list(RecordRange.days(brasiliaNow(), 1));
        expect(history.items.any((i) => i.id == meal.id), isTrue);
        final editing = {
          'descricao': meal.description,
          'dataHoraRegistro': meal.json['dataHoraRegistro'],
          'versao': meal.version,
          'itens': [
            for (final item in meal.items)
              {
                'id': item.id,
                if (item.foodId != null) 'alimentoId': item.foodId,
                'descricao': item.name,
                'gramas': item.grams + 10,
              },
          ],
        };
        final editedPreview = await service.preview(editing, id: meal.id);
        final unchanged = await service.get(meal.id);
        expect(unchanged.version, meal.version);
        expect(unchanged.items.first.grams, meal.items.first.grams);
        final edited = await service.save(editing, id: meal.id);
        expect(edited.version, isNot(meal.version));
        expect(
          editedPreview.totals.map((n) => n.amount),
          edited.totals.map((n) => n.amount),
        );
        await expectLater(
          service.preview(editing, id: meal.id),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 409),
          ),
        );
        expect(
          (await service.summary(brasiliaNow()))['quantidadeRegistros'],
          greaterThan(0),
        );
        final evidence = File('build/meals-stage2/live-api.json');
        await evidence.parent.create(recursive: true);
        await evidence.writeAsString(
          '''{"analysisId":${analysis.id},"mealId":${meal.id},"foods":${items.length},"historicalPreviewMatchesPut":true,"confirmationIdempotent":true}''',
        );
      } finally {
        if (mealId != null) {
          await service.delete(mealId);
          await expectLater(
            service.get(mealId),
            throwsA(
              isA<ApiException>().having((e) => e.statusCode, 'status', 404),
            ),
          );
        } else if (analysis.state != MealAnalysisState.confirmed) {
          await service.cancel(analysis.id);
        }
      }
    },
    skip: !enabled
        ? 'Opt-in com API local e movemind_temp1 verificados'
        : false,
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
