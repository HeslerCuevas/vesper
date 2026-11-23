// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MediaEntry {
  String get id;
  String get mime;

  /// Path relative to the snapshot file.
  String get path;
  String? get sha256;
  int? get width;
  int? get height;
  double? get durationSec;

  /// Create a copy of MediaEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MediaEntryCopyWith<MediaEntry> get copyWith =>
      _$MediaEntryCopyWithImpl<MediaEntry>(this as MediaEntry, _$identity);

  /// Serializes this MediaEntry to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MediaEntry;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MediaEntry &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.mime, _this.mime) || other.mime == _this.mime) &&
            (identical(other.path, _this.path) || other.path == _this.path) &&
            (identical(other.sha256, _this.sha256) || other.sha256 == _this.sha256) &&
            (identical(other.width, _this.width) || other.width == _this.width) &&
            (identical(other.height, _this.height) || other.height == _this.height) &&
            (identical(other.durationSec, _this.durationSec) ||
                other.durationSec == _this.durationSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MediaEntry;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.mime,
      _this.path,
      _this.sha256,
      _this.width,
      _this.height,
      _this.durationSec,
    );
  }

  @override
  String toString() {
    final _this = this as MediaEntry;
    return 'MediaEntry(id: ${_this.id}, mime: ${_this.mime}, path: ${_this.path}, sha256: ${_this.sha256}, width: ${_this.width}, height: ${_this.height}, durationSec: ${_this.durationSec})';
  }
}

/// @nodoc
abstract mixin class $MediaEntryCopyWith<$Res> {
  factory $MediaEntryCopyWith(MediaEntry value, $Res Function(MediaEntry) _then) =
      _$MediaEntryCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String mime,
    String path,
    String? sha256,
    int? width,
    int? height,
    double? durationSec,
  });
}

/// @nodoc
class _$MediaEntryCopyWithImpl<$Res> implements $MediaEntryCopyWith<$Res> {
  _$MediaEntryCopyWithImpl(this._self, this._then);

  final MediaEntry _self;
  final $Res Function(MediaEntry) _then;

