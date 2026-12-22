import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/dhikr_sphere.dart';

class AdhkarTasbihScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int tasbihCount;
  final bool smartHapticsEnabled;
  final VoidCallback onIncrementTasbih;
  final VoidCallback onResetTasbih;

  const AdhkarTasbihScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.tasbihCount,
    required this.smartHapticsEnabled,
    required this.onIncrementTasbih,
    required this.onResetTasbih,
  });

  @override
  State<AdhkarTasbihScreen> createState() => _AdhkarTasbihScreenState();
}

class _AdhkarTasbihScreenState extends State<AdhkarTasbihScreen> {
  String _selectedCategory = 'ALL';
  int _target = 33;
  int _rippleSeed = 0;
  bool _customDhikrsLoading = true;
  bool _customDhikrsSaving = false;
  bool _showFavoritesOnly = false;
  List<Map<String, dynamic>> _customDhikrs = const [];
  List<Map<String, dynamic>> _dhikrBookmarks = const [];
  bool _overlaySettingsLoading = true;
  bool _overlaySettingsSaving = false;
  bool _overlayRunning = false;
  bool _overlayPermissionGranted = false;
  bool _overlayPlusActive = false;
  List<Map<String, dynamic>> _overlayStyles = const [];
  Map<String, dynamic> _overlaySettings = <String, dynamic>{
    'selectedStyleId': 1,
    'opacity': 0.92,
    'fontSizeSp': 15.0,
    'autoDismissSeconds': 6,
    'repeatIntervalSeconds': 30,
    'hapticEnabled': true,
  };

