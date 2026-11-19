# vre_modules: open points against docs/platform/vre/3, 4

| Doc | State |
| :--- | :--- |
| 3 section 2 and 3 (resolution order, search list) | done for ranks 1 to 6 as logic over roots text; the effective search list construction from config, environment and flags is not assembled (inputs are given) |
| 3 section 4 (std never shadowed) | done |
| 3 section 5 (version axes, compatibility, selection) | rules 1 to 4 done; rule 5 (native descriptors) is an input flag; per module digest comparison (5.4) blocked on a digest source |
| 3 section 6 (lock, package roots) | lock as flat `name=hash`; `pkg.lock` format and VBF `core_hash` binding blocked on `platform/vbf` linking records |
| 3 sections 8 to 11 (fetching, lazy and dynamic, foreign, lifecycle) | blocked: network, loader and VVM parts |
| 3 section 12 (failure modes) | statuses only (`VRE_E_MODULE_NOT_FOUND`); message texts not built |
| 4 (loading modes, eager set) | table lookups and boot set done in `vre_profiles`; the boot image itself blocked on `platform/vvm` |

Rigorous tests needed later: every rank combination, hash equality with real lock files, strict mode across all warnings, version ranges (`requires.runtime`), a prerelease ordering rule.

## Directory packages (`package`)

| Item | State |
| :--- | :--- |
| facade lookup order, legacy spelling warning, ambiguity, reserved name, not-a-package | modelled over a given directory listing; no file system access |
| interface record, child addressability, export surface | modelled as text facts; the `.vdep`/VBF record layout and the interface hash are not read (blocked on `platform/vbf` linking records) |
| init entry order | children only, sibling edges given as text; the import DAG across packages, `$lazy` deferral and the lowering of `$pkg_init` (open in vdk/3) are not modelled |
| compile time ids `ERR_PKG_VPI_BYPASS_FACADE`, `INIT_CYCLE`, `ROOT_NESTED_MANIFEST`, `HEADER_MISMATCH` | compiler and `vdk` work, not here |
| existing std and platform facades | not migrated; the `<m>.vtra` plus `<m>/` form stays valid until `vpi.vtra` is resolved by the compiler |

Rigorous tests needed later: orders over many siblings (255), case-insensitive listings, real `.vlib` directory tables, interaction with lock hashes.

Typed forms (Result/Option, traits, closures) of part of this module: `vre_typed/GAPS.md`.