  /// Create a copy of MediaEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? mime = null,
    Object? path = null,
    Object? sha256 = freezed,
    Object? width = freezed,
    Object? height = freezed,
    Object? durationSec = freezed,
  }) {
    return _then(
      MediaEntry(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        mime: null == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String,
        path: null == path
            ? _self.path
            : path // ignore: cast_nullable_to_non_nullable
                  as String,
        sha256: freezed == sha256
            ? _self.sha256
            : sha256 // ignore: cast_nullable_to_non_nullable
                  as String?,
        width: freezed == width
            ? _self.width
            : width // ignore: cast_nullable_to_non_nullable
                  as int?,
        height: freezed == height
            ? _self.height
            : height // ignore: cast_nullable_to_non_nullable
                  as int?,
        durationSec: freezed == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [MediaEntry].
extension MediaEntryPatterns on MediaEntry {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_MediaEntry value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MediaEntry() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(TResult Function(_MediaEntry value) $default) {
    final _that = this;
    switch (_that) {
      case _MediaEntry():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MediaEntry value)? $default) {
    final _that = this;
    switch (_that) {
      case _MediaEntry() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
      String id,
      String mime,
      String path,
      String? sha256,
      int? width,
      int? height,
      double? durationSec,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MediaEntry() when $default != null:
        return $default(
          _that.id,
          _that.mime,
          _that.path,
          _that.sha256,
          _that.width,
          _that.height,
          _that.durationSec,
        );
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
      String id,
      String mime,
      String path,
      String? sha256,
      int? width,
      int? height,
      double? durationSec,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MediaEntry():
        return $default(
          _that.id,
          _that.mime,
          _that.path,
          _that.sha256,
          _that.width,
          _that.height,
          _that.durationSec,
        );
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
      String id,
      String mime,
      String path,
      String? sha256,
      int? width,
      int? height,
      double? durationSec,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MediaEntry() when $default != null:
        return $default(
          _that.id,
          _that.mime,
          _that.path,
          _that.sha256,
          _that.width,
          _that.height,
          _that.durationSec,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MediaEntry implements MediaEntry {
  const _MediaEntry({
    required this.id,
    required this.mime,
    required this.path,
    this.sha256,
    this.width,
    this.height,
    this.durationSec,
  });
  factory _MediaEntry.fromJson(Map<String, dynamic> json) => _$MediaEntryFromJson(json);

  @override
  final String id;
  @override
  final String mime;

  /// Path relative to the snapshot file.
  @override
  final String path;
  @override
  final String? sha256;
  @override
  final int? width;
  @override
  final int? height;
  @override
  final double? durationSec;

  /// Create a copy of MediaEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MediaEntryCopyWith<_MediaEntry> get copyWith =>
      __$MediaEntryCopyWithImpl<_MediaEntry>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MediaEntryToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MediaEntry &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.mime, mime) || other.mime == mime) &&
            (identical(other.path, path) || other.path == path) &&
            (identical(other.sha256, sha256) || other.sha256 == sha256) &&
            (identical(other.width, width) || other.width == width) &&
            (identical(other.height, height) || other.height == height) &&
            (identical(other.durationSec, durationSec) || other.durationSec == durationSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, id, mime, path, sha256, width, height, durationSec);
  }

  @override
  String toString() {
    return 'MediaEntry(id: $id, mime: $mime, path: $path, sha256: $sha256, width: $width, height: $height, durationSec: $durationSec)';
  }
}

/// @nodoc
abstract mixin class _$MediaEntryCopyWith<$Res> implements $MediaEntryCopyWith<$Res> {
  factory _$MediaEntryCopyWith(_MediaEntry value, $Res Function(_MediaEntry) _then) =
      __$MediaEntryCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String mime,
    String path,
    String? sha256,
    int? width,
    int? height,
    double? durationSec,
  });
}

/// @nodoc
class __$MediaEntryCopyWithImpl<$Res> implements _$MediaEntryCopyWith<$Res> {
  __$MediaEntryCopyWithImpl(this._self, this._then);

  final _MediaEntry _self;
  final $Res Function(_MediaEntry) _then;

  /// Create a copy of MediaEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? mime = null,
    Object? path = null,
    Object? sha256 = freezed,
    Object? width = freezed,
    Object? height = freezed,
    Object? durationSec = freezed,
  }) {
    return _then(
      _MediaEntry(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        mime: null == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String,
        path: null == path
            ? _self.path
            : path // ignore: cast_nullable_to_non_nullable
                  as String,
        sha256: freezed == sha256
            ? _self.sha256
            : sha256 // ignore: cast_nullable_to_non_nullable
                  as String?,
        width: freezed == width
            ? _self.width
            : width // ignore: cast_nullable_to_non_nullable
                  as int?,
        height: freezed == height
            ? _self.height
            : height // ignore: cast_nullable_to_non_nullable
                  as int?,
        durationSec: freezed == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
mixin _$VaultSnapshot {
  int get schemaVersion;
  @UtcDateTimeConverter()
  DateTime get generatedAt;
  int? get seedVersion;
  List<MemoryCard> get cards;
  List<MemoryThread> get threads;
  List<ActionItem> get actionItems;
  List<PersonDossier> get dossiers;
  List<NotificationEvent> get notifications;
  List<MediaEntry> get media;

  /// Create a copy of VaultSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VaultSnapshotCopyWith<VaultSnapshot> get copyWith =>
      _$VaultSnapshotCopyWithImpl<VaultSnapshot>(this as VaultSnapshot, _$identity);

  /// Serializes this VaultSnapshot to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as VaultSnapshot;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VaultSnapshot &&
            (identical(other.schemaVersion, _this.schemaVersion) ||
                other.schemaVersion == _this.schemaVersion) &&
            (identical(other.generatedAt, _this.generatedAt) ||
                other.generatedAt == _this.generatedAt) &&
            (identical(other.seedVersion, _this.seedVersion) ||
                other.seedVersion == _this.seedVersion) &&
            const DeepCollectionEquality().equals(other.cards, _this.cards) &&
            const DeepCollectionEquality().equals(other.threads, _this.threads) &&
            const DeepCollectionEquality().equals(other.actionItems, _this.actionItems) &&
            const DeepCollectionEquality().equals(other.dossiers, _this.dossiers) &&
            const DeepCollectionEquality().equals(other.notifications, _this.notifications) &&
            const DeepCollectionEquality().equals(other.media, _this.media));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as VaultSnapshot;
    return Object.hash(
      runtimeType,
      _this.schemaVersion,
      _this.generatedAt,
      _this.seedVersion,
      const DeepCollectionEquality().hash(_this.cards),
      const DeepCollectionEquality().hash(_this.threads),
      const DeepCollectionEquality().hash(_this.actionItems),
      const DeepCollectionEquality().hash(_this.dossiers),
      const DeepCollectionEquality().hash(_this.notifications),
      const DeepCollectionEquality().hash(_this.media),
    );
  }

  @override
  String toString() {
    final _this = this as VaultSnapshot;
    return 'VaultSnapshot(schemaVersion: ${_this.schemaVersion}, generatedAt: ${_this.generatedAt}, seedVersion: ${_this.seedVersion}, cards: ${_this.cards}, threads: ${_this.threads}, actionItems: ${_this.actionItems}, dossiers: ${_this.dossiers}, notifications: ${_this.notifications}, media: ${_this.media})';
  }
}

/// @nodoc
abstract mixin class $VaultSnapshotCopyWith<$Res> {
  factory $VaultSnapshotCopyWith(VaultSnapshot value, $Res Function(VaultSnapshot) _then) =
      _$VaultSnapshotCopyWithImpl;
  @useResult
  $Res call({
    int schemaVersion,
    @UtcDateTimeConverter() DateTime generatedAt,
    int? seedVersion,
    List<MemoryCard> cards,
    List<MemoryThread> threads,
    List<ActionItem> actionItems,
    List<PersonDossier> dossiers,
    List<NotificationEvent> notifications,
    List<MediaEntry> media,
  });
}

/// @nodoc
class _$VaultSnapshotCopyWithImpl<$Res> implements $VaultSnapshotCopyWith<$Res> {
  _$VaultSnapshotCopyWithImpl(this._self, this._then);

  final VaultSnapshot _self;
  final $Res Function(VaultSnapshot) _then;

  /// Create a copy of VaultSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? schemaVersion = null,
    Object? generatedAt = null,
    Object? seedVersion = freezed,
    Object? cards = null,
    Object? threads = null,
    Object? actionItems = null,
    Object? dossiers = null,
    Object? notifications = null,
    Object? media = null,
  }) {
    return _then(
      VaultSnapshot(
        schemaVersion: null == schemaVersion
            ? _self.schemaVersion
            : schemaVersion // ignore: cast_nullable_to_non_nullable
                  as int,
        generatedAt: null == generatedAt
            ? _self.generatedAt
            : generatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        seedVersion: freezed == seedVersion
            ? _self.seedVersion
            : seedVersion // ignore: cast_nullable_to_non_nullable
                  as int?,
        cards: null == cards
            ? _self.cards
            : cards // ignore: cast_nullable_to_non_nullable
                  as List<MemoryCard>,
        threads: null == threads
            ? _self.threads
            : threads // ignore: cast_nullable_to_non_nullable
                  as List<MemoryThread>,
        actionItems: null == actionItems
            ? _self.actionItems
            : actionItems // ignore: cast_nullable_to_non_nullable
                  as List<ActionItem>,
        dossiers: null == dossiers
            ? _self.dossiers
            : dossiers // ignore: cast_nullable_to_non_nullable
                  as List<PersonDossier>,
        notifications: null == notifications
            ? _self.notifications
            : notifications // ignore: cast_nullable_to_non_nullable
                  as List<NotificationEvent>,
        media: null == media
            ? _self.media
            : media // ignore: cast_nullable_to_non_nullable
                  as List<MediaEntry>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [VaultSnapshot].
extension VaultSnapshotPatterns on VaultSnapshot {
  /// A variant of `map` that fallback to returning `orElse`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_VaultSnapshot value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot() when $default != null:
        return $default(_that);
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// Callbacks receives the raw object, upcasted.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case final Subclass2 value:
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult map<TResult extends Object?>(TResult Function(_VaultSnapshot value) $default) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot():
        return $default(_that);
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `map` that fallback to returning `null`.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case final Subclass value:
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_VaultSnapshot value)? $default) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot() when $default != null:
        return $default(_that);
      case _:
        return null;
    }
  }

  /// A variant of `when` that fallback to an `orElse` callback.
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return orElse();
  /// }
  /// ```

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(
      int schemaVersion,
      @UtcDateTimeConverter() DateTime generatedAt,
      int? seedVersion,
      List<MemoryCard> cards,
      List<MemoryThread> threads,
      List<ActionItem> actionItems,
      List<PersonDossier> dossiers,
      List<NotificationEvent> notifications,
      List<MediaEntry> media,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot() when $default != null:
        return $default(
          _that.schemaVersion,
          _that.generatedAt,
          _that.seedVersion,
          _that.cards,
          _that.threads,
          _that.actionItems,
          _that.dossiers,
          _that.notifications,
          _that.media,
        );
      case _:
        return orElse();
    }
  }

  /// A `switch`-like method, using callbacks.
  ///
  /// As opposed to `map`, this offers destructuring.
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case Subclass2(:final field2):
  ///     return ...;
  /// }
  /// ```

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(
      int schemaVersion,
      @UtcDateTimeConverter() DateTime generatedAt,
      int? seedVersion,
      List<MemoryCard> cards,
      List<MemoryThread> threads,
      List<ActionItem> actionItems,
      List<PersonDossier> dossiers,
      List<NotificationEvent> notifications,
      List<MediaEntry> media,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot():
        return $default(
          _that.schemaVersion,
          _that.generatedAt,
          _that.seedVersion,
          _that.cards,
          _that.threads,
          _that.actionItems,
          _that.dossiers,
          _that.notifications,
          _that.media,
        );
      case _:
        throw StateError('Unexpected subclass');
    }
  }

  /// A variant of `when` that fallback to returning `null`
  ///
  /// It is equivalent to doing:
  /// ```dart
  /// switch (sealedClass) {
  ///   case Subclass(:final field):
  ///     return ...;
  ///   case _:
  ///     return null;
  /// }
  /// ```

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(
      int schemaVersion,
      @UtcDateTimeConverter() DateTime generatedAt,
      int? seedVersion,
      List<MemoryCard> cards,
      List<MemoryThread> threads,
      List<ActionItem> actionItems,
      List<PersonDossier> dossiers,
      List<NotificationEvent> notifications,
      List<MediaEntry> media,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _VaultSnapshot() when $default != null:
        return $default(
          _that.schemaVersion,
          _that.generatedAt,
          _that.seedVersion,
          _that.cards,
          _that.threads,
          _that.actionItems,
          _that.dossiers,
          _that.notifications,
          _that.media,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _VaultSnapshot implements VaultSnapshot {
  const _VaultSnapshot({
    this.schemaVersion = VaultSnapshot.currentSchemaVersion,
    @UtcDateTimeConverter() required this.generatedAt,
    this.seedVersion,
    List<MemoryCard> cards = const <MemoryCard>[],
    List<MemoryThread> threads = const <MemoryThread>[],
    List<ActionItem> actionItems = const <ActionItem>[],
    List<PersonDossier> dossiers = const <PersonDossier>[],
    List<NotificationEvent> notifications = const <NotificationEvent>[],
    List<MediaEntry> media = const <MediaEntry>[],
  }) : _cards = cards,
       _threads = threads,
       _actionItems = actionItems,
       _dossiers = dossiers,
       _notifications = notifications,
       _media = media;
  factory _VaultSnapshot.fromJson(Map<String, dynamic> json) => _$VaultSnapshotFromJson(json);

  @override
  @JsonKey()
  final int schemaVersion;
  @override
  @UtcDateTimeConverter()
  final DateTime generatedAt;
  @override
  final int? seedVersion;
  final List<MemoryCard> _cards;
  @override
  @JsonKey()
  List<MemoryCard> get cards {
    if (_cards is EqualUnmodifiableListView) return _cards;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_cards);
  }

  final List<MemoryThread> _threads;
  @override
  @JsonKey()
  List<MemoryThread> get threads {
    if (_threads is EqualUnmodifiableListView) return _threads;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_threads);
  }

  final List<ActionItem> _actionItems;
  @override
  @JsonKey()
  List<ActionItem> get actionItems {
    if (_actionItems is EqualUnmodifiableListView) return _actionItems;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_actionItems);
  }

  final List<PersonDossier> _dossiers;
  @override
  @JsonKey()
  List<PersonDossier> get dossiers {
    if (_dossiers is EqualUnmodifiableListView) return _dossiers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_dossiers);
  }

  final List<NotificationEvent> _notifications;
  @override
  @JsonKey()
  List<NotificationEvent> get notifications {
    if (_notifications is EqualUnmodifiableListView) return _notifications;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_notifications);
  }

  final List<MediaEntry> _media;
  @override
  @JsonKey()
  List<MediaEntry> get media {
    if (_media is EqualUnmodifiableListView) return _media;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_media);
  }

  /// Create a copy of VaultSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$VaultSnapshotCopyWith<_VaultSnapshot> get copyWith =>
      __$VaultSnapshotCopyWithImpl<_VaultSnapshot>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$VaultSnapshotToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _VaultSnapshot &&
            (identical(other.schemaVersion, schemaVersion) ||
                other.schemaVersion == schemaVersion) &&
            (identical(other.generatedAt, generatedAt) || other.generatedAt == generatedAt) &&
            (identical(other.seedVersion, seedVersion) || other.seedVersion == seedVersion) &&
            const DeepCollectionEquality().equals(other.cards, _cards) &&
            const DeepCollectionEquality().equals(other.threads, _threads) &&
            const DeepCollectionEquality().equals(other.actionItems, _actionItems) &&
            const DeepCollectionEquality().equals(other.dossiers, _dossiers) &&
            const DeepCollectionEquality().equals(other.notifications, _notifications) &&
            const DeepCollectionEquality().equals(other.media, _media));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      schemaVersion,
      generatedAt,
      seedVersion,
      const DeepCollectionEquality().hash(_cards),
      const DeepCollectionEquality().hash(_threads),
      const DeepCollectionEquality().hash(_actionItems),
      const DeepCollectionEquality().hash(_dossiers),
      const DeepCollectionEquality().hash(_notifications),
      const DeepCollectionEquality().hash(_media),
    );
  }

  @override
  String toString() {
    return 'VaultSnapshot(schemaVersion: $schemaVersion, generatedAt: $generatedAt, seedVersion: $seedVersion, cards: $cards, threads: $threads, actionItems: $actionItems, dossiers: $dossiers, notifications: $notifications, media: $media)';
  }
}

