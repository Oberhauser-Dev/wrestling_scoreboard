// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_permission.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserPermission {

 int? get id; User get user; UserPrivilege get privilege; bool get isGlobal; Organization? get organization; Club? get club; Competition? get competition; TeamMatch? get teamMatch;
/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserPermissionCopyWith<UserPermission> get copyWith => _$UserPermissionCopyWithImpl<UserPermission>(this as UserPermission, _$identity);

  /// Serializes this UserPermission to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserPermission;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserPermission&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.user, _this.user) || other.user == _this.user)&&(identical(other.privilege, _this.privilege) || other.privilege == _this.privilege)&&(identical(other.isGlobal, _this.isGlobal) || other.isGlobal == _this.isGlobal)&&(identical(other.organization, _this.organization) || other.organization == _this.organization)&&(identical(other.club, _this.club) || other.club == _this.club)&&(identical(other.competition, _this.competition) || other.competition == _this.competition)&&(identical(other.teamMatch, _this.teamMatch) || other.teamMatch == _this.teamMatch));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserPermission;
  return Object.hash(runtimeType,_this.id,_this.user,_this.privilege,_this.isGlobal,_this.organization,_this.club,_this.competition,_this.teamMatch);
}

@override
String toString() {
  final _this = this as UserPermission;
  return 'UserPermission(id: ${_this.id}, user: ${_this.user}, privilege: ${_this.privilege}, isGlobal: ${_this.isGlobal}, organization: ${_this.organization}, club: ${_this.club}, competition: ${_this.competition}, teamMatch: ${_this.teamMatch})';
}


}

