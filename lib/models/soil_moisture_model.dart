class SoilPredictionRequest {
  final String cropType;
  final String soilType;
  final double temperature;
  final double humidity;
  final double daysSinceWatering;
  final String model;

  SoilPredictionRequest({
    required this.cropType,
    required this.soilType,
    required this.temperature,
    required this.humidity,
    required this.daysSinceWatering,
    this.model = 'xgboost',
  });

  Map<String, dynamic> toJson() => {
        'crop_type': cropType,
        'soil_type': soilType,
        'temperature': temperature,
        'humidity': humidity,
        'days_since_watering': daysSinceWatering,
        'model': model,
        'compare_rf': false,
      };
}

class SoilPredictionResponse {
  final double moisturePct;
  final String badgeEmoji;
  final String badgeLabel;
  final String badgeDescription;
  final String hexColor;
  final String recommendation;
  final String altRecommendation;
  final int nextCheckHours;

  SoilPredictionResponse({
    required this.moisturePct,
    required this.badgeEmoji,
    required this.badgeLabel,
    required this.badgeDescription,
    required this.hexColor,
    required this.recommendation,
    required this.altRecommendation,
    required this.nextCheckHours,
  });

  factory SoilPredictionResponse.fromJson(Map<String, dynamic> json) {
    final badge = (json['badge'] as Map<String, dynamic>?) ?? {};
    return SoilPredictionResponse(
      moisturePct: ((json['moisture_pct'] as num?) ?? 0).toDouble(),
      badgeEmoji: (badge['emoji'] as String?) ?? '',
      badgeLabel: (badge['label'] as String?) ?? (badge['status'] as String?) ?? '',
      badgeDescription: (badge['description'] as String?) ?? '',
      hexColor: (badge['color'] as String?) ?? '#4CAF50',
      recommendation: (json['recommendation'] as String?) ?? '',
      altRecommendation: (json['alt_recommendation'] as String?) ?? '',
      nextCheckHours: ((json['next_check_hours'] as num?) ?? 24).toInt(),
    );
  }
}
