# 10. DIAGNOSTICS, SECURITY AND DETERMINISM

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). No error number is registered.

# 10.1 Rules

Existing `PolyglotError` members (`E1-1000..E1-1039`) are used first: missing or wrong provider, offline artifact, block errors, marshaling, `..._LOWERING_UNSUPPORTED`, `..._FORBIDDEN`, `..._LAYOUT_MISMATCH`, `..._EH_UNSUPPORTED`, `..._PAYLOAD_HASH_MISMATCH`, `..._SANDBOX_REQUIRED`. The proposed enum `RustLoweringError` takes `E1-2500..E1-2579`. The band was chosen because no text search of `docs/` and `vetra/` found a number in `E1-2500..E1-2699`; it does not meet the sync band (`E1-2440..2479`) or the bypass band (`E1-2400..2439`). It awaits the shared cross-language scheme.

A diagnostic carries code, crate instance, `file:line:column` of the original text (through spans), the instance spelling, and the construct. `rustc` diagnostics are passed through unchanged, bounded in size, as the cause of E1-2503. A refusal writes no module.

Error word: `0x00_000001_nnnnnnnn` with `local` equal to the number: `E1-2500` = `0x00_000001_000009C4`, `E1-2579` = `0x00_000001_00000A13`.

# 10.2 Proposed members

| Code | Name | Raised when |
| :-: | :--- | :--- |
| `E1-2500` | `ERR_TRANSLATE_RUST_EDITION_UNSUPPORTED` | block edition outside 2021, 2024 |
| `E1-2501` | `ERR_TRANSLATE_RUST_COMPONENT_MISSING` | `full` profile without the exporter or its toolchain components |
| `E1-2502` | `ERR_TRANSLATE_RUST_MIR_FORMAT_UNRECOGNIZED` | dump line or fact outside the recorded grammar |
| `E1-2503` | `ERR_TRANSLATE_RUST_FRONTEND_REJECTED` | `rustc` reported an error |
| `E1-2504` | `ERR_TRANSLATE_RUST_LOCKFILE_REQUIRED` | no lock file or stale lock file |
| `E1-2505` | `ERR_TRANSLATE_RUST_CRATE_CHECKSUM_MISMATCH` | vendored bytes differ |
| `E1-2506` | `ERR_TRANSLATE_RUST_CONFIG_OVERRIDE_REFUSED` | cargo or toolchain configuration file in the unit |
| `E1-2507` | `ERR_TRANSLATE_RUST_FEATURE_CONFLICT` | incompatible feature sets |
| `E1-2508` | `ERR_TRANSLATE_RUST_BUILD_SCRIPT_NOT_ALLOWED` | build script without allow-list row |
| `E1-2509` | `ERR_TRANSLATE_RUST_PROC_MACRO_NOT_ALLOWED` | procedural macro without row |
| `E1-2510` | `ERR_TRANSLATE_RUST_BUILD_CODE_HASH_MISMATCH` | allow-listed sources changed |
| `E1-2511` | `ERR_TRANSLATE_RUST_BUILD_CODE_SANDBOX_VIOLATION` | forbidden access by build-time code |
| `E1-2512` | `ERR_TRANSLATE_RUST_BUILD_CODE_NONDETERMINISTIC` | two runs differ |
| `E1-2513` | `ERR_TRANSLATE_RUST_BUILD_DIRECTIVE_REFUSED` | directive outside the closed set |
| `E1-2514` | `ERR_TRANSLATE_RUST_COMPILE_TIME_ACCESS_REFUSED` | `include*!` or `env!` outside the view |
| `E1-2515` | `ERR_TRANSLATE_RUST_EXPANSION_LIMIT` | macro or constant evaluation budget |
| `E1-2520` | `ERR_TRANSLATE_RUST_TYPE_UNSUPPORTED` | type with no rule |
| `E1-2521` | `ERR_TRANSLATE_RUST_LAYOUT_UNAVAILABLE` | layout cannot be obtained |
| `E1-2522` | `ERR_TRANSLATE_RUST_TARGET_MISMATCH` | module used for another layout class |
| `E1-2523` | `ERR_TRANSLATE_RUST_UNSTABLE_FEATURE_REFUSED` | feature gate or unstable item |
| `E1-2524` | `ERR_TRANSLATE_RUST_MIR_CONSTRUCT_UNSUPPORTED` | statement, rvalue or terminator outside file 5.6 |
| `E1-2525` | `ERR_TRANSLATE_RUST_INSTANCE_LIMIT` | instantiation depth or count |
| `E1-2526` | `ERR_TRANSLATE_RUST_INSTANCE_UNRESOLVED` | call target unknown |
| `E1-2527` | `ERR_TRANSLATE_RUST_STD_ITEM_UNMAPPED` | library item without rule |
| `E1-2528` | `ERR_TRANSLATE_RUST_DROP_GLUE_UNAVAILABLE` | glue not obtainable |
| `E1-2530` | `ERR_TRANSLATE_RUST_INLINE_ASM_REFUSED` | assembly in portable output |
| `E1-2531` | `ERR_TRANSLATE_RUST_TARGET_FEATURE_REFUSED` | feature above baseline |
| `E1-2532` | `ERR_TRANSLATE_RUST_INTRINSIC_UNMAPPED` | intrinsic without rule |
| `E1-2533` | `ERR_TRANSLATE_RUST_UNSAFE_NOT_PERMITTED` | `unsafe` without `$unsafe` |
| `E1-2534` | `ERR_TRANSLATE_RUST_ABI_UNSUPPORTED` | ABI string |
| `E1-2535` | `ERR_TRANSLATE_RUST_UNWIND_ACROSS_BOUNDARY` | unwinding ABI or missing stub |
| `E1-2536` | `ERR_TRANSLATE_RUST_ATOMIC_WIDTH_UNSUPPORTED` | width not available |
| `E1-2537` | `ERR_TRANSLATE_RUST_THREAD_LOCAL_UNSUPPORTED` | thread local without runtime row |
| `E1-2538` | `ERR_TRANSLATE_RUST_CONSTANT_UNREPRESENTABLE` | constant allocation cannot be written |
| `E1-2539` | `ERR_TRANSLATE_RUST_WORD_RANGE` | field exceeds a word field |
| `E1-2540` | `ERR_TRANSLATE_RUST_RECOVERY_INPUT_INCOMPLETE` | recoverable build lacks a source |
| `E1-2541` | `ERR_TRANSLATE_RUST_LINKAGE_REFUSED` | linkage attribute or undeclared native library |

