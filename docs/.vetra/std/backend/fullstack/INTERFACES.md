# backend_fullstack module: interfaces and conventions

Facade `vetra/std/backend/fullstack/vpi.vtra`; parts `errors`, `core`, `bytes` and the sub-modules `router` and `server` (each with its own `vpi.vtra`). Import `$import: $sb::fullstack;` for the error constants and `$import: $sb::fullstack::router;` / `$import: $sb::fullstack::server;` for the functions (compile with `--root sb=<vetra>/std/backend`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. A status is an `int64` (0 success, else a band code from `errors.vtra`); records of the doc become `$struct` values, classes become functions `bfs_*`. The header comment of each file lists every signature and its rules.

| Part | Functions |
| :--- | :--- |
| core | bfs_segment_kind bfs_segment_routable bfs_segment_priority bfs_isr_next bfs_serves_stale |
| router/routes | bfs_route_init bfs_route_add bfs_router_resolve bfs_param_get |
| router/handler | bfs_methods_init bfs_method_register bfs_route_handler bfs_allow_text |
| router/pages | bfs_pages_compat |
| server/head | bfs_metadata_build bfs_i18n_negotiate |
| server/flight | bfs_rsc_flight_encode bfs_holes_init bfs_hole_add bfs_suspense_resolve bfs_ssr_stream |
| server/action | bfs_action_id bfs_action_id_verify bfs_csrf_check bfs_actions_init bfs_action_register bfs_server_action_call |
| server/cache | bfs_cache_init bfs_cache_set bfs_cache_get bfs_revalidate_tag bfs_revalidate_path |
| server/edge | bfs_mw_match bfs_middleware_run bfs_asset_optimize bfs_image_cache_control bfs_static_export |

No function answers a fixed "not implemented" status any more; the former entry ERR_BFS_NOT_IMPLEMENTED is removed.
