package com.example.domain.model

enum class OverlayCategory(val titleArabic: String, val rangeLabel: String) {
    DYNAMIC_ISLAND("الجزيرة الديناميكية والكبسولات", "١–٨"),
    SIDE_TABS("ألسنة الحواف الجانبية", "٩–١٤"),
    SMART_BUBBLES("الفقاعات والأيقونات الذكية", "١٥–٢٠"),
    FRAMELESS_TEXT("النصوص الحرة بدون إطار", "٢١–٢٥"),
    BOTTOM_SMART("التنبيهات السفلية والذكية", "٢٦–٣٠")
}

enum class OverlayPosition(val labelArabic: String) {
    TOP_CENTER("أعلى المنتصف"),
    SIDE_EDGE("حافة جانبية"),
    BOTTOM_SMART("أسفل الشاشة")
}

enum class OverlayShapeType(val labelArabic: String) {
    CAPSULE("كبسولة"),
    DYNAMIC_ISLAND("جزيرة ديناميكية"),
    SIDE_TAB("لسان جانبي"),
    MAGNETIC_BUBBLE("فقاعة مغناطيسية"),
    FRAMELESS_TEXT("نص حر بدون إطار")
}

enum class OverlayCurveType(val labelArabic: String) {
    SPRING_BOUNCY("حركة زمبركية مرنة"),
    SPRING_GENTLE("حركة زمبركية هادئة"),
    EASE_OUT_BACK("تباطؤ ارتدادي ناعم"),
    EASE_IN_OUT_SINE("موجة تنفسية متزنة"),
    LINEAR_SMOOTH("انسياب خطي هادئ")
}

enum class OverlayAnimationType {
    DYNAMIC_ISLAND_EXPAND,      // 1
    FROSTED_GLASS_PILL,         // 2
    SOFT_GLOW_PULSE,            // 3
    TOP_NOTCH_DROP,             // 4
    SPLIT_ISLAND,               // 5
    PROGRESS_PILL,              // 6
    LIQUID_MORPH,               // 7
    QUICK_TASBIH_MINI_BAR,      // 8
    EDGE_TAB_SLIDE,             // 9
    SIDE_ORIGAMI_UNFOLD,        // 10
    EDGE_LIGHT_STREAK,          // 11
    MAGNETIC_EDGE_PILL,         // 12
    RTL_ELASTIC_SLIDE,          // 13
    TRANSLUCENT_SIDE_DOCK,      // 14
    MAGNETIC_CHAT_HEAD,         // 15
    RADIAL_RING_EXPAND,         // 16
    GHOST_TOUCH_BUBBLE,         // 17
    CRESCENT_MICRO_BADGE,       // 18
    ORBIT_DOT,                  // 19
    BUBBLE_WITH_TOOLTIP,        // 20
    FRAMELESS_SHADOW_TEXT,      // 21
    STAGGERED_WORD_FADE,        // 22
    SUBTLE_TICKER,              // 23
    BREATHING_TYPOGRAPHY,       // 24
    CALLIGRAPHY_REVEAL,         // 25
    SMART_BOTTOM_PILL,          // 26
    MICRO_BOTTOM_BAR,           // 27
    AMBIENT_CARD,               // 28
    SILENT_BREATH_TIMER,        // 29
    ADAPTIVE_SMART_MODE         // 30
}

data class AthkarOverlayStyle(
    val id: Int,
    val nameAr: String,
    val descriptionAr: String,
    val category: OverlayCategory,
    val position: OverlayPosition,
    val shapeType: OverlayShapeType,
    val animationType: OverlayAnimationType,
    val durationMs: Int,
    val curve: OverlayCurveType
)

data class OverlayCustomizationSettings(
    val selectedStyleId: Int = 1,
    val opacity: Float = 0.92f,
    val fontSizeSp: Float = 15f,
    val autoDismissSeconds: Int = 6,
    val repeatIntervalSeconds: Int = 30,
    val repeatIntervalMinutes: Int = 15,
    val hapticEnabled: Boolean = true,
    val animationPreset: String = "slide",
    val passThroughEnabled: Boolean = false,
    val autoSpeak: Boolean = false,
    val quietHoursEnabled: Boolean = false,
    val quietHoursStartMinute: Int = 23 * 60,
    val quietHoursEndMinute: Int = 6 * 60,
    val pauseGames: Boolean = false,
    val pauseVideo: Boolean = false,
    val pauseCamera: Boolean = false,
    val isOverlayActive: Boolean = false
)
