// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'common.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Entity {
  EntityType get type;
  String get name;
  String? get value;

  /// Create a copy of Entity
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EntityCopyWith<Entity> get copyWith => _$EntityCopyWithImpl<Entity>(this as Entity, _$identity);

  /// Serializes this Entity to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Entity;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Entity &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.value, _this.value) || other.value == _this.value));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Entity;
    return Object.hash(runtimeType, _this.type, _this.name, _this.value);
  }

  @override
  String toString() {
    final _this = this as Entity;
    return 'Entity(type: ${_this.type}, name: ${_this.name}, value: ${_this.value})';
  }
}

/// @nodoc
abstract mixin class $EntityCopyWith<$Res> {
  factory $EntityCopyWith(Entity value, $Res Function(Entity) _then) = _$EntityCopyWithImpl;
  @useResult
  $Res call({EntityType type, String name, String? value});
}

/// @nodoc
class _$EntityCopyWithImpl<$Res> implements $EntityCopyWith<$Res> {
  _$EntityCopyWithImpl(this._self, this._then);

  final Entity _self;
  final $Res Function(Entity) _then;

  /// Create a copy of Entity
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? type = null, Object? name = null, Object? value = freezed}) {
    return _then(
      Entity(
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as EntityType,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        value: freezed == value
            ? _self.value
            : value // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [Entity].
extension EntityPatterns on Entity {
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
    TResult Function(_Entity value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Entity() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_Entity value) $default) {
    final _that = this;
    switch (_that) {
      case _Entity():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_Entity value)? $default) {
    final _that = this;
    switch (_that) {
      case _Entity() when $default != null:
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
    TResult Function(EntityType type, String name, String? value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _Entity() when $default != null:
        return $default(_that.type, _that.name, _that.value);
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
    TResult Function(EntityType type, String name, String? value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Entity():
        return $default(_that.type, _that.name, _that.value);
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
    TResult? Function(EntityType type, String name, String? value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _Entity() when $default != null:
        return $default(_that.type, _that.name, _that.value);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _Entity implements Entity {
  const _Entity({required this.type, required this.name, this.value});
  factory _Entity.fromJson(Map<String, dynamic> json) => _$EntityFromJson(json);

  @override
  final EntityType type;
  @override
  final String name;
  @override
  final String? value;

  /// Create a copy of Entity
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EntityCopyWith<_Entity> get copyWith => __$EntityCopyWithImpl<_Entity>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$EntityToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Entity &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.value, value) || other.value == value));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, type, name, value);
  }

  @override
  String toString() {
    return 'Entity(type: $type, name: $name, value: $value)';
  }
}

/// @nodoc
abstract mixin class _$EntityCopyWith<$Res> implements $EntityCopyWith<$Res> {
  factory _$EntityCopyWith(_Entity value, $Res Function(_Entity) _then) = __$EntityCopyWithImpl;
  @override
  @useResult
  $Res call({EntityType type, String name, String? value});
}

/// @nodoc
class __$EntityCopyWithImpl<$Res> implements _$EntityCopyWith<$Res> {
  __$EntityCopyWithImpl(this._self, this._then);

  final _Entity _self;
  final $Res Function(_Entity) _then;

  /// Create a copy of Entity
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? type = null, Object? name = null, Object? value = freezed}) {
    return _then(
      _Entity(
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as EntityType,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        value: freezed == value
            ? _self.value
            : value // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
mixin _$ContextStamp {
  String? get locationName;
  WeatherCondition? get weatherCondition;
  double? get tempC;
  DayOfWeek get dayOfWeek;

  /// Local wall-clock time `HH:mm`, 24h.
  String get timeOfDay;
  int get utcOffsetMinutes;
  String? get timezone;

  /// Create a copy of ContextStamp
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ContextStampCopyWith<ContextStamp> get copyWith =>
      _$ContextStampCopyWithImpl<ContextStamp>(this as ContextStamp, _$identity);

  /// Serializes this ContextStamp to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as ContextStamp;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ContextStamp &&
            (identical(other.locationName, _this.locationName) ||
                other.locationName == _this.locationName) &&
            (identical(other.weatherCondition, _this.weatherCondition) ||
                other.weatherCondition == _this.weatherCondition) &&
            (identical(other.tempC, _this.tempC) || other.tempC == _this.tempC) &&
            (identical(other.dayOfWeek, _this.dayOfWeek) || other.dayOfWeek == _this.dayOfWeek) &&
            (identical(other.timeOfDay, _this.timeOfDay) || other.timeOfDay == _this.timeOfDay) &&
            (identical(other.utcOffsetMinutes, _this.utcOffsetMinutes) ||
                other.utcOffsetMinutes == _this.utcOffsetMinutes) &&
            (identical(other.timezone, _this.timezone) || other.timezone == _this.timezone));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ContextStamp;
    return Object.hash(
      runtimeType,
      _this.locationName,
      _this.weatherCondition,
      _this.tempC,
      _this.dayOfWeek,
      _this.timeOfDay,
      _this.utcOffsetMinutes,
      _this.timezone,
    );
  }

  @override
  String toString() {
    final _this = this as ContextStamp;
    return 'ContextStamp(locationName: ${_this.locationName}, weatherCondition: ${_this.weatherCondition}, tempC: ${_this.tempC}, dayOfWeek: ${_this.dayOfWeek}, timeOfDay: ${_this.timeOfDay}, utcOffsetMinutes: ${_this.utcOffsetMinutes}, timezone: ${_this.timezone})';
  }
}

/// @nodoc
abstract mixin class $ContextStampCopyWith<$Res> {
  factory $ContextStampCopyWith(ContextStamp value, $Res Function(ContextStamp) _then) =
      _$ContextStampCopyWithImpl;
  @useResult
  $Res call({
    String? locationName,
    WeatherCondition? weatherCondition,
    double? tempC,
    DayOfWeek dayOfWeek,
    String timeOfDay,
    int utcOffsetMinutes,
    String? timezone,
  });
}

/// @nodoc
class _$ContextStampCopyWithImpl<$Res> implements $ContextStampCopyWith<$Res> {
  _$ContextStampCopyWithImpl(this._self, this._then);

  final ContextStamp _self;
  final $Res Function(ContextStamp) _then;

  /// Create a copy of ContextStamp
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? locationName = freezed,
    Object? weatherCondition = freezed,
    Object? tempC = freezed,
    Object? dayOfWeek = null,
    Object? timeOfDay = null,
    Object? utcOffsetMinutes = null,
    Object? timezone = freezed,
  }) {
    return _then(
      ContextStamp(
        locationName: freezed == locationName
            ? _self.locationName
            : locationName // ignore: cast_nullable_to_non_nullable
                  as String?,
        weatherCondition: freezed == weatherCondition
            ? _self.weatherCondition
            : weatherCondition // ignore: cast_nullable_to_non_nullable
                  as WeatherCondition?,
        tempC: freezed == tempC
            ? _self.tempC
            : tempC // ignore: cast_nullable_to_non_nullable
                  as double?,
        dayOfWeek: null == dayOfWeek
            ? _self.dayOfWeek
            : dayOfWeek // ignore: cast_nullable_to_non_nullable
                  as DayOfWeek,
        timeOfDay: null == timeOfDay
            ? _self.timeOfDay
            : timeOfDay // ignore: cast_nullable_to_non_nullable
                  as String,
        utcOffsetMinutes: null == utcOffsetMinutes
            ? _self.utcOffsetMinutes
            : utcOffsetMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        timezone: freezed == timezone
            ? _self.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [ContextStamp].
extension ContextStampPatterns on ContextStamp {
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
    TResult Function(_ContextStamp value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ContextStamp() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_ContextStamp value) $default) {
    final _that = this;
    switch (_that) {
      case _ContextStamp():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_ContextStamp value)? $default) {
    final _that = this;
    switch (_that) {
      case _ContextStamp() when $default != null:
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
      String? locationName,
      WeatherCondition? weatherCondition,
      double? tempC,
      DayOfWeek dayOfWeek,
      String timeOfDay,
      int utcOffsetMinutes,
      String? timezone,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _ContextStamp() when $default != null:
        return $default(
          _that.locationName,
          _that.weatherCondition,
          _that.tempC,
          _that.dayOfWeek,
          _that.timeOfDay,
          _that.utcOffsetMinutes,
          _that.timezone,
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
      String? locationName,
      WeatherCondition? weatherCondition,
      double? tempC,
      DayOfWeek dayOfWeek,
      String timeOfDay,
      int utcOffsetMinutes,
      String? timezone,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ContextStamp():
        return $default(
          _that.locationName,
          _that.weatherCondition,
          _that.tempC,
          _that.dayOfWeek,
          _that.timeOfDay,
          _that.utcOffsetMinutes,
          _that.timezone,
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
      String? locationName,
      WeatherCondition? weatherCondition,
      double? tempC,
      DayOfWeek dayOfWeek,
      String timeOfDay,
      int utcOffsetMinutes,
      String? timezone,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _ContextStamp() when $default != null:
        return $default(
          _that.locationName,
          _that.weatherCondition,
          _that.tempC,
          _that.dayOfWeek,
          _that.timeOfDay,
          _that.utcOffsetMinutes,
          _that.timezone,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _ContextStamp implements ContextStamp {
  const _ContextStamp({
    this.locationName,
    this.weatherCondition,
    this.tempC,
    required this.dayOfWeek,
    required this.timeOfDay,
    required this.utcOffsetMinutes,
    this.timezone,
  });
  factory _ContextStamp.fromJson(Map<String, dynamic> json) => _$ContextStampFromJson(json);

  @override
  final String? locationName;
  @override
  final WeatherCondition? weatherCondition;
  @override
  final double? tempC;
  @override
  final DayOfWeek dayOfWeek;

  /// Local wall-clock time `HH:mm`, 24h.
  @override
  final String timeOfDay;
  @override
  final int utcOffsetMinutes;
  @override
  final String? timezone;

  /// Create a copy of ContextStamp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ContextStampCopyWith<_ContextStamp> get copyWith =>
      __$ContextStampCopyWithImpl<_ContextStamp>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$ContextStampToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ContextStamp &&
            (identical(other.locationName, locationName) || other.locationName == locationName) &&
            (identical(other.weatherCondition, weatherCondition) ||
                other.weatherCondition == weatherCondition) &&
            (identical(other.tempC, tempC) || other.tempC == tempC) &&
            (identical(other.dayOfWeek, dayOfWeek) || other.dayOfWeek == dayOfWeek) &&
            (identical(other.timeOfDay, timeOfDay) || other.timeOfDay == timeOfDay) &&
            (identical(other.utcOffsetMinutes, utcOffsetMinutes) ||
                other.utcOffsetMinutes == utcOffsetMinutes) &&
            (identical(other.timezone, timezone) || other.timezone == timezone));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      locationName,
      weatherCondition,
      tempC,
      dayOfWeek,
      timeOfDay,
      utcOffsetMinutes,
      timezone,
    );
  }

  @override
  String toString() {
    return 'ContextStamp(locationName: $locationName, weatherCondition: $weatherCondition, tempC: $tempC, dayOfWeek: $dayOfWeek, timeOfDay: $timeOfDay, utcOffsetMinutes: $utcOffsetMinutes, timezone: $timezone)';
  }
}

/// @nodoc
abstract mixin class _$ContextStampCopyWith<$Res> implements $ContextStampCopyWith<$Res> {
  factory _$ContextStampCopyWith(_ContextStamp value, $Res Function(_ContextStamp) _then) =
      __$ContextStampCopyWithImpl;
  @override
  @useResult
  $Res call({
    String? locationName,
    WeatherCondition? weatherCondition,
    double? tempC,
    DayOfWeek dayOfWeek,
    String timeOfDay,
    int utcOffsetMinutes,
    String? timezone,
  });
}

/// @nodoc
class __$ContextStampCopyWithImpl<$Res> implements _$ContextStampCopyWith<$Res> {
  __$ContextStampCopyWithImpl(this._self, this._then);

  final _ContextStamp _self;
  final $Res Function(_ContextStamp) _then;

  /// Create a copy of ContextStamp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? locationName = freezed,
    Object? weatherCondition = freezed,
    Object? tempC = freezed,
    Object? dayOfWeek = null,
    Object? timeOfDay = null,
    Object? utcOffsetMinutes = null,
    Object? timezone = freezed,
  }) {
    return _then(
      _ContextStamp(
        locationName: freezed == locationName
            ? _self.locationName
            : locationName // ignore: cast_nullable_to_non_nullable
                  as String?,
        weatherCondition: freezed == weatherCondition
            ? _self.weatherCondition
            : weatherCondition // ignore: cast_nullable_to_non_nullable
                  as WeatherCondition?,
        tempC: freezed == tempC
            ? _self.tempC
            : tempC // ignore: cast_nullable_to_non_nullable
                  as double?,
        dayOfWeek: null == dayOfWeek
            ? _self.dayOfWeek
            : dayOfWeek // ignore: cast_nullable_to_non_nullable
                  as DayOfWeek,
        timeOfDay: null == timeOfDay
            ? _self.timeOfDay
            : timeOfDay // ignore: cast_nullable_to_non_nullable
                  as String,
        utcOffsetMinutes: null == utcOffsetMinutes
            ? _self.utcOffsetMinutes
            : utcOffsetMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        timezone: freezed == timezone
            ? _self.timezone
            : timezone // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
mixin _$MoodProfile {
  Vibe get primaryVibe;
  List<Vibe> get tags;

  /// Create a copy of MoodProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $MoodProfileCopyWith<MoodProfile> get copyWith =>
      _$MoodProfileCopyWithImpl<MoodProfile>(this as MoodProfile, _$identity);

  /// Serializes this MoodProfile to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as MoodProfile;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is MoodProfile &&
            (identical(other.primaryVibe, _this.primaryVibe) ||
                other.primaryVibe == _this.primaryVibe) &&
            const DeepCollectionEquality().equals(other.tags, _this.tags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as MoodProfile;
    return Object.hash(
      runtimeType,
      _this.primaryVibe,
      const DeepCollectionEquality().hash(_this.tags),
    );
  }

  @override
  String toString() {
    final _this = this as MoodProfile;
    return 'MoodProfile(primaryVibe: ${_this.primaryVibe}, tags: ${_this.tags})';
  }
}

/// @nodoc
abstract mixin class $MoodProfileCopyWith<$Res> {
  factory $MoodProfileCopyWith(MoodProfile value, $Res Function(MoodProfile) _then) =
      _$MoodProfileCopyWithImpl;
  @useResult
  $Res call({Vibe primaryVibe, List<Vibe> tags});
}

/// @nodoc
class _$MoodProfileCopyWithImpl<$Res> implements $MoodProfileCopyWith<$Res> {
  _$MoodProfileCopyWithImpl(this._self, this._then);

  final MoodProfile _self;
  final $Res Function(MoodProfile) _then;

  /// Create a copy of MoodProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? primaryVibe = null, Object? tags = null}) {
    return _then(
      MoodProfile(
        primaryVibe: null == primaryVibe
            ? _self.primaryVibe
            : primaryVibe // ignore: cast_nullable_to_non_nullable
                  as Vibe,
        tags: null == tags
            ? _self.tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as List<Vibe>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [MoodProfile].
extension MoodProfilePatterns on MoodProfile {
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
    TResult Function(_MoodProfile value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MoodProfile() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_MoodProfile value) $default) {
    final _that = this;
    switch (_that) {
      case _MoodProfile():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_MoodProfile value)? $default) {
    final _that = this;
    switch (_that) {
      case _MoodProfile() when $default != null:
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
    TResult Function(Vibe primaryVibe, List<Vibe> tags)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _MoodProfile() when $default != null:
        return $default(_that.primaryVibe, _that.tags);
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
    TResult Function(Vibe primaryVibe, List<Vibe> tags) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MoodProfile():
        return $default(_that.primaryVibe, _that.tags);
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
    TResult? Function(Vibe primaryVibe, List<Vibe> tags)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _MoodProfile() when $default != null:
        return $default(_that.primaryVibe, _that.tags);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _MoodProfile implements MoodProfile {
  const _MoodProfile({required this.primaryVibe, List<Vibe> tags = const <Vibe>[]}) : _tags = tags;
  factory _MoodProfile.fromJson(Map<String, dynamic> json) => _$MoodProfileFromJson(json);

  @override
  final Vibe primaryVibe;
  final List<Vibe> _tags;
  @override
  @JsonKey()
  List<Vibe> get tags {
    if (_tags is EqualUnmodifiableListView) return _tags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_tags);
  }

  /// Create a copy of MoodProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$MoodProfileCopyWith<_MoodProfile> get copyWith =>
      __$MoodProfileCopyWithImpl<_MoodProfile>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$MoodProfileToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _MoodProfile &&
            (identical(other.primaryVibe, primaryVibe) || other.primaryVibe == primaryVibe) &&
            const DeepCollectionEquality().equals(other.tags, _tags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, primaryVibe, const DeepCollectionEquality().hash(_tags));
  }

  @override
  String toString() {
    return 'MoodProfile(primaryVibe: $primaryVibe, tags: $tags)';
  }
}

/// @nodoc
abstract mixin class _$MoodProfileCopyWith<$Res> implements $MoodProfileCopyWith<$Res> {
  factory _$MoodProfileCopyWith(_MoodProfile value, $Res Function(_MoodProfile) _then) =
      __$MoodProfileCopyWithImpl;
  @override
  @useResult
  $Res call({Vibe primaryVibe, List<Vibe> tags});
}

/// @nodoc
class __$MoodProfileCopyWithImpl<$Res> implements _$MoodProfileCopyWith<$Res> {
  __$MoodProfileCopyWithImpl(this._self, this._then);

  final _MoodProfile _self;
  final $Res Function(_MoodProfile) _then;

  /// Create a copy of MoodProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? primaryVibe = null, Object? tags = null}) {
    return _then(
      _MoodProfile(
        primaryVibe: null == primaryVibe
            ? _self.primaryVibe
            : primaryVibe // ignore: cast_nullable_to_non_nullable
                  as Vibe,
        tags: null == tags
            ? _self._tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as List<Vibe>,
      ),
    );
  }
}

/// @nodoc
mixin _$VisualMetadata {
  List<String> get dominantColors;
  List<String> get hexPalette;
  List<double>? get paletteShares;
  List<String> get layoutTags;

  /// Create a copy of VisualMetadata
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $VisualMetadataCopyWith<VisualMetadata> get copyWith =>
      _$VisualMetadataCopyWithImpl<VisualMetadata>(this as VisualMetadata, _$identity);

  /// Serializes this VisualMetadata to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as VisualMetadata;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is VisualMetadata &&
            const DeepCollectionEquality().equals(other.dominantColors, _this.dominantColors) &&
            const DeepCollectionEquality().equals(other.hexPalette, _this.hexPalette) &&
            const DeepCollectionEquality().equals(other.paletteShares, _this.paletteShares) &&
            const DeepCollectionEquality().equals(other.layoutTags, _this.layoutTags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as VisualMetadata;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.dominantColors),
      const DeepCollectionEquality().hash(_this.hexPalette),
      const DeepCollectionEquality().hash(_this.paletteShares),
      const DeepCollectionEquality().hash(_this.layoutTags),
    );
  }

  @override
  String toString() {
    final _this = this as VisualMetadata;
    return 'VisualMetadata(dominantColors: ${_this.dominantColors}, hexPalette: ${_this.hexPalette}, paletteShares: ${_this.paletteShares}, layoutTags: ${_this.layoutTags})';
  }
}

/// @nodoc
abstract mixin class $VisualMetadataCopyWith<$Res> {
  factory $VisualMetadataCopyWith(VisualMetadata value, $Res Function(VisualMetadata) _then) =
      _$VisualMetadataCopyWithImpl;
  @useResult
  $Res call({
    List<String> dominantColors,
    List<String> hexPalette,
    List<double>? paletteShares,
    List<String> layoutTags,
  });
}

/// @nodoc
class _$VisualMetadataCopyWithImpl<$Res> implements $VisualMetadataCopyWith<$Res> {
  _$VisualMetadataCopyWithImpl(this._self, this._then);

  final VisualMetadata _self;
  final $Res Function(VisualMetadata) _then;

  /// Create a copy of VisualMetadata
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? dominantColors = null,
    Object? hexPalette = null,
    Object? paletteShares = freezed,
    Object? layoutTags = null,
  }) {
    return _then(
      VisualMetadata(
        dominantColors: null == dominantColors
            ? _self.dominantColors
            : dominantColors // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        hexPalette: null == hexPalette
            ? _self.hexPalette
            : hexPalette // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        paletteShares: freezed == paletteShares
            ? _self.paletteShares
            : paletteShares // ignore: cast_nullable_to_non_nullable
                  as List<double>?,
        layoutTags: null == layoutTags
            ? _self.layoutTags
            : layoutTags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [VisualMetadata].
extension VisualMetadataPatterns on VisualMetadata {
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
    TResult Function(_VisualMetadata value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_VisualMetadata value) $default) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_VisualMetadata value)? $default) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata() when $default != null:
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
      List<String> dominantColors,
      List<String> hexPalette,
      List<double>? paletteShares,
      List<String> layoutTags,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata() when $default != null:
        return $default(
          _that.dominantColors,
          _that.hexPalette,
          _that.paletteShares,
          _that.layoutTags,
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
      List<String> dominantColors,
      List<String> hexPalette,
      List<double>? paletteShares,
      List<String> layoutTags,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata():
        return $default(
          _that.dominantColors,
          _that.hexPalette,
          _that.paletteShares,
          _that.layoutTags,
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
      List<String> dominantColors,
      List<String> hexPalette,
      List<double>? paletteShares,
      List<String> layoutTags,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _VisualMetadata() when $default != null:
        return $default(
          _that.dominantColors,
          _that.hexPalette,
          _that.paletteShares,
          _that.layoutTags,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _VisualMetadata implements VisualMetadata {
  const _VisualMetadata({
    List<String> dominantColors = const <String>[],
    List<String> hexPalette = const <String>[],
    List<double>? paletteShares,
    List<String> layoutTags = const <String>[],
  }) : _dominantColors = dominantColors,
       _hexPalette = hexPalette,
       _paletteShares = paletteShares,
       _layoutTags = layoutTags;
  factory _VisualMetadata.fromJson(Map<String, dynamic> json) => _$VisualMetadataFromJson(json);

  final List<String> _dominantColors;
  @override
  @JsonKey()
  List<String> get dominantColors {
    if (_dominantColors is EqualUnmodifiableListView) return _dominantColors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_dominantColors);
  }

  final List<String> _hexPalette;
  @override
  @JsonKey()
  List<String> get hexPalette {
    if (_hexPalette is EqualUnmodifiableListView) return _hexPalette;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_hexPalette);
  }

  final List<double>? _paletteShares;
  @override
  List<double>? get paletteShares {
    final value = _paletteShares;
    if (value == null) return null;
    if (_paletteShares is EqualUnmodifiableListView) return _paletteShares;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  final List<String> _layoutTags;
  @override
  @JsonKey()
  List<String> get layoutTags {
    if (_layoutTags is EqualUnmodifiableListView) return _layoutTags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_layoutTags);
  }

  /// Create a copy of VisualMetadata
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$VisualMetadataCopyWith<_VisualMetadata> get copyWith =>
      __$VisualMetadataCopyWithImpl<_VisualMetadata>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$VisualMetadataToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _VisualMetadata &&
            const DeepCollectionEquality().equals(other.dominantColors, _dominantColors) &&
            const DeepCollectionEquality().equals(other.hexPalette, _hexPalette) &&
            const DeepCollectionEquality().equals(other.paletteShares, _paletteShares) &&
            const DeepCollectionEquality().equals(other.layoutTags, _layoutTags));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_dominantColors),
      const DeepCollectionEquality().hash(_hexPalette),
      const DeepCollectionEquality().hash(_paletteShares),
      const DeepCollectionEquality().hash(_layoutTags),
    );
  }

  @override
  String toString() {
    return 'VisualMetadata(dominantColors: $dominantColors, hexPalette: $hexPalette, paletteShares: $paletteShares, layoutTags: $layoutTags)';
  }
}

/// @nodoc
abstract mixin class _$VisualMetadataCopyWith<$Res> implements $VisualMetadataCopyWith<$Res> {
  factory _$VisualMetadataCopyWith(_VisualMetadata value, $Res Function(_VisualMetadata) _then) =
      __$VisualMetadataCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<String> dominantColors,
    List<String> hexPalette,
    List<double>? paletteShares,
    List<String> layoutTags,
  });
}

/// @nodoc
class __$VisualMetadataCopyWithImpl<$Res> implements _$VisualMetadataCopyWith<$Res> {
  __$VisualMetadataCopyWithImpl(this._self, this._then);

  final _VisualMetadata _self;
  final $Res Function(_VisualMetadata) _then;

  /// Create a copy of VisualMetadata
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? dominantColors = null,
    Object? hexPalette = null,
    Object? paletteShares = freezed,
    Object? layoutTags = null,
  }) {
    return _then(
      _VisualMetadata(
        dominantColors: null == dominantColors
            ? _self._dominantColors
            : dominantColors // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        hexPalette: null == hexPalette
            ? _self._hexPalette
            : hexPalette // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        paletteShares: freezed == paletteShares
            ? _self._paletteShares
            : paletteShares // ignore: cast_nullable_to_non_nullable
                  as List<double>?,
        layoutTags: null == layoutTags
            ? _self._layoutTags
            : layoutTags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc
mixin _$TranscriptSegment {
  String get text;
  double get startSec;
  double get endSec;

  /// Create a copy of TranscriptSegment
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TranscriptSegmentCopyWith<TranscriptSegment> get copyWith =>
      _$TranscriptSegmentCopyWithImpl<TranscriptSegment>(this as TranscriptSegment, _$identity);

  /// Serializes this TranscriptSegment to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as TranscriptSegment;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TranscriptSegment &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            (identical(other.startSec, _this.startSec) || other.startSec == _this.startSec) &&
            (identical(other.endSec, _this.endSec) || other.endSec == _this.endSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as TranscriptSegment;
    return Object.hash(runtimeType, _this.text, _this.startSec, _this.endSec);
  }

  @override
  String toString() {
    final _this = this as TranscriptSegment;
    return 'TranscriptSegment(text: ${_this.text}, startSec: ${_this.startSec}, endSec: ${_this.endSec})';
  }
}

/// @nodoc
abstract mixin class $TranscriptSegmentCopyWith<$Res> {
  factory $TranscriptSegmentCopyWith(
    TranscriptSegment value,
    $Res Function(TranscriptSegment) _then,
  ) = _$TranscriptSegmentCopyWithImpl;
  @useResult
  $Res call({String text, double startSec, double endSec});
}

/// @nodoc
class _$TranscriptSegmentCopyWithImpl<$Res> implements $TranscriptSegmentCopyWith<$Res> {
  _$TranscriptSegmentCopyWithImpl(this._self, this._then);

  final TranscriptSegment _self;
  final $Res Function(TranscriptSegment) _then;

  /// Create a copy of TranscriptSegment
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? text = null, Object? startSec = null, Object? endSec = null}) {
    return _then(
      TranscriptSegment(
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        startSec: null == startSec
            ? _self.startSec
            : startSec // ignore: cast_nullable_to_non_nullable
                  as double,
        endSec: null == endSec
            ? _self.endSec
            : endSec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [TranscriptSegment].
extension TranscriptSegmentPatterns on TranscriptSegment {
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
    TResult Function(_TranscriptSegment value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_TranscriptSegment value) $default) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment():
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
    TResult? Function(_TranscriptSegment value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment() when $default != null:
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
    TResult Function(String text, double startSec, double endSec)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment() when $default != null:
        return $default(_that.text, _that.startSec, _that.endSec);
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
    TResult Function(String text, double startSec, double endSec) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment():
        return $default(_that.text, _that.startSec, _that.endSec);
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
    TResult? Function(String text, double startSec, double endSec)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _TranscriptSegment() when $default != null:
        return $default(_that.text, _that.startSec, _that.endSec);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _TranscriptSegment implements TranscriptSegment {
  const _TranscriptSegment({required this.text, required this.startSec, required this.endSec});
  factory _TranscriptSegment.fromJson(Map<String, dynamic> json) =>
      _$TranscriptSegmentFromJson(json);

  @override
  final String text;
  @override
  final double startSec;
  @override
  final double endSec;

  /// Create a copy of TranscriptSegment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TranscriptSegmentCopyWith<_TranscriptSegment> get copyWith =>
      __$TranscriptSegmentCopyWithImpl<_TranscriptSegment>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$TranscriptSegmentToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TranscriptSegment &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.startSec, startSec) || other.startSec == startSec) &&
            (identical(other.endSec, endSec) || other.endSec == endSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, text, startSec, endSec);
  }

  @override
  String toString() {
    return 'TranscriptSegment(text: $text, startSec: $startSec, endSec: $endSec)';
  }
}

/// @nodoc
abstract mixin class _$TranscriptSegmentCopyWith<$Res> implements $TranscriptSegmentCopyWith<$Res> {
  factory _$TranscriptSegmentCopyWith(
    _TranscriptSegment value,
    $Res Function(_TranscriptSegment) _then,
  ) = __$TranscriptSegmentCopyWithImpl;
  @override
  @useResult
  $Res call({String text, double startSec, double endSec});
}

/// @nodoc
class __$TranscriptSegmentCopyWithImpl<$Res> implements _$TranscriptSegmentCopyWith<$Res> {
  __$TranscriptSegmentCopyWithImpl(this._self, this._then);

  final _TranscriptSegment _self;
  final $Res Function(_TranscriptSegment) _then;

  /// Create a copy of TranscriptSegment
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? text = null, Object? startSec = null, Object? endSec = null}) {
    return _then(
      _TranscriptSegment(
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        startSec: null == startSec
            ? _self.startSec
            : startSec // ignore: cast_nullable_to_non_nullable
                  as double,
        endSec: null == endSec
            ? _self.endSec
            : endSec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
mixin _$StructuredTable {
  List<String> get headers;
  List<List<String>> get rows;

  /// Create a copy of StructuredTable
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $StructuredTableCopyWith<StructuredTable> get copyWith =>
      _$StructuredTableCopyWithImpl<StructuredTable>(this as StructuredTable, _$identity);

  /// Serializes this StructuredTable to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as StructuredTable;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is StructuredTable &&
            const DeepCollectionEquality().equals(other.headers, _this.headers) &&
            const DeepCollectionEquality().equals(other.rows, _this.rows));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as StructuredTable;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.headers),
      const DeepCollectionEquality().hash(_this.rows),
    );
  }

  @override
  String toString() {
    final _this = this as StructuredTable;
    return 'StructuredTable(headers: ${_this.headers}, rows: ${_this.rows})';
  }
}

/// @nodoc
abstract mixin class $StructuredTableCopyWith<$Res> {
  factory $StructuredTableCopyWith(StructuredTable value, $Res Function(StructuredTable) _then) =
      _$StructuredTableCopyWithImpl;
  @useResult
  $Res call({List<String> headers, List<List<String>> rows});
}

/// @nodoc
class _$StructuredTableCopyWithImpl<$Res> implements $StructuredTableCopyWith<$Res> {
  _$StructuredTableCopyWithImpl(this._self, this._then);

  final StructuredTable _self;
  final $Res Function(StructuredTable) _then;

  /// Create a copy of StructuredTable
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? headers = null, Object? rows = null}) {
    return _then(
      StructuredTable(
        headers: null == headers
            ? _self.headers
            : headers // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        rows: null == rows
            ? _self.rows
            : rows // ignore: cast_nullable_to_non_nullable
                  as List<List<String>>,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [StructuredTable].
extension StructuredTablePatterns on StructuredTable {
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
    TResult Function(_StructuredTable value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _StructuredTable() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_StructuredTable value) $default) {
    final _that = this;
    switch (_that) {
      case _StructuredTable():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_StructuredTable value)? $default) {
    final _that = this;
    switch (_that) {
      case _StructuredTable() when $default != null:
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
    TResult Function(List<String> headers, List<List<String>> rows)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _StructuredTable() when $default != null:
        return $default(_that.headers, _that.rows);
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
    TResult Function(List<String> headers, List<List<String>> rows) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StructuredTable():
        return $default(_that.headers, _that.rows);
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
    TResult? Function(List<String> headers, List<List<String>> rows)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _StructuredTable() when $default != null:
        return $default(_that.headers, _that.rows);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _StructuredTable implements StructuredTable {
  const _StructuredTable({required List<String> headers, required List<List<String>> rows})
    : _headers = headers,
      _rows = rows;
  factory _StructuredTable.fromJson(Map<String, dynamic> json) => _$StructuredTableFromJson(json);

  final List<String> _headers;
  @override
  List<String> get headers {
    if (_headers is EqualUnmodifiableListView) return _headers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_headers);
  }

  final List<List<String>> _rows;
  @override
  List<List<String>> get rows {
    if (_rows is EqualUnmodifiableListView) return _rows;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_rows);
  }

  /// Create a copy of StructuredTable
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$StructuredTableCopyWith<_StructuredTable> get copyWith =>
      __$StructuredTableCopyWithImpl<_StructuredTable>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$StructuredTableToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _StructuredTable &&
            const DeepCollectionEquality().equals(other.headers, _headers) &&
            const DeepCollectionEquality().equals(other.rows, _rows));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_headers),
      const DeepCollectionEquality().hash(_rows),
    );
  }

  @override
  String toString() {
    return 'StructuredTable(headers: $headers, rows: $rows)';
  }
}

/// @nodoc
abstract mixin class _$StructuredTableCopyWith<$Res> implements $StructuredTableCopyWith<$Res> {
  factory _$StructuredTableCopyWith(_StructuredTable value, $Res Function(_StructuredTable) _then) =
      __$StructuredTableCopyWithImpl;
  @override
  @useResult
  $Res call({List<String> headers, List<List<String>> rows});
}

/// @nodoc
class __$StructuredTableCopyWithImpl<$Res> implements _$StructuredTableCopyWith<$Res> {
  __$StructuredTableCopyWithImpl(this._self, this._then);

  final _StructuredTable _self;
  final $Res Function(_StructuredTable) _then;

  /// Create a copy of StructuredTable
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? headers = null, Object? rows = null}) {
    return _then(
      _StructuredTable(
        headers: null == headers
            ? _self._headers
            : headers // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        rows: null == rows
            ? _self._rows
            : rows // ignore: cast_nullable_to_non_nullable
                  as List<List<String>>,
      ),
    );
  }
}

