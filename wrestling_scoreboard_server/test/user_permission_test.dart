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

      await createMockedData(db, mockedData);

      user = await createUser('writer');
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

    Future<http.Response> post(UserPermission permission, {required Map<String, String> headers}) =>
        postOrPut('$apiUrl/${UserPermission.cTableName}', permission, headers: headers);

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
        final res = await post(permission, headers: adminHeaders);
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
      expect(
        (await post(clubPermission.copyWith(privilege: UserPrivilege.admin), headers: adminHeaders)).statusCode,
        200,
      );
      expect((await getMany('club/${club.id}/user_permissions')).single.privilege, UserPrivilege.admin);

      final deleteRes = await http.delete(
        Uri.parse('$apiUrl/user_permission/${clubPermission.id}'),
        headers: adminHeaders,
      );
      expect(deleteRes.body, 'true');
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
      Future<int> updateClub() async => (await postOrPut(
        '$apiUrl/${Club.cTableName}',
        club.copyWith(name: 'Changed'),
        headers: otherHeaders,
      )).statusCode;
      expect(await updateClub(), 403);

      final res = await post(
        UserPermission(user: other, privilege: UserPrivilege.write, isGlobal: true),
        headers: adminHeaders,
      );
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

    test('Users receive only their own permissions', () async {
      final uri = Uri.parse('$apiUrl/auth/user/user_permissions');
      final otherUser = await createUser('other');
      final writerHeaders = await getAuthHeaders(apiUrl, username: 'writer', password: 'writer');
      final otherHeaders = await getAuthHeaders(apiUrl, username: 'other', password: 'other');

      await post(
        UserPermission(user: user, privilege: UserPrivilege.write, club: club),
        headers: adminHeaders,
      );
      await post(
        UserPermission(user: otherUser, privilege: UserPrivilege.admin, club: club),
        headers: adminHeaders,
      );
      await post(
        UserPermission(user: otherUser, privilege: UserPrivilege.read, competition: competition),
        headers: adminHeaders,
      );

      Future<Iterable<(String, UserPrivilege, DataObject?)>> requestOwnPermissions(Map<String, String> headers) async {
        final res = await http.get(uri, headers: headers);
        expect(res.statusCode, 200, reason: res.body);
        return (jsonDecode(res.body) as List)
            .map((e) => UserPermission.fromJson(e))
            .map((permission) => (permission.user.username, permission.privilege, permission.scope));
      }

      expect(await requestOwnPermissions(writerHeaders), [
        ('writer', UserPrivilege.write, null),
        ('writer', UserPrivilege.write, club),
      ]);
      expect(await requestOwnPermissions(otherHeaders), [
        ('other', UserPrivilege.admin, club),
        ('other', UserPrivilege.read, competition),
      ]);
      expect(await requestOwnPermissions(adminHeaders), [('admin', UserPrivilege.admin, null)]);
      expect(await requestOwnPermissions({}), isEmpty);
    });

    test('Reject invalid permissions', () async {
      final valid = UserPermission(user: user, privilege: UserPrivilege.write, club: club);
      expect((await post(valid, headers: adminHeaders)).statusCode, 200);

      for (final (reason, invalid) in [
        ('No scope', UserPermission(user: user, privilege: UserPrivilege.write)),
        ('Global with scope', valid.copyWith(isGlobal: true)),
        ('Second global permission', UserPermission(user: user, privilege: UserPrivilege.read, isGlobal: true)),
        ('Two scopes', valid.copyWith(organization: organization)),
        ('No privilege', UserPermission(user: user, privilege: UserPrivilege.none, organization: organization)),
        ('Duplicate scope', valid.copyWith(privilege: UserPrivilege.read)),
      ]) {
        expect((await post(invalid, headers: adminHeaders)).statusCode, 400, reason: reason);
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
