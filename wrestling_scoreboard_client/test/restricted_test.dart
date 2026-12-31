import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wrestling_scoreboard_client/mocks/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/mocks/services/network/data_manager.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/services/network/data_manager.dart';
import 'package:wrestling_scoreboard_client/view/widgets/auth.dart';
import 'package:wrestling_scoreboard_common/common.dart';

const _organization = Organization(id: 1, name: 'Organization');
const _ownClub = Club(id: 1, name: 'Own', organization: _organization);
const _otherClub = Club(id: 2, name: 'Other', organization: _organization);

class _ScopedDataManager extends MockDataManager {
  final UserPrivilege? globalPrivilege;
  final UserPrivilege? scopedPrivilege;
  final requests = <String>[];

  _ScopedDataManager(this.globalPrivilege, {this.scopedPrivilege = UserPrivilege.write});

  @override
  Future<User?> getUser() async => globalPrivilege == null ? null : User(username: 'scoped', createdAt: DateTime(2024));

  /// Like the server, there is no global permission for [UserPrivilege.none].
  @override
  Future<List<UserPermission>> getUserPermissions() async => [
    if (globalPrivilege case final privilege? when privilege > UserPrivilege.none)
      UserPermission(user: (await getUser())!, privilege: privilege, isGlobal: true),
    if (scopedPrivilege != null) UserPermission(user: (await getUser())!, privilege: scopedPrivilege!, club: _ownClub),
  ];

  @override
  Future<UserPrivilege> getPrivilege({required String tableName, required int id}) async {
    requests.add('$tableName/$id');
    // Like the server, as global privileges are never requested.
    return tableName == Club.cTableName && id == 1 ? scopedPrivilege ?? UserPrivilege.none : UserPrivilege.none;
  }
}

class _ScopedDataManagerNotifier extends MockDataManagerNotifier {
  final DataManager dataManager;

  _ScopedDataManagerNotifier(this.dataManager);

  @override
  Future<DataManager> build() async => dataManager;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<List<String>> pumpButtons(WidgetTester tester, _ScopedDataManager dataManager) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dataManagerProvider.overrideWith(() => _ScopedDataManagerNotifier(dataManager))],
        child: const MaterialApp(
          home: Column(
            children: [
              Restricted(child: Text('global')),
              Restricted(entity: _ownClub, child: Text('own')),
              Restricted(entity: _otherClub, child: Text('other')),
              Restricted(entity: _ownClub, privilege: UserPrivilege.admin, child: Text('admin')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widgetList<Text>(find.byType(Text)).map((text) => text.data!).toList();
  }

  testWidgets('Restricted considers scoped permissions on the entity', (tester) async {
    final dataManager = _ScopedDataManager(UserPrivilege.none);
    expect(await pumpButtons(tester, dataManager), ['own']);
    expect(dataManager.requests.toSet(), {'club/1', 'club/2'});
  });

  testWidgets('Restricted requests the privilege on an entity only once', (tester) async {
    // Both the write and the admin privilege are checked on the own club.
    final dataManager = _ScopedDataManager(UserPrivilege.none, scopedPrivilege: UserPrivilege.admin);
    expect(await pumpButtons(tester, dataManager), ['own', 'admin']);
    expect(dataManager.requests, unorderedEquals(['club/1', 'club/2']));
  });

  testWidgets('Restricted keeps the global privilege', (tester) async {
    final writer = _ScopedDataManager(UserPrivilege.write);
    expect(await pumpButtons(tester, writer), ['global', 'own', 'other']);
    expect(writer.requests, isEmpty);
  });

  testWidgets('Restricted does not request privileges, which are not granted by any scoped permission', (tester) async {
    final user = _ScopedDataManager(UserPrivilege.none, scopedPrivilege: null);
    expect(await pumpButtons(tester, user), isEmpty);
    expect(user.requests, isEmpty);
  });

  testWidgets('Restricted requests the privileges of scoped readers', (tester) async {
    // A scoped read permission may be effective on the entities, so it has to be requested.
    final reader = _ScopedDataManager(UserPrivilege.none, scopedPrivilege: UserPrivilege.read);
    expect(await pumpButtons(tester, reader), isEmpty);
    expect(reader.requests.toSet(), {'club/1', 'club/2'});
  });

  testWidgets('Restricted does not request privileges of anonymous users', (tester) async {
    final anonymous = _ScopedDataManager(null);
    expect(await pumpButtons(tester, anonymous), isEmpty);
    expect(anonymous.requests, isEmpty);
  });

  testWidgets('Restricted does not request privileges of global admins', (tester) async {
    final admin = _ScopedDataManager(UserPrivilege.admin);
    expect(await pumpButtons(tester, admin), ['global', 'own', 'other', 'admin']);
    expect(admin.requests, isEmpty);
  });
}
