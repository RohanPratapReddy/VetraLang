# time_series: interfaces

Facade `vpi.vtra`; import `$import: $db::time_series;` (compile with `--root db=<vetra>/std/db`). Level 1, no allocation; caller owned buffers. Statuses `TSDB_OK` 0 and the `ERR_TSDB_*` codes of the library document; the export list of the facade names every function.

## Value container mapping

* `tsdb_series_to_container` / `tsdb_series_from_container` (`time_series_container` part): a series (name text, step and origin int, count uint, times as a signed 64 bit run, values as a signed 64 bit run) as one record; decoding rechecks time order.

The container is the storage value format only; the in memory values keep their types. Float data would be passed as bit patterns (the container refuses non canonical NaN).
