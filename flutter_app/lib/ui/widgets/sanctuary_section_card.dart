import 'package:flutter/material.dart';

/// Collapsible settings group designed to keep complex screens calm and
/// uncluttered without changing existing preferences or defaults.
class SanctuaryCollapsibleSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;
  final Color? inkColor;
  final Color? mutedInkColor;
  final Color? accentColor;
  final EdgeInsetsGeometry childrenPadding;

  const SanctuaryCollapsibleSection({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.children,
    this.initiallyExpanded = false,
    this.inkColor,
    this.mutedInkColor,
    this.accentColor,
    this.childrenPadding = const EdgeInsets.only(top: 8),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final resolvedInk = inkColor ?? scheme.onSurface;
    final resolvedMuted = mutedInkColor ?? scheme.onSurfaceVariant;
    final resolvedAccent = accentColor ?? scheme.primary;

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: EdgeInsets.zero,
        childrenPadding: childrenPadding,
        leading: Icon(icon, color: resolvedAccent),
        title: Text(
          title,
          style: TextStyle(
            color: resolvedInk,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: TextStyle(
                  color: resolvedMuted,
                  fontSize: 10.5,
                  height: 1.4,
                ),
              ),
        children: children,
      ),
    );
  }
}

/// Outlined trigger button used to open full searchable bottom-sheet pickers
/// instead of narrow truncated dropdown menus.
class SanctuaryPickerTrigger extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onPressed;
  final Color? inkColor;
  final Color? mutedInkColor;
  final Color? borderColor;
  final Color? accentColor;
  final double borderRadius;

  const SanctuaryPickerTrigger({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onPressed,
    this.inkColor,
    this.mutedInkColor,
    this.borderColor,
    this.accentColor,
    this.borderRadius = 14.0,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedInk = inkColor ?? scheme.onSurface;
    final resolvedMuted = mutedInkColor ?? scheme.onSurfaceVariant;
    final resolvedBorder = borderColor ?? scheme.outlineVariant;
    final resolvedAccent = accentColor ?? scheme.primary;

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 10),
        side: BorderSide(color: resolvedBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: resolvedAccent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(color: resolvedMuted, fontSize: 10.5),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: resolvedInk,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.expand_more_rounded, color: resolvedMuted),
        ],
      ),
    );
  }
}
