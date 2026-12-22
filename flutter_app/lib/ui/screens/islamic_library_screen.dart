import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/islamic_library_catalog.dart';
import '../../data/local_journal_repository.dart';
import '../widgets/sanctuary_dock_clearance.dart';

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

class _AsmaNamesView extends StatefulWidget {
  final List<AsmaAllahEntry> entries;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final Set<int> favorites;
  final ValueChanged<int> onToggleFavorite;

  const _AsmaNamesView({
    required this.entries,
    required this.palette,
    required this.isArabic,
    required this.favorites,
    required this.onToggleFavorite,
  });

  @override
  State<_AsmaNamesView> createState() => _AsmaNamesViewState();
}

class _AsmaNamesViewState extends State<_AsmaNamesView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _category = 'ALL';
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalize(String value) => value
      .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .toLowerCase()
      .trim();

  String _categoryLabel(String category) {
    if (!widget.isArabic) {
      return switch (category) {
        'MERCY' => 'Mercy',
        'MAJESTY' => 'Majesty',
        'WISDOM' => 'Wisdom',
        'PROVISION' => 'Provision',
        'FORGIVENESS' => 'Forgiveness',
        _ => 'All',
      };
    }
    return switch (category) {
      'MERCY' => 'الرحمة واللطف',
      'MAJESTY' => 'العظمة والملك',
      'WISDOM' => 'العلم والحكمة',
      'PROVISION' => 'الرزق والعطاء',
      'FORGIVENESS' => 'المغفرة والستر',
      _ => 'الكل',
    };
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    final query = _normalize(_query);
    final filtered = widget.entries.where((entry) {
      if (_favoritesOnly && !widget.favorites.contains(entry.id)) return false;
      if (_category != 'ALL' && entry.category != _category) return false;
      if (query.isEmpty) return true;
      return _normalize(entry.nameArabic).contains(query) ||
          _normalize(entry.meaningArabic).contains(query);
    }).toList(growable: false);

    const categories = [
      'ALL',
      'MERCY',
      'MAJESTY',
      'WISDOM',
      'PROVISION',
      'FORGIVENESS',
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: palette.terracotta),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: widget.isArabic ? 'ابحث عن اسم أو معنى' : 'Search a name or meaning',
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: palette.inkSubtle, fontSize: 13),
                    ),
                    style: TextStyle(color: palette.ink, fontSize: 14),
                  ),
                ),
                if (_query.isNotEmpty)
                  IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            children: categories.map((category) {
              final selected = _category == category;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 7),
                child: ChoiceChip(
                  selected: selected,
                  selectedColor: palette.celestial,
                  checkmarkColor: palette.isDark ? palette.canvas : Colors.white,
                  backgroundColor: palette.surface,
                  side: BorderSide(color: selected ? palette.celestial : palette.hairline),
                  label: Text(_categoryLabel(category)),
                  onSelected: (_) => setState(() => _category = category),
                  labelStyle: TextStyle(
                    color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 3, 16, 6),
          child: Row(
            children: [
              Text(
                widget.isArabic ? '${filtered.length} اسماً' : '${filtered.length} names',
                style: TextStyle(color: palette.inkMuted, fontSize: 12),
              ),
              const Spacer(),
              FilterChip(
                selected: _favoritesOnly,
                selectedColor: palette.celestialSoft,
                backgroundColor: palette.surface,
                side: BorderSide(color: palette.hairline),
                avatar: Icon(
                  _favoritesOnly ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 16,
                  color: palette.carmine,
                ),
                label: Text(widget.isArabic ? 'المفضلة' : 'Favorites'),
                onSelected: (value) => setState(() => _favoritesOnly = value),
                labelStyle: TextStyle(color: palette.ink, fontSize: 11.5),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    widget.isArabic ? 'لا توجد أسماء مطابقة.' : 'No matching names.',
                    style: TextStyle(color: palette.inkMuted),
                  ),
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, dockClearance),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    final favorite = widget.favorites.contains(entry.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Material(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(17),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(17),
                          onTap: () => _showDetails(context, entry),
                          child: Container(
                            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 8, 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(color: palette.hairline, width: 0.8),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: palette.terracottaSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    entry.id.toString(),
                                    style: TextStyle(
                                      color: palette.terracotta,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.nameArabic,
                                        textDirection: TextDirection.rtl,
                                        style: TextStyle(
                                          color: palette.ink,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        entry.meaningArabic,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.inkMuted,
                                          fontSize: 12,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: widget.isArabic ? 'إضافة للمفضلة' : 'Add to favorites',
                                  onPressed: () => widget.onToggleFavorite(entry.id),
                                  icon: Icon(
                                    favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                    color: favorite ? palette.carmine : palette.inkSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showDetails(BuildContext context, AsmaAllahEntry entry) {
    final palette = widget.palette;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${entry.id.toString().padLeft(2, '0')} / 99',
                style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                entry.nameArabic,
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.ink, fontSize: 32, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 18),
              _LibraryDetailBlock(
                title: widget.isArabic ? 'المعنى' : 'Meaning',
                text: entry.meaningArabic,
                palette: palette,
              ),
              const SizedBox(height: 12),
              _LibraryDetailBlock(
                title: widget.isArabic ? 'الدليل' : 'Evidence',
                text: entry.evidenceArabic,
                palette: palette,
              ),
              const SizedBox(height: 12),
              _LibraryDetailBlock(
                title: widget.isArabic ? 'دعاء' : 'Supplication',
                text: entry.duaArabic,
                palette: palette,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => widget.onToggleFavorite(entry.id),
                icon: Icon(
                  widget.favorites.contains(entry.id)
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                label: Text(widget.isArabic ? 'تبديل المفضلة' : 'Toggle favorite'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KhatmahView extends StatelessWidget {
  final List<KhatmahJuz> juz;
  final List<KhatmahPlanOption> plans;
  final int totalPages;
  final Set<int> completedJuz;
  final int targetDays;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final bool localStateLoaded;
  final ValueChanged<int> onToggleJuz;
  final ValueChanged<int> onTargetDaysChanged;
  final VoidCallback onOpenQuran;

  const _KhatmahView({
    required this.juz,
    required this.plans,
    required this.totalPages,
    required this.completedJuz,
    required this.targetDays,
    required this.palette,
    required this.isArabic,
    required this.localStateLoaded,
    required this.onToggleJuz,
    required this.onTargetDaysChanged,
    required this.onOpenQuran,
  });

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final remainingPages = juz
        .where((item) => !completedJuz.contains(item.number))
        .fold<int>(0, (sum, item) => sum + item.pageCount);
    final target = targetDays < 1 ? 1 : targetDays;
    final dailyPages = remainingPages == 0 ? 0 : (remainingPages / target).ceil();
    final progress = completedJuz.length / 30;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, dockClearance),
      children: [
        if (!localStateLoaded)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(
              minHeight: 2,
              color: palette.terracotta,
              backgroundColor: palette.hairline,
            ),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isArabic ? 'متابعة ختم القرآن' : 'Quran completion tracker',
                      style: TextStyle(color: palette.ink, fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    '${completedJuz.length}/30',
                    style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  color: palette.carmine,
                  backgroundColor: palette.hairline,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isArabic
                    ? 'المتبقي: $remainingPages صفحة من $totalPages'
                    : '$remainingPages pages remaining out of $totalPages',
                style: TextStyle(color: palette.inkMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                isArabic
                    ? 'المعدل المقترح: $dailyPages صفحة يومياً لإكمال الختمة خلال $targetDays يوماً.'
                    : 'Suggested pace: $dailyPages pages per day to finish in $targetDays days.',
                style: TextStyle(color: palette.ink, fontSize: 13, height: 1.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: plans.map((plan) {
                  final selected = plan.days == targetDays;
                  return ChoiceChip(
                    selected: selected,
                    selectedColor: palette.celestial,
                    checkmarkColor: palette.isDark ? palette.canvas : Colors.white,
                    backgroundColor: palette.surfaceMuted,
                    side: BorderSide(color: selected ? palette.celestial : palette.hairline),
                    label: Text(plan.labelArabic),
                    onSelected: (_) => onTargetDaysChanged(plan.days),
                    labelStyle: TextStyle(
                      color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                plans.firstWhere((plan) => plan.days == targetDays).descriptionArabic,
                style: TextStyle(color: palette.inkSubtle, fontSize: 12),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenQuran,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: Text(isArabic ? 'فتح المصحف' : 'Open Quran'),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.celestial,
                    foregroundColor: palette.isDark ? palette.canvas : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isArabic ? 'الأجزاء الثلاثون' : 'The 30 Juz',
          style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: juz.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 1.68,
          ),
          itemBuilder: (context, index) {
            final item = juz[index];
            final done = completedJuz.contains(item.number);
            return Material(
              color: done ? palette.terracottaSoft : palette.surface,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => onToggleJuz(item.number),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: done ? palette.terracotta : palette.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isArabic ? 'الجزء ${item.number}' : 'Juz ${item.number}',
                              style: TextStyle(
                                color: palette.ink,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Icon(
                            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 18,
                            color: done ? palette.carmine : palette.inkSubtle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.titleArabic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                      const Spacer(),
                      Text(
                        item.startSurahArabic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
                      ),
                      Text(
                        '${item.pageCount} ${isArabic ? 'صفحة' : 'pages'}',
                        style: TextStyle(color: palette.inkSubtle, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          isArabic
              ? 'اضغط على بطاقة الجزء لتحديده كمكتمل أو إعادته إلى القائمة.'
              : 'Tap a Juz card to mark it complete or return it to the list.',
          style: TextStyle(color: palette.inkSubtle, fontSize: 11.5),
        ),
      ],
    );
  }
}

class _LibraryDetailBlock extends StatelessWidget {
  final String title;
  final String text;
  final SakeenahSanctuaryPalette palette;

  const _LibraryDetailBlock({
    required this.title,
    required this.text,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(text, style: TextStyle(color: palette.ink, fontSize: 14, height: 1.7)),
        ],
      ),
    );
  }
}


class _CuratedAdhkarView extends StatefulWidget {
  final List<CuratedDhikrEntry> entries;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const _CuratedAdhkarView({
    required this.entries,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<_CuratedAdhkarView> createState() => _CuratedAdhkarViewState();
}

class _CuratedAdhkarViewState extends State<_CuratedAdhkarView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _category = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _label(String value) {
    if (!widget.isArabic) {
      return switch (value) {
        'MORNING' => 'Morning',
        'EVENING' => 'Evening',
        'MORNING_EVENING' => 'Morning & Evening',
        'PRAYER' => 'After prayer',
        'SLEEP' => 'Before sleep',
        'DUA' => 'Dua',
        'ISTIGHFAR' => 'Seeking forgiveness',
        'TASBIH' => 'Tasbih',
        _ => 'All',
      };
    }
    return switch (value) {
      'MORNING' => 'الصباح',
      'EVENING' => 'المساء',
      'MORNING_EVENING' => 'الصباح والمساء',
      'PRAYER' => 'بعد الصلاة',
      'SLEEP' => 'النوم',
      'DUA' => 'أدعية',
      'ISTIGHFAR' => 'استغفار وصلاة',
      'TASBIH' => 'تسبيح',
      _ => 'الكل',
    };
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    final query = _query.trim().toLowerCase();
    const categories = [
      'ALL', 'MORNING', 'EVENING', 'MORNING_EVENING',
      'PRAYER', 'SLEEP', 'DUA', 'ISTIGHFAR', 'TASBIH',
    ];
    final filtered = widget.entries.where((entry) {
      if (_category != 'ALL' &&
          entry.category != _category &&
          !(_category == 'MORNING' && entry.category == 'MORNING_EVENING') &&
          !(_category == 'EVENING' && entry.category == 'MORNING_EVENING')) {
        return false;
      }
      return query.isEmpty ||
          entry.textArabic.toLowerCase().contains(query) ||
          entry.virtueArabic.toLowerCase().contains(query);
    }).toList(growable: false);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.isArabic
                      ? 'أذكار وأدعية مختارة مع مصادرها'
                      : 'Curated remembrances with citations',
                  style: TextStyle(color: palette.inkMuted, fontSize: 12),
                ),
              ),
              Text(
                '${filtered.length}/${widget.entries.length}',
                style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: widget.isArabic ? 'ابحث في الأذكار' : 'Search adhkar',
              filled: true,
              fillColor: palette.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: palette.hairline),
              ),
            ),
            style: TextStyle(color: palette.ink, fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: categories.map((category) {
              final selected = _category == category;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 7),
                child: ChoiceChip(
                  selected: selected,
                  selectedColor: palette.celestial,
                  checkmarkColor: palette.isDark ? palette.canvas : Colors.white,
                  backgroundColor: palette.surface,
                  side: BorderSide(color: selected ? palette.celestial : palette.hairline),
                  label: Text(_label(category)),
                  onSelected: (_) => setState(() => _category = category),
                  labelStyle: TextStyle(
                    color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(16, 6, 16, dockClearance),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final entry = filtered[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _label(entry.category),
                              style: TextStyle(
                                color: palette.terracotta,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Text(
                            '${entry.defaultTarget}×',
                            style: TextStyle(color: palette.inkMuted, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        entry.textArabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(color: palette.ink, fontSize: 18, height: 1.8, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        entry.virtueArabic,
                        style: TextStyle(color: palette.inkMuted, fontSize: 12.5, height: 1.5),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: palette.hairline, height: 1),
                      const SizedBox(height: 8),
                      Text(
                        entry.sourceArabic,
                        style: TextStyle(color: palette.inkSubtle, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KnowledgeEntriesView extends StatelessWidget {
  final List<IslamicKnowledgeEntry> entries;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const _KnowledgeEntriesView({
    required this.entries,
    required this.palette,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 14, 16, dockClearance),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: palette.surface,
            borderRadius: BorderRadius.circular(17),
            child: InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: palette.surface,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (context) => SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.titleArabic,
                          style: TextStyle(color: palette.ink, fontSize: 23, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          entry.bodyArabic,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(color: palette.ink, fontSize: 18, height: 1.9),
                        ),
                        const SizedBox(height: 14),
                        _LibraryDetailBlock(
                          title: isArabic ? 'الراوي' : 'Narrator',
                          text: entry.narratorArabic,
                          palette: palette,
                        ),
                        const SizedBox(height: 10),
                        _LibraryDetailBlock(
                          title: isArabic ? 'المصدر والدرجة' : 'Source and grade',
                          text: '${entry.sourceArabic}\n${entry.grade}',
                          palette: palette,
                        ),
                        const SizedBox(height: 10),
                        _LibraryDetailBlock(
                          title: isArabic ? 'وقفة للتدبر' : 'Reflection',
                          text: entry.reflectionTipArabic,
                          palette: palette,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.titleArabic,
                      style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      entry.bodyArabic,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.inkMuted, fontSize: 13, height: 1.65),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      entry.sourceArabic,
                      style: TextStyle(color: palette.terracotta, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}


class _DailyWirdView extends StatefulWidget {
  final List<DailyWirdTemplate> entries;
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const _DailyWirdView({
    required this.entries,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<_DailyWirdView> createState() => _DailyWirdViewState();
}

class _DailyWirdViewState extends State<_DailyWirdView> {
  Set<String> _completed = <String>{};
  bool _loaded = false;
  late final String _dateKey;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completed = prefs.getStringList('daily_wird_completed_$_dateKey') ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _completed = completed.toSet();
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  Future<void> _toggle(String id) async {
    final updated = Set<String>.from(_completed);
    if (!updated.add(id)) updated.remove(id);
    setState(() => _completed = updated);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'daily_wird_completed_$_dateKey',
        updated.toList()..sort(),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    final count = _completed.length;
    final progress = widget.entries.isEmpty ? 0.0 : count / widget.entries.length;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, dockClearance),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isArabic ? 'وردك اليومي' : 'Your daily routine',
                style: TextStyle(color: palette.ink, fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 5),
              Text(
                widget.isArabic ? 'تقدّم صغير وثابت كل يوم' : 'A small, steady daily practice',
                style: TextStyle(color: palette.inkMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 13),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: palette.hairline,
                  color: palette.carmine,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                widget.isArabic ? '$count من ${widget.entries.length} مكتمل' : '$count of ${widget.entries.length} completed',
                style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w800),
              ),
              if (!_loaded) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(minHeight: 2, color: palette.terracotta),
              ],
              const SizedBox(height: 4),
              Text(
                _dateKey,
                style: TextStyle(color: palette.inkSubtle, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...widget.entries.map((entry) {
          final done = _completed.contains(entry.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Material(
              color: palette.surface,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _toggle(entry.id),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: done ? palette.terracotta : palette.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        done ? Icons.check_circle_rounded : Icons.circle_outlined,
                        color: done ? palette.carmine : palette.inkSubtle,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.titleArabic,
                              style: TextStyle(
                                color: palette.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.descriptionArabic,
                              style: TextStyle(color: palette.inkMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 5),
        Text(
          widget.isArabic
              ? 'يُحفظ إنجاز اليوم على هذا الجهاز، ويبدأ سجل يوم جديد تلقائياً مع تغيّر التاريخ.'
              : 'Today’s progress is saved on this device. A new daily checklist starts when the date changes.',
          style: TextStyle(color: palette.inkSubtle, fontSize: 11.5, height: 1.5),
        ),
      ],
    );
  }
}


class _JournalView extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const _JournalView({
    required this.palette,
    required this.isArabic,
  });

  @override
  State<_JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<_JournalView> {
  final LocalJournalRepository _repository = LocalJournalRepository();
  List<JournalEntry> _entries = const <JournalEntry>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final entries = await _repository.loadEntries();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _moodLabel(String key) {
    if (!widget.isArabic) {
      return switch (key) {
        'gratitude' => 'Gratitude',
        'dua' => 'Dua',
        'goal' => 'Intention',
        _ => 'Reflection',
      };
    }
    return switch (key) {
      'gratitude' => 'امتنان',
      'dua' => 'دعاء',
      'goal' => 'نية وعزم',
      _ => 'تأمل',
    };
  }

  Future<void> _addEntry() async {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();
    var moodKey = 'reflection';

    try {
      final result = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: widget.palette.surface,
            title: Text(
              widget.isArabic ? 'تدوينة جديدة' : 'New journal entry',
              style: TextStyle(color: widget.palette.ink),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    maxLength: 120,
                    decoration: InputDecoration(
                      labelText: widget.isArabic ? 'العنوان' : 'Title',
                      labelStyle: TextStyle(color: widget.palette.inkMuted),
                    ),
                    style: TextStyle(color: widget.palette.ink),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: bodyController,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 12000,
                    decoration: InputDecoration(
                      labelText: widget.isArabic ? 'اكتب يومياتك' : 'Write your entry',
                      alignLabelWithHint: true,
                      labelStyle: TextStyle(color: widget.palette.inkMuted),
                    ),
                    style: TextStyle(color: widget.palette.ink),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: moodKey,
                    dropdownColor: widget.palette.surface,
                    decoration: InputDecoration(
                      labelText: widget.isArabic ? 'نوع التدوينة' : 'Entry type',
                      labelStyle: TextStyle(color: widget.palette.inkMuted),
                    ),
                    items: const ['gratitude', 'reflection', 'dua', 'goal']
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(_moodLabel(value)),
                            ))
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      moodKey = value ?? 'reflection';
                    }),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(widget.isArabic ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, {
                    'title': titleController.text,
                    'body': bodyController.text,
                    'mood': moodKey,
                  });
                },
                child: Text(widget.isArabic ? 'حفظ' : 'Save'),
              ),
            ],
          ),
        ),
      );

      if (result == null) return;
      final saved = await _repository.addEntry(
        title: result['title'] ?? '',
        body: result['body'] ?? '',
        moodKey: result['mood'] ?? 'reflection',
      );
      if (!mounted) return;
      setState(() => _entries = [saved, ..._entries]);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isArabic ? 'تم حفظ التدوينة على هذا الجهاز.' : 'Entry saved on this device.')),
      );
    } on ArgumentError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic ? 'أدخل عنواناً ومحتوى صالحين.' : 'Enter a valid title and body.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.isArabic ? 'تعذّر حفظ التدوينة.' : 'Could not save the entry.')),
      );
    } finally {
      titleController.dispose();
      bodyController.dispose();
    }
  }

  Future<void> _deleteEntry(JournalEntry entry) async {
    await _repository.deleteEntry(entry.id);
    if (!mounted) return;
    setState(() => _entries.removeWhere((item) => item.id == entry.id));
  }

  String _formatDate(int millis) {
    final date = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isArabic ? 'مساحة خاصة بك' : 'Your private space',
                      style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.isArabic ? 'تُحفظ التدوينات محلياً على جهازك.' : 'Entries are stored locally on this device.',
                      style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _addEntry,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(widget.isArabic ? 'تدوينة' : 'Entry'),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.celestial,
                  foregroundColor: palette.isDark ? palette.canvas : Colors.white,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? Center(child: CircularProgressIndicator(color: palette.terracotta))
              : _entries.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_note_rounded, color: palette.terracotta, size: 42),
                            const SizedBox(height: 10),
                            Text(
                              widget.isArabic ? 'لا توجد تدوينات بعد.' : 'No journal entries yet.',
                              style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              widget.isArabic ? 'أضف تدوينتك الأولى لتوثيق خواطرك ووردك.' : 'Add your first note to record your thoughts.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: palette.inkMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, dockClearance),
                      itemCount: _entries.length,
                      itemBuilder: (context, index) {
                        final entry = _entries[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: palette.hairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entry.title,
                                        style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: widget.isArabic ? 'حذف' : 'Delete',
                                      onPressed: () => _deleteEntry(entry),
                                      icon: Icon(Icons.delete_outline_rounded, color: palette.inkSubtle, size: 19),
                                    ),
                                  ],
                                ),
                                Text(
                                  entry.body,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: palette.inkMuted, fontSize: 13, height: 1.55),
                                ),
                                const SizedBox(height: 9),
                                Row(
                                  children: [
                                    Text(
                                      _moodLabel(entry.moodKey),
                                      style: TextStyle(color: palette.terracotta, fontSize: 11, fontWeight: FontWeight.w800),
                                    ),
                                    const Spacer(),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          _formatDate(entry.createdAtMillis),
                                          style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                                        ),
                                        if (entry.hijriDate.isNotEmpty)
                                          Text(
                                            entry.hijriDate,
                                            style: TextStyle(color: palette.inkSubtle, fontSize: 10),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}


class _HijriCalendarView extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const _HijriCalendarView({
    required this.palette,
    required this.isArabic,
  });

  @override
  State<_HijriCalendarView> createState() => _HijriCalendarViewState();
}

class _HijriCalendarViewState extends State<_HijriCalendarView> {
  late Future<Map<String, dynamic>> _snapshotFuture;

  @override
  void initState() {
    super.initState();
    _snapshotFuture = AndroidNativeBridge.getHijriSnapshot();
  }

  void _refresh() {
    setState(() => _snapshotFuture = AndroidNativeBridge.getHijriSnapshot());
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    return FutureBuilder<Map<String, dynamic>>(
      future: _snapshotFuture,
      builder: (context, state) {
        if (state.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: palette.terracotta));
        }
        if (state.hasError || !state.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.nights_stay_outlined, color: palette.terracotta, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    widget.isArabic
                        ? 'تعذّر تحميل التاريخ الهجري من خدمات الجهاز.'
                        : 'The Hijri date could not be loaded from device services.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.ink),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(widget.isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        final snapshot = state.data!;
        final monthGrid = (snapshot['monthGrid'] as List<dynamic>? ?? const [])
            .map((day) => Map<String, dynamic>.from(day as Map))
            .toList(growable: false);
        final firstWeekday = monthGrid.isEmpty
            ? 1
            : (monthGrid.first['dayOfWeekCalendar'] as num).toInt();
        final firstOffset = (firstWeekday - 1).clamp(0, 6).toInt();
        final phaseLabel = snapshot['phaseLabelArabic'] as String? ?? '';
        final illumination = (snapshot['illuminationPercent'] as num?)?.toInt() ?? 0;
        final highlights = (snapshot['upcomingHighlights'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(growable: false);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, dockClearance),
          children: [
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.nights_stay_rounded, size: 32, color: palette.terracotta),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          snapshot['formattedHijriArabic'] as String? ?? '',
                          textAlign: TextAlign.start,
                          style: TextStyle(color: palette.ink, fontSize: 21, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        tooltip: widget.isArabic ? 'تحديث' : 'Refresh',
                        onPressed: _refresh,
                        icon: Icon(Icons.refresh_rounded, color: palette.inkMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.isArabic ? 'طور القمر' : 'Lunar phase',
                    style: TextStyle(color: palette.inkMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    phaseLabel,
                    style: TextStyle(color: palette.terracotta, fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    snapshot['phaseReflectionArabic'] as String? ?? '',
                    style: TextStyle(color: palette.ink, fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: illumination.clamp(0, 100) / 100,
                            minHeight: 7,
                            color: palette.carmine,
                            backgroundColor: palette.hairline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '$illumination%',
                        style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.isArabic ? 'نسبة الإضاءة تقديرية.' : 'Illumination is an estimate.',
                    style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.isArabic ? 'أيام الشهر الهجري' : 'Hijri month days',
              style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.rtl,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: firstOffset + monthGrid.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  if (index < firstOffset) return const SizedBox.shrink();
                  final day = monthGrid[index - firstOffset];
                  final isToday = day['isToday'] == true;
                  final isWhite = day['isWhiteDay'] == true;
                  final special = day['specialOccasionArabic'] as String?;
                  final dayNumber = (day['hijriDay'] as num).toInt();
                  return Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isToday
                          ? palette.celestial
                          : isWhite
                              ? palette.terracottaSoft
                              : palette.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isToday ? palette.celestial : palette.hairline,
                        width: isToday ? 1.5 : 0.7,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNumber',
                          style: TextStyle(
                            color: isToday ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                            fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        if (special != null)
                          Icon(
                            isWhite ? Icons.star_rounded : Icons.circle,
                            size: 7,
                            color: isToday ? (palette.isDark ? palette.canvas : Colors.white) : palette.terracotta,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 7,
              children: [
                _HijriLegendDot(color: palette.celestial, label: widget.isArabic ? 'اليوم' : 'Today'),
                _HijriLegendDot(color: palette.terracottaSoft, label: widget.isArabic ? 'الأيام البيض' : 'White days'),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              widget.isArabic ? 'مناسبات وتنبيهات نافعة' : 'Upcoming highlights',
              style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            ...highlights.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.event_note_rounded, color: palette.terracotta, size: 18),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(color: palette.ink, fontSize: 12.5, height: 1.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isArabic
                  ? 'التاريخ الهجري يعتمد تقويم الجهاز (Islamic Calendar)، وقد يختلف إعلان بداية الشهر بحسب الرؤية والبلد.'
                  : 'The Hijri date follows the device Islamic Calendar and may differ from local moon-sighting announcements.',
              style: TextStyle(color: palette.inkSubtle, fontSize: 11, height: 1.5),
            ),
          ],
        );
      },
    );
  }
}

class _HijriLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _HijriLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
