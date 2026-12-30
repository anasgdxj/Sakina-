import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/sakeenah_theme.dart';
import '../../design/sakeenah_v4_tokens.dart';

class SakeenahAudioMiniIsland extends StatelessWidget {
  final SakeenahV4Palette palette;
  final SakeenahMaterialStyle materialStyle;
  final bool isArabic;
  final int surahNumber;
  final int ayahNumber;
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final VoidCallback onStop;

  const SakeenahAudioMiniIsland({
    super.key,
    required this.palette,
    required this.materialStyle,
    required this.isArabic,
    required this.surahNumber,
    required this.ayahNumber,
    required this.isPlaying,
    required this.isBuffering,
    required this.onOpen,
    required this.onToggle,
    required this.onStop,
  });

  String _localizedNumber(int value) {
    final digits = value.toString();
    if (!isArabic) return digits;
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    return digits.split('').map((digit) {
      final index = western.indexOf(digit);
      return index < 0 ? digit : arabic[index];
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final isGlass = materialStyle == SakeenahMaterialStyle.glass;
    final radius = BorderRadius.circular(28);
    final surface = Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        decoration: BoxDecoration(
          color: isGlass
              ? palette.surfaceRaised.withValues(alpha: 0.78)
              : palette.surfaceRaised,
          borderRadius: radius,
          border: Border.all(
            color: isGlass
                ? Colors.white.withValues(alpha: 0.78)
                : palette.line,
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: palette.isDark ? 0.24 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 9, 8),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey('audio-island-open'),
                  onTap: onOpen,
                  borderRadius: radius,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: palette.copperSoft,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            color: palette.copper,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isArabic ? 'التلاوة الجارية' : 'Now reciting',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SakeenahV4Type.meta(palette).copyWith(
                                  color: palette.inkMuted,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isArabic
                                    ? 'سورة ${_localizedNumber(surahNumber)}  ·  آية ${_localizedNumber(ayahNumber)}'
                                    : 'Surah $surahNumber  ·  Ayah $ayahNumber',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SakeenahV4Type.section(palette).copyWith(
                                  fontSize: 13,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (isBuffering)
                const SizedBox(
                  width: 40,
                  height: 40,
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                IconButton(
                  tooltip: isPlaying
                      ? (isArabic ? 'إيقاف مؤقت' : 'Pause recitation')
                      : (isArabic ? 'استئناف التلاوة' : 'Resume recitation'),
                  onPressed: onToggle,
                  constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: palette.copper,
                    size: 25,
                  ),
                ),
              IconButton(
                tooltip: isArabic ? 'إيقاف التلاوة' : 'Stop recitation',
                onPressed: onStop,
                constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.stop_rounded,
                  color: palette.inkMuted,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ClipRRect(
      borderRadius: radius,
      child: isGlass
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: surface,
            )
          : surface,
    );
  }
}
