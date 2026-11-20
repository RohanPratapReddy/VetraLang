# message_queue: interfaces

Facade `vpi.vtra`; import `$import: $nt::message_queue;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned buffers. Statuses `MQ_OK` 0 and the `ERR_MQ_*` codes of the library document; the export list of the facade names every function.
