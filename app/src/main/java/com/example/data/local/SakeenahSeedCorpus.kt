package com.example.data.local

object SakeenahSeedCorpus {

    val coreVerifiedAyahs: List<AyahEntity> = listOf(
        // Surah 1: Al-Fatihah (Complete 7 Ayahs)
        AyahEntity(
            "1:1", 1, 1, 1,
            "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
            "أبتدئ قراءة القرآن باسم الله مستعيناً به، (اللهِ) علم على الرب معبود بحق، (الرَّحْمَٰنِ) ذي الرحمة العامة، (الرَّحِيمِ) ذي الرحمة الخاصة بالمؤمنين.",
            "In the name of Allah, the Entirely Merciful, the Especially Merciful.",
            "Rahmân ve Rahîm olan Allah'ın adıyla.",
            1, 1, 1
        ),
        AyahEntity(
            "1:2", 1, 2, 2,
            "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
            "الثناء الكامل على الله بصفاته الحسنى ونعمه الظاهرة والباطنة، وهو مالك كل شيء ومربيه.",
            "All praise is due to Allah, Lord of the worlds -",
            "Hamd, âlemlerin Rabbi Allah'a mahsustur.",
            1, 1, 1
        ),
        AyahEntity(
            "1:3", 1, 3, 3,
            "الرَّحْمَٰنِ الرَّحِيمِ",
            "الرحمن الذي وسعت رحمته جميع الخلق، الرحيم بالمؤمنين.",
            "The Entirely Merciful, the Especially Merciful,",
            "O, Rahmân'dır ve Rahîm'dir.",
            1, 1, 1
        ),
        AyahEntity(
            "1:4", 1, 4, 4,
            "مَالِكِ يَوْمِ الدِّينِ",
            "وهو سبحانه وحده مالك يوم الجزاء والحساب، وهو يوم القيامة.",
            "Sovereign of the Day of Recompense.",
            "Din (hesap) gününün mâlikidir.",
            1, 1, 1
        ),
        AyahEntity(
            "1:5", 1, 5, 5,
            "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
            "نخصك وحدك بالعبادة ولا نعبد غيرك، ونستعين بك وحدك في جميع أمورنا.",
            "It is You we worship and You we ask for help.",
            "Yalnız sana ibadet eder ve yalnız senden yardım dileriz.",
            1, 1, 1
        ),
        AyahEntity(
            "1:6", 1, 6, 6,
            "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ",
            "دُلَّنا وأرشدنا وثبّتنا على الطريق الواضح الموصل إلى رضاك وجنتك، وهو الإسلام.",
            "Guide us to the straight path -",
            "Bizi dosdoğru yola ilet;",
            1, 1, 1
        ),
        AyahEntity(
            "1:7", 1, 7, 7,
            "صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ",
            "طريق الذين أنعمت عليهم من النبيين والصديقين والشهداء والصالحين، غير طريق المغضوب عليهم الذين عرفوا الحق ولم يعملوا به، ولا طريق الضالين عن الحق بجهلهم.",
            "The path of those upon whom You have bestowed favor, not of those who have evoked Your anger or of those who are astray.",
            "Kendilerine nimet verdiklerinin yoluna; gazaba uğrayanların ve sapkınların yoluna değil.",
            1, 1, 1
        ),
        // Surah 2:255 (Ayat al-Kursi)
        AyahEntity(
            "2:255", 2, 255, 262,
            "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ",
            "أعظم آية في كتاب الله، تقرر توحيد الله وكماله المطلق: الحياة الكاملة والقيومية على كل الخلق، والعلم المحيط، والسلطان الشامل.",
            "Allah - there is no deity except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep...",
            "Allah, O'ndan başka ilah yoktur; diridir, her şeyin varlığı O'na bağlı ve dayalıdır...",
            3, 42, 17
        ),
        // Surah 13:28
        AyahEntity(
            "13:28", 13, 28, 1735,
            "الَّذِينَ آمَنُوا وَتَطْمَئِنُّ قُلُوبُهُم بِذِكْرِ اللَّهِ ۗ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
            "الذين اهتدوا إلى الإيمان بالله وتستريح قلوبهم وتسكن بتلاوة كتابه وذكره؛ ألا بذكر الله وحده تسكن القلوب وتطمئن.",
            "Those who have believed and whose hearts are assured by the remembrance of Allah. Unquestionably, by the remembrance of Allah hearts are assured.",
            "Onlar iman edenler ve gönülleri Allah'ın zikriyle sükûnete erenlerdir. Biliniz ki kalpler ancak Allah'ı anmakla huzur bulur.",
            13, 252, 101
        ),
        // Surah 94: Ash-Sharh (Complete 8 Ayahs)
        AyahEntity(
            "94:1", 94, 1, 6091,
            "أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ",
            "ألم نوسع لك يا محمد صدرك بالإيمان والحكمة والنبوة؟",
            "Did We not expand for you, [O Muhammad], your breast?",
            "Biz senin göğsünü açıp genişletmedik mi?",
            30, 596, 239
        ),
        AyahEntity(
            "94:2", 94, 2, 6092,
            "وَوَضَعْنَا عَنكَ وِزْرَكَ",
            "وحططنا عنك حملك الذي أثقلك؟",
            "And We removed from you your burden",
            "Senden yükünü indirmedik mi?",
            30, 596, 239
        ),
        AyahEntity(
            "94:3", 94, 3, 6093,
            "الَّذِي أَنقَضَ ظَهْرَكَ",
            "الذي أثقل ظهرك وأتعبه؟",
            "Which had weighed upon your back",
            "O yük ki sırtını bükmüştü.",
            30, 596, 239
        ),
        AyahEntity(
            "94:4", 94, 4, 6094,
            "وَرَفَعْنَا لَكَ ذِكْرَكَ",
            "وجعلنا لك الثناء العالي ورفعنا ذكرك في العالمين مع ذكر الله.",
            "And raised high for you your repute.",
            "Senin şanını yüceltmedik mi?",
            30, 596, 239
        ),
        AyahEntity(
            "94:5", 94, 5, 6095,
            "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا",
            "فإن مع الضيق والشدة فرجاً وسعة.",
            "For indeed, with hardship [will be] ease.",
            "Şüphesiz güçlükle beraber bir kolaylık vardır.",
            30, 596, 239
        ),
        AyahEntity(
            "94:6", 94, 6, 6096,
            "إِنَّ مَعَ الْعُسْرِ يُسْرًا",
            "إن مع العسر يسراً؛ تأكيد وبشرى من الله لعباده.",
            "Indeed, with hardship [will be] ease.",
            "Gerçekten güçlükle beraber bir kolaylık vardır.",
            30, 596, 239
        ),
        AyahEntity(
            "94:7", 94, 7, 6097,
            "فَإِذَا فَرَغْتَ فَانصَبْ",
            "فإذا فرغت من أمور الدنيا وأشغالها فاجتهد في العبادة والدعاء.",
            "So when you have finished [your duties], then stand up [for worship].",
            "Öyleyse bir işi bitirince diğerine koyul.",
            30, 596, 239
        ),
        AyahEntity(
            "94:8", 94, 8, 6098,
            "وَإِلَىٰ رَبِّكَ فَارْغَب",
            "وإلى ربك وحده توجّه بقلبك ورغبتك.",
            "And to your Lord direct [your] longing.",
            "Ve yalnız Rabbine yönel.",
            30, 596, 239
        ),
        // Surah 103: Al-Asr (Complete 3 Ayahs)
        AyahEntity(
            "103:1", 103, 1, 6177,
            "وَالْعَصْرِ",
            "أقسم الله بالدهر والزمان على أن الإنسان في خسران إلا من اتصف بصفات النجاة.",
            "By time,",
            "Asra yemin olsun ki,",
            30, 601, 240
        ),
        AyahEntity(
            "103:2", 103, 2, 6178,
            "إِنَّ الْإِنسَانَ لَفِي خُسْرٍ",
            "إن بني آدم لفي هلكة ونقصان.",
            "Indeed, mankind is in loss,",
            "İnsan gerçekten ziyan içindedir.",
            30, 601, 240
        ),
        AyahEntity(
            "103:3", 103, 3, 6179,
            "إِلَّا الَّذِينَ آمَنُوا وَعَمِلُوا الصَّالِحَاتِ وَتَوَاصَوْا بِالْحَقِّ وَتَوَاصَوْا بِالصَّبْرِ",
            "إلا الذين آمنوا بالله وعملوا الأعمال الصالحة، وأوصى بعضهم بعضاً بالحق والصبر عليه.",
            "Except for those who have believed and done righteous deeds and advised each other to truth and advised each other to patience.",
            "Ancak iman edip salih amel işleyenler, birbirlerine hakkı ve sabrı tavsiye edenler müstesnadır.",
            30, 601, 240
        ),
        // Surah 112: Al-Ikhlas (Complete 4 Ayahs)
        AyahEntity(
            "112:1", 112, 1, 6222,
            "قُلْ هُوَ اللَّهُ أَحَدٌ",
            "قل أيها النبي: هو الله الواحد الأحد المتفرد بالكمال والأسماء الحسنى.",
            "Say, \"He is Allah, [who is] One,",
            "De ki: O, Allah'tır, bir tektir.",
            30, 604, 240
        ),
        AyahEntity(
            "112:2", 112, 2, 6223,
            "اللَّهُ الصَّمَدُ",
            "الله المقصود في جميع الحوائج، الكامل في غناه عن خلقه.",
            "Allah, the Eternal Refuge.",
            "Allah Samed'dir (her şey O'na muhtaçtır, O hiçbir şeye muhtaç değildir).",
            30, 604, 240
        ),
        AyahEntity(
            "112:3", 112, 3, 6224,
            "لَمْ يَلِدْ وَلَمْ يُولَدْ",
            "لم يلد أحداً وليس له ولد، ولم يولد من أحد.",
            "He neither begets nor is born,",
            "O doğurmamış ve doğurulmamıştır.",
            30, 604, 240
        ),
        AyahEntity(
            "112:4", 112, 4, 6225,
            "وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ",
            "ولم يكن له مثيل ولا نظير ولا شبيه من خلقه أبداً.",
            "Nor is there to Him any equivalent.\"",
            "O'nun hiçbir dengi yoktur.",
            30, 604, 240
        ),
        // Surah 113: Al-Falaq (Complete 5 Ayahs)
        AyahEntity(
            "113:1", 113, 1, 6226,
            "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ",
            "قل: أعتصم وأتحصن برب الصبح.",
            "Say, \"I seek refuge in the Lord of daybreak",
            "De ki: Sabahın Rabbine sığınırım,",
            30, 604, 240
        ),
        AyahEntity(
            "113:2", 113, 2, 6227,
            "مِن شَرِّ مَا خَلَقَ",
            "من شر جميع المخلوقات وأذاها.",
            "From the evil of that which He created",
            "Yarattığı şeylerin şerrinden,",
            30, 604, 240
        ),
        AyahEntity(
            "113:3", 113, 3, 6228,
            "وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ",
            "ومن شر الليل المظلم إذا دخل واشتد ظلامه.",
            "And from the evil of darkness when it settles",
            "Karanlığı çöktüğü zaman gecenin şerrinden,",
            30, 604, 240
        ),
        AyahEntity(
            "113:4", 113, 4, 6229,
            "وَمِن شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ",
            "ومن شر السواحر اللاتي ينفثن في العقد.",
            "And from the evil of the blowers in knots",
            "Düğümlere üfleyen büyücülerin şerrinden,",
            30, 604, 240
        ),
        AyahEntity(
            "113:5", 113, 5, 6230,
            "وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ",
            "ومن شر الحاسد الذي يتمنى زوال النعمة عن غيره.",
            "And from the evil of an envier when he envies.\"",
            "Ve haset ettiği zaman hasetçinin şerrinden.",
            30, 604, 240
        ),
        // Surah 114: An-Nas (Complete 6 Ayahs)
        AyahEntity(
            "114:1", 114, 1, 6231,
            "قُلْ أَعُوذُ بِرَبِّ النَّاسِ",
            "قل: أستجير وأعتصم برب الناس ومربيهم.",
            "Say, \"I seek refuge in the Lord of mankind,",
            "De ki: İnsanların Rabbine sığınırım,",
            30, 604, 240
        ),
        AyahEntity(
            "114:2", 114, 2, 6232,
            "مَلِكِ النَّاسِ",
            "مالك جميع الناس المتصرف فيهم.",
            "The Sovereign of mankind.",
            "İnsanların hükümdarına,",
            30, 604, 240
        ),
        AyahEntity(
            "114:3", 114, 3, 6233,
            "إِلَٰهِ النَّاسِ",
            "معبود الناس بحق وحده لا شريك له.",
            "The God of mankind,",
            "İnsanların ilahına,",
            30, 604, 240
        ),
        AyahEntity(
            "114:4", 114, 4, 6234,
            "مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ",
            "من شر الشيطان الذي يوسوس ثم يختفي عند ذكر الله.",
            "From the evil of the retreating whisperer -",
            "İnsana vesvese verip sinen şeytanın şerrinden;",
            30, 604, 240
        ),
        AyahEntity(
            "114:5", 114, 5, 6235,
            "الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ",
            "الذي يلقي الوساوس والشكوك في قلوب الناس.",
            "Who whispers [evil] into the breasts of mankind -",
            "O ki insanların göğüslerine vesvese verir,",
            30, 604, 240
        ),
        AyahEntity(
            "114:6", 114, 6, 6236,
            "مِنَ الْجِنَّةِ وَالنَّاسِ",
            "من شياطين الجن وشياطين الإنس.",
            "From among the jinn and mankind.\"",
            "Gerek cinlerden, gerek insanlardan.",
            30, 604, 240
        ),
        // Surah 18: Al-Kahf (Opening 10 Ayahs — Blessed Friday Sunnah offline ready)
        AyahEntity(
            "18:1", 18, 1, 2141,
            "الْحَمْدُ لِلَّهِ الَّذِي أَنزَلَ عَلَىٰ عَبْدِهِ الْكِتَابَ وَلَمْ يَجْعَل لَّهُ عِوَجَا ۜ",
            "الثناء الكامل على الله الذي أنزل القرآن على عبده ورسوله محمد ﷺ، ولم يجعل فيه ميلاً عن الحق ولا تناقضاً.",
            "All praise is due to Allah, who has sent down upon His Servant the Book and has not made therein any deviance.",
            "Hamd, kuluna Kitab'ı indiren ve onda hiçbir eğrilik kılmayan Allah'a mahsustur.",
            15, 293, 117
        ),
        AyahEntity(
            "18:2", 18, 2, 2142,
            "قَيِّمًا لِّيُنذِرَ بَأْسًا شَدِيدًا مِّن لَّدُنْهُ وَيُبَشِّرَ الْمُؤْمِنِينَ الَّذِينَ يَعْمَلُونَ الصَّالِحَاتِ أَنَّ لَهُمْ أَجْرًا حَسَنًا",
            "كتاباً مستقيماً لا اختلاف فيه، لينذر الكافرين عذاباً شديداً من عنده، ويبشر المؤمنين العاملين للصالحات أن لهم الجنة.",
            "[He has made it] straight, to warn of severe punishment from Him and to give good tidings to the believers who do righteous deeds that they will have a good reward",
            "Dosdoğru bir kitap olarak; katından gelecek çetin bir azaba karşı uyarmak ve salih amel işleyen müminlere güzel bir mükâfat olduğunu müjdelemek için.",
            15, 293, 117
        ),
        AyahEntity(
            "18:3", 18, 3, 2143,
            "مَّاكِثِينَ فِيهِ أَبَدًا",
            "مقيمين في هذا النعيم المقيم لا يزول عنهم ولا يزولون عنه أبداً.",
            "In which they will remain forever",
            "Orada ebedî olarak kalacaklardır.",
            15, 293, 117
        ),
        AyahEntity(
            "18:4", 18, 4, 2144,
            "وَيُنذِرَ الَّذِينَ قَالُوا اتَّخَذَ اللَّهُ وَلَدًا",
            "ولينذر الذين افتروا على الله وزعموا أن له ولداً، تعالى الله وتنزه عن ذلك.",
            "And to warn those who say, \"Allah has taken a son.\"",
            "Ve 'Allah çocuk edindi' diyenleri uyarmak için.",
            15, 293, 117
        ),
        AyahEntity(
            "18:5", 18, 5, 2145,
            "مَّا لَهُم بِهِ مِنْ عِلْمٍ وَلَا لِآبَائِهِمْ ۚ كَبُرَتْ كَلِمَةً تَخْرُجُ مِنْ أَفْوَاهِهِمْ ۚ إِن يَقُولُونَ إِلَّا كَذِبًا",
            "ليس لهم علم ولا حجة بما قالوه، ولا لأسلافهم الذين قلدوا باطلهم؛ عظمت تلك المقالة قبحاً وكذباً.",
            "They have no knowledge of it, nor had their fathers. Grave is the word that comes out of their mouths; they speak not except a lie.",
            "Ne onların ne de atalarının buna dair hiçbir bilgisi yoktur. Ağızlarından çıkan söz ne büyüktür! Yalandan başka bir şey söylemiyorlar.",
            15, 293, 117
        ),
        AyahEntity(
            "18:6", 18, 6, 2146,
            "فَلَعَلَّكَ بَاخِعٌ نَّفْسَكَ عَلَىٰ آثَارِهِمْ إِن لَّمْ يُؤْمِنُوا بِهَٰذَا الْحَدِيثِ أَسَفًا",
            "فلعلك يا محمد مهلك نفسك حزناً وأسفاً على إعراضهم إن لم يؤمنوا بهذا القرآن؛ فلا تحزن عليهم.",
            "Then perhaps you would kill yourself through grief over them, [O Muhammad], if they do not believe in this message, [and] out of sorrow.",
            "Bu söze (Kur'an'a) inanmazlarsa, arkalarından üzüntüyle neredeyse kendini tüketeceksin!",
            15, 294, 117
        ),
        AyahEntity(
            "18:7", 18, 7, 2147,
            "إِنَّا جَعَلْنَا مَا عَلَى الْأَرْضِ زِينَةً لَّهَا لِنَبْلُوَهُمْ أَيُّهُمْ أَحْسَنُ عَمَلًا",
            "إنا جعلنا ما على وجه الأرض من زينة ومتاع اختباراً للناس لننظر أيهم أخلص وأصوب عملاً بطاعة الله.",
            "Indeed, We have made that which is on the earth adornment for it that We may test them [as to] which of them is best in deed.",
            "Şüphesiz biz, yeryüzündeki şeyleri ona bir süs yaptık ki, insanların hangisinin daha güzel amel edeceğini deneyelim.",
            15, 294, 117
        ),
        AyahEntity(
            "18:8", 18, 8, 2148,
            "وَإِنَّا لَجَاعِلُونَ مَا عَلَيْهَا صَعِيدًا جُرُزًا",
            "وإنا لمصيرون ما فوق الأرض عند انقضائها تراباً يابساً لا نبات فيه ولا بناء.",
            "And indeed, We will make that which is upon it [into] a barren ground.",
            "Ve elbette biz, onun üzerindeki her şeyi kupkuru, çorak bir toprak hâline getireceğiz.",
            15, 294, 117
        ),
        AyahEntity(
            "18:9", 18, 9, 2149,
            "أَمْ حَسِبْتَ أَنَّ أَصْحَابَ الْكَهْفِ وَالرَّقِيمِ كَانُوا مِنْ آيَاتِنَا عَجَبًا",
            "لا تظن أن قصة أصحاب الكهف واللوح المكتوب فيه أسماؤهم هي وحدها العجب من آياتنا، بل خلق السماوات والأرض أعجب.",
            "Or have you thought that the companions of the cave and the inscription were, among Our signs, a wonder?",
            "Yoksa sen Ashab-ı Kehf ve Rakîm'i şaşılacak ayetlerimizden mi sandın?",
            15, 294, 117
        ),
        AyahEntity(
            "18:10", 18, 10, 2150,
            "إِذْ أَوَى الْفِتْيَةُ إِلَى الْكَهْفِ فَقَالُوا رَبَّنَا آتِنَا مِن لَّدُنكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا",
            "اذكر حين لجأ الفتية المؤمنون إلى الغار فراراً بدينهم فقالوا: ربنا هب لنا من عندك رحمة تثبتنا بها، ويسّر لنا طريق الصواب.",
            "[Mention] when the youths retreated to the cave and said, \"Our Lord, grant us from Yourself mercy and prepare for us from our affair right guidance.\"",
            "Hani o gençler mağaraya sığınmışlar ve 'Rabbimiz! Bize katından bir rahmet ver ve işimizde bize doğruyu kolaylaştır' demişlerdi.",
            15, 294, 117
        ),
        // Surah 67: Al-Mulk (1-5 — Nightly Sunnah Recitation offline ready)
        AyahEntity(
            "67:1", 67, 1, 5242,
            "تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ",
            "تعاظم شأن الله وكثرت خيراته وبركته، الذي بيده ملك الدنيا والآخرة وتدبيرهما، وهو على كل شيء قدير.",
            "Blessed is He in whose hand is dominion, and He is over all things competent -",
            "Mülk elinde bulunan Allah ne yücedir! O, her şeye hakkıyla gücü yetendir.",
            29, 562, 225
        ),
        AyahEntity(
            "67:2", 67, 2, 5243,
            "الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا ۚ وَهُوَ الْعَزِيزُ الْغَفُورُ",
            "الذي خلق الموت والحياة ليختبركم أيها الناس: أيكم أخلص وأصوب عملاً؟ وهو العزيز الغالب، الغفور للتائبين.",
            "[He] who created death and life to test you [as to] which of you is best in deed - and He is the Exalted in Might, the Forgiving -",
            "Hanginizin daha güzel iş yapacağını denemek için ölümü ve hayatı yaratan O'dur. O, mutlak güç sahibidir, çok bağışlayandır.",
            29, 562, 225
        ),
        AyahEntity(
            "67:3", 67, 3, 5244,
            "الَّذِي خَلَقَ سَبْعَ سَمَاوَاتٍ طِبَاقًا ۖ مَّا تَرَىٰ فِي خَلْقِ الرَّحْمَٰنِ مِن تَفَاوُتٍ ۖ فَارْجِعِ الْبَصَرَ هَلْ تَرَىٰ مِن فُطُورٍ",
            "الذي خلق سبع سماوات متطابقة بعضها فوق بعض؛ لا ترى في خلق الرحمن اضطراباً ولا خللاً؛ فأعد نظرك: هل ترى فيها من شقوق؟",
            "[And] who created seven heavens in layers. You do not see in the creation of the Most Merciful any inconsistency. So return [your] vision to the sky, do you see any breaks?",
            "Yedi göğü birbiriyle tam bir uyum içinde yaratan O'dur. Rahmân'ın yaratışında hiçbir düzensizlik göremezsin. Gözünü çevir de bak, bir çatlak görüyor musun?",
            29, 562, 225
        ),
        AyahEntity(
            "67:4", 67, 4, 5245,
            "ثُمَّ ارْجِعِ الْبَصَرَ كَرَّتَيْنِ يَنقَلِبْ إِلَيْكَ الْبَصَرُ خَاسِئًا وَهُوَ حَسِيرٌ",
            "ثم أعد النظر مرة بعد مرة، يرجع إليك بصرك ذليلاً عاجزاً عن رؤية أي عيب، وهو كليل متعب.",
            "Then return [your] vision twice again. [Your] vision will return to you humbled while it is fatigued.",
            "Sonra gözünü iki kere daha çevir bak; gözün aradığı kusuru bulamadan yorgun ve bitkin hâlde sana dönecektir.",
            29, 562, 225
        ),
        AyahEntity(
            "67:5", 67, 5, 5246,
            "وَلَقَدْ زَيَّنَّا السَّمَاءَ الدُّنْيَا بِمَصَابِيحَ وَجَعَلْنَاهَا رُجُومًا لِّلشَّيَاطِينِ ۖ وَأَعْتَدْنَا لَهُمْ عَذَابَ السَّعِيرِ",
            "ولقد جملنا السماء القريبة من الأرض بالنجوم المضيئة، وجعلنا منها شهباً تحرق مسترقي السمع من الشياطين، وأعددنا لهم في الآخرة عذاب النار.",
            "And We have certainly beautified the nearest heaven with lamps and have made [from] them what is thrown at the devils and have prepared for them the punishment of the Blaze.",
            "Andolsun biz, en yakın göğü kandillerle süsledik; onları şeytanlara atılan taşlar yaptık ve onlara alevli ateş azabını hazırladık.",
            29, 562, 225
        )
    )

