# web_platform: interfaces

## abort signals (parts `abort_signals`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `ABORT_OK` 0 and the `ERR_ABORT_*` codes of the library document. Part `signals` holds every function listed in the facade export list.

## event streams (parts `event_streams`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `SSE_OK` 0 and the `ERR_SSE_*` codes of the library document. Part `sse` holds every function listed in the facade export list.

## browser storage (parts `browser_storage`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `WSTORE_OK` 0 and the `ERR_WSTORE_*` codes of the library document. Part `storage` holds every function listed in the facade export list.
