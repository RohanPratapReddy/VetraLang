# Standard library ledger

The ledger is the machine readable list of every public name of the standard libraries of C, C++, Java, Python, Rust, Go, JavaScript, TypeScript and Fortran, plus the public API of the third party libraries that the owner documents name. Completeness of the Vetra migration is the share of ledger rows whose status is `built`.

## Library location

The Vetra library now lives in `vetra/vdk/vre/vlib/_base` and `vetra/vdk/vre/vlib/stdlib`. A `vetra_module` value that starts with `_base/` or `stdlib/` (also in `vhint=` notes and in `pdf_inventory.tsv`) is a package folder relative to `vetra/vdk/vre/vlib`. Only references with a verified counterpart there were rewritten: a named row when that package defines `vetra_name`, a row without a name when the folder is the same family or package. Every other `vetra_module` value is a former path relative to `vetra/std` without a verified counterpart; that tree exists on branch `dev`, not beside the new library.

Not moved, because no counterpart exists: the `test` column (relative to `vetra/tests/stdlib`, branch `dev` only), the ledger tools (`vetra/platform/vdk/tools/std_ledger/`) and their tests (`vetra/tests/tools/`), also branch `dev` only. The commands below therefore run on `dev`, and the tools there still default to `vetra/std` and `vetra/tests/stdlib`.

The `status`, `test` and `vstat=` values were computed against the former `vetra/std` tree and have not been rewritten. A rewritten `vetra_module` does not mean that the status holds for the new library.

## Files

