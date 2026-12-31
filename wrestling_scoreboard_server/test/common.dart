import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

/// Creates the [single] via POST, or updates it via PUT, if it has an id. The [url] is the one of its table.
Future<http.Response> postOrPut(String url, DataObject single, {Map<String, String>? headers}) => single.id == null
    ? http.post(Uri.parse(url), headers: headers, body: jsonEncode(single))
    : http.put(Uri.parse('$url/${single.id}'), headers: headers, body: jsonEncode(single));

/// Data types without mocked data, which the tests skip when iterating over all data types.
const ignoredDataTypes = [User, SecuredUser, UserPermission, ScratchBout];

Future<Map<String, String>> getAuthHeaders(
  String apiUrl, {
  String username = 'admin',
  String password = 'admin',
}) async {
  final defaultHeaders = {'Content-Type': 'application/json'};

  Future<String> signIn(BasicAuthService authService) async {
    final uri = Uri.parse('$apiUrl/auth/sign_in');
    final response = await http.post(uri, headers: {...authService.header, ...defaultHeaders});
    return response.body;
  }

  final token = await signIn(BasicAuthService(username: username, password: password));

  return {'Content-Type': 'application/json', ...BearerAuthService(token: token).header};
}

/// Mocked data is inserted with explicit ids, which doesn't advance the id sequences.
/// Sync them, so new entities can be created without an id afterwards.
Future<void> syncIdSequences(PostgresDb db, Iterable<Type> dataTypes) async {
  for (final dataType in dataTypes) {
    final tableName = getTableNameFromType(dataType);
    await db.connection.execute(
      "SELECT setval(pg_get_serial_sequence('public.$tableName', 'id'), "
      'COALESCE((SELECT MAX(id) FROM public.$tableName), 0) + 1, false);',
    );
  }
}

/// Creates the entities of all data types of the [mockedData], referenced ones first, and syncs the id sequences.
Future<void> createMockedData(PostgresDb db, MockedData mockedData) async {
  final types = dataTypes.where((t) => !ignoredDataTypes.contains(t)).toList();
  for (final dataType in types.reversed) {
    await ShelfController.getControllerFromDataType(dataType)!.createMany(mockedData.getByType(dataType));
  }
  await syncIdSequences(db, types);
}

/// Creates an account, whose password is the same as the [username].
Future<User> createUser(String username) async => (await SecuredUserController().createSingleReturn(
  User(username: username, password: username, createdAt: DateTime(2024)).toSecuredUser(),
)).toUser();
