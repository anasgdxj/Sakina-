-- Sakina Plus catalog: expose only the Plus capability that is implemented today.
-- Apply to Sakina staging D1. Production pricing stays unchanged until cutover approval.

UPDATE membership_plans
SET
  name_ar = 'سكينة مجانية',
  name_en = 'Sakina Free',
  description_ar = 'جميع العبادات الأساسية متاحة مجاناً دون إعلانات.',
  description_en = 'Core Quran and worship features remain free with no ads.',
  billing_cycle = 'free',
  duration_days = NULL,
  price_cents = 0,
  currency = 'USD',
  badge_ar = 'مجاني دائماً',
  badge_en = 'Free Forever',
  features_json = '[{"key":"core_quran_adhkar","titleAr":"القرآن والأذكار والعبادات الأساسية","titleEn":"Quran, adhkar and core worship features","freeIncluded":true,"plusIncluded":true},{"key":"cloud_backup_sync","titleAr":"مزامنة سحابية اختيارية بعد تسجيل الدخول","titleEn":"Optional cloud sync when signed in","freeIncluded":true,"plusIncluded":true}]',
  is_active = 1,
  sort_order = 1,
  updated_at = '2026-12-24T17:55:00.000Z',
  updated_by = 'sakina_migration'
WHERE code = 'free';

UPDATE membership_plans
SET
  name_ar = 'سكينة بلس — شهري',
  name_en = 'Sakina Plus Monthly',
  description_ar = 'تحليلات متقدمة لوتيرة الختمة والمواظبة لمدة 30 يوماً.',
  description_en = 'Advanced 30-day Khatmah pace and habit analytics.',
  billing_cycle = 'monthly',
  duration_days = 30,
  price_cents = 299,
  currency = 'USD',
  badge_ar = 'مرن شهرياً',
  badge_en = 'Monthly',
  features_json = '[{"key":"extended_khatmah_analytics","titleAr":"تحليلات متقدمة لوتيرة الختمة والمواظبة لمدة 30 يوماً","titleEn":"Advanced 30-day Khatmah pace and habit analytics","freeIncluded":false,"plusIncluded":true}]',
  is_active = 1,
  sort_order = 2,
  updated_at = '2026-12-24T17:55:00.000Z',
  updated_by = 'sakina_migration'
WHERE code = 'monthly';

UPDATE membership_plans
SET
  name_ar = 'سكينة بلس — سنوي',
  name_en = 'Sakina Plus Yearly',
  description_ar = 'تحليلات متقدمة لوتيرة الختمة والمواظبة طوال العام.',
  description_en = 'Advanced Khatmah pace and habit analytics for one year.',
  billing_cycle = 'yearly',
  duration_days = 365,
  price_cents = 2499,
  currency = 'USD',
  badge_ar = 'الأكثر توفيراً',
  badge_en = 'Best Value',
  features_json = '[{"key":"extended_khatmah_analytics","titleAr":"تحليلات متقدمة لوتيرة الختمة والمواظبة لمدة 30 يوماً","titleEn":"Advanced 30-day Khatmah pace and habit analytics","freeIncluded":false,"plusIncluded":true}]',
  is_active = 1,
  sort_order = 3,
  updated_at = '2026-12-24T17:55:00.000Z',
  updated_by = 'sakina_migration'
WHERE code = 'yearly';

UPDATE membership_plans
SET
  name_ar = 'سكينة بلس — مدى الحياة',
  name_en = 'Sakina Plus Lifetime',
  description_ar = 'دفع مرة واحدة للوصول الدائم إلى التحليلات المتقدمة.',
  description_en = 'One-time payment for lifetime access to advanced analytics.',
  billing_cycle = 'lifetime',
  duration_days = NULL,
  price_cents = 5999,
  currency = 'USD',
  badge_ar = 'دفع مرة واحدة',
  badge_en = 'Lifetime',
  features_json = '[{"key":"extended_khatmah_analytics","titleAr":"تحليلات متقدمة لوتيرة الختمة والمواظبة لمدة 30 يوماً","titleEn":"Advanced 30-day Khatmah pace and habit analytics","freeIncluded":false,"plusIncluded":true}]',
  is_active = 1,
  sort_order = 4,
  updated_at = '2026-12-24T17:55:00.000Z',
  updated_by = 'sakina_migration'
WHERE code = 'lifetime';
