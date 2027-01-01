import 'dart:async';
import 'dart:typed_data';

import 'package:wrestling_scoreboard_client/models/organization_import_type.dart';
import 'package:wrestling_scoreboard_client/services/network/remote/web_socket.dart';
import 'package:wrestling_scoreboard_common/common.dart';

/// Data exchange layer with CRUD operations
abstract class DataManager implements AuthManager {
  /// The auth service, if available.
  final AuthService? authService;

  DataManager({this.authService});

  /// Only used for delete action. Should actually be a REST statement, or using WebsocketManager directly.
  set webSocketManager(WebSocketManager manager);

  /// READ: get a single object
  Future<T> readSingle<T extends DataObject>(int id);

  /// READ: get many objects
  Future<List<T>> readMany<T extends DataObject, S extends DataObject?>({S? filterObject});

  /// READ: get a single object
  Stream<T> streamSingle<T extends DataObject>(int id, {bool init = false}) async* {
    final controller = getOrCreateSingleStreamController<T>();
    if (init) {
      yield await readSingle<T>(id);
    }
    yield* controller.stream.where((event) => event.id == id);
  }

  /// READ: get many objects
  Stream<ManyDataObject<T>> streamMany<T extends DataObject, S extends DataObject?>({
    S? filterObject,
    bool init = true,
  }) async* {
    final controller = getOrCreateManyStreamController<T>(filterType: S);
    var stream = controller.stream;

    if (filterObject != null) {
      stream = stream.where((e) => e.filterId == filterObject.id!);
    }
    if (init) {
      final many = await readMany<T, S>(filterObject: filterObject);
      yield ManyDataObject<T>(data: many, filterType: S, filterId: filterObject?.id);
    }
    yield* stream;
  }

  /// READ: get a single json object
  Future<Map<String, dynamic>> readSingleJson<T extends DataObject>(int id);

  /// READ: get many json objects
  Future<Iterable<Map<String, dynamic>>> readManyJson<T extends DataObject, S extends DataObject?>({S? filterObject});

  /// CREATE | UPDATE: create or update a single object
  /// Returns the id of the object
  Future<int> createOrUpdateSingle<T extends DataObject>(T single);

  Future<void> updateBoutResult({
    required Bout bout,
    required BoutResult? result,
    required BoutRole? winnerRole,
    required List<BoutAction> actions,
    required List<BoutResultRule> rules,
    required WrestlingStyle? style,
  }) async {
    final updatedBout = bout.updateBoutResult(
      result: result,
      winnerRole: winnerRole,
      actions: actions,
      rules: rules,
      style: style ?? WrestlingStyle.free,
    );
    if (updatedBout.r != null) await createOrUpdateSingle(updatedBout.r!);
    if (updatedBout.b != null) await createOrUpdateSingle(updatedBout.b!);
    // Need to save bout after their athlete states, otherwise the logic for saving the team match points is based on old athlete state values.
    // E.g. the classification points would not be available yet.
    await createOrUpdateSingle(updatedBout);
  }

  /// DELETE: delete a single object
  Future<void> deleteSingle<T extends DataObject>(T single);

  Future<void> reorder<T extends PosOrderable, S extends DataObject?>({
    required int id,
    required int newIndex,
    S? filterObject,
  });

  Future<void> mergeObjects<T extends DataObject>(List<T> objects);

  /// CREATE: generate bouts of a wrestling event
  /// If [isReset] is true, then delete all previous Bouts and TeamMatchBouts, else reuse the states.
  Future<void> generateBouts<S extends DataObject>(S dataObject, [bool isReset = false]);

  /// CREATE: upload an image in one of the supported formats
  /// Returns the path of the image relative to the API, which can be used as image URI of an entity.
  Future<String> uploadImage(Uint8List data, {String? fileName});

  Future<RemoteConfig> getRemoteConfig();

  Future<String> exportDatabase();

  Future<void> restoreDatabase(String sqlDump);

  Future<void> restoreDefaultDatabase();

  Future<void> resetDatabase();

  Future<bool> organizationCheckCredentials(int id, {required AuthService authService});

  Future<void> organizationImport(
    int id, {
    bool includeSubjacent = false,
    AuthService? authService,
    required OrganizationImportType importType,
  });

  Future<DateTime?> organizationLastImportUtcDateTime(int id, OrganizationImportType importType);

  Future<double?> organizationImportProgress(int id, OrganizationImportType importType);

  Future<Map<String, List<DataObject>>> search({
    required String searchTerm,
    Type? type,
    int? organizationId,
    AuthService? authService,
    bool includeApiProviderResults = false,
  });

