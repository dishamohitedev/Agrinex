import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String get _category => _tabs.index == 0 ? 'labour' : 'equipment';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res =
          await context.read<OfflineSyncRepository>().fetchListWithCache(
        'marketplace_$_category',
        '/marketplace/listings',
        query: {
          'category': _category,
          if (_searchCtrl.text.trim().isNotEmpty)
            'query': _searchCtrl.text.trim(),
        },
      );
      if (mounted) setState(() => _items = res.cast<Map<String, dynamic>>());
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    await launchUrl(uri);
  }

  Future<void> _rateListing(Map<String, dynamic> item) async {
    int rating = 5;
    final commentCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('Rate ${item['provider_name']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    icon: Icon(i < rating ? Icons.star : Icons.star_border,
                        color: AppTheme.amberGlow),
                    onPressed: () => setDialog(() => rating = i + 1),
                  ),
                ),
              ),
              TextField(
                  controller: commentCtrl,
                  decoration: const InputDecoration(labelText: 'Review note')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final api = context.read<ApiClient>();
                Navigator.pop(ctx);
                try {
                  await api.post(
                    '/marketplace/listings/${item['id']}/review',
                    body: {
                      'rating': rating,
                      'comment': commentCtrl.text.trim()
                    },
                  );
                  await _load();
                } catch (_) {}
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createListingDialog() async {
    final providerCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final typeCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '500');
    final phoneCtrl = TextEditingController();
    final districtCtrl = TextEditingController(text: 'Nashik');
    String cat = _category;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('List Your Service'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: cat,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(
                        value: 'labour', child: Text('Farm Labour Crew')),
                    DropdownMenuItem(
                        value: 'equipment', child: Text('Tractor / Equipment')),
                  ],
                  onChanged: (v) => setDialog(() => cat = v ?? 'labour'),
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: providerCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Provider / Crew Name')),
                const SizedBox(height: 8),
                TextField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Service Title')),
                const SizedBox(height: 8),
                TextField(
                    controller: typeCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Work / Equipment Type')),
                const SizedBox(height: 8),
                TextField(
                    controller: rateCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Rate (Rs.)')),
                const SizedBox(height: 8),
                TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Phone Number')),
                const SizedBox(height: 8),
                TextField(
                    controller: districtCtrl,
                    decoration: const InputDecoration(labelText: 'District')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (providerCtrl.text.trim().isEmpty ||
                    titleCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                final api = context.read<ApiClient>();
                Navigator.pop(ctx);
                try {
                  await api.post('/marketplace/listings', body: {
                    'provider_name': providerCtrl.text.trim(),
                    'category': cat,
                    'title': titleCtrl.text.trim(),
                    'work_or_type': typeCtrl.text.trim().isEmpty
                        ? 'General'
                        : typeCtrl.text.trim(),
                    'rate_inr': double.tryParse(rateCtrl.text) ?? 500,
                    'rate_unit': cat == 'labour' ? 'worker/day' : 'hour',
                    'phone': phoneCtrl.text.trim(),
                    'district': districtCtrl.text.trim(),
                  });
                  await _load();
                } catch (_) {}
              },
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resource Marketplace'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppTheme.pureWhite,
          unselectedLabelColor: AppTheme.bone,
          tabs: const [
            Tab(icon: Icon(Icons.groups), text: 'Labour'),
            Tab(icon: Icon(Icons.agriculture), text: 'Equipment'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createListingDialog,
        icon: const Icon(Icons.add),
        label: const Text('List Service'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search tractor, harvester, weeding, Nashik...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    IconButton(icon: const Icon(Icons.send), onPressed: _load),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: AsyncStateView(
              isLoading: _loading,
              error: _error,
              isEmpty: _items.isEmpty,
              emptyMessage: 'No listings matched your search.',
              onRetry: _load,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final item = _items[i];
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
                                    (item['title'] ?? '').toString(),
                                    style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.bottleGreen),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.emerald
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'Rs. ${(item['rate_inr'] as num).toInt()}/${item['rate_unit']}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.emerald,
                                        fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item['provider_name']} • ${item['village'] ?? ''} ${item['district'] ?? ''}',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.walnutBrown),
                            ),
                            if ((item['description'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(item['description'].toString(),
                                  style: const TextStyle(fontSize: 12.5)),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.star,
                                    size: 16, color: AppTheme.amberGlow),
                                const SizedBox(width: 4),
                                Text(
                                    '${item['avg_rating']} (${item['review_count']})',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () => _rateListing(item),
                                  icon: const Icon(Icons.rate_review_outlined,
                                      size: 17),
                                  label: const Text('Rate'),
                                ),
                                const SizedBox(width: 4),
                                ElevatedButton.icon(
                                  onPressed: () => _callPhone(
                                      (item['phone'] ?? '').toString()),
                                  icon: const Icon(Icons.call, size: 17),
                                  label: const Text('Call'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
