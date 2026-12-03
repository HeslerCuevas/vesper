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
  static const accentFill = Color(VesperPalette.accentFill);
  static const onAccentFill = Color(VesperPalette.onAccentFill);
  static const mist = Color(VesperPalette.mist);
  static const ash = Color(VesperPalette.ash);

  /// Warm parchment for section headings in a memory (`#EDE6DC`, 14.6:1 on surface).
  static const parchment = Color(0xFFEDE6DC);

  /// The arcs and rings the Astral Sea draws around the memory or person you pick: warm
  /// terracotta (`#C85A3B`) for threads, and amber (`#E2A857`) for the memories they reach and the
  /// people tied to them. Used on the map only, and only while something is picked.
  static const connection = Color(0xFFC85A3B);
  static const connectionGlow = Color(0xFFE2A857);

  /// The warm terracotta (`#C85A3B`) and antique amber (`#E2A857`) of the small motion accents:
  /// the tick of a finished task, its glow, the ring around the microphone.
  static const motionTerracotta = connection;
  static const motionAmber = connectionGlow;

  /// The hairline at [strength] of its normal alpha (1 = unchanged). Misted cards fade
  /// their border with this; it is still the hairline, never a second color.
  static Color hairlineAt(double strength) =>
      hairline.withValues(alpha: hairline.a * strength.clamp(0.0, 1.0));

  /// Dimmer behind modal surfaces such as the Summon palette (black at 60%).
  static const scrim = Color(0x99000000);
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
    required this.accentFill,
    required this.onAccentFill,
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
    accentFill: VesperColors.accentFill,
    onAccentFill: VesperColors.onAccentFill,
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

  /// The one accent hue (wax-seal terracotta): indicators, underline, focus ring,
  /// switches and the brand mark. Icons and rules only; buttons use [accentFill].
  final Color accent;

  /// Terracotta for small text (>= 4.5:1 on every surface).
  final Color accentText;

  /// Fill of the primary Capture button: the accent slightly deeper so a white
  /// label passes AA.
  final Color accentFill;

  /// White label and icon on an [accentFill] (5.05:1).
  final Color onAccentFill;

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
    Color? accentFill,
    Color? onAccentFill,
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
    accentFill: accentFill ?? this.accentFill,
    onAccentFill: onAccentFill ?? this.onAccentFill,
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
      accentFill: l(accentFill, other.accentFill),
      onAccentFill: l(onAccentFill, other.onAccentFill),
      mist: l(mist, other.mist),
    );
  }
}
