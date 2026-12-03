# Reading report: docs/std/ledger (second reading, new library location)

Date: 2026-12-03. Checkout: branch `staging`. The library is now `vetra/vdk/vre/vlib/_base` and `vetra/vdk/vre/vlib/stdlib` (`$lang: 6`; `vlib` also holds `vetra_security` and `vndi`, not examined). HEAD moved during the work (eda5d016 to 3067f786, translational docs only, nothing under `vlib` or the ledger). Nothing was committed or staged. The only edits are 22 files under `docs/std/ledger` and this report. The first reading is summarised in section 8.

## 1. Result in brief

1. The new library is not the old `vetra/std` moved. Of 35,042 distinct names defined by the old tree (as on `dev`), 1,046 exist in `_base` or `stdlib`. Of the 2,829 built or subset rows, 181 have their `vetra_name` defined anywhere in the new library; 2,648 do not.
2. Recomputed on scratch copies against the new code: built 0 (there is no test tree for it), subset 467, stub 1, blocked 1, out_of_scope 67,259, unmapped 301,156; built+subset 0.15% of in scope (committed: 0.94%). Counting `$impl` methods as `Type_method` raises subset to 1,003 (0.33%); that is an upper bound and I did not audit it.
3. Of the 1,067 committed built rows, 81 are still found as an export (105 with methods), 19 fall to out_of_scope, 967 (943) become unmapped. Of the 1,762 subset rows, 100 (103) stay subset.
4. Existence is weak evidence in the new tree: I found no `$sys_`, `$asm`, `$extern` or `$unsafe` use in `_base` or `stdlib`, and I/O functions read as simulations.
5. Path edits: 108,116 ledger rows and 1,039 `pdf_inventory.tsv` rows got a new `vetra_module`, plus 203 `vhint=` values. 175,635 ledger rows keep a former path. Status, test, name and id columns are unchanged. Much of the rewrite is folder-level only (section 3).

## 2. What was read this time, and how

- All 79 files were listed and compared with the first reading before editing: nothing under `docs/std/ledger` had changed since then.
- Every TSV was parsed again in full by script after the edits (schema, ids, vocabularies, statuses, column-by-column comparison with the pre-edit copy).
- I did not re-read the long prose line by line. `raw/**` (all prose sources) is byte identical to what I read in full the first time; the table in section 7 marks every file edited or unchanged. `README.md`, `coverage.md` and `summary.md` changes were reviewed as diffs.
- `_base` and `stdlib` (399 files) were analysed by script: definition index, per-package counts, function bodies by a simple classifier, and hand reading of a few dozen definitions. This is not a code review. Nothing was compiled or run.
- Ledger tools exist only on `dev`; they were run from a `git archive` copy in the scratch folder, on copies of the ledger and of the library.

## 3. Path mapping and edits

### 3.1 Rules used

A rewritten value is a folder relative to `vetra/vdk/vre/vlib` that exists and has a `vpi.vtra` (27 distinct targets, all checked).

| Kind of row | Condition for rewrite | Ledger rows |
| :--- | :--- | ---: |
| named (`vetra_name` set) | the target package defines that name, inside the counterpart folder, or with an identical declaration, or after I read the definition (SIG*, SEEK_* and EPOLL* constants with equal values, `c_strlen`, `mem_copy`, `ptr_cast`, `LogRecord`, `TestRunner`, `TypeInfo`, `ForwardRef`, `PrettyPrinter`, `RegexError`, `UNICODE_VERSION`, the faulthandler and traceback functions) | 233 |
| no name, `core/*` | `_base` package of the same name with at least one shared definition | 15,632 |
| no name, `core/*` | at least 80% of shared definitions (5 or more, 5% or more of the old names) in one package | 8,790 |
| no name, `core/*` | a part file of the same name that holds at least one old name (io, compress, zoneinfo) | 2,371 |
| no name, other families | `stdlib/<family>` exists for the old `<family>/...` | 81,090 |

Weakness you should weigh: of the 81,090 family-level rows, 56,333 (28 old modules, for example `db/core` to `stdlib/db`) go to a folder that defines none of the old module's names. The folder is real, but nothing shows the content moved. If you only want content-proven rewrites, revert those. Several "same package name" rules also rest on a small overlap (`core/fs` 18 of 442 names, `core/compress` 1 of 384).

Same-name matches rejected as different things: `rotate` (deque against slice rotate), `open` (url_tools), `split` and `pipe` (os_services), `copy` (concurrency), `WouldBlock`, `Inf`, `T`, `Default`, `glob_match`.

Malformed forms: `vetra/std/core/zoneinfo` (6 rows) became `_base/time`. The other 155 prefixed values (`vetra/std/core/{config_readers, sched, contextvars, algorithms/topological, annotationlib, html_entities}` and `existingvetra/std/core/scalar_dtypes`) have no verified counterpart and are unchanged.

### 3.2 Documents

- `README.md`: new section "Library location" (meaning of the two path forms, what exists only on `dev`, statuses not rewritten); the evidence-tier row now names both trees. The regeneration commands are unchanged because the tools exist only at the old paths on `dev`.
- `coverage.md`: a note, and the "Rows claimed per Vetra module" table regenerated from the edited ledger. All other sections are identical.
- `summary.md`: a note. Its stale status section was not touched.
- `reports/`, `raw/`: unchanged (no library references to move).

### 3.3 References with no counterpart on staging

| Reference | On dev | Note |
| :--- | :--- | :--- |
| `test` column, 178 distinct files under `vetra/tests/stdlib`, 1,651 rows | yes, all 178 | no library test tree in the checkout; left unchanged |
| `vetra/platform/vdk/tools/std_ledger/**` (all ledger tools and tables) | yes | no copy anywhere on staging |
| `vetra/tests/tools/std_ledger{,_langs,_status}_test.sh` | yes | none on staging |
| `vetra/std/**/GAPS.md` checklists | - | the checklists the tool reads are `docs/.vetra/std/**/GAPS.md`, present on staging, but they describe the old tree |

The new library does not exist on `dev` (no `vetra/vdk/vre/vlib` there), so no single branch holds both the tools and the new code.

Hardcoded old paths, reported and not edited (all on `dev` only): `status_fill.sh` lines 11 and 24 (`vetra/std`, `vetra/tests/stdlib`, `docs/.vetra/std`), `map_names.sh` line 10, `map_vetra.sh` line 11, the header text written by `status_report.sh` line 33, and `std_ledger_status_test.sh` (lines 50-85 of my search). To measure the new library these tools also need: `status_defs.awk` does not read `$pub $fn`, `$pub $const NAME: type`, or methods inside `$impl` blocks; and `status_report.sh` would overwrite the notes added to `coverage.md`.

The full list of module values left unchanged is in appendix B.

## 4. Statuses and coverage against the new code

Method: copies of `_base` and `stdlib` with `$pub` forms normalised (75 files), an empty test folder, current std documents, `status_fill.sh` and `status_report.sh` from `dev`.

| Run | Ledger paths | GAPS.md | built | subset | stub | blocked | out_of_scope | unmapped | % |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| committed (old tree) | old | old | 1,067 | 1,762 | 44 | 209 | 67,131 | 298,671 | 0.94 |
| A: code only | edited | none | 0 | 467 | 1 | 1 | 67,259 | 301,156 | 0.15 |
| B: with staging checklists | edited | `docs/.vetra/std` | 0 | 464 | 36 | 258 | 67,245 | 300,881 | 0.15 |
| C: code only, before the path edit | old | none | 0 | 251 | 1 | 1 | 67,260 | 301,371 | 0.08 |
| D: A plus `$impl` methods | edited | none | 0 | 1,003 | 1 | 1 | 67,252 | 300,627 | 0.33 |

