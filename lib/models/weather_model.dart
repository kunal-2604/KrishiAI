import 'package:intl/intl.dart';

class WeatherModel {
  final String cityName;
  final String country;
  final double temperature;
  final double tempMin;
  final double tempMax;
  final int humidity;
  final double windSpeed;
  final int pressure;
  final int clouds;
  final String mainCondition;
  final String description;
  final String icon;
  final DateTime? dateTime;

  WeatherModel({
    required this.cityName,
    required this.country,
    required this.temperature,
    required this.tempMin,
    required this.tempMax,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    this.clouds = 0,
    required this.mainCondition,
    required this.description,
    required this.icon,
    this.dateTime,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>? ?? {};
    final weatherList = (json['weather'] as List<dynamic>?) ?? [];
    final weatherFirst = weatherList.isNotEmpty ? weatherList.first as Map<String, dynamic> : {};
    final wind = json['wind'] as Map<String, dynamic>? ?? {};
    final sys = json['sys'] as Map<String, dynamic>? ?? {};
    final cloudsMap = json['clouds'] as Map<String, dynamic>? ?? {};

    DateTime? dt;
    if (json['dt'] != null) {
      dt = DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000);
    }

    return WeatherModel(
      cityName: (json['name'] as String?) ?? '',
      country: (sys['country'] as String?) ?? '',
      temperature: ((main['temp'] as num?) ?? 0).toDouble(),
      tempMin: ((main['temp_min'] as num?) ?? 0).toDouble(),
      tempMax: ((main['temp_max'] as num?) ?? 0).toDouble(),
      humidity: ((main['humidity'] as num?) ?? 0).toInt(),
      windSpeed: ((wind['speed'] as num?) ?? 0).toDouble(),
      pressure: ((main['pressure'] as num?) ?? 0).toInt(),
      clouds: ((cloudsMap['all'] as num?) ?? 0).toInt(),
      mainCondition: (weatherFirst['main'] as String?) ?? 'Clear',
      description: (weatherFirst['description'] as String?) ?? '',
      icon: (weatherFirst['icon'] as String?) ?? '01d',
      dateTime: dt,
    );
  }
}

class HourlyForecastItem {
  final DateTime dateTime;
  final double temperature;
  final String icon;
  final String description;
  final int humidity;
  final double windSpeed;

  HourlyForecastItem({
    required this.dateTime,
    required this.temperature,
    required this.icon,
    required this.description,
    required this.humidity,
    required this.windSpeed,
  });

  factory HourlyForecastItem.fromJson(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>? ?? {};
    final weatherList = (json['weather'] as List<dynamic>?) ?? [];
    final weatherFirst = weatherList.isNotEmpty ? weatherList.first as Map<String, dynamic> : {};
    final wind = json['wind'] as Map<String, dynamic>? ?? {};
    final dt = DateTime.fromMillisecondsSinceEpoch(((json['dt'] as num?) ?? 0).toInt() * 1000);

    return HourlyForecastItem(
      dateTime: dt,
      temperature: ((main['temp'] as num?) ?? 0).toDouble(),
      icon: (weatherFirst['icon'] as String?) ?? '01d',
      description: (weatherFirst['description'] as String?) ?? '',
      humidity: ((main['humidity'] as num?) ?? 0).toInt(),
      windSpeed: ((wind['speed'] as num?) ?? 0).toDouble(),
    );
  }

  String get formattedHour => DateFormat('h a').format(dateTime);
}

class DailyForecastItem {
  final DateTime date;
  final double minTemp;
  final double maxTemp;
  final String icon;
  final String description;
  final int avgHumidity;

  DailyForecastItem({
    required this.date,
    required this.minTemp,
    required this.maxTemp,
    required this.icon,
    required this.description,
    required this.avgHumidity,
  });

  String get dayName {
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return 'Today';
    }
    return DateFormat('EEE').format(date);
  }

  String get formattedDate => DateFormat('MMM d').format(date);
}

class FullAgriWeatherBundle {
  final WeatherModel current;
  final List<HourlyForecastItem> hourly;
  final List<DailyForecastItem> daily;

  FullAgriWeatherBundle({
    required this.current,
    required this.hourly,
    required this.daily,
  });
}
