import '../../common.dart';

/// The types of scopes, on which a [UserPermission] can be granted.
enum PermissionScopeType {
  /// All entities.
  global(null),
  organization(Organization),
  club(Club),
  competition(Competition),
  teamMatch(TeamMatch);

  final Type? dataType;

  const PermissionScopeType(this.dataType);

  /// The type of the entity, on which a permission is granted. Global permissions have none.
  static PermissionScopeType of(DataObject scope) => switch (scope) {
    Organization() => organization,
    Club() => club,
    Competition() => competition,
    TeamMatch() => teamMatch,
    _ => throw ArgumentError.value(scope, 'scope', 'Not a scope of a permission'),
  };
}
