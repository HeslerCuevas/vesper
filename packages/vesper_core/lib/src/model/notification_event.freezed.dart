// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationEvent {
  String get id;
  NotificationType get type;
  String get title;
  String get contextLine;
  String get sourceCardId;
  List<String>? get relatedCardIds;
  @UtcDateTimeConverter()
  DateTime get scheduledFor;
  bool get read;
  String? get dedupeKey;

  /// Create a copy of NotificationEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NotificationEventCopyWith<NotificationEvent> get copyWith =>
      _$NotificationEventCopyWithImpl<NotificationEvent>(this as NotificationEvent, _$identity);

  /// Serializes this NotificationEvent to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as NotificationEvent;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NotificationEvent &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.contextLine, _this.contextLine) ||
                other.contextLine == _this.contextLine) &&
            (identical(other.sourceCardId, _this.sourceCardId) ||
                other.sourceCardId == _this.sourceCardId) &&
            const DeepCollectionEquality().equals(other.relatedCardIds, _this.relatedCardIds) &&
            (identical(other.scheduledFor, _this.scheduledFor) ||
                other.scheduledFor == _this.scheduledFor) &&
            (identical(other.read, _this.read) || other.read == _this.read) &&
            (identical(other.dedupeKey, _this.dedupeKey) || other.dedupeKey == _this.dedupeKey));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as NotificationEvent;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.type,
      _this.title,
      _this.contextLine,
      _this.sourceCardId,
      const DeepCollectionEquality().hash(_this.relatedCardIds),
      _this.scheduledFor,
      _this.read,
      _this.dedupeKey,
    );
  }

  @override
  String toString() {
    final _this = this as NotificationEvent;
    return 'NotificationEvent(id: ${_this.id}, type: ${_this.type}, title: ${_this.title}, contextLine: ${_this.contextLine}, sourceCardId: ${_this.sourceCardId}, relatedCardIds: ${_this.relatedCardIds}, scheduledFor: ${_this.scheduledFor}, read: ${_this.read}, dedupeKey: ${_this.dedupeKey})';
  }
}

/// @nodoc
abstract mixin class $NotificationEventCopyWith<$Res> {
  factory $NotificationEventCopyWith(
    NotificationEvent value,
    $Res Function(NotificationEvent) _then,
  ) = _$NotificationEventCopyWithImpl;
  @useResult
  $Res call({
    String id,
    NotificationType type,
    String title,
    String contextLine,
    String sourceCardId,
    List<String>? relatedCardIds,
    @UtcDateTimeConverter() DateTime scheduledFor,
    bool read,
    String? dedupeKey,
  });
}

/// @nodoc
class _$NotificationEventCopyWithImpl<$Res> implements $NotificationEventCopyWith<$Res> {
  _$NotificationEventCopyWithImpl(this._self, this._then);

  final NotificationEvent _self;
  final $Res Function(NotificationEvent) _then;

