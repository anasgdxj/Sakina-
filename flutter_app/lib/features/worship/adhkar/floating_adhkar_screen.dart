import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../design/sakeenah_v4_tokens.dart';
import 'adhkar_screen.dart';

class FloatingAdhkarScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const FloatingAdhkarScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<FloatingAdhkarScreen> createState() => _FloatingAdhkarScreenState();
}

class _FloatingAdhkarScreenState extends State<FloatingAdhkarScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _styles = const [];
  Map<String, dynamic> _settings = <String, dynamic>{};
  Map<String, dynamic> _status = const {};
  Map<String, dynamic> _stats = const {};
  String _filter = 'all';
  String _query = '';
  bool _loading = true;
  bool _saving = false;
  String? _error;

  SakeenahV4Palette get _palette => widget.palette;
  bool get _isArabic => widget.isArabic;
  String _t(String ar, String en) => _isArabic ? ar : en;

  int _int(String key, int fallback) =>
      (_settings[key] as num?)?.round() ?? fallback;

  double _double(String key, double fallback) =>
      (_settings[key] as num?)?.toDouble() ?? fallback;

  bool _bool(String key, bool fallback) =>
      _settings[key] is bool ? _settings[key] as bool : fallback;

  int get _selectedStyleId => _int('selectedStyleId', 1);
  bool get _running => _status['running'] == true;
  bool get _permissionGranted => _status['permissionGranted'] == true;
  bool get _androidSupported => _styles.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _load();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() => _query = _searchController.text.trim().toLowerCase());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        AndroidNativeBridge.getFloatingAdhkarStyles(),
        AndroidNativeBridge.getFloatingAdhkarSettings(),
        AndroidNativeBridge.getFloatingAdhkarStatus(),
        AndroidNativeBridge.getFloatingAdhkarStats(),
      ]);
      if (!mounted) return;
      final loadedStyles = (values[0] as List<Map<String, dynamic>>).toList()
        ..sort((a, b) {
          final left = (a['id'] as num?)?.toInt() ?? 0;
          final right = (b['id'] as num?)?.toInt() ?? 0;
          return left.compareTo(right);
        });
      setState(() {
        _styles = loadedStyles;
        _settings = Map<String, dynamic>.from(values[1] as Map);
        _status = Map<String, dynamic>.from(values[2] as Map);
        _stats = Map<String, dynamic>.from(values[3] as Map);
        _loading = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message ?? _t('تعذّر تحميل إعدادات الذكر العائم.', 'Could not load floating dhikr settings.');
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

  Future<void> _save({
    int? selectedStyleId,
    double? opacity,
    double? fontSizeSp,
    int? autoDismissSeconds,
    int? repeatIntervalMinutes,
    bool? hapticEnabled,
    String? animationPreset,
    bool? passThroughEnabled,
    bool? autoSpeak,
    bool? quietHoursEnabled,
    int? quietHoursStartMinute,
    int? quietHoursEndMinute,
    bool? pauseGames,
    bool? pauseVideo,
    bool? pauseCamera,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final saved = await AndroidNativeBridge.updateFloatingAdhkarSettings(
        selectedStyleId: selectedStyleId,
        opacity: opacity,
        fontSizeSp: fontSizeSp,
        autoDismissSeconds: autoDismissSeconds,
        repeatIntervalMinutes: repeatIntervalMinutes,
        hapticEnabled: hapticEnabled,
        animationPreset: animationPreset,
        passThroughEnabled: passThroughEnabled,
        autoSpeak: autoSpeak,
        quietHoursEnabled: quietHoursEnabled,
        quietHoursStartMinute: quietHoursStartMinute,
        quietHoursEndMinute: quietHoursEndMinute,
        pauseGames: pauseGames,
        pauseVideo: pauseVideo,
        pauseCamera: pauseCamera,
      );
      if (!mounted) return;
      setState(() => _settings = <String, dynamic>{..._settings, ...saved});
    } on PlatformException catch (error) {
      if (!mounted) return;
      _message(error.message ?? _t('تعذّر حفظ الإعداد.', 'Could not save this setting.'));
    } on UnsupportedError {
      if (mounted) _message(_t('الأذكار العائمة متاحة على Android فقط.', 'Floating adhkar are available on Android only.'));
    } catch (_) {
      if (mounted) _message(_t('حدث خطأ أثناء الحفظ. حاول مجدداً.', 'A save error occurred. Please try again.'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _start() async {
    try {
      final result = await AndroidNativeBridge.startFloatingAdhkarOverlay();
      if (!mounted) return;
      if (result['status'] == 'permission_required') {
        _message(_t(
          'امنح سكينة إذن الظهور فوق التطبيقات، ثم ارجع واضغط تشغيل.',
          'Allow Sakeenah to display over other apps, then return and tap Start.',
        ));
      } else if (result['running'] == true || result['status'] == 'started') {
        _message(_t('بدأت الأذكار العائمة.', 'Floating adhkar started.'));
      } else {
        _message(_t('تعذّر تشغيل الأذكار العائمة.', 'Could not start floating adhkar.'));
      }
      await _refreshStatus();
    } on PlatformException catch (error) {
      if (mounted) _message(error.message ?? _t('تعذّر تشغيل الخدمة.', 'Could not start the service.'));
    } catch (_) {
      if (mounted) _message(_t('هذه الميزة تتطلب جهاز Android.', 'This feature requires an Android device.'));
    }
  }

  Future<void> _showNow() async {
    try {
      final result = await AndroidNativeBridge.showFloatingAdhkarNow();
      if (!mounted) return;
      if (result['status'] == 'permission_required') {
        _message(_t('امنح إذن الظهور فوق التطبيقات، ثم ارجع واضغط إظهار الآن.', 'Grant overlay permission, then return and tap Show now.'));
      } else if (result['status'] == 'shown') {
        _message(_t('ظهر ذكر جديد.', 'A new dhikr is on screen.'));
      }
      await _refreshStatus();
    } on PlatformException catch (error) {
      if (mounted) _message(error.message ?? _t('تعذّر إظهار ذكر جديد.', 'Could not show a new dhikr.'));
    } catch (_) {
      if (mounted) _message(_t('تعذّر إظهار ذكر جديد.', 'Could not show a new dhikr.'));
    }
  }

  Future<void> _stop() async {
    try {
      await AndroidNativeBridge.stopFloatingAdhkarOverlay();
      await _refreshStatus();
      if (mounted) _message(_t('تم إيقاف الأذكار العائمة.', 'Floating adhkar stopped.'));
    } catch (_) {
      if (mounted) _message(_t('تعذّر إيقاف الخدمة.', 'Could not stop the service.'));
    }
  }

  Future<void> _refreshStatus() async {
    final status = await AndroidNativeBridge.getFloatingAdhkarStatus();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _openUsageAccessSettings() async {
    try {
      final opened = await AndroidNativeBridge.openFloatingAdhkarUsageSettings();
      if (mounted && opened) {
        _message(_t(
          'فعّل «السماح بالوصول إلى سجل الاستخدام» لسكينة، ثم ارجع واضغط تحديث حالة الإذن.',
          'Enable Usage Access for Sakeenah, then return and refresh the permission status.',
        ));
      }
    } on PlatformException catch (error) {
      if (mounted) _message(error.message ?? _t('تعذّر فتح إعدادات إذن الاستخدام.', 'Could not open usage access settings.'));
    } catch (_) {
      if (mounted) _message(_t('إذن الاستخدام متاح على Android فقط.', 'Usage access is available on Android only.'));
    }
  }

  Future<void> _setPauseCategory(String key, bool enabled) async {
    switch (key) {
      case 'games':
        await _save(pauseGames: enabled);
        break;
      case 'video':
        await _save(pauseVideo: enabled);
        break;
      case 'camera':
        await _save(pauseCamera: enabled);
        break;
    }
    if (enabled && _status['usageAccessGranted'] != true) {
      await _openUsageAccessSettings();
    }
  }

  Future<void> _refreshStats() async {
    final stats = await AndroidNativeBridge.getFloatingAdhkarStats();
    if (mounted) setState(() => _stats = stats);
  }

  Future<void> _chooseTime(bool start) async {
    final key = start ? 'quietHoursStartMinute' : 'quietHoursEndMinute';
    final current = _int(key, start ? 23 * 60 : 6 * 60);
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start
          ? _t('بداية ساعات الهدوء', 'Quiet hours start')
          : _t('نهاية ساعات الهدوء', 'Quiet hours end'),
    );
    if (selected == null) return;
    final minute = selected.hour * 60 + selected.minute;
    await _save(
      quietHoursStartMinute: start ? minute : null,
      quietHoursEndMinute: start ? null : minute,
    );
  }

  Future<void> _exportSettings() async {
    final payload = <String, dynamic>{
      'schemaVersion': 1,
      'app': 'Sakeenah',
      'feature': 'floating_adhkar',
      'settings': _settings,
    };
    await Clipboard.setData(ClipboardData(
      text: const JsonEncoder.withIndent('  ').convert(payload),
    ));
    if (mounted) _message(_t('نُسخت إعدادات الأذكار بصيغة JSON.', 'Settings copied as JSON.'));
  }

  void _openLibrary({String category = 'ALL'}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SakeenahAdhkarScreen(
        palette: _palette,
        isArabic: _isArabic,
        initialCategory: category,
      ),
    ));
  }

  Future<void> _copySelectedStyle() async {
    final style = _styles.firstWhere(
      (item) => (item['id'] as num?)?.toInt() == _selectedStyleId,
      orElse: () => <String, dynamic>{},
    );
    await Clipboard.setData(ClipboardData(
      text: const JsonEncoder.withIndent('  ').convert(style),
    ));
    if (mounted) _message(_t('نُسخ النمط المحدد.', 'Selected style copied.'));
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<Map<String, dynamic>> get _visibleStyles {
    return _styles.where((style) {
      final id = (style['id'] as num?)?.toInt() ?? 0;
      final categoryMatches = switch (_filter) {
        'classic' => id >= 1 && id <= 15,
        'smart' => id >= 16 && id <= 25,
        'innovative' => id >= 26 && id <= 30,
        _ => true,
      };
      final haystack = [
        style['nameAr'],
        style['descriptionAr'],
        style['category'],
        style['position'],
      ].join(' ').toLowerCase();
      return categoryMatches && (_query.isEmpty || haystack.contains(_query));
    }).toList(growable: false);
  }

  String _timeLabel(String key, int fallback) {
    final value = _int(key, fallback);
    final hour = (value ~/ 60).toString().padLeft(2, '0');
    final minute = (value % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    if (_loading) {
      return Scaffold(
        backgroundColor: palette.canvas,
        body: Center(child: CircularProgressIndicator(color: palette.copper)),
      );
    }

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          color: palette.copper,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 22, 36),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _header(),
                    const SizedBox(height: 20),
                    if (_error != null) _errorBanner(),
                    if (!_androidSupported) _unsupportedBanner(),
                    _serviceCard(),
                    const SizedBox(height: 24),
                    _sectionTitle(_t('أنماط العرض', 'Display styles')),
                    const SizedBox(height: 10),
                    _stylePreview(),
                    const SizedBox(height: 15),
                    _styleFilters(),
                    const SizedBox(height: 11),
                    _styleSearch(),
                    const SizedBox(height: 10),
                    ..._visibleStyles.map(_styleRow),
                    if (_visibleStyles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        child: Center(
                          child: Text(
                            _t('لا توجد أنماط مطابقة.', 'No matching styles.'),
                            style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
                          ),
                        ),
                      ),
                    const SizedBox(height: 25),
                    _sectionTitle(_t('التخصيص', 'Customization')),
                    const SizedBox(height: 10),
                    _customizationPanel(),
                    const SizedBox(height: 25),
                    _sectionTitle(_t('التوقيت الذكي', 'Smart timing')),
                    const SizedBox(height: 10),
                    _schedulePanel(),
                    const SizedBox(height: 25),
                    _sectionTitle(_t('المكتبة والإحصائيات', 'Library and statistics')),
                    const SizedBox(height: 10),
                    _libraryPanel(),
                    const SizedBox(height: 10),
                    _statsPanel(),
                    const SizedBox(height: 20),
                    _privacyNote(),
                    const SizedBox(height: 18),
                    _exportButton(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final palette = _palette;
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(Icons.arrow_back_rounded, color: palette.ink),
          tooltip: _t('رجوع', 'Back'),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_t('الأذكار العائمة', 'Floating adhkar'), style: SakeenahV4Type.display(palette)),
              const SizedBox(height: 4),
              Text(
                _t('ذكرٌ حاضر فوق التطبيقات، بإيقاع تختاره أنت.', 'A quiet remembrance above your apps, at your pace.'),
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
              ),
            ],
          ),
        ),
        Icon(Icons.auto_awesome_rounded, color: palette.copper, size: 24),
      ],
    );
  }

  Widget _serviceCard() {
    final palette = _palette;
    final running = _running;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: running ? const Color(0xFF4D9E83) : palette.inkFaint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  running ? _t('الخدمة تعمل', 'Service is running') : _t('الخدمة متوقفة', 'Service is stopped'),
                  style: SakeenahV4Type.section(palette).copyWith(fontSize: 15),
                ),
              ),
              Text(
                _permissionGranted ? _t('الإذن متاح', 'Permission granted') : _t('الإذن مطلوب', 'Permission needed'),
                style: SakeenahV4Type.meta(palette).copyWith(
                  color: _permissionGranted ? const Color(0xFF4D9E83) : palette.copper,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _t(
              'تعمل الأذكار كخدمة Android ظاهرة بإشعار دائم، ويمكن إيقافها من هنا أو من الإشعار.',
              'The overlay runs as a visible Android foreground service with an ongoing notification. Stop it here or from that notification.',
            ),
            style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.6),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saving || !_androidSupported || running ? null : _start,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(_t('تشغيل', 'Start')),
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.copper,
                    foregroundColor: palette.canvas,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: running ? _stop : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: Text(_t('إيقاف', 'Stop')),
                  style: OutlinedButton.styleFrom(foregroundColor: palette.ink),
                ),
              ),
            ],
          ),
          if (running) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _showNow,
              icon: const Icon(Icons.bolt_rounded),
              label: Text(_t('إظهار الذكر الآن', 'Show dhikr now')),
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.copper,
                side: BorderSide(color: palette.copper.withValues(alpha: 0.6)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ],
          if (!_permissionGranted) ...[
            const SizedBox(height: 9),
            Text(
              _t(
                'عند التشغيل لأول مرة، سينقلك Android إلى صفحة إذن الظهور فوق التطبيقات. هذا الإذن مطلوب للميزة فقط.',
                'On first start, Android opens its display-over-other-apps permission page. This permission is required only for this feature.',
              ),
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stylePreview() {
    final palette = _palette;
    final style = _styles.firstWhere(
      (item) => (item['id'] as num?)?.toInt() == _selectedStyleId,
      orElse: () => _styles.isEmpty ? <String, dynamic>{} : _styles.first,
    );
    final name = style['nameAr']?.toString() ?? _t('الجزيرة العائمة', 'Floating island');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF11141A),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: palette.copper.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            _t('معاينة النمط المحدد', 'Selected style preview'),
            style: SakeenahV4Type.meta(palette).copyWith(color: const Color(0xFFB9B8B3)),
          ),
          const SizedBox(height: 17),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Container(
              key: ValueKey<int>(_selectedStyleId),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF262B32).withValues(alpha: _double('opacity', 0.92)),
                borderRadius: BorderRadius.circular(_selectedStyleId == 15 ? 28 : 18),
                border: Border.all(color: palette.copper.withValues(alpha: 0.65)),
                boxShadow: [
                  BoxShadow(
                    color: palette.copper.withValues(alpha: 0.12),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Text(
                'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFFF5E9D8).withValues(alpha: _double('opacity', 0.92)),
                  fontSize: _double('fontSizeSp', 15),
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: SakeenahV4Type.meta(palette).copyWith(color: const Color(0xFFD9A05B)),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: _copySelectedStyle,
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: Text(_t('نسخ النمط', 'Copy style')),
            style: TextButton.styleFrom(foregroundColor: palette.copper),
          ),
        ],
      ),
    );
  }

  Widget _styleFilters() {
    final palette = _palette;
    final options = <String, String>{
      'all': _t('الكل (30)', 'All (30)'),
      'classic': _t('كلاسيكية (15)', 'Classic (15)'),
      'smart': _t('ذكية (10)', 'Smart (10)'),
      'innovative': _t('ابتكارية (5)', 'Innovative (5)'),
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.entries.map((entry) {
          final selected = _filter == entry.key;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: ChoiceChip(
              label: Text(entry.value),
              selected: selected,
              onSelected: (_) => setState(() => _filter = entry.key),
              selectedColor: palette.copper.withValues(alpha: 0.18),
              backgroundColor: palette.surface,
              labelStyle: SakeenahV4Type.meta(palette).copyWith(
                color: selected ? palette.copper : palette.inkMuted,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              ),
              side: BorderSide(color: selected ? palette.copper : palette.line),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _styleSearch() {
    final palette = _palette;
    return TextField(
      controller: _searchController,
      textDirection: _isArabic ? TextDirection.rtl : TextDirection.ltr,
      decoration: InputDecoration(
        hintText: _t('ابحث عن نمط عرض…', 'Search display styles…'),
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: palette.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: palette.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: palette.line)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _styleRow(Map<String, dynamic> style) {
    final palette = _palette;
    final id = (style['id'] as num?)?.toInt() ?? 1;
    final selected = id == _selectedStyleId;
    final locked = id > 8;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: _saving ? null : () => _save(selectedStyleId: id),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: selected ? palette.copper.withValues(alpha: 0.10) : palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? palette.copper : palette.line),
          ),
          child: Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: locked ? const Color(0xFFD9A05B).withValues(alpha: 0.13) : palette.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  id.toString(),
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: locked ? palette.copper : palette.mineral,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      style['nameAr']?.toString() ?? _t('نمط عائم', 'Floating style'),
                      style: SakeenahV4Type.section(palette).copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      style['descriptionAr']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (locked)
                Text('PLUS', style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper, fontWeight: FontWeight.w800))
              else if (selected)
                Icon(Icons.check_circle_rounded, color: palette.copper, size: 19)
              else
                Icon(Icons.circle_outlined, color: palette.inkFaint, size: 19),
            ],
          ),
        ),
      ),
    );
  }

  Widget _customizationPanel() {
    final palette = _palette;
    final opacity = _double('opacity', 0.92);
    final size = _double('fontSizeSp', 15);
    final duration = _int('autoDismissSeconds', 6);
    final frequency = _int('repeatIntervalMinutes', 15);
    final animation = _settings['animationPreset']?.toString() ?? 'slide';
    return _panel(
      children: [
        _sliderSetting(
          title: _t('الشفافية', 'Opacity'),
          value: opacity.clamp(0.1, 1.0).toDouble(),
          min: 0.1,
          max: 1,
          divisions: 18,
          valueText: (opacity * 100).round().toString() + '%',
          onChanged: (value) => setState(() => _settings['opacity'] = value),
          onChangeEnd: (value) => _save(opacity: value),
        ),
        _separator(),
        _sliderSetting(
          title: _t('حجم الخط', 'Text size'),
          value: size.clamp(11, 22).toDouble(),
          min: 11,
          max: 22,
          divisions: 11,
          valueText: size.round().toString() + ' sp',
          onChanged: (value) => setState(() => _settings['fontSizeSp'] = value),
          onChangeEnd: (value) => _save(fontSizeSp: value),
        ),
        _separator(),
        _sliderSetting(
          title: _t('مدة بقاء الذكر', 'Display duration'),
          value: duration.toDouble().clamp(3, 15).toDouble(),
          min: 3,
          max: 15,
          divisions: 12,
          valueText: duration.toString() + ' ' + _t('ث', 's'),
          onChanged: (value) => setState(() => _settings['autoDismissSeconds'] = value.round()),
          onChangeEnd: (value) => _save(autoDismissSeconds: value.round()),
        ),
        _separator(),
        Row(
          children: [
            Expanded(
              child: Text(_t('معدل تكرار الظهور', 'Repeat interval'), style: SakeenahV4Type.body(palette)),
            ),
            DropdownButton<int>(
              value: const [5, 15, 30, 60].contains(frequency) ? frequency : 15,
              underline: const SizedBox.shrink(),
              dropdownColor: palette.surfaceRaised,
              style: SakeenahV4Type.body(palette),
              items: const [5, 15, 30, 60].map((minutes) => DropdownMenuItem<int>(
                value: minutes,
                child: Text(minutes.toString() + ' ' + 'min'),
              )).toList(),
              onChanged: (value) {
                if (value != null) _save(repeatIntervalMinutes: value);
              },
            ),
          ],
        ),
        _separator(),
        Row(
          children: [
            Expanded(child: Text(_t('حركة الدخول', 'Entry animation'), style: SakeenahV4Type.body(palette))),
            DropdownButton<String>(
              value: const ['fade', 'slide', 'bounce', 'glow'].contains(animation) ? animation : 'slide',
              underline: const SizedBox.shrink(),
              dropdownColor: palette.surfaceRaised,
              style: SakeenahV4Type.body(palette),
              items: [
                DropdownMenuItem(value: 'fade', child: Text(_t('تلاشٍ', 'Fade'))),
                DropdownMenuItem(value: 'slide', child: Text(_t('انزلاق', 'Slide'))),
                DropdownMenuItem(value: 'bounce', child: Text(_t('ارتداد', 'Bounce'))),
                DropdownMenuItem(value: 'glow', child: Text(_t('توهج', 'Glow'))),
              ],
              onChanged: (value) {
                if (value != null) _save(animationPreset: value);
              },
            ),
          ],
        ),
        _separator(),
        _toggleSetting(
          title: _t('الاهتزاز اللمسي', 'Haptic feedback'),
          subtitle: _t('نبضة خفيفة عند التفاعل مع الذكر.', 'A subtle pulse when interacting with the overlay.'),
          value: _bool('hapticEnabled', true),
          onChanged: (value) => _save(hapticEnabled: value),
        ),
        _separator(),
        _toggleSetting(
          title: _t('تمرير النقرات إلى التطبيق خلفه', 'Pass touches through'),
          subtitle: _t(
            'عند التفعيل يصبح العرض غير قابل للمس وتُخفض شفافيته إلى 80% كحد أقصى حتى يسمح Android بتمرير اللمس؛ استخدم إشعار الخدمة للإيقاف.',
            'When enabled, the overlay becomes non-interactive. Its opacity is capped at 80% for Android touch pass-through. Use the Android notification to stop the service.',
          ),
          value: _bool('passThroughEnabled', false),
          onChanged: (value) => _save(passThroughEnabled: value),
        ),
      ],
    );
  }

  Widget _schedulePanel() {
    final palette = _palette;
    final quietEnabled = _bool('quietHoursEnabled', false);
    final start = _timeLabel('quietHoursStartMinute', 23 * 60);
    final end = _timeLabel('quietHoursEndMinute', 6 * 60);
    return _panel(
      children: [
        _toggleSetting(
          title: _t('ساعات الهدوء', 'Quiet hours'),
          subtitle: _t('إيقاف الظهور التلقائي خلال وقت النوم أو الانشغال.', 'Pause automatic appearances during sleep or focus time.'),
          value: quietEnabled,
          onChanged: (value) => _save(quietHoursEnabled: value),
        ),
        if (quietEnabled) ...[
          _separator(),
          Row(
            children: [
              Expanded(child: _timeButton(_t('من', 'From'), start, () => _chooseTime(true))),
              const SizedBox(width: 10),
              Expanded(child: _timeButton(_t('إلى', 'To'), end, () => _chooseTime(false))),
            ],
          ),
        ],
        _separator(),
        _toggleSetting(
          title: _t('النطق الصوتي التلقائي', 'Automatic speech'),
          subtitle: _t(
            'ينطق Android الذكر بالعربية عند ظهوره إذا كان محرك النطق يدعم العربية.',
            'Android reads each displayed dhikr in Arabic when the speech engine supports it.',
          ),
          value: _bool('autoSpeak', false),
          onChanged: (value) => _save(autoSpeak: value),
        ),
        _separator(),
        _separator(),
        _toggleSetting(
          title: _t('إيقاف داخل الألعاب', 'Pause inside games'),
          subtitle: _t('يوقف الذكر تلقائياً أثناء فتح لعبة معروفة أو مصنّفة كلعبة في Android.', 'Pauses the overlay while a recognized or Android game-category app is in front.'),
          value: _bool('pauseGames', false),
          onChanged: (value) => _setPauseCategory('games', value),
        ),
        _separator(),
        _toggleSetting(
          title: _t('إيقاف داخل YouTube والفيديو', 'Pause in YouTube and video apps'),
          subtitle: _t('يشمل تطبيقات الفيديو الشائعة ومشغلات الفيديو المعروفة.', 'Covers common video apps and known video players.'),
          value: _bool('pauseVideo', false),
          onChanged: (value) => _setPauseCategory('video', value),
        ),
        _separator(),
        _toggleSetting(
          title: _t('إيقاف عند فتح الكاميرا', 'Pause when camera opens'),
          subtitle: _t('يخفي الذكر أثناء استخدام تطبيق الكاميرا.', 'Hides the overlay while using a camera app.'),
          value: _bool('pauseCamera', false),
          onChanged: (value) => _setPauseCategory('camera', value),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                _status['usageAccessGranted'] == true
                    ? _t('إذن الاستخدام مفعّل', 'Usage access is enabled')
                    : _t('إذن الاستخدام غير مفعّل', 'Usage access is not enabled'),
                style: SakeenahV4Type.meta(palette).copyWith(
                  color: _status['usageAccessGranted'] == true ? const Color(0xFF4D9E83) : palette.copper,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _refreshStatus,
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: Text(_t('تحديث', 'Refresh')),
            ),
          ],
        ),
        OutlinedButton.icon(
          onPressed: _openUsageAccessSettings,
          icon: const Icon(Icons.open_in_new_rounded, size: 16),
          label: Text(_t('فتح إعدادات إذن الاستخدام', 'Open Usage Access settings')),
          style: OutlinedButton.styleFrom(
            foregroundColor: palette.ink,
            side: BorderSide(color: palette.line),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _t(
            'تستخدم سكينة اسم التطبيق الأمامي فقط لمقارنته بالفئات المحددة. لا تقرأ محتوى الشاشة أو الرسائل أو سجل التصفح. هذا إذن خاص اختياري من Android، ويعمل الإيقاف التلقائي عند منحه فقط.',
            'Sakeenah reads only the foreground app package name to compare it with the selected categories. It does not read screen content, messages or browsing history. This optional Android special access is required for automatic pausing.',
          ),
          style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.55),
        ),
      ],
    );
  }

  Widget _libraryPanel() {
    final palette = _palette;
    return _panel(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('مكتبة الأذكار', 'Dhikr library'), style: SakeenahV4Type.section(palette)),
                  const SizedBox(height: 4),
                  Text(
                    _t(
                      'تستخدم الخدمة المكتبة الموثقة وتضيف أذكارك الشخصية إلى التناوب تلقائياً بعد حفظها.',
                      'The service uses the curated library and automatically adds your saved personal adhkar to its rotation.',
                    ),
                    style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.5),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: _openLibrary,
                  icon: Icon(Icons.arrow_forward_rounded, color: palette.copper),
                  tooltip: _t('فتح المكتبة', 'Open library'),
                ),
                TextButton(
                  onPressed: () => _openLibrary(category: 'PRAYER'),
                  child: Text(_t('بعد الصلاة', 'After prayer')),
                ),
                TextButton.icon(
                  onPressed: _openLibrary,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(_t('إضافة ذكر خاص', 'Add personal dhikr')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _statsPanel() {
    final palette = _palette;
    final daily = (_stats['dailyCount'] as num?)?.toInt() ?? 0;
    final total = (_stats['lifetimeTotal'] as num?)?.toInt() ?? 0;
    final streak = (_stats['streakDays'] as num?)?.toInt() ?? 0;
    final goal = (_stats['dailyGoal'] as num?)?.toInt() ?? 100;
    final progress = goal > 0 ? (daily / goal).clamp(0.0, 1.0).toDouble() : 0.0;
    return _panel(
      children: [
        Row(
          children: [
            Expanded(child: _statValue(_t('اليوم', 'Today'), daily.toString())),
            Expanded(child: _statValue(_t('الإجمالي', 'Total'), total.toString())),
            Expanded(child: _statValue(_t('السلسلة', 'Streak'), streak.toString() + ' ' + _t('يوم', 'days'))),
          ],
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(child: Text(_t('هدف اليوم', 'Daily goal'), style: SakeenahV4Type.meta(palette))),
            Text(
              daily.toString() + ' / ' + goal.toString(),
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor: palette.line,
            color: palette.copper,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _badge(_t('البداية الطيبة', 'Good start'), total >= 10, '10'),
            _badge(_t('اللسان الذاكر', 'Remembrance'), total >= 50, '50'),
            _badge(_t('إنجاز اليوم', 'Daily milestone'), daily >= goal, goal.toString()),
          ],
        ),
        Align(
          alignment: _isArabic ? Alignment.centerLeft : Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _refreshStats,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(_t('تحديث الإحصائيات', 'Refresh statistics')),
          ),
        ),
      ],
    );
  }

  Widget _privacyNote() {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.line),
      ),
      child: Text(
        _t(
          'لا يطلب هذا الجزء إذن إمكانية الوصول أو قراءة محتوى التطبيقات. إذن الظهور فوق التطبيقات لا يُستخدم إلا لعرض الذكر العائم.',
          'This feature does not request Accessibility access or read other apps’ content. Overlay permission is used only to display the floating remembrance.',
        ),
        style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.6),
      ),
    );
  }

  Widget _exportButton() {
    final palette = _palette;
    return OutlinedButton.icon(
      onPressed: _exportSettings,
      icon: const Icon(Icons.content_copy_rounded, size: 17),
      label: Text(_t('نسخ الإعدادات بصيغة JSON', 'Copy settings as JSON')),
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.ink,
        side: BorderSide(color: palette.line),
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  Widget _panel({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _sliderSetting({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String valueText,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    final palette = _palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: SakeenahV4Type.body(palette))),
            Text(valueText, style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper, fontWeight: FontWeight.w800)),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: palette.copper,
          inactiveColor: palette.line,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }

  Widget _toggleSetting({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = _palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SakeenahV4Type.body(palette)),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: palette.inkMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch.adaptive(
            value: value,
            activeThumbColor: palette.copper,
            onChanged: _saving ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget _timeButton(String label, String time, VoidCallback onPressed) {
    final palette = _palette;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.ink,
        side: BorderSide(color: palette.line),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(label + '  ' + time, style: SakeenahV4Type.body(palette)),
    );
  }

  Widget _statValue(String label, String value) {
    final palette = _palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: SakeenahV4Type.section(palette).copyWith(fontSize: 18, color: palette.copper)),
        const SizedBox(height: 4),
        Text(label, style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted)),
      ],
    );
  }

  Widget _badge(String label, bool unlocked, String target) {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: unlocked ? palette.copper.withValues(alpha: 0.12) : palette.surfaceRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: unlocked ? palette.copper.withValues(alpha: 0.55) : palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            unlocked ? Icons.verified_rounded : Icons.lock_outline_rounded,
            color: unlocked ? palette.copper : palette.inkFaint,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            label + ' · ' + target,
            style: SakeenahV4Type.meta(palette).copyWith(color: unlocked ? palette.ink : palette.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: SakeenahV4Type.section(_palette).copyWith(fontSize: 17),
  );

  Widget _separator() => Divider(height: 19, color: _palette.line);

  Widget _errorBanner() => Container(
    padding: const EdgeInsets.all(12),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: _palette.negative.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _palette.negative.withValues(alpha: 0.25)),
    ),
    child: Text(_error!, style: SakeenahV4Type.meta(_palette).copyWith(color: _palette.negative)),
  );

  Widget _unsupportedBanner() => Container(
    padding: const EdgeInsets.all(13),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: _palette.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _palette.line),
    ),
    child: Text(
      _t(
        'خدمة الأذكار العائمة تتطلب Android. على المنصات الأخرى تبقى مكتبة الأذكار والعداد متاحين.',
        'The floating overlay requires Android. The adhkar library and counter remain available on other platforms.',
      ),
      style: SakeenahV4Type.meta(_palette).copyWith(color: _palette.inkMuted),
    ),
  );
}
