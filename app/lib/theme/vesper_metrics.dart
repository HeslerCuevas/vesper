import 'package:material_ui/material_ui.dart';

/// Spacing, shape and motion tokens (design-system.md).
abstract final class VesperMetrics {
  // 4 pt spacing grid.
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s12 = 48;

  static const double cardPaddingCompact = 16;
  static const double cardPaddingWide = 20;

  static const double radiusCard = 10;
  static const double radiusChip = 6;
  static const double radiusSheet = 16;

  /// Minimum touch target on mobile.
  static const double minTouchTarget = 48;

  /// Hairline border width.
  static const double hairlineWidth = 1;

  /// Visible focus ring (candleAmber, 2 dp).
  static const double focusRingWidth = 2;

  /// Card blur for the smoked-glass surface.
  static const double surfaceBlurSigma = 12;

  // Motion.
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration planchetteHop = Duration(milliseconds: 420);
  static const Duration ashDissolve = Duration(milliseconds: 1200);
  static const Duration reducedFade = Duration(milliseconds: 200);
  static const Duration emberCalmPeriod = Duration(seconds: 4);
  static const Duration emberUrgentPeriod = Duration(milliseconds: 1200);

  static const Curve microCurve = Curves.easeOutCubic;
  static const Curve standardCurve = Curves.easeInOutCubicEmphasized;

  /// Lantern glow: radius and opacity of the warm radial light.
  static const double lanternRadius = 160;
  static const double lanternOpacity = 0.12;
}
