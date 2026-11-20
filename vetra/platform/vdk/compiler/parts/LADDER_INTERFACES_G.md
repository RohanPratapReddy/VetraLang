# Interfaces of language level 5: directory packages

Contract of the change that adds language level 5 (`../../spec/level_five_packages.md`, `ladder_owner_decisions_g.md`) on top of levels 1 to 4. Rules `lad.noop`, `lad.forward`, `lad.style`, `lad.test`, `lad.edit0`, `lad.d.level` (with "level 5") and `lad.e.mask` apply. Append-only after acceptance.

## 1. Rules

| Rule | Statement |
| :--- | :--- |
| `lad.g.guard` | Every behaviour is guarded: path resolution by `lv_on_five(FT_DIRPACKAGES)` (the loader's `un_key_of` is the old code when it is off), keywords, children, the export surface and the order by `lv_on_five(FT_MODULESURFACE)` or by the presence of a record of kind `UK_MODULE`. |
| `lad.g.oneunit` | All new code is in `units_loader` (the test layers that compile the loader alone name their parts, so no new part file); no new part. |
| `lad.g.pin` | Proof: `tests/platform/vdk/compiler/ladder_packages/unchanged_five.sh` (every case of the categories below level 5 compiles to the same bytes at its own level and at `--lang 5`, allowed differences `allow_five.list`) and the fixed point of `build_chain.sh`. |

## 2. Constants (`constants.tbl`, section `packages`)

Token kinds `TK_KW_MODULE 152`, `TK_KW_PUB 153`, `TK_KW_REEXPORT 154`, `TK_KW_PKG 155`; features `FT_DIRPACKAGES 42`, `FT_MODULESURFACE 43`; record kinds `UK_IMPORT UK_MODULE UK_PUB_MODULE UK_EXPORT_NAME UK_EXPORT_ALL`; unit flags `UF_HAS_PKG UF_FACADE UF_LEGACY`; slots `SL_UN_DOTFORM SL_UN_TAIL SL_UN_PUBPENDING` (reserved, inside the loader range). Changed values: `LV_MAX 5`, `LV_ALL_FEATURES 17592186044414`, `XK_COUNT 28`, `XK_TABLE_BYTES 896`, `MSG_COUNT 243` (eight rows of `spec/ladder_messages_g.table`), `UN_REC_WORDS 11`, `UN_REC_BYTES 88`, `UN_TABLE_BYTES 360448`, `UN_IMP_BYTES 32` (the list of a unit now also holds module records and exported names; the fourth word is the kind).

## 3. Edits of existing parts

| Part | Edit |
| :--- | :--- |
| `levels` | `lv_on_five`, two names, `F5.01` .. `F5.02` to ids 42 .. 43 (loop bound 43) |
| `token_extensions` | four keywords (entries 24 to 27, minimum level 5, feature `FT_MODULESURFACE`), dump names, spellings |
| `units_loader` | `un_key_of` (old `un_resolve` front half), `un_pick`, `un_probe`, `un_bypass`, `un_tail*`, `un_scan_module`, `un_scan_pkg`, collection of export names, `un_visit` with children and the root last rule, `un_surface_all`, the store pass drops `$module`, `$pub`, `$pkg`, `$reexport` |
| `messages_extra.table`, `messages` | the eight rows (generated) |

## 4. Test files of earlier levels that this level makes stale

Raising `LV_MAX` to 5 invalidates the expectations that name 5 as the first unavailable level: listed in `tests/platform/vdk/compiler/ladder_packages/FOLLOW_UP.md` (not edited in this change).
