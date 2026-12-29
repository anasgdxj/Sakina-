part of 'quran_reader_screen.dart';

const String _kArabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';

String _toArabicIndic(int value) {
  final buffer = StringBuffer();
  for (final unit in value.toString().codeUnits) {
    buffer.write(_kArabicIndicDigits[unit - 0x30]);
  }
  return buffer.toString();
}

int? _parseLocalizedReaderInteger(String value) {
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
  final normalized = value.trim().split('').map((character) {
    final arabicIndex = arabicDigits.indexOf(character);
    if (arabicIndex >= 0) return '$arabicIndex';
    final persianIndex = persianDigits.indexOf(character);
    if (persianIndex >= 0) return '$persianIndex';
    return character;
  }).join();
  return int.tryParse(normalized);
}

String _normalizeSurahSearchName(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('سورة', '');
}

int? _resolveSurahNumber(String value, List<OfflineSurah> surahs) {
  final numeric = _parseLocalizedReaderInteger(value);
  if (numeric != null) return numeric;
  final query = _normalizeSurahSearchName(value);
  if (query.isEmpty) return null;
  final matches = surahs.where((surah) {
    final arabic = _normalizeSurahSearchName(surah.nameAr);
    final english = _normalizeSurahSearchName(surah.nameEn);
    return arabic == query ||
        english == query ||
        arabic.startsWith(query) ||
        english.startsWith(query);
  }).toList(growable: false);
  return matches.length == 1 ? matches.single.number : null;
}

