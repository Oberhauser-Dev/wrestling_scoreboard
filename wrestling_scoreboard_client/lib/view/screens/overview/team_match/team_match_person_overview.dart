import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/person_role.dart';
import 'package:wrestling_scoreboard_client/localization/team_match.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/team_match/team_match_person_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/common.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/person_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/team_match/team_match_overview.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_client/view/widgets/font.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/image.dart';
import 'package:wrestling_scoreboard_client/view/widgets/info.dart';
import 'package:wrestling_scoreboard_client/view/widgets/tab_group.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class TeamMatchPersonOverview extends ConsumerWidget {
  static const route = 'team_match_person';

  static void navigateTo(BuildContext context, TeamMatchPerson dataObject) {
    context.push('/$route/${dataObject.id}');
  }

  final int id;
  final TeamMatchPerson? teamMatchPerson;

  const TeamMatchPersonOverview({super.key, required this.id, this.teamMatchPerson});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;
    return SingleConsumer<TeamMatchPerson>(
      id: id,
      initialData: teamMatchPerson,
      builder: (context, teamMatchPerson) {
        final description = InfoWidget(
          obj: teamMatchPerson,
          editPage: TeamMatchPersonEdit(
            initialTeamMatch: teamMatchPerson.teamMatch,
            initialOrganization: teamMatchPerson.teamMatch.organization!,
            teamMatchPerson: teamMatchPerson,
          ),
          onDelete: () async => (await ref.read(dataManagerProvider)).deleteSingle<TeamMatchPerson>(teamMatchPerson),
          classLocale: localizations.official,
          children: [
            ContentItem(
              title: teamMatchPerson.person.fullName,
              subtitle: localizations.person,
              icon: teamMatchPerson.person.imageUri == null
                  ? Icon(Icons.person)
                  : CircularImage(imageUri: teamMatchPerson.person.imageUri!),
              onTap: () => PersonOverview.navigateTo(context, teamMatchPerson.person),
            ),
            ContentItem.icon(
              title: teamMatchPerson.teamMatch.localize(context),
              subtitle: localizations.match,
              iconData: Icons.event,
              onTap: () => TeamMatchOverview.navigateTo(context, teamMatchPerson.teamMatch),
            ),
            ContentItem.icon(
              title: teamMatchPerson.role.localize(context),
              subtitle: localizations.role,
              iconData: Icons.label,
            ),
          ],
        );
        return OverviewScaffold(
          label: '${localizations.official} (${localizations.match})',
          details: '${teamMatchPerson.person.fullName} | ${teamMatchPerson.role.localize(context)}',
          tabs: [Tab(child: HeadingText(localizations.info))],
          body: TabGroup(items: [description]),
        );
      },
    );
  }
}
