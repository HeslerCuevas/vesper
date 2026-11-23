// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'memory_card.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RawInput {
  String get id;
  Modality get kind;
  int get order;
  String? get text;
  String? get mediaId;
  String? get mime;
  double? get durationSec;
  String? get sourceUrl;
  String? get fileName;

  /// Create a copy of RawInput
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RawInputCopyWith<RawInput> get copyWith =>
      _$RawInputCopyWithImpl<RawInput>(this as RawInput, _$identity);

  /// Serializes this RawInput to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as RawInput;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RawInput &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.kind, _this.kind) || other.kind == _this.kind) &&
            (identical(other.order, _this.order) || other.order == _this.order) &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            (identical(other.mediaId, _this.mediaId) || other.mediaId == _this.mediaId) &&
            (identical(other.mime, _this.mime) || other.mime == _this.mime) &&
            (identical(other.durationSec, _this.durationSec) ||
                other.durationSec == _this.durationSec) &&
            (identical(other.sourceUrl, _this.sourceUrl) || other.sourceUrl == _this.sourceUrl) &&
            (identical(other.fileName, _this.fileName) || other.fileName == _this.fileName));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RawInput;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.kind,
      _this.order,
      _this.text,
      _this.mediaId,
      _this.mime,
      _this.durationSec,
      _this.sourceUrl,
      _this.fileName,
    );
  }

  @override
  String toString() {
    final _this = this as RawInput;
    return 'RawInput(id: ${_this.id}, kind: ${_this.kind}, order: ${_this.order}, text: ${_this.text}, mediaId: ${_this.mediaId}, mime: ${_this.mime}, durationSec: ${_this.durationSec}, sourceUrl: ${_this.sourceUrl}, fileName: ${_this.fileName})';
  }
}

/// @nodoc
abstract mixin class $RawInputCopyWith<$Res> {
  factory $RawInputCopyWith(RawInput value, $Res Function(RawInput) _then) = _$RawInputCopyWithImpl;
  @useResult
  $Res call({
    String id,
    Modality kind,
    int order,
    String? text,
    String? mediaId,
    String? mime,
    double? durationSec,
    String? sourceUrl,
    String? fileName,
  });
}

/// @nodoc
class _$RawInputCopyWithImpl<$Res> implements $RawInputCopyWith<$Res> {
  _$RawInputCopyWithImpl(this._self, this._then);

  final RawInput _self;
  final $Res Function(RawInput) _then;

  /// Create a copy of RawInput
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? order = null,
    Object? text = freezed,
    Object? mediaId = freezed,
    Object? mime = freezed,
    Object? durationSec = freezed,
    Object? sourceUrl = freezed,
    Object? fileName = freezed,
  }) {
    return _then(
      RawInput(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as Modality,
        order: null == order
            ? _self.order
            : order // ignore: cast_nullable_to_non_nullable
                  as int,
        text: freezed == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String?,
        mediaId: freezed == mediaId
            ? _self.mediaId
            : mediaId // ignore: cast_nullable_to_non_nullable
                  as String?,
        mime: freezed == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String?,
        durationSec: freezed == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double?,
        sourceUrl: freezed == sourceUrl
            ? _self.sourceUrl
            : sourceUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        fileName: freezed == fileName
            ? _self.fileName
            : fileName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [RawInput].
extension RawInputPatterns on RawInput {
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
    TResult Function(_RawInput value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RawInput() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_RawInput value) $default) {
    final _that = this;
    switch (_that) {
      case _RawInput():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_RawInput value)? $default) {
    final _that = this;
    switch (_that) {
      case _RawInput() when $default != null:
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
      Modality kind,
      int order,
      String? text,
      String? mediaId,
      String? mime,
      double? durationSec,
      String? sourceUrl,
      String? fileName,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _RawInput() when $default != null:
        return $default(
          _that.id,
          _that.kind,
          _that.order,
          _that.text,
          _that.mediaId,
          _that.mime,
          _that.durationSec,
          _that.sourceUrl,
          _that.fileName,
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
      Modality kind,
      int order,
      String? text,
      String? mediaId,
      String? mime,
      double? durationSec,
      String? sourceUrl,
      String? fileName,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RawInput():
        return $default(
          _that.id,
          _that.kind,
          _that.order,
          _that.text,
          _that.mediaId,
          _that.mime,
          _that.durationSec,
          _that.sourceUrl,
          _that.fileName,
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
      Modality kind,
      int order,
      String? text,
      String? mediaId,
      String? mime,
      double? durationSec,
      String? sourceUrl,
      String? fileName,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _RawInput() when $default != null:
        return $default(
          _that.id,
          _that.kind,
          _that.order,
          _that.text,
          _that.mediaId,
          _that.mime,
          _that.durationSec,
          _that.sourceUrl,
          _that.fileName,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _RawInput implements RawInput {
  const _RawInput({
    required this.id,
    required this.kind,
    required this.order,
    this.text,
    this.mediaId,
    this.mime,
    this.durationSec,
    this.sourceUrl,
    this.fileName,
  });
  factory _RawInput.fromJson(Map<String, dynamic> json) => _$RawInputFromJson(json);

  @override
  final String id;
  @override
  final Modality kind;
  @override
  final int order;
  @override
  final String? text;
  @override
  final String? mediaId;
  @override
  final String? mime;
  @override
  final double? durationSec;
  @override
  final String? sourceUrl;
  @override
  final String? fileName;

  /// Create a copy of RawInput
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RawInputCopyWith<_RawInput> get copyWith =>
      __$RawInputCopyWithImpl<_RawInput>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RawInputToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RawInput &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.order, order) || other.order == order) &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.mediaId, mediaId) || other.mediaId == mediaId) &&
            (identical(other.mime, mime) || other.mime == mime) &&
            (identical(other.durationSec, durationSec) || other.durationSec == durationSec) &&
            (identical(other.sourceUrl, sourceUrl) || other.sourceUrl == sourceUrl) &&
            (identical(other.fileName, fileName) || other.fileName == fileName));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      kind,
      order,
      text,
      mediaId,
      mime,
      durationSec,
      sourceUrl,
      fileName,
    );
  }

  @override
  String toString() {
    return 'RawInput(id: $id, kind: $kind, order: $order, text: $text, mediaId: $mediaId, mime: $mime, durationSec: $durationSec, sourceUrl: $sourceUrl, fileName: $fileName)';
  }
}

/// @nodoc
abstract mixin class _$RawInputCopyWith<$Res> implements $RawInputCopyWith<$Res> {
  factory _$RawInputCopyWith(_RawInput value, $Res Function(_RawInput) _then) =
      __$RawInputCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    Modality kind,
    int order,
    String? text,
    String? mediaId,
    String? mime,
    double? durationSec,
    String? sourceUrl,
    String? fileName,
  });
}

/// @nodoc
class __$RawInputCopyWithImpl<$Res> implements _$RawInputCopyWith<$Res> {
  __$RawInputCopyWithImpl(this._self, this._then);

  final _RawInput _self;
  final $Res Function(_RawInput) _then;