  /// Create a copy of NotificationEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? title = null,
    Object? contextLine = null,
    Object? sourceCardId = null,
    Object? relatedCardIds = freezed,
    Object? scheduledFor = null,
    Object? read = null,
    Object? dedupeKey = freezed,
  }) {
    return _then(
      NotificationEvent(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as NotificationType,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        contextLine: null == contextLine
            ? _self.contextLine
            : contextLine // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        relatedCardIds: freezed == relatedCardIds
            ? _self.relatedCardIds
            : relatedCardIds // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        scheduledFor: null == scheduledFor
            ? _self.scheduledFor
            : scheduledFor // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        read: null == read
            ? _self.read
            : read // ignore: cast_nullable_to_non_nullable
                  as bool,
        dedupeKey: freezed == dedupeKey
            ? _self.dedupeKey
            : dedupeKey // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [NotificationEvent].
extension NotificationEventPatterns on NotificationEvent {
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
    TResult Function(_NotificationEvent value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_NotificationEvent value) $default) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent():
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
    TResult? Function(_NotificationEvent value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent() when $default != null:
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
      NotificationType type,
      String title,
      String contextLine,
      String sourceCardId,
      List<String>? relatedCardIds,
      @UtcDateTimeConverter() DateTime scheduledFor,
      bool read,
      String? dedupeKey,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent() when $default != null:
        return $default(
          _that.id,
          _that.type,
          _that.title,
          _that.contextLine,
          _that.sourceCardId,
          _that.relatedCardIds,
          _that.scheduledFor,
          _that.read,
          _that.dedupeKey,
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
      NotificationType type,
      String title,
      String contextLine,
      String sourceCardId,
      List<String>? relatedCardIds,
      @UtcDateTimeConverter() DateTime scheduledFor,
      bool read,
      String? dedupeKey,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent():
        return $default(
          _that.id,
          _that.type,
          _that.title,
          _that.contextLine,
          _that.sourceCardId,
          _that.relatedCardIds,
          _that.scheduledFor,
          _that.read,
          _that.dedupeKey,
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
      NotificationType type,
      String title,
      String contextLine,
      String sourceCardId,
      List<String>? relatedCardIds,
      @UtcDateTimeConverter() DateTime scheduledFor,
      bool read,
      String? dedupeKey,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NotificationEvent() when $default != null:
        return $default(
          _that.id,
          _that.type,
          _that.title,
          _that.contextLine,
          _that.sourceCardId,
          _that.relatedCardIds,
          _that.scheduledFor,
          _that.read,
          _that.dedupeKey,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _NotificationEvent implements NotificationEvent {
  const _NotificationEvent({
    required this.id,
    required this.type,
    required this.title,
    required this.contextLine,
    required this.sourceCardId,
    List<String>? relatedCardIds,
    @UtcDateTimeConverter() required this.scheduledFor,
    this.read = false,
    this.dedupeKey,
  }) : _relatedCardIds = relatedCardIds;
  factory _NotificationEvent.fromJson(Map<String, dynamic> json) =>
      _$NotificationEventFromJson(json);

  @override
  final String id;
  @override
  final NotificationType type;
  @override
  final String title;
  @override
  final String contextLine;
  @override
  final String sourceCardId;
  final List<String>? _relatedCardIds;
  @override
  List<String>? get relatedCardIds {
    final value = _relatedCardIds;
    if (value == null) return null;
    if (_relatedCardIds is EqualUnmodifiableListView) return _relatedCardIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  @override
  @UtcDateTimeConverter()
  final DateTime scheduledFor;
  @override
  @JsonKey()
  final bool read;
  @override
  final String? dedupeKey;

  /// Create a copy of NotificationEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$NotificationEventCopyWith<_NotificationEvent> get copyWith =>
      __$NotificationEventCopyWithImpl<_NotificationEvent>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$NotificationEventToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _NotificationEvent &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.contextLine, contextLine) || other.contextLine == contextLine) &&
            (identical(other.sourceCardId, sourceCardId) || other.sourceCardId == sourceCardId) &&
            const DeepCollectionEquality().equals(other.relatedCardIds, _relatedCardIds) &&
            (identical(other.scheduledFor, scheduledFor) || other.scheduledFor == scheduledFor) &&
            (identical(other.read, read) || other.read == read) &&
            (identical(other.dedupeKey, dedupeKey) || other.dedupeKey == dedupeKey));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      type,
      title,
      contextLine,
      sourceCardId,
      const DeepCollectionEquality().hash(_relatedCardIds),
      scheduledFor,
      read,
      dedupeKey,
    );
  }

  @override
  String toString() {
    return 'NotificationEvent(id: $id, type: $type, title: $title, contextLine: $contextLine, sourceCardId: $sourceCardId, relatedCardIds: $relatedCardIds, scheduledFor: $scheduledFor, read: $read, dedupeKey: $dedupeKey)';
  }
}

/// @nodoc
abstract mixin class _$NotificationEventCopyWith<$Res> implements $NotificationEventCopyWith<$Res> {
  factory _$NotificationEventCopyWith(
    _NotificationEvent value,
    $Res Function(_NotificationEvent) _then,
  ) = __$NotificationEventCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    NotificationType type,
    String title,
    String contextLine,
    String sourceCardId,
    List<String>? relatedCardIds,
    @UtcDateTimeConverter() DateTime scheduledFor,
    bool read,
    String? dedupeKey,
  });
}

/// @nodoc
class __$NotificationEventCopyWithImpl<$Res> implements _$NotificationEventCopyWith<$Res> {
  __$NotificationEventCopyWithImpl(this._self, this._then);

  final _NotificationEvent _self;
  final $Res Function(_NotificationEvent) _then;

  /// Create a copy of NotificationEvent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? title = null,
    Object? contextLine = null,
    Object? sourceCardId = null,
    Object? relatedCardIds = freezed,
    Object? scheduledFor = null,
    Object? read = null,
    Object? dedupeKey = freezed,
  }) {
    return _then(
      _NotificationEvent(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as NotificationType,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        contextLine: null == contextLine
            ? _self.contextLine
            : contextLine // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
        relatedCardIds: freezed == relatedCardIds
            ? _self._relatedCardIds
            : relatedCardIds // ignore: cast_nullable_to_non_nullable
                  as List<String>?,
        scheduledFor: null == scheduledFor
            ? _self.scheduledFor
            : scheduledFor // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        read: null == read
            ? _self.read
            : read // ignore: cast_nullable_to_non_nullable
                  as bool,
        dedupeKey: freezed == dedupeKey
            ? _self.dedupeKey
            : dedupeKey // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
