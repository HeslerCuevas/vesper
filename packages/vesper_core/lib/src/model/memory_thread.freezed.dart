// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'memory_thread.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ThreadQuotes {
  String get sourceSpan;
  String get targetSpan;

  /// Create a copy of ThreadQuotes
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ThreadQuotesCopyWith<ThreadQuotes> get copyWith =>
      _$ThreadQuotesCopyWithImpl<ThreadQuotes>(this as ThreadQuotes, _$identity);

  /// Serializes this ThreadQuotes to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ThreadQuotes;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ThreadQuotes &&
            (identical(other.sourceSpan, _this.sourceSpan) ||
                other.sourceSpan == _this.sourceSpan) &&
            (identical(other.targetSpan, _this.targetSpan) ||
                other.targetSpan == _this.targetSpan));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ThreadQuotes;
    return Object.hash(runtimeType, _this.sourceSpan, _this.targetSpan);
  }

  @override
  String toString() {
    final _this = this as ThreadQuotes;
    return 'ThreadQuotes(sourceSpan: ${_this.sourceSpan}, targetSpan: ${_this.targetSpan})';
  }
}

/// @nodoc
abstract mixin class $ThreadQuotesCopyWith<$Res> {
  factory $ThreadQuotesCopyWith(ThreadQuotes value, $Res Function(ThreadQuotes) _then) =
      _$ThreadQuotesCopyWithImpl;
  @useResult
  $Res call({String sourceSpan, String targetSpan});
}

/// @nodoc
class _$ThreadQuotesCopyWithImpl<$Res> implements $ThreadQuotesCopyWith<$Res> {
  _$ThreadQuotesCopyWithImpl(this._self, this._then);

  final ThreadQuotes _self;
  final $Res Function(ThreadQuotes) _then;

  /// Create a copy of ThreadQuotes
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? sourceSpan = null, Object? targetSpan = null}) {
    return _then(
      ThreadQuotes(
        sourceSpan: null == sourceSpan
            ? _self.sourceSpan
            : sourceSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        targetSpan: null == targetSpan
            ? _self.targetSpan
            : targetSpan // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ThreadQuotes].
extension ThreadQuotesPatterns on ThreadQuotes {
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
    TResult Function(_ThreadQuotes value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ThreadQuotes value) $default) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_ThreadQuotes value)? $default) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes() when $default != null:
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
    TResult Function(String sourceSpan, String targetSpan)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes() when $default != null:
        return $default(_that.sourceSpan, _that.targetSpan);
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
    TResult Function(String sourceSpan, String targetSpan) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes():
        return $default(_that.sourceSpan, _that.targetSpan);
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
    TResult? Function(String sourceSpan, String targetSpan)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ThreadQuotes() when $default != null:
        return $default(_that.sourceSpan, _that.targetSpan);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ThreadQuotes implements ThreadQuotes {
  const _ThreadQuotes({required this.sourceSpan, required this.targetSpan});
  factory _ThreadQuotes.fromJson(Map<String, dynamic> json) => _$ThreadQuotesFromJson(json);

  @override
  final String sourceSpan;
  @override
  final String targetSpan;

  /// Create a copy of ThreadQuotes
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ThreadQuotesCopyWith<_ThreadQuotes> get copyWith =>
      __$ThreadQuotesCopyWithImpl<_ThreadQuotes>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ThreadQuotesToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ThreadQuotes &&
            (identical(other.sourceSpan, sourceSpan) || other.sourceSpan == sourceSpan) &&
            (identical(other.targetSpan, targetSpan) || other.targetSpan == targetSpan));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, sourceSpan, targetSpan);
  }

  @override
  String toString() {
    return 'ThreadQuotes(sourceSpan: $sourceSpan, targetSpan: $targetSpan)';
  }
}

/// @nodoc
abstract mixin class _$ThreadQuotesCopyWith<$Res> implements $ThreadQuotesCopyWith<$Res> {
  factory _$ThreadQuotesCopyWith(_ThreadQuotes value, $Res Function(_ThreadQuotes) _then) =
      __$ThreadQuotesCopyWithImpl;
  @override
  @useResult
  $Res call({String sourceSpan, String targetSpan});
}

