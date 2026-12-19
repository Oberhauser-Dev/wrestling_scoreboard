import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';

/// References an entity without loading it.
typedef EntityRef = ({Type type, int id});

/// Decides whether a user is allowed to read or modify an entity, by its [UserPrivilege].
///
/// Create a new one for each request, so that it always uses the current privilege of the user.
class AccessControl {
  final User? user;

  AccessControl(this.user);

  /// The privilege on all entities. It is [UserPrivilege.none], if the user is not signed in.
  late final Future<UserPrivilege> globalPrivilege = Future.value(user?.privilege ?? UserPrivilege.none);

  /// Whether the global privilege of the user is sufficient to modify all entities of the [controller].
  Future<bool> hasGlobalWrite(ShelfController controller) async => await globalPrivilege >= controller.writePrivilege;

  /// Whether personal data has to be hidden from the user.
  Future<bool> mustObfuscate() async => await globalPrivilege <= UserPrivilege.none;

  /// Whether the user is allowed to read entities of the [controller] at all.
  Future<bool> canRead(ShelfController controller) async => await globalPrivilege >= controller.readPrivilege;

  /// Throws, if the user must not read entities of the [controller]. See [canRead].
  Future<void> checkRead(ShelfController controller) async {
    if (!await canRead(controller)) _deny('read ${controller.tableName}s');
  }

  /// Throws, if the global privilege of the user is lower than the [privilege].
  Future<void> checkGlobal({required UserPrivilege privilege}) async {
    if (await globalPrivilege < privilege) _deny('perform this request without the ${privilege.name} privilege');
  }

  /// Throws, if the user does not have the [privilege] on the [entity]:
  /// - [UserPrivilege.read]: to read entities of the [controller], which are the [entity] or belong to it, see [canRead].
  /// - [UserPrivilege.write]: to update the [entity] of the [controller], e.g. to change entities belonging to it.
  /// - [UserPrivilege.admin]: to manage the [entity] of the [controller].
  Future<void> checkEntity(
    ShelfController controller, {
    required EntityRef entity,
    required UserPrivilege privilege,
  }) async {
    assert(privilege <= UserPrivilege.read || entity.type == controller.dataType);
    switch (privilege) {
      case UserPrivilege.none:
        return;
      case UserPrivilege.read:
        return await checkRead(controller);
      case UserPrivilege.write:
        return await checkWrite(controller, operation: CRUD.update, id: entity.id);
      case UserPrivilege.admin:
        if (await globalPrivilege < privilege) _deny('manage ${controller.tableName}/${entity.id}');
    }
  }

  Never _deny(String action) {
    if (user == null) throw UnauthorizedException('Sign in to $action');
    throw ForbiddenException('Not allowed to $action');
  }

  /// Throws, if the user must not perform the [operation]. See [canWrite].
  Future<void> checkWrite(ShelfController controller, {required CRUD operation, required int? id}) async {
    if (await canWrite(controller, operation: operation)) return;
    _deny('perform ${operation.name} operation on ${controller.tableName}/$id');
  }

  /// Whether the user is allowed to perform the [operation] on entities of the [controller].
  Future<bool> canWrite(ShelfController controller, {required CRUD operation}) async =>
      operation == CRUD.read || await hasGlobalWrite(controller);
}
