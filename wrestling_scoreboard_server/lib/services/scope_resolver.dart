import 'package:postgres/postgres.dart' as psql;
import 'package:wrestling_scoreboard_common/common.dart';
import 'package:wrestling_scoreboard_server/services/postgres_db.dart';

/// References an entity without loading it.
typedef EntityRef = ({Type type, int id});

/// Returns the entities, which are referenced by the [raw] values of an entity of the [type].
Set<EntityRef> getReferencesOfRaw(
  Type type,
  Map<String, dynamic> raw, {
  required bool Function(DataObjectRelation relation) where,
}) => {
  for (final MapEntry(key: target, value: relations) in (directDataObjectRelations[type] ?? const {}).entries)
    for (final DataObjectRelation(:foreignKey) in relations.where(where))
      if (raw[foreignKey] != null) (type: target, id: raw[foreignKey] as int),
};

/// Finds the scopes an entity belongs to, according to the access flags in [directDataObjectRelations].
class ScopeResolver {
  const ScopeResolver();

  /// Returns all scopes, which contain the [entity], including the [entity] itself if it is a scope.
  ///
  /// It is empty, if the entity is global (e.g. a user), is not (yet) linked to a scope, or does not exist.
  Future<Set<EntityRef>> getScopes(EntityRef entity) async {
    if (!await _exists(entity)) return {};

    final visited = {entity};
    var current = {entity};
    // Go up level by level. Skip visited entities, as a match and its lineups pass access to each other.
    while (current.isNotEmpty) {
      final idsByType = <Type, List<int>>{};
      for (final ref in current) {
        (idsByType[ref.type] ??= []).add(ref.id);
      }
      final parents = <EntityRef>{};
      for (final MapEntry(key: type, value: ids) in idsByType.entries) {
        parents.addAll(await getParents(type, ids));
      }
      current = parents.difference(visited);
      visited.addAll(current);
    }
    return visited.where((ref) => PermissionScopeType.values.any((scope) => scope.dataType == ref.type)).toSet();
  }

  /// Returns the entities, from which the entities of the [type] with the [ids] directly receive their access.
  Future<Set<EntityRef>> getParents(Type type, List<int> ids) async => {
    // E.g. the club of a membership.
    ...await getReferenced(type, ids, where: (relation) => relation.inheritsAccess),
    // E.g. the memberships of a person.
    ...await getReferencing(type, ids, where: (relation) => relation.grantsAccess),
  };

  /// Returns the entities, which are referenced by the entities of the [type] with the [ids].
  Future<Set<EntityRef>> getReferenced(
    Type type,
    List<int> ids, {
    required bool Function(DataObjectRelation relation) where,
  }) async {
    final tableName = getTableNameFromType(type);
    final referenced = <EntityRef>{};
    for (final MapEntry(key: target, value: relations) in (directDataObjectRelations[type] ?? const {}).entries) {
      for (final DataObjectRelation(:foreignKey) in relations.where(where)) {
        referenced.addAll(
          await _query(
            target,
            'SELECT DISTINCT $foreignKey FROM $tableName WHERE id = ANY(@ids) AND $foreignKey IS NOT NULL;',
            ids,
          ),
        );
      }
    }
    return referenced;
  }

  /// Returns the entities, which reference the entities of the [type] with the [ids].
  Future<Set<EntityRef>> getReferencing(
    Type type,
    List<int> ids, {
    required bool Function(DataObjectRelation relation) where,
  }) async {
    final referencing = <EntityRef>{};
    for (final MapEntry(key: source, value: relationsByTarget) in directDataObjectRelations.entries) {
      for (final DataObjectRelation(:foreignKey) in (relationsByTarget[type] ?? const []).where(where)) {
        referencing.addAll(
          await _query(source, 'SELECT id FROM ${getTableNameFromType(source)} WHERE $foreignKey = ANY(@ids);', ids),
        );
      }
    }
    return referencing;
  }

  Future<bool> _exists(EntityRef entity) async {
    final tableName = getTableNameFromType(entity.type);
    return (await _query(entity.type, 'SELECT id FROM $tableName WHERE id = ANY(@ids);', [entity.id])).isNotEmpty;
  }

  /// Executes the [sql], which selects the ids of entities of the [type].
  Future<Set<EntityRef>> _query(Type type, String sql, List<int> ids) async {
    final rows = await PostgresDb().connection.execute(
      psql.Sql.named(sql),
      parameters: {'ids': psql.TypedValue(psql.Type.integerArray, ids)},
    );
    return {for (final row in rows) (type: type, id: row.first as int)};
  }
}
