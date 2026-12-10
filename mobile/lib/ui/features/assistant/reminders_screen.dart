import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/local_database.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  List<Map<String, dynamic>> _reminders = [];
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
      final list = await context
          .read<OfflineSyncRepository>()
          .fetchListWithCache('assistant_reminders', '/assistant/reminders');
      if (mounted) {
        setState(() => _reminders = list.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      final cached =
          await LocalDatabase.instance.getCache('assistant_reminders');
      if (cached is List && mounted) {
        setState(() => _reminders = cached.cast<Map<String, dynamic>>());
      } else if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addReminderDialog() async {
    final titleCtrl = TextEditingController();
    var hoursAhead = 12;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('New Action Reminder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                    labelText: 'Task (e.g. Irrigate tomorrow 6 AM)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: hoursAhead,
                decoration: const InputDecoration(labelText: 'Remind In'),
                items: const [
                  DropdownMenuItem(value: 2, child: Text('In 2 hours')),
                  DropdownMenuItem(value: 12, child: Text('Tomorrow morning')),
                  DropdownMenuItem(value: 24, child: Text('In 24 hours')),
                  DropdownMenuItem(value: 48, child: Text('In 2 days')),
                ],
                onChanged: (v) => setDialog(() => hoursAhead = v ?? 12),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final due = DateTime.now()
                    .add(Duration(hours: hoursAhead))
                    .toUtc()
                    .toIso8601String();
                final api = context.read<ApiClient>();
                Navigator.pop(ctx);
                try {
                  final created = await api.post('/assistant/reminders',
                      body: {'title': title, 'due_at': due});
                  if (created is Map<String, dynamic> && mounted) {
                    setState(() => _reminders.insert(0, created));
                    await LocalDatabase.instance
                        .putCache('assistant_reminders', _reminders);
                  }
                } catch (_) {
                  final local = {
                    'id': DateTime.now().millisecondsSinceEpoch.toString(),
                    'title': title,
                    'due_at': due,
                    'is_completed': false,
                  };
                  if (mounted) setState(() => _reminders.insert(0, local));
                  await LocalDatabase.instance
                      .putCache('assistant_reminders', _reminders);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(Map<String, dynamic> item, bool val) async {
    final api = context.read<ApiClient>();
    final id = item['id'].toString();
    setState(() => item['is_completed'] = val);
    await LocalDatabase.instance.putCache('assistant_reminders', _reminders);
    try {
      await api.patch('/assistant/reminders/$id', body: {'is_completed': val});
    } catch (_) {}
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final api = context.read<ApiClient>();
    final id = item['id'].toString();
    setState(() => _reminders.removeWhere((e) => e['id'].toString() == id));
    await LocalDatabase.instance.putCache('assistant_reminders', _reminders);
    try {
      await api.delete('/assistant/reminders/$id');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Action Reminders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addReminderDialog,
        icon: const Icon(Icons.add_alarm),
        label: const Text('Add Reminder'),
      ),
      body: AsyncStateView(
        isLoading: _loading,
        error: _error,
        isEmpty: _reminders.isEmpty,
        emptyMessage:
            'No reminders yet. Ask the AI Assistant or tap + to add one.',
        onRetry: _load,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: _reminders.length,
            itemBuilder: (_, i) {
              final r = _reminders[i];
              final done = r['is_completed'] == true;
              final route = r['route']?.toString();
              return Card(
                child: ListTile(
                  leading: Checkbox(
                    value: done,
                    activeColor: AppTheme.emerald,
                    onChanged: (v) => _toggle(r, v ?? false),
                  ),
                  title: Text(
                    (r['title'] ?? '').toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text((r['due_at'] ?? '')
                      .toString()
                      .replaceFirst('T', ' ')
                      .substring(0,
                          (r['due_at'] ?? '').toString().length.clamp(0, 16))),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (route != null && route.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.open_in_new,
                              color: AppTheme.emerald),
                          onPressed: () => context.push(route),
                        ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppTheme.vermilion),
                        onPressed: () => _delete(r),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
