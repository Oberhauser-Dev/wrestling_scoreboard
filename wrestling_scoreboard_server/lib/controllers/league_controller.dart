import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/import_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/organizational_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_team_participation_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/league_weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_lineup_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_match_person_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/weight_class_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';
import 'package:wrestling_scoreboard_server/services/api.dart';

class LeagueController extends ShelfController<League> with OrganizationalController<League>, ImportController<League> {
  static final LeagueController _singleton = LeagueController._internal();

  factory LeagueController() {
    return _singleton;
  }

  LeagueController._internal() : super();

  static String _weightClassesQuery(bool filterBySeasonPartition) =>
      '''
        SELECT wc.* 
        FROM ${WeightClass.cTableName} as wc
        JOIN ${LeagueWeightClass.cTableName} AS dwc ON dwc.weight_class_id = wc.id
        WHERE dwc.league_id = @id ${filterBySeasonPartition ? 'AND dwc.season_partition = @season_partition' : ''}
        ORDER BY dwc.pos;''';

  Future<Response> requestWeightClasses(Request request, AccessControl access, String id) async {
    return WeightClassController().handleGetRequestManyFromQuery(
      isRaw: request.isRaw,
      sqlQuery: _weightClassesQuery(false),
      substitutionValues: {'id': id},
      obfuscate: await access.checkRead(WeightClassController(), (type: League, id: int.parse(id))),
    );
  }

  Future<List<WeightClass>> getWeightClasses(String id, {int? seasonPartition, required bool obfuscate}) {
    return WeightClassController().getManyFromQuery(
      _weightClassesQuery(seasonPartition != null),
      substitutionValues: {'id': id, 'season_partition': ?seasonPartition},
      obfuscate: obfuscate,
    );
  }

  Future<List<LeagueWeightClass>> getLeagueWeightClasses(String id, {int? seasonPartition, required bool obfuscate}) {
    return LeagueWeightClassController().getMany(
      conditions: ['league_id = @id', if (seasonPartition != null) 'season_partition = @season_partition'],
      substitutionValues: {'id': id, 'season_partition': ?seasonPartition},
      orderBy: ['season_partition', 'pos'],
      obfuscate: obfuscate,
    );
  }

  @override
  Stream<double> import({
    required WrestlingApi apiProvider,
    required League entity,
    bool includeSubjacent = false,
  }) async* {
    final totalSteps = 2 + (includeSubjacent ? 1 : 0);
    int step = 0;
    final teamMatchMap = await apiProvider.importTeamMatches(league: entity);

    final teamMatchs = await TeamMatchController().updateOrCreateManyOfOrg(
      teamMatchMap.keys.toList(),
      filterType: League,
      filterId: entity.id,
      onUpdatedOrCreated: (previous, teamMatch) async {
        final officials = teamMatchMap.entries.where((tmm) => tmm.key.orgSyncId == teamMatch.orgSyncId).single.value;
        // Do not override existing officials, if they are not present in the API (yet).
        if (officials.isNotEmpty) {
          final updatedOfficials = await forEachFuture(officials.entries, (official) async {
            return MapEntry(
              official.key.id != null
                  ? official.key
                  : (await PersonController().updateOrCreateSingleOfOrg(official.key)),
              official.value,
            );
          });

          final importedTeamMatchPersons = updatedOfficials
              .map((official) => TeamMatchPerson(teamMatch: teamMatch, person: official.key, role: official.value))
              .toList();
          final importedRoles = importedTeamMatchPersons.map((tmp) => tmp.role).toSet();
          await TeamMatchPersonController().updateOnDiffMany(
            importedTeamMatchPersons,
            filterType: TeamMatch,
            filterId: teamMatch.id,
            // Only replace the roles, which are present in the import, keep all others.
            modify: (previous) => [
              ...previous.where((prev) => !importedRoles.contains(prev.role)).map((prev) => prev.copyWithId(null)),
              ...importedTeamMatchPersons,
            ],
          );
        }
      },
      onUpdateOrCreate: (prevTeamMatch, teamMatch) async {
        return teamMatch.copyWith(
          home: await TeamLineupController().updateOnDiffSingle(teamMatch.home, previous: prevTeamMatch?.home),
          guest: await TeamLineupController().updateOnDiffSingle(teamMatch.guest, previous: prevTeamMatch?.guest),
          // Do not override existing information
          comment: teamMatch.comment ?? prevTeamMatch?.comment,
          location: teamMatch.location ?? prevTeamMatch?.location,
          visitorsCount: teamMatch.visitorsCount ?? prevTeamMatch?.visitorsCount,
          endDate: teamMatch.endDate ?? prevTeamMatch?.endDate,
        );
      },
      onDelete: (previous) async {
        // Delete link to task of official person.
        // Do not delete persons themselves
        await TeamMatchPersonController().deleteMany(
          conditions: ['team_match_id=@id'],
          substitutionValues: {'id': previous.id},
        );
      },
      onDeleted: (previous) async {
        await TeamLineupController().tryDeleteSingle(previous.home.id!);
        await TeamLineupController().tryDeleteSingle(previous.guest.id!);
      },
    );
    yield (++step) / totalSteps;

    await forEachFuture(teamMatchs, (teamMatch) async {
      // Do not add teams to a league multiple times.
      final previousHomeTeamParticipation = await LeagueTeamParticipationController().getByLeagueAndTeamId(
        teamId: teamMatch.home.team.id!,
        leagueId: entity.id!,
        obfuscate: false,
      );
      if (previousHomeTeamParticipation == null) {
        await LeagueTeamParticipationController().createSingle(
          LeagueTeamParticipation(league: entity, team: teamMatch.home.team),
        );
      }
      final previousGuestTeamParticipation = await LeagueTeamParticipationController().getByLeagueAndTeamId(
        teamId: teamMatch.guest.team.id!,
        leagueId: entity.id!,
        obfuscate: false,
      );
      if (previousGuestTeamParticipation == null) {
        await LeagueTeamParticipationController().createSingle(
          LeagueTeamParticipation(league: entity, team: teamMatch.guest.team),
        );
      }
    });
    yield (++step) / totalSteps;

    updateLastImportUtcDateTime(entity.id!);
    if (includeSubjacent) {
      int subStep = 0;
      for (final teamMatch in teamMatchs) {
        final teamMatchProgress = TeamMatchController().import(
          entity: teamMatch,
          apiProvider: apiProvider,
          includeSubjacent: includeSubjacent,
        );

        await for (final progress in teamMatchProgress) {
          yield (step + ((subStep + progress) / teamMatchs.length)) / totalSteps;
        }
        yield (step + (++subStep / teamMatchs.length)) / totalSteps;
      }
      yield (++step) / totalSteps;
    }
  }

  @override
  Organization? getOrganization(League entity) {
    return entity.organization;
  }
}
