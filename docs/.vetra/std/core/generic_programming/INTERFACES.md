# generic_programming module: interfaces and conventions

Facade `vpi.vtra`; import `$import: $sc::generic_programming;`. Level 1 error and model parts, level 8 generic parts. The documents need generics, traits, closures or async (compiler gates not built), so this module holds the error bands and the pure models listed below.
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.

Parts of the trait side (former `concepts_traits`): `concept_errors` (RttiError 13377 .. 13378, `RTTI_E_*`); `concept_scalars` (trait queries over the scalar type table TT_*: categories, size, align, make_signed, lossless conversion); `concept_traits` (level 8): `$trait` Eq, Ord, Default, Numeric; `concept_max[T: Ord]`, `concept_min`, `concept_contains[T: Eq]`, `concept_sum[T: Numeric]`, `concept_dot`.

Parts of the generics side (former `generics_templates`): `generic_errors` (GenericsError 3800 .. 3819, `GEN_E_*`, compile time diagnostics); `generic_limits` (recursion depth, default parameter order, pack arity, const parameter kind checks); `generic_option` (level 8): `Option[T]`, `Result[T, E]`, `option_is_some/unwrap_or/map/filter`, `result_is_ok/unwrap_or/map/and_then` (map and and_then answer through `&Result`), `FixedVec[T, N]`, `fixedvec_push`. Returning a fresh generic enum from a match needs an arm per path (no uninitialised enum locals).
