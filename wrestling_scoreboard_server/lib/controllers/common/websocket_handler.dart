import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:logging/logging.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/competition_bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/organization_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_club_affiliation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/auth.dart';
import 'package:wrestling_scoreboard_server/services/environment.dart';
import 'package:wrestling_scoreboard_server/services/scope_resolver.dart';

final _logger = Logger('Websocket');

/// The connected clients with the access of their user, which is kept until they authorize again.
/// So changed privileges apply after signing in again.
final Map<WebSocketChannel, AccessControl> webSocketPool = <WebSocketChannel, AccessControl>{};

/// The [entity] is the one, or the one whose list is sent. It determines, who receives the data,
/// and for whom it is obfuscated.
void _broadcast(
  Future<String> Function(bool obfuscate) builder, {
  required ShelfController controller,
  required EntityRef? entity,
}) async {
  // We only build and assign the values, if one is actually subscribed and has the permission to read it.
  Future<String>? futureData;
  Future<String>? futureObfuscatedData;

  Future<String> buildData() {
    if (futureData != null) return futureData!;
    futureData = builder(false);
    futureData!.then((value) => _logger.finest('Broadcast: $value'));
    return futureData!;
  }

  Future<String> buildObfuscatedData() {
    if (futureObfuscatedData != null) return futureObfuscatedData!;
    futureObfuscatedData = builder(true);
    return futureObfuscatedData!;
  }

  // The connections keep their permissions, but share the current relations, so they are only resolved once.
  final resolver = ScopeResolver();
  // Use map to perform asynchronously
  await Future.wait(
    webSocketPool.entries.map(
      (poolEntry) => _addDataToWsChannel(
        channel: poolEntry.key,
        access: poolEntry.value.withResolver(resolver),
        buildData: buildData,
        buildObfuscatedData: buildObfuscatedData,
        controller: controller,
        entity: entity,
      ),
    ),
  );
}

Future<void> _addDataToWsChannel({
  required WebSocketChannel channel,
  required AccessControl access,
  required ShelfController controller,
  required EntityRef? entity,
  required Future<String> Function() buildData,
  required Future<String> Function() buildObfuscatedData,
}) async {
  // The same check as when requesting the data, see [AccessControl.checkRead].
  switch (await access.getReadAccess(controller, entity)) {
    case ReadAccess.denied:
      return;
    case ReadAccess.obfuscated:
      channel.sink.add(await buildObfuscatedData());
    case ReadAccess.full:
      channel.sink.add(await buildData());
  }
}

void _unicast(
  Future<String> Function(bool obfuscate) builder, {
  required User user,
  required ShelfController controller,
  required EntityRef? entity,
}) {
  final entry = webSocketPool.entries.singleWhereOrNull((element) => element.value.user?.id == user.id);
  if (entry != null) {
    _addDataToWsChannel(
      channel: entry.key,
      access: entry.value.withResolver(ScopeResolver()),
      buildData: () => builder(false),
      buildObfuscatedData: () => builder(true),
      controller: controller,
      entity: entity,
    );
  }
}

void unicastUpdateSingle<T extends DataObject>(
  Future<T> Function(bool obfuscate) builder, {
  required int id,
  required User user,
}) {
  _unicast(
    (obfuscate) async => jsonEncode(singleToJson(await builder(obfuscate), T, CRUD.update)),
    user: user,
    controller: ShelfController.getControllerFromDataType(T)!,
    entity: (type: T, id: id),
  );
}

/// The [controller] decides, who may read the entity with the [id]. It defaults to the one of [T].
void broadcastUpdateSingle<T extends DataObject>(
  Future<T> Function(bool obfuscate) builder, {
  required int id,
  ShelfController? controller,
}) {
  _broadcast(
    (obfuscate) async => jsonEncode(singleToJson(await builder(obfuscate), T, CRUD.update)),
    controller: controller ?? ShelfController.getControllerFromDataType(T)!,
    entity: (type: T, id: id),
  );
}

void broadcastUpdateSingleRaw(
  Future<Map<String, dynamic>> Function(bool obfuscate) builder, {
  required Type dataType,
  required int id,
}) {
  _broadcast(
    (obfuscate) async => jsonEncode(singleToJson(await builder(obfuscate), dataType, CRUD.update)),
    controller: ShelfController.getControllerFromDataType(dataType)!,
    entity: (type: dataType, id: id),
  );
}

/// The [controller] decides, who may read it. It defaults to the one of [T].
void broadcastUpdateMany<T extends DataObject>(
  Future<List<T>> Function(bool obfuscate) builder, {
  Type? filterType,
  int? filterId,
  ShelfController? controller,
}) {
  _broadcast(
    (obfuscate) async => jsonEncode(
      manyToJson(await builder(obfuscate), T, CRUD.update, isRaw: false, filterType: filterType, filterId: filterId),
    ),
    controller: controller ?? ShelfController.getControllerFromDataType(T)!,
    entity: filterType == null || filterId == null ? null : (type: filterType, id: filterId),
  );
}

