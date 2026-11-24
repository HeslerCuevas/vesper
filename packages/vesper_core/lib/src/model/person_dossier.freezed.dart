// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'person_dossier.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DossierTrait {
  String get text;
  String get sourceCardId;

  /// Create a copy of DossierTrait
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DossierTraitCopyWith<DossierTrait> get copyWith =>
      _$DossierTraitCopyWithImpl<DossierTrait>(this as DossierTrait, _$identity);

  /// Serializes this DossierTrait to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as DossierTrait;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DossierTrait &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            (identical(other.sourceCardId, _this.sourceCardId) ||
                other.sourceCardId == _this.sourceCardId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DossierTrait;
    return Object.hash(runtimeType, _this.text, _this.sourceCardId);
  }

  @override
  String toString() {
    final _this = this as DossierTrait;
    return 'DossierTrait(text: ${_this.text}, sourceCardId: ${_this.sourceCardId})';
  }
}

/// @nodoc
abstract mixin class $DossierTraitCopyWith<$Res> {
  factory $DossierTraitCopyWith(DossierTrait value, $Res Function(DossierTrait) _then) =
      _$DossierTraitCopyWithImpl;
  @useResult
  $Res call({String text, String sourceCardId});
}

/// @nodoc
class _$DossierTraitCopyWithImpl<$Res> implements $DossierTraitCopyWith<$Res> {
  _$DossierTraitCopyWithImpl(this._self, this._then);

  final DossierTrait _self;
  final $Res Function(DossierTrait) _then;

