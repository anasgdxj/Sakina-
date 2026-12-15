import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../widgets/solar_arc_dial.dart';

class HomeDashboardScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final bool isAudioPlaying;
  final int playingSurah;
  final int playingAyah;
  final int lastSurahNumber;
  final int tasbihCount;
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
    required this.onNavigateTab,
    required this.onOpenSurah,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  late Future<List<PrayerTimeSlot>> _scheduleFuture;
  late Future<Map<String, dynamic>> _hijriFuture;
  int _utcOffsetMinutes = 0;

  @override
  void initState() {
    super.initState();
    _scheduleFuture = _loadPrayerSchedule();
    _hijriFuture = AndroidNativeBridge.getHijriSnapshot();
  }

  Future<List<PrayerTimeSlot>> _loadPrayerSchedule() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final latitude = prefs.getDouble('prayer_latitude') ?? 21.4225;
      final longitude = prefs.getDouble('prayer_longitude') ?? 39.8262;
      final methodId = prefs.getString('prayer_method') ?? 'UMM_AL_QURA';
      final timeZoneId = prefs.getString('prayer_timezone_id') ?? 'Asia/Riyadh';
      final usesDeviceTimeZone = prefs.getBool('prayer_uses_device_timezone') ?? false;
      final raw = await AndroidNativeBridge.calculatePrayerTimes(
        latitude: latitude,
        longitude: longitude,
        methodId: methodId,
        timeZoneId: timeZoneId,
        usesDeviceTimeZone: usesDeviceTimeZone,
      );
      _utcOffsetMinutes = raw.utcOffsetMinutes;
      const labels = <String, (String, String)>{
        'FAJR': ('الفجر', 'Fajr'),
        'SUNRISE': ('الشروق', 'Sunrise'),
        'DHUHR': ('الظهر', 'Dhuhr'),
        'ASR': ('العصر', 'Asr'),
        'MAGHRIB': ('المغرب', 'Maghrib'),
        'ISHA': ('العشاء', 'Isha'),
      };
      final result = raw.prayers.entries.map((entry) {
        final names = labels[entry.key]!;
        final value = Map<String, dynamic>.from(entry.value);
        return PrayerTimeSlot(
          id: entry.key,
          nameAr: names.$1,
          nameEn: names.$2,
          formattedTime: value['time'] as String,
          minutesOfDay: (value['minutes'] as num).toInt(),
        );
      }).toList()
        ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));
      return result;
    } catch (_) {
      return const [];
    }
  }

  PrayerTimeSlot? _nextPrayer(List<PrayerTimeSlot> schedule) {
    final prayers = schedule.where((slot) => slot.id != 'SUNRISE').toList();
    if (prayers.isEmpty) return null;
    final localNow = DateTime.now().toUtc().add(Duration(minutes: _utcOffsetMinutes));
    final nowMinutes = localNow.hour * 60 + localNow.minute;
    final upcoming = prayers.where((slot) => slot.minutesOfDay > nowMinutes).toList();
    return upcoming.isNotEmpty ? upcoming.first : prayers.first;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PrayerTimeSlot>>(
      future: _scheduleFuture,
      builder: (context, snapshot) {
        final schedule = snapshot.data ?? const <PrayerTimeSlot>[];
        return _buildDashboard(context, schedule, _nextPrayer(schedule));
      },
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    List<PrayerTimeSlot> schedule,
    PrayerTimeSlot? nextPrayer,
  ) {
    final palette = widget.palette;
    final isArabic = widget.isArabic;
    final isAudioPlaying = widget.isAudioPlaying;
    final playingSurah = widget.playingSurah;
    final playingAyah = widget.playingAyah;
    final lastSurahNumber = widget.lastSurahNumber;
    final tasbihCount = widget.tasbihCount;
    final onNavigateTab = widget.onNavigateTab;
    final onOpenSurah = widget.onOpenSurah;
    final verseOfDay = SakeenahOfflineCorpus.coreSurahs[3].ayahs.first; // الشرح 94:5
    final featuredDhikr = SakeenahOfflineCorpus.verifiedAdhkar.first;
    final lastSurah = SakeenahOfflineCorpus.coreSurahs.firstWhere(
      (s) => s.number == lastSurahNumber,
      orElse: () => SakeenahOfflineCorpus.coreSurahs.first,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        // 1. رأس سويسري تحريري واضح مع زر التخصيص
        SwissSectionBar(
          palette: palette,
          indexCode: '01',
          title: isArabic ? 'سَكِينَة • مِحراب اليوم' : 'Sakeenah • Daily Sanctuary',
          subtitle: isArabic
              ? 'المرصد الزمني، القرآن والأذكار دون اتصال بالإنترنت'
              : 'Chrono-Editorial Worship & Offline Quran',
          trailing: IconButton(
            onPressed: () => onNavigateTab(5),
            icon: Icon(Icons.tune_rounded, color: palette.ink),
            tooltip: isArabic ? 'الإعدادات والمظهر' : 'Preferences',
          ),
        ),
        const SizedBox(height: 18),

        // 2. القوس الفلكي التفاعلي للصلوات الخمس (من المرصد الفلكي + الأرقام السويسرية)
        if (schedule.isNotEmpty && nextPrayer != null)
          SolarArcDial(
            palette: palette,
            isArabic: isArabic,
            schedule: schedule,
            nextPrayer: nextPrayer,
            onOpenPrayerTab: () => onNavigateTab(2),
          )
        else
          SanctuaryCanvasBlock(
            palette: palette,
            child: Text(
              isArabic ? 'تُحمّل مواقيت المدينة المختارة…' : 'Loading prayer times for the selected city…',
              style: TextStyle(color: palette.inkMuted),
            ),
          ),
        const SizedBox(height: 12),
        FutureBuilder<Map<String, dynamic>>(
          future: _hijriFuture,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              if (snapshot.hasError) return const SizedBox.shrink();
              return SanctuaryCanvasBlock(
                palette: palette,
                child: Text(
                  isArabic ? 'جارٍ حساب التاريخ الهجري…' : 'Calculating Hijri date…',
                  style: TextStyle(color: palette.inkMuted, fontSize: 12),
                ),
              );
            }
            final date = data['formattedHijriArabic']?.toString() ?? '';
            final phase = data['phaseLabelArabic']?.toString() ?? '';
            final illumination = (data['illuminationPercent'] as num?)?.toInt() ?? 0;
            final isWhiteDay = data['isWhiteDayToday'] == true;
            final highlights = (data['upcomingHighlights'] as List?)
                    ?.whereType<String>()
                    .take(2)
                    .toList() ??
                const <String>[];
            return SanctuaryCanvasBlock(
              palette: palette,
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.nights_stay_outlined, color: palette.terracotta, size: 21),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isArabic ? 'التقويم الهجري' : 'Hijri calendar',
                          style: TextStyle(color: palette.inkMuted, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (isWhiteDay)
                        SanctuaryPill(
                          palette: palette,
                          label: isArabic ? 'من الأيام البيض' : 'White days',
                          icon: Icons.auto_awesome_outlined,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    date,
                    style: TextStyle(color: palette.ink, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          phase,
                          style: TextStyle(color: palette.terracotta, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        isArabic ? 'الإضاءة $illumination٪' : '$illumination% illumination',
                        style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                  for (final highlight in highlights) ...[
                    const SizedBox(height: 8),
                    Text(
                      highlight,
                      style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.45),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 22),

        // 3. اللوحة الطباعية الطينية لآية اليوم (مساحة رحبة مع إضاءة شعاعية وخط عقيقي جانبي)
        Container(
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: palette.carmine, width: 3.5),
            ),
            gradient: RadialGradient(
              center: AlignmentDirectional.centerStart,
              radius: 1.4,
              colors: [palette.glowCenter, Colors.transparent],
            ),
          ),
          padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SanctuaryPill(
                    palette: palette,
                    label: isArabic ? 'آية وتأمّل • الشرح ٩٤:٥' : 'Verse of the Day • 94:5',
                    icon: Icons.auto_stories_outlined,
                  ),
                  IconButton(
                    onPressed: () => AndroidNativeBridge.shareLocalNoteOrFile(
                      title: isArabic ? 'سَكِينَة — آية اليوم' : 'Sakeenah — Verse',
                      content: '${verseOfDay.uthmaniText}\n\n${verseOfDay.tafsirAr}',
                      fileName: 'verse_of_the_day.txt',
                    ),
                    icon: Icon(Icons.ios_share_rounded, size: 19, color: palette.inkMuted),
                    tooltip: isArabic ? 'مشاركة' : 'Share',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                verseOfDay.uthmaniText,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: 27,
                  height: 1.85,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isArabic ? verseOfDay.tafsirAr : verseOfDay.translationEn,
                style: TextStyle(
                  color: palette.inkMuted,
                  fontSize: 14.5,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      if (playingSurah == verseOfDay.surahNumber &&
                          playingAyah == verseOfDay.ayahNumber) {
                        AndroidNativeBridge.toggleQuranAudio();
                      } else {
                        AndroidNativeBridge.playQuranAudio(
                          surahNumber: verseOfDay.surahNumber,
                          ayahNumber: verseOfDay.ayahNumber,
                          audioUrl:
                              'https://cdn.islamic.network/quran/audio/128/ar.alafasy/${verseOfDay.globalNumber}.mp3',
                          reciterArabicName: 'مشاري راشد العفاسي',
                          reciterId: 'ar.alafasy',
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.celestial,
                      foregroundColor: palette.isDark ? palette.canvas : Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    icon: Icon(
                      isAudioPlaying && playingSurah == verseOfDay.surahNumber
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(isArabic ? 'استماع للتلاوة' : 'Listen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onOpenSurah(lastSurah.number),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.ink,
                      side: BorderSide(color: palette.hairline),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    icon: Icon(Icons.bookmark_border_rounded, size: 18, color: palette.terracotta),
                    label: Text(
                      isArabic ? 'متابعة ${lastSurah.nameAr}' : 'Resume ${lastSurah.nameEn}',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SwissHairline(palette: palette),
        const SizedBox(height: 18),

        // 4. تقسيم سويسري لا متناظر: التسبيح + آخر ورد قرآني
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: SanctuaryCanvasBlock(
                  palette: palette,
                  elevated: true,
                  onTap: () => onNavigateTab(3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isArabic ? 'التسبيح اللمسي' : 'Tactile Tasbih',
                        style: TextStyle(color: palette.inkMuted, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$tasbihCount',
                        style: TextStyle(
                          color: palette.carmine,
                          fontSize: 40,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isArabic ? 'افتح الرواق اللمسي ←' : 'Open Sanctuary →',
                        style: TextStyle(color: palette.terracotta, fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 6,
                child: SanctuaryCanvasBlock(
                  palette: palette,
                  onTap: () => onOpenSurah(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '018',
                            style: TextStyle(
                              color: palette.terracotta,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Icon(Icons.menu_book_rounded, color: palette.inkMuted, size: 20),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isArabic ? 'سورة الكهف' : 'Surah Al-Kahf',
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        isArabic ? 'قراءة صامتة دون إنترنت' : 'Zen Offline Reading',
                        style: TextStyle(color: palette.inkMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 5. الذكر المختار بأسلوب تحريري صامت
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          onTap: () => onNavigateTab(3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SanctuaryPill(
                    palette: palette,
                    label: isArabic ? featuredDhikr.titleAr : featuredDhikr.titleEn,
                    icon: Icons.spa_outlined,
                  ),
                  Text(
                    '${featuredDhikr.recommendedCount}x',
                    style: TextStyle(
                      color: palette.inkSubtle,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                featuredDhikr.arabicText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.ink, fontSize: 17.5, height: 1.75),
              ),
              const SizedBox(height: 8),
              SwissHairline(palette: palette),
              const SizedBox(height: 8),
              Text(
                featuredDhikr.sourceCitation,
                style: TextStyle(color: palette.inkSubtle, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