/// @nodoc
class __$ThreadQuotesCopyWithImpl<$Res> implements _$ThreadQuotesCopyWith<$Res> {
  __$ThreadQuotesCopyWithImpl(this._self, this._then);

  final _ThreadQuotes _self;
  final $Res Function(_ThreadQuotes) _then;

  /// Create a copy of ThreadQuotes
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? sourceSpan = null, Object? targetSpan = null}) {
    return _then(
      _ThreadQuotes(
        sourceSpan: null == sourceSpan
            ? _self.sourceSpan
            : sourceSpan // ignore: cast_nullable_to_non_nullable
                  as String,
        targetSpan: null == targetSpan
            ? _self.targetSpan
            : targetSpan // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$ThreadResolution {
  ResolutionState get state;
  String? get note;
  @UtcDateTimeConverter()
  DateTime get at;

  /// Create a copy of ThreadResolution
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ThreadResolutionCopyWith<ThreadResolution> get copyWith =>
      _$ThreadResolutionCopyWithImpl<ThreadResolution>(this as ThreadResolution, _$identity);

  /// Serializes this ThreadResolution to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ThreadResolution;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ThreadResolution &&
            (identical(other.state, _this.state) || other.state == _this.state) &&
            (identical(other.note, _this.note) || other.note == _this.note) &&
            (identical(other.at, _this.at) || other.at == _this.at));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ThreadResolution;
    return Object.hash(runtimeType, _this.state, _this.note, _this.at);
  }

  @override
  String toString() {
    final _this = this as ThreadResolution;
    return 'ThreadResolution(state: ${_this.state}, note: ${_this.note}, at: ${_this.at})';
  }
}

/// @nodoc
abstract mixin class $ThreadResolutionCopyWith<$Res> {
  factory $ThreadResolutionCopyWith(ThreadResolution value, $Res Function(ThreadResolution) _then) =
      _$ThreadResolutionCopyWithImpl;
  @useResult
  $Res call({ResolutionState state, String? note, @UtcDateTimeConverter() DateTime at});
}

/// @nodoc
class _$ThreadResolutionCopyWithImpl<$Res> implements $ThreadResolutionCopyWith<$Res> {
  _$ThreadResolutionCopyWithImpl(this._self, this._then);

  final ThreadResolution _self;
  final $Res Function(ThreadResolution) _then;

