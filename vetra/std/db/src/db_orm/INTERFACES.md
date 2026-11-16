# db_orm module: interfaces and conventions

Facade `../db_orm.vtra`, parts `errors meta query session migrate`. Import `$import: $sd::db_orm;` (compile with `--root sd=<vetra>/std/db/src`); it builds on `db_sqlalchemy`. Caller storage only.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| model classes with `Meta` | `OrmReg` over `SaMeta`: model i is table i, field is column | classes, reflection |
| `filter(**lookups)`, `Q` | `orm_cond(key, valueNode)`, `orm_filter`, `orm_exclude`, `orm_where` with `field__lookup` keys | keyword arguments |
| `OrmErrorKind` | constants `ERR_ORM_*` (8500 .. 8519), statuses `int64` | enums |
| session, identity map | `OrmSession` of `OrmObj`; flush returns the list `OrmOp`; the caller runs the SQL and reports back with `orm_sess_applied` | async, connections |

Model queries render through `sa_render`; statements use named parameters (column names).
