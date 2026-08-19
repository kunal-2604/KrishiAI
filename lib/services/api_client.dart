import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/errors/app_exception.dart';

class ApiClient {
  final http.Client _client;
  final Duration timeout;

  ApiClient({http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  Future<Map<String, dynamic>> get(String url, {Map<String, String>? headers, int retries = 2}) async {
    return _requestWithRetry(
      () => _client.get(Uri.parse(url), headers: headers),
      retries: retries,
    );
  }

  Future<Map<String, dynamic>> post(
    String url, {
    Map<String, String>? headers,
    Object? body,
    int retries = 2,
  }) async {
    final reqHeaders = {'Content-Type': 'application/json', ...?headers};
    return _requestWithRetry(
      () => _client.post(
        Uri.parse(url),
        headers: reqHeaders,
        body: body is Map || body is List ? jsonEncode(body) : body,
      ),
      retries: retries,
    );
  }

  Future<Map<String, dynamic>> _requestWithRetry(
    Future<http.Response> Function() requestFn, {
    required int retries,
  }) async {
    int attempt = 0;
    while (attempt <= retries) {
      try {
        attempt++;
        final response = await requestFn().timeout(timeout);
        return _processResponse(response);
      } on SocketException catch (_) {
        if (attempt > retries) throw NetworkException();
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      } on TimeoutException catch (_) {
        if (attempt > retries) throw NetworkException('Request timed out. Please try again.');
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      } catch (e) {
        if (e is AppException) rethrow;
        if (attempt > retries) throw ServerException(e.toString());
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
    throw ServerException('Failed to complete request after retries.');
  }

  Map<String, dynamic> _processResponse(http.Response response) {
    debugPrint('API [${response.statusCode}] — ${response.request?.url}');
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return {};
      final json = jsonDecode(response.body);
      if (json is Map<String, dynamic>) return json;
      return {'data': json};
    } else if (response.statusCode == 401 || response.statusCode == 403) {
      throw AuthException('Unauthorized request (${response.statusCode})');
    } else if (response.statusCode >= 400 && response.statusCode < 500) {
      final detail = (jsonDecode(response.body)['detail'] ?? response.body).toString();
      throw ValidationException(detail);
    } else {
      throw ServerException('Server error (${response.statusCode}): ${response.body}', response.statusCode);
    }
  }
}
