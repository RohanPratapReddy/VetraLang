# backend_fullstack module: interfaces and conventions

Facade `../backend_fullstack.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::backend_fullstack;` (compile with `--root sb=<vetra>/std/backend/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bfs_*`.

Functions (core): bfs_segment_kind bfs_segment_routable bfs_segment_priority bfs_isr_next bfs_serves_stale 

Stubs (answer `ERR_BFS_NOT_IMPLEMENTED`): bfs_router_resolve route_handler metadata_build i18n_negotiate rsc_flight_encode suspense_resolve server_action_call action_id_verify csrf_check cache_get cache_set revalidate_tag revalidate_path middleware_run asset_optimize pages_compat ssr_stream static_export 
