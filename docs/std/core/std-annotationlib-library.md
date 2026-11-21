# ANNOTATION INTROSPECTION LIBRARY (::annotationlib)

- **NOTE**: Covers Python `annotationlib` (public constants, functions, classes only): `Format`, `ForwardRef`, `call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace`, `get_annotations`, `annotations_to_string`, `type_repr`. The module is built over type expressions kept as text.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/annotationlib.py` (PEP 649/749 deferred annotations: `__annotate__(format)` called with VALUE, FORWARDREF or STRING; a fake globals/closure environment turns undefined names into `ForwardRef` objects).

## 1. Purpose and decision
Vetra annotations are compile time typed metadata, not runtime dictionaries evaluated lazily, so there is nothing to defer. The module works on the text form of an annotation (what a module that stores its annotations as strings keeps): it parses the type expression, evaluates it against a namespace in the three value formats and prints it; the values are expression trees (`ANN_TYPE`, `ANN_FORWARD` nodes), not type objects.

## 2. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `annotationlib.Format` (VALUE, VALUE_WITH_FAKE_GLOBALS, FORWARDREF, STRING) | `ANN_FORMAT_VALUE` 1, `ANN_FORMAT_VALUE_WITH_FAKE_GLOBALS` 2, `ANN_FORMAT_FORWARDREF` 3, `ANN_FORMAT_STRING` 4 | built |
| `annotationlib.ForwardRef` | `ForwardRef`, `ann_forward_new`, `ann_forward_repr` | built |
| `annotationlib.get_annotations(obj, format)` | `ann_get_annotations(&AnnotationSet, &AnnArena, &AnnNamespace, format, &AnnTable)` | built |
| `annotationlib.annotations_to_string` | `ann_annotations_to_string` | built |
| `annotationlib.type_repr` | `ann_type_repr` | built |
| `annotationlib.call_annotate_function`, `call_evaluate_function`, `get_annotate_from_class_namespace` | none: interpreter mechanisms | out of scope |

## 3. Error band
`ANNOTATIONLIB_ERR_*` 1 to 7, local values (docs/.vetra/std/core/annotationlib/INTERFACES.md).

## 4. Reverse engineered design in Vetra code format
```vetra
$enum: "AnnotationFormat" { Value, ForwardRef, String }
$fn:"type_annotations"(&TypeInfo t, AnnotationFormat f) -> Result[$list[Annotation], LangError];
```

## 5. Edge cases, platform and security notes
Pure metadata: no code execution, so no evaluation hazards. Platform independent.

## 6. Test plan
`vetra/tests/stdlib/core/annotationlib`: 40 type expressions in the three formats against the reference library, ForwardRef, annotation sets, malformed text and limits.
