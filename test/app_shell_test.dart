import 'package:movemind/app/shell/register_radial_menu.dart';
import 'meal_real_test_helpers.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/home/providers/home_store.dart';
import 'package:movemind/features/profile/pages/goals_editor_page.dart';
import 'package:movemind/features/profile/pages/health_editor_page.dart';
import 'package:movemind/features/profile/pages/priorities_editor_page.dart';
import 'package:movemind/features/profile/pages/profile_page.dart';
import 'package:movemind/features/profile/pages/settings_page.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:movemind/features/records/pages/records_page.dart';
import 'package:movemind/features/records/widgets/quick_record_sheet.dart';
import 'package:movemind/shared/widgets/app_feedback.dart';

import 'profile_test_helpers.dart';
import 'test_helpers.dart';

/// Stateful fixtures model API responses; period classification remains in the
/// supplied DTOs, and no backend target or calendar rule is recreated here.
class _ShellApi {
  final homeRequests = <http.Request>[];
  final profileRequests = <http.Request>[];
  List<String> priorities = ['agua', 'sono'];
  int userId = 7;
  bool unauthorized = false;
  Completer<void>? holdWrite;
  Completer<void>? holdHomePriorities;
  bool _heldHomePriorities = false;

  Future<http.Response> home(http.Request request) async {
    homeRequests.add(request);
    if (unauthorized) return http.Response('', 401);
    final payload = switch (request.url.path) {
      '/api/v1/me' => profilePayload(request, userId: userId),
      '/api/v1/me/prioridades' => {'tipos': List<String>.of(priorities)},
      '/api/v1/me/registros/agua/resumo-diario' => homeWaterPayload(),
      '/api/v1/me/registros/sono/resumo' => homeSleepPayload(),
      _ => throw StateError('Unexpected Home request: ${request.url.path}'),
    };
    if (request.url.path == '/api/v1/me/prioridades' &&
        holdHomePriorities != null &&
        !_heldHomePriorities) {
      _heldHomePriorities = true;
      await holdHomePriorities!.future;
    }
    return jsonResponse(envelope(payload));
  }

  Future<http.Response> profile(http.Request request) async {
    profileRequests.add(request);
    if (unauthorized) return http.Response('', 401);
    if (request.method == 'PUT') {
      if (request.url.path != '/api/v1/me/prioridades') {
        throw StateError('Unexpected write: ${request.url.path}');
      }
      await holdWrite?.future;
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      priorities = (input['tipos'] as List).cast<String>();
      return jsonResponse(envelope({'tipos': priorities}));
    }
    return jsonResponse(
      envelope(
        request.url.path == '/api/v1/me/prioridades'
            ? {'tipos': priorities}
            : profilePayload(request, userId: userId),
      ),
    );
  }
}

