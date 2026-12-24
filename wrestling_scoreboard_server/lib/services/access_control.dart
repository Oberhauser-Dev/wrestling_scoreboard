import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_operations.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/services/scope_resolver.dart';

/// How a user can read entities, see [AccessControl.getReadAccess].
enum ReadAccess {
  /// The user must not read them.
  denied,

  /// The user can read them, but without personal data.
  obfuscated,

  /// The user can read them including personal data.
  full,
}

/// Decides whether a user is allowed to read or modify an entity, by its global or scoped [UserPermission]s.
///
/// The permissions and the visited relations are read once per instance and are not updated afterwards.
/// So changed permissions only apply to new instances, e.g. to a WebSocket connection after signing in again.
class AccessControl {
  static const _resolver = ScopeResolver();

  final User? user;

  AccessControl(this.user);

  /// The privilege on all entities. It is [UserPrivilege.none], if the user is not signed in or has no global permission.
  late final Future<UserPrivilege> globalPrivilege = () async {
    final global = (await _permissions).where(_isGlobal).firstOrNull;
    return global == null ? UserPrivilege.none : _getPrivilegeOf(global);
  }();

  /// Whether the global privilege of the user is sufficient to modify all entities of the [controller].
  Future<bool> hasGlobalWrite(EntityOperations controller) async =>
      await globalPrivilege >= _getWritePrivilege(controller);

  /// Modifying entities requires the write privilege, or a higher one, if the entities themselves are restricted.
  static UserPrivilege _getWritePrivilege(EntityOperations controller) =>
      controller.controllerPrivilege > UserPrivilege.write ? controller.controllerPrivilege : UserPrivilege.write;

  /// Whether personal data has to be hidden from the user, when requesting the [entity].
  ///
  /// It applies to everything nested in the [entity], e.g. also to the opponents in a match of the own club.
  /// Lists, which do not belong to a single entity, have no [entity].
  Future<bool> mustObfuscate([EntityRef? entity]) async {
    if (await globalPrivilege >= UserPrivilege.read) return false;
    final readableScopes = await _readableScopes;
    if (readableScopes.isEmpty) return true;
    // Whoever is allowed to modify any scope can read everything, e.g. to select the athletes of a match.
    if ((await _writableScopes).isNotEmpty) return false;
    return entity == null || !await _isInScope(entity, readableScopes, {});
  }

  /// The highest privilege on an entity of the [controller], either globally or by a scoped permission.
  ///
  /// With [UserPrivilege.write] the entity can be updated, but deleting it can require more, see [checkDelete].
  Future<UserPrivilege> getPrivilege(EntityOperations controller, int id) async {
    // Entities, which require more than the write privilege, cannot be modified via scoped permissions.
    final globalPrivilege = await this.globalPrivilege;
    if (controller.controllerPrivilege > UserPrivilege.write) return globalPrivilege;
    for (final privilege in const [UserPrivilege.admin, UserPrivilege.write, UserPrivilege.read]) {
      if (globalPrivilege >= privilege) return privilege;
      if (await _hasAccess((type: controller.dataType, id: id), await _getScopes(privilege))) return privilege;
    }
    return UserPrivilege.none;
  }

  /// How the user can read entities of the [controller], both when requesting and when receiving broadcasts.
  ///
  /// The [entity] is the requested one, or the one whose list is requested.
  Future<ReadAccess> getReadAccess(EntityOperations controller, [EntityRef? entity]) async {
    if (!await _canRead(controller, entity)) return ReadAccess.denied;
    return await mustObfuscate(entity) ? ReadAccess.obfuscated : ReadAccess.full;
  }

  /// Throws, if the user must not read entities of the [controller], see [getReadAccess].
  /// Returns, whether personal data has to be hidden from the user.
  Future<bool> checkRead(EntityOperations controller, [EntityRef? entity]) async {
    final readAccess = await getReadAccess(controller, entity);
    if (readAccess == ReadAccess.denied) _deny('read ${controller.tableName}s');
    return readAccess == ReadAccess.obfuscated;
  }

  Future<bool> _canRead(EntityOperations controller, EntityRef? entity) async {
    if (await globalPrivilege >= controller.controllerPrivilege) return true;
    // Other restricted entities, like accounts with their credentials, are never readable via scoped permissions.
    return controller.dataType == UserPermission &&
        entity != null &&
        await _hasAccess(entity, await _getScopes(controller.controllerPrivilege));
  }

