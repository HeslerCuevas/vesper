import 'package:material_ui/material_ui.dart';

/// Where a popup menu should open so it hangs from the widget that owns [context]: the
/// widget's own rectangle in the overlay's coordinates. Null when the widget has no size yet.
///
/// With [below] the menu opens under the widget instead of over it, so it never covers what the
/// widget sits on (the card menu would otherwise hide the card's headline).
RelativeRect? menuPositionFor(BuildContext context, {bool below = false}) {
  final box = context.findRenderObject();
  final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
  if (box is! RenderBox || overlay is! RenderBox || !box.hasSize) return null;
  final rect = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
  return RelativeRect.fromRect(
    below ? rect.translate(0, box.size.height + 4) : rect,
    Offset.zero & overlay.size,
  );
}
