import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class CropsHubScreen extends StatefulWidget {
  const CropsHubScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<CropsHubScreen> createState() => _CropsHubScreenState();
}

class _CropsHubScreenState extends State<CropsHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  Map<String, dynamic>? _cropPlan;
  Map<String, dynamic>? _sowingPlan;
  String _selectedCrop = 'Soybean';
  bool _loadingPlan = true;
  String? _planError;

  // Crop health scan state
  final List<String> _pickedImages = [];
  Map<String, dynamic>? _scanResult;
  bool _scanning = false;
  String? _scanMessage;

  @override
  void initState() {
    super.initState();
    _tabs =
        TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadPlans();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loadingPlan = true;
      _planError = null;
    });
    try {
      final sync = context.read<OfflineSyncRepository>();
      final plan = await sync.fetchWithCache('crop_plan', '/sowing/crop-plan');
      final sowing = await sync.fetchWithCache(
          'sowing_$_selectedCrop', '/sowing/plan',
          query: {'crop_name': _selectedCrop});
      if (mounted) {
        setState(() {
          _cropPlan = plan;
          _sowingPlan = sowing;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _planError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingPlan = false);
    }
  }

  Future<void> _pickLeafPhoto(ImageSource source) async {
    if (_pickedImages.length >= 3) return;
    final picker = ImagePicker();
    // Compress on device (~1 MP maxWidth 1024, quality 78) before upload
    final file = await picker.pickImage(
        source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 78);
    if (file != null && mounted) {
      setState(() => _pickedImages.add(file.path));
    }
  }

  Future<void> _runScan() async {
    if (_pickedImages.isEmpty) return;
    final api = context.read<ApiClient>();
    final syncRepo = context.read<OfflineSyncRepository>();
    setState(() {
      _scanning = true;
      _scanMessage = null;
      _scanResult = null;
    });
    try {
      final res = await api.uploadMultipart(
        '/disease/detect',
        fileField: 'image',
        filePath: _pickedImages.first,
        extraFilePaths: _pickedImages.skip(1).toList(),
        fields: {'crop_name': _selectedCrop},
      ) as Map<String, dynamic>;
      if (mounted) setState(() => _scanResult = res);
    } on ApiException catch (e) {
      if (e.statusCode == 0 || e.statusCode == 408) {
        await syncRepo.queueCropScan(
          farmId: _cropPlan?['farm_id']?.toString(),
          cropName: _selectedCrop,
          imagePaths: List<String>.from(_pickedImages),
        );
        if (mounted) {
          setState(() => _scanMessage =
              'No internet connection. Photos queued and will upload automatically when online.');
        }
      } else if (mounted) {
        setState(() => _scanMessage = e.message);
      }
    } catch (_) {
      await syncRepo.queueCropScan(
        farmId: _cropPlan?['farm_id']?.toString(),
        cropName: _selectedCrop,
        imagePaths: List<String>.from(_pickedImages),
      );
      if (mounted) {
        setState(() => _scanMessage =
            'Connection unavailable. Photos queued and will upload automatically when online.');
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabCrops),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: 18),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: l10n.cropPlanningTitle),
            Tab(text: l10n.smartSowingTitle),
            Tab(text: l10n.cropHealthTitle),
          ],
        ),
      ),
      body: Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _buildCropPlanningTab(),
                _buildSowingTab(),
                _buildCropHealthTab(l10n),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCropPlanningTab() {
    return AsyncStateView(
      isLoading: _loadingPlan,
      error: _planError,
      onRetry: _loadPlans,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_cropPlan != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Season: ${_cropPlan!['season']} • Area: ${(_cropPlan!['area_acres'] as num).toStringAsFixed(2)} acres',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ...((_cropPlan?['plans'] as List<dynamic>?) ?? []).map((raw) {
            final p = raw as Map<String, dynamic>;
            final profit = p['expected_profit_inr'] as Map<String, dynamic>;
            final inv = p['investment_estimate'] as Map<String, dynamic>;
            final risk = p['risk'] as Map<String, dynamic>;
            final schemes = (p['matching_schemes'] as List<dynamic>?) ?? [];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${p['crop_name']} (${p['season']})',
                            style: Theme.of(context).textTheme.titleMedium),
                        Chip(label: Text('Risk: ${risk['level']}')),
                      ],
                    ),
                    Text(
                        'Varieties: ${(p['seed_varieties'] as List<dynamic>).join(', ')}'),
                    const SizedBox(height: 6),
                    Text(
                        'Investment: Rs. ${inv['total_inr']} (Rs. ${inv['per_acre_inr']}/acre)'),
                    Text(
                      'Profit Range: Rs. ${profit['low']} to Rs. ${profit['high']} (Likely: Rs. ${profit['likely']})',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: AppTheme.emerald),
                    ),
                    const SizedBox(height: 4),
                    Text('Why: ${(risk['reasons'] as List<dynamic>).join(' ')}',
                        style: const TextStyle(fontSize: 13)),
                    if (schemes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                          'Eligible Schemes: ${schemes.map((s) => s['name']).join(', ')}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amberGlow)),
                    ],
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () {
                        setState(
                            () => _selectedCrop = p['crop_name'].toString());
                        _tabs.animateTo(1);
                        _loadPlans();
                      },
                      child: const Text('Open Smart Sowing Plan'),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSowingTab() {
    return AsyncStateView(
      isLoading: _loadingPlan,
      error: _planError,
      onRetry: _loadPlans,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedCrop,
            decoration: const InputDecoration(labelText: 'Selected Crop'),
            items: const [
              'Soybean',
              'Rice',
              'Wheat',
              'Cotton',
              'Maize',
              'Chickpea',
              'Onion',
              'Moong (Green Gram)'
            ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() => _selectedCrop = v);
                _loadPlans();
              }
            },
          ),
          const SizedBox(height: 12),
          if (_sowingPlan != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        'Best Sowing Date: ${_sowingPlan!['best_sowing_date']}',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    Text(
                        'Alternate Dates: ${(_sowingPlan!['alternate_dates'] as List<dynamic>).join(', ')}'),
                    const Divider(height: 20),
                    Text(
                        'Seed Quantity: ${_sowingPlan!['seed_quantity']['amount']} ${_sowingPlan!['seed_quantity']['unit']}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                        'Seed Treatment: ${_sowingPlan!['seed_treatment']['treatment']}'),
                    Text('Dose: ${_sowingPlan!['seed_treatment']['dose']}'),
                    const SizedBox(height: 8),
                    Text(
                      _sowingPlan!['seed_treatment']['verification_note']
                          .toString(),
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.warmAmber),
                    ),
                    const Divider(height: 20),
                    ...((_sowingPlan!['weather_advisories']
                                as List<dynamic>?) ??
                            [])
                        .map((a) => Text('• $a')),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCropHealthTab(AppLocalizations l10n) {
    final pestRef =
        _scanResult?['pesticide_reference'] as Map<String, dynamic>?;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: AppTheme.bone,
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.center_focus_strong, color: AppTheme.emerald),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Camera guidance: Fill the frame with the affected leaf in bright daylight. You can attach up to 3 photos.',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.bottleGreen),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _pickedImages.length >= 3
                    ? null
                    : () => _pickLeafPhoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: Text(l10n.takePhoto),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickedImages.length >= 3
                    ? null
                    : () => _pickLeafPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: Text(l10n.pickGallery),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_pickedImages.isNotEmpty) ...[
          Text('Selected photos (${_pickedImages.length}/3):'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _pickedImages
                .asMap()
                .entries
                .map((e) => Chip(
                      label: Text('Photo ${e.key + 1}'),
                      onDeleted: () =>
                          setState(() => _pickedImages.removeAt(e.key)),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _scanning ? null : _runScan,
            child: _scanning
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Analyze Crop Health'),
          ),
        ],
        if (_scanMessage != null)
          Card(
            color: const Color(0xFFFEF3C7),
            child: Padding(
                padding: const EdgeInsets.all(14), child: Text(_scanMessage!)),
          ),
        if (_scanResult != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${_scanResult!['disease_name']}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Chip(
                          label: Text(
                              '${_scanResult!['confidence']}% confidence')),
                    ],
                  ),
                  if (_scanResult!['consult_expert'] == true)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.vermilion.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(l10n.consultExpertBadge,
                          style: const TextStyle(
                              color: AppTheme.vermilion,
                              fontWeight: FontWeight.w800)),
                    ),
                  if (_scanResult!['deficiency'] != null)
                    Text('Possible Deficiency: ${_scanResult!['deficiency']}'),
                  Text(
                      'Estimated Treatment Cost: Rs. ${_scanResult!['estimated_cost_inr'] ?? 0}'),
                  const Divider(height: 18),
                  ...((_scanResult!['recommendation'] as List<dynamic>?) ?? [])
                      .map((r) => Text('• $r')),
                  if (pestRef != null) ...[
                    const Divider(height: 18),
                    Text(l10n.safetyNoteTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('Vetted Reference: ${pestRef['vetted_chemical']}'),
                    Text('Dose: ${pestRef['dose']}'),
                    Text(
                        'Waiting Period: ${pestRef['waiting_period_days']} days'),
                    Text(pestRef['safety_note'].toString(),
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.warmAmber)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