    val verifiedAdhkar: List<DhikrEntity> = listOf(
        DhikrEntity(
            id = "morning_sayyid",
            category = "MORNING",
            titleAr = "سيد الاستغفار",
            titleEn = "Master Supplication for Forgiveness",
            titleTr = "Seyyidü'l-İstiğfâr",
            arabicText = "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
            translationEn = "O Allah, You are my Lord, none has the right to be worshipped except You. You created me and I am Your servant... forgive me, for none forgives sins except You.",
            translationTr = "Allah'ım! Sen benim Rabbimsin, Senden başka ilah yoktur. Beni Sen yarattın ve ben Senin kulunum...",
            recommendedCount = 1,
            sourceCitation = "صحيح البخاري (6306)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "morning_asbahna",
            category = "MORNING",
            titleAr = "ذكر الصباح",
            titleEn = "Morning Remembrance of Sovereignty",
            titleTr = "Sabah Zikri",
            arabicText = "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
            translationEn = "We have reached the morning and at this very time all sovereignty belongs to Allah, and all praise is for Allah.",
            translationTr = "Sabaha erdik, mülk de Allah'a ait olarak sabahladı. Hamd Allah'a mahsustur.",
            recommendedCount = 1,
            sourceCitation = "صحيح مسلم (2723)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "morning_hasbi",
            category = "MORNING",
            titleAr = "الكفاية والتوكل",
            titleEn = "Sufficiency in Allah",
            titleTr = "Tevekkül Zikri",
            arabicText = "حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ",
            translationEn = "Allah is sufficient for me; there is no deity except Him. On Him I have relied, and He is the Lord of the Great Throne.",
            translationTr = "Allah bana yeter. O'ndan başka ilah yoktur. Yalnız O'na tevekkül ettim ve O, yüce Arş'ın Rabbidir.",
            recommendedCount = 7,
            sourceCitation = "سورة التوبة: 129 / سنن أبي داود (5081)",
            authenticityGrade = "قرآن كريم وأثر حسن"
        ),
        DhikrEntity(
            id = "evening_amsayna",
            category = "EVENING",
            titleAr = "ذكر المساء",
            titleEn = "Evening Remembrance of Sovereignty",
            titleTr = "Akşam Zikri",
            arabicText = "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
            translationEn = "We have reached the evening and all sovereignty belongs to Allah, and all praise is for Allah.",
            translationTr = "Akşama erdik, mülk de Allah'a ait olarak akşamladı. Hamd Allah'a mahsustur.",
            recommendedCount = 1,
            sourceCitation = "صحيح مسلم (2723)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "evening_bismillah",
            category = "EVENING",
            titleAr = "الحصن من كل سوء",
            titleEn = "Protection by Allah's Name",
            titleTr = "Korunma Zikri",
            arabicText = "بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ",
            translationEn = "In the name of Allah, with whose name nothing on earth or in heaven can cause harm, and He is the All-Hearing, All-Knowing.",
            translationTr = "İsmi sayesinde yerde ve gökte hiçbir şeyin zarar veremediği Allah'ın adıyla.",
            recommendedCount = 3,
            sourceCitation = "سنن أبي داود (5088)، الترمذي (3388)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "sleep_bismika",
            category = "SLEEP",
            titleAr = "دعاء النوم",
            titleEn = "Supplication Before Sleep",
            titleTr = "Uyku Duası",
            arabicText = "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا",
            translationEn = "In Your name, O Allah, I die and I live.",
            translationTr = "Allah'ım! Senin adınla ölür ve dirilirim.",
            recommendedCount = 1,
            sourceCitation = "صحيح البخاري (6324)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "wakeup_alhamdulillah",
            category = "WAKEUP",
            titleAr = "دعاء الاستيقاظ",
            titleEn = "Supplication Upon Waking",
            titleTr = "Uyanma Duası",
            arabicText = "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ",
            translationEn = "All praise is for Allah who gave us life after having taken it from us and unto Him is the resurrection.",
            translationTr = "Bizi öldürdükten sonra dirilten Allah'a hamdolsun. Dönüş O'nadır.",
            recommendedCount = 1,
            sourceCitation = "صحيح البخاري (6312)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "post_prayer_istighfar",
            category = "POST_PRAYER",
            titleAr = "الاستغفار والسلام بعد الصلاة",
            titleEn = "Post-Prayer Istighfar & Peace",
            titleTr = "Namaz Sonrası İstiğfar",
            arabicText = "أَسْتَغْفِرُ اللَّهَ (ثلاثاً)، اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ",
            translationEn = "I seek the forgiveness of Allah (3x). O Allah, You are Peace and from You comes peace. Blessed are You, O Owner of Majesty and Honor.",
            translationTr = "Allah'tan bağışlanma dilerim (3 kez). Allah'ım! Sen Selâm'sın, esenlik Sendendir.",
            recommendedCount = 3,
            sourceCitation = "صحيح مسلم (591)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "post_prayer_tasbih",
            category = "POST_PRAYER",
            titleAr = "التسبيح والتحميد والتكبير",
            titleEn = "Tasbih, Tahmid & Takbir (33x)",
            titleTr = "Namaz Tesbihatı (33x)",
            arabicText = "سُبْحَانَ اللَّهِ (33)، وَالْحَمْدُ لِلَّهِ (33)، وَاللَّهُ أَكْبَرُ (33)، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
            translationEn = "Glory be to Allah (33), Praise be to Allah (33), Allah is the Greatest (33), completed with Tawhid to 100.",
            translationTr = "Sübhanallah (33), Elhamdülillah (33), Allahu Ekber (33) ve Kelime-i Tevhid.",
            recommendedCount = 33,
            sourceCitation = "صحيح مسلم (597)",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "travel_dua",
            category = "TRAVEL",
            titleAr = "دعاء السفر",
            titleEn = "Supplication for Travel",
            titleTr = "Yolculuk Duası",
            arabicText = "سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَٰذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَىٰ رَبِّنَا لَمُنقَلِبُونَ، اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَٰذَا الْبِرَّ وَالتَّقْوَى",
            translationEn = "Glory be to Him who has subjected this to us, and we could never have it by our efforts. O Allah, we ask You in this journey for righteousness and piety.",
            translationTr = "Bunu bizim hizmetimize veren Allah'ı tesbih ederiz; yoksa biz buna güç yetiremezdik.",
            recommendedCount = 1,
            sourceCitation = "صحيح مسلم (1342) والزخرف: 13-14",
            authenticityGrade = "صحيح"
        ),
        DhikrEntity(
            id = "quranic_rabbana",
            category = "QURANIC_DUA",
            titleAr = "دعاء جامع من القرآن",
            titleEn = "Comprehensive Quranic Dua",
            titleTr = "Kur'an'dan Câmî Dua",
            arabicText = "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
            translationEn = "Our Lord, give us in this world [that which is] good and in the Hereafter [that which is] good and protect us from the punishment of the Fire.",
            translationTr = "Rabbimiz! Bize dünyada da iyilik ver, ahirette de iyilik ver ve bizi ateş azabından koru.",
            recommendedCount = 1,
            sourceCitation = "سورة البقرة: 201 — صحيح البخاري (6389)",
            authenticityGrade = "قرآن كريم"
        ),
        DhikrEntity(
            id = "prophetic_muad",
            category = "PROPHETIC_DUA",
            titleAr = "دعاء الإعانة على العبادة",
            titleEn = "Dua for Gratitude & Excellence in Worship",
            titleTr = "İbadette Yardım Duası",
            arabicText = "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ، وَشُكْرِكَ، وَحُسْنِ عِبَادَتِكَ",
            translationEn = "O Allah, help me to remember You, to thank You, and to worship You in the best of manners.",
            translationTr = "Allah'ım! Seni zikretmek, Sana şükretmek ve Sana güzelce ibadet etmek hususunda bana yardım et.",
            recommendedCount = 1,
            sourceCitation = "سنن أبي داود (1522)، النسائي (1303)",
            authenticityGrade = "صحيح"
        )
    )

