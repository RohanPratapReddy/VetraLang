# STANDARD PEEWEE, TORTOISE, PONY & SQLOBJECT ORMS LIBRARY ($std::orm)

- **NOTE**: This specification defines **`$std::orm`** (`$std::peewee`, `$std::tortoise`, `$std::pony`, `$std::sqlobject` — member `#115` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Provides exhaustive Vetra parity for Python's specialized Object-Relational Mappers alongside [**SQLAlchemy Core+ORM**](std-db-orm-library.md) (`$std::sqlalchemy`) and **Django ORM** (`$std::backend::orm` in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) with `$@Model`, `QuerySet<M>`, `Manager`, `Q`, `F`, `Window`, `Subquery`, and AST migrations), backed by the execution and unit-of-work primitives of [`database-engine.md`](../../engines/database-engine.md).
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
    $mtd:"connect"(bool reuse_if_open <- false) -> Result[bool, DbOperationalError];
    $mtd:"close"() -> bool;
    $mtd:"execute_sql"(str sql, Option[&$list[Any]] params <- None) -> Result[Box[dyn DbApiCursor], DbError];
    $mtd:"create_tables"(&$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"drop_tables"(&$list[str] model_names, bool safe <- true) -> Result[void, DbError];
    $mtd:"atomic"() -> Result[void, DbError];
    $mtd:"transaction"() -> Result[void, DbError];
    $mtd:"savepoint"() -> Result[void, DbError];
    $mtd:"manual_commit"() -> Result[void, DbError];
    $mtd:"batch_commit"(&$list[Any] iterable, u32 n) -> Result[void, DbError];
}

$cls: "PeeweePostgresqlDatabase" { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[str] user <- None, Option[str] password <- None, str host <- "localhost", u16 port <- 5432u16) -> PeeweePostgresqlDatabase; }
$cls: "PeeweeMySQLDatabase"      { $field: PeeweeDatabase base; $static $method: "new"(str database, str user, str password, str host <- "localhost", u16 port <- 3306u16) -> PeeweeMySQLDatabase; }
$cls: "PeeweeSqliteDatabase"     { $field: PeeweeDatabase base; $static $method: "new"(str database, Option[$dict[str, str]] pragmas <- None) -> PeeweeSqliteDatabase; }
$cls: "PeeweeDatabaseProxy"      { $mtd:"initialize"(PeeweeDatabase obj) -> void; }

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
    $mtd:"where"(Any expressions) -> PeeweeModelSelect;
    $mtd:"join"(str dest, PeeweeJoinType join_type <- PeeweeJoinType::INNER, Option[Any] on <- None) -> PeeweeModelSelect;
    $mtd:"switch"(str model) -> PeeweeModelSelect;
    $mtd:"order_by"(&$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"group_by"(&$list[Any] fields) -> PeeweeModelSelect;
    $mtd:"having"(Any expr) -> PeeweeModelSelect;
    $mtd:"limit"(u64 val) -> PeeweeModelSelect;
    $mtd:"offset"(u64 val) -> PeeweeModelSelect;
    $mtd:"paginate"(u32 page, u32 paginate_by <- 20u32) -> PeeweeModelSelect;
    $mtd:"for_update"(bool nowait <- false) -> PeeweeModelSelect;
    $mtd:"dicts"() -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"tuples"() -> Result[$list[$list[Any]], DbError];
    $mtd:"scalar"(bool as_tuple <- false) -> Result[Option[Any], DbError];
    $mtd:"get"() -> Result[Any, NoResultFound];
    $mtd:"count"() -> Result[u64, DbError];
    $mtd:"exists"() -> Result[bool, DbError];
}

$cls: "PeeweeModelInsert" { $mtd:"on_conflict"(str action <- "IGNORE", Option[&$list[str]] conflict_target <- None) -> PeeweeModelInsert; $mtd:"execute"() -> Result[Any, DbError]; }
$cls: "PeeweeModelUpdate" { $mtd:"where"(Any expr) -> PeeweeModelUpdate; $mtd:"execute"() -> Result[u64, DbError]; }
$cls: "PeeweeModelDelete" { $mtd:"where"(Any expr) -> PeeweeModelDelete; $mtd:"execute"() -> Result[u64, DbError]; }

$cls: "PeeweeModel" {
    $mtd:"save"(bool force_insert <- false) -> Result[u64, DbError];
    $mtd:"delete_instance"(bool recursive <- false) -> Result[u64, DbError];
    $static $method: "select"(&$list[Any] fields <- []) -> PeeweeModelSelect;
    $static $method: "create"(&$dict[str, Any] query) -> Result[PeeweeModel, DbError];
    $static $method: "get_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(PeeweeModel, bool), DbError];
    $static $method: "insert_many"(&$list[$dict[str, Any]] rows) -> PeeweeModelInsert;
    $static $method: "bulk_create"(&$list[PeeweeModel] model_list, Option[u32] batch_size <- None) -> Result[void, DbError];
    $static $method: "bulk_update"(&$list[PeeweeModel] model_list, &$list[str] fields, Option[u32] batch_size <- None) -> Result[u64, DbError];
}

$cls: "PeeweeMigrator"           { $mtd:"add_column"(str table, str col_name, PeeweeField field) -> Any; $mtd:"drop_column"(str table, str col_name) -> Any; $mtd:"rename_column"(str table, str old_name, str new_name) -> Any; $mtd:"add_index"(str table, &$list[str] cols, bool unique <- false) -> Any; }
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

$cls: "PeeweeExpression"  { $static $method: "eq_col"(str qualified_column, Any v) -> PeeweeExpression; $mtd:"alias"(str name) -> PeeweeExpression; $mtd:"asc"() -> PeeweeExpression; $mtd:"desc"() -> PeeweeExpression; $mtd:"nulls_first"() -> PeeweeExpression; $mtd:"nulls_last"() -> PeeweeExpression; $mtd:"in_"(Any rhs) -> PeeweeExpression; $mtd:"not_in"(Any rhs) -> PeeweeExpression; $mtd:"between"(Any lo, Any hi) -> PeeweeExpression; $mtd:"is_null"(bool is_null <- true) -> PeeweeExpression; $mtd:"contains"(str s) -> PeeweeExpression; $mtd:"startswith"(str s) -> PeeweeExpression; $mtd:"endswith"(str s) -> PeeweeExpression; $mtd:"regexp"(str pattern) -> PeeweeExpression; $mtd:"cast"(str sql_type) -> PeeweeExpression; }
$cls: "PeeweeWindow"      { $static $method: "new"(Option[&$list[Any]] partition_by <- None, Option[&$list[Any]] order_by <- None, Option[str] start <- None, Option[str] end <- None, str frame_type <- "ROWS", Option[str] alias <- None) -> PeeweeWindow; }
$cls: "PeeweeCTE"         { $mtd:"union_all"(PeeweeCTE other) -> PeeweeCTE; $mtd:"columns"(&$list[str] names) -> PeeweeCTE; }
$cls: "PeeweeSql"         { $static $method: "new"($const str sql, Option[&$list[Any]] params <- None) -> PeeweeSql; $static $method: "try_new"(&str sql, Option[&$list[Any]] params <- None) -> Result[PeeweeSql, DbError]; }  # raw fragment; params stay bound; try_new = runtime string, rejected in strict profile (section 12)
$cls: "PeeweeValue"       { $static $method: "new"(Any v) -> PeeweeValue; }
$cls: "PeeweeCompositeKey"{ $static $method: "new"(&$list[str] field_names) -> PeeweeCompositeKey; }
$cls: "PeeweeCheck"       { $static $method: "new"(str constraint_sql) -> PeeweeCheck; }
$cls: "PeeweeModelAlias"  { $static $method: "new"(str model, Option[str] alias <- None) -> PeeweeModelAlias; }
$cls: "PeeweeTable"       { $static $method: "new"(str name, Option[&$list[str]] columns <- None, Option[str] schema <- None) -> PeeweeTable; $mtd:"bind"(PeeweeDatabase db) -> PeeweeTable; }

$cls: "PeeweeDatabaseExt" {
    $mtd:"connection_context"() -> Result[$void, DbError];                  # ASYNC scope: open on enter, close on exit
    $mtd:"atomic_run"[T](fn() -> Result[T, DbError] work) -> $handle[Result[T, DbError]];   # closure form of atomic(): BEGIN/SAVEPOINT, commit on Ok, rollback on Err
    $mtd:"bind"(&$list[str] models, bool bind_refs <- true, bool bind_backrefs <- true) -> void;
    $mtd:"bind_ctx"(&$list[str] models) -> Result[$void, DbError];
    $mtd:"begin"(Option[str] lock_type <- None) -> Result[$void, DbError];   # SQLite: DEFERRED / IMMEDIATE / EXCLUSIVE
    $mtd:"commit"() -> Result[$void, DbError];
    $mtd:"rollback"() -> Result[$void, DbError];
    $mtd:"in_transaction"() -> bool;
    $mtd:"is_closed"() -> bool;
    $mtd:"last_insert_id"(Box[dyn DbApiCursor] cursor, Option[str] query_type <- None) -> Result[Any, DbError];
    $mtd:"rows_affected"(Box[dyn DbApiCursor] cursor) -> u64;
    $mtd:"get_tables"(Option[str] schema <- None) -> Result[$list[str], DbError];
    $mtd:"get_columns"(str table, Option[str] schema <- None) -> Result[$list[PeeweeColumnMetadata], DbError];
    $mtd:"get_indexes"(str table, Option[str] schema <- None) -> Result[$list[PeeweeIndexMetadata], DbError];
    $mtd:"get_foreign_keys"(str table, Option[str] schema <- None) -> Result[$list[PeeweeForeignKeyMetadata], DbError];
    $mtd:"table_exists"(str table, Option[str] schema <- None) -> Result[bool, DbError];
    $mtd:"sequence_exists"(str seq) -> Result[bool, DbError];
    $mtd:"set_time_zone"(str tz) -> Result[$void, DbError];                # PostgreSQL / MySQL
}
$struct: PeeweeColumnMetadata     { str name; str data_type; bool null; bool primary_key; str table; Option[str] default_expr; }
$struct: PeeweeIndexMetadata      { str name; str table; $list[str] columns; bool unique; Option[str] sql; }
$struct: PeeweeForeignKeyMetadata { str column; str dest_table; str dest_column; str table; }

