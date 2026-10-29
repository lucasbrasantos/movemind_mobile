import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/profile/models/food_goal_draft.dart';
import 'package:movemind/features/profile/models/nutrition_suggestion.dart';
import 'package:movemind/features/profile/providers/nutrition_suggestion_store.dart';
import 'package:movemind/features/profile/widgets/editors/food_goal_fields.dart';
import 'guided_goals_store_test.dart' show authFixture, suggestion;

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);

void main() {
  testWidgets(
    'guided preview needs explicit acceptance and never writes goals',
    (tester) async {
      final auth = await authFixture();
      final draft = FoodGoalDraft()..version = 0;
      final requests = <NutritionSuggestionInput>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FoodGoalFields(
                draft: draft,
                weight: 70,
                height: 175,
                onChanged: () {},
                onPickDate: () {},
                createSuggestionStore: () => NutritionSuggestionStore(
                  auth: auth,
                  request: (input) async {
                    requests.add(input);
                    return suggestion;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tap(tester, find.byKey(const Key('goals.food.estimate')));
      expect(
        tester
            .widget<TextField>(field('Peso para esta estimativa'))
            .controller!
            .text,
        '70',
      );
      await tester.enterText(field('Idade'), '25');
      await tap(tester, find.text('Masculino'));
      await tap(tester, find.text('Baixa'));
      await tap(tester, find.byKey(const Key('goals.food.calculate')));
      expect(requests, hasLength(1));
      expect(draft.fields.every((f) => f.text.isEmpty), isTrue);
      expect(draft.dirty, isFalse);
      await tap(tester, find.byKey(const Key('goals.food.use-suggestion')));
      expect(draft.input()!.calories, 2350);
      expect(draft.input()!.protein, 118);
      expect(draft.dirty, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      draft.dispose();
      auth.dispose();
    },
  );

  testWidgets(
    'underage input can keep manual configuration without calling estimator',
    (tester) async {
      final auth = await authFixture();
      final draft = FoodGoalDraft()..version = 0;
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: FoodGoalFields(
                draft: draft,
                weight: 60,
                height: 160,
                onChanged: () {},
                onPickDate: () {},
                createSuggestionStore: () => NutritionSuggestionStore(
                  auth: auth,
                  request: (_) async {
                    calls++;
                    return suggestion;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tap(tester, find.byKey(const Key('goals.food.estimate')));
      await tester.enterText(field('Idade'), '17');
      await tap(tester, find.byKey(const Key('goals.food.calculate')));
      expect(calls, 0);
      expect(
        find.textContaining('A estimativa é para adultos'),
        findsOneWidget,
      );
      await tap(tester, find.text('Configurar manualmente'));
      await tester.enterText(
        find.byKey(const Key('profile.food-goals.field.1')),
        '70',
      );
      expect(draft.input()!.protein, 70);
      expect(draft.input()!.calories, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      draft.dispose();
      auth.dispose();
    },
  );

  testWidgets('cancelled preview does not restore data after late response', (
    tester,
  ) async {
    final auth = await authFixture();
    final draft = FoodGoalDraft()..version = 0;
    final response = Completer<NutritionSuggestion>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: FoodGoalFields(
              draft: draft,
              weight: 70,
              height: 175,
              onChanged: () {},
              onPickDate: () {},
              createSuggestionStore: () => NutritionSuggestionStore(
                auth: auth,
                request: (_) => response.future,
              ),
            ),
          ),
        ),
      ),
    );
    await tap(tester, find.byKey(const Key('goals.food.estimate')));
    await tester.enterText(field('Idade'), '25');
    await tap(tester, find.text('Masculino'));
    await tap(tester, find.text('Baixa'));
    await tap(tester, find.byKey(const Key('goals.food.calculate')));
    await tap(tester, find.text('Configurar manualmente'));
    response.complete(suggestion);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goals.food.use-suggestion')), findsNothing);
    expect(draft.fields.every((f) => f.text.isEmpty), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    draft.dispose();
    auth.dispose();
  });
}
