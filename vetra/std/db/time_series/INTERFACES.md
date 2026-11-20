# time_series: interfaces

Facade `vpi.vtra`; import `$import: $db::time_series;` (compile with `--root db=<vetra>/std/db`). Level 1, no allocation; caller owned buffers. Statuses `TSDB_OK` 0 and the `ERR_TSDB_*` codes of the library document; the export list of the facade names every function.
