import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/local_notification_helper.dart';
import '../../../data/services/location_helper.dart';
import '../../../data/services/voice_readout_service.dart';
import '../../../data/repositories/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/geo_radar_map.dart';
import '../../core/widgets/state_views.dart';

class DiseaseNetworkScreen extends StatefulWidget {
  const DiseaseNetworkScreen({super.key});

  @override
  State<DiseaseNetworkScreen> createState() => _DiseaseNetworkScreenState();
}

class _DiseaseNetworkScreenState extends State<DiseaseNetworkScreen> {
  final _tts = VoiceReadoutService();
  double _lat = 19.997;
  double _lng = 73.789;
  double _radiusKm = 50;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _alerts = [];

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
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
    try {
      final res = await context.read<OfflineSyncRepository>().fetchWithCache(
        'nearby_disease_alerts_${_radiusKm.toInt()}',
        '/alerts/nearby',
        query: {
          'lat': _lat.toString(),
          'lng': _lng.toString(),
          'radius_km': _radiusKm.toString(),
        },
      );
      if (!mounted) return;
      final list =
          ((res['alerts'] as List?) ?? []).cast<Map<String, dynamic>>();
      setState(() => _alerts = list);

      final highRisk = list
          .where(
              (a) => (a['severity'] ?? '').toString().toLowerCase() == 'high')
          .toList();
      if (highRisk.isNotEmpty) {
        await LocalNotificationHelper.showNotification(
          id: 4001,
          title: 'Nearby Outbreak Alert: ${highRisk.first['disease_name']}',
          body:
              '${highRisk.first['crop_name']} (${highRisk.first['distance_km']} km away)',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openReportDialog() async {
    final cropCtrl = TextEditingController(text: 'Onion');
    final diseaseCtrl = TextEditingController();
    final districtCtrl = TextEditingController(text: 'Nashik');
    final notesCtrl = TextEditingController();
    String severity = 'Medium';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Report Crop Disease Outbreak'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: cropCtrl,
                    decoration: const InputDecoration(labelText: 'Crop Name')),
                const SizedBox(height: 8),
                TextField(
                    controller: diseaseCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Disease / Pest Name')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: const ['Low', 'Medium', 'High']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setDialog(() => severity = v ?? 'Medium'),
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: districtCtrl,
                    decoration:
                        const InputDecoration(labelText: 'District / Taluka')),
                const SizedBox(height: 8),
                TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Observations / Notes')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (cropCtrl.text.trim().isEmpty ||
                    diseaseCtrl.text.trim().isEmpty) {
                  return;
                }
                final api = context.read<ApiClient>();
                Navigator.pop(ctx);
                try {
                  await api.post('/alerts/report', body: {
                    'crop_name': cropCtrl.text.trim(),
                    'disease_name': diseaseCtrl.text.trim(),
                    'severity': severity,
                    'district': districtCtrl.text.trim(),
                    'lat': _lat,
                    'lng': _lng,
                    'notes': notesCtrl.text.trim(),
                  });
                  await _load();
                } catch (_) {}
              },
              child: const Text('Submit Alert'),
            ),
          ],
        ),
      ),
    );
  }

  Color _sevColor(String s) => switch (s.toLowerCase()) {
        'high' => AppTheme.vermilion,
        'medium' => AppTheme.amberGlow,
        _ => AppTheme.emerald,
      };

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AuthController>().localeCode;
    final pins = _alerts
        .map(
          (a) => GeoPin(
            id: a['id'].toString(),
            label: '${a['disease_name']} (${a['crop_name']})',
            subtitle: (a['message'] ?? '').toString(),
            lat: double.tryParse(a['lat'].toString()) ?? _lat,
            lng: double.tryParse(a['lng'].toString()) ?? _lng,
            color: _sevColor((a['severity'] ?? 'medium').toString()),
            radiusKm: double.tryParse((a['radius_km'] ?? 10).toString()) ?? 10,
            distanceKm:
                double.tryParse((a['distance_km'] ?? 10).toString()) ?? 10,
          ),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Disease Alert Network'),
        actions: [
          IconButton(
            tooltip: 'Scan Crop First',
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () => context.push('/crops?tab=health'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openReportDialog,
        icon: const Icon(Icons.campaign),
        label: const Text('Report Disease'),
      ),
      body: AsyncStateView(
        isLoading: _loading,
        error: _error,
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Search Radius',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  Wrap(
                    spacing: 6,
                    children: [15.0, 25.0, 50.0, 100.0].map((r) {
                      return ChoiceChip(
                        label: Text('${r.toInt()} km'),
                        selected: _radiusKm == r,
                        onSelected: (_) {
                          setState(() => _radiusKm = r);
                          _load();
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GeoRadarMap(
                  centerLat: _lat,
                  centerLng: _lng,
                  pins: pins,
                  radiusKm: _radiusKm),
              const SizedBox(height: 14),
              Text('Nearby Outbreaks (${_alerts.length})',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              ..._alerts.map((a) {
                final sev = (a['severity'] ?? 'Medium').toString();
                final steps =
                    ((a['preventive_steps'] as List?) ?? []).cast<dynamic>();
                final c = _sevColor(sev);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${a['disease_name']} • ${a['crop_name']}',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.bottleGreen),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                  color: c.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(99)),
                              child: Text(sev,
                                  style: TextStyle(
                                      color: c,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${a['district']} • ${a['distance_km']} km away • ${a['report_count'] ?? 1} reports',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.walnutBrown,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text((a['message'] ?? '').toString()),
                        if (steps.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text('Preventive Steps:',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ...steps.map((s) => Text('• $s',
                              style: const TextStyle(fontSize: 12.5))),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => _tts.speak(
                                '${a['disease_name']} on ${a['crop_name']}. ${a['message']}',
                                languageCode: lang),
                            icon: const Icon(Icons.volume_up, size: 17),
                            label: const Text('Listen'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
