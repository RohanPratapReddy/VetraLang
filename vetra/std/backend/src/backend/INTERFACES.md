# backend module: interfaces and conventions

Facade `../backend.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::backend;` (compile with `--root sb=<vetra>/std/backend/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bke_*`.

Functions (core): bke_status_valid bke_status_class bke_status_clamp bke_error_http_status bke_error_closes bke_cors_check bke_cors_max_age bke_fsm_next bke_littles_limit bke_shedding_next bke_acme_poll_ms 

Stubs (answer `ERR_BKE_NOT_IMPLEMENTED`): bke_http_server tls_config app_config listen serve shutdown di_resolve di_register middleware_apply cors_apply compress_apply acme_renew proxy_forward sendfile static_files http_request_parse http_response_write load_config error_message error_to_problem 
