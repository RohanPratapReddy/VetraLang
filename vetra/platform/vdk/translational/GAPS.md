# translational engine: status

Rigorous tests: written (tests/platform/vdk/translational/rigorous_*: known answers, tables, seeded differential runs, mutation.sh); remaining gaps are the blocked rows below.

| Section | Status | Notes |
| :-- | :-- | :-- |
| 2 descriptor | subset | properties lang mode translate cache opt abi gil edition; no flags, checksum, link, profile; property errors map to ERR_TRN_UNREPRESENTABLE (legacy ERR_MOD_004 has no number in the band) |
| 1.3 cache | subset | FNV-1a key instead of SHA-256, directory name only; no manifest, no integrity check |
| 1.4 pipeline | subset | row table and the cache hit jump; rows do not run |
| 3 modes, 4 type mapping, 6 GIL, 7 errors, 15 VIR lowering | blocked | stubs answer ERR_TRN_NOT_IMPLEMENTED; needs foreign toolchains |
| 16 TranslateError | done | 9880..9897; 9899 used for not implemented (request a registry name) |
| typed part (level 8) | done | `Toolchain` trait with `NoToolchain`, `trn_desc_result`, `trn_run` (descriptor check, row walk with cache hit skip, closure observer), float64 `trn_async_share`; real toolchains, introspection, code generation blocked |
