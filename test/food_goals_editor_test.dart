import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/pages/food_goals_editor_page.dart';
import 'package:movemind/features/profile/providers/nutrition_goals_store.dart';
import 'package:provider/provider.dart';

import 'nutrition_goals_test.dart'
    show nutritionGoalsPayload, nutritionGoalPayload;
import 'profile_test_helpers.dart';
import 'test_helpers.dart';

Future<void> _open(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handle,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final auth = await buildProfileAuth();
  final store = NutritionGoalsStore(
    auth: auth,
    onSaved: () async {},
    service: ProfileService(
      ApiClient(
        baseUrl: 'http://localhost:5013',
        timeout: const Duration(seconds: 2),
        tokenProvider: () => auth.token,
        onUnauthorized: auth.handleUnauthorized,
        httpClient: MockClient(handle),
      ),
    ),
  );
  addTearDown(store.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthStore>.value(value: auth),
        ChangeNotifierProvider<NutritionGoalsStore>.value(value: store),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const FoodGoalsEditorPage(),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'food goal header reflects persisted state and a collapsed unsaved draft',
    (tester) async {
      var writes = 0;
      await _open(tester, (request) async {
        if (request.method == 'PUT') writes++;
        return jsonResponse(
          envelope(nutritionGoalsPayload(current: nutritionGoalPayload())),
        );
      });
      final card = find.byKey(
        const ValueKey('profile.goals.habit.alimentacao'),
      );
      expect(
        find.descendant(of: card, matching: find.text('Ativa')),
        findsOneWidget,
      );
      final field = find.byKey(const ValueKey('profile.food-goals.field.1'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, '150');
      await tester.pumpAndSettle();
      final header = find.byKey(const ValueKey('goals.expand.alimentacao'));
      await tester.ensureVisible(header);
      await tester.pumpAndSettle();
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('Selecionada')),
        findsOneWidget,
      );
      expect(writes, 0);
    },
  );

  testWidgets('cleared persisted food targets do not appear active', (
    tester,
  ) async {
    await _open(
      tester,
      (_) async => jsonResponse(
        envelope(
          nutritionGoalsPayload(
            current: nutritionGoalPayload(calories: null, protein: null),
          ),
        ),
      ),
    );
    final card = find.byKey(const ValueKey('profile.goals.habit.alimentacao'));
    expect(
      find.descendant(of: card, matching: find.text('Opcional')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Ativa')),
      findsNothing,
    );
  });

  testWidgets(
    'scheduled food targets remain identified in the collapsed header',
    (tester) async {
      await _open(
        tester,
        (_) async => jsonResponse(
          envelope({
            ...nutritionGoalsPayload(),
            'agendada': {...nutritionGoalPayload(), 'inicio': '2099-01-01'},
          }),
        ),
      );
      final header = find.byKey(const ValueKey('goals.expand.alimentacao'));
      await tester.ensureVisible(header);
      await tester.pumpAndSettle();
      await tester.tap(header);
      await tester.pumpAndSettle();
      final card = find.byKey(
        const ValueKey('profile.goals.habit.alimentacao'),
      );
      expect(
        find.descendant(of: card, matching: find.text('Agendada')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'optional fields submit null with explicit snapshot, positive field only',
    (tester) async {
      Map<String, dynamic>? body;
      await _open(tester, (request) async {
        if (request.method == 'PUT') {
          body = jsonDecode(request.body) as Map<String, dynamic>;
        }
        return jsonResponse(
          envelope(
            nutritionGoalsPayload(version: request.method == 'PUT' ? 1 : 0),
          ),
        );
      });
      await tester.enterText(
        find.byKey(const ValueKey('profile.food-goals.field.1')),
        '123,45',
      );
      await _tap(tester, find.byKey(const ValueKey('profile.editor.save')));
      expect(body!['proteinasG'], 123.45);
      expect(body!['caloriasKcal'], isNull);
      expect(body!.containsKey('gordurasG'), isTrue);
      expect(body!['versao'], 0);
      expect(find.byType(FoodGoalsEditorPage), findsNothing);
    },
  );

  testWidgets('invalid non-empty target stays in draft and never sends PUT', (
    tester,
  ) async {
    var writes = 0;
    await _open(tester, (request) async {
      if (request.method == 'PUT') writes++;
      return jsonResponse(envelope(nutritionGoalsPayload()));
    });
    await tester.enterText(
      find.byKey(const ValueKey('profile.food-goals.field.0')),
      '0',
    );
    await _tap(tester, find.byKey(const ValueKey('profile.editor.save')));
    expect(writes, 0);
    expect(find.text('Confira os campos indicados.'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('profile.food-goals.field.0')),
          )
          .controller!
          .text,
      '0',
    );
  });

  testWidgets(
    'conflict consultation preserves draft and requires explicit new version',
    (tester) async {
      var version = 0;
      final writes = <Map<String, dynamic>>[];
      await _open(tester, (request) async {
        if (request.method == 'PUT') {
          writes.add(jsonDecode(request.body) as Map<String, dynamic>);
          if (writes.length == 1) {
            version = 1;
            return jsonResponse(
              envelope(null, success: false, error: 'Conflito.'),
              status: 409,
            );
          }
          return jsonResponse(envelope(nutritionGoalsPayload(version: 2)));
        }
        return jsonResponse(envelope(nutritionGoalsPayload(version: version)));
      });
      await tester.enterText(
        find.byKey(const ValueKey('profile.food-goals.field.1')),
        '125',
      );
      await _tap(tester, find.byKey(const ValueKey('profile.editor.save')));
      expect(writes, hasLength(1));
      await _tap(tester, find.text('Consultar metas atuais'));
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile.food-goals.field.1')),
            )
            .controller!
            .text,
        '125',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('profile.editor.save')),
            )
            .onPressed,
        isNull,
      );
      await _tap(tester, find.text('Revisar meu rascunho com esta versão'));
      await _tap(tester, find.byKey(const ValueKey('profile.editor.save')));
      expect(writes.last['versao'], 1);
      expect(writes.last['proteinasG'], 125);
    },
  );
}
