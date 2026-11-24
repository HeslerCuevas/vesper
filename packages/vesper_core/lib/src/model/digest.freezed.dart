// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'digest.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MediaKey {
  String get key;
  MediaKind get kind;
  String get mime;

  /// Create a copy of MediaKey
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MediaKeyCopyWith<MediaKey> get copyWith =>
      _$MediaKeyCopyWithImpl<MediaKey>(this as MediaKey, _$identity);

  /// Serializes this MediaKey to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MediaKey;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MediaKey &&
            (identical(other.key, _this.key) || other.key == _this.key) &&
            (identical(other.kind, _this.kind) || other.kind == _this.kind) &&
            (identical(other.mime, _this.mime) || other.mime == _this.mime));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MediaKey;
    return Object.hash(runtimeType, _this.key, _this.kind, _this.mime);
  }

  @override
  String toString() {
    final _this = this as MediaKey;
    return 'MediaKey(key: ${_this.key}, kind: ${_this.kind}, mime: ${_this.mime})';
  }
}

/// @nodoc
abstract mixin class $MediaKeyCopyWith<$Res> {
  factory $MediaKeyCopyWith(MediaKey value, $Res Function(MediaKey) _then) = _$MediaKeyCopyWithImpl;
  @useResult
  $Res call({String key, MediaKind kind, String mime});
}

/// @nodoc
class _$MediaKeyCopyWithImpl<$Res> implements $MediaKeyCopyWith<$Res> {
  _$MediaKeyCopyWithImpl(this._self, this._then);

  final MediaKey _self;
  final $Res Function(MediaKey) _then;

  /// Create a copy of MediaKey
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? key = null, Object? kind = null, Object? mime = null}) {
    return _then(
      MediaKey(
        key: null == key
            ? _self.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as MediaKind,
        mime: null == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [MediaKey].
extension MediaKeyPatterns on MediaKey {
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
    TResult Function(_MediaKey value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MediaKey() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_MediaKey value) $default) {
    final _that = this;
    switch (_that) {
      case _MediaKey():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MediaKey value)? $default) {
    final _that = this;
    switch (_that) {
      case _MediaKey() when $default != null:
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
    TResult Function(String key, MediaKind kind, String mime)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MediaKey() when $default != null:
        return $default(_that.key, _that.kind, _that.mime);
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
    TResult Function(String key, MediaKind kind, String mime) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MediaKey():
        return $default(_that.key, _that.kind, _that.mime);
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
    TResult? Function(String key, MediaKind kind, String mime)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MediaKey() when $default != null:
        return $default(_that.key, _that.kind, _that.mime);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MediaKey implements MediaKey {
  const _MediaKey({required this.key, required this.kind, required this.mime});
  factory _MediaKey.fromJson(Map<String, dynamic> json) => _$MediaKeyFromJson(json);

  @override
  final String key;
  @override
  final MediaKind kind;
  @override
  final String mime;

  /// Create a copy of MediaKey
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MediaKeyCopyWith<_MediaKey> get copyWith =>
      __$MediaKeyCopyWithImpl<_MediaKey>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MediaKeyToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MediaKey &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.mime, mime) || other.mime == mime));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, key, kind, mime);
  }

  @override
  String toString() {
    return 'MediaKey(key: $key, kind: $kind, mime: $mime)';
  }
}

/// @nodoc
abstract mixin class _$MediaKeyCopyWith<$Res> implements $MediaKeyCopyWith<$Res> {
  factory _$MediaKeyCopyWith(_MediaKey value, $Res Function(_MediaKey) _then) =
      __$MediaKeyCopyWithImpl;
  @override
  @useResult
  $Res call({String key, MediaKind kind, String mime});
}

/// @nodoc
class __$MediaKeyCopyWithImpl<$Res> implements _$MediaKeyCopyWith<$Res> {
  __$MediaKeyCopyWithImpl(this._self, this._then);

  final _MediaKey _self;
  final $Res Function(_MediaKey) _then;

  /// Create a copy of MediaKey
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? key = null, Object? kind = null, Object? mime = null}) {
    return _then(
      _MediaKey(
        key: null == key
            ? _self.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as MediaKind,
        mime: null == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$AudioRef {
  String get key;
  double get durationSec;
  bool get brainDump;

  /// Create a copy of AudioRef
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AudioRefCopyWith<AudioRef> get copyWith =>
      _$AudioRefCopyWithImpl<AudioRef>(this as AudioRef, _$identity);

  /// Serializes this AudioRef to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as AudioRef;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AudioRef &&
            (identical(other.key, _this.key) || other.key == _this.key) &&
            (identical(other.durationSec, _this.durationSec) ||
                other.durationSec == _this.durationSec) &&
            (identical(other.brainDump, _this.brainDump) || other.brainDump == _this.brainDump));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as AudioRef;
    return Object.hash(runtimeType, _this.key, _this.durationSec, _this.brainDump);
  }

  @override
  String toString() {
    final _this = this as AudioRef;
    return 'AudioRef(key: ${_this.key}, durationSec: ${_this.durationSec}, brainDump: ${_this.brainDump})';
  }
}

/// @nodoc
abstract mixin class $AudioRefCopyWith<$Res> {
  factory $AudioRefCopyWith(AudioRef value, $Res Function(AudioRef) _then) = _$AudioRefCopyWithImpl;
  @useResult
  $Res call({String key, double durationSec, bool brainDump});
}

/// @nodoc
class _$AudioRefCopyWithImpl<$Res> implements $AudioRefCopyWith<$Res> {
  _$AudioRefCopyWithImpl(this._self, this._then);

  final AudioRef _self;
  final $Res Function(AudioRef) _then;

  /// Create a copy of AudioRef
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? key = null, Object? durationSec = null, Object? brainDump = null}) {
    return _then(
      AudioRef(
        key: null == key
            ? _self.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        durationSec: null == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double,
        brainDump: null == brainDump
            ? _self.brainDump
            : brainDump // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [AudioRef].
extension AudioRefPatterns on AudioRef {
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
    TResult Function(_AudioRef value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AudioRef() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_AudioRef value) $default) {
    final _that = this;
    switch (_that) {
      case _AudioRef():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_AudioRef value)? $default) {
    final _that = this;
    switch (_that) {
      case _AudioRef() when $default != null:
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
    TResult Function(String key, double durationSec, bool brainDump)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AudioRef() when $default != null:
        return $default(_that.key, _that.durationSec, _that.brainDump);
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
    TResult Function(String key, double durationSec, bool brainDump) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AudioRef():
        return $default(_that.key, _that.durationSec, _that.brainDump);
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
    TResult? Function(String key, double durationSec, bool brainDump)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AudioRef() when $default != null:
        return $default(_that.key, _that.durationSec, _that.brainDump);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _AudioRef implements AudioRef {
  const _AudioRef({required this.key, required this.durationSec, this.brainDump = false});
  factory _AudioRef.fromJson(Map<String, dynamic> json) => _$AudioRefFromJson(json);

  @override
  final String key;
  @override
  final double durationSec;
  @override
  @JsonKey()
  final bool brainDump;

  /// Create a copy of AudioRef
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AudioRefCopyWith<_AudioRef> get copyWith =>
      __$AudioRefCopyWithImpl<_AudioRef>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$AudioRefToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AudioRef &&
            (identical(other.key, key) || other.key == key) &&
            (identical(other.durationSec, durationSec) || other.durationSec == durationSec) &&
            (identical(other.brainDump, brainDump) || other.brainDump == brainDump));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, key, durationSec, brainDump);
  }

  @override
  String toString() {
    return 'AudioRef(key: $key, durationSec: $durationSec, brainDump: $brainDump)';
  }
}

/// @nodoc
abstract mixin class _$AudioRefCopyWith<$Res> implements $AudioRefCopyWith<$Res> {
  factory _$AudioRefCopyWith(_AudioRef value, $Res Function(_AudioRef) _then) =
      __$AudioRefCopyWithImpl;
  @override
  @useResult
  $Res call({String key, double durationSec, bool brainDump});
}

/// @nodoc
class __$AudioRefCopyWithImpl<$Res> implements _$AudioRefCopyWith<$Res> {
  __$AudioRefCopyWithImpl(this._self, this._then);

  final _AudioRef _self;
  final $Res Function(_AudioRef) _then;

  /// Create a copy of AudioRef
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? key = null, Object? durationSec = null, Object? brainDump = null}) {
    return _then(
      _AudioRef(
        key: null == key
            ? _self.key
            : key // ignore: cast_nullable_to_non_nullable
                  as String,
        durationSec: null == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double,
        brainDump: null == brainDump
            ? _self.brainDump
            : brainDump // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
mixin _$DigestRequest {
  String get cardId;
  String get contentHash;
  @UtcDateTimeConverter()
  DateTime get capturedAt;
  String? get timezone;
  int get utcOffsetMinutes;
  List<Modality> get modalities;
  String? get text;
  List<String> get urls;
  List<MediaKey> get mediaKeys;
  AudioRef? get audio;
  List<NeighborSummary> get neighbors;
  List<DigestStep> get steps;

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DigestRequestCopyWith<DigestRequest> get copyWith =>
      _$DigestRequestCopyWithImpl<DigestRequest>(this as DigestRequest, _$identity);

  /// Serializes this DigestRequest to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as DigestRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DigestRequest &&
            (identical(other.cardId, _this.cardId) || other.cardId == _this.cardId) &&
            (identical(other.contentHash, _this.contentHash) ||
                other.contentHash == _this.contentHash) &&
            (identical(other.capturedAt, _this.capturedAt) ||
                other.capturedAt == _this.capturedAt) &&
            (identical(other.timezone, _this.timezone) || other.timezone == _this.timezone) &&
            (identical(other.utcOffsetMinutes, _this.utcOffsetMinutes) ||
                other.utcOffsetMinutes == _this.utcOffsetMinutes) &&
            const DeepCollectionEquality().equals(other.modalities, _this.modalities) &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            const DeepCollectionEquality().equals(other.urls, _this.urls) &&
            const DeepCollectionEquality().equals(other.mediaKeys, _this.mediaKeys) &&
            (identical(other.audio, _this.audio) || other.audio == _this.audio) &&
            const DeepCollectionEquality().equals(other.neighbors, _this.neighbors) &&
            const DeepCollectionEquality().equals(other.steps, _this.steps));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DigestRequest;
    return Object.hash(
      runtimeType,
      _this.cardId,
      _this.contentHash,
      _this.capturedAt,
      _this.timezone,
      _this.utcOffsetMinutes,
      const DeepCollectionEquality().hash(_this.modalities),
      _this.text,
      const DeepCollectionEquality().hash(_this.urls),
      const DeepCollectionEquality().hash(_this.mediaKeys),
      _this.audio,
      const DeepCollectionEquality().hash(_this.neighbors),
      const DeepCollectionEquality().hash(_this.steps),
    );
  }

  @override
  String toString() {
    final _this = this as DigestRequest;
    return 'DigestRequest(cardId: ${_this.cardId}, contentHash: ${_this.contentHash}, capturedAt: ${_this.capturedAt}, timezone: ${_this.timezone}, utcOffsetMinutes: ${_this.utcOffsetMinutes}, modalities: ${_this.modalities}, text: ${_this.text}, urls: ${_this.urls}, mediaKeys: ${_this.mediaKeys}, audio: ${_this.audio}, neighbors: ${_this.neighbors}, steps: ${_this.steps})';
  }
}

/// @nodoc
abstract mixin class $DigestRequestCopyWith<$Res> {
  factory $DigestRequestCopyWith(DigestRequest value, $Res Function(DigestRequest) _then) =
      _$DigestRequestCopyWithImpl;
  @useResult
  $Res call({
    String cardId,
    String contentHash,
    @UtcDateTimeConverter() DateTime capturedAt,
    String? timezone,
    int utcOffsetMinutes,
    List<Modality> modalities,
    String? text,
    List<String> urls,
    List<MediaKey> mediaKeys,
    AudioRef? audio,
    List<NeighborSummary> neighbors,
    List<DigestStep> steps,
  });

  $AudioRefCopyWith<$Res>? get audio;
}

/// @nodoc
class _$DigestRequestCopyWithImpl<$Res> implements $DigestRequestCopyWith<$Res> {
  _$DigestRequestCopyWithImpl(this._self, this._then);

  final DigestRequest _self;
  final $Res Function(DigestRequest) _then;

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? cardId = null,
    Object? contentHash = null,
    Object? capturedAt = null,
    Object? timezone = freezed,
    Object? utcOffsetMinutes = null,
    Object? modalities = null,
    Object? text = freezed,
    Object? urls = null,
    Object? mediaKeys = null,
    Object? audio = freezed,
    Object? neighbors = null,
    Object? steps = null,
  }) {
    return _then(
      DigestRequest(
        cardId: null == cardId
            ? _self.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String,
        contentHash: null == contentHash
            ? _self.contentHash
            : contentHash // ignore: cast_nullable_to_non_nullable
                  as String,
        capturedAt: null == capturedAt
            ? _self.capturedAt
            : capturedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        timezone: freezed == timezone
            ? _self.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String?,
        utcOffsetMinutes: null == utcOffsetMinutes
            ? _self.utcOffsetMinutes
            : utcOffsetMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        modalities: null == modalities
            ? _self.modalities
            : modalities // ignore: cast_nullable_to_non_nullable
                  as List<Modality>,
        text: freezed == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String?,
        urls: null == urls
            ? _self.urls
            : urls // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        mediaKeys: null == mediaKeys
            ? _self.mediaKeys
            : mediaKeys // ignore: cast_nullable_to_non_nullable
                  as List<MediaKey>,
        audio: freezed == audio
            ? _self.audio
            : audio // ignore: cast_nullable_to_non_nullable
                  as AudioRef?,
        neighbors: null == neighbors
            ? _self.neighbors
            : neighbors // ignore: cast_nullable_to_non_nullable
                  as List<NeighborSummary>,
        steps: null == steps
            ? _self.steps
            : steps // ignore: cast_nullable_to_non_nullable
                  as List<DigestStep>,
      ),
    );
  }

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AudioRefCopyWith<$Res>? get audio {
    if (_self.audio == null) {
      return null;
    }

    return $AudioRefCopyWith<$Res>(_self.audio!, (value) {
      return _then(_self.copyWith(audio: value));
    });
  }
}