  /// Throws, if the global privilege of the user is lower than the [privilege].
  Future<void> checkGlobal(UserPrivilege privilege) async {
    if (await globalPrivilege < privilege) _deny('perform this request without the ${privilege.name} privilege');
  }

  /// Throws, if the user is not signed in. Returns the signed in user otherwise.
  User checkSignedIn() => user ?? _deny('perform this request');

  /// Throws, if the user is neither a global nor a scoped admin, who can grant permissions to other users.
  Future<void> checkAnyAdmin() async {
    if (await globalPrivilege >= UserPrivilege.admin) return;
    if ((await _getScopes(UserPrivilege.admin)).isEmpty) _deny('read ${User.cTableName}s');
  }

  Never _deny(String action) {
    if (user == null) throw UnauthorizedException('Sign in to $action');
    throw ForbiddenException('Not allowed to $action');
  }

  /// Throws, if the user must not create an entity of the [controller] with the values [raw].
  Future<void> checkCreate(EntityOperations controller, Map<String, dynamic> raw) async {
    if (await hasGlobalWrite(controller)) return;
    final isAllowed = controller.dataType == UserPermission
        ? await _canManagePermission(controller, next: raw)
        : await _hasScopedWrite(controller) && await _canCreate(controller.dataType, raw);
    if (!isAllowed) _deny('create ${controller.tableName}s');
  }

  /// Throws, if the user must not update the entity of the [controller] with the [id] to the values [raw].
  /// Missing columns are not changed.
  Future<void> checkUpdate(EntityOperations controller, int id, {Map<String, dynamic> raw = const {}}) async {
    if (await hasGlobalWrite(controller)) return;
    final bool isAllowed;
    if (controller.dataType == UserPermission) {
      // Moving a permission requires to manage both the previous and the new scope.
      isAllowed =
          await _hasAdminScopes(controller) &&
          await _canManagePermission(controller, previous: await _getRaw(controller, id), next: raw);
    } else {
      isAllowed = await _hasScopedWrite(controller) && await _canUpdate(controller, id, raw);
    }
    if (!isAllowed) _deny('update ${controller.tableName}/$id');
  }

  /// Throws, if the user must not delete the entity of the [controller] with the [id].
  Future<void> checkDelete(EntityOperations controller, int id) async {
    if (await hasGlobalWrite(controller)) return;
    final bool isAllowed;
    if (controller.dataType == UserPermission) {
      isAllowed =
          await _hasAdminScopes(controller) &&
          await _canManagePermission(controller, previous: await _getRaw(controller, id));
    } else {
      isAllowed = await _hasScopedWrite(controller) && await _canDelete((type: controller.dataType, id: id));
    }
    if (!isAllowed) _deny('delete ${controller.tableName}/$id');
  }

  /// Entities, which require more than the write privilege, cannot be modified via scoped permissions.
  Future<bool> _hasScopedWrite(EntityOperations controller) async =>
      _getWritePrivilege(controller) <= UserPrivilege.write && (await _writableScopes).isNotEmpty;

  Future<bool> _hasAdminScopes(EntityOperations controller) async =>
      (await _getScopes(_getWritePrivilege(controller))).isNotEmpty;

  static Future<Map<String, dynamic>> _getRaw(EntityOperations controller, int id) =>
      controller.getSingleRaw(id, obfuscate: false);

  /// Permissions can be managed by admins of the same scope, or of one containing it.
  /// This applies to the [previous] permission, if it exists, and to the [next] one, unless it is deleted.
  /// On an update, the [next] values only contain the changed columns.
  /// Global permissions can only be managed by global admins.
  Future<bool> _canManagePermission(
    EntityOperations controller, {
    Map<String, dynamic>? previous,
    Map<String, dynamic>? next,
  }) async {
    final adminScopes = await _getScopes(_getWritePrivilege(controller));
    if (adminScopes.isEmpty) return false;
    for (final permission in [
      ?previous,
      if (next != null) {...?previous, ...next},
    ]) {
      if (_isGlobal(permission)) return false;
      final scopes = _getScopesOf(permission);
      if (scopes.isEmpty || !await _everyAsync(scopes, (scope) => _hasAccess(scope, adminScopes))) return false;
    }
    return true;
  }

