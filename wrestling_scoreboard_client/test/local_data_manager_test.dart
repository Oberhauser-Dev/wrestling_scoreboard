import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wrestling_scoreboard_client/services/network/local/local_data_manager.dart';
import 'package:wrestling_scoreboard_client/services/network/local/local_providers.dart';
import 'package:wrestling_scoreboard_common/common.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Replacing the athletes of a bout deletes their previous states', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final dataManager = await container.read(localDataManagerProvider) as LocalDataManager;

    Future<AthleteBoutState> createState(Membership membership) async {
      final state = AthleteBoutState(membership: membership);
      return state.copyWithId(await dataManager.createOrUpdateSingle(state));
    }

    Future<Set<int?>> getStateIds() async =>
        (await dataManager.getLocalData<AthleteBoutState>()).map((state) => state.id).toSet();

    final bout = (await dataManager.getLocalData<Bout>()).single;
    final previous = await createState(bout.r!.membership);
    await dataManager.createOrUpdateSingle(bout.copyWith(r: previous));
    expect(await getStateIds(), contains(previous.id));

    final replacement = await createState(bout.r!.membership);
    await dataManager.createOrUpdateSingle(bout.copyWith(r: replacement));
    expect(await getStateIds(), allOf(contains(replacement.id), isNot(contains(previous.id))));
    expect((await dataManager.getLocalData<Bout>()).single.r?.id, replacement.id);
  });
}
