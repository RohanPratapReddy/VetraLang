# ladder_levels: the conformance corpus of the language levels

`run.sh` runs a candidate compiler (`CANDIDATE`, default: the committed bootstrap compiler unit built by the primitive compiler) over the cases below `cases/` and checks each against an expectation that does not come from the candidate. `selftest.sh` proves the harness can fail. The specification being tested is `platform/vdk/compiler/spec/language_ladder.md` and `level_one_a_*.md`; the first rung covered is language level 1a. The suite is parameterized by the compiler binary, so later builds of the compiler (the second and third generation, and the later full compiler) run the same corpus unchanged. Skeleton status: the harness and its self-test exist; the case files are written by the category owners of `platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES.md` section 10.

## 1. Layout and naming

```text
ladder_levels/
  run.sh  selftest.sh  FORMAT.md
  gen/                       generators (section 6)
  selftest/cases/            level-0 cases that exercise the harness itself
  cases/<category>/          one directory per feature category, with a CATEGORY file
    CATEGORY                 owner=<role>  min=<hand cases>  oracle=<text>  generated=<text or none>
    <name>.vtra              a case (flat form)
    <name>.case/main.vtra    a case with several units (the root is main.vtra; other units sit beside it)
    generated/               files written by gen/<category>.sh (same format; committed)
```

Categories (directory names) and the feature ids of `level_one_a_grammar.md`: `level` (F1.01), `imports` (F1.02), `constants` (F1.03), `sized` (F1.04), `casts` (F1.05), `literals` (F1.06), `assignops` (F1.07), `inference` (F1.08), `loops` (F1.09), `switch` (F1.10), `manyparams` (F1.11), `traps` (F1.12), plus `byte_templates` and `level_zero_twins` (cross-cutting).

Case names: lowercase words joined by underscores, describing the behaviour and its kind: `<subject>_<behaviour>`, with the prefix `reject_` for a rejected program, `boundary_` for a limit value, `twin_` for a case whose expectation is a level-0 twin, `hostile_` for a very long or deeply nested input, `interaction_<other feature>_` for a neighbour feature. No numbers or ordinal words in file or folder names except spec-mandated type names (`int32`, `uint8`) and error tags; never `phase`, `plan`, `stage` words or a name that is only a letter and digits. Examples: `unsigned_compare_after_uint16_narrowing.vtra`, `reject_const_cycle.vtra`, `boundary_inclusive_range_at_type_maximum.vtra`.

## 2. Case files (all optional except the program)

A case `<name>` runs in the directory that holds it, with an empty environment. The harness passes `--lang 1` unless `<name>.flags` contains `--lang`; `<name>.flags` supplies further options (`--lang 0`, `--feat ...`, `--root name=dir`).

| File | Meaning |
| :--- | :--- |
| `<name>.vtra` | the program (the root unit) |
| `<name>.rej` | the program must be rejected: one line `TAG<TAB>FILE<TAB>LINE<TAB>MESSAGE`; the candidate must exit 1, create no output file and print exactly `[TAG] MESSAGE (FILE:LINE)`; `FILE` is `-` for the case file itself |
| `<name>.tok` | `--dump-tokens` output expected on stdout (exit 0) |
| `<name>.hex` | `--dump-code` output expected on stdout (exit 0) |
| `<name>.twin` | a level-0 program; the primitive compiler's binary for it must be byte-identical to the candidate's binary for `<name>.vtra` |
| `<name>.out` `<name>.rc` `<name>.err` `<name>.args` `<name>.in` | expected program stdout, exit status (default 0), stderr, arguments (one per line), stdin (as `tests/platform/vdk/seed/end_to_end/FORMAT.md`) |

Without `.rej`, `.tok`, `.hex` the case is compiled (exit 0, empty stderr), compiled a second time (identical bytes: determinism), compared with the twin if present, and the program is run under `timeout 5` and `ulimit -v 1048576` against `.out`/`.rc`/`.err` (a case that has only a `.twin` is not run). Output: one line `FAIL ladder_levels/<category>/<name>: <detail>` per failure and a last line `ladder_levels: N passed, M failed, K skipped`; exit 0 only when nothing failed. `ENFORCE_MIN=1` additionally fails a category with fewer hand cases than its `min`; `QUICK=1` runs every fourth case.

## 3. Oracles (independent of the compiler under test)

