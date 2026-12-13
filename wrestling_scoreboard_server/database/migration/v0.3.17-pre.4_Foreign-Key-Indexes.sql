-- PostgreSQL does not create indexes for foreign keys.
-- Without them, the whole table is scanned to find the referencing entities, e.g. on listing or deleting.

CREATE INDEX age_category_organization_id_index ON public.age_category (organization_id);

CREATE INDEX athlete_bout_state_membership_id_index ON public.athlete_bout_state (membership_id);

CREATE INDEX bout_red_id_index ON public.bout (red_id);
CREATE INDEX bout_blue_id_index ON public.bout (blue_id);
CREATE INDEX bout_organization_id_index ON public.bout (organization_id);

CREATE INDEX bout_action_bout_id_index ON public.bout_action (bout_id);

CREATE INDEX bout_result_rule_bout_config_id_index ON public.bout_result_rule (bout_config_id);

CREATE INDEX club_organization_id_index ON public.club (organization_id);

CREATE INDEX competition_organization_id_index ON public.competition (organization_id);
CREATE INDEX competition_bout_config_id_index ON public.competition (bout_config_id);

CREATE INDEX competition_age_category_age_category_id_index ON public.competition_age_category (age_category_id);
CREATE INDEX competition_age_category_competition_id_index ON public.competition_age_category (competition_id);

CREATE INDEX competition_bout_competition_id_index ON public.competition_bout (competition_id);
CREATE INDEX competition_bout_bout_id_index ON public.competition_bout (bout_id);
CREATE INDEX competition_bout_weight_category_id_index ON public.competition_bout (weight_category_id);

CREATE INDEX competition_lineup_competition_id_index ON public.competition_lineup (competition_id);
CREATE INDEX competition_lineup_club_id_index ON public.competition_lineup (club_id);

CREATE INDEX competition_lineup_membership_membership_id_index ON public.competition_lineup_membership (membership_id);

CREATE INDEX competition_participation_competition_lineup_id_index ON public.competition_participation (competition_lineup_id);
CREATE INDEX competition_participation_membership_id_index ON public.competition_participation (membership_id);
CREATE INDEX competition_participation_weight_category_id_index ON public.competition_participation (weight_category_id);

CREATE INDEX competition_person_competition_id_index ON public.competition_person (competition_id);
CREATE INDEX competition_person_person_id_index ON public.competition_person (person_id);

CREATE INDEX competition_system_affiliation_competition_id_index ON public.competition_system_affiliation (competition_id);

CREATE INDEX competition_system_phase_system_affiliation_id_index ON public.competition_system_phase (competition_system_affiliation_id);

CREATE INDEX competition_weight_category_organization_id_index ON public.competition_weight_category (organization_id);
CREATE INDEX competition_weight_category_weight_class_id_index ON public.competition_weight_category (weight_class_id);
CREATE INDEX competition_weight_category_competition_id_index ON public.competition_weight_category (competition_id);
CREATE INDEX competition_weight_category_competition_age_category_id_index ON public.competition_weight_category (competition_age_category_id);
CREATE INDEX competition_weight_category_system_affiliation_id_index ON public.competition_weight_category (competition_system_affiliation_id);

CREATE INDEX division_bout_config_id_index ON public.division (bout_config_id);
CREATE INDEX division_parent_id_index ON public.division (parent_id);
CREATE INDEX division_organization_id_index ON public.division (organization_id);

CREATE INDEX division_weight_class_division_id_index ON public.division_weight_class (division_id);
CREATE INDEX division_weight_class_weight_class_id_index ON public.division_weight_class (weight_class_id);
CREATE INDEX division_weight_class_organization_id_index ON public.division_weight_class (organization_id);

CREATE INDEX league_division_id_index ON public.league (division_id);
CREATE INDEX league_organization_id_index ON public.league (organization_id);

CREATE INDEX league_team_participation_team_id_index ON public.league_team_participation (team_id);

CREATE INDEX league_weight_class_league_id_index ON public.league_weight_class (league_id);
CREATE INDEX league_weight_class_weight_class_id_index ON public.league_weight_class (weight_class_id);
CREATE INDEX league_weight_class_organization_id_index ON public.league_weight_class (organization_id);

CREATE INDEX membership_club_id_index ON public.membership (club_id);
CREATE INDEX membership_organization_id_index ON public.membership (organization_id);

CREATE INDEX organization_parent_id_index ON public.organization (parent_id);

CREATE INDEX person_organization_id_index ON public.person (organization_id);

CREATE INDEX secured_user_person_id_index ON public.secured_user (person_id);

CREATE INDEX team_organization_id_index ON public.team (organization_id);

CREATE INDEX team_club_affiliation_club_id_index ON public.team_club_affiliation (club_id);

CREATE INDEX team_lineup_team_id_index ON public.team_lineup (team_id);

CREATE INDEX team_lineup_membership_membership_id_index ON public.team_lineup_membership (membership_id);

CREATE INDEX team_lineup_participation_membership_id_index ON public.team_lineup_participation (membership_id);
CREATE INDEX team_lineup_participation_weight_class_id_index ON public.team_lineup_participation (weight_class_id);

CREATE INDEX team_match_organization_id_index ON public.team_match (organization_id);
CREATE INDEX team_match_home_id_index ON public.team_match (home_id);
CREATE INDEX team_match_guest_id_index ON public.team_match (guest_id);
CREATE INDEX team_match_league_id_index ON public.team_match (league_id);

CREATE INDEX team_match_bout_team_match_id_index ON public.team_match_bout (team_match_id);
CREATE INDEX team_match_bout_bout_id_index ON public.team_match_bout (bout_id);
CREATE INDEX team_match_bout_organization_id_index ON public.team_match_bout (organization_id);
CREATE INDEX team_match_bout_weight_class_id_index ON public.team_match_bout (weight_class_id);

CREATE INDEX team_match_person_team_match_id_index ON public.team_match_person (team_match_id);
CREATE INDEX team_match_person_person_id_index ON public.team_match_person (person_id);

CREATE INDEX wrestling_event_organization_id_index ON public.wrestling_event (organization_id);