A is the figure to quote. B's blocked and stub rows come from checklists about the old tree. C against A shows the path edit matters to the tool (216 more subset rows), because the module column is its search hint. The one stub and one blocked row in A and D come from documents, not code. `built` is 0 by definition without tests; it does not say the code is untested elsewhere (270 `smoke_test(` occurrences exist inside the library, and the tool does not count them).

Per language in D (subset, percent): python std 232 (1.27), cpp std 340 (3.29), rust std 181 (0.95), go std 74 (0.63), java std 56 (0.22), rust libraries 52, python libraries 29, javascript std 28, go libraries 5, typescript std 5 (1.01), c std 1; fortran, topics and the other library ledgers 0.

The committed statuses were not rewritten in the repository. After the edit, claimed rows split as: on new paths 80 built, 97 subset, 10 blocked, 1 stub; still on old paths 987 built, 1,665 subset, 199 blocked, 43 stub.

Checks on the edited ledger (run on a `dev` layout copy): `std_ledger_test.sh` 83/0, `std_ledger_langs_test.sh` 153/0, `std_ledger_status_test.sh` 156/1 (the same stale tomllib sample as before), `check_pdf_inventory.sh` 3,424 of 3,424. Only `vetra_module`, `vhint=` and the pdf inventory module column differ from the previous files; `status_counts.tsv` regenerates identically.

## 5. The new library, package by package

294,622 definitions, of which 277,778 (94%) are generated derivative-catalogue functions in `_base/math/calculus/grad` (49 files, source named as `derivatives.xlsx`); no ledger row points there. The remaining packages are small: `_base/uda` 5,906 (mostly unit conversions), `_base/algorithm` 3,165, `_base/container` 2,431, all others under 500.

Body classifier over 12,477 functions and methods outside `grad`: 12,421 have some logic, 40 ignore all arguments, 10 are empty, 6 return their argument. The classifier undercounts placeholders. Read by hand in `_base/stdio` and `_base/errors`: `printf` and `fprintf` return the format length, `sprintf` returns the format string, `pipe` returns fixed descriptors 3 and 4, `open` returns descriptor 3 without opening anything, `getline` returns an empty string, `fputs` returns the length without writing, `print_exc` returns Ok and does nothing, `dump_traceback` is empty, `unregister` always returns Ok(true). `NOT_IMPLEMENTED` never appears, so the tool's stub detection finds nothing here.

"Rows now pointing here" counts committed rows after the path edit; "recomputed" is run A.

| Package | Files | Defs | fns/methods (no grad) | empty | ignores args | Rows now pointing here | of them built | subset | stub | blocked | Recomputed subset (code only) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| _base | 1 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/algorithm | 60 | 3165 | 2883 | 0 | 3 | 4497 | 5 | 2 | 0 | 0 | 26 |
| _base/concurrency | 8 | 108 | 133 | 0 | 0 | 2104 | 0 | 2 | 0 | 0 | 16 |
| _base/container | 86 | 2431 | 3465 | 0 | 0 | 4 | 2 | 0 | 0 | 0 | 25 |
| _base/crypto | 8 | 293 | 236 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/diag | 8 | 116 | 136 | 0 | 0 | 8 | 8 | 0 | 0 | 0 | 8 |
| _base/encoding | 9 | 136 | 182 | 0 | 0 | 804 | 0 | 1 | 0 | 0 | 1 |
| _base/errors | 2 | 460 | 252 | 8 | 11 | 505 | 37 | 2 | 1 | 9 | 102 |
| _base/fs | 8 | 120 | 165 | 0 | 0 | 1933 | 0 | 2 | 0 | 0 | 15 |
| _base/generics | 9 | 215 | 235 | 0 | 0 | 1265 | 2 | 0 | 0 | 0 | 4 |
| _base/hw | 9 | 115 | 168 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/math | 49 | 277778 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/mem | 8 | 198 | 177 | 0 | 0 | 480 | 6 | 0 | 0 | 0 | 6 |
| _base/os | 8 | 224 | 222 | 0 | 0 | 40 | 0 | 40 | 0 | 0 | 40 |
| _base/pipe | 2 | 57 | 85 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/re | 2 | 134 | 129 | 2 | 2 | 7531 | 1 | 2 | 0 | 0 | 39 |
| _base/routines | 8 | 135 | 157 | 0 | 0 | 897 | 0 | 0 | 0 | 0 | 4 |
| _base/stdio | 2 | 258 | 197 | 0 | 8 | 1603 | 8 | 32 | 0 | 1 | 101 |
| _base/streams | 2 | 97 | 159 | 0 | 14 | 433 | 0 | 0 | 0 | 0 | 0 |
| _base/sync | 8 | 145 | 164 | 0 | 0 | 166 | 2 | 0 | 0 | 0 | 2 |
| _base/sys | 8 | 179 | 197 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/time | 8 | 115 | 150 | 0 | 0 | 4743 | 9 | 1 | 0 | 0 | 13 |
| _base/ucf | 2 | 397 | 179 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/uda | 5 | 5906 | 1547 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 2 |
| _base/vetra_lang | 2 | 48 | 15 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| _base/vetra_util | 2 | 19 | 11 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| stdlib | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| stdlib/backend | 6 | 156 | 102 | 0 | 0 | 1211 | 0 | 0 | 0 | 0 | 0 |
| stdlib/crypto | 6 | 145 | 82 | 0 | 0 | 4624 | 0 | 0 | 0 | 0 | 0 |
| stdlib/db | 7 | 147 | 117 | 0 | 0 | 44141 | 0 | 0 | 0 | 0 | 0 |
| stdlib/devtools | 6 | 89 | 99 | 0 | 0 | 373 | 0 | 0 | 0 | 0 | 0 |
| stdlib/file | 7 | 231 | 114 | 0 | 0 | 11154 | 0 | 0 | 0 | 0 | 0 |
| stdlib/graphics_flow | 5 | 87 | 81 | 0 | 0 | 612 | 0 | 0 | 0 | 0 | 0 |
| stdlib/graphs | 5 | 123 | 55 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| stdlib/loom | 6 | 65 | 81 | 0 | 0 | 1779 | 0 | 0 | 0 | 0 | 0 |
| stdlib/math | 8 | 213 | 150 | 0 | 0 | 693 | 0 | 0 | 0 | 0 | 18 |
| stdlib/ml_dl | 7 | 223 | 141 | 0 | 0 | 58 | 0 | 0 | 0 | 0 | 0 |
| stdlib/net | 6 | 194 | 135 | 0 | 0 | 16458 | 0 | 13 | 0 | 0 | 45 |
| stdlib/science | 5 | 97 | 76 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

No built or subset row points into `_base/crypto`, `_base/hw`, `_base/sys`, `_base/ucf`, `_base/streams` or any `stdlib` family except `net`. `stdlib` families other than `net` and `math` gain no recomputed row at all, although most of the family-level path rewrites point into `stdlib`.

Of the moved rows that were built (80), 25 resolve to functions with logic by the classifier and 55 to types, constants or enumerators; of the moved subset rows (97), 2 and 95. None resolves to a function the classifier calls empty or argument-ignoring.

## 6. Suspicious mappings re-verified