/// Adds pattern-matching-related methods to [DigestRequest].
extension DigestRequestPatterns on DigestRequest {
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
    TResult Function(_DigestRequest value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestRequest() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_DigestRequest value) $default) {
    final _that = this;
    switch (_that) {
      case _DigestRequest():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_DigestRequest value)? $default) {
    final _that = this;
    switch (_that) {
      case _DigestRequest() when $default != null:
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
      String cardId,
      String contentHash,
      @UtcDateTimeConverter() DateTime capturedAt,
      String? timezone,
      int utcOffsetMinutes,
      List<Modality> modalities,
      String? text,
      List<String> urls,
      List<MediaKey> mediaKeys,
      AudioRef? audio,
      List<NeighborSummary> neighbors,
      List<DigestStep> steps,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestRequest() when $default != null:
        return $default(
          _that.cardId,
          _that.contentHash,
          _that.capturedAt,
          _that.timezone,
          _that.utcOffsetMinutes,
          _that.modalities,
          _that.text,
          _that.urls,
          _that.mediaKeys,
          _that.audio,
          _that.neighbors,
          _that.steps,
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
      String cardId,
      String contentHash,
      @UtcDateTimeConverter() DateTime capturedAt,
      String? timezone,
      int utcOffsetMinutes,
      List<Modality> modalities,
      String? text,
      List<String> urls,
      List<MediaKey> mediaKeys,
      AudioRef? audio,
      List<NeighborSummary> neighbors,
      List<DigestStep> steps,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestRequest():
        return $default(
          _that.cardId,
          _that.contentHash,
          _that.capturedAt,
          _that.timezone,
          _that.utcOffsetMinutes,
          _that.modalities,
          _that.text,
          _that.urls,
          _that.mediaKeys,
          _that.audio,
          _that.neighbors,
          _that.steps,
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
      String cardId,
      String contentHash,
      @UtcDateTimeConverter() DateTime capturedAt,
      String? timezone,
      int utcOffsetMinutes,
      List<Modality> modalities,
      String? text,
      List<String> urls,
      List<MediaKey> mediaKeys,
      AudioRef? audio,
      List<NeighborSummary> neighbors,
      List<DigestStep> steps,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestRequest() when $default != null:
        return $default(
          _that.cardId,
          _that.contentHash,
          _that.capturedAt,
          _that.timezone,
          _that.utcOffsetMinutes,
          _that.modalities,
          _that.text,
          _that.urls,
          _that.mediaKeys,
          _that.audio,
          _that.neighbors,
          _that.steps,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _DigestRequest implements DigestRequest {
  const _DigestRequest({
    required this.cardId,
    required this.contentHash,
    @UtcDateTimeConverter() required this.capturedAt,
    this.timezone,
    required this.utcOffsetMinutes,
    required List<Modality> modalities,
    this.text,
    List<String> urls = const <String>[],
    List<MediaKey> mediaKeys = const <MediaKey>[],
    this.audio,
    List<NeighborSummary> neighbors = const <NeighborSummary>[],
    required List<DigestStep> steps,
  }) : _modalities = modalities,
       _urls = urls,
       _mediaKeys = mediaKeys,
       _neighbors = neighbors,
       _steps = steps;
  factory _DigestRequest.fromJson(Map<String, dynamic> json) => _$DigestRequestFromJson(json);

  @override
  final String cardId;
  @override
  final String contentHash;
  @override
  @UtcDateTimeConverter()
  final DateTime capturedAt;
  @override
  final String? timezone;
  @override
  final int utcOffsetMinutes;
  final List<Modality> _modalities;
  @override
  List<Modality> get modalities {
    if (_modalities is EqualUnmodifiableListView) return _modalities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_modalities);
  }

  @override
  final String? text;
  final List<String> _urls;
  @override
  @JsonKey()
  List<String> get urls {
    if (_urls is EqualUnmodifiableListView) return _urls;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_urls);
  }

  final List<MediaKey> _mediaKeys;
  @override
  @JsonKey()
  List<MediaKey> get mediaKeys {
    if (_mediaKeys is EqualUnmodifiableListView) return _mediaKeys;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_mediaKeys);
  }

  @override
  final AudioRef? audio;
  final List<NeighborSummary> _neighbors;
  @override
  @JsonKey()
  List<NeighborSummary> get neighbors {
    if (_neighbors is EqualUnmodifiableListView) return _neighbors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_neighbors);
  }

  final List<DigestStep> _steps;
  @override
  List<DigestStep> get steps {
    if (_steps is EqualUnmodifiableListView) return _steps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_steps);
  }

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DigestRequestCopyWith<_DigestRequest> get copyWith =>
      __$DigestRequestCopyWithImpl<_DigestRequest>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$DigestRequestToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DigestRequest &&
            (identical(other.cardId, cardId) || other.cardId == cardId) &&
            (identical(other.contentHash, contentHash) || other.contentHash == contentHash) &&
            (identical(other.capturedAt, capturedAt) || other.capturedAt == capturedAt) &&
            (identical(other.timezone, timezone) || other.timezone == timezone) &&
            (identical(other.utcOffsetMinutes, utcOffsetMinutes) ||
                other.utcOffsetMinutes == utcOffsetMinutes) &&
            const DeepCollectionEquality().equals(other.modalities, _modalities) &&
            (identical(other.text, text) || other.text == text) &&
            const DeepCollectionEquality().equals(other.urls, _urls) &&
            const DeepCollectionEquality().equals(other.mediaKeys, _mediaKeys) &&
            (identical(other.audio, audio) || other.audio == audio) &&
            const DeepCollectionEquality().equals(other.neighbors, _neighbors) &&
            const DeepCollectionEquality().equals(other.steps, _steps));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      cardId,
      contentHash,
      capturedAt,
      timezone,
      utcOffsetMinutes,
      const DeepCollectionEquality().hash(_modalities),
      text,
      const DeepCollectionEquality().hash(_urls),
      const DeepCollectionEquality().hash(_mediaKeys),
      audio,
      const DeepCollectionEquality().hash(_neighbors),
      const DeepCollectionEquality().hash(_steps),
    );
  }

  @override
  String toString() {
    return 'DigestRequest(cardId: $cardId, contentHash: $contentHash, capturedAt: $capturedAt, timezone: $timezone, utcOffsetMinutes: $utcOffsetMinutes, modalities: $modalities, text: $text, urls: $urls, mediaKeys: $mediaKeys, audio: $audio, neighbors: $neighbors, steps: $steps)';
  }
}

/// @nodoc
abstract mixin class _$DigestRequestCopyWith<$Res> implements $DigestRequestCopyWith<$Res> {
  factory _$DigestRequestCopyWith(_DigestRequest value, $Res Function(_DigestRequest) _then) =
      __$DigestRequestCopyWithImpl;
  @override
  @useResult
  $Res call({
    String cardId,
    String contentHash,
    @UtcDateTimeConverter() DateTime capturedAt,
    String? timezone,
    int utcOffsetMinutes,
    List<Modality> modalities,
    String? text,
    List<String> urls,
    List<MediaKey> mediaKeys,
    AudioRef? audio,
    List<NeighborSummary> neighbors,
    List<DigestStep> steps,
  });

  @override
  $AudioRefCopyWith<$Res>? get audio;
}

/// @nodoc
class __$DigestRequestCopyWithImpl<$Res> implements _$DigestRequestCopyWith<$Res> {
  __$DigestRequestCopyWithImpl(this._self, this._then);

  final _DigestRequest _self;
  final $Res Function(_DigestRequest) _then;

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? cardId = null,
    Object? contentHash = null,
    Object? capturedAt = null,
    Object? timezone = freezed,
    Object? utcOffsetMinutes = null,
    Object? modalities = null,
    Object? text = freezed,
    Object? urls = null,
    Object? mediaKeys = null,
    Object? audio = freezed,
    Object? neighbors = null,
    Object? steps = null,
  }) {
    return _then(
      _DigestRequest(
        cardId: null == cardId
            ? _self.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String,
        contentHash: null == contentHash
            ? _self.contentHash
            : contentHash // ignore: cast_nullable_to_non_nullable
                  as String,
        capturedAt: null == capturedAt
            ? _self.capturedAt
            : capturedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        timezone: freezed == timezone
            ? _self.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String?,
        utcOffsetMinutes: null == utcOffsetMinutes
            ? _self.utcOffsetMinutes
            : utcOffsetMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        modalities: null == modalities
            ? _self._modalities
            : modalities // ignore: cast_nullable_to_non_nullable
                  as List<Modality>,
        text: freezed == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String?,
        urls: null == urls
            ? _self._urls
            : urls // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        mediaKeys: null == mediaKeys
            ? _self._mediaKeys
            : mediaKeys // ignore: cast_nullable_to_non_nullable
                  as List<MediaKey>,
        audio: freezed == audio
            ? _self.audio
            : audio // ignore: cast_nullable_to_non_nullable
                  as AudioRef?,
        neighbors: null == neighbors
            ? _self._neighbors
            : neighbors // ignore: cast_nullable_to_non_nullable
                  as List<NeighborSummary>,
        steps: null == steps
            ? _self._steps
            : steps // ignore: cast_nullable_to_non_nullable
                  as List<DigestStep>,
      ),
    );
  }

  /// Create a copy of DigestRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AudioRefCopyWith<$Res>? get audio {
    if (_self.audio == null) {
      return null;
    }

    return $AudioRefCopyWith<$Res>(_self.audio!, (value) {
      return _then(_self.copyWith(audio: value));
    });
  }
}

