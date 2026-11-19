import 'package:flutter/material.dart';
import 'goals_editor_page.dart';

/// Compatibilidade da rota alimentar; os três domínios compartilham a composição.
class FoodGoalsEditorPage extends StatelessWidget {
  const FoodGoalsEditorPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const GoalsEditorPage(initialHabit: 'alimentacao');
}
