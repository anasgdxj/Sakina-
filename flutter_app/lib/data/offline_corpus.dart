import 'dart:math' as math;

class OfflineSurah {
  final int number;
  final String nameAr;
  final String nameEn;
  final String revelationType;
  final int ayahCount;
  final int pageStart;
  final List<OfflineAyah> ayahs;

  const OfflineSurah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.revelationType,
    required this.ayahCount,
    required this.pageStart,
    required this.ayahs,
  });
}

class OfflineAyah {
  final int surahNumber;
  final int ayahNumber;
  final int globalNumber;
  final String uthmaniText;
  final String tafsirAr;
  final String translationEn;
  final String translationTr;
  final int page;
  final int juz;
  final int hizbQuarter;

  const OfflineAyah({
    required this.surahNumber,
    required this.ayahNumber,
    required this.globalNumber,
    required this.uthmaniText,
    required this.tafsirAr,
    required this.translationEn,
    this.translationTr = '',
    this.page = 0,
    this.juz = 0,
    this.hizbQuarter = 0,
  });
}

class OfflineDhikr {
  final String id;
  final String category;
  final String titleAr;
  final String titleEn;
  final String arabicText;
  final int recommendedCount;
  final String sourceCitation;

  const OfflineDhikr({
    required this.id,
    required this.category,
    required this.titleAr,
    required this.titleEn,
    required this.arabicText,
    required this.recommendedCount,
    required this.sourceCitation,
  });
}

class PrayerTimeSlot {
  final String id;
  final String nameAr;
  final String nameEn;
  final String formattedTime;
  final int minutesOfDay;

  const PrayerTimeSlot({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.formattedTime,
    required this.minutesOfDay,
  });
}

