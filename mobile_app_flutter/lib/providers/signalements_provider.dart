// =============================================================
//  GESTIONNAIRE RÉACTIF DES SIGNALEMENTS (B3 PAGINATION + TEMPS RÉEL)
//  Pagination incrémentale par pages de 10, déduplication,
//  cache SQLite local et fallback hors-ligne sans données fictives.
// =============================================================
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/signalement.dart';
import '../models/signalement_lifecycle.dart';
import '../config/api_config.dart';
import '../core_20_sur_20/b2_sqlite_db.dart';
import '../services/secure_http/secure_http.dart';

class SignalementsProvider extends ChangeNotifier {
  static const int pageSize = 10;

  final List<Signalement> _items = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _isOfflineMode = false;
  int _currentPage = 1;
  int _total = 0;
  String? _errorMessage;

  // P3.1 — Filtres & tri côté serveur
  String _typeFilter = 'tous';
  String _statusFilter = '';
  String _urgenceFilter = '';
  String _sortBy = 'recent';
  bool _mineOnly = false;

  List<Signalement> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  bool get isOfflineMode => _isOfflineMode;
  int get currentPage => _currentPage;
  int get total => _total;
  String? get errorMessage => _errorMessage;
  String get typeFilter => _typeFilter;
  String get statusFilter => _statusFilter;
  String get urgenceFilter => _urgenceFilter;
  String get sortBy => _sortBy;
  bool get mineOnly => _mineOnly;

  Uri _buildListUri(int page) {
    final params = <String, String>{
      'page': '$page',
      'per_page': '$pageSize',
      'sort': _sortBy,
      if (_typeFilter != 'tous' && _typeFilter.isNotEmpty) 'type': _typeFilter,
      if (_statusFilter.isNotEmpty) 'status': _statusFilter,
      if (_urgenceFilter.isNotEmpty) 'urgence': _urgenceFilter,
      if (_mineOnly) 'mine': '1',
    };
    return Uri.parse('${ApiConfig.baseUrl}/api/signalements')
        .replace(queryParameters: params);
  }

  Future<void> applyFilters({
    String? type,
    String? status,
    String? urgence,
    String? sort,
    bool? mineOnly,
    String? token,
  }) async {
    if (type != null) _typeFilter = type;
    if (status != null) _statusFilter = status;
    if (urgence != null) _urgenceFilter = urgence;
    if (sort != null) _sortBy = sort;
    if (mineOnly != null) _mineOnly = mineOnly;
    await fetchSignalements(token: token);
  }

