import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wrestling_scoreboard_client/localization/build_context.dart';
import 'package:wrestling_scoreboard_client/localization/competition.dart';
import 'package:wrestling_scoreboard_client/localization/date_time.dart';
import 'package:wrestling_scoreboard_client/localization/person_role.dart';
import 'package:wrestling_scoreboard_client/provider/data_provider.dart';
import 'package:wrestling_scoreboard_client/provider/network_provider.dart';
import 'package:wrestling_scoreboard_client/utils/export.dart';
import 'package:wrestling_scoreboard_client/utils/io.dart';
import 'package:wrestling_scoreboard_client/utils/provider.dart';
import 'package:wrestling_scoreboard_client/view/screens/display/event/competition_display.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_age_category_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_lineup_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_person_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_system_affiliation_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/competition/competition_weight_category_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/edit/person_edit.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/bout_config_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/common.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_age_category_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_cycle_management.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_lineup_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_person_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_system_affiliation_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/competition/competition_weight_category_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/scratch_bout_overview.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/actions.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/competition_bout_list.dart';
import 'package:wrestling_scoreboard_client/view/screens/overview/shared/user_permission_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/consumer.dart';
import 'package:wrestling_scoreboard_client/view/widgets/dialogs.dart';
import 'package:wrestling_scoreboard_client/view/widgets/font.dart';
import 'package:wrestling_scoreboard_client/view/widgets/grouped_list.dart';
import 'package:wrestling_scoreboard_client/view/widgets/image.dart';
import 'package:wrestling_scoreboard_client/view/widgets/info.dart';
import 'package:wrestling_scoreboard_client/view/widgets/responsive_container.dart';
import 'package:wrestling_scoreboard_client/view/widgets/tab_group.dart';
import 'package:wrestling_scoreboard_common/common.dart';

class CompetitionOverview extends ConsumerWidget with BoutConfigOverviewTab {
  static const route = 'competition';

  static void navigateTo(BuildContext context, Competition dataObject) {
    context.push('/$route/${dataObject.id}');
  }

  final int id;
  final Competition? competition;

