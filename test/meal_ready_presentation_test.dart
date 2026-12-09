import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/pages/meal_review_page.dart';
import 'package:movemind/features/meals/providers/meal_notice_settings.dart';
import 'package:movemind/features/meals/widgets/meal_ready_presentation.dart';
import 'package:movemind/features/push/data/push_api_service.dart';
import 'package:movemind/features/push/models/push_notice.dart';
import 'package:movemind/features/push/providers/push_inbox_store.dart';

import 'meal_real_test_helpers.dart';
import 'test_helpers.dart';

class _MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, bool>{};

  @override
  Future<bool?> getBool(String key) async => values[key];

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('ready notices default on and restore the saved opt-out', () async {
    final preferences = _MemoryPreferences();
    final settings = MealNoticeSettings(preferences: preferences);
    addTearDown(settings.dispose);
    await settings.load();
    expect(settings.enabled, isTrue);
    await settings.setEnabled(false);
    final restored = MealNoticeSettings(preferences: preferences);
    addTearDown(restored.dispose);
    await restored.load();
    expect(restored.enabled, isFalse);
  });

  testWidgets(
    'analysis completed on another screen sounds once and opens its review',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const soundChannel = MethodChannel(
        'com.movemind.app.movemind/notifications',
      );
      final sounds = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(soundChannel, (call) async {
        sounds.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(soundChannel, null));

      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(state: 3);
      const completedAtUtc = '2026-10-21T15:00:00.1234567Z';
      final firstWrite = Completer<void>();
      final posted = <bool>[];
      bool? read;
      final inbox = PushInboxStore(
        PushApiService(
          ApiClient(
            baseUrl: 'https://fixtures.example.test',
            timeout: const Duration(seconds: 5),
            tokenProvider: () => rig.auth.token,
            onUnauthorized: rig.auth.handleUnauthorized,
            httpClient: MockClient((request) async {
              if (request.method == 'POST') {
                expect(
                  request.url.path,
                  '/api/v1/me/push/notificacoes/analises/44',
                );
                final body = jsonDecode(request.body) as Map<String, dynamic>;
                expect(body['finalizadaEmUtc'], completedAtUtc);
                posted.add(body['lida'] as bool);
                if (posted.length == 1) {
                  await firstWrite.future;
                  return http.Response('', 503);
                }
                read = posted.last || read == true;
                return http.Response('', 204);
              }
              return jsonResponse(
                envelope({
                  'itens': [
                    if (read != null)
                      {
                        'id': 51,
                        'tipo': 'meal_analysis_ready',
                        'titulo': 'Análise pronta para revisão',
                        'mensagem':
                            'A análise nutricional da sua refeição ficou pronta.',
                        'enviadaEm': completedAtUtc,
                        'lidaEm': read == true ? completedAtUtc : null,
                      },
                  ],
                  'naoLidas': read == false ? 1 : 0,
                  'proximoCursor': null,
                }),
              );
            }),
          ),
        ),
        rig.auth,
      );
      addTearDown(inbox.dispose);
      final settings = MealNoticeSettings(preferences: _MemoryPreferences());
      addTearDown(settings.dispose);
      await settings.load();
      final navigator = GlobalKey<NavigatorState>();
      final navigation = MealNoticeNavigation();
      await rig.store.selectPhoto(MealPhotoSource.gallery);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rig.store),
            ChangeNotifierProvider.value(value: settings),
          ],
          child: MaterialApp(
            navigatorKey: navigator,
            navigatorObservers: [navigation],
            theme: AppTheme.light(),
            home: const Scaffold(body: Text('Outra tela do app')),
            onGenerateRoute: (route) => RouteGenerator.generateRoute(
              route,
              authStatus: rig.auth.status,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: MealReadyPresentation(
                meals: rig.store,
                settings: settings,
                navigation: navigation,
                inbox: inbox,
                child: child!,
              ),
            ),
          ),
        ),
      );
      unawaited(navigator.currentState!.pushNamed(AppRoutes.mealEntry));
      await tester.pumpAndSettle();
      final hint = find.byKey(const Key('meal.register.notificationHint'));
      expect(hint, findsOneWidget);
      await settings.setEnabled(false);
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      await settings.setEnabled(true);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Analisar foto'), 180);
      await tester.tap(find.text('Analisar foto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar foto'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Continuar depois'), 180);
      await tester.tap(find.text('Continuar depois'));
      await tester.pumpAndSettle();
      expect(find.text('Outra tela do app'), findsOneWidget);

      rig.service.analysisValue = analysisTestPayload(stamp: completedAtUtc);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final banner = find.text('Análise pronta para revisão');
      expect(banner, findsOneWidget);
      expect(sounds, ['playMealNoticeSound']);
      expect(posted, [false]);
      await tester.tap(banner);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MealReviewPage), findsOneWidget);
      expect(rig.store.draft?.analysisId, 44);
      expect(sounds, ['playMealNoticeSound']);
      expect(banner, findsNothing);

      firstWrite.complete();
      await tester.pumpAndSettle();
      await inbox.refresh();
      expect(posted, [false, true]);
      final item = inbox.items.single;
      expect(item.title, 'Análise pronta para revisão');
      expect(item.destination, PushDestination.mealReady);
      expect(item.read, isTrue);
      expect(inbox.unread, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
