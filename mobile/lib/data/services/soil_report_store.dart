import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'local_database.dart';

class SoilReportStore {
  static String farmKey(String? farmName) {
    final cleaned = (farmName ?? 'farm')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return cleaned.isEmpty ? 'farm' : cleaned;
  }

  static Future<String> saveReportImage({
    required String farmId,
    required String farmName,
    required String sourcePath,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final reportsDir = Directory(p.join(docsDir.path, 'soil_reports'));
    if (!await reportsDir.exists()) {
      await reportsDir.create(recursive: true);
    }
    final key = farmKey(farmName);
    final ext =
        p.extension(sourcePath).isNotEmpty ? p.extension(sourcePath) : '.jpg';
    final destPath = p.join(reportsDir.path, 'report_$key$ext');
    await File(sourcePath).copy(destPath);

    final meta = {
      'local_report_path': destPath,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (farmId.isNotEmpty) {
      await LocalDatabase.instance.putCache('soil_report_meta_$farmId', meta);
    }
    await LocalDatabase.instance.putCache('soil_report_meta_name_$key', meta);
    return destPath;
  }

  static Future<String?> getReportImagePath({
    required String farmId,
    required String farmName,
  }) async {
    final byId =
        await LocalDatabase.instance.getCache('soil_report_meta_$farmId');
    final byName = await LocalDatabase.instance
        .getCache('soil_report_meta_name_${farmKey(farmName)}');
    final meta = (byId is Map<String, dynamic> ? byId : null) ??
        (byName is Map<String, dynamic> ? byName : null);
    final path = meta?['local_report_path']?.toString();
    if (path != null && File(path).existsSync()) {
      return path;
    }
    return null;
  }

  static Future<void> saveSoilCache({
    required String farmId,
    required String farmName,
    required Map<String, dynamic> soilBody,
  }) async {
    if (farmId.isNotEmpty) {
      await LocalDatabase.instance.putCache('soil_$farmId', soilBody);
    }
    await LocalDatabase.instance
        .putCache('soil_name_${farmKey(farmName)}', soilBody);
  }

  static Future<Map<String, dynamic>?> getSoilCacheByName(
      String farmName) async {
    final cached =
        await LocalDatabase.instance.getCache('soil_name_${farmKey(farmName)}');
    return cached is Map<String, dynamic> ? cached : null;
  }
}
