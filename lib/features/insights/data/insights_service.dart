import '../../../core/http/api_client.dart';
import '../../meals/data/meal_service.dart';
import '../../meals/models/nutrition_models.dart';
import '../../records/models/record_models.dart';
import '../../sleep/data/sleep_service.dart';
import '../../sleep/models/sleep_record.dart';
import '../../water/data/water_service.dart';
import '../../water/models/water_record.dart';
import '../models/insights_models.dart';

class InsightsService {
  InsightsService(ApiClient client, {required String? Function() token})
    : _client = client,
      _meals = MealService(client),
      _token = token;

  final ApiClient _client;
  final MealService _meals;
  final String? Function() _token;

  Future<InsightsRecommendations> recommendations() async {
    final response = await _client.get('/api/v1/me/insights/recomendacoes');
    return response.decodeObject(InsightsRecommendations.fromJson);
  }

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
    return _recordsOn(
      date,
      (range, page) => _meals.list(range, page: page, pageSize: 50),
    );
  }

  Future<InsightsWater> water(InsightsPeriod period) async {
    final response = await _client.get(
      '/api/v1/me/insights/agua?periodo=${period.code}',
    );
    return response.decodeObject(
      (json) => InsightsWater.fromJson(json, period),
    );
  }

  Future<InsightsSleep> sleep(InsightsPeriod period) async {
    final response = await _client.get(
      '/api/v1/me/insights/sono?periodo=${period.code}',
    );
    return response.decodeObject(
      (json) => InsightsSleep.fromJson(json, period),
    );
  }

  Future<List<WaterRecord>> waterOn(DateTime date) {
    final water = WaterService(_client);
    return _recordsOn(date, (range, page) => water.list(range, page: page));
  }

  Future<List<SleepRecord>> sleepOn(DateTime date) {
    final sleep = SleepService(_client);
    return _recordsOn(date, (range, page) => sleep.list(range, page: page));
  }

  Future<List<T>> _recordsOn<T extends HabitRecord>(
    DateTime date,
    Future<RecordPage<T>> Function(RecordRange, int) read,
  ) async {
    final token = _token();
    if (token == null) throw invalidRecordData();
    final range = RecordRange(date, date);
    final records = <int, T>{};
    var pageNumber = 1;
    while (true) {
      final page = await read(range, pageNumber);
      if (_token() != token ||
          page.page != pageNumber ||
          page.items.any(
            (item) => item.id <= 0 || recordDay(item.dateTime) != range.start,
          )) {
        throw invalidRecordData();
      }
      for (final item in page.items) {
        if (records.containsKey(item.id)) throw invalidRecordData();
        records[item.id] = item;
      }
      if (pageNumber >= page.totalPages) {
        if (records.length != page.totalItems) throw invalidRecordData();
        return records.values.toList()..sort((a, b) {
          final order = a.dateTime.compareTo(b.dateTime);
          return order == 0 ? a.id.compareTo(b.id) : order;
        });
      }
      pageNumber++;
    }
  }
}
