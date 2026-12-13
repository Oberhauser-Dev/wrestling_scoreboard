-- Weight classes and bout configs can be shared, so deleting them must not delete the entities using them.
ALTER TABLE public.competition
    DROP CONSTRAINT competition_bout_config_id_fk,
    ADD CONSTRAINT competition_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config (id);

ALTER TABLE public.competition_weight_category
    DROP CONSTRAINT competition_weight_category_weight_class_id_fk,
    ADD CONSTRAINT competition_weight_category_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class (id);

ALTER TABLE public.division
    DROP CONSTRAINT division_bout_config_id_fk,
    ADD CONSTRAINT division_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config (id);

ALTER TABLE public.division_weight_class
    DROP CONSTRAINT division_weight_class_weight_class_id_fk,
    ADD CONSTRAINT division_weight_class_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class (id);

ALTER TABLE public.league_weight_class
    DROP CONSTRAINT league_weight_class_weight_class_id_fk,
    ADD CONSTRAINT league_weight_class_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class (id);

ALTER TABLE public.team_lineup_participation
    DROP CONSTRAINT team_lineup_participation_weight_class_id_fk,
    ADD CONSTRAINT team_lineup_participation_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class (id);

ALTER TABLE public.team_match_bout
    DROP CONSTRAINT team_match_bout_weight_class_id_fk,
    ADD CONSTRAINT team_match_bout_weight_class_id_fk FOREIGN KEY (weight_class_id) REFERENCES public.weight_class (id);

-- The result rules are part of the bout config.
ALTER TABLE public.bout_result_rule
    DROP CONSTRAINT bout_result_rule_bout_config_id_fk,
    ADD CONSTRAINT bout_result_rule_bout_config_id_fk FOREIGN KEY (bout_config_id) REFERENCES public.bout_config (id) ON DELETE CASCADE;
