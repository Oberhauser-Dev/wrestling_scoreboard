-- Grants a user a privilege, either globally or on a single scope (organization, club, competition or team match).
create table public.user_permission
(
    id              serial
        constraint user_permission_pk primary key,
    user_id         integer               not null
        constraint user_permission_user_id_fk references public.secured_user on delete cascade,
    privilege       public.user_privilege not null,
    -- Global permissions are explicit, so that a missing scope never grants a privilege on all entities.
    is_global       boolean default false not null,
    organization_id integer
        constraint user_permission_organization_id_fk references public.organization on delete cascade,
    club_id         integer
        constraint user_permission_club_id_fk references public.club on delete cascade,
    competition_id  integer
        constraint user_permission_competition_id_fk references public.competition on delete cascade,
    team_match_id   integer
        constraint user_permission_team_match_id_fk references public.team_match on delete cascade,
    constraint user_permission_privilege_check check (privilege <> 'none'),
    -- A global permission has no scope, any other exactly one.
    constraint user_permission_scope_check
        check (num_nonnulls(organization_id, club_id, competition_id, team_match_id) = case when is_global then 0 else 1 end),
    -- A user has at most one permission per scope, including the global one, where all scopes are NULL.
    constraint user_permission_scope_unique
        unique nulls not distinct (user_id, organization_id, club_id, competition_id, team_match_id)
);

-- The index of the user is covered by the unique constraint.
CREATE INDEX user_permission_organization_id_index ON public.user_permission (organization_id);
CREATE INDEX user_permission_club_id_index ON public.user_permission (club_id);
CREATE INDEX user_permission_competition_id_index ON public.user_permission (competition_id);
CREATE INDEX user_permission_team_match_id_index ON public.user_permission (team_match_id);

-- The global privilege of a user becomes a global permission. Users without one have the privilege 'none'.
INSERT INTO public.user_permission (user_id, privilege, is_global)
SELECT id, privilege, true
FROM public.secured_user
WHERE privilege <> 'none'
ORDER BY id;

ALTER TABLE public.secured_user DROP COLUMN privilege;
