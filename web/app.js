'use strict';

/* ==========================================================================
   1. Arabic Numeral & Formatting Helpers
   ========================================================================== */
const toArabicDigits = (value) =>
  String(value).replace(/\d/g, (d) => '٠١٢٣٤٥٦٧٨٩'[Number(d)]);

const pad2 = (n) => String(Math.floor(n)).padStart(2, '0');

/* ==========================================================================
   2. Progressive Enhancement for Dialogs (Invoker Commands & closedby="any")
   ========================================================================== */
if (!('commandForElement' in HTMLButtonElement.prototype)) {
  document.addEventListener('click', (e) => {
    const btn = e.target.closest('button[command][commandfor]');
    if (!btn) return;
    const target = document.getElementById(btn.getAttribute('commandfor'));
    if (!target || target.tagName !== 'DIALOG') return;
    const cmd = btn.getAttribute('command');
    if (cmd === 'show-modal' && !target.open) target.showModal();
    if (cmd === 'close' && target.open) target.close();
  });
}

if (!('closedBy' in HTMLDialogElement.prototype)) {
  const outside = (e, dialog) => {
    const r = dialog.getBoundingClientRect();
    return (
      e.clientX < r.left ||
      e.clientX > r.right ||
      e.clientY < r.top ||
      e.clientY > r.bottom
    );
  };
  for (const dialog of document.querySelectorAll('dialog[closedby="any"]')) {
    let pressedOutside = false;
    dialog.addEventListener('pointerdown', (e) => {
      pressedOutside = outside(e, dialog);
    });
    dialog.addEventListener('pointerup', (e) => {
      if (pressedOutside && outside(e, dialog)) dialog.close();
    });
  }
}

/* ==========================================================================
   3. Chrono Phase & Color Scheme Management
   ========================================================================== */
const CHRONO_LABELS = {
  dawn: 'ضياء الصباح',
  daylight: 'نور الضحى',
  dusk: 'وهج الغروب',
  night: 'سكون الليل',
};

const getChronoPhaseForHour = (hour) => {
  if (hour >= 5 && hour < 10) return 'dawn';
  if (hour >= 10 && hour < 16) return 'daylight';
  if (hour >= 16 && hour < 19) return 'dusk';
  return 'night';
};

const metaScheme = document.querySelector('meta[name="color-scheme"]');
const headerChronoLabel = document.getElementById('header-chrono-label');

const applyColorScheme = (scheme) => {
  if (scheme === 'light' || scheme === 'dark') {
    metaScheme.content = scheme;
    try {
      localStorage.setItem('sakeenah-color-scheme', scheme);
    } catch {}
  } else {
    metaScheme.content = 'light dark';
    try {
      localStorage.removeItem('sakeenah-color-scheme');
    } catch {}
  }
  document.querySelectorAll('.seg-btn').forEach((btn) => {
    btn.classList.toggle('is-active', btn.dataset.scheme === metaScheme.content);
  });
};

const applyChronoPhase = (choice) => {
  const resolved =
    choice === 'auto' ? getChronoPhaseForHour(new Date().getHours()) : choice;
  document.documentElement.dataset.chrono = resolved;
  if (headerChronoLabel) {
    headerChronoLabel.textContent =
      CHRONO_LABELS[resolved] || CHRONO_LABELS.daylight;
  }
  try {
    if (choice === 'auto') localStorage.removeItem('sakeenah-chrono');
    else localStorage.setItem('sakeenah-chrono', choice);
  } catch {}
  document.querySelectorAll('.chrono-option').forEach((btn) => {
    btn.classList.toggle('is-active', btn.dataset.chrono === choice);
  });
};

