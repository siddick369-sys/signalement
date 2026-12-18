// =============================================================
//  CONFIGURATION CENTRALISÉE DE L'URL ET DU MODE RÉSEAU (API CONFIG)
//  Priorité 1 (Production Cloud Render) : --dart-define=API_BASE_URL=https://...
//  Priorité 2 (Développement local) :
//    - local_http   : http://<serverIp>:5000 (Android) / http://localhost:5000 (Web/Desktop)
//    - secure_https : https://<serverIp>:5000 (Android) / https://localhost:5000 (Web/Desktop)
// =============================================================
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppNetworkMode {
  localHttp,
  secureHttps,
}

class ApiConfig {
  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String _envNetworkMode = String.fromEnvironment(
    'APP_NETWORK_MODE',
    defaultValue: 'secure_https',
  );

  static const String _savedIpKey = 'cfg_server_ip';
  static const FlutterSecureStorage _prefs = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static AppNetworkMode? _overrideForTest;
  static String? _overrideApiBaseUrlForTest;

  @visibleForTesting
  static void setNetworkModeForTest(AppNetworkMode? mode) {
    _overrideForTest = mode;
  }

  @visibleForTesting
  static void setApiBaseUrlForTest(String? url) {
    _overrideApiBaseUrlForTest = url;
  }

  static String get _configuredProductionUrl {
    final raw = (_overrideApiBaseUrlForTest ?? _envApiBaseUrl).trim();
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  /// Vrai lorsqu'une URL publique cloud (ex: Render HTTPS) est injectée au build
  static bool get isProductionOnline => _configuredProductionUrl.isNotEmpty;

  static AppNetworkMode get networkMode {
    if (_overrideForTest != null) return _overrideForTest!;
    return _envNetworkMode.trim().toLowerCase() == 'local_http'
        ? AppNetworkMode.localHttp
        : AppNetworkMode.secureHttps;
  }

  static bool get isLocalHttp => !isProductionOnline && networkMode == AppNetworkMode.localHttp;
  static bool get isSecureHttps => isProductionOnline || networkMode == AppNetworkMode.secureHttps;
  static String get scheme => isLocalHttp ? 'http' : 'https';
  static String get modeName =>
      isProductionOnline ? 'production_https' : (isLocalHttp ? 'local_http' : 'secure_https');

  /// Adresse IP du PC en développement local uniquement
  static String serverIp = '192.168.1.235';

  static Future<void> loadSavedServerIp() async {
    if (isProductionOnline) return;
    try {
      final saved = await _prefs.read(key: _savedIpKey);
      if (saved != null && saved.trim().isNotEmpty) {
        serverIp = saved.trim();
      }
    } catch (_) {}
  }

  static Future<void> setServerIp(String ip) async {
    if (isProductionOnline) return;
    final cleaned = ip.trim();
    if (cleaned.isEmpty) return;
    serverIp = cleaned;
    try {
      await _prefs.write(key: _savedIpKey, value: cleaned);
    } catch (_) {}
  }

  /// Retourne l'URL centrale de l'API (jamais localhost/IP LAN lorsque API_BASE_URL est défini)
  static String get baseUrl {
    if (isProductionOnline) return _configuredProductionUrl;
    if (kIsWeb) return '$scheme://localhost:5000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return '$scheme://$serverIp:5000';
    }
    return '$scheme://localhost:5000';
  }
}
