import 'package:shelf/shelf.dart';
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/controllers/common/organizational_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/common/shelf_controller.dart';
import 'package:wrestling_scoreboard_server/controllers/team_controller.dart';
import 'package:wrestling_scoreboard_server/request.dart';
import 'package:wrestling_scoreboard_server/services/access_control.dart';

class ClubController extends ShelfController<Club> with OrganizationalController<Club> {
  static final ClubController _singleton = ClubController._internal();

  factory ClubController() {
    return _singleton;
  }

  ClubController._internal() : super();

  @override
  Future<Club> updateOrCreateSingleOfOrg(
    Club dataObject, {
    Future<Club> Function(Club? previous)? onUpdateOrCreate,
    Future<void> Function(Club? previous, Club current)? onUpdatedOrCreated,
  }) async {
    // Keep previous imageUri on import
    onUpdateOrCreate ??= (previous) async => dataObject.copyWith(imageUri: dataObject.imageUri ?? previous?.imageUri);
    return super.updateOrCreateSingleOfOrg(
      dataObject,
      onUpdateOrCreate: onUpdateOrCreate,
      onUpdatedOrCreated: onUpdatedOrCreated,
    );
  }

  static const teamsQuery =
      '''
        SELECT t.*
        FROM ${Team.cTableName} AS t
        JOIN ${TeamClubAffiliation.cTableName} AS tca ON t.id = tca.team_id
        WHERE tca.club_id = @id
        ORDER BY t.name;''';

  Future<Response> requestTeams(Request request, AccessControl access, String id) async {
    final bool obfuscate = await access.checkRead(TeamController(), (type: Club, id: int.parse(id)));
    return TeamController().handleGetRequestManyFromQuery(
      isRaw: request.isRaw,
      sqlQuery: teamsQuery,
      substitutionValues: {'id': id},
      obfuscate: obfuscate,
    );
  }
}