  /// Chargement initial (page 1, taille 10) ou Pull-to-Refresh
  Future<void> fetchSignalements({String? token}) async {
    _isLoading = true;
    _isLoadingMore = false;
    _currentPage = 1;
    _hasMore = true;
    _isOfflineMode = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final uri = _buildListUri(1);
      final response = await SecureHttp.client.get(uri, headers: headers).timeout(const Duration(seconds: 18));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List list = data['signalements'] ?? [];
        final parsed = list.map((j) => Signalement.fromJson(j as Map<String, dynamic>)).toList();

        _items
          ..clear()
          ..addAll(parsed);
        _total = (data['total'] as num?)?.toInt() ?? parsed.length;
        _currentPage = 1;
        _hasMore = _items.length < _total && parsed.length >= pageSize;
        _isLoading = false;
        _isOfflineMode = false;
        notifyListeners();

        // Mise en cache SQLite locale sans bloquer l'UI
        await B2SqliteDb.cacheServerSignalements(parsed);
      } else {
        _isLoading = false;
        _errorMessage = 'Erreur serveur (${response.statusCode})';
        notifyListeners();
      }
    } catch (_) {
      // Réseau indisponible -> lecture du cache SQLite local (aucune donnée fictive en dur)
      try {
        final localItems = await B2SqliteDb.getAll(page: 1, perPage: 50);
        if (localItems.isNotEmpty) {
          _items
            ..clear()
            ..addAll(localItems);
          _total = localItems.length;
          _hasMore = false;
          _isOfflineMode = true;
          _errorMessage = 'Serveur injoignable : affichage des données locales SQLite.';
        } else {
          _errorMessage = 'Impossible de joindre le serveur. Vérifiez votre connexion réseau.';
        }
      } catch (_) {
        _errorMessage = 'Impossible de joindre le serveur. Vérifiez votre connexion réseau.';
      }
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Chargement progressif de la page suivante lors du défilement (B3)
  Future<void> loadMore({String? token}) async {
    if (_isLoading || _isLoadingMore || !_hasMore || _isOfflineMode) return;

    _isLoadingMore = true;
    notifyListeners();

    final nextPage = _currentPage + 1;

    try {
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final uri = _buildListUri(nextPage);
      final response = await SecureHttp.client.get(uri, headers: headers).timeout(const Duration(seconds: 18));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List list = data['signalements'] ?? [];
        final parsed = list.map((j) => Signalement.fromJson(j as Map<String, dynamic>)).toList();

        // Déduplication par identifiant
        final existingIds = _items.map((e) => e.id).toSet();
        final uniqueNew = parsed.where((e) => !existingIds.contains(e.id)).toList();

        _items.addAll(uniqueNew);
        _total = (data['total'] as num?)?.toInt() ?? _items.length;
        _currentPage = nextPage;
        _hasMore = _items.length < _total && parsed.length >= pageSize;
        _isLoadingMore = false;
        notifyListeners();

        if (uniqueNew.isNotEmpty) {
          await B2SqliteDb.cacheServerSignalements(uniqueNew);
        }
      } else {
        // On conserve les éléments déjà chargés en cas d'erreur de pagination
        _isLoadingMore = false;
        notifyListeners();
      }
    } catch (_) {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// APPARITION EN TEMPS RÉEL : Ajoute immédiatement en tête de liste sans doublon
  void addCreatedSignalement(Signalement newSig) {
    _items.removeWhere((e) => e.id == newSig.id);
    _items.insert(0, newSig);
    _total = _total + 1;
    notifyListeners();
  }

  /// SUPPRESSION EN TEMPS RÉEL (Réservée au créateur)
  Future<bool> deleteSignalement({required String id, required String token}) async {
    try {
      final response = await SecureHttp.client.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/signalements/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        _items.removeWhere((s) => s.id == id);
        if (_total > 0) _total--;
        await B2SqliteDb.delete(id);
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// GESTION RÉACTIVE DE L'UNICITÉ DES RÉACTIONS (A2)
  Future<void> reactToSignalement({
    required String id,
    required String reaction,
    required String token,
  }) async {
    try {
      final response = await SecureHttp.client.post(
        Uri.parse('${ApiConfig.baseUrl}/api/signalements/$id/reactions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'reaction': reaction}),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final idx = _items.indexWhere((s) => s.id == id);
        if (idx != -1) {
          final old = _items[idx];
          final updated = old.copyWith(
            reactionsJaime: (data['reactions_jaime'] as num?)?.toInt(),
            reactionsNaimePas: (data['reactions_naime_pas'] as num?)?.toInt(),
            reactionsInsister: (data['reactions_insister'] as num?)?.toInt(),
            userReaction: data['user_reaction']?.toString(),
            clearUserReaction: data['user_reaction'] == null,
          );
          _items[idx] = updated;
          notifyListeners();
        }
      }
    } catch (_) {
      // Ignorer si hors-ligne
    }
  }

  /// Rafraîchissement ciblé d'un signalement (sans recharger toute la liste)
  Future<Signalement?> fetchSignalementDetail(String id, {String? token}) async {
    try {
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/signalements/$id');
      final response =
          await SecureHttp.client.get(uri, headers: headers).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final updated = Signalement.fromJson(data);
        final idx = _items.indexWhere((s) => s.id == id);
        if (idx != -1) {
          _items[idx] = updated;
        } else {
          _items.insert(0, updated);
        }
        notifyListeners();
        await B2SqliteDb.cacheServerSignalements([updated]);
        return updated;
      }
    } catch (_) {
      // Conserver la version locale si hors-ligne
    }
    return null;
  }

  /// Chargement à la demande de l'historique d'un signalement (P1 — zéro N+1 / zéro polling)
  Future<SignalementHistoryResponse> fetchSignalementHistory(
    String id, {
    String? token,
    String fallbackStatus = SignalementLifecycle.received,
  }) async {
    try {
      final headers = <String, String>{'Accept': 'application/json'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/signalements/$id/history');
      final response =
          await SecureHttp.client.get(uri, headers: headers).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List rawList = data['history'] is List ? data['history'] as List : [];
        final entries = rawList
            .map((e) => SignalementStatusHistoryEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        return SignalementHistoryResponse(
          history: entries,
          currentStatus: SignalementLifecycle.normalize(data['current_status']?.toString()),
          rejectionReason: data['rejection_reason']?.toString(),
          isLegacyWithoutHistory: data['is_legacy_without_history'] == true,
          total: (data['total'] as num?)?.toInt() ?? entries.length,
        );
      }
      if (response.statusCode == 404) {
        return SignalementHistoryResponse(
          history: const [],
          currentStatus: fallbackStatus,
          errorMessage: 'Signalement introuvable sur le serveur.',
          isNotFound: true,
        );
      }
      return SignalementHistoryResponse(
        history: const [],
        currentStatus: fallbackStatus,
        errorMessage: 'Impossible de charger l\'historique (HTTP ${response.statusCode}).',
      );
    } catch (_) {
      return SignalementHistoryResponse(
        history: const [],
        currentStatus: fallbackStatus,
        errorMessage: 'Mode hors ligne : historique temporairement indisponible.',
        isOffline: true,
      );
    }
  }
}
