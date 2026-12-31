import '../common.dart';

const Map<Type, List<String>> dataObjectOrder = {
  TeamMatch: ['date'],
  League: ['end_date', 'name'],
  Division: ['end_date', 'name'],
  Club: ['name'],
  DivisionWeightClass: ['season_partition'],
  LeagueWeightClass: ['season_partition'],
  Competition: ['date', 'name'],
  BoutAction: ['duration_millis'],
  Person: ['prename', 'surname'],
  CompetitionSystemAffiliation: ['max_contestants'],
};

/// Types, of which a single entity may be used by multiple others, e.g. one bout config by two divisions.
const Set<Type> sharedDataObjectTypes = {WeightClass, BoutConfig, BoutResultRule};

/// Describes how an entity references a target entity by a single foreign key.
class DataObjectRelation {
  /// The column of the entity, which references the target, e.g. `club_id`.
  final String foreignKey;

  /// Whether the entities can be listed by the target, e.g. all memberships of a club.
  /// For such lists an endpoint is generated, and they are broadcast on changes.
  final bool isListed;

  const DataObjectRelation(this.foreignKey, {this.isListed = true});
}

/// The relations of an entity type to the types it directly references, grouped by the referenced type.
///
/// Foreign keys, which are not listed, can be omitted, unless they reference a shared entity:
/// it is deleted together with the last entity using it, see [sharedDataObjectTypes].
const Map<Type, Map<Type, List<DataObjectRelation>>> directDataObjectRelations = {
  Bout: {
    AthleteBoutState: [DataObjectRelation('red_id'), DataObjectRelation('blue_id')],
  },
  BoutResultRule: {
    BoutConfig: [DataObjectRelation('bout_config_id')],
  },
  Membership: {
    Club: [DataObjectRelation('club_id')],
    Person: [DataObjectRelation('person_id')],
  },
  BoutAction: {
    Bout: [DataObjectRelation('bout_id')],
  },
  Organization: {
    Organization: [DataObjectRelation('parent_id')],
  },
  Division: {
    Organization: [DataObjectRelation('organization_id')],
    Division: [DataObjectRelation('parent_id')],
    BoutConfig: [DataObjectRelation('bout_config_id', isListed: false)],
  },
  Club: {
    Organization: [DataObjectRelation('organization_id')],
  },
  Person: {
    Organization: [DataObjectRelation('organization_id')],
  },
  AgeCategory: {
    Organization: [DataObjectRelation('organization_id')],
  },
  Competition: {
    Organization: [DataObjectRelation('organization_id')],
    BoutConfig: [DataObjectRelation('bout_config_id', isListed: false)],
  },
  League: {
    Division: [DataObjectRelation('division_id')],
    Organization: [DataObjectRelation('organization_id')],
  },
  Team: {
    Organization: [DataObjectRelation('organization_id')],
  },
  LeagueTeamParticipation: {
    League: [DataObjectRelation('league_id')],
    Team: [DataObjectRelation('team_id')],
  },
  TeamMatch: {
    League: [DataObjectRelation('league_id')],
  },
  TeamClubAffiliation: {
    Club: [DataObjectRelation('club_id')],
    Team: [DataObjectRelation('team_id')],
  },
  TeamLineupParticipation: {
    TeamLineup: [DataObjectRelation('lineup_id')],
    Membership: [DataObjectRelation('membership_id')],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  TeamLineupMembership: {
    TeamLineup: [DataObjectRelation('lineup_id')],
    Membership: [DataObjectRelation('membership_id')],
  },
  CompetitionParticipation: {
    CompetitionLineup: [DataObjectRelation('competition_lineup_id')],
    Membership: [DataObjectRelation('membership_id')],
    CompetitionWeightCategory: [DataObjectRelation('weight_category_id')],
  },
  TeamMatchBout: {
    TeamMatch: [DataObjectRelation('team_match_id')],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  TeamMatchPerson: {
    TeamMatch: [DataObjectRelation('team_match_id')],
    Person: [DataObjectRelation('person_id')],
  },
  CompetitionBout: {
    Competition: [DataObjectRelation('competition_id')],
    CompetitionWeightCategory: [DataObjectRelation('weight_category_id')],
  },
  CompetitionLineup: {
    Competition: [DataObjectRelation('competition_id')],
    Club: [DataObjectRelation('club_id')],
  },
  CompetitionLineupMembership: {
    CompetitionLineup: [DataObjectRelation('competition_lineup_id')],
    Membership: [DataObjectRelation('membership_id')],
  },
  CompetitionPerson: {
    Competition: [DataObjectRelation('competition_id')],
    Person: [DataObjectRelation('person_id')],
  },
  CompetitionWeightCategory: {
    Competition: [DataObjectRelation('competition_id')],
    CompetitionAgeCategory: [DataObjectRelation('competition_age_category_id')],
    WeightClass: [DataObjectRelation('weight_class_id')],
  },
  CompetitionAgeCategory: {
    Competition: [DataObjectRelation('competition_id')],
    AgeCategory: [DataObjectRelation('age_category_id')],
  },
  CompetitionSystemAffiliation: {
    Competition: [DataObjectRelation('competition_id')],
  },
  CompetitionSystemPhase: {
    CompetitionSystemAffiliation: [DataObjectRelation('competition_system_affiliation_id')],
  },
  DivisionWeightClass: {
    Division: [DataObjectRelation('division_id')],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  LeagueWeightClass: {
    League: [DataObjectRelation('league_id')],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  UserPermission: {
    // Clients only know users without credentials, see [SecuredUserController].
    User: [DataObjectRelation('user_id')],
    Organization: [DataObjectRelation('organization_id')],
    Club: [DataObjectRelation('club_id')],
    Competition: [DataObjectRelation('competition_id')],
    TeamMatch: [DataObjectRelation('team_match_id')],
  },
};
