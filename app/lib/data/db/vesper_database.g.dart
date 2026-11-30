// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vesper_database.dart';

// ignore_for_file: type=lint
class CardsFts extends Table
    with TableInfo<CardsFts, CardsFt>, VirtualTableInfo<CardsFts, CardsFt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CardsFts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _headlineMeta = const VerificationMeta('headline');
  late final GeneratedColumn<String> headline = GeneratedColumn<String>(
    'headline',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _transcriptMeta = const VerificationMeta('transcript');
  late final GeneratedColumn<String> transcript = GeneratedColumn<String>(
    'transcript',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _ocrMeta = const VerificationMeta('ocr');
  late final GeneratedColumn<String> ocr = GeneratedColumn<String>(
    'ocr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _snapshotMeta = const VerificationMeta('snapshot');
  late final GeneratedColumn<String> snapshot = GeneratedColumn<String>(
    'snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _entitiesMeta = const VerificationMeta('entities');
  late final GeneratedColumn<String> entities = GeneratedColumn<String>(
    'entities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _stampMeta = const VerificationMeta('stamp');
  late final GeneratedColumn<String> stamp = GeneratedColumn<String>(
    'stamp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    cardId,
    headline,
    body,
    transcript,
    ocr,
    snapshot,
    tags,
    entities,
    stamp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards_fts';
  @override
  VerificationContext validateIntegrity(Insertable<CardsFt> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(_cardIdMeta, cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta));
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('headline')) {
      context.handle(
        _headlineMeta,
        headline.isAcceptableOrUnknown(data['headline']!, _headlineMeta),
      );
    } else if (isInserting) {
      context.missing(_headlineMeta);
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('transcript')) {
      context.handle(
        _transcriptMeta,
        transcript.isAcceptableOrUnknown(data['transcript']!, _transcriptMeta),
      );
    } else if (isInserting) {
      context.missing(_transcriptMeta);
    }
    if (data.containsKey('ocr')) {
      context.handle(_ocrMeta, ocr.isAcceptableOrUnknown(data['ocr']!, _ocrMeta));
    } else if (isInserting) {
      context.missing(_ocrMeta);
    }
    if (data.containsKey('snapshot')) {
      context.handle(
        _snapshotMeta,
        snapshot.isAcceptableOrUnknown(data['snapshot']!, _snapshotMeta),
      );
    } else if (isInserting) {
      context.missing(_snapshotMeta);
    }
    if (data.containsKey('tags')) {
      context.handle(_tagsMeta, tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta));
    } else if (isInserting) {
      context.missing(_tagsMeta);
    }
    if (data.containsKey('entities')) {
      context.handle(
        _entitiesMeta,
        entities.isAcceptableOrUnknown(data['entities']!, _entitiesMeta),
      );
    } else if (isInserting) {
      context.missing(_entitiesMeta);
    }
    if (data.containsKey('stamp')) {
      context.handle(_stampMeta, stamp.isAcceptableOrUnknown(data['stamp']!, _stampMeta));
    } else if (isInserting) {
      context.missing(_stampMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  CardsFt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardsFt(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      headline: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}headline'],
      )!,
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      transcript: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transcript'],
      )!,
      ocr: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}ocr'])!,
      snapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot'],
      )!,
      tags: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tags'])!,
      entities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entities'],
      )!,
      stamp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stamp'],
      )!,
    );
  }

  @override
  CardsFts createAlias(String alias) {
    return CardsFts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(card_id UNINDEXED, headline, body, transcript, ocr, snapshot, tags, entities, stamp, tokenize = \'unicode61 remove_diacritics 2\')';
}

class CardsFt extends DataClass implements Insertable<CardsFt> {
  final String cardId;
  final String headline;
  final String body;
  final String transcript;
  final String ocr;
  final String snapshot;
  final String tags;
  final String entities;
  final String stamp;
  const CardsFt({
    required this.cardId,
    required this.headline,
    required this.body,
    required this.transcript,
    required this.ocr,
    required this.snapshot,
    required this.tags,
    required this.entities,
    required this.stamp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['headline'] = Variable<String>(headline);
    map['body'] = Variable<String>(body);
    map['transcript'] = Variable<String>(transcript);
    map['ocr'] = Variable<String>(ocr);
    map['snapshot'] = Variable<String>(snapshot);
    map['tags'] = Variable<String>(tags);
    map['entities'] = Variable<String>(entities);
    map['stamp'] = Variable<String>(stamp);
    return map;
  }

  CardsFtsCompanion toCompanion(bool nullToAbsent) {
    return CardsFtsCompanion(
      cardId: Value(cardId),
      headline: Value(headline),
      body: Value(body),
      transcript: Value(transcript),
      ocr: Value(ocr),
      snapshot: Value(snapshot),
      tags: Value(tags),
      entities: Value(entities),
      stamp: Value(stamp),
    );
  }

  factory CardsFt.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardsFt(
      cardId: serializer.fromJson<String>(json['card_id']),
      headline: serializer.fromJson<String>(json['headline']),
      body: serializer.fromJson<String>(json['body']),
      transcript: serializer.fromJson<String>(json['transcript']),
      ocr: serializer.fromJson<String>(json['ocr']),
      snapshot: serializer.fromJson<String>(json['snapshot']),
      tags: serializer.fromJson<String>(json['tags']),
      entities: serializer.fromJson<String>(json['entities']),
      stamp: serializer.fromJson<String>(json['stamp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'card_id': serializer.toJson<String>(cardId),
      'headline': serializer.toJson<String>(headline),
      'body': serializer.toJson<String>(body),
      'transcript': serializer.toJson<String>(transcript),
      'ocr': serializer.toJson<String>(ocr),
      'snapshot': serializer.toJson<String>(snapshot),
      'tags': serializer.toJson<String>(tags),
      'entities': serializer.toJson<String>(entities),
      'stamp': serializer.toJson<String>(stamp),
    };
  }

  CardsFt copyWith({
    String? cardId,
    String? headline,
    String? body,
    String? transcript,
    String? ocr,
    String? snapshot,
    String? tags,
    String? entities,
    String? stamp,
  }) => CardsFt(
    cardId: cardId ?? this.cardId,
    headline: headline ?? this.headline,
    body: body ?? this.body,
    transcript: transcript ?? this.transcript,
    ocr: ocr ?? this.ocr,
    snapshot: snapshot ?? this.snapshot,
    tags: tags ?? this.tags,
    entities: entities ?? this.entities,
    stamp: stamp ?? this.stamp,
  );
  CardsFt copyWithCompanion(CardsFtsCompanion data) {
    return CardsFt(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      headline: data.headline.present ? data.headline.value : this.headline,
      body: data.body.present ? data.body.value : this.body,
      transcript: data.transcript.present ? data.transcript.value : this.transcript,
      ocr: data.ocr.present ? data.ocr.value : this.ocr,
      snapshot: data.snapshot.present ? data.snapshot.value : this.snapshot,
      tags: data.tags.present ? data.tags.value : this.tags,
      entities: data.entities.present ? data.entities.value : this.entities,
      stamp: data.stamp.present ? data.stamp.value : this.stamp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardsFt(')
          ..write('cardId: $cardId, ')
          ..write('headline: $headline, ')
          ..write('body: $body, ')
          ..write('transcript: $transcript, ')
          ..write('ocr: $ocr, ')
          ..write('snapshot: $snapshot, ')
          ..write('tags: $tags, ')
          ..write('entities: $entities, ')
          ..write('stamp: $stamp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(cardId, headline, body, transcript, ocr, snapshot, tags, entities, stamp);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardsFt &&
          other.cardId == this.cardId &&
          other.headline == this.headline &&
          other.body == this.body &&
          other.transcript == this.transcript &&
          other.ocr == this.ocr &&
          other.snapshot == this.snapshot &&
          other.tags == this.tags &&
          other.entities == this.entities &&
          other.stamp == this.stamp);
}

class CardsFtsCompanion extends UpdateCompanion<CardsFt> {
  final Value<String> cardId;
  final Value<String> headline;
  final Value<String> body;
  final Value<String> transcript;
  final Value<String> ocr;
  final Value<String> snapshot;
  final Value<String> tags;
  final Value<String> entities;
  final Value<String> stamp;
  final Value<int> rowid;
  const CardsFtsCompanion({
    this.cardId = const Value.absent(),
    this.headline = const Value.absent(),
    this.body = const Value.absent(),
    this.transcript = const Value.absent(),
    this.ocr = const Value.absent(),
    this.snapshot = const Value.absent(),
    this.tags = const Value.absent(),
    this.entities = const Value.absent(),
    this.stamp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CardsFtsCompanion.insert({
    required String cardId,
    required String headline,
    required String body,
    required String transcript,
    required String ocr,
    required String snapshot,
    required String tags,
    required String entities,
    required String stamp,
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       headline = Value(headline),
       body = Value(body),
       transcript = Value(transcript),
       ocr = Value(ocr),
       snapshot = Value(snapshot),
       tags = Value(tags),
       entities = Value(entities),
       stamp = Value(stamp);
  static Insertable<CardsFt> custom({
    Expression<String>? cardId,
    Expression<String>? headline,
    Expression<String>? body,
    Expression<String>? transcript,
    Expression<String>? ocr,
    Expression<String>? snapshot,
    Expression<String>? tags,
    Expression<String>? entities,
    Expression<String>? stamp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (headline != null) 'headline': headline,
      if (body != null) 'body': body,
      if (transcript != null) 'transcript': transcript,
      if (ocr != null) 'ocr': ocr,
      if (snapshot != null) 'snapshot': snapshot,
      if (tags != null) 'tags': tags,
      if (entities != null) 'entities': entities,
      if (stamp != null) 'stamp': stamp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CardsFtsCompanion copyWith({
    Value<String>? cardId,
    Value<String>? headline,
    Value<String>? body,
    Value<String>? transcript,
    Value<String>? ocr,
    Value<String>? snapshot,
    Value<String>? tags,
    Value<String>? entities,
    Value<String>? stamp,
    Value<int>? rowid,
  }) {
    return CardsFtsCompanion(
      cardId: cardId ?? this.cardId,
      headline: headline ?? this.headline,
      body: body ?? this.body,
      transcript: transcript ?? this.transcript,
      ocr: ocr ?? this.ocr,
      snapshot: snapshot ?? this.snapshot,
      tags: tags ?? this.tags,
      entities: entities ?? this.entities,
      stamp: stamp ?? this.stamp,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (headline.present) {
      map['headline'] = Variable<String>(headline.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (transcript.present) {
      map['transcript'] = Variable<String>(transcript.value);
    }
    if (ocr.present) {
      map['ocr'] = Variable<String>(ocr.value);
    }
    if (snapshot.present) {
      map['snapshot'] = Variable<String>(snapshot.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (entities.present) {
      map['entities'] = Variable<String>(entities.value);
    }
    if (stamp.present) {
      map['stamp'] = Variable<String>(stamp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsFtsCompanion(')
          ..write('cardId: $cardId, ')
          ..write('headline: $headline, ')
          ..write('body: $body, ')
          ..write('transcript: $transcript, ')
          ..write('ocr: $ocr, ')
          ..write('snapshot: $snapshot, ')
          ..write('tags: $tags, ')
          ..write('entities: $entities, ')
          ..write('stamp: $stamp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CardsTable extends Cards with TableInfo<$CardsTable, CardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($CardsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastInteractedAt =
      GeneratedColumn<int>(
        'last_interacted_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CardsTable.$converterlastInteractedAt);
  static const VerificationMeta _isPinnedMeta = const VerificationMeta('isPinned');
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_pinned" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> expiresAt = GeneratedColumn<int>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($CardsTable.$converterexpiresAtn);
  static const VerificationMeta _digestionStatusMeta = const VerificationMeta('digestionStatus');
  @override
  late final GeneratedColumn<String> digestionStatus = GeneratedColumn<String>(
    'digestion_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _digestionModeMeta = const VerificationMeta('digestionMode');
  @override
  late final GeneratedColumn<String> digestionMode = GeneratedColumn<String>(
    'digestion_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _headlineMeta = const VerificationMeta('headline');
  @override
  late final GeneratedColumn<String> headline = GeneratedColumn<String>(
    'headline',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta('summary');
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> modalities =
      GeneratedColumn<String>(
        'modalities',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($CardsTable.$convertermodalities);
  static const VerificationMeta _brainDumpParentIdMeta = const VerificationMeta(
    'brainDumpParentId',
  );
  @override
  late final GeneratedColumn<String> brainDumpParentId = GeneratedColumn<String>(
    'brain_dump_parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE SET NULL',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> contextStamp =
      GeneratedColumn<String>(
        'context_stamp',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($CardsTable.$convertercontextStamp);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> derived =
      GeneratedColumn<String>(
        'derived',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($CardsTable.$converterderived);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    lastInteractedAt,
    isPinned,
    expiresAt,
    digestionStatus,
    digestionMode,
    headline,
    summary,
    modalities,
    brainDumpParentId,
    contextStamp,
    derived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards';
  @override
  VerificationContext validateIntegrity(Insertable<CardRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('digestion_status')) {
      context.handle(
        _digestionStatusMeta,
        digestionStatus.isAcceptableOrUnknown(data['digestion_status']!, _digestionStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_digestionStatusMeta);
    }
    if (data.containsKey('digestion_mode')) {
      context.handle(
        _digestionModeMeta,
        digestionMode.isAcceptableOrUnknown(data['digestion_mode']!, _digestionModeMeta),
      );
    } else if (isInserting) {
      context.missing(_digestionModeMeta);
    }
    if (data.containsKey('headline')) {
      context.handle(
        _headlineMeta,
        headline.isAcceptableOrUnknown(data['headline']!, _headlineMeta),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(_summaryMeta, summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta));
    }
    if (data.containsKey('brain_dump_parent_id')) {
      context.handle(
        _brainDumpParentIdMeta,
        brainDumpParentId.isAcceptableOrUnknown(
          data['brain_dump_parent_id']!,
          _brainDumpParentIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      createdAt: $CardsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      ),
      lastInteractedAt: $CardsTable.$converterlastInteractedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_interacted_at'],
        )!,
      ),
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      expiresAt: $CardsTable.$converterexpiresAtn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}expires_at']),
      ),
      digestionStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}digestion_status'],
      )!,
      digestionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}digestion_mode'],
      )!,
      headline: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}headline'],
      ),
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      ),
      modalities: $CardsTable.$convertermodalities.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}modalities'],
        )!,
      ),
      brainDumpParentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brain_dump_parent_id'],
      ),
      contextStamp: $CardsTable.$convertercontextStamp.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}context_stamp'],
        )!,
      ),
      derived: $CardsTable.$converterderived.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}derived'])!,
      ),
    );
  }

  @override
  $CardsTable createAlias(String alias) {
    return $CardsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt = const UtcMicrosConverter();
  static TypeConverter<DateTime, int> $converterlastInteractedAt = const UtcMicrosConverter();
  static TypeConverter<DateTime, int> $converterexpiresAt = const UtcMicrosConverter();
  static TypeConverter<DateTime?, int?> $converterexpiresAtn = NullAwareTypeConverter.wrap(
    $converterexpiresAt,
  );
  static TypeConverter<List<String>, String> $convertermodalities = const StringListConverter();
  static TypeConverter<Map<String, Object?>, String> $convertercontextStamp =
      const JsonMapConverter();
  static TypeConverter<Map<String, Object?>, String> $converterderived = const JsonMapConverter();
}

class CardRow extends DataClass implements Insertable<CardRow> {
  final String id;
  final DateTime createdAt;
  final DateTime lastInteractedAt;
  final bool isPinned;

  /// Smart Expiry. NULL = permanent; such a row can never be deleted (GR-03).
  final DateTime? expiresAt;
  final String digestionStatus;
  final String digestionMode;
  final String? headline;
  final String? summary;
  final List<String> modalities;
  final String? brainDumpParentId;
  final Map<String, Object?> contextStamp;

  /// Remaining derived fields (transcript, OCR, palette, table, links, mood, tags,
  /// entities, audio slice, user edits, digestion details) as one JSON object.
  final Map<String, Object?> derived;
  const CardRow({
    required this.id,
    required this.createdAt,
    required this.lastInteractedAt,
    required this.isPinned,
    this.expiresAt,
    required this.digestionStatus,
    required this.digestionMode,
    this.headline,
    this.summary,
    required this.modalities,
    this.brainDumpParentId,
    required this.contextStamp,
    required this.derived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>($CardsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['last_interacted_at'] = Variable<int>(
        $CardsTable.$converterlastInteractedAt.toSql(lastInteractedAt),
      );
    }
    map['is_pinned'] = Variable<bool>(isPinned);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<int>($CardsTable.$converterexpiresAtn.toSql(expiresAt));
    }
    map['digestion_status'] = Variable<String>(digestionStatus);
    map['digestion_mode'] = Variable<String>(digestionMode);
    if (!nullToAbsent || headline != null) {
      map['headline'] = Variable<String>(headline);
    }
    if (!nullToAbsent || summary != null) {
      map['summary'] = Variable<String>(summary);
    }
    {
      map['modalities'] = Variable<String>($CardsTable.$convertermodalities.toSql(modalities));
    }
    if (!nullToAbsent || brainDumpParentId != null) {
      map['brain_dump_parent_id'] = Variable<String>(brainDumpParentId);
    }
    {
      map['context_stamp'] = Variable<String>(
        $CardsTable.$convertercontextStamp.toSql(contextStamp),
      );
    }
    {
      map['derived'] = Variable<String>($CardsTable.$converterderived.toSql(derived));
    }
    return map;
  }

  CardsCompanion toCompanion(bool nullToAbsent) {
    return CardsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      lastInteractedAt: Value(lastInteractedAt),
      isPinned: Value(isPinned),
      expiresAt: expiresAt == null && nullToAbsent ? const Value.absent() : Value(expiresAt),
      digestionStatus: Value(digestionStatus),
      digestionMode: Value(digestionMode),
      headline: headline == null && nullToAbsent ? const Value.absent() : Value(headline),
      summary: summary == null && nullToAbsent ? const Value.absent() : Value(summary),
      modalities: Value(modalities),
      brainDumpParentId: brainDumpParentId == null && nullToAbsent
          ? const Value.absent()
          : Value(brainDumpParentId),
      contextStamp: Value(contextStamp),
      derived: Value(derived),
    );
  }

  factory CardRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastInteractedAt: serializer.fromJson<DateTime>(json['lastInteractedAt']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      expiresAt: serializer.fromJson<DateTime?>(json['expiresAt']),
      digestionStatus: serializer.fromJson<String>(json['digestionStatus']),
      digestionMode: serializer.fromJson<String>(json['digestionMode']),
      headline: serializer.fromJson<String?>(json['headline']),
      summary: serializer.fromJson<String?>(json['summary']),
      modalities: serializer.fromJson<List<String>>(json['modalities']),
      brainDumpParentId: serializer.fromJson<String?>(json['brainDumpParentId']),
      contextStamp: serializer.fromJson<Map<String, Object?>>(json['contextStamp']),
      derived: serializer.fromJson<Map<String, Object?>>(json['derived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastInteractedAt': serializer.toJson<DateTime>(lastInteractedAt),
      'isPinned': serializer.toJson<bool>(isPinned),
      'expiresAt': serializer.toJson<DateTime?>(expiresAt),
      'digestionStatus': serializer.toJson<String>(digestionStatus),
      'digestionMode': serializer.toJson<String>(digestionMode),
      'headline': serializer.toJson<String?>(headline),
      'summary': serializer.toJson<String?>(summary),
      'modalities': serializer.toJson<List<String>>(modalities),
      'brainDumpParentId': serializer.toJson<String?>(brainDumpParentId),
      'contextStamp': serializer.toJson<Map<String, Object?>>(contextStamp),
      'derived': serializer.toJson<Map<String, Object?>>(derived),
    };
  }

  CardRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? lastInteractedAt,
    bool? isPinned,
    Value<DateTime?> expiresAt = const Value.absent(),
    String? digestionStatus,
    String? digestionMode,
    Value<String?> headline = const Value.absent(),
    Value<String?> summary = const Value.absent(),
    List<String>? modalities,
    Value<String?> brainDumpParentId = const Value.absent(),
    Map<String, Object?>? contextStamp,
    Map<String, Object?>? derived,
  }) => CardRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    lastInteractedAt: lastInteractedAt ?? this.lastInteractedAt,
    isPinned: isPinned ?? this.isPinned,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    digestionStatus: digestionStatus ?? this.digestionStatus,
    digestionMode: digestionMode ?? this.digestionMode,
    headline: headline.present ? headline.value : this.headline,
    summary: summary.present ? summary.value : this.summary,
    modalities: modalities ?? this.modalities,
    brainDumpParentId: brainDumpParentId.present ? brainDumpParentId.value : this.brainDumpParentId,
    contextStamp: contextStamp ?? this.contextStamp,
    derived: derived ?? this.derived,
  );
  CardRow copyWithCompanion(CardsCompanion data) {
    return CardRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastInteractedAt: data.lastInteractedAt.present
          ? data.lastInteractedAt.value
          : this.lastInteractedAt,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      digestionStatus: data.digestionStatus.present
          ? data.digestionStatus.value
          : this.digestionStatus,
      digestionMode: data.digestionMode.present ? data.digestionMode.value : this.digestionMode,
      headline: data.headline.present ? data.headline.value : this.headline,
      summary: data.summary.present ? data.summary.value : this.summary,
      modalities: data.modalities.present ? data.modalities.value : this.modalities,
      brainDumpParentId: data.brainDumpParentId.present
          ? data.brainDumpParentId.value
          : this.brainDumpParentId,
      contextStamp: data.contextStamp.present ? data.contextStamp.value : this.contextStamp,
      derived: data.derived.present ? data.derived.value : this.derived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastInteractedAt: $lastInteractedAt, ')
          ..write('isPinned: $isPinned, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('digestionStatus: $digestionStatus, ')
          ..write('digestionMode: $digestionMode, ')
          ..write('headline: $headline, ')
          ..write('summary: $summary, ')
          ..write('modalities: $modalities, ')
          ..write('brainDumpParentId: $brainDumpParentId, ')
          ..write('contextStamp: $contextStamp, ')
          ..write('derived: $derived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    lastInteractedAt,
    isPinned,
    expiresAt,
    digestionStatus,
    digestionMode,
    headline,
    summary,
    modalities,
    brainDumpParentId,
    contextStamp,
    derived,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.lastInteractedAt == this.lastInteractedAt &&
          other.isPinned == this.isPinned &&
          other.expiresAt == this.expiresAt &&
          other.digestionStatus == this.digestionStatus &&
          other.digestionMode == this.digestionMode &&
          other.headline == this.headline &&
          other.summary == this.summary &&
          other.modalities == this.modalities &&
          other.brainDumpParentId == this.brainDumpParentId &&
          other.contextStamp == this.contextStamp &&
          other.derived == this.derived);
}

class CardsCompanion extends UpdateCompanion<CardRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> lastInteractedAt;
  final Value<bool> isPinned;
  final Value<DateTime?> expiresAt;
  final Value<String> digestionStatus;
  final Value<String> digestionMode;
  final Value<String?> headline;
  final Value<String?> summary;
  final Value<List<String>> modalities;
  final Value<String?> brainDumpParentId;
  final Value<Map<String, Object?>> contextStamp;
  final Value<Map<String, Object?>> derived;
  final Value<int> rowid;
  const CardsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastInteractedAt = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.digestionStatus = const Value.absent(),
    this.digestionMode = const Value.absent(),
    this.headline = const Value.absent(),
    this.summary = const Value.absent(),
    this.modalities = const Value.absent(),
    this.brainDumpParentId = const Value.absent(),
    this.contextStamp = const Value.absent(),
    this.derived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CardsCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime lastInteractedAt,
    this.isPinned = const Value.absent(),
    this.expiresAt = const Value.absent(),
    required String digestionStatus,
    required String digestionMode,
    this.headline = const Value.absent(),
    this.summary = const Value.absent(),
    required List<String> modalities,
    this.brainDumpParentId = const Value.absent(),
    required Map<String, Object?> contextStamp,
    required Map<String, Object?> derived,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       lastInteractedAt = Value(lastInteractedAt),
       digestionStatus = Value(digestionStatus),
       digestionMode = Value(digestionMode),
       modalities = Value(modalities),
       contextStamp = Value(contextStamp),
       derived = Value(derived);
  static Insertable<CardRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? lastInteractedAt,
    Expression<bool>? isPinned,
    Expression<int>? expiresAt,
    Expression<String>? digestionStatus,
    Expression<String>? digestionMode,
    Expression<String>? headline,
    Expression<String>? summary,
    Expression<String>? modalities,
    Expression<String>? brainDumpParentId,
    Expression<String>? contextStamp,
    Expression<String>? derived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (lastInteractedAt != null) 'last_interacted_at': lastInteractedAt,
      if (isPinned != null) 'is_pinned': isPinned,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (digestionStatus != null) 'digestion_status': digestionStatus,
      if (digestionMode != null) 'digestion_mode': digestionMode,
      if (headline != null) 'headline': headline,
      if (summary != null) 'summary': summary,
      if (modalities != null) 'modalities': modalities,
      if (brainDumpParentId != null) 'brain_dump_parent_id': brainDumpParentId,
      if (contextStamp != null) 'context_stamp': contextStamp,
      if (derived != null) 'derived': derived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CardsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? lastInteractedAt,
    Value<bool>? isPinned,
    Value<DateTime?>? expiresAt,
    Value<String>? digestionStatus,
    Value<String>? digestionMode,
    Value<String?>? headline,
    Value<String?>? summary,
    Value<List<String>>? modalities,
    Value<String?>? brainDumpParentId,
    Value<Map<String, Object?>>? contextStamp,
    Value<Map<String, Object?>>? derived,
    Value<int>? rowid,
  }) {
    return CardsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      lastInteractedAt: lastInteractedAt ?? this.lastInteractedAt,
      isPinned: isPinned ?? this.isPinned,
      expiresAt: expiresAt ?? this.expiresAt,
      digestionStatus: digestionStatus ?? this.digestionStatus,
      digestionMode: digestionMode ?? this.digestionMode,
      headline: headline ?? this.headline,
      summary: summary ?? this.summary,
      modalities: modalities ?? this.modalities,
      brainDumpParentId: brainDumpParentId ?? this.brainDumpParentId,
      contextStamp: contextStamp ?? this.contextStamp,
      derived: derived ?? this.derived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>($CardsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (lastInteractedAt.present) {
      map['last_interacted_at'] = Variable<int>(
        $CardsTable.$converterlastInteractedAt.toSql(lastInteractedAt.value),
      );
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<int>($CardsTable.$converterexpiresAtn.toSql(expiresAt.value));
    }
    if (digestionStatus.present) {
      map['digestion_status'] = Variable<String>(digestionStatus.value);
    }
    if (digestionMode.present) {
      map['digestion_mode'] = Variable<String>(digestionMode.value);
    }
    if (headline.present) {
      map['headline'] = Variable<String>(headline.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (modalities.present) {
      map['modalities'] = Variable<String>(
        $CardsTable.$convertermodalities.toSql(modalities.value),
      );
    }
    if (brainDumpParentId.present) {
      map['brain_dump_parent_id'] = Variable<String>(brainDumpParentId.value);
    }
    if (contextStamp.present) {
      map['context_stamp'] = Variable<String>(
        $CardsTable.$convertercontextStamp.toSql(contextStamp.value),
      );
    }
    if (derived.present) {
      map['derived'] = Variable<String>($CardsTable.$converterderived.toSql(derived.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastInteractedAt: $lastInteractedAt, ')
          ..write('isPinned: $isPinned, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('digestionStatus: $digestionStatus, ')
          ..write('digestionMode: $digestionMode, ')
          ..write('headline: $headline, ')
          ..write('summary: $summary, ')
          ..write('modalities: $modalities, ')
          ..write('brainDumpParentId: $brainDumpParentId, ')
          ..write('contextStamp: $contextStamp, ')
          ..write('derived: $derived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaTable extends Media with TableInfo<$MediaTable, MediaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _byteLengthMeta = const VerificationMeta('byteLength');
  @override
  late final GeneratedColumn<int> byteLength = GeneratedColumn<int>(
    'byte_length',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta('durationSec');
  @override
  late final GeneratedColumn<double> durationSec = GeneratedColumn<double>(
    'duration_sec',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($MediaTable.$convertercreatedAt);
  static const VerificationMeta _peaksMeta = const VerificationMeta('peaks');
  @override
  late final GeneratedColumn<Uint8List> peaks = GeneratedColumn<Uint8List>(
    'peaks',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mime,
    sha256,
    byteLength,
    bytes,
    path,
    width,
    height,
    durationSec,
    createdAt,
    peaks,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media';
  @override
  VerificationContext validateIntegrity(Insertable<MediaRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(_mimeMeta, mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta));
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(_sha256Meta, sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta));
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('byte_length')) {
      context.handle(
        _byteLengthMeta,
        byteLength.isAcceptableOrUnknown(data['byte_length']!, _byteLengthMeta),
      );
    } else if (isInserting) {
      context.missing(_byteLengthMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(_bytesMeta, bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta));
    }
    if (data.containsKey('path')) {
      context.handle(_pathMeta, path.isAcceptableOrUnknown(data['path']!, _pathMeta));
    }
    if (data.containsKey('width')) {
      context.handle(_widthMeta, width.isAcceptableOrUnknown(data['width']!, _widthMeta));
    }
    if (data.containsKey('height')) {
      context.handle(_heightMeta, height.isAcceptableOrUnknown(data['height']!, _heightMeta));
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(data['duration_sec']!, _durationSecMeta),
      );
    }
    if (data.containsKey('peaks')) {
      context.handle(_peaksMeta, peaks.isAcceptableOrUnknown(data['peaks']!, _peaksMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      mime: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mime'])!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      byteLength: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}byte_length'],
      )!,
      bytes: attachedDatabase.typeMapping.read(DriftSqlType.blob, data['${effectivePrefix}bytes']),
      path: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}path']),
      width: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}width']),
      height: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}height']),
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_sec'],
      ),
      createdAt: $MediaTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      ),
      peaks: attachedDatabase.typeMapping.read(DriftSqlType.blob, data['${effectivePrefix}peaks']),
    );
  }

  @override
  $MediaTable createAlias(String alias) {
    return $MediaTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt = const UtcMicrosConverter();
}

class MediaRow extends DataClass implements Insertable<MediaRow> {
  final String id;
  final String mime;
  final String sha256;
  final int byteLength;
  final Uint8List? bytes;
  final String? path;
  final int? width;
  final int? height;
  final double? durationSec;
  final DateTime createdAt;

  /// Schema v3 (spec 03 task 3.1): the loudness envelope of an audio file, about 400 bytes
  /// (0 to 255, loudest = 255) drawn as the EVP waveform. It belongs to the recording, not
  /// to a card, so a Brain Dump master and its children share it. NULL until computed.
  final Uint8List? peaks;
  const MediaRow({
    required this.id,
    required this.mime,
    required this.sha256,
    required this.byteLength,
    this.bytes,
    this.path,
    this.width,
    this.height,
    this.durationSec,
    required this.createdAt,
    this.peaks,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['mime'] = Variable<String>(mime);
    map['sha256'] = Variable<String>(sha256);
    map['byte_length'] = Variable<int>(byteLength);
    if (!nullToAbsent || bytes != null) {
      map['bytes'] = Variable<Uint8List>(bytes);
    }
    if (!nullToAbsent || path != null) {
      map['path'] = Variable<String>(path);
    }
    if (!nullToAbsent || width != null) {
      map['width'] = Variable<int>(width);
    }
    if (!nullToAbsent || height != null) {
      map['height'] = Variable<int>(height);
    }
    if (!nullToAbsent || durationSec != null) {
      map['duration_sec'] = Variable<double>(durationSec);
    }
    {
      map['created_at'] = Variable<int>($MediaTable.$convertercreatedAt.toSql(createdAt));
    }
    if (!nullToAbsent || peaks != null) {
      map['peaks'] = Variable<Uint8List>(peaks);
    }
    return map;
  }

  MediaCompanion toCompanion(bool nullToAbsent) {
    return MediaCompanion(
      id: Value(id),
      mime: Value(mime),
      sha256: Value(sha256),
      byteLength: Value(byteLength),
      bytes: bytes == null && nullToAbsent ? const Value.absent() : Value(bytes),
      path: path == null && nullToAbsent ? const Value.absent() : Value(path),
      width: width == null && nullToAbsent ? const Value.absent() : Value(width),
      height: height == null && nullToAbsent ? const Value.absent() : Value(height),
      durationSec: durationSec == null && nullToAbsent ? const Value.absent() : Value(durationSec),
      createdAt: Value(createdAt),
      peaks: peaks == null && nullToAbsent ? const Value.absent() : Value(peaks),
    );
  }

  factory MediaRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaRow(
      id: serializer.fromJson<String>(json['id']),
      mime: serializer.fromJson<String>(json['mime']),
      sha256: serializer.fromJson<String>(json['sha256']),
      byteLength: serializer.fromJson<int>(json['byteLength']),
      bytes: serializer.fromJson<Uint8List?>(json['bytes']),
      path: serializer.fromJson<String?>(json['path']),
      width: serializer.fromJson<int?>(json['width']),
      height: serializer.fromJson<int?>(json['height']),
      durationSec: serializer.fromJson<double?>(json['durationSec']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      peaks: serializer.fromJson<Uint8List?>(json['peaks']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'mime': serializer.toJson<String>(mime),
      'sha256': serializer.toJson<String>(sha256),
      'byteLength': serializer.toJson<int>(byteLength),
      'bytes': serializer.toJson<Uint8List?>(bytes),
      'path': serializer.toJson<String?>(path),
      'width': serializer.toJson<int?>(width),
      'height': serializer.toJson<int?>(height),
      'durationSec': serializer.toJson<double?>(durationSec),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'peaks': serializer.toJson<Uint8List?>(peaks),
    };
  }

  MediaRow copyWith({
    String? id,
    String? mime,
    String? sha256,
    int? byteLength,
    Value<Uint8List?> bytes = const Value.absent(),
    Value<String?> path = const Value.absent(),
    Value<int?> width = const Value.absent(),
    Value<int?> height = const Value.absent(),
    Value<double?> durationSec = const Value.absent(),
    DateTime? createdAt,
    Value<Uint8List?> peaks = const Value.absent(),
  }) => MediaRow(
    id: id ?? this.id,
    mime: mime ?? this.mime,
    sha256: sha256 ?? this.sha256,
    byteLength: byteLength ?? this.byteLength,
    bytes: bytes.present ? bytes.value : this.bytes,
    path: path.present ? path.value : this.path,
    width: width.present ? width.value : this.width,
    height: height.present ? height.value : this.height,
    durationSec: durationSec.present ? durationSec.value : this.durationSec,
    createdAt: createdAt ?? this.createdAt,
    peaks: peaks.present ? peaks.value : this.peaks,
  );
  MediaRow copyWithCompanion(MediaCompanion data) {
    return MediaRow(
      id: data.id.present ? data.id.value : this.id,
      mime: data.mime.present ? data.mime.value : this.mime,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      byteLength: data.byteLength.present ? data.byteLength.value : this.byteLength,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      path: data.path.present ? data.path.value : this.path,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      durationSec: data.durationSec.present ? data.durationSec.value : this.durationSec,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      peaks: data.peaks.present ? data.peaks.value : this.peaks,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaRow(')
          ..write('id: $id, ')
          ..write('mime: $mime, ')
          ..write('sha256: $sha256, ')
          ..write('byteLength: $byteLength, ')
          ..write('bytes: $bytes, ')
          ..write('path: $path, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationSec: $durationSec, ')
          ..write('createdAt: $createdAt, ')
          ..write('peaks: $peaks')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mime,
    sha256,
    byteLength,
    $driftBlobEquality.hash(bytes),
    path,
    width,
    height,
    durationSec,
    createdAt,
    $driftBlobEquality.hash(peaks),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaRow &&
          other.id == this.id &&
          other.mime == this.mime &&
          other.sha256 == this.sha256 &&
          other.byteLength == this.byteLength &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.path == this.path &&
          other.width == this.width &&
          other.height == this.height &&
          other.durationSec == this.durationSec &&
          other.createdAt == this.createdAt &&
          $driftBlobEquality.equals(other.peaks, this.peaks));
}

class MediaCompanion extends UpdateCompanion<MediaRow> {
  final Value<String> id;
  final Value<String> mime;
  final Value<String> sha256;
  final Value<int> byteLength;
  final Value<Uint8List?> bytes;
  final Value<String?> path;
  final Value<int?> width;
  final Value<int?> height;
  final Value<double?> durationSec;
  final Value<DateTime> createdAt;
  final Value<Uint8List?> peaks;
  final Value<int> rowid;
  const MediaCompanion({
    this.id = const Value.absent(),
    this.mime = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.byteLength = const Value.absent(),
    this.bytes = const Value.absent(),
    this.path = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.peaks = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaCompanion.insert({
    required String id,
    required String mime,
    required String sha256,
    required int byteLength,
    this.bytes = const Value.absent(),
    this.path = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.durationSec = const Value.absent(),
    required DateTime createdAt,
    this.peaks = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       mime = Value(mime),
       sha256 = Value(sha256),
       byteLength = Value(byteLength),
       createdAt = Value(createdAt);
  static Insertable<MediaRow> custom({
    Expression<String>? id,
    Expression<String>? mime,
    Expression<String>? sha256,
    Expression<int>? byteLength,
    Expression<Uint8List>? bytes,
    Expression<String>? path,
    Expression<int>? width,
    Expression<int>? height,
    Expression<double>? durationSec,
    Expression<int>? createdAt,
    Expression<Uint8List>? peaks,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mime != null) 'mime': mime,
      if (sha256 != null) 'sha256': sha256,
      if (byteLength != null) 'byte_length': byteLength,
      if (bytes != null) 'bytes': bytes,
      if (path != null) 'path': path,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (durationSec != null) 'duration_sec': durationSec,
      if (createdAt != null) 'created_at': createdAt,
      if (peaks != null) 'peaks': peaks,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaCompanion copyWith({
    Value<String>? id,
    Value<String>? mime,
    Value<String>? sha256,
    Value<int>? byteLength,
    Value<Uint8List?>? bytes,
    Value<String?>? path,
    Value<int?>? width,
    Value<int?>? height,
    Value<double?>? durationSec,
    Value<DateTime>? createdAt,
    Value<Uint8List?>? peaks,
    Value<int>? rowid,
  }) {
    return MediaCompanion(
      id: id ?? this.id,
      mime: mime ?? this.mime,
      sha256: sha256 ?? this.sha256,
      byteLength: byteLength ?? this.byteLength,
      bytes: bytes ?? this.bytes,
      path: path ?? this.path,
      width: width ?? this.width,
      height: height ?? this.height,
      durationSec: durationSec ?? this.durationSec,
      createdAt: createdAt ?? this.createdAt,
      peaks: peaks ?? this.peaks,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (byteLength.present) {
      map['byte_length'] = Variable<int>(byteLength.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<double>(durationSec.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>($MediaTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (peaks.present) {
      map['peaks'] = Variable<Uint8List>(peaks.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaCompanion(')
          ..write('id: $id, ')
          ..write('mime: $mime, ')
          ..write('sha256: $sha256, ')
          ..write('byteLength: $byteLength, ')
          ..write('bytes: $bytes, ')
          ..write('path: $path, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('durationSec: $durationSec, ')
          ..write('createdAt: $createdAt, ')
          ..write('peaks: $peaks, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RawInputsTable extends RawInputs with TableInfo<$RawInputsTable, RawInputRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawInputsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ordMeta = const VerificationMeta('ord');
  @override
  late final GeneratedColumn<int> ord = GeneratedColumn<int>(
    'ord',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta('mediaId');
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES media (id)'),
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  @override
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta('durationSec');
  @override
  late final GeneratedColumn<double> durationSec = GeneratedColumn<double>(
    'duration_sec',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta('sourceUrl');
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta('fileName');
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    kind,
    ord,
    body,
    mediaId,
    mime,
    durationSec,
    sourceUrl,
    fileName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_inputs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawInputRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(_cardIdMeta, cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta));
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('ord')) {
      context.handle(_ordMeta, ord.isAcceptableOrUnknown(data['ord']!, _ordMeta));
    } else if (isInserting) {
      context.missing(_ordMeta);
    }
    if (data.containsKey('body')) {
      context.handle(_bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    }
    if (data.containsKey('media_id')) {
      context.handle(_mediaIdMeta, mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta));
    }
    if (data.containsKey('mime')) {
      context.handle(_mimeMeta, mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta));
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(data['duration_sec']!, _durationSecMeta),
      );
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawInputRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawInputRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ord: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ord'])!,
      body: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}body']),
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      ),
      mime: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mime']),
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}duration_sec'],
      ),
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      ),
    );
  }

  @override
  $RawInputsTable createAlias(String alias) {
    return $RawInputsTable(attachedDatabase, alias);
  }
}

class RawInputRow extends DataClass implements Insertable<RawInputRow> {
  final String id;
  final String cardId;
  final String kind;
  final int ord;
  final String? body;
  final String? mediaId;
  final String? mime;
  final double? durationSec;
  final String? sourceUrl;
  final String? fileName;
  const RawInputRow({
    required this.id,
    required this.cardId,
    required this.kind,
    required this.ord,
    this.body,
    this.mediaId,
    this.mime,
    this.durationSec,
    this.sourceUrl,
    this.fileName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['card_id'] = Variable<String>(cardId);
    map['kind'] = Variable<String>(kind);
    map['ord'] = Variable<int>(ord);
    if (!nullToAbsent || body != null) {
      map['body'] = Variable<String>(body);
    }
    if (!nullToAbsent || mediaId != null) {
      map['media_id'] = Variable<String>(mediaId);
    }
    if (!nullToAbsent || mime != null) {
      map['mime'] = Variable<String>(mime);
    }
    if (!nullToAbsent || durationSec != null) {
      map['duration_sec'] = Variable<double>(durationSec);
    }
    if (!nullToAbsent || sourceUrl != null) {
      map['source_url'] = Variable<String>(sourceUrl);
    }
    if (!nullToAbsent || fileName != null) {
      map['file_name'] = Variable<String>(fileName);
    }
    return map;
  }

  RawInputsCompanion toCompanion(bool nullToAbsent) {
    return RawInputsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      kind: Value(kind),
      ord: Value(ord),
      body: body == null && nullToAbsent ? const Value.absent() : Value(body),
      mediaId: mediaId == null && nullToAbsent ? const Value.absent() : Value(mediaId),
      mime: mime == null && nullToAbsent ? const Value.absent() : Value(mime),
      durationSec: durationSec == null && nullToAbsent ? const Value.absent() : Value(durationSec),
      sourceUrl: sourceUrl == null && nullToAbsent ? const Value.absent() : Value(sourceUrl),
      fileName: fileName == null && nullToAbsent ? const Value.absent() : Value(fileName),
    );
  }

  factory RawInputRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawInputRow(
      id: serializer.fromJson<String>(json['id']),
      cardId: serializer.fromJson<String>(json['cardId']),
      kind: serializer.fromJson<String>(json['kind']),
      ord: serializer.fromJson<int>(json['ord']),
      body: serializer.fromJson<String?>(json['body']),
      mediaId: serializer.fromJson<String?>(json['mediaId']),
      mime: serializer.fromJson<String?>(json['mime']),
      durationSec: serializer.fromJson<double?>(json['durationSec']),
      sourceUrl: serializer.fromJson<String?>(json['sourceUrl']),
      fileName: serializer.fromJson<String?>(json['fileName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cardId': serializer.toJson<String>(cardId),
      'kind': serializer.toJson<String>(kind),
      'ord': serializer.toJson<int>(ord),
      'body': serializer.toJson<String?>(body),
      'mediaId': serializer.toJson<String?>(mediaId),
      'mime': serializer.toJson<String?>(mime),
      'durationSec': serializer.toJson<double?>(durationSec),
      'sourceUrl': serializer.toJson<String?>(sourceUrl),
      'fileName': serializer.toJson<String?>(fileName),
    };
  }

  RawInputRow copyWith({
    String? id,
    String? cardId,
    String? kind,
    int? ord,
    Value<String?> body = const Value.absent(),
    Value<String?> mediaId = const Value.absent(),
    Value<String?> mime = const Value.absent(),
    Value<double?> durationSec = const Value.absent(),
    Value<String?> sourceUrl = const Value.absent(),
    Value<String?> fileName = const Value.absent(),
  }) => RawInputRow(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    kind: kind ?? this.kind,
    ord: ord ?? this.ord,
    body: body.present ? body.value : this.body,
    mediaId: mediaId.present ? mediaId.value : this.mediaId,
    mime: mime.present ? mime.value : this.mime,
    durationSec: durationSec.present ? durationSec.value : this.durationSec,
    sourceUrl: sourceUrl.present ? sourceUrl.value : this.sourceUrl,
    fileName: fileName.present ? fileName.value : this.fileName,
  );
  RawInputRow copyWithCompanion(RawInputsCompanion data) {
    return RawInputRow(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      kind: data.kind.present ? data.kind.value : this.kind,
      ord: data.ord.present ? data.ord.value : this.ord,
      body: data.body.present ? data.body.value : this.body,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      mime: data.mime.present ? data.mime.value : this.mime,
      durationSec: data.durationSec.present ? data.durationSec.value : this.durationSec,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawInputRow(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('kind: $kind, ')
          ..write('ord: $ord, ')
          ..write('body: $body, ')
          ..write('mediaId: $mediaId, ')
          ..write('mime: $mime, ')
          ..write('durationSec: $durationSec, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('fileName: $fileName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, cardId, kind, ord, body, mediaId, mime, durationSec, sourceUrl, fileName);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawInputRow &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.kind == this.kind &&
          other.ord == this.ord &&
          other.body == this.body &&
          other.mediaId == this.mediaId &&
          other.mime == this.mime &&
          other.durationSec == this.durationSec &&
          other.sourceUrl == this.sourceUrl &&
          other.fileName == this.fileName);
}

class RawInputsCompanion extends UpdateCompanion<RawInputRow> {
  final Value<String> id;
  final Value<String> cardId;
  final Value<String> kind;
  final Value<int> ord;
  final Value<String?> body;
  final Value<String?> mediaId;
  final Value<String?> mime;
  final Value<double?> durationSec;
  final Value<String?> sourceUrl;
  final Value<String?> fileName;
  final Value<int> rowid;
  const RawInputsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.kind = const Value.absent(),
    this.ord = const Value.absent(),
    this.body = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.mime = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.fileName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RawInputsCompanion.insert({
    required String id,
    required String cardId,
    required String kind,
    required int ord,
    this.body = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.mime = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.fileName = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cardId = Value(cardId),
       kind = Value(kind),
       ord = Value(ord);
  static Insertable<RawInputRow> custom({
    Expression<String>? id,
    Expression<String>? cardId,
    Expression<String>? kind,
    Expression<int>? ord,
    Expression<String>? body,
    Expression<String>? mediaId,
    Expression<String>? mime,
    Expression<double>? durationSec,
    Expression<String>? sourceUrl,
    Expression<String>? fileName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (kind != null) 'kind': kind,
      if (ord != null) 'ord': ord,
      if (body != null) 'body': body,
      if (mediaId != null) 'media_id': mediaId,
      if (mime != null) 'mime': mime,
      if (durationSec != null) 'duration_sec': durationSec,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (fileName != null) 'file_name': fileName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RawInputsCompanion copyWith({
    Value<String>? id,
    Value<String>? cardId,
    Value<String>? kind,
    Value<int>? ord,
    Value<String?>? body,
    Value<String?>? mediaId,
    Value<String?>? mime,
    Value<double?>? durationSec,
    Value<String?>? sourceUrl,
    Value<String?>? fileName,
    Value<int>? rowid,
  }) {
    return RawInputsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      kind: kind ?? this.kind,
      ord: ord ?? this.ord,
      body: body ?? this.body,
      mediaId: mediaId ?? this.mediaId,
      mime: mime ?? this.mime,
      durationSec: durationSec ?? this.durationSec,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      fileName: fileName ?? this.fileName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ord.present) {
      map['ord'] = Variable<int>(ord.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<double>(durationSec.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawInputsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('kind: $kind, ')
          ..write('ord: $ord, ')
          ..write('body: $body, ')
          ..write('mediaId: $mediaId, ')
          ..write('mime: $mime, ')
          ..write('durationSec: $durationSec, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('fileName: $fileName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActionItemsTable extends ActionItems with TableInfo<$ActionItemsTable, ActionItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceCardIdMeta = const VerificationMeta('sourceCardId');
  @override
  late final GeneratedColumn<String> sourceCardId = GeneratedColumn<String>(
    'source_card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contextSnippetMeta = const VerificationMeta('contextSnippet');
  @override
  late final GeneratedColumn<String> contextSnippet = GeneratedColumn<String>(
    'context_snippet',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> dueDate = GeneratedColumn<int>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($ActionItemsTable.$converterdueDaten);
  static const VerificationMeta _dueGranularityMeta = const VerificationMeta('dueGranularity');
  @override
  late final GeneratedColumn<String> dueGranularity = GeneratedColumn<String>(
    'due_granularity',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> snoozedUntil = GeneratedColumn<int>(
    'snoozed_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($ActionItemsTable.$convertersnoozedUntiln);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($ActionItemsTable.$convertercompletedAtn);
  static const VerificationMeta _isGoalMeta = const VerificationMeta('isGoal');
  @override
  late final GeneratedColumn<bool> isGoal = GeneratedColumn<bool>(
    'is_goal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_goal" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> appliedCommandIds =
      GeneratedColumn<String>(
        'applied_command_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($ActionItemsTable.$converterappliedCommandIds);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($ActionItemsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($ActionItemsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceCardId,
    title,
    contextSnippet,
    dueDate,
    dueGranularity,
    status,
    snoozedUntil,
    completedAt,
    isGoal,
    origin,
    appliedCommandIds,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'action_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_card_id')) {
      context.handle(
        _sourceCardIdMeta,
        sourceCardId.isAcceptableOrUnknown(data['source_card_id']!, _sourceCardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceCardIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('context_snippet')) {
      context.handle(
        _contextSnippetMeta,
        contextSnippet.isAcceptableOrUnknown(data['context_snippet']!, _contextSnippetMeta),
      );
    }
    if (data.containsKey('due_granularity')) {
      context.handle(
        _dueGranularityMeta,
        dueGranularity.isAcceptableOrUnknown(data['due_granularity']!, _dueGranularityMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('is_goal')) {
      context.handle(_isGoalMeta, isGoal.isAcceptableOrUnknown(data['is_goal']!, _isGoalMeta));
    }
    if (data.containsKey('origin')) {
      context.handle(_originMeta, origin.isAcceptableOrUnknown(data['origin']!, _originMeta));
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActionItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionItemRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sourceCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_card_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      contextSnippet: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_snippet'],
      )!,
      dueDate: $ActionItemsTable.$converterdueDaten.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}due_date']),
      ),
      dueGranularity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_granularity'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      snoozedUntil: $ActionItemsTable.$convertersnoozedUntiln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}snoozed_until'],
        ),
      ),
      completedAt: $ActionItemsTable.$convertercompletedAtn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}completed_at']),
      ),
      isGoal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_goal'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      appliedCommandIds: $ActionItemsTable.$converterappliedCommandIds.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}applied_command_ids'],
        )!,
      ),
      createdAt: $ActionItemsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      ),
      updatedAt: $ActionItemsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      ),
    );
  }

  @override
  $ActionItemsTable createAlias(String alias) {
    return $ActionItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterdueDate = const UtcMicrosConverter();
  static TypeConverter<DateTime?, int?> $converterdueDaten = NullAwareTypeConverter.wrap(
    $converterdueDate,
  );
  static TypeConverter<DateTime, int> $convertersnoozedUntil = const UtcMicrosConverter();
  static TypeConverter<DateTime?, int?> $convertersnoozedUntiln = NullAwareTypeConverter.wrap(
    $convertersnoozedUntil,
  );
  static TypeConverter<DateTime, int> $convertercompletedAt = const UtcMicrosConverter();
  static TypeConverter<DateTime?, int?> $convertercompletedAtn = NullAwareTypeConverter.wrap(
    $convertercompletedAt,
  );
  static TypeConverter<List<String>, String> $converterappliedCommandIds =
      const StringListConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt = const UtcMicrosConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt = const UtcMicrosConverter();
}

class ActionItemRow extends DataClass implements Insertable<ActionItemRow> {
  final String id;
  final String sourceCardId;
  final String title;
  final String contextSnippet;
  final DateTime? dueDate;
  final String? dueGranularity;
  final String status;
  final DateTime? snoozedUntil;
  final DateTime? completedAt;
  final bool isGoal;
  final String origin;
  final List<String> appliedCommandIds;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ActionItemRow({
    required this.id,
    required this.sourceCardId,
    required this.title,
    required this.contextSnippet,
    this.dueDate,
    this.dueGranularity,
    required this.status,
    this.snoozedUntil,
    this.completedAt,
    required this.isGoal,
    required this.origin,
    required this.appliedCommandIds,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_card_id'] = Variable<String>(sourceCardId);
    map['title'] = Variable<String>(title);
    map['context_snippet'] = Variable<String>(contextSnippet);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<int>($ActionItemsTable.$converterdueDaten.toSql(dueDate));
    }
    if (!nullToAbsent || dueGranularity != null) {
      map['due_granularity'] = Variable<String>(dueGranularity);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || snoozedUntil != null) {
      map['snoozed_until'] = Variable<int>(
        $ActionItemsTable.$convertersnoozedUntiln.toSql(snoozedUntil),
      );
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(
        $ActionItemsTable.$convertercompletedAtn.toSql(completedAt),
      );
    }
    map['is_goal'] = Variable<bool>(isGoal);
    map['origin'] = Variable<String>(origin);
    {
      map['applied_command_ids'] = Variable<String>(
        $ActionItemsTable.$converterappliedCommandIds.toSql(appliedCommandIds),
      );
    }
    {
      map['created_at'] = Variable<int>($ActionItemsTable.$convertercreatedAt.toSql(createdAt));
    }
    {
      map['updated_at'] = Variable<int>($ActionItemsTable.$converterupdatedAt.toSql(updatedAt));
    }
    return map;
  }

  ActionItemsCompanion toCompanion(bool nullToAbsent) {
    return ActionItemsCompanion(
      id: Value(id),
      sourceCardId: Value(sourceCardId),
      title: Value(title),
      contextSnippet: Value(contextSnippet),
      dueDate: dueDate == null && nullToAbsent ? const Value.absent() : Value(dueDate),
      dueGranularity: dueGranularity == null && nullToAbsent
          ? const Value.absent()
          : Value(dueGranularity),
      status: Value(status),
      snoozedUntil: snoozedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(snoozedUntil),
      completedAt: completedAt == null && nullToAbsent ? const Value.absent() : Value(completedAt),
      isGoal: Value(isGoal),
      origin: Value(origin),
      appliedCommandIds: Value(appliedCommandIds),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ActionItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionItemRow(
      id: serializer.fromJson<String>(json['id']),
      sourceCardId: serializer.fromJson<String>(json['sourceCardId']),
      title: serializer.fromJson<String>(json['title']),
      contextSnippet: serializer.fromJson<String>(json['contextSnippet']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      dueGranularity: serializer.fromJson<String?>(json['dueGranularity']),
      status: serializer.fromJson<String>(json['status']),
      snoozedUntil: serializer.fromJson<DateTime?>(json['snoozedUntil']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      isGoal: serializer.fromJson<bool>(json['isGoal']),
      origin: serializer.fromJson<String>(json['origin']),
      appliedCommandIds: serializer.fromJson<List<String>>(json['appliedCommandIds']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceCardId': serializer.toJson<String>(sourceCardId),
      'title': serializer.toJson<String>(title),
      'contextSnippet': serializer.toJson<String>(contextSnippet),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'dueGranularity': serializer.toJson<String?>(dueGranularity),
      'status': serializer.toJson<String>(status),
      'snoozedUntil': serializer.toJson<DateTime?>(snoozedUntil),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'isGoal': serializer.toJson<bool>(isGoal),
      'origin': serializer.toJson<String>(origin),
      'appliedCommandIds': serializer.toJson<List<String>>(appliedCommandIds),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ActionItemRow copyWith({
    String? id,
    String? sourceCardId,
    String? title,
    String? contextSnippet,
    Value<DateTime?> dueDate = const Value.absent(),
    Value<String?> dueGranularity = const Value.absent(),
    String? status,
    Value<DateTime?> snoozedUntil = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    bool? isGoal,
    String? origin,
    List<String>? appliedCommandIds,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ActionItemRow(
    id: id ?? this.id,
    sourceCardId: sourceCardId ?? this.sourceCardId,
    title: title ?? this.title,
    contextSnippet: contextSnippet ?? this.contextSnippet,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    dueGranularity: dueGranularity.present ? dueGranularity.value : this.dueGranularity,
    status: status ?? this.status,
    snoozedUntil: snoozedUntil.present ? snoozedUntil.value : this.snoozedUntil,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    isGoal: isGoal ?? this.isGoal,
    origin: origin ?? this.origin,
    appliedCommandIds: appliedCommandIds ?? this.appliedCommandIds,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ActionItemRow copyWithCompanion(ActionItemsCompanion data) {
    return ActionItemRow(
      id: data.id.present ? data.id.value : this.id,
      sourceCardId: data.sourceCardId.present ? data.sourceCardId.value : this.sourceCardId,
      title: data.title.present ? data.title.value : this.title,
      contextSnippet: data.contextSnippet.present ? data.contextSnippet.value : this.contextSnippet,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      dueGranularity: data.dueGranularity.present ? data.dueGranularity.value : this.dueGranularity,
      status: data.status.present ? data.status.value : this.status,
      snoozedUntil: data.snoozedUntil.present ? data.snoozedUntil.value : this.snoozedUntil,
      completedAt: data.completedAt.present ? data.completedAt.value : this.completedAt,
      isGoal: data.isGoal.present ? data.isGoal.value : this.isGoal,
      origin: data.origin.present ? data.origin.value : this.origin,
      appliedCommandIds: data.appliedCommandIds.present
          ? data.appliedCommandIds.value
          : this.appliedCommandIds,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionItemRow(')
          ..write('id: $id, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('title: $title, ')
          ..write('contextSnippet: $contextSnippet, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueGranularity: $dueGranularity, ')
          ..write('status: $status, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('completedAt: $completedAt, ')
          ..write('isGoal: $isGoal, ')
          ..write('origin: $origin, ')
          ..write('appliedCommandIds: $appliedCommandIds, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceCardId,
    title,
    contextSnippet,
    dueDate,
    dueGranularity,
    status,
    snoozedUntil,
    completedAt,
    isGoal,
    origin,
    appliedCommandIds,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionItemRow &&
          other.id == this.id &&
          other.sourceCardId == this.sourceCardId &&
          other.title == this.title &&
          other.contextSnippet == this.contextSnippet &&
          other.dueDate == this.dueDate &&
          other.dueGranularity == this.dueGranularity &&
          other.status == this.status &&
          other.snoozedUntil == this.snoozedUntil &&
          other.completedAt == this.completedAt &&
          other.isGoal == this.isGoal &&
          other.origin == this.origin &&
          other.appliedCommandIds == this.appliedCommandIds &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ActionItemsCompanion extends UpdateCompanion<ActionItemRow> {
  final Value<String> id;
  final Value<String> sourceCardId;
  final Value<String> title;
  final Value<String> contextSnippet;
  final Value<DateTime?> dueDate;
  final Value<String?> dueGranularity;
  final Value<String> status;
  final Value<DateTime?> snoozedUntil;
  final Value<DateTime?> completedAt;
  final Value<bool> isGoal;
  final Value<String> origin;
  final Value<List<String>> appliedCommandIds;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ActionItemsCompanion({
    this.id = const Value.absent(),
    this.sourceCardId = const Value.absent(),
    this.title = const Value.absent(),
    this.contextSnippet = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueGranularity = const Value.absent(),
    this.status = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.isGoal = const Value.absent(),
    this.origin = const Value.absent(),
    this.appliedCommandIds = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActionItemsCompanion.insert({
    required String id,
    required String sourceCardId,
    required String title,
    this.contextSnippet = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.dueGranularity = const Value.absent(),
    required String status,
    this.snoozedUntil = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.isGoal = const Value.absent(),
    required String origin,
    required List<String> appliedCommandIds,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceCardId = Value(sourceCardId),
       title = Value(title),
       status = Value(status),
       origin = Value(origin),
       appliedCommandIds = Value(appliedCommandIds),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ActionItemRow> custom({
    Expression<String>? id,
    Expression<String>? sourceCardId,
    Expression<String>? title,
    Expression<String>? contextSnippet,
    Expression<int>? dueDate,
    Expression<String>? dueGranularity,
    Expression<String>? status,
    Expression<int>? snoozedUntil,
    Expression<int>? completedAt,
    Expression<bool>? isGoal,
    Expression<String>? origin,
    Expression<String>? appliedCommandIds,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceCardId != null) 'source_card_id': sourceCardId,
      if (title != null) 'title': title,
      if (contextSnippet != null) 'context_snippet': contextSnippet,
      if (dueDate != null) 'due_date': dueDate,
      if (dueGranularity != null) 'due_granularity': dueGranularity,
      if (status != null) 'status': status,
      if (snoozedUntil != null) 'snoozed_until': snoozedUntil,
      if (completedAt != null) 'completed_at': completedAt,
      if (isGoal != null) 'is_goal': isGoal,
      if (origin != null) 'origin': origin,
      if (appliedCommandIds != null) 'applied_command_ids': appliedCommandIds,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActionItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? sourceCardId,
    Value<String>? title,
    Value<String>? contextSnippet,
    Value<DateTime?>? dueDate,
    Value<String?>? dueGranularity,
    Value<String>? status,
    Value<DateTime?>? snoozedUntil,
    Value<DateTime?>? completedAt,
    Value<bool>? isGoal,
    Value<String>? origin,
    Value<List<String>>? appliedCommandIds,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ActionItemsCompanion(
      id: id ?? this.id,
      sourceCardId: sourceCardId ?? this.sourceCardId,
      title: title ?? this.title,
      contextSnippet: contextSnippet ?? this.contextSnippet,
      dueDate: dueDate ?? this.dueDate,
      dueGranularity: dueGranularity ?? this.dueGranularity,
      status: status ?? this.status,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      completedAt: completedAt ?? this.completedAt,
      isGoal: isGoal ?? this.isGoal,
      origin: origin ?? this.origin,
      appliedCommandIds: appliedCommandIds ?? this.appliedCommandIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceCardId.present) {
      map['source_card_id'] = Variable<String>(sourceCardId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (contextSnippet.present) {
      map['context_snippet'] = Variable<String>(contextSnippet.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<int>($ActionItemsTable.$converterdueDaten.toSql(dueDate.value));
    }
    if (dueGranularity.present) {
      map['due_granularity'] = Variable<String>(dueGranularity.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (snoozedUntil.present) {
      map['snoozed_until'] = Variable<int>(
        $ActionItemsTable.$convertersnoozedUntiln.toSql(snoozedUntil.value),
      );
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(
        $ActionItemsTable.$convertercompletedAtn.toSql(completedAt.value),
      );
    }
    if (isGoal.present) {
      map['is_goal'] = Variable<bool>(isGoal.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (appliedCommandIds.present) {
      map['applied_command_ids'] = Variable<String>(
        $ActionItemsTable.$converterappliedCommandIds.toSql(appliedCommandIds.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ActionItemsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ActionItemsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActionItemsCompanion(')
          ..write('id: $id, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('title: $title, ')
          ..write('contextSnippet: $contextSnippet, ')
          ..write('dueDate: $dueDate, ')
          ..write('dueGranularity: $dueGranularity, ')
          ..write('status: $status, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('completedAt: $completedAt, ')
          ..write('isGoal: $isGoal, ')
          ..write('origin: $origin, ')
          ..write('appliedCommandIds: $appliedCommandIds, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationsTable extends Notifications
    with TableInfo<$NotificationsTable, NotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contextLineMeta = const VerificationMeta('contextLine');
  @override
  late final GeneratedColumn<String> contextLine = GeneratedColumn<String>(
    'context_line',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceCardIdMeta = const VerificationMeta('sourceCardId');
  @override
  late final GeneratedColumn<String> sourceCardId = GeneratedColumn<String>(
    'source_card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>?, String> relatedCardIds =
      GeneratedColumn<String>(
        'related_card_ids',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<String>?>($NotificationsTable.$converterrelatedCardIdsn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> scheduledFor = GeneratedColumn<int>(
    'scheduled_for',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($NotificationsTable.$converterscheduledFor);
  static const VerificationMeta _readMeta = const VerificationMeta('read');
  @override
  late final GeneratedColumn<bool> read = GeneratedColumn<bool>(
    'read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("read" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dedupeKeyMeta = const VerificationMeta('dedupeKey');
  @override
  late final GeneratedColumn<String> dedupeKey = GeneratedColumn<String>(
    'dedupe_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    title,
    contextLine,
    sourceCardId,
    relatedCardIds,
    scheduledFor,
    read,
    dedupeKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notifications';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('context_line')) {
      context.handle(
        _contextLineMeta,
        contextLine.isAcceptableOrUnknown(data['context_line']!, _contextLineMeta),
      );
    } else if (isInserting) {
      context.missing(_contextLineMeta);
    }
    if (data.containsKey('source_card_id')) {
      context.handle(
        _sourceCardIdMeta,
        sourceCardId.isAcceptableOrUnknown(data['source_card_id']!, _sourceCardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceCardIdMeta);
    }
    if (data.containsKey('read')) {
      context.handle(_readMeta, read.isAcceptableOrUnknown(data['read']!, _readMeta));
    }
    if (data.containsKey('dedupe_key')) {
      context.handle(
        _dedupeKeyMeta,
        dedupeKey.isAcceptableOrUnknown(data['dedupe_key']!, _dedupeKeyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      contextLine: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_line'],
      )!,
      sourceCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_card_id'],
      )!,
      relatedCardIds: $NotificationsTable.$converterrelatedCardIdsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}related_card_ids'],
        ),
      ),
      scheduledFor: $NotificationsTable.$converterscheduledFor.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}scheduled_for'],
        )!,
      ),
      read: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}read'])!,
      dedupeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dedupe_key'],
      ),
    );
  }

  @override
  $NotificationsTable createAlias(String alias) {
    return $NotificationsTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterrelatedCardIds = const StringListConverter();
  static TypeConverter<List<String>?, String?> $converterrelatedCardIdsn =
      NullAwareTypeConverter.wrap($converterrelatedCardIds);
  static TypeConverter<DateTime, int> $converterscheduledFor = const UtcMicrosConverter();
}

class NotificationRow extends DataClass implements Insertable<NotificationRow> {
  final String id;
  final String type;
  final String title;
  final String contextLine;
  final String sourceCardId;
  final List<String>? relatedCardIds;
  final DateTime scheduledFor;
  final bool read;
  final String? dedupeKey;
  const NotificationRow({
    required this.id,
    required this.type,
    required this.title,
    required this.contextLine,
    required this.sourceCardId,
    this.relatedCardIds,
    required this.scheduledFor,
    required this.read,
    this.dedupeKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['title'] = Variable<String>(title);
    map['context_line'] = Variable<String>(contextLine);
    map['source_card_id'] = Variable<String>(sourceCardId);
    if (!nullToAbsent || relatedCardIds != null) {
      map['related_card_ids'] = Variable<String>(
        $NotificationsTable.$converterrelatedCardIdsn.toSql(relatedCardIds),
      );
    }
    {
      map['scheduled_for'] = Variable<int>(
        $NotificationsTable.$converterscheduledFor.toSql(scheduledFor),
      );
    }
    map['read'] = Variable<bool>(read);
    if (!nullToAbsent || dedupeKey != null) {
      map['dedupe_key'] = Variable<String>(dedupeKey);
    }
    return map;
  }

  NotificationsCompanion toCompanion(bool nullToAbsent) {
    return NotificationsCompanion(
      id: Value(id),
      type: Value(type),
      title: Value(title),
      contextLine: Value(contextLine),
      sourceCardId: Value(sourceCardId),
      relatedCardIds: relatedCardIds == null && nullToAbsent
          ? const Value.absent()
          : Value(relatedCardIds),
      scheduledFor: Value(scheduledFor),
      read: Value(read),
      dedupeKey: dedupeKey == null && nullToAbsent ? const Value.absent() : Value(dedupeKey),
    );
  }

  factory NotificationRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationRow(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      title: serializer.fromJson<String>(json['title']),
      contextLine: serializer.fromJson<String>(json['contextLine']),
      sourceCardId: serializer.fromJson<String>(json['sourceCardId']),
      relatedCardIds: serializer.fromJson<List<String>?>(json['relatedCardIds']),
      scheduledFor: serializer.fromJson<DateTime>(json['scheduledFor']),
      read: serializer.fromJson<bool>(json['read']),
      dedupeKey: serializer.fromJson<String?>(json['dedupeKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'title': serializer.toJson<String>(title),
      'contextLine': serializer.toJson<String>(contextLine),
      'sourceCardId': serializer.toJson<String>(sourceCardId),
      'relatedCardIds': serializer.toJson<List<String>?>(relatedCardIds),
      'scheduledFor': serializer.toJson<DateTime>(scheduledFor),
      'read': serializer.toJson<bool>(read),
      'dedupeKey': serializer.toJson<String?>(dedupeKey),
    };
  }

  NotificationRow copyWith({
    String? id,
    String? type,
    String? title,
    String? contextLine,
    String? sourceCardId,
    Value<List<String>?> relatedCardIds = const Value.absent(),
    DateTime? scheduledFor,
    bool? read,
    Value<String?> dedupeKey = const Value.absent(),
  }) => NotificationRow(
    id: id ?? this.id,
    type: type ?? this.type,
    title: title ?? this.title,
    contextLine: contextLine ?? this.contextLine,
    sourceCardId: sourceCardId ?? this.sourceCardId,
    relatedCardIds: relatedCardIds.present ? relatedCardIds.value : this.relatedCardIds,
    scheduledFor: scheduledFor ?? this.scheduledFor,
    read: read ?? this.read,
    dedupeKey: dedupeKey.present ? dedupeKey.value : this.dedupeKey,
  );
  NotificationRow copyWithCompanion(NotificationsCompanion data) {
    return NotificationRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      title: data.title.present ? data.title.value : this.title,
      contextLine: data.contextLine.present ? data.contextLine.value : this.contextLine,
      sourceCardId: data.sourceCardId.present ? data.sourceCardId.value : this.sourceCardId,
      relatedCardIds: data.relatedCardIds.present ? data.relatedCardIds.value : this.relatedCardIds,
      scheduledFor: data.scheduledFor.present ? data.scheduledFor.value : this.scheduledFor,
      read: data.read.present ? data.read.value : this.read,
      dedupeKey: data.dedupeKey.present ? data.dedupeKey.value : this.dedupeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('contextLine: $contextLine, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('relatedCardIds: $relatedCardIds, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('read: $read, ')
          ..write('dedupeKey: $dedupeKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    title,
    contextLine,
    sourceCardId,
    relatedCardIds,
    scheduledFor,
    read,
    dedupeKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.title == this.title &&
          other.contextLine == this.contextLine &&
          other.sourceCardId == this.sourceCardId &&
          other.relatedCardIds == this.relatedCardIds &&
          other.scheduledFor == this.scheduledFor &&
          other.read == this.read &&
          other.dedupeKey == this.dedupeKey);
}

class NotificationsCompanion extends UpdateCompanion<NotificationRow> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> title;
  final Value<String> contextLine;
  final Value<String> sourceCardId;
  final Value<List<String>?> relatedCardIds;
  final Value<DateTime> scheduledFor;
  final Value<bool> read;
  final Value<String?> dedupeKey;
  final Value<int> rowid;
  const NotificationsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.title = const Value.absent(),
    this.contextLine = const Value.absent(),
    this.sourceCardId = const Value.absent(),
    this.relatedCardIds = const Value.absent(),
    this.scheduledFor = const Value.absent(),
    this.read = const Value.absent(),
    this.dedupeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationsCompanion.insert({
    required String id,
    required String type,
    required String title,
    required String contextLine,
    required String sourceCardId,
    this.relatedCardIds = const Value.absent(),
    required DateTime scheduledFor,
    this.read = const Value.absent(),
    this.dedupeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       title = Value(title),
       contextLine = Value(contextLine),
       sourceCardId = Value(sourceCardId),
       scheduledFor = Value(scheduledFor);
  static Insertable<NotificationRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? title,
    Expression<String>? contextLine,
    Expression<String>? sourceCardId,
    Expression<String>? relatedCardIds,
    Expression<int>? scheduledFor,
    Expression<bool>? read,
    Expression<String>? dedupeKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (title != null) 'title': title,
      if (contextLine != null) 'context_line': contextLine,
      if (sourceCardId != null) 'source_card_id': sourceCardId,
      if (relatedCardIds != null) 'related_card_ids': relatedCardIds,
      if (scheduledFor != null) 'scheduled_for': scheduledFor,
      if (read != null) 'read': read,
      if (dedupeKey != null) 'dedupe_key': dedupeKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationsCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? title,
    Value<String>? contextLine,
    Value<String>? sourceCardId,
    Value<List<String>?>? relatedCardIds,
    Value<DateTime>? scheduledFor,
    Value<bool>? read,
    Value<String?>? dedupeKey,
    Value<int>? rowid,
  }) {
    return NotificationsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      contextLine: contextLine ?? this.contextLine,
      sourceCardId: sourceCardId ?? this.sourceCardId,
      relatedCardIds: relatedCardIds ?? this.relatedCardIds,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      read: read ?? this.read,
      dedupeKey: dedupeKey ?? this.dedupeKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (contextLine.present) {
      map['context_line'] = Variable<String>(contextLine.value);
    }
    if (sourceCardId.present) {
      map['source_card_id'] = Variable<String>(sourceCardId.value);
    }
    if (relatedCardIds.present) {
      map['related_card_ids'] = Variable<String>(
        $NotificationsTable.$converterrelatedCardIdsn.toSql(relatedCardIds.value),
      );
    }
    if (scheduledFor.present) {
      map['scheduled_for'] = Variable<int>(
        $NotificationsTable.$converterscheduledFor.toSql(scheduledFor.value),
      );
    }
    if (read.present) {
      map['read'] = Variable<bool>(read.value);
    }
    if (dedupeKey.present) {
      map['dedupe_key'] = Variable<String>(dedupeKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('title: $title, ')
          ..write('contextLine: $contextLine, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('relatedCardIds: $relatedCardIds, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('read: $read, ')
          ..write('dedupeKey: $dedupeKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DossiersTable extends Dossiers with TableInfo<$DossiersTable, DossierRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DossiersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> aliases =
      GeneratedColumn<String>(
        'aliases',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($DossiersTable.$converteraliases);
  static const VerificationMeta _traitsMeta = const VerificationMeta('traits');
  @override
  late final GeneratedColumn<String> traits = GeneratedColumn<String>(
    'traits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> openActionItemIds =
      GeneratedColumn<String>(
        'open_action_item_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($DossiersTable.$converteropenActionItemIds);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastUpdatedAt = GeneratedColumn<int>(
    'last_updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($DossiersTable.$converterlastUpdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    aliases,
    traits,
    openActionItemIds,
    lastUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dossiers';
  @override
  VerificationContext validateIntegrity(
    Insertable<DossierRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('traits')) {
      context.handle(_traitsMeta, traits.isAcceptableOrUnknown(data['traits']!, _traitsMeta));
    } else if (isInserting) {
      context.missing(_traitsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DossierRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DossierRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      aliases: $DossiersTable.$converteraliases.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}aliases'])!,
      ),
      traits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}traits'],
      )!,
      openActionItemIds: $DossiersTable.$converteropenActionItemIds.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}open_action_item_ids'],
        )!,
      ),
      lastUpdatedAt: $DossiersTable.$converterlastUpdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_updated_at'],
        )!,
      ),
    );
  }

  @override
  $DossiersTable createAlias(String alias) {
    return $DossiersTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converteraliases = const StringListConverter();
  static TypeConverter<List<String>, String> $converteropenActionItemIds =
      const StringListConverter();
  static TypeConverter<DateTime, int> $converterlastUpdatedAt = const UtcMicrosConverter();
}

class DossierRow extends DataClass implements Insertable<DossierRow> {
  final String id;
  final String name;
  final List<String> aliases;

  /// `[{text, sourceCardId}]` as JSON.
  final String traits;
  final List<String> openActionItemIds;
  final DateTime lastUpdatedAt;
  const DossierRow({
    required this.id,
    required this.name,
    required this.aliases,
    required this.traits,
    required this.openActionItemIds,
    required this.lastUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['aliases'] = Variable<String>($DossiersTable.$converteraliases.toSql(aliases));
    }
    map['traits'] = Variable<String>(traits);
    {
      map['open_action_item_ids'] = Variable<String>(
        $DossiersTable.$converteropenActionItemIds.toSql(openActionItemIds),
      );
    }
    {
      map['last_updated_at'] = Variable<int>(
        $DossiersTable.$converterlastUpdatedAt.toSql(lastUpdatedAt),
      );
    }
    return map;
  }

  DossiersCompanion toCompanion(bool nullToAbsent) {
    return DossiersCompanion(
      id: Value(id),
      name: Value(name),
      aliases: Value(aliases),
      traits: Value(traits),
      openActionItemIds: Value(openActionItemIds),
      lastUpdatedAt: Value(lastUpdatedAt),
    );
  }

  factory DossierRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DossierRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      aliases: serializer.fromJson<List<String>>(json['aliases']),
      traits: serializer.fromJson<String>(json['traits']),
      openActionItemIds: serializer.fromJson<List<String>>(json['openActionItemIds']),
      lastUpdatedAt: serializer.fromJson<DateTime>(json['lastUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'aliases': serializer.toJson<List<String>>(aliases),
      'traits': serializer.toJson<String>(traits),
      'openActionItemIds': serializer.toJson<List<String>>(openActionItemIds),
      'lastUpdatedAt': serializer.toJson<DateTime>(lastUpdatedAt),
    };
  }

  DossierRow copyWith({
    String? id,
    String? name,
    List<String>? aliases,
    String? traits,
    List<String>? openActionItemIds,
    DateTime? lastUpdatedAt,
  }) => DossierRow(
    id: id ?? this.id,
    name: name ?? this.name,
    aliases: aliases ?? this.aliases,
    traits: traits ?? this.traits,
    openActionItemIds: openActionItemIds ?? this.openActionItemIds,
    lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
  );
  DossierRow copyWithCompanion(DossiersCompanion data) {
    return DossierRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      aliases: data.aliases.present ? data.aliases.value : this.aliases,
      traits: data.traits.present ? data.traits.value : this.traits,
      openActionItemIds: data.openActionItemIds.present
          ? data.openActionItemIds.value
          : this.openActionItemIds,
      lastUpdatedAt: data.lastUpdatedAt.present ? data.lastUpdatedAt.value : this.lastUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DossierRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('traits: $traits, ')
          ..write('openActionItemIds: $openActionItemIds, ')
          ..write('lastUpdatedAt: $lastUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, aliases, traits, openActionItemIds, lastUpdatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DossierRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.aliases == this.aliases &&
          other.traits == this.traits &&
          other.openActionItemIds == this.openActionItemIds &&
          other.lastUpdatedAt == this.lastUpdatedAt);
}

class DossiersCompanion extends UpdateCompanion<DossierRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<List<String>> aliases;
  final Value<String> traits;
  final Value<List<String>> openActionItemIds;
  final Value<DateTime> lastUpdatedAt;
  final Value<int> rowid;
  const DossiersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.aliases = const Value.absent(),
    this.traits = const Value.absent(),
    this.openActionItemIds = const Value.absent(),
    this.lastUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DossiersCompanion.insert({
    required String id,
    required String name,
    required List<String> aliases,
    required String traits,
    required List<String> openActionItemIds,
    required DateTime lastUpdatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       aliases = Value(aliases),
       traits = Value(traits),
       openActionItemIds = Value(openActionItemIds),
       lastUpdatedAt = Value(lastUpdatedAt);
  static Insertable<DossierRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? aliases,
    Expression<String>? traits,
    Expression<String>? openActionItemIds,
    Expression<int>? lastUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (aliases != null) 'aliases': aliases,
      if (traits != null) 'traits': traits,
      if (openActionItemIds != null) 'open_action_item_ids': openActionItemIds,
      if (lastUpdatedAt != null) 'last_updated_at': lastUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DossiersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<List<String>>? aliases,
    Value<String>? traits,
    Value<List<String>>? openActionItemIds,
    Value<DateTime>? lastUpdatedAt,
    Value<int>? rowid,
  }) {
    return DossiersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      aliases: aliases ?? this.aliases,
      traits: traits ?? this.traits,
      openActionItemIds: openActionItemIds ?? this.openActionItemIds,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (aliases.present) {
      map['aliases'] = Variable<String>($DossiersTable.$converteraliases.toSql(aliases.value));
    }
    if (traits.present) {
      map['traits'] = Variable<String>(traits.value);
    }
    if (openActionItemIds.present) {
      map['open_action_item_ids'] = Variable<String>(
        $DossiersTable.$converteropenActionItemIds.toSql(openActionItemIds.value),
      );
    }
    if (lastUpdatedAt.present) {
      map['last_updated_at'] = Variable<int>(
        $DossiersTable.$converterlastUpdatedAt.toSql(lastUpdatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DossiersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('aliases: $aliases, ')
          ..write('traits: $traits, ')
          ..write('openActionItemIds: $openActionItemIds, ')
          ..write('lastUpdatedAt: $lastUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DossierMentionsTable extends DossierMentions
    with TableInfo<$DossierMentionsTable, DossierMentionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DossierMentionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dossierIdMeta = const VerificationMeta('dossierId');
  @override
  late final GeneratedColumn<String> dossierId = GeneratedColumn<String>(
    'dossier_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dossiers (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [dossierId, cardId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dossier_mentions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DossierMentionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('dossier_id')) {
      context.handle(
        _dossierIdMeta,
        dossierId.isAcceptableOrUnknown(data['dossier_id']!, _dossierIdMeta),
      );
    } else if (isInserting) {
      context.missing(_dossierIdMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(_cardIdMeta, cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta));
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dossierId, cardId};
  @override
  DossierMentionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DossierMentionRow(
      dossierId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dossier_id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
    );
  }

  @override
  $DossierMentionsTable createAlias(String alias) {
    return $DossierMentionsTable(attachedDatabase, alias);
  }
}

class DossierMentionRow extends DataClass implements Insertable<DossierMentionRow> {
  final String dossierId;
  final String cardId;
  const DossierMentionRow({required this.dossierId, required this.cardId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['dossier_id'] = Variable<String>(dossierId);
    map['card_id'] = Variable<String>(cardId);
    return map;
  }

  DossierMentionsCompanion toCompanion(bool nullToAbsent) {
    return DossierMentionsCompanion(dossierId: Value(dossierId), cardId: Value(cardId));
  }

  factory DossierMentionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DossierMentionRow(
      dossierId: serializer.fromJson<String>(json['dossierId']),
      cardId: serializer.fromJson<String>(json['cardId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dossierId': serializer.toJson<String>(dossierId),
      'cardId': serializer.toJson<String>(cardId),
    };
  }

  DossierMentionRow copyWith({String? dossierId, String? cardId}) =>
      DossierMentionRow(dossierId: dossierId ?? this.dossierId, cardId: cardId ?? this.cardId);
  DossierMentionRow copyWithCompanion(DossierMentionsCompanion data) {
    return DossierMentionRow(
      dossierId: data.dossierId.present ? data.dossierId.value : this.dossierId,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DossierMentionRow(')
          ..write('dossierId: $dossierId, ')
          ..write('cardId: $cardId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dossierId, cardId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DossierMentionRow &&
          other.dossierId == this.dossierId &&
          other.cardId == this.cardId);
}

class DossierMentionsCompanion extends UpdateCompanion<DossierMentionRow> {
  final Value<String> dossierId;
  final Value<String> cardId;
  final Value<int> rowid;
  const DossierMentionsCompanion({
    this.dossierId = const Value.absent(),
    this.cardId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DossierMentionsCompanion.insert({
    required String dossierId,
    required String cardId,
    this.rowid = const Value.absent(),
  }) : dossierId = Value(dossierId),
       cardId = Value(cardId);
  static Insertable<DossierMentionRow> custom({
    Expression<String>? dossierId,
    Expression<String>? cardId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dossierId != null) 'dossier_id': dossierId,
      if (cardId != null) 'card_id': cardId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DossierMentionsCompanion copyWith({
    Value<String>? dossierId,
    Value<String>? cardId,
    Value<int>? rowid,
  }) {
    return DossierMentionsCompanion(
      dossierId: dossierId ?? this.dossierId,
      cardId: cardId ?? this.cardId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dossierId.present) {
      map['dossier_id'] = Variable<String>(dossierId.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DossierMentionsCompanion(')
          ..write('dossierId: $dossierId, ')
          ..write('cardId: $cardId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EmbeddingsTable extends Embeddings with TableInfo<$EmbeddingsTable, EmbeddingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EmbeddingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dimsMeta = const VerificationMeta('dims');
  @override
  late final GeneratedColumn<int> dims = GeneratedColumn<int>(
    'dims',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Float32List, Uint8List> vector =
      GeneratedColumn<Uint8List>(
        'vector',
        aliasedName,
        false,
        type: DriftSqlType.blob,
        requiredDuringInsert: true,
      ).withConverter<Float32List>($EmbeddingsTable.$convertervector);
  @override
  List<GeneratedColumn> get $columns => [cardId, model, dims, vector];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'embeddings';
  @override
  VerificationContext validateIntegrity(
    Insertable<EmbeddingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(_cardIdMeta, cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta));
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('model')) {
      context.handle(_modelMeta, model.isAcceptableOrUnknown(data['model']!, _modelMeta));
    } else if (isInserting) {
      context.missing(_modelMeta);
    }
    if (data.containsKey('dims')) {
      context.handle(_dimsMeta, dims.isAcceptableOrUnknown(data['dims']!, _dimsMeta));
    } else if (isInserting) {
      context.missing(_dimsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId};
  @override
  EmbeddingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EmbeddingRow(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      dims: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}dims'])!,
      vector: $EmbeddingsTable.$convertervector.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.blob, data['${effectivePrefix}vector'])!,
      ),
    );
  }

  @override
  $EmbeddingsTable createAlias(String alias) {
    return $EmbeddingsTable(attachedDatabase, alias);
  }

  static TypeConverter<Float32List, Uint8List> $convertervector = const Float32BlobConverter();
}

class EmbeddingRow extends DataClass implements Insertable<EmbeddingRow> {
  final String cardId;
  final String model;
  final int dims;
  final Float32List vector;
  const EmbeddingRow({
    required this.cardId,
    required this.model,
    required this.dims,
    required this.vector,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['model'] = Variable<String>(model);
    map['dims'] = Variable<int>(dims);
    {
      map['vector'] = Variable<Uint8List>($EmbeddingsTable.$convertervector.toSql(vector));
    }
    return map;
  }

  EmbeddingsCompanion toCompanion(bool nullToAbsent) {
    return EmbeddingsCompanion(
      cardId: Value(cardId),
      model: Value(model),
      dims: Value(dims),
      vector: Value(vector),
    );
  }

  factory EmbeddingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EmbeddingRow(
      cardId: serializer.fromJson<String>(json['cardId']),
      model: serializer.fromJson<String>(json['model']),
      dims: serializer.fromJson<int>(json['dims']),
      vector: serializer.fromJson<Float32List>(json['vector']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'model': serializer.toJson<String>(model),
      'dims': serializer.toJson<int>(dims),
      'vector': serializer.toJson<Float32List>(vector),
    };
  }

  EmbeddingRow copyWith({String? cardId, String? model, int? dims, Float32List? vector}) =>
      EmbeddingRow(
        cardId: cardId ?? this.cardId,
        model: model ?? this.model,
        dims: dims ?? this.dims,
        vector: vector ?? this.vector,
      );
  EmbeddingRow copyWithCompanion(EmbeddingsCompanion data) {
    return EmbeddingRow(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      model: data.model.present ? data.model.value : this.model,
      dims: data.dims.present ? data.dims.value : this.dims,
      vector: data.vector.present ? data.vector.value : this.vector,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EmbeddingRow(')
          ..write('cardId: $cardId, ')
          ..write('model: $model, ')
          ..write('dims: $dims, ')
          ..write('vector: $vector')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cardId, model, dims, vector);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EmbeddingRow &&
          other.cardId == this.cardId &&
          other.model == this.model &&
          other.dims == this.dims &&
          other.vector == this.vector);
}

class EmbeddingsCompanion extends UpdateCompanion<EmbeddingRow> {
  final Value<String> cardId;
  final Value<String> model;
  final Value<int> dims;
  final Value<Float32List> vector;
  final Value<int> rowid;
  const EmbeddingsCompanion({
    this.cardId = const Value.absent(),
    this.model = const Value.absent(),
    this.dims = const Value.absent(),
    this.vector = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EmbeddingsCompanion.insert({
    required String cardId,
    required String model,
    required int dims,
    required Float32List vector,
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       model = Value(model),
       dims = Value(dims),
       vector = Value(vector);
  static Insertable<EmbeddingRow> custom({
    Expression<String>? cardId,
    Expression<String>? model,
    Expression<int>? dims,
    Expression<Uint8List>? vector,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (model != null) 'model': model,
      if (dims != null) 'dims': dims,
      if (vector != null) 'vector': vector,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EmbeddingsCompanion copyWith({
    Value<String>? cardId,
    Value<String>? model,
    Value<int>? dims,
    Value<Float32List>? vector,
    Value<int>? rowid,
  }) {
    return EmbeddingsCompanion(
      cardId: cardId ?? this.cardId,
      model: model ?? this.model,
      dims: dims ?? this.dims,
      vector: vector ?? this.vector,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (dims.present) {
      map['dims'] = Variable<int>(dims.value);
    }
    if (vector.present) {
      map['vector'] = Variable<Uint8List>($EmbeddingsTable.$convertervector.toSql(vector.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EmbeddingsCompanion(')
          ..write('cardId: $cardId, ')
          ..write('model: $model, ')
          ..write('dims: $dims, ')
          ..write('vector: $vector, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ThreadsTable extends Threads with TableInfo<$ThreadsTable, ThreadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ThreadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aIdMeta = const VerificationMeta('aId');
  @override
  late final GeneratedColumn<String> aId = GeneratedColumn<String>(
    'a_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bIdMeta = const VerificationMeta('bId');
  @override
  late final GeneratedColumn<String> bId = GeneratedColumn<String>(
    'b_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sourceCardIdMeta = const VerificationMeta('sourceCardId');
  @override
  late final GeneratedColumn<String> sourceCardId = GeneratedColumn<String>(
    'source_card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta('explanation');
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta('confidence');
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($ThreadsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>?, String> quotes =
      GeneratedColumn<String>(
        'quotes',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Map<String, Object?>?>($ThreadsTable.$converterquotesn);
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>?, String> resolution =
      GeneratedColumn<String>(
        'resolution',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Map<String, Object?>?>($ThreadsTable.$converterresolutionn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    aId,
    bId,
    sourceCardId,
    type,
    explanation,
    confidence,
    createdAt,
    quotes,
    resolution,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'threads';
  @override
  VerificationContext validateIntegrity(
    Insertable<ThreadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('a_id')) {
      context.handle(_aIdMeta, aId.isAcceptableOrUnknown(data['a_id']!, _aIdMeta));
    } else if (isInserting) {
      context.missing(_aIdMeta);
    }
    if (data.containsKey('b_id')) {
      context.handle(_bIdMeta, bId.isAcceptableOrUnknown(data['b_id']!, _bIdMeta));
    } else if (isInserting) {
      context.missing(_bIdMeta);
    }
    if (data.containsKey('source_card_id')) {
      context.handle(
        _sourceCardIdMeta,
        sourceCardId.isAcceptableOrUnknown(data['source_card_id']!, _sourceCardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceCardIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(_typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(data['explanation']!, _explanationMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {aId, bId, type},
  ];
  @override
  ThreadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ThreadRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      aId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}a_id'])!,
      bId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}b_id'])!,
      sourceCardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_card_id'],
      )!,
      type: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      createdAt: $ThreadsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      ),
      quotes: $ThreadsTable.$converterquotesn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}quotes']),
      ),
      resolution: $ThreadsTable.$converterresolutionn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}resolution'],
        ),
      ),
    );
  }

  @override
  $ThreadsTable createAlias(String alias) {
    return $ThreadsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt = const UtcMicrosConverter();
  static TypeConverter<Map<String, Object?>, String> $converterquotes = const JsonMapConverter();
  static TypeConverter<Map<String, Object?>?, String?> $converterquotesn =
      NullAwareTypeConverter.wrap($converterquotes);
  static TypeConverter<Map<String, Object?>, String> $converterresolution =
      const JsonMapConverter();
  static TypeConverter<Map<String, Object?>?, String?> $converterresolutionn =
      NullAwareTypeConverter.wrap($converterresolution);
}

class ThreadRow extends DataClass implements Insertable<ThreadRow> {
  final String id;
  final String aId;
  final String bId;

  /// The card the thread was discovered from (the newer side of a contradiction).
  final String sourceCardId;
  final String type;
  final String explanation;
  final double confidence;
  final DateTime createdAt;
  final Map<String, Object?>? quotes;
  final Map<String, Object?>? resolution;
  const ThreadRow({
    required this.id,
    required this.aId,
    required this.bId,
    required this.sourceCardId,
    required this.type,
    required this.explanation,
    required this.confidence,
    required this.createdAt,
    this.quotes,
    this.resolution,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['a_id'] = Variable<String>(aId);
    map['b_id'] = Variable<String>(bId);
    map['source_card_id'] = Variable<String>(sourceCardId);
    map['type'] = Variable<String>(type);
    map['explanation'] = Variable<String>(explanation);
    map['confidence'] = Variable<double>(confidence);
    {
      map['created_at'] = Variable<int>($ThreadsTable.$convertercreatedAt.toSql(createdAt));
    }
    if (!nullToAbsent || quotes != null) {
      map['quotes'] = Variable<String>($ThreadsTable.$converterquotesn.toSql(quotes));
    }
    if (!nullToAbsent || resolution != null) {
      map['resolution'] = Variable<String>($ThreadsTable.$converterresolutionn.toSql(resolution));
    }
    return map;
  }

  ThreadsCompanion toCompanion(bool nullToAbsent) {
    return ThreadsCompanion(
      id: Value(id),
      aId: Value(aId),
      bId: Value(bId),
      sourceCardId: Value(sourceCardId),
      type: Value(type),
      explanation: Value(explanation),
      confidence: Value(confidence),
      createdAt: Value(createdAt),
      quotes: quotes == null && nullToAbsent ? const Value.absent() : Value(quotes),
      resolution: resolution == null && nullToAbsent ? const Value.absent() : Value(resolution),
    );
  }

  factory ThreadRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ThreadRow(
      id: serializer.fromJson<String>(json['id']),
      aId: serializer.fromJson<String>(json['aId']),
      bId: serializer.fromJson<String>(json['bId']),
      sourceCardId: serializer.fromJson<String>(json['sourceCardId']),
      type: serializer.fromJson<String>(json['type']),
      explanation: serializer.fromJson<String>(json['explanation']),
      confidence: serializer.fromJson<double>(json['confidence']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      quotes: serializer.fromJson<Map<String, Object?>?>(json['quotes']),
      resolution: serializer.fromJson<Map<String, Object?>?>(json['resolution']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'aId': serializer.toJson<String>(aId),
      'bId': serializer.toJson<String>(bId),
      'sourceCardId': serializer.toJson<String>(sourceCardId),
      'type': serializer.toJson<String>(type),
      'explanation': serializer.toJson<String>(explanation),
      'confidence': serializer.toJson<double>(confidence),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'quotes': serializer.toJson<Map<String, Object?>?>(quotes),
      'resolution': serializer.toJson<Map<String, Object?>?>(resolution),
    };
  }

  ThreadRow copyWith({
    String? id,
    String? aId,
    String? bId,
    String? sourceCardId,
    String? type,
    String? explanation,
    double? confidence,
    DateTime? createdAt,
    Value<Map<String, Object?>?> quotes = const Value.absent(),
    Value<Map<String, Object?>?> resolution = const Value.absent(),
  }) => ThreadRow(
    id: id ?? this.id,
    aId: aId ?? this.aId,
    bId: bId ?? this.bId,
    sourceCardId: sourceCardId ?? this.sourceCardId,
    type: type ?? this.type,
    explanation: explanation ?? this.explanation,
    confidence: confidence ?? this.confidence,
    createdAt: createdAt ?? this.createdAt,
    quotes: quotes.present ? quotes.value : this.quotes,
    resolution: resolution.present ? resolution.value : this.resolution,
  );
  ThreadRow copyWithCompanion(ThreadsCompanion data) {
    return ThreadRow(
      id: data.id.present ? data.id.value : this.id,
      aId: data.aId.present ? data.aId.value : this.aId,
      bId: data.bId.present ? data.bId.value : this.bId,
      sourceCardId: data.sourceCardId.present ? data.sourceCardId.value : this.sourceCardId,
      type: data.type.present ? data.type.value : this.type,
      explanation: data.explanation.present ? data.explanation.value : this.explanation,
      confidence: data.confidence.present ? data.confidence.value : this.confidence,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      quotes: data.quotes.present ? data.quotes.value : this.quotes,
      resolution: data.resolution.present ? data.resolution.value : this.resolution,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ThreadRow(')
          ..write('id: $id, ')
          ..write('aId: $aId, ')
          ..write('bId: $bId, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('type: $type, ')
          ..write('explanation: $explanation, ')
          ..write('confidence: $confidence, ')
          ..write('createdAt: $createdAt, ')
          ..write('quotes: $quotes, ')
          ..write('resolution: $resolution')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    aId,
    bId,
    sourceCardId,
    type,
    explanation,
    confidence,
    createdAt,
    quotes,
    resolution,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ThreadRow &&
          other.id == this.id &&
          other.aId == this.aId &&
          other.bId == this.bId &&
          other.sourceCardId == this.sourceCardId &&
          other.type == this.type &&
          other.explanation == this.explanation &&
          other.confidence == this.confidence &&
          other.createdAt == this.createdAt &&
          other.quotes == this.quotes &&
          other.resolution == this.resolution);
}

class ThreadsCompanion extends UpdateCompanion<ThreadRow> {
  final Value<String> id;
  final Value<String> aId;
  final Value<String> bId;
  final Value<String> sourceCardId;
  final Value<String> type;
  final Value<String> explanation;
  final Value<double> confidence;
  final Value<DateTime> createdAt;
  final Value<Map<String, Object?>?> quotes;
  final Value<Map<String, Object?>?> resolution;
  final Value<int> rowid;
  const ThreadsCompanion({
    this.id = const Value.absent(),
    this.aId = const Value.absent(),
    this.bId = const Value.absent(),
    this.sourceCardId = const Value.absent(),
    this.type = const Value.absent(),
    this.explanation = const Value.absent(),
    this.confidence = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.quotes = const Value.absent(),
    this.resolution = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ThreadsCompanion.insert({
    required String id,
    required String aId,
    required String bId,
    required String sourceCardId,
    required String type,
    this.explanation = const Value.absent(),
    required double confidence,
    required DateTime createdAt,
    this.quotes = const Value.absent(),
    this.resolution = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       aId = Value(aId),
       bId = Value(bId),
       sourceCardId = Value(sourceCardId),
       type = Value(type),
       confidence = Value(confidence),
       createdAt = Value(createdAt);
  static Insertable<ThreadRow> custom({
    Expression<String>? id,
    Expression<String>? aId,
    Expression<String>? bId,
    Expression<String>? sourceCardId,
    Expression<String>? type,
    Expression<String>? explanation,
    Expression<double>? confidence,
    Expression<int>? createdAt,
    Expression<String>? quotes,
    Expression<String>? resolution,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (aId != null) 'a_id': aId,
      if (bId != null) 'b_id': bId,
      if (sourceCardId != null) 'source_card_id': sourceCardId,
      if (type != null) 'type': type,
      if (explanation != null) 'explanation': explanation,
      if (confidence != null) 'confidence': confidence,
      if (createdAt != null) 'created_at': createdAt,
      if (quotes != null) 'quotes': quotes,
      if (resolution != null) 'resolution': resolution,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ThreadsCompanion copyWith({
    Value<String>? id,
    Value<String>? aId,
    Value<String>? bId,
    Value<String>? sourceCardId,
    Value<String>? type,
    Value<String>? explanation,
    Value<double>? confidence,
    Value<DateTime>? createdAt,
    Value<Map<String, Object?>?>? quotes,
    Value<Map<String, Object?>?>? resolution,
    Value<int>? rowid,
  }) {
    return ThreadsCompanion(
      id: id ?? this.id,
      aId: aId ?? this.aId,
      bId: bId ?? this.bId,
      sourceCardId: sourceCardId ?? this.sourceCardId,
      type: type ?? this.type,
      explanation: explanation ?? this.explanation,
      confidence: confidence ?? this.confidence,
      createdAt: createdAt ?? this.createdAt,
      quotes: quotes ?? this.quotes,
      resolution: resolution ?? this.resolution,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (aId.present) {
      map['a_id'] = Variable<String>(aId.value);
    }
    if (bId.present) {
      map['b_id'] = Variable<String>(bId.value);
    }
    if (sourceCardId.present) {
      map['source_card_id'] = Variable<String>(sourceCardId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>($ThreadsTable.$convertercreatedAt.toSql(createdAt.value));
    }
    if (quotes.present) {
      map['quotes'] = Variable<String>($ThreadsTable.$converterquotesn.toSql(quotes.value));
    }
    if (resolution.present) {
      map['resolution'] = Variable<String>(
        $ThreadsTable.$converterresolutionn.toSql(resolution.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ThreadsCompanion(')
          ..write('id: $id, ')
          ..write('aId: $aId, ')
          ..write('bId: $bId, ')
          ..write('sourceCardId: $sourceCardId, ')
          ..write('type: $type, ')
          ..write('explanation: $explanation, ')
          ..write('confidence: $confidence, ')
          ..write('createdAt: $createdAt, ')
          ..write('quotes: $quotes, ')
          ..write('resolution: $resolution, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MicroStepsTable extends MicroSteps with TableInfo<$MicroStepsTable, MicroStepRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MicroStepsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionItemIdMeta = const VerificationMeta('actionItemId');
  @override
  late final GeneratedColumn<String> actionItemId = GeneratedColumn<String>(
    'action_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES action_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _ordMeta = const VerificationMeta('ord');
  @override
  late final GeneratedColumn<int> ord = GeneratedColumn<int>(
    'ord',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutesMeta = const VerificationMeta('minutes');
  @override
  late final GeneratedColumn<int> minutes = GeneratedColumn<int>(
    'minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(10),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> slotStart = GeneratedColumn<int>(
    'slot_start',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<DateTime?>($MicroStepsTable.$converterslotStartn);
  static const VerificationMeta _completedMeta = const VerificationMeta('completed');
  @override
  late final GeneratedColumn<bool> completed = GeneratedColumn<bool>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("completed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    actionItemId,
    ord,
    title,
    minutes,
    slotStart,
    completed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'micro_steps';
  @override
  VerificationContext validateIntegrity(
    Insertable<MicroStepRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('action_item_id')) {
      context.handle(
        _actionItemIdMeta,
        actionItemId.isAcceptableOrUnknown(data['action_item_id']!, _actionItemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_actionItemIdMeta);
    }
    if (data.containsKey('ord')) {
      context.handle(_ordMeta, ord.isAcceptableOrUnknown(data['ord']!, _ordMeta));
    } else if (isInserting) {
      context.missing(_ordMeta);
    }
    if (data.containsKey('title')) {
      context.handle(_titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('minutes')) {
      context.handle(_minutesMeta, minutes.isAcceptableOrUnknown(data['minutes']!, _minutesMeta));
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MicroStepRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MicroStepRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      actionItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_item_id'],
      )!,
      ord: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ord'])!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      minutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes'],
      )!,
      slotStart: $MicroStepsTable.$converterslotStartn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}slot_start']),
      ),
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}completed'],
      )!,
    );
  }

  @override
  $MicroStepsTable createAlias(String alias) {
    return $MicroStepsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterslotStart = const UtcMicrosConverter();
  static TypeConverter<DateTime?, int?> $converterslotStartn = NullAwareTypeConverter.wrap(
    $converterslotStart,
  );
}

class MicroStepRow extends DataClass implements Insertable<MicroStepRow> {
  final String id;
  final String actionItemId;
  final int ord;
  final String title;
  final int minutes;
  final DateTime? slotStart;
  final bool completed;
  const MicroStepRow({
    required this.id,
    required this.actionItemId,
    required this.ord,
    required this.title,
    required this.minutes,
    this.slotStart,
    required this.completed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['action_item_id'] = Variable<String>(actionItemId);
    map['ord'] = Variable<int>(ord);
    map['title'] = Variable<String>(title);
    map['minutes'] = Variable<int>(minutes);
    if (!nullToAbsent || slotStart != null) {
      map['slot_start'] = Variable<int>($MicroStepsTable.$converterslotStartn.toSql(slotStart));
    }
    map['completed'] = Variable<bool>(completed);
    return map;
  }

  MicroStepsCompanion toCompanion(bool nullToAbsent) {
    return MicroStepsCompanion(
      id: Value(id),
      actionItemId: Value(actionItemId),
      ord: Value(ord),
      title: Value(title),
      minutes: Value(minutes),
      slotStart: slotStart == null && nullToAbsent ? const Value.absent() : Value(slotStart),
      completed: Value(completed),
    );
  }

  factory MicroStepRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MicroStepRow(
      id: serializer.fromJson<String>(json['id']),
      actionItemId: serializer.fromJson<String>(json['actionItemId']),
      ord: serializer.fromJson<int>(json['ord']),
      title: serializer.fromJson<String>(json['title']),
      minutes: serializer.fromJson<int>(json['minutes']),
      slotStart: serializer.fromJson<DateTime?>(json['slotStart']),
      completed: serializer.fromJson<bool>(json['completed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'actionItemId': serializer.toJson<String>(actionItemId),
      'ord': serializer.toJson<int>(ord),
      'title': serializer.toJson<String>(title),
      'minutes': serializer.toJson<int>(minutes),
      'slotStart': serializer.toJson<DateTime?>(slotStart),
      'completed': serializer.toJson<bool>(completed),
    };
  }

  MicroStepRow copyWith({
    String? id,
    String? actionItemId,
    int? ord,
    String? title,
    int? minutes,
    Value<DateTime?> slotStart = const Value.absent(),
    bool? completed,
  }) => MicroStepRow(
    id: id ?? this.id,
    actionItemId: actionItemId ?? this.actionItemId,
    ord: ord ?? this.ord,
    title: title ?? this.title,
    minutes: minutes ?? this.minutes,
    slotStart: slotStart.present ? slotStart.value : this.slotStart,
    completed: completed ?? this.completed,
  );
  MicroStepRow copyWithCompanion(MicroStepsCompanion data) {
    return MicroStepRow(
      id: data.id.present ? data.id.value : this.id,
      actionItemId: data.actionItemId.present ? data.actionItemId.value : this.actionItemId,
      ord: data.ord.present ? data.ord.value : this.ord,
      title: data.title.present ? data.title.value : this.title,
      minutes: data.minutes.present ? data.minutes.value : this.minutes,
      slotStart: data.slotStart.present ? data.slotStart.value : this.slotStart,
      completed: data.completed.present ? data.completed.value : this.completed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MicroStepRow(')
          ..write('id: $id, ')
          ..write('actionItemId: $actionItemId, ')
          ..write('ord: $ord, ')
          ..write('title: $title, ')
          ..write('minutes: $minutes, ')
          ..write('slotStart: $slotStart, ')
          ..write('completed: $completed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, actionItemId, ord, title, minutes, slotStart, completed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MicroStepRow &&
          other.id == this.id &&
          other.actionItemId == this.actionItemId &&
          other.ord == this.ord &&
          other.title == this.title &&
          other.minutes == this.minutes &&
          other.slotStart == this.slotStart &&
          other.completed == this.completed);
}

class MicroStepsCompanion extends UpdateCompanion<MicroStepRow> {
  final Value<String> id;
  final Value<String> actionItemId;
  final Value<int> ord;
  final Value<String> title;
  final Value<int> minutes;
  final Value<DateTime?> slotStart;
  final Value<bool> completed;
  final Value<int> rowid;
  const MicroStepsCompanion({
    this.id = const Value.absent(),
    this.actionItemId = const Value.absent(),
    this.ord = const Value.absent(),
    this.title = const Value.absent(),
    this.minutes = const Value.absent(),
    this.slotStart = const Value.absent(),
    this.completed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MicroStepsCompanion.insert({
    required String id,
    required String actionItemId,
    required int ord,
    required String title,
    this.minutes = const Value.absent(),
    this.slotStart = const Value.absent(),
    this.completed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       actionItemId = Value(actionItemId),
       ord = Value(ord),
       title = Value(title);
  static Insertable<MicroStepRow> custom({
    Expression<String>? id,
    Expression<String>? actionItemId,
    Expression<int>? ord,
    Expression<String>? title,
    Expression<int>? minutes,
    Expression<int>? slotStart,
    Expression<bool>? completed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (actionItemId != null) 'action_item_id': actionItemId,
      if (ord != null) 'ord': ord,
      if (title != null) 'title': title,
      if (minutes != null) 'minutes': minutes,
      if (slotStart != null) 'slot_start': slotStart,
      if (completed != null) 'completed': completed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MicroStepsCompanion copyWith({
    Value<String>? id,
    Value<String>? actionItemId,
    Value<int>? ord,
    Value<String>? title,
    Value<int>? minutes,
    Value<DateTime?>? slotStart,
    Value<bool>? completed,
    Value<int>? rowid,
  }) {
    return MicroStepsCompanion(
      id: id ?? this.id,
      actionItemId: actionItemId ?? this.actionItemId,
      ord: ord ?? this.ord,
      title: title ?? this.title,
      minutes: minutes ?? this.minutes,
      slotStart: slotStart ?? this.slotStart,
      completed: completed ?? this.completed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (actionItemId.present) {
      map['action_item_id'] = Variable<String>(actionItemId.value);
    }
    if (ord.present) {
      map['ord'] = Variable<int>(ord.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (minutes.present) {
      map['minutes'] = Variable<int>(minutes.value);
    }
    if (slotStart.present) {
      map['slot_start'] = Variable<int>(
        $MicroStepsTable.$converterslotStartn.toSql(slotStart.value),
      );
    }
    if (completed.present) {
      map['completed'] = Variable<bool>(completed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MicroStepsCompanion(')
          ..write('id: $id, ')
          ..write('actionItemId: $actionItemId, ')
          ..write('ord: $ord, ')
          ..write('title: $title, ')
          ..write('minutes: $minutes, ')
          ..write('slotStart: $slotStart, ')
          ..write('completed: $completed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxJobsTable extends OutboxJobs with TableInfo<$OutboxJobsTable, OutboxJobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta('contentHash');
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> steps = GeneratedColumn<String>(
    'steps',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<String>>($OutboxJobsTable.$convertersteps);
  static const VerificationMeta _attemptMeta = const VerificationMeta('attempt');
  @override
  late final GeneratedColumn<int> attempt = GeneratedColumn<int>(
    'attempt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> nextAt = GeneratedColumn<int>(
    'next_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($OutboxJobsTable.$converternextAt);
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('queued'),
  );
  static const VerificationMeta _remoteJobIdMeta = const VerificationMeta('remoteJobId');
  @override
  late final GeneratedColumn<String> remoteJobId = GeneratedColumn<String>(
    'remote_job_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<DateTime>($OutboxJobsTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    contentHash,
    steps,
    attempt,
    nextAt,
    state,
    remoteJobId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxJobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('card_id')) {
      context.handle(_cardIdMeta, cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta));
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(data['content_hash']!, _contentHashMeta),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('attempt')) {
      context.handle(_attemptMeta, attempt.isAcceptableOrUnknown(data['attempt']!, _attemptMeta));
    }
    if (data.containsKey('state')) {
      context.handle(_stateMeta, state.isAcceptableOrUnknown(data['state']!, _stateMeta));
    }
    if (data.containsKey('remote_job_id')) {
      context.handle(
        _remoteJobIdMeta,
        remoteJobId.isAcceptableOrUnknown(data['remote_job_id']!, _remoteJobIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {cardId, contentHash},
  ];
  @override
  OutboxJobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxJobRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      steps: $OutboxJobsTable.$convertersteps.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}steps'])!,
      ),
      attempt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt'],
      )!,
      nextAt: $OutboxJobsTable.$converternextAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}next_at'])!,
      ),
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      remoteJobId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_job_id'],
      ),
      createdAt: $OutboxJobsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      ),
    );
  }

  @override
  $OutboxJobsTable createAlias(String alias) {
    return $OutboxJobsTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $convertersteps = const StringListConverter();
  static TypeConverter<DateTime, int> $converternextAt = const UtcMicrosConverter();
  static TypeConverter<DateTime, int> $convertercreatedAt = const UtcMicrosConverter();
}

class OutboxJobRow extends DataClass implements Insertable<OutboxJobRow> {
  final String id;
  final String cardId;
  final String contentHash;

  /// The `DigestStep` names to run.
  final List<String> steps;
  final int attempt;
  final DateTime nextAt;

  /// `queued | running | done | failed`.
  final String state;
  final String? remoteJobId;
  final DateTime createdAt;
  const OutboxJobRow({
    required this.id,
    required this.cardId,
    required this.contentHash,
    required this.steps,
    required this.attempt,
    required this.nextAt,
    required this.state,
    this.remoteJobId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['card_id'] = Variable<String>(cardId);
    map['content_hash'] = Variable<String>(contentHash);
    {
      map['steps'] = Variable<String>($OutboxJobsTable.$convertersteps.toSql(steps));
    }
    map['attempt'] = Variable<int>(attempt);
    {
      map['next_at'] = Variable<int>($OutboxJobsTable.$converternextAt.toSql(nextAt));
    }
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || remoteJobId != null) {
      map['remote_job_id'] = Variable<String>(remoteJobId);
    }
    {
      map['created_at'] = Variable<int>($OutboxJobsTable.$convertercreatedAt.toSql(createdAt));
    }
    return map;
  }

  OutboxJobsCompanion toCompanion(bool nullToAbsent) {
    return OutboxJobsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      contentHash: Value(contentHash),
      steps: Value(steps),
      attempt: Value(attempt),
      nextAt: Value(nextAt),
      state: Value(state),
      remoteJobId: remoteJobId == null && nullToAbsent ? const Value.absent() : Value(remoteJobId),
      createdAt: Value(createdAt),
    );
  }

  factory OutboxJobRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxJobRow(
      id: serializer.fromJson<String>(json['id']),
      cardId: serializer.fromJson<String>(json['cardId']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      steps: serializer.fromJson<List<String>>(json['steps']),
      attempt: serializer.fromJson<int>(json['attempt']),
      nextAt: serializer.fromJson<DateTime>(json['nextAt']),
      state: serializer.fromJson<String>(json['state']),
      remoteJobId: serializer.fromJson<String?>(json['remoteJobId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cardId': serializer.toJson<String>(cardId),
      'contentHash': serializer.toJson<String>(contentHash),
      'steps': serializer.toJson<List<String>>(steps),
      'attempt': serializer.toJson<int>(attempt),
      'nextAt': serializer.toJson<DateTime>(nextAt),
      'state': serializer.toJson<String>(state),
      'remoteJobId': serializer.toJson<String?>(remoteJobId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OutboxJobRow copyWith({
    String? id,
    String? cardId,
    String? contentHash,
    List<String>? steps,
    int? attempt,
    DateTime? nextAt,
    String? state,
    Value<String?> remoteJobId = const Value.absent(),
    DateTime? createdAt,
  }) => OutboxJobRow(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    contentHash: contentHash ?? this.contentHash,
    steps: steps ?? this.steps,
    attempt: attempt ?? this.attempt,
    nextAt: nextAt ?? this.nextAt,
    state: state ?? this.state,
    remoteJobId: remoteJobId.present ? remoteJobId.value : this.remoteJobId,
    createdAt: createdAt ?? this.createdAt,
  );
  OutboxJobRow copyWithCompanion(OutboxJobsCompanion data) {
    return OutboxJobRow(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      contentHash: data.contentHash.present ? data.contentHash.value : this.contentHash,
      steps: data.steps.present ? data.steps.value : this.steps,
      attempt: data.attempt.present ? data.attempt.value : this.attempt,
      nextAt: data.nextAt.present ? data.nextAt.value : this.nextAt,
      state: data.state.present ? data.state.value : this.state,
      remoteJobId: data.remoteJobId.present ? data.remoteJobId.value : this.remoteJobId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxJobRow(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('contentHash: $contentHash, ')
          ..write('steps: $steps, ')
          ..write('attempt: $attempt, ')
          ..write('nextAt: $nextAt, ')
          ..write('state: $state, ')
          ..write('remoteJobId: $remoteJobId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, cardId, contentHash, steps, attempt, nextAt, state, remoteJobId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxJobRow &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.contentHash == this.contentHash &&
          other.steps == this.steps &&
          other.attempt == this.attempt &&
          other.nextAt == this.nextAt &&
          other.state == this.state &&
          other.remoteJobId == this.remoteJobId &&
          other.createdAt == this.createdAt);
}

class OutboxJobsCompanion extends UpdateCompanion<OutboxJobRow> {
  final Value<String> id;
  final Value<String> cardId;
  final Value<String> contentHash;
  final Value<List<String>> steps;
  final Value<int> attempt;
  final Value<DateTime> nextAt;
  final Value<String> state;
  final Value<String?> remoteJobId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const OutboxJobsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.steps = const Value.absent(),
    this.attempt = const Value.absent(),
    this.nextAt = const Value.absent(),
    this.state = const Value.absent(),
    this.remoteJobId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxJobsCompanion.insert({
    required String id,
    required String cardId,
    required String contentHash,
    required List<String> steps,
    this.attempt = const Value.absent(),
    required DateTime nextAt,
    this.state = const Value.absent(),
    this.remoteJobId = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cardId = Value(cardId),
       contentHash = Value(contentHash),
       steps = Value(steps),
       nextAt = Value(nextAt),
       createdAt = Value(createdAt);
  static Insertable<OutboxJobRow> custom({
    Expression<String>? id,
    Expression<String>? cardId,
    Expression<String>? contentHash,
    Expression<String>? steps,
    Expression<int>? attempt,
    Expression<int>? nextAt,
    Expression<String>? state,
    Expression<String>? remoteJobId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (contentHash != null) 'content_hash': contentHash,
      if (steps != null) 'steps': steps,
      if (attempt != null) 'attempt': attempt,
      if (nextAt != null) 'next_at': nextAt,
      if (state != null) 'state': state,
      if (remoteJobId != null) 'remote_job_id': remoteJobId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxJobsCompanion copyWith({
    Value<String>? id,
    Value<String>? cardId,
    Value<String>? contentHash,
    Value<List<String>>? steps,
    Value<int>? attempt,
    Value<DateTime>? nextAt,
    Value<String>? state,
    Value<String?>? remoteJobId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return OutboxJobsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      contentHash: contentHash ?? this.contentHash,
      steps: steps ?? this.steps,
      attempt: attempt ?? this.attempt,
      nextAt: nextAt ?? this.nextAt,
      state: state ?? this.state,
      remoteJobId: remoteJobId ?? this.remoteJobId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (steps.present) {
      map['steps'] = Variable<String>($OutboxJobsTable.$convertersteps.toSql(steps.value));
    }
    if (attempt.present) {
      map['attempt'] = Variable<int>(attempt.value);
    }
    if (nextAt.present) {
      map['next_at'] = Variable<int>($OutboxJobsTable.$converternextAt.toSql(nextAt.value));
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (remoteJobId.present) {
      map['remote_job_id'] = Variable<String>(remoteJobId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $OutboxJobsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxJobsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('contentHash: $contentHash, ')
          ..write('steps: $steps, ')
          ..write('attempt: $attempt, ')
          ..write('nextAt: $nextAt, ')
          ..write('state: $state, ')
          ..write('remoteJobId: $remoteJobId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$VesperDatabase extends GeneratedDatabase {
  _$VesperDatabase(QueryExecutor e) : super(e);
  $VesperDatabaseManager get managers => $VesperDatabaseManager(this);
  late final CardsFts cardsFts = CardsFts(this);
  late final $CardsTable cards = $CardsTable(this);
  late final Index cardsExpiresAt = Index(
    'cards_expires_at',
    'CREATE INDEX cards_expires_at ON cards (expires_at) WHERE expires_at IS NOT NULL',
  );
  late final Index cardsCreatedAt = Index(
    'cards_created_at',
    'CREATE INDEX cards_created_at ON cards (created_at)',
  );
  late final Index cardsLastInteractedAt = Index(
    'cards_last_interacted_at',
    'CREATE INDEX cards_last_interacted_at ON cards (last_interacted_at)',
  );
  late final $MediaTable media = $MediaTable(this);
  late final $RawInputsTable rawInputs = $RawInputsTable(this);
  late final Index rawInputsCard = Index(
    'raw_inputs_card',
    'CREATE INDEX raw_inputs_card ON raw_inputs (card_id)',
  );
  late final $ActionItemsTable actionItems = $ActionItemsTable(this);
  late final Index actionItemsSource = Index(
    'action_items_source',
    'CREATE INDEX action_items_source ON action_items (source_card_id)',
  );
  late final Index actionItemsDue = Index(
    'action_items_due',
    'CREATE INDEX action_items_due ON action_items (due_date) WHERE due_date IS NOT NULL',
  );
  late final $NotificationsTable notifications = $NotificationsTable(this);
  late final Index notificationsScheduled = Index(
    'notifications_scheduled',
    'CREATE INDEX notifications_scheduled ON notifications (scheduled_for)',
  );
  late final $DossiersTable dossiers = $DossiersTable(this);
  late final $DossierMentionsTable dossierMentions = $DossierMentionsTable(this);
  late final Index dossierMentionsCard = Index(
    'dossier_mentions_card',
    'CREATE INDEX dossier_mentions_card ON dossier_mentions (card_id)',
  );
  late final $EmbeddingsTable embeddings = $EmbeddingsTable(this);
  late final $ThreadsTable threads = $ThreadsTable(this);
  late final $MicroStepsTable microSteps = $MicroStepsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $OutboxJobsTable outboxJobs = $OutboxJobsTable(this);
  late final Index outboxDue = Index(
    'outbox_due',
    'CREATE INDEX outbox_due ON outbox_jobs (state, next_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cardsFts,
    cards,
    cardsExpiresAt,
    cardsCreatedAt,
    cardsLastInteractedAt,
    media,
    rawInputs,
    rawInputsCard,
    actionItems,
    actionItemsSource,
    actionItemsDue,
    notifications,
    notificationsScheduled,
    dossiers,
    dossierMentions,
    dossierMentionsCard,
    embeddings,
    threads,
    microSteps,
    settings,
    outboxJobs,
    outboxDue,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('cards', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('raw_inputs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('action_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('notifications', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('dossiers', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('dossier_mentions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('dossier_mentions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('embeddings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('threads', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('threads', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('action_items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('micro_steps', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('cards', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('outbox_jobs', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $CardsFtsCreateCompanionBuilder = CardsFtsCompanion Function({
  required String cardId,
  required String headline,
  required String body,
  required String transcript,
  required String ocr,
  required String snapshot,
  required String tags,
  required String entities,
  required String stamp,
  Value<int> rowid,
});
typedef $CardsFtsUpdateCompanionBuilder = CardsFtsCompanion Function({
  Value<String> cardId,
  Value<String> headline,
  Value<String> body,
  Value<String> transcript,
  Value<String> ocr,
  Value<String> snapshot,
  Value<String> tags,
  Value<String> entities,
  Value<String> stamp,
  Value<int> rowid,
});

class $CardsFtsFilterComposer extends Composer<_$VesperDatabase, CardsFts> {
  $CardsFtsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get transcript =>
      $composableBuilder(column: $table.transcript, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ocr =>
      $composableBuilder(column: $table.ocr, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entities =>
      $composableBuilder(column: $table.entities, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stamp =>
      $composableBuilder(column: $table.stamp, builder: (column) => ColumnFilters(column));
}

class $CardsFtsOrderingComposer extends Composer<_$VesperDatabase, CardsFts> {
  $CardsFtsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get transcript =>
      $composableBuilder(column: $table.transcript, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ocr =>
      $composableBuilder(column: $table.ocr, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entities =>
      $composableBuilder(column: $table.entities, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stamp =>
      $composableBuilder(column: $table.stamp, builder: (column) => ColumnOrderings(column));
}

class $CardsFtsAnnotationComposer extends Composer<_$VesperDatabase, CardsFts> {
  $CardsFtsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get transcript =>
      $composableBuilder(column: $table.transcript, builder: (column) => column);

  GeneratedColumn<String> get ocr =>
      $composableBuilder(column: $table.ocr, builder: (column) => column);

  GeneratedColumn<String> get snapshot =>
      $composableBuilder(column: $table.snapshot, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<String> get entities =>
      $composableBuilder(column: $table.entities, builder: (column) => column);

  GeneratedColumn<String> get stamp =>
      $composableBuilder(column: $table.stamp, builder: (column) => column);
}

class $CardsFtsTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          CardsFts,
          CardsFt,
          $CardsFtsFilterComposer,
          $CardsFtsOrderingComposer,
          $CardsFtsAnnotationComposer,
          $CardsFtsCreateCompanionBuilder,
          $CardsFtsUpdateCompanionBuilder,
          (CardsFt, BaseReferences<_$VesperDatabase, CardsFts, CardsFt>),
          CardsFt,
          PrefetchHooks Function()
        > {
  $CardsFtsTableManager(_$VesperDatabase db, CardsFts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $CardsFtsFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $CardsFtsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $CardsFtsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<String> headline = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String> transcript = const Value.absent(),
                Value<String> ocr = const Value.absent(),
                Value<String> snapshot = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<String> entities = const Value.absent(),
                Value<String> stamp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CardsFtsCompanion(
                cardId: cardId,
                headline: headline,
                body: body,
                transcript: transcript,
                ocr: ocr,
                snapshot: snapshot,
                tags: tags,
                entities: entities,
                stamp: stamp,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required String headline,
                required String body,
                required String transcript,
                required String ocr,
                required String snapshot,
                required String tags,
                required String entities,
                required String stamp,
                Value<int> rowid = const Value.absent(),
              }) => CardsFtsCompanion.insert(
                cardId: cardId,
                headline: headline,
                body: body,
                transcript: transcript,
                ocr: ocr,
                snapshot: snapshot,
                tags: tags,
                entities: entities,
                stamp: stamp,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CardsFts, CardsFt>(table),
                  BaseReferences<_$VesperDatabase, CardsFts, CardsFt>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CardsFtsProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      CardsFts,
      CardsFt,
      $CardsFtsFilterComposer,
      $CardsFtsOrderingComposer,
      $CardsFtsAnnotationComposer,
      $CardsFtsCreateCompanionBuilder,
      $CardsFtsUpdateCompanionBuilder,
      (CardsFt, BaseReferences<_$VesperDatabase, CardsFts, CardsFt>),
      CardsFt,
      PrefetchHooks Function()
    >;
typedef $$CardsTableCreateCompanionBuilder = CardsCompanion Function({
  required String id,
  required DateTime createdAt,
  required DateTime lastInteractedAt,
  Value<bool> isPinned,
  Value<DateTime?> expiresAt,
  required String digestionStatus,
  required String digestionMode,
  Value<String?> headline,
  Value<String?> summary,
  required List<String> modalities,
  Value<String?> brainDumpParentId,
  required Map<String, Object?> contextStamp,
  required Map<String, Object?> derived,
  Value<int> rowid,
});
typedef $$CardsTableUpdateCompanionBuilder = CardsCompanion Function({
  Value<String> id,
  Value<DateTime> createdAt,
  Value<DateTime> lastInteractedAt,
  Value<bool> isPinned,
  Value<DateTime?> expiresAt,
  Value<String> digestionStatus,
  Value<String> digestionMode,
  Value<String?> headline,
  Value<String?> summary,
  Value<List<String>> modalities,
  Value<String?> brainDumpParentId,
  Value<Map<String, Object?>> contextStamp,
  Value<Map<String, Object?>> derived,
  Value<int> rowid,
});

final class $$CardsTableReferences extends BaseReferences<_$VesperDatabase, $CardsTable, CardRow> {
  $$CardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _brainDumpParentIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('cards__brain_dump_parent_id__cards__id');

  $$CardsTableProcessedTableManager? get brainDumpParentId {
    final $_column = $_itemColumn<String>('brain_dump_parent_id');
    if ($_column == null) return null;
    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_brainDumpParentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$RawInputsTable, List<RawInputRow>> _rawInputsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.rawInputs, aliasName: 'cards__id__raw_inputs__card_id');

  $$RawInputsTableProcessedTableManager get rawInputsRefs {
    final manager = $$RawInputsTableTableManager(
      $_db,
      $_db.rawInputs,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_rawInputsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ActionItemsTable, List<ActionItemRow>> _actionItemsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.actionItems,
    aliasName: 'cards__id__action_items__source_card_id',
  );

  $$ActionItemsTableProcessedTableManager get actionItemsRefs {
    final manager = $$ActionItemsTableTableManager(
      $_db,
      $_db.actionItems,
    ).filter((f) => f.sourceCardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_actionItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$NotificationsTable, List<NotificationRow>> _notificationsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.notifications,
    aliasName: 'cards__id__notifications__source_card_id',
  );

  $$NotificationsTableProcessedTableManager get notificationsRefs {
    final manager = $$NotificationsTableTableManager(
      $_db,
      $_db.notifications,
    ).filter((f) => f.sourceCardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_notificationsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$DossierMentionsTable, List<DossierMentionRow>>
  _dossierMentionsRefsTable(_$VesperDatabase db) => MultiTypedResultKey.fromTable(
    db.dossierMentions,
    aliasName: 'cards__id__dossier_mentions__card_id',
  );

  $$DossierMentionsTableProcessedTableManager get dossierMentionsRefs {
    final manager = $$DossierMentionsTableTableManager(
      $_db,
      $_db.dossierMentions,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dossierMentionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$EmbeddingsTable, List<EmbeddingRow>> _embeddingsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.embeddings, aliasName: 'cards__id__embeddings__card_id');

  $$EmbeddingsTableProcessedTableManager get embeddingsRefs {
    final manager = $$EmbeddingsTableTableManager(
      $_db,
      $_db.embeddings,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_embeddingsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ThreadsTable, List<ThreadRow>> _threadsAsATable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.threads, aliasName: 'cards__id__threads__a_id');

  $$ThreadsTableProcessedTableManager get threadsAsA {
    final manager = $$ThreadsTableTableManager(
      $_db,
      $_db.threads,
    ).filter((f) => f.aId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_threadsAsATable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ThreadsTable, List<ThreadRow>> _threadsAsBTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.threads, aliasName: 'cards__id__threads__b_id');

  $$ThreadsTableProcessedTableManager get threadsAsB {
    final manager = $$ThreadsTableTableManager(
      $_db,
      $_db.threads,
    ).filter((f) => f.bId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_threadsAsBTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OutboxJobsTable, List<OutboxJobRow>> _outboxJobsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.outboxJobs, aliasName: 'cards__id__outbox_jobs__card_id');

  $$OutboxJobsTableProcessedTableManager get outboxJobsRefs {
    final manager = $$OutboxJobsTableTableManager(
      $_db,
      $_db.outboxJobs,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_outboxJobsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CardsTableFilterComposer extends Composer<_$VesperDatabase, $CardsTable> {
  $$CardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastInteractedAt =>
      $composableBuilder(
        column: $table.lastInteractedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get digestionStatus => $composableBuilder(
    column: $table.digestionStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get digestionMode =>
      $composableBuilder(column: $table.digestionMode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get modalities =>
      $composableBuilder(
        column: $table.modalities,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String>
  get contextStamp => $composableBuilder(
    column: $table.contextStamp,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String> get derived =>
      $composableBuilder(
        column: $table.derived,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$CardsTableFilterComposer get brainDumpParentId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brainDumpParentId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> rawInputsRefs(Expression<bool> Function($$RawInputsTableFilterComposer f) f) {
    final $$RawInputsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawInputs,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RawInputsTableFilterComposer(
            $db: $db,
            $table: $db.rawInputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> actionItemsRefs(
    Expression<bool> Function($$ActionItemsTableFilterComposer f) f,
  ) {
    final $$ActionItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.actionItems,
      getReferencedColumn: (t) => t.sourceCardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActionItemsTableFilterComposer(
            $db: $db,
            $table: $db.actionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> notificationsRefs(
    Expression<bool> Function($$NotificationsTableFilterComposer f) f,
  ) {
    final $$NotificationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notifications,
      getReferencedColumn: (t) => t.sourceCardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotificationsTableFilterComposer(
            $db: $db,
            $table: $db.notifications,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dossierMentionsRefs(
    Expression<bool> Function($$DossierMentionsTableFilterComposer f) f,
  ) {
    final $$DossierMentionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dossierMentions,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossierMentionsTableFilterComposer(
            $db: $db,
            $table: $db.dossierMentions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> embeddingsRefs(Expression<bool> Function($$EmbeddingsTableFilterComposer f) f) {
    final $$EmbeddingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.embeddings,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EmbeddingsTableFilterComposer(
            $db: $db,
            $table: $db.embeddings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> threadsAsA(Expression<bool> Function($$ThreadsTableFilterComposer f) f) {
    final $$ThreadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.threads,
      getReferencedColumn: (t) => t.aId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ThreadsTableFilterComposer(
            $db: $db,
            $table: $db.threads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> threadsAsB(Expression<bool> Function($$ThreadsTableFilterComposer f) f) {
    final $$ThreadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.threads,
      getReferencedColumn: (t) => t.bId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ThreadsTableFilterComposer(
            $db: $db,
            $table: $db.threads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outboxJobsRefs(Expression<bool> Function($$OutboxJobsTableFilterComposer f) f) {
    final $$OutboxJobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outboxJobs,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OutboxJobsTableFilterComposer(
            $db: $db,
            $table: $db.outboxJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableOrderingComposer extends Composer<_$VesperDatabase, $CardsTable> {
  $$CardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastInteractedAt => $composableBuilder(
    column: $table.lastInteractedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get digestionStatus => $composableBuilder(
    column: $table.digestionStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get digestionMode => $composableBuilder(
    column: $table.digestionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get modalities =>
      $composableBuilder(column: $table.modalities, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contextStamp =>
      $composableBuilder(column: $table.contextStamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get derived =>
      $composableBuilder(column: $table.derived, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get brainDumpParentId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brainDumpParentId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableAnnotationComposer extends Composer<_$VesperDatabase, $CardsTable> {
  $$CardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get lastInteractedAt =>
      $composableBuilder(column: $table.lastInteractedAt, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<String> get digestionStatus =>
      $composableBuilder(column: $table.digestionStatus, builder: (column) => column);

  GeneratedColumn<String> get digestionMode =>
      $composableBuilder(column: $table.digestionMode, builder: (column) => column);

  GeneratedColumn<String> get headline =>
      $composableBuilder(column: $table.headline, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get modalities =>
      $composableBuilder(column: $table.modalities, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get contextStamp =>
      $composableBuilder(column: $table.contextStamp, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get derived =>
      $composableBuilder(column: $table.derived, builder: (column) => column);

  $$CardsTableAnnotationComposer get brainDumpParentId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.brainDumpParentId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> rawInputsRefs<T extends Object>(
    Expression<T> Function($$RawInputsTableAnnotationComposer a) f,
  ) {
    final $$RawInputsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawInputs,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RawInputsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawInputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> actionItemsRefs<T extends Object>(
    Expression<T> Function($$ActionItemsTableAnnotationComposer a) f,
  ) {
    final $$ActionItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.actionItems,
      getReferencedColumn: (t) => t.sourceCardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActionItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.actionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> notificationsRefs<T extends Object>(
    Expression<T> Function($$NotificationsTableAnnotationComposer a) f,
  ) {
    final $$NotificationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notifications,
      getReferencedColumn: (t) => t.sourceCardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$NotificationsTableAnnotationComposer(
            $db: $db,
            $table: $db.notifications,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dossierMentionsRefs<T extends Object>(
    Expression<T> Function($$DossierMentionsTableAnnotationComposer a) f,
  ) {
    final $$DossierMentionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dossierMentions,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossierMentionsTableAnnotationComposer(
            $db: $db,
            $table: $db.dossierMentions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> embeddingsRefs<T extends Object>(
    Expression<T> Function($$EmbeddingsTableAnnotationComposer a) f,
  ) {
    final $$EmbeddingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.embeddings,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EmbeddingsTableAnnotationComposer(
            $db: $db,
            $table: $db.embeddings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> threadsAsA<T extends Object>(
    Expression<T> Function($$ThreadsTableAnnotationComposer a) f,
  ) {
    final $$ThreadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.threads,
      getReferencedColumn: (t) => t.aId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ThreadsTableAnnotationComposer(
            $db: $db,
            $table: $db.threads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> threadsAsB<T extends Object>(
    Expression<T> Function($$ThreadsTableAnnotationComposer a) f,
  ) {
    final $$ThreadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.threads,
      getReferencedColumn: (t) => t.bId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ThreadsTableAnnotationComposer(
            $db: $db,
            $table: $db.threads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> outboxJobsRefs<T extends Object>(
    Expression<T> Function($$OutboxJobsTableAnnotationComposer a) f,
  ) {
    final $$OutboxJobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outboxJobs,
      getReferencedColumn: (t) => t.cardId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OutboxJobsTableAnnotationComposer(
            $db: $db,
            $table: $db.outboxJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $CardsTable,
          CardRow,
          $$CardsTableFilterComposer,
          $$CardsTableOrderingComposer,
          $$CardsTableAnnotationComposer,
          $$CardsTableCreateCompanionBuilder,
          $$CardsTableUpdateCompanionBuilder,
          (CardRow, $$CardsTableReferences),
          CardRow,
          PrefetchHooks Function({
            bool brainDumpParentId,
            bool rawInputsRefs,
            bool actionItemsRefs,
            bool notificationsRefs,
            bool dossierMentionsRefs,
            bool embeddingsRefs,
            bool threadsAsA,
            bool threadsAsB,
            bool outboxJobsRefs,
          })
        > {
  $$CardsTableTableManager(_$VesperDatabase db, $CardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> lastInteractedAt = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                Value<String> digestionStatus = const Value.absent(),
                Value<String> digestionMode = const Value.absent(),
                Value<String?> headline = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<List<String>> modalities = const Value.absent(),
                Value<String?> brainDumpParentId = const Value.absent(),
                Value<Map<String, Object?>> contextStamp = const Value.absent(),
                Value<Map<String, Object?>> derived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CardsCompanion(
                id: id,
                createdAt: createdAt,
                lastInteractedAt: lastInteractedAt,
                isPinned: isPinned,
                expiresAt: expiresAt,
                digestionStatus: digestionStatus,
                digestionMode: digestionMode,
                headline: headline,
                summary: summary,
                modalities: modalities,
                brainDumpParentId: brainDumpParentId,
                contextStamp: contextStamp,
                derived: derived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime createdAt,
                required DateTime lastInteractedAt,
                Value<bool> isPinned = const Value.absent(),
                Value<DateTime?> expiresAt = const Value.absent(),
                required String digestionStatus,
                required String digestionMode,
                Value<String?> headline = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                required List<String> modalities,
                Value<String?> brainDumpParentId = const Value.absent(),
                required Map<String, Object?> contextStamp,
                required Map<String, Object?> derived,
                Value<int> rowid = const Value.absent(),
              }) => CardsCompanion.insert(
                id: id,
                createdAt: createdAt,
                lastInteractedAt: lastInteractedAt,
                isPinned: isPinned,
                expiresAt: expiresAt,
                digestionStatus: digestionStatus,
                digestionMode: digestionMode,
                headline: headline,
                summary: summary,
                modalities: modalities,
                brainDumpParentId: brainDumpParentId,
                contextStamp: contextStamp,
                derived: derived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CardsTable, CardRow>(table),
                  $$CardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                brainDumpParentId = false,
                rawInputsRefs = false,
                actionItemsRefs = false,
                notificationsRefs = false,
                dossierMentionsRefs = false,
                embeddingsRefs = false,
                threadsAsA = false,
                threadsAsB = false,
                outboxJobsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (rawInputsRefs) db.rawInputs,
                    if (actionItemsRefs) db.actionItems,
                    if (notificationsRefs) db.notifications,
                    if (dossierMentionsRefs) db.dossierMentions,
                    if (embeddingsRefs) db.embeddings,
                    if (threadsAsA) db.threads,
                    if (threadsAsB) db.threads,
                    if (outboxJobsRefs) db.outboxJobs,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (brainDumpParentId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.brainDumpParentId,
                            referencedTable: $$CardsTableReferences._brainDumpParentIdTable(db),
                            referencedColumn: $$CardsTableReferences._brainDumpParentIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (rawInputsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          RawInputRow,
                          $RawInputsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._rawInputsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).rawInputsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'card_id',
                          typedResults: items,
                        ),
                      if (actionItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          ActionItemRow,
                          $ActionItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._actionItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).actionItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'source_card_id',
                          typedResults: items,
                        ),
                      if (notificationsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          NotificationRow,
                          $NotificationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._notificationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).notificationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'source_card_id',
                          typedResults: items,
                        ),
                      if (dossierMentionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          DossierMentionRow,
                          $DossierMentionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._dossierMentionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).dossierMentionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'card_id',
                          typedResults: items,
                        ),
                      if (embeddingsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          EmbeddingRow,
                          $EmbeddingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._embeddingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).embeddingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'card_id',
                          typedResults: items,
                        ),
                      if (threadsAsA)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          ThreadRow,
                          $ThreadsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._threadsAsATable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).threadsAsA,
                          currentColumn: 'id',
                          referencedColumn: 'a_id',
                          typedResults: items,
                        ),
                      if (threadsAsB)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          ThreadRow,
                          $ThreadsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._threadsAsBTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).threadsAsB,
                          currentColumn: 'id',
                          referencedColumn: 'b_id',
                          typedResults: items,
                        ),
                      if (outboxJobsRefs)
                        await $_getPrefetchedDataByColumns<
                          CardRow,
                          $CardsTable,
                          OutboxJobRow,
                          $OutboxJobsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CardsTableReferences._outboxJobsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CardsTableReferences(db, table, p0).outboxJobsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'card_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CardsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $CardsTable,
      CardRow,
      $$CardsTableFilterComposer,
      $$CardsTableOrderingComposer,
      $$CardsTableAnnotationComposer,
      $$CardsTableCreateCompanionBuilder,
      $$CardsTableUpdateCompanionBuilder,
      (CardRow, $$CardsTableReferences),
      CardRow,
      PrefetchHooks Function({
        bool brainDumpParentId,
        bool rawInputsRefs,
        bool actionItemsRefs,
        bool notificationsRefs,
        bool dossierMentionsRefs,
        bool embeddingsRefs,
        bool threadsAsA,
        bool threadsAsB,
        bool outboxJobsRefs,
      })
    >;
typedef $$MediaTableCreateCompanionBuilder = MediaCompanion Function({
  required String id,
  required String mime,
  required String sha256,
  required int byteLength,
  Value<Uint8List?> bytes,
  Value<String?> path,
  Value<int?> width,
  Value<int?> height,
  Value<double?> durationSec,
  required DateTime createdAt,
  Value<Uint8List?> peaks,
  Value<int> rowid,
});
typedef $$MediaTableUpdateCompanionBuilder = MediaCompanion Function({
  Value<String> id,
  Value<String> mime,
  Value<String> sha256,
  Value<int> byteLength,
  Value<Uint8List?> bytes,
  Value<String?> path,
  Value<int?> width,
  Value<int?> height,
  Value<double?> durationSec,
  Value<DateTime> createdAt,
  Value<Uint8List?> peaks,
  Value<int> rowid,
});

final class $$MediaTableReferences extends BaseReferences<_$VesperDatabase, $MediaTable, MediaRow> {
  $$MediaTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RawInputsTable, List<RawInputRow>> _rawInputsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(db.rawInputs, aliasName: 'media__id__raw_inputs__media_id');

  $$RawInputsTableProcessedTableManager get rawInputsRefs {
    final manager = $$RawInputsTableTableManager(
      $_db,
      $_db.rawInputs,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_rawInputsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MediaTableFilterComposer extends Composer<_$VesperDatabase, $MediaTable> {
  $$MediaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get byteLength =>
      $composableBuilder(column: $table.byteLength, builder: (column) => ColumnFilters(column));

  ColumnFilters<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<Uint8List> get peaks =>
      $composableBuilder(column: $table.peaks, builder: (column) => ColumnFilters(column));

  Expression<bool> rawInputsRefs(Expression<bool> Function($$RawInputsTableFilterComposer f) f) {
    final $$RawInputsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawInputs,
      getReferencedColumn: (t) => t.mediaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RawInputsTableFilterComposer(
            $db: $db,
            $table: $db.rawInputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaTableOrderingComposer extends Composer<_$VesperDatabase, $MediaTable> {
  $$MediaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get byteLength =>
      $composableBuilder(column: $table.byteLength, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<Uint8List> get peaks =>
      $composableBuilder(column: $table.peaks, builder: (column) => ColumnOrderings(column));
}

class $$MediaTableAnnotationComposer extends Composer<_$VesperDatabase, $MediaTable> {
  $$MediaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get byteLength =>
      $composableBuilder(column: $table.byteLength, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<Uint8List> get peaks =>
      $composableBuilder(column: $table.peaks, builder: (column) => column);

  Expression<T> rawInputsRefs<T extends Object>(
    Expression<T> Function($$RawInputsTableAnnotationComposer a) f,
  ) {
    final $$RawInputsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawInputs,
      getReferencedColumn: (t) => t.mediaId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RawInputsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawInputs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $MediaTable,
          MediaRow,
          $$MediaTableFilterComposer,
          $$MediaTableOrderingComposer,
          $$MediaTableAnnotationComposer,
          $$MediaTableCreateCompanionBuilder,
          $$MediaTableUpdateCompanionBuilder,
          (MediaRow, $$MediaTableReferences),
          MediaRow,
          PrefetchHooks Function({bool rawInputsRefs})
        > {
  $$MediaTableTableManager(_$VesperDatabase db, $MediaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MediaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MediaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MediaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> mime = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> byteLength = const Value.absent(),
                Value<Uint8List?> bytes = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<double?> durationSec = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<Uint8List?> peaks = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaCompanion(
                id: id,
                mime: mime,
                sha256: sha256,
                byteLength: byteLength,
                bytes: bytes,
                path: path,
                width: width,
                height: height,
                durationSec: durationSec,
                createdAt: createdAt,
                peaks: peaks,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String mime,
                required String sha256,
                required int byteLength,
                Value<Uint8List?> bytes = const Value.absent(),
                Value<String?> path = const Value.absent(),
                Value<int?> width = const Value.absent(),
                Value<int?> height = const Value.absent(),
                Value<double?> durationSec = const Value.absent(),
                required DateTime createdAt,
                Value<Uint8List?> peaks = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaCompanion.insert(
                id: id,
                mime: mime,
                sha256: sha256,
                byteLength: byteLength,
                bytes: bytes,
                path: path,
                width: width,
                height: height,
                durationSec: durationSec,
                createdAt: createdAt,
                peaks: peaks,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaTable, MediaRow>(table),
                  $$MediaTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({rawInputsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (rawInputsRefs) db.rawInputs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (rawInputsRefs)
                    await $_getPrefetchedDataByColumns<
                      MediaRow,
                      $MediaTable,
                      RawInputRow,
                      $RawInputsTable
                    >(
                      currentTable: table,
                      referencedTable: $$MediaTableReferences._rawInputsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$MediaTableReferences(db, table, p0).rawInputsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'media_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MediaTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $MediaTable,
      MediaRow,
      $$MediaTableFilterComposer,
      $$MediaTableOrderingComposer,
      $$MediaTableAnnotationComposer,
      $$MediaTableCreateCompanionBuilder,
      $$MediaTableUpdateCompanionBuilder,
      (MediaRow, $$MediaTableReferences),
      MediaRow,
      PrefetchHooks Function({bool rawInputsRefs})
    >;
typedef $$RawInputsTableCreateCompanionBuilder = RawInputsCompanion Function({
  required String id,
  required String cardId,
  required String kind,
  required int ord,
  Value<String?> body,
  Value<String?> mediaId,
  Value<String?> mime,
  Value<double?> durationSec,
  Value<String?> sourceUrl,
  Value<String?> fileName,
  Value<int> rowid,
});
typedef $$RawInputsTableUpdateCompanionBuilder = RawInputsCompanion Function({
  Value<String> id,
  Value<String> cardId,
  Value<String> kind,
  Value<int> ord,
  Value<String?> body,
  Value<String?> mediaId,
  Value<String?> mime,
  Value<double?> durationSec,
  Value<String?> sourceUrl,
  Value<String?> fileName,
  Value<int> rowid,
});

final class $$RawInputsTableReferences
    extends BaseReferences<_$VesperDatabase, $RawInputsTable, RawInputRow> {
  $$RawInputsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _cardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('raw_inputs__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<String>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $MediaTable _mediaIdTable(_$VesperDatabase db) =>
      db.media.createAlias('raw_inputs__media_id__media__id');

  $$MediaTableProcessedTableManager? get mediaId {
    final $_column = $_itemColumn<String>('media_id');
    if ($_column == null) return null;
    final manager = $$MediaTableTableManager(
      $_db,
      $_db.media,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RawInputsTableFilterComposer extends Composer<_$VesperDatabase, $RawInputsTable> {
  $$RawInputsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => ColumnFilters(column));

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaTableFilterComposer get mediaId {
    final $$MediaTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.media,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MediaTableFilterComposer(
            $db: $db,
            $table: $db.media,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawInputsTableOrderingComposer extends Composer<_$VesperDatabase, $RawInputsTable> {
  $$RawInputsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaTableOrderingComposer get mediaId {
    final $$MediaTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.media,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MediaTableOrderingComposer(
            $db: $db,
            $table: $db.media,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawInputsTableAnnotationComposer extends Composer<_$VesperDatabase, $RawInputsTable> {
  $$RawInputsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<double> get durationSec =>
      $composableBuilder(column: $table.durationSec, builder: (column) => column);

  GeneratedColumn<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaTableAnnotationComposer get mediaId {
    final $$MediaTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.media,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MediaTableAnnotationComposer(
            $db: $db,
            $table: $db.media,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawInputsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $RawInputsTable,
          RawInputRow,
          $$RawInputsTableFilterComposer,
          $$RawInputsTableOrderingComposer,
          $$RawInputsTableAnnotationComposer,
          $$RawInputsTableCreateCompanionBuilder,
          $$RawInputsTableUpdateCompanionBuilder,
          (RawInputRow, $$RawInputsTableReferences),
          RawInputRow,
          PrefetchHooks Function({bool cardId, bool mediaId})
        > {
  $$RawInputsTableTableManager(_$VesperDatabase db, $RawInputsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RawInputsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$RawInputsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawInputsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> ord = const Value.absent(),
                Value<String?> body = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<double?> durationSec = const Value.absent(),
                Value<String?> sourceUrl = const Value.absent(),
                Value<String?> fileName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RawInputsCompanion(
                id: id,
                cardId: cardId,
                kind: kind,
                ord: ord,
                body: body,
                mediaId: mediaId,
                mime: mime,
                durationSec: durationSec,
                sourceUrl: sourceUrl,
                fileName: fileName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cardId,
                required String kind,
                required int ord,
                Value<String?> body = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<String?> mime = const Value.absent(),
                Value<double?> durationSec = const Value.absent(),
                Value<String?> sourceUrl = const Value.absent(),
                Value<String?> fileName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RawInputsCompanion.insert(
                id: id,
                cardId: cardId,
                kind: kind,
                ord: ord,
                body: body,
                mediaId: mediaId,
                mime: mime,
                durationSec: durationSec,
                sourceUrl: sourceUrl,
                fileName: fileName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawInputsTable, RawInputRow>(table),
                  $$RawInputsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cardId = false, mediaId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cardId,
                        referencedTable: $$RawInputsTableReferences._cardIdTable(db),
                        referencedColumn: $$RawInputsTableReferences._cardIdTable(db).id,
                      ) as T;
                    }
                    if (mediaId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.mediaId,
                        referencedTable: $$RawInputsTableReferences._mediaIdTable(db),
                        referencedColumn: $$RawInputsTableReferences._mediaIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RawInputsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $RawInputsTable,
      RawInputRow,
      $$RawInputsTableFilterComposer,
      $$RawInputsTableOrderingComposer,
      $$RawInputsTableAnnotationComposer,
      $$RawInputsTableCreateCompanionBuilder,
      $$RawInputsTableUpdateCompanionBuilder,
      (RawInputRow, $$RawInputsTableReferences),
      RawInputRow,
      PrefetchHooks Function({bool cardId, bool mediaId})
    >;
typedef $$ActionItemsTableCreateCompanionBuilder = ActionItemsCompanion Function({
  required String id,
  required String sourceCardId,
  required String title,
  Value<String> contextSnippet,
  Value<DateTime?> dueDate,
  Value<String?> dueGranularity,
  required String status,
  Value<DateTime?> snoozedUntil,
  Value<DateTime?> completedAt,
  Value<bool> isGoal,
  required String origin,
  required List<String> appliedCommandIds,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ActionItemsTableUpdateCompanionBuilder = ActionItemsCompanion Function({
  Value<String> id,
  Value<String> sourceCardId,
  Value<String> title,
  Value<String> contextSnippet,
  Value<DateTime?> dueDate,
  Value<String?> dueGranularity,
  Value<String> status,
  Value<DateTime?> snoozedUntil,
  Value<DateTime?> completedAt,
  Value<bool> isGoal,
  Value<String> origin,
  Value<List<String>> appliedCommandIds,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ActionItemsTableReferences
    extends BaseReferences<_$VesperDatabase, $ActionItemsTable, ActionItemRow> {
  $$ActionItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _sourceCardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('action_items__source_card_id__cards__id');

  $$CardsTableProcessedTableManager get sourceCardId {
    final $_column = $_itemColumn<String>('source_card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceCardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$MicroStepsTable, List<MicroStepRow>> _microStepsRefsTable(
    _$VesperDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.microSteps,
    aliasName: 'action_items__id__micro_steps__action_item_id',
  );

  $$MicroStepsTableProcessedTableManager get microStepsRefs {
    final manager = $$MicroStepsTableTableManager(
      $_db,
      $_db.microSteps,
    ).filter((f) => f.actionItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_microStepsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ActionItemsTableFilterComposer extends Composer<_$VesperDatabase, $ActionItemsTable> {
  $$ActionItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contextSnippet =>
      $composableBuilder(column: $table.contextSnippet, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get dueGranularity =>
      $composableBuilder(column: $table.dueGranularity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isGoal =>
      $composableBuilder(column: $table.isGoal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get appliedCommandIds =>
      $composableBuilder(
        column: $table.appliedCommandIds,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$CardsTableFilterComposer get sourceCardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> microStepsRefs(Expression<bool> Function($$MicroStepsTableFilterComposer f) f) {
    final $$MicroStepsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.microSteps,
      getReferencedColumn: (t) => t.actionItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MicroStepsTableFilterComposer(
            $db: $db,
            $table: $db.microSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActionItemsTableOrderingComposer extends Composer<_$VesperDatabase, $ActionItemsTable> {
  $$ActionItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contextSnippet => $composableBuilder(
    column: $table.contextSnippet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dueGranularity => $composableBuilder(
    column: $table.dueGranularity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get snoozedUntil =>
      $composableBuilder(column: $table.snoozedUntil, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isGoal =>
      $composableBuilder(column: $table.isGoal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appliedCommandIds => $composableBuilder(
    column: $table.appliedCommandIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get sourceCardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActionItemsTableAnnotationComposer extends Composer<_$VesperDatabase, $ActionItemsTable> {
  $$ActionItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get contextSnippet =>
      $composableBuilder(column: $table.contextSnippet, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get dueGranularity =>
      $composableBuilder(column: $table.dueGranularity, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get snoozedUntil =>
      $composableBuilder(column: $table.snoozedUntil, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<bool> get isGoal =>
      $composableBuilder(column: $table.isGoal, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get appliedCommandIds =>
      $composableBuilder(column: $table.appliedCommandIds, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CardsTableAnnotationComposer get sourceCardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> microStepsRefs<T extends Object>(
    Expression<T> Function($$MicroStepsTableAnnotationComposer a) f,
  ) {
    final $$MicroStepsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.microSteps,
      getReferencedColumn: (t) => t.actionItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MicroStepsTableAnnotationComposer(
            $db: $db,
            $table: $db.microSteps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ActionItemsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $ActionItemsTable,
          ActionItemRow,
          $$ActionItemsTableFilterComposer,
          $$ActionItemsTableOrderingComposer,
          $$ActionItemsTableAnnotationComposer,
          $$ActionItemsTableCreateCompanionBuilder,
          $$ActionItemsTableUpdateCompanionBuilder,
          (ActionItemRow, $$ActionItemsTableReferences),
          ActionItemRow,
          PrefetchHooks Function({bool sourceCardId, bool microStepsRefs})
        > {
  $$ActionItemsTableTableManager(_$VesperDatabase db, $ActionItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ActionItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ActionItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sourceCardId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> contextSnippet = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> dueGranularity = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> snoozedUntil = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<bool> isGoal = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<List<String>> appliedCommandIds = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionItemsCompanion(
                id: id,
                sourceCardId: sourceCardId,
                title: title,
                contextSnippet: contextSnippet,
                dueDate: dueDate,
                dueGranularity: dueGranularity,
                status: status,
                snoozedUntil: snoozedUntil,
                completedAt: completedAt,
                isGoal: isGoal,
                origin: origin,
                appliedCommandIds: appliedCommandIds,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sourceCardId,
                required String title,
                Value<String> contextSnippet = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> dueGranularity = const Value.absent(),
                required String status,
                Value<DateTime?> snoozedUntil = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<bool> isGoal = const Value.absent(),
                required String origin,
                required List<String> appliedCommandIds,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ActionItemsCompanion.insert(
                id: id,
                sourceCardId: sourceCardId,
                title: title,
                contextSnippet: contextSnippet,
                dueDate: dueDate,
                dueGranularity: dueGranularity,
                status: status,
                snoozedUntil: snoozedUntil,
                completedAt: completedAt,
                isGoal: isGoal,
                origin: origin,
                appliedCommandIds: appliedCommandIds,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionItemsTable, ActionItemRow>(table),
                  $$ActionItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sourceCardId = false, microStepsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (microStepsRefs) db.microSteps],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sourceCardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sourceCardId,
                        referencedTable: $$ActionItemsTableReferences._sourceCardIdTable(db),
                        referencedColumn: $$ActionItemsTableReferences._sourceCardIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (microStepsRefs)
                    await $_getPrefetchedDataByColumns<
                      ActionItemRow,
                      $ActionItemsTable,
                      MicroStepRow,
                      $MicroStepsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ActionItemsTableReferences._microStepsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ActionItemsTableReferences(db, table, p0).microStepsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'action_item_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ActionItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $ActionItemsTable,
      ActionItemRow,
      $$ActionItemsTableFilterComposer,
      $$ActionItemsTableOrderingComposer,
      $$ActionItemsTableAnnotationComposer,
      $$ActionItemsTableCreateCompanionBuilder,
      $$ActionItemsTableUpdateCompanionBuilder,
      (ActionItemRow, $$ActionItemsTableReferences),
      ActionItemRow,
      PrefetchHooks Function({bool sourceCardId, bool microStepsRefs})
    >;
typedef $$NotificationsTableCreateCompanionBuilder = NotificationsCompanion Function({
  required String id,
  required String type,
  required String title,
  required String contextLine,
  required String sourceCardId,
  Value<List<String>?> relatedCardIds,
  required DateTime scheduledFor,
  Value<bool> read,
  Value<String?> dedupeKey,
  Value<int> rowid,
});
typedef $$NotificationsTableUpdateCompanionBuilder = NotificationsCompanion Function({
  Value<String> id,
  Value<String> type,
  Value<String> title,
  Value<String> contextLine,
  Value<String> sourceCardId,
  Value<List<String>?> relatedCardIds,
  Value<DateTime> scheduledFor,
  Value<bool> read,
  Value<String?> dedupeKey,
  Value<int> rowid,
});

final class $$NotificationsTableReferences
    extends BaseReferences<_$VesperDatabase, $NotificationsTable, NotificationRow> {
  $$NotificationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _sourceCardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('notifications__source_card_id__cards__id');

  $$CardsTableProcessedTableManager get sourceCardId {
    final $_column = $_itemColumn<String>('source_card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sourceCardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$NotificationsTableFilterComposer extends Composer<_$VesperDatabase, $NotificationsTable> {
  $$NotificationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contextLine =>
      $composableBuilder(column: $table.contextLine, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>?, List<String>, String> get relatedCardIds =>
      $composableBuilder(
        column: $table.relatedCardIds,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => ColumnFilters(column));

  $$CardsTableFilterComposer get sourceCardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableOrderingComposer extends Composer<_$VesperDatabase, $NotificationsTable> {
  $$NotificationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contextLine =>
      $composableBuilder(column: $table.contextLine, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relatedCardIds => $composableBuilder(
    column: $table.relatedCardIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledFor =>
      $composableBuilder(column: $table.scheduledFor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get sourceCardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableAnnotationComposer
    extends Composer<_$VesperDatabase, $NotificationsTable> {
  $$NotificationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get contextLine =>
      $composableBuilder(column: $table.contextLine, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>?, String> get relatedCardIds =>
      $composableBuilder(column: $table.relatedCardIds, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get scheduledFor =>
      $composableBuilder(column: $table.scheduledFor, builder: (column) => column);

  GeneratedColumn<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => column);

  GeneratedColumn<String> get dedupeKey =>
      $composableBuilder(column: $table.dedupeKey, builder: (column) => column);

  $$CardsTableAnnotationComposer get sourceCardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sourceCardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $NotificationsTable,
          NotificationRow,
          $$NotificationsTableFilterComposer,
          $$NotificationsTableOrderingComposer,
          $$NotificationsTableAnnotationComposer,
          $$NotificationsTableCreateCompanionBuilder,
          $$NotificationsTableUpdateCompanionBuilder,
          (NotificationRow, $$NotificationsTableReferences),
          NotificationRow,
          PrefetchHooks Function({bool sourceCardId})
        > {
  $$NotificationsTableTableManager(_$VesperDatabase db, $NotificationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NotificationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NotificationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> contextLine = const Value.absent(),
                Value<String> sourceCardId = const Value.absent(),
                Value<List<String>?> relatedCardIds = const Value.absent(),
                Value<DateTime> scheduledFor = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<String?> dedupeKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion(
                id: id,
                type: type,
                title: title,
                contextLine: contextLine,
                sourceCardId: sourceCardId,
                relatedCardIds: relatedCardIds,
                scheduledFor: scheduledFor,
                read: read,
                dedupeKey: dedupeKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String title,
                required String contextLine,
                required String sourceCardId,
                Value<List<String>?> relatedCardIds = const Value.absent(),
                required DateTime scheduledFor,
                Value<bool> read = const Value.absent(),
                Value<String?> dedupeKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationsCompanion.insert(
                id: id,
                type: type,
                title: title,
                contextLine: contextLine,
                sourceCardId: sourceCardId,
                relatedCardIds: relatedCardIds,
                scheduledFor: scheduledFor,
                read: read,
                dedupeKey: dedupeKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationsTable, NotificationRow>(table),
                  $$NotificationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sourceCardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sourceCardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sourceCardId,
                        referencedTable: $$NotificationsTableReferences._sourceCardIdTable(db),
                        referencedColumn: $$NotificationsTableReferences._sourceCardIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$NotificationsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $NotificationsTable,
      NotificationRow,
      $$NotificationsTableFilterComposer,
      $$NotificationsTableOrderingComposer,
      $$NotificationsTableAnnotationComposer,
      $$NotificationsTableCreateCompanionBuilder,
      $$NotificationsTableUpdateCompanionBuilder,
      (NotificationRow, $$NotificationsTableReferences),
      NotificationRow,
      PrefetchHooks Function({bool sourceCardId})
    >;
typedef $$DossiersTableCreateCompanionBuilder = DossiersCompanion Function({
  required String id,
  required String name,
  required List<String> aliases,
  required String traits,
  required List<String> openActionItemIds,
  required DateTime lastUpdatedAt,
  Value<int> rowid,
});
typedef $$DossiersTableUpdateCompanionBuilder = DossiersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<List<String>> aliases,
  Value<String> traits,
  Value<List<String>> openActionItemIds,
  Value<DateTime> lastUpdatedAt,
  Value<int> rowid,
});

final class $$DossiersTableReferences
    extends BaseReferences<_$VesperDatabase, $DossiersTable, DossierRow> {
  $$DossiersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DossierMentionsTable, List<DossierMentionRow>>
  _dossierMentionsRefsTable(_$VesperDatabase db) => MultiTypedResultKey.fromTable(
    db.dossierMentions,
    aliasName: 'dossiers__id__dossier_mentions__dossier_id',
  );

  $$DossierMentionsTableProcessedTableManager get dossierMentionsRefs {
    final manager = $$DossierMentionsTableTableManager(
      $_db,
      $_db.dossierMentions,
    ).filter((f) => f.dossierId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dossierMentionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$DossiersTableFilterComposer extends Composer<_$VesperDatabase, $DossiersTable> {
  $$DossiersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get aliases =>
      $composableBuilder(
        column: $table.aliases,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get traits =>
      $composableBuilder(column: $table.traits, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get openActionItemIds =>
      $composableBuilder(
        column: $table.openActionItemIds,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastUpdatedAt => $composableBuilder(
    column: $table.lastUpdatedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  Expression<bool> dossierMentionsRefs(
    Expression<bool> Function($$DossierMentionsTableFilterComposer f) f,
  ) {
    final $$DossierMentionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dossierMentions,
      getReferencedColumn: (t) => t.dossierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossierMentionsTableFilterComposer(
            $db: $db,
            $table: $db.dossierMentions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DossiersTableOrderingComposer extends Composer<_$VesperDatabase, $DossiersTable> {
  $$DossiersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get traits =>
      $composableBuilder(column: $table.traits, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get openActionItemIds => $composableBuilder(
    column: $table.openActionItemIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUpdatedAt => $composableBuilder(
    column: $table.lastUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DossiersTableAnnotationComposer extends Composer<_$VesperDatabase, $DossiersTable> {
  $$DossiersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => column);

  GeneratedColumn<String> get traits =>
      $composableBuilder(column: $table.traits, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get openActionItemIds =>
      $composableBuilder(column: $table.openActionItemIds, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get lastUpdatedAt =>
      $composableBuilder(column: $table.lastUpdatedAt, builder: (column) => column);

  Expression<T> dossierMentionsRefs<T extends Object>(
    Expression<T> Function($$DossierMentionsTableAnnotationComposer a) f,
  ) {
    final $$DossierMentionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dossierMentions,
      getReferencedColumn: (t) => t.dossierId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossierMentionsTableAnnotationComposer(
            $db: $db,
            $table: $db.dossierMentions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DossiersTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $DossiersTable,
          DossierRow,
          $$DossiersTableFilterComposer,
          $$DossiersTableOrderingComposer,
          $$DossiersTableAnnotationComposer,
          $$DossiersTableCreateCompanionBuilder,
          $$DossiersTableUpdateCompanionBuilder,
          (DossierRow, $$DossiersTableReferences),
          DossierRow,
          PrefetchHooks Function({bool dossierMentionsRefs})
        > {
  $$DossiersTableTableManager(_$VesperDatabase db, $DossiersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DossiersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DossiersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DossiersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<List<String>> aliases = const Value.absent(),
                Value<String> traits = const Value.absent(),
                Value<List<String>> openActionItemIds = const Value.absent(),
                Value<DateTime> lastUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DossiersCompanion(
                id: id,
                name: name,
                aliases: aliases,
                traits: traits,
                openActionItemIds: openActionItemIds,
                lastUpdatedAt: lastUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required List<String> aliases,
                required String traits,
                required List<String> openActionItemIds,
                required DateTime lastUpdatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DossiersCompanion.insert(
                id: id,
                name: name,
                aliases: aliases,
                traits: traits,
                openActionItemIds: openActionItemIds,
                lastUpdatedAt: lastUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DossiersTable, DossierRow>(table),
                  $$DossiersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dossierMentionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (dossierMentionsRefs) db.dossierMentions],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (dossierMentionsRefs)
                    await $_getPrefetchedDataByColumns<
                      DossierRow,
                      $DossiersTable,
                      DossierMentionRow,
                      $DossierMentionsTable
                    >(
                      currentTable: table,
                      referencedTable: $$DossiersTableReferences._dossierMentionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DossiersTableReferences(db, table, p0).dossierMentionsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'dossier_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DossiersTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $DossiersTable,
      DossierRow,
      $$DossiersTableFilterComposer,
      $$DossiersTableOrderingComposer,
      $$DossiersTableAnnotationComposer,
      $$DossiersTableCreateCompanionBuilder,
      $$DossiersTableUpdateCompanionBuilder,
      (DossierRow, $$DossiersTableReferences),
      DossierRow,
      PrefetchHooks Function({bool dossierMentionsRefs})
    >;
typedef $$DossierMentionsTableCreateCompanionBuilder = DossierMentionsCompanion Function({
  required String dossierId,
  required String cardId,
  Value<int> rowid,
});
typedef $$DossierMentionsTableUpdateCompanionBuilder = DossierMentionsCompanion Function({
  Value<String> dossierId,
  Value<String> cardId,
  Value<int> rowid,
});

final class $$DossierMentionsTableReferences
    extends BaseReferences<_$VesperDatabase, $DossierMentionsTable, DossierMentionRow> {
  $$DossierMentionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DossiersTable _dossierIdTable(_$VesperDatabase db) =>
      db.dossiers.createAlias('dossier_mentions__dossier_id__dossiers__id');

  $$DossiersTableProcessedTableManager get dossierId {
    final $_column = $_itemColumn<String>('dossier_id')!;

    final manager = $$DossiersTableTableManager(
      $_db,
      $_db.dossiers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_dossierIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CardsTable _cardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('dossier_mentions__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<String>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$DossierMentionsTableFilterComposer
    extends Composer<_$VesperDatabase, $DossierMentionsTable> {
  $$DossierMentionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DossiersTableFilterComposer get dossierId {
    final $$DossiersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dossierId,
      referencedTable: $db.dossiers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossiersTableFilterComposer(
            $db: $db,
            $table: $db.dossiers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DossierMentionsTableOrderingComposer
    extends Composer<_$VesperDatabase, $DossierMentionsTable> {
  $$DossierMentionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DossiersTableOrderingComposer get dossierId {
    final $$DossiersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dossierId,
      referencedTable: $db.dossiers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossiersTableOrderingComposer(
            $db: $db,
            $table: $db.dossiers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DossierMentionsTableAnnotationComposer
    extends Composer<_$VesperDatabase, $DossierMentionsTable> {
  $$DossierMentionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DossiersTableAnnotationComposer get dossierId {
    final $$DossiersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dossierId,
      referencedTable: $db.dossiers,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DossiersTableAnnotationComposer(
            $db: $db,
            $table: $db.dossiers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DossierMentionsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $DossierMentionsTable,
          DossierMentionRow,
          $$DossierMentionsTableFilterComposer,
          $$DossierMentionsTableOrderingComposer,
          $$DossierMentionsTableAnnotationComposer,
          $$DossierMentionsTableCreateCompanionBuilder,
          $$DossierMentionsTableUpdateCompanionBuilder,
          (DossierMentionRow, $$DossierMentionsTableReferences),
          DossierMentionRow,
          PrefetchHooks Function({bool dossierId, bool cardId})
        > {
  $$DossierMentionsTableTableManager(_$VesperDatabase db, $DossierMentionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DossierMentionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DossierMentionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DossierMentionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> dossierId = const Value.absent(),
            Value<String> cardId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DossierMentionsCompanion(dossierId: dossierId, cardId: cardId, rowid: rowid),
          createCompanionCallback: ({
            required String dossierId,
            required String cardId,
            Value<int> rowid = const Value.absent(),
          }) => DossierMentionsCompanion.insert(dossierId: dossierId, cardId: cardId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DossierMentionsTable, DossierMentionRow>(table),
                  $$DossierMentionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dossierId = false, cardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (dossierId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.dossierId,
                        referencedTable: $$DossierMentionsTableReferences._dossierIdTable(db),
                        referencedColumn: $$DossierMentionsTableReferences._dossierIdTable(db).id,
                      ) as T;
                    }
                    if (cardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cardId,
                        referencedTable: $$DossierMentionsTableReferences._cardIdTable(db),
                        referencedColumn: $$DossierMentionsTableReferences._cardIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DossierMentionsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $DossierMentionsTable,
      DossierMentionRow,
      $$DossierMentionsTableFilterComposer,
      $$DossierMentionsTableOrderingComposer,
      $$DossierMentionsTableAnnotationComposer,
      $$DossierMentionsTableCreateCompanionBuilder,
      $$DossierMentionsTableUpdateCompanionBuilder,
      (DossierMentionRow, $$DossierMentionsTableReferences),
      DossierMentionRow,
      PrefetchHooks Function({bool dossierId, bool cardId})
    >;
typedef $$EmbeddingsTableCreateCompanionBuilder = EmbeddingsCompanion Function({
  required String cardId,
  required String model,
  required int dims,
  required Float32List vector,
  Value<int> rowid,
});
typedef $$EmbeddingsTableUpdateCompanionBuilder = EmbeddingsCompanion Function({
  Value<String> cardId,
  Value<String> model,
  Value<int> dims,
  Value<Float32List> vector,
  Value<int> rowid,
});

final class $$EmbeddingsTableReferences
    extends BaseReferences<_$VesperDatabase, $EmbeddingsTable, EmbeddingRow> {
  $$EmbeddingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _cardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('embeddings__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<String>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$EmbeddingsTableFilterComposer extends Composer<_$VesperDatabase, $EmbeddingsTable> {
  $$EmbeddingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dims =>
      $composableBuilder(column: $table.dims, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Float32List, Float32List, Uint8List> get vector =>
      $composableBuilder(
        column: $table.vector,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmbeddingsTableOrderingComposer extends Composer<_$VesperDatabase, $EmbeddingsTable> {
  $$EmbeddingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dims =>
      $composableBuilder(column: $table.dims, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<Uint8List> get vector =>
      $composableBuilder(column: $table.vector, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmbeddingsTableAnnotationComposer extends Composer<_$VesperDatabase, $EmbeddingsTable> {
  $$EmbeddingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<int> get dims =>
      $composableBuilder(column: $table.dims, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Float32List, Uint8List> get vector =>
      $composableBuilder(column: $table.vector, builder: (column) => column);

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EmbeddingsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $EmbeddingsTable,
          EmbeddingRow,
          $$EmbeddingsTableFilterComposer,
          $$EmbeddingsTableOrderingComposer,
          $$EmbeddingsTableAnnotationComposer,
          $$EmbeddingsTableCreateCompanionBuilder,
          $$EmbeddingsTableUpdateCompanionBuilder,
          (EmbeddingRow, $$EmbeddingsTableReferences),
          EmbeddingRow,
          PrefetchHooks Function({bool cardId})
        > {
  $$EmbeddingsTableTableManager(_$VesperDatabase db, $EmbeddingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$EmbeddingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$EmbeddingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EmbeddingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<String> model = const Value.absent(),
                Value<int> dims = const Value.absent(),
                Value<Float32List> vector = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EmbeddingsCompanion(
                cardId: cardId,
                model: model,
                dims: dims,
                vector: vector,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required String model,
                required int dims,
                required Float32List vector,
                Value<int> rowid = const Value.absent(),
              }) => EmbeddingsCompanion.insert(
                cardId: cardId,
                model: model,
                dims: dims,
                vector: vector,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EmbeddingsTable, EmbeddingRow>(table),
                  $$EmbeddingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cardId,
                        referencedTable: $$EmbeddingsTableReferences._cardIdTable(db),
                        referencedColumn: $$EmbeddingsTableReferences._cardIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EmbeddingsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $EmbeddingsTable,
      EmbeddingRow,
      $$EmbeddingsTableFilterComposer,
      $$EmbeddingsTableOrderingComposer,
      $$EmbeddingsTableAnnotationComposer,
      $$EmbeddingsTableCreateCompanionBuilder,
      $$EmbeddingsTableUpdateCompanionBuilder,
      (EmbeddingRow, $$EmbeddingsTableReferences),
      EmbeddingRow,
      PrefetchHooks Function({bool cardId})
    >;
typedef $$ThreadsTableCreateCompanionBuilder = ThreadsCompanion Function({
  required String id,
  required String aId,
  required String bId,
  required String sourceCardId,
  required String type,
  Value<String> explanation,
  required double confidence,
  required DateTime createdAt,
  Value<Map<String, Object?>?> quotes,
  Value<Map<String, Object?>?> resolution,
  Value<int> rowid,
});
typedef $$ThreadsTableUpdateCompanionBuilder = ThreadsCompanion Function({
  Value<String> id,
  Value<String> aId,
  Value<String> bId,
  Value<String> sourceCardId,
  Value<String> type,
  Value<String> explanation,
  Value<double> confidence,
  Value<DateTime> createdAt,
  Value<Map<String, Object?>?> quotes,
  Value<Map<String, Object?>?> resolution,
  Value<int> rowid,
});

final class $$ThreadsTableReferences
    extends BaseReferences<_$VesperDatabase, $ThreadsTable, ThreadRow> {
  $$ThreadsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _aIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('threads__a_id__cards__id');

  $$CardsTableProcessedTableManager get aId {
    final $_column = $_itemColumn<String>('a_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_aIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CardsTable _bIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('threads__b_id__cards__id');

  $$CardsTableProcessedTableManager get bId {
    final $_column = $_itemColumn<String>('b_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ThreadsTableFilterComposer extends Composer<_$VesperDatabase, $ThreadsTable> {
  $$ThreadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sourceCardId =>
      $composableBuilder(column: $table.sourceCardId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get explanation =>
      $composableBuilder(column: $table.explanation, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Map<String, Object?>?, Map<String, Object>?, String> get quotes =>
      $composableBuilder(
        column: $table.quotes,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Map<String, Object?>?, Map<String, Object>?, String>
  get resolution => $composableBuilder(
    column: $table.resolution,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$CardsTableFilterComposer get aId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.aId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableFilterComposer get bId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThreadsTableOrderingComposer extends Composer<_$VesperDatabase, $ThreadsTable> {
  $$ThreadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sourceCardId =>
      $composableBuilder(column: $table.sourceCardId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get explanation =>
      $composableBuilder(column: $table.explanation, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quotes =>
      $composableBuilder(column: $table.quotes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolution =>
      $composableBuilder(column: $table.resolution, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get aId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.aId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableOrderingComposer get bId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThreadsTableAnnotationComposer extends Composer<_$VesperDatabase, $ThreadsTable> {
  $$ThreadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceCardId =>
      $composableBuilder(column: $table.sourceCardId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get explanation =>
      $composableBuilder(column: $table.explanation, builder: (column) => column);

  GeneratedColumn<double> get confidence =>
      $composableBuilder(column: $table.confidence, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>?, String> get quotes =>
      $composableBuilder(column: $table.quotes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>?, String> get resolution =>
      $composableBuilder(column: $table.resolution, builder: (column) => column);

  $$CardsTableAnnotationComposer get aId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.aId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CardsTableAnnotationComposer get bId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ThreadsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $ThreadsTable,
          ThreadRow,
          $$ThreadsTableFilterComposer,
          $$ThreadsTableOrderingComposer,
          $$ThreadsTableAnnotationComposer,
          $$ThreadsTableCreateCompanionBuilder,
          $$ThreadsTableUpdateCompanionBuilder,
          (ThreadRow, $$ThreadsTableReferences),
          ThreadRow,
          PrefetchHooks Function({bool aId, bool bId})
        > {
  $$ThreadsTableTableManager(_$VesperDatabase db, $ThreadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ThreadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ThreadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ThreadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> aId = const Value.absent(),
                Value<String> bId = const Value.absent(),
                Value<String> sourceCardId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> explanation = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<Map<String, Object?>?> quotes = const Value.absent(),
                Value<Map<String, Object?>?> resolution = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThreadsCompanion(
                id: id,
                aId: aId,
                bId: bId,
                sourceCardId: sourceCardId,
                type: type,
                explanation: explanation,
                confidence: confidence,
                createdAt: createdAt,
                quotes: quotes,
                resolution: resolution,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String aId,
                required String bId,
                required String sourceCardId,
                required String type,
                Value<String> explanation = const Value.absent(),
                required double confidence,
                required DateTime createdAt,
                Value<Map<String, Object?>?> quotes = const Value.absent(),
                Value<Map<String, Object?>?> resolution = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ThreadsCompanion.insert(
                id: id,
                aId: aId,
                bId: bId,
                sourceCardId: sourceCardId,
                type: type,
                explanation: explanation,
                confidence: confidence,
                createdAt: createdAt,
                quotes: quotes,
                resolution: resolution,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ThreadsTable, ThreadRow>(table),
                  $$ThreadsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({aId = false, bId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (aId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.aId,
                        referencedTable: $$ThreadsTableReferences._aIdTable(db),
                        referencedColumn: $$ThreadsTableReferences._aIdTable(db).id,
                      ) as T;
                    }
                    if (bId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bId,
                        referencedTable: $$ThreadsTableReferences._bIdTable(db),
                        referencedColumn: $$ThreadsTableReferences._bIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ThreadsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $ThreadsTable,
      ThreadRow,
      $$ThreadsTableFilterComposer,
      $$ThreadsTableOrderingComposer,
      $$ThreadsTableAnnotationComposer,
      $$ThreadsTableCreateCompanionBuilder,
      $$ThreadsTableUpdateCompanionBuilder,
      (ThreadRow, $$ThreadsTableReferences),
      ThreadRow,
      PrefetchHooks Function({bool aId, bool bId})
    >;
typedef $$MicroStepsTableCreateCompanionBuilder = MicroStepsCompanion Function({
  required String id,
  required String actionItemId,
  required int ord,
  required String title,
  Value<int> minutes,
  Value<DateTime?> slotStart,
  Value<bool> completed,
  Value<int> rowid,
});
typedef $$MicroStepsTableUpdateCompanionBuilder = MicroStepsCompanion Function({
  Value<String> id,
  Value<String> actionItemId,
  Value<int> ord,
  Value<String> title,
  Value<int> minutes,
  Value<DateTime?> slotStart,
  Value<bool> completed,
  Value<int> rowid,
});

final class $$MicroStepsTableReferences
    extends BaseReferences<_$VesperDatabase, $MicroStepsTable, MicroStepRow> {
  $$MicroStepsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ActionItemsTable _actionItemIdTable(_$VesperDatabase db) =>
      db.actionItems.createAlias('micro_steps__action_item_id__action_items__id');

  $$ActionItemsTableProcessedTableManager get actionItemId {
    final $_column = $_itemColumn<String>('action_item_id')!;

    final manager = $$ActionItemsTableTableManager(
      $_db,
      $_db.actionItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_actionItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MicroStepsTableFilterComposer extends Composer<_$VesperDatabase, $MicroStepsTable> {
  $$MicroStepsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get slotStart => $composableBuilder(
    column: $table.slotStart,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => ColumnFilters(column));

  $$ActionItemsTableFilterComposer get actionItemId {
    final $$ActionItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionItemId,
      referencedTable: $db.actionItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActionItemsTableFilterComposer(
            $db: $db,
            $table: $db.actionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MicroStepsTableOrderingComposer extends Composer<_$VesperDatabase, $MicroStepsTable> {
  $$MicroStepsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get slotStart =>
      $composableBuilder(column: $table.slotStart, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => ColumnOrderings(column));

  $$ActionItemsTableOrderingComposer get actionItemId {
    final $$ActionItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionItemId,
      referencedTable: $db.actionItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActionItemsTableOrderingComposer(
            $db: $db,
            $table: $db.actionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MicroStepsTableAnnotationComposer extends Composer<_$VesperDatabase, $MicroStepsTable> {
  $$MicroStepsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get ord =>
      $composableBuilder(column: $table.ord, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get minutes =>
      $composableBuilder(column: $table.minutes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get slotStart =>
      $composableBuilder(column: $table.slotStart, builder: (column) => column);

  GeneratedColumn<bool> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  $$ActionItemsTableAnnotationComposer get actionItemId {
    final $$ActionItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.actionItemId,
      referencedTable: $db.actionItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActionItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.actionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MicroStepsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $MicroStepsTable,
          MicroStepRow,
          $$MicroStepsTableFilterComposer,
          $$MicroStepsTableOrderingComposer,
          $$MicroStepsTableAnnotationComposer,
          $$MicroStepsTableCreateCompanionBuilder,
          $$MicroStepsTableUpdateCompanionBuilder,
          (MicroStepRow, $$MicroStepsTableReferences),
          MicroStepRow,
          PrefetchHooks Function({bool actionItemId})
        > {
  $$MicroStepsTableTableManager(_$VesperDatabase db, $MicroStepsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MicroStepsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MicroStepsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MicroStepsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> actionItemId = const Value.absent(),
                Value<int> ord = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> minutes = const Value.absent(),
                Value<DateTime?> slotStart = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MicroStepsCompanion(
                id: id,
                actionItemId: actionItemId,
                ord: ord,
                title: title,
                minutes: minutes,
                slotStart: slotStart,
                completed: completed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String actionItemId,
                required int ord,
                required String title,
                Value<int> minutes = const Value.absent(),
                Value<DateTime?> slotStart = const Value.absent(),
                Value<bool> completed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MicroStepsCompanion.insert(
                id: id,
                actionItemId: actionItemId,
                ord: ord,
                title: title,
                minutes: minutes,
                slotStart: slotStart,
                completed: completed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MicroStepsTable, MicroStepRow>(table),
                  $$MicroStepsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({actionItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (actionItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.actionItemId,
                        referencedTable: $$MicroStepsTableReferences._actionItemIdTable(db),
                        referencedColumn: $$MicroStepsTableReferences._actionItemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MicroStepsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $MicroStepsTable,
      MicroStepRow,
      $$MicroStepsTableFilterComposer,
      $$MicroStepsTableOrderingComposer,
      $$MicroStepsTableAnnotationComposer,
      $$MicroStepsTableCreateCompanionBuilder,
      $$MicroStepsTableUpdateCompanionBuilder,
      (MicroStepRow, $$MicroStepsTableReferences),
      MicroStepRow,
      PrefetchHooks Function({bool actionItemId})
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer extends Composer<_$VesperDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableOrderingComposer extends Composer<_$VesperDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableAnnotationComposer extends Composer<_$VesperDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (SettingRow, BaseReferences<_$VesperDatabase, $SettingsTable, SettingRow>),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$VesperDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$VesperDatabase, $SettingsTable, SettingRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$VesperDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxJobsTableCreateCompanionBuilder = OutboxJobsCompanion Function({
  required String id,
  required String cardId,
  required String contentHash,
  required List<String> steps,
  Value<int> attempt,
  required DateTime nextAt,
  Value<String> state,
  Value<String?> remoteJobId,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$OutboxJobsTableUpdateCompanionBuilder = OutboxJobsCompanion Function({
  Value<String> id,
  Value<String> cardId,
  Value<String> contentHash,
  Value<List<String>> steps,
  Value<int> attempt,
  Value<DateTime> nextAt,
  Value<String> state,
  Value<String?> remoteJobId,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$OutboxJobsTableReferences
    extends BaseReferences<_$VesperDatabase, $OutboxJobsTable, OutboxJobRow> {
  $$OutboxJobsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _cardIdTable(_$VesperDatabase db) =>
      db.cards.createAlias('outbox_jobs__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<String>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$OutboxJobsTableFilterComposer extends Composer<_$VesperDatabase, $OutboxJobsTable> {
  $$OutboxJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get steps =>
      $composableBuilder(
        column: $table.steps,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get nextAt => $composableBuilder(
    column: $table.nextAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get remoteJobId =>
      $composableBuilder(column: $table.remoteJobId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxJobsTableOrderingComposer extends Composer<_$VesperDatabase, $OutboxJobsTable> {
  $$OutboxJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nextAt =>
      $composableBuilder(column: $table.nextAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get remoteJobId =>
      $composableBuilder(column: $table.remoteJobId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxJobsTableAnnotationComposer extends Composer<_$VesperDatabase, $OutboxJobsTable> {
  $$OutboxJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get contentHash =>
      $composableBuilder(column: $table.contentHash, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get steps =>
      $composableBuilder(column: $table.steps, builder: (column) => column);

  GeneratedColumn<int> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get nextAt =>
      $composableBuilder(column: $table.nextAt, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get remoteJobId =>
      $composableBuilder(column: $table.remoteJobId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxJobsTableTableManager
    extends
        RootTableManager<
          _$VesperDatabase,
          $OutboxJobsTable,
          OutboxJobRow,
          $$OutboxJobsTableFilterComposer,
          $$OutboxJobsTableOrderingComposer,
          $$OutboxJobsTableAnnotationComposer,
          $$OutboxJobsTableCreateCompanionBuilder,
          $$OutboxJobsTableUpdateCompanionBuilder,
          (OutboxJobRow, $$OutboxJobsTableReferences),
          OutboxJobRow,
          PrefetchHooks Function({bool cardId})
        > {
  $$OutboxJobsTableTableManager(_$VesperDatabase db, $OutboxJobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OutboxJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OutboxJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<List<String>> steps = const Value.absent(),
                Value<int> attempt = const Value.absent(),
                Value<DateTime> nextAt = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> remoteJobId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxJobsCompanion(
                id: id,
                cardId: cardId,
                contentHash: contentHash,
                steps: steps,
                attempt: attempt,
                nextAt: nextAt,
                state: state,
                remoteJobId: remoteJobId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cardId,
                required String contentHash,
                required List<String> steps,
                Value<int> attempt = const Value.absent(),
                required DateTime nextAt,
                Value<String> state = const Value.absent(),
                Value<String?> remoteJobId = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => OutboxJobsCompanion.insert(
                id: id,
                cardId: cardId,
                contentHash: contentHash,
                steps: steps,
                attempt: attempt,
                nextAt: nextAt,
                state: state,
                remoteJobId: remoteJobId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxJobsTable, OutboxJobRow>(table),
                  $$OutboxJobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cardId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cardId,
                        referencedTable: $$OutboxJobsTableReferences._cardIdTable(db),
                        referencedColumn: $$OutboxJobsTableReferences._cardIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OutboxJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$VesperDatabase,
      $OutboxJobsTable,
      OutboxJobRow,
      $$OutboxJobsTableFilterComposer,
      $$OutboxJobsTableOrderingComposer,
      $$OutboxJobsTableAnnotationComposer,
      $$OutboxJobsTableCreateCompanionBuilder,
      $$OutboxJobsTableUpdateCompanionBuilder,
      (OutboxJobRow, $$OutboxJobsTableReferences),
      OutboxJobRow,
      PrefetchHooks Function({bool cardId})
    >;

class $VesperDatabaseManager {
  final _$VesperDatabase _db;
  $VesperDatabaseManager(this._db);
  $CardsFtsTableManager get cardsFts => $CardsFtsTableManager(_db, _db.cardsFts);
  $$CardsTableTableManager get cards => $$CardsTableTableManager(_db, _db.cards);
  $$MediaTableTableManager get media => $$MediaTableTableManager(_db, _db.media);
  $$RawInputsTableTableManager get rawInputs => $$RawInputsTableTableManager(_db, _db.rawInputs);
  $$ActionItemsTableTableManager get actionItems =>
      $$ActionItemsTableTableManager(_db, _db.actionItems);
  $$NotificationsTableTableManager get notifications =>
      $$NotificationsTableTableManager(_db, _db.notifications);
  $$DossiersTableTableManager get dossiers => $$DossiersTableTableManager(_db, _db.dossiers);
  $$DossierMentionsTableTableManager get dossierMentions =>
      $$DossierMentionsTableTableManager(_db, _db.dossierMentions);
  $$EmbeddingsTableTableManager get embeddings =>
      $$EmbeddingsTableTableManager(_db, _db.embeddings);
  $$ThreadsTableTableManager get threads => $$ThreadsTableTableManager(_db, _db.threads);
  $$MicroStepsTableTableManager get microSteps =>
      $$MicroStepsTableTableManager(_db, _db.microSteps);
  $$SettingsTableTableManager get settings => $$SettingsTableTableManager(_db, _db.settings);
  $$OutboxJobsTableTableManager get outboxJobs =>
      $$OutboxJobsTableTableManager(_db, _db.outboxJobs);
}
