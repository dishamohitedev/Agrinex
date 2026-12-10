import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/repositories/auth_controller.dart';
import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/local_database.dart';
import '../../../data/services/location_helper.dart';
import '../../../data/services/voice_readout_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class SmartSellingScreen extends StatefulWidget {
  const SmartSellingScreen({super.key, this.initialYield, this.initialCrop});

  final double? initialYield;
  final String? initialCrop;

  @override
  State<SmartSellingScreen> createState() => _SmartSellingScreenState();
}

class _SmartSellingScreenState extends State<SmartSellingScreen> {
  final _cropCtrl = TextEditingController(text: 'Soybean');
  final _yieldCtrl = TextEditingController(text: '20');
  final _tts = VoiceReadoutService();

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
    _cropCtrl.dispose();
    _yieldCtrl.dispose();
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
        'selling_${crop}_${y.toInt()}',
        '/selling/recommendations',
        query: {
          'crop': crop,
          'yield_quintals': y.toString(),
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
    final lang = context.watch<AuthController>().localeCode;
    final bestMandi = _data?['best_mandi'] as Map<String, dynamic>?;
    final trend =
        ((_data?['price_trend'] as List?) ?? []).cast<Map<String, dynamic>>();
    final mandis =
        ((_data?['mandis'] as List?) ?? []).cast<Map<String, dynamic>>();
    final buyers =
        ((_data?['direct_buyers'] as List?) ?? []).cast<Map<String, dynamic>>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Selling'),
        actions: [
          if (_data != null)
            IconButton(
              icon: const Icon(Icons.volume_up),
              onPressed: () => _tts.speak(
                  (_data?['recommended_strategy'] ?? '').toString(),
                  languageCode: lang),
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
                                    const InputDecoration(labelText: 'Crop'))),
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
                      icon: const Icon(Icons.analytics_outlined, size: 18),
                      label: const Text('Analyze Market & Mandis'),
                    ),
                  ],
                ),
              ),
            ),
            if (_data != null) ...[
              const SizedBox(height: 12),
              Card(
                color: AppTheme.bottleGreen,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Best Mandi: ${bestMandi?['name'] ?? ''}',
                        style: const TextStyle(
                            color: AppTheme.pureWhite,
                            fontSize: 17,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Best Date: ${_data?['best_selling_date']} • Peak Forecast: Rs. ${(_data?['predicted_peak_price_per_qtl'] as num?)?.toInt() ?? 0}/qtl',
                        style: const TextStyle(
                            color: AppTheme.bone, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Expected Revenue: Rs. ${(_data?['expected_revenue_inr'] as num?)?.toInt() ?? 0}',
                        style: const TextStyle(
                            color: AppTheme.amberGlow,
                            fontSize: 20,
                            fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      Text((_data?['recommended_strategy'] ?? '').toString(),
                          style: const TextStyle(
                              color: AppTheme.bone, fontSize: 12.5)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('14-Day Price Trend & Forecast',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 150,
                        width: double.infinity,
                        child: CustomPaint(painter: _PriceTrendPainter(trend)),
                      ),
                      const SizedBox(height: 6),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.circle,
                              size: 10, color: AppTheme.bottleGreen),
                          SizedBox(width: 4),
                          Text('Past 7d  ', style: TextStyle(fontSize: 11)),
                          Icon(Icons.circle, size: 10, color: AppTheme.emerald),
                          SizedBox(width: 4),
                          Text('Forecast 7d', style: TextStyle(fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Compare Mandis (Price vs Distance)',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              ...mandis.map((m) => Card(
                    child: ListTile(
                      title: Text('${m['name']} (${m['distance_km']} km)',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(
                          'Rate: Rs. ${(m['price_per_qtl'] as num).toInt()}/qtl • Transport: Rs. ${(m['transport_cost_inr'] as num).toInt()}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Rs. ${(m['net_revenue_inr'] as num).toInt()}',
                              style: const TextStyle(
                                  color: AppTheme.emerald,
                                  fontWeight: FontWeight.w900)),
                          const Text('Net Revenue',
                              style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 14),
              Text('Direct Bulk Buyers (Hotels & Co-ops)',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              ...buyers.map((b) => Card(
                    child: ListTile(
                      title: Text((b['name'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(
                          '${b['buyer_type']} • ${b['location']}\nOffer: Rs. ${(b['offer_price_per_qtl'] as num).toInt()}/qtl (Min ${b['min_qtl']} qtl)'),
                      isThreeLine: true,
                      trailing: ElevatedButton.icon(
                        onPressed: () => launchUrl(Uri(
                            scheme: 'tel',
                            path: (b['phone'] ?? '').toString())),
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('Connect'),
                      ),
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceTrendPainter extends CustomPainter {
  _PriceTrendPainter(this.points);
  final List<Map<String, dynamic>> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final prices =
        points.map((p) => (p['price_inr'] as num).toDouble()).toList();
    final minP = prices.reduce(math.min) * 0.98;
    final maxP = prices.reduce(math.max) * 1.02;
    final span = math.max(1.0, maxP - minP);

    Offset pt(int i) {
      final x = (i / (points.length - 1)) * (size.width - 16) + 8;
      final y =
          size.height - 18 - ((prices[i] - minP) / span) * (size.height - 32);
      return Offset(x, y);
    }

    for (var i = 0; i < points.length - 1; i++) {
      final isForecast = points[i + 1]['is_forecast'] == true;
      final paint = Paint()
        ..color = isForecast ? AppTheme.emerald : AppTheme.bottleGreen
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pt(i), pt(i + 1), paint);
    }

    for (var i = 0; i < points.length; i++) {
      final isForecast = points[i]['is_forecast'] == true;
      canvas.drawCircle(
        pt(i),
        3.8,
        Paint()..color = isForecast ? AppTheme.emerald : AppTheme.bottleGreen,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PriceTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}
