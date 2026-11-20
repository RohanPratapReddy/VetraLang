# VDK: TOOL CATALOG & COMMAND-LINE REFERENCE (`vetra`, `vetrac` AND THE IMPLEMENTED TOOLS)

- **NOTE**: This file is the index of every tool of the VDK. It maps each `vetra` and `vetrac` command of the three CLI documents, each command-like facility of the engine documents, and each tool that already exists under `vetra/`, to its role, its principal options, its exit statuses and its owner document. It **cross-references and never redefines**: the normative grammar, flag tables and exit-code table stay in [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) (below "the architecture CLI document"), [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) ("the makefile document") and [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) ("the debug CLI document"). Where this file quotes a value it names the section it comes from.
- **NOTE (status marks)**: **IMPLEMENTED** = a tool exists under `vetra/`; **DOCUMENTED** = defined by the CLI or engine documents, not built (`vetra/cli/` does not exist); **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = undefined, listed in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.
- **NOTE (execution class)**: every `vetra` subcommand body is `ASYNC` (the dispatcher spawns the handler as a `$routine` and awaits a `$handle[int32]`); the only `SYNC-GATE` operations are those owned by the engines it drives (architecture CLI document, header notes).
- **NOTE (JDK mapping)**: the tool-by-tool comparison with the JDK is in [`14-jdk-comparison.md`](14-jdk-comparison.md) Section 3; this file gives only the role.

## Table of Contents