In order of preference: (1) closed-form computation by awk or shell with the exact 64-bit routines of `tests/platform/vdk/seed/arith/u_sixty_four.awk`, extended with width masks and sign extension for the sized types; (2) a level-0 twin written by a different person than the feature's implementer and compiled by the primitive compiler (`.twin` for byte identity; a twin source compared by program output for loops, switches and traps); (3) hand-computed constants, reviewed in pairs; (4) GNU `as` and `objdump` for byte templates (`byte_templates`: the text column of `platform/vdk/compiler/spec/ladder_templates.table` assembled and compared with the candidate's `--dump-code` of a one-construct program). A deliberately wrong expectation must fail the harness (`selftest.sh`).

| Category | Oracle |
| :--- | :--- |
| `level` | hand-computed; rejections compared with the primitive compiler's own messages (`--lang 0` cases use `.rej` lines copied from the primitive compiler's output on the same program) |
| `imports` | program output by hand; unit and layout order by comparing `--dump-code` with a single-file twin that concatenates the units in the specified order; error cases by `.rej` |
| `constants` | hand values; generated expressions by awk |
| `sized`, `casts` | hand boundary values; generated cases by awk with width masks |
| `literals` | code points and UTF-8 bytes from `printf`; token goldens |
| `assignops`, `inference` | level-0 twins, byte identical |
| `loops`, `switch` | output sweeps against level-0 twins (`$while`, `$if` chains) |
| `manyparams` | distinct power-of-two weights per parameter so any misplaced argument changes the sum |
| `traps` | exact stderr and status 1 |
| `level_zero_twins` | every level-0 program of the primitive corpus: primitive binary == candidate binary at `--lang 0` == candidate binary at `--lang 1` (the level-0 bytes never change) |

## 4. Minimum counts for language level 1a

Hand cases (about 450 plus the cross-cutting categories) and generated cases: `level` 24; `imports` 40; `constants` 60 and 400 generated; `sized` 80 and about 40000 generated (7 types, 12 operators, boundary operands); `casts` 50; `literals` 45; `assignops` 24 (including single-evaluation of the struct variable in `s.f op= e`); `inference` 20; `loops` 40; `switch` 60 (including 300-label tables, negative labels, `uint64` labels above 2^63, ranges, empty switch, no match without else); `manyparams` 20 (7, 8, 12, 40, 255 parameters, nested calls in arguments, recursion, an odd and an even number of pending temporaries); `traps` 16; `byte_templates` 30; `level_zero_twins` 40 hand-picked plus the whole primitive corpus when run with `FULL=1`.

Per feature at least: one positive case for every documented behaviour, one rejected case for every diagnostic of `level_one_a_diagnostics.md` that the feature can raise (exact tag, file, line, text), one boundary case (empty, maximum, a value above 2^63), one interaction case with each neighbouring feature (constants with sized types and switch labels, casts with compound assignment, loops with `$break`/`$continue` inside `$switch`, imports with constants declared in another unit), and one hostile case (very long, deeply nested).

## 5. Differential rules (level 0 never changes)

1. The existing layers (`differential`, `lexical`, `frontend`, `backend`, `driver`, `chain`) run unchanged and must stay green after every merge.
2. `level_zero_twins`: for every program of the level-0 corpus, `candidate P -o a` (no level), `candidate P -o b --lang 0`, `candidate P -o c --lang 1`, and the primitive compiler's `d` are byte-identical; for rejected programs the level-0 diagnostics are identical at no level and `--lang 0`, and the `--lang 1` run is either identical or one of the listed differences of `language_ladder.md` section 5 (the corpus lists each such program with its expected `--lang 1` line).
3. Constructs lowered through existing hooks (`assignops`, `inference`) carry a `.twin` and are byte-identical to the written-out level-0 form.
4. A feature switched off with `--feat` behaves as level 0 for its construct: one case per feature runs the construct with the feature off and expects the level-0 message of the primitive compiler.

## 6. Generators

A generator is a POSIX sh and awk script `gen/<category>.sh` that writes the files under `cases/<category>/generated/` and nothing else; it is the single source of truth of those files, and every expected value comes from awk or shell computation, never from a compiler. `REGEN_CHECK=1 sh gen/<category>.sh` regenerates into a scratch directory and fails if the committed files differ. No timestamps, paths or random seeds that are not fixed in the script.

