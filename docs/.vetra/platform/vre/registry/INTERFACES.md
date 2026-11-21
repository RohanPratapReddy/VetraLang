# vre_registry: interfaces and conventions

Facade `vpi.vtra`, parts in this folder, file `err.vrg` (the registry binary). Import `$import: $vr::registry;`. Level `$lang: 2;`. Format: `docs/platform/vre/10-error-registry-vrg-format.md`.

## Names

`model`: `VRG_*` layout constants and row field ids `VRG_F_*`, `vrg_get/put` (big endian), `vrg_row_get/set`, `vrg_name_pack/unpack` (six bit names), `vrg_fnv`, `vrg_row_seal/sum_ok`, `vrg_out_*` text buffer, status values `VRG_E_*`.
`writer`: `vrg_build(seed, out, &len)`. `reader`: `vrg_check_shape`, `vrg_count`, `vrg_row_pos`, `vrg_find_code`, `vrg_find_name`, `vrg_row_name`, `vrg_module_path`, `vrg_band_label`, `vrg_prefix_two/four/eight`.
`verifier`: `vrg_verify`, `vrg_verify_at`. `dump`: `vrg_dump`, `vrg_doctable`.
Command line: `tools/registry_tool.vtra` (`build`, `verify`, `dump`, `doctable`, `code`, `name`). Scripts: `tools/extract_errors.sh`, `tools/assign_errors.awk`, `tools/build_registry.sh`, `tools/error_registry_check.sh`.

## Rules

Regenerate with `sh tools/build_registry.sh -w` after any change of an error constant or of the master band table; check with `sh tools/error_registry_check.sh`. `err.vrg` is committed.
