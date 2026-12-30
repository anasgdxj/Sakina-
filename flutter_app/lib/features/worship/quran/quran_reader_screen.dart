import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../core/theme/sakeenah_theme.dart';
import '../../../data/offline_corpus.dart';
import '../../../data/quran_asset_repository.dart';
import '../../../data/quran_reader_store.dart';
import '../../../data/quran_tafsir_repository.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class SakeenahQuranReaderScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;

  const SakeenahQuranReaderScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.materialStyle = SakeenahMaterialStyle.glass,
  });

  @override
  State<SakeenahQuranReaderScreen> createState() => _SakeenahQuranReaderScreenState();
}

class _SakeenahQuranReaderScreenState extends State<SakeenahQuranReaderScreen> {
  List<OfflineSurah> _surahs = const [];
  List<OfflineAyah> _allAyahs = const [];
  List<({int surah, int ayah})> _pageStarts = const [];
  Set<String> _bookmarks = <String>{};
  int _selectedSurahNumber = 1;
  int _selectedAyahNumber = 1;
  int _currentPageNumber = 1;
  double _fontSize = 27;
  bool _chromeVisible = true;
  bool _loading = true;
  bool _playing = false;
  bool _busy = false;
  String? _error;
  StreamSubscription<Map<String, dynamic>>? _audioSubscription;
  late final PageController _pageController;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;
  SakeenahMaterialStyle get _materialStyle => widget.materialStyle;
  OfflineSurah? get _selectedSurah {
    for (final surah in _surahs) {
      if (surah.number == _selectedSurahNumber) return surah;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _load();
    _audioSubscription = AndroidNativeBridge.observeAudioState().listen(
      (event) {
        if (!mounted) return;
        setState(() => _playing = event['isPlaying'] == true);
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _audioSubscription?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        QuranAssetRepository.load(),
        QuranReaderStore.loadBookmarks(),
        QuranReaderStore.loadLastRead(),
        QuranAssetRepository.loadPageStarts(),
      ]);
      if (!mounted) return;
      final surahs = values[0] as List<OfflineSurah>;
      final bookmarks = values[1] as Set<String>;
      final lastRead = values[2] as Map<String, int>?;
      final pageStarts = values[3] as List<({int surah, int ayah})>;
      final requestedSurah = lastRead?['surah'] ?? 1;
      final requestedAyah = lastRead?['ayah'] ?? 1;
      final selected = surahs.firstWhere(
        (surah) => surah.number == requestedSurah,
        orElse: () => surahs.first,
      );
      final selectedAyahNumber =
          requestedAyah.clamp(1, selected.ayahCount).toInt();
      final selectedAyah = selected.ayahs.firstWhere(
        (ayah) => ayah.ayahNumber == selectedAyahNumber,
        orElse: () => selected.ayahs.first,
      );
      setState(() {
        _surahs = surahs;
        _allAyahs = surahs.expand((surah) => surah.ayahs).toList(growable: false);
        _pageStarts = pageStarts;
        _bookmarks = bookmarks;
        _selectedSurahNumber = selected.number;
        _selectedAyahNumber = selectedAyahNumber;
        _currentPageNumber = _pageForAyah(selectedAyah);
        _loading = false;
      });
      _jumpToSavedPage();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  int _pageIndexForPage(int pageNumber, {required bool spread}) {
    final safePage = pageNumber.clamp(1, _pageStarts.length).toInt();
    return spread ? (safePage - 1) ~/ 2 : safePage - 1;
  }

  void _jumpToSavedPage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;
      final spread = MediaQuery.sizeOf(context).width >= 760;
      _pageController.jumpToPage(
        _pageIndexForPage(_currentPageNumber, spread: spread),
      );
    });
  }

  int _globalIndexForLocation(int surah, int ayah) {
    return _allAyahs.indexWhere(
      (item) => item.surahNumber == surah && item.ayahNumber == ayah,
    );
  }

  List<OfflineAyah> _ayahsForPage(int pageNumber) {
    if (_allAyahs.isEmpty || _pageStarts.isEmpty) return const [];
    final safePage = pageNumber.clamp(1, _pageStarts.length).toInt();
    final first = _pageStarts[safePage - 1];
    final start = _globalIndexForLocation(first.surah, first.ayah);
    if (start < 0) return const [];
    final end = safePage < _pageStarts.length
        ? _globalIndexForLocation(
            _pageStarts[safePage].surah,
            _pageStarts[safePage].ayah,
          )
        : _allAyahs.length;
    if (end <= start) return const [];
    return _allAyahs.sublist(start, end);
  }

  void _changePage(int pageIndex, {required bool spread}) {
    final firstPage = spread ? pageIndex * 2 + 1 : pageIndex + 1;
    final ayahs = _ayahsForPage(firstPage);
    if (ayahs.isEmpty) return;
    final firstAyah = ayahs.first;
    setState(() {
      _currentPageNumber = firstPage;
      _selectedSurahNumber = firstAyah.surahNumber;
      _selectedAyahNumber = firstAyah.ayahNumber;
    });
    _savePosition(firstAyah.surahNumber, firstAyah.ayahNumber);
  }

  Future<void> _selectSurah(int? number) async {
    if (number == null) return;
    final surah = _surahs.firstWhere((item) => item.number == number);
    final ayah = surah.ayahs.first;
    final page = _pageForAyah(ayah);
    setState(() {
      _selectedSurahNumber = number;
      _selectedAyahNumber = 1;
      _currentPageNumber = page;
    });
    await _savePosition(number, 1);
    _jumpToSavedPage();
  }

  Future<void> _selectJuz(int number) async {
    const starts = <int>[
      1, 149, 260, 386, 517, 641, 751, 900, 1042, 1201,
      1328, 1479, 1649, 1803, 2030, 2215, 2484, 2674, 2876, 3215,
      3386, 3564, 3733, 4090, 4265, 4511, 4706, 5105, 5242, 5673,
    ];
    if (number < 1 || number > starts.length || starts[number - 1] > _allAyahs.length) return;
    final ayah = _allAyahs[starts[number - 1] - 1];
    final page = _pageForAyah(ayah);
    setState(() {
      _selectedSurahNumber = ayah.surahNumber;
      _selectedAyahNumber = ayah.ayahNumber;
      _currentPageNumber = page;
    });
    await _savePosition(ayah.surahNumber, ayah.ayahNumber);
    _jumpToSavedPage();
  }

  Future<void> _savePosition(int surahNumber, int ayahNumber) async {
    setState(() => _selectedAyahNumber = ayahNumber);
    try {
      await QuranReaderStore.saveLastRead(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(_isArabic ? 'تعذّر حفظ موضع القراءة.' : 'Could not save reading position.');
    }
  }

  Future<void> _toggleBookmark(OfflineAyah ayah) async {
    final key = '${ayah.surahNumber}:${ayah.ayahNumber}';
    try {
      final next = await QuranReaderStore.toggleBookmark(
        surahNumber: ayah.surahNumber,
        ayahNumber: ayah.ayahNumber,
      );
      if (!mounted) return;
      setState(() => _bookmarks = next);
      _showMessage(
        next.contains(key)
            ? (_isArabic ? 'أُضيفت العلامة إلى محفوظاتك.' : 'Added to your bookmarks.')
            : (_isArabic ? 'أُزيلت العلامة.' : 'Bookmark removed.'),
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(_isArabic ? 'تعذّر تحديث العلامة.' : 'Could not update the bookmark.');
    }
  }

  int _pageForAyah(OfflineAyah ayah) {
    var page = 1;
    for (var index = 0; index < _pageStarts.length; index++) {
      final start = _pageStarts[index];
      final isAtOrBefore = start.surah < ayah.surahNumber ||
          (start.surah == ayah.surahNumber && start.ayah <= ayah.ayahNumber);
      if (!isAtOrBefore) break;
      page = index + 1;
    }
    return page;
  }

  int _juzForAyah(OfflineAyah ayah) {
    const starts = <int>[
      1, 149, 260, 386, 517, 641, 751, 900, 1042, 1201,
      1328, 1479, 1649, 1803, 2030, 2215, 2484, 2674, 2876, 3215,
      3386, 3564, 3733, 4090, 4265, 4511, 4706, 5105, 5242, 5673,
    ];
    var juz = 1;
    for (var index = 0; index < starts.length; index++) {
      if (ayah.globalNumber < starts[index]) break;
      juz = index + 1;
    }
    return juz;
  }

  Future<void> _openAyahActions(OfflineAyah ayah) async {
    await _savePosition(ayah.surahNumber, ayah.ayahNumber);
    if (!mounted) return;
    final surah = _selectedSurah;
    if (surah == null) return;
    final tafsirFuture = QuranTafsirRepository.instance.loadAyahTafsir(
      surahNumber: surah.number,
      ayahNumber: ayah.ayahNumber,
      expectedAyahCount: surah.ayahCount,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _palette.surfaceRaised,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(22, 4, 22, 18 + MediaQuery.viewInsetsOf(sheetContext).bottom),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  surah.nameAr + ' · ' + (_isArabic ? 'الآية' : 'Ayah') + ' ' + ayah.ayahNumber.toString(),
                  style: SakeenahV4Type.section(_palette),
                ),
                const SizedBox(height: 14),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(ayah.uthmaniText, textAlign: TextAlign.center,
                    style: SakeenahV4Type.quranText(_palette).copyWith(fontSize: 27)),
                ),
                const SizedBox(height: 18),
                Text(_isArabic ? 'التفسير الميسّر' : 'Concise tafsir',
                  style: SakeenahV4Type.section(_palette).copyWith(fontSize: 16)),
                const SizedBox(height: 7),
                FutureBuilder<QuranTafsirEntry?>(
                  future: tafsirFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(children: [
                          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _palette.copper)),
                          const SizedBox(width: 10),
                          Text(_isArabic ? 'جارٍ تحميل التفسير…' : 'Loading tafsir…', style: SakeenahV4Type.meta(_palette)),
                        ]),
                      );
                    }
                    final entry = snapshot.data;
                    if (snapshot.hasError || entry == null || entry.text.trim().isEmpty) {
                      return Text(
                        _isArabic
                            ? 'التفسير غير متاح حالياً. يمكنك المحاولة عند توفر الاتصال؛ ولن يتأثر نص الآية.'
                            : 'Tafsir is unavailable right now. Try again when connected; the Quran text is unaffected.',
                        style: SakeenahV4Type.body(_palette).copyWith(color: _palette.inkMuted),
                      );
                    }
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(entry.text, textDirection: TextDirection.rtl, style: SakeenahV4Type.body(_palette).copyWith(fontSize: 15)),
                      if (entry.footnotes.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(entry.footnotes, textDirection: TextDirection.rtl, style: SakeenahV4Type.meta(_palette)),
                      ],
                      const SizedBox(height: 5),
                      Text(QuranTafsirRepository.sourceName, style: SakeenahV4Type.meta(_palette).copyWith(color: _palette.mineral)),
                    ]);
                  },
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await _toggleBookmark(ayah);
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    },
                    icon: Icon(_bookmarks.contains(ayah.surahNumber.toString() + ':' + ayah.ayahNumber.toString()) ? Icons.bookmark_remove_outlined : Icons.bookmark_add_outlined),
                    label: Text(_isArabic ? 'حفظ الآية' : 'Bookmark'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: ayah.uthmaniText));
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                      if (mounted) _showMessage(_isArabic ? 'نُسخت الآية.' : 'Ayah copied.');
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(_isArabic ? 'نسخ' : 'Copy'),
                  ),
                  FilledButton.icon(
                    onPressed: () { Navigator.of(sheetContext).pop(); _playFromAyah(ayah); },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(_isArabic ? 'استمع من الآية' : 'Play from ayah'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _playFromAyah(OfflineAyah ayah) async {
    final surah = _selectedSurah;
    if (surah == null || _busy) return;
    setState(() => _busy = true);
    try {
      await AndroidNativeBridge.playQuranSurahAudio(
        surahNumber: surah.number,
        ayahs: surah.ayahs.where((item) => item.ayahNumber >= ayah.ayahNumber).map((item) => <String, int>{
          'ayahNumber': item.ayahNumber,
          'globalNumber': item.globalNumber,
        }).toList(growable: false),
        reciterArabicName: 'مشاري راشد العفاسي',
        reciterId: 'ar.alafasy',
      );
      if (mounted) _showMessage(_isArabic ? 'بدأت التلاوة من الآية المحددة.' : 'Recitation started from the selected ayah.');
    } catch (_) {
      if (mounted) _showMessage(_isArabic ? 'تعذّر تشغيل التلاوة من هذه الآية.' : 'Could not play from this ayah.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  Future<void> _togglePlayback() async {
    final surah = _selectedSurah;
    if (surah == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (_playing) {
        await AndroidNativeBridge.stopQuranAudio();
      } else {
        await AndroidNativeBridge.playQuranSurahAudio(
          surahNumber: surah.number,
          ayahs: surah.ayahs
              .map((ayah) => <String, int>{
                    'ayahNumber': ayah.ayahNumber,
                    'globalNumber': ayah.globalNumber,
                  })
              .toList(growable: false),
          reciterArabicName: 'مشاري راشد العفاسي',
          reciterId: 'ar.alafasy',
        );
        _showMessage(_isArabic ? 'بدأت التلاوة في الخلفية.' : 'Background recitation started.');
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? (_isArabic ? 'تعذّر تشغيل التلاوة.' : 'Recitation could not start.'));
      }
    } catch (_) {
      if (mounted) {
        _showMessage(_isArabic ? 'تعذّر تشغيل التلاوة.' : 'Recitation could not start.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: _loading
            ? _loadingView()
            : _error != null
                ? _errorView()
                : _readerBody(),
      ),
    );
  }

  Widget _readerBody() {
    final surah = _selectedSurah;
    if (surah == null) return _errorView();
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final pageCount = wide ? (_pageStarts.length + 1) ~/ 2 : _pageStarts.length;

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _chromeVisible ? _readerHeader(surah) : const SizedBox.shrink(),
        ),
        Expanded(
          child: PageView.builder(
            key: ValueKey('mushaf-$wide'),
            controller: _pageController,
            reverse: true,
            physics: const BouncingScrollPhysics(),
            itemCount: pageCount,
            onPageChanged: (index) => _changePage(index, spread: wide),
            itemBuilder: (context, index) {
              final firstPage = wide ? index * 2 + 1 : index + 1;
              if (!wide) return _mushafPage(firstPage);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _mushafPage(firstPage)),
                  const SizedBox(width: 8),
                  if (firstPage + 1 <= _pageStarts.length)
                    Expanded(child: _mushafPage(firstPage + 1)),
                ],
              );
            },
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _chromeVisible ? _readerFooter(surah) : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _mushafPage(int pageNumber) {
    final palette = _palette;
    final ayahs = _ayahsForPage(pageNumber);
    final first = ayahs.isEmpty ? null : ayahs.first;
    final surah = first == null
        ? null
        : _surahs.firstWhere((item) => item.number == first.surahNumber);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _chromeVisible = !_chromeVisible),
      child: Container(
        margin: const EdgeInsetsDirectional.fromSTEB(5, 4, 5, 8),
        padding: const EdgeInsetsDirectional.fromSTEB(15, 12, 15, 12),
        decoration: BoxDecoration(
          color: palette.surfaceRaised,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: palette.line),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    surah?.nameAr ?? '',
                    style: SakeenahV4Type.meta(palette).copyWith(
                      color: palette.copper,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _isArabic ? 'الجزء ${first == null ? '' : _juzForAyah(first)}' : 'Juz ${first == null ? '' : _juzForAyah(first)}',
                  style: SakeenahV4Type.meta(palette),
                ),
              ],
            ),
            Divider(height: 14, color: palette.line),
            Expanded(
              child: ayahs.isEmpty
                  ? Center(
                      child: Text(
                        _isArabic ? 'تعذّر تحميل الصفحة' : 'Page unavailable',
                        style: SakeenahV4Type.meta(palette),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      itemCount: ayahs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 5),
                      itemBuilder: (context, index) {
                        final ayah = ayahs[index];
                        final key = '${ayah.surahNumber}:${ayah.ayahNumber}';
                        final bookmarked = _bookmarks.contains(key);
                        final selected = _selectedSurahNumber == ayah.surahNumber &&
                            _selectedAyahNumber == ayah.ayahNumber;
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () async {
                              setState(() {
                                _selectedSurahNumber = ayah.surahNumber;
                                _selectedAyahNumber = ayah.ayahNumber;
                                _currentPageNumber = pageNumber;
                              });
                              await _savePosition(ayah.surahNumber, ayah.ayahNumber);
                              if (mounted) await _openAyahActions(ayah);
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: Text(
                                        ayah.uthmaniText,
                                        textAlign: TextAlign.justify,
                                        style: TextStyle(
                                          fontFamily: SakeenahV4Type.quran,
                                          color: selected ? palette.copper : palette.ink,
                                          fontSize: _fontSize,
                                          height: 2.05,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  GestureDetector(
                                    onTap: () => _toggleBookmark(ayah),
                                    child: Icon(
                                      bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                      size: 14,
                                      color: bookmarked ? palette.copper : palette.inkFaint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Divider(height: 14, color: palette.line),
            Text(
              pageNumber.toString(),
              style: SakeenahV4Type.meta(palette).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTanzilSource() async {
    try {
      final opened = await AndroidNativeBridge.openTanzilSource();
      if (!mounted || opened) return;
      _showMessage(
        _isArabic
            ? 'تعذّر فتح صفحة مصدر النص.'
            : 'Could not open the Quran text source page.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        _isArabic
            ? 'تعذّر فتح صفحة مصدر النص.'
            : 'Could not open the Quran text source page.',
      );
    }
  }

  Widget _readerHeader(OfflineSurah surah) {
    final palette = _palette;
    final currentAyah = surah.ayahs.firstWhere(
      (ayah) => ayah.ayahNumber == _selectedAyahNumber,
      orElse: () => surah.ayahs.first,
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: _isArabic ? 'العودة' : 'Back',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  _isArabic ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                  color: palette.ink,
                ),
              ),
              Expanded(
                child: Text(
                  _isArabic ? 'المصحف' : 'The Mushaf',
                  textAlign: TextAlign.center,
                  style: SakeenahV4Type.section(palette).copyWith(fontSize: 17),
                ),
              ),
              IconButton(
                tooltip: _isArabic ? 'بحث في المصحف' : 'Search the Mushaf',
                onPressed: _openQuranSearch,
                icon: Icon(Icons.search_rounded, color: palette.inkMuted),
              ),
              PopupMenuButton<int>(
                tooltip: _isArabic ? 'الانتقال إلى جزء' : 'Go to juz',
                onSelected: _selectJuz,
                color: palette.surfaceRaised,
                itemBuilder: (context) => List.generate(
                  30,
                  (index) => PopupMenuItem<int>(
                    value: index + 1,
                    child: Text(
                      'الجزء ${index + 1}',
                      style: SakeenahV4Type.body(palette),
                    ),
                  ),
                ),
                icon: Icon(Icons.bookmarks_outlined, color: palette.inkMuted),
              ),
              IconButton(
                tooltip: _isArabic ? 'إيقاف التلاوة' : 'Stop recitation',
                onPressed: _playing ? AndroidNativeBridge.stopQuranAudio : null,
                icon: Icon(Icons.stop_circle_outlined, color: _playing ? palette.copper : palette.inkFaint),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(surah.nameAr, style: SakeenahV4Type.display(palette).copyWith(fontSize: 28)),
                    const SizedBox(height: 2),
                    Text(
                      '${surah.nameEn}  ·  ${surah.ayahCount} ${_isArabic ? 'آية' : 'ayahs'}',
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ],
                ),
              ),
              _surahPicker(),
            ],
          ),
          const SizedBox(height: 9),
          if (surah.number != 1 && surah.number != 9) ...[
            Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Text(
                  'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: SakeenahV4Type.quranText(palette).copyWith(
                    fontSize: 24,
                    height: 1.8,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
          Text(
            _isArabic
                ? 'الصفحة ${_pageForAyah(currentAyah)}  ·  الجزء ${_juzForAyah(currentAyah)}'
                : 'Page ${_pageForAyah(currentAyah)}  ·  Juz ${_juzForAyah(currentAyah)}',
            textAlign: TextAlign.center,
            style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral),
          ),
          const SizedBox(height: 9),
          Divider(height: 1, color: palette.line),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _isArabic
                      ? 'النص العثماني من مشروع تنزيل (Tanzil)'
                      : 'Uthmani Quran text from the Tanzil Project',
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: palette.inkMuted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openTanzilSource,
                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                label: const Text('Tanzil.net'),
                style: TextButton.styleFrom(
                  foregroundColor: palette.copper,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Icon(Icons.text_fields_rounded, size: 17, color: palette.inkMuted),
              Expanded(
                child: Slider(
                  value: _fontSize,
                  min: 20,
                  max: 34,
                  divisions: 7,
                  activeColor: palette.copper,
                  inactiveColor: palette.line,
                  onChanged: (value) => setState(() => _fontSize = value),
                ),
              ),
              Text(
                _fontSize.round().toString(),
                style: SakeenahV4Type.meta(palette),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openQuranSearch() async {
    final controller = TextEditingController();
    var query = '';
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) {
          final value = query.trim().toLowerCase();
          final results = _surahs.where((surah) {
            if (value.isEmpty) return true;
            return surah.nameAr.contains(value) ||
                surah.nameEn.toLowerCase().contains(value) ||
                surah.number.toString() == value;
          }).take(12).toList(growable: false);
          return AlertDialog(
            backgroundColor: _palette.surfaceRaised,
            title: Text(_isArabic ? 'ابحث عن سورة' : 'Search a surah'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    autofocus: true,
                    onChanged: (value) => refresh(() => query = value),
                    decoration: InputDecoration(
                      hintText: _isArabic ? 'اسم السورة أو رقمها' : 'Surah name or number',
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 260,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final surah = results[index];
                        return ListTile(
                          dense: true,
                          title: Text(surah.nameAr),
                          subtitle: Text(surah.nameEn),
                          trailing: Text(surah.number.toString()),
                          onTap: () => Navigator.of(dialogContext).pop(surah.number),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
    if (selected != null) await _selectSurah(selected);
  }

  Widget _surahPicker() {
    final palette = _palette;
    return PopupMenuButton<int>(
      tooltip: _isArabic ? 'اختيار سورة' : 'Choose surah',
      color: palette.surfaceRaised,
      onSelected: _selectSurah,
      itemBuilder: (context) => _surahs.map((surah) {
        return PopupMenuItem<int>(
          value: surah.number,
          child: Text(
            '${surah.number.toString().padLeft(3, '0')}  ${surah.nameAr}',
            style: TextStyle(
              color: surah.number == _selectedSurahNumber ? palette.copper : palette.ink,
              fontFamily: SakeenahV4Type.arabic,
            ),
          ),
        );
      }).toList(growable: false),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(11, 8, 11, 8),
        decoration: BoxDecoration(
          border: Border.all(color: palette.line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isArabic ? 'السور' : 'Surahs',
              style: SakeenahV4Type.meta(palette),
            ),
            const SizedBox(width: 6),
            Icon(Icons.unfold_more_rounded, size: 16, color: palette.inkMuted),
          ],
        ),
      ),
    );
  }

  Widget _ayahMarker(int number, bool selected) {
    final palette = _palette;
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: selected ? palette.copper : palette.line),
        color: selected ? palette.copperSoft : Colors.transparent,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected ? palette.copper : palette.inkMuted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _readerFooter(OfflineSurah surah) {
    final palette = _palette;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      child: Container(
        key: ValueKey(_materialStyle),
      margin: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
      padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: _materialStyle == SakeenahMaterialStyle.flat ? palette.surface : null,
        gradient: _materialStyle == SakeenahMaterialStyle.glass
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  palette.surfaceRaised.withValues(alpha: 0.94),
                  palette.surfaceRaised.withValues(alpha: 0.76),
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.line, width: 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: _materialStyle == SakeenahMaterialStyle.glass ? 30 : 0,
          sigmaY: _materialStyle == SakeenahMaterialStyle.glass ? 30 : 0,
        ),
        child: SafeArea(
        top: false,
        child: Row(
          children: [
            Icon(Icons.bookmark_outline_rounded, size: 18, color: palette.mineral),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _isArabic
                    ? 'موضعك المحفوظ: ${surah.nameAr} · $_selectedAyahNumber'
                    : 'Saved position: ${surah.nameEn} · $_selectedAyahNumber',
                style: SakeenahV4Type.meta(palette),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: palette.copper,
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                onTap: _busy ? null : _togglePlayback,
                borderRadius: BorderRadius.circular(30),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _busy
                            ? Icons.hourglass_top_rounded
                            : _playing
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                        color: palette.canvas,
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _playing
                            ? (_isArabic ? 'إيقاف' : 'Stop')
                            : (_isArabic ? 'استمع' : 'Listen'),
                        style: TextStyle(
                          color: palette.canvas,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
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

  Widget _loadingView() {
    final palette = _palette;
    return Center(
      child: SizedBox(
        width: 42,
        child: LinearProgressIndicator(
          minHeight: 2,
          backgroundColor: palette.line,
          color: palette.copper,
        ),
      ),
    );
  }

  Widget _errorView() {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 36, color: palette.copper),
            const SizedBox(height: 14),
            Text(
              _isArabic ? 'تعذّر فتح المصحف' : 'The Mushaf could not be opened',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: SakeenahV4Type.meta(palette),
            ),
            const SizedBox(height: 15),
            TextButton(
              onPressed: _load,
              child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
