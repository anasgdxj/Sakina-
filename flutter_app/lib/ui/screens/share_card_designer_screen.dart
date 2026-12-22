import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class ShareCardDesignerScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const ShareCardDesignerScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<ShareCardDesignerScreen> createState() => _ShareCardDesignerScreenState();
}

class _ShareCardDesignerScreenState extends State<ShareCardDesignerScreen> {
  final _previewKey = GlobalKey();
  late final TextEditingController _textController;
  late final TextEditingController _sourceController;
  int _themeIndex = 0;
  bool _sharing = false;

  bool get _isAr => widget.isArabic;

  static const _themes = <_CardTheme>[
    _CardTheme(
      nameAr: 'ليلي',
      nameEn: 'Night',
      backgroundA: Color(0xFF101827),
      backgroundB: Color(0xFF3B263A),
      foreground: Color(0xFFF8F0E4),
      accent: Color(0xFFD4A66B),
    ),
    _CardTheme(
      nameAr: 'طيني',
      nameEn: 'Clay',
      backgroundA: Color(0xFFF4EBDD),
      backgroundB: Color(0xFFE4CBB8),
      foreground: Color(0xFF372C2A),
      accent: Color(0xFF925A48),
    ),
    _CardTheme(
      nameAr: 'بحري',
      nameEn: 'Ocean',
      backgroundA: Color(0xFF142E3A),
      backgroundB: Color(0xFF28515A),
      foreground: Color(0xFFF1F4EC),
      accent: Color(0xFFC5D4C8),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: _isAr ? 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا' : 'Indeed, with hardship comes ease.',
    );
    _sourceController = TextEditingController(
      text: _isAr ? 'سورة الشرح • الآية ٦' : 'Quran • Ash-Sharh 94:6',
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  Future<void> _shareCard() async {
    if (_sharing) return;
    final text = _textController.text.trim();
    if (text.isEmpty) {
      _message(_isAr ? 'أضف نص البطاقة أولاً.' : 'Enter text for the card first.');
      return;
    }
    if (text.length > 700) {
      _message(_isAr ? 'اختصر النص إلى 700 حرف حتى يبقى واضحاً.' : 'Keep the card text under 700 characters for readability.');
      return;
    }

    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final object = _previewKey.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) {
        throw StateError('The card preview is not ready.');
      }
      final image = await object.toImage(pixelRatio: 3);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('Could not encode the card image.');
        final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        await AndroidNativeBridge.shareImageBytes(
          title: _isAr ? 'بطاقة من سكينة' : 'A card from Sakeenah',
          pngBytes: bytes,
        );
      } finally {
        image.dispose();
      }
    } catch (_) {
      _message(_isAr
          ? 'تعذّر تجهيز البطاقة للمشاركة. تأكد من فتح التطبيق على أندرويد.'
          : 'Could not prepare the card for sharing. Open the Android app and try again.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    final theme = _themes[_themeIndex];
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 16, 18, dockClearance),
      children: [
        Text(
          _isAr ? 'مصمم بطاقات المشاركة' : 'Share card designer',
          style: TextStyle(color: palette.ink, fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 5),
        Text(
          _isAr ? 'حوّل اقتباساً أو ذكراً إلى بطاقة صورة من تصميمك.' : 'Turn a reflection or dhikr into a designed image card.',
          style: TextStyle(color: palette.inkMuted, fontSize: 12, height: 1.45),
        ),
        const SizedBox(height: 16),
        Center(
          child: RepaintBoundary(
            key: _previewKey,
            child: _CardPreview(
              text: _textController.text.trim(),
              source: _sourceController.text.trim(),
              theme: theme,
              isArabic: _isAr,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(_isAr ? 'النص' : 'Card text', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        TextField(
          controller: _textController,
          minLines: 3,
          maxLines: 6,
          maxLength: 700,
          onChanged: (_) => setState(() {}),
          textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
          decoration: InputDecoration(
            hintText: _isAr ? 'اكتب النص الذي تريد مشاركته…' : 'Write what you want to share…',
            filled: true,
            fillColor: palette.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 6),
        Text(_isAr ? 'المصدر أو التذييل' : 'Source or footer', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        TextField(
          controller: _sourceController,
          maxLength: 100,
          onChanged: (_) => setState(() {}),
          textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
          decoration: InputDecoration(
            hintText: _isAr ? 'مثال: سورة الشرح • الآية ٦' : 'Example: Quran • Ash-Sharh 94:6',
            filled: true,
            fillColor: palette.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 6),
        Text(_isAr ? 'النمط' : 'Style', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_themes.length, (index) {
            final choice = _themes[index];
            final selected = index == _themeIndex;
            return ChoiceChip(
              selected: selected,
              label: Text(_isAr ? choice.nameAr : choice.nameEn),
              onSelected: (_) => setState(() => _themeIndex = index),
              selectedColor: palette.terracottaSoft,
              labelStyle: TextStyle(color: selected ? palette.terracotta : palette.ink),
              side: BorderSide(color: selected ? palette.terracotta : palette.hairline),
            );
          }),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _sharing ? null : _shareCard,
          icon: _sharing
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.share_rounded),
          label: Text(_sharing
              ? (_isAr ? 'جارٍ تجهيز الصورة…' : 'Preparing image…')
              : (_isAr ? 'مشاركة البطاقة كصورة' : 'Share card as image')),
          style: FilledButton.styleFrom(
            backgroundColor: palette.terracotta,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isAr
              ? 'تُنشأ الصورة على الجهاز، ثم تختار بنفسك التطبيق الذي تريد المشاركة إليه.'
              : 'The image is rendered on your device. You choose where to share it.',
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
        ),
      ],
    );
  }
}

class _CardTheme {
  final String nameAr;
  final String nameEn;
  final Color backgroundA;
  final Color backgroundB;
  final Color foreground;
  final Color accent;

  const _CardTheme({
    required this.nameAr,
    required this.nameEn,
    required this.backgroundA,
    required this.backgroundB,
    required this.foreground,
    required this.accent,
  });
}

class _CardPreview extends StatelessWidget {
  final String text;
  final String source;
  final _CardTheme theme;
  final bool isArabic;

  const _CardPreview({
    required this.text,
    required this.source,
    required this.theme,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Container(
        width: 310,
        constraints: const BoxConstraints(maxWidth: 310),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [theme.backgroundA, theme.backgroundB],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.accent.withValues(alpha: .55), width: 1.2),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -38,
              right: -44,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.accent.withValues(alpha: .22), width: 1.5),
                ),
              ),
            ),
            Positioned(
              bottom: -58,
              left: -56,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.accent.withValues(alpha: .18), width: 1.5),
                ),
              ),
            ),
            Column(
              children: [
                const Spacer(),
                Icon(Icons.auto_awesome_rounded, color: theme.accent, size: 28),
                const SizedBox(height: 20),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Text(
                        text.isEmpty ? (isArabic ? 'نص البطاقة' : 'Your text') : text,
                        textAlign: TextAlign.center,
                        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: text.length > 180 ? 17 : text.length > 90 ? 20 : 24,
                          height: 1.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(width: 52, height: 1.5, color: theme.accent),
                const SizedBox(height: 13),
                Text(
                  source.isEmpty ? (isArabic ? 'المصدر' : 'Source') : source,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.accent, fontSize: 11, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  isArabic ? 'سَكِينَة' : 'SAKEENAH',
                  style: TextStyle(
                    color: theme.foreground.withValues(alpha: .72),
                    letterSpacing: 2.5,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
