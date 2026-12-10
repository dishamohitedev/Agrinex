import 'dart:io';

import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../data/repositories/auth_controller.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/local_database.dart';
import '../../../data/services/local_notification_helper.dart';
import '../../../data/services/voice_readout_service.dart';
import '../../core/theme/app_theme.dart';

class AssistantChatSheet extends StatefulWidget {
  const AssistantChatSheet({
    super.key,
    required this.currentRoute,
    required this.onNavigate,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;

  @override
  State<AssistantChatSheet> createState() => _AssistantChatSheetState();
}

class _AssistantChatSheetState extends State<AssistantChatSheet> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _tts = VoiceReadoutService();
  final _stt = SpeechToText();

  List<Map<String, dynamic>> _messages = [];
  bool _sending = false;
  bool _listening = false;
  bool _autoSpeak = true;
  String? _attachedImagePath;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final api = context.read<ApiClient>();
    final cached =
        await LocalDatabase.instance.getCache('assistant_chat_history');
    if (cached is List && mounted) {
      setState(() => _messages = cached.cast<Map<String, dynamic>>());
    }
    try {
      final remote = await api.get('/assistant/history');
      if (remote is List && mounted) {
        setState(() => _messages = remote.cast<Map<String, dynamic>>());
        await LocalDatabase.instance
            .putCache('assistant_chat_history', _messages);
      }
    } catch (_) {}
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _stt.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final lang = context.read<AuthController>().localeCode;
    final sttLocale = switch (lang) {
      'hi' => 'hi_IN',
      'mr' => 'mr_IN',
      _ => 'en_IN',
    };
    try {
      final ok = await _stt.initialize();
      if (!ok) {
        if (mounted) {
          setState(() => _error =
              'Microphone speech recognition is unavailable on this device.');
        }
        return;
      }
      setState(() {
        _listening = true;
        _error = null;
      });
      await _stt.listen(
        localeId: sttLocale,
        onResult: (res) {
          if (mounted) {
            setState(() => _textCtrl.text = res.recognizedWords);
            if (res.finalResult) {
              setState(() => _listening = false);
            }
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => _listening = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker()
        .pickImage(source: source, imageQuality: 80, maxWidth: 1400);
    if (picked != null && mounted) {
      setState(() => _attachedImagePath = picked.path);
    }
  }

  Future<void> _send([String? quickPrompt]) async {
    final msg = (quickPrompt ?? _textCtrl.text).trim();
    if (msg.isEmpty && _attachedImagePath == null) return;

    final lang = context.read<AuthController>().localeCode;
    final api = context.read<ApiClient>();
    final imagePath = _attachedImagePath;

    setState(() {
      _sending = true;
      _error = null;
      _messages.add({
        'role': 'user',
        'content': msg.isNotEmpty ? msg : 'Uploaded a crop photo for advice',
        'local_image': imagePath,
      });
      if (quickPrompt == null) _textCtrl.clear();
      _attachedImagePath = null;
    });
    _scrollToBottom();

    try {
      dynamic res;
      if (imagePath != null) {
        res = await api.uploadMultipart(
          '/assistant/chat',
          fileField: 'image',
          filePath: imagePath,
          fields: {
            'message': msg,
            'language': lang,
            'screen_context': widget.currentRoute,
          },
        );
      } else {
        // Send multipart form fields cleanly via multipart helper? Wait: ApiClient.post sends JSON,
        // whereas /assistant/chat takes Form(...) fields -> let's send multipart/form-data cleanly using http or post!
        // Actually ApiClient uses JSON for post; if image is null let's call ApiClient.postMultipartFields or fallback!
        res = await _sendFormChat(api, msg, lang, widget.currentRoute);
      }
      if (!mounted) return;
      final data = res is Map<String, dynamic> ? res : <String, dynamic>{};
      final reply = (data['reply'] ?? 'Here is my advice.').toString();
      final route = data['suggested_route']?.toString();
      final routeLabel = data['suggested_route_label']?.toString();
      final reminder = data['reminder'] as Map<String, dynamic>?;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': reply,
          'suggested_route': route,
          'suggested_route_label': routeLabel,
        });
      });
      await LocalDatabase.instance
          .putCache('assistant_chat_history', _messages);

      if (reminder != null) {
        await LocalNotificationHelper.showNotification(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: 'Reminder Scheduled',
          body: (reminder['title'] ?? 'Farm task').toString(),
        );
      }
      if (_autoSpeak) {
        await _tts.speak(reply, languageCode: lang);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _messages.add({
          'role': 'assistant',
          'content':
              'Offline/error: ${e.message}. Check your connection or view saved reminders.',
        });
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to reach AI Assistant.');
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  Future<dynamic> _sendFormChat(
    ApiClient api,
    String msg,
    String lang,
    String screenContext,
  ) async {
    return api.postForm('/assistant/chat', fields: {
      'message': msg,
      'language': lang,
      'screen_context': screenContext,
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 14),
      decoration: const BoxDecoration(
        color: AppTheme.boneLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppTheme.emerald,
                child: Icon(Icons.smart_toy, color: AppTheme.pureWhite),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.aiAssistantTitle,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.bottleGreen),
                    ),
                    Text(
                      'Context: ${widget.currentRoute}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.walnutBrown),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.remindersTitle,
                icon: const Icon(Icons.alarm, color: AppTheme.bottleGreen),
                onPressed: () {
                  Navigator.pop(context);
                  context.push('/reminders');
                },
              ),
              IconButton(
                tooltip: _autoSpeak ? 'Mute Voice' : 'Auto Speak',
                icon: Icon(_autoSpeak ? Icons.volume_up : Icons.volume_off,
                    color: AppTheme.emerald),
                onPressed: () {
                  setState(() => _autoSpeak = !_autoSpeak);
                  if (!_autoSpeak) _tts.stop();
                },
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.storefront, size: 16),
                  label: const Text('Show mandi prices'),
                  onPressed: () => _send('Show me mandi prices'),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.alarm_add, size: 16),
                  label: const Text('Irrigate tomorrow 6 AM'),
                  onPressed: () => _send('Remind me to irrigate tomorrow 6 AM'),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.warning_amber, size: 16),
                  label: const Text('Nearby diseases?'),
                  onPressed: () => _send('Any crop disease outbreaks nearby?'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text(
                      'Ask by voice, text, or crop photo.\nExample: "Show me mandi prices" or "Remind me to irrigate tomorrow 6 AM".',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppTheme.walnutBrown,
                          fontWeight: FontWeight.w600),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isUser = m['role'] == 'user';
                      final route = m['suggested_route']?.toString();
                      final routeLabel =
                          (m['suggested_route_label'] ?? route ?? '')
                              .toString();
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.78),
                          decoration: BoxDecoration(
                            color: isUser
                                ? AppTheme.bottleGreen
                                : AppTheme.pureWhite,
                            borderRadius: BorderRadius.circular(14),
                            border: isUser
                                ? null
                                : Border.all(
                                    color: AppTheme.walnutBrown
                                        .withValues(alpha: 0.14)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (m['local_image'] != null &&
                                  File(m['local_image'].toString())
                                      .existsSync())
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                        File(m['local_image'].toString()),
                                        height: 110,
                                        fit: BoxFit.cover),
                                  ),
                                ),
                              Text(
                                (m['content'] ?? '').toString(),
                                style: TextStyle(
                                  color: isUser
                                      ? AppTheme.pureWhite
                                      : AppTheme.bottleGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (!isUser)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(Icons.volume_up,
                                          size: 17, color: AppTheme.emerald),
                                      onPressed: () => _tts.speak(
                                        (m['content'] ?? '').toString(),
                                        languageCode: context
                                            .read<AuthController>()
                                            .localeCode,
                                      ),
                                    ),
                                    if (route != null && route.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      TextButton.icon(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          widget.onNavigate(route);
                                        },
                                        icon: const Icon(Icons.arrow_forward,
                                            size: 15),
                                        label: Text('Open $routeLabel'),
                                      ),
                                    ],
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(_error!,
                  style:
                      const TextStyle(color: AppTheme.vermilion, fontSize: 12)),
            ),
          if (_attachedImagePath != null)
            Row(
              children: [
                const Icon(Icons.image, size: 16, color: AppTheme.emerald),
                const SizedBox(width: 6),
                const Expanded(
                    child: Text('Crop photo ready',
                        style: TextStyle(fontSize: 12))),
                IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: () => setState(() => _attachedImagePath = null),
                ),
              ],
            ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.camera_alt, color: AppTheme.bottleGreen),
                onPressed:
                    _sending ? null : () => _pickImage(ImageSource.camera),
              ),
              IconButton(
                icon: const Icon(Icons.photo_library,
                    color: AppTheme.bottleGreen),
                onPressed:
                    _sending ? null : () => _pickImage(ImageSource.gallery),
              ),
              IconButton(
                icon: Icon(_listening ? Icons.mic : Icons.mic_none,
                    color: _listening ? AppTheme.vermilion : AppTheme.emerald),
                onPressed: _sending ? null : _toggleMic,
              ),
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  decoration: InputDecoration(
                    hintText:
                        _listening ? 'Listening...' : l10n.askAssistantHint,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppTheme.emerald),
                onPressed: _sending ? null : () => _send(),
                icon: _sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.pureWhite))
                    : const Icon(Icons.send, color: AppTheme.pureWhite),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
