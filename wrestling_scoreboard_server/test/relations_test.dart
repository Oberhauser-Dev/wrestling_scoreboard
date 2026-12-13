import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:postgres/postgres.dart' as psql;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/server.dart' as server;
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

import 'common.dart';

void main() {
  group('Relations', () {
    final mockedData = MockedData();
    late PostgresDb db;
    late HttpServer instance;
    late String apiUrl;
    late Map<String, String> headers;

    setUpAll(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      final types = dataTypes.where((t) => !ignoredDataTypes.contains(t)).toList();
      for (final dataType in types.reversed) {
        await ShelfController.getControllerFromDataType(dataType)!.createMany(mockedData.getByType(dataType));
      }
      instance = await server.init();
      apiUrl = 'http://${instance.address.address}:${instance.port}/api';
      headers = await getAuthHeaders(apiUrl);
    });

    tearDownAll(() async {
      await instance.close(force: true);
      await db.close();
    });

    Future<Set<int>> getIds(String path) async {
      final res = await http.get(Uri.parse('$apiUrl/$path'), headers: headers);
      expect(res.statusCode, 200, reason: res.body);
      return (jsonDecode(res.body) as List).map((e) => e['id'] as int).toSet();
    }

    test('Bouts are listed for the red and the blue athlete', () async {
      final bout = mockedData.getBouts().firstWhere((bout) => bout.r != null && bout.b != null);
      expect(await getIds('athlete_bout_state/${bout.r!.id}/bouts'), {bout.id});
      expect(await getIds('athlete_bout_state/${bout.b!.id}/bouts'), {bout.id});
    });

    test('Events cannot reference a missing organization', () async {
      for (final type in [TeamMatch, Competition]) {
        await expectLater(
          db.connection.execute('UPDATE ${getTableNameFromType(type)} SET organization_id = 999'),
          throwsA(isA<psql.ForeignKeyViolationException>()),
          reason: '$type',
        );
      }
    });

    test('All foreign keys have an index', () async {
      final rows = await db.connection.execute('''
        SELECT c.conrelid::regclass::text || '.' || a.attname
        FROM pg_constraint AS c
        JOIN pg_attribute AS a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
        WHERE c.contype = 'f' AND c.connamespace = 'public'::regnamespace AND NOT EXISTS (
          SELECT 1 FROM pg_index AS i WHERE i.indrelid = c.conrelid AND i.indkey[0] = c.conkey[1]
        );''');
      expect(rows.map((row) => row.first), isEmpty);
    });
  });
}
