import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth_controller.dart';
import '../../../data/repositories/offline_sync_repository.dart';
import '../../core/theme/app_theme.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  List<dynamic> _schemes = [];
  String? _loanNote;

  @override
  void initState() {
    super.initState();
    _loadSchemes();
  }

  Future<void> _loadSchemes() async {
    try {
      final res = await context
          .read<OfflineSyncRepository>()
          .fetchWithCache('schemes_list', '/schemes');
      if (mounted) {
        setState(() {
          _schemes = (res['schemes'] as List<dynamic>?) ?? [];
          _loanNote = res['loan_eligibility_note']?.toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final auth = context.read<AuthController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account & Data?'),
        content: const Text(
            'This permanently deletes your farm profile, expense records, and account. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.alertRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.deleteAccount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthController>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabMore)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading:
                      const Icon(Icons.water_drop, color: AppTheme.skyBlue),
                  title: Text(l10n.irrigationTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/irrigation'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.thunderstorm, color: AppTheme.warmAmber),
                  title: Text(l10n.weatherAlertsTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/weather'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.coronavirus_outlined,
                      color: AppTheme.vermilion),
                  title: Text(l10n.diseaseNetworkTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/disease-network'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.handyman_outlined,
                      color: AppTheme.emerald),
                  title: Text(l10n.marketplaceTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/marketplace'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.auto_graph, color: AppTheme.bottleGreen),
                  title: Text(l10n.harvestTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/harvest'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.warehouse_outlined,
                      color: AppTheme.walnutBrown),
                  title: Text(l10n.storageTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/storage'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined,
                      color: AppTheme.amberGlow),
                  title: Text(l10n.smartSellingTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/selling'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.forum_outlined, color: AppTheme.emerald),
                  title: Text(l10n.communityTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/community'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm, color: AppTheme.bottleGreen),
                  title: Text(l10n.remindersTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/reminders'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.language, color: AppTheme.primaryGreen),
                  title: Text(l10n.selectLanguage),
                  trailing: DropdownButton<String>(
                    value: auth.localeCode,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                      DropdownMenuItem(value: 'mr', child: Text('मराठी')),
                    ],
                    onChanged: (v) {
                      if (v != null) auth.setLocale(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(l10n.schemesTitle,
              style: Theme.of(context).textTheme.titleLarge),
          if (_loanNote != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(_loanNote!,
                  style:
                      const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
            ),
          ..._schemes.map((raw) {
            final s = raw as Map<String, dynamic>;
            final docs = (s['documents_required'] as List<dynamic>?) ?? [];
            return Card(
              child: ListTile(
                title: Text((s['name'] ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle:
                    Text('${s['benefit_summary']}\nDocs: ${docs.join(', ')}'),
              ),
            );
          }),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(l10n.privacyPolicy),
                  subtitle: const Text(
                      'Agrinex stores farm location, soil reports, and crop photos privately for agronomy advice only.'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: Text(l10n.logout),
                  onTap: () => auth.logout(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever,
                      color: AppTheme.alertRed),
                  title: Text(l10n.deleteAccount,
                      style: const TextStyle(color: AppTheme.alertRed)),
                  onTap: () => _confirmDeleteAccount(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
