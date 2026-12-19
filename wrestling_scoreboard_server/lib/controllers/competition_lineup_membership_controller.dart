import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class CompetitionLineupMembershipController extends ShelfController<CompetitionLineupMembership> {
  static final CompetitionLineupMembershipController _singleton = CompetitionLineupMembershipController._internal();

  factory CompetitionLineupMembershipController() {
    return _singleton;
  }

  CompetitionLineupMembershipController._internal() : super();

  Future<List<CompetitionLineupMembership>> getByMembership(AccessControl access, int id) async {
    return await getMany(
      conditions: ['membership_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: Membership, id: id)),
    );
  }
}
