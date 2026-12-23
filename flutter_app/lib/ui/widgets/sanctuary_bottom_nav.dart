import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/sanctuary_v3_tokens.dart';

/// Describes a single destination inside [SanctuaryBottomNavBar].
@immutable
class SanctuaryNavDestination {
  const SanctuaryNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// Fixed classic bottom navigation bar for Sakeenah (Sanctuary Light v3).
///
/// Replaces the floating orbital dock with a stable, full-width bottom bar
/// docked inside `Scaffold.bottomNavigationBar`. Because it participates in
/// normal layout flow, list content and snackbars never get obscured behind it.
class SanctuaryBottomNavBar extends StatelessWidget {
  const SanctuaryBottomNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    this.palette,
  });

  final List<SanctuaryNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final SanctuaryV3Palette? palette;

  @override
  Widget build(BuildContext context) {
    final resolvedPalette =
        palette ?? SanctuaryV3Palette.ofBrightness(Theme.of(context).brightness);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: resolvedPalette.navBackground,
        border: Border(
          top: BorderSide(color: resolvedPalette.navBorder, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SanctuaryV3Space.sm,
            vertical: SanctuaryV3Space.xs,
          ),
          child: SizedBox(
            height: 64,
            child: Row(
              children: <Widget>[
                for (var index = 0; index < destinations.length; index++)
                  Expanded(
                    child: _NavBarItem(
                      destination: destinations[index],
                      selected: index == selectedIndex,
                      palette: resolvedPalette,
                      onTap: () {
                        if (index != selectedIndex) {
                          HapticFeedback.selectionClick();
                        }
                        onSelect(index);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.destination,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final SanctuaryNavDestination destination;
  final bool selected;
  final SanctuaryV3Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeIconColor = palette.onEmerald;
    final inactiveColor = palette.mutedInk;

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: SanctuaryV3Radii.controlBorder,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              AnimatedContainer(
                duration: SanctuaryV3Motion.fast,
                curve: SanctuaryV3Motion.ease,
                width: selected ? 52 : 36,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? palette.emerald : Colors.transparent,
                  borderRadius: SanctuaryV3Radii.pillBorder,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      size: 21,
                      color: selected ? activeIconColor : inactiveColor,
                    ),
                    if (destination.badgeCount > 0)
                      Positioned(
                        top: 2,
                        right: 6,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: palette.clay,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? palette.emerald
                                  : palette.navBackground,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? palette.ink : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
