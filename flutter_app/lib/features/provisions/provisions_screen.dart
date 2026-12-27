import 'package:flutter/material.dart';

import '../../data/islamic_library_catalog.dart';
import '../../design/sakeenah_v4_tokens.dart';

class ProvisionsScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const ProvisionsScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<ProvisionsScreen> createState() => _ProvisionsScreenState();
}

class _ProvisionsScreenState extends State<ProvisionsScreen> {
  late Future<IslamicLibraryCatalog> _catalog;
  String _query = '';
  String _selectedCategory = 'ALL';

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  static const Map<String, (String, String)> _categories = {
    'ALL': ('الكل', 'All'),
    'QURAN': ('القرآن', 'Quran'),
    'HADITH': ('الحديث', 'Hadith'),
    'SEERAH': ('السيرة', 'Seerah'),
    'FIQH': ('الفقه', 'Fiqh'),
    'MANNERS': ('الأخلاق', 'Character'),
    'AQIDAH': ('العقيدة', 'Aqeedah'),
  };

  @override
  void initState() {
    super.initState();
    _catalog = IslamicLibraryCatalog.load();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return FutureBuilder<IslamicLibraryCatalog>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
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
        if (snapshot.hasError || !snapshot.hasData) {
          return _stateMessage(
            _isArabic ? 'تعذّر فتح المكتبة' : 'The library could not be opened',
            _isArabic ? 'مصادر المكتبة المحلية غير متاحة حالياً.' : 'The local library sources are temporarily unavailable.',
            retry: true,
          );
        }

        final entries = _filteredEntries(snapshot.data!.knowledge);
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 24, 22, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    _isArabic ? 'الزاد' : 'Provisions',
                    style: SakeenahV4Type.display(palette),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isArabic
                        ? 'معرفة تعود إليها. نصوص ومصادر وقراءات تحفظها وتراجعها.'
                        : 'Knowledge worth returning to. Texts, sources, and readings to keep close.',
                    style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
                  ),
                  const SizedBox(height: 26),
                  _searchField(),
                  const SizedBox(height: 17),
                  _categoryStrip(),
                  const SizedBox(height: 23),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isArabic ? 'من المكتبة' : 'From the library',
                          style: SakeenahV4Type.section(palette),
                        ),
                      ),
                      Text(
                        '${entries.length}',
                        style: TextStyle(
                          color: palette.copper,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Text(
                        _isArabic ? 'لا توجد مواد تطابق بحثك.' : 'No entries match your search.',
                        style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
                      ),
                    )
                  else
                    ...entries.map((entry) => _knowledgeRow(entry)),
                  const SizedBox(height: 26),
                  _sourcePromise(),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  List<IslamicKnowledgeEntry> _filteredEntries(List<IslamicKnowledgeEntry> entries) {
    final query = _query.trim().toLowerCase();
    return entries.where((entry) {
      final category = entry.category.trim().toUpperCase();
      final categoryMatches = _selectedCategory == 'ALL' ||
          category == _selectedCategory ||
          (_selectedCategory == 'MANNERS' && category == 'ETHICS');
      final text = '${entry.titleArabic} ${entry.bodyArabic} ${entry.sourceArabic} ${entry.narratorArabic}'.toLowerCase();
      return categoryMatches && (query.isEmpty || text.contains(query));
    }).toList(growable: false);
  }

  Widget _searchField() {
    final palette = _palette;
    return TextField(
      onChanged: (value) => setState(() => _query = value),
      style: SakeenahV4Type.body(palette),
      decoration: InputDecoration(
        isDense: true,
        hintText: _isArabic ? 'ابحث في الموضوع أو المصدر' : 'Search by subject or source',
        hintStyle: SakeenahV4Type.meta(palette),
        prefixIcon: Icon(Icons.search_rounded, size: 19, color: palette.inkMuted),
        filled: false,
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: palette.line)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: palette.copper, width: 1.5)),
      ),
    );
  }

  Widget _categoryStrip() {
    final palette = _palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.entries.map((entry) {
          final selected = _selectedCategory == entry.key;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 18),
            child: InkWell(
              onTap: () => setState(() => _selectedCategory = entry.key),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  children: [
                    Text(
                      _isArabic ? entry.value.$1 : entry.value.$2,
                      style: TextStyle(
                        color: selected ? palette.copper : palette.inkMuted,
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: selected ? 18 : 4,
                      height: 2,
                      decoration: BoxDecoration(
                        color: selected ? palette.copper : palette.line,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _knowledgeRow(IslamicKnowledgeEntry entry) {
    final palette = _palette;
    return InkWell(
      onTap: () => _openEntry(entry),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 17),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: 49,
              margin: const EdgeInsetsDirectional.only(top: 2, end: 14),
              decoration: BoxDecoration(
                color: palette.mineral,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _categoryTitle(entry.category),
                    style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral, fontSize: 10),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entry.titleArabic,
                    style: SakeenahV4Type.section(palette).copyWith(fontSize: 17, height: 1.5),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entry.bodyArabic,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: SakeenahV4Type.body(palette).copyWith(
                      color: palette.inkMuted,
                      fontSize: 12,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (entry.sourceArabic.isNotEmpty)
                        Text(entry.sourceArabic, style: SakeenahV4Type.meta(palette).copyWith(fontSize: 10)),
                      if (entry.grade.isNotEmpty)
                        Text(
                          entry.grade,
                          style: SakeenahV4Type.meta(palette).copyWith(
                            color: palette.copper,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              _isArabic ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
              size: 14,
              color: palette.inkFaint,
            ),
          ],
        ),
      ),
    );
  }

  String _categoryTitle(String category) {
    final key = category.trim().toUpperCase();
    final title = _categories[key];
    if (title != null) return _isArabic ? title.$1 : title.$2;
    return category;
  }

  String _gradeLabel(String grade) {
    if (!_isArabic) {
      return switch (grade) {
        'MUTTAFAQ_ALAYH' => 'Agreed upon',
        'SAHIH' => 'Authentic',
        'HASAN' => 'Hasan',
        'DAIF' => 'Weak',
        _ => grade,
      };
    }
    return switch (grade) {
      'MUTTAFAQ_ALAYH' => 'متفق عليه',
      'SAHIH' => 'صحيح',
      'HASAN' => 'حسن',
      'DAIF' => 'ضعيف',
      _ => grade,
    };
  }

  void _openEntry(IslamicKnowledgeEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _palette.surfaceRaised,
      showDragHandle: true,
      builder: (context) => _KnowledgeDetailSheet(
        entry: entry,
        palette: _palette,
        isArabic: _isArabic,
      ),
    );
  }

  Widget _sourcePromise() {
    final palette = _palette;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 2, top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.fact_check_outlined, size: 17, color: palette.copper),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _isArabic
                  ? 'لا نعرض المعرفة الدينية كإجابة مولّدة. راجع المصدر والتصنيف قبل اعتماد أي نقل.'
                  : 'Religious material is presented as sourced reference, not generated answers. Check the citation and grade.',
              style: SakeenahV4Type.meta(palette).copyWith(height: 1.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stateMessage(String title, String message, {bool retry = false}) {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center, style: SakeenahV4Type.body(palette)),
            if (retry) ...[
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => setState(() => _catalog = IslamicLibraryCatalog.load()),
                child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KnowledgeDetailSheet extends StatelessWidget {
  final IslamicKnowledgeEntry entry;
  final SakeenahV4Palette palette;
  final bool isArabic;

  const _KnowledgeDetailSheet({
    required this.entry,
    required this.palette,
    required this.isArabic,
  });

  String _gradeLabel(String grade) {
    if (!isArabic) {
      return switch (grade) {
        'MUTTAFAQ_ALAYH' => 'Agreed upon',
        'SAHIH' => 'Authentic',
        'HASAN' => 'Hasan',
        'DAIF' => 'Weak',
        _ => grade,
      };
    }
    return switch (grade) {
      'MUTTAFAQ_ALAYH' => 'متفق عليه',
      'SAHIH' => 'صحيح',
      'HASAN' => 'حسن',
      'DAIF' => 'ضعيف',
      _ => grade,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 24, 35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              entry.titleArabic,
              style: SakeenahV4Type.display(palette).copyWith(fontSize: 27),
            ),
            const SizedBox(height: 20),
            Text(
              entry.bodyArabic,
              style: SakeenahV4Type.body(palette).copyWith(fontSize: 16, height: 2),
            ),
            if (entry.narratorArabic.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                isArabic ? 'الراوي' : 'Narrator',
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral),
              ),
              const SizedBox(height: 5),
              Text(entry.narratorArabic, style: SakeenahV4Type.body(palette)),
            ],
            const SizedBox(height: 20),
            Divider(color: palette.line),
            const SizedBox(height: 12),
            Text(
              isArabic ? 'المصدر والتصنيف' : 'Source and classification',
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral),
            ),
            const SizedBox(height: 6),
            Text(entry.sourceArabic, style: SakeenahV4Type.body(palette)),
            if (entry.grade.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                _gradeLabel(entry.grade),
                style: SakeenahV4Type.body(palette).copyWith(
                  color: palette.copper,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (entry.reflectionTipArabic.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                isArabic ? 'للتأمل' : 'Reflection',
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral),
              ),
              const SizedBox(height: 5),
              Text(entry.reflectionTipArabic, style: SakeenahV4Type.body(palette)),
            ],
          ],
        ),
      ),
    );
  }
}
