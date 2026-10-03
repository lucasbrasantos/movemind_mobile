import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/core/errors/api_exception.dart';
import 'package:movemind/features/profile/models/profile_models.dart';

import 'profile_test_helpers.dart';

void main() {
  test(
    'health draft preserves unedited fields and supports explicit clearing',
    () {
      final profile = HealthProfile.fromJson(profileHealthPayload());
      final changed = profile.copyWith(weightKg: 73, objective: null);
      expect(changed.toJson(), {
        ...profile.toJson(),
        'pesoKg': 73.0,
        'objetivoPrincipal': null,
      });
      expect(changed.preferencesText, profile.preferencesText);
      expect(changed.notes, profile.notes);
      expect(changed.usagePreferences, {'ritmo_livre'});
      expect(
        () => changed.usagePreferences.add('registros_rapidos'),
        throwsUnsupportedError,
      );
    },
  );

  test(
    'civil goal dates and weekly target are kept exactly as API returned',
    () {
      final goal = ProfileGoal.fromJson(
        profileGoalPayload(
          target: 1680,
          unit: 'minutos',
          habit: 'sono',
          periodicity: 2,
          start: '2026-01-31',
          end: '2026-02-06',
        ),
      );
      expect(goal.target, 1680);
      expect(goal.periodicity, 2);
      expect(goal.start, DateTime(2026, 1, 31));
      expect(goal.toInput().toJson(), {
        'valorAlvo': 1680.0,
        'unidade': 'minutos',
        'periodicidade': 2,
        'dataInicio': '2026-01-31',
        'dataFim': '2026-02-06',
        'observacoes': 'Meta de teste',
      });
    },
  );

  test(
    'API classification is retained without deciding dates on the client',
    () {
      final goals = ProfileGoals.fromJson(
        profileGoalsPayload(
          waterExists: false,
          scheduled: [profileGoalPayload(start: '2020-01-01')],
        ),
      );
      expect(goals.activeFor('agua'), isNull);
      expect(goals.scheduledFor('agua').single.start, DateTime(2020, 1, 1));
      expect(goals.activeFor('sono')?.target, 8);
    },
  );

  test(
    'malformed dates, inconsistent existence and unsupported units are rejected',
    () {
      expect(() => profileDate('2026-02-31'), throwsA(isA<ApiException>()));
      expect(
        () => ProfileGoal.fromJson(profileGoalPayload(unit: 'horas')),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => ProfileGoal.fromJson(profileGoalPayload(periodicity: 3)),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => ProfileGoals.fromJson({
          ...profileGoalsPayload(),
          'existeAgua': false,
        }),
        throwsA(isA<ApiException>()),
      );
      expect(
        () => profilePriorities({
          'tipos': ['agua', 'alimentacao'],
        }),
        throwsA(isA<ApiException>()),
      );
    },
  );

  test(
    'nullable snapshot fields must be present to preserve unedited values',
    () {
      for (final key in [
        'pesoKg',
        'alturaCm',
        'objetivoPrincipal',
        'preferencias',
        'observacoes',
      ]) {
        final incomplete = profileHealthPayload()..remove(key);
        expect(
          () => HealthProfile.fromJson(incomplete),
          throwsA(isA<ApiException>()),
        );
      }
      for (final key in ['fim', 'observacoes']) {
        final incomplete = profileGoalPayload()..remove(key);
        expect(
          () => ProfileGoal.fromJson(incomplete),
          throwsA(isA<ApiException>()),
        );
      }
      expect(
        HealthProfile.fromJson({
          ...profileHealthPayload(),
          'pesoKg': null,
          'observacoes': null,
        }).notes,
        isNull,
      );
    },
  );
}