  final Map<Type, StreamController<DataObject>> _singleStreamControllers = {};
  final Map<Type, Map<Type, StreamController<ManyDataObject<dynamic>>>> _manyStreamControllers = {};
  final Map<Type, StreamController<Map<String, dynamic>>> _singleRawStreamControllers = {};
  final Map<Type, Map<Type, StreamController<ManyDataObject<Map<String, dynamic>>>>> _manyRawStreamControllers = {};

  StreamController<T>? getSingleStreamController<T extends DataObject>() {
    return _singleStreamControllers[T] as StreamController<T>?;
  }

  StreamController<Map<String, dynamic>>? getSingleRawStreamController<T extends DataObject>() {
    return _singleRawStreamControllers[T];
  }

  StreamController<T> getOrCreateSingleStreamController<T extends DataObject>() {
    StreamController<T>? streamController = getSingleStreamController<T>();
    if (streamController == null) {
      streamController = StreamController<T>.broadcast();
      _singleStreamControllers[T] = streamController;
    }
    return streamController;
  }

  StreamController<Map<String, dynamic>> getOrCreateSingleRawStreamController<T extends DataObject>() {
    StreamController<Map<String, dynamic>>? streamController = getSingleRawStreamController<T>();
    if (streamController == null) {
      streamController = StreamController<Map<String, dynamic>>.broadcast();
      _singleRawStreamControllers[T] = streamController;
    }
    return streamController;
  }

  StreamController<ManyDataObject<T>>? getManyStreamController<T extends DataObject>({Type? filterType = Null}) {
    filterType ??= Null;
    final Map<Type, StreamController<ManyDataObject<T>>>? streamControllersOfType = _manyStreamControllers[T]
        ?.cast<Type, StreamController<ManyDataObject<T>>>();
    return streamControllersOfType == null ? null : streamControllersOfType[filterType];
  }

  StreamController<ManyDataObject<Map<String, dynamic>>>? getManyRawStreamController<T extends DataObject>({
    Type? filterType = Null,
  }) {
    filterType ??= Null;
    final Map<Type, StreamController<ManyDataObject<Map<String, dynamic>>>>? streamControllersOfType =
        _manyRawStreamControllers[T]?.cast<Type, StreamController<ManyDataObject<Map<String, dynamic>>>>();
    return streamControllersOfType == null ? null : streamControllersOfType[filterType];
  }

  StreamController<ManyDataObject<T>> getOrCreateManyStreamController<T extends DataObject>({Type? filterType = Null}) {
    filterType ??= Null;
    var streamController = getManyStreamController<T>(filterType: filterType);
    if (streamController == null) {
      streamController = StreamController<ManyDataObject<T>>.broadcast();
      Map<Type, StreamController<ManyDataObject<T>>>? streamControllersOfType = _manyStreamControllers[T]
          ?.cast<Type, StreamController<ManyDataObject<T>>>();
      if (streamControllersOfType == null) {
        streamControllersOfType = <Type, StreamController<ManyDataObject<T>>>{};
        _manyStreamControllers[T] = streamControllersOfType;
      }
      streamControllersOfType[filterType] = streamController;
    }
    return streamController;
  }

  StreamController<ManyDataObject<Map<String, dynamic>>> getOrCreateManyRawStreamController<T extends DataObject>({
    Type? filterType = Null,
  }) {
    filterType ??= Null;
    var streamController = getManyRawStreamController<T>(filterType: filterType);
    if (streamController == null) {
      streamController = StreamController<ManyDataObject<Map<String, dynamic>>>.broadcast();
      Map<Type, StreamController<ManyDataObject<Map<String, dynamic>>>>? streamControllersOfType =
          _manyRawStreamControllers[T]?.cast<Type, StreamController<ManyDataObject<Map<String, dynamic>>>>();
      if (streamControllersOfType == null) {
        streamControllersOfType = <Type, StreamController<ManyDataObject<Map<String, dynamic>>>>{};
        _manyRawStreamControllers[T] = streamControllersOfType;
      }
      streamControllersOfType[filterType] = streamController;
    }
    return streamController;
  }
}

abstract class AuthManager {
  Future<String> signIn(BasicAuthService authService);

  Future<String> signInWithVerification(UserVerification verification);

  Future<String> signUp(User user);

  Future<User?> getUser();

  /// READ: get the scoped permissions of the signed in user.
  Future<List<UserPermission>> getUserPermissions();

  /// READ: get the effective privilege of the signed in user on an entity, including its scoped permissions.
  Future<UserPrivilege> getPrivilege({required String tableName, required int id});

  Future<String> updateUser(User user);

  Future<void> deleteUser();

  Future<void> requestVerificationCode({required String username});
}
