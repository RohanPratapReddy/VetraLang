# STANDARD DJANGO-CLASS ORM, MIGRATIONS, AUTH & AUTO-ADMIN LIBRARY ($std::backend::orm, auth, admin)

- **NOTE**: This specification defines **`$std::backend::orm`**, **`$std::backend::auth`**, and **`$std::backend::admin`** (member modules of the [`std-backend`](std-backend-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers Django-style batteries-included data & security tooling: declarative `$@Model`/`Model`/`ModelManager`/all `Field`s/`Window`/`Subquery`/`DjangoOrmSignalBus`/`DbRouter`, async composable `QuerySet<M>` (`select_related`, `prefetch_related`, `annotate`, `aggregate`, `F`, `Q`, `Case`/`When`, keyset/offset pagination, `SAVEPOINT` transactions, read-replica routing) across PostgreSQL, MySQL, and SQLite ([`$std::$file::binaryfmt`](../file/std-file-sqlite-hdf5-binary-library.md) & [`$std::db`](../db/std-db-library.md); pairs with [`$std::sqlalchemy`](../db/std-db-sqlalchemy-library.md) & [`$std::orm`](../db/std-db-orm-library.md), powered at runtime by [`database-engine.md`](../../engines/database-engine.md)), AST `makemigrations` + lock-safe `MigrationRunner`, `Argon2id`/`scrypt`/`JWT`/`JWKS`/`OAuth2`+`OIDC` PKCE/Passkeys/Sessions/TOTP/**RBAC + Row-Level ABAC** (backed by [`$std::crypto::kdf`](../crypto/std-crypto-hash-kdf-library.md) & [`$std::crypto::ecc`](../crypto/std-crypto-dh-ecc-library.md)), and `$@AdminModel` auto-generated CRUD admin endpoints + immutable Audit Logs.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. DECLARATIVE `$@Model` ORM & ASYNC `QuerySet<M>` (`$std::backend::orm`)

```vetra
$enum: DbBackendKind { Postgres, MySql, SqliteWal }
$enum: OnDeleteRule  { CASCADE, SET_NULL, PROTECT, RESTRICT }

$struct: DbPoolConfig {
    DbBackendKind backend;
    string primary_dsn;
    $list<string> read_replica_dsns;
    u32 max_connections;
    u64 acquire_timeout_ms;
    u64 lock_timeout_ms;
}

# Declarative Model base & Manager (Django ORM parity; pairs with $std::sqlalchemy & $std::orm)
$trait: Model {
    $fn:"save"(&mut $self, Option<$list<string>> update_fields <- None) -> Result[void, DbError];
    $fn:"delete"(&mut $self) -> Result[u64, DbError];
    $fn:"refresh_from_db"(&mut $self, Option<$list<string>> fields <- None) -> Result[void, DbError];
    $fn:"full_clean"($self_ref) -> Result[void, ValidationError];
}

$cls: "ModelField"       { $field: string db_column; $field: bool null; $field: bool blank; $field: bool db_index; $field: bool unique; }
$cls: "CharField"        { $field: ModelField base; $field: u32 max_length; }
$cls: "TextField"        { $field: ModelField base; }
$cls: "IntegerField"     { $field: ModelField base; }
$cls: "BigAutoField"     { $field: ModelField base; }
$cls: "DecimalField"     { $field: ModelField base; $field: u8 max_digits; $field: u8 decimal_places; }
$cls: "BooleanField"     { $field: ModelField base; $field: bool default_val; }
$cls: "DateTimeField"    { $field: ModelField base; $field: bool auto_now; $field: bool auto_now_add; }
$cls: "UUIDField"        { $field: ModelField base; }
$cls: "JSONField"        { $field: ModelField base; }
$cls: "ForeignKey"       { $field: string to_model; $field: OnDeleteRule on_delete; $field: Option<string> related_name; }
$cls: "OneToOneField"    { $field: string to_model; $field: OnDeleteRule on_delete; }
$cls: "ManyToManyField"  { $field: string to_model; $field: Option<string> through; }

# Boolean predicate tree (Django Q-objects) & Expressions (F, Value, Case/When, Subquery, Window, Aggregates)
$class: "Q" {
    $fn:"eq"(string field, string val) -> Q;
    $fn:"gt"(string field, i64 val) -> Q;
    $fn:"icontains"(string field, string substr) -> Q;
    $fn:"is_null"(string field) -> Q;
    $fn:"and"($self, Q other) -> Q;
    $fn:"or"($self, Q other) -> Q;
    $fn:"not"($self) -> Q;
}

$class: "F" {
    $fn:"col"(string field_name) -> F;
    $fn:"add"($self, i64 delta) -> F;
    $fn:"sub"($self, i64 delta) -> F;
}

$cls: "Value"             { $static $method: "new"(Any value) -> Value; }
$cls: "When"              { $static $method: "new"(Q condition, Any then) -> When; }
$cls: "Case"              { $static $method: "new"(&$list<When> cases, Option<Any> default <- None) -> Case; }
$cls: "ExpressionWrapper" { $static $method: "new"(Any expression, ModelField output_field) -> ExpressionWrapper; }
$cls: "OuterRef"          { $static $method: "new"(string name) -> OuterRef; }
$cls: "Subquery"          { $static $method: "new"(Any queryset) -> Subquery; }
$cls: "Exists"            { $static $method: "new"(Any queryset) -> Exists; }
$cls: "Window"            { $static $method: "new"(Any expression, Option<&$list<string>> partition_by <- None, Option<&$list<string>> order_by <- None) -> Window; }
$cls: "FuncExpr"          { $static $method: "new"(string function_name, &$list<Any> expressions) -> FuncExpr; }
$cls: "Count"             { $static $method: "new"(string expression, bool distinct <- false) -> Count; }
$cls: "Sum"               { $static $method: "new"(string expression) -> Sum; }
$cls: "Avg"               { $static $method: "new"(string expression) -> Avg; }
$cls: "Min"               { $static $method: "new"(string expression) -> Min; }
$cls: "Max"               { $static $method: "new"(string expression) -> Max; }

$struct: PageResult[M] {
    $list<M> items;
    Option<string> next_keyset_cursor;
    u64 total_estimate;
}

$class: "QuerySet<M>" {
    $fn:"filter"($self, Q predicate) -> QuerySet<M>;
    $fn:"exclude"($self, Q predicate) -> QuerySet<M>;
    $fn:"order_by"($self, string col_expr) -> QuerySet<M>;          # "-created_at" for DESC
    $fn:"select_related"($self, $list<string> fk_paths) -> QuerySet<M>;   # Emits SQL LEFT JOIN
    $fn:"prefetch_related"($self, $list<string> m2m_paths) -> QuerySet<M>;# Batched IN(...) eliminating N+1
    $fn:"annotate"($self, string alias, Any agg_expr) -> QuerySet<M>;
    $fn:"aggregate"($self, &$dict<string, Any> kwargs) -> Result[$dict<string, Any>, DbError];
    $fn:"only"($self, &$list<string> fields) -> QuerySet<M>;
    $fn:"defer"($self, &$list<string> fields) -> QuerySet<M>;
    $fn:"distinct"($self) -> QuerySet<M>;
    $fn:"union"($self, &$list<QuerySet<M>> other_qs, bool all <- false) -> QuerySet<M>;
    $fn:"select_for_update"($self, bool nowait <- false, bool skip_locked <- false) -> QuerySet<M>;
    $fn:"using"($self, string alias) -> QuerySet<M>;
    $fn:"limit"($self, u64 count) -> QuerySet<M>;
    $fn:"paginate_keyset"($self, Option<string> cursor, u32 page_size) -> Result[PageResult<M>, string];
    $fn:"fetch_all"($self) -> Result[$list<M>, string];
    $fn:"get"($self, Q predicate) -> Result[M, NoResultFound];
    $fn:"create"($self, &$dict<string, Any> fields) -> Result[M, DbError];
    $fn:"get_or_create"($self, &$dict<string, Any> defaults, Q lookup) -> Result[(M, bool), DbError];
    $fn:"update_or_create"($self, &$dict<string, Any> defaults, Q lookup) -> Result[(M, bool), DbError];
    $fn:"bulk_create"($self, &$list<M> objs, Option<u32> batch_size <- None, bool ignore_conflicts <- false) -> Result[$list<M>, DbError];
    $fn:"bulk_update"($self, &$list<M> objs, &$list<string> fields, Option<u32> batch_size <- None) -> Result[u64, DbError];
    $fn:"values"($self, &$list<string> fields) -> Result[$list<$dict<string, Any>>, DbError];
    $fn:"values_list"($self, &$list<string> fields, bool flat <- false) -> Result[$list<Any>, DbError];
    $fn:"in_bulk"($self, &$list<Any> id_list) -> Result[$dict<Any, M>, DbError];
    $fn:"exists"($self) -> Result[bool, DbError];
    $fn:"count"($self) -> Result[u64, DbError];
    $fn:"delete"($self) -> Result[u64, DbError];
    $fn:"update_f"($self, string field, F expr) -> Result[u64, string];
}

$class: "ModelManager<M>" {
    $fn:"get_queryset"($self_ref) -> QuerySet<M>;
    $fn:"create"(&mut $self, &$dict<string, Any> fields) -> Result[M, DbError];
    $fn:"using"($self_ref, string alias) -> QuerySet<M>;
}

$trait: DbRouter {
    $fn:"db_for_read"($self_ref, string model_name) -> Option<string>;
    $fn:"db_for_write"($self_ref, string model_name) -> Option<string>;
    $fn:"allow_relation"($self_ref, string model_a, string model_b) -> Option<bool>;
    $fn:"allow_migrate"($self_ref, string db_alias, string app_label, string model_name) -> Option<bool>;
}

$cls: "DjangoOrmSignalBus" {
    $static $method: "pre_save"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "post_save"(string model_name, fn(Any, bool) -> void receiver) -> void;
    $static $method: "pre_delete"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "post_delete"(string model_name, fn(Any) -> void receiver) -> void;
    $static $method: "m2m_changed"(string model_name, fn(Any, string) -> void receiver) -> void;
}

$class: "DbTransaction" {
    $fn:"begin_atomic"(DbBackendKind kind) -> Result[DbTransaction, string];
    $fn:"savepoint"(&mut $self, string name) -> Result[void, string];
    $fn:"rollback_to"(&mut $self, string name) -> Result[void, string];
    $fn:"commit"($self) -> Result[void, string];
}
```

---

# 2. AST SCHEMA MIGRATIONS (`orm::migrations`) & SAFETY FSM (`$stmac`)

```vetra
$struct: MigrationStep {
    string migration_id;   # e.g., "0004_add_invoice_idx"
    string up_sql;
    string down_sql;
    bool requires_table_rewrite;
}

$struct: $state_mig_clean      { u32 applied_count; string latest_id; }
$struct: $state_mig_planning   { u32 pending_steps; bool unsafe_drop_detected; }
$struct: $state_mig_applying   { string active_step_id; u64 lock_wait_ms; }
$struct: $state_mig_rolledback { string failed_step_id; string db_error; }

$stmac: ($name <- "orm_migration_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_mig_clean, $struct:$state_mig_planning,
        $struct:$state_mig_applying, $struct:$state_mig_rolledback
    ];
    $init: $struct:$state_mig_clean;
    $transition: (from: $state_mig_clean,      to: $state_mig_planning,   on: diff_models);
    $transition: (from: $state_mig_planning,   to: $state_mig_applying,   on: apply_approved, if: $state_mig_planning.unsafe_drop_detected === false);
    $transition: (from: $state_mig_applying,   to: $state_mig_clean,      on: all_steps_ok);
    $transition: (from: $state_mig_applying,   to: $state_mig_rolledback, on: step_failed);
}

$class: "MigrationRunner" {
    $fn:"makemigrations"(string models_dir, string out_migrations_dir) -> Result[$list<MigrationStep>, $list<Diagnostic>];
    $fn:"migrate_up"(string migrations_dir, u64 lock_timeout_ms) -> Result[u32, string];
    $fn:"rollback_to"(string target_migration_id) -> Result[void, string];
}
```

---

# 3. AUTHENTICATION, SESSIONS, OIDC, PASSKEYS & RBAC/ABAC (`$std::backend::auth`)

```vetra
$enum: PasswordAlg { Argon2id, Scrypt, Bcrypt }
$enum: JwtAlg      { EdDSA, ES256, RS256, HS256 }

$class: "PasswordHasher" {
    $fn:"hash_password"(PasswordAlg alg, string raw_password) -> Result[string, string]; # PHC encoded string
    $fn:"verify_password"(string raw_password, string phc_hash) -> bool;                  # Constant-time verify
}

$struct: JwtClaims {
    string sub;
    $list<string> roles;
    u64 exp_unix;
    Option<string> jti;
}

$class: "JwtCodec" {
    $fn:"sign"(JwtAlg alg, &JwtClaims claims, string private_key_pem) -> Result[string, string];
    $fn:"verify_with_jwks"(string token, string jwks_url_or_json, string audience) -> Result[JwtClaims, string];
}

$class: "OidcClient" {
    $fn:"build_pkce_auth_url"(string issuer, string client_id, string redirect_uri, $list<string> scopes) -> (string, string); # (url, code_verifier)
    $fn:"exchange_code_pkce"(string code, string code_verifier) -> Result[JwtClaims, string];
}

$class: "RbacPolicy" {
    $fn:"new"() -> RbacPolicy;
    $fn:"grant_role_permission"(&mut $self, string role, string action, string resource_kind) -> void;
    $fn:"add_abac_row_rule"(&mut $self, string resource_kind, $fn(&JwtClaims, string) -> bool predicate) -> void;
    $fn:"authorize"($self_ref, &JwtClaims actor, string action, string resource_kind, string owner_id) -> bool;
}

$class: "TotpMfa" {
    $fn:"generate_secret_uri"(string account_email, string issuer) -> (string, string);
    $fn:"verify_code_rfc6238"(string base32_secret, string six_digit_code, u8 window_skew) -> bool;
}
```

---

# 4. AUTO-GENERATED ADMIN PANEL & AUDIT TRAIL (`$std::backend::admin`)

```vetra
$struct: AdminModelConfig {
    string model_name;
    $list<string> list_display_fields;
    $list<string> search_fields;
    $list<string> list_filter_fields;
    $list<string> readonly_fields;
    bool record_audit_diff_log;
}

$class: "AdminSite" {
    $fn:"new"(string title, string base_path, RbacPolicy &policy) -> AdminSite; # e.g., "/admin"
    $fn:"register_model"(&mut $self, AdminModelConfig cfg) -> void;
    $fn:"to_api_router"($self_ref) -> ApiRouter;
}

$test: "auth_argon2_rbac_and_totp_smoke" {
    $var: string hash <- PasswordHasher::hash_password(PasswordAlg::Argon2id, "correct-horse-battery")?;
    assert_true(PasswordHasher::verify_password("correct-horse-battery", hash));

    $var: RbacPolicy pol <- RbacPolicy::new();
    pol.grant_role_permission("editor", "update", "Article");
    pol.add_abac_row_rule("Article", |claims, owner| { claims.sub === owner || claims.roles.contains("admin") });
    $var: JwtClaims actor <- JwtClaims { sub: "u_42", roles: ["editor"], exp_unix: 9999999999u64, jti: None };
    assert_true(pol.authorize(&actor, "update", "Article", "u_42"));
    assert_false(pol.authorize(&actor, "update", "Article", "u_99"));
}
```

---

# 5. ZERO-DOWNTIME ONLINE SHADOW MIGRATION STATES & UNIFIED `$export` MANIFEST

```vetra
$struct: $state_mig_shadow_online_copy {
    string shadow_table_name;
    u64 rows_backfilled;
    u64 cdc_delta_lag_rows;
}

$struct: $state_mig_verified_locked {
    string latest_migration_id;
    string schema_checksum_sha256;
}

$export: {
    DbBackendKind, OnDeleteRule, DbPoolConfig,
    Model, ModelField, CharField, TextField, IntegerField, BigAutoField, DecimalField,
    BooleanField, DateTimeField, UUIDField, JSONField, ForeignKey, OneToOneField, ManyToManyField,
    Q, F, Value, When, Case, ExpressionWrapper, OuterRef, Subquery, Exists, Window, FuncExpr,
    Count, Sum, Avg, Min, Max,
    PageResult, QuerySet, ModelManager, DbRouter, DjangoOrmSignalBus, DbTransaction,
    MigrationStep, MigrationRunner,
    PasswordAlg, JwtAlg, PasswordHasher, JwtClaims, JwtCodec,
    OidcClient, RbacPolicy, TotpMfa, AdminModelConfig, AdminSite,
    orm_migration_fsm,
    $state_mig_clean, $state_mig_planning, $state_mig_applying,
    $state_mig_rolledback, $state_mig_shadow_online_copy, $state_mig_verified_locked
};
```

---

# 6. TYPED ERROR MODEL, WEBAUTHN PASSKEYS, SESSIONS & EDGE CASES (`$std::backend::orm`, `auth`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OrmAuthError` -> `@error_band("E10430..E10459")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10430..E10459")
$enum: OrmAuthError {
    ErrNoResultFound,           # QuerySet.get() matched 0 rows
    ErrMultipleObjectsReturned, # QuerySet.get() matched > 1 row
    ErrIntegrityViolation(string), # UNIQUE or FOREIGN KEY constraint failure
    ErrLockTimeout,             # Migration or SELECT FOR UPDATE exceeded lock_timeout_ms
    ErrUnsafeDropRejected,      # orm_migration_fsm blocked destructive drop
    ErrInvalidCredentials,      # PasswordHasher.verify_password failed
    ErrTokenExpired,            # JWT exp_unix < now
    ErrTokenSignatureInvalid,   # JWKS / HMAC / EdDSA signature mismatch
    ErrTotpCodeInvalid,
    ErrPasskeyChallengeFailed,
    ErrAccessDenied             # RbacPolicy.authorize() returned false
}

$struct: SessionConfig {
    string cookie_name <- "vtra_sid";
    u64 ttl_secs <- 86400u64;
    bool http_only <- true;
    bool secure <- true;
    bool rotate_on_privilege_change <- true;
}

$class: "SessionStore" {
    $fn:"create_session"(SessionConfig &cfg, string subject_id, $map<string, string> data) -> Result[string, OrmAuthError];
    $fn:"load_session"(string session_id) -> Result[Option<$map<string, string>>, OrmAuthError];
    $fn:"invalidate_session"(string session_id) -> Result[void, OrmAuthError];
}

$class: "WebAuthnPasskey" {
    $fn:"begin_registration"(string rp_id, string user_id, string user_name) -> Result[string, OrmAuthError];
    $fn:"finish_registration"(string challenge_json, string client_attestation_json) -> Result[$buf[u8], OrmAuthError];
    $fn:"verify_assertion"(string challenge_json, &$buf[u8] stored_pubkey, string assertion_json) -> Result[bool, OrmAuthError];
}

$fn:"orm_auth_error_message"(OrmAuthError err) -> string;
```

**Edge cases**:
- `QuerySet<M>.get()` returns `ErrNoResultFound` on 0 rows and `ErrMultipleObjectsReturned` on >= 2 rows (matching Django's `DoesNotExist` / `MultipleObjectsReturned`).
- `QuerySet<M>.paginate_keyset()` requires a deterministic unique tie-breaker column (typically `-id` or `created_at, id`) to avoid skipped or duplicated rows under concurrent inserts.
- `JwtCodec.verify_with_jwks()` rejects `alg: "none"` and enforces `aud` + `exp` + `nbf` validation with a configurable 30 s clock-skew tolerance.
- `PasswordHasher.verify_password` runs in constant time and transparently handles PHC-formatted `$argon2id$`, `$scrypt$`, and `$2b$` hashes.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `QuerySet<M>` | yes | yes (immutable builder value) | Owns AST predicate tree | `O(1)` builder chain; DB-bound on `fetch_all()` |
| `DbTransaction` | yes | no | Owns checked-out pool connection (`Drop` rolls back if uncommitted) | `O(1)` savepoint/commit |
| `PasswordHasher` | yes | yes | Stateless crypto wrapper | `O(m * t)` Argon2id memory-hard |
| `JwtCodec` | yes | yes (cached JWKS) | Owns JWKS key cache | `O(1)` EdDSA/ES256 verify |
| `RbacPolicy` | yes | yes (immutable post-setup) | Owns role-permission & ABAC maps | `O(1)` role check + `O(A)` ABAC rules |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| ORM + QuerySet | ODB / SQLite C | Django ORM / SQLAlchemy | Diesel / SeaORM | Hibernate / JPA / jOOQ | `$@Model`, `QuerySet<M>` |
| Migrations | custom SQL | Django `makemigrations` / Alembic | `sqlx migrate` / Refinery | Flyway / Liquibase | `MigrationRunner`, `orm_migration_fsm` |
| Auth / JWT / OIDC | `libargon2` + `libjwt` | `Django Auth` / `Authlib` | `argon2` + `jsonwebtoken` | Spring Security | `PasswordHasher`, `JwtCodec`, `OidcClient` |
| Auto-Admin | none | Django Admin | none | Spring Data REST / Admin | `$@AdminModel`, `AdminSite` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **N+1 Elimination**: Use `.select_related(["account"])` for single-valued `ForeignKey`/`OneToOneField` (`SQL LEFT JOIN`) and `.prefetch_related(["tags"])` for `ManyToManyField` / reverse FKs (2 queries using `WHERE id IN (...)`).
- **Connection Pooling**: `DbPoolConfig` routes `.using("replica")` / read-only `QuerySet`s to `read_replica_dsns` while pinning active `DbTransaction` blocks to `primary_dsn`.
- **SQLite WAL**: `DbBackendKind.SqliteWal` enables `PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA busy_timeout=5000;` automatically.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Run ORM and Auth tests against an in-memory `SqliteWal` (`":memory:"`) or ephemeral Postgres container wrapped in `DbTransaction.begin_atomic()` that rolls back at test teardown.
- Mandatory test matrix: (1) `get()` 0 rows & >1 row errors, (2) `select_related` / `prefetch_related` query-count assertions (`<= 2` queries), (3) `savepoint` + `rollback_to`, (4) `Argon2id` verify + expired JWT rejection + RBAC/ABAC denial, (5) `MigrationRunner` `unsafe_drop_detected` gate.

---

# 11. PRACTICAL EXAMPLE: TRANSACTIONAL SAVEPOINT + KEYSET PAGINATION

```vetra
at $env:$path::$default <- "std.backend.orm" get {
    "DbTransaction", "DbBackendKind", "QuerySet", "Q", "PageResult"
}

$fn:"transfer_and_list"(QuerySet<Invoice> qs, Option<string> cursor) -> Result[PageResult<Invoice>, string] {
    $var: DbTransaction tx <- DbTransaction::begin_atomic(DbBackendKind::Postgres)?;
    tx.savepoint("before_batch")?;
    $var: PageResult[Invoice] page <- qs
        .filter(Q::eq("status", "OPEN"))
        .order_by("-id")
        .paginate_keyset(cursor, 25u32)?;
    tx.commit()?;
    $ret Ok(page);
}
```

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { OrmAuthError };
    $struct: { SessionConfig };
    $obj: { SessionStore, WebAuthnPasskey };
    $fn: { orm_auth_error_message }
}
```
