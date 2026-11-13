# STANDARD PEEWEE, TORTOISE, PONY & SQLOBJECT ORMS LIBRARY ($std::orm)

- **NOTE**: This specification defines **`$std::orm`** (`$std::peewee`, `$std::tortoise`, `$std::pony`, `$std::sqlobject` — member `#115` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Provides exhaustive Vetra parity for Python's specialized Object-Relational Mappers alongside [**SQLAlchemy Core+ORM**](std-db-sqlalchemy-library.md) (`$std::sqlalchemy`) and **Django ORM** (`$std::backend::orm` in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) with `$@Model`, `QuerySet<M>`, `Manager`, `Q`, `F`, `Window`, `Subquery`, and AST migrations), backed by the execution and unit-of-work primitives of [`database-engine.md`](../../engines/database-engine.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2)**: execution classes, awaited-form signatures and the owned trait-object spelling follow [`std-db-library.md`](std-db-library.md) section 8.1 (gaps `R2-F4-02`, `R2-F4-01`; receiver notation `R2-A5-02`). Peewee, Pony and SQLObject keep Python's synchronous call *shape* (so source ports read the same), but every method that touches a socket is an ASYNC operation awaited at the call site; Tortoise is `$async`-first. The signatures below show the awaited form.

## Table of contents

1. Scope, Shared Model & Upstream Parity Matrix
2. Execution Classes, Ownership, Tiers & Complexity
3. Peewee Parity (`$std::peewee`) (3.1 core API, 3.2 `playhouse.*` extensions, 3.3 model `Meta`, 3.4 query semantics, 3.5 worked example)
4. Tortoise ORM Parity (`$std::tortoise`, async-first) (4.1 core API, 4.2 fields/lookups/functions/signals/contrib, 4.3 semantics, 4.4 worked example)
5. Pony ORM (generator-expression AST to SQL compiler) (5.1 core API, 5.2 entities/attributes/hooks, 5.3 semantics, 5.4 worked example)
6. SQLObject (classic Active Record) (6.1 core API, 6.2 columns/SQLBuilder/events, 6.3 semantics, 6.4 worked example)
7. Shared Runtime: Pools, Transactions, Identity Map / Unit-of-Work FSM, Loading Strategies, Query Compilation
8. Other ORM Families: Parity & Migration (Django, SQLAlchemy, Hibernate/JPA, Diesel, SeaORM, Ent, GORM, ActiveRecord)
9. End-to-End Multi-ORM Example
10. Error Taxonomy (`OrmErrorKind`)
11. Edge Cases & Normative Behaviours
12. Security Notes
13. Tests & Benchmarks
14. Cross-Language Equivalence & Migration Map
15. Complete `$export` Manifest
16. Cross-References

---

# 1. SCOPE, SHARED MODEL & UPSTREAM PARITY MATRIX

All four ORMs compile their query objects through one shared pipeline (section 7.5): a **query AST** (`OrmQueryIr`) is built lazily, rendered to parameterized SQL for the target dialect (PostgreSQL, MySQL/MariaDB, SQLite, Oracle where the library supports it) and executed on the connection pool of [`std-db-library.md`](std-db-library.md). Literals are *always* bound parameters; identifier quoting is dialect-specific and done by the renderer, never by string formatting in user code.

| Capability | Peewee | Tortoise | Pony | SQLObject | Where |
| :--- | :-: | :-: | :-: | :-: | :-: |
| Model declaration | class + `Meta` | class + `Meta` | `db.Entity` + attributes | class + `sqlmeta` | 3.3 / 4.2 / 5.2 / 6.2 |
| Query language | method chain / operator overloading | `filter(**lookups)` + `Q` | generator expression (AST) | `select(clause)` + `Model.q.col` | 3.4 / 4.3 / 5.3 / 6.3 |
| Identity map | none (fresh objects per query) | none | per-`db_session` | per-connection cache | 7.3 |
| Async | awaited form of sync-shaped API | native | awaited form | awaited form | 2 |
| Migrations | `playhouse.migrate` | Aerich | none (manual DDL) | `sqlobject-admin` | 3.2 / 4.2 / 6.2 |
| Optimistic locking | manual version field | manual | built-in (`_optimistic_`) | none | 5.2 |
| Raw SQL | `SQL()`, `Model.raw` | `RawSQL`, `.raw()` | `raw_sql`, `select_by_sql` | `sqlrepr`, `_connection.queryAll` | 12 |
| Signals / hooks | `playhouse.signals` | `pre_save` ... | `before_insert` ... | `sqlobject.events` | per section |

The doc also records a *not provided* set (N-A): Python metaclass magic and `eval`-based string models, Pony's decompiler of CPython bytecode (Vetra compiles the predicate AST at build time, never decompiles a running function), SQLObject's `Python 2` `sqlmeta` metaclass hooks, Django-style implicit app registry scanning (handled by [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md)).

---

# 2. EXECUTION CLASSES, OWNERSHIP, TIERS & COMPLEXITY

| Class | Operations | Rule |
| :--- | :--- | :--- |
| **ASYNC** | `connect`, `execute*`, `save`, `create`, `get`, `select(...).iterate`, `commit`, `rollback`, `flush`, `bulk_*`, `fetch_related`, `generate_schemas`, `migrate`, pool `acquire` | return `$handle[Result[T, E]]` (or are `$await`ed in the sync-shaped libraries); completion through `$intr_cycle`; never park an OS thread |
| **COMPUTE** | building query objects (`where`, `join`, `filter`, `annotate`, Pony AST translation), `to_sql`, `model_to_dict`, `dict_to_model` (validation only), lookup parsing, Q-tree algebra | pure CPU, bounded by expression size |
| **SYNC-GATE** | none. (`$secure_zero` of a DSN password after connect is a constant-time zeroization gate and not an API.) | - |

| ORM family | Session / connection model | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- |
| Peewee (`PeeweeDatabase`, `PeeweeModel`) | Connection per task via `connection_context()`; pooled variant in 3.2 | database object `Send + Sync`; a checked-out connection is single-owner; `atomic()` nests into savepoints | `bulk_create(batch_size)` chunks into multi-row `INSERT`; SQLite caps host parameters (32766 since 3.32, 999 before) so chunks are derived from the limit |
| Tortoise (`Tortoise`, `TortoiseQuerySet`) | async pool per connection name; `in_transaction` pins one connection to the task | `$routine`-safe; querysets are immutable values (each chain call clones) | lazy `QuerySet` compiles only when awaited; `prefetch_related` costs 1 + R queries (R = relations) |
| Pony (`PonyDatabase`, `pony_db_session`) | identity-map cache scoped to the `db_session` | session-local; sharing an entity across tasks returns `ERR_ORM_SESSION_OVER` | AST translation memoized per predicate site (O(1) after first call); `select` of N rows is O(N) with 1 query + lazy attrs |
| SQLObject (`SQLObject`, `SqlHub`) | `SqlHub` process/thread connection; explicit transactions | connection-local cache; instances belong to the connection that created them | `select` is lazy (`SQLObjectSelectResults`); `lazyUpdate` batches `set` into one `UPDATE` at `sync` |

Memory behaviour: model instances and result rows live on `$tier2_dram`; result sets larger than `orm.row_cache_bytes` (default 64 MiB) are streamed through the cursor and may spill row pages to `$tier3_cxl`/`$tier5_storage` only for *public* data (never for columns marked `secret`, see section 12). `iterator(chunk)` forms hold O(chunk) rows.

---

# 3. PEEWEE PARITY (`$std::peewee`)

Surface triaged: peewee 3.x core (`Database`, `Model`, `Field` family, `ModelSelect/Insert/Update/Delete`, `fn`, `Case`, `Window`, `CTE`, `SQL`, `Value`, `Cast`, `EXCLUDED`, `prefetch`, `JOIN`) and `playhouse.{pool, sqlite_ext, postgres_ext, mysql_ext, migrate, shortcuts, hybrid, signals, reflection, dataset, db_url, kv, fields, test_utils, pwiz}`.

## 3.1 Core API

```vetra
$enum: PeeweeJoinType { INNER, LEFT_OUTER, RIGHT_OUTER, FULL, CROSS }

$cls: "PeeweeDatabase" {
    $mtd:"connect"(&mut self, bool reuse_if_open <- false) -> Result[bool, DbOperationalError];
    $mtd:"close"(&mut self) -> bool;
    $mtd:"execute_sql"(&mut self, str sql, Option[&$list[Any]] params <- None) -> Result[Box[dyn DbApiCursor], DbError];
    $mtd:"create_tables"(&mut self, &$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"drop_tables"(&mut self, &$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"atomic"(&mut self) -> Result[void, DbError];
    $mtd:"transaction"(&mut self) -> Result[void, DbError];
    $mtd:"savepoint"(&mut self) -> Result[void, DbError];
    $mtd:"manual_commit"(&mut self) -> Result[void, DbError];
    $mtd:"batch_commit"(&mut self, &$list[Any] iterable, u32 n) -> Result[void, DbError];
}

$cls: "PeeweePostgresqlDatabase" { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[str] user <- None, Option[str] password <- None, str host <- "localhost", u16 port <- 5432u16) -> PeeweePostgresqlDatabase; }
$cls: "PeeweeMySQLDatabase"      { $field: PeeweeDatabase base; $static $method: "new"(str database, str user, str password, str host <- "localhost", u16 port <- 3306u16) -> PeeweeMySQLDatabase; }
$cls: "PeeweeSqliteDatabase"     { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[$dict[str, str]] pragmas <- None) -> PeeweeSqliteDatabase; }
$cls: "PeeweeDatabaseProxy"      { $mtd:"initialize"(&mut self, PeeweeDatabase obj) -> void; }

$cls: "PeeweeField"              { $field: str column_name; $field: bool null; $field: bool index; $field: bool unique; }
$cls: "PeeweeAutoField"          { $field: PeeweeField base; }
$cls: "PeeweeCharField"          { $static $method: "new"(u32 max_length <- 255u32, bool null <- false, bool unique <- false, bool index <- false) -> PeeweeCharField; }
$cls: "PeeweeTextField"          { $field: PeeweeField base; }
$cls: "PeeweeIntegerField"       { $field: PeeweeField base; }
$cls: "PeeweeFloatField"         { $field: PeeweeField base; }
$cls: "PeeweeDecimalField"       { $static $method: "new"(u8 max_digits <- 10u8, u8 decimal_places <- 2u8) -> PeeweeDecimalField; }
$cls: "PeeweeBooleanField"       { $field: PeeweeField base; }
$cls: "PeeweeDateTimeField"      { $field: PeeweeField base; }
$cls: "PeeweeForeignKeyField"    { $static $method: "new"(str model, Option[str] backref <- None, str on_delete <- "CASCADE") -> PeeweeForeignKeyField; }
$cls: "PeeweeManyToManyField"    { $static $method: "new"(str model, Option[str] backref <- None) -> PeeweeManyToManyField; }

$cls: "PeeweeCase" { $static $method: "new"(Option[Any] predicate, &$list[(Any, Any)] expression_tuples, Option[Any] default <- None) -> PeeweeCase; }
$cls: "PeeweeFn"   { $static $method: "call"(str sql_fn_name, &$list[Any] args) -> Any; }

$cls: "PeeweeModelSelect" {
    $mtd:"where"(&self, Any expressions) -> PeeweeModelSelect;
    $mtd:"join"(&self, str dest, PeeweeJoinType join_type <- PeeweeJoinType::INNER, Option[Any] on <- None) -> PeeweeModelSelect;
    $mtd:"switch"(&self, str model) -> PeeweeModelSelect;
    $mtd:"order_by"(&self, &$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"group_by"(&self, &$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"having"(&self, Any expr) -> PeeweeModelSelect;
    $mtd:"limit"(&self, u64 val) -> PeeweeModelSelect;
    $mtd:"offset"(&self, u64 val) -> PeeweeModelSelect;
    $mtd:"paginate"(&self, u32 page, u32 paginate_by <- 20u32) -> PeeweeModelSelect;
    $mtd:"for_update"(&self, bool nowait <- false) -> PeeweeModelSelect;
    $mtd:"dicts"(&self) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"tuples"(&self) -> Result[$list[$list[Any]], DbError];
    $mtd:"scalar"(&self, bool as_tuple <- false) -> Result[Option[Any], DbError];
    $mtd:"get"(&mut self) -> Result[Any, NoResultFound];
    $mtd:"count"(&mut self) -> Result[u64, DbError];
    $mtd:"exists"(&mut self) -> Result[bool, DbError];
}

$cls: "PeeweeModelInsert" { $mtd:"on_conflict"(&self, str action <- "IGNORE", Option[&$list[str]] conflict_target <- None) -> PeeweeModelInsert; $mtd:"execute"(&mut self) -> Result[Any, DbError]; }
$cls: "PeeweeModelUpdate" { $mtd:"where"(&self, Any expr) -> PeeweeModelUpdate; $mtd:"execute"(&mut self) -> Result[u64, DbError]; }
$cls: "PeeweeModelDelete" { $mtd:"where"(&self, Any expr) -> PeeweeModelDelete; $mtd:"execute"(&mut self) -> Result[u64, DbError]; }

$cls: "PeeweeModel" {
    $mtd:"save"(&mut self, bool force_insert <- false) -> Result[u64, DbError];
    $mtd:"delete_instance"(&mut self, bool recursive <- false) -> Result[u64, DbError];
    $static $method: "select"(&$list[Any] fields <- []) -> PeeweeModelSelect;
    $static $method: "create"(&$dict[str, Any] query) -> Result[PeeweeModel, DbError];
    $static $method: "get_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(PeeweeModel, bool), DbError];
    $static $method: "insert_many"(&$list[$dict[str, Any]] rows) -> PeeweeModelInsert;
    $static $method: "bulk_create"(&$list[PeeweeModel] model_list, Option[u32] batch_size <- None) -> Result[void, DbError];
    $static $method: "bulk_update"(&$list[PeeweeModel] model_list, &$list[str] fields, Option[u32] batch_size <- None) -> Result[u64, DbError];
}

$cls: "PeeweeMigrator"           { $mtd:"add_column"(&self, str table, str col_name, PeeweeField field) -> Any; $mtd:"drop_column"(&self, str table, str col_name) -> Any; $mtd:"rename_column"(&self, str table, str old_name, str new_name) -> Any; $mtd:"add_index"(&self, str table, &$list[str] cols, bool unique <- false) -> Any; }
$cls: "PeeweeSqliteMigrator"     { $field: PeeweeMigrator base; }
$cls: "PeeweePostgresqlMigrator" { $field: PeeweeMigrator base; }

$fn:"peewee_prefetch"(PeeweeModelSelect query, &$list[PeeweeModelSelect] subqueries) -> Result[$list[Any], DbError];
$fn:"peewee_chunked"(&$list[Any] it, u32 n) -> $list[$list[Any]];
$fn:"model_to_dict"(&PeeweeModel model, bool recurse <- true) -> $dict[str, Any];
$fn:"dict_to_model"(str model_cls, &$dict[str, Any] data) -> Result[PeeweeModel, DbError];
$fn:"peewee_migrate"(&$list[Any] ops) -> Result[void, DbError];
```

Additional core surface (continuation of the same `$std::peewee` export; each a first-class entry):

```vetra
$enum: PeeweeConflictAction { Ignore, Replace, Update, Nothing }

$cls: "PeeweeExpression"  { $static $method: "eq_col"(str qualified_column, Any v) -> PeeweeExpression; $mtd:"alias"(&self, str name) -> PeeweeExpression; $mtd:"asc"(&self) -> PeeweeExpression; $mtd:"desc"(&self) -> PeeweeExpression; $mtd:"nulls_first"(&self) -> PeeweeExpression; $mtd:"nulls_last"(&self) -> PeeweeExpression; $mtd:"in_"(&self, Any rhs) -> PeeweeExpression; $mtd:"not_in"(&self, Any rhs) -> PeeweeExpression; $mtd:"between"(&self, Any lo, Any hi) -> PeeweeExpression; $mtd:"is_null"(&self, bool is_null <- true) -> PeeweeExpression; $mtd:"contains"(&self, str s) -> PeeweeExpression; $mtd:"startswith"(&self, str s) -> PeeweeExpression; $mtd:"endswith"(&self, str s) -> PeeweeExpression; $mtd:"regexp"(&self, str pattern) -> PeeweeExpression; $mtd:"cast"(&self, str sql_type) -> PeeweeExpression; }
$cls: "PeeweeWindow"      { $static $method: "new"(Option[&$list[Any]] partition_by <- None, Option[&$list[Any]] order_by <- None, Option[str] start <- None, Option[str] end <- None, str frame_type <- "ROWS", Option[str] alias <- None) -> PeeweeWindow; }
$cls: "PeeweeCTE"         { $mtd:"union_all"(&self, PeeweeCTE other) -> PeeweeCTE; $mtd:"columns"(&self, &$list[str] names) -> PeeweeCTE; }
$cls: "PeeweeSql"         { $static $method: "new"($const str sql, Option[&$list[Any]] params <- None) -> PeeweeSql; $static $method: "try_new"(&str sql, Option[&$list[Any]] params <- None) -> Result[PeeweeSql, DbError]; }  # raw fragment; params stay bound; try_new = runtime string, rejected in strict profile (section 12)
$cls: "PeeweeValue"       { $static $method: "new"(Any v) -> PeeweeValue; }
$cls: "PeeweeCompositeKey"{ $static $method: "new"(&$list[str] field_names) -> PeeweeCompositeKey; }
$cls: "PeeweeCheck"       { $static $method: "new"(str constraint_sql) -> PeeweeCheck; }
$cls: "PeeweeModelAlias"  { $static $method: "new"(str model, Option[str] alias <- None) -> PeeweeModelAlias; }
$cls: "PeeweeTable"       { $static $method: "new"(str name, Option[&$list[str]] columns <- None, Option[str] schema <- None) -> PeeweeTable; $mtd:"bind"(&mut self, PeeweeDatabase db) -> PeeweeTable; }

$cls: "PeeweeDatabaseExt" {
    $mtd:"connection_context"(&mut self) -> Result[$void, DbError];                  # ASYNC scope: open on enter, close on exit
    $mtd:"atomic_run"[T](&mut self, fn() -> Result[T, DbError] work) -> $handle[Result[T, DbError]];   # closure form of atomic(): BEGIN/SAVEPOINT, commit on Ok, rollback on Err
    $mtd:"bind"(&mut self, &$list[str] models, bool bind_refs <- true, bool bind_backrefs <- true) -> void;
    $mtd:"bind_ctx"(&mut self, &$list[str] models) -> Result[$void, DbError];
    $mtd:"begin"(&mut self, Option[str] lock_type <- None) -> Result[$void, DbError];   # SQLite: DEFERRED / IMMEDIATE / EXCLUSIVE
    $mtd:"commit"(&mut self) -> Result[$void, DbError];
    $mtd:"rollback"(&mut self) -> Result[$void, DbError];
    $mtd:"in_transaction"(&self) -> bool;
    $mtd:"is_closed"(&self) -> bool;
    $mtd:"last_insert_id"(&mut self, Box[dyn DbApiCursor] cursor, Option[str] query_type <- None) -> Result[Any, DbError];
    $mtd:"rows_affected"(&self, Box[dyn DbApiCursor] cursor) -> u64;
    $mtd:"get_tables"(&mut self, Option[str] schema <- None) -> Result[$list[str], DbError];
    $mtd:"get_columns"(&mut self, str table, Option[str] schema <- None) -> Result[$list[PeeweeColumnMetadata], DbError];
    $mtd:"get_indexes"(&mut self, str table, Option[str] schema <- None) -> Result[$list[PeeweeIndexMetadata], DbError];
    $mtd:"get_foreign_keys"(&mut self, str table, Option[str] schema <- None) -> Result[$list[PeeweeForeignKeyMetadata], DbError];
    $mtd:"table_exists"(&mut self, str table, Option[str] schema <- None) -> Result[bool, DbError];
    $mtd:"sequence_exists"(&mut self, str seq) -> Result[bool, DbError];
    $mtd:"set_time_zone"(&mut self, str tz) -> Result[$void, DbError];                # PostgreSQL / MySQL
}
$struct: PeeweeColumnMetadata     { str name; str data_type; bool null; bool primary_key; str table; Option[str] default_expr; }
$struct: PeeweeIndexMetadata      { str name; str table; $list[str] columns; bool unique; Option[str] sql; }
$struct: PeeweeForeignKeyMetadata { str column; str dest_table; str dest_column; str table; }

$cls: "PeeweeModelSelectExt" {
    $mtd:"join_from"(&self, str src, str dest, PeeweeJoinType join_type <- PeeweeJoinType::INNER, Option[Any] on <- None, Option[str] attr <- None) -> PeeweeModelSelect;
    $mtd:"window"(&self, &$list[PeeweeWindow] windows) -> PeeweeModelSelect;
    $mtd:"with_cte"(&self, &$list[PeeweeCTE] ctes) -> PeeweeModelSelect;
    $mtd:"cte"(&self, str name, bool recursive <- false, Option[&$list[str]] columns <- None) -> PeeweeCTE;
    $mtd:"distinct"(&self, Option[&$list[Any]] on <- None) -> PeeweeModelSelect;          # DISTINCT ON is PostgreSQL only
    $mtd:"union_all"(&self, PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"union"(&self, PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"intersect"(&self, PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"except_"(&self, PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"lateral"(&self) -> PeeweeModelSelect;
    $mtd:"for_update"(&self, Option[&$list[str]] of_ <- None, bool nowait <- false, bool skip_locked <- false) -> PeeweeModelSelect;
    $mtd:"objects"(&self, Option[str] constructor <- None) -> PeeweeModelSelect;
    $mtd:"namedtuples"(&self) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"iterator"(&mut self, u32 chunk <- 1000u32) -> $iter[Any];                        # ASYNC per chunk; O(chunk) memory
    $mtd:"peek"(&mut self, u32 n <- 1u32) -> Result[$list[Any], DbError];
    $mtd:"first"(&mut self, u32 n <- 1u32) -> Result[Option[Any], DbError];
    $mtd:"get_or_none"(&mut self) -> Result[Option[Any], DbError];
    $mtd:"sql"(&self) -> (str, $list[Any]);                                                  # (sql, params) COMPUTE
    $mtd:"explain"(&mut self, bool analyze <- false) -> Result[str, DbError];
}

$cls: "PeeweeModelInsertExt" {
    $mtd:"returning"(&self, &$list[Any] cols) -> PeeweeModelInsert;                         # PostgreSQL, SQLite >= 3.35, MariaDB >= 10.5
    $mtd:"on_conflict_ignore"(&self) -> PeeweeModelInsert;
    $mtd:"on_conflict_replace"(&self) -> PeeweeModelInsert;
    $mtd:"on_conflict_update"(&self, Option[&$list[str]] conflict_target <- None, Option[&$dict[str, Any]] update <- None, Option[&$list[str]] preserve <- None, Option[Any] where <- None, Option[Any] conflict_where <- None, Option[str] conflict_constraint <- None) -> PeeweeModelInsert;
    $mtd:"as_rowcount"(&self) -> PeeweeModelInsert;
}

$cls: "PeeweeModelExt" {
    $static $method: "get_by_id"(Any pk) -> Result[PeeweeModel, DbError];                  # ERR_ORM_DOES_NOT_EXIST on miss
    $static $method: "get_or_none"(Option[Any] expr <- None) -> Result[Option[PeeweeModel], DbError];
    $static $method: "set_by_id"(Any pk, &$dict[str, Any] data) -> Result[u64, DbError];
    $static $method: "delete_by_id"(Any pk) -> Result[u64, DbError];
    $static $method: "update"(&$dict[str, Any] data) -> PeeweeModelUpdate;
    $static $method: "delete"() -> PeeweeModelDelete;
    $static $method: "insert"(&$dict[str, Any] data) -> PeeweeModelInsert;
    $static $method: "insert_from"(PeeweeModelSelect query, &$list[str] fields) -> PeeweeModelInsert;
    $static $method: "replace"(&$dict[str, Any] data) -> PeeweeModelInsert;
    $static $method: "replace_many"(&$list[$dict[str, Any]] rows) -> PeeweeModelInsert;
    $static $method: "raw"(str sql, &$list[Any] params) -> PeeweeModelSelect;
    $static $method: "filter"(&$dict[str, Any] lookups) -> PeeweeModelSelect;               # Django-style lookups (field__gt=...)
    $static $method: "alias"(Option[str] a <- None) -> PeeweeModelAlias;
    $static $method: "create_table"(bool safe <- true) -> Result[$void, DbError];
    $static $method: "drop_table"(bool safe <- true, bool cascade <- false) -> Result[$void, DbError];
    $static $method: "truncate_table"(bool restart_identity <- false, bool cascade <- false) -> Result[$void, DbError];
    $static $method: "table_exists"() -> Result[bool, DbError];
    $static $method: "add_index"(&$list[str] fields, bool unique <- false) -> Result[$void, DbError];
    $mtd:"is_dirty"(&self) -> bool;
    $mtd:"dirty_fields"(&self) -> $list[str];
    $mtd:"get_id"(&self) -> Any;
    $mtd:"refresh"(&mut self) -> Result[$void, DbError];
}
```

Field classes of the peewee 3.x set that complete the `PeeweeField` family (each carries `column_name`, `null`, `index`, `unique`, `default`, `primary_key`, `constraints`, `sequence`, `collation`, `unindexed`, `choices`, `help_text`, `verbose_name`, `index_type`): `PeeweeBigAutoField`, `PeeweeIdentityField`, `PeeweeBigIntegerField`, `PeeweeSmallIntegerField`, `PeeweeBitField`, `PeeweeBigBitField`, `PeeweeDoubleField`, `PeeweeFixedCharField`, `PeeweeBlobField`, `PeeweeBareField`, `PeeweeUUIDField`, `PeeweeBinaryUUIDField`, `PeeweeDateField`, `PeeweeTimeField`, `PeeweeTimestampField(resolution, utc)`, `PeeweeIPField`, `PeeweeDeferredForeignKey`. `PeeweeDecimalField` keeps `max_digits`/`decimal_places`/`auto_round`/`rounding`.

```vetra
$cls: "PeeweeBigAutoField"        { $field: PeeweeField base; }
$cls: "PeeweeIdentityField"       { $field: PeeweeField base; str generate_always <- "BY DEFAULT"; }
$cls: "PeeweeBigIntegerField"     { $field: PeeweeField base; }
$cls: "PeeweeSmallIntegerField"   { $field: PeeweeField base; }
$cls: "PeeweeBitField"            { $field: PeeweeField base; $mtd:"flag"(&self, u64 value) -> PeeweeExpression; }
$cls: "PeeweeBigBitField"         { $field: PeeweeField base; }
$cls: "PeeweeDoubleField"         { $field: PeeweeField base; }
$cls: "PeeweeFixedCharField"      { $static $method: "new"(u32 max_length) -> PeeweeFixedCharField; }
$cls: "PeeweeBlobField"           { $field: PeeweeField base; }
$cls: "PeeweeBareField"           { $field: PeeweeField base; }
$cls: "PeeweeUUIDField"           { $field: PeeweeField base; }
$cls: "PeeweeBinaryUUIDField"     { $field: PeeweeField base; }
$cls: "PeeweeDateField"           { $field: PeeweeField base; }
$cls: "PeeweeTimeField"           { $field: PeeweeField base; }
$cls: "PeeweeTimestampField"      { $static $method: "new"(u32 resolution <- 1u32, bool utc <- false) -> PeeweeTimestampField; }
$cls: "PeeweeIPField"             { $field: PeeweeField base; }
$cls: "PeeweeDeferredForeignKey"  { $static $method: "new"(str rel_model_name, Option[str] related_name <- None) -> PeeweeDeferredForeignKey; $mtd:"set_model"(&mut self, str model) -> void; }
```

## 3.2 `playhouse.*` Extensions

```vetra
# playhouse.pool
$cls: "PeeweePooledDatabase" {
    $static $method: "new"(PeeweeDatabase inner, u32 max_connections <- 20u32, f64 stale_timeout_s <- 300.0, f64 timeout_s <- 0.0) -> PeeweePooledDatabase;   # timeout 0 = fail fast, None-equivalent -1 = wait forever
    $mtd:"manual_close"(&mut self) -> Result[$void, DbError];       # really close the connection (not return to pool)
    $mtd:"close_idle"(&mut self) -> u32;
    $mtd:"close_stale"(&mut self, Option[f64] age_s <- None) -> u32;
    $mtd:"close_all"(&mut self) -> u32;
}

# playhouse.sqlite_ext
$cls: "PeeweeSqliteExtDatabase" {
    $field: PeeweeSqliteDatabase base;
    $mtd:"register_function"(&mut self, str name, fn(&$list[Any]) -> Any f, i32 num_params <- -1, bool deterministic <- true) -> void;
    $mtd:"register_aggregate"(&mut self, str name, Any aggregate_cls, i32 num_params <- -1) -> void;
    $mtd:"register_collation"(&mut self, str name, fn(str, str) -> i32 f) -> void;
    $mtd:"load_extension"(&mut self, str path) -> Result[$void, DbError];                  # gated by sandbox policy (section 12)
    $mtd:"pragma"(&mut self, str key, Option[Any] value <- None, bool permanent <- false) -> Result[Any, DbError];
    $mtd:"backup"(&mut self, PeeweeSqliteDatabase dest, u32 pages <- 100u32) -> Result[$void, DbError];
    $mtd:"backup_to_file"(&mut self, str filename) -> Result[$void, DbError];
    $mtd:"checkpoint"(&mut self, str mode <- "PASSIVE") -> Result[$void, DbError];
}
$cls: "PeeweeFTS5Model"  { $static $method: "search"(str term, Option[f64] weights <- None, bool with_score <- false, bool score_alias <- true, Option[str] explicit_ordering <- None) -> PeeweeModelSelect; $static $method: "match"(str term) -> PeeweeExpression; $static $method: "bm25"(Option[&$list[f64]] weights <- None) -> PeeweeExpression; $static $method: "rank"() -> PeeweeExpression; $static $method: "rebuild"() -> Result[$void, DbError]; $static $method: "optimize"() -> Result[$void, DbError]; $static $method: "integrity_check"() -> Result[$void, DbError]; }
$cls: "PeeweeSqliteJSONField" { $field: PeeweeField base; $mtd:"extract"(&self, str path) -> PeeweeExpression; $mtd:"set"(&self, str path, Any v) -> PeeweeExpression; $mtd:"remove"(&self, str path) -> PeeweeExpression; $mtd:"json_type"(&self, Option[str] path <- None) -> PeeweeExpression; $mtd:"length"(&self, Option[str] path <- None) -> PeeweeExpression; $mtd:"children"(&self) -> PeeweeModelSelect; $mtd:"tree"(&self) -> PeeweeModelSelect; }
$cls: "PeeweeRowIDField" { $field: PeeweeField base; }
$cls: "PeeweeSearchField" { $field: PeeweeField base; bool unindexed <- false; }

# playhouse.postgres_ext
$cls: "PeeweePostgresqlExtDatabase" { $field: PeeweePostgresqlDatabase base; $mtd:"cursor_server_side"(&mut self, str name) -> Result[Box[dyn DbApiCursor], DbError]; $mtd:"register_hstore"(&mut self) -> Result[$void, DbError]; }
$cls: "PeeweeArrayField"      { $static $method: "new"(str field_class <- "IntegerField", u8 dimensions <- 1u8, bool convert_values <- false) -> PeeweeArrayField; $mtd:"contains"(&self, Any v) -> PeeweeExpression; $mtd:"contains_any"(&self, &$list[Any] v) -> PeeweeExpression; $mtd:"any_"(&self, Any v) -> PeeweeExpression; $mtd:"slice"(&self, i32 lo, i32 hi) -> PeeweeExpression; }
$cls: "PeeweeHStoreField"      { $field: PeeweeField base; $mtd:"keys"(&self) -> PeeweeExpression; $mtd:"values"(&self) -> PeeweeExpression; $mtd:"items"(&self) -> PeeweeExpression; $mtd:"slice"(&self, &$list[str] keys) -> PeeweeExpression; $mtd:"exists"(&self, str key) -> PeeweeExpression; $mtd:"defined"(&self, str key) -> PeeweeExpression; $mtd:"update"(&self, &$dict[str, str] d) -> PeeweeExpression; $mtd:"delete"(&self, &$list[str] keys) -> PeeweeExpression; $mtd:"contains"(&self, Any v) -> PeeweeExpression; }
$cls: "PeeweeJSONBField"       { $field: PeeweeField base; $mtd:"path"(&self, &$list[str] keys) -> PeeweeExpression; $mtd:"contains"(&self, Any v) -> PeeweeExpression; $mtd:"contains_any"(&self, &$list[str] keys) -> PeeweeExpression; $mtd:"contains_all"(&self, &$list[str] keys) -> PeeweeExpression; $mtd:"has_key"(&self, str key) -> PeeweeExpression; }
$cls: "PeeweeTSVectorField"    { $field: PeeweeField base; $mtd:"match"(&self, str query, str language <- "english", bool plain <- false) -> PeeweeExpression; }
$cls: "PeeweeDateTimeTZField" { $field: PeeweeField base; }
$cls: "PeeweeIntervalField"   { $field: PeeweeField base; }

# playhouse.migrate: SchemaMigrator operations (all lazy Operation values, executed by peewee_migrate)
$cls: "PeeweeSchemaMigrator" {
    $static $method: "from_database"(PeeweeDatabase db) -> PeeweeSchemaMigrator;
    $mtd:"add_column"(&self, str table, str col_name, PeeweeField field) -> Any;
    $mtd:"drop_column"(&self, str table, str col_name, bool cascade <- true) -> Any;
    $mtd:"rename_column"(&self, str table, str old_name, str new_name) -> Any;
    $mtd:"add_not_null"(&self, str table, str column) -> Any;
    $mtd:"drop_not_null"(&self, str table, str column) -> Any;
    $mtd:"add_column_default"(&self, str table, str column, Any default) -> Any;
    $mtd:"drop_column_default"(&self, str table, str column) -> Any;
    $mtd:"alter_column_type"(&self, str table, str column, PeeweeField field, Option[str] cast <- None) -> Any;
    $mtd:"rename_table"(&self, str old_name, str new_name) -> Any;
    $mtd:"add_index"(&self, str table, &$list[str] columns, bool unique <- false, Option[str] using_ <- None) -> Any;
    $mtd:"drop_index"(&self, str table, str index_name) -> Any;
    $mtd:"add_constraint"(&self, str table, str name, str constraint) -> Any;
    $mtd:"add_unique"(&self, str table, &$list[str] columns) -> Any;
    $mtd:"drop_constraint"(&self, str table, str name) -> Any;
    $mtd:"add_foreign_key_constraint"(&self, str table, str column_name, str rel_table, str rel_column, Option[str] on_delete <- None, Option[str] on_update <- None) -> Any;
}

# playhouse.shortcuts / hybrid / signals / reflection / dataset / db_url / kv / test_utils
$fn:"update_model_from_dict"(&mut PeeweeModel instance, &$dict[str, Any] data, bool ignore_unknown <- false) -> PeeweeModel;
$fn:"model_to_dict_ex"(&PeeweeModel model, bool recurse <- true, bool backrefs <- false, Option[&$list[str]] only <- None, Option[&$list[str]] exclude <- None, u8 max_depth <- 0u8, bool extra_attrs_ok <- false) -> $dict[str, Any];
$cls: "PeeweeReconnectMixin" { $mtd:"reconnect_errors"(&self) -> $list[str]; }                        # retry once on stale connection (ERR_ORM_STALE_CONNECTION otherwise)
$cls: "PeeweeHybridProperty" { $static $method: "new"(fn(&Any) -> Any inst_fn, Option[fn(Any) -> PeeweeExpression] expr_fn <- None) -> PeeweeHybridProperty; }
$cls: "PeeweeSignalModel"    { $static $method: "pre_save"(fn(&PeeweeModel, bool created) -> void handler) -> void; $static $method: "post_save"(fn(&PeeweeModel, bool created) -> void handler) -> void; $static $method: "pre_delete"(fn(&PeeweeModel) -> void handler) -> void; $static $method: "post_delete"(fn(&PeeweeModel) -> void handler) -> void; $static $method: "pre_init"(fn(&PeeweeModel) -> void handler) -> void; }
$fn:"peewee_generate_models"(PeeweeDatabase db, Option[&$list[str]] schema <- None, Option[&$list[str]] table_names <- None) -> Result[$dict[str, str], DbError];     # reflection (Introspector)
$fn:"peewee_pwiz"(PeeweeDatabase db, Option[&$list[str]] tables <- None, bool views <- false, Option[str] schema <- None) -> Result[str, DbError];                     # emit model source text
$fn:"peewee_connect_url"(str url, &$dict[str, Any] connect_params <- {}) -> Result[PeeweeDatabase, DbError];                                                              # db_url.connect: postgres://, postgresext://, mysql://, sqlite:///, sqliteext://, cockroachdb://
$cls: "PeeweeKeyValue"       { $static $method: "new"(Option[str] key_field <- None, Option[str] value_field <- None, Option[PeeweeDatabase] database <- None, str table_name <- "keyvalue") -> PeeweeKeyValue; $mtd:"get"(&mut self, str key, Option[Any] default <- None) -> Result[Option[Any], DbError]; $mtd:"set"(&mut self, str key, Any v) -> Result[$void, DbError]; $mtd:"pop"(&mut self, str key) -> Result[Option[Any], DbError]; }
$cls: "PeeweeDataSet"         { $static $method: "new"(str url) -> PeeweeDataSet; $mtd:"tables"(&self) -> $list[str]; $mtd:"freeze"(&mut self, str fmt <- "json") -> Result[str, DbError]; $mtd:"thaw"(&mut self, str table, str fmt, str data) -> Result[u64, DbError]; }
$cls: "PeeweeQueryCounter"    { $static $method: "new"(PeeweeDatabase db) -> PeeweeQueryCounter; $mtd:"count"(&self) -> u32; }      # test_utils.count_queries
```

## 3.3 Model `Meta`

`PeeweeMeta` options (all optional): `database`, `table_name`, `table_function`, `table_alias`, `schema`, `primary_key` (a field or `PeeweeCompositeKey`), `indexes` (list of `(columns, unique)`), `constraints` (list of `PeeweeSql`/`PeeweeCheck`), `only_save_dirty` (default `false`), `depends_on`, `temporary`, `without_rowid` (SQLite), `strict_tables` (SQLite), `legacy_table_names` (default `true` in peewee, `false` in Vetra: table name = `snake_case(model)` with the class suffix `Model` stripped), `table_settings`, `options` (SQLite `FTS` options). Inheritance: `Meta` is inherited field-by-field except `table_name`, `primary_key`, `indexes`.

## 3.4 Query Semantics

| Feature | Peewee behaviour | Vetra requirement |
| :--- | :--- | :--- |
| `Model.get(expr)` | raises `DoesNotExist` when no row; takes the first row if several | returns `ERR_ORM_DOES_NOT_EXIST` / first row (compat); `get_or_none` returns `None` |
| `Model.save()` | `INSERT` if no pk set (or `force_insert`), else `UPDATE` of all fields (dirty fields only with `only_save_dirty`) | identical; returns rows affected; `created` visible to signals |
| `insert_many` | one multi-row `INSERT` | chunked to the backend parameter cap; returns last rowid on SQLite/MySQL, rows with `returning()` on PostgreSQL |
| `on_conflict` | `ON CONFLICT (target) DO UPDATE SET ... WHERE ...` (PostgreSQL/SQLite), `ON DUPLICATE KEY UPDATE` (MySQL), `INSERT IGNORE` / `INSERT OR REPLACE` | same; `Update` without a `conflict_target` on PostgreSQL is `ERR_ORM_LOOKUP_INVALID`; unsupported combinations `ERR_ORM_UNSUPPORTED_BACKEND_FEATURE` |
| `for_update` | `FOR UPDATE [OF ...] [NOWAIT | SKIP LOCKED]`, no-op on SQLite | no-op on SQLite is *logged* in debug builds |
| `atomic()` | outermost `BEGIN`, nested `SAVEPOINT _peewee_N`; context manager and decorator | same names `_peewee_N`; commit/rollback awaited |
| `prefetch(q, *subqueries)` | 1 + len(subqueries) queries using `IN (...)` | batches keys in groups of the parameter cap |
| `paginate(page, n)` | `LIMIT n OFFSET (page-1)*n` (page is 1-based) | `page == 0` yields `ERR_ORM_LOOKUP_INVALID` |
| `Model.filter(**kw)` | Django-style lookups `eq, ne, lt, lte, gt, gte, in, is, like, ilike, regexp, between, contains` etc. via `__` | field names must exist, else `ERR_ORM_LOOKUP_INVALID`; never evaluated as SQL |

Golden rendering (SQLite dialect; the Vetra renderer's normative output): `PeeweeModelSelect::sql` of `User.select(User.id).where(User.name == "a").order_by(User.id.desc()).limit(5)` is `SELECT "t1"."id" FROM "user" AS "t1" WHERE ("t1"."name" = ?) ORDER BY "t1"."id" DESC LIMIT ?` with params `["a", 5]`.

## 3.5 Worked Example: Idempotent Upsert with Retry-Safe Transaction

```vetra
$async $fn:"record_visit"(PeeweeDatabase db, str page, u64 now_ms) -> Result[u64, DbError] {
    # visits(page PK, hits INTEGER, last_seen_ms INTEGER): one row per page, counters are bumped atomically
    $var: PeeweeModelInsert ins <- PeeweeModel::insert(&{ "page": page, "hits": 1, "last_seen_ms": now_ms })
        .on_conflict_update(Some(&["page"]), Some(&{ "hits": PeeweeFn::call("COALESCE", &[]) }), Some(&["last_seen_ms"]), None, None, None)
        .returning(&["hits"]);
    $var: $list[$dict[str, Any]] rows <- db.atomic_run(|| ins.dicts()).await?;
    $ret rows[0]["hits"].as_u64();
}
```

---

# 4. TORTOISE ORM PARITY (`$std::tortoise`, ASYNC-FIRST FOR FASTAPI/ASGI)

Surface triaged: `tortoise.Tortoise`, `tortoise.models.{Model, Manager}`, `tortoise.fields.*`, `tortoise.queryset.{QuerySet, ...}`, `tortoise.expressions.{Q, F, Subquery, Function, RawSQL, Case, When}`, `tortoise.functions.*`, `tortoise.signals`, `tortoise.transactions`, `tortoise.connection`, `tortoise.contrib.{pydantic, fastapi, test}`, Aerich CLI.

## 4.1 Core API

```vetra
$cls: "TortoiseQ"        { $static $method: "new"(&$list[TortoiseQ] children <- [], str join_type <- "AND") -> TortoiseQ; $mtd:"invert"($self_ref) -> TortoiseQ; }
$cls: "TortoiseF"        { $static $method: "new"(str name) -> TortoiseF; }
$cls: "TortoiseSubquery" { $static $method: "new"(TortoiseQuerySet queryset) -> TortoiseSubquery; }
$cls: "TortoisePrefetch" { $static $method: "new"(str relation, Option[TortoiseQuerySet] queryset <- None, Option[str] to_attr <- None) -> TortoisePrefetch; }

$cls: "TortoiseIntField"       { $field: bool pk; $field: bool null; }
$cls: "TortoiseBigIntField"    { $field: bool pk; }
$cls: "TortoiseCharField"      { $static $method: "new"(u32 max_length, bool unique <- false, bool index <- false) -> TortoiseCharField; }
$cls: "TortoiseTextField"      { $field: bool null; }
$cls: "TortoiseFloatField"     { $field: bool null; }
$cls: "TortoiseDecimalField"   { $static $method: "new"(u8 max_digits, u8 decimal_places) -> TortoiseDecimalField; }
$cls: "TortoiseBooleanField"   { $field: bool default; }
$cls: "TortoiseDatetimeField"  { $field: bool auto_now; $field: bool auto_now_add; }
$cls: "TortoiseUUIDField"      { $field: bool pk; }
$cls: "TortoiseJSONField"      { $field: bool null; }
$cls: "TortoiseForeignKeyField"{ $static $method: "new"(str model_name, Option[str] related_name <- None, str on_delete <- "CASCADE") -> TortoiseForeignKeyField; }
$cls: "TortoiseOneToOneField"  { $static $method: "new"(str model_name, Option[str] related_name <- None) -> TortoiseOneToOneField; }
$cls: "TortoiseManyToManyField"{ $static $method: "new"(str model_name, Option[str] related_name <- None, Option[str] through <- None) -> TortoiseManyToManyField; }
$cls: "TortoiseReverseRelation"[T] { $async $mtd:"all"($self_ref) -> Result[$list[T], DbError]; }
$cls: "TortoiseFields"         { $field: str module_ns; }

$cls: "TortoiseQuerySet" {
    $mtd:"filter"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"exclude"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"order_by"(&self, &$list[str] orderings) -> TortoiseQuerySet;
    $mtd:"limit"(&self, u64 limit) -> TortoiseQuerySet;
    $mtd:"offset"(&self, u64 offset) -> TortoiseQuerySet;
    $mtd:"select_related"(&self, &$list[str] fields) -> TortoiseQuerySet;
    $mtd:"prefetch_related"(&self, &$list[Any] args) -> TortoiseQuerySet;
    $mtd:"annotate"(&self, &$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"select_for_update"(&self, bool nowait <- false, bool skip_locked <- false) -> TortoiseQuerySet;
    $mtd:"only"(&self, &$list[str] fields) -> TortoiseQuerySet;
    $mtd:"distinct"(&self) -> TortoiseQuerySet;
    $async $mtd:"all"(&mut self) -> Result[$list[TortoiseModel], DbError];
    $async $mtd:"first"(&mut self) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"get"(&mut self) -> Result[TortoiseModel, NoResultFound];
    $async $mtd:"get_or_none"(&mut self) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"count"(&mut self) -> Result[u64, DbError];
    $async $mtd:"exists"(&mut self) -> Result[bool, DbError];
    $async $mtd:"values"(&mut self, &$list[str] fields) -> Result[$list[$dict[str, Any]], DbError];
    $async $mtd:"values_list"(&mut self, &$list[str] fields, bool flat <- false) -> Result[$list[Any], DbError];
    $async $mtd:"update"(&mut self, &$dict[str, Any] kwargs) -> Result[u64, DbError];
    $async $mtd:"delete"(&mut self) -> Result[u64, DbError];
}

$cls: "TortoiseManager" { $mtd:"get_queryset"($self_ref) -> TortoiseQuerySet; }

$cls: "TortoiseModel" {
    $static $field: TortoiseManager objects;
    $async $mtd:"save"(&mut self, Option[&$list[str]] update_fields <- None) -> Result[void, DbError];
    $async $mtd:"delete"(&mut self) -> Result[void, DbError];
    $async $mtd:"refresh_from_db"(&mut self, Option[&$list[str]] fields <- None) -> Result[void, DbError];
    $async $mtd:"fetch_related"(&mut self, &$list[str] args) -> Result[void, DbError];
    $static $async $method: "create"(&$dict[str, Any] kwargs) -> Result[TortoiseModel, DbError];
    $static $async $method: "get_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(TortoiseModel, bool), DbError];
    $static $async $method: "bulk_create"(&$list[TortoiseModel] objects, Option[u32] batch_size <- None) -> Result[void, DbError];
    $static $async $method: "bulk_update"(&$list[TortoiseModel] objects, &$list[str] fields) -> Result[void, DbError];
}

$cls: "Tortoise" {
    $static $async $method: "init"(Option[str] db_url <- None, Option[$dict[str, $list[str]]] modules <- None, Option[&$dict[str, Any]] config <- None) -> Result[void, DbError];
    $static $async $method: "generate_schemas"(bool safe <- true) -> Result[void, DbError];
    $static $async $method: "close_connections"() -> Result[void, DbError];
}

$cls: "TortoiseAerichCli" { $static $method: "migrate"() -> Result[u32, DbError]; $static $method: "upgrade"() -> Result[void, DbError]; }

$async $fn:"tortoise_in_transaction"(Option[str] connection_name <- None) -> Result[Box[dyn AsyncDbApiConnection], DbError];
$async $fn:"tortoise_atomic"(Option[str] connection_name <- None, fn() -> Any block) -> Result[Any, DbError];
```

## 4.2 Fields, Lookups, Functions, Signals, Contrib

```vetra
$enum: TortoiseOnDelete { CASCADE, RESTRICT, SET_NULL, SET_DEFAULT, NO_ACTION }

# field classes beyond the core set (all share pk, null, default, unique, index, description, validators, source_field, generated)
$cls: "TortoiseSmallIntField"  { $field: bool pk; }
$cls: "TortoiseDateField"      { $field: bool null; }
$cls: "TortoiseTimeField"      { $field: bool auto_now; $field: bool auto_now_add; }
$cls: "TortoiseTimeDeltaField" { $field: bool null; }
$cls: "TortoiseBinaryField"    { $field: bool null; }
$cls: "TortoiseCharEnumField"  { $static $method: "new"(str enum_type, u32 max_length <- 0u32) -> TortoiseCharEnumField; }
$cls: "TortoiseIntEnumField"   { $static $method: "new"(str enum_type) -> TortoiseIntEnumField; }

# lookups (field__lookup): exact, not, gt, gte, lt, lte, in, not_in, isnull, not_isnull, contains, icontains, startswith, istartswith,
# endswith, iendswith, iexact, range, search; JSON paths use field__key__subkey__lookup.
$enum: TortoiseLookup { Exact, Not, Gt, Gte, Lt, Lte, In, NotIn, IsNull, NotIsNull, Contains, IContains, StartsWith, IStartsWith, EndsWith, IEndsWith, IExact, Range, Search }

$cls: "TortoiseQExt" { $mtd:"and_"(&self, TortoiseQ other) -> TortoiseQ; $mtd:"or_"(&self, TortoiseQ other) -> TortoiseQ; $mtd:"negate"(&self) -> TortoiseQ; $mtd:"resolve_sql"(&self, str model) -> (str, $list[Any]); }
$cls: "TortoiseFunction" { $static $method: "new"(str name, &$list[Any] args) -> TortoiseFunction; $mtd:"over"(&self, Option[&$list[str]] partition_by <- None, Option[&$list[str]] order_by <- None) -> TortoiseFunction; }
$cls: "TortoiseRawSQL"   { $static $method: "new"(str sql) -> TortoiseRawSQL; }                         # no params: use TortoiseQuerySet::raw with params instead
$cls: "TortoiseCase"     { $static $method: "new"(&$list[(TortoiseQ, Any)] whens, Option[Any] default <- None) -> TortoiseCase; }
# tortoise.functions: Count, Sum, Min, Max, Avg, Coalesce, Concat, Length, Lower, Upper, Trim, Substring, Reverse, Now, Cast(by Function)
$fn:"tortoise_count"(Option[str] field <- None, bool distinct <- false) -> TortoiseFunction;
$fn:"tortoise_sum"(str field, bool distinct <- false) -> TortoiseFunction;
$fn:"tortoise_avg"(str field) -> TortoiseFunction;
$fn:"tortoise_min"(str field) -> TortoiseFunction;
$fn:"tortoise_max"(str field) -> TortoiseFunction;
$fn:"tortoise_coalesce"(str field, Any default) -> TortoiseFunction;
$fn:"tortoise_concat"(&$list[Any] parts) -> TortoiseFunction;

$cls: "TortoiseQuerySetExt" {
    $static $method: "for_model"(str model_name) -> TortoiseQuerySet;                              # queryset factory by registered model name
    $mtd:"try_filter"(&self, &$dict[str, Any] kwargs) -> Result[TortoiseQuerySet, DbError];        # validating form of filter: ERR_ORM_LOOKUP_INVALID on unknown field/lookup
    $mtd:"group_by"(&self, &$list[str] fields) -> TortoiseQuerySet;
    $mtd:"in_bulk"(&self, &$list[Any] id_list, Option[str] field_name <- None) -> $handle[Result[$dict[Any, TortoiseModel], DbError]];
    $mtd:"raw"(&self, str sql, Option[&$list[Any]] params <- None) -> TortoiseQuerySet;            # params bound, never interpolated
    $mtd:"using_db"(&self, str connection_name) -> TortoiseQuerySet;
    $mtd:"select_for_update"(&self, bool nowait <- false, bool skip_locked <- false, Option[&$list[str]] of_ <- None, bool no_key <- false) -> TortoiseQuerySet;
    $mtd:"sql"(&self) -> (str, $list[Any]);                                                      # COMPUTE
    $async $mtd:"explain"(&mut self) -> Result[Any, DbError];
    $async $mtd:"earliest"(&mut self, &$list[str] orderings) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"latest"(&mut self, &$list[str] orderings) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"aggregate"(&mut self, &$dict[str, TortoiseFunction] exprs) -> Result[$dict[str, Any], DbError];
    $async $mtd:"iterate"(&mut self, u32 chunk <- 1000u32) -> $stream[TortoiseModel];            # keyset cursor or server-side cursor; O(chunk) memory
}

$cls: "TortoiseModelExt" {
    $static $async $method: "update_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(TortoiseModel, bool), DbError];
    $static $async $method: "bulk_create_ex"(&$list[TortoiseModel] objects, Option[u32] batch_size <- None, bool ignore_conflicts <- false, Option[&$list[str]] update_fields <- None, Option[&$list[str]] on_conflict <- None) -> Result[$void, DbError];
    $static $async $method: "in_bulk"(&$list[Any] ids) -> Result[$dict[Any, TortoiseModel], DbError];
    $static $method: "describe"(bool serializable <- true) -> $dict[str, Any];
    $mtd:"clone"(&self, Option[Any] pk <- None) -> TortoiseModel;
    $async $mtd:"update_from_dict"(&mut self, &$dict[str, Any] data) -> Result[TortoiseModel, DbError];
    $async $mtd:"save_ex"(&mut self, Option[&$list[str]] update_fields <- None, Option[str] using_db <- None, bool force_create <- false, bool force_update <- false) -> Result[$void, DbError];
}

$cls: "TortoiseMeta" { $field: bool abstract; $field: Option[str] table; $field: Option[str] schema; $field: Option[str] table_description; $field: $list[$list[str]] unique_together; $field: $list[$list[str]] indexes; $field: $list[str] ordering; $field: Option[str] manager; $field: Option[str] app; }

# signals (decorator-style registration; handlers run as awaited tasks, in registration order)
$enum: TortoiseSignal { PreSave, PostSave, PreDelete, PostDelete }
$fn:"tortoise_on_signal"(TortoiseSignal sig, str model_cls, fn(TortoiseModel, bool created, Option[str] using_db, Option[$list[str]] update_fields) -> $handle[$void] handler) -> void;

# connections and routing
$cls: "TortoiseConnections" { $static $method: "get"(str alias) -> Result[Box[dyn AsyncDbApiConnection], DbError]; $static $method: "all"() -> $list[Box[dyn AsyncDbApiConnection]]; $static $async $method: "close_all"(bool discard <- false) -> Result[$void, DbError]; }
$fn:"tortoise_init_models"(&$list[str] module_paths, str app_label, bool _init_relations <- true) -> Result[$void, DbError];

# contrib
$fn:"tortoise_pydantic_model_creator"(str model_cls, Option[str] name <- None, Option[&$list[str]] exclude <- None, Option[&$list[str]] include <- None, bool exclude_readonly <- false, u8 max_recursion <- 3u8) -> Result[Any, DbError];   # -> $std::backend schema (FastAPI model)
$fn:"tortoise_register_fastapi"(Any app, Option[str] db_url <- None, Option[$dict[str, $list[str]]] modules <- None, bool generate_schemas <- false) -> Result[$void, DbError];

# Aerich: full command set
$cls: "TortoiseAerichCliExt" {
    $static $async $method: "init"(str tortoise_orm_cfg, str location <- "./migrations") -> Result[$void, DbError];
    $static $async $method: "init_db"(bool safe <- true) -> Result[$void, DbError];
    $static $async $method: "migrate_named"(Option[str] name <- None, bool empty <- false) -> Result[Option[str], DbError];
    $static $async $method: "upgrade_run"(bool in_transaction <- true) -> Result[$list[str], DbError];
    $static $async $method: "downgrade"(i32 version <- -1, bool delete <- false) -> Result[$list[str], DbError];
    $static $async $method: "heads"() -> Result[$list[str], DbError];
    $static $async $method: "history"() -> Result[$list[str], DbError];
    $static $async $method: "inspectdb"(Option[&$list[str]] tables <- None) -> Result[str, DbError];
}
```

> **PENDING CONVENTION (R2-G2-01, reused)**: `$stream[T]` (return type of `iterate`) is the async-iterator type documented in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) (read side of a bounded `$chan[T]` with an awaitable `next()`); no new gap is opened here. The `$iter[Any]` returned by Peewee's `iterator` is an awaited-per-chunk generator of the same shape.

> **PENDING CONVENTION (R2-B-07)**: `DbError::from_kind(OrmErrorKind)` / `DbErrorLike::kind()` attach the symbolic `OrmErrorKind` to the PEP 249 error family (std-db-library section 5B declares `kind()`; the constructor is proposed). C: `sqlite3_extended_errcode`; Java: `SQLException.getSQLState()`; Python: exception class hierarchy; Rust: `diesel::result::Error::DatabaseError(kind, info)`.

## 4.3 Semantics

| Feature | Tortoise behaviour | Vetra requirement |
| :--- | :--- | :--- |
| Lazy querysets | every chain method returns a *new* `QuerySet`; SQL built on `await` | querysets are immutable values; building is COMPUTE; awaiting is ASYNC |
| `get()` | raises `DoesNotExist` (0 rows) / `MultipleObjectsReturned` (>1) | `ERR_ORM_DOES_NOT_EXIST` / `ERR_ORM_MULTIPLE_OBJECTS`; `get_or_none` -> `None` on 0 rows still errors on >1 |
| `filter(a=1, b=2)` | ANDed lookups; `Q` combines with `&`, `|`, `~` | same; unknown field or lookup -> `ERR_ORM_LOOKUP_INVALID` |
| `select_related` | single JOIN for FK/O2O | one JOIN per relation, depth limit 5 |
| `prefetch_related` | additional queries per relation (`Prefetch` can filter and set `to_attr`) | 1 query per relation using `IN`, keys batched to the parameter cap |
| `bulk_create(ignore_conflicts, update_fields, on_conflict)` | multi-row `INSERT`, upsert on PostgreSQL/SQLite/MySQL | same; `update_fields` requires `on_conflict`; MySQL maps to `ON DUPLICATE KEY UPDATE` |
| `update_or_create` / `get_or_create` | select-then-write inside a transaction, retries on `IntegrityError` once | same; single retry, then `ERR_ORM_INTEGRITY_VIOLATION` |
| `in_transaction` / `atomic` | nested usage creates a savepoint (since 0.x) | same; the connection is pinned to the task; leaving by error rolls back to the savepoint |
| Model init | `Tortoise.init` resolves string relations (`"models.User"`) | unresolved relation -> `ERR_ORM_MODEL_NOT_REGISTERED` before any query |
| `auto_now` / `auto_now_add` | set on save/create in the app (UTC when `use_tz`) | clock read from `$std::time` monotonic-calibrated wall clock; tests inject a clock |

Golden rendering (PostgreSQL dialect): `User.filter(name__icontains="x").limit(3)` -> `SELECT "id","name" FROM "user" WHERE UPPER("name") LIKE UPPER($1) LIMIT 3` with params `["%x%"]` (`$n` placeholders on PostgreSQL, `?` elsewhere).

## 4.4 Worked Example: Async Order Placement with `select_for_update`

```vetra
$async $fn:"place_order"(u64 user_id, u64 sku_id, u32 qty) -> Result[u64, DbError] {
    $ret tortoise_atomic(None, || {
        # lock the stock row so concurrent buyers serialize on it
        $var: Option[TortoiseModel] stock <- TortoiseQuerySet::for_model("Stock")
            .filter(&{ "sku_id": sku_id }).select_for_update(false, false, None, false).first().await?;
        $var: TortoiseModel s <- stock.ok_or(DbError::from_kind(OrmErrorKind::ERR_ORM_DOES_NOT_EXIST))?;
        $if (s.get_u32("on_hand") < qty) { $ret Err(DbError::from_kind(OrmErrorKind::ERR_ORM_INTEGRITY_VIOLATION)); }
        TortoiseQuerySet::for_model("Stock").filter(&{ "sku_id": sku_id })
            .update(&{ "on_hand": TortoiseF::new("on_hand") - qty }).await?;       # F-expression: single UPDATE, no read-modify-write race
        $var: TortoiseModel o <- TortoiseModel::create(&{ "user_id": user_id, "sku_id": sku_id, "qty": qty }).await?;
        $ret Ok(o.get_u64("id"));
    }).await;
}
```

---

# 5. PONY ORM (GENERATOR-EXPRESSION AST -> SQL COMPILER)

Surface triaged: `pony.orm` (`Database`, `Entity`, attributes, `db_session`, `select`, `left_join`, `get`, `exists`, `delete`, aggregates, `raw_sql`, `desc`, `JOIN`, hooks, exceptions, serialization `to_dict`/`to_json`). In Vetra the generator expression is a *typed predicate closure* whose AST is captured at compile time; this replaces Pony's decompilation of CPython bytecode and carries identical semantics (membership in `entity.Set`, attribute chains compile to joins).

## 5.1 Core API

```vetra
# ==========================================
# A. Pony ORM ($std::pony): AST Translation of Generator Predicates into Parameterized SQL
# ==========================================
$cls: "PonyRequired"     [T] { $field: T value; }
$cls: "PonyOptional"     [T] { $field: Option[T] value; }
$cls: "PonyPrimaryKey"   [T] { $field: T value; bool auto; }
$cls: "PonySet"          [T] { $field: str reverse; $mtd:"add"(&mut self, T item) -> void; $mtd:"remove"(&mut self, T item) -> void; $mtd:"select"($self_ref, fn(&T) -> bool pred) -> PonyQuery[T]; }
$cls: "PonyCompositeKey"     { $static $method: "new"(&$list[str] attrs) -> PonyCompositeKey; }
$cls: "PonyJson"             { $field: Any data; }
$cls: "PonyPredicateExpr"    { $field: str ast_sql_ir; }

$cls: "PonyQuery"[T] {
    $mtd:"filter"(&self, fn(&T) -> bool pred) -> PonyQuery[T];
    $mtd:"order_by"(&self, &$list[Any] exprs) -> PonyQuery[T];
    $mtd:"limit"(&self, u64 limit, u64 offset <- 0u64) -> $list[T];
    $mtd:"page"(&self, u32 pagenum, u32 pagesize <- 10u32) -> $list[T];
    $mtd:"first"(&mut self) -> Option[T];
    $mtd:"get"(&mut self) -> Option[T];
    $mtd:"exists"(&mut self) -> bool;
    $mtd:"count"(&mut self) -> u64;
    $mtd:"sum"(&mut self) -> f64;
    $mtd:"avg"(&mut self) -> f64;
    $mtd:"for_update"(&self, bool nowait <- false) -> PonyQuery[T];
    $mtd:"prefetch"(&self, &$list[str] attrs) -> PonyQuery[T];
    $mtd:"to_sql"($self_ref) -> str;
}

$cls: "PonyEntity" {
    $mtd:"set"(&mut self, &$dict[str, Any] kwargs) -> void;
    $mtd:"delete"(&mut self) -> void;
    $mtd:"to_dict"($self_ref, Option[&$list[str]] only <- None, bool related_objects <- false) -> $dict[str, Any];
}

$cls: "PonyDatabase" {
    $mtd:"bind"(&mut self, str provider, str filename_or_host, bool create_db <- false) -> Result[void, DbOperationalError];
    $mtd:"generate_mapping"(&mut self, bool create_tables <- false, bool check_tables <- true) -> Result[void, DbError];
    $mtd:"execute"(&mut self, str sql, Option[&$dict[str, Any]] globals <- None) -> Result[Box[dyn DbApiCursor], DbError];
}

$fn:"pony_select"[T](fn(&T) -> Any gen_expr) -> PonyQuery[T];
$fn:"pony_left_join"[T](fn(&T) -> Any gen_expr) -> PonyQuery[T];
$fn:"pony_get"[T](str entity_cls, &$dict[str, Any] kwargs) -> Option[T];
$fn:"pony_delete"[T](fn(&T) -> Any gen_expr) -> u64;
$fn:"pony_commit"() -> Result[void, DbError];
$fn:"pony_rollback"() -> void;
$fn:"pony_flush"() -> Result[void, DbError];
$fn:"pony_show"(Any entity_or_instance) -> str;
$fn:"pony_db_session"(fn() -> Any work, bool optimistic <- true, u8 retry <- 0u8) -> Result[Any, DbError];
```

## 5.2 Entities, Attributes, Hooks, Exceptions

```vetra
$cls: "PonyDiscriminator" [T] { $field: T value; }                       # single-table inheritance column
$cls: "PonyAttributeOptions" {
    $field: bool unique; $field: bool index; $field: Option[Any] default; $field: Option[str] sql_default;
    $field: Option[str] sql_type; $field: bool nullable; $field: bool lazy; $field: Option[str] column;
    $field: Option[$list[str]] columns; $field: Option[str] reverse; $field: bool cascade_delete;
    $field: bool volatile; $field: bool auto; $field: Option[u32] size; $field: Option[u32] max_len;
    $field: Option[u8] precision; $field: Option[u8] scale; $field: Option[Any] min; $field: Option[Any] max;
    $field: Option[str] fk_name; $field: Option[str] table;
}

$cls: "PonyEntityExt" {
    $static $method: "select_by_sql"(str sql, Option[&$dict[str, Any]] globals <- None) -> $list[PonyEntity];
    $static $method: "get_by_sql"(str sql, Option[&$dict[str, Any]] globals <- None) -> Option[PonyEntity];
    $static $method: "select_random"(u32 limit) -> $list[PonyEntity];
    $static $method: "get_for_update"(&$dict[str, Any] kwargs) -> Option[PonyEntity];
    $static $method: "exists"(&$dict[str, Any] kwargs) -> bool;
    $mtd:"load"(&mut self, Option[&$list[str]] attrs <- None) -> void;                           # fetch lazy attributes
    $mtd:"flush"(&mut self) -> Result[$void, DbError];
    $mtd:"get_pk"($self_ref) -> Any;
    $mtd:"before_insert"(&mut self) -> void;      # hooks, overridable
    $mtd:"after_insert"(&mut self) -> void;
    $mtd:"before_update"(&mut self) -> void;
    $mtd:"after_update"(&mut self) -> void;
    $mtd:"before_delete"(&mut self) -> void;
    $mtd:"after_delete"(&mut self) -> void;
}

$cls: "PonyQueryExt"[T] {
    $mtd:"where"(&self, fn(&T) -> bool pred) -> PonyQuery[T];
    $mtd:"random"(&self, u32 limit) -> $list[T];
    $mtd:"fetch"(&mut self, Option[u64] limit <- None, u64 offset <- 0u64) -> $list[T];
    $mtd:"min"(&mut self) -> Option[Any];
    $mtd:"max"(&mut self) -> Option[Any];
    $mtd:"group_concat"(&mut self, str sep <- ",", bool distinct <- false) -> str;
    $mtd:"distinct"(&self) -> PonyQuery[T];
    $mtd:"without_distinct"(&self) -> PonyQuery[T];
    $mtd:"show"(&self) -> str;                       # result table as text
    $mtd:"delete"(&mut self, bool bulk <- false) -> u64;   # bulk=true: single DELETE, no hooks, no identity-map update
}

# session options and database providers
$struct: PonySessionOptions { u8 retry; bool immediate; bool ddl; bool serializable; bool strict; bool optimistic; bool sql_debug; bool show_values; }
$enum:   PonyProvider { Sqlite, MySql, Postgres, Oracle, Cockroach }

# exceptions of pony.orm.core, mapped (kind carries the Vetra error code)
# ObjectNotFound -> ERR_ORM_DOES_NOT_EXIST, MultipleObjectsFoundError/TooManyObjectsFoundError -> ERR_ORM_MULTIPLE_OBJECTS,
# OptimisticCheckError -> ERR_ORM_OPTIMISTIC_LOCK_FAIL, UnrepeatableReadError -> ERR_ORM_UNREPEATABLE_READ,
# ConstraintError/IntegrityError -> ERR_ORM_INTEGRITY_VIOLATION, DatabaseSessionIsOver -> ERR_ORM_SESSION_OVER,
# TransactionError (no session) -> ERR_ORM_TRANSACTION_REQUIRED, MappingError/ERDiagramError -> ERR_ORM_MAPPING_INVALID,
# schema check_tables mismatch -> ERR_ORM_SCHEMA_DRIFT
```

## 5.3 Semantics

| Feature | Pony behaviour | Vetra requirement |
| :--- | :--- | :--- |
| `select(c for c in Customer if c.age > 18)` | AST translated to `SELECT ... FROM customer c WHERE c.age > ?` with parameters from the closure's captured values | the closure's AST is captured at build time; captured values are bound parameters; unsupported constructs are a *compile* error (`E5xxx` family of the macro engine), not a runtime failure |
| Identity map | one entity instance per primary key per `db_session` | same; `ERR_ORM_SESSION_OVER` when touching an entity after its session ended |
| `db_session` | wraps a transaction; commit at exit, rollback on error; `retry=N` retries on `TransactionError` / `OptimisticCheckError` / `UnrepeatableReadError` | retries re-run the *whole* closure; closure must be idempotent apart from the DB; `retry` capped at 10 |
| Optimistic checks | before updating, Pony adds `WHERE` conditions on the old values of modified attributes (`optimistic=True`), failing with `OptimisticCheckError` | same; per-attribute opt-out via `volatile` |
| Lazy attributes | `LongStr`, `Json`, `lazy=True` load on access | the awaited load happens on first access inside the session; a detached read is `ERR_ORM_SESSION_OVER` |
| `Set` attributes | collection with `add`, `remove`, `count`, `select`, `is_empty`, `load`, `clear`; many-to-many creates a link table | link table name `<e1>_<e2>`, columns `<e1>` and `<e2>` unless `table`/`column` given |
| `flush()` | sends pending INSERT/UPDATE/DELETE without committing | same; identity map keeps dirty tracking |
| `delete(bulk=True)` | single `DELETE ... WHERE` bypassing hooks/cascade in memory | same; documented hazard |
| `Query.order_by(desc(x))` | `ORDER BY x DESC` | `desc` is a COMPUTE helper |
| `exists(...)` | `SELECT 1 ... LIMIT 1` | same |

Golden rendering (PostgreSQL): `select(c.name for c in Customer if c.age > 18 and c.country == x).order_by(desc(Customer.id)).limit(10)` with `x = "DE"` -> `SELECT "c"."name" FROM "customer" "c" WHERE "c"."age" > $1 AND "c"."country" = $2 ORDER BY "c"."id" DESC LIMIT 10` params `[18, "DE"]`.

## 5.4 Worked Example: Typed Predicate Query and Optimistic Update with Retry

```vetra
$async $fn:"promote_active_customers"(PonyDatabase db, u32 min_orders) -> Result[u64, DbError] {
    $ret pony_db_session(|| {
        # captured min_orders becomes a bound parameter; c.orders is a Set, count() compiles to a correlated COUNT
        $var: $list[Any] rows <- pony_select(|c: &Customer| c.status == "active" && c.orders.count() >= min_orders).fetch(Some(500), 0)?;
        $var: u64 n <- 0u64;
        $for c in rows { c.set(&{ "status": "vip" }); n <- n + 1u64; }       # optimistic check adds WHERE status = 'active'
        $ret Ok(n);
    }, true, 3u8).await;                                                    # optimistic=true, retry up to 3 times
}
```

---

# 6. SQLOBJECT (CLASSIC ACTIVE RECORD)

Surface triaged: `sqlobject.{SQLObject, sqlhub, col, joins, sqlbuilder, dbconnection, events, inheritance, versioning}` and the `sqlobject-admin` tool.

## 6.1 Core API

```vetra
# B. SQLObject ($std::sqlobject): Classic Table-to-Class Active Record ORM
# ==========================================
$cls: "SqlHub"                 { $mtd:"set_thread_connection"(&mut self, Box[dyn DbApiConnection] conn) -> void; $mtd:"get_connection"($self_ref) -> Box[dyn DbApiConnection]; }
$cls: "StringCol"              { $static $method: "new"(Option[u32] length <- None, bool unique <- false) -> StringCol; }
$cls: "IntCol"                 { $field: Option[i64] default_val; }
$cls: "FloatCol"               { $field: Option[f64] default_val; }
$cls: "BoolCol"                { $field: bool default_val; }
$cls: "DateTimeCol"            { $field: Option[str] default_val; }
$cls: "ForeignKeyCol"          { $static $method: "new"(str foreign_key_cls, Option[str] cascade <- None) -> ForeignKeyCol; }
$cls: "MultipleJoin"           { $static $method: "new"(str other_cls) -> MultipleJoin; }
$cls: "RelatedJoin"            { $static $method: "new"(str other_cls, Option[str] intermediate_table <- None) -> RelatedJoin; }
$cls: "SQLObjectSelectResults" { $mtd:"filter"($self_ref, Any condition) -> SQLObjectSelectResults; $mtd:"orderBy"($self_ref, str col) -> SQLObjectSelectResults; $mtd:"limit"($self_ref, u64 count) -> $list[SQLObject]; $mtd:"count"($self_ref) -> u64; }

$cls: "SQLObject" {
    $static $method: "createTable"(bool ifNotExists <- true) -> Result[void, DbError];
    $static $method: "dropTable"(bool ifExists <- true) -> Result[void, DbError];
    $static $method: "select"(Option[Any] clause <- None, Option[str] orderBy <- None) -> SQLObjectSelectResults;
    $static $method: "get"(i64 id) -> Result[SQLObject, NoResultFound];
    $mtd:"set"(&mut self, &$dict[str, Any] kwargs) -> Result[void, DbError];
    $mtd:"sync"(&mut self) -> Result[void, DbError];
    $mtd:"destroySelf"(&mut self) -> Result[void, DbError];
}

$fn:"connection_for_uri"(str uri, bool debug <- false) -> Result[Box[dyn DbApiConnection], DbOperationalError];
$fn:"so_and"(&$list[Any] args) -> Any;
$fn:"so_or"(&$list[Any] args) -> Any;
$fn:"so_not"(Any expr) -> Any;
$fn:"so_like"(str field, str pattern) -> Any;
$fn:"so_in"(str field, &$list[Any] seq) -> Any;
```

## 6.2 Columns, SQLBuilder, Events, Inheritance

```vetra
# column classes beyond the core set (options: dbName, notNull, default, alternateID, unique, sqlType, validator, forceDBName)
$cls: "UnicodeCol"    { $static $method: "new"(Option[u32] length <- None, Option[str] varchar <- None) -> UnicodeCol; }
$cls: "BigIntCol"     { $field: Option[i64] default_val; }
$cls: "SmallIntCol"   { $field: Option[i16] default_val; }
$cls: "TinyIntCol"    { $field: Option[i8] default_val; }
$cls: "DecimalCol"    { $static $method: "new"(u8 size, u8 precision) -> DecimalCol; }
$cls: "CurrencyCol"   { $field: Option[str] default_val; }                       # DECIMAL(10,2)
$cls: "DateCol"       { $field: Option[str] default_val; }
$cls: "TimeCol"       { $field: Option[str] default_val; }
$cls: "TimestampCol"  { $field: Option[str] default_val; }
$cls: "EnumCol"       { $static $method: "new"(&$list[str] enum_values) -> EnumCol; }
$cls: "SetCol"        { $field: Option[$list[str]] default_val; }
$cls: "BLOBCol"       { $field: Option[$buf[u8]] default_val; }
$cls: "PickleCol"     { $field: bool deprecated_unsafe; }                         # N-A: refused (arbitrary object deserialization); loads only through JSONCol
$cls: "JSONCol"       { $field: Option[Any] default_val; }
$cls: "SingleJoin"    { $static $method: "new"(str other_cls) -> SingleJoin; }
$cls: "DatabaseIndex" { $static $method: "new"(&$list[str] columns, bool unique <- false) -> DatabaseIndex; }

$cls: "SqlMeta" {
    $field: Option[str] table; $field: Option[str] id_name; $field: str id_type;        # "int" | "str" | "BigInt"
    $field: Option[str] id_sequence; $field: str style;                                 # naming style: mixedCase<->underscore
    $field: bool lazy_update; $field: bool cache_values; $field: Option[str] default_order;
    $field: $list[str] create_sql; $field: bool expired;
}

$cls: "SQLObjectExt" {
    $static $method: "selectBy"(&$dict[str, Any] kwargs) -> SQLObjectSelectResults;
    $static $method: "deleteBy"(&$dict[str, Any] kwargs) -> Result[u64, DbError];
    $static $method: "deleteMany"(Option[Any] where_ <- None) -> Result[u64, DbError];
    $static $method: "tableExists"() -> Result[bool, DbError];
    $static $method: "clearTable"() -> Result[$void, DbError];
    $static $method: "createTableSQL"() -> $list[str];                                  # COMPUTE; DDL text, one entry per statement
    $static $method: "dropTableSQL"() -> str;
    $mtd:"syncUpdate"(&mut self) -> Result[$void, DbError];                              # flush lazyUpdate
    $mtd:"expire"(&mut self) -> void;
    $mtd:"id"($self_ref) -> i64;
    $mtd:"sqlmeta"($self_ref) -> SqlMeta;
}

$cls: "SQLObjectSelectResultsExt" {
    $mtd:"distinct"($self_ref) -> SQLObjectSelectResults;
    $mtd:"reversed"($self_ref) -> SQLObjectSelectResults;
    $mtd:"getOne"(&mut self, Option[SQLObject] default <- None) -> Result[SQLObject, DbError];
    $mtd:"sum"(&mut self, str col) -> Result[Option[Any], DbError];
    $mtd:"min"(&mut self, str col) -> Result[Option[Any], DbError];
    $mtd:"max"(&mut self, str col) -> Result[Option[Any], DbError];
    $mtd:"avg"(&mut self, str col) -> Result[Option[Any], DbError];
    $mtd:"throughTo"($self_ref, str attr) -> SQLObjectSelectResults;
    $mtd:"lazyColumns"($self_ref, bool on <- true) -> SQLObjectSelectResults;
    $mtd:"sql"($self_ref) -> str;
}

# SQLBuilder: expression namespace Model.q.<column>, operators and statements
$cls: "SqlBuilderExpr" { $static $method: "col"(str model, str column) -> SqlBuilderExpr; }
$fn:"so_contains_string"(str field, str s) -> Any;      # CONTAINSSTRING: LIKE '%s%' with % and _ escaped
$fn:"so_starts_with"(str field, str s) -> Any;
$fn:"so_ends_with"(str field, str s) -> Any;
$fn:"so_rlike"(str field, str pattern) -> Any;
$fn:"so_func"(str name, &$list[Any] args) -> Any;
$fn:"so_left_join"(str table, Any on) -> Any;
$fn:"so_inner_join"(str table, Any on) -> Any;
$fn:"so_select"(&$list[Any] items, Option[Any] where_ <- None, Option[str] order_by <- None, Option[u64] limit <- None) -> str;
$fn:"so_insert"(str table, &$dict[str, Any] values) -> (str, $list[Any]);
$fn:"so_update"(str table, &$dict[str, Any] values, Any where_) -> (str, $list[Any]);
$fn:"so_delete"(str table, Any where_) -> (str, $list[Any]);
$fn:"so_sqlrepr"(Any expr, str dialect) -> str;           # renders with parameters INLINED and escaped: debug/log only, never for execution (section 12)

# events (sqlobject.events): row lifecycle signals
$enum: SqlObjectEvent { RowCreate, RowCreated, RowUpdate, RowUpdated, RowDestroy, RowDestroyed, ClassCreate, ClassCreated }
$fn:"so_listen"(SqlObjectEvent ev, str cls, fn(Any) -> void handler) -> void;

# inheritance / versioning / admin
$cls: "InheritableSQLObject" { $field: Option[str] child_name; $mtd:"get_child"(&mut self) -> Result[SQLObject, DbError]; }
$cls: "SqlObjectVersioning"  { $static $method: "new"(Option[str] suffix <- None) -> SqlObjectVersioning; $mtd:"versions"(&mut self) -> Result[$list[SQLObject], DbError]; $mtd:"restore"(&mut self, i64 version_id) -> Result[$void, DbError]; }
$cls: "SqlObjectAdmin" {
    $static $async $method: "create"(&$list[str] classes, bool if_not_exists <- true) -> Result[$void, DbError];
    $static $method: "sql"(&$list[str] classes) -> $list[str];                         # print DDL
    $static $async $method: "status"(&$list[str] classes) -> Result[$list[str], DbError];   # model vs. database drift
    $static $async $method: "upgrade"(str dir) -> Result[$list[str], DbError];
    $static $async $method: "record"(str dir, &$list[str] classes) -> Result[$void, DbError];
}
```

## 6.3 Semantics

| Feature | SQLObject behaviour | Vetra requirement |
| :--- | :--- | :--- |
| Implicit `id` | autoincrement integer primary key named `id` | `idType` `int`, `str` or `BigInt`; changing it is a model-declaration decision |
| Column naming | Python `mixedCase` attribute <-> `mixed_case` column (`style`) | same default style; explicit `dbName` wins |
| Attribute set | `obj.name = x` issues an immediate `UPDATE` unless `lazyUpdate` | same; with `lazyUpdate` the write happens at `syncUpdate()` / transaction commit |
| Caching | per-connection instance cache keyed by id (`cacheValues` caches column values) | cache is weak-reference style: an instance is evicted when unreferenced; `expire()` forces a reload |
| `select(clause)` | lazy `SQLObjectSelectResults`; `Model.q.col` builds SQLBuilder expressions; plain strings in `clause` are *raw SQL* | plain-string clauses are rejected unless wrapped in `PeeweeSql`-style `so_raw(sql, params)` bound params (`ERR_ORM_RAW_SQL_REJECTED`) |
| `selectBy(**kw)` | equality conditions ANDed | same |
| `connectionForURI` | schemes `sqlite`, `mysql`, `postgres`/`postgresql`, `firebird`, `maxdb`, `sybase`, `mssql` | Vetra supports `sqlite`, `mysql`, `postgres`/`postgresql`; Firebird/MaxDB/Sybase/MSSQL N-A (no driver in `std-db`) |
| Transactions | `conn.transaction()` object with `commit()`, `rollback()`, `begin()`; `sqlhub.doInTransaction(fn)` | awaited; leaving the scope without commit rolls back |

## 6.4 Worked Example: Related Joins and a Lazy-Update Batch

```vetra
$async $fn:"tag_posts_batch"(SqlHub hub, &$list[i64] post_ids, str tag_name) -> Result[u64, DbError] {
    $var: Box[dyn DbApiConnection] conn <- hub.get_connection();
    $var: u64 touched <- 0u64;
    $for pid in post_ids {
        $var: SQLObject post <- SQLObject::get(pid)?;                     # Post: StringCol title; RelatedJoin tags
        post.set(&{ "title": post.get_str("title").trim() })?;   # lazyUpdate=true: buffered, one UPDATE at sync
        touched <- touched + 1u64;
    }
    $ret Ok(touched);
}
```

---

# 7. SHARED RUNTIME: POOLS, TRANSACTIONS, IDENTITY MAP / UNIT-OF-WORK FSM, LOADING STRATEGIES, QUERY COMPILATION

## 7.1 Pooling

Every ORM obtains connections from the `std-db` pool. Peewee's `PeeweePooledDatabase`, Tortoise's per-alias async pool, Pony's provider pool and SQLObject's `SqlHub` are all views of one `OrmPool` (min/max size, `stale_timeout`, `acquire_timeout`, `max_lifetime`, `health_check_sql`). Exhaustion fails after `acquire_timeout` with `ERR_ORM_POOL_EXHAUSTED` (never blocks indefinitely unless the timeout is `None`); a stale connection (server closed, `57P01`/`2006`/`2013`/`08006`) is replaced once transparently when the statement had not started, else `ERR_ORM_STALE_CONNECTION`.

## 7.2 Transactions and Savepoints

Transaction semantics common to all four: outermost scope = `BEGIN`, nested scope = `SAVEPOINT orm_sp_N` with `ROLLBACK TO SAVEPOINT` on error and `RELEASE SAVEPOINT` on success (SQLite honours savepoints inside an explicit transaction only; the renderer emits `BEGIN` implicitly when needed). Isolation level defaults to the backend default (`READ COMMITTED` PostgreSQL, `REPEATABLE READ` MySQL InnoDB, serializable single-writer SQLite) and is selectable per scope. A closure that returns `Err` rolls back; a panic/trap rolls back and propagates. `commit` is awaited and may fail (deferred constraints, serialization failure `40001`): the error is `ERR_ORM_INTEGRITY_VIOLATION` or the driver's `DbOperationalError`, never swallowed.

## 7.3 Identity Map and Unit-of-Work FSM

Pony's session identity map and SQLObject's per-connection cache implement the FSM below; Peewee and Tortoise instances are plain value objects whose dirty tracking (`dirty_fields`, `only_save_dirty`, `update_fields`) follows the same `clean -> dirty -> flushing -> clean` cycle without a shared map.

```vetra
$struct: $state_orm_transient     { $id: 0; str orm_flavor; }
$struct: $state_orm_cached_clean  { $id: 1; str identity_key; }
$struct: $state_orm_dirty_tracked { $id: 2; u32 modified_field_count; }
$struct: $state_orm_flushing_sql  { $id: 3; str sql_kind; }
$struct: $state_orm_evicted       { $id: 4; str identity_key; }

$stmac: ($name <- "orm_unit_of_work_and_identity_map_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_orm_transient;
    $transition: ($from <- &$state_orm_transient,     $to <- &$state_orm_flushing_sql,  $guard <- (save_or_create_called == true)) { $current_state <- &$state_orm_flushing_sql; }
    $transition: ($from <- &$state_orm_flushing_sql,  $to <- &$state_orm_cached_clean,  $guard <- (db_commit_ok == true)) { $current_state <- &$state_orm_cached_clean; }
    $transition: ($from <- &$state_orm_cached_clean,  $to <- &$state_orm_dirty_tracked, $guard <- (attr_set == true)) { $current_state <- &$state_orm_dirty_tracked; }
    $transition: ($from <- &$state_orm_dirty_tracked, $to <- &$state_orm_flushing_sql,  $guard <- (flush_or_save_called == true)) { $current_state <- &$state_orm_flushing_sql; }
    $transition: ($from <- &$state_orm_cached_clean,  $to <- &$state_orm_evicted,       $guard <- (session_end_or_deleted == true)) { $current_state <- &$state_orm_evicted; }
}
```

## 7.4 Loading Strategies (N+1 control)

| Strategy | Peewee | Tortoise | Pony | SQLObject | Queries for N parents, R relations |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Lazy (default) | attribute access issues a query | explicit `fetch_related` needed (no implicit lazy load) | lazy `Set`/relationship loads inside session | attribute access issues a query | 1 + N * R |
| Join | `join(...)` + `.objects()` / `select(...)` over joined models | `select_related` | attribute chains in the generator compile to joins | `join=` argument / `throughTo` | 1 |
| Batched `IN` | `prefetch` | `prefetch_related` | `Query.prefetch` | none (use `RelatedJoin` + one select) | 1 + R |

Rule: a lazy access in a loop of more than `orm.n_plus_one_warn` (default 20) iterations emits a `$trace` warning in debug builds with the call site; it is never an error.

## 7.5 Query Compilation Pipeline

`OrmQueryIr` (typed AST: `Select{cols, from, joins, where, group, having, order, limit, offset, lock, ctes, windows}`, `Insert{table, rows|select, conflict, returning}`, `Update`, `Delete`, `Raw{sql, params}`) is built by the front-ends (operator overloads, lookups, closures, SQLBuilder), simplified (constant folding, `x IN ()` -> `FALSE`, `NOT NOT`), then rendered by a dialect printer that handles: identifier quoting (`"`, backtick), placeholder style (`?`, `%s`, `$n`, `:n`), `LIMIT/OFFSET` vs `FETCH FIRST`, `RETURNING` support, `ON CONFLICT` vs `ON DUPLICATE KEY`, boolean literals, `ILIKE` emulation, and JSON path operators. The printer is COMPUTE and deterministic (same IR + dialect = same bytes), so SQL text is golden-testable.

---

# 8. OTHER ORM FAMILIES: PARITY & MIGRATION

The following ORMs are *not* re-specified here; each row says where Vetra covers the concept or why it is not provided.

| Upstream | Key concepts | Vetra coverage |
| :--- | :--- | :--- |
| SQLAlchemy 2.x ORM/Core | `Session`, unit of work, `relationship`, loader options, `select()` | [`std-db-sqlalchemy-library.md`](std-db-sqlalchemy-library.md) |
| Django ORM | `QuerySet`, `Manager`, `Q`/`F`, migrations | [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) |
| Hibernate / JPA | `EntityManager`, JPQL/Criteria, first/second-level cache, `@Version`, lazy proxies | concept map: `EntityManager` = Pony `db_session`/SQLAlchemy `Session`; `@Version` = Pony optimistic check; JPQL string queries N-A (typed closures/IR replace string query languages); second-level cache N-A (use `$std::cache`) |
| Diesel (Rust) | compile-time schema DSL, `Queryable`/`Insertable`, `table!` | typed IR front-end is the closure/lookup builders; compile-time schema checking provided by the `$stmac`-free model macros of [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md); `diesel migration` = Aerich/`playhouse.migrate` role |
| SeaORM (Rust) | `EntityTrait`, `ActiveModel`, async, `Select`/`Insert` builders | closest: Tortoise (`TortoiseModel`, awaited querysets); `ActiveModel` set/unchanged/not-set tri-state = Peewee `dirty_fields` + `update_fields` |
| Ent (Go) | schema as code, graph traversal, hooks, privacy policies | traversal = `select_related`/joins; hooks = signals; privacy policies N-A at ORM level (use RBAC in `std-backend`) |
| GORM (Go) | `db.Where().Find()`, associations, hooks, `AutoMigrate` | `Where` = filters; hooks = signals/Pony hooks; `AutoMigrate` = `generate_schemas` / `create_tables` (non-destructive create only) |
| ActiveRecord (Ruby) | migrations DSL, scopes, callbacks, `includes` (N+1 control), STI | `includes` = prefetch strategies (7.4); STI = `PonyDiscriminator`/`InheritableSQLObject`; migrations DSL N-A (Aerich/migrate ops) |
| jOOQ / SQLDelight | codegen from schema, type-safe SQL | `peewee_generate_models` / `peewee_pwiz` (schema -> models) |

---

# 9. END-TO-END MULTI-ORM EXAMPLE

```vetra
at $env:$path::$default <- "std.orm" get { "PeeweeSqliteDatabase", "Tortoise", "PonyDatabase" }

$async $fn:"multi_orm_showcase"() -> Result[$void, DbError] {
    $var: PeeweeSqliteDatabase pw_db <- PeeweeSqliteDatabase::new("peewee.sqlite", None);
    pw_db.connect(true)?;
    Tortoise::init(Some("sqlite://tortoise.db"), None, None).await?;
    Tortoise::generate_schemas(true).await?;
    Tortoise::close_connections().await?;
    $ret Ok(());
}
```

The same logical operation ("insert a user unless the email exists, then return its id") across the four libraries is one upsert in Peewee (`on_conflict_update` + `returning`), `get_or_create` in Tortoise, an `@db_session` `get(...)`-or-construct in Pony, and `selectBy(email=...)` + create in SQLObject; only the upsert forms are race-free without an enclosing serializable transaction.

---

# 10. ERROR TAXONOMY (`OrmErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OrmErrorKind` -> `@error_band("E8500..E8519")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start (absolute discriminants); band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is now 20 of 20 used (first six variants previously spelled `DoesNotExist`...`OptimisticLockFail`, codes unchanged); further variants need a registry band extension (gap R2-B-06). Driver-level failures stay the PEP 249 structs of [`std-db-library.md`](std-db-library.md) section 5B and are wrapped, not re-coded.

```vetra
@error_band("E8500..E8519")
$enum: OrmErrorKind : u16 {
    ERR_ORM_DOES_NOT_EXIST            = 8500,   # get() / get_or_none() found 0 matching rows
    ERR_ORM_MULTIPLE_OBJECTS          = 8501,   # get() matched > 1 rows where unique row expected
    ERR_ORM_INTEGRITY_VIOLATION       = 8502,   # UNIQUE / FK / NOT NULL violation on save()/create(); also deferred-constraint failure at commit
    ERR_ORM_TRANSACTION_REQUIRED      = 8503,   # Pony db_session or Tortoise in_transaction() context missing
    ERR_ORM_MIGRATION_CONFLICT        = 8504,   # Aerich/Peewee schema migration version divergence
    ERR_ORM_OPTIMISTIC_LOCK_FAIL      = 8505,   # Version column / old-value mismatch on concurrent update
    ERR_ORM_STALE_CONNECTION          = 8506,   # connection dropped mid-statement; not auto-retried
    ERR_ORM_MODEL_NOT_REGISTERED      = 8507,   # unresolved relation / model used before Tortoise.init / generate_mapping
    ERR_ORM_MAPPING_INVALID           = 8508,   # duplicate field, cyclic or unmatched reverse relation, bad composite key (Pony MappingError)
    ERR_ORM_LOOKUP_INVALID            = 8509,   # unknown field or lookup suffix, page == 0, conflict-update without target
    ERR_ORM_RAW_SQL_REJECTED          = 8510,   # raw SQL fragment built by string interpolation or containing unbound literals in strict mode
    ERR_ORM_POOL_EXHAUSTED            = 8511,   # no connection within acquire_timeout
    ERR_ORM_DEFERRED_FK_UNRESOLVED    = 8512,   # PeeweeDeferredForeignKey.set_model never called
    ERR_ORM_SESSION_OVER              = 8513,   # entity touched after its db_session / connection ended or from another task
    ERR_ORM_UNREPEATABLE_READ         = 8514,   # Pony UnrepeatableReadError: row changed between reads in one session
    ERR_ORM_VALIDATION                = 8515,   # field validator / max_length / enum membership failed before SQL was sent
    ERR_ORM_SCHEMA_DRIFT              = 8516,   # check_tables / sqlobject-admin status found model != database
    ERR_ORM_UNSUPPORTED_BACKEND_FEATURE = 8517, # RETURNING/DISTINCT ON/ON CONFLICT form not available on this dialect or version
    ERR_ORM_BULK_PARTIAL_FAILURE      = 8518,   # bulk_create/bulk_update chunk failed after earlier chunks committed (outside one transaction)
    ERR_ORM_SAVEPOINT_INVALID         = 8519    # release/rollback of an unknown or already released savepoint
}
```

---

# 11. EDGE CASES & NORMATIVE BEHAVIOURS

| Case | Required Behavior |
| :--- | :--- |
| N+1 query prevention | Use `prefetch()` (Peewee) / `prefetch_related()` (Tortoise) / `Query.prefetch` (Pony) to batch-load relations in 1 + R queries (`IN (...)`) |
| `get_or_create` race condition | Wraps `INSERT ... ON CONFLICT` / savepoint retry so concurrent callers do not fail with `ERR_ORM_INTEGRITY_VIOLATION` (single retry) |
| `atomic()` nested blocks | Outer `atomic()` starts `BEGIN`; inner `atomic()` creates `SAVEPOINT`; error rolls back to savepoint only |
| Unbounded `all()` on large tables | Use `.iterator(chunk)` / `iterate(chunk)` / keyset pagination to stream in O(chunk) RAM |
| `OFFSET` pagination on changing data | Rows can repeat or be skipped between pages; `paginate` documents this and recommends keyset (`WHERE (k) > (?)`) for feeds |
| `bulk_create` over the parameter cap | chunks automatically (SQLite 32766 parameters from 3.32.0, 999 before; PostgreSQL 65535 bind parameters per statement; MySQL 65535 placeholders); if chunks commit independently and a later one fails -> `ERR_ORM_BULK_PARTIAL_FAILURE` unless wrapped in one transaction |
| `bulk_update` on rows with different value sets | one `UPDATE ... CASE WHEN` per chunk; empty `fields` -> `ERR_ORM_VALIDATION` |
| `NULL` comparison | `field == None` renders `IS NULL`, `field != None` renders `IS NOT NULL`; `IN ()` with an empty list renders a constant-false predicate, not a syntax error |
| Time zones | `DateTimeField` stores naive UTC unless `use_tz`; Vetra never reads the host local zone implicitly |
| Decimal | `DECIMAL(p,s)` mapped to `$std::decimal`, never `f64`; SQLite stores as `TEXT`/`NUMERIC` and rounds on read to scale `s` |
| Unique index on nullable column | PostgreSQL/SQLite allow multiple NULLs; MySQL InnoDB too; SQL Server (not supported) does not |
| Detached entity access (Pony) | `ERR_ORM_SESSION_OVER`, never a stale silent read |
| SQLite `for_update` | no-op (database-level write lock); documented difference, not an error |
| Model with composite primary key | `get_id()` returns a tuple; `get_by_id` takes a tuple; `save()` issues `UPDATE ... WHERE (a, b) = (?, ?)` |

---

# 12. SECURITY NOTES

- **SQL injection**: values are always bound parameters. The only injection surface is *raw fragments*: `PeeweeSql`, `TortoiseRawSQL`, `raw_sql`, plain string `clause` in SQLObject and identifier arguments (`order_by("name; DROP")`). In the default (`strict_sql`) profile, raw fragments must be compile-time string constants (`$const str`) with explicit `params`; a runtime-built string is `ERR_ORM_RAW_SQL_REJECTED`. Identifier arguments are validated against the model's field set (allow-list), never quoted from user text.
- **`so_sqlrepr`** (SQLObject `sqlrepr`) inlines values for logging only; executing its output is forbidden and the type system marks the result `$logonly str`.
- **Mass assignment**: `dict_to_model`, `update_model_from_dict`, `Model.create(**kwargs)`, Tortoise `update_from_dict` and Pony `set(**kwargs)` accept only fields listed in the model's `writable` set when called with data originating from a request; unknown keys fail (`ERR_ORM_LOOKUP_INVALID`) instead of being ignored (`ignore_unknown` is opt-in).
- **Secrets**: fields tagged `secret` are excluded from `model_to_dict`, `repr`, signal payload logging and `show()` output; they are never placed on far tiers.
- **`load_extension` (SQLite)**: refused unless the sandbox policy allows `$cap_sql_load_extension`; extension paths must be absolute and on an allow-list.
- **`PickleCol` / pickle fields**: not provided (arbitrary code execution on load); `JSONCol` and `PeeweeJSONBField` replace them.
- **Pool credentials**: the DSN password buffer is zeroized (SYNC-GATE) after the first successful connect and is never part of `Debug`/`explain` output.
- **Timing**: lookups by secret tokens (API keys, reset codes) must compare hashes server-side with constant-time comparison from [`std-crypto-library.md`](../crypto/std-crypto-library.md), not `==` in SQL.

---

# 13. TESTS & BENCHMARKS

```vetra
$test: "orm_in_memory_sqlite_atomic_savepoint" {
    $var: PeeweeSqliteDatabase db <- PeeweeSqliteDatabase::new(":memory:", None);
    db.connect(true)?;
    db.execute_sql("CREATE TABLE t (id INTEGER PRIMARY KEY, v INTEGER)", None)?;
    db.atomic_run(|| {
        db.execute_sql("INSERT INTO t (v) VALUES (1)", None)?;
        $var: Result[$void, DbError] inner <- db.atomic_run(|| {                 # nested -> SAVEPOINT
            db.execute_sql("INSERT INTO t (v) VALUES (2)", None)?;
            $ret Err(DbError::from_kind(OrmErrorKind::ERR_ORM_INTEGRITY_VIOLATION));
        });
        assert_true(inner.is_err());                                             # inner rolled back to savepoint only
        $ret Ok(());
    })?;
    $var: $list[$list[Any]] rows <- db.execute_sql("SELECT v FROM t", None)?.fetchall()?;
    assert_eq(rows.len(), 1usize);                                               # only v = 1 survived
    db.close();
}

$test: "peewee_select_golden_sql" {
    $var: (str sql, $list[Any] params) <-- PeeweeModel::select(&[]).where(PeeweeExpression::eq_col("user.name", "a")).order_by(&[]).limit(5u64).sql();
    assert_eq(sql, "SELECT \"t1\".\"id\" FROM \"user\" AS \"t1\" WHERE (\"t1\".\"name\" = ?) LIMIT ?");
    assert_eq(params.len(), 2usize);
}

$test: "orm_error_band_has_20_codes_in_band" {
    assert_eq(OrmErrorKind::ERR_ORM_DOES_NOT_EXIST as u16, 8500u16);
    assert_eq(OrmErrorKind::ERR_ORM_SAVEPOINT_INVALID as u16, 8519u16);
}

$test: "tortoise_unknown_lookup_is_error_not_sql" {
    $var: Result[TortoiseQuerySet, DbError] q <- TortoiseQuerySet::for_model("User").try_filter(&{ "nme__icontains": "x" });
    assert_eq(q.unwrap_err().kind(), OrmErrorKind::ERR_ORM_LOOKUP_INVALID);
}

$test: "raw_sql_runtime_string_rejected_in_strict_profile" {
    $var: str user_text <- "1; DROP TABLE t";
    assert_eq(PeeweeSql::try_new(&("SELECT " + user_text), None).unwrap_err().kind(), OrmErrorKind::ERR_ORM_RAW_SQL_REJECTED);
}

$bench: "orm_bulk_create_10k_models"(iterations: 20, warmup: 3) {
    $measure: [ "rows_per_s", "statements" ];
    $var: $list[PeeweeModel] rows <- bench_build_rows(10_000u32);
    PeeweeModel::bulk_create(&rows, Some(500u32))?;                              # 20 multi-row INSERTs of 500 rows
}

$bench: "orm_query_compile_only"(iterations: 1_000_000, warmup: 10_000) {
    $measure: [ "ns_per_op", "allocs" ];
    black_box(PeeweeModel::select(&[]).where(bench_expr()).limit(10u64).sql());  # COMPUTE: no I/O, deterministic bytes
}
```

Platform notes: the compile pipeline is allocation-light (arena per statement on `$tier2_dram`); no x86-64/ARM64/GPU-specific paths exist in this library. Required golden corpora: one SQL golden file per dialect (SQLite, PostgreSQL, MySQL) per front-end (Peewee, Tortoise, Pony, SQLObject), generated by the pipeline and reviewed.

---

# 14. CROSS-LANGUAGE EQUIVALENCE & MIGRATION MAP

| Concept | Vetra (`$std::orm`) | C++ (`ODB` / `sqlpp11`) | Python (`Peewee` / `Tortoise` / `Pony` / `SQLObject`) | Rust (`Diesel` / `SeaORM`) | Java (`Hibernate` / `jOOQ`) | Go (`GORM` / `Ent`) | Ruby (ActiveRecord) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Sync ActiveRecord | `PeeweeDatabase`, `PeeweeModel` | `odb::database` | `peewee.Model` | `diesel::Queryable` | `ActiveJPA` | `gorm.DB` | `ActiveRecord::Base` |
| Async ORM | `Tortoise`, `TortoiseModel` | N/A | `tortoise.models.Model` | `sea_orm::EntityTrait` | `Hibernate Reactive` | `ent` + goroutines | `async-activerecord` (3rd-party) |
| Identity-map session | `PonyDatabase`, `pony_db_session` | `odb::session` | `pony.orm.db_session` | N/A | `EntityManager` | N/A | N/A (no identity map) |
| Generator/closure queries | `pony_select(\|c\| ...)` | `sqlpp11` expression templates | `select(c for c in C if ...)` | Diesel DSL (`table.filter(...)`) | jOOQ DSL / JPA Criteria | GORM `Where` | `where` scopes |
| Upsert | `on_conflict_update` | `ON CONFLICT` raw | `Model.insert().on_conflict(...)` | `on_conflict()` | `merge()` (jOOQ) | `clause.OnConflict` | `upsert` |
| Migrations | `PeeweeSchemaMigrator`, Aerich, `SqlObjectAdmin` | none | `playhouse.migrate`, Aerich | `diesel migration` | Flyway/Liquibase | `AutoMigrate` / Atlas | `rails db:migrate` |
| Optimistic lock | Pony `optimistic=true` | - | Pony `_optimistic_` | - | `@Version` | `gorm.io/plugin/optimisticlock` | `lock_version` column |
| Signals/hooks | `PeeweeSignalModel`, `tortoise_on_signal`, Pony hooks, `so_listen` | triggers | peewee signals / Tortoise signals / Pony hooks / SQLObject events | none | JPA lifecycle callbacks | GORM hooks | callbacks |
| Reflection to models | `peewee_generate_models`, `peewee_pwiz` | `odb` compiler | `pwiz`, `sqlacodegen` | `diesel print-schema` | `hbm2java` / jOOQ codegen | `gorm gen` | `annotate` |

Migration notes: replace Python `eval`-style dynamic model loading with registered model modules (`tortoise_init_models`); replace Peewee `Database.atomic()` decorator use on request handlers with `atomic_run` closures; replace `Model.select().where(Model.name == x)` unchanged; `Model.raw("..." % x)` string formatting must become `Model::raw("...", &[x])` (placeholders). Pony users keep generator syntax as typed closures; Hibernate `Session.get` = `PeeweeModel::get_by_id`; Django `Model.objects.filter()` = `TortoiseModel` querysets (nearest) or the Django-parity library.

---

# 15. COMPLETE `$export` MANIFEST

```vetra
$export: {
    PeeweeJoinType, PeeweeConflictAction, PeeweeDatabase, PeeweePostgresqlDatabase, PeeweeMySQLDatabase, PeeweeSqliteDatabase, PeeweeDatabaseProxy,
    PeeweeField, PeeweeAutoField, PeeweeCharField, PeeweeTextField, PeeweeIntegerField, PeeweeFloatField,
    PeeweeDecimalField, PeeweeBooleanField, PeeweeDateTimeField, PeeweeForeignKeyField, PeeweeManyToManyField,
    PeeweeBigAutoField, PeeweeIdentityField, PeeweeBigIntegerField, PeeweeSmallIntegerField, PeeweeBitField, PeeweeBigBitField,
    PeeweeDoubleField, PeeweeFixedCharField, PeeweeBlobField, PeeweeBareField, PeeweeUUIDField, PeeweeBinaryUUIDField,
    PeeweeDateField, PeeweeTimeField, PeeweeTimestampField, PeeweeIPField, PeeweeDeferredForeignKey,
    PeeweeCase, PeeweeFn, PeeweeExpression, PeeweeWindow, PeeweeCTE, PeeweeSql, PeeweeValue, PeeweeCompositeKey, PeeweeCheck, PeeweeModelAlias, PeeweeTable,
    PeeweeModelSelect, PeeweeModelInsert, PeeweeModelUpdate, PeeweeModelDelete, PeeweeModel,
    PeeweeDatabaseExt, PeeweeColumnMetadata, PeeweeIndexMetadata, PeeweeForeignKeyMetadata,
    PeeweeModelSelectExt, PeeweeModelInsertExt, PeeweeModelExt,
    PeeweePooledDatabase, PeeweeSqliteExtDatabase, PeeweeFTS5Model, PeeweeSqliteJSONField, PeeweeRowIDField, PeeweeSearchField,
    PeeweePostgresqlExtDatabase, PeeweeArrayField, PeeweeHStoreField, PeeweeJSONBField, PeeweeTSVectorField, PeeweeDateTimeTZField, PeeweeIntervalField,
    PeeweeMigrator, PeeweeSqliteMigrator, PeeweePostgresqlMigrator, PeeweeSchemaMigrator,
    PeeweeReconnectMixin, PeeweeHybridProperty, PeeweeSignalModel, PeeweeKeyValue, PeeweeDataSet, PeeweeQueryCounter,
    peewee_prefetch, peewee_chunked, model_to_dict, dict_to_model, peewee_migrate,
    update_model_from_dict, model_to_dict_ex, peewee_generate_models, peewee_pwiz, peewee_connect_url,
    TortoiseOnDelete, TortoiseLookup, TortoiseSignal,
    TortoiseQ, TortoiseF, TortoiseSubquery, TortoisePrefetch,
    TortoiseIntField, TortoiseBigIntField, TortoiseSmallIntField, TortoiseCharField, TortoiseTextField, TortoiseFloatField, TortoiseDecimalField,
    TortoiseBooleanField, TortoiseDatetimeField, TortoiseDateField, TortoiseTimeField, TortoiseTimeDeltaField, TortoiseUUIDField, TortoiseJSONField,
    TortoiseBinaryField, TortoiseCharEnumField, TortoiseIntEnumField,
    TortoiseForeignKeyField, TortoiseOneToOneField, TortoiseManyToManyField, TortoiseReverseRelation, TortoiseFields,
    TortoiseQExt, TortoiseFunction, TortoiseRawSQL, TortoiseCase, TortoiseMeta, TortoiseConnections,
    tortoise_count, tortoise_sum, tortoise_avg, tortoise_min, tortoise_max, tortoise_coalesce, tortoise_concat,
    TortoiseQuerySet, TortoiseQuerySetExt, TortoiseManager, TortoiseModel, TortoiseModelExt, Tortoise, TortoiseAerichCli, TortoiseAerichCliExt,
    tortoise_in_transaction, tortoise_atomic, tortoise_on_signal, tortoise_init_models,
    tortoise_pydantic_model_creator, tortoise_register_fastapi,
    PonyRequired, PonyOptional, PonyPrimaryKey, PonySet, PonyCompositeKey, PonyJson, PonyPredicateExpr, PonyDiscriminator, PonyAttributeOptions,
    PonyQuery, PonyQueryExt, PonyEntity, PonyEntityExt, PonyDatabase, PonySessionOptions, PonyProvider,
    pony_select, pony_left_join, pony_get, pony_delete, pony_commit, pony_rollback, pony_flush, pony_show, pony_db_session,
    SqlHub, StringCol, IntCol, FloatCol, BoolCol, DateTimeCol, ForeignKeyCol, MultipleJoin, RelatedJoin,
    UnicodeCol, BigIntCol, SmallIntCol, TinyIntCol, DecimalCol, CurrencyCol, DateCol, TimeCol, TimestampCol, EnumCol, SetCol, BLOBCol, PickleCol, JSONCol,
    SingleJoin, DatabaseIndex, SqlMeta, SqlBuilderExpr, SqlObjectEvent, InheritableSQLObject, SqlObjectVersioning, SqlObjectAdmin,
    SQLObjectSelectResults, SQLObjectSelectResultsExt, SQLObject, SQLObjectExt, connection_for_uri, so_and, so_or, so_not, so_like, so_in,
    so_contains_string, so_starts_with, so_ends_with, so_rlike, so_func, so_left_join, so_inner_join, so_select, so_insert, so_update, so_delete, so_sqlrepr, so_listen,
    $state_orm_transient, $state_orm_cached_clean, $state_orm_dirty_tracked, $state_orm_flushing_sql, $state_orm_evicted,
    orm_unit_of_work_and_identity_map_fsm,
    OrmErrorKind
};
```

---

# 16. CROSS-REFERENCES

- [`std-db-library.md`](std-db-library.md) - PEP 249 drivers, pool, execution classes (section 8.1), `DbError` family.
- [`std-db-sqlalchemy-library.md`](std-db-sqlalchemy-library.md) - SQLAlchemy Core/ORM, Alembic.
- [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) - Django-parity ORM, auth.
- [`std-db-nosql-library.md`](std-db-nosql-library.md) - document/KV stores; [`std-dataframe-library.md`](std-dataframe-library.md) - dataframe SQL interop.
- [`database-engine.md`](../../engines/database-engine.md) - engine-level unit-of-work and execution; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.