  /// Create a copy of RawInput
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? order = null,
    Object? text = freezed,
    Object? mediaId = freezed,
    Object? mime = freezed,
    Object? durationSec = freezed,
    Object? sourceUrl = freezed,
    Object? fileName = freezed,
  }) {
    return _then(
      _RawInput(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as Modality,
        order: null == order
            ? _self.order
            : order // ignore: cast_nullable_to_non_nullable
                  as int,
        text: freezed == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String?,
        mediaId: freezed == mediaId
            ? _self.mediaId
            : mediaId // ignore: cast_nullable_to_non_nullable
                  as String?,
        mime: freezed == mime
            ? _self.mime
            : mime // ignore: cast_nullable_to_non_nullable
                  as String?,
        durationSec: freezed == durationSec
            ? _self.durationSec
            : durationSec // ignore: cast_nullable_to_non_nullable
                  as double?,
        sourceUrl: freezed == sourceUrl
            ? _self.sourceUrl
            : sourceUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        fileName: freezed == fileName
            ? _self.fileName
            : fileName // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
mixin _$Digestion {
  DigestionStatus get status;
  DigestionMode get mode;
  List<DigestStep> get failedSteps;
  @UtcDateTimeConverter()
  DateTime? get updatedAt;

  /// Create a copy of Digestion
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DigestionCopyWith<Digestion> get copyWith =>
      _$DigestionCopyWithImpl<Digestion>(this as Digestion, _$identity);

  /// Serializes this Digestion to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Digestion;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Digestion &&
            (identical(other.status, _this.status) || other.status == _this.status) &&
            (identical(other.mode, _this.mode) || other.mode == _this.mode) &&
            const DeepCollectionEquality().equals(other.failedSteps, _this.failedSteps) &&
            (identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Digestion;
    return Object.hash(
      runtimeType,
      _this.status,
      _this.mode,
      const DeepCollectionEquality().hash(_this.failedSteps),
      _this.updatedAt,
    );
  }

  @override
  String toString() {
    final _this = this as Digestion;
    return 'Digestion(status: ${_this.status}, mode: ${_this.mode}, failedSteps: ${_this.failedSteps}, updatedAt: ${_this.updatedAt})';
  }
}

/// @nodoc
abstract mixin class $DigestionCopyWith<$Res> {
  factory $DigestionCopyWith(Digestion value, $Res Function(Digestion) _then) =
      _$DigestionCopyWithImpl;
  @useResult
  $Res call({
    DigestionStatus status,
    DigestionMode mode,
    List<DigestStep> failedSteps,
    @UtcDateTimeConverter() DateTime? updatedAt,
  });
}

/// @nodoc
class _$DigestionCopyWithImpl<$Res> implements $DigestionCopyWith<$Res> {
  _$DigestionCopyWithImpl(this._self, this._then);

  final Digestion _self;
  final $Res Function(Digestion) _then;

  /// Create a copy of Digestion
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? mode = null,
    Object? failedSteps = null,
    Object? updatedAt = freezed,
  }) {
    return _then(
      Digestion(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DigestionStatus,
        mode: null == mode
            ? _self.mode
            : mode // ignore: cast_nullable_to_non_nullable
                  as DigestionMode,
        failedSteps: null == failedSteps
            ? _self.failedSteps
            : failedSteps // ignore: cast_nullable_to_non_nullable
                  as List<DigestStep>,
        updatedAt: freezed == updatedAt
            ? _self.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [Digestion].
extension DigestionPatterns on Digestion {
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
    TResult Function(_Digestion value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Digestion() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_Digestion value) $default) {
    final _that = this;
    switch (_that) {
      case _Digestion():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_Digestion value)? $default) {
    final _that = this;
    switch (_that) {
      case _Digestion() when $default != null:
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
      DigestionStatus status,
      DigestionMode mode,
      List<DigestStep> failedSteps,
      @UtcDateTimeConverter() DateTime? updatedAt,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Digestion() when $default != null:
        return $default(_that.status, _that.mode, _that.failedSteps, _that.updatedAt);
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
      DigestionStatus status,
      DigestionMode mode,
      List<DigestStep> failedSteps,
      @UtcDateTimeConverter() DateTime? updatedAt,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Digestion():
        return $default(_that.status, _that.mode, _that.failedSteps, _that.updatedAt);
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
      DigestionStatus status,
      DigestionMode mode,
      List<DigestStep> failedSteps,
      @UtcDateTimeConverter() DateTime? updatedAt,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Digestion() when $default != null:
        return $default(_that.status, _that.mode, _that.failedSteps, _that.updatedAt);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Digestion implements Digestion {
  const _Digestion({
    required this.status,
    this.mode = DigestionMode.remote,
    List<DigestStep> failedSteps = const <DigestStep>[],
    @UtcDateTimeConverter() this.updatedAt,
  }) : _failedSteps = failedSteps;
  factory _Digestion.fromJson(Map<String, dynamic> json) => _$DigestionFromJson(json);

  @override
  final DigestionStatus status;
  @override
  @JsonKey()
  final DigestionMode mode;
  final List<DigestStep> _failedSteps;
  @override
  @JsonKey()
  List<DigestStep> get failedSteps {
    if (_failedSteps is EqualUnmodifiableListView) return _failedSteps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_failedSteps);
  }

  @override
  @UtcDateTimeConverter()
  final DateTime? updatedAt;

  /// Create a copy of Digestion
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DigestionCopyWith<_Digestion> get copyWith =>
      __$DigestionCopyWithImpl<_Digestion>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$DigestionToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Digestion &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.mode, mode) || other.mode == mode) &&
            const DeepCollectionEquality().equals(other.failedSteps, _failedSteps) &&
            (identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      status,
      mode,
      const DeepCollectionEquality().hash(_failedSteps),
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'Digestion(status: $status, mode: $mode, failedSteps: $failedSteps, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$DigestionCopyWith<$Res> implements $DigestionCopyWith<$Res> {
  factory _$DigestionCopyWith(_Digestion value, $Res Function(_Digestion) _then) =
      __$DigestionCopyWithImpl;
  @override
  @useResult
  $Res call({
    DigestionStatus status,
    DigestionMode mode,
    List<DigestStep> failedSteps,
    @UtcDateTimeConverter() DateTime? updatedAt,
  });
}

/// @nodoc
class __$DigestionCopyWithImpl<$Res> implements _$DigestionCopyWith<$Res> {
  __$DigestionCopyWithImpl(this._self, this._then);

  final _Digestion _self;
  final $Res Function(_Digestion) _then;

  /// Create a copy of Digestion
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? mode = null,
    Object? failedSteps = null,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _Digestion(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DigestionStatus,
        mode: null == mode
            ? _self.mode
            : mode // ignore: cast_nullable_to_non_nullable
                  as DigestionMode,
        failedSteps: null == failedSteps
            ? _self._failedSteps
            : failedSteps // ignore: cast_nullable_to_non_nullable
                  as List<DigestStep>,
        updatedAt: freezed == updatedAt
            ? _self.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
mixin _$LinkArchive {
  String get url;
  String? get title;
  String? get faviconUrl;
  String? get previewImageUrl;
  String? get snapshotText;
  List<String> get bullets;

  /// Create a copy of LinkArchive
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LinkArchiveCopyWith<LinkArchive> get copyWith =>
      _$LinkArchiveCopyWithImpl<LinkArchive>(this as LinkArchive, _$identity);

  /// Serializes this LinkArchive to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as LinkArchive;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LinkArchive &&
            (identical(other.url, _this.url) || other.url == _this.url) &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.faviconUrl, _this.faviconUrl) ||
                other.faviconUrl == _this.faviconUrl) &&
            (identical(other.previewImageUrl, _this.previewImageUrl) ||
                other.previewImageUrl == _this.previewImageUrl) &&
            (identical(other.snapshotText, _this.snapshotText) ||
                other.snapshotText == _this.snapshotText) &&
            const DeepCollectionEquality().equals(other.bullets, _this.bullets));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as LinkArchive;
    return Object.hash(
      runtimeType,
      _this.url,
      _this.title,
      _this.faviconUrl,
      _this.previewImageUrl,
      _this.snapshotText,
      const DeepCollectionEquality().hash(_this.bullets),
    );
  }

  @override
  String toString() {
    final _this = this as LinkArchive;
    return 'LinkArchive(url: ${_this.url}, title: ${_this.title}, faviconUrl: ${_this.faviconUrl}, previewImageUrl: ${_this.previewImageUrl}, snapshotText: ${_this.snapshotText}, bullets: ${_this.bullets})';
  }
}

/// @nodoc
abstract mixin class $LinkArchiveCopyWith<$Res> {
  factory $LinkArchiveCopyWith(LinkArchive value, $Res Function(LinkArchive) _then) =
      _$LinkArchiveCopyWithImpl;
  @useResult
  $Res call({
    String url,
    String? title,
    String? faviconUrl,
    String? previewImageUrl,
    String? snapshotText,
    List<String> bullets,
  });
}

/// @nodoc
class _$LinkArchiveCopyWithImpl<$Res> implements $LinkArchiveCopyWith<$Res> {
  _$LinkArchiveCopyWithImpl(this._self, this._then);

  final LinkArchive _self;
  final $Res Function(LinkArchive) _then;

  /// Create a copy of LinkArchive
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? url = null,
    Object? title = freezed,
    Object? faviconUrl = freezed,
    Object? previewImageUrl = freezed,
    Object? snapshotText = freezed,
    Object? bullets = null,
  }) {
    return _then(
      LinkArchive(
        url: null == url
            ? _self.url
            : url // ignore: cast_nullable_to_non_nullable
                  as String,
        title: freezed == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String?,
        faviconUrl: freezed == faviconUrl
            ? _self.faviconUrl
            : faviconUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        previewImageUrl: freezed == previewImageUrl
            ? _self.previewImageUrl
            : previewImageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        snapshotText: freezed == snapshotText
            ? _self.snapshotText
            : snapshotText // ignore: cast_nullable_to_non_nullable
                  as String?,
        bullets: null == bullets
            ? _self.bullets
            : bullets // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [LinkArchive].
extension LinkArchivePatterns on LinkArchive {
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
    TResult Function(_LinkArchive value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LinkArchive() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_LinkArchive value) $default) {
    final _that = this;
    switch (_that) {
      case _LinkArchive():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_LinkArchive value)? $default) {
    final _that = this;
    switch (_that) {
      case _LinkArchive() when $default != null:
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
      String url,
      String? title,
      String? faviconUrl,
      String? previewImageUrl,
      String? snapshotText,
      List<String> bullets,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LinkArchive() when $default != null:
        return $default(
          _that.url,
          _that.title,
          _that.faviconUrl,
          _that.previewImageUrl,
          _that.snapshotText,
          _that.bullets,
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
      String url,
      String? title,
      String? faviconUrl,
      String? previewImageUrl,
      String? snapshotText,
      List<String> bullets,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LinkArchive():
        return $default(
          _that.url,
          _that.title,
          _that.faviconUrl,
          _that.previewImageUrl,
          _that.snapshotText,
          _that.bullets,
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
      String url,
      String? title,
      String? faviconUrl,
      String? previewImageUrl,
      String? snapshotText,
      List<String> bullets,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LinkArchive() when $default != null:
        return $default(
          _that.url,
          _that.title,
          _that.faviconUrl,
          _that.previewImageUrl,
          _that.snapshotText,
          _that.bullets,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _LinkArchive implements LinkArchive {
  const _LinkArchive({
    required this.url,
    this.title,
    this.faviconUrl,
    this.previewImageUrl,
    this.snapshotText,
    List<String> bullets = const <String>[],
  }) : _bullets = bullets;
  factory _LinkArchive.fromJson(Map<String, dynamic> json) => _$LinkArchiveFromJson(json);

  @override
  final String url;
  @override
  final String? title;
  @override
  final String? faviconUrl;
  @override
  final String? previewImageUrl;
  @override
  final String? snapshotText;
  final List<String> _bullets;
  @override
  @JsonKey()
  List<String> get bullets {
    if (_bullets is EqualUnmodifiableListView) return _bullets;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_bullets);
  }

  /// Create a copy of LinkArchive
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LinkArchiveCopyWith<_LinkArchive> get copyWith =>
      __$LinkArchiveCopyWithImpl<_LinkArchive>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$LinkArchiveToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LinkArchive &&
            (identical(other.url, url) || other.url == url) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.faviconUrl, faviconUrl) || other.faviconUrl == faviconUrl) &&
            (identical(other.previewImageUrl, previewImageUrl) ||
                other.previewImageUrl == previewImageUrl) &&
            (identical(other.snapshotText, snapshotText) || other.snapshotText == snapshotText) &&
            const DeepCollectionEquality().equals(other.bullets, _bullets));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      url,
      title,
      faviconUrl,
      previewImageUrl,
      snapshotText,
      const DeepCollectionEquality().hash(_bullets),
    );
  }

  @override
  String toString() {
    return 'LinkArchive(url: $url, title: $title, faviconUrl: $faviconUrl, previewImageUrl: $previewImageUrl, snapshotText: $snapshotText, bullets: $bullets)';
  }
}

/// @nodoc
abstract mixin class _$LinkArchiveCopyWith<$Res> implements $LinkArchiveCopyWith<$Res> {
  factory _$LinkArchiveCopyWith(_LinkArchive value, $Res Function(_LinkArchive) _then) =
      __$LinkArchiveCopyWithImpl;
  @override
  @useResult
  $Res call({
    String url,
    String? title,
    String? faviconUrl,
    String? previewImageUrl,
    String? snapshotText,
    List<String> bullets,
  });
}

/// @nodoc
class __$LinkArchiveCopyWithImpl<$Res> implements _$LinkArchiveCopyWith<$Res> {
  __$LinkArchiveCopyWithImpl(this._self, this._then);

  final _LinkArchive _self;
  final $Res Function(_LinkArchive) _then;

  /// Create a copy of LinkArchive
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? url = null,
    Object? title = freezed,
    Object? faviconUrl = freezed,
    Object? previewImageUrl = freezed,
    Object? snapshotText = freezed,
    Object? bullets = null,
  }) {
    return _then(
      _LinkArchive(
        url: null == url
            ? _self.url
            : url // ignore: cast_nullable_to_non_nullable
                  as String,
        title: freezed == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String?,
        faviconUrl: freezed == faviconUrl
            ? _self.faviconUrl
            : faviconUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        previewImageUrl: freezed == previewImageUrl
            ? _self.previewImageUrl
            : previewImageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        snapshotText: freezed == snapshotText
            ? _self.snapshotText
            : snapshotText // ignore: cast_nullable_to_non_nullable
                  as String?,
        bullets: null == bullets
            ? _self._bullets
            : bullets // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc
mixin _$Embedding {
  String get model;
  int get dims;
  List<double> get vector;

  /// Create a copy of Embedding
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EmbeddingCopyWith<Embedding> get copyWith =>
      _$EmbeddingCopyWithImpl<Embedding>(this as Embedding, _$identity);

  /// Serializes this Embedding to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Embedding;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Embedding &&
            (identical(other.model, _this.model) || other.model == _this.model) &&
            (identical(other.dims, _this.dims) || other.dims == _this.dims) &&
            const DeepCollectionEquality().equals(other.vector, _this.vector));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Embedding;
    return Object.hash(
      runtimeType,
      _this.model,
      _this.dims,
      const DeepCollectionEquality().hash(_this.vector),
    );
  }

  @override
  String toString() {
    final _this = this as Embedding;
    return 'Embedding(model: ${_this.model}, dims: ${_this.dims}, vector: ${_this.vector})';
  }
}

/// @nodoc
abstract mixin class $EmbeddingCopyWith<$Res> {
  factory $EmbeddingCopyWith(Embedding value, $Res Function(Embedding) _then) =
      _$EmbeddingCopyWithImpl;
  @useResult
  $Res call({String model, int dims, List<double> vector});
}

/// @nodoc
class _$EmbeddingCopyWithImpl<$Res> implements $EmbeddingCopyWith<$Res> {
  _$EmbeddingCopyWithImpl(this._self, this._then);

  final Embedding _self;
  final $Res Function(Embedding) _then;

  /// Create a copy of Embedding
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? model = null, Object? dims = null, Object? vector = null}) {
    return _then(
      Embedding(
        model: null == model
            ? _self.model
            : model // ignore: cast_nullable_to_non_nullable
                  as String,
        dims: null == dims
            ? _self.dims
            : dims // ignore: cast_nullable_to_non_nullable
                  as int,
        vector: null == vector
            ? _self.vector
            : vector // ignore: cast_nullable_to_non_nullable
                  as List<double>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [Embedding].
extension EmbeddingPatterns on Embedding {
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
    TResult Function(_Embedding value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Embedding() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_Embedding value) $default) {
    final _that = this;
    switch (_that) {
      case _Embedding():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_Embedding value)? $default) {
    final _that = this;
    switch (_that) {
      case _Embedding() when $default != null:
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
    TResult Function(String model, int dims, List<double> vector)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Embedding() when $default != null:
        return $default(_that.model, _that.dims, _that.vector);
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
    TResult Function(String model, int dims, List<double> vector) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Embedding():
        return $default(_that.model, _that.dims, _that.vector);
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
    TResult? Function(String model, int dims, List<double> vector)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Embedding() when $default != null:
        return $default(_that.model, _that.dims, _that.vector);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Embedding implements Embedding {
  const _Embedding({required this.model, required this.dims, required List<double> vector})
    : _vector = vector;
  factory _Embedding.fromJson(Map<String, dynamic> json) => _$EmbeddingFromJson(json);

  @override
  final String model;
  @override
  final int dims;
  final List<double> _vector;
  @override
  List<double> get vector {
    if (_vector is EqualUnmodifiableListView) return _vector;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_vector);
  }

  /// Create a copy of Embedding
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EmbeddingCopyWith<_Embedding> get copyWith =>
      __$EmbeddingCopyWithImpl<_Embedding>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$EmbeddingToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Embedding &&
            (identical(other.model, model) || other.model == model) &&
            (identical(other.dims, dims) || other.dims == dims) &&
            const DeepCollectionEquality().equals(other.vector, _vector));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, model, dims, const DeepCollectionEquality().hash(_vector));
  }

  @override
  String toString() {
    return 'Embedding(model: $model, dims: $dims, vector: $vector)';
  }
}

/// @nodoc
abstract mixin class _$EmbeddingCopyWith<$Res> implements $EmbeddingCopyWith<$Res> {
  factory _$EmbeddingCopyWith(_Embedding value, $Res Function(_Embedding) _then) =
      __$EmbeddingCopyWithImpl;
  @override
  @useResult
  $Res call({String model, int dims, List<double> vector});
}

/// @nodoc
class __$EmbeddingCopyWithImpl<$Res> implements _$EmbeddingCopyWith<$Res> {
  __$EmbeddingCopyWithImpl(this._self, this._then);

  final _Embedding _self;
  final $Res Function(_Embedding) _then;

  /// Create a copy of Embedding
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? model = null, Object? dims = null, Object? vector = null}) {
    return _then(
      _Embedding(
        model: null == model
            ? _self.model
            : model // ignore: cast_nullable_to_non_nullable
                  as String,
        dims: null == dims
            ? _self.dims
            : dims // ignore: cast_nullable_to_non_nullable
                  as int,
        vector: null == vector
            ? _self._vector
            : vector // ignore: cast_nullable_to_non_nullable
                  as List<double>,
      ),
    );
  }
}

/// @nodoc
mixin _$UserEdited {
  bool get headline;
  bool get tags;

  /// Create a copy of UserEdited
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $UserEditedCopyWith<UserEdited> get copyWith =>
      _$UserEditedCopyWithImpl<UserEdited>(this as UserEdited, _$identity);

  /// Serializes this UserEdited to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as UserEdited;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is UserEdited &&
            (identical(other.headline, _this.headline) || other.headline == _this.headline) &&
            (identical(other.tags, _this.tags) || other.tags == _this.tags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as UserEdited;
    return Object.hash(runtimeType, _this.headline, _this.tags);
  }

  @override
  String toString() {
    final _this = this as UserEdited;
    return 'UserEdited(headline: ${_this.headline}, tags: ${_this.tags})';
  }
}

/// @nodoc
abstract mixin class $UserEditedCopyWith<$Res> {
  factory $UserEditedCopyWith(UserEdited value, $Res Function(UserEdited) _then) =
      _$UserEditedCopyWithImpl;
  @useResult
  $Res call({bool headline, bool tags});
}

/// @nodoc
class _$UserEditedCopyWithImpl<$Res> implements $UserEditedCopyWith<$Res> {
  _$UserEditedCopyWithImpl(this._self, this._then);

  final UserEdited _self;
  final $Res Function(UserEdited) _then;

  /// Create a copy of UserEdited
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? headline = null, Object? tags = null}) {
    return _then(
      UserEdited(
        headline: null == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as bool,
        tags: null == tags
            ? _self.tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [UserEdited].
extension UserEditedPatterns on UserEdited {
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
    TResult Function(_UserEdited value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserEdited() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_UserEdited value) $default) {
    final _that = this;
    switch (_that) {
      case _UserEdited():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_UserEdited value)? $default) {
    final _that = this;
    switch (_that) {
      case _UserEdited() when $default != null:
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
    TResult Function(bool headline, bool tags)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _UserEdited() when $default != null:
        return $default(_that.headline, _that.tags);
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
  TResult when<TResult extends Object?>(TResult Function(bool headline, bool tags) $default) {
    final _that = this;
    switch (_that) {
      case _UserEdited():
        return $default(_that.headline, _that.tags);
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
    TResult? Function(bool headline, bool tags)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _UserEdited() when $default != null:
        return $default(_that.headline, _that.tags);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _UserEdited implements UserEdited {
  const _UserEdited({this.headline = false, this.tags = false});
  factory _UserEdited.fromJson(Map<String, dynamic> json) => _$UserEditedFromJson(json);

  @override
  @JsonKey()
  final bool headline;
  @override
  @JsonKey()
  final bool tags;

  /// Create a copy of UserEdited
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$UserEditedCopyWith<_UserEdited> get copyWith =>
      __$UserEditedCopyWithImpl<_UserEdited>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$UserEditedToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _UserEdited &&
            (identical(other.headline, headline) || other.headline == headline) &&
            (identical(other.tags, tags) || other.tags == tags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, headline, tags);
  }

  @override
  String toString() {
    return 'UserEdited(headline: $headline, tags: $tags)';
  }
}

/// @nodoc
abstract mixin class _$UserEditedCopyWith<$Res> implements $UserEditedCopyWith<$Res> {
  factory _$UserEditedCopyWith(_UserEdited value, $Res Function(_UserEdited) _then) =
      __$UserEditedCopyWithImpl;
  @override
  @useResult
  $Res call({bool headline, bool tags});
}

/// @nodoc
class __$UserEditedCopyWithImpl<$Res> implements _$UserEditedCopyWith<$Res> {
  __$UserEditedCopyWithImpl(this._self, this._then);

  final _UserEdited _self;
  final $Res Function(_UserEdited) _then;

  /// Create a copy of UserEdited
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? headline = null, Object? tags = null}) {
    return _then(
      _UserEdited(
        headline: null == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as bool,
        tags: null == tags
            ? _self.tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
mixin _$MemoryCard {
  String get id;
  @UtcDateTimeConverter()
  DateTime get createdAt;
  @UtcDateTimeConverter()
  DateTime get lastInteractedAt;
  bool get isPinned;
  List<RawInput> get rawInputs;
  List<Modality> get modalities;
  Digestion get digestion;
  String? get headline;
  String? get summary;
  List<TranscriptSegment>? get transcriptSegments;
  String? get ocrText;
  String? get visualDescription;
  StructuredTable? get structuredTable;
  VisualMetadata? get visualMetadata;
  List<LinkArchive>? get linkArchives;
  ContextStamp get contextStamp;
  MoodProfile? get moodProfile;
  List<String> get topicTags;
  List<Entity> get entities;
  Embedding? get embedding;

  /// Smart Expiry. `null` = permanent; such a card can never be deleted (GR-03).
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  DateTime? get expiresAt;
  @JsonKey(includeIfNull: true)
  String? get brainDumpParentId;
  AudioSlice? get audioSlice;
  UserEdited? get userEdited;

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MemoryCardCopyWith<MemoryCard> get copyWith =>
      _$MemoryCardCopyWithImpl<MemoryCard>(this as MemoryCard, _$identity);

  /// Serializes this MemoryCard to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MemoryCard;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MemoryCard &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt) &&
            (identical(other.lastInteractedAt, _this.lastInteractedAt) ||
                other.lastInteractedAt == _this.lastInteractedAt) &&
            (identical(other.isPinned, _this.isPinned) || other.isPinned == _this.isPinned) &&
            const DeepCollectionEquality().equals(other.rawInputs, _this.rawInputs) &&
            const DeepCollectionEquality().equals(other.modalities, _this.modalities) &&
            (identical(other.digestion, _this.digestion) || other.digestion == _this.digestion) &&
            (identical(other.headline, _this.headline) || other.headline == _this.headline) &&
            (identical(other.summary, _this.summary) || other.summary == _this.summary) &&
            const DeepCollectionEquality().equals(
              other.transcriptSegments,
              _this.transcriptSegments,
            ) &&
            (identical(other.ocrText, _this.ocrText) || other.ocrText == _this.ocrText) &&
            (identical(other.visualDescription, _this.visualDescription) ||
                other.visualDescription == _this.visualDescription) &&
            (identical(other.structuredTable, _this.structuredTable) ||
                other.structuredTable == _this.structuredTable) &&
            (identical(other.visualMetadata, _this.visualMetadata) ||
                other.visualMetadata == _this.visualMetadata) &&
            const DeepCollectionEquality().equals(other.linkArchives, _this.linkArchives) &&
            (identical(other.contextStamp, _this.contextStamp) ||
                other.contextStamp == _this.contextStamp) &&
            (identical(other.moodProfile, _this.moodProfile) ||
                other.moodProfile == _this.moodProfile) &&
            const DeepCollectionEquality().equals(other.topicTags, _this.topicTags) &&
            const DeepCollectionEquality().equals(other.entities, _this.entities) &&
            (identical(other.embedding, _this.embedding) || other.embedding == _this.embedding) &&
            (identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt) &&
            (identical(other.brainDumpParentId, _this.brainDumpParentId) ||
                other.brainDumpParentId == _this.brainDumpParentId) &&
            (identical(other.audioSlice, _this.audioSlice) ||
                other.audioSlice == _this.audioSlice) &&
            (identical(other.userEdited, _this.userEdited) ||
                other.userEdited == _this.userEdited));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MemoryCard;
    return Object.hashAll([
      runtimeType,
      _this.id,
      _this.createdAt,
      _this.lastInteractedAt,
      _this.isPinned,
      const DeepCollectionEquality().hash(_this.rawInputs),
      const DeepCollectionEquality().hash(_this.modalities),
      _this.digestion,
      _this.headline,
      _this.summary,
      const DeepCollectionEquality().hash(_this.transcriptSegments),
      _this.ocrText,
      _this.visualDescription,
      _this.structuredTable,
      _this.visualMetadata,
      const DeepCollectionEquality().hash(_this.linkArchives),
      _this.contextStamp,
      _this.moodProfile,
      const DeepCollectionEquality().hash(_this.topicTags),
      const DeepCollectionEquality().hash(_this.entities),
      _this.embedding,
      _this.expiresAt,
      _this.brainDumpParentId,
      _this.audioSlice,
      _this.userEdited,
    ]);
  }

  @override
  String toString() {
    final _this = this as MemoryCard;
    return 'MemoryCard(id: ${_this.id}, createdAt: ${_this.createdAt}, lastInteractedAt: ${_this.lastInteractedAt}, isPinned: ${_this.isPinned}, rawInputs: ${_this.rawInputs}, modalities: ${_this.modalities}, digestion: ${_this.digestion}, headline: ${_this.headline}, summary: ${_this.summary}, transcriptSegments: ${_this.transcriptSegments}, ocrText: ${_this.ocrText}, visualDescription: ${_this.visualDescription}, structuredTable: ${_this.structuredTable}, visualMetadata: ${_this.visualMetadata}, linkArchives: ${_this.linkArchives}, contextStamp: ${_this.contextStamp}, moodProfile: ${_this.moodProfile}, topicTags: ${_this.topicTags}, entities: ${_this.entities}, embedding: ${_this.embedding}, expiresAt: ${_this.expiresAt}, brainDumpParentId: ${_this.brainDumpParentId}, audioSlice: ${_this.audioSlice}, userEdited: ${_this.userEdited})';
  }
}

/// @nodoc
abstract mixin class $MemoryCardCopyWith<$Res> {
  factory $MemoryCardCopyWith(MemoryCard value, $Res Function(MemoryCard) _then) =
      _$MemoryCardCopyWithImpl;
  @useResult
  $Res call({
    String id,
    @UtcDateTimeConverter() DateTime createdAt,
    @UtcDateTimeConverter() DateTime lastInteractedAt,
    bool isPinned,
    List<RawInput> rawInputs,
    List<Modality> modalities,
    Digestion digestion,
    String? headline,
    String? summary,
    List<TranscriptSegment>? transcriptSegments,
    String? ocrText,
    String? visualDescription,
    StructuredTable? structuredTable,
    VisualMetadata? visualMetadata,
    List<LinkArchive>? linkArchives,
    ContextStamp contextStamp,
    MoodProfile? moodProfile,
    List<String> topicTags,
    List<Entity> entities,
    Embedding? embedding,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
    @JsonKey(includeIfNull: true) String? brainDumpParentId,
    AudioSlice? audioSlice,
    UserEdited? userEdited,
  });

  $DigestionCopyWith<$Res> get digestion;
  $StructuredTableCopyWith<$Res>? get structuredTable;
  $VisualMetadataCopyWith<$Res>? get visualMetadata;
  $ContextStampCopyWith<$Res> get contextStamp;
  $MoodProfileCopyWith<$Res>? get moodProfile;
  $EmbeddingCopyWith<$Res>? get embedding;
  $AudioSliceCopyWith<$Res>? get audioSlice;
  $UserEditedCopyWith<$Res>? get userEdited;
}

/// @nodoc
class _$MemoryCardCopyWithImpl<$Res> implements $MemoryCardCopyWith<$Res> {
  _$MemoryCardCopyWithImpl(this._self, this._then);

  final MemoryCard _self;
  final $Res Function(MemoryCard) _then;

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? createdAt = null,
    Object? lastInteractedAt = null,
    Object? isPinned = null,
    Object? rawInputs = null,
    Object? modalities = null,
    Object? digestion = null,
    Object? headline = freezed,
    Object? summary = freezed,
    Object? transcriptSegments = freezed,
    Object? ocrText = freezed,
    Object? visualDescription = freezed,
    Object? structuredTable = freezed,
    Object? visualMetadata = freezed,
    Object? linkArchives = freezed,
    Object? contextStamp = null,
    Object? moodProfile = freezed,
    Object? topicTags = null,
    Object? entities = null,
    Object? embedding = freezed,
    Object? expiresAt = freezed,
    Object? brainDumpParentId = freezed,
    Object? audioSlice = freezed,
    Object? userEdited = freezed,
  }) {
    return _then(
      MemoryCard(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        lastInteractedAt: null == lastInteractedAt
            ? _self.lastInteractedAt
            : lastInteractedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        isPinned: null == isPinned
            ? _self.isPinned
            : isPinned // ignore: cast_nullable_to_non_nullable
                  as bool,
        rawInputs: null == rawInputs
            ? _self.rawInputs
            : rawInputs // ignore: cast_nullable_to_non_nullable
                  as List<RawInput>,
        modalities: null == modalities
            ? _self.modalities
            : modalities // ignore: cast_nullable_to_non_nullable
                  as List<Modality>,
        digestion: null == digestion
            ? _self.digestion
            : digestion // ignore: cast_nullable_to_non_nullable
                  as Digestion,
        headline: freezed == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        transcriptSegments: freezed == transcriptSegments
            ? _self.transcriptSegments
            : transcriptSegments // ignore: cast_nullable_to_non_nullable
                  as List<TranscriptSegment>?,
        ocrText: freezed == ocrText
            ? _self.ocrText
            : ocrText // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualDescription: freezed == visualDescription
            ? _self.visualDescription
            : visualDescription // ignore: cast_nullable_to_non_nullable
                  as String?,
        structuredTable: freezed == structuredTable
            ? _self.structuredTable
            : structuredTable // ignore: cast_nullable_to_non_nullable
                  as StructuredTable?,
        visualMetadata: freezed == visualMetadata
            ? _self.visualMetadata
            : visualMetadata // ignore: cast_nullable_to_non_nullable
                  as VisualMetadata?,
        linkArchives: freezed == linkArchives
            ? _self.linkArchives
            : linkArchives // ignore: cast_nullable_to_non_nullable
                  as List<LinkArchive>?,
        contextStamp: null == contextStamp
            ? _self.contextStamp
            : contextStamp // ignore: cast_nullable_to_non_nullable
                  as ContextStamp,
        moodProfile: freezed == moodProfile
            ? _self.moodProfile
            : moodProfile // ignore: cast_nullable_to_non_nullable
                  as MoodProfile?,
        topicTags: null == topicTags
            ? _self.topicTags
            : topicTags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        entities: null == entities
            ? _self.entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>,
        embedding: freezed == embedding
            ? _self.embedding
            : embedding // ignore: cast_nullable_to_non_nullable
                  as Embedding?,
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        brainDumpParentId: freezed == brainDumpParentId
            ? _self.brainDumpParentId
            : brainDumpParentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        audioSlice: freezed == audioSlice
            ? _self.audioSlice
            : audioSlice // ignore: cast_nullable_to_non_nullable
                  as AudioSlice?,
        userEdited: freezed == userEdited
            ? _self.userEdited
            : userEdited // ignore: cast_nullable_to_non_nullable
                  as UserEdited?,
      ),
    );
  }

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DigestionCopyWith<$Res> get digestion {
    return $DigestionCopyWith<$Res>(_self.digestion, (value) {
      return _then(_self.copyWith(digestion: value));
    });
  }

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ContextStampCopyWith<$Res> get contextStamp {
    return $ContextStampCopyWith<$Res>(_self.contextStamp, (value) {
      return _then(_self.copyWith(contextStamp: value));
    });
  }

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AudioSliceCopyWith<$Res>? get audioSlice {
    if (_self.audioSlice == null) {
      return null;
    }

    return $AudioSliceCopyWith<$Res>(_self.audioSlice!, (value) {
      return _then(_self.copyWith(audioSlice: value));
    });
  }

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $UserEditedCopyWith<$Res>? get userEdited {
    if (_self.userEdited == null) {
      return null;
    }

    return $UserEditedCopyWith<$Res>(_self.userEdited!, (value) {
      return _then(_self.copyWith(userEdited: value));
    });
  }
}

/// Adds pattern-matching-related methods to [MemoryCard].
extension MemoryCardPatterns on MemoryCard {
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
    TResult Function(_MemoryCard value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MemoryCard() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_MemoryCard value) $default) {
    final _that = this;
    switch (_that) {
      case _MemoryCard():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MemoryCard value)? $default) {
    final _that = this;
    switch (_that) {
      case _MemoryCard() when $default != null:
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
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime lastInteractedAt,
      bool isPinned,
      List<RawInput> rawInputs,
      List<Modality> modalities,
      Digestion digestion,
      String? headline,
      String? summary,
      List<TranscriptSegment>? transcriptSegments,
      String? ocrText,
      String? visualDescription,
      StructuredTable? structuredTable,
      VisualMetadata? visualMetadata,
      List<LinkArchive>? linkArchives,
      ContextStamp contextStamp,
      MoodProfile? moodProfile,
      List<String> topicTags,
      List<Entity> entities,
      Embedding? embedding,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
      @JsonKey(includeIfNull: true) String? brainDumpParentId,
      AudioSlice? audioSlice,
      UserEdited? userEdited,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MemoryCard() when $default != null:
        return $default(
          _that.id,
          _that.createdAt,
          _that.lastInteractedAt,
          _that.isPinned,
          _that.rawInputs,
          _that.modalities,
          _that.digestion,
          _that.headline,
          _that.summary,
          _that.transcriptSegments,
          _that.ocrText,
          _that.visualDescription,
          _that.structuredTable,
          _that.visualMetadata,
          _that.linkArchives,
          _that.contextStamp,
          _that.moodProfile,
          _that.topicTags,
          _that.entities,
          _that.embedding,
          _that.expiresAt,
          _that.brainDumpParentId,
          _that.audioSlice,
          _that.userEdited,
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
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime lastInteractedAt,
      bool isPinned,
      List<RawInput> rawInputs,
      List<Modality> modalities,
      Digestion digestion,
      String? headline,
      String? summary,
      List<TranscriptSegment>? transcriptSegments,
      String? ocrText,
      String? visualDescription,
      StructuredTable? structuredTable,
      VisualMetadata? visualMetadata,
      List<LinkArchive>? linkArchives,
      ContextStamp contextStamp,
      MoodProfile? moodProfile,
      List<String> topicTags,
      List<Entity> entities,
      Embedding? embedding,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
      @JsonKey(includeIfNull: true) String? brainDumpParentId,
      AudioSlice? audioSlice,
      UserEdited? userEdited,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MemoryCard():
        return $default(
          _that.id,
          _that.createdAt,
          _that.lastInteractedAt,
          _that.isPinned,
          _that.rawInputs,
          _that.modalities,
          _that.digestion,
          _that.headline,
          _that.summary,
          _that.transcriptSegments,
          _that.ocrText,
          _that.visualDescription,
          _that.structuredTable,
          _that.visualMetadata,
          _that.linkArchives,
          _that.contextStamp,
          _that.moodProfile,
          _that.topicTags,
          _that.entities,
          _that.embedding,
          _that.expiresAt,
          _that.brainDumpParentId,
          _that.audioSlice,
          _that.userEdited,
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
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime lastInteractedAt,
      bool isPinned,
      List<RawInput> rawInputs,
      List<Modality> modalities,
      Digestion digestion,
      String? headline,
      String? summary,
      List<TranscriptSegment>? transcriptSegments,
      String? ocrText,
      String? visualDescription,
      StructuredTable? structuredTable,
      VisualMetadata? visualMetadata,
      List<LinkArchive>? linkArchives,
      ContextStamp contextStamp,
      MoodProfile? moodProfile,
      List<String> topicTags,
      List<Entity> entities,
      Embedding? embedding,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
      @JsonKey(includeIfNull: true) String? brainDumpParentId,
      AudioSlice? audioSlice,
      UserEdited? userEdited,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MemoryCard() when $default != null:
        return $default(
          _that.id,
          _that.createdAt,
          _that.lastInteractedAt,
          _that.isPinned,
          _that.rawInputs,
          _that.modalities,
          _that.digestion,
          _that.headline,
          _that.summary,
          _that.transcriptSegments,
          _that.ocrText,
          _that.visualDescription,
          _that.structuredTable,
          _that.visualMetadata,
          _that.linkArchives,
          _that.contextStamp,
          _that.moodProfile,
          _that.topicTags,
          _that.entities,
          _that.embedding,
          _that.expiresAt,
          _that.brainDumpParentId,
          _that.audioSlice,
          _that.userEdited,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MemoryCard implements MemoryCard {
  const _MemoryCard({
    required this.id,
    @UtcDateTimeConverter() required this.createdAt,
    @UtcDateTimeConverter() required this.lastInteractedAt,
    this.isPinned = false,
    required List<RawInput> rawInputs,
    required List<Modality> modalities,
    required this.digestion,
    this.headline,
    this.summary,
    List<TranscriptSegment>? transcriptSegments,
    this.ocrText,
    this.visualDescription,
    this.structuredTable,
    this.visualMetadata,
    List<LinkArchive>? linkArchives,
    required this.contextStamp,
    this.moodProfile,
    List<String> topicTags = const <String>[],
    List<Entity> entities = const <Entity>[],
    this.embedding,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) this.expiresAt,
    @JsonKey(includeIfNull: true) this.brainDumpParentId,
    this.audioSlice,
    this.userEdited,
  }) : _rawInputs = rawInputs,
       _modalities = modalities,
       _transcriptSegments = transcriptSegments,
       _linkArchives = linkArchives,
       _topicTags = topicTags,
       _entities = entities;
  factory _MemoryCard.fromJson(Map<String, dynamic> json) => _$MemoryCardFromJson(json);

  @override
  final String id;
  @override
  @UtcDateTimeConverter()
  final DateTime createdAt;
  @override
  @UtcDateTimeConverter()
  final DateTime lastInteractedAt;
  @override
  @JsonKey()
  final bool isPinned;
  final List<RawInput> _rawInputs;
  @override
  List<RawInput> get rawInputs {
    if (_rawInputs is EqualUnmodifiableListView) return _rawInputs;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_rawInputs);
  }

  final List<Modality> _modalities;
  @override
  List<Modality> get modalities {
    if (_modalities is EqualUnmodifiableListView) return _modalities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_modalities);
  }

  @override
  final Digestion digestion;
  @override
  final String? headline;
  @override
  final String? summary;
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
  final String? ocrText;
  @override
  final String? visualDescription;
  @override
  final StructuredTable? structuredTable;
  @override
  final VisualMetadata? visualMetadata;
  final List<LinkArchive>? _linkArchives;
  @override
  List<LinkArchive>? get linkArchives {
    final value = _linkArchives;
    if (value == null) return null;
    if (_linkArchives is EqualUnmodifiableListView) return _linkArchives;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  final ContextStamp contextStamp;
  @override
  final MoodProfile? moodProfile;
  final List<String> _topicTags;
  @override
  @JsonKey()
  List<String> get topicTags {
    if (_topicTags is EqualUnmodifiableListView) return _topicTags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_topicTags);
  }

  final List<Entity> _entities;
  @override
  @JsonKey()
  List<Entity> get entities {
    if (_entities is EqualUnmodifiableListView) return _entities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_entities);
  }

  @override
  final Embedding? embedding;

  /// Smart Expiry. `null` = permanent; such a card can never be deleted (GR-03).
  @override
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  final DateTime? expiresAt;
  @override
  @JsonKey(includeIfNull: true)
  final String? brainDumpParentId;
  @override
  final AudioSlice? audioSlice;
  @override
  final UserEdited? userEdited;

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MemoryCardCopyWith<_MemoryCard> get copyWith =>
      __$MemoryCardCopyWithImpl<_MemoryCard>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MemoryCardToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MemoryCard &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.createdAt, createdAt) || other.createdAt == createdAt) &&
            (identical(other.lastInteractedAt, lastInteractedAt) ||
                other.lastInteractedAt == lastInteractedAt) &&
            (identical(other.isPinned, isPinned) || other.isPinned == isPinned) &&
            const DeepCollectionEquality().equals(other.rawInputs, _rawInputs) &&
            const DeepCollectionEquality().equals(other.modalities, _modalities) &&
            (identical(other.digestion, digestion) || other.digestion == digestion) &&
            (identical(other.headline, headline) || other.headline == headline) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            const DeepCollectionEquality().equals(other.transcriptSegments, _transcriptSegments) &&
            (identical(other.ocrText, ocrText) || other.ocrText == ocrText) &&
            (identical(other.visualDescription, visualDescription) ||
                other.visualDescription == visualDescription) &&
            (identical(other.structuredTable, structuredTable) ||
                other.structuredTable == structuredTable) &&
            (identical(other.visualMetadata, visualMetadata) ||
                other.visualMetadata == visualMetadata) &&
            const DeepCollectionEquality().equals(other.linkArchives, _linkArchives) &&
            (identical(other.contextStamp, contextStamp) || other.contextStamp == contextStamp) &&
            (identical(other.moodProfile, moodProfile) || other.moodProfile == moodProfile) &&
            const DeepCollectionEquality().equals(other.topicTags, _topicTags) &&
            const DeepCollectionEquality().equals(other.entities, _entities) &&
            (identical(other.embedding, embedding) || other.embedding == embedding) &&
            (identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt) &&
            (identical(other.brainDumpParentId, brainDumpParentId) ||
                other.brainDumpParentId == brainDumpParentId) &&
            (identical(other.audioSlice, audioSlice) || other.audioSlice == audioSlice) &&
            (identical(other.userEdited, userEdited) || other.userEdited == userEdited));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      id,
      createdAt,
      lastInteractedAt,
      isPinned,
      const DeepCollectionEquality().hash(_rawInputs),
      const DeepCollectionEquality().hash(_modalities),
      digestion,
      headline,
      summary,
      const DeepCollectionEquality().hash(_transcriptSegments),
      ocrText,
      visualDescription,
      structuredTable,
      visualMetadata,
      const DeepCollectionEquality().hash(_linkArchives),
      contextStamp,
      moodProfile,
      const DeepCollectionEquality().hash(_topicTags),
      const DeepCollectionEquality().hash(_entities),
      embedding,
      expiresAt,
      brainDumpParentId,
      audioSlice,
      userEdited,
    ]);
  }

  @override
  String toString() {
    return 'MemoryCard(id: $id, createdAt: $createdAt, lastInteractedAt: $lastInteractedAt, isPinned: $isPinned, rawInputs: $rawInputs, modalities: $modalities, digestion: $digestion, headline: $headline, summary: $summary, transcriptSegments: $transcriptSegments, ocrText: $ocrText, visualDescription: $visualDescription, structuredTable: $structuredTable, visualMetadata: $visualMetadata, linkArchives: $linkArchives, contextStamp: $contextStamp, moodProfile: $moodProfile, topicTags: $topicTags, entities: $entities, embedding: $embedding, expiresAt: $expiresAt, brainDumpParentId: $brainDumpParentId, audioSlice: $audioSlice, userEdited: $userEdited)';
  }
}

