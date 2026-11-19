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

## Directory packages (`package`)

Model of the `vpi.vtra` facade at run time (modules-and-package-manager.md section 10, vre/3 section 7). The VRE reads no `vpi.vtra` source; the part works over explicit text facts.

* Lookup: `vre_vpi_resolve(entries, name, &VreVpiFacade)` over a directory listing (one relative path per line). Order and errors: `<name>.vtra` alone is the file module (kind 1); `<name>/vpi.vtra` alone is the package (2); `<name>/mod.vtra`, then `<name>/index.vtra` alone are legacy facades with one warning (3, 4; `WARN_PKG_VPI_LEGACY_FACADE`); file plus `vpi.vtra`, or `vpi.vtra` plus `mod`/`index`: `VRE_VPI_E_AMBIGUOUS` (`ERR_PKG_VPI_FACADE_AMBIGUOUS`); file plus legacy facade: `VRE_VPI_E_LEGACY_AMBIGUOUS` (`ERR_PKG_018`); a folder with other entries and no facade: `VRE_VPI_E_NOT_A_PACKAGE`; nothing: `VRE_E_MODULE_NOT_FOUND`; the name `pk`: `VRE_VPI_E_RESERVED`.
* Interface record: `VreVpiInterface` (modules text in `$module` order, `name` or `name|vis`; export list; init flag; child count) from `vre_vpi_iface_parse` (duplicate and reserved children rejected, at most `VRE_VPI_MAX_CHILDREN`). `vre_vpi_child_index`, `vre_vpi_child_addressable` (only a plain `pub` child namespace is addressable), `vre_vpi_exports` (the facade list only).
* Init entry order: `vre_vpi_init_order(&iface, edges, order)` writes the declaration index of each child in initialisation order (dependencies first, ties by `$module` order; a sibling cycle is `VRE_VPI_E_CYCLE`, the id `ERR_MOD_003`); `vre_vpi_entry_count`/`vre_vpi_entry_kind` give the whole sequence: imports, declaration node, children, optional `$pkg_init`.
* Status ids 64 to 70 are local; the registry ordinals of the `ERR_PKG_VPI_*` family are pending. Test: `tests/platform/vre/package_resolution` (27 checks).
