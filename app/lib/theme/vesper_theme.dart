import 'package:material_ui/material_ui.dart';

import 'vesper_colors.dart';
import 'vesper_metrics.dart';
import 'vesper_typography.dart';

/// The single dark "midnight archival desk" theme: warm obsidian and stone, hairline
/// borders, one terracotta accent. No shadows, gradients or glows in stock widgets.
abstract final class VesperTheme {
  static ThemeData dark() {
    final type = VesperTypography.ramp();
    final scheme = const ColorScheme.dark().copyWith(
      surface: VesperColors.surface,
      onSurface: VesperColors.textPrimary,
      onSurfaceVariant: VesperColors.textSecondary,
      surfaceContainerLowest: VesperColors.canvas,
      surfaceContainerLow: VesperColors.canvas,
      surfaceContainer: VesperColors.surface,
      surfaceContainerHigh: VesperColors.elevated,
      surfaceContainerHighest: VesperColors.elevated,
      primary: VesperColors.accent,
      onPrimary: VesperColors.onAccentFill,
      secondary: VesperColors.accent,
      onSecondary: VesperColors.onAccentFill,
      error: VesperColors.accentText,
      onError: VesperColors.onAccentFill,
      outline: VesperColors.hairline,
      outlineVariant: VesperColors.hairline,
    );
    const hairline = BorderSide(color: VesperColors.hairline);
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(VesperMetrics.radiusCard),
      side: hairline,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
      borderSide: hairline,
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
      // Depth comes from the hairline and the surface step, never from drop shadows.
      shadowColor: const Color(0x00000000),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: VesperColors.canvas.withValues(alpha: 0.88),
        indicatorColor: const Color(0x00000000),
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => type.caption.copyWith(
            color: states.contains(WidgetState.selected)
                ? VesperColors.accentText
                : VesperColors.textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: VesperMetrics.iconMedium,
            color: states.contains(WidgetState.selected)
                ? VesperColors.accentText
                : VesperColors.textSecondary,
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: VesperColors.textSecondary, size: 18),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: VesperColors.elevated,
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          border: Border.fromBorderSide(hairline),
        ),
        textStyle: type.caption.copyWith(color: VesperColors.textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: VesperColors.elevated,
        contentTextStyle: type.label.copyWith(fontWeight: FontWeight.w400),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          side: hairline,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: VesperColors.elevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          side: hairline,
        ),
        textStyle: type.label,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: VesperColors.surface,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: cardShape,
      ),
      focusColor: VesperColors.accent.withValues(alpha: 0.2),
      hoverColor: VesperColors.elevated,
      splashFactory: NoSplash.splashFactory,
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(VesperColors.textPrimary),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? VesperColors.accent : VesperColors.elevated,
        ),
        // Off-state outline at about 3.6:1 on the drawer, so the control is visible.
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0x00000000)
              : VesperColors.textSecondary.withValues(alpha: 0.7),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VesperColors.canvas,
        hintStyle: type.body.copyWith(color: VesperColors.textSecondary),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(
            color: VesperColors.accent,
            width: VesperMetrics.focusRingWidth,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: VesperColors.accentFill,
          foregroundColor: VesperColors.onAccentFill,
          textStyle: type.label.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
          ),
          elevation: 0,
        ),
      ),
      extensions: [VesperTokens.dark, type],
    );
  }
}
