import 'package:movemind/app/shell/register_radial_menu.dart';
import 'meal_real_test_helpers.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/pages/login_page.dart';
import 'package:movemind/features/auth/pages/session_expired_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/home/providers/home_store.dart';
import 'package:movemind/features/insights/data/insights_service.dart';
import 'package:movemind/features/insights/pages/insights_page.dart';
import 'package:movemind/features/insights/widgets/insights_widgets.dart';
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
  final insightsRequests = <http.Request>[];
  bool failInsights = false;
  bool weeklyWater = false;
  Completer<void>? holdInsightsWeek;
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

  Future<http.Response> insights(http.Request request) async {
    insightsRequests.add(request);
    if (failInsights) return http.Response('Unavailable', 503);
    final period = request.url.queryParameters['periodo'] ?? '7d';
    if (request.url.path.endsWith('/resumo') && period == '7d') {
      await holdInsightsWeek?.future;
    }
    final date = DateTime.utc(2026, 11, 16);
    final days = switch (period) {
      'hoje' => 1,
      '30d' => 30,
      _ => 7,
    };
    final start = period == 'hoje' ? date : date.subtract(Duration(days: days));
    String iso(DateTime day) => day.toIso8601String().substring(0, 10);
    final window = {
      'periodo': period,
      'dataReferencia': iso(date),
      'inicio': iso(start),
      'fim': iso(start.add(Duration(days: days - 1))),
    };
    Map<String, dynamic> metric(String unit, num? average) => {
      'unidade': unit,
      'mediaDiaria': average,
      'diasComRegistros': average == null ? 0 : 1,
      'diasComValor': average == null ? 0 : 1,
      'parcial': false,
      'possuiEstimativas': false,
    };
    final nutrient = request.url.queryParameters['nutriente'];
    final protein = nutrient == 'PROTEINAS_G';
    final historyDay = request.url.queryParameters['inicio'] ?? iso(start);
    final nextDay = iso(
      DateTime.parse(historyDay).add(const Duration(days: 1)),
    );
    Map<String, dynamic> sleepSession(String day, String next) => {
      'id': 24,
      'inicioSono': '${day}T23:40:00',
      'fimSono': '${next}T07:10:00',
      'duracaoMinutos': 450,
      'qualidadeSono': 4,
      'origemRegistro': 1,
      'observacoes': 'Acordei sem despertador.',
    };
    final payload = switch (request.url.path) {
      '/api/v1/me/insights/resumo' => {
        'periodo': window,
        'agua': metric('mL', 1800),
        'sono': metric('min', 440),
        'alimentacao': metric('kcal', 2010),
      },
      '/api/v1/me/insights/recomendacoes' => {
        'periodo': window,
        'agua': {
          'metrica': metric('mL', 1800),
          'titulo': 'Acrescente 200 mL em uma pausa',
          'texto': 'Experimente na pausa da tarde, nos dias abaixo da meta.',
          'destaque': '3 de 5 dias na meta',
        },
        'sono': {
          'metrica': metric('min', null),
          'titulo': 'Registre mais alguns períodos de sono',
          'texto': 'Com mais registros, você pode comparar seus horários.',
        },
        'alimentacao': {
          'metrica': metric('kcal', 2010),
          'titulo': 'Confira seus registros de alimentação',
          'texto': 'Abra o gráfico para ver os nutrientes registrados.',
        },
      },
      '/api/v1/me/insights/alimentacao' => {
        'periodo': window,
        'codigoNutriente': nutrient,
        'resumo': metric(protein ? 'g' : 'kcal', protein ? 118 : 2010),
        'dias': [
          for (var i = 0; i < days; i++)
            {
              'data': iso(start.add(Duration(days: i))),
              'valor': i != 0
                  ? null
                  : protein
                  ? 118
                  : 2010,
              'metaDiaria': protein ? 110 : null,
              'quantidadeRefeicoes': i == 0 ? 1 : 0,
              'parcial': false,
              'possuiEstimativas': false,
            },
        ],
        'principaisFontes': [
          {'nome': 'Frango grelhado', 'valor': protein ? 118 : 2010},
        ],
      },
      '/api/v1/me/insights/agua' => {
        'periodo': window,
        'resumo': metric('mL', 1700),
        'dias': [
          for (var i = 0; i < days; i++)
            {
              'data': iso(start.add(Duration(days: i))),
              'volumeMl': i == 0 ? 1700 : null,
              'quantidadeRegistros': i == 0 ? 2 : 0,
              'metaDiaria': weeklyWater
                  ? null
                  : {'alvo': 2000, 'padraoAplicado': true},
            },
        ],
        'diasComMetaDiariaAlcancada': 0,
        'periodosComMetaSemanal': [
          if (weeklyWater)
            {
              'inicio': '2026-11-08',
              'fim': '2026-11-14',
              'periodicidade': 'semanal',
              'alvo': 14000,
              'realizado': 1700,
              'percentual': 12,
              'metaConfigurada': true,
              'metaPadraoAplicada': false,
            },
        ],
      },
      '/api/v1/me/insights/sono' => {
        'periodo': window,
        'resumo': metric('min', 495),
        'dias': [
          for (var i = 0; i < days; i++)
            {
              'data': iso(start.add(Duration(days: i))),
              'duracaoMinutos': i == 0 ? 495 : null,
              'sessoes': [
                if (i == 0) ...[
                  {
                    'id': 23,
                    'inicioSono': '${iso(start)}T00:05:00',
                    'fimSono': '${iso(start)}T00:50:00',
                    'duracaoMinutos': 45,
                    'qualidadeSono': null,
                  },
                  sleepSession(
                    iso(start),
                    iso(start.add(const Duration(days: 1))),
                  ),
                ],
              ],
            },
        ],
        'contagemPorQualidade': [0, 0, 0, 1, 0],
        'sessoesSemAvaliacao': 1,
      },
      '/api/v1/me/registros/agua' => {
        'pagina': 1,
        'tamanhoPagina': 20,
        'totalItens': 2,
        'totalPaginas': 1,
        'itens': [
          {
            'id': 2,
            'origemRegistro': 1,
            'volumeMl': 1000,
            'dataHoraRegistro': '${historyDay}T20:00:00',
          },
          {
            'id': 1,
            'origemRegistro': 1,
            'volumeMl': 700,
            'dataHoraRegistro': '${historyDay}T08:00:00',
            'observacoes': 'Depois da caminhada',
          },
        ],
      },
      '/api/v1/me/registros/sono' => {
        'pagina': 1,
        'tamanhoPagina': 20,
        'totalItens': 2,
        'totalPaginas': 1,
        'itens': [
          sleepSession(historyDay, nextDay),
          {
            'id': 23,
            'inicioSono': '${historyDay}T14:00:00',
            'fimSono': '${historyDay}T14:45:00',
            'duracaoMinutos': 45,
            'qualidadeSono': null,
            'origemRegistro': 1,
          },
        ],
      },
      '/api/v1/me/registros/refeicoes' => {
        'pagina': 1,
        'tamanhoPagina': 50,
        'totalItens': 1,
        'totalPaginas': 1,
        'itens': [
          {
            'id': 17,
            'descricao': 'Almoço de teste',
            'dataHoraRegistro':
                "${request.url.queryParameters['inicio']}T12:20:00",
            'itens': [
              {
                'id': 35,
                'descricao': 'Frango grelhado',
                'nutrientes': [
                  {'codigo': 'PROTEINAS_G', 'unidade': 'g', 'quantidade': 118},
                ],
              },
            ],
            'totais': [
              {'codigo': 'PROTEINAS_G', 'unidade': 'g', 'quantidade': 118},
            ],
          },
        ],
      },
      _ => throw StateError('Unexpected Insights request: ${request.url.path}'),
    };
    return jsonResponse(envelope(payload));
  }
}

