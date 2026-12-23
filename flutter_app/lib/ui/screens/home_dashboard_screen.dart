import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/utils/prayer_time_digits.dart';
import '../../core/services/khatmah_planner.dart';
import '../../core/utils/safe_prefs.dart';
import '../../core/theme/sanctuary_v3_tokens.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/sanctuary_state_card.dart';
import '../widgets/sanctuary_khatmah_card.dart';
import '../widgets/sanctuary_dock_clearance.dart';

class HomeDashboardScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final bool isAudioPlaying;
  final int playingSurah;
  final int playingAyah;
  final int lastSurahNumber;
  final int tasbihCount;
  final List<PrayerTimeSlot> prayerSchedule;
  final String locationLabel;
  final bool isDeviceLocation;
  final bool isLocating;
  final bool prayerLoading;
  final String? prayerError;
  final int timeZoneOffsetMinutes;
  final VoidCallback onRequestLocation;
  final VoidCallback onRetryPrayerTimes;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<int> onOpenSurah;

  const HomeDashboardScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.isAudioPlaying,
    required this.playingSurah,
    required this.playingAyah,
    required this.lastSurahNumber,
    required this.tasbihCount,
    required this.prayerSchedule,
    required this.locationLabel,
    required this.isDeviceLocation,
    required this.isLocating,
    required this.prayerLoading,
    required this.prayerError,
    required this.timeZoneOffsetMinutes,
    required this.onRequestLocation,
    required this.onRetryPrayerTimes,
    required this.onNavigateTab,
    required this.onOpenSurah,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  late DateTime _now;
  Timer? _clockTimer;
  static const String _khatmahPrefsKey = 'sakeenah_khatmah_plan_v1';
  KhatmahPlan? _khatmahPlan;
  bool _khatmahLoading = true;
  bool _khatmahSaving = false;

  @override
  void initState() {
    super.initState();
    _now = _prayerClockNow();
    _loadKhatmahPlan();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = _prayerClockNow());
    });
  }

  Future<void> _loadKhatmahPlan() async {
    KhatmahPlan plan = KhatmahPlan(
      targetDays: 30,
      currentPage: 0,
      startDate: DateTime.now(),
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = readStoredString(prefs, _khatmahPrefsKey);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          plan = KhatmahPlan.fromJson(
                Map<String, Object?>.from(decoded),
              ) ??
              plan;
        }
      } else {
        await prefs.setString(_khatmahPrefsKey, jsonEncode(plan.toJson()));
      }
    } catch (error) {
      debugPrint('Unable to load local Khatmah plan: $error');
    }
    if (!mounted) return;
    setState(() {
      _khatmahPlan = plan;
      _khatmahLoading = false;
    });
  }

  Future<void> _logKhatmahWird() async {
    final current = _khatmahPlan;
    if (current == null || current.isCompleted || _khatmahSaving) return;
    final next = current.advanceByPages(current.pagesPerDay);
    setState(() => _khatmahSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(
        _khatmahPrefsKey,
        jsonEncode(next.toJson()),
      );
      if (!saved) throw StateError('SharedPreferences rejected Khatmah progress.');
      if (!mounted) return;
      setState(() => _khatmahPlan = next);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isArabic
                ? 'تعذّر حفظ تقدّم الختمة على الجهاز.'
                : 'Could not save Khatmah progress on this device.',
          ),
        ),
      );
      debugPrint('Unable to save local Khatmah progress: $error');
    } finally {
      if (mounted) setState(() => _khatmahSaving = false);
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    final nextPrayer = _nextPrayer(widget.prayerSchedule, _now);
    final remainingMinutes = _minutesUntilNextPrayer(widget.prayerSchedule, _now);
    final remainingHours = remainingMinutes ~/ 60;
    final remainingRemainder = remainingMinutes % 60;
    final progress = _progressBetweenPrayers(widget.prayerSchedule, _now);
    final verse = SakeenahOfflineCorpus.coreSurahs[3].ayahs.first;
    final lastSurah = SakeenahOfflineCorpus.coreSurahs.firstWhere(
      (surah) => surah.number == widget.lastSurahNumber,
      orElse: () => SakeenahOfflineCorpus.coreSurahs.first,
    );
    final hijriDate = _hijriDate(_now);
    final moon = _moonPhase(_now);
    final isArabic = widget.isArabic;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [palette.gradientTop, palette.gradientBottom],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: -110,
          end: -90,
          child: IgnorePointer(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [palette.glowCenter, Colors.transparent],
                ),
              ),
            ),
          ),
        ),
        ListView(
          padding: EdgeInsetsDirectional.fromSTEB(20, 14, 20, dockClearance),
          children: [
            _buildHeader(palette, isArabic),
            const SizedBox(height: 25),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'التاريخ الهجري التقريبي' : 'Approximate Hijri date',
                        style: TextStyle(
                          color: palette.inkSubtle,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        hijriDate,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 34,
                  color: palette.hairline,
                  margin: const EdgeInsetsDirectional.only(end: 15),
                ),
                Icon(moon.icon, color: palette.terracotta, size: 22),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? moon.label : moon.englishLabel,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      isArabic ? 'حالة القمر' : 'Moon phase',
                      style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildLocationAction(palette, isArabic),
            const SizedBox(height: 18),
            SwissHairline(palette: palette),
            const SizedBox(height: 22),
            if (nextPrayer != null)
              _PrayerMoment(
                palette: palette,
                prayerName: isArabic ? nextPrayer.nameAr : nextPrayer.nameEn,
                prayerTime: normalizePrayerTimeDigits(nextPrayer.formattedTime),
                remaining: isArabic
                    ? _twoDigits(remainingHours) + ' س  ' + _twoDigits(remainingRemainder) + ' د'
                    : _twoDigits(remainingHours) + ' h  ' + _twoDigits(remainingRemainder) + ' m',
                progress: progress,
                periodLabel: widget.locationLabel +
                    ' · ' +
                    (isArabic ? SakeenahChronoColors.arabicLabel(palette.period) : _phaseLabelEnglish(palette.period)),
                onTap: () => widget.onNavigateTab(2),
                isArabic: isArabic,
              )
            else
              widget.prayerLoading
                  ? SanctuaryStateCard.loading(
                      title: isArabic ? 'جارٍ حساب مواقيت الصلاة…' : 'Calculating prayer times…',
                      message: isArabic ? 'نستخدم إعدادات المدينة والمنطقة الزمنية المحفوظة.' : 'Using your saved city and time-zone settings.',
                      isArabic: isArabic,
                      accentColor: palette.terracotta,
                      surfaceColor: palette.surface,
                      borderColor: palette.hairline,
                      inkColor: palette.ink,
                      mutedInkColor: palette.inkMuted,
                    )
                  : SanctuaryStateCard.error(
                      title: isArabic ? 'مواقيت الصلاة غير متاحة' : 'Prayer times unavailable',
                      message: isArabic
                          ? 'تحقق من المدينة وطريقة الحساب في المرصد، ثم أعد المحاولة.'
                          : 'Check the city and calculation method in the observatory, then retry.',
                      diagnostic: widget.prayerError,
                      isArabic: isArabic,
                      primaryActionLabel: isArabic ? 'إعادة المحاولة' : 'Retry',
                      onPrimaryAction: widget.onRetryPrayerTimes,
                      secondaryActionLabel: isArabic ? 'إعداد المدينة' : 'Set city',
                      secondaryActionIcon: Icons.explore_outlined,
                      onSecondaryAction: () => widget.onNavigateTab(2),
                      accentColor: palette.terracotta,
                      surfaceColor: palette.surface,
                      borderColor: palette.hairline,
                      inkColor: palette.ink,
                      mutedInkColor: palette.inkMuted,
                    ),
            const SizedBox(height: 11),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => widget.onNavigateTab(2),
                style: TextButton.styleFrom(
                  foregroundColor: palette.inkMuted,
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                ),
                icon: const Icon(Icons.explore_outlined, size: 17),
                label: Text(
                  isArabic ? 'تفاصيل المرصد والقبلة' : 'Prayer times and Qibla',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SwissHairline(palette: palette),
            const SizedBox(height: 21),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.carmine,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  isArabic ? 'آية للتدبّر' : 'A verse to reflect on',
                  style: TextStyle(
                    color: palette.inkMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  isArabic ? 'الشرح · ٥' : 'Ash-Sharh · 5',
                  style: TextStyle(
                    color: palette.inkSubtle,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: AlignmentDirectional.centerStart,
                  radius: 1.35,
                  colors: [palette.glowCenter, Colors.transparent],
                ),
              ),
              padding: const EdgeInsetsDirectional.fromSTEB(8, 9, 8, 13),
              child: Text(
                verse.uthmaniText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: palette.ink,
                  fontSize: 29,
                  height: 1.95,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isArabic ? verse.tafsirAr : verse.translationEn,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.inkMuted,
                fontSize: 13,
                height: 1.75,
              ),
            ),
            const SizedBox(height: 17),
            Center(
              child: _ListenAction(
                palette: palette,
                isPlaying: widget.isAudioPlaying &&
                    widget.playingSurah == verse.surahNumber &&
                    widget.playingAyah == verse.ayahNumber,
                label: isArabic ? 'استمع للآية' : 'Listen to verse',
                onTap: () {
                  if (widget.playingSurah == verse.surahNumber &&
                      widget.playingAyah == verse.ayahNumber) {
                    AndroidNativeBridge.toggleQuranAudio();
                  } else {
                    AndroidNativeBridge.playQuranAudio(
                      surahNumber: verse.surahNumber,
                      ayahNumber: verse.ayahNumber,
                      audioUrl:
                          'https://cdn.islamic.network/quran/audio/128/ar.alafasy/' +
                              verse.globalNumber.toString() +
                              '.mp3',
                      reciterArabicName: 'مشاري راشد العفاسي',
                      reciterId: 'ar.alafasy',
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
            if (_khatmahLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_khatmahPlan != null)
              Opacity(
                opacity: _khatmahSaving ? 0.72 : 1,
                child: IgnorePointer(
                  ignoring: _khatmahSaving,
                  child: SanctuaryKhatmahCard(
                    plan: _khatmahPlan!,
                    isArabic: isArabic,
                    palette: SanctuaryV3Palette.ofBrightness(
                      palette.isDark ? Brightness.dark : Brightness.light,
                    ),
                    onLogDailyWird: _logKhatmahWird,
                    now: _now,
                  ),
                ),
              ),
            const SizedBox(height: 23),
            _QuickAccessGrid(
              palette: palette,
              isArabic: isArabic,
              onNavigate: widget.onNavigateTab,
            ),
            const SizedBox(height: 20),
            SwissHairline(palette: palette),
            const SizedBox(height: 17),
            InkWell(
              onTap: () => widget.onOpenSurah(lastSurah.number),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                child: Row(
                  children: [
                    Icon(Icons.bookmark_outline_rounded, color: palette.terracotta, size: 23),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'آخر موضع قراءة' : 'Continue reading',
                            style: TextStyle(
                              color: palette.inkSubtle,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isArabic ? 'سورة ' + lastSurah.nameAr : 'Surah ' + lastSurah.nameEn,
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      isArabic ? 'متابعة' : 'Resume',
                      style: TextStyle(
                        color: palette.carmine,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(Icons.arrow_forward_ios_rounded, size: 13, color: palette.inkSubtle),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
            SwissHairline(palette: palette),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => widget.onNavigateTab(3),
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
                child: Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.terracottaSoft,
                      ),
                      child: Icon(
                        Icons.blur_circular_rounded,
                        color: palette.terracotta,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'مرافق الحال' : 'A moment of remembrance',
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isArabic
                                ? 'المسبحة اللمسية والأذكار في مساحة واحدة'
                                : 'Tasbih and daily remembrance in one place',
                            style: TextStyle(
                              color: palette.inkMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _arabicDigits(widget.tasbihCount.toString(), isArabic),
                      style: TextStyle(
                        color: palette.carmine,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward_ios_rounded, size: 13, color: palette.inkSubtle),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 25),
          ],
        ),
      ],
    );
  }

  Widget _buildHeader(SakeenahSanctuaryPalette palette, bool isArabic) {
    final greeting = switch (palette.period) {
      SakeenahChronoPhase.dawn => isArabic ? 'صباحٌ يفيض بالنور' : 'A bright morning',
      SakeenahChronoPhase.daylight => isArabic ? 'في سَعة النهار' : 'In the light of day',
      SakeenahChronoPhase.dusk => isArabic ? 'مساءٌ هادئ' : 'A gentle evening',
      SakeenahChronoPhase.night => isArabic ? 'في سكون الليل' : 'A quiet night',
    };

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.terracotta, palette.carmine],
            ),
            boxShadow: [
              BoxShadow(
                color: palette.carmine.withValues(alpha: 0.22),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
          ),
          child: const Icon(Icons.flare_rounded, color: Color(0xFFFDFBF5), size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isArabic ? 'سَكِينَة' : 'Sakeenah',
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(greeting, style: TextStyle(color: palette.inkMuted, fontSize: 11.5)),
            ],
          ),
        ),
        IconButton(
          onPressed: () => widget.onNavigateTab(8),
          tooltip: isArabic ? 'الإعدادات' : 'Settings',
          icon: Icon(Icons.tune_rounded, color: palette.inkMuted, size: 21),
        ),
      ],
    );
  }

  Widget _buildLocationAction(SakeenahSanctuaryPalette palette, bool isArabic) {
    return InkWell(
      onTap: widget.isLocating ? null : widget.onRequestLocation,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            Icon(
              widget.isDeviceLocation ? Icons.my_location_rounded : Icons.location_searching_rounded,
              size: 17,
              color: palette.carmine,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.locationLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.inkMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isArabic
                        ? 'افتح المرصد لتغيير المدينة أو استخدام موقع الجهاز'
                        : 'Open the observatory to change city or use device location',
                    style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                  ),
                ],
              ),
            ),
            if (widget.isLocating)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: palette.carmine,
                ),
              )
            else
              Text(
                isArabic ? 'إدارة' : 'Manage',
                style: TextStyle(
                  color: palette.carmine,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    );
  }

  DateTime _prayerClockNow() => DateTime.now().toUtc().add(
        Duration(minutes: widget.timeZoneOffsetMinutes),
      );

  PrayerTimeSlot? _nextPrayer(List<PrayerTimeSlot> schedule, DateTime now) {
    if (schedule.isEmpty) return null;
    final nowMinutes = now.hour * 60 + now.minute;
    for (final prayer in schedule) {
      if (prayer.id != 'SUNRISE' && prayer.minutesOfDay > nowMinutes) {
        return prayer;
      }
    }
    for (final prayer in schedule) {
      if (prayer.id == 'FAJR') return prayer;
    }
    return null;
  }

  int _minutesUntilNextPrayer(List<PrayerTimeSlot> schedule, DateTime now) {
    final next = _nextPrayer(schedule, now);
    if (next == null) return 0;
    final nowMinutes = now.hour * 60 + now.minute;
    return (next.minutesOfDay - nowMinutes + 1440) % 1440;
  }

  double _progressBetweenPrayers(List<PrayerTimeSlot> schedule, DateTime now) {
    final prayers = schedule.where((slot) => slot.id != 'SUNRISE').toList();
    if (prayers.length < 2) return 0;
    final nowMinutes = now.hour * 60 + now.minute;
    final nextIndex = prayers.indexWhere((slot) => slot.minutesOfDay > nowMinutes);
    final int previous;
    final int next;
    if (nextIndex == -1) {
      previous = prayers.last.minutesOfDay;
      next = prayers.first.minutesOfDay + 1440;
    } else {
      previous = nextIndex == 0
          ? prayers.last.minutesOfDay - 1440
          : prayers[nextIndex - 1].minutesOfDay;
      next = prayers[nextIndex].minutesOfDay;
    }
    return ((nowMinutes - previous) / (next - previous)).clamp(0.0, 1.0).toDouble();
  }

  String _phaseLabelEnglish(SakeenahChronoPhase phase) {
    return switch (phase) {
      SakeenahChronoPhase.dawn => 'Morning light',
      SakeenahChronoPhase.daylight => 'Daylight',
      SakeenahChronoPhase.dusk => 'Sunset glow',
      SakeenahChronoPhase.night => 'Quiet night',
    };
  }

  String _hijriDate(DateTime date) {
    const months = [
      'محرّم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوّال',
      'ذو القعدة',
      'ذو الحجة',
    ];
    final julianDay = _gregorianToJdn(date);
    final year = (30 * (julianDay - 1948440) + 10646) ~/ 10631;
    final firstDay = _islamicToJdn(year, 1, 1);
    final month = (((julianDay - firstDay) / 29.5).floor() + 1).clamp(1, 12).toInt();
    final day = julianDay - _islamicToJdn(year, month, 1) + 1;
    return _arabicDigits(day.toString(), true) +
        ' ' +
        months[month - 1] +
        ' ' +
        _arabicDigits(year.toString(), true) +
        ' هـ';
  }

  int _gregorianToJdn(DateTime date) {
    final adjustment = (14 - date.month) ~/ 12;
    final year = date.year + 4800 - adjustment;
    final month = date.month + 12 * adjustment - 3;
    return date.day +
        ((153 * month + 2) ~/ 5) +
        (365 * year) +
        (year ~/ 4) -
        (year ~/ 100) +
        (year ~/ 400) -
        32045;
  }

  int _islamicToJdn(int year, int month, int day) {
    final monthDays = (59 * (month - 1) + 1) ~/ 2;
    return day + monthDays + (year - 1) * 354 + ((3 + 11 * year) ~/ 30) + 1948439;
  }

  _MoonPhase _moonPhase(DateTime date) {
    const synodicMonth = 29.530588853;
    final reference = DateTime.utc(2000, 1, 6, 18, 14);
    final moment = DateTime.utc(date.year, date.month, date.day, date.hour, date.minute);
    final elapsedDays = moment.difference(reference).inMinutes / 1440;
    final age = (elapsedDays % synodicMonth + synodicMonth) % synodicMonth;
    final phase = age / synodicMonth;
    if (phase < 0.035 || phase > 0.965) {
      return const _MoonPhase('المحاق', 'New moon', Icons.circle_outlined);
    }
    if (phase < 0.22) {
      return const _MoonPhase('هلال متزايد', 'Waxing crescent', Icons.nightlight_outlined);
    }
    if (phase < 0.29) {
      return const _MoonPhase('التربيع الأول', 'First quarter', Icons.brightness_2_outlined);
    }
    if (phase < 0.47) {
      return const _MoonPhase('أحدب متزايد', 'Waxing gibbous', Icons.brightness_3_outlined);
    }
    if (phase < 0.53) {
      return const _MoonPhase('بدر', 'Full moon', Icons.brightness_1_rounded);
    }
    if (phase < 0.71) {
      return const _MoonPhase('أحدب متناقص', 'Waning gibbous', Icons.brightness_3_rounded);
    }
    if (phase < 0.79) {
      return const _MoonPhase('التربيع الأخير', 'Last quarter', Icons.brightness_2_rounded);
    }
    return const _MoonPhase('هلال متناقص', 'Waning crescent', Icons.nightlight_round);
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _arabicDigits(String value, bool useArabic) {
    if (!useArabic) return value;
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.split('').map((character) {
      final index = western.indexOf(character);
      return index < 0 ? character : eastern[index];
    }).join();
  }
}

