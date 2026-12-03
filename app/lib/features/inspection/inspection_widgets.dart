import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/swatch_color.dart';
import '../../theme/vesper_colors.dart';
import '../../theme/vesper_metrics.dart';
import '../../theme/vesper_typography.dart';
import '../stream/card_bodies.dart';
import '../stream/media_providers.dart';

/// A sentence-case heading between the parts of a memory: serif, 16 dp bold, warm parchment,
/// with a short terracotta rule beside it and 20 dp above, so it stands out from the body.
class InspectionHeading extends StatelessWidget {
  const InspectionHeading(this.text, {super.key});

  final String text;

  /// Space above the heading.
  static const double topSpacing = 20;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(top: topSpacing, bottom: VesperMetrics.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 3,
              height: 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: VesperColors.accent,
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
            const SizedBox(width: VesperMetrics.s2 + 2),
            Flexible(
              child: Text(
                text,
                style: type.cardTitle.copyWith(
                  fontSize: 16,
                  height: 24 / 16,
                  fontWeight: FontWeight.w700,
                  color: VesperColors.parchment,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The full-resolution original with pinch, scroll and drag zoom (spec 03, 2.2). Double
/// tap or double click puts it back.
class ZoomableImage extends ConsumerStatefulWidget {
  const ZoomableImage({required this.mediaId, this.height = 320, super.key});

  final String mediaId;
  final double height;

  @override
  ConsumerState<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends ConsumerState<ZoomableImage> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = ref.watch(mediaBytesProvider(widget.mediaId));
    return Semantics(
      image: true,
      label: 'Picture. Pinch or scroll to zoom, double tap to reset.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: ColoredBox(
            color: VesperColors.canvas,
            child: bytes.when(
              data: (data) => GestureDetector(
                onDoubleTap: () => _transform.value = Matrix4.identity(),
                child: InteractiveViewer(
                  transformationController: _transform,
                  minScale: 1,
                  maxScale: 6,
                  child: Image.memory(
                    data,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stack) => const OriginalUnavailable(),
                  ),
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const OriginalUnavailable(),
            ),
          ),
        ),
      ),
    );
  }
}

/// The palette of a picture as small swatches, with the color names beneath in plain words.
class PaletteSwatches extends StatelessWidget {
  const PaletteSwatches({required this.hexes, this.names = const [], super.key});

  final List<String> hexes;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final type = VesperTypography.of(context);
    final colors = [
      for (final hex in hexes)
        if (swatchColor(hex) case final c?) (hex: hex, color: c),
    ];
    if (colors.isEmpty) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: names.isEmpty ? 'Palette' : 'Palette: ${names.join(', ')}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: VesperMetrics.s2,
            runSpacing: VesperMetrics.s2,
            children: [
              for (final swatch in colors)
                Container(
                  key: ValueKey('swatch_${swatch.hex}'),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: swatch.color,
                    borderRadius: BorderRadius.circular(VesperMetrics.radiusControl),
                    border: Border.all(color: VesperColors.hairline),
                  ),
                ),
            ],
          ),
          if (names.isNotEmpty) ...[
            const SizedBox(height: VesperMetrics.s2),
            Text(names.join(', '), style: type.caption),
          ],
        ],
      ),
    );
  }
}
