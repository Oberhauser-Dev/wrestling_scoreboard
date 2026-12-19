import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/team_match.dart';
import 'package:wrestling_scoreboard_common/common.dart';

extension PermissionScopeTypeLocalization on PermissionScopeType {
  IconData get icon => switch (this) {
    PermissionScopeType.global => Icons.public,
    PermissionScopeType.organization => Icons.corporate_fare,
    PermissionScopeType.club => Icons.foundation,
    PermissionScopeType.competition => Icons.leaderboard,
    PermissionScopeType.teamMatch => Icons.event,
  };

  String localize(BuildContext context) {
    final localizations = context.l10n;
    return switch (this) {
      PermissionScopeType.global => localizations.global,
      PermissionScopeType.organization => localizations.organization,
      PermissionScopeType.club => localizations.club,
      PermissionScopeType.competition => localizations.competition,
      PermissionScopeType.teamMatch => localizations.match,
    };
  }
}

extension PermissionScopeLocalization on DataObject {
  /// The name of an entity, on which a [UserPermission] can be granted.
  String localizeScope(BuildContext context) => switch (this) {
    final Organization organization => organization.name,
    final Club club => club.name,
    final Competition competition => competition.name,
    final TeamMatch teamMatch => teamMatch.localize(context),
    _ => throw ArgumentError.value(this, 'scope', 'Not a scope of a permission'),
  };
}

extension UserPermissionLocalization on UserPermission {
  /// The name of the scope, or that the permission is global.
  String localizeScopeName(BuildContext context) => scope?.localizeScope(context) ?? scopeType.localize(context);
}
