# std-simd-library: coverage by `std/systems/src/simd`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | lane geometry, tails and masks, peeling, feature widths, scalar lane ops, blend, permute, memchr, dot |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | vector register types, FMA, floating point, intrinsics, parallel drivers: 102 stubs answering `ERR_SIMD_FEATURE_UNSUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