/// @nodoc
abstract mixin class _$MemoryCardCopyWith<$Res> implements $MemoryCardCopyWith<$Res> {
  factory _$MemoryCardCopyWith(_MemoryCard value, $Res Function(_MemoryCard) _then) =
      __$MemoryCardCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    @UtcDateTimeConverter() DateTime createdAt,
    @UtcDateTimeConverter() DateTime lastInteractedAt,
    bool isPinned,
    List<RawInput> rawInputs,
    List<Modality> modalities,
    Digestion digestion,
    String? headline,
    String? summary,
    List<TranscriptSegment>? transcriptSegments,
    String? ocrText,
    String? visualDescription,
    StructuredTable? structuredTable,
    VisualMetadata? visualMetadata,
    List<LinkArchive>? linkArchives,
    ContextStamp contextStamp,
    MoodProfile? moodProfile,
    List<String> topicTags,
    List<Entity> entities,
    Embedding? embedding,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? expiresAt,
    @JsonKey(includeIfNull: true) String? brainDumpParentId,
    AudioSlice? audioSlice,
    UserEdited? userEdited,
  });

  @override
  $DigestionCopyWith<$Res> get digestion;
  @override
  $StructuredTableCopyWith<$Res>? get structuredTable;
  @override
  $VisualMetadataCopyWith<$Res>? get visualMetadata;
  @override
  $ContextStampCopyWith<$Res> get contextStamp;
  @override
  $MoodProfileCopyWith<$Res>? get moodProfile;
  @override
  $EmbeddingCopyWith<$Res>? get embedding;
  @override
  $AudioSliceCopyWith<$Res>? get audioSlice;
  @override
  $UserEditedCopyWith<$Res>? get userEdited;
}

