# STANDARD DJANGO-CLASS ORM, MIGRATIONS, AUTH & AUTO-ADMIN LIBRARY ($std::backend::orm, auth, admin)

- **NOTE**: This specification defines **`$std::backend::orm`**, **`$std::backend::auth`**, and **`$std::backend::admin`** (member modules of the [`std-backend`](std-backend-library.md) package, registered in **`$default`**).
- **NOTE**: Delivers Django-style batteries-included data & security tooling: declarative `$@Model` schemas, async composable `QuerySet<M>` (`select_related`, `prefetch_related`, `annotate`, `F`, `Q`, keyset/offset pagination, `SAVEPOINT` transactions, read-replica routing) across PostgreSQL, MySQL, and SQLite ([`$std::$file::binaryfmt`](std-file-sqlite-hdf5-binary-library.md)), AST `makemigrations` + lock-safe `MigrationRunner`, `Argon2id`/`scrypt`/`JWT`/`JWKS`/`OAuth2`+`OIDC` PKCE/Passkeys/Sessions/TOTP/**RBAC + Row-Level ABAC** (backed by [`$std::crypto::kdf`](std-crypto-hash-kdf-library.md) & [`$std::crypto::ecc`](std-crypto-dh-ecc-library.md)), and `$@AdminModel` auto-generated CRUD admin endpoints + immutable Audit Logs.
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

# Boolean predicate tree (Django Q-objects) & column expression (Django F-objects)
$class: "Q" {
    $fn:"eq"(string field, string val) -> Q;
    $fn:"gt"(string field, i64 val) -> Q;
    $fn:"icontains"(string field, string substr) -> Q;
    $fn:"is_null"(string field) -> Q;
    $fn:"not"($self) -> Q;
}

$class: "F" {
    $fn:"col"(string field_name) -> F;
    $fn:"add"($self, i64 delta) -> F;
}

$struct: PageResult<M> {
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
    $fn:"annotate"($self, string alias, string agg_expr) -> QuerySet<M>;
    $fn:"limit"($self, u64 count) -> QuerySet<M>;
    $fn:"paginate_keyset"($self, Option<string> cursor, u32 page_size) -> Result<PageResult<M>, string>;
    $fn:"fetch_all"($self) -> Result<$list<M>, string>;
    $fn:"update_f"($self, string field, F expr) -> Result<u64, string>;
}

$class: "DbTransaction" {
    $fn:"begin_atomic"(DbBackendKind kind) -> Result<DbTransaction, string>;
    $fn:"savepoint"(&mut $self, string name) -> Result<void, string>;
    $fn:"rollback_to"(&mut $self, string name) -> Result<void, string>;
    $fn:"commit"($self) -> Result<void, string>;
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
    $fn:"makemigrations"(string models_dir, string out_migrations_dir) -> Result<$list<MigrationStep>, $list<Diagnostic>>;
    $fn:"migrate_up"(string migrations_dir, u64 lock_timeout_ms) -> Result<u32, string>;
    $fn:"rollback_to"(string target_migration_id) -> Result<void, string>;
}
```

---

# 3. AUTHENTICATION, SESSIONS, OIDC, PASSKEYS & RBAC/ABAC (`$std::backend::auth`)

```vetra
$enum: PasswordAlg { Argon2id, Scrypt, Bcrypt }
$enum: JwtAlg      { EdDSA, ES256, RS256, HS256 }

$class: "PasswordHasher" {
    $fn:"hash_password"(PasswordAlg alg, string raw_password) -> Result<string, string>; # PHC encoded string
    $fn:"verify_password"(string raw_password, string phc_hash) -> bool;                  # Constant-time verify
}

$struct: JwtClaims {
    string sub;
    $list<string> roles;
    u64 exp_unix;
    Option<string> jti;
}

$class: "JwtCodec" {
    $fn:"sign"(JwtAlg alg, &JwtClaims claims, string private_key_pem) -> Result<string, string>;
    $fn:"verify_with_jwks"(string token, string jwks_url_or_json, string audience) -> Result<JwtClaims, string>;
}

$class: "OidcClient" {
    $fn:"build_pkce_auth_url"(string issuer, string client_id, string redirect_uri, $list<string> scopes) -> (string, string); # (url, code_verifier)
    $fn:"exchange_code_pkce"(string code, string code_verifier) -> Result<JwtClaims, string>;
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
    DbBackendKind, OnDeleteRule, DbPoolConfig, Q, F, PageResult,
    QuerySet, DbTransaction, MigrationStep, MigrationRunner,
    PasswordAlg, JwtAlg, PasswordHasher, JwtClaims, JwtCodec,
    OidcClient, RbacPolicy, TotpMfa, AdminModelConfig, AdminSite,
    orm_migration_fsm,
    $state_mig_clean, $state_mig_planning, $state_mig_applying,
    $state_mig_rolledback, $state_mig_shadow_online_copy, $state_mig_verified_locked
};
```
