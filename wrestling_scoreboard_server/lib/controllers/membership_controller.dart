import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/organizational_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_bout_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class MembershipController extends ShelfController<Membership> with OrganizationalController<Membership> {
  static final MembershipController _singleton = MembershipController._internal();

  factory MembershipController() {
    return _singleton;
  }

  MembershipController._internal() : super();

  static const _teamMatchBoutsQuery =
      '''
        SELECT tmb.* 
        FROM ${Bout.cTableName} as b
        JOIN ${AthleteBoutState.cTableName} AS pst ON b.red_id = pst.id OR b.blue_id = pst.id
        JOIN ${TeamMatchBout.cTableName} AS tmb ON tmb.bout_id = b.id
        JOIN ${TeamMatch.cTableName} AS tm ON tmb.team_match_id = tm.id
        WHERE pst.membership_id = @id
        ORDER BY tm.date DESC, tmb.pos;''';

  Future<Response> requestTeamMatchBouts(Request request, AccessControl access, String id) async {
    final bool obfuscate = await access.checkRead(TeamMatchBoutController(), (type: Membership, id: int.parse(id)));

    return TeamMatchBoutController().handleGetRequestManyFromQuery(
      isRaw: request.isRaw,
      sqlQuery: _teamMatchBoutsQuery,
      substitutionValues: {'id': id},
      obfuscate: obfuscate,
    );
  }

  static const _competitionBoutsQuery =
      '''
        SELECT cb.* 
        FROM ${Bout.cTableName} as b
        JOIN ${AthleteBoutState.cTableName} AS pst ON b.red_id = pst.id OR b.blue_id = pst.id
        JOIN ${CompetitionBout.cTableName} AS cb ON cb.bout_id = b.id
        JOIN ${Competition.cTableName} AS cpt ON cb.competition_id = cpt.id
        WHERE pst.membership_id = @id
        ORDER BY cpt.date DESC, cb.pos;''';

  Future<Response> requestCompetitionBouts(Request request, AccessControl access, String id) async {
    final bool obfuscate = await access.checkRead(CompetitionBoutController(), (type: Membership, id: int.parse(id)));

    return CompetitionBoutController().handleGetRequestManyFromQuery(
      isRaw: request.isRaw,
      sqlQuery: _competitionBoutsQuery,
      substitutionValues: {'id': id},
      obfuscate: obfuscate,
    );
  }

  @override
  Map<String, dynamic> obfuscate(Map<String, dynamic> raw) {
    raw['no'] = null;
    raw['org_sync_id'] = null;
    return raw;
  }
}
