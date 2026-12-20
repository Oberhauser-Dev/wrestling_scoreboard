// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'athlete_bout_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AthleteBoutState {

 int? get id; Membership get membership; int? get classificationPoints;/// Activity time is only running, when bout time is running.
 Duration? get activityTime; Duration? get injuryTime; bool get isInjuryTimeRunning; Duration? get bleedingInjuryTime; bool get isBleedingInjuryTimeRunning;
/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AthleteBoutStateCopyWith<AthleteBoutState> get copyWith => _$AthleteBoutStateCopyWithImpl<AthleteBoutState>(this as AthleteBoutState, _$identity);

  /// Serializes this AthleteBoutState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AthleteBoutState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AthleteBoutState&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.membership, _this.membership) || other.membership == _this.membership)&&(identical(other.classificationPoints, _this.classificationPoints) || other.classificationPoints == _this.classificationPoints)&&(identical(other.activityTime, _this.activityTime) || other.activityTime == _this.activityTime)&&(identical(other.injuryTime, _this.injuryTime) || other.injuryTime == _this.injuryTime)&&(identical(other.isInjuryTimeRunning, _this.isInjuryTimeRunning) || other.isInjuryTimeRunning == _this.isInjuryTimeRunning)&&(identical(other.bleedingInjuryTime, _this.bleedingInjuryTime) || other.bleedingInjuryTime == _this.bleedingInjuryTime)&&(identical(other.isBleedingInjuryTimeRunning, _this.isBleedingInjuryTimeRunning) || other.isBleedingInjuryTimeRunning == _this.isBleedingInjuryTimeRunning));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AthleteBoutState;
  return Object.hash(runtimeType,_this.id,_this.membership,_this.classificationPoints,_this.activityTime,_this.injuryTime,_this.isInjuryTimeRunning,_this.bleedingInjuryTime,_this.isBleedingInjuryTimeRunning);
}

@override
String toString() {
  final _this = this as AthleteBoutState;
  return 'AthleteBoutState(id: ${_this.id}, membership: ${_this.membership}, classificationPoints: ${_this.classificationPoints}, activityTime: ${_this.activityTime}, injuryTime: ${_this.injuryTime}, isInjuryTimeRunning: ${_this.isInjuryTimeRunning}, bleedingInjuryTime: ${_this.bleedingInjuryTime}, isBleedingInjuryTimeRunning: ${_this.isBleedingInjuryTimeRunning})';
}


}

