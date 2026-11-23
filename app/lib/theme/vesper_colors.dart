import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

/// The Costume Contest palette as Flutter colors (SRS §5.2).
///
/// Values come from `VesperPalette` in vesper_core, the single source the
/// contrast properties test. This folder is the only app code allowed to create
/// colors; widgets use [VesperTokens] from the theme.
abstract final class VesperColors {
  static const canvas = Color(VesperPalette.canvas);
  static const surface = Color(VesperPalette.surface);
  static const elevated = Color(VesperPalette.elevated);
  static const hairline = Color(VesperPalette.hairline);
  static const parchment = Color(VesperPalette.parchment);
  static const silverAsh = Color(VesperPalette.silverAsh);
  static const astralTeal = Color(VesperPalette.astralTeal);
  static const candleAmber = Color(VesperPalette.candleAmber);
  static const cursedCrimson = Color(VesperPalette.cursedCrimson);
  static const crimsonText = Color(VesperPalette.crimsonText);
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
    required this.textSecondary,
    required this.connection,
    required this.lantern,
    required this.urgent,
    required this.urgentText,
    required this.mist,
  });

  static const dark = VesperTokens(
    canvas: VesperColors.canvas,
    surface: VesperColors.surface,
    elevated: VesperColors.elevated,
    hairline: VesperColors.hairline,
    textPrimary: VesperColors.parchment,
    textSecondary: VesperColors.silverAsh,
    connection: VesperColors.astralTeal,
    lantern: VesperColors.candleAmber,
    urgent: VesperColors.cursedCrimson,
    urgentText: VesperColors.crimsonText,
    mist: VesperColors.mist,
  );

  /// App background (plus procedural noise).
  final Color canvas;

  /// Index cards, panels, drawers (smoked glass). Decayed cards only render here.
  final Color surface;

  /// Hover, command palette, popovers. Lifting a card here restores full prominence.
  final Color elevated;
  final Color hairline;

  /// Headlines and primary copy (aged parchment).
  final Color textPrimary;

  /// Previews, metadata, captions (silver ash).
  final Color textSecondary;

  /// AI connections, astral threads, EVP waveforms, planchette lock (astral teal).
  final Color connection;

  /// Lantern light, focus ring, upcoming deadlines, pinned marks (candlelit amber).
  final Color lantern;

  /// Imminent expiry, overdue, contradiction glitches: borders, icons, large text.
  final Color urgent;

  /// Small crimson text on `elevated`, where [urgent] is below 4.5:1.
  final Color urgentText;

  /// Ectoplasmic mist tint (behind text at most 4% opacity).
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
    Color? textSecondary,
    Color? connection,
    Color? lantern,
    Color? urgent,
    Color? urgentText,
    Color? mist,
  }) => VesperTokens(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    elevated: elevated ?? this.elevated,
    hairline: hairline ?? this.hairline,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    connection: connection ?? this.connection,
    lantern: lantern ?? this.lantern,
    urgent: urgent ?? this.urgent,
    urgentText: urgentText ?? this.urgentText,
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
      textSecondary: l(textSecondary, other.textSecondary),
      connection: l(connection, other.connection),
      lantern: l(lantern, other.lantern),
      urgent: l(urgent, other.urgent),
      urgentText: l(urgentText, other.urgentText),
      mist: l(mist, other.mist),
    );
  }
}
