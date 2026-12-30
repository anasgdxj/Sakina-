import 'package:flutter/material.dart';

/// Visual variant for [SanctuaryStateCard].
enum SanctuaryStateKind {
  loading,
  error,
  empty,
}

/// Unified, calm status card aligned with the Sanctuary Light visual system.
///
/// Use this widget across screens to avoid silent failures or plain text
/// placeholders. It only depends on `package:flutter/material.dart`, so any
/// screen can adopt it by passing its palette colors directly (or omitting
/// them to fall back to the active [ThemeData]).
class SanctuaryStateCard extends StatelessWidget {
  final SanctuaryStateKind kind;
  final String title;
  final String? message;
  final String? diagnostic;
  final bool isArabic;
  final IconData? icon;
  final String? primaryActionLabel;
  final IconData? primaryActionIcon;
  final VoidCallback? onPrimaryAction;
  final String? secondaryActionLabel;
  final IconData? secondaryActionIcon;
  final VoidCallback? onSecondaryAction;
  final Color? surfaceColor;
  final Color? borderColor;
  final Color? inkColor;
  final Color? mutedInkColor;
  final Color? subtleInkColor;
  final Color? accentColor;
  final double borderRadius;

  const SanctuaryStateCard({
    super.key,
    required this.kind,
    required this.title,
    this.message,
    this.diagnostic,
    this.isArabic = true,
    this.icon,
    this.primaryActionLabel,
    this.primaryActionIcon,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryAction,
    this.surfaceColor,
    this.borderColor,
    this.inkColor,
    this.mutedInkColor,
    this.subtleInkColor,
    this.accentColor,
    this.borderRadius = 18.0,
  });

  /// Convenience factory for loading states.
  const SanctuaryStateCard.loading({
    super.key,
    required this.title,
    this.message,
    this.isArabic = true,
    this.icon = Icons.schedule_rounded,
    this.surfaceColor,
    this.borderColor,
    this.inkColor,
    this.mutedInkColor,
    this.subtleInkColor,
    this.accentColor,
    this.borderRadius = 18.0,
  })  : kind = SanctuaryStateKind.loading,
        diagnostic = null,
        primaryActionLabel = null,
        primaryActionIcon = null,
        onPrimaryAction = null,
        secondaryActionLabel = null,
        secondaryActionIcon = null,
        onSecondaryAction = null;

  /// Convenience factory for recoverable error states with retry support.
  const SanctuaryStateCard.error({
    super.key,
    required this.title,
    this.message,
    this.diagnostic,
    this.isArabic = true,
    this.icon = Icons.error_outline_rounded,
    this.primaryActionLabel,
    this.primaryActionIcon = Icons.refresh_rounded,
    this.onPrimaryAction,
    this.secondaryActionLabel,
    this.secondaryActionIcon,
    this.onSecondaryAction,
    this.surfaceColor,
    this.borderColor,
    this.inkColor,
    this.mutedInkColor,
    this.subtleInkColor,
    this.accentColor,
    this.borderRadius = 18.0,
  }) : kind = SanctuaryStateKind.error;

  /// Convenience factory for empty states.
  const SanctuaryStateCard.empty({
    super.key,
    required this.title,
    this.message,
    this.isArabic = true,
    this.icon = Icons.inbox_outlined,
    this.primaryActionLabel,
    this.primaryActionIcon,
    this.onPrimaryAction,
    this.surfaceColor,
    this.borderColor,
    this.inkColor,
    this.mutedInkColor,
    this.subtleInkColor,
    this.accentColor,
    this.borderRadius = 18.0,
  })  : kind = SanctuaryStateKind.empty,
        diagnostic = null,
        secondaryActionLabel = null,
        secondaryActionIcon = null,
        onSecondaryAction = null;

  IconData _defaultIcon() {
    switch (kind) {
      case SanctuaryStateKind.loading:
        return Icons.schedule_rounded;
      case SanctuaryStateKind.error:
        return Icons.error_outline_rounded;
      case SanctuaryStateKind.empty:
        return Icons.inbox_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final resolvedSurface = surfaceColor ?? scheme.surface;
    final resolvedBorder = borderColor ?? scheme.outlineVariant;
    final resolvedInk = inkColor ?? scheme.onSurface;
    final resolvedMuted = mutedInkColor ?? scheme.onSurfaceVariant;
    final resolvedSubtle =
        subtleInkColor ?? scheme.onSurfaceVariant.withValues(alpha: 0.78);
    final resolvedAccent = accentColor ?? scheme.primary;
    final isLoading = kind == SanctuaryStateKind.loading;
    final hasActions = !isLoading &&
        ((primaryActionLabel != null && onPrimaryAction != null) ||
            (secondaryActionLabel != null && onSecondaryAction != null));

    return Semantics(
      container: true,
      liveRegion: kind != SanctuaryStateKind.empty,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: resolvedSurface,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: resolvedBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(icon ?? _defaultIcon(), color: resolvedAccent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: resolvedInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                ),
                if (isLoading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: resolvedAccent,
                    ),
                  ),
              ],
            ),
            if (message != null && message!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: TextStyle(
                  color: resolvedMuted,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
            ],
            if (!isLoading &&
                diagnostic != null &&
                diagnostic!.trim().isNotEmpty) ...[
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(borderRadius),
                clipBehavior: Clip.antiAlias,
                child: Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 6),
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    title: Text(
                      isArabic ? 'التفاصيل التقنية (للدعم)' : 'Technical details (for support)',
                      style: TextStyle(color: resolvedSubtle, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    iconColor: resolvedSubtle,
                    collapsedIconColor: resolvedSubtle,
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        diagnostic!,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(color: resolvedSubtle, fontSize: 10.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (hasActions) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (primaryActionLabel != null && onPrimaryAction != null)
                    FilledButton.icon(
                      onPressed: onPrimaryAction,
                      icon: Icon(
                        primaryActionIcon ?? Icons.refresh_rounded,
                        size: 17,
                      ),
                      label: Text(primaryActionLabel!),
                    ),
                  if (secondaryActionLabel != null && onSecondaryAction != null)
                    OutlinedButton.icon(
                      onPressed: onSecondaryAction,
                      icon: Icon(
                        secondaryActionIcon ?? Icons.tune_rounded,
                        size: 17,
                      ),
                      label: Text(secondaryActionLabel!),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
