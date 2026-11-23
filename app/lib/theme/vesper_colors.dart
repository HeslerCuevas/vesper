import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

/// The midnight archival desk palette as Flutter colors.
///
/// Values come from `VesperPalette` in vesper_core, the single source the contrast
/// properties test. This folder is the only app code allowed to create colors;
/// widgets use [VesperTokens] from the theme. There is exactly one accent hue.
abstract final class VesperColors {
  static const canvas = Color(VesperPalette.canvas);
  static const surface = Color(VesperPalette.surface);
  static const elevated = Color(VesperPalette.elevated);
  static const hairline = Color(VesperPalette.hairline);
  static const textPrimary = Color(VesperPalette.textPrimary);
  static const textStrong = Color(VesperPalette.textStrong);
  static const textSecondary = Color(VesperPalette.textSecondary);
  static const accent = Color(VesperPalette.accent);
  static const accentText = Color(VesperPalette.accentText);
  static const onAccent = Color(VesperPalette.onAccent);
  static const mist = Color(VesperPalette.mist);
}

/// Semantic color roles, read with `VesperTokens.of(context)`.
@immutable
class VesperTokens extends ThemeExtension<VesperTokens> {
  const VesperTokens({
    required this.canvas,
    required this.surface,
    required this.elevated,
    required this.hairline,
    required this.textPrimary,
    required this.textStrong,
    required this.textSecondary,
    required this.accent,
    required this.accentText,
    required this.onAccent,
    required this.mist,
  });

  static const dark = VesperTokens(
    canvas: VesperColors.canvas,
    surface: VesperColors.surface,
    elevated: VesperColors.elevated,
    hairline: VesperColors.hairline,
    textPrimary: VesperColors.textPrimary,
    textStrong: VesperColors.textStrong,
    textSecondary: VesperColors.textSecondary,
    accent: VesperColors.accent,
    accentText: VesperColors.accentText,
    onAccent: VesperColors.onAccent,
    mist: VesperColors.mist,
  );

  /// App background.
  final Color canvas;

  /// Cards and panels. Decayed cards only ever render here.
  final Color surface;

  /// Hover, popovers, the selected sidebar item. Lifting a card here restores full
  /// prominence.
  final Color elevated;

  /// Borders and inputs. Cards never use colored outlines.
  final Color hairline;

  /// Titles and primary copy (warm alabaster).
  final Color textPrimary;

  /// Body copy in cards and the detail drawer.
  final Color textStrong;

  /// Excerpts, timestamps, captions (muted stone).
  final Color textSecondary;

  /// The one accent (wax-seal terracotta): active nav indicator, Capture fill, tab
  /// underline, focus ring, switches, brand mark. Fills, icons and rules only.
  final Color accent;

  /// Terracotta for small text (>= 4.5:1 on every surface).
  final Color accentText;

  /// Label color on an [accent] fill (dark: light labels fail AA on terracotta).
  final Color onAccent;

  /// Warm stone tint of mist and waveform bars.
  final Color mist;

  static VesperTokens of(BuildContext context) =>
      Theme.of(context).extension<VesperTokens>() ?? dark;

  @override
  VesperTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? elevated,
    Color? hairline,
    Color? textPrimary,
    Color? textStrong,
    Color? textSecondary,
    Color? accent,
    Color? accentText,
    Color? onAccent,
    Color? mist,
  }) => VesperTokens(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    elevated: elevated ?? this.elevated,
    hairline: hairline ?? this.hairline,
    textPrimary: textPrimary ?? this.textPrimary,
    textStrong: textStrong ?? this.textStrong,
    textSecondary: textSecondary ?? this.textSecondary,
    accent: accent ?? this.accent,
    accentText: accentText ?? this.accentText,
    onAccent: onAccent ?? this.onAccent,
    mist: mist ?? this.mist,
  );

  @override
  VesperTokens lerp(covariant VesperTokens? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return VesperTokens(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      elevated: l(elevated, other.elevated),
      hairline: l(hairline, other.hairline),
      textPrimary: l(textPrimary, other.textPrimary),
      textStrong: l(textStrong, other.textStrong),
      textSecondary: l(textSecondary, other.textSecondary),
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      onAccent: l(onAccent, other.onAccent),
      mist: l(mist, other.mist),
    );
  }
}
