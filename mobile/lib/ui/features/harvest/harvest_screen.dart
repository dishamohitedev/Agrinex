import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/local_database.dart';
import '../../core/theme/app_theme.dart';

class HarvestScreen extends StatefulWidget {
  const HarvestScreen({super.key});

  @override
  State<HarvestScreen> createState() => _HarvestScreenState();
}

class _HarvestScreenState extends State<HarvestScreen> {
  final _cropCtrl = TextEditingController(text: 'Soybean');
  final _areaCtrl = TextEditingController(text: '2.0');
  final _sowingCtrl = TextEditingController();

  String? _selectedFarmId;
  String? _imagePath;
  bool _predicting = false;
  bool _loadingHistory = true;
  String? _error;
  Map<String, dynamic>? _latest;
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _cropCtrl.dispose();
    _areaCtrl.dispose();
    _sowingCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final syncRepo = context.read<OfflineSyncRepository>();
    try {
      final farms = await syncRepo.fetchListWithCache('farms_list', '/farms');
      if (farms.isNotEmpty && mounted) {
        final f = farms.first as Map<String, dynamic>;
        _selectedFarmId = f['id']?.toString();
        if ((f['current_crop_name'] ?? '').toString().isNotEmpty) {
          _cropCtrl.text = f['current_crop_name'].toString();
        }
        if (f['area_value'] != null) {
          _areaCtrl.text = f['area_value'].toString();
        }
        if ((f['sowing_date'] ?? '').toString().isNotEmpty) {
          _sowingCtrl.text = f['sowing_date'].toString();
        }
      }
    } catch (_) {}

    try {
      final hist = await syncRepo.fetchListWithCache(
          'harvest_history', '/harvest/history');
      if (mounted) {
        setState(() {
          _history = hist.cast<Map<String, dynamic>>();
          if (_history.isNotEmpty) _latest = _history.first;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker()
        .pickImage(source: source, imageQuality: 80, maxWidth: 1400);
    if (picked != null && mounted) {
      setState(() => _imagePath = picked.path);
    }
  }

  Future<void> _predict() async {
    setState(() {
      _predicting = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final fields = <String, String>{
      if (_selectedFarmId != null) 'farm_id': _selectedFarmId!,
      'crop_name': _cropCtrl.text.trim(),
      'area_acres': _areaCtrl.text.trim(),
      if (_sowingCtrl.text.trim().isNotEmpty)
        'sowing_date': _sowingCtrl.text.trim(),
    };
    try {
      final res = _imagePath != null
          ? await api.uploadMultipart('/harvest/predict',
              fileField: 'image', filePath: _imagePath!, fields: fields)
          : await api.postForm('/harvest/predict', fields: fields);
      if (!mounted) return;
      if (res is Map<String, dynamic>) {
        setState(() {
          _latest = res;
          _history.insert(0, res);
        });
        await LocalDatabase.instance.putCache('harvest_history', _history);
        await LocalDatabase.instance.putCache('latest_harvest_yield', {
          'crop': res['crop_name'],
          'yield_quintals': res['estimated_quantity_qtl'],
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _predicting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latest;
    final yieldQtl = latest?['estimated_quantity_qtl']?.toString() ?? '20';
    final cropName = latest?['crop_name']?.toString() ?? _cropCtrl.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Harvest Intelligence')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Crop Snapshot & Profile Details',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                            controller: _cropCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Crop Name')),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _areaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'Area (acres)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _sowingCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Sowing Date (YYYY-MM-DD, optional)'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
                  if (_imagePath != null && File(_imagePath!).existsSync()) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(_imagePath!),
                          height: 140, fit: BoxFit.cover),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!,
                        style: const TextStyle(
                            color: AppTheme.vermilion, fontSize: 12)),
                  ],
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _predicting ? null : _predict,
                    icon: _predicting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppTheme.pureWhite))
                        : const Icon(Icons.auto_graph),
                    label: Text(_predicting
                        ? 'Analyzing Readiness...'
                        : 'Predict Harvest & Yield'),
                  ),
                ],
              ),
            ),
          ),
          if (latest != null) ...[
            const SizedBox(height: 14),
            Card(
              color: AppTheme.bottleGreen,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppTheme.emerald,
                          child: Text(
                            '${latest['readiness_percent']}%',
                            style: const TextStyle(
                                color: AppTheme.pureWhite,
                                fontWeight: FontWeight.w900,
                                fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${latest['crop_name']} • ${latest['maturity_stage'] ?? 'Ready Check'}',
                                style: const TextStyle(
                                    color: AppTheme.pureWhite,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Harvest by ${latest['expected_harvest_date']} (${latest['days_to_harvest']} days)',
                                style: const TextStyle(color: AppTheme.bone),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              children: [
                                const Text('Est. Quantity',
                                    style: TextStyle(
                                        color: AppTheme.bone, fontSize: 11)),
                                Text('${latest['estimated_quantity_qtl']} qtl',
                                    style: const TextStyle(
                                        color: AppTheme.pureWhite,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              children: [
                                const Text('Yield / Acre',
                                    style: TextStyle(
                                        color: AppTheme.bone, fontSize: 11)),
                                Text(
                                    '${latest['estimated_yield_qtl_per_acre']} qtl',
                                    style: const TextStyle(
                                        color: AppTheme.pureWhite,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text((latest['quality_notes'] ?? '').toString(),
                        style: const TextStyle(
                            color: AppTheme.bone, fontSize: 12.5)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppTheme.pureWhite,
                              foregroundColor: AppTheme.bottleGreen,
                              side: const BorderSide(color: AppTheme.bone),
                            ),
                            onPressed: () => context.push(
                                '/storage?yield=$yieldQtl&crop=${Uri.encodeComponent(cropName)}'),
                            icon: const Icon(Icons.warehouse, size: 17),
                            label: const Text('Find Storage'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => context.push(
                                '/selling?yield=$yieldQtl&crop=${Uri.encodeComponent(cropName)}'),
                            icon: const Icon(Icons.storefront, size: 17),
                            label: const Text('Smart Sell'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text('Prediction History',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (_loadingHistory)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator()))
          else if (_history.isEmpty)
            const Card(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                        'No predictions yet. Run your first check above.')))
          else
            ..._history.map((h) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.emerald.withValues(alpha: 0.14),
                      child: Text('${h['readiness_percent']}%',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.emerald)),
                    ),
                    title: Text(
                        '${h['crop_name']} • ${h['estimated_quantity_qtl']} qtl',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        'Expected: ${h['expected_harvest_date']} • ${h['area_acres']} acres'),
                  ),
                )),
        ],
      ),
    );
  }
}
