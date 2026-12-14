import 'package:flutter/material.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';

typedef OrbitalDestination = ({
  IconData icon,
  IconData selectedIcon,
  String label,
});

/// شريط التنقل العائم المداري (Floating Orbital Dock)
/// يدمج الكبسولة المدارية العائمة من "المرصد الفلكي" مع نقطة المؤشر العقيقية السويسرية.
class FloatingOrbitalDock extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final int selectedIndex;
  final List<OrbitalDestination> destinations;
  final ValueChanged<int> onSelect;
  final Widget? miniPlayer;

  const FloatingOrbitalDock({
    super.key,
    required this.palette,
    required this.selectedIndex,
    required this.destinations,
    required this.onSelect,
    this.miniPlayer,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (miniPlayer != null) ...[
              miniPlayer!,
              const SizedBox(height: 8),
            ],
            Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: palette.dockBackground,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: palette.hairline, width: 0.9),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: palette.isDark ? 0.40 : 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(destinations.length, (i) {
                  final dest = destinations[i];
                  final selected = i == selectedIndex;
                  return Expanded(
                    child: InkWell(
                      onTap: () => onSelect(i),
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: selected ? palette.celestialSoft : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              selected ? dest.selectedIcon : dest.icon,
                              size: 20,
                              color: selected ? palette.ink : palette.inkMuted,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: palette.carmine,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    dest.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: selected ? palette.ink : palette.inkMuted,
                                      fontSize: 10.5,
                                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط التنقل الجانبي للأجهزة اللوحية والطيّ
class SanctuaryNavigationRail extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final int selectedIndex;
  final List<OrbitalDestination> destinations;
  final ValueChanged<int> onSelect;

  const SanctuaryNavigationRail({
    super.key,
    required this.palette,
    required this.selectedIndex,
    required this.destinations,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: BorderDirectional(
          end: BorderSide(color: palette.hairline, width: 0.8),
        ),
      ),
      child: NavigationRail(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelect,
        backgroundColor: Colors.transparent,
        indicatorColor: palette.celestialSoft,
        selectedIconTheme: IconThemeData(color: palette.carmine),
        unselectedIconTheme: IconThemeData(color: palette.inkMuted),
        selectedLabelTextStyle: TextStyle(
          color: palette.ink,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: palette.inkMuted,
          fontSize: 11.5,
        ),
        labelType: NavigationRailLabelType.all,
        leading: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 18),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.terracottaSoft,
              shape: BoxShape.circle,
              border: Border.all(color: palette.terracotta.withValues(alpha: 0.4)),
            ),
            child: Icon(Icons.wb_twilight_rounded, color: palette.terracotta, size: 20),
          ),
        ),
        destinations: destinations
            .map(
              (d) => NavigationRailDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: Text(d.label),
              ),
            )
            .toList(),
      ),
    );
  }
}