| Row | Committed claim | In the new library | Verdict |
| :--- | :--- | :--- | :--- |
| `python:ftplib:MSG_OOB` | built, `abort` | `abort` in `_base/errors` (process panic) | still wrong: a socket flag is not abort |
| `python:socket.SocketType:settimeout` | built, `Option` | `Option` in `_base/errors` | still wrong |
| `python:calendar:format` | built, `Result` | `Result` in `_base/errors` | still wrong |
| `python:logging.Handler:handle`, `Logger:callHandlers` | built, `LogRecord` | `LogRecord` struct in `_base/diag` | wrong: a record type is not the method |
| C struct fields `.write`, `.exit`, `._fileno` | built, `c_write`, `c_exit`, `c_fileno` | none of the three names is defined | claim has no counterpart; recompute gives unmapped |
| `python:optparse:OptionParser` | subset, `cli_format_help` | not defined | unmapped |
| `python:decimal.Context:copy` | subset, `sm_index` | run A matches `copy` in `_base/stdio` | new false match |
| `rust:anyhow::ptr:cast` | built, `ptr_cast` | `ptr_cast` in `_base/mem`, different signature (integer address) | doubtful |
| `python:faulthandler:disable` | stub | `disable` in `_base/errors`, clears a flag | subset at best |
| `python:traceback:print_exc` | out_of_scope | placeholder returning Ok | should not count |
| `c:string.h:strlen` | built, `c_strlen` | real loop in `_base/container/string`, takes a list | plausible, untested |

Further false matches introduced by name-only recomputation: `python:os.path:split` and a rayon `Split` to the regex `split`; `python:copy:copy` to an I/O `copy`; `webbrowser.BaseBrowser:open` to file `open`; `collections.deque:rotate` to the slice `rotate`; `rich.markup:Match` to the regex `Match`. Run A and D therefore overstate coverage even though they are already very low.

## 7. Folder inventory after the edits

| File | Bytes | Lines | Since first reading |
| :--- | ---: | ---: | :--- |
| README.md | 27299 | 187 | edited |
| c.tsv | 1885157 | 14951 | edited |
| c_libraries.tsv | 845 | 6 | edited |
| coverage.md | 32938 | 534 | edited |
| cpp.tsv | 1986309 | 10340 | edited |
| cpp_libraries.tsv | 21862 | 139 | edited |
| fortran.tsv | 66954 | 452 | unchanged |
| fortran_libraries.tsv | 9008 | 54 | edited |
| go.tsv | 2448691 | 16246 | edited |
| go_libraries.tsv | 14560835 | 57994 | edited |
| java.tsv | 12597164 | 53994 | edited |
| java_libraries.tsv | 13735 | 79 | edited |
| javascript.tsv | 1119491 | 6044 | edited |
| javascript_libraries.tsv | 14846 | 85 | edited |
| pdf_inventory.tsv | 384855 | 4410 | edited |
| python.tsv | 3608310 | 20668 | edited |
| python_libraries.tsv | 8715685 | 39447 | edited |
| rust.tsv | 11834905 | 50488 | edited |
| rust_libraries.tsv | 21536218 | 96593 | edited |
| summary.md | 22363 | 715 | edited |
| topics.tsv | 80533 | 459 | edited |
| typescript.tsv | 157647 | 778 | edited |
| typescript_libraries.tsv | 15362 | 86 | edited |
| raw/all_clibs.txt | 363850 | 5621 | unchanged |
| raw/c_library_index.tsv | 508 | 5 | unchanged |
| raw/cache_pdf_curated.tsv | 991 | 39 | unchanged |
| raw/code_compression_pdf_curated.tsv | 555 | 28 | unchanged |
| raw/cpp_library_index.tsv | 14192 | 138 | unchanged |
| raw/dsa_pdf_curated.tsv | 504 | 23 | unchanged |
| raw/extra_c.tsv | 102292 | 872 | unchanged |
| raw/fastness_compilation_pdf_curated.tsv | 263 | 13 | unchanged |
| raw/fortran_library_index.tsv | 5535 | 53 | unchanged |
| raw/go_library_index.tsv | 7841 | 69 | unchanged |
| raw/go_std.tsv | 1255761 | 16245 | unchanged |
| raw/go_thirdparty.tsv | 9132800 | 57924 | unchanged |
| raw/java_classes.txt | 370765 | 7192 | unchanged |
| raw/java_exports.txt | 5659 | 183 | unchanged |
| raw/java_library_index.tsv | 8748 | 78 | unchanged |
| raw/javascript_library_index.tsv | 8871 | 84 | unchanged |
| raw/javascript_node.tsv | 568466 | 5997 | unchanged |
| raw/javascript_web_knowledge.tsv | 4556 | 46 | unchanged |
| raw/libc_on_diff_os_kernels.txt | 105682 | 1405 | unchanged |
| raw/pylib_pdf_curated.tsv | 2143 | 88 | unchanged |
| raw/python_knowledge.tsv | 34473 | 308 | unchanged |
| raw/python_library_index.tsv | 63746 | 576 | unchanged |
| raw/python_library_knowledge.tsv | 22933 | 178 | unchanged |
| raw/python_stdlib.tsv | 1812120 | 20233 | unchanged |
| raw/python_thirdparty.tsv | 5181556 | 38692 | unchanged |
| raw/python_turtle_ast.tsv | 15553 | 132 | unchanged |
| raw/runge_kutta_pdf_curated.tsv | 316 | 13 | unchanged |
| raw/rust_library_index.tsv | 4062 | 37 | unchanged |
| raw/rust_std.tsv | 6461085 | 50489 | unchanged |
| raw/rust_thirdparty.tsv | 12890110 | 97342 | unchanged |
| raw/smoothening_pdf_transcription.txt | 429 | 13 | unchanged |
| raw/standard_io_assembly.txt | 34973 | 901 | unchanged |
| raw/stdlib_pdf_transcription.txt | 64312 | 2372 | unchanged |
| raw/topic_index.tsv | 50155 | 458 | unchanged |
| raw/typescript_lib.tsv | 79515 | 777 | unchanged |
| raw/typescript_library_index.tsv | 9215 | 85 | unchanged |
| raw/ultrafast_derivatives_pdf_curated.tsv | 299 | 12 | unchanged |
| raw/ultrafast_values_pdf_curated.tsv | 494 | 23 | unchanged |
| raw/pdf_text/cache.txt | 35393 | 663 | unchanged |
| raw/pdf_text/code_compression.txt | 105299 | 2013 | unchanged |
| raw/pdf_text/dsa.txt | 114639 | 2164 | unchanged |
| raw/pdf_text/fastness_compilation.txt | 8563 | 167 | unchanged |
| raw/pdf_text/pylib.txt | 55378 | 1018 | unchanged |
| raw/pdf_text/runge_kutta.txt | 64238 | 1465 | unchanged |
| raw/pdf_text/ultrafast_derivatives.txt | 78250 | 1462 | unchanged |
| raw/pdf_text/ultrafast_values.txt | 116614 | 2578 | unchanged |
| reports/other_c.tsv | 2494 | 71 | unchanged |
| reports/other_cpp.tsv | 1271 | 24 | unchanged |
| reports/other_fortran.tsv | 0 | 0 | unchanged |
| reports/other_go.tsv | 90 | 1 | unchanged |
| reports/other_java.tsv | 5014 | 96 | unchanged |
| reports/other_javascript.tsv | 7354 | 46 | unchanged |
| reports/other_python.tsv | 207 | 2 | unchanged |
| reports/other_rust.tsv | 9554 | 63 | unchanged |
| reports/other_typescript.tsv | 90 | 1 | unchanged |
| reports/status_counts.tsv | 12156 | 335 | unchanged |

Per-file row counts and statuses are unchanged from the first reading:


