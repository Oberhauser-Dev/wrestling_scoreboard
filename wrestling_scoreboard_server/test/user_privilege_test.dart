import 'package:test/test.dart';
import 'package:wrestling_scoreboard_common/common.dart';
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

    test('Writer cannot create, update or delete users', () async {
      final newUser = User(
        username: 'other',
        password: 'other',
        createdAt: DateTime(2024),
        privilege: UserPrivilege.admin,
      ).toSecuredUser();
      await expectLater(
        handleSingle<SecuredUser>(operation: CRUD.create, single: newUser, privilege: UserPrivilege.write),
        throwsNotAllowed,
      );
      expect(await SecuredUserController().getSingleByUsername('other'), isNull);

      await expectLater(
        handleSingle<SecuredUser>(
          operation: CRUD.update,
          single: user.copyWith(privilege: UserPrivilege.admin),
          privilege: UserPrivilege.write,
        ),
        throwsNotAllowed,
      );
      expect(await getCurrentPrivilege(), UserPrivilege.write);

      await expectLater(
        handleSingle<SecuredUser>(operation: CRUD.delete, single: user, privilege: UserPrivilege.write),
        throwsNotAllowed,
      );
      expect(await SecuredUserController().getSingleByUsername('writer'), isNotNull);
    });

    test('Writer cannot create, update or delete users via raw data', () async {
      for (final operation in [CRUD.create, CRUD.update, CRUD.delete]) {
        await expectLater(
          handleSingleRaw<SecuredUser>(
            operation: operation,
            single: {'id': user.id, 'privilege': UserPrivilege.admin.name},
            privilege: UserPrivilege.write,
          ),
          throwsNotAllowed,
          reason: operation.name,
        );
      }
      expect(await getCurrentPrivilege(), UserPrivilege.write);
    });

    test('Admin can update users', () async {
      await handleSingle<SecuredUser>(
        operation: CRUD.update,
        single: user.copyWith(privilege: UserPrivilege.admin),
        privilege: UserPrivilege.admin,
      );
      expect(await getCurrentPrivilege(), UserPrivilege.admin);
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
