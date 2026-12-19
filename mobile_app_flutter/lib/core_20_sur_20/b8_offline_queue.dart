// =============================================================
//  B8 — File d'attente hors-ligne + synchronisation réseau
//  Vérifie la joignabilité réelle du backend, évite la concurrence,
//  uploade les photos locales puis envoie avec clé d'idempotence.
// =============================================================
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../services/secure_http/secure_http.dart';
import 'b2_sqlite_db.dart';

class B8OfflineQueue {
  static Timer? _syncTimer;
  static bool _isSyncing = false;

  static bool get isSyncing => _isSyncing;

  /// Vérifie si le backend est réellement joignable (pas uniquement le Wi-Fi OS)
  static Future<bool> isBackendReachable() async {
    try {
      final resp = await SecureHttp.client
          .get(Uri.parse('${ApiConfig.baseUrl}/health'))
          .timeout(const Duration(seconds: 8));
      return resp.statusCode >= 200 && resp.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  /// Ajoute un signalement à la file d'attente locale (is_synced = 0)
  static Future<void> enqueue(Map<String, dynamic> signalement) async {
    final copy = Map<String, dynamic>.from(signalement);
    if ((copy['id'] ?? '').toString().isEmpty) {
      copy['id'] = 'offline-${DateTime.now().microsecondsSinceEpoch}';
    }
    if ((copy['date_creation'] ?? '').toString().isEmpty) {
      copy['date_creation'] = DateTime.now().toUtc().toIso8601String();
    }
    copy['is_synced'] = 0;
    copy['last_error'] = null;
    await B2SqliteDb.insert(copy);
    debugPrint('[B8 Offline] Signalement ajouté à la file hors-ligne: ${copy['id']}');
  }

  /// Synchronise automatiquement les signalements en attente
  static Future<SyncResult> syncPending(
    String? token, {
    VoidCallback? onSynced,
  }) async {
    if (_isSyncing) {
      return SyncResult(synced: 0, failed: 0, skippedReason: 'Synchronisation déjà en cours');
    }

    final pending = await B2SqliteDb.getPendingSync();
    if (pending.isEmpty) {
      return SyncResult(synced: 0, failed: 0);
    }

    if (token == null || token.isEmpty) {
      return SyncResult(
        synced: 0,
        failed: pending.length,
        skippedReason: 'Connexion requise pour synchroniser',
      );
    }

    final reachable = await isBackendReachable();
    if (!reachable) {
      return SyncResult(
        synced: 0,
        failed: pending.length,
        skippedReason: 'Serveur backend injoignable',
      );
    }

    _isSyncing = true;
    int synced = 0;
    int failed = 0;

    try {
      for (final item in pending) {
        final String sid = item['id'].toString();
        try {
          // 1. Si des photos Base64 sont en attente, tenter d'abord /api/upload
          List<String> photoList = [];
          if (item['photos'] is List) {
            photoList = (item['photos'] as List).map((e) => e.toString()).toList();
          } else if (item['photo_url'] != null && item['photo_url'].toString().isNotEmpty) {
            photoList = [item['photo_url'].toString()];
          }

          final hasLocalDataUri = photoList.any((p) => p.startsWith('data:image'));
          if (hasLocalDataUri) {
            try {
              final upResp = await SecureHttp.client
                  .post(
                    Uri.parse('${ApiConfig.baseUrl}/api/upload'),
                    headers: {
                      'Content-Type': 'application/json',
                      'Authorization': 'Bearer $token',
                    },
                    body: jsonEncode({'photos': photoList}),
                  )
                  .timeout(const Duration(seconds: 15));
              if (upResp.statusCode == 200) {
                final upJson = jsonDecode(upResp.body) as Map<String, dynamic>;
                final urls = (upJson['urls'] as List?)?.map((e) => e.toString()).toList() ?? [];
                if (urls.isNotEmpty) {
                  photoList = urls;
                }
              }
            } catch (_) {
              // On conserve les photos Base64 en fallback si upload échoue
            }
          }

          final payload = {
            'id': sid, // Clé d'idempotence côté serveur
            'type': item['type'] ?? 'autre',
            'titre': item['titre'] ?? '',
            'description': item['description'] ?? '',
            'latitude': item['latitude'] ?? 7.32765,
            'longitude': item['longitude'] ?? 13.58472,
            'urgence': item['urgence'] ?? 'faible',
            'photo_url': photoList.isNotEmpty ? photoList.first : '',
            'photos': photoList,
          };

          final response = await SecureHttp.client
              .post(
                Uri.parse('${ApiConfig.baseUrl}/api/signalements'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer $token',
                },
                body: jsonEncode(payload),
              )
              .timeout(const Duration(seconds: 10));

          if (response.statusCode == 201 || response.statusCode == 200) {
            String? serverStatus;
            try {
              final respJson = jsonDecode(response.body) as Map<String, dynamic>;
              final sigObj = respJson['signalement'];
              if (sigObj is Map<String, dynamic> && sigObj['statut'] != null) {
                serverStatus = sigObj['statut'].toString();
              }
            } catch (_) {}
            await B2SqliteDb.markSynced(sid, serverStatus: serverStatus);
            synced++;
          } else {
            String errMsg = 'HTTP ${response.statusCode}';
            try {
              final errJson = jsonDecode(response.body) as Map<String, dynamic>;
              if (errJson['error'] != null) errMsg = '${response.statusCode}: ${errJson['error']}';
            } catch (_) {}
            await B2SqliteDb.markFailed(sid, errMsg);
            failed++;
          }
        } catch (e) {
          await B2SqliteDb.markFailed(sid, 'Erreur réseau: $e');
          failed++;
        }
      }
    } finally {
      _isSyncing = false;
    }

    if (synced > 0) {
      onSynced?.call();
    }
    return SyncResult(synced: synced, failed: failed);
  }

  /// Lance la synchronisation automatique toutes les 30 secondes
  static void startAutoSync(
    String? Function() tokenProvider, {
    VoidCallback? onSynced,
  }) {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final token = tokenProvider();
      if (token != null && token.isNotEmpty) {
        syncPending(token, onSynced: onSynced);
      }
    });
  }

  static void stopAutoSync() {
    _syncTimer?.cancel();
    _syncTimer = null;
  }
}

class SyncResult {
  final int synced;
  final int failed;
  final String? skippedReason;

  SyncResult({
    required this.synced,
    required this.failed,
    this.skippedReason,
  });

  String get summary {
    if (skippedReason != null && synced == 0) {
      return '$skippedReason ($failed en attente)';
    }
    return '$synced synchronisé(s), $failed en échec';
  }
}
