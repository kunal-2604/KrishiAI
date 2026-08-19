import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  final Map<String, Map<String, dynamic>> _memCache = {};

  /// Cache a key-value JSON object in memory & file system
  Future<void> cacheJson(String key, Map<String, dynamic> data) async {
    _memCache[key] = data;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/cache_$key.json');
      await file.writeAsString(jsonEncode(data));
    } catch (_) {
      // Memory fallback if file system access fails
    }
  }

  /// Retrieve cached JSON object from memory or disk
  Future<Map<String, dynamic>?> getCachedJson(String key) async {
    if (_memCache.containsKey(key)) {
      return _memCache[key];
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/cache_$key.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        _memCache[key] = json;
        return json;
      }
    } catch (_) {}
    return null;
  }

  /// Clear cache for a key
  Future<void> clear(String key) async {
    _memCache.remove(key);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/cache_$key.json');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
