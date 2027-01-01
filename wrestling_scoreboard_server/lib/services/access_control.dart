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
/// The permissions are read once per instance and are not updated afterwards.
/// So changed permissions only apply to new instances, e.g. to a WebSocket connection after signing in again.
/// The scopes of entities are remembered per instance, too, so it is meant for a single request.
/// A WebSocket connection uses a new resolver for each broadcast instead, see [withResolver].
class AccessControl {
  final User? user;

  /// All permissions of the user as raw data, including the global one.
  /// Parsing them would load the user and the scope of each permission, which are not needed.
  // TODO: Replace by typed raw models, see https://github.com/Oberhauser-Dev/wrestling_scoreboard/issues/323
  final Future<List<Map<String, dynamic>>> _permissions;

  final ScopeResolver _resolver;

  // A failure is only reported, where the permissions are used.
  AccessControl(this.user) : _permissions = _readPermissions(user)..ignore(), _resolver = ScopeResolver();

  AccessControl._(this.user, this._permissions, this._resolver);

  /// The same permissions, but resolving the scopes by the [resolver], e.g. the one shared by all receivers of a
  /// broadcast. So the relations are up to date, even if the permissions are kept.
  AccessControl withResolver(ScopeResolver resolver) => AccessControl._(user, _permissions, resolver);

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
    final readableScopes = await _getScopes(UserPrivilege.read);
    if (readableScopes.isEmpty) return true;
    // Whoever is allowed to modify any scope can read everything, e.g. to select the athletes of a match.
    if ((await _getScopes(UserPrivilege.write)).isNotEmpty) return false;
    return entity == null || !await _isInScope(entity, readableScopes);
  }

  /// The highest privilege on an entity of the [controller], either globally or by a scoped permission.
  ///
  /// Modifying the entity requires the write privilege, or the one of the [controller], if it is higher.
  /// Deleting it can require more, see [checkDelete].
  Future<UserPrivilege> getPrivilege(EntityOperations controller, int id) async {
    final globalPrivilege = await this.globalPrivilege;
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

  /// Restricted entities can be read within the scopes, on which the user has their privilege,
  /// e.g. the permissions of a club by its admins. Accounts do not belong to any scope, so they require it globally.
  Future<bool> _canRead(EntityOperations controller, EntityRef? entity) async {
    if (await globalPrivilege >= controller.controllerPrivilege) return true;
    return entity != null && await _hasAccess(entity, await _getScopes(controller.controllerPrivilege));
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

  /// Throws, if the user has neither a global nor a scoped write privilege.
  Future<void> checkAnyWrite() async {
    if (await globalPrivilege >= UserPrivilege.write) return;
    if ((await _getScopes(UserPrivilege.write)).isEmpty) _deny('perform this request without any write privilege');
  }

  Never _deny(String action) {
    if (user == null) throw UnauthorizedException('Sign in to $action');
    throw ForbiddenException('Not allowed to $action');
  }

  /// Throws, if the user must not create an entity of the [controller] with the values [raw].
  Future<void> checkCreate(EntityOperations controller, Map<String, dynamic> raw) async {
    if (await hasGlobalWrite(controller)) return;
    final scopes = await _getScopes(_getWritePrivilege(controller));
    if (scopes.isEmpty || !await _canCreate(controller.dataType, raw, scopes)) {
      _deny('create ${controller.tableName}s');
    }
  }

  /// Throws, if the user must not update the entity of the [controller] with the [id] to the values [raw].
  /// Missing columns are not changed.
  Future<void> checkUpdate(EntityOperations controller, int id, {Map<String, dynamic> raw = const {}}) async {
    if (await hasGlobalWrite(controller)) return;
    final scopes = await _getScopes(_getWritePrivilege(controller));
    if (scopes.isEmpty || !await _canUpdate(controller, id, raw, scopes)) {
      _deny('update ${controller.tableName}/$id');
    }
  }

  /// Throws, if the user must not delete the entity of the [controller] with the [id].
  Future<void> checkDelete(EntityOperations controller, int id) async {
    if (await hasGlobalWrite(controller)) return;
    final scopes = await _getScopes(_getWritePrivilege(controller));
    if (scopes.isEmpty || !await _canDelete((type: controller.dataType, id: id), scopes)) {
      _deny('delete ${controller.tableName}/$id');
    }
  }

  /// An entity can be created, if the user has access to everything it will belong to.
  Future<bool> _canCreate(Type type, Map<String, dynamic> raw, Set<EntityRef> scopes) async {
    if (!await _canLinkAll(getReferencesOfRaw(type, raw, where: (relation) => relation.grantsAccess), scopes)) {
      return false;
    }

    // Persons and teams are created by a club, but belong to its organization.
    if (type == Person || type == Team) return await _isInOwnOrganization(raw['organization_id'] as int?, scopes);

    if (_inheritsAccess(type)) {
      // E.g. a global permission has no parent, so it cannot be created within scopes.
      final parents = getReferencesOfRaw(type, raw, where: _isParent);
      return parents.isNotEmpty && await _hasAccessToAll(parents, scopes);
    }
    // E.g. bouts and weight classes are created before the entity using them. The access is checked on linking them.
    return _isGrantedAccess(type);
  }

  /// Moving an entity requires access to both the previous and the new parent.
  Future<bool> _canUpdate(EntityOperations controller, int id, Map<String, dynamic> raw, Set<EntityRef> scopes) async {
    final type = controller.dataType;
    if (!await _hasAccess((type: type, id: id), scopes)) return false;

    final previous = await controller.getSingleRaw(id, obfuscate: false);
    // Removing all relations, which pass on access, would take the entity out of every scope,
    // e.g. turn a permission into a global one.
    bool hasAccessRelations(Map<String, dynamic> raw) =>
        getReferencesOfRaw(type, raw, where: (relation) => relation.inheritsAccess).isNotEmpty;
    if (hasAccessRelations(previous) && !hasAccessRelations({...previous, ...raw})) return false;

    final changed = Map.fromEntries(raw.entries.where((entry) => entry.value != previous[entry.key]));
    final replaced = {for (final column in changed.keys) column: previous[column]};
    return await _canLinkAll(getReferencesOfRaw(type, changed, where: (relation) => relation.grantsAccess), scopes) &&
        await _hasAccessToAll(getReferencesOfRaw(type, changed, where: _isParent), scopes) &&
        await _hasAccessToAll(getReferencesOfRaw(type, replaced, where: _isParent), scopes);
  }

  /// An entity can be deleted, if it does not affect anything outside of the [scopes].
  Future<bool> _canDelete(EntityRef entity, Set<EntityRef> scopes) async {
    final ids = [entity.id];
    final parents = await _resolver.getReferenced(entity.type, ids, where: (relation) => relation.inheritsAccess);
    // These are deleted together with the entity, e.g. the memberships of a person.
    final owners = await _resolver.getReferencing(entity.type, ids, where: (relation) => relation.grantsAccess);
    if (parents.isEmpty && owners.isEmpty) return false;
    if (!await _hasAccessToAll(parents, scopes) || !await _everyAsync(owners, (owner) => _canDelete(owner, scopes))) {
      return false;
    }

    // These are probably deleted, too, but do not belong to the entity, e.g. the lineup entries of a membership.
    // Entities, which inherit their access from it, can be accessed anyway.
    final usages = await _resolver.getReferencing(
      entity.type,
      ids,
      where: (relation) => !relation.inheritsAccess && !relation.grantsAccess,
    );
    return await _hasAccessToAll(usages, scopes);
  }

  /// Having access to one of the [scopes] is sufficient, as e.g. a match belongs to both clubs.
  /// Only shared entities require access to everything using them.
  Future<bool> _hasAccess(EntityRef entity, Set<EntityRef> scopes) async {
    if (scopes.isEmpty) return false;
    if (sharedDataObjectTypes.contains(entity.type)) {
      final parents = await _resolver.getParents(entity.type, [entity.id]);
      return parents.isNotEmpty && await _hasAccessToAll(parents, scopes);
    }
    return await _isInScope(entity, scopes);
  }

  Future<bool> _hasAccessToAll(Iterable<EntityRef> entities, Set<EntityRef> scopes) =>
      _everyAsync(entities, (entity) => _hasAccess(entity, scopes));

  /// Whether the [entity] belongs to one of the [scopes].
  Future<bool> _isInScope(EntityRef entity, Set<EntityRef> scopes) async =>
      (await _resolver.getScopes(entity)).any(scopes.contains);

  /// Linking an entity grants access to it. So it must not belong to somebody else.
  Future<bool> _canLink(EntityRef entity, Set<EntityRef> scopes) async {
    if (await _hasAccess(entity, scopes)) return true;
    switch (entity.type) {
      case const (Person):
        return await _isInOwnOrganization(await _getOrganizationId(entity), scopes);
      case const (Team):
        // Access to a team includes its matches, so a team of another club cannot be taken over.
        final affiliations = await _resolver.getReferencing(Team, [
          entity.id,
        ], where: (relation) => relation.grantsAccess);
        return affiliations.isEmpty && await _isInOwnOrganization(await _getOrganizationId(entity), scopes);
      default:
        return (await _resolver.getParents(entity.type, [entity.id])).isEmpty;
    }
  }

  Future<bool> _canLinkAll(Iterable<EntityRef> entities, Set<EntityRef> scopes) =>
      _everyAsync(entities, (entity) => _canLink(entity, scopes));

  Future<int?> _getOrganizationId(EntityRef entity) async {
    final controller = ShelfController.getControllerFromDataType(entity.type)!;
    return (await controller.getSingleRaw(entity.id, obfuscate: false))['organization_id'] as int?;
  }

  /// Whether the organization is the one of one of the [scopes], or below it.
  Future<bool> _isInOwnOrganization(int? organizationId, Set<EntityRef> scopes) async {
    if (organizationId == null) return false;
    final organizations = await _resolver.getScopes((type: Organization, id: organizationId));
    for (final scope in scopes) {
      final ownOrganizations = scope.type == Organization
          ? {scope}
          : await _resolver.getReferenced(scope.type, [scope.id], where: (relation) => relation.inheritsAccess);
      if (ownOrganizations.any(organizations.contains)) return true;
    }
    return false;
  }

  /// The scopes, on which the user has at least the [privilege]. Entities below these scopes are not included.
  Future<Set<EntityRef>> _getScopes(UserPrivilege privilege) async => {
    for (final permission in await _permissions)
      if (_getPrivilegeOf(permission) >= privilege) ..._getScopesOf(permission),
  };

  /// Reads the permissions right away, as almost every request needs them.
  static Future<List<Map<String, dynamic>>> _readPermissions(User? user) async {
    final userId = user?.id;
    if (userId == null) return const <Map<String, dynamic>>[];
    return await UserPermissionController().getManyRaw(
      conditions: ['user_id = @userId'],
      substitutionValues: {'userId': userId},
      obfuscate: false,
    );
  }

  static bool _isGlobal(Map<String, dynamic> permission) => permission['is_global'] == true;

  /// The scope of a permission as a set, which is empty for a global permission.
  static Set<EntityRef> _getScopesOf(Map<String, dynamic> permission) =>
      getReferencesOfRaw(UserPermission, permission, where: (relation) => relation.inheritsAccess);

  static UserPrivilege _getPrivilegeOf(Map<String, dynamic> permission) =>
      UserPrivilege.values.byName(permission['privilege'] as String);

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
