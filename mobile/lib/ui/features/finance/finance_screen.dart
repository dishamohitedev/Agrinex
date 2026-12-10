import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _income = [];
  List<Map<String, dynamic>> _labour = [];
  List<Map<String, dynamic>> _reminders = [];
  Map<String, dynamic>? _summary;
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
      await sync.syncPending();
      _expenses = await sync.getLocalFinance('expense');
      _income = await sync.getLocalFinance('income');
      _labour = await sync.getLocalFinance('labour');
      _reminders = await sync.getLocalFinance('reminder');
      try {
        _summary =
            await sync.fetchWithCache('finance_summary', '/finance/summary');
      } catch (_) {}
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addExpenseDialog() async {
    String category = 'seed';
    final amountCtrl = TextEditingController();
    final cropCtrl = TextEditingController(text: 'Soybean');
    final notesCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Expense'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                'seed',
                'fertilizer',
                'pesticide',
                'labour',
                'fuel',
                'other'
              ].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => category = v ?? 'other',
            ),
            const SizedBox(height: 8),
            TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (INR)')),
            const SizedBox(height: 8),
            TextField(
                controller: cropCtrl,
                decoration: const InputDecoration(labelText: 'Crop')),
            const SizedBox(height: 8),
            TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amountCtrl.text) ?? 0;
              await context
                  .read<OfflineSyncRepository>()
                  .addOfflineFinanceRecord(
                recordType: 'expense',
                fields: {
                  'category': category,
                  'amount': amt,
                  'crop_name': cropCtrl.text.trim(),
                  'notes': notesCtrl.text.trim(),
                  'entry_date':
                      DateTime.now().toIso8601String().substring(0, 10),
                },
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _addIncomeDialog() async {
    final cropCtrl = TextEditingController(text: 'Soybean');
    final qtyCtrl = TextEditingController(text: '5');
    final priceCtrl = TextEditingController(text: '4500');
    final buyerCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Sale / Income'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: cropCtrl,
                decoration: const InputDecoration(labelText: 'Crop')),
            const SizedBox(height: 8),
            TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Quantity (quintal)')),
            const SizedBox(height: 8),
            TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Price per quintal (INR)')),
            const SizedBox(height: 8),
            TextField(
                controller: buyerCtrl,
                decoration: const InputDecoration(labelText: 'Mandi / Buyer')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final q = double.tryParse(qtyCtrl.text) ?? 0;
              final p = double.tryParse(priceCtrl.text) ?? 0;
              await context
                  .read<OfflineSyncRepository>()
                  .addOfflineFinanceRecord(
                recordType: 'income',
                fields: {
                  'crop_name': cropCtrl.text.trim(),
                  'quantity_qtl': q,
                  'price_per_qtl': p,
                  'amount': q * p,
                  'buyer_or_mandi': buyerCtrl.text.trim(),
                  'entry_date':
                      DateTime.now().toIso8601String().substring(0, 10),
                },
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _addLabourDialog() async {
    final workerCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '1');
    final wageCtrl = TextEditingController(text: '400');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Labour Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: workerCtrl,
                decoration:
                    const InputDecoration(labelText: 'Worker / Team Name')),
            const SizedBox(height: 8),
            TextField(
                controller: daysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Days Worked')),
            const SizedBox(height: 8),
            TextField(
                controller: wageCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Daily Wage (INR)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final d = double.tryParse(daysCtrl.text) ?? 1;
              final w = double.tryParse(wageCtrl.text) ?? 0;
              await context
                  .read<OfflineSyncRepository>()
                  .addOfflineFinanceRecord(
                recordType: 'labour',
                fields: {
                  'worker_name': workerCtrl.text.trim(),
                  'days_worked': d,
                  'daily_wage': w,
                  'total_amount': d * w,
                  'work_date':
                      DateTime.now().toIso8601String().substring(0, 10),
                },
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsv() async {
    try {
      final csv =
          await context.read<ApiClient>().get('/finance/export') as String;
      await Share.share(csv, subject: 'Agrinex Farm Finance Report');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Export requires internet: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localCost = _expenses.fold<double>(
            0, (s, e) => s + ((e['amount'] as num?)?.toDouble() ?? 0)) +
        _labour.fold<double>(
            0, (s, l) => s + ((l['total_amount'] as num?)?.toDouble() ?? 0));
    final localIncome = _income.fold<double>(
        0, (s, i) => s + ((i['amount'] as num?)?.toDouble() ?? 0));

    final displayCost = _summary?['total_cultivation_cost'] ?? localCost;
    final displayIncome = _summary?['total_income'] ?? localIncome;
    final displayProfit = _summary?['net_profit'] ?? (localIncome - localCost);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.financeTitle),
        actions: [
          IconButton(
              tooltip: l10n.exportCsv,
              icon: const Icon(Icons.download),
              onPressed: _exportCsv),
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
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: AppTheme.bottleGreen,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profit & Loss Summary',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.pureWhite),
                          ),
                          const SizedBox(height: 8),
                          Text('Total Cost: Rs. $displayCost',
                              style: const TextStyle(color: AppTheme.bone)),
                          Text('Total Income: Rs. $displayIncome',
                              style: const TextStyle(color: AppTheme.bone)),
                          const SizedBox(height: 4),
                          Text(
                            'Net Profit: Rs. $displayProfit',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: (displayProfit as num) >= 0
                                  ? AppTheme.tangerine
                                  : AppTheme.vermilion,
                            ),
                          ),
                          if (_summary?['cost_per_acre'] != null)
                            Text(
                                'Cost per Acre: Rs. ${_summary!['cost_per_acre']}',
                                style: const TextStyle(color: AppTheme.bone)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                          onPressed: _addExpenseDialog,
                          icon: const Icon(Icons.add),
                          label: Text(l10n.addExpense)),
                      OutlinedButton.icon(
                          onPressed: _addIncomeDialog,
                          icon: const Icon(Icons.sell),
                          label: Text(l10n.addIncome)),
                      OutlinedButton.icon(
                          onPressed: _addLabourDialog,
                          icon: const Icon(Icons.group),
                          label: Text(l10n.addLabour)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Recent Expenses (${_expenses.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  ..._expenses.map((e) => Card(
                        child: ListTile(
                          title: Text('${e['category']} • Rs. ${e['amount']}'),
                          subtitle: Text(
                              '${e['crop_name'] ?? 'General'} • ${e['entry_date']}'),
                          trailing: Icon(
                            e['_synced'] == true
                                ? Icons.cloud_done
                                : Icons.cloud_upload,
                            color: e['_synced'] == true
                                ? AppTheme.primaryGreen
                                : AppTheme.warmAmber,
                          ),
                        ),
                      )),
                  if (_reminders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('EMI & Loan Reminders',
                        style: Theme.of(context).textTheme.titleMedium),
                    ..._reminders.map((r) => Card(
                          child: ListTile(
                            title: Text((r['title'] ?? '').toString()),
                            subtitle: Text(
                                'Due ${r['due_date']} • Rs. ${r['amount'] ?? 0}'),
                          ),
                        )),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
