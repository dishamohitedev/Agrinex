import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/local_database.dart';
import '../../../data/services/location_helper.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/geo_radar_map.dart';
import '../../core/widgets/state_views.dart';

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key, this.initialYield, this.initialCrop});

  final double? initialYield;
  final String? initialCrop;

  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  final _yieldCtrl = TextEditingController(text: '20');
  final _cropCtrl = TextEditingController(text: 'Soybean');
  bool _mapView = false;
  bool _loading = true;
  String? _error;
  double _lat = 19.997;
  double _lng = 73.789;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  @override
  void dispose() {
    _yieldCtrl.dispose();
    _cropCtrl.dispose();
    super.dispose();
  }

  Future<void> _setup() async {
    if (widget.initialYield != null) {
      _yieldCtrl.text = widget.initialYield!.toStringAsFixed(1);
    }
    if (widget.initialCrop != null && widget.initialCrop!.isNotEmpty) {
      _cropCtrl.text = widget.initialCrop!;
    } else {
      final latest =
          await LocalDatabase.instance.getCache('latest_harvest_yield');
      if (latest is Map<String, dynamic>) {
        if (widget.initialYield == null && latest['yield_quintals'] != null) {
          _yieldCtrl.text = latest['yield_quintals'].toString();
        }
        if ((latest['crop'] ?? '').toString().isNotEmpty) {
          _cropCtrl.text = latest['crop'].toString();
        }
      }
    }
    try {
      final loc = await LocationHelper.detectCurrentLocation();
      _lat = loc.latitude;
      _lng = loc.longitude;
    } catch (_) {}
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final y = double.tryParse(_yieldCtrl.text.trim()) ?? 20.0;
    final crop =
        _cropCtrl.text.trim().isEmpty ? 'Soybean' : _cropCtrl.text.trim();
    try {
      final res = await context.read<OfflineSyncRepository>().fetchWithCache(
        'storage_${crop}_${y.toInt()}',
        '/storage/nearby',
        query: {
          'yield_quintals': y.toString(),
          'crop': crop,
          'lat': _lat.toString(),
          'lng': _lng.toString(),
        },
      );
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehouses =
        ((_data?['warehouses'] as List?) ?? []).cast<Map<String, dynamic>>();
    final warnings =
        ((_data?['spoilage_warnings'] as List?) ?? []).cast<dynamic>();
    final pins = warehouses
        .map(
          (w) => GeoPin(
            id: w['id'].toString(),
            label: (w['name'] ?? '').toString(),
            subtitle:
                '${w['storage_type']} • Rs. ${(w['rate_per_qtl_per_month'] as num).toInt()}/qtl/mo',
            lat: double.tryParse(w['lat'].toString()) ?? _lat,
            lng: double.tryParse(w['lng'].toString()) ?? _lng,
            color: w['recommended'] == true
                ? AppTheme.emerald
                : AppTheme.bottleGreen,
            distanceKm: double.tryParse(w['distance_km'].toString()) ?? 10,
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Storage Management'),
        actions: [
          IconButton(
            tooltip: _mapView ? 'List View' : 'Map View',
            icon: Icon(_mapView ? Icons.view_list : Icons.map_outlined),
            onPressed: () => setState(() => _mapView = !_mapView),
          ),
        ],
      ),
      body: AsyncStateView(
        isLoading: _loading,
        error: _error,
        onRetry: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                              controller: _cropCtrl,
                              decoration:
                                  const InputDecoration(labelText: 'Crop')),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _yieldCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Yield (quintals)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Find Nearby Storage'),
                    ),
                  ],
                ),
              ),
            ),
            if (warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.amberGlow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppTheme.amberGlow.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: AppTheme.walnutBrown, size: 18),
                        SizedBox(width: 6),
                        Text('Spoilage Warnings',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ...warnings.map((w) =>
                        Text('• $w', style: const TextStyle(fontSize: 12.5))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_mapView) ...[
              GeoRadarMap(
                  centerLat: _lat, centerLng: _lng, pins: pins, radiusKm: 120),
              const SizedBox(height: 12),
            ],
            Text('Nearby Warehouses & Cold Storages (${warehouses.length})',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...warehouses.map((w) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                (w['name'] ?? '').toString(),
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.bottleGreen),
                              ),
                            ),
                            if (w['recommended'] == true)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: AppTheme.emerald
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(99)),
                                child: const Text('Recommended',
                                    style: TextStyle(
                                        color: AppTheme.emerald,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                            '${w['storage_type']} • ${w['district']} • ${w['distance_km']} km away'),
                        const SizedBox(height: 6),
                        Text(
                          'Available: ${w['available_capacity_qtl']} qtl • Rate: Rs. ${(w['rate_per_qtl_per_month'] as num).toInt()}/qtl/mo',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Est. Cost (2 mo): Rs. ${(w['estimated_total_cost_inr'] as num).toInt()}',
                              style: const TextStyle(
                                  color: AppTheme.emerald,
                                  fontWeight: FontWeight.w900),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => launchUrl(Uri(
                                  scheme: 'tel',
                                  path: (w['phone'] ?? '').toString())),
                              icon: const Icon(Icons.call, size: 16),
                              label: const Text('Call'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
