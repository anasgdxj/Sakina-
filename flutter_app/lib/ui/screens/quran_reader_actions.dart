part of 'quran_reader_screen.dart';

extension _QuranReaderActions on _QuranReaderScreenState {
  String _ayahKey(OfflineAyah ayah) => '${ayah.surahNumber}:${ayah.ayahNumber}';

  int get _hifzDueCount => _hifzProgress.values.where((record) {
        final nextReview = (record['nextReviewAtMs'] as num?)?.toInt() ?? 0;
        return nextReview <= DateTime.now().millisecondsSinceEpoch;
      }).length;

  String _hifzLevelLabel(String level) {
    if (widget.isArabic) {
      return switch (level) {
        'REVIEWING' => 'قيد التثبيت',
        'MASTERED' => 'متقن',
        _ => 'إضافة لخطة الحفظ',
      };
    }
    return switch (level) {
      'REVIEWING' => 'Reviewing',
      'MASTERED' => 'Mastered',
      _ => 'Add to Hifz',
    };
  }

  Future<void> _advanceHifzMastery(OfflineAyah ayah) async {
    final key = _ayahKey(ayah);
    final current = _hifzProgress[key]?['masteryLevel']?.toString() ?? 'NEW';
    final next = switch (current) {
      'NEW' => 'REVIEWING',
      'REVIEWING' => 'MASTERED',
      _ => 'NEW',
    };
    try {
      final rows = await AndroidNativeBridge.updateAyahHifzMastery(
        surahNumber: ayah.surahNumber,
        ayahNumber: ayah.ayahNumber,
        level: next,
      );
      if (!mounted) return;
      _updateReaderState(() {
        _hifzProgress = {
          for (final row in rows)
            if (row['ayahId'] != null) row['ayahId'].toString(): row,
        };
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isArabic
              ? 'تعذّر حفظ مستوى الحفظ لهذه الآية.'
              : 'Could not save the memorization level for this verse.'),
        ),
      );
    }
  }

  String _normalizeArabicForSearch(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<({OfflineSurah surah, OfflineAyah ayah})> _collectVisibleAyahs(
    OfflineSurah currentSurah,
  ) {
    final query = _normalizeArabicForSearch(_searchQuery);
    final isFiltering = _showBookmarksOnly || _showHifzDueOnly || query.length >= 2;
    if (!isFiltering) {
      return currentSurah.ayahs
          .map((ayah) => (surah: currentSurah, ayah: ayah))
          .toList(growable: false);
    }

    final matches = <({OfflineSurah surah, OfflineAyah ayah})>[];
    for (final candidateSurah in _surahs) {
      for (final ayah in candidateSurah.ayahs) {
        if (_showBookmarksOnly && !_bookmarkedAyahKeys.contains(_ayahKey(ayah))) {
          continue;
        }
        if (_showHifzDueOnly) {
          final record = _hifzProgress[_ayahKey(ayah)];
          final nextReview = (record?['nextReviewAtMs'] as num?)?.toInt() ?? 0;
          if (record == null || nextReview > DateTime.now().millisecondsSinceEpoch) {
            continue;
          }
        }
        if (query.length >= 2 &&
            !_normalizeArabicForSearch(ayah.uthmaniText).contains(query)) {
          continue;
        }
        matches.add((surah: candidateSurah, ayah: ayah));
        if (matches.length >= 100) return matches;
      }
    }
    return matches;
  }

  Future<void> _toggleBookmark(OfflineAyah ayah) async {
    try {
      final updated = await QuranReaderStore.toggleBookmark(
        surahNumber: ayah.surahNumber,
        ayahNumber: ayah.ayahNumber,
      );
      if (!mounted) return;
      _updateReaderState(() => _bookmarkedAyahKeys = updated);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'تعذّر حفظ العلامة على هذا الجهاز.'
                : 'The bookmark could not be saved on this device.',
          ),
        ),
      );
    }
  }

  Future<void> _saveLastRead(OfflineAyah ayah) async {
    try {
      await QuranReaderStore.saveLastRead(
        surahNumber: ayah.surahNumber,
        ayahNumber: ayah.ayahNumber,
      );
      unawaited(AndroidNativeBridge.refreshHomeWidgets());
    } catch (_) {
      // Reading is not blocked if progress storage is unavailable.
    }
  }

  void _openZenToolsSheet(BuildContext context, SakeenahSanctuaryPalette palette) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: SingleChildScrollView(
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
                          _updateReaderState(() => _fontSize = v);
                          unawaited(_persistReaderPreferences());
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.self_improvement_rounded),
                  title: Text(
                    widget.isArabic ? 'وضع القراءة الهادئ' : 'Quiet reading mode',
                    style: TextStyle(color: palette.ink),
                  ),
                  subtitle: Text(
                    widget.isArabic ? 'تقليل المشتتات وإبراز النص' : 'Reduce distractions and focus on the text',
                    style: TextStyle(color: palette.inkMuted, fontSize: 12),
                  ),
                  value: _quietMode,
                  onChanged: (value) {
                    _updateReaderState(() => _quietMode = value);
                    setSheetState(() {});
                    unawaited(_persistReaderPreferences());
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: Text(
                    widget.isArabic ? 'خلفية دافئة للقراءة' : 'Warm reading background',
                    style: TextStyle(color: palette.ink),
                  ),
                  value: _warmBackground,
                  onChanged: (value) {
                    _updateReaderState(() => _warmBackground = value);
                    setSheetState(() {});
                    unawaited(_persistReaderPreferences());
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.isArabic ? 'راحة إضاءة الصفحة' : 'Page brightness comfort',
                        style: TextStyle(color: palette.inkMuted, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${(_readingComfort * 100).round()}%',
                      style: TextStyle(color: palette.carmine, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                Slider(
                  value: _readingComfort,
                  min: 0.55,
                  max: 1.0,
                  divisions: 9,
                  activeColor: palette.terracotta,
                  onChanged: (value) {
                    _updateReaderState(() => _readingComfort = value);
                    setSheetState(() {});
                    unawaited(_persistReaderPreferences());
                  },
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
                    _updateReaderState(() => _showTranslation = v);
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
                          checkmarkColor: palette.isDark ? Colors.white : palette.canvas,
                          label: Text(
                            '${count}x',
                            style: TextStyle(
                              color: selected ? (palette.isDark ? Colors.white : palette.canvas) : palette.ink,
                            ),
                          ),
                          onSelected: (_) {
                            setSheetState(() {});
                            _updateReaderState(() => _repeatTarget = count);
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
    _saveLastRead(ayah);
    final tafsirFuture = QuranTafsirRepository.instance.loadAyahTafsir(
      surahNumber: surah.number,
      ayahNumber: ayah.ayahNumber,
      expectedAyahCount: surah.ayahCount,
    );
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
              FutureBuilder<QuranTafsirEntry?>(
                future: tafsirFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.terracotta,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.isArabic ? 'تحميل التفسير الميسّر…' : 'Loading tafsir…',
                            style: TextStyle(color: palette.inkMuted),
                          ),
                        ],
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Text(
                      widget.isArabic
                          ? 'التفسير غير متاح حالياً. تحقق من الاتصال ثم أعد فتح الآية.'
                          : 'Tafsir is unavailable. Check your connection and reopen this verse.',
                      style: TextStyle(color: palette.inkMuted, fontSize: 13.5, height: 1.5),
                    );
                  }
                  final tafsir = snapshot.data;
                  if (tafsir == null) {
                    return Text(
                      widget.isArabic ? 'لا يتوفر تفسير لهذه الآية.' : 'No tafsir is available for this verse.',
                      style: TextStyle(color: palette.inkMuted, fontSize: 13.5),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tafsir.text,
                        style: TextStyle(color: palette.inkMuted, fontSize: 16, height: 1.75),
                      ),
                      if (tafsir.footnotes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          tafsir.footnotes,
                          style: TextStyle(color: palette.inkSubtle, fontSize: 12.5, height: 1.5),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        '${QuranTafsirRepository.sourceName}\n${QuranTafsirRepository.sourceSite} • ${QuranTafsirRepository.sourceVersion}',
                        style: TextStyle(color: palette.inkSubtle, fontSize: 11.5, height: 1.5),
                      ),
                    ],
                  );
                },
              ),
              if (ayah.translationEn.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  ayah.translationEn,
                  style: TextStyle(color: palette.inkSubtle, fontSize: 13.5),
                ),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _runAudioAction(() async {
                        if (isPlayingThis) {
                          await AndroidNativeBridge.toggleQuranAudio();
                        } else {
                          await AndroidNativeBridge.playQuranAudio(
                            surahNumber: ayah.surahNumber,
                            ayahNumber: ayah.ayahNumber,
                            audioUrl:
                                'https://cdn.islamic.network/quran/audio/128/$_selectedReciterId/${ayah.globalNumber}.mp3',
                            reciterId: _selectedReciterId,
                            reciterArabicName: _reciterName(_selectedReciterId),
                            repeatTarget: _repeatTarget,
                          );
                        }
                      });
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.celestial,
                      foregroundColor: palette.isDark ? Colors.white : palette.canvas,
                    ),
                    icon: Icon(isPlayingThis ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    label: Text(widget.isArabic ? 'استماع' : 'Listen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => AndroidNativeBridge.shareLocalNoteOrFile(
                      title: 'سورة ${surah.nameAr} (${ayah.ayahNumber})',
                      content: '${ayah.uthmaniText}\n\n${ayah.tafsirAr}',
                    ),
                    icon: const Icon(Icons.ios_share_rounded),
                    label: Text(widget.isArabic ? 'مشاركة' : 'Share'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _toggleBookmark(ayah);
                    },
                    icon: Icon(
                      _bookmarkedAyahKeys.contains(_ayahKey(ayah))
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                    label: Text(
                      _bookmarkedAyahKeys.contains(_ayahKey(ayah))
                          ? (widget.isArabic ? 'إزالة الحفظ' : 'Remove bookmark')
                          : (widget.isArabic ? 'حفظ الآية' : 'Bookmark verse'),
                    ),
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
