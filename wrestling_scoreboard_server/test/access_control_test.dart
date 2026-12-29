import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/server.dart' as server;
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

import 'common.dart';

void main() {
  group('AccessControl', () {
    final mockedData = MockedData();
    final organization = mockedData.organization;
    final homeClub = mockedData.homeClub;
    final guestClub = mockedData.guestClub;
    final competition = mockedData.competition;
    final match = mockedData.getTeamMatches().first;
    const foreignOrganization = Organization(id: 3, name: 'Foreign');
    final throwsForbidden = throwsA(isA<ForbiddenException>());

    late PostgresDb db;
    late User user;

    /// The global admin of the database dump.
    late User admin;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      await createMockedData(db, mockedData);
      await ShelfController.getControllerFromDataType(Organization)!.createSingle(foreignOrganization);
      await syncIdSequences(db, [Organization]);
      user = await createUser('scoped');
      admin = (await SecuredUserController().getSingleByUsername('admin'))!.toUser();
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> permit({
      UserPrivilege privilege = UserPrivilege.write,
      Organization? organization,
      Club? club,
      Competition? competition,
      TeamMatch? teamMatch,
    }) => UserPermissionController().createSingle(
      UserPermission(
        user: user,
        privilege: privilege,
        organization: organization,
        club: club,
        competition: competition,
        teamMatch: teamMatch,
      ),
    );

    ShelfController controllerOf<T extends DataObject>() => ShelfController.getControllerFromDataType(T)!;
    Future<T> create<T extends DataObject>(T single) async =>
        single.copyWithId(await controllerOf<T>().createWithAccess(single, access: AccessControl(user))) as T;
    Future<void> update<T extends DataObject>(T single) =>
        controllerOf<T>().updateWithAccess(single, access: AccessControl(user));
    Future<void> delete<T extends DataObject>(T single) async {
      await controllerOf<T>().deleteWithAccess(single.id!, access: AccessControl(user));
      final remaining = await ShelfController.getControllerFromDataType(T)!.getManyRaw(obfuscate: false);
      expect(remaining.map((raw) => raw['id']), isNot(contains(single.id)), reason: '$T was not deleted');
    }

    Future<T> read<T extends DataObject>(int id) async =>
        await ShelfController.getControllerFromDataType(T)!.getSingle(id, obfuscate: false) as T;

    test('Without write permission on a scope, nothing can be modified', () async {
      await expectLater(update(homeClub.copyWith(name: 'Changed')), throwsForbidden);
      await permit(club: homeClub, privilege: UserPrivilege.read);
      await expectLater(update(homeClub.copyWith(name: 'Changed')), throwsForbidden);
      await expectLater(create(const WeightClass(weight: 42, style: WrestlingStyle.free)), throwsForbidden);
      expect((await read<Club>(homeClub.id!)).name, homeClub.name);
    });

    test('Scoped admins cannot extend their scope, become global admins or manage users', () async {
      await permit(club: homeClub, privilege: UserPrivilege.admin);
      await expectLater(
        create(UserPermission(user: user, privilege: UserPrivilege.admin, organization: organization)),
        throwsForbidden,
      );
      await expectLater(
        create(UserPermission(user: user, privilege: UserPrivilege.admin, isGlobal: true)),
        throwsForbidden,
      );
      final own = (await UserPermissionController().getMany(obfuscate: false)).singleWhere((p) => p.user.id == user.id);
      await expectLater(update(own.copyWith(club: null, isGlobal: true)), throwsForbidden);
      await expectLater(update(own.copyWith(club: null)), throwsForbidden);
      for (final raw in [
        {'id': own.id, 'club_id': null, 'is_global': true},
        {'id': own.id, 'club_id': null},
      ]) {
        await expectLater(
          UserPermissionController().updateRawWithAccess(raw, access: AccessControl(user)),
          throwsForbidden,
        );
      }
      expect(await AccessControl(user).globalPrivilege, UserPrivilege.none);

      final securedUser = await SecuredUserController().getSingle(user.id!, obfuscate: false);
      // Accounts require global admins.
      await expectLater(update(securedUser.copyWith(username: 'changed')), throwsForbidden);
    });

    group('Club', () {
      setUp(() => permit(club: homeClub));

      test('can edit its entities and matches, including the lineup of the opponent', () async {
        await update(homeClub.copyWith(name: 'Changed'));
        expect((await read<Club>(homeClub.id!)).name, 'Changed');
        await update(mockedData.r1.copyWith(no: '123'));
        await update(mockedData.p1.copyWith(surname: 'Changed'));
        await update(match.copyWith(comment: 'Changed'));
        await update(match.guest.copyWith(classificationPoints: 12));
        await update(mockedData.bout1.copyWith(comment: 'Changed'));
        final action = await create(
          BoutAction(
            actionType: BoutActionType.points,
            bout: mockedData.bout1,
            duration: Duration.zero,
            role: BoutRole.red,
            pointCount: 1,
          ),
        );
        await delete(action);
        await delete(mockedData.tmb1);
      });

      test('cannot modify entities of others', () async {
        await expectLater(update(organization.copyWith(name: 'Changed')), throwsForbidden);
        await expectLater(update(guestClub.copyWith(name: 'Changed')), throwsForbidden);
        await expectLater(update(mockedData.b1.copyWith(no: '123')), throwsForbidden);
        await expectLater(update(mockedData.p5.copyWith(surname: 'Changed')), throwsForbidden);
        await expectLater(update(competition.copyWith(name: 'Changed')), throwsForbidden);
        await expectLater(update(mockedData.competitionLineup1), throwsForbidden);
        await expectLater(update(mockedData.leagueMenRPW.copyWith(name: 'Changed')), throwsForbidden);
        await expectLater(update(mockedData.leagueWc57.copyWith(pos: 5)), throwsForbidden);
        await expectLater(update(mockedData.wc57.copyWith(weight: 1)), throwsForbidden);
        await expectLater(update(mockedData.leagueBoutConfig.copyWith(periodCount: 9)), throwsForbidden);
      });

      test('cannot move entities to or from others', () async {
        await expectLater(update(mockedData.r1.copyWith(club: guestClub)), throwsForbidden);
        await expectLater(update(mockedData.b1.copyWith(club: homeClub)), throwsForbidden);
        await expectLater(update(homeClub.copyWith(organization: foreignOrganization)), throwsForbidden);
        await expectLater(update(match.copyWith(league: null)), throwsForbidden);
        await expectLater(update(match.copyWith(league: mockedData.leagueJnRPW)), throwsForbidden);
      });

      test('can create and link persons of its own organization only', () async {
        final person = await create(Person(prename: 'New', surname: 'Person', organization: organization));
        final membership = await create(Membership(person: person, club: homeClub));
        await update(person.copyWith(surname: 'Changed'));
        await create(Membership(person: mockedData.p5, club: homeClub));

        await expectLater(create(Membership(person: person, club: guestClub)), throwsForbidden);
        await expectLater(create(const Person(prename: 'New', surname: 'Person')), throwsForbidden);
        const foreignPerson = Person(prename: 'New', surname: 'Person', organization: foreignOrganization);
        await expectLater(create(foreignPerson), throwsForbidden);
        final foreignId = await ShelfController.getControllerFromDataType(Person)!.createSingle(foreignPerson);
        final foreignMembership = Membership(
          person: foreignPerson.copyWith(id: foreignId),
          club: homeClub,
        );
        await expectLater(create(foreignMembership), throwsForbidden);
        await expectLater(update(membership.copyWith(person: foreignMembership.person)), throwsForbidden);
      });

      test('can create teams, but not take over those of others', () async {
        final team = await create(Team(name: 'New', organization: organization));
        await create(TeamClubAffiliation(team: team, club: homeClub));
        await update(team.copyWith(name: 'Changed'));

        final guestTeam = mockedData.guestTeam.copyWith(organization: organization);
        await ShelfController.getControllerFromDataType(Team)!.updateSingle(guestTeam);
        await expectLater(create(TeamClubAffiliation(team: guestTeam, club: homeClub)), throwsForbidden);
        await expectLater(update(mockedData.homeTeamAffiliation.copyWith(team: guestTeam)), throwsForbidden);
      });

      test('can only link bouts, which do not belong to others', () async {
        final bout = await create(const Bout());
        await create(TeamMatchBout(teamMatch: match, bout: bout, pos: 10, weightClass: mockedData.wc57));

        final competitionBout = mockedData.getCompetitionBouts().first.bout;
        await expectLater(
          create(TeamMatchBout(teamMatch: match, bout: competitionBout, pos: 11, weightClass: mockedData.wc57)),
          throwsForbidden,
        );
        await expectLater(update(mockedData.tmb1.copyWith(bout: competitionBout)), throwsForbidden);
        await expectLater(update(bout.copyWith(r: competitionBout.r)), throwsForbidden);
      });

      test('can only delete, what does not affect others', () async {
        await expectLater(delete(homeClub), throwsForbidden);
        await expectLater(delete(mockedData.homeTeam), throwsForbidden);
        await expectLater(delete(match), throwsForbidden);
        await expectLater(delete(match.home), throwsForbidden);
        await expectLater(delete(mockedData.p1), throwsForbidden);
        // Also used in the competition.
        await expectLater(delete(mockedData.r1), throwsForbidden);

        final membership = await create(Membership(person: mockedData.p5, club: homeClub));
        await delete(membership);
        // The guest still has access to its member.
        expect((await read<Membership>(mockedData.b1.id!)).person.id, mockedData.p5.id);
      });

      test('cannot modify nested entities sent along', () async {
        final league = match.league!.copyWith(name: 'Changed');
        await update(match.copyWith(comment: 'Changed', league: league));
        expect((await read<TeamMatch>(match.id!)).comment, 'Changed');
        expect((await read<League>(league.id!)).name, match.league!.name);
      });

      test('cannot bypass the checks via raw data', () async {
        final access = AccessControl(user);
        Future<int> rawUpdate<T extends DataObject>(Map<String, dynamic> single) =>
            controllerOf<T>().updateRawWithAccess(single, access: access);

        await rawUpdate<TeamMatch>({'id': match.id, 'comment': 'Raw'});
        expect((await read<TeamMatch>(match.id!)).comment, 'Raw');
        await expectLater(rawUpdate<TeamMatch>({'id': match.id, 'league_id': null}), throwsForbidden);
        await expectLater(rawUpdate<Club>({'id': guestClub.id, 'name': 'Raw'}), throwsForbidden);
        await expectLater(controllerOf<Club>().deleteWithAccess(guestClub.id!, access: access), throwsForbidden);
        await expectLater(
          controllerOf<Membership>().createRawWithAccess({
            'person_id': mockedData.p1.id,
            'club_id': guestClub.id,
          }, access: access),
          throwsForbidden,
        );
        await expectLater(
          rawUpdate<TeamMatch>({'id': match.id, 'league_id = NULL, comment': 'Raw'}),
          throwsA(isA<InvalidParameterException>()),
        );
      });
    });

    group('Competition', () {
      setUp(() => permit(competition: competition));

      test('can manage its entities and weight classes', () async {
        await update(competition.copyWith(name: 'Changed'));
        await update(mockedData.competitionBoutConfig.copyWith(periodCount: 9));
        final weightClass = await create(const WeightClass(weight: 42, style: WrestlingStyle.free));
        final weightCategory = await create(
          CompetitionWeightCategory(
            weightClass: weightClass,
            competition: competition,
            competitionAgeCategory: mockedData.competitionAgeCategory,
          ),
        );
        await update(weightClass.copyWith(weight: 43));
        expect((await read<WeightClass>(weightClass.id!)).weight, 43);
        await delete(weightCategory);
      });

      test('cannot use the weight categories of other competitions', () async {
        final foreignCompetition = competition.copyWithId(
          await controllerOf<Competition>().createSingle(competition.copyWith(id: null)),
        );
        final foreignWeightCategory = mockedData.competitionWeightCategory.copyWithId(
          await controllerOf<CompetitionWeightCategory>().createSingle(
            mockedData.competitionWeightCategory.copyWith(id: null, competition: foreignCompetition),
          ),
        );
        final participation = mockedData.competitionParticipation1;
        await expectLater(
          create(participation.copyWith(id: null, weightCategory: foreignWeightCategory)),
          throwsForbidden,
        );
        await expectLater(update(participation.copyWith(weightCategory: foreignWeightCategory)), throwsForbidden);
        final bout = mockedData.getCompetitionBouts().first;
        await expectLater(update(bout.copyWith(weightCategory: foreignWeightCategory)), throwsForbidden);
      });

      test('cannot modify weight classes, which are also used elsewhere', () async {
        await expectLater(update(mockedData.wc57.copyWith(weight: 1)), throwsForbidden);
        await expectLater(delete(mockedData.wc57), throwsForbidden);
      });

      test('cannot modify anything else', () async {
        await expectLater(delete(competition), throwsForbidden);
        await expectLater(update(match.copyWith(comment: 'Changed')), throwsForbidden);
        await expectLater(update(homeClub.copyWith(name: 'Changed')), throwsForbidden);
        await expectLater(update(mockedData.r1.copyWith(no: '123')), throwsForbidden);
        await expectLater(update(mockedData.ageCategoryAJuniors.copyWith(name: 'Changed')), throwsForbidden);
      });
    });

    test('Team match can be edited, but not deleted', () async {
      await permit(teamMatch: match);
      await update(match.copyWith(comment: 'Changed'));
      await update(match.home.copyWith(classificationPoints: 12));
      await expectLater(delete(match), throwsForbidden);
      await expectLater(update(match.home.team.copyWith(name: 'Changed')), throwsForbidden);
      await expectLater(update(mockedData.r1.copyWith(no: '123')), throwsForbidden);
    });

    test('Organization can manage everything below, but not delete user accounts', () async {
      await permit(organization: organization);
      await update(mockedData.organization2.copyWith(name: 'Changed'));
      await update(mockedData.wc57.copyWith(weight: 58));
      await update(competition.copyWith(name: 'Changed'));
      await delete(mockedData.b1);
      await delete(mockedData.p6);

      final securedUser = await SecuredUserController().getSingle(user.id!, obfuscate: false);
      await SecuredUserController().updateSingle(securedUser.copyWith(person: mockedData.p7));
      await expectLater(delete(mockedData.p7), throwsForbidden);
      await expectLater(update(foreignOrganization.copyWith(name: 'Changed')), throwsForbidden);
    });

    test('Generating and reordering bouts requires to edit the event', () async {
      final foreignCompetition = competition.copyWithId(
        await ShelfController.getControllerFromDataType(Competition)!.createSingle(competition.copyWith(id: null)),
      );
      final instance = await server.init();
      final apiUrl = 'http://${instance.address.address}:${instance.port}/api';
      try {
        final headers = await getAuthHeaders(apiUrl, username: 'scoped', password: 'scoped');
        Future<int> generate(DataObject event, {bool signedIn = true}) async => (await http.post(
          Uri.parse('$apiUrl/${event.tableName}/${event.id}/bouts/generate'),
          headers: signedIn ? headers : null,
        )).statusCode;
        Future<int> reorder(DataObject single, {required DataObject filter}) async => (await http.post(
          Uri.parse('$apiUrl/${single.tableName}/${single.id}/reorder').replace(
            queryParameters: {
              'filterTypes': jsonEncode([filter.tableName]),
              'filterIds': jsonEncode([filter.id]),
            },
          ),
          headers: headers,
          body: '1',
        )).statusCode;

        final weightCategory = mockedData.competitionWeightCategory;
        expect(await generate(match, signedIn: false), 401);
        expect(await generate(match), 403);
        expect(await generate(weightCategory), 403);
        expect(await reorder(mockedData.tmb1, filter: match), 403);
        expect(await reorder(weightCategory, filter: competition), 403);

        await permit(teamMatch: match);
        expect(await reorder(mockedData.tmb1, filter: match), 200);
        expect((await read<TeamMatchBout>(mockedData.tmb1.id!)).pos, 1);
        expect(await generate(match), 200);
        expect(await generate(weightCategory), 403);

        await permit(competition: competition);
        expect(await reorder(weightCategory, filter: competition), 200);
        expect(await reorder(weightCategory, filter: foreignCompetition), 403);
        // Other lists could contain the entities of other competitions.
        expect(await reorder(mockedData.competitionAgeCategory, filter: mockedData.ageCategoryAJuniors), 400);
        expect(await generate(weightCategory), 200);
      } finally {
        await instance.close(force: true);
      }
    });

    test('Returns the effective privilege on an entity', () async {
      final instance = await server.init();
      final address = 'http://${instance.address.address}:${instance.port}/api';
      try {
        final headers = await getAuthHeaders(address, username: 'scoped', password: 'scoped');
        Future<void> expectPrivilege(DataObject entity, UserPrivilege privilege, {Map<String, String>? auth}) async {
          final path = '${entity.tableName}/${entity.id}/privilege';
          final res = await http.get(Uri.parse('$address/$path'), headers: auth ?? headers);
          expect(res.statusCode, 200, reason: res.body);
          expect(jsonDecode(res.body), privilege.name, reason: path);
        }

        final leagueWeightClass = mockedData.leagueWc57.weightClass;
        await expectPrivilege(homeClub, UserPrivilege.none);
        await permit(club: homeClub, privilege: UserPrivilege.admin);
        await permit(club: guestClub, privilege: UserPrivilege.read);
        await permit(competition: competition);
        await expectPrivilege(homeClub, UserPrivilege.admin);
        await expectPrivilege(mockedData.r1, UserPrivilege.admin);
        await expectPrivilege(match, UserPrivilege.admin);
        await expectPrivilege(guestClub, UserPrivilege.read);
        await expectPrivilege(competition, UserPrivilege.write);
        await expectPrivilege(leagueWeightClass, UserPrivilege.none);
        await expectPrivilege(organization, UserPrivilege.none);
        await expectPrivilege(homeClub, UserPrivilege.none, auth: {});
        await expectPrivilege(organization, UserPrivilege.admin, auth: await getAuthHeaders(address));
      } finally {
        await instance.close(force: true);
      }
    });

    test('Any scoped write permission reveals personal data', () async {
      final instance = await server.init();
      final address = '${instance.address.address}:${instance.port}';
      try {
        final headers = await getAuthHeaders('http://$address/api', username: 'scoped', password: 'scoped');
        // A member of another club
        final person = mockedData.p5;
        var updates = 0;
        Future<void> expectRevealed(bool isRevealed) async {
          final matcher = isRevealed ? contains(person.prename) : isNot(contains(person.prename));
          for (final path in ['person/${person.id}', 'persons', 'membership/${mockedData.b1.id}', 'search?like=Meg']) {
            final res = await http.get(Uri.parse('http://$address/api/$path'), headers: headers);
            expect(res.statusCode, 200, reason: res.body);
            expect(res.body, matcher, reason: path);
          }
          // The permissions of a connection are read when signing in, so connect again.
          final messages = <String>[];
          final webSocket = await WebSocket.connect('ws://$address/ws');
          webSocket.listen((message) => messages.add(message as String));
          webSocket.add(jsonEncode(headers));
          await Future.delayed(const Duration(milliseconds: 500));
          // Unchanged entities are not saved and broadcast.
          updates++;
          await controllerOf<Person>().updateWithAccess(
            person.copyWith(imageUri: 'https://example.org/$updates.png'),
            access: AccessControl(admin),
          );
          await Future.delayed(const Duration(milliseconds: 500));
          expect(messages, isNotEmpty);
          expect(messages.join(), matcher);
          await webSocket.close();
        }

        await expectRevealed(false);
        await permit(club: homeClub, privilege: UserPrivilege.read);
        await expectRevealed(false);
        await permit(teamMatch: match);
        await expectRevealed(true);
      } finally {
        await instance.close(force: true);
      }
    });

    test('Scoped read permission reveals personal data within the requested entity', () async {
      final instance = await server.init();
      final address = '${instance.address.address}:${instance.port}';
      try {
        final headers = await getAuthHeaders('http://$address/api', username: 'scoped', password: 'scoped');
        final member = mockedData.tmb1.bout.r!.membership;
        final opponent = mockedData.tmb1.bout.b!.membership;
        expect((member.club, opponent.club), (homeClub, guestClub));
        final memberName = member.person.prename;
        final opponentName = opponent.person.prename;

        Future<String> get(String path) async {
          final res = await http.get(Uri.parse('http://$address/api/$path'), headers: headers);
          expect(res.statusCode, 200, reason: res.body);
          return res.body;
        }

        Future<void> expectNames(String path, {required bool member, required bool opponent}) async {
          final body = await get(path);
          expect(body, member ? contains(memberName) : isNot(contains(memberName)), reason: path);
          expect(body, opponent ? contains(opponentName) : isNot(contains(opponentName)), reason: path);
        }

        final matchBouts = 'team_match/${match.id}/team_match_bouts';
        await expectNames(matchBouts, member: false, opponent: false);

        await permit(club: homeClub, privilege: UserPrivilege.read);
        await expectNames('club/${homeClub.id}/memberships', member: true, opponent: false);
        await expectNames('club/${guestClub.id}/memberships', member: false, opponent: false);
        await expectNames('person/${member.person.id}', member: true, opponent: false);
        await expectNames('person/${opponent.person.id}', member: false, opponent: false);
        // Opponents are visible within the match.
        await expectNames(matchBouts, member: true, opponent: true);
        await expectNames('bout/${mockedData.tmb1.bout.id}', member: true, opponent: true);
        // Lists without a specific entity
        await expectNames('persons', member: false, opponent: false);
        await expectNames('search?like=$memberName', member: false, opponent: false);
        await expectNames('search?like=$memberName&org=${organization.id}', member: false, opponent: false);
        await expectLater(update(homeClub.copyWith(name: 'Changed')), throwsForbidden);

        final messages = <String>[];
        final webSocket = await WebSocket.connect('ws://$address/ws');
        webSocket.listen((message) => messages.add(message as String));
        webSocket.add(jsonEncode(headers));
        await Future.delayed(const Duration(milliseconds: 500));
        Future<String> broadcastOf<T extends DataObject>(T single) async {
          messages.clear();
          broadcastUpdateSingle<T>(
            (obfuscate) async => await controllerOf<T>().getSingle(single.id!, obfuscate: obfuscate) as T,
            id: single.id!,
          );
          await Future.delayed(const Duration(milliseconds: 500));
          expect(messages, isNotEmpty);
          return messages.join();
        }

        expect(await broadcastOf(mockedData.tmb1), contains(opponentName));
        expect(await broadcastOf(member), contains(memberName));
        expect(await broadcastOf(opponent), isNot(contains(opponentName)));
        // The connection keeps the permissions, but not the relations.
        await controllerOf<Membership>().updateSingle(opponent.copyWith(club: homeClub));
        expect(await broadcastOf(opponent), contains(opponentName));
        await webSocket.close();

        await permit(organization: organization, privilege: UserPrivilege.read);
        await expectNames('search?like=$memberName&org=${organization.id}', member: true, opponent: false);
        await expectNames('person/${opponent.person.id}', member: false, opponent: true);
      } finally {
        await instance.close(force: true);
      }
    });

    test('Is enforced via REST, while the WebSocket only pushes', () async {
      final instance = await server.init();
      final address = '${instance.address.address}:${instance.port}';
      try {
        final headers = await getAuthHeaders('http://$address/api', username: 'scoped', password: 'scoped');
        Future<int> post(Club club) async =>
            (await postOrPut('http://$address/api/club', club, headers: headers)).statusCode;

        final anonymousRes = await http.delete(Uri.parse('http://$address/api/club/${homeClub.id}'));
        expect(anonymousRes.statusCode, 401);
        expect(await post(homeClub.copyWith(name: 'REST')), 403);
        await permit(club: homeClub);
        expect(await post(homeClub.copyWith(name: 'REST')), 200);
        expect((await read<Club>(homeClub.id!)).name, 'REST');
        expect(await post(guestClub.copyWith(name: 'REST')), 403);
        final deleteRes = await http.delete(Uri.parse('http://$address/api/club/${homeClub.id}'), headers: headers);
        expect(deleteRes.statusCode, 403);
        expect((await read<Club>(guestClub.id!)).name, guestClub.name);

        final webSocket = await WebSocket.connect('ws://$address/ws');
        final updates = webSocket.map((message) => jsonDecode(message as String) as Map<String, dynamic>);
        final clubUpdate = updates.firstWhere((json) => json['tableName'] == Club.cTableName && json['isMany'] != true);
        webSocket.add(jsonEncode(headers));
        await Future.delayed(const Duration(milliseconds: 500));
        // Only the authorization is accepted, data is written via REST.
        webSocket.add(jsonEncode(singleToJson(homeClub.copyWith(name: 'WebSocket'), Club, CRUD.update)));
        await Future.delayed(const Duration(milliseconds: 500));
        expect((await read<Club>(homeClub.id!)).name, 'REST');
        expect(await post(homeClub.copyWith(name: 'Pushed')), 200);
        expect((await clubUpdate.timeout(const Duration(seconds: 10)))['data']['name'], 'Pushed');
        await webSocket.close();
      } finally {
        await instance.close(force: true);
      }
    });
  });
}
