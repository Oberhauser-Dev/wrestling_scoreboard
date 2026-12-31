import 'package:collection/collection.dart';
import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';

class CompetitionParticipationController extends ShelfController<CompetitionParticipation> {
  static final CompetitionParticipationController _singleton = CompetitionParticipationController._internal();

  factory CompetitionParticipationController() {
    return _singleton;
  }

  CompetitionParticipationController._internal() : super();

  Future<List<CompetitionParticipation>> getByWeightCategory(int id, {required bool obfuscate}) async {
    return await getMany(
      conditions: ['weight_category_id = @id'],
      substitutionValues: {'id': id},
      obfuscate: obfuscate,
    );
  }

  @override
  Future<void> afterUpdate(CompetitionParticipation single, {required CompetitionParticipation previous}) async {
    final hasMoved = previous.weightCategory?.id != single.weightCategory?.id;
    // The order and the ranking of the participations depend on the pools and the status.
    if (hasMoved ||
        previous.contestantStatus != single.contestantStatus ||
        !const ListEquality<int>().equals(previous.poolGroups, single.poolGroups) ||
        !const ListEquality<int>().equals(previous.poolDrawNumbers, single.poolDrawNumbers)) {
      broadcastByWeightCategory(single.weightCategory?.id);
      if (hasMoved) broadcastByWeightCategory(previous.weightCategory?.id);
    }
  }

  /// Updates the participation internally, e.g. when pairing the bouts, and broadcasts it.
  /// The list of the weight category needs to be broadcast separately, see [broadcastByWeightCategory].
  Future<void> updateAndBroadcastSingle(CompetitionParticipation single) async {
    await updateSingle(single);
    broadcastUpdateSingle<CompetitionParticipation>(
      (obfuscate) async => await getSingle(single.id!, obfuscate: obfuscate),
      id: single.id!,
    );
  }

  /// Broadcasts the list of the weight category with the [id].
  void broadcastByWeightCategory(int? id) {
    if (id == null) return;
    broadcastUpdateMany<CompetitionParticipation>(
      (obfuscate) async => await getByWeightCategory(id, obfuscate: obfuscate),
      filterType: CompetitionWeightCategory,
      filterId: id,
    );
  }

  @override
  Map<String, psql.Type?> getPostgresDataTypes() {
    return {
      'weight': psql.Type.numeric,
      'pool_groups': psql.Type.smallIntegerArray,
      'pool_draw_numbers': psql.Type.smallIntegerArray,
    };
  }
}
