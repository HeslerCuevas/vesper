import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';

/// The mist above the capture dock (spec 06, task 4.1): the stream's cards thin out into the
/// canvas over [height] dp instead of ending in a hard edge under the dock.
///
/// It paints nothing but a gradient into the canvas colour, takes no pointer events and is
/// hidden from screen readers. The band under it is solid canvas, so the seam never shows. It
/// is static: reduced motion has nothing to take away.
class DockFade extends StatelessWidget {
  const DockFade({this.height = 28, super.key});

  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                VesperColors.canvas.withValues(alpha: 0),
                VesperColors.canvas.withValues(alpha: 0.72),
                VesperColors.canvas,
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The same mist along the top edge of a full-bleed surface (the Astral Sea): what drifts
/// under the header thins out into the canvas over [height] dp instead of being cut off by it.
class TopFade extends StatelessWidget {
  const TopFade({this.height = defaultHeight, super.key});

  /// The height the Astral Sea keeps clear of stars at the top of its map.
  static const double defaultHeight = 44;

  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                VesperColors.canvas,
                VesperColors.canvas.withValues(alpha: 0.6),
                VesperColors.canvas.withValues(alpha: 0),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
      ),
    ),
  );
}
