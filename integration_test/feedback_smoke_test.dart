import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/shell/app_shell.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/storage/session_storage.dart';
import 'package:movemind/features/auth/pages/auth_flow_page.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/home/pages/home_page.dart';
import 'package:movemind/features/records/models/record_editor_outcome.dart';
import 'package:movemind/features/records/widgets/record_feedback.dart';
import 'package:movemind/features/startup/pages/session_loading_page.dart';
import 'package:movemind/features/startup/pages/session_recovery_page.dart';
import 'package:movemind/features/water/models/water_record.dart';
import 'package:movemind/shared/widgets/app_feedback.dart';
import '../test/meal_real_test_helpers.dart';
import '../test/records_test_helpers.dart';
import '../test/records_widget_helpers.dart' show RecordTestApi;
import '../test/test_helpers.dart';

// All accounts, HTTP responses and storage are fixtures. No real API/SDK login.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('Android errors, recovery and temporary feedback', (
    tester,
  ) async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=http://feedback.example.test',
    );
    var available = false, connectionFailure = false;
    final storage = MemorySessionStorage()
      ..value = StoredSession(
        token: 'synthetic-session',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
    final auth = buildAuthStore(
      storage: storage,
      handler: (request) async {
        if (connectionFailure) throw const SocketException('refused');
        if (!available) {
          return http.Response('<html>proxy unavailable</html>', 404);
        }
        return jsonResponse(
          envelope(request.method == 'GET' ? sessionPayload() : authPayload()),
        );
      },
    );
    addTearDown(auth.dispose);
    final app = buildAppProvider();
    addTearDown(app.dispose);
    final home = buildHomeStore(auth);
    final meals = buildRealMealStore(auth);
    final api = RecordTestApi();
    final records = buildRecordsStore(auth, handler: api.handle);
    final mode = ValueNotifier(ThemeMode.dark), scale = ValueNotifier(1.0);
    addTearDown(mode.dispose);
    addTearDown(scale.dispose);
    final boundaryKey = GlobalKey();
    var nav = GlobalKey<NavigatorState>();
    var messenger = GlobalKey<ScaffoldMessengerState>();
    String? currentToken;
    await auth.initialize();

    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        homeStore: home,
        realMealStore: meals,
        recordsStore: records,
        child: Consumer<AuthStore>(
          builder: (context, state, _) {
            if (currentToken != state.token) {
              currentToken = state.token;
              nav = GlobalKey<NavigatorState>();
              messenger = GlobalKey<ScaffoldMessengerState>();
            }
            return ValueListenableBuilder(
              valueListenable: mode,
              builder: (_, theme, _) => MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: theme,
                navigatorKey: nav,
                scaffoldMessengerKey: messenger,
                builder: (context, child) => ValueListenableBuilder(
                  valueListenable: scale,
                  builder: (context, value, _) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(value),
                      disableAnimations: true,
                    ),
                    child: RepaintBoundary(key: boundaryKey, child: child!),
                  ),
                ),
                home: state.status == AuthStatus.initializationFailed
                    ? const SessionRecoveryPage()
                    : state.status == AuthStatus.initializing
                    ? const SessionLoadingPage()
                    : state.isAuthenticated
                    ? const AppShell()
                    : const AuthFlowPage(),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final picture = await boundary.toImage(pixelRatio: 2);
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

    expect(auth.status, AuthStatus.initializationFailed);
    expect(storage.value, isNotNull);
    await capture('startup-retry-dark');
    available = true;
    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(auth.isAuthenticated, isTrue);
    final result = await records.saveWater(WaterDraft(volumeMl: 350));
    expect(result.confirmed, isTrue);
    final outcome = RecordEditorOutcome(record: result.record, created: true);
    final homeContext = tester.element(find.byType(HomePage));
    for (final theme in [ThemeMode.dark, ThemeMode.light]) {
      for (final textScale in [1.0, 2.0]) {
        mode.value = theme;
        scale.value = textScale;
        await tester.pumpAndSettle();
        showRecordFeedback(homeContext, outcome);
        await tester.pumpAndSettle();
        await capture('feedback-${theme.name}-${(textScale * 100).round()}');
      }
    }
    // Expiry runs against the Android frame clock, including an action.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('Registro salvo.'), findsNothing);
    showRecordFeedback(homeContext, outcome);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(
      api.writes.where((r) => r.method == 'DELETE').single.url.path,
      endsWith('/agua/${result.record!.id}'),
    );
    expect(find.text('Registro desfeito.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Registro desfeito.'), findsNothing);

    await auth.logout();
    available = false;
    await tester.pumpAndSettle();
    await auth.login(email: 'test@example.test', password: 'synthetic');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('serviço de acesso está indisponível'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.tap(find.byType(TextFormField).first);
    await tester.showKeyboard(find.byType(TextFormField).first);
    await tester.pumpAndSettle();
    await capture('login-unavailable-light-200-keyboard');
    final loginContext = tester.element(find.byType(AuthFlowPage));
    AppFeedback.show(
      loginContext,
      'Código solicitado. Confira também a pasta de spam.',
      kind: AppFeedbackKind.info,
    );
    await tester.pumpAndSettle();
    await capture('feedback-light-200-keyboard');
    connectionFailure = true;
    await auth.login(email: 'test@example.test', password: 'synthetic');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Não conseguimos conectar ao MoveMind'),
      findsOneWidget,
    );
    AppFeedback.clear(loginContext);
    await tester.pumpWidget(const SizedBox.shrink());
    binding.reportData!['checks'] = {
      'sessionPreservedAndRetried': true,
      'themes': ['dark', 'light'],
      'textScales': [1, 2],
      'undoConfirmedId': true,
      'actionTimer': true,
      'plainTimer': true,
      'keyboard': true,
      'realBackend': false,
      'talkBackSpoken': 'not validated',
    };
  });
}
