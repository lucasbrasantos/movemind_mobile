import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/onboarding/data/onboarding_service.dart';
import 'package:movemind/features/onboarding/pages/onboarding_page.dart';
import 'package:movemind/features/onboarding/providers/onboarding_gate.dart';
import 'package:movemind/features/onboarding/providers/onboarding_store.dart';
import 'package:provider/provider.dart';

import 'onboarding_gate_test.dart' show MemoryOnboardingStorage;
import 'test_helpers.dart';

void main() {
  for (final brightness in [Brightness.dark, Brightness.light]) {
    for (final width in [360.0, 390.0]) {
      testWidgets(
        'onboarding $brightness ${width}dp skips optional forms without writes',
        (tester) async {
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final calls = <String>[];
          final client = ApiClient(
            baseUrl: 'http://localhost:5013',
            timeout: const Duration(seconds: 1),
            tokenProvider: () => 'token',
            onUnauthorized: () async {},
            httpClient: MockClient((request) async {
              calls.add('${request.method} ${request.url.path}');
              switch (request.url.path) {
                case '/api/v1/me/prioridades':
                  return jsonResponse(envelope({'tipos': <String>[]}));
                case '/api/v1/me/perfil-saude':
                  return jsonResponse(
                    envelope({'existe': false, 'perfil': null}),
                  );
                case '/api/v1/me/metas':
                  return jsonResponse(
                    envelope({
                      'agua': null,
                      'sono': null,
                      'agendadas': <Object>[],
                    }),
                  );
              }
              return jsonResponse(envelope(null), status: 404);
            }),
          );
          final auth = buildAuthStore(
            storage: MemorySessionStorage(),
            handler: (request) async => jsonResponse(envelope(authPayload())),
          );
          await auth.initialize();
          await auth.login(email: 'user@test.com', password: 'secret');
          final memory = MemoryOnboardingStorage();
          final gate = OnboardingGate(
            authStore: auth,
            storage: memory,
            enabled: true,
            force: false,
          );
          final store = OnboardingStore(OnboardingService(client));
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: gate),
                ChangeNotifierProvider.value(value: store),
              ],
              child: MaterialApp(
                theme: brightness == Brightness.dark
                    ? AppTheme.dark()
                    : AppTheme.light(),
                home: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: width == 360
                          ? const TextScaler.linear(1.4)
                          : TextScaler.noScaling,
                      disableAnimations: width == 360,
                    ),
                    child: const OnboardingPage(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(store.error, isNull, reason: '$calls');
          expect(calls.length, 3);
          expect(find.text('Etapa 1 de 4'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Começar'), 200);
          await tester.tap(find.text('Começar'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 2 de 4'), findsOneWidget);
          await tester.tap(find.text('Hidratação'));
          await tester.scrollUntilVisible(find.text('Continuar'), 160);
          await tester.tap(find.text('Continuar'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 3 de 4'), findsOneWidget);
          await tester.tap(find.byTooltip('Voltar para etapa 2'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 2 de 4'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Continuar'), 160);
          await tester.tap(find.text('Continuar'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Preencher depois'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Preencher depois'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 4 de 4'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Definir depois'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Definir depois'));
          await tester.pumpAndSettle();
          expect(gate.shouldShow, isFalse);
          expect(memory.complete, contains(7));
          expect(calls.where((c) => c.startsWith('PUT ')), [
            'PUT /api/v1/me/prioridades',
          ]);
          await tester.pumpWidget(const SizedBox.shrink());
          auth.dispose();
        },
      );
    }
  }

  testWidgets(
    'meta simples permite ajuste e mantém resumo semanal ao recolher',
    (tester) async {
      final writes = await _openGoals(tester);
      expect(find.text('Valor alvo (L)'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '2,0',
      );
      expect(
        tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip('Aumentar meta de Água'),
            matching: find.byType(IconButton),
          ),
        ).onPressed,
        isNull,
      );
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text('Valor alvo (L)'), findsOneWidget);
      await tester.tap(find.byTooltip('Aumentar meta de Água'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '2,25',
      );
      await tester.tap(find.text('Mais opções').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('mL').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '2250',
      );
      await tester.scrollUntilVisible(
        find.text('Semanal'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Semanal'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '15750',
      );
      await tester.scrollUntilVisible(
        find.text('Ocultar opções'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ocultar opções'));
      await tester.pumpAndSettle();
      expect(find.text('Meta por semana'), findsOneWidget);
      expect(find.text('Mais opções'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Concluir configuração'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Concluir configuração'));
      await tester.pumpAndSettle();
      expect(writes, hasLength(1));
      expect((writes.single['agua'] as Map)['valorAlvo'], 15750);
      expect((writes.single['agua'] as Map)['unidade'], 'mililitros');
      expect((writes.single['agua'] as Map)['periodicidade'], 2);
    },
  );

  testWidgets('meta existente mantém configuração ao definir depois', (
    tester,
  ) async {
    final writes = await _openGoals(
      tester,
      goals: {
        'agua': null,
        'sono': {
          'valorAlvo': 56,
          'unidade': 'horas',
          'periodicidade': 2,
          'inicio': DateTime.now().toIso8601String().substring(0, 10),
          'fim': null,
        },
        'agendadas': <Object>[],
      },
    );
    await tester.scrollUntilVisible(
      find.text('Meta existente'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Meta por semana'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Definir depois'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Definir depois'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
  });

  testWidgets(
    'falha ao salvar meta mantém a etapa e permite tentar novamente',
    (tester) async {
      final writes = await _openGoals(tester, failFirstGoalSave: true);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Concluir configuração'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Concluir configuração'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa 4 de 4'), findsOneWidget);
      expect(find.text('Falha ao salvar'), findsOneWidget);
      expect(writes, hasLength(1));
      await tester.tap(find.text('Concluir configuração'));
      await tester.pumpAndSettle();
      expect(writes, hasLength(2));
    },
  );

  for (final setup in [(360.0, Brightness.dark), (390.0, Brightness.light)]) {
    testWidgets(
      'card de meta ${setup.$2} em ${setup.$1}dp com texto ampliado',
      (tester) async {
        await _openGoals(tester, width: setup.$1, brightness: setup.$2);
        await tester.tap(find.byType(Switch).first);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Mais opções').first,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Mais opções').first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<List<Map<String, dynamic>>> _openGoals(
  WidgetTester tester, {
  Map<String, dynamic>? goals,
  bool failFirstGoalSave = false,
  double? width,
  Brightness brightness = Brightness.dark,
}) async {
  if (width != null) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final writes = <Map<String, dynamic>>[];
  final client = ApiClient(
    baseUrl: 'http://localhost:5013',
    timeout: const Duration(seconds: 1),
    tokenProvider: () => 'token',
    onUnauthorized: () async {},
    httpClient: MockClient((request) async {
      switch (request.url.path) {
        case '/api/v1/me/prioridades':
          return jsonResponse(
            envelope({
              'tipos': ['agua'],
            }),
          );
        case '/api/v1/me/perfil-saude':
          return jsonResponse(envelope({'existe': false, 'perfil': null}));
        case '/api/v1/me/metas':
          if (request.method == 'PUT') {
            writes.add(jsonDecode(request.body) as Map<String, dynamic>);
            if (failFirstGoalSave && writes.length == 1) {
              return jsonResponse(
                envelope(null, success: false, error: 'Falha ao salvar'),
                status: 500,
              );
            }
            return jsonResponse(envelope({}));
          }
          return jsonResponse(
            envelope(
              goals ?? {'agua': null, 'sono': null, 'agendadas': <Object>[]},
            ),
          );
      }
      return jsonResponse(envelope(null), status: 404);
    }),
  );
  final auth = buildAuthStore(
    storage: MemorySessionStorage(),
    handler: (request) async => jsonResponse(envelope(authPayload())),
  );
  await auth.initialize();
  await auth.login(email: 'user@test.com', password: 'secret');
  final gate = OnboardingGate(
    authStore: auth,
    storage: MemoryOnboardingStorage(),
    enabled: true,
    force: false,
  );
  final store = OnboardingStore(OnboardingService(client));
  addTearDown(() {
    gate.dispose();
    store.dispose();
    auth.dispose();
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: gate),
        ChangeNotifierProvider.value(value: store),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: width == null
                  ? TextScaler.noScaling
                  : const TextScaler.linear(1.4),
              disableAnimations: width != null,
            ),
            child: const OnboardingPage(),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Começar'), 200);
  await tester.tap(find.text('Começar'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Continuar'), 150);
  await tester.tap(find.text('Continuar'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Preencher depois'),
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Preencher depois').first);
  await tester.pumpAndSettle();
  expect(find.text('Etapa 4 de 4'), findsOneWidget);
  return writes;
}
