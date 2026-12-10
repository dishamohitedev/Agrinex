import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/report_picker_helper.dart';
import '../../../../data/services/soil_report_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/soil_analysis_card.dart';

Future<void> showEditReportSheet({
  required BuildContext context,
  required Map<String, dynamic> farm,
  required Map<String, dynamic>? soil,
  required String? localPath,
  required ValueChanged<ReportPickSource> onReplaceReport,
  required VoidCallback onEditSoilValues,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera, color: AppTheme.emerald),
            title: const Text('Replace Photo (Camera)'),
            onTap: () {
              Navigator.pop(ctx);
              onReplaceReport(ReportPickSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: AppTheme.emerald),
            title: const Text('Replace Photo (Gallery)'),
            onTap: () {
              Navigator.pop(ctx);
              onReplaceReport(ReportPickSource.gallery);
            },
          ),
          ListTile(
            leading:
                const Icon(Icons.picture_as_pdf, color: AppTheme.vermilion),
            title: const Text('Replace Report (PDF)'),
            onTap: () {
              Navigator.pop(ctx);
              onReplaceReport(ReportPickSource.pdf);
            },
          ),
          ListTile(
            leading: const Icon(Icons.tune, color: AppTheme.walnutBrown),
            title: const Text('Edit Soil Values'),
            onTap: () {
              Navigator.pop(ctx);
              onEditSoilValues();
            },
          ),
        ],
      ),
    ),
  );
}

Future<void> showViewSoilReportDialog({
  required BuildContext context,
  required Map<String, dynamic> farm,
  required Map<String, dynamic>? soil,
  required String? localPath,
  required VoidCallback onOpenEditSheet,
}) async {
  final hasLocalFile = localPath != null && File(localPath).existsSync();
  await showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${farm['name'] ?? 'Farm'} — Soil Report',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.bottleGreen,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          if (hasLocalFile && isPdfReportPath(localPath))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ReportPreviewTile(
                filePath: localPath,
                subtitle: 'Saved Soil Report PDF',
              ),
            )
          else if (hasLocalFile)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.45,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Image.file(File(localPath), fit: BoxFit.contain),
                  ),
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Report metadata is saved on your profile, but the file preview is not on this device.',
                textAlign: TextAlign.center,
              ),
            ),
          if (soil != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Soil: ${soil['soil_type'] ?? 'Black'}  •  pH: ${soil['ph'] ?? '--'} | N: ${soil['n'] ?? '--'} | P: ${soil['p'] ?? '--'} | K: ${soil['k'] ?? '--'} | OC: ${soil['oc'] ?? '--'}%',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.bottleGreen,
                    ),
                  ),
                  SoilAnalysisSection(soilData: soil),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onOpenEditSheet();
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Report'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Future<Map<String, dynamic>?> showSoilConfirmDialog({
  required BuildContext context,
  required Map<String, dynamic> farm,
  required Map<String, dynamic> initial,
  String? previewPath,
}) async {
  final farmId = farm['id'].toString();
  final farmName = (farm['name'] ?? 'Farm').toString();
  final phCtrl = TextEditingController(text: initial['ph']?.toString() ?? '');
  final nCtrl = TextEditingController(text: initial['n']?.toString() ?? '');
  final pCtrl = TextEditingController(text: initial['p']?.toString() ?? '');
  final kCtrl = TextEditingController(text: initial['k']?.toString() ?? '');
  final ocCtrl = TextEditingController(text: initial['oc']?.toString() ?? '');
  final prevCropCtrl = TextEditingController(
    text: initial['previous_crop']?.toString() ?? '',
  );
  String soilType = (initial['soil_type'] ?? 'Black').toString();
  final hasReport = initial['report_file_path'] != null || previewPath != null;
  bool saving = false;
  Map<String, dynamic>? savedResult;

  final api = context.read<ApiClient>();
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Confirm Soil Values'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasReport)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.emerald.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppTheme.emerald.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (previewPath != null &&
                          File(previewPath).existsSync()) ...[
                        ReportFileThumb(filePath: previewPath, size: 40),
                        const SizedBox(width: 10),
                      ] else
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.check_circle,
                            color: AppTheme.emerald,
                            size: 20,
                          ),
                        ),
                      const Expanded(
                        child: Text(
                          'Soil report verified by AI. Review values before saving.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.emerald,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              SoilAnalysisSection(soilData: initial, compact: true),
              if (initial['message'] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    initial['message'].toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              DropdownButtonFormField<String>(
                initialValue: AppConfig.soilTypes.contains(soilType)
                    ? soilType
                    : AppConfig.soilTypes.first,
                decoration: const InputDecoration(labelText: 'Soil Type'),
                items: AppConfig.soilTypes
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => soilType = v ?? AppConfig.soilTypes.first,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'pH (e.g. 6.8)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nitrogen N (kg/ha)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Phosphorus P (kg/ha)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: kCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Potassium K (kg/ha)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ocCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Organic Carbon (%)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: prevCropCtrl,
                decoration: const InputDecoration(
                  labelText: 'Previous Crop (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: saving
                ? null
                : () async {
                    setDialogState(() => saving = true);
                    final soilBody = <String, dynamic>{
                      'soil_type': soilType,
                      'ph': double.tryParse(phCtrl.text),
                      'n': double.tryParse(nCtrl.text),
                      'p': double.tryParse(pCtrl.text),
                      'k': double.tryParse(kCtrl.text),
                      'oc': double.tryParse(ocCtrl.text),
                      if (prevCropCtrl.text.trim().isNotEmpty)
                        'previous_crop': prevCropCtrl.text.trim(),
                      'source': hasReport ? 'report' : 'manual',
                      'report_file_path':
                          initial['report_file_path'] ?? previewPath,
                      'confirmed_by_farmer': true,
                    };
                    Map<String, dynamic> persisted = {
                      ...soilBody,
                      if (initial['analysis'] != null)
                        'analysis': initial['analysis'],
                    };
                    try {
                      final res = await api.put(
                        '/farms/$farmId/soil',
                        body: soilBody,
                      );
                      if (res is Map<String, dynamic>) {
                        persisted = {
                          ...res,
                          if (res['analysis'] == null &&
                              initial['analysis'] != null)
                            'analysis': initial['analysis'],
                        };
                      }
                    } catch (_) {}
                    await SoilReportStore.saveSoilCache(
                      farmId: farmId,
                      farmName: farmName,
                      soilBody: persisted,
                    );
                    savedResult = persisted;
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
            child: saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.pureWhite,
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    ),
  );
  return savedResult;
}
