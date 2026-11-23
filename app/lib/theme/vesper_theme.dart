import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';
import 'vesper_metrics.dart';
import 'vesper_typography.dart';

/// The single dark "Victorian Séance Desk meets Linear" theme.
abstract final class VesperTheme {
  static ThemeData dark({required bool desktop}) {
    final type = VesperTypography.ramp(desktop: desktop);
    final scheme = const ColorScheme.dark().copyWith(
      surface: VesperColors.surface,
      onSurface: VesperColors.parchment,
      onSurfaceVariant: VesperColors.silverAsh,
      surfaceContainerLowest: VesperColors.canvas,
      surfaceContainer: VesperColors.surface,
      surfaceContainerHigh: VesperColors.elevated,
      surfaceContainerHighest: VesperColors.elevated,
      primary: VesperColors.candleAmber,
      onPrimary: VesperColors.canvas,
      secondary: VesperColors.astralTeal,
      onSecondary: VesperColors.canvas,
      error: VesperColors.cursedCrimson,
      onError: VesperColors.canvas,
      outline: VesperColors.hairline,
      outlineVariant: VesperColors.hairline,
    );
    final hairline = const BorderSide(color: VesperColors.hairline);
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
      side: hairline,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: VesperColors.canvas,
      canvasColor: VesperColors.canvas,
      fontFamily: VesperTypography.sans,
      textTheme: type.toTextTheme(),
      dividerTheme: const DividerThemeData(color: VesperColors.hairline, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: VesperColors.surface,
        elevation: 0,
        shape: cardShape,
        margin: EdgeInsets.zero,
      ),
      // Depth comes from blur, border and glow, never drop shadows.
      shadowColor: VesperColors.canvas.withValues(alpha: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: VesperColors.surface,
        indicatorColor: VesperColors.elevated,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(type.label),
        height: 64,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: VesperColors.canvas,
        indicatorColor: VesperColors.elevated,
        selectedLabelTextStyle: type.label,
        unselectedLabelTextStyle: type.label.copyWith(color: VesperColors.silverAsh),
        selectedIconTheme: const IconThemeData(color: VesperColors.candleAmber),
        unselectedIconTheme: const IconThemeData(color: VesperColors.silverAsh),
      ),
      iconTheme: const IconThemeData(color: VesperColors.silverAsh, size: 20),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusChip),
          border: Border.fromBorderSide(hairline),
        ),
        textStyle: type.label,
      ),
      focusColor: VesperColors.candleAmber.withValues(alpha: 0.16),
      hoverColor: VesperColors.elevated,
      splashFactory: InkSparkle.splashFactory,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VesperColors.surface,
        hintStyle: type.body.copyWith(color: VesperColors.silverAsh),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          borderSide: hairline,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          borderSide: hairline,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
          borderSide: const BorderSide(
            color: VesperColors.candleAmber,
            width: VesperMetrics.focusRingWidth,
          ),
        ),
      ),
      extensions: [VesperTokens.dark, type],
    );
  }
}
