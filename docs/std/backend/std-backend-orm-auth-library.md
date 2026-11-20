# STANDARD DJANGO-CLASS ORM, MIGRATIONS, AUTH & AUTO-ADMIN LIBRARY ($std::backend::orm, auth, admin)

- **NOTE**: This specification defines **`$std::backend::orm`**, **`$std::backend::auth`**, and **`$std::backend::admin`** (member modules of the [`std-backend`](std-backend-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers Django-style batteries-included data & security tooling: declarative `$@Model`/`Model`/`ModelManager`/all `Field`s/`Window`/`DjangoOrmSignalBus`/`DbRouter`, an immutable composable `QuerySet[M]` (`select_related`, `prefetch_related`, `annotate`, `aggregate`, `F`, `Q`, `Case`/`When`, keyset/offset pagination, `SAVEPOINT` transactions, read-replica routing) across PostgreSQL, MySQL/MariaDB, and SQLite ([`$std::$file::binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md) & [`$std::db`](../db/std-db-library.md); pairs with [`$std::sqlalchemy`](../db/std-db-orm-library.md) & [`$std::orm`](../db/std-db-orm-library.md), powered at runtime by [`database-engine.md`](../../engines/database-engine.md)), AST `makemigrations` + lock-safe `MigrationRunner` with an expand/contract (zero-downtime) mode, `Argon2id`/`scrypt`/`bcrypt`/`PBKDF2` hashing, `JWT`/`JWKS`/`OAuth2`+`OIDC` PKCE/Passkeys/Sessions/CSRF/TOTP/**RBAC + Row-Level ABAC** (backed by [`$std::crypto::kdf`](../crypto/std-crypto-primitives-library.md) & [`$std::crypto::ecc`](../crypto/std-crypto-primitives-library.md)), and `$@AdminModel` auto-generated CRUD admin endpoints + hash-chained immutable Audit Logs.
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation that touches a database connection, the network (JWKS/OIDC discovery/SMTP-free flows), the session store or the audit log is `ASYNC` and is spelled `-> $handle[Result[T, OrmAuthError]]` (completes via `$intr`/`$intr_cycle`; never blocks an OS thread; cancellation = drop the `$handle`, which rolls back an in-flight statement). Pure builders (`QuerySet` chaining, `Q`/`F`/`Case` trees, `RbacPolicy` evaluation, claim validation after keys are cached, PHC parsing) are `COMPUTE` and return plain values. The **only** `SYNC-GATE`s in this library are the constant-time zeroization of password/secret buffers (`PasswordHasher`, `JwtCodec` private keys, TOTP secrets) and the strict durability fence that makes an audit-log record durable before the admin write that produced it is acknowledged. Section 2.0 lists the class of every API group. The legacy `Result[T, string]` signatures of the first round are replaced by the typed [`OrmAuthError`](#7-typed-error-model-ormautherror) (the `string` form is `err.message()`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents
1. Architecture, memory-tier binding & execution classes
2. Declarative `$@Model` ORM: fields, `Meta`, constraints, lookups
3. `QuerySet[M]`, expressions, transactions, routing, signals
4. AST schema migrations (`$stmac`) & zero-downtime expand/contract
5. Authentication: password hashing, JWT/JWKS, OAuth2/OIDC, refresh rotation
6. Sessions, CSRF, TOTP/HOTP, WebAuthn passkeys, RBAC/ABAC, throttling
7. Typed error model (`OrmAuthError`)
8. Auto-generated admin & audit trail
9. Unified `$export` manifest
10. Ownership, thread-safety & complexity
11. Cross-language mapping & migration tables
12. Performance & platform notes
13. Testing & benchmark guidance
14. Worked examples
15. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY-TIER BINDING & EXECUTION CLASSES

| Module | Responsibility | Memory tier / placement |
| :--- | :--- | :--- |
| `$std::backend::orm::model` | `Model`, fields, `Meta`, constraints, `ModelManager` | descriptors in `$tier2_dram` (immutable, shared); row buffers `$tier2_dram` |
| `$std::backend::orm::query` | `QuerySet[M]`, `Q`/`F`/expressions, SQL lowering, pagination | AST nodes arena-allocated in `$tier2_dram`; no per-node heap churn |
| `$std::backend::orm::tx` | `DbTransaction`, pools, `DbRouter`, savepoints | connection state `$tier2_dram`; socket buffers via `$std::net` |
| `$std::backend::orm::migrate` | autodetector, `MigrationRunner`, `orm_migration_fsm` | plan graph `$tier2_dram`; large backfill batches may stream from `$tier5_storage` |
| `$std::backend::auth::hash` | `PasswordHasher` | Argon2id memory matrix in mlock-ed `$tier2_dram` (or `$tier1_secure_sram` alias when the platform offers it); zeroized by the SYNC-GATE |
| `$std::backend::auth::token` | `JwtCodec`, JWKS cache, `OidcClient`, refresh rotation | signing keys never leave `$tier1_secure_sram`/mlock-ed DRAM; public JWKS cache `$tier2_dram` |
| `$std::backend::auth::session` | `SessionStore`, CSRF, `TotpMfa`, `WebAuthnPasskey` | session payloads `$tier2_dram` with spill to Redis/DB; never `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` for secrets |
| `$std::backend::auth::policy` | `RbacPolicy`, ABAC row rules, `Throttle` | immutable post-setup `$tier2_dram` |
| `$std::backend::admin` | `AdminSite`, `AdminModelConfig`, `AuditLog` | audit segments append-only on `$tier5_storage` (WORM option) |

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `Q`, `F`, `Value`, `Case`, `When`, aggregates, `Window`, `Subquery`, `Exists`, every `QuerySet` builder method (`filter`, `exclude`, `order_by`, `annotate`, `select_related`, ...) | `COMPUTE` | pure AST construction; `QuerySet` is an immutable value (each call returns a new node sharing structure) |
| Terminal operations: `fetch_all`, `get`, `first`, `last`, `count`, `exists`, `aggregate`, `values`, `create`, `bulk_create`, `bulk_update`, `update`, `delete`, `iterator`, `explain`, `paginate_*` | `ASYNC` | `$handle[Result[T, OrmAuthError]]`; statements are pipelined on one connection when issued inside one `DbTransaction` |
| `DbTransaction::begin_atomic/commit/rollback`, `savepoint`, `rollback_to`, `release` | `ASYNC` | `COMMIT` is acknowledged only after the backend's WAL fsync reply; the strict durability fence is inside the server, the client merely awaits it |
| `MigrationRunner::makemigrations` (diff only) | `COMPUTE` + `ASYNC` file I/O | diff is pure; reading/writing migration files uses `$std::fs` async |
| `MigrationRunner::migrate_*`, `rollback_to`, backfill | `ASYNC` | holds a migration advisory lock lease |
| `PasswordHasher::hash/verify` | `ASYNC` | run on the compute pool (`$std::concurrency` blocking-pool class `cpu`), never inline on the event loop; the constant-time compare and buffer zeroization inside are `SYNC-GATE` |
| `JwtCodec::sign/verify` (cached keys) | `COMPUTE`; `verify_with_jwks` with a cold cache and every `OidcClient` call | `ASYNC` | network fetch of JWKS/discovery document |
| `SessionStore`, `RefreshTokenStore`, `Throttle` | `ASYNC` | store backends: memory, Redis ([`$std::redis`](../db/std-db-nosql-library.md)), Postgres |
| `TotpMfa::verify_code`, `generate_*` | `COMPUTE` (HMAC) ; replay-guard table access `ASYNC` | secrets zeroized by SYNC-GATE |
| `WebAuthnPasskey` | `COMPUTE` for CBOR/COSE/attestation parsing; credential/challenge persistence `ASYNC` | |
| `RbacPolicy::authorize` | `COMPUTE` | ABAC rules are `$fn(&JwtClaims, &str) -> bool` and must be pure and non-blocking |
| `AdminSite` request handling, audit append | `ASYNC` | audit record is durable before the HTTP 2xx is produced (strict durability fence, SYNC-GATE) |

> **Calling convention**: every `$fn` marked `ASYNC` may be called with `$await` from an `$async` context or driven with `$spawn`; a call from a non-async context returns the `$handle` which must be awaited (see [`std-concurrency-library.md`](../core/std-concurrency-library.md)). Return types in the declarations below are written in full (`$handle[Result[T, E]]`); a plain `Result[T, E]` is therefore always a `COMPUTE` function.

---

# 2. DECLARATIVE `$@Model` ORM: FIELDS, `Meta`, CONSTRAINTS, LOOKUPS (`$std::backend::orm`)

## 2.1 Backends, pool configuration, base traits

```vetra
$enum: DbBackendKind { Postgres, MySql, MariaDb, SqliteWal }
$enum: OnDeleteRule  { CASCADE, SET_NULL, SET_DEFAULT, PROTECT, RESTRICT, DO_NOTHING }
$enum: IsolationLevel { ReadUncommitted, ReadCommitted, RepeatableRead, Serializable }

$struct: DbPoolConfig {
    DbBackendKind backend;
    string primary_dsn;
    $list[string] read_replica_dsns;
    u32 max_connections        <- 32u32;
    u32 min_idle               <- 2u32;
    u64 acquire_timeout_ms     <- 5000u64;
    u64 lock_timeout_ms        <- 3000u64;
    u64 statement_timeout_ms   <- 30000u64;
    u64 max_lifetime_ms        <- 1800000u64;  # recycle connections every 30 min
    bool prepared_statement_cache <- true;
    u32 statement_cache_size   <- 256u32;
    IsolationLevel default_isolation <- IsolationLevel::ReadCommitted;
}

# Declarative Model base & Manager (Django ORM parity; pairs with $std::sqlalchemy & $std::orm)
$trait: Model {
    $fn:"save"(Option[$list[string]] update_fields <- None, bool force_insert <- false) -> $handle[Result[void, OrmAuthError]];
    $fn:"delete"() -> $handle[Result[u64, OrmAuthError]];             # returns rows removed incl. cascades
    $fn:"refresh_from_db"(Option[$list[string]] fields <- None) -> $handle[Result[void, OrmAuthError]];
    $fn:"full_clean"() -> Result[void, ValidationErrors];                 # COMPUTE: field validators + clean() + unique checks deferred to save
    $fn:"pk"() -> Any;
    $fn:"meta"() -> &ModelMeta;
}

$struct: ValidationErrors { $map[string, $list[string]] by_field; $list[string] non_field; }
```

> **PENDING CONVENTION (R2-G2-06)**: the decorators `$@Model` and `$@AdminModel` named in the module overview have no definition in `docs/conventions/`; they are proposed as declarative class decorators that register the class with the ORM/admin metadata tables (equivalent of Django `class Meta` + app registry). The trait/class forms below are normative regardless of the decorator spelling.

`Model::save` issues `UPDATE` when `pk` is set and `force_insert == false` (matching Django: `UPDATE ... WHERE pk` then `INSERT` if 0 rows matched), `INSERT ... RETURNING pk` on PostgreSQL/SQLite >= 3.35/MariaDB >= 10.5 and `LAST_INSERT_ID()` on MySQL. `update_fields` restricts the `SET` list and skips `post_save`'s `created` computation.

## 2.2 Field catalogue

Every field class carries `ModelField base` (column name, null/blank, index, unique, default, `validators`, `choices`, `help_text`, `db_comment`). The table is the complete built-in set (Django 5 + SQLAlchemy `types` + Diesel/SeaORM column types).

```vetra
$cls: "ModelField" {
    $field: string db_column;  $field: bool null;  $field: bool blank;  $field: bool db_index;
    $field: bool unique;       $field: bool primary_key;  $field: Option[Any] default_val;
    $field: $list[string] validators;  $field: Option[$list[(Any, string)]] choices;
    $field: Option[string] db_comment; $field: bool editable <- true;
}
$cls: "CharField"      { $field: ModelField base; $field: u32 max_length; }
$cls: "TextField"      { $field: ModelField base; }
$cls: "SlugField"      { $field: ModelField base; $field: u32 max_length <- 50u32; $field: bool allow_unicode; }
$cls: "EmailField"     { $field: ModelField base; $field: u32 max_length <- 254u32; }
$cls: "URLField"       { $field: ModelField base; $field: u32 max_length <- 200u32; }
$cls: "IntegerField"   { $field: ModelField base; }
$cls: "SmallIntegerField"        { $field: ModelField base; }
$cls: "BigIntegerField"          { $field: ModelField base; }
$cls: "PositiveIntegerField"     { $field: ModelField base; }   # CHECK (col >= 0)
$cls: "AutoField"      { $field: ModelField base; }             # i32 identity
$cls: "BigAutoField"   { $field: ModelField base; }             # i64 identity (default PK)
$cls: "SmallAutoField" { $field: ModelField base; }
$cls: "FloatField"     { $field: ModelField base; }
$cls: "DecimalField"   { $field: ModelField base; $field: u8 max_digits; $field: u8 decimal_places; }
$cls: "BooleanField"   { $field: ModelField base; $field: bool default_val; }
$cls: "DateField"      { $field: ModelField base; $field: bool auto_now; $field: bool auto_now_add; }
$cls: "TimeField"      { $field: ModelField base; }
$cls: "DateTimeField"  { $field: ModelField base; $field: bool auto_now; $field: bool auto_now_add; }  # always UTC-normalised
$cls: "DurationField"  { $field: ModelField base; }             # INTERVAL on PG, BIGINT microseconds elsewhere
$cls: "UUIDField"      { $field: ModelField base; }             # native uuid on PG, CHAR(32) on MySQL/SQLite
$cls: "BinaryField"    { $field: ModelField base; $field: Option[u32] max_length; }
$cls: "GenericIPAddressField" { $field: ModelField base; $field: string protocol <- "both"; }
$cls: "JSONField"      { $field: ModelField base; }             # jsonb on PG, JSON on MySQL/SQLite
$cls: "ArrayField"     { $field: ModelField base; $field: string element_type; $field: Option[u32] size; }   # PG only
$cls: "FileField"      { $field: ModelField base; $field: string upload_to; }
$cls: "ImageField"     { $field: ModelField base; $field: string upload_to; $field: Option[string] width_field; $field: Option[string] height_field; }
$cls: "GeneratedField" { $field: ModelField base; $field: string expression_sql; $field: bool stored <- true; }   # GENERATED ALWAYS AS
$cls: "ForeignKey"     { $field: string to_model; $field: OnDeleteRule on_delete; $field: Option[string] related_name; $field: Option[string] to_field; $field: bool db_constraint <- true; }
$cls: "OneToOneField"  { $field: string to_model; $field: OnDeleteRule on_delete; $field: Option[string] related_name; }
$cls: "ManyToManyField"{ $field: string to_model; $field: Option[string] through; $field: Option[string] related_name; }
```

| Field | PostgreSQL | MySQL / MariaDB | SQLite | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `CharField(max_length)` | `varchar(n)` | `varchar(n)` | `text` (length enforced by `CHECK`) | `max_length` mandatory; > 65 535 bytes rejected on MySQL |
| `TextField` | `text` | `longtext` | `text` | no index prefix unless `db_index` + backend support |
| `IntegerField` / `SmallIntegerField` / `BigIntegerField` | `integer`/`smallint`/`bigint` | same | `integer` | range-checked in `full_clean` (-2^31..2^31-1, -2^15..2^15-1, -2^63..2^63-1) |
| `PositiveIntegerField` | `integer` + `CHECK >= 0` | `int unsigned` | `integer` + `CHECK` | |
| `DecimalField(max_digits, decimal_places)` | `numeric(p,s)` | `decimal(p,s)` | `text` (exact decimal string, **never** `real`) | arithmetic uses [`$std::decimal`](../math/std-math-library.md) fixed-point; SQLite comparisons use a generated integer shadow column when `db_index` |
| `FloatField` | `double precision` | `double` | `real` | IEEE-754 binary64; NaN/Inf rejected unless `allow_nan` |
| `DateTimeField` | `timestamptz` | `datetime(6)` (UTC) | `text` ISO-8601 | microsecond resolution; naive values rejected (`ERR_ORM_AUTH_VALIDATION_FAILED`) |
| `UUIDField` | `uuid` | `char(32)` | `char(32)` | UUIDv7 default factory `$std::uuid::v7()` for index-friendly keys |
| `JSONField` | `jsonb` | `json` | `json` (JSON1) | key/path lookups lowered per backend (Section 2.4) |
| `ArrayField` | native array | `ERR_ORM_AUTH_BACKEND_UNSUPPORTED` | same | `contains`/`overlap`/`len` lookups |
| `GeneratedField` | `GENERATED ALWAYS AS ... STORED` | `GENERATED ALWAYS AS ... STORED/VIRTUAL` | `GENERATED ... STORED/VIRTUAL` | read-only in `save` |
| `BinaryField` | `bytea` | `longblob` | `blob` | values land in `$buf[u8]`; large values > 1 MiB stream via `read_stream` |

## 2.3 `Meta`, indexes and constraints

```vetra
$struct: ModelMeta {
    string db_table;
    string app_label;
    $list[string] ordering;                 # "-created_at", "id"
    bool managed <- true;                   # false: ORM never emits DDL (legacy tables / views)
    bool abstract_model <- false;
    Option[string] proxy_of;                # proxy models share the parent's table
    $list[IndexDef] indexes;
    $list[ConstraintDef] constraints;
    $list[$list[string]] unique_together;   # legacy; prefer UniqueConstraint
    Option[string] db_tablespace;
    $list[string] default_permissions <- ["add", "change", "delete", "view"];
}

$struct: IndexDef {
    string name;
    $list[string] fields;                   # "-col" for DESC
    Option[Q] condition;                    # partial index (PG, SQLite)
    $list[string] include;                  # covering columns (PG INCLUDE, SQL Server style)
    Option[string] method;                  # "btree" | "hash" | "gin" | "gist" | "brin" (PG)
    bool concurrently <- false;             # CREATE INDEX CONCURRENTLY (PG); migration marked non-atomic
}

$enum: ConstraintKind { Unique, Check, Exclusion }
$struct: ConstraintDef {
    ConstraintKind kind;
    string name;
    $list[string] fields;
    Option[Q] condition;                    # CHECK predicate or partial-unique predicate
    bool deferrable <- false;               # DEFERRABLE INITIALLY DEFERRED (PG)
    Option[string] exclusion_sql;           # PG EXCLUDE USING gist (...), validated at migrate time
}
```

Rules: constraint and index names are globally unique per schema and limited to 63 bytes (PostgreSQL identifier limit; MySQL 64); the autodetector hashes long names (`name_ab12cd34`). `CHECK` constraints are evaluated by the database **and** pre-validated in `full_clean` so that a violation surfaces as `ERR_ORM_AUTH_VALIDATION_FAILED` with the field list instead of `ERR_ORM_AUTH_INTEGRITY_VIOLATION`. `UniqueConstraint(condition=...)` lowers to a partial unique index on PostgreSQL/SQLite and is rejected (`ERR_ORM_AUTH_BACKEND_UNSUPPORTED`) on MySQL.

## 2.4 Lookup catalogue (`field__lookup`)

| Lookup | SQL | Notes |
| :--- | :--- | :--- |
| `exact`, `iexact` | `= ?`, `UPPER(col) = UPPER(?)` | `exact` with `None` becomes `IS NULL` |
| `contains`, `icontains` | `LIKE '%?%' ESCAPE '\'` | `%`/`_` in the operand are escaped |
| `startswith`, `istartswith`, `endswith`, `iendswith` | `LIKE '?%'` ... | |
| `in` | `IN (...)` | operand list > 32 766 (SQLite `SQLITE_MAX_VARIABLE_NUMBER`) / 65 535 (PG) is auto-chunked into `OR`-ed groups or an unnest join |
| `gt`, `gte`, `lt`, `lte`, `range` | `>`, `>=`, `<`, `<=`, `BETWEEN` | |
| `isnull` | `IS [NOT] NULL` | |
| `regex`, `iregex` | `~`/`~*` (PG), `REGEXP` (MySQL), user function (SQLite, linked [`$std::regex`](../core/std-regex-library.md)) | |
| `date`, `year`, `month`, `day`, `week_day`, `hour`, `minute`, `second`, `iso_year`, `quarter` | `EXTRACT(...)`, `date_trunc` | timezone-aware conversion uses the connection `TimeZone` |
| JSON: `key`, `has_key`, `has_keys`, `has_any_keys`, `contains`, `contained_by` | `->`, `?`, `?&`, `?|`, `@>`, `<@` (PG); `JSON_EXTRACT`/`JSON_CONTAINS` (MySQL); `json_extract` (SQLite) | nested path `data__owner__name` |
| Array (PG): `contains`, `contained_by`, `overlap`, `len`, index `arr__0` | `@>`, `<@`, `&&`, `cardinality()`, `arr[1]` | |
| Full text (PG): `search` | `to_tsvector(col) @@ websearch_to_tsquery(?)` | complemented by [`Bm25SearchIndex`](std-backend-workers-library.md) for engine-independent ranking |

An unknown lookup or field path returns `ERR_ORM_AUTH_FIELD_LOOKUP_INVALID` **when the terminal operation is polled**, never at builder time (builders are `COMPUTE` and infallible by design); `explain()` surfaces the same error.

---

# 3. `QuerySet[M]`, EXPRESSIONS, TRANSACTIONS, ROUTING & SIGNALS

## 3.1 Predicates and expressions

```vetra
# Boolean predicate tree (Django Q-objects)
$class: "Q" {
    $fn:"eq"(string field, Any val) -> Q;
    $fn:"ne"(string field, Any val) -> Q;
    $fn:"gt"(string field, Any val) -> Q;
    $fn:"gte"(string field, Any val) -> Q;
    $fn:"lt"(string field, Any val) -> Q;
    $fn:"lte"(string field, Any val) -> Q;
    $fn:"in_list"(string field, &$list[Any] vals) -> Q;
    $fn:"range"(string field, Any lo, Any hi) -> Q;
    $fn:"icontains"(string field, string substr) -> Q;
    $fn:"startswith"(string field, string prefix) -> Q;
    $fn:"is_null"(string field) -> Q;
    $fn:"lookup"(string path_with_lookup, Any val) -> Q;       # generic "owner__name__icontains"
    $fn:"and"(Q other) -> Q;
    $fn:"or"(Q other) -> Q;
    $fn:"not"() -> Q;
}

$class: "F" {                                                   # column reference, evaluated in SQL (no read-modify-write race)
    $fn:"col"(string field_name) -> F;
    $fn:"add"(Any rhs) -> F;
    $fn:"sub"(Any rhs) -> F;
    $fn:"mul"(Any rhs) -> F;
    $fn:"div"(Any rhs) -> F;
    $fn:"modulo"(Any rhs) -> F;
    $fn:"neg"() -> F;
    $fn:"asc"(bool nulls_first <- false) -> OrderTerm;
    $fn:"desc"(bool nulls_first <- false) -> OrderTerm;
}

$cls: "Value"             { $static $method: "new"(Any value) -> Value; }
$cls: "When"              { $static $method: "new"(Q condition, Any then) -> When; }
$cls: "Case"              { $static $method: "new"(&$list[When] cases, Option[Any] default <- None) -> Case; }
$cls: "ExpressionWrapper" { $static $method: "new"(Any expression, ModelField output_field) -> ExpressionWrapper; }
$cls: "OuterRef"          { $static $method: "new"(string name) -> OuterRef; }
$cls: "Subquery"          { $static $method: "new"(Any queryset) -> Subquery; }
$cls: "Exists"            { $static $method: "new"(Any queryset) -> Exists; }
$cls: "Coalesce"          { $static $method: "new"(&$list[Any] exprs) -> Coalesce; }
$cls: "Cast"              { $static $method: "new"(Any expr, ModelField to_type) -> Cast; }
$cls: "Window"            { $static $method: "new"(Any expression, Option[&$list[string]] partition_by <- None, Option[&$list[string]] order_by <- None, Option[string] frame <- None) -> Window; }
$cls: "FuncExpr"          { $static $method: "new"(string function_name, &$list[Any] expressions) -> FuncExpr; }
$cls: "Count"             { $static $method: "new"(string expression, bool distinct <- false, Option[Q] filter <- None) -> Count; }
$cls: "Sum"               { $static $method: "new"(string expression, Option[Q] filter <- None) -> Sum; }
$cls: "Avg"               { $static $method: "new"(string expression, Option[Q] filter <- None) -> Avg; }
$cls: "Min"               { $static $method: "new"(string expression) -> Min; }
$cls: "Max"               { $static $method: "new"(string expression) -> Max; }
$cls: "StdDev"            { $static $method: "new"(string expression, bool sample <- true) -> StdDev; }
$cls: "Variance"          { $static $method: "new"(string expression, bool sample <- true) -> Variance; }
```

Window functions provided through `FuncExpr`/`Window`: `RowNumber`, `Rank`, `DenseRank`, `PercentRank`, `CumeDist`, `NTile`, `Lag`, `Lead`, `FirstValue`, `LastValue`, `NthValue`. `Window` is rejected in `filter()` (SQL forbids window functions in `WHERE`); wrap in a `Subquery`.

## 3.2 `QuerySet[M]`

```vetra
$struct: PageResult[M] {
    $list[M] items;
    Option[string] next_keyset_cursor;
    Option[string] prev_keyset_cursor;
    u64 total_estimate;                      # reltuples-style estimate; exact count only via count()
}

$struct: OrderTerm { string expr; bool descending; Option[bool] nulls_first; }

$class: "QuerySet[M]" {
    # ---- COMPUTE builders (immutable, return a new QuerySet) ----
    $fn:"filter"(Q predicate) -> QuerySet[M];
    $fn:"exclude"(Q predicate) -> QuerySet[M];
    $fn:"order_by"(string col_expr) -> QuerySet[M];                     # "-created_at" for DESC; "?" = random()
    $fn:"order_by_terms"(&$list[OrderTerm] terms) -> QuerySet[M];
    $fn:"reverse"() -> QuerySet[M];
    $fn:"select_related"($list[string] fk_paths) -> QuerySet[M];       # emits SQL LEFT JOIN
    $fn:"prefetch_related"($list[string] m2m_paths) -> QuerySet[M];    # batched IN (...) eliminating N+1
    $fn:"annotate"(string alias, Any agg_expr) -> QuerySet[M];
    $fn:"alias"(string alias, Any expr) -> QuerySet[M];                 # like annotate but not selected
    $fn:"only"(&$list[string] fields) -> QuerySet[M];
    $fn:"defer"(&$list[string] fields) -> QuerySet[M];
    $fn:"distinct"(Option[$list[string]] on_fields <- None) -> QuerySet[M];   # DISTINCT ON (PG)
    $fn:"union"(&$list[QuerySet[M]] other_qs, bool all <- false) -> QuerySet[M];
    $fn:"intersection"(&$list[QuerySet[M]] other_qs) -> QuerySet[M];
    $fn:"difference"(&$list[QuerySet[M]] other_qs) -> QuerySet[M];
    $fn:"select_for_update"(bool nowait <- false, bool skip_locked <- false, bool no_key <- false, Option[$list[string]] of_tables <- None) -> QuerySet[M];
    $fn:"using"(string alias) -> QuerySet[M];
    $fn:"limit"(u64 count) -> QuerySet[M];
    $fn:"offset"(u64 count) -> QuerySet[M];
    $fn:"none"() -> QuerySet[M];                                          # always empty, issues no SQL
    $fn:"raw_where"(string sql, &$list[Any] params) -> QuerySet[M];     # parameter binding only; string interpolation impossible by type
    $fn:"extra_cte"(string name, Any queryset) -> QuerySet[M];          # WITH [RECURSIVE]

    # ---- ASYNC terminals ----
    $fn:"fetch_all"() -> $handle[Result[$list[M], OrmAuthError]];
    $fn:"iterator"(u32 chunk_size <- 2000u32) -> $handle[Result[$stream[M], OrmAuthError]];   # server-side cursor, O(chunk) memory
    $fn:"first"() -> $handle[Result[Option[M], OrmAuthError]];
    $fn:"last"() -> $handle[Result[Option[M], OrmAuthError]];
    $fn:"get"(Q predicate) -> $handle[Result[M, OrmAuthError]];        # ERR_ORM_AUTH_NO_RESULT_FOUND / ERR_ORM_AUTH_MULTIPLE_OBJECTS
    $fn:"create"(&$dict[string, Any] fields) -> $handle[Result[M, OrmAuthError]];
    $fn:"get_or_create"(&$dict[string, Any] defaults, Q lookup) -> $handle[Result[(M, bool), OrmAuthError]];
    $fn:"update_or_create"(&$dict[string, Any] defaults, Q lookup) -> $handle[Result[(M, bool), OrmAuthError]];
    $fn:"bulk_create"(&$list[M] objs, Option[u32] batch_size <- None, bool ignore_conflicts <- false, Option[UpsertSpec] upsert <- None) -> $handle[Result[$list[M], OrmAuthError]];
    $fn:"bulk_update"(&$list[M] objs, &$list[string] fields, Option[u32] batch_size <- None) -> $handle[Result[u64, OrmAuthError]];
    $fn:"aggregate"(&$dict[string, Any] kwargs) -> $handle[Result[$dict[string, Any], OrmAuthError]];
    $fn:"values"(&$list[string] fields) -> $handle[Result[$list[$dict[string, Any]], OrmAuthError]];
    $fn:"values_list"(&$list[string] fields, bool flat <- false) -> $handle[Result[$list[Any], OrmAuthError]];
    $fn:"in_bulk"(&$list[Any] id_list) -> $handle[Result[$dict[Any, M], OrmAuthError]];
    $fn:"exists"() -> $handle[Result[bool, OrmAuthError]];
    $fn:"count"() -> $handle[Result[u64, OrmAuthError]];
    $fn:"update"(&$dict[string, Any] fields) -> $handle[Result[u64, OrmAuthError]];
    $fn:"update_f"(string field, F expr) -> $handle[Result[u64, OrmAuthError]];
    $fn:"delete"() -> $handle[Result[u64, OrmAuthError]];
    $fn:"explain"(bool analyze <- false) -> $handle[Result[string, OrmAuthError]];
    $fn:"paginate_keyset"(Option[string] cursor, u32 page_size) -> $handle[Result[PageResult[M], OrmAuthError]];
    $fn:"paginate_offset"(u64 page, u32 page_size) -> $handle[Result[PageResult[M], OrmAuthError]];
    $fn:"to_sql"() -> Result[(string, $list[Any]), OrmAuthError];         # COMPUTE: SQL text + bind parameters for audit/golden tests
}

$struct: UpsertSpec { $list[string] conflict_fields; $list[string] update_fields; bool do_nothing <- false; }   # ON CONFLICT / ON DUPLICATE KEY / INSERT OR REPLACE

$class: "ModelManager[M]" {
    $fn:"get_queryset"() -> QuerySet[M];
    $fn:"all"() -> QuerySet[M];
    $fn:"create"(&$dict[string, Any] fields) -> $handle[Result[M, OrmAuthError]];
    $fn:"using"(string alias) -> QuerySet[M];
    $fn:"from_raw"(string sql, &$list[Any] params) -> $handle[Result[$list[M], OrmAuthError]];
}
```

> **PENDING CONVENTION (R2-G2-01)**: `$stream[T]` (the return type of `iterator`) is an async iterator whose `next()` returns `$handle[Option[T]]`; conventions define `$chan[T]` and `$iter[T]` (generators) but no async-iterator type. Documented form: `$stream[T]` = read side of a bounded `$chan[T]` with `await`-able `next()`.

**Semantics**
- **N+1 elimination**: `select_related` follows single-valued relations (`ForeignKey`, `OneToOneField`) with `LEFT JOIN`; `prefetch_related` follows `ManyToManyField` / reverse FK with exactly one extra `WHERE fk IN (...)` query per path (chunked at the backend variable limit).
- **`select_for_update`** is only legal inside a `DbTransaction`; outside one the terminal returns `ERR_ORM_AUTH_INTEGRITY_VIOLATION("select_for_update outside transaction")`. `skip_locked` is the primitive used by [`PostgresSkipLocked`](std-backend-workers-library.md) queues. SQLite ignores the clause (database-level lock) and records `W_SELECT_FOR_UPDATE_NOOP`.
- **`bulk_create`** sends one multi-row `INSERT` per `batch_size` (default: max bind parameters / columns, 16 384 rows cap); it does **not** call `save()` or fire signals; on PostgreSQL/SQLite/MariaDB primary keys are filled from `RETURNING`; on MySQL they are not (documented limitation).
- **Determinism**: `to_sql()` output is byte-stable for a given model graph and backend (aliases `T1..Tn` allocated in traversal order), so golden-file tests are portable across machines.
- **Complexity**: builder chain `O(1)` per call (persistent structure sharing); lowering `O(N_nodes)`; `prefetch_related` adds `O(P)` round trips for `P` paths.

## 3.3 Transactions, isolation, routing

```vetra
$class: "DbTransaction" {
    $fn:"begin_atomic"(DbBackendKind kind, IsolationLevel level <- IsolationLevel::ReadCommitted, bool read_only <- false) -> $handle[Result[DbTransaction, OrmAuthError]];
    $fn:"savepoint"(string name) -> $handle[Result[void, OrmAuthError]];
    $fn:"rollback_to"(string name) -> $handle[Result[void, OrmAuthError]];
    $fn:"release_savepoint"(string name) -> $handle[Result[void, OrmAuthError]];
    $fn:"commit"() -> $handle[Result[void, OrmAuthError]];
    $fn:"rollback"() -> $handle[Result[void, OrmAuthError]];
    $fn:"on_commit"($fn() -> void hook) -> void;                   # runs after a durable COMMIT (outbox kick, cache invalidation)
    $fn:"set_isolation"(IsolationLevel level) -> $handle[Result[void, OrmAuthError]];   # only before the first statement
}

$trait: DbRouter {
    $fn:"db_for_read"(string model_name) -> Option[string];
    $fn:"db_for_write"(string model_name) -> Option[string];
    $fn:"allow_relation"(string model_a, string model_b) -> Option[bool];
    $fn:"allow_migrate"(string db_alias, string app_label, string model_name) -> Option[bool];
}
```

Rules: dropping a `DbTransaction` without `commit` issues `ROLLBACK` on the `$drop` path (the rollback itself is ASYNC and awaited by the pool recycle). Serialization failures (`SQLSTATE 40001`) and deadlocks (`40P01`, MySQL 1213) are reported as `ERR_ORM_AUTH_SERIALIZATION_FAILURE` / `ERR_ORM_AUTH_DEADLOCK_DETECTED`, both **retryable**; helper `retry_transaction(max_attempts <- 5, jittered backoff 10 ms..1 s)` re-runs the whole closure. Read-your-writes: after a write in the current routine the router pins reads to the primary for `read_after_write_ms` (default 500 ms) to mask replica lag.

## 3.4 Signals

```vetra
$cls: "DjangoOrmSignalBus" {
    $static $method: "pre_save"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "post_save"(string model_name, fn(Any, bool) -> void receiver) -> void;       # (instance, created)
    $static $method: "pre_delete"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "post_delete"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "m2m_changed"(string model_name, fn(Any, string) -> void receiver) -> void;    # (instance, action: pre_add|post_add|pre_remove|post_remove|pre_clear|post_clear)
    $static $method: "pre_migrate"(fn(string) -> void receiver) -> void;
    $static $method: "post_migrate"(fn(string) -> void receiver) -> void;
}
```

Receivers run **synchronously inside the statement pipeline** (COMPUTE, must not block or await); to do I/O in response to a change, stage a [`TransactionalOutbox`](std-backend-workers-library.md) event with `DbTransaction::on_commit`. A panicking receiver aborts the surrounding `save`/`delete` (the transaction rolls back) and surfaces `ERR_ORM_AUTH_INTEGRITY_VIOLATION`.

---

# 4. AST SCHEMA MIGRATIONS (`orm::migrations`) & SAFETY FSM (`$stmac`)

## 4.1 Operations and steps

```vetra
$struct: MigrationStep {
    string migration_id;   # e.g., "0004_add_invoice_idx"
    string up_sql;
    string down_sql;
    bool requires_table_rewrite;
    bool atomic <- true;                       # false for CREATE INDEX CONCURRENTLY and MySQL DDL
    string checksum_sha256;                    # over normalised up_sql + down_sql
    $list[string] depends_on;                  # migration graph edges
    MigrationRisk risk;
}

$enum: MigrationRisk { Safe, TakesAccessExclusiveLock, TableRewrite, DataLoss }

$enum: MigrationOpKind {
    CreateModel, DeleteModel, RenameModel, AlterModelTable, AlterModelOptions,
    AddField, RemoveField, AlterField, RenameField,
    AddIndex, RemoveIndex, RenameIndex, AddConstraint, RemoveConstraint,
    RunSql, RunVetra, SeparateDatabaseAndState
}
```

`RunVetra` (the equivalent of Django `RunPython`) executes a pure-Vetra data migration `$fn(&mut DbTransaction) -> $handle[Result[void, OrmAuthError]]` with a reverse function; migrations containing `RunVetra` are never auto-squashed.

**Autodetector rules** (`makemigrations`): rename detection requires an unchanged type + >= 0.8 name similarity and an interactive/`--accept-renames` confirmation, otherwise remove+add is emitted (and flagged `DataLoss`); `AddField` with `NOT NULL` and no default is rejected unless the migration states a one-off default; `AlterField` null->not-null emits a backfill hint. Migration files are deterministic (stable ordering, no timestamps in the body) so two developers generating the same change get byte-identical output.

## 4.2 Lock-safe execution FSM

```vetra
$struct: $state_mig_clean      { u32 applied_count; string latest_id; }
$struct: $state_mig_planning   { u32 pending_steps; bool unsafe_drop_detected; }
$struct: $state_mig_applying   { string active_step_id; u64 lock_wait_ms; }
$struct: $state_mig_rolledback { string failed_step_id; string db_error; }
$struct: $state_mig_shadow_online_copy {
    string shadow_table_name;
    u64 rows_backfilled;
    u64 cdc_delta_lag_rows;
}
$struct: $state_mig_verified_locked {
    string latest_migration_id;
    string schema_checksum_sha256;
}

$stmac: ($name <- "orm_migration_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_mig_clean, $struct:$state_mig_planning,
        $struct:$state_mig_applying, $struct:$state_mig_rolledback,
        $struct:$state_mig_shadow_online_copy, $struct:$state_mig_verified_locked
    ];
    $init: $struct:$state_mig_clean;
    $transition: (from: $state_mig_clean,               to: $state_mig_planning,           on: diff_models);
    $transition: (from: $state_mig_planning,            to: $state_mig_applying,           on: apply_approved, if: $state_mig_planning.unsafe_drop_detected === false);
    $transition: (from: $state_mig_planning,            to: $state_mig_shadow_online_copy, on: apply_online,   if: $state_mig_planning.unsafe_drop_detected === false);
    $transition: (from: $state_mig_shadow_online_copy,  to: $state_mig_verified_locked,    on: backfill_caught_up, if: $state_mig_shadow_online_copy.cdc_delta_lag_rows === 0u64);
    $transition: (from: $state_mig_verified_locked,     to: $state_mig_clean,              on: cutover_ok);
    $transition: (from: $state_mig_verified_locked,     to: $state_mig_rolledback,         on: verify_failed);
    $transition: (from: $state_mig_applying,            to: $state_mig_clean,              on: all_steps_ok);
    $transition: (from: $state_mig_applying,            to: $state_mig_rolledback,         on: step_failed);
    $transition: (from: $state_mig_rolledback,          to: $state_mig_clean,              on: restore_complete);
}
```

`on: ...` events are delivered by the runner via `trigger orm_migration_fsm.<event>` (ASYNC). A transition whose guard is false is **not** taken and the runner returns `ERR_ORM_AUTH_UNSAFE_DROP_REJECTED` (planning -> applying) after listing the offending steps; `--allow-unsafe` is the explicit, audited override.

## 4.3 `MigrationRunner`

```vetra
$class: "MigrationRunner" {
    $fn:"makemigrations"(string models_dir, string out_migrations_dir) -> $handle[Result[$list[MigrationStep], $list[Diagnostic]]];
    $fn:"plan"(string migrations_dir, Option[string] target_id) -> $handle[Result[$list[MigrationStep], OrmAuthError]];     # dry run, prints risk per step
    $fn:"migrate_up"(string migrations_dir, u64 lock_timeout_ms) -> $handle[Result[u32, OrmAuthError]];
    $fn:"migrate_online"(string migrations_dir, OnlineMigrationOptions opts) -> $handle[Result[u32, OrmAuthError]];
    $fn:"rollback_to"(string target_migration_id) -> $handle[Result[void, OrmAuthError]];
    $fn:"squash"(string from_id, string to_id) -> $handle[Result[MigrationStep, OrmAuthError]];
    $fn:"check_drift"(string models_dir) -> $handle[Result[$list[Diagnostic], OrmAuthError]];   # model graph vs live schema (CI gate)
}

$struct: OnlineMigrationOptions {
    u32 backfill_batch_rows <- 5000u32;
    u64 max_replica_lag_ms  <- 2000u64;     # backfill pauses when replicas lag more
    u64 cutover_lock_timeout_ms <- 1500u64; # the final rename/swap is the only locked step
    bool verify_row_counts <- true;
    bool verify_checksums  <- true;         # sampled row hash comparison
}
```

**Locking and safety**
- `migrate_up` takes a migration advisory lease (`pg_advisory_lock`, `GET_LOCK`, or a lock-row on SQLite) so only one runner proceeds; waiting longer than `lock_timeout_ms` returns `ERR_ORM_AUTH_LOCK_TIMEOUT`.
- Each step is wrapped in a transaction when `atomic` (PostgreSQL/SQLite DDL is transactional; MySQL/MariaDB DDL implicitly commits, so non-atomic steps record a journal row **before** and **after** to make crash recovery deterministic). A changed `checksum_sha256` for an applied migration returns `ERR_ORM_AUTH_MIGRATION_CHECKSUM_MISMATCH`; two heads in the graph return `ERR_ORM_AUTH_MIGRATION_CONFLICT`.
- Per-step `SET lock_timeout` / `statement_timeout` are applied (default 3 s / 30 min) so a blocked `ALTER TABLE` never queues behind long transactions and starves the application (PostgreSQL lock-queue pitfall).
- **Expand/contract (`migrate_online`)**: (1) expand: add nullable column / new shadow table + trigger or logical-decoding CDC capture; (2) backfill in batches with replica-lag throttling (`$state_mig_shadow_online_copy`); (3) verify counts and sampled checksums (`$state_mig_verified_locked`); (4) cutover under a sub-2 s lock with an atomic rename; (5) contract (drop old column/table) is a **separate** later migration so rollbacks within the deploy window remain possible.

---

# 5. AUTHENTICATION: PASSWORDS, JWT/JWKS, OAUTH2/OIDC & REFRESH ROTATION (`$std::backend::auth`)

## 5.1 Password hashing

```vetra
$enum: PasswordAlg { Argon2id, Scrypt, Bcrypt, Pbkdf2Sha256 }

$struct: PasswordParams {
    PasswordAlg alg;
    u32 memory_kib;        # Argon2id m (default 65 536 = 64 MiB), scrypt N is 2^log2_n
    u32 iterations;        # Argon2id t (default 3), PBKDF2 rounds (default 600 000), bcrypt cost (default 12)
    u32 parallelism;       # Argon2id p (default 4), scrypt p (default 1)
    u32 salt_len <- 16u32; # random, from $std::crypto::rng
    u32 output_len <- 32u32;
    u8  scrypt_log2_n <- 17u8;   # N = 131072, r = 8
}

$class: "PasswordHasher" {
    $fn:"default_params"(PasswordAlg alg) -> PasswordParams;                                                    # COMPUTE
    $fn:"hash_password"(PasswordAlg alg, &string raw_password) -> $handle[Result[string, OrmAuthError]];        # PHC encoded string
    $fn:"hash_with"(&PasswordParams params, &string raw_password) -> $handle[Result[string, OrmAuthError]];
    $fn:"verify_password"(&string raw_password, &string phc_hash) -> $handle[Result[bool, OrmAuthError]];       # constant-time compare (SYNC-GATE)
    $fn:"needs_rehash"(&string phc_hash, &PasswordParams target) -> bool;                                       # COMPUTE: parameter upgrade detector
    $fn:"validate_policy"(&string raw_password, &PasswordPolicy policy) -> Result[void, OrmAuthError];
    $fn:"dummy_verify"() -> $handle[void];                                                                       # burns equal CPU for unknown users (timing-oracle defence)
}

$struct: PasswordPolicy {
    u32 min_length <- 12u32;
    u32 max_length <- 1024u32;            # DoS bound; bcrypt additionally limited to 72 bytes (see edge cases)
    bool reject_common <- true;           # 100k-entry compact bloom filter of breached passwords (embedded asset)
    bool reject_user_attribute_similarity <- true;
    bool nfkc_normalise <- true;          # Unicode NFKC before hashing so visually identical inputs match
}
```

Defaults follow current OWASP guidance (Argon2id `m=64 MiB, t=3, p=4`; scrypt `N=2^17, r=8, p=1`; bcrypt cost 12; PBKDF2-HMAC-SHA256 600 000 iterations). A successful login whose stored hash fails `needs_rehash` is transparently upgraded and re-saved. **Edge cases**: bcrypt silently truncates at 72 bytes in most libraries; Vetra instead pre-hashes with `SHA-256` + base64 (the "bcrypt-sha256" construction) when the input exceeds 72 bytes and records `$bcrypt-sha256$` in the PHC string so no truncation attack is possible; passwords containing NUL are valid; the hasher **never** logs, copies to `$tier3_cxl`/`$tier4_zram`/`$tier5_storage`, or leaves plaintext in a freed buffer (SYNC-GATE zeroization on drop).

## 5.2 JWT, JWKS & key management

```vetra
$enum: JwtAlg      { EdDSA, ES256, ES384, RS256, PS256, HS256, HS384, HS512 }

$struct: JwtClaims {
    string sub;
    $list[string] roles;
    u64 exp_unix;
    Option[string] jti;
    Option[string] iss;
    Option[string] aud;
    Option[u64] nbf_unix;
    Option[u64] iat_unix;
    Option[string] nonce;
    $map[string, string] extra;           # private claims (string-valued; nested JSON via JsonValue extension)
}

$struct: JwtValidation {
    $list[JwtAlg] allowed_algs;           # REQUIRED non-empty; "none" can never be listed
    Option[string] issuer;
    $list[string] audiences;
    u64 leeway_secs <- 30u64;
    bool require_exp <- true;
    bool require_nbf <- false;
    $list[string] required_claims;
    Option[u64] max_age_secs;             # reject tokens whose iat is older than this
}

$struct: Jwk { string kid; string kty; string alg; string use_; $buf[u8] public_material; }

$class: "JwtCodec" {
    $fn:"sign"(JwtAlg alg, &JwtClaims claims, string private_key_pem, Option[string] kid <- None) -> Result[string, OrmAuthError];                 # COMPUTE
    $fn:"verify"(&string token, &$list[Jwk] keys, &JwtValidation v) -> Result[JwtClaims, OrmAuthError];                                               # COMPUTE
    $fn:"verify_with_jwks"(&string token, string jwks_url_or_json, &JwtValidation v) -> $handle[Result[JwtClaims, OrmAuthError]];                     # ASYNC on cache miss
    $fn:"decode_unverified_header"(&string token) -> Result[$map[string, string], OrmAuthError];                                                       # for kid routing only
    $fn:"refresh_jwks"(string jwks_url) -> $handle[Result[u32, OrmAuthError]];                                                                          # returns keys loaded
}
```

**Normative validation order** (any failure short-circuits; all comparisons constant-time where they involve secrets): (1) split into exactly 3 segments, reject > 8 KiB; (2) parse header, **reject `alg: "none"`** and any `alg` not in `allowed_algs` (`ERR_ORM_AUTH_TOKEN_ALG_REJECTED`); (3) the key is chosen by `kid` from the cached JWKS - the algorithm family of the key (`kty`) must match the header `alg` (blocks RS256/HS256 key-confusion); (4) verify signature; (5) `exp` (< now - leeway => `ERR_ORM_AUTH_TOKEN_EXPIRED`), `nbf` (> now + leeway => `ERR_ORM_AUTH_TOKEN_NOT_YET_VALID`), `iss`, `aud` (`ERR_ORM_AUTH_TOKEN_AUDIENCE_MISMATCH`), required claims. JWKS cache: keyed by URL, `Cache-Control: max-age` honoured within `[30 s, 24 h]`, **at most one refetch per 60 s per unknown `kid`** (prevents an attacker forcing a fetch storm), stale-if-error up to 1 h. Key rotation: publish the new key in JWKS >= `max_token_lifetime` before signing with it; retire the old key after one lifetime.

## 5.3 OAuth2 & OpenID Connect client

```vetra
$struct: OidcProviderConfig {
    string issuer;                                        # discovery at {issuer}/.well-known/openid-configuration
    string client_id;
    Option[string] client_secret;                         # None for public clients (PKCE only)
    string redirect_uri;
    $list[string] scopes <- ["openid", "profile", "email"];
    bool use_pkce <- true;                                # S256 only; "plain" is not supported
}

$struct: OidcAuthRequest { string url; string state; string nonce; string code_verifier; }
$struct: TokenSet { string access_token; Option[string] id_token; Option[string] refresh_token; u64 expires_in_secs; string token_type; $list[string] scope; }

$class: "OidcClient" {
    $fn:"discover"(string issuer) -> $handle[Result[OidcProviderConfig, OrmAuthError]];
    $fn:"build_pkce_auth_url"(string issuer, string client_id, string redirect_uri, $list[string] scopes) -> OidcAuthRequest;          # COMPUTE (random state/nonce/verifier via CSPRNG)
    $fn:"exchange_code_pkce"(&OidcAuthRequest req, string returned_state, string code) -> $handle[Result[TokenSet, OrmAuthError]];     # checks state in constant time first
    $fn:"validate_id_token"(&TokenSet ts, &OidcAuthRequest req) -> $handle[Result[JwtClaims, OrmAuthError]];                            # iss/aud/exp/nonce/at_hash/c_hash
    $fn:"refresh"(&string refresh_token) -> $handle[Result[TokenSet, OrmAuthError]];
    $fn:"client_credentials"(&$list[string] scopes) -> $handle[Result[TokenSet, OrmAuthError]];
    $fn:"device_authorization"(&$list[string] scopes) -> $handle[Result[DeviceCodeGrant, OrmAuthError]];                                # RFC 8628
    $fn:"userinfo"(&string access_token) -> $handle[Result[$map[string, string], OrmAuthError]];
    $fn:"revoke"(&string token, bool is_refresh) -> $handle[Result[void, OrmAuthError]];                                                 # RFC 7009
    $fn:"introspect"(&string token) -> $handle[Result[$map[string, string], OrmAuthError]];                                              # RFC 7662
}

$struct: DeviceCodeGrant { string device_code; string user_code; string verification_uri; u64 expires_in_secs; u64 interval_secs; }
```

A mismatch between `returned_state` and the stored `state` returns `ERR_ORM_AUTH_OIDC_STATE_MISMATCH` before any network call. `validate_id_token` additionally enforces `azp` when multiple audiences are present and the `nonce` echo. Implicit and password grants are **not provided** (deprecated by OAuth 2.1).

## 5.4 Refresh-token rotation with reuse detection

```vetra
$class: "RefreshTokenStore" {
    $fn:"issue"(string subject_id, string family_id, u64 ttl_secs) -> $handle[Result[string, OrmAuthError]];                   # opaque 256-bit token; only SHA-256(token) is stored
    $fn:"rotate"(&string presented_token) -> $handle[Result[(string, string), OrmAuthError]];                                   # (new_token, family_id); old token becomes 'used'
    $fn:"revoke_family"(&string family_id) -> $handle[Result[u64, OrmAuthError]];
}
```

Each rotation marks the presented token used and issues a successor in the same *family*. Presenting an already-used token proves theft or a replay: the **entire family is revoked** and `ERR_ORM_AUTH_REFRESH_REUSE_DETECTED` is returned (RFC 6819 / OAuth 2.0 Security BCP). A grace window of 10 s covers client retries after a lost response.

---

# 6. SESSIONS, CSRF, MFA, PASSKEYS, RBAC/ABAC & THROTTLING

## 6.1 Sessions and CSRF

```vetra
$enum: SameSite { Strict, Lax, NoneSecure }

$struct: SessionConfig {
    string cookie_name <- "vtra_sid";
    u64 ttl_secs <- 86400u64;                  # absolute lifetime
    u64 idle_timeout_secs <- 1800u64;          # sliding idle timeout
    bool http_only <- true;
    bool secure <- true;
    SameSite same_site <- SameSite::Lax;
    bool rotate_on_privilege_change <- true;   # new id after login/role change (session-fixation defence)
    string cookie_prefix <- "__Host-";         # requires Secure, Path=/, no Domain
}

$enum: SessionBackendKind { InMemory, Redis, Postgres, SignedCookie }

$class: "SessionStore" {
    $fn:"create_session"(&SessionConfig cfg, string subject_id, $map[string, string] data) -> $handle[Result[string, OrmAuthError]];
    $fn:"load_session"(&string session_id) -> $handle[Result[Option[$map[string, string]], OrmAuthError]];
    $fn:"touch"(&string session_id) -> $handle[Result[void, OrmAuthError]];
    $fn:"rotate_id"(&string session_id) -> $handle[Result[string, OrmAuthError]];
    $fn:"invalidate_session"(&string session_id) -> $handle[Result[void, OrmAuthError]];
    $fn:"invalidate_all_for_subject"(&string subject_id) -> $handle[Result[u64, OrmAuthError]];
}

$class: "CsrfProtection" {
    $fn:"issue_token"(&string session_id) -> string;                                             # COMPUTE: HMAC-SHA256(session_id || random), BREACH-masked per response
    $fn:"verify"(&string session_id, &string presented, &string origin_header) -> Result[void, OrmAuthError];   # token + Origin/Referer check
}
```

Session identifiers are 256-bit CSPRNG values; the store keeps only `SHA-256(id)` so a database read does not yield live sessions. `SignedCookie` stores the payload in the cookie (AEAD-sealed with XChaCha20-Poly1305, max 3 800 bytes) and cannot be server-revoked except via a rotating epoch key - documented as unsuitable for privileged sessions. CSRF verification is required on every unsafe method (`POST/PUT/PATCH/DELETE`) for cookie-authenticated requests and is **not** applied to `Authorization: Bearer` requests.

## 6.2 TOTP / HOTP, recovery codes

```vetra
$enum: OtpHash { Sha1, Sha256, Sha512 }

$struct: TotpParams { OtpHash hash <- OtpHash::Sha1; u8 digits <- 6u8; u32 period_secs <- 30u32; u8 window_skew <- 1u8; }

$class: "TotpMfa" {
    $fn:"generate_secret_uri"(string account_email, string issuer) -> (string, string);                      # (otpauth:// URI, base32 secret; 160-bit minimum)
    $fn:"generate_secret_uri_with"(string account_email, string issuer, &TotpParams p) -> (string, string);
    $fn:"verify_code_rfc6238"(&string base32_secret, &string code, u8 window_skew) -> bool;                  # constant-time compare
    $fn:"verify_and_consume"(&string subject_id, &string base32_secret, &string code, &TotpParams p) -> $handle[Result[bool, OrmAuthError]];   # blocks code reuse within the window
    $fn:"hotp"(&$buf[u8] secret, u64 counter, u8 digits, OtpHash hash) -> string;                           # RFC 4226 (COMPUTE)
    $fn:"generate_recovery_codes"(u8 count <- 10u8) -> $list[string];                                       # 80-bit codes, displayed once; only hashes are stored
}
```

`verify_and_consume` records the last accepted time-step per subject and rejects any code at or before it (RFC 6238 section 5.2 replay rule); `verify_code_rfc6238` alone is stateless and therefore replayable inside its window - use it only for enrolment confirmation. Failures count toward the `Throttle` of Section 6.5. A wrong code returns `false` (not an error) so callers cannot confuse a typo with an infrastructure fault.

## 6.3 WebAuthn passkeys

```vetra
$enum: AttestationConveyance { None, Indirect, Direct, Enterprise }
$enum: UserVerification { Required, Preferred, Discouraged }
$enum: AttestationFormat { NoneFmt, Packed, FidoU2f, Tpm, AndroidKey, AndroidSafetyNet, Apple }

$struct: PasskeyCredential {
    $buf[u8] credential_id;
    $buf[u8] public_key_cose;           # COSE_Key (ES256 -7, EdDSA -8, RS256 -257)
    u32 sign_count;
    bool backup_eligible;
    bool backup_state;
    $list[string] transports;           # usb, nfc, ble, internal, hybrid
    AttestationFormat fmt;
}

$class: "WebAuthnPasskey" {
    $fn:"begin_registration"(string rp_id, string user_id, string user_name) -> $handle[Result[string, OrmAuthError]];                    # challenge JSON (32-byte CSPRNG, stored single-use, 5 min TTL)
    $fn:"finish_registration"(string challenge_json, string client_attestation_json) -> $handle[Result[PasskeyCredential, OrmAuthError]];
    $fn:"begin_authentication"(string rp_id, Option[$list[$buf[u8]]] allow_credentials, UserVerification uv <- UserVerification::Preferred) -> $handle[Result[string, OrmAuthError]];
    $fn:"verify_assertion"(string challenge_json, &PasskeyCredential stored, string assertion_json) -> $handle[Result[bool, OrmAuthError]];
}
```

Verification (W3C WebAuthn L3): origin and `rpIdHash` check, `type`, challenge equality, `UP` flag (and `UV` when required), signature over `authData || SHA-256(clientDataJSON)`, and **signature-counter monotonicity** (a non-zero counter that does not increase = cloned authenticator -> `ERR_ORM_AUTH_PASSKEY_CHALLENGE_FAILED` + audit event; counter 0 on both sides is accepted for synced passkeys). `finish_registration` accepts attestation formats per `AttestationConveyance`; `NoneFmt` is the default and carries no trust claim.

## 6.4 RBAC + ABAC policy

```vetra
$class: "RbacPolicy" {
    $fn:"new"() -> RbacPolicy;
    $fn:"grant_role_permission"(string role, string action, string resource_kind) -> void;
    $fn:"revoke_role_permission"(string role, string action, string resource_kind) -> void;
    $fn:"add_role_inheritance"(string child_role, string parent_role) -> Result[void, OrmAuthError];   # cycles rejected
    $fn:"add_abac_row_rule"(string resource_kind, $fn(&JwtClaims, string) -> bool predicate) -> void;
    $fn:"authorize"(&JwtClaims actor, string action, string resource_kind, string owner_id) -> bool;
    $fn:"explain"(&JwtClaims actor, string action, string resource_kind, string owner_id) -> AuthzDecision;
    $fn:"model_permissions"(string model_name) -> $list[string];                                                   # "add_x","change_x","delete_x","view_x"
}

$struct: AuthzDecision { bool allowed; $list[string] matched_roles; Option[string] denying_rule; }
```

Decision semantics: **deny by default**; a request is allowed iff some role of the actor (after inheritance closure) holds `(action, resource_kind)` **and** every ABAC rule registered for that kind returns true (rules are conjunctive; a rule panic counts as deny). Wildcard `*` is allowed for `action` only for roles explicitly flagged `superuser`. `explain` is for audit logs and tests; its output never includes claim values.

## 6.5 Throttling and lockout

```vetra
$struct: ThrottleConfig { u32 max_attempts <- 5u32; u64 window_secs <- 300u64; u64 lockout_secs <- 900u64; bool exponential_lockout <- true; bool per_ip_and_account <- true; }

$class: "Throttle" {
    $fn:"check"(&string key) -> $handle[Result[void, OrmAuthError]];            # ERR_ORM_AUTH_RATE_LIMITED(retry_after_secs)
    $fn:"record_failure"(&string key) -> $handle[Result[void, OrmAuthError]];
    $fn:"reset"(&string key) -> $handle[Result[void, OrmAuthError]];
}
```

Implemented as a token bucket + sliding-window counter in the session backend; keys are hashed (`SHA-256(account || ip /24)`), so enumerating accounts via the limiter is not possible, and the limiter applies **uniformly** to existing and non-existing accounts. Unknown-user logins still call `PasswordHasher::dummy_verify` so response time does not reveal account existence.

---

# 7. TYPED ERROR MODEL (`OrmAuthError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OrmAuthError` -> `@error_band("E10430..E10459")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10430..E10459")
$enum: OrmAuthError : u16 {
    ERR_ORM_AUTH_NO_RESULT_FOUND        = 10430,   # QuerySet.get() matched 0 rows
    ERR_ORM_AUTH_MULTIPLE_OBJECTS       = 10431,   # QuerySet.get() matched > 1 row
    ERR_ORM_AUTH_INTEGRITY_VIOLATION(string),      # 10432: UNIQUE / FOREIGN KEY / NOT NULL / CHECK failure (constraint name)
    ERR_ORM_AUTH_LOCK_TIMEOUT           = 10433,   # migration or SELECT FOR UPDATE exceeded lock_timeout_ms
    ERR_ORM_AUTH_UNSAFE_DROP_REJECTED   = 10434,   # orm_migration_fsm blocked a destructive step
    ERR_ORM_AUTH_INVALID_CREDENTIALS    = 10435,   # password verify failed (never says which part)
    ERR_ORM_AUTH_TOKEN_EXPIRED          = 10436,   # JWT exp (minus leeway) < now
    ERR_ORM_AUTH_TOKEN_SIGNATURE_INVALID = 10437,  # JWKS / HMAC / EdDSA signature mismatch
    ERR_ORM_AUTH_TOTP_CODE_INVALID      = 10438,
    ERR_ORM_AUTH_PASSKEY_CHALLENGE_FAILED = 10439,
    ERR_ORM_AUTH_ACCESS_DENIED          = 10440,   # RbacPolicy.authorize() returned false
    ERR_ORM_AUTH_VALIDATION_FAILED(u32),           # 10441: number of field errors (detail in ValidationErrors)
    ERR_ORM_AUTH_DEADLOCK_DETECTED      = 10442,   # retryable
    ERR_ORM_AUTH_SERIALIZATION_FAILURE  = 10443,   # retryable (SQLSTATE 40001)
    ERR_ORM_AUTH_POOL_EXHAUSTED         = 10444,   # acquire_timeout_ms elapsed
    ERR_ORM_AUTH_BACKEND_UNSUPPORTED(string),      # 10445: feature absent on this backend (ArrayField on MySQL, ...)
    ERR_ORM_AUTH_MIGRATION_CONFLICT(string),       # 10446: multiple heads / dependency cycle (migration ids)
    ERR_ORM_AUTH_MIGRATION_CHECKSUM_MISMATCH = 10447,
    ERR_ORM_AUTH_TOKEN_NOT_YET_VALID    = 10448,   # nbf in the future beyond leeway
    ERR_ORM_AUTH_TOKEN_AUDIENCE_MISMATCH = 10449,
    ERR_ORM_AUTH_TOKEN_ALG_REJECTED(string),       # 10450: "none" or an algorithm outside allowed_algs
    ERR_ORM_AUTH_JWKS_FETCH_FAILED(string),        # 10451: URL + cause
    ERR_ORM_AUTH_OIDC_STATE_MISMATCH    = 10452,
    ERR_ORM_AUTH_REFRESH_REUSE_DETECTED = 10453,   # whole token family revoked
    ERR_ORM_AUTH_SESSION_EXPIRED        = 10454,
    ERR_ORM_AUTH_CSRF_FAILED            = 10455,
    ERR_ORM_AUTH_RATE_LIMITED(u64),                # 10456: retry_after_secs
    ERR_ORM_AUTH_PASSWORD_POLICY_VIOLATION(string),# 10457: rule name
    ERR_ORM_AUTH_AUDIT_WRITE_FAILED     = 10458,   # admin mutation refused because the audit record could not be made durable
    ERR_ORM_AUTH_FIELD_LOOKUP_INVALID   = 10459    # unknown field path or lookup (band is now fully allocated)
}

$fn:"orm_auth_error_message"(OrmAuthError err) -> string;
$fn:"orm_auth_error_is_retryable"(OrmAuthError err) -> bool;   # DEADLOCK_DETECTED, SERIALIZATION_FAILURE, POOL_EXHAUSTED, LOCK_TIMEOUT, JWKS_FETCH_FAILED
$fn:"orm_auth_error_http_status"(OrmAuthError err) -> u16;      # 404, 409, 401, 403, 422, 429, 503 mapping used by AdminSite and ApiRouter
```

Rename table from the first-round names (kept as deprecated aliases for one release): `ErrNoResultFound` -> `ERR_ORM_AUTH_NO_RESULT_FOUND`, `ErrMultipleObjectsReturned` -> `ERR_ORM_AUTH_MULTIPLE_OBJECTS`, `ErrIntegrityViolation` -> `ERR_ORM_AUTH_INTEGRITY_VIOLATION`, `ErrLockTimeout` -> `ERR_ORM_AUTH_LOCK_TIMEOUT`, `ErrUnsafeDropRejected` -> `ERR_ORM_AUTH_UNSAFE_DROP_REJECTED`, `ErrInvalidCredentials` -> `ERR_ORM_AUTH_INVALID_CREDENTIALS`, `ErrTokenExpired` -> `ERR_ORM_AUTH_TOKEN_EXPIRED`, `ErrTokenSignatureInvalid` -> `ERR_ORM_AUTH_TOKEN_SIGNATURE_INVALID`, `ErrTotpCodeInvalid` -> `ERR_ORM_AUTH_TOTP_CODE_INVALID`, `ErrPasskeyChallengeFailed` -> `ERR_ORM_AUTH_PASSKEY_CHALLENGE_FAILED`, `ErrAccessDenied` -> `ERR_ORM_AUTH_ACCESS_DENIED`. The registry (§8.12) count for this enum is now 30 of 30 slots; the band is full.

**Edge cases**
- `QuerySet[M].get()` returns `ERR_ORM_AUTH_NO_RESULT_FOUND` on 0 rows and `ERR_ORM_AUTH_MULTIPLE_OBJECTS` on >= 2 rows (matching Django's `DoesNotExist` / `MultipleObjectsReturned`); it issues `LIMIT 21` and stops reading after the second row.
- `QuerySet[M].paginate_keyset()` requires a deterministic unique tie-breaker column (typically `-id` or `created_at, id`) to avoid skipped or duplicated rows under concurrent inserts; the cursor is an opaque base64url of the last row's sort tuple, HMAC-signed so clients cannot forge it.
- `JwtCodec.verify_with_jwks()` rejects `alg: "none"`, enforces `aud` + `exp` + `nbf` with the configurable 30 s leeway, and never trusts a `jku`/`x5u`/`jwk` header (key material comes only from configured JWKS).
- `PasswordHasher.verify_password` runs in constant time with respect to the stored hash and transparently handles PHC-formatted `$argon2id$`, `$scrypt$`, `$2b$` and `$pbkdf2-sha256$` hashes; malformed PHC strings return `Ok(false)` after a dummy verify rather than an error, to avoid an oracle.
- Error messages never include password, token or secret bytes; `ERR_ORM_AUTH_INTEGRITY_VIOLATION` carries only the constraint name.

---

# 8. AUTO-GENERATED ADMIN PANEL & AUDIT TRAIL (`$std::backend::admin`)

```vetra
$struct: AdminModelConfig {
    string model_name;
    $list[string] list_display_fields;
    $list[string] search_fields;                 # lowered to icontains OR-chain or Postgres full-text
    $list[string] list_filter_fields;
    $list[string] readonly_fields;
    $list[string] ordering;
    u32 list_per_page <- 100u32;
    bool record_audit_diff_log;
    $list[AdminAction] actions;                  # bulk actions, e.g. "delete_selected"
    $map[string, string] field_widgets;          # field -> "textarea" | "datepicker" | "json" | "autocomplete"
}

$struct: AdminAction { string name; string description; string required_permission; }

$class: "AdminSite" {
    $fn:"new"(string title, string base_path, &RbacPolicy policy) -> AdminSite;        # e.g., "/admin"
    $fn:"register_model"(AdminModelConfig cfg) -> void;
    $fn:"unregister_model"(string model_name) -> void;
    $fn:"to_api_router"() -> ApiRouter;       # GET list/detail, POST create, PATCH update, DELETE, POST actions/<name>, GET history/<pk>
}

$struct: AuditRecord {
    u64 seq;
    u64 timestamp_unix_ns;
    string actor_sub;
    string action;               # "create" | "update" | "delete" | "action:<name>" | "login" | "permission_change"
    string model_name;
    string object_pk;
    $map[string, (string, string)] field_diff;   # field -> (before, after); secrets masked
    $buf[u8] prev_hash;          # SHA-256 of previous record (hash chain)
    $buf[u8] this_hash;          # SHA-256(prev_hash || canonical record bytes)
}

$class: "AuditLog" {
    $fn:"append"(&AuditRecord rec) -> $handle[Result[u64, OrmAuthError]];            # durable before returning (strict durability fence, SYNC-GATE)
    $fn:"verify_chain"(u64 from_seq, u64 to_seq) -> $handle[Result[bool, OrmAuthError]];
    $fn:"export_range"(u64 from_seq, u64 to_seq) -> $handle[Result[$buf[u8], OrmAuthError]];
}
```

Contract: an admin mutation is **write-ahead audited** - the audit record is appended and made durable first; if that fails the mutation is refused with `ERR_ORM_AUTH_AUDIT_WRITE_FAILED`. The log is append-only (no update/delete API exists); `verify_chain` detects tampering of any record by re-hashing. Admin endpoints require `view`/`add`/`change`/`delete` permissions per model (`RbacPolicy::model_permissions`), apply CSRF protection for cookie sessions, and honour `readonly_fields` server-side (client-submitted values are ignored, not trusted).

---

# 9. UNIFIED `$export` MANIFEST

```vetra
$export: {
    DbBackendKind, OnDeleteRule, IsolationLevel, DbPoolConfig,
    Model, ValidationErrors, ModelMeta, IndexDef, ConstraintKind, ConstraintDef,
    ModelField, CharField, TextField, SlugField, EmailField, URLField,
    IntegerField, SmallIntegerField, BigIntegerField, PositiveIntegerField,
    AutoField, BigAutoField, SmallAutoField, FloatField, DecimalField, BooleanField,
    DateField, TimeField, DateTimeField, DurationField, UUIDField, BinaryField,
    GenericIPAddressField, JSONField, ArrayField, FileField, ImageField, GeneratedField,
    ForeignKey, OneToOneField, ManyToManyField,
    Q, F, Value, When, Case, ExpressionWrapper, OuterRef, Subquery, Exists, Coalesce, Cast,
    Window, FuncExpr, Count, Sum, Avg, Min, Max, StdDev, Variance,
    PageResult, OrderTerm, UpsertSpec, QuerySet, ModelManager, DbRouter, DjangoOrmSignalBus, DbTransaction,
    MigrationStep, MigrationRisk, MigrationOpKind, MigrationRunner, OnlineMigrationOptions,
    orm_migration_fsm,
    $state_mig_clean, $state_mig_planning, $state_mig_applying,
    $state_mig_rolledback, $state_mig_shadow_online_copy, $state_mig_verified_locked
};
```

The auth/admin symbols are exported by the additive block in Section 15.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `QuerySet[M]` | yes | yes (immutable builder value) | Owns AST predicate tree (arena, structure-shared) | `O(1)` builder chain; DB-bound on terminals | COMPUTE / ASYNC |
| `DbTransaction` | yes | no | Owns checked-out pool connection (`$drop` rolls back if uncommitted) | `O(1)` savepoint/commit | ASYNC |
| `DbPoolConfig` pool | yes | yes | Owns connections, statement cache | `O(1)` acquire (lock-free freelist) | ASYNC |
| `MigrationRunner` | yes | no | Holds advisory lease while running | `O(S)` steps | ASYNC |
| `PasswordHasher` | yes | yes | Stateless crypto wrapper; scratch matrix zeroized | `O(m * t)` Argon2id memory-hard (~60-120 ms at defaults on a modern x86-64 core) | ASYNC (cpu pool) |
| `JwtCodec` | yes | yes (cached JWKS, RCU swap) | Owns JWKS key cache | `O(1)` EdDSA/ES256 verify (~50-100 us) | COMPUTE / ASYNC on miss |
| `SessionStore` / `RefreshTokenStore` | yes | yes | Owns backend client | `O(1)` | ASYNC |
| `RbacPolicy` | yes | yes (immutable post-setup) | Owns role-permission & ABAC maps | `O(1)` role check + `O(A)` ABAC rules | COMPUTE |
| `AuditLog` | yes | yes (single writer routine, MPSC ingest) | Owns segment files | `O(1)` append; `O(n)` verify | ASYNC |

Memory/allocation: a `QuerySet` node is 32-96 bytes in an arena freed when the last clone drops; `fetch_all` allocates one contiguous `$list[M]` plus per-row string/`$buf` bodies in `$tier2_dram`; `iterator` keeps `O(chunk_size)` rows live. No ORM call allocates on `$tier3_cxl`/`$tier4_zram` implicitly; very large result sets should be consumed via `iterator`.

---

# 11. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| ORM + QuerySet | ODB / SQLite C | Django ORM / SQLAlchemy | Diesel / SeaORM | Hibernate / JPA / jOOQ | `$@Model`, `QuerySet[M]` |
| Migrations | custom SQL | Django `makemigrations` / Alembic | `sqlx migrate` / Refinery / `diesel migration` | Flyway / Liquibase | `MigrationRunner`, `orm_migration_fsm` |
| Zero-downtime schema change | `gh-ost`, `pt-online-schema-change` | `django-pg-zero-downtime-migrations` | `pg-osc` | Liquibase + expand/contract | `migrate_online` |
| Password hashing | `libargon2`, `libsodium crypto_pwhash` | `argon2-cffi`, `passlib`, Django hashers | `argon2`, `password-hash` | Spring `Argon2PasswordEncoder` | `PasswordHasher` |
| JWT / JWKS | `libjwt`, `l8w8jwt` | `PyJWT`, `Authlib` | `jsonwebtoken`, `jwt-simple` | `nimbus-jose-jwt`, Spring Security | `JwtCodec` |
| OAuth2 / OIDC client | `liboauth2` | `Authlib`, `requests-oauthlib` | `openidconnect`, `oauth2` | Spring Security OAuth2 Client | `OidcClient` |
| Sessions / CSRF | custom | Django sessions + `CsrfViewMiddleware` | `tower-sessions`, `axum-csrf` | Spring Session | `SessionStore`, `CsrfProtection` |
| TOTP / HOTP | `liboath` | `pyotp` | `totp-rs` | `java-otp` | `TotpMfa` |
| WebAuthn | `libfido2` | `py_webauthn` | `webauthn-rs` | `java-webauthn-server` | `WebAuthnPasskey` |
| RBAC/ABAC | `casbin-cpp` | `django-guardian`, `casbin` | `casbin-rs` | Spring Security / `jcasbin` | `RbacPolicy` |
| Auto-Admin | none | Django Admin | none | Spring Data REST / Admin | `$@AdminModel`, `AdminSite` |

**Not provided (consciously)**: lazy attribute loading / implicit queries on attribute access (Hibernate proxies, Django FK descriptors) - every relation load is an explicit `select_related`/`prefetch_related`/`get` so no hidden I/O exists in an async runtime; session-level identity maps and dirty-checking `flush()` (SQLAlchemy `Session`, Hibernate `EntityManager`) - see [`std-db-orm-library.md`](../db/std-db-orm-library.md) for the unit-of-work pattern; password grant and implicit OAuth flows; JWT `none`/`jku` support; MD5/SHA1-based password hashers.

| Django / SQLAlchemy construct | Vetra |
| :--- | :--- |
| `Model.objects.filter(a=1)` | `Article::objects().filter(Q::eq("a", 1))` |
| `Model.objects.select_related("fk")` | `.select_related(["fk"])` |
| `F("n") + 1` in `update()` | `.update_f("n", F::col("n").add(1))` |
| `transaction.atomic()` | `DbTransaction::begin_atomic(...)` + `commit` |
| `RunPython` | `MigrationOpKind::RunVetra` |
| `check_password` / `make_password` | `PasswordHasher::verify_password` / `hash_password` |
| `@login_required` / `permission_required` | `RbacPolicy::authorize` in a route guard |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **N+1 Elimination**: Use `.select_related(["account"])` for single-valued `ForeignKey`/`OneToOneField` (`SQL LEFT JOIN`) and `.prefetch_related(["tags"])` for `ManyToManyField` / reverse FKs (2 queries using `WHERE id IN (...)`).
- **Connection Pooling**: `DbPoolConfig` routes `.using("replica")` / read-only `QuerySet`s to `read_replica_dsns` while pinning active `DbTransaction` blocks to `primary_dsn`. Pool size rule of thumb: `max_connections ≈ cores * 2 + effective_spindles` per process; PgBouncer transaction pooling requires `prepared_statement_cache <- false`.
- **Pipelining**: statements inside one transaction are sent in PostgreSQL pipeline mode (protocol v3 `Sync` batching) - 5-10x throughput on small statements over 1 ms RTT links.
- **SQLite WAL**: `DbBackendKind.SqliteWal` enables `PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON;` automatically; single writer, many readers; `BEGIN IMMEDIATE` for write transactions to avoid upgrade deadlocks.
- **Password hashing**: schedule on the dedicated `cpu` blocking pool with a concurrency cap (default `cores / 2`) so a login storm cannot saturate the event loop or exhaust memory (`64 MiB` x concurrent hashes).
- **JWT verify**: EdDSA (Ed25519) verifies ~20 000/s/core, ES256 ~12 000/s/core, RS256 (2048-bit) ~30 000/s/core with AVX2/IFMA big-integer paths on x86-64; ARM64 uses the same constant-time field code with NEON.
- **Platform**: all three backends behave identically in the test matrix except where Section 2.2 says otherwise; SQLite lacks `ArrayField`, `select_for_update`, `DISTINCT ON`, and `ExclusionConstraint`.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Run ORM and Auth tests against an in-memory `SqliteWal` (`":memory:"`) or an ephemeral Postgres container wrapped in `DbTransaction.begin_atomic()` that rolls back at test teardown.
- Mandatory test matrix: (1) `get()` 0 rows & >1 row errors, (2) `select_related` / `prefetch_related` query-count assertions (`<= 2` queries), (3) `savepoint` + `rollback_to`, (4) `Argon2id` verify + expired JWT rejection + RBAC/ABAC denial, (5) `MigrationRunner` `unsafe_drop_detected` gate, (6) `alg: none` and RS256->HS256 key-confusion tokens rejected, (7) refresh-token reuse revokes the whole family, (8) TOTP replay rejected by `verify_and_consume`, (9) WebAuthn counter regression rejected, (10) audit-chain tamper detected by `verify_chain`, (11) `to_sql()` golden files per backend, (12) `migrate_online` backfill pauses under simulated replica lag.
- Property tests (`$fuzz`): random `Q` trees lowered on all three backends return identical row sets against a seeded fixture; PHC parser fuzz (no panic, no oracle); JWT parser fuzz with truncated/over-long segments.

```vetra
$test: "orm_query_count_and_get_errors" {
    $var: DbPoolConfig cfg <- DbPoolConfig(backend: DbBackendKind::SqliteWal, primary_dsn: ":memory:", read_replica_dsns: []);
    $var: DbTransaction tx <- $await DbTransaction::begin_atomic(DbBackendKind::SqliteWal)?;
    $var: QuerySet[Article] qs <- Article::objects().filter(Q::eq("slug", "missing"));
    $match: $await qs.get(Q::eq("slug", "missing")) {
        Err(OrmAuthError::ERR_ORM_AUTH_NO_RESULT_FOUND) => { assert_true(true); },
        other => { assert_true(false); }
    }
    $await tx.rollback()?;
}

$bench: "argon2id_default_params_hash" {
    $var: string h <- $await PasswordHasher::hash_password(PasswordAlg::Argon2id, "correct-horse-battery")?;
    black_box(h);
}
```

---

# 14. WORKED EXAMPLES

## 14.1 Argon2id login with transparent rehash, RBAC/ABAC and TOTP

```vetra
$test: "auth_argon2_rbac_and_totp_smoke" {
    $var: string hash <- $await PasswordHasher::hash_password(PasswordAlg::Argon2id, "correct-horse-battery")?;
    assert_true($await PasswordHasher::verify_password("correct-horse-battery", hash)?);
    assert_false($await PasswordHasher::verify_password("wrong", hash)?);

    $var: RbacPolicy pol <- RbacPolicy::new();
    pol.grant_role_permission("editor", "update", "Article");
    pol.add_abac_row_rule("Article", $lambda(claims, owner): claims.sub === owner || claims.roles.contains("admin"));
    $var: JwtClaims actor <- JwtClaims { sub: "u_42", roles: ["editor"], exp_unix: 9999999999u64, jti: None,
                                         iss: None, aud: None, nbf_unix: None, iat_unix: None, nonce: None, extra: {} };
    assert_true(pol.authorize(&actor, "update", "Article", "u_42"));
    assert_false(pol.authorize(&actor, "update", "Article", "u_99"));

    $var: (string, string) enrol <- TotpMfa::generate_secret_uri("ada@example.org", "Vetra");
    $var: string code <- TotpMfa::hotp(base32_decode(enrol.1)?, 1u64, 6u8, OtpHash::Sha1);
    assert_eq(code.len(), 6usize);
}
```

## 14.2 Transactional savepoint + keyset pagination

```vetra
at $env:$path::$default <- "std.backend.orm" get {
    "DbTransaction", "DbBackendKind", "QuerySet", "Q", "PageResult", "OrmAuthError"
}

$async $fn:"transfer_and_list"(QuerySet[Invoice] qs, Option[string] cursor) -> Result[PageResult[Invoice], OrmAuthError] {
    $var: DbTransaction tx <- $await DbTransaction::begin_atomic(DbBackendKind::Postgres)?;
    $await tx.savepoint("before_batch")?;
    $var: PageResult[Invoice] page <- $await qs
        .filter(Q::eq("status", "OPEN"))
        .order_by("-id")
        .paginate_keyset(cursor, 25u32)?;
    $await tx.commit()?;
    $ret Ok(page);
}
```

## 14.3 Refresh rotation + JWT verification middleware

```vetra
$async $fn:"authenticate_bearer"(&string token, &$list[Jwk] keys) -> Result[JwtClaims, OrmAuthError] {
    $var: JwtValidation v <- JwtValidation(
        allowed_algs: [JwtAlg::EdDSA, JwtAlg::ES256], issuer: Some("https://id.example.org"),
        audiences: ["vetra-api"], leeway_secs: 30u64, require_exp: true, require_nbf: false,
        required_claims: ["sub"], max_age_secs: None
    );
    $ret JwtCodec::verify(token, keys, &v);                 # COMPUTE with a warm JWKS cache
}

$async $fn:"refresh_session"(RefreshTokenStore store, &string presented) -> Result[(string, string), OrmAuthError] {
    $match: $await store.rotate(presented) {
        Ok(pair) => $ret Ok(pair),
        Err(OrmAuthError::ERR_ORM_AUTH_REFRESH_REUSE_DETECTED) => {
            # family already revoked by rotate(); force full re-login and raise an audit event
            $ret Err(OrmAuthError::ERR_ORM_AUTH_REFRESH_REUSE_DETECTED);
        },
        Err(e) => $ret Err(e)
    }
}
```

## 14.4 Online migration with replica-lag throttling

```vetra
$async $fn:"add_invoice_status_online"() -> Result[u32, OrmAuthError] {
    $var: OnlineMigrationOptions opts <- OnlineMigrationOptions(
        backfill_batch_rows: 5000u32, max_replica_lag_ms: 2000u64, cutover_lock_timeout_ms: 1500u64,
        verify_row_counts: true, verify_checksums: true
    );
    $ret $await MigrationRunner::migrate_online("migrations/", opts);
}
```

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { OrmAuthError, PasswordAlg, JwtAlg, SameSite, SessionBackendKind, OtpHash,
             AttestationConveyance, UserVerification, AttestationFormat };
    $struct: { PasswordParams, PasswordPolicy, JwtClaims, JwtValidation, Jwk,
               OidcProviderConfig, OidcAuthRequest, TokenSet, DeviceCodeGrant,
               SessionConfig, TotpParams, PasskeyCredential, AuthzDecision, ThrottleConfig,
               AdminModelConfig, AdminAction, AuditRecord };
    $obj: { PasswordHasher, JwtCodec, OidcClient, RefreshTokenStore, SessionStore, CsrfProtection,
            TotpMfa, WebAuthnPasskey, RbacPolicy, Throttle, AdminSite, AuditLog };
    $fn: { orm_auth_error_message, orm_auth_error_is_retryable, orm_auth_error_http_status }
}
```

## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `session_record` | `backend_orm_auth_container_session_record_encode` / `_decode` | session (text), user (text), issued (uint), expires (uint), claims (bytes) |
