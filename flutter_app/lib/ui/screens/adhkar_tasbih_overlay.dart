part of 'adhkar_tasbih_screen.dart';

extension _AdhkarTasbihOverlayActions on _AdhkarTasbihScreenState {
  Future<void> _loadFloatingAdhkar() async {
    try {
      final values = await Future.wait([
        AndroidNativeBridge.getFloatingAdhkarSettings(),
        AndroidNativeBridge.getFloatingAdhkarStyles(),
        AndroidNativeBridge.getFloatingAdhkarStatus(),
      ]);
      if (!mounted) return;
      final settings = Map<String, dynamic>.from(values[0] as Map);
      final styles = (values[1] as List<Map<String, dynamic>>);
      final status = Map<String, dynamic>.from(values[2] as Map);
      var plusActive = false;
      try {
        final overview = await AndroidNativeBridge.getAnasqorPlusOverview();
        final membershipJson = overview['membershipJson'];
        if (membershipJson is String && membershipJson.isNotEmpty) {
          final root = jsonDecode(membershipJson);
          if (root is Map) {
            final membership = root['membership'];
            plusActive = membership is Map && membership['isPlus'] == true;
          }
        }
      } catch (_) {
        // Premium styles remain locked if membership cannot be verified.
      }
      _updateTasbihState(() {
        _overlaySettings = settings;
        _overlayStyles = styles;
        _overlayRunning = status['running'] == true;
        _overlayPermissionGranted = status['permissionGranted'] == true;
        _overlayPlusActive = plusActive;
        _overlaySettingsLoading = false;
      });
    } catch (_) {
      if (mounted) _updateTasbihState(() => _overlaySettingsLoading = false);
    }
  }

  Future<void> _saveFloatingAdhkarSettings({
    int? selectedStyleId,
    double? opacity,
    double? fontSizeSp,
    int? autoDismissSeconds,
    int? repeatIntervalSeconds,
    bool? hapticEnabled,
  }) async {
    _updateTasbihState(() {
      _overlaySettings = {
        ..._overlaySettings,
        if (selectedStyleId != null) 'selectedStyleId': selectedStyleId,
        if (opacity != null) 'opacity': opacity,
        if (fontSizeSp != null) 'fontSizeSp': fontSizeSp,
        if (autoDismissSeconds != null) 'autoDismissSeconds': autoDismissSeconds,
        if (repeatIntervalSeconds != null) 'repeatIntervalSeconds': repeatIntervalSeconds,
        if (hapticEnabled != null) 'hapticEnabled': hapticEnabled,
      };
      _overlaySettingsSaving = true;
    });
    try {
      final saved = await AndroidNativeBridge.updateFloatingAdhkarSettings(
        selectedStyleId: selectedStyleId,
        opacity: opacity,
        fontSizeSp: fontSizeSp,
        autoDismissSeconds: autoDismissSeconds,
        repeatIntervalSeconds: repeatIntervalSeconds,
        hapticEnabled: hapticEnabled,
      );
      if (mounted) _updateTasbihState(() => _overlaySettings = saved);
    } catch (error) {
      if (error is PlatformException && error.code == 'PLUS_REQUIRED') {
        _showMessage(widget.isArabic
            ? 'هذا النمط متاح ضمن عضوية ANASQOR Plus فقط.'
            : 'This style is available with ANASQOR Plus.');
      } else {
        _showMessage(widget.isArabic ? 'تعذّر حفظ إعدادات الجزيرة العائمة.' : 'Could not save floating overlay settings.');
      }
      await _loadFloatingAdhkar();
    } finally {
      if (mounted) _updateTasbihState(() => _overlaySettingsSaving = false);
    }
  }

  Future<void> _startFloatingAdhkar() async {
    try {
      final result = await AndroidNativeBridge.startFloatingAdhkarOverlay();
      final status = await AndroidNativeBridge.getFloatingAdhkarStatus();
      if (!mounted) return;
      _updateTasbihState(() {
        _overlayRunning = status['running'] == true || result['running'] == true;
        _overlayPermissionGranted = status['permissionGranted'] == true;
      });
      if (result['status'] == 'permission_required') {
        _showMessage(widget.isArabic
            ? 'امنح سكينة صلاحية الظهور فوق التطبيقات، ثم اضغط تشغيل مرة أخرى.'
            : 'Allow display-over-other-apps access, then tap Start again.');
      } else if (result['status'] == 'started') {
        _showMessage(widget.isArabic ? 'بدأت الجزيرة العائمة.' : 'Floating adhkar started.');
      }
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تشغيل الجزيرة العائمة.' : 'Could not start floating adhkar.');
    }
  }

  Future<void> _stopFloatingAdhkar() async {
    try {
      await AndroidNativeBridge.stopFloatingAdhkarOverlay();
      final status = await AndroidNativeBridge.getFloatingAdhkarStatus();
      if (mounted) _updateTasbihState(() {
        _overlayRunning = status['running'] == true;
        _overlayPermissionGranted = status['permissionGranted'] == true;
      });
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر إيقاف الجزيرة العائمة.' : 'Could not stop floating adhkar.');
    }
  }

