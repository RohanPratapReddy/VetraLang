# db_sqlalchemy module: interfaces and conventions

Facade `../db_sqlalchemy.vtra`, parts `errors ast render stmt compile schema ddl engine`. Import `$import: $sd::db_sqlalchemy;` (compile with `--root sd=<vetra>/std/db/src`); it imports `db_core`. All storage is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| expression and statement classes | flat node table `SaNode` in `SaAst` (index 0 nil) with builders `sa_*` returning node indexes | recursive payload enums |
| `SqlAlchemyError` | constants `ERR_SQL_ALCHEMY_*` (8050 .. 8069), statuses `int64` | enums, `Result` |
| `MetaData`, `Table`, `Column` | `SaMeta` with `SaTable`, `SaColumn`, `SaConstraint` slices | classes |
| compiler per dialect | `sa_render` with `SaCtx` (dialect, placeholder style, literal binding) | none |

Rendering is deterministic: the same tree and dialect give the same bytes. Literals are bound parameters by default (`bind_literals` 0 writes them inline for logs and tests).