  /// Create a copy of DossierTrait
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? text = null, Object? sourceCardId = null}) {
    return _then(
      DossierTrait(
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [DossierTrait].
extension DossierTraitPatterns on DossierTrait {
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
    TResult Function(_DossierTrait value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DossierTrait() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_DossierTrait value) $default) {
    final _that = this;
    switch (_that) {
      case _DossierTrait():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_DossierTrait value)? $default) {
    final _that = this;
    switch (_that) {
      case _DossierTrait() when $default != null:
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
    TResult Function(String text, String sourceCardId)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _DossierTrait() when $default != null:
        return $default(_that.text, _that.sourceCardId);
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
    TResult Function(String text, String sourceCardId) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DossierTrait():
        return $default(_that.text, _that.sourceCardId);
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
    TResult? Function(String text, String sourceCardId)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _DossierTrait() when $default != null:
        return $default(_that.text, _that.sourceCardId);
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _DossierTrait implements DossierTrait {
  const _DossierTrait({required this.text, required this.sourceCardId});
  factory _DossierTrait.fromJson(Map<String, dynamic> json) => _$DossierTraitFromJson(json);

  @override
  final String text;
  @override
  final String sourceCardId;

  /// Create a copy of DossierTrait
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DossierTraitCopyWith<_DossierTrait> get copyWith =>
      __$DossierTraitCopyWithImpl<_DossierTrait>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$DossierTraitToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DossierTrait &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.sourceCardId, sourceCardId) || other.sourceCardId == sourceCardId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, text, sourceCardId);
  }

  @override
  String toString() {
    return 'DossierTrait(text: $text, sourceCardId: $sourceCardId)';
  }
}

/// @nodoc
abstract mixin class _$DossierTraitCopyWith<$Res> implements $DossierTraitCopyWith<$Res> {
  factory _$DossierTraitCopyWith(_DossierTrait value, $Res Function(_DossierTrait) _then) =
      __$DossierTraitCopyWithImpl;
  @override
  @useResult
  $Res call({String text, String sourceCardId});
}

/// @nodoc
class __$DossierTraitCopyWithImpl<$Res> implements _$DossierTraitCopyWith<$Res> {
  __$DossierTraitCopyWithImpl(this._self, this._then);

  final _DossierTrait _self;
  final $Res Function(_DossierTrait) _then;

  /// Create a copy of DossierTrait
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? text = null, Object? sourceCardId = null}) {
    return _then(
      _DossierTrait(
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        sourceCardId: null == sourceCardId
            ? _self.sourceCardId
            : sourceCardId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$PersonDossier {
  String get id;
  String get name;
  List<String> get aliases;
  List<DossierTrait> get aggregatedTraits;
  List<String> get mentionedInCardIds;
  List<String> get openActionItemIds;
  @UtcDateTimeConverter()
  DateTime get lastUpdatedAt;

  /// Create a copy of PersonDossier
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PersonDossierCopyWith<PersonDossier> get copyWith =>
      _$PersonDossierCopyWithImpl<PersonDossier>(this as PersonDossier, _$identity);

  /// Serializes this PersonDossier to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as PersonDossier;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PersonDossier &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            const DeepCollectionEquality().equals(other.aliases, _this.aliases) &&
            const DeepCollectionEquality().equals(other.aggregatedTraits, _this.aggregatedTraits) &&
            const DeepCollectionEquality().equals(
              other.mentionedInCardIds,
              _this.mentionedInCardIds,
            ) &&
            const DeepCollectionEquality().equals(
              other.openActionItemIds,
              _this.openActionItemIds,
            ) &&
            (identical(other.lastUpdatedAt, _this.lastUpdatedAt) ||
                other.lastUpdatedAt == _this.lastUpdatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as PersonDossier;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.name,
      const DeepCollectionEquality().hash(_this.aliases),
      const DeepCollectionEquality().hash(_this.aggregatedTraits),
      const DeepCollectionEquality().hash(_this.mentionedInCardIds),
      const DeepCollectionEquality().hash(_this.openActionItemIds),
      _this.lastUpdatedAt,
    );
  }

  @override
  String toString() {
    final _this = this as PersonDossier;
    return 'PersonDossier(id: ${_this.id}, name: ${_this.name}, aliases: ${_this.aliases}, aggregatedTraits: ${_this.aggregatedTraits}, mentionedInCardIds: ${_this.mentionedInCardIds}, openActionItemIds: ${_this.openActionItemIds}, lastUpdatedAt: ${_this.lastUpdatedAt})';
  }
}

/// @nodoc
abstract mixin class $PersonDossierCopyWith<$Res> {
  factory $PersonDossierCopyWith(PersonDossier value, $Res Function(PersonDossier) _then) =
      _$PersonDossierCopyWithImpl;
  @useResult
  $Res call({
    String id,
    String name,
    List<String> aliases,
    List<DossierTrait> aggregatedTraits,
    List<String> mentionedInCardIds,
    List<String> openActionItemIds,
    @UtcDateTimeConverter() DateTime lastUpdatedAt,
  });
}

/// @nodoc
class _$PersonDossierCopyWithImpl<$Res> implements $PersonDossierCopyWith<$Res> {
  _$PersonDossierCopyWithImpl(this._self, this._then);

  final PersonDossier _self;
  final $Res Function(PersonDossier) _then;

  /// Create a copy of PersonDossier
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = null,
    Object? aggregatedTraits = null,
    Object? mentionedInCardIds = null,
    Object? openActionItemIds = null,
    Object? lastUpdatedAt = null,
  }) {
    return _then(
      PersonDossier(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        aliases: null == aliases
            ? _self.aliases
            : aliases // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        aggregatedTraits: null == aggregatedTraits
            ? _self.aggregatedTraits
            : aggregatedTraits // ignore: cast_nullable_to_non_nullable
                  as List<DossierTrait>,
        mentionedInCardIds: null == mentionedInCardIds
            ? _self.mentionedInCardIds
            : mentionedInCardIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        openActionItemIds: null == openActionItemIds
            ? _self.openActionItemIds
            : openActionItemIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        lastUpdatedAt: null == lastUpdatedAt
            ? _self.lastUpdatedAt
            : lastUpdatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// Adds pattern-matching-related methods to [PersonDossier].
extension PersonDossierPatterns on PersonDossier {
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
    TResult Function(_PersonDossier value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _PersonDossier() when $default != null:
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
  TResult map<TResult extends Object?>(TResult Function(_PersonDossier value) $default) {
    final _that = this;
    switch (_that) {
      case _PersonDossier():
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
  TResult? mapOrNull<TResult extends Object?>(TResult? Function(_PersonDossier value)? $default) {
    final _that = this;
    switch (_that) {
      case _PersonDossier() when $default != null:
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
      String name,
      List<String> aliases,
      List<DossierTrait> aggregatedTraits,
      List<String> mentionedInCardIds,
      List<String> openActionItemIds,
      @UtcDateTimeConverter() DateTime lastUpdatedAt,
    )?
    $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _PersonDossier() when $default != null:
        return $default(
          _that.id,
          _that.name,
          _that.aliases,
          _that.aggregatedTraits,
          _that.mentionedInCardIds,
          _that.openActionItemIds,
          _that.lastUpdatedAt,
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
      String name,
      List<String> aliases,
      List<DossierTrait> aggregatedTraits,
      List<String> mentionedInCardIds,
      List<String> openActionItemIds,
      @UtcDateTimeConverter() DateTime lastUpdatedAt,
    )
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _PersonDossier():
        return $default(
          _that.id,
          _that.name,
          _that.aliases,
          _that.aggregatedTraits,
          _that.mentionedInCardIds,
          _that.openActionItemIds,
          _that.lastUpdatedAt,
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
      String name,
      List<String> aliases,
      List<DossierTrait> aggregatedTraits,
      List<String> mentionedInCardIds,
      List<String> openActionItemIds,
      @UtcDateTimeConverter() DateTime lastUpdatedAt,
    )?
    $default,
  ) {
    final _that = this;
    switch (_that) {
      case _PersonDossier() when $default != null:
        return $default(
          _that.id,
          _that.name,
          _that.aliases,
          _that.aggregatedTraits,
          _that.mentionedInCardIds,
          _that.openActionItemIds,
          _that.lastUpdatedAt,
        );
      case _:
        return null;
    }
  }
}

/// @nodoc
@JsonSerializable()
class _PersonDossier implements PersonDossier {
  const _PersonDossier({
    required this.id,
    required this.name,
    List<String> aliases = const <String>[],
    List<DossierTrait> aggregatedTraits = const <DossierTrait>[],
    required List<String> mentionedInCardIds,
    List<String> openActionItemIds = const <String>[],
    @UtcDateTimeConverter() required this.lastUpdatedAt,
  }) : _aliases = aliases,
       _aggregatedTraits = aggregatedTraits,
       _mentionedInCardIds = mentionedInCardIds,
       _openActionItemIds = openActionItemIds;
  factory _PersonDossier.fromJson(Map<String, dynamic> json) => _$PersonDossierFromJson(json);

  @override
  final String id;
  @override
  final String name;
  final List<String> _aliases;
  @override
  @JsonKey()
  List<String> get aliases {
    if (_aliases is EqualUnmodifiableListView) return _aliases;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_aliases);
  }

  final List<DossierTrait> _aggregatedTraits;
  @override
  @JsonKey()
  List<DossierTrait> get aggregatedTraits {
    if (_aggregatedTraits is EqualUnmodifiableListView) return _aggregatedTraits;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_aggregatedTraits);
  }

  final List<String> _mentionedInCardIds;
  @override
  List<String> get mentionedInCardIds {
    if (_mentionedInCardIds is EqualUnmodifiableListView) return _mentionedInCardIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_mentionedInCardIds);
  }

  final List<String> _openActionItemIds;
  @override
  @JsonKey()
  List<String> get openActionItemIds {
    if (_openActionItemIds is EqualUnmodifiableListView) return _openActionItemIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_openActionItemIds);
  }

  @override
  @UtcDateTimeConverter()
  final DateTime lastUpdatedAt;

  /// Create a copy of PersonDossier
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PersonDossierCopyWith<_PersonDossier> get copyWith =>
      __$PersonDossierCopyWithImpl<_PersonDossier>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PersonDossierToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PersonDossier &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other.aliases, _aliases) &&
            const DeepCollectionEquality().equals(other.aggregatedTraits, _aggregatedTraits) &&
            const DeepCollectionEquality().equals(other.mentionedInCardIds, _mentionedInCardIds) &&
            const DeepCollectionEquality().equals(other.openActionItemIds, _openActionItemIds) &&
            (identical(other.lastUpdatedAt, lastUpdatedAt) ||
                other.lastUpdatedAt == lastUpdatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      name,
      const DeepCollectionEquality().hash(_aliases),
      const DeepCollectionEquality().hash(_aggregatedTraits),
      const DeepCollectionEquality().hash(_mentionedInCardIds),
      const DeepCollectionEquality().hash(_openActionItemIds),
      lastUpdatedAt,
    );
  }

  @override
  String toString() {
    return 'PersonDossier(id: $id, name: $name, aliases: $aliases, aggregatedTraits: $aggregatedTraits, mentionedInCardIds: $mentionedInCardIds, openActionItemIds: $openActionItemIds, lastUpdatedAt: $lastUpdatedAt)';
  }
}

/// @nodoc
abstract mixin class _$PersonDossierCopyWith<$Res> implements $PersonDossierCopyWith<$Res> {
  factory _$PersonDossierCopyWith(_PersonDossier value, $Res Function(_PersonDossier) _then) =
      __$PersonDossierCopyWithImpl;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    List<String> aliases,
    List<DossierTrait> aggregatedTraits,
    List<String> mentionedInCardIds,
    List<String> openActionItemIds,
    @UtcDateTimeConverter() DateTime lastUpdatedAt,
  });
}

/// @nodoc
class __$PersonDossierCopyWithImpl<$Res> implements _$PersonDossierCopyWith<$Res> {
  __$PersonDossierCopyWithImpl(this._self, this._then);

  final _PersonDossier _self;
  final $Res Function(_PersonDossier) _then;

  /// Create a copy of PersonDossier
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? aliases = null,
    Object? aggregatedTraits = null,
    Object? mentionedInCardIds = null,
    Object? openActionItemIds = null,
    Object? lastUpdatedAt = null,
  }) {
    return _then(
      _PersonDossier(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        aliases: null == aliases
            ? _self._aliases
            : aliases // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        aggregatedTraits: null == aggregatedTraits
            ? _self._aggregatedTraits
            : aggregatedTraits // ignore: cast_nullable_to_non_nullable
                  as List<DossierTrait>,
        mentionedInCardIds: null == mentionedInCardIds
            ? _self._mentionedInCardIds
            : mentionedInCardIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        openActionItemIds: null == openActionItemIds
            ? _self._openActionItemIds
            : openActionItemIds // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        lastUpdatedAt: null == lastUpdatedAt
            ? _self.lastUpdatedAt
            : lastUpdatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}
