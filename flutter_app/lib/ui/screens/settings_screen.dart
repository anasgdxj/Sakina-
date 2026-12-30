import 'package:flutter/material.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/ambient_sound_card.dart';
import '../widgets/sanctuary_dock_clearance.dart';
import '../widgets/sanctuary_section_card.dart';
import '../widgets/quiet_hours_settings_card.dart';

class SettingsScreen extends StatelessWidget {
  /// Hidden for Google Play installs: Play policy forbids self-updating APKs.
  final bool hideSelfUpdate;
  final SakeenahSanctuaryPalette palette;
  final Locale currentLocale;
  final SakeenahThemeMode themeMode;
  final bool notificationsEnabled;
  final bool notifPermGranted;
  final bool locPermGranted;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;
  final ValueChanged<bool> onToggleNotifications;
  final bool accountBusy;
  final Map<String, dynamic> accountStatus;
  final VoidCallback onSignInWithGoogle;
  final VoidCallback onSignOutGoogle;
  final bool smartHapticsEnabled;
  final ValueChanged<bool> onToggleSmartHaptics;
  final VoidCallback onRefreshPermissions;
  final bool backupBusy;
  final String? backupFeedback;
  final bool backupFeedbackIsError;
  final VoidCallback onExportBackup;
  final VoidCallback onImportBackup;
  final bool appUpdateBusy;
  final Map<String, dynamic>? appUpdateStatus;
  final VoidCallback onCheckAppUpdate;
  final VoidCallback onDownloadAppUpdate;
  final VoidCallback onInstallAppUpdate;

  const SettingsScreen({
    super.key,
    this.hideSelfUpdate = false,
    required this.palette,
    required this.currentLocale,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.notifPermGranted,
    required this.locPermGranted,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
    required this.onToggleNotifications,
    required this.accountBusy,
    required this.accountStatus,
    required this.onSignInWithGoogle,
    required this.onSignOutGoogle,
    required this.smartHapticsEnabled,
    required this.onToggleSmartHaptics,
    required this.onRefreshPermissions,
    required this.backupBusy,
    required this.backupFeedback,
    required this.backupFeedbackIsError,
    required this.onExportBackup,
    required this.onImportBackup,
    required this.appUpdateBusy,
    required this.appUpdateStatus,
    required this.onCheckAppUpdate,
    required this.onDownloadAppUpdate,
    required this.onInstallAppUpdate,
  });

