# vre_layout: interfaces and conventions

Facade `../vre_layout.vtra`, parts in this folder. Import `$import: $vr::vre_layout;` (compile with `--root vr=<vetra>/platform/vre/src`). Level `$lang: 2;`. Pure logic over explicit text: no file, environment or process access.

## Names

`status`: `VRE_OK` and `VRE_E_*` status ids (local ids; the registry names they stand for are in the comments of the launcher exit table), `vre_exit_of(status)` (launcher exit code), `vre_exit_pick` (smallest class wins, 5 and 6 always win), `vre_exit_signal`.
`text`: `vre_line`, `vre_field`, `vre_count_fields`, `vre_list_has`, `vre_u64`, `vre_kv`, `vre_kv_has` (flat `key=value` text, last line wins, comment lines start with a hash), `VreVer`, `vre_ver_parse`, `vre_ver_cmp`.
`release`: `VreRelease`, `vre_release_parse` (the ten required keys, versions, `ISA_REV >= 1`, hex `PROFILE_MASK`, known profile and families), `vre_family_known`, `vre_profile_name_known`.
`dirs`: directory table (`vre_dir_row`), `vre_path_class` (immutable, config, state), `vre_layout_missing` (required files of a tree), `vre_home_rank` (runtime home discovery order from validity bits).
`shipped`: GENERATED (`tests/platform/vre/gen_shipped.sh`): `vre_shipped_count`, `vre_shipped_row` with `stem|family|layer|loading|native|capabilities|dependencies|mask`.

## Rules

* A text is a `str`; lines end at a line feed; fields are cut at a separator byte. Nothing is allocated; outputs are slices of the input or caller buffers.
* `runtime.yml` is used in a flat dotted `key=value` subset (`runtime.version=`, `modules.<stem>.family=` ...); the manifest check is `vre_manifest_check` of `vre_profiles`.
* The shipped data module is regenerated, never edited: `sh gen_shipped.sh LIBRARY_TABLE MATRIX > vre_layout/shipped.vtra` (`--check OUTPUT` compares).
