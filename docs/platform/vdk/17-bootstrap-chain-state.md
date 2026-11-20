# BOOTSTRAP CHAIN STATE: `.vtra` TO ELF THROUGH THE FRONT END, VBF AND LOWERING

- **NOTE**: This document records how far the second compiler chain reaches: `.vtra` units, the front end converter (`vetra/platform/vdk/frontend`), a VBF text listing, the lowering by dictionary rows (`vetra/platform/vdk/lowering`, [`16-seed-matrix-and-lowering-dictionary.md`](16-seed-matrix-and-lowering-dictionary.md) Section 18), an x86_64 Linux ELF. The first chain (the assembly seed, the bootstrap compiler `compiler/unit/compiler.vtra`, three generations, [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md)) stays the reference: it is what the second chain must reproduce. Numbers are from a measurement of the tree of this revision and are re-measured by the tools named below.

## Table of Contents

1. [The Driver](#1-the-driver)
2. [Census of the Compiler's Own Sources](#2-census-of-the-compilers-own-sources)
3. [Constructs the Converter Rejects, Ranked](#3-constructs-the-converter-rejects-ranked)
4. [What Is Missing for the Fixed Point](#4-what-is-missing-for-the-fixed-point)

---

# 1. The Driver

`vetra/platform/vdk/pipeline/chain` holds `vdk_pipeline_build(stream, catalog, table, bindings)`: the unit stream goes to `cv_convert_stream`, the listing is handed to the lowering buffers, the bindings (ordinal of `main`, system call numbers per import ordinal) are applied, the dictionary rows are loaded and the module lowered; the ELF image is three byte ranges (header, padded data, code). The root program `build_main.vtra` frames it for the command line, `vdk_pipeline_build.sh SOURCE OUTPUT` runs it: the import closure of SOURCE becomes one flat source (`frontend/units/resolve.sh`, `VETRA_FLAT=1`), `bind.awk` derives the bindings, the exit status is 0, 1 (front end refusal, E9350 with the line and message) or 2 (lowering). Errors `E9350` and `E9351` are registered (`ERR_PIPE_*`); lowering errors keep `E9344`..`E9349`.

Tools: `vdk_pipeline_census.sh` (Section 2), `vdk_pipeline_blockers.sh SOURCE` (every refused function of the closure, found by stubbing the refused function and running again; a refusal hides what follows it in the same function, so counts are lower bounds). Tests: `tests/platform/vdk/pipeline/run.sh` (hello and status, recursion and a buffer, an import closure, a refusal, determinism, the blockers tool; each program equals the same program compiled by the bootstrap compiler).

# 2. Census of the Compiler's Own Sources

Each file goes through the chain as a program (its import closure flat). A file without `main` can be converted but not lowered into an executable (the lowering needs an entry): it counts as front end ok only.

| Set | Files | Front end converts | Lowered (has `main`) |
| :-- | :-- | :-- | :-- |
| `compiler/parts/*.vtra` | 83 | 0 (each part is a fragment of one unit: first refusal is a call into an earlier part or the language level 0 constructs of Section 3) | 0 |
| `frontend/**` | 44 | 16 | 1 |
| `platform/vbf/**` | 72 | 23 | 0 (all libraries) |
| `compiler/unit/compiler.vtra` (whole bootstrap compiler, 28004 lines, 1785 functions) | 1 | 0 | 0 |

First refusals of the front end and VBF files: 60 `parameter type pointer not in the converted subset` (all from the same imported library function with a pointer to a struct parameter inside `std/core`, since every file imports it), 60 `call of an unknown function` (parts), 19 `name not in the converted subset`, 15 `expected a punctuation token`. No whole program of the compiler sets compiles yet, so there is no run to compare with the first chain; the comparison is done for the test programs (Section 1), where the status and the output equal the bootstrap compiler's.

# 3. Constructs the Converter Rejects, Ranked

The whole bootstrap compiler unit, measured by `vdk_pipeline_blockers.sh` with the front end function table raised to 2000 (a scratch copy; the committed table holds 1000 and refuses at function 1001). 733 of 1785 functions are refused (41 percent; each counted once, at its first refusal); after the 733 stubs the module converts but the VBF verifier then refuses the listing (`entity numbers must be consecutive from zero`, a converter or verifier fault with many import-free stub entities, to be reproduced by the front end owner). Number of refused functions by message; the unit is written in the primitive language (level 0), which the converter does not take:

| Rank | Message | Functions | Cause in the sources |
| :-- | :-- | :-- | :-- |
| 1 | `too many arguments`, `wrong number of arguments` | 377 (301 and 76) | a string literal passed as an argument is a (pointer, length) pair in the converter; the primitive language passes a literal as one `ptr` (c string) |
| 2 | `memory access needs a pointer` | 202 | `load_u8 load_i64 store_u8 store_i64` (783 uses) on values of the untyped `ptr` type (the converter wants typed `&T`) |
| 3 | `expected a punctuation token` | 121 | boolean expressions used as integer values: `$ret a == b \|\| c == d;`, `$ret (x & m) == m;` |
| 4 | `slice or str value used as a scalar` | 26 | a function that returns a string literal as `ptr` |
| 5 | `slice or str operand`, `expression form not in the converted subset` | 2 | single cases |
| 0 | `function table full` (first, before any of the above) | 1 | 1000 functions; the unit has 1785 |

Library units (front end and VBF files): `parameter type pointer not in the converted subset` for a pointer to a struct parameter of a particular shape, `comparison of slice or str values`, `statement not in the converted subset` (`$assert`, `$panic`, `$unreachable`), `for statement over a range only` (a `$for` over a slice or array), `expected a case or else in a switch` (the `$switch` form in use), `slice or str stored in memory`, `index of a value`, `function table full`, `extern table full`.

# 4. What Is Missing for the Fixed Point

1. The first chain compiles the bootstrap compiler in the primitive language; the second chain reads the level one language. Either the converter accepts the primitive language (the `ptr` type, literal as c string, `load_*`/`store_*`, boolean values) or the bootstrap compiler sources are ported to the level one language (typed pointers, slices); the second is the Vetra rule for new code and the first is the smaller change in the converter.
2. Raise the converter tables (functions 1000, `cv_fpt`/`cv_fpa` 16 per function, `cv_ents`) for 1785 functions.
3. Function names and system call identities in the listing (bindings now derived from the source text).
4. Lowering coverage for what the compiler uses: `call.ind`, memory intrinsics, aggregate values in calls (lowering `GAPS.md`).
5. Linking imported units as modules (today one flat program).
6. Then: compile `compiler/unit/compiler.vtra` by the chain, compile it again with the product, byte compare the two products, and compare each with the first chain's third generation (`build_chain.sh`). Until then `build_chain.sh` remains the proof of reproducibility.
