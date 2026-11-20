# vector_index: interfaces

Facade `vpi.vtra`; import `$import: $db::vector_index;` (compile with `--root db=<vetra>/std/db`). Level 1, no allocation; caller owned buffers. Statuses `VEC_OK` 0 and the `ERR_VEC_*` codes of the library document; the export list of the facade names every function.

## Value container mapping

* `vec_index_to_container` / `vec_index_from_container` (`vector_index_container` part): a `FlatIndex` as one record (schema text, dim and count uint, id run, rank two tensor count x dim of signed 64 bit elements, big endian payload); decoding needs an index of the same dimension.

The container is the storage value format only; the in memory values keep their types. Float data would be passed as bit patterns (the container refuses non canonical NaN).
