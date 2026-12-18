import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction clé/valeur sécurisée (injectable pour les tests unitaires).
abstract class SecureKeyValueStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

/// Implémentation production adossée à FlutterSecureStorage (Android Keystore / EncryptedSharedPreferences).
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Données de session restaurées depuis le stockage sécurisé.
class StoredSession {
  const StoredSession({
    required this.token,
    required this.username,
    required this.jti,
    required this.expiresAt,
    this.userId,
  });

  final String token;
  final String username;
  final String jti;
  final DateTime expiresAt;
  final String? userId;
}

/// Service dédié à la persistance sécurisée du JWT (RSI 3).
/// Ne journalise jamais la valeur du JWT.
class SecureSessionStorage {
  SecureSessionStorage({SecureKeyValueStore? store})
      : _store = store ?? FlutterSecureKeyValueStore();

  final SecureKeyValueStore _store;

  static const String _keyToken = 'rsi3_jwt_token';
  static const String _keyUsername = 'rsi3_jwt_username';
  static const String _keyUserId = 'rsi3_jwt_user_id';
  static const String _keyJti = 'rsi3_jwt_jti';
  static const String _keyExpiresAt = 'rsi3_jwt_expires_at';

  /// Sauvegarde le JWT et les métadonnées de session.
  /// Lève une exception si le stockage sécurisé échoue.
  Future<void> saveToken({
    required String token,
    required String username,
    required String jti,
    required DateTime expiresAt,
    String? userId,
  }) async {
    await _store.write(_keyToken, token);
    await _store.write(_keyUsername, username);
    await _store.write(_keyJti, jti);
    await _store.write(_keyExpiresAt, expiresAt.toUtc().toIso8601String());
    if (userId != null && userId.isNotEmpty) {
      await _store.write(_keyUserId, userId);
    } else {
      await _store.delete(_keyUserId);
    }
  }

  /// Lit uniquement le JWT brut depuis le stockage sécurisé.
  Future<String?> readToken() async {
    final token = await _store.read(_keyToken);
    if (token == null || token.isEmpty) return null;
    return token;
  }

  /// Lit l'ensemble des informations de session sauvegardées.
  Future<StoredSession?> readSession() async {
    final token = await readToken();
    if (token == null) return null;

    final username = await _store.read(_keyUsername) ?? '';
    final jti = await _store.read(_keyJti) ?? '';
    final userId = await _store.read(_keyUserId);
    final rawExpires = await _store.read(_keyExpiresAt);

    DateTime expiresAt;
    if (rawExpires != null && rawExpires.isNotEmpty) {
      expiresAt = DateTime.tryParse(rawExpires)?.toLocal() ??
          DateTime.now().add(const Duration(hours: 1));
    } else {
      expiresAt = DateTime.now().add(const Duration(hours: 1));
    }

    return StoredSession(
      token: token,
      username: username,
      jti: jti,
      expiresAt: expiresAt,
      userId: userId,
    );
  }

  /// Supprime définitivement le JWT et toutes les métadonnées associées.
  Future<void> deleteToken() async {
    await _store.delete(_keyToken);
    await _store.delete(_keyUsername);
    await _store.delete(_keyUserId);
    await _store.delete(_keyJti);
    await _store.delete(_keyExpiresAt);
  }
}
