import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class TeamLineupParticipationController extends ShelfController<TeamLineupParticipation> {
  static final TeamLineupParticipationController _singleton = TeamLineupParticipationController._internal();

  factory TeamLineupParticipationController() {
    return _singleton;
  }

  TeamLineupParticipationController._internal() : super();

  Future<List<TeamLineupParticipation>> getByMembership(AccessControl access, int id) async {
    return await getMany(
      conditions: ['membership_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: Membership, id: id)),
    );
  }

  Future<List<TeamLineupParticipation>> getByLineup(AccessControl access, int id) async {
    return await getMany(
      conditions: ['lineup_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: TeamLineup, id: id)),
    );
  }

  @override
  Map<String, psql.Type?> getPostgresDataTypes() {
    return {'weight': psql.Type.numeric};
  }
}