/// Page-by-page Madani mushaf reader: continuous verse text per page with
/// verse-end markers, swiping between the 604 pages like a printed mushaf.
extension _QuranMushafView on _QuranReaderScreenState {
  Widget _buildMushafLayout(BuildContext context, SakeenahSanctuaryPalette palette, OfflineSurah surah) {
    final controller = _pageController!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _mushafTopBar(context, palette, surah),
              if (_visibleAudioErrorMessage?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Material(
                    color: palette.terracottaSoft,
                    borderRadius: BorderRadius.circular(12),
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.error_outline_rounded, color: palette.terracotta),
                      title: Text(
                        _visibleAudioErrorMessage!,
                        style: TextStyle(color: palette.ink, fontSize: 12, height: 1.4),
                      ),
                      trailing: IconButton(
                        tooltip: widget.isArabic ? 'إخفاء' : 'Dismiss',
                        icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 18),
                        onPressed: () {
                          _updateReaderState(() => _localAudioErrorMessage = null);
                          widget.onDismissAudioError();
                        },
                      ),
                    ),
                  ),
                ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: _showAudioPanel
                    ? Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _audioControlWidgets(context, palette, surah),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Expanded(
          child: Directionality(
            // A mushaf always turns right-to-left, whatever the UI language.
            textDirection: TextDirection.rtl,
            child: PageView.builder(
              controller: controller,
              itemCount: _pageStartIndex.length,
              onPageChanged: _onMushafPageChanged,
              itemBuilder: (context, page) => _buildMushafPage(context, palette, page),
            ),
          ),
        ),
        SizedBox(height: sanctuaryDockBottomPadding(context) - 14 < 0 ? 0 : sanctuaryDockBottomPadding(context) - 14),
      ],
    );
  }

  void _onMushafPageChanged(int page) {
    if (page >= 0 && page < _pageStartIndex.length) {
      unawaited(_recordMushafPageRead(page + 1));
    }
    _updateReaderState(() => _currentPage = page);
    final range = _ayahRangeOfPage(page);
    if (range.$1 >= _flatAyahs.length) return;
    final first = _flatAyahs[range.$1];
    _saveLastRead(first);
    final onPage = _flatAyahs.sublist(range.$1, range.$2).any((a) => a.surahNumber == _activeSurahNumber);
    if (!onPage) _selectSurah(first.surahNumber);
  }

  Widget _mushafTopBar(BuildContext context, SakeenahSanctuaryPalette palette, OfflineSurah surah) {
    final playingSurah = widget.isAudioPlaying;
    Widget action(IconData icon, String label, VoidCallback onTap, {bool active = false}) {
      return Expanded(
        child: Tooltip(
          message: label,
          child: Material(
            color: active ? sanctuaryChipSelectedBackground(palette) : palette.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: active ? palette.celestial : palette.hairline, width: 0.8),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 38),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 18, color: active ? sanctuaryChipSelectedForeground(palette) : palette.terracotta),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active ? sanctuaryChipSelectedForeground(palette) : palette.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isArabic ? 'المصحف الشريف' : 'The Noble Mushaf',
                    style: TextStyle(color: palette.ink, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    widget.isArabic
                        ? 'سورة ${surah.nameAr} • صفحة ${_toArabicIndic(_currentPage + 1)} من ٦٠٤'
                        : 'Surah ${surah.nameEn} • Page ${_currentPage + 1} of 604',
                    style: TextStyle(color: palette.inkMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: widget.isArabic ? 'أدوات القراءة' : 'Reading tools',
              onPressed: () => _openZenToolsSheet(context, palette),
              icon: Icon(Icons.tune_rounded, color: palette.terracotta),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            action(Icons.menu_book_rounded, widget.isArabic ? 'السور والصفحات' : 'Index', () => _openIndexSheet(context, palette)),
            const SizedBox(width: 8),
            action(Icons.search_rounded, widget.isArabic ? 'بحث' : 'Search', () => _openSearchSheet(context, palette)),
            const SizedBox(width: 8),
            action(
              playingSurah ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
              widget.isArabic ? 'الاستماع' : 'Listen',
              () => _updateReaderState(() => _showAudioPanel = !_showAudioPanel),
              active: _showAudioPanel,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _jumpToAyahLocation({
    required int surahNumber,
    required int ayahNumber,
  }) async {
    if (surahNumber < 1 || surahNumber > _surahs.length) return;
    final surah = _surahs[surahNumber - 1];
    if (ayahNumber < 1 || ayahNumber > surah.ayahs.length) return;
    final ayah = surah.ayahs[ayahNumber - 1];
    _updateReaderState(() {
      _showBookmarksOnly = false;
      _showHifzDueOnly = false;
      _searchQuery = '';
      _searchController.clear();
    });
    _selectSurah(surahNumber);
    final page = _pageOfGlobalIndex(ayah.globalNumber - 1);
    _jumpToMushafPage(page);
    try {
      await QuranReaderStore.saveLastRead(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
    } catch (_) {
      // Navigation remains available if saving the location temporarily fails.
    }
  }

  void _openSearchSheet(BuildContext context, SakeenahSanctuaryPalette palette) {
    final surahController = TextEditingController();
    final ayahController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: widget.isArabic ? 'ابحث في آيات القرآن' : 'Search all Quran verses',
                prefixIcon: Icon(Icons.search_rounded, color: palette.terracotta),
              ),
              onChanged: (value) => _updateReaderState(() => _searchQuery = value),
              onSubmitted: (_) => Navigator.of(ctx).pop(),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isArabic ? 'الانتقال إلى سورة وآية' : 'Go to a Surah and Ayah',
              style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: surahController,
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(
                      labelText: widget.isArabic ? 'اسم السورة أو رقمها' : 'Surah name or number',
                      hintText: widget.isArabic ? 'البقرة أو 2' : 'Al-Baqarah or 2',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: ayahController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: widget.isArabic ? 'رقم الآية' : 'Ayah',
                      hintText: widget.isArabic ? '1' : '1',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    final surah = _resolveSurahNumber(surahController.text, _surahs);
                    final ayah = _parseLocalizedReaderInteger(ayahController.text);
                    if (surah == null || ayah == null ||
                        surah < 1 || surah > _surahs.length ||
                        ayah < 1 || ayah > _surahs[surah - 1].ayahs.length) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            widget.isArabic
                                ? 'أدخل اسم سورة أو رقمها ورقم آية صحيحين.'
                                : 'Enter a valid Surah name or number and Ayah number.',
                          ),
                        ),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    await _jumpToAyahLocation(surahNumber: surah, ayahNumber: ayah);
                  },
                  child: Text(widget.isArabic ? 'اذهب' : 'Go'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  selected: _showBookmarksOnly,
                  label: Text(widget.isArabic ? 'المحفوظة (${_bookmarkedAyahKeys.length})' : 'Saved (${_bookmarkedAyahKeys.length})'),
                  onSelected: (v) {
                    _updateReaderState(() => _showBookmarksOnly = v);
                    Navigator.of(ctx).pop();
                  },
                ),
                FilterChip(
                  selected: _showHifzDueOnly,
                  label: Text(widget.isArabic ? 'للمراجعة ($_hifzDueCount)' : 'Review ($_hifzDueCount)'),
                  onSelected: (v) {
                    _updateReaderState(() => _showHifzDueOnly = v);
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      surahController.dispose();
      ayahController.dispose();
    });
  }

  void _jumpToMushafPage(int page) {
    final controller = _pageController;
    if (controller == null || !controller.hasClients) return;
    controller.jumpToPage(page.clamp(0, _pageStartIndex.length - 1));
  }

  void _openIndexSheet(BuildContext context, SakeenahSanctuaryPalette palette) {
    final pageField = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: pageField,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.go,
                decoration: InputDecoration(
                  hintText: widget.isArabic ? 'اذهب إلى صفحة (١ – ٦٠٤)' : 'Go to page (1 – 604)',
                  prefixIcon: Icon(Icons.numbers_rounded, color: palette.terracotta),
                ),
                onSubmitted: (value) {
                  final page = _parseLocalizedReaderInteger(value);
                  if (page != null && page >= 1 && page <= 604) {
                    Navigator.of(ctx).pop();
                    _jumpToMushafPage(page - 1);
                  }
                },
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scroll,
                itemCount: _surahs.length,
                itemBuilder: (ctx, i) {
                  final item = _surahs[i];
                  final page = _pageOfGlobalIndex(item.ayahs.first.globalNumber - 1);
                  final current = item.number == widget.selectedSurahNumber;
                  return ListTile(
                    selected: current,
                    selectedColor: palette.terracotta,
                    leading: Text(
                      _toArabicIndic(item.number),
                      style: TextStyle(color: palette.carmine, fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    title: Text(
                      widget.isArabic ? 'سورة ${item.nameAr}' : '${item.nameEn} (${item.nameAr})',
                      style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      widget.isArabic
                          ? '${item.revelationType} • ${item.ayahCount} آية'
                          : '${item.ayahCount} ayahs',
                      style: TextStyle(color: palette.inkMuted, fontSize: 12),
                    ),
                    trailing: Text(
                      widget.isArabic ? 'ص ${_toArabicIndic(page + 1)}' : 'p. ${page + 1}',
                      style: TextStyle(color: palette.inkMuted, fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _selectSurah(item.number);
                      _jumpToMushafPage(page);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(pageField.dispose);
  }

  TapGestureRecognizer _recognizerFor(OfflineAyah ayah) {
    return _tapRecognizers.putIfAbsent(ayah.globalNumber, () {
      return TapGestureRecognizer()
        ..onTap = () {
          if (!mounted) return;
          final surah = _surahs[ayah.surahNumber - 1];
          if (surah.number != _activeSurahNumber) _selectSurah(surah.number);
          final playing = widget.isAudioPlaying &&
              widget.playingSurah == ayah.surahNumber &&
              widget.playingAyah == ayah.ayahNumber;
          _openAyahActionSheet(context, widget.palette, surah, ayah, playing);
        };
    });
  }

  Widget _buildMushafPage(BuildContext context, SakeenahSanctuaryPalette palette, int page) {
    final range = _ayahRangeOfPage(page);
    final ayahs = _flatAyahs.sublist(range.$1, range.$2);
    final readingSurface = _quietMode
        ? Color.lerp(
            palette.surface,
            _warmBackground ? const Color(0xFFF3E8D3) : palette.canvas,
            _readingComfort,
          )!
        : palette.surface;
    final readingInk = _quietMode && _warmBackground
        ? const Color(0xFF3D3328)
        : palette.ink;
    final blocks = <Widget>[];
    var spans = <InlineSpan>[];

    void flush() {
      if (spans.isEmpty) return;
      blocks.add(
        Text.rich(
          TextSpan(children: spans),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'Amiri',
            color: readingInk,
            fontSize: _fontSize,
            height: 2.5,
            decoration: TextDecoration.none,
          ),
          strutStyle: StrutStyle(fontFamily: 'Amiri', fontSize: _fontSize, height: 2.5),
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
        ),
      );
      spans = <InlineSpan>[];
    }

    for (final ayah in ayahs) {
      if (ayah.ayahNumber == 1) {
        flush();
        blocks.add(_surahBanner(palette, _surahs[ayah.surahNumber - 1], background: readingSurface, foreground: readingInk));
        if (ayah.surahNumber != 1 && ayah.surahNumber != 9) {
          blocks.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: readingInk,
                  fontSize: _fontSize,
                  height: 2.35,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          );
        }
      }
      final isPlaying = widget.isAudioPlaying &&
          widget.playingSurah == ayah.surahNumber &&
          widget.playingAyah == ayah.ayahNumber;
      final isBookmarked = _bookmarkedAyahKeys.contains(_ayahKey(ayah));
      final bg = isPlaying
          ? palette.terracotta.withValues(alpha: 0.22)
          : isBookmarked
              ? palette.terracotta.withValues(alpha: 0.10)
              : null;
      spans.add(
        TextSpan(
          text: ayah.uthmaniText,
          recognizer: _recognizerFor(ayah),
          style: TextStyle(backgroundColor: bg),
        ),
      );
      spans.add(
        TextSpan(
          text: ' \u06DD${_toArabicIndic(ayah.ayahNumber)} ',
          recognizer: _recognizerFor(ayah),
          style: TextStyle(
            color: isPlaying ? palette.carmine : palette.terracotta,
            fontWeight: FontWeight.w700,
            fontSize: _fontSize * 0.78,
            backgroundColor: bg,
          ),
        ),
      );
    }
    flush();

    final firstSurah = _surahs[ayahs.first.surahNumber - 1];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: readingSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.hairline, width: 0.9),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'سورة ${firstSurah.nameAr}',
                    style: TextStyle(color: palette.inkMuted, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'الجزء ${_toArabicIndic(_juzOfAyah(ayahs.first))}',
                    style: TextStyle(color: palette.inkMuted, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Divider(color: palette.hairline, height: 10, indent: 14, endIndent: 14),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _toArabicIndic(page + 1),
                style: TextStyle(color: palette.carmine, fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _surahBanner(SakeenahSanctuaryPalette palette, OfflineSurah surah, {Color? background, Color? foreground}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: background ?? palette.terracottaSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.terracotta.withValues(alpha: 0.5), width: 0.9),
      ),
      child: Text(
        'سورة ${surah.nameAr}',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Amiri',
          color: foreground ?? palette.ink,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  // First verse of each juz as (surah, ayah) – Tanzil metadata.
  static const List<(int, int)> _juzStarts = [
    (1, 1), (2, 142), (2, 253), (3, 93), (4, 24), (4, 148), (5, 82), (6, 111), (7, 88), (8, 41),
    (9, 93), (11, 6), (12, 53), (15, 1), (17, 1), (18, 75), (21, 1), (23, 1), (25, 21), (27, 56),
    (29, 46), (33, 31), (36, 28), (39, 32), (41, 47), (46, 1), (51, 31), (58, 1), (67, 1), (78, 1),
  ];

  int _juzOfAyah(OfflineAyah ayah) {
    var juz = 1;
    for (var i = 0; i < _juzStarts.length; i++) {
      final start = _juzStarts[i];
      if (ayah.surahNumber > start.$1 || (ayah.surahNumber == start.$1 && ayah.ayahNumber >= start.$2)) {
        juz = i + 1;
      }
    }
    return juz;
  }
}