class SakeenahOfflineCorpus {
  static const List<OfflineSurah> coreSurahs = [
    OfflineSurah(
      number: 1,
      nameAr: 'الفاتحة',
      nameEn: 'Al-Fatihah',
      revelationType: 'مكية',
      ayahCount: 7,
      pageStart: 1,
      ayahs: [
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 1,
          globalNumber: 1,
          uthmaniText: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          tafsirAr: 'أبتدئ قراءة القرآن باسم الله مستعيناً به؛ الرحمن ذي الرحمة العامة، الرحيم بالمؤمنين.',
          translationEn: 'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 2,
          globalNumber: 2,
          uthmaniText: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
          tafsirAr: 'الثناء الكامل على الله بصفاته الحسنى ونعمه الظاهرة والباطنة.',
          translationEn: 'All praise is due to Allah, Lord of the worlds.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 3,
          globalNumber: 3,
          uthmaniText: 'الرَّحْمَٰنِ الرَّحِيمِ',
          tafsirAr: 'الرحمن الذي وسعت رحمته جميع الخلق، الرحيم بالمؤمنين.',
          translationEn: 'The Entirely Merciful, the Especially Merciful.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 4,
          globalNumber: 4,
          uthmaniText: 'مَالِكِ يَوْمِ الدِّينِ',
          tafsirAr: 'وهو سبحانه وحده مالك يوم الجزاء والحساب.',
          translationEn: 'Sovereign of the Day of Recompense.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 5,
          globalNumber: 5,
          uthmaniText: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
          tafsirAr: 'نخصك وحدك بالعبادة ولا نعبد غيرك، ونستعين بك وحدك في جميع أمورنا.',
          translationEn: 'It is You we worship and You we ask for help.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 6,
          globalNumber: 6,
          uthmaniText: 'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
          tafsirAr: 'دُلَّنا وأرشدنا وثبتنا على الطريق الواضح الموصل إلى رضاك.',
          translationEn: 'Guide us to the straight path.',
        ),
        OfflineAyah(
          surahNumber: 1,
          ayahNumber: 7,
          globalNumber: 7,
          uthmaniText: 'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
          tafsirAr: 'طريق الذين أنعمت عليهم من النبيين والصديقين والشهداء والصالحين.',
          translationEn: 'The path of those upon whom You have bestowed favor.',
        ),
      ],
    ),
    OfflineSurah(
      number: 18,
      nameAr: 'الكهف',
      nameEn: 'Al-Kahf',
      revelationType: 'مكية',
      ayahCount: 110,
      pageStart: 293,
      ayahs: [
        OfflineAyah(
          surahNumber: 18,
          ayahNumber: 1,
          globalNumber: 2141,
          uthmaniText: 'الْحَمْدُ لِلَّهِ الَّذِي أَنزَلَ عَلَىٰ عَبْدِهِ الْكِتَابَ وَلَمْ يَجْعَل لَّهُ عِوَجَا ۜ',
          tafsirAr: 'الثناء الكامل على الله الذي أنزل القرآن على عبده ورسوله محمد ﷺ مستقيماً بلا اعوجاج.',
          translationEn: 'All praise is due to Allah, who has sent down upon His Servant the Book.',
        ),
        OfflineAyah(
          surahNumber: 18,
          ayahNumber: 10,
          globalNumber: 2150,
          uthmaniText: 'إِذْ أَوَى الْفِتْيَةُ إِلَى الْكَهْفِ فَقَالُوا رَبَّنَا آتِنَا مِن لَّدُنكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا',
          tafsirAr: 'دعاء الفتية المؤمنين حين لجأوا إلى الكهف سائلين الله الرحمة والرشد.',
          translationEn: 'Our Lord, grant us from Yourself mercy and prepare for us right guidance.',
        ),
      ],
    ),
    OfflineSurah(
      number: 67,
      nameAr: 'الملك',
      nameEn: 'Al-Mulk',
      revelationType: 'مكية',
      ayahCount: 30,
      pageStart: 562,
      ayahs: [
        OfflineAyah(
          surahNumber: 67,
          ayahNumber: 1,
          globalNumber: 5242,
          uthmaniText: 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
          tafsirAr: 'تعاظم شأن الله وكثرت خيراته وبركته، الذي بيده ملك الدنيا والآخرة.',
          translationEn: 'Blessed is He in whose hand is dominion, and He is over all things competent.',
        ),
        OfflineAyah(
          surahNumber: 67,
          ayahNumber: 2,
          globalNumber: 5243,
          uthmaniText: 'الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا ۚ وَهُوَ الْعَزِيزُ الْغَفُورُ',
          tafsirAr: 'الذي خلق الموت والحياة ليختبركم أيكم أخلص وأصوب عملاً بطاعة الله.',
          translationEn: 'He who created death and life to test which of you is best in deed.',
        ),
      ],
    ),
    OfflineSurah(
      number: 94,
      nameAr: 'الشرح',
      nameEn: 'Ash-Sharh',
      revelationType: 'مكية',
      ayahCount: 8,
      pageStart: 596,
      ayahs: [
        OfflineAyah(
          surahNumber: 94,
          ayahNumber: 5,
          globalNumber: 6095,
          uthmaniText: 'فَإِنَّ مَعَ الْعُسْرِ يُسْرًا',
          tafsirAr: 'فإن مع الضيق والشدة فرجاً وسعة وتيسيراً.',
          translationEn: 'For indeed, with hardship will be ease.',
        ),
        OfflineAyah(
          surahNumber: 94,
          ayahNumber: 6,
          globalNumber: 6096,
          uthmaniText: 'إِنَّ مَعَ الْعُسْرِ يُسْرًا',
          tafsirAr: 'تأكيد وبشرى ربانية أن اليسر مصاحب للعسر.',
          translationEn: 'Indeed, with hardship will be ease.',
        ),
      ],
    ),
    OfflineSurah(
      number: 103,
      nameAr: 'العصر',
      nameEn: 'Al-Asr',
      revelationType: 'مكية',
      ayahCount: 3,
      pageStart: 601,
      ayahs: [
        OfflineAyah(
          surahNumber: 103,
          ayahNumber: 1,
          globalNumber: 6177,
          uthmaniText: 'وَالْعَصْرِ',
          tafsirAr: 'أقسم الله بالزمان على أن الإنسان في خسران إلا من اتصف بالإيمان والعمل الصالح.',
          translationEn: 'By time,',
        ),
        OfflineAyah(
          surahNumber: 103,
          ayahNumber: 2,
          globalNumber: 6178,
          uthmaniText: 'إِنَّ الْإِنسَانَ لَفِي خُسْرٍ',
          tafsirAr: 'إن بني آدم لفي هلكة ونقصان.',
          translationEn: 'Indeed, mankind is in loss,',
        ),
        OfflineAyah(
          surahNumber: 103,
          ayahNumber: 3,
          globalNumber: 6179,
          uthmaniText: 'إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ',
          tafsirAr: 'إلا الذين آمنوا بالله وعملوا الصالحات وأوصى بعضهم بعضاً بالحق والصبر.',
          translationEn: 'Except for those who have believed and done righteous deeds.',
        ),
      ],
    ),
    OfflineSurah(
      number: 112,
      nameAr: 'الإخلاص',
      nameEn: 'Al-Ikhlas',
      revelationType: 'مكية',
      ayahCount: 4,
      pageStart: 604,
      ayahs: [
        OfflineAyah(
          surahNumber: 112,
          ayahNumber: 1,
          globalNumber: 6222,
          uthmaniText: 'قُلْ هُوَ اللَّهُ أَحَدٌ',
          tafsirAr: 'هو الله الواحد الأحد المتفرد بالكمال.',
          translationEn: 'Say, "He is Allah, [who is] One,',
        ),
        OfflineAyah(
          surahNumber: 112,
          ayahNumber: 2,
          globalNumber: 6223,
          uthmaniText: 'اللَّهُ الصَّمَدُ',
          tafsirAr: 'المقصود في الحوائج كلها، الغني عن خلقه.',
          translationEn: 'Allah, the Eternal Refuge.',
        ),
        OfflineAyah(
          surahNumber: 112,
          ayahNumber: 3,
          globalNumber: 6224,
          uthmaniText: 'لَمْ يَلِدْ وَلَمْ يُولَدْ',
          tafsirAr: 'لم يلد أحداً ولم يولد من أحد.',
          translationEn: 'He neither begets nor is born,',
        ),
        OfflineAyah(
          surahNumber: 112,
          ayahNumber: 4,
          globalNumber: 6225,
          uthmaniText: 'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
          tafsirAr: 'وليس له مثيل ولا نظير أبداً.',
          translationEn: 'Nor is there to Him any equivalent."',
        ),
      ],
    ),
  ];

  static const List<OfflineDhikr> verifiedAdhkar = [
    OfflineDhikr(
      id: 'morning_sayyid',
      category: 'MORNING',
      titleAr: 'سيد الاستغفار',
      titleEn: 'Master Supplication for Forgiveness',
      arabicText: 'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
      recommendedCount: 1,
      sourceCitation: 'صحيح البخاري (6306)',
    ),
    OfflineDhikr(
      id: 'morning_hasbi',
      category: 'MORNING',
      titleAr: 'الكفاية والتوكل',
      titleEn: 'Sufficiency in Allah',
      arabicText: 'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
      recommendedCount: 7,
      sourceCitation: 'سورة التوبة: 129 / سنن أبي داود (5081)',
    ),
    OfflineDhikr(
      id: 'evening_bismillah',
      category: 'EVENING',
      titleAr: 'الحصن من كل سوء',
      titleEn: "Protection by Allah's Name",
      arabicText: 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
      recommendedCount: 3,
      sourceCitation: 'سنن أبي داود (5088)',
    ),
    OfflineDhikr(
      id: 'post_prayer_tasbih',
      category: 'POST_PRAYER',
      titleAr: 'التسبيح بعد الصلاة',
      titleEn: 'Post-Prayer Tasbih',
      arabicText: 'سُبْحَانَ اللَّهِ (33)، وَالْحَمْدُ لِلَّهِ (33)، وَاللَّهُ أَكْبَرُ (33)، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      recommendedCount: 33,
      sourceCitation: 'صحيح مسلم (597)',
    ),
  ];

  static const List<PrayerTimeSlot> defaultMakkahSchedule = [
    PrayerTimeSlot(id: 'FAJR', nameAr: 'الفجر', nameEn: 'Fajr', formattedTime: '04:42', minutesOfDay: 282),
    PrayerTimeSlot(id: 'SUNRISE', nameAr: 'الشروق', nameEn: 'Sunrise', formattedTime: '06:01', minutesOfDay: 361),
    PrayerTimeSlot(id: 'DHUHR', nameAr: 'الظهر', nameEn: 'Dhuhr', formattedTime: '12:22', minutesOfDay: 742),
    PrayerTimeSlot(id: 'ASR', nameAr: 'العصر', nameEn: 'Asr', formattedTime: '15:46', minutesOfDay: 946),
    PrayerTimeSlot(id: 'MAGHRIB', nameAr: 'المغرب', nameEn: 'Maghrib', formattedTime: '18:38', minutesOfDay: 1118),
    PrayerTimeSlot(id: 'ISHA', nameAr: 'العشاء', nameEn: 'Isha', formattedTime: '20:08', minutesOfDay: 1208),
  ];

  static PrayerTimeSlot nextPrayerForNow(DateTime now) {
    final nowMin = now.hour * 60 + now.minute;
    for (final p in defaultMakkahSchedule) {
      if (p.id != 'SUNRISE' && p.minutesOfDay > nowMin) return p;
    }
    return defaultMakkahSchedule.first;
  }

  static double qiblaBearing(double latitude, double longitude) {
    const kaabaLat = 21.422487 * math.pi / 180.0;
    const kaabaLng = 39.826206 * math.pi / 180.0;
    final latRad = latitude * math.pi / 180.0;
    final dLng = kaabaLng - (longitude * math.pi / 180.0);
    final y = math.sin(dLng);
    final x = math.cos(latRad) * math.tan(kaabaLat) - math.sin(latRad) * math.cos(dLng);
    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
  }
}