/// @nodoc
abstract mixin class $UserPermissionCopyWith<$Res>  {
  factory $UserPermissionCopyWith(UserPermission value, $Res Function(UserPermission) _then) = _$UserPermissionCopyWithImpl;
@useResult
$Res call({
 int? id, User user, UserPrivilege privilege, bool isGlobal, Organization? organization, Club? club, Competition? competition, TeamMatch? teamMatch
});


$UserCopyWith<$Res> get user;$OrganizationCopyWith<$Res>? get organization;$ClubCopyWith<$Res>? get club;$CompetitionCopyWith<$Res>? get competition;$TeamMatchCopyWith<$Res>? get teamMatch;

}
/// @nodoc
class _$UserPermissionCopyWithImpl<$Res>
    implements $UserPermissionCopyWith<$Res> {
  _$UserPermissionCopyWithImpl(this._self, this._then);

  final UserPermission _self;
  final $Res Function(UserPermission) _then;

/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? user = null,Object? privilege = null,Object? isGlobal = null,Object? organization = freezed,Object? club = freezed,Object? competition = freezed,Object? teamMatch = freezed,}) {
  return _then(UserPermission(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as User,privilege: null == privilege ? _self.privilege : privilege // ignore: cast_nullable_to_non_nullable
as UserPrivilege,isGlobal: null == isGlobal ? _self.isGlobal : isGlobal // ignore: cast_nullable_to_non_nullable
as bool,organization: freezed == organization ? _self.organization : organization // ignore: cast_nullable_to_non_nullable
as Organization?,club: freezed == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club?,competition: freezed == competition ? _self.competition : competition // ignore: cast_nullable_to_non_nullable
as Competition?,teamMatch: freezed == teamMatch ? _self.teamMatch : teamMatch // ignore: cast_nullable_to_non_nullable
as TeamMatch?,
  ));
}
/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserCopyWith<$Res> get user {
  
  return $UserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}/// Create a copy of UserPermission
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
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res>? get club {
    if (_self.club == null) {
    return null;
  }

  return $ClubCopyWith<$Res>(_self.club!, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompetitionCopyWith<$Res>? get competition {
    if (_self.competition == null) {
    return null;
  }

  return $CompetitionCopyWith<$Res>(_self.competition!, (value) {
    return _then(_self.copyWith(competition: value));
  });
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TeamMatchCopyWith<$Res>? get teamMatch {
    if (_self.teamMatch == null) {
    return null;
  }

  return $TeamMatchCopyWith<$Res>(_self.teamMatch!, (value) {
    return _then(_self.copyWith(teamMatch: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserPermission].
extension UserPermissionPatterns on UserPermission {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserPermission value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserPermission() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserPermission value)  $default,){
final _that = this;
switch (_that) {
case _UserPermission():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserPermission value)?  $default,){
final _that = this;
switch (_that) {
case _UserPermission() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? id,  User user,  UserPrivilege privilege,  bool isGlobal,  Organization? organization,  Club? club,  Competition? competition,  TeamMatch? teamMatch)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserPermission() when $default != null:
return $default(_that.id,_that.user,_that.privilege,_that.isGlobal,_that.organization,_that.club,_that.competition,_that.teamMatch);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? id,  User user,  UserPrivilege privilege,  bool isGlobal,  Organization? organization,  Club? club,  Competition? competition,  TeamMatch? teamMatch)  $default,) {final _that = this;
switch (_that) {
case _UserPermission():
return $default(_that.id,_that.user,_that.privilege,_that.isGlobal,_that.organization,_that.club,_that.competition,_that.teamMatch);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? id,  User user,  UserPrivilege privilege,  bool isGlobal,  Organization? organization,  Club? club,  Competition? competition,  TeamMatch? teamMatch)?  $default,) {final _that = this;
switch (_that) {
case _UserPermission() when $default != null:
return $default(_that.id,_that.user,_that.privilege,_that.isGlobal,_that.organization,_that.club,_that.competition,_that.teamMatch);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserPermission extends UserPermission {
  const _UserPermission({this.id, required this.user, required this.privilege, this.isGlobal = false, this.organization, this.club, this.competition, this.teamMatch}): super._();
  factory _UserPermission.fromJson(Map<String, dynamic> json) => _$UserPermissionFromJson(json);

@override final  int? id;
@override final  User user;
@override final  UserPrivilege privilege;
@override@JsonKey() final  bool isGlobal;
@override final  Organization? organization;
@override final  Club? club;
@override final  Competition? competition;
@override final  TeamMatch? teamMatch;

/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserPermissionCopyWith<_UserPermission> get copyWith => __$UserPermissionCopyWithImpl<_UserPermission>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserPermissionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserPermission&&(identical(other.id, id) || other.id == id)&&(identical(other.user, user) || other.user == user)&&(identical(other.privilege, privilege) || other.privilege == privilege)&&(identical(other.isGlobal, isGlobal) || other.isGlobal == isGlobal)&&(identical(other.organization, organization) || other.organization == organization)&&(identical(other.club, club) || other.club == club)&&(identical(other.competition, competition) || other.competition == competition)&&(identical(other.teamMatch, teamMatch) || other.teamMatch == teamMatch));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,user,privilege,isGlobal,organization,club,competition,teamMatch);
}

@override
String toString() {
    return 'UserPermission(id: $id, user: $user, privilege: $privilege, isGlobal: $isGlobal, organization: $organization, club: $club, competition: $competition, teamMatch: $teamMatch)';
}


}

/// @nodoc
abstract mixin class _$UserPermissionCopyWith<$Res> implements $UserPermissionCopyWith<$Res> {
  factory _$UserPermissionCopyWith(_UserPermission value, $Res Function(_UserPermission) _then) = __$UserPermissionCopyWithImpl;
@override @useResult
$Res call({
 int? id, User user, UserPrivilege privilege, bool isGlobal, Organization? organization, Club? club, Competition? competition, TeamMatch? teamMatch
});


@override $UserCopyWith<$Res> get user;@override $OrganizationCopyWith<$Res>? get organization;@override $ClubCopyWith<$Res>? get club;@override $CompetitionCopyWith<$Res>? get competition;@override $TeamMatchCopyWith<$Res>? get teamMatch;

}
/// @nodoc
class __$UserPermissionCopyWithImpl<$Res>
    implements _$UserPermissionCopyWith<$Res> {
  __$UserPermissionCopyWithImpl(this._self, this._then);

  final _UserPermission _self;
  final $Res Function(_UserPermission) _then;

/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? user = null,Object? privilege = null,Object? isGlobal = null,Object? organization = freezed,Object? club = freezed,Object? competition = freezed,Object? teamMatch = freezed,}) {
  return _then(_UserPermission(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,user: null == user ? _self.user : user // ignore: cast_nullable_to_non_nullable
as User,privilege: null == privilege ? _self.privilege : privilege // ignore: cast_nullable_to_non_nullable
as UserPrivilege,isGlobal: null == isGlobal ? _self.isGlobal : isGlobal // ignore: cast_nullable_to_non_nullable
as bool,organization: freezed == organization ? _self.organization : organization // ignore: cast_nullable_to_non_nullable
as Organization?,club: freezed == club ? _self.club : club // ignore: cast_nullable_to_non_nullable
as Club?,competition: freezed == competition ? _self.competition : competition // ignore: cast_nullable_to_non_nullable
as Competition?,teamMatch: freezed == teamMatch ? _self.teamMatch : teamMatch // ignore: cast_nullable_to_non_nullable
as TeamMatch?,
  ));
}

/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserCopyWith<$Res> get user {
  
  return $UserCopyWith<$Res>(_self.user, (value) {
    return _then(_self.copyWith(user: value));
  });
}/// Create a copy of UserPermission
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
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ClubCopyWith<$Res>? get club {
    if (_self.club == null) {
    return null;
  }

  return $ClubCopyWith<$Res>(_self.club!, (value) {
    return _then(_self.copyWith(club: value));
  });
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CompetitionCopyWith<$Res>? get competition {
    if (_self.competition == null) {
    return null;
  }

  return $CompetitionCopyWith<$Res>(_self.competition!, (value) {
    return _then(_self.copyWith(competition: value));
  });
}/// Create a copy of UserPermission
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TeamMatchCopyWith<$Res>? get teamMatch {
    if (_self.teamMatch == null) {
    return null;
  }

  return $TeamMatchCopyWith<$Res>(_self.teamMatch!, (value) {
    return _then(_self.copyWith(teamMatch: value));
  });
}
}

// dart format on
