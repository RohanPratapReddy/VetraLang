# VDK: DEVELOPMENT WORKFLOW (CREATE, BUILD, TEST, DEBUG, PACKAGE, RELEASE) & EDITOR INTEGRATION

- **NOTE**: This file shows how the tools of the VDK compose into a developer's day and a release pipeline, and what the documents define for editors and IDEs. It introduces **no new command**: every command named below belongs to the CLI documents ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md), [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md), [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)) and is detailed in the VDK files named at each step. Where the documents leave a gap, it is marked **PENDING CONVENTION (R6-VDK-nn)**.
- **NOTE (status marks)**: **IMPLEMENTED** = the step works today with tools under `vetra/`; **DOCUMENTED** = specified, not built. Today only the **bootstrap workflow** (Section 10) is executable; the application workflow of Sections 1 to 9 is a specification that waits for `vetra/cli`.
- **NOTE (rules)**: command lines are `text` fences; Vetra code is shown only where a program is the point; no assembly.
- **NOTE (JDK mapping)**: the workflow corresponds to `mvn archetype:generate`, `javac`, `jar`, `mvn test`, `jdb`, `jfr`, `mvn deploy`; the table is in [`14-jdk-comparison.md`](14-jdk-comparison.md) Section 6.

## Table of Contents

1. [The Workflow at a Glance](#1-the-workflow-at-a-glance)
2. [Create a Project](#2-create-a-project)
3. [The Edit Loop](#3-the-edit-loop)
4. [Build](#4-build)
5. [Test](#5-test)
6. [Run, Debug and Profile](#6-run-debug-and-profile)
7. [Package and Publish](#7-package-and-publish)
8. [Release](#8-release)
9. [Continuous Integration](#9-continuous-integration)
10. [The Bootstrap Workflow (What Runs Today)](#10-the-bootstrap-workflow-what-runs-today)
11. [Workflow for the VM Path](#11-workflow-for-the-vm-path)
12. [Workflow for Cross and Device Targets](#12-workflow-for-cross-and-device-targets)
13. [Editor and IDE Integration](#13-editor-and-ide-integration)
14. [Language Server](#14-language-server)
15. [Debug Adapter and Test Integration](#15-debug-adapter-and-test-integration)
16. [Terminal and Shell Integration](#16-terminal-and-shell-integration)
17. [Gaps](#17-gaps)
18. [Pending Conventions](#18-pending-conventions)
19. [Cross-Links](#19-cross-links)

---

# 1. The Workflow at a Glance

| Phase | Command | Detail file | Status |
| :--- | :--- | :--- | :-: |
| create | `vetra new`, `vetra init` | [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) Section 13 | DOCUMENTED |
| edit | editor plus `vetra fmt`, `check`, `lint` | file 9 | DOCUMENTED |
| depend | `vetra pkg add`, `sync`, `update` | [`6-package-manager-and-registry.md`](6-package-manager-and-registry.md) | DOCUMENTED |
| build | `vetra build`, `vetra make`, `vetrac compile` | [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) | DOCUMENTED |
| run | `vetra run`, `vetra exec` | [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) | DOCUMENTED |
| test | `vetra test`, `bench`, `fuzz` | [`8-test-benchmark-and-fuzz-tools.md`](8-test-benchmark-and-fuzz-tools.md) | DOCUMENTED |
| debug and profile | `vetra debug`, `vetra profile` | [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) | DOCUMENTED |
| document | `vetra doc` | file 9 | DOCUMENTED |
| package | `vetra pkg publish --dry-run`, `vetra pkg vendor` | file 6 | DOCUMENTED |
| release | profile `$release`, `--deterministic`, `vetra pkg publish` | Section 8 | DOCUMENTED |

---

# 2. Create a Project

```text
vetra new hello --template=app --license=Apache-2.0
cd hello
vetra new libfoo --template=lib
vetra init --workspace            # in an existing directory, creating a workspace root
```

Result of `app`: `registrar.pkg.yml`, `src/main.vtra` with a `$main` entry, a `$bin` target, `.gitignore` (when `--vcs=git`), an optional `LICENSE`. A project is *a package*; several packages form a workspace with one lock file ([`6-package-manager-and-registry.md`](6-package-manager-and-registry.md) Section 5). `vetra new` refuses invalid names (`ERR_CLI_PACKAGE_NAME_INVALID`) and existing non-empty directories (`ERR_CLI_NEW_TARGET_EXISTS`).

A minimal program, in the style of the conventions (the entry point is `$main`, never `$fn:"main"`; the exit status is the returned `int32`, truncated to `0`..`127`):

```vetra
$pkg: "hello";
$import: { $std::io; }

$fn: main(args: List[string]) -> int32 {
    $std::io::println("hello");
    $ret 0;
}
```

---

# 3. The Edit Loop

| Step | Command | Cost |
| :--- | :--- | :--- |
| format | `vetra fmt` (or in the editor on save) | idempotent |
| type and borrow check | `vetra check` | budget: warm incremental check of an unchanged 1,000-file workspace under 50 ms |
| lint | `vetra lint` | |
| rebuild on change | `vetra run --watch` (debounce 250 ms) or `vetra make -w` (debounce 150 ms, never two overlapping graphs) | content-hash incremental |
| try an expression | `vetra repl` | needs the interpreter engine (DESIGN) |

Incremental compilation is function-level for type checking and optimization and unit-level for object code (file 3, Section 9); a cold and a warm build produce identical artifacts.

---

# 4. Build

| Goal | Command |
| :--- | :--- |
| debug build (default profile) | `vetra build` |
| release build | `vetra build --profile=$release` (CLI spelling; the build-profiles document names the same profile `release`) |
| deterministic release | `vetrac build main.vtra -O3 --lto=thin --deterministic --remap-path-prefix=$PWD=/src` |
| library for others | `vetrac compile --emit=lib` (`--emit=staticlib`, `cdylib`, `wheel` for foreign consumers) |
| inspect | `vetrac emit-ir`, `emit-asm`, `--dump-pipeline-graph`, `--dump-state-machine`, `--dump-vmem-map` |
| custom pipeline | `vetra make` with `build.vtramk` |
| timings | `--timings=html` |

Profiles: `$dev` (`-O0`, full debug info, address sanitizer, overflow checks), `$release` (`-O3`, LTO, stripped or split debug info), plus `$bootstrap`, `$baremetal` and the build-profiles document's `realtime` and `size_opt` (conflict C-3; [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) Section 2.2).

---

# 5. Test

| Goal | Command |
| :--- | :--- |
| all tests | `vetra test --all` |
| one test | `vetra test module::name --exact` |
| list | `vetra test --list` |
| coverage | `vetra test --coverage --coverage-format=lcov` |
| flaky hunting | `vetra test --shuffle --seed=<n>`, `--sched-fuzz`, `--test-threads=1` |
| memory faults | `vetra test --vmem-ecc-inject --ckpt-roundtrip` |
| benchmarks and gate | `vetra bench --save-baseline=main`, `vetra bench --compare=main` |
| fuzz | `vetra fuzz packet_parser_fuzz_target --max-time=60s` |

Tests live beside the code (unit) and in `tests/` (integration, black-box over `$export`).

---

# 6. Run, Debug and Profile

| Goal | Command |
| :--- | :--- |
| run | `vetra run -- args` |
| run a built binary | `vetra exec target/release/app -- args` |
| time and tier peaks | `vetra run --time` |
| debug | `vetra debug ./app --break main --stmac-trace`; reverse: `vetra debug ./app --ttd --record-to run.vttd`, later `vetra debug --replay run.vttd` |
| IDE debug | `vetra debug --dap` (Section 15) |
| profile | `vetra profile ./app --cpu --flamegraph=app.svg` |
| leak check | `vetra profile ./app --leaks=fail` |
| after a crash | `vetra debug --core core.vcore ./app`, or `vetra debug --ckpt <ID>` when `--ckpt-enable` was on |
| resume | `vetra load_from checkpoint <ID>` |

---

# 7. Package and Publish

| Step | Command | Note |
| :--- | :--- | :--- |
| dry run | `vetra pkg publish --dry-run` | steps 1 to 5 of the publish pipeline: metadata, archive, sandboxed rebuild, API check, error-band check |
| publish | `vetra pkg publish` | immutable; `yank` to hide a bad version |
| vendor for hermetic builds | `vetra pkg vendor vendor/` | zero network afterwards |
| audit before release | `vetra pkg audit --strict-hashes --licenses` | |
| SBOM | `vetra pkg sbom --format=spdx` | proposal |
| application bundle | none yet | R6-VDK-16: no `jar` or `jlink` analogue |

---

# 8. Release

A release is a **reproducible** build from a clean checkout:

| Step | Rule |
| :--- | :--- |
| inputs fixed | `pkg.lock` committed; `--locked` (or `--frozen`) |
| toolchain fixed | `$min_vetra` and `$mk_toolchain` with `$vetrac_version` |
| profile | `$release`; `--deterministic`; `SOURCE_DATE_EPOCH` set; `--remap-path-prefix` |
| no host leakage | no `--mcpu=native` |
| verify | `vetra make --verify-determinism=100` (or rebuild and compare hashes) |
| seal | `<artifact>.sha256` and an attestation seal |
| sign | tool PENDING (R6-VDK-14) |
| publish | `vetra pkg publish` for libraries; native binaries are distributed by the user |
| channels, versioning of the release | the VDK's own release process is in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 7 |

The compiler project itself releases the same way: the primitive compiler's release workflow cuts from the release branch only (`dev` to `main` to `v0.0.0` in one direction), publishes a tarball with the static binary, README, interface document and license, the bare binary, `SHA256SUMS` and a build-provenance attestation (`platform/vdk/seed/README.md`).

---

# 9. Continuous Integration

The architecture CLI document's strict CI gate runs five steps in order and stops at the first failure with its exit status:

```text
vetra --json check --all --strict-phase0 --strict-stmac
vetra --json lint --deny-warnings
vetra --json fmt --check
vetra --json test --all --coverage
vetra --json bench --baseline=main
```

| Concern | Rule |
| :--- | :--- |
| exit statuses | `1` compile, `9` lint or format, `4` test or benchmark, `5` memory trap, `10` fuzz artifact, `7` bootstrap mismatch |
| artifacts | JUnit XML (`--junit`), SARIF (`--sarif`), LCOV or Cobertura (`--coverage-format`), benchmark JSON (`--save-baseline`) |
| determinism | `--json` output is sorted by `(file, line, col, code)`, byte identical across runs and worker counts |
| shards | `--shard=<i>/<n>` (proposal) |
| nightly | long fuzz campaigns, `vetra bootstrap --verify-sha256 --cross-arch=x86_64,aarch64`, DDC per release candidate |
| hermetic builds | `--locked --offline`, vendored dependencies, `__mk_shell_sandbox__` |

The repository applies the same policy to itself in shell: the layer runners of `vetra/tests` (file 8, Section 17), gated on `dev`, `main`, `v0.0.0` in that order; tests, the long fuzz campaign and the release workflow are separate workflows on the branches the process names (`primitive-ci`, `primitive-fuzz`, `primitive-release`).

---

# 10. The Bootstrap Workflow (What Runs Today)

Everything in this section runs on a Linux x86-64 host with GNU `as` and `ld`, `sh`, coreutils, `awk`, and (for some oracles) `sha256sum`, `objdump`, `strace`, `setarch`.

| Task | Command | Result |
| :--- | :--- | :--- |
| build the primitive compiler | `sh vetra/platform/vdk/seed/build.sh release [outdir]` (also `debug`, `selftest`) | static `primitive_x86_64` |
| compile a level-0 program | `primitive_x86_64 prog.vtra -o prog [--arena-mb N] [--eol-semicolons]` | static ELF64 |
| rebuild the bootstrap compiler unit | `sh vetra/platform/vdk/tools/amalgam.sh` (`--check` to verify it is current) | `unit/compiler.vtra` |
| build and verify the whole chain | `sh vetra/platform/vdk/compiler/build_chain.sh [--out DIR]` | three generations, byte comparison, exit `0` or `7` |
| compile a program with levels | `bootstrap_compiler prog.vtra -o prog --lang 1` (development: `--feat`, `--root`) | ELF64 |
| compile to a VM image and run | `vmtool compile prog.vtra -o prog.vmar`; `vmtool run prog.vmar`; or `vmtool exec prog.vtra` | verified, run |
| debug on the VM | `vmtool debug prog.vtra` | monitor with reverse execution |
| list an image | `vmtool dis prog.vmar` | listing |
| assemble an image | `sh vetra/platform/vvm/interpreter/tools/assemble.sh in.vasm out.vmar` | `.vmar` |
| run a test suite | `sh vetra/tests/platform/vdk/seed/run.sh`, `bootstrap_compiler/run.sh`, `interpreter/run.sh` | layer summary, exit `0` |
| verify naming laws | `sh vetra/platform/vdk/tools/lint_names.sh` | clean or violations |
| check the repository layout | `sh vetra/tests/tools/check_layout.sh [-c]` | violation list |

Detailed procedures: [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) and [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md). The repository rules a contributor follows: new files only for shared areas, one owner per file, tests first with independent oracles, names without digits or ordinals, work on `dev`.

---

# 11. Workflow for the VM Path

| Step | Today | Designed |
| :--- | :--- | :--- |
| write | a level-0 `.vtra` file | the full language |
| compile | `vmtool compile` | `vetrac compile --emit=vmar` (R6-VDK-06) |
| verify | `vmtool verify` | `vvm verify` |
| run | `vmtool run`, `vmtool exec` | `vvm run`; `vetra run` with an engine selector (R6-VDK-20) |
| debug | `vmtool debug` | `vetra debug` over the agent interface (R6-VDK-15) |
| deploy | copy the `.vmar` and a VM | an application image with a trimmed runtime (R6-VDK-16) |

---

# 12. Workflow for Cross and Device Targets

```text
vetra build --target=aarch64-unknown-linux-gnu --profile=$release --sysroot <dir>
vetra build --target=nvptx64-nvidia-cuda --profile=$release       # device kernels
vetra test --package kernels                                        # device tests are ignored without hardware
```

See [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md): rules for sysroots, host and device split, and emit-and-verify testing.

---

# 13. Editor and IDE Integration

The documents define the following editor-facing facilities; nothing else is defined.

| Facility | Mechanism | Defined by | Status |
| :--- | :--- | :--- | :-: |
| diagnostics in the editor | `--error-format=json\|sarif`, JSON Lines with `fixits` and `applicability` | CLI documents, error conventions | DOCUMENTED |
| quick fixes | machine-applicable fix-its, `vetra check --fix`, `vetra lint --fix` | CLI documents | DOCUMENTED |
| formatting | `vetra fmt --stdin --emit=stdout` | CLI documents | DOCUMENTED |
| project model | `vetra metadata` (JSON package graph, `--format-version=1`), `vetra pkg tree --format=json`, `vetrac --emit=compile-commands` (`vetra make --dump-commands`) | CLI documents | DOCUMENTED |
| documentation | `vetra doc --format=json` (stable item ids) | CLI documents | DOCUMENTED |
| debugging | DAP over stdio or loopback TCP | debug CLI and engine documents | DOCUMENTED |
| test discovery and run | `vetra test --list`, `--message-format=json` events, JUnit | testing document | DOCUMENTED |
| language server | a minimal LSP 3.17 bridge in `$std::devtools::core`: `initialize`, `didOpen`, `didChange`, `didSave`, `publishDiagnostics` (pull and push), `shutdown`, `exit`; positions 0-based line and UTF-16 offsets (or the negotiated `positionEncoding`) | `std-devtools-library.md` Section 5 | DOCUMENTED as a library; no command |
| resilient parsing | the parser returns a tree with `ErrExpr` and `ErrItem` nodes so diagnostics, outline and navigation work on incomplete code | compilation engine Section 2.8 | DOCUMENTED |
| shell | `vetra completions <shell> [--install]` | CLI documents | DOCUMENTED |
| file watching | `$std::fs` watch events (atomic-save patterns of Vim, JetBrains and VS Code emit exactly one `Modified`) | devtools library | DOCUMENTED |
| TUI, GUI, web UI | `$std::devtools::{tui,gui,webui}` libraries for building developer tools | std devtools documents | DOCUMENTED (libraries) |

Not defined anywhere: syntax highlighting grammars, snippets, project-wizard plug-ins for specific IDEs, symbol navigation (go to definition, find references, rename) and completion semantics, code lenses for tests, inlay hints. **PENDING CONVENTION (R6-VDK-13)**.

---

# 14. Language Server

| Aspect | State |
| :--- | :--- |
| command | none (`vetra lsp` is not defined); the bridge is `$std::devtools::core::LspDiagnosticBridge` with `serve_stdio` |
| capabilities defined | diagnostics only (`publishDiagnostics`, `Diagnostic.code`, `codeDescription.href`, `source`, `tags` `Unnecessary=1` and `Deprecated=2`, `relatedInformation`) |
| capabilities not defined | completion, hover, definition, references, rename, formatting request (the formatter exists as a command), code actions beyond fix-its, semantic tokens (the encoding, legend and two-layer model are designed in [`../../std/core/std-syntax-highlighting-library.md`](../../std/core/std-syntax-highlighting-library.md), and the lint, format and check hooks in [`../../std/core/std-lint-and-analysis-library.md`](../../std/core/std-lint-and-analysis-library.md) Section 13; neither defines the server, R6-VDK-13), workspace symbols |
| what the compiler provides for it | resilient parsing, sorted deterministic diagnostics, stable item ids from `vetra doc --format=json`, a content-addressed incremental query graph |
| error code | `ERR_DEVTOOLS_LSP_PROTOCOL` for a malformed request or unsupported method or encoding |

The specification of a complete language server (the command, the feature set, the use of the query graph, the process model) is **PENDING CONVENTION (R6-VDK-13)**. The query model of the compiler (file 3, Section 9) is the natural foundation: every phase is a memoized pure query keyed by content hash.

---

# 15. Debug Adapter and Test Integration

| Integration | Rule |
| :--- | :--- |
| `launch.json` style launch | DAP `launch` arguments mirror `vetra debug` flags (`program`, `args`, `cwd`, `env`, `profile`, `ttd`) |
| time travel in the editor | `supportsStepBack` advertised only with `--ttd` or `--replay` |
| exception filters | `panic`, `recover`, `error-code`, `intr`, and the engine's `vmem_fault`, `e<NNNN>` |
| custom views | requests `vetra/stmacHistory`, `vetra/vmemMap`, `vetra/routines`, `vetra/tcQueues`, `vetra/checkpointStatus` for custom panels |
| stdout contract | only DAP JSON-RPC on `stdout` |
| test explorer | `vetra test --list` for discovery and the JSON Lines event stream for results; JUnit for batch reports |

A VM image has no DAP front end today (the monitor `vmtool debug` is line oriented): R6-VDK-15.

---

# 16. Terminal and Shell Integration

| Feature | Rule |
| :--- | :--- |
| color | `--color=auto\|always\|never`; `NO_COLOR` non-empty forces `never`; `CLICOLOR_FORCE` non-zero forces `always`; `VETRA_COLOR` selects; explicit `--color` wins; `auto` is `never` when `stderr` is not a TTY |
| progress | `term.progress`; disabled with `--json` or without a TTY |
| completions | generated from the same `CommandSpec` that drives `--help`, so they cannot drift |
| aliases | `alias.<name>` in `config.yml`; cannot shadow built-ins |
| pager | `PAGER` for long `--help` and `--explain` output |
| signals | the first `SIGINT` cancels cooperatively, a second within 2 s exits `130`; `SIGPIPE` on a closed `stdout` exits `0` silently |
| Windows | `/` accepted in paths, console UTF-8 enabled, `Ctrl-C` forwarded as `SIGINT`, `STATUS_CONTROL_C_EXIT` reported as `130` |

---

# 17. Gaps

| Id | Gap |
| :-: | :--- |
| W-1 | no IDE plug-in, syntax grammar or snippet specification |
| W-2 | no language-server command or feature set |
| W-3 | no application bundle tool (`jar`, `jlink`, `jpackage` analogues) |
| W-4 | no `vetra` command for the VM path (compile to image, run image) |
| W-5 | no formal "release train" document for the kit |
| W-6 | the application workflow cannot be exercised until `vetra/cli` exists: plan 7 wave W2 builds `cli_main`, `cmd_makefile`, `cmd_execute`, `cmd_compile`, `cmd_pkg`, `cmd_test_bench`, completions |

---

# 18. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-13 | language server and editor integration beyond diagnostics and DAP |
| R6-VDK-15 | one debug front end for native and VM targets |
| R6-VDK-16 | application bundle and runtime trimming |
| R6-VDK-14 | release signing |
| R6-VDK-06, R6-VDK-20 | VM path in the compiler and run drivers |

---

# 19. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) · [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) · [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`14-jdk-comparison.md`](14-jdk-comparison.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../std/devtools/std-devtools-library.md`](../../std/devtools/std-devtools-library.md)