| File | Content |
| :--- | :--- |
| `<language>.tsv` | rows of the language standard library (language keys: `c`, `cpp`, `java`, `python`, `rust`, `go`, `javascript`, `typescript`, `fortran`) |
| `<language>_libraries.tsv` | rows of the third party libraries of that language (same columns; unit = `<library>` or `<library>.<module>` (Python and Go: the import path, Rust: `<crate>::<module>`) |
| `raw/<language>_*.tsv` | raw dumps produced by the reference toolchains (committed data; the ledger builders read only these) |
| `pdf_inventory.tsv` | one row per library, module, package, header, class family and function group named in the owner documents, with the ledger id that covers it |
| `raw/stdlib_pdf_transcription.txt` | page by page transcription of the image only owner document (`page`, `name`, `ecosystem`, `kind`) |
| `topics.tsv` | rows (language `topic`) for algorithm families and tools named in the owner documents that belong to no language library |
| `summary.md` | row counts (language, unit, area, kind, share of `other`) |

## Row format

UTF-8, tab separated, header line, one row per line:

`id	language	unit	name	kind	signature	arity	area	vetra_module	vetra_name	status	test	notes`

* `id` = `<lang>:<unit>:<name>` with `#<n>` appended from the second row of the same unit and name on (`#2`, `#3`, ...: overloads, same name with another kind or signature). Ids are stable, never reused. The ledger is append only: a regeneration keeps every existing row and its order and appends rows with new ids at the end.
* `unit` = module, package, class or interface that owns the name (Python `os.path`, `builtins.str`; Go `net/http`, `net/http.Client`; Rust `std::vec::Vec`; JavaScript `Array.prototype`, `node:fs`).
* `kind` in: function, method, class, struct, type, typedef, enum, enumerator, constant, variable, macro, template, operator, trait, namespace, intrinsic, iterator, algorithm, container, property, decorator, exception, interface. A module, package, crate or library itself is a `namespace` row whose unit and name are its own path.
* `signature` = declaration text on one line. `arity` = number of parameters when known (empty otherwise).
* `area` in the controlled vocabulary: text, strings, numbers, math, random, time, files, os, processes, threads, async, sync, memory, containers, algorithms, iterators, functional, io, streams, formatting, regex, encoding, serialization, compression, crypto, hashing, net, http, db, sql, unicode, locale, errors, reflection, types, testing, logging, cli, terminal, graphics, audio, image, ml, linalg, signals, ffi, build, other. Additions are recorded in the section "Area additions" below. Areas are computed by `vetra/platform/vdk/tools/std_ledger/area_rules.table` (first matching row wins; target at most 5 percent `other`).
* `vetra_module`, `vetra_name`, `test` start empty; `status` starts `unmapped`. Later statuses: `built`, `subset`, `stub`, `blocked`, `out_of_scope` (reason in `notes`).
* `notes` = `source=...` plus free text. Source tags: `source=cpython-introspection`, `source=go-doc`, `source=rustdoc-html`, `source=node-introspection`, `source=standard-knowledge-unverified`, `source=library-knowledge-unverified`, `source=crate-source-scan`, `source=go-module-cache`, `source=python-introspection`.

## Raw dump format

`unit<TAB>name<TAB>kind<TAB>signature<TAB>arity<TAB>notes` (six columns, no header). `sh vetra/platform/vdk/tools/std_ledger/ledger_build.sh <language> <raw files...> [-o OUT]` sorts, deduplicates, classifies and extends the ledger file (default `docs/std/ledger/<language>.tsv`).

## Area additions

No area was added to the vocabulary above.

## Tool versions and sources of this host

Recorded when the raw dumps were produced:

| Language | Source | Version |
| :--- | :--- | :--- |
| Python | `python3` introspection of `sys.stdlib_module_names` (every module imported in a subprocess with a 40 s timeout, failures kept as rows with an `import failed` note) plus the AST scan of `turtle.py` and knowledge rows for the modules that are not installed on this host (tkinter family, Windows modules) | CPython 3.14.4 |
| Go | `go/doc` over `go list std` (no `internal`, `vendor`, `cmd`), GOOS linux plus the names that exist only for windows or darwin (note `platform=`) | go1.26.8 |
| Rust | rustdoc HTML of the installed `rust-docs` component (std, core, alloc, proc_macro); the `rust-src` component is not installed | rustc 1.98.1 |
| JavaScript | `node` introspection: globalThis, constructors, prototypes, namespaces, every `require('module').builtinModules` entry | node v24.21.0 |
| TypeScript | the `tsc` compiler and every `lib.*.d.ts` file are absent from this host; rows come from the standard knowledge of the lib files and are flagged `source=standard-knowledge-unverified` | none |

## Reproduction

The raw dumps are produced by private oracle programs run outside the repository (Python, Go and Node introspection, command lines below) and by the repository tools of `vetra/platform/vdk/tools/std_ledger/`.

* Python: `python3 -I pyoracle.py walk <root>` lists the submodules of a root module (pkgutil walk), `python3 -I pyoracle.py dumproot <module> <root>` prints the raw rows of one module (public names: `__all__` or no leading underscore; functions with `inspect.signature`; classes with the public members of their own namespace; exceptions, enums, constants). Every module runs in its own process (`timeout 40`, `-I`, stdin from `/dev/null`, `BROWSER=true`, `DISPLAY` unset), roots = `sys.stdlib_module_names` without private names, output sorted and deduplicated into `raw/python_stdlib.tsv`.
* Go: one `go/doc` program called as `goor <import path> <directory> [note]` for every package of `go list std`.
* JavaScript: `node --no-warnings jsoracle.js globals` and `node --no-warnings jsoracle.js modules`.
* Rust: `sh extract_rust_docs.sh` (repository tool).
* Builders: `build_python.sh`, `build_go.sh`, `build_rust.sh`, `build_javascript.sh`, `build_typescript.sh` in `vetra/platform/vdk/tools/std_ledger/` call `ledger_build.sh` on the committed raw files; running a builder twice yields identical files.

## C, C++, Java and Fortran ledgers (extractors of `vetra/platform/vdk/tools/std_ledger/`)

| Language | Source | Version on this host |
| :--- | :--- | :--- |
| C | one translation unit per header of `c_headers.list` (ISO C23 headers, POSIX headers, glibc headers): `clang -std=gnu23 -D_GNU_SOURCE -fsyntax-only -Xclang -ast-dump` (declarations: `ast_decls.awk`) and `gcc -std=gnu23 -D_GNU_SOURCE -dD -E` (macros: `macros.awk`); a name that is declared in an internal include file belongs to the public header that `c_owners.table` names, else to the first header of the list that reaches it; one row per name, kind and signature | clang 21.1.8, gcc 15.2.0, glibc 2.43 |
| C++ | one translation unit that includes every header of `cpp_headers.list`: `clang++ -std=c++26 -fsyntax-only -Xclang -ast-dump` (namespace `std` and the global `operator new` and `operator delete`; public members of classes and templates; unit = declaring header) and `g++ -std=gnu++26 -dD -E` (macros defined below the libstdc++ header directory, plus the predefined `__cplusplus` and `__cpp_*`) | clang 21.1.8, g++ 15.2.0, libstdc++ 15.2.0 |
| Java | `java --list-modules`, `java --describe-module <m>` (unqualified `exports` lines), `jimage list <JAVA_HOME>/lib/modules`, `javap -protected -constants --module <m> <classes>` of the exported packages of every `java.*` module (the `jdk.*` modules are not part of the Java SE API and are not listed); unit = package, name = `Outer.Inner.member`, constructors `Class.<init>`; raw lists in `raw/java_exports.txt` and `raw/java_classes.txt` | OpenJDK 25.0.5.1 |
| Fortran | `fortran_intrinsics.table`: the intrinsic procedures of Fortran 2018 chapter 16 and the Fortran 2023 additions, the specific names, and the intrinsic modules `iso_fortran_env`, `iso_c_binding`, `ieee_arithmetic`, `ieee_exceptions`, `ieee_features`; no Fortran toolchain exists on the host, every row has `source=standard-knowledge-unverified` | none |

Rules of the extractors: names that start with an underscore are implementation names and are not listed (exceptions: the standard-mandated macros `__cplusplus`, `__cpp_*`, `__STDC_*`); C struct and union members are rows `struct <tag>.<member>` (kind `variable`, note `field`); C struct, union and enum names carry their keyword (`struct stat`); implicit declarations, class template specializations and explicit or implicit instantiations are skipped; C++ deduction guides, hidden friends and explicit specializations of class templates are not extracted yet (known gaps). The unit of a C row is the header; the notes carry `origin=iso|posix|glibc`.

### Kind additions

The owner documents on libc add the kinds `header` (a header or include file, unit `c-headers`, name `<stdio.h>`), `abi_rule` (a register convention, trap instruction, error-return convention or ABI difference), `syscall` (a numbered kernel entry of an operating system) and `asm_sequence` (the instruction sequence of a function on one architecture). They live only in the units listed below; `library` rows are `namespace` rows of the unit `c-libraries`.

### Units of the owner documents (all rows carry `source=pdf:<document id>` in the notes)

| Unit | Content |
| :--- | :--- |
| `c-headers`, `c-libraries` | headers and libraries named by the documents |
| `glibc-internal` | `struct _IO_FILE`, `_IO_FILE_plus`, `_IO_jump_t`, their fields with the x86_64 offsets, flags, `malloc_chunk`, `malloc_state`, `main_arena`, tcache, `PTR_MANGLE`, `__va_list_tag` |
| `bsd-libc`, `darwin-libsystem`, `windows-ucrt`, `windows-nt-native`, `linux-syscall` | OS specific libc surface named by the documents (`struct __sFILE`, `_iobuf`, `__psynch_*`, `_umtx_op`, `Nt*`, futex, thread constants) |
| `<os>-<arch>-abi` (`linux`, `bsd`, `darwin`, `windows-nt` x `x86`, `x86_64`, `aarch64`, `riscv64`, `ppc64le`, `mips64`, `s390x`) | `abi_rule` rows (trap instruction, syscall number register, argument registers, return register, error indicator, calling conventions) and `syscall` rows (number or encoding of a kernel entry and the libc function that uses it) |
| `os-kernel-abi` | the four kernel syscall classes (Linux with vDSO, BSD, Darwin XNU, Windows NT) |
| `<os>-<arch>-libc` | `asm_sequence` rows: instruction sequences of libc functions per architecture (`fgetc` fast path, `abs`, `div`, `memcpy`, `strlen`, `stdbit.h`, `math.h`, `setjmp`, atomics) |
| `<os>-<arch>-stdio` | `asm_sequence` rows: the assembly programs of the standard-io-assembly document (printf and scanf through libc, raw read, write and exit, a printf without libc, file I/O, Windows x64 against System V) |
| `cuda-runtime`, `nccl`, `libibverbs`, `ml-frameworks`, `openmp`, `x86-intrinsics`, `darwin-libsystem`, `pdf-referenced` | names of the document `all clibs` that are not in a C header (CUDA, NCCL, InfiniBand verbs, PyTorch and TensorFlow C++ APIs, OpenMP, immintrin; `pdf-referenced` = example code symbols and other named items) |

### Inventory of the libc owner documents

`pdf_inventory.tsv` has one row per item (function, struct, type, macro, header, library, OS API) of the documents `libc_on_diff_os_kernels`, `all_clibs` and `standard_io_assembly`; `ledger_id` points to the row of `c.tsv` (or `cpp.tsv`) that covers it. The page texts are committed as `raw/libc_on_diff_os_kernels.txt`, `raw/all_clibs.txt` and `raw/standard_io_assembly.txt` (output of `pdftotext -layout` on the owner documents; the form feed separates the pages). `gen_pdf_inventory.sh` scans the texts (`pdf_scan.awk`, stop list `pdf_stoplist.table`), adds the hand-written tables (`pdf_*.table`, expanded by `extract_pdf_tables.sh`) and the rows of the items that no extracted row names (`raw/extra_c.tsv`), merges them into `c.tsv` (append only) and appends the inventory rows. `check_pdf_inventory.sh` fails when a row has no valid ledger id or when an independent regex scan of a text finds a name that the inventory lacks (it prints the counts found and covered; target 100 percent).

### Regeneration

```sh
sh vetra/platform/vdk/tools/std_ledger/std_ledger.sh all        # c cpp java fortran (about 5 minutes: the C++ translation unit and javap dominate)
sh vetra/platform/vdk/tools/std_ledger/gen_pdf_inventory.sh     # pdf extras into c.tsv and pdf_inventory.tsv
sh vetra/platform/vdk/tools/std_ledger/map_names.sh c cpp java fortran   # first mapping pass (vetra_module, vetra_name on exact names)
sh vetra/platform/vdk/tools/std_ledger/summary.sh               # summary.md
sh vetra/tests/tools/std_ledger_test.sh                         # tests
```

Reports of the rows with area `other` are written to `reports/other_<language>.tsv` by `std_ledger.sh`. Extending `area_rules.table` and running the extractor again refreshes nothing in existing rows (the builder keeps them), so area changes of existing rows are made by deleting the ledger file of the language before the run only while no vetra column is filled; afterwards by a one-off script.

## Python, Go, Rust, JavaScript, TypeScript and the third party libraries

Rows: `python.tsv`, `go.tsv`, `rust.tsv`, `javascript.tsv`, `typescript.tsv` (language standard libraries, built by `build_python.sh`, `build_go.sh`, `build_rust.sh`, `build_javascript.sh`, `build_typescript.sh`), `<language>_libraries.tsv` and `topics.tsv` (built by `build_libraries.sh`). The ids of all files are unique across the directory.

### Sources of the language ledgers

| Language | Raw files (`raw/`) | Notes |
| :--- | :--- | :--- |
| Python | `python_stdlib.tsv` (CPython introspection of every stdlib module, 3.14.4), `python_turtle_ast.tsv` (AST scan of `turtle.py`: tkinter is not installed on this host), `python_knowledge.tsv` (tkinter family and the Windows only modules `msvcrt`, `winreg`, `winsound`, `nt`: `source=standard-knowledge-unverified`) | builtin types are the classes of the module `builtins` (`builtins.str`, `builtins.list`, ...); dunder names are not listed |
| Go | `go_std.tsv` (`go/doc` over `go list std`; linux names plus the names that exist only for windows or darwin with `platform=` in the notes; `builtin` read from `builtin/builtin.go`) | struct fields are `property` rows, interface methods `method` rows |
| Rust | `rust_std.tsv` (rustdoc HTML of the installed `rust-docs` component: crates `std`, `core`, `alloc`, `proc_macro`; `core::arch` pages are listed by name only; the hidden module `core_arch` is skipped) | the `rust-src` component is not installed; unit `std::vec::Vec` holds the inherent methods, associated constants, variants and fields of `Vec`; trait implementations are not rows (their methods are rows of the trait); `unstable` marks items of the nightly API shown by rustdoc |
| JavaScript | `javascript_node.tsv` (node v24.21.0: globalThis, every constructor with static and `prototype` members, namespaces such as `Intl`, `WebAssembly`, `Reflect`, `Atomics`, all `require('module').builtinModules` entries), `javascript_web_knowledge.tsv` (browser only names of the owner documents: `source=standard-knowledge-unverified; not present in node`) | `Temporal` is not present in this node; accessor properties are listed without being read |
| TypeScript | `typescript_lib.tsv` (utility types, lib interfaces and type aliases per `lib.*` file, protocol interfaces, decorator contexts, the `lib` option names) | `tsc` and every `lib.*.d.ts` are absent from this host: all rows are `source=standard-knowledge-unverified`; JavaScript runtime values are not repeated (see `javascript.tsv`); the DOM libraries are listed by their main interface names only |

### Libraries ledgers

`<language>_libraries.tsv` holds the public API of the third party libraries named in the owner documents, as far as it could be extracted on this host, and one index row per named library whose API could not be extracted:

* Python: the installed libraries (`requests`, `urllib3`, `certifi`, `click`, `rich`, `packaging`, `idna`, `boto3`, `botocore`, `attrs`, `jmespath`, `dateutil`, `more_itertools`, `jinja2`, `cryptography`, `OpenSSL`, `pyasn1`, `markdown_it`, `pygments`, `yaml`, `setuptools`, `wheel`, `jwt`, `typing_extensions`, `configobj`, `s3transfer`) by introspection (`source=python-introspection; library=<pip name>`, unit = import path of the module); the API named in the documents `cache`, `runge_kutta` and `ultrafast_derivatives` for `cachetools`, `diskcache`, `requests_cache`, `aiocache`, `transformers` (Cache classes), `scipy.integrate`, `scipy.linalg`, `jax` (`source=library-knowledge-unverified; owner-document`).
* Go: the modules of `~/go/pkg/mod` that the documents name (`cobra`, `pflag`, `testify`, `chi`, `pgx`, `go-redis`, `logrus`, `kafka-go`, `go-cmp`, `zap`, `connect-go`, `grpc-go`, `protobuf`, `yaml.v3`, `golang.org/x/crypto`, `golang.org/x/net`, `golang.org/x/sync`, `opentelemetry-go`, `color`) with `go/doc` (`source=go-module-cache; library=<name>`, unit = import path).
* Rust: the crates of `~/.cargo/registry/src` that the documents name (about 70 crates) by the source scan `extract_rust_crate.sh` (`pub` items and inherent or trait methods; `source=crate-source-scan`; an approximation: `cfg` gating and macro generated items are not seen; `windows`, `windows-sys` are index rows only).
* Every other named library: one `namespace` row (unit = name = library name, `source=library-knowledge-unverified; api=index-only`). The API of these libraries is not on this host; extending them means adding raw rows (`raw/<language>_library_index.tsv` is generated, add API rows in a new raw file and list it in `build_libraries.sh`).
* `topics.tsv` (language `topic`): algorithm families and tools of the owner documents that belong to no language library (unit = document id for algorithm families, unit = name for tools and for libraries of Julia and of no listed language).

### Mapping pass and inventory

* `map_vetra.sh <ledger files>` fills `vetra_module` (and `vetra_name` where the Python-to-Vetra table of the module doc or the `$export` list of the module names the function) from `docs/std/core/stdlib-coverage.md` (Python module to code folder, function module table of the libraries) and `area_modules.table` (area to default module). `status` stays `unmapped`; the exact status is computed by a later tool.
* `build_pdf_inventory.sh` writes the rows of `pdf_inventory.tsv` for the documents `stdlib`, `pylib`, `cache`, `dsa`, `runge_kutta`, `code_compression`, `ultrafast_values`, `ultrafast_derivatives`, `fastness_compilation`, `smoothening` (names: `collect_pdf_names.sh`; text documents: `scan_pdf_text.sh` over `raw/pdf_text/<id>.txt` plus the curated lists `raw/<id>_pdf_curated.tsv`; image only documents: `raw/stdlib_pdf_transcription.txt`, `raw/smoothening_pdf_transcription.txt`). Every row carries `lang=<ecosystem>` in the notes.
* `check_pdf_inventory.sh` fails when an inventory row has no existing ledger id or when a name found by the independent scans is missing from the inventory.

### Regeneration order

```sh
sh vetra/platform/vdk/tools/std_ledger/build_python.sh      # likewise build_go.sh build_rust.sh build_javascript.sh build_typescript.sh
sh vetra/platform/vdk/tools/std_ledger/build_libraries.sh   # <language>_libraries.tsv and topics.tsv
sh vetra/platform/vdk/tools/std_ledger/map_vetra.sh docs/std/ledger/python.tsv ...   # first mapping pass
sh vetra/platform/vdk/tools/std_ledger/build_pdf_inventory.sh
sh vetra/platform/vdk/tools/std_ledger/check_pdf_inventory.sh
sh vetra/tests/tools/std_ledger_langs_test.sh
```

## Status tool (status, vetra_module, vetra_name, test)

`status`, `vetra_module`, `vetra_name`, `test` and the segments `vstat=`, `vwhy=`, `vhint=`, `vname=` of `notes` are written only by `vetra/platform/vdk/tools/std_ledger/status_fill.sh` (awk: `status_fill.awk`; indexes: `status_defs.awk`, `status_gaps.awk`, `status_tests.awk`, `status_docmap.awk`; table: `out_of_scope.table`). The step reads each ledger twice, rewrites it in place and keeps the rows, their order and their ids; the result is a function of the committed inputs only (never of the previous statuses), so a second run gives identical files (`status_fill.sh [-n] [-s STD] [-t TESTS] [-d DOCS] [files]`, about two minutes for all ledgers; `-n` prints the counts without writing; afterwards `status_report.sh` writes `coverage.md` and `reports/status_counts.tsv`).

### Evidence, in order

| Tier | Source | Result |
| :--- | :--- | :--- |
| export | a definition (`$fn`, `$const`, `$struct`, `$enum`, `$trait`, `$static`, enumerator) of a part file of the library tree (committed statuses: the former `vetra/std/**`; the library now: `vetra/vdk/vre/vlib/_base` and `vetra/vdk/vre/vlib/stdlib`), found under a candidate name; it is exported when its module (nearest folder with a `vpi.vtra`) says `$export: $all`, lists the name in `$export: { ... }`, or has no export list | `built` when a file of the former test tree `vetra/tests/stdlib/**` (branch `dev` only) (`.vtra`, `.table`) mentions the name (column `test` = that file; the file of the tests folder named like the module is preferred), else `subset` with `vstat=export-no-test`; a definition that the explicit export list omits is at most `subset` (`vstat=defined-not-exported[-no-test]`); a body of at most six lines that names `NOT_IMPLEMENTED` is a registered stub: `stub` (`vstat=export-stub`) |
| checklist | the per-name tables of the `GAPS.md` files (`status_gaps.awk`: names in backticks, the status cell of the row switched by the words done, subset, stub, blocked, blocked-by-*, not built, out of scope inside the notes) | name with a definition: `stub` when the checklist says stub, `subset` when it says subset and the test exists; name without a definition: `stub`, `blocked`, or `out_of_scope` (`vstat=gaps-<status>`, the phrase around the name is kept in `vwhy=`); `done` without a definition proves nothing and is ignored |
| documents | mapping tables of `docs/std/**/*.md` whose header names a source language and Vetra (`status_docmap.awk`); rows carrying `stub` or `blocked` give that status when nothing stronger exists (`vstat=doc-stub`); a Vetra name taken from such a table counts as evidence only with an export hit, and outside Python only up to `subset` (`vstat=export-via-doc-table`) | |
| rule | `out_of_scope.table` (language, unit, name, area, notes regexes; reason in `vstat=rule-oos:<reason>`): GUI toolkits, class loading, service providers, dynamic evaluation, reflection (area `reflection`), browser only names, vendor intrinsics, proc macros; applies only to rows without any evidence above | `out_of_scope` |
| none | | `unmapped` |

A name hit is never taken from normalization alone: normalization proposes candidates, a candidate counts only when the definition index (or a checklist) contains it. Ambiguity (the same qualified name defined in several modules) is noted as `amb=<n>` in `vstat`.

### Candidate names (normalization rules)

For a row with language `L`, unit `U`, name `N` (leading `std::`, `struct`, `union`, `enum`, template arguments and parameter lists removed, `<init>` read as `new`), `leaf` = last component of `N` (split at `.` and `::`), `parent` = the component before it, or the last component of the unit when `N` has one component; `snake(x)` = lower case with `_` before an upper case letter that follows a lower case letter or digit (`indexOf` gives `index_of`, `HTTPServer` gives `http_server`).

* qualified candidates, searched in every module: the name of the doc mapping table of the row, `snake(parent)_snake(leaf)` (Java `String.indexOf` gives `string_index_of`), `snake(unit with . / :: as _)_snake(leaf)` (Python `os.path.join` gives `os_path_join`), `c_<snake(leaf)>` for C and C++ (`strlen` gives `c_strlen`; constants also `C_<leaf>`), upper case forms of these for constants, macros, enumerators and variables, and the `vetra_name` of the first mapping pass for Python rows;
* plain candidates, searched only in the hint modules (never for members of a class, whose bare names `get`, `len`, `insert` are ambiguous): `leaf`, `snake(leaf)`, upper case for constants, and the `vetra_name` of the first mapping pass for non-Python rows. Hint modules: the module of the first mapping pass (`vetra_module` as found, kept in `vhint=` when the tool replaces it), and the module that most rows of the same unit hit through a qualified candidate;
* for hint modules the dominant name prefix of the module (`enc` in `core/encoding`: at least three functions and 40 percent of them) is tried in front of every candidate (`b64_encode` gives `enc_b64_encode`).

### Notes written by the tool

`vstat=<evidence>` (see above), `vwhy=<phrase>` (blocked, stub and documented subset rows), `vhint=<module>` (the module of the first mapping pass when the row now names another one; `-` = empty), `vname=<name>` (the first pass `vetra_name` when it was replaced). Other notes (`source=...`, `map=...`) are untouched.

### Reports

* `coverage.md`: per language and scope, per language and area, top 50 units by unmapped rows, rows claimed per Vetra module (`status_report.sh`). Percent = (built + subset) / (rows - out_of_scope); the percentages are lower bounds because only exact candidate names count and `$export` lists omit most helper names.
* `reports/status_counts.tsv`: the same counts as a table.
* `../language-feature-requests.md` (`feature_requests.sh`, rules `feature_rules.table`, asks `feature_asks.table`) and `../migration-plan.md` (`migration_waves.sh`, `waves.table`).
* tests: `vetra/tests/tools/std_ledger_status_test.sh` (fixtures, determinism, evidence rules, column integrity, committed ledgers).
