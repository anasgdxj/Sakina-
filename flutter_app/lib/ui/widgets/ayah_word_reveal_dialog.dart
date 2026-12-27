import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/ayah_reveal_sequence.dart';
import '../../core/theme/sakeenah_theme.dart';

class AyahWordRevealDialog extends StatefulWidget {
  const AyahWordRevealDialog({
    super.key,
    required this.ayahText,
    required this.palette,
    required this.isArabic,
    required this.fontSize,
  });

  final String ayahText;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final double fontSize;

  static Future<void> show(
    BuildContext context, {
    required String ayahText,
    required SakeenahSanctuaryPalette palette,
    required bool isArabic,
    required double fontSize,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => AyahWordRevealDialog(
        ayahText: ayahText,
        palette: palette,
        isArabic: isArabic,
        fontSize: fontSize,
      ),
    );
  }

  @override
  State<AyahWordRevealDialog> createState() => _AyahWordRevealDialogState();
}

class _AyahWordRevealDialogState extends State<AyahWordRevealDialog> {
  Timer? _timer;
  int _visibleWords = 0;
  bool _isPlaying = false;

  int get _totalWords => AyahRevealSequence.wordCount(widget.ayahText);
  bool get _isComplete => _visibleWords >= _totalWords;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    if (_totalWords == 0) return;
    if (_isComplete) {
      setState(() => _visibleWords = 0);
    }
    _timer?.cancel();
    setState(() => _isPlaying = true);
    _timer = Timer.periodic(const Duration(milliseconds: 650), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _visibleWords = (_visibleWords + 1).clamp(0, _totalWords).toInt();
        if (_visibleWords >= _totalWords) {
          _isPlaying = false;
          timer.cancel();
          _timer = null;
        }
      });
    });
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
    if (mounted) setState(() => _isPlaying = false);
  }

  void _reset() {
    _pause();
    setState(() => _visibleWords = 0);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final visibleText = AyahRevealSequence.visibleText(
      widget.ayahText,
      _visibleWords,
    );
    final progress = _totalWords == 0 ? 1.0 : _visibleWords / _totalWords;

    return AlertDialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        widget.isArabic ? 'تدرّج كلمات الآية' : 'Ayah word-by-word',
        style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                constraints: const BoxConstraints(minHeight: 128),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  visibleText.isEmpty ? '…' : visibleText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    color: palette.ink,
                    fontSize: widget.fontSize,
                    height: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: palette.hairline,
                color: palette.terracotta,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              widget.isArabic
                  ? '$_visibleWords من $_totalWords كلمة'
                  : '$_visibleWords of $_totalWords words',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _reset,
          child: Text(widget.isArabic ? 'إعادة' : 'Reset'),
        ),
        FilledButton.icon(
          onPressed: _totalWords == 0 ? null : (_isPlaying ? _pause : _start),
          icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
          label: Text(
            _isPlaying
                ? (widget.isArabic ? 'إيقاف مؤقت' : 'Pause')
                : (_isComplete
                    ? (widget.isArabic ? 'إعادة العرض' : 'Replay')
                    : (widget.isArabic ? 'ابدأ' : 'Start')),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: palette.celestial,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
