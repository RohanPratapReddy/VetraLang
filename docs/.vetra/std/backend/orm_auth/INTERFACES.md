# backend_orm_auth module: interfaces and conventions

Facade `../orm_auth.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::orm_auth;` (compile with `--root sb=<vetra>/std/backend`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `boa_*`.

Functions (core): boa_eq boa_lookup_id boa_lookup_check boa_in_chunks boa_hotp_truncate boa_totp_counter boa_totp_step_ok boa_password_policy boa_perm_match boa_refresh_check boa_jwt_time_check 

Stubs (answer `ERR_BOA_NOT_IMPLEMENTED`): boa_model_save model_delete queryset_filter queryset_get queryset_all transaction_atomic router_db signal_connect migration_steps migration_apply migration_lock password_hash password_verify jwt_sign jwt_verify jwks_fetch oauth_authorize oidc_exchange session_create csrf_token totp_verify passkey_register passkey_assert policy_evaluate admin_register throttle_check 

## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<vetra>/std/core`). Functions `backend_orm_auth_container_<record>_encode(lim, fields.., scratch, dst, start, &end)` and `_decode(lim, buf, start, outs.., &end)` (text and byte fields come back as an output slice and a length), plus `backend_orm_auth_container_schema_put` and `backend_orm_auth_container_schema_check`. Status is the container status, 0 on success.
