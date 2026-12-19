import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_common/src/mocked_data.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/server.dart' as server;
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

import 'common.dart';

void main() {
  group('UserPermission', () {
    final mockedData = MockedData();
    final organization = mockedData.getOrganizations().first;
    final club = mockedData.getClubs().first;
    final competition = mockedData.getCompetitions().first;
    final teamMatch = mockedData.getTeamMatches().first;

    late PostgresDb db;
    late HttpServer instance;
    late String apiUrl;
    late Map<String, String> adminHeaders;
    late User user;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();

      const scopeDataTypes = [
        BoutConfig,
        Organization,
        Division,
        League,
        Club,
        Competition,
        Team,
        TeamClubAffiliation,
        TeamLineup,
        TeamMatch,
      ];
      for (final dataType in scopeDataTypes) {
        await ShelfController.getControllerFromDataType(dataType)!.createMany(mockedData.getByType(dataType));
      }

      user = (await SecuredUserController().createSingleReturn(
        User(username: 'writer', password: 'writer', createdAt: DateTime(2024)).toSecuredUser(),
      )).toUser();
      await UserPermissionController().createSingle(
        UserPermission(user: user, privilege: UserPrivilege.write, isGlobal: true),
      );

      instance = await server.init();
      apiUrl = 'http://${instance.address.address}:${instance.port}/api';
      adminHeaders = await getAuthHeaders(apiUrl);
    });

    tearDown(() async {
      await instance.close(force: true);
      await db.close();
    });

    Future<http.Response> post(UserPermission permission, {Map<String, String>? headers}) => http.post(
      Uri.parse('$apiUrl/${UserPermission.cTableName}'),
      headers: headers ?? adminHeaders,
      body: jsonEncode(singleToJson(permission, UserPermission, permission.id == null ? CRUD.create : CRUD.update)),
    );

    /// The password is the same as the [username].
    Future<User> createUser(String username) async => (await SecuredUserController().createSingleReturn(
      User(username: username, password: username, createdAt: DateTime(2024)).toSecuredUser(),
    )).toUser();

    Future<List<UserPermission>> getMany(String path) async {
      final res = await http.get(Uri.parse('$apiUrl/$path'), headers: adminHeaders);
      expect(res.statusCode, 200, reason: res.body);
      // Credentials of the user must not be exposed.
      expect(res.body, isNot(contains('passwordHash')));
      expect(res.body, isNot(contains('salt')));
      return (jsonDecode(res.body) as List).map((e) => UserPermission.fromJson(e)).toList();
    }

    test('Admin can manage permissions of every scope', () async {
      final permissions = [
        UserPermission(user: user, privilege: UserPrivilege.read, organization: organization),
        UserPermission(user: user, privilege: UserPrivilege.write, club: club),
        UserPermission(user: user, privilege: UserPrivilege.admin, competition: competition),
        UserPermission(user: user, privilege: UserPrivilege.write, teamMatch: teamMatch),
      ];
      for (final permission in permissions) {
        final res = await post(permission);
        expect(res.statusCode, 200, reason: res.body);
        final id = jsonDecode(res.body) as int;

        final scope = permission.scope!;
        final ofScope = await getMany('${scope.tableName}/${scope.id}/user_permissions');
        expect(ofScope.single.id, id);
        expect(ofScope.single.user.username, 'writer');
        expect(ofScope.single.privilege, permission.privilege);
        expect(ofScope.single.scope?.tableName, scope.tableName);
        expect(ofScope.single.scope?.id, scope.id);
      }

      final ofUser = await getMany('${User.cTableName}/${user.id}/user_permissions');
      // Including the global one
      expect(ofUser, hasLength(permissions.length + 1));

      final clubPermission = ofUser.singleWhere((p) => p.club != null);
      expect((await post(clubPermission.copyWith(privilege: UserPrivilege.admin))).statusCode, 200);
      expect((await getMany('club/${club.id}/user_permissions')).single.privilege, UserPrivilege.admin);

      final deleteRes = await http.delete(
        Uri.parse('$apiUrl/user_permission/${clubPermission.id}'),
        headers: adminHeaders,
      );
      expect(deleteRes.body, 'true');
      expect(await getMany('club/${club.id}/user_permissions'), isEmpty);
    });

    test('Admin can read and delete a single user', () async {
      final uri = Uri.parse('$apiUrl/${User.cTableName}/${user.id}');
      await post(UserPermission(user: user, privilege: UserPrivilege.write, club: club));

      expect((await http.get(uri)).statusCode, 401);
      expect((await http.delete(uri)).statusCode, 401);
      final res = await http.get(uri, headers: adminHeaders);
      expect(res.statusCode, 200, reason: res.body);
      expect(User.fromJson(jsonDecode(res.body)).username, 'writer');

      final deleteRes = await http.delete(uri, headers: adminHeaders);
      expect(deleteRes.statusCode, 200, reason: deleteRes.body);
      expect((await http.get(uri, headers: adminHeaders)).statusCode, 404);
      // The permissions are deleted together with the user.
      expect(await getMany('club/${club.id}/user_permissions'), isEmpty);
    });

    test('Only admins can access permissions', () async {
      final permission = UserPermission(user: user, privilege: UserPrivilege.write, organization: organization);
      final id = await UserPermissionController().createSingle(permission);

      final writerHeaders = await getAuthHeaders(apiUrl, username: 'writer', password: 'writer');
      for (final (headers, statusCode) in [(writerHeaders, 403), (<String, String>{}, 401)]) {
        for (final path in [
          'user_permissions',
          'user_permission/$id',
          'organization/${organization.id}/user_permissions',
          'user/${user.id}/user_permissions',
        ]) {
          final res = await http.get(Uri.parse('$apiUrl/$path'), headers: headers);
          expect(res.statusCode, statusCode, reason: path);
        }
        final newPermission = UserPermission(user: user, privilege: UserPrivilege.admin, club: club);
        expect((await post(newPermission, headers: headers)).statusCode, statusCode);
        final deleteRes = await http.delete(Uri.parse('$apiUrl/user_permission/$id'), headers: headers);
        expect(deleteRes.statusCode, statusCode);
      }
      final scoped = (await UserPermissionController().getMany(obfuscate: false)).where((p) => p.scope != null);
      expect(scoped.single.id, id);
    });

    test('Global permissions are managed like scoped ones', () async {
      final other = await createUser('other');
      final otherHeaders = await getAuthHeaders(apiUrl, username: 'other', password: 'other');
      Future<int> updateClub() async => (await http.post(
        Uri.parse('$apiUrl/${Club.cTableName}'),
        headers: otherHeaders,
        body: jsonEncode(singleToJson(club.copyWith(name: 'Changed'), Club, CRUD.update)),
      )).statusCode;
      expect(await updateClub(), 403);

      final res = await post(UserPermission(user: other, privilege: UserPrivilege.write, isGlobal: true));
      expect(res.statusCode, 200, reason: res.body);
      final global = (await getMany('user/${other.id}/user_permissions')).single;
      expect(
        (global.isGlobal, global.scope, global.scopeType, global.privilege),
        (true, null, PermissionScopeType.global, UserPrivilege.write),
      );
      expect(await updateClub(), 200);

      final deleteRes = await http.delete(Uri.parse('$apiUrl/user_permission/${global.id}'), headers: adminHeaders);
      expect(deleteRes.statusCode, 200, reason: deleteRes.body);
      expect(await updateClub(), 403);
    });

    test('Users can only read their own permissions', () async {
      final uri = Uri.parse('$apiUrl/auth/user/user_permissions');
      final otherUser = await createUser('other');
      final writerHeaders = await getAuthHeaders(apiUrl, username: 'writer', password: 'writer');
      final otherHeaders = await getAuthHeaders(apiUrl, username: 'other', password: 'other');

      await post(UserPermission(user: user, privilege: UserPrivilege.write, club: club));
      await post(UserPermission(user: otherUser, privilege: UserPrivilege.admin, club: club));
      await post(UserPermission(user: otherUser, privilege: UserPrivilege.read, competition: competition));

      Future<Iterable<(String, UserPrivilege, DataObject?)>> getOwn(Map<String, String> headers) async {
        final res = await http.get(uri, headers: headers);
        expect(res.statusCode, 200, reason: res.body);
        return (jsonDecode(res.body) as List)
            .map((e) => UserPermission.fromJson(e))
            .map((permission) => (permission.user.username, permission.privilege, permission.scope));
      }

      expect(await getOwn(writerHeaders), [
        ('writer', UserPrivilege.write, null),
        ('writer', UserPrivilege.write, club),
      ]);
      expect(await getOwn(otherHeaders), [
        ('other', UserPrivilege.admin, club),
        ('other', UserPrivilege.read, competition),
      ]);
      expect(await getOwn(adminHeaders), [('admin', UserPrivilege.admin, null)]);
      expect(await getOwn({}), isEmpty);
    });

    test('Scoped admins can manage permissions within their scope', () async {
      final scopedAdmin = await createUser('scoped');
      final headers = await getAuthHeaders(apiUrl, username: 'scoped', password: 'scoped');
      final otherClub = mockedData.getClubs().last;
      expect(otherClub, isNot(club));

      Future<int> getStatus(String path) async =>
          (await http.get(Uri.parse('$apiUrl/$path'), headers: headers)).statusCode;

      final own = UserPermission(user: scopedAdmin, privilege: UserPrivilege.write, club: club);
      final ownId = jsonDecode((await post(own)).body) as int;
      final ofClub = UserPermission(user: user, privilege: UserPrivilege.admin, club: club);
      final ofMatch = UserPermission(user: user, privilege: UserPrivilege.write, teamMatch: teamMatch);

      // Having write permission is not sufficient
      expect((await post(ofClub, headers: headers)).statusCode, 403);
      expect(
        (await post(
          own.copyWith(id: ownId, privilege: UserPrivilege.admin),
          headers: headers,
        )).statusCode,
        403,
      );
      expect(await getStatus('club/${club.id}/user_permissions'), 403);
      expect(await getStatus('users'), 403);

      await post(own.copyWith(id: ownId, privilege: UserPrivilege.admin));

      // In the same scope, or below it
      for (final permission in [ofClub, ofMatch]) {
        final res = await post(permission, headers: headers);
        expect(res.statusCode, 200, reason: res.body);
        final saved = permission.copyWith(id: jsonDecode(res.body) as int);
        final scope = '${permission.scope!.tableName}/${permission.scope!.id}';
        expect(await getStatus('$scope/user_permissions'), 200);
        expect(await getStatus('user_permission/${saved.id}'), 200);

        // Permissions cannot be moved out of the scope
        final moved = saved.copyWith(club: null, teamMatch: null, organization: organization);
        expect((await post(moved, headers: headers)).statusCode, 403);
        expect((await post(saved.copyWith(privilege: UserPrivilege.read), headers: headers)).statusCode, 200);
        final uri = Uri.parse('$apiUrl/user_permission/${saved.id}');
        expect((await http.delete(uri, headers: headers)).statusCode, 200);
      }

      // Outside of the scope
      for (final permission in [
        UserPermission(user: scopedAdmin, privilege: UserPrivilege.read, organization: organization),
        UserPermission(user: scopedAdmin, privilege: UserPrivilege.read, club: otherClub),
        UserPermission(user: scopedAdmin, privilege: UserPrivilege.read, competition: competition),
      ]) {
        expect((await post(permission, headers: headers)).statusCode, 403);
        final id = jsonDecode((await post(permission.copyWith(user: user))).body) as int;
        final saved = permission.copyWith(id: id, user: user);
        final scope = '${permission.scope!.tableName}/${permission.scope!.id}';
        expect(await getStatus('$scope/user_permissions'), 403);
        expect(await getStatus('user_permission/$id'), 403);
        expect((await post(saved, headers: headers)).statusCode, 403);
        // Nor can they be taken over into the own scope
        final moved = saved.copyWith(organization: null, competition: null, club: club);
        expect((await post(moved, headers: headers)).statusCode, 403);
        final uri = Uri.parse('$apiUrl/user_permission/$id');
        expect((await http.delete(uri, headers: headers)).statusCode, 403);
      }
      for (final path in ['user_permissions', 'user/${user.id}/user_permissions']) {
        expect(await getStatus(path), 403, reason: path);
      }
    });

    test('Scoped admins can list users without credentials', () async {
      final person = mockedData.getPersons().first;
      await ShelfController.getControllerFromDataType(Person)!.createSingle(person);
      final membership = mockedData.getMemberships().firstWhere((m) => m.person == person);
      await ShelfController.getControllerFromDataType(Membership)!.createSingle(membership);
      await SecuredUserController().createSingle(
        User(
          username: 'private',
          password: 'private',
          email: 'private@example.com',
          person: person,
          createdAt: DateTime(2024),
        ).toSecuredUser(),
      );
      final scopedAdmin = await createUser('scoped');
      final headers = await getAuthHeaders(apiUrl, username: 'scoped', password: 'scoped');
      await post(UserPermission(user: scopedAdmin, privilege: UserPrivilege.admin, club: membership.club));

      final res = await http.get(Uri.parse('$apiUrl/users'), headers: headers);
      expect(res.statusCode, 200, reason: res.body);
      final users = (jsonDecode(res.body) as List).map((e) => User.fromJson(e)).toList();
      expect(users.map((user) => user.username), containsAll(['admin', 'writer', 'private', 'scoped']));
      final listed = users.singleWhere((user) => user.username == 'private');
      expect((listed.email, listed.person?.id), ('private@example.com', person.id));
      for (final hidden in ['passwordHash', 'salt']) {
        expect(res.body, isNot(contains(hidden)), reason: hidden);
      }

      for (final path in ['user/${user.id}']) {
        final res = await http.get(Uri.parse('$apiUrl/$path'), headers: headers);
        expect(res.statusCode, 403, reason: path);
      }
      expect((await http.get(Uri.parse('$apiUrl/users'))).statusCode, 401);
    });

    test('Live updates are only sent to admins of the scope', () async {
      for (final (username, scope) in [('scoped', club), ('foreign', mockedData.getClubs().last)]) {
        final admin = await createUser(username);
        await UserPermissionController().createSingle(
          UserPermission(user: admin, privilege: UserPrivilege.admin, club: scope),
        );
      }
      final messages = <String, List<String>>{};
      final webSockets = <WebSocket>[];
      for (final (name, headers) in [
        ('admin', adminHeaders),
        ('writer', await getAuthHeaders(apiUrl, username: 'writer', password: 'writer')),
        ('scoped', await getAuthHeaders(apiUrl, username: 'scoped', password: 'scoped')),
        ('foreign', await getAuthHeaders(apiUrl, username: 'foreign', password: 'foreign')),
        ('anonymous', null),
      ]) {
        final webSocket = await WebSocket.connect('${apiUrl.replaceFirst('http', 'ws').replaceFirst('/api', '')}/ws');
        final received = messages[name] = [];
        webSocket.listen((message) => received.add(message as String));
        if (headers != null) webSocket.add(jsonEncode(headers));
        webSockets.add(webSocket);
      }
      await Future.delayed(const Duration(milliseconds: 500));

      final permission = UserPermission(user: user, privilege: UserPrivilege.write, club: club);
      final id = jsonDecode((await post(permission)).body) as int;
      await post(permission.copyWith(id: id, privilege: UserPrivilege.read));
      await http.delete(Uri.parse('$apiUrl/user_permission/$id'), headers: adminHeaders);
      await Future.delayed(const Duration(milliseconds: 500));

      // Creating and deleting updates the lists of the user and the club, and updating the permission itself.
      expect(messages['admin'], hasLength(5));
      // The updated permission, and the list of the club, but not the one of the user.
      expect(messages['scoped'], hasLength(3));
      for (final name in ['writer', 'foreign', 'anonymous']) {
        expect(messages[name], isEmpty, reason: name);
      }
      for (final webSocket in webSockets) {
        await webSocket.close();
      }
    });

    test('Reject invalid permissions', () async {
      final valid = UserPermission(user: user, privilege: UserPrivilege.write, club: club);
      expect((await post(valid)).statusCode, 200);

      for (final (reason, invalid) in [
        ('No scope', UserPermission(user: user, privilege: UserPrivilege.write)),
        ('Global with scope', valid.copyWith(isGlobal: true)),
        ('Second global permission', UserPermission(user: user, privilege: UserPrivilege.read, isGlobal: true)),
        ('Two scopes', valid.copyWith(organization: organization)),
        ('No privilege', UserPermission(user: user, privilege: UserPrivilege.none, organization: organization)),
        ('Duplicate scope', valid.copyWith(privilege: UserPrivilege.read)),
      ]) {
        expect((await post(invalid)).statusCode, 400, reason: reason);
      }
      final ofUser = (await UserPermissionController().getMany(obfuscate: false)).where((p) => p.user.id == user.id);
      expect(ofUser.map((p) => p.scope), [null, club]);
    });

    test('Permissions are deleted together with their scope or user', () async {
      final controller = UserPermissionController();
      await controller.createSingle(UserPermission(user: user, privilege: UserPrivilege.write, teamMatch: teamMatch));
      await controller.createSingle(UserPermission(user: user, privilege: UserPrivilege.write, club: club));

      Future<Iterable<int?>> getScopeIdsOfUser() async =>
          (await controller.getMany(obfuscate: false)).where((p) => p.user.id == user.id).map((p) => p.scope?.id);

      await ShelfController.getControllerFromDataType(TeamMatch)!.deleteSingle(teamMatch.id!);
      expect(await getScopeIdsOfUser(), [null, club.id]);

      await SecuredUserController().deleteSingle(user.id!);
      expect(await getScopeIdsOfUser(), isEmpty);
    });
  });
}
