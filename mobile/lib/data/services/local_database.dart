import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Offline-first SQLite mirror + pending sync queue for Agrinex.
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, 'beej2bazaar_offline.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE kv_cache (
            cache_key TEXT PRIMARY KEY,
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE offline_finance (
            id TEXT PRIMARY KEY,
            record_type TEXT NOT NULL, -- expense | income | labour | reminder
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE offline_crop_scans (
            id TEXT PRIMARY KEY,
            farm_id TEXT,
            crop_name TEXT NOT NULL,
            image_paths_json TEXT NOT NULL,
            created_at TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0,
            result_json TEXT
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> putCache(String key, Object value) async {
    final db = await database;
    await db.insert(
      'kv_cache',
      {
        'cache_key': key,
        'payload_json': jsonEncode(value),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<dynamic> getCache(String key) async {
    final db = await database;
    final rows = await db.query('kv_cache',
        where: 'cache_key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['payload_json'] as String);
  }

  Future<void> saveFinanceRecord({
    required String id,
    required String recordType,
    required Map<String, dynamic> payload,
    required bool synced,
  }) async {
    final db = await database;
    await db.insert(
      'offline_finance',
      {
        'id': id,
        'record_type': recordType,
        'payload_json': jsonEncode(payload),
        'updated_at':
            (payload['updated_at'] ?? DateTime.now().toUtc().toIso8601String())
                .toString(),
        'synced': synced ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getFinanceRecords(
      String recordType) async {
    final db = await database;
    final rows = await db.query(
      'offline_finance',
      where: 'record_type = ?',
      whereArgs: [recordType],
      orderBy: 'updated_at DESC',
    );
    return rows.map((r) {
      final decoded =
          jsonDecode(r['payload_json'] as String) as Map<String, dynamic>;
      decoded['_synced'] = (r['synced'] as int) == 1;
      return decoded;
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getUnsyncedFinance() async {
    final db = await database;
    return db.query('offline_finance', where: 'synced = 0');
  }

  Future<void> markFinanceSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final id in ids) {
      batch.update('offline_finance', {'synced': 1},
          where: 'id = ?', whereArgs: [id]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> queueCropScan({
    required String id,
    required String? farmId,
    required String cropName,
    required List<String> imagePaths,
  }) async {
    final db = await database;
    await db.insert(
      'offline_crop_scans',
      {
        'id': id,
        'farm_id': farmId,
        'crop_name': cropName,
        'image_paths_json': jsonEncode(imagePaths),
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getPendingCropScans() async {
    final db = await database;
    return db.query('offline_crop_scans',
        where: 'synced = 0', orderBy: 'created_at ASC');
  }

  Future<void> markCropScanCompleted(
      String id, Map<String, dynamic> result) async {
    final db = await database;
    await db.update(
      'offline_crop_scans',
      {'synced': 1, 'result_json': jsonEncode(result)},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteCropScan(String id) async {
    final db = await database;
    await db.delete('offline_crop_scans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearPendingSync() async {
    final db = await database;
    await db.delete('offline_crop_scans', where: 'synced = 0');
    await db.delete('offline_finance', where: 'synced = 0');
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;
    final f = Sqflite.firstIntValue(
          await db.rawQuery(
              'SELECT COUNT(*) FROM offline_finance WHERE synced = 0'),
        ) ??
        0;
    final s = Sqflite.firstIntValue(
          await db.rawQuery(
              'SELECT COUNT(*) FROM offline_crop_scans WHERE synced = 0'),
        ) ??
        0;
    return f + s;
  }
}
