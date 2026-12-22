// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_permission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserPermission _$UserPermissionFromJson(Map<String, dynamic> json) => _UserPermission(
  id: (json['id'] as num?)?.toInt(),
  user: User.fromJson(json['user'] as Map<String, dynamic>),
  privilege: $enumDecode(_$UserPrivilegeEnumMap, json['privilege']),
  isGlobal: json['isGlobal'] as bool? ?? false,
  organization: json['organization'] == null
      ? null
      : Organization.fromJson(json['organization'] as Map<String, dynamic>),
  club: json['club'] == null ? null : Club.fromJson(json['club'] as Map<String, dynamic>),
  competition: json['competition'] == null ? null : Competition.fromJson(json['competition'] as Map<String, dynamic>),
  teamMatch: json['teamMatch'] == null ? null : TeamMatch.fromJson(json['teamMatch'] as Map<String, dynamic>),
);

Map<String, dynamic> _$UserPermissionToJson(_UserPermission instance) => <String, dynamic>{
  'id': instance.id,
  'user': instance.user.toJson(),
  'privilege': _$UserPrivilegeEnumMap[instance.privilege]!,
  'isGlobal': instance.isGlobal,
  'organization': instance.organization?.toJson(),
  'club': instance.club?.toJson(),
  'competition': instance.competition?.toJson(),
  'teamMatch': instance.teamMatch?.toJson(),
};

const _$UserPrivilegeEnumMap = {
  UserPrivilege.none: 'none',
  UserPrivilege.read: 'read',
  UserPrivilege.write: 'write',
  UserPrivilege.admin: 'admin',
};
