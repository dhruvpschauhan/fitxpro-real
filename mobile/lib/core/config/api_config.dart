import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _prefKey = 'fitxpro_api_base_url';

  /// Default points to the FitX Pro Render backend.
  /// Can be overridden at build time with --dart-define=API_BASE_URL=...
  /// or at runtime from the Server Settings modal.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fitxpro-real-backend.onrender.com/api/v1',
  );

  static String normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultBaseUrl;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'https://$trimmed';
    }
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (!trimmed.endsWith('/api/v1')) {
      trimmed = '$trimmed/api/v1';
    }
    return trimmed;
  }

  static Future<String> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved == null || saved.trim().isEmpty) {
      return defaultBaseUrl;
    }
    return saved;
  }

  static Future<String> saveBaseUrl(String url) async {
    final normalized = normalizeBaseUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, normalized);
    return normalized;
  }

  static Future<String> resetBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
    return defaultBaseUrl;
  }
}

class ApiBaseUrlNotifier extends Notifier<String> {
  @override
  String build() => ApiConfig.defaultBaseUrl;

  void setUrl(String url) {
    state = url;
  }

  Future<void> init() async {
    state = await ApiConfig.loadBaseUrl();
  }

  Future<String> updateAndPersist(String rawUrl) async {
    final saved = await ApiConfig.saveBaseUrl(rawUrl);
    state = saved;
    return saved;
  }

  Future<String> resetToDefault() async {
    final def = await ApiConfig.resetBaseUrl();
    state = def;
    return def;
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);
