import 'package:material_ui/material_ui.dart';

/// Where a popup menu should open so it hangs from the widget that owns [context]: the
/// widget's own rectangle in the overlay's coordinates. Null when the widget has no size yet.
RelativeRect? menuPositionFor(BuildContext context) {
  final box = context.findRenderObject();
  final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
  if (box is! RenderBox || overlay is! RenderBox || !box.hasSize) return null;
  return RelativeRect.fromRect(
    box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
    Offset.zero & overlay.size,
  );
}
