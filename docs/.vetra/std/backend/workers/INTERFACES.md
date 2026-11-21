# backend_workers module: interfaces and conventions

Facade `../workers.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sb::workers;` (compile with `--root sb=<vetra>/std/backend`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `bwk_*`.

Functions (core): bwk_backoff_ms bwk_retry_decision bwk_cron_term bwk_cron_field bwk_bucket_take 

Stubs (answer `ERR_BWK_NOT_IMPLEMENTED`): bwk_queue_enqueue queue_ack queue_nack dlq_replay canvas_chain canvas_group canvas_chord pool_start pool_stop workflow_start workflow_signal workflow_replay timer_sleep cron_register cron_next lock_acquire lock_release outbox_append outbox_relay inbox_dedupe cache_get cache_singleflight cache_invalidate_tag search_index search_query mail_render mail_send test_client otel_span metrics_scrape probe_ready 
Part `canvas_search` needs `$lang: 8` (closures, floats); units that import the package build at level nine (tests/stdlib/backend/build_unit.sh).

## Container adapters (part `container`)

Imports `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<vetra>/std/core`). Functions `backend_workers_container_<record>_encode(lim, fields.., scratch, dst, start, &end)` and `_decode(lim, buf, start, outs.., &end)` (text and byte fields come back as an output slice and a length), plus `backend_workers_container_schema_put` and `backend_workers_container_schema_check`. Status is the container status, 0 on success.
