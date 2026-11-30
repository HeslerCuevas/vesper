import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vesper_core/vesper_core.dart' show PersonNames;

import '../theme/vesper_colors.dart';
import '../theme/vesper_typography.dart';

/// The terracotta wax seal of a People Dossier (spec 04, task 8.2): a flat disc with a softly
/// scalloped edge, a thin stamped ring and the person's initial in the serif face.
///
/// It is painted, not drawn from an image, and flat: one fill, one ring and one letter, with no
/// gradient, shadow or glow (`design-system.md`). The edge wobbles a little, a different way for
/// each [seed], so two seals on a page are never exact copies, the way two pressings are not.
class WaxSeal extends StatelessWidget {
  const WaxSeal({required this.initial, this.size = 36, this.seed = '', super.key});

  /// The letter stamped in the middle. Only its first character is used, upper-cased.
  final String initial;
  final double size;

  /// Chooses the wobble of the edge. Usually the dossier's id.
  final String seed;

  /// The letter a seal shows for [name]: its first letter or digit without a title, upper-cased.
  static String initialOf(String name) => PersonNames.initial(name);

  @override
  Widget build(BuildContext context) {
    final style = VesperTypography.of(context).cardTitle.copyWith(
      fontSize: size * 0.46,
      height: 1,
      fontWeight: FontWeight.w600,
      color: VesperColors.onAccentFill,
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: WaxSealPainter(
            initial: initialOf(initial),
            seed: seed,
            textStyle: style,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

/// Paints a [WaxSeal]. Public so a golden can draw it on its own.
class WaxSealPainter extends CustomPainter {
  const WaxSealPainter({
    required this.initial,
    required this.seed,
    required this.textStyle,
    this.textDirection = TextDirection.ltr,
  });

  final String initial;
  final String seed;
  final TextStyle textStyle;
  final TextDirection textDirection;

  /// How many scallops the edge has.
  static const scallops = 11;

  /// The outline of the seal in a circle of [radius] about [center]. Deterministic for a [seed].
  static Path edge(Offset center, double radius, String seed) {
    final h = seed.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    final phase = (h % 628) / 100;
    final wobble = 0.012 + (h % 7) * 0.002;
    final path = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final r = radius * (0.93 + 0.05 * math.sin(scallops * t) + wobble * math.sin(3 * t + phase));
      final p = center + Offset(math.cos(t) * r, math.sin(t) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    canvas.drawPath(
      edge(center, radius, seed),
      Paint()
        ..style = PaintingStyle.fill
        ..color = VesperColors.accentFill,
    );
    // The stamped ring: a thin line inside the edge, in the lettering color at low strength.
    canvas.drawCircle(
      center,
      radius * 0.68,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, radius * 0.06)
        ..color = VesperColors.onAccentFill.withValues(alpha: 0.35),
    );

    final text = TextPainter(
      text: TextSpan(text: initial, style: textStyle),
      textDirection: textDirection,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  }

  @override
  bool shouldRepaint(WaxSealPainter old) =>
      old.initial != initial || old.seed != seed || old.textStyle != textStyle;
}
