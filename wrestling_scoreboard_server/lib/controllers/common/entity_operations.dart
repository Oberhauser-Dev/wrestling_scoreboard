import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';

final _logger = Logger('EntityOperations');

/// The operations, by which clients write entities via the generic REST routes.
///
/// Each operation checks the privilege of the user and broadcasts the change.
/// In contrast, e.g. [createSingle] writes without any check, which is meant for internal writes like imports.
mixin EntityOperations<T extends DataObject> on EntityController<T> {
  /// The privilege, which is required to modify the entities, if it is higher than [UserPrivilege.write].
  UserPrivilege get controllerPrivilege => UserPrivilege.none;

  // The hooks of the writes of clients, which run before and after the entity is written.
  // They can be overridden for validations and side effects, which apply to every write of a client,
  // but not to internal writes, e.g. by API imports. Throw an [InvalidParameterException] to reject the entity.

  /// Runs before the [single] entity of a client is created.
  @protected
  Future<void> beforeCreate(T single) async {}

  /// Runs after the [single] entity of a client was created. It contains the id of the created entity.
  @protected
  Future<void> afterCreate(T single) async {}

  /// Runs before the [single] entity of a client is updated, which replaces the [previous] one.
  /// It is not called, if nothing changed.
  @protected
  Future<void> beforeUpdate(T single, {required T previous}) async {}

  /// Runs after the [single] entity of a client was updated, which replaced the [previous] one.
  @protected
  Future<void> afterUpdate(T single, {required T previous}) async {}

  /// Runs before the [single] entity is deleted by a client.
  @protected
  Future<void> beforeDelete(T single) async {}

  /// Runs after the [single] entity was deleted by a client.
  @protected
  Future<void> afterDelete(T single) async {}

  // The operations
  //
  // Raw data is written directly, without the hooks, as it may only contain some columns.

  /// Creates the [single] entity and broadcasts the lists, which contain it. Returns its id.
  Future<int> createWithAccess(T single, {required UserPrivilege privilege}) async {
    _checkWrite('create', privilege: privilege);
    await beforeCreate(single);
    single = single.copyWithId(await createSingle(single)) as T;
    await afterCreate(single);
    broadcastDependants<T>(single);
    return single.id!;
  }

  /// Like [createWithAccess], but for raw data.
  Future<int> createRawWithAccess(Map<String, dynamic> single, {required UserPrivilege privilege}) async {
    _checkWrite('create', privilege: privilege);
    _validateRaw(single);
    single['id'] = await createSingleRaw(single);
    broadcastDependantsRaw<T>(single);
    return single['id'];
  }

  /// Updates the [single] entity and broadcasts it. Returns its id.
  Future<int> updateWithAccess(T single, {required UserPrivilege privilege}) async {
    _checkWrite('update', id: single.id, privilege: privilege);
    final previous = await getSingle(single.id!, obfuscate: false);
    // Nothing changed, so there is nothing to write and to broadcast.
    if (previous == single) return single.id!;
    await beforeUpdate(single, previous: previous);
    await updateSingle(single);
    await afterUpdate(single, previous: previous);
    // Reuse the received entity, if it does not need to be obfuscated.
    broadcastUpdateSingle<T>((obfuscate) async => obfuscate ? await getSingle(single.id!, obfuscate: true) : single);
    if (single is Bout /* Bout result changes ranking */ ||
        single is BoutAction /* Order of BoutAction changes */ ||
        single is CompetitionBout /* Mat changes in display */ ) {
      // Lists only need an update, if the order of their items has changed, as clients listen to the entity itself.
      broadcastDependants<T>(single);
    }
    return single.id!;
  }

  /// Like [updateWithAccess], but for raw data, which only contains the changed columns.
  Future<int> updateRawWithAccess(Map<String, dynamic> single, {required UserPrivilege privilege}) async {
    _checkWrite('update', id: single['id'], privilege: privilege);
    _validateRaw(single);
    await updateSingleRaw(single);
    // Reuse the received data, if it does not need to be obfuscated.
    broadcastUpdateSingleRaw(
      (obfuscate) async => obfuscate ? await getSingleRaw(single['id'], obfuscate: true) : single,
      dataType: T,
    );
    if (T == BoutAction /* Order of BoutAction changes */ || T == CompetitionBout /* Mat changes in display */ ) {
      // Lists only need an update, if the order of their items has changed, as clients listen to the entity itself.
      broadcastDependantsRaw<T>(single);
    }
    return single['id'];
  }

  /// Deletes the entity with the [id] and broadcasts the lists, which contained it.
  Future<void> deleteWithAccess(int id, {required UserPrivilege privilege}) async {
    _checkWrite('delete', id: id, privilege: privilege);
    final single = await getSingle(id, obfuscate: false);
    await beforeDelete(single);
    await deleteSingle(id);
    await afterDelete(single);
    broadcastDependants<T>(single);
  }

  /// Modifying an entity requires write privileges, or even higher ones, if the entity itself is restricted.
  void _checkWrite(String operation, {Object? id, required UserPrivilege privilege}) {
    final target = '$tableName${id == null ? '' : '/$id'}';
    _logger.fine('${operation.toUpperCase()} $target');
    // Accounts are only changed by their own routes, so that their credentials never leave the server.
    if (T == SecuredUser) throw InvalidParameterException('Accounts can only be changed via /${User.cTableName}');
    if (privilege < UserPrivilege.write || privilege < controllerPrivilege) {
      throw Exception('Not allowed to perform $operation operation on $target');
    }
  }

  /// The column names of raw data are part of the SQL statement, so they must not contain anything else.
  // TODO: Replace by typed raw models, which only write their known columns, see https://github.com/Oberhauser-Dev/wrestling_scoreboard/issues/323
  static void _validateRaw(Map<String, dynamic> raw) {
    final columnPattern = RegExp(r'^[a-z][a-z0-9_]*$');
    final invalidColumn = raw.keys.where((column) => !columnPattern.hasMatch(column)).firstOrNull;
    if (invalidColumn != null) throw InvalidParameterException('Invalid column name "$invalidColumn"');
    if (raw['id'] is! int?) throw InvalidParameterException('Invalid id "${raw['id']}"');
  }
}
