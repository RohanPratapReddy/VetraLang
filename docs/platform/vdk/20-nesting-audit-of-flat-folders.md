# 20. Nesting Audit of Flat Source Folders

Scope: folders under `vetra/` with more than 15 sibling source files (`*.vtra`) that group by name prefix. Rule (owner, firm): source is organized as nested modules and sub-modules (folders with their own `vpi.vtra` and `$export` surface, dot paths); a folder past about 15 files is nested. Build tools that need one flat input flatten inside the tool, never in the source (the bootstrap compiler parts are the model: `compiler/parts` is a tree, `tools/amalgam.sh` flattens it into `unit/compiler.vtra`, byte-identical to the unit before the restructure).

Method: `find std non_std platform cli engines engine_controls -name '*.vtra'`, count per directory, group by the first words of the file names. Test corpora (`tests/**/cases`, `ladder_levels/cases/*`) are data folders keyed by case name and are not source modules; they are listed in the second table only.

## 20.1 Source folders

| Folder | .vtra files | Prefix groups | Proposed nesting | Risk | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `platform/vdk/compiler/parts` | 87 | feature prefixes (aggregate, memory, sum, float, string, generic, trait, secret, intrinsic) and layers | tree of 24 modules, see `parts/README.md` | high (bootstrap chain) | DONE, unit byte-identical, chain sha256 unchanged |
| `std/devtools/profiler` | 24 | allocation_profile 3, allocation_timing 3, call_count 3, call_tree 3, line_cost 3, line_resource 3, memory_line 3, stack_sampler 3 | one sub-module folder per group, parts keep their names | low: relative `./<group>_errors` imports stay inside the group, no outside path references | DONE |
| `std/core/data_structures` | 54 | tree 4, graph 5, ordered 3, collection 3, hash*, stack 2, ... | `trees/`, `graphs/`, `hashed/`, `sequences/` | medium: facade export block is long, many tests and ledger rows name parts | later |
| `std/devtools/testing` | 45 | test 6, web 6, coverage 3, property 3, benchmark 3, browser 3, unit 3, parallel 3, session 3, environment 3, async 3, disposable 3, line 3 | one folder per group | low: same shape as profiler, all imports stay inside the group | DONE |
| `std/devtools/code_quality` | 42 | complexity 6, dead 6, security 3, style 3, fast 3, dependency 3, import 3, identifier 3, semantic 3, word 3, unused 3, code 3 | one folder per group | low: same shape as profiler, all imports stay inside the group | DONE |
| `std/core/algorithms` | 35 | graph 13, iterator 5, closure 4, sorted 2 | `graph/`, `iterator/`, `closure/` | medium (graph imports cross groups) | later |
| `std/net/net` | 30 | http 10, browser 6, automation 6, socket 2 | `http/`, `browser/`, `automation/`, `socket/` | medium (browser and automation parts cross-import) | later |
| `std/devtools/terminal_ui` | 28 | escape 7, terminal 7, line 5, interactive 3, prompt 3, file 3 | one folder per group | medium (level nine traits build) | later |
| `platform/vvm/compression` | 27 | codec groups | owned by the compression agent | n/a | later (owned by a running agent) |
| `platform/vvm/interpreter` | 26 | verify 6, machine 5 | `verify/`, `machine/` plus the order.txt amalgam path | medium: `build.sh` and `order.txt` copy parts flat, committed unit `vmtool.vtra` must stay identical | later |
| `std/crypto/primitives` | 23 | hash 11, cipher 6, number 4, curve 2 | `hash/`, `cipher/`, `number/`, `curve/` | medium (constant-time review rows name parts) | later |
| `std/ml_dl/deep_learning` | 22 | model 3, tensors 3, precision 2, paged 2, training 2, distributed 2, domains 2, quantization 2 | one folder per group | medium | later |
| `std/math/advanced_math` | 22 | discrete 7, combinatorics 2, calculus 2, geometry 2, roots 2, series 2, diffeq 2 | one folder per group | medium (tests/stdlib/math names parts) | later |
| `std/core/scalar_dtypes` | 22 | complex 7, decimal 7, byte 5, fraction 3 | `complex/`, `decimal/`, `byte/`, `fraction/` | medium | later |
| `std/core/compress` | 22 | vlz 3, lzma 2, bzip 2, zstd 2, deflate/inflate/zlib/xz/snappy 1 each | per codec folders | medium | later |
| `std/loom/networking` | 19 | one file per node type, no prefix groups | group by plane (edge, routing, naming), needs owner decision | medium | later |
| `std/simd_math` | 18 | pairs by domain (matrix, field, numtheory, vector, fraction, modular, poly, tensor, decimal) | one folder per domain | medium | later |
| `std/devtools/debugger` | 18 | step 6, line 3, debug 3, print 3, console 3 | one folder per group | low: same shape as profiler, all imports stay inside the group | DONE |
| `std/graphs/vgr` | 16 | single-file topics (reader, writer, header, schema, ...) | `io/` (reader, writer, header, dump), `model/` (nodes, edges, records, columns, schema) | medium | later |
| `std/net/directory_services`, `std/devtools/type_checker`, `std/core/errors` | 16 each | mixed | by function | low to medium | later |
| `platform/vdk/dictionary/*/lowering` (about 60 target folders) | 16 each | uniform per target | none: the per-target shape is generated and mirrors the dictionary schema | generated | not applicable |
| `platform/vdk/frontend` | owned by the lexer and parser agent | | | | later (running agent) |
| `platform/vvm/vbf_interpreter`, `platform/vvm/launcher` | owned by the interpreter agent | | | | later (running agent) |
| `docs/platform/vbf`, `docs/platform/dcvbf`, `docs/engines/translational-engine.md` | owned by the translational document agent | | | | later (running agent) |

