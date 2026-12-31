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
  CompetitionParticipation: ['pool_groups', 'pool_draw_numbers'],
};

/// Types, of which a single entity may be used by multiple others, e.g. one bout config by two divisions.
///
/// Changing such an entity affects all of them, so it requires access to everything it is used by.
/// For other types, access to one of the entities they belong to is sufficient.
const Set<Type> sharedDataObjectTypes = {WeightClass, BoutConfig, BoutResultRule};

/// Describes how an entity references a target entity by a single foreign key.
///
/// The access flags determine, whether a [UserPermission] on one entity also applies to the other one.
/// Access is never passed on by default.
class DataObjectRelation {
  /// The column of the entity, which references the target, e.g. `club_id`.
  final String foreignKey;

  /// Whether the entities can be listed by the target, e.g. all memberships of a club.
  /// For such lists an endpoint is generated, and they are broadcast on changes.
  final bool isListed;

  /// Whoever has access to the target, also has access to the entity.
  /// E.g. a membership inherits the access from its club.
  final bool inheritsAccess;

  /// Whoever has access to the entity, also has access to the target.
  /// E.g. a membership grants access to its person.
  final bool grantsAccess;

  const DataObjectRelation(
    this.foreignKey, {
    this.isListed = true,
    this.inheritsAccess = false,
    this.grantsAccess = false,
  });
}

/// The relations of an entity type to the types it directly references, grouped by the referenced type.
///
/// Foreign keys, which are neither listed nor pass on access, can be omitted, e.g. the organization of a membership,
/// which only specifies the origin of its `org_sync_id`.
/// But they are required, if the entity is deleted together with the target, e.g. the user account of a person.
/// Otherwise scoped users could delete entities, which they have no access to.
/// They are also required, if they reference a shared entity: it is deleted together with the last entity using it,
/// see [sharedDataObjectTypes].
///
/// Scoped permissions never apply to types, which neither inherit access nor are granted access by another type,
/// e.g. [SecuredUser].
const Map<Type, Map<Type, List<DataObjectRelation>>> directDataObjectRelations = {
  Bout: {
    AthleteBoutState: [
      DataObjectRelation('red_id', grantsAccess: true),
      DataObjectRelation('blue_id', grantsAccess: true),
    ],
  },
  AthleteBoutState: {
    Membership: [DataObjectRelation('membership_id', isListed: false)],
  },
  BoutResultRule: {
    BoutConfig: [DataObjectRelation('bout_config_id', inheritsAccess: true)],
  },
  Membership: {
    Club: [DataObjectRelation('club_id', inheritsAccess: true)],
    Person: [DataObjectRelation('person_id', grantsAccess: true)],
  },
  BoutAction: {
    Bout: [DataObjectRelation('bout_id', inheritsAccess: true)],
  },
  Organization: {
    Organization: [DataObjectRelation('parent_id', inheritsAccess: true)],
  },
  Division: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
    Division: [DataObjectRelation('parent_id', inheritsAccess: true)],
    BoutConfig: [DataObjectRelation('bout_config_id', isListed: false, grantsAccess: true)],
  },
  Club: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
  },
  Person: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
  },
  AgeCategory: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
  },
  Competition: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
    BoutConfig: [DataObjectRelation('bout_config_id', isListed: false, grantsAccess: true)],
  },
  League: {
    Division: [DataObjectRelation('division_id', inheritsAccess: true)],
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
  },
  Team: {
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
  },
  LeagueTeamParticipation: {
    League: [DataObjectRelation('league_id', inheritsAccess: true)],
    Team: [DataObjectRelation('team_id')],
  },
  TeamMatch: {
    League: [DataObjectRelation('league_id', inheritsAccess: true)],
    Organization: [DataObjectRelation('organization_id', isListed: false, inheritsAccess: true)],
    TeamLineup: [
      DataObjectRelation('home_id', isListed: false, inheritsAccess: true, grantsAccess: true),
      DataObjectRelation('guest_id', isListed: false, inheritsAccess: true, grantsAccess: true),
    ],
  },
  TeamLineup: {
    Team: [DataObjectRelation('team_id', isListed: false, inheritsAccess: true)],
  },
  TeamClubAffiliation: {
    Club: [DataObjectRelation('club_id', inheritsAccess: true)],
    Team: [DataObjectRelation('team_id', grantsAccess: true)],
  },
  TeamLineupParticipation: {
    TeamLineup: [DataObjectRelation('lineup_id', inheritsAccess: true)],
    Membership: [DataObjectRelation('membership_id')],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  TeamLineupMembership: {
    TeamLineup: [DataObjectRelation('lineup_id', inheritsAccess: true)],
    Membership: [DataObjectRelation('membership_id')],
  },
  CompetitionParticipation: {
    CompetitionLineup: [DataObjectRelation('competition_lineup_id', inheritsAccess: true)],
    Membership: [DataObjectRelation('membership_id')],
    // The weight category belongs to a competition, too, so it must not be the one of another.
    CompetitionWeightCategory: [DataObjectRelation('weight_category_id', inheritsAccess: true)],
  },
  TeamMatchBout: {
    TeamMatch: [DataObjectRelation('team_match_id', inheritsAccess: true)],
    Bout: [DataObjectRelation('bout_id', isListed: false, grantsAccess: true)],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false)],
  },
  TeamMatchPerson: {
    TeamMatch: [DataObjectRelation('team_match_id', inheritsAccess: true)],
    Person: [DataObjectRelation('person_id')],
  },
  CompetitionBout: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    CompetitionWeightCategory: [DataObjectRelation('weight_category_id', inheritsAccess: true)],
    Bout: [DataObjectRelation('bout_id', isListed: false, grantsAccess: true)],
  },
  CompetitionLineup: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    Club: [DataObjectRelation('club_id')],
  },
  CompetitionLineupMembership: {
    CompetitionLineup: [DataObjectRelation('competition_lineup_id', inheritsAccess: true)],
    Membership: [DataObjectRelation('membership_id')],
  },
  CompetitionPerson: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    Person: [DataObjectRelation('person_id')],
  },
  CompetitionWeightCategory: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    CompetitionAgeCategory: [DataObjectRelation('competition_age_category_id')],
    WeightClass: [DataObjectRelation('weight_class_id', grantsAccess: true)],
  },
  CompetitionAgeCategory: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    AgeCategory: [DataObjectRelation('age_category_id')],
  },
  CompetitionSystemAffiliation: {
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
  },
  CompetitionSystemPhase: {
    CompetitionSystemAffiliation: [DataObjectRelation('competition_system_affiliation_id', inheritsAccess: true)],
  },
  DivisionWeightClass: {
    Division: [DataObjectRelation('division_id', inheritsAccess: true)],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false, grantsAccess: true)],
  },
  LeagueWeightClass: {
    League: [DataObjectRelation('league_id', inheritsAccess: true)],
    WeightClass: [DataObjectRelation('weight_class_id', isListed: false, grantsAccess: true)],
  },
  SecuredUser: {
    Person: [DataObjectRelation('person_id', isListed: false)],
  },
  UserPermission: {
    // Clients only know users without credentials, see [SecuredUserController].
    User: [DataObjectRelation('user_id')],
    Organization: [DataObjectRelation('organization_id', inheritsAccess: true)],
    Club: [DataObjectRelation('club_id', inheritsAccess: true)],
    Competition: [DataObjectRelation('competition_id', inheritsAccess: true)],
    TeamMatch: [DataObjectRelation('team_match_id', inheritsAccess: true)],
  },
};