| File | Rows | Units | built | subset | stub | blocked | out_of_scope | unmapped | area=other | Top kinds | Largest units |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :--- | :--- |
| c.tsv | 14950 | 169 | 187 | 122 | 0 | 61 | 63 | 14517 | 71 | constant 6406, function 2912, macro 1972, variable 1656 | `elf.h` 3410, `math.h` 1143, `signal.h` 447 |
| c_libraries.tsv | 5 | 4 | 0 | 0 | 0 | 0 | 0 | 5 | 0 | namespace 5 | `owner-documents` 2, `Cephes` 1, `TCC` 1 |
| cpp.tsv | 10339 | 227 | 203 | 8 | 0 | 71 | 7 | 10050 | 24 | method 3105, function 1822, operator 1812, type 919 | `bits/random.h` 452, `cmath` 396, `ranges` 330 |
| cpp_libraries.tsv | 138 | 106 | 0 | 0 | 0 | 0 | 0 | 138 | 6 | namespace 132, template 6 | `owner-documents` 33, `7-Zip` 1, `AMD-LibM` 1 |
| fortran.tsv | 451 | 6 | 0 | 0 | 0 | 0 | 0 | 451 | 0 | intrinsic 262, constant 110, function 69, type 10 | `intrinsic` 262, `ieee_arithmetic` 72, `iso_c_binding` 50 |
| fortran_libraries.tsv | 53 | 45 | 0 | 0 | 0 | 0 | 0 | 53 | 3 | namespace 49, intrinsic 3, constant 1 | `owner-documents` 9, `2DECOMP&FFT` 1, `ARPACK` 1 |
| go.tsv | 16245 | 1295 | 101 | 344 | 0 | 1 | 4467 | 11332 | 0 | constant 6057, method 3215, property 2875, function 2182 | `syscall` 3840, `debug/elf` 1568, `unicode` 295 |
| go_libraries.tsv | 57993 | 3235 | 9 | 10 | 0 | 2 | 0 | 57972 | 1942 | constant 15248, method 15031, variable 10255, function 9131 | `go.opentelemetry.io/otel/semconv/v1.31.0` 2024, `go.opentelemetry.io/otel/semconv/v1.30.0` 1982, `go.opentelemetry.io/otel/semconv/v1.27.0` 1727 |
| java.tsv | 53993 | 184 | 26 | 19 | 1 | 0 | 28164 | 25783 | 96 | method 37654, constant 5198, function 4167, class 2931 | `javax.swing` 4806, `java.awt` 3212, `java.lang` 2481 |
| java_libraries.tsv | 78 | 65 | 0 | 0 | 0 | 0 | 0 | 78 | 17 | namespace 78 | `owner-documents` 14, `Apache-Commons` 1, `Apache-HttpClient` 1 |
| javascript.tsv | 6043 | 452 | 10 | 154 | 0 | 6 | 220 | 5653 | 45 | method 1714, function 1289, constant 1237, variable 746 | `node:http2.constants` 253, `node:constants` 240, `globalThis` 182 |
| javascript_libraries.tsv | 84 | 79 | 0 | 0 | 0 | 0 | 0 | 84 | 2 | namespace 78, variable 6 | `owner-documents` 6, `@inquirer/prompts` 1, `@prisma/client` 1 |
| python.tsv | 20667 | 2090 | 336 | 904 | 34 | 53 | 2256 | 17084 | 1 | method 6760, constant 4172, function 3061, class 2293 | `socket` 512, `os` 402, `posix` 343 |
| python_libraries.tsv | 39446 | 5402 | 35 | 19 | 7 | 1 | 0 | 39384 | 39 | variable 14297, method 11407, class 4595, function 2693 | `more_itertools.more` 182, `more_itertools` 167, `cryptography.x509` 155 |
| rust.tsv | 50487 | 1620 | 58 | 81 | 0 | 5 | 31501 | 18842 | 62 | function 31285, method 12921, struct 1661, constant 1537 | `core::arch::aarch64` 10004, `core::arch::x86_64` 6706, `core::arch::x86` 6536 |
| rust_libraries.tsv | 96592 | 6062 | 98 | 101 | 2 | 9 | 169 | 96213 | 167 | constant 56116, method 12185, function 10548, struct 5549 | `libc::unix::hurd` 2772, `libc::unix::linux_like::android` 2622, `libc::unix::bsd::apple` 2528 |
| topics.tsv | 458 | 14 | 0 | 0 | 0 | 0 | 0 | 458 | 432 | algorithm 453, namespace 5 | `dsa` 263, `ultrafast_values` 50, `code_compression` 38 |
| typescript.tsv | 777 | 115 | 4 | 0 | 0 | 0 | 284 | 489 | 0 | interface 566, namespace 69, property 57, type 36 | `lib.dom` 175, `lib.es5` 119, `lib` 58 |
| typescript_libraries.tsv | 85 | 85 | 0 | 0 | 0 | 0 | 0 | 85 | 0 | namespace 85 | `@inquirer/prompts` 1, `@libsql/client` 1, `@prisma/client` 1 |


## 8. First reading, summarised (paths as they were)

The ledger is a name-level census of 368,884 rows (368,426 language and library rows, 458 topics), 13 columns, built from `raw/` dumps and owner documents, with statuses computed by `status_fill.sh` from exports, tests, checklists, documents and rules. Results then, all still true of the files unless noted:

- Statuses: built 1,067, subset 1,762, stub 44, blocked 209, out_of_scope 67,131, unmapped 298,671; `coverage.md` and `status_counts.tsv` reproduced exactly. Rerunning on `dev` changed 84 rows (1,080 / 1,760 / 38), on e32222aa 29 rows.
- `summary.md` status section shows every row unmapped; `pdf_inventory.tsv` statuses are all unmapped (136 point at built rows); `../migration-plan.md` claims 3,370 done against 2,829 on regeneration; `../language-feature-requests.md` 447 documented rows against 309.
- Weak and wrong `built` mappings (section 6); 1,067 built rows on 628 distinct symbols; 64 built and 66 subset names unrelated to the source leaf; 24 of 44 stub names absent from their module.
- Defects: path-prefix bug in the first mapping pass (161 rows; stripping it moved 19 python rows out of unmapped against the old tree); bogus java unit `extends` (3 rows); 3,688 rust signatures ending in `<`; 227 of 350 `vwhy` phrases with holes; form feeds in `c.tsv`; missing `source=` tags (all of cpp and java, 14,133 rows of c); area labels often wrong; 5% `other` limit exceeded by java_libraries 21.8%, fortran_libraries 5.7%, topics 94%; stale tomllib test sample.
- Clean: no duplicate ids, consistent schema and vocabularies; raw-to-ledger differences explained by merged duplicates (python 6, rust 2, rust_libraries 787) and kind or CR normalisation; every pdf inventory id resolves.
- Contents of `raw/`: toolchain dumps, owner-document lists, and printed LLM chat transcripts (C and OS ABIs, stdio from assembly, ML and math kernels, caching, compression, data structures, HolyC, Python tooling, integrators, automatic differentiation, SIMD functions) with lossy formulas and doubtful assembly; usable as name sources only. No injection attempts seen.

## 9. Decisions for the owner

1. Keep or revert the 56,333 family-level rewrites with no shared name.
2. Whether statuses should be recomputed into the ledger now. Doing so drops built to 0 until the new library has tests the tool can read, and the tools must first be brought to this branch and taught the `$lang: 6` forms.
3. Tighten matching (names must correspond in meaning, and placeholder bodies should not count) before quoting any percentage for the new library.

## Appendix A. Rewritten module paths