## 20.2 Non-module folders

| Folder | Files | Prefix groups | Proposal | Risk |
| :--- | :--- | :--- | :--- | :--- |
| `platform/vdk/compiler/spec` | 76 | level 29, ladder 39, primitive 4 | `spec/levels/`, `spec/ladder/`, `spec/primitive/`; documents and message/template tables name each other by path, and `tools/gen_messages.sh`, `tools/generate_templates.sh` and the ledger read them | medium: next restructure after the parts |
| `platform/vdk/tools/std_ledger` | 58 | status, build, feature, pdf, extract | `status/`, `build/`, `pdf/`, `extract/` | medium (tests under `tests/tools`) |
| `tests/stdlib/math` | 95 | advanced 12, discrete 6, comb 6, ldec 6, fvec 6 ... | one folder per area, each with its own `run.sh` entry | medium (`vtest.sh` discovers by folder) |
| `tests/stdlib/file` | 60 | archive 12, json 12, csv 10, excel 8, parquet 8, xml 8 | one folder per format | medium |
| `tests/platform/vdk/frontend/negative` | 530 | numbered corpus | data corpus: leave flat | none |
| `tests/platform/vdk/compiler/ladder_levels/cases/*` | up to 940 | case corpora keyed by case name | data corpus: leave flat (one folder per feature already) | none |

## 20.3 What was applied

1. `compiler/parts` (see `parts/README.md`): tree, `order.txt` with nested paths, `tools/check_parts_layout.sh`, nested-aware `amalgam.sh`, `gen_messages.sh`, `generate_templates.sh`, `lint_names.sh`, `mkunit.sh`, interpreter `build.sh`.
2. `std/devtools/profiler`, `std/devtools/testing`, `std/devtools/code_quality`, `std/devtools/debugger`: one sub-module folder per prefix group (8, 15, 14 and 6 folders; for the debugger `step_debug_enhanced` is its own group beside `step_debug`) (the group name is the folder; part names unchanged so symbols, ledger rows and documents are untouched); `profiler/vpi.vtra` lists the folders and keeps its export block.

## 20.4 What is left, in order

The medium group comes next (`terminal_ui`, `net/net`, `crypto/primitives`, `scalar_dtypes`, `advanced_math`, `deep_learning`, `data_structures`, `algorithms`), each after its owning suite is green and with the same procedure: move the parts of a prefix group into a folder, give it a `vpi.vtra` with `$module:` per part and `$export: $all;`, replace the part lines of the parent facade by one `$module:` line per folder, check relative `$import: ./x` lines that cross groups, rerun the module's suite. The areas marked "owned by a running agent" wait until that agent is done.

## 20.5 Second pass: the whole tree (applied)

Every module folder under `vetra/std`, `vetra/platform` and the matching suites under `vetra/tests` was re-scanned to the bottom. Applied: the progress ledger is `docs/engines/ledger/nesting_progress.tsv`.

Rules used and the compiler facts behind them:

