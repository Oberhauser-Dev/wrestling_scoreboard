import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';
import 'package:wrestling_scoreboard_server/services/scope_resolver.dart';

import 'common.dart';

void main() {
  test('Only global data types do not receive access from other entities', () {
    final typesWithAccess = {
      for (final MapEntry(key: type, value: relations) in directDataObjectRelations.entries) ...[
        if (relations.values.expand((r) => r).any((relation) => relation.inheritsAccess)) type,
        for (final MapEntry(key: target, value: targetRelations) in relations.entries)
          if (targetRelations.any((relation) => relation.grantsAccess)) target,
      ],
    };
    // When adding a new type, decide from which entities it receives its access. Only add it here, if it is global.
    const globalTypes = {ScratchBout, User, SecuredUser};
    expect(dataTypes.toSet().difference(typesWithAccess), globalTypes);
  });

  group('ScopeResolver', () {
    final mockedData = MockedData();

    const EntityRef org = (type: Organization, id: 1);
    const EntityRef subOrg = (type: Organization, id: 2);
    const EntityRef homeClub = (type: Club, id: 1);
    const EntityRef guestClub = (type: Club, id: 2);
    const EntityRef teamMatch = (type: TeamMatch, id: 1);
    const EntityRef competition = (type: Competition, id: 1);
    const matchScopes = {teamMatch, homeClub, guestClub, org};
    const competitionScopes = {competition, org};

    late PostgresDb db;

    setUpAll(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      await createMockedData(db, mockedData);
    });

    tearDownAll(() async {
      await db.close();
    });

    Future<Set<EntityRef>> scopesOf(Type type, int id) => ScopeResolver().getScopes((type: type, id: id));

    test('Organizations include their parents, but not their children', () async {
      expect(await scopesOf(Organization, 2), {subOrg, org});
      expect(await scopesOf(Organization, 1), {org});
    });

    test('Entities of an organization', () async {
      for (final type in [
        AgeCategory,
        Division,
        DivisionWeightClass,
        League,
        LeagueWeightClass,
        LeagueTeamParticipation,
      ]) {
        expect(await scopesOf(type, 1), {org}, reason: '$type');
      }
    });

    test('Entities of a club', () async {
      for (final type in [Club, Membership, Team, TeamClubAffiliation, Person]) {
        expect(await scopesOf(type, 1), {homeClub, org}, reason: '$type');
      }
      expect(await scopesOf(Person, mockedData.referee.id!), {org}, reason: 'Person without a club');
    });

    test('Entities of a team match belong to both clubs', () async {
      for (final type in [
        TeamMatch,
        TeamLineup,
        TeamLineupMembership,
        TeamLineupParticipation,
        TeamMatchBout,
        TeamMatchPerson,
        Bout,
        BoutAction,
        AthleteBoutState,
      ]) {
        expect(await scopesOf(type, 1), matchScopes, reason: '$type');
      }
    });

    test('Entities of a competition do not belong to the clubs of the participants', () async {
      for (final type in [
        Competition,
        CompetitionPerson,
        CompetitionBout,
        CompetitionLineup,
        CompetitionLineupMembership,
        CompetitionParticipation,
        CompetitionAgeCategory,
        CompetitionWeightCategory,
        CompetitionSystemAffiliation,
        CompetitionSystemPhase,
      ]) {
        expect(await scopesOf(type, 1), competitionScopes, reason: '$type');
      }
      final bout = mockedData.getCompetitionBouts().first.bout;
      expect(await scopesOf(Bout, bout.id!), competitionScopes);
      expect(await scopesOf(AthleteBoutState, bout.r!.id!), competitionScopes);
    });

    test('Person in multiple clubs', () async {
      final person = mockedData.p2;
      await MembershipController().createSingle(Membership(person: person, club: mockedData.guestClub));
      expect(await scopesOf(Person, person.id!), {homeClub, guestClub, org});
    });

    test(
      'Weight classes and bout configs belong to the entities using them, but not to the clubs of a match',
      () async {
        final leagueConfig = mockedData.leagueMenRPW.division.boutConfig;
        final competitionConfig = mockedData.competition.boutConfig;
        expect(await scopesOf(BoutConfig, leagueConfig.id!), {org});
        expect(await scopesOf(BoutConfig, competitionConfig.id!), competitionScopes);

        for (final (config, scopes) in [
          (leagueConfig, {org}),
          (competitionConfig, competitionScopes),
        ]) {
          final ruleId =
              (await ShelfController.getControllerFromDataType(BoutResultRule)!.getManyRaw(
                    conditions: ['bout_config_id = @id'],
                    substitutionValues: {'id': config.id},
                    obfuscate: false,
                  )).first['id']
                  as int;
          expect(await scopesOf(BoutResultRule, ruleId), scopes);
        }

        // Used by a division, a league, a competition, and within team matches.
        expect(await scopesOf(WeightClass, mockedData.wc57.id!), competitionScopes);
      },
    );

    test('All relations, which delete an entity together with its target, are defined', () async {
      final rows = await db.connection.execute('''
        SELECT c.conrelid::regclass::text, a.attname::text, c.confrelid::regclass::text
        FROM pg_constraint AS c
        JOIN pg_attribute AS a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
        WHERE c.contype = 'f' AND c.confdeltype = 'c';''');
      // Clients only know users, which are stored as secured users.
      String tableOf(Type type) => getTableNameFromType(type == User ? SecuredUser : type);
      final defined = {
        for (final MapEntry(key: type, value: relationsByTarget) in directDataObjectRelations.entries)
          for (final MapEntry(key: target, value: relations) in relationsByTarget.entries)
            for (final relation in relations) '${tableOf(type)}.${relation.foreignKey} -> ${tableOf(target)}',
      };
      expect(rows, isNotEmpty);
      expect(rows.map((row) => '${row[0]}.${row[1]} -> ${row[2]}').toSet().difference(defined), isEmpty);
    });

    test('Unlinked entities have no scope', () async {
      final weightClassId = await ShelfController.getControllerFromDataType(
        WeightClass,
      )!.createSingle(const WeightClass(weight: 42, style: WrestlingStyle.free));
      expect(await scopesOf(WeightClass, weightClassId), isEmpty);
      final unlinkedBoutId = await ShelfController.getControllerFromDataType(
        Bout,
      )!.createSingle(Bout(organization: mockedData.organization));
      expect(await scopesOf(Bout, unlinkedBoutId), isEmpty);
    });

    test('Remembers the scopes, until a new resolver is used', () async {
      final boutId = await ShelfController.getControllerFromDataType(
        Bout,
      )!.createSingle(Bout(organization: mockedData.organization));
      final EntityRef bout = (type: Bout, id: boutId);
      final resolver = ScopeResolver();
      expect(await resolver.getScopes(bout), isEmpty);

      await ShelfController.getControllerFromDataType(
        TeamMatchBout,
      )!.createSingle(mockedData.tmb1.copyWith(id: null, pos: 99, bout: Bout(id: boutId)));
      expect(await resolver.getScopes(bout), isEmpty);
      expect(await ScopeResolver().getScopes(bout), matchScopes);
    });

    test('Scoped permission belongs to its scope', () async {
      final admin = (await SecuredUserController().getSingleByUsername('admin'))!.toUser();
      final id = await UserPermissionController().createSingle(
        UserPermission(user: admin, privilege: UserPrivilege.write, club: mockedData.homeClub),
      );
      expect(await scopesOf(UserPermission, id), {homeClub, org});
    });
  });
}