## 7. Self-test

`sh selftest.sh` runs `run.sh` over `selftest/cases` (a return value, a rejection with an exact diagnostic, a twin, program output, program arguments) with four wrapper candidates around the primitive compiler: the faithful one (which drops `--lang N`) must pass; one that changes a character of the diagnostic, one that accepts a program that must be rejected, and one that appends a byte to every output must each make the harness fail.

## 8. Categories of language level 1b (typed memory)

The category directories `cases/<category>/` with their `CATEGORY` files exist (`LADDER_INTERFACES_B.md` section 10). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Oracles are as in section 3; the byte template oracle of `byte_templates_memory` is the text column of `platform/vdk/compiler/spec/ladder_templates_b.table`.

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `pointer_types` | F1.20 | P | T | 60 | hand values; level-0 twins with `load_i64`/`store_i64` for the 64-bit pointee cases |
| `buffers` | F1.21 | T | L | 30 | level-0 twins; byte identity of `$buf[uint8:N]` with the primitive compiler |
| `arrays` | F1.22 | B | P | 70 + about 5000 generated | awk model of index and bound cases; frame layout by hand |
| `slices` | F1.23 | B | L | 90 | hand values; level-0 twins using `load_u8`/`load_i64` over a buffer |
| `strings` | F1.24 | T | P | 60 | hand values; `printf` bytes |
| `bounds_checks` | F1.22, F1.23 | B | T | 40 | exact stderr (29 bytes) and status 1; stub bytes against `as`/`objdump` |
| `sizeof_alignof` | F1.25 | T | B | 30 | hand-computed layouts |
| `foreach` | F1.26 | P | B | 24 | level-0 twins with `$while` |
| `library_memory` | ports | L | B | 30 | awk model of the same call sequence |
| `library_strings` | ports | L | B | 40 | `printf` and awk conversions |
| `library_hashes` | ports | L | T | 40 | published vectors, host `sha256sum` over generated inputs, awk with `u64.awk` for FNV |
| `byte_templates_memory` | all | B | L | 40 | `as` and `objdump` over the text column of `ladder_templates_b.table` and the worked sequences |
| `level_one_a_unchanged` | all | I | I | 60 | the level-1a corpus programs compiled with the features of level 1b on and with only the level-1a features: identical bytes |
| `memory_interactions` | all | I | I | 30 | interaction cases across features (constants and `$sizeof` in lengths, `uint16` elements, loops with `$break` inside memory code) |

Per feature at least: one positive case per documented behaviour, one rejected case per diagnostic of `level_one_b_diagnostics.md` that the feature can raise (exact tag, file, line, text), one boundary case (index at `N-1` and `N`, empty slice, length `0xFFFFFFFF` buffer view, 255 parameters with slices), one interaction case with each neighbouring feature, one hostile case (very long slice chains, deep array nesting), and one feature-off case (`--feat` without the feature expecting the level-0 message). The rules of sections 5 to 7 apply unchanged.

Generators and twins of the categories `slices`, `bounds_checks` and `byte_templates_memory`: `gen/slices.sh` (with `gen/slices.awk`) and `gen/bounds_checks.sh` write the `generated_*` cases (programs, `.out`, `.rc`, `.err`) from awk models; `gen/byte_templates_memory.sh` assembles `NAME.hex` from the hand-written `NAME.asm` with GNU `as` (the stubs come from `../backend/stubs`); each supports `REGEN_CHECK=1`. A case with a level-0 twin `NAME.twin.vtra` gets its `.out` and `.rc` from `sh gen/twin_outputs.sh slices bounds_checks` (the twin is compiled by the primitive compiler and run; `REGEN_CHECK=1` verifies the committed files). The three buffer-view listings of `byte_templates_memory` carry the data address as raw bytes, computed by hand from the layout formulas of `platform/vdk/compiler/spec/primitive_code_layout.md`.

## 9. Categories of language level 1c (aggregates)

