part of 'islamic_library_screen.dart';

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
                  foregroundColor: palette.isDark ? Colors.white : palette.canvas,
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
                            color: isToday ? (palette.isDark ? Colors.white : palette.canvas) : palette.ink,
                            fontWeight: isToday ? FontWeight.w900 : FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        if (special != null)
                          Icon(
                            isWhite ? Icons.star_rounded : Icons.circle,
                            size: 7,
                            color: isToday ? (palette.isDark ? Colors.white : palette.canvas) : palette.terracotta,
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