    val knowledgeArticles: List<KnowledgeArticleEntity> = listOf(
        KnowledgeArticleEntity(
            id = "tafsir_fatihah",
            category = "TAFSIR",
            titleAr = "مقاصد سورة الفاتحة وأم الكتاب",
            titleEn = "Themes of Surah Al-Fatihah",
            titleTr = "Fâtiha Suresinin Ana Konuları",
            summaryAr = "جمع سورة الفاتحة لأصول العقيدة والعبادة والاستعانة والهداية.",
            summaryEn = "How Al-Fatihah unites praise of Allah, devotion, reliance, and asking for guidance.",
            summaryTr = "Fâtiha suresinin tevhid, ibadet, tevekkül ve hidayet esaslarını toplaması.",
            bodyAr = "تبدأ سورة الفاتحة بالحمد والثناء على الله بأسمائه وصفاته، ثم تقرر التوحيد الخالص في العبادة والاستعانة في قوله تعالى: ﴿إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ﴾، وتختم بأعظم دعاء يحتاجه المسلم كل يوم وهو طلب الهداية إلى الصراط المستقيم.",
            bodyEn = "Surah Al-Fatihah opens with praise of Allah's mercy and sovereignty, establishes exclusive worship and reliance in 'It is You we worship and You we ask for help', and culminates in the essential daily prayer for steadfast guidance.",
            bodyTr = "Fâtiha suresi, Allah'a hamd ve senâ ile başlar; 'Yalnız sana ibadet eder ve yalnız senden yardım dileriz' ayetiyle tevhidi merkeze alır ve sırat-ı müstakîm duasıyla son bulur.",
            sources = "التفسير الميسر؛ تفسير ابن كثير؛ صحيح البخاري (كتاب التفسير)",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "أجمع العلماء على وجوب قراءة الفاتحة في الصلاة على الجملة، واختلفوا في حكم قراءة المأموم خلف الإمام في الصلاة الجهرية.",
            scholarlyNoteEn = "Scholars agree on Al-Fatihah's centrality in prayer, with recognized fiqhi differences regarding recitation by the follower in loud congregational prayers.",
            scholarlyNoteTr = "Âlimler Fâtiha'nın namazdaki merkezi konumu üzerinde ittifak etmiştir; cehrî namazlarda muktedînin okuması hususunda mezhep ihtilafları mevcuttur."
        ),
        KnowledgeArticleEntity(
            id = "hadith_niyyah",
            category = "HADITH",
            titleAr = "حديث: إنما الأعمال بالنيات",
            titleEn = "Hadith: Deeds Are Judged by Intentions",
            titleTr = "Hadis: Ameller Niyetlere Göredir",
            summaryAr = "أصل عظيم في الإخلاص وتصحيح المقاصد في العبادات والعادات.",
            summaryEn = "The foundational Prophetic narration on sincerity and purposeful intention.",
            summaryTr = "İbadet ve günlük işlerde ihlasın ve niyetin temel ölçüsü.",
            bodyAr = "عن أمير المؤمنين عمر بن الخطاب رضي الله عنه قال: سمعت رسول الله ﷺ يقول: «إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى...». قال الإمام الشافعي وأحمد: هذا الحديث ثلث العلم؛ لأن كسب العبد بقلبه ولسانه وجوارحه، والنية هي عمل القلب.",
            bodyEn = "Umar ibn al-Khattab narrated that the Messenger of Allah (peace be upon him) said: 'Actions are but by intentions, and every person will have only that which they intended.' Scholars regard this narration as a third of Islamic knowledge because intention governs the heart's orientation.",
            bodyTr = "Hz. Ömer'den rivayetle Resûlullah (s.a.v.) şöyle buyurdu: 'Ameller ancak niyetlere göredir; herkese ancak niyet ettiği şey vardır.'",
            sources = "صحيح البخاري (1)؛ صحيح مسلم (1907)؛ جامع العلوم والحكم لابن رجب",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "اتفق أهل العلم على صحة الحديث ومكانته العظيمة، وأن النية محلها القلب لا التلفظ باللسان عند جمهور المحققين.",
            scholarlyNoteEn = "Universally authentic (Muttafaqun 'Alayh); scholars agree that intention resides in the heart.",
            scholarlyNoteTr = "Müttefekun aleyh sahih hadistir; niyetin yerinin kalp olduğu konusunda ittifak vardır."
        ),
        KnowledgeArticleEntity(
            id = "seerah_mercy",
            category = "SEERAH",
            titleAr = "الرحمة والتوازن في السيرة النبوية",
            titleEn = "Mercy & Balance in the Prophetic Seerah",
            titleTr = "Siyer-i Nebî'de Merhamet ve Denge",
            summaryAr = "لمحات موثقة من هدي النبي ﷺ في بناء الأسرة والمجتمع والرفق بالناس.",
            summaryEn = "Authentic insights from the Prophet's conduct with family, community, and seekers.",
            summaryTr = "Hz. Peygamber'in aile hayatında, toplumda ve eğitimde merhamet dengesi.",
            bodyAr = "وصف الله نبيه ﷺ بقوله: ﴿وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِّلْعَالَمِينَ﴾. وكان هديه ﷺ الجمع بين عبادة الليل وقيامه، وبين البسمة والرفق بأهله وأصحابه، ونهى عن التشدد والغلو قائلاً: «إِنَّ الدِّينَ يُسْرٌ، وَلَنْ يُشَادَّ الدِّينَ أَحَدٌ إِلَّا غَلَبَهُ».",
            bodyEn = "Allah described His Messenger as 'a mercy to the worlds' (21:107). His Seerah balances night devotion with gentleness toward family and companions, teaching: 'Indeed, the religion is ease.'",
            bodyTr = "Allah Resûlü'nü 'âlemlere rahmet' olarak göndermiştir. Siyeri, gece ibadetiyle aileye ve topluma şefkati dengelemiştir.",
            sources = "سورة الأنبياء: 107؛ صحيح البخاري (39)؛ الشمائل المحمدية للترمذي",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "ثابت بالقرآن والسنة الصحيحة المتواترة.",
            scholarlyNoteEn = "Established across the Quran and authentic Sunnah.",
            scholarlyNoteTr = "Kur'an ve sahih sünnetle sabittir."
        ),
        KnowledgeArticleEntity(
            id = "prophets_ibrahim",
            category = "PROPHETS",
            titleAr = "قصة الخليل إبراهيم عليه السلام",
            titleEn = "Prophet Ibrahim: Steadfastness & Gratitude",
            titleTr = "Hz. İbrâhim (a.s.): Tevhid ve Teslimiyet",
            summaryAr = "منهج التوحيد والحوار الحكيم وبناء البيت الحرام.",
            summaryEn = "Lessons in reasoned dialogue, pure monotheism, and building the Sacred House.",
            summaryTr = "Hikmetli davet, saf tevhid ve Kâbe'nin inşası.",
            bodyAr = "ذكر القرآن الكريم إبراهيم عليه السلام أمةً قانتاً لله حنيفاً، واجه قومه بالحجة الهادئة، ورفع قواعد البيت الحرام مع ابنه إسماعيل عليهما السلام داعياً: ﴿رَبَّنَا تَقَبَّلْ مِنَّا ۖ إِنَّكَ أَنتَ السَّمِيعُ الْعَلِيمُ﴾.",
            bodyEn = "The Quran portrays Prophet Ibrahim (peace be upon him) as an exemplary nation of devotion, engaging people with wisdom and raising the foundations of the Kaaba with Ismail while praying for acceptance.",
            bodyTr = "Kur'an-ı Kerim Hz. İbrahim'i hanîf bir önder olarak tanıtır; oğlu İsmail ile Kâbe'nin temellerini yükseltip kabul niyazında bulunmuştur.",
            sources = "سورة البقرة: 127؛ سورة النحل: 120؛ قصص الأنبياء لابن كثير",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "مروي بنص القرآن الكريم الصريح.",
            scholarlyNoteEn = "Directly established in the Noble Quran.",
            scholarlyNoteTr = "Kur'an-ı Kerim ayetleriyle sabittir."
        ),
        KnowledgeArticleEntity(
            id = "fiqh_travel_prayer",
            category = "FIQH",
            titleAr = "قصر الصلاة وجمعها في السفر",
            titleEn = "Shortening & Combining Prayers While Traveling",
            titleTr = "Seferde Namazların Kısaltılması ve Cem'i",
            summaryAr = "تيسير الشريعة للمسافر مع توضيح مواضع الاتفاق ومواضع الخلاف الفقهي.",
            summaryEn = "Islamic ease for travelers, distinguishing agreed rulings from scholarly differences.",
            summaryTr = "Yolculukta namaz kolaylığı: ittifak ve ihtilaf noktaları.",
            bodyAr = "اتفق الفقهاء على مشروعية قصر الصلاة الرباعية (الظهر والعصر والعشاء) إلى ركعتين في السفر الطويل المباح، واختلفوا في بعض التفاصيل مثل مسافة القصر المحددة، ومدة الإقامة التي ينقطع بها حكم السفر، وحكم جمع الصلاتين للحنفية مقابل الجمهور.",
            bodyEn = "Jurists agree on the permissibility of shortening four-rak'ah prayers to two during legitimate travel, while differing on exact minimum distance, stay duration thresholds, and combining prayers (Hanafi vs. majority).",
            bodyTr = "Fakihler meşru yolculukta dört rekâtlı farzların iki rekât kılınabileceğinde ittifak etmiştir; mesafe, ikamet süresi ve cem konusunda mezhep görüşleri farklılaşır.",
            sources = "سورة النساء: 101؛ صحيح مسلم (686)؛ المغني لابن قدامة؛ بدائع الصنائع",
            consensusStatus = "SCHOLARLY_DIFFERENCE",
            scholarlyNoteAr = "مسألة فقهية فيها خلاف معتبر بين المذاهب الأربعة في تحديد المسافة ومدة الإقامة وحكم الجمع.",
            scholarlyNoteEn = "Recognized scholarly difference among the four Sunni legal schools regarding exact distance, stay length, and combining.",
            scholarlyNoteTr = "Mesafe, ikamet süresi ve cem hususlarında dört fıkıh mezhebi arasında muteber ihtilaf vardır."
        ),
        KnowledgeArticleEntity(
            id = "aqeedah_tawhid",
            category = "AQEEDAH",
            titleAr = "أركان الإيمان ومعرفة الله بأسمائه الحسنى",
            titleEn = "Pillars of Faith & Knowing Allah's Names",
            titleTr = "İman Esasları ve Esmâü'l-Hüsnâ",
            summaryAr = "بناء العقيدة الصافية على حديث جبريل وتدبر أسماء الله الحسنى.",
            summaryEn = "Grounding faith on the Hadith of Jibril and reflecting on Allah's Beautiful Names.",
            summaryTr = "Cibrîl hadisi ışığında iman esasları ve Allah'ı isimleriyle tanımak.",
            bodyAr = "بيّن النبي ﷺ أركان الإيمان في حديث جبريل المشهور: «أَنْ تُؤْمِنَ بِاللَّهِ، وَمَلَائِكَتِهِ، وَكُتُبِهِ، وَرُسُلِهِ، وَالْيَوْمِ الآخِرِ، وَتُؤْمِنَ بِالْقَدَرِ خَيْرِهِ وَشَرِّهِ». ومعرفة أسماء الله الحسنى تورث القلب طمأنينةً وخشيةً ورجاءً.",
            bodyEn = "In the Hadith of Jibril, the Prophet defined Iman as believing in Allah, His angels, His books, His messengers, the Last Day, and divine decree (good and ill). Reflecting on Allah's Names nurtures serenity and hope.",
            bodyTr = "Cibrîl hadisinde iman; Allah'a, meleklerine, kitaplarına, peygamberlerine, ahiret gününe ve kadere iman olarak açıklanmıştır.",
            sources = "صحيح مسلم (8)؛ سورة الأعراف: 180",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "أركان الإيمان الستة محل إجماع قطعي بين جميع أهل السنة.",
            scholarlyNoteEn = "The six pillars of faith are universally agreed upon.",
            scholarlyNoteTr = "İmanın altı şartı ümmetin icmaı ile sabittir."
        ),
        KnowledgeArticleEntity(
            id = "akhlaq_husn_khuluq",
            category = "AKHLAQ",
            titleAr = "حسن الخلق وكظم الغيظ",
            titleEn = "Noble Character & Restraining Anger",
            titleTr = "Güzel Ahlâk ve Öfke Kontrolü",
            summaryAr = "أثقل ما يوضع في ميزان المؤمن يوم القيامة.",
            summaryEn = "The heaviest virtue on the believer's scale of deeds.",
            summaryTr = "Müminin mizânında en ağır basacak erdem.",
            bodyAr = "قال رسول الله ﷺ: «مَا مِنْ شَيْءٍ يُوضَعُ فِي الْمِيزَانِ أَثْقَلُ مِنْ حُسْنِ الْخُلُقِ». ومن معالم حسن الخلق: طلاقة الوجه، وكف الأذى، وبذل المعروف، والعفو عند المقدرة.",
            bodyEn = "The Prophet (peace be upon him) said: 'Nothing is heavier on the believer's scale on the Day of Resurrection than good character.' It shines through kindness, restraint, and forgiveness.",
            bodyTr = "Resûlullah (s.a.v.): 'Kıyamet günü müminin mizânında güzel ahlâktan daha ağır bir şey bulunmaz' buyurmuştur.",
            sources = "سنن أبي داود (4799)؛ سنن الترمذي (2002) — صحيح",
            consensusStatus = "AGREED_UPON",
            scholarlyNoteAr = "ثابت في السنن بأسانيد صحيحة وموافق لنصوص القرآن في تزكية النفس.",
            scholarlyNoteEn = "Authenticated in the Sunan collections and aligned with Quranic ethics.",
            scholarlyNoteTr = "Sahih sünnetle ve Kur'an ahlâkıyla sabittir."
        ),
        KnowledgeArticleEntity(
            id = "qa_dhikr_without_wudu",
            category = "QA",
            titleAr = "حكم قراءة القرآن من الهاتف والذكر على غير وضوء",
            titleEn = "Reading Quran on a Phone & Dhikr Without Wudu",
            titleTr = "Abdestsiz Zikir ve Telefondan Kur'an Okumak",
            summaryAr = "بيان المتفق عليه في جواز الذكر وتوضيح اختلاف الفقهاء في مس المصحف مقابل الهاتف.",
            summaryEn = "Distinguishing consensus on verbal dhikr from juristic nuances on digital Mushaf screens.",
            summaryTr = "Abdestsiz zikrin cevazı ve telefondan mushaf okuma hakkındaki fıkhi görüşler.",
            bodyAr = "أجمع العلماء على جواز ذكر الله وتلاوة القرآن عن ظهر قلب لمن كان على حدث أصغر (بغير وضوء). أما قراءة القرآن من شاشة الهاتف فيرى جمهور المعاصرين جوازه لأن الشاشة ليست مصحفاً ورقياً، بينما يرى بعض الفقهاء استحباب الوضوء تعظيماً لكلام الله، والوضوء أكمل وأفضل على كل حال.",
            bodyEn = "Scholars agree that verbal dhikr and reciting Quran from memory without wudu (minor impurity) is permissible. For digital phone screens, contemporary majority fatwa councils permit touching the screen without wudu since it is not a physical Mushaf, while maintaining wudu remains recommended out of reverence.",
            bodyTr = "Abdestsiz (küçük hades hâlinde) zikir ve ezberden Kur'an okumak ittifakla caizdir. Telefon ekranından okumak ise çağdaş âlimlerin çoğunluğuna göre caizdir; abdestli olmak ise edeben daha faziletlidir.",
            sources = "صحيح مسلم (373)؛ قرارات المجامع الفقهية المعاصرة؛ المجموع للنووي",
            consensusStatus = "SCHOLARLY_DIFFERENCE",
            scholarlyNoteAr = "جواز الذكر بغير وضوء متفق عليه، وفي مس الهاتف حكم اجتهادي معاصر مع استحباب الطهارة.",
            scholarlyNoteEn = "Verbal dhikr without wudu is agreed upon; digital screen rulings involve contemporary juristic reasoning.",
            scholarlyNoteTr = "Abdestsiz zikir ittifakla caizdir; dijital ekran konusunda çağdaş içtihatlar mevcuttur."
        )
    )
}