/// @nodoc
mixin _$BrainDumpTopic {
  String get title;
  double get boundarySec;

  /// Create a copy of BrainDumpTopic
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BrainDumpTopicCopyWith<BrainDumpTopic> get copyWith =>
      _$BrainDumpTopicCopyWithImpl<BrainDumpTopic>(this as BrainDumpTopic, _$identity);

  /// Serializes this BrainDumpTopic to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as BrainDumpTopic;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BrainDumpTopic &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.boundarySec, _this.boundarySec) ||
                other.boundarySec == _this.boundarySec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BrainDumpTopic;
    return Object.hash(runtimeType, _this.title, _this.boundarySec);
  }

  @override
  String toString() {
    final _this = this as BrainDumpTopic;
    return 'BrainDumpTopic(title: ${_this.title}, boundarySec: ${_this.boundarySec})';
  }
}

/// @nodoc
abstract mixin class $BrainDumpTopicCopyWith<$Res> {
  factory $BrainDumpTopicCopyWith(BrainDumpTopic value, $Res Function(BrainDumpTopic) _then) =
      _$BrainDumpTopicCopyWithImpl;
  @useResult
  $Res call({String title, double boundarySec});
}

/// @nodoc
class _$BrainDumpTopicCopyWithImpl<$Res> implements $BrainDumpTopicCopyWith<$Res> {
  _$BrainDumpTopicCopyWithImpl(this._self, this._then);

  final BrainDumpTopic _self;
  final $Res Function(BrainDumpTopic) _then;

  /// Create a copy of BrainDumpTopic
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? title = null, Object? boundarySec = null}) {
    return _then(
      BrainDumpTopic(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        boundarySec: null == boundarySec
            ? _self.boundarySec
            : boundarySec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [BrainDumpTopic].
extension BrainDumpTopicPatterns on BrainDumpTopic {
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
    TResult Function(_BrainDumpTopic value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_BrainDumpTopic value) $default) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_BrainDumpTopic value)? $default) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic() when $default != null:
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
    TResult Function(String title, double boundarySec)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic() when $default != null:
        return $default(_that.title, _that.boundarySec);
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
    TResult Function(String title, double boundarySec) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic():
        return $default(_that.title, _that.boundarySec);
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
    TResult? Function(String title, double boundarySec)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopic() when $default != null:
        return $default(_that.title, _that.boundarySec);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _BrainDumpTopic implements BrainDumpTopic {
  const _BrainDumpTopic({required this.title, required this.boundarySec});
  factory _BrainDumpTopic.fromJson(Map<String, dynamic> json) => _$BrainDumpTopicFromJson(json);

  @override
  final String title;
  @override
  final double boundarySec;

  /// Create a copy of BrainDumpTopic
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BrainDumpTopicCopyWith<_BrainDumpTopic> get copyWith =>
      __$BrainDumpTopicCopyWithImpl<_BrainDumpTopic>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$BrainDumpTopicToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BrainDumpTopic &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.boundarySec, boundarySec) || other.boundarySec == boundarySec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, title, boundarySec);
  }

  @override
  String toString() {
    return 'BrainDumpTopic(title: $title, boundarySec: $boundarySec)';
  }
}

/// @nodoc
abstract mixin class _$BrainDumpTopicCopyWith<$Res> implements $BrainDumpTopicCopyWith<$Res> {
  factory _$BrainDumpTopicCopyWith(_BrainDumpTopic value, $Res Function(_BrainDumpTopic) _then) =
      __$BrainDumpTopicCopyWithImpl;
  @override
  @useResult
  $Res call({String title, double boundarySec});
}

/// @nodoc
class __$BrainDumpTopicCopyWithImpl<$Res> implements _$BrainDumpTopicCopyWith<$Res> {
  __$BrainDumpTopicCopyWithImpl(this._self, this._then);

  final _BrainDumpTopic _self;
  final $Res Function(_BrainDumpTopic) _then;

  /// Create a copy of BrainDumpTopic
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? title = null, Object? boundarySec = null}) {
    return _then(
      _BrainDumpTopic(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        boundarySec: null == boundarySec
            ? _self.boundarySec
            : boundarySec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
mixin _$BrainDumpTopics {
  List<BrainDumpTopic> get topics;

  /// Create a copy of BrainDumpTopics
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BrainDumpTopicsCopyWith<BrainDumpTopics> get copyWith =>
      _$BrainDumpTopicsCopyWithImpl<BrainDumpTopics>(this as BrainDumpTopics, _$identity);

  /// Serializes this BrainDumpTopics to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as BrainDumpTopics;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BrainDumpTopics &&
            const DeepCollectionEquality().equals(other.topics, _this.topics));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BrainDumpTopics;
    return Object.hash(runtimeType, const DeepCollectionEquality().hash(_this.topics));
  }

  @override
  String toString() {
    final _this = this as BrainDumpTopics;
    return 'BrainDumpTopics(topics: ${_this.topics})';
  }
}

/// @nodoc
abstract mixin class $BrainDumpTopicsCopyWith<$Res> {
  factory $BrainDumpTopicsCopyWith(BrainDumpTopics value, $Res Function(BrainDumpTopics) _then) =
      _$BrainDumpTopicsCopyWithImpl;
  @useResult
  $Res call({List<BrainDumpTopic> topics});
}

/// @nodoc
class _$BrainDumpTopicsCopyWithImpl<$Res> implements $BrainDumpTopicsCopyWith<$Res> {
  _$BrainDumpTopicsCopyWithImpl(this._self, this._then);

  final BrainDumpTopics _self;
  final $Res Function(BrainDumpTopics) _then;

  /// Create a copy of BrainDumpTopics
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? topics = null}) {
    return _then(
      BrainDumpTopics(
        topics: null == topics
            ? _self.topics
            : topics // ignore: cast_nullable_to_non_nullable
                  as List<BrainDumpTopic>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [BrainDumpTopics].
extension BrainDumpTopicsPatterns on BrainDumpTopics {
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
    TResult Function(_BrainDumpTopics value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_BrainDumpTopics value) $default) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_BrainDumpTopics value)? $default) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics() when $default != null:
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
    TResult Function(List<BrainDumpTopic> topics)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics() when $default != null:
        return $default(_that.topics);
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
  TResult when<TResult extends Object?>(TResult Function(List<BrainDumpTopic> topics) $default) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics():
        return $default(_that.topics);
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
    TResult? Function(List<BrainDumpTopic> topics)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _BrainDumpTopics() when $default != null:
        return $default(_that.topics);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _BrainDumpTopics implements BrainDumpTopics {
  const _BrainDumpTopics({required List<BrainDumpTopic> topics}) : _topics = topics;
  factory _BrainDumpTopics.fromJson(Map<String, dynamic> json) => _$BrainDumpTopicsFromJson(json);

  final List<BrainDumpTopic> _topics;
  @override
  List<BrainDumpTopic> get topics {
    if (_topics is EqualUnmodifiableListView) return _topics;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_topics);
  }

  /// Create a copy of BrainDumpTopics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BrainDumpTopicsCopyWith<_BrainDumpTopics> get copyWith =>
      __$BrainDumpTopicsCopyWithImpl<_BrainDumpTopics>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$BrainDumpTopicsToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BrainDumpTopics &&
            const DeepCollectionEquality().equals(other.topics, _topics));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, const DeepCollectionEquality().hash(_topics));
  }

  @override
  String toString() {
    return 'BrainDumpTopics(topics: $topics)';
  }
}

/// @nodoc
abstract mixin class _$BrainDumpTopicsCopyWith<$Res> implements $BrainDumpTopicsCopyWith<$Res> {
  factory _$BrainDumpTopicsCopyWith(_BrainDumpTopics value, $Res Function(_BrainDumpTopics) _then) =
      __$BrainDumpTopicsCopyWithImpl;
  @override
  @useResult
  $Res call({List<BrainDumpTopic> topics});
}

/// @nodoc
class __$BrainDumpTopicsCopyWithImpl<$Res> implements _$BrainDumpTopicsCopyWith<$Res> {
  __$BrainDumpTopicsCopyWithImpl(this._self, this._then);

  final _BrainDumpTopics _self;
  final $Res Function(_BrainDumpTopics) _then;

  /// Create a copy of BrainDumpTopics
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? topics = null}) {
    return _then(
      _BrainDumpTopics(
        topics: null == topics
            ? _self._topics
            : topics // ignore: cast_nullable_to_non_nullable
                  as List<BrainDumpTopic>,
      ),
    );
  }
}

/// @nodoc
mixin _$ExtractedAction {
  String get title;
  String get contextSnippet;
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  DateTime? get dueDate;
  DueGranularity? get dueGranularity;
  bool? get isGoal;
  List<String>? get microSteps;

  /// Create a copy of ExtractedAction
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ExtractedActionCopyWith<ExtractedAction> get copyWith =>
      _$ExtractedActionCopyWithImpl<ExtractedAction>(this as ExtractedAction, _$identity);

  /// Serializes this ExtractedAction to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ExtractedAction;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ExtractedAction &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.contextSnippet, _this.contextSnippet) ||
                other.contextSnippet == _this.contextSnippet) &&
            (identical(other.dueDate, _this.dueDate) || other.dueDate == _this.dueDate) &&
            (identical(other.dueGranularity, _this.dueGranularity) ||
                other.dueGranularity == _this.dueGranularity) &&
            (identical(other.isGoal, _this.isGoal) || other.isGoal == _this.isGoal) &&
            const DeepCollectionEquality().equals(other.microSteps, _this.microSteps));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ExtractedAction;
    return Object.hash(
      runtimeType,
      _this.title,
      _this.contextSnippet,
      _this.dueDate,
      _this.dueGranularity,
      _this.isGoal,
      const DeepCollectionEquality().hash(_this.microSteps),
    );
  }

  @override
  String toString() {
    final _this = this as ExtractedAction;
    return 'ExtractedAction(title: ${_this.title}, contextSnippet: ${_this.contextSnippet}, dueDate: ${_this.dueDate}, dueGranularity: ${_this.dueGranularity}, isGoal: ${_this.isGoal}, microSteps: ${_this.microSteps})';
  }
}

/// @nodoc
abstract mixin class $ExtractedActionCopyWith<$Res> {
  factory $ExtractedActionCopyWith(ExtractedAction value, $Res Function(ExtractedAction) _then) =
      _$ExtractedActionCopyWithImpl;
  @useResult
  $Res call({
    String title,
    String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    bool? isGoal,
    List<String>? microSteps,
  });
}

/// @nodoc
class _$ExtractedActionCopyWithImpl<$Res> implements $ExtractedActionCopyWith<$Res> {
  _$ExtractedActionCopyWithImpl(this._self, this._then);

  final ExtractedAction _self;
  final $Res Function(ExtractedAction) _then;