1. Prefix groups become sub-module folders with their own `vpi.vtra` (`$module:` per part, `$export: $all;`) and the repeated prefix leaves the file name (`calculus_limits_dual.vtra` becomes `calculus_limits/dual.vtra`). A part named exactly like its group becomes `core.vtra`.
2. Sibling folders that share a family prefix move under one parent folder. When all members have the same language level and the same roots, the parent has a `vpi.vtra` that declares them (`$pub $module:`), as for `memory/{ops_casting,resources}`, `string/{dtype,methods}`, `linalg/*`. When the members differ in language level (a `$lang: 6;` float member beside a level one member, or level eight beside level one) the parent has no facade: a level one importer would otherwise pull a higher level unit into its compile (`unit level differs from the root`). Each member is then its own package folder: `advanced_math/{base,common,float}`, `numerics/{base,float}`, `physics/{base,float}`, `algorithms/{base,topological}`, `sync/{base,lazy}`, `deep_learning/{base,data_loading}`, `machine_learning/{base,estimator}`, `compression/{base,float,sealed}`, `vbf_interpreter/{base,float}`, `link/{base,passes}`. `value_container/sealed` and `compression/sealed` need the crypto root, so the base facade does not declare them either.
3. A facade is reached from outside only through `$pub $module:` children (`ERR_PKG_VPI_BYPASS_FACADE` otherwise); the tool pass that moved the files added `$pub` exactly where an import reaches a part from outside.
4. Generated template parts (`*.stamp`, their generated `.vtra` and `stamp.list`) of one folder live together in a `stamped/` sub-module so `stamp_check.sh` keeps finding a template beside its list.
5. Exceptions kept on purpose: `platform/vdk/compiler/parts/**` and `platform/vvm/interpreter/{machine,verify,bytecode}` keep their leaf names (the amalgam tool requires the leaf to equal the `# PART` header, and part names are the REQUIRES keys); `cli/cli_main.vtra` (the dispatcher name is fixed by the CLI design document); `platform/vdk/dictionary/<target>/{abi,lowering}` and the target folder families (generated per target, the target id is a key of `targets.table`); `platform/vdk/seed/src` (seed sources, the only `src` folder).
6. Suites under `vetra/tests` mirror the module layout: `support/{crypto,platform,runtime,text}`, `devtools/*`, `crypto/*`, `regex/*`, `memory/*`, `data/*`, `value_container/*`, `sync/*`, `debugger/*`, `dictionary/*`, `seed/targets`, and the big flat suites `math`, `ml_dl`, `file`, `misc_modules` are split into one folder per module with `VTEST_NESTED=1` (cases are found below the suite folder; folders that hold their own `run.sh` are separate suites).

### 20.5.1 Third pass: the bottom of every level (applied, with the exceptions that remain)

The progress ledger `docs/engines/ledger/nesting_progress.tsv` has one row per area of this pass. What was done, the compiler facts that decided how, and every exception that is left.

Facts of the package loader that decide the shape of a group (found by the suites, not assumed):

1. A path that crosses a directory package loads that package's facade, and the facade loads every part. Two sub-modules whose parts import each other therefore fail with `ERR_BOOT_001 import cycle`. Groups must form a chain: `cache/cache` keeps `schema` in `control` (not `model`) because `control/state` and `model/container` import each other's group otherwise; `compress/lzma/xz` lives with its decoder, not in `block`; `compression/base/foundation` holds `registry`, `frame`, `bit_util`, `soft_float`, `async_io` because `neural`, `match_encoder`, `runtime` and `encoding` all import them.
2. A parent file that imports its own children (`compression/base/codecs`, `select`) stays a file of the parent; a child imports it back through `../codecs`. The `$module` order of the parent facade matters for the cycle check: `codecs` and `select` are declared after the groups they import.
3. A part reached from outside its folder needs `$pub $module:` in the facade of that folder and in every facade above it up to the importer; the pass adds them where an import reaches in.
4. Tools that name files by path were changed to cope instead of leaving files flat: `tools/amalgam.sh`/`order.txt`/`build.sh` (nested part paths, round two), `compiler/run.sh` (layers at any depth), `tools/dictionary/target_path.sh` + `render_vtra.sh` + `build_target.sh` + `check_coverage.sh` (kit folder from a function of the target id; the id stays the key of `targets.table`), `tools/seed_targets/{asm_target,gen_wide,gen_*}.sh` (architecture folder from the id), `interpreter/tools/{gen_isa,gen_messages}.sh` (generated parts in `tables/`), `tests/tools/nest_name.sh` (generators write nested case paths), the case runners (`VTEST_NESTED=1`).

