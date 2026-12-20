import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/age_category_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/athlete_bout_state_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/auth_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_action_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_config_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_result_rule_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/club_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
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

abstract class ShelfController<T extends DataObject> extends EntityController<T> {
  ShelfController({super.primaryKeyName});

  Future<Response> getRequestSingle(Request request, User? user, String id) async {
    return handleGetRequestSingle(int.parse(id), isRaw: request.isRaw, obfuscate: user?.obfuscate ?? true);
  }

  Future<Response> getRequestMany(Request request, User? user) async {
    return handleGetRequestMany(isRaw: request.isRaw, obfuscate: user?.obfuscate ?? true);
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

  /// Creates the entity of the request body. Responds with its id.
  Future<Response> postRequestSingle(Request request, User? user) async {
    final single = await parseRequestSingle(request);
    final privilege = user?.privilege ?? UserPrivilege.none;
    return Response.ok(jsonEncode(await handleSingle<T>(operation: CRUD.create, single: single, privilege: privilege)));
  }

  /// Updates the entity with the [id] of the route by the request body. Responds with its id.
  Future<Response> putRequestSingle(Request request, User? user, String id) async {
    final single = await parseRequestSingle(request, id: int.parse(id));
    final privilege = user?.privilege ?? UserPrivilege.none;
    return Response.ok(jsonEncode(await handleSingle<T>(operation: CRUD.update, single: single, privilege: privilege)));
  }

  Future<Response> deleteRequestSingle(Request request, User? user, String id) async {
    final single = await getSingle(int.parse(id), obfuscate: false);
    await handleSingle(operation: CRUD.delete, single: single, privilege: user?.privilege ?? UserPrivilege.none);
    return Response.ok(jsonEncode(true));
  }

  // The writes of clients, after their privilege was checked, see [handleSingle].
  // They can be overridden for validations and side effects, which apply to every write of a client,
  // but not to internal writes, e.g. by API imports. Throw an [InvalidParameterException] to reject the entity.

  /// Creates the [single] entity of a client. Returns its id.
  Future<int> createFromClient(T single) => createSingle(single);

  /// Updates the [single] entity of a client. Returns whether it was changed, as only changes are broadcast.
  /// By default, it always writes and returns true. Overrides may skip unchanged entities and return false.
  Future<bool> updateFromClient(T single) async {
    await updateSingle(single);
    return true;
  }

  /// Deletes the [single] entity of a client.
  Future<void> deleteFromClient(T single) => deleteSingle(single.id!);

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

  UserPrivilege get controllerPrivilege => UserPrivilege.none;
}
