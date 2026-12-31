import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../data/offline_corpus.dart';
import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';

class ZadScreen extends StatefulWidget {
  final SakinahV2Controller controller;
  final VoidCallback onOpenPrayerQibla;

  const ZadScreen({
    super.key,
    required this.controller,
    required this.onOpenPrayerQibla,
  });

  @override
  State<ZadScreen> createState() => _ZadScreenState();
}

class _ZadScreenState extends State<ZadScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedMood = 'قلق';

  static const List<({String id, String ar, String en, String dua})> _moods = [
    (
      id: 'قلق',
      ar: 'قلق',
      en: 'Anxious',
      dua: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَأَنزِلْ عَلَى قَلْبِي سَكِينَةً وَطُمَأْنِينَةً.',
    ),
    (
      id: 'تعب',
      ar: 'تعب',
      en: 'Weary',
      dua: 'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي وَأَعِنِّي عَلَى طَاعَتِكَ.',
    ),
    (
      id: 'شكر',
      ar: 'شكر',
      en: 'Grateful',
      dua: 'رَبِّ أَوْزِعْنِي أَنْ أَشْكُرَ نِعْمَتَكَ الَّتِي أَنْعَمْتَ عَلَيَّ.',
    ),
    (
      id: 'فتور',
      ar: 'فتور',
      en: 'Low',
      dua: 'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ وَرُدَّنِي إِلَيْكَ رَدًّا جَمِيلًا.',
    ),
    (
      id: 'حيرة',
      ar: 'حيرة',
      en: 'Uncertain',
      dua: 'اللَّهُمَّ خِرْ لِي وَاخْتَرْ لِي، وَاهْدِنِي سَوَاءَ السَّبِيلِ.',
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _stripDiacritics(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .trim()
        .toLowerCase();
  }

  List<({OfflineSurah surah, OfflineAyah ayah})> _searchCorpus(String raw) {
    final q = _stripDiacritics(raw);
    if (q.isEmpty) return const [];
    final hits = <({OfflineSurah surah, OfflineAyah ayah})>[];
    for (final s in widget.controller.surahs) {
      for (final a in s.ayahs) {
        final haystack = _stripDiacritics(
          '${s.nameAr} ${a.uthmaniText} ${a.tafsirAr} ${a.translationEn} ${a.translationTr}',
        );
        if (haystack.contains(q)) {
          hits.add((surah: s, ayah: a));
          if (hits.length >= 12) return hits;
        }
      }
    }
    return hits;
  }

  List<({OfflineSurah surah, OfflineAyah ayah})> _moodVerses(String moodId) {
    final references = switch (moodId) {
      'قلق' => [(13, 28), (94, 5), (2, 286)],
      'تعب' => [(2, 286), (94, 5), (2, 153)],
      'شكر' => [(14, 7), (55, 13), (16, 18)],
      'فتور' => [(39, 53), (2, 286), (3, 139)],
      'حيرة' => [(42, 10), (65, 2), (2, 216)],
      _ => [(13, 28), (94, 5), (2, 286)],
    };
    final availableSurahs = widget.controller.surahs;
    if (availableSurahs.isEmpty) return const [];
    return references.map((reference) {
      // The first frame may render before the complete asset finishes loading.
      // Keep Zad usable during that brief interval, then use the curated references.
      final surah = availableSurahs.firstWhere(
        (item) => item.number == reference.$1,
        orElse: () => availableSurahs.first,
      );
      final ayah = surah.ayahs.firstWhere(
        (item) => item.ayahNumber == reference.$2,
        orElse: () => surah.ayahs.first,
      );
      return (surah: surah, ayah: ayah);
    }).toList(growable: false);
  }

  void _openAdhkarSheet(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AnimatedBuilder(
        animation: widget.controller,
        builder: (ctx, _) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
          child: SakinahSurface(
            radius: 24,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isAr ? 'الأذكار اليومية' : 'Daily Adhkar',
                  style: SakinahType.ui(
                    size: 17,
                    weight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: SakeenahOfflineCorpus.verifiedAdhkar.length,
                    separatorBuilder: (_, __) => Divider(height: 18, color: palette.divider),
                    itemBuilder: (_, idx) {
                      final d = SakeenahOfflineCorpus.verifiedAdhkar[idx];
                      final done = widget.controller.adhkarDoneToday.contains(d.id);
                      return InkWell(
                        onTap: () => widget.controller.toggleDhikrDone(d.id),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              done
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              size: 22,
                              color: done ? palette.success : palette.textTertiary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? d.titleAr : d.titleEn,
                                    style: SakinahType.ui(
                                      size: 14,
                                      weight: FontWeight.w700,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    d.arabicText,
                                    textDirection: TextDirection.rtl,
                                    style: SakinahType.ui(
                                      size: 14,
                                      color: palette.textSecondary,
                                      height: 1.6,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${d.sourceCitation} · ${d.recommendedCount}x',
                                    style: SakinahType.numeric(
                                      size: 11.5,
                                      color: palette.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openMemorizationSheet(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    final surah = widget.controller.surahs.firstWhere(
      (s) => s.number == widget.controller.selectedSurahNumber,
      orElse: () => widget.controller.surahs.first,
    );
    var hideText = false;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: SakinahSurface(
            radius: 24,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      isAr ? 'الحفظ والمراجعة · ${surah.nameAr}' : 'Memorization · ${surah.nameEn}',
                      style: SakinahType.ui(
                        size: 16,
                        weight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    CupertinoSwitch(
                      value: hideText,
                      activeTrackColor: palette.accent,
                      onChanged: (v) => setModalState(() => hideText = v),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'فعّل التبديل لإخفاء النص ومراجعة الحفظ' : 'Toggle to hide verse text for recall',
                  style: SakinahType.ui(size: 12, color: palette.textSecondary),
                ),
                const SizedBox(height: 14),
                for (final a in surah.ayahs.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.surfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        hideText ? '(${a.ayahNumber}) • • • • • •' : a.uthmaniText,
                        textDirection: TextDirection.rtl,
                        style: SakinahType.quran(
                          size: 20,
                          color: palette.textPrimary,
                          height: 2.0,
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

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.controller.isArabic;
    final hits = _searchCorpus(_query);
    final moodObj = _moods.firstWhere((m) => m.id == _selectedMood);
    final moodVerses = _moodVerses(_selectedMood);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'الزاد' : 'Zad',
                    style: SakinahType.ui(
                      size: 30,
                      weight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  Text(
                    isAr ? 'التدبّر والبحث دون إنترنت' : 'Offline Contemplation & Search',
                    style: SakinahType.ui(size: 13, color: palette.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // 1. Offline Diacritic-Insensitive Search
              SakinahSurface(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: SakinahType.ui(size: 14.5, color: palette.textPrimary),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    icon: Icon(CupertinoIcons.search, size: 18, color: palette.textSecondary),
                    hintText: isAr
                        ? 'ابحث في المصحف والتفسير بدون تشكيل...'
                        : 'Search Quran & Tafsir offline...',
                    hintStyle: SakinahType.ui(size: 13.5, color: palette.textTertiary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: Icon(CupertinoIcons.xmark_circle_fill,
                                size: 18, color: palette.textTertiary),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              if (_query.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                SakinahSurface(
                  radius: 18,
                  padding: const EdgeInsets.all(14),
                  child: hits.isEmpty
                      ? Text(
                          isAr ? 'لا توجد نتائج مطابقة.' : 'No matching results.',
                          style: SakinahType.ui(size: 13.5, color: palette.textSecondary),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < hits.length; i++) ...[
                              Text(
                                '${hits[i].surah.nameAr} · ${hits[i].ayah.ayahNumber}',
                                style: SakinahType.numeric(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hits[i].ayah.uthmaniText,
                                textDirection: TextDirection.rtl,
                                style: SakinahType.quran(
                                  size: 20,
                                  color: palette.textPrimary,
                                  height: 2.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hits[i].ayah.tafsirAr,
                                style: SakinahType.ui(
                                  size: 12.5,
                                  color: palette.textSecondary,
                                ),
                              ),
                              if (i < hits.length - 1)
                                Divider(height: 20, color: palette.divider),
                            ],
                          ],
                        ),
                ),
              ],
              const SizedBox(height: 18),

              // 2. Ayah Tailored to Your Day
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr ? 'آية على مقاس يومك' : 'Ayah for Your State',
                      style: SakinahType.ui(
                        size: 16,
                        weight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final m in _moods) ...[
                            SakinahPressScale(
                              onTap: () {
                                setState(() => _selectedMood = m.id);
                                final references = _moodVerses(m.id)
                                    .map((item) => item.surah.number)
                                    .toSet();
                                for (final number in references) {
                                  unawaited(widget.controller.ensureSurahDetails(number));
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: _selectedMood == m.id
                                      ? palette.accent
                                      : palette.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAr ? m.ar : m.en,
                                  style: SakinahType.ui(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: _selectedMood == m.id
                                        ? (palette.isDark
                                            ? const Color(0xFF0C0D10)
                                            : Colors.white)
                                        : palette.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (int i = 0; i < moodVerses.length; i++) ...[
                      Text(
                        '﴿ ${moodVerses[i].ayah.uthmaniText} ﴾',
                        textDirection: TextDirection.rtl,
                        style: SakinahType.quran(
                          size: 20,
                          color: palette.textPrimary,
                          height: 2.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${moodVerses[i].surah.nameAr} (${moodVerses[i].ayah.ayahNumber}) · ${moodVerses[i].ayah.tafsirAr}',
                        style: SakinahType.ui(
                          size: 12.5,
                          color: palette.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      if (i < moodVerses.length - 1)
                        Divider(height: 18, color: palette.divider),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        moodObj.dua,
                        textDirection: TextDirection.rtl,
                        style: SakinahType.ui(
                          size: 13,
                          weight: FontWeight.w600,
                          color: palette.accent,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3. Reflections Notebook
              SakinahSurface(
                radius: 20,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          isAr ? 'دفتر الخواطر والآيات' : 'Reflections Notebook',
                          style: SakinahType.ui(
                            size: 16,
                            weight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (widget.controller.reflections.isNotEmpty)
                          SakinahPressScale(
                            onTap: () async {
                              final exported = widget.controller.reflections
                                  .map((r) =>
                                      '[${r.surahNumber}:${r.ayahNumber}] ${r.verseSnippet}\n— ${r.note}')
                                  .join('\n\n');
                              await Clipboard.setData(ClipboardData(text: exported));
                              await AndroidNativeBridge.shareLocalNoteOrFile(
                                title: isAr ? 'خواطري في سَكِينَة' : 'Sakinah Reflections',
                                content: exported,
                              );
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(CupertinoIcons.share, size: 15, color: palette.accent),
                                const SizedBox(width: 4),
                                Text(
                                  isAr ? 'تصدير' : 'Export',
                                  style: SakinahType.ui(
                                    size: 12.5,
                                    weight: FontWeight.w600,
                                    color: palette.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (widget.controller.reflections.isEmpty)
                      Text(
                        isAr
                            ? 'اضغط مطولاً على أي آية في المصحف لإضافة خاطرة شخصية.'
                            : 'Long-press any ayah in Mushaf to add a personal reflection.',
                        style: SakinahType.ui(
                          size: 13,
                          color: palette.textSecondary,
                        ),
                      )
                    else
                      for (int i = 0;
                          i < widget.controller.reflections.length;
                          i++) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.controller.reflections[i].note,
                                    style: SakinahType.ui(
                                      size: 14,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${widget.controller.reflections[i].surahNumber}:${widget.controller.reflections[i].ayahNumber} · ${widget.controller.reflections[i].verseSnippet}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SakinahType.ui(
                                      size: 12,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                CupertinoIcons.trash,
                                size: 16,
                                color: palette.textTertiary,
                              ),
                              onPressed: () => widget.controller.deleteReflection(
                                widget.controller.reflections[i].id,
                              ),
                            ),
                          ],
                        ),
                        if (i < widget.controller.reflections.length - 1)
                          Divider(height: 12, color: palette.divider),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. Inset Grouped Tools
              SakinahInsetGroup(
                header: isAr ? 'أدوات الزاد' : 'Sanctuary Tools',
                children: [
                  _InsetToolRow(
                    icon: CupertinoIcons.sparkles,
                    title: isAr ? 'الأذكار اليومية' : 'Daily Adhkar',
                    trailingText:
                        '${widget.controller.adhkarDoneToday.length}/${SakeenahOfflineCorpus.verifiedAdhkar.length}',
                    onTap: () => _openAdhkarSheet(context),
                  ),
                  _InsetToolRow(
                    icon: CupertinoIcons.layers_alt,
                    title: isAr ? 'الحفظ والمراجعة' : 'Memorization & Review',
                    onTap: () => _openMemorizationSheet(context),
                  ),
                  _InsetToolRow(
                    icon: CupertinoIcons.compass,
                    title: isAr ? 'المواقيت والقبلة' : 'Prayer Times & Qibla',
                    trailingText: widget.controller.nextPrayer.formattedTime,
                    onTap: widget.onOpenPrayerQibla,
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _InsetToolRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  const _InsetToolRow({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: palette.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: SakinahType.ui(
                  size: 15,
                  weight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: SakinahType.numeric(
                  size: 13,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: palette.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
