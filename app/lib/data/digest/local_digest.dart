import 'package:clock/clock.dart';
import 'package:vesper_core/vesper_core.dart';

import '../cards/card_repository.dart';

/// Why a capture was digested on the device instead of by the crew.
enum LocalDigestReason {
  /// The build has no `VESPER_API_URL`: the app is meant to run offline.
  noApiUrl,

  /// The backend did not answer for 30 s, or uploads kept failing.
  unreachable,

  /// `429 quota_exhausted`: live AI is paused for now.
  quota,

  /// The backend rejected the request, so retrying would not help.
  rejected,
}

/// The on-device fallback digestion (spec 02 task 6.2, Requirement 7.3).
///
/// The Scribe already ran inside the capture transaction, so the card already has its
/// fallback headline, keyword tags, to-dos and any stated expiry. Digesting locally is
/// therefore just the honest bookkeeping: the card leaves "Divining..." and says it was
/// digested here (`mode = local`). Nothing is invented and nothing in the card's raw
/// inputs changes (GR-04).
///
/// A locally digested card stays eligible for a later remote re-divine: the outbox job
/// is kept and the applier replaces the Scribe fields when the crew finally answers.
class LocalDigest {
  const LocalDigest(this._cards);

  final CardRepository _cards;

  /// Marks [cardId] as digested locally. A card that already left "Divining..." (the crew
  /// digested it, or it is already local) is left alone, so calling this twice is harmless.
  ///
  /// With [reason] [LocalDigestReason.noApiUrl] nothing is wrong, so the card carries no
  /// failed steps. For every other reason [steps] are recorded as failed, which is what
  /// shows the subtle retry icon (Requirement 7.4).
  Future<bool> apply(
    String cardId, {
    required List<DigestStep> steps,
    required LocalDigestReason reason,
  }) => _cards.transaction(() async {
    final card = await _cards.get(cardId);
    if (card == null || card.digestion.status == DigestionStatus.indexed) return false;
    final previous = card.digestion;
    final now = clock.now().toUtc();

    // A card the crew already digested whose retry just failed again keeps its crew
    // fields and its remote mode: only the retry icon comes back.
    if (previous.mode == DigestionMode.remote && previous.failedSteps.isNotEmpty) {
      final failed = {...previous.failedSteps, ...steps};
      await _cards.writeDerived(
        card.copyWith(
          digestion: Digestion(
            status: DigestionStatus.indexed,
            mode: DigestionMode.remote,
            failedSteps: [
              for (final s in DigestStep.values)
                if (failed.contains(s)) s,
            ],
            updatedAt: now,
          ),
        ),
      );
      return true;
    }

    final failed = reason == LocalDigestReason.noApiUrl ? const <DigestStep>[] : steps;
    await _cards.writeDerived(
      card.copyWith(
        digestion: Digestion(
          status: DigestionStatus.indexed,
          mode: DigestionMode.local,
          failedSteps: failed,
          updatedAt: now,
        ),
      ),
    );
    return true;
  });
}