  @override
  void initState() {
    super.initState();
    _loadPersonalDhikrs();
    _loadDhikrBookmarks();
    _loadFloatingAdhkar();
  }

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
      setState(() {
        _overlaySettings = settings;
        _overlayStyles = styles;
        _overlayRunning = status['running'] == true;
        _overlayPermissionGranted = status['permissionGranted'] == true;
        _overlayPlusActive = plusActive;
        _overlaySettingsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _overlaySettingsLoading = false);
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
    setState(() {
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
      if (mounted) setState(() => _overlaySettings = saved);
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
      if (mounted) setState(() => _overlaySettingsSaving = false);
    }
  }

  Future<void> _startFloatingAdhkar() async {
    try {
      final result = await AndroidNativeBridge.startFloatingAdhkarOverlay();
      final status = await AndroidNativeBridge.getFloatingAdhkarStatus();
      if (!mounted) return;
      setState(() {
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
      if (mounted) setState(() {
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
                                onChanged: (value) => setState(() => _overlaySettings['opacity'] = value),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(opacity: value),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'حجم الخط' : 'Font size',
                                valueLabel: '${fontSizeSp.round()} sp',
                                value: fontSizeSp,
                                min: 12,
                                max: 22,
                                divisions: 10,
                                onChanged: (value) => setState(() => _overlaySettings['fontSizeSp'] = value),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(fontSizeSp: value),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'مدة ظهور الذكر' : 'Display duration',
                                valueLabel: widget.isArabic ? '$duration ثوانٍ' : '${duration}s',
                                value: duration.toDouble(),
                                min: 4,
                                max: 10,
                                divisions: 6,
                                onChanged: (value) => setState(() => _overlaySettings['autoDismissSeconds'] = value.round()),
                                onChangeEnd: (value) => _saveFloatingAdhkarSettings(autoDismissSeconds: value.round()),
                              ),
                              sliderRow(
                                label: widget.isArabic ? 'الفاصل بين الأذكار' : 'Repeat interval',
                                valueLabel: widget.isArabic ? '$interval ثانية' : '${interval}s',
                                value: interval.toDouble(),
                                min: 15,
                                max: 120,
                                divisions: 7,
                                onChanged: (value) => setState(() => _overlaySettings['repeatIntervalSeconds'] = value.round()),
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

  Future<void> _loadPersonalDhikrs() async {
    try {
      final rows = await AndroidNativeBridge.getCustomDhikrs();
      if (!mounted) return;
      setState(() {
        _customDhikrs = rows;
        _customDhikrsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _customDhikrsLoading = false);
    }
  }

  Future<void> _loadDhikrBookmarks() async {
    try {
      final rows = await AndroidNativeBridge.getDhikrBookmarks();
      if (!mounted) return;
      setState(() => _dhikrBookmarks = rows);
    } catch (_) {}
  }

  Set<String> get _favoriteDhikrIds => _dhikrBookmarks
      .map((item) => item['referenceId']?.toString() ?? '')
      .where((id) => id.isNotEmpty)
      .toSet();

  Future<void> _openAddCustomDhikrDialog() async {
    final textController = TextEditingController();
    final sourceController = TextEditingController();
    final targetController = TextEditingController(text: '33');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'إضافة ذكر شخصي' : 'Add a personal dhikr'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                maxLength: 400,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'نص الذكر' : 'Dhikr text',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sourceController,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'ملاحظة أو مصدر (اختياري)' : 'Note or source (optional)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'الهدف' : 'Target',
                  helperText: widget.isArabic ? 'من 1 إلى 10000' : 'From 1 to 10,000',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(widget.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(widget.isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    final text = textController.text.trim();
    final source = sourceController.text.trim();
    final target = int.tryParse(targetController.text.trim());
    textController.dispose();
    sourceController.dispose();
    targetController.dispose();
    if (confirmed != true) return;
    if (text.isEmpty || text.length > 400 || source.length > 200 || target == null || target < 1 || target > 10000) {
      _showMessage(widget.isArabic ? 'تحقق من النص والهدف (1–10000).' : 'Check the text and target (1–10,000).');
      return;
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.addCustomDhikr(
        arabicText: text,
        sourceNote: source,
        targetCount: target,
      );
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حفظ الذكر الشخصي.' : 'Could not save this personal dhikr.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _incrementPersonalDhikr(Map<String, dynamic> dhikr) async {
    if (_customDhikrsSaving) return;
    final current = (dhikr['currentCount'] as num?)?.toInt() ?? 0;
    final target = (dhikr['targetCount'] as num?)?.toInt() ?? 33;
    if (widget.smartHapticsEnabled) {
      unawaited(_triggerHaptic((current + 1) % target == 0 ? 'TARGET_COMPLETED' : 'SINGLE_TICK'));
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.incrementCustomDhikr(dhikr['id'].toString());
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث عدّاد الذكر.' : 'Could not update this dhikr counter.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _deletePersonalDhikr(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'حذف الذكر؟' : 'Delete this dhikr?'),
        content: Text(widget.isArabic ? 'سيُحذف الذكر وعدّاده من هذا الجهاز.' : 'This dhikr and its counter will be deleted from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(widget.isArabic ? 'إلغاء' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(widget.isArabic ? 'حذف' : 'Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.deleteCustomDhikr(id);
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حذف الذكر.' : 'Could not delete this dhikr.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _toggleDhikrBookmark(OfflineDhikr dhikr) async {
    if (_customDhikrsSaving) return;
    Map<String, dynamic>? existing;
    for (final item in _dhikrBookmarks) {
      if (item['referenceId']?.toString() == dhikr.id) {
        existing = item;
        break;
      }
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = existing == null
          ? await AndroidNativeBridge.addDhikrBookmark(
              referenceId: dhikr.id,
              title: dhikr.titleAr,
              subtitle: dhikr.arabicText,
            )
          : await AndroidNativeBridge.deleteDhikrBookmark(existing['id'].toString());
      if (mounted) setState(() => _dhikrBookmarks = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث المفضلة.' : 'Could not update saved adhkar.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleTasbihTap() {
    if (widget.smartHapticsEnabled) {
      final nextCount = widget.tasbihCount + 1;
      final kind = nextCount % _target == 0
          ? 'TARGET_COMPLETED'
          : nextCount % 33 == 0
              ? 'MILESTONE_33'
              : 'SINGLE_TICK';
      unawaited(_triggerHaptic(kind));
    }
    setState(() => _rippleSeed++);
    widget.onIncrementTasbih();
  }

  Future<void> _triggerHaptic(String kind) async {
    try {
      final handled = await AndroidNativeBridge.triggerTasbihHapticPulse(kind);
      if (!handled) await HapticFeedback.lightImpact();
    } catch (_) {
      await HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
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
        MediaQuery.viewPaddingOf(context).bottom + 144,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic ? 'المس اللوحة للتسبيح' : 'Tap surface to count',
                      accentCarmine: true,
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            const targets = [33, 99, 100];
                            setState(() => _target = targets[(targets.indexOf(_target) + 1) % targets.length]);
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
                    ),
                  ],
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
                      color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  onSelected: (_) => setState(() {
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
                                style: TextStyle(color: palette.ink, fontSize: 18, height: 1.7, fontWeight: FontWeight.w700),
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
