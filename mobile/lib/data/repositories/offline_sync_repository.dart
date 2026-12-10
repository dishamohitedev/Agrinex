import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../services/api_client.dart';
import '../services/local_database.dart';

/// Coordinates offline-first reads/writes, SQLite caching, and background sync queue.
class OfflineSyncRepository extends ChangeNotifier {
  OfflineSyncRepository({
    required ApiClient apiClient,
    LocalDatabase? localDb,
  })  : _api = apiClient,
        _db = localDb ?? LocalDatabase.instance;

  final ApiClient _api;
  final LocalDatabase _db;
  static const _uuid = Uuid();

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  int _pendingCount = 0;
  int get pendingCount => _pendingCount;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  String? _lastSyncError;
  String? get lastSyncError => _lastSyncError;

  void startConnectivityListener() {
    Connectivity().checkConnectivity().then((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online != _isOnline) {
        _isOnline = online;
        notifyListeners();
      }
    }).catchError((_) {});

    Connectivity().onConnectivityChanged.listen((results) async {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online != _isOnline) {
        _isOnline = online;
        notifyListeners();
      }
      if (online) {
        await syncPending();
      }
    });
    refreshPendingCount();
  }

  Future<void> refreshPendingCount() async {
    _pendingCount = await _db.getPendingSyncCount();
    notifyListeners();
  }

  Future<Map<String, dynamic>> fetchWithCache(
    String cacheKey,
    String endpoint, {
    Map<String, String>? query,
  }) async {
    try {
      final res =
          await _api.get(endpoint, query: query) as Map<String, dynamic>;
      await _db.putCache(cacheKey, res);
      if (!_isOnline) {
        _isOnline = true;
        notifyListeners();
      }
      return res;
    } catch (e) {
      final cached = await _db.getCache(cacheKey);
      if (cached is Map<String, dynamic>) {
        final isNetworkDown = e is ApiException && e.statusCode == 0;
        if (isNetworkDown && _isOnline) {
          _isOnline = false;
          notifyListeners();
        }
        return cached;
      }
      rethrow;
    }
  }

  Future<List<dynamic>> fetchListWithCache(
    String cacheKey,
    String endpoint, {
    Map<String, String>? query,
  }) async {
    try {
      final res = await _api.get(endpoint, query: query) as List<dynamic>;
      await _db.putCache(cacheKey, res);
      if (!_isOnline) {
        _isOnline = true;
        notifyListeners();
      }
      return res;
    } catch (e) {
      final cached = await _db.getCache(cacheKey);
      if (cached is List<dynamic>) {
        final isNetworkDown = e is ApiException && e.statusCode == 0;
        if (isNetworkDown && _isOnline) {
          _isOnline = false;
          notifyListeners();
        }
        return cached;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> addOfflineFinanceRecord({
    required String recordType, // expense | income | labour | reminder
    required Map<String, dynamic> fields,
  }) async {
    final id = (fields['id'] as String?) ?? _uuid.v4();
    final record = <String, dynamic>{
      ...fields,
      'id': id,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await _db.saveFinanceRecord(
      id: id,
      recordType: recordType,
      payload: record,
      synced: false,
    );
    await refreshPendingCount();
    await syncPending();
    return record;
  }

  Future<List<Map<String, dynamic>>> getLocalFinance(String recordType) async {
    return _db.getFinanceRecords(recordType);
  }

  Future<void> queueCropScan({
    required String? farmId,
    required String cropName,
    required List<String> imagePaths,
  }) async {
    await _db.queueCropScan(
      id: _uuid.v4(),
      farmId: farmId,
      cropName: cropName,
      imagePaths: imagePaths,
    );
    await refreshPendingCount();
  }

  Future<void> clearPendingQueue() async {
    await _db.clearPendingSync();
    _lastSyncError = null;
    await refreshPendingCount();
  }

  Future<void> syncPending() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final unsyncedFinance = await _db.getUnsyncedFinance();
      if (unsyncedFinance.isNotEmpty) {
        final expenses = <Map<String, dynamic>>[];
        final income = <Map<String, dynamic>>[];
        final labour = <Map<String, dynamic>>[];
        final reminders = <Map<String, dynamic>>[];
        final syncedIds = <String>[];

        for (final row in unsyncedFinance) {
          final type = row['record_type'] as String;
          final payload =
              jsonDecode(row['payload_json'] as String) as Map<String, dynamic>;
          syncedIds.add(row['id'] as String);
          switch (type) {
            case 'expense':
              expenses.add(payload);
            case 'income':
              income.add(payload);
            case 'labour':
              labour.add(payload);
            case 'reminder':
              reminders.add(payload);
          }
        }

        await _api.post('/finance/sync', body: {
          'expenses': expenses,
          'income': income,
          'labour': labour,
          'reminders': reminders,
        });
        await _db.markFinanceSynced(syncedIds);
      }

      final pendingScans = await _db.getPendingCropScans();
      for (final scan in pendingScans) {
        final scanId = scan['id'] as String;
        final paths =
            (jsonDecode(scan['image_paths_json'] as String) as List<dynamic>)
                .cast<String>();
        if (paths.isEmpty) {
          await _db.deleteCropScan(scanId);
          continue;
        }
        try {
          final result = await _api.uploadMultipart(
            '/disease/detect',
            fileField: 'image',
            filePath: paths.first,
            extraFilePaths: paths.skip(1).toList(),
            fields: {
              if (scan['farm_id'] != null)
                'farm_id': scan['farm_id'].toString(),
              'crop_name': scan['crop_name'].toString(),
            },
          ) as Map<String, dynamic>;
          await _db.markCropScanCompleted(scanId, result);
        } on ApiException catch (e) {
          if (e.statusCode >= 400 && e.statusCode < 500) {
            // Drop permanently rejected queued scans (e.g. invalid format) so queue doesn't jam.
            await _db.deleteCropScan(scanId);
          }
          _lastSyncError = e.message;
        }
      }
      _isOnline = true;
    } on ApiException catch (e) {
      if (e.statusCode == 0 || e.statusCode == 408) {
        _isOnline = false;
      }
      _lastSyncError = e.message;
    } catch (_) {
      _lastSyncError = 'Sync failed. Please try again.';
    } finally {
      _isSyncing = false;
      await refreshPendingCount();
    }
  }
}
