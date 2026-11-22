# std-simd-library: coverage by `std/systems/simd`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | lane geometry, tails and masks, peeling, feature widths, scalar lane ops, blend, permute, memchr, dot |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model`: float64 lane vector (up to eight lanes) with memory, compare (including unordered), shuffle, lookup, scalable length (`scalable_set_vl`), dispatcher with ceiling (`dispatcher_force`), chunk drivers |
| memory | done | `memory/access` (aligned and slice stores, broadcast load, expand load, masked and checked gather and scatter with byte scale), `memory/structure` (interleaved 2, 3 and 4 planes), `memory/wide` (sixteen lane single precision, masked access that never touches cleared lanes), `memory/stream` (streaming stores and fence, prefetch hints, upper-state tracker for `vzeroupper_if_needed`) |
| shuffle | done | `shuffle/lanes` (two source shuffle, shift right, concat shift, halves, combine), `shuffle/permute` (permute modulo the lane count, two table, masked), `shuffle/transpose` (8 by 8 and 16 by 16 blocks) |
| lookup | done | `lookup/table`: byte tables of 32, 64 and 128 entries, strict and `_or_zero` forms (portable full table semantics; the per 128 bit half behaviour of the AVX2 byte shuffle is not modelled) |
| matrix tiles | done | `tile`: eight tiles of 16 rows by 64 bytes, palette one configuration with the OS permission flag, load, store, zero, release, bf16 multiply accumulate (float32 additions in the instruction's order, denormals flushed) and int8 multiply accumulate in all four signedness forms |
| feature detection | done | `host/features` (feature ids and words, parser of x86, ARM and RISC-V cpuinfo lines, has, os_enabled against the XSAVE state mask, widths, listing) and `host/probe` (reads /proc/cpuinfo through os_services; Linux) |
| multi core drivers | subset | `driver/parallel`: `par_for_each` and `par_reduce` with the chunk rounding and the fixed reduction tree of the document; chunks run on the calling thread |
| stubs | none | every function of the manifest has a body; the old `surface` stubs are gone |

Not built, and why (exact blockers):

- `par_for_each` and `par_reduce` do not return `$handle[...]` and use no worker pool: async handles and the `$tc` pool are language gates (docs/std/language-feature-requests.md). The chunk boundaries and the reduction order are the ones the multi core driver must use, so results do not depend on the worker count once the pool exists.
- The f32x16 and lane vector functions take explicit state structs and slices instead of generic vector types `V`, `T`, `M`, `I` and raw pointers (generics over lane types, raw pointers); lanes of the integer vectors are not modelled beyond the byte tables and the tile registers.
- No native vector instruction is executed: these are portable models with scalar reference semantics. The per ISA kernels of simd_math run through the compiler chain, not through this module.
- The cpuinfo probe reads the first processor block only (a hybrid CPU with different cores is not intersected); `cpuid` and `xgetbv` are not issued (no inline assembly), so `os_enabled` takes the state mask as an argument and `simd_xcr0_implied` derives it from a kernel filtered feature list.
- Non-temporal and prefetch functions keep counters (pending streaming stores, hint history): there is no cache to act on.

Rigorous pass done (tests/stdlib/systems/rigorous): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks, byte buffer fuzz where the module has slice functions, and mutation_check.sh. Tests of the model parts and sub-modules: tests/stdlib/systems/simd_model, simd/memory, simd/shuffle, simd/tile, simd/host, simd/driver (hand derived answers; the sample cpuinfo words and the host word were cross-checked with an awk model of the kernel names).
