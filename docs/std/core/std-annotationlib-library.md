# ANNOTATION INTROSPECTION LIBRARY (::annotationlib)

- **NOTE**: Covers Python `annotationlib` (public constants, functions, classes only): `Format`, `ForwardRef`, `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace`, `get_annotations`, `annotations_to_string`, `type_repr`. Decision document: the module is built as a registered not-implemented stub with the mapping below fixed.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/annotationlib.py` (PEP 649/749 deferred annotations: `__annotate__(format)` called with VALUE, FORWARDREF or STRING; a fake globals/closure environment turns undefined names into `ForwardRef` objects).

## 1. Purpose and decision
Vetra annotations are compile time typed metadata, not runtime dictionaries evaluated lazily, so there is nothing to defer. The module is a decision stub: the names are fixed and map to compiler metadata queries (`std-lang-services-library.md`) once those exist.

## 2. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `Format` (VALUE, VALUE_WITH_FAKE_GLOBALS, FORWARDREF, STRING) | `AnnotationFormat` enum | stub |
| `ForwardRef` | `TypeRef` of the lang services library | stub |
| `get_annotations(obj, format)` | `type_annotations(&TypeInfo) -> $list[Annotation]` | stub |
| `annotations_to_string`, `type_repr` | `annotation_to_str` | stub |
| `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace` | none: interpreter mechanisms | out of scope |

## 3. Error band
`ERR_ANNOTATIONLIB_NOT_IMPLEMENTED` 1 (registry assigns). Probe: `annotationlib_unavailable()`.

## 4. Reverse engineered design in Vetra code format
```vetra
$enum: "AnnotationFormat" { Value, ForwardRef, String }
$fn:"type_annotations"(&TypeInfo t, AnnotationFormat f) -> Result[$list[Annotation], LangError];
```

## 5. Edge cases, platform and security notes
Pure metadata: no code execution, so no evaluation hazards. Platform independent.

## 6. Test plan
`tests/stdlib/misc_modules/decision_stubs` asserts the registered status; the real tests arrive with the implementation (with the lang services metadata).