  /// An entity can be created, if the user has write access to everything it will belong to.
  Future<bool> _canCreate(Type type, Map<String, dynamic> raw) async {
    if (!await _canLinkAll(getReferencesOfRaw(type, raw, where: (relation) => relation.grantsAccess))) return false;

    // Persons and teams are created by a club, but belong to its organization.
    if (type == Person || type == Team) return await _isInOwnOrganization(raw['organization_id'] as int?);

    if (_inheritsAccess(type)) {
      final parents = getReferencesOfRaw(type, raw, where: _isParent);
      return parents.isNotEmpty && await _everyAsync(parents, _hasWriteAccess);
    }
    // E.g. bouts and weight classes are created before the entity using them. The access is checked on linking them.
    return _isGrantedAccess(type);
  }

  /// Moving an entity requires write access to both the previous and the new parent.
  Future<bool> _canUpdate(EntityOperations controller, int id, Map<String, dynamic> raw) async {
    final type = controller.dataType;
    if (!await _hasWriteAccess((type: type, id: id))) return false;

    final previous = await _getRaw(controller, id);
    final changed = Map.fromEntries(raw.entries.where((entry) => entry.value != previous[entry.key]));
    final replaced = {for (final column in changed.keys) column: previous[column]};
    return await _canLinkAll(getReferencesOfRaw(type, changed, where: (relation) => relation.grantsAccess)) &&
        await _everyAsync(getReferencesOfRaw(type, changed, where: _isParent), _hasWriteAccess) &&
        await _everyAsync(getReferencesOfRaw(type, replaced, where: _isParent), _hasWriteAccess);
  }

  /// An entity can be deleted, if it does not affect anything outside of the permitted scopes.
  Future<bool> _canDelete(EntityRef entity) async {
    final ids = [entity.id];
    final parents = await _resolver.getReferenced(entity.type, ids, where: (relation) => relation.inheritsAccess);
    // These are deleted together with the entity, e.g. the memberships of a person.
    final owners = await _resolver.getReferencing(entity.type, ids, where: (relation) => relation.grantsAccess);
    if (parents.isEmpty && owners.isEmpty) return false;
    if (!await _everyAsync(parents, _hasWriteAccess) || !await _everyAsync(owners, _canDelete)) return false;

    // These are probably deleted, too, but do not belong to the entity, e.g. the lineup entries of a membership.
    // Entities, which inherit their access from it, can be written anyway.
    final usages = await _resolver.getReferencing(
      entity.type,
      ids,
      where: (relation) => !relation.inheritsAccess && !relation.grantsAccess,
    );
    return await _everyAsync(usages, _hasWriteAccess);
  }

  Future<bool> _hasWriteAccess(EntityRef entity) async => await _hasAccess(entity, await _writableScopes);

  /// Having access to one of the [scopes] is sufficient, as e.g. a match belongs to both clubs.
  /// Only shared entities require access to everything using them.
  Future<bool> _hasAccess(EntityRef entity, Set<EntityRef> scopes) async {
    if (scopes.isEmpty) return false;
    if (sharedDataObjectTypes.contains(entity.type)) {
      final parents = await _getParents(entity);
      return parents.isNotEmpty && await _everyAsync(parents, (parent) => _hasAccess(parent, scopes));
    }
    return await _isInScope(entity, scopes, {});
  }

  /// Goes up the relations, until one of the [scopes] is found.
  /// The [visited] entities are skipped, as a match and its lineups pass access to each other.
  Future<bool> _isInScope(EntityRef entity, Set<EntityRef> scopes, Set<EntityRef> visited) async {
    if (scopes.contains(entity)) return true;
    if (!visited.add(entity)) return false;

    final parents = await _getParents(entity);
    if (parents.any(scopes.contains)) return true;
    for (final parent in parents) {
      if (await _isInScope(parent, scopes, visited)) return true;
    }
    return false;
  }

  /// Many entities share the same parents, e.g. the lineups of a team, so only read them once.
  Future<Set<EntityRef>> _getParents(EntityRef entity) async =>
      _parents[entity] ??= await _resolver.getParents(entity.type, [entity.id]);