Future<({AuthStore auth, HomeStore home, ProfileStore profile, _ShellApi api})>
_pumpShell(
  WidgetTester tester, {
  _ShellApi? api,
  bool authenticated = true,
}) async {
  api ??= _ShellApi();
  final auth = await buildProfileAuth();
  if (!authenticated) await auth.logout();
  final home = buildHomeStore(auth, handler: api.home);
  final profile = buildProfileStore(
    auth,
    handler: api.profile,
    onSaved: () => home.refresh(force: true),
  );
  final app = buildAppProvider();
  await app.initialize();
  addTearDown(app.dispose);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(
        size: Size(390, 844),
        disableAnimations: true,
        padding: EdgeInsets.only(top: 24, bottom: 24),
      ),
      child: AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: buildRealMealStore(auth),
        homeStore: home,
        profileStore: profile,
        child: const MyApp(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  return (auth: auth, home: home, profile: profile, api: api);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _profile(WidgetTester tester) =>
    _tap(tester, find.byKey(const Key('home.nav.Perfil')));

Future<void> _push(
  WidgetTester tester,
  String route, {
  Object? arguments,
}) async {
  final context = tester.element(find.byType(ProfilePage));
  unawaited(Navigator.of(context).pushNamed(route, arguments: arguments));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

ScrollController _scroll(WidgetTester tester, String key) =>
    tester.widget<SingleChildScrollView>(find.byKey(Key(key))).controller!;

Finder _navigationSemantics(String label) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      widget.properties.label == label &&
      widget.properties.button == true,
);

void main() {
  setUp(
    () => dotenv.loadFromString(
      envString: 'APP_NAME=MoveMind\nDEBUG_SCREENS=false',
    ),
  );

  testWidgets('raised Registrar opens radial menu from above the glass panel', (
    tester,
  ) async {
    await _pumpShell(tester);
    final target = tester.getRect(find.byKey(const Key('home.nav.Registrar')));
    final glass = tester.getRect(find.byKey(const Key('app.navigation.glass')));
    expect(target.top, lessThan(glass.top));
    await tester.tapAt(target.topCenter + const Offset(0, 8));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterRadialMenu), findsOneWidget);
  });

  testWidgets(
    'radial closes by center, outside and Android back; Others opens grouped sheet',
    (tester) async {
      await _pumpShell(tester);
      Future<void> open() async {
        await _tap(tester, find.byKey(const Key('home.nav.Registrar')));
        expect(find.byType(RegisterRadialMenu), findsOneWidget);
      }

      await open();
      await _tap(tester, find.byKey(const Key('register.radial.close')));
      expect(find.byType(RegisterRadialMenu), findsNothing);
      await open();
      await tester.tapAt(const Offset(12, 180));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterRadialMenu), findsNothing);
      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(RegisterRadialMenu), findsNothing);
      await open();
      await _tap(tester, find.byKey(const Key('register.radial.more')));
      expect(find.byType(RegisterRadialMenu), findsNothing);
      expect(find.byType(QuickRecordSheet), findsOneWidget);
      await _tap(tester, find.byKey(const Key('register.quick.activity')));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget);
    },
  );

  testWidgets(
    'last Profile action and feedback stay above the glass navigation',
    (tester) async {
      await _pumpShell(tester);
      await _profile(tester);
      final scroll = _scroll(tester, 'profile.scroll');
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final navigation = tester.getRect(
        find.byKey(const Key('app.navigation.bounds')),
      );
      final lastAction = tester.getRect(
        find.byKey(const Key('profile.adjust.settings')),
      );
      expect(lastAction.bottom, lessThan(navigation.top));
      final context = tester.element(find.byType(ProfilePage));
      AppFeedback.show(context, 'Alteração salva.');
      await tester.pumpAndSettle();
      final feedback = tester.getRect(find.byType(SnackBar));
      expect(feedback.bottom, lessThanOrEqualTo(navigation.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Profile is lazy and real tabs retain their semantic selection', (
    tester,
  ) async {
    final result = await _pumpShell(tester);
    final semantics = tester.ensureSemantics();
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(result.api.profileRequests, isEmpty);
    expect(
      tester
          .getSemantics(_navigationSemantics('Hoje'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );

    await _profile(tester);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
    expect(
      result.api.profileRequests.map((request) => request.url.path),
      unorderedEquals([
        '/api/v1/me',
        '/api/v1/me/perfil-saude',
        '/api/v1/me/prioridades',
        '/api/v1/me/metas',
      ]),
    );
    expect(result.profile.data?.user.displayName, 'Cris');
    expect(
      tester
          .getSemantics(_navigationSemantics('Perfil'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    expect(
      tester
          .getSemantics(_navigationSemantics('Hoje'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isFalse,
    );

    await _tap(tester, find.byKey(const Key('home.nav.Hoje')));
    await _profile(tester);
    expect(result.api.profileRequests, hasLength(4));
    expect(find.byType(AlertDialog), findsNothing);
    semantics.dispose();
  });

  testWidgets(
    'switching tabs preserves scrolling and tapping selected Today returns to top',
    (tester) async {
      await _pumpShell(tester);
      final home = _scroll(tester, 'home.scroll');
      home.jumpTo(280);
      await tester.pumpAndSettle();
      final homeOffset = home.offset;
      expect(homeOffset, greaterThan(0));
      await _profile(tester);
      final profile = _scroll(tester, 'profile.scroll');
      profile.jumpTo(200);
      await tester.pumpAndSettle();
      final profileOffset = profile.offset;
      await _tap(tester, find.byKey(const Key('home.nav.Hoje')));
      expect(_scroll(tester, 'home.scroll').offset, homeOffset);
      await _profile(tester);
      expect(_scroll(tester, 'profile.scroll').offset, profileOffset);
      await _tap(tester, find.byKey(const Key('home.nav.Hoje')));
      await _tap(tester, find.byKey(const Key('home.nav.Hoje')));
      expect(_scroll(tester, 'home.scroll').offset, 0);
    },
  );

  testWidgets(
    'pending destinations keep the selected real tab and only explain on tap',
    (tester) async {
      final result = await _pumpShell(tester);
      await _profile(tester);
      for (final destination in ['Insights']) {
        await _tap(tester, find.byKey(Key('home.nav.$destination')));
        expect(find.text('Ainda não implementado'), findsOneWidget);
        await _tap(tester, find.text('Entendi'));
        expect(find.byType(ProfilePage), findsOneWidget);
      }
      expect(result.api.profileRequests, hasLength(4));
      expect(
        result.api.profileRequests.every((request) => request.method == 'GET'),
        isTrue,
      );
    },
  );

  testWidgets(
    'saving priorities in a focused route refreshes both Profile and Home',
    (tester) async {
      final result = await _pumpShell(tester);
      final homeReadsBefore = result.api.homeRequests.length;
      await _profile(tester);
      await _push(tester, AppRoutes.prioritiesEditor);
      expect(find.byType(PrioritiesEditorPage), findsOneWidget);
      expect(find.byKey(const Key('home.nav.Hoje')), findsNothing);
      await _tap(tester, find.text('Hidratação'));
      await _tap(tester, find.byKey(const Key('profile.editor.save')));
      expect(find.byType(PrioritiesEditorPage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(result.profile.data?.priorities, {'sono'});
      expect(result.api.homeRequests.length, greaterThan(homeReadsBefore));
      expect(result.home.priorities?.habits.map((habit) => habit.apiType), [
        'sono',
      ]);
      expect(result.home.data?.water?.consumedMl, 1690);
      expect(result.home.data?.sleep, isNotNull);
      final writes = result.api.profileRequests
          .where((request) => request.method == 'PUT')
          .toList();
      expect(writes, hasLength(1));
      expect(writes.single.url.path, '/api/v1/me/prioridades');
      expect(jsonDecode(writes.single.body), {
        'tipos': ['sono'],
      });
      await _tap(tester, find.byKey(const Key('home.nav.Hoje')));
      expect(find.byType(HomePage), findsOneWidget);
      for (final domain in ['water', 'sleep', 'meal']) {
        expect(find.byKey(Key('home.$domain.card')), findsOneWidget);
      }
    },
  );

  testWidgets(
    'saving priorities supersedes a Home read that began before the mutation',
    (tester) async {
      final result = await _pumpShell(tester);
      await _profile(tester);
      result.api.holdHomePriorities = Completer<void>();
      final oldHomeRead = result.home.refresh();
      await tester.pump();
      await _push(tester, AppRoutes.prioritiesEditor);
      await _tap(tester, find.text('Hidratação'));
      final save = find.byKey(const Key('profile.editor.save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(result.api.priorities, ['sono']);
      expect(result.home.status, HomeStatus.ready);
      expect(result.home.priorities?.habits.map((habit) => habit.apiType), [
        'sono',
      ]);
      expect(result.home.data?.water?.consumedMl, 1690);
      expect(find.byType(PrioritiesEditorPage), findsNothing);
      result.api.holdHomePriorities!.complete();
      await oldHomeRead;
      await tester.pumpAndSettle();
      expect(result.profile.data?.priorities, {'sono'});
      // A leitura antiga trazia Água/Sono como prioridades. Sua resposta não
      // pode desfazer a preferência salva; os resumos continuam visíveis.
      expect(result.home.priorities?.habits.map((habit) => habit.apiType), [
        'sono',
      ]);
      expect(result.home.data?.water?.consumedMl, 1690);
      expect(result.home.data?.sleep, isNotNull);
      expect(find.byType(PrioritiesEditorPage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
    },
  );

  testWidgets(
    'focused routes have no navigation bar, go back to Profile, then back to Home',
    (tester) async {
      await _pumpShell(tester);
      await _profile(tester);
      for (final (route, type) in [
        (AppRoutes.healthEditor, HealthEditorPage),
        (AppRoutes.prioritiesEditor, PrioritiesEditorPage),
        (AppRoutes.goalsEditor, GoalsEditorPage),
        (AppRoutes.settings, SettingsPage),
      ]) {
        await _push(
          tester,
          route,
          arguments: route == AppRoutes.goalsEditor ? 'sono' : null,
        );
        expect(find.byType(type), findsOneWidget);
        expect(find.byKey(const Key('home.nav.Hoje')), findsNothing);
        if (route == AppRoutes.goalsEditor) {
          expect(find.byKey(const Key('goal.value.sono')), findsOneWidget);
        }
        await _back(tester);
        expect(find.byType(ProfilePage), findsOneWidget);
        expect(find.byKey(const Key('home.nav.Perfil')), findsOneWidget);
      }
      await _back(tester);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
    },
  );

  testWidgets('logout via Settings confirms and removes all protected routes', (
    tester,
  ) async {
    final result = await _pumpShell(tester);
    await _profile(tester);
    await _tap(tester, find.byKey(const Key('profile.settings')));
    await _tap(tester, find.byKey(const Key('settings.logout')));
    expect(find.byKey(const Key('settings.logout.dialog')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('settings.logout.confirm')));
    expect(result.auth.status, AuthStatus.unauthenticated);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(find.byType(SettingsPage), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    await _back(tester);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  for (final expire in [false, true]) {
    testWidgets(
      '${expire ? '401' : 'logout'} closes a dirty editor and its discard modal',
      (tester) async {
        final result = await _pumpShell(tester);
        await _profile(tester);
        await _push(tester, AppRoutes.prioritiesEditor);
        await _tap(tester, find.text('Sono'));
        await _tap(tester, find.text('Cancelar'));
        expect(find.text('Descartar alterações?'), findsOneWidget);
        if (expire) {
          result.api.unauthorized = true;
          await result.profile.refresh();
        } else {
          await result.auth.logout();
        }
        await tester.pumpAndSettle();
        expect(find.byType(PrioritiesEditorPage), findsNothing);
        expect(find.byType(AppShell), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(result.profile.data, isNull);
        if (expire) {
          expect(result.auth.status, AuthStatus.sessionExpired);
          expect(find.byType(SessionExpiredPage), findsOneWidget);
        } else {
          expect(find.byType(LoginPage), findsOneWidget);
        }
        await _back(tester);
        expect(find.byType(AppShell), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'late editor save after logout cannot pop the new authentication route',
    (tester) async {
      final api = _ShellApi()..holdWrite = Completer<void>();
      final result = await _pumpShell(tester, api: api);
      await _profile(tester);
      await _push(tester, AppRoutes.prioritiesEditor);
      await _tap(tester, find.text('Sono'));
      final save = find.byKey(const Key('profile.editor.save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      expect(result.profile.isSaving, isTrue);
      await result.auth.logout();
      await tester.pumpAndSettle();
      api.holdWrite!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(PrioritiesEditorPage), findsNothing);
      expect(find.byType(AppShell), findsNothing);
      expect(result.profile.data, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'replacing a session without an intervening frame clears focused drafts',
    (tester) async {
      final result = await _pumpShell(tester);
      await _profile(tester);
      await _push(tester, AppRoutes.prioritiesEditor);
      await _tap(tester, find.text('Sono'));
      final readsBefore = result.api.profileRequests.length;
      // Both auth changes occur before Flutter rebuilds. The authenticated
      // navigator must still be recreated for the new token.
      await result.auth.logout();
      result.api.userId = 8;
      expect(
        await result.auth.login(
          email: 'other@movemind.local',
          password: 'test-only',
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.byType(PrioritiesEditorPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(result.profile.data, isNull);
      expect(result.api.profileRequests.length, readsBefore);
      await _profile(tester);
      expect(result.profile.data?.user.id, 8);
      expect(result.profile.data?.priorities, {'agua', 'sono'});
      expect(
        result.api.profileRequests.where((request) => request.method == 'PUT'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'protected Profile and module routes cannot bypass an unauthenticated session',
    (tester) async {
      final result = await _pumpShell(tester, authenticated: false);
      for (final route in [
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.healthEditor,
        AppRoutes.prioritiesEditor,
        AppRoutes.goalsEditor,
        AppRoutes.waterRecords,
        AppRoutes.sleepRecords,
        AppRoutes.mealRecords,
      ]) {
        final context = tester.element(find.byType(LoginPage).last);
        unawaited(Navigator.of(context).pushNamed(route));
        await tester.pumpAndSettle();
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(AppShell), findsNothing);
        expect(find.byType(ProfilePage), findsNothing);
        expect(find.byType(SettingsPage), findsNothing);
        expect(find.byType(HealthEditorPage), findsNothing);
        expect(find.byType(PrioritiesEditorPage), findsNothing);
        expect(find.byType(GoalsEditorPage), findsNothing);
        expect(find.byType(RecordsModulePage), findsNothing);
        await _back(tester);
      }
      expect(result.api.profileRequests, isEmpty);
      expect(result.api.homeRequests, isEmpty);
    },
  );
}
