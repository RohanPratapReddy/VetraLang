# VETRA EXECUTION, DEBUGGING, PROFILING & `load_from checkpoint` CLI

- **NOTE**: This specification defines **`vetra run` / `vetra exec`**, **`vetra debug`** (Time-Travel Debugging, DWARF, watchpoints, `$stmac` & `$vmem` inspection, Debug Adapter Protocol), **`vetra profile`**, and **`vetra load_from checkpoint` / `vetra checkpoint`** (Single-Slot Lossless Hypercompressed & AEAD-Encrypted Hot Checkpointing, restore errors `E8314`) — implemented **100% in pure Vetra** (`vetra/cli/src/cmd_execute.vtra`, `cmd_debug.vtra`, `cmd_checkpoint_load.vtra`), aligned with [`execution-engine.md`](../engines/execution-engine.md), [`debug-engine.md`](../engines/debug-engine.md), [`memory-safety.md`](../engines/memory-safety.md), [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md), and [`std-profiler-library.md`](../std/core/std-profiler-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).
- **NOTE (sealed code)**: when a code-protection scope is on ([`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 8; full reference [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md)), `run`, `exec`, `debug`, `profile` and `load_from checkpoint` verify the signature before they compile or execute, debugging needs a grant, checkpoints exclude code pages and hot reload re-verifies; all of it is Section 11. With every scope off (the default) nothing in this document changes. The engine selector `--engine` and the image-launcher statuses `65`–`67` are Section 1.2 and 1.2a.
- **NOTE (execution model)**: The CLI front-end is **Hyper-Async**. Every command resolves to an `ASYNC` operation that returns a `$handle[T]` which the CLI `main` awaits; the process exit status is derived from the awaited result. Only the minimal Vetra-internal/backend gates named in this document are `SYNC-GATE` (checkpoint slot-header atomic commit + strict durability fence, constant-time key/plaintext zeroization on clean exit, capability/ECC trap delivery, hardware debug-register commit). Each command and subcommand below states its **Execution class**.
- **NOTE (error identifiers)**: CLI diagnostics are members of the numeric `$enum` `CliToolError` (`E9230..E9269` + overflow `E1-923000000..`, declared once in [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 6.4) and print as `[E9248] ERR_CLI_CKPT_BAD_TARGET` on `stderr`; the former ordinals `ERR_CLI_nnn` of Section 9 are documented aliases. Runtime faults surfaced *through* the CLI keep their registry codes (`E8310`–`E8317` `$vmem`/ECC/checkpoint, `E8200`-band interrupts, `E9200`-band toolchain). See Section 9.3 (`R2-A6-01`, resolved).

---

# 0. STREAMING, ASYNC AND DEBUG BEHAVIOR

**Decision (default).** `vetra run` and `vetra exec` run `source -> VBF -> JIT -> executor`, fully async ([execution-engine](../engines/execution-engine.md) section 0, [interpreter-engine](../engines/interpreter-engine.md) section 0). `vetra debug` attaches the VBF/DCVBF debugger ([debug-engine](../engines/debug-engine.md) section 0): breakpoints by anchor, `--jit-tier` is forced to `zero` for stepping by default (`--debug-tier={zero,auto}` [`zero`]), async tasks listed and stepped logically, `--debug-stop={task,all}` [`task`]. Add-only flags shared with the other commands: `--async-compile` [`on`], `--compile-threads` [cores minus one], `--jit-tier` [`auto`], `--eager-load` [off], `--dcvbf` [`full` for debug]; see [vetra-cli-architecture-and-commands](vetra-cli-architecture-and-commands.md) section 0. Checkpoints capture the function store index and tier state; restored code is re-installed lazily by hash.


## Table of Contents

0. [STREAMING, ASYNC AND DEBUG BEHAVIOR](#0-streaming-async-and-debug-behavior)
1. [`vetra run` / `vetra exec` — Execution & `$vmem` Runtime CLI](#1-vetra-run--vetra-exec--execution--vmem-runtime-cli)
2. [`vetra debug` — TTD, DWARF, Watchpoints & DAP](#2-vetra-debug--ttd-dwarf-watchpoints--dap)
3. [`vetra profile` — Sampling, Big-O, Heatmaps & Leaks](#3-vetra-profile--sampling-big-o-heatmaps--leaks)
4. [`vetra load_from checkpoint` & `vetra checkpoint` CLI](#4-vetra-load_from-checkpoint--vetra-checkpoint-cli)
5. [Checkpoint Slot, Bundle & Header Format](#5-checkpoint-slot-bundle--header-format)
6. [Pure-Vetra Implementation (`cmd_execute.vtra`, `cmd_debug.vtra`, `cmd_checkpoint_load.vtra`)](#6-pure-vetra-implementation)
7. [Output Contracts, `--json` Schemas & Exit Codes](#7-output-contracts---json-schemas--exit-codes)
8. [Cross-Language Parity & Migration Tables](#8-cross-language-parity--migration-tables)
9. [Error Codes (`CliToolError`), Registry Mapping & Gaps](#9-error-codes-clitoolerror-registry-mapping--gaps)
10. [Platform Notes, Testing & Benchmarks, Cross-Links](#10-platform-notes-testing--benchmarks-cross-links)
11. [Sealed-Code Behaviour: Verification, Debug Grants, Checkpoints, Hot Reload](#11-sealed-code-behaviour-verification-debug-grants-checkpoints-hot-reload)

---

# 1. `vetra run` / `vetra exec` — EXECUTION & `$vmem` RUNTIME CLI

```text
vetra run  [--engine=auto|native|vm] <app.vtra | app_bin | image.vmar | container.vcnt | --bin NAME | --example NAME> [FLAGS] [-- APP_ARGS...]
vetra exec <app_bin>                                          [FLAGS] [-- APP_ARGS...]
```

**Execution class**: `ASYNC` (the CLI awaits a `$handle[ExitStatus]` for the child task; signals are delivered as `$intr` events, never by blocking the supervisor).

## 1.1 `vetra run` vs `vetra exec`

| Aspect | `vetra run` | `vetra exec` |
| :--- | :--- | :--- |
| Input | `.vtra` source file, `--bin`/`--example` name resolved through `registrar.pkg.yml`, a built binary, or (engine `vm`) a `.vmar` image / `.vcnt` container | Prebuilt native binary only (`ELF`/`PE`/`Mach-O` produced by `vetra build`); never an image |
| Engine | `--engine=auto\|native\|vm` (default `auto`, decided by the input; Section 1.2a) | native only; no `--engine` flag |
| Compile step | Implicit `vetra build --profile=$dev` (incremental; cached by content hash) unless a binary is given; build diagnostics use the build exit codes `1`/`2`/`3` | None; a stale or non-Vetra binary fails with `ERR_CLI_EXEC_BINARY_INVALID` |
| Analogue | `python script.py`, `cargo run`, `java Main.java` (source-launcher mode), `go run` | `./a.out`, `java -jar`, `cargo run --bin` on a prebuilt artifact |
| Exit status | Forwarded from `$main` (see [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) §5.3) | Same |
| Time to first instruction | Build time + engine attach | Engine attach only (`< 1 ms` hot attach with a live `$vetra_host_ctrl`) |

## 1.2 Target Selection & Argument Forwarding

| Flag | Values / Default | Behavior |
| :--- | :--- | :--- |
| **`--bin <name>`** | package binary name | Selects a `[[bin]]`-style entry of `registrar.pkg.yml` (analogue of `cargo run --bin`). Ambiguity without `--bin` is `ERR_CLI_RUN_TARGET_AMBIGUOUS` |
| **`--example <name>`** | example name | Builds and runs `examples/<name>.vtra` |
| **`--package <name>` / `-p`** | workspace member | Selects the member package in a workspace |
| **`--manifest <path>`** | `./registrar.pkg.yml` | Alternate package manifest (analogue of `cargo --manifest-path`) |
| **`--profile=<name>`** | `$dev` (default for `run`), `$release`, `$realtime`, `$size_opt`, `$bootstrap`, `$baremetal`; bare aliases accepted (architecture doc Section 1.1.2) | Build profile for the implicit build; `$baremetal` cannot be `run` on a hosted OS (`ERR_CLI_BAREMETAL_NOT_RUNNABLE`) |
| **`--engine=<auto\|native\|vm>`** | `auto` | Engine selector (Resolution of Conflicts C-2 / R6-VDK-20, architecture doc Section 7.3): `auto` decides by input, `native` builds and runs a host executable, `vm` builds a VVM image (`--emit=vmar --target=vvm`) and runs it through `vre run` (else `vvm run`). Contradictions with the input are `ERR_CLI_BAD_FLAG`, exit `2` |
| **`--target=<triple>`** | `native`, `x86_64`, `aarch64`, `riscv64` (`vvm` only through `--engine=vm`, where it is implied) | Execution target; a non-native target requires an emulation backend, otherwise `ERR_CLI_TARGET_NO_EMULATION` |
| **`--features=<a,b>`** / `--no-default-features` | list | Package feature selection for the implicit build |
| **`-- APP_ARGS...`** | verbatim | Everything after a lone `--` is passed to `$main(args)` without interpretation (empty strings and arguments starting with `-` preserved) |
| **`--env KEY=VAL`** (repeatable) / `--env-file <path>` | none | Adds/overrides child environment variables; `--env-file` accepts `KEY=VAL` lines and `#` comments; later flags win |
| **`--clear-env`** | Boolean | Starts the child from an empty environment (only `--env`/`--env-file` and `VETRA_*` runtime variables survive) |
| **`--cwd <dir>`** | current directory | Child working directory; non-existent directory is `ERR_CLI_CWD_INVALID` |
| **`--stdin=<inherit\|null\|file:PATH>`** | `inherit` | Child standard input binding; `null` is `/dev/null` (`NUL` on Windows) |
| **`--timeout=<dur>`** | none | Wall-clock limit; on expiry the child receives `SIGTERM`, then `SIGKILL` after `--kill-after` (default `5s`); exit status `124` (same as GNU `timeout`) |
| **`--time`** | Boolean | Prints wall/user/sys time, peak RSS, per-tier `$vmem` peak and `$tc` queue high-water marks to `stderr` on exit (analogue of `/usr/bin/time -v`) |
| **`--watch`** | Boolean | Re-run on source change of the package graph (analogue of `cargo watch`); uses file events delivered as `$intr`, debounce `250ms` |

### 1.2a Engine `vm`: Flag Forwarding, Statuses and Sealed Input
- With `--engine=vm` (or a `.vmar`/`.vcnt` input) the flags of Section 1.3 are honored exactly as `vre run` honors them, and the runtime-only flags of the VVM/VRE launchers (`--arena-mb`, `--stack-mb`, `--max-frames`, `--max-steps`, `--caps`, `--cap`, `--limit`, `--sandbox`, `--grant`, `--deny`, `--policy`, `--mode`, `--jit`, `--verify`, `--print-config`, `--dry-run`) are accepted and forwarded verbatim; on `--engine=native` each of them is `ERR_CLI_BAD_FLAG`. Flags that need a `$vetra_host_ctrl` (`--vmem-host-ctrl`) are accepted only when the VRE provides one.
- **Exit statuses on the vm engine**: the run table of Section 1.6 applies and is extended by the image-launcher statuses `65` (verifier rejection), `66` (unreadable image), `67` (cannot load), defined in the architecture document Section 1.2.2; `--json` adds `"exit_origin": "program" | "launcher" | "signal"` to the final record so that a program status equal to `65` is distinguishable.
- A **sealed** image or container (code-protection set, architecture document Section 8) is verified and, when required, decrypted before anything runs; unsigned or invalid code under an active protection scope is rejected with the statuses and diagnostics of Section 11. `vetra exec` never accepts a sealed container.

## 1.3 Execution Flags (Engine Behavior)

| Execution Flag | Values / Default | Engine Behavior (`execution-engine.md`) |
| :--- | :--- | :--- |
| **`--vmem-host-ctrl`** | `singleton` (default) | Attaches to host/VPS singleton `$vetra_host_ctrl` & unified `$vmem` (collision guard `E8310`) |
| **`--clones=<auto\|N>`** | `auto` (`2^k` exponential) | Enables `vetragot` / worker auto-clone spawning & low-load despawn (`E8311` on pool exhaustion/fault); `N` must be `1..=1024` (`ERR_CLI_CLONES_OUT_OF_RANGE` otherwise) |
| **`--coexec=<cpus,gpus,mpus>`** | `auto` | Asynchronous mixed CPU + GPU + MPU co-execution (`< 1 ns` fast-path). Accepts `cpus`, `gpus`, `mpus` or `auto`; unknown token `ERR_CLI_COEXEC_UNKNOWN_TOKEN` |
| **`--ecc=<mode>`** | `secded+crc32c` | Hardware ECC `CE`/`DUE` parity reconstruction & bit-flip scrubbing (`E8312`). Modes: `off` (only in `$dev`), `secded`, `secded+crc32c`, `rs-parity` |
| **`--tc-qos=<p0:p1:p2>`** | `60:25:15` | Traffic Controller `$tc` ring priority weights; must sum to `100` (`ERR_CLI_TC_QOS_INVALID`) |
| **`--vmem-tier=<0..5\|auto>`** | `auto` | Ceiling of the `$vmem` tier an allocation may start in (global flag; see architecture doc §1.1) |
| **`--vmem-limit=<size>`** | none | Hard cap of the task's unified `$vmem` footprint across all tiers; exceeding it raises the allocation `Err` of the task, not a CLI error |
| **`--tier-budget=<t0:t1:t2:t3:t4:t5>`** | `auto` | Per-tier byte budgets (`$tier0_cache`..`$tier5_storage`), e.g. `--tier-budget=auto:24G:128G:0:16G:2T`; `0` disables a tier for the task |
| **`--ckpt-enable`** | Boolean | Enables periodic single-slot atomic ping-pong (`Slot A <-> Slot B`) hot checkpointing in `$boot_hot_ckpt_zone` (restore errors `E8314`) |
| **`--ckpt-interval=<dur>`** | `250ms` | Periodic async checkpoint rewrite cadence (plus `5–20 ms` `PWR_FAIL` `IST1`/`IST2` emergency flush, `E8313`). Default and lower bound are both `250ms` (the engine `$ckpt_interval_ms` default and floor, see `execution-engine.md` §5.10); below it `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR`. Raise it (e.g. `30s`) for very large heaps |
| **`--ckpt-ttl=<30m..7d>`** | `24h` | Fault-retention TTL (`30m` minimum to `7d` maximum) if task stops on error/interrupt; **immediate secure deletion on clean exit**; out of bounds is `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS` |
| **`--ckpt-quota=<size>`** | zone default | Maximum bytes this task may hold in `$boot_hot_ckpt_zone` (`E8317` `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` when the compressed slot cannot fit) |
| **`--strict`** | Boolean | Turns every degradation described in Section 1.5 into a hard error instead of a logged fallback |
| **`--core-on-abort`** | Boolean (default `false`) | On an abort-class termination (`$panic` under `-C panic=abort`, fatal signal) writes `<core.vcore>` for `vetra debug --core`; a sealed program's core excludes code pages (Section 11.3) |
| **`--seal <list>` / `--seal-*` / `--no-rematerialize`** | see Section 11.1 | Consumer-side protection options; effective only when a scope is on |

## 1.4 Environment Variables

| Variable | Equivalent flag | Notes |
| :--- | :--- | :--- |
| `VETRA_PROFILE` | `--profile` | Invalid name raises `ERR_CLI_BAD_FLAG` (see architecture doc §5.1) |
| `VETRA_THREADS` | `-j` / `--threads` | `auto` or a positive integer |
| `VETRA_CKPT_ENABLE` | `--ckpt-enable` | `1`/`0`; explicit flag wins |
| `VETRA_CKPT_TTL` | `--ckpt-ttl` | Same bounds as the flag |
| `VETRA_CLONES` | `--clones` | `auto` or integer |
| `VETRA_COEXEC` | `--coexec` | Same grammar as the flag |
| `VETRA_LOG` | `-v` / `-vv` | `error`, `warn`, `info`, `debug`, `trace` (analogue of `RUST_LOG`) |
| `VETRA_BACKTRACE` | none | `0`, `1`, `full`; controls panic report detail (analogue of `RUST_BACKTRACE`) |

Resolution order is exactly the one in the architecture document §5.1: explicit flag, then `VETRA_*` variable, then `registrar.pkg.yml` defaults, then built-in default.

## 1.5 Degradation & Fallback Rules

| Request | Host condition | Behavior (default) | With `--strict` |
| :--- | :--- | :--- | :--- |
| `--coexec=gpus` | no GPU/MPU device present | Degrades to `cpus` only; a one-line note on `stderr` | `ERR_CLI_STRICT_DEVICE_ABSENT`, exit `1` |
| `--ckpt-enable` | `$boot_hot_ckpt_zone` not provisioned | Execution proceeds without checkpointing; note on `stderr` | `ERR_CLI_STRICT_CKPT_ZONE_ABSENT`, exit `5` |
| `--ecc=secded+crc32c` | host RAM has no ECC | Software CRC32C page scrubbing is used instead of hardware `CE`/`DUE` counters | `ERR_CLI_STRICT_ECC_UNAVAILABLE`, exit `5` |
| `--clones=N` | clone pool smaller than `N` | Clamps to pool capacity | `E8311` surfaced, exit `5` |

## 1.6 Signals, Termination & Exit Status

- `SIGINT`/`SIGTERM` received by the `vetra` supervisor are forwarded to the child as an `$intr` event; the child may handle them via `$std::interrupts`. A second `SIGINT` within `2s` escalates to `SIGKILL`.
- With the `vm` engine the launcher statuses `65`/`66`/`67` may also appear (Section 1.2a); every other rule of this list is unchanged.
- If the child terminates through a signal the exit status is `128 + signo`; a `$panic` under `-C panic=abort` yields `134` (see architecture doc §5.3, `GAP-CLI-02`).
- A fatal `$vmem`/ECC/`PWR_FAIL` trap yields exit `5`; when `--ckpt-enable` was active the supervisor prints `checkpoint retained: <CKPT_ID> (ttl <dur>)` so the run can be resumed with `vetra load_from checkpoint`.
- A **clean exit** (status `0` and no pending fault) deletes and `TRIM`s the slot immediately (Section 5.4).

## 1.7 Worked Example: Run With Checkpointing Under Resource Limits

```text
vetra run --release --bin ingest --ckpt-enable --ckpt-interval=45s --ckpt-ttl=6h \
          --tier-budget=auto:24G:128G:0:16G:2T --tc-qos=70:20:10 --time \
          -- --input /data/stream.bin --workers 64
```

```vetra
# The program being launched (cmd line above): ingest.vtra
$pkg: "ingest";
$import: { $std::io; $std::process; }

$fn: main(args: List[string]) -> int32 {
    $var: parsed = parse_flags(args);
    $if (parsed.is_err()) {
        $std::io::eprintln(f"[ingest] bad arguments: {parsed.err_msg()}");
        $ret 2;
    }
    $var: handle = $async run_pipeline(parsed.unwrap());
    $var: result = await handle;
    $match: result {
        Ok(stats) => { $std::io::println(f"ingested {stats.rows} rows"); $ret 0; }
        Err(e)    => { $std::io::eprintln(f"[ingest] failed: {e}"); $ret 1; }
    }
}
```

---

# 2. `vetra debug` — TTD, DWARF, WATCHPOINTS & DAP

## 2.1 Synopsis & Flags

```text
vetra debug <app.vtra | app_bin> [FLAGS] [-- APP_ARGS...]
vetra debug --attach <PID | TASK_NS_ID> [FLAGS]
vetra debug --core <core.vcore> <app_bin> [FLAGS]
vetra debug --replay <trace.vttd> [FLAGS]
vetra debug --ckpt <CKPT_ID> [FLAGS]                  # post-mortem on a retained checkpoint (Section 2.5)
vetra debug [--engine=auto|native|vm] <image.vmar> ...   # engine vm: VVM monitor / agent interface (R6-VDK-15, PENDING)
```

The `--ckpt` form and `vetra run --core-on-abort` (writes `<core.vcore>` on abort) are part of the synopsis (Resolution of Conflict C-7; they were previously described only in Section 2.5). `--engine` follows the semantics of Section 1.2; a `.vmar` input selects the VM monitor.

**Execution class**: `ASYNC`. The debugger never stops the supervisor thread: stop events are `$intr` deliveries into the REPL/DAP loop, and target-side probes follow the lock-free `$async_shadow_ring` inspection model of the debug engine (zero target-thread pauses unless a breakpoint is hit). `SYNC-GATE` is limited to committing a hardware breakpoint/watchpoint register set (`DR0`–`DR3`/`DR7` on x86-64, `DBGBVRn`/`DBGWVRn` on AArch64).

| Flag | Default | Meaning |
| :--- | :--- | :--- |
| `--ttd` | off | Enable Time-Travel Debugging (reverse-step, record/replay); requires the `__dbg_ttd__` trace ring |
| `--record-to <trace.vttd>` | none | Persist the TTD recording (non-deterministic event log + snapshots) for later `--replay` |
| `--replay <trace.vttd>` | none | Open a recording read-only; forward and reverse execution are both available |
| `--ttd-backend=<name>` | `auto` | `intel_pt`, `coresight_etm`, `memory_delta` (software); matches `$ttd.$trace_backend` of the debug engine |
| `--ttd-snapshot-interval=<dur>` | `100ms` | Periodic memory snapshot cadence used to bound reverse-step latency |
| `--ttd-window=<size>` | `4G` | Size of the recording ring in `$vmem` (`$tier2_dram`, spilling to `$tier5_storage`); oldest history is dropped when full |
| `--break <fn\|file:line>` | none | Set initial breakpoint; repeatable |
| `--tbreak <fn\|file:line>` | none | One-shot breakpoint (removed after first hit) |
| `--watch <var\|addr>[,len=N][,access=w\|r\|rw]` | none | Hardware memory watchpoint; repeatable |
| `--catch <panic\|recover\|intr:VEC\|error:E####>` | none | Stop on `$panic`, on `$recover` activation, on a specific interrupt vector or when a given registry error code is constructed |
| `--stmac-trace` | off | Trace every `$stmac` transition and `$state_*` payload live |
| `--vmem-inspect` | off | Enable live `$vmem` Tier 0..5 page & `__stackpointer__` table inspection |
| `--deadlock-check` | off | Monitor `$routine*` and `$chan` queues for wait-for cycles/stalls |
| `--dap` | off | Launch Debug Adapter Protocol (IDE) JSON-RPC server over stdio |
| `--dap-port <N>` | none | Serve DAP over TCP on `127.0.0.1:N` instead of stdio (never binds a non-loopback address) |
| `--stepping=<freeze_all\|independent>` | `freeze_all` | Multi-handle stepping isolation mode (`dbg.set_stepping_mode`) |
| `--source-map <FROM=TO>` | none | Remap compile-time source paths (reproducible builds) |
| `--symbols <dir>` | next to binary | Directory of split `DWARF` (`.dwo`/`.dwp`) debug-info files |
| `--init <script.vdbg>` | `~/.vetra/init.vdbg` | Run REPL commands from a file at start-up |
| `--batch` | off | Run `--init`/`-x` commands then exit without an interactive prompt (CI use); exit `0` unless a command fails |
| `--seal-grant <file>` | none | Debug grant for sealed code (Section 11.3); without it a sealed container signed by another party is `ERR_SEAL_GRANT_REQUIRED` |

## 2.2 Interactive `vetra debug` REPL Commands

Commands accept unambiguous prefixes (`b` for `break`, `c` for `cont`). A blank line repeats the last stepping command.

### 2.2.1 Running & Stepping

| REPL Command | Action | gdb / lldb / pdb / jdb equivalent |
| :--- | :--- | :--- |
| `run [ARGS]` / `start` | Launch (or relaunch) the target; `start` stops at `$main` entry | `run` / `start`, `r`; `run`; `run` / `stop in` |
| `step` / `next` / `cont` | Forward step-into, step-over, or continue | `step` / `next` / `continue` |
| `stepi` / `nexti` | One machine instruction (`RFLAGS.TF` / `PSTATE.SS`), with/without descending into calls | `stepi` / `nexti` |
| `finish` | Run until the current frame returns and print the returned value | `finish` |
| `until <loc>` / `advance <loc>` | Run to a location in the current frame / anywhere | `until` / `advance` |
| `return [VAL]` | Pop the current frame immediately, optionally forcing a return value (unsafe; requires `--unsafe-debug`) | `return` |
| `jump <loc>` | Resume execution at another location (unsafe) | `jump` |
| `kill` / `quit` | Terminate target / leave debugger (confirm if target live) | `kill` / `quit` |
| `rstep` / `rnext` / `rfinish` / `rstepi` | Reverse versions of `step`/`next`/`finish`/`stepi` (`--ttd` only) | `reverse-step` etc. in `rr`/gdb |
| `rcont` | Reverse-continue to previous breakpoint/watchpoint (`--ttd`) | `reverse-continue` |
| `ttd goto <cycles\|timestamp\|event#N>` | Jump to an absolute position in the recording | `rr` `when`/`seek`, WinDbg TTD `!tt` |
| `ttd when` | Print the current recorded position (cycle count, wall timestamp, event index) | `rr` `when` |
| `ttd checkpoint [NAME]` / `ttd restart NAME` | Name a position and return to it later (cheap: shares snapshots) | gdb `checkpoint` / `restart` |
| `ttd save <trace.vttd>` | Write the live recording to disk | `rr pack` |

### 2.2.2 Breakpoints, Watchpoints & Catchpoints

| REPL Command | Action |
| :--- | :--- |
| `break <fn\|file:line\|*ADDR>` / `tbreak` | Software breakpoint (`0xCC` `INT 3` on x86-64, `BRK #0` = `0xD4200000` on AArch64) or hardware breakpoint when `.text` is read-only (`hbreak`) |
| `break ... if <expr>` | Conditional breakpoint; condition compiled to an in-process JIT stub (no kernel round trip when false) |
| `ignore <N> <COUNT>` / `condition <N> <expr>` | Skip hits / replace a condition |
| `enable` / `disable` / `delete <N\|all>` / `info breakpoints` | Manage breakpoint table |
| `watch <var\|*ADDR> [len N]` / `rwatch` / `awatch` | Write / read / access watchpoint (`DR7` bits `01` write, `11` read-write; lengths `1/2/4/8`) |
| `catch panic` / `catch recover` / `catch intr <VEC>` / `catch error <E####>` | Stop when the named event occurs |
| `commands <N> ... end` | Attach an action list to a breakpoint (`pause`, `log`, `snapshot`, `trigger_telemetry`; mirrors `$breakpoint.$action`) |

### 2.2.3 Inspecting State

| REPL Command | Action |
| :--- | :--- |
| `bt [N] [full]` / `frame <N>` / `up` / `down` | Call stack via CFI/`.eh_frame` (frame-pointerless); `full` adds locals |
| `info locals` / `info args` / `info regs [--vec]` / `info sharedlibs` | Frame variables; general registers (and `ZMM`/`V`/`TMM` with `--vec`); loaded modules |
| `print <expr>` / `print/x` / `x/<n><fmt> <addr>` / `ptype <expr>` / `whatis <expr>` | Evaluate expressions in the frame's language rules (Vetra expression grammar incl. `$vec`, `$mat`, `Option[T]`, `Result[T, E]`) |
| `set var <lhs> <- <expr>` | Assign using the Vetra `<-` operator |
| `display <expr>` / `undisplay N` | Re-evaluate and print after every stop |
| `list [loc]` / `disassemble [/s] [fn]` | Source view; machine code with source interleaving |
| `info line <loc>` / `info symbol <addr>` / `info address <sym>` | Line table / symbol lookups |
| `stmac list` / `stmac history <id>` | Inspect live `$stmac` current `$state_*` struct and transition history |
| `stmac trace <on\|off> [id]` | Toggle per-machine transition tracing |
| `vmem map` / `vmem tier <0..5>` | Dump `$vmem` tier allocations, `Origin ± Delta` dedup ratio, and ECC scrub counters |
| `vmem addr <LOGICAL_ADDR>` | Resolve a logical address through `__addr_trans_table__`/`__addr_ref_table__` telemetry (read-only; engine-only dunders are not writable) |
| `routines` / `chans` | List active `$routine`/`$micro_routine`/`$nano_routine` & `$chan` backpressure |
| `tc queues` / `tc heatmap` | `$tc` queue depth per priority (`$p0`/`$p1`/`$p2`), steal frequencies, watermark stalls |
| `pl peek <name>` | Pipeline stage peeking for `$pl` streams (`\|>`) |
| `handles` / `handle <name>` | List/select execution handles for per-handle stepping |
| `info sanitizers` | `$asan`/`$msan`/`$ubsan` state and last report |
| `deadlock` | Run the wait-for-graph detector on `$chan`/`$select` waiters immediately |
| `checkpoint status` | Live status of `--ckpt-enable` (slot epoch, TTL countdown, compression ratio; no plaintext key exposure) |
| `source <script.vdbg>` / `define <name> ... end` | Script and user-defined commands |

## 2.3 Debugger Capability Matrix (vs. gdb / lldb / pdb / rust-gdb / jdb / rr / Delve)

| Capability | `vetra debug` | gdb/lldb | pdb | jdb | rr | Delve |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Forward step / next / continue | `step` / `next` / `cont` | yes | yes | yes | via gdb | yes |
| Reverse execution | `rstep` / `rcont` with `--ttd` | `reverse-step` (needs recording) | no | no | yes (native) | no (`rr` integration) |
| Hardware watchpoints | `--watch` (DR0..DR3 / ARM64 `DBGWVRn`) | yes | no | field watch | via gdb | yes |
| State-machine introspection | `stmac list` / `stmac history <id>` | — | — | — | — | — |
| Unified memory inspection | `vmem map` / `vmem tier <0..5>` | `info proc mappings` | — | `heap` tools | — | — |
| Goroutine/routine view | `routines` / `chans` | — | — | `threads` | — | `goroutines` |
| Record to file / replay | `--record-to` / `--replay` | `record full` (limited) | — | — | `rr record` / `rr replay` | — |
| Post-mortem core files | `--core` | yes | `pdb.pm()` | no | yes | yes |
| Attach to running process | `--attach` | yes | no | `attach` | no | `attach` |
| IDE protocol | `--dap` | MI / DAP adapters (`lldb-dap`, `OpenDebugAD7`) | DAP via debugpy | JDWP | gdb remote | DAP |
| Expression evaluation | Vetra expression grammar | C/C++/Rust | Python | Java | via gdb | Go |

- Breakpoints accept `<fn>` or `<file>:<line>`; multiple `--break` flags may be given.
- `--ttd` requires the `__dbg_ttd__` trace ring; on `--profile=$baremetal` it fails with `ERR_CLI_TTD_RING_UNAVAILABLE`.
- `--attach` requires the same user or the `CAP_SYS_PTRACE`-equivalent capability; otherwise `ERR_CLI_DEBUG_SESSION_DENIED`.

## 2.4 Debug Adapter Protocol (`--dap`)

With `--dap` the process speaks the DAP JSON-RPC framing (`Content-Length` headers) on `stdout`/`stdin`; **all other text goes to `stderr`**.

| DAP request / capability | Supported | Notes |
| :--- | :--- | :--- |
| `initialize` / `launch` / `attach` / `disconnect` / `terminate` | yes | `launch` args mirror `vetra debug` flags (`program`, `args`, `cwd`, `env`, `profile`, `ttd`) |
| `setBreakpoints` / `setFunctionBreakpoints` / `setInstructionBreakpoints` | yes | Hit conditions, log points (`logMessage`), conditions |
| `setExceptionBreakpoints` | yes | Filters: `panic`, `recover`, `error-code`, `intr` |
| `setDataBreakpoints` / `dataBreakpointInfo` | yes | Maps to hardware watchpoints; overflow beyond the hardware limit falls back to software single-step (marked `slow`) |
| `continue` / `next` / `stepIn` / `stepOut` / `pause` | yes | Honors `--stepping` mode per thread/handle |
| `stepBack` / `reverseContinue` | with `--ttd` / `--replay` | `supportsStepBack: true` is advertised only then |
| `goto` / `gotoTargets` | yes (`--ttd`) | Maps to `ttd goto` |
| `threads` / `stackTrace` / `scopes` / `variables` / `evaluate` / `setVariable` / `setExpression` | yes | Vetra values are rendered with their type (`Option[T]`, `Result[T, E]`, `$vec`) |
| `readMemory` / `writeMemory` / `disassemble` | yes | Memory is addressed by logical `$vmem` address |
| `completions` / `source` / `loadedSources` / `modules` | yes | |
| `restart` | yes | Relaunch with the same arguments |
| Custom `vetra/stmacHistory`, `vetra/vmemMap`, `vetra/routines`, `vetra/tcQueues`, `vetra/checkpointStatus` | yes | Same data as the REPL commands; capability advertised under `capabilities.vetra` |

## 2.5 Post-Mortem Debugging

- On a fatal fault with `--ckpt-enable`, the retained checkpoint can be opened in the debugger without resuming execution: `vetra debug --ckpt <CKPT_ID>` loads the decrypted state **inside the host controller** and serves memory/register reads through the debug protocol; the key never leaves `$vetra_host_ctrl`.
- `--core <core.vcore>` opens a core file written by the Vetra runtime on abort (`vetra run --core-on-abort`).

---

# 3. `vetra profile` — SAMPLING, BIG-O, HEATMAPS & LEAKS

## 3.1 Synopsis & Flags

```text
vetra profile <app.vtra | app_bin> [MODE FLAGS] [OUTPUT FLAGS] [-- APP_ARGS...]
```

**Execution class**: `ASYNC` (collection runs in a background collector; hot-path sample recording writes into thread-local `$tier0_cache` SPSC rings with `< 12 ns` per span per [`std-profiler-library.md`](../std/core/std-profiler-library.md)).

| Mode flag | Default | Meaning |
| :--- | :--- | :--- |
| `--cpu` | on | Sampling CPU profile (frequency `--sample-hz=99`; PMU `cycles` with TSC fallback, see `ERR_PROF_001`) |
| `--pmu=<ev,ev,...>` | `cycles,instructions` | Hardware counters to record (`cache-misses`, `branch-misses`, `stalled-cycles-frontend`, ...) |
| `--gpu` | off | GPU kernel timeline/occupancy (CUPTI/ROCm profiler runtime; absent runtime is `ERR_PROF_006`) |
| `--big-o` | off | Sub-sampling Big-O time/space complexity extrapolation per `$fn` (geometric-doubling input sweep, `ERR_PROF_003` when fewer than 3 points) |
| `--vmem-heatmap` | off | Tier 0..5 residency over time |
| `--tc-heatmap` | off | `$tc` queue depths, steals, watermark stalls |
| `--leaks[=fail]` | off | Memory/VRAM leak audit; `=fail` exits `4` when leaked bytes `> 0` (`ERR_PROF_004`) |
| `--alloc` | off | Allocation-site profile (bytes, count, lifetime histogram, tier) |
| `--sample-hz=<N>` | `99` | CPU sampling frequency, `1..=997`; the debug engine's `997 Hz` is the explicit high-resolution value of this flag, not a second default (Resolution of the profiler-rate conflict: `vetra profile` samples at `99 Hz` unless told otherwise) |
| `--duration=<dur>` | until exit | Stop collection early |
| `--inherit` / `--no-inherit` | `--inherit` | Include child tasks/clones |
| `--compare=<baseline.vprof>` | none | Diff against a previous profile; regressions above `--threshold` (default `5%`) exit `4` |

| Output flag | Output | Stream |
| :--- | :--- | :--- |
| `--flamegraph=out.svg` | Folded-stack SVG | file |
| `--folded=out.txt` | Folded stacks (`a;b;c N`) for external flame tools | file |
| `--trace=chrome:out.json` / `--trace=perfetto:out.pftrace` | Timeline trace | file (`ERR_PROF_005` on write failure) |
| `--tensorboard=<dir>` | `$std::profiler::dl` summary events (FLOP counter, step time) | directory |
| `--format=<text\|json>` | Report format | `stdout` |
| `-o <report.vprof>` | Native binary profile (re-openable with `vetra profile --open`) | file |

Reports CPU/GPU/MPU utilization, RAM/VRAM/CXL/ZRAM/NVMe tier residency, sub-sampling Big-O time/space complexity extrapolation, and memory-leak audit (`std-profiler-library.md`).

## 3.2 Profiling Output Contract

| Flag | Output | Stream |
| :--- | :--- | :--- |
| `--big-o` | Fitted time/space complexity class per `$fn` (`O(1)`, `O(log n)`, `O(n)`, `O(n log n)`, `O(n^2)`, ...; goodness-of-fit `R^2`) | `stdout` |
| `--vmem-heatmap` | Tier 0..5 residency over time | `stdout` (text) |
| `--flamegraph=out.svg` | Folded-stack SVG | file |

- Profiling never changes program semantics; when `--profile=$release` inlining hides frames, profile data is attributed to the outermost non-inlined `$fn`.
- Measured overhead budget: sampling `< 2%` at `99 Hz`; `--big-o` re-executes the target on scaled inputs and therefore requires a `$fn` annotated `$@bench_input` (see `std-profiler-library.md` §10) or an explicit `--big-o-fn=<name>`; otherwise `ERR_CLI_PROFILE_CONFIG_INVALID`.
- Unprivileged hosts: when PMU access is denied the profiler falls back to wall-clock TSC sampling and prints `ERR_PROF_001` as a warning (never fatal unless `--strict`).
- Error ids: the `ERR_PROF_00x` ordinals quoted in this section are legacy aliases of the `ProfilerError` enum (`E11000..E11005`); the authoritative ordinal-to-name table is [`std-profiler-library.md`](../std/core/std-profiler-library.md) Section 15.1 (001 `ERR_PROF_PMU_PERMISSION_DENIED`, 002 `ERR_PROF_SESSION_ALREADY_ACTIVE`, 003 `ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT`, 004 `ERR_PROF_LEAK_ASSERTION_FAILED`, 005 `ERR_PROF_TRACE_EXPORT_FAILED`, 006 `ERR_PROF_GPU_CUPTI_UNAVAILABLE`).

## 3.3 Worked Example: Profiling a Function and Failing CI on Regression

```text
vetra profile target/release/ingest --cpu --vmem-heatmap --leaks=fail \
              --compare=baseline.vprof --threshold=3% -o new.vprof \
              --flamegraph=ingest.svg -- --input sample.bin
```

```vetra
$import: { $std::profiler; $std::io; }

$fn: ci_profile_gate() -> int32 {
    $var: bundle = $std::profiler::profile_code("ingest_batch", $lambda: ingest_batch(sample()), 5, 100);
    $var: leaks = $std::profiler::detect_leaks($lambda: ingest_batch(sample()), true);
    $if (leaks.leaked_bytes > 0) {
        $std::io::eprintln(f"[ERR_PROF_004] leaked {leaks.leaked_bytes} bytes");
        $ret 4;
    }
    $var: exported = $std::profiler::export_report(bundle, ReportFormat::Json, "profile.json");
    $ret if (exported.is_ok()) { 0 } else { 1 };
}
```

---

# 4. `vetra load_from checkpoint` & `vetra checkpoint` CLI

Resumes interrupted/crashed executions or migrates running tasks across different hardware architectures from the single-slot lossless hypercompressed, backend-AEAD-encrypted hot checkpoint stored in `$boot_hot_ckpt_zone`. Restore failures that originate in the runtime are `E8314` (`CheckpointRestoreCorruptOrIncompatibleError`); checkpoint quota overflow is `E8317`.

## 4.1 `vetra load_from checkpoint` Syntax & Flags

```text
vetra load_from checkpoint <CKPT_ID | SLOT_PATH> [FLAGS] [-- NEW_APP_ARGS...]
```

**Execution class**: `ASYNC` for locate/authenticate/decompress/remap/resume (returns `$handle[TaskNsId]`); the slot-header read and the plaintext zeroization of staging buffers after remap are `SYNC-GATE` (constant-time zeroization).

| Flag | Default / Values | Behavior |
| :--- | :--- | :--- |
| **`--verify-ecc`** | `true` | Verifies AEAD tag (`AES-256-GCM` / `XChaCha20-Poly1305`) + CRC32C/SECDED parity before decompression |
| **`--target-arch=<arch>`** | `auto`, `x86_64`, `aarch64` | Enables portable cross-ISA migration (`x86_64 <-> aarch64`) via canonical VIR frame remapping |
| **`--migrate-host`** | Boolean | Rebinds `$vmem`, `$tc` rings, and `$process` descriptors to new host topology (different GPU/VRAM/RAM) |
| **`--cpu-fallback`** | Boolean | Resumes GPU/MPU tensor & kernel state transparently onto CPU AVX-512/NEON fallback if target has no GPU |
| **`--ttl-extend=<dur>`** | `30m..7d` | Extends remaining fault-retention TTL before automatic cleanup; the total TTL measured from slot creation cannot exceed `7d` (`ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED`) |
| **`--dry-run`** | Boolean | Decrypts header + verifies hypercompression integrity & hardware compatibility without launching execution |
| **`--keep`** | Boolean | Do not delete the slot after a successful resume (default: the slot is superseded by the resumed task's own slot) |
| **`--rebind-env`** | Boolean | Re-evaluate environment/`argv`/cwd of the resumed task from the CLI instead of the snapshot |
| **`--as-task <NS_ID>`** | new id | Request a specific `task_namespace_id` (collision is `E8310`) |
| **`--timeout=<dur>`** | `5m` | Upper bound for the restore pipeline; on expiry `ERR_CLI_RESTORE_TIMEOUT` |
| **`--json`** | off | Emit the restore report (Section 7.2) as JSON on `stdout` |

Remap compatibility rules:
- Same ISA, same device set: pure re-attach; no VIR remap.
- Same ISA, different GPU/RAM sizes: requires `--migrate-host`; `$vmem` logical addresses are invariant, only the `__addr_trans_table__` backing is rebuilt.
- Different ISA: requires `--target-arch` (or `auto` with a topology change); register files are rebuilt from `__vm_osr_map__` frame descriptors, vector state is re-materialized at the narrowest common width, GPU/MPU kernel state is migrated or (with `--cpu-fallback`) re-hosted on CPU lanes.
- Missing device class without `--cpu-fallback`: `ERR_CLI_CKPT_MIGRATION_FAILED`.

## 4.2 `vetra checkpoint` Management Subcommands

```text
vetra checkpoint list    [--zone=$boot_hot_ckpt_zone] [--json] [--all-users]
vetra checkpoint inspect <CKPT_ID>                   # Header metadata, slot A/B epoch, TTL remaining, compression ratio
vetra checkpoint verify  <CKPT_ID>                   # Backend-key AEAD auth + lossless 4-stage decompress dry-check
vetra checkpoint prune   [--expired-only | --id=ID]  # Securely wipes expired or selected checkpoint slot
vetra checkpoint export  <CKPT_ID> -o <bundle.vckpt> # Re-wraps encrypted slot for cold/cross-host transfer
vetra checkpoint import  <bundle.vckpt>              # Validates & stages bundle into local $boot_hot_ckpt_zone
vetra checkpoint extend  <CKPT_ID> <dur>             # Extends fault-retention TTL (total age <= 7d, ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED)
```

| Subcommand | Execution class | Reads plaintext? | Notes |
| :--- | :--- | :--- | :--- |
| `list` | `ASYNC` | no | Enumerates slot headers only; columns `ID`, `TASK`, `EPOCH`, `SLOT`, `RAW`, `COMPRESSED`, `RATIO`, `TTL-LEFT`, `STATE` (`live`, `retained`, `expired`) |
| `inspect` | `ASYNC` | no (never plaintext state) | Prints the decrypted-in-host **header** only (Section 5.2); `--raw` prints the sealed header bytes in hex |
| `verify` | `ASYNC` | inside host controller only | AEAD authentication then full 4-stage decompress to a discard sink; reports first bad block index on failure |
| `prune` | `SYNC-GATE` for the final secure wipe (constant-time zeroization + `TRIM`/`FUA`), otherwise `ASYNC` | no | `--expired-only` removes slots past TTL; `--id=ID` removes one (asks for confirmation unless `--yes`); refuses live slots of a running task (`ERR_CLI_PRUNE_REFUSED_LIVE_SLOT`) |
| `export` | `ASYNC` | inside host controller only | Re-wrap happens in `$vetra_host_ctrl` under a transfer key negotiated with `--to-host <host-id>`; the bundle is useless without the destination host's key |
| `extend` | `ASYNC` | no | Rewrites only the sealed `ttl_secs` field and root; never decrypts state |
| `import` | `ASYNC` | inside host controller only | Validates bundle header, signature and epoch; stages into the zone without resuming; id collision is `ERR_CLI_CKPT_IMPORT_CONFLICT` |

## 4.3 `$CheckpointLoadFSM` (`$stmac`)

```vetra
$struct: $state_ckpt_locating { $var: ckpt_id: string; $var: zone_path: string; }
$struct: $state_ckpt_authenticating { $var: slot_epoch: uint64; $var: aead_alg: string; }
$struct: $state_ckpt_decompressing { $var: compressed_bytes: uint64; $var: raw_bytes: uint64; }
$struct: $state_ckpt_remapping { $var: src_arch: string; $var: dst_arch: string; $var: cpu_fallback: bool; }
$struct: $state_ckpt_resumed { $var: task_ns_id: uint64; }
$struct: $state_ckpt_failed { $var: err_code: string; $var: reason: string; }

$stmac: ($name <- "CheckpointLoadFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_ckpt_locating, $struct:$state_ckpt_authenticating, $struct:$state_ckpt_decompressing, $struct:$state_ckpt_remapping, $struct:$state_ckpt_resumed, $struct:$state_ckpt_failed];
    $init: $struct:$state_ckpt_locating;
    $transition: (from: $state_ckpt_locating, to: $state_ckpt_authenticating, on: trigger);
    $transition: (from: $state_ckpt_authenticating, to: $state_ckpt_decompressing, on: trigger);
    $transition: (from: $state_ckpt_decompressing, to: $state_ckpt_remapping, on: trigger);
    $transition: (from: $state_ckpt_remapping, to: $state_ckpt_resumed, on: trigger);
    $transition: (from: $state_ckpt_locating, to: $state_ckpt_failed, on: trigger);
    $transition: (from: $state_ckpt_authenticating, to: $state_ckpt_failed, on: trigger);
    $transition: (from: $state_ckpt_decompressing, to: $state_ckpt_failed, on: trigger);
    $transition: (from: $state_ckpt_remapping, to: $state_ckpt_failed, on: trigger);
}
```

| State | Entered when | Error exits (`$state_ckpt_failed.err_code`) |
| :--- | :--- | :--- |
| `$state_ckpt_locating` | command start | `ERR_CLI_CKPT_BAD_TARGET` (bad target), `ERR_CLI_CKPT_SLOT_NOT_FOUND` (no slot), `ERR_CLI_CKPT_TTL_EXPIRED` (TTL expired) |
| `$state_ckpt_authenticating` | slot header read | `ERR_CLI_CKPT_HEADER_INVALID` (bad magic/version), `ERR_CLI_CKPT_AEAD_MISMATCH` (AEAD tag mismatch) |
| `$state_ckpt_decompressing` | AEAD accepted | `ERR_CLI_CKPT_RESTORE_CORRUPT` (decompress/ECC/CRC32C failure) |
| `$state_ckpt_remapping` | raw state restored | `ERR_CLI_CKPT_MIGRATION_FAILED` (migration without `--cpu-fallback`) |
| `$state_ckpt_resumed` | task scheduled | none (terminal success) |

---

# 5. CHECKPOINT SLOT, BUNDLE & HEADER FORMAT

## 5.1 Slot Layout in `$boot_hot_ckpt_zone`

Each task owns exactly one ping-pong pair (`Slot A`, `Slot B`) plus a 4 KiB **slot-pair root** that stores the epoch of each slot and a one-byte `active` selector. A capture writes the *inactive* slot completely, issues a strict durability fence (`O_DIRECT` + `FUA`), and then flips the selector with a single atomic 64-bit commit of the root (`SYNC-GATE`). A torn write therefore never destroys the previous valid slot; restore picks the slot with the highest epoch whose AEAD tag verifies.

```text
zone:  [ root(4 KiB) | slot A (variable) | slot B (variable) ]  one pair per task_namespace_id
slot:  [ sealed header (512 B) | frame table | compressed state blocks ... | AEAD tag(16 B) ]
```

## 5.2 Sealed Header Fields (shown by `vetra checkpoint inspect`)

```vetra
$struct: CkptHeader {
    $var: magic: uint64;                  # 0x56455452_41434B50 ("VETRACKP")
    $var: format_version: uint16;
    $var: slot: uint8;                    # 0 = A, 1 = B
    $var: epoch: uint64;                  # monotonically increasing per task
    $var: task_ns_id: uint64;
    $var: created_unix_ns: uint64;
    $var: ttl_secs: uint64;               # 1800 ..= 604800 (30m..7d)
    $var: aead_alg: uint8;                # 1 = AES-256-GCM, 2 = XChaCha20-Poly1305
    $var: src_arch: uint8;                # 1 = x86_64, 2 = aarch64
    $var: raw_bytes: uint64;
    $var: compressed_bytes: uint64;
    $var: block_count: uint32;
    $var: vmem_tiers_used: uint8;         # bitmask over the six tiers 0..5
    $var: has_gpu_state: bool;
    $var: has_mpu_state: bool;
    $var: stmac_count: uint32;
    $var: process_count: uint32;
    $var: exit_reason: uint8;             # 0 periodic, 1 PWR_FAIL flush, 2 ECC DUE, 3 signal, 4 panic
    $var: has_sealed_program: bool;       # PENDING CONVENTION (R9-CLI-08): true when the task runs sealed code
    $var: container_id: $array[uint8, 16];       # PENDING (R9-CLI-08): the seal container_id, zero when not sealed
    $var: manifest_sha256: $array[uint8, 32];    # PENDING (R9-CLI-08): the signed manifest hash, zero when not sealed
}
```

## 5.3 Four-Stage Lossless Hypercompression

| Stage | Transform | Purpose |
| :---: | :--- | :--- |
| 1 | `__stackpointer__` pre-trim + zero run-length encoding | Drops dead stack/activation regions and zero pages |
| 2 | `Origin ± Delta` deduplication | Collapses identical and near-identical `$vmem` values to one physical origin + deltas |
| 3 | Byte-shuffle / XOR-stride | Aligns float/int lanes for the entropy stage |
| 4 | Dictionary `Zstd`/`FSE` | Final entropy coding |

Every stage is bit-exact lossless; `vetra checkpoint verify` re-runs stages 4→1 into a discard sink and compares the CRC32C of each block with the frame table.

## 5.4 TTL & Deletion Semantics

- **Clean exit**: the supervisor requests deletion; the host controller zeroizes and `TRIM`s the slot pair immediately (constant-time zeroization, `SYNC-GATE`). No TTL applies.
- **Fault / interrupt exit**: the slot is retained for `--ckpt-ttl` (default `24h`, range `30m..7d`). `list` shows `retained` with a countdown.
- **Reaping**: the host controller reaps expired slots automatically; `vetra checkpoint prune --expired-only` forces it. A reaped id yields `ERR_CLI_CKPT_TTL_EXPIRED` on restore.
- **Extend**: `--ttl-extend` on a restore, or `vetra checkpoint extend <ID> <dur>`; the total age never exceeds `7d` (`ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED`).

## 5.5 Bundle Format (`.vckpt`)

A bundle is the sealed slot re-wrapped for transport: `[bundle header | wrapped data-encryption key | slot payload | signature]`. The bundle header carries `format_version`, `task_ns_id`, `epoch`, `src_arch`, remaining TTL at export time, and the destination host id. Import rejects a bundle whose epoch is older than a slot already staged for the same task (`ERR_CLI_CKPT_IMPORT_CONFLICT`), a bundle with a bad signature or header (`ERR_CLI_CKPT_HEADER_INVALID`), and a bundle past TTL (`ERR_CLI_CKPT_TTL_EXPIRED`).

---

# 6. PURE-VETRA IMPLEMENTATION

## 6.1 `cmd_execute.vtra` — `run_exec`

```vetra
$pkg: "vetra-cli";
$import: { $std::io; $std::errors; $std::process; }

$struct: ExecOpts {
    $var: target: string = "";
    $var: app_args: List[string];
    $var: ckpt_enable: bool = false;
    $var: ckpt_interval_ms: uint64 = 250;
    $var: ckpt_ttl_secs: uint64 = 86400;
    $var: clones: string = "auto";
    $var: tc_qos: (uint8, uint8, uint8) = (60, 25, 15);
    $var: strict: bool = false;
}

$fn: parse_tc_qos(raw: string) -> Result[(uint8, uint8, uint8), string] {
    $var: parts = raw.split(":").collect();
    $if (parts.len() != 3) { $ret Err("ERR_CLI_TC_QOS_INVALID: expected p0:p1:p2"); }
    $var: p0 = parts[0].parse_uint8()?;
    $var: p1 = parts[1].parse_uint8()?;
    $var: p2 = parts[2].parse_uint8()?;
    $if (p0 + p1 + p2 != 100) { $ret Err("ERR_CLI_TC_QOS_INVALID: weights must sum to 100"); }
    $ret Ok((p0, p1, p2));
}

$fn: parse_ttl_secs(raw: string) -> Result[uint64, string] {
    $var: secs = parse_duration_secs(raw)?;
    $if (secs < 1800 || secs > 604800) {
        $ret Err("ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS: --ckpt-ttl must be within 30m..7d");
    }
    $ret Ok(secs);
}

$fn: run_exec(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: eo = ExecOpts();
    $if (parsed.has_flag("ckpt-ttl")) {
        $match: parse_ttl_secs(parsed.flag("ckpt-ttl")) {
            Ok(s)  => { eo.ckpt_ttl_secs <- s; }
            Err(m) => { $std::io::eprintln(f"[{m}]"); $ret 2; }
        }
    }
    $if (parsed.has_flag("tc-qos")) {
        $match: parse_tc_qos(parsed.flag("tc-qos")) {
            Ok(q)  => { eo.tc_qos <- q; }
            Err(m) => { $std::io::eprintln(f"[{m}]"); $ret 2; }
        }
    }
    eo.ckpt_enable <- parsed.has_flag("ckpt-enable");
    eo.strict <- parsed.has_flag("strict");
    eo.app_args <- parsed.trailing_args();

    # Attach to the host singleton; ASYNC handle, awaited at the CLI boundary
    $var: task = $async $std::process::spawn_supervised(eo.target, eo.app_args, eo.ckpt_enable);
    $var: status = await task;
    $match: status {
        Ok(st)  => { $ret st.exit_code(); }
        Err(e)  => {
            $std::io::eprintln(f"[E9262] ERR_CLI_EXEC_BINARY_INVALID {e}");
            $ret 1;
        }
    }
}
```

## 6.2 `cmd_debug.vtra` — `run_debug`, `run_profile`

```vetra
$fn: run_debug(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $if (parsed.has_flag("ttd") && opts.profile == "$baremetal") {
        $std::io::eprintln("[E9261] ERR_CLI_TTD_RING_UNAVAILABLE --ttd requires the __dbg_ttd__ ring; unavailable on $baremetal");
        $ret 2;
    }
    $if (parsed.has_flag("dap")) {
        # DAP owns stdout; every diagnostic below goes to stderr
        $ret await $async serve_dap(parsed, opts);
    }
    $var: session = await $async open_debug_session(parsed, opts);
    $match: session {
        Ok(s)  => { $ret repl_loop(s, parsed.has_flag("batch")); }
        Err(e) => { $std::io::eprintln(f"[E1-923000004] ERR_CLI_DEBUG_SESSION_DENIED {e}"); $ret 2; }
    }
}

$fn: run_profile(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: cfg_res = ProfileConfig::from_cli(parsed);
    $if (cfg_res.is_err()) {
        $std::io::eprintln(f"[E1-923000005] ERR_CLI_PROFILE_CONFIG_INVALID {cfg_res.err_msg()}");
        $ret 2;
    }
    $var: cfg = cfg_res.unwrap();
    $var: bundle = await $async collect_profile(cfg);
    $match: bundle {
        Ok(b) => {
            $var: rc = emit_reports(b, cfg);
            $ret rc;
        }
        Err(e) => { $std::io::eprintln(f"[E1-923000005] ERR_CLI_PROFILE_CONFIG_INVALID {e}"); $ret 1; }
    }
}
```

## 6.3 `cmd_checkpoint_load.vtra` — `run_load_from`, `run_checkpoint_mgmt`

```vetra
$pkg: "vetra-cli";
$import: { $std::io; $std::errors; }

$fn: run_load_from(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: sub = parsed.positional(0);
    $if (sub != "checkpoint") {
        $std::io::eprintln(f"[E9248] ERR_CLI_CKPT_BAD_TARGET Expected 'checkpoint' after load_from, got: {sub}");
        $ret 2;
    }
    $var: ckpt_id = parsed.positional(1);
    $var: target_arch = parsed.flag_or("target-arch", "auto");
    $var: cpu_fallback = parsed.has_flag("cpu-fallback");
    $var: dry_run = parsed.has_flag("dry-run");
    # 1. Locate active ping-pong Slot A/B in $boot_hot_ckpt_zone and verify TTL not expired
    # 2. Authenticate & decrypt strictly with Vetra backend engine key (AES-256-GCM / XChaCha20-Poly1305)
    # 3. Lossless 4-stage decompress (stack-pointer pre-trim -> zero-RLE -> Origin±Delta -> Zstd/FSE)
    # 4. Remap VM frames, $stmac states, $tc queues, $process descriptors & $vmem to target_arch / cpu_fallback
    # 5. Resume execution (or exit 0 if dry_run)
    $var: report = await $async restore_pipeline(ckpt_id, target_arch, cpu_fallback, dry_run);
    $match: report {
        Ok(r)  => { emit_restore_report(r, parsed.has_flag("json")); $ret 0; }
        Err(e) => {
            $std::io::eprintln(f"[{e.cli_id()}] {e.message()}");
            $ret 6;
        }
    }
}

$fn: run_checkpoint_mgmt(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: sub = parsed.positional(0);
    $switch (sub) {
        $case "list":    { $ret await $async ckpt_list(parsed); }
        $case "inspect": { $ret await $async ckpt_inspect(parsed.positional(1)); }
        $case "verify":  { $ret await $async ckpt_verify(parsed.positional(1)); }
        $case "prune":   { $ret await $async ckpt_prune(parsed); }
        $case "extend":  { $ret await $async ckpt_extend(parsed.positional(1), parsed.positional(2)); }
        $case "export":  { $ret await $async ckpt_export(parsed.positional(1), parsed.flag("o")); }
        $case "import":  { $ret await $async ckpt_import(parsed.positional(1)); }
        $default: {
            $std::io::eprintln(f"[E9248] ERR_CLI_CKPT_BAD_TARGET Unknown checkpoint subcommand: {sub}");
            $ret 2;
        }
    }
}
```

## 6.4 `$export` Manifest

```vetra
$export: {
    run_exec, run_debug, run_profile, run_load_from, run_checkpoint_mgmt,
    ExecOpts, CkptHeader,
    $CheckpointLoadFSM, $state_ckpt_locating, $state_ckpt_authenticating,
    $state_ckpt_decompressing, $state_ckpt_remapping, $state_ckpt_resumed, $state_ckpt_failed
}
```

---

# 7. OUTPUT CONTRACTS, `--json` SCHEMAS & EXIT CODES

## 7.1 Stream Rules

| Command | `stdout` | `stderr` |
| :--- | :--- | :--- |
| `vetra run` / `exec` | the program's own stdout (untouched) | `[E#### ERR_CLI_*]`, `--time` report, checkpoint-retained note |
| `vetra debug` (REPL) | REPL output | diagnostics |
| `vetra debug --dap` | **only** DAP JSON-RPC | everything else |
| `vetra profile` | report per `--format` | warnings, progress |
| `vetra checkpoint list/inspect` | table or `--json` | diagnostics |

## 7.2 `--json` Schemas

`vetra checkpoint list --json`:

```text
{ "zone": "$boot_hot_ckpt_zone",
  "slots": [ { "id": "ck-7f3a91", "task_ns_id": 4182, "epoch": 118, "slot": "B",
               "raw_bytes": 8589934592, "compressed_bytes": 1342177280, "ratio": 6.4,
               "state": "retained", "ttl_left_secs": 20311, "src_arch": "x86_64" } ] }
```

`vetra load_from checkpoint --json`:

```text
{ "id": "ck-7f3a91", "epoch": 118, "src_arch": "x86_64", "dst_arch": "aarch64",
  "cpu_fallback": true, "dry_run": false, "task_ns_id": 4301,
  "phases_ms": { "locate": 2, "authenticate": 9, "decompress": 1840, "remap": 622 } }
```

## 7.3 Exit Codes (see architecture doc §1.2)

| Command | Exit codes | Meaning |
| :--- | :--- | :--- |
| `run` / `exec` | `0`; app status `1`..`127`; `124`; `128+signo`; `5`; `6`; `2`/`3`; engine `vm` also `65`/`66`/`67` | forwarded status, timeout, signal, `$vmem`/ECC trap, checkpoint failure, usage/manifest errors, image-launcher statuses |
| `debug` | `0`, `1`, `2` | normal end, debugger error, usage error; `--batch` returns the first failing command status |
| `profile` | `0`, `1`, `2`, `4` | success, collection failure, usage, leak/regression gate |
| `load_from checkpoint`, `checkpoint *` | `0`, `2`, `6` | success, usage, decrypt/TTL/integrity failure |

---

# 8. CROSS-LANGUAGE PARITY & MIGRATION TABLES

## 8.1 Run / Debug / Profile Commands

| Task | C / C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Build and run | `cc x.c && ./a.out` / `cmake --build . && ./app` | `java Main.java` | `python app.py` | `cargo run` | `vetra run` |
| Run prebuilt | `./app` | `java -jar app.jar` | `python -m zipapp` | `./target/release/app` | `vetra exec app` |
| Pass args | `./app -- ...` | `java Main a b` | `python app.py a b` | `cargo run -- a b` | `vetra run -- a b` |
| Resource limit | `ulimit`, cgroups | `-Xmx` | `resource.setrlimit` | `ulimit` | `--vmem-limit`, `--tier-budget` |
| Timeout | `timeout 10 ./app` | `timeout` | `subprocess timeout` | `timeout` | `--timeout=10s` |
| Debug | `gdb ./app`, `lldb` | `jdb`, IDE JDWP | `python -m pdb` | `rust-gdb`, `rust-lldb` | `vetra debug` |
| Reverse debug | `rr record/replay` | none | none | `rr` | `--ttd`, `--record-to`, `--replay` |
| Post-mortem | `gdb app core` | heap dump | `pdb.pm()` | `rust-gdb app core` | `--core`, `vetra debug --ckpt` |
| Profile CPU | `perf record`, `gprof` | JFR, async-profiler | `cProfile`, `py-spy` | `cargo flamegraph`, `perf` | `vetra profile --cpu` |
| Profile memory | `valgrind massif`, `heaptrack` | JFR, `jmap` | `tracemalloc` | `dhat` | `--alloc`, `--vmem-heatmap`, `--leaks` |
| Complexity fit | none | none | none | `criterion` regressions | `--big-o` |
| Process checkpoint/restore | `CRIU` | CRaC | `dill`/CRIU | none | `--ckpt-enable`, `vetra load_from checkpoint` |

## 8.2 Not Provided (with reason)

| Upstream feature | Status | Reason |
| :--- | :--- | :--- |
| `ptrace`-attach by raw PID for non-Vetra binaries | Not provided | `vetra debug` requires Vetra debug info and the `__dbg_ttd__`/`$async_shadow_ring` probes; foreign binaries use native debuggers |
| JVM hot-code-replace / `jdb` class redefinition | Not provided | No class loaders; use `vetra run --watch` |
| Python GIL profiler flags | Not provided | No GIL; `$translate: true` bridges are covered by the debug engine's polyglot debugger |
| Unencrypted raw core of checkpoint state | Not provided | Checkpoint plaintext never leaves `$vetra_host_ctrl`; use `vetra debug --ckpt` |

---

# 9. ERROR CODES (`CliToolError`), REGISTRY MAPPING & GAPS

## 9.1 Execution, Debug & Checkpoint CLI Error Codes (`CliToolError` members)

The members below belong to the numeric `$enum` `CliToolError` declared once in [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 6.4 (`E9248`–`E9269` classic, `E1-923000000`–`E1-923000007` overflow); the *Legacy tag* column keeps the former ordinals as documented aliases (they collide with the architecture document's own `033`..`044`, so the variant name is authoritative).

| Code | Variant | Legacy tag (alias) | Condition |
| :-- | :-- | :-- | :-- |
| `E9248` | `ERR_CLI_CKPT_BAD_TARGET` | `ERR_CLI_019` | Invalid `load_from` target (expected `checkpoint`) or missing `<ckpt_id>`; unknown `checkpoint` subcommand |
| `E9249` | `ERR_CLI_CKPT_SLOT_NOT_FOUND` | `ERR_CLI_020` | Checkpoint slot not found in `$boot_hot_ckpt_zone` or already deleted on clean finish |
| `E9250` | `ERR_CLI_CKPT_HEADER_INVALID` | `ERR_CLI_021` | Checkpoint slot/bundle header invalid: bad magic, unsupported `format_version`, or bundle signature failure |
| `E9251` | `ERR_CLI_CKPT_TTL_EXPIRED` | `ERR_CLI_022` | Checkpoint TTL (`30m..7d`) expired and auto-reaped |
| `E9252` | `ERR_CLI_CKPT_QUOTA_EXCEEDED` | `ERR_CLI_023` | Checkpoint zone quota exceeded or zone not provisioned (surfaces `E8317`) |
| `E9253` | `ERR_CLI_CKPT_AEAD_MISMATCH` | `ERR_CLI_024` | Backend AEAD authentication tag mismatch (tampered or non-Vetra-engine key) |
| `E9254` | `ERR_CLI_CKPT_IMPORT_CONFLICT` | `ERR_CLI_025` | `checkpoint import`: id collision or bundle epoch older than staged slot |
| `E9255` | `ERR_CLI_CKPT_RESTORE_CORRUPT` | `ERR_CLI_026` | Lossless 4-stage decompression or ECC/CRC32C parity verification failure (`E8312`/`E8314`) |
| `E9256` | `ERR_CLI_TTD_TRACE_INVALID` | `ERR_CLI_027` | TTD trace file (`.vttd`) invalid, truncated, or recorded on an incompatible ISA |
| `E9257` | `ERR_CLI_CKPT_MIGRATION_FAILED` | `ERR_CLI_028` | Cross-ISA / topology migration failed without `--cpu-fallback` when GPU/MPU absent |
| `E9258` | `ERR_CLI_TTD_OUT_OF_WINDOW` | `ERR_CLI_029` | TTD `goto`/`rstep` target outside the recorded window (`--ttd-window` exceeded) |
| `E9259` | `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS` | `ERR_CLI_030` | `--ckpt-ttl` outside permitted `30m`..`7d` bounds |
| `E9260` | `ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED` | `ERR_CLI_031` | `--ttl-extend` would push total TTL beyond `7d` from slot creation |
| `E9261` | `ERR_CLI_TTD_RING_UNAVAILABLE` | `ERR_CLI_032` | `vetra debug --ttd` trace ring buffer unavailable on `--profile=$baremetal` |
| `E9262` | `ERR_CLI_EXEC_BINARY_INVALID` | `ERR_CLI_033` | `vetra exec` given a stale or non-Vetra binary / supervisor spawn failure |
| `E9263` | `ERR_CLI_RUN_TARGET_AMBIGUOUS` | `ERR_CLI_034` | `vetra run` target ambiguous (several `--bin`/`--example` candidates) or not found |
| `E9264` | `ERR_CLI_BAREMETAL_NOT_RUNNABLE` | `ERR_CLI_035` | `--profile=$baremetal` cannot be run on a hosted OS |
| `E9265` | `ERR_CLI_TARGET_NO_EMULATION` | `ERR_CLI_036` | Non-native `--target` without an emulation backend |
| `E9266` | `ERR_CLI_CWD_INVALID` | `ERR_CLI_037` | `--cwd` directory does not exist or is not accessible |
| `E9267` | `ERR_CLI_CLONES_OUT_OF_RANGE` | `ERR_CLI_038` | `--clones=N` outside `1..=1024` |
| `E9268` | `ERR_CLI_COEXEC_UNKNOWN_TOKEN` | `ERR_CLI_039` | `--coexec` contains an unknown token |
| `E9269` | `ERR_CLI_TC_QOS_INVALID` | `ERR_CLI_040` | `--tc-qos` malformed or weights do not sum to `100` |
| `E1-923000000` | `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` | `ERR_CLI_041` | `--ckpt-interval` below the `250ms` engine floor |
| `E1-923000001` | `ERR_CLI_STRICT_DEVICE_ABSENT` | `ERR_CLI_042` | `--strict`: requested co-execution device class absent |
| `E1-923000002` | `ERR_CLI_STRICT_CKPT_ZONE_ABSENT` | `ERR_CLI_043` | `--strict`: `$boot_hot_ckpt_zone` not provisioned |
| `E1-923000003` | `ERR_CLI_STRICT_ECC_UNAVAILABLE` | `ERR_CLI_044` | `--strict`: requested hardware ECC not available |
| `E1-923000004` | `ERR_CLI_DEBUG_SESSION_DENIED` | `ERR_CLI_045` | `vetra debug --attach`/`--core`/`--ckpt` permission or session-open failure |
| `E1-923000005` | `ERR_CLI_PROFILE_CONFIG_INVALID` | `ERR_CLI_046` | `vetra profile` configuration error (e.g. `--big-o` without an input generator) or collection failure |
| `E1-923000006` | `ERR_CLI_RESTORE_TIMEOUT` | `ERR_CLI_047` | Restore pipeline `--timeout` expired |
| `E1-923000007` | `ERR_CLI_PRUNE_REFUSED_LIVE_SLOT` | `ERR_CLI_048` | `checkpoint prune` refused: slot belongs to a running task |

The former reservation `ERR_CLI_049`–`079` is dropped: a new condition of this command family takes the next free overflow code of `CliToolError` (`E1-923000020`, ...) through a registry change (registry §8.15).

## 9.2 Runtime Registry Codes Surfaced by These Commands

| Registry code | Name (authoritative: `error-handling-and-diagnostics.md` §8.6) | Surfaced by |
| :--- | :--- | :--- |
| `E8310` | HostSingletonCollisionError | `--vmem-host-ctrl`, `--as-task` |
| `E8311` | ClonePoolExhaustedOrFaultError | `--clones` |
| `E8312` | HardwareEccUncorrectableError | `--ecc`, `verify`, restore |
| `E8313` | CatastrophicShutdownCheckpointError | `PWR_FAIL` emergency flush |
| `E8314` | CheckpointRestoreCorruptOrIncompatibleError | restore, `verify` |
| `E8317` | ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED | `--ckpt-quota`, capture |

## 9.3 Gaps Logged (see `/root/projects/Vetra/.dmp/.oth/round2/gaps/A6.md`)

> **RESOLVED (R2-A6-01, owner decision R3)**: the `ERR_CLI_*` ids are members of the numeric `$enum` `CliToolError` (`E9230..E9269` + overflow band, Section 9.1 and the architecture document Section 6.4).

> **RESOLVED (R2-A6-02)**: the CLI default `--ckpt-interval` is now `250ms`, identical to the engine's `$ckpt_interval_ms` default and floor in `execution-engine.md` §5.10, `memory-safety.md` §10 and `std-memory-ops-and-casting-library.md`; the checkpoint is incremental (dirty-delta ping-pong), so a short cadence costs proportional to the dirty set, not the heap.

- **Reserved slots (`GAP-CLI-03`) resolved**: the previously reserved `ERR_CLI_CKPT_HEADER_INVALID`, `023`, `025`, `027`, `029`, `031` are now assigned (all checkpoint/TTD diagnostics, as the reservation required).

---

# 10. PLATFORM NOTES, TESTING & BENCHMARKS, CROSS-LINKS

## 10.1 Platform Notes

- Hardware watchpoints are limited to 4 concurrent on x86-64 (DR0..DR3); AArch64 exposes an implementation-defined `2`–`16` (`DBGWVR0..15`, count read from `ID_AA64DFR0_EL1.WRPs`); extra `--watch` flags fall back to software single-stepping and are marked `slow` in the REPL.
- GPU/MPU co-execution flags (`--coexec`) on hosts without such devices degrade to `cpus` only unless `--strict` semantics are requested by the profile (Section 1.5).
- Intel PT requires a kernel with PT perf support; on AMD/ARM hosts `--ttd-backend=auto` picks `coresight_etm` (where present) or `memory_delta`.
- Windows: `vetra debug` uses the Windows debug API (`WaitForDebugEventEx`) and CodeView/PDB; `vetra profile` uses ETW; checkpoint zone lives on a volume provisioned for `FILE_FLAG_WRITE_THROUGH`.
- Containers: `--attach` across PID namespaces requires `SYS_PTRACE`; checkpoint zones inside containers are volume-backed and subject to the container quota (`ERR_CLI_CKPT_QUOTA_EXCEEDED`).

## 10.2 Test & Benchmark Guidance

- `vetra test --vmem-ecc-inject --ckpt-roundtrip` must: start an app with `--ckpt-enable`, kill it, run `vetra load_from checkpoint`, and assert identical logical `$vmem` addresses.
- Benchmark `vetra debug --ttd` overhead with `vetra bench --iters=1000 --baseline=main`; regressions beyond the baseline threshold exit `4`.
- Debug sessions under `--dap` must emit only DAP JSON-RPC on `stdout`; all other text goes to `stderr`.

```vetra
$test: "ckpt_ttl_bounds_are_enforced" {
    assert_eq(parse_ttl_secs("29m").unwrap_err(), "ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS: --ckpt-ttl must be within 30m..7d");
    assert_eq(parse_ttl_secs("30m").unwrap(), 1800);
    assert_eq(parse_ttl_secs("7d").unwrap(), 604800);
    assert_true(parse_ttl_secs("8d").is_err());
}

$test: "tc_qos_must_sum_to_100" {
    assert_true(parse_tc_qos("60:25:15").is_ok());
    assert_true(parse_tc_qos("60:25:10").is_err());
    assert_true(parse_tc_qos("60:40").is_err());
}

$bench: "ckpt_capture_8gib_roundtrip"(iterations: 20, warmup: 2) {
    $var: slot = capture_checkpoint(synthetic_task(8 * 1024 * 1024 * 1024));
    $var: restored = restore_checkpoint(slot, true);
    black_box(restored);
}
```

- Fuzz targets: bundle header parser, `.vttd` reader, `--tier-budget` grammar, duration grammar (`30m`, `7d`, `250ms`).
- Golden tests: `checkpoint list --json` and `load_from checkpoint --json` against the Section 7.2 schemas; REPL `help` output; the DAP capability response.

## 10.3 Cross-Links

- Architecture, global flags and exit codes: [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md)
- Seal, key and VBF command reference: [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md); seal set: [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md)
- Build commands feeding `vetra run`: [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md)
- Execution engine (clones, ECC, hot checkpointing): [`execution-engine.md`](../engines/execution-engine.md)
- Debug engine (breakpoints, watchpoints, TTD, DAP): [`debug-engine.md`](../engines/debug-engine.md)
- `$vmem` safety and `E83xx` codes: [`memory-safety.md`](../engines/memory-safety.md)
- Error registry: [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)
- Profiler library: [`std-profiler-library.md`](../std/core/std-profiler-library.md)
- Test/bench commands: [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md)

---

# 11. SEALED-CODE BEHAVIOUR: VERIFICATION, DEBUG GRANTS, CHECKPOINTS, HOT RELOAD

- **NOTE**: Applies only when a protection scope is on (`--seal=internal|share|cross`, `seal.*`, `VETRA_SEAL`, or the policy floor). Every statement below is DESIGN; the authoritative semantics are in [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Sections 1 to 8 and are restated here only as CLI behaviour. Ids: `R7-SEAL-nn` belong to the seal set, `R9-CLI-nn` to the CLI integration (architecture document Section 9.3).

## 11.1 Verify Before Run

| Command | Behaviour | Rejection |
| :--- | :--- | :--- |
| `vetra run`, `vetra exec` (native wrapper, fat container, sealed `.vmar`) | V1–V15 of the seal pipeline; the signature gate (`SYNC-GATE`) opens before the first compile or execute step; the **committed artifact is executed by file descriptor** (verify and run the same bytes); with no matching machine slice the VRE rematerializes (Section 11.6) | the program is never started; exit `65` with a `SealError` (`ERR_SEAL_NOT_SEALED`, `ERR_SEAL_SIGNATURE_INVALID`, `ERR_SEAL_UNTRUSTED_SIGNER`, `ERR_SEAL_SIGNER_REVOKED`, `ERR_SEAL_SCOPE_DENIED`, ...) |
| `vetra run` with source (implicit build) | the build produces a signed or sealed output when a producer scope is on (makefile document Section 3.3.10), then the same verify-before-run applies to it | build-time sealing failure exits `1` |
| `vetra debug`, `vetra profile` | V1–V8 always; attach, read, symbols and stepping follow Section 11.3 | `ERR_SEAL_GRANT_REQUIRED` (exit `1`); a failed OS attach is `ERR_DEBUG_ATTACH_DENIED` as cause |
| `vetra load_from checkpoint` | verifies the container bound in the checkpoint header (Section 11.4) | `ERR_SEAL_MANIFEST_MISMATCH` |

Consumer options (all effective only when a scope is on; transcribed from the seal set, reference file Section 3):

| Option | Values / default | Meaning |
| :--- | :--- | :--- |
| `--seal=<list>` | `off` (default) or `internal`,`share`,`cross` | scopes enforced when loading |
| `--seal-trust=<file>` | `conf/policy/trust.yml` | alternate trust file, restrict-only |
| `--seal-revocation=<strict\|soft>` | `soft` | handling of unavailable revocation data |
| `--seal-verify-order=<strict\|streaming>` | `strict` | `streaming` starts decrypting segments while the whole-section hash completes (sections above 64 MiB) |
| `--seal-cache=<on\|off\|readonly>` | `on` | use or bypass the rematerialization cache |
| `--seal-grant=<file>` | none | debug or export grant |
| `--seal-wait=<dur>` | `30s` | wait for a concurrent rematerialization of the same input, then `ERR_SEAL_LOCK_TIMEOUT` (exit `1`) |
| `--no-rematerialize` | off | **PENDING CONVENTION (R9-CLI-05)**: never rebuild for the local OS and CPU; a container without a matching machine slice fails with `ERR_SEAL_SCOPE_DENIED` ("rematerialization disabled") instead of triggering the transaction |

There is **no option to skip verification** when a scope is on (the VVM rule: no `no-verify` flag). `vvm`/`vre` `--require-signed` is the VVM-level spelling of `--seal=internal` for images.

## 11.2 Execution Class

Verification is `ASYNC`: the CLI awaits a `$handle` for the verification pipeline; hashing and decryption of large sections stream behind prefetch, and the only `SYNC-GATE` on the path is the **signature gate** that must open before any compile or execute step. The rematerialization commit is a single atomic commit point owned by the seal agent; the CLI never blocks on it except to wait for its result (bounded by `--seal-wait` for concurrent callers).

## 11.3 Debugging, Profiling and Dumps of Sealed Code

Debugging reveals plaintext, so **a debug grant is required** unless the user is the signer or a recipient allowed by policy. Levels (seal file 6 Section 7.1):

| Level | `vetra debug` behaviour | Requires |
| :-: | :--- | :--- |
| 0 deny | refuses to launch or attach: `ERR_SEAL_GRANT_REQUIRED`, exit `1` | default for containers signed by another party |
| 1 black box | run under supervision: stdio, signals, exit status, timing, `--time`; no memory, register, symbol or stepping access; REPL commands that read state answer `redacted` | policy `debug.sealed: blackbox` |
| 2 memory on | data read/write and machine-level stepping; no `DEBUG_SYMBOLS`; code pages stay redacted (`ERR_DEBUG_REDACTED_REGION`) | grant with `memory` |
| 3 full | everything, including symbols and disassembly | grant with `symbols`, `memory`, `step` |

Rules: containers signed by the local installation key (or a key with scope `seal-self`) get level 3 by policy `seal.self_debug` (default `true`); a grant is a small signed document passed with `--seal-grant <file>` or `VETRA_SEAL_GRANT` (audience key, capabilities `attach|memory|symbols|step|export`, short validity, serial); a grant never widens VVM capabilities; same-user `--attach` to a sealed process fails with the OS error (`ERR_DEBUG_ATTACH_DENIED`) unless a level-2/3 grant lets the agent lift exactly that protection for that run; root can still attach.

| Debugger feature | Sealed-code behaviour |
| :--- | :--- |
| `--ttd`, `--record-to` | refused below level 3 (`ERR_SEAL_GRANT_REQUIRED`); recordings exclude code pages |
| `--core-on-abort`, `--core`, crash dumps | exclude code pages and the protected region by default (`crash.include_memory: none`); the dump records `container_id` and `manifest_sha256` |
| `--dap` | capabilities are reduced to the level: `readMemory`, `writeMemory`, `disassemble`, `stepBack` and symbol-bearing `stackTrace` frames are advertised only when the level allows (a denied request answers a DAP error carrying the `SealError` name); `launch` accepts `sealGrant` |
| `vetra debug --ckpt` | post-mortem on a checkpoint of sealed code needs level 2 for data and level 3 for symbols |
| `vetra profile` | **PENDING CONVENTION (R9-CLI-11)**: level 1 yields only `--time`-class counters; sampling with instruction addresses needs level 2; symbolized frames and `--flamegraph` names need level 3; below that frames are printed as `<sealed>`; `--leaks` and `--alloc` need level 2 |

## 11.4 Checkpoints of Sealed Images

| Topic | Behaviour |
| :--- | :--- |
| content | a checkpoint holds program **state**, not decrypted code pages; the code region is rebuilt from the sealed container at restore |
| binding | the header carries `container_id` and `manifest_sha256` (Section 5.2, **PENDING CONVENTION R9-CLI-08**); `vetra checkpoint inspect` prints both and never code |
| restore | verifies the same container, or a signed successor with the same `product_id`; a different container **fails closed** |
| AEAD | the checkpoint AEAD ids are unchanged (`1` AES-256-GCM, `2` XChaCha20-Poly1305); the checkpoint key is separate from the content key and the installation key |
| errors and statuses | a binding mismatch is `ERR_SEAL_MANIFEST_MISMATCH` and exits `6` (checkpoint integrity class); a tag failure stays `ERR_CLI_CKPT_AEAD_MISMATCH` (`6`); a container rejected by verification on restore is the launcher class `65`. The two outcomes stay distinct in `--json` |
| `checkpoint export` / `import` | the bundle references the container by id and hash; it never embeds code; `import` on a host without the container fails with `ERR_SEAL_NO_RECIPIENT` or `ERR_SEAL_SCOPE_DENIED` according to the cause |
| secrets | stay excluded from checkpoints unless sealed by the backend AEAD |

## 11.5 Hot Reload (`vetra run --watch`, Session Redefinition)

A reload of sealed code requires a **new** container verified through the whole pipeline, the same `product_id`, a signer permitted for the product, and a `release_counter` not below the loaded one; the new module is committed to the protected region before the entry-cell swap. The reload is atomic with respect to the swap: **failure leaves the old code running** and prints the `SealError` (the run's exit status is unaffected). With `--watch`, each rebuild is re-signed or re-sealed when a producer scope is on, using the same key reference; a missing key is `ERR_SEAL_KEYSTORE_UNAVAILABLE` for that cycle only.

## 11.6 Cross-Platform Runs Under `vetra run` / `vre run`

When a sealed container carries no machine slice for the local OS and CPU and `cross` is on, the VRE decrypts the VBF payload, rebuilds for the local target and installs the result in one all-or-nothing transaction (private staging, single commit point, crash-safe journal; cached by VBF hash, target, compiler version and policy). The CLI shows a status line per phase at `-v`, caches under `$VETRA_SEAL_DIR` (never plaintext), and offers `--seal-cache`, `--seal-wait`, `--no-rematerialize` and the commands `vetra seal materialize` / `vetra seal cache` ([`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 3). A failed rebuild leaves nothing observable: exit `65` with `ERR_SEAL_REBUILD_FAILED` (cause chain in `--json`), or `ERR_SEAL_COMMIT_FAILED` / `ERR_SEAL_JOURNAL_CORRUPT` when the transaction itself failed.

## 11.7 JIT, Profile Data and `--json`

- JIT output of sealed modules is tagged and **not persisted** (`seal.persist_code_cache: false`); profile-derived hints of sealed images are local state in the agent cache, never merged into the shared container (R7-SEAL-20).
- `--json` final record of `run`/`debug` gains an optional object when a scope is on: `"seal":{"scopes":["share"],"container_id":"<hex>","signer":"<key_id>","rematerialized":true,"cache":"hit|miss|off"}` (**PENDING CONVENTION R9-CLI-12**); it never contains key material, paths of the staging area or plaintext hashes.

```vetra
$enum: DebugLevel : u8 { Deny = 0, BlackBox = 1, Memory = 2, Full = 3 }

$fn:"debug_level"(bool self_signed, bool self_debug_policy, bool blackbox_policy, bool grant_memory, bool grant_symbols_and_step) -> DebugLevel {
    $if (self_signed && self_debug_policy) { $ret DebugLevel::Full; }
    $if (grant_memory && grant_symbols_and_step) { $ret DebugLevel::Full; }
    $if (grant_memory) { $ret DebugLevel::Memory; }
    $if (blackbox_policy) { $ret DebugLevel::BlackBox; }
    $ret DebugLevel::Deny;
}

$test: "sealed_debug_levels" {
    assert_eq(debug_level(false, true, false, false, false), DebugLevel::Deny);
    assert_eq(debug_level(false, true, true, false, false), DebugLevel::BlackBox);
    assert_eq(debug_level(false, true, false, true, false), DebugLevel::Memory);
    assert_eq(debug_level(true, true, false, false, false), DebugLevel::Full);
}
```


---

## ADDENDUM (add-only): UNIFIED COMPUTE FLAGS (PENDING OWNER CONFIRMATION)

Proposed flags for `vetra run` / `vetra exec`: `--devices=<target_id>[,...]` (restrict the device set), `--placement=auto|cpu|<target_id>` (static hint override), `--determinism=fast|reproducible|exact`, `--power-cap=<watts>`, `--decision-log=<path>`. Errors `E9900`..`E9928`. Semantics: [`../platform/vvm/32-unified-compute-and-memory-scheduler.md`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) and [`../platform/vvm/33-unified-compute-and-memory-command-routing.md`](../platform/vvm/33-unified-compute-and-memory-command-routing.md).
