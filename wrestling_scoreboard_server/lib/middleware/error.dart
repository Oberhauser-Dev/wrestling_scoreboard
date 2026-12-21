import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';

final errorPipelineConfig = createMiddleware(
  errorHandler: (error, st) {
    if (error is NotFoundException) return Response.notFound(error.message);
    if (error is InvalidParameterException) return Response.badRequest(body: error.message);
    if (error is UnauthorizedException) return Response.unauthorized(error.message);
    if (error is ForbiddenException) return Response.forbidden(error.message);
    if (error is ConflictException) return Response(409, body: error.message);
    throw error;
  },
);
