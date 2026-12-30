import 'dart:async';

import 'package:flutter/material.dart';

import '../../../design/sakeenah_v4_tokens.dart';
import 'data/prayer_calculation_service.dart';
import 'data/prayer_location_service.dart';
import 'data/prayer_models.dart';
import 'data/prayer_notification_service.dart';
import 'data/prayer_preferences_store.dart';
import 'qibla_compass_screen.dart';

class PrayerTimesScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final PrayerPreferencesStore? preferencesStore;
  final PrayerCalculationService? calculationService;
  final PrayerLocationService? locationService;
  final PrayerNotificationService? notificationService;

  const PrayerTimesScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.preferencesStore,
    this.calculationService,
    this.locationService,
    this.notificationService,
  });

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  late final PrayerPreferencesStore _preferencesStore;
  late final PrayerCalculationService _calculationService;
  late final PrayerLocationService _locationService;
  late final PrayerNotificationService _notificationService;

  PrayerSettings _settings = PrayerSettings.initial;
  PrayerDaySchedule? _today;
  NextPrayerEvent? _nextPrayer;
  Timer? _clockTimer;
  bool _loading = true;
  bool _locationBusy = false;
  bool _saving = false;
  bool _notificationBusy = false;
  String? _error;
  String? _notice;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    _preferencesStore = widget.preferencesStore ?? PrayerPreferencesStore();
    _calculationService = widget.calculationService ?? PrayerCalculationService();
    _locationService = widget.locationService ?? PrayerLocationService();
    _notificationService = widget.notificationService ?? PrayerNotificationService();
    _load();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = _nextPrayer;
      if (next != null && !next.time.isAfter(DateTime.now().toUtc())) {
        unawaited(_refreshSchedule());
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final settings = await _preferencesStore.load();
      final today = await _calculationService.calculateForDate(settings);
      final next = await _calculationService.nextPrayer(settings);
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _today = today;
        _nextPrayer = next;
        _loading = false;
      });
      if (settings.remindersEnabled) {
        await _notificationService.syncSchedule(settings, isArabic: _isArabic);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _refreshSchedule() async {
    try {
      final today = await _calculationService.calculateForDate(_settings);
      final next = await _calculationService.nextPrayer(_settings);
      if (!mounted) return;
      setState(() {
        _today = today;
        _nextPrayer = next;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _saveSettings(PrayerSettings next) async {
    if (_saving) return;
    final previous = _settings;
    setState(() {
      _saving = true;
      _error = null;
      _notice = null;
    });
    try {
      await _preferencesStore.save(next);
      final today = await _calculationService.calculateForDate(next);
      final nextPrayer = await _calculationService.nextPrayer(next);
      if (next.remindersEnabled) {
        await _notificationService.syncSchedule(next, isArabic: _isArabic);
      }
      if (!mounted) return;
      setState(() {
        _settings = next;
        _today = today;
        _nextPrayer = nextPrayer;
      });
    } catch (error) {
      try {
        await _preferencesStore.save(previous);
        if (previous.remindersEnabled) {
          await _notificationService.syncSchedule(previous, isArabic: _isArabic);
        } else {
          await _notificationService.cancelPrayerNotifications();
        }
      } catch (_) {
        // Preserve the original UI error; the selected settings remain visible
        // only when the storage layer can confirm the rollback.
      }
      if (!mounted) return;
      setState(() {
        _settings = previous;
        _error = _friendlyError(error);
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseCity() async {
    final selected = await showModalBottomSheet<PrayerCityPreset>(
      context: context,
      backgroundColor: _palette.surfaceRaised,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_isArabic ? 'اختر مدينتك' : 'Choose your city',
                    style: SakeenahV4Type.section(_palette)),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: PrayerCityPreset.all.map((city) {
                      final selected = _settings.timeZoneId == city.timeZoneId &&
                          _settings.latitude == city.latitude &&
                          _settings.longitude == city.longitude;
                      return Material(
                        color: Colors.transparent,
                        child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(city.label(_isArabic),
                            style: SakeenahV4Type.body(_palette).copyWith(
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                            )),
                        subtitle: Text(city.calculationMethod.label(_isArabic),
                            style: SakeenahV4Type.meta(_palette)),
                        trailing: selected
                            ? Icon(Icons.check_circle_rounded, color: _palette.positive)
                            : null,
                        onTap: () => Navigator.of(context).pop(city),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    final next = _settings.copyWith(
      cityName: selected.label(_isArabic),
      latitude: selected.latitude,
      longitude: selected.longitude,
      timeZoneId: selected.timeZoneId,
      calculationMethod: selected.calculationMethod,
      isConfigured: true,
      usesDeviceLocation: false,
    );
    await _saveSettings(next);
  }

  Future<void> _useCurrentLocation() async {
    if (_locationBusy || _saving) return;
    setState(() {
      _locationBusy = true;
      _error = null;
      _notice = null;
    });
    try {
      final next = await _locationService.currentLocationSettings(
        _settings,
        isArabic: _isArabic,
      );
      await _saveSettings(next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

  Future<void> _selectCalculationMethod(PrayerCalculationMethod? method) async {
    if (method == null || method == _settings.calculationMethod) return;
    await _saveSettings(_settings.copyWith(calculationMethod: method));
  }

  Future<void> _selectMadhab(PrayerMadhab? madhab) async {
    if (madhab == null || madhab == _settings.madhab) return;
    await _saveSettings(_settings.copyWith(madhab: madhab));
  }

  Future<void> _selectReminderLead(int? minutes) async {
    if (minutes == null || minutes == _settings.reminderMinutesBefore) return;
    await _saveSettings(_settings.copyWith(reminderMinutesBefore: minutes));
  }

  Future<void> _toggleNotifications(bool enabled) async {
    if (_notificationBusy) return;
    if (enabled && !_settings.isConfigured) {
      _setError(_isArabic
          ? 'اختر مدينتك أو استخدم موقعك الحالي أولاً حتى تكون التنبيهات صحيحة.'
          : 'Choose a city or use your current location before enabling reminders.');
      return;
    }
    setState(() {
      _notificationBusy = true;
      _error = null;
      _notice = null;
    });
    try {
      if (!enabled) {
        await _notificationService.cancelPrayerNotifications();
        final next = _settings.copyWith(remindersEnabled: false);
        await _preferencesStore.save(next);
        if (!mounted) return;
        setState(() {
          _settings = next;
          _notice = _isArabic ? 'أوقفت تنبيهات الصلاة.' : 'Prayer notifications are off.';
        });
        return;
      }
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        _setError(_isArabic
            ? 'لم يُمنح إذن الإشعارات. يمكنك تفعيله من إعدادات الجهاز ثم إعادة المحاولة.'
            : 'Notification permission was not granted. Enable it in device settings and retry.');
        return;
      }
      final next = _settings.copyWith(remindersEnabled: true);
      await _preferencesStore.save(next);
      await _notificationService.syncSchedule(next, isArabic: _isArabic);
      if (!mounted) return;
      setState(() {
        _settings = next;
        _notice = _isArabic
            ? 'فُعّلت تنبيهات الصلوات الخمس لهذا الموقع.'
            : 'Notifications enabled for all five daily prayers.';
      });
    } catch (error) {
      if (enabled) {
        try {
          await _notificationService.cancelPrayerNotifications();
          final rollback = _settings.copyWith(remindersEnabled: false);
          await _preferencesStore.save(rollback);
          if (mounted) setState(() => _settings = rollback);
        } catch (_) {
          // Keep the actionable scheduling error below.
        }
      }
      if (!mounted) return;
      setState(() => _error = _friendlyError(error));
    } finally {
      if (mounted) setState(() => _notificationBusy = false);
    }
  }

  Future<void> _openQibla() async {
    if (!_settings.isConfigured) {
      _setError(_isArabic
          ? 'اختر مدينتك أو استخدم موقعك الحالي أولاً لتحديد اتجاه القبلة.'
          : 'Choose a city or use your current location to calculate Qibla.');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QiblaCompassScreen(
        palette: _palette,
        isArabic: _isArabic,
        latitude: _settings.latitude,
        longitude: _settings.longitude,
      ),
    ));
  }

  void _setError(String message) {
    if (mounted) setState(() => _error = message);
  }

  String _friendlyError(Object error) {
    if (error is PrayerLocationException) return error.message;
    if (error is FormatException) {
      return _isArabic
          ? 'تعذّر حساب المواقيت من إعدادات المدينة الحالية. اختر مدينة أخرى.'
          : 'Prayer times could not be calculated. Choose another city.';
    }
    return _isArabic
        ? 'تعذّر إكمال العملية. تحقق من الإعدادات ثم أعد المحاولة.'
        : 'The operation could not be completed. Review your settings and retry.';
  }

  String _timeText(DateTime value) {
    final text = value.hour.toString().padLeft(2, '0') +
        ':' +
        value.minute.toString().padLeft(2, '0');
    return _isArabic ? _arabicDigits(text) : text;
  }

  String _countdownText(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final value = [
      safe.inHours.toString().padLeft(2, '0'),
      safe.inMinutes.remainder(60).toString().padLeft(2, '0'),
      safe.inSeconds.remainder(60).toString().padLeft(2, '0'),
    ].join(' : ');
    return _isArabic ? _arabicDigits(value) : value;
  }

  String _arabicDigits(String value) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.split('').map((character) {
      final index = western.indexOf(character);
      return index < 0 ? character : eastern[index];
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final schedule = _today;
    if (_loading && schedule == null) {
      return Scaffold(
        backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
        body: SakeenahV4Backdrop(
          palette: palette,
          child: Center(child: CircularProgressIndicator(color: palette.copper, strokeWidth: 2)),
        ),
      );
    }
    if (schedule == null) return _errorView();

    final next = _nextPrayer;
    final nextPrayer = next?.prayer;
    final remaining = next == null
        ? Duration.zero
        : next.time.difference(DateTime.now().toUtc());

    return Scaffold(
      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
      body: SakeenahV4Backdrop(
        palette: palette,
        child: SafeArea(
        child: RefreshIndicator(
          color: palette.copper,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 34),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _header(),
                    const SizedBox(height: 18),
                    _nextPrayerCard(nextPrayer, remaining),
                    const SizedBox(height: 18),
                    _specialTimes(schedule),
                    const SizedBox(height: 22),
                    _sectionTitle(_isArabic ? 'مواقيت الصلوات' : 'Daily prayers'),
                    const SizedBox(height: 10),
                    ...schedule.prayers.map((prayer) => _prayerTile(
                          prayer,
                          isNext: prayer.id == nextPrayer?.id,
                        )),
                    const SizedBox(height: 23),
                    _settingsSection(),
                    const SizedBox(height: 20),
                    _notificationSection(),
                    if (_notice != null) ...[
                      const SizedBox(height: 12),
                      _message(_notice!, isError: false),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      _message(_error!, isError: true),
                    ],
                    const SizedBox(height: 22),
                    Text(
                      _isArabic
                          ? 'المواقيت محسوبة فلكيًا وفق الإحداثيات وطريقة الحساب المختارة. قد تختلف دقائق قليلة عن تقويم الجهة المحلية.'
                          : 'Times are calculated astronomically from the selected coordinates and method. Local authorities may differ by a few minutes.',
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _header() {
    final palette = _palette;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_isArabic ? 'الصلاة' : 'Prayer',
                  style: SakeenahV4Type.display(palette).copyWith(fontSize: 30)),
              const SizedBox(height: 4),
              Text(_settings.cityName,
                  style: SakeenahV4Type.body(palette).copyWith(
                    color: palette.copper,
                    fontWeight: FontWeight.w700,
                  )),
              const SizedBox(height: 3),
              Text(
                _settings.isConfigured
                    ? (_isArabic ? 'المواقيت حسب موقعك وطريقة الحساب.' : 'Times for your saved location and method.')
                    : (_isArabic ? 'اختر مدينتك لعرض المواقيت المحلية.' : 'Choose your city to see local prayer times.'),
                style: SakeenahV4Type.meta(palette),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: _isArabic ? 'اتجاه القبلة' : 'Qibla direction',
          onPressed: _openQibla,
          icon: Icon(Icons.explore_outlined, color: palette.mineral, size: 25),
        ),
      ],
    );
  }

  Widget _nextPrayerCard(PrayerMoment? nextPrayer, Duration remaining) {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: palette.isDark
              ? [const Color(0xFF34433D), const Color(0xFF1B2524)]
              : [const Color(0xFF6D6958), const Color(0xFF373D3A)],
        ),
        boxShadow: [
          BoxShadow(color: palette.ink.withValues(alpha: 0.12), blurRadius: 22, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.access_time_rounded, color: Color(0xFFE9D8B7), size: 19),
              const SizedBox(width: 8),
              Text(_isArabic ? 'الصلاة القادمة' : 'NEXT PRAYER',
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    letterSpacing: 0.7,
                  )),
              const Spacer(),
              if (_saving || _notificationBusy)
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: Color(0xFFE9D8B7)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(nextPrayer?.name(_isArabic) ?? '—',
                    style: SakeenahV4Type.display(palette).copyWith(color: Colors.white, fontSize: 30)),
              ),
              Text(nextPrayer == null ? '—' : _timeText(nextPrayer.time),
                  style: const TextStyle(
                    color: Color(0xFFF2D8A4),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  )),
            ],
          ),
          const SizedBox(height: 16),
          Text(_countdownText(remaining),
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 35,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                fontFeatures: [FontFeature.tabularFigures()],
              )),
          const SizedBox(height: 4),
          Text(_isArabic ? 'الوقت المتبقي للأذان' : 'Time remaining until adhan',
              style: SakeenahV4Type.meta(palette).copyWith(color: Colors.white.withValues(alpha: 0.74))),
        ],
      ),
    );
  }

  Widget _specialTimes(PrayerDaySchedule schedule) {
    final palette = _palette;
    return Row(
      children: [
        Expanded(
          child: _specialTimeTile(
            icon: Icons.nightlight_outlined,
            title: _isArabic ? 'الإمساك' : 'Imsak',
            subtitle: _isArabic ? 'قبل الفجر بـ ١٠ دقائق' : '10 min before Fajr',
            time: schedule.imsak,
            accent: palette.mineral,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _specialTimeTile(
            icon: Icons.wb_twilight_rounded,
            title: _isArabic ? 'الإفطار' : 'Iftar',
            subtitle: _isArabic ? 'عند أذان المغرب' : 'At Maghrib',
            time: schedule.iftar,
            accent: palette.copper,
          ),
        ),
      ],
    );
  }

  Widget _specialTimeTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required DateTime time,
    required Color accent,
  }) {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(height: 9),
          Text(title, style: SakeenahV4Type.section(palette).copyWith(fontSize: 16)),
          const SizedBox(height: 3),
          Text(subtitle, style: SakeenahV4Type.meta(palette)),
          const SizedBox(height: 10),
          Text(_timeText(time),
              style: TextStyle(
                color: accent,
                fontSize: 23,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title, style: SakeenahV4Type.section(_palette));

  Widget _prayerTile(PrayerMoment prayer, {required bool isNext}) {
    final palette = _palette;
    final accent = isNext ? palette.copper : palette.inkMuted;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        color: isNext ? palette.mineralSoft.withValues(alpha: 0.6) : palette.surfaceRaised,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isNext ? palette.copper.withValues(alpha: 0.55) : palette.line),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.fromSTEB(15, 1, 13, 1),
          leading: Icon(_prayerIcon(prayer.id), color: accent),
          title: Text(prayer.name(_isArabic),
              style: SakeenahV4Type.body(palette).copyWith(
                fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                color: palette.ink,
              )),
          subtitle: isNext
              ? Text(_isArabic ? 'التالية' : 'UP NEXT',
                  style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper))
              : null,
          trailing: Text(_timeText(prayer.time),
              style: TextStyle(
                color: accent,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
        ),
      ),
    );
  }

  IconData _prayerIcon(String id) => switch (id) {
        'FAJR' => Icons.nightlight_round,
        'DHUHR' => Icons.wb_sunny_outlined,
        'ASR' => Icons.sunny_snowing,
        'MAGHRIB' => Icons.wb_twilight_rounded,
        'ISHA' => Icons.dark_mode_outlined,
        _ => Icons.access_time_rounded,
      };

  Widget _settingsSection() {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(_isArabic ? 'إعدادات المواقيت' : 'Prayer settings'),
          const SizedBox(height: 13),
          OutlinedButton.icon(
            onPressed: _saving || _locationBusy ? null : _chooseCity,
            icon: const Icon(Icons.location_city_outlined),
            label: Text(_isArabic ? 'اختيار المدينة يدويًا' : 'Choose city manually'),
          ),
          const SizedBox(height: 7),
          OutlinedButton.icon(
            onPressed: _saving || _locationBusy ? null : _useCurrentLocation,
            icon: _locationBusy
                ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded),
            label: Text(_isArabic ? 'استخدام موقعي الحالي' : 'Use current location'),
          ),
          const SizedBox(height: 12),
          Text(_isArabic ? 'طريقة الحساب' : 'Calculation method',
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          DropdownButtonFormField<PrayerCalculationMethod>(
            key: ValueKey(_settings.calculationMethod),
            initialValue: _settings.calculationMethod,
            isExpanded: true,
            decoration: _dropdownDecoration(palette),
            items: PrayerCalculationMethod.values
                .map((method) => DropdownMenuItem(value: method, child: Text(method.label(_isArabic))))
                .toList(),
            onChanged: _saving ? null : _selectCalculationMethod,
          ),
          const SizedBox(height: 12),
          Text(_isArabic ? 'مذهب حساب العصر' : 'Asr school',
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          DropdownButtonFormField<PrayerMadhab>(
            key: ValueKey(_settings.madhab),
            initialValue: _settings.madhab,
            isExpanded: true,
            decoration: _dropdownDecoration(palette),
            items: PrayerMadhab.values
                .map((madhab) => DropdownMenuItem(value: madhab, child: Text(madhab.label(_isArabic))))
                .toList(),
            onChanged: _saving ? null : _selectMadhab,
          ),
        ],
      ),
    );
  }

  InputDecoration _dropdownDecoration(SakeenahV4Palette palette) => InputDecoration(
        filled: true,
        fillColor: palette.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: palette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: palette.line),
        ),
      );

  Widget _notificationSection() {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionTitle(_isArabic ? 'تنبيهات الصلاة' : 'Prayer notifications'),
          const SizedBox(height: 5),
          Text(
            _isArabic
                ? 'تُنبهك سكينة عند الأذان، ويمكنها تذكيرك قبله.'
                : 'Sakeenah can notify you at adhan and remind you beforehand.',
            style: SakeenahV4Type.meta(palette),
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _settings.remindersEnabled,
            activeThumbColor: palette.copper,
            onChanged: _notificationBusy ? null : _toggleNotifications,
            title: Text(_isArabic ? 'تفعيل تنبيهات الأذان' : 'Enable adhan notifications',
                style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700)),
            subtitle: _notificationBusy
                ? Text(_isArabic ? 'جارٍ تحديث التنبيهات…' : 'Updating notifications…',
                    style: SakeenahV4Type.meta(palette))
                : null,
            ),
          ),
          if (_settings.remindersEnabled) ...[
            const SizedBox(height: 6),
            Text(_isArabic ? 'التذكير قبل الأذان' : 'Reminder before adhan',
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            DropdownButtonFormField<int>(
              key: ValueKey(_settings.reminderMinutesBefore),
              initialValue: _settings.reminderMinutesBefore,
              decoration: _dropdownDecoration(palette),
              items: [5, 10, 15, 20, 30]
                  .map((minute) => DropdownMenuItem(
                        value: minute,
                        child: Text(_isArabic ? 'قبلها بـ $minute دقائق' : '$minute minutes before'),
                      ))
                  .toList(),
              onChanged: _notificationBusy ? null : _selectReminderLead,
            ),
          ],
        ],
      ),
    );
  }

  Widget _message(String message, {required bool isError}) {
    final palette = _palette;
    final color = isError ? palette.negative : palette.positive;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(isError ? Icons.info_outline_rounded : Icons.check_circle_outline,
              color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink))),
          IconButton(
            tooltip: _isArabic ? 'إغلاق' : 'Dismiss',
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() {
              if (isError) {
                _error = null;
              } else {
                _notice = null;
              }
            }),
            icon: Icon(Icons.close_rounded, size: 17, color: palette.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    final palette = _palette;
    return Scaffold(
      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
      body: SakeenahV4Backdrop(
        palette: palette,
        child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule_outlined, size: 36, color: palette.copper),
                const SizedBox(height: 12),
                Text(_isArabic ? 'تعذّر حساب المواقيت' : 'Prayer times unavailable',
                    style: SakeenahV4Type.section(palette)),
                const SizedBox(height: 7),
                Text(
                  _error ?? (_isArabic ? 'تحقق من إعداد المدينة.' : 'Check your location settings.'),
                  style: SakeenahV4Type.meta(palette),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _load,
                  child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}