  /// Create a copy of ExtractedAction
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? contextSnippet = null,
    Object? dueDate = freezed,
    Object? dueGranularity = freezed,
    Object? isGoal = freezed,
    Object? microSteps = freezed,
  }) {
    return _then(
      ExtractedAction(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        contextSnippet: null == contextSnippet
            ? _self.contextSnippet
            : contextSnippet // ignore: cast_nullable_to_non_nullable
                  as String,
        dueDate: freezed == dueDate
            ? _self.dueDate
            : dueDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        dueGranularity: freezed == dueGranularity
            ? _self.dueGranularity
            : dueGranularity // ignore: cast_nullable_to_non_nullable
                  as DueGranularity?,
        isGoal: freezed == isGoal
            ? _self.isGoal
            : isGoal // ignore: cast_nullable_to_non_nullable
                  as bool?,
        microSteps: freezed == microSteps
            ? _self.microSteps
            : microSteps // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ExtractedAction].
extension ExtractedActionPatterns on ExtractedAction {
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
    TResult Function(_ExtractedAction value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ExtractedAction value) $default) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_ExtractedAction value)? $default) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction() when $default != null:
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      bool? isGoal,
      List<String>? microSteps,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction() when $default != null:
        return $default(
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.isGoal,
          _that.microSteps,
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      bool? isGoal,
      List<String>? microSteps,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction():
        return $default(
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.isGoal,
          _that.microSteps,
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      bool? isGoal,
      List<String>? microSteps,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExtractedAction() when $default != null:
        return $default(
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.isGoal,
          _that.microSteps,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ExtractedAction implements ExtractedAction {
  const _ExtractedAction({
    required this.title,
    this.contextSnippet = '',
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) this.dueDate,
    this.dueGranularity,
    this.isGoal,
    List<String>? microSteps,
  }) : _microSteps = microSteps;
  factory _ExtractedAction.fromJson(Map<String, dynamic> json) => _$ExtractedActionFromJson(json);

  @override
  final String title;
  @override
  @JsonKey()
  final String contextSnippet;
  @override
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  final DateTime? dueDate;
  @override
  final DueGranularity? dueGranularity;
  @override
  final bool? isGoal;
  final List<String>? _microSteps;
  @override
  List<String>? get microSteps {
    final value = _microSteps;
    if (value == null) return null;
    if (_microSteps is EqualUnmodifiableListView) return _microSteps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Create a copy of ExtractedAction
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ExtractedActionCopyWith<_ExtractedAction> get copyWith =>
      __$ExtractedActionCopyWithImpl<_ExtractedAction>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ExtractedActionToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ExtractedAction &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.contextSnippet, contextSnippet) ||
                other.contextSnippet == contextSnippet) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            (identical(other.dueGranularity, dueGranularity) ||
                other.dueGranularity == dueGranularity) &&
            (identical(other.isGoal, isGoal) || other.isGoal == isGoal) &&
            const DeepCollectionEquality().equals(other.microSteps, _microSteps));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      title,
      contextSnippet,
      dueDate,
      dueGranularity,
      isGoal,
      const DeepCollectionEquality().hash(_microSteps),
    );
  }

  @override
  String toString() {
    return 'ExtractedAction(title: $title, contextSnippet: $contextSnippet, dueDate: $dueDate, dueGranularity: $dueGranularity, isGoal: $isGoal, microSteps: $microSteps)';
  }
}

/// @nodoc
abstract mixin class _$ExtractedActionCopyWith<$Res> implements $ExtractedActionCopyWith<$Res> {
  factory _$ExtractedActionCopyWith(_ExtractedAction value, $Res Function(_ExtractedAction) _then) =
      __$ExtractedActionCopyWithImpl;
  @override
  @useResult
  $Res call({
    String title,
    String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    bool? isGoal,
    List<String>? microSteps,
  });
}

/// @nodoc
class __$ExtractedActionCopyWithImpl<$Res> implements _$ExtractedActionCopyWith<$Res> {
  __$ExtractedActionCopyWithImpl(this._self, this._then);

  final _ExtractedAction _self;
  final $Res Function(_ExtractedAction) _then;

  /// Create a copy of ExtractedAction
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? title = null,
    Object? contextSnippet = null,
    Object? dueDate = freezed,
    Object? dueGranularity = freezed,
    Object? isGoal = freezed,
    Object? microSteps = freezed,
  }) {
    return _then(
      _ExtractedAction(
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        contextSnippet: null == contextSnippet
            ? _self.contextSnippet
            : contextSnippet // ignore: cast_nullable_to_non_nullable
                  as String,
        dueDate: freezed == dueDate
            ? _self.dueDate
            : dueDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        dueGranularity: freezed == dueGranularity
            ? _self.dueGranularity
            : dueGranularity // ignore: cast_nullable_to_non_nullable
                  as DueGranularity?,
        isGoal: freezed == isGoal
            ? _self.isGoal
            : isGoal // ignore: cast_nullable_to_non_nullable
                  as bool?,
        microSteps: freezed == microSteps
            ? _self._microSteps
            : microSteps // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
      ),
    );
  }
}

/// @nodoc
mixin _$ExpiryProposal {
  @UtcDateTimeConverter()
  DateTime get expiresAt;
  String get sourceSpan;

  /// Create a copy of ExpiryProposal
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ExpiryProposalCopyWith<ExpiryProposal> get copyWith =>
      _$ExpiryProposalCopyWithImpl<ExpiryProposal>(this as ExpiryProposal, _$identity);

  /// Serializes this ExpiryProposal to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ExpiryProposal;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ExpiryProposal &&
            (identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt) &&
            (identical(other.sourceSpan, _this.sourceSpan) ||
                other.sourceSpan == _this.sourceSpan));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ExpiryProposal;
    return Object.hash(runtimeType, _this.expiresAt, _this.sourceSpan);
  }

  @override
  String toString() {
    final _this = this as ExpiryProposal;
    return 'ExpiryProposal(expiresAt: ${_this.expiresAt}, sourceSpan: ${_this.sourceSpan})';
  }
}

/// @nodoc
abstract mixin class $ExpiryProposalCopyWith<$Res> {
  factory $ExpiryProposalCopyWith(ExpiryProposal value, $Res Function(ExpiryProposal) _then) =
      _$ExpiryProposalCopyWithImpl;
  @useResult
  $Res call({@UtcDateTimeConverter() DateTime expiresAt, String sourceSpan});
}

/// @nodoc
class _$ExpiryProposalCopyWithImpl<$Res> implements $ExpiryProposalCopyWith<$Res> {
  _$ExpiryProposalCopyWithImpl(this._self, this._then);

  final ExpiryProposal _self;
  final $Res Function(ExpiryProposal) _then;

  /// Create a copy of ExpiryProposal
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? expiresAt = null, Object? sourceSpan = null}) {
    return _then(
      ExpiryProposal(
        expiresAt: null == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        sourceSpan: null == sourceSpan
            ? _self.sourceSpan
            : sourceSpan // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ExpiryProposal].
extension ExpiryProposalPatterns on ExpiryProposal {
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
    TResult Function(_ExpiryProposal value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ExpiryProposal value) $default) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_ExpiryProposal value)? $default) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal() when $default != null:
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
    TResult Function(@UtcDateTimeConverter() DateTime expiresAt, String sourceSpan)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal() when $default != null:
        return $default(_that.expiresAt, _that.sourceSpan);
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
    TResult Function(@UtcDateTimeConverter() DateTime expiresAt, String sourceSpan) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal():
        return $default(_that.expiresAt, _that.sourceSpan);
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
    TResult? Function(@UtcDateTimeConverter() DateTime expiresAt, String sourceSpan)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ExpiryProposal() when $default != null:
        return $default(_that.expiresAt, _that.sourceSpan);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ExpiryProposal implements ExpiryProposal {
  const _ExpiryProposal({
    @UtcDateTimeConverter() required this.expiresAt,
    required this.sourceSpan,
  });
  factory _ExpiryProposal.fromJson(Map<String, dynamic> json) => _$ExpiryProposalFromJson(json);

  @override
  @UtcDateTimeConverter()
  final DateTime expiresAt;
  @override
  final String sourceSpan;

  /// Create a copy of ExpiryProposal
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ExpiryProposalCopyWith<_ExpiryProposal> get copyWith =>
      __$ExpiryProposalCopyWithImpl<_ExpiryProposal>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ExpiryProposalToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ExpiryProposal &&
            (identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt) &&
            (identical(other.sourceSpan, sourceSpan) || other.sourceSpan == sourceSpan));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, expiresAt, sourceSpan);
  }

  @override
  String toString() {
    return 'ExpiryProposal(expiresAt: $expiresAt, sourceSpan: $sourceSpan)';
  }
}

/// @nodoc
abstract mixin class _$ExpiryProposalCopyWith<$Res> implements $ExpiryProposalCopyWith<$Res> {
  factory _$ExpiryProposalCopyWith(_ExpiryProposal value, $Res Function(_ExpiryProposal) _then) =
      __$ExpiryProposalCopyWithImpl;
  @override
  @useResult
  $Res call({@UtcDateTimeConverter() DateTime expiresAt, String sourceSpan});
}

/// @nodoc
class __$ExpiryProposalCopyWithImpl<$Res> implements _$ExpiryProposalCopyWith<$Res> {
  __$ExpiryProposalCopyWithImpl(this._self, this._then);

  final _ExpiryProposal _self;
  final $Res Function(_ExpiryProposal) _then;

  /// Create a copy of ExpiryProposal
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? expiresAt = null, Object? sourceSpan = null}) {
    return _then(
      _ExpiryProposal(
        expiresAt: null == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        sourceSpan: null == sourceSpan
            ? _self.sourceSpan
            : sourceSpan // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$OracleContradiction {
  String get targetCardId;
  double get confidence;
  String get newSpan;
  String get oldSpan;
  String get explanation;

  /// Create a copy of OracleContradiction
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OracleContradictionCopyWith<OracleContradiction> get copyWith =>
      _$OracleContradictionCopyWithImpl<OracleContradiction>(
        this as OracleContradiction,
        _$identity,
      );

  /// Serializes this OracleContradiction to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as OracleContradiction;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OracleContradiction &&
            (identical(other.targetCardId, _this.targetCardId) ||
                other.targetCardId == _this.targetCardId) &&
            (identical(other.confidence, _this.confidence) ||
                other.confidence == _this.confidence) &&
            (identical(other.newSpan, _this.newSpan) || other.newSpan == _this.newSpan) &&
            (identical(other.oldSpan, _this.oldSpan) || other.oldSpan == _this.oldSpan) &&
            (identical(other.explanation, _this.explanation) ||
                other.explanation == _this.explanation));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as OracleContradiction;
    return Object.hash(
      runtimeType,
      _this.targetCardId,
      _this.confidence,
      _this.newSpan,
      _this.oldSpan,
      _this.explanation,
    );
  }

  @override
  String toString() {
    final _this = this as OracleContradiction;
    return 'OracleContradiction(targetCardId: ${_this.targetCardId}, confidence: ${_this.confidence}, newSpan: ${_this.newSpan}, oldSpan: ${_this.oldSpan}, explanation: ${_this.explanation})';
  }
}

/// @nodoc
abstract mixin class $OracleContradictionCopyWith<$Res> {
  factory $OracleContradictionCopyWith(
    OracleContradiction value,
    $Res Function(OracleContradiction) _then,
  ) = _$OracleContradictionCopyWithImpl;
  @useResult
  $Res call({
    String targetCardId,
    double confidence,
    String newSpan,
    String oldSpan,
    String explanation,
  });
}

/// @nodoc
class _$OracleContradictionCopyWithImpl<$Res> implements $OracleContradictionCopyWith<$Res> {
  _$OracleContradictionCopyWithImpl(this._self, this._then);

  final OracleContradiction _self;
  final $Res Function(OracleContradiction) _then;

