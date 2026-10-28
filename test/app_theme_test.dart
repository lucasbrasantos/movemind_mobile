import 'meal_real_test_helpers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/app.dart';
import 'package:movemind/app/app_provider.dart';
import 'package:movemind/app/app_providers.dart';
import 'package:movemind/app/theme/app_feature_colors.dart';
import 'package:movemind/app/theme/app_font_licenses.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/pages/login_page.dart';

import 'test_helpers.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

Future<void> _pumpApp(WidgetTester tester, AppProvider app) async {
  dotenv.loadFromString(envString: 'APP_NAME=MoveMind');
  final auth = buildAuthStore(
    storage: MemorySessionStorage(),
    handler: (_) async => jsonResponse(envelope(null)),
  );
  await auth.initialize();
  addTearDown(app.dispose);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    AppProviders(
      appProvider: app,
      authStore: auth,
      realMealStore: buildRealMealStore(auth),
      homeStore: buildHomeStore(auth),
      child: const MyApp(),
    ),
  );
}

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void main() {
  testWidgets('bundles and registers the local font licenses', (tester) async {
    registerAppFontLicenses();
    final licenses = await LicenseRegistry.licenses
        .where(
          (entry) =>
              entry.packages.contains('Montserrat') ||
              entry.packages.contains('Be Vietnam Pro'),
        )
        .toList();
    expect(licenses, hasLength(2));
    for (final license in licenses) {
      expect(
        license.paragraphs.map((paragraph) => paragraph.text).join('\n'),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });

  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    test(
      '${theme.brightness.name} theme provides accessible semantic colors',
      () {
        final scheme = theme.colorScheme;
        final input = theme.inputDecorationTheme.fillColor!;
        for (final background in [
          theme.scaffoldBackgroundColor,
          scheme.surface,
          input,
        ]) {
          expect(
            _contrast(scheme.onSurface, background),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            _contrast(scheme.onSurfaceVariant, background),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(
          _contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(_contrast(scheme.outline, input), greaterThanOrEqualTo(3));
        expect(_contrast(scheme.primary, input), greaterThanOrEqualTo(3));
        expect(
          _contrast(scheme.tertiary, theme.scaffoldBackgroundColor),
          greaterThanOrEqualTo(3),
        );
        final features = theme.extension<AppFeatureColors>()!;
        expect(features.water, isNot(features.sleep));
        // Pequenos rótulos/progresso precisam do contraste de texto, inclusive
        // sobre as superfícies tonalizadas onde são realmente apresentados.
        for (final pair in [
          (features.water, features.water),
          (features.sleep, features.sleep),
          (features.meal, features.meal),
          (features.protein, features.meal),
          (features.carbohydrate, features.meal),
          (features.fat, features.meal),
        ]) {
          expect(
            _contrast(
              pair.$1,
              Color.alphaBlend(pair.$2.withValues(alpha: .14), scheme.surface),
            ),
            greaterThanOrEqualTo(4.5),
          );
        }
        for (final accent in [features.water, features.sleep]) {
          expect(_contrast(accent, scheme.surface), greaterThanOrEqualTo(3));
          expect(
            _contrast(
              accent,
              Color.alphaBlend(accent.withValues(alpha: 0.14), scheme.surface),
            ),
            greaterThanOrEqualTo(3),
          );
        }
        expect(theme.textTheme.headlineSmall!.fontFamily, 'Montserrat');
        expect(theme.textTheme.bodyMedium!.fontFamily, 'BeVietnamPro');
        final overlay = AppTheme.systemOverlayStyle(theme.brightness);
        final iconBrightness = theme.brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark;
        expect(overlay.statusBarIconBrightness, iconBrightness);
        expect(overlay.systemNavigationBarIconBrightness, iconBrightness);
        expect(overlay.statusBarColor, Colors.transparent);
      },
    );
  }

  testWidgets('system reacts to OS brightness even with manual dark disabled', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final app = AppProvider(
      themeStorage: MemoryThemeStorage(),
      darkEnabled: false,
    );
    await app.initialize();
    await _pumpApp(tester, app);
    expect(_brightness(tester), Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(_brightness(tester), Brightness.dark);
    expect(app.themeMode, ThemeMode.system);
    final overlay = tester
        .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .first
        .value;
    expect(overlay.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets(
    'restored dark appears on the first frame and manual choices override OS',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      final storage = MemoryThemeStorage(value: 'dark');
      final app = buildAppProvider(storage: storage);
      await app.initialize();
      await _pumpApp(tester, app);
      expect(_brightness(tester), Brightness.dark);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await app.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(_brightness(tester), Brightness.light);
      expect(storage.value, 'light');
      expect(find.byType(LoginPage), findsOneWidget);
    },
  );

  testWidgets('theme animation respects reduced motion', (tester) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    final app = buildAppProvider();
    final auth = buildAuthStore(
      storage: MemorySessionStorage(),
      handler: (_) async => jsonResponse(envelope(null)),
    );
    await auth.initialize();
    dotenv.loadFromString(envString: 'APP_NAME=MoveMind');
    addTearDown(app.dispose);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      AppProviders(
        appProvider: app,
        authStore: auth,
        realMealStore: buildRealMealStore(auth),
        homeStore: buildHomeStore(auth),
        child: const MyApp(),
      ),
    );
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .themeAnimationDuration,
      Duration.zero,
    );
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    expect(
      tester
          .widget<MaterialApp>(find.byType(MaterialApp))
          .themeAnimationDuration,
      const Duration(milliseconds: 250),
    );
  });
}
