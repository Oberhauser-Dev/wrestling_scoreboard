# User permissions

Introduced by [#288](https://github.com/Oberhauser-Dev/wrestling_scoreboard/issues/288).

A user has at most one global permission, which grants a `UserPrivilege` on all entities. Without it, the global privilege
is `none`. Scoped permissions additionally grant a `UserPrivilege` on an organization, club, competition or team match,
and on everything below it. They only extend the global privilege:

`effective privilege = max(global privilege, privileges of all scopes containing the entity)`

**Decisions**

- **Storage:** One table `user_permission` for global and scoped permissions, with `user_id`, `privilege`, `is_global` and
  one nullable foreign key per scope type. A global permission has no scope, any other exactly one. Global permissions
  are explicit, so that a missing scope can never grant a privilege on all entities. A user has at most one permission per
  scope and at most one global permission. Foreign keys remove permissions together with their scope or user.
- **Enforcement:** Only on the server, by `AccessControl` in the operations of `EntityOperations`, which the REST routes
  call. Other routes, e.g. generating bouts, check it in their handlers. The WebSocket only pushes changes and accepts
  nothing but the authorization. Reading is decided by the same check for requests and broadcasts. A WebSocket connection
  keeps the permissions it had when signing in. The client merely hides actions.
- **Resolving:** The server walks from an entity up to its scopes, using ids stored in the database. Nested objects sent
  by a client are never trusted. Which relations pass on access is defined per foreign key in
  `directDataObjectRelations`. By default, a relation passes on no access. The scopes of an entity are only remembered
  within a single request or broadcast, which all WebSocket connections share.
- **Unlinked entities:** Bouts, lineups, weight classes and bout configs are created before the entity using them. Any
  scoped writer may create them, but they can only be linked if they are still unlinked or already within the user's scope.
- **Team matches:** For now, the clubs of both teams can edit the whole match, including the lineup of the opponent.
- **Weight classes and bout configs:** They belong to the competition, league or division using them, so e.g. a tournament
  admin can manage them. Clubs of a team match cannot edit those of the league. If one is used by several entities,
  editing it requires `write` on all of them.
- **Reading:** Only persons and memberships are obfuscated without the `read` privilege, everything else is public.
  - A scoped `read` reveals them, if the requested entity, or the one whose list is requested, belongs to the scope. It
    applies to everything nested, so e.g. the opponents are visible in the matches of a club, but not on their own page.
    Lists without such an entity, e.g. the search without selecting an organization, stay obfuscated.
  - Any scoped `write` reveals them in all organizations, e.g. to select the athletes of a match. As scoped admins can
    grant `write`, they decide on their own, who can see personal data. It may be limited to the own organization later.
- **Images:** An uploaded image belongs to no entity, so any global or scoped `write` is sufficient to upload one. Using
  it requires access to the entity, as it is set by its `image_uri`. Images can be loaded without signing in, but only by
  their unguessable path, which is hidden together with the other personal data of a person. Only global admins can list
  them and see who uploaded them (`GET /images`). Unused images are deleted when
  the server starts or a database is restored, 24 hours after their upload at the earliest.
- **Delegation:** A scoped `admin` can manage the permissions of the same scope or below, but never global privileges.
  To select a user, scoped admins can list and read all accounts without their credentials.
- **Client:** Asks the server for the effective privilege on an entity (`GET /<type>/<id>/privilege`), instead of
  duplicating the resolving logic. Actions on an entity are shown with `write` on it, adding to a list with `write` on
  the entity the list belongs to. Some can still be rejected by the server, e.g. a club cannot delete itself.
  It only asks, if the global privilege is not sufficient and the user has scoped permissions at all. The latter are
  cached, so a newly granted permission can take some minutes or a restart to show up.
- **Managing permissions:** Global admins manage them on the page of a user, in the tab "Permissions", including the
  global one. Global and scoped admins can also manage them on the page of the organization, club, competition or match.

**Rules for modifying entities** with a scoped `write` permission, decided in one place (`AccessControl` on the server):

- **Create:** Requires access to everything the entity will belong to. Persons and teams can be created in the
  organization of the scope, or below it.
- **Edit:** Access to one of the scopes is sufficient. Moving an entity requires access to the previous and the new
  parent. An entity cannot be taken out of all its scopes, e.g. a permission cannot become a global one.
- **Link:** Linking grants access to the linked entity, so it must be unlinked or already accessible. Additionally, clubs
  can link persons of their own organization, and teams of it, which do not have a club yet.
- **Delete:** Requires access to everything the entity belongs to, and to everything which is deleted together with it.
  E.g. a club can delete bouts of its matches, but not persons, teams or whole matches.
- **Generate bouts:** Requires to edit the match or the weight category of the competition.
- **Reorder:** Requires to edit the entity and the event or list it is ordered in, as the other entries are moved, too.

Permissions follow the same rules, but require a scoped `admin` instead of `write`. Merging persons and importing from
an API still require the global privilege.

Possible later: Let admins approve changes, e.g. of persons, instead of rejecting them.

**Which scope contains what**

| Scope        | Contains                                                                                            |
|--------------|-----------------------------------------------------------------------------------------------------|
| Organization | Child organizations, clubs, teams, persons, divisions, leagues, age categories, competitions, matches |
| Club         | Memberships and their persons, teams, matches of these teams                                        |
| Competition  | Lineups, categories, participations, persons and bouts of the competition                           |
| Team match   | Both lineups, persons and bouts of the match                                                        |
