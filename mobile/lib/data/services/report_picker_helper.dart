import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import 'api_client.dart';

enum ReportPickSource { camera, gallery, pdf }

class ReportPickerHelper {
  static Future<String?> pickFile(ReportPickSource source) async {
    if (source == ReportPickSource.pdf) {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      return result?.files.single.path;
    }
    final picked = await ImagePicker().pickImage(
      source: source == ReportPickSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    return picked?.path;
  }

  /// Validates the uploaded image/PDF with Gemini AI on the backend.
  /// Throws [ApiException] unless the backend positively confirms `is_soil_report == true`.
  static Future<Map<String, dynamic>> verifySoilReport(
    ApiClient api, {
    required String filePath,
    String endpoint = '/farms/validate-soil-report',
  }) async {
    final res = await api.uploadMultipart(
      endpoint,
      fileField: 'file',
      filePath: filePath,
    );
    if (res is! Map<String, dynamic> || res['is_soil_report'] != true) {
      final detail = res is Map<String, dynamic>
          ? (res['reason'] ?? res['message'] ?? res['detail'] ?? '')
              .toString()
              .trim()
          : '';
      throw ApiException(
        422,
        detail.isNotEmpty
            ? detail
            : 'This file was not recognized as a valid Soil Health Card or soil test report.',
      );
    }
    return res;
  }
}
