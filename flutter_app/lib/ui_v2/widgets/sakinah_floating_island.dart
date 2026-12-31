import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/sakinah_v2_controller.dart';

/// Free, in-app Dynamic-Island-inspired dhikr control.
/// It intentionally does not request SYSTEM_ALERT_WINDOW or draw over other apps.
class SakinahFloatingIsland extends StatefulWidget {
  final SakinahV2Controller controller;

  const SakinahFloatingIsland({
    super.key,
    required this.controller,
  });

  @override
  State<SakinahFloatingIsland> createState() => _SakinahFloatingIslandState();
}

class _SakinahFloatingIslandState extends State<SakinahFloatingIsland> {
  static const List<String> _adhkar = [
    'سبحان الله وبحمده',
    'أستغفر الله العظيم',
    'لا إله إلا الله',
    'اللهم صل وسلم على نبينا محمد',
    'الحمد لله رب العالمين',
  ];

  int _index = 0;
  bool _expanded = false;

  void _nextDhikr() {
    setState(() => _index = (_index + 1) % _adhkar.length);
  }

  void _previousDhikr() {
    setState(() => _index = (_index - 1 + _adhkar.length) % _adhkar.length);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final islandWidth = (width - 32).clamp(0.0, 360.0).toDouble();

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return Material(
          color: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            width: _expanded ? islandWidth : 164,
            padding: EdgeInsets.symmetric(
              horizontal: _expanded ? 16 : 13,
              vertical: _expanded ? 14 : 8,
            ),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(_expanded ? 27 : 999),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.28),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: _expanded ? 28 : 18,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.09),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_expanded ? 22 : 999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _expanded
                      ? _buildExpanded(colors)
                      : _buildCollapsed(colors),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCollapsed(ColorScheme colors) {
    return Semantics(
      container: true,
      button: true,
      label: 'فتح جزيرة الأذكار',
      child: InkWell(
        key: const ValueKey('sakinah-island-collapsed'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _expanded = true),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, size: 15, color: colors.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'ذِكر • ${_adhkar[_index]}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpanded(ColorScheme colors) {
    return Column(
      key: const ValueKey('sakinah-island-expanded'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: colors.primary, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'جزيرة سكينة',
                style: TextStyle(
                  color: colors.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'تصغير الجزيرة',
              onPressed: () => setState(() => _expanded = false),
              icon: Icon(Icons.keyboard_arrow_up_rounded, color: colors.onSurface),
            ),
          ],
        ),
        const SizedBox(height: 3),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Text(
            _adhkar[_index],
            key: ValueKey(_index),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              height: 1.65,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            IconButton(
              tooltip: 'الذكر السابق',
              onPressed: _previousDhikr,
              icon: Icon(Icons.chevron_right_rounded, color: colors.onSurface),
            ),
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.controller.incrementTasbih,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.touch_app_rounded, size: 17),
                label: Text(
                  'سبّحت  ${widget.controller.tasbihCount}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            IconButton(
              tooltip: 'الذكر التالي',
              onPressed: _nextDhikr,
              icon: Icon(Icons.chevron_left_rounded, color: colors.onSurface),
            ),
          ],
        ),
      ],
    );
  }
}
