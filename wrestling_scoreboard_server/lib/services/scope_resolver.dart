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
///
/// The scopes of each entity are remembered, as many entities share them, e.g. the bouts of a match.
/// So an instance must only be used as long as the relations do not change, e.g. for a single request or broadcast.
class ScopeResolver {
  ScopeResolver();

  final _scopes = <EntityRef, Future<Set<EntityRef>>>{};

  /// The prepared [_buildScopesSql], as planning its many branches takes longer than running it.
  static late psql.Statement _scopesStmt;

  /// Prepares the statements, see [PostgresDb].
  static Future<void> init() async {
    _scopesStmt = await PostgresDb().connection.prepare(psql.Sql.named(_buildScopesSql()));
  }

  /// Returns all scopes, which contain the [entity], including the [entity] itself if it is a scope.
  ///
  /// It is empty, if the entity is global (e.g. a user) or not (yet) linked to a scope. A missing scope entity only
  /// contains itself, which matches no permission.
  Future<Set<EntityRef>> getScopes(EntityRef entity) => _scopes[entity] ??= _resolveScopes(entity);

  Future<Set<EntityRef>> _resolveScopes(EntityRef entity) async {
    final rows = await _scopesStmt.run({
      'type': psql.TypedValue(psql.Type.text, getTableNameFromType(entity.type)),
      'id': psql.TypedValue(psql.Type.integer, entity.id),
    });
    return {for (final [type as String, id as int] in rows) (type: _scopeTypes[type]!, id: id)};
  }

  static final _scopeTypes = {
    for (final dataType in PermissionScopeType.values.map((scope) => scope.dataType).nonNulls)
      getTableNameFromType(dataType): dataType,
  };

  /// Walks from an entity up to its scopes in a single query.
  ///
  /// Each relation, which passes on access, is an edge to the entity, from which access is received. The walk starts with
  /// the entity of the type (by its table name) and the id. The edges of each visited entity are looked up laterally, so
  /// only those of its type are queried, by their indexes. UNION skips visited entities, as a match and its lineups pass
  /// access to each other.
  static String _buildScopesSql() {
    final edges = [
      for (final MapEntry(key: type, value: relationsByTarget) in directDataObjectRelations.entries)
        for (final MapEntry(key: target, value: relations) in relationsByTarget.entries)
          for (final DataObjectRelation(:foreignKey, :inheritsAccess, :grantsAccess) in relations) ...[
            // E.g. a membership receives the access from its club.
            if (inheritsAccess)
              "SELECT '${getTableNameFromType(target)}', $foreignKey FROM ${getTableNameFromType(type)} "
                  "WHERE walk.type = '${getTableNameFromType(type)}' AND id = walk.id AND $foreignKey IS NOT NULL",
            // E.g. a person receives the access from its memberships.
            if (grantsAccess)
              "SELECT '${getTableNameFromType(type)}', id FROM ${getTableNameFromType(type)} "
                  "WHERE walk.type = '${getTableNameFromType(target)}' AND $foreignKey = walk.id",
          ],
    ];
    final scopes = _scopeTypes.keys.map((tableName) => "'$tableName'").join(', ');
    return """
WITH RECURSIVE walk(type, id) AS (
  SELECT @type::text, @id::int
  UNION
  SELECT edge.type, edge.id
  FROM walk, LATERAL (${edges.join('\n    UNION ALL ')}) AS edge(type, id)
)
SELECT type, id FROM walk WHERE type IN ($scopes);""";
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

  /// Executes the [sql], which selects the ids of entities of the [type].
  Future<Set<EntityRef>> _query(Type type, String sql, List<int> ids) async {
    final rows = await PostgresDb().connection.execute(
      psql.Sql.named(sql),
      parameters: {'ids': psql.TypedValue(psql.Type.integerArray, ids)},
    );
    return {for (final row in rows) (type: type, id: row.first as int)};
  }
}
