// =============================================================
//  B2 — Base de données SQLite locale
//  Table signalements + CRUD + migration v2 + index
//  Compatible mobile (sqflite) avec fallback mémoire sur Web
// =============================================================
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/signalement.dart';

class B2SqliteDb {
  static Database? _db;
  static final List<Map<String, dynamic>> _webFallbackStore = [];
  @visibleForTesting
  static bool useMemoryFallback = kIsWeb;

  static Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'signalements.db');
    return openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE signalements (
            id TEXT PRIMARY KEY,
            type TEXT,
            titre TEXT,
            description TEXT,
            photo_url TEXT,
            photos TEXT DEFAULT '[]',
            latitude REAL,
            longitude REAL,
            statut TEXT DEFAULT 'RECEIVED',
            date_creation TEXT,
            updated_at TEXT,
            rejection_reason TEXT,
            user_id TEXT DEFAULT '',
            urgence TEXT DEFAULT 'faible',
            service_competent TEXT DEFAULT 'Mairie',
            reactions_jaime INTEGER DEFAULT 0,
            reactions_naime_pas INTEGER DEFAULT 0,
            reactions_insister INTEGER DEFAULT 0,
            is_synced INTEGER DEFAULT 0,
            last_error TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_type ON signalements(type)');
        await db.execute('CREATE INDEX idx_synced ON signalements(is_synced)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (final stmt in [
            "ALTER TABLE signalements ADD COLUMN photos TEXT DEFAULT '[]'",
            "ALTER TABLE signalements ADD COLUMN user_id TEXT DEFAULT ''",
            "ALTER TABLE signalements ADD COLUMN last_error TEXT",
          ]) {
            try {
              await db.execute(stmt);
            } catch (_) {
              // Colonne déjà présente
            }
          }
        }
        if (oldVersion < 3) {
          for (final stmt in [
            "ALTER TABLE signalements ADD COLUMN updated_at TEXT",
            "ALTER TABLE signalements ADD COLUMN rejection_reason TEXT",
          ]) {
            try {
              await db.execute(stmt);
            } catch (_) {
              // Colonne déjà présente
            }
          }
        }
      },
    );
  }

  static Map<String, dynamic> _normalizeForDb(Map<String, dynamic> raw) {
    final row = Map<String, dynamic>.from(raw);
    if (row['photos'] is List) {
      row['photos'] = jsonEncode(row['photos']);
    } else if (row['photos'] == null) {
      row['photos'] = '[]';
    }
    row.remove('user_reaction');
    return row;
  }

  static Map<String, dynamic> _normalizeFromDb(Map<String, dynamic> raw) {
    final row = Map<String, dynamic>.from(raw);
    final photosRaw = row['photos'];
    if (photosRaw is String && photosRaw.isNotEmpty) {
      try {
        row['photos'] = jsonDecode(photosRaw);
      } catch (_) {
        row['photos'] = <String>[];
      }
    }
    return row;
  }

  static Future<void> insert(Map<String, dynamic> signalement) async {
    final row = _normalizeForDb(signalement);
    if (useMemoryFallback) {
      _webFallbackStore.removeWhere((e) => e['id'] == row['id']);
      _webFallbackStore.insert(0, row);
      return;
    }
    final db = await database;
    await db.insert('signalements', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> cacheServerSignalements(List<Signalement> items) async {
    for (final s in items) {
      final map = s.toJson();
      map['is_synced'] = 1;
      await insert(map);
    }
  }

  static Future<List<Signalement>> getAll({int page = 1, int perPage = 10}) async {
    if (useMemoryFallback) {
      final start = (page - 1) * perPage;
      if (start >= _webFallbackStore.length) return [];
      final end = (start + perPage).clamp(0, _webFallbackStore.length);
      return _webFallbackStore
          .sublist(start, end)
          .map((r) => Signalement.fromJson(_normalizeFromDb(r)))
          .toList();
    }
    final db = await database;
    final offset = (page - 1) * perPage;
    final rows = await db.query(
      'signalements',
      orderBy: 'date_creation DESC',
      limit: perPage,
      offset: offset,
    );
    return rows.map((r) => Signalement.fromJson(_normalizeFromDb(r))).toList();
  }

  static Future<List<Map<String, dynamic>>> getPendingSync() async {
    if (useMemoryFallback) {
      return _webFallbackStore
          .where((e) => (e['is_synced'] ?? 0) == 0)
          .map(_normalizeFromDb)
          .toList();
    }
    final db = await database;
    final rows = await db.query(
      'signalements',
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'date_creation ASC',
    );
    return rows.map(_normalizeFromDb).toList();
  }

  static Future<void> markSynced(String id, {String? serverStatus}) async {
    final resolvedStatus = (serverStatus != null && serverStatus.isNotEmpty)
        ? serverStatus
        : 'RECEIVED';
    if (useMemoryFallback) {
      for (final e in _webFallbackStore) {
        if (e['id'] == id) {
          e['is_synced'] = 1;
          e['last_error'] = null;
          if (e['statut'] == null || e['statut'] == 'en_attente') {
            e['statut'] = resolvedStatus;
          }
        }
      }
      return;
    }
    final db = await database;
    await db.update(
      'signalements',
      {
        'is_synced': 1,
        'last_error': null,
        'statut': resolvedStatus,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> markFailed(String id, String error) async {
    if (useMemoryFallback) {
      for (final e in _webFallbackStore) {
        if (e['id'] == id) e['last_error'] = error;
      }
      return;
    }
    final db = await database;
    await db.update(
      'signalements',
      {'last_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> delete(String id) async {
    if (useMemoryFallback) {
      _webFallbackStore.removeWhere((e) => e['id'] == id);
      return;
    }
    final db = await database;
    await db.delete('signalements', where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> count() async {
    if (kIsWeb) return _webFallbackStore.length;
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as c FROM signalements');
    return (result.first['c'] as int?) ?? 0;
  }

  static Future<int> countPending() async {
    if (useMemoryFallback) {
      return _webFallbackStore.where((e) => (e['is_synced'] ?? 0) == 0).length;
    }
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as c FROM signalements WHERE is_synced = 0');
    return (result.first['c'] as int?) ?? 0;
  }
}
