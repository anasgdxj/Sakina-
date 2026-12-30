import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/quran_asset_repository.dart';
import '../../data/quran_audio_preferences_store.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_tafsir_repository.dart';
import '../widgets/sanctuary_dock_clearance.dart';
import '../widgets/ayah_word_reveal_dialog.dart';

part 'quran_reader_view.dart';
part 'quran_reader_actions.dart';
part 'quran_mushaf_view.dart';

class QuranReaderScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int selectedSurahNumber;
  final int selectedAyahNumber;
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
    this.selectedAyahNumber = 1,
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
  late int _activeSurahNumber;
  double _fontSize = 26;
  bool _quietMode = false;
  bool _warmBackground = true;
  double _readingComfort = 0.86;
  bool _showTranslation = false;
  int _repeatTarget = 1;
  String? _localAudioErrorMessage;
  String _recitationTimerMode = 'OFF';
  int? _recitationTimerMinutes;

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

  Future<void> _loadRecitationTimer() async {
    try {
      final status = await AndroidNativeBridge.getQuranRecitationTimer();
      if (!mounted) return;
      setState(() {
        _recitationTimerMode = status['mode']?.toString() ?? 'OFF';
        _recitationTimerMinutes =
            (status['durationMinutes'] as num?)?.toInt();
      });
    } catch (_) {
      // Timer status is optional; it must not block reading or playback.
    }
  }

  String get _recitationTimerLabel {
    if (_recitationTimerMode == 'DURATION' && _recitationTimerMinutes != null) {
      return widget.isArabic
          ? 'إيقاف التلاوة بعد $_recitationTimerMinutes دقيقة'
          : 'Stop recitation in $_recitationTimerMinutes min';
    }
    if (_recitationTimerMode == 'SURAH_END') {
      return widget.isArabic ? 'الإيقاف عند نهاية السورة' : 'Stop at surah end';
    }
    return widget.isArabic ? 'مؤقت إيقاف التلاوة' : 'Recitation sleep timer';
  }

  Future<void> _applyRecitationTimer(String mode, {int? minutes}) async {
    if (!widget.isAudioPlaying) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.isArabic
                ? 'ابدأ التلاوة أولاً لتفعيل المؤقت.'
                : 'Start recitation before enabling the timer.'),
          ),
        );
      }
      return;
    }
    await _runAudioAction(() async {
      final result = await AndroidNativeBridge.setQuranRecitationTimer(
        mode: mode,
        durationMinutes: minutes,
      );
      if (!mounted) return;
      setState(() {
        _recitationTimerMode = result['mode']?.toString() ?? mode;
        _recitationTimerMinutes = minutes;
      });
    });
  }

  Future<void> _cancelRecitationTimer() async {
    await _runAudioAction(() async {
      await AndroidNativeBridge.cancelQuranRecitationTimer();
      if (!mounted) return;
      setState(() {
        _recitationTimerMode = 'OFF';
        _recitationTimerMinutes = null;
      });
    });
  }

  Future<void> _openRecitationTimerSheet(
    BuildContext context,
    SakeenahSanctuaryPalette palette,
  ) async {
    final selection = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.isArabic ? 'مؤقت إيقاف التلاوة' : 'Recitation sleep timer',
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isArabic
                    ? 'يعمل المؤقت داخل خدمة أندرويد حتى عند مغادرة القارئ.'
                    : 'The timer runs in Android playback service after leaving the reader.',
                style: TextStyle(color: palette.inkMuted, fontSize: 12, height: 1.45),
              ),
              const SizedBox(height: 12),
              for (final minutes in const [15, 30, 45, 60, 90])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(widget.isArabic ? '$minutes دقيقة' : '$minutes minutes'),
                  trailing: _recitationTimerMode == 'DURATION' &&
                          _recitationTimerMinutes == minutes
                      ? Icon(Icons.check_circle, color: palette.terracotta)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop('duration:$minutes'),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(widget.isArabic
                    ? 'عند نهاية السورة (بعد آخر تكرار)'
                    : 'At the end of this surah (after final repeat)'),
                trailing: _recitationTimerMode == 'SURAH_END'
                    ? Icon(Icons.check_circle, color: palette.terracotta)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop('surah_end'),
              ),
              if (_recitationTimerMode != 'OFF')
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timer_off_outlined),
                  title: Text(widget.isArabic ? 'إلغاء المؤقت' : 'Cancel timer'),
                  onTap: () => Navigator.of(sheetContext).pop('cancel'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selection == null) return;
    if (selection == 'cancel') {
      await _cancelRecitationTimer();
    } else if (selection == 'surah_end') {
      await _applyRecitationTimer('SURAH_END');
    } else if (selection.startsWith('duration:')) {
      final minutes = int.tryParse(selection.substring('duration:'.length));
      if (minutes != null) await _applyRecitationTimer('DURATION', minutes: minutes);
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
  // Mushaf (page) mode state.
  List<OfflineAyah> _flatAyahs = const [];
  List<int> _pageStartIndex = const []; // index into _flatAyahs per page
  PageController? _pageController;
  int _currentPage = 0; // zero-based
  Future<void> _mushafReadQueue = Future<void>.value();
  bool _showAudioPanel = false;
  final Map<int, TapGestureRecognizer> _tapRecognizers = <int, TapGestureRecognizer>{};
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
    _activeSurahNumber = widget.selectedSurahNumber.clamp(1, 114).toInt();
    _loadQuran();
    _loadPreferredReciter();
    _loadRecitationTimer();
    _downloadProgressSubscription =
        AndroidNativeBridge.observeQuranAudioDownloadProgress().listen(_handleDownloadEvent);
  }

  @override
  void didUpdateWidget(covariant QuranReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSurahNumber != widget.selectedSurahNumber) {
      _activeSurahNumber = widget.selectedSurahNumber.clamp(1, 114);
      _refreshAudioDownloadStatus();
      _syncPageToSurah();
    }
    if (oldWidget.isAudioPlaying != widget.isAudioPlaying) {
      _loadRecitationTimer();
    }
    if (widget.isAudioPlaying &&
        (oldWidget.playingAyah != widget.playingAyah ||
            oldWidget.playingSurah != widget.playingSurah)) {
      _followPlayback();
    }
  }

  void _selectSurah(int number) {
    if (number < 1 || number > 114) return;
    _updateReaderState(() => _activeSurahNumber = number);
    widget.onSelectSurah(number);
  }

  Future<void> _loadPreferredReciter() async {
    try {
      final saved = await QuranAudioPreferencesStore.loadPreferredReciter(
        supportedReciterIds: _reciterNamesArabic.keys.toSet(),
      );
      if (mounted && _reciterNamesArabic.containsKey(saved)) {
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
      await QuranAudioPreferencesStore.savePreferredReciter(
        reciterId: reciterId,
        supportedReciterIds: _reciterNamesArabic.keys.toSet(),
      );
    } catch (_) {
      // Playback remains usable even if the preference store is temporarily unavailable.
    }
    _refreshAudioDownloadStatus();
  }

  String _reciterName(String reciterId) {
    return widget.isArabic
        ? (_reciterNamesArabic[reciterId] ?? _reciterNamesArabic['ar.alafasy']!)
        : (_reciterNamesEnglish[reciterId] ?? _reciterNamesEnglish['ar.alafasy']!);
  }

  @override
  void dispose() {
    if (_pageStartIndex.isNotEmpty && _currentPage >= 0 && _currentPage < _pageStartIndex.length) {
      unawaited(_recordMushafPageRead(_currentPage + 1));
    }
    _searchController.dispose();
    _pageController?.dispose();
    for (final recognizer in _tapRecognizers.values) {
      recognizer.dispose();
    }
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
      final readerPreferences = <String, Object?>{
        'fontSize': 26.0,
        'quietMode': false,
        'warmBackground': true,
        'readingComfort': 0.86,
      };
      try {
        readerPreferences.addAll(await QuranReaderStore.loadReaderPreferences());
      } catch (_) {
        // Keep Quran access available when the local preferences plugin is unavailable.
      }
      final flat = <OfflineAyah>[for (final surah in surahs) ...surah.ayahs];
      var pageStarts = <int>[];
      try {
        final starts = await QuranAssetRepository.loadPageStarts();
        pageStarts = [
          for (final start in starts) surahs[start.surah - 1].ayahs[start.ayah - 1].globalNumber - 1,
        ];
      } catch (_) {
        pageStarts = <int>[];
      }
      var bookmarks = <String>{};
      try {
        bookmarks = await QuranReaderStore.loadBookmarks();
      } catch (_) {
        // Quran reading remains available if local preferences are unavailable.
      }
      OfflineAyah? initialReadingPosition;
      int? initialMushafPageToRecord;
      var hifzRows = <Map<String, dynamic>>[];
      try {
        hifzRows = await AndroidNativeBridge.getHifzProgress();
      } catch (_) {
        // Offline Quran reading remains available without Hifz storage.
      }
      if (!mounted) return;
      setState(() {
        _surahs = surahs;
        _flatAyahs = flat;
        _pageStartIndex = pageStarts;
        if (pageStarts.isNotEmpty) {
          final safeSurah = _activeSurahNumber.clamp(1, surahs.length).toInt();
          final selected = surahs[safeSurah - 1];
          final safeAyah = widget.selectedAyahNumber.clamp(1, selected.ayahs.length).toInt();
          final targetAyah = selected.ayahs[safeAyah - 1];
          initialReadingPosition = targetAyah;
          final target = _pageOfGlobalIndex(
            targetAyah.globalNumber - 1,
            pageStarts,
          );
          _currentPage = target;
          initialMushafPageToRecord = target + 1;
          _pageController?.dispose();
          _pageController = PageController(initialPage: target);
        }
        _fontSize = (readerPreferences['fontSize'] as num? ?? 26).toDouble().clamp(20.0, 36.0).toDouble();
        _quietMode = readerPreferences['quietMode'] == true;
        _warmBackground = readerPreferences['warmBackground'] != false;
        _readingComfort = (readerPreferences['readingComfort'] as num? ?? 0.86).toDouble().clamp(0.55, 1.0).toDouble();
        _bookmarkedAyahKeys = bookmarks;
        _hifzProgress = {
          for (final row in hifzRows)
            if (row['ayahId'] != null) row['ayahId'].toString(): row,
        };
        _isLoadingQuran = false;
      });
      final savedInitialPosition = initialReadingPosition;
      if (savedInitialPosition != null) {
        unawaited(_saveLastRead(savedInitialPosition));
      }
      final firstVisiblePage = initialMushafPageToRecord;
      if (firstVisiblePage != null) {
        unawaited(_recordMushafPageRead(firstVisiblePage));
      }
      _refreshAudioDownloadStatus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _quranLoadFailed = true;
        _isLoadingQuran = false;
      });
    }
  }

  Future<void> _persistReaderPreferences() async {
    try {
      await QuranReaderStore.saveReaderPreferences(
        fontSize: _fontSize,
        quietMode: _quietMode,
        warmBackground: _warmBackground,
        readingComfort: _readingComfort,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'تعذّر حفظ تفضيلات القراءة على هذا الجهاز.'
                : 'Could not save reading preferences on this device.',
          ),
        ),
      );
    }
  }

  Future<void> _recordMushafPageRead(int pageNumber) {
    _mushafReadQueue = _mushafReadQueue.then((_) async {
      try {
        await QuranReaderStore.recordMushafPageRead(pageNumber: pageNumber);
      } catch (_) {
        // Do not interrupt reading; the progress state is retried on another page.
      }
    });
    return _mushafReadQueue;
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

  int _pageOfGlobalIndex(int globalIndex, [List<int>? starts]) {
    final list = starts ?? _pageStartIndex;
    var low = 0;
    var high = list.length - 1;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      if (list[mid] <= globalIndex) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return low;
  }

  int _pageOfSurah(int surahNumber, List<OfflineSurah> surahs, List<int> starts, List<OfflineAyah> flat) {
    final surah = surahs.firstWhere((s) => s.number == surahNumber, orElse: () => surahs.first);
    return _pageOfGlobalIndex(surah.ayahs.first.globalNumber - 1, starts);
  }

  /// Keeps the pager in step with the surah chosen elsewhere in the app.
  void _syncPageToSurah() {
    final controller = _pageController;
    if (controller == null || _pageStartIndex.isEmpty || !controller.hasClients) return;
    final range = _ayahRangeOfPage(_currentPage);
    final onPage = _flatAyahs.sublist(range.$1, range.$2).any((a) => a.surahNumber == widget.selectedSurahNumber);
    if (onPage) return;
    final target = _pageOfSurah(widget.selectedSurahNumber, _surahs, _pageStartIndex, _flatAyahs);
    controller.jumpToPage(target);
  }

  void _followPlayback() {
    final controller = _pageController;
    if (controller == null || _pageStartIndex.isEmpty || !controller.hasClients || _surahs.isEmpty) return;
    if (widget.playingSurah < 1 || widget.playingSurah > _surahs.length) return;
    final surah = _surahs[widget.playingSurah - 1];
    if (widget.playingAyah < 1 || widget.playingAyah > surah.ayahs.length) return;
    final page = _pageOfGlobalIndex(surah.ayahs[widget.playingAyah - 1].globalNumber - 1);
    if (page != _currentPage) {
      controller.animateToPage(page, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  /// Half-open range of indexes in [_flatAyahs] that sit on a zero-based page.
  (int, int) _ayahRangeOfPage(int page) {
    final start = _pageStartIndex[page];
    final end = page + 1 < _pageStartIndex.length ? _pageStartIndex[page + 1] : _flatAyahs.length;
    return (start, end);
  }

  void _updateReaderState(VoidCallback update) {
    if (!mounted) return;
    setState(update);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.palette.canvas,
      body: SafeArea(
        child: Material(
          color: widget.palette.canvas,
          child: _buildReaderScreen(context),
        ),
      ),
    );
  }

}
