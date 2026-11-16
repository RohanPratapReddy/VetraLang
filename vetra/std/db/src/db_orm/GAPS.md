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
