# backend_orm_auth module: interfaces and conventions

Facade `vetra/std/backend/orm_auth/vpi.vtra`; parts `errors`, `core`, `container` and the sub-modules `data` (models, querysets, transactions, migrations, routing, signals), `token` (base64url, JSON scanner, JWT, JWKS) and `auth` (passwords, sessions, CSRF, throttle, TOTP, OAuth2/OIDC, passkeys, RBAC). Import `$import: $sb::orm_auth;` and the sub-modules by path (compile with `--root sb=<vetra>/std/backend`, `cr=<vetra>/std/crypto`, `sd=<vetra>/std/db`). Nothing allocates and nothing touches a network or database: SQL text is produced for the caller to run; random bytes and the clock are arguments. The header comment of each file lists every signature and rule.

| Part | Functions |
| :--- | :--- |
| data/model | boa_model_save boa_model_delete boa_queryset_filter boa_queryset_get boa_queryset_all boa_queryset_one |
| data/txn | boa_atomic_enter boa_atomic_exit boa_atomic_depth boa_retry_ok (boa_transaction_atomic of the doc) |
| data/migration | boa_migration_steps boa_migration_apply boa_migration_checksum boa_migration_verify boa_migration_lock boa_migration_unlock |
| data/routing | boa_router_db boa_signal_connect boa_signal_dispatch boa_signal_disconnect |
| token/jwt | boa_jwt_sign boa_jwt_verify boa_jwt_claims_check |
| token/jwks | boa_jwks_request boa_jwks_response_body boa_jwks_find (boa_jwks_fetch of the doc: the caller sends the request) |
| auth/password | boa_password_hash boa_password_hash_random boa_password_verify |
| auth/session | boa_session_create boa_session_touch boa_session_cookie boa_session_open boa_csrf_token boa_csrf_verify boa_throttle_init boa_throttle_check |
| auth/otp | boa_totp_verify boa_recovery_code_new boa_recovery_code_hash boa_recovery_code_check |
| auth/oauth | boa_oauth_init boa_pkce_challenge boa_oauth_authorize boa_oauth_callback boa_oauth_token_request boa_oidc_exchange |
| auth/passkey | boa_passkey_register boa_passkey_assert |
| auth/access | boa_policy_evaluate boa_admin_register boa_admin_check |

The former fixed-status entries are real functions; ERR_BOA_NOT_IMPLEMENTED is removed.
