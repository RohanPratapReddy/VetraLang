# VETRA UNIFIED CLI ARCHITECTURE, COMMANDS & PACKAGE TOOLING (`vetra` / `vetrac`)

- **NOTE**: This specification defines the complete, unified **`vetra`** (and compiler alias **`vetrac`**) Command-Line Interface architecture, global flags, exit codes, package/workspace commands, static verification, testing/benchmarking, translational cache, bootstrap, and shell completions — implemented **100% in pure Vetra** (`vetra/cli/src/*.vtra`) using [`$std::devtools::cli`](../std/devtools/std-devtools-cli-library.md), [`$std::io`](../std/core/std-io-library.md), [`$std::errors`](../std/core/std-errors-library.md), and [`$std::routines`](../std/core/std-routines-library.md).
- **NOTE**: For Makefile/build-DAG & compilation commands (`vetra make`, `vetrac compile`, `vetra build`), see [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md). For execution, debugging, profiling, and `load_from checkpoint`, see [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md). For codebase layout, see [`vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md).
- **NOTE (platform integration)**: the product front doors `vvm` and `vre`, the engine selector `vetra run --engine`, the VDK tool catalog commands (Section 7), the **code-protection** commands `vetra seal` / `vetra keys` and the VBF commands (Section 8, full reference [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md)) and the resolution of the CLI-related conflicts of the platform set ([`../platform/vdk/15-versioning-compatibility-and-conformance.md`](../platform/vdk/15-versioning-compatibility-and-conformance.md) Section 10: Section 9 here) are added by Sections 7 to 9; the grammar, flags and exit statuses of Sections 1 to 6 stay valid and now carry the profile union (1.1.2), the image-launcher statuses (1.2.2) and the `--seal` toggle. Index: [`../platform/0-index.md`](../platform/0-index.md). Sections 8.8 and the reference file Sections 4.3 and 4.4 add the certificate commands `vetra vc` and the recoverable-bytecode commands `vetra dcvbf` (PENDING, R10-DCV-13).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

- **NOTE**: **Execution class of the CLI**: every `vetra` subcommand body is `ASYNC` — the dispatcher spawns the command handler as a `$routine`, receives a `$handle[int32]`, and `$await`s it; file, network, process and registry I/O all complete through `$intr`/`$intr_cycle`. The only `SYNC-GATE` operations touched by the CLI are those owned by the engines it drives (strict durability fence when `vetra pkg sync` commits `pkg.lock`, `vetra checkpoint` zeroization, `$vmem` ECC trap on `vetra run`); the CLI itself adds no blocking gate.
- **NOTE**: CLI diagnostics are the numeric `$enum` `CliToolError` (`@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019")`, variants `ERR_CLI_*`, declared once in Section 6.4); a diagnostic prints as `[E9230] ERR_CLI_BAD_FLAG message` and maps to a process exit status (Section 1.2). The former ordinals `ERR_CLI_nnn` are documented aliases (Section 6.4). `ERR_MK_nnn` and `ERR_BOOT_nnn` stay symbolic names (registry §8.9). Numeric registry codes in CLI output (`E0382`, `E4001`, `E8312`, ...) come from [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8. The library-level error enum for programmatic use is `CliError` (`@error_band("E10540..E10559")`, [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) §7).

# 0. STREAMING AND ASYNC COMMAND BEHAVIOR

**Decision (default).** `run`, `build`, `check`, `debug`, `exec` use the streaming pipeline (source -> VBF/DCVBF -> machine code -> execution; [compilation-engine](../engines/compilation-engine.md) section 0): diagnostics appear as functions finish, `run` starts executing as soon as the entry function is installed, and everything is async. New flags (add-only rows; defaults shown):

| Flag | Applies to | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `--async-compile[=on or off]` | run, build, check, debug, exec | `on` | background compile, verify, tier-up; `off` = deterministic single-task mode |
| `--compile-threads N` | same | cores minus one (min `1`) | compile worker count |
| `--jit-tier {zero,one,two,auto}` | run, exec, debug | `auto` | cap or force execution tier |
| `--fn-arena-limit SIZE` | build, check, run | `16MiB` | per-function working data cap |
| `--eager-load` | run, exec | off | load and verify the whole image first |
| `--dcvbf {full,lines,none}` | build, debug | `lines` release, `full` debug | debug data kept |

Exit classes unchanged. `vetra fmt` and `vetra lint` run on the token stream plus DCVBF tables, not an AST.


## Table of Contents
0. [STREAMING AND ASYNC COMMAND BEHAVIOR](#0-streaming-and-async-command-behavior)
1. [Unified CLI Grammar, Global Flags & Exit Codes](#1-unified-cli-grammar-global-flags--exit-codes)
2. [Complete CLI Command Matrix](#2-complete-cli-command-matrix)
3. [Project, Package, Static Audit, Test, Translate, Bootstrap & Utility Commands](#3-project-static-audit-test-translate--bootstrap-commands)
4. [Pure-Vetra CLI Dispatcher Design](#4-pure-vetra-cli-dispatcher-design-vetraclisrccli_mainvtra)
5. [Flag Resolution, Output Contract & Command Reference Supplement](#5-flag-resolution-output-contract--command-reference-supplement)
6. [Extended Reference: Upstream Tool Parity, Config Layers, Diagnostics, Testing](#6-extended-reference-upstream-tool-parity-config-layers-diagnostics--testing)
7. [Product Front Doors: `vvm`, `vre`, `vetra run --engine` & the VDK Tool Catalog](#7-product-front-doors-vvm-vre-vetra-run---engine--the-vdk-tool-catalog)
8. [Code Protection (Seal), Key Management & VBF: the Command Surface](#8-code-protection-seal-key-management--vbf-the-command-surface) (8.8 certificates and recoverable bytecode)
9. [Reconciliation with the Platform Documents & Pending Conventions of This Integration](#9-reconciliation-with-the-platform-documents--pending-conventions-of-this-integration)

---

# 1. UNIFIED CLI GRAMMAR, GLOBAL FLAGS & EXIT CODES

```text
vetra  [GLOBAL_FLAGS] <COMMAND> [SUBCOMMAND] [COMMAND_FLAGS] [TARGET_OR_FILE...]
vetrac [GLOBAL_FLAGS] <build|compile|emit-ir|emit-asm|emit-vbf|emit-dcvbf|check|bootstrap> [FLAGS] [INPUT...]
vvm    [FLAGS] <run|verify|dis|debug|canon|rehash|sha256|crc32c|fuzz|version> ...      # VVM launcher (Section 7)
vre    [FLAGS] <run|info|verify|list-modules|check-policy|config|seal|keys> ...      # runtime launcher (Section 7)
```

## 1.1 Global Flags (Valid Across Every Command)
| Flag | Values / Default | Behavior |
| :--- | :--- | :--- |
| **`--workspace <path>`** | Path to `registrar.pkg.yml` (default: `./registrar.pkg.yml`) | Resolves workspace root, `$members`, and `$profiles` |
| **`--profile <name>`** | `$dev` (default), `$release`, `$realtime`, `$size_opt`, `$bootstrap`, `$baremetal`; bare aliases `dev`, `release`, `realtime`, `size_opt`, `bootstrap`, `baremetal` (Section 1.1.2) | Applies optimization, `$vmem` ECC, and debug settings |
| **`--target <triple>`** | `x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`, and the virtual target `vvm` (VVM bytecode image, Section 7.4) | Target architecture for build/check/run/migrate |
| **`--mcpu <cpu>`** | `native`, `znver4`, `sapphirerapids`, `neoverse-v2`, `apple-m3` | Enables ISA extensions (AVX-512, AMX, SVE2, SME) |
| **`--vmem-tier <0..5>`** | `auto` (default), `0`..`5` | Overrides default `$vmem` tier ceiling for execution |
| **`-j, --threads <N>`** | `auto` (hardware concurrency) | Sets `$worker_pool` thread count for build/test/run |
| **`--json` / `--sarif`** | Boolean flags | Emits machine-readable JSON or SARIF v2.1.0 diagnostics |
| **`--color <mode>`** | `auto`, `always`, `never` | Controls ANSI diagnostic rendering |
| **`-q, --quiet` / `-v, --verbose`** | Boolean / `-vv` trace | Controls telemetry verbosity (`$profile` / `$tc` logs) |
| **`-C, --cwd <dir>`** | Current directory | Changes directory before resolving `--workspace` (cargo `-C`, `make -C`, `git -C`) |
| **`--offline`** | Boolean (default `false`) | Forbids registry/network access; resolution uses `pkg.lock` + local cache only (cargo `--offline`, `pip --no-index`, `mvn -o`, `gradle --offline`) |
| **`--locked` / `--frozen`** | Boolean | `--locked`: fail if `pkg.lock` would change (cargo `--locked`); `--frozen` = `--locked` + `--offline` |
| **`--config <key=value>`** | Repeatable | Per-invocation override of a config-layer key (Section 6.2); parsed as YAML scalar/flow value (cargo `--config`, `git -c`, `gcc -D`-style) |
| **`--message-format <fmt>`** | `human` (default), `short`, `json`, `sarif` | Superset selector for `--json` / `--sarif`; `--json` == `--message-format=json` (cargo `--message-format`, `gcc -fdiagnostics-format`); diagnostic *rendering* is selected by `--error-format=human\|short\|json\|sarif` (conventions error-handling §3; `--diag-format` is a deprecated alias of `--error-format`) |
| **`--manifest-path <file>`** | Path to a `registrar.pkg.yml` | Alias of `--workspace` restricted to a single package file (cargo `--manifest-path`) |
| **`-h, --help` / `-V, --version`** | Boolean | `--help` prints grammar for the (sub)command; `--version` prints `vetra <semver> (<git-sha> <date>) <host-triple>` and exits `0` |
| **`--seal <list>` / `--no-seal`** | `off` (default) or a comma list of `internal`, `share`, `cross` | Code-protection scopes (Section 8): signature/encryption enforcement and production of sealed artifacts. Accepted by every command, effective only for the commands of Section 8.4 (elsewhere ignored with `W_CLI_SEAL_IGNORED`); `off` cannot be combined with other values (`ERR_CLI_BAD_FLAG`); `--no-seal` is honored only where policy permits |
| **`--` (separator)** | — | Ends flag parsing; the rest is `APP_ARGS` (Section 5.1) |

Global-flag typing is normative (all parsed by `$std::devtools::cli::CliParser`; see [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) §2 for validators): `--threads` is `u32` (`0`/`auto` = hardware concurrency), `--vmem-tier` is `u8 in 0..=5` or the literal `auto`, `--target` is validated against the target registry in [`docs/vetra/targets.md`](../vetra/targets.md) (unknown triple -> `ERR_CLI_BAD_FLAG` with a Damerau-Levenshtein "did you mean" suggestion), `--mcpu` is validated against the selected target's CPU table.

### 1.1.1 Upstream Global-Flag Parity
| Concern | cargo / rustc | gcc / clang | pip / python | mvn / gradle | go | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Working directory | `-C` (unstable) | `-C dir` (make) | `-C`/`--directory` (pytest `--rootdir`) | `-f pom.xml` / `-p dir` | `-C dir` | `-C, --cwd` |
| Verbosity | `-v`, `-vv`, `-q` | `-v`, `-###` | `-v`/`-vv`/`-q` | `-X`/`-q` / `--info`,`--debug`,`-q` | `-v`, `-x` | `-v`, `-vv`, `-q` |
| Offline / locked | `--offline`, `--locked`, `--frozen` | n/a | `--no-index`, `--require-hashes` | `-o` / `--offline` | `GOFLAGS=-mod=vendor` | `--offline`, `--locked`, `--frozen` |
| Parallel jobs | `-j` | `-j` (make) | `-n` (pytest-xdist) | `-T 1C` / `--parallel` | `-p` | `-j, --threads` |
| Machine output | `--message-format=json` | `-fdiagnostics-format=json`/`sarif` | `--report-log` | `--json` plugins | `-json` | `--json`, `--sarif`, `--message-format` |
| Target | `--target` | `-target`, `-march` | n/a | `-Dmaven.compiler.target` | `GOOS/GOARCH` | `--target`, `--mcpu` |
| Config override | `--config` | `-D`, `-Wl,` | `-c`/`--config-settings` | `-D`, `-P` | `-ldflags` | `--config key=value` |
| Color | `--color` | `-fdiagnostics-color` | `--color` | `-Dstyle.color` | n/a | `--color` + `NO_COLOR` |
| Not provided | JVM `-Xmx` heap flags, Python `-X` implementation flags, GIL toggles (`-X gil=0`) — N-A: no VM heap/GIL; use `--vmem-tier` and `$worker_pool` sizing | | | | | |

### 1.1.2 Profile Names (Resolution of Conflict C-3 / R6-VDK-09)
The CLI documents (`$dev`, `$release`, `$bootstrap`, `$baremetal`) and the build-profiles document ([`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) Section 3: `dev`, `release`, `realtime`, `size_opt`, implied `test`) named different sets. **One set is normative for every command**, the union below; the `$`-spelling is canonical in manifests and diagnostics, the bare spelling is an exact alias that avoids shell expansion of `$release` (an unquoted `--profile=$release` is expanded by POSIX shells; both `--profile='$release'` and `--profile=release` select the same profile).

| Canonical | Bare alias | Source | Selectable with `--profile` | Notes |
| :--- | :--- | :--- | :-: | :--- |
| `$dev` | `dev` | both | yes (default) | `-O0`, `--ecc=off` allowed, debug info, assertions |
| `$release` | `release` | both | yes | `-O3`, `thin` LTO, canonical `fmt.indent` gate |
| `$realtime` | `realtime` | build-profiles | yes | deterministic timing, `$zero_allocation` |
| `$size_opt` | `size_opt` | build-profiles | yes | size-first optimization |
| `$test` | `test` | build-profiles | **no**: implied by `vetra test`, `bench`, `fuzz` | `--profile=test` is `ERR_CLI_BAD_FLAG` outside those commands |
| `$bootstrap` | `bootstrap` | CLI | yes | `--deterministic`, Stage-0/1 arena budget |
| `$baremetal` | `baremetal` | CLI | yes | cannot `run` on a hosted OS (`ERR_CLI_BAREMETAL_NOT_RUNNABLE`) |

Custom profiles declared in `registrar.pkg.yml` (`$profile: ($name <- "ci_fuzz"; $inherits <- "dev")`) are selectable by their declared name. `VETRA_PROFILE` and `$profiles` keys accept both spellings; an unknown name is `ERR_CLI_BAD_FLAG` with a Damerau-Levenshtein suggestion. The VM build (`--emit=vmar`) honors every profile of the table.

## 1.2 Standard Exit Codes (`0`–`127`, plus `128`+ signal exits)
| Code | Meaning | Code | Meaning |
| :--- | :--- | :--- | :--- |
| `0` | Success | `1` | Compilation, semantic, or Phase-0/anti-dunder error |
| `2` | CLI argument / flag parse error (`ERR_CLI_BAD_FLAG`) | `3` | Missing `registrar.pkg.yml` or `*.vtramk` build file |
| `4` | Test / assertion / benchmark regression failure | `5` | `$vmem` / ECC / `PWR_FAIL` runtime trap |
| `6` | Checkpoint decrypt / TTL-expired / integrity failure | `7` | Bootstrap `Stage 2 != Stage 3` SHA-256 mismatch (`ERR_BOOT_012`) |
| `8` | Registry / network / signature failure during `pkg *` (`ERR_CLI_REGISTRY_UNREACHABLE`, `ERR_CLI_OFFLINE_CACHE_MISS`, `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH`, `ERR_CLI_ARCHIVE_REJECTED`) | `9` | Lint/format policy violation (`vetra lint --deny-warnings`, `fmt --check`) with no compile error |
| `10` | Fuzz target crash artifact written (`vetra fuzz`) | `11` | `vetra doc --test` doctest failure |
| `64`, `68`–`78` | Reserved: BSD `sysexits.h` parity for embedders (`EX_USAGE=64` ... `EX_CONFIG=78`); never emitted by `vetra` | `128`+ | POSIX signal termination `128 + signo` (Section 5.3) |
| `65` | Image or container **rejected** before it ran: VVM verifier rejection, sealed container refused by the seal layer (`SealError`), negative `vetra seal verify`; signature, trust or revocation class failures of `vetra vc` and `vetra dcvbf` (R9-CLI-14, RESOLVED: `8` stays the registry and network class; Section 1.2.2) | `66` | Image or container file unreadable (Section 1.2.2) |
| `67` | Image cannot be loaded (structure, arena, unresolved module; Section 1.2.2) | | |

Exit status is the **numerically smallest class that applies** when several fail in one invocation, except that signal exits (`128`+) and `5`/`6` runtime traps always win over `1`/`4`/`9`. `65`/`66`/`67` are launcher outcomes: they cannot co-occur with a build class in one command (a failed implicit build never reaches the launcher). `ExitCode` (`$std::devtools::cli`) is the typed mirror of this table (exempt from `@error_band`, registry §8.13; the discriminants are process statuses, not registry codes).

### 1.2.2 The Image-Launcher Statuses `65`–`67` (Resolution of the `64`–`78` Overlap, R6-VRE-02 / R6-VVM-09)
The `64`–`78` range was reserved for embedders and said to be "never emitted by `vetra`", while the implemented image tool `vmtool` already emits `65`, `66`, `67`, and the sealing set maps its image rejections to `65`. **Both statements are reconciled as follows**: the range stays reserved, **except three statuses that are assigned to the image-launcher family** and are the only ones ever emitted from it.

| Status | Meaning | Emitted by |
| :-: | :--- | :--- |
| `65` | verifier rejection of a `.vmar`; a sealed container or sealed image refused before running (any `SealError` raised by the verification gate); negative result of `vetra seal verify`; signature, trust or revocation class `VcError` of `vetra vc` and `vetra dcvbf` (R9-CLI-14, RESOLVED: one rule, signature, trust and revocation failures exit `65` while `8` stays the registry and network class) | `vvm run\|verify\|debug`, `vre run`, `vetra run` / `vetra debug` on the `vm` engine, `vetra exec` on a sealed wrapper, `vetra seal verify\|inspect`, `vetra image verify` |
| `66` | image or container file unreadable | same |
| `67` | image failed to load: structure, arena allocation, unresolved module (`ERR_MOD_001`) | same |

Rules: (1) no other `vetra` command emits a status in `64`–`78`; (2) a program's own status may equal `65` (the run CLI forwards `$main`'s value truncated to `0`..`127`), so every launcher with `--json` adds `"exit_origin": "program" | "launcher" | "signal"` to its final record; (3) the machine-trap difference (`$vmem`/ECC trap `5` under `vetra run` versus a VVM trap `1` with `vetra: runtime trap (<reason>)` under `vvm`/`vre`) is kept: the status follows the front door (`vetra` table for `vetra run` on the native engine, VVM table on `vvm`; on the `vm` engine under `vetra run` the VVM trap is `1`); (4) **sealing introduces no new process status**: build-time seal failures exit `1`, launcher rejections `65`, debugger denials `1`, lock timeouts `1`, signals `128 + signo`.

### 1.2.1 Exit-Code Parity with Upstream Tools
| Situation | cargo | gcc / make | pytest / pip | mvn / gradle | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Usage error | `1` (clap: `2`) | `1` / `2` (make) | `2` (pytest usage) / `2` | `1` | `2` |
| Build/compile failure | `101` for panics, `1` for build | `1` | n/a | `1` | `1` |
| Test failure | `101` | n/a | `1` (tests failed), `5` (no tests) | `1` | `4` |
| No tests collected | `0` | n/a | `5` | `0` | `0` plus warning `W_CLI_NO_TESTS` (`4` with `--fail-if-empty`) |
| Interrupted | `130` | `130` | `2`/`130` | `130` | `130` (`SIGINT`) |

---

# 2. COMPLETE CLI COMMAND MATRIX

| Command Group | Commands & Subcommands | Backing Specification |
| :--- | :--- | :--- |
| **Build & Make** | `vetra make`, `vetra build`, `vetrac compile`, `vetrac emit-ir`, `vetrac emit-asm` | [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) |
| **Execute & Checkpoint** | `vetra run`, `vetra exec`, `vetra load_from checkpoint`, `vetra checkpoint {list,inspect,verify,prune,export,import}` | [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) |
| **Debug & Profile** | `vetra debug`, `vetra profile` | [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) |
| **Project & Packages** | `vetra new <name>`, `vetra init`, `vetra pkg {add,remove,update,sync,publish,tree,audit}` | [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) |
| **Static Audit & Docs** | `vetra check`, `vetra fmt`, `vetra lint`, `vetra doc` | [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md), [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) |
| **Testing & Fuzzing** | `vetra test`, `vetra bench`, `vetra fuzz` | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) |
| **Translational Bridge** | `vetra translate`, `vetra cache {--list-translate,--clean-translate}` | [`translational-engine.md`](../engines/translational-engine.md) |
| **Bootstrap & Shell** | `vetra bootstrap`, `vetra completions <bash\|zsh\|fish\|powershell>` | [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) |
| **Product front doors** | `vvm {run,verify,dis,debug,canon,rehash,sha256,crc32c,fuzz,version}`, `vre {run,info,verify,list-modules,check-policy,config}`, `vetra run --engine=auto\|native\|vm`, `vetra {vvm,vre} <sub>`, `vetra runtime {install,list,use,remove,verify}`, `vetra tools {list,which,info}`, `vetra image {verify,dis,canon,finalize,sha256,crc32c,fuzz}`, `vetra asm` | Section 7 of this document; [`../platform/vvm/12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md), [`../platform/vre/2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md), [`../platform/vdk/2-tool-catalog-and-command-line-reference.md`](../platform/vdk/2-tool-catalog-and-command-line-reference.md) |
| **VBF tools** | `vetrac emit-vbf`, `vetrac compile --emit=vbf`, `vetra vbf {inspect,verify,dis,asm,canon,strip,hash,link,diff,patch,lower,upgrade}`, `vre rematerialize` | Section 8.7; [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 6; [`../platform/vbf/19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md) |
| **Certificates (VC)** | `vetra vc {issue,verify,revoke,show,export,csr,import,list,vrl}` | Section 8.8; [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 4.3; [`../platform/seal/22-vc-cli-commands.md`](../platform/seal/22-vc-cli-commands.md) |
| **Recoverable bytecode (DCVBF)** | `vetrac emit-dcvbf`, `vetra dcvbf {emit,decompile,inspect,verify,strip-recovery,rewrap,approve}`, `vetra seal rewrap --recovery` | Section 8.8; [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 4.4; [`../platform/dcvbf/13-cli-commands.md`](../platform/dcvbf/13-cli-commands.md) |
| **Code protection (seal, keys)** | `vetra seal`, `vetra seal {verify,inspect,rewrap,materialize,cache,audit,export}`, `vetra keys {init,show,list,export-public,import-public,trust,untrust,revoke,rotate,retire,enroll,backup,restore,fingerprint,sync-revocations}`, `--seal`, `--seal-*` | Section 8; [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md); [`../platform/seal/5-cli-commands-and-toggles.md`](../platform/seal/5-cli-commands-and-toggles.md) |
| **Utility & Introspection** | `vetra clean`, `vetra explain <code>`, `vetra env`, `vetra version`, `vetra metadata`, `vetra repl`, `vetra install` / `vetra uninstall` | Section 3.6 of this document; `vetra repl` -> [`interpreter-engine.md`](../engines/interpreter-engine.md) |

- Every command listed above is reachable as `vetra <command>`; `vetrac` is the compiler-only alias exposing `build\|compile\|emit-ir\|emit-asm\|check\|bootstrap` (Section 1). `vetra <external>` falls back to an executable named `vetra-<external>` on `$PATH` (git/cargo external-subcommand convention); built-in command names always win and cannot be shadowed.
- Backing-spec cross-check: `vetra check` diagnostics follow [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §3; `vetra pkg` semantics (MVS, `pkg.lock`, workspaces) follow [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) §1–§3; directory packages (`vpi.vtra`: a directory with `vpi.vtra` is a package and `$import: pkg::dir` resolves to it) follow §10 of the same document, and `vetra pkg tree --edges=normal` prints packages with their `vpi.vtra` facade paths; `vetra test/bench/fuzz` follow [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) §1–§3.

---

# 3. PROJECT, STATIC AUDIT, TEST, TRANSLATE & BOOTSTRAP COMMANDS

Notation used in the usage blocks below: `<x>` required, `[x]` optional, `a|b` alternatives, `...` repeatable. Flags may be written `--flag value` or `--flag=value`; boolean flags accept `--flag` / `--no-flag`. Every command also accepts all global flags of Section 1.1.

## 3.1 `vetra new` / `vetra init`
```text
vetra new <project_name> [--template=app|lib|baremetal|ml_dl|server|workspace|plugin|image]
                         [--vcs=git|none] [--edition=2026] [--license=<spdx>] [--name=<pkg_name>] [--path=<dir>]
vetra init [--workspace] [--template=...] [--edition=2026] [--force]
```
| Flag | Default | Behaviour |
| :--- | :--- | :--- |
| `--template` | `app` | `app`: `src/main.vtra` + `$bin`; `lib`: `src/lib.vtra` + one `$export` block (target form after the vpi.vtra step: `src/vpi.vtra`, [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10, PENDING owner confirmation); `baremetal`: `$profile=$baremetal`, linker script stub, no `$std::io` dependency; `ml_dl`: `$std::dl` + `$tensor` skeleton; `server`: `$std::backend` skeleton; `workspace`: root `registrar.pkg.yml` with `$members: []`; `plugin`: crate-type-style dynamic library exporting an `$ffi` surface |
| `--vcs` | `git` | Writes `.gitignore` (`/target`, `/.cache`, `pkg.lock` kept for `app`, ignored for `lib` like cargo) when `git` |
| `--edition` | newest | Writes `$edition` into `registrar.pkg.yml` (modules doc §1.1) |
| `--license` | none | SPDX identifier; also emits `LICENSE` header from the SPDX template store |
| `--force` (`init`) | `false` | Allows `init` in a non-empty directory; never overwrites an existing `registrar.pkg.yml` |

- **`--template` versus `--lib|--bin` (Resolution of Conflict C-4)**: `--template` is the canonical scaffold selector (command-grammar owner). The modules document's `vetra new <name> [--lib|--bin]` is accepted as **exact shorthand**: `--lib` equals `--template=lib` and `--bin` equals `--template=app`; combining a shorthand with `--template` (or `--lib` with `--bin`) is `ERR_CLI_BAD_FLAG`, exit `2`. Template `image` (**PENDING CONVENTION R9-CLI-02**) scaffolds an `app` whose `registrar.pkg.yml` pins `run.engine: vm` and a default `--emit=vmar` build for the virtual target `vvm` (Section 7.4); the accepted values become `app|lib|baremetal|ml_dl|server|workspace|plugin|image`.
- `vetra new` refuses names that are not valid package identifiers (`[a-z][a-z0-9_-]{0,63}`), reserved `$`-keywords, or Phase-0 dunder-shaped names (`ERR_CLI_PACKAGE_NAME_INVALID`, exit `2`); an existing target directory is `ERR_CLI_NEW_TARGET_EXISTS`.
- Complexity: O(template files); writes are `ASYNC` and fenced by a single directory-level strict durability fence (`SYNC-GATE`: strict durability fence) so a crash never leaves a half-written project.

## 3.2 `vetra pkg` — Dependency & Package Management
```text
vetra pkg add <pkg_name>[@<req>] [--version=^1.0] [--git=<url> [--branch=<b>|--tag=<t>|--rev=<sha>]]
                                 [--path=<dir>] [--registry=<url|name>] [--dev|--build] [--optional]
                                 [--features=a,b] [--no-default-features] [--rename=<alias>] [--dry-run]
vetra pkg remove <pkg_name>... [--dev|--build] [--dry-run]
vetra pkg update [pkg_name...] [--precise=<ver>] [--aggressive] [--dry-run] [--breaking]
vetra pkg sync [--frozen-lockfile] [--no-dev] [--only=<member>] [--vendor-dir=<dir>]
vetra pkg tree [--duplicates] [--invert=<pkg>] [--depth=<n>] [--prune=<pkg>] [--format=text|json|dot|spdx|cyclonedx] [--edges=normal,dev,build,features]
vetra pkg audit [--strict-hashes] [--json] [--deny=<severity>] [--ignore=<advisory_id>] [--db=<path|url>]
vetra pkg publish [--dry-run] [--allow-dirty] [--no-verify] [--registry=<name>] [--token-env=<VAR>] [--package=<member>]
vetra pkg search <query> [--limit=<n>] [--registry=<name>]
vetra pkg info <pkg_name>[@<ver>] [--json]
vetra pkg why <pkg_name>               # shortest dependency path(s) from the root (npm explain / cargo tree -i)
vetra pkg outdated [--workspace] [--aggressive] [--exit-code]
vetra pkg verify [--strict-hashes]     # re-hash vendored/cached sources against pkg.lock (cargo verify-project + pip check)
vetra pkg vendor <dir> [--versioned-dirs]   # copy all sources into <dir> for hermetic builds (cargo vendor)
vetra pkg fetch [--target=<triple>]     # pre-populate the cache without building (cargo fetch, pip download, mvn dependency:go-offline)
vetra pkg yank <pkg_name>@<ver> [--undo] [--registry=<name>]
vetra pkg owner <pkg_name> [--add=<id>|--remove=<id>|--list]
vetra pkg login [--registry=<name>] [--token-stdin]
vetra pkg logout [--registry=<name>]
vetra pkg cache <info|clean|gc> [--max-age=<dur>] [--max-size=<size>]
vetra pkg facades [--to-vpi] [--check] [--path=<dir>]   # PENDING: list directory packages (vpi.vtra); --to-vpi rewrites mod.vtra / <m>.vtra facades to <m>/vpi.vtra; --check only reports (exit 1 when a rewrite is needed)
```
| Subcommand | Reads | Writes | Execution class | Exit codes |
| :--- | :--- | :--- | :--- | :--- |
| `add` / `remove` | `registrar.pkg.yml` | `registrar.pkg.yml` (round-trip preserving comments/order), `pkg.lock` | `ASYNC` (registry index fetch), manifest commit = `SYNC-GATE` strict durability fence | `0`, `2`, `3`, `8` |
| `update` | manifest, lock, registry index | `pkg.lock` | `ASYNC` | `0`, `3`, `8` |
| `sync` | manifest, `pkg.lock` | cache, optional vendor dir | `ASYNC`; with `--frozen-lockfile` fails `3` if lock is missing/out of date | `0`, `3`, `8` |
| `tree` / `why` / `outdated` | manifest, lock | stdout only | `ASYNC` (read-only) | `0`, `3` (`outdated --exit-code`: `1` when updates exist) |
| `audit` | lock, advisory db | stdout / `--json` | `ASYNC` | `0`, `1` (advisory >= `--deny`), `8` |
| `publish` | manifest, sources | registry upload, git tag if configured | `ASYNC`; Ed25519/ECDSA signing via `$std::crypto`; validates the directory-package tree first (no orphan, no `ERR_PKG_VPI_*`, reported as `ERR_PKG_016`) | `0`, `3`, `8` |
| `facades` | source tree | source tree (`--to-vpi` only; never touches `pkg.lock` content, the tree hash changes by design) | `ASYNC` file I/O | `0`, `1` (`--check`), `3` |

Semantics (normative):
1. **Resolution** is Minimal Version Selection (modules doc §2.2): `add pkg --version=^1.0` records the constraint, resolves the *minimum* satisfying version for each requirement, never "newest". `update` is the only command that raises locked versions; `--precise=<ver>` pins one package; `--aggressive` also raises transitive packages whose constraints allow it.
2. **Lockfile**: `pkg.lock` records name, version, source (registry URL / git rev / path), and a content hash (`sha256`) per package; `--strict-hashes` (audit/verify) fails if any recorded hash is missing or algorithm-downgraded (e.g. `sha1`) — parity with `pip --require-hashes` and `Cargo.lock` checksums.
3. **Source kinds**: registry (`--registry`), git (`--git` + one of `--branch|--tag|--rev`, default branch HEAD resolved to a rev and locked), path (`--path`, never published; `publish` rejects path-only dependencies unless a `version` accompanies them, as in cargo).
4. **Dependency kinds**: normal, `--dev` (tests/benches/examples only), `--build` (build scripts and `.vtramk` helper code); semantics in modules doc §6 (`GAP-CONV-05`).
5. **Features**: `--features`/`--no-default-features` follow the `$features` table of the manifest; feature unification across the workspace is additive-only (same as cargo resolver 2).
6. **Offline/locked**: with `--offline` or `--frozen`, a missing cache entry is `ERR_CLI_OFFLINE_CACHE_MISS` (exit `8`); with `--locked`, any lock change is `ERR_CLI_LOCKFILE_WOULD_CHANGE` (exit `3`).
7. **Sealed artifacts**: `vetra pkg publish` publishes sealed or signed artifacts as opaque files and never seals implicitly (a sealed upload needs `--seal=share` or `seal.share`); `--sealed-only` and `--require-signed-deps` are proposed gates (makefile document Section 3.3.12, **PENDING CONVENTION R9-CLI-10**); registry signatures stay separate from seal signatures.
8. **Security**: registry index and package archives are verified against the registry's signing key (`ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` on mismatch); package archives are extracted into a staging directory with path-traversal (`..`, absolute path, symlink-escape) rejection before commit (`ERR_CLI_ARCHIVE_REJECTED`).

```vetra
# Worked example: parse "name@req" and decide dependency kind for `vetra pkg add`.
$enum: PkgKind { Normal, Dev, Build }

$struct: PkgSpec {
    $var: string name;
    $var: Option[string] req;
    $var: PkgKind kind;
    $var: Option[string] registry;
}

$fn:"parse_pkg_spec"(string raw, bool dev, bool build) -> Result[PkgSpec, string] {
    $if (dev && build) {
        $ret Result::Err("ERR_CLI_BAD_FLAG: --dev and --build are mutually exclusive");
    }
    $var: u64 at <- raw.find("@").unwrap_or(raw.len());
    $var: string name <- raw.slice(0, at);
    $if (name.is_empty() || !is_valid_pkg_ident(name)) {
        $ret Result::Err(f"ERR_CLI_PACKAGE_NAME_INVALID: invalid package name '{name}'");
    }
    $var: Option[string] req <- $if (at < raw.len()) { Option::Some(raw.slice(at + 1, raw.len())) } $else { Option::None };
    $var: PkgKind kind <- $if (dev) { PkgKind::Dev } $else { $if (build) { PkgKind::Build } $else { PkgKind::Normal } };
    $ret Result::Ok(PkgSpec { name: name, req: req, kind: kind, registry: Option::None });
}

$test: "pkg_spec_parsing_smoke" {
    $var: PkgSpec s <- parse_pkg_spec("crypto-core@^2.1.0", false, false)?;
    assert_exact(s.name === "crypto-core");
    assert_exact(s.req === Option::Some("^2.1.0"));
    assert_true(parse_pkg_spec("x", true, true).is_err());
}
```

## 3.3 `vetra check`, `vetra fmt`, `vetra lint`, `vetra doc`
- **`vetra check [--all] [--package=<m>...] [--exclude=<m>...] [--strict-phase0] [--strict-stmac] [--emit-diagnostics=<path>] [--fix]`**: Runs lexer, parser, Phase-0 `__xxx__` width/closed-registry audit (`E0801`–`E0808`), class anti-dunder `$_`/`_$` audit (`E0809`/`E0810`), `$stmac` `$struct: $state_*` invariant check (`E4001`), `$export` guard (`ERR_MOD_501`/`WARN_MOD_401`), `E0811` legacy `ret`/`yld`/`yield`/`$return:` audit, `E0812`/`E0813` unterminated `/? ?/` and triple-quote audit, `E0814` missing `__pipeline__` engine dunder audit, error-band audit (`E1100`–`E1119`, [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.5) and `$borrow_checker` (`E0382`) without emitting machine code. `--fix` applies only machine-applicable fix-its (e.g. `E0811` `ret` -> `$ret`); it refuses a dirty working tree unless `--allow-dirty`. Parity: `cargo check`, `cc -fsyntax-only`, `mypy`, `javac -proc:none`. `check`, like `compile`, `build` and `emit-vbf`, also takes the feature switches `--disable=<name,...>`, `--enable=<name,...>` and `--preset=kernel` ([`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md), Section 3.3.4a); `test` does not.
- **`vetra fmt [--check] [--write] [--stdin] [--emit=files|stdout|diff] [--config=<path>] [--files=<glob>...]`**: Canonical `$xxx` formatter (4-space indent, semicolon/brace alignment, `$import`/`$export` sorting). Idempotent (`fmt(fmt(x)) == fmt(x)`), comment-preserving (`#` and `/? ?/` are never reflowed), docstring-preserving (`'''`/`"""` bodies are byte-identical). `--check` prints a unified diff and exits `9` if any file would change (rustfmt `--check`, `black --check`, `clang-format --dry-run -Werror`). Formatter never touches text inside `f"..."` interpolation braces except whitespace around the expression. **Formatter version identity (PENDING CONVENTION R10-DCV-02, CLI id R9-CLI-17)**: the recoverable-bytecode set needs the formatter to be a frozen, versioned function, so `vetra fmt` gains `--print-ident` (print the formatter version identity `fmt_ident` and exit `0`), `--ident=<fmt_ident>` (select an installed frozen identity; an identity that is not installed is `ERR_DCV_FORMATTER_MISMATCH`, exit `1`) and the key `fmt_ident` in every `--json` record of a run; the output rules per identity are frozen and covered by a conformance suite ([`../platform/dcvbf/4-round-trip-fidelity-levels.md`](../platform/dcvbf/4-round-trip-fidelity-levels.md)). No new exit status.
- **`vetra lint [--deny-warnings] [--fix] [--allow=<rule>...] [--warn=<rule>...] [--deny=<rule>...] [--forbid=<rule>...] [--cap-lints=<level>] [--list-rules] [--explain=<rule>]`**: Checks unused `$var`, dead `$stmac` states, non-exhaustive `$switch`, missing `$vmem` tier hints, unreachable code after `$ret`/`$break`/`$continue`, `$yield` inside a non-routine, accidental `==` between `float` operands (use `===` or tolerance), shadowed loop labels, `if let` irrefutable patterns, `$par_for` with `&mut` captures, and `$select` arms with no `$default`/`$timeout` in a `$nano_routine` (blocks forever). Rule levels follow clippy/ruff/checkstyle: `allow < warn < deny < forbid`; `forbid` cannot be overridden by `@warn`/`@error` attributes ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §3.3). `--deny-warnings` is equivalent to `--deny=warnings` and exits `9` when anything fires.
- **`vetra doc [--open] [--output=./target/doc] [--no-deps] [--document-private-items] [--test] [--format=html|md|json] [--theme=light|dark|auto]`**: Generates cross-linked HTML/Markdown API docs from docstrings (`'''`/`"""` first statements; `$keep_docs` is required to keep docs in `$release` binaries) and `$export` surfaces. `--test` compiles and runs every ```vetra fence in docstrings as a doctest (rustdoc `--test`, Python `doctest`, Java `jshell`-style snippets); failures exit `11`. `--format=json` emits the machine-readable item graph (rustdoc JSON parity) with stable item ids.

```vetra
# Worked example: a `fmt --check`/`lint` gate that aggregates diagnostics as JSON Lines and sets the exit class.
$struct: GateReport { $var: u32 fmt_dirty; $var: u32 lint_hits; $var: u32 errors; }

$fn:"gate_exit_class"(GateReport r) -> int32 {
    $if (r.errors > 0)    { $ret 1; }     # compile/semantic error wins
    $if (r.lint_hits > 0 || r.fmt_dirty > 0) { $ret 9; }
    $ret 0;
}

$test: "gate_exit_class_table" {
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 0, lint_hits: 0, errors: 0 }) === 0);
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 2, lint_hits: 0, errors: 0 }) === 9);
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 2, lint_hits: 3, errors: 1 }) === 1);
}
```

## 3.4 `vetra test`, `vetra bench`, `vetra fuzz`
```text
vetra test [filter] [--all] [--vmem-ecc-inject] [--ckpt-roundtrip] [--coverage] [--sarif]
           [--list] [--exact] [--skip=<filter>...] [--ignored|--include-ignored] [--shuffle [--seed=<u64>]]
           [--test-threads=<n|auto>] [--shared-folder] [--timeout=<dur>] [--fail-fast|--no-fail-fast] [--nocapture]
           [--junit=<path>] [--sched-fuzz] [--deadlock-check] [--fail-if-empty] [--doc] [--package=<m>...] [--exclude=<m>...]
vetra bench [filter] [--warmup=10] [--iters=1000] [--big-o] [--baseline=main]
            [--save-baseline=<name>] [--compare=<name>] [--noise-threshold=<pct>] [--json] [--pmu=<events>] [--no-run]
vetra fuzz <target_fn> [--max-time=60s] [--seed=42] [--corpus=./corpus]
           [--runs=<n>] [--jobs=<n>] [--dict=<file>] [--max-len=<bytes>] [--minimize=<artifact>] [--cmin]
           [--sanitizer=none|address|memory|thread|vmem-ecc] [--artifact-dir=<dir>]
```
| Flag | Default | Semantics (testing engine §1–§3) |
| :--- | :--- | :--- |
| `filter` | all `$test` | Substring match on the test path `module::name`; `--exact` requires full equality (cargo test, pytest `-k`, gtest `--gtest_filter`) |
| `--list` | off | Print discovered `$test`/`$bench`/`$fuzz` ids, one per line (`pytest --collect-only`, `cargo test -- --list`); never runs anything |
| `--ignored` / `--include-ignored` | off | Run only / also tests marked with the ignore attribute defined in the testing doc |
| `--shuffle` / `--seed` | off / random, printed | Deterministic schedule permutation of test order; the seed is always printed so a failure is reproducible (`pytest-randomly`, `cargo test -Zrandomize`) |
| `--test-threads` | `auto` (the number of processors); `1` with `--shared-folder` | Number of concurrent `$routine` test workers; `1` forces serial. Without the flag a count from `-j`/`--threads`, `VETRA_THREADS` or `build.jobs` is used, except with `--shared-folder`. The runner as built runs that many tests of one file at once |
| `--shared-folder` | off (each test runs in a new, empty working folder) | Run the tests in the folder `vetra test` was started in |
| `--exclude` | none | At a workspace root without named sources: leave a member out of `--all` or of the default members. It goes without `--package`; an unknown name is `ERR_CLI_WORKSPACE_MEMBER_MISSING` |
| `--timeout` | `60s` per test | Cooperative cancellation through `CancelToken`, then forced `$routine` teardown; timeout is a failure (`4`) |
| `--vmem-ecc-inject` | off | Injects single-bit/double-bit ECC faults into `$vmem` pages (`E8312`) to exercise scrubbers |
| `--ckpt-roundtrip` | off | Saves then restores a checkpoint after every `$stmac` transition and compares state (`E8314`) |
| `--sched-fuzz` | off | Runs the deterministic schedule-permutation race detector (`$test_concurrent`) |
| `--deadlock-check` | off | Monitors `$chan` queues and lock graphs for stall cycles |
| `--coverage` | off | Emits line/branch/`$stmac`-transition coverage; formats `lcov`, `cobertura`, `sarif` (select with `--coverage-format`) |
| `--junit` | none | Writes JUnit XML (JUnit/Surefire/pytest-junitxml parity) |
| `--baseline` / `--save-baseline` / `--compare` | none | Benchmark regression gate vs a stored baseline; regression above `--noise-threshold` (default `5%`) is exit `4` |
| `--sanitizer` | `none` | Fuzz-time instrumentation (ASan/MSan/TSan-class checks, or `vmem-ecc` for `$vmem` fault checks) |
| `--cmin` / `--minimize` | off | Corpus minimization / artifact shrinking (libFuzzer `-merge`/`-minimize_crash`, AFL `afl-cmin`/`afl-tmin`) |

- `vetra test` exit statuses: `0` all passed; `4` any failure/timeout; `5` `$vmem`/ECC/`PWR_FAIL` trap inside a test process; `1` compile error; `0` + `W_CLI_NO_TESTS` when nothing matched (unless `--fail-if-empty`).
- Doctests (`--doc`) are discovered from docstring ```vetra fences and are reported under the synthetic module `doc::<item>`.

```vetra
# Worked example: shell out to the CLI from a test, asserting exit class and JSON Lines shape.
$test: "cli_unknown_flag_exits_2_with_json_diag" {
    $var: ProcessOutput out <- $std::process::run_capture("vetra --json check --no-such-flag")?;
    assert_exact(out.status === 2);
    $var: string first <- out.stdout.lines().next().unwrap();
    assert_true(first.contains("\"code\":\"ERR_CLI_BAD_FLAG\"") && first.contains("\"error_id\":\"E9230\""));
    assert_true(out.stderr.is_empty());           # --json keeps diagnostics on stdout only
}

$bench: "cli_parse_global_flags"(iterations: 100_000, warmup: 1_000) {
    $var: List[string] argv <- ["vetra", "--profile=$release", "-j", "8", "build", "--", "a", "b"];
    $var: auto parsed <- $std::devtools::cli::CliParser("vetra", "1.0.0", "bench").parse(argv);
    black_box(parsed);
}
```

## 3.5 `vetra translate`, `vetra cache`, `vetra bootstrap`, `vetra completions`
```text
vetra translate <input_file> --lang=<python|c|cpp|rust|go|cuda> [-o out.vtra] [--translate-all]
                [--report=<path>] [--strict] [--map-types=<file>] [--dry-run]
vetra cache --list-translate | --clean-translate | --clean-ckpt-expired
            [--dry-run] [--older-than=<dur>] [--json]
vetra bootstrap [--workspace ./vetra/registrar.pkg.yml] [--verify-sha256] [--cross-arch=x86_64,aarch64]
                [--stage=0|1|2|3] [--keep-stages] [--attest=<out.seal>] [--seed-dir=<dir>]
vetra completions <bash|zsh|fish|powershell|elvish|nushell> [--install] [--prefix=<dir>]
```
- `vetra translate` hands source to the translational engine ([`translational-engine.md`](../engines/translational-engine.md) §2 `$lang:$properties`); unsupported constructs become `TODO(translate)` comments plus an entry in `--report` (JSON), and `--strict` turns any such entry into exit `1`. `-o -` writes to stdout. Translation never executes foreign code.
- `vetra cache` manages translation and checkpoint caches only; the rematerialization cache of sealed code is `vetra seal cache` (reference file Section 4.1) and the build cache is `vetra clean --cache`.
- `vetra cache --list-translate` lists `.cache/$translate/<hash>/` entries with size and age; `--clean-translate` deletes them (`--dry-run` prints only); `--clean-ckpt-expired` reaps checkpoints past their TTL (`ERR_CLI_CKPT_TTL_EXPIRED`).
- `vetra bootstrap --stage=N` re-runs only stage `N` of the 6-stage pipeline of [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) (stage 0 = assembly seed on x86-64/ARM64); `--verify-sha256` compares `sha256(stage2_vetrac)` with `sha256(stage3_vetrac)` and exits `7` on mismatch (`ERR_BOOT_012`); `--cross-arch` additionally requires x86-64 and AArch64 digests to agree (`ERR_BOOT_014`); `--attest` writes the attestation seal checked by `ERR_BOOT_016`.
- `vetra completions` writes the script to stdout (idempotent); `--install` writes it to the shell's standard completion directory instead (`$XDG_DATA_HOME/bash-completion/completions`, `~/.zfunc`, `~/.config/fish/completions`). Completions are generated from the same `CommandSpec` that drives `--help`, so they cannot drift (clap_complete / `argcomplete` parity).

## 3.6 Utility & Introspection Commands
```text
vetra clean [--package=<m>] [--target-dir=<dir>] [--release|--profile=<name>] [--cache] [--dry-run]
vetra explain <code>                 # E0382, E4001, ERR_CLI_BAD_FLAG, ERR_MK_006, ERR_BOOT_012, ...
vetra env [--json] [--list|<VAR>]    # print resolved toolchain environment (rustc --print / python -m sysconfig / go env)
vetra version [--verbose] [--json]
vetra metadata [--format-version=1] [--no-deps] [--filter-platform=<triple>]   # JSON package graph (cargo metadata)
vetra repl [--profile=$dev] [--load=<file.vtra>]
vetra install <pkg_name|--path=<dir>|--git=<url>> [--root=<dir>] [--force] [--bin=<name>]
vetra uninstall <pkg_name> [--root=<dir>]
```
| Command | Behaviour | Parity |
| :--- | :--- | :--- |
| `clean` | Removes `target/` build outputs (or a single package/profile) and, with `--cache`, the translation/IR cache. Never touches `pkg.lock`, vendored sources or checkpoints | `cargo clean`, `make clean`, `mvn clean`, `gradle clean` |
| `explain` | Prints the long explanation, a minimal reproducer and the fix-it for a registry code (`E####`, from `error-handling-and-diagnostics.md`) or a CLI tag; unknown code exits `2` (`ERR_CLI_BAD_FLAG`) | `rustc --explain`, `ruff rule`, `clang-tidy --list-checks` |
| `env` | Prints `VETRA_HOME`, cache dir, resolved target/mcpu, `$vmem` tier availability (0..5) and worker-pool size | `go env`, `rustc --print cfg`, `python -m sysconfig` |
| `version --verbose` | Adds commit, build date, LLVM-free backend id, enabled bootstrap stage, host triple and ISA features | `rustc -vV`, `gcc -v`, `java -version` |
| `metadata` | JSON graph with packages, targets, features, resolved dependency edges; schema is versioned by `--format-version` | `cargo metadata`, `mvn dependency:tree -DoutputType=json`, `pip inspect` |
| `repl` | Interactive session on the interpreter/JIT tier ([`interpreter-engine.md`](../engines/interpreter-engine.md)); line editing, history and completion from `$std::devtools::cli::repl` | `python`, `jshell`, `evcxr`, `ghci` |
| `install` / `uninstall` | Installs a package's `$bin` targets into `<root>/bin` (default `$VETRA_HOME/bin`), recording them in `<root>/.install.yml` | `cargo install`, `pipx install`, `go install`, `mvn install` (artifact-level) |

`vetra explain` also knows the `SealError` members (`ERR_SEAL_*`) and the VBF diagnostics; `vetra env` prints the seal scopes in effect, the key backend and the active engine default (`run.engine`), never a secret; `vetra completions` includes `seal`, `keys`, `vbf`, `image`, `tools`, `runtime`. `vetra explain` reads a built-in catalogue generated from the code registry; the catalogue is versioned with the toolchain so that `explain` output never refers to a retired code. As built, the catalogue holds the `CliToolError`, `ERR_MK_*`, `ERR_BOOT_*`, `SealError` and error band (`ERR_BAND_*`) members and every code the installed compiler prints, with the compiler's one line of text; the other registry codes, the long explanations and the reproducers are not in it. A helper that `vetra` started is told to terminate when `vetra` dies before it, so that a signal sent to `vetra` alone reaches the work; `vmake` then ends its commands, which can take a few seconds after `vetra` itself has ended.

---

# 4. PURE-VETRA CLI DISPATCHER DESIGN (`vetra/cli/src/cli_main.vtra`)

## 4.1 `$CliDispatchFSM` (`$stmac`)
```vetra
$struct: $state_cli_init { $var: argc: int32; }
$struct: $state_cli_parsing { $var: subcmd: string; $var: json_mode: bool; }
$struct: $state_cli_dispatching { $var: handler_id: uint16; }
$struct: $state_cli_completed { $var: exit_code: int32; }
$struct: $state_cli_error { $var: err_code: string; $var: message: string; }

$stmac: ($name <- "CliDispatchFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_cli_init, $struct:$state_cli_parsing, $struct:$state_cli_dispatching, $struct:$state_cli_completed, $struct:$state_cli_error];
    $init: $struct:$state_cli_init;
    $transition: (from: $state_cli_init, to: $state_cli_parsing, on: trigger);
    $transition: (from: $state_cli_parsing, to: $state_cli_dispatching, on: trigger);
    $transition: (from: $state_cli_dispatching, to: $state_cli_completed, on: trigger);
    $transition: (from: $state_cli_parsing, to: $state_cli_error, on: trigger);
    $transition: (from: $state_cli_dispatching, to: $state_cli_error, on: trigger);
}
```

## 4.2 Pure-Vetra `cli_main.vtra` Implementation
```vetra invalid
$pkg: "vetra-cli";
$import: {
    $std::devtools::cli;
    $std::io;
    $std::errors;
    cmd_makefile;
    cmd_compile;
    cmd_execute;
    cmd_debug;
    cmd_checkpoint_load;
    cmd_pkg;
    cmd_test_bench;
    cmd_translate;
    cmd_audit;
    cmd_util;
    completions;
    $std::process;
    $std::fs;
    $std::clib;
}

$struct: GlobalCliOpts {
    $var: workspace: string = "./registrar.pkg.yml";
    $var: profile: string = "$dev";
    $var: target: string = "native";
    $var: mcpu: string = "native";
    $var: threads: int32 = 0;
    $var: json_out: bool = false;
    $var: sarif_out: bool = false;
    $var: verbose: int32 = 0;
}

$fn:"env_or"(string name, string fallback) -> string {
    # Owned copy of the environment value (std-clib c_getenv returns a borrowed view; copy before use).
    $var: Option[StringView] v <- $std::clib::c_getenv(name);
    $ret $if (v.is_some()) { v.unwrap().to_owned() } $else { fallback };
}

$fn:"resolve_global_opts"(auto parsed) -> GlobalCliOpts {
    # Precedence (Section 5.1): explicit flag > __mk_*__ (make/build only) > VETRA_* env > $profiles entry > built-in default.
    $var: GlobalCliOpts o <- GlobalCliOpts();
    o.workspace <- parsed.get_or("workspace", env_or("VETRA_WORKSPACE", o.workspace));
    o.profile   <- parsed.get_or("profile",   env_or("VETRA_PROFILE", "$dev"));
    o.target    <- parsed.get_or("target",    env_or("VETRA_TARGET", "native"));
    o.mcpu      <- parsed.get_or("mcpu",      "native");
    o.threads   <- parse_threads(parsed.get_or("threads", env_or("VETRA_THREADS", "auto")));
    o.json_out  <- parsed.flag("json") || parsed.get_or("message-format", "human") === "json";
    o.sarif_out <- parsed.flag("sarif") || parsed.get_or("message-format", "human") === "sarif";
    o.verbose   <- parsed.count("verbose") - parsed.count("quiet");
    $ret o;
}

# Execution class: ASYNC. `dispatch` runs as the root routine; every subcommand handler it calls returns through the
# Hyper-Async scheduler (spawn/wait, registry fetch, file IO complete via $intr). The only SYNC-GATEs on this path are the
# final process-exit status write and the checkpoint/manifest durability fences owned by the individual subcommands.
$fn:"dispatch"(List[string] args) -> int32 {
    $var: parser = $std::devtools::cli::CliParser("vetra", "1.0.0", "Pure-Vetra Unified Toolchain CLI");
    $var: parsed = parser.parse(args);
    $if (parsed.is_err()) {
        $std::io::eprintln(f"[E9230] ERR_CLI_BAD_FLAG {parsed.err_msg()}");
        $ret 2;
    }

    # Resolve global flags through the Section 5.1 precedence chain (CLI > __mk_*__ > env > $profiles > default).
    $var: opts = resolve_global_opts(parsed);
    $var: cmd = parsed.subcommand();
    $switch (cmd) {
        $case "make":      { $ret cmd_makefile::run_make(parsed, opts); }
        $case "build":     { $ret cmd_compile::run_compile(parsed, opts); }
        $case "compile":   { $ret cmd_compile::run_compile(parsed, opts); }
        $case "emit-ir":   { $ret cmd_compile::run_emit_ir(parsed, opts); }
        $case "emit-asm":  { $ret cmd_compile::run_emit_asm(parsed, opts); }
        $case "run":       { $ret cmd_execute::run_exec(parsed, opts); }
        $case "exec":      { $ret cmd_execute::run_exec(parsed, opts); }
        $case "debug":     { $ret cmd_debug::run_debug(parsed, opts); }
        $case "profile":   { $ret cmd_debug::run_profile(parsed, opts); }
        $case "load_from": { $ret cmd_checkpoint_load::run_load_from(parsed, opts); }
        $case "checkpoint":{ $ret cmd_checkpoint_load::run_checkpoint_mgmt(parsed, opts); }
        $case "pkg":       { $ret cmd_pkg::run_pkg(parsed, opts); }
        $case "new":       { $ret cmd_pkg::run_new(parsed, opts); }
        $case "init":      { $ret cmd_pkg::run_init(parsed, opts); }
        $case "check":     { $ret cmd_compile::run_check(parsed, opts); }
        $case "fmt":       { $ret cmd_audit::run_fmt(parsed, opts); }
        $case "lint":      { $ret cmd_audit::run_lint(parsed, opts); }
        $case "doc":       { $ret cmd_audit::run_doc(parsed, opts); }
        $case "test":      { $ret cmd_test_bench::run_test(parsed, opts); }
        $case "bench":     { $ret cmd_test_bench::run_bench(parsed, opts); }
        $case "fuzz":      { $ret cmd_test_bench::run_fuzz(parsed, opts); }
        $case "translate": { $ret cmd_translate::run_translate(parsed, opts); }
        $case "cache":     { $ret cmd_translate::run_cache(parsed, opts); }
        $case "bootstrap": { $ret cmd_compile::run_bootstrap(parsed, opts); }
        $case "completions": { $ret completions::emit(parsed.positional(0)); }
        $case "clean":     { $ret cmd_util::run_clean(parsed, opts); }
        $case "explain":   { $ret cmd_util::run_explain(parsed, opts); }
        $case "env":       { $ret cmd_util::run_env(parsed, opts); }
        $case "version":   { $ret cmd_util::run_version(parsed, opts); }
        $case "metadata":  { $ret cmd_util::run_metadata(parsed, opts); }
        $case "repl":      { $ret cmd_util::run_repl(parsed, opts); }
        $case "install":   { $ret cmd_pkg::run_install(parsed, opts); }
        $case "uninstall": { $ret cmd_pkg::run_uninstall(parsed, opts); }
        $default: {
            # External-subcommand fallback: vetra <x> -> vetra-<x> on $PATH (built-ins already matched above).
            $var: Option[string] ext <- $std::fs::which(f"vetra-{cmd}");
            $if (ext.is_some()) {
                # argv is passed as a list: no shell, no re-joining, so quoting and metacharacters in user arguments are preserved verbatim.
                $var: $list[string] rest <- parsed.trailing_passthrough();
                $var: ExitStatus st <- await $std::process::Command::new(ext.unwrap()).args(rest).status()?;
                $ret st.code_or_signal_exit();
            }
            $std::io::eprintln(f"[E9231] ERR_CLI_UNKNOWN_COMMAND Unknown command: {cmd}");
            $ret 2;
        }
    }
}

# Program entry: `$main` is the single entry point (never `$fn:"main"`); it forwards the process argv to `dispatch`.
$main {
    $ret dispatch($std::process::argv());
}

> **PENDING CONVENTION (R2-A1-03)**: `$std::process::argv()` (process argument vector as `List[string]`) and `ExitStatus.code_or_signal_exit()` (exit code, or `128 + signo`) are not yet defined in the process library; the external-subcommand fallback uses the `Command` builder with an argv list (`args(...)`, `status()`) instead of the shell-based `$std::process::run(string)` helper, which would lose quoting and is injection-prone.

$export: {
    GlobalCliOpts, env_or, resolve_global_opts, dispatch,
    $CliDispatchFSM, $state_cli_init, $state_cli_parsing, $state_cli_dispatching, $state_cli_completed, $state_cli_error
}
```


---

# 5. FLAG RESOLUTION, OUTPUT CONTRACT & COMMAND REFERENCE SUPPLEMENT

## 5.1 Flag Resolution Order
Global flags (Section 1.1) are resolved by `$std::devtools::cli::CliParser` using a single, deterministic precedence chain (highest wins):

| Rank | Source | Notes |
| :-: | :--- | :--- |
| 1 | Explicit command-line flag | `--profile=$release` overrides everything below |
| 2 | `__mk_*__` Phase-0 dunder inside the active `*.vtramk` | Only for `vetra make` / `vetra build`; see [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) |
| 3 | `VETRA_*` / `VETRAC_FLAGS` environment variables | Overridden by CLI flags and Phase-0 `__mk_*__`; ignored under `__mk_shell_sandbox__` unless allowlisted |
| 4 | `$profiles` entry in `registrar.pkg.yml` | Selected by `--profile` or `VETRA_PROFILE` |
| 5 | Built-in default (Section 1.1) | e.g. `$dev`, `auto` threads |

- A flag given twice is a parse error (`ERR_CLI_BAD_FLAG`, exit `2`) except `-v` / `-vv` (cumulative verbosity) and repeatable list flags (`--cross-arch=a,b`).
- Unknown flags are never silently ignored (parity with `cargo`/`gcc -Werror=unknown-option`, unlike Python `argparse` default prefix-matching which Vetra forbids): they raise `ERR_CLI_BAD_FLAG`.
- `--` terminates flag parsing; every following token is forwarded verbatim as `APP_ARGS` (`vetra run`, `vetra debug`, `vetra profile`).

### Normative Environment-Variable Overrides (`GAP-CLI-01`)
| Variable | Equivalent CLI Flag | Semantics & Edge Cases |
| :--- | :--- | :--- |
| `VETRA_PROFILE` | `--profile=<name>` | Selects active build profile (`$dev`, `$release`, `$realtime`, `$size_opt`, `$bootstrap`, `$baremetal`, bare aliases accepted, Section 1.1.2); invalid name raises `ERR_CLI_BAD_FLAG` |
| `VETRA_ENGINE` | `--engine=<auto\|native\|vm>` | Engine selector of `vetra run` / `vetra debug` (Section 7.3); invalid value raises `ERR_CLI_BAD_FLAG` |
| `VETRA_TARGET` | `--target=<triple>` | Overrides host/default target triple (e.g. `aarch64-unknown-linux-gnu`, `nvptx64-nvidia-cuda`) |
| `VETRA_THREADS` | `-j <N>` / `--threads=<N>` | Positive integer or `auto`; `0` or non-numeric raises `ERR_CLI_BAD_FLAG` |
| `VETRAC_FLAGS` | Extra `vetrac` flags | Space-separated flags prepended before explicit CLI flags (quoted tokens supported); disallowed inside `__mk_shell_sandbox__` without `$mk_allow_env("VETRAC_FLAGS")` (`ERR_MK_006`) |
| `VETRA_COLOR` / `NO_COLOR` / `CLICOLOR_FORCE` | `--color=<mode>` | `NO_COLOR` non-empty forces `never` (no-color.org); `CLICOLOR_FORCE` non-zero forces `always`; `VETRA_COLOR` takes `auto\|always\|never`; explicit `--color` still wins |
| `VETRA_HOME` | — | Toolchain root; default `~/.vetra` (`%LOCALAPPDATA%\\Vetra` on Windows). Holds `bin/`, `cache/`, `registry/`, `config.yml` |
| `VETRA_CACHE_DIR` | — | Overrides `$VETRA_HOME/cache` (package, IR and `.cache/$translate` stores) |
| `VETRA_TARGET_DIR` | — | Overrides `./target` output directory (cargo `CARGO_TARGET_DIR`, maven `${project.build.directory}`) |
| `VETRA_OFFLINE` | `--offline` | `1`/`true` enables offline mode |
| `VETRA_LOG` | `-v` / `-vv` | `error\|warn\|info\|debug\|trace` or per-module filter `vetra::pkg=debug,vetra::lint=trace` (`RUST_LOG`/`env_logger` parity) |
| `VETRA_REGISTRY_TOKEN` / `VETRA_REGISTRY_TOKEN_<NAME>` | `vetra pkg login` | Registry credential; never echoed, never written to `pkg.lock`, redacted from `--json` and `-vv` traces |
| `VETRA_WORKSPACE` | `--workspace` | Default workspace path |
| `VETRA_SEAL` / `VETRA_SEAL_MODE` / `VETRA_SEAL_TRUST` / `VETRA_SEAL_CACHE` / `VETRA_SEAL_GRANT` | `--seal` / `--seal-mode` / `--seal-trust` / `--seal-cache` / `--seal-grant` | Code-protection toggles and paths (Section 8, reference file Section 5.3); never hold a secret; ignored in sandboxed builds unless allow-listed |
| `VETRA_SEAL_DIR` | — | Directory of public seal data (bundles, audit pointer, cache index); never private keys; default `$VETRA_HOME/seal` |
| `VVM_*`, `VETRA_RUNTIME_*`, `VETRA_MODULE_PATH`, `VETRA_LIMITS`, `VETRA_SANDBOX`, `VETRA_MODE` | runtime-only flags | Honored by `vvm`, `vre` and `vetra run --engine=vm` (Section 7.2); an explicit `VETRA_*` variable wins over its `VVM_*` twin |
| `VETRA_EDITOR` / `PAGER` | — | Used by `vetra doc --open` (browser from `BROWSER`) and long `--help`/`--explain` output |

## 5.2 Output Contract (`stdout` / `stderr` / `--json` / `--sarif`)
| Stream | Content | Rule |
| :--- | :--- | :--- |
| `stdout` | Command result data (`vetra pkg tree`, `vetra doc --open` URL, `vetra completions` script, `vetra translate -o -`) | Machine-parsable; never mixed with diagnostics |
| `stderr` | Diagnostics, progress, `[E#### ERR_CLI_*]` lines, `-v` telemetry | Rendered per `--color` |
| `--json` | One JSON object per line (JSON Lines) on `stdout` for every diagnostic | Schema: `code`, `severity`, `message`, `file`, `line`, `col`, `help` |
| `--sarif` | One SARIF v2.1.0 document written at command end | Mutually composable with `--json`; SARIF goes to `--sarif-out` path or `stdout` if omitted |

```vetra
$fn:"json_escape"(string raw) -> string {
    $var: string out <- "";
    for (ch in raw.chars()) {
        $switch (ch.code()) {                    # compare code points; no char literals needed
            $case 0x22: { out += "\\\""; }          # "  -> \"
            $case 0x5C: { out += "\\\\"; }          # \  -> \\
            $case 0x0A: { out += "\\n"; }
            $case 0x09: { out += "\\t"; }
            $default: {
                $if (ch.code() < 0x20) { out += f"\\u{ch.code():04x}"; } $else { out.push(ch); }
            }
        }
    }
    $ret out;
}

$fn:"emit_diagnostic_line"(GlobalCliOpts opts, string code, string message) -> void {
    $if (opts.json_out) {
        # JSON Lines on stdout; every string value is escaped (RFC 8259) so a message containing quotes cannot corrupt the stream.
        $std::io::println(f"{{\"code\":\"{json_escape(code)}\",\"severity\":\"error\",\"message\":\"{json_escape(message)}\"}}");
    } $else {
        $std::io::eprintln(f"[{code}] {message}");
    }
}
```

## 5.3 Exit-Code Mapping by Command Group
| Command Group | Possible Exit Codes | Typical Triggering Diagnostic |
| :--- | :--- | :--- |
| `vetra make` / `build` / `vetrac compile` | `0`, `1`, `2`, `3`, `7` | `E0801`–`E0810`, `ERR_MK_*`, `ERR_CLI_BUILD_FILE_MISSING` |
| `vetra check` / `lint` / `fmt --check` | `0`, `1`, `2` | `E4001`, `ERR_MOD_501`, `E0382` |
| `vetra test` / `bench` / `fuzz` | `0`, `2`, `4`, `5` | Assertion failure, baseline regression, `$vmem` ECC trap |
| `vetra run` / `exec` | `0`, application exit code, `5`, `6` | Forwarded from the program's `$main` return value, else runtime trap |
| `vetra load_from checkpoint` / `checkpoint` | `0`, `6` | `ERR_CLI_CKPT_*` / `ERR_CLI_TTD_*` (`E9248`–`E9261`) |
| `vetra bootstrap` | `0`, `1`, `7` | `ERR_BOOT_012` |
| `vetra pkg *` | `0`, `2`, `3`, `8` | Missing `registrar.pkg.yml`, lockfile mismatch (`--frozen-lockfile`) |
| `vetra fmt --check` / `lint --deny-warnings` / `doc --test` | `0`, `1`, `9`, `11` | Format diff, deny-level lint hit, doctest failure |
| `vetra fuzz` | `0`, `10`, `5` | Crash artifact written / `$vmem` ECC trap during fuzzing |
| `vvm` / `vre` / `vetra run --engine=vm` | `0`, program status, `1`, `2`, `5`, `6`, `65`, `66`, `67`, `124`, `128+` | Image-launcher statuses of Section 1.2.2; `--json` carries `exit_origin` |
| `vetra seal` / `vetra seal verify\|inspect\|cache\|audit` / `vetra keys` | `0`, `1`, `2`, `8`, `65`, `66` | `SealError` members (build-time `1`, rejection `65`); no new status (Section 8.6) |
| `vetra vbf *` / `vetrac emit-vbf` | `0`, `1`, `2`, `4`, `130` | verifier or lowering failure `1`, bad magic `2` (`ERR_CLI_EXEC_BINARY_INVALID`), `diff --exit-code` difference and `canon --check` non-canonical `4` (VBF set proposal) |
| `vre rematerialize` | `0`, `1`, `65` | seal and signature failures are the launcher-rejection class `65` (the VBF set's proposal of `8` for the signature class is **not adopted**: `8` stays registry/network, Section 1.2) |
| `vetra clean` / `explain` / `env` / `version` / `metadata` / `repl` / `install` / `uninstall` / `completions` | `0`, `2`, `3`, `8` | `ERR_CLI_BAD_FLAG` on unknown code/shell, `ERR_CLI_INSTALL_CONFLICT` for `install` conflicts |

- Exit code of `vetra run` is the `int32` returned by the user's `$main` / `main` truncated to `0`–`127`; values `128`+ are reserved for POSIX signal termination (`128 + signo`), identical to the C/`bash` convention.
- **Abort-Panic & Hardware-Trap Exit Status (`GAP-CLI-02`)**: A `$panic` compiled with `-C panic=abort` (`UD2` on x86-64, `UDF` on ARM64) is bridged by `$std::errors` / `$std::interrupts` (`IsrErrorBridge`) to `SIGABRT` (`signo = 6`), producing exit code **`134`** (`128 + SIGABRT`). Other fatal hardware traps follow `128 + signo` (`SIGILL` -> `132`, `SIGFPE` -> `136`, `SIGSEGV` -> `139`).

## 5.4 Command Reference Supplement
| Command | Purpose | Closest Analogue (C / C++ / Python / Rust / Java) |
| :--- | :--- | :--- |
| `vetra make` | Evaluate `.vtramk` DAG | `make` / `cmake --build` / `python -m build` / `cargo build` / `mvn package` |
| `vetra build` / `vetrac compile` | Compile sources to artifacts | `cc` / `c++` / `py_compile` / `rustc` / `javac` |
| `vetrac emit-ir` / `emit-asm` | Dump SSA IR / assembly | `cc -S` / `-emit-llvm` / `dis` / `--emit=asm,llvm-ir` / `javap -c` |
| `vetra check` | Front-end + borrow-check, no codegen | `cc -fsyntax-only` / `clang-tidy` / `mypy` / `cargo check` / `javac -proc:none` |
| `vetra fmt` | Canonical formatter | `clang-format` / `clang-format` / `black` / `rustfmt` / `google-java-format` |
| `vetra lint` | Static linter | `cppcheck` / `clang-tidy` / `ruff` / `clippy` / `checkstyle` |
| `vetra doc` | API documentation | `doxygen` / `doxygen` / `pydoc` / `rustdoc` / `javadoc` |
| `vetra test` / `bench` / `fuzz` | Test, benchmark, fuzz | `ctest` / `gtest`, `benchmark` / `pytest` / `cargo test/bench/fuzz` / `junit`, `jmh` |
| `vetra pkg *` | Dependency management | `vcpkg`, `conan` / same / `pip` / `cargo` / `maven`, `gradle` |
| `vetra completions` | Shell completion scripts | — / — / `argcomplete` / `cargo completions` / — |
| `vetra translate` | Foreign source → `.vtra` | `c2rust` style tools |
| `vetra clean` | Remove build outputs | `make clean` / `cmake --build . --target clean` / `pip cache purge` (cache) / `cargo clean` / `mvn clean` |
| `vetra explain` | Long-form diagnostic text | `man 3 errno` / `clang --help` / `python -m pydoc` / `rustc --explain` / `javac -X` |
| `vetra metadata` | Machine-readable package graph | `cmake --graphviz` / `pipdeptree --json` / `cargo metadata` / `mvn dependency:tree` |
| `vetra repl` | Interactive interpreter | `cling` / `python` / `evcxr` / `jshell` |
| `vetra install` | Install a binary package | `make install` / `pipx install` / `cargo install` / `mvn install` |

## 5.5 Worked Example: Strict CI Gate (pure Vetra build script)
```vetra
$pkg: "ci-gate";
$import: {
    $std::io;
    $std::process;
}

$fn: main(args: List[string]) -> int32 {
    $var: steps: List[string] = ["check --all --strict-phase0 --strict-stmac", "lint --deny-warnings", "fmt --check", "test --all --coverage", "bench --baseline=main"];
    for ($var: u32 i <- 0; i < steps.len(); i++) {
        $var: int32 rc = $std::process::run(f"vetra --json {steps[i]}");
        $if (rc != 0) {
            $std::io::eprintln(f"[CI] step failed (exit {rc}): vetra {steps[i]}");
            $ret rc;
        }
    }
    $ret 0;
}

$export: { main }
```

- **Process-Spawn Signature Alignment (`GAP-CLI-05`)**: `$std::process::run(cmd: string) -> int32` and `$std::process::run_capture(cmd: string) -> Result[ProcessOutput, ProcessError]` are canonically specified in [`std-process-library.md`](../std/systems/std-process-library.md) (§2).

## 5.6 Testing the CLI
- **Argument-parser tests**: table-driven cases for every flag in 1.1, including duplicate, unknown, and `--` forwarding (`ERR_CLI_BAD_FLAG`, exit `2`).
- **Exit-code tests**: each row of 1.2 must have at least one `vetra test` case asserting the exact status.
- **Golden diagnostics**: `--json` output for `E0801`–`E0810` fixtures is compared byte-for-byte; `--sarif` output validated against the SARIF 2.1.0 schema.
- **Completions tests**: `vetra completions <shell>` output must be idempotent and must list every command in Section 2.

- **Package-command tests**: `pkg add` round-trip leaves comments/ordering in `registrar.pkg.yml` unchanged except for the added key; `pkg sync --frozen-lockfile` exits `3` after a manual manifest edit; `--offline` against an empty cache exits `8`; `pkg tree --format=json` validates against the `metadata` schema.
- **Determinism tests**: `vetra --json check` over the same tree twice produces byte-identical output (diagnostics are sorted by `(file, line, col, code)`, not by completion order of parallel workers).
- **Signal tests**: `SIGINT` during `vetra test` cancels via `CancelToken`, flushes partial JUnit/SARIF, exits `130`; `SIGPIPE` on a closed `stdout` (`vetra pkg tree | head -1`) exits `0` silently (no `EPIPE` message), as `cargo`/`git` do.

## 5.7 Cross-Platform Notes
- Paths in flags accept `/` on all platforms; on Windows `\` is accepted and normalized before workspace resolution.
- ANSI color falls back to `never` automatically when `stderr` is not a TTY and `--color auto` is in effect.
- `-j auto` resolves to hardware concurrency reported by `$tc`; in containers it honors cgroup CPU quotas.
- On Windows, `vetra completions powershell` emits a `Register-ArgumentCompleter` script; `vetra run` forwards `CTRL_C_EVENT` as `SIGINT` to the child and reports `STATUS_CONTROL_C_EXIT` (`0xC000013A`) as exit `130`; console UTF-8 is enabled (`SetConsoleOutputCP(65001)`) before the first diagnostic is written.
- Command-line length: `vetra` never builds a single shell string for child processes internally (arguments are passed as an `argv` array to `$std::process`); the `run(f"...")` helper used in the CI-gate example is for brevity only and is subject to the host's `ARG_MAX` (`getconf ARG_MAX`, 32 767 characters for `cmd.exe`).
- Environment passed to children is the sanitized environment of the active profile: `$release` and `$bootstrap` strip `LD_PRELOAD`, `DYLD_*` and `PYTHON*`-style injection variables unless allow-listed (`$mk_allow_env`).

---

# 6. EXTENDED REFERENCE: UPSTREAM TOOL PARITY, CONFIG LAYERS, DIAGNOSTICS & TESTING

## 6.1 Upstream Command Parity Matrix
Triage of the public command surface of the upstream toolchains against `vetra`. Rows with "Not provided" state why.

| Task | cargo / rustc | gcc / clang / make / cmake | python / pip / pytest | mvn / gradle / javac | go | gdb / lldb / valgrind / perf | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| New project | `cargo new/init` | `cmake -S . -B build` (no scaffolder) | `python -m venv`, `poetry new`, `pip install cookiecutter` | `mvn archetype:generate`, `gradle init` | `go mod init` | — | `vetra new` / `vetra init` |
| Build | `cargo build [--release]` | `make`, `cmake --build`, `cc` | `python -m build`, `pip wheel` | `mvn package`, `gradle build`, `javac` | `go build` | — | `vetra build`, `vetra make`, `vetrac compile` |
| Type/syntax check only | `cargo check` | `cc -fsyntax-only` | `mypy`, `python -m py_compile` | `javac -proc:none` | `go vet` | — | `vetra check` |
| Run | `cargo run` | `./a.out` | `python file.py` | `java`, `mvn exec:java`, `gradle run` | `go run` | — | `vetra run`, `vetra exec` |
| Test | `cargo test` | `ctest` | `pytest`, `unittest` | `mvn test`, `gradle test` | `go test` | — | `vetra test` |
| Benchmark | `cargo bench` | Google Benchmark | `pytest-benchmark`, `timeit` | JMH | `go test -bench` | `perf stat` | `vetra bench` |
| Fuzz | `cargo fuzz` | `libFuzzer`, `afl++` | `atheris`, `hypothesis` | Jazzer | `go test -fuzz` | — | `vetra fuzz` |
| Format | `cargo fmt` | `clang-format` | `black`, `ruff format` | `google-java-format`, `spotless` | `gofmt` | — | `vetra fmt` |
| Lint | `cargo clippy` | `clang-tidy`, `cppcheck` | `ruff`, `pylint`, `flake8` | `checkstyle`, `spotbugs`, `errorprone` | `staticcheck` | — | `vetra lint` |
| Docs | `cargo doc` | `doxygen` | `pydoc`, `sphinx` | `javadoc` | `go doc` | — | `vetra doc` |
| Add / remove dep | `cargo add/remove` | `vcpkg add port`, `conan install` | `pip install/uninstall`, `poetry add` | edit `pom.xml` / `gradle` | `go get` | — | `vetra pkg add/remove` |
| Lock / update | `cargo update` | `conan lock create` | `pip-compile`, `poetry lock` | `mvn versions:*`, `gradle --write-locks` | `go get -u`, `go mod tidy` | — | `vetra pkg update/sync` |
| Dependency graph | `cargo tree` | `cmake --graphviz` | `pipdeptree` | `mvn dependency:tree`, `gradle dependencies` | `go mod graph` | — | `vetra pkg tree` / `why` |
| Vulnerability audit | `cargo audit` | — | `pip-audit`, `safety` | `dependency-check` | `govulncheck` | — | `vetra pkg audit` |
| Publish | `cargo publish` | — | `twine upload` | `mvn deploy` | tag + proxy | — | `vetra pkg publish` |
| Vendor / hermetic | `cargo vendor` | `conan --build=missing` | `pip download`, `pip install --no-index` | `mvn dependency:go-offline` | `go mod vendor` | — | `vetra pkg vendor/fetch` + `--offline` |
| Clean | `cargo clean` | `make clean` | `pip cache purge` | `mvn clean` | `go clean` | — | `vetra clean` |
| Explain a diagnostic | `rustc --explain E0382` | — | `ruff rule` | — | — | — | `vetra explain` |
| Metadata | `cargo metadata` | `compile_commands.json` | `pip inspect` | `mvn help:effective-pom` | `go list -json` | — | `vetra metadata`; `vetrac --emit=compile-commands` |
| Install binary | `cargo install` | `make install` | `pipx install` | — | `go install` | — | `vetra install` |
| Sign / verify build outputs | `cargo-auditable`, `cosign` (3rd party) | `codesign`, `signtool`, `gpg --detach-sign` | `twine` + `sigstore` | `jarsigner`, `mvn gpg:sign` | `cosign`, `go version -m` | — | `vetra seal`, `vetra seal verify` (modes `sign` / `seal`) |
| Key management | — | `gpg`, `ssh-keygen` | `gpg`, `keyring` | `keytool` | — | — | `vetra keys {init,list,export-public,import-public,trust,rotate,revoke,backup,restore}` |
| Run an image / runtime launcher | — | — | `python` | `java -jar`, `jlink` runtime | — | — | `vvm run`, `vre run`, `vetra run --engine=vm` |
| Debugger | — | — | `pdb` | `jdb` | `dlv` | `gdb`, `lldb`, `rr` | `vetra debug` (TTD built in; DAP via `--dap`) |
| Profiler | `cargo flamegraph` | `perf`, `gprof` | `cProfile` | JFR | `pprof` | `perf record`, `valgrind --tool=callgrind` | `vetra profile` |
| Sanitizers | `RUSTFLAGS=-Zsanitizer` | `-fsanitize=address,undefined,thread` | — | — | `-race` | `valgrind memcheck` | `vetra fuzz --sanitizer`, `vetra test --vmem-ecc-inject`, `--sched-fuzz` |
| Cross compile | `--target` | `-target`, toolchain files | cibuildwheel | — | `GOOS/GOARCH` | — | `--target`, `--mcpu`, `--cross-arch` |
| REPL | `evcxr` (3rd party) | `cling` | `python` | `jshell` | `gore` (3rd party) | — | `vetra repl` |
| Shell completion | `rustup completions` | `bash-completion` | `argcomplete` | — | `go completion` (cobra) | — | `vetra completions` |
| Not provided: Python virtual environments (`venv`), JVM `jlink/jpackage`, `go work` multi-module (use workspace `$members`), Gradle daemon, `pip install -e` editable installs (use `--path` dependencies), Maven profiles (`-P`; use `--profile`/`$profiles`), `cmake -D` cache variables (use `--config key=value`) | | | | | | | N-A: single manifest + deterministic lock; no ambient interpreter/VM environment |

## 6.2 Configuration Layers & `config.yml`
Configuration (as distinct from flags/env, Section 5.1) merges, lowest to highest priority: built-in defaults < `$VETRA_HOME/config.yml` (user) < `<workspace>/.vetra/config.yml` (project, committed) < `registrar.pkg.yml` `$profiles` < `VETRA_*` env < explicit flags / `--config key=value`. Merging is key-wise for maps, replace for lists, and `+key:` prefix appends to a list (`+registries: [...]`).

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `build.jobs` | `u32 \| auto` | `auto` | Same as `--threads` |
| `build.target_dir` | path | `target` | Output root |
| `build.incremental` | bool | `true` in `$dev` | Content-hash keyed incremental cache (never mtime-based) |
| `net.offline` | bool | `false` | As `--offline` |
| `net.retries` | `u32` | `3` | Registry retry count (exponential backoff `250ms * 2^n`, cap `8s`, jitter `+-20%`) |
| `net.timeout` | duration | `30s` | Per-request deadline (`Deadline` of the registry client) |
| `net.http_proxy` | URL | env `HTTPS_PROXY` | Registry/git proxy |
| `registries.<name>.index` | URL | official registrar | Registry index URL |
| `registries.<name>.key` | base64 | pinned | Registry Ed25519 index-signing public key |
| `term.color` | `auto\|always\|never` | `auto` | As `--color` |
| `term.progress` | `auto\|always\|never` | `auto` | Progress bars (disabled when not a TTY or when `--json`) |
| `lint.level.<rule>` | `allow\|warn\|deny\|forbid` | per rule | Same lattice as `vetra lint` |
| `fmt.indent` | `u8` | `4` | Spaces per indent (must stay `4` for the canonical `$release` gate) |
| `test.timeout` | duration | `60s` | Default `--timeout` |
| `cache.max_size` | size | `10GiB` | `vetra pkg cache gc` threshold |
| `alias.<name>` | string | none | `alias.b: "build --profile=$release"` (cargo alias parity); cannot shadow built-ins |
| `run.engine` | `auto\|native\|vm` | `auto` | Default engine for source-like inputs of `vetra run` / `vetra debug` (Section 7.3) |

An unknown key is `W_CLI_UNKNOWN_CONFIG` (warning) in `.vetra/config.yml`, error (`ERR_CLI_BAD_FLAG`) via `--config`.

```vetra
# Worked example: key-wise merge of two config layers with the "+key" list-append rule.
$struct: CfgLayer { $var: $dict[string, Any] kv; }

$fn:"merge_layers"(CfgLayer low, CfgLayer high) -> CfgLayer {
    $var: CfgLayer out <- low;
    for ((k, v) in high.kv) {
        $if (k.starts_with("+")) {
            # "+key" appends to the list already present under "key"
            $var: string base <- k.slice(1, k.len());
            $var: List[Any] merged <- [];
            $if (out.kv.contains(base)) { merged <- out.kv.get(base).unwrap().as_list(); }
            merged.extend(v.as_list());
            out.kv.insert(base, Any::from(merged));
        } else if (v.is_map() && out.kv.contains(k) && out.kv.get(k).unwrap().is_map()) {
            # maps merge key-wise, recursively
            $var: CfgLayer inner <- merge_layers(CfgLayer { kv: out.kv.get(k).unwrap().as_map() }, CfgLayer { kv: v.as_map() });
            out.kv.insert(k, Any::from(inner.kv));
        } $else {
            out.kv.insert(k, v);          # scalars and lists replace
        }
    }
    $ret out;
}

$test: "config_merge_append_and_replace" {
    $var: CfgLayer a <- CfgLayer { kv: {"registries": Any::from(["a"]), "build.jobs": Any::from(4)} };
    $var: CfgLayer b <- CfgLayer { kv: {"+registries": Any::from(["b"]), "build.jobs": Any::from(8)} };
    $var: CfgLayer m <- merge_layers(a, b);
    assert_exact(m.kv.get("registries").unwrap().as_list().len() === 2);
    assert_exact(m.kv.get("build.jobs").unwrap().as_int() === 8);
}
```

## 6.3 Diagnostics Schema (`--json` / `--sarif`)
JSON Lines record (`--json`), one object per diagnostic, keys always emitted in this order:
`code` (registry code `E####` or the `CliToolError` variant name), `error_id` (numeric code, `E####` or `E1-#########`; equals `code` for registry codes), `severity` (`error|warning|note|help`), `message`, `file`, `line`, `col`, `end_line`, `end_col`, `help` (optional fix-it text), `fixits` (array of `{file, start, end, replacement, applicability}` with `applicability in machine-applicable|maybe-incorrect|has-placeholders`), `related` (array of `{file,line,col,message}`), `rule` (lint rule id or `null`), `package`, `target`. `--message-format=short` prints `file:line:col: severity[code]: message` (gcc `-fdiagnostics-format=text` / `-fno-diagnostics-show-caret` parity). SARIF mapping: `code` -> `result.ruleId`; `severity` -> `result.level` (`error`/`warning`/`note`); `file/line/col` -> `physicalLocation.region`; `fixits` -> `result.fixes[]`; each registry code appears once in `tool.driver.rules[]` with the `vetra explain` text as `fullDescription`.

Streams: with `--json`, **no** non-JSON text is written to `stdout` (progress goes to `stderr` and is suppressed when `stderr` is not a TTY); a final record `{"event":"summary","errors":N,"warnings":M,"exit":K}` is always the last line so consumers can detect truncation.

## 6.4 `CliToolError`: the Registered CLI Diagnostic Codes
The tool-level diagnostics of the three CLI documents are **one numeric `$enum`**, `CliToolError`, declared here once (owner decision R3; allocation rules and the registry row are in [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.15). It owns the slice `E9230..E9269` of the toolchain block (40 codes) and, because the three documents define **60 distinct conditions**, the first 20 codes of its overflow band `E1-923000000..E1-923000019` (the mirror of `lo = 9230`, registry §8.5.6); the underlying type is therefore `u64`. The other two CLI documents ([`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) §5.2, [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) §9.1) and every other document refer to the variants by name (`CliToolError::ERR_CLI_BAD_FLAG`, printed `[E9230] ERR_CLI_BAD_FLAG`; an overflow variant prints `[E1-923000008] ERR_CLI_PACKAGE_NAME_INVALID`).

```vetra
@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019")
$enum: CliToolError : u64 {
    ERR_CLI_BAD_FLAG = 9230,                                  # ERR_CLI_001
    ERR_CLI_UNKNOWN_COMMAND = 9231,                           # ERR_CLI_002
    ERR_CLI_MANIFEST_INVALID = 9232,                          # ERR_CLI_003
    ERR_CLI_BUILD_FILE_MISSING = 9233,                        # ERR_CLI_004
    ERR_CLI_BAD_CODEGEN_OPTION = 9234,                        # ERR_CLI_005
    ERR_CLI_DEPENDS_CYCLE = 9235,                             # ERR_CLI_006
    ERR_CLI_INCLUDE_CYCLE = 9236,                             # ERR_CLI_007
    ERR_CLI_RULE_FAILED = 9237,                               # ERR_CLI_008
    ERR_CLI_RULE_SIGNALED = 9238,                             # ERR_CLI_009
    ERR_CLI_BAD_TARGET_TRIPLE = 9239,                         # ERR_CLI_010
    ERR_CLI_BAD_EMIT_KIND = 9240,                             # ERR_CLI_011
    ERR_CLI_OUTPUT_PATH_INVALID = 9241,                       # ERR_CLI_012
    ERR_CLI_BOOTSTRAP_STAGE_MISMATCH = 9242,                  # ERR_CLI_013
    ERR_CLI_NONDETERMINISTIC_BUILD = 9243,                    # ERR_CLI_014
    ERR_CLI_WORKSPACE_MEMBER_MISSING = 9244,                  # ERR_CLI_015
    ERR_CLI_UNKNOWN_PRINT_KEY = 9245,                         # ERR_CLI_016
    ERR_CLI_BAD_MESSAGE_FORMAT = 9246,                        # ERR_CLI_017
    ERR_CLI_SYSROOT_INVALID = 9247,                           # ERR_CLI_018
    ERR_CLI_CKPT_BAD_TARGET = 9248,                           # ERR_CLI_019
    ERR_CLI_CKPT_SLOT_NOT_FOUND = 9249,                       # ERR_CLI_020
    ERR_CLI_CKPT_HEADER_INVALID = 9250,                       # ERR_CLI_021
    ERR_CLI_CKPT_TTL_EXPIRED = 9251,                          # ERR_CLI_022
    ERR_CLI_CKPT_QUOTA_EXCEEDED = 9252,                       # ERR_CLI_023
    ERR_CLI_CKPT_AEAD_MISMATCH = 9253,                        # ERR_CLI_024
    ERR_CLI_CKPT_IMPORT_CONFLICT = 9254,                      # ERR_CLI_025
    ERR_CLI_CKPT_RESTORE_CORRUPT = 9255,                      # ERR_CLI_026
    ERR_CLI_TTD_TRACE_INVALID = 9256,                         # ERR_CLI_027
    ERR_CLI_CKPT_MIGRATION_FAILED = 9257,                     # ERR_CLI_028
    ERR_CLI_TTD_OUT_OF_WINDOW = 9258,                         # ERR_CLI_029
    ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS = 9259,                    # ERR_CLI_030
    ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED = 9260,                  # ERR_CLI_031
    ERR_CLI_TTD_RING_UNAVAILABLE = 9261,                      # ERR_CLI_032
    ERR_CLI_EXEC_BINARY_INVALID = 9262,                       # ERR_CLI_033 (debug doc)
    ERR_CLI_RUN_TARGET_AMBIGUOUS = 9263,                      # ERR_CLI_034 (debug doc)
    ERR_CLI_BAREMETAL_NOT_RUNNABLE = 9264,                    # ERR_CLI_035 (debug doc)
    ERR_CLI_TARGET_NO_EMULATION = 9265,                       # ERR_CLI_036 (debug doc)
    ERR_CLI_CWD_INVALID = 9266,                               # ERR_CLI_037 (debug doc)
    ERR_CLI_CLONES_OUT_OF_RANGE = 9267,                       # ERR_CLI_038 (debug doc)
    ERR_CLI_COEXEC_UNKNOWN_TOKEN = 9268,                      # ERR_CLI_039 (debug doc)
    ERR_CLI_TC_QOS_INVALID = 9269,                            # ERR_CLI_040 (debug doc)
    ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR = E1-923000000,         # ERR_CLI_041 (debug doc)
    ERR_CLI_STRICT_DEVICE_ABSENT = E1-923000001,              # ERR_CLI_042 (debug doc)
    ERR_CLI_STRICT_CKPT_ZONE_ABSENT = E1-923000002,           # ERR_CLI_043 (debug doc)
    ERR_CLI_STRICT_ECC_UNAVAILABLE = E1-923000003,            # ERR_CLI_044 (debug doc)
    ERR_CLI_DEBUG_SESSION_DENIED = E1-923000004,              # ERR_CLI_045 (debug doc)
    ERR_CLI_PROFILE_CONFIG_INVALID = E1-923000005,            # ERR_CLI_046 (debug doc)
    ERR_CLI_RESTORE_TIMEOUT = E1-923000006,                   # ERR_CLI_047 (debug doc)
    ERR_CLI_PRUNE_REFUSED_LIVE_SLOT = E1-923000007,           # ERR_CLI_048 (debug doc)
    ERR_CLI_PACKAGE_NAME_INVALID = E1-923000008,              # ERR_CLI_033 (architecture doc)
    ERR_CLI_NEW_TARGET_EXISTS = E1-923000009,                 # ERR_CLI_034 (architecture doc)
    ERR_CLI_INSTALL_CONFLICT = E1-923000010,                  # ERR_CLI_035 (architecture doc)
    ERR_CLI_DIRTY_TREE_REFUSED = E1-923000011,                # ERR_CLI_036 (architecture doc)
    ERR_CLI_PUBLISH_REJECTED = E1-923000012,                  # ERR_CLI_037 (architecture doc)
    ERR_CLI_PKG_ADD_UNSATISFIABLE = E1-923000013,             # ERR_CLI_038 (architecture doc)
    ERR_CLI_AUDIT_ADVISORY = E1-923000014,                    # ERR_CLI_039 (architecture doc)
    ERR_CLI_REGISTRY_UNREACHABLE = E1-923000015,              # ERR_CLI_040 (architecture doc)
    ERR_CLI_OFFLINE_CACHE_MISS = E1-923000016,                # ERR_CLI_041 (architecture doc)
    ERR_CLI_LOCKFILE_WOULD_CHANGE = E1-923000017,             # ERR_CLI_042 (architecture doc)
    ERR_CLI_REGISTRY_SIGNATURE_MISMATCH = E1-923000018,       # ERR_CLI_043 (architecture doc)
    ERR_CLI_ARCHIVE_REJECTED = E1-923000019                   # ERR_CLI_044 (architecture doc)
}
```

**Legacy ordinals.** The former string tags `ERR_CLI_001`..`ERR_CLI_048` (and the architecture document's own `033`..`044`) are **documented aliases** of the variants, kept in the *Legacy tag* column; they are names only (error document §8.9) and are not accepted by the compiler. The makefile document used `001`..`018`, the debug document `019`..`048`, and the architecture document reused `033`..`044` with different meanings; the variant name is authoritative, so the ordinal is qualified by its document where the two collide. The reservations `ERR_CLI_045`..`060` (architecture) and `049`..`079` (debug) are dropped: a new CLI condition takes the next free overflow code `E1-923000020`... through a registry change. `ERR_MK_*` (makefile) and `ERR_BOOT_*` (bootstrap) stay symbolic names without codes (registry §8.9, R3-REG-08); `CliError` (`E10540..E10559`) stays the library-level enum of `$std::devtools::cli`.

| Code | Variant | Legacy tag (alias) | Source doc | Condition | Exit |
| :-- | :-- | :-- | :-- | :-- | :-: |
| `E9230` | `ERR_CLI_BAD_FLAG` | `ERR_CLI_001` | makefile | Invalid, repeated or unknown CLI flag; bad flag value | 2 |
| `E9231` | `ERR_CLI_UNKNOWN_COMMAND` | `ERR_CLI_002` | makefile | Unknown command or subcommand | 2 |
| `E9232` | `ERR_CLI_MANIFEST_INVALID` | `ERR_CLI_003` | makefile + architecture | Malformed, unreadable or not-found `registrar.pkg.yml` (workspace discovery failed) | 3 |
| `E9233` | `ERR_CLI_BUILD_FILE_MISSING` | `ERR_CLI_004` | makefile | Missing `.vtramk` file, non-`.vtramk` extension on `-f`, ambiguous `*.vtramk`, unknown `$mk_target` | 3 |
| `E9234` | `ERR_CLI_BAD_CODEGEN_OPTION` | `ERR_CLI_005` | makefile | Invalid `-O` / `--lto` / `-C key=value` or incompatible `--sanitize` combination | 2 |
| `E9235` | `ERR_CLI_DEPENDS_CYCLE` | `ERR_CLI_006` | makefile | Cyclic `$mk_depends` | 1 |
| `E9236` | `ERR_CLI_INCLUDE_CYCLE` | `ERR_CLI_007` | makefile | Cyclic `$mk_include` chain | 1 |
| `E9237` | `ERR_CLI_RULE_FAILED` | `ERR_CLI_008` | makefile | Rule failed (non-zero exit) | 1 |
| `E9238` | `ERR_CLI_RULE_SIGNALED` | `ERR_CLI_009` | makefile | Rule terminated by signal | 1 |
| `E9239` | `ERR_CLI_BAD_TARGET_TRIPLE` | `ERR_CLI_010` | makefile | Bad `--target` / `--cross-arch` triple or unsupported ISA | 2 |
| `E9240` | `ERR_CLI_BAD_EMIT_KIND` | `ERR_CLI_011` | makefile | Bad `--emit` kind or kind not valid for the target | 2 |
| `E9241` | `ERR_CLI_OUTPUT_PATH_INVALID` | `ERR_CLI_012` | makefile | Output path unwritable, or `-o` is a file with several `--emit` kinds | 2 |
| `E9242` | `ERR_CLI_BOOTSTRAP_STAGE_MISMATCH` | `ERR_CLI_013` | makefile | Bootstrap stage-N / stage-N+1 compiler hashes differ | 7 |
| `E9243` | `ERR_CLI_NONDETERMINISTIC_BUILD` | `ERR_CLI_014` | makefile | `--deterministic` produced different bytes twice | 7 |
| `E9244` | `ERR_CLI_WORKSPACE_MEMBER_MISSING` | `ERR_CLI_015` | makefile | `--workspace` member listed but missing on disk | 3 |
| `E9245` | `ERR_CLI_UNKNOWN_PRINT_KEY` | `ERR_CLI_016` | makefile | Unknown `vetrac print` key | 2 |
| `E9246` | `ERR_CLI_BAD_MESSAGE_FORMAT` | `ERR_CLI_017` | makefile | Unknown `--message-format` / `--error-format` | 2 |
| `E9247` | `ERR_CLI_SYSROOT_INVALID` | `ERR_CLI_018` | makefile | `--sysroot` missing or lacks target libc/runtime stubs | 3 |
| `E9248` | `ERR_CLI_CKPT_BAD_TARGET` | `ERR_CLI_019` | debug | Invalid `load_from` target, missing `<ckpt_id>`, unknown `checkpoint` subcommand | 6 |
| `E9249` | `ERR_CLI_CKPT_SLOT_NOT_FOUND` | `ERR_CLI_020` | debug | Checkpoint slot not found or already deleted | 6 |
| `E9250` | `ERR_CLI_CKPT_HEADER_INVALID` | `ERR_CLI_021` | debug | Slot/bundle header invalid (bad magic, unsupported `format_version`, bundle signature failure) | 6 |
| `E9251` | `ERR_CLI_CKPT_TTL_EXPIRED` | `ERR_CLI_022` | debug | Checkpoint TTL expired and auto-reaped | 6 |
| `E9252` | `ERR_CLI_CKPT_QUOTA_EXCEEDED` | `ERR_CLI_023` | debug | Checkpoint zone quota exceeded or zone not provisioned (surfaces `E8317`) | 6 |
| `E9253` | `ERR_CLI_CKPT_AEAD_MISMATCH` | `ERR_CLI_024` | debug | Backend AEAD tag mismatch | 6 |
| `E9254` | `ERR_CLI_CKPT_IMPORT_CONFLICT` | `ERR_CLI_025` | debug | `checkpoint import`: id collision or bundle epoch older than staged slot | 6 |
| `E9255` | `ERR_CLI_CKPT_RESTORE_CORRUPT` | `ERR_CLI_026` | debug | Decompression or ECC/CRC32C verification failure (`E8312`/`E8314`) | 6 |
| `E9256` | `ERR_CLI_TTD_TRACE_INVALID` | `ERR_CLI_027` | debug | `.vttd` trace invalid, truncated or recorded on an incompatible ISA | 6 |
| `E9257` | `ERR_CLI_CKPT_MIGRATION_FAILED` | `ERR_CLI_028` | debug | Cross-ISA/topology migration failed without `--cpu-fallback` | 6 |
| `E9258` | `ERR_CLI_TTD_OUT_OF_WINDOW` | `ERR_CLI_029` | debug | TTD `goto`/`rstep` target outside the recorded window | 6 |
| `E9259` | `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS` | `ERR_CLI_030` | debug | `--ckpt-ttl` outside `30m`..`7d` | 6 |
| `E9260` | `ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED` | `ERR_CLI_031` | debug | `--ttl-extend` beyond `7d` from slot creation | 6 |
| `E9261` | `ERR_CLI_TTD_RING_UNAVAILABLE` | `ERR_CLI_032` | debug | `--ttd` trace ring unavailable on `$baremetal` | 6 |
| `E9262` | `ERR_CLI_EXEC_BINARY_INVALID` | `ERR_CLI_033 (debug doc)` | debug | `vetra exec` stale/non-Vetra binary or supervisor spawn failure | - |
| `E9263` | `ERR_CLI_RUN_TARGET_AMBIGUOUS` | `ERR_CLI_034 (debug doc)` | debug | `vetra run` target ambiguous or not found | - |
| `E9264` | `ERR_CLI_BAREMETAL_NOT_RUNNABLE` | `ERR_CLI_035 (debug doc)` | debug | `--profile=$baremetal` cannot run on a hosted OS | - |
| `E9265` | `ERR_CLI_TARGET_NO_EMULATION` | `ERR_CLI_036 (debug doc)` | debug | Non-native `--target` without an emulation backend | - |
| `E9266` | `ERR_CLI_CWD_INVALID` | `ERR_CLI_037 (debug doc)` | debug | `--cwd` missing or inaccessible | - |
| `E9267` | `ERR_CLI_CLONES_OUT_OF_RANGE` | `ERR_CLI_038 (debug doc)` | debug | `--clones=N` outside `1..=1024` | - |
| `E9268` | `ERR_CLI_COEXEC_UNKNOWN_TOKEN` | `ERR_CLI_039 (debug doc)` | debug | `--coexec` unknown token | - |
| `E9269` | `ERR_CLI_TC_QOS_INVALID` | `ERR_CLI_040 (debug doc)` | debug | `--tc-qos` malformed or weights not summing to `100` | - |
| `E1-923000000` | `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` | `ERR_CLI_041 (debug doc)` | debug | `--ckpt-interval` below the `250ms` floor | - |
| `E1-923000001` | `ERR_CLI_STRICT_DEVICE_ABSENT` | `ERR_CLI_042 (debug doc)` | debug | `--strict`: requested co-execution device class absent | 1 |
| `E1-923000002` | `ERR_CLI_STRICT_CKPT_ZONE_ABSENT` | `ERR_CLI_043 (debug doc)` | debug | `--strict`: `$boot_hot_ckpt_zone` not provisioned | 5 |
| `E1-923000003` | `ERR_CLI_STRICT_ECC_UNAVAILABLE` | `ERR_CLI_044 (debug doc)` | debug | `--strict`: requested hardware ECC not available | 5 |
| `E1-923000004` | `ERR_CLI_DEBUG_SESSION_DENIED` | `ERR_CLI_045 (debug doc)` | debug | `debug --attach/--core/--ckpt` permission or session-open failure | - |
| `E1-923000005` | `ERR_CLI_PROFILE_CONFIG_INVALID` | `ERR_CLI_046 (debug doc)` | debug | `vetra profile` configuration error or collection failure | - |
| `E1-923000006` | `ERR_CLI_RESTORE_TIMEOUT` | `ERR_CLI_047 (debug doc)` | debug | Restore pipeline `--timeout` expired | - |
| `E1-923000007` | `ERR_CLI_PRUNE_REFUSED_LIVE_SLOT` | `ERR_CLI_048 (debug doc)` | debug | `checkpoint prune` refused: slot belongs to a running task | - |
| `E1-923000008` | `ERR_CLI_PACKAGE_NAME_INVALID` | `ERR_CLI_033 (architecture doc)` | architecture | Invalid package/project name (reserved `$`-keyword, dunder-shaped, bad characters, length > 64) | 2 |
| `E1-923000009` | `ERR_CLI_NEW_TARGET_EXISTS` | `ERR_CLI_034 (architecture doc)` | architecture | `vetra new` target directory exists and is non-empty | 2 |
| `E1-923000010` | `ERR_CLI_INSTALL_CONFLICT` | `ERR_CLI_035 (architecture doc)` | architecture | `vetra install` binary-name collision, or `uninstall` of an unknown package | 2 |
| `E1-923000011` | `ERR_CLI_DIRTY_TREE_REFUSED` | `ERR_CLI_036 (architecture doc)` | architecture | `vetra fmt`/`lint --fix` refused: dirty tree without `--allow-dirty` | 2 |
| `E1-923000012` | `ERR_CLI_PUBLISH_REJECTED` | `ERR_CLI_037 (architecture doc)` | architecture | `vetra pkg publish` rejected (path-only dependency, missing `$license`, dirty tree) | 3 |
| `E1-923000013` | `ERR_CLI_PKG_ADD_UNSATISFIABLE` | `ERR_CLI_038 (architecture doc)` | architecture | `vetra pkg add` requirement unsatisfiable | 3 |
| `E1-923000014` | `ERR_CLI_AUDIT_ADVISORY` | `ERR_CLI_039 (architecture doc)` | architecture | `vetra pkg audit` advisory at or above `--deny` severity | 1 |
| `E1-923000015` | `ERR_CLI_REGISTRY_UNREACHABLE` | `ERR_CLI_040 (architecture doc)` | architecture | Registry unreachable after `net.retries` attempts | 8 |
| `E1-923000016` | `ERR_CLI_OFFLINE_CACHE_MISS` | `ERR_CLI_041 (architecture doc)` | architecture | `--offline`: required package missing from cache | 8 |
| `E1-923000017` | `ERR_CLI_LOCKFILE_WOULD_CHANGE` | `ERR_CLI_042 (architecture doc)` | architecture | `--locked`/`--frozen`: `pkg.lock` would change | 3 |
| `E1-923000018` | `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` | `ERR_CLI_043 (architecture doc)` | architecture | Registry/index signature or archive content-hash mismatch | 8 |
| `E1-923000019` | `ERR_CLI_ARCHIVE_REJECTED` | `ERR_CLI_044 (architecture doc)` | architecture | Archive extraction rejected (path traversal, absolute path, symlink escape, decompression bomb) | 8 |

**Platform integration (R9)**: the code-protection and VBF commands add **no** `CliToolError` member: seal failures are `SealError` (a crypto-block enum, surfaced by name, Section 8.6), VBF failures are the VBF set's diagnostics, and every flag-level problem reuses an existing member (`ERR_CLI_BAD_FLAG`, `ERR_CLI_BAD_TARGET_TRIPLE`, `ERR_CLI_BAD_EMIT_KIND`, `ERR_CLI_EXEC_BINARY_INVALID`, `ERR_CLI_OUTPUT_PATH_INVALID`). The table above stays complete at 60 conditions.

`--json` records print the numeric `error_id` next to the variant name (`"code":"ERR_CLI_BAD_FLAG","error_id":"E9230"`); the exit status column is the mapping of Section 1.2.

## 6.5 Edge Cases & Normative Behaviours
1. **Workspace discovery**: with no `--workspace`, the CLI searches `registrar.pkg.yml` in the current directory and then every ancestor up to the filesystem root or the first directory containing a `.git`/`.vetra-root` marker; not found is `ERR_CLI_MANIFEST_INVALID` / exit `3`.
2. **Duplicate flags** across `--flag` and `VETRA_*` are not duplicates: env is a lower layer. Two occurrences of the same CLI flag are `ERR_CLI_BAD_FLAG` (Section 5.1).
3. **Abbreviations**: long-option prefix abbreviation (`--prof` for `--profile`) is rejected (Python `argparse allow_abbrev` is disabled); only the documented short flags exist.
4. **Argument files**: `@file` expansion (gcc/javac `@argfile`) is supported **only** as the sole argument form `vetra @args.txt` (one argument per line, `#` comments); mixed use is `ERR_CLI_BAD_FLAG`.
5. **Non-UTF-8 arguments** (Unix): preserved as `bytes`-backed `OsString`; only flags whose value must be text (`--profile`, `--target`) reject them (`ERR_CLI_BAD_FLAG`).
6. **Concurrency**: two concurrent `vetra pkg sync` in one workspace serialise through an advisory lock file `target/.vetra-lock` (`flock`/`LockFileEx`); the loser waits with a `Deadline` of `net.timeout` and prints "Blocking waiting for file lock" at `-v`.
7. **Determinism**: given identical `pkg.lock`, sources, `--profile`, `--target`, `--mcpu` and toolchain version, `vetra build` output is bit-identical (timestamps zeroed, canonical symbol/section order — the same property enforced by bootstrap `Stage 2 == Stage 3`).
8. **Interrupt handling**: the first `SIGINT`/`SIGTERM` requests cooperative cancellation (`CancelToken`, `$intr` top-half ISR ack is the only `SYNC-GATE`); a second `SIGINT` within 2 s aborts with exit `130` without waiting for cleanup.
9. **Resource limits**: command handlers allocate in `$vmem.$tier2_dram` by default; `vetra build --profile=$bootstrap` is restricted to the Stage-0/Stage-1 arena budget (`ERR_BOOT_002`); `--vmem-tier=N` caps *residency*, it does not change correctness.

## 6.6 Cross-Language Mapping (Reference Only)
| Python (`argparse`/`click`/`typer`) | Rust (`clap`) | Java (`picocli`) | C (`getopt_long`) | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| `parser.add_argument("--x", type=int)` | `#[arg(long)] x: i32` | `@Option(names="--x") int x` | `{"x", required_argument, 0, 'x'}` | `$@Arg(long: "x")` on a `$struct` field (`$std::devtools::cli`) |
| subparsers | `#[derive(Subcommand)]` | `@Command(subcommands=...)` | manual `argv[1]` switch | `$@Subcommand` / `$switch (cmd)` as in Section 4.2 |
| `allow_abbrev=False` | default (no abbreviation) | `abbreviatedOptionsAllowed=false` | `getopt_long` abbreviates by default | always disabled |
| `exit(2)` on usage | exit `2` | exit `2` (`ExitCode.USAGE`) | `exit(EXIT_FAILURE)` | exit `2` |
| `sys.exit(code)` | `std::process::exit` | `System.exit` | `exit()` | `$ret int32` from `main`; no `exit` that skips `$defer`/destructors |

## 6.7 Gaps Logged for This Document
> **RESOLVED (R2-A1-01, owner decision R3)**: the CLI tags are the numeric `$enum` `CliToolError` in `E9230..E9269` plus its overflow band (Section 6.4); `--json` emits the numeric `error_id` next to the variant name. `ERR_MK_*` and `ERR_BOOT_*` stay names; `CliError` (`E10540..E10559`) remains the library-level enum.

> **PENDING CONVENTION (R2-A1-02)**: `$std::devtools::cli::CliParser` accessors used in the dispatcher (`get_or`, `flag`, `count`, `trailing_passthrough`) and `$std::fs::which` are used with the signatures shown here; the library spec should add them to its `ParsedMatches` listing. This is a library alignment, not a language change.

## 6.8 Benchmarks & Platform Notes
- **Startup**: `vetra --version` budget `<= 3 ms` cold on x86-64/ARM64 (single static image, no dynamic loader work, no registry access); `vetra check` on a warm incremental cache `<= 50 ms` for an unchanged 1 000-file workspace (content-hash short circuit, `ASYNC` directory walk).
- **Parallel diagnostics ordering**: workers produce diagnostics into per-worker `$chan` rings merged by a deterministic `(file, line, col, code)` sort before printing, so `-j 1` and `-j 64` print identical output.
- **x86-64 / ARM64**: no ISA-specific CLI behaviour except `--mcpu` validation tables; CLI binaries are built with `$profile=$release` and the seed-compatible subset required by the bootstrap pipeline.
- **GPU/TPU targets** (`nvptx64`, `spirv64`, `vetra-mpu-v1`): `vetra run` requires the matching runtime; `vetra check`/`build` work without device hardware, and `vetra test` on such targets marks device tests `ignored` (reported, not failed) when no device is present.

---

# 7. PRODUCT FRONT DOORS: `vvm`, `vre`, `vetra run --engine` & THE VDK TOOL CATALOG

- **NOTE**: The platform documents ([`../platform/0-index.md`](../platform/0-index.md): VVM = execute images, VRE = run programs, VDK = build programs) define three product front doors next to the `vetra` command family of Sections 1 to 6. This section is the **CLI-side authority** for how they relate to `vetra`: names, shared flags, exit statuses and the engine selector. The machine-level option tables stay owned by [`../platform/vvm/12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md) and [`../platform/vre/2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md); they are **not restated** here. The tool catalog of the kit is [`../platform/vdk/2-tool-catalog-and-command-line-reference.md`](../platform/vdk/2-tool-catalog-and-command-line-reference.md).
- **NOTE (status)**: `vvm` and `vre` are DESIGN as product names (the implemented developer tool is `vmtool`, see Section 7.5); the `--engine` selector, `vetra tools`, `vetra image`, `vetra runtime` and `vetra vvm|vre` delegation are **PENDING CONVENTION (R9-CLI-02)** until ratified together with R6-VVM-01, R6-VRE-02 and R6-VDK-20. Execution class of all of them is `ASYNC`.

## 7.1 One Launch Sequence, Several Front Doors

| Front door | Input | Compiles? | Engine | Exit-status family | Owner of the option table |
| :--- | :--- | :-: | :--- | :--- | :--- |
| `vetra run` | `.vtra` source, `--bin`, `--example`, a native binary, **or** a `.vmar` image / `.vcnt` container | yes, when the input is source | selected by `--engine` (Section 7.3) | `vetra` table (Section 1.2) plus the image-launcher statuses when the engine is `vm` (Section 1.2.2) | [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) Section 1 |
| `vetra exec` | prebuilt **native** binary only | no | native | `vetra` table | same |
| `vre run` | `.vmar` image, `.vcnt` container, `--bin NAME`, `--module PATH` | never | VVM through the VRE (policy, module path, configuration) | `vetra` table plus image-launcher statuses | VRE launcher file Section 3 |
| `vvm run` | one `.vmar` image | never | VVM only (no module path, no `$std` discovery) | image-launcher statuses (Section 1.2.2) | VVM launcher file Sections 3 to 9 |
| `vmtool run` / `exec` | `.vmar` / `.vtra` | `exec` only | the implemented interpreter slice | `0`, guest status, `1`, `65`, `66`, `67` | `vetra/platform/vvm/interpreter` |

All front doors end in the same launch sequence (parse, find runtime home, merge configuration, apply policy, load, verify, link, run); `vetra run --engine=vm` is therefore **equivalent** to building the image and calling `vre run` (or `vvm run` when no VRE is installed). Authoring commands (`build`, `check`, `fmt`, `lint`, `doc`, `debug`, `profile`, `bench`, `fuzz`, `pkg publish`) exist only under `vetra`; typing one under `vre` or `vvm` is `ERR_CLI_BAD_FLAG` ("authoring command: install the VDK"). `vetra <external>` and `vre <external>` both fall back to `vetra-<external>` / `vre-<external>` on `PATH`; built-in names always win.

## 7.2 `vvm` and `vre` Command Surfaces (Summary)

```text
vvm run     [OPTIONS] image.vmar [-- APP_ARGS...]     vre run         <image.vmar|container.vcnt|--bin NAME|--module PATH> [OPTIONS] [-- APP_ARGS...]
vvm verify  [--caps LIST] image.vmar                  vre info        [--json]
vvm dis     image.vmar                                vre verify      [--runtime-home DIR] [--rebuild-boot]
vvm debug   [OPTIONS] image.vmar [-- APP_ARGS...]     vre list-modules [--family F] [--json]
vvm canon   in.vmar out.vmar                          vre check-policy <image.vmar> [--json]
vvm rehash  in.vmar out.vmar     # checksums only     vre config      <get|list|path|validate> [KEY]
vvm sha256 FILE | vvm crc32c FILE | vvm fuzz image.vmar SEED COUNT [STEPS] | vvm version
```

| Aspect | Rule (CLI authority) |
| :--- | :--- |
| shared global flags | `vvm` and `vre` accept exactly the runtime-relevant subset of Section 1.1: `-j/--threads`, `--vmem-tier`, `--json`/`--sarif`/`--message-format`, `--color`, `-q/-v/-vv`, `-C/--cwd`, `--offline`, `--config`, `-h`, `-V`, `--`; the rest is `ERR_CLI_BAD_FLAG` |
| shared run flags | every flag of the run CLI Sections 1.2 and 1.3 that has a runtime meaning (`--env`, `--env-file`, `--clear-env`, `--cwd`, `--stdin`, `--timeout`, `--kill-after`, `--time`, `--clones`, `--coexec`, `--ecc`, `--tc-qos`, `--vmem-limit`, `--tier-budget`, `--ckpt-*`, `--strict`) keeps its meaning, bounds and error ids |
| runtime-only flags | `--runtime-home`, `--module-path`, `--add-library`, `--limit`, `--sandbox`, `--grant`, `--deny`, `--policy`, `--mode`, `--jit`, `--verify`, `--print-config`, `--dry-run` and the VVM option set (`--arena-mb`, `--caps`, ...) exist **only** on `vvm`/`vre` and on `vetra run --engine=vm` (they are forwarded); on a native run they are `ERR_CLI_BAD_FLAG` |
| environment | `VETRA_*` as Section 5.1; `VVM_*` and the `VETRA_RUNTIME_*` family as defined by the platform files; **an explicit `VETRA_*` variable wins over its `VVM_*` twin**; no variable can relax a restriction fixed by the embedder or by the policy ceiling |
| former name collision `seal` | **RESOLVED (owner decision, R9-CLI-03)**: the image-checksum subcommand is renamed `seal` -> `rehash` (`vmtool rehash`, `vvm rehash`); it recomputes the checksums of an edited image and is **not** code sealing. `vetra image finalize` keeps its name and maps to `vmtool rehash` / `vvm rehash`; `vetra seal` always and only means code sealing (Section 8) |

## 7.3 `vetra run --engine` — Resolution of Conflicts C-1 / C-2

```text
vetra run   [--engine=auto|native|vm] <app.vtra | app_bin | image.vmar | container.vcnt | --bin NAME | --example NAME> [FLAGS] [-- APP_ARGS...]
vetra debug [--engine=auto|native|vm] ...                      # vm: the VVM monitor / agent interface (R6-VDK-15)
```

| `--engine` | Meaning | Implicit build | Launch |
| :--- | :--- | :--- | :--- |
| `auto` (default) | decided by the input | per input | `.vmar`/`.vcnt` -> `vm`; native binary -> `native`; source, `--bin`, `--example` -> the key `run.engine` of the configuration layers (Section 6.2; default `native`) |
| `native` | build and run a host executable (the behaviour of the run CLI Section 1) | `vetra build --profile=<p>` | supervisor, `$vmem` runtime |
| `vm` | build a VVM image and run it | `vetrac compile --emit=vmar --target=vvm` (Section 7.4) | `vre run` when a runtime is installed, else `vvm run`; the same launch sequence |

Rules:

1. `--engine` is defined for `vetra run` and `vetra debug` only; `vetra exec` is native-only and never takes it (a `.vmar` given to `exec` is `ERR_CLI_EXEC_BINARY_INVALID` with the note "use `vetra run` or `vvm run`").
2. A contradiction between `--engine` and the input (`--engine=native` with a `.vmar`; `--engine=vm` with an ELF/PE/Mach-O binary) is `ERR_CLI_BAD_FLAG`, exit `2`. `--engine=vm` with `--target=<native ISA>` is also `ERR_CLI_BAD_FLAG`: the engine fixes the target to `vvm`.
3. `VETRA_ENGINE` is the environment form (`auto|native|vm`); resolution is the Section 5.1 chain, so an explicit flag wins.
4. The default profile of the implicit build is `$dev`; `--profile=$baremetal` with `--engine=vm` is `ERR_CLI_BAREMETAL_NOT_RUNNABLE` as on the native path.
5. A `.vtra` project may pin its engine with `$profiles.<name>.run.engine` (manifest) or `run.engine` in `.vetra/config.yml`.
6. `--engine=vm` accepts the runtime-only flags of Section 7.2 and forwards them to the launcher unchanged; with `--strict`, a flag the selected runtime cannot honor (for example `--mode=tiered` on an interpreter-only build) is a hard error exactly as in the VRE degradation table.

```vetra
$enum: EngineChoice : u8 { Auto = 0, Native = 1, Vm = 2 }

$fn:"resolve_engine"(EngineChoice flag, string input_ext, bool is_source_like, EngineChoice configured) -> Result[EngineChoice, string] {
    $if (input_ext == "vmar" || input_ext == "vcnt") {
        $if (flag == EngineChoice::Native) { $ret Result::Err("ERR_CLI_BAD_FLAG: --engine=native with an image"); }
        $ret Result::Ok(EngineChoice::Vm);
    }
    $if (flag != EngineChoice::Auto) { $ret Result::Ok(flag); }
    $if (is_source_like && configured != EngineChoice::Auto) { $ret Result::Ok(configured); }
    $ret Result::Ok(EngineChoice::Native);
}

$test: "engine_resolution_is_input_driven" {
    assert_eq(resolve_engine(EngineChoice::Auto, "vmar", false, EngineChoice::Auto).unwrap(), EngineChoice::Vm);
    assert_eq(resolve_engine(EngineChoice::Auto, "vtra", true, EngineChoice::Vm).unwrap(), EngineChoice::Vm);
    assert_eq(resolve_engine(EngineChoice::Auto, "vtra", true, EngineChoice::Auto).unwrap(), EngineChoice::Native);
    assert_true(resolve_engine(EngineChoice::Native, "vmar", false, EngineChoice::Auto).is_err());
}
```

## 7.4 `--emit=vmar` and the Virtual Target `vvm` — Resolution of Conflict C-1 / R6-VDK-06

| Item | Definition (CLI authority) |
| :--- | :--- |
| `--emit=vmar` | writes a VVM bytecode image (`.vmar`, [`../platform/vvm/2-bytecode-and-vmar-image-format.md`](../platform/vvm/2-bytecode-and-vmar-image-format.md)); one module per image until R6-VVM-04 fixes multi-module packaging |
| `--target=vvm` | the **virtual target** of the bytecode generator; it is a driver-level selector, **not** an ISA row of [`docs/vetra/targets.md`](../vetra/targets.md) (that file is unchanged) and not a `--mcpu` target (`--mcpu` with `vvm` is `ERR_CLI_BAD_TARGET_TRIPLE`) |
| coupling | `--emit=vmar` implies `--target=vvm` and `--target=vvm` implies `--emit=vmar` (both given: consistent, no error); `--emit=vmar` with a native `--target`, or `--target=vvm` with `bin`/`obj`/`so`/... is `ERR_CLI_BAD_EMIT_KIND`, exit `2` |
| combinations | `--emit=vmar,ir,deps,metadata` is valid; `-o` is then a directory (Section 3.3.1 of the makefile document) |
| `$vmem` and profiles | all build profiles apply; `$baremetal` yields no runnable image on a hosted OS (same rule as native) |
| `vetrac print` | `target-list` gains the entry `vvm (virtual)`; `file-names --emit=vmar` prints `<name>.vmar` |
| implemented path | until the generator is wired into `vetrac`, the same image is produced by `vmtool compile src.vtra -o out.vmar` (IMPLEMENTED for language level 0); the CLI flags above are the contract the driver implements |

The extension and content of `--emit=lib` for the VM target are in Section 9 (conflict C-5, `.vlib`).

## 7.5 The VDK Tool Catalog as CLI Commands

```text
vetra tools list [--group=<build|run|debug|image|test|doc|bootstrap|seal|vbf>] [--json]
vetra tools which <tool>               # absolute path of the resolved executable and its product (VDK|VRE|VVM)
vetra tools info  <tool> [--json]      # synopsis, owner document, status mark, exit-status family
vetra image   <verify|dis|canon|finalize|sha256|crc32c|fuzz> <args...>     # image toolbox, mapping of vmtool/vvm
vetra asm     <in.vasm> -o <out.vmar>                                      # text assembler (development tool)
vetra runtime <install|list|use|remove|verify> [<version>] [--json]        # runtime manager (R6-VDK-02 / R6-VRE-08)
vetra vvm  <vvm-subcommand...>         # delegates to the installed vvm
vetra vre  <vre-subcommand...>         # delegates to the installed vre
```

| Command | Behaviour | Parity |
| :--- | :--- | :--- |
| `vetra tools list` | prints the catalog of the VDK tool-catalog file Section 2 (command, group, role, status IMPLEMENTED / DOCUMENTED / DESIGN); `--json` is stable and additive | `ls $JAVA_HOME/bin`, `rustup component list` |
| `vetra tools which` / `info` | resolves through `$VETRA_HOME/bin`, the active runtime and `PATH` in that order; unknown tool is `ERR_CLI_UNKNOWN_COMMAND`, exit `2` | `which`, `rustup which` |
| `vetra image verify\|dis\|canon\|sha256\|crc32c\|fuzz` | the VVM tool subcommands of the same names (VVM launcher file Section 9); exit `0`, `65` (verifier rejection), `66` (unreadable) | `javap`, `jar` (inspection half) |
| `vetra image finalize` | recompute section CRC and digests of an edited image (maps to `vmtool rehash`, `vvm rehash`) | `jarsigner` is **not** the analogue: no signature is made (Section 8) |
| `vetra asm` | the `.vasm` to `.vmar` assembler (`assemble.sh` today) | `as`, `jasmin` |
| `vetra runtime install\|list\|use\|remove\|verify` | manages runtimes under `$VETRA_HOME/runtimes`; `verify` equals `vre verify`; exit `0`, `2`, `8` | `rustup toolchain`, `sdk install java` |
| `vetra vvm` / `vetra vre` | `exec`s the product binary with the remaining arguments and the Section 1.1 flags that the product accepts; absent product is `ERR_CLI_EXEC_BINARY_INVALID` with an install hint | `cargo <external>`, `git <external>` |

These names close R6-VDK-02 (`vetra runtime`), R6-VDK-07 (assembler and image tools as `vetra` subcommands) and, together with Section 7.3, R6-VDK-20 on the CLI side. They are **PENDING CONVENTION (R9-CLI-02)** as a group until the platform sets accept them. Implemented tools that stay outside `vetra` (`primitive_x86_64`, `bootstrap_compiler`, `build_chain.sh`, the `tools/*.sh` scripts) keep their own command lines; `vetra tools list` shows them with status IMPLEMENTED and group `bootstrap`.

---

# 8. CODE PROTECTION (SEAL), KEY MANAGEMENT & VBF: THE COMMAND SURFACE

- **NOTE**: This section integrates the **code-sealing set** ([`../platform/seal/1-overview-goals-and-threat-model.md`](../platform/seal/1-overview-goals-and-threat-model.md)) and the **VBF set** ([`../platform/vbf/1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md)) into the `vetra` command family. The complete reference of the new commands, flags, configuration keys and environment variables is [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md); this section gives the grammar-level rules and the effect on the existing commands. The seal set's own ids (`R7-SEAL-nn`) and the VBF set's ids (`R8-VBF-nn`) stay with their owners; ids of this CLI integration are `R9-CLI-nn` (Section 9.3).
- **NOTE (status)**: everything in this section is DESIGN. The implemented VVM build rejects every image with the `SIGNED` flag; `verify.require_signed: true` rejects every image until the verifier exists.
- **NOTE (terminology)**: "seal" in this section means **code sealing** (signature plus optional encryption of build outputs). The "sealed header" of a checkpoint slot ([`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) Section 5.2) is the AEAD-protected slot header, and the image tool `rehash` (`vmtool rehash`, `vvm rehash`, formerly `seal`) recomputes image checksums; neither is code sealing (Section 7.2).

## 8.1 The Model in Five Lines

1. At installation Vetra generates a **per-installation Ed25519 key** (the installation key, `ik`) held by the protected seal agent; the secret is stored in the 64-byte `seed || public` form, is never printable and never exported (`vetra keys` has no `export-private`).
2. A build output can be **signed** (mode `sign`) or **sealed** (mode `seal`: signed manifest, encrypted sections, wrapped content key, metadata block with the public key at the top of the file).
3. When a protection scope is on, the **compiler, interpreter, executor and debugger verify the signature before compiling or executing** and reject unsigned or invalid code (`ERR_SEAL_NOT_SEALED`, `ERR_SEAL_SIGNATURE_INVALID`, ...); there is no option to skip verification. Verification is `ASYNC`; the only `SYNC-GATE` is the signature gate that precedes the first compile or execute step.
4. **Protection is off by default** (`seal.internal`, `seal.share`, `seal.cross` all `false`; zero cost) and is toggled **separately** for the three scopes: `internal` (one installation), `share` (artifacts for other installations), `cross` (artifacts for another OS or CPU, which the VRE rematerializes).
5. On `cross`, a foreign sealed binary (for example a Windows `.exe` on a Linux server) is decrypted, rebuilt from its VBF payload for the local OS and CPU and installed by an **atomic, crash-safe transaction** whose only CLI visibility is a status or an error (Section 8.5).

## 8.2 Scopes, Modes and the Toggle Flag

| Item | Values | Default | Source of truth |
| :--- | :--- | :-: | :--- |
| scope toggle `--seal=<list>` | `off`, or a comma list of `internal`, `share`, `cross` (repeatable, merged) | `off` | seal file 5 Section 1 |
| artifact mode `--seal-mode` | `sign`, `seal` | `seal` when `share` or `cross` is on, `sign` when only `internal` is on | seal file 5 Section 2 |
| config keys | `seal.internal`, `seal.share`, `seal.cross` (booleans) | `false` | seal file 5 Section 5 |
| environment | `VETRA_SEAL` | unset | seal file 5 Section 7 |
| policy | `conf/policy/seal.yml`: `floor` (scopes users cannot turn off), `ceiling` (restrict-only limits) | none | seal file 5 Section 6 |

```text
effective_scopes = floor  UNION  resolve(flag, env, config)        clipped to  ceiling
```

Rules (normative, from the seal set): the three scopes are independent; turning on `share` or `cross` is **always an explicit act** (flag, configuration key or environment variable) and can never be done by a build file, a package manifest or an artifact (`registrar.pkg.yml` attempting it is `ERR_CLI_BAD_FLAG`; a project may only *request* it through `seal.require`); a flag cannot lower the policy floor; a sealed container offered to a tool whose scope is off is rejected with `ERR_SEAL_SCOPE_DENIED` naming the scope, never silently run and never silently downgraded; scopes are fixed at session start. Flag resolution is the Section 5.1 chain, intersected with the policy file.

## 8.3 Per-Installation, Per-Project and Per-Environment Policy

| Level | Where | Writable by | Effect |
| :--- | :--- | :--- | :--- |
| installation policy | `<runtime-home>/conf/policy/seal.yml` | administrator | `floor` / `ceiling`; outranks everything in the restrictive direction |
| user | `$VETRA_HOME/config.yml` `seal.*` | the user | defaults for that user; cannot go below the floor |
| project | `<workspace>/.vetra/config.yml` `seal.*`, `registrar.pkg.yml` `$profiles` `seal.require` | the project | may set non-scope defaults (`seal.payload`, `seal.targets`) and **request** scopes; cannot turn `share`/`cross` on |
| environment | `VETRA_SEAL*` | the caller | as flags, below flags |
| invocation | `--seal`, `--seal-*`, `--config seal.*=...` | the caller | highest, clipped by the policy |

## 8.4 Commands That Honor the Scopes

| Command | Behaviour when a scope is on |
| :--- | :--- |
| `vetra build`, `vetrac compile`, `vetrac link`, `vetra make` rules | producer options (`--seal-mode`, `--seal-recipient`, `--seal-targets`, `--seal-payload`, ...); sealing happens after linking (makefile document Section 3.3.10) |
| `vetra run`, `vetra exec`, `vre run`, `vvm run` | verify (and rematerialize) before executing; the program is never started on rejection (exit `65`); `exec` accepts sealed wrappers |
| `vetra debug`, `vetra profile` | verify; attach, read, symbols and stepping follow the debug-grant policy ([`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) Section 11) |
| `vetra load_from checkpoint`, `vetra checkpoint inspect` | restore verifies the same container; `inspect` shows `container_id` and `manifest_sha256`, never code |
| `vetra pkg publish` | publishes sealed or signed artifacts as opaque files (Section 3.2, makefile document Section 3.3.12) |
| `vetra repl --load`, `vetra test` | same rules; tests build sealed fixtures with a throwaway key store |
| `vetra explain` | knows the `SealError`, `VcError` and `DcvbfError` members and the VBF diagnostics |
| `vetra env` | prints the scopes in effect and the key backend (never a secret) |
| `vetra fmt`, `lint`, `doc`, `clean`, ... | no seal behavior: `--seal` is accepted and ignored with `W_CLI_SEAL_IGNORED` |

## 8.5 Cross-Platform Execution: What the CLI Shows

Running a sealed container that lacks a slice for the local OS and CPU triggers the **rematerialization transaction** of the VRE (decrypt, verify, lower from the VBF payload, assemble, link, check, commit; staged privately, one commit point, crash-safe journal; cached by VBF hash, target, compiler version and policy). The CLI intentionally exposes **no plaintext intermediate**:

| Visibility | Surface |
| :--- | :--- |
| progress | one `stderr` line per phase at `-v` (`rematerializing <container_id> for <triple> ...`), phases only, never content |
| result | the run starts, or exit `65` with a `SealError` (for example `ERR_SEAL_REBUILD_FAILED`, `ERR_SEAL_COMMIT_FAILED`, `ERR_SEAL_NO_RECIPIENT`), `1` for `ERR_SEAL_LOCK_TIMEOUT` |
| control | `--seal-cache=on\|off\|readonly`, `--seal-wait=<dur>`, and the refusal flag `--no-rematerialize` (reference file Section 3.3) |
| management | `vetra seal materialize` (warm the cache without running), `vetra seal cache {list,verify,prune,purge}`, `vetra seal audit` (no secrets) |
| forbidden | there is no command that prints, copies or opens the staging area or the decrypted payload; the only decrypt-to-disk path is `vetra seal export` under a signed grant and policy |

## 8.6 Diagnostics

`SealError` is a **library-level numeric enum of the crypto block** ([`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Section 9), not a `CliToolError` member: **no `ERR_CLI_*` condition is added** (`CliToolError` is full: 60 of 60 conditions, Section 6.4). CLI-level problems of the new commands reuse existing members (`ERR_CLI_BAD_FLAG`, `ERR_CLI_BAD_TARGET_TRIPLE`, `ERR_CLI_OUTPUT_PATH_INVALID`, `ERR_CLI_EXEC_BINARY_INVALID`, `ERR_CLI_REGISTRY_UNREACHABLE`, `ERR_CLI_CKPT_AEAD_MISMATCH`). The `--json` record shows the outward `SealError` name as `code` and the lower-level cause in `related`. New **warning names** (not registry codes): `W_CLI_SEAL_IGNORED`, `W_CLI_SEAL_POLICY_FLOOR`, `W_CLI_SEAL_REVOCATION_STALE`. Allocation of any further CLI condition follows the Section 6.4 rule (next free overflow code through a registry change); none is needed by this integration.

## 8.7 VBF Commands (Summary)

VBF (Vetra Bytecode Format, `.vbf`; text form `.vbfs`) tools are transcribed from [`../platform/vbf/19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md); the full reference with options is [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 6. VBF is the platform-independent intermediate shipped instead of source: the sealed portable payload from which the VRE rebuilds a binary for another OS or CPU.

| Command | Purpose |
| :--- | :--- |
| `vetrac emit-vbf` / `vetrac compile --emit=vbf` | produce a canonical VBF module from source (`--emit=vbf` is a new `--emit` kind, makefile document Section 3.3.1) |
| `vetra vbf inspect` / `verify` | structure, sections, hashes, statistics / run the verifier (`--level=hash\|safe\|canonical`) |
| `vetra vbf dis` / `asm` | module to `.vbfs` text and back |
| `vetra vbf canon` / `strip` / `hash` / `link` | canonical rewrite, remove debug (and optionally profile/vendor) sections, print hashes, merge modules |
| `vetra vbf diff` / `patch` | compare two modules (`--level=bytes\|sections\|logical`) / mutate bytes for negative tests |
| `vetra vbf lower` | lower to object, executable, `asm`, `.vmar` or `ir` for a target |
| `vetra vbf upgrade` | rewrite an older major into the current one |
| `vre rematerialize` | the VRE's atomic materializer invoked by hand (Section 8.5); equivalent to `vre seal materialize`; **not a compiler**: it has no codegen, optimization or output-kind flags |

The VBF set marks every command **PENDING (R8-VBF-26)**; the CLI integration ids are R9-CLI-01 (family naming) and R9-CLI-12 (JSON shapes). `vre` itself has **no user-invokable compile step**: the only compilation it performs is the internal, atomic materializer for sealed foreign-platform inputs; the authoring and lowering commands above exist only under `vetra`/`vetrac`.

## 8.8 Certificates (`vetra vc`) and Recoverable Bytecode (`vetra dcvbf`): Summary

Transcribed from [`../platform/seal/22-vc-cli-commands.md`](../platform/seal/22-vc-cli-commands.md) and [`../platform/dcvbf/13-cli-commands.md`](../platform/dcvbf/13-cli-commands.md); the full reference with synopses, option tables, configuration keys, exit tables and examples is Sections 4.3 and 4.4 of [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md). All commands are **PENDING (R10-DCV-13)**; the CLI integration ids are R9-CLI-13 to R9-CLI-17 (Section 9.3).

| Command | Purpose | Class |
| :--- | :--- | :-: |
| `vetra vc issue` | sign a Vetra Certificate from a CSR (or self-issue); the key stays in the key store | `ASYNC` |
| `vetra vc verify` | validate a VC or chain for a purpose (scope, module, tier, time, revocation) | `SYNC` |
| `vetra vc revoke`, `vetra vc vrl {build,verify,import,show}` | record a revocation and build, check and install signed revocation lists | `ASYNC` |
| `vetra vc show`, `export`, `list` | print, write (binary or armor, chain) and list installed VCs | `SYNC` |
| `vetra vc csr`, `import` | create a certificate request; install a VC (and, after fingerprint confirmation, trust its subject key) | `ASYNC` |
| `vetra dcvbf emit` (`vetrac emit-dcvbf`) | compile sources into a DCVBF module with encrypted recovery sections, wrapped to certificate holders | `ASYNC` |
| `vetra dcvbf decompile` | back-convert a DCVBF module or sealed container to source: needs a key and a VC; no option skips authorization or auditing | `ASYNC` |
| `vetra dcvbf inspect`, `verify`, `strip-recovery` | cleartext structure; checks 1 to 18 (and optional decrypt); irreversible conversion to plain VBF | `SYNC`, `ASYNC`, `SYNC` |
| `vetra dcvbf rewrap`, `approve` | add or remove recovery recipients; an approver contributes a share (dual control) | `ASYNC` |
| `vetra seal rewrap --recovery` | the same edit on the container-level recovery-wrap records of a sealed DCVBF container | `ASYNC` |

Exit statuses reuse the existing classes (`1` for `DcvbfError` and for structure, chain, validity and scope class `VcError`; `2` for flag and magic errors; `4` for `inspect --exit-code`; `65` for signature, trust and revocation class `VcError` (R9-CLI-14, RESOLVED; conflict 6 of the reference file Section 10.2); `130` interrupted). **No new status and no `ERR_CLI_*` condition is added.**

---

# 9. RECONCILIATION WITH THE PLATFORM DOCUMENTS & PENDING CONVENTIONS OF THIS INTEGRATION

## 9.1 Conflicts of the VDK Set (Section 10 of `vdk/15`) Where the CLI Documents Are the Authority

| # | Conflict (VDK id) | Resolution (this document family is authoritative) | Where |
| :-: | :--- | :--- | :--- |
| 1 | `--emit` and `--target` have no VM value (C-1, R6-VDK-06) | `--emit=vmar` and the virtual target `vvm` imply each other; `vvm` is a driver selector, not a `targets.md` ISA row | Section 7.4; makefile doc Section 3.3.1 |
| 1 | `--engine=vm` of the plan is undefined (C-2, R6-VDK-20, R6-VVM-01, R6-VRE-02) | `--engine=auto\|native\|vm` on `vetra run` / `vetra debug`; `auto` is decided by the input; `vetra exec` stays native-only | Section 7.3; debug doc Section 1.2 |
| 2 | profile names (C-3, R6-VDK-09) | one union set `$dev`, `$release`, `$realtime`, `$size_opt`, `$bootstrap`, `$baremetal` plus implied `$test`; bare aliases accepted | Section 1.1.2 |
| 3 | `vetra new --template` versus `--lib\|--bin` (C-4) | `--template` canonical; `--lib` = `--template=lib`, `--bin` = `--template=app`; mixing is `ERR_CLI_BAD_FLAG` | Section 3.1 |
| 4 | exit status of `pkg audit` advisories and registry failures, `1`/`8` versus `3` (C-5, R6-VDK-10) | the process status of every `vetra pkg *` command is the CLI table: advisory `ERR_CLI_AUDIT_ADVISORY` = `1`, registry/offline/signature failures = `8`, lock/manifest classes = `3`. The modules document's `ERR_PKG_026` / `ERR_PKG_009` (status `3`) are the *library-level* conditions of the resolver: they set status `3` only when raised **inside** `vetra build`, `vetra run` or `vetra make` (a failed implicit resolution is a manifest/lock failure of the build), never as the status of `vetra pkg audit` or `vetra pkg sync` | Section 3.2; Section 1.2 |
| 5 | `.vlib` meaning (C-5 of file 4, R6-VDK-05) | one extension, typed payload `native`, `vm`, `native+vm` | makefile doc Section 3.3.1a |
| 9 | `--target` value lists (C-9) | the global flag lists the short ids plus the virtual target `vvm`; full triples are validated against `targets.md`; ids absent from `targets.md` (`riscv64`, `vetra-mpu-v1`) are accepted by the CLI grammar and fail target validation with `ERR_CLI_BAD_TARGET_TRIPLE` until the registry adds a row; the CLI never adds rows to `targets.md` | Section 1.1 |
| 10 | `vetra audit ct`, `vetra verify --check-cert`, `vetra debug --interpreter=mi3`, `vetra inspect` named elsewhere (C-12) | `vetra inspect <file>` is defined as a type-sniffing front for `vetra seal inspect`, `vetra vbf inspect`, `vetra image dis` and `vetra checkpoint inspect` (the first matching magic wins; unknown is `ERR_CLI_EXEC_BINARY_INVALID`). `vetra audit ct` and `vetra verify --check-cert` remain **undefined** (R6-VDK-12): all verification commands of this integration are namespaced (`vetra seal verify`, `vetra vbf verify`, `vetra image verify`) so no name is taken from them | Section 9.2 |
| 12 | profiler rate 997 Hz versus 99 Hz | `vetra profile` samples at `99 Hz`; `--sample-hz` accepts `1..=997`, 997 Hz being the debug engine's explicit high-resolution value | debug doc Section 3.1 |
| 13 | `vetra debug --ckpt` and `--core-on-abort` missing from the synopsis (C-7) | both are in the synopsis and flag tables | debug doc Sections 1.3, 2.1 |
| 6, 7, 8, 11, 14-16 | linker choice, bootstrap chain, language level 1c, tier thresholds, bootstrap budgets, placeholders | not CLI matters; unchanged | owning sets |

## 9.2 `vetra inspect`

```text
vetra inspect <file> [--json]       # sniffs the magic and dispatches; read-only, never prints keys or plaintext
```

| Magic or extension | Dispatches to |
| :--- | :--- |
| sealed container (`.vseal`, wrapper stub, `.vsig`, `.vmar` with `SIG`) | `vetra seal inspect` |
| `.vbf` | `vetra vbf inspect` |
| `.vmar`, `.vcnt` | `vetra image dis` header view / `vetra image verify` summary |
| `.vckpt` / checkpoint id | `vetra checkpoint inspect` |
| `.vlib` | payload type, `META` summary, signer if sealed |
| anything else | `ERR_CLI_EXEC_BINARY_INVALID`, exit `2` |

## 9.3 Pending Conventions of This Integration (`R9-CLI-nn`)

| Id | Subject | Detail |
| :--- | :--- | :--- |
| R9-CLI-01 | `vetra vbf` command family | names transcribed from the VBF set; the reference file Section 6 transcribes the VBF proposal; commands named only by this document are marked there |
| R9-CLI-02 | front-door names | `vvm`, `vre` as executables, `vetra run --engine`, `vetra runtime`, `vetra tools`, `vetra image`, `vetra asm`, `vetra vvm\|vre` delegation, template `image` (joint with R6-VVM-01, R6-VRE-02, R6-VRE-08, R6-VDK-02, -07, -20) |
| R9-CLI-03 | checksum tool name | **RESOLVED**: the VVM subcommand `seal` is renamed `rehash` (`vmtool rehash`, `vvm rehash`); `vetra image finalize` maps to it; `vetra seal` is code sealing only |
| R9-CLI-04 | `.vlib` payload vocabulary | `payload: native\|vm\|native+vm`; byte layout stays R6-VVM-04 / R6-VRE-03 |
| R9-CLI-05 | `--no-rematerialize` | refusal flag for cross-platform rebuilds; not in the seal proposal, added here (reference file Section 3.3) |
| R9-CLI-06 | build-system integration | the `$mk_*` DSL additions for seal and VBF stages, fat targets, bundles (makefile doc Section 3.3.10) |
| R9-CLI-07 | non-interactive key providers for CI | `--seal-pin-fd`, headless confirmation rules, runner-side agent import (reference file Section 5) |
| R9-CLI-08 | checkpoint header binding | optional header fields `container_id` and `manifest_sha256` for checkpoints of sealed programs (debug doc Section 5.2; proposed by R7-SEAL-02) |
| R9-CLI-09 | `vetra inspect` | the type-sniffing dispatcher of Section 9.2 |
| R9-CLI-10 | `vetra pkg publish` and `fetch` of sealed artifacts | flags `--sealed-only`, `--require-signed-deps` (makefile doc Section 3.3.12) |
| R9-CLI-11 | profiling of sealed code | `vetra profile` behaviour by debug level (debug doc Section 11.3) |
| R9-CLI-12 | `--json` shapes | seal, keys and VBF command records and the `seal` object of run records (reference file Section 8.3, debug doc Section 11.7) |
| R9-CLI-13 | `vetra vc` command family | names, subcommands and flags transcribed from [`../platform/seal/22-vc-cli-commands.md`](../platform/seal/22-vc-cli-commands.md) (reference file Section 4.3); owner id R10-DCV-13 |
| R9-CLI-14 | exit statuses of `vetra vc` and `vetra dcvbf` for signature, trust and revocation class errors | **RESOLVED**: `65` (the launcher-rejection status of Section 1.2.2, as for `seal verify`), because `8` is the registry and network class; recorded as conflict 6 of the reference file Section 10.2; no new status |
| R9-CLI-15 | `vetra dcvbf` command family and `vetrac emit-dcvbf` | transcribed from [`../platform/dcvbf/13-cli-commands.md`](../platform/dcvbf/13-cli-commands.md) (reference file Section 4.4); extension `.dcvbf` is R10-DCV-07 |
| R9-CLI-16 | `vetra seal rewrap --recovery`, `vetra dcvbf rewrap` and `approve` | recovery-wrap record edits; approval file format is R10-DCV-04 |
| R9-CLI-17 | formatter version identity of `vetra fmt` | `--print-ident`, `--ident=<fmt_ident>`, JSON key `fmt_ident` (Section 3.3); owner id R10-DCV-02 |

All other conventions used in Sections 7 and 8 keep the ids of their owners (`R6-VVM-nn`, `R6-VRE-nn`, `R6-VDK-nn`, `R7-SEAL-nn`, `R8-VBF-nn`, `R10-DCV-nn`).

> **PENDING (vpi facade commands)**: `vetra pkg facades`, the `--to-vpi` rewrite and the `src/vpi.vtra` library template are proposals of [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10.10; the owner has not fixed their spelling. `vetra check --verify-scaffolding` and `vetra lint` report the `ERR_PKG_VPI_*` / `WARN_PKG_VPI_*` ids of that section.

## Compiler options for loaders and tests: `--privilege=off`, `--poison`, `--test`

The main compiler (`compl`) accepts three options that are not part of a normal build:

| Option | Meaning |
| :--- | :--- |
| `--privilege=off` (alias `--no-privilege-check`) | **Test and loader mode, not for production images.** The privilege lattice diagnostics (`E11330` call across the lattice, `E11331` system call at ring zero, `E11332` ring-zero recursion) are reported as warnings and the program is compiled as one image (a ring-zero boot function may be called by user code in the same program). The produced image contains the marker string `VETRA-PRIVILEGE-CHECK-OFF` in its data so that a verifier can refuse it for sealed or production use. |
| `--poison` | At every function entry the stack frame is filled with `0xAB` bytes, so that a slot read before it is written fails repeatably. For test runs only. |
| `--test` | Adds a `main` that runs every `$test` block in source order; a failed `assert` exits with 101. |
