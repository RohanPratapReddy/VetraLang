# hooks module: interfaces and conventions

Facade `../hooks.vtra`; import `$import: $sc::hooks;`. Level 1. The document needs generics, traits, closures or async (compiler gates not built), so this module holds the error band and the pure models listed below. Parts: `errors` (HooksError 14460 .. 14475, `HOOK_E_*`).
Statuses: int64, 0 success, positive registered code, -38 (ENOSYS) for the stubs.
