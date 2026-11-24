import 'dart:math';

import 'package:clock/clock.dart';

import '../design/contrast.dart';
import '../design/tokens.dart';
import '../model/memory_card.dart';

/// The Mists of Forgetfulness decay curve (REQ-SPK-01, spec 01 Requirement 7).
///
/// Prominence is purely visual: it never deletes anything (GR-03).
abstract final class Decay {
  /// Cards stay fully crisp for this many days after the last interaction.
  static const double freshDays = 3;

  /// End of the quick first drop.
  static const double kneeDays = 4;

  /// From here on a card sits at [floorProminence].
  static const double floorDays = 14;

  static const double kneeProminence = 0.65;
  static const double floorProminence = 0.45;

  /// Strongest opacity of the mist veil *under the text area*, reached at the
  /// floor. The mist shader may be denser in the card margins and corners, which
  /// hold no text (GR-05). 4% keeps every text role at >= 4.5:1 (see PBT P2).
  static const double maxVeilAlpha = 0.04;

  /// Minimum text alpha per role (the approved GR-05 resolution): text never
  /// drops below 4.5:1 contrast, however misted the card is. PBT P2 re-derives
  /// these against the real tokens. Secondary is 0.85, not 0.80: with the veil
  /// under the text, 0.80 measured 4.41:1.
  static const Map<TextRole, double> roleFloor = {
    TextRole.primary: 0.55,
    TextRole.secondary: 0.85,
    TextRole.accent: 1.0,
  };

  /// Decayed cards render on this surface. Hovering a card (which lifts it to
  /// `elevated`) also restores full prominence, so decay never meets `elevated`.
  static const int decaySurface = VesperPalette.surface;

  /// Fractional days from [from] to [to]; negative when [to] is earlier.
  static double daysBetween(DateTime from, DateTime to) =>
      to.difference(from).inMicroseconds / Duration.microsecondsPerDay;

  /// Prominence in [[floorProminence], 1] for an age in days. Ages in the future
  /// (clock skew) count as fresh.
  static double forAge(double ageDays) {
    final days = max(0.0, ageDays);
    if (days <= freshDays) return 1.0;
    if (days <= kneeDays) {
      return _lerp(1.0, kneeProminence, (days - freshDays) / (kneeDays - freshDays));
    }
    if (days <= floorDays) {
      return _lerp(kneeProminence, floorProminence, (days - kneeDays) / (floorDays - kneeDays));
    }
    return floorProminence;
  }

  /// Prominence of a card last touched at [lastInteractedAt]. Pinned cards never
  /// decay (REQ-BRW-05). [now] defaults to the injected `clock`.
  static double prominence({
    required DateTime lastInteractedAt,
    required bool isPinned,
    DateTime? now,
  }) {
    if (isPinned) return 1.0;
    return forAge(daysBetween(lastInteractedAt, now ?? clock.now()));
  }

  static double ofCard(MemoryCard card, {DateTime? now}) =>
      prominence(lastInteractedAt: card.lastInteractedAt, isPinned: card.isPinned, now: now);

  /// How misted a card looks, in [0, 1]: 0 when fresh, 1 at the floor. Drives the
  /// mist shader intensity, corner filaments, border alpha and thumbnail desaturation.
  static double mistIntensity(double prominence) =>
      ((1.0 - prominence) / (1.0 - floorProminence)).clamp(0.0, 1.0);

  /// Opacity of the mist veil painted between the surface and the text.
  static double veilAlpha(double prominence) => maxVeilAlpha * mistIntensity(prominence);

  /// Alpha for text of [role] on a card with [prominence].
  static double textAlphaFor(TextRole role, double prominence) =>
      max(prominence.clamp(0.0, 1.0), roleFloor[role]!);

  /// The background text actually sits on: [surface] under the mist veil.
  static int effectiveBackground(int surface, double prominence) =>
      blend(VesperPalette.mist, surface, veilAlpha(prominence));

  /// Rendered contrast of [textColor] in [role] on [surface] at [prominence],
  /// including the faded text alpha and the mist veil.
  static double renderedContrast({
    required int textColor,
    required TextRole role,
    required int surface,
    required double prominence,
  }) {
    final bg = effectiveBackground(surface, prominence);
    final fg = blend(textColor, bg, textAlphaFor(role, prominence));
    return contrastRatio(fg, bg);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}
