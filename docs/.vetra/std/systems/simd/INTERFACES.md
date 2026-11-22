# simd: interfaces and conventions

Facade `../simd.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface` and sub-modules `memory`, `shuffle`, `lookup`, `tile`, `host`, `driver` in this folder. Import `$import: $stdlib::simd;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-simd-library.md`. Covers vector types, arithmetic, shuffles, masks, scalable vectors, dispatch. Only `host/probe` calls the operating system (reads /proc/cpuinfo through `$sc::os_services`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, simdError]` | `int64` status (0 success, else the band code `ERR_*` of `errors`) or `SimdRes[T]` (`Ok`/`Err(code)`) with `simd_res_or`, `simd_res_code`, `simd_res_ucode`, `simd_res_u` | payload enums in the signature |
| generic vector `V`, lane type `T`, mask `M`, index vector `I`, raw pointers | `SimdVec` (float64, up to eight lanes, `l` and `n`), `SimdWide` (sixteen float32 lanes), slices `&[float64]`, `&[float32]`, `&[uint8]`, `&[uint64]` for memory and indices, masks as low bits of a `uint64` (lane i is bit i) | generics over lane types, raw pointers |
| classes with methods | functions `<class_snake>_<method>(...)`; state is a struct passed by reference | classes and handles |
| `$stmac` machine | state and event id constants and `simd_fsm_next(state, event)`, 255 for no transition | state machine support |
| `$handle[...]` of `par_for_each` and `par_reduce` | direct result (`SimdRes[uint64]` chunk count, `float64`) | async handles and the worker pool |
| `SimdIsaFeature` enum | feature id `i` (0..47, the document order of section 10.1), a feature word has bit i set | enums with payload-free export as constants |
| gather and scatter scale | byte scale 1, 2, 4 or 8 over eight byte elements; the byte offset must be a multiple of eight (else `ERR_SIMD_MISALIGNED`) | typed pointers |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 50 exported symbols of the document; every function of the manifest has a body (`model` and the sub-modules). Hostile input rules: lane counts outside 1..8 answer `ERR_SIMD_UNSUPPORTED_LANE_TYPE`, length mismatches `ERR_SIMD_LENGTH_MISMATCH`, bad indices `ERR_SIMD_GATHER_INDEX_OUT_OF_BOUNDS` or `ERR_SIMD_SHUFFLE_INDEX_INVALID`; checked forms validate every lane before the first store, masked-off lanes are never accessed.

Model part (`model`, level nine): see `GAPS.md`. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum or a status, callbacks are closures. Tests import at `$lang: 9`.
