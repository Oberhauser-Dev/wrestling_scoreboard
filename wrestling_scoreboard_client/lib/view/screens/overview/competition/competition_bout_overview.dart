import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/competition.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/display/bout/competition_bout_display.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_bout_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/bout_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_overview.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class CompetitionBoutOverview extends ConsumerWidget with BoutOverview<CompetitionBout> {
  static const route = 'competition_bout';

  static void navigateTo(BuildContext context, CompetitionBout dataObject) {
    context.push(
      '/${CompetitionOverview.route}/${dataObject.competition.id}/${CompetitionBoutOverview.route}/${dataObject.id}',
    );
  }

  final int id;
  final CompetitionBout? competitionBout;

  CompetitionBoutOverview({super.key, required this.id, this.competitionBout});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;

    return SingleConsumer<CompetitionBout>(
      id: id,
      initialData: competitionBout,
      builder: (context, competitionBout) {
        // final bout = competitionBout.bout;
        // Future<List<BoutAction>> getActions() => ref.readAsync(
        //     manyDataStreamProvider<BoutAction, Bout>(ManyProviderData<BoutAction, Bout>(filterObject: bout)).future);

        // final pdfAction = IconButton(
        //   icon: const Icon(Icons.print),
        //   onPressed: () async {
        //     final actions = await getActions();
        //     final boutRules = await ref.readAsync(manyDataStreamProvider<BoutResultRule, BoutConfig>(
        //                 ManyProviderData<BoutResultRule, BoutConfig>(
        //                     filterObject: competitionBout.competition.boutConfig))
        //             .future);
        //     final isTimeCountDown = await ref.read(timeCountDownProvider);
        //     if (context.mounted) {
        //       final bytes = await ScoreSheet(
        //         bout: bout,
        //         boutActions: actions,
        //         buildContext: context,
        //         wrestlingEvent: competitionBout.competition,
        //         boutConfig: competitionBout.competition.boutConfig,
        //         boutRules: boutRules,
        //         isTimeCountDown: isTimeCountDown,
        //         weightClass: competitionBout.weightClass,
        //       ).buildPdf();
        //       Printing.sharePdf(bytes: bytes, filename: '${bout.getFileBaseName(competitionBout.competition)}.pdf');
        //     }
        //   },
        // );

        return buildOverview(
          context,
          ref,
          classLocale: localizations.bout,
          editPage: CompetitionBoutEdit(
            competitionBout: competitionBout,
            initialCompetition: competitionBout.competition,
          ),
          onDelete: () async => (await ref.read(dataManagerProvider)).deleteSingle<CompetitionBout>(competitionBout),
          tiles: [
            ContentItem.icon(
              title: competitionBout.mat?.toString() ?? '-',
              subtitle: localizations.mat,
              iconData: Icons.adjust,
            ),
            ContentItem.icon(
              title: competitionBout.round?.toString() ?? '-',
              subtitle: localizations.round,
              iconData: Icons.restart_alt,
            ),
            ContentItem.icon(
              title: competitionBout.roundType.localize(context),
              subtitle: localizations.roundType,
              iconData: Icons.restart_alt,
            ),
            ContentItem.icon(
              title: localizations.boutForRank(competitionBout.displayRanks ?? '–'),
              subtitle: localizations.rank,
              iconData: Icons.leaderboard,
            ),
            ContentItem.icon(
              title: competitionBout.competition.name,
              subtitle: localizations.competition,
              iconData: Icons.event,
              onTap: () => CompetitionOverview.navigateTo(context, competitionBout.competition),
            ),
            ContentItem.icon(
              title: competitionBout.phasePos.toString(),
              subtitle: localizations.phase,
              iconData: Icons.stairs,
            ),
          ],
          actions: [
            // pdfAction,
            DefaultResponsiveScaffoldActionItem(
              style: ResponsiveScaffoldActionItemStyle.elevatedIconAndText,
              icon: const Icon(Icons.tv),
              onTap: () => CompetitionBoutDisplay.navigateTo(context, competitionBout),
              label: localizations.display,
            ),
          ],
          dataId: competitionBout.bout.id!,
          initialData: competitionBout.bout,
          subClassData: competitionBout,
          boutConfig: competitionBout.competition.boutConfig,
        );
      },
    );
  }
}

// extension BoutFileExt on Bout {
//   String getFileBaseName(WrestlingEvent event) {
//     final fileNameBuilder = [
//       event.date.toFileNameDateFormat(),
//       id?.toString(),
//       r?.membership.person.surname,
//       '–',
//       b?.membership.person.surname,
//     ];
//     fileNameBuilder.removeWhere((e) => e == null || e.isEmpty);
//     return fileNameBuilder.join('_').sanitizedFileName;
//   }
// }