  bool get _isAr => currentLocale.languageCode == 'ar';

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final updateState = appUpdateStatus ?? const <String, dynamic>{};
    final updateStatus = updateState['status']?.toString() ?? 'idle';
    final updateAvailable = updateStatus == 'available';
    final updateDownloaded = updateStatus == 'downloaded';
    final updateSizeBytes = (updateState['sizeBytes'] as num?)?.toDouble() ?? 0;
    final updateSizeLabel = updateSizeBytes > 0
        ? '${(updateSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
        : '';
    String? updateMessage = updateState['message']?.toString();
    if (updateMessage == null || updateMessage.isEmpty) {
      if (updateAvailable) {
        updateMessage = _isAr
            ? 'يتوفر الإصدار ${updateState['versionName'] ?? ''} لمعمارية ${updateState['abi'] ?? ''} ${updateSizeLabel.isEmpty ? '' : '• $updateSizeLabel'}'
            : 'Version ${updateState['versionName'] ?? ''} is available for ${updateState['abi'] ?? ''} ${updateSizeLabel.isEmpty ? '' : '• $updateSizeLabel'}';
      } else if (updateDownloaded) {
        updateMessage = _isAr
            ? 'تم تنزيل ملف التحديث والتحقق من سلامته. يمكنك تثبيته الآن.'
            : 'The update was downloaded and verified. It is ready to install.';
      } else if (updateStatus == 'up_to_date') {
        updateMessage =
            _isAr ? 'التطبيق محدّث إلى آخر إصدار.' : 'The app is up to date.';
      } else if (updateStatus == 'unsupported_abi') {
        updateMessage = _isAr
            ? 'هذا التحديث لا يحتوي على ملف متوافق مع معمارية هذا الجهاز.'
            : 'This release does not include an APK compatible with this device.';
      } else if (updateStatus == 'failed') {
        updateMessage = _isAr
            ? 'تعذّر فحص التحديثات. حاول لاحقاً.'
            : 'Could not check for updates. Try again later.';
      }
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, dockClearance),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '05',
          title: _isAr ? 'الهوية والنظام' : 'Identity & System',
          subtitle: _isAr
              ? 'المظهر واللغة وأذونات الجهاز'
              : 'Appearance, language & device permissions',
        ),
        const SizedBox(height: 16),
        AmbientSoundCard(palette: palette, isArabic: _isAr),
        const SizedBox(height: 14),
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.account_circle_outlined,
                      color: palette.terracotta, size: 22),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _isAr ? 'الحساب الاختياري' : 'Optional account',
                      style: TextStyle(
                          color: palette.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (accountBusy)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: palette.terracotta),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                _isAr
                    ? 'يمكنك استخدام سكينة كضيف دون تسجيل. تسجيل Google اختياري، ولا تُرفع بياناتك المحلية تلقائياً.'
                    : 'Use Sakeenah as a guest without signing in. Google Sign-In is optional; local data is not uploaded automatically.',
                style: TextStyle(
                    color: palette.inkMuted, fontSize: 12.5, height: 1.55),
              ),
              if (accountStatus['signedIn'] == true) ...[
                const SizedBox(height: 8),
                Text(
                  _isAr
                      ? 'متصل عبر Google ${accountStatus['displayName']?.toString() ?? ''}'
                      : 'Connected with Google ${accountStatus['displayName']?.toString() ?? ''}',
                  style: TextStyle(
                      color: palette.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  _isAr
                      ? 'تستخدم التطبيق حالياً كضيف.'
                      : 'You are currently using the app as a guest.',
                  style: TextStyle(color: palette.inkMuted, fontSize: 12),
                ),
              ],
              if (accountStatus['message'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  accountStatus['message'].toString(),
                  style: TextStyle(color: palette.inkMuted, fontSize: 11.5),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  if (accountStatus['signedIn'] == true)
                    OutlinedButton.icon(
                      onPressed: accountBusy ? null : onSignOutGoogle,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(_isAr ? 'تسجيل الخروج' : 'Sign out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.ink,
                        side: BorderSide(color: palette.hairline),
                      ),
                    )
                  else
                    FilledButton.icon(
                      onPressed: accountBusy ? null : onSignInWithGoogle,
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: Text(_isAr
                          ? 'المتابعة باستخدام Google'
                          : 'Continue with Google'),
                      style: FilledButton.styleFrom(
                          backgroundColor: palette.celestial),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Sanctuary Light: fixed light/dark modes plus time-responsive automatic mode.
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isAr ? 'ضوء المحراب' : 'Sanctuary Light',
                style: TextStyle(
                    color: palette.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'ضوء النهار' : 'Daylight',
                      bgPreview: const Color(0xFFF3EFE7),
                      accentPreview: const Color(0xFF927B62),
                      selected: themeMode == SakeenahThemeMode.clayLight,
                      onTap: () =>
                          onThemeModeChanged(SakeenahThemeMode.clayLight),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'ليل السكينة' : 'Sanctuary Night',
                      bgPreview: const Color(0xFF0B1019),
                      accentPreview: const Color(0xFFD6B27F),
                      selected: themeMode == SakeenahThemeMode.obsidianNight,
                      onTap: () =>
                          onThemeModeChanged(SakeenahThemeMode.obsidianNight),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ThemeSwatchCard(
                      palette: palette,
                      title: _isAr ? 'تلقائي' : 'Automatic',
                      bgPreview: const Color(0xFFF5F1E8),
                      accentPreview: const Color(0xFFB87958),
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
                _isAr
                    ? 'اللغة واتجاه الواجهة (RTL / LTR)'
                    : 'Language & Layout Direction',
                style: TextStyle(
                    color: palette.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _langChip('العربية (RTL)', currentLocale.languageCode == 'ar',
                      () => onLocaleChanged(const Locale('ar'))),
                  _langChip('English (LTR)', currentLocale.languageCode == 'en',
                      () => onLocaleChanged(const Locale('en'))),
                  _langChip('Türkçe (LTR)', currentLocale.languageCode == 'tr',
                      () => onLocaleChanged(const Locale('tr'))),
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
          child: SanctuaryCollapsibleSection(
            icon: Icons.notifications_active_outlined,
            title: _isAr ? 'التنبيهات والاهتزاز' : 'Alerts & haptics',
            subtitle: _isAr
                ? 'خيارات التنبيهات والاهتزاز'
                : 'Secondary controls in a compact section',
            inkColor: palette.ink,
            mutedInkColor: palette.inkMuted,
            accentColor: palette.terracotta,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _isAr
                          ? 'تنبيهات الصلوات المجدولة'
                          : 'Scheduled Prayer Alerts',
                      style: TextStyle(
                          color: palette.ink, fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      _isAr
                          ? 'ربط مباشر مع خدمة أندرويد Kotlin وإعادة الجدولة بعد التشغيل'
                          : 'Native Android Kotlin alarms with boot reschedule',
                      style: TextStyle(color: palette.inkMuted, fontSize: 12),
                    ),
                    value: notificationsEnabled,
                    thumbColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? palette.carmine
                          : palette.inkSubtle,
                    ),
                    trackColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? palette.carmine.withValues(alpha: 0.25)
                          : palette.surfaceMuted,
                    ),
                    onChanged: onToggleNotifications,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _isAr ? 'الاهتزاز الذكي للمسبحة' : 'Smart Tasbih Haptics',
                      style: TextStyle(
                          color: palette.ink, fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      _isAr
                          ? 'نبضة خفيفة للعدّ، ونمط مميز عند ٣٣ واكتمال الهدف'
                          : 'Light count ticks with distinct 33-count and target-complete patterns',
                      style: TextStyle(color: palette.inkMuted, fontSize: 12),
                    ),
                    value: smartHapticsEnabled,
                    thumbColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? palette.carmine
                          : palette.inkSubtle,
                    ),
                    trackColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? palette.carmine.withValues(alpha: 0.25)
                          : palette.surfaceMuted,
                    ),
                    onChanged: onToggleSmartHaptics,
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
                            ? 'إذن الموقع: ${locPermGranted ? "مسموح" : "غير ممنوح"}'
                            : 'Location permission: ${locPermGranted ? "Granted" : "Not granted"}',
                        icon: Icons.location_on_outlined,
                      ),
                      ActionChip(
                        label:
                            Text(_isAr ? 'فحص الأذونات' : 'Check Permissions'),
                        onPressed: onRefreshPermissions,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        QuietHoursSettingsCard(palette: palette, isArabic: _isAr),
        const SizedBox(height: 16),
        if (!hideSelfUpdate) ...[
          const SizedBox(height: 0),
          SanctuaryCanvasBlock(
            palette: palette,
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.system_update_alt_rounded,
                        color: palette.terracotta, size: 22),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        _isAr ? 'تحديث التطبيق' : 'App updates',
                        style: TextStyle(
                            color: palette.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (appUpdateBusy)
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: palette.terracotta),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  _isAr
                      ? 'افحص الإصدار الرسمي، نزّل ملف جهازك فقط، ثم تحقّق منه قبل فتح مثبت أندرويد.'
                      : 'Check the official release, download only the APK for this device, and verify it before opening Android Installer.',
                  style: TextStyle(
                      color: palette.inkMuted, fontSize: 12.5, height: 1.55),
                ),
                if (updateMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    updateMessage,
                    style: TextStyle(
                        color: palette.ink, fontSize: 12.5, height: 1.5),
                  ),
                ],
                if (updateAvailable &&
                    (updateState['releaseNotes']?.toString().isNotEmpty ??
                        false)) ...[
                  const SizedBox(height: 6),
                  Text(
                    updateState['releaseNotes'].toString(),
                    style: TextStyle(
                        color: palette.inkMuted, fontSize: 12, height: 1.45),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    OutlinedButton.icon(
                      onPressed: appUpdateBusy ? null : onCheckAppUpdate,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(_isAr ? 'فحص التحديثات' : 'Check updates'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.ink,
                        side: BorderSide(color: palette.hairline),
                      ),
                    ),
                    if (updateAvailable)
                      FilledButton.icon(
                        onPressed: appUpdateBusy ? null : onDownloadAppUpdate,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label:
                            Text(_isAr ? 'تنزيل التحديث' : 'Download update'),
                        style: FilledButton.styleFrom(
                            backgroundColor: palette.celestial),
                      ),
                    if (updateDownloaded)
                      FilledButton.icon(
                        onPressed: appUpdateBusy ? null : onInstallAppUpdate,
                        icon:
                            const Icon(Icons.install_mobile_rounded, size: 18),
                        label: Text(_isAr ? 'تثبيت التحديث' : 'Install update'),
                        style: FilledButton.styleFrom(
                            backgroundColor: palette.celestial),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        SanctuaryCanvasBlock(
          palette: palette,
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.backup_outlined,
                      color: palette.terracotta, size: 22),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _isAr ? 'النسخ الاحتياطي والاستعادة' : 'Backup & Restore',
                      style: TextStyle(
                          color: palette.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (backupBusy)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: palette.terracotta),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                _isAr
                    ? 'بياناتك تبقى محلية ولا يُفعّل التطبيق النسخ السحابي التلقائي. عند التصدير تختار مكان حفظ الملف بنفسك، ويمكنك استعادة نسخة نور الأبد القديمة.'
                    : 'Your app data stays local; automatic Android backup is disabled. When exporting, you choose the file destination. You can also restore an older Noor Al-Abad backup.',
                style: TextStyle(
                    color: palette.inkMuted, fontSize: 12.5, height: 1.55),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  OutlinedButton.icon(
                    onPressed: backupBusy ? null : onExportBackup,
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: Text(_isAr ? 'تصدير نسخة' : 'Export backup'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.ink,
                      side: BorderSide(color: palette.hairline),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: backupBusy ? null : onImportBackup,
                    icon: const Icon(Icons.file_upload_outlined, size: 18),
                    label: Text(_isAr ? 'استعادة نسخة' : 'Restore backup'),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.celestial,
                      foregroundColor:
                          palette.isDark ? Colors.white : palette.canvas,
                    ),
                  ),
                ],
              ),
              if (backupFeedback != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      backupFeedbackIsError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      color: backupFeedbackIsError
                          ? palette.carmine
                          : palette.terracotta,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        backupFeedback!,
                        style: TextStyle(
                            color: palette.ink, fontSize: 12.5, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _langChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      selected: selected,
      selectedColor: sanctuaryChipSelectedBackground(palette),
      checkmarkColor: sanctuaryChipSelectedForeground(palette),
      backgroundColor: palette.surfaceMuted,
      side: BorderSide(
          color: selected ? palette.celestial : palette.hairline, width: 0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      label: Text(
        label,
        style: TextStyle(
          color:
              selected ? sanctuaryChipSelectedForeground(palette) : palette.ink,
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
                  decoration: BoxDecoration(
                      color: accentPreview, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              overflow: TextOverflow.fade,
              style: TextStyle(
                color: palette.ink,
                fontSize: 10.8,
                height: 1.25,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
