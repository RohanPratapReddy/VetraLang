# db_orm module: interfaces and conventions

Facade `../orm.vtra`, parts `errors meta query session migrate`. Import `$import: $sd::orm;` (compile with `--root sd=<vetra>/std/db`); it builds on `db_sqlalchemy`. Caller storage only.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| model classes with `Meta` | `OrmReg` over `SqlMeta`: model i is table i, field is column | classes, reflection |
| `filter(**lookups)`, `Q` | `orm_cond(key, valueNode)`, `orm_filter`, `orm_exclude`, `orm_where` with `field__lookup` keys | keyword arguments |
| `OrmErrorKind` | constants `ERR_ORM_*` (8500 .. 8519), statuses `int64` | enums |
| session, identity map | `OrmSession` of `OrmObj`; flush returns the list `OrmOp`; the caller runs the SQL and reports back with `orm_sess_applied` | async, connections |

Model queries render through `sql_render`; statements use named parameters (column names).

## SQL builder (parts sql_*; sections of the former separate SQL builder document, now sections 17 and up of std-db-orm-library.md)

Facade `../sqlalchemy.vtra`, parts `errors ast render stmt compile schema ddl engine`. Import `$import: $sd::sqlalchemy;` (compile with `--root sd=<vetra>/std/db`); it imports `db_core`. All storage is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| expression and statement classes | flat node table `SqlNode` in `SqlAst` (index 0 nil) with builders `sql_*` returning node indexes | recursive payload enums |
| `SqlBuilderError` | constants `ERR_SQL_BUILDER_*` (8050 .. 8069), statuses `int64` | enums, `Result` |
| `MetaData`, `Table`, `Column` | `SqlMeta` with `SqlTable`, `SqlColumn`, `SqlConstraint` slices | classes |
| compiler per dialect | `sql_render` with `SqlCtx` (dialect, placeholder style, literal binding) | none |

Rendering is deterministic: the same tree and dialect give the same bytes. Literals are bound parameters by default (`bind_literals` 0 writes them inline for logs and tests).

## Value container mapping

* `orm_session_to_container` / `orm_session_from_container` (`orm_container` part): the identity map of an `OrmSession` as one record; each instance a nested record of five text column names with uint values (model, pk, state, dirty, version).

The container is the storage value format only; the in memory values keep their types. Float data would be passed as bit patterns (the container refuses non canonical NaN).
