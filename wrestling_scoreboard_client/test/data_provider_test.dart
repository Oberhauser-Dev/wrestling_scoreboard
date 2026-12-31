import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wrestling_scoreboard_client/mocks/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/mocks/services/network/data_manager.dart';
import 'package:wrestling_scoreboard_client/provider/data_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/services/network/data_manager.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_common/common.dart';

/// Like the server, only sends the item itself, if it is updated, but not the lists which contain it.
class _ServerLikeDataManager extends MockDataManager {
  @override
  Future<int> createOrUpdateSingle<T extends DataObject>(T single) async {
    if (single.id == null) return super.createOrUpdateSingle<T>(single);
    final all = await getListOfType<T>();
    all[all.indexWhere((e) => e.id == single.id)] = single;
    broadcastSingle<T>(single);
    return single.id!;
  }
}

class _ServerLikeDataManagerNotifier extends MockDataManagerNotifier {
  final DataManager dataManager;

  _ServerLikeDataManagerNotifier(this.dataManager);

  @override
  Future<DataManager> build() async => dataManager;
}

void main() {
  testWidgets('Reads the current leader after changing it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final dataManager = _ServerLikeDataManager();
    late WidgetRef ref;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dataManagerProvider.overrideWith(() => _ServerLikeDataManagerNotifier(dataManager)),
          // Don't connect to a real server.
          webSocketManagerProvider.overrideWith(() => MockWebsocketManagerNotifier()),
        ],
        child: Consumer(
          builder: (context, r, child) {
            ref = r;
            return const SizedBox();
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      final lineupMembership = (await dataManager.readMany<TeamLineupMembership, Null>()).first;
      final lineup = lineupMembership.lineup;
      final [first, second, ...] = await dataManager.readMany<Membership, Null>();
      Future<Membership?> readLeader() async => (await ref.readManyAsync<TeamLineupMembership, TeamLineup>(
        filterObject: lineup,
      )).firstOfRole(LineupRole.leader)?.membership;
      Future<void> save(TeamLineupMembership single) async {
        final Stream<Object> updates = single.id == null
            ? dataManager.getOrCreateManyStreamController<TeamLineupMembership>(filterType: TeamLineup).stream
            : dataManager.getOrCreateSingleStreamController<TeamLineupMembership>().stream;
        final update = updates.first;
        await dataManager.createOrUpdateSingle<TeamLineupMembership>(single);
        await update;
        // Let the providers process the update.
        await Future<void>.delayed(Duration.zero);
      }

      await dataManager.deleteSingle<TeamLineupMembership>(lineupMembership);
      expect(await readLeader(), isNull);

      await save(TeamLineupMembership(lineup: lineup, membership: first, role: LineupRole.leader));
      expect(await readLeader(), first);

      final created = (await ref.readManyAsync<TeamLineupMembership, TeamLineup>(filterObject: lineup)).single;
      await save(created.copyWith(membership: second));
      expect(await readLeader(), second);

      await save(created.copyWith(membership: first));
      expect(await readLeader(), first);
    });

    // Dispose the cached providers
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Updates the item, but not the list, if only an item changes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final dataManager = _ServerLikeDataManager();
    final matches = (await tester.runAsync(() => dataManager.readMany<TeamMatch, Null>()))!;
    final match = matches.firstWhere((match) => match.league != null);
    var listBuilds = 0;
    final list = ManyConsumer<TeamMatch, League>(
      filterObject: match.league,
      builder: (context, matches) {
        listBuilds++;
        return SingleConsumer<TeamMatch>(
          id: match.id,
          builder: (context, match) => Text('Item: ${match.comment ?? ''}'),
        );
      },
    );
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dataManagerProvider.overrideWith(() => _ServerLikeDataManagerNotifier(dataManager)),
          // Don't connect to a real server.
          webSocketManagerProvider.overrideWith(() => MockWebsocketManagerNotifier()),
        ],
        child: MaterialApp(home: list),
      ),
    );
    await settle();
    expect(find.text('Item: ${match.comment ?? ''}'), findsOneWidget);
    final previousListBuilds = listBuilds;

    await tester.runAsync(() => dataManager.createOrUpdateSingle<TeamMatch>(match.copyWith(comment: 'Changed')));
    await settle();
    expect(find.text('Item: Changed'), findsOneWidget);
    expect(listBuilds, previousListBuilds);

    // Dispose the cached providers
    await tester.pumpWidget(const SizedBox());
  });
}
