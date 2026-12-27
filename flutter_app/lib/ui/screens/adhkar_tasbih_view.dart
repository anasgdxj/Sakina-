part of 'adhkar_tasbih_screen.dart';

extension _AdhkarTasbihView on _AdhkarTasbihScreenState {
  Widget _buildAdhkarTasbihScreen(BuildContext context) {
    final palette = widget.palette;
    final filtered = _showFavoritesOnly
        ? SakeenahOfflineCorpus.verifiedAdhkar.where((d) => _favoriteDhikrIds.contains(d.id)).toList()
        : _selectedCategory == 'ALL'
            ? SakeenahOfflineCorpus.verifiedAdhkar
            : SakeenahOfflineCorpus.verifiedAdhkar.where((d) => d.category == _selectedCategory).toList();
    final progress = (widget.tasbihCount % _target) / _target;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        sanctuaryDockBottomPadding(context),
      ),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '04',
          title: widget.isArabic ? 'الأذكار والمسبحة اللمسية' : 'Adhkar & Tactile Tasbih',
          subtitle: widget.isArabic ? 'مساحة طينية صامتة وأذكار موثقة أوفلاين' : 'Silent Clay Canvas • Verified Adhkar',
        ),
        const SizedBox(height: 16),

        // اللوحة الطينية اللمسية الصامتة (النقر في أي موضع داخل اللوحة يسبّح مع موجة ناعمة)
        GestureDetector(
          onTap: _handleTasbihTap,
          child: Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.hairline, width: 0.9),
              gradient: RadialGradient(
                radius: 1.1,
                colors: [palette.glowCenter, palette.surface],
              ),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 330;
                    final controls = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () {
                            const targets = [33, 99, 100];
                            _updateTasbihState(() => _target = targets[(targets.indexOf(_target) + 1) % targets.length]);
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Text(
                              '$_target',
                              style: TextStyle(
                                color: palette.terracotta,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: widget.onResetTasbih,
                          icon: Icon(Icons.refresh_rounded, color: palette.inkMuted, size: 20),
                          tooltip: widget.isArabic ? 'تصفير' : 'Reset',
                        ),
                      ],
                    );

                    final hint = SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic ? 'المس اللوحة للتسبيح' : 'Tap surface to count',
                      accentCarmine: true,
                    );

                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: hint,
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: controls,
                          ),
                        ],
                      );
                    }

                    return Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [hint, controls],
                    );
                  },
                ),
                const SizedBox(height: 16),

                DhikrSphere(
                  palette: palette,
                  count: widget.tasbihCount,
                  target: _target,
                  animationSeed: _rippleSeed,
                  onTap: _handleTasbihTap,
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: palette.hairline,
                    color: palette.carmine,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _floatingAdhkarPanel(palette),
        const SizedBox(height: 18),

        // فلاتر الأذكار
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ('ALL', widget.isArabic ? 'الكل' : 'All'),
              ('MORNING', widget.isArabic ? 'الصباح' : 'Morning'),
              ('EVENING', widget.isArabic ? 'المساء' : 'Evening'),
              ('POST_PRAYER', widget.isArabic ? 'بعد الصلاة' : 'Post-Prayer'),
              ('FAVORITES', widget.isArabic ? 'المفضلة' : 'Saved'),
            ].map((cat) {
              final selected = _selectedCategory == cat.$1;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  selected: selected,
                  selectedColor: sanctuaryChipSelectedBackground(palette),
                  checkmarkColor: sanctuaryChipSelectedForeground(palette),
                  backgroundColor: palette.surface,
                  side: BorderSide(color: selected ? palette.celestial : palette.hairline, width: 0.8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  label: Text(
                    cat.$2,
                    style: TextStyle(
                      color: selected ? sanctuaryChipSelectedForeground(palette) : palette.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  onSelected: (_) => _updateTasbihState(() {
                    _showFavoritesOnly = cat.$1 == 'FAVORITES';
                    _selectedCategory = _showFavoritesOnly ? 'ALL' : cat.$1;
                  }),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Text(
                widget.isArabic ? 'أذكاري الشخصية' : 'My personal adhkar',
                style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ),
            TextButton.icon(
              onPressed: _customDhikrsSaving ? null : _openAddCustomDhikrDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(widget.isArabic ? 'إضافة ذكر' : 'Add dhikr'),
            ),
          ],
        ),
        if (_customDhikrsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_customDhikrs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.isArabic ? 'لم تضف أذكاراً شخصية بعد.' : 'No personal adhkar yet.',
              style: TextStyle(color: palette.inkMuted, fontSize: 12),
            ),
          )
        else
          ..._customDhikrs.map((dhikr) {
            final current = (dhikr['currentCount'] as num?)?.toInt() ?? 0;
            final target = (dhikr['targetCount'] as num?)?.toInt() ?? 33;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _customDhikrsSaving ? null : () => _incrementPersonalDhikr(dhikr),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.hairline),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dhikr['arabicText']?.toString() ?? '',
                                textDirection: TextDirection.rtl,
                                style: TextStyle(fontFamily: 'Amiri', color: palette.ink, fontSize: 20, height: 1.8, fontWeight: FontWeight.w700),
                              ),
                              if ((dhikr['sourceNote']?.toString() ?? '').isNotEmpty)
                                Text(dhikr['sourceNote'].toString(), style: TextStyle(color: palette.inkMuted, fontSize: 11)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$current / $target', style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900)),
                            IconButton(
                              tooltip: widget.isArabic ? 'حذف الذكر' : 'Delete dhikr',
                              onPressed: _customDhikrsSaving ? null : () => _deletePersonalDhikr(dhikr['id'].toString()),
                              icon: Icon(Icons.delete_outline_rounded, color: palette.inkMuted, size: 19),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        if (_showFavoritesOnly && filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              widget.isArabic ? 'لا توجد أذكار محفوظة في المفضلة بعد.' : 'No saved adhkar yet.',
              style: TextStyle(color: palette.inkMuted, fontSize: 12),
            ),
          ),
        const SizedBox(height: 14),

        // قائمة الأذكار الموثقة بتصميم سويسري صافي
        ...filtered.map(
          (dhikr) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SanctuaryCanvasBlock(
              palette: palette,
              elevated: true,
              hasSwissCarmineRule: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.isArabic ? dhikr.titleAr : dhikr.titleEn,
                          style: TextStyle(
                            color: palette.terracotta,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: widget.isArabic ? 'حفظ في المفضلة' : 'Save to favorites',
                        onPressed: _customDhikrsSaving ? null : () => _toggleDhikrBookmark(dhikr),
                        icon: Icon(
                          _favoriteDhikrIds.contains(dhikr.id) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                          size: 18,
                          color: _favoriteDhikrIds.contains(dhikr.id) ? palette.terracotta : palette.inkMuted,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => AndroidNativeBridge.shareLocalNoteOrFile(
                          title: dhikr.titleAr,
                          content: '${dhikr.arabicText}\n[${dhikr.sourceCitation}]',
                        ),
                        icon: Icon(Icons.ios_share_rounded, size: 18, color: palette.inkMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dhikr.arabicText,
                    style: TextStyle(color: palette.ink, fontSize: 19, height: 1.8),
                  ),
                  const SizedBox(height: 10),
                  SwissHairline(palette: palette),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dhikr.sourceCitation,
                        style: TextStyle(color: palette.inkSubtle, fontSize: 11.5),
                      ),
                      SanctuaryPill(palette: palette, label: '${dhikr.recommendedCount}x'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
