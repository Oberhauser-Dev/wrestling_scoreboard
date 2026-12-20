// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Bout {

 int? get id; String? get orgSyncId; Organization? get organization; AthleteBoutState? get r; AthleteBoutState? get b; BoutRole? get winnerRole; BoutResult? get result; Duration get duration; bool get isRunning; String? get comment;
/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoutCopyWith<Bout> get copyWith => _$BoutCopyWithImpl<Bout>(this as Bout, _$identity);

  /// Serializes this Bout to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Bout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Bout&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.orgSyncId, _this.orgSyncId) || other.orgSyncId == _this.orgSyncId)&&(identical(other.organization, _this.organization) || other.organization == _this.organization)&&(identical(other.r, _this.r) || other.r == _this.r)&&(identical(other.b, _this.b) || other.b == _this.b)&&(identical(other.winnerRole, _this.winnerRole) || other.winnerRole == _this.winnerRole)&&(identical(other.result, _this.result) || other.result == _this.result)&&(identical(other.duration, _this.duration) || other.duration == _this.duration)&&(identical(other.isRunning, _this.isRunning) || other.isRunning == _this.isRunning)&&(identical(other.comment, _this.comment) || other.comment == _this.comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Bout;
  return Object.hash(runtimeType,_this.id,_this.orgSyncId,_this.organization,_this.r,_this.b,_this.winnerRole,_this.result,_this.duration,_this.isRunning,_this.comment);
}

@override
String toString() {
  final _this = this as Bout;
  return 'Bout(id: ${_this.id}, orgSyncId: ${_this.orgSyncId}, organization: ${_this.organization}, r: ${_this.r}, b: ${_this.b}, winnerRole: ${_this.winnerRole}, result: ${_this.result}, duration: ${_this.duration}, isRunning: ${_this.isRunning}, comment: ${_this.comment})';
}


}

/// @nodoc
abstract mixin class $BoutCopyWith<$Res>  {
  factory $BoutCopyWith(Bout value, $Res Function(Bout) _then) = _$BoutCopyWithImpl;
@useResult
$Res call({
 int? id, String? orgSyncId, Organization? organization, AthleteBoutState? r, AthleteBoutState? b, BoutRole? winnerRole, BoutResult? result, Duration duration, bool isRunning, String? comment
});


$OrganizationCopyWith<$Res>? get organization;$AthleteBoutStateCopyWith<$Res>? get r;$AthleteBoutStateCopyWith<$Res>? get b;

}
/// @nodoc
class _$BoutCopyWithImpl<$Res>
    implements $BoutCopyWith<$Res> {
  _$BoutCopyWithImpl(this._self, this._then);

  final Bout _self;
  final $Res Function(Bout) _then;

/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? orgSyncId = freezed,Object? organization = freezed,Object? r = freezed,Object? b = freezed,Object? winnerRole = freezed,Object? result = freezed,Object? duration = null,Object? isRunning = null,Object? comment = freezed,}) {
  return _then(Bout(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,orgSyncId: freezed == orgSyncId ? _self.orgSyncId : orgSyncId // ignore: cast_nullable_to_non_nullable
as String?,organization: freezed == organization ? _self.organization : organization // ignore: cast_nullable_to_non_nullable
as Organization?,r: freezed == r ? _self.r : r // ignore: cast_nullable_to_non_nullable
as AthleteBoutState?,b: freezed == b ? _self.b : b // ignore: cast_nullable_to_non_nullable
as AthleteBoutState?,winnerRole: freezed == winnerRole ? _self.winnerRole : winnerRole // ignore: cast_nullable_to_non_nullable
as BoutRole?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as BoutResult?,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrganizationCopyWith<$Res>? get organization {
    if (_self.organization == null) {
    return null;
  }

  return $OrganizationCopyWith<$Res>(_self.organization!, (value) {
    return _then(_self.copyWith(organization: value));
  });
}/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AthleteBoutStateCopyWith<$Res>? get r {
    if (_self.r == null) {
    return null;
  }

  return $AthleteBoutStateCopyWith<$Res>(_self.r!, (value) {
    return _then(_self.copyWith(r: value));
  });
}/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AthleteBoutStateCopyWith<$Res>? get b {
    if (_self.b == null) {
    return null;
  }

  return $AthleteBoutStateCopyWith<$Res>(_self.b!, (value) {
    return _then(_self.copyWith(b: value));
  });
}
}


/// Adds pattern-matching-related methods to [Bout].
extension BoutPatterns on Bout {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Bout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Bout() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Bout value)  $default,){
final _that = this;
switch (_that) {
case _Bout():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Bout value)?  $default,){
final _that = this;
switch (_that) {
case _Bout() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  String? orgSyncId,  Organization? organization,  AthleteBoutState? r,  AthleteBoutState? b,  BoutRole? winnerRole,  BoutResult? result,  Duration duration,  bool isRunning,  String? comment)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Bout() when $default != null:
return $default(_that.id,_that.orgSyncId,_that.organization,_that.r,_that.b,_that.winnerRole,_that.result,_that.duration,_that.isRunning,_that.comment);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  String? orgSyncId,  Organization? organization,  AthleteBoutState? r,  AthleteBoutState? b,  BoutRole? winnerRole,  BoutResult? result,  Duration duration,  bool isRunning,  String? comment)  $default,) {final _that = this;
switch (_that) {
case _Bout():
return $default(_that.id,_that.orgSyncId,_that.organization,_that.r,_that.b,_that.winnerRole,_that.result,_that.duration,_that.isRunning,_that.comment);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  String? orgSyncId,  Organization? organization,  AthleteBoutState? r,  AthleteBoutState? b,  BoutRole? winnerRole,  BoutResult? result,  Duration duration,  bool isRunning,  String? comment)?  $default,) {final _that = this;
switch (_that) {
case _Bout() when $default != null:
return $default(_that.id,_that.orgSyncId,_that.organization,_that.r,_that.b,_that.winnerRole,_that.result,_that.duration,_that.isRunning,_that.comment);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Bout extends Bout {
  const _Bout({this.id, this.orgSyncId, this.organization, this.r, this.b, this.winnerRole, this.result, this.duration = Duration.zero, this.isRunning = false, this.comment}): super._();
  factory _Bout.fromJson(Map<String, dynamic> json) => _$BoutFromJson(json);

@override final  int? id;
@override final  String? orgSyncId;
@override final  Organization? organization;
@override final  AthleteBoutState? r;
@override final  AthleteBoutState? b;
@override final  BoutRole? winnerRole;
@override final  BoutResult? result;
@override@JsonKey() final  Duration duration;
@override@JsonKey() final  bool isRunning;
@override final  String? comment;

/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoutCopyWith<_Bout> get copyWith => __$BoutCopyWithImpl<_Bout>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BoutToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Bout&&(identical(other.id, id) || other.id == id)&&(identical(other.orgSyncId, orgSyncId) || other.orgSyncId == orgSyncId)&&(identical(other.organization, organization) || other.organization == organization)&&(identical(other.r, r) || other.r == r)&&(identical(other.b, b) || other.b == b)&&(identical(other.winnerRole, winnerRole) || other.winnerRole == winnerRole)&&(identical(other.result, result) || other.result == result)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.comment, comment) || other.comment == comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,orgSyncId,organization,r,b,winnerRole,result,duration,isRunning,comment);
}

