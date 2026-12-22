import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/quran_asset_repository.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_tafsir_repository.dart';
import '../widgets/sanctuary_dock_clearance.dart';

part 'quran_reader_view.dart';
part 'quran_reader_actions.dart';
part 'quran_mushaf_view.dart';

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
  // Mushaf (page) mode state.
  List<OfflineAyah> _flatAyahs = const [];
  List<int> _pageStartIndex = const []; // index into _flatAyahs per page
  PageController? _pageController;
  int _currentPage = 0; // zero-based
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
      _syncPageToSurah();
    }
    if (widget.isAudioPlaying &&
        (oldWidget.playingAyah != widget.playingAyah || oldWidget.playingSurah != widget.playingSurah)) {
      _followPlayback();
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
          final target = _pageOfSurah(widget.selectedSurahNumber, surahs, pageStarts, flat);
          _currentPage = target;
          _pageController?.dispose();
          _pageController = PageController(initialPage: target);
        }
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
  Widget build(BuildContext context) => _buildReaderScreen(context);


}
