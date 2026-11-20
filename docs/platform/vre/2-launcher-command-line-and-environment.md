# VRE LAUNCHER: `vre` / `vetra run`, OPTIONS, EXIT CODES, ENVIRONMENT & PRECEDENCE

- **NOTE**: This file specifies the *runtime-side* launcher of the VRE: the executable that finds a runtime home, selects the library path, applies configuration and policy, hands an image to the VVM and maps the outcome to a process exit status. The user-facing `vetra run` / `vetra exec` contract is owned by [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Section 1 and is **never restated with different values here**; where this file adds behavior it is marked DESIGN or PENDING.
- **NOTE**: The VVM set owns the machine-level launcher view (`vvm`, `vmtool run`); see the file named `../vvm/12-launcher-command-line-and-environment.md` in this folder when present. This file defines the VRE launcher on top of it and does not contradict it: the VRE launcher is the product wrapper around the same entry points.
- Layout this file relies on: [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md).
- Analogue: the `java` launcher (`java [options] -jar app.jar`, `JAVA_TOOL_OPTIONS`, `-XX:` options, `JAVA_HOME`).

---

# 0. COMPILATION ON THE TARGET

**Decision (default).** Where the runtime compiles on the target (`vetra run file.vtra`, `eval`, JIT of cached VBF), it uses the streaming pipeline: source -> VBF/DCVBF -> baseline/optimizing JIT -> executable memory ([compilation-engine](../../engines/compilation-engine.md) section 0). No AST is built or shipped; slim profiles may ship VBF only (no front end) or VBF plus front end. Compilation is async with `--async-compile` [`on`] and `--compile-threads` [cores minus one]; the per-function cache lives in the runtime cache directory, keyed by function hash.


## Table of Contents

0. [COMPILATION ON THE TARGET](#0-compilation-on-the-target)
1. [Launcher Identity](#1-launcher-identity)
2. [Synopsis and Launch Modes](#2-synopsis-and-launch-modes)
3. [Options](#3-options)
4. [Environment Variables](#4-environment-variables)
5. [Exit Codes](#5-exit-codes)
6. [Precedence of Configuration Sources](#6-precedence-of-configuration-sources)
7. [Launch Sequence](#7-launch-sequence)
8. [Signals and Termination](#8-signals-and-termination)
9. [Standard Streams, Arguments and Working Directory](#9-standard-streams-arguments-and-working-directory)
10. [Subcommands of `vre`](#10-subcommands-of-vre)
11. [Output Contract](#11-output-contract)
12. [Degradation and Strict Mode](#12-degradation-and-strict-mode)
13. [Worked Examples](#13-worked-examples)
14. [Pending Conventions and Conflicts](#14-pending-conventions-and-conflicts)
15. [Cross-Links](#15-cross-links)

---

# 1. Launcher Identity

| Name | Where | Meaning |
| :--- | :--- | :--- |
| `vre` | VRE `bin/` | the runtime launcher; runs images and libraries; it has no user-invokable compile step (the only compilation is the internal, atomic materializer for sealed foreign-platform inputs, see [`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md)) |
| `vetra run` | VDK unified CLI | builds if needed, then calls the same launch sequence as `vre` (the CLI document, Section 1.1: "Implicit `vetra build`"); for an already built image it is equivalent to `vre run` |
| `vetra exec` | VDK unified CLI | prebuilt *native* binary only (CLI document Section 1.1); **not** a VVM launch; the VRE does not handle it |
| `vmtool run` / `vmtool exec` | interpreter slice | the implemented developer tool of `vetra/platform/vvm/interpreter` |
| `vvm` | VVM product launcher | named in the VVM set as the PLATFORM-status launcher |

The relation is *one launch sequence, several front doors*: all of them end in the hosting API of the VRE (see [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md)). The spelling `vre` as an executable name and `vetra run --engine=vm` as a selector are both **PENDING CONVENTION (R6-VRE-02)**; the CLI documents define neither `--engine` nor `vre` (the VVM set records the same gap as `R6-VVM-01`).

---

# 2. Synopsis and Launch Modes

```text
vre run   <image.vmar | container.vcnt | --bin NAME | --module PATH> [OPTIONS] [-- APP_ARGS...]
vre info  [--json]
vre verify [--runtime-home DIR] [--rebuild-boot]
vre list-modules [--family F] [--json]
vre check-policy <image.vmar> [--json]
vre config <get|list|path|validate> [KEY]
vre --version | -V
vre --help | -h
```

| Mode | Input | What happens | Java analogue |
| :--- | :--- | :--- | :--- |
| Image mode | `app.vmar` | load, verify, link, initialize, run `entry_fn_id`; exit status of the entry function | `java -jar app.jar` / `java Main` |
| Container mode | a container of images with a manifest (entry module, dependencies) | as image mode with the manifest's module path; container format is **PENDING CONVENTION (R6-VVM-04)** | executable jar with `Class-Path` |
| Module mode | `--module $pkg::main` | resolve the module through the module path and run its `$main` | `java -m module/Main` |
| Package binary mode | `--bin NAME` | resolve the binary of an installed package through `registrar.pkg.yml` data recorded at install time | `java -cp ... Main` via a launcher script |
| Source mode | `.vtra` file | **not provided by the VRE** (needs the compiler); `vetra run` provides it | `java Main.java` source launcher (JDK only) |

`vre run` on a `.vtra` source file is rejected with `ERR_CLI_EXEC_BINARY_INVALID` (not an image) and a note that source launching needs the VDK. The unified `vetra run` handles source files by building first (CLI document Section 1.1).

---

# 3. Options

## 3.1 Options Inherited From the Unified CLI (Same Meaning)

The following flags exist in the CLI documents and keep their meaning when passed to `vre run`; `vre` accepts exactly the *runtime-relevant* subset.

| Flag | Source | Behavior in `vre` |
| :--- | :--- | :--- |
| `-j, --threads <N>` | CLI global flags | sizes the worker pool; `auto` = hardware concurrency; `0`/non-numeric is `ERR_CLI_BAD_FLAG` (via `VETRA_THREADS` as well) |
| `--vmem-tier <0..5\|auto>` | CLI global flags | ceiling of the `$vmem` tier an allocation may start in |
| `--json` / `--sarif` / `--message-format` | CLI global flags | machine-readable diagnostics of the launcher itself (not the program output) |
| `--color <mode>` | CLI global flags | `auto`, `always`, `never`; `NO_COLOR` forces `never` |
| `-q`, `-v`, `-vv` | CLI global flags | verbosity; same as `VETRA_LOG` levels |
| `-C, --cwd <dir>` | CLI global flags | change directory *before* anything is resolved |
| `--offline` | CLI global flags | forbid registry/network access for library resolution |
| `--config <key=value>` | CLI global flags | per-invocation override of one configuration key (repeatable) |
| `-h, --help` / `-V, --version` | CLI global flags | `--version` prints `vre <semver> (<build-id> ) <host-triple>`; exit `0` |
| `--` | CLI global flags | ends flag parsing; the rest is `APP_ARGS` |
| `--profile <name>` | CLI | accepted for source parity; for images it selects only the *runtime policy profile* named in `sandbox-profiles.yml`, since the build profile is fixed in the image (flag `CHECKED_PROFILE`) |
| `--env KEY=VAL`, `--env-file`, `--clear-env`, `--cwd`, `--stdin` | `vetra run` | as in the run CLI (Section 1.2) |
| `--timeout=<dur>`, `--kill-after`, `--time` | `vetra run` | as in the run CLI; `--timeout` expiry exit status `124` |
| `--clones`, `--coexec`, `--ecc`, `--tc-qos`, `--vmem-limit`, `--tier-budget` | `vetra run` | execution-engine flags of the run CLI Section 1.3, passed to the VVM scheduler and memory manager |
| `--ckpt-enable`, `--ckpt-interval`, `--ckpt-ttl`, `--ckpt-quota` | `vetra run` | checkpointing flags, same bounds (`30m..7d`, floor `250ms`) |
| `--strict` | `vetra run` | every degradation of Section 12 becomes a hard error |

A flag given twice is `ERR_CLI_BAD_FLAG` except cumulative `-v` and repeatable list flags; unknown flags are never ignored (CLI document Section 5.1).

## 3.2 Runtime-Only Options (DESIGN)

These have no counterpart in the CLI documents and are therefore **PENDING CONVENTION (R6-VRE-02)** as a group; the names are chosen to avoid colliding with any CLI flag.

| Option | Default | Meaning | Java analogue |
| :--- | :--- | :--- | :--- |
| `--runtime-home <dir>` | discovery (layout file Section 6) | pins the runtime home | `JAVA_HOME` / `--jre` |
| `--module-path <list>` | from `modules.yml` | additional module roots searched before the shipped ones that the program may override (never `$std`, see module file Section 4) | `--module-path`, `-cp` |
| `--add-library <dir>` (repeatable) | none | append a package root holding `.vlib` files | `-cp` entry |
| `--limit <key=value>` (repeatable) | from `limits.yml` | override one limit (`heap`, `stack`, `frames`, `steps`, ...) | `-Xmx`, `-Xss`, `-XX:` |
| `--sandbox <profile>` | `$default` | selects a profile of `sandbox-profiles.yml` | `-Djava.security.manager` (historical) |
| `--grant <capability>` / `--deny <capability>` | none | add or remove one capability for this run, subject to policy ceiling | `--add-opens`, `--add-exports` |
| `--policy <file>` | `conf/policy/capabilities.yml` | alternate capability policy file; cannot exceed the system ceiling unless `policy.allow_override` is true | `-Djava.security.policy` |
| `--mode=ast\|bytecode\|baseline\|tiered` and `--jit=on\|off` | `tiered`, `on` where JIT is built, else `bytecode` | the VVM launcher options (the VVM set owns them: `--mode` selects the `EvalMode` maximum tier, `ast` is the historical name of tier zero (the VBF interpreter; no tree is built), `bytecode` equals Java `-Xint`; `--jit=off` disables Tier 2 and Tier 3); `vre` accepts them unchanged | `-Xint`, `-XX:TieredStopAtLevel` |
| `--no-boot-image` | off | ignore `lib/boot/boot.vimg` (debugging of the boot set) | `-Xshare:off` |
| `--verify <always\|cached\|off>` | `cached` | verifier mode; `off` is **refused** unless policy `verify.allow_off` is true and the image is signed or locally built | `-Xverify:all` (historical) |
| `--log <spec>` | `logging.yml` | log filter, same grammar as `VETRA_LOG` | `-Xlog:` |
| `--crash-dir <dir>` | `state.crash_dir` | where crash dumps are written | `-XX:ErrorFile` |
| `--print-config` | off | print effective merged configuration with the layer each key came from, then exit `0` | `-XX:+PrintFlagsFinal` |
| `--dry-run` | off | resolve, verify and link, but do not run the entry function | `java --dry-run` (JDK 9+ style check) |

**Not provided (with reason)**: JVM-style heap-generation flags (`-Xmn`, `-XX:NewRatio`), GC selection (`-XX:+UseG1GC`) and Python `-X` implementation flags. The CLI document already records the same decision ("N-A: no VM heap/GIL; use `--vmem-tier` and `$worker_pool` sizing", Section 1.1.1). Memory is bounded with `--vmem-limit`, `--tier-budget` and the `limits.yml` keys instead.

---

## 3.3 Relation to the VVM Launcher Options and Variables

The VVM set defines the machine-level launcher (`vvm`, file `../vvm/12-launcher-command-line-and-environment.md`) with options that already exist in the implemented `vmtool` (`--arena-mb`, `--stack-mb`, `--max-frames`, `--max-steps`, `--caps`, `--argv0`, `--counters`, `--diag`, `--trace`) and design options (`--mode`, `--jit`, `--osr`, `--tierup`, `--code-cache-mb`, `--jit-workers`, `--jit-harden`, `--cap KIND:ACTION:SCOPE`, `--allow-foreign`, `--require-signed`). `vre run` **accepts every one of these unchanged** (so a command line written for `vvm` works) and maps them to the configuration keys of [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md); the VRE-only options of Section 3.2 are additions, not replacements.

| VVM option | VRE configuration key | Note |
| :--- | :--- | :--- |
| `--arena-mb N` | `limits.arena` | same as `--limit arena=<N>M` |
| `--stack-mb N` | `limits.stack` | |
| `--max-frames N` | `limits.frames` | |
| `--max-steps N` | `limits.steps` | trap `fuel` |
| `--mode`, `--jit`, `--osr`, `--tierup` | `engine.mode`, `engine.jit`, `engine.osr`, `engine.tier_thresholds` | |
| `--code-cache-mb N` | `limits.jit_cache` | default `128` MiB as in the VVM set |
| `--caps LIST`, `--cap KIND:ACTION:SCOPE` | frozen capability set (`--grant`/`--deny` are the VRE spelling) | restrict-only above the ceiling; the VVM implemented class names `none all fs mem exit` are a subset of the classes policy files use |
| `--allow-foreign` | `modules.allow_foreign` and sandbox `allow_foreign` | needs policy |
| `--require-signed` | `verify.require_signed` | needs the signature convention `R6-VVM-06` |
| `--counters`, `--diag`, `--trace` | `diag.counters`, `diag.trace` | |
| `VVM_OPTS`, `VVM_CAPS`, `VVM_ARENA_MB`, `VVM_STACK_MB`, `VVM_MAX_FRAMES`, `VVM_TIERUP`, `VVM_CODE_CACHE_MB`, `VVM_MODULE_PATH`, `VVM_HOME` | `VETRA_RUNTIME_OPTIONS`, `VETRA_LIMITS`, `VETRA_MODULE_PATH`, `VETRA_RUNTIME_HOME` | the `VVM_*` names are honored by `vre` when set and the `VETRA_*` equivalent is not (proposed by the VVM set as `R6-VVM-02`); an explicit `VETRA_*` variable wins |

Where the VVM set reserves native ids "VVM core `0..255`, VRE `256..`" (`R6-VVM-07`), the VRE native table of this set takes ids from `256`, and the host-function ranges of the hosting API (embedding file Section 7.5) are allocated by the host above the VRE range.

## 3.4 Sealing Options (design, PENDING CONVENTION R7-SEAL-02)

When code sealing is installed, `vre run` accepts the consumer options of [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 3: `--seal=<off|internal,share,cross>` (default `off`), `--seal-trust`, `--seal-revocation`, `--seal-verify-order`, `--seal-cache`, `--seal-grant`, `--seal-wait`, plus `vre` subcommands that map to `vetra seal verify|inspect|materialize|cache`. `--require-signed` stays and equals `--seal=internal` for images. There is still no option to skip verification. Scopes are fixed at launch (the policy freeze rule); the policy file `conf/policy/seal.yml` sets a floor users cannot lower and a ceiling flags cannot exceed. With every scope off the launch sequence below is unchanged.

---

# 4. Environment Variables

## 4.1 Variables Defined by the CLI Documents (Honored by `vre`)

| Variable | Meaning here |
| :--- | :--- |
| `VETRA_HOME` | toolchain root; the launcher consults `$VETRA_HOME/runtimes/current` (layout file Section 6, rank 4) and `$VETRA_HOME/config.yml` as the user config layer |
| `VETRA_CACHE_DIR` | overrides the verified-module and profile caches |
| `VETRA_PROFILE`, `VETRA_TARGET`, `VETRA_THREADS`, `VETRA_COLOR`, `NO_COLOR`, `CLICOLOR_FORCE`, `VETRA_OFFLINE`, `VETRA_LOG`, `VETRA_BACKTRACE`, `VETRA_WORKSPACE` | exactly as the CLI normative table (`GAP-CLI-01`), where relevant at run time |
| `VETRA_CKPT_ENABLE`, `VETRA_CKPT_TTL`, `VETRA_CLONES`, `VETRA_COEXEC` | exactly as the run CLI Section 1.4 |
| `VETRA_REGISTRY_TOKEN`, `VETRA_REGISTRY_TOKEN_<NAME>` | used only by `vre-pkg`; never echoed, never logged |
| `HTTPS_PROXY` | default of `net.http_proxy` |

## 4.2 Variables Defined by the VRE (PENDING CONVENTION R6-VRE-02)

| Variable | Equivalent | Notes |
| :--- | :--- | :--- |
| `VETRA_RUNTIME_HOME` | `--runtime-home` | layout file Section 6 (**R6-VRE-01**) |
| `VETRA_MODULE_PATH` | `--module-path` | list separated by `:` (Unix, macOS) or `;` (Windows) |
| `VETRA_LIMITS` | `--limit` (repeatable) | comma-separated `key=value` pairs, for example `heap=512M,frames=1000000` |
| `VETRA_SANDBOX` | `--sandbox` | profile name |
| `VETRA_MODE` | `--mode` | `ast`, `bytecode`, `baseline`, `tiered` (the VVM `EvalMode` names) |
| `VETRA_CRASH_DIR` | `--crash-dir` | directory |
| `VETRA_RUNTIME_OPTIONS` | any runtime-only option | prepended before the command line, like `JAVA_TOOL_OPTIONS`; ignored inside a sandboxed build script unless allow-listed (same rule as `VETRAC_FLAGS`, CLI document Section 5.1) |

## 4.3 Variables the Launcher Sets for the Program

| Variable | Value | Purpose |
| :--- | :--- | :--- |
| `VETRA_RUNTIME_VERSION` | `VRE_VERSION` from `release` | lets the program print its runtime |
| `VETRA_RUNTIME_HOME` | the resolved home | lets child `vre` processes inherit the same home |
| `VETRA_PROGRAM` | the image path | diagnostics |
| `VETRA_RUN_ID` | a per-launch id | correlation of logs, crash dumps and checkpoints |

`--clear-env` removes everything except the variables of the `VETRA_*` runtime family and the explicit `--env`/`--env-file` entries (run CLI Section 1.2).

---

# 5. Exit Codes

The launcher uses the **unified exit-code table** of [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 1.2 for everything the CLI already classifies, and the VVM statuses for the machine-level outcomes of an image.

| Code | Class | Source |
| :-: | :--- | :--- |
| `0` | success: entry function returned `0`, or void | CLI `0`; VVM Section 6.3 |
| `1..255` low bits | the program's own status: the low 8 bits of the entry function's result | VVM architecture Section 6.3 |
| `1` | compile/semantic error class; for the VRE: a trap of the machine after which the status is `1` with the message `vetra: runtime trap (<reason>)` | CLI `1`; VVM Section 6.3 |
| `2` | argument or flag error (`ERR_CLI_BAD_FLAG`) | CLI `2` |
| `3` | missing manifest/build file; the launcher uses it for a missing `--bin` package manifest | CLI `3` |
| `4` | test/assertion failure raised by a program run under `vetra test`; never produced by `vre run` itself | CLI `4` |
| `5` | `$vmem` / ECC / `PWR_FAIL` runtime trap (`E8310`-`E8317` family) | CLI `5` |
| `6` | checkpoint decrypt, TTL expired or integrity failure on resume | CLI `6` |
| `8` | registry/network/signature failure while resolving library roots with `vre-pkg` | CLI `8` |
| `65` | verifier rejection of the image | implemented tool, VVM Section 6.3 |
| `66` | unreadable image file | implemented tool |
| `67` | image failed to load (structure) | implemented tool |
| `124` | `--timeout` expired (same as GNU `timeout`) | run CLI Section 1.2 |
| `128 + signo` | termination by a POSIX signal; `130` for `SIGINT` | CLI Section 1.2, 5.3 |
| `134` | `$panic` under `-C panic=abort` | run CLI Section 1.6 |

Notes:

1. The CLI reserves `64`-`78` as BSD `sysexits.h` parity "for embedders; never emitted by `vetra` itself". The implemented tool emits `65`, `66`, `67` for verifier and loader outcomes, which lie in the reserved range. Both statements stand; this set records the overlap as **PENDING CONVENTION (R6-VRE-02)**: the VRE launcher follows the implemented values (because they are the observable ones) and `vetra run` follows the CLI table. The VVM set records the related trap-status difference as `R6-VVM-09` (CLI `5` for `$vmem`/ECC trap versus `1` for a machine trap).
2. A program exit status that collides with a launcher code (for example a program returning `2`) is indistinguishable by status alone. `--json` output (Section 11) carries `"exit_origin": "program" | "launcher" | "signal"` for tools that need to tell them apart.
3. If several launcher failures apply, the numerically smallest class wins, except signal exits and `5`/`6` traps which always win (CLI rule).

## 5.1 Mapping of Launcher Failures to Registry Codes

No new codes are introduced. Existing entries are reused:

| Situation | Registry entry | Exit |
| :--- | :--- | :-: |
| unknown or duplicated flag | `ERR_CLI_BAD_FLAG` | `2` |
| explicit `--runtime-home` is not a VRE | `ERR_CLI_BAD_FLAG` | `2` |
| file is not an image / is source | `ERR_CLI_EXEC_BINARY_INVALID` | `2` |
| several `--bin` candidates | `ERR_CLI_RUN_TARGET_AMBIGUOUS` | `2` |
| `--cwd` does not exist | `ERR_CLI_CWD_INVALID` | `2` |
| module not found while linking | `ERR_MOD_001` | `1` (machine load failure class `67` in image mode) |
| device absent with `--strict` | `ERR_CLI_STRICT_DEVICE_ABSENT` | `1` |
| checkpoint zone absent with `--strict` | `ERR_CLI_STRICT_CKPT_ZONE_ABSENT` | `5` |
| ECC unavailable with `--strict` | `ERR_CLI_STRICT_ECC_UNAVAILABLE` | `5` |
| offline resolution cache miss | `ERR_CLI_OFFLINE_CACHE_MISS` | `8` |
| registry signature mismatch | `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` | `8` |
| session limit hit during embedded evaluation | `ERR_INTERP_MEMORY_LIMIT`, `ERR_INTERP_TIMEOUT`, `ERR_INTERP_STACK_DEPTH` | session API only |
| capability not granted | `ERR_INTERP_SANDBOX_VIOLATION` | trap, status `1` |

---

# 6. Precedence of Configuration Sources

The unified CLI defines two precedence chains and the launcher **reuses both unchanged**, adding only runtime layers at the bottom.

## 6.1 Flag Resolution (from the CLI document Section 5.1)

| Rank | Source |
| :-: | :--- |
| 1 | explicit command-line flag |
| 2 | `__mk_*__` Phase-0 dunder of the active `*.vtramk` (only for `vetra make`/`build`; never applies to `vre`) |
| 3 | `VETRA_*` / `VETRAC_FLAGS` environment variables |
| 4 | `$profiles` entry in `registrar.pkg.yml` (only when launched through a package) |
| 5 | built-in default |

## 6.2 Configuration Layers (from the CLI document Section 6.2, extended)

Lowest to highest priority; later wins; scalars and lists replace, maps merge key-wise, a `+key` entry appends to a list:

| Layer | File | Writable by | Notes |
| :-: | :--- | :--- | :--- |
| 0 | built-in defaults compiled into `libvvm` and the launcher | nobody | the table of defaults in [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) |
| 1 | system: `<runtime-home>/conf/*.yml` | administrator | replaced by upgrades only if unmodified |
| 2 | user: `$VETRA_HOME/config.yml` | the user | the CLI user layer |
| 3 | project: `<workspace>/.vetra/config.yml` | the project | only honored when launched through a workspace (`--workspace`, package mode) |
| 4 | `registrar.pkg.yml` `$profiles` | the project | package mode only |
| 5 | `VETRA_*` environment, including `VETRA_RUNTIME_OPTIONS` | the caller | |
| 6 | explicit flags and `--config key=value` | the caller | |

**Policy ceiling (DESIGN)**: security-relevant keys (everything under `policy.*`, `sandbox.*`, `natives.*`, `verify.*`) have a *ceiling* in layer 1. Layers 2 to 6 can only *restrict* them (remove a capability, lower a limit, raise strictness) unless the layer-1 key `policy.allow_override` is `true`. Restricting is always allowed; relaxing never silently succeeds, it is reported as a warning (`W_CLI_UNKNOWN_CONFIG`-class diagnostics are for unknown keys; a refused relaxation is logged at `warn` and the layer-1 value is kept; `--strict` turns it into exit `2`).

```text
precedence (highest first)
  flag / --config
  VETRA_* env (VETRA_RUNTIME_OPTIONS first, then individual variables)
  registrar.pkg.yml $profiles
  <workspace>/.vetra/config.yml
  $VETRA_HOME/config.yml
  <runtime-home>/conf/*.yml        <- policy ceiling lives here
  built-in defaults
```

---

# 7. Launch Sequence

```mermaid
flowchart TD
    A[parse arguments] --> B[find runtime home]
    B --> C[read release, check ISA and profile mask]
    C --> D[merge configuration layers]
    D --> E[apply policy ceiling and sandbox profile]
    E --> F[open log sink and crash directory]
    F --> G[map boot image or fall back]
    G --> H[read image: loader]
    H --> I{verify}
    I -- reject --> X65[exit 65]
    I -- ok --> J[link: module path, natives, allow-list]
    J -- unresolved --> X67[exit 67 / ERR_MOD_001]
    J --> K[initialize arena, DATA, entry frame, argc/argv]
    K --> L[run entry function]
    L --> M[map outcome to exit status]
```

| Step | Failure | Result |
| :--- | :--- | :--- |
| 1 parse | unknown flag | `ERR_CLI_BAD_FLAG`, `2` |
| 2 runtime home | none valid | exit `2` with the search list printed |
| 3 release | `ISA_REV` lower than image `isa_rev`, or image profile bits not in `PROFILE_MASK` | image rejected at load: "needs a profile this build does not implement" family (VVM verifier `profile` check), exit `65` |
| 4 config | unreadable or invalid YAML | exit `2`; the file and key are named |
| 5 policy | image not permitted by `capabilities.yml` | exit `1` with `ERR_INTERP_SANDBOX_VIOLATION` naming the capability (checked again at each native call) |
| 6 log | cannot create log sink | continue with `stderr` logging; `--strict`: exit `2` |
| 7 boot image | stale or missing | fallback to per-module loading; note at `info` |
| 8 loader | structure error | exit `67` (`66` when the file cannot be read) |
| 9 verifier | any of the 13 ordered checks fails | exit `65` with the first failure message |
| 10 linker | unresolved module, native descriptor disagreement | exit `67`; message names the module and the searched roots |
| 11 initializer | arena reservation fails | exit `5` (`$vmem` class) |
| 12 run | trap, exit, signal | Section 5 |

**Sealed input (design)**: when a scope is on, step 8 (loader) is preceded by the seal checks V1 to V8 (framing, suite, signature, trust, revocation, rollback), and for a container built for another OS or CPU the launcher hands the container to the seal agent, which runs the **atomic rematerialization transaction** (decrypt, verify, VBF verify, lower, assemble, link, manifest check, commit) and returns a descriptor of the committed local artifact; the launcher executes that descriptor and never reopens a path ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md)). Failures map to `SealError` (`E7640..E7659`) and exit status `65` (image rejected) or `1` (build-time and lock failures), see [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 9.

The launcher does **one** thing the VVM does not do: it computes the *effective module search list* once (module file Section 3) and passes it to the linker as an immutable value, so that resolution during a run cannot change because the environment changed after start.

---

# 8. Signals and Termination

Behavior is the run CLI Section 1.6 applied to `vre`:

1. `SIGINT`/`SIGTERM` to `vre` become an `$intr` event delivered to the program; the program may handle it through `$std::interrupts`. A second `SIGINT` within `2s` escalates to `SIGKILL` of the VM instance.
2. `--timeout` sends `SIGTERM` then `SIGKILL` after `--kill-after` (default `5s`), exit `124`.
3. A fatal `$vmem`/ECC/`PWR_FAIL` trap exits `5`; with `--ckpt-enable` the launcher prints `checkpoint retained: <CKPT_ID> (ttl <dur>)`.
4. On a clean exit the checkpoint slot is deleted and trimmed immediately.
5. Before exiting after a fatal trap or signal the crash-dump writer runs (see [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) Section 8) unless `crash.enabled` is `false`.

On Windows `Ctrl-C` and `Ctrl-Break` map to the same `$intr` events; the `128+signo` convention is kept as a *reported* status (`130`) so that scripts behave identically across platforms (PENDING detail, folded into **R6-VRE-02**).

---

# 9. Standard Streams, Arguments and Working Directory

| Aspect | Rule |
| :--- | :--- |
| `argv` | the image receives `(argc, argv)` in its entry registers when the entry takes them (VVM Section 6.1 `initialized`); `argv[0]` is the image path as given |
| `APP_ARGS` | everything after a lone `--`, verbatim, empty strings and dash-prefixed tokens preserved |
| stdout/stderr | the launcher writes only to `stderr` (diagnostics, `--time`), never to `stdout`, so program output is byte-exact (the `stdout`/`stderr` contract of the CLI document Section 5.2) |
| stdin | `--stdin=<inherit|null|file:PATH>` |
| encoding | UTF-8 at the boundary; `$std::strings` rules for invalid sequences apply inside the program |
| working directory | the process directory, or `--cwd`; module resolution never depends on it except for explicit relative paths of `--add-library` / `--module-path` (resolved against the directory at launch, once) |
| environment | inherited unless `--clear-env` |

---

# 10. Subcommands of `vre`

| Subcommand | Purpose | Exit |
| :--- | :--- | :--- |
| `vre run` | run an image (Section 2) | per Section 5 |
| `vre info` | prints release facts, ISA revision, profile mask, effective limits, effective sandbox profile, module search list, boot image state; `--json` prints the same as one JSON object | `0` |
| `vre verify` | checks `release.sums`, boot image digest and every `.vlib` digest; `--rebuild-boot` regenerates the boot image | `0`, `65` on a bad `.vlib` image, `2` on bad arguments |
| `vre list-modules` | lists shipped modules with family, layer, loading mode, native flag (the table of the shipped-library file); `--family` filters | `0` |
| `vre check-policy` | dry-run: reports which capabilities an image requests (from its native constants) and whether policy grants them | `0` if all granted, `1` otherwise |
| `vre config` | `get`/`list`/`path`/`validate` over the merged configuration, with the source layer of each key | `0`, `2` |
| `vre pkg` (optional binary `vre-pkg`) | fetch declared library roots into the runtime package root; subset of `vetra pkg sync` with `--locked` always on | `0`, `8` |

`vre` has **no** `build`, `check`, `fmt`, `lint`, `doc`, `debug`, `profile`, `bench`, `fuzz`, `publish`; a user typing one gets `ERR_CLI_BAD_FLAG` with the text "authoring command: install the VDK". `vre <external>` falls back to an executable `vre-<external>` on `PATH`, but the built-in names above always win (the CLI external-subcommand rule).

**See also (VBF)**: a further subcommand, `vre rematerialize` (rebuild a local binary from the portable VBF payload of a sealed container, with `--target`, `--policy`, `--cache`, `--dry-run`), is proposed in [`../vbf/19-tooling-and-cli-commands.md`](../vbf/19-tooling-and-cli-commands.md) Section 8 and follows the procedure of [`../vbf/15-cross-platform-recompilation-procedure.md`](../vbf/15-cross-platform-recompilation-procedure.md) (96-byte header and section table, VLZ decode under the ratio cap 1024, `IMPI` resolution by `core_hash` against the module store, then verify and lower); it is not part of the table above until accepted.

**See also (DCVBF, PENDING CONVENTION R6-VRE-18)**: a DCVBF module ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md)) is read by `vre run`, `vre verify` and `vre rematerialize` exactly like a VBF module: the required feature bit 12 `DCV` is accepted, and the recovery sections are never needed to run or to rematerialize (the loader skips them; they are neither decrypted nor parsed). The launcher itself **never back-converts** a module to source: only `vetra dcvbf decompile` in the VDK does, with a Vetra Certificate holding the `source-recovery` scope ([`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md), [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md), [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md)); no `vre` option requests recovery. The policy keys are in [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) Section 4.7.

---

# 11. Output Contract

| Stream | Content |
| :--- | :--- |
| `stdout` | program output only (for `vre run`); the subcommand result for `info`, `list-modules`, `config`, `check-policy` |
| `stderr` | launcher diagnostics, logs below the program's own, `--time` report |
| `--json` | one JSON object per diagnostic on `stderr` (JSON Lines) in the schema of the CLI document Section 6.3; the fields `code`, `severity`, `message`, `file`, plus `exit_origin` for the final record |
| `--sarif` | not applicable to a run; accepted only by `vre check-policy` |

`vre info --json` fields (all keys stable, additions only):

| Key | Type | Meaning |
| :--- | :--- | :--- |
| `version` | string | `VRE_VERSION` |
| `build_id` | string | `BUILD_ID` |
| `isa_rev` | u16 | highest accepted image revision |
| `profile_mask` | u16 | built-in profiles |
| `host_triple` | string | native library triple |
| `profile` | string | distribution profile |
| `families` | array of string | shipped families |
| `module_path` | array of string | effective search list |
| `limits` | object | effective limits |
| `sandbox` | string | active sandbox profile |
| `config_layers` | array of string | layers that contributed |
| `boot_image` | string | `mapped`, `stale`, `absent`, `disabled` |

---

# 12. Degradation and Strict Mode

The degradation table of the run CLI (Section 1.5) applies unchanged. VRE additions:

| Request | Host condition | Default behavior | With `--strict` |
| :--- | :--- | :--- | :--- |
| `--mode=tiered` | JIT tiers not built in (the implemented engine is Tier 1 only) | runs at Tier 1; note at `info` | exit `2` |
| `--mode=baseline` | W^X refused by the OS | Tier 1 | exit `5` |
| boot image | stale/absent | per-module loading | exit `2` |
| `native` module | native library missing, bytecode fallback defined | fallback | exit `1` (`ERR_MOD_001`) |
| `native` module | native library missing, no fallback | link failure `ERR_MOD_001`, `67` | same |
| `--verify off` | not permitted | refused, `verify cached` used, warning | exit `2` |
| policy relaxation by a lower layer | refused | warning, ceiling kept | exit `2` |
| `release.sums` mismatch | altered tree | warning | exit `5` (integrity class) |

---

# 13. Worked Examples

```text
# run an image with a bounded footprint, JSON diagnostics, and a 30 s wall limit
vre run app.vmar --limit heap=512M --limit frames=500000 --timeout=30s --json -- --input data.csv

# the same program with a stricter sandbox and no network
vre run app.vmar --sandbox '$strict' --deny net -- --input data.csv

# production: pin the runtime, read-only tree, state outside of it
VETRA_RUNTIME_HOME=/opt/vetra/vre/1.0.0 VETRA_CACHE_DIR=/var/cache/vetra vre run service.vmar --ckpt-enable --ckpt-interval=30s

# what would be used?
vre info --json
vre run app.vmar --print-config
vre check-policy app.vmar
```

A pure Vetra wrapper that classifies an exit status the way the table above does:

```vetra
$enum: ExitOrigin : u8 { Program = 0, Launcher = 1, Signal = 2 }

$fn:"classify_exit"(status: i32, program_returned: bool) -> ExitOrigin {
    $if (program_returned) { $ret ExitOrigin::Program; }
    $if (status >= 128) { $ret ExitOrigin::Signal; }
    $ret ExitOrigin::Launcher;
}

$test: "exit_classification" {
    assert_eq(classify_exit(130, false), ExitOrigin::Signal);
    assert_eq(classify_exit(65, false), ExitOrigin::Launcher);
    assert_eq(classify_exit(3, true), ExitOrigin::Program);
}
```

---

# 14. Pending Conventions and Conflicts

| Id | Topic | Detail |
| :-- | :--- | :--- |
| R6-VRE-02 | launcher spelling and runtime-only flags/variables | `vre` executable, Section 3.2 options, Section 4.2 variables, status overlap `65`-`67` with the CLI reserved `64`-`78` range, Windows status mapping |
| R6-VRE-01 | `VETRA_RUNTIME_HOME` | layout file Section 6 |
| R6-VVM-01 / R6-VVM-09 | engine-selection flag; trap status `1` versus `5` | recorded in the VVM set; this file follows both rows in Section 5 |

Cross-document conflicts recorded here:

| # | Conflict | Resolution used |
| :-: | :--- | :--- |
| 1 | CLI reserves `64`-`78` and says `vetra` never emits them; the implemented tool emits `65`, `66`, `67` | both kept; scoped per front door (Section 5 note 1) |
| 2 | CLI `vetra exec` takes a prebuilt native binary only; `vmtool exec` compiles and runs source | `vre run` takes images only; neither CLI nor VRE changed |
| 3 | `--engine=vm` appears in plans, not in `docs/cli` | not used; image mode is selected by the input type |

**Resolved (VRE and sealing boundary):** `vre` has no user-invokable compile step, and the table above is read that way. Rematerialization needs a lowering back end, assembler and linker. They are packaged as an **internal materializer component** that runs only inside the seal agent's protected worker, has no flags and cannot be invoked by users; `vre` itself still compiles nothing (packaging of the component: **PENDING CONVENTION R7-SEAL-08**).

---

# 15. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md)
