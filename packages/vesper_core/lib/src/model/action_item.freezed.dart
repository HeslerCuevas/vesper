// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'action_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MicroStep {
  String get id;
  String get title;
  int get estimatedMinutes;
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  DateTime? get scheduledSlot;
  bool get completed;

  /// Create a copy of MicroStep
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MicroStepCopyWith<MicroStep> get copyWith =>
      _$MicroStepCopyWithImpl<MicroStep>(this as MicroStep, _$identity);

  /// Serializes this MicroStep to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MicroStep;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MicroStep &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.estimatedMinutes, _this.estimatedMinutes) ||
                other.estimatedMinutes == _this.estimatedMinutes) &&
            (identical(other.scheduledSlot, _this.scheduledSlot) ||
                other.scheduledSlot == _this.scheduledSlot) &&
            (identical(other.completed, _this.completed) || other.completed == _this.completed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MicroStep;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.title,
      _this.estimatedMinutes,
      _this.scheduledSlot,
      _this.completed,
    );
  }

  @override
  String toString() {
    final _this = this as MicroStep;
    return 'MicroStep(id: ${_this.id}, title: ${_this.title}, estimatedMinutes: ${_this.estimatedMinutes}, scheduledSlot: ${_this.scheduledSlot}, completed: ${_this.completed})';
  }
}

/// @nodoc
abstract mixin class $MicroStepCopyWith<$Res> {
  factory $MicroStepCopyWith(MicroStep value, $Res Function(MicroStep) _then) =
      _$MicroStepCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String title,
    int estimatedMinutes,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
    bool completed,
  });
}

/// @nodoc
class _$MicroStepCopyWithImpl<$Res> implements $MicroStepCopyWith<$Res> {
  _$MicroStepCopyWithImpl(this._self, this._then);

  final MicroStep _self;
  final $Res Function(MicroStep) _then;

