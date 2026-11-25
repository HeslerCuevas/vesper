import 'package:test/test.dart';
import 'package:vesper_core/vesper_core.dart';

void main() {
  // Tuesday 2026-11-24, 16:10 at UTC-04:00.
  final captured = DateTime.utc(2026, 11, 24, 20, 10);
  const offset = Duration(hours: -4);

  ExtractedAction check(ExtractedAction a) =>
      ChronomancerValidation.validateAction(a, capturedAt: captured, utcOffset: offset);

  group('validateAction', () {
    test('fills a missing date from the item\'s own words', () {
      final out = check(
        const ExtractedAction(title: 'Call Maya', contextSnippet: 'call Maya tomorrow at 8pm'),
      );
      expect(out.dueDate, DateTime.utc(2026, 11, 26, 0, 0));
      expect(out.dueGranularity, DueGranularity.time);
    });

    test('drops a date before the capture day when nothing names a better one', () {
      final out = check(
        ExtractedAction(
          title: 'Renew passport',
          contextSnippet: 'renew the passport',
          dueDate: DateTime.utc(2025, 11, 25, 4),
          dueGranularity: DueGranularity.day,
        ),
      );
      expect(out.dueDate, isNull);
      expect(out.dueGranularity, isNull);
    });

    test('the deterministic resolver wins over a different model date', () {
      final out = check(
        ExtractedAction(
          title: 'Send the deck',
          contextSnippet: 'send the deck tomorrow',
          dueDate: DateTime.utc(2026, 12, 1, 4),
          dueGranularity: DueGranularity.day,
        ),
      );
      expect(out.dueDate, DateTime.utc(2026, 11, 25, 4));
      expect(out.dueGranularity, DueGranularity.day);
    });

    test('keeps a model date that agrees with the words', () {
      final due = DateTime.utc(2026, 11, 25, 4);
      final out = check(
        ExtractedAction(
          title: 'Send the deck',
          contextSnippet: 'send the deck tomorrow',
          dueDate: due,
          dueGranularity: DueGranularity.day,
        ),
      );
      expect(out.dueDate, due);
    });

    test('a time of day in the words refines a bare day from the model', () {
      final out = check(
        ExtractedAction(
          title: 'Call Maya',
          contextSnippet: 'call Maya tomorrow at 8pm',
          dueDate: DateTime.utc(2026, 11, 25, 4),
          dueGranularity: DueGranularity.day,
        ),
      );
      expect(out.dueDate, DateTime.utc(2026, 11, 26));
      expect(out.dueGranularity, DueGranularity.time);
    });

    test('an item with no date stays dateless and keeps its other fields', () {
      const item = ExtractedAction(
        title: 'Learn Rust',
        contextSnippet: 'someday learn Rust',
        isGoal: true,
        microSteps: ['Install rustup'],
      );
      expect(check(item), item);
    });

    test('infers the granularity of a model date that has none', () {
      final day = check(
        ExtractedAction(title: 'A', contextSnippet: 'a', dueDate: DateTime.utc(2026, 11, 30, 4)),
      );
      expect(day.dueGranularity, DueGranularity.day);
      final timed = check(
        ExtractedAction(title: 'B', contextSnippet: 'b', dueDate: DateTime.utc(2026, 11, 30, 18)),
      );
      expect(timed.dueGranularity, DueGranularity.time);
    });
  });

  group('validateExpiry', () {
    final proposal = ExpiryProposal(
      expiresAt: DateTime.utc(2026, 11, 25, 20, 10),
      sourceSpan: 'for 24 hours',
    );

    DateTime? check(ExpiryProposal? p, String text) => ChronomancerValidation.validateExpiry(
      p,
      sourceText: text,
      capturedAt: captured,
      utcOffset: offset,
    );

    test('is kept when the words state an expiry intent', () {
      expect(check(proposal, 'Wifi password for 24 hours'), proposal.expiresAt);
    });

    test('is dropped when the words state no expiry intent (GR-03)', () {
      expect(check(proposal, 'Dinner with Maya on Friday'), isNull);
    });

    test('is dropped when it is not after the capture', () {
      final past = ExpiryProposal(expiresAt: DateTime.utc(2026, 11, 24, 20, 10), sourceSpan: 'x');
      expect(check(past, 'Wifi password for 24 hours'), isNull);
    });

    test('no proposal means no expiry', () {
      expect(check(null, 'Wifi password for 24 hours'), isNull);
    });
  });
}
