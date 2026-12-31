import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/date_time.dart';
import 'package:wrestling_scoreboard_client/localization/match_result_role.dart';
import 'package:wrestling_scoreboard_client/localization/person_role.dart';
import 'package:wrestling_scoreboard_client/localization/season.dart';
import 'package:wrestling_scoreboard_client/localization/team_match.dart';
import 'package:wrestling_scoreboard_client/models/organization_import_type.dart';
import 'package:wrestling_scoreboard_client/provider/data_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/services/print/pdf/pdf_sheet.dart';
import 'package:wrestling_scoreboard_client/services/print/pdf/score_sheet.dart';
import 'package:wrestling_scoreboard_client/services/print/pdf/team_match_transcript.dart';
import 'package:wrestling_scoreboard_client/services/print/pdf/team_match_weight_list.dart';
import 'package:wrestling_scoreboard_client/utils/export.dart';
import 'package:wrestling_scoreboard_client/utils/io.dart';
import 'package:wrestling_scoreboard_client/utils/provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/display/event/match_display.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/person_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/team_match/team_lineup_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/team_match/team_match_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/team_match/team_match_person_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/common.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/scratch_bout_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/actions.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/user_permission_list.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/team_match_bout_list.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/team_match/league_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/team_match/team_match_person_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/team_overview.dart';
import 'package:wrestling_scoreboard_client/view/widgets/auth.dart';
import 'package:wrestling_scoreboard_client/view/widgets/buttons.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';
import 'package:wrestling_scoreboard_client/view/widgets/font.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/image.dart';
import 'package:wrestling_scoreboard_client/view/widgets/info.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';
import 'package:wrestling_scoreboard_client/view/widgets/tab_group.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class TeamMatchOverview extends ConsumerWidget {
  static const route = 'match';

  static void navigateTo(BuildContext context, TeamMatch dataObject) {
    context.push('/$route/${dataObject.id}');
  }

  final int id;

  const TeamMatchOverview({required this.id, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;
    final navigator = Navigator.of(context);

    return SingleConsumer<TeamMatch>(
      id: id,
      builder: (context, match) {
        // The teamMatch also most likely has the updated lineups included,
        // as the match gets updated after its lineups (e.g. when updating the classification points).
        return SingleConsumer<Organization>(
          id: match.organization?.id,
          initialData: match.organization,
          builder: (context, organization) {
            final pdfAction = buildPrintActionItem(context, ref, match);

            return ConditionalOrganizationImportActionBuilder(
              id: id,
              organization: organization,
              importType: OrganizationImportType.teamMatch,
              builder: (context, importAction) {
                final items = [
                  InfoWidget(
                    obj: match,
                    editPage: TeamMatchEdit(teamMatch: match, initialOrganization: organization),
                    onDelete: () async => (await ref.read(dataManagerProvider)).deleteSingle<TeamMatch>(match),
                    classLocale: localizations.match,
                    children: [
                      ContentItem.icon(
                        title: match.no ?? '-',
                        subtitle: localizations.matchNumber,
                        iconData: Icons.tag,
                      ),
                      ContentItem.icon(
                        title: match.location ?? 'no location',
                        subtitle: localizations.place,
                        iconData: Icons.place,
                      ),
                      ContentItem.icon(
                        title: match.date.toDateTimeString(context),
                        subtitle: localizations.startDate,
                        iconData: Icons.event,
                      ),
                      ContentItem.icon(
                        title: match.endDate?.toDateTimeString(context) ?? '-',
                        subtitle: localizations.endDate,
                        iconData: Icons.event,
                      ),
                      SingleConsumer<TeamLineup>(
                        id: match.home.id!,
                        initialData: match.home,
                        builder: (context, homeLineup) {
                          return ContentItem.icon(
                            title: homeLineup.team.name,
                            subtitle: '${localizations.team} ${localizations.red}',
                            iconData: Icons.group,
                            onTap: () => TeamOverview.navigateTo(context, homeLineup.team),
                          );
                        },
                      ),
                      SingleConsumer<TeamLineup>(
                        id: match.guest.id!,
                        initialData: match.guest,
                        builder: (context, guestLineup) {
                          return ContentItem.icon(
                            title: guestLineup.team.name,
                            subtitle: '${localizations.team} ${localizations.blue}',
                            iconData: Icons.group,
                            onTap: () => TeamOverview.navigateTo(context, guestLineup.team),
                          );
                        },
                      ),
                      SingleConsumer<TeamLineup>(
                        id: match.home.id!,
                        initialData: match.home,
                        builder: (context, homeLineup) {
                          return SingleConsumer<TeamLineup>(
                            id: match.guest.id!,
                            initialData: match.guest,
                            builder: (context, guestLineup) {
                              return ContentItem.icon(
                                title:
                                    '${TeamMatch.getResultRole(home: homeLineup, guest: guestLineup)?.localize(context) ?? '-'} (${homeLineup.classificationPoints ?? '-'} : ${guestLineup.classificationPoints ?? '-'})',
                                subtitle: localizations.winner,
                                iconData: Icons.emoji_events,
                              );
                            },
                          );
                        },
                      ),
                      ContentItem.icon(
                        title: match.visitorsCount?.toString() ?? '-',
                        subtitle: localizations.visitors,
                        iconData: Icons.confirmation_number,
                      ),
                      ContentItem.icon(
                        title: match.comment ?? '-',
                        subtitle: localizations.remarks,
                        iconData: Icons.comment,
                      ),
                      ContentItem.icon(
                        title: match.league?.fullname ?? '-',
                        subtitle: localizations.league,
                        iconData: Icons.emoji_events,
                        onTap: match.league == null ? null : () => LeagueOverview.navigateTo(context, match.league!),
                      ),
                      ContentItem.icon(
                        title:
                            match.seasonPartition?.asSeasonPartition(
                              context,
                              match.league?.division.seasonPartitions,
                            ) ??
                            '-',
                        subtitle: localizations.seasonPartition,
                        iconData: Icons.sunny_snowing,
                      ),
                    ],
                  ),
                  if (match.league != null)
                    RestrictedBuilder(
                      entity: match,
                      builder: (context, canEdit) {
                        final items = [match.home, match.guest].map((lineup) {
                          return SingleConsumer<TeamLineup>(
                            id: lineup.id!,
                            initialData: lineup,
                            builder: (context, lineup) {
                              return ManyConsumer<Club, Team>(
                                filterObject: lineup.team,
                                builder: (context, clubs) {
                                  return ContentItem(
                                    title: lineup.team.name,
                                    // Do not wrap the loading animation in the icon, which leads to stuttering.
                                    icon: clubs.firstOrNull?.imageUri == null
                                        ? Icon(Icons.view_list)
                                        : CircularImage(imageUri: clubs.first.imageUri!),
                                    onTap: canEdit
                                        ? () async => handleSelectedLineup(context, ref, lineup, match, navigator)
                                        : null,
                                    trailing: IconButton(
                                      tooltip: localizations.print,
                                      icon: const Icon(Icons.print),
                                      onPressed: () => shareTeamMatchWeightList(context, ref, match, lineup),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        }).toList();
                        return GroupedList(
                          header: HeadingItem(
                            trailing: Restricted(
                              entity: match,
                              child: AsyncElevatedButton(
                                icon: const Icon(Icons.autorenew),
                                label: Text(localizations.pairBouts),
                                onTap: () async {
                                  final hasConfirmed = await showOkCancelDialog(
                                    context: context,
                                    title: Text(localizations.pairBouts),
                                    child: Text(localizations.warningBoutGenerate),
                                  );
                                  if (hasConfirmed && context.mounted) {
                                    await catchAsync(context, () async {
                                      final dataManager = await ref.read(dataManagerProvider);
                                      await dataManager.generateBouts<TeamMatch>(match, false);
                                      if (context.mounted) {
                                        await showOkDialog(
                                          context: context,
                                          child: Text(localizations.actionSuccessful),
                                        );
                                      }
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) => items[index],
                        );
                      },
                    ),
                  TeamMatchBoutList(filterObject: match),
                  FilterableManyConsumer<TeamMatchPerson, TeamMatch>.addOrCreate(
                    context: context,
                    addPageBuilder: (context) =>
                        TeamMatchPersonEdit(initialTeamMatch: match, initialOrganization: match.organization!),
                    createPageBuilder: (context) => PersonEdit(
                      initialOrganization: match.organization!,
                      onCreated: (person) async {
                        // TODO: ability to change role inside another implementation of PersonEdit.
                        await (await ref.read(dataManagerProvider)).createOrUpdateSingle(
                          TeamMatchPerson(teamMatch: match, person: person, role: PersonRole.steward),
                        );
                      },
                    ),
                    filterObject: match,
                    itemBuilder: (context, teamMatchPerson) {
                      return ContentItem(
                        title: '${teamMatchPerson.role.localize(context)} | ${teamMatchPerson.person.fullName}',
                        icon: teamMatchPerson.person.imageUri == null
                            ? Icon(teamMatchPerson.role.icon)
                            : CircularImage(imageUri: teamMatchPerson.person.imageUri!),
                        onTap: () async => TeamMatchPersonOverview.navigateTo(context, teamMatchPerson),
                      );
                    },
                  ),
                ];
                return FavoriteScaffold<TeamMatch>(
                  dataObject: match,
                  label: localizations.match,
                  details: '${match.home.team.name} - ${match.guest.team.name}',
                  actions: [
                    DefaultResponsiveScaffoldActionItem(
                      onTap: () async => ScratchBoutOverview.navigateTo(
                        context,
                        ref,
                        boutConfig: match.league?.division.boutConfig ?? TeamMatch.defaultBoutConfig,
                      ),
                      icon: const Icon(Icons.rocket_launch),
                      label: localizations.launchScratchBout,
                    ),
                    ?importAction,
                    OrganizationReportActionItem(
                      context: context,
                      organization: organization,
                      onTap: (reporter) async {
                        final teamMatchBouts = await _getBouts(ref, match: match);
                        final boutMap = Map.fromEntries(
                          await Future.wait(
                            teamMatchBouts.map((bout) async => MapEntry(bout, await _getActions(ref, bout: bout.bout))),
                          ),
                        );

                        final officials = await _getOfficials(ref, match: match);
                        final homeLineupMemberships = await _getLineupMemberships(ref, lineup: match.home);
                        final guestLineupMemberships = await _getLineupMemberships(ref, lineup: match.guest);
                        final homeParticipations = await _getParticipations(ref, lineup: match.home);
                        final guestParticipations = await _getParticipations(ref, lineup: match.guest);

                        if (!context.mounted) return;
                        final missingAttributes = match.missingAttributes(
                          context,
                          officials,
                          teamMatchBouts,
                          homeLineupMemberships: homeLineupMemberships,
                          guestLineupMemberships: guestLineupMemberships,
                          homeParticipations: homeParticipations,
                          guestParticipations: guestParticipations,
                        );
                        if (missingAttributes != null) {
                          final continueExport = await showOkCancelDialog(
                            title: Icon(Icons.warning),
                            context: context,
                            child: Text(context.l10n.warningMissingAttributes + missingAttributes),
                          );
                          if (!continueExport) return;
                        }

                        final reportStr = reporter.exportTeamMatchReport(
                          teamMatch: match,
                          boutMap: boutMap,
                          officials: officials,
                          homeParticipations: homeParticipations,
                          guestParticipations: guestParticipations,
                        );
                        await exportRDB(fileBaseName: match.fileBaseName, rdbString: reportStr);
                      },
                    ),
                    pdfAction,
                    DefaultResponsiveScaffoldActionItem(
                      style: ResponsiveScaffoldActionItemStyle.elevatedIconAndText,
                      icon: const Icon(Icons.tv),
                      onTap: () => MatchDisplay.navigateTo(context, match),
                      label: localizations.display,
                    ),
                    UserPermissionsActionItem(context: context, scope: match),
                  ],
                  tabs: [
                    Tab(child: HeadingText(localizations.info)),
                    if (match.league != null) Tab(child: HeadingText(localizations.lineups)),
                    Tab(child: HeadingText(localizations.bouts)),
                    Tab(child: HeadingText(localizations.officials)),
                  ],
                  body: TabGroup(items: items),
                );
              },
            );
          },
        );
      },
    );
  }

  static Future<List<TeamMatchBout>> _getBouts(WidgetRef ref, {required TeamMatch match}) async {
    final teamMatchBouts = await ref.readAsync(
      manyDataStreamProvider<TeamMatchBout, TeamMatch>(
        ManyProviderData<TeamMatchBout, TeamMatch>(filterObject: match),
      ).future,
    );

    return await Future.wait(
      teamMatchBouts.map((tmb) async {
        return tmb.copyWith(
          bout: await ref.readAsync(singleDataStreamProvider<Bout>(SingleProviderData<Bout>(id: tmb.bout.id!)).future),
        );
      }),
    );
  }

  /// Get the actions of each bout, or placeholder bouts for each weight class, if there are no bouts yet.
  static Future<Map<TeamMatchBout, List<BoutAction>>> _getBoutActionsOrPlaceholders(
    WidgetRef ref, {
    required TeamMatch match,
    required List<TeamMatchBout> teamMatchBouts,
  }) async {
    if (teamMatchBouts.isEmpty) {
      // Fill with placeholder bouts
      final weightClasses = await _getWeightClasses(ref, match);
      return Map.fromEntries(
        weightClasses.indexed.map(
          (indexedEntry) => MapEntry(
            TeamMatchBout(
              pos: indexedEntry.$1,
              teamMatch: match,
              bout: Bout(),
              weightClass: indexedEntry.$2,
              organization: match.organization,
            ),
            const [],
          ),
        ),
      );
    } else {
      return Map.fromEntries(
        await Future.wait(
          teamMatchBouts.map((teamMatchBout) async {
            final boutActions = await _getActions(ref, bout: teamMatchBout.bout);
            return MapEntry(teamMatchBout, boutActions);
          }),
        ),
      );
    }
  }

  static Future<List<BoutAction>> _getActions(WidgetRef ref, {required Bout bout}) => ref.readAsync(
    manyDataStreamProvider<BoutAction, Bout>(ManyProviderData<BoutAction, Bout>(filterObject: bout)).future,
  );

  static Future<List<TeamLineupMembership>> _getLineupMemberships(WidgetRef ref, {required TeamLineup lineup}) async {
    return await ref.readAsync(
      manyDataStreamProvider<TeamLineupMembership, TeamLineup>(
        ManyProviderData<TeamLineupMembership, TeamLineup>(filterObject: lineup),
      ).future,
    );
  }

  /// Get the participations of the [lineup].
  /// The list is not updated, if only a participation changes, so each one is read from its own provider.
  /// The initial data is only used, if the provider of the participation doesn't exist yet.
  static Future<List<TeamLineupParticipation>> _getParticipations(WidgetRef ref, {required TeamLineup lineup}) async {
    final participations = await ref.readAsync(
      manyDataStreamProvider<TeamLineupParticipation, TeamLineup>(
        ManyProviderData<TeamLineupParticipation, TeamLineup>(filterObject: lineup),
      ).future,
    );
    return await Future.wait(
      participations.map(
        (p) => ref.readAsync(
          singleDataStreamProvider<TeamLineupParticipation>(
            SingleProviderData<TeamLineupParticipation>(id: p.id!, initialData: p),
          ).future,
        ),
      ),
    );
  }

  static Future<Map<Person, PersonRole>> _getOfficials(WidgetRef ref, {required TeamMatch match}) async {
    final officials = await ref.readAsync(
      manyDataStreamProvider<TeamMatchPerson, TeamMatch>(
        ManyProviderData<TeamMatchPerson, TeamMatch>(filterObject: match),
      ).future,
    );

    return Map.fromEntries(officials.map((tmp) => MapEntry(tmp.person, tmp.role)));
  }

  static Future<List<WeightClass>> _getWeightClasses(WidgetRef ref, TeamMatch match) async {
    final leagueWeightClasses = (await ref.readAsync(
      manyDataStreamProvider<LeagueWeightClass, League>(
        ManyProviderData<LeagueWeightClass, League>(filterObject: match.league),
      ).future,
    )).where((element) => element.seasonPartition == match.seasonPartition).toList();
    var weightClasses = leagueWeightClasses.map((e) => e.weightClass).toList();
    if (weightClasses.isEmpty) {
      final divisionWeightClasses = (await ref.readAsync(
        manyDataStreamProvider<DivisionWeightClass, Division>(
          ManyProviderData<DivisionWeightClass, Division>(filterObject: match.league!.division),
        ).future,
      )).where((element) => element.seasonPartition == match.seasonPartition).toList();
      weightClasses = divisionWeightClasses.map((e) => e.weightClass).toList();
    }
    return weightClasses;
  }

  static Future<void> shareTeamMatchWeightList(
    BuildContext context,
    WidgetRef ref,
    TeamMatch match,
    TeamLineup lineup,
  ) async {
    final weightClasses = await _getWeightClasses(ref, match);

    final participations = await _getParticipations(ref, lineup: lineup);

    final officials = await _getOfficials(ref, match: match);
    final homeLineupMemberships = await _getLineupMemberships(ref, lineup: match.home);
    final guestLineupMemberships = await _getLineupMemberships(ref, lineup: match.guest);

    if (context.mounted) {
      final bytes = await TeamMatchWeightList(
        weightClasses: weightClasses,
        buildContext: context,
        teamMatch: match,
        officials: officials,
        homeLineupMemberships: homeLineupMemberships,
        guestLineupMemberships: guestLineupMemberships,
        participations: participations,
        lineup: lineup,
      ).buildPdf();
      await Printing.sharePdf(bytes: bytes, filename: '${match.lineupFileBaseName(lineup)}.pdf');
    }
  }

  static Future<void> shareTeamMatchTranscript(BuildContext context, WidgetRef ref, TeamMatch match) async {
    final teamMatchBouts = await _getBouts(ref, match: match);

    final teamMatchBoutActions = await _getBoutActionsOrPlaceholders(ref, match: match, teamMatchBouts: teamMatchBouts);

    final homeParticipations = await _getParticipations(ref, lineup: match.home);
    final guestParticipations = await _getParticipations(ref, lineup: match.guest);

    final officials = await _getOfficials(ref, match: match);
    final homeLineupMemberships = await _getLineupMemberships(ref, lineup: match.home);
    final guestLineupMemberships = await _getLineupMemberships(ref, lineup: match.guest);

    if (!context.mounted) return;
    final missingAttributes = match.missingAttributes(
      context,
      officials,
      teamMatchBouts,
      homeLineupMemberships: homeLineupMemberships,
      guestLineupMemberships: guestLineupMemberships,
      homeParticipations: homeParticipations,
      guestParticipations: guestParticipations,
    );
    if (missingAttributes != null) {
      final continueExport = await showOkCancelDialog(
        title: Icon(Icons.warning),
        context: context,
        child: Text(context.l10n.warningMissingAttributes + missingAttributes),
      );
      if (!continueExport) return;
    }

    if (!context.mounted) return;
    final bytes = await TeamMatchTranscript(
      teamMatchBoutActions: teamMatchBoutActions,
      buildContext: context,
      teamMatch: match,
      officials: officials,
      homeLineupMemberships: homeLineupMemberships,
      guestLineupMemberships: guestLineupMemberships,
      boutConfig: match.league?.division.boutConfig ?? TeamMatch.defaultBoutConfig,
      guestParticipations: guestParticipations,
      homeParticipations: homeParticipations,
    ).buildPdf();
    await Printing.sharePdf(bytes: bytes, filename: '${match.fileBaseName}.pdf');
  }

  static Future<void> shareTeamMatchScoreSheets(BuildContext context, WidgetRef ref, TeamMatch match) async {
    final teamMatchBouts = await _getBouts(ref, match: match);
    final boutRules = match.league == null
        ? TeamMatch.defaultBoutResultRules
        : await ref.readAsync(
            manyDataStreamProvider<BoutResultRule, BoutConfig>(
              ManyProviderData<BoutResultRule, BoutConfig>(filterObject: match.league!.division.boutConfig),
            ).future,
          );
    final officials = await _getOfficials(ref, match: match);
    final teamMatchBoutActions = await _getBoutActionsOrPlaceholders(ref, match: match, teamMatchBouts: teamMatchBouts);

    if (!context.mounted) return;
    final bytes = await PdfSheet.buildBatchPdf(
      teamMatchBoutActions.entries.map(
        (entry) => ScoreSheet(
          bout: entry.key.bout,
          boutActions: entry.value,
          buildContext: context,
          wrestlingEvent: match,
          officials: officials,
          boutConfig: match.league?.division.boutConfig ?? TeamMatch.defaultBoutConfig,
          boutRules: boutRules,
          weightClass: entry.key.weightClass,
        ),
      ),
    );
    await Printing.sharePdf(bytes: bytes, filename: '${match.fileBaseName}_Score-Sheets.pdf');
  }

  static ResponsiveScaffoldActionItemBuilder buildPrintActionItem(
    BuildContext context,
    WidgetRef ref,
    TeamMatch match,
  ) {
    final localizations = context.l10n;
    return MenuResponsiveScaffoldActionItem(
      label: localizations.print,
      icon: const Icon(Icons.print),
      children: [
        DefaultResponsiveScaffoldActionItem(
          label: localizations.transcript,
          icon: const Icon(Icons.summarize),
          onTap: () => shareTeamMatchTranscript(context, ref, match),
        ),
        DefaultResponsiveScaffoldActionItem(
          label: localizations.scoreSheets,
          // TODO: Replace with cards_stack, once available.
          icon: const Icon(Icons.library_books),
          onTap: () => shareTeamMatchScoreSheets(context, ref, match),
        ),
      ],
    );
  }

  void handleSelectedLineup(
    BuildContext context,
    WidgetRef ref,
    TeamLineup lineup,
    TeamMatch match,
    NavigatorState navigator,
  ) async {
    final participations = await _getParticipations(ref, lineup: lineup);
    final lineupMemberships = await _getLineupMemberships(ref, lineup: lineup);
    final weightClasses = await _getWeightClasses(ref, match);
    List<TeamLineupMembership>? proposedLineupMemberships;
    List<TeamLineupParticipation>? proposedParticipations;
    if (participations.isEmpty) {
      // Load lineup from previous fight as proposal
      var matches = await ref.readAsync(
        manyDataStreamProvider<TeamMatch, League>(
          ManyProviderData<TeamMatch, League>(filterObject: match.league),
        ).future,
      );
      matches = matches
          .where((match) => match.date.isBefore(DateTime.now().subtract(const Duration(hours: 24))))
          .toList();
      matches.sort((a, b) => a.date.compareTo(b.date));
      final resolvedMatch = matches.lastWhereOrNull(
        (match) => match.home.team == lineup.team || match.guest.team == lineup.team,
      );
      if (resolvedMatch != null && resolvedMatch.organization != null && context.mounted) {
        await checkProposeImport(
          context,
          ref,
          organization: resolvedMatch.organization!,
          id: resolvedMatch.id!,
          importType: OrganizationImportType.teamMatch,
        );
        final proposedLineup = resolvedMatch.home.team == lineup.team ? resolvedMatch.home : resolvedMatch.guest;
        proposedLineupMemberships = await _getLineupMemberships(ref, lineup: proposedLineup);
        proposedParticipations = await _getParticipations(ref, lineup: proposedLineup);
      }
    }
    navigator.push(
      MaterialPageRoute(
        builder: (context) {
          return TeamLineupEdit(
            teamMatch: match,
            weightClasses: weightClasses,
            participations: participations,
            lineupMemberships: lineupMemberships,
            lineup: lineup,
            initialCoach: proposedLineupMemberships?.firstOfRole(LineupRole.coach)?.membership,
            initialLeader: proposedLineupMemberships?.firstOfRole(LineupRole.leader)?.membership,
            initialParticipations: proposedParticipations,
          );
        },
      ),
    );
  }
}

extension TeamMatchFileExt on TeamMatch {
  String get fileBaseName {
    final fileNameBuilder = [date.toFileNameDateFormat(), league?.fullname, no, home.team.name, '–', guest.team.name];
    fileNameBuilder.removeWhere((e) => e == null || e.isEmpty);
    return fileNameBuilder.join('_').sanitizedFileName;
  }

  String lineupFileBaseName(TeamLineup lineup) {
    final fileNameBuilder = [date.toFileNameDateFormat(), league?.fullname, no, lineup.team.name, 'Weight-List'];
    fileNameBuilder.removeWhere((e) => e == null || e.isEmpty);
    return fileNameBuilder.join('_').sanitizedFileName;
  }
}
