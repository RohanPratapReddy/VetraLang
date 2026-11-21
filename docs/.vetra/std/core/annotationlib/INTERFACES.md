# annotationlib: interfaces

Facade `vpi.vtra`; import `$import: $sc::annotationlib;`. Statuses: 0 ok, positive kinds `ANNOTATIONLIB_ERR_SYNTAX` 1, `_UNDEFINED` 2 (the name is in `AnnArena.name_off/name_len`), `_FULL` 3, `_FORMAT` 4, `_BUFFER_SHORT` 5, `_NOT_FOUND` 6, `_NESTING` 7.

Parts: `errors`, `expr` (`AnnArena`, `ann_arena_init`, `ann_parse`, node kinds `ANN_NAME` .. `ANN_FORWARD`), `render` (`ann_render`, `ann_text_of`), `namespace` (`AnnNamespace`, `ann_ns_init/add`, `ann_lookup`), `evaluate` (`ann_evaluate`, `ann_format_valid`, the `ANN_FORMAT_*` constants), `forward_ref` (`ForwardRef`, `ann_forward_*`), `annotations` (`AnnotationSet`, `AnnTable`, `ann_set_init/add`, `ann_get_annotations`, `ann_annotations_to_string`, `ann_type_repr`, `ann_entry_name`). Contracts are in the header comment of each file.
