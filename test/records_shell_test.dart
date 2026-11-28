import 'meal_real_test_helpers.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/shell/app_navigation.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/providers/home_store.dart';
import 'package:movemind/features/meals/pages/meal_register_page.dart';
import 'package:movemind/features/meals/pages/meal_detail_page.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/profile/pages/profile_page.dart';
import 'package:movemind/features/records/models/record_models.dart';
import 'package:movemind/features/records/pages/records_page.dart';
import 'package:movemind/features/records/providers/records_store.dart';
import 'package:movemind/features/records/widgets/quick_record_sheet.dart';
import 'package:movemind/features/sleep/pages/sleep_editor_page.dart';
import 'package:movemind/features/water/pages/water_editor_page.dart';

import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';
import 'records_widget_helpers.dart';
import 'test_helpers.dart';
import 'meals_test_helpers.dart';

Future<
  ({
    AuthStore auth,
    HomeStore home,
    RecordsStore records,
    RecordTestApi api,
    List<http.Request> homeReads,
    MealTestRig? meals,
    MealStore realMeals,
  })
>
_pumpShell(
  WidgetTester tester, {
  RecordTestApi? api,
  Brightness brightness = Brightness.dark,
  Future<http.Response> Function(http.Request)? handler,
  Duration timeout = const Duration(seconds: 1),
  bool mealPreview = false,
}) async {
  if (mealPreview) {
    dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nMEALS_PREVIEW_ENABLED=true',
    );
  }
  api ??= RecordTestApi();
  final currentApi = api;
  final auth = await buildProfileAuth();
  final meals = mealPreview ? await MealTestRig.create(auth: auth) : null;
  final homeReads = <http.Request>[];
  final home = buildHomeStore(
    auth,
    handler: (request) async {
      homeReads.add(request);
      final consumed =
          currentApi.writes.isNotEmpty &&
              currentApi.writes.last.method == 'POST'
          ? 2040
          : 1690;
      return jsonResponse(
        envelope(switch (request.url.path) {
          '/api/v1/me' => {
            ...authPayload()['usuario'] as Map<String, dynamic>,
            'id': auth.sessionInfo!.userId,
          },
          '/api/v1/me/prioridades' => {
            'tipos': ['agua', 'sono'],
          },
          '/api/v1/me/registros/agua/resumo-diario' => homeWaterPayload(
            consumed: consumed,
            period: homeGoalPayload(
              achieved: consumed,
              percentage: consumed == 2040 ? 88.7 : 73.48,
            ),
          ),
          _ => homeSleepPayload(),
        }),
      );
    },
  );
  final profile = buildProfileStore(auth);
  final realMeals = buildRealMealStore(auth);
  final records = buildRecordsStore(
    auth,
    handler: handler ?? api.handle,
    meals: realMeals.service,
    timeout: timeout,
    refreshHome: () async {
      await home.refresh(force: true);
      return home.status == HomeStatus.ready;
    },
  );
  final app = buildAppProvider();
  await app.initialize();
  await app.setThemeMode(
    brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  );
  addTearDown(app.dispose);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('records.capture'),
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
          padding: EdgeInsets.only(top: 24, bottom: 24),
        ),
        child: AppProviders(
          appProvider: app,
          authStore: auth,
          realMealStore: realMeals,
          homeStore: home,
          profileStore: profile,
          recordsStore: records,
          mealFlowStore: meals?.store,
          child: const MyApp(),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  return (
    auth: auth,
    home: home,
    records: records,
    api: api,
    homeReads: homeReads,
    meals: meals,
    realMeals: realMeals,
  );
}

