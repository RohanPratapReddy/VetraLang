# future_typing_annotations module: interfaces and conventions

Facade `../future_typing_annotations.vtra`; import `$import: $sc::future_typing_annotations;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (TypingError 14040 .. 14049, `TYPE_E_*`), `gates` (feature gate registry, enable mask, AnnotationFormat conversion, SemVer precedence).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.
`typing` (level 8): `NewType[T]`, `Annotated[T]`, `FinalCell[T]`, `typing_new_type`, `typing_annotated`, `typing_final_set` (14044 on reassignment), `typing_guard`, `typing_call1`.