The category directories `cases/<category>/` with their `CATEGORY` files exist (`LADDER_INTERFACES_C.md` section 10). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Oracles are as in section 3; the byte template oracle of `byte_templates_aggregates` is the text column of `platform/vdk/compiler/spec/ladder_templates_c.table`.

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `struct_values` | F1.30 | P | T | 110 | hand values; level-0 twins that desugar a value struct into a buffer with `load_i64`/`store_i64` per field |
| `struct_layout` | F1.30 | T | B | 40 | `$sizeof`/`$alignof` against hand-computed tables and against offsets read through `&uint8` arithmetic and `&T` field addresses |
| `struct_calls` | F1.30 | B | P | 50 | by-value arguments, results, private copies, 7 and 255 parameters with aggregates, the hidden result pointer, recursion; level-0 twins with explicit buffers and pointers |
| `aggregate_literals` | F1.31 | P | L | 40 + about 200 generated | hand values; the generator `gen/aggregate_literals.sh` writes literal grids with awk-computed expected output |
| `static_data` | F1.32 | B | T | 36 | hand values; initial contents read back and compared with awk-computed tables; entry stub bytes against `as`/`objdump`; startup order |
| `function_pointers` | F1.33 | B | P | 40 + a generated table of 200 handlers | level-0 twins with explicit `$if` chains; a generated dispatch table, recursion through pointers, pointers in structs and arrays |
| `enumerations` | F1.34 | T | B | 60 | hand values; `$switch` exhaustiveness rejects with exact tag, file, line; generated width and range grid computed by awk |
| `library_format` | ports | L | B | 40 | `printf` and awk conversions |
| `library_diagnostics` | ports | L | T | 24 | exact bytes of the report line computed by `printf` |
| `byte_templates_aggregates` | all | B | L | 40 | `as` and `objdump` over the text column of `ladder_templates_c.table` and the worked sequences |
| `pointer_record_semantics` | structvalues off | I | I | 30 | the pinned programs: the same sources as the `struct_values` twins of level 1b (record pointer meaning) compiled with `--feat` without F1.30 |
| `level_one_b_unchanged` | all | I | I | 60 | the level-1b corpus programs compiled with the default mask of level 1c with `structvalues` pinned off and with only the level-1b features: identical bytes |
| `aggregate_interactions` | all | I | I | 30 | interaction cases across features |

Pinning of the record-pointer programs (`LADDER_INTERFACES_C.md` section 9 step 8): every case of the earlier categories whose program declares a `$struct` and imports no library carries a `.flags` file whose `--feat` list names every feature id of levels 1a and 1b (F1.01 to F1.12 and F1.20 to F1.26), so the case keeps the record-pointer meaning of structs after `structvalues` (F1.30) exists. A case that already had a `.flags` file keeps its other options. The rules of sections 5 to 7 apply unchanged.

## 10. Categories of language level 2 (sum types), `lang=` and `<name>.same`

The category directories `cases/<category>/` with their `CATEGORY` files exist (`LADDER_INTERFACES_D.md` section 10). The case author of a category is never its implementer; the rotation is L to T to P to B to L. Oracles are as in section 3; the byte template oracle of `byte_templates_sum_types` is `as` and `objdump` over the worked sequences M1 to M6 of `level_two_semantics.md` section 15.

Two additions of the harness, both inert for every earlier case:

