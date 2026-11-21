# Libraries for programs built by the bootstrap compiler

This folder holds the reusable libraries (memory, strings, hashes, formatted output, diagnostics; later vectors, maps, options, sorting, interning, string builders) written in the language levels the bootstrap compiler supports above the primitive level. They are compiled by the bootstrap compiler, never by the primitive compiler, and are imported by later compiler components as `$import: $bt::<module>;` with the option `--root bt=<this directory>`. A library appears here together with its tests when the language level it needs is available.

| Module (file) | Surface | Level | Tests |
| :--- | :--- | :--- | :--- |
| `mem` (`mem.vtra`) | `Arena`, `mem_arena_init`, `mem_arena_alloc`, `mem_arena_mark`, `mem_arena_rewind`, `mem_arena_used`, `mem_copy`, `mem_move`, `mem_set`, `mem_eq` | 1b (pointers, arrays, slices, strings) | `tests/platform/vdk/compiler/ladder_levels/cases/library_memory` |
| `str` (`str.vtra`) | `str_eq`, `str_find_byte`, `str_starts_with`, `str_u64_to_dec`, `str_i64_to_dec`, `str_dec_to_u64`, `str_hex_encode` | 1b (slices, strings) | `.../cases/library_strings` |
| `hash` (`hash.vtra`) | `hash_fnv1a64`, `hash_fnv1a64_update`, `hash_fnv1a32`, `hash_sha256` | 1b (buffers, arrays, slices, strings, foreach) | `.../cases/library_hashes` |
| `fmt` (`fmt.vtra`) | `Fmt` (`buf`, `cap`, `len`, `fd`), `fmt_init`, `fmt_str`, `fmt_u64`, `fmt_i64`, `fmt_hex`, `fmt_byte`, `fmt_nl`, `fmt_flush` | 1c (struct values, `&S`) | `.../cases/library_format` |
| `diag` (`diag.vtra`) | `Diag` (`code`, `line`, `file`, `msg`), `diag_make` (a struct result), `diag_report` (a struct argument), `diag_emit`; imports `fmt` | 1c (struct values, struct results) | `.../cases/library_diagnostics` |

Conventions: every function carries the module stem as prefix; no function allocates (outputs go into buffers of the caller); a too short output slice traps with the bounds trap of level 1b; each file starts with `$lang: 1;`. The headers of the files document every function. The cases are written by `tests/platform/vdk/compiler/ladder_levels/gen/library_ports.sh` (expected values from `sha256sum`, `printf`, `od` and awk with `u64.awk`); the cases of `fmt` and `diag` are written by `gen/library_format.sh` and `gen/library_diagnostics.sh` in the same folder (expected bytes from `printf`, `seq` and awk). `fmt` and `diag` use by-value structs and need the aggregate features (`structvalues`); they pass the report through descriptors, never allocate and never trap.