const initThemeAndChrono = () => {
  let savedScheme = 'light dark';
  let savedChrono = 'auto';
  try {
    savedScheme = localStorage.getItem('sakeenah-color-scheme') || 'light dark';
    savedChrono = localStorage.getItem('sakeenah-chrono') || 'auto';
  } catch {}
  applyColorScheme(savedScheme);
  applyChronoPhase(savedChrono);

  document.querySelectorAll('.seg-btn').forEach((btn) => {
    btn.addEventListener('click', () => applyColorScheme(btn.dataset.scheme));
  });

  document.querySelectorAll('.chrono-option').forEach((btn) => {
    btn.addEventListener('click', () => applyChronoPhase(btn.dataset.chrono));
  });

  window.addEventListener('storage', (e) => {
    if (e.key === 'sakeenah-color-scheme') {
      applyColorScheme(e.newValue || 'light dark');
    }
  });
};

/* ==========================================================================
   4. Editorial Chapter Index Observer (فهرس المحراب)
   ========================================================================== */
const initChapterIndex = () => {
  const links = Array.from(document.querySelectorAll('.chapter-index-list a'));
  if (!links.length || !('IntersectionObserver' in window)) return;

  const setCurrent = (id) => {
    links.forEach((link) => {
      link.classList.toggle('is-current', link.dataset.chapter === id);
    });
  };

  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          setCurrent(entry.target.id);
        }
      }
    },
    { rootMargin: '-30% 0px -55% 0px', threshold: 0.01 }
  );

  for (const link of links) {
    const section = document.getElementById(link.dataset.chapter);
    if (section) observer.observe(section);
  }
};

/* ==========================================================================
   5. Quranic Mihrab (XSS-Safe DOM Rendering + Tafsir)
   ========================================================================== */
const SURAHS = {
  fatiha: {
    title: 'سُورَةُ الفَاتِحَةِ',
    revelation: 'مكية',
    ayahCount: '٧ آيات',
    showBismillah: false,
    verses: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      'الرَّحْمَٰنِ الرَّحِيمِ',
      'مَالِكِ يَوْمِ الدِّينِ',
      'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
      'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
      'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
    ],
    tafsir: [
      'تفتتح السورة بالبسملة ثم بالحمد المطلق لله ربّ العالمين، لتضع القلب منذ اللحظة الأولى في مقام الامتنان واليقين برعاية الله ورحمته.',
      'ومحورها الجامع في قوله تعالى: «إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ»؛ حيث يجمع العبد بين كمال القصد لله وكمال التبرّؤ من حوله وقوّته طلباً للهداية إلى الصراط المستقيم.',
    ],
  },
  ikhlash: {
    title: 'سُورَةُ الإِخْلَاصِ',
    revelation: 'مكية',
    ayahCount: '٤ آيات',
    showBismillah: true,
    verses: [
      'قُلْ هُوَ اللَّهُ أَحَدٌ',
      'اللَّهُ الصَّمَدُ',
      'لَمْ يَلِدْ وَلَمْ يُولَدْ',
      'وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
    ],
    tafsir: [
      'سورةُ التوحيد الخالص؛ تُثبت أحديّة الله المطلقة وتفرّده بالكمال، وتصفه بالصمديّة أي الذي تقصده الخلائق كلّها في حوائجها وهو الغنيّ عمّا سواه.',
      'ولهذا عَدلت ثلث القرآن في المعنى؛ لأنها خالصة في صفة الرحمن وتنزيهه عن المثيل والشبيه.',
    ],
  },
  mulk: {
    title: 'سُورَةُ المُلْكِ (المطلع)',
    revelation: 'مكية',
    ayahCount: '١ – ٥ من ٣٠ آية',
    showBismillah: true,
    verses: [
      'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
      'الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا ۚ وَهُوَ الْعَزِيزُ الْغَفُورُ',
      'الَّذِي خَلَقَ سَبْعَ سَمَاوَاتٍ طِبَاقًا ۖ مَّا تَرَىٰ فِي خَلْقِ الرَّحْمَٰنِ مِن تَفَاوُتٍ ۖ فَارْجِعِ الْبَصَرَ هَلْ تَرَىٰ مِن فُطُورٍ',
      'ثُمَّ ارْجِعِ الْبَصَرَ كَرَّتَيْنِ يَنقَلِبْ إِلَيْكَ الْبَصَرُ خَاسِئًا وَهُوَ حَسِيرٌ',
      'وَلَقَدْ زَيَّنَّا السَّمَاءَ الدُّنْيَا بِمَصَابِيحَ وَجَعَلْنَاهَا رُجُومًا لِّلشَّيَاطِينِ ۖ وَأَعْتَدْنَا لَهُمْ عَذَابَ السَّعِيرِ',
    ],
    tafsir: [
      'تدعو الآياتُ إلى التأمّل في إتقان الكون وبنائه المحكم؛ فالنظر في السماء المترابطة بلا خلل ولا تفاوت يفتح في النفس باب الهيبة والسكينة.',
      'وتذكّر بأن معيار التفاضل هو «أَحْسَنُ عَمَلًا» — أي أخلصه وأصوبه — لا مجرد كثرته.',
    ],
  },
  rahman: {
    title: 'سُورَةُ الرَّحْمَٰنِ (المطلع)',
    revelation: 'مدنية',
    ayahCount: '١ – ٨ من ٧٨ آية',
    showBismillah: true,
    verses: [
      'الرَّحْمَٰنُ',
      'عَلَّمَ الْقُرْآنَ',
      'خَلَقَ الْإِنسَانَ',
      'عَلَّمَهُ الْبَيَانَ',
      'الشَّمْسُ وَالْقَمَرُ بِحُسْبَانٍ',
      'وَالنَّجْمُ وَالشَّجَرُ يَسْجُدَانِ',
      'وَالسَّمَاءَ رَفَعَهَا وَوَضَعَ الْمِيزَانَ',
      'أَلَّا تَطْغَوْا فِي الْمِيزَانِ',
    ],
    tafsir: [
      'تستهلّ السورة باسم «الرَّحْمَٰنُ» وتُقدّم نعمة تعليم القرآن على خلق الإنسان نفسه؛ إشارةً إلى أن حياة الروح بالوحي أعظم من مجرّد الوجود المادي.',
      'ثم تربط بين انضباط الأفلاك «الشَّمْسُ وَالْقَمَرُ بِحُسْبَانٍ» وبين إقامة العدل والميزان في حياة الإنسان.',
    ],
  },
};

