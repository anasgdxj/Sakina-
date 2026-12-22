import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class AssistantScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final String languageCode;

  const AssistantScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.languageCode,
  });

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  static const _chatStorageKey = 'sakeenah_assistant_chat_v1';
  static const _archiveStorageKey = 'sakeenah_assistant_archive_v1';

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_AssistantMessage> _messages = [];
  final List<_AssistantNote> _archive = [];
  StreamSubscription<Map<String, dynamic>>? _events;
  bool _deepThinking = false;
  bool _busy = false;
  bool _showArchive = false;
  int? _activeReplyIndex;

  bool get _isAr => widget.isArabic;

  @override
  void initState() {
    super.initState();
    _restoreLocalData();
    _events = AndroidNativeBridge.observeAssistantEvents().listen(
      _handleAssistantEvent,
      onError: (Object error) {
        if (mounted && _busy) {
          _finishWithError(_isAr ? 'تعذّر الاتصال بالمساعد البحثي.' : 'The research assistant connection failed.');
        }
      },
    );
  }

  @override
  void dispose() {
    _events?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _restoreLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawChat = prefs.getString(_chatStorageKey);
      final rawArchive = prefs.getString(_archiveStorageKey);
      final restoredChat = rawChat == null
          ? <_AssistantMessage>[]
          : (jsonDecode(rawChat) as List<dynamic>)
              .whereType<Map>()
              .map((item) => _AssistantMessage.fromJson(Map<String, dynamic>.from(item)))
              .toList();
      final restoredArchive = rawArchive == null
          ? <_AssistantNote>[]
          : (jsonDecode(rawArchive) as List<dynamic>)
              .whereType<Map>()
              .map((item) => _AssistantNote.fromJson(Map<String, dynamic>.from(item)))
              .toList();
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(restoredChat.take(100));
        _archive
          ..clear()
          ..addAll(restoredArchive.take(100));
      });
    } catch (_) {
      // A malformed old local cache must not prevent opening the assistant.
    }
  }

  Future<void> _saveLocalData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _chatStorageKey,
        jsonEncode(_messages.take(100).map((message) => message.toJson()).toList()),
      );
      await prefs.setString(
        _archiveStorageKey,
        jsonEncode(_archive.take(100).map((note) => note.toJson()).toList()),
      );
    } catch (_) {
      if (mounted) {
        _showMessage(_isAr ? 'تعذّر حفظ المحادثة محلياً.' : 'The conversation could not be saved locally.');
      }
    }
  }

  void _handleAssistantEvent(Map<String, dynamic> event) {
    if (!mounted || !_busy || _activeReplyIndex == null) return;
    final index = _activeReplyIndex!;
    if (index < 0 || index >= _messages.length) return;
    final type = event['type']?.toString();
    if (type == 'partial' || type == 'complete') {
      final text = event['text']?.toString() ?? '';
      setState(() => _messages[index] = _messages[index].copyWith(text: text));
      _scrollToBottom();
    } else if (type == 'error') {
      _finishWithError(event['message']?.toString() ??
          (_isAr ? 'تعذّر إكمال الإجابة.' : 'The response could not be completed.'));
    } else if (type == 'cancelled') {
      _finishWithError(_isAr ? 'تم إلغاء الإجابة.' : 'The response was cancelled.');
    }
  }

  Future<void> _send([String? suggestedPrompt]) async {
    if (_busy) return;
    final prompt = (suggestedPrompt ?? _controller.text).trim();
    if (prompt.isEmpty) return;
    if (prompt.length > 4000) {
      _showMessage(_isAr ? 'السؤال طويل جداً. اختصره إلى 4000 حرف.' : 'Please keep the question under 4,000 characters.');
      return;
    }

    final history = _messages
        .where((message) => (message.role == 'user' || message.role == 'model') && message.text.trim().isNotEmpty)
        .toList()
        .take(12)
        .map((message) => <String, String>{'role': message.role, 'text': message.text})
        .toList(growable: false);

    setState(() {
      _showArchive = false;
      _busy = true;
      _controller.clear();
      _messages.add(_AssistantMessage(role: 'user', text: prompt, createdAt: DateTime.now().millisecondsSinceEpoch));
      _messages.add(_AssistantMessage(
        role: 'model',
        text: '',
        promptContext: prompt,
        usedDeepThinking: _deepThinking,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      _activeReplyIndex = _messages.length - 1;
    });
    await _saveLocalData();
    _scrollToBottom();

    try {
      final response = await AndroidNativeBridge.askIslamicAssistant(
        prompt: prompt,
        history: history,
        languageCode: widget.languageCode,
        useDeepThinking: _deepThinking,
      );
      if (!mounted) return;
      final index = _activeReplyIndex;
      if (index != null && index < _messages.length && response.trim().isNotEmpty) {
        setState(() => _messages[index] = _messages[index].copyWith(text: response));
      }
      setState(() {
        _busy = false;
        _activeReplyIndex = null;
      });
      await _saveLocalData();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      _finishWithError(
        _isAr
            ? 'تعذّر الحصول على إجابة الآن. تحقق من الاتصال ثم حاول مجدداً.'
            : 'No answer is available right now. Check your connection and try again.',
      );
    }
  }

  void _finishWithError(String message) {
    if (!mounted) return;
    final index = _activeReplyIndex;
    setState(() {
      if (index != null && index >= 0 && index < _messages.length) {
        _messages[index] = _messages[index].copyWith(text: message);
      }
      _busy = false;
      _activeReplyIndex = null;
    });
    unawaited(_saveLocalData());
  }

  Future<void> _cancel() async {
    try {
      await AndroidNativeBridge.cancelIslamicAssistant();
    } catch (_) {}
    _finishWithError(_isAr ? 'أوقفتَ إنشاء الإجابة.' : 'Response generation stopped.');
  }

  Future<void> _saveResearch(_AssistantMessage message) async {
    if (message.promptContext.trim().isEmpty || message.text.trim().isEmpty) return;
    final exists = _archive.any((item) => item.prompt == message.promptContext && item.answer == message.text);
    if (exists) {
      _showMessage(_isAr ? 'هذا البحث محفوظ مسبقاً.' : 'This research note is already saved.');
      return;
    }
    setState(() {
      _archive.insert(0, _AssistantNote(
        prompt: message.promptContext,
        answer: message.text,
        usedDeepThinking: message.usedDeepThinking,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      if (_archive.length > 100) _archive.removeLast();
    });
    await _saveLocalData();
    _showMessage(_isAr ? 'حُفظ البحث على هذا الجهاز.' : 'Research saved on this device.');
  }

  Future<void> _deleteNote(_AssistantNote note) async {
    setState(() => _archive.remove(note));
    await _saveLocalData();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _isAr ? 'المساعد البحثي' : 'Research assistant',
                  style: TextStyle(color: palette.ink, fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: _isAr ? 'المحادثة' : 'Chat',
                onPressed: () => setState(() => _showArchive = false),
                icon: Icon(Icons.chat_bubble_outline_rounded, color: _showArchive ? palette.inkMuted : palette.terracotta),
              ),
              IconButton(
                tooltip: _isAr ? 'أرشيف الأبحاث' : 'Research archive',
                onPressed: () => setState(() => _showArchive = true),
                icon: Icon(Icons.bookmarks_outlined, color: _showArchive ? palette.terracotta : palette.inkMuted),
              ),
              if (_busy)
                TextButton(
                  onPressed: _cancel,
                  child: Text(_isAr ? 'إيقاف' : 'Stop'),
                ),
            ],
          ),
        ),
        if (!_showArchive)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border.all(color: palette.hairline),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _isAr
                    ? 'مساعد للمطالعة والتعلّم، وليس جهة للإفتاء. قد يخطئ؛ راجع نصوص القرآن والحديث ومصادر أهل العلم.'
                    : 'For study and learning, not a fatwa authority. AI can make mistakes; verify Quran, Hadith and scholarly sources.',
                style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.45),
              ),
            ),
          ),
        Expanded(
          child: _showArchive ? _buildArchive(palette) : _buildConversation(palette),
        ),
        if (!_showArchive) _buildComposer(palette),
      ],
    );
  }

  Widget _buildComposer(SakeenahSanctuaryPalette palette) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final dock = keyboardOpen ? 8.0 : sanctuaryDockBottomPadding(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 6, 14, dock),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 2, 4, 2),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: !_busy,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: _isAr ? 'اكتب سؤالك البحثي…' : 'Ask a research question…',
                  counterText: '',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
                style: TextStyle(color: palette.ink, fontSize: 14),
              ),
            ),
            IconButton(
              tooltip: _busy ? (_isAr ? 'إيقاف' : 'Stop') : (_isAr ? 'إرسال' : 'Send'),
              onPressed: _busy ? _cancel : _send,
              icon: Icon(
                _busy ? Icons.stop_circle_rounded : Icons.arrow_upward_rounded,
                color: palette.terracotta,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversation(SakeenahSanctuaryPalette palette) {
    if (_messages.isEmpty) {
      final prompts = _isAr
          ? const [
              'اشرح لي سورة العصر بالاعتماد على تفسير موثوق.',
              'أنشئ خطة ختمة متوازنة خلال 30 يوماً.',
              'ما الفرق بين المسائل المتفق عليها والمسائل الخلافية؟',
            ]
          : const [
              'Explain Surah Al-Asr using a recognized tafsir.',
              'Create a balanced 30-day Quran completion plan.',
              'Explain the difference between consensus and scholarly disagreement.',
            ];
      return ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        children: [
          const SizedBox(height: 12),
          Icon(Icons.auto_awesome_rounded, size: 42, color: palette.terracotta),
          const SizedBox(height: 10),
          Text(
            _isAr ? 'مساحة للبحث والتعلّم' : 'A space for research and learning',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900, fontSize: 17),
          ),
          const SizedBox(height: 8),
          ...prompts.map((prompt) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _send(prompt),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.ink,
                    side: BorderSide(color: palette.hairline),
                    padding: const EdgeInsets.all(13),
                    alignment: AlignmentDirectional.centerStart,
                  ),
                  child: Text(prompt, textAlign: TextAlign.start),
                ),
              )),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            value: _deepThinking,
            onChanged: (value) => setState(() => _deepThinking = value),
            contentPadding: EdgeInsets.zero,
            title: Text(_isAr ? 'التفكير المتعمّق' : 'Deep thinking', style: TextStyle(color: palette.ink)),
            subtitle: Text(_isAr ? 'تحليل أوسع وقد يستغرق وقتاً أطول.' : 'Deeper analysis may take longer.', style: TextStyle(color: palette.inkMuted, fontSize: 11)),
            activeThumbColor: palette.terracotta,
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      itemCount: _messages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(child: Text(_isAr ? 'المحادثة البحثية' : 'Research conversation', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800))),
                TextButton(
                  onPressed: _busy ? null : () async {
                    setState(_messages.clear);
                    await _saveLocalData();
                  },
                  child: Text(_isAr ? 'مسح' : 'Clear'),
                ),
                Switch(
                  value: _deepThinking,
                  onChanged: _busy ? null : (value) => setState(() => _deepThinking = value),
                  activeThumbColor: palette.terracotta,
                ),
              ],
            ),
          );
        }
        final message = _messages[index - 1];
        final isUser = message.role == 'user';
        return Align(
          alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .86),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: isUser ? palette.terracottaSoft : palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isUser)
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 15, color: palette.terracotta),
                        const SizedBox(width: 6),
                        Text(_isAr ? 'سكينة' : 'Sakeenah', style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800, fontSize: 11)),
                      ],
                    ),
                  if (!isUser) const SizedBox(height: 7),
                  Text(
                    message.text.isEmpty && _busy
                        ? (_isAr ? 'جارٍ إعداد الإجابة…' : 'Preparing a response…')
                        : message.text,
                    style: TextStyle(color: palette.ink, fontSize: 13, height: 1.6),
                    textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
                  ),
                  if (!isUser && message.promptContext.isNotEmpty && message.text.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () => _saveResearch(message),
                        icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                        label: Text(_isAr ? 'حفظ في الأرشيف' : 'Save to archive'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildArchive(SakeenahSanctuaryPalette palette) {
    if (_archive.isEmpty) {
      return Center(
        child: Text(
          _isAr ? 'لا توجد أبحاث محفوظة بعد.' : 'No saved research yet.',
          style: TextStyle(color: palette.inkMuted),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      itemCount: _archive.length,
      itemBuilder: (context, index) {
        final note = _archive[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border.all(color: palette.hairline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(note.prompt, style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800))),
                  IconButton(
                    onPressed: () => _deleteNote(note),
                    icon: Icon(Icons.delete_outline, color: palette.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(note.answer, style: TextStyle(color: palette.ink, height: 1.55)),
            ],
          ),
        );
      },
    );
  }
}

class _AssistantMessage {
  final String role;
  final String text;
  final String promptContext;
  final bool usedDeepThinking;
  final int createdAt;

  const _AssistantMessage({
    required this.role,
    required this.text,
    this.promptContext = '',
    this.usedDeepThinking = false,
    required this.createdAt,
  });

  _AssistantMessage copyWith({String? text}) => _AssistantMessage(
        role: role,
        text: text ?? this.text,
        promptContext: promptContext,
        usedDeepThinking: usedDeepThinking,
        createdAt: createdAt,
      );

  Map<String, Object?> toJson() => {
        'role': role,
        'text': text,
        'promptContext': promptContext,
        'usedDeepThinking': usedDeepThinking,
        'createdAt': createdAt,
      };

  factory _AssistantMessage.fromJson(Map<String, dynamic> json) => _AssistantMessage(
        role: json['role']?.toString() ?? 'model',
        text: json['text']?.toString() ?? '',
        promptContext: json['promptContext']?.toString() ?? '',
        usedDeepThinking: json['usedDeepThinking'] == true,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      );
}

class _AssistantNote {
  final String prompt;
  final String answer;
  final bool usedDeepThinking;
  final int createdAt;

  const _AssistantNote({
    required this.prompt,
    required this.answer,
    required this.usedDeepThinking,
    required this.createdAt,
  });

  Map<String, Object?> toJson() => {
        'prompt': prompt,
        'answer': answer,
        'usedDeepThinking': usedDeepThinking,
        'createdAt': createdAt,
      };

  factory _AssistantNote.fromJson(Map<String, dynamic> json) => _AssistantNote(
        prompt: json['prompt']?.toString() ?? '',
        answer: json['answer']?.toString() ?? '',
        usedDeepThinking: json['usedDeepThinking'] == true,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      );
}