class _MoonPhase {
  final String label;
  final String englishLabel;
  final IconData icon;

  const _MoonPhase(this.label, this.englishLabel, this.icon);
}

class _PrayerMoment extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final String prayerName;
  final String prayerTime;
  final String remaining;
  final double progress;
  final String periodLabel;
  final VoidCallback onTap;
  final bool isArabic;

  const _PrayerMoment({
    required this.palette,
    required this.prayerName,
    required this.prayerTime,
    required this.remaining,
    required this.progress,
    required this.periodLabel,
    required this.onTap,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Text(
                isArabic ? 'موعد السكينة القادم' : 'The next moment',
                style: TextStyle(
                  color: palette.inkMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              );
              final period = Text(
                periodLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: constraints.maxWidth < 400
                    ? TextAlign.start
                    : TextAlign.end,
                style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
              );
              if (constraints.maxWidth < 400) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title,
                    const SizedBox(height: 4),
                    SizedBox(width: double.infinity, child: period),
                  ],
                );
              }
              return Row(
                children: [
                  title,
                  const SizedBox(width: 8),
                  Expanded(child: period),
                ],
              );
            },
          ),
          const SizedBox(height: 3),
          SizedBox(
            height: 174,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PrayerArcPainter(
                      track: palette.arcTrack,
                      accent: palette.carmine,
                      glow: palette.terracotta,
                      progress: progress,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 33),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          prayerName,
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          remaining,
                          style: TextStyle(
                            color: palette.terracotta,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isArabic ? 'حتى أذان ' + prayerName : 'Until ' + prayerName,
                          style: TextStyle(color: palette.inkSubtle, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.schedule_rounded, size: 13, color: palette.inkSubtle),
              const SizedBox(width: 5),
              Text(
                isArabic ? 'موعد الأذان ' + prayerTime : 'Prayer time ' + prayerTime,
                style: TextStyle(
                  color: palette.inkMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerArcPainter extends CustomPainter {
  final Color track;
  final Color accent;
  final Color glow;
  final double progress;

  const _PrayerArcPainter({
    required this.track,
    required this.accent,
    required this.glow,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.91),
      width: size.width * 0.92,
      height: size.height * 1.72,
    );
    const startAngle = math.pi;
    const sweepAngle = math.pi;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    final progressPaint = Paint()
      ..shader = LinearGradient(colors: [accent, glow]).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.1
      ..strokeCap = StrokeCap.round;
    final normalizedProgress = progress.clamp(0.0, 1.0).toDouble();
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle * normalizedProgress,
      false,
      progressPaint,
    );

    final angle = startAngle + sweepAngle * normalizedProgress;
    final point = Offset(
      rect.center.dx + rect.width / 2 * math.cos(angle),
      rect.center.dy + rect.height / 2 * math.sin(angle),
    );
    canvas.drawCircle(point, 9, Paint()..color = glow.withValues(alpha: 0.16));
    canvas.drawCircle(point, 3.7, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _PrayerArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.accent != accent ||
        oldDelegate.glow != glow;
  }
}

class _ListenAction extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isPlaying;
  final String label;
  final VoidCallback onTap;

  const _ListenAction({
    required this.palette,
    required this.isPlaying,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayLabel = isPlaying && label == 'استمع للآية'
        ? 'إيقاف مؤقت'
        : (isPlaying && label != 'استمع للآية' ? 'Pause' : label);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                color: palette.celestialSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: palette.celestial,
                size: 18,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              displayLabel,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Five calm shortcuts to the app's main areas, replacing the old hidden-in-menu navigation.
class _QuickAccessGrid extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final ValueChanged<int> onNavigate;

  const _QuickAccessGrid({
    required this.palette,
    required this.isArabic,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final items = <({IconData icon, String ar, String en, int tab})>[
      (icon: Icons.menu_book_rounded, ar: 'القرآن', en: 'Quran', tab: 1),
      (icon: Icons.access_time_rounded, ar: 'الصلاة', en: 'Prayer', tab: 2),
      (icon: Icons.spa_rounded, ar: 'الأذكار', en: 'Adhkar', tab: 3),
      (icon: Icons.checklist_rounded, ar: 'العادات', en: 'Habits', tab: 7),
      (icon: Icons.auto_awesome_rounded, ar: 'بلس', en: 'Plus', tab: 12),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              label: isArabic ? items[i].ar : items[i].en,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => onNavigate(items[i].tab),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: items[i].tab == 12 ? palette.terracottaSoft : palette.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].icon, size: 22, color: palette.terracotta),
                      const SizedBox(height: 6),
                      Text(
                        isArabic ? items[i].ar : items[i].en,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
