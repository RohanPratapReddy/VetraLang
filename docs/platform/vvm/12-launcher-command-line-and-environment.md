# VVM LAUNCHER: COMMAND-LINE OPTIONS & ENVIRONMENT VARIABLES

- **NOTE**: This file defines the process-level entry of the VVM: the launcher (the analogue of the `java` command), its subcommands, options, environment variables, argument passing, exit status and configuration order. The **implemented** launcher is the tool `vmtool` of `vetra/platform/vvm/interpreter` (see `spec/machine.md`); the **platform** name `vvm` is the product-level launcher defined here as a superset. The `vetra` CLI family ([`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md), [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)) is the VDK-side driver and defines the shared global flags and `VETRA_*` variables that the VVM respects.
- **NOTE (execution mode flag, added)**: `--exec-mode=interpret|tiered|native|auto`, `--native-cache`, `--native-build`, `--exec-policy`, `--exec-fallback` and the variables `VVM_EXEC_MODE` and `VVM_EXEC_POLICY` are defined in [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Section 3 (PLATFORM, not yet implemented in the launcher).
- **NOTE (execution mode flag, status)**: **IMPLEMENTED** in `vetra/platform/vvm/launcher/options.vtra` (`--exec-mode`, `--native-cache`, `--native-build`, `--exec-policy`, `--exec-fallback`; environment `VVM_EXEC_MODE` and `VVM_EXEC_POLICY` for trusted launchers; `--mode=bytecode` and `--mode=tiered` still work and map in the driver) and in `launcher/vbfx.sh` (resolve once, run `interpret` or `tiered` in the driver, `native` by the cached ahead of time ELF with the documented fallback and refusals). The thresholds are `launcher/exec_policy.tbl`.
- **NOTE (status marks)**: **IMPLEMENTED** = option exists in `vmtool`; **DESIGN** = defined in the engine or CLI documents but not built; **PLATFORM** = defined here for the first time. The launcher name `vvm` and its option set are **PENDING CONVENTION (R6-VVM-01)**; the `VVM_*` environment variables are **PENDING CONVENTION (R6-VVM-02)**; the exit-status mapping is **PENDING CONVENTION (R6-VVM-09)**.
- **NOTE (alignment)**: `vetra run` and `vetra exec` are defined for source-building and native-binary execution and do not select the VM engine; the plan's `--engine=vm` is not defined in `docs/cli`. The `vvm` launcher therefore does not depend on it.
- **NOTE (error codes)**: launcher diagnostics reuse `CliToolError` (`ERR_CLI_*`, band `E9230..E9269`); none is invented.

# 0. VBF-BASED TIERS (ASYNC, LAZY)

**Decision (default).** The VVM executes VBF function records: tier zero is the VBF interpreter (`vbf_exec`), tier one the baseline JIT (`jit_baseline`), tier two the optimizing JIT (`jit_opt`); loader maps the function index and decodes/verifies functions lazily on first call; the verifier runs per function (async task keyed by function hash) and a function is executable only after its verify task completes. Tiers, OSR, deopt and thresholds: [interpreter-engine](../../engines/interpreter-engine.md) section 0; executor and code cache: [execution-engine](../../engines/execution-engine.md) section 0. Launcher flags `--jit` and `--tierup` are unchanged in meaning and defaults but now act on VBF; add-only flags: `--jit-tier={zero,one,two,auto}` [`auto`], `--async-compile` [`on`], `--compile-threads` [cores minus one], `--eager-load` [`off`]. The whole run (load, verify, compile, tier-up, tasks) is async on the VVM scheduler.


## 0.1 Execution flow and JIT flags

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

Launcher flags that wire the flow: `--jit=on|off` (default on), `--tierup=T1:T2` (default `1000:10000`: optimizing tier at T1 calls, OSR at T2 back edges; baseline is fixed at 10 calls), `--jit-tier={zero,one,two,auto}` (default `auto`), `--async-compile=on|off` (default `on`), `--compile-threads N` (default cores minus one; 0 in the options record means "default"), `--osr=on|off`. Parsed into `VvmOpts` (`vetra/platform/vvm/launcher/options.vtra`: `jit`, `osr`, `tierup_first`, `tierup_second`, `async_compile`, `compile_threads`, `jit_tier`); the executor turns heat into a tier with `exec_tier_select`. The interpreter tool `vmtool run|exec` accepts the same names (`--jit-stats` prints the table). `--max-steps` and `--trace` keep tier zero.

## Table of Contents

0. [VBF-BASED TIERS (ASYNC, LAZY)](#0-vbf-based-tiers-async-lazy)
1. [Synopsis and Subcommands](#1-synopsis-and-subcommands)
2. [Image Selection and Argument Passing](#2-image-selection-and-argument-passing)
3. [Execution Options](#3-execution-options)
4. [Memory and Limit Options](#4-memory-and-limit-options)
5. [Tiering and JIT Options](#5-tiering-and-jit-options)
6. [Capability and Security Options](#6-capability-and-security-options)
7. [Diagnostic, Trace and Debug Options](#7-diagnostic-trace-and-debug-options)
8. [Runtime-Environment Options (`$vmem`, Checkpoint, Co-Execution)](#8-runtime-environment-options-vmem-checkpoint-co-execution)
9. [Tool Subcommands (Verify, Disassemble, Canonicalize, Rehash, Digest, Fuzz)](#9-tool-subcommands-verify-disassemble-canonicalize-rehash-digest-fuzz)
10. [Environment Variables](#10-environment-variables)
11. [Option Resolution Order and Configuration Files](#11-option-resolution-order-and-configuration-files)
12. [Exit Status](#12-exit-status)
13. [Signals and Termination](#13-signals-and-termination)
14. [Java Launcher Comparison](#14-java-launcher-comparison)
15. [Worked Examples](#15-worked-examples)
16. [Cross-Links](#16-cross-links)

---

# 1. Synopsis and Subcommands

```text
vvm run     [OPTIONS] image.vmar [-- APP_ARGS...]
vvm verify  [--caps LIST] image.vmar
vvm dis     image.vmar
vvm debug   [OPTIONS] image.vmar [-- APP_ARGS...]
vvm canon   in.vmar out.vmar
vvm rehash    in.vmar out.vmar
vvm sha256  FILE
vvm crc32c  FILE
vvm fuzz    image.vmar SEED COUNT [STEPS]
vvm version
```

| Subcommand | Meaning | `vmtool` equivalent | Status |
| :--- | :--- | :--- | :-: |
| `run` | verify, load, run an image | `vmtool run` | IMPLEMENTED |
| `verify` | verify only; prints `ok` or the payload line | `vmtool verify` | IMPLEMENTED |
| `dis` | listing of an image | `vmtool dis` | IMPLEMENTED |
| `debug` | monitor session (see the debugging file) | `vmtool debug` | IMPLEMENTED |
| `canon` | read then write; canonical output | `vmtool canon` | IMPLEMENTED |
| `rehash` | recompute checksums of an edited image | `vmtool rehash` | IMPLEMENTED |
| `sha256`, `crc32c` | digests for known-answer tests | same | IMPLEMENTED |
| `fuzz` | mutation fuzzing of the verifier | `vmtool fuzz` | IMPLEMENTED |
| `version` | print product and ISA revision | none | PLATFORM |

`vmtool` also has `compile` and `exec` (compile from source and run); those belong to the **VDK** (compiler front end) and are not part of the VVM launcher: the VVM never sees source. In the VDK, `vetra run` drives compile plus launcher.

---

# 2. Image Selection and Argument Passing

| Item | Rule |
| :--- | :--- |
| image | a path to a `.vmar` file; an unreadable file is exit status 66 |
| program arguments | everything after a lone `--` is passed to the program without interpretation (empty strings and arguments starting with `-` preserved); `argc`, `argv` are placed in `v0` and `v1` when the entry function takes them |
| `argv[0]` | the container path; `--argv0 NAME` overrides it |
| working directory | `--cwd DIR` (DESIGN) |
| environment of the program | inherited by default; `--env KEY=VAL`, `--env-file PATH`, `--clear-env` (DESIGN, as in `vetra run`) |
| standard input | `--stdin=inherit|null|file:PATH` (DESIGN; the debugger already has `--stdin FILE`) |
| main class analogue | `entry_fn_id` of the image header; there is no `-cp`/`-m` selection of an entry |

Multi-module programs need a module path and a manifest; see R6-VVM-04 in [`2-bytecode-and-vmar-image-format.md`](2-bytecode-and-vmar-image-format.md) Section 12.

---

# 3. Execution Options

| Option | Default | Meaning | Status |
| :--- | :--- | :--- | :-: |
| `--max-steps N` | unlimited | step budget; reaching it traps `fuel` before the instruction runs | IMPLEMENTED |
| `--timeout=DUR` | none | wall-clock limit (`SIGTERM`, then kill after `--kill-after`, default 5 s; exit 124) | DESIGN (from `vetra run`) |
| `--time` | off | print wall, user and system time, peak resident memory, per-tier `$vmem` peaks | DESIGN |
| `--argv0 NAME` | image path | override `argv[0]` | IMPLEMENTED |
| `--poison FN:PC` | off | write `ILLEGAL` after verification (test aid to reach the illegal trap) | IMPLEMENTED |
| `--counters` | off | print per-function invocation and back-edge counters on standard error after the run | IMPLEMENTED |
| `--panic-exits` | off | a `$panic` ends the process instead of being caught at the session boundary | DESIGN |
| `--strict` | off | turn every degradation into a hard error | DESIGN (from `vetra run`) |

---

# 4. Memory and Limit Options

| Option | Default | Meaning | Status |
| :--- | :--- | :--- | :-: |
| `--arena-mb N` | 128 | guest arena size in MiB | IMPLEMENTED |
| `--stack-mb N` | 32 | register stack size in MiB, inside the arena | IMPLEMENTED |
| `--max-frames N` | 1,000,000 | control-stack frame limit; exceeding traps `stack_depth` | IMPLEMENTED |
| `--vmem-limit=SIZE` | none | hard cap of the task's unified `$vmem` footprint across tiers; exceeding raises the allocation error of the task | DESIGN |
| `--tier-budget=T0:T1:T2:T3:T4:T5` | auto | per-tier byte budgets (`0` disables a tier for the task) | DESIGN |
| `--vmem-tier=0..5|auto` | auto | ceiling of the tier an allocation may start in (global flag of the CLI family) | DESIGN |

The debugger uses smaller defaults (arena 32 MiB, stack 8 MiB). A header `arena_hint` is a hint and never overrides `--arena-mb`.

There is no `-Xmx`-style heap flag: Vetra has no managed heap in the Java sense (see [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md)); the CLI family explicitly lists JVM heap flags and GIL toggles as not provided.

---

# 5. Tiering and JIT Options

All DESIGN; no tiers other than Tier 1 are built.

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `--mode=ast|bytecode|baseline|tiered` | `tiered` | maximum tier (`EvalMode`); `ast` is the historical name of tier zero, now the VBF interpreter on single declarations (no tree is built); `bytecode` equals Java `-Xint` |
| `--tier=N` | auto | start tier and `Session::pin_tier` for the entry |
| `--jit=on|off` | on | enable Tier 2 and Tier 3 |
| `--osr=on|off` | on | enable on-stack replacement |
| `--tierup=T1:T2` | `1000:10000` | the `$t1_to_t2` and `$t2_to_t3_osr` thresholds; preset `--tierup=compiler-doc` selects `2:1000:100000` semantics |
| `--deterministic-tiering` | off | tier-up by invocation count only, compile awaited synchronously (tests) |
| `--code-cache-mb N` | 128 | executable code region size |
| `--jit-workers N` | `max(1, cores/4)` | Tier 3 background workers |
| `--jit-cpu-pct N` | 25 | cap of JIT CPU on shared hosts |
| `--jit-harden` | on for untrusted | constant blinding and layout randomization |

---

# 6. Capability and Security Options

| Option | Default | Meaning | Status |
| :--- | :--- | :--- | :-: |
| `--caps LIST` | `all` | capability classes granted: comma list of `none all fs mem exit` | IMPLEMENTED |
| `--cap KIND:ACTION:SCOPE` | none | scoped capability (repeatable), for example `fs:read:/data` | DESIGN |
| `--allow-foreign` | off | allow `$translate` snippets | DESIGN |
| `--require-signed` | off | refuse unsigned images (needs the signature convention R6-VVM-06) | PLATFORM |

There is deliberately no option to skip verification.

`--require-signed` is the VVM-level spelling of the `internal` scope of code sealing for images: a signed image from a trusted signer is required; the sealing options (`--seal=internal|share|cross`, trust file, grant) of the VRE launcher are specified in [`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) (PENDING CONVENTION R7-SEAL-02). The tool subcommand `seal` of Section 9 (recompute checksums) is unrelated to code sealing; see Section 10 of that file for the naming note.

---

# 7. Diagnostic, Trace and Debug Options

| Option | Meaning | Status |
| :--- | :--- | :--- |
| `--diag` | on a trap, add `  trap=<name> fn=<function> pc=<word> op=<MNEMONIC> step=<n>[ line=<n>]` | IMPLEMENTED |
| `--trace` | write one trace line per instruction to descriptor 2 | IMPLEMENTED |
| `--trace-limit N` | bound the trace | IMPLEMENTED |
| `--replay-steps N` | reverse-execution window of the debugger (default 1,000,000) | IMPLEMENTED |
| `--stdin FILE` | debugger: descriptor 0 of the program | IMPLEMENTED |
| `--json`, `--sarif`, `--message-format` | machine-readable diagnostics (CLI family) | DESIGN |
| `-v`, `-vv`, `-q` | verbosity (`VETRA_LOG` levels) | DESIGN |
| `--ttd`, `--record-to`, `--replay`, `--dap` | time travel and protocol server (front-end options) | DESIGN, VDK |

---

# 8. Runtime-Environment Options (`$vmem`, Checkpoint, Co-Execution)

These are the `vetra run` engine flags that the VVM honors when it runs inside the VRE; all DESIGN.

| Option | Default | Meaning |
| :--- | :--- | :--- |
| `--vmem-host-ctrl=singleton` | `singleton` | attach to the host-wide controller (collision guard `E8310`) |
| `--clones=auto|N` | `auto` | clone spawning; `N` in `1..1024` (`ERR_CLI_CLONES_OUT_OF_RANGE`) |
| `--coexec=cpus,gpus,mpus|auto` | `auto` | co-execution devices (`ERR_CLI_COEXEC_UNKNOWN_TOKEN`) |
| `--ecc=off|secded|secded+crc32c|rs-parity` | `secded+crc32c` | bit-flip guarding (`off` only in `$dev`) |
| `--tc-qos=P0:P1:P2` | `60:25:15` | traffic-controller weights; must sum to 100 (`ERR_CLI_TC_QOS_INVALID`) |
| `--ckpt-enable` | off | periodic checkpointing |
| `--ckpt-interval=DUR` | `250ms` | cadence; below the floor is `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` |
| `--ckpt-ttl=30m..7d` | `24h` | fault retention |
| `--ckpt-quota=SIZE` | zone default | quota (`E8317` when exceeded) |
| `--threads=N`, `-j N` | auto | worker count |

Degradation rules (absent GPU, missing checkpoint zone, host RAM without ECC, clone pool smaller than requested) are in the CLI document; `--strict` makes each a hard error.

---

# 9. Tool Subcommands (Verify, Disassemble, Canonicalize, Rehash, Digest, Fuzz)

| Subcommand | Result and status |
| :--- | :--- |
| `verify [--caps LIST] f` | prints `ok` (0) or the payload line (65) |
| `dis f` | listing; the disassembler is the inverse of the `.vasm` assembler |
| `canon in out` | reader then writer; a canonical image comes out byte identical |
| `rehash in out` | recompute checksums of an edited image |
| `sha256 f`, `crc32c f` | digests (known-answer tests) |
| `fuzz f seed count [steps]` | mutation fuzzing of the verifier; accepted mutants run for `steps` (default 2000) with files denied; prints the counters |

The text assembler `.vasm` to `.vmar` (`tools/assemble.sh` in the engine folder) is a development tool and belongs to the VDK.

---

# 10. Environment Variables

## 10.1 Variables defined by the CLI documents and honored by the VVM

| Variable | Equivalent | Meaning |
| :--- | :--- | :--- |
| `VETRA_HOME` | none | toolchain root, default `~/.vetra` (Windows `%LOCALAPPDATA%\Vetra`); holds `bin/`, `cache/`, `registry/`, `config.yml` |
| `VETRA_CACHE_DIR` | none | overrides `$VETRA_HOME/cache` (verification cache, `$translate` cache) |
| `VETRA_THREADS` | `-j` | `auto` or a positive integer |
| `VETRA_LOG` | `-v`, `-vv` | `error`, `warn`, `info`, `debug`, `trace` or a per-module filter |
| `VETRA_BACKTRACE` | none | `0`, `1`, `full`: panic report detail |
| `VETRA_CKPT_ENABLE`, `VETRA_CKPT_TTL` | `--ckpt-enable`, `--ckpt-ttl` | checkpoint defaults |
| `VETRA_CLONES`, `VETRA_COEXEC` | `--clones`, `--coexec` | engine defaults |
| `VETRA_COLOR`, `NO_COLOR`, `CLICOLOR_FORCE` | `--color` | diagnostic colour |
| `VETRA_OFFLINE` | `--offline` | no network access (relevant for module resolution) |

## 10.2 Variables proposed for the VVM (PENDING CONVENTION R6-VVM-02)

| Variable | Equivalent flag | Meaning |
| :--- | :--- | :--- |
| `VVM_OPTS` | extra options | space-separated options prepended before explicit options (analogue of `JAVA_TOOL_OPTIONS`); not honored in untrusted launchers |
| `VVM_CAPS` | `--caps` | default capability list |
| `VVM_ARENA_MB`, `VVM_STACK_MB`, `VVM_MAX_FRAMES` | the matching options | memory limits |
| `VVM_TIERUP` | `--tierup` | thresholds |
| `VVM_CODE_CACHE_MB` | `--code-cache-mb` | code cache size |
| `VVM_MODULE_PATH` | module path | module search path (with R6-VVM-04) |
| `VVM_HOME` | none | VVM installation root when used without the VRE |

Environment variables never relax a restriction chosen by the launcher's embedder: a caller-fixed capability list cannot be widened by `VVM_CAPS`.

---

# 11. Option Resolution Order and Configuration Files

Resolution order (as the CLI family): explicit option, then environment variable, then the package manifest defaults (`registrar.pkg.yml`, VDK side), then the built-in default. A flag given twice is an error (`ERR_CLI_BAD_FLAG`, exit 2) except cumulative verbosity and repeatable list options; unknown options are never silently ignored. An options file `@argfile` (one option per line, `#` comments) is PLATFORM-defined for long command lines (analogue of `java @argfiles`).

Configuration layers follow the CLI family (`config.yml`, key-wise merge, `+key` list append); the VVM reads only the `vvm:` section when present.

---

# 12. Exit Status

| Situation | Status | Source |
| :--- | :--- | :--- |
| normal exit | low 8 bits of the entry's result (void: 0) | implemented |
| trap | 1, `vetra: runtime trap (<message>)` on standard error | implemented |
| verifier rejection | 65 | implemented `vmtool` |
| unreadable image | 66 | implemented `vmtool` |
| cannot load (for example arena allocation) | 67 | implemented `vmtool` |
| option error | 2 (`ERR_CLI_BAD_FLAG`) | CLI family |
| `$vmem`, ECC or power-failure trap | 5 | CLI family (DESIGN) |
| checkpoint failure | 6 | CLI family (DESIGN) |
| timeout | 124 | CLI family (DESIGN) |
| abort on panic | 134 | CLI family (DESIGN) |
| terminated by signal | 128 plus number | CLI family |

The `vmtool` statuses 65 to 67 fall in the `64`-`78` range that the CLI family reserves for embedders (BSD `sysexits` parity), so they do not collide with the `vetra` statuses. Unifying the two tables is R6-VVM-09.

---

# 13. Signals and Termination

| Signal | Behavior |
| :--- | :--- |
| `SIGINT`, `SIGTERM` | delivered to the program as an interrupt event when it handles them; a second `SIGINT` within 2 s escalates to `SIGKILL` (as the supervisor of `vetra run`) |
| `SIGSEGV`, `SIGBUS` caused by guest code | never reach the process: translated to traps or structured errors |
| `SIGPIPE`, `SIGCHLD`, ... | passed through to host handling |
| termination by signal | status 128 plus the signal number |

---

# 14. Java Launcher Comparison

| Concern | `java` | `vvm` |
| :--- | :--- | :--- |
| run an application | `java -cp path Main` / `-jar app.jar` | `vvm run image.vmar` |
| heap size | `-Xmx`, `-Xms` | none (no managed heap); `--arena-mb`, `--vmem-limit` |
| stack size | `-Xss` | `--stack-mb`, `--max-frames` |
| interpreter only | `-Xint` | `--mode=bytecode` |
| JIT thresholds | `-XX:Tier3InvocationThreshold` etc. | `--tierup=T1:T2` |
| print compilation | `-XX:+PrintCompilation` | `-vv` plus tier events (design) |
| verification | `-Xverify:none` (deprecated) | not available |
| assertions | `-ea` | the `$dev` profile of the image build |
| system properties | `-Dkey=value` | `--env KEY=VAL`, `--config key=value` |
| option files | `@argfile` | `@argfile` |
| tool options env | `JAVA_TOOL_OPTIONS` | `VVM_OPTS` |
| version | `java -version` | `vvm version` |

---

# 15. Worked Examples

```text
vvm verify --caps none image.vmar
vvm run --max-steps 100000000 --arena-mb 64 --caps fs,exit image.vmar -- input.txt
vvm run --diag --counters image.vmar
vvm run --ckpt-enable --ckpt-interval=45s --ckpt-ttl=6h --tier-budget=auto:24G:128G:0:16G:2T image.vmar -- --workers 64
vvm debug --stdin input.txt image.vmar
```

Reading the first: the image uses no natives at all if the command prints `ok`. Reading the third: a trap prints `vetra: runtime trap (<reason>)` plus the `trap=...` line, and the counters per function appear on standard error when the run ends.

---

# 16. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`11-debugging-profiling-and-checkpoint-interfaces.md`](11-debugging-profiling-and-checkpoint-interfaces.md) · [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)