const initQuranMihrab = () => {
  const select = document.getElementById('surah-select');
  const versesEl = document.getElementById('mushaf-verses');
  const titleEl = document.getElementById('mushaf-title');
  const revEl = document.getElementById('mushaf-revelation');
  const countEl = document.getElementById('mushaf-ayah-count');
  const bismillahEl = document.getElementById('mushaf-bismillah');
  const tafsirBody = document.getElementById('tafsir-dialog-body');
  const tafsirTitle = document.getElementById('tafsir-dialog-title');
  const decBtn = document.getElementById('quran-font-dec');
  const incBtn = document.getElementById('quran-font-inc');
  const sizeLabel = document.getElementById('quran-font-size-label');

  let fontSize = 28;
  try {
    const savedSize = Number(localStorage.getItem('sakeenah-quran-size'));
    if (savedSize >= 20 && savedSize <= 40) fontSize = savedSize;
  } catch {}

  const updateFontSize = (next) => {
    fontSize = Math.min(40, Math.max(20, next));
    versesEl.style.setProperty('--quran-font-size', `${fontSize}px`);
    sizeLabel.textContent = toArabicDigits(fontSize);
    try {
      localStorage.setItem('sakeenah-quran-size', String(fontSize));
    } catch {}
  };

  const renderSurah = (key, animate = false) => {
    const surah = SURAHS[key] || SURAHS.fatiha;
    titleEl.textContent = surah.title;
    revEl.textContent = surah.revelation;
    countEl.textContent = surah.ayahCount;
    bismillahEl.hidden = !surah.showBismillah;

    const fragment = document.createDocumentFragment();
    surah.verses.forEach((verse, idx) => {
      if (idx > 0) fragment.appendChild(document.createTextNode(' '));
      fragment.appendChild(document.createTextNode(`${verse} `));
      const marker = document.createElement('span');
      marker.className = 'ayah-marker';
      marker.setAttribute('aria-label', `آية ${toArabicDigits(idx + 1)}`);
      marker.textContent = `﴿${toArabicDigits(idx + 1)}﴾`;
      fragment.appendChild(marker);
    });

    if (animate) {
      versesEl.classList.remove('is-switching');
      void versesEl.offsetWidth;
      versesEl.classList.add('is-switching');
    }
    versesEl.replaceChildren(fragment);

    tafsirTitle.textContent = `وقفة تدبّر · ${surah.title}`;
    const tafsirNodes = surah.tafsir.map((text) => {
      const p = document.createElement('p');
      p.textContent = text;
      return p;
    });
    tafsirBody.replaceChildren(...tafsirNodes);
  };

  updateFontSize(fontSize);
  renderSurah(select.value, false);

  select.addEventListener('change', () => renderSurah(select.value, true));
  decBtn.addEventListener('click', () => updateFontSize(fontSize - 2));
  incBtn.addEventListener('click', () => updateFontSize(fontSize + 2));
};

