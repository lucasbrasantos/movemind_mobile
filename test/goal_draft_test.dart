import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movemind/features/profile/models/goal_draft.dart';
import 'package:movemind/features/profile/models/profile_models.dart';

import 'profile_test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  GoalDraft water() {
    final draft = GoalDraft(
      'agua',
      'Hidratação',
      Icons.water_drop_outlined,
      2.3,
      'litros',
    );
    addTearDown(draft.dispose);
    return draft;
  }

  test(
    'editing a weekly goal preserves its historical civil dates and notes',
    () {
      final draft = water();
      draft.readGoal(
        ProfileGoal.fromJson(
          profileGoalPayload(
            target: 16100,
            unit: 'mililitros',
            periodicity: 2,
            start: '2025-01-02',
            end: '2025-02-03',
            notes: 'Preservar a observação original',
          ),
        ),
      );

      draft.value.text = '17500';
      final input = draft.input()!;
      expect(input.toJson(), {
        'valorAlvo': 17500.0,
        'unidade': 'mililitros',
        'periodicidade': 2,
        'dataInicio': '2025-01-02',
        'dataFim': '2025-02-03',
        'observacoes': 'Preservar a observação original',
      });
    },
  );

  test('reading a scheduled goal preserves its future period', () {
    final draft = water();
    draft.readGoal(
      ProfileGoal.fromJson(
        profileGoalPayload(target: 2.8, start: '2035-03-20', end: '2035-04-20'),
      ),
    );
    expect(draft.input()!.toJson()['dataInicio'], '2035-03-20');
    expect(draft.input()!.toJson()['dataFim'], '2035-04-20');
    expect(draft.existing, isTrue);
  });

  test('invalid amounts and periods cannot form a goal request', () {
    final draft = water();
    for (final amount in [
      '',
      '0',
      '-1',
      '999999',
      '2.345',
      'NaN',
      'Infinity',
    ]) {
      draft.value.text = amount;
      expect(draft.input(), isNull, reason: 'invalid value: $amount');
    }
    draft.value.text = '2,50';
    draft.start = DateTime(2026, 10, 4);
    draft.end = DateTime(2026, 10, 3);
    expect(draft.input(), isNull);
    draft.end = draft.start;
    expect(draft.input()!.target, 2.5);
  });

  test(
    'unit changes preserve quantity and weekly targets are not daily capped',
    () {
      final draft = water();
      draft.changeUnit('mililitros');
      expect(draft.input()!.target, 2300);
      draft.changePeriod(2);
      expect(draft.input()!.target, 16100);
      expect(draft.input()!.periodicity, 2);
      draft.changeUnit('litros');
      expect(draft.input()!.target, 16.1);
    },
  );
}
