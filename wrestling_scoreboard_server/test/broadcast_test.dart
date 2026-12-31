import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/athlete_bout_state_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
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
      await createMockedData(db, mockedData);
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
        body: jsonEncode([person, mockedData.p6]),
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

    group('Lists', () {
      late Map<String, String> headers;
      late WebSocket socket;
      late List<Map<String, dynamic>> messages;

      setUp(() async {
        headers = await getAuthHeaders('http://$address/api');
        messages = [];
        socket = await WebSocket.connect('ws://$address/ws');
        socket.listen((message) => messages.add(jsonDecode(message as String) as Map<String, dynamic>));
        socket.add(jsonEncode(headers));
        await Future.delayed(const Duration(milliseconds: 500));
      });

      tearDown(() async => await socket.close());

      Future<void> update<T extends DataObject>(T single) async {
        messages.clear();
        final res = await postOrPut('http://$address/api/${getTableNameFromType(T)}', single, headers: headers);
        expect(res.statusCode, 200, reason: res.body);
        await Future.delayed(const Duration(milliseconds: 500));
      }

      /// The last list, which was sent for the [filterObject].
      List<Map<String, dynamic>>? receivedList<T extends DataObject>(DataObject filterObject) {
        final message = messages.lastWhereOrNull(
          (message) =>
              message['isMany'] == true &&
              message['tableName'] == getTableNameFromType(T) &&
              message['filterType'] == filterObject.tableName &&
              message['filterId'] == filterObject.id,
        );
        return (message?['data'] as List<dynamic>?)?.cast<Map<String, dynamic>>();
      }

      List<int>? receivedIds(CompetitionWeightCategory weightCategory) =>
          receivedList<CompetitionParticipation>(weightCategory)?.map((e) => e['id'] as int).toList();

      final weightCategory = mockedData.competitionWeightCategory;
      final participation = mockedData.competitionParticipation1;

      test('of a weight category are sent in the new order, if a participation changes', () async {
        await update(participation.copyWith(poolGroups: [1], poolDrawNumbers: [9]));
        expect(receivedIds(weightCategory)!.last, participation.id);

        await update(
          participation.copyWith(
            poolGroups: [1],
            poolDrawNumbers: [9],
            contestantStatus: ContestantStatus.disqualified,
          ),
        );
        expect(receivedIds(weightCategory), isNotNull);

        // The weight neither affects the order nor the ranking.
        await update(
          participation.copyWith(
            poolGroups: [1],
            poolDrawNumbers: [9],
            contestantStatus: ContestantStatus.disqualified,
            weight: 60.9,
          ),
        );
        expect(receivedIds(weightCategory), isNull);

        // The order is also kept, if another participation is removed.
        final res = await http.delete(
          Uri.parse(
            'http://$address/api/${CompetitionParticipation.cTableName}/${mockedData.competitionParticipation2.id}',
          ),
          headers: headers,
        );
        expect(res.statusCode, 200, reason: res.body);
        await Future.delayed(const Duration(milliseconds: 500));
        expect(receivedIds(weightCategory)!.last, participation.id);
      });

      test('are sent for the old and the new weight category, if a participation moves', () async {
        await update(participation.copyWith(weightCategory: mockedData.competitionWeightCategory2));
        expect(receivedIds(weightCategory), isNot(contains(participation.id)));
        expect(receivedIds(weightCategory), isNotEmpty);
        expect(receivedIds(mockedData.competitionWeightCategory2), contains(participation.id));
      });

      test('of a weight category are sent, if the bouts are generated', () async {
        messages.clear();
        final res = await http.post(
          Uri.parse(
            'http://$address/api/${CompetitionWeightCategory.cTableName}/${weightCategory.id}/${Bout.cTableName}s/generate?isReset=true',
          ),
          headers: headers,
        );
        expect(res.statusCode, 200, reason: res.body);
        await Future.delayed(const Duration(seconds: 1));

        final current = await CompetitionParticipationController().getByWeightCategory(
          weightCategory.id!,
          obfuscate: false,
        );
        expect(receivedIds(weightCategory), current.map((e) => e.id));
        // Clients listen to the participations themselves, too.
        final updatedIds = messages
            .where((m) => m['isMany'] == false && m['tableName'] == CompetitionParticipation.cTableName)
            .map((m) => (m['data'] as Map<String, dynamic>)['id']);
        expect(updatedIds, containsAll(current.where((e) => !e.isExcluded).map((e) => e.id)));
      });

      group('of the matches of a league', () {
        final match = mockedData.menRPWMatch;
        final league = match.league!;

        Map<String, dynamic>? receivedMatch() =>
            receivedList<TeamMatch>(league)?.singleWhereOrNull((e) => e['id'] == match.id);

        test('are sent, if the points of a lineup change', () async {
          await update<TeamLineup>(match.home.copyWith(classificationPoints: 42));
          expect((receivedMatch()!['home'] as Map<String, dynamic>)['classificationPoints'], 42);
        });

        test('are sent, if the match is finished', () async {
          final bouts = await TeamMatchBoutController().getByTeamMatch(match.id!, obfuscate: false);
          for (final bout in bouts.map((tmb) => tmb.bout)) {
            if (bout.r != null) {
              await AthleteBoutStateController().updateSingle(bout.r!.copyWith(classificationPoints: 4));
            }
            await BoutController().updateSingle(bout.copyWith(result: BoutResult.vfa, winnerRole: BoutRole.red));
          }
          messages.clear();
          await TeamMatchController().generateSubsequence(match);
          await Future.delayed(const Duration(milliseconds: 500));
          expect((receivedMatch()!['home'] as Map<String, dynamic>)['classificationPoints'], greaterThan(0));
        });

        test('are sent in the new order, if the date changes', () async {
          await update<TeamMatch>(match.copyWith(date: DateTime.utc(2100)));
          expect(receivedList<TeamMatch>(league)!.last['id'], match.id);

          // The comment neither affects the order nor the table.
          await update<TeamMatch>(match.copyWith(date: DateTime.utc(2100), comment: 'Changed'));
          expect(receivedList<TeamMatch>(league), isNull);
        });
      });
    });
  });
}
