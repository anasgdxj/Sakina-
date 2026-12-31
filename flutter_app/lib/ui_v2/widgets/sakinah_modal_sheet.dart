import 'package:flutter/material.dart';

/// Consistent modal-sheet contract for Sakinah.
///
/// Sheets are pushed on the root navigator, have an opaque surface, and use
/// a high-contrast barrier so background pages cannot visually bleed through
/// or receive scroll/tap gestures while a modal is open.
abstract final class SakinahModalSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isScrollControlled = true,
    bool useSafeArea = true,
    bool isDismissible = true,
    bool enableDrag = true,
    Color? barrierColor,
  }) {
    final surface = Theme.of(context).colorScheme.surface;

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.78),
      backgroundColor: surface,
      elevation: 24,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => ColoredBox(
        color: surface,
        child: builder(sheetContext),
      ),
    );
  }
}