@override
String toString() {
    return 'Bout(id: $id, orgSyncId: $orgSyncId, organization: $organization, r: $r, b: $b, winnerRole: $winnerRole, result: $result, duration: $duration, isRunning: $isRunning, comment: $comment)';
}


}

/// @nodoc
abstract mixin class _$BoutCopyWith<$Res> implements $BoutCopyWith<$Res> {
  factory _$BoutCopyWith(_Bout value, $Res Function(_Bout) _then) = __$BoutCopyWithImpl;
@override @useResult
$Res call({
 int? id, String? orgSyncId, Organization? organization, AthleteBoutState? r, AthleteBoutState? b, BoutRole? winnerRole, BoutResult? result, Duration duration, bool isRunning, String? comment
});


@override $OrganizationCopyWith<$Res>? get organization;@override $AthleteBoutStateCopyWith<$Res>? get r;@override $AthleteBoutStateCopyWith<$Res>? get b;

}
/// @nodoc
class __$BoutCopyWithImpl<$Res>
    implements _$BoutCopyWith<$Res> {
  __$BoutCopyWithImpl(this._self, this._then);

  final _Bout _self;
  final $Res Function(_Bout) _then;

/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? orgSyncId = freezed,Object? organization = freezed,Object? r = freezed,Object? b = freezed,Object? winnerRole = freezed,Object? result = freezed,Object? duration = null,Object? isRunning = null,Object? comment = freezed,}) {
  return _then(_Bout(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,orgSyncId: freezed == orgSyncId ? _self.orgSyncId : orgSyncId // ignore: cast_nullable_to_non_nullable
as String?,organization: freezed == organization ? _self.organization : organization // ignore: cast_nullable_to_non_nullable
as Organization?,r: freezed == r ? _self.r : r // ignore: cast_nullable_to_non_nullable
as AthleteBoutState?,b: freezed == b ? _self.b : b // ignore: cast_nullable_to_non_nullable
as AthleteBoutState?,winnerRole: freezed == winnerRole ? _self.winnerRole : winnerRole // ignore: cast_nullable_to_non_nullable
as BoutRole?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as BoutResult?,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OrganizationCopyWith<$Res>? get organization {
    if (_self.organization == null) {
    return null;
  }

  return $OrganizationCopyWith<$Res>(_self.organization!, (value) {
    return _then(_self.copyWith(organization: value));
  });
}/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AthleteBoutStateCopyWith<$Res>? get r {
    if (_self.r == null) {
    return null;
  }

  return $AthleteBoutStateCopyWith<$Res>(_self.r!, (value) {
    return _then(_self.copyWith(r: value));
  });
}/// Create a copy of Bout
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AthleteBoutStateCopyWith<$Res>? get b {
    if (_self.b == null) {
    return null;
  }

  return $AthleteBoutStateCopyWith<$Res>(_self.b!, (value) {
    return _then(_self.copyWith(b: value));
  });
}
}

// dart format on
