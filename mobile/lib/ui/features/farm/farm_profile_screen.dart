import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/report_picker_helper.dart';
import '../../../data/services/soil_report_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';
import 'widgets/add_farm_sheet.dart';
import 'widgets/farm_plot_card.dart';
import 'widgets/soil_dialogs.dart';

class FarmProfileScreen extends StatefulWidget {
  const FarmProfileScreen({super.key});

  @override
  State<FarmProfileScreen> createState() => _FarmProfileScreenState();
}

class _FarmProfileScreenState extends State<FarmProfileScreen> {
  List<Map<String, dynamic>> _farms = [];
  final Map<String, Map<String, dynamic>> _soilByFarm = {};
  final Map<String, String> _localReportPaths = {};
  bool _loading = true;
  String? _uploadingFarmId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _restoreLocalStateForFarms(
      OfflineSyncRepository syncRepo) async {
    for (final farm in _farms) {
      final farmId = farm['id'].toString();
      final farmName = (farm['name'] ?? 'Farm').toString();

      final reportPath = await SoilReportStore.getReportImagePath(
        farmId: farmId,
        farmName: farmName,
      );
      if (reportPath != null) {
        _localReportPaths[farmId] = reportPath;
      }

      Map<String, dynamic>? fetched;
      try {
        fetched = await syncRepo.fetchWithCache(
          'soil_$farmId',
          '/farms/$farmId/soil',
        );
      } catch (_) {}

      final cachedByName = await SoilReportStore.getSoilCacheByName(farmName);
      if (cachedByName != null) {
        final serverEmpty = fetched == null ||
            (fetched['ph'] == null &&
                fetched['n'] == null &&
                fetched['p'] == null &&
                fetched['k'] == null &&
                fetched['oc'] == null &&
                fetched['report_file_path'] == null);
        _soilByFarm[farmId] = serverEmpty ? cachedByName : fetched;
      } else if (fetched != null) {
        _soilByFarm[farmId] = fetched;
      }
    }
  }