/// @nodoc
class __$MemoryCardCopyWithImpl<$Res> implements _$MemoryCardCopyWith<$Res> {
  __$MemoryCardCopyWithImpl(this._self, this._then);

  final _MemoryCard _self;
  final $Res Function(_MemoryCard) _then;

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? createdAt = null,
    Object? lastInteractedAt = null,
    Object? isPinned = null,
    Object? rawInputs = null,
    Object? modalities = null,
    Object? digestion = null,
    Object? headline = freezed,
    Object? summary = freezed,
    Object? transcriptSegments = freezed,
    Object? ocrText = freezed,
    Object? visualDescription = freezed,
    Object? structuredTable = freezed,
    Object? visualMetadata = freezed,
    Object? linkArchives = freezed,
    Object? contextStamp = null,
    Object? moodProfile = freezed,
    Object? topicTags = null,
    Object? entities = null,
    Object? embedding = freezed,
    Object? expiresAt = freezed,
    Object? brainDumpParentId = freezed,
    Object? audioSlice = freezed,
    Object? userEdited = freezed,
  }) {
    return _then(
      _MemoryCard(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        lastInteractedAt: null == lastInteractedAt
            ? _self.lastInteractedAt
            : lastInteractedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        isPinned: null == isPinned
            ? _self.isPinned
            : isPinned // ignore: cast_nullable_to_non_nullable
                  as bool,
        rawInputs: null == rawInputs
            ? _self._rawInputs
            : rawInputs // ignore: cast_nullable_to_non_nullable
                  as List<RawInput>,
        modalities: null == modalities
            ? _self._modalities
            : modalities // ignore: cast_nullable_to_non_nullable
                  as List<Modality>,
        digestion: null == digestion
            ? _self.digestion
            : digestion // ignore: cast_nullable_to_non_nullable
                  as Digestion,
        headline: freezed == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        transcriptSegments: freezed == transcriptSegments
            ? _self._transcriptSegments
            : transcriptSegments // ignore: cast_nullable_to_non_nullable
                  as List<TranscriptSegment>?,
        ocrText: freezed == ocrText
            ? _self.ocrText
            : ocrText // ignore: cast_nullable_to_non_nullable
                  as String?,
        visualDescription: freezed == visualDescription
            ? _self.visualDescription
            : visualDescription // ignore: cast_nullable_to_non_nullable
                  as String?,
        structuredTable: freezed == structuredTable
            ? _self.structuredTable
            : structuredTable // ignore: cast_nullable_to_non_nullable
                  as StructuredTable?,
        visualMetadata: freezed == visualMetadata
            ? _self.visualMetadata
            : visualMetadata // ignore: cast_nullable_to_non_nullable
                  as VisualMetadata?,
        linkArchives: freezed == linkArchives
            ? _self._linkArchives
            : linkArchives // ignore: cast_nullable_to_non_nullable
                  as List<LinkArchive>?,
        contextStamp: null == contextStamp
            ? _self.contextStamp
            : contextStamp // ignore: cast_nullable_to_non_nullable
                  as ContextStamp,
        moodProfile: freezed == moodProfile
            ? _self.moodProfile
            : moodProfile // ignore: cast_nullable_to_non_nullable
                  as MoodProfile?,
        topicTags: null == topicTags
            ? _self._topicTags
            : topicTags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        entities: null == entities
            ? _self._entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>,
        embedding: freezed == embedding
            ? _self.embedding
            : embedding // ignore: cast_nullable_to_non_nullable
                  as Embedding?,
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        brainDumpParentId: freezed == brainDumpParentId
            ? _self.brainDumpParentId
            : brainDumpParentId // ignore: cast_nullable_to_non_nullable
                  as String?,
        audioSlice: freezed == audioSlice
            ? _self.audioSlice
            : audioSlice // ignore: cast_nullable_to_non_nullable
                  as AudioSlice?,
        userEdited: freezed == userEdited
            ? _self.userEdited
            : userEdited // ignore: cast_nullable_to_non_nullable
                  as UserEdited?,
      ),
    );
  }

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DigestionCopyWith<$Res> get digestion {
    return $DigestionCopyWith<$Res>(_self.digestion, (value) {
      return _then(_self.copyWith(digestion: value));
    });
  }

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ContextStampCopyWith<$Res> get contextStamp {
    return $ContextStampCopyWith<$Res>(_self.contextStamp, (value) {
      return _then(_self.copyWith(contextStamp: value));
    });
  }

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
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

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AudioSliceCopyWith<$Res>? get audioSlice {
    if (_self.audioSlice == null) {
      return null;
    }

    return $AudioSliceCopyWith<$Res>(_self.audioSlice!, (value) {
      return _then(_self.copyWith(audioSlice: value));
    });
  }

  /// Create a copy of MemoryCard
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $UserEditedCopyWith<$Res>? get userEdited {
    if (_self.userEdited == null) {
      return null;
    }

    return $UserEditedCopyWith<$Res>(_self.userEdited!, (value) {
      return _then(_self.copyWith(userEdited: value));
    });
  }
}
