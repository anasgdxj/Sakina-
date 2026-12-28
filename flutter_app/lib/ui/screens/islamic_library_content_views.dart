part of 'islamic_library_screen.dart';

String _libraryKnowledgeClassificationLabel(String classification, bool isArabic) {
  if (isArabic) {
    return switch (classification) {
      'MUTTAFAQ_ALAYH' => 'متفق عليه',
      'SAHIH' => 'صحيح',
      'HASAN' => 'حسن',
      'DAIF' => 'ضعيف',
      'EDITORIAL_SUMMARY' => 'خلاصة تحريرية',
      _ => classification,
    };
  }
  return switch (classification) {
    'MUTTAFAQ_ALAYH' => 'Agreed upon',
    'SAHIH' => 'Authentic',
    'HASAN' => 'Hasan',
    'DAIF' => 'Weak',
    'EDITORIAL_SUMMARY' => 'Editorial summary',
    _ => classification,
  };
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
                  selectedColor: sanctuaryChipSelectedBackground(palette),
                  checkmarkColor: sanctuaryChipSelectedForeground(palette),
                  backgroundColor: palette.surface,
                  side: BorderSide(color: selected ? palette.celestial : palette.hairline),
                  label: Text(_label(category)),
                  onSelected: (_) => setState(() => _category = category),
                  labelStyle: TextStyle(
                    color: selected ? sanctuaryChipSelectedForeground(palette) : palette.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    widget.isArabic ? 'لا توجد أذكار مطابقة.' : 'No matching adhkar.',
                    style: TextStyle(color: palette.inkMuted),
                  ),
                )
              : ListView.builder(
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
                          IconButton(
                            tooltip: widget.isArabic ? 'نسخ النص' : 'Copy text',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.copy_rounded, size: 18, color: palette.terracotta),
                            onPressed: () async {
                              await Clipboard.setData(ClipboardData(text: '${entry.textArabic}\n${entry.sourceArabic}'));
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(widget.isArabic ? 'تم النسخ' : 'Copied')),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Text(
                        entry.textArabic,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: 'Amiri', color: palette.ink, fontSize: 21, height: 1.9, fontWeight: FontWeight.w400),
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
                          style: TextStyle(fontFamily: 'Amiri', color: palette.ink, fontSize: 21, height: 1.95),
                        ),
                        const SizedBox(height: 14),
                        if (entry.narratorArabic.isNotEmpty) ...[
                          _LibraryDetailBlock(
                            title: isArabic ? 'الراوي' : 'Narrator',
                            text: entry.narratorArabic,
                            palette: palette,
                          ),
                          const SizedBox(height: 10),
                        ],
                        _LibraryDetailBlock(
                          title: isArabic ? 'المصدر والتصنيف' : 'Source and classification',
                          text: '${entry.sourceArabic}\n${_libraryKnowledgeClassificationLabel(entry.classification, isArabic)}',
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


