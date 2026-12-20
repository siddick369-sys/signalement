// =============================================================
//  LOT B — Gestion du thème (Clair / Sombre / Système)
//  Persistance locale via flutter_secure_storage
// =============================================================
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeProvider extends ChangeNotifier {
  static const String _storageKey = 'app_theme_mode';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> loadSavedTheme() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      switch (raw) {
        case 'light':
          _themeMode = ThemeMode.light;
          break;
        case 'dark':
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }
      notifyListeners();
    } catch (_) {
      // Conservation silencieuse du mode système en cas d'erreur de stockage
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final value = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await _storage.write(key: _storageKey, value: value);
    } catch (_) {}
  }

  String get currentLabel => switch (_themeMode) {
        ThemeMode.light => 'Clair',
        ThemeMode.dark => 'Sombre',
        ThemeMode.system => 'Système',
      };
}
