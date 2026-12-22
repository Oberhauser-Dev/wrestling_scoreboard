import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/database_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/routes/api_route.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

void main() {
  group('User privilege', () {
    late PostgresDb db;
    late SecuredUser user;

    setUp(() async {
      db = PostgresDb();
      await db.open();
      await db.reset();
      user = await SecuredUserController().createSingleReturn(
        User(username: 'writer', password: 'writer', createdAt: DateTime(2024)).toSecuredUser(),
      );
    });

    tearDown(() async {
      await db.close();
    });

    /// Replaces the global permission of the user.
    Future<AccessControl> accessWith(UserPrivilege privilege) async {
      final controller = UserPermissionController();
      final permissions = await controller.getMany(
        conditions: ['user_id = @userId'],
        substitutionValues: {'userId': user.id},
        obfuscate: false,
      );
      for (final permission in permissions) {
        await controller.deleteSingle(permission.id!);
      }
      await controller.createSingle(UserPermission(user: user.toUser(), privilege: privilege, isGlobal: true));
      return AccessControl(user.toUser());
    }

    test('Accounts have no generic routes', () async {
      // They are only changed via the routes of users, see user_test.dart, so their credentials never leave the server.
      final router = ApiRoute().router;
      for (final (method, route) in [
        ('GET', '${SecuredUser.cTableName}s'),
        ('GET', '${SecuredUser.cTableName}/${user.id}'),
        ('POST', SecuredUser.cTableName),
        ('PUT', '${SecuredUser.cTableName}/${user.id}'),
        ('DELETE', '${SecuredUser.cTableName}/${user.id}'),
      ]) {
        final response = await router.call(Request(method, Uri.parse('http://localhost/$route')));
        expect(response.statusCode, 404, reason: '$method $route');
      }
    });

    test('Requests for all data require the global privilege', () async {
      // Their handlers check it themselves, so test each of them.
      final organization = await OrganizationController().createSingleReturn(const Organization(name: 'Org'));
      Request post(String path, [String body = '']) => Request('POST', Uri.parse('http://localhost/$path'), body: body);
      final orgId = '${organization.id}';
      final database = DatabaseController();
      final users = SecuredUserController();
      final requests = <(UserPrivilege, Future<Response> Function(AccessControl access))>[
        (UserPrivilege.admin, (access) => database.export(Request('GET', Uri.parse('http://localhost/')), access)),
        (UserPrivilege.admin, (access) => database.reset(post('database/reset'), access)),
        (UserPrivilege.admin, (access) => database.restore(post('database/restore'), access)),
        (UserPrivilege.admin, (access) => database.restorePrepopulated(post('database/restore_default'), access)),
        (UserPrivilege.admin, (access) => users.getRequestSingle(post('user/${user.id}'), access, '${user.id}')),
        (UserPrivilege.admin, (access) => users.postRequestSingle(post('user'), access)),
        (UserPrivilege.admin, (access) => users.putRequestSingle(post('user/${user.id}'), access, '${user.id}')),
        (UserPrivilege.admin, (access) => users.deleteRequestSingle(post('user/${user.id}'), access, '${user.id}')),
        (UserPrivilege.write, (access) => PersonController().postMerge(post('persons/merge', '[]'), access)),
        (UserPrivilege.write, (access) => OrganizationController().postImport(post('import'), access, orgId)),
        (
          UserPrivilege.write,
          (access) => OrganizationController().postCheckCredentials(post('check_credentials'), access, orgId),
        ),
      ];
      for (final (index, (privilege, request)) in requests.indexed) {
        final below = UserPrivilege.values[privilege.index - 1];
        await expectLater(request(await accessWith(below)), throwsA(isA<ForbiddenException>()), reason: '$index');
        await expectLater(request(AccessControl(null)), throwsA(isA<UnauthorizedException>()), reason: '$index');
      }
      expect(await SecuredUserController().getSingleByUsername('writer'), isNotNull);
    });

    test('Entities without further restriction require write privilege', () async {
      final organization = await OrganizationController().createSingleReturn(const Organization(name: 'Before'));
      final updated = organization.copyWith(name: 'After');

      await expectLater(
        OrganizationController().updateWithAccess(updated, access: await accessWith(UserPrivilege.read)),
        throwsA(isA<ForbiddenException>()),
      );
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'Before');

      await OrganizationController().updateWithAccess(updated, access: await accessWith(UserPrivilege.write));
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'After');
    });
  });
}
