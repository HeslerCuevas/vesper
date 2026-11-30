import 'package:material_ui/material_ui.dart';

/// A color named by a digested `#RRGGBB` string (a picture's palette), or null when the
/// string is not one. These are the colors of a user's picture, shown as swatches, not
/// colors of the interface.
Color? swatchColor(String hex) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
  if (match == null) return null;
  return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
}

/// The twelve one-click search swatches as muted archival pigments (spec 04, search polish).
///
/// These only paint the swatch dot. The search itself still matches on the color lexicon
/// (`ColorQuery.target`, CIEDE2000), so a bright or a dark screenshot is found identically
/// whatever the dot looks like. A raw `#FF0000` in a quiet interface reads as an alarm, so each
/// dot is a pigment: madder, ochre, verdigris, indigo, bone.
const Map<String, Color> _mutedSwatches = {
  'red': Color(0xFFA64B42), // madder
  'orange': Color(0xFFB7743C), // burnt ochre
  'yellow': Color(0xFFC1A14E), // yellow ochre
  'green': Color(0xFF6B8A5E), // sage
  'teal': Color(0xFF4F8481), // verdigris
  'blue': Color(0xFF506A94), // indigo
  'purple': Color(0xFF76598A), // heliotrope
  'pink': Color(0xFFC08A93), // faded rose
  'brown': Color(0xFF79583F), // umber
  'gray': Color(0xFF8B8883), // slate stone
  'black': Color(0xFF2A2724), // lamp black
  'white': Color(0xFFE2DBCB), // bone
};

/// The muted pigment of a search swatch, or null for a name that is not one of the twelve.
Color? mutedSwatchColor(String name) => _mutedSwatches[name];
