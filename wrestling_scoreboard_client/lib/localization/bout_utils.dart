import 'package:material_ui/material_ui.dart';
import 'package:wrestling_scoreboard_client/theme/role_colors.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/weight_class.dart';
import 'package:wrestling_scoreboard_common/common.dart';

extension BoutRoleLocalization on BoutRole {
  MaterialColor color(BuildContext context) {
    final roleColors = context.roleColors;
    return this == BoutRole.red ? roleColors.red : roleColors.blue;
  }

  String localize(BuildContext context) {
    final localizations = context.l10n;
    return this == BoutRole.red ? localizations.red : localizations.blue;
  }
}

extension BoutLocalization on Bout {
  String title(BuildContext context) {
    final localizations = context.l10n;
    return '${r?.fullName(context) ?? localizations.participantVacant} vs. ${b?.fullName(context) ?? localizations.participantVacant}';
  }
}

extension TeamMatchBoutLocalization on TeamMatchBout {
  String title(BuildContext context) {
    final weightClass = this.weightClass;
    return '${weightClass == null ? '' : '${weightClass.abbreviation(context)} | '}'
        '${bout.title(context)}';
  }
}

extension AtheleteBoutStateLocalization on AthleteBoutState {
  String fullName(BuildContext context) {
    return membership.person.fullName;
  }

  String get surname => membership.person.surname;

  String get prename => membership.person.prename;
}
