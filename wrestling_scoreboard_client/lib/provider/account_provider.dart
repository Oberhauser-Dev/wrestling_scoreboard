import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wrestling_scoreboard_client/provider/local_preferences_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/utils/provider.dart';
import 'package:wrestling_scoreboard_common/common.dart';

part 'account_provider.g.dart';

@Riverpod(keepAlive: true, dependencies: [DataManagerNotifier])
class UserNotifier extends _$UserNotifier {
  @override
  Raw<Future<User?>> build() async {
    // Setting the jwt token triggers rebuilding this provider, thus updating the user.
    final dataManager = await ref.watch(dataManagerProvider);
    return await dataManager.getUser();
  }

  Future<void> signUp(User user) async {
    final dataManager = await ref.read(dataManagerProvider);
    final token = await dataManager.signUp(user);
    await ref.read(jwtProvider.notifier).setState(token);
  }

  Future<void> signInPassword({required String username, required String password}) async {
    final dataManager = await ref.read(dataManagerProvider);
    final token = await dataManager.signIn(BasicAuthService(username: username, password: password));
    await ref.read(jwtProvider.notifier).setState(token);
  }

  Future<void> signInVerificationCode({required String username, required String verificationCode}) async {
    final dataManager = await ref.read(dataManagerProvider);
    final token = await dataManager.signInWithVerification(
      UserVerification(username: username, verificationCode: verificationCode, method: VerificationMethod.email),
    );
    await ref.read(jwtProvider.notifier).setState(token);
  }

  Future<void> signOut() async {
    await ref.read(jwtProvider.notifier).setState(null);
  }

  Future<void> updateUser({required User user}) async {
    final dataManager = await ref.read(dataManagerProvider);
    final token = await dataManager.updateUser(user);
    await ref.read(jwtProvider.notifier).setState(token);
  }

  Future<void> deleteUser() async {
    final dataManager = await ref.read(dataManagerProvider);
    await dataManager.deleteUser();
    await signOut();
  }
}

/// The global and scoped permissions of the signed in user.
/// They are cached, so changes of them may be noticed with a delay.
@Riverpod(dependencies: [UserNotifier, DataManagerNotifier])
Future<List<UserPermission>> userPermissions(Ref ref) async {
  ref.cache();
  final user = await ref.watch(userProvider);
  if (user == null) return [];
  final dataManager = await ref.watch(dataManagerProvider);
  return await dataManager.getUserPermissions();
}

/// The effective privilege of the user on the [entity], or the global privilege, if there is no [entity].
/// The entity is identified by its table and id, so that the privilege is not requested again on each change of it.
@Riverpod(dependencies: [DataManagerNotifier, userPermissions])
Future<UserPrivilege> effectivePrivilege(Ref ref, {({String tableName, int id})? entity}) async {
  final permissions = await ref.watch(userPermissionsProvider.future);
  final globalPrivilege = permissions.globalPrivilege;
  if (entity == null || globalPrivilege >= UserPrivilege.admin) return globalPrivilege;
  // Scoped permissions only extend the global privilege, so avoid the request, if none of them grants more.
  if (permissions.every((permission) => permission.privilege <= globalPrivilege)) return globalPrivilege;
  final dataManager = await ref.watch(dataManagerProvider);
  return await dataManager.getPrivilege(tableName: entity.tableName, id: entity.id);
}
