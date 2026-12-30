part of 'quran_reader_screen.dart';

extension _QuranReaderView on _QuranReaderScreenState {
  Widget _buildReaderScreen(BuildContext context) {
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
    final normalizedQuery = _normalizeArabicForSearch(_searchQuery);
    final isFilteringAyahs = _showBookmarksOnly || _showHifzDueOnly || normalizedQuery.length >= 2;
    final visibleAyahs = _collectVisibleAyahs(surah);
    if (!isFilteringAyahs && _pageController != null && _pageStartIndex.isNotEmpty) {
      return _buildMushafLayout(context, palette, surah);
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        sanctuaryDockBottomPadding(context),
      ),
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
        const SizedBox(height: 10),
        if (_visibleAudioErrorMessage?.isNotEmpty == true)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.terracottaSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.terracotta.withValues(alpha: 0.45)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline_rounded, color: palette.terracotta, size: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isArabic ? 'تنبيه مشغل القرآن' : 'Quran playback notice',
                        style: TextStyle(
                          color: palette.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _visibleAudioErrorMessage!,
                        style: TextStyle(color: palette.inkMuted, fontSize: 12, height: 1.4),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: widget.isArabic ? 'إخفاء رسالة الخطأ' : 'Dismiss error',
                  onPressed: () {
                    _updateReaderState(() => _localAudioErrorMessage = null);
                    widget.onDismissAudioError();
                  },
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 18),
                ),
              ],
            ),
          ),

        // Search and saved verses operate over the complete local Quran corpus.
        Container(
          padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.hairline, width: 0.8),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: palette.terracotta),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => _updateReaderState(() => _searchQuery = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: widget.isArabic ? 'ابحث في آيات القرآن' : 'Search all Quran verses',
                    hintStyle: TextStyle(color: palette.inkSubtle, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  style: TextStyle(color: palette.ink, fontSize: 14),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                IconButton(
                  tooltip: widget.isArabic ? 'مسح البحث' : 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    _updateReaderState(() => _searchQuery = '');
                  },
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 19),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: FilterChip(
                selected: _showBookmarksOnly,
                selectedColor: sanctuaryChipSelectedBackground(palette),
                checkmarkColor: sanctuaryChipSelectedForeground(palette),
                backgroundColor: palette.surface,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                side: BorderSide(color: _showBookmarksOnly ? palette.celestial : palette.hairline),
                label: Text(
                  widget.isArabic
                      ? 'المحفوظة (${_bookmarkedAyahKeys.length})'
                      : 'Saved (${_bookmarkedAyahKeys.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _showBookmarksOnly
                        ? sanctuaryChipSelectedForeground(palette)
                        : palette.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onSelected: (selected) => _updateReaderState(() => _showBookmarksOnly = selected),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: FilterChip(
                selected: _showHifzDueOnly,
                selectedColor: sanctuaryChipSelectedBackground(palette),
                checkmarkColor: sanctuaryChipSelectedForeground(palette),
                backgroundColor: palette.surface,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                labelPadding: const EdgeInsets.symmetric(horizontal: 3),
                side: BorderSide(color: _showHifzDueOnly ? palette.celestial : palette.hairline),
                label: Text(
                  widget.isArabic
                      ? 'للمراجعة (${_hifzDueCount})'
                      : 'Review (${_hifzDueCount})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _showHifzDueOnly
                        ? sanctuaryChipSelectedForeground(palette)
                        : palette.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onSelected: (selected) => _updateReaderState(() => _showHifzDueOnly = selected),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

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
                selectedColor: sanctuaryChipSelectedBackground(palette),
                checkmarkColor: sanctuaryChipSelectedForeground(palette),
                backgroundColor: palette.surface,
                side: BorderSide(color: selected ? palette.celestial : palette.hairline, width: 0.8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                label: Text(
                  '${item.number.toString().padLeft(2, '0')} · ${widget.isArabic ? item.nameAr : item.nameEn}',
                  style: TextStyle(
                    color: selected ? sanctuaryChipSelectedForeground(palette) : palette.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                onSelected: (_) => widget.onSelectSurah(item.number),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // 3. التقسيم اللامتناظر السويسري لرأس السورة (رقم ضخم + بيانات السورة)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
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
                  fontSize: 34,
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
                        fontSize: 19,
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
        const SizedBox(height: 8),
        ..._audioControlWidgets(context, palette, surah),
        const SizedBox(height: 12),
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

        if (isFilteringAyahs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.isArabic
                  ? '${visibleAyahs.length} نتيجة • البحث يشمل المصحف كاملاً'
                  : '${visibleAyahs.length} results • Search covers the full Quran',
              style: TextStyle(color: palette.inkMuted, fontSize: 12.5),
            ),
          ),
        if (isFilteringAyahs && visibleAyahs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Text(
              widget.isArabic ? 'لا توجد آيات مطابقة.' : 'No matching verses found.',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.inkMuted),
            ),
          ),

        // Quran reading, full-corpus search, and bookmarks share one Flutter view.
        ...visibleAyahs.map((entry) {
          final itemSurah = entry.surah;
          final ayah = entry.ayah;
          final isPlayingThis = widget.isAudioPlaying &&
              widget.playingSurah == ayah.surahNumber &&
              widget.playingAyah == ayah.ayahNumber;
          final isBookmarked = _bookmarkedAyahKeys.contains(_ayahKey(ayah));
          final hifzRecord = _hifzProgress[_ayahKey(ayah)];
          final hifzLevel = hifzRecord?['masteryLevel']?.toString() ?? 'NEW';

          return InkWell(
            onTap: () {
              _saveLastRead(ayah);
              if (itemSurah.number != widget.selectedSurahNumber) {
                widget.onSelectSurah(itemSurah.number);
              }
              _openAyahActionSheet(context, palette, itemSurah, ayah, isPlayingThis);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              decoration: BoxDecoration(
                color: isPlayingThis
                    ? palette.terracottaSoft
                    : isBookmarked
                        ? palette.surfaceMuted
                        : Colors.transparent,
                border: Border(
                  bottom: BorderSide(color: palette.hairline, width: 0.7),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                            _saveLastRead(ayah);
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
                          icon: Icon(
                            isPlayingThis
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_outline_rounded,
                            size: 22,
                            color: isPlayingThis ? palette.carmine : palette.terracotta,
                          ),
                          tooltip: widget.isArabic ? 'استماع' : 'Listen',
                        ),
                        if (isBookmarked)
                          Icon(Icons.bookmark_rounded, size: 16, color: palette.terracotta),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isFilteringAyahs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Text(
                              '${itemSurah.nameAr} • ${ayah.surahNumber}:${ayah.ayahNumber}',
                              style: TextStyle(
                                color: palette.terracotta,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        Text(
                          ayah.uthmaniText,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            color: palette.ink,
                            fontSize: _fontSize,
                            height: 1.9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: () => AyahWordRevealDialog.show(
                              context,
                              ayahText: ayah.uthmaniText,
                              palette: palette,
                              isArabic: widget.isArabic,
                              fontSize: _fontSize,
                            ),
                            icon: Icon(
                              Icons.animation_rounded,
                              size: 16,
                              color: palette.terracotta,
                            ),
                            label: Text(
                              widget.isArabic ? 'إظهار الكلمات تدريجياً' : 'Reveal words gradually',
                              style: TextStyle(
                                color: palette.terracotta,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: () => _advanceHifzMastery(ayah),
                            icon: Icon(Icons.school_outlined, size: 16, color: palette.terracotta),
                            label: Text(
                              _hifzLevelLabel(hifzLevel),
                              style: TextStyle(color: palette.terracotta, fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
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

  List<Widget> _audioControlWidgets(BuildContext context, SakeenahSanctuaryPalette palette, OfflineSurah surah) {
    return [
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 2, 8, 2),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.8),
          ),
          child: Row(
            children: [
              Icon(Icons.record_voice_over_rounded, size: 19, color: palette.terracotta),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.isArabic ? 'القارئ' : 'Reciter',
                  style: TextStyle(color: palette.inkMuted, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedReciterId,
                  dropdownColor: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  style: TextStyle(fontFamily: 'IBMPlexSansArabic', color: palette.ink, fontSize: 12.5, fontWeight: FontWeight.w800),
                  items: _QuranReaderScreenState._reciterNamesArabic.keys.map((id) {
                    return DropdownMenuItem<String>(
                      value: id,
                      child: Text(_reciterName(id)),
                    );
                  }).toList(growable: false),
                  onChanged: _selectReciter,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _runAudioAction(() async {
              if (widget.isAudioPlaying && widget.playingSurah == surah.number) {
                await AndroidNativeBridge.toggleQuranAudio();
                return;
              }
              await AndroidNativeBridge.playQuranSurahAudio(
                surahNumber: surah.number,
                ayahs: surah.ayahs
                    .map((ayah) => <String, int>{
                          'ayahNumber': ayah.ayahNumber,
                          'globalNumber': ayah.globalNumber,
                        })
                    .toList(growable: false),
                reciterId: _selectedReciterId,
                reciterArabicName: _reciterName(_selectedReciterId),
                repeatTarget: _repeatTarget,
              );
            }),
            icon: Icon(
              widget.isAudioPlaying && widget.playingSurah == surah.number
                  ? Icons.pause_circle_filled_rounded
                  : Icons.play_circle_fill_rounded,
            ),
            label: Text(
              widget.isArabic
                  ? (widget.isAudioPlaying && widget.playingSurah == surah.number
                      ? 'إيقاف مؤقت'
                      : 'تشغيل السورة كاملة')
                  : (widget.isAudioPlaying && widget.playingSurah == surah.number
                      ? 'Pause surah'
                      : 'Play full surah'),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: palette.isDark ? const Color(0xFF266B5B) : const Color(0xFF1C594B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 7),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 5),
        OutlinedButton.icon(
          onPressed: widget.isAudioPlaying || _recitationTimerMode != 'OFF'
              ? () => _openRecitationTimerSheet(context, palette)
              : null,
          icon: Icon(
            _recitationTimerMode == 'OFF'
                ? Icons.timer_outlined
                : Icons.timer,
            size: 18,
          ),
          label: Text(_recitationTimerLabel),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.terracotta,
            side: BorderSide(color: palette.hairline),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 8, 4),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline, width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _audioDownloadStatus == 'complete'
                        ? Icons.download_done_rounded
                        : Icons.download_for_offline_outlined,
                    color: palette.terracotta,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _audioDownloadStatus == 'complete'
                          ? (widget.isArabic ? 'التلاوة محفوظة دون إنترنت' : 'Audio saved for offline use')
                          : _audioDownloadStatus == 'downloading'
                              ? (widget.isArabic ? 'جارٍ تنزيل السورة…' : 'Downloading surah…')
                              : (widget.isArabic ? 'تنزيل تلاوة السورة' : 'Download surah audio'),
                      style: TextStyle(color: palette.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_audioDownloadStatus == 'downloading')
                    IconButton(
                      tooltip: widget.isArabic ? 'إلغاء التنزيل' : 'Cancel download',
                      visualDensity: VisualDensity.compact,
                      onPressed: _cancelCurrentSurahDownload,
                      icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                    )
                  else if (_audioDownloadStatus == 'complete')
                    IconButton(
                      tooltip: widget.isArabic ? 'حذف التنزيل' : 'Delete download',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _deleteCurrentSurahDownload(surah),
                      icon: Icon(Icons.delete_outline_rounded, color: palette.inkMuted),
                    )
                  else
                    IconButton(
                      tooltip: widget.isArabic ? 'تنزيل السورة' : 'Download surah',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _startCurrentSurahDownload(surah),
                      icon: Icon(Icons.download_rounded, color: palette.terracotta),
                    ),
                ],
              ),
              if (_audioDownloadStatus == 'downloading' ||
                  _audioDownloadStatus == 'complete' ||
                  _downloadedAyahs > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _totalDownloadAyahs <= 0
                        ? null
                        : _downloadedAyahs / _totalDownloadAyahs,
                    minHeight: 5,
                    backgroundColor: palette.hairline,
                    color: palette.carmine,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$_downloadedAyahs / ${_totalDownloadAyahs == 0 ? surah.ayahCount : _totalDownloadAyahs} ${widget.isArabic ? 'آية' : 'ayahs'}',
                  style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                ),
              ],
            ],
          ),
        ),
    ];
  }
}
