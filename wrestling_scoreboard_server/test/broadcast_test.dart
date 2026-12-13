import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/server.dart' as server;
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

import 'common.dart';

void main() {
  group('Broadcast', () {
    final mockedData = MockedData();
    late PostgresDb db;
    late HttpServer instance;
    late String address;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      final types = dataTypes.where((t) => ![User, SecuredUser, ScratchBout].contains(t)).toList();
      for (final dataType in types.reversed) {
        await ShelfController.getControllerFromDataType(dataType)!.createMany(mockedData.getByType(dataType));
      }
      await syncIdSequences(db, types);
      instance = await server.init();
      address = '${instance.address.address}:${instance.port}';
    });

    tearDown(() async {
      await instance.close(force: true);
      await db.close();
    });

    test('Merging persons does not reveal their data to users without read permission', () async {
      final headers = await getAuthHeaders('http://$address/api');
      final anonymousMessages = <String>[];
      final adminMessages = <String>[];
      final anonymousSocket = await WebSocket.connect('ws://$address/ws');
      anonymousSocket.listen((message) => anonymousMessages.add(message as String));
      final adminSocket = await WebSocket.connect('ws://$address/ws');
      adminSocket.listen((message) => adminMessages.add(message as String));
      adminSocket.add(jsonEncode(headers));
      await Future.delayed(const Duration(milliseconds: 500));

      final person = mockedData.p5;
      final res = await http.post(
        Uri.parse('http://$address/api/persons/merge'),
        headers: headers,
        body: jsonEncode(manyToJson([person, mockedData.p6], Person, CRUD.update, isRaw: false)),
      );
      expect(res.statusCode, 200, reason: res.body);
      await Future.delayed(const Duration(seconds: 1));
      await anonymousSocket.close();
      await adminSocket.close();

      expect(anonymousMessages.where((message) => message.contains(person.surname)), isEmpty);
      // The list of the organization and the person itself are updated.
      expect(adminMessages.where((message) => message.contains(person.prename)), hasLength(2));
      expect(anonymousMessages.where((message) => message.contains('Pre: ${person.id}')), hasLength(2));
    });
  });
}