  const CompetitionOverview({required this.id, this.competition, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.l10n;

    return SingleConsumer<Competition>(
      id: id,
      initialData: competition,
      builder: (context, competition) {
        return SingleConsumer<Organization>(
          id: competition.organization?.id,
          initialData: competition.organization,
          builder: (context, organization) {
            final (boutConfigTab, boutConfigTabContent) = buildTab(context, initialData: competition.boutConfig);

            // final pdfAction = IconButton(
            //   icon: const Icon(Icons.print),
            //   onPressed: () async {
            //     final teamMatchBouts = await ref.readAsync(manyDataStreamProvider<CompetitionBout, Competition>(
            //       ManyProviderData<CompetitionBout, Competition>(filterObject: competition),
            //     ).future);
            //
            //     final teamMatchBoutActions = Map.fromEntries(await Future.wait(teamMatchBouts.map((teamMatchBout) async {
            //       final boutActions = await ref.readAsync(manyDataStreamProvider<BoutAction, Bout>(
            //         ManyProviderData<BoutAction, Bout>(filterObject: teamMatchBout.bout),
            //       ).future);
            //       // final boutActions = await (await ref.read(dataManagerProvider)).readMany<BoutAction, Bout>(filterObject: teamMatchBout.bout);
            //       return MapEntry(teamMatchBout, boutActions);
            //     })));
            //     final isTimeCountDown = await ref.read(timeCountDownProvider);
            //
            //     final homeParticipations = await ref.readAsync(manyDataStreamProvider<CompetitionParticipation, CompetitionLineup>(
            //       ManyProviderData<CompetitionParticipation, CompetitionLineup>(filterObject: competition.home),
            //     ).future);
            //
            //     final guestParticipations =
            //         await ref.readAsync(manyDataStreamProvider<CompetitionParticipation, CompetitionLineup>(
            //       ManyProviderData<CompetitionParticipation, CompetitionLineup>(filterObject: competition.guest),
            //     ).future);
            //
            //     if (context.mounted) {
            //       final bytes = await CompetitionTranscript(
            //         teamMatchBoutActions: teamMatchBoutActions,
            //         buildContext: context,
            //         teamMatch: competition,
            //         boutConfig: competition.league?.division.boutConfig ?? Competition.defaultBoutConfig,
            //         isTimeCountDown: isTimeCountDown,
            //         guestParticipations: guestParticipations,
            //         homeParticipations: homeParticipations,
            //       ).buildPdf();
            //       Printing.sharePdf(bytes: bytes, filename: '${competition.fileBaseName}.pdf');
            //     }
            //   },
            // );

            final description = InfoWidget(
              obj: competition,
              editPage: CompetitionEdit(competition: competition),
              onDelete: () async => (await ref.read(dataManagerProvider)).deleteSingle<Competition>(competition),
              classLocale: localizations.competition,
              children: [
                ContentItem.icon(title: competition.name, subtitle: localizations.name, iconData: Icons.description),
                ContentItem.icon(
                  title: competition.no ?? '-',
                  subtitle: localizations.competitionNumber,
                  iconData: Icons.tag,
                ),
                ContentItem.icon(
                  title: competition.location ?? 'no location',
                  subtitle: localizations.place,
                  iconData: Icons.place,
                ),
                ContentItem.icon(
                  title: competition.date.toDateTimeString(context),
                  subtitle: localizations.startDate,
                  iconData: Icons.event,
                ),
                ContentItem.icon(
                  title: competition.endDate?.toDateTimeString(context) ?? '-',
                  subtitle: localizations.endDate,
                  iconData: Icons.event,
                ),
                ContentItem.icon(
                  title: competition.visitorsCount?.toString() ?? '-',
                  subtitle: localizations.visitors,
                  iconData: Icons.confirmation_number,
                ),
                ContentItem.icon(
                  title: competition.comment ?? '-',
                  subtitle: localizations.remarks,
                  iconData: Icons.comment,
                ),
              ],
            );

            final tabItems = {
              Tab(child: HeadingText(localizations.cycles)): CompetitionCycleManagement(competition: competition),
              Tab(
                child: HeadingText(localizations.lineups),
              ): FilterableManyConsumer<CompetitionLineup, Competition>.add(
                context: context,
                addPageBuilder: (context) => CompetitionLineupEdit(initialCompetition: competition),
                filterObject: competition,
                itemBuilder: (context, lineup) {
                  return ContentItem.icon(
                    title: lineup.club.name,
                    iconData: Icons.view_list,
                    onTap: () async => CompetitionLineupOverview.navigateTo(context, lineup),
                  );
                },
              ),
              Tab(
                child: HeadingText(localizations.ageCategories),
              ): FilterableManyConsumer<CompetitionAgeCategory, Competition>.add(
                context: context,
                addPageBuilder: (context) => CompetitionAgeCategoryEdit(initialCompetition: competition),
                filterObject: competition,
                itemBuilder: (context, competitionAgeCategory) {
                  return ContentItem.icon(
                    title: competitionAgeCategory.ageCategory.name,
                    iconData: Icons.school,
                    onTap: () async => CompetitionAgeCategoryOverview.navigateTo(context, competitionAgeCategory),
                  );
                },
              ),
              Tab(
                child: HeadingText(localizations.weightCategories),
              ): FilterableManyConsumer<CompetitionWeightCategory, Competition>.add(
                context: context,
                addPageBuilder: (context) => CompetitionWeightCategoryEdit(initialCompetition: competition),
                filterObject: competition,
                itemBuilder: (context, weightCategory) {
                  return ContentItem.icon(
                    title: weightCategory.name,
                    iconData: Icons.fitness_center,
                    onTap: () async => CompetitionWeightCategoryOverview.navigateTo(context, weightCategory),
                  );
                },
              ),
              Tab(
                child: HeadingText(localizations.competitionSystems),
              ): FilterableManyConsumer<CompetitionSystemAffiliation, Competition>.add(
                context: context,
                addPageBuilder: (context) => CompetitionSystemAffiliationEdit(initialCompetition: competition),
                filterObject: competition,
                itemBuilder: (context, competitionSystemAffiliation) {
                  return ContentItem.icon(
                    title: competitionSystemAffiliation.localize(context),
                    iconData: Icons.account_tree,
                    onTap: () async =>
                        CompetitionSystemAffiliationOverview.navigateTo(context, competitionSystemAffiliation),
                  );
                },
              ),
              Tab(child: HeadingText(localizations.bouts)): CompetitionBoutList(filterObject: competition),
              Tab(
                child: HeadingText(localizations.officials),
              ): FilterableManyConsumer<CompetitionPerson, Competition>.addOrCreate(
                context: context,
                addPageBuilder: (context) => CompetitionPersonEdit(
                  initialCompetition: competition,
                  initialOrganization: competition.organization!,
                ),
                createPageBuilder: (context) => PersonEdit(
                  initialOrganization: competition.organization!,
                  onCreated: (person) async {
                    // TODO: ability to change role inside another implementation of PersonEdit.
                    await (await ref.read(dataManagerProvider)).createOrUpdateSingle(
                      CompetitionPerson(competition: competition, person: person, role: PersonRole.steward),
                    );
                  },
                ),
                filterObject: competition,
                itemBuilder: (context, competitionPerson) {
                  return ContentItem(
                    title: '${competitionPerson.role.localize(context)} | ${competitionPerson.person.fullName}',
                    icon: competitionPerson.person.imageUri == null
                        ? Icon(competitionPerson.role.icon)
                        : CircularImage(imageUri: competitionPerson.person.imageUri!),
                    onTap: () async => CompetitionPersonOverview.navigateTo(context, competitionPerson),
                  );
                },
              ),
            };
            return FavoriteScaffold<Competition>(
              dataObject: competition,
              label: localizations.competition,
              details: competition.name,
              tabs: [
                Tab(child: HeadingText(localizations.info)),
                ...tabItems.keys,
                boutConfigTab,
              ],
              body: TabGroup(items: [description, ...tabItems.values, boutConfigTabContent]),
              actions: [
                DefaultResponsiveScaffoldActionItem(
                  onTap: () async => ScratchBoutOverview.navigateTo(context, ref, boutConfig: competition.boutConfig),
                  icon: const Icon(Icons.rocket_launch),
                  label: localizations.launchScratchBout,
                ),
                // if (organization != null)
                //   ConditionalOrganizationImportAction(
                //       id: id, organization: organization!, importType: OrganizationImportType.competition),
                OrganizationReportActionItem(
                  context: context,
                  organization: organization,
                  onTap: (reporter) async {
                    final cbouts = await _getBouts(ref, competition: competition);
                    final boutMap = Map.fromEntries(
                      await Future.wait(
                        cbouts.map((bout) async => MapEntry(bout, await _getActions(ref, bout: bout.bout))),
                      ),
                    );
                    final weightCategories = await ref.readAsync(
                      manyDataStreamProvider(
                        ManyProviderData<CompetitionWeightCategory, Competition>(filterObject: competition),
                      ).future,
                    );
                    final weightCategoriesMap = Map.fromEntries(
                      await Future.wait(
                        weightCategories.map(
                          (wc) async => MapEntry(
                            wc,
                            await ref.readAsync(
                              manyDataStreamProvider(
                                ManyProviderData<CompetitionParticipation, CompetitionWeightCategory>(filterObject: wc),
                              ).future,
                            ),
                          ),
                        ),
                      ),
                    );
                    final lineups = await ref.readAsync(
                      manyDataStreamProvider(
                        ManyProviderData<CompetitionLineup, Competition>(filterObject: competition),
                      ).future,
                    );
                    final lineupsMap = Map.fromEntries(
                      await Future.wait(
                        lineups.map(
                          (lineup) async => MapEntry(
                            lineup,
                            await ref.readAsync(
                              manyDataStreamProvider(
                                ManyProviderData<CompetitionLineupMembership, CompetitionLineup>(filterObject: lineup),
                              ).future,
                            ),
                          ),
                        ),
                      ),
                    );

                    final officials = await _getOfficials(ref, competition: competition);

                    if (!context.mounted) return;
                    final missingAttributes = competition.missingAttributes(
                      context,
                      lineupsMap,
                      boutMap.keys,
                      officials,
                    );
                    if (missingAttributes != null) {
                      final continueExport = await showOkCancelDialog(
                        title: Icon(Icons.warning),
                        context: context,
                        child: Text(context.l10n.warningMissingAttributes + missingAttributes),
                      );
                      if (!continueExport) return;
                    }

                    final competitionSystemAffiliations = await ref.readAsync(
                      manyDataStreamProvider(
                        ManyProviderData<CompetitionSystemAffiliation, Competition>(filterObject: competition),
                      ).future,
                    );

                    final competitionSystems = await Future.wait(
                      competitionSystemAffiliations.map((affiliation) async {
                        final phases = await ref.readAsync(
                          manyDataStreamProvider(
                            ManyProviderData<CompetitionSystemPhase, CompetitionSystemAffiliation>(
                              filterObject: affiliation,
                            ),
                          ).future,
                        );
                        return MapEntry(affiliation, phases);
                      }),
                    );

                    final reportStr = reporter.exportCompetitionReport(
                      competition: competition,
                      boutMap: boutMap,
                      boutResultRules: await ref.readAsync(
                        manyDataStreamProvider(
                          ManyProviderData<BoutResultRule, BoutConfig>(filterObject: competition.boutConfig),
                        ).future,
                      ),
                      competitionLineups: lineups,
                      competitionSystems: Map.fromEntries(competitionSystems),
                      competitionAgeCategories: await ref.readAsync(
                        manyDataStreamProvider(
                          ManyProviderData<CompetitionAgeCategory, Competition>(filterObject: competition),
                        ).future,
                      ),
                      competitionWeightCategoryMap: weightCategoriesMap,
                    );

                    await exportRDB(fileBaseName: competition.fileBaseName, rdbString: reportStr);
                  },
                ),
                // pdfAction,
                DefaultResponsiveScaffoldActionItem(
                  icon: const Icon(Icons.tv),
                  onTap: () => CompetitionDisplay.navigateTo(context, competition),
                  label: localizations.display,
                  style: ResponsiveScaffoldActionItemStyle.elevatedIconAndText,
                ),
                UserPermissionsActionItem(context: context, scope: competition),
              ],
            );
          },
        );
      },
    );
  }

  static Future<Map<Person, PersonRole>> _getOfficials(WidgetRef ref, {required Competition competition}) async {
    final officials = await ref.readAsync(
      manyDataStreamProvider<CompetitionPerson, Competition>(
        ManyProviderData<CompetitionPerson, Competition>(filterObject: competition),
      ).future,
    );

    return Map.fromEntries(officials.map((tmp) => MapEntry(tmp.person, tmp.role)));
  }

  Future<List<CompetitionBout>> _getBouts(WidgetRef ref, {required Competition competition}) async {
    final cBouts = await ref.readAsync(
      manyDataStreamProvider<CompetitionBout, Competition>(
        ManyProviderData<CompetitionBout, Competition>(filterObject: competition),
      ).future,
    );

    return await Future.wait(
      cBouts.map((cb) async {
        return cb.copyWith(
          bout: await ref.readAsync(singleDataStreamProvider<Bout>(SingleProviderData<Bout>(id: cb.bout.id!)).future),
        );
      }),
    );
  }

  Future<List<BoutAction>> _getActions(WidgetRef ref, {required Bout bout}) => ref.readAsync(
    manyDataStreamProvider<BoutAction, Bout>(ManyProviderData<BoutAction, Bout>(filterObject: bout)).future,
  );
}

extension CompetitionFileExt on Competition {
  String get fileBaseName {
    final fileNameBuilder = [date.toFileNameDateFormat(), no, name];
    fileNameBuilder.removeWhere((e) => e == null || e.isEmpty);
    return fileNameBuilder.join('_').sanitizedFileName;
  }
}
