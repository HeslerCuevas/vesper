/// Costume Contest design tokens (SRS §5.2) as opaque ARGB ints.
///
/// This is the single source of the palette values: the Flutter theme in
/// `app/lib/theme/` wraps them in `Color`s, and the contrast properties test these
/// exact numbers. Widgets never use raw hex values.
abstract final class VesperPalette {
  static const int canvas = 0xFF0A0B0E;
  static const int surface = 0xFF13151C;
  static const int elevated = 0xFF1B1E28;

  /// `rgba(255, 255, 255, 0.08)`.
  static const int hairline = 0x14FFFFFF;

  static const int parchment = 0xFFEDE9E0;
  static const int silverAsh = 0xFF9A98A6;
  static const int astralTeal = 0xFF2DD4BF;
  static const int candleAmber = 0xFFF59E0B;
  static const int cursedCrimson = 0xFFEF4444;

  /// Small crimson text on `elevated`, where [cursedCrimson] is only 4.42:1.
  static const int crimsonText = 0xFFF87171;

  /// Ectoplasmic mist tint painted behind the text of decayed cards.
  static const int mist = 0xFF8E9AB0;

  static const List<int> surfaces = [canvas, surface, elevated];
}

/// What a piece of text is, which decides how far it may fade with decay.
enum TextRole {
  /// Headlines and primary body copy (parchment).
  primary,

  /// Previews, metadata and captions (silver ash).
  secondary,

  /// Chips, deadlines, countdowns and links (teal, amber, crimson). Never fades.
  accent,
}

/// A text color the theme uses, its role, and the surfaces it may sit on.
typedef TextPairing = ({String name, int color, TextRole role, List<int> surfaces});

/// Every text/surface combination the theme is allowed to render. The contrast
/// property (PBT P2) checks each one at every decay level.
const List<TextPairing> textPairings = [
  (
    name: 'parchment',
    color: VesperPalette.parchment,
    role: TextRole.primary,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'silverAsh',
    color: VesperPalette.silverAsh,
    role: TextRole.secondary,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'astralTeal',
    color: VesperPalette.astralTeal,
    role: TextRole.accent,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'candleAmber',
    color: VesperPalette.candleAmber,
    role: TextRole.accent,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'cursedCrimson',
    color: VesperPalette.cursedCrimson,
    role: TextRole.accent,
    surfaces: [VesperPalette.canvas, VesperPalette.surface],
  ),
  (
    name: 'crimsonText',
    color: VesperPalette.crimsonText,
    role: TextRole.accent,
    surfaces: VesperPalette.surfaces,
  ),
];
