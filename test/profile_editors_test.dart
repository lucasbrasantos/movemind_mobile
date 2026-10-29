import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/profile/pages/goals_editor_page.dart';
import 'package:movemind/features/profile/pages/health_editor_page.dart';
import 'package:movemind/features/profile/pages/priorities_editor_page.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:provider/provider.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

class _ProfileApi {
  Map<String, dynamic> health = profileHealthPayload();
  List<String> priorities = ['agua', 'sono'];
  Map<String, dynamic> goals = profileGoalsPayload();
  final writes = <http.Request>[];
  final reads = <http.Request>[];
  Completer<void>? holdRead;
  Completer<void>? holdWrite;
  bool failLoad = false;
  bool failSave = false;
  bool healthExists = true;

  Future<http.Response> handle(http.Request request) async {
    if (request.method == 'PUT') {
      writes.add(request);
      await holdWrite?.future;
      if (failSave) {
        return jsonResponse(
          envelope(
            null,
            success: false,
            error: 'Não foi possível salvar. Tente novamente.',
          ),
        );
      }
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      late final Object payload;
      switch (request.url.path) {
        case '/api/v1/me/perfil-saude':
          health = {...health, ...input};
          healthExists = true;
          payload = health;
        case '/api/v1/me/prioridades':
          priorities = (input['tipos'] as List).cast<String>();
          payload = {'tipos': priorities};
        default:
          final habit = request.url.path.split('/').last;
          final goal = {
            ...profileGoalPayload(habit: habit),
            ...input,
            'inicio': input['dataInicio'],
            'fim': input['dataFim'],
          };
          goals = {...goals, habit: goal};
          payload = goal;
      }
      return jsonResponse(envelope(payload));
    }
    reads.add(request);
    await holdRead?.future;
    if (failLoad) return jsonResponse(envelope(null), status: 503);
    return jsonResponse(
      envelope(switch (request.url.path) {
        '/api/v1/me/perfil-saude' => profileHealthStatusPayload(
          exists: healthExists,
          profile: health,
        ),
        '/api/v1/me/prioridades' => {'tipos': priorities},
        '/api/v1/me/metas' => goals,
        _ => profilePayload(request),
      }),
    );
  }
}

Future<ProfileStore> _pumpEditor(
  WidgetTester tester,
  Widget editor, {
  _ProfileApi? api,
  double width = 390,
  double scale = 1,
  Brightness brightness = Brightness.dark,
  bool load = true,
  bool settle = true,
  bool reducedMotion = true,
}) async {
  api ??= _ProfileApi();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final auth = await buildProfileAuth();
  final store = buildProfileStore(auth, handler: api.handle);
  if (load) await store.ensureLoaded();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthStore>.value(value: auth),
        ChangeNotifierProvider<ProfileStore>.value(value: store),
      ],
      child: RepaintBoundary(
        key: const Key('profile.editor.capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reducedMotion,
              padding: const EdgeInsets.only(top: 24, bottom: 24),
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  key: const Key('editor.open'),
                  onPressed: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute<void>(builder: (_) => editor)),
                  child: const Text('Abrir editor de teste'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('editor.open')));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return store;
}

