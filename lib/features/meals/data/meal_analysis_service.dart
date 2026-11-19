import '../models/meal_models.dart';

abstract class MealAnalysisService {
  Future<MealAnalysisSnapshot> start(MealPhoto photo);
  Future<MealAnalysisSnapshot> get(int id);
  Future<MealAnalysisSnapshot> cancel(int id);
  Future<MealAnalysisSnapshot> reprocess(int id);
}

class MealAnalysisException implements Exception {
  const MealAnalysisException(this.message);
  final String message;
}
