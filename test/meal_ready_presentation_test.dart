import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/pages/meal_review_page.dart';
import 'package:movemind/features/meals/providers/meal_notice_settings.dart';
import 'package:movemind/features/meals/widgets/meal_ready_presentation.dart';

import 'meal_real_test_helpers.dart';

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

      rig.service.analysisValue = analysisTestPayload();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final banner = find.text('Análise pronta para revisão');
      expect(banner, findsOneWidget);
      expect(sounds, ['playMealNoticeSound']);
      await tester.tap(banner);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MealReviewPage), findsOneWidget);
      expect(rig.store.draft?.analysisId, 44);
      expect(sounds, ['playMealNoticeSound']);
      expect(banner, findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
