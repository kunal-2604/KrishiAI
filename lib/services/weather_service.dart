import 'dart:convert';
import '../core/config/app_config.dart';
import '../models/weather_model.dart';
import 'api_client.dart';
import 'cache_service.dart';

class WeatherService {
  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();

  /// Fetches current weather for a city with offline caching
  Future<WeatherModel> fetchWeatherByCity(String city) async {
    final cacheKey = 'cached_weather_$city';
    final url = '${AppConfig.openWeatherMapBaseUrl}/weather?q=${Uri.encodeComponent(city)}&units=metric&appid=${AppConfig.openWeatherMapApiKey}';

    try {
      final json = await _apiClient.get(url);
      await _cacheService.cacheJson(cacheKey, json);
      return WeatherModel.fromJson(json);
    } catch (e) {
      final cached = await _cacheService.getCachedJson(cacheKey);
      if (cached != null) {
        return WeatherModel.fromJson(cached);
      }
      rethrow;
    }
  }

  /// Fetches 5-day / 3-hour forecast and aggregates into hourly and daily forecasts
  Future<FullAgriWeatherBundle> fetchFullAgriWeather(String city) async {
    final currentCacheKey = 'cached_weather_$city';
    final forecastCacheKey = 'cached_forecast_$city';
    final forecastUrl = '${AppConfig.openWeatherMapBaseUrl}/forecast?q=${Uri.encodeComponent(city)}&units=metric&appid=${AppConfig.openWeatherMapApiKey}';

    WeatherModel? currentWeather;
    Map<String, dynamic>? forecastJson;

    try {
      currentWeather = await fetchWeatherByCity(city);
    } catch (_) {}

    try {
      forecastJson = await _apiClient.get(forecastUrl);
      await _cacheService.cacheJson(forecastCacheKey, forecastJson);
    } catch (e) {
      forecastJson = await _cacheService.getCachedJson(forecastCacheKey);
    }

    if (forecastJson == null && currentWeather == null) {
      throw Exception('Unable to load weather forecast data. Please check internet connection.');
    }

    final list = (forecastJson?['list'] as List<dynamic>?) ?? [];
    
    // Parse hourly (take up to 12 slots = 36 hours)
    final List<HourlyForecastItem> hourly = list.take(12).map((item) {
      return HourlyForecastItem.fromJson(item as Map<String, dynamic>);
    }).toList();

    // Group items by day for 5-7 day forecast
    final Map<String, List<Map<String, dynamic>>> dailyGroups = {};
    for (var item in list) {
      final dtTxt = (item['dt_txt'] as String?) ?? '';
      if (dtTxt.isNotEmpty) {
        final dateKey = dtTxt.split(' ').first;
        dailyGroups.putIfAbsent(dateKey, () => []).add(item as Map<String, dynamic>);
      }
    }

    final List<DailyForecastItem> daily = [];
    dailyGroups.forEach((dateStr, items) {
      double minTemp = 999.0;
      double maxTemp = -999.0;
      int totalHumidity = 0;
      String icon = '01d';
      String desc = 'Clear';

      for (var it in items) {
        final main = it['main'] as Map<String, dynamic>? ?? {};
        final tempMin = ((main['temp_min'] as num?) ?? 0).toDouble();
        final tempMax = ((main['temp_max'] as num?) ?? 0).toDouble();
        final hum = ((main['humidity'] as num?) ?? 0).toInt();

        if (tempMin < minTemp) minTemp = tempMin;
        if (tempMax > maxTemp) maxTemp = tempMax;
        totalHumidity += hum;

        final weatherArr = (it['weather'] as List<dynamic>?) ?? [];
        if (weatherArr.isNotEmpty) {
          icon = (weatherArr.first['icon'] as String?) ?? icon;
          desc = (weatherArr.first['description'] as String?) ?? desc;
        }
      }

      final parsedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
      daily.add(DailyForecastItem(
        date: parsedDate,
        minTemp: minTemp == 999.0 ? 20.0 : minTemp,
        maxTemp: maxTemp == -999.0 ? 30.0 : maxTemp,
        icon: icon,
        description: desc,
        avgHumidity: items.isEmpty ? 50 : (totalHumidity ~/ items.length),
      ));
    });

    // Fallback current weather if standalone call failed but forecast succeeded
    if (currentWeather == null) {
      if (hourly.isNotEmpty) {
        final firstH = hourly.first;
        currentWeather = WeatherModel(
          cityName: city,
          country: '',
          temperature: firstH.temperature,
          tempMin: daily.isNotEmpty ? daily.first.minTemp : firstH.temperature,
          tempMax: daily.isNotEmpty ? daily.first.maxTemp : firstH.temperature,
          humidity: firstH.humidity,
          windSpeed: firstH.windSpeed,
          pressure: 1013,
          mainCondition: firstH.description,
          description: firstH.description,
          icon: firstH.icon,
        );
      } else {
        throw Exception('Failed to construct weather data.');
      }
    }

    return FullAgriWeatherBundle(
      current: currentWeather,
      hourly: hourly,
      daily: daily,
    );
  }
}
