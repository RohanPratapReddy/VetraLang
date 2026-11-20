# generics_templates module: interfaces and conventions

Facade `../generics_templates.vtra`; import `$import: $sc::generics_templates;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (GenericsError 3800 .. 3819, `GEN_E_*`, compile time diagnostics), `limits` (recursion depth, default parameter order, pack arity, const parameter kind checks).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.
`option` (level 8): `Option[T]`, `Result[T, E]`, `option_is_some/unwrap_or/map/filter`, `result_is_ok/unwrap_or/map/and_then` (map and and_then answer through `&Result`), `FixedVec[T, N]`, `fixedvec_push`. Returning a fresh generic enum from a match needs an arm per path (no uninitialised enum locals).
