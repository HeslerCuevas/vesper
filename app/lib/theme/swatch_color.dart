import 'package:material_ui/material_ui.dart';

/// A color named by a digested `#RRGGBB` string (a picture's palette), or null when the
/// string is not one. These are the colors of a user's picture, shown as swatches, not
/// colors of the interface.
Color? swatchColor(String hex) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
  if (match == null) return null;
  return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
}
