import 'dart:convert';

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
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_operations.dart';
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
import 'package:wrestling_scoreboard_server/controllers/team_club_affiliation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/user_permission_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

abstract class ShelfController<T extends DataObject> extends EntityController<T> with EntityOperations<T> {
  ShelfController({super.primaryKeyName});

  // The request handlers of the generic routes check the access by their operation, see [EntityOperations].

  Future<Response> getRequestSingle(Request request, AccessControl access, String id) async {
    if (request.isRaw) return Response.ok(rawJsonEncode(await readRawWithAccess(int.parse(id), access: access)));
    return Response.ok(jsonEncode(await readWithAccess(int.parse(id), access: access)));
  }

  /// The effective privilege of the user on the entity, e.g. to only offer permitted actions.
  Future<Response> getRequestPrivilege(Request request, AccessControl access, String id) async {
    final privilege = await access.getPrivilege(this, int.parse(id));
    return Response.ok(jsonEncode(privilege.name));
  }

  Future<Response> getRequestMany(Request request, AccessControl access) async {
    if (request.isRaw) return Response.ok(rawJsonEncode(await readManyRawWithAccess(access: access)));
    return Response.ok(jsonEncode(await readManyWithAccess(access: access)));
  }

  /// Lists the entities, which reference the entity of the [propertyType] with the [id] by any of the [foreignKeys].
  Future<Response> getRequestManyOf(
    Request request,
    AccessControl access,
    String id, {
    required Type propertyType,
    required List<String> foreignKeys,
  }) async {
    final of = (type: propertyType, id: int.parse(id));
    final conditions = foreignKeys.map((foreignKey) => '$foreignKey = @id').toList();
    if (request.isRaw) {
      final many = await readManyRawWithAccess(
        access: access,
        of: of,
        conditions: conditions,
        conjunction: Conjunction.or,
        substitutionValues: {'id': id},
      );
      return Response.ok(rawJsonEncode(many));
    }
    final many = await readManyWithAccess(
      access: access,
      of: of,
      conditions: conditions,
      conjunction: Conjunction.or,
      substitutionValues: {'id': id},
    );
    return Response.ok(jsonEncode(many));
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

  /// Creates the entity of the request body. Responds with its id.
  Future<Response> postRequestSingle(Request request, AccessControl access) async {
    return Response.ok(jsonEncode(await createWithAccess(await parseRequestSingle(request), access: access)));
  }

  /// Updates the entity with the [id] of the route by the request body. Responds with its id.
  Future<Response> putRequestSingle(Request request, AccessControl access, String id) async {
    final single = await parseRequestSingle(request, id: int.parse(id));
    return Response.ok(jsonEncode(await updateWithAccess(single, access: access)));
  }

  Future<Response> deleteRequestSingle(Request request, AccessControl access, String id) async {
    await deleteWithAccess(int.parse(id), access: access);
    return Response.ok(jsonEncode(true));
  }

  /// Parses the entity of the request body. If the route contains the [id], the body must have the same one.
  Future<T> parseRequestSingle(Request request, {int? id}) async {
    final message = await request.readAsString();
    final T single;
    try {
      single = DataObjectParser.fromJson<T>(jsonDecode(message));
    } catch (e) {
      // Only parsing can fail here, e.g. by invalid JSON or missing attributes.
      throw InvalidParameterException('The body is no valid $tableName: $e');
    }
    if (id != null && single.id != id) {
      throw InvalidParameterException('The id ${single.id} of the body does not match the id $id of the route');
    }
    return single;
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
}
