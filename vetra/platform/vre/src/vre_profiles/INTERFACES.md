# vre_profiles: interfaces and conventions

Facade `../vre_profiles.vtra`, parts in this folder. Import `$import: $vr::vre_profiles;`. Level `$lang: 2;`.

## Names

`membership`: `VRE_PROFILE_*` (full 0, server 1, container 2, slim 3, embedded 4), `vre_profile_id`, `vre_profile_name`, `vre_profile_set(profile, &flags)` (a set is 256 flags indexed by the row of the shipped table), `vre_set_count`, `vre_set_clear`, `vre_set_add_list`, `vre_set_remove_list`, `vre_mod_listed`, `vre_profile_matrix_diff` (computed set against the matrix column).
`closure`: `vre_closure(&flags)` (in place, returns the count), `vre_profile_open_edges` (the closure rule: zero), `vre_check_profile(imports, &profile, &missing)`, `vre_boot_set` (eager members), `vre_manifest_check(manifest, &flags)`.

## Rules

* Profiles are computed from their definitions (full = listed modules; embedded = listed core layer modules plus six; slim = embedded plus twenty; server = full minus sixteen; container = server minus three) and checked against the matrix columns of the table: 129, 113, 110, 38, 18.
* Every profile is dependency closed; the boot set of a profile is its eager members.