  /// Create a copy of ThreadResolution
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? state = null, Object? note = freezed, Object? at = null}) {
    return _then(
      ThreadResolution(
        state: null == state
            ? _self.state
            : state // ignore: cast_nullable_to_non_nullable
                  as ResolutionState,
        note: freezed == note
            ? _self.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        at: null == at
            ? _self.at
            : at // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ThreadResolution].
extension ThreadResolutionPatterns on ThreadResolution {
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
    TResult Function(_ThreadResolution value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ThreadResolution value) $default) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution():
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
    TResult? Function(_ThreadResolution value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution() when $default != null:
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
    TResult Function(ResolutionState state, String? note, @UtcDateTimeConverter() DateTime at)?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution() when $default != null:
        return $default(_that.state, _that.note, _that.at);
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
    TResult Function(ResolutionState state, String? note, @UtcDateTimeConverter() DateTime at)
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution():
        return $default(_that.state, _that.note, _that.at);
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
    TResult? Function(ResolutionState state, String? note, @UtcDateTimeConverter() DateTime at)?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ThreadResolution() when $default != null:
        return $default(_that.state, _that.note, _that.at);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ThreadResolution implements ThreadResolution {
  const _ThreadResolution({
    required this.state,
    this.note,
    @UtcDateTimeConverter() required this.at,
  });
  factory _ThreadResolution.fromJson(Map<String, dynamic> json) => _$ThreadResolutionFromJson(json);

  @override
  final ResolutionState state;
  @override
  final String? note;
  @override
  @UtcDateTimeConverter()
  final DateTime at;

  /// Create a copy of ThreadResolution
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ThreadResolutionCopyWith<_ThreadResolution> get copyWith =>
      __$ThreadResolutionCopyWithImpl<_ThreadResolution>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ThreadResolutionToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ThreadResolution &&
            (identical(other.state, state) || other.state == state) &&
            (identical(other.note, note) || other.note == note) &&
            (identical(other.at, at) || other.at == at));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, state, note, at);
  }

  @override
  String toString() {
    return 'ThreadResolution(state: $state, note: $note, at: $at)';
  }
}

/// @nodoc
abstract mixin class _$ThreadResolutionCopyWith<$Res> implements $ThreadResolutionCopyWith<$Res> {
  factory _$ThreadResolutionCopyWith(
    _ThreadResolution value,
    $Res Function(_ThreadResolution) _then,
  ) = __$ThreadResolutionCopyWithImpl;
  @override
  @useResult
  $Res call({ResolutionState state, String? note, @UtcDateTimeConverter() DateTime at});
}

/// @nodoc
class __$ThreadResolutionCopyWithImpl<$Res> implements _$ThreadResolutionCopyWith<$Res> {
  __$ThreadResolutionCopyWithImpl(this._self, this._then);

  final _ThreadResolution _self;
  final $Res Function(_ThreadResolution) _then;

  /// Create a copy of ThreadResolution
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? state = null, Object? note = freezed, Object? at = null}) {
    return _then(
      _ThreadResolution(
        state: null == state
            ? _self.state
            : state // ignore: cast_nullable_to_non_nullable
                  as ResolutionState,
        note: freezed == note
            ? _self.note
            : note // ignore: cast_nullable_to_non_nullable
                  as String?,
        at: null == at
            ? _self.at
            : at // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
mixin _$MemoryThread {
  String get id;
  String get sourceCardId;
  String get targetCardId;
  RelationshipType get relationshipType;
  String get explanation;
  double get confidenceScore;
  @UtcDateTimeConverter()
  DateTime get createdAt;
  ThreadQuotes? get quotes;
  ThreadResolution? get resolution;

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MemoryThreadCopyWith<MemoryThread> get copyWith =>
      _$MemoryThreadCopyWithImpl<MemoryThread>(this as MemoryThread, _$identity);

  /// Serializes this MemoryThread to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MemoryThread;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MemoryThread &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.sourceCardId, _this.sourceCardId) ||
                other.sourceCardId == _this.sourceCardId) &&
            (identical(other.targetCardId, _this.targetCardId) ||
                other.targetCardId == _this.targetCardId) &&
            (identical(other.relationshipType, _this.relationshipType) ||
                other.relationshipType == _this.relationshipType) &&
            (identical(other.explanation, _this.explanation) ||
                other.explanation == _this.explanation) &&
            (identical(other.confidenceScore, _this.confidenceScore) ||
                other.confidenceScore == _this.confidenceScore) &&
            (identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt) &&
            (identical(other.quotes, _this.quotes) || other.quotes == _this.quotes) &&
            (identical(other.resolution, _this.resolution) ||
                other.resolution == _this.resolution));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MemoryThread;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.sourceCardId,
      _this.targetCardId,
      _this.relationshipType,
      _this.explanation,
      _this.confidenceScore,
      _this.createdAt,
      _this.quotes,
      _this.resolution,
    );
  }

  @override
  String toString() {
    final _this = this as MemoryThread;
    return 'MemoryThread(id: ${_this.id}, sourceCardId: ${_this.sourceCardId}, targetCardId: ${_this.targetCardId}, relationshipType: ${_this.relationshipType}, explanation: ${_this.explanation}, confidenceScore: ${_this.confidenceScore}, createdAt: ${_this.createdAt}, quotes: ${_this.quotes}, resolution: ${_this.resolution})';
  }
}

/// @nodoc
abstract mixin class $MemoryThreadCopyWith<$Res> {
  factory $MemoryThreadCopyWith(MemoryThread value, $Res Function(MemoryThread) _then) =
      _$MemoryThreadCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String sourceCardId,
    String targetCardId,
    RelationshipType relationshipType,
    String explanation,
    double confidenceScore,
    @UtcDateTimeConverter() DateTime createdAt,
    ThreadQuotes? quotes,
    ThreadResolution? resolution,
  });

  $ThreadQuotesCopyWith<$Res>? get quotes;
  $ThreadResolutionCopyWith<$Res>? get resolution;
}

/// @nodoc
class _$MemoryThreadCopyWithImpl<$Res> implements $MemoryThreadCopyWith<$Res> {
  _$MemoryThreadCopyWithImpl(this._self, this._then);

