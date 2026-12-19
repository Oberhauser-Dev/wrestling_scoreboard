import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class CompetitionPersonController extends ShelfController<CompetitionPerson> {
  static final CompetitionPersonController _singleton = CompetitionPersonController._internal();

  factory CompetitionPersonController() {
    return _singleton;
  }

  Future<List<CompetitionPerson>> getByPerson(AccessControl access, int id) async {
    return await getMany(
      conditions: ['person_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: await access.mustObfuscate((type: Person, id: id)),
    );
  }

  CompetitionPersonController._internal() : super();
}