`E1-2516..2519`, `E1-2529` and `E1-2542..2579` are reserved.

# 10.3 Security

| Threat | Control |
| :--- | :--- |
| build-time code | file 2.5 (RS-SEC-01 to 13) |
| compiler crashes or miscompiles on hostile input | pinned tool, sandbox, resource limits; the VBF verifier checks the output independently of `rustc` |
| hostile dump or exporter output | strict bounded parser; every count checked before allocation; nothing in it is executed or used as a path |
| supply chain | lock file, checksums, hash-pinned toolchain, vendor tree |
| confusion by names | no lookup by name at run time; imports are a closed list |
| unsound `unsafe` in dependencies | cannot be detected; the unit's policy may require a per-crate acceptance of `unsafe` |
| panics used for denial of service | traps and results are bounded; payload and message size limited |
| leaked host data through `env!`, paths | explicit environment, remapped paths, panic locations use remapped paths |
| recovery misuse | DCVBF tiers and authorisation; recovery never runs a tool on read |
| sealed native residue | `FPAY` hash, isolation class, policy flag; not verified code |

A verified VBF module is memory-safe only as far as VBF checks it: Rust's safety guarantees come from `rustc` having accepted the source, and the module does not carry a proof of them.

# 10.4 Determinism and caching

| Input of the cache key | |
| :--- | :--- |
| block text, shim version, all source file hashes | |
| `Cargo.lock`, vendor checksums, resolved features and `cfg` | |
| pins (`rustc`, driver, sysroot, exporter), dump grammar version | |
| target triple, profile, `$panic`, overflow setting, optimisation level | |
| allow-list rows and hashed generated files | |

Output order: instances sorted by canonical instance hash within discovery order of the roots; no timestamps, absolute paths, process identifiers or `rustc` internal identifiers. `rustc` symbol hashes depend on crate disambiguators, so they appear only in recovery strings and are covered by the pins. `vetra translate --verify-determinism` builds twice (`ERR_TRANSLATE_NONDETERMINISTIC`).
