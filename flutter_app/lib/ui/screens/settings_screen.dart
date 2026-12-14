import 'package:flutter/material.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';

class SettingsScreen extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final Locale currentLocale;
  final SakeenahThemeMode themeMode;
  final bool notificationsEnabled;
  final bool notifPermGranted;
  final bool locPermGranted;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onToggleNotifications;
  final VoidCallback onRefreshPermissions;

  const SettingsScreen({
    super.key,
    required this.palette,
    required this.currentLocale,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.notifPermGranted,
    required this.locPermGranted,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
    required this.onToggleNotifications,
    required this.onRefreshPermissions,
  });

  bool get _isAr => currentLocale.languageCode == 'ar';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '05',
          title: _isAr ? 'الهوية والنظام' : 'Identity & System',
          subtitle: _isAr
              ? 'المرصد السويسري الطيني • اللغة وأذونات الجهاز'
              : 'Chrono-Swiss Clay • Language & Permissions',
        ),
        const SizedBox(height: 16),

        // اختيار الهوية اللونية (الرواق الطيني / المرصد الأوبسيدياني / النظام)
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isAr ? 'الهوية البصرية المدمجة' : 'Sanctuary Appearance',
                style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'الرواق الطيني' : 'Clay Light',
                      bgPreview: const Color(0xFFF4EFE6),
                      accentPreview: const Color(0xFFA8583B),
                      selected: themeMode == SakeenahThemeMode.clayLight,
                      onTap: () => onThemeModeChanged(SakeenahThemeMode.clayLight),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'المرصد الليلي' : 'Obsidian Night',
                      bgPreview: const Color(0xFF0A0D14),
                      accentPreview: const Color(0xFFD29B6C),
                      selected: themeMode == SakeenahThemeMode.obsidianNight,
                      onTap: () => onThemeModeChanged(SakeenahThemeMode.obsidianNight),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'تلقائي' : 'System',
                      bgPreview: const Color(0xFF5A5248),
                      accentPreview: const Color(0xFFE07A68),
                      selected: themeMode == SakeenahThemeMode.system,
                      onTap: () => onThemeModeChanged(SakeenahThemeMode.system),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SwissHairline(palette: palette),
              const SizedBox(height: 16),
              Text(
                _isAr ? 'اللغة واتجاه الواجهة (RTL / LTR)' : 'Language & Layout Direction',
                style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _langChip('العربية (RTL)', currentLocale.languageCode == 'ar', () => onLocaleChanged(const Locale('ar'))),
                  _langChip('English (LTR)', currentLocale.languageCode == 'en', () => onLocaleChanged(const Locale('en'))),
                  _langChip('Türkçe (LTR)', currentLocale.languageCode == 'tr', () => onLocaleChanged(const Locale('tr'))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // أذونات ومنبهات أندرويد الأصلية
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _isAr ? 'تنبيهات الصلوات المجدولة' : 'Scheduled Prayer Alerts',
                  style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _isAr
                      ? 'ربط مباشر مع خدمة أندرويد Kotlin وإعادة الجدولة بعد التشغيل'
                      : 'Native Android Kotlin alarms with boot reschedule',
                  style: TextStyle(color: palette.inkMuted, fontSize: 12),
                ),
                value: notificationsEnabled,
                thumbColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected) ? palette.carmine : palette.inkSubtle,
                ),
                trackColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? palette.carmine.withValues(alpha: 0.25)
                      : palette.surfaceMuted,
                ),
                onChanged: onToggleNotifications,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SanctuaryPill(
                    palette: palette,
                    label: _isAr
                        ? 'الإشعارات: ${notifPermGranted ? "مفعّلة" : "تحتاج إذن"}'
                        : 'Notifications: ${notifPermGranted ? "Ready" : "Pending"}',
                    icon: Icons.notifications_outlined,
                    accentCarmine: !notifPermGranted,
                  ),
                  SanctuaryPill(
                    palette: palette,
                    label: _isAr
                        ? 'الموقع: ${locPermGranted ? "تلقائي" : "يدوي"}'
                        : 'Location: ${locPermGranted ? "Auto" : "Manual"}',
                    icon: Icons.location_on_outlined,
                  ),
                  ActionChip(
                    label: Text(_isAr ? 'فحص الأذونات' : 'Check Permissions'),
                    onPressed: onRefreshPermissions,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.android_rounded, color: palette.celestial, size: 28),
            title: Text(
              _isAr ? 'مساحة Kotlin الأصلية' : 'Native Kotlin workspace',
              style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              _isAr
                  ? 'فتح الواجهة الأصلية المحفوظة للحساب والوظائف المدمجة'
                  : 'Open the preserved native workspace for account and host features',
              style: TextStyle(color: palette.inkMuted, fontSize: 12),
            ),
            trailing: Icon(Icons.open_in_new_rounded, color: palette.inkSubtle),
            onTap: () async {
              await AndroidNativeBridge.openNativeDashboard();
            },
          ),
        ),
      ],
    );
  }

  Widget _langChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      selected: selected,
      selectedColor: palette.celestial,
      backgroundColor: palette.surfaceMuted,
      side: BorderSide(color: selected ? palette.celestial : palette.hairline, width: 0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      label: Text(
        label,
        style: TextStyle(
          color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _ThemeSwatchCard extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final String title;
  final Color bgPreview;
  final Color accentPreview;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeSwatchCard({
    required this.palette,
    required this.title,
    required this.bgPreview,
    required this.accentPreview,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? palette.carmine : palette.hairline,
            width: selected ? 1.5 : 0.8,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 30,
              decoration: BoxDecoration(
                color: bgPreview,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.hairline),
              ),
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: accentPreview, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.ink,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