  final MemoryThread _self;
  final $Res Function(MemoryThread) _then;

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? sourceCardId = null,
    Object? targetCardId = null,
    Object? relationshipType = null,
    Object? explanation = null,
    Object? confidenceScore = null,
    Object? createdAt = null,
    Object? quotes = freezed,
    Object? resolution = freezed,
  }) {
    return _then(
      MemoryThread(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        relationshipType: null == relationshipType
            ? _self.relationshipType
            : relationshipType // ignore: cast_nullable_to_non_nullable
                  as RelationshipType,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
        confidenceScore: null == confidenceScore
            ? _self.confidenceScore
            : confidenceScore // ignore: cast_nullable_to_non_nullable
                  as double,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        quotes: freezed == quotes
            ? _self.quotes
            : quotes // ignore: cast_nullable_to_non_nullable
                  as ThreadQuotes?,
        resolution: freezed == resolution
            ? _self.resolution
            : resolution // ignore: cast_nullable_to_non_nullable
                  as ThreadResolution?,
      ),
    );
  }

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ThreadQuotesCopyWith<$Res>? get quotes {
    if (_self.quotes == null) {
      return null;
    }

    return $ThreadQuotesCopyWith<$Res>(_self.quotes!, (value) {
      return _then(_self.copyWith(quotes: value));
    });
  }

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ThreadResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
      return null;
    }

    return $ThreadResolutionCopyWith<$Res>(_self.resolution!, (value) {
      return _then(_self.copyWith(resolution: value));
    });
  }
}

/// Adds pattern-matching-related methods to [MemoryThread].
extension MemoryThreadPatterns on MemoryThread {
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
    TResult Function(_MemoryThread value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MemoryThread() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_MemoryThread value) $default) {
    final _that = this;
    switch (_that) {
      case _MemoryThread():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MemoryThread value)? $default) {
    final _that = this;
    switch (_that) {
      case _MemoryThread() when $default != null:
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
      String sourceCardId,
      String targetCardId,
      RelationshipType relationshipType,
      String explanation,
      double confidenceScore,
      @UtcDateTimeConverter() DateTime createdAt,
      ThreadQuotes? quotes,
      ThreadResolution? resolution,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MemoryThread() when $default != null:
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.targetCardId,
          _that.relationshipType,
          _that.explanation,
          _that.confidenceScore,
          _that.createdAt,
          _that.quotes,
          _that.resolution,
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
      String sourceCardId,
      String targetCardId,
      RelationshipType relationshipType,
      String explanation,
      double confidenceScore,
      @UtcDateTimeConverter() DateTime createdAt,
      ThreadQuotes? quotes,
      ThreadResolution? resolution,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MemoryThread():
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.targetCardId,
          _that.relationshipType,
          _that.explanation,
          _that.confidenceScore,
          _that.createdAt,
          _that.quotes,
          _that.resolution,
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
      String sourceCardId,
      String targetCardId,
      RelationshipType relationshipType,
      String explanation,
      double confidenceScore,
      @UtcDateTimeConverter() DateTime createdAt,
      ThreadQuotes? quotes,
      ThreadResolution? resolution,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MemoryThread() when $default != null:
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.targetCardId,
          _that.relationshipType,
          _that.explanation,
          _that.confidenceScore,
          _that.createdAt,
          _that.quotes,
          _that.resolution,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MemoryThread implements MemoryThread {
  const _MemoryThread({
    required this.id,
    required this.sourceCardId,
    required this.targetCardId,
    required this.relationshipType,
    this.explanation = '',
    required this.confidenceScore,
    @UtcDateTimeConverter() required this.createdAt,
    this.quotes,
    this.resolution,
  });
  factory _MemoryThread.fromJson(Map<String, dynamic> json) => _$MemoryThreadFromJson(json);

  @override
  final String id;
  @override
  final String sourceCardId;
  @override
  final String targetCardId;
  @override
  final RelationshipType relationshipType;
  @override
  @JsonKey()
  final String explanation;
  @override
  final double confidenceScore;
  @override
  @UtcDateTimeConverter()
  final DateTime createdAt;
  @override
  final ThreadQuotes? quotes;
  @override
  final ThreadResolution? resolution;

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MemoryThreadCopyWith<_MemoryThread> get copyWith =>
      __$MemoryThreadCopyWithImpl<_MemoryThread>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MemoryThreadToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MemoryThread &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sourceCardId, sourceCardId) || other.sourceCardId == sourceCardId) &&
            (identical(other.targetCardId, targetCardId) || other.targetCardId == targetCardId) &&
            (identical(other.relationshipType, relationshipType) ||
                other.relationshipType == relationshipType) &&
            (identical(other.explanation, explanation) || other.explanation == explanation) &&
            (identical(other.confidenceScore, confidenceScore) ||
                other.confidenceScore == confidenceScore) &&
            (identical(other.createdAt, createdAt) || other.createdAt == createdAt) &&
            (identical(other.quotes, quotes) || other.quotes == quotes) &&
            (identical(other.resolution, resolution) || other.resolution == resolution));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      sourceCardId,
      targetCardId,
      relationshipType,
      explanation,
      confidenceScore,
      createdAt,
      quotes,
      resolution,
    );
  }

  @override
  String toString() {
    return 'MemoryThread(id: $id, sourceCardId: $sourceCardId, targetCardId: $targetCardId, relationshipType: $relationshipType, explanation: $explanation, confidenceScore: $confidenceScore, createdAt: $createdAt, quotes: $quotes, resolution: $resolution)';
  }
}

