// =============================================================
//  LOT C — Cache local intelligent à deux niveaux (alternative à Redis sur Android)
//  - Niveau 1 : Cache mémoire LRU avec expiration TTL et taille bornée
//  - Déduplication des requêtes GET identiques simultanées (in-flight)
//  - Compteurs de performance (hits / misses / évictions)
//  - Aucun secret / JWT / autorisation critique n'y est stocké
// =============================================================
import 'dart:collection';

class _CacheEntry {
  final dynamic value;
  final DateTime expiresAt;
  final int approxBytes;

  _CacheEntry({
    required this.value,
    required this.expiresAt,
    required this.approxBytes,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class LocalCacheService {
  LocalCacheService._();
  static final LocalCacheService instance = LocalCacheService._();

  static const int maxEntries = 150;
  final LinkedHashMap<String, _CacheEntry> _memory = LinkedHashMap<String, _CacheEntry>();
  final Map<String, Future<dynamic>> _inFlight = {};

  int hits = 0;
  int misses = 0;
  int evictions = 0;

  int get entryCount => _memory.length;

  /// Lit une entrée non expirée et la déplace en tête LRU.
  T? get<T>(String key) {
    final entry = _memory.remove(key);
    if (entry == null) {
      misses++;
      return null;
    }
    if (entry.isExpired) {
      misses++;
      return null;
    }
    // Réinsertion en fin de LinkedHashMap (MRU)
    _memory[key] = entry;
    hits++;
    return entry.value as T?;
  }

  /// Stocke une valeur avec TTL et éviction LRU si la capacité est atteinte.
  void set(String key, dynamic value, {Duration ttl = const Duration(minutes: 5), int approxBytes = 512}) {
    _memory.remove(key);
    while (_memory.length >= maxEntries) {
      _memory.remove(_memory.keys.first);
      evictions++;
    }
    _memory[key] = _CacheEntry(
      value: value,
      expiresAt: DateTime.now().add(ttl),
      approxBytes: approxBytes,
    );
  }

  /// Exécute [fetcher] une seule fois si plusieurs appelants demandent la même clé simultanément.
  Future<T> getOrFetch<T>(
    String key,
    Future<T> Function() fetcher, {
    Duration ttl = const Duration(minutes: 3),
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = get<T>(key);
      if (cached != null) return cached;
    }

    final ongoing = _inFlight[key];
    if (ongoing != null) {
      return await ongoing as T;
    }

    final future = fetcher();
    _inFlight[key] = future;
    try {
      final result = await future;
      set(key, result, ttl: ttl);
      return result;
    } finally {
      _inFlight.remove(key);
    }
  }

  /// Invalide une clé précise ou toutes les clés commençant par [prefix].
  void invalidatePrefix(String prefix) {
    final keysToRemove = _memory.keys.where((k) => k.startsWith(prefix)).toList();
    for (final k in keysToRemove) {
      _memory.remove(k);
    }
  }

  void invalidate(String key) => _memory.remove(key);

  /// Vide intégralement le cache mémoire (à appeler lors de la déconnexion).
  void clear() {
    _memory.clear();
    _inFlight.clear();
  }

  Map<String, dynamic> stats() {
    final total = hits + misses;
    final approxTotalBytes = _memory.values.fold<int>(0, (sum, e) => sum + e.approxBytes);
    return {
      'entries': _memory.length,
      'hits': hits,
      'misses': misses,
      'evictions': evictions,
      'hit_rate': total == 0 ? 0.0 : (hits / total),
      'approx_bytes': approxTotalBytes,
    };
  }
}
