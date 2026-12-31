import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/offline_corpus.dart';
import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';

class MushafReaderScreen extends StatefulWidget {
  final SakinahV2Controller controller;

  const MushafReaderScreen({
    super.key,
    required this.controller,
  });

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  bool _chromeVisible = true;

  OfflineSurah get _currentSurah => widget.controller.surahs.firstWhere(
        (s) => s.number == widget.controller.selectedSurahNumber,
        orElse: () => widget.controller.surahs.first,
      );

  void _openSurahPicker(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SakinahSurface(
          radius: 22,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      isAr ? 'فهرس السور' : 'Surah Index',
                      style: SakinahType.ui(
                        size: 16,
                        weight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.controller.surahs.length}',
                      style: SakinahType.numeric(
                        size: 13,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.divider),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.controller.surahs.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    indent: 18,
                    color: palette.divider,
                  ),
                  itemBuilder: (ctx, idx) {
                    final s = widget.controller.surahs[idx];
                    final selected = s.number == widget.controller.selectedSurahNumber;
                    return ListTile(
                      onTap: () {
                        widget.controller.selectSurah(s.number);
                        Navigator.of(ctx).pop();
                      },
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: selected ? palette.accentSoft : palette.surfaceSecondary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${s.number}',
                          style: SakinahType.numeric(
                            size: 13,
                            weight: FontWeight.w700,
                            color: selected ? palette.accent : palette.textPrimary,
                          ),
                        ),
                      ),
                      title: Text(
                        isAr ? 'سورة ${s.nameAr}' : s.nameEn,
                        style: SakinahType.ui(
                          size: 15,
                          weight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: palette.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? '${s.revelationType} · ${s.ayahCount} آية · ص ${s.pageStart}'
                            : '${s.ayahCount} ayahs · p.${s.pageStart}',
                        style: SakinahType.numeric(
                          size: 12,
                          color: palette.textSecondary,
                        ),
                      ),
                      trailing: selected
                          ? Icon(CupertinoIcons.checkmark_alt, color: palette.accent, size: 18)
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAyahTafsirSheet(BuildContext context, OfflineSurah surah, OfflineAyah ayah) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    final noteController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 16,
        ),
        child: SakinahSurface(
          radius: 24,
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      '${surah.nameAr} · ${ayah.ayahNumber}',
                      style: SakinahType.numeric(
                        size: 15,
                        weight: FontWeight.w700,
                        color: palette.accent,
                      ),
                    ),
                    const Spacer(),
                    SakinahPressScale(
                      onTap: () => widget.controller.playAyahAudio(
                        surahNumber: surah.number,
                        ayahNumber: ayah.ayahNumber,
                        globalNumber: ayah.globalNumber,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: palette.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.play_fill, size: 13, color: palette.accent),
                            const SizedBox(width: 5),
                            Text(
                              isAr ? 'استماع' : 'Listen',
                              style: SakinahType.ui(
                                size: 12,
                                weight: FontWeight.w600,
                                color: palette.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SakinahPressScale(
                      onTap: () => widget.controller.toggleBookmark(
                        surah.number,
                        ayah.ayahNumber,
                      ),
                      child: Icon(
                        widget.controller.isBookmarked(surah.number, ayah.ayahNumber)
                            ? CupertinoIcons.bookmark_fill
                            : CupertinoIcons.bookmark,
                        size: 20,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  ayah.uthmaniText,
                  textDirection: TextDirection.rtl,
                  style: SakinahType.quran(
                    size: 22,
                    color: palette.textPrimary,
                    height: 2.0,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isAr ? 'التفسير الميسر' : 'Tafsir Al-Muyassar',
                  style: SakinahType.ui(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ayah.tafsirAr,
                  style: SakinahType.ui(
                    size: 14,
                    color: palette.textPrimary,
                    height: 1.6,
                  ),
                ),
                if (!isAr) ...[
                  const SizedBox(height: 8),
                  Text(
                    ayah.translationEn,
                    style: SakinahType.ui(
                      size: 13,
                      color: palette.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Divider(height: 1, color: palette.divider),
                const SizedBox(height: 14),
                Text(
                  isAr ? 'إضافة خاطرة' : 'Add Reflection',
                  style: SakinahType.ui(
                    size: 13,
                    weight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  style: SakinahType.ui(size: 14, color: palette.textPrimary),
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'اكتب تأملاً أو دعاءً مرتبطاً بهذه الآية...'
                        : 'Write a personal reflection on this ayah...',
                    hintStyle: SakinahType.ui(size: 13, color: palette.textTertiary),
                    filled: true,
                    fillColor: palette.surfaceSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SakinahPressScale(
                  onTap: () async {
                    if (noteController.text.trim().isEmpty) return;
                    await widget.controller.addReflection(
                      surahNumber: surah.number,
                      ayahNumber: ayah.ayahNumber,
                      verseSnippet: ayah.uthmaniText,
                      note: noteController.text,
                    );
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr ? 'حُفظت الخاطرة في دفترك' : 'Reflection saved',
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isAr ? 'حفظ الخاطرة' : 'Save Reflection',
                      style: SakinahType.ui(
                        size: 14,
                        weight: FontWeight.w700,
                        color: palette.isDark ? const Color(0xFF0C0D10) : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _arabicIndic(int value) {
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return value.toString().split('').map((digit) => digits[int.parse(digit)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    final surah = _currentSurah;

    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => setState(() => _chromeVisible = !_chromeVisible),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: SizedBox(height: _chromeVisible ? 64 : 18),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: SakinahSurface(
                    radius: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    child: Column(
                      children: [
                        Text(
                          'سورة ${surah.nameAr}',
                          style: SakinahType.quran(
                            size: 24,
                            color: palette.accent,
                            height: 2.0,
                          ),
                        ),
                        Text(
                          isAr
                              ? '${surah.revelationType} · ${surah.ayahCount} آية · صفحة ${surah.pageStart}'
                              : '${surah.nameEn} · ${surah.ayahCount} Ayahs · Page ${surah.pageStart}',
                          style: SakinahType.numeric(
                            size: 12,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          onPressed: () => widget.controller.playSurahAudio(surah.number),
                          icon: const Icon(CupertinoIcons.play_fill, size: 15),
                          label: Text(isAr ? 'تشغيل السورة كاملة' : 'Play full surah'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 110),
                sliver: SliverToBoxAdapter(
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: RichText(
                      textAlign: TextAlign.justify,
                      text: TextSpan(
                        style: SakinahType.quran(
                          size: widget.controller.readerFontSize,
                          color: palette.textPrimary,
                          height: 2.25,
                        ),
                        children: [
                          if (surah.number != 1 && surah.number != 9)
                            TextSpan(
                              text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n\n',
                              style: SakinahType.quran(
                                size: widget.controller.readerFontSize,
                                color: palette.accent,
                                height: 2.25,
                              ),
                            ),
                          for (final ayah in surah.ayahs) ...[
                            TextSpan(
                              text: '${ayah.uthmaniText} ',
                              style: SakinahType.quran(
                                size: widget.controller.readerFontSize,
                                color: widget.controller.isAudioPlaying &&
                                        widget.controller.playingSurah == surah.number &&
                                        widget.controller.playingAyah == ayah.ayahNumber
                                    ? palette.accent
                                    : palette.textPrimary,
                                height: 2.25,
                              ),
                            ),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.controller.recordReadingPosition(
                                  surah.number,
                                  ayah.ayahNumber,
                                ),
                                onLongPress: () => _openAyahTafsirSheet(
                                  context,
                                  surah,
                                  ayah,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: Text(
                                    '۝${_arabicIndic(ayah.ayahNumber)}',
                                    style: SakinahType.quran(
                                      size: widget.controller.readerFontSize * 0.78,
                                      color: widget.controller.isAudioPlaying &&
                                              widget.controller.playingSurah == surah.number &&
                                              widget.controller.playingAyah == ayah.ayahNumber
                                          ? palette.accent
                                          : palette.accent,
                                      height: 2.25,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const TextSpan(text: '  '),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Collapsible top chrome bar
        AnimatedPositioned(
          duration: const Duration(milliseconds: 220),
          curve: SakinahType.springCurve,
          top: _chromeVisible ? 0 : -110,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SakinahSurface(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    SakinahPressScale(
                      onTap: () => _openSurahPicker(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.list_bullet, size: 17, color: palette.accent),
                          const SizedBox(width: 8),
                          Text(
                            isAr ? 'سورة ${surah.nameAr}' : surah.nameEn,
                            style: SakinahType.ui(
                              size: 14.5,
                              weight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.chevron_down,
                            size: 14,
                            color: palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    SakinahPressScale(
                      onTap: () => widget.controller.setReaderFontSize(
                        widget.controller.readerFontSize - 2,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          'A-',
                          style: SakinahType.numeric(
                            size: 13,
                            weight: FontWeight.w700,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      widget.controller.readerFontSize.round().toString(),
                      style: SakinahType.numeric(
                        size: 12,
                        color: palette.accent,
                      ),
                    ),
                    SakinahPressScale(
                      onTap: () => widget.controller.setReaderFontSize(
                        widget.controller.readerFontSize + 2,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          'A+',
                          style: SakinahType.numeric(
                            size: 14,
                            weight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.controller.isAudioPlaying ||
            widget.controller.isAudioBuffering ||
            widget.controller.audioErrorMessage != null)
          Positioned(
            bottom: 12,
            left: 16,
            right: 16,
            child: SakinahSurface(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    widget.controller.audioErrorMessage != null
                        ? CupertinoIcons.exclamationmark_circle
                        : widget.controller.isAudioBuffering
                            ? CupertinoIcons.hourglass
                            : CupertinoIcons.waveform,
                    size: 18,
                    color: widget.controller.audioErrorMessage != null
                        ? palette.danger
                        : palette.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.controller.audioErrorMessage != null
                          ? (isAr ? 'تعذر تشغيل التلاوة' : 'Playback failed')
                          : widget.controller.isAudioBuffering
                              ? (isAr ? 'جارٍ تحميل التلاوة…' : 'Loading recitation…')
                              : isAr
                                  ? 'تلاوة · سورة ${widget.controller.playingSurah} : ${widget.controller.playingAyah}'
                                  : 'Playing · Surah ${widget.controller.playingSurah}:${widget.controller.playingAyah}',
                      style: SakinahType.numeric(
                        size: 13,
                        weight: FontWeight.w600,
                        color: widget.controller.audioErrorMessage != null
                            ? palette.danger
                            : palette.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.controller.isAudioPlaying)
                    SakinahPressScale(
                      onTap: widget.controller.toggleAudio,
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(CupertinoIcons.pause_fill, size: 18, color: palette.textPrimary),
                      ),
                    ),
                  SakinahPressScale(
                    onTap: widget.controller.stopAudio,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(CupertinoIcons.stop_fill, size: 18, color: palette.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