  List<Map<String, dynamic>> _dedupeFarms(List<Map<String, dynamic>> raw) {
    final seenIds = <String>{};
    final seenPrimary = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final farm in raw) {
      final fid = (farm['id'] ?? '').toString();
      if (fid.isNotEmpty && !seenIds.add(fid)) continue;
      if (farm['is_primary'] == true) {
        final key =
            '${(farm['name'] ?? '').toString().trim().toLowerCase()}|${(farm['village'] ?? '').toString().trim().toLowerCase()}|${(farm['district'] ?? '').toString().trim().toLowerCase()}';
        if (!seenPrimary.add(key)) continue;
      }
      result.add(farm);
    }
    return result;
  }

  Future<void> _load() async {
    final syncRepo = context.read<OfflineSyncRepository>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await syncRepo.fetchListWithCache('farms_list', '/farms');
      _farms = _dedupeFarms(list.cast<Map<String, dynamic>>());
      await _restoreLocalStateForFarms(syncRepo);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAddFarmDialog() async {
    final saved = await showAddFarmSheet(context);
    if (saved && mounted) {
      _load();
    }
  }

  Future<void> _uploadSoilReport(
    Map<String, dynamic> farm, {
    ReportPickSource? forcedSource,
  }) async {
    final farmId = farm['id'].toString();
    final farmName = (farm['name'] ?? 'Farm').toString();
    final source = forcedSource ??
        await showModalBottomSheet<ReportPickSource>(
          context: context,
          builder: (ctx) => SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.photo_camera,
                    color: AppTheme.emerald,
                  ),
                  title: const Text('Take Soil Report Photo'),
                  onTap: () => Navigator.pop(ctx, ReportPickSource.camera),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: AppTheme.emerald,
                  ),
                  title: const Text('Choose Image from Gallery'),
                  onTap: () => Navigator.pop(ctx, ReportPickSource.gallery),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.picture_as_pdf,
                    color: AppTheme.vermilion,
                  ),
                  title: const Text('Upload PDF Soil Report'),
                  onTap: () => Navigator.pop(ctx, ReportPickSource.pdf),
                ),
              ],
            ),
          ),
        );
    if (source == null || !mounted) return;

    final pickedPath = await ReportPickerHelper.pickFile(source);
    if (pickedPath == null || !mounted) return;

    final apiClient = context.read<ApiClient>();
    setState(() => _uploadingFarmId = farmId);

    try {
      final extracted = await ReportPickerHelper.verifySoilReport(
        apiClient,
        filePath: pickedPath,
        endpoint: '/farms/$farmId/soil-report',
      );
      if (!mounted) return;
      final savedPath = await SoilReportStore.saveReportImage(
        farmId: farmId,
        farmName: farmName,
        sourcePath: pickedPath,
      );
      if (!mounted) return;
      setState(() => _localReportPaths[farmId] = savedPath);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Soil report verified & analyzed by AI! Review values below.',
          ),
          backgroundColor: AppTheme.emerald,
        ),
      );
      await _openSoilConfirmDialog(farm, extracted, previewPath: savedPath);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppTheme.vermilion,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI could not verify this file. Please upload a valid soil report image or PDF.',
          ),
          backgroundColor: AppTheme.vermilion,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingFarmId = null);
    }
  }

  Future<void> _openEditReportSheet(Map<String, dynamic> farm) async {
    final farmId = farm['id'].toString();
    await showEditReportSheet(
      context: context,
      farm: farm,
      soil: _soilByFarm[farmId],
      localPath: _localReportPaths[farmId],
      onReplaceReport: (source) =>
          _uploadSoilReport(farm, forcedSource: source),
      onEditSoilValues: () => _openSoilConfirmDialog(
        farm,
        _soilByFarm[farmId] ?? {},
        previewPath: _localReportPaths[farmId],
      ),
    );
  }

  Future<void> _openSoilConfirmDialog(
    Map<String, dynamic> farm,
    Map<String, dynamic> initial, {
    String? previewPath,
  }) async {
    final farmId = farm['id'].toString();
    final saved = await showSoilConfirmDialog(
      context: context,
      farm: farm,
      initial: initial,
      previewPath: previewPath ?? _localReportPaths[farmId],
    );
    if (saved != null && mounted) {
      setState(() => _soilByFarm[farmId] = saved);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Soil profile saved successfully!'),
          backgroundColor: AppTheme.emerald,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.farmProfileTitle),
        actions: [
          IconButton(
              icon: const Icon(Icons.add), onPressed: _openAddFarmDialog),
        ],
      ),
      body: Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(
            child: AsyncStateView(
              isLoading: _loading,
              error: _error,
              isEmpty: _farms.isEmpty,
              emptyMessage: 'No farm plot added yet. Tap + to add your farm.',
              onRetry: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: _farms.map((farm) {
                  final farmId = farm['id'].toString();
                  final soil = _soilByFarm[farmId];
                  final hasReport = _localReportPaths.containsKey(farmId) ||
                      soil?['report_file_path'] != null ||
                      soil?['source'] == 'report';
                  return FarmPlotCard(
                    farm: farm,
                    soil: soil,
                    hasReport: hasReport,
                    isUploading: _uploadingFarmId == farmId,
                    anyUploading: _uploadingFarmId != null,
                    onViewReport: () => showViewSoilReportDialog(
                      context: context,
                      farm: farm,
                      soil: soil,
                      localPath: _localReportPaths[farmId],
                      onOpenEditSheet: () => _openEditReportSheet(farm),
                    ),
                    onEditReport: () => _openEditReportSheet(farm),
                    onUploadReport: () => _uploadSoilReport(farm),
                    onEditSoil: () => _openSoilConfirmDialog(farm, soil ?? {}),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddFarmDialog,
        icon: const Icon(Icons.add_location_alt),
        label: Text(l10n.addFarm),
      ),
    );
  }
}
