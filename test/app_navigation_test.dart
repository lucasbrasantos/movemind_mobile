import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/shell/app_navigation.dart';
import 'package:movemind/app/theme/app_navigation_theme.dart';
import 'package:movemind/app/theme/app_theme.dart';

Future<void> _navigation(
  WidgetTester tester, {
  required VoidCallback onRegister,
  double width = 390,
  double scale = 1,
  double safeBottom = 0,
  bool highContrast = false,
  VoidCallback? onRecords,
  bool recordsSelected = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 720);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 720),
          textScaler: TextScaler.linear(scale),
          highContrast: highContrast,
          padding: EdgeInsets.only(bottom: safeBottom),
        ),
        child: Scaffold(
          extendBody: true,
          bottomNavigationBar: AppNavigation(
            profileSelected: false,
            recordsSelected: recordsSelected,
            onHome: () {},
            onProfile: () {},
            onUnavailable: (_) {},
            onRegister: onRegister,
            onRecords: onRecords,
          ),
          body: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Registrar receives taps on its raised part and keeps a 64dp target',
    (tester) async {
      var calls = 0;
      await _navigation(tester, width: 360, onRegister: () => calls++);
      final button = tester.getRect(
        find.byKey(const Key('home.nav.Registrar')),
      );
      final panel = tester.getRect(
        find.byKey(const Key('app.navigation.glass')),
      );
      final bounds = tester.getRect(
        find.byKey(const Key('app.navigation.bounds')),
      );
      expect(button.size, const Size.square(64));
      expect(panel.top - bounds.top, AppNavigationMetrics.registerProjection);
      expect(button.top + 8, lessThan(panel.top));
      await tester.tapAt(button.topCenter + const Offset(0, 8));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [320.0, 360.0, 390.0, 430.0]) {
    testWidgets('navigation stays usable at 200% text and ${width.round()}dp', (
      tester,
    ) async {
      var calls = 0;
      final semantics = tester.ensureSemantics();
      await _navigation(
        tester,
        width: width,
        scale: 2,
        recordsSelected: true,
        onRegister: () {},
        onRecords: () => calls++,
      );
      final records = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Histórico' &&
            widget.properties.button == true,
      );
      expect(
        tester.getSemantics(records).flagsCollection.isSelected.toBoolOrNull(),
        isTrue,
      );
      final target = find.byKey(const Key('home.nav.Histórico'));
      expect(tester.getSize(target).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.byTooltip('Registrar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }

  testWidgets('high contrast uses an opaque panel without backdrop blur', (
    tester,
  ) async {
    await _navigation(
      tester,
      highContrast: true,
      safeBottom: 24,
      onRegister: () {},
    );
    final panel = tester.widget<DecoratedBox>(
      find.byKey(const Key('app.navigation.glass')),
    );
    expect((panel.decoration as BoxDecoration).color!.a, 1);
    expect(find.byType(BackdropFilter), findsNothing);
    await tester.tap(find.byKey(const Key('home.nav.Registrar')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
