import 'package:flutter/widgets.dart';

/// Small breathing room above the fixed bottom navigation bar on phone layouts.
/// The Scaffold's bottomNavigationBar owns the system gesture/navigation inset.
const double kSanctuaryDockExtraClearance = 16.0;

/// Returns bottom scroll padding for the active Sanctuary navigation layout.
///
/// On phones, the fixed Scaffold bottom bar already reserves its own safe area,
/// so scroll views need only a compact content tail. Wide layouts use a side
/// rail instead, so scroll views retain the system inset and a modest tail.
double sanctuaryDockBottomPadding(
  BuildContext context, {
  double extra = kSanctuaryDockExtraClearance,
}) {
  if (MediaQuery.sizeOf(context).width >= 680) {
    return MediaQuery.viewPaddingOf(context).bottom + 32.0;
  }
  return extra;
}

/// Builds consistent directional padding for top-level scrollable Sanctuary
/// Light screens while respecting RTL/LTR layouts and the fixed navigation.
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
