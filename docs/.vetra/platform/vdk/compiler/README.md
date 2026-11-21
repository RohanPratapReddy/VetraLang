# Compiler: from assembly to a reproducible compiler written in Vetra-0

| Folder or file | Role |
| :--- | :--- |
| `../seed/` | the assembly seed, the primitive compiler: x86-64 assembly, Vetra-0 to a static Linux ELF64 (needs only GNU `as` and `ld`) |
| `compiler/parts/` | the bootstrap compiler as part files in dependency order (lexer, front end, back end, driver) including the parts of language levels 1a and 1b; `README.md` there lists every part and the command line |
| `unit/compiler.vtra` | the generated unit (committed; `../tools/amalgam.sh --check` proves it equals the parts) |
| `unit/verify_reproducibility.vtra` | the reproducibility gate program |
| `../gate/` | SHA-256, `sha256sum`, `compare_files`; built by the primitive compiler only |
| `../lib/` | libraries written in the language levels above the primitive level: memory, strings and hashes (language level 1b); `../lib/README.md` |
| `spec/` | the language and compiler contracts and the generated tables: the primitive language, `language_ladder.md` (the levels), the grammar, semantics and diagnostics of levels 1a and 1b, the byte template tables |
| `../tools/` | amalgamation, constants substitution, name lint, table generators (`../tools/README.md`) |
| `build_chain.sh` | the chain: primitive compiler, gate programs, first, second and third generation, byte-for-byte verification |

## Language levels

The compiler reads the primitive language (level 0) exactly as the primitive compiler does and grows it in levels (`spec/language_ladder.md`). Both rungs of language level 1 that exist are implemented and covered by the conformance corpus:

| Rung | `--feat` ids and names | What it adds |
| :--- | :--- | :--- |
| 1a | `F1.01` to `F1.12`: `level imports constants sized casts literals assignops inference loops switch manyparams traps` | the level pragma, `$import`, `$const`, sized integers, `as`, character, byte and c-string literals, compound assignment, inferred declarations, `$loop`, `$for` over a range, `$switch`, more than six parameters, `$panic`, `$assert`, `$unreachable` |
| 1b | `F1.20` to `F1.26`: `pointers buffers arrays slices strings sizeof foreach` | typed pointers `&T`, `$buf[T:N]` of any element type, arrays `Arr[T:N]`, slices `&[T]` with checked indexing and slicing, the type `str` with equality, `$slice(p, n)`, `$sizeof`, `$alignof`, `$for` over arrays, slices, strings and buffers; the run-time trap `vetra: runtime trap (bounds)` with exit status 1 |

Above them sit the aggregates (level 1c, `F1.30` .. `F1.34`), sum types (level 2, `F2.01` .. `F2.07`) and the intrinsics (level 3, `F3.01` .. `F3.07`: `syscallform atomics cpuops narrowmemory narrowaddress stdroot arrayarguments`): the raw system call form `$sys_call(number, a1 .. a6)` that reaches every Linux system call (negative errno on failure), atomic operations for 8, 16, 32 and 64 bits, fences, `cpu_pause`, `cpu_rdtsc`, narrow loads and stores, the address of narrow locals, `$import: $std::name` and array literals as slice arguments (`spec/level_three_*.md`, `compiler/parts/ladder/contracts/LADDER_INTERFACES_E.md`, tests: the layer `ladder_intrinsics` and the categories with `lang=3` of `ladder_levels`). Level 4 (`F4.01` .. `F4.03`, `secrets ctintrinsics securezero`) adds constant time and secure memory: the qualifier `$secret`, the attribute `$const_time`, `$declassify(x)`, the compile time checks of secret dependent branches, loop bounds, indexes, addresses, divisions, variable shifts and calls, the branch free intrinsics `ct_select ct_mask_eq ct_mask_lt ct_mask_nonzero`, the non removable wipe `secure_zero` and `compiler_barrier` (`spec/level_four_*.md`, `compiler/parts/ladder/contracts/LADDER_INTERFACES_F.md`, tests: the layer `ladder_secrets`).

`--lang 1` turns on every feature of both rungs; `--feat` selects single features during development; a program that uses no construct of a rung compiles to the same bytes as without the rung, and level 0 never changes (the fixed point of `build_chain.sh` and the differential layer prove it).

```sh
sh build_chain.sh                 # build and verify; prints the sha256 of each generation; exit 0, 7 on a reproducibility mismatch
sh build_chain.sh --out build     # keep the products
```

Tests: `sh ../../../tests/platform/vdk/seed/run.sh` and `sh ../../../tests/platform/vdk/compiler/run.sh` (layers `backend chain core differential driver frontend gate ladder_intrinsics ladder_levels ladder_memory_front ladder_options ladder_types lexical memory_types tools` and the layers of the aggregate and sum rungs). The conformance corpus of the language levels is `../../../tests/platform/vdk/compiler/ladder_levels/` (`FORMAT.md` there); its categories for typed memory are `pointer_types buffers arrays slices strings bounds_checks sizeof_alignof foreach library_memory library_strings library_hashes byte_templates_memory level_one_a_unchanged memory_interactions`.
