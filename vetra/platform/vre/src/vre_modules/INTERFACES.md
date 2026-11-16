# vre_modules: interfaces and conventions

Facade `../vre_modules.vtra`, parts in this folder. Import `$import: $vr::vre_modules;`. Level `$lang: 2;`.

## Names

`table`: `vre_mod_field(row, field)`, `vre_mod_index(stem)` (-1 when absent), `vre_layer_rank`, `vre_mod_unresolved` (dependencies naming no row), `vre_mod_layer_violations`.
`resolve`: `VreResolved` (rank, warnings, hash_mismatch, hash), `vre_resolve(name, roots, lock, strict, profile, &out)`. Roots text: `rank|label|name@hash,name@hash` per line (1 container, 3 lock root, 4 module path, 5 package root, 6 foreign bridge). Lock text: `name=hash`. A std name is `$std::<stem>`.
`versions`: `VreImageNeeds`, `vre_runtime_compat` (first failing rule 1 to 5), `vre_compat_exit` (65 or 67), `vre_select_runtime` (highest of the same major, optional minimum), `vre_bump_part`.

## Rules

* A std name lands at rank 2 only if the stem is in the profile; a miss is final (`VRE_E_MODULE_NOT_FOUND`), the search never continues for std.
* A name in the lock is taken only from ranks 1, 3, 5 and only with the locked hash; a rank 4 copy is ignored with a warning (a failure under strict). A mismatching hash is counted in `hash_mismatch`.
* Ranks are tried in the order 1, 3, 4, 5, 6; inside a rank the first matching entry wins.
