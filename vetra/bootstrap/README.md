# Bootstrap: from assembly to a reproducible compiler written in Vetra-0

| Folder or file | Role |
| :--- | :--- |
| `primitive/` | the primitive compiler: x86-64 assembly, Vetra-0 to a static Linux ELF64 (needs only GNU `as` and `ld`) |
| `src/compiler/` | the bootstrap compiler as part files in dependency order (lexer, front end, back end, driver) including the parts of language levels 1a and 1b; `README.md` there lists every part and the command line |
| `src/bootstrap_compiler.vtra` | the generated unit (committed; `tools/amalgam.sh --check` proves it equals the parts) |
| `src/verify_reproducibility.vtra` | the reproducibility gate program |
| `gate/` | SHA-256, `sha256sum`, `compare_files`; built by the primitive compiler only |
| `lib/` | libraries written in the language levels above the primitive level: memory, strings and hashes (language level 1b); `lib/README.md` |
| `spec/` | the language and compiler contracts and the generated tables: the primitive language, `language_ladder.md` (the levels), the grammar, semantics and diagnostics of levels 1a and 1b, the byte template tables |
| `tools/` | amalgamation, constants substitution, name lint, table generators (`tools/README.md`) |
| `build_chain.sh` | the chain: primitive compiler, gate programs, first, second and third generation, byte-for-byte verification |

## Language levels

The compiler reads the primitive language (level 0) exactly as the primitive compiler does and grows it in levels (`spec/language_ladder.md`). Both rungs of language level 1 that exist are implemented and covered by the conformance corpus:

| Rung | `--feat` ids and names | What it adds |
| :--- | :--- | :--- |
| 1a | `F1.01` to `F1.12`: `level imports constants sized casts literals assignops inference loops switch manyparams traps` | the level pragma, `$import`, `$const`, sized integers, `as`, character, byte and c-string literals, compound assignment, inferred declarations, `$loop`, `$for` over a range, `$switch`, more than six parameters, `$panic`, `$assert`, `$unreachable` |
| 1b | `F1.20` to `F1.26`: `pointers buffers arrays slices strings sizeof foreach` | typed pointers `&T`, `$buf[T:N]` of any element type, arrays `Arr[T:N]`, slices `&[T]` with checked indexing and slicing, the type `str` with equality, `$slice(p, n)`, `$sizeof`, `$alignof`, `$for` over arrays, slices, strings and buffers; the run-time trap `vetra: runtime trap (bounds)` with exit status 1 |

`--lang 1` turns on every feature of both rungs; `--feat` selects single features during development; a program that uses no construct of a rung compiles to the same bytes as without the rung, and level 0 never changes (the fixed point of `build_chain.sh` and the differential layer prove it).

```sh
sh build_chain.sh                 # build and verify; prints the sha256 of each generation; exit 0, 7 on a reproducibility mismatch
sh build_chain.sh --out build     # keep the products
```

Tests: `sh ../tests/primitive/run.sh` and `sh ../tests/bootstrap_compiler/run.sh` (layers `backend chain core differential driver frontend gate ladder_levels ladder_memory_front ladder_options ladder_types lexical memory_types tools`). The conformance corpus of the language levels is `../tests/bootstrap_compiler/ladder_levels/` (`FORMAT.md` there); its categories for typed memory are `pointer_types buffers arrays slices strings bounds_checks sizeof_alignof foreach library_memory library_strings library_hashes byte_templates_memory level_one_a_unchanged memory_interactions`.
