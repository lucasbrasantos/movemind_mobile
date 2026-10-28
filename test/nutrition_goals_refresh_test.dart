import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/meals/models/nutrition_models.dart';
import 'package:movemind/features/records/models/record_models.dart';

import 'meal_real_test_helpers.dart';
import 'profile_test_helpers.dart';
import 'records_test_helpers.dart';
import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'goal changes refresh visited daily meal summaries without history or filter mutation',
    () async {
      final auth = await buildProfileAuth();
      final meals = FakeNutritionService()
        ..saved = MealNutrition(mealTestPayload());
      var homeReads = 0;
      final store = buildRecordsStore(
        auth,
        handler: (_) async => jsonResponse(envelope({})),
        meals: meals,
        refreshHome: () async {
          homeReads++;
          return true;
        },
      );
      final day = DateTime.utc(2026, 10, 21);
      await store.setRange(RecordHabit.meal, RecordRange(day, day));
      await store.loadDaySummary(RecordHabit.meal);
      final remembered = store.feed(RecordHabit.meal)..scrollOffset = 405;
      final review = store.openReview(
        RecordHabit.meal,
        DateTime.utc(2026, 10, 20),
      );
      await store.loadDaySummary(RecordHabit.meal, view: review);
      final items = remembered.items.map((item) => item.id).toList();
      final page = remembered.page;
      final historyReads = meals.historyReads;
      final summaryReads = meals.summaries;
      expect(await store.nutritionGoalsChanged(), isTrue);
      expect(meals.summaries, summaryReads + 2);
      expect(meals.historyReads, historyReads);
      expect(remembered.items.map((item) => item.id), items);
      expect(remembered.page, page);
      expect(remembered.scrollOffset, 405);
      expect(remembered.range.start, day);
      expect(review.range.start, DateTime.utc(2026, 10, 20));
      expect(homeReads, 0);
      expect(meals.saves, 0);
    },
  );

  test(
    'goal refresh preserves meal draft, captured photo and mutation revision',
    () async {
      final rig = await RealMealRig.create();
      await rig.photo();
      final draft = rig.store.draft;
      final photo = rig.store.photo;
      final revision = rig.store.mutationRevision;
      final uploads = rig.service.uploads;
      final summaries = rig.service.summaries;
      expect(await rig.store.refreshNutritionGoals(), isTrue);
      expect(identical(rig.store.draft, draft), isTrue);
      expect(identical(rig.store.photo, photo), isTrue);
      expect(rig.store.mutationRevision, revision);
      expect(rig.service.uploads, uploads);
      expect(rig.service.summaries, summaries + 1);
      expect(rig.mutations, 0);
    },
  );
}
