import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/scope_resolver.dart';

final _logger = Logger('EntityOperations');

/// The operations, which clients perform on entities via the generic REST routes.
///
/// Each operation checks the access of the user itself. Writing operations also broadcast the change to the users,
/// who may read it, see [AccessControl.getReadAccess].
/// In contrast, e.g. [getSingle] or [createSingle] do not check anything, which is meant for internal use like
/// API imports.
mixin EntityOperations<T extends DataObject> on EntityController<T> {
  /// The privilege, which is required to read the entities and to modify them, if it is higher than
  /// [UserPrivilege.write]. See [AccessControl].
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

  // Read

  /// Reads the entity with the [id]. Personal data is obfuscated, if the user must not see it.
  Future<T> readWithAccess(int id, {required AccessControl access}) async {
    return await getSingle(id, obfuscate: await access.checkRead(this, (type: T, id: id)));
  }

  /// Like [readWithAccess], but as raw data.
  Future<Map<String, dynamic>> readRawWithAccess(int id, {required AccessControl access}) async {
    return await getSingleRaw(id, obfuscate: await access.checkRead(this, (type: T, id: id)));
  }

  /// Reads the entities, which match the [conditions]. Personal data is obfuscated, if the user must not see it.
  ///
  /// If the entities belong to another entity, it is given by [of], e.g. the club of its teams.
  Future<List<T>> readManyWithAccess({
    required AccessControl access,
    EntityRef? of,
    List<String>? conditions,
    Conjunction conjunction = Conjunction.and,
    Map<String, dynamic>? substitutionValues,
  }) async {
    return await getMany(
      conditions: conditions,
      conjunction: conjunction,
      substitutionValues: substitutionValues,
      obfuscate: await access.checkRead(this, of),
    );
  }

  /// Like [readManyWithAccess], but as raw data.
  Future<List<Map<String, dynamic>>> readManyRawWithAccess({
    required AccessControl access,
    EntityRef? of,
    List<String>? conditions,
    Conjunction conjunction = Conjunction.and,
    Map<String, dynamic>? substitutionValues,
  }) async {
    return await getManyRaw(
      conditions: conditions,
      conjunction: conjunction,
      substitutionValues: substitutionValues,
      obfuscate: await access.checkRead(this, of),
    );
  }

  // Write
  //
  // Raw data is written directly, without the hooks, as it may only contain some columns.

  /// Creates the [single] entity and broadcasts the lists, which contain it. Returns its id.
  Future<int> createWithAccess(T single, {required AccessControl access}) async {
    _log('create');
    await access.checkCreate(this, single.toRaw());
    await beforeCreate(single);
    single = single.copyWithId(await createSingle(single)) as T;
    await afterCreate(single);
    broadcastDependants<T>(single);
    return single.id!;
  }

  /// Like [createWithAccess], but for raw data.
  Future<int> createRawWithAccess(Map<String, dynamic> single, {required AccessControl access}) async {
    _log('create');
    _validateRaw(single);
    await access.checkCreate(this, single);
    single['id'] = await createSingleRaw(single);
    broadcastDependantsRaw<T>(single);
    return single['id'];
  }

  /// Updates the [single] entity and broadcasts it. Returns its id.
  Future<int> updateWithAccess(T single, {required AccessControl access}) async {
    _log('update', single.id);
    await access.checkUpdate(this, single.id!, raw: single.toRaw());
    final previous = await getSingle(single.id!, obfuscate: false);
    // Nothing changed, so there is nothing to write and to broadcast.
    if (previous == single) return single.id!;
    await beforeUpdate(single, previous: previous);
    await updateSingle(single);
    await afterUpdate(single, previous: previous);
    // Only the entity itself was checked and saved, but not the nested entities sent along by the client.
    // Scoped users may not be allowed to modify these, so broadcast the saved state instead.
    if (!await access.hasGlobalWrite(this)) single = await getSingle(single.id!, obfuscate: false);
    final saved = single;
    // Reuse the saved entity, if it does not need to be obfuscated.
    broadcastUpdateSingle<T>(
      (obfuscate) async => obfuscate ? await getSingle(saved.id!, obfuscate: true) : saved,
      id: saved.id!,
    );
    if (single is Bout /* Bout result changes ranking */ ||
        single is BoutAction /* Order of BoutAction changes */ ||
        single is CompetitionBout /* Mat changes in display */ ) {
      // Lists only need an update, if the order of their items has changed, as clients listen to the entity itself.
      broadcastDependants<T>(single);
    }
    return single.id!;
  }

  /// Like [updateWithAccess], but for raw data, which only contains the changed columns.
  Future<int> updateRawWithAccess(Map<String, dynamic> single, {required AccessControl access}) async {
    _log('update', single['id']);
    _validateRaw(single);
    await access.checkUpdate(this, single['id'], raw: single);
    await updateSingleRaw(single);
    // Reuse the received data, if it does not need to be obfuscated.
    broadcastUpdateSingleRaw(
      (obfuscate) async => obfuscate ? await getSingleRaw(single['id'], obfuscate: true) : single,
      dataType: T,
      id: single['id'] as int,
    );
    if (T == BoutAction /* Order of BoutAction changes */ || T == CompetitionBout /* Mat changes in display */ ) {
      // Lists only need an update, if the order of their items has changed, as clients listen to the entity itself.
      broadcastDependantsRaw<T>(single);
    }
    return single['id'];
  }

  /// Deletes the entity with the [id] and broadcasts the lists, which contained it.
  Future<void> deleteWithAccess(int id, {required AccessControl access}) async {
    _log('delete', id);
    await access.checkDelete(this, id);
    final single = await getSingle(id, obfuscate: false);
    await beforeDelete(single);
    await deleteSingle(id);
    await afterDelete(single);
    broadcastDependants<T>(single);
  }

  void _log(String operation, [Object? id]) =>
      _logger.fine('${operation.toUpperCase()} $tableName${id == null ? '' : '/$id'}');

  /// The column names of raw data are part of the SQL statement, so they must not contain anything else.
  // TODO: Replace by typed raw models, which only write their known columns, see https://github.com/Oberhauser-Dev/wrestling_scoreboard/issues/323
  static void _validateRaw(Map<String, dynamic> raw) {
    final columnPattern = RegExp(r'^[a-z][a-z0-9_]*$');
    final invalidColumn = raw.keys.where((column) => !columnPattern.hasMatch(column)).firstOrNull;
    if (invalidColumn != null) throw InvalidParameterException('Invalid column name "$invalidColumn"');
    if (raw['id'] is! int?) throw InvalidParameterException('Invalid id "${raw['id']}"');
  }
}
