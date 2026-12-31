import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

class TeamLineupController extends ShelfController<TeamLineup> {
  static final TeamLineupController _singleton = TeamLineupController._internal();

  factory TeamLineupController() {
    return _singleton;
  }

  late psql.Statement teamIdStmt;

  TeamLineupController._internal() : super();

  @override
  Future<void> init() async {
    await super.init();
    teamIdStmt = await PostgresDb().connection.prepare(
      psql.Sql.named('SELECT team_id FROM ${TeamLineup.cTableName} WHERE id = @id'),
    );
  }

  @override
  Future<void> afterUpdate(TeamLineup single, {required TeamLineup previous}) async {
    // The league table depends on the teams and their points, which are part of the matches.
    if (previous.classificationPoints != single.classificationPoints || previous.team.id != single.team.id) {
      final matches = await TeamMatchController().getMany(
        conditions: ['home_id = @id', 'guest_id = @id'],
        conjunction: Conjunction.or,
        substitutionValues: {'id': single.id},
        obfuscate: false,
      );
      for (final leagueId in matches.map((match) => match.league?.id).toSet()) {
        TeamMatchController().broadcastByLeague(leagueId);
      }
    }
  }
}
