import 'package:material_ui/material_ui.dart';

import '../theme/vesper_colors.dart';

/// A generated portrait silhouette for a People Dossier (spec 04, task 8.2): a round plate with
/// a simple geometric head and shoulders in warm stone.
///
/// Vesper never shows a photo of a person and never fetches one. The figure is built from
/// circles and arcs, and which head, hair and shoulders it gets comes from the [seed] alone, so
/// the same person always has the same portrait. Flat colors only: no gradient, no shadow.
class PortraitSilhouette extends StatelessWidget {
  const PortraitSilhouette({required this.seed, this.size = 56, super.key});

  /// Usually the dossier's id.
  final String seed;
  final double size;

  /// How many different hair shapes there are.
  static const hairStyles = 4;

  /// The look [seed] stands for: (hair, head offset, head size, shoulder width), each a stable
  /// function of the seed.
  static ({int hair, double lean, double head, double shoulders}) lookOf(String seed) {
    final h = seed.codeUnits.fold<int>(11, (a, c) => (a * 37 + c) & 0x7fffffff);
    return (
      hair: h % hairStyles,
      lean: ((h ~/ 7) % 5 - 2) * 0.012,
      head: 0.17 + ((h ~/ 31) % 4) * 0.012,
      shoulders: 0.30 + ((h ~/ 131) % 4) * 0.02,
    );
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: PortraitPainter(seed)),
    ),
  );
}

/// Paints a [PortraitSilhouette]. Public so a golden can draw it on its own.
class PortraitPainter extends CustomPainter {
  const PortraitPainter(this.seed);

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final look = PortraitSilhouette.lookOf(seed);
    final plate = Rect.fromLTWH(0, 0, s, s);
    final clip = Path()..addOval(plate);

    canvas
      ..save()
      ..clipPath(clip)
      ..drawRect(plate, Paint()..color = VesperColors.elevated);

    final figure = Paint()..color = VesperColors.mist.withValues(alpha: 0.85);
    final hairPaint = Paint()..color = VesperColors.textSecondary.withValues(alpha: 0.75);

    // Shoulders: a wide dome rising from below the plate.
    final w = look.shoulders;
    final shoulders = Path()
      ..moveTo(s * (0.5 - w - 0.12), s * 1.02)
      ..cubicTo(s * (0.5 - w - 0.08), s * 0.70, s * (0.5 - w * 0.55), s * 0.66, s * 0.5, s * 0.66)
      ..cubicTo(
        s * (0.5 + w * 0.55),
        s * 0.66,
        s * (0.5 + w + 0.08),
        s * 0.70,
        s * (0.5 + w + 0.12),
        s * 1.02,
      )
      ..close();
    canvas.drawPath(shoulders, figure);

    final head = Offset(s * (0.5 + look.lean), s * 0.40);
    final r = s * look.head;
    // A short neck joins the head to the shoulders.
    canvas.drawRect(
      Rect.fromCenter(center: head + Offset(0, r * 1.2), width: r * 0.8, height: r * 1.3),
      figure,
    );
    canvas.drawCircle(head, r, figure);

    switch (look.hair) {
      case 1:
        // A cap of hair over the top of the head.
        canvas.drawArc(
          Rect.fromCircle(center: head, radius: r * 1.06),
          3.14159,
          3.14159,
          true,
          hairPaint,
        );
      case 2:
        // Hair gathered in a bun.
        canvas
          ..drawCircle(head + Offset(0, -r * 1.05), r * 0.46, hairPaint)
          ..drawArc(Rect.fromCircle(center: head, radius: r * 1.04), 3.5, 2.4, true, hairPaint);
      case 3:
        // Long hair falling behind the shoulders.
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: head + Offset(0, r * 0.9), width: r * 2.5, height: r * 2.6),
              Radius.circular(r),
            ),
            hairPaint,
          )
          ..drawCircle(head, r, figure);
      default:
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PortraitPainter old) => old.seed != seed;
}
