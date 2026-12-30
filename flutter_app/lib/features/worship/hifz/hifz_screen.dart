import 'package:flutter/material.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../data/offline_corpus.dart';
import '../../../data/quran_asset_repository.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class HifzScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const HifzScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  List<OfflineSurah> _surahs = const [];
  List<Map<String, dynamic>> _progress = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  DateTime _nextReview(Map<String, dynamic> item) {
    final raw = item['nextReviewAtMs'];
    final millis = raw is num ? raw.toInt() : 0;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  bool _isDue(Map<String, dynamic> item) => !_nextReview(item).isAfter(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        QuranAssetRepository.load(),
        AndroidNativeBridge.getHifzProgress(),
      ]);
      if (!mounted) return;
      final surahs = results[0] as List<OfflineSurah>;
      final progress = (results[1] as List<Map<String, dynamic>>).toList()
        ..sort((a, b) => _nextReview(a).compareTo(_nextReview(b)));
      setState(() {
        _surahs = surahs;
        _progress = progress;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  OfflineAyah? _findAyah(int surahNumber, int ayahNumber) {
    for (final surah in _surahs) {
      if (surah.number != surahNumber) continue;
      for (final ayah in surah.ayahs) {
        if (ayah.ayahNumber == ayahNumber) return ayah;
      }
    }
    return null;
  }

  Future<void> _addAyah() async {
    if (_surahs.isEmpty || _saving) return;
    var selectedSurah = _surahs.first;
    var selectedAyah = 1;
    final chosen = await showDialog<(int, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          backgroundColor: _palette.surfaceRaised,
          title: Text(_isArabic ? 'إضافة آية للحفظ' : 'Add an ayah to memorize'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedSurah.number,
                isExpanded: true,
                decoration: InputDecoration(labelText: _isArabic ? 'السورة' : 'Surah'),
                items: _surahs.map((surah) => DropdownMenuItem<int>(
                      value: surah.number,
                      child: Text('${surah.number}. ${surah.nameAr}'),
                    )).toList(growable: false),
                onChanged: (number) {
                  if (number == null) return;
                  updateDialog(() {
                    selectedSurah = _surahs.firstWhere((surah) => surah.number == number);
                    selectedAyah = 1;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: selectedAyah,
                isExpanded: true,
                decoration: InputDecoration(labelText: _isArabic ? 'رقم الآية' : 'Ayah number'),
                items: List.generate(
                  selectedSurah.ayahCount,
                  (index) => DropdownMenuItem<int>(
                    value: index + 1,
                    child: Text('${index + 1}'),
                  ),
                ),
                onChanged: (number) {
                  if (number != null) updateDialog(() => selectedAyah = number);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, (selectedSurah.number, selectedAyah)),
              child: Text(_isArabic ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    await _setMastery(chosen.$1, chosen.$2, 'NEW');
  }

  Future<void> _setMastery(int surah, int ayah, String level) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final rows = await AndroidNativeBridge.updateAyahHifzMastery(
        surahNumber: surah,
        ayahNumber: ayah,
        level: level,
      );
      if (!mounted) return;
      setState(() {
        _progress = rows..sort((a, b) => _nextReview(a).compareTo(_nextReview(b)));
      });
      _message(
        level == 'MASTERED'
            ? (_isArabic ? 'أُتقنت الآية، وحددنا موعد مراجعتها القادمة.' : 'Marked mastered; next review scheduled.')
            : (_isArabic ? 'تم تحديث خطة مراجعة الآية.' : 'Ayah review plan updated.'),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      return _isArabic ? 'اليوم' : 'Today';
    }
    if (date.isBefore(DateTime(now.year, now.month, now.day))) {
      return _isArabic ? 'مستحقة للمراجعة' : 'Review due';
    }
    return _isArabic
        ? '${date.day}/${date.month}/${date.year}'
        : '${date.month}/${date.day}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _palette.canvas,
      body: SafeArea(child: _buildScreenContent()),
    );
  }

  Widget _buildScreenContent() {

    final palette = _palette;
    if (_loading) {
      return _stateMessage(
        _isArabic ? 'نراجع قائمة الحفظ' : 'Loading memorization',
        _isArabic ? 'نرتّب الآيات حسب موعد المراجعة.' : 'Sorting ayahs by their next review date.',
        loading: true,
      );
    }
    if (_error != null && _progress.isEmpty) return _errorView();

    final due = _progress.where(_isDue).length;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 23, 22, 35),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: Text(_isArabic ? 'الحفظ والمراجعة' : 'Memorization',
                        style: SakeenahV4Type.display(palette)),
                  ),
                  IconButton(
                    tooltip: _isArabic ? 'إضافة آية' : 'Add ayah',
                    onPressed: _saving ? null : _addAyah,
                    icon: Icon(Icons.add_circle_outline_rounded, color: palette.copper, size: 23),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _isArabic
                    ? 'آياتك في مسار مراجعة يعود إليها في وقتها.'
                    : 'Your selected ayahs, revisited when their review is due.',
                style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _summary(_isArabic ? 'في الحفظ' : 'Tracked', _progress.length.toString())),
                  const SizedBox(width: 11),
                  Expanded(child: _summary(_isArabic ? 'تحتاج مراجعة' : 'Due now', due.toString())),
                ],
              ),
              const SizedBox(height: 25),
              Text(
                _isArabic ? 'مواعيد المراجعة' : 'Review queue',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 10),
              if (_progress.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Text(
                    _isArabic ? 'لم تضف آيات بعد. ابدأ باختيار آية تريد حفظها.' : 'No ayahs are tracked yet. Start by choosing an ayah to memorize.',
                    style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
                  ),
                )
              else
                ..._progress.map(_ayahRow),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _summary(String label, String value) {
    final palette = _palette;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: SakeenahV4Type.display(palette).copyWith(fontSize: 26)),
          const SizedBox(height: 4),
          Text(label, style: SakeenahV4Type.meta(palette)),
        ],
      ),
    );
  }

  Widget _ayahRow(Map<String, dynamic> item) {
    final palette = _palette;
    final surah = (item['surahNumber'] as num?)?.toInt() ?? 1;
    final ayahNumber = (item['ayahNumber'] as num?)?.toInt() ?? 1;
    final level = item['masteryLevel']?.toString() ?? 'NEW';
    final due = _isDue(item);
    final ayah = _findAyah(surah, ayahNumber);
    String surahName = 'سورة $surah';
    for (final candidate in _surahs) {
      if (candidate.number == surah) {
        surahName = candidate.nameAr;
        break;
      }
    }
    final status = switch (level) {
      'MASTERED' => _isArabic ? 'متقنة' : 'Mastered',
      'REVIEWING' => _isArabic ? 'قيد المراجعة' : 'Reviewing',
      _ => _isArabic ? 'قيد الحفظ' : 'Learning',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$surahName · $ayahNumber',
                  style: SakeenahV4Type.section(palette).copyWith(fontSize: 16),
                ),
              ),
              Text(
                _formatDate(_nextReview(item)),
                style: SakeenahV4Type.meta(palette).copyWith(color: due ? palette.copper : palette.mineral),
              ),
            ],
          ),
          if (ayah != null) ...[
            const SizedBox(height: 7),
            Text(
              ayah.uthmaniText,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: SakeenahV4Type.quranText(palette).copyWith(fontSize: 21, height: 1.8),
            ),
          ],
          const SizedBox(height: 7),
          Row(
            children: [
              Text(status, style: SakeenahV4Type.meta(palette)),
              const Spacer(),
              TextButton(
                onPressed: _saving ? null : () => _setMastery(surah, ayahNumber, 'NEW'),
                child: Text(_isArabic ? 'تحتاج تثبيت' : 'Needs work'),
              ),
              TextButton(
                onPressed: _saving ? null : () => _setMastery(surah, ayahNumber, 'REVIEWING'),
                child: Text(_isArabic ? 'جيدة' : 'Good'),
              ),
              TextButton(
                onPressed: _saving ? null : () => _setMastery(surah, ayahNumber, 'MASTERED'),
                child: Text(_isArabic ? 'أتقنتها' : 'Mastered'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stateMessage(String title, String subtitle, {required bool loading}) {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 7),
            Text(subtitle, textAlign: TextAlign.center, style: SakeenahV4Type.body(palette)),
            if (loading) ...[
              const SizedBox(height: 17),
              SizedBox(width: 40, child: LinearProgressIndicator(minHeight: 2, color: palette.copper, backgroundColor: palette.line)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return _stateMessage(
      _isArabic ? 'تعذّر تحميل سجل الحفظ' : 'Memorization records unavailable',
      _error ?? '',
      loading: false,
    );
  }
}
