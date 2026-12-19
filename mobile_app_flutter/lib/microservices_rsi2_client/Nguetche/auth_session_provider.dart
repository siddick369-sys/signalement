// =============================================================
//  07_NGUETCHE + RSI 3 — Gestion sécurisée et persistante du JWT
//  Stockage Android Keystore via flutter_secure_storage
// =============================================================
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/secure_http/secure_http.dart';
import '../../services/secure_session_storage.dart';

class AuthSessionProvider extends ChangeNotifier {
  AuthSessionProvider({
    SecureSessionStorage? storage,
    http.Client Function()? clientFactory,
  })  : _storage = storage ?? SecureSessionStorage(),
        _clientFactory = clientFactory ?? (() => SecureHttp.client);

  final SecureSessionStorage _storage;
  final http.Client Function() _clientFactory;

  String? _token;
  String? _username;
  String? _userId;
  String? _jti;
  String _role = 'citizen';
  DateTime? _expiresAt;

  bool _isRestoring = false;
  bool _serverUnreachable = false;
  String? _storageError;
  Future<void>? _restoreFuture;

  bool get isAuthenticated => _token != null && !isExpired;
  String? get token => _token;
  String? get username => _username;
  String? get userId => _userId;
  String? get jti => _jti;
  String get role => _role;
  bool get isAdmin => isAuthenticated && _role == 'admin';
  bool get isModeratorOrAdmin =>
      isAuthenticated && (_role == 'admin' || _role == 'moderator');
  DateTime? get expiresAt => _expiresAt;

  bool get isRestoring => _isRestoring;
  bool get serverUnreachable => _serverUnreachable;
  String? get storageError => _storageError;

  bool get isExpired {
    if (_expiresAt == null) return true;
    return DateTime.now().isAfter(_expiresAt!);
  }

  Duration get timeRemaining {
    if (_expiresAt == null) return Duration.zero;
    final r = _expiresAt!.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  /// Sauvegarde le JWT dans le stockage sécurisé avant d'activer la session.
  /// Retourne false si la sauvegarde sécurisée échoue.
  Future<bool> storeToken({
    required String token,
    required String username,
    required String jti,
    required int expiresIn,
    String? userId,
  }) async {
    final expiresAt = DateTime.now().add(Duration(seconds: expiresIn));
    try {
      await _storage.saveToken(
        token: token,
        username: username,
        jti: jti,
        expiresAt: expiresAt,
        userId: userId,
      );
      _token = token;
      _username = username;
      _userId = userId;
      _jti = jti;
      _expiresAt = expiresAt;
      _storageError = null;
      _serverUnreachable = false;
      notifyListeners();
      return true;
    } catch (_) {
      _clearMemory();
      _storageError =
          'Impossible de sauvegarder la session de manière sécurisée.';
      notifyListeners();
      return false;
    }
  }

  /// Restaure la session au démarrage de l'application en validant le JWT via HTTPS /auth/me.
  Future<void> restoreSession() {
    _restoreFuture ??= _performRestore().whenComplete(() {
      _restoreFuture = null;
    });
    return _restoreFuture!;
  }

  Future<void> _performRestore() async {
    _isRestoring = true;
    _serverUnreachable = false;
    _storageError = null;
    notifyListeners();

    StoredSession? stored;
    try {
      stored = await _storage.readSession();
    } catch (_) {
      _clearMemory();
      _storageError = 'Erreur de lecture du stockage sécurisé.';
      _isRestoring = false;
      notifyListeners();
      return;
    }

    if (stored == null) {
      _clearMemory();
      _isRestoring = false;
      notifyListeners();
      return;
    }

    try {
      final response = await _clientFactory()
          .get(
            Uri.parse('${ApiConfig.baseUrl}/auth/me'),
            headers: {
              'Authorization': 'Bearer ${stored.token}',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 18));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _token = stored.token;
        _username = (data['username'] as String?) ?? stored.username;
        _userId = data['user_id']?.toString() ?? stored.userId;
        _role = (data['role']?.toString() ?? 'citizen').toLowerCase();
        _jti = stored.jti;
        _expiresAt = stored.expiresAt;
        _serverUnreachable = false;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _storage.deleteToken();
        _clearMemory();
        _serverUnreachable = false;
      } else {
        // Erreur serveur 5xx : ne pas supprimer le JWT automatiquement
        _clearMemory();
        _serverUnreachable = true;
      }
    } catch (_) {
      // Serveur inaccessible / erreur réseau : conserver le JWT en stockage sécurisé
      _clearMemory();
      _serverUnreachable = true;
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  void _clearMemory() {
    _token = null;
    _username = null;
    _userId = null;
    _jti = null;
    _role = 'citizen';
    _expiresAt = null;
  }

  /// Rafraîchit le rôle autoritatif depuis GET /auth/me après connexion.
  Future<void> refreshRole() async {
    if (_token == null || _token!.isEmpty) return;
    try {
      final response = await _clientFactory()
          .get(
            Uri.parse('${ApiConfig.baseUrl}/auth/me'),
            headers: {
              'Authorization': 'Bearer $_token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _role = (data['role']?.toString() ?? 'citizen').toLowerCase();
        notifyListeners();
      }
    } catch (_) {
      // Conserve le rôle local 'citizen' par défaut en cas d'erreur réseau
    }
  }

  /// Révoque côté serveur (si joignable), supprime du stockage sécurisé et purge la RAM.
  Future<void> logout(
    BuildContext? context, {
    bool revokeOnServer = true,
  }) async {
    String? activeToken = _token;
    if (activeToken == null) {
      try {
        activeToken = await _storage.readToken();
      } catch (_) {}
    }

    if (revokeOnServer && activeToken != null && activeToken.isNotEmpty) {
      try {
        await _clientFactory()
            .post(
              Uri.parse('${ApiConfig.baseUrl}/auth/logout'),
              headers: {
                'Authorization': 'Bearer $activeToken',
                'Content-Type': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Réseau indisponible : on garantit quand même la suppression locale
      }
    }

    try {
      await _storage.deleteToken();
    } catch (_) {
      _storageError = 'Erreur lors de la suppression du stockage sécurisé.';
    }

    _clearMemory();
    _serverUnreachable = false;
    notifyListeners();

    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '✅ Déconnexion effectuée — Jeton révoqué et supprimé du stockage sécurisé'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  String get tokenPreview {
    if (_token == null) return 'Aucun jeton en mémoire';
    return 'Session active (JWT chiffré — non affiché)';
  }
}
