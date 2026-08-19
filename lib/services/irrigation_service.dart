import '../core/config/app_config.dart';
import '../models/irrigation_prediction_model.dart';
import 'api_client.dart';
import 'cache_service.dart';

class IrrigationService {
  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();

  Future<IrrigationPrediction> predictIrrigationSchedule({
    required double latitude,
    required double longitude,
    required String cropType,
    required String cropStage,
    required String soilType,
  }) async {
    final normalizedCrop = cropType.trim().toLowerCase();
    final normalizedStage = cropStage.trim().toLowerCase();
    String normalizedSoil = soilType.trim().toLowerCase();
    if (normalizedSoil == 'loamy') normalizedSoil = 'loam';
    if (normalizedSoil == 'clayey') normalizedSoil = 'clay';

    final cacheKey = 'cached_irrigation_${normalizedCrop}_$normalizedStage';
    final url = '${AppConfig.irrigationApiUrl}/predict';

    try {
      final json = await _apiClient.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'lat=$latitude&lon=$longitude&crop_type=${Uri.encodeComponent(normalizedCrop)}&crop_stage=${Uri.encodeComponent(normalizedStage)}&soil_type=${Uri.encodeComponent(normalizedSoil)}',
      );
      await _cacheService.cacheJson(cacheKey, json);
      return IrrigationPrediction.fromJson(json);
    } catch (e) {
      final cached = await _cacheService.getCachedJson(cacheKey);
      if (cached != null) {
        return IrrigationPrediction.fromJson(cached);
      }
      rethrow;
    }
  }
}
