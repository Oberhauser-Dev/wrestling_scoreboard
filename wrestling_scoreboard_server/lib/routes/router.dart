import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/auth.dart';

/// Throws, if the user must not call a route. The [args] are the parameters of the route, e.g. the id of an entity.
typedef PermissionCheckCallback = Future<void> Function(AccessControl access, List<String> args);

/// The checks of routes, before their handler is called. See [RestrictedRouter].
abstract final class PermissionCheck {
  /// The global privilege of the user must be at least the [privilege].
  /// With [UserPrivilege.none], everyone may call the route, also without signing in.
  static PermissionCheckCallback global({UserPrivilege privilege = UserPrivilege.write}) =>
      (access, args) => access.checkGlobal(privilege: privilege);

  /// The user must have the [privilege] on the entity of the [controller], whose id is the first argument of the route.
  /// If the route lists the entities of the [controller], which belong to an entity of another type, it is given by [of].
  /// See [AccessControl.checkEntity].
  static PermissionCheckCallback entity({
    required ShelfController controller,
    UserPrivilege privilege = UserPrivilege.write,
    Type? of,
  }) =>
      (access, args) => access.checkEntity(
        controller,
        entity: (type: of ?? controller.dataType, id: int.parse(args.first)),
        privilege: privilege,
      );

  /// The user must be a global or a scoped admin.
  static PermissionCheckCallback anyAdmin() =>
      (access, args) => access.checkAnyAdmin();

  /// The handler checks the permission itself, e.g. as it depends on the received entity.
  static PermissionCheckCallback inHandler() => (access, args) async {};
}

/// Everyone can read, if a route has no check.
final _defaultReadCheck = PermissionCheck.global(privilege: UserPrivilege.none);

/// Writing requires the global privilege [UserPrivilege.write], if a route has no check.
final _defaultWriteCheck = PermissionCheck.global();

/// Routes, which require to pass the `check`. See [AuthRequest.restricted].
///
/// Without a `check`, everyone can read, but writing requires the global privilege [UserPrivilege.write].
extension RestrictedRouter on Router {
  void restrictedGet(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => get(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultReadCheck)(access, []), handler: handler),
  );

  void restrictedGetOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler, {
    PermissionCheckCallback? check,
  }) => get(
    route,
    (Request request, String arg1) => request.restricted(
      check: (access) => (check ?? _defaultReadCheck)(access, [arg1]),
      handler: (request, access) => handler(request, access, arg1),
    ),
  );

  void restrictedGetTwo(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1, String arg2) handler, {
    PermissionCheckCallback? check,
  }) => get(
    route,
    (Request request, String arg1, String arg2) => request.restricted(
      check: (access) => (check ?? _defaultReadCheck)(access, [arg1, arg2]),
      handler: (request, access) => handler(request, access, arg1, arg2),
    ),
  );

  void restrictedPost(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => post(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultWriteCheck)(access, []), handler: handler),
  );

  void restrictedPostOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler, {
    PermissionCheckCallback? check,
  }) => post(
    route,
    (Request request, String arg1) => request.restricted(
      check: (access) => (check ?? _defaultWriteCheck)(access, [arg1]),
      handler: (request, access) => handler(request, access, arg1),
    ),
  );

  void restrictedPut(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => put(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultWriteCheck)(access, []), handler: handler),
  );

  void restrictedOptions(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => options(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultReadCheck)(access, []), handler: handler),
  );

  void restrictedDelete(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => delete(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultWriteCheck)(access, []), handler: handler),
  );

  void restrictedDeleteOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler, {
    PermissionCheckCallback? check,
  }) => delete(
    route,
    (Request request, String arg1) => request.restricted(
      check: (access) => (check ?? _defaultWriteCheck)(access, [arg1]),
      handler: (request, access) => handler(request, access, arg1),
    ),
  );

  void restrictedPatch(
    String route,
    Future<Response> Function(Request request, AccessControl access) handler, {
    PermissionCheckCallback? check,
  }) => patch(
    route,
    (Request request) =>
        request.restricted(check: (access) => (check ?? _defaultWriteCheck)(access, []), handler: handler),
  );
}
