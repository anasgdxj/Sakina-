import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';

import '../services/sakinah_v2_controller.dart';
import '../theme/sakinah_tokens.dart';

class SettingsV2Screen extends StatelessWidget {
  final SakinahV2Controller controller;
  final VoidCallback onOpenZad;
  final VoidCallback onReplayIntroduction;

  const SettingsV2Screen({
    super.key,
    required this.controller,
    required this.onOpenZad,
    required this.onReplayIntroduction,
  });

  static const Map<String, String> _methodLabelsAr = {
    'UMM_AL_QURA': 'أم القرى',
    'MWL': 'رابطة العالم الإسلامي',
    'ISNA': 'ISNA',
    'EGYPT': 'الهيئة المصرية',
    'DIYANET': 'ديانت',
    'KARACHI': 'كراتشي',
  };

  static const Map<String, String> _methodLabelsEn = {
    'UMM_AL_QURA': 'Umm al-Qura',
    'MWL': 'Muslim World League',
    'ISNA': 'ISNA',
    'EGYPT': 'Egypt',
    'DIYANET': 'Diyanet',
    'KARACHI': 'Karachi',
  };

  String _formatQuietTime(int minutes, bool isAr) {
    final normalized = ((minutes % 1440) + 1440) % 1440;
    final hour24 = normalized ~/ 60;
    final min = normalized % 60;
    final isPm = hour24 >= 12;
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final suffix = isAr ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
    return '$hour12:${min.toString().padLeft(2, '0')} $suffix';
  }