  /// Create a copy of OracleContradiction
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? targetCardId = null,
    Object? confidence = null,
    Object? newSpan = null,
    Object? oldSpan = null,
    Object? explanation = null,
  }) {
    return _then(
      OracleContradiction(
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        confidence: null == confidence
            ? _self.confidence
            : confidence // ignore: cast_nullable_to_non_nullable
                  as double,
        newSpan: null == newSpan
            ? _self.newSpan
            : newSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        oldSpan: null == oldSpan
            ? _self.oldSpan
            : oldSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [OracleContradiction].
extension OracleContradictionPatterns on OracleContradiction {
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
    TResult Function(_OracleContradiction value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_OracleContradiction value) $default) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction():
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
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_OracleContradiction value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction() when $default != null:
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
      String targetCardId,
      double confidence,
      String newSpan,
      String oldSpan,
      String explanation,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction() when $default != null:
        return $default(
          _that.targetCardId,
          _that.confidence,
          _that.newSpan,
          _that.oldSpan,
          _that.explanation,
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
      String targetCardId,
      double confidence,
      String newSpan,
      String oldSpan,
      String explanation,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction():
        return $default(
          _that.targetCardId,
          _that.confidence,
          _that.newSpan,
          _that.oldSpan,
          _that.explanation,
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
      String targetCardId,
      double confidence,
      String newSpan,
      String oldSpan,
      String explanation,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleContradiction() when $default != null:
        return $default(
          _that.targetCardId,
          _that.confidence,
          _that.newSpan,
          _that.oldSpan,
          _that.explanation,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OracleContradiction implements OracleContradiction {
  const _OracleContradiction({
    required this.targetCardId,
    required this.confidence,
    required this.newSpan,
    required this.oldSpan,
    this.explanation = '',
  });
  factory _OracleContradiction.fromJson(Map<String, dynamic> json) =>
      _$OracleContradictionFromJson(json);

  @override
  final String targetCardId;
  @override
  final double confidence;
  @override
  final String newSpan;
  @override
  final String oldSpan;
  @override
  @JsonKey()
  final String explanation;

  /// Create a copy of OracleContradiction
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OracleContradictionCopyWith<_OracleContradiction> get copyWith =>
      __$OracleContradictionCopyWithImpl<_OracleContradiction>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OracleContradictionToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OracleContradiction &&
            (identical(other.targetCardId, targetCardId) || other.targetCardId == targetCardId) &&
            (identical(other.confidence, confidence) || other.confidence == confidence) &&
            (identical(other.newSpan, newSpan) || other.newSpan == newSpan) &&
            (identical(other.oldSpan, oldSpan) || other.oldSpan == oldSpan) &&
            (identical(other.explanation, explanation) || other.explanation == explanation));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, targetCardId, confidence, newSpan, oldSpan, explanation);
  }

  @override
  String toString() {
    return 'OracleContradiction(targetCardId: $targetCardId, confidence: $confidence, newSpan: $newSpan, oldSpan: $oldSpan, explanation: $explanation)';
  }
}

/// @nodoc
abstract mixin class _$OracleContradictionCopyWith<$Res>
    implements $OracleContradictionCopyWith<$Res> {
  factory _$OracleContradictionCopyWith(
    _OracleContradiction value,
    $Res Function(_OracleContradiction) _then,
  ) = __$OracleContradictionCopyWithImpl;
  @override
  @useResult
  $Res call({
    String targetCardId,
    double confidence,
    String newSpan,
    String oldSpan,
    String explanation,
  });
}

/// @nodoc
class __$OracleContradictionCopyWithImpl<$Res> implements _$OracleContradictionCopyWith<$Res> {
  __$OracleContradictionCopyWithImpl(this._self, this._then);

  final _OracleContradiction _self;
  final $Res Function(_OracleContradiction) _then;

  /// Create a copy of OracleContradiction
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? targetCardId = null,
    Object? confidence = null,
    Object? newSpan = null,
    Object? oldSpan = null,
    Object? explanation = null,
  }) {
    return _then(
      _OracleContradiction(
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        confidence: null == confidence
            ? _self.confidence
            : confidence // ignore: cast_nullable_to_non_nullable
                  as double,
        newSpan: null == newSpan
            ? _self.newSpan
            : newSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        oldSpan: null == oldSpan
            ? _self.oldSpan
            : oldSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$OracleThread {
  String get targetCardId;
  String get explanation;

  /// Create a copy of OracleThread
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OracleThreadCopyWith<OracleThread> get copyWith =>
      _$OracleThreadCopyWithImpl<OracleThread>(this as OracleThread, _$identity);

  /// Serializes this OracleThread to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as OracleThread;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OracleThread &&
            (identical(other.targetCardId, _this.targetCardId) ||
                other.targetCardId == _this.targetCardId) &&
            (identical(other.explanation, _this.explanation) ||
                other.explanation == _this.explanation));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as OracleThread;
    return Object.hash(runtimeType, _this.targetCardId, _this.explanation);
  }

  @override
  String toString() {
    final _this = this as OracleThread;
    return 'OracleThread(targetCardId: ${_this.targetCardId}, explanation: ${_this.explanation})';
  }
}

/// @nodoc
abstract mixin class $OracleThreadCopyWith<$Res> {
  factory $OracleThreadCopyWith(OracleThread value, $Res Function(OracleThread) _then) =
      _$OracleThreadCopyWithImpl;
  @useResult
  $Res call({String targetCardId, String explanation});
}

/// @nodoc
class _$OracleThreadCopyWithImpl<$Res> implements $OracleThreadCopyWith<$Res> {
  _$OracleThreadCopyWithImpl(this._self, this._then);

  final OracleThread _self;
  final $Res Function(OracleThread) _then;

  /// Create a copy of OracleThread
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? targetCardId = null, Object? explanation = null}) {
    return _then(
      OracleThread(
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [OracleThread].
extension OracleThreadPatterns on OracleThread {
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
    TResult Function(_OracleThread value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleThread() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_OracleThread value) $default) {
    final _that = this;
    switch (_that) {
      case _OracleThread():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_OracleThread value)? $default) {
    final _that = this;
    switch (_that) {
      case _OracleThread() when $default != null:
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
    TResult Function(String targetCardId, String explanation)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleThread() when $default != null:
        return $default(_that.targetCardId, _that.explanation);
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
    TResult Function(String targetCardId, String explanation) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleThread():
        return $default(_that.targetCardId, _that.explanation);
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
    TResult? Function(String targetCardId, String explanation)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleThread() when $default != null:
        return $default(_that.targetCardId, _that.explanation);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OracleThread implements OracleThread {
  const _OracleThread({required this.targetCardId, this.explanation = ''});
  factory _OracleThread.fromJson(Map<String, dynamic> json) => _$OracleThreadFromJson(json);

  @override
  final String targetCardId;
  @override
  @JsonKey()
  final String explanation;

  /// Create a copy of OracleThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OracleThreadCopyWith<_OracleThread> get copyWith =>
      __$OracleThreadCopyWithImpl<_OracleThread>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OracleThreadToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OracleThread &&
            (identical(other.targetCardId, targetCardId) || other.targetCardId == targetCardId) &&
            (identical(other.explanation, explanation) || other.explanation == explanation));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, targetCardId, explanation);
  }

  @override
  String toString() {
    return 'OracleThread(targetCardId: $targetCardId, explanation: $explanation)';
  }
}

/// @nodoc
abstract mixin class _$OracleThreadCopyWith<$Res> implements $OracleThreadCopyWith<$Res> {
  factory _$OracleThreadCopyWith(_OracleThread value, $Res Function(_OracleThread) _then) =
      __$OracleThreadCopyWithImpl;
  @override
  @useResult
  $Res call({String targetCardId, String explanation});
}

/// @nodoc
class __$OracleThreadCopyWithImpl<$Res> implements _$OracleThreadCopyWith<$Res> {
  __$OracleThreadCopyWithImpl(this._self, this._then);

  final _OracleThread _self;
  final $Res Function(_OracleThread) _then;

  /// Create a copy of OracleThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? targetCardId = null, Object? explanation = null}) {
    return _then(
      _OracleThread(
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$OracleTrait {
  String get personName;
  String get text;

  /// Create a copy of OracleTrait
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OracleTraitCopyWith<OracleTrait> get copyWith =>
      _$OracleTraitCopyWithImpl<OracleTrait>(this as OracleTrait, _$identity);

  /// Serializes this OracleTrait to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as OracleTrait;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OracleTrait &&
            (identical(other.personName, _this.personName) ||
                other.personName == _this.personName) &&
            (identical(other.text, _this.text) || other.text == _this.text));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as OracleTrait;
    return Object.hash(runtimeType, _this.personName, _this.text);
  }

  @override
  String toString() {
    final _this = this as OracleTrait;
    return 'OracleTrait(personName: ${_this.personName}, text: ${_this.text})';
  }
}

/// @nodoc
abstract mixin class $OracleTraitCopyWith<$Res> {
  factory $OracleTraitCopyWith(OracleTrait value, $Res Function(OracleTrait) _then) =
      _$OracleTraitCopyWithImpl;
  @useResult
  $Res call({String personName, String text});
}

/// @nodoc
class _$OracleTraitCopyWithImpl<$Res> implements $OracleTraitCopyWith<$Res> {
  _$OracleTraitCopyWithImpl(this._self, this._then);

  final OracleTrait _self;
  final $Res Function(OracleTrait) _then;

  /// Create a copy of OracleTrait
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? personName = null, Object? text = null}) {
    return _then(
      OracleTrait(
        personName: null == personName
            ? _self.personName
            : personName // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [OracleTrait].
extension OracleTraitPatterns on OracleTrait {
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
    TResult Function(_OracleTrait value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleTrait() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_OracleTrait value) $default) {
    final _that = this;
    switch (_that) {
      case _OracleTrait():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_OracleTrait value)? $default) {
    final _that = this;
    switch (_that) {
      case _OracleTrait() when $default != null:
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
    TResult Function(String personName, String text)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleTrait() when $default != null:
        return $default(_that.personName, _that.text);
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
  TResult when<TResult extends Object?>(TResult Function(String personName, String text) $default) {
    final _that = this;
    switch (_that) {
      case _OracleTrait():
        return $default(_that.personName, _that.text);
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
    TResult? Function(String personName, String text)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleTrait() when $default != null:
        return $default(_that.personName, _that.text);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OracleTrait implements OracleTrait {
  const _OracleTrait({required this.personName, required this.text});
  factory _OracleTrait.fromJson(Map<String, dynamic> json) => _$OracleTraitFromJson(json);

  @override
  final String personName;
  @override
  final String text;

  /// Create a copy of OracleTrait
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OracleTraitCopyWith<_OracleTrait> get copyWith =>
      __$OracleTraitCopyWithImpl<_OracleTrait>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OracleTraitToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OracleTrait &&
            (identical(other.personName, personName) || other.personName == personName) &&
            (identical(other.text, text) || other.text == text));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, personName, text);
  }

  @override
  String toString() {
    return 'OracleTrait(personName: $personName, text: $text)';
  }
}

/// @nodoc
abstract mixin class _$OracleTraitCopyWith<$Res> implements $OracleTraitCopyWith<$Res> {
  factory _$OracleTraitCopyWith(_OracleTrait value, $Res Function(_OracleTrait) _then) =
      __$OracleTraitCopyWithImpl;
  @override
  @useResult
  $Res call({String personName, String text});
}

/// @nodoc
class __$OracleTraitCopyWithImpl<$Res> implements _$OracleTraitCopyWith<$Res> {
  __$OracleTraitCopyWithImpl(this._self, this._then);

  final _OracleTrait _self;
  final $Res Function(_OracleTrait) _then;

  /// Create a copy of OracleTrait
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? personName = null, Object? text = null}) {
    return _then(
      _OracleTrait(
        personName: null == personName
            ? _self.personName
            : personName // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$OracleResult {
  List<OracleContradiction> get contradictions;
  List<OracleThread> get threads;
  List<OracleTrait> get dossierTraits;

  /// Create a copy of OracleResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OracleResultCopyWith<OracleResult> get copyWith =>
      _$OracleResultCopyWithImpl<OracleResult>(this as OracleResult, _$identity);

  /// Serializes this OracleResult to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as OracleResult;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is OracleResult &&
            const DeepCollectionEquality().equals(other.contradictions, _this.contradictions) &&
            const DeepCollectionEquality().equals(other.threads, _this.threads) &&
            const DeepCollectionEquality().equals(other.dossierTraits, _this.dossierTraits));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as OracleResult;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.contradictions),
      const DeepCollectionEquality().hash(_this.threads),
      const DeepCollectionEquality().hash(_this.dossierTraits),
    );
  }

  @override
  String toString() {
    final _this = this as OracleResult;
    return 'OracleResult(contradictions: ${_this.contradictions}, threads: ${_this.threads}, dossierTraits: ${_this.dossierTraits})';
  }
}

/// @nodoc
abstract mixin class $OracleResultCopyWith<$Res> {
  factory $OracleResultCopyWith(OracleResult value, $Res Function(OracleResult) _then) =
      _$OracleResultCopyWithImpl;
  @useResult
  $Res call({
    List<OracleContradiction> contradictions,
    List<OracleThread> threads,
    List<OracleTrait> dossierTraits,
  });
}

/// @nodoc
class _$OracleResultCopyWithImpl<$Res> implements $OracleResultCopyWith<$Res> {
  _$OracleResultCopyWithImpl(this._self, this._then);

  final OracleResult _self;
  final $Res Function(OracleResult) _then;

  /// Create a copy of OracleResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? contradictions = null, Object? threads = null, Object? dossierTraits = null}) {
    return _then(
      OracleResult(
        contradictions: null == contradictions
            ? _self.contradictions
            : contradictions // ignore: cast_nullable_to_non_nullable
                  as List<OracleContradiction>,
        threads: null == threads
            ? _self.threads
            : threads // ignore: cast_nullable_to_non_nullable
                  as List<OracleThread>,
        dossierTraits: null == dossierTraits
            ? _self.dossierTraits
            : dossierTraits // ignore: cast_nullable_to_non_nullable
                  as List<OracleTrait>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [OracleResult].
extension OracleResultPatterns on OracleResult {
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
    TResult Function(_OracleResult value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleResult() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_OracleResult value) $default) {
    final _that = this;
    switch (_that) {
      case _OracleResult():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_OracleResult value)? $default) {
    final _that = this;
    switch (_that) {
      case _OracleResult() when $default != null:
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
      List<OracleContradiction> contradictions,
      List<OracleThread> threads,
      List<OracleTrait> dossierTraits,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _OracleResult() when $default != null:
        return $default(_that.contradictions, _that.threads, _that.dossierTraits);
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
      List<OracleContradiction> contradictions,
      List<OracleThread> threads,
      List<OracleTrait> dossierTraits,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleResult():
        return $default(_that.contradictions, _that.threads, _that.dossierTraits);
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
      List<OracleContradiction> contradictions,
      List<OracleThread> threads,
      List<OracleTrait> dossierTraits,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _OracleResult() when $default != null:
        return $default(_that.contradictions, _that.threads, _that.dossierTraits);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _OracleResult implements OracleResult {
  const _OracleResult({
    List<OracleContradiction> contradictions = const <OracleContradiction>[],
    List<OracleThread> threads = const <OracleThread>[],
    List<OracleTrait> dossierTraits = const <OracleTrait>[],
  }) : _contradictions = contradictions,
       _threads = threads,
       _dossierTraits = dossierTraits;
  factory _OracleResult.fromJson(Map<String, dynamic> json) => _$OracleResultFromJson(json);

  final List<OracleContradiction> _contradictions;
  @override
  @JsonKey()
  List<OracleContradiction> get contradictions {
    if (_contradictions is EqualUnmodifiableListView) return _contradictions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_contradictions);
  }

  final List<OracleThread> _threads;
  @override
  @JsonKey()
  List<OracleThread> get threads {
    if (_threads is EqualUnmodifiableListView) return _threads;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_threads);
  }

  final List<OracleTrait> _dossierTraits;
  @override
  @JsonKey()
  List<OracleTrait> get dossierTraits {
    if (_dossierTraits is EqualUnmodifiableListView) return _dossierTraits;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_dossierTraits);
  }

  /// Create a copy of OracleResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$OracleResultCopyWith<_OracleResult> get copyWith =>
      __$OracleResultCopyWithImpl<_OracleResult>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$OracleResultToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _OracleResult &&
            const DeepCollectionEquality().equals(other.contradictions, _contradictions) &&
            const DeepCollectionEquality().equals(other.threads, _threads) &&
            const DeepCollectionEquality().equals(other.dossierTraits, _dossierTraits));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_contradictions),
      const DeepCollectionEquality().hash(_threads),
      const DeepCollectionEquality().hash(_dossierTraits),
    );
  }

  @override
  String toString() {
    return 'OracleResult(contradictions: $contradictions, threads: $threads, dossierTraits: $dossierTraits)';
  }
}

/// @nodoc
abstract mixin class _$OracleResultCopyWith<$Res> implements $OracleResultCopyWith<$Res> {
  factory _$OracleResultCopyWith(_OracleResult value, $Res Function(_OracleResult) _then) =
      __$OracleResultCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<OracleContradiction> contradictions,
    List<OracleThread> threads,
    List<OracleTrait> dossierTraits,
  });
}

/// @nodoc
class __$OracleResultCopyWithImpl<$Res> implements _$OracleResultCopyWith<$Res> {
  __$OracleResultCopyWithImpl(this._self, this._then);

  final _OracleResult _self;
  final $Res Function(_OracleResult) _then;

  /// Create a copy of OracleResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? contradictions = null, Object? threads = null, Object? dossierTraits = null}) {
    return _then(
      _OracleResult(
        contradictions: null == contradictions
            ? _self._contradictions
            : contradictions // ignore: cast_nullable_to_non_nullable
                  as List<OracleContradiction>,
        threads: null == threads
            ? _self._threads
            : threads // ignore: cast_nullable_to_non_nullable
                  as List<OracleThread>,
        dossierTraits: null == dossierTraits
            ? _self._dossierTraits
            : dossierTraits // ignore: cast_nullable_to_non_nullable
                  as List<OracleTrait>,
      ),
    );
  }
}