/* ==========================================================================
   6. Astronomical Prayer Times & Qibla Calculator (Offline-First)
   ========================================================================== */
const CITIES = {
  makkah: { name: 'مكة المكرمة', lat: 21.4225, lng: 39.8262, tz: 3 },
  madinah: { name: 'المدينة المنورة', lat: 24.4672, lng: 39.6112, tz: 3 },
  riyadh: { name: 'الرياض', lat: 24.7136, lng: 46.6753, tz: 3 },
  cairo: { name: 'القاهرة', lat: 30.0444, lng: 31.2357, tz: 2 },
  istanbul: { name: 'إسطنبول', lat: 41.0082, lng: 28.9784, tz: 3 },
  dubai: { name: 'دبي', lat: 25.2048, lng: 55.2708, tz: 4 },
  jerusalem: { name: 'القدس الشريف', lat: 31.7683, lng: 35.2137, tz: 2 },
  london: { name: 'لندن', lat: 51.5072, lng: -0.1276, tz: 0 },
};

const deg2rad = (d) => (d * Math.PI) / 180;
const rad2deg = (r) => (r * 180) / Math.PI;

const calculateQiblaBearing = (lat, lng) => {
  const kaabaLat = deg2rad(21.4225);
  const kaabaLng = deg2rad(39.8262);
  const userLat = deg2rad(lat);
  const dLng = kaabaLng - deg2rad(lng);
  const y = Math.sin(dLng);
  const x =
    Math.cos(userLat) * Math.tan(kaabaLat) -
    Math.sin(userLat) * Math.cos(dLng);
  const bearing = rad2deg(Math.atan2(y, x));
  return (bearing + 360) % 360;
};

