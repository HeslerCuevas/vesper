import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';

/// The Phantom Double-Exposure corner badge (spec 04, task 7.2, Requirement 10.2): a small
/// ghost outline drawn twice, the second copy offset by [offset] dp in warm stone.
///
/// The doubling is the whole effect. It is a doubled outline in stone, with no chroma: no color
/// channel is shifted and nothing is tinted (`design-system.md`, mechanic 4). Only this badge is
/// doubled; the card it sits on is never distorted.
class PhantomBadge extends StatelessWidget {
  const PhantomBadge({this.size = 20, this.offset = 2, this.emphasized = false, super.key});

  /// Width and height of the whole mark, doubling included.
  final double size;

  /// How far the second outline sits from the first, in dp.
  final double offset;

  /// Hovered, focused or open: the front outline brightens one step.
  final bool emphasized;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: PhantomBadgePainter(offset: offset, emphasized: emphasized),
      ),
    ),
  );
}

/// Paints the badge. Public so a golden can draw it on its own.
class PhantomBadgePainter extends CustomPainter {
  const PhantomBadgePainter({this.offset = 2, this.emphasized = false});

  final double offset;
  final bool emphasized;

  static const double stroke = 1.5;

  /// The ghost outline in a box of [side] by [side]: a dome, straight sides and a scalloped hem.
  static Path ghost(double side) {
    final left = side * 0.12;
    final right = side * 0.88;
    final bottom = side * 0.94;
    final shoulder = side * 0.5;
    final path = Path()
      ..moveTo(left, bottom)
      ..lineTo(left, shoulder)
      ..arcToPoint(Offset(right, shoulder), radius: Radius.circular((right - left) / 2))
      ..lineTo(right, bottom);
    const humps = 3;
    final step = (right - left) / humps;
    for (var i = 0; i < humps; i++) {
      final from = right - step * i;
      path.quadraticBezierTo(from - step / 2, bottom - side * 0.2, from - step, bottom);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide - offset;
    if (side <= 0) return;
    final path = ghost(side);

    final back = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..color = VesperColors.mist.withValues(alpha: 0.55);
    final front = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..color = emphasized ? VesperColors.textPrimary : VesperColors.textSecondary;

    // The offset copy first, so the front outline reads clearly on top of it.
    canvas
      ..save()
      ..translate(offset, offset)
      ..drawPath(path, back)
      ..restore()
      ..drawPath(path, front);

    final eye = Paint()..color = front.color;
    for (final x in [0.36, 0.64]) {
      canvas.drawCircle(Offset(side * x, side * 0.46), side * 0.045, eye);
    }
  }

  @override
  bool shouldRepaint(PhantomBadgePainter old) =>
      old.offset != offset || old.emphasized != emphasized;
}
