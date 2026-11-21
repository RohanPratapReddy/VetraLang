# web_platform: interfaces

## abort signals (parts `abort_signals`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `ABORT_OK` 0 and the `ERR_ABORT_*` codes of the library document. Part `signals` holds every function listed in the facade export list.

## event streams (parts `event_streams`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `SSE_OK` 0 and the `ERR_SSE_*` codes of the library document. Part `sse` holds every function listed in the facade export list.

## browser storage (parts `browser_storage`)

Facade `vpi.vtra`; import `$import: $nt::web_platform;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned tables and buffers. Statuses `WSTORE_OK` 0 and the `ERR_WSTORE_*` codes of the library document. Part `storage` holds every function listed in the facade export list.

## Container adapters (part `container`)

Names `web_platform_container_<record>_encode` and `web_platform_container_<record>_decode` for sse_event, storage_item; helpers `web_platform_container_schema_put` and `web_platform_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
