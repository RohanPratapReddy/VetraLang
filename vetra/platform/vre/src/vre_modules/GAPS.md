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
