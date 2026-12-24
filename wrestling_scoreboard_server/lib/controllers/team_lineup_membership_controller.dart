import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class TeamLineupMembershipController extends ShelfController<TeamLineupMembership> {
  static final TeamLineupMembershipController _singleton = TeamLineupMembershipController._internal();

  factory TeamLineupMembershipController() {
    return _singleton;
  }

  TeamLineupMembershipController._internal() : super();

  Future<List<TeamLineupMembership>> getByMembership(AccessControl access, int id) async {
    return await getMany(
      conditions: ['membership_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: Membership, id: id)),
    );
  }

  Future<List<TeamLineupMembership>> getByLineup(AccessControl access, int id) async {
    return await getMany(
      conditions: ['lineup_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: TeamLineup, id: id)),
    );
  }
}
