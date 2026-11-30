import '../model/common.dart';
import 'color_query.dart';
import 'lab.dart';

/// Scores a card's palette against a color a query asked for (spec 04, Requirement 4.2).
abstract final class PaletteScoring {
  /// A palette color further than this CIEDE2000 distance contributes nothing.
  static const maxDistance = 40.0;

  /// Below this a card is not a color match at all (the share is too small or the hue too far).
  static const minScore = 0.05;

  /// `max_i share_i * (1 - clamp(dE00(query, color_i) / 40, 0, 1))`, in [0, 1].
  ///
  /// [shares] defaults to an even split. A palette entry that is not a valid hex is ignored.
  /// A card with no palette scores 0.
  static double score(Lab query, List<String> hexPalette, [List<double>? shares]) {
    var best = 0.0;
    for (var i = 0; i < hexPalette.length; i++) {
      final lab = Lab.fromHex(hexPalette[i]);
      if (lab == null) continue;
      final rawShare = shares != null && i < shares.length ? shares[i] : 1.0 / hexPalette.length;
      final share = rawShare.isFinite ? rawShare.clamp(0.0, 1.0).toDouble() : 0.0;
      final closeness = 1 - (deltaE2000(query, lab) / maxDistance).clamp(0.0, 1.0);
      final value = share * closeness;
      if (value > best) best = value;
    }
    return best;
  }

  /// The score of [meta] for [target], or 0 without a palette.
  static double scoreCard(ColorTarget target, VisualMetadata? meta) {
    if (meta == null || meta.hexPalette.isEmpty) return 0;
    return score(target.lab, meta.hexPalette, meta.paletteShares);
  }
}