/// @nodoc
abstract mixin class $AthleteBoutStateCopyWith<$Res>  {
  factory $AthleteBoutStateCopyWith(AthleteBoutState value, $Res Function(AthleteBoutState) _then) = _$AthleteBoutStateCopyWithImpl;
@useResult
$Res call({
 int? id, Membership membership, int? classificationPoints, Duration? activityTime, Duration? injuryTime, bool isInjuryTimeRunning, Duration? bleedingInjuryTime, bool isBleedingInjuryTimeRunning
});


$MembershipCopyWith<$Res> get membership;

}
/// @nodoc
class _$AthleteBoutStateCopyWithImpl<$Res>
    implements $AthleteBoutStateCopyWith<$Res> {
  _$AthleteBoutStateCopyWithImpl(this._self, this._then);

  final AthleteBoutState _self;
  final $Res Function(AthleteBoutState) _then;

/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? membership = null,Object? classificationPoints = freezed,Object? activityTime = freezed,Object? injuryTime = freezed,Object? isInjuryTimeRunning = null,Object? bleedingInjuryTime = freezed,Object? isBleedingInjuryTimeRunning = null,}) {
  return _then(AthleteBoutState(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as Membership,classificationPoints: freezed == classificationPoints ? _self.classificationPoints : classificationPoints // ignore: cast_nullable_to_non_nullable
as int?,activityTime: freezed == activityTime ? _self.activityTime : activityTime // ignore: cast_nullable_to_non_nullable
as Duration?,injuryTime: freezed == injuryTime ? _self.injuryTime : injuryTime // ignore: cast_nullable_to_non_nullable
as Duration?,isInjuryTimeRunning: null == isInjuryTimeRunning ? _self.isInjuryTimeRunning : isInjuryTimeRunning // ignore: cast_nullable_to_non_nullable
as bool,bleedingInjuryTime: freezed == bleedingInjuryTime ? _self.bleedingInjuryTime : bleedingInjuryTime // ignore: cast_nullable_to_non_nullable
as Duration?,isBleedingInjuryTimeRunning: null == isBleedingInjuryTimeRunning ? _self.isBleedingInjuryTimeRunning : isBleedingInjuryTimeRunning // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MembershipCopyWith<$Res> get membership {
  
  return $MembershipCopyWith<$Res>(_self.membership, (value) {
    return _then(_self.copyWith(membership: value));
  });
}
}


/// Adds pattern-matching-related methods to [AthleteBoutState].
extension AthleteBoutStatePatterns on AthleteBoutState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AthleteBoutState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AthleteBoutState() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AthleteBoutState value)  $default,){
final _that = this;
switch (_that) {
case _AthleteBoutState():
return $default(_that);case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AthleteBoutState value)?  $default,){
final _that = this;
switch (_that) {
case _AthleteBoutState() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  Membership membership,  int? classificationPoints,  Duration? activityTime,  Duration? injuryTime,  bool isInjuryTimeRunning,  Duration? bleedingInjuryTime,  bool isBleedingInjuryTimeRunning)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AthleteBoutState() when $default != null:
return $default(_that.id,_that.membership,_that.classificationPoints,_that.activityTime,_that.injuryTime,_that.isInjuryTimeRunning,_that.bleedingInjuryTime,_that.isBleedingInjuryTimeRunning);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  Membership membership,  int? classificationPoints,  Duration? activityTime,  Duration? injuryTime,  bool isInjuryTimeRunning,  Duration? bleedingInjuryTime,  bool isBleedingInjuryTimeRunning)  $default,) {final _that = this;
switch (_that) {
case _AthleteBoutState():
return $default(_that.id,_that.membership,_that.classificationPoints,_that.activityTime,_that.injuryTime,_that.isInjuryTimeRunning,_that.bleedingInjuryTime,_that.isBleedingInjuryTimeRunning);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  Membership membership,  int? classificationPoints,  Duration? activityTime,  Duration? injuryTime,  bool isInjuryTimeRunning,  Duration? bleedingInjuryTime,  bool isBleedingInjuryTimeRunning)?  $default,) {final _that = this;
switch (_that) {
case _AthleteBoutState() when $default != null:
return $default(_that.id,_that.membership,_that.classificationPoints,_that.activityTime,_that.injuryTime,_that.isInjuryTimeRunning,_that.bleedingInjuryTime,_that.isBleedingInjuryTimeRunning);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AthleteBoutState extends AthleteBoutState {
  const _AthleteBoutState({this.id, required this.membership, this.classificationPoints, this.activityTime, this.injuryTime, this.isInjuryTimeRunning = false, this.bleedingInjuryTime, this.isBleedingInjuryTimeRunning = false}): super._();
  factory _AthleteBoutState.fromJson(Map<String, dynamic> json) => _$AthleteBoutStateFromJson(json);

@override final  int? id;
@override final  Membership membership;
@override final  int? classificationPoints;
/// Activity time is only running, when bout time is running.
@override final  Duration? activityTime;
@override final  Duration? injuryTime;
@override@JsonKey() final  bool isInjuryTimeRunning;
@override final  Duration? bleedingInjuryTime;
@override@JsonKey() final  bool isBleedingInjuryTimeRunning;

/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AthleteBoutStateCopyWith<_AthleteBoutState> get copyWith => __$AthleteBoutStateCopyWithImpl<_AthleteBoutState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AthleteBoutStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AthleteBoutState&&(identical(other.id, id) || other.id == id)&&(identical(other.membership, membership) || other.membership == membership)&&(identical(other.classificationPoints, classificationPoints) || other.classificationPoints == classificationPoints)&&(identical(other.activityTime, activityTime) || other.activityTime == activityTime)&&(identical(other.injuryTime, injuryTime) || other.injuryTime == injuryTime)&&(identical(other.isInjuryTimeRunning, isInjuryTimeRunning) || other.isInjuryTimeRunning == isInjuryTimeRunning)&&(identical(other.bleedingInjuryTime, bleedingInjuryTime) || other.bleedingInjuryTime == bleedingInjuryTime)&&(identical(other.isBleedingInjuryTimeRunning, isBleedingInjuryTimeRunning) || other.isBleedingInjuryTimeRunning == isBleedingInjuryTimeRunning));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,membership,classificationPoints,activityTime,injuryTime,isInjuryTimeRunning,bleedingInjuryTime,isBleedingInjuryTimeRunning);
}

