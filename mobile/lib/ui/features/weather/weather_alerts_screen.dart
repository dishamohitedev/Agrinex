import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class WeatherAlertsScreen extends StatefulWidget {
  const WeatherAlertsScreen({super.key});

  @override
  State<WeatherAlertsScreen> createState() => _WeatherAlertsScreenState();
}

class _WeatherAlertsScreenState extends State<WeatherAlertsScreen> {
  Map<String, dynamic>? _wx;
  Map<String, dynamic>? _prefs;
  Map<String, dynamic>? _insurance;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sync = context.read<OfflineSyncRepository>();
      final wx = await sync.fetchWithCache('weather_alerts', '/weather-alerts');
      final prefs = await sync.fetchWithCache(
          'alert_prefs', '/weather-alerts/preferences');
      final ins = await sync.fetchWithCache(
          'insurance_info', '/weather-alerts/insurance');
      if (mounted) {
        setState(() {
          _wx = wx;
          _prefs = prefs;
          _insurance = ins;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _togglePref(String key, bool val) async {
    setState(() => _prefs?[key] = val);
    await context
        .read<ApiClient>()
        .put('/weather-alerts/preferences', body: {key: val});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final alerts = (_wx?['alerts'] as List<dynamic>?) ?? [];
    final forecast = (_wx?['forecast_7d'] as List<dynamic>?) ?? [];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.weatherAlertsTitle)),
      body: AsyncStateView(
        isLoading: _loading,
        error: _error,
        onRetry: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (alerts.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No severe weather risk alerts right now.'),
                ),
              )
            else
              ...alerts.map((raw) {
                final a = raw as Map<String, dynamic>;
                return Card(
                  color: AppTheme.vermilion.withValues(alpha: 0.10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((a['title'] ?? '').toString(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.vermilion)),
                        const SizedBox(height: 4),
                        Text((a['message'] ?? '').toString()),
                        const SizedBox(height: 4),
                        Text('What to do: ${a['action_advice']}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            Text('7-Day Forecast',
                style: Theme.of(context).textTheme.titleMedium),
            ...forecast.map((raw) {
              final d = raw as Map<String, dynamic>;
              return Card(
                child: ListTile(
                  title: Text('${d['date']}'),
                  subtitle: Text(
                      'Temp: ${d['temp_min']}° - ${d['temp_max']}°C | Humidity: ${d['relative_humidity']}%'),
                  trailing: Text('${d['precipitation']} mm'),
                ),
              );
            }),
            if (_prefs != null) ...[
              const SizedBox(height: 14),
              Text(l10n.alertPrefsTitle,
                  style: Theme.of(context).textTheme.titleMedium),
              SwitchListTile(
                title: const Text('Heavy Rain Alerts'),
                value: _prefs!['heavy_rain'] == true,
                onChanged: (v) => _togglePref('heavy_rain', v),
              ),
              SwitchListTile(
                title: const Text('Heatwave & Frost Alerts'),
                value: _prefs!['heatwave'] == true,
                onChanged: (v) => _togglePref('heatwave', v),
              ),
              SwitchListTile(
                title: const Text('SMS Fallback for Critical Alerts'),
                value: _prefs!['sms_critical_fallback'] == true,
                onChanged: (v) => _togglePref('sms_critical_fallback', v),
              ),
            ],
            if (_insurance != null) ...[
              const SizedBox(height: 14),
              Text(l10n.insuranceInfoTitle,
                  style: Theme.of(context).textTheme.titleMedium),
              Text((_insurance!['disclaimer'] ?? '').toString(),
                  style: const TextStyle(fontSize: 12)),
              ...((_insurance!['schemes'] as List<dynamic>?) ?? []).map((raw) {
                final s = raw as Map<String, dynamic>;
                return Card(
                  child: ListTile(
                    title: Text((s['name'] ?? '').toString()),
                    subtitle: Text(
                        '${s['premium_rates']}\nDeadlines: ${s['typical_deadlines']}\nHelpline: ${s['helpline']}'),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