/// @nodoc
mixin _$AudioSlice {
  double get startSec;
  double get endSec;

  /// Create a copy of AudioSlice
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AudioSliceCopyWith<AudioSlice> get copyWith =>
      _$AudioSliceCopyWithImpl<AudioSlice>(this as AudioSlice, _$identity);

  /// Serializes this AudioSlice to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as AudioSlice;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AudioSlice &&
            (identical(other.startSec, _this.startSec) || other.startSec == _this.startSec) &&
            (identical(other.endSec, _this.endSec) || other.endSec == _this.endSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as AudioSlice;
    return Object.hash(runtimeType, _this.startSec, _this.endSec);
  }

  @override
  String toString() {
    final _this = this as AudioSlice;
    return 'AudioSlice(startSec: ${_this.startSec}, endSec: ${_this.endSec})';
  }
}

/// @nodoc
abstract mixin class $AudioSliceCopyWith<$Res> {
  factory $AudioSliceCopyWith(AudioSlice value, $Res Function(AudioSlice) _then) =
      _$AudioSliceCopyWithImpl;
  @useResult
  $Res call({double startSec, double endSec});
}

/// @nodoc
class _$AudioSliceCopyWithImpl<$Res> implements $AudioSliceCopyWith<$Res> {
  _$AudioSliceCopyWithImpl(this._self, this._then);