Finder _healthField(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is TextField &&
      (widget.decoration?.labelText == label ||
          widget.key == ValueKey('health.$label')),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.pump();
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _captureFull(WidgetTester tester, String filename) async {
  final directory = Platform.environment['PROFILE_RENDER_DIR'];
  if (directory == null) return;
  final scroll = find.byType(SingleChildScrollView).last;
  final state = tester.state<ScrollableState>(
    find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
  );
  final original = tester.view.physicalSize;
  try {
    tester.view.physicalSize = Size(
      original.width,
      original.height + state.position.maxScrollExtent.ceil() + 1,
    );
    state.position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('profile.editor.capture')),
      );
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$filename',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    tester.view.physicalSize = original;
    await tester.pumpAndSettle();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, paths) in [
      ('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']),
      (
        'Montserrat',
        [
          'assets/fonts/montserrat/Montserrat-SemiBold.ttf',
          'assets/fonts/montserrat/Montserrat-Bold.ttf',
        ],
      ),
      (
        'BeVietnamPro',
        [
          'assets/fonts/be-vietnam-pro/BeVietnamPro-Regular.ttf',
          'assets/fonts/be-vietnam-pro/BeVietnamPro-Medium.ttf',
          'assets/fonts/be-vietnam-pro/BeVietnamPro-SemiBold.ttf',
        ],
      ),
    ]) {
      final loader = FontLoader(family);
      for (final path in paths) {
        loader.addFont(rootBundle.load(path));
      }
      await loader.load();
    }
  });

  for (final (name, editor) in const [
    ('health', HealthEditorPage()),
    ('priorities', PrioritiesEditorPage()),
    ('goals', GoalsEditorPage()),
  ]) {
    for (final useBack in [false, true]) {
      testWidgets(
        '$name reduced-motion loading stays static and ${useBack ? 'back' : 'cancel'} discards a late read safely',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final api = _ProfileApi()..holdRead = Completer<void>();
          try {
            final store = await _pumpEditor(
              tester,
              editor,
              api: api,
              load: false,
              settle: false,
            );
            // A pending GET does not keep animation frames scheduled when
            // reduced motion is enabled. The loading announcement remains.
            await tester.pumpAndSettle();
            expect(store.status, ProfileStatus.loading);
            expect(api.reads, hasLength(4));
            expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
            expect(find.byType(CircularProgressIndicator), findsNothing);
            expect(find.bySemanticsLabel('Carregando dados…'), findsOneWidget);
            expect(find.byKey(const Key('profile.editor.save')), findsNothing);

            await _tap(
              tester,
              useBack ? find.byTooltip('Voltar') : find.text('Cancelar'),
            );
            expect(find.byType(editor.runtimeType), findsNothing);
            expect(find.byKey(const Key('editor.open')), findsOneWidget);
            expect(find.text('Descartar alterações?'), findsNothing);
            expect(api.writes, isEmpty);
            expect(store.status, ProfileStatus.loading);

            api.holdRead!.complete();
            await tester.pumpAndSettle();
            expect(store.status, ProfileStatus.ready);
            expect(find.byType(editor.runtimeType), findsNothing);
            expect(api.writes, isEmpty);
            expect(tester.takeException(), isNull);
          } finally {
            if (!api.holdRead!.isCompleted) api.holdRead!.complete();
            semantics.dispose();
          }
        },
      );
    }
  }

  testWidgets(
    'normal-motion loading uses the progress indicator until GET completes',
    (tester) async {
      final api = _ProfileApi()..holdRead = Completer<void>();
      try {
        final store = await _pumpEditor(
          tester,
          const PrioritiesEditorPage(),
          api: api,
          load: false,
          settle: false,
          reducedMotion: false,
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(store.status, ProfileStatus.loading);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byIcon(Icons.hourglass_top_rounded), findsNothing);
        api.holdRead!.complete();
        await tester.pumpAndSettle();
        expect(store.status, ProfileStatus.ready);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Hidratação'), findsOneWidget);
        expect(api.writes, isEmpty);
        expect(tester.takeException(), isNull);
      } finally {
        if (!api.holdRead!.isCompleted) api.holdRead!.complete();
      }
    },
  );

  testWidgets('health save sends a complete draft and leaves after success', (
    tester,
  ) async {
    final api = _ProfileApi();
    await _pumpEditor(tester, const HealthEditorPage(), api: api);
    await tester.enterText(_healthField('Peso (kg)'), '74,25');
    await _tap(tester, find.byKey(const Key('profile.editor.save')));

    expect(api.writes, hasLength(1));
    expect(jsonDecode(api.writes.single.body), {
      'pesoKg': 74.25,
      'alturaCm': 174.0,
      'objetivoPrincipal': 'Manter uma rotina equilibrada',
      'preferencias': 'Prefiro registrar ao fim do dia',
      'preferenciasUso': ['ritmo_livre'],
      'observacoes': 'Observação de teste preservada',
    });
    expect(find.byType(HealthEditorPage), findsNothing);
    expect(find.text('Descartar alterações?'), findsNothing);
  });

  testWidgets('cancel keeps a draft until explicit discard and never writes', (
    tester,
  ) async {
    final api = _ProfileApi();
    await _pumpEditor(tester, const HealthEditorPage(), api: api);
    await tester.enterText(
      _healthField('Objetivo principal'),
      'Rascunho local',
    );
    await _tap(tester, find.text('Cancelar'));
    expect(find.text('Descartar alterações?'), findsOneWidget);
    await _tap(tester, find.text('Continuar editando'));
    expect(
      tester
          .widget<TextField>(_healthField('Objetivo principal'))
          .controller!
          .text,
      'Rascunho local',
    );
    await _tap(tester, find.text('Cancelar'));
    await _tap(tester, find.text('Descartar'));
    expect(find.byType(HealthEditorPage), findsNothing);
    expect(api.writes, isEmpty);
    expect(api.health['objetivoPrincipal'], 'Manter uma rotina equilibrada');
  });

  testWidgets('unchanged health save closes without replacing server data', (
    tester,
  ) async {
    final api = _ProfileApi();
    await _pumpEditor(tester, const HealthEditorPage(), api: api);
    await _tap(tester, find.byKey(const Key('profile.editor.save')));
    expect(api.writes, isEmpty);
    expect(find.byType(HealthEditorPage), findsNothing);
  });

  testWidgets(
    'health validation blocks invalid weight and allows an explicit clear',
    (tester) async {
      final api = _ProfileApi();
      await _pumpEditor(tester, const HealthEditorPage(), api: api);
      await tester.enterText(_healthField('Peso (kg)'), '701');
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(find.textContaining('Confira peso'), findsOneWidget);
      expect(api.writes, isEmpty);
      await tester.ensureVisible(_healthField('Peso (kg)'));
      await tester.enterText(_healthField('Peso (kg)'), '');
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect((jsonDecode(api.writes.single.body) as Map)['pesoKg'], isNull);
      expect(api.health['observacoes'], 'Observação de teste preservada');
    },
  );

  testWidgets('an absent health record opens an empty optional form', (
    tester,
  ) async {
    final api = _ProfileApi()..healthExists = false;
    await _pumpEditor(tester, const HealthEditorPage(), api: api);
    expect(
      tester.widget<TextField>(_healthField('Peso (kg)')).controller!.text,
      isEmpty,
    );
    await tester.enterText(
      _healthField('Objetivo principal'),
      'Minha nova rotina',
    );
    await _tap(tester, find.byKey(const Key('profile.editor.save')));
    final input = jsonDecode(api.writes.single.body) as Map;
    expect(input['objetivoPrincipal'], 'Minha nova rotina');
    expect(input['preferenciasUso'], isEmpty);
    expect(input['alturaCm'], isNull);
  });

  testWidgets('editor load failure can be retried without writing', (
    tester,
  ) async {
    final api = _ProfileApi()..failLoad = true;
    final store = await _pumpEditor(
      tester,
      const PrioritiesEditorPage(),
      api: api,
      load: false,
    );
    expect(store.status, ProfileStatus.error);
    expect(find.text('Tentar novamente'), findsOneWidget);
    api.failLoad = false;
    await _tap(tester, find.text('Tentar novamente'));
    expect(store.status, ProfileStatus.ready);
    expect(find.text('Hidratação'), findsOneWidget);
    expect(api.writes, isEmpty);
  });

  testWidgets(
    'priorities can be empty and explicit save changes only priorities',
    (tester) async {
      final api = _ProfileApi();
      await _pumpEditor(tester, const PrioritiesEditorPage(), api: api);
      await _tap(tester, find.text('Hidratação'));
      await _tap(tester, find.text('Sono'));
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(api.writes, hasLength(1));
      expect(api.writes.single.url.path, '/api/v1/me/prioridades');
      expect(jsonDecode(api.writes.single.body), {'tipos': []});
      expect(find.byType(PrioritiesEditorPage), findsNothing);
    },
  );

  testWidgets(
    'save blocks repeated taps and failed save keeps the draft for retry',
    (tester) async {
      final api = _ProfileApi()..failSave = true;
      await _pumpEditor(tester, const PrioritiesEditorPage(), api: api);
      await _tap(tester, find.text('Sono'));
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(
        find.text('Não foi possível salvar. Tente novamente.'),
        findsOneWidget,
      );
      expect(api.writes, hasLength(1));
      api
        ..failSave = false
        ..holdWrite = Completer<void>();
      final save = find.byKey(const Key('profile.editor.save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.tap(save);
      await tester.pump();
      expect(api.writes, hasLength(2));
      api.holdWrite!.complete();
      await tester.pumpAndSettle();
      expect(jsonDecode(api.writes.last.body), {
        'tipos': ['agua'],
      });
      expect(find.byType(PrioritiesEditorPage), findsNothing);
    },
  );

  testWidgets(
    'historical goal requires an explicit start before a single-habit save',
    (tester) async {
      final api = _ProfileApi()
        ..goals = profileGoalsPayload(
          water: profileGoalPayload(
            target: 16100,
            unit: 'mililitros',
            periodicity: 2,
            start: '2025-01-02',
            notes: 'Conservar histórico',
          ),
        );
      final originalSleep = jsonEncode(api.goals['sono']);
      await _pumpEditor(
        tester,
        const GoalsEditorPage(initialHabit: 'agua'),
        api: api,
      );
      await _tap(tester, find.text('Período e vigência'));
      expect(find.text('Início: 02/01/2025'), findsWidgets);
      final value = find.descendant(
        of: find.byKey(const Key('goal.value.agua')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(value);
      await tester.enterText(value, '17500');
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(find.textContaining('nova data de início'), findsOneWidget);
      expect(api.writes, isEmpty);
      await _tap(
        tester,
        find.byKey(const Key('profile.goals.start.today.agua')),
      );
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(api.writes.single.url.path, '/api/v1/me/metas/agua');
      final input = jsonDecode(api.writes.single.body) as Map;
      expect(input['valorAlvo'], 17500);
      expect(input['unidade'], 'mililitros');
      expect(input['periodicidade'], 2);
      final today = DateTime.now().toUtc().subtract(const Duration(hours: 3));
      expect(
        input['dataInicio'],
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}',
      );
      expect(input['observacoes'], 'Conservar histórico');
      expect(jsonEncode(api.goals['sono']), originalSleep);
      expect(find.byType(GoalsEditorPage), findsNothing);
    },
  );

  testWidgets('scheduled goal preserves its unit, period and dates on save', (
    tester,
  ) async {
    final api = _ProfileApi()
      ..goals = profileGoalsPayload(
        scheduled: [
          profileGoalPayload(
            id: 31,
            target: 19600,
            unit: 'mililitros',
            periodicity: 2,
            start: '2035-03-20',
            end: '2035-04-20',
            notes: 'Agendamento preservado',
          ),
        ],
      );
    final originalSleep = jsonEncode(api.goals['sono']);
    await _pumpEditor(tester, const GoalsEditorPage(), api: api);
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Agendada'));
    final value = find.descendant(
      of: find.byKey(const Key('goal.value.agua')),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(value);
    await tester.enterText(value, '21000');
    await _tap(tester, find.byKey(const Key('profile.editor.save')));
    expect(jsonDecode(api.writes.single.body), {
      'valorAlvo': 21000.0,
      'unidade': 'mililitros',
      'periodicidade': 2,
      'dataInicio': '2035-03-20',
      'dataFim': '2035-04-20',
      'observacoes': 'Agendamento preservado',
    });
    expect(jsonEncode(api.goals['sono']), originalSleep);
  });

  testWidgets(
    'switching cards preserves drafts and leaving asks before discarding',
    (tester) async {
      final api = _ProfileApi();
      await _pumpEditor(tester, const GoalsEditorPage(), api: api);
      final waterValue = find.descendant(
        of: find.byKey(const Key('goal.value.agua')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(waterValue);
      await tester.enterText(waterValue, '3');
      await _tap(tester, find.byKey(const Key('goals.expand.sono')));
      expect(find.byKey(const Key('goal.value.sono')), findsOneWidget);
      expect(find.text('Descartar alterações?'), findsNothing);
      await _tap(tester, find.byKey(const Key('goals.expand.agua')));
      expect(tester.widget<TextField>(waterValue).controller!.text, '3');
      await _tap(tester, find.text('Cancelar'));
      await _tap(tester, find.text('Continuar editando'));
      expect(tester.widget<TextField>(waterValue).controller!.text, '3');
      await _tap(tester, find.text('Cancelar'));
      await _tap(tester, find.text('Descartar'));
      expect(api.writes, isEmpty);
      expect(find.byType(GoalsEditorPage), findsNothing);
    },
  );

  testWidgets(
    'new goal starts with an editable preset and invalid value never writes',
    (tester) async {
      final api = _ProfileApi()
        ..goals = profileGoalsPayload(waterExists: false);
      await _pumpEditor(tester, const GoalsEditorPage(), api: api);
      final value = find.descendant(
        of: find.byKey(const Key('goal.value.agua')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(value).controller!.text, '2,0');
      expect(api.writes, isEmpty);
      await tester.ensureVisible(value);
      await tester.enterText(value, '0');
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(find.textContaining('Confira o valor'), findsOneWidget);
      expect(api.writes, isEmpty);
      await tester.ensureVisible(value);
      await tester.enterText(value, '2,5');
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(api.writes.single.url.path, '/api/v1/me/metas/agua');
      expect((jsonDecode(api.writes.single.body) as Map)['valorAlvo'], 2.5);
    },
  );
  for (final (name, editor) in const [
    ('health-editor', HealthEditorPage()),
    ('priorities-editor', PrioritiesEditorPage()),
    ('goals-editor', GoalsEditorPage()),
  ]) {
    for (final width in [320.0, 360.0, 390.0]) {
      for (final scale in [1.0, 1.2, 1.8]) {
        for (final brightness in Brightness.values) {
          testWidgets(
            '$name ${brightness.name} ${width.toInt()} text $scale scrolls without overflow',
            (tester) async {
              final semantics = tester.ensureSemantics();
              try {
                await _pumpEditor(
                  tester,
                  editor,
                  width: width,
                  scale: scale,
                  brightness: brightness,
                );
                expect(tester.takeException(), isNull);
                expect(tester, meetsGuideline(androidTapTargetGuideline));
                await tester.ensureVisible(
                  find.byKey(const Key('profile.editor.save')),
                );
                expect(tester.takeException(), isNull);
                expect(tester, meetsGuideline(androidTapTargetGuideline));
                if (width == 390 && scale == 1) {
                  await _captureFull(
                    tester,
                    '$name-${brightness.name}-full.png',
                  );
                }
                if (name == 'health-editor') {
                  await tester.ensureVisible(
                    _healthField('Objetivo principal'),
                  );
                  await tester.tap(_healthField('Objetivo principal'));
                  tester.view.viewInsets = const FakeViewPadding(bottom: 320);
                  await tester.pumpAndSettle();
                  await tester.ensureVisible(
                    find.byKey(const Key('profile.editor.save')),
                  );
                  expect(tester.takeException(), isNull);
                  tester.view.resetViewInsets();
                }
              } finally {
                semantics.dispose();
              }
            },
          );
        }
      }
    }
  }
}
