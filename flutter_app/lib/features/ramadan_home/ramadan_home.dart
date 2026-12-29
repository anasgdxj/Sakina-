import 'package:flutter/material.dart';

import '../../app/sakeenah_v4_shell.dart';
import '../../design/sakeenah_v4_tokens.dart';
import '../account/account_screen.dart';
import '../now/now_day_repository.dart';
import '../worship/adhkar/adhkar_screen.dart';
import '../worship/prayer/prayer_times_screen.dart';
import '../worship/quran/quran_reader_screen.dart';
import 'ramadan_today_screen.dart';

class RamadanHome extends StatelessWidget {
  final Widget child;
  final DateTime? ramadanStartDate;

  const RamadanHome({
    super.key,
    required this.child,
    this.ramadanStartDate,
  });

  @override
  Widget build(BuildContext context) {
    final existingShell = child;
    if (existingShell is! SakeenahV4Shell) {
      return Semantics(
        container: true,
        label: 'الرئيسية الرمضانية',
        child: KeyedSubtree(
          key: const ValueKey<String>('ramadan-home'),
          child: existingShell,
        ),
      );
    }

    return Semantics(
      container: true,
      label: 'الرئيسية الرمضانية',
      child: KeyedSubtree(
        key: const ValueKey<String>('ramadan-home'),
        child: _RamadanNavigationShell(
          shell: existingShell,
          ramadanStartDate: ramadanStartDate ?? DateTime(2027, 2, 8),
        ),
      ),
    );
  }
}

class _RamadanNavigationShell extends StatefulWidget {
  final SakeenahV4Shell shell;
  final DateTime ramadanStartDate;

  const _RamadanNavigationShell({
    required this.shell,
    required this.ramadanStartDate,
  });

  @override
  State<_RamadanNavigationShell> createState() =>
      _RamadanNavigationShellState();
}

class _RamadanNavigationShellState extends State<_RamadanNavigationShell> {
  static const List<NavigationDestination> _destinations = [
    NavigationDestination(
      key: ValueKey<String>('ramadan-tab-today'),
      icon: Icon(Icons.wb_twilight_outlined),
      selectedIcon: Icon(Icons.wb_twilight_rounded),
      label: 'اليوم',
    ),
    NavigationDestination(
      key: ValueKey<String>('ramadan-tab-quran'),
      icon: Icon(Icons.menu_book_outlined),
      selectedIcon: Icon(Icons.menu_book_rounded),
      label: 'القرآن',
    ),
    NavigationDestination(
      key: ValueKey<String>('ramadan-tab-prayer'),
      icon: Icon(Icons.mosque_outlined),
      selectedIcon: Icon(Icons.mosque_rounded),
      label: 'الصلاة',
    ),
    NavigationDestination(
      key: ValueKey<String>('ramadan-tab-adhkar'),
      icon: Icon(Icons.spa_outlined),
      selectedIcon: Icon(Icons.spa_rounded),
      label: 'الأذكار',
    ),
    NavigationDestination(
      key: ValueKey<String>('ramadan-tab-me'),
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'أنا',
    ),
  ];

  final NowDayRepository _nowDayRepository = NowDayRepository();
  int _selectedIndex = 0;

  bool get _isArabic => widget.shell.locale.languageCode == 'ar';

  SakeenahV4Palette get _palette => SakeenahV4Palette.fromChrono(
        mode: widget.shell.themeMode,
        now: DateTime.now(),
      );

  List<Widget> _pages(SakeenahV4Palette palette) {
    final shell = widget.shell;
    return [
      RamadanTodayScreen(
        key: const ValueKey<String>('ramadan-today-screen'),
        ramadanStartDate: widget.ramadanStartDate,
        palette: palette,
        isArabic: _isArabic,
        loadPrayerSnapshot: _nowDayRepository.load,
        onOpenPrayer: () => _selectTab(2),
      ),
      SakeenahQuranReaderScreen(
        key: const ValueKey<String>('ramadan-quran-screen'),
        palette: palette,
        isArabic: _isArabic,
        materialStyle: shell.materialStyle,
      ),
      PrayerTimesScreen(
        key: const ValueKey<String>('ramadan-prayer-screen'),
        palette: palette,
        isArabic: _isArabic,
      ),
      SakeenahAdhkarScreen(
        key: const ValueKey<String>('ramadan-adhkar-screen'),
        palette: palette,
        isArabic: _isArabic,
      ),
      SakeenahAccountScreen(
        key: const ValueKey<String>('ramadan-account-screen'),
        locale: shell.locale,
        themeMode: shell.themeMode,
        materialStyle: shell.materialStyle,
        onMaterialStyleChanged: shell.onMaterialStyleChanged,
        onLocaleChanged: shell.onLocaleChanged,
        onThemeModeChanged: shell.onThemeModeChanged,
      ),
    ];
  }

  void _selectTab(int index) {
    if (index < 0 || index >= _destinations.length) return;
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (widget.shell.migrationPending ||
                widget.shell.migrationError != null)
              _RamadanMigrationNotice(
                palette: palette,
                isArabic: _isArabic,
                loading: widget.shell.migrationPending,
                onRetry: widget.shell.onRetryMigration,
              ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: _pages(palette),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        key: const ValueKey<String>('ramadan-bottom-navigation'),
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: palette.surfaceRaised,
        indicatorColor: palette.mineralSoft,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        destinations: _destinations,
      ),
    );
  }
}

class _RamadanMigrationNotice extends StatelessWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final bool loading;
  final VoidCallback? onRetry;

  const _RamadanMigrationNotice({
    required this.palette,
    required this.isArabic,
    required this.loading,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsetsDirectional.fromSTEB(14, 7, 14, 3),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        children: [
          Icon(
            loading ? Icons.backup_outlined : Icons.info_outline_rounded,
            color: palette.copper,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              loading
                  ? (isArabic
                      ? 'نحفظ بياناتك السابقة في الخلفية؛ يمكنك استخدام سكينة الآن.'
                      : 'Preserving your previous data in the background. You can use Sakeenah now.')
                  : (isArabic
                      ? 'تعذّر استيراد بعض البيانات؛ لم تُحذف بيانات المصدر.'
                      : 'Some data could not be imported; source data was not deleted.'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink),
            ),
          ),
          if (loading)
            SizedBox(
              width: 28,
              child: LinearProgressIndicator(
                minHeight: 2,
                color: palette.copper,
                backgroundColor: palette.line,
              ),
            )
          else
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(isArabic ? 'إعادة' : 'Retry'),
            ),
        ],
      ),
    );
  }
}
