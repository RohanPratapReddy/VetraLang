# VDK: DEBUGGER, PROFILER, TRACING & CHECKPOINT TOOLS (`vetra debug`, `vetra profile`, `vetra checkpoint`, `vmtool debug`)

- **NOTE**: This file describes the observation tools of the VDK: the debugger front ends (command line and Debug Adapter Protocol), time-travel debugging, the profiler, tracing, sanitizer front ends, post-mortem tools and the checkpoint tools. The normative documents are [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) ("the debug CLI document": flags, REPL commands, DAP, profile, checkpoint) and [`../../engines/debug-engine.md`](../../engines/debug-engine.md) ("the debug engine document": engine architecture, `DebugSession`, `DebugError`). The VVM side of the same tools, the **agent interface**, is [`../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](../vvm/11-debugging-profiling-and-checkpoint-interfaces.md) and is not restated here. This file **cross-references and does not redefine**.
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` and tested; **DOCUMENTED** = specified in the CLI or engine documents, not built (`vetra/cli/src/cmd_debug.vtra`, `cmd_checkpoint_load.vtra` and `vetra/platform/vvm/debugger/` do not exist); **PLATFORM** = defined by this set; **PENDING CONVENTION (R6-VDK-nn)** = see [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.
- **NOTE (two targets)**: Vetra programs run in two ways, native binaries and VVM images, and the debugger documents describe **native** debugging (hardware registers, DWARF, `ptrace`). The only debugger that exists today is the **VM monitor** `vmtool debug`, which debugs a `.vmar` image with reverse execution. The relation between the two is Section 3 and **PENDING CONVENTION R6-VDK-15**.
- **NOTE (JDK mapping)**: `vetra debug` to `jdb` and a JDWP/DAP adapter; `vetra profile` to JFR plus a profiler UI; sanitizers to none (the JDK has none); `vetra checkpoint` to CRaC.

## Table of Contents

1. [Tool Overview](#1-tool-overview)
2. [Architecture of the Debug Tools](#2-architecture-of-the-debug-tools)
3. [Debugging Native Binaries Versus VVM Images](#3-debugging-native-binaries-versus-vvm-images)
4. [`vetra debug`: Forms and Flags](#4-vetra-debug-forms-and-flags)
5. [The Interactive Command Language](#5-the-interactive-command-language)
6. [Time-Travel Debugging and Recordings](#6-time-travel-debugging-and-recordings)
7. [Protocols: DAP, Native Channel, RSP, MI](#7-protocols-dap-native-channel-rsp-mi)
8. [Post-Mortem Debugging](#8-post-mortem-debugging)
9. [The Implemented VM Monitor](#9-the-implemented-vm-monitor)
10. [Sanitizers and Memory Tools](#10-sanitizers-and-memory-tools)
11. [The Profiler](#11-the-profiler)
12. [Tracing and Telemetry](#12-tracing-and-telemetry)
13. [Checkpoint Tools](#13-checkpoint-tools)
14. [Debugger Capability Matrix](#14-debugger-capability-matrix)
15. [Security of the Tools](#15-security-of-the-tools)
16. [Diagnostics and Exit Statuses](#16-diagnostics-and-exit-statuses)
17. [Platform Notes](#17-platform-notes)
18. [Testing the Tools](#18-testing-the-tools)
19. [Pending Conventions](#19-pending-conventions)
20. [Cross-Links](#20-cross-links)

---

# 1. Tool Overview

| Tool | Role | Target | Status |
| :--- | :--- | :--- | :-: |
| `vetra debug <app>` | interactive debugger, launch | native binary or source | DOCUMENTED |
| `vetra debug --attach <PID\|TASK_NS_ID>` | attach to a running Vetra task | native, same user or `CAP_SYS_PTRACE`-equivalent | DOCUMENTED |
| `vetra debug --core <core.vcore> <binary>` | post-mortem on a core file | native | DOCUMENTED |
| `vetra debug --replay <trace.vttd>` | forward and reverse over a recording | native | DOCUMENTED |
| `vetra debug --ckpt <CKPT_ID>` | post-mortem on a retained checkpoint | native task | DOCUMENTED |
| `vetra debug --dap` | DAP server for IDEs | native | DOCUMENTED |
| `vmtool debug [run options] file.vmar\|src.vtra [args]` | VM monitor with reverse execution | VVM image or level-0 source | IMPLEMENTED |
| `vetra profile <app>` | sampling, Big-O, heatmaps, leak audit | native | DOCUMENTED |
| `vetra checkpoint {list,inspect,verify,prune,export,import,extend}` | manage hot-checkpoint slots | task checkpoints | DOCUMENTED |
| `vetra load_from checkpoint <ID>` | resume or migrate a task | task checkpoints | DOCUMENTED |
| `vmtool run --counters`, `--trace` | counters and instruction trace of the VM | VVM image | IMPLEMENTED |
| sanitizers | `--sanitize=...` at build, `--sanitizer=...` at fuzz, `vetra test --vmem-ecc-inject` | native | DOCUMENTED |

---

# 2. Architecture of the Debug Tools

The engine (debug engine document Section 1) has eleven responsibilities: symbol and relocation indexing (DWARF 5, CodeView/PDB, JIT maps), hardware and software trapping, execution control and stepping, time-travel debugging, call-stack unwinding by CFI, memory sanitization and cache snooping, concurrency-model diagnostics (SISE, SIME, MISE, MIME), traffic-controller profiling, state-machine and pipeline tracing, foreign polyglot unwinding, RTTI-assisted dynamic inspection.

| Component | Responsibility | Runs where | Class |
| :--- | :--- | :--- | :--- |
| symbol indexer | DWARF, PDB, JIT maps, forward-symbol table | debugger process | `ASYNC` background |
| trap controller | patch list, `DRn`/`DBGBVRn` slot allocator, displaced stepping, signal policy | debugger process; in-process stub for in-process mode | top half `SYNC-GATE`, rest `ASYNC` |
| execution controller | stepping state machine, stepping modes, TTD driver | debugger process | `ASYNC` |
| memory and sanitizer manager | shadow memory, quarantine, `$vmem` epoch pinning, redaction | target (shadow) and debugger (policy) | `ASYNC`; redaction zeroization `SYNC-GATE` |
| protocol front ends | DAP, RSP, MI, native channel | debugger process | `ASYNC` |
| telemetry plane | PMU rings, `$tc`/`__pipeline__` probes, `$spec_predict` metrics | target and debugger | `ASYNC` via `$intr`, `$intr_cycle` |

Out-of-process debugging is the default; an in-process agent (`$std::debug::agent`, about 40 KiB) is the fallback for sandboxed or `seccomp`-restricted `$release` targets and for bare metal; both expose the same `DebugSession` API and differ only in `ServerCaps`. The lifecycle is `launch|attach|open_core`, `negotiate`, configure (breakpoints, watchpoints, exception filters), `arm_all`, `resume`, then stop, inspect, resume or step, and `detach|terminate`; the target is never left patched (detach, including a debugger crash, removes all patches first). Debugger errors never terminate the target; `$vmem` faults are delivered as stop events with the registry code (`E8301`, `E8316`), not as `DebugError`.

The `DebugSession` API (debug engine document Section 24) has the operations: `launch`, `attach`, `open_core`, `set_breakpoint`, `clear_breakpoint`, `arm_hw_watchpoint`, `set_watchpoint`, `arm_all`, `resume`, `step`, `interrupt`, `reverse_continue`, `rewind_step`, `stack`, `regs`, `read_mem` (logical addresses only), `write_mem`, `eval`, `dump_core`, `detach`. The error enum is `DebugError` (`E9400..E9439`); examples of its variants named in the engine document: `ERR_DEBUG_HW_SLOTS_EXHAUSTED`, `ERR_DEBUG_WATCH_UNALIGNED`, `ERR_DEBUG_TARGET_RUNNING`.

---

# 3. Debugging Native Binaries Versus VVM Images

| Aspect | Native binary (`vetra debug`) | VVM image (`vmtool debug`) |
| :--- | :--- | :--- |
| symbols | DWARF 5 or CodeView/PDB; split `.dwo`/`.dwp`; `--symbols <dir>` | `LINES` section (with `HAS_DEBUG`), `FUNCS` names |
| stop mechanism | `INT3` (`0xCC`) on x86-64, `BRK #0` (`0xD4200000`) on AArch64; hardware breakpoints | safepoint poll: `vm_poll` ends the run loop with `RS_PAUSED`; machine stays resumable |
| watch | hardware watchpoints (`DR0..DR3` on x86-64, up to 2 to 16 on AArch64), software fallback marked `slow` | `watch vN`: register of the current frame changes |
| reverse | TTD with `--ttd`, Intel PT, CoreSight ETM or `memory_delta` | deterministic replay: restart and run to an earlier step with native results from a bounded log |
| frames | CFI (`.eh_frame`), frame-pointerless | machine frames |
| language of expressions | the Vetra expression grammar (`$vec`, `$mat`, `Option[T]`, `Result[T, E]`) | registers `vN`, memory words and bytes |
| status | DOCUMENTED | IMPLEMENTED |

The debug CLI document is explicit that `vetra debug` "requires Vetra debug info and the `__dbg_ttd__`/`$async_shadow_ring` probes; foreign binaries use native debuggers" (Section 8.2 there). It defines no debug path for a `.vmar` image: a VM image is debugged through the agent interface of the VVM, whose event set is R6-VVM-10, and an adapter from `vetra debug` to that interface (so one command debugs both) is **PENDING CONVENTION R6-VDK-15**. Until then: native programs use `vetra debug`, VM images use `vmtool debug` (later `vvm debug`).

---

# 4. `vetra debug`: Forms and Flags

```text
vetra debug <app.vtra | app_bin> [FLAGS] [-- APP_ARGS...]
vetra debug --attach <PID | TASK_NS_ID> [FLAGS]
vetra debug --core <core.vcore> <app_bin> [FLAGS]
vetra debug --replay <trace.vttd> [FLAGS]
```

The flag table is the debug CLI document Section 2.1. Grouped:

| Group | Flags |
| :--- | :--- |
| time travel | `--ttd`, `--record-to <trace.vttd>`, `--replay`, `--ttd-backend=<intel_pt\|coresight_etm\|memory_delta\|auto>`, `--ttd-snapshot-interval=<dur>` (default `100ms`), `--ttd-window=<size>` (default `4G`) |
| initial stops | `--break <fn\|file:line>`, `--tbreak`, `--watch <var\|addr>[,len=N][,access=w\|r\|rw]`, `--catch <panic\|recover\|intr:VEC\|error:E####>` |
| inspection | `--stmac-trace`, `--vmem-inspect`, `--deadlock-check` |
| protocol | `--dap`, `--dap-port <N>` (binds `127.0.0.1` only, never a non-loopback address) |
| multi-handle | `--stepping=<freeze_all\|independent>` |
| symbols and paths | `--source-map FROM=TO`, `--symbols <dir>` |
| scripting | `--init <script.vdbg>` (default `~/.vetra/init.vdbg`), `--batch` |

Execution class: `ASYNC`; the debugger never stops the supervisor; stop events are `$intr` deliveries into the REPL or DAP loop, and target-side probes use the lock-free `$async_shadow_ring` model (zero target-thread pauses unless a breakpoint is hit). The only `SYNC-GATE` is committing a hardware breakpoint or watchpoint register set.

---

# 5. The Interactive Command Language

Commands accept unambiguous prefixes; a blank line repeats the last stepping command (debug CLI document Section 2.2).

## 5.1 Running and stepping

| Command | Action | gdb, lldb, pdb, jdb equivalent |
| :--- | :--- | :--- |
| `run [ARGS]`, `start` | launch (or relaunch); `start` stops at `$main` entry | `run`, `start` |
| `step`, `next`, `cont` | step into, over, continue | same |
| `stepi`, `nexti` | one machine instruction, with or without descending into calls | same |
| `finish` | until the frame returns, prints the value | `finish` |
| `until <loc>`, `advance <loc>` | run to a location in the frame or anywhere | same |
| `return [VAL]`, `jump <loc>` | pop a frame, resume elsewhere (unsafe; requires `--unsafe-debug`) | same |
| `kill`, `quit` | terminate target, leave debugger | same |
| `rstep`, `rnext`, `rfinish`, `rstepi`, `rcont` | reverse versions (`--ttd` only) | reverse commands of gdb and `rr` |
| `ttd goto <cycles\|timestamp\|event#N>`, `ttd when`, `ttd checkpoint [NAME]`, `ttd restart NAME`, `ttd save <trace.vttd>` | position in the recording | `rr when`, WinDbg `!tt` |

## 5.2 Breakpoints, watchpoints, catchpoints

| Command | Action |
| :--- | :--- |
| `break <fn\|file:line\|*ADDR>`, `tbreak`, `hbreak` | software or hardware breakpoint |
| `break ... if <expr>` | conditional; the condition compiles to an in-process JIT stub (no kernel round trip when false) |
| `ignore`, `condition`, `enable`, `disable`, `delete <N\|all>`, `info breakpoints` | manage the table |
| `watch`, `rwatch`, `awatch` | write, read, access watchpoints (lengths `1/2/4/8`) |
| `catch panic\|recover\|intr <VEC>\|error <E####>` | event catchpoints |
| `commands <N> ... end` | action list (`pause`, `log`, `snapshot`, `trigger_telemetry`) |

## 5.3 Inspecting state

| Command | Action |
| :--- | :--- |
| `bt [N] [full]`, `frame`, `up`, `down` | call stack by CFI; `full` adds locals |
| `info locals\|args\|regs [--vec]\|sharedlibs` | frame data, registers (`ZMM`, `V`, `TMM` with `--vec`), loaded modules |
| `print`, `print/x`, `x/<n><fmt> <addr>`, `ptype`, `whatis`, `set var <lhs> <- <expr>`, `display` | evaluation with the Vetra expression grammar; assignment uses `<-` |
| `list`, `disassemble [/s] [fn]`, `info line\|symbol\|address` | source and code |
| `stmac list`, `stmac history <id>`, `stmac trace <on\|off> [id]` | live `$stmac` and transition history |
| `vmem map`, `vmem tier <0..5>`, `vmem addr <LOGICAL_ADDR>` | `$vmem` tier allocations, dedup ratio, ECC counters, logical-to-backend resolution (read-only) |
| `routines`, `chans`, `handles`, `handle <name>` | routines, channels with backpressure, execution handles |
| `tc queues`, `tc heatmap` | `$tc` depth per `$p0`, `$p1`, `$p2`, steals, watermark stalls |
| `pl peek <name>` | pipeline stage peeking for `$pl` streams |
| `info sanitizers`, `deadlock`, `checkpoint status` | sanitizer state, wait-for-graph detector, checkpoint status |
| `source <script.vdbg>`, `define <name> ... end` | scripting |

## 5.4 Concurrency-model inspectors

The debug engine document Sections 6 to 9 add dedicated inspectors for the four models (SISE, SIME, MISE, MIME), traffic-controller queue and congestion profiling, state-machine guard evaluation and numerical-solver stability inspectors, pipeline stream peeking and async acknowledgment tracing, and the polyglot bridge debugger (cross-boundary unwinding, Python GIL contention profiling, DLPack pointer validation). They are reachable through the commands above and the `vetra/*` DAP extensions; none is built.

---

# 6. Time-Travel Debugging and Recordings

| Item | Rule (debug CLI document Section 2, engine document Section 3) |
| :--- | :--- |
| recording | non-deterministic event log plus periodic memory snapshots; ring of `--ttd-window` (default `4G`) in `$vmem` (`$tier2_dram`, spilling to `$tier5_storage`); oldest history dropped when full |
| backends | `intel_pt`, `coresight_etm`, `memory_delta` (software); `auto` picks CoreSight where present on non-Intel hosts, else `memory_delta` |
| requirement | the `__dbg_ttd__` trace ring; on `--profile=$baremetal` it is unavailable (`ERR_CLI_TTD_RING_UNAVAILABLE`, `E9261`, exit `6`) |
| positions | cycles, timestamp, event number; a position outside the window is `ERR_CLI_TTD_OUT_OF_WINDOW` (`E9258`); an invalid or incompatible file is `ERR_CLI_TTD_TRACE_INVALID` (`E9256`) |
| files | `.vttd`; saved with `ttd save` or `--record-to`; opened read-only with `--replay` (forward and reverse) |
| cost | reverse-step latency bounded by `--ttd-snapshot-interval`; benchmark `vetra debug --ttd` overhead with `vetra bench --baseline` |

---

# 7. Protocols: DAP, Native Channel, RSP, MI

| Protocol | Role | Transport | Status in the design |
| :--- | :--- | :--- | :--- |
| native session channel | full fidelity (TTD, `$vmem`, `$tc`, `$stmac`, Ring-0 telemetry) | length-prefixed CBOR frames over unix socket, TCP or `$chan` | primary |
| DAP 1.x | IDEs (VS Code, Zed, Neovim `nvim-dap`, JetBrains) | JSON over stdio or TCP with `Content-Length` framing | supported with `vetra/*` extensions |
| GDB RSP | `gdb`, `lldb` (`gdb-remote`), `rr`-style tools, OpenOCD, probe-rs hosts | TCP, serial, unix socket | compat stub: architectural state only, no `$vmem` or TTD extensions |
| GDB/MI 3 | legacy front ends | stdin and stdout text | translator only (`vetra debug --interpreter=mi3`; flag appears in the engine document, not in the CLI document) |

## 7.1 DAP (`--dap`)

The process speaks DAP framing on `stdout` and `stdin`; all other text goes to `stderr`. Supported requests (debug CLI document Section 2.4): `initialize`, `launch` (mirroring `vetra debug` flags: `program`, `args`, `cwd`, `env`, `profile`, `ttd`), `attach`, `disconnect`, `terminate`, `setBreakpoints` (hit conditions, log points, conditions), `setFunctionBreakpoints`, `setInstructionBreakpoints`, `setExceptionBreakpoints` (filters `panic`, `recover`, `error-code`, `intr`), `setDataBreakpoints` and `dataBreakpointInfo` (hardware watchpoints; overflow falls back to software single-step marked `slow`), `continue`, `next`, `stepIn`, `stepOut`, `pause`, `stepBack` and `reverseContinue` (advertised as `supportsStepBack` only with `--ttd` or `--replay`), `goto` and `gotoTargets`, `threads`, `stackTrace`, `scopes`, `variables`, `evaluate`, `setVariable`, `setExpression`, `readMemory`, `writeMemory` (logical `$vmem` addresses), `disassemble`, `completions`, `source`, `loadedSources`, `modules`, `restart`.

Custom requests advertised under `capabilities.vetra`: `vetra/stmacHistory`, `vetra/vmemMap`, `vetra/routines`, `vetra/tcQueues`, `vetra/checkpointStatus`, with the same data as the REPL commands. Exception filters of the engine document: `panic`, `panic_unwinding`, `signal:<name>`, `vmem_fault`, `e<NNNN>` (a filter such as `e8301` breaks when an error with that registry code is constructed).

---

# 8. Post-Mortem Debugging

| Source | Command | Notes |
| :--- | :--- | :--- |
| core file | `vetra debug --core <core.vcore> <app_bin>` | the file is written by the Vetra runtime on abort (`vetra run --core-on-abort`) |
| retained checkpoint | `vetra debug --ckpt <CKPT_ID>` | the decrypted state is loaded **inside the host controller** and memory and register reads are served through the debug protocol; the key never leaves `$vetra_host_ctrl`; no plaintext core of checkpoint state is provided |
| crash with `--ckpt-enable` | the supervisor prints `checkpoint retained: <CKPT_ID> (ttl <dur>)` | resume with `vetra load_from checkpoint` or inspect with `--ckpt` |

---

# 9. The Implemented VM Monitor

Source: `vetra/platform/vvm/interpreter/monitor.vtra`; specification `docs/.vetra/platform/vvm/interpreter/spec/debugger.md`. Described from the VVM side in [`../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](../vvm/11-debugging-profiling-and-checkpoint-interfaces.md) Section 4; the summary here is the VDK tool view.

```text
vmtool debug [run options] [--stdin FILE] [--replay-steps N] file.vmar|src.vtra [args...]
```

A `.vtra` source is compiled first (level 0), a container is loaded, both are verified, and commands are read from standard input one per line until `quit` or end of input. Every command is echoed after the prompt `vdb> ` so a transcript explains itself; output (including the program's own writes) goes to standard output, unbuffered and in order. Defaults: arena 32 MiB, stack 8 MiB.

| Command | Meaning |
| :--- | :--- |
| `break FUNCTION [PC]`, `break line N`, `delete [ID]`, `breakpoints` | breakpoints at an entry, a word of a function, or the first code of a source line |
| `run`, `continue` (`c`) | run to a breakpoint, watch change, exit or trap |
| `stepi [N]`, `step`, `next`, `finish` | N instructions; to another source line (into calls); likewise over calls; until return (prints the value) |
| `watch vN`, `unwatch` | stop when register N of the current frame changes (or the frame ends) |
| `rstepi [N]`, `rstep`, `rcontinue`, `goto STEP` | reverse execution |
| `bt`, `frame N`, `up`, `down`, `regs [FIRST [COUNT]]`, `print vN` | frames and registers |
| `x ADDRESS [COUNT]`, `xb ADDRESS [COUNT]` | guest memory as 8-byte words or bytes |
| `disasm [N]`, `counters`, `info`, `stack`, `help` | listing, invocation and back-edge counters, state |

A stop prints `stopped: <reason>`, the location (`function pc=<word> line=<n> step=<n>`) and the next instruction (`=>`). Reasons: breakpoint N, step, finish, watch, program exited with status N, program trapped, reverse, start of execution.

Reverse execution: the machine records the results of the host natives (open, read, write, close, with the bytes a read delivered) in a bounded log; a reverse command restarts the machine (same arena, registers, frames, arguments) and runs it again to the earlier step; natives return the logged results without touching the host, so output is not repeated and input is not consumed twice; running forward again replays up to the previous frontier and goes live. Machine support: `vm_step` is the step hook; every function entry (`SAFEPOINT`) and loop head (`OSR_ENTRY`) calls `vm_poll`, which counts the poll and ends the run loop with `RS_PAUSED` when `cpu.pending` is set; counters per function (invocations, taken back edges) are printed by `vmtool run --counters` and by the monitor's `counters`.

Gap to the native debugger: no `$stmac`, `$vmem`, routine or `$tc` inspection exists in the monitor (the integer profile has none of those objects); no DAP front end; no conditional breakpoints; no hardware watch.

---

# 10. Sanitizers and Memory Tools

Selected at build with `--sanitize=<list>` or at fuzz time with `--sanitizer`; each is a VIR instrumentation pass plus a runtime library in `$std::testing::sanitize` (testing document Section 14; debug engine document Section 5).

| Sanitizer | Detects | Overhead | Notes |
| :--- | :--- | :--- | :--- |
| `address` (`$asan`) | out-of-bounds, use-after-free, double free, use-after-scope | about 2x time, 2 to 3x memory | shadow memory 1 byte per 8, redzones around `$vmem` slab objects, quarantine; default in `dev` |
| `undefined` (`$ubsan`) | signed overflow beyond `$overflow_checks`, shifts, misaligned access, invalid enum or `bool`, `$unreachable` reached | about 1.2x | combines with `address` |
| `thread` (`$tsan`) | data races across routines (vector clocks over routines, not OS threads) | 5 to 15x | not with `address` (`ERR_CLI_BAD_CODEGEN_OPTION`) |
| `memory` (`$msan`) | uninitialized reads | about 3x | origin tracking; requires instrumented dependencies |
| `leak` | unreachable live `$vmem` allocations at exit | exit-time only | part of `address` on Linux |
| `vmem` | tier and ownership violations (`E8301`..`E8317`, allocated-space violation `E8316`) | about 1.3x | page-table and tag checks, ECC fault injection |
| `cfi` | indirect-call and `dyn Trait` vtable misuse | about 1.05x | |
| `shadow-stack` | return-address overwrite | about 1% | CET on x86-64, PAC/BTI on AArch64 |
| `hwaddress`, `memtag` | tag-based memory errors | about 1.1x, 1.05x | AArch64 TBI and MTE |

Reports are structured diagnostics (`--error-format=json`) with the sanitizer id, access kind, size, the `$vmem` tier of the address, and allocation and free stack traces. A sanitizer report is a test failure (exit `4`) except `vmem` ECC traps in a test process, which exit `5`. In the debugger: `info sanitizers`, `vmem map`, and the persistent heap arena and leak analyzer (engine document Section 5.3).

The memory-safety checks that belong to the *compiler* (borrow checker `E0382`, `E0502`, bounds proofs) are in [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) Section 3.2; the runtime `$vmem` safety in [`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](../vvm/6-memory-model-vmem-heap-stacks-and-safety.md).

---

# 11. The Profiler

```text
vetra profile <app.vtra | app_bin> [MODE FLAGS] [OUTPUT FLAGS] [-- APP_ARGS...]
```

Execution class: `ASYNC`; collection runs in a background collector; hot-path sample recording writes into thread-local `$tier0_cache` SPSC rings with under 12 ns per span (`std-profiler-library.md`).

| Mode flag | Default | Meaning |
| :--- | :--- | :--- |
| `--cpu` | on | sampling CPU profile at `--sample-hz` (default `99`); PMU `cycles` with TSC fallback |
| `--pmu=<ev,...>` | `cycles,instructions` | hardware counters (`cache-misses`, `branch-misses`, `stalled-cycles-frontend`, ...) |
| `--gpu` | off | GPU kernel timeline and occupancy (CUPTI or ROCm profiler runtime; absent runtime is a configuration error) |
| `--big-o` | off | sub-sampling Big-O extrapolation per `$fn` by a geometric-doubling input sweep; needs `$@bench_input` or `--big-o-fn=<name>`, else `ERR_CLI_PROFILE_CONFIG_INVALID` (`E1-923000005`) |
| `--vmem-heatmap` | off | tier 0..5 residency over time |
| `--tc-heatmap` | off | `$tc` queue depths, steals, watermark stalls |
| `--leaks[=fail]` | off | memory and VRAM leak audit; `=fail` exits `4` when leaked bytes are above zero |
| `--alloc` | off | allocation-site profile (bytes, count, lifetime histogram, tier) |
| `--duration`, `--inherit`/`--no-inherit` | until exit; `--inherit` | stop early; include child tasks and clones |
| `--compare=<baseline.vprof>` | none | diff against a profile; regressions above `--threshold` (default `5%`) exit `4` |

Outputs: `--flamegraph=out.svg`, `--folded=out.txt` (for external flame tools), `--trace=chrome:out.json` or `perfetto:out.pftrace`, `--tensorboard=<dir>`, `--format=<text|json>` on `stdout`, `-o <report.vprof>` (native binary profile, re-openable with `vetra profile --open`).

Contracts: profiling never changes program semantics; with `$release` inlining, samples are attributed to the outermost non-inlined `$fn`; the measured overhead budget is under 2% at 99 Hz; when PMU access is denied the profiler falls back to wall-clock TSC sampling and prints `ERR_PROF_PMU_PERMISSION_DENIED` as a warning (fatal only with `--strict`). The profiler error enum is `ProfilerError` (`E11000..E11005`, `std-profiler-library.md` Section 15.1): `ERR_PROF_PMU_PERMISSION_DENIED`, `ERR_PROF_SESSION_ALREADY_ACTIVE`, `ERR_PROF_INSUFFICIENT_SAMPLES_FOR_FIT`, and the leak, trace-write and GPU-runtime variants. The library API (`$std::profiler::profile_code`, `detect_leaks`, `export_report`) is the programmatic form of the same tool, used for CI gates.

## 11.1 Profiling the VVM

Today: counters (`vmtool run --counters`) and the instruction trace (`vmtool run --trace`, bounded by `--trace-limit`). Designed: sampling by PMU overflow (the VVM set cites 997 Hz in the debug engine and 99 Hz in `vetra profile`: a documented inconsistency), allocation profiling sampled 1 per 512 KiB, lock and channel contention spans, coverage; JIT tier events and inlining trees for `jit:<id>` modules. The JDK analogue is JFR plus JMC; the VDK front end for VM images is **PENDING CONVENTION R6-VDK-15**.

---

# 12. Tracing and Telemetry

| Facility | Where | Notes |
| :--- | :--- | :--- |
| instruction trace | `vmtool run --trace --trace-limit N` | line format `trace step=<n> fn=<id> pc=...` (IMPLEMENTED) |
| compile-phase timings | `vetrac ... --timings=html\|json` | per-phase (parse, resolve, check, borrow, mono, VIR passes, codegen, link) |
| build timings | `vetra make --timings=html\|json` | per-rule start, finish, lane id, critical path, cache-hit flag |
| time, memory, tier peaks | `vetra run --time` | wall, user, system time, peak RSS, per-tier `$vmem` peak, `$tc` queue high-water marks |
| log filter | `VETRA_LOG=error\|warn\|info\|debug\|trace` or per module `vetra::pkg=debug` | `RUST_LOG`-style |
| panic detail | `VETRA_BACKTRACE=0\|1\|full` | `RUST_BACKTRACE`-style |
| state-machine trace | `--stmac-trace`, `stmac trace` | transition tracing |
| pipeline trace | `pl peek` | `$pl` stage peeking |
| `$tc`, bus, DMA | `tc queues`, `tc heatmap` | congestion profiling |
| hooks | `$std::hooks` with `HookRegistry` | PENDING `R2-DBG-15` |

---

# 13. Checkpoint Tools

## 13.1 `vetra load_from checkpoint`

```text
vetra load_from checkpoint <CKPT_ID | SLOT_PATH> [FLAGS] [-- NEW_APP_ARGS...]
```

Resumes an interrupted or crashed execution, or migrates a running task across hardware, from the single-slot, lossless hypercompressed, backend-AEAD-encrypted hot checkpoint in `$boot_hot_ckpt_zone`. Execution class `ASYNC` for locate, authenticate, decompress, remap, resume (returns `$handle[TaskNsId]`); the slot-header read and the plaintext zeroization of staging buffers after remap are `SYNC-GATE`.

| Flag | Behaviour |
| :--- | :--- |
| `--verify-ecc` (default `true`) | AEAD tag (`AES-256-GCM` or `XChaCha20-Poly1305`) plus CRC32C and SECDED parity before decompression |
| `--target-arch=<auto\|x86_64\|aarch64>` | portable cross-ISA migration by canonical VIR frame remapping |
| `--migrate-host` | rebind `$vmem`, `$tc` rings and `$process` descriptors to a new host topology |
| `--cpu-fallback` | resume GPU or MPU state on CPU AVX-512 or NEON lanes |
| `--ttl-extend=<dur>` | extend retention; total age from creation cannot exceed `7d` |
| `--dry-run`, `--keep`, `--rebind-env`, `--as-task <NS_ID>`, `--timeout=<dur>` (default `5m`), `--json` | as named |

Remap rules: same ISA and device set is a pure re-attach; same ISA with different GPU or RAM sizes needs `--migrate-host` (logical addresses invariant, `__addr_trans_table__` backing rebuilt); different ISA needs `--target-arch`, registers rebuilt from `__vm_osr_map__` frame descriptors and vector state re-materialized at the narrowest common width; a missing device class without `--cpu-fallback` is `ERR_CLI_CKPT_MIGRATION_FAILED` (`E9257`). The restore machine is `$CheckpointLoadFSM`: `locating`, `authenticating`, `decompressing`, `remapping`, `resumed`, `failed`.

## 13.2 `vetra checkpoint`

| Subcommand | Class | Reads plaintext | Notes |
| :--- | :--- | :-: | :--- |
| `list [--zone] [--json] [--all-users]` | `ASYNC` | no | columns `ID`, `TASK`, `EPOCH`, `SLOT`, `RAW`, `COMPRESSED`, `RATIO`, `TTL-LEFT`, `STATE` (`live`, `retained`, `expired`) |
| `inspect <ID> [--raw]` | `ASYNC` | no | the sealed header only |
| `verify <ID>` | `ASYNC` | inside the host controller | AEAD then full four-stage decompression to a discard sink; reports the first bad block |
| `prune [--expired-only \| --id=ID] [--yes]` | `SYNC-GATE` for the final wipe | no | refuses live slots (`ERR_CLI_PRUNE_REFUSED_LIVE_SLOT`, `E1-923000007`) |
| `export <ID> -o <bundle.vckpt> [--to-host]` | `ASYNC` | inside the host controller | re-wrap under a transfer key; useless without the destination host key |
| `import <bundle.vckpt>` | `ASYNC` | inside the host controller | validates header, signature, epoch; collision is `ERR_CLI_CKPT_IMPORT_CONFLICT` (`E9254`) |
| `extend <ID> <dur>` | `ASYNC` | no | rewrites only the sealed `ttl_secs` field and root |

## 13.3 Format summary

Slot layout: a 4 KiB slot-pair root (epoch of each slot and a one-byte active selector), then slot A and slot B per `task_namespace_id`; a capture writes the inactive slot completely, issues a strict durability fence (`O_DIRECT` and `FUA`), then flips the selector with one atomic 64-bit commit. Slot: sealed header (512 B), frame table, compressed state blocks, AEAD tag (16 B). Header fields shown by `inspect`: magic `0x56455452_41434B50` (`VETRACKP`), format version, slot, epoch, task id, creation time, `ttl_secs` (`1800..604800`), AEAD algorithm, source architecture, raw and compressed bytes, block count, tier mask, GPU and MPU state flags, state-machine and process counts, exit reason (periodic, `PWR_FAIL` flush, ECC DUE, signal, panic). Four lossless stages: stack pre-trim with zero run-length, `Origin +- Delta` deduplication, byte-shuffle and XOR-stride, dictionary Zstd/FSE. Bundle `.vckpt`: `[bundle header | wrapped data-encryption key | slot payload | signature]`.

## 13.4 TTL and deletion

| Event | Result |
| :--- | :--- |
| clean exit | immediate zeroization and `TRIM`, no TTL |
| fault or interrupt exit | retained for `--ckpt-ttl` (default `24h`, range `30m..7d`; outside is `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS`, `E9259`) |
| expiry | auto-reaped; restore of a reaped id is `ERR_CLI_CKPT_TTL_EXPIRED` (`E9251`) |
| extension | `--ttl-extend` or `checkpoint extend`; total age bounded by `7d` (`ERR_CLI_CKPT_TTL_EXTEND_EXCEEDED`, `E9260`) |
| cadence | `--ckpt-interval` default and floor `250ms` (below it `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR`, `E1-923000000`); plus a 5 to 20 ms emergency flush on `PWR_FAIL` |
| quota | `--ckpt-quota`; overflow `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` (`E8317`), CLI `ERR_CLI_CKPT_QUOTA_EXCEEDED` (`E9252`) |

Registry codes surfaced: `E8310` (`HostSingletonCollisionError`), `E8311` (`ClonePoolExhaustedOrFaultError`), `E8312` (`HardwareEccUncorrectableError`), `E8313` (`CatastrophicShutdownCheckpointError`), `E8314` (`CheckpointRestoreCorruptOrIncompatibleError`), `E8317`.

## 13.5 Status

DOCUMENTED. The only checkpoint-related machinery that exists is the VM's restartable run loop (`vm_restart`) used for reverse execution; no zone, no encryption, no migration. The VVM-side contribution (ISA-neutral OSR map plus register snapshot) is DESIGN in the VVM set.

---

# 14. Debugger Capability Matrix

(from the debug CLI document Section 2.3)

| Capability | `vetra debug` | gdb, lldb | pdb | jdb | rr | Delve |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| forward step, next, continue | yes | yes | yes | yes | via gdb | yes |
| reverse execution | `rstep`, `rcont` with `--ttd` | needs recording | no | no | native | no |
| hardware watchpoints | `--watch` | yes | no | field watch | via gdb | yes |
| state-machine introspection | `stmac list`, `history` | no | no | no | no | no |
| unified memory inspection | `vmem map`, `vmem tier` | `info proc mappings` | no | heap tools | no | no |
| routine view | `routines`, `chans` | no | no | `threads` | no | `goroutines` |
| record and replay | `--record-to`, `--replay` | `record full` (limited) | no | no | yes | no |
| post-mortem core | `--core` | yes | `pdb.pm()` | no | yes | yes |
| attach | `--attach` | yes | no | `attach` | no | `attach` |
| IDE protocol | `--dap` | MI and DAP adapters | debugpy | JDWP | gdb remote | DAP |
| expression evaluation | Vetra grammar | C, C++, Rust | Python | Java | via gdb | Go |

Not provided (debug CLI document Section 8.2): attach by raw PID to non-Vetra binaries; JVM hot-code-replace and class redefinition (use `vetra run --watch`); Python GIL profiler flags (the polyglot debugger covers `$translate: true` bridges); an unencrypted raw core of checkpoint state.

---

# 15. Security of the Tools

| Rule | Statement |
| :--- | :--- |
| attach | requires the same user or a `CAP_SYS_PTRACE`-equivalent capability; else `ERR_CLI_DEBUG_SESSION_DENIED` (`E1-923000004`); attach across PID namespaces in containers requires `SYS_PTRACE` |
| `return`, `jump`, `set var` on compiled frames | unsafe; need `--unsafe-debug` |
| DAP socket | `--dap-port` binds `127.0.0.1` only |
| secrets | attach to targets using `$tier1_secure_sram` or `__vetragot__` requires the elevated debug capability; the engine redacts secret-bearing memory in dumps |
| checkpoints | plaintext never leaves `$vetra_host_ctrl`; `export` re-wraps under a transfer key |
| capabilities | "attach never widens capabilities" (platform contract, [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) Section 4); VVM view in [`../vvm/10-security-sandboxing-and-capabilities.md`](../vvm/10-security-sandboxing-and-capabilities.md) |
| detach | never leaves the target patched |

---

# 16. Diagnostics and Exit Statuses

| Command | Exit statuses | Notes |
| :--- | :--- | :--- |
| `vetra run`, `exec` (debug CLI document) | `0`; app status `1..127`; `124`; `128+signo`; `5`; `6`; `2`/`3` | forwarded status, timeout, signal, `$vmem` or ECC trap, checkpoint failure, usage or manifest errors |
| `vetra debug` | `0`, `1`, `2` | `--batch` returns the first failing command status |
| `vetra profile` | `0`, `1`, `2`, `4` | leak or regression gate is `4` |
| `vetra load_from checkpoint`, `checkpoint *` | `0`, `2`, `6` | usage; decrypt, TTL or integrity failure |
| `vmtool debug` | as `vmtool` | `0`; `65`, `66`, `67` from the loader; a trap in the debuggee ends the session with `stopped: program trapped` |

`CliToolError` entries for these tools: `E9248`..`E9261` (checkpoint and TTD, exit `6`), `E9262`..`E9269` (run and exec), `E1-923000000`..`E1-923000007` (strict mode, debug session, profile configuration, restore timeout, prune). The authoritative table is [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 6.4.

---

# 17. Platform Notes

| Topic | Rule (debug CLI document Section 10.1) |
| :--- | :--- |
| hardware watchpoints | 4 on x86-64 (`DR0..DR3`); AArch64 implementation-defined 2 to 16 (`ID_AA64DFR0_EL1.WRPs`); extra `--watch` flags fall back to software single-step, marked `slow` |
| TTD backend | Intel PT needs kernel PT perf support; on AMD and ARM `--ttd-backend=auto` picks CoreSight ETM or `memory_delta` |
| Windows | Windows debug API (`WaitForDebugEventEx`), CodeView and PDB; profiler uses ETW; checkpoint zone on a volume provisioned for `FILE_FLAG_WRITE_THROUGH` |
| containers | `--attach` across PID namespaces requires `SYS_PTRACE`; checkpoint zones are volume-backed and subject to the container quota |
| GPU and MPU | `--coexec` without such devices degrades to CPU only unless `--strict`; device tests are marked ignored without hardware |

---

# 18. Testing the Tools

| Test | Intent |
| :--- | :--- |
| `vetra test --vmem-ecc-inject --ckpt-roundtrip` | start an app with `--ckpt-enable`, kill it, run `load_from checkpoint`, assert identical logical `$vmem` addresses |
| TTD overhead | benchmark `vetra debug --ttd` with `vetra bench --iters=1000 --baseline=main`; a regression above the baseline exits `4` |
| DAP | a session under `--dap` emits only DAP JSON-RPC on `stdout` |
| goldens | `checkpoint list --json` and `load_from checkpoint --json` against their schemas; REPL `help`; the DAP capability response |
| fuzz targets | bundle header parser, `.vttd` reader, `--tier-budget` grammar, duration grammar (`30m`, `7d`, `250ms`) |
| implemented | `tests/platform/vvm/interpreter/debugger` layer: transcripts of `vmtool debug` sessions compared with expected output; determinism and reverse-execution cases |

---

# 19. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-15 | one debug and profile front end for native binaries and VVM images, and its adapter to the VVM agent interface |
| R6-VDK-13 | editor integration beyond DAP |

Inherited: `R6-VVM-10` (agent interface events and naming), `R6-VVM-11` (profile data persistence), `R2-DBG-15` (hooks library completions).

---

# 20. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`8-test-benchmark-and-fuzz-tools.md`](8-test-benchmark-and-fuzz-tools.md) · [`11-development-workflow-and-editor-integration.md`](11-development-workflow-and-editor-integration.md) · [`../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](../vvm/11-debugging-profiling-and-checkpoint-interfaces.md) · [`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](../vvm/6-memory-model-vmem-heap-stacks-and-safety.md) · [`../../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../../std/core/std-profiler-library.md`](../../std/core/std-profiler-library.md) · [`../../std/core/std-debug-library.md`](../../std/core/std-debug-library.md)
