import 'package:material_ui/material_ui.dart';

/// Spacing, shape, layout and motion tokens (design-system.md).
abstract final class VesperMetrics {
  // 4 pt spacing grid.
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;

  // Cards: 20 dp padding and a 16 dp gap on mobile; 24 dp and 20 dp on desktop.
  static const double cardPaddingCompact = 20;
  static const double cardPaddingWide = 24;
  static const double cardGapCompact = 16;
  static const double cardGapWide = 20;

  // Radii: cards are rounded-xl.
  static const double radiusCard = 12;
  static const double radiusControl = 8;

  // Controls.
  static const double iconButton = 32;
  // Search and text fields are 48 dp tall, the same as the smallest touch target (spec 06, 4.2).
  static const double searchHeight = 48;
  static const double inputHeight = 48;
  static const double brandMark = 28;
  static const double navIndicatorWidth = 2;
  static const double tabUnderline = 2;

  /// Minimum touch target on mobile (hit area, may exceed the 32 dp visual size).
  static const double minTouchTarget = 48;

  // Desktop panes.
  static const double sidebarWidth = 232;

  /// The inspection pane: 420 dp from 1024 dp, 480 dp from 1440 dp.
  static const double drawerWidthExpanded = 420;
  static const double drawerWidthLarge = 480;
  static const double drawerPadding = 28;
  static const double contentMaxWidth = 760;

  /// Card blur for the smoked-glass surface (bottom navigation).
  static const double surfaceBlurSigma = 12;

  /// Hairline border width.
  static const double hairlineWidth = 1;

  /// Visible focus ring (terracotta, 2 dp).
  static const double focusRingWidth = 2;

  // Icons: 1.5 px stroke Lucide, 16 and 20 dp.
  static const double iconSmall = 16;
  static const double iconMedium = 20;

  // Motion.
  static const Duration micro = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration ashDissolve = Duration(milliseconds: 1200);
  static const Duration reducedFade = Duration(milliseconds: 200);
  static const Duration emberCalmPeriod = Duration(seconds: 6);
  static const Duration emberUrgentPeriod = Duration(milliseconds: 2400);

  static const Curve microCurve = Curves.easeOutCubic;
  static const Curve standardCurve = Curves.easeInOutCubicEmphasized;

  /// Lantern: a faint warm light under the pointer, radius and peak opacity.
  static const double lanternRadius = 160;
  static const double lanternOpacity = 0.06;

  /// Hover lift on desktop cards: the surface moves one step toward `elevated`.
  static const double cardHoverElevationAlpha = 1;
}