  /// Create a copy of MicroStep
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? estimatedMinutes = null,
    Object? scheduledSlot = freezed,
    Object? completed = null,
  }) {
    return _then(
      MicroStep(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        estimatedMinutes: null == estimatedMinutes
            ? _self.estimatedMinutes
            : estimatedMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        scheduledSlot: freezed == scheduledSlot
            ? _self.scheduledSlot
            : scheduledSlot // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        completed: null == completed
            ? _self.completed
            : completed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [MicroStep].
extension MicroStepPatterns on MicroStep {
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
    TResult Function(_MicroStep value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MicroStep() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_MicroStep value) $default) {
    final _that = this;
    switch (_that) {
      case _MicroStep():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MicroStep value)? $default) {
    final _that = this;
    switch (_that) {
      case _MicroStep() when $default != null:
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
      String title,
      int estimatedMinutes,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
      bool completed,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MicroStep() when $default != null:
        return $default(
          _that.id,
          _that.title,
          _that.estimatedMinutes,
          _that.scheduledSlot,
          _that.completed,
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
      String title,
      int estimatedMinutes,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
      bool completed,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MicroStep():
        return $default(
          _that.id,
          _that.title,
          _that.estimatedMinutes,
          _that.scheduledSlot,
          _that.completed,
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
      String title,
      int estimatedMinutes,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
      bool completed,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MicroStep() when $default != null:
        return $default(
          _that.id,
          _that.title,
          _that.estimatedMinutes,
          _that.scheduledSlot,
          _that.completed,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MicroStep implements MicroStep {
  const _MicroStep({
    required this.id,
    required this.title,
    this.estimatedMinutes = 10,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) this.scheduledSlot,
    this.completed = false,
  });
  factory _MicroStep.fromJson(Map<String, dynamic> json) => _$MicroStepFromJson(json);

  @override
  final String id;
  @override
  final String title;
  @override
  @JsonKey()
  final int estimatedMinutes;
  @override
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  final DateTime? scheduledSlot;
  @override
  @JsonKey()
  final bool completed;

  /// Create a copy of MicroStep
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MicroStepCopyWith<_MicroStep> get copyWith =>
      __$MicroStepCopyWithImpl<_MicroStep>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MicroStepToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MicroStep &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.estimatedMinutes, estimatedMinutes) ||
                other.estimatedMinutes == estimatedMinutes) &&
            (identical(other.scheduledSlot, scheduledSlot) ||
                other.scheduledSlot == scheduledSlot) &&
            (identical(other.completed, completed) || other.completed == completed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, id, title, estimatedMinutes, scheduledSlot, completed);
  }

  @override
  String toString() {
    return 'MicroStep(id: $id, title: $title, estimatedMinutes: $estimatedMinutes, scheduledSlot: $scheduledSlot, completed: $completed)';
  }
}

/// @nodoc
abstract mixin class _$MicroStepCopyWith<$Res> implements $MicroStepCopyWith<$Res> {
  factory _$MicroStepCopyWith(_MicroStep value, $Res Function(_MicroStep) _then) =
      __$MicroStepCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String title,
    int estimatedMinutes,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? scheduledSlot,
    bool completed,
  });
}

/// @nodoc
class __$MicroStepCopyWithImpl<$Res> implements _$MicroStepCopyWith<$Res> {
  __$MicroStepCopyWithImpl(this._self, this._then);

  final _MicroStep _self;
  final $Res Function(_MicroStep) _then;

  /// Create a copy of MicroStep
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? estimatedMinutes = null,
    Object? scheduledSlot = freezed,
    Object? completed = null,
  }) {
    return _then(
      _MicroStep(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        estimatedMinutes: null == estimatedMinutes
            ? _self.estimatedMinutes
            : estimatedMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        scheduledSlot: freezed == scheduledSlot
            ? _self.scheduledSlot
            : scheduledSlot // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        completed: null == completed
            ? _self.completed
            : completed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
mixin _$ActionItem {
  String get id;
  String get sourceCardId;
  String get title;
  String get contextSnippet;
  @UtcDateTimeConverter()
  @JsonKey(includeIfNull: true)
  DateTime? get dueDate;
  DueGranularity? get dueGranularity;
  ActionStatus get status;
  @UtcDateTimeConverter()
  DateTime? get snoozedUntil;
  @UtcDateTimeConverter()
  DateTime? get completedAt;
  bool get isGoal;
  List<MicroStep> get microSteps;
  ActionOrigin get origin;
  List<String> get appliedCommandIds;
  @UtcDateTimeConverter()
  DateTime get createdAt;
  @UtcDateTimeConverter()
  DateTime get updatedAt;

  /// Create a copy of ActionItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ActionItemCopyWith<ActionItem> get copyWith =>
      _$ActionItemCopyWithImpl<ActionItem>(this as ActionItem, _$identity);

  /// Serializes this ActionItem to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ActionItem;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ActionItem &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.sourceCardId, _this.sourceCardId) ||
                other.sourceCardId == _this.sourceCardId) &&
            (identical(other.title, _this.title) || other.title == _this.title) &&
            (identical(other.contextSnippet, _this.contextSnippet) ||
                other.contextSnippet == _this.contextSnippet) &&
            (identical(other.dueDate, _this.dueDate) || other.dueDate == _this.dueDate) &&
            (identical(other.dueGranularity, _this.dueGranularity) ||
                other.dueGranularity == _this.dueGranularity) &&
            (identical(other.status, _this.status) || other.status == _this.status) &&
            (identical(other.snoozedUntil, _this.snoozedUntil) ||
                other.snoozedUntil == _this.snoozedUntil) &&
            (identical(other.completedAt, _this.completedAt) ||
                other.completedAt == _this.completedAt) &&
            (identical(other.isGoal, _this.isGoal) || other.isGoal == _this.isGoal) &&
            const DeepCollectionEquality().equals(other.microSteps, _this.microSteps) &&
            (identical(other.origin, _this.origin) || other.origin == _this.origin) &&
            const DeepCollectionEquality().equals(
              other.appliedCommandIds,
              _this.appliedCommandIds,
            ) &&
            (identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt) &&
            (identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ActionItem;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.sourceCardId,
      _this.title,
      _this.contextSnippet,
      _this.dueDate,
      _this.dueGranularity,
      _this.status,
      _this.snoozedUntil,
      _this.completedAt,
      _this.isGoal,
      const DeepCollectionEquality().hash(_this.microSteps),
      _this.origin,
      const DeepCollectionEquality().hash(_this.appliedCommandIds),
      _this.createdAt,
      _this.updatedAt,
    );
  }

  @override
  String toString() {
    final _this = this as ActionItem;
    return 'ActionItem(id: ${_this.id}, sourceCardId: ${_this.sourceCardId}, title: ${_this.title}, contextSnippet: ${_this.contextSnippet}, dueDate: ${_this.dueDate}, dueGranularity: ${_this.dueGranularity}, status: ${_this.status}, snoozedUntil: ${_this.snoozedUntil}, completedAt: ${_this.completedAt}, isGoal: ${_this.isGoal}, microSteps: ${_this.microSteps}, origin: ${_this.origin}, appliedCommandIds: ${_this.appliedCommandIds}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
  }
}

/// @nodoc
abstract mixin class $ActionItemCopyWith<$Res> {
  factory $ActionItemCopyWith(ActionItem value, $Res Function(ActionItem) _then) =
      _$ActionItemCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String sourceCardId,
    String title,
    String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    ActionStatus status,
    @UtcDateTimeConverter() DateTime? snoozedUntil,
    @UtcDateTimeConverter() DateTime? completedAt,
    bool isGoal,
    List<MicroStep> microSteps,
    ActionOrigin origin,
    List<String> appliedCommandIds,
    @UtcDateTimeConverter() DateTime createdAt,
    @UtcDateTimeConverter() DateTime updatedAt,
  });
}