1. **`lang=N` in `CATEGORY`**: the level the cases of the category are compiled with by default (`--lang N` is added unless the case's `.flags` file names `--lang`, which wins). A category without the key, or a key that is not a decimal number, means 1. Every category of this level carries `lang=2`; the categories of the earlier levels carry none.
2. **`<name>.same`**: a program (a file next to `<name>.vtra`, not a `.vtra` file, so it is never a case of its own) that is compiled with the options of `<name>.same.flags` (default `--lang 1`; a `--lang` in that file wins) and whose output binary must be byte-identical to the binary of `<name>.vtra`. It holds the written-out form of a method call or an overloaded call (`f(&x, a)` for `x.f(a)`, distinct member names for an overload set). A rejected written-out program, or a different binary, fails the case. As for `.twin`, a case that has a `.same` and none of `.out`, `.rc`, `.err` is not run; with one of them the program is also run and checked.

`selftest.sh` proves both: a category with `lang=2` compiles its cases with `--lang 2` and one without the key with `--lang 1`; a `.flags` with `--lang 1` wins over `lang=2`; a `.same` program compiles with `--lang 1` by default and an identical one passes, a program with other bytes and a rejected one fail.

| Category | Features | Implementer | Author | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :-: | :-: | :--- |
| `payload_enums` | F2.01 | T | P | 60 | hand values; level-1c twins that replace the enum by a `$struct` holding the tag and the fields of every variant side by side |
| `payload_layout` | F2.01 | T | B | 30 + generated grid | `$sizeof`/`$alignof` and field offsets against the layout rule computed by awk |
| `enum_constructors` | F2.02 | P | L | 40 | hand values; construction order and zero fill of padding; level-1c struct twins |
| `match_statements` | F2.03 | P | T | 120 + generated grid | hand values; generated match grids with awk-computed exit status; integer and `bool` matches against `$if` chains |
| `match_exhaustiveness` | F2.04 | P | B | 40 + generated texts | rejects with exact tag, file, line, text; `match.missing` lists computed by awk |
| `prelude_variants` | F2.05 | P | L | 16 | hand values; both markers, spellings, clashes, the three rejections |
| `method_calls` | F2.06 | P | T | 60 | `<name>.same` twins; the rejects of `method.*`; field-first cases; chains; receivers of every head |
| `overloaded_functions` | F2.07 | L | P | 36 + generated grid | `<name>.same` twins with distinct member names; generated sets over the head kinds; the rejects `overload.*` |
| `unsupported_patterns` | F2.08 | P | B | 12 | rejects with exact tag, file, line, text |
| `sum_calls` | F2.01 | B | P | 40 | by-value arguments, results, arrays and slices of enums, trees through `&Tree`, recursion; level-1c struct twins |
| `sum_static_data` | F2.01 | P | B | 16 | initial contents read back against awk-computed tables; tag-0 and non-zero tags; nested aggregates |
| `byte_templates_sum_types` | all | B | L | 20 | `as` and `objdump` over the worked sequences M1 to M6 |
| `tokens_level_two` | F2.03, F2.05 | L | T | 20 | `--dump-tokens` goldens at `--lang 2`, with features off and at `--lang 1` |
| `level_selection_two` | all | L | B | 30 | `--lang 2`, `$lang: 2;`, `$lang: 3;`, the pragma above `--lang`, `--feat` with ids of both series, the unit-level rule |
| `level_one_unchanged_at_level_two` | all | I | I | the accepted corpus of levels 1a to 1c, plus 60 hand cases | every accepted case compiled with `--lang 2` is byte-identical to its `--lang 1` build |
| `library_at_level_two` | ports | I | I | 10 | the libraries compiled and exercised at `--lang 2`: same bytes as at `--lang 1` |
| `sum_interactions` | all | I | I | 40 | interaction cases across features |

Per feature at least: one positive case per documented behaviour, one rejected case per diagnostic of `level_two_diagnostics.md` that the feature can raise, one boundary case, one interaction case with each neighbouring feature, one hostile case and one feature-off case (`--feat` without the feature expecting the level-1 message). No program of level 1 is pinned or given a `.flags` file because of this level. The rules of sections 5 to 7 apply unchanged.

The baseline of `level_one_unchanged_at_level_two` over the whole corpus of levels 1a to 1c is `sh unchanged_two.sh` (environment as `full_corpus.sh`): every case of a category without `lang=` is compiled at `--lang 1` and at `--lang 2` with its own options; an accepted case must give identical bytes (and an identical token dump when it has a `.tok`), a rejected case an identical diagnostic and status, except the cases listed with their expected line in `cases/level_one_unchanged_at_level_two/allow.list`. Its first green run is required before the implementers of level 2 start.

## 11. Categories of language level 3 (intrinsics), `lang=3`

The category directories `cases/<category>/` with their `CATEGORY` files exist (`LADDER_INTERFACES_E.md` section 9). The roles were played by one person in sequence, so the author column names the role that wrote the cases of the category in the rotation of the earlier levels; the cases of every generated category come from the generators of `gen/`. Oracles are as in section 3; the byte template oracle of `byte_templates_intrinsics` is `as` and `objdump` over hand written listings, the other oracles are listed below. Every category carries `lang=3` (section 10: the harness adds `--lang 3`), so none is a case of the baselines `unchanged_two.sh` (it skips every category with a `lang=` key) and `unchanged_three.sh` (it skips the categories of level 3). The harness itself is unchanged.

| Category | Features | Minimum hand cases | Oracle |
| :--- | :--- | :-: | :--- |
| `raw_system_calls` | F3.01 | 20 | hand values; the Linux x86-64 system call table and the errno values; the behaviour of the kernel (`pipe`, `fork` and `wait`, `getrandom`, `clock_gettime`, `nanosleep`, file calls, `futex`, `mmap` and `munmap`); the rejects with exact line and text |
| `atomic_operations` | F3.02 | 20 and 36 generated | `gen/atomic_operations.sh`: for each width, operation and pair of boundary values the returned value, the cell and the untouched bytes of the slot, computed with 64 bit shell arithmetic; the orderings of loads and stores |
| `atomic_threads` | F3.01, F3.02, F3.03 | 6 and 18 generated | `gen/atomic_threads.sh`: programs that start threads with `clone` and finish with status 0 only for exact totals (shell arithmetic): counters of every width, subtraction, retried compare-exchange, bit masks, spin lock and ticket lock around a plain counter, an exchanged token, release and acquire hand over, a futex wait and wake |
| `processor_operations` | F3.03 | 8 | hand values; host behaviour of `rdtsc`; the bytes through `byte_templates_intrinsics` |
| `narrow_memory` | F3.04 | 10 and 7 generated | `gen/narrow_memory.sh`: every intrinsic over byte patterns and unaligned offsets against the value that shell arithmetic extracts or the slot it computes |
| `narrow_addresses` | F3.05 | 12 | hand values, the stale slot of the level 2 meaning with the feature off, the loop that reads before the address is taken |
| `std_root_import` | F3.06 | 8 | `.case` units with `--root std=lib` in `main.flags`; the unit and root rules of imports |
| `array_arguments` | F3.07 | 10 | hand values; a hostile literal of 4000 elements and one beyond the frame limit |
| `byte_templates_intrinsics` | all | 25 | `as` over the listing `NAME.asm` of one construct (`gen/byte_templates_intrinsics.sh` writes `NAME.hex`, `REGEN_CHECK=1` verifies) |
| `tokens_level_three` | F3.01 | 4 | `--dump-tokens` goldens, with the keyword off and at level 2 |
| `level_selection_three` | all | 12 | `--lang 3`, `$lang: 3;`, `$lang: 4;`, the pragma above and below the option, `--feat` with ids and names of the third series, the unit-level rule |
| `level_two_unchanged_at_level_three` | all | 12 | the `.same` programs (level 2 programs compiled at `--lang 3`: the bytes of the `--lang 2` build), the baseline `unchanged_three.sh` over the whole corpus below level 3 |
| `intrinsic_interactions` | all | 10 | interaction cases across features (struct fields, statics, `$switch`, narrow locals as atomic cells, slices) |

Per feature at least: one positive case for every documented behaviour, one rejected case for every diagnostic of `level_three_diagnostics.md` that the feature can raise, one boundary case, one interaction case with a neighbouring feature, one hostile case and one feature-off case (`--feat` without the feature expecting the message of level 2). The rules of sections 5 to 7 apply unchanged.

The baseline over the corpus below level 3 is `sh unchanged_three.sh` (environment as `full_corpus.sh`): every case of a category of level 1 or 2 is compiled at the level of its category and at `--lang 3` with its own options; an accepted case must give identical bytes (and an identical token dump when it has a `.tok`), a rejected case an identical diagnostic and status, except the cases listed with their expected line in `cases/level_two_unchanged_at_level_three/allow.list` (the narrow address cases that are now accepted, the `$std` import cases, a unit pragma that no longer exceeds the root level). The layer `../ladder_intrinsics/` holds the groups that need the host and the byte table (see its `FORMAT.md`).

Added 2026-11-21 (category `operator_family`, in-place buffer shift and rotate): `buffer_*` cases (exit status 0 means every internal check passed; the expected values are derived by hand and written as decimal digit strings of the buffer content): each element width, the global buffer, slice parameters and sub-slices, an array parameter by value, aggregate elements, count edge cases chosen so that a wrong width or sign reading of the count changes the result (a length of 7 against 2^8, 2^32, 2^63 and 2^64 moduli), empty and single element buffers, the same variable statement form, and `buffer_bits_identity_with_scalar_rotates` (the identity of 15.10.3 against the scalar `<&r >&r <&s >&s` for widths 8 to 64). The `neg_buffer_*` cases carry the registered refusals; `neg_pow_float_operand` was changed to an integer base with a float exponent because a float base is now valid.