  final _parents = <EntityRef, Set<EntityRef>>{};

  /// Linking an entity grants access to it. So it must not belong to somebody else.
  Future<bool> _canLink(EntityRef entity) async {
    if (await _hasWriteAccess(entity)) return true;
    switch (entity.type) {
      case const (Person):
        return await _isInOwnOrganization(await _getOrganizationId(entity));
      case const (Team):
        // Access to a team includes its matches, so a team of another club cannot be taken over.
        final affiliations = await _resolver.getReferencing(Team, [
          entity.id,
        ], where: (relation) => relation.grantsAccess);
        return affiliations.isEmpty && await _isInOwnOrganization(await _getOrganizationId(entity));
      default:
        return (await _getParents(entity)).isEmpty;
    }
  }

  Future<bool> _canLinkAll(Iterable<EntityRef> entities) => _everyAsync(entities, _canLink);

  Future<int?> _getOrganizationId(EntityRef entity) async {
    final controller = ShelfController.getControllerFromDataType(entity.type)!;
    return (await controller.getSingleRaw(entity.id, obfuscate: false))['organization_id'] as int?;
  }

  /// Whether the organization is the one of a permitted scope, or below it.
  Future<bool> _isInOwnOrganization(int? organizationId) async {
    if (organizationId == null) return false;
    final organizations = await _resolver.getScopes((type: Organization, id: organizationId));
    return organizations.intersection(await _ownOrganizations).isNotEmpty;
  }

  late final Future<Set<EntityRef>> _readableScopes = _getScopes(UserPrivilege.read);

  late final Future<Set<EntityRef>> _writableScopes = _getScopes(UserPrivilege.write);

  /// The scopes, on which the user has at least the [privilege]. Entities below these scopes are not included.
  Future<Set<EntityRef>> _getScopes(UserPrivilege privilege) async => {
    for (final permission in await _permissions)
      if (_getPrivilegeOf(permission) >= privilege) ..._getScopesOf(permission),
  };

  /// All permissions of the user as raw data, including the global one.
  late final Future<List<Map<String, dynamic>>> _permissions = () async {
    final userId = user?.id;
    if (userId == null) return const <Map<String, dynamic>>[];
    return await UserPermissionController().getManyRaw(
      conditions: ['user_id = @userId'],
      substitutionValues: {'userId': userId},
      obfuscate: false,
    );
  }();

  static bool _isGlobal(Map<String, dynamic> permission) => permission['is_global'] == true;

  /// The scope of a permission as a set, which is empty for a global permission.
  static Set<EntityRef> _getScopesOf(Map<String, dynamic> permission) =>
      getReferencesOfRaw(UserPermission, permission, where: (relation) => relation.inheritsAccess);

  static UserPrivilege _getPrivilegeOf(Map<String, dynamic> permission) =>
      UserPrivilege.values.byName(permission['privilege'] as String);

  late final Future<Set<EntityRef>> _ownOrganizations = () async {
    final organizations = <EntityRef>{};
    for (final scope in await _writableScopes) {
      if (scope.type == Organization) {
        organizations.add(scope);
      } else {
        final parents = await _resolver.getReferenced(scope.type, [
          scope.id,
        ], where: (relation) => relation.inheritsAccess);
        organizations.addAll(parents.where((parent) => parent.type == Organization));
      }
    }
    return organizations;
  }();

  /// Lineups pass access in both directions, but are created before their match, so they are linked to it instead.
  static bool _isParent(DataObjectRelation relation) => relation.inheritsAccess && !relation.grantsAccess;

  static bool _inheritsAccess(Type type) =>
      (directDataObjectRelations[type] ?? const {}).values.any((relations) => relations.any(_isParent));

  static bool _isGrantedAccess(Type type) => directDataObjectRelations.values.any(
    (relationsByTarget) => (relationsByTarget[type] ?? const []).any((relation) => relation.grantsAccess),
  );

  /// Async variant of [Iterable.every]. Stops at the first entity, which does not satisfy the [test].
  static Future<bool> _everyAsync(Iterable<EntityRef> entities, Future<bool> Function(EntityRef entity) test) =>
      Stream.fromIterable(entities).asyncMap(test).every((isSatisfied) => isSatisfied);
}
