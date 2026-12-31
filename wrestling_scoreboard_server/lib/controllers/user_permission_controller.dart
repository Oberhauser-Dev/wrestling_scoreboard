import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

/// The global and scoped permissions of users.
class UserPermissionController extends ShelfController<UserPermission> {
  static final UserPermissionController _singleton = UserPermissionController._internal();

  factory UserPermissionController() {
    return _singleton;
  }

  UserPermissionController._internal() : super();

  @override
  Map<String, psql.Type?> getPostgresDataTypes() {
    return {'privilege': null};
  }

  /// Global admins can read and manage all permissions, scoped admins those of their scope, see [AccessControl].
  @override
  UserPrivilege get controllerPrivilege => UserPrivilege.admin;
}
