import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';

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

  @override
  UserPrivilege get readPrivilege => UserPrivilege.admin;

  @override
  UserPrivilege get writePrivilege => UserPrivilege.admin;
}
