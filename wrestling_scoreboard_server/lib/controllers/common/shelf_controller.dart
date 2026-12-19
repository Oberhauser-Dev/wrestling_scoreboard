import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/age_category_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/athlete_bout_state_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_action_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_config_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_result_rule_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/club_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_age_category_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_lineup_membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_system_affiliation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_system_phase_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_weight_category_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/division_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/division_weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_team_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_club_affiliation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

final _logger = Logger('shelf_controller');

abstract class ShelfController<T extends DataObject> extends EntityController<T> {
  ShelfController({super.primaryKeyName});

  Future<Response> getRequestSingle(Request request, AccessControl access, String id) async {
    return handleGetRequestSingle(
      int.parse(id),
      isRaw: request.isRaw,
      obfuscate: await access.mustObfuscate((type: dataType, id: int.parse(id))),
    );
  }

  /// The effective privilege of the user on the entity, e.g. to only offer permitted actions.
  Future<Response> getRequestPrivilege(Request request, AccessControl access, String id) async {
    final privilege = await access.getPrivilege(this, int.parse(id));
    return Response.ok(jsonEncode(privilege.name));
  }

  Future<Response> getRequestMany(Request request, AccessControl access) async {
    return handleGetRequestMany(isRaw: request.isRaw, obfuscate: await access.mustObfuscate());
  }

  Future<Response> handleGetRequestSingle(int id, {bool isRaw = false, bool obfuscate = false}) async {
    if (isRaw) {
      final single = await getSingleRaw(id, obfuscate: obfuscate);
      return Response.ok(rawJsonEncode(single));
    } else {
      final single = await getSingle(id, obfuscate: obfuscate);
      return Response.ok(jsonEncode(single));
    }
  }

  Future<Response> handleGetRequestMany({
    bool isRaw = false,
    List<String>? conditions,
    Conjunction conjunction = Conjunction.and,
    Map<String, dynamic>? substitutionValues,
    List<String> orderBy = const [],
    required bool obfuscate,
  }) async {
    if (isRaw) {
      final many = await getManyRaw(
        conditions: conditions,
        conjunction: conjunction,
        substitutionValues: substitutionValues,
        orderBy: orderBy,
        obfuscate: obfuscate,
      );
      return Response.ok(rawJsonEncode(many.toList()));
    } else {
      final many = await getMany(
        conditions: conditions,
        conjunction: conjunction,
        substitutionValues: substitutionValues,
        orderBy: orderBy,
        obfuscate: obfuscate,
      );
      return Response.ok(jsonEncode(many.toList()));
    }
  }

  Future<Response> handleGetRequestManyFromQuery({
    bool isRaw = false,
    required String sqlQuery,
    Map<String, dynamic>? substitutionValues,
    required bool obfuscate,
  }) async {
    if (isRaw) {
      final many = await getManyRawFromQuery(sqlQuery, substitutionValues: substitutionValues);
      return Response.ok(rawJsonEncode(many.toList()));
    } else {
      final many = await getManyFromQuery(sqlQuery, substitutionValues: substitutionValues, obfuscate: obfuscate);
      return Response.ok(jsonEncode(many.toList()));
    }
  }

  Future<Response> postRequestSingle(Request request, AccessControl access) async {
    final message = await request.readAsString();
    try {
      return await handlePostRequestSingle(jsonDecode(message), access);
    } on FormatException catch (e) {
      final errMessage =
          'The data object of table "$tableName" could not be created. Check the format: $message'
          '\nFormatException: ${e.message}';
      _logger.warning(errMessage.toString());
      return Response.badRequest(body: errMessage);
    }
  }

  Future<Response> handlePostRequestSingle(Map<String, Object?> json, AccessControl access) async {
    final id = await handleJson<T>(
      json,
      handleSingle: <S extends DataObject>({required CRUD operation, required S single}) =>
          handleSingle<S>(operation: operation, single: single, access: access),
      handleMany: <S extends DataObject>({required CRUD operation, required ManyDataObject<S> many}) =>
          handleMany<S>(operation: operation, many: many),
      handleSingleRaw: <S extends DataObject>({required CRUD operation, required Map<String, dynamic> single}) =>
          handleSingleRaw<S>(operation: operation, single: single, access: access),
      handleManyRaw:
          <S extends DataObject>({required CRUD operation, required ManyDataObject<Map<String, dynamic>> many}) =>
              handleManyRaw<S>(operation: operation, many: many),
    );
    return Response.ok(jsonEncode(id));
  }

  Future<Response> deleteRequestSingle(Request request, AccessControl access, String idStr) async {
    final single = await getSingle(int.parse(idStr), obfuscate: false);
    await handleSingle(operation: CRUD.delete, single: single, access: access);
    return Response.ok(jsonEncode(true));
  }

  static ShelfController? getControllerFromDataType(Type t) {
    switch (t) {
      case const (AgeCategory):
        return AgeCategoryController();
      case const (Bout):
        return BoutController();
      case const (BoutAction):
        return BoutActionController();
      case const (BoutConfig):
        return BoutConfigController();
      case const (BoutResultRule):
        return BoutResultRuleController();
      case const (Club):
        return ClubController();
      case const (Competition):
        return CompetitionController();
      case const (CompetitionPerson):
        return CompetitionPersonController();
      case const (CompetitionBout):
        return CompetitionBoutController();
      case const (CompetitionLineup):
        return CompetitionLineupController();
      case const (CompetitionLineupMembership):
        return CompetitionLineupMembershipController();
      case const (CompetitionSystemAffiliation):
        return CompetitionSystemAffiliationController();
      case const (CompetitionSystemPhase):
        return CompetitionSystemPhaseController();
      case const (CompetitionAgeCategory):
        return CompetitionAgeCategoryController();
      case const (CompetitionWeightCategory):
        return CompetitionWeightCategoryController();
      case const (CompetitionParticipation):
        return CompetitionParticipationController();
      case const (Organization):
        return OrganizationController();
      case const (Division):
        return DivisionController();
      case const (DivisionWeightClass):
        return DivisionWeightClassController();
      case const (League):
        return LeagueController();
      case const (LeagueTeamParticipation):
        return LeagueTeamParticipationController();
      case const (LeagueWeightClass):
        return LeagueWeightClassController();
      case const (TeamLineup):
        return TeamLineupController();
      case const (Membership):
        return MembershipController();
      case const (TeamLineupParticipation):
        return TeamLineupParticipationController();
      case const (TeamLineupMembership):
        return TeamLineupMembershipController();
      case const (AthleteBoutState):
        return AthleteBoutStateController();
      case const (Person):
        return PersonController();
      case const (SecuredUser):
        return SecuredUserController();
      case const (UserPermission):
        return UserPermissionController();
      case const (Team):
        return TeamController();
      case const (TeamClubAffiliation):
        return TeamClubAffiliationController();
      case const (TeamMatch):
        return TeamMatchController();
      case const (TeamMatchBout):
        return TeamMatchBoutController();
      case const (TeamMatchPerson):
        return TeamMatchPersonController();
      case const (WeightClass):
        return WeightClassController();
      default:
        return null;
    }
  }

  /// The minimum privilege to read entities of this controller, also applies to broadcasts.
  UserPrivilege get readPrivilege => UserPrivilege.none;

  /// The minimum privilege to create, update or delete entities of this controller.
  UserPrivilege get writePrivilege => UserPrivilege.write;
}