@override
String toString() {
    return 'AthleteBoutState(id: $id, membership: $membership, classificationPoints: $classificationPoints, activityTime: $activityTime, injuryTime: $injuryTime, isInjuryTimeRunning: $isInjuryTimeRunning, bleedingInjuryTime: $bleedingInjuryTime, isBleedingInjuryTimeRunning: $isBleedingInjuryTimeRunning)';
}


}

/// @nodoc
abstract mixin class _$AthleteBoutStateCopyWith<$Res> implements $AthleteBoutStateCopyWith<$Res> {
  factory _$AthleteBoutStateCopyWith(_AthleteBoutState value, $Res Function(_AthleteBoutState) _then) = __$AthleteBoutStateCopyWithImpl;
@override @useResult
$Res call({
 int? id, Membership membership, int? classificationPoints, Duration? activityTime, Duration? injuryTime, bool isInjuryTimeRunning, Duration? bleedingInjuryTime, bool isBleedingInjuryTimeRunning
});


@override $MembershipCopyWith<$Res> get membership;

}
/// @nodoc
class __$AthleteBoutStateCopyWithImpl<$Res>
    implements _$AthleteBoutStateCopyWith<$Res> {
  __$AthleteBoutStateCopyWithImpl(this._self, this._then);

  final _AthleteBoutState _self;
  final $Res Function(_AthleteBoutState) _then;

/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? membership = null,Object? classificationPoints = freezed,Object? activityTime = freezed,Object? injuryTime = freezed,Object? isInjuryTimeRunning = null,Object? bleedingInjuryTime = freezed,Object? isBleedingInjuryTimeRunning = null,}) {
  return _then(_AthleteBoutState(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as Membership,classificationPoints: freezed == classificationPoints ? _self.classificationPoints : classificationPoints // ignore: cast_nullable_to_non_nullable
as int?,activityTime: freezed == activityTime ? _self.activityTime : activityTime // ignore: cast_nullable_to_non_nullable
as Duration?,injuryTime: freezed == injuryTime ? _self.injuryTime : injuryTime // ignore: cast_nullable_to_non_nullable
as Duration?,isInjuryTimeRunning: null == isInjuryTimeRunning ? _self.isInjuryTimeRunning : isInjuryTimeRunning // ignore: cast_nullable_to_non_nullable
as bool,bleedingInjuryTime: freezed == bleedingInjuryTime ? _self.bleedingInjuryTime : bleedingInjuryTime // ignore: cast_nullable_to_non_nullable
as Duration?,isBleedingInjuryTimeRunning: null == isBleedingInjuryTimeRunning ? _self.isBleedingInjuryTimeRunning : isBleedingInjuryTimeRunning // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of AthleteBoutState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MembershipCopyWith<$Res> get membership {
  
  return $MembershipCopyWith<$Res>(_self.membership, (value) {
    return _then(_self.copyWith(membership: value));
  });
}
}

// dart format on
