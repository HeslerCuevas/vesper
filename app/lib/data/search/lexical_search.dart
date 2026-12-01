import 'package:drift/drift.dart';
import 'package:vesper_core/vesper_core.dart';

import '../db/vesper_database.dart';
import 'fts_query.dart';

/// The field of a card a lexical match was found in. Names follow the `cards_fts` columns.
enum MatchField {
  headline,
  body,
  transcript,
  ocr,
  snapshot,
  tags,
  entities,
  stamp;

  /// The `cards_fts` column.
  String get column => name;
}

/// Text with the parts that matched.
class MarkedText {
  const MarkedText(this.text, this.spans);

  /// An empty text with no matches.
  static const empty = MarkedText('', []);

  final String text;

  /// Half-open ranges into [text] that matched, in order.
  final List<CharSpan> spans;

  bool get hasMatch => spans.isNotEmpty;

  /// Markers FTS5 puts around a match: private-use characters that cannot be in a note.
  static const open = '\uE000';
  static const close = '\uE001';

  /// Reads an FTS5 `snippet()` result that used [open] and [close] as its markers.
  factory MarkedText.parse(String marked) {
    final text = StringBuffer();
    final spans = <CharSpan>[];
    int? start;
    for (final unit in marked.runes) {
      final ch = String.fromCharCode(unit);
      if (ch == open) {
        start = text.length;
      } else if (ch == close) {
        if (start != null && text.length > start) spans.add(CharSpan(start, text.length));
        start = null;
      } else {
        text.write(ch);
      }
    }
    return MarkedText(text.toString(), spans);
  }
}

/// One lexical result.
class LexicalHit {
  const LexicalHit({
    required this.cardId,
    required this.score,
    required this.fields,
    this.field,
    this.snippet = MarkedText.empty,
  });

  final String cardId;

  /// `-bm25`, so larger is better.
  final double score;

  /// Every field that matched.
  final Set<MatchField> fields;

  /// The field the [snippet] was taken from (transcript, OCR, link snapshot, then text), or
  /// null when only the headline, tags, entities or stamp matched.
  final MatchField? field;
  final MarkedText snippet;
}

/// Full-text search over `cards_fts` (spec 04, task 2.1).
///
/// Ranks with `bm25()` and per-column weights (headline 4, tags and entities 3, text 1.5,
/// transcript and OCR 1, snapshot and stamp 0.5), applies the hard filters of the plan in
/// SQL, and returns for every hit the field it matched and a marked snippet.
class LexicalSearch {
  LexicalSearch(this._db);

  final VesperDatabase _db;

  /// Weights in `cards_fts` column order: card_id (unindexed), headline, body, transcript,
  /// ocr, snapshot, tags, entities, stamp.
  static const _weights = '0.0, 4.0, 1.5, 1.0, 1.0, 0.5, 3.0, 3.0, 0.5';

  /// Fields tried, in order, for the snippet shown on a card. Text the card already shows in
  /// its title is last.
  static const _snippetOrder = [
    MatchField.transcript,
    MatchField.ocr,
    MatchField.snapshot,
    MatchField.body,
    MatchField.entities,
    MatchField.tags,
    MatchField.headline,
    MatchField.stamp,
  ];

  static const _columns = [
    MatchField.headline,
    MatchField.body,
    MatchField.transcript,
    MatchField.ocr,
    MatchField.snapshot,
    MatchField.tags,
    MatchField.entities,
    MatchField.stamp,
  ];

  /// Whether [plan] has anything for full-text search to look for.
  static bool canSearch(QueryPlan plan) =>
      FtsQuery.build(terms: plan.terms, people: plan.people) != null;

  Future<List<LexicalHit>> search(QueryPlan plan, {int limit = 60}) async {
    final match = FtsQuery.build(terms: plan.terms, people: plan.people);
    if (match == null) return const [];

    final where = <String>['cards_fts MATCH ?'];
    final vars = <Variable<Object>>[Variable.withString(match)];

    final range = plan.timeRange;
    if (range != null) {
      where.add('c.created_at >= ? AND c.created_at < ?');
      vars
        ..add(Variable.withInt(range.start.toUtc().microsecondsSinceEpoch))
        ..add(Variable.withInt(range.end.toUtc().microsecondsSinceEpoch));
    }
    if (plan.modalities.isNotEmpty) {
      final kinds = [for (final m in plan.modalities) m.name];
      final marks = List.filled(kinds.length, '?').join(', ');
      final likes = List.filled(kinds.length, 'c.modalities LIKE ?').join(' OR ');
      where.add(
        '(EXISTS (SELECT 1 FROM raw_inputs r WHERE r.card_id = c.id AND r.kind IN ($marks)) '
        'OR $likes)',
      );
      vars
        ..addAll(kinds.map(Variable.withString))
        ..addAll(kinds.map((k) => Variable.withString('%"$k"%')));
    }

    final rows = await _db
        .customSelect(
          'SELECT cards_fts.card_id AS id, bm25(cards_fts, $_weights) AS score '
          'FROM cards_fts JOIN cards c ON c.id = cards_fts.card_id '
          'WHERE ${where.join(' AND ')} ORDER BY score, cards_fts.card_id LIMIT ?',
          variables: [...vars, Variable.withInt(limit)],
          readsFrom: {_db.cards},
        )
        .get();
    if (rows.isEmpty) return const [];

    final ids = [for (final r in rows) r.read<String>('id')];
    final snippets = await _snippets(match, ids);
    return [
      for (final r in rows)
        _hit(r.read<String>('id'), -r.read<double>('score'), snippets[r.read<String>('id')]),
    ];
  }

  /// A marked snippet per matched card and column, from FTS5 itself so the highlighted words
  /// are exactly the words that matched.
  Future<Map<String, Map<MatchField, MarkedText>>> _snippets(String match, List<String> ids) async {
    final cols = [
      for (var i = 0; i < _columns.length; i++)
        "snippet(cards_fts, ${i + 1}, '${MarkedText.open}', '${MarkedText.close}', '…', 18) "
            'AS ${_columns[i].column}',
    ].join(', ');
    final marks = List.filled(ids.length, '?').join(', ');
    final rows = await _db
        .customSelect(
          'SELECT card_id, $cols FROM cards_fts WHERE cards_fts MATCH ? AND card_id IN ($marks)',
          variables: [Variable.withString(match), ...ids.map(Variable.withString)],
        )
        .get();
    return {
      for (final r in rows)
        r.read<String>('card_id'): {
          for (final f in _columns) f: MarkedText.parse(r.read<String?>(f.column) ?? ''),
        },
    };
  }

  static LexicalHit _hit(String id, double score, Map<MatchField, MarkedText>? snippets) {
    final fields = <MatchField>{
      for (final f in _columns)
        if (snippets?[f]?.hasMatch ?? false) f,
    };
    MatchField? field;
    for (final f in _snippetOrder) {
      if (fields.contains(f)) {
        field = f;
        break;
      }
    }
    return LexicalHit(
      cardId: id,
      score: score,
      fields: fields,
      field: field,
      snippet: field == null ? MarkedText.empty : snippets![field]!,
    );
  }
}
