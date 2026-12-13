-- Foreign keys are not inherited from wrestling_event, so they have to be defined on each event table.

-- Remove references to organizations, which do not exist anymore
UPDATE public.team_match
SET organization_id = NULL
WHERE organization_id NOT IN (SELECT id FROM public.organization);

UPDATE public.competition
SET organization_id = NULL
WHERE organization_id NOT IN (SELECT id FROM public.organization);

ALTER TABLE public.team_match
    ADD CONSTRAINT team_match_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization (id);

ALTER TABLE public.competition
    ADD CONSTRAINT competition_organization_id_fk FOREIGN KEY (organization_id) REFERENCES public.organization (id);
