import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/features/auth/providers/auth_store.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/meals/providers/meal_store.dart';
import 'package:movemind/features/meals/widgets/nutrition_widgets.dart';
import 'meal_real_test_helpers.dart';
import 'meals_test_helpers.dart';
import 'profile_test_helpers.dart';

class _Photos extends FakeNutritionService {
  final pending = <int, Completer<Json>>{};
  final ids = <int>[];
  @override
  Future<Json> photo(int id, {bool analysis = false}) {
    ids.add(id);
    return (pending[id] ??= Completer<Json>()).future;
  }
}

void main() {
  testWidgets(
    'private photos reject old IDs and sessions without reloading after logout',
    (tester) async {
      final auth = await buildProfileAuth();
      final service = _Photos();
      final storage = MemoryMealStorage();
      final meals = MealStore(
        service: service,
        auth: auth,
        storage: storage,
        picker: TestMealPicker(),
        normalizer: TestMealNormalizer(),
      );
      final id = ValueNotifier(1);
      addTearDown(meals.dispose);
      addTearDown(id.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthStore>.value(value: auth),
            ChangeNotifierProvider<MealStore>.value(value: meals),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: id,
                builder: (_, value, _) =>
                    MealPrivatePhoto(id: value, thumbnail: true),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(service.ids, [1]);
      id.value = 2;
      await tester.pump();
      await tester.pump();
      expect(service.ids, [1, 2]);
      service.pending[1]!.complete({
        'url': 'https://signed.example.test/old-photo',
      });
      await tester.pump();
      expect(find.byType(Image), findsNothing);
      await auth.logout();
      await tester.pump();
      await tester.pump();
      service.pending[2]!.complete({
        'url': 'https://signed.example.test/other-photo',
      });
      await tester.pump();
      expect(find.byType(Image), findsNothing);
      expect(service.ids, [1, 2]);
      expect(storage.drafts, isEmpty);
      expect(storage.receipts, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
