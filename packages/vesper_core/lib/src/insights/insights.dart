import 'dart:convert';

import 'package:collection/collection.dart';

import '../model/memory_thread.dart';

/// The file the vesper-crew Seance Crew writes after reading an exported vault, and Vesper
/// imports (spec 06, Requirement 5; `contracts/insights.schema.json`).
///
/// It is additive by construction: new threads, contradictions, dossier traits, serendipity
/// pairs and Memory Echo digests, each pointing at cards that already exist. It has no field
/// for a card, a raw input or an edit, and a thread may not carry the person's own
/// `resolution`, so importing it cannot delete or overwrite anything.
///
/// [InsightsFile.fromJson] checks the same rules as the JSON Schema. The contract tests run
/// every fixture through both, so the two cannot drift.
class InsightsFile {
  const InsightsFile({
    required this.generatedAt,
    required this.vaultVersion,
    this.threads = const [],
    this.contradictions = const [],
    this.dossierTraits = const [],
    this.serendipity = const [],
    this.echoes = const [],
  });

  /// The `source` every insights file declares.
  static const String sourceName = 'vesper-crew';
  static const int currentSchemaVersion = 1;

  /// The usual file name: `<anything>.vesper-insights.json`.
  static const String fileSuffix = '.vesper-insights.json';

  final DateTime generatedAt;

  /// The `schemaVersion` of the vault export the crew read.
  final int vaultVersion;

  /// New `semantic_link` threads.
  final List<MemoryThread> threads;

  /// New `contradiction` threads, with quotes and a confidence of at least 0.7.
  final List<MemoryThread> contradictions;

  final List<InsightTrait> dossierTraits;

  /// New `serendipity` pairs.
  final List<MemoryThread> serendipity;

  final List<InsightEcho> echoes;

  /// True when the file holds nothing to import.
  bool get isEmpty =>
      threads.isEmpty &&
      contradictions.isEmpty &&
      dossierTraits.isEmpty &&
      serendipity.isEmpty &&
      echoes.isEmpty;

  /// The largest file [parse] reads. The contract caps every list, so a real file is far
  /// smaller; this stops a hostile one before it is decoded.
  static const int maxChars = 2 * 1024 * 1024;