/// @nodoc
class _$ActionItemCopyWithImpl<$Res> implements $ActionItemCopyWith<$Res> {
  _$ActionItemCopyWithImpl(this._self, this._then);

  final ActionItem _self;
  final $Res Function(ActionItem) _then;

  /// Create a copy of ActionItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? sourceCardId = null,
    Object? title = null,
    Object? contextSnippet = null,
    Object? dueDate = freezed,
    Object? dueGranularity = freezed,
    Object? status = null,
    Object? snoozedUntil = freezed,
    Object? completedAt = freezed,
    Object? isGoal = null,
    Object? microSteps = null,
    Object? origin = null,
    Object? appliedCommandIds = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      ActionItem(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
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
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as ActionStatus,
        snoozedUntil: freezed == snoozedUntil
            ? _self.snoozedUntil
            : snoozedUntil // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        isGoal: null == isGoal
            ? _self.isGoal
            : isGoal // ignore: cast_nullable_to_non_nullable
                  as bool,
        microSteps: null == microSteps
            ? _self.microSteps
            : microSteps // ignore: cast_nullable_to_non_nullable
                  as List<MicroStep>,
        origin: null == origin
            ? _self.origin
            : origin // ignore: cast_nullable_to_non_nullable
                  as ActionOrigin,
        appliedCommandIds: null == appliedCommandIds
            ? _self.appliedCommandIds
            : appliedCommandIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        updatedAt: null == updatedAt
            ? _self.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ActionItem].
extension ActionItemPatterns on ActionItem {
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
    TResult Function(_ActionItem value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ActionItem() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ActionItem value) $default) {
    final _that = this;
    switch (_that) {
      case _ActionItem():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_ActionItem value)? $default) {
    final _that = this;
    switch (_that) {
      case _ActionItem() when $default != null:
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      ActionStatus status,
      @UtcDateTimeConverter() DateTime? snoozedUntil,
      @UtcDateTimeConverter() DateTime? completedAt,
      bool isGoal,
      List<MicroStep> microSteps,
      ActionOrigin origin,
      List<String> appliedCommandIds,
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime updatedAt,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ActionItem() when $default != null:
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.status,
          _that.snoozedUntil,
          _that.completedAt,
          _that.isGoal,
          _that.microSteps,
          _that.origin,
          _that.appliedCommandIds,
          _that.createdAt,
          _that.updatedAt,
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      ActionStatus status,
      @UtcDateTimeConverter() DateTime? snoozedUntil,
      @UtcDateTimeConverter() DateTime? completedAt,
      bool isGoal,
      List<MicroStep> microSteps,
      ActionOrigin origin,
      List<String> appliedCommandIds,
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime updatedAt,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ActionItem():
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.status,
          _that.snoozedUntil,
          _that.completedAt,
          _that.isGoal,
          _that.microSteps,
          _that.origin,
          _that.appliedCommandIds,
          _that.createdAt,
          _that.updatedAt,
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
      String title,
      String contextSnippet,
      @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
      DueGranularity? dueGranularity,
      ActionStatus status,
      @UtcDateTimeConverter() DateTime? snoozedUntil,
      @UtcDateTimeConverter() DateTime? completedAt,
      bool isGoal,
      List<MicroStep> microSteps,
      ActionOrigin origin,
      List<String> appliedCommandIds,
      @UtcDateTimeConverter() DateTime createdAt,
      @UtcDateTimeConverter() DateTime updatedAt,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ActionItem() when $default != null:
        return $default(
          _that.id,
          _that.sourceCardId,
          _that.title,
          _that.contextSnippet,
          _that.dueDate,
          _that.dueGranularity,
          _that.status,
          _that.snoozedUntil,
          _that.completedAt,
          _that.isGoal,
          _that.microSteps,
          _that.origin,
          _that.appliedCommandIds,
          _that.createdAt,
          _that.updatedAt,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ActionItem implements ActionItem {
  const _ActionItem({
    required this.id,
    required this.sourceCardId,
    required this.title,
    this.contextSnippet = '',
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) this.dueDate,
    this.dueGranularity,
    this.status = ActionStatus.open,
    @UtcDateTimeConverter() this.snoozedUntil,
    @UtcDateTimeConverter() this.completedAt,
    this.isGoal = false,
    List<MicroStep> microSteps = const <MicroStep>[],
    required this.origin,
    List<String> appliedCommandIds = const <String>[],
    @UtcDateTimeConverter() required this.createdAt,
    @UtcDateTimeConverter() required this.updatedAt,
  }) : _microSteps = microSteps,
       _appliedCommandIds = appliedCommandIds;
  factory _ActionItem.fromJson(Map<String, dynamic> json) => _$ActionItemFromJson(json);

  @override
  final String id;
  @override
  final String sourceCardId;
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
  @JsonKey()
  final ActionStatus status;
  @override
  @UtcDateTimeConverter()
  final DateTime? snoozedUntil;
  @override
  @UtcDateTimeConverter()
  final DateTime? completedAt;
  @override
  @JsonKey()
  final bool isGoal;
  final List<MicroStep> _microSteps;
  @override
  @JsonKey()
  List<MicroStep> get microSteps {
    if (_microSteps is EqualUnmodifiableListView) return _microSteps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_microSteps);
  }

  @override
  final ActionOrigin origin;
  final List<String> _appliedCommandIds;
  @override
  @JsonKey()
  List<String> get appliedCommandIds {
    if (_appliedCommandIds is EqualUnmodifiableListView) return _appliedCommandIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_appliedCommandIds);
  }

  @override
  @UtcDateTimeConverter()
  final DateTime createdAt;
  @override
  @UtcDateTimeConverter()
  final DateTime updatedAt;

  /// Create a copy of ActionItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ActionItemCopyWith<_ActionItem> get copyWith =>
      __$ActionItemCopyWithImpl<_ActionItem>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ActionItemToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ActionItem &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.sourceCardId, sourceCardId) || other.sourceCardId == sourceCardId) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.contextSnippet, contextSnippet) ||
                other.contextSnippet == contextSnippet) &&
            (identical(other.dueDate, dueDate) || other.dueDate == dueDate) &&
            (identical(other.dueGranularity, dueGranularity) ||
                other.dueGranularity == dueGranularity) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.snoozedUntil, snoozedUntil) || other.snoozedUntil == snoozedUntil) &&
            (identical(other.completedAt, completedAt) || other.completedAt == completedAt) &&
            (identical(other.isGoal, isGoal) || other.isGoal == isGoal) &&
            const DeepCollectionEquality().equals(other.microSteps, _microSteps) &&
            (identical(other.origin, origin) || other.origin == origin) &&
            const DeepCollectionEquality().equals(other.appliedCommandIds, _appliedCommandIds) &&
            (identical(other.createdAt, createdAt) || other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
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
      const DeepCollectionEquality().hash(_microSteps),
      origin,
      const DeepCollectionEquality().hash(_appliedCommandIds),
      createdAt,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'ActionItem(id: $id, sourceCardId: $sourceCardId, title: $title, contextSnippet: $contextSnippet, dueDate: $dueDate, dueGranularity: $dueGranularity, status: $status, snoozedUntil: $snoozedUntil, completedAt: $completedAt, isGoal: $isGoal, microSteps: $microSteps, origin: $origin, appliedCommandIds: $appliedCommandIds, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}

/// @nodoc
abstract mixin class _$ActionItemCopyWith<$Res> implements $ActionItemCopyWith<$Res> {
  factory _$ActionItemCopyWith(_ActionItem value, $Res Function(_ActionItem) _then) =
      __$ActionItemCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String sourceCardId,
    String title,
    String contextSnippet,
    @UtcDateTimeConverter() @JsonKey(includeIfNull: true) DateTime? dueDate,
    DueGranularity? dueGranularity,
    ActionStatus status,
    @UtcDateTimeConverter() DateTime? snoozedUntil,
    @UtcDateTimeConverter() DateTime? completedAt,
    bool isGoal,
    List<MicroStep> microSteps,
    ActionOrigin origin,
    List<String> appliedCommandIds,
    @UtcDateTimeConverter() DateTime createdAt,
    @UtcDateTimeConverter() DateTime updatedAt,
  });
}