/// @nodoc
mixin _$DigestError {
  DigestErrorCode get code;
  String get message;

  /// Create a copy of DigestError
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DigestErrorCopyWith<DigestError> get copyWith =>
      _$DigestErrorCopyWithImpl<DigestError>(this as DigestError, _$identity);

  /// Serializes this DigestError to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as DigestError;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DigestError &&
            (identical(other.code, _this.code) || other.code == _this.code) &&
            (identical(other.message, _this.message) || other.message == _this.message));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DigestError;
    return Object.hash(runtimeType, _this.code, _this.message);
  }

  @override
  String toString() {
    final _this = this as DigestError;
    return 'DigestError(code: ${_this.code}, message: ${_this.message})';
  }
}

/// @nodoc
abstract mixin class $DigestErrorCopyWith<$Res> {
  factory $DigestErrorCopyWith(DigestError value, $Res Function(DigestError) _then) =
      _$DigestErrorCopyWithImpl;
  @useResult
  $Res call({DigestErrorCode code, String message});
}

/// @nodoc
class _$DigestErrorCopyWithImpl<$Res> implements $DigestErrorCopyWith<$Res> {
  _$DigestErrorCopyWithImpl(this._self, this._then);

  final DigestError _self;
  final $Res Function(DigestError) _then;

  /// Create a copy of DigestError
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? code = null, Object? message = null}) {
    return _then(
      DigestError(
        code: null == code
            ? _self.code
            : code // ignore: cast_nullable_to_non_nullable
                  as DigestErrorCode,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [DigestError].
extension DigestErrorPatterns on DigestError {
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
    TResult Function(_DigestError value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestError() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_DigestError value) $default) {
    final _that = this;
    switch (_that) {
      case _DigestError():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_DigestError value)? $default) {
    final _that = this;
    switch (_that) {
      case _DigestError() when $default != null:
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
    TResult Function(DigestErrorCode code, String message)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestError() when $default != null:
        return $default(_that.code, _that.message);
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
    TResult Function(DigestErrorCode code, String message) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestError():
        return $default(_that.code, _that.message);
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
    TResult? Function(DigestErrorCode code, String message)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestError() when $default != null:
        return $default(_that.code, _that.message);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _DigestError implements DigestError {
  const _DigestError({required this.code, required this.message});
  factory _DigestError.fromJson(Map<String, dynamic> json) => _$DigestErrorFromJson(json);

  @override
  final DigestErrorCode code;
  @override
  final String message;

  /// Create a copy of DigestError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DigestErrorCopyWith<_DigestError> get copyWith =>
      __$DigestErrorCopyWithImpl<_DigestError>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$DigestErrorToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DigestError &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.message, message) || other.message == message));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, code, message);
  }

  @override
  String toString() {
    return 'DigestError(code: $code, message: $message)';
  }
}

/// @nodoc
abstract mixin class _$DigestErrorCopyWith<$Res> implements $DigestErrorCopyWith<$Res> {
  factory _$DigestErrorCopyWith(_DigestError value, $Res Function(_DigestError) _then) =
      __$DigestErrorCopyWithImpl;
  @override
  @useResult
  $Res call({DigestErrorCode code, String message});
}

/// @nodoc
class __$DigestErrorCopyWithImpl<$Res> implements _$DigestErrorCopyWith<$Res> {
  __$DigestErrorCopyWithImpl(this._self, this._then);

  final _DigestError _self;
  final $Res Function(_DigestError) _then;

