import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

class ServerWarmupService {
  static final ServerWarmupService _instance = ServerWarmupService._internal();
  factory ServerWarmupService() => _instance;
  ServerWarmupService._internal();

  bool _hasWarmedUp = false;

  /// List of Render base endpoints to warm up
  List<String> get _endpoints => [
    AppConfig.soilMoistureApiUrl,
    AppConfig.irrigationApiUrl,
    AppConfig.plantDiagnosisApiUrl,
  ];

  /// Asynchronously triggers a lightweight GET request to all Render services in parallel.
  /// This wakes up free-tier instances that have spun down, so user actions are instant.
  Future<void> warmupAllServers({bool force = false}) async {
    if (_hasWarmedUp && !force) return;
    _hasWarmedUp = true;

    debugPrint("🚀 [WarmupService] Initializing background warmup for Render APIs...");

    final futures = _endpoints.map((baseUrl) => _pingServer(baseUrl));
    await Future.wait(futures);

    debugPrint("✅ [WarmupService] All backend servers pinged.");
  }

  Future<void> _pingServer(String baseUrl) async {
    try {
      final uri = Uri.parse(baseUrl);
      final response = await http.get(uri).timeout(const Duration(seconds: 40));
      debugPrint("📡 [WarmupService] $baseUrl responded with status: ${response.statusCode}");
    } catch (e) {
      // Warmup ping can timeout or return error code while server boots, but the request still wakes Render
      debugPrint("📡 [WarmupService] Ping sent to $baseUrl (booting: $e)");
    }
  }
}
