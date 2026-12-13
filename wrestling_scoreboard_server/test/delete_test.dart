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
  group('Delete', () {
    final mockedData = MockedData();
    late PostgresDb db;
    late HttpServer instance;
    late String apiUrl;
    late Map<String, String> headers;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      final types = dataTypes.where((t) => !ignoredDataTypes.contains(t)).toList();
      for (final dataType in types.reversed) {
        await ShelfController.getControllerFromDataType(dataType)!.createMany(mockedData.getByType(dataType));
      }
      await syncIdSequences(db, types);
      instance = await server.init();
      apiUrl = 'http://${instance.address.address}:${instance.port}/api';
      headers = await getAuthHeaders(apiUrl);
    });

    tearDown(() async {
      await instance.close(force: true);
      await db.close();
    });

    Future<http.Response> delete(Type type, int id) =>
        http.delete(Uri.parse('$apiUrl/${getTableNameFromType(type)}/$id'), headers: headers);

    Future<int> create<T extends DataObject>(T single) =>
        ShelfController.getControllerFromDataType(T)!.createSingle(single);

    Future<Set<int>> getIds(Type type) async => (await ShelfController.getControllerFromDataType(
      type,
    )!.getManyRaw(obfuscate: false)).map((raw) => raw['id'] as int).toSet();

    test('Reports, if the entity is still in use or does not exist', () async {
      final res = await delete(Club, mockedData.homeClub.id!);
      expect(res.statusCode, 409);
      expect(res.body, contains('still used by'));
      expect(await getIds(Club), contains(mockedData.homeClub.id));

      expect((await delete(Club, 999)).statusCode, 404);

      final clubId = await create(Club(name: 'New', organization: mockedData.organization));
      expect((await delete(Club, clubId)).statusCode, 200);
      expect(await getIds(Club), isNot(contains(clubId)));
    });

    test('Shared entities cannot be deleted, if they are still in use', () async {
      final matchBoutIds = await getIds(TeamMatchBout);
      final divisionIds = await getIds(Division);
      expect((await delete(WeightClass, mockedData.wc57.id!)).statusCode, 409);
      expect((await delete(BoutConfig, mockedData.leagueBoutConfig.id!)).statusCode, 409);
      expect(await getIds(TeamMatchBout), matchBoutIds);
      expect(await getIds(Division), divisionIds);
    });

    test('Replacing the athletes of a bout deletes their previous states, but not the bout', () async {
      final boutController = ShelfController.getControllerFromDataType(Bout)!;
      final teamMatchBout = mockedData.getTeamMatchBouts().first;
      final bout = teamMatchBout.bout;
      Future<List<Object?>> getAthletes() async {
        final raw = await boutController.getSingleRaw(bout.id!, obfuscate: false);
        return [raw['red_id'], raw['blue_id']];
      }

      Future<void> update(Bout bout) => boutController.updateSingle(bout);

      final newState = AthleteBoutState(membership: mockedData.r2);
      final newStateWithId = newState.copyWithId(await create(newState));
      await update(bout.copyWith(r: newStateWithId));
      expect(await getAthletes(), [newStateWithId.id, bout.b!.id]);
      expect(await getIds(AthleteBoutState), allOf(isNot(contains(bout.r!.id)), contains(bout.b!.id)));

      // Both athletes are still in use after swapping them.
      await update(bout.copyWith(r: bout.b, b: newStateWithId));
      expect(await getAthletes(), [bout.b!.id, newStateWithId.id]);

      await update(bout.copyWith(r: null, b: newStateWithId));
      expect(await getAthletes(), [null, newStateWithId.id]);
      expect(await getIds(AthleteBoutState), isNot(contains(bout.b!.id)));
      expect(await getIds(TeamMatchBout), contains(teamMatchBout.id));
    });

    test('Replacing the athletes of a bout via raw data deletes their previous states', () async {
      final boutController = ShelfController.getControllerFromDataType(Bout)!;
      final bout = mockedData.getTeamMatchBouts().first.bout;

      final newState = AthleteBoutState(membership: mockedData.r2);
      final newStateId = await create(newState);
      // Only contains the red athlete, so the blue one is kept.
      await boutController.updateSingleRaw({'id': bout.id, 'red_id': newStateId});
      expect(await getIds(AthleteBoutState), allOf(isNot(contains(bout.r!.id)), contains(bout.b!.id)));

      await boutController.updateSingleRaw({'id': bout.id, 'comment': 'Without athletes'});
      expect(await getIds(AthleteBoutState), containsAll([newStateId, bout.b!.id]));
    });

    test('Bouts are kept without the athlete, if the membership is deleted', () async {
      final bout = mockedData.tmb1.bout;
      final matchBoutIds = await getIds(TeamMatchBout);
      expect((await delete(Membership, bout.r!.membership.id!)).statusCode, 200);

      expect(await getIds(TeamMatchBout), matchBoutIds);
      expect(await getIds(AthleteBoutState), isNot(contains(bout.r!.id)));
      final raw = await ShelfController.getControllerFromDataType(Bout)!.getSingleRaw(bout.id!, obfuscate: false);
      expect([raw['red_id'], raw['blue_id']], [null, bout.b!.id]);
      expect(raw['bout_result'], bout.result?.name);
    });

    test('Weight class is only deleted, if it is not used anymore', () async {
      final matchBoutIds = await getIds(TeamMatchBout);
      expect((await delete(LeagueWeightClass, mockedData.leagueWc57.id!)).statusCode, 200);
      expect(await getIds(WeightClass), contains(mockedData.wc57.id));
      expect(await getIds(TeamMatchBout), matchBoutIds);

      const weightClass = WeightClass(weight: 42, style: WrestlingStyle.free);
      final weightClassId = await create(weightClass);
      final leagueWeightClassId = await create(
        LeagueWeightClass(
          league: mockedData.leagueMenRPW,
          weightClass: weightClass.copyWith(id: weightClassId),
          pos: 9,
        ),
      );
      expect((await delete(LeagueWeightClass, leagueWeightClassId)).statusCode, 200);
      expect(await getIds(WeightClass), isNot(contains(weightClassId)));
    });

    test('Weight class is deleted together with the last bout using it', () async {
      const weightClass = WeightClass(weight: 42, style: WrestlingStyle.free);
      final weightClassId = await create(weightClass);
      final leagueWeightClassId = await create(
        LeagueWeightClass(
          league: mockedData.leagueMenRPW,
          weightClass: weightClass.copyWith(id: weightClassId),
          pos: 9,
        ),
      );
      final bout = Bout();
      final teamMatchBoutId = await create(
        TeamMatchBout(
          pos: 9,
          teamMatch: mockedData.menRPWMatch,
          bout: bout.copyWithId(await create(bout)),
          weightClass: weightClass.copyWith(id: weightClassId),
        ),
      );

      expect((await delete(LeagueWeightClass, leagueWeightClassId)).statusCode, 200);
      expect(await getIds(WeightClass), contains(weightClassId));
      expect((await delete(TeamMatchBout, teamMatchBoutId)).statusCode, 200);
      expect(await getIds(WeightClass), isNot(contains(weightClassId)));
    });

    test('All foreign keys to shared entities are described', () async {
      // Otherwise the shared entity is not deleted together with the last entity using it.
      final typesByTable = {for (final type in dataTypes) getTableNameFromType(type): type};
      final foreignKeys = await db.connection.execute('''
        SELECT cl.relname::text, a.attname::text, ref.relname::text
        FROM pg_constraint c
          JOIN pg_class cl ON cl.oid = c.conrelid
          JOIN pg_class ref ON ref.oid = c.confrelid
          JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
        WHERE c.contype = 'f';
      ''');
      for (final [table as String, column as String, referencedTable as String] in foreignKeys) {
        final referencedType = typesByTable[referencedTable];
        if (!sharedDataObjectTypes.contains(referencedType)) continue;
        final relations = directDataObjectRelations[typesByTable[table]]?[referencedType] ?? const [];
        expect(relations.map((relation) => relation.foreignKey), contains(column), reason: '$table.$column');
      }
    });

    test('Bout config is only deleted, if it is not used anymore', () async {
      Future<int> createDivision(BoutConfig boutConfig) =>
          create(mockedData.adultDivision.copyWith(id: null, name: 'New', boutConfig: boutConfig));

      final sharedConfig = mockedData.leagueBoutConfig;
      expect((await delete(Division, await createDivision(sharedConfig))).statusCode, 200);
      expect(await getIds(BoutConfig), contains(sharedConfig.id));
      expect(await getIds(Division), contains(mockedData.adultDivision.id));

      final ruleIds = await getIds(BoutResultRule);
      final boutConfig = sharedConfig.copyWith(id: null);
      final boutConfigId = await create(boutConfig);
      await create(TeamMatch.defaultBoutResultRules.first.copyWith(boutConfig: boutConfig.copyWith(id: boutConfigId)));
      expect((await delete(Division, await createDivision(boutConfig.copyWith(id: boutConfigId)))).statusCode, 200);
      expect(await getIds(BoutConfig), isNot(contains(boutConfigId)));
      expect(await getIds(BoutResultRule), ruleIds);
    });
  });
}