1. [Grammar, Global Flags and Resolution Order](#1-grammar-global-flags-and-resolution-order)
2. [Master Command Matrix](#2-master-command-matrix)
3. [Build and Compile Commands](#3-build-and-compile-commands)
4. [Run, Debug, Profile and Checkpoint Commands](#4-run-debug-profile-and-checkpoint-commands)
5. [Project and Package Commands](#5-project-and-package-commands)
6. [Static Audit and Documentation Commands](#6-static-audit-and-documentation-commands)
7. [Test, Benchmark and Fuzz Commands](#7-test-benchmark-and-fuzz-commands)
8. [Translate, Cache, Bootstrap and Shell Commands](#8-translate-cache-bootstrap-and-shell-commands)
9. [Utility and Introspection Commands](#9-utility-and-introspection-commands)
10. [The Implemented Tools of `vetra/`](#10-the-implemented-tools-of-vetra)
11. [Exit Statuses](#11-exit-statuses)
12. [Documented Conflicts and Gaps of the Command Surface](#12-documented-conflicts-and-gaps-of-the-command-surface)
13. [Output Contract, Diagnostics and Configuration](#13-output-contract-diagnostics-and-configuration)
14. [Error Registry Entries Used by the Tools](#14-error-registry-entries-used-by-the-tools)
15. [Cross-Links](#15-cross-links)

---

# 1. Grammar, Global Flags and Resolution Order

```text
vetra  [GLOBAL_FLAGS] <COMMAND> [SUBCOMMAND] [COMMAND_FLAGS] [TARGET_OR_FILE...]
vetrac [GLOBAL_FLAGS] <build|compile|emit-ir|emit-asm|check|bootstrap> [FLAGS] [INPUT...]
```

(architecture CLI document, Section 1; the makefile document adds `link`, `print` and `explain` to the `vetrac` subcommand set, Section 3.1.)

## 1.1 Global flags (summary of architecture CLI document Section 1.1)

| Flag | Values, default | Effect |
| :--- | :--- | :--- |
| `--workspace <path>` | `./registrar.pkg.yml` | workspace root, `$members`, `$profiles` |
| `--profile <name>` | `$dev` (default), `$release`, `$bootstrap`, `$baremetal` | optimization, `$vmem` ECC, debug settings (see conflict C-3 in Section 12) |
| `--target <triple>` | `x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1` | architecture; validated against the target registry of [`../../vetra/targets.md`](../../vetra/targets.md) |
| `--mcpu <cpu>` | `native`, `znver4`, `sapphirerapids`, `neoverse-v2`, `apple-m3` | ISA extensions |
| `--vmem-tier <0..5>` | `auto` | ceiling of the `$vmem` tier |
| `-j`, `--threads <N>` | `auto` | `$worker_pool` size |
| `--json`, `--sarif` | boolean | machine-readable diagnostics |
| `--color <mode>` | `auto`, `always`, `never` | ANSI |
| `-q`, `-v`, `-vv` | | verbosity |
| `-C`, `--cwd <dir>` | | change directory first |
| `--offline`, `--locked`, `--frozen` | boolean | registry and lock policy (`--frozen` = both) |
| `--config <key=value>` | repeatable | per-invocation configuration override |
| `--message-format <fmt>` | `human`, `short`, `json`, `sarif` | superset of `--json` and `--sarif`; rendering is `--error-format` |
| `--manifest-path <file>` | | `--workspace` restricted to one package file |
| `-h`, `-V` | | help, version |
| `--` | | the rest is `APP_ARGS` |

Typing is normative: `--threads` is `u32`, `--vmem-tier` is `u8 in 0..=5` or `auto`, `--target` is checked against the target registry (an unknown triple is `ERR_CLI_BAD_FLAG`, `E9230`, with a "did you mean" suggestion).

## 1.2 Resolution order (architecture CLI document Section 5.1)

| Rank | Source |
| :-: | :--- |
| 1 | explicit command-line flag |
| 2 | `__mk_*__` Phase-0 control inside the active `.vtramk` (only `vetra make` and `vetra build`) |
| 3 | `VETRA_*` and `VETRAC_FLAGS` environment variables |
| 4 | `$profiles` entry of `registrar.pkg.yml` |
| 5 | built-in default |

A flag given twice is a parse error except `-v`/`-vv` and repeatable list flags; unknown flags are never ignored; long-option abbreviation is rejected; `@file` expansion is allowed only as the sole argument form `vetra @args.txt`.

## 1.3 Name resolution of commands

Built-in command names always win. `vetra <external>` runs `vetra-<external>` from `PATH`. A configuration `alias.<name>` may expand to a command line but cannot shadow a built-in. Unknown command: `ERR_CLI_UNKNOWN_COMMAND` (`E9231`), exit `2`.

---

# 2. Master Command Matrix

| Command | Group | Role | Owner document | Execution | Status |
| :--- | :--- | :--- | :--- | :-: | :-: |
| `vetra make` | build | evaluate the `.vtramk` build DAG | makefile doc Sections 1, 2 | ASYNC | DOCUMENTED |
| `vetra build` | build | package-aware compile (resolves `pkg.lock` first) | makefile doc Section 3 | ASYNC | DOCUMENTED |
| `vetrac compile` | build | single-unit compile to an `--emit` kind | makefile doc Section 3 | ASYNC | DOCUMENTED |
| `vetrac link` | build | final link of `.vobj` units | makefile doc Section 3.1 | ASYNC | DOCUMENTED |
| `vetrac emit-ir` | build | dump `.vir` | makefile doc 3.1; compilation engine 3.7 | ASYNC | DOCUMENTED |
| `vetrac emit-asm` | build | dump target assembly | same | ASYNC | DOCUMENTED |
| `vetrac print <key>` | build | print `cfg`, `target-list`, `target-features`, `target-cpus`, `sysroot`, `file-names`, `native-static-libs`, `diagnostic-codes` | makefile doc 3.3.6 | ASYNC | DOCUMENTED |
| `vetrac explain`, `vetra explain` | utility | long text of a diagnostic code | architecture CLI doc 3.6 | ASYNC | DOCUMENTED |
| `vetra check` (`vetrac check`) | audit | front end and borrow check, no code generation | architecture CLI doc 3.3 | ASYNC | DOCUMENTED |
| `vetra fmt` | audit | canonical formatter | same | ASYNC | DOCUMENTED |
| `vetra lint` | audit | static linter | same | ASYNC | DOCUMENTED |
| `vetra doc` | docs | API documentation and doctests | same | ASYNC | DOCUMENTED |
| `vetra run` | execute | build (implicit) and run a source, binary, `--bin`, `--example` | debug CLI doc Section 1 | ASYNC | DOCUMENTED |
| `vetra exec` | execute | run a prebuilt native binary | debug CLI doc Section 1 | ASYNC | DOCUMENTED |
| `vetra debug` | debug | interactive and DAP debugger, time travel | debug CLI doc Section 2 | ASYNC | DOCUMENTED; VM monitor IMPLEMENTED as `vmtool debug` |
| `vetra profile` | profile | sampling, Big-O, heatmaps, leaks | debug CLI doc Section 3 | ASYNC | DOCUMENTED |
| `vetra load_from checkpoint` | checkpoint | resume or migrate from a hot checkpoint | debug CLI doc Section 4 | ASYNC | DOCUMENTED |
| `vetra checkpoint {list,inspect,verify,prune,export,import,extend}` | checkpoint | manage checkpoint slots | debug CLI doc 4.2 | ASYNC (`prune` ends in a SYNC-GATE) | DOCUMENTED |
| `vetra new`, `vetra init` | project | scaffold a project | architecture CLI doc 3.1 | ASYNC | DOCUMENTED |
| `vetra pkg {add,remove,update,sync,tree,audit,publish,search,info,why,outdated,verify,vendor,fetch,yank,owner,login,logout,cache}` | package | dependency and registry operations | architecture CLI doc 3.2; modules doc Section 8 | ASYNC | DOCUMENTED |
| `vetra test` | test | run `$test` items and doctests | architecture CLI doc 3.4 | ASYNC | DOCUMENTED |
| `vetra bench` | test | run `$bench` items, regression gate | same | ASYNC | DOCUMENTED |
| `vetra fuzz` | test | run `$fuzz` targets | same | ASYNC | DOCUMENTED |
| `vetra translate` | bridge | foreign source to `.vtra` | architecture CLI doc 3.5 | ASYNC | DOCUMENTED |
| `vetra cache` | bridge | list and clean translation and checkpoint caches | same | ASYNC | DOCUMENTED |
| `vetra bootstrap` | bootstrap | the staged self-hosting pipeline and its checks | same; bootstrap document | ASYNC | DOCUMENTED; chain script IMPLEMENTED for the bootstrap compiler |
| `vetra completions <shell>` | shell | completion scripts | same | ASYNC | DOCUMENTED |
| `vetra clean` | utility | remove build outputs | architecture CLI doc 3.6 | ASYNC | DOCUMENTED |
| `vetra env` | utility | print the resolved toolchain environment | same | ASYNC | DOCUMENTED |
| `vetra version` | utility | version and build facts | same | ASYNC | DOCUMENTED |
| `vetra metadata` | utility | JSON package graph | same | ASYNC | DOCUMENTED |
| `vetra repl` | utility | interactive session on the interpreter and JIT tiers | same; interpreter engine Section 23 | ASYNC | DOCUMENTED; engine DESIGN |
| `vetra install`, `vetra uninstall` | utility | install package binaries into `<root>/bin` | same | ASYNC | DOCUMENTED |
| `vetrac emit-vbf`, `vetrac compile --emit=vbf` | portable | canonical VBF module from source | [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md) | ASYNC | DESIGN; PENDING CONVENTION (R8-VBF-26) |
| `vetra vbf {inspect,verify,dis,asm,canon,strip,hash,link,diff,patch,lower,upgrade}` | portable | inspect, verify, canonicalize, strip, hash, link, diff and lower VBF modules | same; CLI document [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) Section 6 | `inspect`, `hash`, `diff` SYNC, others ASYNC | DESIGN; PENDING CONVENTION (R8-VBF-26, R9-CLI-01) |
| `vetra seal [<artifact>]` and `seal {verify,inspect,rewrap,materialize,cache,audit,export}` | protect | sign or seal build outputs; verify; edit wraps; run the rematerialization transaction; audit | [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 4.1 | ASYNC (`verify`, `inspect` SYNC) | DESIGN; PENDING CONVENTION (R7-SEAL-02) |
| `vetra keys {init,show,list,export-public,import-public,trust,untrust,revoke,rotate,retire,enroll,backup,restore,fingerprint,sync-revocations}` | protect | installation and publisher keys, trust store | same, Section 4.2 | ASYNC | DESIGN; PENDING CONVENTION (R7-SEAL-02) |
| `vetra vc {issue,verify,revoke,show,export,csr,import,list,vrl}` | protect | Vetra Certificates, requests and revocation lists | [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md) | ASYNC (`verify`, `show`, `export`, `list` SYNC) | DESIGN; PENDING CONVENTION (R10-DCV-13) |
| `vetrac emit-dcvbf`, `vetra dcvbf {emit,decompile,inspect,verify,strip-recovery,rewrap,approve}` | recover | DCVBF module with recovery sections; certificate-gated back-conversion to source | [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) | ASYNC (`inspect`, `strip-recovery` SYNC) | DESIGN; PENDING CONVENTION (R10-DCV-13) |
| `vre rematerialize` (VRE) | protect | rebuild a local binary from a sealed portable payload | [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md) Section 8; VRE set | ASYNC | DESIGN; VRE tool, listed here for the build side |

Not commands of the documents but proposed or implied: `vetra runtime {install,list,use,remove,verify}` (VRE set, R6-VRE-08; the VDK side is R6-VDK-02), `vetra pkg {lock,sbom}` (modules document, PENDING R2-A3-22), `vetra lsp` (not defined, R6-VDK-13).

---

# 3. Build and Compile Commands

## 3.1 `vetra make`

Evaluates a `.vtramk` file as a content-addressed DAG. Discovery: `./build.vtramk`, `./VetraMakefile.vtramk`, a single `*.vtramk` in the current directory, or `-f <path.vtramk>`. Principal flags (makefile document Section 2.5): `-f`, `-C`, `-j`, `-l`, `-k`, `-B`, `-n`, `-q`, `-t`, `-W`, `-o`, `-s`/`-v`, `-w` (watch), `--clean`, `--dump-dag`, `--dump-commands`, `--explain-rebuild`, `--timings`, `--locked`/`--frozen`/`--offline`, `--sandbox`, `--remote-cache`, `--keep-state`, `--print-directory`, `KEY=VALUE`. Exit: `0`, `1` (rule failed or `-q` stale), `2`, `3`, `7`. Full description: [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md).

## 3.2 `vetra build` and `vetrac compile`

`vetra build [INPUT.vtra | --workspace registrar.pkg.yml]` resolves `pkg.lock` first, then compiles; `vetrac compile` is the build-system-facing single-unit compile. Core flags (makefile document Section 3.2): `-O0..-O3`, `--lto=<off|thin|full>`, `--emit=<kind>`, `-o`, `--deterministic`, `--dump-pipeline-graph`, `--dump-state-machine`, `--dump-vmem-map`, `--translate-all`. Extended flags: `-C key=value` codegen options, `--cfg`, `--check-cfg`, `-L`, `-l`, `--module-path`, `--extern`, `--sysroot`, `--remap-path-prefix`, `--warn/--allow/--deny/--forbid`, `--cap-lints`, `--error-format`, `--sanitize`, `--coverage`, `--pgo-gen`, `--pgo-use`, `--sample-profile`, `--emit-stack-sizes`, `--timings`, `--fix`. Exit: `0`, `1`, `2`, `3`, `7`. Pipeline: [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md).

## 3.3 `vetrac emit-ir`, `emit-asm`, `link`, `print`, `explain`

| Command | Output | Closest JDK tool |
| :--- | :--- | :--- |
| `vetrac emit-ir <in> [-o out.vir] [--pass-dump[=name]]` | textual VIR (stable, line-oriented) | `javap -c` (for bytecode) |
| `vetrac emit-asm <in> --target=<...> [-o out.s]` | target assembly text | `javap -c` for native code is not an analogue; `-XX:+PrintAssembly` |
| `vetrac link <UNIT.vobj...> [-o out] [--emit=bin\|elf64\|pe32+\|macho\|so\|dll\|dylib]` | final image | `jlink` (the linking half only) |
| `vetrac print <key>` | table of facts about the toolchain | `java -XshowSettings`, `java --list-modules` |
| `vetrac explain <E####\|ERR_*>` | long diagnostic text | none |

## 3.4 Output kinds

`--emit` accepts `bin elf64 pe32+ macho obj lib staticlib so dll dylib cdylib wheel ir asm deps metadata link` (makefile document Section 3.3.1). **`vmar` is not in the list**: the documents define no `--emit` kind and no `--target` for the VVM bytecode image. The implemented bytecode generator is reached through `vmtool compile`. This is **PENDING CONVENTION (R6-VDK-06)**, see Section 12 and file 3.

## 3.5 Portable Bytecode, Sealing, Keys, Certificates and Recovery Tools

Five tool families of the platform design sets, all **DESIGN** (nothing exists under `vetra/`), all PENDING until the CLI owner accepts the ids named below. They are library calls shared by `vetra`, the VRE and the seal agent, and every command accepts the global flags of Section 1.1 and `--json`. The owner documents are the proposals; this file gives the role, the position in the VDK and the JDK analogue.

| Tool | Owner document | Role in the VDK | Closest JDK tool |
| :--- | :--- | :--- | :--- |
| `vetrac emit-vbf`, `vetra vbf` | [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md) | writes (after the optimizer, file 3 Section 5.4) and handles the canonical, target-independent module `.vbf` and its text form `.vbfs`; `lower` is the VDK's second route to a native binary or a `.vmar` | `javap` (`dis`), `jlink` and `jmod` (`link`, `strip`), `jdeps` (`inspect`, `hash`) |
| `vetra seal` | [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) | signs or seals outputs after linking; options `--seal`, `--no-seal`, `--seal-*` (including `--seal-payload=vbf\|dcvbf\|source\|none`, `--seal-deterministic`) on `build`, `run`, `vetrac compile`, `vetrac link` | `jarsigner` (signing and verifying; encryption has no analogue) |
| `vetra keys` | same, Section 4.2 | per-installation Ed25519 key, publisher keys, trust and revocation | `keytool` |
| `vetra vc` | [`../seal/22-vc-cli-commands.md`](../seal/22-vc-cli-commands.md) | issue, validate and revoke Vetra Certificates; `keys enroll` calls `vc issue` | `keytool -gencert`, `-certreq`, `-importcert` |
| `vetra dcvbf` | [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) | emits recoverable modules, back-converts to source with a certificate, strips recovery irreversibly | none |

Rules: **everything is off by default** (a build with no seal option behaves as before); turning on the `share` or `cross` scope is only possible by flag, configuration key or environment variable, never by a build file or package manifest; there is **no `vetra unseal`** (the seal set decides that `vetra seal export` under a signed grant is the only decrypt-to-disk path, and `vetra dcvbf decompile` the only source-recovery path); `vetra fmt` gains the formatter identity option of file 9 Section 3 (PENDING R10-DCV-02). The owner list of exit statuses is Section 11.1; the full option tables stay in the owner documents and in [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md).

---

# 4. Run, Debug, Profile and Checkpoint Commands

## 4.1 `vetra run` and `vetra exec`

| Aspect | `vetra run` | `vetra exec` |
| :--- | :--- | :--- |
| input | `.vtra` source, `--bin`, `--example`, or a built binary | prebuilt native binary only |
| compile step | implicit `vetra build --profile=$dev`, incremental | none; a stale or non-Vetra binary is `ERR_CLI_EXEC_BINARY_INVALID` (`E9262`) |
| exit | forwarded from `$main` (0 to 127), `124` on `--timeout`, `128+signo`, `5`, `6`, build codes `1/2/3` | same |

Flag groups of the debug CLI document: target selection (`--bin`, `--example`, `--package`, `--manifest`, `--profile`, `--target`, `--features`), process (`--env`, `--env-file`, `--clear-env`, `--cwd`, `--stdin`, `--timeout`, `--time`, `--watch`), engine behaviour (`--vmem-host-ctrl`, `--clones`, `--coexec`, `--ecc`, `--tc-qos`, `--vmem-tier`, `--vmem-limit`, `--tier-budget`, `--ckpt-enable`, `--ckpt-interval`, `--ckpt-ttl`, `--ckpt-quota`, `--strict`). `vetra run` selects **no VM engine** (`--engine` is not defined in `docs/cli`); running a `.vmar` image is the VM launcher's job (VVM set, R6-VVM-01). A single entry for both is **PENDING CONVENTION (R6-VDK-20)**.

## 4.2 `vetra debug`

Forms: `vetra debug <app|binary>`, `--attach <PID|TASK_NS_ID>`, `--core <core.vcore> <binary>`, `--replay <trace.vttd>`, and `--ckpt <CKPT_ID>` (post-mortem; appears in Section 2.5 of the debug CLI document, not in its synopsis). Flags: `--ttd`, `--record-to`, `--replay`, `--ttd-backend`, `--ttd-snapshot-interval`, `--ttd-window`, `--break`, `--tbreak`, `--watch`, `--catch`, `--stmac-trace`, `--vmem-inspect`, `--deadlock-check`, `--dap`, `--dap-port`, `--stepping`, `--source-map`, `--symbols`, `--init`, `--batch`. Exit `0`, `1`, `2`; `--batch` returns the first failing command status. Detail: [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md).

## 4.3 `vetra profile`

Modes `--cpu`, `--pmu`, `--gpu`, `--big-o`, `--vmem-heatmap`, `--tc-heatmap`, `--leaks[=fail]`, `--alloc`, `--sample-hz`, `--duration`, `--inherit`, `--compare`; outputs `--flamegraph`, `--folded`, `--trace=chrome:|perfetto:`, `--tensorboard`, `--format`, `-o report.vprof`. Exit `0`, `1`, `2`, `4`.

## 4.4 `vetra load_from checkpoint` and `vetra checkpoint`

`load_from checkpoint <CKPT_ID|SLOT_PATH>` flags: `--verify-ecc`, `--target-arch`, `--migrate-host`, `--cpu-fallback`, `--ttl-extend`, `--dry-run`, `--keep`, `--rebind-env`, `--as-task`, `--timeout`, `--json`. `checkpoint` subcommands: `list`, `inspect`, `verify`, `prune`, `export`, `import`, `extend`. Exit `0`, `2`, `6`.

---

# 5. Project and Package Commands

| Command | Principal options | Exit |
| :--- | :--- | :--- |
| `vetra new <name>` | `--template=app\|lib\|baremetal\|ml_dl\|server\|workspace\|plugin`, `--vcs`, `--edition`, `--license`, `--name`, `--path` | `0`, `2` |
| `vetra init` | `--workspace`, `--template`, `--edition`, `--force` | `0`, `2` |
| `vetra pkg add` | `--version`, `--git` with `--branch\|--tag\|--rev`, `--path`, `--registry`, `--dev\|--build`, `--optional`, `--features`, `--no-default-features`, `--rename`, `--dry-run` | `0`, `2`, `3`, `8` |
| `vetra pkg remove` | `--dev\|--build`, `--dry-run` | `0`, `2` |
| `vetra pkg update` | `--precise`, `--aggressive`, `--dry-run`, `--breaking` | `0`, `3`, `8` |
| `vetra pkg sync` | `--frozen-lockfile`, `--no-dev`, `--only`, `--vendor-dir` | `0`, `3`, `8` |
| `vetra pkg tree`, `why`, `outdated` | `--duplicates`, `--invert`, `--depth`, `--prune`, `--format=text\|json\|dot\|spdx\|cyclonedx`, `--edges`, `--exit-code` | `0`, `3` |
| `vetra pkg audit` | `--strict-hashes`, `--json`, `--deny`, `--ignore`, `--db`; modules document adds `--licenses` | `0`, `1`, `8` (architecture CLI) or `0`, `3` (modules document), conflict C-5 |
| `vetra pkg publish` | `--dry-run`, `--allow-dirty`, `--no-verify`, `--registry`, `--token-env`, `--package`; modules document adds `--semver-check` | `0`, `3`, `8` |
| `vetra pkg search`, `info` | `--limit`, `--registry`, `--json` | `0`, `3`, `8` |
| `vetra pkg verify`, `vendor`, `fetch` | `--strict-hashes`, `--versioned-dirs`, `--target` | `0`, `3`, `8` |
| `vetra pkg yank`, `owner`, `login`, `logout`, `cache` | `--undo`, `--add`, `--remove`, `--list`, `--token-stdin`, `info\|clean\|gc` with `--max-age`, `--max-size` | `0`, `3`, `8` |
| `vetra install` / `uninstall` | `--path`, `--git`, `--root`, `--force`, `--bin` | `0`, `2`, `3`, `8` |

Detail: [`6-package-manager-and-registry.md`](6-package-manager-and-registry.md).

---

# 6. Static Audit and Documentation Commands

| Command | What it does | Exit |
| :--- | :--- | :--- |
| `vetra check [--all] [--package] [--exclude] [--strict-phase0] [--strict-stmac] [--emit-diagnostics] [--fix]` | lexer, parser, Phase-0 dunder audit (`E0801`..`E0808`), anti-dunder audit (`E0809`, `E0810`), `$stmac` state invariant (`E4001`), `$export` guard (`ERR_MOD_501`, `WARN_MOD_401`), legacy spellings (`E0811`), unterminated comment and docstring audit (`E0812`, `E0813`), engine dunder audit (`E0814`), error-band audit, borrow checker (`E0382`); `--fix` applies machine-applicable fix-its only | `0`, `1`, `2` |
| `vetra fmt [--check] [--write] [--stdin] [--emit] [--config] [--files]` | canonical, idempotent, comment-preserving formatter | `0`, `9` with `--check` |
| `vetra lint [--deny-warnings] [--fix] [--allow\|--warn\|--deny\|--forbid] [--cap-lints] [--list-rules] [--explain]` | static lints with levels `allow < warn < deny < forbid` | `0`, `9` |
| `vetra doc [--open] [--output] [--no-deps] [--document-private-items] [--test] [--format=html\|md\|json] [--theme]` | API documentation and doctests | `0`, `11` with `--test` failures |

Detail: [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md).

---

# 7. Test, Benchmark and Fuzz Commands

| Command | Principal options | Exit |
| :--- | :--- | :--- |
| `vetra test [filter]` | `--all`, `--list`, `--exact`, `--skip`, `--ignored\|--include-ignored`, `--shuffle`, `--seed`, `--test-threads`, `--timeout`, `--fail-fast`, `--nocapture`, `--junit`, `--sarif`, `--coverage`, `--vmem-ecc-inject`, `--ckpt-roundtrip`, `--sched-fuzz`, `--deadlock-check`, `--fail-if-empty`, `--doc`, `--package` | `0`, `1`, `4`, `5` |
| `vetra bench [filter]` | `--warmup`, `--iters`, `--big-o`, `--baseline`, `--save-baseline`, `--compare`, `--noise-threshold`, `--json`, `--pmu`, `--no-run` | `0`, `2`, `4`, `5` |
| `vetra fuzz <target_fn>` | `--max-time`, `--seed`, `--corpus`, `--runs`, `--jobs`, `--dict`, `--max-len`, `--minimize`, `--cmin`, `--sanitizer=none\|address\|memory\|thread\|vmem-ecc`, `--artifact-dir` | `0`, `5`, `10` |

Detail: [`8-test-benchmark-and-fuzz-tools.md`](8-test-benchmark-and-fuzz-tools.md).

---

# 8. Translate, Cache, Bootstrap and Shell Commands

| Command | Role | Notes |
| :--- | :--- | :--- |
| `vetra translate <input> --lang=<python\|c\|cpp\|rust\|go\|cuda>` | hands foreign source to the translational engine; unsupported constructs become `TODO(translate)` comments and a report entry; `--strict` turns any entry into exit `1`; never executes foreign code | flags `-o`, `--translate-all`, `--report`, `--map-types`, `--dry-run` |
| `vetra cache --list-translate \| --clean-translate \| --clean-ckpt-expired` | list or delete `.cache/$translate/<hash>/` entries, reap expired checkpoints | `--dry-run`, `--older-than`, `--json` |
| `vetra bootstrap` | `--stage=0..3`, `--verify-sha256` (exit `7` on mismatch, `ERR_BOOT_012`), `--cross-arch=x86_64,aarch64` (`ERR_BOOT_014`), `--attest` (seal checked by `ERR_BOOT_016`), `--keep-stages`, `--seed-dir`, `--workspace` | see [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) |
| `vetra completions <bash\|zsh\|fish\|powershell\|elvish\|nushell>` | writes the script to stdout; `--install` writes it into the shell's standard directory | generated from the same `CommandSpec` that drives `--help` |

---

# 9. Utility and Introspection Commands

| Command | Role | Behaviour |
| :--- | :--- | :--- |
| `vetra clean [--package] [--target-dir] [--release\|--profile] [--cache] [--dry-run]` | remove build outputs | never touches `pkg.lock`, vendored sources, checkpoints |
| `vetra explain <code>` | long text, minimal reproducer, fix-it | unknown code exits `2` (`ERR_CLI_BAD_FLAG`) |
| `vetra env [--json] [--list\|<VAR>]` | resolved environment | home, cache, target, CPU, `$vmem` tiers, worker pool |
| `vetra version [--verbose] [--json]` | version facts | `--version` prints `vetra <semver> (<git-sha> <date>) <host-triple>` |
| `vetra metadata [--format-version=1] [--no-deps] [--filter-platform=<triple>]` | JSON package graph | schema versioned by `--format-version` |
| `vetra repl [--profile=$dev] [--load=<file.vtra>]` | interactive session | line editing, history and completion from `$std::devtools::cli::repl`; the meta-commands are the `:` family of the interpreter engine (Section 9.1) |
| `vetra install <pkg\|--path\|--git>` / `uninstall <pkg>` | package binaries to `<root>/bin` | records `<root>/.install.yml`; collisions are `ERR_CLI_INSTALL_CONFLICT` (`E1-923000010`) |

## 9.1 REPL meta-commands

Defined by [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 23.4 (front-end commands, not language): `:help`, `:type`, `:ast`, `:bc`, `:ir`, `:tier`, `:jit`, `:osr`, `:specialize`, `:time`, `:mem`, `:load`, `:save`, `:reset`, `:history`, `:sandbox`, `:quit`. The sandbox keys `$max_memory_mb`, `$timeout_ms`, `$allow_io`, `max_steps`, `max_stack_frames`, `allow_foreign` are enforced (Section 23.5 there). The REPL needs the interpreter tiers and sessions, which are DESIGN in the VVM set ([`../vvm/5-execution-engine-interpreter-and-tiered-jit.md`](../vvm/5-execution-engine-interpreter-and-tiered-jit.md)); nothing of it is built.

---

# 10. The Implemented Tools of `vetra/`

These exist today and are the only executable tools of the kit. All are written in Vetra or POSIX `sh` and `awk`; none needs a host language runtime.

| Tool | Location | Role | Command line | Exit |
| :--- | :--- | :--- | :--- | :--- |
| `primitive_x86_64` | `vetra/platform/vdk/seed` | single-pass Vetra-0 compiler to a static Linux ELF64, written in x86-64 assembly (GNU `as`, Intel syntax) | `primitive_x86_64 prog.vtra -o prog [--arena-mb N] [--eol-semicolons]`; debug build adds `--dump-tokens --dump-symbols --dump-code --dump-source-len --write-source`; `build.sh release\|debug\|selftest [outdir]` | `0`, `1` diagnostic `[ERR_BOOT_nnn] message (file:line)`, `2` usage |
| `bootstrap_compiler` | `vetra/platform/vdk/compiler/unit` | the compiler for the language levels, written in Vetra and built by the primitive compiler | `bootstrap_compiler <source> -o <output> [--arena-mb N] [--eol-semicolons] [--dump-tokens] [--dump-code] [--no-emit]`; development options `--lang N`, `--feat LIST`, `--root name=dir` | `0`, `1`, `2` |
| `amalgam.sh` | `platform/vdk/tools` | joins part files in `order.txt` order into the committed unit, substitutes constants, checks names and budget | `sh amalgam.sh [--check\|--budget]` | `0`, nonzero on drift |
| `lint_names.sh` | `platform/vdk/tools` | naming-law lint (no numeric prefixes or ordinal words in names, no references to the private notes folder) | `sh lint_names.sh` | |
| `gen_messages.sh`, `generate_templates.sh`, `extract_messages.sh`, `extract_templates.sh` | `platform/vdk/tools` | generate the message and byte-template parts from tables, with `--check` modes | | |
| `build_chain.sh` | `vetra/platform/vdk` | the reproducible chain: primitive compiler, gate programs, three generations, byte comparison | `sh build_chain.sh [--out DIR] [--arena-mb N] [--keep] [--verify-only A B C]` | `0`, `7` mismatch, `2` usage, `1` other |
| gate programs | `platform/vdk/gate` | `sha256sum`, `compare_files`, `verify_reproducibility`, built by the primitive compiler only | | |
| `vmtool` | `vetra/platform/vvm/interpreter/unit` | image toolbox and the integer-profile VM | `verify`, `compile`, `exec`, `run`, `dis`, `debug`, `canon`, `rehash`, `sha256`, `crc32c`, `fuzz` | `0`; guest status `0..255`; `1` after a trap; `65` verifier rejection; `66` unreadable; `67` cannot load |
| `assemble.sh` | `platform/vvm/interpreter/tools` | `.vasm` to `.vmar` (awk plus `sha256sum`) | `sh tools/assemble.sh in.vasm out.vmar` | |
| `gen_isa.sh`, `gen_messages.sh` | `platform/vvm/interpreter/tools` | generate the opcode and verifier-message tables | | |
| doc tooling | `vetra/tests/tools` | `check_layout.sh`, `cover.sh`, `doc_examples.sh`, `doc_sections.awk`, `doc_exports.awk`, `stamp.awk`, `toolprobe.sh`, `vtest.sh` | see [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) | |
| test runners | `vetra/tests/{primitive,bootstrap_compiler,interpreter}/run.sh` | layer runners | `sh tests/<suite>/run.sh [layer...]` | `0` all green |

## 10.1 `vmtool` to `vetra`/`vvm` mapping

| `vmtool` subcommand | Platform name | Documented `vetra` equivalent | Note |
| :--- | :--- | :--- | :--- |
| `compile src -o out` | (bytecode generator) | none: `vetrac compile --emit=vmar` is **not defined** | R6-VDK-06 |
| `exec [options] src [args]` | | `vetra run` selects no VM engine | R6-VDK-20 |
| `run [options] f [args]` | `vvm run` | none | VVM set |
| `verify [--caps LIST] f` | `vvm verify` | none | VVM set |
| `dis f` | `vvm dis` | `vetrac emit-asm` is for native code | R6-VDK-07 |
| `debug [options] f [args]` | `vvm debug` | `vetra debug` targets native binaries | R6-VDK-15 |
| `canon in out`, `rehash in out` | `vvm canon`, `vvm rehash` | none | R6-VDK-07 |
| `sha256 f`, `crc32c f` | `vvm sha256`, `vvm crc32c` | none | |
| `fuzz f seed count [steps]` | `vvm fuzz` | `vetra fuzz` targets `$fuzz` items | |

The VVM launcher (`vvm`) subcommands `run verify dis debug canon rehash sha256 crc32c fuzz` are defined in [`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) Section 9. The VDK adds no new image tool of its own beyond the assembler and the bytecode generator; naming them under the `vetra` command is **PENDING CONVENTION (R6-VDK-07)**.

---

# 11. Exit Statuses

The table below is the architecture CLI document Section 1.2, reproduced only to make this file self-contained; that document stays authoritative.

| Code | Meaning |
| :-: | :--- |
| `0` | success |
| `1` | compilation, semantic, Phase-0 or anti-dunder error |
| `2` | argument or flag parse error (`ERR_CLI_BAD_FLAG`) |
| `3` | missing `registrar.pkg.yml` or `*.vtramk` build file |
| `4` | test, assertion or benchmark regression failure |
| `5` | `$vmem`, ECC or `PWR_FAIL` runtime trap |
| `6` | checkpoint decrypt, TTL-expired or integrity failure |
| `7` | bootstrap `Stage 2 != Stage 3` mismatch (`ERR_BOOT_012`) |
| `8` | registry, network or signature failure during `pkg *` |
| `9` | lint or format policy violation with no compile error |
| `10` | fuzz crash artifact written |
| `11` | `vetra doc --test` doctest failure |
| `64`..`78` | reserved (BSD `sysexits.h` parity for embedders; never emitted by `vetra`) |
| `124` | `vetra run --timeout` expiry (debug CLI document) |
| `128`+ | POSIX signal termination `128 + signo` (`134` for abort-panic) |

Rules: exit status is the numerically smallest class that applies when several fail, except signal exits and `5`/`6` traps, which always win over `1`/`4`/`9`; `vetra run` returns the `int32` of `$main` truncated to `0`..`127`.

## 11.1 Statuses by command group

| Group | Possible codes |
| :--- | :--- |
| `make`, `build`, `vetrac compile` | `0`, `1`, `2`, `3`, `7` |
| `check`, `lint`, `fmt --check` | `0`, `1`, `2`, `9` |
| `test`, `bench`, `fuzz` | `0`, `1`, `2`, `4`, `5`, `10` |
| `run`, `exec` | `0`, application status, `124`, `128+`, `5`, `6` |
| `load_from checkpoint`, `checkpoint` | `0`, `2`, `6` |
| `bootstrap` | `0`, `1`, `7` |
| `pkg` | `0`, `2`, `3`, `8` |
| `doc --test` | `0`, `1`, `11` |
| `vbf`, `dcvbf`, `vc`, `seal`, `keys` (design) | `0`, `1`, `2`, `4` (`vbf diff --exit-code`, `vbf canon --check`, `dcvbf inspect --exit-code`), `65` (`seal verify` negative result; `VcError` of signature, trust or revocation class in `vc` and `dcvbf`, R9-CLI-14 RESOLVED), `130`; **no new status** |

## 11.2 Statuses of the implemented tools

| Tool | Statuses | Relation to the table |
| :--- | :--- | :--- |
| `primitive_x86_64`, `bootstrap_compiler` | `0`, `1`, `2` | same meaning as `vetrac` `0`, `1`, `2` |
| `build_chain.sh` | `0`, `7`, `1`, `2` | `7` equals the bootstrap mismatch code |
| `vmtool` | `0`, guest status, `1`, `65`, `66`, `67` | the VM launcher family; unification with this table is R6-VVM-09 (VVM set) |

---

# 12. Documented Conflicts and Gaps of the Command Surface

| Id | Conflict or gap | Sources | Resolution used by this set |
| :-: | :--- | :--- | :--- |
| C-1 | `--emit` and `--target` have no VVM bytecode value | makefile doc 3.3.1; targets.md | R6-VDK-06; the bytecode path is described through `vmtool compile` |
| C-2 | `vetra run` selects no VM engine; the plan's `--engine=vm` is undefined | debug CLI doc Section 1; VVM set | R6-VDK-20 |
| C-3 | profile names: CLI `$dev`, `$release`, `$bootstrap`, `$baremetal`; build-profiles document `dev`, `release`, `realtime`, `size_opt` plus `test`; CLI environment table lists `$dev`, `$release`, `$realtime`, `$size_opt` | architecture CLI doc 1.1, 5.1; [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 3 | R6-VDK-09; this set uses the union and names the source |
| C-4 | `vetra new` scaffold flags: `--template=...` versus `--lib\|--bin` | architecture CLI doc 3.1; modules doc Section 8 | `--template` (command grammar owner) |
| C-5 | exit status of `pkg audit` advisories (`1`, `ERR_CLI_AUDIT_ADVISORY`) versus `3` (`ERR_PKG_026`); registry failures `8` versus `3` (`ERR_PKG_009`) | architecture CLI doc 3.2, 6.4; modules doc Sections 8, 9 | R6-VDK-10; documents quote both |
| C-6 | `vetra pkg` subcommands `lock`, `sbom`, `search`/`info` extras are marked proposals | modules doc Section 7 (R2-A3-22) | listed as DOCUMENTED proposals |
| C-7 | `vetra debug --ckpt` appears in Section 2.5 but not in the synopsis; `vetra run --core-on-abort` appears only in Section 2.5 | debug CLI doc | listed in Section 4.2 |
| C-8 | no `vetra lsp`, no `vetra runtime`, no `vetra bundle`/`jlink`-like command | CLI docs; VRE set R6-VRE-08 | R6-VDK-13, R6-VDK-02, R6-VDK-16 |
| C-9 | `--target` value lists: the CLI global flag lists short ids (`x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`), `targets.md` lists ten target ids and triples, and the scaffolding manifest adds `riscv64-unknown-none`, `vetra-mpu-v1`, `aarch64-pc-windows-msvc` outside `targets.md` | CLI; targets.md; scaffolding | [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md) |
| C-10 | the bootstrap documents describe a 6-step, 4-stage chain over the final compiler; the implemented chain builds three generations of the *bootstrap* compiler | bootstrap doc Section 1; `build_chain.sh` | file 12 |
| C-11 | the bootstrap README and `language_ladder.md` call language level 1c "later" or "not started", while the sources, tests, plan 7 and `rungs.table` show it implemented | `vetra/platform/vdk` | file 12 Section 14 (documents lag the sources) |
| C-12 | `vetra audit ct` (constant-time audit) and `vetra verify --check-cert` are named by the engine documents and absent from the CLI documents | compilation engine 21; testing doc 4.3 | listed as gaps in file 8 |
| C-13 | the build-plan addendum of 2026-11-15 names `vetra unseal` and the CLI families `seal`, `keys`, `vbf`; the seal set deliberately has **no** unseal command, and the VC and DCVBF families (`vetra vc`, `vetra dcvbf`) are not in the addendum | [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 4.1; [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) | the seal set governs; the two extra families are listed in Section 3.5 and in file 13 Section 9.1 |
| C-14 | the VBF set proposes exit `8` for a signature failure of `vre rematerialize`; the CLI document adopts `65`; the VC and DCVBF proposals used `8` for signature, trust and revocation class errors of `vc` and `dcvbf`, now `65` | [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md); [`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) Section 8 | **RESOLVED** (R9-CLI-14): `65` everywhere, `8` stays the registry and network class |

---

# 13. Output Contract, Diagnostics and Configuration

## 13.1 Streams

| Stream | Content |
| :--- | :--- |
| `stdout` | command result data; with `--json` one JSON object per diagnostic (JSON Lines), with a final record `{"event":"summary","errors":N,"warnings":M,"exit":K}` |
| `stderr` | diagnostics, progress, `[E#### ERR_CLI_*]` lines, `-v` telemetry |
| `--sarif` | one SARIF v2.1.0 document at command end (`--sarif-out` or `stdout`) |
| `vetra debug --dap` | only DAP JSON-RPC on `stdout`; everything else on `stderr` |

JSON Lines record keys in this order: `code`, `error_id`, `severity`, `message`, `file`, `line`, `col`, `end_line`, `end_col`, `help`, `fixits`, `related`, `rule`, `package`, `target` (architecture CLI document Section 6.3). `--message-format=short` prints `file:line:col: severity[code]: message`.

## 13.2 Configuration layers

Lowest to highest: built-in defaults, `$VETRA_HOME/config.yml`, `<workspace>/.vetra/config.yml`, `registrar.pkg.yml` `$profiles`, `VETRA_*` environment, explicit flags and `--config key=value`. Maps merge key-wise, lists replace, `+key:` appends. Keys of the architecture CLI document (Section 6.2): `build.jobs`, `build.target_dir`, `build.incremental`, `net.offline`, `net.retries`, `net.timeout`, `net.http_proxy`, `registries.<name>.index`, `registries.<name>.key`, `term.color`, `term.progress`, `lint.level.<rule>`, `fmt.indent` (must stay `4` for the canonical `$release` gate), `test.timeout`, `cache.max_size`, `alias.<name>`. An unknown key is `W_CLI_UNKNOWN_CONFIG` in a project file and `ERR_CLI_BAD_FLAG` through `--config`.

## 13.3 Behavioural guarantees stated by the CLI documents

| Guarantee | Statement |
| :--- | :--- |
| determinism | identical `pkg.lock`, sources, profile, target, CPU and toolchain give bit-identical output |
| parallel output | diagnostics from workers are merged by `(file, line, col, code)` so `-j 1` and `-j 64` print identical output |
| interruption | first `SIGINT`/`SIGTERM` requests cooperative cancellation, a second within 2 s aborts with `130` |
| concurrency | two `vetra pkg sync` in one workspace serialize through `target/.vetra-lock` |
| workspace discovery | current directory, then ancestors up to a `.git` or `.vetra-root` marker; not found is `ERR_CLI_MANIFEST_INVALID` (`E9232`), exit `3` |
| start-up budget | `vetra --version <= 3 ms` cold; `vetra check` warm on an unchanged 1,000-file workspace `<= 50 ms` |
| environment hygiene | `$release` and `$bootstrap` strip `LD_PRELOAD`, `DYLD_*`, `PYTHON*`-style injection variables unless allow-listed (`$mk_allow_env`) |

---

# 14. Error Registry Entries Used by the Tools

All entries are owned by [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) and the CLI documents; this set adds none. `CliToolError` occupies `E9230..E9269` plus the overflow band `E1-923000000..E1-923000019` (60 conditions).

| Family | Band or form | Used for |
| :--- | :--- | :--- |
| `CliToolError` (`ERR_CLI_*`) | `E9230..E9269`, `E1-923000000..E1-923000019` | flag, manifest, build-file, checkpoint, package and registry failures of the three CLI documents |
| `CompileError` (`ERR_COMP_*`) | `E9220..E9229` | compiler failures, see file 3 |
| `TestError` (`ERR_TEST_*`) | `E9202..E9219` | test, race, snapshot, quarantine failures, see file 8 |
| `ERR_MK_001`..`ERR_MK_028` | symbolic names, no numeric code | build-file and DAG diagnostics, see file 5 |
| `ERR_BOOT_001`..`ERR_BOOT_016` | symbolic names | bootstrap, see file 12 |
| `ERR_PKG_001`..`ERR_PKG_029` | symbolic names | package resolution, see file 6 |
| `ERR_PROF_*` (`ProfilerError`) | `E11000..E11005` | profiler, see file 7 |
| bootstrap targets | `E9301`, `E9302` | Stage-0 on an offload target, Apple page alignment |
| `SealError` (`ERR_SEAL_*`) | `E7640..E7659` | sealing, verification and rematerialization failures of `vetra seal`, `run`, `exec`, `debug`, `vre`; library enum of the crypto block, not a `CliToolError` member |
| `VcError` (`ERR_VC_*`) | `E7660..E7679` | `vetra vc`, certificate validation inside seal and recovery operations |
| `DcvbfError` (`ERR_DCV_*`) | `E7680..E7699` | `vetra dcvbf`, verifier check 18 `recovery` |

---

# 15. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) · [`14-jdk-comparison.md`](14-jdk-comparison.md) · [`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) · [`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)
