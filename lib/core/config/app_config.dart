enum Environment { dev, staging, prod }

class AppConfig {
  static Environment environment = Environment.dev;

  // ── Base URLs ─────────────────────────────────────────────────────────────
  static String get soilMoistureApiUrl {
    switch (environment) {
      case Environment.dev:
      case Environment.staging:
      case Environment.prod:
        return 'RENDER_SERVICE';
    }
  }

  static String get irrigationApiUrl {
    switch (environment) {
      case Environment.dev:
      case Environment.staging:
      case Environment.prod:
        return 'RENDER_SERVICE';
    }
  }

  static String get plantDiagnosisApiUrl {
    switch (environment) {
      case Environment.dev:
      case Environment.staging:
      case Environment.prod:
        return 'RENDER_SERVICE';
    }
  }

  static const String openWeatherMapApiKey = 'YOUR_API_KEY';
  static const String openWeatherMapBaseUrl = 'https://api.openweathermap.org/data/2.5';
}