Future<void> _registerWater(WidgetTester tester) async {
  await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
  await tapRecord(tester, find.byKey(const Key('register.radial.water')));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);
  setUp(
    () => dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=false',
    ),
  );
  for (final origin in ['Hoje', 'Registros', 'Perfil']) {
    testWidgets(
      'real meal entry returns to $origin and preserves water and sleep',
      (tester) async {
        final state = await _pumpShell(tester, mealPreview: true);
        if (origin != 'Hoje') {
          await tapRecord(tester, find.byKey(Key('home.nav.$origin')));
        }
        await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
        await tapRecord(tester, find.byKey(const Key('register.radial.meal')));
        expect(find.byType(QuickRecordSheet), findsNothing);
        expect(find.byType(MealRegisterPage), findsOneWidget);
        expect(find.byType(AppNavigation), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final navigation = tester.widget<AppNavigation>(
          find.byType(AppNavigation),
        );
        expect(navigation.profileSelected, origin == 'Perfil');
        expect(navigation.recordsSelected, origin == 'Registros');
        expect(state.api.writes, isEmpty);
        expect(
          state.homeReads.where((read) => read.url.path.contains('refeicoes')),
          isEmpty,
        );
        await state.auth.logout();
        await tester.pumpAndSettle();
        expect(find.byType(LoginPage), findsOneWidget);
        expect(state.meals!.store.hasDraft, isFalse);
      },
    );
  }
  testWidgets('real meal entry is available when preview flag is off', (
    tester,
  ) async {
    await _pumpShell(tester);
    await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
    await tapRecord(tester, find.byKey(const Key('register.radial.meal')));
    expect(find.byType(MealRegisterPage), findsOneWidget);
    expect(
      find.text('Prévia · análise simulada, sem registrar refeições'),
      findsNothing,
    );
  });
  testWidgets(
    'records is lazy and preserves filter, scroll and originating tab through registration',
    (tester) async {
      final api = RecordTestApi()
        ..water = [for (var i = 1; i <= 20; i++) waterRecordPayload(id: i)];
      final state = await _pumpShell(tester, api: api);
      expect(api.reads, isEmpty);
      await tapRecord(tester, find.byKey(const Key('home.nav.Registros')));
      expect(api.reads, isEmpty); // The hub does not fetch any domain history.
      for (final domain in ['water', 'sleep', 'meal']) {
        expect(find.byKey(Key('records.module.$domain')), findsOneWidget);
      }
      await tapRecord(tester, find.byKey(const Key('records.module.water')));
      expect(find.byType(AppNavigation), findsNothing);
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      await tester.drag(
        find.byKey(const Key('records.scroll.water')),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      final offset = tester
          .widget<CustomScrollView>(
            find.byKey(const Key('records.scroll.water')),
          )
          .controller!
          .offset;
      final reads = api.reads.length;
      await tapRecord(tester, find.byKey(const Key('module.register')));
      expect(find.byType(WaterEditorPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RecordsModulePage), findsOneWidget);
      expect(find.byType(AppNavigation), findsNothing);
      expect(
        tester
            .widget<CustomScrollView>(
              find.byKey(const Key('records.scroll.water')),
            )
            .controller!
            .offset,
        offset,
      );
      expect(
        state.records.feed(RecordHabit.water).range.start,
        DateTime.utc(2026, 9, 26),
      );
      expect(api.reads.length, reads + 1); // Independent editor summary.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppNavigation>(find.byType(AppNavigation))
            .recordsSelected,
        isTrue,
      );
      await tapRecord(tester, find.byKey(const Key('home.nav.Perfil')));
      await tapRecord(tester, find.byKey(const Key('home.nav.Registros')));
      await tapRecord(tester, find.byKey(const Key('records.module.water')));
      expect(
        tester
            .widget<CustomScrollView>(
              find.byKey(const Key('records.scroll.water')),
            )
            .controller!
            .offset,
        offset,
      );
      expect(api.reads.length, reads + 1);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppNavigation>(find.byType(AppNavigation))
            .recordsSelected,
        isFalse,
      );
    },
  );
  testWidgets(
    'Home day review leaves remembered module filter intact and returns to Home',
    (tester) async {
      final state = await _pumpShell(tester);
      await tapRecord(tester, find.byKey(const Key('home.nav.Registros')));
      await tapRecord(tester, find.byKey(const Key('records.module.water')));
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      final range = state.records.feed(RecordHabit.water).range;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapRecord(tester, find.byKey(const Key('home.nav.Hoje')));
      await tapRecord(tester, find.byKey(const Key('home.water.review')));
      expect(
        tester
            .widget<RecordsModulePage>(find.byType(RecordsModulePage))
            .review?.date,
        DateTime.utc(2026, 10, 2),
      );
      expect(
        identical(state.records.feed(RecordHabit.water).range, range),
        isTrue,
      );
      await tapRecord(tester, find.byKey(const Key('module.register')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RecordsModulePage), findsOneWidget);
      expect(find.byType(AppNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppNavigation>(find.byType(AppNavigation))
            .recordsSelected,
        isFalse,
      );
      expect(
        identical(state.records.feed(RecordHabit.water).range, range),
        isTrue,
      );
    },
  );

  testWidgets(
    'food module uses production providers, opens detail and preserves its own filter',
    (tester) async {
      final state = await _pumpShell(tester);
      final service = state.realMeals.service as FakeNutritionService;
      service.saved = MealNutrition({
        ...mealTestPayload(),
        'dataHoraRegistro': '2026-10-02T12:15:00',
      });
      await tapRecord(tester, find.byKey(const Key('home.nav.Registros')));
      await tapRecord(tester, find.byKey(const Key('records.module.meal')));
      expect(find.byKey(const Key('module.meal.card')), findsOneWidget);
      expect(state.records.feed(RecordHabit.meal).totalItems, 1);
      expect(find.text('Resumo parcial'), findsWidgets);
      await tapRecord(tester, find.byKey(const Key('records.filter.week')));
      expect(find.byKey(const Key('module.meal.card')), findsNothing);
      await tapRecord(tester, find.text('Ver refeição'));
      expect(find.byType(MealDetailPage), findsOneWidget);
      expect(find.byType(AppNavigation), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(state.records.feed(RecordHabit.meal).rollingDays, 7);
      expect(state.records.feed(RecordHabit.water).rollingDays, 1);
      await state.auth.logout();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(RecordsModulePage), findsNothing);
      expect(state.records.feed(RecordHabit.meal).items, isEmpty);
    },
  );

  testWidgets(
    'registration from Profile returns to Profile without changing tab selection',
    (tester) async {
      await _pumpShell(tester);
      await tapRecord(tester, find.byKey(const Key('home.nav.Perfil')));
      await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
      expect(
        tester
            .widget<AppNavigation>(find.byType(AppNavigation))
            .profileSelected,
        isTrue,
      );
      await tapRecord(tester, find.byKey(const Key('register.radial.sleep')));
      expect(find.byType(SleepEditorPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(
        tester
            .widget<AppNavigation>(find.byType(AppNavigation))
            .profileSelected,
        isTrue,
      );
    },
  );
  testWidgets(
    'confirmed registration refreshes Home and Undo deletes only the returned id',
    (tester) async {
      final state = await _pumpShell(tester);
      final reads = state.homeReads.length;
      await _registerWater(tester);
      await tapRecord(tester, find.byKey(const Key('water.preset.350')));
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(state.api.writes.single.method, 'POST');
      expect(state.homeReads.length, greaterThan(reads));
      expect(state.home.data!.water!.consumedMl, 2040);
      await tapRecord(tester, find.text('Desfazer'));
      expect(state.api.writes.last.method, 'DELETE');
      expect(state.api.writes.last.url.path, endsWith('/agua/10'));
      expect(state.home.data!.water!.consumedMl, 1690);
    },
  );
  testWidgets(
    'logout closes quick registration and protected record routes cannot survive',
    (tester) async {
      final state = await _pumpShell(tester);
      await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
      await state.auth.logout();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(QuickRecordSheet), findsNothing);
      expect(find.byType(AppNavigation), findsNothing);
      expect(state.records.feed(RecordHabit.water).items, isEmpty);
    },
  );
  testWidgets(
    '401 in focused Water closes the page and shows expired session',
    (tester) async {
      final api = RecordTestApi();
      var unauthorized = false;
      await _pumpShell(
        tester,
        api: api,
        handler: (request) async =>
            unauthorized ? http.Response('', 401) : api.handle(request),
      );
      unauthorized = true;
      await _registerWater(tester);
      expect(find.byType(SessionExpiredPage), findsOneWidget);
      expect(find.byType(WaterEditorPage), findsNothing);
      expect(find.byType(QuickRecordSheet), findsNothing);
    },
  );
  testWidgets(
    'late POST after logout cannot publish a toast or refresh another session',
    (tester) async {
      final api = RecordTestApi();
      final gate = Completer<void>();
      final state = await _pumpShell(
        tester,
        api: api,
        handler: (request) async {
          final response = await api.handle(request);
          if (request.method == 'POST') await gate.future;
          return response;
        },
      );
      await _registerWater(tester);
      await tapRecord(tester, find.byKey(const Key('water.preset.350')));
      await tester.ensureVisible(find.byKey(const Key('water.editor.save')));
      await tester.tap(find.byKey(const Key('water.editor.save')));
      await tester.pump();
      final reads = state.homeReads.length;
      await state.auth.logout();
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Registro salvo.'), findsNothing);
      expect(state.homeReads.length, reads);
    },
  );
  testWidgets(
    'lost POST response offers history while preserving the draft; no automatic resend',
    (tester) async {
      final api = RecordTestApi();
      final gate = Completer<void>();
      final state = await _pumpShell(
        tester,
        api: api,
        timeout: const Duration(milliseconds: 50),
        handler: (request) async {
          final response = await api.handle(request);
          if (request.method == 'POST') await gate.future;
          return response;
        },
      );
      await _registerWater(tester);
      await tapRecord(tester, find.byKey(const Key('water.preset.350')));
      await tapRecord(tester, find.byKey(const Key('water.editor.save')));
      expect(api.writes.length, 1);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('water.editor.save')))
            .onPressed,
        isNull,
      );
      final homeReads = state.homeReads.length;
      await tapRecord(tester, find.text('Consultar registros'));
      expect(find.byType(RecordsReviewPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('water.volume')))
            .controller!
            .text,
        '350',
      );
      await tapRecord(tester, find.text('Já conferi; permitir novo envio'));
      await tapRecord(tester, find.text('Voltar'));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('water.editor.save')))
            .onPressed,
        isNull,
      );
      await tapRecord(tester, find.text('Já conferi; permitir novo envio'));
      await tapRecord(tester, find.text('Permitir novo envio'));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('water.editor.save')))
            .onPressed,
        isNotNull,
      );
      expect(api.writes.length, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(state.homeReads.length, homeReads);
      expect(find.byType(WaterEditorPage), findsOneWidget);
    },
  );
  for (final brightness in Brightness.values) {
    testWidgets('real shell full previews $brightness', (tester) async {
      await _pumpShell(tester, brightness: brightness);
      await tapRecord(tester, find.byKey(const Key('home.nav.Registrar')));
      await captureRecordFull(
        tester,
        'quick-register-${brightness.name}-full.png',
        expandScroll: false,
      );
      await tapRecord(tester, find.byKey(const Key('register.radial.close')));
      await tapRecord(tester, find.byKey(const Key('home.nav.Registros')));
      await captureRecordFull(
        tester,
        'records-shell-${brightness.name}-full.png',
      );
      expect(tester.takeException(), isNull);
    });
  }
}