  /// Create a copy of DigestError
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? code = null, Object? message = null}) {
    return _then(
      _DigestError(
        code: null == code
            ? _self.code
            : code // ignore: cast_nullable_to_non_nullable
                  as DigestErrorCode,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$DigestResult {
  String get jobId;
  String get cardId;
  JobStatus get status;
  Map<DigestStep, StepStatus> get steps;
  String? get headline;
  String? get summary;
  List<String>? get topicTags;
  List<Entity>? get entities;
  MoodProfile? get moodProfile;
  String? get ocrText;
  String? get visualDescription;
  VisualMetadata? get visualMetadata;
  List<TranscriptSegment>? get transcriptSegments;
  BrainDumpTopics? get brainDump;
  StructuredTable? get structuredTable;
  List<LinkArchive>? get links;
  List<ExtractedAction>? get actionItems;
  ExpiryProposal? get expiry;
  OracleResult? get oracle;
  Embedding? get embedding;
  DigestError? get error;

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DigestResultCopyWith<DigestResult> get copyWith =>
      _$DigestResultCopyWithImpl<DigestResult>(this as DigestResult, _$identity);

  /// Serializes this DigestResult to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as DigestResult;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DigestResult &&
            (identical(other.jobId, _this.jobId) || other.jobId == _this.jobId) &&
            (identical(other.cardId, _this.cardId) || other.cardId == _this.cardId) &&
            (identical(other.status, _this.status) || other.status == _this.status) &&
            const DeepCollectionEquality().equals(other.steps, _this.steps) &&
            (identical(other.headline, _this.headline) || other.headline == _this.headline) &&
            (identical(other.summary, _this.summary) || other.summary == _this.summary) &&
            const DeepCollectionEquality().equals(other.topicTags, _this.topicTags) &&
            const DeepCollectionEquality().equals(other.entities, _this.entities) &&
            (identical(other.moodProfile, _this.moodProfile) ||
                other.moodProfile == _this.moodProfile) &&
            (identical(other.ocrText, _this.ocrText) || other.ocrText == _this.ocrText) &&
            (identical(other.visualDescription, _this.visualDescription) ||
                other.visualDescription == _this.visualDescription) &&
            (identical(other.visualMetadata, _this.visualMetadata) ||
                other.visualMetadata == _this.visualMetadata) &&
            const DeepCollectionEquality().equals(
              other.transcriptSegments,
              _this.transcriptSegments,
            ) &&
            (identical(other.brainDump, _this.brainDump) || other.brainDump == _this.brainDump) &&
            (identical(other.structuredTable, _this.structuredTable) ||
                other.structuredTable == _this.structuredTable) &&
            const DeepCollectionEquality().equals(other.links, _this.links) &&
            const DeepCollectionEquality().equals(other.actionItems, _this.actionItems) &&
            (identical(other.expiry, _this.expiry) || other.expiry == _this.expiry) &&
            (identical(other.oracle, _this.oracle) || other.oracle == _this.oracle) &&
            (identical(other.embedding, _this.embedding) || other.embedding == _this.embedding) &&
            (identical(other.error, _this.error) || other.error == _this.error));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DigestResult;
    return Object.hashAll([
      runtimeType,
      _this.jobId,
      _this.cardId,
      _this.status,
      const DeepCollectionEquality().hash(_this.steps),
      _this.headline,
      _this.summary,
      const DeepCollectionEquality().hash(_this.topicTags),
      const DeepCollectionEquality().hash(_this.entities),
      _this.moodProfile,
      _this.ocrText,
      _this.visualDescription,
      _this.visualMetadata,
      const DeepCollectionEquality().hash(_this.transcriptSegments),
      _this.brainDump,
      _this.structuredTable,
      const DeepCollectionEquality().hash(_this.links),
      const DeepCollectionEquality().hash(_this.actionItems),
      _this.expiry,
      _this.oracle,
      _this.embedding,
      _this.error,
    ]);
  }

  @override
  String toString() {
    final _this = this as DigestResult;
    return 'DigestResult(jobId: ${_this.jobId}, cardId: ${_this.cardId}, status: ${_this.status}, steps: ${_this.steps}, headline: ${_this.headline}, summary: ${_this.summary}, topicTags: ${_this.topicTags}, entities: ${_this.entities}, moodProfile: ${_this.moodProfile}, ocrText: ${_this.ocrText}, visualDescription: ${_this.visualDescription}, visualMetadata: ${_this.visualMetadata}, transcriptSegments: ${_this.transcriptSegments}, brainDump: ${_this.brainDump}, structuredTable: ${_this.structuredTable}, links: ${_this.links}, actionItems: ${_this.actionItems}, expiry: ${_this.expiry}, oracle: ${_this.oracle}, embedding: ${_this.embedding}, error: ${_this.error})';
  }
}

/// @nodoc
abstract mixin class $DigestResultCopyWith<$Res> {
  factory $DigestResultCopyWith(DigestResult value, $Res Function(DigestResult) _then) =
      _$DigestResultCopyWithImpl;
  @useResult
  $Res call({
    String jobId,
    String cardId,
    JobStatus status,
    Map<DigestStep, StepStatus> steps,
    String? headline,
    String? summary,
    List<String>? topicTags,
    List<Entity>? entities,
    MoodProfile? moodProfile,
    String? ocrText,
    String? visualDescription,
    VisualMetadata? visualMetadata,
    List<TranscriptSegment>? transcriptSegments,
    BrainDumpTopics? brainDump,
    StructuredTable? structuredTable,
    List<LinkArchive>? links,
    List<ExtractedAction>? actionItems,
    ExpiryProposal? expiry,
    OracleResult? oracle,
    Embedding? embedding,
    DigestError? error,
  });

  $MoodProfileCopyWith<$Res>? get moodProfile;
  $VisualMetadataCopyWith<$Res>? get visualMetadata;
  $BrainDumpTopicsCopyWith<$Res>? get brainDump;
  $StructuredTableCopyWith<$Res>? get structuredTable;
  $ExpiryProposalCopyWith<$Res>? get expiry;
  $OracleResultCopyWith<$Res>? get oracle;
  $EmbeddingCopyWith<$Res>? get embedding;
  $DigestErrorCopyWith<$Res>? get error;
}

/// @nodoc
class _$DigestResultCopyWithImpl<$Res> implements $DigestResultCopyWith<$Res> {
  _$DigestResultCopyWithImpl(this._self, this._then);

  final DigestResult _self;
  final $Res Function(DigestResult) _then;

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? jobId = null,
    Object? cardId = null,
    Object? status = null,
    Object? steps = null,
    Object? headline = freezed,
    Object? summary = freezed,
    Object? topicTags = freezed,
    Object? entities = freezed,
    Object? moodProfile = freezed,
    Object? ocrText = freezed,
    Object? visualDescription = freezed,
    Object? visualMetadata = freezed,
    Object? transcriptSegments = freezed,
    Object? brainDump = freezed,
    Object? structuredTable = freezed,
    Object? links = freezed,
    Object? actionItems = freezed,
    Object? expiry = freezed,
    Object? oracle = freezed,
    Object? embedding = freezed,
    Object? error = freezed,
  }) {
    return _then(
      DigestResult(
        jobId: null == jobId
            ? _self.jobId
            : jobId // ignore: cast_nullable_to_non_nullable
                  as String,
        cardId: null == cardId
            ? _self.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as JobStatus,
        steps: null == steps
            ? _self.steps
            : steps // ignore: cast_nullable_to_non_nullable
                  as Map<DigestStep, StepStatus>,
        headline: freezed == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        topicTags: freezed == topicTags
            ? _self.topicTags
            : topicTags // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        entities: freezed == entities
            ? _self.entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>?,
        moodProfile: freezed == moodProfile
            ? _self.moodProfile
            : moodProfile // ignore: cast_nullable_to_non_nullable
                  as MoodProfile?,
        ocrText: freezed == ocrText
            ? _self.ocrText
            : ocrText // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualDescription: freezed == visualDescription
            ? _self.visualDescription
            : visualDescription // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualMetadata: freezed == visualMetadata
            ? _self.visualMetadata
            : visualMetadata // ignore: cast_nullable_to_non_nullable
                  as VisualMetadata?,
        transcriptSegments: freezed == transcriptSegments
            ? _self.transcriptSegments
            : transcriptSegments // ignore: cast_nullable_to_non_nullable
                  as List<TranscriptSegment>?,
        brainDump: freezed == brainDump
            ? _self.brainDump
            : brainDump // ignore: cast_nullable_to_non_nullable
                  as BrainDumpTopics?,
        structuredTable: freezed == structuredTable
            ? _self.structuredTable
            : structuredTable // ignore: cast_nullable_to_non_nullable
                  as StructuredTable?,
        links: freezed == links
            ? _self.links
            : links // ignore: cast_nullable_to_non_nullable
                  as List<LinkArchive>?,
        actionItems: freezed == actionItems
            ? _self.actionItems
            : actionItems // ignore: cast_nullable_to_non_nullable
                  as List<ExtractedAction>?,
        expiry: freezed == expiry
            ? _self.expiry
            : expiry // ignore: cast_nullable_to_non_nullable
                  as ExpiryProposal?,
        oracle: freezed == oracle
            ? _self.oracle
            : oracle // ignore: cast_nullable_to_non_nullable
                  as OracleResult?,
        embedding: freezed == embedding
            ? _self.embedding
            : embedding // ignore: cast_nullable_to_non_nullable
                  as Embedding?,
        error: freezed == error
            ? _self.error
            : error // ignore: cast_nullable_to_non_nullable
                  as DigestError?,
      ),
    );
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MoodProfileCopyWith<$Res>? get moodProfile {
    if (_self.moodProfile == null) {
      return null;
    }

    return $MoodProfileCopyWith<$Res>(_self.moodProfile!, (value) {
      return _then(_self.copyWith(moodProfile: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $VisualMetadataCopyWith<$Res>? get visualMetadata {
    if (_self.visualMetadata == null) {
      return null;
    }

    return $VisualMetadataCopyWith<$Res>(_self.visualMetadata!, (value) {
      return _then(_self.copyWith(visualMetadata: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BrainDumpTopicsCopyWith<$Res>? get brainDump {
    if (_self.brainDump == null) {
      return null;
    }

    return $BrainDumpTopicsCopyWith<$Res>(_self.brainDump!, (value) {
      return _then(_self.copyWith(brainDump: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $StructuredTableCopyWith<$Res>? get structuredTable {
    if (_self.structuredTable == null) {
      return null;
    }

    return $StructuredTableCopyWith<$Res>(_self.structuredTable!, (value) {
      return _then(_self.copyWith(structuredTable: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ExpiryProposalCopyWith<$Res>? get expiry {
    if (_self.expiry == null) {
      return null;
    }

    return $ExpiryProposalCopyWith<$Res>(_self.expiry!, (value) {
      return _then(_self.copyWith(expiry: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $OracleResultCopyWith<$Res>? get oracle {
    if (_self.oracle == null) {
      return null;
    }

    return $OracleResultCopyWith<$Res>(_self.oracle!, (value) {
      return _then(_self.copyWith(oracle: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EmbeddingCopyWith<$Res>? get embedding {
    if (_self.embedding == null) {
      return null;
    }

    return $EmbeddingCopyWith<$Res>(_self.embedding!, (value) {
      return _then(_self.copyWith(embedding: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DigestErrorCopyWith<$Res>? get error {
    if (_self.error == null) {
      return null;
    }

    return $DigestErrorCopyWith<$Res>(_self.error!, (value) {
      return _then(_self.copyWith(error: value));
    });
  }
}

/// Adds pattern-matching-related methods to [DigestResult].
extension DigestResultPatterns on DigestResult {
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
    TResult Function(_DigestResult value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestResult() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_DigestResult value) $default) {
    final _that = this;
    switch (_that) {
      case _DigestResult():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_DigestResult value)? $default) {
    final _that = this;
    switch (_that) {
      case _DigestResult() when $default != null:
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
      String jobId,
      String cardId,
      JobStatus status,
      Map<DigestStep, StepStatus> steps,
      String? headline,
      String? summary,
      List<String>? topicTags,
      List<Entity>? entities,
      MoodProfile? moodProfile,
      String? ocrText,
      String? visualDescription,
      VisualMetadata? visualMetadata,
      List<TranscriptSegment>? transcriptSegments,
      BrainDumpTopics? brainDump,
      StructuredTable? structuredTable,
      List<LinkArchive>? links,
      List<ExtractedAction>? actionItems,
      ExpiryProposal? expiry,
      OracleResult? oracle,
      Embedding? embedding,
      DigestError? error,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DigestResult() when $default != null:
        return $default(
          _that.jobId,
          _that.cardId,
          _that.status,
          _that.steps,
          _that.headline,
          _that.summary,
          _that.topicTags,
          _that.entities,
          _that.moodProfile,
          _that.ocrText,
          _that.visualDescription,
          _that.visualMetadata,
          _that.transcriptSegments,
          _that.brainDump,
          _that.structuredTable,
          _that.links,
          _that.actionItems,
          _that.expiry,
          _that.oracle,
          _that.embedding,
          _that.error,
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
      String jobId,
      String cardId,
      JobStatus status,
      Map<DigestStep, StepStatus> steps,
      String? headline,
      String? summary,
      List<String>? topicTags,
      List<Entity>? entities,
      MoodProfile? moodProfile,
      String? ocrText,
      String? visualDescription,
      VisualMetadata? visualMetadata,
      List<TranscriptSegment>? transcriptSegments,
      BrainDumpTopics? brainDump,
      StructuredTable? structuredTable,
      List<LinkArchive>? links,
      List<ExtractedAction>? actionItems,
      ExpiryProposal? expiry,
      OracleResult? oracle,
      Embedding? embedding,
      DigestError? error,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestResult():
        return $default(
          _that.jobId,
          _that.cardId,
          _that.status,
          _that.steps,
          _that.headline,
          _that.summary,
          _that.topicTags,
          _that.entities,
          _that.moodProfile,
          _that.ocrText,
          _that.visualDescription,
          _that.visualMetadata,
          _that.transcriptSegments,
          _that.brainDump,
          _that.structuredTable,
          _that.links,
          _that.actionItems,
          _that.expiry,
          _that.oracle,
          _that.embedding,
          _that.error,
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
      String jobId,
      String cardId,
      JobStatus status,
      Map<DigestStep, StepStatus> steps,
      String? headline,
      String? summary,
      List<String>? topicTags,
      List<Entity>? entities,
      MoodProfile? moodProfile,
      String? ocrText,
      String? visualDescription,
      VisualMetadata? visualMetadata,
      List<TranscriptSegment>? transcriptSegments,
      BrainDumpTopics? brainDump,
      StructuredTable? structuredTable,
      List<LinkArchive>? links,
      List<ExtractedAction>? actionItems,
      ExpiryProposal? expiry,
      OracleResult? oracle,
      Embedding? embedding,
      DigestError? error,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DigestResult() when $default != null:
        return $default(
          _that.jobId,
          _that.cardId,
          _that.status,
          _that.steps,
          _that.headline,
          _that.summary,
          _that.topicTags,
          _that.entities,
          _that.moodProfile,
          _that.ocrText,
          _that.visualDescription,
          _that.visualMetadata,
          _that.transcriptSegments,
          _that.brainDump,
          _that.structuredTable,
          _that.links,
          _that.actionItems,
          _that.expiry,
          _that.oracle,
          _that.embedding,
          _that.error,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _DigestResult implements DigestResult {
  const _DigestResult({
    required this.jobId,
    required this.cardId,
    required this.status,
    Map<DigestStep, StepStatus> steps = const <DigestStep, StepStatus>{},
    this.headline,
    this.summary,
    List<String>? topicTags,
    List<Entity>? entities,
    this.moodProfile,
    this.ocrText,
    this.visualDescription,
    this.visualMetadata,
    List<TranscriptSegment>? transcriptSegments,
    this.brainDump,
    this.structuredTable,
    List<LinkArchive>? links,
    List<ExtractedAction>? actionItems,
    this.expiry,
    this.oracle,
    this.embedding,
    this.error,
  }) : _steps = steps,
       _topicTags = topicTags,
       _entities = entities,
       _transcriptSegments = transcriptSegments,
       _links = links,
       _actionItems = actionItems;
  factory _DigestResult.fromJson(Map<String, dynamic> json) => _$DigestResultFromJson(json);

  @override
  final String jobId;
  @override
  final String cardId;
  @override
  final JobStatus status;
  final Map<DigestStep, StepStatus> _steps;
  @override
  @JsonKey()
  Map<DigestStep, StepStatus> get steps {
    if (_steps is EqualUnmodifiableMapView) return _steps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_steps);
  }

  @override
  final String? headline;
  @override
  final String? summary;
  final List<String>? _topicTags;
  @override
  List<String>? get topicTags {
    final value = _topicTags;
    if (value == null) return null;
    if (_topicTags is EqualUnmodifiableListView) return _topicTags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<Entity>? _entities;
  @override
  List<Entity>? get entities {
    final value = _entities;
    if (value == null) return null;
    if (_entities is EqualUnmodifiableListView) return _entities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final MoodProfile? moodProfile;
  @override
  final String? ocrText;
  @override
  final String? visualDescription;
  @override
  final VisualMetadata? visualMetadata;
  final List<TranscriptSegment>? _transcriptSegments;
  @override
  List<TranscriptSegment>? get transcriptSegments {
    final value = _transcriptSegments;
    if (value == null) return null;
    if (_transcriptSegments is EqualUnmodifiableListView) return _transcriptSegments;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final BrainDumpTopics? brainDump;
  @override
  final StructuredTable? structuredTable;
  final List<LinkArchive>? _links;
  @override
  List<LinkArchive>? get links {
    final value = _links;
    if (value == null) return null;
    if (_links is EqualUnmodifiableListView) return _links;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<ExtractedAction>? _actionItems;
  @override
  List<ExtractedAction>? get actionItems {
    final value = _actionItems;
    if (value == null) return null;
    if (_actionItems is EqualUnmodifiableListView) return _actionItems;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final ExpiryProposal? expiry;
  @override
  final OracleResult? oracle;
  @override
  final Embedding? embedding;
  @override
  final DigestError? error;

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DigestResultCopyWith<_DigestResult> get copyWith =>
      __$DigestResultCopyWithImpl<_DigestResult>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$DigestResultToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DigestResult &&
            (identical(other.jobId, jobId) || other.jobId == jobId) &&
            (identical(other.cardId, cardId) || other.cardId == cardId) &&
            (identical(other.status, status) || other.status == status) &&
            const DeepCollectionEquality().equals(other.steps, _steps) &&
            (identical(other.headline, headline) || other.headline == headline) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            const DeepCollectionEquality().equals(other.topicTags, _topicTags) &&
            const DeepCollectionEquality().equals(other.entities, _entities) &&
            (identical(other.moodProfile, moodProfile) || other.moodProfile == moodProfile) &&
            (identical(other.ocrText, ocrText) || other.ocrText == ocrText) &&
            (identical(other.visualDescription, visualDescription) ||
                other.visualDescription == visualDescription) &&
            (identical(other.visualMetadata, visualMetadata) ||
                other.visualMetadata == visualMetadata) &&
            const DeepCollectionEquality().equals(other.transcriptSegments, _transcriptSegments) &&
            (identical(other.brainDump, brainDump) || other.brainDump == brainDump) &&
            (identical(other.structuredTable, structuredTable) ||
                other.structuredTable == structuredTable) &&
            const DeepCollectionEquality().equals(other.links, _links) &&
            const DeepCollectionEquality().equals(other.actionItems, _actionItems) &&
            (identical(other.expiry, expiry) || other.expiry == expiry) &&
            (identical(other.oracle, oracle) || other.oracle == oracle) &&
            (identical(other.embedding, embedding) || other.embedding == embedding) &&
            (identical(other.error, error) || other.error == error));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      jobId,
      cardId,
      status,
      const DeepCollectionEquality().hash(_steps),
      headline,
      summary,
      const DeepCollectionEquality().hash(_topicTags),
      const DeepCollectionEquality().hash(_entities),
      moodProfile,
      ocrText,
      visualDescription,
      visualMetadata,
      const DeepCollectionEquality().hash(_transcriptSegments),
      brainDump,
      structuredTable,
      const DeepCollectionEquality().hash(_links),
      const DeepCollectionEquality().hash(_actionItems),
      expiry,
      oracle,
      embedding,
      error,
    ]);
  }

  @override
  String toString() {
    return 'DigestResult(jobId: $jobId, cardId: $cardId, status: $status, steps: $steps, headline: $headline, summary: $summary, topicTags: $topicTags, entities: $entities, moodProfile: $moodProfile, ocrText: $ocrText, visualDescription: $visualDescription, visualMetadata: $visualMetadata, transcriptSegments: $transcriptSegments, brainDump: $brainDump, structuredTable: $structuredTable, links: $links, actionItems: $actionItems, expiry: $expiry, oracle: $oracle, embedding: $embedding, error: $error)';
  }
}

/// @nodoc
abstract mixin class _$DigestResultCopyWith<$Res> implements $DigestResultCopyWith<$Res> {
  factory _$DigestResultCopyWith(_DigestResult value, $Res Function(_DigestResult) _then) =
      __$DigestResultCopyWithImpl;
  @override
  @useResult
  $Res call({
    String jobId,
    String cardId,
    JobStatus status,
    Map<DigestStep, StepStatus> steps,
    String? headline,
    String? summary,
    List<String>? topicTags,
    List<Entity>? entities,
    MoodProfile? moodProfile,
    String? ocrText,
    String? visualDescription,
    VisualMetadata? visualMetadata,
    List<TranscriptSegment>? transcriptSegments,
    BrainDumpTopics? brainDump,
    StructuredTable? structuredTable,
    List<LinkArchive>? links,
    List<ExtractedAction>? actionItems,
    ExpiryProposal? expiry,
    OracleResult? oracle,
    Embedding? embedding,
    DigestError? error,
  });

  @override
  $MoodProfileCopyWith<$Res>? get moodProfile;
  @override
  $VisualMetadataCopyWith<$Res>? get visualMetadata;
  @override
  $BrainDumpTopicsCopyWith<$Res>? get brainDump;
  @override
  $StructuredTableCopyWith<$Res>? get structuredTable;
  @override
  $ExpiryProposalCopyWith<$Res>? get expiry;
  @override
  $OracleResultCopyWith<$Res>? get oracle;
  @override
  $EmbeddingCopyWith<$Res>? get embedding;
  @override
  $DigestErrorCopyWith<$Res>? get error;
}

/// @nodoc
class __$DigestResultCopyWithImpl<$Res> implements _$DigestResultCopyWith<$Res> {
  __$DigestResultCopyWithImpl(this._self, this._then);

  final _DigestResult _self;
  final $Res Function(_DigestResult) _then;

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? jobId = null,
    Object? cardId = null,
    Object? status = null,
    Object? steps = null,
    Object? headline = freezed,
    Object? summary = freezed,
    Object? topicTags = freezed,
    Object? entities = freezed,
    Object? moodProfile = freezed,
    Object? ocrText = freezed,
    Object? visualDescription = freezed,
    Object? visualMetadata = freezed,
    Object? transcriptSegments = freezed,
    Object? brainDump = freezed,
    Object? structuredTable = freezed,
    Object? links = freezed,
    Object? actionItems = freezed,
    Object? expiry = freezed,
    Object? oracle = freezed,
    Object? embedding = freezed,
    Object? error = freezed,
  }) {
    return _then(
      _DigestResult(
        jobId: null == jobId
            ? _self.jobId
            : jobId // ignore: cast_nullable_to_non_nullable
                  as String,
        cardId: null == cardId
            ? _self.cardId
            : cardId // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as JobStatus,
        steps: null == steps
            ? _self._steps
            : steps // ignore: cast_nullable_to_non_nullable
                  as Map<DigestStep, StepStatus>,
        headline: freezed == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        topicTags: freezed == topicTags
            ? _self._topicTags
            : topicTags // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        entities: freezed == entities
            ? _self._entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>?,
        moodProfile: freezed == moodProfile
            ? _self.moodProfile
            : moodProfile // ignore: cast_nullable_to_non_nullable
                  as MoodProfile?,
        ocrText: freezed == ocrText
            ? _self.ocrText
            : ocrText // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualDescription: freezed == visualDescription
            ? _self.visualDescription
            : visualDescription // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualMetadata: freezed == visualMetadata
            ? _self.visualMetadata
            : visualMetadata // ignore: cast_nullable_to_non_nullable
                  as VisualMetadata?,
        transcriptSegments: freezed == transcriptSegments
            ? _self._transcriptSegments
            : transcriptSegments // ignore: cast_nullable_to_non_nullable
                  as List<TranscriptSegment>?,
        brainDump: freezed == brainDump
            ? _self.brainDump
            : brainDump // ignore: cast_nullable_to_non_nullable
                  as BrainDumpTopics?,
        structuredTable: freezed == structuredTable
            ? _self.structuredTable
            : structuredTable // ignore: cast_nullable_to_non_nullable
                  as StructuredTable?,
        links: freezed == links
            ? _self._links
            : links // ignore: cast_nullable_to_non_nullable
                  as List<LinkArchive>?,
        actionItems: freezed == actionItems
            ? _self._actionItems
            : actionItems // ignore: cast_nullable_to_non_nullable
                  as List<ExtractedAction>?,
        expiry: freezed == expiry
            ? _self.expiry
            : expiry // ignore: cast_nullable_to_non_nullable
                  as ExpiryProposal?,
        oracle: freezed == oracle
            ? _self.oracle
            : oracle // ignore: cast_nullable_to_non_nullable
                  as OracleResult?,
        embedding: freezed == embedding
            ? _self.embedding
            : embedding // ignore: cast_nullable_to_non_nullable
                  as Embedding?,
        error: freezed == error
            ? _self.error
            : error // ignore: cast_nullable_to_non_nullable
                  as DigestError?,
      ),
    );
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MoodProfileCopyWith<$Res>? get moodProfile {
    if (_self.moodProfile == null) {
      return null;
    }

    return $MoodProfileCopyWith<$Res>(_self.moodProfile!, (value) {
      return _then(_self.copyWith(moodProfile: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $VisualMetadataCopyWith<$Res>? get visualMetadata {
    if (_self.visualMetadata == null) {
      return null;
    }

    return $VisualMetadataCopyWith<$Res>(_self.visualMetadata!, (value) {
      return _then(_self.copyWith(visualMetadata: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BrainDumpTopicsCopyWith<$Res>? get brainDump {
    if (_self.brainDump == null) {
      return null;
    }

    return $BrainDumpTopicsCopyWith<$Res>(_self.brainDump!, (value) {
      return _then(_self.copyWith(brainDump: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $StructuredTableCopyWith<$Res>? get structuredTable {
    if (_self.structuredTable == null) {
      return null;
    }

    return $StructuredTableCopyWith<$Res>(_self.structuredTable!, (value) {
      return _then(_self.copyWith(structuredTable: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ExpiryProposalCopyWith<$Res>? get expiry {
    if (_self.expiry == null) {
      return null;
    }

    return $ExpiryProposalCopyWith<$Res>(_self.expiry!, (value) {
      return _then(_self.copyWith(expiry: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $OracleResultCopyWith<$Res>? get oracle {
    if (_self.oracle == null) {
      return null;
    }

    return $OracleResultCopyWith<$Res>(_self.oracle!, (value) {
      return _then(_self.copyWith(oracle: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EmbeddingCopyWith<$Res>? get embedding {
    if (_self.embedding == null) {
      return null;
    }

    return $EmbeddingCopyWith<$Res>(_self.embedding!, (value) {
      return _then(_self.copyWith(embedding: value));
    });
  }

  /// Create a copy of DigestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DigestErrorCopyWith<$Res>? get error {
    if (_self.error == null) {
      return null;
    }

    return $DigestErrorCopyWith<$Res>(_self.error!, (value) {
      return _then(_self.copyWith(error: value));
    });
  }
}