  /// Reads and validates [text]. Throws [InsightsFormatException] naming what is wrong.
  static InsightsFile parse(String text) {
    if (text.length > maxChars) {
      throw const InsightsFormatException(['the file is larger than 2 MB']);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (e) {
      throw InsightsFormatException(['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, dynamic>) {
      throw const InsightsFormatException(['the file is not a JSON object']);
    }
    return InsightsFile.fromJson(decoded);
  }

  /// Validates [json] against the insights contract and builds the file.
  /// Throws [InsightsFormatException] with every problem found (at most 20).
  factory InsightsFile.fromJson(Map<String, dynamic> json) {
    final v = _Validator();
    v.object(json, 'insights', required: _topRequired, allowed: _topAllowed);
    if (json['source'] != sourceName) v.add('source must be "$sourceName"');
    if (json['schemaVersion'] != currentSchemaVersion) {
      v.add('schemaVersion must be $currentSchemaVersion');
    }
    v.dateTime(json['generatedAt'], 'generatedAt');
    final vaultVersion = json['vaultVersion'];
    if (vaultVersion is! int || vaultVersion < 1) {
      v.add('vaultVersion must be an integer of 1 or more');
    }

    final threads = v.list(json['threads'], 'threads', max: 200);
    final contradictions = v.list(json['contradictions'], 'contradictions', max: 50);
    final traits = v.list(json['dossierTraits'], 'dossierTraits', max: 200);
    final serendipity = json.containsKey('serendipity')
        ? v.list(json['serendipity'], 'serendipity', max: 3)
        : const <Object?>[];
    final echoes = v.list(json['echoes'], 'echoes', max: 3);

    for (final (i, t) in threads.indexed) {
      v.thread(t, 'threads[$i]', RelationshipType.semanticLink);
    }
    for (final (i, t) in contradictions.indexed) {
      v.thread(t, 'contradictions[$i]', RelationshipType.contradiction);
    }
    for (final (i, t) in serendipity.indexed) {
      v.thread(t, 'serendipity[$i]', RelationshipType.serendipity);
    }
    for (final (i, t) in traits.indexed) {
      v.trait(t, 'dossierTraits[$i]');
    }
    for (final (i, e) in echoes.indexed) {
      v.echo(e, 'echoes[$i]');
    }
    v.throwIfAny();

    MemoryThread threadOf(Object? raw) =>
        MemoryThread.fromJson(Map<String, dynamic>.from(raw! as Map));
    return InsightsFile(
      generatedAt: DateTime.parse(json['generatedAt']! as String).toUtc(),
      vaultVersion: vaultVersion! as int,
      threads: [for (final t in threads) threadOf(t)],
      contradictions: [for (final t in contradictions) threadOf(t)],
      dossierTraits: [
        for (final t in traits.map(_asMap))
          InsightTrait(
            personName: t['personName']! as String,
            text: t['text']! as String,
            sourceCardId: t['sourceCardId']! as String,
          ),
      ],
      serendipity: [for (final t in serendipity) threadOf(t)],
      echoes: [
        for (final e in echoes.map(_asMap))
          InsightEcho(
            title: e['title']! as String,
            contextLine: e['contextLine']! as String,
            cardIds: [for (final id in e['cardIds']! as List) id! as String],
          ),
      ],
    );
  }

  /// The wire form: `null` fields are left out, as the schema requires.
  Map<String, dynamic> toJson() => {
    'source': sourceName,
    'schemaVersion': currentSchemaVersion,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'vaultVersion': vaultVersion,
    'threads': [for (final t in threads) _threadJson(t)],
    'contradictions': [for (final t in contradictions) _threadJson(t)],
    'dossierTraits': [
      for (final t in dossierTraits)
        {'personName': t.personName, 'text': t.text, 'sourceCardId': t.sourceCardId},
    ],
    if (serendipity.isNotEmpty) 'serendipity': [for (final t in serendipity) _threadJson(t)],
    'echoes': [
      for (final e in echoes)
        {'title': e.title, 'contextLine': e.contextLine, 'cardIds': e.cardIds},
    ],
  };

  static Map<String, Object?> _asMap(Object? value) => (value! as Map).cast<String, Object?>();

  static Map<String, dynamic> _threadJson(MemoryThread t) {
    final json = t.toJson();
    json.removeWhere((_, value) => value == null);
    return json;
  }

  static const _topRequired = [
    'source',
    'schemaVersion',
    'generatedAt',
    'vaultVersion',
    'threads',
    'contradictions',
    'dossierTraits',
    'echoes',
  ];
  static const _topAllowed = [..._topRequired, 'serendipity'];

  @override
  bool operator ==(Object other) =>
      other is InsightsFile &&
      other.generatedAt == generatedAt &&
      other.vaultVersion == vaultVersion &&
      const ListEquality<MemoryThread>().equals(other.threads, threads) &&
      const ListEquality<MemoryThread>().equals(other.contradictions, contradictions) &&
      const ListEquality<InsightTrait>().equals(other.dossierTraits, dossierTraits) &&
      const ListEquality<MemoryThread>().equals(other.serendipity, serendipity) &&
      const ListEquality<InsightEcho>().equals(other.echoes, echoes);

  @override
  int get hashCode => Object.hash(
    generatedAt,
    vaultVersion,
    Object.hashAll(threads),
    Object.hashAll(contradictions),
    Object.hashAll(dossierTraits),
    Object.hashAll(serendipity),
    Object.hashAll(echoes),
  );
}

/// A trait for a person's dossier, read from one card that mentions the person.
class InsightTrait {
  const InsightTrait({required this.personName, required this.text, required this.sourceCardId});

  final String personName;
  final String text;
  final String sourceCardId;

  @override
  bool operator ==(Object other) =>
      other is InsightTrait &&
      other.personName == personName &&
      other.text == text &&
      other.sourceCardId == sourceCardId;

  @override
  int get hashCode => Object.hash(personName, text, sourceCardId);
}

/// A Memory Echo digest: [cardIds] are the memories it is about, the first is the one it opens.
class InsightEcho {
  const InsightEcho({required this.title, required this.contextLine, required this.cardIds});

  final String title;
  final String contextLine;
  final List<String> cardIds;

  @override
  bool operator ==(Object other) =>
      other is InsightEcho &&
      other.title == title &&
      other.contextLine == contextLine &&
      const ListEquality<String>().equals(other.cardIds, cardIds);

  @override
  int get hashCode => Object.hash(title, contextLine, Object.hashAll(cardIds));
}

/// An insights file that breaks the contract. [problems] says where, in plain words.
class InsightsFormatException implements Exception {
  const InsightsFormatException(this.problems);

  final List<String> problems;

  @override
  String toString() => 'InsightsFormatException: ${problems.join('; ')}';
}

/// The rules of `insights.schema.json`, `memory_thread.schema.json` and `common.schema.json`
/// that apply to an insights file, written out by hand.
class _Validator {
  final List<String> problems = [];

  static final RegExp _id = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
  static final RegExp _dateTime = RegExp(
    r'^\d{4}-\d{2}-\d{2}[Tt]\d{2}:\d{2}:\d{2}(\.\d+)?([Zz]|[+-]\d{2}:\d{2})$',
  );

  void add(String problem) {
    if (problems.length < 20) problems.add(problem);
  }

  void throwIfAny() {
    if (problems.isNotEmpty) throw InsightsFormatException(List.unmodifiable(problems));
  }

  /// [value] as a map with exactly the [allowed] keys and all of [required].
  Map<String, Object?>? object(
    Object? value,
    String path, {
    required List<String> required,
    required List<String> allowed,
  }) {
    if (value is! Map) {
      add('$path must be an object');
      return null;
    }
    for (final key in required) {
      if (!value.containsKey(key)) add('$path is missing "$key"');
    }
    for (final key in value.keys) {
      if (!allowed.contains(key)) add('$path has an unknown field "$key"');
    }
    return value.cast<String, Object?>();
  }

  List<Object?> list(Object? value, String path, {required int max}) {
    if (value is! List) {
      add('$path must be a list');
      return const [];
    }
    if (value.length > max) add('$path holds ${value.length} items, at most $max are allowed');
    return value;
  }

  bool dateTime(Object? value, String path) {
    final ok = value is String && _dateTime.hasMatch(value) && DateTime.tryParse(value) != null;
    if (!ok) add('$path must be a date and time with a zone');
    return ok;
  }

  bool id(Object? value, String path) {
    final ok = value is String && _id.hasMatch(value);
    if (!ok) add('$path must be a card or thread id (letters, digits, "_" and "-")');
    return ok;
  }

  bool text(Object? value, String path, {required int max}) {
    final ok = value is String && value.isNotEmpty && value.length <= max;
    if (!ok) add('$path must be 1 to $max characters');
    return ok;
  }

  void thread(Object? value, String path, RelationshipType expected) {
    final map = object(
      value,
      path,
      required: const [
        'id',
        'sourceCardId',
        'targetCardId',
        'relationshipType',
        'explanation',
        'confidenceScore',
        'createdAt',
      ],
      allowed: const [
        'id',
        'sourceCardId',
        'targetCardId',
        'relationshipType',
        'explanation',
        'confidenceScore',
        'createdAt',
        'quotes',
        'resolution',
      ],
    );
    if (map == null) return;
    id(map['id'], '$path.id');
    id(map['sourceCardId'], '$path.sourceCardId');
    id(map['targetCardId'], '$path.targetCardId');
    final wire = switch (expected) {
      RelationshipType.semanticLink => 'semantic_link',
      RelationshipType.contradiction => 'contradiction',
      RelationshipType.serendipity => 'serendipity',
    };
    if (map['relationshipType'] != wire) add('$path.relationshipType must be "$wire"');
    final explanation = map['explanation'];
    if (explanation is! String || explanation.length > 400) {
      add('$path.explanation must be text of at most 400 characters');
    }
    final confidence = map['confidenceScore'];
    if (confidence is! num || confidence < 0 || confidence > 1) {
      add('$path.confidenceScore must be a number from 0 to 1');
    } else if (expected == RelationshipType.contradiction && confidence < 0.7) {
      add('$path.confidenceScore must be at least 0.7 for a contradiction');
    }
    dateTime(map['createdAt'], '$path.createdAt');
    // A resolution is the person's own decision: an insights file never carries one.
    if (map.containsKey('resolution')) {
      add("$path must not carry a resolution: it is the person's own");
    }
    if (expected == RelationshipType.contradiction) {
      final quotes = object(
        map['quotes'],
        '$path.quotes',
        required: const ['sourceSpan', 'targetSpan'],
        allowed: const ['sourceSpan', 'targetSpan'],
      );
      if (quotes != null) {
        text(quotes['sourceSpan'], '$path.quotes.sourceSpan', max: 400);
        text(quotes['targetSpan'], '$path.quotes.targetSpan', max: 400);
      }
    } else if (map.containsKey('quotes')) {
      add('$path must not carry quotes: only a contradiction has them');
    }
  }

  void trait(Object? value, String path) {
    final map = object(
      value,
      path,
      required: const ['personName', 'text', 'sourceCardId'],
      allowed: const ['personName', 'text', 'sourceCardId'],
    );
    if (map == null) return;
    text(map['personName'], '$path.personName', max: 120);
    text(map['text'], '$path.text', max: 200);
    id(map['sourceCardId'], '$path.sourceCardId');
  }

  void echo(Object? value, String path) {
    final map = object(
      value,
      path,
      required: const ['title', 'contextLine', 'cardIds'],
      allowed: const ['title', 'contextLine', 'cardIds'],
    );
    if (map == null) return;
    text(map['title'], '$path.title', max: 160);
    text(map['contextLine'], '$path.contextLine', max: 300);
    final ids = map['cardIds'];
    if (ids is! List || ids.isEmpty || ids.length > 20) {
      add('$path.cardIds must list 1 to 20 cards');
      return;
    }
    for (final (i, cardId) in ids.indexed) {
      id(cardId, '$path.cardIds[$i]');
    }
    if (ids.toSet().length != ids.length) add('$path.cardIds must not repeat a card');
  }
}