  Future<void> _chooseFloatingAdhkarStyle(
    SakeenahSanctuaryPalette palette,
    int currentStyleId,
  ) async {
    final searchController = TextEditingController();
    int? selectedStyleId;
    try {
      selectedStyleId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final query = searchController.text.trim().toLowerCase();
          final visibleStyles = _overlayStyles.where((style) {
            final id = (style['id'] as num?)?.toInt() ?? 1;
            final name = style['nameAr']?.toString() ?? '';
            final category = style['category']?.toString() ?? '';
            return query.isEmpty ||
                '$id $name $category'.toLowerCase().contains(query);
          }).toList(growable: false);
          return SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.78,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.isArabic ? 'اختر نمط الجزيرة' : 'Choose an overlay style',
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: Icon(Icons.close_rounded, color: palette.inkMuted),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: searchController,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: widget.isArabic ? 'ابحث باسم النمط أو فئته' : 'Search styles or categories',
                      filled: true,
                      fillColor: palette.surfaceMuted,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: palette.hairline),
                      ),
                    ),
                    style: TextStyle(color: palette.ink),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: visibleStyles.isEmpty
                      ? Center(
                          child: Text(
                            widget.isArabic ? 'لا توجد أنماط مطابقة.' : 'No matching styles.',
                            style: TextStyle(color: palette.inkMuted),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                          itemCount: visibleStyles.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: palette.hairline,
                          ),
                          itemBuilder: (context, index) {
                            final style = visibleStyles[index];
                            final id = (style['id'] as num?)?.toInt() ?? 1;
                            final name = style['nameAr']?.toString() ??
                                (widget.isArabic ? 'نمط $id' : 'Style $id');
                            final category = style['category']?.toString() ?? '';
                            final allowed = id <= 8 || _overlayPlusActive;
                            final selected = id == currentStyleId;
                            return ListTile(
                              enabled: allowed,
                              onTap: allowed
                                  ? () => Navigator.pop(sheetContext, id)
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              leading: CircleAvatar(
                                radius: 17,
                                backgroundColor: selected
                                    ? palette.celestialSoft
                                    : palette.surfaceMuted,
                                child: Text(
                                  '$id',
                                  style: TextStyle(
                                    color: palette.ink,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              title: Text(
                                name,
                                maxLines: 2,
                                softWrap: true,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  color: allowed ? palette.ink : palette.inkSubtle,
                                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                allowed
                                    ? category
                                    : (widget.isArabic ? 'متاح ضمن ANASQOR Plus' : 'ANASQOR Plus required'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: palette.inkMuted, fontSize: 11),
                              ),
                              trailing: selected
                                  ? Icon(Icons.check_circle_rounded, color: palette.terracotta)
                                  : !allowed
                                      ? Icon(Icons.lock_outline_rounded, color: palette.inkSubtle, size: 18)
                                      : Icon(Icons.chevron_right_rounded, color: palette.inkSubtle),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
    } finally {
      searchController.dispose();
    }
    if (!mounted) return;
    if (selectedStyleId != null && selectedStyleId != currentStyleId) {
      await _saveFloatingAdhkarSettings(selectedStyleId: selectedStyleId);
    }
  }

  Widget _floatingAdhkarPanel(SakeenahSanctuaryPalette palette) {
    final selectedStyleId = (_overlaySettings['selectedStyleId'] as num?)?.toInt() ?? 1;
    final opacity = (_overlaySettings['opacity'] as num?)?.toDouble() ?? 0.92;
    final fontSizeSp = (_overlaySettings['fontSizeSp'] as num?)?.toDouble() ?? 15.0;
    final duration = (_overlaySettings['autoDismissSeconds'] as num?)?.toInt() ?? 6;
    final interval = (_overlaySettings['repeatIntervalSeconds'] as num?)?.toInt() ?? 30;
    final haptic = _overlaySettings['hapticEnabled'] == true;
    final selectedStyle = _overlayStyles.where((style) => (style['id'] as num?)?.toInt() == selectedStyleId);
    final selectedStyleName = selectedStyle.isEmpty
        ? (widget.isArabic ? 'النمط الافتراضي' : 'Default style')
        : selectedStyle.first['nameAr']?.toString() ?? '';
    final disabled = _overlaySettingsSaving || _overlaySettingsLoading;

    Widget sliderRow({
      required String label,
      required String valueLabel,
      required double value,
      required double min,
      required double max,
      required int divisions,
      required ValueChanged<double> onChanged,
      required ValueChanged<double> onChangeEnd,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(color: palette.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
              Text(valueLabel, style: TextStyle(color: palette.terracotta, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: disabled ? null : onChanged,
            onChangeEnd: disabled ? null : onChangeEnd,
            activeColor: palette.celestial,
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.hairline),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.isArabic ? 'الجزيرة العائمة للأذكار' : 'Floating adhkar island',
                  style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _overlayRunning ? palette.celestial.withValues(alpha: 0.16) : palette.hairline.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _overlayRunning
                      ? (widget.isArabic ? 'تعمل' : 'Running')
                      : (widget.isArabic ? 'متوقفة' : 'Stopped'),
                  style: TextStyle(color: palette.ink, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            widget.isArabic
                ? 'اختر من 30 نمطاً واضبط الشفافية والخط ووقت الظهور والفاصل.'
                : 'Choose from 30 styles and tune opacity, text size and timing.',
            style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.5),
          ),
          if (!_overlayPlusActive)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                widget.isArabic
                    ? 'الأنماط 9–30 تتطلب عضوية ANASQOR Plus وحساباً موثقاً.'
                    : 'Styles 9–30 require a verified ANASQOR Plus membership.',
                style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
              ),
            ),
          const SizedBox(height: 12),
          if (_overlaySettingsLoading)
            const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
          else if (_overlayStyles.isEmpty)
            Text(
              widget.isArabic ? 'الجزيرة العائمة متاحة على أندرويد فقط.' : 'Floating adhkar is available on Android only.',
              style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
            )
          else ...[
            OutlinedButton(
              onPressed: disabled
                  ? null
                  : () => _chooseFloatingAdhkarStyle(palette, selectedStyleId),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 10),
                side: BorderSide(color: palette.hairline),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Row(
                children: [
                  Icon(Icons.palette_outlined, color: palette.terracotta, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.isArabic ? 'النمط الحالي' : 'Current style',
                          style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$selectedStyleId · $selectedStyleName',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: palette.ink, fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.expand_more_rounded, color: palette.inkMuted),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 8),
                leading: Icon(Icons.tune_rounded, color: palette.terracotta),
                title: Text(
                  widget.isArabic ? 'إعدادات المظهر والتوقيت' : 'Appearance & timing',
                  style: TextStyle(color: palette.ink, fontSize: 13, fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  widget.isArabic ? 'الشفافية والخط ومدة العرض والفاصل' : 'Opacity, font size and timing',
                  style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
                ),
                children: [
                              sliderRow(
                                label: widget.isArabic ? 'الشفافية' : 'Opacity',
                                valueLabel: '${(opacity * 100).round()}%',
                                value: opacity,
                                min: 0.45,
                                max: 1,
                                divisions: 11,
                                onChanged: (value) => _updateTasbihState(() => _overlaySettings['opacity'] = value),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(opacity: value),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'حجم الخط' : 'Font size',
                                valueLabel: '${fontSizeSp.round()} sp',
                                value: fontSizeSp,
                                min: 12,
                                max: 22,
                                divisions: 10,
                                onChanged: (value) => _updateTasbihState(() => _overlaySettings['fontSizeSp'] = value),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(fontSizeSp: value),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'مدة ظهور الذكر' : 'Display duration',
                                valueLabel: widget.isArabic ? '$duration ثوانٍ' : '${duration}s',
                                value: duration.toDouble(),
                                min: 4,
                                max: 10,
                                divisions: 6,
                                onChanged: (value) => _updateTasbihState(() => _overlaySettings['autoDismissSeconds'] = value.round()),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(autoDismissSeconds: value.round()),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'الفاصل بين الأذكار' : 'Repeat interval',
                                valueLabel: widget.isArabic ? '$interval ثانية' : '${interval}s',
                                value: interval.toDouble(),
                                min: 15,
                                max: 120,
                                divisions: 7,
                                onChanged: (value) => _updateTasbihState(() => _overlaySettings['repeatIntervalSeconds'] = value.round()),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(repeatIntervalSeconds: value.round()),
                              ),
                              Material(
                                color: palette.surface,
                                borderRadius: BorderRadius.circular(12),
                                child: SwitchListTile.adaptive(
                                  contentPadding: EdgeInsets.zero,
                                  value: haptic,
                                  onChanged: disabled ? null : (value) => _saveFloatingAdhkarSettings(hapticEnabled: value),
                                  title: Text(widget.isArabic ? 'الاهتزاز اللمسي' : 'Haptic feedback', style: TextStyle(color: palette.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
                                  activeColor: palette.celestial,
                                ),
                              )
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: disabled || _overlayRunning ? null : _startFloatingAdhkar,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(widget.isArabic ? 'تشغيل' : 'Start'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: disabled || !_overlayRunning ? null : _stopFloatingAdhkar,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(widget.isArabic ? 'إيقاف' : 'Stop'),
                  ),
                ),
              ],
            ),
            if (!_overlayPermissionGranted)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  widget.isArabic ? 'سيطلب أندرويد صلاحية الظهور فوق التطبيقات عند التشغيل الأول.' : 'Android will request display-over-other-apps access on first start.',
                  style: TextStyle(color: palette.inkMuted, fontSize: 10.5),
                ),
              ),
          ],
        ],
      ),
    );
  }


}
