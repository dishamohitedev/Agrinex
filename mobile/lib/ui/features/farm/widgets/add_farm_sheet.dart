import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/location_helper.dart';
import '../../../../data/services/report_picker_helper.dart';
import '../../../../data/services/soil_report_store.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/farm_form_fields.dart';
import '../../../core/widgets/soil_analysis_card.dart';

Future<bool> showAddFarmSheet(BuildContext context) async {
  final nameCtrl = TextEditingController();
  final areaCtrl = TextEditingController(text: '2.0');
  final stateCtrl = TextEditingController(text: 'Maharashtra');
  final districtCtrl = TextEditingController(text: 'Pune');
  final talukaCtrl = TextEditingController();
  final villageCtrl = TextEditingController();
  String unit = AppConfig.areaUnits.first;
  String waterSource = AppConfig.waterSources.first;
  String irrMethod = AppConfig.irrigationMethods.first;
  bool useGps = false;
  bool detectingGps = false;
  double? lat;
  double? lng;

  bool hasSoilReport = true;
  bool validatingReport = false;
  String? soilReportPath;
  Map<String, dynamic>? extractedFromReport;
  String soilType = AppConfig.soilTypes.first;
  final prevCropCtrl = TextEditingController();
  final phCtrl = TextEditingController();
  final nCtrl = TextEditingController();
  final pCtrl = TextEditingController();
  final kCtrl = TextEditingController();
  final ocCtrl = TextEditingController();
  bool savingFarm = false;
  String? modalError;
  bool saved = false;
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

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Add Farm Plot', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Plot Name'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: areaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Farm Area'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: unit,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: AppConfig.areaUnits
                          .map(
                            (u) => DropdownMenuItem(value: u, child: Text(u)),
                          )
                          .toList(),
                      onChanged: (v) => setModalState(() => unit = v ?? 'acre'),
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
                  color: AppTheme.walnutBrown,
                ),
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
                      avatar: const Icon(
                        Icons.edit_location_alt_outlined,
                        size: 16,
                      ),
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
                            setModalState(
                              () => modalError = e.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  ),
                            );
                          } finally {
                            setModalState(() => detectingGps = false);
                          }
                        },
                  icon: detectingGps
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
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
                      decoration: const InputDecoration(labelText: 'State'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: districtCtrl,
                      decoration: const InputDecoration(labelText: 'District'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: talukaCtrl,
                      decoration: const InputDecoration(labelText: 'Taluka'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: villageCtrl,
                      decoration: const InputDecoration(labelText: 'Village'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: waterSource,
                      decoration: const InputDecoration(
                        labelText: 'Water Source',
                      ),
                      items: AppConfig.waterSources
                          .map(
                            (w) => DropdownMenuItem(value: w, child: Text(w)),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setModalState(() => waterSource = v ?? 'Borewell'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: irrMethod,
                      decoration: const InputDecoration(
                        labelText: 'Irrigation',
                      ),
                      items: AppConfig.irrigationMethods
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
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
                  color: AppTheme.walnutBrown,
                ),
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
                                  ctx,
                                  setModalState,
                                  ReportPickSource.camera,
                                ),
                        icon: const Icon(Icons.photo_camera, size: 17),
                        label: const Text(
                          'Camera',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: validatingReport
                            ? null
                            : () => pickReportFile(
                                  ctx,
                                  setModalState,
                                  ReportPickSource.gallery,
                                ),
                        icon: const Icon(Icons.photo_library, size: 17),
                        label: const Text(
                          'Gallery',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: validatingReport
                            ? null
                            : () => pickReportFile(
                                  ctx,
                                  setModalState,
                                  ReportPickSource.pdf,
                                ),
                        icon: const Icon(Icons.picture_as_pdf, size: 17),
                        label: const Text(
                          'PDF',
                          overflow: TextOverflow.ellipsis,
                        ),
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
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Analyzing & verifying soil report with AI...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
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
                      soilData: extractedFromReport!,
                      compact: true,
                    ),
                ],
              ] else
                SoilManualFields(
                  soilType: soilType,
                  onSoilTypeChanged: (v) => setModalState(() => soilType = v),
                  previousCropController: prevCropCtrl,
                  phController: phCtrl,
                  nController: nCtrl,
                  pController: pCtrl,
                  kController: kCtrl,
                  ocController: ocCtrl,
                ),
              if (modalError != null) ...[
                const SizedBox(height: 10),
                Text(
                  modalError!,
                  style: const TextStyle(
                    color: AppTheme.vermilion,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: savingFarm
                    ? null
                    : () async {
                        if (nameCtrl.text.trim().isEmpty) {
                          setModalState(
                            () => modalError = 'Please enter a farm plot name.',
                          );
                          return;
                        }
                        if (useGps && (lat == null || lng == null)) {
                          setModalState(
                            () => modalError =
                                'Detect GPS location or switch to Enter Manually.',
                          );
                          return;
                        }
                        if (hasSoilReport && soilReportPath == null) {
                          setModalState(
                            () => modalError =
                                'Please attach a soil report or choose "No, Enter Manually".',
                          );
                          return;
                        }

                        setModalState(() {
                          savingFarm = true;
                          modalError = null;
                        });

                        final farmName = nameCtrl.text.trim();
                        final prevCrop = prevCropCtrl.text.trim();

                        try {
                          final created = await apiClient.post(
                            '/farms',
                            body: {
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
                            },
                          );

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
                                final res = await apiClient.uploadMultipart(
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
                              'ph':
                                  extracted['ph'] ?? extractedFromReport?['ph'],
                              'n': extracted['n'] ?? extractedFromReport?['n'],
                              'p': extracted['p'] ?? extractedFromReport?['p'],
                              'k': extracted['k'] ?? extractedFromReport?['k'],
                              'oc':
                                  extracted['oc'] ?? extractedFromReport?['oc'],
                              'source': 'report',
                              'report_file_path':
                                  extracted['report_file_path'] ?? savedPath,
                              'confirmed_by_farmer': true,
                            };
                            Map<String, dynamic>? savedFromServer;
                            if (newFarmId.isNotEmpty) {
                              try {
                                final putRes = await apiClient.put(
                                  '/farms/$newFarmId/soil',
                                  body: soilBody,
                                );
                                if (putRes is Map<String, dynamic>) {
                                  savedFromServer = putRes;
                                }
                              } catch (_) {}
                            }
                            await SoilReportStore.saveSoilCache(
                              farmId: newFarmId,
                              farmName: farmName,
                              soilBody: {
                                ...soilBody,
                                if (savedFromServer?['analysis'] != null ||
                                    resolvedAnalysis != null)
                                  'analysis': savedFromServer?['analysis'] ??
                                      resolvedAnalysis,
                              },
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
                                await apiClient.put(
                                  '/farms/$newFarmId/soil',
                                  body: soilBody,
                                );
                              } catch (_) {}
                            }
                            await SoilReportStore.saveSoilCache(
                              farmId: newFarmId,
                              farmName: farmName,
                              soilBody: soilBody,
                            );
                          }

                          saved = true;
                          if (ctx.mounted) Navigator.pop(ctx);
                        } on ApiException catch (e) {
                          setModalState(() => modalError = e.message);
                        } catch (_) {
                          setModalState(
                            () => modalError =
                                'Failed to save farm plot. Please try again.',
                          );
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
                          strokeWidth: 2,
                          color: AppTheme.pureWhite,
                        ),
                      )
                    : const Text('Save Farm Plot'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return saved;
}