const calculatePrayerTimes = (date, lat, lng, tzOffset) => {
  const year = date.getFullYear();
  const month = date.getMonth() + 1;
  const day = date.getDate();

  const a = Math.floor((14 - month) / 12);
  const y = year + 4800 - a;
  const m = month + 12 * a - 3;
  const jd =
    day +
    Math.floor((153 * m + 2) / 5) +
    365 * y +
    Math.floor(y / 4) -
    Math.floor(y / 100) +
    Math.floor(y / 400) -
    32045;

  const d = jd - 2451545.0;
  const g = deg2rad((357.529 + 0.98560028 * d) % 360);
  const q = (280.459 + 0.98564736 * d) % 360;
  const L = deg2rad((q + 1.915 * Math.sin(g) + 0.02 * Math.sin(2 * g)) % 360);
  const e = deg2rad(23.439 - 0.00000036 * d);

  const ra = rad2deg(Math.atan2(Math.cos(e) * Math.sin(L), Math.cos(L))) / 15;
  const eqt = q / 15 - ((ra + 24) % 24);
  const decl = Math.asin(Math.sin(e) * Math.sin(L));

  const transit = 12 + tzOffset - lng / 15 - eqt;

  const hourAngle = (angleDeg) => {
    const cosH =
      (Math.sin(deg2rad(angleDeg)) - Math.sin(deg2rad(lat)) * Math.sin(decl)) /
      (Math.cos(deg2rad(lat)) * Math.cos(decl));
    const clamped = Math.min(1, Math.max(-1, cosH));
    return rad2deg(Math.acos(clamped)) / 15;
  };

  const asrAngle = rad2deg(
    Math.atan(1 / (1 + Math.tan(Math.abs(deg2rad(lat) - decl))))
  );

  const fajr = transit - hourAngle(-18.5);
  const sunrise = transit - hourAngle(-0.833);
  const dhuhr = transit + 2 / 60;
  const asr = transit + hourAngle(asrAngle);
  const maghrib = transit + hourAngle(-0.833);
  const isha = transit + hourAngle(-17.5);

  return [
    { id: 'fajr', name: 'الفجر', hours: fajr },
    { id: 'sunrise', name: 'الشروق', hours: sunrise },
    { id: 'dhuhr', name: 'الظهر', hours: dhuhr },
    { id: 'asr', name: 'العصر', hours: asr },
    { id: 'maghrib', name: 'المغرب', hours: maghrib },
    { id: 'isha', name: 'العشاء', hours: isha },
  ];
};

const formatHoursToTime = (decimalHours) => {
  const normalized = ((decimalHours % 24) + 24) % 24;
  const h = Math.floor(normalized);
  const m = Math.floor((normalized - h) * 60);
  return `${pad2(h)}:${pad2(m)}`;
};

