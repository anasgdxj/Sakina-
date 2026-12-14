import 'package:flutter/material.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/quran_asset_repository.dart';

class QuranReaderScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int selectedSurahNumber;
  final bool isAudioPlaying;
  final int playingSurah;
  final int playingAyah;
  final ValueChanged<int> onSelectSurah;

  const QuranReaderScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.selectedSurahNumber,
    required this.isAudioPlaying,
    required this.playingSurah,
    required this.playingAyah,
    required this.onSelectSurah,
  });

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  double _fontSize = 26;
  bool _showTranslation = false;
  int _repeatTarget = 1;
  List<OfflineSurah> _surahs = const [];
  bool _isLoadingQuran = true;
  bool _quranLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadQuran();
  }

  Future<void> _loadQuran() async {
    setState(() {
      _isLoadingQuran = true;
      _quranLoadFailed = false;
    });
    try {
      final surahs = await QuranAssetRepository.load();
      if (!mounted) return;
      setState(() {
        _surahs = surahs;
        _isLoadingQuran = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _quranLoadFailed = true;
        _isLoadingQuran = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    if (_isLoadingQuran) {
      return Center(
        child: CircularProgressIndicator(color: palette.terracotta),
      );
    }
    if (_quranLoadFailed || _surahs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_outlined, size: 42, color: palette.terracotta),
              const SizedBox(height: 12),
              Text(
                widget.isArabic
                    ? 'تعذّر تحميل نص المصحف المحلي. أعد المحاولة.'
                    : 'The offline Quran text could not be loaded. Please retry.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.ink, height: 1.5),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loadQuran,
                child: Text(widget.isArabic ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
      );
    }
    final surah = _surahs.firstWhere(
      (s) => s.number == widget.selectedSurahNumber,
      orElse: () => _surahs.first,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        // 1. رأس سويسري مع زر فتح درج القراءة الصامتة
        SwissSectionBar(
          palette: palette,
          indexCode: '02',
          title: widget.isArabic ? 'السِفْرُ القرآني' : 'Zen Quran Reader',
          subtitle: widget.isArabic ? 'وضع القراءة الصامتة • متاح أوفلاين' : 'Quiet Reading Canvas • Offline',
          trailing: OutlinedButton.icon(
            onPressed: () => _openZenToolsSheet(context, palette),
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.ink,
              side: BorderSide(color: palette.hairline),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            ),
            icon: Icon(Icons.tune_rounded, size: 16, color: palette.terracotta),
            label: Text(
              widget.isArabic ? 'أدوات القراءة' : 'Tools',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. شريط السور الأوفلاين
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _surahs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = _surahs[index];
              final selected = item.number == surah.number;
              return ChoiceChip(
                selected: selected,
                selectedColor: palette.celestial,
                backgroundColor: palette.surface,
                side: BorderSide(color: selected ? palette.celestial : palette.hairline, width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                label: Text(
                  '${item.number.toString().padLeft(2, '0')} · ${widget.isArabic ? item.nameAr : item.nameEn}',
                  style: TextStyle(
                    color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                onSelected: (_) => widget.onSelectSurah(item.number),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // 3. التقسيم اللامتناظر السويسري لرأس السورة (رقم ضخم + بيانات السورة)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.hairline, width: 0.8),
          ),
          child: Row(
            children: [
              Text(
                surah.number.toString().padLeft(3, '0'),
                style: TextStyle(
                  color: palette.carmine,
                  fontSize: 48,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isArabic ? 'سورة ${surah.nameAr}' : 'Surah ${surah.nameEn}',
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.isArabic
                          ? '${surah.revelationType} • ${surah.ayahCount} آية' + (surah.pageStart > 0 ? ' • صفحة ${surah.pageStart}' : '')
                          : '${surah.ayahCount} Ayahs' + (surah.pageStart > 0 ? ' • Page ${surah.pageStart}' : ''),
                      style: TextStyle(color: palette.inkMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              SanctuaryPill(
                palette: palette,
                label: '${_repeatTarget}x',
                icon: Icons.repeat_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_showTranslation && surah.ayahs.every((ayah) => ayah.translationEn.isEmpty))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.isArabic
                  ? 'النص العربي متاح كاملاً دون اتصال. الترجمات والتفسير غير مضمّنة في هذا الإصدار المحلي.'
                  : 'The complete Arabic text is available offline. Translations and tafsir are not bundled in this offline release.',
              style: TextStyle(color: palette.inkMuted, fontSize: 12.5, height: 1.5),
            ),
          ),

        // 4. صفحة القراءة الصامتة: آيات صافية بفواصل شعرية سويسرية
        ...surah.ayahs.map((ayah) {
          final isPlayingThis = widget.isAudioPlaying &&
              widget.playingSurah == ayah.surahNumber &&
              widget.playingAyah == ayah.ayahNumber;

          return InkWell(
            onTap: () => _openAyahActionSheet(context, palette, surah, ayah, isPlayingThis),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              decoration: BoxDecoration(
                color: isPlayingThis ? palette.terracottaSoft : Colors.transparent,
                border: Border(
                  bottom: BorderSide(color: palette.hairline, width: 0.7),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // عمود الرقم السويسري + زر الاستماع السريع
                  SizedBox(
                    width: 44,
                    child: Column(
                      children: [
                        Text(
                          ayah.ayahNumber.toString().padLeft(2, '0'),
                          style: TextStyle(
                            color: isPlayingThis ? palette.carmine : palette.inkSubtle,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            if (isPlayingThis) {
                              AndroidNativeBridge.toggleQuranAudio();
                            } else {
                              AndroidNativeBridge.playQuranAudio(
                                surahNumber: ayah.surahNumber,
                                ayahNumber: ayah.ayahNumber,
                                audioUrl:
                                    'https://cdn.islamic.network/quran/audio/128/ar.alafasy/${ayah.globalNumber}.mp3',
                                reciterArabicName: 'مشاري راشد العفاسي',
                                repeatTarget: _repeatTarget,
                              );
                            }
                          },
                          icon: Icon(
                            isPlayingThis
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_outline_rounded,
                            size: 22,
                            color: isPlayingThis ? palette.carmine : palette.terracotta,
                          ),
                          tooltip: widget.isArabic ? 'استماع' : 'Listen',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          ayah.uthmaniText,
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: _fontSize,
                            height: 1.9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (_showTranslation && ayah.translationEn.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            ayah.translationEn,
                            style: TextStyle(
                              color: palette.inkMuted,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline, width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isArabic
                    ? 'مصدر النص العثماني: مشروع تنزيل (Tanzil). أُدرج النص كما ورد من المصدر دون تعديل.'
                    : 'Uthmani text source: Tanzil Project. The bundled text is preserved verbatim.',
                style: TextStyle(color: palette.inkMuted, fontSize: 12.5, height: 1.6),
              ),
              TextButton.icon(
                onPressed: AndroidNativeBridge.openTanzilSource,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('tanzil.net'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openZenToolsSheet(BuildContext context, SakeenahSanctuaryPalette palette) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isArabic ? 'أدوات القراءة الصامتة' : 'Zen Reader Settings',
                  style: TextStyle(color: palette.ink, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      widget.isArabic ? 'حجم الخط' : 'Font Size',
                      style: TextStyle(color: palette.inkMuted, fontWeight: FontWeight.w700),
                    ),
                    Expanded(
                      child: Slider(
                        value: _fontSize,
                        min: 20,
                        max: 36,
                        activeColor: palette.terracotta,
                        onChanged: (v) {
                          setSheetState(() {});
                          setState(() => _fontSize = v);
                        },
                      ),
                    ),
                    Text(
                      '${_fontSize.round()}',
                      style: TextStyle(
                        color: palette.carmine,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    widget.isArabic ? 'إظهار الترجمة الإنجليزية' : 'Show English Translation',
                    style: TextStyle(color: palette.ink),
                  ),
                  value: _showTranslation,
                  onChanged: (v) {
                    setSheetState(() {});
                    setState(() => _showTranslation = v);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.isArabic ? 'تكرار التلاوة' : 'Audio Repeat',
                      style: TextStyle(color: palette.ink),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [1, 3, 5].map((count) {
                        final selected = _repeatTarget == count;
                        return ChoiceChip(
                          selected: selected,
                          selectedColor: palette.celestial,
                          label: Text(
                            '${count}x',
                            style: TextStyle(
                              color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                            ),
                          ),
                          onSelected: (_) {
                            setSheetState(() {});
                            setState(() => _repeatTarget = count);
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAyahActionSheet(
    BuildContext context,
    SakeenahSanctuaryPalette palette,
    OfflineSurah surah,
    OfflineAyah ayah,
    bool isPlayingThis,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SanctuaryPill(
                palette: palette,
                label: '${surah.nameAr} • ${ayah.surahNumber}:${ayah.ayahNumber}',
                accentCarmine: true,
              ),
              const SizedBox(height: 14),
              Text(
                ayah.uthmaniText,
                style: TextStyle(color: palette.ink, fontSize: 25, height: 1.85),
              ),
              const SizedBox(height: 14),
              SwissHairline(palette: palette),
              const SizedBox(height: 12),
              if (ayah.tafsirAr.isNotEmpty)
                Text(
                  ayah.tafsirAr,
                  style: TextStyle(color: palette.inkMuted, fontSize: 16, height: 1.65),
                ),
              if (ayah.translationEn.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  ayah.translationEn,
                  style: TextStyle(color: palette.inkSubtle, fontSize: 13.5),
                ),
              ],
              if (ayah.tafsirAr.isEmpty && ayah.translationEn.isEmpty)
                Text(
                  widget.isArabic
                      ? 'التفسير والترجمة غير متاحين دون اتصال في هذا الإصدار.'
                      : 'Tafsir and translation are not available offline in this release.',
                  style: TextStyle(color: palette.inkMuted, fontSize: 13.5, height: 1.5),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (isPlayingThis) {
                          AndroidNativeBridge.toggleQuranAudio();
                        } else {
                          AndroidNativeBridge.playQuranAudio(
                            surahNumber: ayah.surahNumber,
                            ayahNumber: ayah.ayahNumber,
                            audioUrl:
                                'https://cdn.islamic.network/quran/audio/128/ar.alafasy/${ayah.globalNumber}.mp3',
                            reciterArabicName: 'مشاري راشد العفاسي',
                            repeatTarget: _repeatTarget,
                          );
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.celestial,
                        foregroundColor: palette.isDark ? palette.canvas : Colors.white,
                      ),
                      icon: Icon(isPlayingThis ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      label: Text(widget.isArabic ? 'استماع' : 'Listen'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () => AndroidNativeBridge.shareLocalNoteOrFile(
                      title: 'سورة ${surah.nameAr} (${ayah.ayahNumber})',
                      content: '${ayah.uthmaniText}\n\n${ayah.tafsirAr}',
                    ),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: Text(widget.isArabic ? 'مشاركة' : 'Share'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
