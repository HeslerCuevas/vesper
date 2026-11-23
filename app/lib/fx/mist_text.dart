import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart';

/// Text color of [role] on a card with [prominence]: alpha is
/// `max(prominence, roleFloor)` (Requirement 7.3), so no text role ever drops below
/// 4.5:1, however misted the card is.
Color mistedColor(Color base, TextRole role, double prominence) =>
    base.withValues(alpha: base.a * Decay.textAlphaFor(role, prominence));

/// [style] with its color faded for [role] at [prominence].
TextStyle mistedStyle(TextStyle style, TextRole role, double prominence) {
  final color = style.color;
  return color == null ? style : style.copyWith(color: mistedColor(color, role, prominence));
}