  Future<void> _pickTime(BuildContext context, bool isStart) async {
    final current = isStart ? controller.quietStartMinutes : controller.quietEndMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final mins = picked.hour * 60 + picked.minute;
    if (isStart) {
      await controller.setQuietHours(mins, controller.quietEndMinutes);
    } else {
      await controller.setQuietHours(controller.quietStartMinutes, mins);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = controller.isArabic;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SakinahBackdrop(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      SakinahPressScale(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: palette.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: palette.border),
                          ),
                          child: Icon(
                            CupertinoIcons.chevron_back,
                            size: 18,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isAr ? 'الحساب والإعدادات' : 'Account & Settings',
                        style: SakinahType.ui(
                          size: 22,
                          weight: FontWeight.w800,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  SakinahInsetGroup(
                    header: isAr ? 'الجزيرة العائمة' : 'Floating Dhikr Island',
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isAr
                                  ? 'تظهر الجزيرة فوق التطبيقات الأخرى بعد موافقتك من إعدادات أندرويد. يمكنك سحبها لتغيير مكانها والضغط عليها لتبديل الذكر.'
                                  : 'Show the dhikr pill above other apps after granting Android special access. Drag it to reposition and tap to change the dhikr.',
                              style: SakinahType.ui(size: 12, color: palette.textSecondary, height: 1.55),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () async {
                                final granted = await AndroidNativeBridge.isFloatingIslandPermissionGranted();
                                if (!granted) {
                                  await AndroidNativeBridge.requestFloatingIslandPermission();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(isAr
                                          ? 'فعّل «الظهور فوق التطبيقات الأخرى» لسكينة، ثم ارجع واضغط تفعيل مرة أخرى.'
                                          : 'Allow display over other apps for Sakinah, return here, then tap Enable again.'),
                                    ),
                                  );
                                  return;
                                }
                                final started = await AndroidNativeBridge.startFloatingIsland();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(started
                                        ? (isAr ? 'الجزيرة العائمة تعمل الآن فوق التطبيقات.' : 'The floating island is now active above apps.')
                                        : (isAr ? 'تعذر تشغيل الجزيرة العائمة.' : 'Could not start the floating island.')),
                                  ),
                                );
                              },
                              icon: const Icon(CupertinoIcons.rectangle_on_rectangle),
                              label: Text(isAr ? 'تفعيل فوق التطبيقات' : 'Enable over apps'),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final stopped = await AndroidNativeBridge.stopFloatingIsland();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(stopped
                                        ? (isAr ? 'تم إيقاف الجزيرة العائمة.' : 'Floating island stopped.')
                                        : (isAr ? 'الجزيرة العائمة متوقفة بالفعل.' : 'Floating island is already stopped.')),
                                  ),
                                );
                              },
                              icon: const Icon(CupertinoIcons.stop_circle),
                              label: Text(isAr ? 'إيقاف الجزيرة العائمة' : 'Stop floating island'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Appearance & Language (Single unified control, no duplicate surface style)
                  SakinahInsetGroup(
                    header: isAr ? 'المظهر واللغة' : 'Appearance & Language',
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 14),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.battery_100, color: palette.accent, size: 19),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  isAr
                                      ? 'لمنع أندرويد من تقييد تنبيهات الأذكار في الخلفية، اسمح لسكينة بالعمل دون تحسين البطارية.'
                                      : 'Allow Sakinah to run without battery optimization so Android is less likely to restrict background reminders.',
                                  style: SakinahType.ui(size: 11.5, color: palette.textSecondary),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () async {
                                  final granted = await AndroidNativeBridge.requestAdhkarBatteryProtection();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(granted
                                          ? (isAr ? 'حماية البطارية مفعّلة لسكينة.' : 'Battery protection is active for Sakinah.')
                                          : (isAr ? 'راجع نافذة النظام واسمح بتجاوز تحسين البطارية.' : 'Review the system prompt and allow the battery-optimization exemption.')),
                                    ),
                                  );
                                },
                                child: Text(isAr ? 'السماح' : 'Allow'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isAr ? 'الوضع' : 'Theme Mode',
                              style: SakinahType.ui(
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: palette.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            CupertinoSlidingSegmentedControl<SakinahSurfaceMode>(
                              groupValue: controller.surfaceMode,
                              thumbColor: palette.surface,
                              backgroundColor: palette.surfaceSecondary,
                              children: {
                                SakinahSurfaceMode.light: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    isAr ? 'فاتح' : 'Light',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                                SakinahSurfaceMode.dark: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    isAr ? 'ليلي' : 'Dark',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                                SakinahSurfaceMode.glass: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    isAr ? 'زجاجي' : 'Glass',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                              },
                              onValueChanged: (mode) {
                                if (mode != null) controller.setSurfaceMode(mode);
                              },
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isAr ? 'اللغة' : 'Language',
                              style: SakinahType.ui(
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: palette.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            CupertinoSlidingSegmentedControl<String>(
                              groupValue: controller.lang,
                              thumbColor: palette.surface,
                              backgroundColor: palette.surfaceSecondary,
                              children: {
                                'ar': Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    'العربية',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                                'en': Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    'English',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                                'tr': Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    'Türkçe',
                                    style: SakinahType.ui(
                                      size: 13,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                              },
                              onValueChanged: (code) {
                                if (code != null) controller.setLocale(Locale(code));
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Mishkat & Quiet Hours
                  SakinahInsetGroup(
                    header: isAr ? 'السكينة والليالي' : 'Mishkat & Quiet Hours',
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            SakinahMonolineCrescent(size: 18, color: palette.accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'عالم مِشْكَاة' : 'Mishkat World',
                                    style: SakinahType.ui(
                                      size: 15,
                                      weight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    isAr ? 'رمضان وقيام الليل' : 'Ramadan & Night Vigil',
                                    style: SakinahType.ui(
                                      size: 12,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CupertinoSwitch(
                              value: controller.mishkatEnabled,
                              activeTrackColor: palette.accent,
                              onChanged: controller.setMishkatEnabled,
                            ),
                          ],
                        ),
                      ),
                      // Inline compact Quiet Hours pills in the same row
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.moon_zzz,
                              size: 18,
                              color: palette.accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isAr ? 'ساعات الهدوء' : 'Quiet Hours',
                                style: SakinahType.ui(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            _QuietTimePill(
                              label: _formatQuietTime(controller.quietStartMinutes, isAr),
                              onTap: () => _pickTime(context, true),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                '–',
                                style: SakinahType.ui(
                                  size: 13,
                                  color: palette.textTertiary,
                                ),
                              ),
                            ),
                            _QuietTimePill(
                              label: _formatQuietTime(controller.quietEndMinutes, isAr),
                              onTap: () => _pickTime(context, false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Prayer & Notifications
                  SakinahInsetGroup(
                    header: isAr ? 'المواقيت والتنبيهات' : 'Prayer & Notifications',
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Row(
                          children: [
                            Icon(CupertinoIcons.bell, size: 18, color: palette.accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isAr ? 'تنبيهات الصلوات' : 'Prayer Reminders',
                                style: SakinahType.ui(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            CupertinoSwitch(
                              value: controller.notificationsEnabled,
                              activeTrackColor: palette.accent,
                              onChanged: controller.toggleNotifications,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(46, 0, 16, 12),
                        child: Text(
                          controller.notificationsEnabled && controller.notifPermGranted
                              ? (isAr ? 'التنبيهات مفعّلة للصلوات الخمس.' : 'Reminders are enabled for all five prayers.')
                              : (controller.locationLabel.contains('مرجع احتياطي')
                                  ? (isAr ? 'حدّد موقعك أولاً حتى تصلك تنبيهات الصلاة في أوقاتها الصحيحة.' : 'Set your location first to receive accurate prayer reminders.')
                                  : (isAr ? 'فعّل المفتاح لمنح إذن الإشعارات وجدولة مواقيت الصلاة.' : 'Turn on the switch to grant notification access and schedule prayer times.')),
                          style: SakinahType.ui(
                            size: 11.5,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${isAr ? 'الموقع الحالي' : 'Prayer location'}: ${controller.locationLabel}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: SakinahType.ui(
                                      size: 12,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: controller.isLocating
                                      ? null
                                      : () => controller.refreshLocation(requestPermission: true),
                                  icon: controller.isLocating
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(CupertinoIcons.location_fill, size: 15),
                                  label: Text(isAr ? 'استخدم موقعي' : 'Use my location'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isAr ? 'طريقة حساب المواقيت' : 'Calculation Method',
                              style: SakinahType.ui(
                                size: 13.5,
                                weight: FontWeight.w600,
                                color: palette.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: (isAr ? _methodLabelsAr : _methodLabelsEn)
                                  .entries
                                  .map((e) {
                                final selected = controller.prayerMethodId == e.key;
                                return SakinahPressScale(
                                  onTap: () => controller.updatePrayerMethod(e.key),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? palette.accent
                                          : palette.surfaceSecondary,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      e.value,
                                      style: SakinahType.ui(
                                        size: 12.5,
                                        weight: FontWeight.w600,
                                        color: selected
                                            ? (palette.isDark
                                                ? const Color(0xFF0C0D10)
                                                : Colors.white)
                                            : palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SakinahInsetGroup(
                    header: isAr ? 'مركز الأدوات' : 'Tools Center',
                    children: [
                      SakinahPressScale(
                        onTap: () async {
                          await controller.syncNativeState();
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          onOpenZad();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.square_stack_3d_up, size: 19, color: palette.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAr ? 'الأذكار والحفظ والمواقيت' : 'Adhkar, Review & Prayer',
                                      style: SakinahType.ui(size: 14.5, weight: FontWeight.w700, color: palette.textPrimary),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isAr ? 'انتقل إلى أدوات سكينة داخل التطبيق' : 'Open Sakinah tools without leaving the app',
                                      style: SakinahType.ui(size: 12, color: palette.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(CupertinoIcons.chevron_forward, size: 16, color: palette.textTertiary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SakinahInsetGroup(
                    header: isAr ? 'عن سكينة' : 'About Sakinah',
                    children: [
                      SakinahPressScale(
                        onTap: () {
                          Navigator.of(context).pop();
                          onReplayIntroduction();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                          child: Row(
                            children: [
                              Icon(CupertinoIcons.play_circle, size: 19, color: palette.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isAr ? 'إعادة التعريف بالتطبيق' : 'Replay app introduction',
                                      style: SakinahType.ui(
                                        size: 14.5,
                                        weight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isAr ? 'شاهد شاشتي التعريف من البداية' : 'View both introduction screens again',
                                      style: SakinahType.ui(
                                        size: 12,
                                        color: palette.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(CupertinoIcons.chevron_forward, size: 16, color: palette.textTertiary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietTimePill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuietTimePill({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return SakinahPressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: palette.surfaceSecondary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          label,
          style: SakinahType.numeric(
            size: 12,
            weight: FontWeight.w600,
            color: palette.textPrimary,
          ),
        ),
      ),
    );
  }
}
