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
    'meta simples permite ajuste e mantém título semanal ao recolher',
    (tester) async {
      final writes = await _openGoals(tester);
      expect(find.text('Água por dia'), findsOneWidget);
      expect(find.text('Meta por dia'), findsNothing);
      expect(find.text('Meta por noite'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '2,0',
      );
      expect(
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip('Aumentar meta de Água'),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text('Água por dia'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Aumentar meta de Água'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aumentar meta de Água'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '2,25',
      );
      await tester.ensureVisible(find.text('Mais opções').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mais opções').first);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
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
      await tester.ensureVisible(find.text('Mais opções'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mais opções'));
      await tester.pumpAndSettle();
      expect(find.text('Água por semana'), findsOneWidget);
      expect(find.text('Meta por semana'), findsNothing);
      expect(find.text('Mais opções'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Concluir configuração'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();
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
      find.text('Sono por semana'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Meta existente'), findsNothing);
    expect(find.text('Meta por semana'), findsNothing);
    expect(find.byType(Switch), findsOneWidget);
    final sleepOptions = find.byTooltip('Mais opções');
    expect(
      tester.getTopLeft(sleepOptions).dy,
      lessThan(tester.getBottomRight(find.text('Descanso restaurador')).dy),
    );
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
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir configuração'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa 4 de 4'), findsOneWidget);
      expect(
        find.text(
          'Não foi possível salvar as alterações agora. Tente novamente.',
        ),
        findsOneWidget,
      );
      expect(writes, hasLength(1));
      await tester.tap(find.text('Concluir configuração'));
      await tester.pumpAndSettle();
      expect(writes, hasLength(2));
    },
  );

  for (final setup in [
    (320.0, 1.2, Brightness.dark),
    (360.0, 1.8, Brightness.light),
    (360.0, 1.4, Brightness.dark),
    (390.0, 1.4, Brightness.light),
    (390.0, 1.0, Brightness.dark),
  ]) {
    testWidgets(
      'card de meta ${setup.$3} em ${setup.$1}dp com escala ${setup.$2}',
      (tester) async {
        await _openGoals(
          tester,
          width: setup.$1,
          textScale: setup.$2,
          brightness: setup.$3,
        );
        await tester.ensureVisible(find.byType(Switch).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Switch).first);
        await tester.pumpAndSettle();
        final titleHeight = tester.getSize(find.text('Água por dia')).height;
        expect(
          tester
              .renderObject<RenderParagraph>(find.text('Água por dia'))
              .didExceedMaxLines,
          isFalse,
        );
        final valueRow = find.byKey(const ValueKey('goal.value.agua'));
        final valueField = find.descendant(
          of: valueRow,
          matching: find.byType(TextField),
        );
        final unit = find.descendant(of: valueRow, matching: find.text('L'));
        final valueGroupCenter =
            (tester.getTopLeft(valueField).dx + tester.getTopRight(unit).dx) /
            2;
        expect(valueGroupCenter, closeTo(tester.getCenter(valueRow).dx, 1));
        expect(tester.getSize(valueField).width, greaterThanOrEqualTo(48));
        final options = find.byTooltip('Mais opções').first;
        await tester.ensureVisible(options);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(options).dy,
          lessThan(tester.getBottomRight(find.text('Hidratação contínua')).dy),
        );
        await tester.tap(options);
        await tester.pumpAndSettle();
        expect(find.byTooltip('Ocultar opções'), findsOneWidget);
        expect(tester.getSize(find.text('Água por dia')).height, titleHeight);
        expect(find.text('Meta existente'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final setup in [
    (375.0, 667.0, 1.0, Brightness.dark),
    (690.0, 360.0, 1.4, Brightness.light),
  ]) {
    testWidgets('cards de meta ${setup.$4} em ${setup.$1}×${setup.$2}dp', (
      tester,
    ) async {
      await _openGoals(
        tester,
        width: setup.$1,
        height: setup.$2,
        textScale: setup.$3,
        brightness: setup.$4,
      );
      expect(find.text('Água por dia'), findsOneWidget);
      expect(find.text('Sono por noite'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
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
