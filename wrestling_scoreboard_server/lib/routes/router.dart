import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/auth.dart';

/// Routes with restricted access. The handler checks the access itself, as it often depends on the entity, e.g. by an
/// operation of `EntityOperations`. So some routes are also open to users, who are not signed in, e.g. to read entities.
/// See [AuthRequest.restricted].
extension RestrictedRouter on Router {
  void restrictedGet(String route, Future<Response> Function(Request request, AccessControl access) handler) =>
      get(route, (Request request) => request.restricted(handler));

  void restrictedGetOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler,
  ) => get(
    route,
    (Request request, String arg1) => request.restricted((request, access) => handler(request, access, arg1)),
  );

  void restrictedPost(String route, Future<Response> Function(Request request, AccessControl access) handler) =>
      post(route, (Request request) => request.restricted(handler));

  void restrictedPostOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler,
  ) => post(
    route,
    (Request request, String arg1) => request.restricted((request, access) => handler(request, access, arg1)),
  );

  void restrictedPut(String route, Future<Response> Function(Request request, AccessControl access) handler) =>
      put(route, (Request request) => request.restricted(handler));

  void restrictedPutOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler,
  ) => put(
    route,
    (Request request, String arg1) => request.restricted((request, access) => handler(request, access, arg1)),
  );

  void restrictedDelete(String route, Future<Response> Function(Request request, AccessControl access) handler) =>
      delete(route, (Request request) => request.restricted(handler));

  void restrictedDeleteOne(
    String route,
    Future<Response> Function(Request request, AccessControl access, String arg1) handler,
  ) => delete(
    route,
    (Request request, String arg1) => request.restricted((request, access) => handler(request, access, arg1)),
  );
}