const initPrayerObservatory = () => {
  const citySelect = document.getElementById('city-select');
  const locateBtn = document.getElementById('locate-me-btn');
  const prayerListEl = document.getElementById('prayer-list');
  const ledgerCityEl = document.getElementById('ledger-city-name');
  const ledgerDateEl = document.getElementById('ledger-hijri-date');
  const qiblaBearingEl = document.getElementById('qibla-bearing-text');
  const qiblaNeedleEl = document.getElementById('qibla-needle');
  const coordsTextEl = document.getElementById('city-coords-text');
  const heroPrayerEl = document.getElementById('hero-next-prayer');
  const heroCountdownEl = document.getElementById('hero-countdown');
  const heroCityEl = document.getElementById('hero-city-label');
  const svgSunrise = document.getElementById('svg-sunrise-label');
  const svgDhuhr = document.getElementById('svg-dhuhr-label');
  const svgMaghrib = document.getElementById('svg-maghrib-label');
  const solarOrb = document.getElementById('solar-orb');

  let activeCity = CITIES.makkah;

  try {
    ledgerDateEl.textContent = new Intl.DateTimeFormat('ar-SA-u-ca-islamic', {
      day: 'numeric',
      month: 'long',
      year: 'numeric',
    }).format(new Date());
  } catch {
    ledgerDateEl.textContent = new Date().toLocaleDateString('ar');
  }

  const updateObservatory = () => {
    const now = new Date();
    const currentPrayers = calculatePrayerTimes(
      now,
      activeCity.lat,
      activeCity.lng,
      activeCity.tz
    );

    const nowHours =
      now.getHours() + now.getMinutes() / 60 + now.getSeconds() / 3600;

    let nextPrayer = currentPrayers.find((p) => p.hours > nowHours);
    let hoursUntil = 0;
    if (nextPrayer) {
      hoursUntil = nextPrayer.hours - nowHours;
    } else {
      nextPrayer = currentPrayers[0];
      hoursUntil = 24 - nowHours + nextPrayer.hours;
    }

    ledgerCityEl.textContent = activeCity.name;
    heroCityEl.textContent = activeCity.name;
    heroPrayerEl.textContent = nextPrayer.name;

    const totalSec = Math.max(0, Math.floor(hoursUntil * 3600));
    const hh = Math.floor(totalSec / 3600);
    const mm = Math.floor((totalSec % 3600) / 60);
    const ss = totalSec % 60;
    heroCountdownEl.textContent = `${pad2(hh)}:${pad2(mm)}:${pad2(ss)}`;

    const rows = currentPrayers.map((p) => {
      const isNext = p.id === nextPrayer.id;
      const li = document.createElement('li');
      li.className = isNext ? 'prayer-row is-next' : 'prayer-row';

      const nameSpan = document.createElement('span');
      nameSpan.className = 'prayer-row-name';
      nameSpan.textContent = p.name;

      if (isNext) {
        const tag = document.createElement('span');
        tag.className = 'prayer-next-tag';
        tag.textContent = 'القادمة';
        nameSpan.appendChild(tag);
      }

      const timeSpan = document.createElement('span');
      timeSpan.className = 'prayer-row-time';
      timeSpan.textContent = formatHoursToTime(p.hours);

      li.append(nameSpan, timeSpan);
      return li;
    });
    prayerListEl.replaceChildren(...rows);

    const bearing = Math.round(
      calculateQiblaBearing(activeCity.lat, activeCity.lng)
    );
    qiblaNeedleEl.setAttribute('transform', `rotate(${bearing} 32 32)`);
    qiblaBearingEl.textContent =
      activeCity.name === 'مكة المكرمة'
        ? 'أنت في رحاب الحرم المكي'
        : `${toArabicDigits(bearing)}° من الشمال`;
    coordsTextEl.textContent = `${activeCity.lat.toFixed(2)}° N, ${activeCity.lng.toFixed(2)}° E`;

    const sunrise = currentPrayers[1].hours;
    const dhuhr = currentPrayers[2].hours;
    const maghrib = currentPrayers[4].hours;

    svgSunrise.textContent = `الشروق ${formatHoursToTime(sunrise)}`;
    svgDhuhr.textContent = `الزوال ${formatHoursToTime(dhuhr)}`;
    svgMaghrib.textContent = `الغروب ${formatHoursToTime(maghrib)}`;

    const daySpan = Math.max(1, maghrib - sunrise);
    const progress = Math.min(1, Math.max(0, (nowHours - sunrise) / daySpan));
    const angle = Math.PI * (1 - progress);
    const cx = 190 + 150 * Math.cos(angle);
    const cy = 176 - 140 * Math.sin(angle);
    solarOrb.setAttribute('transform', `translate(${cx.toFixed(1)}, ${cy.toFixed(1)})`);
  };

  citySelect.addEventListener('change', () => {
    activeCity = CITIES[citySelect.value] || CITIES.makkah;
    updateObservatory();
  });

  locateBtn.addEventListener('click', () => {
    if (!navigator.geolocation) return;
    locateBtn.textContent = 'جارٍ التحديد...';
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        activeCity = {
          name: 'موقعك الحالي',
          lat: pos.coords.latitude,
          lng: pos.coords.longitude,
          tz: -new Date().getTimezoneOffset() / 60,
        };
        locateBtn.textContent = 'موقعي الحالي';
        updateObservatory();
      },
      () => {
        locateBtn.textContent = 'تعذّر التحديد';
        setTimeout(() => {
          locateBtn.textContent = 'موقعي الحالي';
        }, 2000);
      },
      { timeout: 6000 }
    );
  });

  updateObservatory();
  setInterval(updateObservatory, 1000);
};

/* ==========================================================================
   7. Interactive Tasbih & Adhkar (XSS-Safe DOM Rendering)
   ========================================================================== */
const ADHKAR_ITEMS = [
  {
    id: 'sayyid',
    text: 'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ.',
    repeat: 1,
    source: 'سيد الاستغفار · صباحاً ومساءً',
  },
  {
    id: 'afiyah',
    text: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي.',
    repeat: 1,
    source: 'دعاء العافية · حصن المسلم',
  },
  {
    id: 'hasbi',
    text: 'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ ۖ عَلَيْهِ تَوَكَّلْتُ ۖ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
    repeat: 7,
    source: '٧ مرات · كفاية الهمّ',
  },
];

