import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/shared/widgets/app_feedback.dart';
import 'records_widget_helpers.dart' show loadRecordFonts;

Future<BuildContext> _host(
  WidgetTester tester, {
  bool accessible = false,
  bool keyboard = false,
  double scale = 1,
  Brightness brightness = Brightness.light,
  bool reducedMotion = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 780);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  late BuildContext target;
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.light
          ? AppTheme.light()
          : AppTheme.dark(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          accessibleNavigation: accessible,
          disableAnimations: reducedMotion,
          textScaler: TextScaler.linear(scale),
          padding: const EdgeInsets.only(top: 24, bottom: 24),
          viewInsets: EdgeInsets.only(bottom: keyboard ? 280 : 0),
        ),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            target = context;
            return const Center(
              child: TextField(
                decoration: InputDecoration(labelText: 'Observação'),
              ),
            );
          },
        ),
        bottomNavigationBar: const SizedBox(
          key: Key('navigation'),
          height: 72,
          child: Center(child: Text('Hoje     Registros     Perfil')),
        ),
      ),
    ),
  );
  return target;
}

void main() {
  setUpAll(loadRecordFonts);
  for (final (accessible, action, seconds) in [
    (false, false, 4),
    (false, true, 8),
    (true, false, 8),
    (true, true, 12),
  ]) {
    testWidgets(
      'notice expires after $seconds seconds accessible=$accessible action=$action',
      (tester) async {
        final context = await _host(tester, accessible: accessible);
        AppFeedback.show(
          context,
          'Registro salvo.',
          actionLabel: action ? 'Desfazer' : null,
          onAction: action ? () {} : null,
        );
        await tester.pump();
        expect(find.text('Registro salvo.'), findsOneWidget);
        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.persist, isFalse);
        await tester.pump(Duration(seconds: seconds - 1));
        expect(find.text('Registro salvo.'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Registro salvo.'), findsNothing);
      },
    );
  }

  testWidgets('replaces current and queued feedback without replaying it', (
    tester,
  ) async {
    final context = await _host(tester);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Antigo')));
    messenger.showSnackBar(const SnackBar(content: Text('Em fila')));
    await tester.pump();
    AppFeedback.show(context, 'Atual');
    await tester.pump();
    expect(find.text('Atual'), findsOneWidget);
    expect(find.text('Antigo'), findsNothing);
    expect(find.text('Em fila'), findsNothing);
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'session guard discards a late confirmation and an obsolete action',
    (tester) async {
      final context = await _host(tester);
      var current = false, calls = 0;
      AppFeedback.show(context, 'Sessão antiga', isCurrent: () => current);
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      current = true;
      AppFeedback.show(
        context,
        'Registro salvo.',
        isCurrent: () => current,
        actionLabel: 'Desfazer',
        onAction: () {
          calls++;
        },
      );
      await tester.pump();
      current = false;
      await tester.tap(find.text('Desfazer'));
      await tester.pump();
      expect(calls, 0);
    },
  );

  for (final brightness in Brightness.values) {
    for (final keyboard in [false, true]) {
      testWidgets(
        'tonal feedback $brightness at 320dp/200% keyboard=$keyboard',
        (tester) async {
          final context = await _host(
            tester,
            brightness: brightness,
            keyboard: keyboard,
            scale: 2,
          );
          final semantics = tester.ensureSemantics();
          try {
            AppFeedback.show(
              context,
              'Registro salvo. Atualização dos dados pendente.',
              kind: AppFeedbackKind.warning,
              actionLabel: 'Atualizar',
              onAction: () {},
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            final action = find.byType(SnackBarAction);
            expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
            expect(tester.getSize(action).width, greaterThanOrEqualTo(48));
            final message = find.text(
              'Registro salvo. Atualização dos dados pendente.',
            );
            expect(message, findsOneWidget);
            expect(
              tester
                  .getSemantics(
                    find
                        .descendant(
                          of: find.byType(SnackBar),
                          matching: find.byWidgetPredicate(
                            (widget) =>
                                widget is Semantics &&
                                widget.properties.liveRegion == true,
                          ),
                        )
                        .first,
                  )
                  .getSemanticsData()
                  .flagsCollection
                  .isLiveRegion,
              isTrue,
            );
            expect(
              tester.getBottomRight(find.byType(SnackBar)).dy,
              lessThanOrEqualTo(
                keyboard
                    ? 780 - 280
                    : tester.getTopLeft(find.byKey(const Key('navigation'))).dy,
              ),
            );
          } finally {
            semantics.dispose();
          }
        },
      );
    }
  }

  testWidgets(
    'reduced movement disables transition while feedback still expires',
    (tester) async {
      final context = await _host(tester);
      AppFeedback.show(context, 'Alterações salvas.');
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Alterações salvas.'), findsNothing);
    },
  );
}
