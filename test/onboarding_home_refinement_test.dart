import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/app/shell/register_radial_menu.dart';
import 'package:movemind/features/onboarding/widgets/onboarding_welcome.dart';
import 'package:movemind/features/profile/widgets/editors/health_fields.dart';
import 'package:movemind/features/home/widgets/home_inspiration.dart';

Future<void> pumpSurface(
  WidgetTester tester,
  Widget child, {
  double width = 320,
  double scale = 1,
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = Size(width, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: Scaffold(body: SafeArea(child: child)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'welcome action stays visible on small screen $brightness scale $scale',
        (tester) async {
          var starts = 0;
          await pumpSurface(
            tester,
            Column(
              children: [
                const SizedBox(height: 80),
                Expanded(child: OnboardingWelcome(onBegin: () => starts++)),
              ],
            ),
            scale: scale,
            brightness: brightness,
          );
          final action = find.byKey(const Key('onboarding.begin'));
          expect(action.hitTestable(), findsOneWidget);
          if (scale == 1) {
            final scroll = tester.state<ScrollableState>(
              find.byType(Scrollable).first,
            );
            expect(scroll.position.maxScrollExtent, lessThanOrEqualTo(1));
          }
          await tester.tap(action);
          expect(starts, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'objective suggestions fill an editable draft without opening keyboard; preferences retain custom input',
    (tester) async {
      final weight = TextEditingController(),
          height = TextEditingController(),
          objective = TextEditingController(),
          notes = TextEditingController();
      var changes = 0;
      final preferences = <String>{};
      await pumpSurface(
        tester,
        StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: HealthFields(
              weight: weight,
              height: height,
              objective: objective,
              notes: notes,
              usagePreferences: preferences,
              onChanged: () => changes++,
              onPreferencesChanged: (next) => setState(() {
                preferences
                  ..clear()
                  ..addAll(next);
              }),
            ),
          ),
        ),
      );
      final suggestion = find.text('Dormir melhor');
      await tester.ensureVisible(suggestion);
      await tester.pumpAndSettle();
      await tester.tap(suggestion);
      await tester.pumpAndSettle();
      expect(objective.text, 'Dormir melhor');
      expect(tester.testTextInput.isVisible, isFalse);
      final field = find.byKey(const ValueKey('health.Objetivo principal'));
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Meu objetivo pessoal');
      final preference = find.byKey(const ValueKey('preference.ritmo_livre'));
      await tester.ensureVisible(preference);
      await tester.pumpAndSettle();
      await tester.tap(preference);
      await tester.pumpAndSettle();
      expect(preferences, contains('ritmo_livre'));
      expect(objective.text, 'Meu objetivo pessoal');
      expect(changes, greaterThanOrEqualTo(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      for (final controller in [weight, height, objective, notes]) {
        controller.dispose();
      }
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'registration options remain reachable in a small viewport scale $scale',
      (tester) async {
        RadialRecordAction? result;
        await pumpSurface(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await Navigator.push(
                  context,
                  RawDialogRoute<RadialRecordAction>(
                    pageBuilder: (_, _, _) => const RegisterRadialMenu(
                      anchor: Rect.fromLTWH(128, 480, 64, 64),
                    ),
                    barrierDismissible: true,
                    barrierLabel: 'Fechar',
                    transitionDuration: Duration.zero,
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
          scale: scale,
        );
        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        final action = find.byKey(const Key('register.radial.more'));
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(result, RadialRecordAction.more);
        expect(find.byType(RegisterRadialMenu), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('inspiration only changes with a gesture or indicator', (
    tester,
  ) async {
    await pumpSurface(
      tester,
      const SingleChildScrollView(child: HomeInspiration()),
    );
    expect(find.text('1 de 3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 20));
    expect(find.text('1 de 3'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-260, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 de 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Ver imagem 3 de 3'));
    await tester.pumpAndSettle();
    expect(find.text('3 de 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
