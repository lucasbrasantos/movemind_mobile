import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/app_images.dart';
import 'package:movemind/app/routes/app_routes.dart';
import 'package:movemind/app/routes/route_generator.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/meals/models/meal_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/meals/pages/meal_review_page.dart';
import 'package:movemind/features/meals/pages/meal_detail_page.dart';
import 'package:movemind/features/meals/widgets/meal_photo_privacy_dialog.dart';
import 'meal_real_test_helpers.dart';
import 'records_widget_helpers.dart' show loadRecordFonts;

Future<void> _open(
  WidgetTester tester,
  RealMealRig rig,
  String route, {
  Brightness brightness = Brightness.dark,
  Size size = const Size(390, 844),
  double scale = 1,
  Object? arguments,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    ChangeNotifierProvider<MealStore>.value(
      value: rig.store,
      child: RepaintBoundary(
        key: const Key('meals.real.capture'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          onGenerateRoute: (settings) => RouteGenerator.generateRoute(
            settings,
            authStatus: rig.auth.status,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, route, arguments: arguments),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final context = tester.element(find.byType(Scaffold));
  await tester.runAsync(
    () => Future.wait([
      precacheImage(
        ResizeImage(
          const AssetImage(AppImages.healthyFoodPrimary),
          width: size.width.round(),
        ),
        context,
      ),
      precacheImage(
        ResizeImage(
          FileImage(File(rig.picker.selected!.path)),
          width: size.width.round(),
        ),
        context,
      ),
    ]),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((s) => s.position.axis == Axis.vertical)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      target,
      220,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  final box = tester.getRect(target);
  if (box.bottom > tester.view.physicalSize.height - 24) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -160));
    await tester.pumpAndSettle();
  }
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String name) async {
  final directory = Platform.environment['MEALS_STAGE2_RENDER_DIR'];
  if (directory == null) return;
  final original = tester.view.physicalSize;
  try {
    final scroll = tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((s) => s.position.axis == Axis.vertical);
    scroll.position.jumpTo(0);
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 3; attempt++) {
      final extra = scroll.position.maxScrollExtent.ceil();
      if (extra <= 0) break;
      tester.view.physicalSize = Size(
        original.width,
        tester.view.physicalSize.height + extra + 1,
      );
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
    }
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('meals.real.capture')),
      );
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$name.png',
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
  setUpAll(loadRecordFonts);
  testWidgets(
    'manual → review → confirmation → shared detail, preserving invalid draft text',
    (tester) async {
      final rig = await RealMealRig.create();
      await _open(tester, rig, AppRoutes.mealEntry);
      await _tap(tester, find.text('Adicionar manualmente'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Prato caseiro');
      await tester.enterText(fields.at(1), 'abc');
      await _tap(tester, find.text('Usar no prato'));
      expect(rig.store.draft!.pendingManual!.grams, 'abc');
      expect(rig.service.saves, 0);
      await tester.enterText(fields.at(1), '180');
      await _tap(tester, find.text('Usar no prato'));
      expect(find.byType(MealReviewPage), findsOneWidget);
      expect(find.text('Prato caseiro'), findsOneWidget);
      await _tap(tester, find.text('Confirmar e registrar'));
      expect(find.byType(MealDetailPage), findsOneWidget);
      expect(rig.service.saves, 1);
      expect(rig.store.draft, isNull);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'catalog search and selection do not expose five candidates in review',
    (tester) async {
      final rig = await RealMealRig.create();
      await rig.manual();
      await _open(tester, rig, AppRoutes.mealCatalog);
      await tester.enterText(find.byType(TextField), 'arroz');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Arroz cozido'), findsOneWidget);
      await _tap(tester, find.text('Arroz cozido'));
      await _tap(tester, find.text('Usar este alimento'));
      expect(rig.store.draft!.items.last.foodId, 5);
      expect(rig.service.saves, 0);
    },
  );
  for (final brightness in Brightness.values) {
    testWidgets('photo privacy $brightness gates the upload', (tester) async {
      final rig = await RealMealRig.create();
      await _open(
        tester,
        rig,
        AppRoutes.mealEntry,
        brightness: brightness,
        size: const Size(320, 720),
        scale: 1.8,
      );
      await rig.store.selectPhoto(MealPhotoSource.gallery);
      await tester.pumpAndSettle();
      final photo = rig.store.photo;

      final analyze = find.text('Analisar foto');
      final notice = find.byType(MealPhotoPrivacyDialog);
      await _tap(tester, analyze);
      expect(notice, findsOneWidget);
      expect(rig.service.uploads, 0);

      await _tap(tester, find.text('Ver Política de Privacidade'));
      expect(find.text('Versão de teste · 1.0'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(notice, findsOneWidget);
      expect(rig.service.uploads, 0);

      await _tap(
        tester,
        find.descendant(of: notice, matching: find.text('Voltar')),
      );
      expect(notice, findsNothing);
      expect(rig.store.photo, same(photo));
      expect(rig.service.uploads, 0);

      await _tap(tester, analyze);
      await _tap(tester, find.text('Enviar foto'));
      expect(rig.service.uploads, 1);
      expect(notice, findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets('processing screen $brightness without fabricated progress', (
      tester,
    ) async {
      final rig = await RealMealRig.create();
      rig.service.analysisValue = analysisTestPayload(state: 3);
      await rig.photo();
      await _open(tester, rig, AppRoutes.mealAnalysis, brightness: brightness);
      await _capture(tester, 'analise-${brightness.name}');
      expect(find.text('Conferindo correspondências'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      await _tap(tester, find.text('Continuar depois'));
      expect(rig.service.uploads, 1);
    });
    testWidgets('real meal screens $brightness and exported references', (
      tester,
    ) async {
      final rig = await RealMealRig.create();
      await _open(tester, rig, AppRoutes.mealEntry, brightness: brightness);
      await _capture(tester, 'registro-${brightness.name}');
      await rig.store.selectPhoto(MealPhotoSource.gallery);
      await rig.store.startAnalysis();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Continuar'));
      expect(find.byType(MealReviewPage), findsOneWidget);
      await _capture(tester, 'revisao-${brightness.name}');
      expect(find.text('Estimativa por IA'), findsOneWidget);
      expect(find.text('Precisa de revisão'), findsOneWidget);
      final pending = rig.store.draft!.items.last;
      rig.store.removeItem(pending.key);
      await _tap(tester, find.text('Confirmar e registrar'));
      await _capture(tester, 'detalhe-${brightness.name}');
      expect(tester.takeException(), isNull);
    });
  }
  for (final config in [
    (const Size(320, 700), 2.0),
    (const Size(430, 880), 1.0),
    (const Size(844, 390), 1.3),
  ]) {
    testWidgets('review and detail adapt to ${config.$1} text ${config.$2}', (
      tester,
    ) async {
      final rig = await RealMealRig.create();
      await rig.photo();
      await _open(
        tester,
        rig,
        AppRoutes.mealReview,
        size: config.$1,
        scale: config.$2,
      );
      await _tap(tester, find.text('Detalhes da refeição'));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Confirmar e registrar'));
      expect(rig.service.saves, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
