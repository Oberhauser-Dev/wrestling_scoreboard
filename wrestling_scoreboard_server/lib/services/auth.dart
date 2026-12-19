import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/environment.dart';

extension AuthRequest on Request {
  /// Calls the [handler], if the [check] does not throw.
  /// The [handler] receives the [AccessControl] of the signed in user, which caches the permissions for this request.
  Future<Response> restricted({
    required Future<void> Function(AccessControl access) check,
    required Future<Response> Function(Request request, AccessControl access) handler,
  }) async {
    try {
      final authorizationHeader = headers['authorization'];
      User? user;
      if (authorizationHeader != null) {
        user = await BearerAuthService.fromHeader(authorizationHeader).getUser();
        if (user == null) return Response.unauthorized('User not found from JWT token.');
      }
      final access = AccessControl(user);
      await check(access);
      return await handler(this, access);
    } on JWTExpiredException {
      return Response.unauthorized('JWT token expired');
    } on JWTException catch (ex) {
      return Response.badRequest(body: 'JWTException was thrown : $ex');
    } on FormatException catch (ex) {
      return Response.badRequest(body: 'FormatException: $ex');
    }
  }
}

extension UserFromAuthService on BearerAuthService {
  Future<User?> getUser() async {
    if (env.jwtSecret == null) {
      throw Exception('JWT_SECRET not specified!');
    }
    final jwt = JWT.verify(token, SecretKey(env.jwtSecret!));
    final payload = Map<String, dynamic>.from(jwt.payload as Map);
    final user = await SecuredUserController().getSingleByUsername(payload['username'] as String);
    return user?.toUser();
  }
}