/// @nodoc
class __$ActionItemCopyWithImpl<$Res> implements _$ActionItemCopyWith<$Res> {
  __$ActionItemCopyWithImpl(this._self, this._then);

  final _ActionItem _self;
  final $Res Function(_ActionItem) _then;

  /// Create a copy of ActionItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? sourceCardId = null,
    Object? title = null,
    Object? contextSnippet = null,
    Object? dueDate = freezed,
    Object? dueGranularity = freezed,
    Object? status = null,
    Object? snoozedUntil = freezed,
    Object? completedAt = freezed,
    Object? isGoal = null,
    Object? microSteps = null,
    Object? origin = null,
    Object? appliedCommandIds = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _ActionItem(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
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
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as ActionStatus,
        snoozedUntil: freezed == snoozedUntil
            ? _self.snoozedUntil
            : snoozedUntil // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        isGoal: null == isGoal
            ? _self.isGoal
            : isGoal // ignore: cast_nullable_to_non_nullable
                  as bool,
        microSteps: null == microSteps
            ? _self._microSteps
            : microSteps // ignore: cast_nullable_to_non_nullable
                  as List<MicroStep>,
        origin: null == origin
            ? _self.origin
            : origin // ignore: cast_nullable_to_non_nullable
                  as ActionOrigin,
        appliedCommandIds: null == appliedCommandIds
            ? _self._appliedCommandIds
            : appliedCommandIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        updatedAt: null == updatedAt
            ? _self.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}
