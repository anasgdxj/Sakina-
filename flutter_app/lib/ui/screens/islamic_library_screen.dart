import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/islamic_library_catalog.dart';
import '../../data/local_journal_repository.dart';
import '../widgets/sanctuary_dock_clearance.dart';

part 'islamic_library_asma_views.dart';
part 'islamic_library_content_views.dart';
part 'islamic_library_personal_views.dart';

class IslamicLibraryScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final VoidCallback onOpenQuran;

  const IslamicLibraryScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.onOpenQuran,
  });

  @override
  State<IslamicLibraryScreen> createState() => _IslamicLibraryScreenState();
}

class _IslamicLibraryScreenState extends State<IslamicLibraryScreen> {
  late final Future<IslamicLibraryCatalog> _catalogFuture =
      IslamicLibraryCatalog.load();

  Set<int> _favoriteNames = <int>{};
  Set<int> _completedJuz = <int>{};
  int _targetDays = 30;
  bool _localStateLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadLocalState();
  }

  Future<void> _loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favorites = (prefs.getStringList('islamic_library_favorite_asma') ?? [])
          .map(int.tryParse)
          .whereType<int>()
          .where((id) => id >= 1 && id <= 99)
          .toSet();
      final completed = (prefs.getStringList('islamic_library_completed_juz') ?? [])
          .map(int.tryParse)
          .whereType<int>()
          .where((number) => number >= 1 && number <= 30)
          .toSet();
      final targetDays = prefs.getInt('islamic_library_khatmah_target_days') ?? 30;
      if (!mounted) return;
      setState(() {
        _favoriteNames = favorites;
        _completedJuz = completed;
        _targetDays = const [7, 15, 30, 60].contains(targetDays) ? targetDays : 30;
        _localStateLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _localStateLoaded = true);
    }
  }

  Future<void> _toggleFavorite(int id) async {
    final updated = Set<int>.from(_favoriteNames);
    if (!updated.add(id)) updated.remove(id);
    setState(() => _favoriteNames = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'islamic_library_favorite_asma',
        (updated.toList()..sort()).map((value) => value.toString()).toList(),
      );
    } catch (_) {
      // Keep the current screen responsive even when preferences are unavailable.
    }
  }

  Future<void> _toggleJuz(int number) async {
    final updated = Set<int>.from(_completedJuz);
    if (!updated.add(number)) updated.remove(number);
    setState(() => _completedJuz = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'islamic_library_completed_juz',
        (updated.toList()..sort()).map((value) => value.toString()).toList(),
      );
    } catch (_) {}
  }

  Future<void> _setTargetDays(int days) async {
    setState(() => _targetDays = days);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('islamic_library_khatmah_target_days', days);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final isArabic = widget.isArabic;
    return FutureBuilder<IslamicLibraryCatalog>(
      future: _catalogFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: palette.terracotta),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.library_books_outlined, color: palette.terracotta, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    isArabic
                        ? 'تعذّر تحميل محتوى المكتبة. أعد المحاولة.'
                        : 'The library could not be loaded. Please retry.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.ink),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() {}),
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final catalog = snapshot.data!;
        return DefaultTabController(
          length: 7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'المكتبة الإيمانية' : 'Islamic Library',
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isArabic
                                ? 'أسماء الله الحسنى • متابعة الختمة'
                                : 'Names of Allah • Quran completion',
                            style: TextStyle(color: palette.inkMuted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded, size: 16, color: palette.terracotta),
                          const SizedBox(width: 6),
                          Text(
                            '99',
                            style: TextStyle(
                              color: palette.ink,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TabBar(
                isScrollable: true,
                indicatorColor: palette.carmine,
                labelColor: palette.ink,
                unselectedLabelColor: palette.inkMuted,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                tabs: [
                  Tab(
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    text: isArabic ? 'أسماء الله الحسنى' : 'Asma Allah',
                  ),
                  Tab(
                    icon: const Icon(Icons.track_changes_rounded, size: 18),
                    text: isArabic ? 'خطة الختمة' : 'Khatmah',
                  ),
                  Tab(
                    icon: const Icon(Icons.spa_outlined, size: 18),
                    text: isArabic ? 'الأذكار المأثورة' : 'Adhkar',
                  ),
                  Tab(
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    text: isArabic ? 'المعرفة الإسلامية' : 'Knowledge',
                  ),
                  Tab(
                    icon: const Icon(Icons.checklist_rounded, size: 18),
                    text: isArabic ? 'الورد اليومي' : 'Daily Wird',
                  ),
                  Tab(
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    text: isArabic ? 'يومياتي' : 'Journal',
                  ),
                  Tab(
                    icon: const Icon(Icons.nights_stay_outlined, size: 18),
                    text: isArabic ? 'التقويم الهجري' : 'Hijri Calendar',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _AsmaNamesView(
                      entries: catalog.names,
                      palette: palette,
                      isArabic: isArabic,
                      favorites: _favoriteNames,
                      onToggleFavorite: _toggleFavorite,
                    ),
                    _KhatmahView(
                      juz: catalog.juz,
                      plans: catalog.khatmahPlans,
                      totalPages: catalog.totalMushafPages,
                      completedJuz: _completedJuz,
                      targetDays: _targetDays,
                      palette: palette,
                      isArabic: isArabic,
                      localStateLoaded: _localStateLoaded,
                      onToggleJuz: _toggleJuz,
                      onTargetDaysChanged: _setTargetDays,
                      onOpenQuran: widget.onOpenQuran,
                    ),
                    _CuratedAdhkarView(
                      entries: catalog.adhkar,
                      palette: palette,
                      isArabic: isArabic,
                    ),
                    _KnowledgeEntriesView(
                      entries: catalog.knowledge,
                      palette: palette,
                      isArabic: isArabic,
                    ),
                    _DailyWirdView(
                      entries: catalog.dailyWird,
                      palette: palette,
                      isArabic: isArabic,
                    ),
                    _JournalView(
                      palette: palette,
                      isArabic: isArabic,
                    ),
                    _HijriCalendarView(
                      palette: palette,
                      isArabic: isArabic,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}



