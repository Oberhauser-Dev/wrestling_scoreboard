import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/orderable_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/organizational_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';

class TeamMatchBoutController extends ShelfController<TeamMatchBout>
    with OrganizationalController<TeamMatchBout>, OrderableController<TeamMatchBout> {
  static final TeamMatchBoutController _singleton = TeamMatchBoutController._internal();

  TeamMatchBoutController._internal() : super();

  factory TeamMatchBoutController() {
    return _singleton;
  }

  @override
  Future<void> deleteSingle(int id) async {
    final teamMatchBoutRaw = await getSingleRaw(id, obfuscate: false);
    final boutId = teamMatchBoutRaw['bout_id'] as int;
    // Delete it before the bout, which would remove it by cascade, so that its shared entities are still known.
    await super.deleteSingle(id);
    await BoutController().deleteSingle(boutId);
  }

  Future<List<TeamMatchBout>> getByTeamMatch(int id, {required bool obfuscate}) async {
    return await getMany(
      conditions: ['team_match_id = @id'],
      substitutionValues: {'id': id},
      orderBy: ['pos'],
      obfuscate: obfuscate,
    );
  }

  Future<List<TeamMatchBout>> getByBout(int id, {required bool obfuscate}) async {
    return await getMany(conditions: ['bout_id = @id'], substitutionValues: {'id': id}, obfuscate: obfuscate);
  }

  Future<void> processOnResult(TeamMatchBout teamMatchBout) async {
    // Update team match result, if every bout has a result.
    if (teamMatchBout.bout.result != null && teamMatchBout.teamMatch.id != null) {
      await TeamMatchController().generateSubsequence(teamMatchBout.teamMatch);
    }
  }
}
