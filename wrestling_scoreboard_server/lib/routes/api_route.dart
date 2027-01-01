import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/auth_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/club_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/orderable_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_weight_category_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/database_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/division_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/image_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/search_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/middleware/content_type.dart';
import 'package:wrestling_scoreboard_server/middleware/error.dart';
import 'package:wrestling_scoreboard_server/routes/router.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class ApiRoute {
  // By exposing a [Router] for an object, it can be mounted in other routers.
  Router get router {
    final router = Router();

    // The generic routes of the operations on entities. Accounts are excluded, as they have their own routes,
    // so that their credentials never leave the server.
    for (var dataType in dataTypes) {
      if (dataType == User) continue;
      if (dataType == SecuredUser) continue;
      if (dataType == ScratchBout) continue;

      final controller = ShelfController.getControllerFromDataType(dataType)!;
      final typeRoute = '/${controller.tableName}';
      if (controller is OrderableController) {
        router.restrictedPostOne('$typeRoute/<id|[0-9]+>/reorder', controller.postRequestReorder);
      }
      router.restrictedPost(typeRoute, controller.postRequestSingle);
      router.restrictedPutOne('$typeRoute/<id|[0-9]+>', controller.putRequestSingle);
      router.restrictedDeleteOne('$typeRoute/<id|[0-9]+>', controller.deleteRequestSingle);
      router.restrictedGet('${typeRoute}s', controller.getRequestMany);
      router.restrictedGetOne('$typeRoute/<id|[0-9]+>', controller.getRequestSingle);
      // Everyone can ask, the privilege is none without a permission.
      router.restrictedGetOne('$typeRoute/<id|[0-9]+>/privilege', controller.getRequestPrivilege);
    }

    // Generate GET endpoints simple object relations
    directDataObjectRelations.forEach((dataObjectType, relationMap) {
      final controller = ShelfController.getControllerFromDataType(dataObjectType)!;
      relationMap.forEach((propertyType, relations) {
        final listedRelations = relations.where((relation) => relation.isListed);
        if (listedRelations.isEmpty) return;
        router.restrictedGetOne(
          '/${getTableNameFromType(propertyType)}/<id|[0-9]+>/${getTableNameFromType(dataObjectType)}s',
          (Request request, AccessControl access, String id) => controller.getRequestManyOf(
            request,
            access,
            id,
            propertyType: propertyType,
            // The path only contains the types, so combine all foreign keys, e.g. of the red and the blue athlete.
            foreignKeys: listedRelations.map((relation) => relation.foreignKey).toList(),
          ),
        );
      });
    });

    // Specify specific API endpoints

    final databaseController = DatabaseController();
    router.restrictedGet('/database/export', databaseController.export);
    router.restrictedPost('/database/reset', databaseController.reset);
    router.restrictedPost('/database/restore', databaseController.restore);
    router.restrictedPost('/database/restore_default', databaseController.restorePrepopulated);
    // TODO: Remove, when clients are not likely to access this endpoint any more.
    // ignore: deprecated_member_use_from_same_package
    router.get('/database/${Migration.cTableName}', databaseController.getMigration);
    router.get('/${RemoteConfig.cTableName}', databaseController.getRemoteConfig);

    final imageController = ImageController();
    router.restrictedPost('/${ImageController.tableName}', imageController.postRequestUpload);
    router.restrictedGet('/${ImageController.tableName}s', imageController.getRequestMany);
    // Public and not signed, as it is requested by the image widgets of the client.
    router.get('/${ImageController.tableName}/<fileName|[0-9a-f]{64}\\.[a-z]+>', imageController.getRequestImage);

    final authController = AuthController();
    router.restrictedGet('/auth/user', authController.requestUser);
    router.restrictedGet('/auth/user/${UserPermission.cTableName}s', authController.requestUserPermissions);
    router.post('/auth/sign_in', authController.signIn);
    router.post('/auth/${UserVerification.cTableName}', authController.signInVerification);
    router.post('/auth/sign_up', authController.signUp);
    // Users change their own account, see the handlers.
    router.restrictedPut('/auth/user', authController.updateSingle);
    router.restrictedDelete('/auth/user', authController.deleteSingle);
    router.post('/auth/${VerificationCodeRequest.cTableName}', authController.requestVerificationCode);

    final userController = SecuredUserController();
    // Admin: Accounts are only exposed as users without credentials, never as secured users.
    // Global and scoped admins, see the handler.
    router.restrictedGet('/${User.cTableName}s', userController.getRequestMany);
    router.restrictedGetOne('/${User.cTableName}/<id|[0-9]+>', userController.getRequestSingle);
    router.restrictedPost('/${User.cTableName}', userController.postRequestSingle);
    router.restrictedPutOne('/${User.cTableName}/<id|[0-9]+>', userController.putRequestSingle);
    router.restrictedDeleteOne('/${User.cTableName}/<id|[0-9]+>', userController.deleteRequestSingle);

    final searchController = SearchController();
    router.restrictedGet('/search', searchController.search);
    router.restrictedPost('/search', searchController.search);

    final clubController = ClubController();
    router.restrictedGetOne('/${Club.cTableName}/<id|[0-9]+>/${Team.cTableName}s', clubController.requestTeams);
    // router.restrictedGet('/${Club.cTableName}/<no|[0-9]{5}>', clubRequest);

    final organizationController = OrganizationController();
    router.restrictedPostOne('/${Organization.cTableName}/<id|[0-9]+>/api/import', organizationController.postImport);
    router.restrictedGetOne(
      '/${Organization.cTableName}/<id|[0-9]+>/api/last_import',
      organizationController.requestLastImportUtcDateTime,
    );
    router.restrictedGetOne(
      '/${Organization.cTableName}/<id|[0-9]+>/api/import_progress',
      organizationController.requestImportProgress,
    );
    // Need to use post, as credentials are appended in body
    router.restrictedPostOne(
      '/${Organization.cTableName}/<id|[0-9]+>/api/check_credentials',
      organizationController.postCheckCredentials,
    );

    final divisionController = DivisionController();
    router.restrictedGetOne(
      '/${Division.cTableName}/<id|[0-9]+>/${WeightClass.cTableName}s',
      divisionController.requestWeightClasses,
    );

    final leagueController = LeagueController();
    router.restrictedPostOne('/${League.cTableName}/<id|[0-9]+>/api/import', leagueController.postImport);
    router.restrictedGetOne(
      '/${League.cTableName}/<id|[0-9]+>/api/last_import',
      leagueController.requestLastImportUtcDateTime,
    );
    router.restrictedGetOne(
      '/${League.cTableName}/<id|[0-9]+>/api/import_progress',
      leagueController.requestImportProgress,
    );
    router.restrictedGetOne(
      '/${League.cTableName}/<id|[0-9]+>/${WeightClass.cTableName}s',
      leagueController.requestWeightClasses,
    );

    final membershipController = MembershipController();
    router.restrictedGetOne(
      '/${Membership.cTableName}/<id|[0-9]+>/${TeamMatchBout.cTableName}s',
      membershipController.requestTeamMatchBouts,
    );
    router.restrictedGetOne(
      '/${Membership.cTableName}/<id|[0-9]+>/${CompetitionBout.cTableName}s',
      membershipController.requestCompetitionBouts,
    );

    final personController = PersonController();
    router.restrictedPost('/${Person.cTableName}s/merge', personController.postMerge);

    final teamController = TeamController();
    router.restrictedPostOne('/${Team.cTableName}/<id|[0-9]+>/api/import', teamController.postImport);
    router.restrictedGetOne(
      '/${Team.cTableName}/<id|[0-9]+>/api/last_import',
      teamController.requestLastImportUtcDateTime,
    );
    router.restrictedGetOne(
      '/${Team.cTableName}/<id|[0-9]+>/api/import_progress',
      teamController.requestImportProgress,
    );
    router.restrictedGetOne(
      '/${Team.cTableName}/<id|[0-9]+>/${TeamMatch.cTableName}s',
      teamController.requestTeamMatches,
    );
    router.restrictedGetOne('/${Team.cTableName}/<id|[0-9]+>/${Club.cTableName}s', teamController.requestClubs);

    final matchController = TeamMatchController();
    router.restrictedPostOne('/${TeamMatch.cTableName}/<id|[0-9]+>/api/import', matchController.postImport);
    router.restrictedGetOne(
      '/${TeamMatch.cTableName}/<id|[0-9]+>/api/last_import',
      matchController.requestLastImportUtcDateTime,
    );
    router.restrictedGetOne(
      '/${TeamMatch.cTableName}/<id|[0-9]+>/api/import_progress',
      matchController.requestImportProgress,
    );
    router.restrictedPostOne(
      '/${TeamMatch.cTableName}/<id|[0-9]+>/${Bout.cTableName}s/generate',
      matchController.generateInitialBouts,
    );
    router.restrictedGetOne('/${TeamMatch.cTableName}/<id|[0-9]+>/${Bout.cTableName}s', matchController.requestBouts);

    final competitionController = CompetitionController();
    router.restrictedPostOne('/${Competition.cTableName}/<id|[0-9]+>/api/import', competitionController.postImport);
    router.restrictedGetOne(
      '/${Competition.cTableName}/<id|[0-9]+>/api/last_import',
      competitionController.requestLastImportUtcDateTime,
    );
    router.restrictedGetOne(
      '/${Competition.cTableName}/<id|[0-9]+>/api/import_progress',
      competitionController.requestImportProgress,
    );

    final competitionWeightCategoryController = CompetitionWeightCategoryController();
    router.restrictedPostOne(
      '/${CompetitionWeightCategory.cTableName}/<id|[0-9]+>/${Bout.cTableName}s/generate',
      competitionWeightCategoryController.postGenerateBouts,
    );

    // This nested catch-all, will only catch /api/.* when mounted above.
    // Notice that ordering if annotated handlers and mounts is significant.
    router.all('/<ignored|.*>', (Request request) => Response.notFound('null'));

    return router;
  }

  Handler get pipeline {
    final pipeline = Pipeline()
        .addMiddleware(errorPipelineConfig)
        .addMiddleware(contentTypeJsonConfig)
        .addHandler(router.call);
    return pipeline;
  }
}
