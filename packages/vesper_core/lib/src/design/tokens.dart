/// Midnight archival desk palette as opaque ARGB ints.
///
/// Warm obsidian and stone with a single wax-seal terracotta accent. There is no
/// teal, amber, crimson or any second accent: urgency and connection are shown
/// with weight, position and motion, never with another hue.
///
/// This is the single source of the palette values: the Flutter theme in
/// `app/lib/theme/` wraps them in `Color`s, and the contrast properties test these
/// exact numbers. Widgets never use raw hex values.
abstract final class VesperPalette {
  /// App background. `oklch(0.11 0.012 55)`.
  static const int canvas = 0xFF0B0A09;

  /// Cards and panels. `oklch(0.15 0.014 55)`.
  static const int surface = 0xFF141210;

  /// Popovers, hover, the selected sidebar item. Warm, one step above surface.
  static const int elevated = 0xFF1C1917;

  /// `rgba(244, 238, 228, 0.07)`: hairline borders and inputs. Cards never use
  /// colored outlines.
  static const int hairline = 0x12F4EEE4;

  /// Primary text, warm alabaster. `oklch(0.93 0.018 80)`.
  static const int textPrimary = 0xFFEFEAE2;

  /// Strong body text on cards and the detail drawer. `oklch(0.87 0.018 78)`.
  static const int textStrong = 0xFFDFD8CE;

  /// Secondary text, muted stone. `oklch(0.68 0.022 72)`.
  static const int textSecondary = 0xFF9C948A;

  /// Wax-seal terracotta, the one accent hue: active nav indicator, tab underline,
  /// focus ring, switches and the brand mark. Too dim for small text on surface
  /// (4.47:1), so text uses [accentText]. A filled control uses [accentFill].
  static const int accent = 0xFFC45D4D;

  /// Terracotta for small text on canvas, surface and elevated (>= 4.5:1).
  static const int accentText = 0xFFD46A5A;

  /// Fill of the primary Capture button: the accent shifted slightly deeper so a
  /// crisp light label passes AA. [onAccentFill] on it is 5.05:1.
  static const int accentFill = 0xFFB4503F;

  /// Label and icon on an [accentFill] (white).
  static const int onAccentFill = 0xFFFFFFFF;

  /// Warm stone tint of the Mists of Forgetfulness and the quiet waveform bars.
  static const int mist = 0xFF8F877B;

  /// Charred warm stone: what a card is as it turns to ash, and the slivers that rise from
  /// the receding edge. A decorative fill only, never behind or in front of text.
  static const int ash = 0xFF6E6862;

  static const List<int> surfaces = [canvas, surface, elevated];
}

/// What a piece of text is, which decides how far it may fade with decay.
enum TextRole {
  /// Titles and body copy (alabaster and strong stone).
  primary,

  /// Excerpts, timestamps and captions (muted stone).
  secondary,

  /// Terracotta text: countdowns, active labels, links. Never fades.
  accent,
}

/// A text color the theme uses, its role, and the surfaces it may sit on.
typedef TextPairing = ({String name, int color, TextRole role, List<int> surfaces});

/// Every text/surface combination the theme is allowed to render. The contrast
/// property (PBT P2) checks each one at every decay level.
const List<TextPairing> textPairings = [
  (
    name: 'textPrimary',
    color: VesperPalette.textPrimary,
    role: TextRole.primary,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'textStrong',
    color: VesperPalette.textStrong,
    role: TextRole.primary,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'textSecondary',
    color: VesperPalette.textSecondary,
    role: TextRole.secondary,
    surfaces: VesperPalette.surfaces,
  ),
  (
    name: 'accentText',
    color: VesperPalette.accentText,
    role: TextRole.accent,
    surfaces: VesperPalette.surfaces,
  ),
];

/// A filled control's label color and the fill it sits on.
typedef FilledPairing = ({String name, int label, int fill});

/// Label-on-fill combinations (never decayed: controls are always at full strength).
const List<FilledPairing> filledPairings = [
  (
    name: 'onAccentFill on accentFill',
    label: VesperPalette.onAccentFill,
    fill: VesperPalette.accentFill,
  ),
];
