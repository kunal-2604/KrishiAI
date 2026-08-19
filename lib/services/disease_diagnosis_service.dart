import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:http_parser/http_parser.dart';
import '../core/config/app_config.dart';

class DiseaseDiagnosisService {
  Future<String> predictPlantDisease(File imageFile, String cropName) async {
    final url = Uri.parse('${AppConfig.plantDiagnosisApiUrl}/predict-file');

    final mimeType = lookupMimeType(imageFile.path) ?? 'image/jpeg';
    final request = http.MultipartRequest('POST', url)
      ..fields['crop_name'] = cropName.toLowerCase()
      ..files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType.parse(mimeType),
      ));

    final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return response.body;
    } else {
      throw Exception('Diagnosis failed (${response.statusCode}): ${response.body}');
    }
  }
}
