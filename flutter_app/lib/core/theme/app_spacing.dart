import 'package:flutter/widgets.dart';

abstract final class AppSpacing {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;

  static const EdgeInsetsGeometry page = EdgeInsetsDirectional.fromSTEB(
    lg,
    lg,
    lg,
    lg,
  );
}