  final AudioSlice _self;
  final $Res Function(AudioSlice) _then;

  /// Create a copy of AudioSlice
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? startSec = null, Object? endSec = null}) {
    return _then(
      AudioSlice(
        startSec: null == startSec
            ? _self.startSec
            : startSec // ignore: cast_nullable_to_non_nullable
                  as double,
        endSec: null == endSec
            ? _self.endSec
            : endSec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [AudioSlice].
extension AudioSlicePatterns on AudioSlice {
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
    TResult Function(_AudioSlice value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AudioSlice() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_AudioSlice value) $default) {
    final _that = this;
    switch (_that) {
      case _AudioSlice():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_AudioSlice value)? $default) {
    final _that = this;
    switch (_that) {
      case _AudioSlice() when $default != null:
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
    TResult Function(double startSec, double endSec)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _AudioSlice() when $default != null:
        return $default(_that.startSec, _that.endSec);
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
  TResult when<TResult extends Object?>(TResult Function(double startSec, double endSec) $default) {
    final _that = this;
    switch (_that) {
      case _AudioSlice():
        return $default(_that.startSec, _that.endSec);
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
    TResult? Function(double startSec, double endSec)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _AudioSlice() when $default != null:
        return $default(_that.startSec, _that.endSec);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _AudioSlice implements AudioSlice {
  const _AudioSlice({required this.startSec, required this.endSec});
  factory _AudioSlice.fromJson(Map<String, dynamic> json) => _$AudioSliceFromJson(json);

  @override
  final double startSec;
  @override
  final double endSec;

  /// Create a copy of AudioSlice
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AudioSliceCopyWith<_AudioSlice> get copyWith =>
      __$AudioSliceCopyWithImpl<_AudioSlice>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$AudioSliceToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AudioSlice &&
            (identical(other.startSec, startSec) || other.startSec == startSec) &&
            (identical(other.endSec, endSec) || other.endSec == endSec));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, startSec, endSec);
  }

  @override
  String toString() {
    return 'AudioSlice(startSec: $startSec, endSec: $endSec)';
  }
}

/// @nodoc
abstract mixin class _$AudioSliceCopyWith<$Res> implements $AudioSliceCopyWith<$Res> {
  factory _$AudioSliceCopyWith(_AudioSlice value, $Res Function(_AudioSlice) _then) =
      __$AudioSliceCopyWithImpl;
  @override
  @useResult
  $Res call({double startSec, double endSec});
}

/// @nodoc
class __$AudioSliceCopyWithImpl<$Res> implements _$AudioSliceCopyWith<$Res> {
  __$AudioSliceCopyWithImpl(this._self, this._then);

  final _AudioSlice _self;
  final $Res Function(_AudioSlice) _then;

  /// Create a copy of AudioSlice
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? startSec = null, Object? endSec = null}) {
    return _then(
      _AudioSlice(
        startSec: null == startSec
            ? _self.startSec
            : startSec // ignore: cast_nullable_to_non_nullable
                  as double,
        endSec: null == endSec
            ? _self.endSec
            : endSec // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc
mixin _$NeighborSummary {
  String get id;
  String get headline;
  String? get summary;
  @UtcDateTimeConverter()
  DateTime get createdAt;
  List<Entity>? get entities;

  /// Create a copy of NeighborSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NeighborSummaryCopyWith<NeighborSummary> get copyWith =>
      _$NeighborSummaryCopyWithImpl<NeighborSummary>(this as NeighborSummary, _$identity);

  /// Serializes this NeighborSummary to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as NeighborSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NeighborSummary &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.headline, _this.headline) || other.headline == _this.headline) &&
            (identical(other.summary, _this.summary) || other.summary == _this.summary) &&
            (identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt) &&
            const DeepCollectionEquality().equals(other.entities, _this.entities));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as NeighborSummary;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.headline,
      _this.summary,
      _this.createdAt,
      const DeepCollectionEquality().hash(_this.entities),
    );
  }

  @override
  String toString() {
    final _this = this as NeighborSummary;
    return 'NeighborSummary(id: ${_this.id}, headline: ${_this.headline}, summary: ${_this.summary}, createdAt: ${_this.createdAt}, entities: ${_this.entities})';
  }
}

/// @nodoc
abstract mixin class $NeighborSummaryCopyWith<$Res> {
  factory $NeighborSummaryCopyWith(NeighborSummary value, $Res Function(NeighborSummary) _then) =
      _$NeighborSummaryCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String headline,
    String? summary,
    @UtcDateTimeConverter() DateTime createdAt,
    List<Entity>? entities,
  });
}

/// @nodoc
class _$NeighborSummaryCopyWithImpl<$Res> implements $NeighborSummaryCopyWith<$Res> {
  _$NeighborSummaryCopyWithImpl(this._self, this._then);

  final NeighborSummary _self;
  final $Res Function(NeighborSummary) _then;

  /// Create a copy of NeighborSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? headline = null,
    Object? summary = freezed,
    Object? createdAt = null,
    Object? entities = freezed,
  }) {
    return _then(
      NeighborSummary(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        headline: null == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        entities: freezed == entities
            ? _self.entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>?,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [NeighborSummary].
extension NeighborSummaryPatterns on NeighborSummary {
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
    TResult Function(_NeighborSummary value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_NeighborSummary value) $default) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_NeighborSummary value)? $default) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary() when $default != null:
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
      String headline,
      String? summary,
      @UtcDateTimeConverter() DateTime createdAt,
      List<Entity>? entities,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary() when $default != null:
        return $default(_that.id, _that.headline, _that.summary, _that.createdAt, _that.entities);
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
      String headline,
      String? summary,
      @UtcDateTimeConverter() DateTime createdAt,
      List<Entity>? entities,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary():
        return $default(_that.id, _that.headline, _that.summary, _that.createdAt, _that.entities);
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
      String headline,
      String? summary,
      @UtcDateTimeConverter() DateTime createdAt,
      List<Entity>? entities,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _NeighborSummary() when $default != null:
        return $default(_that.id, _that.headline, _that.summary, _that.createdAt, _that.entities);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _NeighborSummary implements NeighborSummary {
  const _NeighborSummary({
    required this.id,
    required this.headline,
    this.summary,
    @UtcDateTimeConverter() required this.createdAt,
    List<Entity>? entities,
  }) : _entities = entities;
  factory _NeighborSummary.fromJson(Map<String, dynamic> json) => _$NeighborSummaryFromJson(json);

  @override
  final String id;
  @override
  final String headline;
  @override
  final String? summary;
  @override
  @UtcDateTimeConverter()
  final DateTime createdAt;
  final List<Entity>? _entities;
  @override
  List<Entity>? get entities {
    final value = _entities;
    if (value == null) return null;
    if (_entities is EqualUnmodifiableListView) return _entities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(value);
  }

  /// Create a copy of NeighborSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$NeighborSummaryCopyWith<_NeighborSummary> get copyWith =>
      __$NeighborSummaryCopyWithImpl<_NeighborSummary>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$NeighborSummaryToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _NeighborSummary &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.headline, headline) || other.headline == headline) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            (identical(other.createdAt, createdAt) || other.createdAt == createdAt) &&
            const DeepCollectionEquality().equals(other.entities, _entities));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      headline,
      summary,
      createdAt,
      const DeepCollectionEquality().hash(_entities),
    );
  }

  @override
  String toString() {
    return 'NeighborSummary(id: $id, headline: $headline, summary: $summary, createdAt: $createdAt, entities: $entities)';
  }
}

/// @nodoc
abstract mixin class _$NeighborSummaryCopyWith<$Res> implements $NeighborSummaryCopyWith<$Res> {
  factory _$NeighborSummaryCopyWith(_NeighborSummary value, $Res Function(_NeighborSummary) _then) =
      __$NeighborSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String headline,
    String? summary,
    @UtcDateTimeConverter() DateTime createdAt,
    List<Entity>? entities,
  });
}

/// @nodoc
class __$NeighborSummaryCopyWithImpl<$Res> implements _$NeighborSummaryCopyWith<$Res> {
  __$NeighborSummaryCopyWithImpl(this._self, this._then);

  final _NeighborSummary _self;
  final $Res Function(_NeighborSummary) _then;

  /// Create a copy of NeighborSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? headline = null,
    Object? summary = freezed,
    Object? createdAt = null,
    Object? entities = freezed,
  }) {
    return _then(
      _NeighborSummary(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        headline: null == headline
            ? _self.headline
            : headline // ignore: cast_nullable_to_non_nullable
                  as String,
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        entities: freezed == entities
            ? _self._entities
            : entities // ignore: cast_nullable_to_non_nullable
                  as List<Entity>?,
      ),
    );
  }
}