| Old reference (relative to vetra/std) | New (relative to vetra/vdk/vre/vlib) | Evidence for the folder | Rows without name moved | Named rows moved |
| :--- | :--- | :--- | ---: | ---: |
| `backend/api` | `stdlib/backend` | same family folder; 3 of 59 old names defined there | 1202 | 0 |
| `backend/workers` | `stdlib/backend` | same family folder; 0 of 252 old names defined there | 9 | 0 |
| `core/algorithms` | `_base/algorithm` | same package name; 393 of 1094 old names defined there | 4490 | 0 |
| `core/algorithms/base/sorted_sequence` | `_base/algorithm/search` | sub-package holding the name | 0 | 7 |
| `core/annotationlib` | `_base/generics` | name only: definition in this package | 0 | 1 |
| `core/clib/text` | `_base/container/string` | name only: definition in this package | 0 | 2 |
| `core/compress` | `_base/encoding` | part file _base/encoding/compress.vtra; 1 of 384 old names defined in the package | 803 | 0 |
| `core/concurrency` | `_base/concurrency` | same package name; 18 of 105 old names defined there | 2102 | 2 |
| `core/data_structures/tree` | `_base/errors` | name only: definition in this package | 0 | 8 |
| `core/errors` | `_base/errors` | same package name; 73 of 899 old names defined there | 416 | 65 |
| `core/errors/diagnostic` | `_base/errors` | name only: definition in this package | 0 | 6 |
| `core/errors/exception` | `_base/re` | name only: definition in this package | 0 | 1 |
| `core/fs` | `_base/fs` | same package name; 18 of 442 old names defined there | 1929 | 4 |
| `core/generic_programming` | `_base/errors` | name only: definition in this package | 0 | 6 |
| `core/hash` | `_base/errors` | name only: definition in this package | 0 | 1 |
| `core/higher_order_functions` | `_base/generics` | 21 of 92 old names defined there (100% of all hits) | 1263 | 0 |
| `core/io` | `_base/stdio` | part file _base/stdio/io.vtra; 51 of 368 old names defined in the package | 1562 | 21 |
| `core/logging_lib` | `_base/diag` | name only: definition in this package | 0 | 7 |
| `core/mem` | `_base/mem` | same package name; 23 of 368 old names defined there | 474 | 0 |
| `core/memory/ops_casting` | `_base/mem` | name only: definition in this package | 0 | 6 |
| `core/os_services` | `_base/os` | name only: definition in this package | 0 | 40 |
| `core/os_services` | `_base/stdio` | name only: definition in this package | 0 | 20 |
| `core/pretty_print` | `_base/encoding` | name only: definition in this package | 0 | 1 |
| `core/regex` | `_base/re` | 20 of 176 old names defined there (100% of all hits) | 7527 | 3 |
| `core/routines` | `_base/routines` | same package name; 17 of 239 old names defined there | 897 | 0 |
| `core/streams` | `_base/streams` | same package name; 5 of 166 old names defined there | 433 | 0 |
| `core/string/methods` | `_base/container/string` | name only: definition in this package | 0 | 2 |
| `core/sync` | `_base/sync` | same package name; 34 of 370 old names defined there | 164 | 0 |
| `core/sync/base` | `_base/sync` | 34 of 353 old names defined there (97% of all hits) | 0 | 2 |
| `core/testing` | `_base/diag` | name only: definition in this package | 0 | 1 |
| `core/time` | `_base/time` | same package name; 23 of 385 old names defined there | 4727 | 7 |
| `core/utilities` | `_base/generics` | name only: definition in this package | 0 | 1 |
| `core/zoneinfo` | `_base/time` | part file _base/time/zoneinfo.vtra; 1 of 82 old names defined in the package | 0 | 3 |
| `crypto/primitives` | `stdlib/crypto` | same family folder; 0 of 347 old names defined there | 2954 | 0 |
| `crypto/secure_transport` | `stdlib/crypto` | same family folder; 2 of 393 old names defined there | 1670 | 0 |
| `db/core` | `stdlib/db` | same family folder; 0 of 186 old names defined there | 36172 | 0 |
| `db/dataframe` | `stdlib/db` | same family folder; 0 of 118 old names defined there | 12 | 0 |
| `db/nosql` | `stdlib/db` | same family folder; 1 of 101 old names defined there | 5795 | 0 |
| `db/orm` | `_base/errors` | name only: definition in this package | 0 | 1 |
| `db/orm` | `stdlib/db` | same family folder; 0 of 376 old names defined there | 2146 | 0 |
| `db/time_series` | `stdlib/db` | same family folder; 0 of 18 old names defined there | 4 | 0 |
| `db/vector_index` | `stdlib/db` | same family folder; 0 of 15 old names defined there | 12 | 0 |
| `devtools/cli` | `stdlib/devtools` | same family folder; 0 of 40 old names defined there | 373 | 0 |
| `devtools/profiler` | `_base/errors` | name only: definition in this package | 0 | 2 |
| `file/archive_bundle` | `stdlib/file` | same family folder; 0 of 68 old names defined there | 363 | 0 |
| `file/csv_tsv` | `stdlib/file` | same family folder; 1 of 42 old names defined there | 263 | 0 |
| `file/geospatial_formats` | `stdlib/file` | same family folder; 0 of 18 old names defined there | 10 | 0 |
| `file/json_jsonl` | `stdlib/file` | same family folder; 1 of 39 old names defined there | 1473 | 0 |
| `file/lakehouse_tables` | `stdlib/file` | same family folder; 0 of 19 old names defined there | 3 | 0 |
| `file/object_store` | `stdlib/file` | same family folder; 0 of 17 old names defined there | 3928 | 0 |
| `file/pdf_docx` | `stdlib/file` | same family folder; 0 of 156 old names defined there | 584 | 0 |
| `file/text_markdown` | `stdlib/file` | same family folder; 0 of 63 old names defined there | 1242 | 0 |
| `file/xml_html` | `stdlib/file` | same family folder; 0 of 75 old names defined there | 1870 | 0 |
| `file/yaml_toml_ini` | `stdlib/file` | same family folder; 0 of 92 old names defined there | 1418 | 0 |
| `graphics_flow/charts` | `stdlib/graphics_flow` | same family folder; 0 of 22 old names defined there | 22 | 0 |
| `graphics_flow/graphics` | `stdlib/graphics_flow` | same family folder; 0 of 126 old names defined there | 590 | 0 |
| `loom/build_deploy` | `stdlib/loom` | same family folder; 0 of 149 old names defined there | 1779 | 0 |
| `math/advanced_math/float` | `stdlib/math` | same family folder; 0 of 246 old names defined there | 15 | 0 |
| `math/linalg/decompositions_solvers` | `stdlib/math` | same family folder; 0 of 11 old names defined there | 4 | 0 |
| `math/linalg/tensors` | `stdlib/math` | same family folder; 0 of 16 old names defined there | 2 | 0 |
| `math/linalg/vectors_matrices` | `stdlib/math` | same family folder; 0 of 31 old names defined there | 20 | 0 |
| `math/math` | `stdlib/math` | same family folder; 3 of 267 old names defined there | 448 | 0 |
| `math/numerics/base` | `stdlib/math` | same family folder; 0 of 66 old names defined there | 204 | 0 |
| `ml_dl/deep_learning` | `stdlib/ml_dl` | same family folder; 0 of 543 old names defined there | 28 | 0 |
| `ml_dl/machine_learning/estimator` | `stdlib/ml_dl` | same family folder; 0 of 16 old names defined there | 30 | 0 |
| `net/message_queue` | `stdlib/net` | same family folder; 0 of 21 old names defined there | 2537 | 0 |
| `net/net` | `stdlib/net` | same family folder; 44 of 1104 old names defined there | 13906 | 13 |
| `net/remote_shell` | `stdlib/net` | same family folder; 0 of 17 old names defined there | 2 | 0 |
| `vetra/std/core/zoneinfo` | `_base/time` | part file _base/time/zoneinfo.vtra; 1 of 82 old names defined in the package | 6 | 0 |

