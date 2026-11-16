# concepts_traits module: interfaces and conventions

Facade `../concepts_traits.vtra`; import `$import: $sc::concepts_traits;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (RttiError 13377 .. 13378, `RTTI_E_*`), `scalars` (trait queries over the scalar type table TT_*: categories, size, align, make_signed, lossless conversion).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.
