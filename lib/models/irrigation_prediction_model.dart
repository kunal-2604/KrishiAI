class IrrigationPrediction {
  final double predictedWaterMmD;
  final String status;
  final String recommendation;
  final double evapotranspirationEto;
  final String cropStage;
  final String soilType;

  IrrigationPrediction({
    required this.predictedWaterMmD,
    required this.status,
    required this.recommendation,
    required this.evapotranspirationEto,
    required this.cropStage,
    required this.soilType,
  });

  factory IrrigationPrediction.fromJson(Map<String, dynamic> json) {
    return IrrigationPrediction(
      predictedWaterMmD: ((json['predicted_water_mm_d'] ?? json['water_requirement_mm'] ?? 0.0) as num).toDouble(),
      status: (json['status'] as String?) ?? 'Optimal',
      recommendation: (json['recommendation'] as String?) ?? 'No immediate irrigation required.',
      evapotranspirationEto: ((json['evapotranspiration_eto'] ?? json['eto'] ?? 0.0) as num).toDouble(),
      cropStage: (json['crop_stage'] as String?) ?? '',
      soilType: (json['soil_type'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'predicted_water_mm_d': predictedWaterMmD,
        'status': status,
        'recommendation': recommendation,
        'evapotranspiration_eto': evapotranspirationEto,
        'crop_stage': cropStage,
        'soil_type': soilType,
      };
}
