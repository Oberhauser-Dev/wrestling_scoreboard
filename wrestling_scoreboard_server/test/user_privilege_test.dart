import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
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

    final throwsNotAllowed = throwsA(isA<ForbiddenException>());

    test('Accounts cannot be changed via the generic path', () async {
      // Not even by admins, as they are only changed via the routes of users, see user_test.dart.
      final throwsInvalid = throwsA(isA<InvalidParameterException>());
      final access = await accessWith(UserPrivilege.admin);
      final newUser = User(username: 'other', password: 'other', createdAt: DateTime(2024)).toSecuredUser();
      for (final (operation, single) in [
        (CRUD.create, newUser),
        (CRUD.update, user.copyWith(username: 'changed')),
        (CRUD.delete, user),
      ]) {
        await expectLater(
          handleSingle<SecuredUser>(operation: operation, single: single, access: access),
          throwsInvalid,
          reason: operation.name,
        );
        await expectLater(
          handleSingleRaw<SecuredUser>(
            operation: operation,
            single: {'id': user.id, 'username': 'changed'},
            access: access,
          ),
          throwsInvalid,
          reason: operation.name,
        );
        await expectLater(
          handleSingle<User>(operation: operation, single: single.toUser(), access: access),
          throwsInvalid,
          reason: operation.name,
        );
      }
      expect(await SecuredUserController().getSingleByUsername('other'), isNull);
      expect((await SecuredUserController().getSingle(user.id!, obfuscate: false)).username, 'writer');
    });

    test('Entities without further restriction require write privilege', () async {
      final organization = await OrganizationController().createSingleReturn(const Organization(name: 'Before'));
      final updated = organization.copyWith(name: 'After');

      await expectLater(
        handleSingle<Organization>(
          operation: CRUD.update,
          single: updated,
          access: await accessWith(UserPrivilege.read),
        ),
        throwsNotAllowed,
      );
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'Before');

      await handleSingle<Organization>(
        operation: CRUD.update,
        single: updated,
        access: await accessWith(UserPrivilege.write),
      );
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'After');
    });
  });
}
