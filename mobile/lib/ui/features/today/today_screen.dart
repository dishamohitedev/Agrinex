import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_controller.dart';
import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/voice_readout_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final VoiceReadoutService _tts = VoiceReadoutService();
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _farms = [];
  String? _selectedFarmId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final syncRepo = context.read<OfflineSyncRepository>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      try {
        final rawFarms =
            await syncRepo.fetchListWithCache('farms_list', '/farms');
        _farms = rawFarms.cast<Map<String, dynamic>>();
      } catch (_) {}

      final selected = _selectedFarmId ??
          (_farms.isNotEmpty ? _farms.first['id'].toString() : null);
      if (_farms.isNotEmpty &&
          !_farms.any((f) => f['id'].toString() == selected)) {
        _selectedFarmId = _farms.first['id'].toString();
      } else {
        _selectedFarmId = selected;
      }

      final cacheKey = _selectedFarmId != null
          ? 'today_dashboard_$_selectedFarmId'
          : 'today_dashboard';
      final res = await syncRepo.fetchWithCache(
        cacheKey,
        '/today',
        query: _selectedFarmId != null ? {'farm_id': _selectedFarmId!} : null,
      );
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _speakSummary(String langCode) {
    final wx = _data?['weather_summary'] as Map<String, dynamic>?;
    final irr = _data?['irrigation_status'] as Map<String, dynamic>?;
    final items = (_data?['urgent_items'] as List<dynamic>?) ?? [];
    final summary = StringBuffer();
    if (wx != null) {
      summary.write(
          'Today temperature ${wx['temp_min']} to ${wx['temp_max']} degrees, rainfall ${wx['precipitation']} millimeters. ');
    }
    if (irr != null) {
      summary.write('Water stress is ${irr['stress_level']}. ');
    }
    for (final item in items.take(3)) {
      summary.write('${item['title']}. ${item['subtitle']}. ');
    }
    _tts.speak(summary.toString(), languageCode: langCode);
  }

  Color _severityColor(String severity) => switch (severity) {
        'critical' || 'high' => AppTheme.vermilion,
        'medium' => AppTheme.amberGlow,
        _ => AppTheme.emerald,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthController>();
    final name =
        (auth.user?.name.isNotEmpty ?? false) ? auth.user!.name : 'Farmer';

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              color: AppTheme.pureWhite,
              padding: const EdgeInsets.all(3),
              child: Image.asset('assets/images/app_logo.png',
                  fit: BoxFit.contain),
            ),
          ),
        ),
        title: Text(l10n.todayGreeting(name)),
        actions: [
          IconButton(
            tooltip: l10n.voiceReadout,
            icon: const Icon(Icons.volume_up),
            onPressed:
                _data == null ? null : () => _speakSummary(auth.localeCode),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(
            child: AsyncStateView(
              isLoading: _loading,
              error: _error,
              onRetry: _load,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_farms.isNotEmpty) ...[
                      _buildFarmSelector(),
                      const SizedBox(height: 12),
                    ],
                    _buildWeatherAndIrrigationRow(l10n),
                    const SizedBox(height: 14),
                    _buildQuickActions(l10n),
                    const SizedBox(height: 16),
                    _buildSmartModulesSection(l10n),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.urgentActionsTitle,
                            style: Theme.of(context).textTheme.titleLarge),
                        TextButton(
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.tangerine),
                          onPressed: () => context.push('/weather'),
                          child: Text(l10n.seeAll,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                    ..._buildUrgentCards(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFarmSelector() {
    final activeFarm = _farms.firstWhere(
      (f) => f['id'].toString() == _selectedFarmId,
      orElse: () => _farms.first,
    );
    final location = [
      (activeFarm['village'] ?? '').toString(),
      (activeFarm['district'] ?? '').toString(),
    ].where((s) => s.isNotEmpty).join(', ');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.agriculture, color: AppTheme.emerald, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: _farms.length > 1
                  ? DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: activeFarm['id'].toString(),
                        items: _farms.map((f) {
                          final fid = f['id'].toString();
                          final fname = (f['name'] ?? 'Farm').toString();
                          final area =
                              '${f['area_value'] ?? ''} ${f['area_unit'] ?? ''}'
                                  .trim();
                          return DropdownMenuItem(
                            value: fid,
                            child: Text(
                              area.isNotEmpty ? '$fname ($area)' : fname,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.bottleGreen,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null && val != _selectedFarmId) {
                            setState(() => _selectedFarmId = val);
                            _load();
                          }
                        },
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${activeFarm['name'] ?? 'My Farm'} (${activeFarm['area_value'] ?? ''} ${activeFarm['area_unit'] ?? ''})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.bottleGreen,
                            fontSize: 14,
                          ),
                        ),
                        if (location.isNotEmpty)
                          Text(
                            location,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.walnutBrown),
                          ),
                      ],
                    ),
            ),
            IconButton(
              tooltip: 'Manage Farms',
              icon:
                  const Icon(Icons.tune, size: 18, color: AppTheme.walnutBrown),
              onPressed: () => context.go('/farm'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherAndIrrigationRow(AppLocalizations l10n) {
    final wx = _data?['weather_summary'] as Map<String, dynamic>?;
    final irr = _data?['irrigation_status'] as Map<String, dynamic>?;
    final nextIrr = irr?['next_irrigation'] as Map<String, dynamic>?;
    final monsoon = (irr?['monsoon_transition_mode'] as bool?) ?? false;

    return Column(
      children: [
        if (monsoon)
          Card(
            color: AppTheme.bone,
            child: ListTile(
              leading: const Icon(Icons.thunderstorm, color: AppTheme.emerald),
              title: Text(
                l10n.monsoonBanner,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppTheme.bottleGreen),
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.bottleGreen, AppTheme.emerald],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.wb_sunny_outlined,
                            color: AppTheme.tangerine, size: 20),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.weatherSummary,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.bone),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      wx != null
                          ? '${wx['temp_min']}° - ${wx['temp_max']}°C'
                          : '--',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.pureWhite),
                    ),
                    Text(
                      wx != null ? 'Rain: ${wx['precipitation']} mm' : '',
                      style:
                          const TextStyle(color: AppTheme.bone, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                margin: EdgeInsets.zero,
                color: AppTheme.bone,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/irrigation'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.water_drop,
                                color: AppTheme.emerald, size: 20),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.waterStress,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.walnutBrown),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          irr != null
                              ? '${irr['stress_level']} (${irr['water_stress_score']}%)'
                              : '--',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.bottleGreen),
                        ),
                        Text(
                          nextIrr?['date'] != null
                              ? '${l10n.nextIrrigation}: ${nextIrr!['date']}'
                              : 'No rush today',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.walnutBrown),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActions(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.quickActionsTitle,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.camera_alt,
                label: l10n.scanPlant,
                bgColor: AppTheme.emerald,
                fgColor: AppTheme.pureWhite,
                onTap: () => context.go('/crops?tab=health'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.currency_rupee,
                label: l10n.logExpense,
                bgColor: AppTheme.tangerine,
                fgColor: AppTheme.pureWhite,
                onTap: () => context.go('/money'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.opacity,
                label: l10n.logIrrigation,
                bgColor: AppTheme.sageGreen,
                fgColor: AppTheme.pureWhite,
                onTap: () => context.push('/irrigation'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildUrgentCards() {
    final items = (_data?['urgent_items'] as List<dynamic>?) ?? [];
    if (items.isEmpty) {
      return [
        Card(
          color: AppTheme.pureWhite,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.sageGreen),
                SizedBox(width: 10),
                Expanded(
                    child: Text(
                        'All clear today! Keep monitoring your field and logging expenses.')),
              ],
            ),
          ),
        ),
      ];
    }
    return items.map((raw) {
      final item = raw as Map<String, dynamic>;
      final sev = (item['severity'] ?? 'medium').toString();
      final color = _severityColor(sev);
      return Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(Icons.priority_high, color: color),
          ),
          title: Text((item['title'] ?? '').toString(),
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text((item['subtitle'] ?? '').toString()),
          trailing: Icon(Icons.chevron_right, color: color),
          onTap: () {
            final route = (item['route'] ?? '/today').toString();
            if (route == '/money' || route == '/crops' || route == '/farm') {
              context.go(route);
            } else {
              context.push(route);
            }
          },
        ),
      );
    }).toList();
  }

  Widget _buildSmartModulesSection(AppLocalizations l10n) {
    final modules = [
      (
        Icons.coronavirus_outlined,
        l10n.diseaseNetworkTitle,
        '/disease-network',
        AppTheme.vermilion
      ),
      (
        Icons.handyman_outlined,
        l10n.marketplaceTitle,
        '/marketplace',
        AppTheme.emerald
      ),
      (Icons.auto_graph, l10n.harvestTitle, '/harvest', AppTheme.bottleGreen),
      (
        Icons.warehouse_outlined,
        l10n.storageTitle,
        '/storage',
        AppTheme.walnutBrown
      ),
      (
        Icons.storefront_outlined,
        l10n.smartSellingTitle,
        '/selling',
        AppTheme.amberGlow
      ),
      (
        Icons.forum_outlined,
        l10n.communityTitle,
        '/community',
        AppTheme.emerald
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Smart Farm Services',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.35,
          children: modules.map((m) {
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => context.push(m.$3),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.pureWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppTheme.walnutBrown.withValues(alpha: 0.14)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: m.$4.withValues(alpha: 0.14),
                      child: Icon(m.$1, size: 18, color: m.$4),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m.$2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.bottleGreen),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: fgColor, size: 26),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w800, color: fgColor),
            ),
          ],
        ),
      ),
    );
  }
}
