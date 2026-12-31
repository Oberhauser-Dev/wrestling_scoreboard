import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_operations.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';

/// How a user can read entities, see [AccessControl.getReadAccess].
enum ReadAccess {
  /// The user must not read them.
  denied,

  /// The user can read them, but without personal data.
  obfuscated,

  /// The user can read them including personal data.
  full,
}

/// Decides whether a user is allowed to read or modify entities, by the global [UserPermission] of the user.
///
/// The permissions are read once per instance and are not updated afterwards.
/// So changed permissions only apply to new instances, e.g. to a WebSocket connection after signing in again.
class AccessControl {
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

  /// Whether personal data has to be hidden from the user.
  Future<bool> mustObfuscate() async => await globalPrivilege < UserPrivilege.read;

  /// How the user can read entities of the [controller], both when requesting and when receiving broadcasts.
  Future<ReadAccess> getReadAccess(EntityOperations controller) async {
    if (await globalPrivilege < controller.controllerPrivilege) return ReadAccess.denied;
    return await mustObfuscate() ? ReadAccess.obfuscated : ReadAccess.full;
  }

  /// Throws, if the user must not read entities of the [controller], see [getReadAccess].
  /// Returns, whether personal data has to be hidden from the user.
  Future<bool> checkRead(EntityOperations controller) async {
    final readAccess = await getReadAccess(controller);
    if (readAccess == ReadAccess.denied) _deny('read ${controller.tableName}s');
    return readAccess == ReadAccess.obfuscated;
  }

  /// Throws, if the global privilege of the user is lower than the [privilege].
  Future<void> checkGlobal(UserPrivilege privilege) async {
    if (await globalPrivilege < privilege) _deny('perform this request without the ${privilege.name} privilege');
  }

  Never _deny(String action) {
    if (user == null) throw UnauthorizedException('Sign in to $action');
    throw ForbiddenException('Not allowed to $action');
  }

  /// Throws, if the user must not create entities of the [controller].
  Future<void> checkCreate(EntityOperations controller) async {
    if (!await hasGlobalWrite(controller)) _deny('create ${controller.tableName}s');
  }

  /// Throws, if the user must not update the entity of the [controller] with the [id].
  Future<void> checkUpdate(EntityOperations controller, int id) async {
    if (!await hasGlobalWrite(controller)) _deny('update ${controller.tableName}/$id');
  }

  /// Throws, if the user must not delete the entity of the [controller] with the [id].
  Future<void> checkDelete(EntityOperations controller, int id) async {
    if (!await hasGlobalWrite(controller)) _deny('delete ${controller.tableName}/$id');
  }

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

  static UserPrivilege _getPrivilegeOf(Map<String, dynamic> permission) =>
      UserPrivilege.values.byName(permission['privilege'] as String);
}