/// @nodoc
abstract mixin class _$MemoryThreadCopyWith<$Res> implements $MemoryThreadCopyWith<$Res> {
  factory _$MemoryThreadCopyWith(_MemoryThread value, $Res Function(_MemoryThread) _then) =
      __$MemoryThreadCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String sourceCardId,
    String targetCardId,
    RelationshipType relationshipType,
    String explanation,
    double confidenceScore,
    @UtcDateTimeConverter() DateTime createdAt,
    ThreadQuotes? quotes,
    ThreadResolution? resolution,
  });

  @override
  $ThreadQuotesCopyWith<$Res>? get quotes;
  @override
  $ThreadResolutionCopyWith<$Res>? get resolution;
}

/// @nodoc
class __$MemoryThreadCopyWithImpl<$Res> implements _$MemoryThreadCopyWith<$Res> {
  __$MemoryThreadCopyWithImpl(this._self, this._then);

  final _MemoryThread _self;
  final $Res Function(_MemoryThread) _then;

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? sourceCardId = null,
    Object? targetCardId = null,
    Object? relationshipType = null,
    Object? explanation = null,
    Object? confidenceScore = null,
    Object? createdAt = null,
    Object? quotes = freezed,
    Object? resolution = freezed,
  }) {
    return _then(
      _MemoryThread(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        targetCardId: null == targetCardId
            ? _self.targetCardId
            : targetCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        relationshipType: null == relationshipType
            ? _self.relationshipType
            : relationshipType // ignore: cast_nullable_to_non_nullable
                  as RelationshipType,
        explanation: null == explanation
            ? _self.explanation
            : explanation // ignore: cast_nullable_to_non_nullable
                  as String,
        confidenceScore: null == confidenceScore
            ? _self.confidenceScore
            : confidenceScore // ignore: cast_nullable_to_non_nullable
                  as double,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        quotes: freezed == quotes
            ? _self.quotes
            : quotes // ignore: cast_nullable_to_non_nullable
                  as ThreadQuotes?,
        resolution: freezed == resolution
            ? _self.resolution
            : resolution // ignore: cast_nullable_to_non_nullable
                  as ThreadResolution?,
      ),
    );
  }

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ThreadQuotesCopyWith<$Res>? get quotes {
    if (_self.quotes == null) {
      return null;
    }

    return $ThreadQuotesCopyWith<$Res>(_self.quotes!, (value) {
      return _then(_self.copyWith(quotes: value));
    });
  }

  /// Create a copy of MemoryThread
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ThreadResolutionCopyWith<$Res>? get resolution {
    if (_self.resolution == null) {
      return null;
    }

    return $ThreadResolutionCopyWith<$Res>(_self.resolution!, (value) {
      return _then(_self.copyWith(resolution: value));
    });
  }
}
