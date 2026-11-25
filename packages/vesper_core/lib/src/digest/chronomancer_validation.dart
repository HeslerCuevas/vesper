import '../model/action_item.dart' show DueGranularity;
import '../model/digest.dart' show ExpiryProposal, ExtractedAction;
import '../scribe/expiry_intent_detector.dart';
import '../scribe/temporal_resolver.dart';

/// Client-side re-validation of what the Chronomancer returned (spec 02 task 6.4,
/// Requirement 9.5). The model is an untrusted source of dates, so the deterministic
/// [TemporalResolver] has the last word, resolved against the capture instant and offset.
abstract final class ChronomancerValidation {
  /// Returns [action] with a trustworthy due date:
  ///
  /// - a due date on a local day before the capture day is dropped (the model got the
  ///   year or the weekday wrong);
  /// - when the item's own words ([ExtractedAction.contextSnippet], or the title) name a
  ///   date the resolver can read, that date wins over a different one from the model, and
  ///   fills the gap when the model left it empty;
  /// - when both name the same local day, the model's date is kept if it carries a time of
  ///   day, so a precise "8pm" is never degraded to a bare day.
  ///
  /// Everything else about the item is returned untouched.
  static ExtractedAction validateAction(
    ExtractedAction action, {
    required DateTime capturedAt,
    required Duration utcOffset,
  }) {
    final captureDay = TemporalResolver.localDate(capturedAt, utcOffset);
    DateTime? due = action.dueDate?.toUtc();
    DueGranularity? granularity = action.dueGranularity;

    if (due != null && _localDay(due, utcOffset).isBefore(captureDay)) {
      due = null;
      granularity = null;
    }

    final resolved = _resolve(action, capturedAt, utcOffset);
    if (resolved != null) {
      final sameDay =
          due != null && _localDay(due, utcOffset) == _localDay(resolved.instant, utcOffset);
      final modelHasTime = granularity == DueGranularity.time;
      if (!sameDay || (!modelHasTime && resolved.granularity == DueGranularity.time)) {
        due = resolved.instant;
        granularity = resolved.granularity;
      }
    }

    if (due == null) return action.copyWith(dueDate: null, dueGranularity: null);
    return action.copyWith(
      dueDate: due,
      dueGranularity: granularity ?? _inferGranularity(due, utcOffset),
    );
  }

  /// Keeps the Chronomancer's expiry only when it follows the same rules as the Scribe's
  /// (GR-03): it lies after the capture and [sourceText] (the capture's own words, plus a
  /// transcript for a voice note) states an explicit expiry intent. A card without such
  /// words never gains an expiry from a model. Returns null to drop it.
  static DateTime? validateExpiry(
    ExpiryProposal? proposal, {
    required String sourceText,
    required DateTime capturedAt,
    required Duration utcOffset,
  }) {
    if (proposal == null) return null;
    final expiresAt = proposal.expiresAt.toUtc();
    if (!expiresAt.isAfter(capturedAt.toUtc())) return null;
    final intent = ExpiryIntentDetector.detect(
      sourceText,
      capturedAt: capturedAt,
      utcOffset: utcOffset,
    );
    return intent == null ? null : expiresAt;
  }

  static ResolvedTime? _resolve(ExtractedAction action, DateTime capturedAt, Duration utcOffset) {
    for (final text in [action.contextSnippet, action.title]) {
      if (text.trim().isEmpty) continue;
      final found = TemporalResolver.first(text, capturedAt: capturedAt, utcOffset: utcOffset);
      if (found != null) return found;
    }
    return null;
  }

  static DateTime _localDay(DateTime instant, Duration utcOffset) {
    final local = instant.toUtc().add(utcOffset);
    return DateTime.utc(local.year, local.month, local.day);
  }

  static DueGranularity _inferGranularity(DateTime due, Duration utcOffset) {
    final local = due.toUtc().add(utcOffset);
    final atMidnight = local.hour == 0 && local.minute == 0;
    return atMidnight ? DueGranularity.day : DueGranularity.time;
  }
}
