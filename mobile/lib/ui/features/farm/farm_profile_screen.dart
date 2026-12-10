import 'dart:io';

import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/location_helper.dart';
import '../../../data/services/report_picker_helper.dart';
import '../../../data/services/soil_report_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/soil_analysis_card.dart';
import '../../core/widgets/state_views.dart';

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
            'soil_$farmId', '/farms/$farmId/soil');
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
    final nameCtrl = TextEditingController(text: 'Main Plot');
    final areaCtrl = TextEditingController(text: '2.0');
    final stateCtrl = TextEditingController(text: 'Maharashtra');
    final districtCtrl = TextEditingController(text: 'Pune');
    final talukaCtrl = TextEditingController();
    final villageCtrl = TextEditingController();

    String unit = 'acre';
    String waterSource = 'Borewell';
    String irrMethod = 'Drip';
    bool useGps = false;
    bool detectingGps = false;
    double? lat;
    double? lng;

    bool hasSoilReport = true;
    bool validatingReport = false;
    String? soilReportPath;
    Map<String, dynamic>? extractedFromReport;
    String soilType = 'Black';
    final prevCropCtrl = TextEditingController();
    final phCtrl = TextEditingController();
    final nCtrl = TextEditingController();
    final pCtrl = TextEditingController();
    final kCtrl = TextEditingController();
    final ocCtrl = TextEditingController();
    bool savingFarm = false;
    String? modalError;
    final apiClient = context.read<ApiClient>();

    Future<void> pickReportFile(
      BuildContext modalCtx,
      StateSetter setModalState,
      ReportPickSource source,
    ) async {
      final pickedPath = await ReportPickerHelper.pickFile(source);
      if (pickedPath == null || !modalCtx.mounted) return;
      setModalState(() {
        validatingReport = true;
        modalError = null;
      });
      try {
        final verified = await ReportPickerHelper.verifySoilReport(
          apiClient,
          filePath: pickedPath,
        );
        if (!modalCtx.mounted) return;
        setModalState(() {
          soilReportPath = pickedPath;
          extractedFromReport = verified;
        });
      } on ApiException catch (e) {
        if (!modalCtx.mounted) return;
        setModalState(() {
          soilReportPath = null;
          extractedFromReport = null;
          modalError = e.message;
        });
      } catch (_) {
        if (!modalCtx.mounted) return;
        setModalState(() {
          soilReportPath = null;
          extractedFromReport = null;
          modalError =
              'AI could not verify this file. Please upload a valid soil report image or PDF.';
        });
      } finally {
        if (modalCtx.mounted) {
          setModalState(() => validatingReport = false);
        }
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Add Farm Plot',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Plot Name')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: areaCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Farm Area'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: const ['acre', 'hectare', 'bigha', 'guntha']
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) =>
                            setModalState(() => unit = v ?? 'acre'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Location Method',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.walnutBrown),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.my_location, size: 16),
                        label: const Text('Use GPS'),
                        selected: useGps,
                        onSelected: (_) => setModalState(() => useGps = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.edit_location_alt_outlined,
                            size: 16),
                        label: const Text('Enter Manually'),
                        selected: !useGps,
                        onSelected: (_) => setModalState(() => useGps = false),
                      ),
                    ),
                  ],
                ),
                if (useGps) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: detectingGps
                        ? null
                        : () async {
                            setModalState(() {
                              detectingGps = true;
                              modalError = null;
                            });
                            try {
                              final loc =
                                  await LocationHelper.detectCurrentLocation();
                              setModalState(() {
                                lat = loc.latitude;
                                lng = loc.longitude;
                                if (loc.state.isNotEmpty) {
                                  stateCtrl.text = loc.state;
                                }
                                if (loc.district.isNotEmpty) {
                                  districtCtrl.text = loc.district;
                                }
                                if (loc.taluka.isNotEmpty) {
                                  talukaCtrl.text = loc.taluka;
                                }
                                if (loc.village.isNotEmpty) {
                                  villageCtrl.text = loc.village;
                                }
                              });
                            } catch (e) {
                              setModalState(() => modalError =
                                  e.toString().replaceFirst('Exception: ', ''));
                            } finally {
                              setModalState(() => detectingGps = false);
                            }
                          },
                    icon: detectingGps
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.gps_fixed),
                    label: Text(
                      detectingGps
                          ? 'Detecting GPS Location...'
                          : lat != null
                              ? 'GPS: ${lat!.toStringAsFixed(3)}, ${lng!.toStringAsFixed(3)}'
                              : 'Detect Current GPS Location',
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: stateCtrl,
                            decoration:
                                const InputDecoration(labelText: 'State'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextField(
                            controller: districtCtrl,
                            decoration:
                                const InputDecoration(labelText: 'District'))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: talukaCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Taluka'))),
                    const SizedBox(width: 10),
                    Expanded(
                        child: TextField(
                            controller: villageCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Village'))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: waterSource,
                        decoration:
                            const InputDecoration(labelText: 'Water Source'),
                        items: const [
                          'Borewell',
                          'Open Well',
                          'Canal',
                          'Farm Pond',
                          'Rain-fed'
                        ]
                            .map((w) =>
                                DropdownMenuItem(value: w, child: Text(w)))
                            .toList(),
                        onChanged: (v) =>
                            setModalState(() => waterSource = v ?? 'Borewell'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: irrMethod,
                        decoration:
                            const InputDecoration(labelText: 'Irrigation'),
                        items: const ['Drip', 'Sprinkler', 'Flood', 'Rain-fed']
                            .map((m) =>
                                DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) =>
                            setModalState(() => irrMethod = v ?? 'Drip'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Do you have a Soil Report?',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.walnutBrown),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.upload_file, size: 16),
                        label: const Text('Yes, Upload'),
                        selected: hasSoilReport,
                        onSelected: (_) =>
                            setModalState(() => hasSoilReport = true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        avatar: const Icon(Icons.edit_note, size: 16),
                        label: const Text('No, Enter Manually'),
                        selected: !hasSoilReport,
                        onSelected: (_) =>
                            setModalState(() => hasSoilReport = false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (hasSoilReport) ...[
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: validatingReport
                              ? null
                              : () => pickReportFile(
                                  ctx, setModalState, ReportPickSource.camera),
                          icon: const Icon(Icons.photo_camera, size: 17),
                          label: const Text('Camera',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: validatingReport
                              ? null
                              : () => pickReportFile(
                                  ctx, setModalState, ReportPickSource.gallery),
                          icon: const Icon(Icons.photo_library, size: 17),
                          label: const Text('Gallery',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: validatingReport
                              ? null
                              : () => pickReportFile(
                                  ctx, setModalState, ReportPickSource.pdf),
                          icon: const Icon(Icons.picture_as_pdf, size: 17),
                          label: const Text('PDF',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                  if (validatingReport) ...[
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Analyzing & verifying soil report with AI...',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (soilReportPath != null &&
                      File(soilReportPath!).existsSync()) ...[
                    const SizedBox(height: 8),
                    ReportPreviewTile(
                      filePath: soilReportPath!,
                      subtitle: extractedFromReport != null
                          ? 'pH: ${extractedFromReport?['ph'] ?? '--'} | N: ${extractedFromReport?['n'] ?? '--'} | P: ${extractedFromReport?['p'] ?? '--'} | K: ${extractedFromReport?['k'] ?? '--'} | OC: ${extractedFromReport?['oc'] ?? '--'}%'
                          : 'AI verified soil report',
                      onRemove: () => setModalState(() {
                        soilReportPath = null;
                        extractedFromReport = null;
                      }),
                    ),
                    if (extractedFromReport != null)
                      SoilAnalysisSection(
                          soilData: extractedFromReport!, compact: true),
                  ],
                ] else ...[
                  DropdownButtonFormField<String>(
                    initialValue: soilType,
                    decoration: const InputDecoration(labelText: 'Soil Type'),
                    items: const [
                      'Black',
                      'Alluvial',
                      'Red',
                      'Loamy',
                      'Clayey',
                      'Sandy'
                    ]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) =>
                        setModalState(() => soilType = v ?? 'Black'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: prevCropCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Previous Crop (e.g. Soybean, Onion)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: phCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'pH (optional)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: ocCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'OC % (optional)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'N (kg/ha)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: pCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'P (kg/ha)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: kCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'K (kg/ha)'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (modalError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    modalError!,
                    style: const TextStyle(
                        color: AppTheme.vermilion,
                        fontSize: 12,
                        fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: savingFarm
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            setModalState(() =>
                                modalError = 'Please enter a farm plot name.');
                            return;
                          }
                          if (useGps && (lat == null || lng == null)) {
                            setModalState(() => modalError =
                                'Detect GPS location or switch to Enter Manually.');
                            return;
                          }
                          if (hasSoilReport && soilReportPath == null) {
                            setModalState(() => modalError =
                                'Please attach a soil report or choose "No, Enter Manually".');
                            return;
                          }

                          setModalState(() {
                            savingFarm = true;
                            modalError = null;
                          });

                          final api = context.read<ApiClient>();
                          final farmName = nameCtrl.text.trim();
                          final prevCrop = prevCropCtrl.text.trim();

                          try {
                            final created = await api.post('/farms', body: {
                              'name': farmName,
                              'area_value':
                                  double.tryParse(areaCtrl.text) ?? 1.0,
                              'area_unit': unit,
                              'water_source': waterSource,
                              'irrigation_method': irrMethod,
                              'state': stateCtrl.text.trim(),
                              'district': districtCtrl.text.trim(),
                              'taluka': talukaCtrl.text.trim(),
                              'village': villageCtrl.text.trim(),
                              'lat': lat,
                              'lng': lng,
                              if (prevCrop.isNotEmpty)
                                'current_crop_name': prevCrop,
                            });

                            final newFarmId = created is Map<String, dynamic>
                                ? (created['id'] ?? '').toString()
                                : '';

                            if (hasSoilReport && soilReportPath != null) {
                              final savedPath =
                                  await SoilReportStore.saveReportImage(
                                farmId: newFarmId,
                                farmName: farmName,
                                sourcePath: soilReportPath!,
                              );
                              Map<String, dynamic> extracted = {};
                              if (newFarmId.isNotEmpty) {
                                try {
                                  final res = await api.uploadMultipart(
                                    '/farms/$newFarmId/soil-report',
                                    fileField: 'file',
                                    filePath: savedPath,
                                  );
                                  if (res is Map<String, dynamic>) {
                                    extracted = res;
                                  }
                                } catch (_) {}
                              }
                              final resolvedAnalysis = extracted['analysis'] ??
                                  extractedFromReport?['analysis'];
                              final soilBody = <String, dynamic>{
                                'soil_type': (extracted['soil_type'] ??
                                        extractedFromReport?['soil_type'] ??
                                        'Black')
                                    .toString(),
                                'ph': extracted['ph'] ??
                                    extractedFromReport?['ph'],
                                'n':
                                    extracted['n'] ?? extractedFromReport?['n'],
                                'p':
                                    extracted['p'] ?? extractedFromReport?['p'],
                                'k':
                                    extracted['k'] ?? extractedFromReport?['k'],
                                'oc': extracted['oc'] ??
                                    extractedFromReport?['oc'],
                                'source': 'report',
                                'report_file_path':
                                    extracted['report_file_path'] ?? savedPath,
                                'confirmed_by_farmer': true,
                              };
                              Map<String, dynamic>? savedFromServer;
                              if (newFarmId.isNotEmpty) {
                                try {
                                  final putRes = await api.put(
                                      '/farms/$newFarmId/soil',
                                      body: soilBody);
                                  if (putRes is Map<String, dynamic>) {
                                    savedFromServer = putRes;
                                  }
                                } catch (_) {}
                              }
                              final localCacheBody = <String, dynamic>{
                                ...soilBody,
                                if (savedFromServer?['analysis'] != null ||
                                    resolvedAnalysis != null)
                                  'analysis': savedFromServer?['analysis'] ??
                                      resolvedAnalysis,
                              };
                              await SoilReportStore.saveSoilCache(
                                farmId: newFarmId,
                                farmName: farmName,
                                soilBody: localCacheBody,
                              );
                            } else {
                              final soilBody = <String, dynamic>{
                                'soil_type': soilType,
                                'ph': double.tryParse(phCtrl.text),
                                'n': double.tryParse(nCtrl.text),
                                'p': double.tryParse(pCtrl.text),
                                'k': double.tryParse(kCtrl.text),
                                'oc': double.tryParse(ocCtrl.text),
                                if (prevCrop.isNotEmpty)
                                  'previous_crop': prevCrop,
                                'source': 'manual',
                                'confirmed_by_farmer': true,
                              };
                              if (newFarmId.isNotEmpty) {
                                try {
                                  await api.put('/farms/$newFarmId/soil',
                                      body: soilBody);
                                } catch (_) {}
                              }
                              await SoilReportStore.saveSoilCache(
                                farmId: newFarmId,
                                farmName: farmName,
                                soilBody: soilBody,
                              );
                            }

                            if (ctx.mounted) Navigator.pop(ctx);
                            _load();
                          } on ApiException catch (e) {
                            setModalState(() => modalError = e.message);
                          } catch (_) {
                            setModalState(() => modalError =
                                'Failed to save farm plot. Please try again.');
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => savingFarm = false);
                            }
                          }
                        },
                  child: savingFarm
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.pureWhite),
                        )
                      : const Text('Save Farm Plot'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _uploadSoilReport(Map<String, dynamic> farm,
      {ReportPickSource? forcedSource}) async {
    final farmId = farm['id'].toString();
    final farmName = (farm['name'] ?? 'Farm').toString();
    final source = forcedSource ??
        await showModalBottomSheet<ReportPickSource>(
          context: context,
          builder: (ctx) => SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading:
                      const Icon(Icons.photo_camera, color: AppTheme.emerald),
                  title: const Text('Take Soil Report Photo'),
                  onTap: () => Navigator.pop(ctx, ReportPickSource.camera),
                ),
                ListTile(
                  leading:
                      const Icon(Icons.photo_library, color: AppTheme.emerald),
                  title: const Text('Choose Image from Gallery'),
                  onTap: () => Navigator.pop(ctx, ReportPickSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf,
                      color: AppTheme.vermilion),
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
              'Soil report verified & analyzed by AI! Review values below.'),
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
              'AI could not verify this file. Please upload a valid soil report image or PDF.'),
          backgroundColor: AppTheme.vermilion,
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingFarmId = null);
    }
  }

  Future<void> _openEditReportSheet(Map<String, dynamic> farm) async {
    final farmId = farm['id'].toString();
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
                _uploadSoilReport(farm, forcedSource: ReportPickSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTheme.emerald),
              title: const Text('Replace Photo (Gallery)'),
              onTap: () {
                Navigator.pop(ctx);
                _uploadSoilReport(farm, forcedSource: ReportPickSource.gallery);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.picture_as_pdf, color: AppTheme.vermilion),
              title: const Text('Replace Report (PDF)'),
              onTap: () {
                Navigator.pop(ctx);
                _uploadSoilReport(farm, forcedSource: ReportPickSource.pdf);
              },
            ),
            ListTile(
              leading: const Icon(Icons.tune, color: AppTheme.walnutBrown),
              title: const Text('Edit Soil Values'),
              onTap: () {
                Navigator.pop(ctx);
                _openSoilConfirmDialog(
                  farm,
                  _soilByFarm[farmId] ?? {},
                  previewPath: _localReportPaths[farmId],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _viewSoilReport(Map<String, dynamic> farm) async {
    final farmId = farm['id'].toString();
    final soil = _soilByFarm[farmId];
    final localPath = _localReportPaths[farmId];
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
                      child: Image.file(
                        File(localPath),
                        fit: BoxFit.contain,
                      ),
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
                        _openEditReportSheet(farm);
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

  Future<void> _openSoilConfirmDialog(
    Map<String, dynamic> farm,
    Map<String, dynamic> initial, {
    String? previewPath,
  }) async {
    final farmId = farm['id'].toString();
    final farmName = (farm['name'] ?? 'Farm').toString();
    final phCtrl = TextEditingController(text: initial['ph']?.toString() ?? '');
    final nCtrl = TextEditingController(text: initial['n']?.toString() ?? '');
    final pCtrl = TextEditingController(text: initial['p']?.toString() ?? '');
    final kCtrl = TextEditingController(text: initial['k']?.toString() ?? '');
    final ocCtrl = TextEditingController(text: initial['oc']?.toString() ?? '');
    final prevCropCtrl =
        TextEditingController(text: initial['previous_crop']?.toString() ?? '');
    String soilType = (initial['soil_type'] ?? 'Black').toString();
    final effectivePreview = previewPath ?? _localReportPaths[farmId];
    final hasReport =
        initial['report_file_path'] != null || effectivePreview != null;
    bool saving = false;

    await showDialog(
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
                          color: AppTheme.emerald.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        if (effectivePreview != null &&
                            File(effectivePreview).existsSync()) ...[
                          ReportFileThumb(filePath: effectivePreview, size: 40),
                          const SizedBox(width: 10),
                        ] else
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.check_circle,
                                color: AppTheme.emerald, size: 20),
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
                    child: Text(initial['message'].toString(),
                        style: const TextStyle(fontSize: 12)),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: const [
                    'Black',
                    'Alluvial',
                    'Red',
                    'Loamy',
                    'Clayey',
                    'Sandy'
                  ].contains(soilType)
                      ? soilType
                      : 'Black',
                  decoration: const InputDecoration(labelText: 'Soil Type'),
                  items: const [
                    'Black',
                    'Alluvial',
                    'Red',
                    'Loamy',
                    'Clayey',
                    'Sandy'
                  ]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => soilType = v ?? 'Black',
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: phCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'pH (e.g. 6.8)')),
                const SizedBox(height: 8),
                TextField(
                    controller: nCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Nitrogen N (kg/ha)')),
                const SizedBox(height: 8),
                TextField(
                    controller: pCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Phosphorus P (kg/ha)')),
                const SizedBox(height: 8),
                TextField(
                    controller: kCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Potassium K (kg/ha)')),
                const SizedBox(height: 8),
                TextField(
                    controller: ocCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Organic Carbon (%)')),
                const SizedBox(height: 8),
                TextField(
                    controller: prevCropCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Previous Crop (optional)')),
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
                            initial['report_file_path'] ?? effectivePreview,
                        'confirmed_by_farmer': true,
                      };
                      Map<String, dynamic> persisted = {
                        ...soilBody,
                        if (initial['analysis'] != null)
                          'analysis': initial['analysis'],
                      };
                      try {
                        final res = await context
                            .read<ApiClient>()
                            .put('/farms/$farmId/soil', body: soilBody);
                        if (res is Map<String, dynamic>) {
                          persisted = {
                            ...res,
                            if (res['analysis'] == null &&
                                initial['analysis'] != null)
                              'analysis': initial['analysis'],
                          };
                        }
                      } catch (_) {
                        // Persist locally even if remote serverless instance lost ephemeral farm state.
                      }
                      await SoilReportStore.saveSoilCache(
                        farmId: farmId,
                        farmName: farmName,
                        soilBody: persisted,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        setState(() => _soilByFarm[farmId] = persisted);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Soil profile saved successfully!'),
                            backgroundColor: AppTheme.emerald,
                          ),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppTheme.pureWhite),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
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
                children: [
                  ..._farms.map((farm) {
                    final farmId = farm['id'].toString();
                    final soil = _soilByFarm[farmId];
                    final hasReport = _localReportPaths.containsKey(farmId) ||
                        soil?['report_file_path'] != null ||
                        soil?['source'] == 'report';
                    final isUploading = _uploadingFarmId == farmId;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        (farm['name'] ?? 'Farm').toString(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                    ),
                                    Chip(
                                        label: Text(
                                            '${farm['area_value']} ${farm['area_unit']}')),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                    '${farm['village'] ?? ''} ${farm['district'] ?? ''}, ${farm['state'] ?? ''}'),
                                Text(
                                    'Water: ${farm['water_source']} • Method: ${farm['irrigation_method']}'),
                                const SizedBox(height: 12),
                                if (hasReport)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _uploadingFarmId != null
                                              ? null
                                              : () => _viewSoilReport(farm),
                                          icon: const Icon(
                                              Icons.visibility_outlined),
                                          label: const Text('View Report'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: _uploadingFarmId != null
                                              ? null
                                              : () =>
                                                  _openEditReportSheet(farm),
                                          icon: isUploading
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppTheme.pureWhite,
                                                  ),
                                                )
                                              : const Icon(Icons.edit_outlined),
                                          label: Text(isUploading
                                              ? 'Uploading...'
                                              : 'Edit Report'),
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: _uploadingFarmId != null
                                              ? null
                                              : () => _uploadSoilReport(farm),
                                          icon: isUploading
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2),
                                                )
                                              : const Icon(Icons.upload_file),
                                          label: Text(isUploading
                                              ? 'Uploading...'
                                              : l10n.uploadSoilReport),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: _uploadingFarmId != null
                                              ? null
                                              : () => _openSoilConfirmDialog(
                                                  farm, soil ?? {}),
                                          child: const Text('Edit Soil'),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (soil != null)
                          Card(
                            color: AppTheme.bone,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: hasReport
                                  ? () => _viewSoilReport(farm)
                                  : () => _openSoilConfirmDialog(farm, soil),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.terrain,
                                            color: AppTheme.walnutBrown),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Soil Profile (${soil['soil_type'] ?? 'Black'})',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.walnutBrown,
                                            ),
                                          ),
                                        ),
                                        if (hasReport)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppTheme.emerald
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.check_circle,
                                                    size: 13,
                                                    color: AppTheme.emerald),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Report Uploaded',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppTheme.emerald,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'pH: ${soil['ph'] ?? '--'} | N: ${soil['n'] ?? '--'} | P: ${soil['p'] ?? '--'} | K: ${soil['k'] ?? '--'} | OC: ${soil['oc'] ?? '--'}%',
                                      style: const TextStyle(
                                          color: AppTheme.bottleGreen,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    SoilAnalysisSection(soilData: soil),
                                    if (soil['ph'] == null &&
                                        soil['n'] == null &&
                                        soil['p'] == null &&
                                        soil['k'] == null &&
                                        soil['oc'] == null) ...[
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Tap here to enter pH, N, P, K & OC values manually',
                                        style: TextStyle(
                                          color: AppTheme.amberGlow,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                    if ((soil['previous_crop'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Previous Crop: ${soil['previous_crop']}',
                                        style: const TextStyle(
                                          color: AppTheme.walnutBrown,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                      ],
                    );
                  }),
                ],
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