## Appendix B. Module values left unchanged

| Reference left unchanged | Exists on dev | Rows | With a vetra_name | Claimed (built, subset, stub, blocked) | Why no rewrite |
| :--- | :--- | ---: | ---: | ---: | :--- |
| `core/string/methods` | yes, only on dev | 79390 | 141 | 77 | no folder with enough evidence; no old name defined in vlib |
| `core/scalar_dtypes` | yes, only on dev | 39051 | 1 | 0 | no folder with enough evidence; best [('_base/container', 1)] of 668 old names |
| `core/syntax_highlighting` | yes, only on dev | 14981 | 3 | 2 | no folder with enough evidence; no old name defined in vlib |
| `core/os_services` | yes, only on dev | 7829 | 678 | 621 | no folder with enough evidence; best [('_base/stdio', 36), ('_base/os', 20)] of 748 old names |
| `core/debug` | yes, only on dev | 5431 | 10 | 2 | no folder with enough evidence; best [('_base/diag', 1)] of 166 old names |
| `core/data_structures` | yes, only on dev | 4398 | 431 | 27 | no folder with enough evidence; best [('_base/container', 77), ('_base/algorithm', 3)] of 3126 old names |
| `core/testing` | yes, only on dev | 2956 | 98 | 28 | no folder with enough evidence; best [('_base/diag', 2)] of 172 old names |
| `core/generic_programming` | yes, only on dev | 2784 | 27 | 27 | no folder with enough evidence; best [('_base/generics', 17), ('_base/errors', 3)] of 90 old names |
| `core/encoding` | yes, only on dev | 1992 | 19 | 10 | no folder with enough evidence; no old name defined in vlib |
| `core/logging_lib` | yes, only on dev | 1515 | 142 | 82 | no folder with enough evidence; best [('_base/diag', 2)] of 205 old names |
| `core/pretty_print` | yes, only on dev | 1503 | 11 | 0 | no folder with enough evidence; best [('_base/encoding', 1)] of 31 old names |
| `core/interactive_shell` | yes, only on dev | 1490 | 36 | 13 | no folder with enough evidence; no old name defined in vlib |
| `core/serialization_marshal` | yes, only on dev | 1420 | 71 | 71 | no folder with enough evidence; no old name defined in vlib |
| `core/mail_protocols` | yes, only on dev | 839 | 63 | 33 | no folder with enough evidence; no old name defined in vlib |
| `systems/process` | yes, only on dev | 799 | 41 | 18 | family has no folder under vlib |
| `core/native_ffi` | yes, only on dev | 737 | 42 | 10 | no folder with enough evidence; no old name defined in vlib |
| `core/unix_services` | yes, only on dev | 734 | 336 | 334 | no folder with enough evidence; best [('_base/os', 8)] of 321 old names |
| `core/cli_args` | yes, only on dev | 652 | 28 | 28 | no folder with enough evidence; best [('_base/sys', 1)] of 186 old names |
| `core/http_servers` | yes, only on dev | 530 | 139 | 53 | no folder with enough evidence; no old name defined in vlib |
| `core/strings_format` | yes, only on dev | 497 | 5 | 5 | no folder with enough evidence; best [('_base/encoding', 1)] of 251 old names |
| `core/clib` | yes, only on dev | 434 | 134 | 132 | no folder with enough evidence; best [('_base/os', 17), ('_base/container', 1)] of 443 old names |
| `devtools/icecream` | no | 431 | 0 | 0 | no such folder on dev either |
| `devtools/deptry` | no | 420 | 0 | 0 | no such folder on dev either |
| `core/builtins_ref` | yes, only on dev | 340 | 22 | 22 | no folder with enough evidence; no old name defined in vlib |
| `core/lang_services` | yes, only on dev | 335 | 136 | 108 | no folder with enough evidence; best [('_base/ucf', 1)] of 413 old names |
| `core/url_tools` | yes, only on dev | 334 | 113 | 34 | no folder with enough evidence; no old name defined in vlib |
| `core/import_system` | yes, only on dev | 328 | 29 | 19 | no folder with enough evidence; no old name defined in vlib |
| `core/future_typing_annotations` | yes, only on dev | 303 | 24 | 2 | no folder with enough evidence; best [('_base/generics', 1)] of 44 old names |
| `core/hash` | yes, only on dev | 262 | 0 | 0 | no folder with enough evidence; best [('_base/container', 1)] of 210 old names |
| `net/http_client` | no | 248 | 30 | 1 | no such folder on dev either |
| `core/clib/text` | yes, only on dev | 229 | 229 | 229 | no folder with enough evidence; best [('_base/container', 1)] of 110 old names |
| `core/text_locale` | yes, only on dev | 197 | 35 | 20 | no folder with enough evidence; best [('_base/container', 1)] of 141 old names |
| `devtools/tracemalloc_timeit` | no | 153 | 0 | 0 | no such folder on dev either |
| `core/fs` | yes, only on dev | 151 | 151 | 140 | folder has a counterpart `_base/fs`, but these named rows have no matching definition |
| `cache/cache` | yes, only on dev | 125 | 1 | 0 | family has no folder under vlib |
| `core/windows_services` | yes, only on dev | 123 | 116 | 95 | no folder with enough evidence; best [('_base/errors', 1)] of 383 old names |
| `core/identifiers` | yes, only on dev | 121 | 48 | 46 | no folder with enough evidence; no old name defined in vlib |
| `core/hooks` | yes, only on dev | 91 | 2 | 0 | no folder with enough evidence; best [('_base/sys', 2)] of 46 old names |
| `core/clib/system` | yes, only on dev | 81 | 81 | 81 | folder has a counterpart `_base/os`, but these named rows have no matching definition |
| `core/time` | yes, only on dev | 79 | 79 | 51 | folder has a counterpart `_base/time`, but these named rows have no matching definition |
| `devtools/pdb` | no | 77 | 0 | 0 | no such folder on dev either |
| `vetra/std/core/config_readers` | yes, only on dev | 76 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `core/legacy_net_clients` | yes, only on dev | 76 | 16 | 13 | no folder with enough evidence; no old name defined in vlib |
| `core/memory/ops_casting` | yes, only on dev | 71 | 71 | 51 | no folder with enough evidence; best [('_base/mem', 9), ('_base/container', 2)] of 629 old names |
| `core/io` | yes, only on dev | 67 | 67 | 61 | folder has a counterpart `_base/stdio`, but these named rows have no matching definition |
| `core/utilities` | yes, only on dev | 63 | 4 | 4 | no folder with enough evidence; best [('_base/container', 4), ('_base/algorithm', 3)] of 327 old names |
| `core/sys_runtime` | yes, only on dev | 62 | 45 | 27 | no folder with enough evidence; no old name defined in vlib |
| `file/xml_html` | yes, only on dev | 50 | 50 | 9 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `devtools/cprofile` | no | 47 | 0 | 0 | no such folder on dev either |
| `dsa/dsa` | no | 46 | 0 | 0 | no such folder on dev either |
| `core/platform_info` | yes, only on dev | 42 | 32 | 24 | no folder with enough evidence; no old name defined in vlib |
| `net/net` | yes, only on dev | 40 | 40 | 5 | folder has a counterpart `stdlib/net`, but these named rows have no matching definition |
| `core/concurrency` | yes, only on dev | 36 | 36 | 8 | folder has a counterpart `_base/concurrency`, but these named rows have no matching definition |
| `crypto/secure_transport/transport` | yes, only on dev | 31 | 31 | 31 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `existingvetra/std/core/scalar_dtypes` | yes, only on dev | 31 | 0 | 0 | no folder with enough evidence; best [('_base/container', 1)] of 668 old names |
| `core/profiler` | yes, only on dev | 28 | 2 | 0 | no folder with enough evidence; best [('_base/diag', 1)] of 90 old names |
| `core/memory/resources` | yes, only on dev | 25 | 25 | 21 | folder has a counterpart `_base/mem`, but these named rows have no matching definition |
| `math/math` | yes, only on dev | 25 | 25 | 0 | folder has a counterpart `stdlib/math`, but these named rows have no matching definition |
| `core/lint_analysis` | yes, only on dev | 24 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `core/regex` | yes, only on dev | 24 | 24 | 22 | folder has a counterpart `_base/re`, but these named rows have no matching definition |
| `crypto/primitives/hash` | yes, only on dev | 20 | 20 | 20 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `systems/process/host` | yes, only on dev | 19 | 19 | 19 | family has no folder under vlib |
| `core/clib/data` | yes, only on dev | 18 | 18 | 18 | no folder with enough evidence; no old name defined in vlib |
| `core/contextvars` | yes, only on dev | 18 | 18 | 18 | no folder with enough evidence; no old name defined in vlib |
| `devtools/basedpyright` | no | 18 | 0 | 0 | no such folder on dev either |
| `vetra/std/core/sched` | yes, only on dev | 17 | 0 | 0 | no folder with enough evidence; best [('_base/routines', 1)] of 25 old names |
| `systems/daemon` | yes, only on dev | 14 | 14 | 0 | family has no folder under vlib |
| `core/schema_rules` | yes, only on dev | 14 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `graphs/trees_containers` | no | 14 | 0 | 0 | no such folder on dev either |
| `math/numerics/base` | yes, only on dev | 13 | 13 | 1 | folder has a counterpart `stdlib/math`, but these named rows have no matching definition |
| `db/nosql` | yes, only on dev | 13 | 13 | 2 | folder has a counterpart `stdlib/db`, but these named rows have no matching definition |
| `core/higher_order_functions` | yes, only on dev | 10 | 10 | 0 | folder has a counterpart `_base/generics`, but these named rows have no matching definition |
| `vetra/std/core/contextvars` | yes, only on dev | 10 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `vetra/std/core/algorithms/topological` | yes, only on dev | 10 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `core/data_structures/span_view` | yes, only on dev | 8 | 8 | 8 | no folder with enough evidence; no old name defined in vlib |
| `file/archive_bundle` | yes, only on dev | 8 | 8 | 1 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `crypto/secure_transport` | yes, only on dev | 8 | 8 | 0 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `core/data_structures/stack` | yes, only on dev | 7 | 7 | 7 | no folder with enough evidence; no old name defined in vlib |
| `core/annotationlib` | yes, only on dev | 7 | 7 | 4 | no folder with enough evidence; best [('_base/generics', 1)] of 76 old names |
| `core/errors` | yes, only on dev | 7 | 7 | 1 | folder has a counterpart `_base/errors`, but these named rows have no matching definition |
| `crypto/secure_transport/certificate` | yes, only on dev | 6 | 6 | 6 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `net/directory_services` | yes, only on dev | 6 | 6 | 6 | folder has a counterpart `stdlib/net`, but these named rows have no matching definition |
| `vetra/std/core/annotationlib` | yes, only on dev | 6 | 0 | 0 | no folder with enough evidence; best [('_base/generics', 1)] of 76 old names |
| `devtools/debugger` | yes, only on dev | 6 | 6 | 6 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `core/zoneinfo` | yes, only on dev | 6 | 6 | 6 | folder has a counterpart `_base/time`, but these named rows have no matching definition |
| `devtools/terminal_ui` | yes, only on dev | 6 | 6 | 6 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `crypto/core` | yes, only on dev | 5 | 5 | 5 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `db/orm` | yes, only on dev | 5 | 5 | 3 | folder has a counterpart `stdlib/db`, but these named rows have no matching definition |
| `vetra/std/core/html_entities` | yes, only on dev | 5 | 0 | 1 | no folder with enough evidence; no old name defined in vlib |
| `systems/container_images` | yes, only on dev | 5 | 0 | 0 | family has no folder under vlib |
| `crypto/primitives/curve` | yes, only on dev | 4 | 4 | 4 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `math/advanced_math/common` | yes, only on dev | 4 | 4 | 4 | folder has a counterpart `stdlib/math`, but these named rows have no matching definition |
| `crypto/primitives/cipher` | yes, only on dev | 4 | 4 | 4 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `devtools/profiler` | yes, only on dev | 4 | 4 | 4 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `core/user_credentials` | yes, only on dev | 4 | 4 | 2 | no folder with enough evidence; no old name defined in vlib |
| `core/data_structures/tree/cell_access` | yes, only on dev | 4 | 4 | 4 | no folder with enough evidence; no old name defined in vlib |
| `file/text_markdown` | yes, only on dev | 3 | 3 | 3 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `core/config_readers` | yes, only on dev | 3 | 2 | 0 | no folder with enough evidence; no old name defined in vlib |
| `devtools/type_checker` | yes, only on dev | 3 | 3 | 3 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `core/html_entities` | yes, only on dev | 3 | 0 | 0 | no folder with enough evidence; no old name defined in vlib |
| `file/json_jsonl` | yes, only on dev | 3 | 3 | 2 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `core/config_readers/toml_reader` | yes, only on dev | 3 | 3 | 3 | no folder with enough evidence; no old name defined in vlib |
| `db/orm/sql` | yes, only on dev | 3 | 3 | 3 | folder has a counterpart `stdlib/db`, but these named rows have no matching definition |
| `core/data_structures/heap` | yes, only on dev | 2 | 2 | 2 | no folder with enough evidence; no old name defined in vlib |
| `graphics_flow/graphics` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/graphics_flow`, but these named rows have no matching definition |
| `devtools/code_quality` | yes, only on dev | 2 | 2 | 1 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `db/core` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/db`, but these named rows have no matching definition |
| `math/linalg/vectors_matrices` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/math`, but these named rows have no matching definition |
| `devtools/testing` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/devtools`, but these named rows have no matching definition |
| `file/yaml_toml_ini` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `db/vector_index` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/db`, but these named rows have no matching definition |
| `backend/api` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `stdlib/backend`, but these named rows have no matching definition |
| `core/algorithms/base/iterator` | yes, only on dev | 2 | 2 | 2 | folder has a counterpart `_base/algorithm`, but these named rows have no matching definition |
| `net/message_queue` | yes, only on dev | 1 | 1 | 1 | folder has a counterpart `stdlib/net`, but these named rows have no matching definition |
| `core/mem` | yes, only on dev | 1 | 1 | 0 | folder has a counterpart `_base/mem`, but these named rows have no matching definition |
| `core/sync` | yes, only on dev | 1 | 1 | 0 | folder has a counterpart `_base/sync`, but these named rows have no matching definition |
| `file/csv_tsv` | yes, only on dev | 1 | 1 | 1 | folder has a counterpart `stdlib/file`, but these named rows have no matching definition |
| `core/compress` | yes, only on dev | 1 | 1 | 0 | folder has a counterpart `_base/encoding`, but these named rows have no matching definition |
| `crypto/primitives/cipher/aes` | yes, only on dev | 1 | 1 | 1 | folder has a counterpart `stdlib/crypto`, but these named rows have no matching definition |
| `core/sync/lazy` | yes, only on dev | 1 | 1 | 1 | no folder with enough evidence; no old name defined in vlib |

`vhint=` values without a verified counterpart were left unchanged as well.

## Appendix C. Built and subset rows by old module against the new library

| Old module | built+subset rows | of them built | Moved to a new path | Name defined in vlib but not accepted | Name not defined in vlib | Folder counterpart |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| core/os_services | 681 | 68 | 60 | 0 | 621 | - |
| core/unix_services | 334 | 59 | 0 | 0 | 334 | - |
| core/clib/text | 231 | 211 | 2 | 0 | 229 | - |
| core/fs | 131 | 71 | 2 | 0 | 129 | _base/fs |
| core/lang_services | 97 | 8 | 0 | 0 | 97 | - |
| core/windows_services | 95 | 92 | 0 | 0 | 95 | - |
| core/logging_lib | 87 | 14 | 7 | 0 | 80 | - |
| core/clib/system | 81 | 64 | 0 | 0 | 81 | _base/os |
| core/io | 79 | 21 | 20 | 0 | 59 | _base/stdio |
| core/string/methods | 77 | 52 | 0 | 0 | 77 | - |
| core/serialization_marshal | 71 | 2 | 0 | 0 | 71 | - |
| core/time | 58 | 57 | 7 | 0 | 51 | _base/time |
| core/memory/ops_casting | 57 | 51 | 6 | 0 | 51 | - |
| core/http_servers | 53 | 4 | 0 | 0 | 53 | - |
| core/identifiers | 46 | 18 | 0 | 0 | 46 | - |
| core/url_tools | 34 | 0 | 0 | 0 | 34 | - |
| core/mail_protocols | 31 | 0 | 0 | 0 | 31 | - |
| core/generic_programming | 30 | 6 | 6 | 4 | 20 | - |
| core/cli_args | 28 | 6 | 0 | 0 | 28 | - |
| core/testing | 27 | 3 | 1 | 0 | 26 | - |
| core/sys_runtime | 27 | 1 | 0 | 0 | 27 | - |
| core/errors | 26 | 24 | 25 | 0 | 1 | _base/errors |
| crypto/secure_transport/transport | 25 | 0 | 0 | 0 | 25 | stdlib/crypto |
| core/platform_info | 23 | 2 | 0 | 0 | 23 | - |
| core/builtins_ref | 22 | 0 | 0 | 0 | 22 | - |
| core/memory/resources | 21 | 20 | 0 | 0 | 21 | _base/mem |
| crypto/primitives/hash | 20 | 17 | 0 | 0 | 20 | stdlib/crypto |
| core/text_locale | 20 | 20 | 0 | 0 | 20 | - |
| core/clib/data | 18 | 18 | 0 | 0 | 18 | - |
| net/net | 18 | 0 | 13 | 0 | 5 | stdlib/net |
| core/contextvars | 18 | 17 | 0 | 0 | 18 | - |
| systems/process | 18 | 7 | 0 | 0 | 18 | - |
| core/data_structures | 16 | 1 | 0 | 0 | 16 | - |
| core/regex | 15 | 0 | 2 | 0 | 13 | _base/re |
| core/interactive_shell | 13 | 2 | 0 | 0 | 13 | - |
| core/legacy_net_clients | 13 | 4 | 0 | 0 | 13 | - |
| systems/process/host | 12 | 11 | 0 | 0 | 12 | - |
| core/native_ffi | 10 | 4 | 0 | 0 | 10 | - |
| core/encoding | 10 | 0 | 0 | 0 | 10 | - |
| core/import_system | 10 | 8 | 0 | 0 | 10 | - |
| core/concurrency | 10 | 3 | 2 | 0 | 8 | _base/concurrency |
| file/xml_html | 9 | 2 | 0 | 0 | 9 | stdlib/file |
| core/zoneinfo | 9 | 9 | 3 | 0 | 6 | _base/time |
| core/data_structures/span_view | 8 | 8 | 0 | 0 | 8 | - |
| core/data_structures/tree | 8 | 8 | 8 | 0 | 0 | - |
| core/data_structures/stack | 7 | 7 | 0 | 0 | 7 | - |
| core/algorithms/base/sorted_sequence | 7 | 5 | 7 | 0 | 0 | _base/algorithm |
| crypto/secure_transport/certificate | 6 | 5 | 0 | 0 | 6 | stdlib/crypto |
| net/directory_services | 6 | 5 | 0 | 0 | 6 | stdlib/net |
| core/strings_format | 5 | 2 | 0 | 0 | 5 | - |
| core/utilities | 5 | 4 | 1 | 0 | 4 | - |
| core/annotationlib | 5 | 5 | 1 | 0 | 4 | - |
| crypto/primitives/curve | 4 | 4 | 0 | 0 | 4 | stdlib/crypto |
| math/advanced_math/common | 4 | 4 | 0 | 0 | 4 | stdlib/math |
| crypto/primitives/cipher | 4 | 4 | 0 | 0 | 4 | stdlib/crypto |
| core/data_structures/tree/cell_access | 4 | 4 | 0 | 0 | 4 | - |
| crypto/core | 3 | 0 | 0 | 0 | 3 | stdlib/crypto |
| file/text_markdown | 3 | 0 | 0 | 0 | 3 | stdlib/file |
| core/config_readers/toml_reader | 3 | 3 | 0 | 0 | 3 | - |
| db/orm/sql | 3 | 1 | 0 | 0 | 3 | stdlib/db |
| core/data_structures/heap | 2 | 2 | 0 | 0 | 2 | - |
| db/nosql | 2 | 0 | 0 | 0 | 2 | stdlib/db |
| graphics_flow/graphics | 2 | 0 | 0 | 0 | 2 | stdlib/graphics_flow |
| file/json_jsonl | 2 | 2 | 0 | 0 | 2 | stdlib/file |
| core/user_credentials | 2 | 1 | 0 | 0 | 2 | - |
| db/core | 2 | 2 | 0 | 0 | 2 | stdlib/db |
| core/sync/base | 2 | 2 | 2 | 0 | 0 | _base/sync |
| math/linalg/vectors_matrices | 2 | 2 | 0 | 0 | 2 | stdlib/math |
| core/future_typing_annotations | 2 | 2 | 0 | 0 | 2 | - |
| core/syntax_highlighting | 2 | 0 | 0 | 0 | 2 | - |
| file/yaml_toml_ini | 2 | 0 | 0 | 0 | 2 | stdlib/file |
| db/vector_index | 2 | 2 | 0 | 0 | 2 | stdlib/db |
| core/algorithms/base/iterator | 2 | 2 | 0 | 0 | 2 | _base/algorithm |
| net/message_queue | 1 | 1 | 0 | 0 | 1 | stdlib/net |
| math/numerics/base | 1 | 0 | 0 | 0 | 1 | stdlib/math |
| file/csv_tsv | 1 | 1 | 0 | 0 | 1 | stdlib/file |
| core/pretty_print | 1 | 0 | 1 | 0 | 0 | - |
| core/errors/exception | 1 | 1 | 1 | 0 | 0 | _base/errors |
| crypto/primitives/cipher/aes | 1 | 0 | 0 | 0 | 1 | stdlib/crypto |
| core/sync/lazy | 1 | 1 | 0 | 0 | 1 | - |