const initTasbihAndAdhkar = () => {
  const tabs = document.querySelectorAll('.dhikr-tab');
  const tapBtn = document.getElementById('tasbih-tap-btn');
  const phraseEl = document.getElementById('tasbih-active-phrase');
  const countEl = document.getElementById('tasbih-count');
  const goalEl = document.getElementById('tasbih-goal');
  const totalEl = document.getElementById('tasbih-total-count');
  const resetBtn = document.getElementById('tasbih-reset-btn');
  const circle = document.getElementById('tasbih-progress-circle');
  const adhkarListEl = document.getElementById('adhkar-list');

  const CIRCUMFERENCE = 2 * Math.PI * 80;
  let count = 0;
  let target = 33;
  let total = 0;
  let pulseTimer = null;

  try {
    total = Number(localStorage.getItem('sakeenah-tasbih-total')) || 0;
  } catch {}

  const renderTasbih = () => {
    countEl.textContent = toArabicDigits(count);
    goalEl.textContent = `من ${toArabicDigits(target)}`;
    totalEl.textContent = toArabicDigits(total);
    const ratio = Math.min(1, count / target);
    circle.style.strokeDashoffset = String(CIRCUMFERENCE * (1 - ratio));
  };

  tabs.forEach((tab) => {
    tab.addEventListener('click', () => {
      tabs.forEach((t) => {
        t.classList.remove('is-active');
        t.setAttribute('aria-selected', 'false');
      });
      tab.classList.add('is-active');
      tab.setAttribute('aria-selected', 'true');
      phraseEl.textContent = tab.dataset.dhikr;
      target = Number(tab.dataset.target) || 33;
      count = 0;
      renderTasbih();
    });
  });

  tapBtn.addEventListener('click', () => {
    count = count >= target ? 1 : count + 1;
    total += 1;
    try {
      localStorage.setItem('sakeenah-tasbih-total', String(total));
    } catch {}
    tapBtn.classList.add('is-tapped');
    clearTimeout(pulseTimer);
    pulseTimer = setTimeout(() => tapBtn.classList.remove('is-tapped'), 180);
    renderTasbih();
  });

  resetBtn.addEventListener('click', () => {
    count = 0;
    renderTasbih();
  });

  renderTasbih();

  const remaining = Object.fromEntries(ADHKAR_ITEMS.map((d) => [d.id, d.repeat]));

  const renderAdhkar = () => {
    const cards = ADHKAR_ITEMS.map((item) => {
      const left = remaining[item.id];
      const done = left <= 0;

      const article = document.createElement('article');
      article.className = done ? 'dhikr-card is-complete' : 'dhikr-card';

      const p = document.createElement('p');
      p.className = 'dhikr-card-text';
      p.textContent = item.text;

      const meta = document.createElement('div');
      meta.className = 'dhikr-card-meta';

      const sourceSpan = document.createElement('span');
      sourceSpan.textContent = item.source;

      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'btn-outline-sm';
      btn.dataset.dhikrId = item.id;
      btn.disabled = done;
      btn.textContent = done ? 'تمّ بحمد الله ✓' : `تبقّى ${toArabicDigits(left)}`;

      meta.append(sourceSpan, btn);
      article.append(p, meta);
      return article;
    });
    adhkarListEl.replaceChildren(...cards);
  };

  adhkarListEl.addEventListener('click', (e) => {
    const btn = e.target.closest('button[data-dhikr-id]');
    if (!btn) return;
    const id = btn.dataset.dhikrId;
    if (remaining[id] > 0) {
      remaining[id] -= 1;
      renderAdhkar();
    }
  });

  renderAdhkar();
};

/* ==========================================================================
   Boot
   ========================================================================== */
document.addEventListener('DOMContentLoaded', () => {
  initThemeAndChrono();
  initChapterIndex();
  initQuranMihrab();
  initPrayerObservatory();
  initTasbihAndAdhkar();
});
