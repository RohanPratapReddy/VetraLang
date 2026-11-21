# message_queue: interfaces

Facade `vpi.vtra`; import `$import: $nt::message_queue;` (compile with `--root nt=<vetra>/std/net`). Level 1, no allocation; caller owned buffers. Statuses `MQ_OK` 0 and the `ERR_MQ_*` codes of the library document; the export list of the facade names every function.

## Container adapters (part `container`)

Names `message_queue_container_<record>_encode` and `message_queue_container_<record>_decode` for message; helpers `message_queue_container_schema_put` and `message_queue_container_schema_check`. Encode takes the profile `&ValueLimits`, the fields, a scratch body buffer, the destination, the start bit and `&end`; decode takes the profile, the buffer, the start bit, one out per field (byte and text fields give a slice and `<field>_len`) and `&end`. Statuses are `ERR_VALUE_CONTAINER_*`. Imports are the submodules `$sc::value_container::base::errors`, `::limits`, `::record` (compile with `--root sc=<std/core>`; the tests also need `--root cr=<std/crypto>`).
