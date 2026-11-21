# object_store: interfaces

Facade `vpi.vtra`; import `$import: $fl::object_store;` (compile with `--root fl=<vetra>/std/file`). Level 1, no allocation; caller owned buffers. Statuses `OBJ_OK` 0 and the `ERR_OBJ_*` codes of the library document; the export list of the facade names every function.

Value container (part `object_store_container`): obj_image_to_container obj_image_from_container obj_reference_to_container obj_reference_from_container
