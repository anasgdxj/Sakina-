import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/quran_asset_repository.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_tafsir_repository.dart';
import 'mushaf_page_viewer_screen.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class QuranReaderScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int selectedSurahNumber;
  final bool isAudioPlaying;
  final int playingSurah;
  final int playingAyah;
  final String? audioErrorMessage;
  final VoidCallback onDismissAudioError;
  final ValueChanged<int> onSelectSurah;

  const QuranReaderScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.selectedSurahNumber,
    required this.isAudioPlaying,
    required this.playingSurah,
    required this.playingAyah,
    required this.audioErrorMessage,
    required this.onDismissAudioError,
    required this.onSelectSurah,
  });

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  double _fontSize = 26;
  bool _showTranslation = false;
  int _repeatTarget = 1;
  String? _localAudioErrorMessage;

  String? get _visibleAudioErrorMessage {
    final nativeMessage = widget.audioErrorMessage?.trim();
    if (nativeMessage != null && nativeMessage.isNotEmpty) return nativeMessage;
    return _localAudioErrorMessage;
  }

  Future<void> _runAudioAction(Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      setState(() => _localAudioErrorMessage = null);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final message = error.message?.trim();
      setState(() {
        _localAudioErrorMessage = message != null && message.isNotEmpty
            ? message
            : (widget.isArabic
                ? 'تعذّر بدء تشغيل التلاوة (${error.code}).'
                : 'Could not start Quran playback (${error.code}).');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _localAudioErrorMessage = error.toString());
    }
  }
  static const Map<String, String> _reciterNamesArabic = {
    'ar.alafasy': 'مشاري راشد العفاسي',
    'ar.abdulbasitmurattal': 'عبد الباسط عبد الصمد',
    'ar.husary': 'محمود خليل الحصري',
    'ar.minshawi': 'محمد صديق المنشاوي',
  };
  static const Map<String, String> _reciterNamesEnglish = {
    'ar.alafasy': 'Mishary Alafasy',
    'ar.abdulbasitmurattal': 'Abdul Basit',
    'ar.husary': 'Al-Husary',
    'ar.minshawi': 'Al-Minshawi',
  };
  String _selectedReciterId = 'ar.alafasy';
  String _audioDownloadStatus = 'idle';
  int _downloadedAyahs = 0;
  int _totalDownloadAyahs = 0;
  StreamSubscription<Map<String, dynamic>>? _downloadProgressSubscription;
  List<OfflineSurah> _surahs = const [];
  bool _isLoadingQuran = true;
  bool _quranLoadFailed = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showBookmarksOnly = false;
  bool _showHifzDueOnly = false;
  Set<String> _bookmarkedAyahKeys = <String>{};
  Map<String, Map<String, dynamic>> _hifzProgress = <String, Map<String, dynamic>>{};

  @override
  void initState() {
    super.initState();
    _loadQuran();
    _loadPreferredReciter();
    _downloadProgressSubscription =
        AndroidNativeBridge.observeQuranAudioDownloadProgress().listen(_handleDownloadEvent);
  }

  @override
  void didUpdateWidget(covariant QuranReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSurahNumber != widget.selectedSurahNumber) {
      _refreshAudioDownloadStatus();
    }
  }

  Future<void> _loadPreferredReciter() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('quran_reciter_id');
      if (saved != null && _reciterNamesArabic.containsKey(saved) && mounted) {
        setState(() => _selectedReciterId = saved);
      }
    } catch (_) {
      // Keep the default reciter when local preferences are unavailable.
    }
  }

  Future<void> _selectReciter(String? reciterId) async {
    if (reciterId == null || !_reciterNamesArabic.containsKey(reciterId)) return;
    setState(() {
      _selectedReciterId = reciterId;
      _audioDownloadStatus = 'idle';
      _downloadedAyahs = 0;
      _totalDownloadAyahs = 0;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('quran_reciter_id', reciterId);
    } catch (_) {}
    _refreshAudioDownloadStatus();
  }

  String _reciterName(String reciterId) {
    return widget.isArabic
        ? (_reciterNamesArabic[reciterId] ?? _reciterNamesArabic['ar.alafasy']!)
        : (_reciterNamesEnglish[reciterId] ?? _reciterNamesEnglish['ar.alafasy']!);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _downloadProgressSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadQuran() async {
    setState(() {
      _isLoadingQuran = true;
      _quranLoadFailed = false;
    });
    try {
      final surahs = await QuranAssetRepository.load();
      var bookmarks = <String>{};
      try {
        bookmarks = await QuranReaderStore.loadBookmarks();
      } catch (_) {
        // Quran reading remains available if local preferences are unavailable.
      }
      var hifzRows = <Map<String, dynamic>>[];
      try {
        hifzRows = await AndroidNativeBridge.getHifzProgress();
      } catch (_) {
        // Offline Quran reading remains available without Hifz storage.
      }
      if (!mounted) return;
      setState(() {
        _surahs = surahs;
        _bookmarkedAyahKeys = bookmarks;
        _hifzProgress = {
          for (final row in hifzRows)
            if (row['ayahId'] != null) row['ayahId'].toString(): row,
        };
        _isLoadingQuran = false;
      });
      _refreshAudioDownloadStatus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _quranLoadFailed = true;
        _isLoadingQuran = false;
      });
    }
  }

  void _handleDownloadEvent(Map<String, dynamic> event) {
    final surahNumber = (event['surahNumber'] as num?)?.toInt();
    final reciterId = event['reciterId'] as String?;
    if (surahNumber != widget.selectedSurahNumber ||
        reciterId != _selectedReciterId) {
      return;
    }
    final status = event['status'] as String? ?? 'idle';
    setState(() {
      _audioDownloadStatus = status;
      _downloadedAyahs = (event['downloadedAyahs'] as num?)?.toInt() ?? _downloadedAyahs;
      _totalDownloadAyahs = (event['totalAyahs'] as num?)?.toInt() ?? _totalDownloadAyahs;
    });
    if (status == 'error') {
      final message = event['errorMessage'] as String? ??
          (widget.isArabic ? 'تعذّر تنزيل التلاوة.' : 'Audio download failed.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _refreshAudioDownloadStatus() async {
    if (_surahs.isEmpty || !mounted) return;
    try {
      final status = await AndroidNativeBridge.getQuranAudioDownloadStatus(
        surahNumber: widget.selectedSurahNumber,
        reciterId: _selectedReciterId,
      );
      if (!mounted) return;
      setState(() {
        _audioDownloadStatus = status['isComplete'] == true ? 'complete' : 'idle';
        _downloadedAyahs = (status['downloadedAyahs'] as num?)?.toInt() ?? 0;
        _totalDownloadAyahs = (status['totalAyahs'] as num?)?.toInt() ?? 0;
      });
    } catch (_) {
      // Online playback remains available if local audio status cannot be read.
    }
  }

  Future<void> _startCurrentSurahDownload(OfflineSurah surah) async {
    setState(() {
      _audioDownloadStatus = 'downloading';
      _totalDownloadAyahs = surah.ayahCount;
    });
    try {
      final started = await AndroidNativeBridge.downloadQuranSurah(
        surahNumber: surah.number,
        reciterId: _selectedReciterId,
      );
      if (!started && mounted) {
        setState(() => _audioDownloadStatus = 'idle');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _audioDownloadStatus = 'error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _cancelCurrentSurahDownload() async {
    await AndroidNativeBridge.cancelQuranSurahDownload();
    if (mounted) setState(() => _audioDownloadStatus = 'cancelled');
    _refreshAudioDownloadStatus();
  }

  Future<void> _deleteCurrentSurahDownload(OfflineSurah surah) async {
    try {
      await AndroidNativeBridge.deleteQuranSurahAudio(
        surahNumber: surah.number,
        reciterId: _selectedReciterId,
      );
      if (!mounted) return;
      setState(() {
        _audioDownloadStatus = 'idle';
        _downloadedAyahs = 0;
        _totalDownloadAyahs = surah.ayahCount;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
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
    final normalizedQuery = _normalizeArabicForSearch(_searchQuery);
    final isFilteringAyahs = _showBookmarksOnly || _showHifzDueOnly || normalizedQuery.length >= 2;
    final visibleAyahs = _collectVisibleAyahs(surah);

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
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => MushafPageViewerScreen(
                palette: palette,
                isArabic: widget.isArabic,
                initialPage: surah.pageStart > 0 ? surah.pageStart : 1,
              ),
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.ink,
            side: BorderSide(color: palette.hairline),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          ),
          icon: Icon(Icons.auto_stories_rounded, color: palette.terracotta, size: 19),
          label: Text(
            widget.isArabic ? 'فتح صفحات المصحف بالصور' : 'Open Mushaf page images',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 14),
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
                    setState(() => _localAudioErrorMessage = null);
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
                  onChanged: (value) => setState(() => _searchQuery = value),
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
                    setState(() => _searchQuery = '');
                  },
                  icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 19),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              selected: _showBookmarksOnly,
              selectedColor: palette.celestial,
              backgroundColor: palette.surface,
              side: BorderSide(color: _showBookmarksOnly ? palette.celestial : palette.hairline),
              avatar: Icon(
                _showBookmarksOnly ? Icons.bookmarks_rounded : Icons.bookmark_border_rounded,
                size: 17,
                color: _showBookmarksOnly ? (palette.isDark ? palette.canvas : palette.terracotta) : palette.terracotta,
              ),
              label: Text(
                widget.isArabic
                    ? 'الآيات المحفوظة (${_bookmarkedAyahKeys.length})'
                    : 'Bookmarks (${_bookmarkedAyahKeys.length})',
              ),
              onSelected: (selected) => setState(() => _showBookmarksOnly = selected),
            ),
            FilterChip(
              selected: _showHifzDueOnly,
              selectedColor: palette.celestial,
              backgroundColor: palette.surface,
              side: BorderSide(color: _showHifzDueOnly ? palette.celestial : palette.hairline),
              avatar: Icon(
                Icons.school_outlined,
                size: 17,
                color: _showHifzDueOnly ? (palette.isDark ? palette.canvas : palette.terracotta) : palette.terracotta,
              ),
              label: Text(
                widget.isArabic
                    ? 'مراجعة الحفظ الآن (${_hifzDueCount})'
                    : 'Hifz due (${_hifzDueCount})',
              ),
              onSelected: (selected) => setState(() => _showHifzDueOnly = selected),
            ),
          ],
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
                    color: selected ? (palette.isDark ? palette.canvas : palette.ink) : palette.ink,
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
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(13, 5, 10, 5),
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
                  style: TextStyle(color: palette.ink, fontSize: 12.5, fontWeight: FontWeight.w800),
                  items: _reciterNamesArabic.keys.map((id) {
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
        const SizedBox(height: 10),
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
              backgroundColor: palette.celestial,
              foregroundColor: palette.isDark ? palette.canvas : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(13, 8, 10, 8),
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
      setState(() {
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
      setState(() => _bookmarkedAyahKeys = updated);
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
                              color: selected ? (palette.isDark ? palette.canvas : palette.ink) : palette.ink,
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
                      foregroundColor: palette.isDark ? palette.canvas : Colors.white,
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