Applied: every folder under `vetra/std`, `vetra/platform`, `vetra/engines`, `vetra/cli` has at most twelve sibling `.vtra` files except `platform/vvm/interpreter/{machine,verify,bytecode}` and `platform/vdk/compiler/parts/**` (leaf names kept, see 20.5 rule 5; they are folders of at most twelve parts each). The dictionary kits nest by architecture family and system, `lowering` splits into `language` and `operations`, `abi/abi_rule_aa` became `abi/rule_aa`; `.gitignore` follows the new depth (six reference kits stay tracked). `seed/targets` nests `x86`, `riscv`, `mips`. The test tree mirrors the sources: `tests/stdlib/core/<module>` for `std/core`, `crypto/{primitives,secure_transport,advanced_schemes}`, `net/{net,directory_services}`, `cache/cache`, `graphs/vgr`, `science/physics`, `systems/supervisor_sync`, `loom/sysdgn`, and the compiler families `ladder/*` and `aggregate/*` (`ladder/generics/{base,low}` is a family of two language levels without a runner of its own); documents of the moved suites moved with them under `docs/.vetra/tests`.

Exceptions that remain (each with its concrete reason):

| Exception | Reason |
| :--- | :--- |
| `platform/vdk/compiler/parts/**`, `platform/vvm/interpreter/{machine,verify,bytecode}` leaf names with the folder prefix (`machine/machine_state`, `features/memory/memory_*`) | the amalgam tool requires the leaf to equal the `# PART` header and part names are the REQUIRES keys |
| `cli/cli_main.vtra` | the dispatcher name is fixed by the CLI design document |
| `platform/vdk/seed/src` | seed sources, the only `src` folder |
| case corpora `tests/platform/vdk/frontend/{negative,rules_negative,convert_cases,grammar_cases,memory_cases}`, `tests/platform/vdk/seed/*`, `tests/platform/vdk/compiler/*/cases/**` (100 to 940 case files or case folders per category) | data folders; their runners enumerate one flat level and the lists that name cases by path (`vbf_interpreter/corpus.list`, `lowering/programs.list`, `frontend/marks.table`, the `unchanged_*` scripts, debugger sessions) would all have to change with them. Not regrouped by prefix. |
| category families inside `ladder/levels/cases` (`library_*`, `byte_templates*`, `level_*`, `struct_*`, `sum_*`, `tokens_*`, ...) and the prefix groups of `ladder/packages/cases` | same reason: the ladder runner reads categories one level deep and four lists name them |
| suites that still hold more than twelve case units without a further prefix group: `tests/platform/vbf`, `tests/platform/vdk` (vector files), `tests/platform/vvm/compression`, `tests/stdlib/core/{algo,clib,compress,data_structures,encoding,errors,fs,io}`, `tests/stdlib/crypto/primitives/hash_kdf`, `tests/stdlib/devtools/{code_quality,testing}`, `tests/stdlib/loom`, `tests/stdlib/math/{advanced_math,numerics}/float`, `tests/stdlib/ml_dl/machine_learning/base`, `tests/stdlib/net/net`, `tests/stdlib/science/physics` | the names have no shared first token, so a prefix group does not exist; a function grouping would need new names for generated cases |
| prefix groups left flat: `core/algo` `rigor_*`, `core/compress` `roundtrip_*` and `vectors_*`, `core/fs` `path_*`, `core/io` and `core/fs` `diff_*`, `bytecode_compiler/constructs` `compare_*` and `shift_*` | the units are written and drift-checked by generators that write one flat folder (`gen_band.sh`, `gen.sh`), driven by name from a host script (`diff_host.sh`), or listed by name in `hashes.txt` and a custom runner |
| suites that test several modules and have no single source folder: `core/{algo,program_support,misc_modules,stmac_engine,system_services,network_protocols}`, `core/utilities/data`, `devtools/base`, `crypto/primitives/{dh_ecc,hash_kdf,rng,symmetric}`, `crypto/secure_transport/x509_pki` | the suite is named by its function; the modules it covers are spread over several source folders |
| `seed/targets` families without a shared prefix (`aarch64`, `arm32`, `thumb`, `loongarch64`, `ppc64le`, `s390x`, `sparcv9`, `wasm32`) | no family prefix: nothing to nest |
| `tests/platform/vvm/interpreter` layer `tree` | it fails while the tree holds uncommitted files by design (it checks that a run leaves no new untracked files); passes on a clean tree |
