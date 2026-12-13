-- Keep the bout without the athlete, if its state is deleted, e.g. together with the membership.
ALTER TABLE public.bout
    DROP CONSTRAINT bout_participant_state_id_fk,
    DROP CONSTRAINT bout_participant_state_id_fk_2,
    ADD CONSTRAINT bout_participant_state_id_fk FOREIGN KEY (red_id) REFERENCES public.athlete_bout_state (id) ON DELETE SET NULL,
    ADD CONSTRAINT bout_participant_state_id_fk_2 FOREIGN KEY (blue_id) REFERENCES public.athlete_bout_state (id) ON DELETE SET NULL;
