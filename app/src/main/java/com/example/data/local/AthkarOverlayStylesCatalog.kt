package com.example.data.local

import com.example.domain.model.AthkarOverlayStyle
import com.example.domain.model.OverlayAnimationType
import com.example.domain.model.OverlayCategory
import com.example.domain.model.OverlayCurveType
import com.example.domain.model.OverlayPosition
import com.example.domain.model.OverlayShapeType

object AthkarOverlayStylesCatalog {

    val allStyles: List<AthkarOverlayStyle> = listOf(
        // المجموعة الأولى: الجزيرة الديناميكية والكبسولات العلوية (1–8)
        AthkarOverlayStyle(
            id = 1,
            nameAr = "تمدد الجزيرة الديناميكية",
            descriptionAr = "تبدأ كنقطة صغيرة عند الكاميرا وتنفتح أفقياً ثم عمودياً بحركة زمبركية.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.DYNAMIC_ISLAND,
            animationType = OverlayAnimationType.DYNAMIC_ISLAND_EXPAND,
            durationMs = 520,
            curve = OverlayCurveType.SPRING_BOUNCY
        ),
        AthkarOverlayStyle(
            id = 2,
            nameAr = "الكبسولة الزجاجية الضبابية",
            descriptionAr = "ظهور تدريجي ناعم بحواف شبه شفافة تتكيف مع الخلفية.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.FROSTED_GLASS_PILL,
            durationMs = 450,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 3,
            nameAr = "نبضة النور الهادئة",
            descriptionAr = "كبسولة داكنة تنبض بهالة ضوئية خافتة مرتين لجذب الانتباه دون إزعاج.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.SOFT_GLOW_PULSE,
            durationMs = 900,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 4,
            nameAr = "الشريط العلوي المنسدل",
            descriptionAr = "ينزلق من حافة الشاشة العلوية كجزء مدمج مع شريط الحالة.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.DYNAMIC_ISLAND,
            animationType = OverlayAnimationType.TOP_NOTCH_DROP,
            durationMs = 420,
            curve = OverlayCurveType.EASE_OUT_BACK
        ),
        AthkarOverlayStyle(
            id = 5,
            nameAr = "الجزيرة المزدوجة",
            descriptionAr = "تنقسم الكبسولة إلى أيقونة يميناً ونص الذكر يساراً ثم تلتحم عند الإغلاق.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.DYNAMIC_ISLAND,
            animationType = OverlayAnimationType.SPLIT_ISLAND,
            durationMs = 540,
            curve = OverlayCurveType.SPRING_BOUNCY
        ),
        AthkarOverlayStyle(
            id = 6,
            nameAr = "شريط التقدم المدمج",
            descriptionAr = "كبسولة يحيط بحوافها خط تقدم رفيع يوضح الوقت المتبقي للاختفاء.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.PROGRESS_PILL,
            durationMs = 400,
            curve = OverlayCurveType.LINEAR_SMOOTH
        ),
        AthkarOverlayStyle(
            id = 7,
            nameAr = "الظهور الموجي السائل",
            descriptionAr = "تمدد مرن يشبه قطرة الماء عند فتح الذكر وإغلاقه.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.DYNAMIC_ISLAND,
            animationType = OverlayAnimationType.LIQUID_MORPH,
            durationMs = 580,
            curve = OverlayCurveType.SPRING_BOUNCY
        ),
        AthkarOverlayStyle(
            id = 8,
            nameAr = "الكبسولة المصغرة للتسبيح السريع",
            descriptionAr = "تعرض عداد تسبيح تفاعلي مصغر يتقلص تلقائياً بعد إتمام ٣ تسبيحات.",
            category = OverlayCategory.DYNAMIC_ISLAND,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.QUICK_TASBIH_MINI_BAR,
            durationMs = 450,
            curve = OverlayCurveType.SPRING_GENTLE
        ),

        // المجموعة الثانية: ألسنة الحواف الجانبية (9–14)
        AthkarOverlayStyle(
            id = 9,
            nameAr = "لسان الحافة القابل للسحب",
            descriptionAr = "يظهر كطرف صغير جداً على الحافة وعند لمسه ينسحب لعرض الذكر.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.EDGE_TAB_SLIDE,
            durationMs = 420,
            curve = OverlayCurveType.SPRING_GENTLE
        ),
        AthkarOverlayStyle(
            id = 10,
            nameAr = "الطيّ الورقي الجانبي",
            descriptionAr = "ينفتح من الحافة بحركة طيّ ثلاثية الأبعاد خفيفة.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.SIDE_ORIGAMI_UNFOLD,
            durationMs = 520,
            curve = OverlayCurveType.EASE_OUT_BACK
        ),
        AthkarOverlayStyle(
            id = 11,
            nameAr = "المؤشر الضوئي الجانبي",
            descriptionAr = "خط ضوئي رفيع على حافة الشاشة يتمدد أفقياً ليصبح بطاقة ذكر.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.EDGE_LIGHT_STREAK,
            durationMs = 480,
            curve = OverlayCurveType.SPRING_GENTLE
        ),
        AthkarOverlayStyle(
            id = 12,
            nameAr = "لسان التسبيح المغناطيسي",
            descriptionAr = "يلتصق بحافة الشاشة ويمكن تحريكه عمودياً بحرية.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.MAGNETIC_EDGE_PILL,
            durationMs = 420,
            curve = OverlayCurveType.SPRING_BOUNCY
        ),
        AthkarOverlayStyle(
            id = 13,
            nameAr = "الانزلاق المرن من اليمين",
            descriptionAr = "دخول سريع من اليمين مع تباطؤ ناعم في النهاية.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.RTL_ELASTIC_SLIDE,
            durationMs = 460,
            curve = OverlayCurveType.EASE_OUT_BACK
        ),
        AthkarOverlayStyle(
            id = 14,
            nameAr = "البطاقة الجانبية النصف شفافة",
            descriptionAr = "بطاقة صغيرة مدمجة بالحافة تختفي تلقائياً عند لمسها أو سحبها.",
            category = OverlayCategory.SIDE_TABS,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.SIDE_TAB,
            animationType = OverlayAnimationType.TRANSLUCENT_SIDE_DOCK,
            durationMs = 400,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),

        // المجموعة الثالثة: الفقاعات والأيقونات العائمة الذكية (15–20)
        AthkarOverlayStyle(
            id = 15,
            nameAr = "الفقاعة المغناطيسية",
            descriptionAr = "أيقونة دائرية صغيرة تلتصق بأقرب حافة وتفتح الذكر بجانبها عند النقر.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.MAGNETIC_CHAT_HEAD,
            durationMs = 450,
            curve = OverlayCurveType.SPRING_BOUNCY
        ),
        AthkarOverlayStyle(
            id = 16,
            nameAr = "الحلقة الدائرية المتوسعة",
            descriptionAr = "دائرة صغيرة تتوسع إلى كبسولة أفقية وتعود لدائرة قبل الاختفاء.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.RADIAL_RING_EXPAND,
            durationMs = 500,
            curve = OverlayCurveType.SPRING_GENTLE
        ),
        AthkarOverlayStyle(
            id = 17,
            nameAr = "الفقاعة المتلاشية عند اللمس",
            descriptionAr = "تصبح شبه شفافة (٢٠٪) تلقائياً عند التفاعل أو الاقتراب منها.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.GHOST_TOUCH_BUBBLE,
            durationMs = 380,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 18,
            nameAr = "أيقونة الهلال النابض",
            descriptionAr = "شارة دائرية مصغرة تعرض أيقونة الذكر وتفتح النص عند النقر فقط.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.CRESCENT_MICRO_BADGE,
            durationMs = 420,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 19,
            nameAr = "المدار المصغر",
            descriptionAr = "نقطة ضوئية تدور حول أيقونة الذكر لإشعار المستخدم بهدوء.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.ORBIT_DOT,
            durationMs = 1100,
            curve = OverlayCurveType.LINEAR_SMOOTH
        ),
        AthkarOverlayStyle(
            id = 20,
            nameAr = "الفقاعة المزدوجة",
            descriptionAr = "فقاعة صغيرة يخرج منها تلميح نصي قصير يختفي بعد ٣ ثوانٍ وتبقى الفقاعة.",
            category = OverlayCategory.SMART_BUBBLES,
            position = OverlayPosition.SIDE_EDGE,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.BUBBLE_WITH_TOOLTIP,
            durationMs = 460,
            curve = OverlayCurveType.SPRING_GENTLE
        ),

        // المجموعة الرابعة: النصوص الحرة بدون إطار (21–25)
        AthkarOverlayStyle(
            id = 21,
            nameAr = "النص العائم بظل ناعم",
            descriptionAr = "نص الذكر يظهر مباشرة في أعلى الشاشة بدون صندوق مع ظل خفيف واضح.",
            category = OverlayCategory.FRAMELESS_TEXT,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.FRAMELESS_TEXT,
            animationType = OverlayAnimationType.FRAMELESS_SHADOW_TEXT,
            durationMs = 450,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 22,
            nameAr = "تلاشي الحروف المتدرج",
            descriptionAr = "ظهور كلمات الذكر كلمة تلو الأخرى بنعومة عالية.",
            category = OverlayCategory.FRAMELESS_TEXT,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.FRAMELESS_TEXT,
            animationType = OverlayAnimationType.STAGGERED_WORD_FADE,
            durationMs = 850,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 23,
            nameAr = "السطر المتحرك البطيء",
            descriptionAr = "شريط نصي رفيع جداً يتحرك بهدوء في أعلى الشاشة.",
            category = OverlayCategory.FRAMELESS_TEXT,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.FRAMELESS_TEXT,
            animationType = OverlayAnimationType.SUBTLE_TICKER,
            durationMs = 3600,
            curve = OverlayCurveType.LINEAR_SMOOTH
        ),
        AthkarOverlayStyle(
            id = 24,
            nameAr = "الومضة النصية الهادئة",
            descriptionAr = "نص يتغير سطوعه ببطء يحاكي إيقاع التنفس الهادئ.",
            category = OverlayCategory.FRAMELESS_TEXT,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.FRAMELESS_TEXT,
            animationType = OverlayAnimationType.BREATHING_TYPOGRAPHY,
            durationMs = 1400,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 25,
            nameAr = "الخط الكاليغرافي المرسوم",
            descriptionAr = "ظهور تدريجي للذكر من اليمين إلى اليسار كأنه يُكتب بالقلم.",
            category = OverlayCategory.FRAMELESS_TEXT,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.FRAMELESS_TEXT,
            animationType = OverlayAnimationType.CALLIGRAPHY_REVEAL,
            durationMs = 950,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),

        // المجموعة الخامسة: التنبيهات السفلية والذكية (26–30)
        AthkarOverlayStyle(
            id = 26,
            nameAr = "الكبسولة السفلية الذكية",
            descriptionAr = "تظهر أسفل الشاشة مع الارتفاع تلقائياً فوق شريط التنقل أو لوحة المفاتيح.",
            category = OverlayCategory.BOTTOM_SMART,
            position = OverlayPosition.BOTTOM_SMART,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.SMART_BOTTOM_PILL,
            durationMs = 420,
            curve = OverlayCurveType.SPRING_GENTLE
        ),
        AthkarOverlayStyle(
            id = 27,
            nameAr = "الشريط السفلي الرفيع",
            descriptionAr = "شريط أنيق بعرض محدود أسفل الشاشة ينزلق للأسفل عند السحب.",
            category = OverlayCategory.BOTTOM_SMART,
            position = OverlayPosition.BOTTOM_SMART,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.MICRO_BOTTOM_BAR,
            durationMs = 380,
            curve = OverlayCurveType.EASE_OUT_BACK
        ),
        AthkarOverlayStyle(
            id = 28,
            nameAr = "بطاقة التذكير الصامتة",
            descriptionAr = "بطاقة صغيرة بزوايا دائرية كبيرة تظهر وتختفي بتأثير التكبير الطفيف.",
            category = OverlayCategory.BOTTOM_SMART,
            position = OverlayPosition.BOTTOM_SMART,
            shapeType = OverlayShapeType.CAPSULE,
            animationType = OverlayAnimationType.AMBIENT_CARD,
            durationMs = 450,
            curve = OverlayCurveType.SPRING_GENTLE
        ),
        AthkarOverlayStyle(
            id = 29,
            nameAr = "المؤقت البصري الصامت",
            descriptionAr = "دائرة صغيرة تتمدد وتنكمش لمدة ٤ ثوانٍ لمساعدة المستخدم على التوقف لحظة للذكر.",
            category = OverlayCategory.BOTTOM_SMART,
            position = OverlayPosition.BOTTOM_SMART,
            shapeType = OverlayShapeType.MAGNETIC_BUBBLE,
            animationType = OverlayAnimationType.SILENT_BREATH_TIMER,
            durationMs = 4000,
            curve = OverlayCurveType.EASE_IN_OUT_SINE
        ),
        AthkarOverlayStyle(
            id = 30,
            nameAr = "الوضع الذكي التكيفي",
            descriptionAr = "يختار موضع وحجم الجزيرة تلقائياً (أعلى الشاشة أو الحافة) حسب اتجاه الشاشة.",
            category = OverlayCategory.BOTTOM_SMART,
            position = OverlayPosition.TOP_CENTER,
            shapeType = OverlayShapeType.DYNAMIC_ISLAND,
            animationType = OverlayAnimationType.ADAPTIVE_SMART_MODE,
            durationMs = 500,
            curve = OverlayCurveType.SPRING_BOUNCY
        )
    )

    fun byId(id: Int): AthkarOverlayStyle = allStyles.firstOrNull { it.id == id } ?: allStyles.first()
}
