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
import '../widgets/sanctuary_dock_clearance.dart';

part 'quran_reader_view.dart';
part 'quran_reader_actions.dart';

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

  void _updateReaderState(VoidCallback update) {
    if (!mounted) return;
    setState(update);
  }

  @override
  Widget build(BuildContext context) => _buildReaderScreen(context);


}
