import 'package:freezed_annotation/freezed_annotation.dart';

import '../../common.dart';

part 'user_permission.freezed.dart';
part 'user_permission.g.dart';

/// Grants a [user] a [privilege] on a single scope and everything below it, or on all entities, if it [isGlobal].
///
/// A permission on a scope only extends the global one, but never restricts it.
@freezed
abstract class UserPermission with _$UserPermission implements DataObject {
  const UserPermission._();

  /// A global permission has no scope, any other exactly one, which is ensured by the database.
  /// A user has at most one permission per scope, and at most one global permission.
  const factory UserPermission({
    int? id,
    required User user,
    required UserPrivilege privilege,
    @Default(false) bool isGlobal,
    Organization? organization,
    Club? club,
    Competition? competition,
    TeamMatch? teamMatch,
  }) = _UserPermission;

  factory UserPermission.fromJson(Map<String, Object?> json) => _$UserPermissionFromJson(json);

  static Future<UserPermission> fromRaw(Map<String, dynamic> e, GetSingleOfTypeCallback getSingle) async {
    final organizationId = e['organization_id'] as int?;
    final clubId = e['club_id'] as int?;
    final competitionId = e['competition_id'] as int?;
    final teamMatchId = e['team_match_id'] as int?;
    // Convert to a user without credentials, as those must not be exposed with the permission.
    final securedUser = await getSingle<SecuredUser>(e['user_id'] as int);
    return UserPermission(
      id: e['id'] as int?,
      user: securedUser.toUser(),
      privilege: UserPrivilege.values.byName(e['privilege'] as String),
      isGlobal: e['is_global'] as bool,
      organization: organizationId == null ? null : await getSingle<Organization>(organizationId),
      club: clubId == null ? null : await getSingle<Club>(clubId),
      competition: competitionId == null ? null : await getSingle<Competition>(competitionId),
      teamMatch: teamMatchId == null ? null : await getSingle<TeamMatch>(teamMatchId),
    );
  }

  @override
  Map<String, dynamic> toRaw() {
    return {
      if (id != null) 'id': id,
      'user_id': user.id!,
      'privilege': privilege.name,
      'is_global': isGlobal,
      'organization_id': organization?.id!,
      'club_id': club?.id!,
      'competition_id': competition?.id!,
      'team_match_id': teamMatch?.id!,
    };
  }

  /// The entity, on which the [privilege] is granted. It is `null`, if the permission [isGlobal].
  DataObject? get scope => organization ?? club ?? competition ?? teamMatch;

  PermissionScopeType get scopeType => isGlobal ? PermissionScopeType.global : PermissionScopeType.of(scope!);

  @override
  String get tableName => cTableName;
  static const cTableName = 'user_permission';

  @override
  UserPermission copyWithId(int? id) {
    return copyWith(id: id);
  }
}

extension UserPermissionsExtension on Iterable<UserPermission> {
  /// The privilege on all entities. It is [UserPrivilege.none] without a global permission.
  UserPrivilege get globalPrivilege =>
      where((permission) => permission.isGlobal).firstOrNull?.privilege ?? UserPrivilege.none;
}
