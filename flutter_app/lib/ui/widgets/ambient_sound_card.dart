import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';

class AmbientSoundCard extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const AmbientSoundCard({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<AmbientSoundCard> createState() => _AmbientSoundCardState();
}

class _AmbientSoundCardState extends State<AmbientSoundCard> {
  late final Stream<Map<String, dynamic>> _stateStream;
  String _soundscape = 'DAWN_BREEZE';
  bool _isMuted = true;
  bool _isPlaying = false;
  String? _error;

  static const _soundscapes = <String, (String, String)>{
    'DAWN_BREEZE': ('نسيم الفجر', 'Dawn breeze'),
    'TRANQUIL_WATER': ('خرير السكينة', 'Tranquil water'),
    'SACRED_HARMONIC': ('رنين السكون', 'Sacred harmony'),
  };

  @override
  void initState() {
    super.initState();
    _stateStream = AndroidNativeBridge.observeAmbientSoundState();
  }

  Future<void> _toggle() async {
    try {
      await AndroidNativeBridge.toggleAmbientSound();
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) {
        setState(() => _error = widget.isArabic
            ? 'تعذّر تشغيل الصوت على هذا الجهاز.'
            : 'Ambient audio is unavailable on this device.');
      }
    }
  }

  Future<void> _select(String value) async {
    try {
      await AndroidNativeBridge.setAmbientSoundscape(value);
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) {
        setState(() => _error = widget.isArabic
            ? 'تعذّر تغيير المشهد الصوتي.'
            : 'Could not change the soundscape.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isArabic = widget.isArabic;
    return StreamBuilder<Map<String, dynamic>>(
      stream: _stateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state != null) {
          _isMuted = state['isMuted'] != false;
          _isPlaying = state['isPlaying'] == true;
          _soundscape = state['soundscape'] as String? ?? _soundscape;
        }
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.graphic_eq_rounded, color: palette.terracotta),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'الأصوات الهادئة' : 'Ambient soundscapes',
                          style: TextStyle(
                            color: palette.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _isPlaying
                              ? (isArabic ? 'الصوت يعمل' : 'Playing')
                              : (isArabic ? 'تعمل دون ملفات صوتية إضافية' : 'Synthesized locally, no audio downloads'),
                          style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: !_isMuted,
                    onChanged: (_) => _toggle(),
                    activeColor: palette.terracotta,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _soundscapes.entries.map((entry) {
                  final selected = _soundscape == entry.key;
                  return ChoiceChip(
                    label: Text(isArabic ? entry.value.$1 : entry.value.$2),
                    selected: selected,
                    onSelected: (_) => _select(entry.key),
                    selectedColor: sanctuaryChipSelectedBackground(palette),
                    checkmarkColor: sanctuaryChipSelectedForeground(palette),
                    backgroundColor: palette.canvas,
                    labelStyle: TextStyle(
                      color: selected ? sanctuaryChipSelectedForeground(palette) : palette.inkMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(color: selected ? palette.terracotta : palette.hairline),
                  );
                }).toList(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: palette.terracotta, fontSize: 11.5)),
              ],
            ],
          ),
        );
      },
    );
  }
}