$cls: "PeeweeModelSelectExt" {
    $mtd:"join_from"(str src, str dest, PeeweeJoinType join_type <- PeeweeJoinType::INNER, Option[Any] on <- None, Option[str] attr <- None) -> PeeweeModelSelect;
    $mtd:"window"(&$list[PeeweeWindow] windows) -> PeeweeModelSelect;
    $mtd:"with_cte"(&$list[PeeweeCTE] ctes) -> PeeweeModelSelect;
    $mtd:"cte"(str name, bool recursive <- false, Option[&$list[str]] columns <- None) -> PeeweeCTE;
    $mtd:"distinct"(Option[&$list[Any]] on <- None) -> PeeweeModelSelect;          # DISTINCT ON is PostgreSQL only
    $mtd:"union_all"(PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"union"(PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"intersect"(PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"except_"(PeeweeModelSelect other) -> PeeweeModelSelect;
    $mtd:"lateral"() -> PeeweeModelSelect;
    $mtd:"for_update"(Option[&$list[str]] of_ <- None, bool nowait <- false, bool skip_locked <- false) -> PeeweeModelSelect;
    $mtd:"objects"(Option[str] constructor <- None) -> PeeweeModelSelect;
    $mtd:"namedtuples"() -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"iterator"(u32 chunk <- 1000u32) -> $iter[Any];                        # ASYNC per chunk; O(chunk) memory
    $mtd:"peek"(u32 n <- 1u32) -> Result[$list[Any], DbError];
    $mtd:"first"(u32 n <- 1u32) -> Result[Option[Any], DbError];
    $mtd:"get_or_none"() -> Result[Option[Any], DbError];
    $mtd:"sql"() -> (str, $list[Any]);                                                  # (sql, params) COMPUTE
    $mtd:"explain"(bool analyze <- false) -> Result[str, DbError];
}

$cls: "PeeweeModelInsertExt" {
    $mtd:"returning"(&$list[Any] cols) -> PeeweeModelInsert;                         # PostgreSQL, SQLite >= 3.35, MariaDB >= 10.5
    $mtd:"on_conflict_ignore"() -> PeeweeModelInsert;
    $mtd:"on_conflict_replace"() -> PeeweeModelInsert;
    $mtd:"on_conflict_update"(Option[&$list[str]] conflict_target <- None, Option[&$dict[str, Any]] update <- None, Option[&$list[str]] preserve <- None, Option[Any] where <- None, Option[Any] conflict_where <- None, Option[str] conflict_constraint <- None) -> PeeweeModelInsert;
    $mtd:"as_rowcount"() -> PeeweeModelInsert;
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
    $mtd:"is_dirty"() -> bool;
    $mtd:"dirty_fields"() -> $list[str];
    $mtd:"get_id"() -> Any;
    $mtd:"refresh"() -> Result[$void, DbError];
}
```

Field classes of the peewee 3.x set that complete the `PeeweeField` family (each carries `column_name`, `null`, `index`, `unique`, `default`, `primary_key`, `constraints`, `sequence`, `collation`, `unindexed`, `choices`, `help_text`, `verbose_name`, `index_type`): `PeeweeBigAutoField`, `PeeweeIdentityField`, `PeeweeBigIntegerField`, `PeeweeSmallIntegerField`, `PeeweeBitField`, `PeeweeBigBitField`, `PeeweeDoubleField`, `PeeweeFixedCharField`, `PeeweeBlobField`, `PeeweeBareField`, `PeeweeUUIDField`, `PeeweeBinaryUUIDField`, `PeeweeDateField`, `PeeweeTimeField`, `PeeweeTimestampField(resolution, utc)`, `PeeweeIPField`, `PeeweeDeferredForeignKey`. `PeeweeDecimalField` keeps `max_digits`/`decimal_places`/`auto_round`/`rounding`.

```vetra
$cls: "PeeweeBigAutoField"        { $field: PeeweeField base; }
$cls: "PeeweeIdentityField"       { $field: PeeweeField base; str generate_always <- "BY DEFAULT"; }
$cls: "PeeweeBigIntegerField"     { $field: PeeweeField base; }
$cls: "PeeweeSmallIntegerField"   { $field: PeeweeField base; }
$cls: "PeeweeBitField"            { $field: PeeweeField base; $mtd:"flag"(u64 value) -> PeeweeExpression; }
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
$cls: "PeeweeDeferredForeignKey"  { $static $method: "new"(str rel_model_name, Option[str] related_name <- None) -> PeeweeDeferredForeignKey; $mtd:"set_model"(str model) -> void; }
```

## 3.2 `playhouse.*` Extensions

```vetra
# playhouse.pool
$cls: "PeeweePooledDatabase" {
    $static $method: "new"(PeeweeDatabase inner, u32 max_connections <- 20u32, f64 stale_timeout_s <- 300.0, f64 timeout_s <- 0.0) -> PeeweePooledDatabase;   # timeout 0 = fail fast, None-equivalent -1 = wait forever
    $mtd:"manual_close"() -> Result[$void, DbError];       # really close the connection (not return to pool)
    $mtd:"close_idle"() -> u32;
    $mtd:"close_stale"(Option[f64] age_s <- None) -> u32;
    $mtd:"close_all"() -> u32;
}

# playhouse.sqlite_ext
$cls: "PeeweeSqliteExtDatabase" {
    $field: PeeweeSqliteDatabase base;
    $mtd:"register_function"(str name, fn(&$list[Any]) -> Any f, i32 num_params <- -1, bool deterministic <- true) -> void;
    $mtd:"register_aggregate"(str name, Any aggregate_cls, i32 num_params <- -1) -> void;
    $mtd:"register_collation"(str name, fn(str, str) -> i32 f) -> void;
    $mtd:"load_extension"(str path) -> Result[$void, DbError];                  # gated by sandbox policy (section 12)
    $mtd:"pragma"(str key, Option[Any] value <- None, bool permanent <- false) -> Result[Any, DbError];
    $mtd:"backup"(PeeweeSqliteDatabase dest, u32 pages <- 100u32) -> Result[$void, DbError];
    $mtd:"backup_to_file"(str filename) -> Result[$void, DbError];
    $mtd:"checkpoint"(str mode <- "PASSIVE") -> Result[$void, DbError];
}
$cls: "PeeweeFTS5Model"  { $static $method: "search"(str term, Option[f64] weights <- None, bool with_score <- false, bool score_alias <- true, Option[str] explicit_ordering <- None) -> PeeweeModelSelect; $static $method: "match"(str term) -> PeeweeExpression; $static $method: "bm25"(Option[&$list[f64]] weights <- None) -> PeeweeExpression; $static $method: "rank"() -> PeeweeExpression; $static $method: "rebuild"() -> Result[$void, DbError]; $static $method: "optimize"() -> Result[$void, DbError]; $static $method: "integrity_check"() -> Result[$void, DbError]; }
$cls: "PeeweeSqliteJSONField" { $field: PeeweeField base; $mtd:"extract"(str path) -> PeeweeExpression; $mtd:"set"(str path, Any v) -> PeeweeExpression; $mtd:"remove"(str path) -> PeeweeExpression; $mtd:"json_type"(Option[str] path <- None) -> PeeweeExpression; $mtd:"length"(Option[str] path <- None) -> PeeweeExpression; $mtd:"children"() -> PeeweeModelSelect; $mtd:"tree"() -> PeeweeModelSelect; }
$cls: "PeeweeRowIDField" { $field: PeeweeField base; }
$cls: "PeeweeSearchField" { $field: PeeweeField base; bool unindexed <- false; }

# playhouse.postgres_ext
$cls: "PeeweePostgresqlExtDatabase" { $field: PeeweePostgresqlDatabase base; $mtd:"cursor_server_side"(str name) -> Result[Box[dyn DbApiCursor], DbError]; $mtd:"register_hstore"() -> Result[$void, DbError]; }
$cls: "PeeweeArrayField"      { $static $method: "new"(str field_class <- "IntegerField", u8 dimensions <- 1u8, bool convert_values <- false) -> PeeweeArrayField; $mtd:"contains"(Any v) -> PeeweeExpression; $mtd:"contains_any"(&$list[Any] v) -> PeeweeExpression; $mtd:"any_"(Any v) -> PeeweeExpression; $mtd:"slice"(i32 lo, i32 hi) -> PeeweeExpression; }
$cls: "PeeweeHStoreField"      { $field: PeeweeField base; $mtd:"keys"() -> PeeweeExpression; $mtd:"values"() -> PeeweeExpression; $mtd:"items"() -> PeeweeExpression; $mtd:"slice"(&$list[str] keys) -> PeeweeExpression; $mtd:"exists"(str key) -> PeeweeExpression; $mtd:"defined"(str key) -> PeeweeExpression; $mtd:"update"(&$dict[str, str] d) -> PeeweeExpression; $mtd:"delete"(&$list[str] keys) -> PeeweeExpression; $mtd:"contains"(Any v) -> PeeweeExpression; }
$cls: "PeeweeJSONBField"       { $field: PeeweeField base; $mtd:"path"(&$list[str] keys) -> PeeweeExpression; $mtd:"contains"(Any v) -> PeeweeExpression; $mtd:"contains_any"(&$list[str] keys) -> PeeweeExpression; $mtd:"contains_all"(&$list[str] keys) -> PeeweeExpression; $mtd:"has_key"(str key) -> PeeweeExpression; }
$cls: "PeeweeTSVectorField"    { $field: PeeweeField base; $mtd:"match"(str query, str language <- "english", bool plain <- false) -> PeeweeExpression; }
$cls: "PeeweeDateTimeTZField" { $field: PeeweeField base; }
$cls: "PeeweeIntervalField"   { $field: PeeweeField base; }

# playhouse.migrate: SchemaMigrator operations (all lazy Operation values, executed by peewee_migrate)
$cls: "PeeweeSchemaMigrator" {
    $static $method: "from_database"(PeeweeDatabase db) -> PeeweeSchemaMigrator;
    $mtd:"add_column"(str table, str col_name, PeeweeField field) -> Any;
    $mtd:"drop_column"(str table, str col_name, bool cascade <- true) -> Any;
    $mtd:"rename_column"(str table, str old_name, str new_name) -> Any;
    $mtd:"add_not_null"(str table, str column) -> Any;
    $mtd:"drop_not_null"(str table, str column) -> Any;
    $mtd:"add_column_default"(str table, str column, Any default) -> Any;
    $mtd:"drop_column_default"(str table, str column) -> Any;
    $mtd:"alter_column_type"(str table, str column, PeeweeField field, Option[str] cast <- None) -> Any;
    $mtd:"rename_table"(str old_name, str new_name) -> Any;
    $mtd:"add_index"(str table, &$list[str] columns, bool unique <- false, Option[str] using_ <- None) -> Any;
    $mtd:"drop_index"(str table, str index_name) -> Any;
    $mtd:"add_constraint"(str table, str name, str constraint) -> Any;
    $mtd:"add_unique"(str table, &$list[str] columns) -> Any;
    $mtd:"drop_constraint"(str table, str name) -> Any;
    $mtd:"add_foreign_key_constraint"(str table, str column_name, str rel_table, str rel_column, Option[str] on_delete <- None, Option[str] on_update <- None) -> Any;
}

# playhouse.shortcuts / hybrid / signals / reflection / dataset / db_url / kv / test_utils
$fn:"update_model_from_dict"(&mut PeeweeModel instance, &$dict[str, Any] data, bool ignore_unknown <- false) -> PeeweeModel;
$fn:"model_to_dict_ex"(&PeeweeModel model, bool recurse <- true, bool backrefs <- false, Option[&$list[str]] only <- None, Option[&$list[str]] exclude <- None, u8 max_depth <- 0u8, bool extra_attrs_ok <- false) -> $dict[str, Any];
$cls: "PeeweeReconnectMixin" { $mtd:"reconnect_errors"() -> $list[str]; }                        # retry once on stale connection (ERR_ORM_STALE_CONNECTION otherwise)
$cls: "PeeweeHybridProperty" { $static $method: "new"(fn(&Any) -> Any inst_fn, Option[fn(Any) -> PeeweeExpression] expr_fn <- None) -> PeeweeHybridProperty; }
$cls: "PeeweeSignalModel"    { $static $method: "pre_save"(fn(&PeeweeModel, bool created) -> void handler) -> void; $static $method: "post_save"(fn(&PeeweeModel, bool created) -> void handler) -> void; $static $method: "pre_delete"(fn(&PeeweeModel) -> void handler) -> void; $static $method: "post_delete"(fn(&PeeweeModel) -> void handler) -> void; $static $method: "pre_init"(fn(&PeeweeModel) -> void handler) -> void; }
$fn:"peewee_generate_models"(PeeweeDatabase db, Option[&$list[str]] schema <- None, Option[&$list[str]] table_names <- None) -> Result[$dict[str, str], DbError];     # reflection (Introspector)
$fn:"peewee_pwiz"(PeeweeDatabase db, Option[&$list[str]] tables <- None, bool views <- false, Option[str] schema <- None) -> Result[str, DbError];                     # emit model source text
$fn:"peewee_connect_url"(str url, &$dict[str, Any] connect_params <- {}) -> Result[PeeweeDatabase, DbError];                                                              # db_url.connect: postgres://, postgresext://, mysql://, sqlite:///, sqliteext://, cockroachdb://
$cls: "PeeweeKeyValue"       { $static $method: "new"(Option[str] key_field <- None, Option[str] value_field <- None, Option[PeeweeDatabase] database <- None, str table_name <- "keyvalue") -> PeeweeKeyValue; $mtd:"get"(str key, Option[Any] default <- None) -> Result[Option[Any], DbError]; $mtd:"set"(str key, Any v) -> Result[$void, DbError]; $mtd:"pop"(str key) -> Result[Option[Any], DbError]; }
$cls: "PeeweeDataSet"         { $static $method: "new"(str url) -> PeeweeDataSet; $mtd:"tables"() -> $list[str]; $mtd:"freeze"(str fmt <- "json") -> Result[str, DbError]; $mtd:"thaw"(str table, str fmt, str data) -> Result[u64, DbError]; }
$cls: "PeeweeQueryCounter"    { $static $method: "new"(PeeweeDatabase db) -> PeeweeQueryCounter; $mtd:"count"() -> u32; }      # test_utils.count_queries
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
    $var: $list[$dict[str, Any]] rows <- db.atomic_run($lambda: ins.dicts()).await?;
    $ret rows[0]["hits"].as_u64();
}
```

---

# 4. TORTOISE ORM PARITY (`$std::tortoise`, ASYNC-FIRST FOR FASTAPI/ASGI)

Surface triaged: `tortoise.Tortoise`, `tortoise.models.{Model, Manager}`, `tortoise.fields.*`, `tortoise.queryset.{QuerySet, ...}`, `tortoise.expressions.{Q, F, Subquery, Function, RawSQL, Case, When}`, `tortoise.functions.*`, `tortoise.signals`, `tortoise.transactions`, `tortoise.connection`, `tortoise.contrib.{pydantic, fastapi, test}`, Aerich CLI.

## 4.1 Core API

```vetra
$cls: "TortoiseQ"        { $static $method: "new"(&$list[TortoiseQ] children <- [], str join_type <- "AND") -> TortoiseQ; $mtd:"invert"() -> TortoiseQ; }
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
$cls: "TortoiseReverseRelation"[T] { $async $mtd:"all"() -> Result[$list[T], DbError]; }
$cls: "TortoiseFields"         { $field: str module_ns; }

$cls: "TortoiseQuerySet" {
    $mtd:"filter"(&$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"exclude"(&$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"order_by"(&$list[str] orderings) -> TortoiseQuerySet;
    $mtd:"limit"(u64 limit) -> TortoiseQuerySet;
    $mtd:"offset"(u64 offset) -> TortoiseQuerySet;
    $mtd:"select_related"(&$list[str] fields) -> TortoiseQuerySet;
    $mtd:"prefetch_related"(&$list[Any] args) -> TortoiseQuerySet;
    $mtd:"annotate"(&$dict[str, Any] kwargs) -> TortoiseQuerySet;
    $mtd:"select_for_update"(bool nowait <- false, bool skip_locked <- false) -> TortoiseQuerySet;
    $mtd:"only"(&$list[str] fields) -> TortoiseQuerySet;
    $mtd:"distinct"() -> TortoiseQuerySet;
    $async $mtd:"all"() -> Result[$list[TortoiseModel], DbError];
    $async $mtd:"first"() -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"get"() -> Result[TortoiseModel, NoResultFound];
    $async $mtd:"get_or_none"() -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"count"() -> Result[u64, DbError];
    $async $mtd:"exists"() -> Result[bool, DbError];
    $async $mtd:"values"(&$list[str] fields) -> Result[$list[$dict[str, Any]], DbError];
    $async $mtd:"values_list"(&$list[str] fields, bool flat <- false) -> Result[$list[Any], DbError];
    $async $mtd:"update"(&$dict[str, Any] kwargs) -> Result[u64, DbError];
    $async $mtd:"delete"() -> Result[u64, DbError];
}

$cls: "TortoiseManager" { $mtd:"get_queryset"() -> TortoiseQuerySet; }

$cls: "TortoiseModel" {
    $static $field: TortoiseManager objects;
    $async $mtd:"save"(Option[&$list[str]] update_fields <- None) -> Result[void, DbError];
    $async $mtd:"delete"() -> Result[void, DbError];
    $async $mtd:"refresh_from_db"(Option[&$list[str]] fields <- None) -> Result[void, DbError];
    $async $mtd:"fetch_related"(&$list[str] args) -> Result[void, DbError];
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

$cls: "TortoiseQExt" { $mtd:"and_"(TortoiseQ other) -> TortoiseQ; $mtd:"or_"(TortoiseQ other) -> TortoiseQ; $mtd:"negate"() -> TortoiseQ; $mtd:"resolve_sql"(str model) -> (str, $list[Any]); }
$cls: "TortoiseFunction" { $static $method: "new"(str name, &$list[Any] args) -> TortoiseFunction; $mtd:"over"(Option[&$list[str]] partition_by <- None, Option[&$list[str]] order_by <- None) -> TortoiseFunction; }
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
    $mtd:"try_filter"(&$dict[str, Any] kwargs) -> Result[TortoiseQuerySet, DbError];        # validating form of filter: ERR_ORM_LOOKUP_INVALID on unknown field/lookup
    $mtd:"group_by"(&$list[str] fields) -> TortoiseQuerySet;
    $mtd:"in_bulk"(&$list[Any] id_list, Option[str] field_name <- None) -> $handle[Result[$dict[Any, TortoiseModel], DbError]];
    $mtd:"raw"(str sql, Option[&$list[Any]] params <- None) -> TortoiseQuerySet;            # params bound, never interpolated
    $mtd:"using_db"(str connection_name) -> TortoiseQuerySet;
    $mtd:"select_for_update"(bool nowait <- false, bool skip_locked <- false, Option[&$list[str]] of_ <- None, bool no_key <- false) -> TortoiseQuerySet;
    $mtd:"sql"() -> (str, $list[Any]);                                                      # COMPUTE
    $async $mtd:"explain"() -> Result[Any, DbError];
    $async $mtd:"earliest"(&$list[str] orderings) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"latest"(&$list[str] orderings) -> Result[Option[TortoiseModel], DbError];
    $async $mtd:"aggregate"(&$dict[str, TortoiseFunction] exprs) -> Result[$dict[str, Any], DbError];
    $async $mtd:"iterate"(u32 chunk <- 1000u32) -> $stream[TortoiseModel];            # keyset cursor or server-side cursor; O(chunk) memory
}

$cls: "TortoiseModelExt" {
    $static $async $method: "update_or_create"(&$dict[str, Any] defaults, &$dict[str, Any] kwargs) -> Result[(TortoiseModel, bool), DbError];
    $static $async $method: "bulk_create_ex"(&$list[TortoiseModel] objects, Option[u32] batch_size <- None, bool ignore_conflicts <- false, Option[&$list[str]] update_fields <- None, Option[&$list[str]] on_conflict <- None) -> Result[$void, DbError];
    $static $async $method: "in_bulk"(&$list[Any] ids) -> Result[$dict[Any, TortoiseModel], DbError];
    $static $method: "describe"(bool serializable <- true) -> $dict[str, Any];
    $mtd:"clone"(Option[Any] pk <- None) -> TortoiseModel;
    $async $mtd:"update_from_dict"(&$dict[str, Any] data) -> Result[TortoiseModel, DbError];
    $async $mtd:"save_ex"(Option[&$list[str]] update_fields <- None, Option[str] using_db <- None, bool force_create <- false, bool force_update <- false) -> Result[$void, DbError];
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
    $fn:"place_order_tx"() -> Result[u64, DbError] {     # multi-line body: named $fn bound by name (best practice, no brace lambda)
        # lock the stock row so concurrent buyers serialize on it
        $var: Option[TortoiseModel] stock <- TortoiseQuerySet::for_model("Stock")
            .filter(&{ "sku_id": sku_id }).select_for_update(false, false, None, false).first().await?;
        $var: TortoiseModel s <- stock.ok_or(DbError::from_kind(OrmErrorKind::ERR_ORM_DOES_NOT_EXIST))?;
        $if (s.get_u32("on_hand") < qty) { $ret Err(DbError::from_kind(OrmErrorKind::ERR_ORM_INTEGRITY_VIOLATION)); }
        TortoiseQuerySet::for_model("Stock").filter(&{ "sku_id": sku_id })
            .update(&{ "on_hand": TortoiseF::new("on_hand") - qty }).await?;       # F-expression: single UPDATE, no read-modify-write race
        $var: TortoiseModel o <- TortoiseModel::create(&{ "user_id": user_id, "sku_id": sku_id, "qty": qty }).await?;
        $ret Ok(o.get_u64("id"));
    }
    $ret tortoise_atomic(None, place_order_tx).await;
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
$cls: "PonySet"          [T] { $field: str reverse; $mtd:"add"(T item) -> void; $mtd:"remove"(T item) -> void; $mtd:"select"(fn(&T) -> bool pred) -> PonyQuery[T]; }
$cls: "PonyCompositeKey"     { $static $method: "new"(&$list[str] attrs) -> PonyCompositeKey; }
$cls: "PonyJson"             { $field: Any data; }
$cls: "PonyPredicateExpr"    { $field: str ast_sql_ir; }

$cls: "PonyQuery"[T] {
    $mtd:"filter"(fn(&T) -> bool pred) -> PonyQuery[T];
    $mtd:"order_by"(&$list[Any] exprs) -> PonyQuery[T];
    $mtd:"limit"(u64 limit, u64 offset <- 0u64) -> $list[T];
    $mtd:"page"(u32 pagenum, u32 pagesize <- 10u32) -> $list[T];
    $mtd:"first"() -> Option[T];
    $mtd:"get"() -> Option[T];
    $mtd:"exists"() -> bool;
    $mtd:"count"() -> u64;
    $mtd:"sum"() -> f64;
    $mtd:"avg"() -> f64;
    $mtd:"for_update"(bool nowait <- false) -> PonyQuery[T];
    $mtd:"prefetch"(&$list[str] attrs) -> PonyQuery[T];
    $mtd:"to_sql"() -> str;
}

$cls: "PonyEntity" {
    $mtd:"set"(&$dict[str, Any] kwargs) -> void;
    $mtd:"delete"() -> void;
    $mtd:"to_dict"(Option[&$list[str]] only <- None, bool related_objects <- false) -> $dict[str, Any];
}

$cls: "PonyDatabase" {
    $mtd:"bind"(str provider, str filename_or_host, bool create_db <- false) -> Result[void, DbOperationalError];
    $mtd:"generate_mapping"(bool create_tables <- false, bool check_tables <- true) -> Result[void, DbError];
    $mtd:"execute"(str sql, Option[&$dict[str, Any]] globals <- None) -> Result[Box[dyn DbApiCursor], DbError];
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
    $mtd:"load"(Option[&$list[str]] attrs <- None) -> void;                           # fetch lazy attributes
    $mtd:"flush"() -> Result[$void, DbError];
    $mtd:"get_pk"() -> Any;
    $mtd:"before_insert"() -> void;      # hooks, overridable
    $mtd:"after_insert"() -> void;
    $mtd:"before_update"() -> void;
    $mtd:"after_update"() -> void;
    $mtd:"before_delete"() -> void;
    $mtd:"after_delete"() -> void;
}

$cls: "PonyQueryExt"[T] {
    $mtd:"where"(fn(&T) -> bool pred) -> PonyQuery[T];
    $mtd:"random"(u32 limit) -> $list[T];
    $mtd:"fetch"(Option[u64] limit <- None, u64 offset <- 0u64) -> $list[T];
    $mtd:"min"() -> Option[Any];
    $mtd:"max"() -> Option[Any];
    $mtd:"group_concat"(str sep <- ",", bool distinct <- false) -> str;
    $mtd:"distinct"() -> PonyQuery[T];
    $mtd:"without_distinct"() -> PonyQuery[T];
    $mtd:"show"() -> str;                       # result table as text
    $mtd:"delete"(bool bulk <- false) -> u64;   # bulk=true: single DELETE, no hooks, no identity-map update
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
    $fn:"promote_tx"() -> Result[u64, DbError] {     # multi-line body: named $fn bound by name (best practice, no brace lambda)
        # captured min_orders becomes a bound parameter; c.orders is a Set, count() compiles to a correlated COUNT
        $var: $list[Any] rows <- pony_select($lambda(&Customer c): c.status == "active" && c.orders.count() >= min_orders).fetch(Some(500), 0)?;
        $var: u64 n <- 0u64;
        $for c in rows { c.set(&{ "status": "vip" }); n <- n + 1u64; }       # optimistic check adds WHERE status = 'active'
        $ret Ok(n);
    }
    $ret pony_db_session(promote_tx, true, 3u8).await;                                                    # optimistic=true, retry up to 3 times
}
```

---

# 6. SQLOBJECT (CLASSIC ACTIVE RECORD)

Surface triaged: `sqlobject.{SQLObject, sqlhub, col, joins, sqlbuilder, dbconnection, events, inheritance, versioning}` and the `sqlobject-admin` tool.

## 6.1 Core API

```vetra
# B. SQLObject ($std::sqlobject): Classic Table-to-Class Active Record ORM
# ==========================================
$cls: "SqlHub"                 { $mtd:"set_thread_connection"(Box[dyn DbApiConnection] conn) -> void; $mtd:"get_connection"() -> Box[dyn DbApiConnection]; }
$cls: "StringCol"              { $static $method: "new"(Option[u32] length <- None, bool unique <- false) -> StringCol; }
$cls: "IntCol"                 { $field: Option[i64] default_val; }
$cls: "FloatCol"               { $field: Option[f64] default_val; }
$cls: "BoolCol"                { $field: bool default_val; }
$cls: "DateTimeCol"            { $field: Option[str] default_val; }
$cls: "ForeignKeyCol"          { $static $method: "new"(str foreign_key_cls, Option[str] cascade <- None) -> ForeignKeyCol; }
$cls: "MultipleJoin"           { $static $method: "new"(str other_cls) -> MultipleJoin; }
$cls: "RelatedJoin"            { $static $method: "new"(str other_cls, Option[str] intermediate_table <- None) -> RelatedJoin; }
$cls: "SQLObjectSelectResults" { $mtd:"filter"(Any condition) -> SQLObjectSelectResults; $mtd:"orderBy"(str col) -> SQLObjectSelectResults; $mtd:"limit"(u64 count) -> $list[SQLObject]; $mtd:"count"() -> u64; }

$cls: "SQLObject" {
    $static $method: "createTable"(bool ifNotExists <- true) -> Result[void, DbError];
    $static $method: "dropTable"(bool ifExists <- true) -> Result[void, DbError];
    $static $method: "select"(Option[Any] clause <- None, Option[str] orderBy <- None) -> SQLObjectSelectResults;
    $static $method: "get"(i64 id) -> Result[SQLObject, NoResultFound];
    $mtd:"set"(&$dict[str, Any] kwargs) -> Result[void, DbError];
    $mtd:"sync"() -> Result[void, DbError];
    $mtd:"destroySelf"() -> Result[void, DbError];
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
    $mtd:"syncUpdate"() -> Result[$void, DbError];                              # flush lazyUpdate
    $mtd:"expire"() -> void;
    $mtd:"id"() -> i64;
    $mtd:"sqlmeta"() -> SqlMeta;
}

$cls: "SQLObjectSelectResultsExt" {
    $mtd:"distinct"() -> SQLObjectSelectResults;
    $mtd:"reversed"() -> SQLObjectSelectResults;
    $mtd:"getOne"(Option[SQLObject] default <- None) -> Result[SQLObject, DbError];
    $mtd:"sum"(str col) -> Result[Option[Any], DbError];
    $mtd:"min"(str col) -> Result[Option[Any], DbError];
    $mtd:"max"(str col) -> Result[Option[Any], DbError];
    $mtd:"avg"(str col) -> Result[Option[Any], DbError];
    $mtd:"throughTo"(str attr) -> SQLObjectSelectResults;
    $mtd:"lazyColumns"(bool on <- true) -> SQLObjectSelectResults;
    $mtd:"sql"() -> str;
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
$cls: "InheritableSQLObject" { $field: Option[str] child_name; $mtd:"get_child"() -> Result[SQLObject, DbError]; }
$cls: "SqlObjectVersioning"  { $static $method: "new"(Option[str] suffix <- None) -> SqlObjectVersioning; $mtd:"versions"() -> Result[$list[SQLObject], DbError]; $mtd:"restore"(i64 version_id) -> Result[$void, DbError]; }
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
| SQLAlchemy 2.x ORM/Core | `Session`, unit of work, `relationship`, loader options, `select()` | [`std-db-orm-library.md`](std-db-orm-library.md) |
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
    $fn:"inner_tx"() -> Result[$void, DbError] {
        db.execute_sql("INSERT INTO t (v) VALUES (2)", None)?;
        $ret Err(DbError::from_kind(OrmErrorKind::ERR_ORM_INTEGRITY_VIOLATION));
    }
    $fn:"outer_tx"() -> Result[$void, DbError] {
        db.execute_sql("INSERT INTO t (v) VALUES (1)", None)?;
        $var: Result[$void, DbError] inner <- db.atomic_run(inner_tx);          # nested -> SAVEPOINT
        assert_true(inner.is_err());                                             # inner rolled back to savepoint only
        $ret Ok(());
    }
    db.atomic_run(outer_tx)?;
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
- [`std-db-orm-library.md`](std-db-orm-library.md) - SQLAlchemy Core/ORM, Alembic.
- [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md) - Django-parity ORM, auth.
- [`std-db-nosql-library.md`](std-db-nosql-library.md) - document/KV stores; [`std-dataframe-library.md`](std-dataframe-library.md) - dataframe SQL interop.
- [`database-engine.md`](../../engines/database-engine.md) - engine-level unit-of-work and execution; [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.


## Additional source libraries: orm sql (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `sqlmodel` | models that are both orm and validation classes | orm module with `schema_rules` |
| `tortoise-orm` | async orm | orm module async sessions |
| `pgx` | postgres driver for Go | db driver layer |
| `goose` | sql migrations for Go | orm module migrations |
| `golang-migrate` | database migrations | orm module migrations |
| `MyBatis` | sql mapper for Java | orm module query mapping |
| `drizzle-orm` | typed query builder for TypeScript | orm module query builder |
| `typeorm` | decorator based orm for TypeScript | orm module entities |
| `sequelize` | orm for Node | orm module entities |
| `kysely` | typed sql builder | orm module query builder |

# 17. SQL EXPRESSION, SCHEMA, ENGINE AND POOL LAYERS ($std::orm::sql)

- **NOTE**: This specification defines **`$std::sqlalchemy`** (`std::sqlalchemy::core`, `std::sqlalchemy::orm`, `std::sqlalchemy::asyncio`, `std::alembic` — member `#114` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Mirrors Python's **SQLAlchemy 2.x** dual-layer architecture cleanly: a database-agnostic **SQL Expression Language (Core)** (`Engine`, `Connection`, `MetaData`, `Table`, `Column`, SQL types, `select`/`insert`/`update`/`delete`, `Result`/`Row`) paired with a **Unit-of-Work Declarative ORM** (`DeclarativeBase`, `Mapped[T]`, `mapped_column`, `relationship`, `Session`, `AsyncSession`, eager/lazy loader options, `hybrid_property`, `association_proxy`, and `Alembic` migration hooks), powered at runtime by [`database-engine.md`](../../engines/database-engine.md) (`BitsetUnitOfWork`, `JitVectorizedExecutor`, `ZeroCopyWireFramer`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

- **NOTE (round 2)**: execution classes, awaited-form signatures and the owned trait-object spelling follow [`std-db-library.md`](std-db-library.md) section 8.1 (gaps `R2-F4-02`, `R2-F4-01`; receiver notation `R2-A5-02`).

## 17.0 Sub-table of contents

18. Engine, pool, transactions; 2. Schema, types, reflection; 3. Core SQL expression language; 4. Declarative ORM, unit of work, Alembic; 5. Unit-of-work FSM and `$export`; 5B. Core extensions (windows, set ops, functions, DML/DDL forms, execution options, events); 5C. ORM mapping depth, inheritance, async session, Alembic operations; 6. worked example; 7. extended reference (7.1 `SqlAlchemyError`, 7.2 ownership, 7.3 edge cases, 7.4 performance, 7.5 migration, 7.6 tests, 7.7 links)

---

# 18. ENGINE, CONNECTION POOL & TRANSACTION LAYERS (`sqlalchemy::engine`)

```vetra
$enum: SaDialectKind    { PostgreSQL, MySQL, MariaDB, SQLite, Oracle, MSSQL }
$enum: SaPoolKind       { QueuePool, NullPool, StaticPool, AssertionPool, AsyncAdaptedQueuePool }
$enum: SaIsolationLevel { Autocommit, ReadUncommitted, ReadCommitted, RepeatableRead, Serializable }

$cls: "SaPool" {
    $mtd:"size"() -> u32;
    $mtd:"checkedin"() -> u32;
    $mtd:"checkedout"() -> u32;
    $mtd:"overflow"() -> i32;
    $mtd:"dispose"() -> void;
}
$cls: "QueuePool"            { $field: SaPool base; }
$cls: "NullPool"             { $field: SaPool base; }
$cls: "StaticPool"           { $field: SaPool base; }
$cls: "AsyncAdaptedQueuePool"{ $field: SaPool base; }

$cls: "SaTransaction"         { $mtd:"commit"() -> Result[void, DbError]; $mtd:"rollback"() -> Result[void, DbError]; $mtd:"is_active"() -> bool; }
$cls: "SaRootTransaction"     { $field: SaTransaction tx; }
$cls: "SaNestedTransaction"   { $field: SaTransaction tx; $field: str savepoint_name; }
$cls: "SaTwoPhaseTransaction" { $field: SaTransaction tx; $mtd:"prepare"() -> Result[void, DbError]; }

$cls: "SaConnection" {
    $mtd:"execute"(Any statement, Option[Any] parameters <- None) -> Result[SaCursorResult, DbError];
    $mtd:"scalar"(Any statement, Option[Any] parameters <- None) -> Result[Option[Any], DbError];
    $mtd:"scalars"(Any statement, Option[Any] parameters <- None) -> Result[SaScalarResult, DbError];
    $mtd:"begin"() -> Result[SaRootTransaction, DbError];
    $mtd:"begin_nested"() -> Result[SaNestedTransaction, DbError];
    $mtd:"begin_twophase"(Option[str] xid <- None) -> Result[SaTwoPhaseTransaction, DbError];
    $mtd:"in_transaction"() -> bool;
    $mtd:"execution_options"(Option[SaIsolationLevel] isolation_level <- None, bool stream_results <- false) -> &$cslf;
    $mtd:"commit"() -> Result[void, DbError];
    $mtd:"rollback"() -> Result[void, DbError];
    $mtd:"close"() -> void;
}

$cls: "AsyncSaConnection" {
    $async $mtd:"execute"(Any statement, Option[Any] parameters <- None) -> Result[SaCursorResult, DbError];
    $async $mtd:"scalar"(Any statement, Option[Any] parameters <- None) -> Result[Option[Any], DbError];
    $async $mtd:"scalars"(Any statement, Option[Any] parameters <- None) -> Result[SaScalarResult, DbError];
    $async $mtd:"begin"() -> Result[SaRootTransaction, DbError];
    $async $mtd:"begin_nested"() -> Result[SaNestedTransaction, DbError];
    $async $mtd:"run_sync"(fn(&mut SaConnection) -> Any sync_fn) -> Result[Any, DbError];
    $async $mtd:"commit"() -> Result[void, DbError];
    $async $mtd:"rollback"() -> Result[void, DbError];
    $async $mtd:"close"() -> void;
}

$cls: "SaEngine" {
    $field: SaDialectKind dialect;
    $field: SaPool pool;
    $mtd:"connect"() -> Result[SaConnection, DbOperationalError];
    $mtd:"begin"() -> Result[SaConnection, DbOperationalError];
    $mtd:"raw_connection"() -> Result[$own dyn DbApiConnection, DbOperationalError];   # PENDING CONVENTION R2-F4-01 (owned trait object)
    $mtd:"dispose"() -> void;
}

$cls: "AsyncSaEngine" {
    $field: SaDialectKind dialect;
    $mtd:"connect"() -> Result[AsyncSaConnection, DbOperationalError];
    $mtd:"begin"() -> Result[AsyncSaConnection, DbOperationalError];
    $async $mtd:"dispose"() -> void;
}

$fn:"sa_create_engine"(str url, bool echo <- false, u32 pool_size <- 5u32, u32 max_overflow <- 10u32, f64 pool_timeout <- 30.0, bool pool_pre_ping <- true, SaPoolKind poolclass <- SaPoolKind::QueuePool) -> Result[SaEngine, DbError];
$fn:"sa_create_async_engine"(str url, bool echo <- false, u32 pool_size <- 5u32, u32 max_overflow <- 10u32, bool pool_pre_ping <- true) -> Result[AsyncSaEngine, DbError];
$fn:"sa_engine_from_config"(&$dict[str, str] configuration, str prefix <- "sqlalchemy.") -> Result[SaEngine, DbError];
```

---

# 19. SCHEMA, TYPES, CONSTRAINTS & REFLECTION (`sqlalchemy::schema`, `sqlalchemy::types`)

```vetra
$cls: "SaType"        { $field: str sql_name; $mtd:"compile"(SaDialectKind dialect) -> str; }
$cls: "SaInteger"     { $field: SaType base; }
$cls: "SaBigInteger"  { $field: SaType base; }
$cls: "SaSmallInteger"{ $field: SaType base; }
$cls: "SaString"      { $static $method: "new"(Option[u32] length <- None) -> SaString; }
$cls: "SaText"        { $field: SaType base; }
$cls: "SaUnicode"     { $static $method: "new"(Option[u32] length <- None) -> SaUnicode; }
$cls: "SaFloat"       { $static $method: "new"(u8 precision <- 53u8) -> SaFloat; }
$cls: "SaNumeric"     { $static $method: "new"(u8 precision <- 10u8, u8 scale <- 2u8, bool asdecimal <- true) -> SaNumeric; }
$cls: "SaBoolean"     { $field: SaType base; }
$cls: "SaDate"        { $field: SaType base; }
$cls: "SaDateTime"    { $static $method: "new"(bool timezone <- false) -> SaDateTime; }
$cls: "SaTime"        { $static $method: "new"(bool timezone <- false) -> SaTime; }
$cls: "SaInterval"    { $field: SaType base; }
$cls: "SaLargeBinary" { $static $method: "new"(Option[u32] length <- None) -> SaLargeBinary; }
$cls: "SaJSON"        { $field: SaType base; }
$cls: "SaUUID"        { $static $method: "new"(bool as_uuid <- true) -> SaUUID; }
$cls: "SaEnum"        { $static $method: "new"(&$list[str] values, bool native_enum <- true) -> SaEnum; }
$cls: "SaARRAY"       { $static $method: "new"(SaType item_type, Option[u8] dimensions <- None) -> SaARRAY; }

$cls: "SaForeignKey"           { $static $method: "new"(str column_target, Option[str] ondelete <- None, Option[str] onupdate <- None) -> SaForeignKey; }
$cls: "SaColumn"               { $static $method: "new"(str name, SaType typ, bool primary_key <- false, bool nullable <- true, bool unique <- false, bool index <- false, Option[Any] default_val <- None) -> SaColumn; }
$cls: "SaPrimaryKeyConstraint" { $static $method: "new"(&$list[str] cols, Option[str] name <- None) -> SaPrimaryKeyConstraint; }
$cls: "SaForeignKeyConstraint" { $static $method: "new"(&$list[str] columns, &$list[str] refcolumns, Option[str] name <- None) -> SaForeignKeyConstraint; }
$cls: "SaUniqueConstraint"     { $static $method: "new"(&$list[str] cols, Option[str] name <- None) -> SaUniqueConstraint; }
$cls: "SaCheckConstraint"      { $static $method: "new"(str sqltext, Option[str] name <- None) -> SaCheckConstraint; }
$cls: "SaIndex"                { $static $method: "new"(str name, &$list[SaColumn] cols, bool unique <- false) -> SaIndex; }
$cls: "SaSequence"             { $static $method: "new"(str name, i64 start <- 1i64, i64 increment <- 1i64) -> SaSequence; }

$cls: "SaTable" {
    $field: str name;
    $field: Option[str] schema;
    $field: $dict[str, SaColumn] c;
    $static $method: "new"(str name, &mut SaMetaData metadata, &$list[SaColumn] columns) -> SaTable;
    $mtd:"insert"() -> SaInsert;
    $mtd:"update"() -> SaUpdate;
    $mtd:"delete"() -> SaDelete;
    $mtd:"select"() -> SaSelect;
    $mtd:"create"(&mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"drop"(&mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
}

$cls: "SaMetaData" {
    $field: $dict[str, SaTable] tables;
    $static $method: "new"(Option[str] schema <- None) -> SaMetaData;
    $mtd:"create_all"(&mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"drop_all"(&mut SaEngine bind, bool checkfirst <- true) -> Result[void, DbError];
    $mtd:"reflect"(&mut SaEngine bind, Option[str] schema <- None, bool views <- false) -> Result[void, DbError];
}

$cls: "SaInspector" {
    $mtd:"get_table_names"(Option[str] schema <- None) -> Result[$list[str], DbError];
    $mtd:"get_columns"(str table_name, Option[str] schema <- None) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"get_pk_constraint"(str table_name) -> Result[$dict[str, Any], DbError];
    $mtd:"get_foreign_keys"(str table_name) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"get_indexes"(str table_name) -> Result[$list[$dict[str, Any]], DbError];
    $mtd:"has_table"(str table_name, Option[str] schema <- None) -> Result[bool, DbError];
}

$fn:"sa_inspect"(Any subject) -> Result[SaInspector, DbError];
```

---

# 20. CORE SQL EXPRESSION LANGUAGE & RESULT CURSORS (`sqlalchemy::sql`)

```vetra
$cls: "SaColumnElement" {
    $mtd:"label"(str name) -> SaColumnElement;
    $mtd:"cast"(SaType typ) -> SaColumnElement;
    $mtd:"asc"() -> SaColumnElement;
    $mtd:"desc"() -> SaColumnElement;
    $mtd:"in_"(&$list[Any] values) -> SaColumnElement;
    $mtd:"is_"(Option[Any] other) -> SaColumnElement;
    $mtd:"like"(str pattern) -> SaColumnElement;
    $mtd:"ilike"(str pattern) -> SaColumnElement;
    $mtd:"between"(Any left, Any right) -> SaColumnElement;
}

$cls: "SaBindParam"  { $static $method: "new"(str key, Option[Any] value <- None, Option[SaType] typ <- None) -> SaBindParam; }
$cls: "SaTextClause" { $mtd:"bindparams"(&$dict[str, Any] params) -> SaTextClause; $mtd:"columns"(&$list[SaColumn] cols) -> SaTextClause; }
$cls: "SaCTE"        { $field: str name; $mtd:"alias"(Option[str] name <- None) -> SaAlias; }
$cls: "SaSubquery"   { $field: $dict[str, SaColumnElement] c; $mtd:"alias"(Option[str] name <- None) -> SaAlias; }
$cls: "SaAlias"      { $field: $dict[str, SaColumnElement] c; }
$cls: "SaJoin"       { $mtd:"select"() -> SaSelect; }
$cls: "SaCase"       { $mtd:"otherwise"(Any result) -> SaColumnElement; }

$cls: "SaSelect" {
    $mtd:"where"(SaColumnElement criterion) -> SaSelect;
    $mtd:"select_from"(Any from_obj) -> SaSelect;
    $mtd:"join"(Any target, Option[SaColumnElement] onclause <- None, bool isouter <- false, bool full <- false) -> SaSelect;
    $mtd:"outerjoin"(Any target, Option[SaColumnElement] onclause <- None) -> SaSelect;
    $mtd:"group_by"(&$list[SaColumnElement] clauses) -> SaSelect;
    $mtd:"having"(SaColumnElement criterion) -> SaSelect;
    $mtd:"order_by"(&$list[SaColumnElement] clauses) -> SaSelect;
    $mtd:"distinct"() -> SaSelect;
    $mtd:"limit"(u64 limit) -> SaSelect;
    $mtd:"offset"(u64 offset) -> SaSelect;
    $mtd:"cte"(Option[str] name <- None, bool recursive <- false) -> SaCTE;
    $mtd:"subquery"(Option[str] name <- None) -> SaSubquery;
    $mtd:"options"(&$list[SaLoaderOption] opts) -> SaSelect;
    $mtd:"with_for_update"(bool nowait <- false, bool skip_locked <- false, bool read <- false) -> SaSelect;
    $mtd:"compile"(Option[SaDialectKind] dialect <- None) -> str;
    $mtd:"compile_checked"(Option[SaDialectKind] dialect <- None) -> Result[str, SqlAlchemyError];   # ERR_SQL_ALCHEMY_COMPILE on unsupported constructs
}

$cls: "SaInsert" {
    $mtd:"values"(&$dict[str, Any] vals) -> SaInsert;
    $mtd:"returning"(&$list[SaColumnElement] cols) -> SaInsert;
    $mtd:"on_conflict_do_nothing"(Option[&$list[str]] index_elements <- None) -> SaInsert;
    $mtd:"on_conflict_do_update"(&$list[str] index_elements, &$dict[str, Any] set_) -> SaInsert;
}

$cls: "SaUpdate" {
    $mtd:"where"(SaColumnElement criterion) -> SaUpdate;
    $mtd:"values"(&$dict[str, Any] vals) -> SaUpdate;
    $mtd:"returning"(&$list[SaColumnElement] cols) -> SaUpdate;
}

$cls: "SaDelete" {
    $mtd:"where"(SaColumnElement criterion) -> SaDelete;
    $mtd:"returning"(&$list[SaColumnElement] cols) -> SaDelete;
}

$cls: "SaRowMapping"   { $mtd:"get"(str key) -> Option[Any]; $mtd:"keys"() -> $list[str]; }
$cls: "SaRow"          { $field: SaRowMapping _mapping; $mtd:"tuple"() -> $list[Any]; }
$cls: "SaScalarResult" { $mtd:"all"() -> $list[Any]; $mtd:"first"() -> Option[Any]; $mtd:"one"() -> Result[Any, DbError]; $mtd:"one_or_none"() -> Result[Option[Any], DbError]; $mtd:"unique"() -> &mut SaScalarResult; }
$cls: "SaMappingResult"{ $mtd:"all"() -> $list[SaRowMapping]; $mtd:"first"() -> Option[SaRowMapping]; $mtd:"one"() -> Result[SaRowMapping, DbError]; }

$cls: "SaResult" {
    $mtd:"all"() -> $list[SaRow];
    $mtd:"first"() -> Option[SaRow];
    $mtd:"one"() -> Result[SaRow, DbError];
    $mtd:"one_or_none"() -> Result[Option[SaRow], DbError];
    $mtd:"scalar"() -> Option[Any];
    $mtd:"scalar_one"() -> Result[Any, DbError];
    $mtd:"scalar_one_or_none"() -> Result[Option[Any], DbError];
    $mtd:"scalars"(u32 index <- 0u32) -> SaScalarResult;
    $mtd:"mappings"() -> SaMappingResult;
    $mtd:"unique"() -> &$cslf;
    $mtd:"partitions"(Option[u32] size <- None) -> $list[$list[SaRow]];
    $mtd:"close"() -> void;
}
$cls: "SaCursorResult" { $field: SaResult result; $field: i64 rowcount; $field: $list[Any] inserted_primary_key; }

$fn:"sa_select"(&$list[Any] entities) -> SaSelect;
$fn:"sa_insert"(Any table) -> SaInsert;
$fn:"sa_update"(Any table) -> SaUpdate;
$fn:"sa_delete"(Any table) -> SaDelete;
$fn:"sa_text"(str text) -> SaTextClause;
$fn:"sa_literal"(Any value, Option[SaType] type_ <- None) -> SaColumnElement;
$fn:"sa_literal_column"(str text) -> SaColumnElement;
$fn:"sa_column"(str text, Option[SaType] type_ <- None) -> SaColumnElement;
$fn:"sa_table"(str name, &$list[str] cols) -> SaTable;
$fn:"sa_func"(str fn_name, &$list[Any] args) -> SaColumnElement;
$fn:"sa_and"(&$list[SaColumnElement] clauses) -> SaColumnElement;
$fn:"sa_or"(&$list[SaColumnElement] clauses) -> SaColumnElement;
$fn:"sa_not"(SaColumnElement clause) -> SaColumnElement;
$fn:"sa_asc"(SaColumnElement col) -> SaColumnElement;
$fn:"sa_desc"(SaColumnElement col) -> SaColumnElement;
$fn:"sa_case"(&$list[(SaColumnElement, Any)] whens, Option[Any] else_ <- None) -> SaCase;
$fn:"sa_cast"(Any expr, SaType type_) -> SaColumnElement;
$fn:"sa_coalesce"(&$list[Any] args) -> SaColumnElement;
$fn:"sa_union"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_union_all"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_bindparam"(str key, Option[Any] value <- None) -> SaBindParam;
```

---

# 21. SQLALCHEMY DECLARATIVE ORM, UNIT OF WORK & ALEMBIC (`sqlalchemy::orm`, `alembic`)

```vetra
$cls: "SaRegistry" {
    $field: SaMetaData metadata;
    $static $method: "new"(Option[SaMetaData] metadata <- None) -> SaRegistry;
    $mtd:"configure"(bool cascade <- false) -> void;
}

$cls: "DeclarativeBase" {
    $static $field: SaRegistry registry;
    $static $field: SaMetaData metadata;
}

$struct: Mapped[T] { T value; bool loaded; }
$cls: "SaRelationshipProperty" { $field: str target_class; $field: Option[str] back_populates; $field: str cascade; $field: str lazy; }
$cls: "SaMapper"               { $field: str class_name; $field: SaTable mapped_table; $field: $list[SaColumn] primary_key; }
$cls: "SaAliasedClass"         { $field: str alias_name; }
$cls: "SaLoaderOption"         { $field: str strategy; $field: str attr_path; }

$cls: "HybridProperty"   { $static $method: "new"(fn(Any) -> Any getter, Option[fn(Any) -> SaColumnElement] expr <- None) -> HybridProperty; }
$cls: "AssociationProxy" { $static $method: "new"(str target_collection, str attr) -> AssociationProxy; }

$cls: "SaEventBus" {
    $static $method: "listens_for"(Any target, str identifier, fn(Any) -> void handler) -> void;
    $static $method: "remove"(Any target, str identifier, fn(Any) -> void handler) -> void;
}

$cls: "SaSessionTransaction" {
    $field: bool is_active;
    $field: bool nested;
    $mtd:"commit"() -> Result[void, DbError];
    $mtd:"rollback"() -> Result[void, DbError];
}

$cls: "SaSession" {
    $field: bool autoflush;
    $field: bool expire_on_commit;
    $mtd:"add"(Any instance) -> void;
    $mtd:"add_all"(&$list[Any] instances) -> void;
    $mtd:"delete"(Any instance) -> Result[void, DbError];
    $mtd:"merge"(Any instance, bool load <- true) -> Result[Any, DbError];
    $mtd:"get"(str entity_name, Any ident, Option[&$list[SaLoaderOption]] options <- None) -> Result[Option[Any], DbError];
    $mtd:"get_one"(str entity_name, Any ident) -> Result[Any, DbError];
    $mtd:"execute"(Any statement, Option[Any] params <- None) -> Result[SaResult, DbError];
    $mtd:"scalar"(Any statement, Option[Any] params <- None) -> Result[Option[Any], DbError];
    $mtd:"scalars"(Any statement, Option[Any] params <- None) -> Result[SaScalarResult, DbError];
    $mtd:"flush"(Option[&$list[Any]] objects <- None) -> Result[void, DbError];
    $mtd:"refresh"(Any instance, Option[&$list[str]] attribute_names <- None) -> Result[void, DbError];
    $mtd:"expire"(Any instance) -> void;
    $mtd:"expire_all"() -> void;
    $mtd:"expunge"(Any instance) -> void;
    $mtd:"expunge_all"() -> void;
    $mtd:"begin"() -> Result[SaSessionTransaction, DbError];
    $mtd:"begin_nested"() -> Result[SaSessionTransaction, DbError];
    $mtd:"bulk_insert_mappings"(str mapper_cls, &$list[$dict[str, Any]] mappings) -> Result[void, DbError];
    $mtd:"bulk_update_mappings"(str mapper_cls, &$list[$dict[str, Any]] mappings) -> Result[void, DbError];
    $mtd:"commit"() -> Result[void, DbError];
    $mtd:"rollback"() -> Result[void, DbError];
    $mtd:"close"() -> void;
}

$cls: "AsyncSaSession" {
    $mtd:"add"(Any instance) -> void;
    $mtd:"add_all"(&$list[Any] instances) -> void;
    $async $mtd:"delete"(Any instance) -> Result[void, DbError];
    $async $mtd:"merge"(Any instance, bool load <- true) -> Result[Any, DbError];
    $async $mtd:"get"(str entity_name, Any ident) -> Result[Option[Any], DbError];
    $async $mtd:"execute"(Any statement, Option[Any] params <- None) -> Result[SaResult, DbError];
    $async $mtd:"scalar"(Any statement, Option[Any] params <- None) -> Result[Option[Any], DbError];
    $async $mtd:"scalars"(Any statement, Option[Any] params <- None) -> Result[SaScalarResult, DbError];
    $async $mtd:"flush"() -> Result[void, DbError];
    $async $mtd:"refresh"(Any instance) -> Result[void, DbError];
    $async $mtd:"commit"() -> Result[void, DbError];
    $async $mtd:"rollback"() -> Result[void, DbError];
    $async $mtd:"close"() -> void;
}

$cls: "SessionMaker"      { $mtd:"call"() -> Result[SaSession, DbError]; }
$cls: "AsyncSessionMaker" { $mtd:"call"() -> Result[AsyncSaSession, DbError]; }
$cls: "ScopedSession"     { $mtd:"call"() -> Result[SaSession, DbError]; $mtd:"remove"() -> void; }

$cls: "AlembicConfig"     { $static $method: "new"(str ini_file) -> AlembicConfig; $mtd:"set_main_option"(str name, str val) -> void; }
$cls: "AlembicOperations" {
    $static $method: "upgrade"(&AlembicConfig cfg, str revision <- "head") -> Result[void, DbError];
    $static $method: "downgrade"(&AlembicConfig cfg, str revision) -> Result[void, DbError];
    $static $method: "revision"(&AlembicConfig cfg, Option[str] message <- None, bool autogenerate <- true) -> Result[str, DbError];
}

$fn:"mapped_column"(Option[SaType] typ <- None, bool primary_key <- false, bool nullable <- true, bool index <- false, bool unique <- false) -> SaColumn;
$fn:"sa_relationship"(str argument, Option[str] back_populates <- None, str cascade <- "save-update, merge", str lazy <- "select") -> SaRelationshipProperty;
$fn:"sa_sessionmaker"(&SaEngine bind, bool autoflush <- true, bool expire_on_commit <- false) -> SessionMaker;
$fn:"sa_async_sessionmaker"(&AsyncSaEngine bind, bool expire_on_commit <- false) -> AsyncSessionMaker;
$fn:"sa_scoped_session"(SessionMaker factory) -> ScopedSession;
$fn:"sa_aliased"(str entity, Option[str] name <- None) -> SaAliasedClass;
$fn:"object_session"(Any instance) -> Option[SaSession];
$fn:"selectinload"(str attr) -> SaLoaderOption;
$fn:"joinedload"(str attr) -> SaLoaderOption;
$fn:"subqueryload"(str attr) -> SaLoaderOption;
$fn:"lazyload"(str attr) -> SaLoaderOption;
$fn:"raiseload"(str attr) -> SaLoaderOption;
$fn:"noload"(str attr) -> SaLoaderOption;
$fn:"defer"(str attr) -> SaLoaderOption;
$fn:"undefer"(str attr) -> SaLoaderOption;
$fn:"load_only"(&$list[str] attrs) -> SaLoaderOption;
$fn:"with_loader_criteria"(str entity, SaColumnElement where_criteria) -> SaLoaderOption;
```

---

# 22. UNIT OF WORK IDENTITY MAP FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_sa_transient  { $id: 0; str cls_name; }
$struct: $state_sa_pending    { $id: 1; str cls_name; }
$struct: $state_sa_persistent { $id: 2; str cls_name; str pk_key; }
$struct: $state_sa_dirty      { $id: 3; $list[str] dirty_attrs; }
$struct: $state_sa_deleted    { $id: 4; str pk_key; }
$struct: $state_sa_detached   { $id: 5; str pk_key; }

$stmac: ($name <- "sa_orm_unit_of_work_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_sa_transient;
    $transition: ($from <- &$state_sa_transient,  $to <- &$state_sa_pending,    $guard <- (session_add_called == true)) { $current_state <- &$state_sa_pending; }
    $transition: ($from <- &$state_sa_pending,    $to <- &$state_sa_persistent, $guard <- (insert_flushed_ok == true)) { $current_state <- &$state_sa_persistent; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_dirty,      $guard <- (mapped_attr_mutated == true)) { $current_state <- &$state_sa_dirty; }
    $transition: ($from <- &$state_sa_dirty,      $to <- &$state_sa_persistent, $guard <- (update_flushed_ok == true)) { $current_state <- &$state_sa_persistent; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_deleted,    $guard <- (session_delete_called == true)) { $current_state <- &$state_sa_deleted; }
    $transition: ($from <- &$state_sa_deleted,    $to <- &$state_sa_detached,   $guard <- (delete_committed_or_expunged == true)) { $current_state <- &$state_sa_detached; }
    $transition: ($from <- &$state_sa_persistent, $to <- &$state_sa_detached,   $guard <- (session_closed_or_expunged == true)) { $current_state <- &$state_sa_detached; }
}

$export: {
    SaDialectKind, SaPoolKind, SaIsolationLevel,
    SaPool, QueuePool, NullPool, StaticPool, AsyncAdaptedQueuePool,
    SaTransaction, SaRootTransaction, SaNestedTransaction, SaTwoPhaseTransaction,
    SaConnection, AsyncSaConnection, SaEngine, AsyncSaEngine,
    sa_create_engine, sa_create_async_engine, sa_engine_from_config,
    SaType, SaInteger, SaBigInteger, SaSmallInteger, SaString, SaText, SaUnicode,
    SaFloat, SaNumeric, SaBoolean, SaDate, SaDateTime, SaTime, SaInterval,
    SaLargeBinary, SaJSON, SaUUID, SaEnum, SaARRAY,
    SaForeignKey, SaColumn, SaPrimaryKeyConstraint, SaForeignKeyConstraint,
    SaUniqueConstraint, SaCheckConstraint, SaIndex, SaSequence, SaTable, SaMetaData, SaInspector, sa_inspect,
    SaColumnElement, SaBindParam, SaTextClause, SaCTE, SaSubquery, SaAlias, SaJoin, SaCase,
    SaSelect, SaInsert, SaUpdate, SaDelete,
    SaRowMapping, SaRow, SaScalarResult, SaMappingResult, SaResult, SaCursorResult,
    sa_select, sa_insert, sa_update, sa_delete, sa_text, sa_literal, sa_literal_column,
    sa_column, sa_table, sa_func, sa_and, sa_or, sa_not, sa_asc, sa_desc,
    sa_case, sa_cast, sa_coalesce, sa_union, sa_union_all, sa_bindparam,
    SaRegistry, DeclarativeBase, Mapped, SaRelationshipProperty, SaMapper, SaAliasedClass, SaLoaderOption,
    HybridProperty, AssociationProxy, SaEventBus,
    SaSessionTransaction, SaSession, AsyncSaSession, SessionMaker, AsyncSessionMaker, ScopedSession,
    AlembicConfig, AlembicOperations,
    mapped_column, sa_relationship, sa_sessionmaker, sa_async_sessionmaker, sa_scoped_session,
    sa_aliased, object_session, selectinload, joinedload, subqueryload, lazyload, raiseload, noload, defer, undefer, load_only, with_loader_criteria,
    $state_sa_transient, $state_sa_pending, $state_sa_persistent, $state_sa_dirty, $state_sa_deleted, $state_sa_detached,
    sa_orm_unit_of_work_fsm,
    SaFrameKind, SaFrameBound, SaWindow, SaLateral, SaValues, SaTableSample, SaExists, SaMerge, SaDDLElement, SaComputed, SaIdentity, SaServerDefault,
    SaTypeDecorator, SaDialectTypes, SaExecutionOptions, SaEventKind, SaEventRegistry, SaGenericFunction,
    sa_over, sa_window, sa_lateral, sa_values, sa_exists, sa_intersect, sa_except, sa_nullif, sa_extract, sa_tuple, sa_null, sa_true, sa_false, sa_distinct,
    sa_between, sa_any, sa_all, sa_type_coerce, sa_collate, sa_label, sa_bindparam_array, sa_create_table, sa_drop_table, sa_create_index, sa_drop_index,
    sa_create_schema, sa_drop_schema, sa_create_sequence, sa_ddl,
    MappedAsDataclass, SaColumnProperty, SaComposite, SaSynonym, SaQueryExpression, SaInheritance, SaCascade, SaSyncSession, SaRelationshipOptions, SaMapperArgs,
    SaAwaitableAttrs, AsyncScopedSession, SaInstanceState, AlembicOp, AlembicBatchOps, AlembicCommand, AlembicAutogenerateOptions, SqlAlchemyError,
    sa_validates, sa_reconstructor, sa_column_property, sa_composite, sa_synonym, sa_query_expression, sa_with_polymorphic, sa_aliased_flat, sa_contains_eager,
    sa_immediateload, sa_selectin_polymorphic, sa_defaultload, sa_undefer_group, sa_with_expression, sa_orm_insert, sa_orm_update, sa_orm_delete,
    sa_make_transient, sa_make_transient_to_detached, sa_close_all_sessions, sa_configure_mappers, sa_clear_mappers, sa_class_mapper,
    sa_attributes_flag_modified, sa_attributes_set_committed_value, sa_instance_state
};
```

---

# 22B. CORE SQL EXTENSIONS: WINDOWS, SET OPERATIONS, FUNCTIONS, DML FORMS, DDL, EXECUTION OPTIONS & EVENTS (`sqlalchemy::sql` / `sqlalchemy::engine`)

Execution classes (all of sections 1-7): building statements (`sa_select`, `.where`, `.join`, `compile`) is COMPUTE (pure AST construction, no I/O, immutable values); everything that executes (`execute`, `scalar*`, `begin`, `commit`, `Session.*`, `Alembic*`, `MetaData.create_all/reflect`, `SaInspector.*`) is ASYNC and is written in awaited form for the non-`Async*` classes (gap `R2-F4-02`, see [`std-db-library.md`](std-db-library.md) section 8.1). There is no SYNC-GATE API.

```vetra
# ---------- window functions, FILTER, LATERAL, VALUES, EXISTS ----------
$enum: SaFrameKind { Rows, Range, Groups }
$struct: SaFrameBound { Option[i64] offset; bool unbounded; bool current_row; }     # offset None + unbounded = UNBOUNDED, current_row = CURRENT ROW
$cls: "SaWindow" {
    $mtd:"partition_by"(&$list[SaColumnElement] cols) -> SaWindow;
    $mtd:"order_by"(&$list[SaColumnElement] cols) -> SaWindow;
    $mtd:"frame"(SaFrameKind kind, SaFrameBound start, SaFrameBound end) -> SaWindow;
    $mtd:"exclude"(str mode) -> SaWindow;                                    # "current row" | "group" | "ties" | "no others"
}
$cls: "SaColumnElementExt" {
    $mtd:"over"(Option[SaWindow] window <- None) -> SaColumnElement;
    $mtd:"filter"(SaColumnElement criterion) -> SaColumnElement;         # aggregate FILTER (WHERE ...)
    $mtd:"within_group"(&$list[SaColumnElement] order_by) -> SaColumnElement;   # percentile_cont / mode / string_agg ordering
    $mtd:"collate"(str collation) -> SaColumnElement;
    $mtd:"op"(str operator, SaColumnElement rhs) -> SaColumnElement;     # custom operator (e.g. "@>", "&&", "<->")
    $mtd:"contains"(Any other) -> SaColumnElement;
    $mtd:"startswith"(str prefix, bool autoescape <- false) -> SaColumnElement;
    $mtd:"endswith"(str suffix, bool autoescape <- false) -> SaColumnElement;
    $mtd:"regexp_match"(str pattern, Option[str] flags <- None) -> SaColumnElement;
    $mtd:"concat"(Any other) -> SaColumnElement;
    $mtd:"is_distinct_from"(Any other) -> SaColumnElement;
    $mtd:"is_not_distinct_from"(Any other) -> SaColumnElement;
    $mtd:"not_in"(&$list[Any] values) -> SaColumnElement;
    $mtd:"nulls_first"() -> SaColumnElement;
    $mtd:"nulls_last"() -> SaColumnElement;
    $mtd:"any_"() -> SaColumnElement;
    $mtd:"all_"() -> SaColumnElement;
    $mtd:"distinct"() -> SaColumnElement;
}
$cls: "SaLateral"   { $field: $dict[str, SaColumnElement] c; }
$cls: "SaValues"    { $mtd:"data"(&$list[$list[Any]] rows) -> SaValues; $mtd:"alias"(str name) -> SaAlias; }
$cls: "SaTableSample" { $static $method: "new"(Any selectable, f64 percent, Option[str] method <- None) -> SaTableSample; }
$cls: "SaExists"    { $mtd:"where"(SaColumnElement criterion) -> SaExists; $mtd:"correlate"(&$list[Any] froms) -> SaExists; }

$cls: "SaSelectExt" {
    $mtd:"lateral"(Option[str] name <- None) -> SaLateral;
    $mtd:"scalar_subquery"() -> SaColumnElement;
    $mtd:"exists"() -> SaExists;
    $mtd:"correlate"(&$list[Any] froms) -> SaSelect;
    $mtd:"correlate_except"(&$list[Any] froms) -> SaSelect;
    $mtd:"fetch"(u64 count, bool with_ties <- false, bool percent <- false) -> SaSelect;     # FETCH FIRST n ROWS ONLY | WITH TIES
    $mtd:"distinct_on"(&$list[SaColumnElement] cols) -> SaSelect;                            # PostgreSQL DISTINCT ON
    $mtd:"slice"(u64 start, u64 stop) -> SaSelect;
    $mtd:"add_columns"(&$list[SaColumnElement] cols) -> SaSelect;
    $mtd:"with_only_columns"(&$list[SaColumnElement] cols) -> SaSelect;
    $mtd:"column_descriptions"() -> $list[$dict[str, Any]];
    $mtd:"execution_options"(&SaExecutionOptions opts) -> SaSelect;
    $mtd:"prefix_with"(str hint) -> SaSelect;
    $mtd:"with_hint"(SaTable table, str text, Option[SaDialectKind] dialect <- None) -> SaSelect;   # MSSQL/Oracle/MySQL table hints
    $mtd:"intersect"(SaSelect other) -> SaSelect;
    $mtd:"intersect_all"(SaSelect other) -> SaSelect;
    $mtd:"except_"(SaSelect other) -> SaSelect;
    $mtd:"except_all"(SaSelect other) -> SaSelect;
    $mtd:"union_"(SaSelect other) -> SaSelect;
    $mtd:"union_all_"(SaSelect other) -> SaSelect;
}

$fn:"sa_over"(SaColumnElement fn_call, Option[&$list[SaColumnElement]] partition_by <- None, Option[&$list[SaColumnElement]] order_by <- None) -> SaColumnElement;
$fn:"sa_window"() -> SaWindow;
$fn:"sa_lateral"(Any selectable, Option[str] name <- None) -> SaLateral;
$fn:"sa_values"(&$list[SaColumn] columns, str name) -> SaValues;
$fn:"sa_exists"(Any selectable) -> SaExists;
$fn:"sa_intersect"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_except"(&$list[SaSelect] selects) -> SaSelect;
$fn:"sa_nullif"(Any a, Any b) -> SaColumnElement;
$fn:"sa_extract"(str field, Any expr) -> SaColumnElement;
$fn:"sa_tuple"(&$list[Any] elems) -> SaColumnElement;
$fn:"sa_null"() -> SaColumnElement;
$fn:"sa_true"() -> SaColumnElement;
$fn:"sa_false"() -> SaColumnElement;
$fn:"sa_distinct"(SaColumnElement c) -> SaColumnElement;
$fn:"sa_between"(SaColumnElement c, Any lo, Any hi, bool symmetric <- false) -> SaColumnElement;
$fn:"sa_any"(Any expr) -> SaColumnElement;
$fn:"sa_all"(Any expr) -> SaColumnElement;
$fn:"sa_type_coerce"(Any expr, SaType typ) -> SaColumnElement;
$fn:"sa_collate"(SaColumnElement c, str collation) -> SaColumnElement;
$fn:"sa_label"(str name, Any element) -> SaColumnElement;
$fn:"sa_bindparam_array"(str key, &$list[Any] values) -> SaBindParam;          # expanding IN (...) parameter

# SQL function registry: sa_func(name, args) resolves GenericFunction subclasses below; return types are derived from arguments
$enum: SaGenericFunction {
    Count, Sum, Avg, Min, Max, Now, CurrentDate, CurrentTime, CurrentTimestamp, LocalTime, LocalTimestamp,
    Coalesce, Char_length, Concat, Random, Rank, DenseRank, PercentRank, CumeDist, RowNumber, Ntile, Lag, Lead,
    FirstValue, LastValue, NthValue, Mode, PercentileCont, PercentileDisc, ArrayAgg, StringAgg, JsonAgg, GroupingSets, Rollup, Cube,
    CurrentUser, SessionUser, User, Cast, Extract, GenRandomUuid
}

# ---------- DML forms ----------
$cls: "SaInsertExt" {
    $mtd:"from_select"(&$list[str] names, SaSelect select, bool include_defaults <- true) -> SaInsert;
    $mtd:"inline"() -> SaInsert;
    $mtd:"with_cte"(SaCTE cte) -> SaInsert;
    $mtd:"on_duplicate_key_update"(&$dict[str, Any] set_) -> SaInsert;                       # MySQL/MariaDB dialect
    $mtd:"on_conflict_do_update_where"(&$list[str] index_elements, &$dict[str, Any] set_, SaColumnElement where_) -> SaInsert;
    $mtd:"on_conflict_on_constraint"(str constraint_name) -> SaInsert;                      # PostgreSQL
    $mtd:"values_many"(&$list[$dict[str, Any]] rows) -> SaInsert;                           # multi-VALUES
}
$cls: "SaUpdateExt" {
    $mtd:"from_"(&$list[Any] froms) -> SaUpdate;                                              # UPDATE .. FROM (PG/SQLite/MSSQL)
    $mtd:"ordered_values"(&$list[(str, Any)] pairs) -> SaUpdate;                              # MySQL SET order matters
    $mtd:"with_hint"(str text) -> SaUpdate;
    $mtd:"execution_options"(&SaExecutionOptions opts) -> SaUpdate;
}
$cls: "SaDeleteExt" {
    $mtd:"using"(&$list[Any] froms) -> SaDelete;                                              # DELETE .. USING (PG), multi-table (MySQL)
    $mtd:"with_hint"(str text) -> SaDelete;
}
$cls: "SaMerge"  { $static $method: "new"(SaTable target, Any source, SaColumnElement on) -> SaMerge; $mtd:"when_matched_update"(&$dict[str, Any] set_) -> SaMerge; $mtd:"when_matched_delete"() -> SaMerge; $mtd:"when_not_matched_insert"(&$dict[str, Any] vals) -> SaMerge; }   # MERGE (Oracle/MSSQL/PG 15+)

# ---------- DDL constructs ----------
$cls: "SaDDLElement" { $mtd:"compile"(Option[SaDialectKind] dialect <- None) -> str; $mtd:"execute_if"(SaDialectKind dialect) -> SaDDLElement; }
$fn:"sa_create_table"(SaTable t, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_table"(SaTable t, bool if_exists <- false) -> SaDDLElement;
$fn:"sa_create_index"(SaIndex i, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_index"(SaIndex i, bool if_exists <- false) -> SaDDLElement;
$fn:"sa_create_schema"(str name, bool if_not_exists <- false) -> SaDDLElement;
$fn:"sa_drop_schema"(str name, bool cascade <- false) -> SaDDLElement;
$fn:"sa_create_sequence"(SaSequence s) -> SaDDLElement;
$fn:"sa_ddl"(str statement) -> SaDDLElement;
$cls: "SaComputed"   { $static $method: "new"(str sqltext, bool persisted <- true) -> SaComputed; }     # GENERATED ALWAYS AS (...) STORED|VIRTUAL
$cls: "SaIdentity"   { $static $method: "new"(bool always <- false, i64 start <- 1i64, i64 increment <- 1i64, Option[i64] minvalue <- None, Option[i64] maxvalue <- None, bool cycle <- false) -> SaIdentity; }
$cls: "SaServerDefault" { $static $method: "new"(str sqltext) -> SaServerDefault; }
$cls: "SaTypeDecorator" {                                                                               # user-defined column types
    $field: SaType impl_type;
    $mtd:"process_bind_param"(Any value, SaDialectKind dialect) -> Result[Any, DbDataError];
    $mtd:"process_result_value"(Any value, SaDialectKind dialect) -> Result[Any, DbDataError];
    $mtd:"cache_ok"() -> bool;                                                                 # must be true for statement-cache eligibility
}
$cls: "SaDialectTypes" {                                                                                # dialect-specific types
    $static $method: "pg_jsonb"() -> SaType;  $static $method: "pg_hstore"() -> SaType;  $static $method: "pg_inet"() -> SaType;  $static $method: "pg_cidr"() -> SaType;
    $static $method: "pg_tsvector"() -> SaType;  $static $method: "pg_int4range"() -> SaType;  $static $method: "pg_tstzrange"() -> SaType;  $static $method: "pg_citext"() -> SaType;
    $static $method: "mysql_tinyint"(Option[u8] display <- None, bool unsigned <- false) -> SaType;  $static $method: "mysql_mediumtext"() -> SaType;  $static $method: "mysql_set"(&$list[str] values) -> SaType;  $static $method: "mysql_year"() -> SaType;
    $static $method: "oracle_number"(u8 precision, i8 scale) -> SaType;  $static $method: "oracle_raw"(u32 length) -> SaType;  $static $method: "oracle_vector"(u32 dims, str fmt) -> SaType;
    $static $method: "mssql_uniqueidentifier"() -> SaType;  $static $method: "mssql_money"() -> SaType;  $static $method: "mssql_datetimeoffset"() -> SaType;
}

# ---------- execution options & events ----------
$struct: SaExecutionOptions {
    Option[SaIsolationLevel] isolation_level;
    bool stream_results;                 # server-side cursor; rows pulled in yield_per batches
    Option[u32] yield_per;               # batch size for ORM/Core streaming, default None
    Option[u32] max_row_buffer;
    bool insertmanyvalues_page_size_set; # when true, insertmanyvalues_page_size is honoured
    u32  insertmanyvalues_page_size;     # default 1000 rows per INSERT .. VALUES batch
    Option[$dict[str, str]] schema_translate_map;
    bool populate_existing;              # ORM: overwrite identity-map state
    bool autoflush;                      # ORM
    Option[u32] timeout_ms;              # statement timeout, enforced via driver cancel
    bool compiled_cache_enabled;         # default true
    u32  compiled_cache_size;            # default 500 (LRU)
    bool no_parameters;
}
$enum: SaEventKind {
    BeforeCursorExecute, AfterCursorExecute, HandleError, Connect, FirstConnect, Checkout, Checkin, Close, Reset, Begin, Commit, Rollback,
    BeforeFlush, AfterFlush, AfterFlushPostexec, BeforeCommit, AfterCommit, AfterRollback, AfterBeginTransaction, AfterTransactionEnd, PersistentToDetached, PendingToPersistent, LoadedAsPersistent, DoOrmExecute,
    BeforeInsert, AfterInsert, BeforeUpdate, AfterUpdate, BeforeDelete, AfterDelete, InstrumentClass, SetAttribute, Init, Load, Refresh, Expire,
    BeforeCreate, AfterCreate, BeforeDrop, AfterDrop, ColumnReflect
}
$cls: "SaEventRegistry" {
    $static $method: "listen"(Any target, SaEventKind kind, fn(Any) -> void handler, bool once <- false, bool raw <- false, bool propagate <- false, bool retval <- false) -> void;
    $static $method: "contains"(Any target, SaEventKind kind, fn(Any) -> void handler) -> bool;
}
```

`SaColumnElementExt`, `SaSelectExt`, `SaInsertExt`, `SaUpdateExt`, `SaDeleteExt` are the extension method groups of `SaColumnElement`, `SaSelect`, `SaInsert`, `SaUpdate`, `SaDelete` of section 3 (split only to keep this section reviewable); `SaSessionExt`/`AsyncSaSessionExt` likewise extend `SaSession`/`AsyncSaSession`.

Event handlers run on the `$routine` that triggered them (flush handlers run inside the flush; they must not call `execute` on the same session: the guard raises `ERR_SQL_ALCHEMY_INVALID_REQUEST`). `SaEventKind::DoOrmExecute` may short-circuit a statement (cache layer) by returning `Some(result)`.

---

# 22C. ORM MAPPING DEPTH, INHERITANCE, LOADING STRATEGIES, ASYNC SESSION & ALEMBIC OPERATIONS (`sqlalchemy::orm`, `sqlalchemy::asyncio`, `alembic`)

```vetra
# ---------- mapping constructs ----------
$cls: "MappedAsDataclass" { $field: bool init; $field: bool repr; $field: bool eq; $field: bool order; $field: bool kw_only; $field: bool slots; }
$cls: "SaColumnProperty" { $static $method: "new"(Any expression, Option[SaType] typ <- None, bool deferred <- false, bool active_history <- false) -> SaColumnProperty; }   # column_property
$cls: "SaComposite"      { $static $method: "new"(str class_name, &$list[SaColumn] columns) -> SaComposite; }
$cls: "SaSynonym"        { $static $method: "new"(str name) -> SaSynonym; }
$cls: "SaQueryExpression"{ $static $method: "new"(Option[SaColumnElement] default_expr <- None) -> SaQueryExpression; }
$fn:"sa_validates"(&$list[str] attrs, bool include_removes <- false, bool include_backrefs <- true) -> fn(Any) -> Any;
$fn:"sa_reconstructor"() -> fn(Any) -> Any;                                                  # called after load, not after __init__
$fn:"sa_column_property"(Any expression, Option[SaType] typ <- None, bool deferred <- false) -> SaColumnProperty;
$fn:"sa_composite"(str class_name, &$list[SaColumn] columns) -> SaComposite;
$fn:"sa_synonym"(str name) -> SaSynonym;
$fn:"sa_query_expression"(Option[SaColumnElement] default_expr <- None) -> SaQueryExpression;
$fn:"sa_with_polymorphic"(str base, Any classes, Option[Any] selectable <- None, bool flat <- false) -> SaAliasedClass;
$fn:"sa_aliased_flat"(str entity, Option[str] name <- None, bool flat <- true) -> SaAliasedClass;
$fn:"sa_contains_eager"(str attr) -> SaLoaderOption;
$fn:"sa_immediateload"(str attr) -> SaLoaderOption;
$fn:"sa_selectin_polymorphic"(str base, &$list[str] classes) -> SaLoaderOption;
$fn:"sa_defaultload"(str attr) -> SaLoaderOption;
$fn:"sa_undefer_group"(str group) -> SaLoaderOption;
$fn:"sa_with_expression"(str attr, SaColumnElement expr) -> SaLoaderOption;
$fn:"sa_orm_insert"(str entity) -> SaInsert;                                                 # ORM-enabled bulk INSERT via Session.execute
$fn:"sa_orm_update"(str entity) -> SaUpdate;                                                 # synchronize_session = evaluate|fetch|auto|none
$fn:"sa_orm_delete"(str entity) -> SaDelete;

$enum: SaInheritance { Single, Joined, Concrete }
$enum: SaCascade { SaveUpdate, Merge, Expunge, Delete, DeleteOrphan, Refresh, All }
$enum: SaSyncSession { Auto, Evaluate, Fetch, None }

$struct: SaRelationshipOptions {
    Option[str] secondary;               # association table name
    Option[str] primaryjoin;  Option[str] secondaryjoin;
    Option[str] order_by;  Option[str] collection_class;     # "list" | "set" | "dict(keyfn)" | "ordering_list"
    bool viewonly;  bool uselist;  bool passive_deletes;  bool passive_updates;  bool single_parent;
    bool post_update;  Option[str] backref;  bool sync_backref;
    $list[SaCascade] cascade;            # default [SaveUpdate, Merge]; DeleteOrphan requires Delete
    str lazy;                            # select | joined | selectin | subquery | immediate | raise | raise_on_sql | noload | dynamic | write_only
    Option[u32] join_depth;
}
$struct: SaMapperArgs {
    SaInheritance inheritance;  Option[str] polymorphic_on;  Option[str] polymorphic_identity;  bool polymorphic_load_inline;
    Option[str] version_id_col;  Option[str] version_id_generator;      # optimistic locking: UPDATE .. WHERE version = ?, rowcount mismatch -> StaleDataError
    bool eager_defaults;  bool confirm_deleted_rows;  Option[$list[str]] primary_key;  Option[$list[str]] include_properties;  Option[$list[str]] exclude_properties;
}

# ---------- Session depth ----------
$cls: "SaSessionExt" {
    $mtd:"no_autoflush"() -> SaNoAutoflushGuard;                       # RAII: restores autoflush on $drop
    $mtd:"in_transaction"() -> bool;
    $mtd:"in_nested_transaction"() -> bool;
    $mtd:"is_modified"(Any instance, bool include_collections <- true) -> bool;
    $mtd:"new_instances"() -> $set[Any];
    $mtd:"dirty_instances"() -> $set[Any];
    $mtd:"deleted_instances"() -> $set[Any];
    $mtd:"identity_map_len"() -> u64;
    $mtd:"get_bind"(Option[str] mapper <- None) -> Option[SaEngine];
    $mtd:"connection"() -> Result[SaConnection, DbError];
    $mtd:"stream"(Any statement, Option[Any] params <- None) -> $iter[Result[SaRow, DbError]];       # server-side cursor; ASYNC form on AsyncSaSession
    $mtd:"refresh_with_for_update"(Any instance, bool nowait <- false, bool skip_locked <- false) -> Result[void, DbError];
    $mtd:"enable_relationship_loading"(Any instance) -> void;
    $mtd:"bulk_save_objects"(&$list[Any] objects, bool return_defaults <- false) -> Result[void, DbError];
    $mtd:"invalidate"() -> void;
    $mtd:"reset"() -> void;
    $mtd:"close_all"() -> void;
    $mtd:"make_transient"(Any instance) -> void;
    $mtd:"make_transient_to_detached"(Any instance) -> void;
}
$cls: "AsyncSaSessionExt" {
    $async $mtd:"stream"(Any statement, Option[Any] params <- None) -> $iter[Result[SaRow, DbError]];
    $async $mtd:"stream_scalars"(Any statement) -> $iter[Result[Any, DbError]];
    $async $mtd:"run_sync"(fn(&mut SaSession) -> Any sync_fn) -> Result[Any, DbError];
    $async $mtd:"begin"() -> Result[SaSessionTransaction, DbError];
    $async $mtd:"begin_nested"() -> Result[SaSessionTransaction, DbError];
    $async $mtd:"connection"() -> Result[AsyncSaConnection, DbError];
    $async $mtd:"get_one"(str entity_name, Any ident) -> Result[Any, DbError];
    $async $mtd:"expire_all_async"() -> void;
    $async $mtd:"aclose"() -> void;
    $mtd:"awaitable_attrs"(Any instance) -> SaAwaitableAttrs;         # AsyncAttrs: `await obj.awaitable_attrs.orders`
}
$cls: "AsyncScopedSession" { $mtd:"call"() -> Result[AsyncSaSession, DbError]; $async $mtd:"remove"() -> void; $static $method: "new"(AsyncSessionMaker factory, fn() -> u64 scopefunc) -> AsyncScopedSession; }
$cls: "SaAwaitableAttrs" { $async $mtd:"load"(str attr) -> Result[Any, DbError]; }
$fn:"sa_make_transient"(Any instance) -> void;
$fn:"sa_make_transient_to_detached"(Any instance) -> void;
$fn:"sa_close_all_sessions"() -> void;
$fn:"sa_configure_mappers"() -> Result[void, DbError];
$fn:"sa_clear_mappers"() -> void;
$fn:"sa_class_mapper"(str entity) -> Result[SaMapper, DbError];
$fn:"sa_attributes_flag_modified"(Any instance, str key) -> void;
$fn:"sa_attributes_set_committed_value"(Any instance, str key, Any value) -> void;
$fn:"sa_instance_state"(Any instance) -> SaInstanceState;
$struct: SaInstanceState { str key; bool transient; bool pending; bool persistent; bool detached; bool deleted; bool modified; bool expired; $list[str] unloaded; }

# ---------- Alembic operations (alembic.op / alembic.command / MigrationContext) ----------
$cls: "AlembicOp" {
    $static $method: "create_table"(str name, &$list[SaColumn] cols, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "drop_table"(str name, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "rename_table"(str old, str new_, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "add_column"(str table, SaColumn column, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "drop_column"(str table, str column, Option[str] schema <- None) -> Result[void, DbError];
    $static $method: "alter_column"(str table, str column, Option[SaType] type_ <- None, Option[bool] nullable <- None, Option[str] server_default <- None, Option[str] new_column_name <- None) -> Result[void, DbError];
    $static $method: "create_index"(str name, str table, &$list[str] columns, bool unique <- false) -> Result[void, DbError];
    $static $method: "drop_index"(str name, Option[str] table <- None) -> Result[void, DbError];
    $static $method: "create_foreign_key"(str name, str source, str referent, &$list[str] local_cols, &$list[str] remote_cols, Option[str] ondelete <- None) -> Result[void, DbError];
    $static $method: "create_unique_constraint"(str name, str table, &$list[str] cols) -> Result[void, DbError];
    $static $method: "create_check_constraint"(str name, str table, SaColumnElement condition) -> Result[void, DbError];
    $static $method: "create_primary_key"(str name, str table, &$list[str] cols) -> Result[void, DbError];
    $static $method: "drop_constraint"(str name, str table, Option[str] type_ <- None) -> Result[void, DbError];
    $static $method: "execute"(Any sqltext) -> Result[void, DbError];
    $static $method: "bulk_insert"(SaTable table, &$list[$dict[str, Any]] rows) -> Result[void, DbError];
    $static $method: "batch_alter_table"(str table, Option[str] recreate <- None) -> AlembicBatchOps;      # SQLite "move and copy"
    $static $method: "get_bind"() -> SaConnection;
    $static $method: "f"(str name) -> str;                                                                     # naming-convention token
}
$cls: "AlembicBatchOps" { $mtd:"add_column"(SaColumn c) -> void; $mtd:"drop_column"(str name) -> void; $mtd:"alter_column"(str name, Option[SaType] type_ <- None, Option[bool] nullable <- None) -> void; $mtd:"create_index"(str name, &$list[str] cols) -> void; $mtd:"drop_constraint"(str name) -> void; }
$cls: "AlembicCommand" {
    $static $method: "init"(&AlembicConfig cfg, str directory, str template <- "generic") -> Result[void, DbError];
    $static $method: "current"(&AlembicConfig cfg, bool verbose <- false) -> Result[$list[str], DbError];
    $static $method: "heads"(&AlembicConfig cfg, bool verbose <- false) -> Result[$list[str], DbError];
    $static $method: "branches"(&AlembicConfig cfg) -> Result[$list[str], DbError];
    $static $method: "history"(&AlembicConfig cfg, Option[str] rev_range <- None) -> Result[$list[str], DbError];
    $static $method: "stamp"(&AlembicConfig cfg, str revision, bool purge <- false) -> Result[void, DbError];
    $static $method: "merge"(&AlembicConfig cfg, &$list[str] revisions, Option[str] message <- None) -> Result[str, DbError];
    $static $method: "check"(&AlembicConfig cfg) -> Result[void, DbError];                                     # fails if autogenerate would produce ops
    $static $method: "show"(&AlembicConfig cfg, str revision) -> Result[str, DbError];
    $static $method: "ensure_version"(&AlembicConfig cfg) -> Result[void, DbError];
    $static $method: "edit"(&AlembicConfig cfg, str revision) -> Result[void, DbError];
}
$struct: AlembicAutogenerateOptions { bool compare_type; bool compare_server_default; bool include_schemas; bool render_as_batch; Option[str] version_table; Option[str] version_table_schema; bool transaction_per_migration; bool transactional_ddl; }
```

## 22C.1 ORM instance lifecycle (state mapping)

| SQLAlchemy state | Vetra `$stmac` state (section 5) | Entered by | `SaInstanceState` flags |
| :--- | :--- | :--- | :--- |
| transient | `$state_sa_transient` | construction, `make_transient` | `transient` |
| pending | `$state_sa_pending` | `Session.add` | `pending` |
| persistent | `$state_sa_persistent` (clean) / `$state_sa_dirty` (mutated) | flush INSERT / load / refresh | `persistent`, `modified` when dirty |
| deleted | `$state_sa_deleted` | `Session.delete` + flush | `deleted` |
| detached | `$state_sa_detached` | commit of delete, `expunge`, `close` | `detached`, `unloaded` lists attributes that can no longer be loaded (access raises `ERR_SQL_ALCHEMY_DETACHED_INSTANCE`) |

## 22C.2 Worked example: joined inheritance, optimistic lock, window query, streaming, Alembic

```vetra
at $env:$path::$default <- "std.sqlalchemy" get { "sa_create_async_engine", "sa_async_sessionmaker", "sa_select", "sa_func", "sa_window", "SaExecutionOptions", "AlembicCommand", "AlembicConfig" }

$async $fn:"top_orders_per_customer"(&AsyncSaEngine engine) -> Result[u64, DbError] {
    $var: AsyncSessionMaker maker <- sa_async_sessionmaker(engine, false);
    $var: AsyncSaSession session <- maker.call()?;
    # rank orders per customer by total, keep top 3 (window function inside a CTE)
    $var: SaWindow w <- sa_window().partition_by([sa_column("customer_id", None)]).order_by([sa_desc(sa_column("total", None))]);
    $var: SaCTE ranked <- sa_select([sa_column("id", None), sa_column("customer_id", None), sa_column("total", None),
                                   sa_func("rank", []).over(Some(w)).label("rk")]).select_from(sa_table("orders", ["id", "customer_id", "total"])).cte(Some("ranked"), false);
    $var: SaSelect stmt <- sa_select([ranked.c["id"], ranked.c["total"]]).where(ranked.c["rk"].op("<=", sa_literal(3i64, None)));
    $var: SaExecutionOptions opts <- SaExecutionOptions { stream_results: true, yield_per: Some(500u32), compiled_cache_enabled: true, compiled_cache_size: 500u32 };
    $var: u64 n <- 0u64;
    for ($var: Result[SaRow, DbError] row in session.stream(stmt.execution_options(&opts), None).await) {
        $var: SaRow r <- row?;
        n <- n + 1u64;
    }
    session.commit().await?;
    $ret Ok(n);
}

$async $fn:"migrate_to_head"(str ini_path) -> Result[void, DbError] {
    $var: AlembicConfig cfg <- AlembicConfig::new(ini_path);
    AlembicCommand::check(&cfg).await?;            # refuse to run when models and DB diverge (CI gate)
    $ret AlembicOperations::upgrade(&cfg, "head").await;
}
```

---

# 23. END-TO-END WORKED EXAMPLE (basic; extended example in 5C.2)

```vetra
at $env:$path::$default <- "std.sqlalchemy" get { "sa_create_async_engine", "sa_async_sessionmaker", "sa_select", "selectinload" }

$async $fn:"sqlalchemy_core_and_orm_demo"() -> Result[void, DbError] {
    $var: AsyncSaEngine engine <- sa_create_async_engine("postgresql+asyncpg://localhost/vetra", false, 8u32, 16u32, true)?;
    $var: AsyncSessionMaker maker <- sa_async_sessionmaker(&engine, false);
    $var: AsyncSaSession session <- maker.call()?;
    $var: SaSelect stmt <- sa_select(["User"]).options([selectinload("orders")]).limit(25u64);
    $var: SaResult res <- session.execute(stmt, None).await?;
    session.commit().await?;
    engine.dispose().await;
    $ret Ok(());
}
```

---

# 24. EXTENDED API REFERENCE: ERRORS, OWNERSHIP, EDGE CASES, PERFORMANCE, PARITY & TESTS (`$std::sqlalchemy`)

## 24.1 Error enum `SqlAlchemyError` (`E8050..E8069`)

> **Convention (`ERR-RANGE`)**: `SqlAlchemyError` -> `@error_band("E8050..E8069")` (slot of [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12, prefix `ERR_SQL_ALCHEMY_`). All 20 slots are used. Database-level failures raised by the driver remain the PEP 249 structs of [`std-db-library.md`](std-db-library.md) section 5B and are wrapped, never re-coded: `SqlAlchemyError` only classifies SQLAlchemy-layer faults. The legacy structs `StaleDataError` (E8011), `NoResultFound` (E8012), `MultipleResultsFound` (E8013), `ObjectDeletedError` (E8014) keep their reserved codes; the enum variants below are the symbolic classification (`kind()`), not alternative numbers.

```vetra
@error_band("E8050..E8069")
$enum: SqlAlchemyError : u16 {
    ERR_SQL_ALCHEMY_NO_RESULT_FOUND           = 8050,   # one() / scalar_one() found 0 rows
    ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND    = 8051,   # one() / scalar_one_or_none() found > 1 rows
    ERR_SQL_ALCHEMY_DETACHED_INSTANCE         = 8052,   # unloaded attribute accessed after the Session closed / instance expunged
    ERR_SQL_ALCHEMY_STALE_DATA                = 8053,   # version_id_col or UPDATE/DELETE rowcount mismatch on flush
    ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY       = 8054,   # unit-of-work topological sort found an unresolvable FK cycle (use post_update)
    ERR_SQL_ALCHEMY_MISSING_GREENLET          = 8055,   # implicit lazy load on AsyncSaSession without eager loader / awaitable_attrs
    ERR_SQL_ALCHEMY_ALEMBIC_REVISION          = 8056,   # multiple heads, missing revision script, or branch conflict
    ERR_SQL_ALCHEMY_INVALID_REQUEST           = 8057,   # API used in the wrong state (execute inside flush event, begin on active TX)
    ERR_SQL_ALCHEMY_ARGUMENT                  = 8058,   # bad argument combination (DeleteOrphan without Delete, unknown loader strategy)
    ERR_SQL_ALCHEMY_COMPILE                   = 8059,   # statement cannot be compiled for the dialect (unsupported RETURNING, DISTINCT ON)
    ERR_SQL_ALCHEMY_UNMAPPED_INSTANCE         = 8060,   # add()/delete() of an object whose class is not mapped
    ERR_SQL_ALCHEMY_FLUSH                     = 8061,   # flush failed; the session transaction is in "inactive" state until rollback()
    ERR_SQL_ALCHEMY_OBJECT_DELETED            = 8062,   # refresh/lazy load of an instance whose row no longer exists
    ERR_SQL_ALCHEMY_INACTIVE_TRANSACTION      = 8063,   # operation attempted on a transaction that must first be rolled back
    ERR_SQL_ALCHEMY_NO_REFERENCED_TABLE       = 8064,   # ForeignKey target not present in MetaData at create time
    ERR_SQL_ALCHEMY_REFLECTION                = 8065,   # reflection failed (table not found, unsupported type with strict reflection)
    ERR_SQL_ALCHEMY_POOL_EXHAUSTED            = 8066,   # QueuePool pool_size + max_overflow exhausted past pool_timeout
    ERR_SQL_ALCHEMY_ASYNC_MISUSE              = 8067,   # sync API called on an async engine/session outside run_sync
    ERR_SQL_ALCHEMY_DIALECT_UNSUPPORTED       = 8068,   # URL scheme / driver pair not registered
    ERR_SQL_ALCHEMY_MIGRATION_FAILED          = 8069    # a migration step raised; transaction (if transactional DDL) rolled back
}
```

| Legacy variant (round 1) | Now |
| :--- | :--- |
| `NoResultFound`=8050 | `ERR_SQL_ALCHEMY_NO_RESULT_FOUND` |
| `MultipleResultsFound`=8051 | `ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND` |
| `DetachedInstance`=8052 | `ERR_SQL_ALCHEMY_DETACHED_INSTANCE` |
| `StaleDataError`=8053 | `ERR_SQL_ALCHEMY_STALE_DATA` |
| `CircularDependency`=8054 | `ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY` |
| `MissingGreenlet`=8055 | `ERR_SQL_ALCHEMY_MISSING_GREENLET` (Vetra has no greenlets; the name is retained for parity, the cause is "lazy load needs an `await`") |
| `AlembicRevisionError`=8056 | `ERR_SQL_ALCHEMY_ALEMBIC_REVISION` |

## 24.2 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & unit of work | `$vmem` tier | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- | :--- |
| `SaEngine` / `AsyncSaEngine` | owns dialect + pool (`pool_size` 5, `max_overflow` 10, `pool_timeout` 30 s, `pool_recycle` -1, `pool_pre_ping`); `dispose` closes idle sockets and invalidates checked-out ones on return | pool metadata `$tier2_dram` | `Sync`; one engine per DB per process | compiled-SQL cache LRU(500) keyed by AST structure hash: lookup O(1), compile O(nodes) |
| `SaConnection` / `AsyncSaConnection` | borrows a pool slot; `close` returns it with reset-on-return (rollback) | row buffer `$tier2_dram` | not `Sync` (one in-flight statement) | execute O(1) + O(rows) |
| `SaSession` / `AsyncSaSession` | owns identity map + new/dirty/deleted sets; `commit` runs flush then COMMIT; `expire_on_commit` false by default | identity map `$tier2_dram` (weak by default: unreferenced clean instances are collectable) | **not** `Sync`; one session per request / `$routine` | flush: dirty detection O(dirty), unit-of-work topological sort O(V+E) over mapped tables |
| `SaSelect`/`SaInsert`/... statement ASTs | immutable, structurally shared (`Shared[Node]`); builder methods return new statements | arena `$tier2_dram` | `Sync` | each builder O(1) amortised (persistent structure) |
| `SaLoaderOption` | attached to statement; immutable | - | `Sync` | `raiseload("*")` turns any implicit load into `ERR_SQL_ALCHEMY_INVALID_REQUEST` |
| `SaMetaData` / `SaTable` | owns tables; reflection fills it | `$tier2_dram` | `Sync` after construction; `reflect` needs `&mut` | `create_all` topologically sorts FK graph O(T+F) |
| `AlembicConfig` / scripts | owns script directory handle | - | single-threaded per migration run (advisory DB lock) | upgrade steps run in revision order |

## 24.3 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Lazy load on `AsyncSaSession` | fails with `ERR_SQL_ALCHEMY_MISSING_GREENLET` unless `selectinload`/`joinedload`/`awaitable_attrs` is used |
| `scalar_one_or_none()` on 2 rows | `Err(ERR_SQL_ALCHEMY_MULTIPLE_RESULTS_FOUND)` |
| `begin_nested()` rollback | rolls back to the SAVEPOINT only; outer transaction stays active; the nested objects' state is expired |
| flush failure | session transaction becomes inactive: only `rollback()` is accepted (`ERR_SQL_ALCHEMY_INACTIVE_TRANSACTION` otherwise) |
| `expire_on_commit = true` + detached instance | attribute access on expired attrs after close raises `ERR_SQL_ALCHEMY_DETACHED_INSTANCE`; default false avoids the trap |
| `version_id_col` mismatch | `UPDATE .. WHERE id=? AND version=?` rowcount 0 -> `StaleDataError` (E8011 / `ERR_SQL_ALCHEMY_STALE_DATA`); never silently overwrites |
| `insertmanyvalues` | multi-row ORM/Core INSERT is batched `insertmanyvalues_page_size` (1000) rows per statement; with RETURNING rows are matched back by sentinel columns so primary keys are assigned in input order |
| `in_()` with 0 values | renders an always-false expression (`1 != 1`), never invalid SQL |
| `in_()` with > driver parameter limit (PG 32767, SQLite 32766/999 old, MSSQL 2100) | expanding bindparam is split into `IN` chunks joined with `OR`; or use `sa_bindparam_array` with `= ANY($1)` on PostgreSQL |
| DISTINCT ON / RETURNING on unsupported dialect | `ERR_SQL_ALCHEMY_COMPILE` at compile time, not at execution |
| `stream_results` on a driver without server-side cursors | falls back to buffered fetch with a `$warn` diagnostic; memory bound is then the result size |
| `Alembic` autogenerate | diffs `DeclarativeBase` metadata against `SaInspector`; detects added/removed tables, columns, nullable changes, indexes, unique/FK constraints; `compare_type` off by default; never emits data migrations; output is deterministic (sorted by dependency then name) |
| `Alembic` on non-transactional-DDL dialects (MySQL, Oracle) | no atomic upgrade: `transaction_per_migration` per step; failed step leaves `alembic_version` at the previous revision and reports `ERR_SQL_ALCHEMY_MIGRATION_FAILED` with the step index |
| Two Alembic heads | `upgrade head` refuses (`ERR_SQL_ALCHEMY_ALEMBIC_REVISION`); `merge` required |

## 24.4 Performance & determinism notes

- Statement cache hit rate is exposed by `SaEngine.cache_info()` (hits/misses/size); a `SaTypeDecorator` with `cache_ok == false` disables caching for statements using it (and logs once).
- `Session.flush` batches INSERTs of the same mapper with `executemany`/`insertmanyvalues` and UPDATEs by primary key set; order is deterministic (mapper dependency order, then insertion order), so lock acquisition order is stable across runs, minimising deadlocks.
- No floating-point transformation is applied to values: `SaNumeric(asdecimal=true)` returns `$std::decimal::Decimal` with the declared scale; `SaFloat` round-trips IEEE-754 exactly.

## 24.5 Migration table (upstream -> Vetra)

| SQLAlchemy 2.x | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `create_engine`, pool | `soci::connection_pool` | `HikariDataSource` | `create_engine`, `QueuePool` | `sqlx::Pool`, `r2d2` | `sa_create_engine`, `SaPoolKind` |
| Core expression | `sqlpp11` | jOOQ DSL | `select()`, `func`, `over()` | `sea_query`, `diesel::dsl` | `sa_select`, `sa_func`, `SaWindow` |
| Declarative ORM | `ODB` | JPA `@Entity` | `DeclarativeBase`, `Mapped` | `SeaORM entity`, `diesel table!` | `DeclarativeBase`, `Mapped[T]`, `mapped_column` |
| Unit of work | none | `EntityManager`, flush modes | `Session` | explicit repository | `SaSession` |
| Loading strategies | none | `FetchType`, `@EntityGraph` | `selectinload`, `joinedload` | explicit joins | `SaLoaderOption` family |
| Inheritance | ODB inheritance | `@Inheritance` | single/joined/concrete table | none | `SaInheritance`, `SaMapperArgs` |
| Optimistic lock | none | `@Version` | `version_id_col` | none | `SaMapperArgs.version_id_col` |
| Async | none | Hibernate Reactive | `AsyncSession`, `AsyncEngine` | `sqlx` (async only) | `AsyncSaSession`, `AsyncSaEngine` |
| Migrations | none | Flyway, Liquibase | Alembic | `diesel_migrations`, `sea-orm-migration` | `AlembicCommand`, `AlembicOp` |
| Not provided | `Session.query()` legacy Query API (use `sa_select` + `Session.execute`); `ext.automap`/`ext.declarative` legacy base classes; `greenlet`-based implicit IO (Vetra uses explicit `await`); string SQL fragments without `sa_text`; `bake` extension | | | | |

## 24.6 Test & benchmark guidance

```vetra
$test: "sqlalchemy_error_codes_are_absolute" {
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_NO_RESULT_FOUND as u16, 8050u16);
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_MISSING_GREENLET as u16, 8055u16);
    assert_eq(SqlAlchemyError::ERR_SQL_ALCHEMY_MIGRATION_FAILED as u16, 8069u16);
}

$test: "select_ast_compiles_per_dialect" {
    $var: SaSelect q <- sa_select(["User"]).options([selectinload("orders"), raiseload("*")]).limit(10u64);
    $var: str pg <- q.compile(Some(SaDialectKind::PostgreSQL));
    $var: str ms <- q.compile(Some(SaDialectKind::MSSQL));
    assert_true(pg.contains("LIMIT 10"));
    assert_true(ms.contains("TOP") || ms.contains("FETCH FIRST 10"));
}

$test: "in_clause_with_empty_list_is_always_false" {
    $var: SaSelect q <- sa_select([sa_column("id", None)]).select_from(sa_table("t", ["id"])).where(sa_column("id", None).in_([]));
    assert_true(q.compile(Some(SaDialectKind::SQLite)).contains("1 != 1"));
}

$test: "distinct_on_is_rejected_on_mysql" {
    $var: SaSelect q <- sa_select([sa_column("a", None)]).distinct_on([sa_column("a", None)]);
    assert_eq(q.compile_checked(Some(SaDialectKind::MySQL)).unwrap_err(), SqlAlchemyError::ERR_SQL_ALCHEMY_COMPILE);
}

$bench: "sqlalchemy_core_compiled_cache_hit"(iterations: 100000, warmup: 1000) {
    $var: SaSelect s <- sa_select(["Account"]).limit(1u64);
    black_box(s.compile(Some(SaDialectKind::PostgreSQL)));   # second and later calls are structural cache hits
}

$bench: "session_flush_10k_inserts"(iterations: 5, warmup: 1) {
    # AsyncSaSession.add_all(10_000 mapped instances); flush -> insertmanyvalues pages of 1000; report rows/s
    black_box(0u64);
}
```

Fuzz/property tests: statement-AST round trip (`compile` of random well-typed ASTs must never produce SQL that the dialect-specific grammar fixture rejects); unit-of-work property test (any DAG of mapped objects flushes in an order satisfying every FK, or raises `ERR_SQL_ALCHEMY_CIRCULAR_DEPENDENCY`).

## 24.7 Cross-links

[`std-db-library.md`](std-db-library.md) (drivers, PEP 249 errors, pool FSM), [`std-db-orm-library.md`](std-db-orm-library.md) (lightweight ORMs), [`std-dataframe-library.md`](std-dataframe-library.md) (`read_sql`), [`database-engine.md`](../../engines/database-engine.md), [`std-errors-library.md`](../core/std-errors-library.md) section 13.

## Value container mapping

The module stores its values in the unified value container (docs/conventions/unified-value-container-format.md section 15), as the storage format only.

* `orm_session_to_container` / `orm_session_from_container` (`orm_container` part): the identity map of an `OrmSession` as one record; each instance a nested record of five text column names with uint values (model, pk, state, dirty, version).

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| session identity map | struct, nested record per instance, text names + uint values | entity field values are not held by the module (only handles and state); OrmOp lists are derived and not stored; registry and metadata are not stored |
