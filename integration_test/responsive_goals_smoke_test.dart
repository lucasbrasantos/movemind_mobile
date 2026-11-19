import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/onboarding/data/onboarding_service.dart';
import 'package:movemind/features/onboarding/providers/onboarding_store.dart';
import 'package:movemind/features/onboarding/providers/onboarding_gate.dart';
import 'package:movemind/features/onboarding/pages/onboarding_page.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:movemind/features/profile/providers/nutrition_goals_store.dart';
import 'package:movemind/features/profile/pages/goals_editor_page.dart';
import '../test/guided_goals_store_test.dart' show authFixture;
import '../test/onboarding_gate_test.dart' show MemoryOnboardingStorage;
import '../test/profile_test_helpers.dart';
import '../test/test_helpers.dart';
import 'home_v2_smoke_test.dart' as home_validation;

void main() {
  if (!const bool.fromEnvironment('POLISH_CONFIRM_ONBOARDING_ONLY')) {
    home_validation.main();
  }
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Guided goals onboarding and profile on Android', (tester) async {
    final auth = await authFixture();
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 3));
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    Map<String, dynamic>? water, sleep, food;
    var version = 0;
    var priorities = ['agua', 'sono'];
    final writes = <String>[];
    Map<String, dynamic> foodGoals() => {
      'dataReferencia': day,
      'versao': version,
      'aplicavel': food,
      'vigente': food,
      'agendada': null,
    };
    Map<String, dynamic> goals() => {
      'existeAgua': water != null,
      'existeSono': sleep != null,
      'agua': water,
      'sono': sleep,
      'agendadas': <dynamic>[],
      'alimentacao': foodGoals(),
    };
    final client = ApiClient(
      baseUrl: 'https://fixtures.example.test',
      timeout: const Duration(seconds: 2),
      tokenProvider: () => auth.token,
      onUnauthorized: auth.handleUnauthorized,
      httpClient: MockClient((request) async {
        final path = request.url.path;
        final body = request.body.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(request.body) as Map<String, dynamic>;
        if (request.method != 'GET') writes.add('${request.method} $path');
        Object? response;
        switch (path) {
          case '/api/v1/me':
            response = authPayload()['usuario'];
          case '/api/v1/me/prioridades':
            if (request.method == 'PUT') {
              priorities = (body['tipos'] as List).cast<String>();
            }
            response = {'tipos': priorities};
          case '/api/v1/me/perfil-saude':
            response = profileHealthStatusPayload(
              profile: {
                ...profileHealthPayload(),
                'pesoKg': 70,
                'alturaCm': 175,
              },
            );
          case '/api/v1/me/metas':
            if (request.method == 'PUT') {
              for (final type in ['agua', 'sono']) {
                if (body[type] is! Map<String, dynamic>) continue;
                final value = body[type] as Map<String, dynamic>;
                final snapshot = profileGoalPayload(
                  habit: type,
                  start: value['dataInicio'] as String,
                  target: value['valorAlvo'] as num,
                  unit: value['unidade'] as String,
                  periodicity: value['periodicidade'] as int,
                );
                if (type == 'agua') {
                  water = snapshot;
                } else {
                  sleep = snapshot;
                }
              }
            }
            response = goals();
          case '/api/v1/me/metas/alimentacao':
            if (request.method == 'PUT') {
              expect(body['versao'], version);
              ++version;
              food = {
                'inicio': body['dataInicio'],
                'fim': null,
                for (final key in [
                  'caloriasKcal',
                  'proteinasG',
                  'carboidratosDisponiveisG',
                  'gordurasG',
                ])
                  key: body[key],
              };
            }
            response = foodGoals();
          case '/api/v1/me/metas/alimentacao/sugestao':
            expect(body.keys.toSet(), {
              'idadeAnos',
              'pesoKg',
              'alturaCm',
              'parametroSexo',
              'nivelAtividade',
            });
            response = {
              'metodo': 'henry_2005_peso_altura_v1',
              'finalidade': 'manutencao',
              'caloriasKcal': 2350,
              'proteinasG': 118,
              'carboidratosDisponiveisG': 294,
              'gordurasG': 78,
            };
          default:
            throw StateError('Unexpected fixture path $path');
        }
        return jsonResponse(envelope(response));
      }),
    );
    final onboarding = OnboardingStore(OnboardingService(client), auth: auth);
    final gate = OnboardingGate(
      authStore: auth,
      storage: MemoryOnboardingStorage(),
      enabled: true,
      force: false,
    );
    final profile = ProfileStore(
      service: ProfileService(client),
      authStore: auth,
    );
    final nutrition = NutritionGoalsStore(
      service: ProfileService(client),
      auth: auth,
      onSaved: () async {},
    );
    final mode = ValueNotifier(ThemeMode.dark),
        width = ValueNotifier(390.0),
        scale = ValueNotifier(1.0),
        showOnboarding = ValueNotifier(true);
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthStore>.value(value: auth),
          ChangeNotifierProvider<OnboardingStore>.value(value: onboarding),
          ChangeNotifierProvider<OnboardingGate>.value(value: gate),
          ChangeNotifierProvider<ProfileStore>.value(value: profile),
          ChangeNotifierProvider<NutritionGoalsStore>.value(value: nutrition),
        ],
        child: ListenableBuilder(
          listenable: Listenable.merge([mode, width, scale, showOnboarding]),
          builder: (context, _) => MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: mode.value,
            builder: (context, child) => Center(
              child: SizedBox(
                width: width.value,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(width.value, MediaQuery.sizeOf(context).height),
                    textScaler: TextScaler.linear(scale.value),
                    disableAnimations: scale.value > 1,
                  ),
                  child: RepaintBoundary(key: boundaryKey, child: child!),
                ),
              ),
            ),
            home: showOnboarding.value
                ? const OnboardingPage()
                : Builder(
                    builder: (context) => Scaffold(
                      body: Center(
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const GoalsEditorPage(),
                            ),
                          ),
                          child: const Text('Abrir metas'),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      if (target.evaluate().isEmpty) {
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          target,
          180,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final picture =
          await (boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      try {
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        binding.reportData ??= <String, dynamic>{};
        binding.reportData!['screenshots'] ??= <dynamic>[];
        (binding.reportData!['screenshots'] as List<dynamic>).add({
          'screenshotName': name,
          'bytes': bytes!.buffer.asUint8List().toList(),
        });
      } finally {
        picture.dispose();
      }
    }

    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await capture('welcome-${theme.name}');
    }
    await tap(find.text('Começar'));
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await capture('priorities-${theme.name}');
    }
    await tap(find.text('Alimentação'));
    await tap(find.text('Continuar'));
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await capture('health-${theme.name}');
    }
    final notesField = find.byKey(
      const ValueKey('health.Informações adicionais (opcional)'),
    );
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await tester.ensureVisible(notesField);
      await tester.pumpAndSettle();
      await capture('health-notes-${theme.name}');
    }
    await tap(find.text('Preencher depois'));
    await tap(find.byType(Switch).first);
    final variants = <Map<String, Object>>[];
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      for (final dp in [320.0, 360.0, 390.0, 430.0]) {
        width.value = dp;
        for (final factor in [1.0, 2.0]) {
          scale.value = factor;
          await tester.pumpAndSettle();
          for (final type in ['agua', 'sono', 'alimentacao']) {
            if (type == 'alimentacao' ||
                find.byKey(Key('goal.value.$type')).evaluate().isEmpty) {
              await tap(find.byKey(Key('goals.expand.$type')));
            }
            await tester.ensureVisible(
              type == 'alimentacao'
                  ? find.byType(Switch).last
                  : find.byKey(Key('goal.value.$type')),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            if (dp == 320 || dp == 390 && factor == 1) {
              await capture(
                'onboarding-$type-${theme.name}-${dp.toInt()}-${(factor * 100).toInt()}',
              );
            }
          }
          variants.add({
            'theme': theme.name,
            'widthDp': dp,
            'textScale': factor,
          });
        }
      }
    }
    width.value = 390;
    scale.value = 1;
    mode.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    if (!tester.widget<Switch>(find.byType(Switch).last).value) {
      await tap(find.byType(Switch).last);
    }
    await tap(find.byKey(const Key('goals.food.estimate')));
    final age = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == 'Idade',
    );
    await tester.ensureVisible(age);
    tester.widget<TextField>(age).controller!.text = '25';
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(find.text('Masculino'));
    await tap(find.text('Baixa'));
    expect(
      tester.widget<TextField>(age).controller!.text,
      '25',
      reason: 'Synthetic age stays in its form',
    );
    await tap(find.byKey(const Key('goals.food.calculate')));
    await tester.ensureVisible(find.text('Prévia de manutenção'));
    await tester.pumpAndSettle();
    await capture('nutrition-preview-dark');
    await tap(find.byKey(const Key('goals.food.use-suggestion')));
    expect(food, isNull);
    await tap(find.text('Concluir configuração'));
    expect(gate.shouldShow, isFalse);
    expect(food!['caloriasKcal'], 2350);
    expect(priorities, contains('alimentacao'));
    showOnboarding.value = false;
    await tester.pumpAndSettle();
    await tap(find.text('Abrir metas'));
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      mode.value = theme;
      await tester.pumpAndSettle();
      for (final type in ['agua', 'sono', 'alimentacao']) {
        if (type != 'agua' ||
            find.byKey(const Key('goal.value.agua')).evaluate().isEmpty) {
          await tap(find.byKey(Key('goals.expand.$type')));
        }
        await capture('profile-goals-$type-${theme.name}');
      }
    }
    binding.reportData!['guided_goals_run'] = {
      'fixturesOnly': true,
      'realApiOrAuth': false,
      'syntheticTextEntry':
          'Controller assignment; native keyboard text entry not validated',
      'physicalDeviceValidated': false,
      'talkBackManualValidated': false,
      'variants': variants,
      'onboardingAcceptedSuggestionAndSaved': true,
      'screenshotMethod':
          'Android Flutter RepaintBoundary 2x; system bars and native keyboard excluded',
      'writes': writes,
    };
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    onboarding.dispose();
    gate.dispose();
    profile.dispose();
    nutrition.dispose();
    auth.dispose();
    mode.dispose();
    width.dispose();
    scale.dispose();
    showOnboarding.dispose();
  });
}
