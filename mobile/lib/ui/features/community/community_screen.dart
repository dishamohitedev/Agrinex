import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../data/repositories/auth_controller.dart';
import '../../../data/repositories/offline_sync_repository.dart';
import '../../../data/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/state_views.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  String _selectedCategory = 'ALL';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _posts = [];
  List<Map<String, dynamic>> _videos = [];

  static const _categories = <String, String>{
    'ALL': 'All',
    'QUESTIONS': 'Q&A',
    'FARMING_TIPS': 'Tips',
    'SUCCESS_STORIES': 'Stories',
    'DISEASE_ALERTS': 'Disease',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final syncRepo = context.read<OfflineSyncRepository>();
    final lang = context.read<AuthController>().localeCode;
    try {
      final feed = await syncRepo.fetchWithCache(
        'community_feed_$_selectedCategory',
        '/community/feed',
        query: {'category': _selectedCategory},
      );
      final vids = await syncRepo.fetchWithCache(
        'community_videos_$lang',
        '/community/videos',
        query: {'language': lang},
      );
      if (!mounted) return;
      setState(() {
        _posts = ((feed['posts'] as List?) ?? []).cast<Map<String, dynamic>>();
        _videos =
            ((vids['videos'] as List?) ?? []).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> post) async {
    final id = post['id'].toString();
    final liked = post['is_liked_by_me'] == true;
    setState(() {
      post['is_liked_by_me'] = !liked;
      post['likes_count'] =
          ((post['likes_count'] as num?)?.toInt() ?? 0) + (liked ? -1 : 1);
    });
    try {
      await context.read<ApiClient>().post('/community/post/$id/like');
    } catch (_) {}
  }

  Future<void> _openComments(Map<String, dynamic> post) async {
    final postId = post['id'].toString();
    final api = context.read<ApiClient>();
    List<dynamic> comments = [];
    try {
      final detail = await api.get('/community/post/$postId');
      if (detail is Map<String, dynamic>) {
        comments = (detail['comments'] as List?) ?? [];
      }
    } catch (_) {}
    if (!mounted) return;
    final replyCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text((post['title'] ?? post['content']).toString(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15)),
              const Divider(),
              if (comments.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No replies yet. Be the first to reply!'))
              else
                ...comments.map((raw) {
                  final c = raw as Map<String, dynamic>;
                  final isExpert = c['is_expert'] == true;
                  return ListTile(
                    dense: true,
                    title: Row(
                      children: [
                        Text((c['author_name'] ?? 'Farmer').toString(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        if (isExpert) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                                color: AppTheme.emerald.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(99)),
                            child: const Text('EXPERT',
                                style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.emerald)),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text((c['content'] ?? '').toString()),
                  );
                }),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: replyCtrl,
                        decoration: const InputDecoration(
                            hintText: 'Write an answer or comment...')),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final txt = replyCtrl.text.trim();
                      if (txt.isEmpty) return;
                      replyCtrl.clear();
                      try {
                        final added = await api.post(
                            '/community/post/$postId/comment',
                            body: {'content': txt});
                        setSheet(() => comments.add(added));
                        if (mounted) {
                          setState(() => post['comments_count'] =
                              ((post['comments_count'] as num?)?.toInt() ?? 0) +
                                  1);
                        }
                      } catch (_) {}
                    },
                    child: const Text('Reply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _askQuestionDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String postType = 'QUESTION';
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Ask Community / Share Story'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: postType,
                decoration: const InputDecoration(labelText: 'Post Type'),
                items: const [
                  DropdownMenuItem(
                      value: 'QUESTION', child: Text('Ask an Expert Question')),
                  DropdownMenuItem(
                      value: 'TIP', child: Text('Share Farming Tip')),
                  DropdownMenuItem(
                      value: 'SUCCESS_STORY',
                      child: Text('Share Success Story')),
                ],
                onChanged: (v) => setDialog(() => postType = v ?? 'QUESTION'),
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 8),
              TextField(
                  controller: contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Details')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (contentCtrl.text.trim().isEmpty) return;
                final api = context.read<ApiClient>();
                Navigator.pop(ctx);
                try {
                  await api.post('/community/post', body: {
                    'post_type': postType,
                    'title': titleCtrl.text.trim(),
                    'content': contentCtrl.text.trim(),
                  });
                  await _load();
                } catch (_) {}
              },
              child: const Text('Post'),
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
        title: const Text('Community & Learning'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppTheme.pureWhite,
          unselectedLabelColor: AppTheme.bone,
          tabs: const [
            Tab(icon: Icon(Icons.forum), text: 'Q&A Forum'),
            Tab(icon: Icon(Icons.play_circle_fill), text: 'Video Library'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _askQuestionDialog,
        icon: const Icon(Icons.edit),
        label: const Text('Ask / Share'),
      ),
      body: AsyncStateView(
        isLoading: _loading,
        error: _error,
        onRetry: _load,
        child: TabBarView(
          controller: _tabs,
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.entries.map((e) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(e.value),
                          selected: _selectedCategory == e.key,
                          onSelected: (_) {
                            setState(() => _selectedCategory = e.key);
                            _load();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                ..._posts.map((p) {
                  final isExpert = p['is_expert'] == true;
                  final liked = p['is_liked_by_me'] == true;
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
                                  '${p['author_name'] ?? 'Farmer'} • ${p['district'] ?? ''}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.walnutBrown),
                                ),
                              ),
                              if (isExpert)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                      color: AppTheme.emerald
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(99)),
                                  child: const Text('EXPERT',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.emerald)),
                                ),
                            ],
                          ),
                          if ((p['title'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(p['title'].toString(),
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.bottleGreen)),
                          ],
                          const SizedBox(height: 4),
                          Text((p['content'] ?? '').toString()),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => _toggleLike(p),
                                icon: Icon(
                                    liked
                                        ? Icons.thumb_up
                                        : Icons.thumb_up_outlined,
                                    size: 17,
                                    color: liked ? AppTheme.emerald : null),
                                label: Text('${p['likes_count'] ?? 0}'),
                              ),
                              TextButton.icon(
                                onPressed: () => _openComments(p),
                                icon: const Icon(Icons.comment_outlined,
                                    size: 17),
                                label:
                                    Text('${p['comments_count'] ?? 0} Replies'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
            ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _videos.length,
              itemBuilder: (_, i) {
                final v = _videos[i];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.bottleGreen,
                      child: Icon(Icons.play_arrow, color: AppTheme.pureWhite),
                    ),
                    title: Text((v['title'] ?? '').toString(),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        '${v['topic']} • ${v['duration']} • ${v['speaker']}\n${v['summary']}'),
                    isThreeLine: true,
                    onTap: () => launchUrl(
                        Uri.parse((v['video_url'] ??
                                AppConfig.defaultTutorialVideoUrl)
                            .toString()),
                        mode: LaunchMode.externalApplication),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
