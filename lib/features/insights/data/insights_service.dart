import '../../../core/http/api_client.dart';
import '../../meals/data/meal_service.dart';
import '../../meals/models/nutrition_models.dart';
import '../../records/models/record_models.dart';
import '../models/insights_models.dart';

class InsightsService {
  InsightsService(ApiClient client, {required String? Function() token})
    : _client = client,
      _meals = MealService(client),
      _token = token;

  final ApiClient _client;
  final MealService _meals;
  final String? Function() _token;

  Future<InsightsSummary> summary(InsightsPeriod period) async {
    final response = await _client.get(
      '/api/v1/me/insights/resumo?periodo=${period.code}',
    );
    return response.decodeObject(
      (json) => InsightsSummary.fromJson(json, period),
    );
  }

  Future<InsightsFood> food(
    InsightsPeriod period,
    InsightsNutrient nutrient,
  ) async {
    final response = await _client.get(
      '/api/v1/me/insights/alimentacao?periodo=${period.code}&nutriente=${nutrient.code}',
    );
    return response.decodeObject(
      (json) => InsightsFood.fromJson(json, period, nutrient),
    );
  }

  Future<List<MealNutrition>> mealsOn(DateTime date) async {
    final token = _token();
    if (token == null) throw invalidRecordData();
    final range = RecordRange(date, date);
    final meals = <int, MealNutrition>{};
    var pageNumber = 1;
    while (true) {
      final page = await _meals.list(range, page: pageNumber, pageSize: 50);
      if (_token() != token ||
          page.page != pageNumber ||
          page.items.any(
            (meal) => meal.id <= 0 || recordDay(meal.dateTime) != range.start,
          )) {
        throw invalidRecordData();
      }
      for (final meal in page.items) {
        if (meals.containsKey(meal.id)) throw invalidRecordData();
        meals[meal.id] = meal;
      }
      if (pageNumber >= page.totalPages) {
        if (meals.length != page.totalItems) throw invalidRecordData();
        return meals.values.toList()..sort((a, b) {
          final order = a.dateTime.compareTo(b.dateTime);
          return order == 0 ? a.id.compareTo(b.id) : order;
        });
      }
      pageNumber++;
    }
  }
}
