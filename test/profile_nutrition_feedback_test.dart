import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:movemind/app/theme/app_theme.dart';
import 'package:movemind/core/http/api_client.dart';
import 'package:movemind/features/profile/data/profile_service.dart';
import 'package:movemind/features/profile/models/nutrition_goal_models.dart';
import 'package:movemind/features/profile/pages/profile_page.dart';
import 'package:movemind/features/profile/providers/nutrition_goals_store.dart';
import 'package:movemind/features/profile/providers/profile_store.dart';
import 'package:movemind/shared/widgets/app_feedback.dart';
import 'package:provider/provider.dart';

import 'profile_test_helpers.dart';
import 'records_widget_helpers.dart';
import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadRecordFonts);

  testWidgets(
    'confirmed nutrition save keeps pending feedback after toast expires',
    (tester) async {
      final auth = await buildProfileAuth();
      final profile = buildProfileStore(auth);
      var writes = 0;
      var reads = 0;
      var version = 0;
      var summariesUnavailable = true;
      Map<String, dynamic> payload() => {
        'dataReferencia': '2026-10-23',
        'versao': version,
        'aplicavel': null,
        'vigente': null,
        'agendada': null,
      };
      final nutrition = NutritionGoalsStore(
        auth: auth,
        service: ProfileService(
          ApiClient(
            baseUrl: 'http://localhost:5013',
            timeout: const Duration(seconds: 2),
            tokenProvider: () => auth.token,
            onUnauthorized: auth.handleUnauthorized,
            httpClient: MockClient((request) async {
              if (request.method == 'PUT') {
                writes++;
                version++;
              } else {
                reads++;
              }
              return jsonResponse(envelope(payload()));
            }),
          ),
        ),
        onSaved: () async {
          if (summariesUnavailable) throw StateError('Read pending');
        },
      );
      addTearDown(nutrition.dispose);
      await nutrition.load();
      expect(
        await nutrition.save(
          NutritionGoalInput(start: DateTime(2026, 10, 23), version: 0),
        ),
        isTrue,
      );
      expect(writes, 1);
      expect(nutrition.refreshWarning, isNotNull);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileStore>.value(value: profile),
            ChangeNotifierProvider<NutritionGoalsStore>.value(value: nutrition),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: ProfilePage(
                onHealth: () {},
                onPriorities: () {},
                onGoals: (_) {},
                onSettings: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(ProfilePage));
      AppFeedback.show(context, 'Metas salvas.');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.byKey(const Key('profile.nutrition.pending')),
        findsOneWidget,
      );
      expect(
        find.text('Metas salvas. A atualização dos resumos está pendente.'),
        findsOneWidget,
      );

      summariesUnavailable = false;
      final retry = find.byKey(const Key('profile.nutrition.refresh.saved'));
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(writes, 1);
      expect(nutrition.refreshWarning, isNull);
      expect(find.byKey(const Key('profile.nutrition.pending')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
