// TODO: move util/network/data_provider into riverpod provider
// See for examples: https://riverpod.dev/docs/essentials/side_effects#updating-our-local-cache-to-match-the-api-response

import 'dart:async';

import 'package:async/async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show WidgetRef;
import 'package:flutter_riverpod/misc.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/services/network/remote/web_socket.dart';
import 'package:wrestling_scoreboard_client/utils/provider.dart';
import 'package:wrestling_scoreboard_common/common.dart';

part 'data_provider.g.dart';

/// Class to wrap equal single data for providers.
class SingleProviderData<T extends DataObject> {
  final int id;
  final T? initialData;

  SingleProviderData({required this.id, this.initialData});

  @override
  bool operator ==(Object other) => identical(this, other) || other is SingleProviderData<T> && id == other.id;

  @override
  int get hashCode => Object.hash(id, T);
}

@Riverpod(dependencies: [webSocketStateStream, DataManagerNotifier])
class SingleDataStream<T extends DataObject> extends _$SingleDataStream<T> {
  /// Whether the provider was built before, e.g. it gets rebuilt by an invalidation.
  bool _isRebuild = false;

  @override
  Stream<T> build(SingleProviderData<T> pData) async* {
    ref.cache();
    List<KeepAliveLink>? aliveDependencies;
    void keepDependenciesAlive(T single) {
      if (!ref.mounted) return;
      final oldAliveDependencies = aliveDependencies;
      aliveDependencies = mapDirectDataObjectRelations<T, KeepAliveLink?>(
        single,
        <F extends DataObject>(F? filterObject) => _aliveLink(ref, filterObject),
      ).nonNulls.toList(); // Purposely convert to List as to avoid lazy loading keep-alives.
      // Close old keep-alives, after the new ones have been initialized.
      oldAliveDependencies?.forEach((element) => element.close());
    }

    final dataManager = await ref.watch(dataManagerProvider);
    // The notifier survives invalidations, whereas `pData.initialData` is only the value of the first build.
    // So on a rebuild, drop the outdated initial data and load the current value instead.
    final initialData = _isRebuild ? null : pData.initialData;
    _isRebuild = true;
    if (initialData != null) {
      keepDependenciesAlive(initialData);
      yield initialData;
    }

    final dataStream = dataManager.streamSingle<T>(pData.id, init: initialData == null);

    // Reload, whenever the stream is connected
    final connectionStateStreamController = StreamController<T>();
    final sub = ref.listen(webSocketStateStreamProvider.future, (previous, next) async {
      final wsConnectionState = await next;
      if (wsConnectionState == WebSocketConnectionState.connected) {
        connectionStateStreamController.add(await dataManager.readSingle<T>(pData.id));
      } else if (wsConnectionState == WebSocketConnectionState.disconnected) {
        connectionStateStreamController.addError(
          Exception('Server disconnected\nSingleDataStreamProvider: $T (id: ${pData.id})'),
        );
      }
    });

    ref.onDispose(() {
      aliveDependencies?.forEach((element) => element.close());
      sub.close();
    });

    await for (final single in StreamGroup.merge([dataStream, connectionStateStreamController.stream])) {
      keepDependenciesAlive(single);
      yield single;
    }
  }

  KeepAliveLink keepAlive() => ref.keepAlive();

  static KeepAliveLink? _aliveLink<F extends DataObject>(Ref ref, F? filterObject) {
    if (filterObject == null) return null;
    if (!ref.mounted) return null;
    return ref
        .read(
          singleDataStreamProvider<F>(SingleProviderData<F>(initialData: filterObject, id: filterObject.id!)).notifier,
        )
        .keepAlive();
  }
}

/// Class to wrap equal many data for providers.
class ManyProviderData<T extends DataObject, S extends DataObject?> {
  final S? filterObject;

  ManyProviderData({this.filterObject});

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ManyProviderData<T, S> &&
            ((filterObject == null && other.filterObject == null) || (filterObject?.id == other.filterObject?.id));
  }

  @override
  int get hashCode => Object.hash(filterObject?.id, T, S);
}

@Riverpod(dependencies: [webSocketStateStream, DataManagerNotifier, SingleDataStream])
Stream<List<T>> manyDataStream<T extends DataObject, S extends DataObject?>(
  Ref ref,
  ManyProviderData<T, S> pData,
) async* {
  ref.cache();

  final dataManager = await ref.watch(dataManagerProvider);

  final dataStream = dataManager.streamMany<T, S>(filterObject: pData.filterObject).map((event) => event.data);

  // Reload, whenever the stream is connected
  final connectionStateStreamController = StreamController<List<T>>();
  final sub = ref.listen(webSocketStateStreamProvider.future, (previous, next) async {
    final wsConnectionState = await next;
    if (wsConnectionState == WebSocketConnectionState.connected) {
      connectionStateStreamController.add(await dataManager.readMany<T, S>(filterObject: pData.filterObject));
    } else if (wsConnectionState == WebSocketConnectionState.disconnected) {
      connectionStateStreamController.addError(
        Exception('Server disconnected\nManyDataStreamProvider: $T, $S (filterObject: ${pData.filterObject})'),
      );
    }
  });

  List<KeepAliveLink>? aliveItems;
  ref.onDispose(() {
    aliveItems?.forEach((element) => element.close());
    sub.close();
  });

  final mergedStream = StreamGroup.merge([dataStream, connectionStateStreamController.stream]);
  await for (final many in mergedStream) {
    if (ref.mounted) {
      final oldAliveItems = aliveItems;
      aliveItems = many.map((single) {
        return ref
            .read(singleDataStreamProvider<T>(SingleProviderData<T>(initialData: single, id: single.id!)).notifier)
            .keepAlive();
      }).toList(); // Purposely convert to List as to avoid lazy loading keep-alives.

      // Close old keep-alives, after the new ones have been initialized.
      oldAliveItems?.forEach((element) => element.close());
      yield many;
    }
  }
}

extension ManyDataWidgetRefExtension on WidgetRef {
  /// Reads the current items of the list, which belongs to the [filterObject].
  ///
  /// The server only sends the list, if its items are added, removed or reordered. If an item changes, only the item
  /// itself is sent. So the list of [manyDataStream] may contain outdated items, which are therefore read separately.
  Future<List<T>> readManyAsync<T extends DataObject, S extends DataObject?>({S? filterObject}) async {
    final many = await readAsync(
      manyDataStreamProvider<T, S>(ManyProviderData<T, S>(filterObject: filterObject)).future,
    );
    return await Future.wait(
      many.map(
        // The initial data is only used, if the provider of the item doesn't exist yet.
        (single) =>
            readAsync(singleDataStreamProvider<T>(SingleProviderData<T>(id: single.id!, initialData: single)).future),
      ),
    );
  }
}

@Riverpod(dependencies: [DataManagerNotifier])
Future<RemoteConfig> remoteConfigNotifier(Ref ref) async {
  ref.cache();
  final dataManager = await ref.watch(dataManagerProvider);
  return await dataManager.getRemoteConfig();
}
