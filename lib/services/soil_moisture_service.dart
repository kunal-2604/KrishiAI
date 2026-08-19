import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import '../models/soil_moisture_model.dart';

class SoilMoistureService {
  Future<SoilPredictionResponse> predictSoilMoisture(SoilPredictionRequest request) async {
    final url = Uri.parse('${AppConfig.soilMoistureApiUrl}/predict');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(request.toJson()),
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return SoilPredictionResponse.fromJson(json);
    } else {
      final errorDetail = (jsonDecode(response.body)['detail'] ?? response.body).toString();
      throw Exception('API error (${response.statusCode}): $errorDetail');
    }
  }
}
