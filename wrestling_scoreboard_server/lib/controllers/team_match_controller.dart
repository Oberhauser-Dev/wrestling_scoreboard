import 'package:logging/logging.dart';
import 'package:postgres/postgres.dart' as psql;
import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/athlete_bout_state_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_action_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/bout_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/entity_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/exceptions.dart';
import 'package:wrestling_scoreboard_server/controllers/common/import_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/organizational_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/websocket_handler.dart';
import 'package:wrestling_scoreboard_server/controllers/division_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/membership_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_bout_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/api.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

final _logger = Logger('TeamMatchController');

class TeamMatchController extends ShelfController<TeamMatch>
    with OrganizationalController<TeamMatch>, ImportController<TeamMatch> {
  static final TeamMatchController _singleton = TeamMatchController._internal();

  factory TeamMatchController() {
    return _singleton;
  }

  TeamMatchController._internal() : super();

  static const _boutsQuery =
      '''
        SELECT f.* 
        FROM ${Bout.cTableName} as f 
        JOIN ${TeamMatchBout.cTableName} AS tmf ON tmf.bout_id = f.id
        WHERE tmf.team_match_id = @id
        ORDER BY tmf.pos;''';

  Future<Response> requestBouts(Request request, AccessControl access, String id) async {
    final bool obfuscate = await access.checkRead(BoutController(), (type: TeamMatch, id: int.parse(id)));

    return BoutController().handleGetRequestManyFromQuery(
      isRaw: request.isRaw,
      sqlQuery: _boutsQuery,
      substitutionValues: {'id': id},
      obfuscate: obfuscate,
    );
  }

  /// isReset: delete all previous Bouts and TeamMatchBouts, else reuse the states
  Future<Response> generateInitialBouts(Request request, AccessControl access, String id) async {
    // The bouts belong to the match.
    await access.checkUpdate(this, int.parse(id));
    final isReset = (request.url.queryParameters['isReset'] ?? '').parseBool();
    final teamMatch = (await getSingle(int.parse(id), obfuscate: false));
    final oldTmBouts = (await TeamMatchBoutController().getByTeamMatch(teamMatch.id!, obfuscate: false));
    final leagueWeightClasses = teamMatch.league?.id == null
        ? <LeagueWeightClass>[]
        : (await LeagueController().getLeagueWeightClasses(
            teamMatch.league!.id.toString(),
            seasonPartition: teamMatch.seasonPartition,
            obfuscate: false,
          ));
    List<WeightClass> weightClasses = leagueWeightClasses.map((lwc) => lwc.weightClass).toList();
    if (weightClasses.isEmpty) {
      final divisionWeightClasses = teamMatch.league?.division.id == null
          ? <DivisionWeightClass>[]
          : (await DivisionController().getDivisionWeightClasses(
              teamMatch.league!.division.id.toString(),
              seasonPartition: teamMatch.seasonPartition,
              obfuscate: false,
            ));
      weightClasses = divisionWeightClasses.map((dwc) => dwc.weightClass).toList();
    }

    final homeParticipations = await TeamLineupParticipationController().getMany(
      conditions: ['lineup_id = @id'],
      substitutionValues: {'id': teamMatch.home.id},
      obfuscate: false,
    );
    final guestParticipations = await TeamLineupParticipationController().getMany(
      conditions: ['lineup_id = @id'],
      substitutionValues: {'id': teamMatch.guest.id},
      obfuscate: false,
    );

    final newBouts = await teamMatch.generateBouts([homeParticipations, guestParticipations], weightClasses);
    final tmBouts = List.of(newBouts);
    await Future.forEach(newBouts.asMap().entries, (MapEntry<int, TeamMatchBout> entry) async {
      var tmb = entry.value;
      final hasRed = tmb.bout.r != null;
      final hasBlue = tmb.bout.b != null;
      // Get bout of teamMatch that has the same participants and the same weightClass
      final res = await BoutController().getManyRawFromQuery('''
        SELECT tmf.*
        FROM team_match_bout AS tmf
        JOIN bout ON bout.id = tmf.bout_id
        ${hasRed ? 'JOIN athlete_bout_state AS ps_red ON ps_red.id = bout.red_id' : ''}
        ${hasBlue ? 'JOIN athlete_bout_state AS ps_blue ON ps_blue.id = bout.blue_id' : ''}
        WHERE tmf.weight_class_id = ${tmb.weightClass!.id}
        AND tmf.team_match_id = ${teamMatch.id}
        AND ${hasRed ? 'ps_red.membership_id = ${tmb.bout.r!.membership.id}' : 'bout.red_id IS NULL'}
        AND ${hasBlue ? 'ps_blue.membership_id = ${tmb.bout.b!.membership.id}' : 'bout.blue_id IS NULL'};
        ''');
      if (res.isEmpty) {
        // Create ParticipantState to be stored in the team match bout
        Bout bout = tmb.bout;
        if (bout.r != null) {
          bout = bout.copyWith(r: await AthleteBoutStateController().createSingleReturn(bout.r!));
        }
        if (bout.b != null) {
          bout = bout.copyWith(b: await AthleteBoutStateController().createSingleReturn(bout.b!));
        }
        bout = await BoutController().createSingleReturn(bout);
        tmb = await TeamMatchBoutController().createSingleReturn(tmb.copyWith(bout: bout));
        tmBouts[entry.key] = tmb;
      } else {
        tmb = tmb.copyWithId(res.first['id']);
        tmBouts[entry.key] = await TeamMatchBout.fromRaw(
          res.first,
          <T extends DataObject>(id) => EntityController.getSingleFromDataType<T>(id, obfuscate: false),
        );
        final conn = PostgresDb().connection;
        await conn.execute('UPDATE team_match_bout SET pos = ${tmb.pos} WHERE id = ${tmb.id};');
      }
    });
    if (isReset) {
      await Future.forEach(oldTmBouts, (TeamMatchBout tmBout) async {
        if (tmBout.id != null) {
          await TeamMatchBoutController().deleteSingle(tmBout.id!);
          // Bout, AthleteBoutState and BoutActions are deleted subsequently
        }
      });
    } else {
      // Get old bouts, which aren't reused anymore and delete them.
      final unusedBouts = oldTmBouts.where((oldBout) => tmBouts.every((newBout) => newBout.id != oldBout.id));
      await Future.forEach(unusedBouts, (TeamMatchBout tmb) async {
        if (tmb.id != null) {
          await TeamMatchBoutController().deleteSingle(tmb.id!);
          // Bout, AthleteBoutState and BoutActions are deleted subsequently
        }
      });
    }

    broadcastUpdateMany<TeamMatchBout>(
      (obfuscate) async {
        final List<TeamMatchBout> teamMatchBouts;
        if (obfuscate) {
          teamMatchBouts = await TeamMatchBoutController().getByTeamMatch(teamMatch.id!, obfuscate: obfuscate);
        } else {
          teamMatchBouts = tmBouts;
        }
        return teamMatchBouts;
      },
      filterType: TeamMatch,
      filterId: teamMatch.id,
    );

    return Response.ok('{"status": "success"}');
  }

  @override
  Future<void> afterUpdate(TeamMatch single, {required TeamMatch previous}) async {
    final hasMoved = previous.league?.id != single.league?.id;
    // The matches are ordered by date, and the league table depends on the teams.
    if (hasMoved ||
        previous.date != single.date ||
        previous.home.id != single.home.id ||
        previous.guest.id != single.guest.id) {
      broadcastByLeague(single.league?.id);
      if (hasMoved) broadcastByLeague(previous.league?.id);
    }
  }

  /// Broadcasts the list of the league with the [id].
  void broadcastByLeague(int? id) {
    if (id == null) return;
    broadcastUpdateMany<TeamMatch>(
      (obfuscate) async =>
          await getMany(conditions: ['league_id = @id'], substitutionValues: {'id': id}, obfuscate: obfuscate),
      filterType: League,
      filterId: id,
    );
  }

  Future<void> generateSubsequence(TeamMatch teamMatch) async {
    final obfuscate = false;
    final teamMatchBouts = await TeamMatchBoutController().getByTeamMatch(teamMatch.id!, obfuscate: obfuscate);
    if (teamMatchBouts.every((tmb) => tmb.bout.result != null)) {
      teamMatch = await TeamMatchController().getSingle(teamMatch.id!, obfuscate: obfuscate);
      final homeClassificationPoints = TeamMatch.getHomePoints(teamMatchBouts);
      final guestClassificationPoints = TeamMatch.getGuestPoints(teamMatchBouts);
      if (homeClassificationPoints > 0 || guestClassificationPoints > 0) {
        final home = teamMatch.home.copyWith(classificationPoints: homeClassificationPoints);
        final guest = teamMatch.guest.copyWith(classificationPoints: guestClassificationPoints);
        final endDate = teamMatch.endDate ?? MockableDateTime.now().toUtc();
        await TeamLineupController().updateSingle(home);
        broadcastUpdateSingle(
          (obfuscate) async =>
              obfuscate ? (await TeamLineupController().getSingle(teamMatch.home.id!, obfuscate: obfuscate)) : home,
          id: home.id!,
        );
        await TeamLineupController().updateSingle(guest);
        broadcastUpdateSingle(
          (obfuscate) async =>
              obfuscate ? (await TeamLineupController().getSingle(teamMatch.guest.id!, obfuscate: obfuscate)) : guest,
          id: guest.id!,
        );
        teamMatch = teamMatch.copyWith(home: home, guest: guest, endDate: endDate);
        await TeamMatchController().updateSingle(teamMatch);
        broadcastUpdateSingle(
          (obfuscate) async =>
              obfuscate ? (await TeamMatchController().getSingle(teamMatch.id!, obfuscate: obfuscate)) : teamMatch,
          id: teamMatch.id!,
        );
        // The result changes the league table.
        broadcastByLeague(teamMatch.league?.id);
      }
    }
  }

  @override
  Map<String, psql.Type?> getPostgresDataTypes() {
    return {'date': psql.Type.timestampTz, 'end_date': psql.Type.timestampTz, 'comment': psql.Type.text};
  }

  @override
  Stream<double> import({
    required WrestlingApi apiProvider,
    required TeamMatch entity,
    bool includeSubjacent = false,
  }) async* {
    final totalSteps = 1 + (includeSubjacent ? 1 : 0);
    int step = 0;

    final tmbMap = await apiProvider.importTeamMatchBouts(teamMatch: entity);
    List<TeamMatchBout> teamMatchBouts = tmbMap.keys.toList();

    // Do not override existing bouts and lineups, if they are not present in the API (yet).
    if (teamMatchBouts.isNotEmpty) {
      // Bouts created locally (e.g. via generateInitialBouts) have no orgSyncId and would be deleted
      // including their bout actions. Link them to the imported bout of the same weight class instead.
      // The actual update happens later.
      final previousTeamMatchBouts = await TeamMatchBoutController().getByTeamMatch(entity.id!, obfuscate: false);
      for (final prevTmb in previousTeamMatchBouts.where((tmb) => tmb.orgSyncId == null)) {
        final importedTmb = teamMatchBouts.where((tmb) => tmb.weightClass?.id == prevTmb.weightClass?.id).firstOrNull;
        if (importedTmb == null) continue;
        await BoutController().updateSingle(
          prevTmb.bout.copyWith(orgSyncId: importedTmb.bout.orgSyncId, organization: importedTmb.bout.organization),
        );
        await TeamMatchBoutController().updateSingle(
          prevTmb.copyWith(orgSyncId: importedTmb.orgSyncId, organization: importedTmb.organization),
        );
      }

      teamMatchBouts = await TeamMatchBoutController().updateOrCreateManyOfOrg(
        teamMatchBouts,
        filterType: TeamMatch,
        filterId: entity.id,
        onUpdateOrCreate: (previous, current) async {
          var bout = current.bout;
          final actions = tmbMap[current]!.actions;

          bout = await BoutController().updateOrCreateSingleOfOrg(
            bout,
            onUpdateOrCreate: (previousBout) async {
              return bout.copyWith(
                r: await _saveDeepAthleteBoutState(
                  bout.r,
                  previousAthleteBoutState: previousBout?.r,
                  lineup: entity.home,
                  weightClass: current.weightClass!,
                ),
                b: await _saveDeepAthleteBoutState(
                  bout.b,
                  previousAthleteBoutState: previousBout?.b,
                  lineup: entity.guest,
                  weightClass: current.weightClass!,
                ),
                // Do not override existing duration, if it is not present in the API (yet).
                duration: bout.duration == Duration.zero ? (previousBout?.duration ?? bout.duration) : bout.duration,
              );
            },
          );

          // Do not override existing bout actions, if they are not present in the API (yet).
          if (actions.isNotEmpty) {
            // Add missing id to bout of boutActions
            final Iterable<BoutAction> boutActions = actions.map((action) => action.copyWith(bout: bout));
            await BoutActionController().updateOnDiffMany(boutActions.toList(), filterType: Bout, filterId: bout.id);
          }
          return current.copyWith(bout: bout);
        },
        onDelete: (previous) async {
          // BoutActions are deleted within BoutController().deleteSingle(id)
        },
        onDeleted: (previous) async {
          // Bout is deleted within TeamMatchBoutController().deleteSingle(id)
          // AthleteBoutState is deleted within BoutController().deleteSingle(id)
        },
      );

      final eligibilityStatusTexts = Map.fromEntries(
        tmbMap.entries.map((entry) => MapEntry(entry.key.weightClass!, entry.value.eligibilityStatusTexts)),
      );
      await _updateLineupParticipations(
        entity.home,
        Map.fromEntries(teamMatchBouts.map((tmb) => MapEntry(tmb.weightClass!, tmb.bout.r))),
        eligibilityStatusTexts: eligibilityStatusTexts.map((wc, texts) => MapEntry(wc, texts[BoutRole.red])),
      );
      await _updateLineupParticipations(
        entity.guest,
        Map.fromEntries(teamMatchBouts.map((tmb) => MapEntry(tmb.weightClass!, tmb.bout.b))),
        eligibilityStatusTexts: eligibilityStatusTexts.map((wc, texts) => MapEntry(wc, texts[BoutRole.blue])),
      );
    }

    yield (++step) / totalSteps;

    updateLastImportUtcDateTime(entity.id!);
    if (includeSubjacent) {
      // Nothing to do
      yield (++step) / totalSteps;
    }
  }

  Future<void> _updateLineupParticipations(
    TeamLineup lineup,
    Map<WeightClass, AthleteBoutState?> participantsMap, {
    required Map<WeightClass, String?> eligibilityStatusTexts,
  }) async {
    final updated = participantsMap.entries
        .map((entry) {
          final weightClass = entry.key;
          final athleteBoutState = entry.value;
          if (athleteBoutState == null) return null;
          return TeamLineupParticipation(
            lineup: lineup,
            membership: athleteBoutState.membership,
            weight: null, // TODO: Weight not available in import (yet)
            weightClass: weightClass,
            eligibilityStatusText: eligibilityStatusTexts[weightClass],
          );
        })
        .nonNulls
        .toList();
    await TeamLineupParticipationController().updateOnDiffMany(
      updated,
      filterType: TeamLineup,
      filterId: lineup.id,
      // Keep previous weight on import
      // TODO: remove when weight is available on import.
      modify: (previous) {
        return [
          ...updated.map((c) {
            final previousParticipation = previous
                .where((p) => p.weightClass == c.weightClass && !p.isSubstitute)
                .firstOrNull;
            return c.copyWith(
              weight: c.weight ?? previousParticipation?.weight,
              // Keep the status, if not provided by the import, as it may have been adapted by hand.
              eligibilityStatusText:
                  c.eligibilityStatusText ??
                  (previousParticipation?.membership.id == c.membership.id
                      ? previousParticipation?.eligibilityStatusText
                      : null),
            );
          }),
          // Keep substitutes, as they are not part of the import, unless they became the regular participant.
          ...previous
              .where(
                (p) =>
                    p.isSubstitute &&
                    !updated.any((c) => c.weightClass == p.weightClass && c.membership.id == p.membership.id),
              )
              .map((p) => p.copyWithId(null)),
        ];
      },
    );
  }

  Future<AthleteBoutState?> _saveDeepAthleteBoutState(
    AthleteBoutState? athleteBoutState, {
    AthleteBoutState? previousAthleteBoutState,
    required TeamLineup lineup,
    required WeightClass weightClass,
  }) async {
    if (athleteBoutState != null) {
      final person = await PersonController().updateOrCreateSingleOfOrg(athleteBoutState.membership.person);

      Membership membership = athleteBoutState.membership.copyWith(person: person);
      try {
        membership = await MembershipController().updateOrCreateSingleOfOrg(membership);
      } on InvalidParameterException catch (e, st) {
        final existingMemberships = await MembershipController().getMany(
          conditions: ['person_id = @pid', 'club_id = @cid'],
          substitutionValues: {'pid': person.id, 'cid': membership.club.id},
          obfuscate: false,
        );
        if (existingMemberships.isNotEmpty) {
          final existingMembership = existingMemberships.first;
          _logger.warning(
            'Membership with club ${membership.club.id} and ${person.id} already exists. '
            'Update the membership no from "${existingMembership.no}" to "${membership.no}"',
            e,
            st,
          );
          membership = await MembershipController().updateOnDiffSingle(membership, previous: existingMembership);
        } else {
          rethrow;
        }
      }

      athleteBoutState = await AthleteBoutStateController().updateOnDiffSingle(
        athleteBoutState.copyWith(membership: membership),
        previous: previousAthleteBoutState,
      );

      return athleteBoutState;
    }
    return null;
  }

  @override
  Organization? getOrganization(TeamMatch entity) {
    return entity.organization;
  }
}
