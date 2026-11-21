# backend_api module: interfaces and conventions

Facade `../api.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::api;` (compile with `--root sb=<vetra>/std/backend`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bapi_*`.

Functions (core): bapi_error_http_status bapi_grpc_to_http bapi_segment_kind bapi_route_match bapi_webhook_skew_ok 

Stubs (answer `ERR_BAPI_NOT_IMPLEMENTED`): bapi_route_get route_post route_register router_dispatch background_add extract_path extract_query extract_json schema_validate problem_details openapi_build openapi_serve negotiate_accept conditional_get idempotency_check paginate_cursor version_resolve graphql_execute dataloader_load grpc_serve grpc_reflect ws_hub_join sse_stream webhook_sign webhook_verify 

## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<vetra>/std/core`). Functions `backend_api_container_<record>_encode(lim, fields.., scratch, dst, start, &end)` and `_decode(lim, buf, start, outs.., &end)` (text and byte fields come back as an output slice and a length), plus `backend_api_container_schema_put` and `backend_api_container_schema_check`. Status is the container status, 0 on success.