/// @nodoc
abstract mixin class _$VaultSnapshotCopyWith<$Res> implements $VaultSnapshotCopyWith<$Res> {
  factory _$VaultSnapshotCopyWith(_VaultSnapshot value, $Res Function(_VaultSnapshot) _then) =
      __$VaultSnapshotCopyWithImpl;
  @override
  @useResult
  $Res call({
    int schemaVersion,
    @UtcDateTimeConverter() DateTime generatedAt,
    int? seedVersion,
    List<MemoryCard> cards,
    List<MemoryThread> threads,
    List<ActionItem> actionItems,
    List<PersonDossier> dossiers,
    List<NotificationEvent> notifications,
    List<MediaEntry> media,
  });
}

/// @nodoc
class __$VaultSnapshotCopyWithImpl<$Res> implements _$VaultSnapshotCopyWith<$Res> {
  __$VaultSnapshotCopyWithImpl(this._self, this._then);

  final _VaultSnapshot _self;
  final $Res Function(_VaultSnapshot) _then;

  /// Create a copy of VaultSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? schemaVersion = null,
    Object? generatedAt = null,
    Object? seedVersion = freezed,
    Object? cards = null,
    Object? threads = null,
    Object? actionItems = null,
    Object? dossiers = null,
    Object? notifications = null,
    Object? media = null,
  }) {
    return _then(
      _VaultSnapshot(
        schemaVersion: null == schemaVersion
            ? _self.schemaVersion
            : schemaVersion // ignore: cast_nullable_to_non_nullable
                  as int,
        generatedAt: null == generatedAt
            ? _self.generatedAt
            : generatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        seedVersion: freezed == seedVersion
            ? _self.seedVersion
            : seedVersion // ignore: cast_nullable_to_non_nullable
                  as int?,
        cards: null == cards
            ? _self._cards
            : cards // ignore: cast_nullable_to_non_nullable
                  as List<MemoryCard>,
        threads: null == threads
            ? _self._threads
            : threads // ignore: cast_nullable_to_non_nullable
                  as List<MemoryThread>,
        actionItems: null == actionItems
            ? _self._actionItems
            : actionItems // ignore: cast_nullable_to_non_nullable
                  as List<ActionItem>,
        dossiers: null == dossiers
            ? _self._dossiers
            : dossiers // ignore: cast_nullable_to_non_nullable
                  as List<PersonDossier>,
        notifications: null == notifications
            ? _self._notifications
            : notifications // ignore: cast_nullable_to_non_nullable
                  as List<NotificationEvent>,
        media: null == media
            ? _self._media
            : media // ignore: cast_nullable_to_non_nullable
                  as List<MediaEntry>,
      ),
    );
  }
}
