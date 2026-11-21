# VVM DEBUGGING, PROFILING & CHECKPOINT INTERFACES (THE JVMTI ANALOGUE)

- **NOTE**: This file defines the tooling interface of the VVM: how a debugger, profiler, coverage tool or checkpoint manager observes and controls a running VM. It is the analogue of JVMTI plus the JDWP wire protocol plus JFR. The VVM exposes *one agent interface*; the front ends (the `vetra debug` and `vetra profile` commands, DAP servers) belong to the VDK (`vdk/`). Sources: [`../engines/debug-engine.md`](../../engines/debug-engine.md), `docs/.vetra/platform/vvm/interpreter/spec/debugger.md`, `spec/machine.md`, [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md), [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 25.2.
- **NOTE (status marks)**: **IMPLEMENTED**: machine hooks (step, poll, trace, counters, replay) and the `vmtool debug` monitor with reverse execution; **DESIGN**: `DebugSession`, native engine, DAP, sampling, TTD backends, checkpoint, sanitizer integration; **PLATFORM**: the agent-interface requirements of Section 3.
- **NOTE**: debug addresses are logical `$vmem` coordinates or code addresses; no interface accepts, returns or logs a physical address.

# 0. DEBUGGER OVER VBF AND DCVBF (ASYNC)

**Decision (default).** The debugger works on `VBF` (code) and `DCVBF` (debug data), never on a syntax tree; module `vbf_debug` (platform/vvm/debugger). Pipeline context: [`compilation-engine.md`](../../engines/compilation-engine.md) section 0.1. Positions, breakpoints and stepping are expressed as VBF anchors (function hash, instruction offset) plus the DCVBF line map and variable table described below; no syntax-tree node or tree position exists at run time.

| Facility | Mechanism |
| :--- | :--- |
| Breakpoints | placed at **VBF instruction anchors** (stable ids `(function_hash, anchor)`); resolved from `file:line` through the DCVBF line map (all anchors of the line, statement-start preferred). The executor maps an anchor to the current location in whichever tier is live: tier zero = VBF pc, baseline/optimized code = machine address from the code map (`0xCC` / `BRK` patched there). Breakpoints survive tier-up: installing new code re-applies them; `jit_opt` is not allowed to elide an anchor with a breakpoint (it deopts instead) |
| Source maps | DCVBF line map: anchor -> `(file, line, column, span)`, plus machine-address ranges per tier recorded by the back ends |
| Variable tables | DCVBF per-scope tables: name, type hash, location expressions per anchor range (register/stack/frame slot/constant); optimized code uses ranges, "optimized out" is reported only where no range covers the anchor |
| Inlined frames | DCVBF inline table: virtual frames are synthesized in stack traces and stepping (`step in` enters an inlined callee without a call); `finish` works on virtual frames |
| Deopt for debugging | setting a breakpoint, watchpoint or single-step in optimized code triggers deopt of that frame to tier zero at the nearest anchor ([`interpreter-engine.md`](../../engines/interpreter-engine.md) section 0.2) |
| Async stepping | `$async` functions are state machines: a **logical async stack** is rebuilt from frames and awaiter links; `step over await` runs until the same task resumes in the same function; `step out` returns to the awaiting caller; tasks are listed with state (ready, suspended on what, running) and can be filtered by function hash |
| Events | debug events (breakpoint hit, step done, exception, task spawn/complete, code installed, tier change, deopt) are published on a bounded async channel; the debugger session is itself a task and never blocks the scheduler except for the stopped task set (default policy `stop_task`, optional `stop_all`) |
| Expression evaluation | an expression typed in the debugger is lowered by the streaming front end into a one-shot VBF function using DCVBF scope, executed in tier zero in the stopped frame |

Flags (add-only): `--debug-stop={task,all}` [`task`]; debug builds keep DCVBF always; release builds may strip it (`--dcvbf={full,lines,none}` [`lines`]).


## 0.1 Execution flow and debugger interplay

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

Debugger interplay with the JIT: a breakpoint, watchpoint or step request in a function forces tier zero for it (the dispatch cell is kept but calls skip it, `jit_debug_force`), so the debugger only sees interpreter frames and the DCVBF anchors of the interpreter; a deopt triggered this way pushes a `DEBUGGER` notification event. Compiled entries are not patched. Clearing the last breakpoint restores the cell. A deopt always lands at the entry anchor of the function (see doc 5 section 0.5).

## Table of Contents

0. [DEBUGGER OVER VBF AND DCVBF (ASYNC)](#0-debugger-over-vbf-and-dcvbf-async)
1. [Overview](#1-overview)
2. [Machine Support (Implemented)](#2-machine-support-implemented)
3. [The Agent Interface (Platform Requirements)](#3-the-agent-interface-platform-requirements)
4. [The Implemented Monitor (`vmtool debug`)](#4-the-implemented-monitor-vmtool-debug)
5. [Reverse Execution and Time Travel](#5-reverse-execution-and-time-travel)
6. [The `DebugSession` API (Design)](#6-the-debugsession-api-design)
7. [Breakpoints, Watchpoints and Tier Interaction](#7-breakpoints-watchpoints-and-tier-interaction)
8. [Inspection: Frames, Registers, Memory, Evaluation](#8-inspection-frames-registers-memory-evaluation)
9. [Profiling, Tracing and Coverage](#9-profiling-tracing-and-coverage)
10. [Checkpoint and Resume](#10-checkpoint-and-resume)
11. [Events and Stop Policy](#11-events-and-stop-policy)
12. [Protocols and Attach Modes](#12-protocols-and-attach-modes)
13. [Security of the Tooling Interface](#13-security-of-the-tooling-interface)
14. [JVMTI and JFR Comparison](#14-jvmti-and-jfr-comparison)
15. [Errors](#15-errors)
16. [Cross-Links](#16-cross-links)

---

# 1. Overview

Three families of interface exist:

| Family | Purpose | Status |
| :--- | :--- | :-: |
| machine hooks | single step, safepoint poll, trace, counters, native log (replay) | IMPLEMENTED |
| agent interface | breakpoints, watch, stepping, frames, memory, evaluation, events, sampling, checkpoint, as one API | DESIGN (monitor commands implement a subset) |
| front ends | command-line debugger, DAP server, profiler reports | VDK |

The design principle: the machine offers cheap, exact *hooks*; everything richer is built on them and can be exercised before any native debug-information or ptrace machinery exists. The VM debugger is therefore the first debugger.

---

# 2. Machine Support (Implemented)

| Hook | Behaviour |
| :--- | :--- |
| `vm_step` | executes exactly one instruction; callable repeatedly by a monitor |
| `vm_run` | loops `vm_step` until exit, trap, pause or fuel |
| `vm_poll` | at every `SAFEPOINT` (function entry) and `OSR_ENTRY` (loop head): counts the poll and, when `cpu.pending` is set, ends the run loop with `RS_PAUSED`; the machine stays resumable |
| trace | `--trace` writes one line per instruction `trace step=<n> fn=<id> pc=<word> op=<MNEMONIC> a=.. b=.. c=.. x1=.. x2=..` to descriptor 2; `--trace-limit N` bounds it |
| counters | per function, invocations and taken back edges; `--counters` prints on standard error; the monitor's `counters` command |
| `vm_restart` | restart with the same arena, registers, frames and arguments |
| native log | results of the file natives and the bytes a read delivered, bounded (16 MiB) |
| `--poison FN:PC` | writes `ILLEGAL` after verification at the given place (the only way to reach the illegal trap in tests) |

These are the inputs a tiering policy and a sampling profiler need.

---

# 3. The Agent Interface (Platform Requirements)

The VVM must expose the following capabilities to an attached agent. They are the platform requirement; each has an implemented or designed realisation named in the right column.

| # | Capability | JVMTI analogue | Realisation |
| :-: | :--- | :--- | :--- |
| 1 | suspend and resume the whole VM or one fiber | `SuspendThread` | pending word plus safepoint poll (IMPLEMENTED); `interrupt`, `resume` (DESIGN) |
| 2 | single step by instruction, source line, over a call, out of a function | `SetEventNotificationMode(SINGLE_STEP)` | `stepi`, `step`, `next`, `finish` (IMPLEMENTED) |
| 3 | breakpoints by function, pc, source line | `SetBreakpoint` | `break` (IMPLEMENTED); `set_breakpoint` (DESIGN) |
| 4 | watch a register or memory range | field watches | `watch vN` (IMPLEMENTED); hardware watch slots (DESIGN) |
| 5 | read frames, registers, memory | `GetStackTrace`, `GetLocal` | `bt`, `regs`, `x`, `xb` (IMPLEMENTED) |
| 6 | write registers and memory | `SetLocal` | stopped Tier 1 frame only; compiled frames are deoptimized first (DESIGN) |
| 7 | module and function enumeration with line tables | `GetLoadedClasses`, `GetLineNumberTable` | `FUNCS`, `LINES`, `STRTAB` of the image |
| 8 | evaluate expressions in a frame | `jdb` expressions | interpreter in pure mode, budget bounded (DESIGN) |
| 9 | event callbacks: breakpoint, step, panic, trap, tier change, module load, deopt, channel and `$tc` events | event callbacks | stop reasons (IMPLEMENTED); full event set (DESIGN) |
| 10 | sampling and counters | JFR | counters (IMPLEMENTED); sampling and PMU (DESIGN) |
| 11 | code-generation notifications | `CompiledMethodLoad` | JIT regions registered with the debugger as `jit:<id>` modules with offset map, inlining tree, scope descriptors (DESIGN) |
| 12 | checkpoint capture and restore | n/a (CRaC analogue) | OSR-map plus register snapshot (DESIGN) |
| 13 | reverse execution | none in JVMTI | replay of the deterministic machine (IMPLEMENTED) |
| 14 | tool isolation | agent capabilities | agents attach through capability-checked channels (Section 13) |

The set of events, their payload shapes and the agent naming (`VmAgent` is the handle name the interpreter document injects into engine handlers) are **PENDING CONVENTION (R6-VVM-10)**.

---

# 4. The Implemented Monitor (`vmtool debug`)

```text
vmtool debug [run options] [--stdin FILE] [--replay-steps N] file.vmar|src.vtra [args...]
```

A `.vtra` source is compiled first; a container is loaded; both are verified. Commands are read from standard input one per line until `quit` or end of input; each is echoed after the prompt `vdb> ` so a transcript explains itself. Output goes to standard output where the program's own writes also go (unbuffered, in order). Defaults: arena 32 MiB, stack 8 MiB. The program's descriptor 0 is the file given with `--stdin`, or empty, so it never competes with the command stream. The session exits with status 0.

## 4.1 Commands

| Command | Meaning |
| :--- | :--- |
| `break FUNCTION [PC]`, `break line N` | breakpoint at a function entry, a word of a function, or the first code of a source line |
| `delete [ID]`, `breakpoints` | remove one or all; list |
| `run`, `continue` (`c`) | run to a breakpoint, a watch change, the exit or a trap |
| `stepi [N]`, `step`, `next`, `finish` | N instructions; to the start of another source line (into calls); likewise over calls; until the current function returns (prints the returned value) |
| `watch vN`, `unwatch` | stop when register N of the current frame changes (or the frame ends) |
| `rstepi [N]`, `rstep`, `rcontinue`, `goto STEP` | reverse execution: N instructions back; to the start of the previous source line; to the previous breakpoint location or the start; to an absolute step |
| `bt`, `frame N`, `up`, `down` | backtrace (`#k function pc=W line=L`), select a frame |
| `regs [FIRST [COUNT]]`, `print vN` | registers of the selected frame |
| `x ADDRESS [COUNT]`, `xb ADDRESS [COUNT]` | guest memory as 8-byte words or bytes |
| `disasm [N]`, `counters`, `info`, `stack`, `help` | listing from the next instruction; counters and polls; state; stack depth |

A stop prints `stopped: <reason>`, the location (`function pc=<word> line=<n> step=<n>`) and the next instruction (`=>`). Reasons: breakpoint N, step, finish, watch, program exited with status N, program trapped, reverse, start of execution.

## 4.2 Breakpoint mechanics (implemented)

Breakpoints bind to function entries, instruction words or source lines (through `LINES`); they bind to *unfused* bytecode offsets and the monitor steps with `vm_step`, so no code patching is needed in Tier 1. The internal `BKPT` opcode and the design's "shadow text" rule (a breakpoint is never observable in a memory read) apply to the patching engines of the design.

---

# 5. Reverse Execution and Time Travel

## 5.1 Implemented reverse execution

The machine records native results in a bounded log. A reverse command restarts the machine (`vm_restart`) and runs it again to the earlier step; during replay natives return logged results without touching the host, so output is not repeated and input is not consumed twice. Running forward again replays up to the previous frontier and goes live from there. Window: `--replay-steps N` (default 1,000,000) and a 16 MiB native log; beyond either bound the commands answer that reverse execution is unavailable. A reverse step costs a replay of the run so far.

Why it works: the Tier 1 machine is deterministic (no ASLR, no wall clock), so replay needs only the host results.

## 5.2 Design: time-travel debugging (TTD) backends

| Backend | Mechanism | Status |
| :--- | :--- | :-: |
| VM backend | exact and cheap: replay of the deterministic machine plus periodic snapshots | IMPLEMENTED (without snapshots) |
| software memory-delta log (`step_log`) | always available for native code | DESIGN |
| record and replay with a performance counter (`rcb_replay`) | needs a hardware retired-conditional-branch counter | DESIGN |
| processor trace backends | Intel PT, ARM CoreSight ETE | DESIGN, deferred |

`vetra debug --ttd` flags (`--record-to`, `--replay`, `--ttd-backend`, `--ttd-snapshot-interval` default 100 ms, `--ttd-window` default 4 GiB) are specified in the CLI document. A replay that diverges from the recording is `ERR_DEBUG_TTD_DIVERGED` (`E9409`); a full trace ring is `ERR_DEBUG_TTD_TRACE_FULL` (`E9408`).

---

# 6. The `DebugSession` API (Design)

The debug engine defines the programmatic agent API as the `DebugSession` class; every method is `ASYNC` unless marked.

```vetra
$cls: "DebugSession" {
    $static $mtd:"launch"(LaunchSpec spec) -> $handle[Result[DebugSession, DebugError]];
    $static $mtd:"attach"(AttachSpec spec) -> $handle[Result[DebugSession, DebugError]];
    $static $mtd:"open_core"(str path) -> $handle[Result[DebugSession, DebugError]];

    $mtd:"negotiate"(ClientCaps caps) -> ServerCaps;
    $mtd:"set_breakpoint"(BreakpointSpec spec) -> $handle[Result[u32, DebugError]];
    $mtd:"clear_breakpoint"(u32 bp_id) -> $handle[Result[$void, DebugError]];
    $mtd:"arm_hw_watchpoint"(u64 vmem_addr, u32 size) -> $handle[Result[WatchSlot, DebugError]];
    $mtd:"set_watchpoint"(WatchSpec spec) -> $handle[Result[WatchSlot, DebugError]];

    $mtd:"resume"(Option[u64] handle_id) -> $handle[Result[StopEvent, DebugError]];
    $mtd:"step"(u64 handle_id, StepScope scope, StepGranularity g) -> $handle[Result[StopEvent, DebugError]];
    $mtd:"interrupt"() -> $handle[Result[StopEvent, DebugError]];
    $mtd:"reverse_continue"() -> $handle[Result[StopEvent, DebugError]];
    $mtd:"rewind_step"(u64 handle_id, StepScope scope) -> $handle[Result[StopEvent, DebugError]];

    $mtd:"stack"(u64 handle_id, u32 start, u32 count) -> $handle[Result[$list[Frame], DebugError]];
    $mtd:"regs"(u64 handle_id) -> $handle[Result[RegisterFile, DebugError]];
    $mtd:"read_mem"(u64 vmem_addr, u64 len) -> $handle[Result[$buf[u8], DebugError]];
    $mtd:"write_mem"(u64 vmem_addr, &$buf[u8] bytes) -> $handle[Result[$void, DebugError]];
    $mtd:"eval"(FrameId f, str expr, EvalContext ctx) -> $handle[Result[DebugValue, DebugError]];
    $mtd:"dump_core"(str path, DumpKind kind) -> $handle[Result[DumpInfo, DebugError]];
    $mtd:"detach"(bool terminate) -> $handle[Result[$void, DebugError]];
}
```

Invariants: a breakpoint opcode is never observable in a memory read (shadow text); after `detach(terminate=false)` the target's text is byte-identical to the pre-attach image; `StopEvent.pc` is always an instruction boundary on fixed-width ISAs (the bytecode ISA is fixed-width words); all addresses are logical.

Two engines implement the same API: the **VM engine** (built first, needs no ptrace, no debug-information format, no compiler beyond Stage 0) and the **native engine** (ptrace on Linux x86-64, DWARF subset, later). Front ends: native binary channel, DAP, RSP stub.

---

# 7. Breakpoints, Watchpoints and Tier Interaction

| Topic | Rule |
| :--- | :--- |
| attach forces Tier 1 | the affected functions deoptimize (reason `debugger`); breakpoints bind to unfused bytecode offsets; superinstructions are split on demand; breakpoints re-bind after any re-tier-up |
| stopped compiled frame | first deoptimized; register writes by the debugger apply to the Tier 1 frame |
| JIT frames visible | stack traces show inlined frames through the registered scope descriptors |
| software breakpoints | opcode patch with I-cache sync commit (gate) in patching engines; in Tier 1 a stop check at the poll |
| hardware watchpoints | up to 4 slots on x86-64 (debug registers) and the hardware limits on AArch64; fall back to page protection when allowed; `ERR_DEBUG_HW_SLOTS_EXHAUSTED` (`E9405`), `ERR_DEBUG_WATCH_UNALIGNED` (`E9406`) |
| register watch | the implemented `watch vN` compares the register after each step |
| conditions | evaluated in-process, pure, type-checked; failure `ERR_DEBUG_CONDITION_COMPILE_FAILED` (`E9407`) |
| hit counts, logpoints | supported by the engine (ignore counts, log messages) |

---

# 8. Inspection: Frames, Registers, Memory, Evaluation

| Item | Rule |
| :--- | :--- |
| backtrace | `#k function pc=W line=L` from frame records and `LINES`; JIT frames through unwind info |
| registers | `regs`, `print vN`; kinds from the verifier's typestate can annotate |
| memory | `x`, `xb`; guest addresses, bounds-checked; secret regions redacted (`ERR_DEBUG_REDACTED_REGION`, `E9411`) |
| evaluation | the interpreter in *pure mode* (no side effects) with a step budget; budget exceeded: `ERR_DEBUG_TIMEOUT` (`E9416`) |
| disassembly | `disasm`; internal `BKPT` shadowed |
| `$stmac`, `$tc`, routine, channel, pipeline views | design: tracing of transitions and queue depths |
| `$vmem` view | design: logical to backend mapping through the epoch-pinned translation table (`E8301` surfaced as a stop reason when raised by the target) |

---

# 9. Profiling, Tracing and Coverage

| Facility | Mechanism | Overhead budget | Status |
| :--- | :--- | :--- | :-: |
| invocation and back-edge counters | machine counters | counted per safepoint | IMPLEMENTED |
| instruction trace | `--trace` | bounded by `--trace-limit` | IMPLEMENTED |
| deterministic instruction-count mode | step counter | none (used for CI gates) | IMPLEMENTED (counter) |
| sampling profiler | PMU overflow, default 997 Hz in the debug engine (99 Hz in `vetra profile`), call graph by frame pointer or CFI | under 2% | DESIGN |
| event counting | cycles, instructions, branch-misses, cache misses | under 0.1% | DESIGN |
| allocation profiling | allocator hooks sampled 1 per 512 KiB | under 5% | DESIGN |
| lock and channel contention | wait spans | under 1% | DESIGN |
| `$tc` and `$vmem` telemetry | ring snapshots | constant | DESIGN |
| coverage | counters (VM-hosted first, no compiler instrumentation) | under 10% | DESIGN |
| flame graph and timeline | folded stacks, Chrome and Perfetto traces | n/a | VDK front end |

Collectors honor the session rate limiter; exceeding `profile_overhead_pct` (default 3) throttles sampling adaptively and never drops the target's work. `vetra profile` modes and outputs are specified in the CLI document.

---

# 10. Checkpoint and Resume

## 10.1 What the VM contributes

A checkpoint of a VM contains the ISA-neutral OSR map plus the virtual-register snapshot (v0 upward) plus the memory state; because registers and maps are ISA-neutral, a task can resume on reboot or be re-JIT-compiled onto different CPU or GPU hardware.

## 10.2 Slot and header (summary of the CLI document)

| Item | Value |
| :--- | :--- |
| zone | `$boot_hot_ckpt_zone`: one root (4 KiB) plus ping-pong slots A and B per task |
| capture | writes the inactive slot completely, strict durability fence, flips the active selector |
| header | magic `VETRACKP`, format version, slot, epoch, task namespace id, TTL (1800 to 604800 s), AEAD algorithm, source architecture, sizes, tier mask, state-machine and process counts, exit reason |
| compression | four lossless stages: pre-trim and zero run-length, origin and delta deduplication, byte-shuffle, dictionary entropy coding |
| cadence | default 250 ms (also the floor), plus a 5-20 ms emergency flush on power-fail |
| TTL | 24 h default on fault; immediate secure deletion on clean exit |
| quota | `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` (`E8317`) |
| restore errors | `CheckpointRestoreCorruptOrIncompatibleError` (`E8314`), `ERR_VMEM_CHECKPOINT_NOT_FOUND` (`E8354`) |

## 10.3 Launcher and API

Launcher flags `--ckpt-enable`, `--ckpt-interval`, `--ckpt-ttl`, `--ckpt-quota` and the `load_from checkpoint` command (CLI document); programmatic `Session::checkpoint` ("ISA-neutral OSR-map snapshot", cost proportional to live registers plus the OSR map, one AEAD slot write). Not built in the implemented machine.

---

# 11. Events and Stop Policy

| Event | Default policy |
| :--- | :--- |
| breakpoint, single step | stop |
| `$panic` first chance | stop if a filter is set |
| `$panic` second chance or abort | stop always (post-mortem pause) |
| invalid memory access, arithmetic fault, illegal instruction | stop (the VM presents them as traps) |
| `$vmem` faults (`E8301`, `E8306` to `E8308`, `E8316`) | stop with exception info |
| ECC correctable | log only; uncorrectable: stop |
| signals such as `SIGINT`, `SIGTERM` | pass to the target, do not stop (user-editable table) |

In the implemented monitor: a trap stops the session with `stopped: program trapped`.

---

# 12. Protocols and Attach Modes

| Item | Rule |
| :--- | :--- |
| attach modes | launch under the debugger, attach to a running instance by process id or tenant id, open a core file (read-only), open a recording |
| front-end protocols | native binary channel, Debug Adapter Protocol (`--dap` over stdio or loopback TCP only), RSP stub for GDB-class clients, MI3 last |
| single tracer | one debugger per target; a second attach is `ERR_DEBUG_ALREADY_TRACED` (`E9401`) |
| post-mortem | core and minidump formats and a `.vdump`; `ERR_DEBUG_CORE_FORMAT` (`E9415`), read-only sessions refuse mutation (`E9418`) |

---

# 13. Security of the Tooling Interface

| Rule | Statement |
| :--- | :--- |
| permission | attach needs the platform's debug permission; missing permission is `ERR_DEBUG_ATTACH_DENIED` (`E9400`) |
| redaction | secret and physical regions are refused or redacted; dump redaction is applied silently and reported |
| no capability gain | an attached tool cannot widen the session's capability set |
| loopback only | network debug endpoints bind loopback addresses only |
| capture of secrets | checkpoints are AEAD-encrypted by the backend and exclude unsealed secrets |

---

# 14. JVMTI and JFR Comparison

| Topic | JVMTI, JDWP, JFR | VVM |
| :--- | :--- | :--- |
| agent loading | `-agentlib`, attach API | attach by id; the agent interface is one API |
| breakpoints | at bytecode index | at bytecode word index; unfused offsets |
| reverse execution | none | built into the deterministic machine |
| hot swap | `RedefineClasses` with restrictions | session redefinition with dependency invalidation |
| code notifications | `CompiledMethodLoad` | `jit:<id>` module registration |
| continuous profiling | JFR events | sampling collectors with rate limiter; counters always available |
| core dumps | HotSpot heap dumps | `.vdump`, core and minidump with redaction |
| checkpoint | CRaC (Linux, project) | single-slot checkpoint with AEAD and TTL |

---

# 15. Errors

All reuse `DebugError` (`E9400..E9418`, listed in [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) Section 10.3), `VmemFailure` for checkpoint and memory faults, and `CliToolError` for the command line. No new code is introduced here.

---

# 16. Cross-Links

[`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) · [`../engines/debug-engine.md`](../../engines/debug-engine.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)
