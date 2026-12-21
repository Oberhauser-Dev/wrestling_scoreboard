import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_operations.dart';

/// How a user can read entities, see [AccessControl.getReadAccess].
enum ReadAccess {
  /// The user must not read them.
  denied,

  /// The user can read them, but without personal data.
  obfuscated,

  /// The user can read them including personal data.
  full,
}

/// Decides whether a user is allowed to read or modify entities, by the global privilege of the user.
///
/// Users who are not signed in have no [user] and therefore no privilege.
class AccessControl {
  final User? user;

  const AccessControl(this.user);

  /// The privilege on all entities.
  UserPrivilege get globalPrivilege => user?.privilege ?? UserPrivilege.none;

  /// Whether personal data has to be hidden from the user.
  Future<bool> mustObfuscate() async => globalPrivilege < UserPrivilege.read;

  /// How the user can read entities of the [controller], both when requesting and when receiving broadcasts.
  Future<ReadAccess> getReadAccess(EntityOperations controller) async {
    if (globalPrivilege < controller.controllerPrivilege) return ReadAccess.denied;
    return await mustObfuscate() ? ReadAccess.obfuscated : ReadAccess.full;
  }

  /// Throws, if the user must not read entities of the [controller], see [getReadAccess].
  /// Returns, whether personal data has to be hidden from the user.
  Future<bool> checkRead(EntityOperations controller) async {
    final readAccess = await getReadAccess(controller);
    if (readAccess == ReadAccess.denied) _deny('read ${controller.tableName}s');
    return readAccess == ReadAccess.obfuscated;
  }

  /// Throws, if the user must not create entities of the [controller].
  Future<void> checkCreate(EntityOperations controller) async {
    if (!_canWrite(controller)) _deny('create ${controller.tableName}s');
  }

  /// Throws, if the user must not update the entity of the [controller] with the [id].
  Future<void> checkUpdate(EntityOperations controller, int id) async {
    if (!_canWrite(controller)) _deny('update ${controller.tableName}/$id');
  }

  /// Throws, if the user must not delete the entity of the [controller] with the [id].
  Future<void> checkDelete(EntityOperations controller, int id) async {
    if (!_canWrite(controller)) _deny('delete ${controller.tableName}/$id');
  }

  /// Throws, if the global privilege of the user is lower than the [privilege].
  Future<void> checkGlobal(UserPrivilege privilege) async {
    if (globalPrivilege < privilege) _deny('perform this request without the ${privilege.name} privilege');
  }

  /// Modifying entities requires the write privilege, or a higher one, if the entities themselves are restricted.
  bool _canWrite(EntityOperations controller) =>
      globalPrivilege >= UserPrivilege.write && globalPrivilege >= controller.controllerPrivilege;

  Never _deny(String action) {
    if (user == null) throw UnauthorizedException('Sign in to $action');
    throw ForbiddenException('Not allowed to $action');
  }
}