Future<({AuthStore auth, HomeStore home, ProfileStore profile, _ShellApi api})>
_pumpShell(
  WidgetTester tester, {
  _ShellApi? api,
  bool authenticated = true,
  Size size = const Size(390, 844),
  ThemeMode? themeMode,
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
  if (themeMode != null) await app.setThemeMode(themeMode);
  addTearDown(app.dispose);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        disableAnimations: true,
        padding: const EdgeInsets.only(top: 24, bottom: 24),
      ),
      child: AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: buildRealMealStore(auth),
        insightsService: InsightsService(
          ApiClient(
            baseUrl: 'https://example.test',
            timeout: const Duration(seconds: 5),
            tokenProvider: () => auth.token,
            onUnauthorized: auth.handleUnauthorized,
            httpClient: MockClient(api.insights),
          ),
          token: () => auth.token,
        ),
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
    'Home opens Insights and food reads the selected nutrient and civil day',
    (tester) async {
      final result = await _pumpShell(tester);
      expect(result.api.insightsRequests, isEmpty);
      await _tap(tester, find.text('Ver evolução'));
      expect(find.byType(InsightsPage), findsOneWidget);
      expect(find.text('1,8 L por dia'), findsOneWidget);
      expect(find.text('7h 20min por dia'), findsOneWidget);
      expect(
        result.api.insightsRequests.single.url.queryParameters['periodo'],
        '7d',
      );
      await _tap(tester, find.text('Alimentação'));
      await _tap(tester, find.text('Proteínas'));
      final proteinMetric = find.byWidgetPredicate(
        (widget) => widget is InsightsHeroMetric && widget.value == '118 g',
      );
      expect(proteinMetric, findsOneWidget);
      expect(find.text('Proteínas por dia'), findsOneWidget);
      expect(find.text('Período · 9 a 15 de novembro'), findsOneWidget);
      expect(
        result.api.insightsRequests.last.url.queryParameters['nutriente'],
        'PROTEINAS_G',
      );
      await _tap(
        tester,
        find.byKey(
          const ValueKey('insights.food.bar.2026-11-10T00:00:00.000Z'),
        ),
      );
      expect(find.text('10/11 · —'), findsOneWidget);
      await _tap(
        tester,
        find.byKey(
          const ValueKey('insights.food.bar.2026-11-09T00:00:00.000Z'),
        ),
      );
      await _tap(tester, find.text('09/11 · 118 g'));
      expect(find.text('Almoço de teste'), findsOneWidget);
      expect(find.text('Frango grelhado'), findsOneWidget);
      expect(
        result.api.insightsRequests.last.url.queryParameters['inicio'],
        '2026-11-09',
      );
      expect(
        result.api.insightsRequests.last.url.queryParameters['fim'],
        '2026-11-09',
      );
      await _back(tester);
      expect(proteinMetric, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('weekly suggestions stay separate and the report is disabled', (
    tester,
  ) async {
    final app = await _pumpShell(tester, size: const Size(320, 844));
    await _tap(tester, find.byKey(const Key('home.nav.Insights')));
    await _tap(tester, find.text('30 dias'));
    await _tap(tester, find.text('Recomendações'));
    expect(find.text('Sua semana em resumo'), findsOneWidget);
    expect(find.text('Sem registros'), findsWidgets);
    expect(find.text('1,8 L por dia'), findsOneWidget);
    expect(find.text('3 de 5 dias na meta'), findsOneWidget);
    expect(find.text('Acrescente 200 mL em uma pausa'), findsOneWidget);
    final report = find.widgetWithText(
      OutlinedButton,
      'Gerar relatório personalizado',
    );
    expect(tester.widget<OutlinedButton>(report).onPressed, isNull);
    expect(find.text('Em breve'), findsOneWidget);
    expect(
      app.api.insightsRequests.last.url.path,
      '/api/v1/me/insights/recomendacoes',
    );
    expect(app.api.insightsRequests.last.url.query, isEmpty);
    final protein = find.text('Ver evolução da proteína');
    await tester.ensureVisible(protein);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -190));
    await tester.pumpAndSettle();
    await _tap(tester, protein);
    expect(
      app.api.insightsRequests.last.url.queryParameters['nutriente'],
      'PROTEINAS_G',
    );
    await _back(tester);
    await _tap(tester, find.text('Evolução'));
    expect(app.api.insightsRequests.last.url.queryParameters['periodo'], '30d');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Insights can retry a failed read and switch period', (
    tester,
  ) async {
    final api = _ShellApi()..failInsights = true;
    await _pumpShell(tester, api: api);
    await _tap(tester, find.byKey(const Key('home.nav.Insights')));
    expect(find.text('Tentar novamente'), findsOneWidget);
    api.failInsights = false;
    await _tap(tester, find.text('Tentar novamente'));
    expect(find.text('9 a 15 de novembro'), findsOneWidget);
    await _tap(tester, find.text('Hoje'));
    expect(find.text('16 de novembro'), findsOneWidget);
    expect(api.insightsRequests.last.url.queryParameters['periodo'], 'hoje');
  });

  testWidgets('Insights keeps the new period when an older request finishes', (
    tester,
  ) async {
    final pending = Completer<void>();
    final api = _ShellApi()..holdInsightsWeek = pending;
    await _pumpShell(tester, api: api);
    await tester.tap(find.byKey(const Key('home.nav.Insights')));
    await tester.pump();
    await _tap(tester, find.text('30 dias'));
    expect(find.text('17/10 a 15/11'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('17/10 a 15/11'), findsOneWidget);
    expect(find.text('9 a 15 de novembro'), findsNothing);
  });

  testWidgets('Dark food detail fits 320 dp with larger text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.7;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpShell(
      tester,
      size: const Size(320, 720),
      themeMode: ThemeMode.dark,
    );
    await _tap(tester, find.byKey(const Key('home.nav.Insights')));
    await _tap(tester, find.text('Alimentação'));
    await _tap(tester, find.text('Proteínas'));
    await _tap(tester, find.text('09/11 · 118 g'));
    expect(find.text('Frango grelhado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Water Insights keeps weekly target separate and loads the selected day',
    (tester) async {
      final api = _ShellApi()..weeklyWater = true;
      await _pumpShell(tester, api: api, themeMode: ThemeMode.dark);
      await _tap(tester, find.byKey(const Key('home.nav.Insights')));
      await _tap(tester, find.text('Água'));
      expect(find.textContaining('Meta semanal'), findsOneWidget);
      expect(find.textContaining('Meta diária'), findsNothing);
      await _tap(
        tester,
        find.byKey(
          const ValueKey('insights.water.bar.2026-11-10T00:00:00.000Z'),
        ),
      );
      expect(find.text('10/11 · Sem registro'), findsOneWidget);
      await _tap(
        tester,
        find.byKey(
          const ValueKey('insights.water.bar.2026-11-09T00:00:00.000Z'),
        ),
      );
      await _tap(tester, find.text('09/11 · 1,7 L'));
      expect(find.text('Ao longo do dia'), findsOneWidget);
      expect(find.text('Depois da caminhada'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('08:00')).dy,
        lessThan(tester.getTopLeft(find.text('20:00')).dy),
      );
      expect(
        api.insightsRequests.last.url.queryParameters['inicio'],
        '2026-11-09',
      );
      expect(
        api.insightsRequests.last.url.queryParameters['fim'],
        '2026-11-09',
      );
      await _back(tester);
      expect(find.text('09/11 · 1,7 L'), findsOneWidget);
    },
  );

  testWidgets(
    'Sleep Insights keeps both sessions on the start date at 320 dp',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.7;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final result = await _pumpShell(
        tester,
        size: const Size(320, 720),
        themeMode: ThemeMode.dark,
      );
      await _tap(tester, find.byKey(const Key('home.nav.Insights')));
      await _tap(tester, find.text('Sono'));
      expect(find.text('Horários de sono'), findsOneWidget);
      expect(
        find.text('Deslize na horizontal para ver outros horários'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Ver todo o eixo'));
      expect(find.text('Voltar ao foco na noite'), findsOneWidget);
      expect(find.text('00h'), findsNWidgets(2));
      expect(find.text('Mesmo dia'), findsOneWidget);
      expect(find.text('Dia seguinte'), findsOneWidget);
      expect(find.text('7h 30min · Bem'), findsOneWidget);
      expect(find.text('Datas pelo início do sono'), findsOneWidget);
      final nap = tester.getRect(
        find.byKey(const ValueKey('insights.sleep.session.23')),
      );
      final night = tester.getRect(
        find.byKey(const ValueKey('insights.sleep.session.24')),
      );
      expect(nap.right, lessThan(night.left));
      expect(night.width, greaterThan(nap.width * 9));
      await _tap(tester, find.text('09/11 · 8h 15min'));
      expect(find.text('45min'), findsOneWidget);
      expect(find.text('23:40'), findsOneWidget);
      expect(find.text('07:10'), findsOneWidget);
      expect(find.text('10 de novembro'), findsOneWidget);
      expect(find.text('Bem'), findsOneWidget);
      expect(find.text('Acordei sem despertador.'), findsOneWidget);
      expect(
        result.api.insightsRequests.last.url.queryParameters['fim'],
        '2026-11-09',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Water Today opens the daily graph with the default goal labelled',
    (tester) async {
      final result = await _pumpShell(tester);
      await _tap(tester, find.byKey(const Key('home.nav.Insights')));
      await _tap(tester, find.text('Água'));
      await _tap(tester, find.text('Hoje'));
      expect(find.text('Ao longo do dia'), findsOneWidget);
      expect(find.text('Referência diária · 2 L'), findsOneWidget);
      expect(find.text('Volume por dia'), findsNothing);
      expect(
        result.api.insightsRequests.last.url.queryParameters['inicio'],
        '2026-11-16',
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
