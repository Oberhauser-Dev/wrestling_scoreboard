import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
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
        User(
          username: 'writer',
          password: 'writer',
          createdAt: DateTime(2024),
          privilege: UserPrivilege.write,
        ).toSecuredUser(),
      );
    });

    tearDown(() async {
      await db.close();
    });

    final throwsNotAllowed = throwsA(
      isA<Exception>().having((e) => e.toString(), 'message', contains('Not allowed to perform')),
    );

    Future<UserPrivilege> getCurrentPrivilege() async =>
        (await SecuredUserController().getSingle(user.id!, obfuscate: false)).privilege;

    test('Accounts cannot be changed via the generic path', () async {
      // Not even by admins, as they are only changed via the routes of users, see user_test.dart.
      final throwsInvalid = throwsA(isA<InvalidParameterException>());
      final newUser = User(username: 'other', password: 'other', createdAt: DateTime(2024)).toSecuredUser();
      for (final (operation, single) in [
        (CRUD.create, newUser),
        (CRUD.update, user.copyWith(privilege: UserPrivilege.admin)),
        (CRUD.delete, user),
      ]) {
        await expectLater(
          handleSingle<SecuredUser>(operation: operation, single: single, privilege: UserPrivilege.admin),
          throwsInvalid,
          reason: operation.name,
        );
        await expectLater(
          handleSingleRaw<SecuredUser>(
            operation: operation,
            single: {'id': user.id, 'privilege': UserPrivilege.admin.name},
            privilege: UserPrivilege.admin,
          ),
          throwsInvalid,
          reason: operation.name,
        );
        await expectLater(
          handleSingle<User>(operation: operation, single: single.toUser(), privilege: UserPrivilege.admin),
          throwsInvalid,
          reason: operation.name,
        );
      }
      expect(await SecuredUserController().getSingleByUsername('other'), isNull);
      expect(await getCurrentPrivilege(), UserPrivilege.write);
    });

    test('Entities without further restriction require write privilege', () async {
      final organization = await OrganizationController().createSingleReturn(const Organization(name: 'Before'));
      final updated = organization.copyWith(name: 'After');

      await expectLater(
        handleSingle<Organization>(operation: CRUD.update, single: updated, privilege: UserPrivilege.read),
        throwsNotAllowed,
      );
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'Before');

      await handleSingle<Organization>(operation: CRUD.update, single: updated, privilege: UserPrivilege.write);
      expect((await OrganizationController().getSingle(organization.id!, obfuscate: false)).name, 'After');
    });
  });
}
