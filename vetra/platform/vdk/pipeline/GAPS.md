# vdk_pipeline: status against docs/platform/vdk/3 and 10

| Part of the documents | Status |
| :--- | :--- |
| 3 section 2 step map | done as a table (steps 0 to 12 with the portable write step); no step is executed here |
| 3 sections 3 to 6 front end, IR, optimizer, back ends | blocked: the products do not exist; `vdk_front_end_run` and `vdk_back_end_run` validate the job and answer `VDK_ERR_NOT_IMPLEMENTED` |
| 3 section 7 bytecode generator | blocked: the implemented generator is the interpreter unit tool (`vmtool compile`); `vdk_bytecode_generate` answers `VDK_ERR_NOT_IMPLEMENTED`; the image emit kind is the pending convention R6-VDK-06 and is rejected as a bad emit kind |
| 3 section 8 modes | done as a table |
| 3 section 9 incremental compilation, caches | open: no query graph or cache |
| 3 section 11 compile errors | done: E9220 to E9229 names and the exit mapping (in `vdk_layout`) |
| 3 section 12 language levels | done as a table; selectable levels zero to two (`vdk_lang_select`) |
| 10 sections 2 and 3 targets, triples | done: ten targets, aliases, page sizes, gate budgets, triple grammar |
| 10 sections 5 to 9 CPU baselines, sysroots, split compilation | open: no CPU feature tables, no sysroot probing |
| the bootstrap target errors E9301 and E9302 | open: names are not in the registry text read here, so the offload seed check answers `ERR_COMP_UNSUPPORTED_TARGET` |
| compile job parser | subset: `-O`, `--lto`, `--emit` (repeatable up to four), `-o`, `--target`, `--lang`, `--deterministic`, `--`; `-C key=value`, sanitizer, `--remap-path-prefix`, `--timings` options are open |

Rigorous tests needed later: option matrix of the compile command, target alias table against `targets.md`, triple grammar fuzz, a step map consistency check against the compilation engine document.

## `cachekey` (vpi.vtra directory packages)

| Item | State |
| :--- | :--- |
| record shapes of the tree hash, interface hash children, closure facades | done as data and checks |
| digest, file hash byte layout (raw bytes or hex text), NFC normalisation of paths | pending; `vdk_tree_input_len` takes the hash length as a parameter |
| export surface part of the interface hash (the signatures themselves) | not modelled; compiler work |
| the compiler's import closure, the build rule engine, `pkg.lock` `$checksum` | not built here |

## `chain` (needed changes outside this folder; chain state: `docs/platform/vdk/17-bootstrap-chain-state.md`)

| Item | Needed from |
| :-- | :-- |
| Function table of the converter holds 1000 functions (`units/declare.vtra`, buffers `cv_f*` of `diagnostics/state.vtra`, `cv_fpt` and `cv_fpa` at 16 entries per function); the committed compiler unit has 1785 | front end: raise to at least 2048 (and `cv_ents`) |
| The listing carries no function names and no system call identities; `bind.awk` derives them from the source text | front end: emit the entity name and the import binding into the listing; lowering: read them |
| Only whole programs (one flat source) are lowered; imported units are not linked as modules | lowering and front end: module linking (`import module` lines) |
| Targets: the driver passes `-t` to the dictionary kit; only x86_64 Linux executes | lowering GAPS |
| The facade `vpi.vtra` does not declare `chain` and `build_main.vtra` (orphan warnings of the name lint): a facade import would pull the front end into every importer | decision: keep the chain separate, or accept the dependency |
| Rigorous tests (option matrix, many programs against the bootstrap compiler, the chain compiling the bootstrap compiler and running it on the conformance corpus) | later pass |

## `transport`

Built: send and receive of VBF images (module and stream form) in the unified value container with seal and encryption. Open: sockets, several concurrent streams, a daemon that keeps the receiver state between runs (the driver keeps it for one run).
