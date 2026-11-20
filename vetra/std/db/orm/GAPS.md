# db_orm: status of the document sections

Rigorous tests still to write: lookup table over every suffix and dialect, multi-hop joins, composite keys, unit of work ordering with self references and cycles, optimistic lock races, migration diff on larger schemas, Peewee/Tortoise/Pony/SQLObject parity cases.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3, 4, 5, 6 front ends (Peewee, Tortoise, Pony, SQLObject syntax) | subset | one shared model and lookup front end; no operator overloading, generator-expression AST, class metadata |
| 3.2 migrations | subset | diff of two registries, add and drop table or column, type change; no renames, data migrations, version files |
| 4.2 lookups | subset | 18 suffixes, one foreign key hop plus lookup; no JSON paths, functions, aggregates in filters |
| 7.1 to 7.2 pools, transactions | see db_core | counters live there |
| 7.3 identity map, unit of work | subset | states, dirty bits, flush order by foreign keys, optimistic version; no cascades, no events |
| 7.4 loading strategies | blocked | prefetch and select_related need result rows; only `orm_nplus_one` threshold |
| 10 `OrmErrorKind` | done | all 20 codes defined; produced: 8502, 8505, 8507, 8508, 8509, 8513, 8515, 8516, 8517 |
| signals, hooks, raw SQL, async | blocked | need closures and a runtime |

## SQL builder (parts sql_*; sections of the former separate SQL builder document, now sections 17 and up of std-db-orm-library.md)

Rigorous tests still to write: golden SQL per dialect over a generated tree corpus, comparison with SQLAlchemy compiled output, precedence fuzz, DDL for every type and constraint on every dialect, circular foreign key sets.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 engine, pool, transactions | subset | engine description, pool counters, transaction state over db_core; no connection |
| 2 schema, types, constraints | subset | 13 types, primary key, unique, foreign key with ON DELETE, check, indexes, autoincrement, dependency order; no reflection, no sequences, no computed columns |
| 3 expression language | subset | operators, functions, IN, BETWEEN, CASE, CAST, EXISTS, subqueries, joins, CTE, set operations, window OVER (no frames) |
| 3 result cursors, `Row`, `Result` | blocked | need a connection |
| 4 declarative ORM, unit of work, Alembic | see db_orm | mapping and unit of work live in db_orm |
| 5B window frames, LATERAL, VALUES, RECURSIVE CTE, MERGE | blocked | not built |
| 5B DML | subset | INSERT rows or SELECT, upsert (ON CONFLICT, ON DUPLICATE KEY, INSERT IGNORE), UPDATE, DELETE, RETURNING or OUTPUT; no Oracle RETURNING INTO, no multi-table UPDATE |
| 7.1 error band | done | all 20 codes defined; produced: 8058, 8059, 8064, 8054, 8068 |

## Value container mapping

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| session identity map | struct, nested record per instance, text names + uint values | entity field values are not held by the module (only handles and state); OrmOp lists are derived and not stored; registry and metadata are not stored |
