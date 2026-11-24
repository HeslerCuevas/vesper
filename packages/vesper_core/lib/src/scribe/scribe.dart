import '../model/action_item.dart' show DueGranularity;
import '../model/common.dart' show ContextStamp, DayOfWeek;
import '../model/digest.dart' show ExpiryProposal;
import 'char_span.dart';
import 'expiry_intent_detector.dart';
import 'local_heuristics.dart';
import 'temporal_resolver.dart';
import 'url_extractor.dart';

/// A to-do the Scribe found, with the date it names, if any.
class ScribeTodo {
  const ScribeTodo({
    required this.title,
    required this.sourceSpan,
    this.dueDate,
    this.dueGranularity,
  });

  final String title;
  final CharSpan sourceSpan;
  final DateTime? dueDate;
  final DueGranularity? dueGranularity;
}

/// Everything the on-device Scribe derives from one capture.
class ScribeResult {
  const ScribeResult({
    required this.urls,
    required this.times,
    required this.expiry,
    required this.headline,
    required this.tags,
    required this.todos,
    required this.contextStamp,
  });

  final List<ExtractedUrl> urls;
  final List<ResolvedTime> times;

  /// A proposal only when the text states an explicit expiry intent (GR-03).
  final ExpiryProposal? expiry;

  /// Fallback headline, at most 7 words. Empty when the capture has no text.
  final String headline;
  final List<String> tags;
  final List<ScribeTodo> todos;

  /// The time-only stamp: day of week, local time and offset. Place and weather are
  /// added later by the ContextStamper.
  final ContextStamp contextStamp;
}

/// The Scribe (Requirement 8): pure, deterministic and fast (< 10 ms for 2,000
/// characters), so a card has structure the moment it is saved, with no network.
abstract final class Scribe {
  static ScribeResult run(
    String text, {
    required DateTime capturedAt,
    required Duration utcOffset,
    String? timezone,
  }) {
    final times = TemporalResolver.resolve(text, capturedAt: capturedAt, utcOffset: utcOffset);
    return ScribeResult(
      urls: UrlExtractor.extract(text),
      times: times,
      expiry: ExpiryIntentDetector.detect(
        text,
        capturedAt: capturedAt,
        utcOffset: utcOffset,
        resolved: times,
      ),
      headline: LocalHeuristics.fallbackHeadline(text),
      tags: LocalHeuristics.keywords(text),
      todos: [for (final t in LocalHeuristics.todos(text)) _withDue(t, times)],
      contextStamp: stampFor(capturedAt, utcOffset, timezone: timezone),
    );
  }

  /// The time-only context stamp for a capture (Requirement 4.1).
  static ContextStamp stampFor(DateTime capturedAt, Duration utcOffset, {String? timezone}) {
    final local = capturedAt.toUtc().add(utcOffset);
    String two(int v) => v.toString().padLeft(2, '0');
    return ContextStamp(
      dayOfWeek: DayOfWeek.values[local.weekday - 1],
      timeOfDay: '${two(local.hour)}:${two(local.minute)}',
      utcOffsetMinutes: utcOffset.inMinutes,
      timezone: timezone,
    );
  }

  static ScribeTodo _withDue(TodoCandidate todo, List<ResolvedTime> times) {
    for (final t in times) {
      if (t.sourceSpan.overlaps(todo.sourceSpan)) {
        return ScribeTodo(
          title: todo.title,
          sourceSpan: todo.sourceSpan,
          dueDate: t.instant,
          dueGranularity: t.granularity,
        );
      }
    }
    return ScribeTodo(title: todo.title, sourceSpan: todo.sourceSpan);
  }
}