void broadcastUpdateManyRaw(
  Future<List<Map<String, dynamic>>> Function(bool obfuscate) builder, {
  required Type dataType,
  Type? filterType,
  int? filterId,
}) {
  _broadcast(
    (obfuscate) async => jsonEncode(
      manyToJson(
        await builder(obfuscate),
        dataType,
        CRUD.update,
        isRaw: true,
        filterType: filterType,
        filterId: filterId,
      ),
    ),
    controller: ShelfController.getControllerFromDataType(dataType)!,
    entity: filterType == null || filterId == null ? null : (type: filterType, id: filterId),
  );
}

// Updates the filtered list, where the dataObject is contained.
void _broadcastUpdateManyInListOfFilter<T extends DataObject>(
  T dataObject, {
  Type? filterType,
  String? propertyTableRef,
  List<String> orderBy = const [],
}) {
  if (filterType == null || propertyTableRef == null) {
    broadcastUpdateMany<T>(
      (obfuscate) async => await EntityController.getManyFromDataType<T>(orderBy: orderBy, obfuscate: obfuscate),
    );
  }
  // TODO: Check whether this is performant enough:
  final propertyId = dataObject.toRaw()[propertyTableRef];
  if (propertyId == null) return;
  broadcastUpdateMany<T>(
    (obfuscate) async => await EntityController.getManyFromDataType<T>(
      orderBy: orderBy,
      conditions: ['$propertyTableRef = @id'],
      substitutionValues: {'id': propertyId},
      obfuscate: obfuscate,
    ),
    filterType: filterType,
    filterId: propertyId,
  );
}

// Updates the filtered list, where the raw dataObject is contained.
void _broadcastUpdateManyRawInListOfFilter(
  Type dataType,
  Map<String, dynamic> single,
  Type filterType,
  String propertyTableRef,
  List<String> orderBy,
) async {
  final propertyId = single[propertyTableRef];
  if (propertyId == null) return null;
  return broadcastUpdateManyRaw(
    (obfuscate) async => await ShelfController.getControllerFromDataType(dataType)!.getManyRaw(
      orderBy: orderBy,
      conditions: ['$propertyTableRef = @id'],
      substitutionValues: {'id': propertyId},
      obfuscate: obfuscate,
    ),
    dataType: dataType,
    filterType: filterType,
    filterId: propertyId,
  );
}

/// Update filtered lists (often the list they are contained in).
/// Currently do not update list of all entities, as it should only be used in dependant cases.
void broadcastDependants<T extends DataObject>(T single) async {
  directDataObjectRelations[T]?.forEach((propertyType, relations) {
    for (final relation in relations.where((relation) => relation.isListed)) {
      _broadcastUpdateManyInListOfFilter(single, filterType: propertyType, propertyTableRef: relation.foreignKey);
    }
  });

  if (single is Bout) {
    // TODO: check if need to broadcast team match bout.
    // Update the competition bout, if its bout has changed, but only if the a result is present.
    if (single.result != null) {
      broadcastUpdateMany<CompetitionBout>(
        (obfuscate) async => await CompetitionBoutController().getMany(
          conditions: ['bout_id = @id'],
          substitutionValues: {'id': single.id},
          obfuscate: obfuscate,
        ),
        filterType: Bout,
        filterId: single.id,
      );
      final competitionBout = (await CompetitionBoutController().getMany(
        conditions: ['bout_id = @id'],
        substitutionValues: {'id': single.id},
        obfuscate: false,
      )).zeroOrOne;
      // Update the results in the according weight category
      if (competitionBout?.weightCategory != null) {
        broadcastUpdateMany(
          (obfuscate) async {
            return await CompetitionBoutController().getMany(
              conditions: ['weight_category_id = @id'],
              substitutionValues: {'id': competitionBout!.weightCategory?.id},
              obfuscate: obfuscate,
            );
          },
          filterType: CompetitionWeightCategory,
          filterId: competitionBout?.weightCategory?.id,
        );
      }
    }
  } else if (single is Organization) {
    // SpecialCase: the full Organization list has to be updated with no filter, shouldn't occur often
    _broadcastUpdateManyInListOfFilter(single);
  } else if (single is TeamClubAffiliation) {
    broadcastUpdateMany<Team>(
      (obfuscate) async => (await TeamClubAffiliationController().getMany(
        conditions: ['club_id = @id'],
        substitutionValues: {'id': single.club.id},
        obfuscate: obfuscate,
      )).map((tca) => tca.team).toList(),
      filterType: Club,
      filterId: single.club.id,
    );

    broadcastUpdateMany<Club>(
      (obfuscate) async => (await TeamClubAffiliationController().getMany(
        conditions: ['team_id = @id'],
        substitutionValues: {'id': single.team.id},
        obfuscate: obfuscate,
      )).map((tca) => tca.club).toList(),
      filterType: Team,
      filterId: single.team.id,
    );
  } else if (single is TeamMatch) {
    final teamMatchController = TeamMatchController();

    broadcastUpdateMany<TeamMatch>(
      (obfuscate) async {
        final homeMatches = await teamMatchController.getManyFromQuery(
          TeamController.teamMatchesQuery,
          substitutionValues: {'id': single.home.team.id},
          obfuscate: obfuscate,
        );
        return homeMatches;
      },
      filterType: Team,
      filterId: single.home.team.id,
    );

    broadcastUpdateMany<TeamMatch>(
      (obfuscate) async {
        final guestMatches = await teamMatchController.getManyFromQuery(
          TeamController.teamMatchesQuery,
          substitutionValues: {'id': single.guest.team.id},
          obfuscate: obfuscate,
        );
        return guestMatches;
      },
      filterType: Team,
      filterId: single.guest.team.id,
    );
  }
}

