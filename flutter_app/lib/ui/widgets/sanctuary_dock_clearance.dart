import 'package:flutter/widgets.dart';

/// Default clearance added above the system navigation inset so scrollable
/// screens never collide with the floating orbital dock.
const double kSanctuaryDockExtraClearance = 144.0;

/// Returns the dynamic bottom padding required to keep the last scrollable
/// item fully visible above the floating navigation dock and gesture bar.
double sanctuaryDockBottomPadding(
  BuildContext context, {
  double extra = kSanctuaryDockExtraClearance,
}) {
  final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
  // The floating bottom dock is replaced by a side navigation rail on wide layouts.
  // Keep a small comfortable scroll tail without reserving the hidden dock's full height.
  final effectiveExtra = MediaQuery.sizeOf(context).width >= 680
      ? 32.0
      : extra;
  return bottomInset + effectiveExtra;
}

/// Builds consistent directional padding for top-level scrollable Sanctuary
/// Light screens while respecting RTL/LTR layouts and the floating dock.
EdgeInsetsDirectional sanctuaryScreenListPadding(
  BuildContext context, {
  double horizontal = 20.0,
  double top = 14.0,
  double extraBottom = kSanctuaryDockExtraClearance,
}) {
  return EdgeInsetsDirectional.fromSTEB(
    horizontal,
    top,
    horizontal,
    sanctuaryDockBottomPadding(context, extra: extraBottom),
  );
}

/// Convenience spacer placed at the bottom of a Column or Sliver list when
/// scroll view padding cannot be applied directly.
class SanctuaryDockBottomSpacer extends StatelessWidget {
  final double extra;

  const SanctuaryDockBottomSpacer({
    super.key,
    this.extra = kSanctuaryDockExtraClearance,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: sanctuaryDockBottomPadding(context, extra: extra));
  }
}
