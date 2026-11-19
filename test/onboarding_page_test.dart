import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:movemind/app/app_images.dart';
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
  setUpAll(() async {
    final fonts = FontLoader('BeVietnamPro')
      ..addFont(
        rootBundle.load('assets/fonts/be-vietnam-pro/BeVietnamPro-Regular.ttf'),
      )
      ..addFont(
        rootBundle.load('assets/fonts/be-vietnam-pro/BeVietnamPro-Medium.ttf'),
      )
      ..addFont(
        rootBundle.load(
          'assets/fonts/be-vietnam-pro/BeVietnamPro-SemiBold.ttf',
        ),
      );
    await fonts.load();
    final headings = FontLoader('Montserrat')
      ..addFont(
        rootBundle.load('assets/fonts/montserrat/Montserrat-SemiBold.ttf'),
      )
      ..addFont(rootBundle.load('assets/fonts/montserrat/Montserrat-Bold.ttf'));
    await headings.load();
  });

  for (final brightness in [Brightness.dark, Brightness.light]) {
    for (final setup in [
      (320.0, 1.2),
      (360.0, 1.0),
      (360.0, 1.4),
      (360.0, 1.8),
      (390.0, 1.0),
      (520.0, 1.0),
    ]) {
      final width = setup.$1;
      final textScale = setup.$2;
      testWidgets(
        'onboarding $brightness ${width}dp scale $textScale skips optional forms without writes',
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
                      textScaler: TextScaler.linear(textScale),
                      boldText: textScale == 1.2,
                      disableAnimations: textScale > 1,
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
          final mark = tester.widget<Image>(
            find.byWidgetPredicate(
              (widget) => widget is Image && widget.semanticLabel == 'MoveMind',
            ),
          );
          expect(
            (mark.image as AssetImage).assetName,
            AppImages.mark(brightness),
          );
          await tester.scrollUntilVisible(find.text('Começar'), 200);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Começar'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 2 de 4'), findsOneWidget);
          for (final label in ['Hidratação', 'Sono']) {
            final title = tester.renderObject<RenderParagraph>(
              find.text(label),
            );
            final lines = title
                .getBoxesForSelection(
                  TextSelection(baseOffset: 0, extentOffset: label.length),
                )
                .map((box) => box.top)
                .toSet();
            expect(lines, hasLength(1));
          }
          await tester.tap(find.text('Hidratação'));
          await tester.scrollUntilVisible(find.text('Continuar'), 160);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Continuar'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 3 de 4'), findsOneWidget);
          final preferenceChips = [
            find.byKey(const ValueKey('preference.lembretes_discretos')),
            find.byKey(const ValueKey('preference.registros_rapidos')),
            find.byKey(const ValueKey('preference.ritmo_livre')),
            find.byKey(const ValueKey('preference.foco_matinal')),
          ];
          for (final chip in preferenceChips) {
            expect(chip, findsOneWidget);
          }
          for (final label in [
            'Lembretes discretos',
            'Registros rápidos',
            'Ritmo livre',
            'Foco matinal',
          ]) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.text(label),
            );
            expect(paragraph.didExceedMaxLines, isFalse);
          }
          final widthsBefore = [
            for (var i = 0; i < 4; i++)
              tester.getSize(preferenceChips[i]).width,
          ];
          await tester.ensureVisible(find.text('Lembretes discretos'));
          await tester.pumpAndSettle();
          final positionsBefore = [
            for (var i = 0; i < 4; i++) tester.getTopLeft(preferenceChips[i]),
          ];
          await tester.tap(find.text('Lembretes discretos'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<Semantics>(preferenceChips.first).properties.selected,
            isTrue,
          );
          expect(
            tester.widget<Semantics>(preferenceChips.first).properties.onTap,
            isNotNull,
          );
          for (var i = 0; i < 4; i++) {
            expect(tester.getSize(preferenceChips[i]).width, widthsBefore[i]);
            expect(
              tester.getSize(preferenceChips[i]).height,
              greaterThanOrEqualTo(48),
            );
            expect(tester.getTopLeft(preferenceChips[i]), positionsBefore[i]);
          }
          if (textScale <= 1.4) {
            expect(
              positionsBefore.map((p) => p.dy).toSet().length,
              lessThan(4),
              reason: 'Larguras dos chips: $widthsBefore',
            );
          }
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Voltar para etapa 2'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 2 de 4'), findsOneWidget);
          await tester.scrollUntilVisible(find.text('Continuar'), 160);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Continuar'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Preencher depois'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Preencher depois'));
          await tester.pumpAndSettle();
          expect(find.text('Etapa 4 de 4'), findsOneWidget);
          await tester.scrollUntilVisible(
            find.text('Definir depois'),
            160,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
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
    'meta opcional preserva valor e periodicidade ao alternar cards',
    (tester) async {
      final writes = await _openGoals(tester);
      final value = find.descendant(
        of: find.byKey(const Key('goal.value.agua')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(value).controller!.text, '2,0');
      expect(tester.widget<TextField>(value).readOnly, isTrue);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('goal.agua.increase')));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(value).controller!.text, '2,25');
      await _tapGoal(tester, find.text('Período e vigência'));
      await _tapGoal(tester, find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.text('mL').last);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(value).controller!.text, '2250');
      await _tapGoal(tester, find.text('Semanal'));
      expect(tester.widget<TextField>(value).controller!.text, '15750');
      await _tapGoal(tester, find.byKey(const Key('goals.expand.sono')));
      expect(find.byKey(const Key('goal.value.agua')), findsNothing);
      await _tapGoal(tester, find.byKey(const Key('goals.expand.agua')));
      expect(tester.widget<TextField>(value).controller!.text, '15750');
      await _tapGoal(tester, find.text('Concluir configuração'));
      expect(writes, hasLength(1));
      expect((writes.single['agua'] as Map)['valorAlvo'], 15750);
      expect((writes.single['agua'] as Map)['unidade'], 'mililitros');
      expect((writes.single['agua'] as Map)['periodicidade'], 2);
    },
  );

  testWidgets('meta existente permanece intacta ao definir depois', (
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
          'inicio': '2025-01-02',
          'fim': null,
        },
        'agendadas': <Object>[],
      },
    );
    await _tapGoal(tester, find.byKey(const Key('goals.expand.sono')));
    final value = find.descendant(
      of: find.byKey(const Key('goal.value.sono')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(value).controller!.text, '56');
    await _tapGoal(tester, find.text('Período e vigência'));
    expect(find.text('Início: 02/01/2025'), findsOneWidget);
    await _tapGoal(tester, find.text('Definir depois'));
    expect(writes, isEmpty);
  });

  testWidgets('gravação incerta exige consulta e não repete por reconstrução', (
    tester,
  ) async {
    final writes = await _openGoals(tester, failFirstGoalSave: true);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await _tapGoal(tester, find.text('Concluir configuração'));
    expect(find.text('Etapa 4 de 4'), findsOneWidget);
    expect(writes, hasLength(1));
    expect(
      find.textContaining('Consulte a configuração atual'),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(writes, hasLength(1));
    await _tapGoal(tester, find.text('Consultar configuração atual'));
    expect(writes, hasLength(1));
    await _tapGoal(tester, find.text('Concluir configuração'));
    expect(writes, hasLength(2));
  });

  for (final setup in [
    (320.0, 1.2, Brightness.dark),
    (360.0, 2.0, Brightness.light),
    (360.0, 1.4, Brightness.dark),
    (390.0, 1.4, Brightness.light),
    (430.0, 1.0, Brightness.dark),
  ]) {
    testWidgets(
      'metas acessíveis ${setup.$3} ${setup.$1}dp escala ${setup.$2}',
      (tester) async {
        await _openGoals(
          tester,
          width: setup.$1,
          textScale: setup.$2,
          brightness: setup.$3,
        );
        await _tapGoal(tester, find.byType(Switch).first);
        final value = find.descendant(
          of: find.byKey(const Key('goal.value.agua')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(value);
        final field = tester.widget<TextField>(value);
        expect(field.decoration!.enabledBorder, InputBorder.none);
        expect(field.decoration!.focusedBorder, InputBorder.none);
        await _tapGoal(tester, find.byKey(const Key('goal.agua.preset.2.5')));
        expect(tester.widget<TextField>(value).controller!.text, '2,50');
        await _tapGoal(tester, find.byKey(const Key('goals.expand.sono')));
        await _tapGoal(tester, find.byKey(const Key('goals.expand.agua')));
        expect(tester.widget<TextField>(value).controller!.text, '2,50');
        expect(find.text('Selecionada'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final setup in [
    (375.0, 667.0, 1.0, Brightness.dark),
    (690.0, 360.0, 1.4, Brightness.light),
  ]) {
    testWidgets(
      'três metas em ${setup.$1}x${setup.$2} sem gravações implícitas',
      (tester) async {
        final writes = await _openGoals(
          tester,
          width: setup.$1,
          height: setup.$2,
          textScale: setup.$3,
          brightness: setup.$4,
        );
        for (final type in ['agua', 'sono', 'alimentacao']) {
          await _tapGoal(tester, find.byKey(Key('goals.expand.$type')));
          expect(tester.takeException(), isNull);
        }
        expect(writes, isEmpty);
      },
    );
  }
}

Future<List<Map<String, dynamic>>> _openGoals(
  WidgetTester tester, {
  Map<String, dynamic>? goals,
  bool failFirstGoalSave = false,
  double? width,
  double height = 844,
  double textScale = 1.4,
  Brightness brightness = Brightness.dark,
}) async {
  if (width != null) {
    tester.view.physicalSize = Size(width, height);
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
                  : TextScaler.linear(textScale),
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
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Começar'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('Continuar'), 150);
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continuar'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Preencher depois'),
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Preencher depois').first);
  await tester.pumpAndSettle();
  expect(find.text('Etapa 4 de 4'), findsOneWidget);
  return writes;
}

Future<void> _tapGoal(WidgetTester tester, Finder finder) async {
  final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
  scroll.position.jumpTo(0);
  await tester.pumpAndSettle();
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      180,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