void broadcastDependantsRaw<T extends DataObject>(Map<String, dynamic> single) async {
  directDataObjectRelations[T]?.forEach((propertyType, relations) {
    for (final relation in relations.where((relation) => relation.isListed)) {
      _broadcastUpdateManyRawInListOfFilter(T, single, propertyType, relation.foreignKey, const []);
    }
  });

  if (T == Organization) {
    // SpecialCase: the full Organization list has to be updated with no filter, shouldn't occur often
    broadcastUpdateManyRaw(
      (obfuscate) async => await OrganizationController().getManyRaw(obfuscate: obfuscate),
      dataType: Organization,
    );
  } else if (T == TeamClubAffiliation) {
    broadcastUpdateManyRaw(
      (obfuscate) async => (await TeamClubAffiliationController().getMany(
        conditions: ['club_id = @id'],
        substitutionValues: {'id': single['club_id']},
        obfuscate: obfuscate,
      )).map((tca) => tca.team.toRaw()).toList(),
      dataType: Team,
      filterType: Club,
      filterId: single['club_id'],
    );

    broadcastUpdateManyRaw(
      (obfuscate) async => (await TeamClubAffiliationController().getMany(
        conditions: ['team_id = @id'],
        substitutionValues: {'id': single['team_id']},
        obfuscate: obfuscate,
      )).map((tca) => tca.club.toRaw()).toList(),
      dataType: Club,
      filterType: Team,
      filterId: single['team_id'],
    );
  } else if (T == TeamMatch) {
    final teamMatchController = TeamMatchController();

    final homeTeamId = (await EntityController.query(
      TeamLineupController().teamIdStmt,
      substitutionValues: {'id': single['home_id']},
    ))['team_id'];
    final homeMatches = await teamMatchController.getManyRawFromQuery(
      TeamController.teamMatchesQuery,
      substitutionValues: {'id': homeTeamId},
    );
    broadcastUpdateManyRaw(
      (obfuscate) async => homeMatches,
      dataType: TeamMatch,
      filterType: Team,
      filterId: homeTeamId,
    );

    final guestTeamId = (await EntityController.query(
      TeamLineupController().teamIdStmt,
      substitutionValues: {'id': single['guest_id']},
    ))['team_id'];
    final guestMatches = await teamMatchController.getManyRawFromQuery(
      TeamController.teamMatchesQuery,
      substitutionValues: {'id': guestTeamId},
    );
    broadcastUpdateManyRaw(
      (obfuscate) async => guestMatches,
      dataType: TeamMatch,
      filterType: Team,
      filterId: guestTeamId,
    );
  }
}

final websocketHandler = webSocketHandler((WebSocketChannel webSocket, String? subProtocol) {
  _logger.fine('New websocket connection: ${webSocket.hashCode}');
  webSocketPool[webSocket] = AccessControl(null);
  webSocket.stream.listen(
    (message) async {
      // The WebSocket only pushes data to clients. Requests, which need an answer, e.g. to read or write data,
      // go via REST.
      final authorization = jsonDecode(message)['authorization'];
      if (authorization == null) {
        _logger.warning('Ignored WebSocket message, as only the authorization is accepted: ${webSocket.hashCode}');
        return;
      }
      webSocketPool[webSocket] = AccessControl(await BearerAuthService.fromHeader(authorization).getUser());
    },
    onDone: () {
      webSocketPool.remove(webSocket);
      _logger.fine(
        'Websocket connection done: ${webSocket.hashCode}, Code: ${webSocket.closeCode}, Reason: ${webSocket.closeReason}',
      );
    },
    onError: (err, st) {
      _logger.warning('Websocket connection error: ${webSocket.hashCode}', err, st);
    },
  );
}, pingInterval: Duration(seconds: env.webSocketPingIntervalSecs ?? 30));
