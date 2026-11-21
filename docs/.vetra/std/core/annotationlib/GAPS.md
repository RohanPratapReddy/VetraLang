# annotationlib: status

Annotations are kept as the text of a type expression (what a `from __future__ import annotations` module stores, and what the string form of a Vetra annotation is). The module parses, evaluates and prints them; it is built and tested against the reference library (CPython `annotationlib`, 40 expressions in the three formats).

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `Format` | class | built | `ANN_FORMAT_VALUE` 1, `ANN_FORMAT_VALUE_WITH_FAKE_GLOBALS` 2, `ANN_FORMAT_FORWARDREF` 3, `ANN_FORMAT_STRING` 4, `ann_format_valid` |
| `ForwardRef` | class | built | `ForwardRef`, `ann_forward_new/arg/repr/equal/hash/evaluate` |
| `get_annotations` | function | built | `ann_get_annotations(AnnotationSet, ...)` for the three formats |
| `annotations_to_string` | function | built | `ann_annotations_to_string` |
| `type_repr` | function | built | `ann_type_repr`, `ann_text_of` |
| `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace` | function | out-of-scope | they execute compiled `__annotate__` code objects with a fake environment: an interpreter mechanism (Vetra annotations are compile time metadata, no code object exists to call) |

Not built, with the reason: annotation values are tree nodes (`ANN_TYPE` carries the qualified name), not type objects; a runtime type value needs the language feature "type values at run time" (recorded in docs/std/language-feature-requests.md). Where the reference prints an internal placeholder name inside a ForwardRef over an unknown base (`ForwardRef('Undefined[__annotationlib_name_1__]')`), the source text is kept. Limits: 512 nodes and 8192 text bytes per arena, 64 names per namespace, 32 entries per annotation set, nesting 32, dotted names up to 255 bytes.
