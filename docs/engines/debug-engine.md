# END-TO-END CODE DEBUG ENGINE SPECIFICATION (RUNTIME & HARDWARE INTROSPECTION)

- **NOTE**: This specification defines the complete end-to-end architecture, debug subsystems, hardware introspection interfaces, and diagnostic protocol of the native **Code Debug Engine**. For developer-facing inspectors across WebUI, TUI, CLI, Firmware (`SWD`/`RTT`/`defmt`), Daemons/Kernels/Engines/Drivers (`Lockdep`, `MMIO` diffs, `JIT` deopt traces), and GUI widget trees, see the [`$std::devtools`](../std/devtools/std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. For Phase-0 debugger `__xxx__` controls (`__dbg_*__`, `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`) and anti-dunder class rules (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution classes)**: every operation in this document is `ASYNC` (returns a `$handle[T]` or completes through `$intr` / `$intr_cycle`) unless it is explicitly labelled `SYNC-GATE`. The only synchronous gates of the debug engine are: the top-half of the trap/exception entry (ISR acknowledge and the atomic `__pipeline__` slot commit), the page-table / TLB commit that makes a breakpoint patch or a `$vmem` rebinding visible, the capability / ECC trap, constant-time zeroization of redacted secrets, and the strict durability fence of a post-mortem dump on `$tier5_storage`. Section 16.8 and Section 24.4 tabulate every command with its class.
- **NOTE (error codes)**: debugger failures are values of the `DebugError` enum (`@error_band("E9400..E9439")`, Section 24.1). `$vmem`/`__vetragot__`/ECC faults keep their registry codes `E8301`-`E8317` (`StaleAddrRefError` `E8301`, `ERR_VMEM_ALLOCATED_SPACE_VIOLATION` `E8316`).
- **NOTE (directive family)**: the debugger directive blocks (`$dbg`, `$breakpoint`, `$watchpoint`, `$ttd`, `$unwind`, `$registers`, `$asan`, `$dbg_concurrency`, `$dbg_stmac`, `$dbg_pipeline`, `$unwind_polyglot`) and the `dbg.*` command object are **defined by this document**; they are not part of the core keyword set of `docs/conventions/`.

> **PENDING CONVENTION (R2-B5-01)**: the debugger directive family and the `dbg.*` command object have no definition in `docs/conventions/`; this document specifies them normatively (Sections 2, 3, 24). The in-source statement form `$breakpoint(condition <- expr);` (Section 25.4) is likewise proposed.

# 0. DEBUGGER OVER VBF AND DCVBF (ASYNC)

**Decision (default).** The debugger works on `VBF` (code) and `DCVBF` (debug data), never on a syntax tree; module `vbf_debug` (platform/vvm/debugger). Pipeline context: [`compilation-engine.md`](compilation-engine.md) section 0.1. Source positions, breakpoints and stepping are VBF anchors (function hash, instruction offset) resolved through the DCVBF line map, variable table and inline table; there is no syntax-tree node, tree position or tree breakpoint at run time. A tree view for tools is recovered from DCVBF on request (`RAST`).

| Facility | Mechanism |
| :--- | :--- |
| Breakpoints | placed at **VBF instruction anchors** (stable ids `(function_hash, anchor)`); resolved from `file:line` through the DCVBF line map (all anchors of the line, statement-start preferred). The executor maps an anchor to the current location in whichever tier is live: tier zero = VBF pc, baseline/optimized code = machine address from the code map (`0xCC` / `BRK` patched there). Breakpoints survive tier-up: installing new code re-applies them; `jit_opt` is not allowed to elide an anchor with a breakpoint (it deopts instead) |
| Source maps | DCVBF line map: anchor -> `(file, line, column, span)`, plus machine-address ranges per tier recorded by the back ends |
| Variable tables | DCVBF per-scope tables: name, type hash, location expressions per anchor range (register/stack/frame slot/constant); optimized code uses ranges, "optimized out" is reported only where no range covers the anchor |
| Inlined frames | DCVBF inline table: virtual frames are synthesized in stack traces and stepping (`step in` enters an inlined callee without a call); `finish` works on virtual frames |
| Deopt for debugging | setting a breakpoint, watchpoint or single-step in optimized code triggers deopt of that frame to tier zero at the nearest anchor ([`interpreter-engine.md`](interpreter-engine.md) section 0.2) |
| Async stepping | `$async` functions are state machines: a **logical async stack** is rebuilt from frames and awaiter links; `step over await` runs until the same task resumes in the same function; `step out` returns to the awaiting caller; tasks are listed with state (ready, suspended on what, running) and can be filtered by function hash |
| Events | debug events (breakpoint hit, step done, exception, task spawn/complete, code installed, tier change, deopt) are published on a bounded async channel; the debugger session is itself a task and never blocks the scheduler except for the stopped task set (default policy `stop_task`, optional `stop_all`) |
| Expression evaluation | an expression typed in the debugger is lowered by the streaming front end into a one-shot VBF function using DCVBF scope, executed in tier zero in the stopped frame |

Flags (add-only): `--debug-stop={task,all}` [`task`]; debug builds keep DCVBF always; release builds may strip it (`--dcvbf={full,lines,none}` [`lines`]).


## 0.1 JIT interplay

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

Breakpoints and stepping force the interpreter for the function (compiled entry kept, calls skip it); a `DEBUGGER` deopt notification is pushed; compiled entries are never patched. Deopt lands at the entry anchor with the interpreter frame rebuilt from the arguments (DCVBF anchors for deeper frames). See `platform/vvm/5-execution-engine-interpreter-and-tiered-jit.md` section 0.6.

## Table of Contents

- [0. DEBUGGER OVER VBF AND DCVBF (ASYNC)](#0-debugger-over-vbf-and-dcvbf-async)
- [1. DEBUG ENGINE ARCHITECTURAL OVERVIEW & DEBUGGING PROTOCOL](#1-debug-engine-architectural-overview--debugging-protocol)
- [2. BREAKPOINTS, WATCHPOINTS & HARDWARE TRAPS](#2-breakpoints-watchpoints--hardware-traps)
- [3. EXECUTION CONTROL, STEPPING & TIME-TRAVEL DEBUGGING (TTD)](#3-execution-control-stepping--time-travel-debugging-ttd)
- [4. CALL STACK UNWINDING, FRAME INSPECTION & REGISTER STATE CAPTURE](#4-call-stack-unwinding-frame-inspection--register-state-capture)
- [5. MEMORY INSPECTION, SANITIZERS & CACHE SNOOPING](#5-memory-inspection-sanitizers--cache-snooping)
- [6. DEBUGGING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)](#6-debugging-the-4-concurrency-models-sise-sime-mise-mime)
- [7. TRAFFIC CONTROLLER & CONGESTION PROFILING ($tc / $traffic_controller)](#7-traffic-controller--congestion-profiling-tc--traffic_controller)
- [8. STATE MACHINE DEBUG ENGINE ($stmac)](#8-state-machine-debug-engine-stmac)
- [9. STREAMING PIPELINE DEBUGGING ($pl)](#9-streaming-pipeline-debugging-pl)
- [10. POLYGLOT FOREIGN BRIDGE DEBUGGER ($translate: true)](#10-polyglot-foreign-bridge-debugger-translate-true)
- [11. CISC (x86-64) VS. RISC (ARM64) VS. GPU DEBUG ENGINE MATRIX](#11-cisc-x86-64-vs-risc-arm64-vs-gpu-debug-engine-matrix)
- [12. BOOTSTRAP INTROSPECTION & COMPILER MISCOMPILATION DIAGNOSTICS](#12-bootstrap-introspection--compiler-miscompilation-diagnostics)
- [13. CONCURRENT ROUTINE, PIPELINE TIMING & WORKER POOL DEBUGGER](#13-concurrent-routine-pipeline-timing--worker-pool-debugger)
- [14. OPTIONAL SEMICOLON LINE MAPPING & DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) DEBUGGER INTROSPECTION](#14-optional-semicolon-line-mapping--dual-pseudo-parallel-concurrent-delta-offset-debugger-introspection)
- [15. DYNAMIC DEBUG & WATCHPOINT HOOKS (`$std::hooks`)](#15-dynamic-debug--watchpoint-hooks-stdhooks)
- [16. HYPER-ASYNC TELEMETRY, MINIMAL INTERNAL/BACKEND SYNC GATES, `__pipeline__` INSPECTION & CRASH PAUSE](#16-hyper-async-telemetry-minimal-internalbackend-sync-gates-__pipeline__-inspection--crash-pause)
- [17. PROTOCOL LAYER: DAP, GDB REMOTE SERIAL PROTOCOL & COMMAND PARITY](#17-protocol-layer-dap-gdb-remote-serial-protocol--command-parity)
- [18. SYMBOLS & DEBUG-INFORMATION FORMATS](#18-symbols--debug-information-formats)
- [19. VARIABLE INSPECTION, EXPRESSION EVALUATION & FORMATTERS](#19-variable-inspection-expression-evaluation--formatters)
- [20. EXCEPTIONS, SIGNALS, PANICS, CORE DUMPS & POST-MORTEM](#20-exceptions-signals-panics-core-dumps--post-mortem)
- [21. REMOTE DEBUGGING, ATTACH MODES & SECURITY MODEL](#21-remote-debugging-attach-modes--security-model)
- [22. GPU & ACCELERATOR DEBUGGING](#22-gpu--accelerator-debugging)
- [23. TRACING & PROFILING INTERFACE](#23-tracing--profiling-interface)
- [24. `DebugSession` API REFERENCE & `DebugError`](#24-debugsession-api-reference--debugerror)
- [25. REFERENCE SUPPLEMENT: DEBUGGER COMMAND CONTRACTS, PROTOCOL PARITY & SAFETY RULES](#25-reference-supplement-debugger-command-contracts-protocol-parity--safety-rules)

---

# 1. DEBUG ENGINE ARCHITECTURAL OVERVIEW & DEBUGGING PROTOCOL

## 1.1 Engine Core Architecture & Introspection Layers
The **Code Debug Engine** is the native runtime diagnostic subsystem designed to inspect, trace, pause, rewind, and profile compiled native code across heterogeneous hardware (x86-64 CISC, ARM64 RISC, GPUs, and virtualized vCPU/vGPU environments). Its responsibilities include:
1. **Symbol Table & Relocation Indexing**: Reading and mapping native DWARF v5, CodeView / PDB, and dynamic JIT execution symbols to source line coordinates.
2. **Hardware & Software Trapping**: Interfacing with CPU hardware debug registers (`DR0..DR7` / `DBGBVR`), patching software trap opcodes (`#BP` / `INT3` / `BRK`), and intercepting hardware/software interrupts (`intr`) via [`$std::interrupts`](../std/systems/std-interrupts-library.md) (`X86Vector::DebugTrap`, `X86Vector::BreakpointTrap`, `IdtGateType::UserTrapGate64`, `RiscVExceptionCause::Breakpoint`, `InterruptSimulator`).
3. **Execution Control & Stepping**: Driving single-instruction, source-line, per-handle, and synchronized multi-core stepping.
4. **Time-Travel Debugging (TTD)**: Recording non-deterministic inputs, managing execution checkpoints, and rewinding CPU/GPU state via instruction traces.
5. **Call Stack Unwinding**: Reconstructing frame-pointerless call stacks using Call Frame Information (CFI / `.eh_frame`).
6. **Memory Sanitization & Cache Snooping**: Managing shadow memory for Address Sanitizers (`$asan`), trapping uninitialized memory reads (`$msan`), and verifying cache coherence.
7. **Concurrency Model Diagnostics**: Providing dedicated inspectors for all 4 concurrency models (`SISE`, `SIME`, `MISE`, `MIME`).
8. **Autonomic Traffic Controller Profiling**: Visualizing queue latencies, backpressure watermarks, and bus arbitrations.
9. **State Machine & Pipeline Tracing**: Capturing atomic state struct pointer swaps across all 11 state models and tracking async pipeline stage lifecycles.
10. **Foreign Polyglot Unwinding**: Unwinding mixed-language call stacks across native code and JIT-translated foreign runtimes (Python, C++, Rust).
11. **RTTI-Assisted Dynamic Object Inspection (`$typeid` / `vtable[-1]`)**: Even in stripped `release` binaries where DWARF v5 debug symbols are absent (or where C programs only expose opaque `void*`), `$dbg` inspects `vtable[-1]` `.rodata` `TypeInfo` descriptors and `Any::type()` headers to resolve concrete runtime subclass names, `hash_code`, and byte layouts for `&Base`, `dyn Trait`, and type-erased handles.

```mermaid
graph TD
    A[Native Debugger Client / IDE] -->|DAP / MI Protocol| B[Native Debug Engine Daemon]
    B --> C[Symbol Indexer: DWARF v5 / PDB]
    B --> D[Hardware Trap Controller: DR0-DR7 / DBGBVR]
    B --> E[Execution Controller: Stepping & TTD]
    B --> F[Memory & Sanitizer Manager: ASan / MSan]
    D & E & F --> G[Target Execution Process]
    G --> H[SISE / SIME / MISE / MIME Runtimes]
    G --> I[Traffic Controller & Cache Bus]
    G --> J[Foreign Translational Bridge]
```

## 1.2 Debug Session Lifecycle & Host Communication
- The debug engine can run in-process (lightweight telemetry agent) or out-of-process (interfacing via `ptrace`, Win32 Debug APIs, or hypervisor introspections).
- **Protocol Support**: Implements the Debug Adapter Protocol (DAP) extended with native hardware-specific telemetry frames.

```vetra
$dbg: ($name <- "host_debug_session"){
    $target: "runtime_exec_binary.bin";
    $mode: attach;                   # Options: launch, attach, core_dump
    $pid: 14082;
    $symbols: ["./debug_symbols.dwarf5", "./jit_relocs.map"];
    $protocol: DAP;
}
```


## 1.3 Process Models, Attach Paths & Component Map

| Component | Responsibility | Runs where | Class |
| :--- | :--- | :--- | :--- |
| Symbol indexer | DWARF/PDB/JIT maps, forward-symbol table (Section 14.2) | debugger process | `ASYNC` background |
| Trap controller | patch list, `DRn`/`DBGBVRn` slot allocator, displaced stepping, signal policy | debugger process, with a stub in the target for in-process mode | top half `SYNC-GATE`, rest `ASYNC` |
| Execution controller | stepping state machine, stepping modes, TTD driver | debugger process | `ASYNC` |
| Memory/sanitizer manager | shadow memory, quarantine, `$vmem` epoch pinning, redaction | target (shadow) + debugger (policy) | `ASYNC`; redaction zeroization `SYNC-GATE` |
| Protocol front-ends | DAP, RSP, MI, native channel (Section 17) | debugger process | `ASYNC` |
| Telemetry plane | PMU rings, `$tc`/`__pipeline__` probes, `$spec_predict` metrics | target + debugger | `ASYNC` via `$intr` / `$intr_cycle` |

Out-of-process debugging is the default; the in-process agent (`$std::debug::agent`, ~`40 KiB`) is the fallback for sandboxed or `seccomp`-restricted `$release` targets and for bare-metal. In both cases the same `DebugSession` API is exposed (Section 24); only the `ServerCaps` differ (the agent cannot patch pages it does not own and therefore only supports pre-registered breakpoints).

**Lifecycle**: `launch|attach|open_core` -> `negotiate` -> configure (`set_breakpoint`, `set_watchpoint`, exception filters) -> `arm_all` -> `resume` -> {stop event -> inspect -> `resume`/`step`}* -> `detach|terminate`. The target is *never* left patched: detach (including crash of the debugger, via the patch journal) restores text.

---

# 2. BREAKPOINTS, WATCHPOINTS & HARDWARE TRAPS

The debug engine manages hardware-assisted and software-patched traps with zero runtime overhead when disengaged.

## 2.1 Software Breakpoints ($breakpoint)
- **Mechanism**: The engine replaces the target instruction's first opcode byte with a hardware trap instruction:
  - On x86-64: `0xCC` (`INT 3`).
  - On ARM64: `0xD4200000` (`BRK #0`).
- **Opcode Preservation & Restoration**: The original opcode is stored in the debug symbol cache. Upon encountering the trap, the engine restores the original byte, single-steps the target thread, and re-patches the trap.

```vetra
$breakpoint: ($name <- "bp_matrix_compute"){
    $file: "compute_kernel.vtra";
    $line: 142;
    $condition: (batch_index > 100 && loss_value > 0.85);
    $hit_count: 0;
    $action: pause;                  # Options: pause, log, snapshot, trigger_telemetry
}
```

## 2.2 Hardware Debug Registers & Instruction Breakpoints
- Hardware breakpoints execute without code mutation, making them safe for read-only `.text` sections and ROM:
  - **x86-64 Architecture**: Utilizes Debug Registers `DR0`–`DR3` (storing 64-bit linear addresses), `DR6` (Debug Status Register indicating trap source), and `DR7` (Debug Control Register configuring local/global enable and execution modes).
  - **ARM64 Architecture**: Utilizes Breakpoint Value Registers (`DBGBVR0`–`DBGBVR15`) and Breakpoint Control Registers (`DBGBCR0`–`DBGBCR15`).

## 2.3 Data Watchpoints ($watchpoint)
- Traps memory read, write, or execute accesses across variable addresses or buffer spans:
  - On x86-64: Configures `DR7` condition bits (`01` = write, `11` = read/write) and length fields (1, 2, 4, or 8 bytes).
  - On ARM64: Employs Watchpoint Value Registers (`DBGWVRn`) and Control Registers (`DBGWCRn`) supporting byte address masks.

```vetra
$watchpoint: ($name <- "wp_sensor_buffer_overflow"){
    $address: &sensor_telemetry_buffer[1024];
    $size: 64;                       # monitors 64-byte boundary
    $access: write;                  # Options: read, write, read_write
    $action: $fn:"on_illegal_write"(addr, val){
        log("Illegal write detected at address: ", addr, " with value: ", val);
        intr(0x01);                  # trigger debug trap
    };
}
```

## 2.4 In-Process Fast Condition Evaluation
- Conditional breakpoints evaluate conditions via JIT-compiled inline stubs in the target process address space, avoiding thousands of expensive kernel context switches when conditions evaluate to false.


## 2.5 Breakpoint Kinds & Directive Keys

| Kind | Declared with | Mechanism | Stops? | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Line | `$file` + `$line` | resolved through `.debug_line` to every `is_stmt` address of that line (inlined copies, templates and generic instantiations each get a *location*; the breakpoint is `verified` if >= 1 location binds) | yes | |
| Function | `$fn` | address of the post-prologue row (first `is_stmt` row after `prologue_end`) | yes | name match by qualified path or regex `$fn: "~ingest_.*"` |
| Address | `$address` | raw instruction address | yes | works without symbols |
| Data / watch | `$watchpoint` | `DRn` / `DBGWVRn`, or page-protect fallback | yes | Section 2.3 |
| Exception / catch | exception filters (Section 17.1) | engine hook on `$panic` construction, signal, `vmem_fault`, error code | yes | |
| Logpoint | `$log_message` | condition + message evaluated in-process; **no stop** | no | message uses `{expr}` interpolation, evaluated in pure mode |
| Tracepoint | `$action: trigger_telemetry` | appends a record to the TTD/event ring | no | |
| Temporary | `$temporary: true` | deleted on first hit | yes | `tbreak` |
| Hardware-only | `$hw: true` | refuses software patch | yes | needed for ROM/flash |

Additional directive keys (all optional): `$condition` (boolean expression), `$hit_count` (read-only counter), `$ignore_count` (skip first N hits), `$thread` (restrict to a thread/routine id), `$action` (`pause` | `log` | `snapshot` | `trigger_telemetry`). Unknown keys are `ERR_DEBUG_PROTOCOL_VIOLATION`.

## 2.6 Insertion Algorithm (Software Breakpoints)

1. Resolve location -> instruction address `A`; compute the instruction length (x86-64: length decoder; AArch64: fixed 4).
2. Read the original bytes into the **shadow-text journal** (journal entry persisted in the patch journal so a crashed debugger can be repaired).
3. Make the page writable if needed (`mprotect`) *or* write through the kernel path (`/proc/<pid>/mem`, `process_vm_writev` where permitted, `WriteProcessMemory`); write `0xCC` (x86-64) or `0xD4200000` (`BRK #0`, little-endian word) at `A`.
4. Flush: x86-64 needs a serializing instruction on each core on its next trap return (the kernel path guarantees this); AArch64 executes `DC CVAU`, `DSB ISH`, `IC IVAU`, `DSB ISH`, `ISB` for the patched line (cross-modifying code rules apply).
5. On hit: stop all threads that share the address space (`all-stop` default; `non-stop` per-thread when the target supports it), adjust `pc` back by one byte on x86-64 (`pc -= 1`; AArch64 `BRK` leaves `pc` at the instruction), run the condition (fast path in-process; slow path in debugger).
6. To continue: **displaced stepping** executes the original instruction from an out-of-line scratch slot (`PC`-relative instructions are rewritten: x86-64 RIP-relative `disp32`, AArch64 `ADR/ADRP/B/BL/B.cond/CBZ/LDR(literal)`), so that other cores pass the breakpoint address freely during the step.

x86-64 caveat: a breakpoint on the *first byte of a multi-byte instruction* is safe; a breakpoint placed where another branch target lands mid-instruction cannot occur because `0xCC` replaces only the first byte. Hardware breakpoint limits: x86-64 `4` (`DR0`-`DR3`, shared with watchpoints); AArch64 `2`-`16` breakpoint registers and `2`-`16` watchpoint registers (`ID_AA64DFR0_EL1.BRPs/WRPs`), the engine reports the actual counts through `ServerCaps`.

## 2.7 Hit Conditions, Ignore Counts and Logpoints

Evaluation order on a hit: (1) thread/routine filter, (2) `$condition`, (3) `$ignore_count` decrement, (4) `$log_message` emission (non-stopping), (5) `$action`. Conditions run through the fast evaluator when they are *pure, total and use only registers/locals/immediates and loads from the target heap*; anything else (calls, allocation, `$async`) falls back to the debugger round-trip and is flagged `not_inlinable`. A condition that cannot be type-checked at set time yields `ERR_DEBUG_CONDITION_COMPILE_FAILED`; one that throws at hit time **stops** the target (fail-safe) and reports the evaluation error.

## 2.8 Hardware Resource Limits and Fallbacks

| Resource | x86-64 | AArch64 | Fallback when exhausted |
| :--- | :--- | :--- | :--- |
| Instruction breakpoints | 4 (shared with watch) | up to 16 (`DBGBVRn`) | software `0xCC` / `BRK` (unless `$hw: true`) |
| Data watchpoints | 4 (`DR0`-`DR3`), length 1/2/4/8, naturally aligned | up to 16 (`DBGWVRn`), byte-select mask, 8-byte granule | page-protect (`PROT_NONE` on the page; a fault per access to that page, single-step the access) |
| Single-step | `RFLAGS.TF` | `PSTATE.SS` + `MDSCR_EL1.SS` | emulation of the instruction (rare, only for atomics sequences `LL/SC`: `LDXR`/`STXR` loops are stepped as one unit to avoid livelock) |
| Per-thread vs global | `DR7` L/G bits per thread context | per-`PE` | the engine programs every thread context of the target |

`LL/SC` caveat: single-stepping through a `LDXR ... STXR` loop clears the exclusive monitor and livelocks; the stepper recognises the pattern and sets a breakpoint after the `STXR` instead.

---

# 3. EXECUTION CONTROL, STEPPING & TIME-TRAVEL DEBUGGING (TTD)

## 3.1 Stepping Subsystem ($step_in, $step_over, $step_out, $stepi)
- The execution controller provides four fundamental stepping granularities:
  1. **Instruction Step (`$stepi`)**: Executes exactly one machine instruction via CPU trap flag (`RFLAGS.TF` on x86, `PSTATE.SS` on ARM64).
  2. **Step Into (`$step_in`)**: Advances to the next source code line, descending into called functions.
  3. **Step Over (`$step_over`)**: Sets a temporary breakpoint on the instruction immediately following function calls, stepping through without descending.
  4. **Step Out (`$step_out`)**: Inspects the Call Frame Information to locate the return address of the current frame and runs until return.

```vetra
# Execution stepping control commands
dbg.stepi();                         # advances single machine instruction
dbg.step_in();                       # steps into function call
dbg.step_over();                     # steps over current statement
dbg.step_out();                      # runs to end of current frame
```

## 3.2 Multi-Core & Per-Handle Stepping Isolation
- In multi-core and multi-handle environments, stepping a single handle (`$handle: "h_ingest"`) can cause deadlocks if other handles are frozen.
- **Stepping Modes**:
  - `freeze_all`: Halts all other hardware threads and handles while stepping the active handle.
  - `independent`: Allows background handles to continue running while stepping the active handle.

```vetra
dbg.set_stepping_mode(mode: independent, target_handle: "h_ingest");
```

## 3.3 Time-Travel Debugging (TTD) & Record/Replay
- **Record Phase**: Logs all non-deterministic events (hardware timer ticks, thread scheduling choices, I/O packets, DMA transfers, sensor reads) and creates periodic memory checkpoints.
- **Hardware Instruction Tracing**:
  - **Intel Processor Trace (Intel PT)**: Records highly compressed branch packets (`TNT`, `TIP`, `FUP`) with <2% overhead.
  - **ARM CoreSight ETM**: Embedded Trace Macrocell capturing instruction stream flow and register data traces.
- **Replay & Rewind (`$rewind`, `$replay`)**:
  - Restores the nearest memory checkpoint and reconstructs register state forward to reach any past execution timestamp.

```vetra
$ttd: ($name <- "flight_controller_ttd"){
    $record: true;
    $trace_backend: "intel_pt";      # Options: intel_pt, coresight_etm, memory_delta
    $snapshot_interval_ms: 100;
}

# Time-travel operations
dbg.rewind(cycles <- 500000);        # rewinds execution by 500,000 cycles
dbg.replay_to(timestamp <- "14:02:11.450");
```


## 3.4 Stepping Algorithm Details

| Command | Algorithm | Cost |
| :--- | :--- | :--- |
| `$stepi` | set `TF`/`SS`, resume one thread, wait for the single-step trap; `rep`-prefixed string instructions step per iteration unless `step_rep: whole` | `O(1)` |
| `$step_in` | range-step: single-step while `pc` stays within the current line's address ranges (`.debug_line` + `.debug_rnglists`); when a `call` is stepped, stop at the callee's post-prologue address if it has line info, otherwise behave as `step_over` ("step-over-no-debug") | `O(instructions in the line)`; uses *range stepping* (`vCont;r`) on RSP to avoid a stop per instruction |
| `$step_over` | like `step_in`, but for a `call` insert a temporary breakpoint at the return address with condition `CFA >= saved CFA` (correct under recursion) and resume | `O(1)` stops per call |
| `$step_out` | read the return address with the current CFI row, insert a temporary breakpoint there conditioned on `CFA > current CFA`, resume | `O(1)` |
| `until` / `run_to` | temporary breakpoint at target + `step_out` guard so the frame does not return first | `O(1)` |
| Fiber-aware stepping | stepping a `$routine`: stepping `await` / `$yield` / `~>` follows the *continuation* (the stepped routine is rescheduled by the engine, other routines keep running unless `freeze_all`) | `O(1)` extra |

Inlined functions: the stepper tracks the DWARF inlined-subroutine tree, so `step_in` enters an inlined call virtually (no machine call) and `step_out` leaves it virtually; the "is_stmt" and `discriminator` fields of `.debug_line` select which row of a multi-row address is the user-visible stop.

Signals while stepping: a signal arriving during a step is delivered according to the `handle` table; if it has a handler (`SIGALRM`), the stepper steps *over* the handler (breakpoint at the interrupted `pc`) unless `step_into_handlers: true`.

## 3.5 Time-Travel Debugging Internals

**What is recorded** (the closed list of nondeterminism sources):

| Source | Recorded how |
| :--- | :--- |
| System calls and their results (including buffers written back to user memory) | `seccomp-bpf` + `PTRACE_O_TRACESECCOMP` (Linux), `NtContinue` hooks (Windows); results copied into the trace |
| `RDTSC`/`RDTSCP`/`RDRAND`/`RDSEED`, `CPUID`, `XGETBV` | trapped through `PR_SET_TSC` / `ARCH_SET_CPUID` (Linux x86-64 CPUID faulting) or `mrs` traps (AArch64 `CNTVCT_EL0` via `CNTKCTL`) and logged |
| Asynchronous events: signals, interrupts, `$intr` bottom-half deliveries | position pinned by a retired-conditional-branch counter (`RCB`) + register state at delivery |
| Thread/routine scheduling | `$tc` decisions and OS context switches serialized onto one logical core during recording (like `rr`), or per-routine order logs in the Vetra scheduler |
| Memory-mapped I/O, DMA | device reads logged; DMA writes by non-recorded agents are snapshot-diffed at synchronization points |
| Shared memory with unrecorded processes | **unsupported** (`ERR_DEBUG_TTD_DIVERGED` detected via hash checks); recorded only if all writers are inside the recorded tree |

**Replay**: restore the nearest checkpoint (default every `100 ms` of target time, `$snapshot_interval_ms`; checkpoints are `fork`-style copy-on-write snapshots or `memory_delta` page diffs), then re-execute forward injecting recorded events at the exact `RCB`+register position. Reverse stepping/continue is "run forward from an earlier checkpoint, stop at the last matching event": for `reverse_continue` with a watchpoint the engine bisects between checkpoints (`O(log N)` replays of `<= 1 interval` each).

**Backends** (selectable via `$trace_backend`):

| Backend | Overhead | Granularity | Notes |
| :--- | :--- | :--- | :--- |
| `intel_pt` | `< 2%` record | instruction-exact reconstruction by decoding `TNT`/`TIP` with the binary | needs PT-capable CPU; decode cost `~50-100x` real time |
| `coresight_etm` | `< 5%` | same via ETMv4/ETE + ETR buffer | AArch64 server/embedded |
| `memory_delta` | `3x-10x` slowdown | store-level diffs between checkpoints | portable, works in VMs without PMU; coarse reverse steps |
| `rcb_replay` | `~1.2x` | event-level (rr model) | needs precise retired-conditional-branch counters |

Trace sizing: `~0.1-1 bit/instruction` with PT compression, i.e. `~0.3-3 GiB/hour` for a busy core; the ring capacity is `__dbg_ttd__` `$trace_ring_mb` (default `512`). When full, recording stops (`ERR_DEBUG_TTD_TRACE_FULL`) unless `$ring_mode: overwrite` keeps only the newest tail. **Limits**: GPU kernels are recorded as black boxes (inputs/outputs only); CPU-feature differences between record and replay machine cause `ERR_DEBUG_TTD_DIVERGED` unless CPUID faulting normalized them; `RDRAND` uses are replayed from the log.

```vetra
$async $fn:"reverse_to_last_write"(&mut DebugSession s, u64 vmem_addr) -> Result[StopEvent, DebugError] {
    await s.set_watchpoint(WatchSpec { vmem_addr: vmem_addr, size: 8, access: AccessKind::Write, condition: Option::None })?;
    $ret await s.reverse_continue();       # bisects between checkpoints; ASYNC
}
```

---

# 4. CALL STACK UNWINDING, FRAME INSPECTION & REGISTER STATE CAPTURE

## 4.1 Frame-Pointerless Call Stack Unwinding (CFI / .eh_frame)
- Modern optimized binaries omit the base frame pointer register (`RBP` / `FP`) to free an extra general-purpose register.
- The debug engine unwinds stacks by parsing Call Frame Information (CFI) tables embedded in the `.eh_frame` or `.debug_frame` ELF/PE sections:
  - **CFA (Canonical Frame Address)**: Computes $CFA = \text{Reg} + \text{Offset}$ at every instruction address.
  - **Return Address Location**: Resolves return addresses saved on stack relative to the CFA.

```vetra
$unwind: ($target_thread <- thread_0){
    # Frame 0: active leaf function
    $frame: 0 { $fn: "vector_normalize"; $pc: 0x7FFF004012A0; $cfa: 0x7FFFFFFFDE80; }
    # Frame 1: calling pipeline stage
    $frame: 1 { $fn: "stage_matrix_compute"; $pc: 0x7FFF00400F10; $cfa: 0x7FFFFFFFDF00; }
    # Frame 2: pipeline top-level driver
    $frame: 2 { $fn: "data_ingest_pipeline"; $pc: 0x7FFF004001A4; $cfa: 0x7FFFFFFFE020; }
}
```

## 4.2 Register State Inspection Across Architectures
- Captures full snapshots of CPU, GPU, and vector registers:

```vetra
$registers: ($target_pu <- "cpu_core_0"){
    # CISC x86-64 Registers
    $rax: 0x0000000000000001;  $rbx: 0x00007FFFFFFFDD10;
    $rcx: 0x0000000000000040;  $rdx: 0x00007FFF00800000;
    $rsi: 0x00007FFF00900000;  $rdi: 0x00007FFF00A00000;
    $rsp: 0x00007FFFFFFFDE78;  $rbp: 0x00007FFFFFFFDF00;
    $rip: 0x00007FFF004012A0;  $rflags: 0x00000206;

    # 512-bit Vector Register (AVX-512 ZMM0)
    $zmm0: [1.0, 0.5, 0.25, 0.125, 0.0, 0.0, 0.0, 0.0, 1.0, 0.5, 0.25, 0.125, 0.0, 0.0, 0.0, 0.0];
}
```

## 4.3 GPU Warp & SIMT State Capture
- Inspects GPU compute warps (NVIDIA) and wavefronts (AMD):
  - Programs Counters per warp.
  - **Active Lane Mask**: 32-bit or 64-bit mask showing which SIMT threads are active and which are masked off by branch divergence.
  - Register files allocated per CUDA thread.


## 4.4 Unwinding Paths and Fallbacks

Order of attempts per frame: (1) `.eh_frame_hdr` binary search -> FDE -> CFI program (Section 18.5); (2) `.debug_frame`; (3) frame-pointer chain (`RBP` / `X29`) when the function is marked `framepointer`; (4) heuristics for JIT frames (scan using the JIT scope descriptors registered by the interpreter engine) and for signal trampolines (`__restore_rt`, `_sigtramp`: recognised by CFI `S` augmentation); (5) stop with `ERR_DEBUG_UNWIND_FAILED` carrying the last good `pc`/`cfa`. Every step validates that the new `cfa` is above the previous one and inside the thread's stack range (or a known `$routine` stack segment); a violated invariant terminates the unwind rather than looping.

| Platform detail | Handling |
| :--- | :--- |
| AArch64 pointer authentication (`PACIASP`/`AUTIASP`) | return addresses are stripped with the PAC mask (`NT_ARM_PAC_MASK`) before symbolization; CFI op `DW_CFA_AARCH64_negate_ra_state` toggles the signed-RA state |
| x86-64 CET shadow stack | the shadow stack provides a verified return-address list; mismatch with the CFI-derived chain is reported as `stack corruption suspected` |
| Windows x64 | `.pdata`/`.xdata` unwind info (`UNWIND_CODE`) instead of `.eh_frame` |
| Leaf functions on AArch64 | `LR` (`X30`) is the return address until the first `STP x29, x30` |
| Tail calls | the caller frame is absent by design; `DW_TAG_call_site` with `DW_AT_call_tail_call` reconstructs a *virtual* frame marked `tail-call` |
| `$async` continuations | the continuation's logical stack (await chain) is shown as extra frames below the physical stack, from the `$micro_frame` chain (Section 13.1) |

## 4.5 Register File Catalogue

| Arch | Register groups exposed | Notes |
| :--- | :--- | :--- |
| x86-64 | `RAX`-`R15`, `RIP`, `RFLAGS`, segment bases `FS_BASE`/`GS_BASE`, `x87` stack, `MXCSR`, `XMM0-15`/`YMM0-15`/`ZMM0-31`, `K0-K7`, AMX tiles `TMM0-7` (+ `TILECFG`), debug registers `DR0-DR7` (read-only for the user) | extended state via `XSAVE` area (`NT_X86_XSTATE`) |
| AArch64 | `X0`-`X30`, `SP`, `PC`, `NZCV`, `V0-V31`, `FPSR`/`FPCR`, SVE `Z0-31`/`P0-15`/`FFR`/`VL`, SME `ZA`/`ZT0`/streaming mode bit, `TPIDR_EL0`, PAC keys (never exposed) | SVE/SME lengths read from `ZCR`/`SMCR` |
| GPU | per-lane VGPR/SGPR/predicate and per-warp `PC` | Section 22 |

Writing a register is `dbg.set_reg`; writes to `RIP`/`PC`, `RSP`/`SP` and `RFLAGS.TF` are allowed but logged in the TTD trace and refused in read-only sessions.

---

# 5. MEMORY INSPECTION, SANITIZERS & CACHE SNOOPING

## 5.1 Address Sanitizer Subsystem ($asan)
- **Shadow Memory Architecture**: Every 8 bytes of application memory are mapped to 1 byte of shadow memory.
- **Redzones & Poisoning**:
  - The runtime inserts poisoned redzones around memory allocations in arenas and stacks.
  - If a memory instruction accesses a poisoned shadow byte, the debug engine immediately triggers an `$asan` violation report.

```vetra
$asan: ($name <- "runtime_memory_sanitizer"){
    $shadow_scale: 8;                # 1 shadow byte per 8 application bytes
    $shadow_offset: 0x7FFF8000;
    $quarantine_size_mb: 256;        # delayed reuse of freed pointers to catch use-after-free
}
```

- **Trapped Memory Faults**:
  - `Heap-Buffer-Overflow`: Access beyond allocated boundary of `$mem` or dynamic buffers.
  - `Use-After-Free (UAF)`: Dereferencing pointers after arena compaction or `$gc` sweep.
  - `Double-Free`: Attempting to release an already freed arena segment.
  - `Stack-Use-After-Scope`: Accessing local struct pointers after function frame destruction.

## 5.2 Undefined Behavior & Memory Initialization Sanitizer ($msan / $ubsan)
- **Uninitialized Memory Reads**: Traps reads of memory buffers before initialization has occurred.
- **Alignment Violations**: Traps misaligned vector load/store instructions (`MOVAPS`, `VMOVUPS`).
- **Integer Arithmetic Traps**: Flags signed integer overflow/underflow, divide-by-zero, and invalid bit-shift operands.

## 5.3 Persistent Heap Arena & Leak Analyzer
- Validates heap arena health, detects unreferenced memory blocks not reachable from `$gc` roots, and audits `$dfrag` compaction effectiveness:

```vetra
report = dbg.audit_heap(arena <- persistent_heap_arena);
log("Leaked bytes: ", report.leaked_bytes, " Fragmentation index: ", report.frag_ratio);

# Inspecting __stackpointer__, __addr_trans_table__ & __addr_ref_table__ relocation telemetry
# Includes invariant logical $vmem addr -> backend (compute_node, coherence_domain, phys_tier, phys_ptr, route_reason, epoch)
dbg_dump_trans_table(tier <- VmemTier::Tier2Dram, limit <- 64u);
dbg_dump_ref_table(show_tombstoned <- true);
dbg_audit_compaction();
dbg_trace_elastic_route(window_ms <- 500u);
dbg_dedup_delta_summary(tier <- VmemTier::Tier2Dram);
```

- **Lock-Free Async Ring Snapshot Inspection, Host-Singleton Namespaces, Clone, ECC & Checkpoint Telemetry**: `dbg_audit_compaction()`, `dbg_trace_elastic_route(...)`, and `dbg_dedup_delta_summary(...)` consume lock-free SPSC/MPSC `$async_shadow_ring` snapshots (`$zero_stw_ebr: true`) across the host/VPS-wide singleton `$vmem` controller with **zero target-thread pauses** or STW barriers, surfacing per-`task_namespace_id` allocation boundaries (`E8310` guard), live async `__vetragot__` / `$tc` / `__stackpointer__` clone counts (`CloneScaleState`: `2^k` burst spawns vs. minimal-traffic despawns), clone failover work-steals (`E8311`), **`CE`/`DUE` bit-flip scrub rates & retired pages (`E8312`), `PWR_FAIL` flush logs (`E8313`), and single-slot lossless hypercompressed AEAD checkpoint status + `[30m..7d]` TTL countdown (`E8314`, zero plaintext key exposure)**, async daemon queue latency, shadow EBR flip duration (`ns`), anti-thrash `$anti_thrash_cooldown_us` (`250us`) stability windows, and **`L1`–`L5` catastrophic fallback / `$tier5_storage` WAL provenance (`E8309`)** alongside live compaction states (`$state_cmp_async_shadow_stage`, `$state_cmp_catastrophic_fallback`, `$state_cmp_clone_spawn_shard`, `$state_cmp_clone_drain_despawn`, `$state_cmp_ecc_failover_repair`, `$state_cmp_periodic_hw_ckpt`).
- **Relocation-, Cross-Fetch- & Co-Execution-Aware Watchpoints & TTD Reverse-Stepping**: Even as logical `$vmem` addresses stay 100% invariant in source watch expressions, Vetra simultaneously co-executes across **CPU + GPU + NPU/MPU** with barrier-free `$vmem` cross-fetch (`GPU -> CPU DRAM`, `CPU -> GPU VRAM`, `MPU -> DRAM/VRAM`), while `__stackpointer__` + `$tc` move physical backing (`VRAM ↔ DRAM ↔ ZRAM ↔ Storage`) asynchronously (`bg_bw_cap_pct <= 15%`) and rebalance compute to defeat `oom` / `cpufull` / `gpufull`. The Debug Engine transparently rebinds active hardware watchpoints (`DR0`–`DR7` / `DBGBVR`), `$asan`/`$msan` shadow bytes, DWARF CFA location expressions, and Time-Travel Debugging (`__dbg_ttd__`) replay deltas through **`__addr_trans_table__`** (`compute_node`, `coherence_domain`, `phys_tier`, `routing_reason`) and **`__addr_ref_table__`**, while catching any stale-epoch dereference (`StaleAddrRefError` `E8301`) with exact pre-flush provenance.
- **Redacted `$vmem`-Only Security, `Origin ± Delta` Materialization & `__vetragot__` Isolation**: `dbg_dump_trans_table`, `dbg_dump_ref_table`, `dbg_dedup_delta_summary`, DAP memory views, and TTD traces expose **only logical `$vmem` coordinates, materialized `origin ± delta` variable values per logical address, saved-byte totals, sanitized tier/compute tags, and `got_epoch` counters**—never revealing raw physical RAM/CPU/GPU/Storage addresses (`E8307`) or sealed [`__vetragot__`](../conventions/dunder-variables-and-special-identifiers.md) linking offsets (`E8306`), which rotate asynchronously via shadow EBR CSPRNG without breaking debugger stepping or CoW variable inspection.

## 5.4 Cache Line Snooping & Coherence Verification
- Inspects cache line state (`Modified`, `Exclusive`, `Shared`, `Invalid`) across physical cores.
- Verifies that `$clflush` successfully invalidated cache lines and `$clwb` wrote dirty data to DRAM.


## 5.5 Sanitizer Reference

| Sanitizer | Directive | What it detects | Mechanism | Overhead (CPU / memory) |
| :--- | :--- | :--- | :--- | :--- |
| Address | `$asan` | heap/stack/global overflow, use-after-free, use-after-return, use-after-scope, double/invalid free, `$vmem` out-of-allocation access | shadow memory + redzones + quarantine | `~2x` / `~2-3x` |
| Memory (uninit) | `$msan` | reads of uninitialized memory (value-level propagation) | bit-precise shadow + origin tracking | `~3x` / `~2x` |
| Undefined behavior | `$ubsan` | see check list below | inline checks, no shadow | `~1.2x` / none |
| Thread | `$tsan` | data races (happens-before violation) | vector clocks + 4-slot shadow cell per 8 bytes | `~5-15x` / `~5-10x` |
| Leak | part of `$asan` | unreachable blocks at exit/on demand | mark phase from roots, `$gc` roots included | exit-time only |
| Hardware-tag | `$asan { $hw_tags: true }` | spatial/temporal errors via 4-bit/8-bit tags | ARM MTE (`IRG`/`STG`, 16-byte granule, tag checking mode sync/async) or HWASan (TBI, 8-bit tags) | `< 2x` / `~10%` |

**ASan shadow encoding** (one shadow byte per 8 application bytes, `shadow = (addr >> 3) + $shadow_offset`): `0x00` all 8 bytes addressable; `0x01`..`0x07` first N bytes addressable (partial granule); negative/special values: `0xfa` heap left redzone, `0xfb` heap right redzone, `0xfd` freed heap, `0xf1` stack left redzone, `0xf2` stack mid redzone, `0xf3` stack right redzone, `0xf5` stack use-after-return, `0xf8` stack use-after-scope, `0xf9` global redzone, `0xf6` `$vmem` unallocated slot (Vetra), `0xf7` `$vmem` quarantined slot (Vetra). Default `$shadow_offset` `0x7FFF8000` on x86-64 (`0x1000000000` for AArch64 39-bit VA; computed per target by the linker). Quarantine is FIFO by bytes (`$quarantine_size_mb`, default `256`); redzones are `16`-`2048` bytes scaling with allocation size.

**UBSan check catalogue**: `add/sub/mul-overflow` (signed, only in `$debug`/checked profiles), `negate-overflow`, `divrem-overflow` (`INT_MIN / -1`, `% 0`), `shift-out-of-bounds`, `out-of-bounds` (array bound), `null` pointer use, `misaligned-pointer`, `pointer-overflow`, `float-cast-overflow`, `invalid-bool`, `invalid-enum`, `unreachable` reached, `missing-return`, `nonnull-argument`, `returns-nonnull`, `vla-bound`, `builtin` (`$clz(0)` style). Each is individually toggleable; a hit is a *report* (`vetra/sanitizerReport`, `ERR_DEBUG_SANITIZER_REPORT` payload) and by default halts; `recover: true` continues.

**TSan**: every 8-byte application word has `4` shadow cells `(tid, epoch, offset/size, is_write, is_atomic)`; each routine/thread keeps a vector clock; acquire/release operations in atomics, `$chan` send/recv, mutex lock/unlock, `$handle` completion and `$yield` hand-offs create happens-before edges. Races between `$routine`s on different workers are detected; two routines on one worker with no preemption point are *not* a race. TSan is invalid for `SISE` hard-real-time targets (perturbs timing) and is refused there.

> `$tsan` appears in [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md); `$asan`/`$msan`/`$ubsan` are specified here and in `memory-safety.md`.

## 5.6 Shadow Memory Cost Model & Interaction with `$vmem`

`$asan` shadow is allocated at `1/8` of the instrumented range lazily; `$vmem` relocation moves the corresponding shadow range with the data (shadow follows the data's tier; cold shadow ages to `$tier4_zram`/`$tier5_storage` with it). When a physical page moves, the shadow bytes are carried by the **same** compaction step, so logical-address shadow lookups stay valid across epochs; a lookup racing a move retries once on the new epoch (`E8301` is raised only if the *target* used a stale handle, never because of the sanitizer's own bookkeeping).

## 5.7 Sanitizer Report Format

A report is a structured value (also rendered as text): `kind`, `access` (`read|write`, size), `addr` (logical), `shadow_byte`, `alloc_stack` / `free_stack` (frames, as in Section 4), `region` (heap/stack/global/`$vmem` slot with tier tag), `tid/routine`, and `registry_code` when the fault corresponds to a registered code (`E8301`, `E8316`). No physical addresses and no secret contents are included.

---

# 6. DEBUGGING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)

The debug engine houses dedicated diagnostic analyzers tailored for each of the 4 execution models:

## 6.1 SISE Debugging (Single Instruction Single Execution)
- **Deterministic Cycle Validation**: Monitors hard real-time execution loops to verify that cycle counts remain deterministic across iterations.
- **Jitter & Latency Analysis**: Traps unexpected interrupt handling or cache miss delays that cause timing jitter.

```vetra
$dbg_concurrency: ($model <- SISE){
    $target_loop: "sise_realtime_loop";
    $max_allowable_jitter_cycles: 12;
    $trap_on_jitter: true;
}
```

## 6.2 SIME Debugging (Single Instruction Multiple Execution)
- **Vector Lane Value Inspector**: Inspects each vector element across 128-bit, 256-bit, and 512-bit vector units.
- **SIMD Divergence & Lane Predication Profiler**: Visualizes which threads in a warp or vector lane are active during branch conditions (`if-else`), quantifying SIMD efficiency loss.

```vetra
$dbg_concurrency: ($model <- SIME){
    $target_kernel: "sime_vector_engine";
    $inspect_lanes: true;
    $log_divergence: true;           # logs execution cycles wasted on masked-out lanes
}
```

## 6.3 MISE Debugging (Multiple Instruction Single Execution)
- **Triple-Modular Redundancy Consensus Inspector**:
  - Captures intermediate output values from all 3 independent instruction streams (primary, backup, analytic).
  - Logs comparison differentials before majority voting takes place.
- **Voting Fault Analysis (`intr(0xFA)`)**:
  - When the voting arbiter detects divergence beyond tolerance, the debug engine traps the fault, pauses all 3 streams, and identifies precisely which stream produced the erroneous calculation.

```vetra
$dbg_concurrency: ($model <- MISE){
    $target_unit: "mise_flight_actuator";
    $on_voting_fault: $fn:"diagnose_discrepancy"(stream1_val, stream2_val, stream3_val){
        log("MISE Voting Disparity Fault Trapped!");
        log("Stream 1: ", stream1_val);
        log("Stream 2: ", stream2_val);
        log("Stream 3: ", stream3_val);
        dbg.snapshot_all_threads();
    };
}
```

## 6.4 MIME Debugging (Multiple Instruction Multiple Execution)
- **Multi-Handle Deadlock & Starvation Detection**:
  - Builds dynamic Wait-For Graphs across all active handles (`h_ingest`, `h_compute`, `h_egress`).
  - Detects circular dependencies between async channels and unacknowledged messages.
- **Scatter-Gather Synchronization Verifier**:
  - Audits memory buffers during `scatter()` and `gather()` operations to prevent race conditions.

```vetra
$dbg_concurrency: ($model <- MIME){
    $deadlock_detector: true;
    $watch_handles: ["h_ingest", "h_compute", "h_egress"];
    $channel_timeout_ms: 50;
}
```

---

# 7. TRAFFIC CONTROLLER & CONGESTION PROFILING ($tc / $traffic_controller)

The debug engine taps into the **Traffic Controller** runtime to expose real-time network and memory bus telemetry:

## 7.1 Queue Depth & Latency Inspection ($p0, $p1, $p2)
- Visualizes instantaneous queue fill levels and packet dwell times across all priority bands:
  - `$p0`: Low-latency queue metrics.
  - `$p1`: Standard operational throughput.
  - `$p2`: Bulk / background telemetry.

```vetra
tc_snapshot = dbg.inspect_tc(tc_core);
log("Queue P0 depth: ", tc_snapshot.p0_depth, " latency_ns: ", tc_snapshot.p0_latency);
log("Queue P1 depth: ", tc_snapshot.p1_depth, " latency_ns: ", tc_snapshot.p1_latency);
log("Queue P2 depth: ", tc_snapshot.p2_depth, " latency_ns: ", tc_snapshot.p2_latency);
```

## 7.2 Backpressure Watermark Event Tracing
- Traps and logs transitions across queue capacity thresholds:
  - Engagement of backpressure when fill exceeds `$high_watermark` (e.g. 85%).
  - Disengagement of backpressure when fill falls below `$low_watermark` (e.g. 40%).
  - Logs backpressure actions executed (`throttle`, `pause`, `drop`, `reroute`).

## 7.3 Bus & DMA Contention Analysis
- Diagnoses memory bandwidth bottlenecks and PCIe/CXL link saturation across multiple competing worker handles.

---

# 8. STATE MACHINE DEBUG ENGINE ($stmac)

## 8.1 The State Struct Invariant & Atomic Transition Tracing
- **CRITICAL INVARIANT**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **Atomic Pointer Swap Tracing**:
  - The debug engine hooks into state transitions and records every atomic pointer swap ($\text{ActiveStatePointer} \leftarrow \&\text{TargetStateStruct}$).
  - Maintains a chronological ring buffer of state transitions with nanosecond timestamps.

```vetra
# Definition of individual state structs
$struct: $state_init {
    $id: 0;
    $name: "INITIALIZING";
    $timestamp: 0;
}

$struct: $state_processing {
    $id: 1;
    $name: "PROCESSING";
    $timestamp: 0;
}

$struct: $state_fault {
    $id: 2;
    $name: "FAULTED";
    $timestamp: 0;
}

# State machine debug hooks
$dbg_stmac: ($target <- "telemetry_fsm"){
    $trace_transitions: true;
    $on_transition: $fn:"log_transition"(from_state, to_state, trigger_signal){
        log("State transition: ", from_state.$name, " -> ", to_state.$name, " on signal: ", trigger_signal);
    };
}
```

## 8.2 Guard Condition Evaluation Inspector
- Evaluates transition guards in real-time, logging exactly why a state transition passed or failed.

## 8.3 Continuous Integration Numerical Solvers Stability (Euler / RK4)
- For continuous linear and non-linear systems, the debug engine monitors numerical stability:
  - Detects step-size stiffness, truncation error accumulation, and runaway numerical divergences.

## 8.4 Chaotic Orbit Attractor Divergence Inspector
- For non-linear chaotic systems (e.g., Lorenz attractor), the inspector tracks orbit divergence:
  - Flags when trajectory drift between synchronized instances exceeds the Lyapunov threshold (`>>>`).

---

# 9. STREAMING PIPELINE DEBUGGING ($pl)

## 9.1 Pipelined Stream Peeking (|>)
- Allows non-invasive peeking into data flowing through the `|>` pipe operator without blocking or copying the streaming payload:

```vetra
$dbg_pipeline: ($target <- "data_ingest_pipeline"){
    $peek_stage: 2 <- $fn:"inspect_intermediate"(tensor_data){
        if (tensor_data.has_nan()){
            log("NaN values detected after Stage 2 filter!");
            dbg.pause_pipeline("data_ingest_pipeline");
        }
    };
}
```

## 9.2 Async Task & Acknowledgment Tracer (async, await, ack)
- Tracks every lightweight async thread spawned by `$async`.
- Verifies that every consumed buffer receives an explicit `ack` signal.
- Identifies unacknowledged buffers causing memory leaks or upstream pipeline backpressure stalls.

## 9.3 Stage Bottleneck & Latency Profiling
- Measures execution time spent in each individual stage to construct flame graphs and isolate compute bottlenecks.

---

# 10. POLYGLOT FOREIGN BRIDGE DEBUGGER ($translate: true)

## 10.1 Cross-Boundary Stack Unwinding
- Seamlessly bridges native execution frames and foreign language execution frames (C++, Python, Rust):
  - When native code calls a translated Python kernel, the debug engine unwinds both the native C stack and the Python interpreter virtual frame stack.

```vetra
$unwind_polyglot: {
    $frame: 0 { $lang: "native";  $fn: "matrix_dot";           $pc: 0x7FFF0010; }
    $frame: 1 { $lang: "python";  $fn: "forward_pass";         $file: "model.py"; $line: 42; }
    $frame: 2 { $lang: "native";  $fn: "data_ingest_pipeline"; $pc: 0x7FFF0080; }
}
```

## 10.2 Python GIL State & Contention Profiler
- Tracks Python Global Interpreter Lock (GIL) transitions:
  - Verifies that `$gil: release` was invoked before intensive multi-core computations.
  - Warns if worker handles stall waiting to acquire the GIL (`$gil: acquire`).

## 10.3 DLPack Zero-Copy Tensor Pointer Validation
- Audits shared tensor pointers (`<&->`):
  - Validates underlying memory address bounds, byte strides, data type sizes, and device memory residency (CPU DRAM vs GPU VRAM).

---

# 11. CISC (x86-64) VS. RISC (ARM64) VS. GPU DEBUG ENGINE MATRIX

The debug engine abstracts architectural differences through a unified diagnostic interface:

| Debug Feature | x86-64 CISC Architecture | ARM64 RISC Architecture | GPU Accelerator Debugger |
| :--- | :--- | :--- | :--- |
| **Hardware Breakpoints** | `DR0`–`DR3` + `DR7` control register | `DBGBVRn` / `DBGBCRn` registers | Hardware instruction breakpoint traps |
| **Data Watchpoints** | `DR0`–`DR3` (read/write condition in `DR7`) | `DBGWVRn` / `DBGWCRn` registers | Global/Shared memory address watchpoints |
| **Software Trap Opcode** | `0xCC` (`INT 3`) | `0xD4200000` (`BRK #0`) | `BPT.TRAP` (NVIDIA SASS) / `S_TRAP 2` (AMD GCN/RDNA) instruction |
| **Single-Step Flag** | `RFLAGS.TF` (Trap Flag) | `PSTATE.SS` (Software Step) | Single-warp clock-step execution |
| **Instruction Tracing** | Intel Processor Trace (Intel PT) | ARM CoreSight ETM / ITM | NVIDIA NVBit / AMD ROCm Tracer |
| **Stack Unwinding CFI** | `.eh_frame` (DWARF CFA = RSP/RBP + off) | `.eh_frame` (DWARF CFA = SP/X29 + off) | NVIDIA `.nv_fatbin` Call Frame Tables |
| **Vector State Capture** | AVX-512 `ZMM0`–`ZMM31` (512-bit) | SVE2 `Z0`–`Z31` + `P0`–`P15` masks | SIMT 32-thread / 64-thread Vector Regs |
| **Memory Consistency Races** | Total Store Order (TSO) race detection | Weakly Ordered Memory race checks | Warp synchronization & Barrier race checks |
| **Shadow Memory Mapping** | Fixed high-address shadow mapping | Top-Byte Ignore (TBI) shadow tags | Unified Virtual Memory (UVM) shadow |

---

# 12. BOOTSTRAP INTROSPECTION & COMPILER MISCOMPILATION DIAGNOSTICS

## 12.1 Debugging the Unbootstrapped Compiler (Early-Stage Diagnostic Pipeline)
During the early phases of bootstrapping (Stage 0 $\rightarrow$ Stage 1 $\rightarrow$ Stage 2), the compiler is compiling itself, but full DWARF v5 or CodeView debug symbols, runtime stack unwinding tables, and address sanitizers might not yet be functional.
The **Code Debug Engine** provides a dedicated bootstrap introspection mode (`$std::debug::bootstrap`):
- **Raw Function Data Inspection**: Dumps the per-function working data of a declaration (before lowering to VBF) with source code coordinates directly to console streams; the dump covers one function at a time, never a program-wide tree.
- **SSA Virtual Register Tracing**: Captures value flow across virtual registers (`%0`, `%1`, ...) before register allocation to detect incorrect constant folding or dead-code elimination.
- **Control Flow Graph (CFG) Verifier**: Runs graph reachability and dominator tree validation after every optimization pass to identify broken basic block branches.

```
       Stage 1 Compiler Source (.vtra)
                      |
           [Front-End Parser] ------> [Debug Hook: Function Data Dump]
                      |
           [Mid-End SSA Lowering] --> [Debug Hook: SSA Value Flow Trace]
                      |
           [Optimization Passes] ---> [Debug Hook: Pass Differential Auditor]
                      |
           [Back-End Code Gen] -----> [Debug Hook: Binary Instruction Disassembler]
                      |
           Emitted Stage 2 Binary
```

## 12.2 Compiler Miscompilation Bug Hunting (Bisection & Hash Comparison)
A critical challenge in self-hosting compilers is a "miscompilation": when Stage 1 introduces a subtle bug that compiles valid code incorrectly, causing the resulting Stage 2 compiler to crash or generate invalid executables.
The debug engine provides automated miscompilation bisection:
1. **Per-Function Object Diffing**: Compares the `.text` byte sequences of individual functions between Stage 2 and Stage 3 to isolate the exact functions containing diverging machine code.
2. **Pass Bisection Engine**: Automatically toggles optimization passes (e.g. LICM, Loop Unrolling, Vectorization, Escape Analysis) using binary search to identify the single optimization pass responsible for generating corrupted instructions.
3. **Reproducibility Comparator**: Verifies whether code differences are benign (such as non-deterministic symbol ordering or timestamp padding) or true semantic miscompilations.

## 12.3 Time-Travel Debugging (TTD) of Compiler Phases
The debug engine's Time-Travel Debugging subsystem records instruction traces and memory writes during self-hosting compilation runs:
- Allows compiler developers to step backwards (`step_back`) through the compiler's own execution to trace where an SSA variable was assigned an incorrect type or value.
- Reconstructs compiler stack frames and lexical scopes at the exact point of compiler crash or assertion failure without rerunning the entire build pipeline.

## 12.4 Bootstrap Debugger State Machine

Every state in the bootstrap debugging lifecycle is modeled strictly as an individual `$struct` (`E4001`). The machine uses the edge-list form (Form E) of [`state-machines.md`](../conventions/state-machines.md) Section 1.6.1.

```vetra
$struct: $state_dbg_bootstrap_attached {
    u8  target_stage;            # 0, 1 or 2
    u32 compiler_pid;
    u64 session_timestamp;
}

$struct: $state_dbg_compiler_pass_tracing {
    str active_pass_name;
    u64 ir_instruction_count;
    u64 pass_duration_us;
}

$struct: $state_dbg_ir_verification_active {
    u32  basic_blocks_checked;
    bool dominator_tree_valid;
    bool ssa_def_use_valid;
}

$struct: $state_dbg_miscompile_detected {
    str offending_pass;
    str function_symbol;
    u64 divergence_offset;
    Arr[u8:32] expected_hash;
    Arr[u8:32] actual_hash;
}

$struct: $state_dbg_bootstrap_verified_clean {
    u32  total_passes_verified;
    u64  functions_audited;
    bool zero_regressions_confirmed;
}

$struct: $state_dbg_ttd_rewinding {
    u16  target_pass_index;
    u32  restored_ssa_snapshots;
    bool watchpoint_rearmed;
}

$stmac: ($name <- "bootstrap_debug_session_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_dbg_bootstrap_attached, $struct:$state_dbg_compiler_pass_tracing,
              $struct:$state_dbg_ir_verification_active, $struct:$state_dbg_miscompile_detected,
              $struct:$state_dbg_bootstrap_verified_clean, $struct:$state_dbg_ttd_rewinding];
    $init: $struct:$state_dbg_bootstrap_attached;

    $transition: (from: $state_dbg_bootstrap_attached,     to: $state_dbg_compiler_pass_tracing,     on: "pass_begin");
    $transition: (from: $state_dbg_compiler_pass_tracing,  to: $state_dbg_ir_verification_active,    on: "pass_end");
    $transition: (from: $state_dbg_ir_verification_active, to: $state_dbg_compiler_pass_tracing,     on: "verify_ok_next_pass");
    $transition: (from: $state_dbg_ir_verification_active, to: $state_dbg_miscompile_detected,       on: "hash_mismatch");
    $transition: (from: $state_dbg_ir_verification_active, to: $state_dbg_bootstrap_verified_clean,  on: "all_passes_verified");
    $transition: (from: $state_dbg_miscompile_detected,    to: $state_dbg_ttd_rewinding,             on: "rewind_requested");
    $transition: (from: $state_dbg_ttd_rewinding,          to: $state_dbg_compiler_pass_tracing,     on: "rewind_done");
}
```

The `$state_dbg_miscompile_detected` state is terminal for a bisection round: the driver (Section 12.2) either rewinds through TTD or ends the session; `$state_dbg_bootstrap_verified_clean` is the only accepting state. The state-pointer commit of every transition is the single internal gate of the machine (see `state-machines.md` Section 1.6.2); all inspection reads are wait-free seqlock snapshots.

## 12.5 Bootstrap Debugger Classes & Implementations

`$std::debug::bootstrap` (module path per [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md)) exports one record type and one class. All methods are `COMPUTE` (pure, no I/O); I/O of the trace goes through Section 17 channels.

```vetra
$struct: CompilerPassTraceRecord {
    u16        pass_index;
    str        pass_name;
    Arr[u8:32] pre_pass_ir_hash;      # BLAKE3-256 of the canonical IR dump before the pass
    Arr[u8:32] post_pass_ir_hash;     # ... after the pass
    u32        instructions_eliminated;
}

$cls: "BootstrapDebugger" {
    $field: u8                            target_stage;
    $field: Arr[CompilerPassTraceRecord:64] pass_records;
    $field: u32                           recorded_passes_count;
    $field: bool                          miscompilation_found;

    $static $mtd:"new"(u8 stage) -> BootstrapDebugger {
        $ret BootstrapDebugger {
            target_stage: stage,
            pass_records: $zeroed(),
            recorded_passes_count: 0,
            miscompilation_found: false
        };
    }

    # Records one pass; returns false (never panics) when the 64-slot table is full.
    $mtd:"audit_pass"(str pass_name, Arr[u8:32] pre_hash, Arr[u8:32] post_hash, u32 pruned_count) -> bool {
        if ($cslf.recorded_passes_count >= 64) { $ret false; }
        $cslf.pass_records[$cslf.recorded_passes_count as usize] = CompilerPassTraceRecord {
            pass_index: $cslf.recorded_passes_count as u16,
            pass_name: pass_name,
            pre_pass_ir_hash: pre_hash,
            post_pass_ir_hash: post_hash,
            instructions_eliminated: pruned_count
        };
        $cslf.recorded_passes_count += 1;
        $ret true;
    }

    # Compares per-function .text hashes of two stages; returns the index of the first
    # diverging function or -1 when all `count` functions match. O(count) hash compares.
    $mtd:"bisect_miscompilation"(&Arr[Arr[u8:32]:32] stage2_hashes, &Arr[Arr[u8:32]:32] stage3_hashes, u32 count) -> i32 {
        for ($var: u32 i in 0..count) {
            if (stage2_hashes[i as usize] != stage3_hashes[i as usize]) {
                $cslf.miscompilation_found = true;
                $ret i as i32;
            }
        }
        $ret -1;
    }
}
```

> Limits: `pass_records` holds 64 passes and the per-call hash windows hold 32 functions; larger compilers call `bisect_miscompilation` in windows of 32 (Section 12.2 drives this loop). Hash equality uses the array `==` operator (constant length 32, no early-exit side channel is required because the hashes are public build artifacts).

# 13. CONCURRENT ROUTINE, PIPELINE TIMING & WORKER POOL DEBUGGER

Debugging massively concurrent systems spanning tens of thousands of routines and superscalar pipelines requires structured visibility across all H-T-W-R layers:

## 13.1 Live Multi-Scale Routine & Continuation Frame Inspector
- **`dbg_dump_routines [--tier=routine|micro|nano|all]`**: Enumerates every active `$routine`, reconstructs logical async await chains from stackless `$micro_frame` structs (`$tny-ptr` table walk), and inspects pinned `$nano_reg_ctx` slots without stopping unrelated real-time `$p0` rings.

## 13.2 Microprocessor Pipeline Stage & Hazard Timeline Visualizer
- Captures cycle-accurate stage occupancy matrices across `$latch` boundaries and `$rob` slots for `none`, `serial`, and `parallel` pipelines:

```text
Cycle | IF       | ID       | EX (W=2)       | MEM      | WB / ROB Retire | Hazard Event
------+----------+----------+----------------+----------+-----------------+------------------------
C04   | pkt#104  | pkt#103  | pkt#101, #102  | pkt#100  | pkt#099         | EX >>| ID ($forward ok)
C05   | pkt#105  | pkt#104  | [STALL BUBBLE] | pkt#102  | pkt#100, #101   | $tc $high_watermark hit
C06   | [FLUSH]  | [FLUSH]  | pkt#104        | -        | pkt#102         | ROB branch squash @ #103
```

## 13.3 `$chan` / `$select` Wait-For Deadlock Detector & `$tc` Work-Steal Heatmaps
- **Wait-For Cycle Graph**: Periodically traverses blocked `$routine` and `$micro_routine` wait nodes across `$chan[T]` queues and `$select` arms, flagging circular waits (`R_a -> ch1 -> R_b -> ch2 -> R_a`) immediately with exact line attribution.
- **`dbg_tc_heatmap`**: Visualizes per-SMT-hyperthread Chase-Lev deque depths, sibling vs. cross-socket `$steal` frequencies, `$tc` watermark stall durations, **simultaneous `CPU + GPU + MPU` co-execution utilization lanes**, live **`CPU ↔ GPU ↔ MPU` compute-offload / `RAM/VRAM ↔ Storage` spill events** (`anti_oom`, `anti_cpufull`, `anti_gpufull`), barrier-free cross-fetch traffic (`GPU -> CPU DRAM`, `CPU -> GPU VRAM`, `MPU -> DRAM/VRAM`), **host/VPS-wide multi-`.vtra` `task_namespace_id` occupancy, `2^k` exponential clone spawn / minimal-traffic despawn timelines (`$got_shard_clone`, `$tc_worker_clone`, `$sp_mover_clone`), clone heartbeat failover (`E8311`), hardware ECC `CE`/`DUE` scrub & page-retirement counters (`E8312`), `PWR_FAIL` flush telemetry (`E8313`), single-slot lossless AEAD checkpoint compression ratios / `$boot_hot_ckpt_zone` TTLs (`E8314`), async `$async_shadow_ring` queue latency, shadow EBR flip duration (`ns`), `$anti_thrash_cooldown_us` hysteresis windows, `bg_bw_cap_pct <= 15%` bandwidth enforcement, and any `L1`–`L5` catastrophic fallback / `$tier5_storage` WAL activations (`E8309`)** emitted lock-free by `dbg_trace_elastic_route(...)`.

## 13.4 Hardware-Assisted DWARF/DAP Telemetry & Reverse-Execution Pipeline (`$pl`)

```vetra
$pl: ($name <- "dap_telemetry_inspect_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "dap_tc_governor";
    $stage: "IF"  <- $micro_routine:"poll_dap_ring"()         |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"decode_dwarf_expr"()      |> $latch[ID_EX];
    $stage: "EX"  <- $micro_routine:"eval_watchpoint_mask"()  |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"snapshot_vmem_delta"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"emit_dap_event"();
}
```

---

# 14. OPTIONAL SEMICOLON LINE MAPPING & DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) DEBUGGER INTROSPECTION

## 14.1 EOL Optional-Semicolon Line & Sub-Segment Mapping
- **Line-Table Alignment**: Because `;` is optional at line endings (`compilation-engine.md`), the Debug Engine maps each EOL virtual `$TOK_SEMI` directly to a DWARF v5 / DAP source coordinate `(line, stmt_col_span)` so `$step_over` / `$step_in` advance cleanly line-by-line without requiring trailing semicolons. When multiple `;`-separated statements share one physical line (or when Best-Practice `;` terminators are present), sub-statement column spans remain individually steppable.
- **Directive Filtering**: Watch expressions and `$breakpoint` resolvers inspect the active `$iffn`/`$ifcls`/`$ifstruct`...`$endif` state from DWARF compile-unit tables so disabled branches are grayed out / unbreakable with explicit `BreakpointUnverified_InactiveDirective` status.

## 14.2 Two Pseudo-Parallel-Concurrent Debugger Workers with Slight Delta ($\Delta$) (`__par_dep__` / `__dep_delta__`)
- **Worker 1 (`Debugger Lead Symbol & Relocation Indexer`, cursor $t + \Delta$)**: Runs slightly ahead of interactive stepping/inspection (`__dep_delta__`) to populate `ConcurrentFwdSymTable`, DWARF v5 DIE cross-references, and JIT symbol maps—ensuring that watch expressions, `$inptreval` probes, conditional breakpoints, and type previews referencing `$fn`/`$cls`/`$struct`/containers declared *further down in the file* resolve instantaneously even before execution reaches those source lines.
- **Worker 2 (`Debugger Trailing Stepper & TTD Rewinder`, cursor $t$)**: Trails by $\Delta$ driving single-instruction/source stepping, `DR0`–`DR7`/`DBGBVR` hardware traps, and Time-Travel Debugging (`rewind`/`replay`) with zero dependency-order failures.
- **Phase-0 Control & Best Practice**: Honors `__par_dep__` (`"on"`/`"off"`) and `__dep_delta__` ([dunder-variables-and-special-identifiers.md](../conventions/dunder-variables-and-special-identifiers.md)). Keeping independent types/helpers at the top and dependent logic below remains best practice so live watches and stack traces match natural reading order.

---

# 15. DYNAMIC DEBUG & WATCHPOINT HOOKS (`$std::hooks`)

The Debug Engine connects directly to [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks::engines` & `$std::hooks::code_segments`) so live debugging sessions can attach and detach `RemovableHandle` watchpoints without recompiling:
- **Compiler & Pass Introspection (`CompilerPassHookPoint`)**: Attach `OnAstParse`, `OnSsaLower`, `OnOptPass`, and `OnJitEmit` hooks to dump IR diffs or bisect miscompilations.
- **Live Slab & State Machine Watchpoints (`DataSlabHookPoint`, `ObjectStateHookPoint`)**: Trap `OnWrite`, `OnPageMigrate`, `PreTransition`, and `PostTransition` events directly into Time-Travel Debugging (`rewind`/`replay`) and `dbg_tc_heatmap`.

## 15.1 Hook-to-Debugger Binding Rules

| Hook point | Debugger surface | Delivery | Execution class | Cost / note |
| :--- | :--- | :--- | :--- | :--- |
| `DataSlabHookKind::OnWrite` / `OnRead` | data breakpoint (`setDataBreakpoints`, Section 17) | trap, then a `Sync` callback on the faulting routine | COMPUTE (watch) | slabs `>= 1` page use page-protection (~1-2 us per trap); smaller values are instrumented; when `DR0`-`DR3` / `DBGWVR` slots are free the engine prefers hardware watchpoints (`ERR_DEBUG_HW_SLOTS_EXHAUSTED` triggers the page-protect fallback) |
| `DataSlabHookKind::OnPageMigrate` | TTD event marker + `dbg_tc_heatmap` sample | `AsyncShadowRing`, delivered after the migration DMA completes | ASYNC | carries `(from_tier, to_tier, bytes)` across the six `$vmem` tiers |
| `ObjectStateHookKind::PreTransition` / `PostTransition` | `$stmac` transition breakpoint, state-diff view | `Sync` (pre) / `AsyncShadowRing` (post) | COMPUTE / ASYNC | a pre-hook may veto the transition only when registered with `allow_mutate` and the debug session holds the target stopped |
| `CompilerPassHookPoint::OnOptPass` | IR diff dump, miscompilation bisect (Section 12) | `Sync` on the compiler worker | COMPUTE | always off in `$release` builds without `--debug-hooks` |
| `PipelineHookPoint` (`__pipeline__` slot commit) | pipeline inspector (Section 16) | read-only tap; never mutates | ASYNC | the slot commit itself stays the SYNC-GATE; the tap observes after the commit |

Rules: (1) hooks registered by a debug session are tagged with the session id so `detach_all_for(target_id)` on disconnect removes every one of them and an abandoned session cannot leave probes behind; (2) a debugger hook body must be `COMPUTE` and bounded (the registry fault counter disables a hook after `HookErrorPolicy` faults, which surfaces as a `breakpoint` event with `verified=false`); (3) hooks never run on a stopped target's behalf: while the inferior is stopped, queued `AsyncShadowRing` events are retained and delivered in ring order after resume; (4) a watchpoint hook counts toward the same limits as native watchpoints (Section 2).

## 15.2 Worked Example: Watch a Slab Field and Record a Bisect Point (Pure Vetra)

```vetra
$import: $std::hooks::engines::{CompilerPassHookPoint};
$import: $std::hooks::code_segments::{DataSlabHookPoint, ObjectStateHookPoint};
$import: $std::hooks::core::{HookRegistry, HookPriority, HookMode, HookModeKind, HookContext, RemovableHandle, HookGuard};

# Observe-only callback: None = do not replace the payload.
$fn:"on_balance_write"(&HookContext ctx, Any payload) -> Option[Any] {
    $std::debug::dbg_note(f"write to watched slab, hook={ctx.hook_id}");   # COMPUTE: appends to the TTD ring
    $ret None;
}

$fn:"attach_balance_watch"(HookRegistry reg, HookGuard guard) -> Result[$void, DebugError] {
    $var: HookMode mode <- HookMode { kind: HookModeKind::Sync, prepend: false, allow_mutate: false, dni_safe: false, isr_safe: false, always_call: false };
    $var: RemovableHandle h <- reg.register("slab:account_balance", "on_write", on_balance_write, HookPriority { level: 100 }, mode)?;
    guard.track(h);                    # removed automatically when the debug session's guard leaves scope
    $ret Ok($void);
}

$test: "debug_watch_detach_is_complete" {
    $var: HookRegistry reg <- HookRegistry::new();
    $var: HookGuard guard <- HookGuard::new();
    $assert: attach_balance_watch(reg, guard).is_ok();
    $assert: reg.count() == 1;
    guard.release();                   # session disconnect
    $assert: reg.count() == 0;
}
```

> **PENDING CONVENTION (R2-DBG-15)**: `$std::debug::dbg_note`, `HookRegistry::new`, `HookGuard::new` / `release` and the `"slab:<name>"` target-id syntax are used here as the natural completions of [`std-hooks-library.md`](../std/core/std-hooks-library.md) Section 2; they are not yet specified there. Errors use `DebugError` (`ERR_DEBUG_HW_SLOTS_EXHAUSTED`, `ERR_DEBUG_WATCH_UNALIGNED`, `ERR_DEBUG_TARGET_RUNNING`) from Section 24.

---

# 16. HYPER-ASYNC TELEMETRY, MINIMAL INTERNAL/BACKEND SYNC GATES, `__pipeline__` INSPECTION & CRASH PAUSE

The Vetra Debug Engine provides non-intrusive introspection across Vetra's **Hyper-Async with Minimal Internal/Backend Synchronous Gates** execution fabric ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary operations execute synchronously (trap-entry top half, breakpoint-patch page-table/TLB commit, `$panic` unwind/abort trap entry, `$vmem` fault quarantine, and catastrophic crash freeze; hardware register arming is `ASYNC` but ordered before `resume`), while **everything else**—PMU probe sampling, trace streaming, DWARF v5 unwinding, `$spec_predict` telemetry, and DAP host protocol I/O—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 16.1 Zero-Overhead Asynchronous Execution Probes
- **Lock-Free Event Tap**: Debug probes and trace loggers write into cache-aligned circular ring buffers asynchronously via hardware performance counters and PMU registers without stalling execution units.
- **Non-Blocking Telemetry**: Live variable sampling, stack unwinds, and DWARF v5 address translations operate asynchronously in background worker threads.

## 16.2 Real-Time Inspection of Ring-0 `__pipeline__`
- The Debug Engine provides real-time visibility into the Ring-0 internal waitlist pipeline: **`__pipeline__`**.
- **Supervisory Telemetry**: Displays the current depth, priority tier distribution, and predecessor dependency graphs of waitlisted instructions without disturbing Ring-0 scheduler timings.
- **PB-FCFE Latency Profiling**: Measures wait times from submission to dispatch to diagnose concurrency bottlenecks.

## 16.3 Multi-Step Lookahead Telemetry (`$spec_predict`)
- Monitors the efficiency of the predictive staging engine:
  - **Prediction Hit-Rate Profiling**: Tracks whether anticipated $K$-step branch paths and kernel calls materialized accurately.
  - **Near-Miss Locality Metrics**: Measures the percentage of pre-staged memory blocks and pre-armed MPU/GPU pipeline configurations successfully reused by adjacent execution branches (confirming zero-loss operation).

## 16.4 Rate Limiter & Worker Pool Elasticity Diagnostics
- Telemetry displays token-bucket depletion rates, kernel throttle events, and worker pool dynamic scale-up/scale-down cycles.
- Logs Traffic Controller OS giveaway instances, showing when and how long Vetra yielded CPU/GPU resources to host background services.

## 16.5 Free-Only `$vmem` Security & Boundary Audit
- Continuously audits the `$vmem` physical page translation table to verify that **zero host OS or foreign allocated addresses are mapped**.
- Alerts instantly if any attempt is made to reference unauthorized or allocated host memory (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`, `E8316`).

## 16.6 Catastrophic Crash Interception & Deterministic Synchronous Pause
- If an unhandled panic, fatal bus error, or hardware trap trips:
  1. The Debug Engine intercepts the exception and suppresses immediate process termination.
  2. Triggers **Deterministic Synchronous Crash Pause**: freezes all asynchronous pipelines, drains volatile hardware rings into non-volatile debug dumps, and exposes interactive post-mortem debugging.
  3. Preserves the exact micro-architectural state for root-cause analysis without losing diagnostic context.

## 16.7 Formal Asynchronous Debug State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Debug State Machine Phase (E4001 compliance)
$struct: $state_adbg_idle                     { u64 timestamp; }
$struct: $state_adbg_sampling_probes          { u32 probe_id; u64 pmu_cycles; }
$struct: $state_adbg_pipeline_inspecting      { u32 waitlist_depth; u8 highest_priority_tier; }
$struct: $state_adbg_lookahead_evaluating     { f32 prediction_accuracy; f32 near_miss_reuse_ratio; }
$struct: $state_adbg_vmem_auditing            { u32 verified_free_pages; bool zero_foreign_overlap; }
$struct: $state_adbg_catastrophic_trap_intercepted { u32 fatal_error_code; u64 faulting_ip; }
$struct: $state_adbg_sync_pause_active        { u32 frozen_fibers_count; u64 core_dump_bytes; }

$stmac: ($name <- "AsyncDebugTelemetryFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_adbg_idle, $struct:$state_adbg_sampling_probes,
              $struct:$state_adbg_pipeline_inspecting, $struct:$state_adbg_lookahead_evaluating,
              $struct:$state_adbg_vmem_auditing, $struct:$state_adbg_catastrophic_trap_intercepted,
              $struct:$state_adbg_sync_pause_active];
    $init: $struct:$state_adbg_idle;

    $transition: (from: $state_adbg_idle,                          to: $state_adbg_sampling_probes,                on: "sample_tick");
    $transition: (from: $state_adbg_sampling_probes,               to: $state_adbg_pipeline_inspecting,            on: "inspect_ring0_pipeline");
    $transition: (from: $state_adbg_pipeline_inspecting,           to: $state_adbg_lookahead_evaluating,           on: "profile_lookahead");
    $transition: (from: $state_adbg_lookahead_evaluating,          to: $state_adbg_vmem_auditing,                  on: "audit_vmem_bounds");
    $transition: (from: $state_adbg_vmem_auditing,                 to: $state_adbg_idle,                           on: "telemetry_cycle_complete");
    $transition: (from: $state_adbg_sampling_probes,               to: $state_adbg_catastrophic_trap_intercepted,  on: "hardware_trap_fired");
    $transition: (from: $state_adbg_catastrophic_trap_intercepted, to: $state_adbg_sync_pause_active,              on: "engage_synchronous_crash_pause");
    $transition: (from: $state_adbg_sync_pause_active,             to: $state_adbg_idle,                           on: "debugger_resumed_or_detached");
}
```

Reachability: `$state_adbg_catastrophic_trap_intercepted` is entered only from `sampling_probes` in this diagram because PMU sampling is the always-armed probe; hardware traps raised in other states are queued by the top-half (they set a pending-trap flag in the `__pipeline__` slot) and are taken at the next `sampling_probes` entry, bounded by one `sample_tick` (default `1 ms`). A trap that cannot wait (`#MC`, `ECC` `DUE`) bypasses the queue and forces `engage_synchronous_crash_pause` directly (Section 16.6).

## 16.8 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Class | Operations & Rationale |
| :--- | :--- | :--- |
| **Hardware breakpoint/watchpoint register arm** (`DR0-DR7`, `DBGBVR`, `DBGWVR`, GPU trap regs) | `ASYNC` (ordered) | The privileged register write is issued as an async request (`PTRACE_POKEUSER` / `SetThreadContext` / hypervisor MSR write); `resume` is gated on the arm `$handle` *completing*, so a watchpoint can never be missed. No thread blocks: the debugger routine parks on the handle only. |
| **Software breakpoint patch + I-cache sync** | `SYNC-GATE` (page-table / TLB commit) | The `RW` -> patch -> `RX` page transition and the AArch64 `DC CVAU`/`IC IVAU`/`DSB ISH`/`ISB` sequence are the minimal backend gate; the target never executes a half-written opcode. |
| **Trap entry (`#BP`, `#DB`, `SIGTRAP`, `BRK`) top half** | `SYNC-GATE` (top-half ISR ack) | Acknowledge, save frame, atomic `__pipeline__` slot commit (`< 50 ns`); the debugger bottom half runs `ASYNC`. |
| **`$panic` unwind/abort trap & crash freeze** | `SYNC-GATE` (capability / ECC trap) | Fatal hardware traps (`SIGSEGV`/`#PF`/`#MC`/`ECC DUE`) atomically freeze async pipelines and flush volatile rings before post-mortem inspection. |
| **`$vmem` bounds audit** | `SYNC-GATE` (page-table commit) | Rejects host-allocated address mappings (`E8316`) at translation-table commit. |
| **Redaction zeroization** of secret regions copied for a dump | `SYNC-GATE` (constant-time zeroization) | `$tier1_secure_sram` / `__vetragot__` bytes are overwritten in constant time before the dump buffer is released. |
| **Post-mortem dump durability fence** | `SYNC-GATE` (strict durability fence) | `fsync`-equivalent on `$tier5_storage` once per dump, never per record. |
| **Trace streaming, DWARF/CFI resolution, TTD replay, DAP I/O** | `ASYNC` (`$async`, `$handle[T]`) | Lock-free event-ring drains, CFA resolution, DAP host responses, TTD deltas. |
| **PMU sampling & `$spec_predict` telemetry** | `ASYNC` (`$intr`, `$intr_cycle`) | PMU overflow raises `$intr`; `$intr_cycle` drives Ring-0 `__pipeline__` depth snapshots and `$rate_limiter` diagnostics. |

```vetra
# Hyper-Async debug telemetry. Phase-0 dunders (__dbg_*__) are never named inside functions (E0801);
# handlers reach engine services through the injected `DebugAgent` handle.
$intr:"on_pmu_overflow"(u32 core_id, u64 ip) -> $void {
    DebugAgent::current().sample_ring().push_nonblocking(core_id, ip);
}

$intr_cycle:"pipeline_telemetry_tick"(u64 tick_ns) -> $void {
    DebugAgent::current().telemetry().sample_ring0_waitlist(tick_ns);
}

$async $fn:"arm_watchpoint_and_stream"(&mut DebugSession sess, u64 vmem_addr) -> Result[$handle[TraceStream], DebugError] {
    # ASYNC: request the register arm and await its completion before the target is resumed.
    $var: $handle[WatchSlot] arm <- sess.arm_hw_watchpoint(vmem_addr, 8);
    $var: WatchSlot slot <- await arm?;
    # ASYNC: stream hit events and DWARF unwinds without blocking target execution.
    $var: $handle[TraceStream] stream <- sess.stream_watchpoint_events(slot);
    $ret Result::Ok(stream);
}
```

**Failure & Stability Invariants**:
1. Target threads never observe a half-armed watchpoint or torn `__addr_trans_table__` entry: `resume` waits for the arm/rebind `$handle`, and the table rebinding itself is the page-table commit gate.
2. On catastrophic trap (`$state_adbg_catastrophic_trap_intercepted`), the sync pause gate freezes all async `$intr` trace workers before draining volatile hardware rings.


---

---

# 17. PROTOCOL LAYER: DAP, GDB REMOTE SERIAL PROTOCOL & COMMAND PARITY

The engine speaks three front-end protocols over one internal command bus. All three are thin translators onto the `DebugSession` API of Section 24; none of them may do anything the native channel cannot.

| Protocol | Role | Transport | Status in Vetra |
| :--- | :--- | :--- | :--- |
| **Native session channel** | full-fidelity (TTD, `$vmem`, `$tc`, `$stmac`, Ring-0 `__pipeline__` telemetry) | length-prefixed CBOR frames over unix socket / TCP / `$chan` (in-process) | primary |
| **DAP** (Debug Adapter Protocol 1.x) | IDEs (VS Code, Zed, Neovim `nvim-dap`, JetBrains) | JSON over stdio / TCP, `Content-Length` framing | supported, extended with `vetra/*` custom events |
| **GDB RSP** (Remote Serial Protocol) | `gdb`, `lldb` (`gdb-remote`), `rr`-style tooling, OpenOCD / probe-rs hosts for firmware | TCP / serial / unix socket, `$packet#cs` framing | supported as a *compat stub*: all architectural state, no `$vmem`/TTD extensions beyond `qRcmd` |
| **GDB/MI 3** | legacy front-ends | stdin/stdout text | translator only (`vetra debug --interpreter=mi3`) |

## 17.1 DAP Request Catalog

Every request is `ASYNC`: the adapter answers when the underlying `$handle` completes. `Cap` is the DAP capability flag that the adapter advertises in `initialize`.

| DAP request | Vetra command / API | Cap | Notes |
| :--- | :--- | :--- | :--- |
| `initialize` | `DebugSession::negotiate` | - | returns the capability table below; no target access |
| `launch` / `attach` | `DebugSession::launch` / `attach` | - | `attach` requires the elevated debug capability when the target uses `$tier1_secure_sram` or `__vetragot__` |
| `configurationDone` | `DebugSession::arm_all` | `supportsConfigurationDoneRequest` | batch-arms every pending breakpoint in **one** `ASYNC` arm cycle |
| `setBreakpoints` | `$breakpoint` (line) | - | per-source full replace; unresolved lines return `verified=false` + `BreakpointUnverified_*` reason |
| `setFunctionBreakpoints` | `$breakpoint` (function) | `supportsFunctionBreakpoints` | matches by mangled or `$std::pkg::name` path |
| `setExceptionBreakpoints` | catch filters `panic`, `panic_unwinding`, `signal:<name>`, `vmem_fault`, `e<NNNN>` | `exceptionBreakpointFilters` | `e8301`-style filter breaks when an error with that registry code is *constructed* |
| `setDataBreakpoints` / `dataBreakpointInfo` | `$watchpoint` | `supportsDataBreakpoints` | access types `read`, `write`, `readWrite`; `$vmem` logical addresses allowed |
| `setInstructionBreakpoints` | hardware or `INT3`/`BRK` at raw address | `supportsInstructionBreakpoints` | |
| `continue` / `next` / `stepIn` / `stepOut` | `dbg.resume` / `step_over` / `step_in` / `step_out` | `supportsSteppingGranularity` | granularity `statement` / `line` / `instruction` |
| `stepBack` / `reverseContinue` | `dbg.rewind_step` / `dbg.reverse_continue` | `supportsStepBack` | requires an active `$ttd` recording |
| `goto` / `gotoTargets` | `dbg.set_pc` | `supportsGotoTargetsRequest` | refused (`ERR_DEBUG_TARGET_RUNNING` / frame mismatch) unless the target is in the same function frame |
| `pause` | `dbg.interrupt` | - | `SIGTRAP`-class interrupt delivered via top-half; the stop event is `ASYNC` |
| `threads` | `dbg.list_handles` | - | OS threads **and** `$routine`/`$micro_routine` fibers (fiber ids carry a `routine:` prefix) |
| `stackTrace` / `scopes` / `variables` | `dbg.stack(handle)` / `frame.scopes` / `scope.vars` | `supportsDelayedStackTraceLoading` | frames are produced lazily, 20 per page by default |
| `setVariable` / `setExpression` | `dbg.assign` | `supportsSetVariable` | type-checked; assignments are logged in the TTD trace |
| `evaluate` | `dbg.eval` (Section 19.2) | `supportsEvaluateForHovers` | contexts `watch`, `repl`, `hover`, `clipboard`; side-effect-free in `hover` |
| `completions` | `dbg.complete` | `supportsCompletionsRequest` | symbol table + `ConcurrentFwdSymTable` |
| `readMemory` / `writeMemory` | `dbg.read_mem` / `dbg.write_mem` | `supportsReadMemoryRequest` | **logical** `$vmem` addresses only; physical addresses are `ERR_DEBUG_REDACTED_REGION` (`E8307`) |
| `disassemble` | `dbg.disasm` | `supportsDisassembleRequest` | x86-64 (Intel/AT&T), AArch64, PTX/SASS (via driver), AMD GCN |
| `modules` / `loadedSources` / `source` | `dbg.modules` | `supportsModulesRequest` | modules = ELF/PE/Mach-O images + JIT code regions (`jit:<id>`) |
| `exceptionInfo` | `dbg.exception_info` | `supportsExceptionInfoRequest` | gives the `E####` code, `error_id` string and the `Result` chain |
| `restartFrame` | `dbg.restart_frame` | `supportsRestartFrame` | only when no `$defer`-visible side effect has executed since entry (TTD-checked) |
| `cancel` / `terminate` / `disconnect` | `DebugSession::cancel` / `terminate` / `detach` | `supportsCancelRequest` | `disconnect{terminateDebuggee=false}` removes every patch before detach |
| `readMemory` on GPU | `dbg.read_mem(space=gpu_global)` | custom | address-space argument `host`, `gpu_global`, `gpu_shared`, `gpu_local`, `gpu_const` |

Custom events (prefix `vetra/`): `vetra/tcSnapshot` (Section 7), `vetra/stateTransition` (Section 8), `vetra/vmemRelocation` (Section 5.3, carries only logical addresses and `got_epoch`), `vetra/ttdCheckpoint`, `vetra/pipelineStage`, `vetra/sanitizerReport` (Section 5.5). Unknown custom events are ignored by standard clients, as required by DAP.

## 17.2 GDB Remote Serial Protocol Compat Layer

The RSP stub is a *translator*, started with `vetra debug --gdbserver :<port>`. Packet support:

| Packet | Meaning | Mapped to |
| :--- | :--- | :--- |
| `qSupported` | feature negotiation (`multiprocess+`, `swbreak+`, `hwbreak+`, `vContSupported+`, `qXfer:features:read+`, `QStartNoAckMode+`, `ReverseContinue+` when TTD active) | `negotiate` |
| `?`, `g`, `G`, `p`, `P` | halt reason, read/write all registers or one | `dbg.regs` / `dbg.set_reg` (architecture description from `qXfer:features:read:target.xml`) |
| `m`, `M`, `x`, `X` | read/write memory (hex / binary) | `dbg.read_mem` / `write_mem` |
| `Z0`/`z0`, `Z1`/`z1`, `Z2`-`Z4` | software bp, hardware bp, write/read/access watchpoint | `$breakpoint` / `$watchpoint` |
| `vCont;c;s;r;t` | resume / step / range-step / stop per thread | stepping (Section 3.1), range stepping uses CFI/line-table ranges |
| `vAttach`, `vRun`, `vKill`, `D` | attach, run, kill, detach | `DebugSession::*` |
| `qXfer:threads:read`, `qXfer:libraries-svr4:read`, `qXfer:auxv:read`, `qXfer:memory-map:read`, `qXfer:exec-file:read` | introspection documents | `modules`, `list_handles` |
| `bc`, `bs` | reverse continue / reverse step | `reverse_continue` / `rewind_step` |
| `qRcmd,<hex>` | `monitor ...` free text | forwarded to `dbg.command(str)`; the only door to Vetra-specific features from gdb (`monitor vmem`, `monitor tc`, `monitor ttd checkpoint`) |
| `vFile:*` | remote file I/O for symbol fetch | disabled unless `--allow-file-io` (redaction applies) |

Not supported (reported with an empty reply, never an error): `QTDP`/`QTStart` tracepoint packets (use `$ttd` instead), `qXfer:traceframe-info`, `vFlashErase/vFlashWrite/vFlashDone` (firmware flashing belongs to [`std-firmware-library.md`](../std/systems/std-firmware-library.md) tooling).

## 17.3 Command Parity: gdb / lldb / WinDbg / pdb / jdb -> Vetra

| Task | gdb | lldb | WinDbg | Vetra (`dbg.*`) |
| :--- | :--- | :--- | :--- | :--- |
| Break at function / line | `break f` / `break file:line` | `b f` / `b -f file -l n` | `bp mod!f` | `$breakpoint` (`$file`+`$line` or `$fn`) |
| Temporary break | `tbreak` | `b -o 1` | `bp /1` | `$hit_count` + `$action: pause` with `$temporary: true` |
| Hardware break | `hbreak` | `b -H` | `ba e1 addr` | `$breakpoint { $hw: true }` |
| Watch (write/read/access) | `watch` / `rwatch` / `awatch` | `watchpoint set var/expr` | `ba w4/r4/rw4 addr` | `$watchpoint { $access: write\|read\|read_write }` |
| Catch signal / exception | `catch signal` / `handle` | `process handle` | `sxe` | `setExceptionBreakpoints`, Section 20.1 |
| Condition / ignore count | `condition n expr` / `ignore n c` | `br modify -c` / `-i` | `bp ... "j (cond) ''; 'gc'"` | `$condition`, `$ignore_count` |
| Step / next / finish | `step` / `next` / `finish` | `thread step-in/over/out` | `t` / `p` / `gu` | `step_in` / `step_over` / `step_out` |
| Step instruction | `stepi` / `nexti` | `si` / `ni` | `t` / `p` (disasm mode) | `stepi` |
| Run to location / until | `until` / `advance` | `thread until` | `g addr` | `dbg.run_to(location)` (temporary bp) |
| Backtrace / frame select | `bt` / `frame n` / `up` / `down` | `bt` / `f n` | `k` / `.frame n` | `dbg.stack`, `frame.select` |
| Registers | `info registers` / `p $rax` | `register read` | `r` | `dbg.regs(handle)` |
| Memory | `x/16xb addr` | `memory read` | `db addr` | `dbg.read_mem(addr, len, fmt)` |
| Disassemble | `disassemble /s` | `disassemble -s` | `u` | `dbg.disasm` |
| Expression | `print expr` / `call f()` | `expression` / `p` | `?` / `dx` | `dbg.eval` (Section 19.2; calls need `--allow-inferior-calls`) |
| Set variable | `set var x = 1` | `expr x = 1` | `ed` / `dx` | `dbg.assign` (logged) |
| Watchpoint on variable going out of scope | auto-delete | auto-delete | manual | auto-delete + `vetra/watchScopeEnd` event |
| Record / reverse | `record full`, `reverse-step/-next/-continue` | none | TTD: `!tt`, `g-` / `t-` | `$ttd`, `rewind`, `reverse_continue`, `rewind_step` |
| Threads | `info threads` / `thread n` | `thread list` | `~` / `~n s` | `dbg.list_handles`, `set_stepping_mode` |
| Core dump | `generate-core-file` / `gdb prog core` | `process save-core` | `.dump /ma` | `dbg.dump_core`, `vetra debug --core` |
| Shared libs | `info sharedlibrary` | `image list` | `lm` | `dbg.modules` |
| Source path remap | `set substitute-path` | `settings set target.source-map` | `.srcpath` | `$symbols` `source_map` key |
| Debuginfo by build-id | `debuginfod` | `DEBUGINFOD_URLS` | symbol server | `DebugSession` `symbol_servers` list (Section 18.4) |
| Scripting | Python API | Python API | JavaScript / NatVis | `$hooks` (Section 15) + `dbg.*` from Vetra |
| Pretty printers | `gdb.printing` / `.natvis` | data formatters (synthetic children) | `.natvis` | `$formatter` registry (Section 19.3) |
| Sanitizers | Asan with gdb `break __asan_report_error` | same | PageHeap / App Verifier | `$asan`, `$msan`, `$ubsan`, `vetra/sanitizerReport` |

Python `pdb` / `sys.settrace` / `sys.monitoring` (3.12+), Java `jdb`/JDWP/JVMTI and Rust `rust-gdb`/`rust-lldb` have no capability beyond the matrix of Section 25.1; their closest Vetra equivalents are noted there.

---

# 18. SYMBOLS & DEBUG-INFORMATION FORMATS

## 18.1 DWARF v5 Section Inventory

The symbol indexer (Section 1.1, item 1) consumes the following sections. Missing sections degrade features; they never make the engine refuse to attach (`ERR_DEBUG_SYMBOLS_MISSING` is a *warning-level* value returned by `dbg.symbols_status()`; unwinding still works through `.eh_frame`).

| Section | Content | Used for | If absent |
| :--- | :--- | :--- | :--- |
| `.debug_info` / `.debug_abbrev` | DIE tree (CU, subprogram, variable, type, lexical block, inlined subroutine, call-site) | types, variables, scopes, inlining | no source-level view |
| `.debug_line` / `.debug_line_str` | line-number program (DWARF 5: directory/file tables, MD5 per file, `is_stmt`, `discriminator`) | line breakpoints, stepping | address-only stepping |
| `.debug_str` / `.debug_str_offsets` / `.debug_addr` | string and address indirection (`DW_FORM_strx`, `DW_FORM_addrx`) | compact info | n/a |
| `.debug_rnglists` / `.debug_loclists` | PC ranges and location lists (`DW_LLE_*`) | optimized-code variable locations, inlined ranges | `<optimized out>` |
| `.debug_aranges` / `.debug_names` | address -> CU and name -> DIE indexes (DWARF 5 `.debug_names`, accelerated lookup) | `O(log n)` address/name lookup | index built lazily on first attach (cost: one pass over `.debug_info`) |
| `.debug_macro` | macro definitions (`-g3`-class) | `$macro` expansion display in `$inptreval` | macros shown unexpanded |
| `.debug_frame` / `.eh_frame` / `.eh_frame_hdr` | CFI | unwinding (Section 4.1), `.eh_frame_hdr` binary-search table gives `O(log n)` FDE lookup | unwind through frame pointer only (`ERR_DEBUG_UNWIND_FAILED` on loss of chain) |
| `.debug_types` (DWARF 4) / type units | type deduplication across CUs | smaller info | n/a |
| `.debug_sup` / `.gnu_debugaltlink` | supplementary file shared across binaries (`dwz`) | dedup | n/a |
| `.gnu_debuglink` / `.note.gnu.build-id` | separate debug file pointer + build id | symbol-server lookup | n/a |
| split DWARF (`.dwo`, `.dwp`, skeleton CU, `DW_AT_dwo_name`, `.debug_cu_index`) | fast-link builds | per-CU lazy loading | n/a |

Compressed sections (`SHF_COMPRESSED`, zlib or zstd) are decompressed on demand into `$tier2_dram` and evicted LRU (default budget `256 MiB`, configurable via `symbol_cache_mb`).

## 18.2 Vetra-Specific Debug Information

Vetra constructs that have no DWARF counterpart are carried in DWARF *vendor* attribute and tag space (`DW_TAG_lo_user`..`DW_TAG_hi_user`, `DW_AT_lo_user`..`DW_AT_hi_user`) so that a stock `gdb`/`lldb` simply ignores them while still showing the C-compatible subset.

| Vetra construct | Encoding | Consumer |
| :--- | :--- | :--- |
| `$tier` placement of a variable | vendor attribute on `DW_TAG_variable` (tier index 0-5) | `$vmem`-aware display (Section 5.3) |
| `$own` / `$ref` / `$mut_ref` ownership state | vendor attribute | "moved-from" rendering, borrow lanes |
| `$stmac` state structs | `DW_TAG_structure_type` with vendor "state-of" attribute linking machine and states | Section 8 inspector |
| `$routine`/`$micro_routine` frame layout | vendor tag for continuation frames | Section 13.1 inspector |
| `$comptime` evaluated values | `DW_AT_const_value` | constants in hover |
| `$error_band` enums | vendor attribute with the registry band | `setExceptionBreakpoints` filter `e<NNNN>` |
| Optional-semicolon statement spans | `.debug_line` rows with `is_stmt` per statement, extra column spans | Section 14.1 |

> **PENDING CONVENTION (R2-B5-02)**: the concrete vendor attribute numbers (`DW_AT_vetra_*`) and tag numbers are not assigned anywhere in `docs/conventions/` or `docs/vetra/`; they must be reserved with the DWARF vendor registry before the first release. This document specifies *what* is encoded, not the numeric values.

## 18.3 Other Debug-Info Formats

| Format | Platform | Support |
| :--- | :--- | :--- |
| PDB (MSF 7.00) + CodeView symbol records (`S_GPROC32`, `S_LOCAL`, `S_DEFRANGE_*`) | Windows (PE/COFF) | read; emit through the compilation engine; `.pdb` located via the PE debug directory GUID+age |
| dSYM bundle (DWARF in Mach-O `__DWARF`) + `LC_UUID` | macOS | read; `dsymutil`-equivalent step in the build |
| Breakpad / minidump symbols (`MODULE`, `FUNC`, `STACK CFI`) | crash reporting | read (post-mortem only) |
| Source maps / WASM DWARF | WebAssembly targets | read when the target supports debug (see [`targets.md`](../vetra/targets.md)); stepping uses the WASM `debug` API |
| Stabs, COFF symbols | legacy | not provided (N-A) |
| JIT symbol registrations | in-process | the interpreter engine registers each code region (id, start, size, bytecode-offset map, inlining tree, scope descriptors) through a perf-map-compatible interface plus a GDB JIT descriptor (`__jit_debug_register_code`-style registration) |

## 18.4 Symbol Servers, Build-IDs and Source Remapping

- **Build-id lookup order**: (1) local `./.vetra-symbols/<aa>/<bbbb...>.debug`, (2) `$VETRA_SYMBOL_PATH` entries, (3) system debug dirs, (4) HTTPS symbol servers listed in `symbol_servers` (debuginfod-compatible URL scheme `/buildid/<hex>/debuginfo`). Network fetches are `ASYNC` and cached; they are **off by default** in `--offline` and in `$release` hardened sessions.
- **Verification**: a debug file is accepted only if its build-id matches; PDB requires GUID+age match; mismatches produce a `BreakpointUnverified_SymbolMismatch` status, never silent use.
- **Path remap**: `$symbols` accepts `source_map: [["/build/ci/", "/home/dev/"], ...]`, applied in order, first match wins; `DW_AT_comp_dir` + relative names are joined **before** remapping. DWARF 5 MD5 file checksums are verified when the source is opened; a mismatch is shown as a banner (`source differs from build`).
- **Trust**: symbol files are untrusted input: DIE walking is bounded (depth 256, `4 GiB` total, recursion-free) so a malicious `.debug_info` cannot exhaust the debugger; fuzz target `$fuzz: "dwarf_reader"` is part of the CI set (Section 25.5).

## 18.5 Location Expressions and Unwind Programs

The evaluator implements the DWARF expression stack machine with a fuel budget (default `10_000` ops per evaluation, `ERR_DEBUG_UNWIND_FAILED` on exhaustion).

| Operation family | Examples | Notes |
| :--- | :--- | :--- |
| Literals / addresses | `DW_OP_lit0..31`, `const1u..8s`, `addr`, `addrx`, `constx` | |
| Register / base-relative | `DW_OP_reg0..31`, `regx`, `breg0..31`, `fbreg`, `call_frame_cfa` | frame base usually `DW_OP_call_frame_cfa` |
| Stack manipulation / arithmetic | `dup`, `drop`, `pick`, `swap`, `rot`, `plus_uconst`, `and`, `shl`, `mul`, `minus` | 64-bit wraparound |
| Memory | `deref`, `deref_size`, `deref_type`, `xderef` | logical `$vmem` addresses; each `deref` is bounds-checked |
| Pieces / partial | `DW_OP_piece`, `bit_piece`, `implicit_value`, `stack_value`, `implicit_pointer` | SROA'd aggregates, scalar-replaced `$struct` fields from Tier-3 JIT |
| Entry values / call sites | `DW_OP_entry_value`, `DW_TAG_call_site`, `DW_AT_call_value` | recover arguments in optimized frames |
| TLS | `DW_OP_form_tls_address`, `const_type` | per-routine locals for `$routine` frames |

CFI programs (`DW_CFA_def_cfa`, `def_cfa_offset`, `def_cfa_register`, `def_cfa_expression`, `offset`, `restore`, `advance_loc{1,2,4}`, `remember_state`/`restore_state`, `GNU_args_size`, `val_expression`, `AARCH64_negate_ra_state`) are executed per FDE with a row cache (`4096` rows, direct-mapped by `pc >> 2`). Hot-path unwind cost: `~80 ns` per frame with a cache hit, `~400 ns` on miss (`.eh_frame_hdr` binary search + CIE parse).

---

# 19. VARIABLE INSPECTION, EXPRESSION EVALUATION & FORMATTERS

## 19.1 Value Rendering Rules

| Value class | Rendering | Rule |
| :--- | :--- | :--- |
| scalar `i8`..`i128`, `u8`..`u128`, `f16`..`f128`, `bool`, `char` | decimal + hex + (floats) bit pattern on hover | `NaN` payloads and signed zero are shown exactly |
| `$enum` | variant name + discriminant; error enums add `E####` and `error_id` | `Result::Err(e)` shows the full `source()` chain |
| `Option[T]` / `Result[T, E]` | `Some(..)` / `None`, `Ok(..)` / `Err(..)` | tag read from the tagged-union layout |
| `$struct` / `$cls` | fields in declaration order; inherited members grouped under `base:`; anti-dunder members `$_x` / `x_$` shown only to the owning class's frames | `$cls` shows runtime type through RTTI (`vtable[-1]`, item 11 of Section 1.1) |
| `Arr[T:N]`, `$vec`, `$list`, `$buf` | length + first `N=100` elements, expandable; `>2^20` elements paged | ranges lazily fetched through `readMemory` |
| `$dict`, `$set`, `$tree`, `$graph` | logical view via the container's formatter, never raw buckets (raw view on request) | |
| `str` | UTF-8 with escapes; invalid sequences shown as `\x..` | max `4096` bytes inline |
| `$handle[T]` | `pending` / `ready(value)` / `failed(E####)` + owning routine id | |
| `$chan` / `$select` | capacity, depth, waiting senders/receivers (routine ids) | feeds Section 13.3 |
| `$stmac` | active state struct, transition count, time-in-state | Section 8 |
| tensors (`$tensor`, `Arr` with dtype/shape) | shape, dtype, strides, device tier, first slice; statistics on demand (`min/max/mean/nan_count`) | device data fetched `ASYNC`, may be redacted |
| secrets / `$tier1_secure_sram` / `__vetragot__` | `<redacted: capability required>` | `ERR_DEBUG_REDACTED_REGION`; never partial bytes |
| moved-from `$own` value | `<moved to frame N at file:line>` | from the ownership vendor attribute |
| optimized-out | `<optimized out>` + elided location list id | never fabricated |

## 19.2 Expression Evaluator (`dbg.eval`)

Watch/hover/repl expressions are compiled by the **interpreter engine** in debug mode ([`interpreter-engine.md`](interpreter-engine.md), Tier 0/1 only, no JIT) against the paused frame's scope. Consequences:

- Expressions are type-checked with Vetra semantics (`//` is floor division, `<-` assignment is a statement and therefore rejected in `hover`/`watch` contexts, `x == y` compares).
- **Side-effect policy**: `hover` and `watch` contexts run in a *pure mode* (a `$comptime`-like restriction: no stores, no `$async` spawn, no `$handle` await, no allocation outside the evaluator arena, no FFI). `repl` context may call functions only with `--allow-inferior-calls`; the call runs on a temporary routine stack inside the target, with all other handles frozen when `freeze_all` is set, and is aborted by `$timeout` (default `2 s`, `ERR_DEBUG_TIMEOUT`).
- **Resource limits**: `dbg.eval` is bounded by `max_steps` (default `1_000_000` abstract steps) and `4 MiB` arena; excess raises `ERR_DEBUG_TIMEOUT`.
- Evaluation is `ASYNC` and returns `$handle[DebugValue]`; a stopped target is not required for pure reads of immutable data (live watch).

```vetra
$async $fn:"watch_norm"(&mut DebugSession s, FrameId f) -> Result[f64, DebugError] {
    # Hover-style pure evaluation of an expression in frame `f`.
    $var: $handle[DebugValue] h <- s.eval(f, "sqrt(x * x + y * y)", EvalContext::Watch);
    $var: DebugValue v <- await h?;
    $ret v.as_f64();
}
```

## 19.3 Formatters (`$formatter`) and Synthetic Children

User and library types register a formatter keyed by fully-qualified type. A formatter is pure Vetra code run by the evaluator in pure mode:

```vetra
$formatter: "app::Matrix2" {
    $summary: $fn:"summary"(&Matrix2 m) -> str { $ret f"{m.rows}x{m.cols} f64"; }
    $children: $fn:"children"(&Matrix2 m, u64 idx) -> Option[(str, DebugValue)] {
        if (idx >= m.rows * m.cols) { $ret Option::None; }
        $ret Option::Some((f"[{idx / m.cols}, {idx % m.cols}]", DebugValue::f64(m.data[idx])));
    }
}
```

Formatters are cached per type, killed after `5 ms` of CPU per invocation (`ERR_DEBUG_TIMEOUT`, the raw view is shown instead) and may not read redacted regions. `$formatter` is the debugger analogue of gdb pretty-printers, lldb synthetic providers and NatVis.

> **PENDING CONVENTION (R2-B5-03)**: the `$formatter` block (keys `$summary`, `$children`) is a debugger-only declaration not defined in `docs/conventions/`; proposed form given above.

## 19.4 Display Cadence

Variable panes are refreshed from a **snapshot** (seqlock for `$stmac`, epoch pin for `$vmem` containers) so a concurrently running handle can never produce a torn value. `stackTrace` paging cost is `O(frames requested)`; `variables` expansion cost is `O(children requested)`. Live watch while running polls at `<= 10 Hz` by default and at most `1%` of target CPU (token bucket, `$rate_limiter`).

---

# 20. EXCEPTIONS, SIGNALS, PANICS, CORE DUMPS & POST-MORTEM

## 20.1 Stop Events and Their Policy

| Event | x86-64 / AArch64 mechanism | Default policy | DAP filter |
| :--- | :--- | :--- | :--- |
| Breakpoint / single-step | `#BP` (`INT3`) / `#DB`; `BRK` / software-step exception | stop | (breakpoint) |
| `$panic` (first chance) | engine raises before unwinding starts (`-C panic=unwind`) | stop if filter set | `panic` |
| `$panic` (second chance / abort) | after unwind or `-C panic=abort` (`SIGABRT`, exit `134`) | stop always (post-mortem pause, Section 16.6) | `panic` |
| Invalid memory access | `#PF` -> `SIGSEGV` (`139`); `SIGBUS` for misaligned/truncated mmap | stop | `signal:SIGSEGV` |
| Arithmetic fault | `#DE` -> `SIGFPE` (`136`) | stop | `signal:SIGFPE` |
| Illegal instruction | `#UD` -> `SIGILL` (`132`); AArch64 undefined-encoding | stop | `signal:SIGILL` |
| `$vmem` faults | `StaleAddrRefError` `E8301`, `E8306`-`E8308`, `E8316` | stop with `exceptionInfo` | `vmem_fault` |
| ECC (`CE`/`DUE`) | machine-check `#MC` / EDAC | `CE`: log only; `DUE`: stop | `signal:SIGBUS` |
| `SIGINT`, `SIGTERM`, `SIGCHLD`, `SIGPIPE`, `SIGALRM`, `SIGUSR1/2`, `SIGWINCH` | POSIX | pass to target, do not stop (`handle` table, user-editable) | `signal:<name>` |
| Windows SEH: `EXCEPTION_ACCESS_VIOLATION`, `STACK_OVERFLOW`, `INT_DIVIDE_BY_ZERO`, `ILLEGAL_INSTRUCTION`, `BREAKPOINT`, `SINGLE_STEP`, `GUARD_PAGE`, C++ `0xE06D7363` | first/second chance | first chance: pass (except `BREAKPOINT`/`SINGLE_STEP`); second chance: stop | `signal:<name>` |
| Mach exceptions (`EXC_BAD_ACCESS`, `EXC_BAD_INSTRUCTION`, `EXC_ARITHMETIC`, `EXC_BREAKPOINT`) | macOS exception ports | stop | `signal:<name>` |

The per-signal table is a `handle`-style triple `(stop, print, pass)`; `SIGTRAP` is always owned by the debugger while attached.

## 20.2 Core Dumps and Minidumps

| Format | Contents | Written by | Read by |
| :--- | :--- | :--- | :--- |
| ELF core (`ET_CORE`) | `PT_NOTE`: `NT_PRSTATUS`, `NT_PRPSINFO`, `NT_FPREGSET`, `NT_X86_XSTATE` (AVX/AVX-512/AMX), `NT_ARM_VFP`, `NT_ARM_SVE`, `NT_ARM_PAC_MASK`, `NT_FILE` (mapped files), `NT_AUXV`, `NT_SIGINFO`; `PT_LOAD` segments | kernel (`core_pattern`) or `dbg.dump_core` | `vetra debug --core` |
| Windows minidump (`MINIDUMP_HEADER`, streams `ThreadListStream`, `ModuleListStream`, `Memory64ListStream`, `ExceptionStream`, `HandleDataStream`) | as per `.dump /ma` | `MiniDumpWriteDump` | same |
| Mach-O core | `LC_THREAD`, `LC_SEGMENT_64` | kernel / `lldb` | same |
| **Vetra post-mortem bundle** (`.vdump`) | one ELF core **plus** `vetra.json`: TTD trace tail (last `N` MiB of `__dbg_ttd__` ring), `$tc` queue snapshots, `$stmac` states, Ring-0 `__pipeline__` waitlist, `$routine`/fiber table, `$vmem` *logical* map with tier tags | crash pause (Section 16.6) | `vetra debug --core x.vdump` |

**Redaction on write** (mandatory, not an option): `$tier1_secure_sram`, `__vetragot__` tables, `__addr_trans_table__` physical columns and any region tagged `secret` are replaced by a fixed marker pattern *before* the buffer leaves the debugger's address space; replacement is constant-time zeroization (`SYNC-GATE`). Dumps never contain physical addresses (`E8307` class). Dump writing runs `ASYNC` in bounded chunks (default `1 MiB`) with one durability fence at the end (`SYNC-GATE`); the target is held frozen only until the *memory snapshot* is taken (copy-on-write fork of the page tables), not until the file is written.

## 20.3 Post-Mortem Workflow

1. Crash intercepted (Section 16.6) -> pause gate engaged.
2. `dbg.dump_core(path, DumpKind::Vdump)` returns `$handle[DumpInfo]`; size is `RSS + trace tail` (typically `~1.05x` RSS for the default `64 MiB` tail).
3. Offline: `DebugSession::open_core(path)` yields a read-only session. Execution commands return `ERR_DEBUG_READ_ONLY_SESSION` (`ERR_DEBUG_CORE_FORMAT` if the file is truncated); reverse commands work inside the recorded tail.
4. `dbg.exception_info()` prints `E####`, `error_id` and the captured `Result` chain.

---

# 21. REMOTE DEBUGGING, ATTACH MODES & SECURITY MODEL

## 21.1 Attach Modes

| Mode | Mechanism | Privilege | Notes |
| :--- | :--- | :--- | :--- |
| `launch` | fork/exec under `PTRACE_TRACEME` / `CreateProcess(DEBUG_ONLY_THIS_PROCESS)` / `posix_spawn` + exception port | same user | stop at entry (`$stop_on_entry`) |
| `attach` (Linux) | `PTRACE_SEIZE` + `PTRACE_INTERRUPT` (no spurious `SIGSTOP`); honors Yama `ptrace_scope` | `CAP_SYS_PTRACE` or same-uid with `ptrace_scope <= 1` | second tracer is refused with the owner identity (`ERR_DEBUG_ALREADY_TRACED`) |
| `attach` (Windows) | `DebugActiveProcess` + `DebugSetProcessKillOnExit(FALSE)` | `SeDebugPrivilege` for foreign users | |
| `attach` (macOS) | `task_for_pid` + exception port | entitlement `com.apple.security.get-task-allow` or root | hardened runtime refuses |
| `core_dump` | file only | read | Section 20 |
| **in-process agent** | the target links `$std::debug::agent`; commands arrive over a `$chan`/socket | none beyond the process | used for `$release` hardened builds where ptrace is blocked (`seccomp`); breakpoints limited to those pre-registered with the agent |
| **hypervisor introspection** | guest physical-memory access via `senvirtd`-class VMI (EPT/NPT write-protect for breakpoints) | host capability | `ARM64`/x86-64 guests; no guest cooperation |
| **bare-metal probe** | SWD / JTAG (OpenOCD, probe-rs), CoreSight DAP | probe access | firmware, `RTT`/`defmt` channels through [`std-devtools-library.md`](../std/devtools/std-devtools-library.md) |

## 21.2 Threat Model

| Threat | Mitigation |
| :--- | :--- |
| Debugger as an exfiltration path for secrets | redaction of `$tier1_secure_sram` / `__vetragot__` / key material (Section 19.1), capability required to lift; reads are audited (`vetra/auditRead` event) |
| Malicious debuggee attacks the debugger (crafted symbols, giant strings, format strings) | bounded DIE walker, string caps, pure-mode evaluator, no `printf`-style formatting of target data |
| Unauthorized remote client | session channel requires mutual TLS or a Unix-socket peer credential check; capability tokens are scoped (`read`, `control`, `write_mem`, `inferior_call`, `dump`) and expire (default `8 h`) |
| Replay of a recorded session leaking data | `.vdump`/TTD traces are AEAD-encrypted at rest with the per-session key when `--encrypt-trace` is set (default on for traces leaving the machine) |
| Debugger perturbing timing-sensitive code | `independent` stepping mode, `$sise` jitter report (Section 6.1), explicit "perturbation budget" in the session log |
| Multiple debuggers | single-tracer rule; second attach refused |

Debuggers are never given physical addresses, `__vetragot__` linking offsets or other tenants' `task_namespace_id` data (`E8310` isolation): the session sees only the target's own namespace.

---

# 22. GPU & ACCELERATOR DEBUGGING

| Capability | NVIDIA | AMD | Intel | TPU / NPU / Others |
| :--- | :--- | :--- | :--- | :--- |
| Device breakpoints | cuda-gdb model: instruction breakpoints via the debug API (`cuDebugger`/`CUPTI`), `BPT.TRAP` in SASS | ROCgdb / ROCm debug API (`amd-dbgapi`), `S_TRAP 2` | Level Zero `zetDebug*` (`zetDebugAttach`, `zetDebugResume`, `zetDebugReadMemory`) | none (TPU: XLA profiler + HLO dump; Trainium/Inferentia: NEFF trace) |
| Stepping granularity | warp (32 lanes) | wavefront (32/64 lanes) | EU thread (SIMD8/16/32) | n/a |
| Divergence view | active-lane mask, per-lane registers | `EXEC` mask, per-lane VGPRs | channel enable mask | n/a |
| Memory spaces | global/shared/local/constant/param | global/LDS/scratch/constant | global/SLM/private | n/a |
| Memory sanitizer | compute-sanitizer `memcheck`/`racecheck`/`initcheck`/`synccheck` | `rocm-sanitizer` (ASan device) | oneAPI sanitizer | n/a |
| Printf | device `printf` ring | `printf` buffers (HIP) | `sycl::stream` | n/a |
| Trace | CUPTI activity, Nsight | `rocprofiler-sdk`, `roctracer` | VTune / `onetrace` | XLA / vendor profilers |

Rules:
- A device stop **halts the whole kernel** (all warps) unless `independent` mode is requested and the driver supports preemption; the host side of the same `$bulk` handle is frozen only in `freeze_all` mode.
- `$sime` kernels: the Lane Value Inspector (Section 6.2) reads registers through the vendor debug API; values are marked `stale` if the kernel is not stopped (never presented as live).
- `$vmem` cross-fetch (`GPU -> CPU DRAM`, `CPU -> GPU VRAM`) is displayed with logical addresses only; a device read of a relocating page is traced through the same `__addr_trans_table__` epochs as host reads (Section 5.3).
- Targets without a debug API (`TPU`, `AWS_TRAINIUM_INFERENTIA` per [`targets.md`](../vetra/targets.md)) are not steppable: the engine offers *trace-only* debugging (HLO/NEFF dump, per-op timestamps) and reports `ERR_DEBUG_ARCH_UNSUPPORTED` for stepping requests.
- Sanitizer parity: `$asan` for device memory uses the vendor sanitizer when present; otherwise redzones are implemented in the device allocator (arena per stream, `$tier1_vram`) with checks at kernel launch/finish (coarser, `ERR_DEBUG_SANITIZER_REPORT` carries the launch id, not the lane).

---

# 23. TRACING & PROFILING INTERFACE

Profiling shares the probe plane of Section 16.1: PMU overflow `$intr` -> lock-free ring -> `ASYNC` drain.

| Facility | Mechanism | Overhead (budget) | Output |
| :--- | :--- | :--- | :--- |
| Sampling profiler | `perf_event_open` / PMU overflow, default `997 Hz`, call-graph through frame pointer / LBR / CFI (`PERF_SAMPLE_CALLCHAIN`, `PERF_SAMPLE_STACK_USER`) | `< 2%` | folded stacks, pprof, Chrome trace |
| Event counting | `cycles`, `instructions`, `branch-misses`, `LLC-load-misses`, `dTLB-load-misses`, AMD IBS, ARM SPE | `< 0.1%` | counters |
| Instruction trace | Intel PT (`TNT`/`TIP`/`TIP.PGE`/`TIP.PGD`/`FUP`/`PSB`/`OVF`/`CBR`/`MTC`/`TSC`), ARM ETE/ETMv4 via ETR | `< 5%`, `~0.5-1 byte` per branch | TTD backend, coverage |
| Coverage | `-fprofile-instr-generate`-class counters or PT decode | `< 10%` | LCOV / `.profraw`-equivalent |
| Allocation profiling | allocator hooks (`$tier` tag, size class, stack) | `< 5%` sampled 1:512 KiB | heap profile |
| Lock/contention | `$chan`/`$mutex`/`$tc` wait spans | `< 1%` | wait-for edges |
| `$tc` / `$vmem` telemetry | Section 7, `dbg_trace_elastic_route` | constant | ring snapshots |
| Flame graph | stage timing of Section 9.3, sample aggregation | n/a | SVG / speedscope JSON |

All collectors honor the session `$rate_limiter`; exceeding `profile_overhead_pct` (default `3`) throttles sampling frequency adaptively (never drops the target's work).

---

# 24. `DebugSession` API REFERENCE & `DebugError`

Module path: `$std::debug` (see [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md)); the commands of Sections 2-9 are the same operations seen through the `dbg.*` command object. Method signatures carry no explicit receiver; inside bodies the instance is reached through `$cslf` (see [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) Section 4.5).

## 24.1 Types

```vetra
$enum: StepGranularity : u8 { Instruction = 0, Statement = 1, Line = 2 }
$enum: StepScope       : u8 { Into = 0, Over = 1, Out = 2 }
$enum: StopReason      : u8 { Breakpoint = 0, Watchpoint = 1, Step = 2, Signal = 3, Panic = 4, VmemFault = 5, Interrupt = 6, Entry = 7, Exit = 8 }
$enum: EvalContext     : u8 { Watch = 0, Repl = 1, Hover = 2, Clipboard = 3 }
$enum: DumpKind        : u8 { ElfCore = 0, Minidump = 1, Vdump = 2 }
$enum: AccessKind      : u8 { Read = 0, Write = 1, ReadWrite = 2, Execute = 3 }

$struct: StopEvent {
    StopReason reason;
    u64        handle_id;        # OS thread id or routine/fiber id
    u64        pc;               # logical address (code is not $vmem-relocated)
    u32        bp_id;            # 0 when not a breakpoint stop
    u32        registry_code;    # E#### when reason is Panic or VmemFault, else 0
}

$struct: BreakpointSpec {
    Option[str] file;  Option[u32] line;  Option[str] function;  Option[u64] address;
    Option[str] condition;       # compiled by the in-process fast evaluator when possible
    u32         ignore_count;    # skip the first N hits
    bool        hardware;        # request DRn / DBGBVRn
    bool        temporary;       # delete on first hit
    Option[str] log_message;     # logpoint: interpolated, does not stop
    Option[u64] handle_filter;   # only this thread / routine
}

$struct: WatchSpec { u64 vmem_addr; u32 size; AccessKind access; Option[str] condition; }
$struct: WatchSlot { u32 slot_id; bool is_hw; u8 reg_index; }
$struct: TraceStream { u64 stream_id; }
$struct: DumpInfo { str path; u64 bytes; u64 trace_tail_bytes; }

$struct: LaunchSpec { str program; $list[str] args; bool stop_on_entry; Option[str] cwd; $list[(str, str)] env; str follow_fork_mode; }   # "parent" | "child" | "both"
$struct: AttachSpec { u64 pid; Option[str] host; Option[str] token; bool in_process_agent; }
$struct: ClientCaps { str client_name; bool supports_variable_paging; bool supports_memory_refs; $list[str] extensions; }
$struct: ServerCaps { $list[str] request_catalog; bool supports_step_back; bool supports_hw_watch; u8 max_hw_breakpoints; u8 max_hw_watchpoints; }
$struct: FrameId   { u64 handle_id; u32 index; }
$struct: Frame     { FrameId id; u64 pc; u64 cfa; str function; Option[str] file; Option[u32] line; bool inlined; bool is_fiber_frame; }
$struct: RegisterFile { str arch; $list[(str, u128)] gpr; $list[(str, $buf[u8])] vector; u64 flags; }
$struct: DebugValue { str type_name; str summary; bool redacted; bool optimized_out; u64 children; $buf[u8] raw; }

@error_band("E9400..E9439")
$enum: DebugError : u16 {
    ERR_DEBUG_ATTACH_DENIED,             # E9400 missing ptrace/SeDebug/entitlement/capability
    ERR_DEBUG_ALREADY_TRACED,            # E9401 single-tracer rule; payload text names the owner
    ERR_DEBUG_NO_SUCH_TARGET,            # E9402
    ERR_DEBUG_SYMBOLS_MISSING,           # E9403 degrade-level: source-level features unavailable
    ERR_DEBUG_BREAKPOINT_UNRESOLVED,     # E9404 location did not bind (maps to verified=false)
    ERR_DEBUG_HW_SLOTS_EXHAUSTED,        # E9405 > 4 DRn (x86-64) / > BRPs/WRPs (AArch64); falls back to page-protect when allowed
    ERR_DEBUG_WATCH_UNALIGNED,           # E9406 not 1/2/4/8 naturally aligned and splitting disabled
    ERR_DEBUG_CONDITION_COMPILE_FAILED,  # E9407 condition not type-correct (also: not pure)
    ERR_DEBUG_TTD_TRACE_FULL,            # E9408 trace ring capacity (__dbg_ttd__) exhausted, oldest tail dropped or recording stopped
    ERR_DEBUG_TTD_DIVERGED,              # E9409 replay diverged from recording (nondeterminism not captured)
    ERR_DEBUG_UNWIND_FAILED,             # E9410 CFI missing/corrupt/fuel exhausted
    ERR_DEBUG_REDACTED_REGION,           # E9411 read of a secret / physical region refused
    ERR_DEBUG_PROTOCOL_VIOLATION,        # E9412 malformed DAP/RSP/native frame
    ERR_DEBUG_TARGET_RUNNING,            # E9413 command needs a stopped target
    ERR_DEBUG_ARCH_UNSUPPORTED,          # E9414 e.g. stepping on a trace-only accelerator
    ERR_DEBUG_CORE_FORMAT,               # E9415 truncated/unknown core or minidump
    ERR_DEBUG_TIMEOUT,                   # E9416 evaluator/inferior-call/formatter budget exceeded
    ERR_DEBUG_SANITIZER_REPORT,          # E9417 payload: kind, address, access size, allocation stack
    ERR_DEBUG_READ_ONLY_SESSION          # E9418 mutation/step on a core-file session
}
```

> **PENDING CONVENTION (R2-B5-05)**: the slot `E9400..E9439` (TOOLCHAIN block, taken from the `E9400..E9499` growth range because `E9200..E9299` is exhausted by sibling engine enums) must be added to the enum-slot table of `error-handling-and-diagnostics.md` Section 8.12 by the registry post-pass.

`BreakpointSpec::at_line(file, line)` is the convenience constructor (every other field defaulted); `DebugValue::f64(x)` and `DebugValue::as_f64()` are the matching scalar constructor/accessor. `DebugError` is the *only* error type of this API; `$vmem` faults observed in the target are delivered as `StopEvent{ reason: VmemFault, registry_code: E83xx }`, not as `DebugError`. Debugger errors never terminate the target.

## 24.2 `DebugSession`

Every method is `ASYNC` unless marked. Thread-safety: a session is owned by one debugger routine; any routine may send *requests* through the lock-free MPSC request ring, and responses return on the caller's `$handle`. Allocation: request/response frames come from a per-session slab in `$tier2_dram`; no allocation on the stop-event fast path.

```vetra
$cls: "DebugSession" {
    $static $mtd:"launch"(LaunchSpec spec) -> $handle[Result[DebugSession, DebugError]];
    $static $mtd:"attach"(AttachSpec spec) -> $handle[Result[DebugSession, DebugError]];
    $static $mtd:"open_core"(str path) -> $handle[Result[DebugSession, DebugError]];       # read-only

    $mtd:"negotiate"(ClientCaps caps) -> ServerCaps;                             # COMPUTE
    $mtd:"set_breakpoint"(BreakpointSpec spec) -> $handle[Result[u32, DebugError]];      # O(1) + one patch commit
    $mtd:"clear_breakpoint"(u32 bp_id) -> $handle[Result[$void, DebugError]];
    $mtd:"arm_hw_watchpoint"(u64 vmem_addr, u32 size) -> $handle[Result[WatchSlot, DebugError]];
    $mtd:"set_watchpoint"(WatchSpec spec) -> $handle[Result[WatchSlot, DebugError]];
    $mtd:"arm_all"() -> $handle[Result[u32, DebugError]];                          # batch arm, returns count armed

    $mtd:"resume"(Option[u64] handle_id) -> $handle[Result[StopEvent, DebugError]];     # completes at next stop
    $mtd:"step"(u64 handle_id, StepScope scope, StepGranularity g) -> $handle[Result[StopEvent, DebugError]];
    $mtd:"interrupt"() -> $handle[Result[StopEvent, DebugError]];
    $mtd:"reverse_continue"() -> $handle[Result[StopEvent, DebugError]];           # needs TTD
    $mtd:"rewind_step"(u64 handle_id, StepScope scope) -> $handle[Result[StopEvent, DebugError]];

    $mtd:"stack"(u64 handle_id, u32 start, u32 count) -> $handle[Result[$list[Frame], DebugError]];
    $mtd:"regs"(u64 handle_id) -> $handle[Result[RegisterFile, DebugError]];
    $mtd:"read_mem"(u64 vmem_addr, u64 len) -> $handle[Result[$buf[u8], DebugError]];   # logical addresses only
    $mtd:"write_mem"(u64 vmem_addr, &$buf[u8] bytes) -> $handle[Result[$void, DebugError]];
    $mtd:"eval"(FrameId f, str expr, EvalContext ctx) -> $handle[Result[DebugValue, DebugError]];
    $mtd:"stream_watchpoint_events"(WatchSlot slot) -> $handle[TraceStream];
    $mtd:"dump_core"(str path, DumpKind kind) -> $handle[Result[DumpInfo, DebugError]];
    $mtd:"detach"(bool terminate) -> $handle[Result[$void, DebugError]];         # removes all patches first
}
```

| Method | Complexity | Execution class | Errors |
| :--- | :--- | :--- | :--- |
| `set_breakpoint` | `O(1)` hash insert + `O(log n)` line-table lookup | `ASYNC`; the opcode patch is the page-table/TLB commit `SYNC-GATE` | `UNRESOLVED`, `CONDITION_COMPILE_FAILED`, `TARGET_RUNNING` only for non-stop-capable targets |
| `arm_hw_watchpoint` | `O(1)` | `ASYNC` (ordered before `resume`) | `HW_SLOTS_EXHAUSTED`, `WATCH_UNALIGNED`, `ARCH_UNSUPPORTED` |
| `resume` / `step` | `O(1)` per stop | `ASYNC`; stop event arrives via top half `SYNC-GATE` then bottom half | `TARGET_RUNNING` if already running, `READ_ONLY_SESSION` |
| `stack` | `O(frames x CFI row lookup)` | `ASYNC` | `UNWIND_FAILED` |
| `read_mem` | `O(len)` | `ASYNC`; resolves logical -> backend through `__addr_trans_table__` epoch pin | `REDACTED_REGION`, plus `StaleAddrRefError` `E8301` surfaced as a stop reason when raised by the target |
| `eval` | bounded by `max_steps` | `ASYNC` | `TIMEOUT`, `CONDITION_COMPILE_FAILED` |
| `dump_core` | `O(RSS)` streamed | `ASYNC` + one durability `SYNC-GATE` | `CORE_FORMAT`, `REDACTED_REGION` (never raised: redaction is applied silently and reported in `DumpInfo`) |

## 24.3 Invariants

1. A breakpoint opcode is never observable in a memory read: `read_mem` and disassembly shadow the original bytes (`shadow-text`).
2. After `detach(terminate=false)` the target's text is byte-identical to the pre-attach image (patch list replayed in reverse).
3. `StopEvent.pc` is always an instruction boundary on fixed-width ISAs and a decoded-boundary on x86-64 (re-synchronised via the line table when a stop occurs mid-instruction after `#DB` with `TF`).
4. All addresses in the API are logical `$vmem` coordinates or code addresses; no method accepts, returns or logs a physical address.

## 24.4 Execution-Class Summary

| Class | Operations |
| :--- | :--- |
| `SYNC-GATE` (minimal) | trap/exception top half; breakpoint patch + I-cache sync commit; page-table commit of `$vmem` rebinding; capability/ECC trap entry; constant-time redaction zeroization; dump durability fence |
| `ASYNC` (`$handle[T]`) | everything else, including all `DebugSession` methods, DAP/RSP I/O, symbol-server fetches, TTD record and replay, formatter and `eval` runs, profiler drains |
| `COMPUTE` | `negotiate`, pure rendering helpers, `BootstrapDebugger` methods |

---

# 25. REFERENCE SUPPLEMENT: DEBUGGER COMMAND CONTRACTS, PROTOCOL PARITY & SAFETY RULES

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 25.1 Cross-Language Debugger Parity Matrix

| Capability | C/C++ (gdb/lldb) | Python (`pdb`, 3.12 `sys.monitoring`) | Rust (`rust-gdb`/`rust-lldb`, Miri) | Java (`jdb`/JDWP/JVMTI) | Vetra debug engine |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Software breakpoint | `break f` (INT3) | `b file:line` | `break` | `stop at` | `$breakpoint` |
| Conditional breakpoint | `break ... if c` | `b ..., cond` | same | `stop at ... if` | `$breakpoint` with condition compiled to in-process fast evaluator |
| Logpoint / tracepoint | `dprintf`, `trace` | none (`logging`) | `dprintf` | JDI `MethodEntryRequest` | `$breakpoint { $log_message }`, `$ttd` |
| Hardware watchpoint | `watch x` (DR0-DR3) | none | `watch` | field watch (`WatchpointRequest`) | `$watchpoint` (debug registers, max 4 per core on x86-64) |
| Reverse execution | `rr`, gdb `record full` | none | `rr` | none (Chronon / Replay tools) | TTD record/replay (`__dbg_ttd__`) |
| Step in/over/out | `step/next/finish` | `s/n/r` | same | `step/next/step up` | `$step_in`, `$step_over`, `$step_out`, `$stepi` |
| Remote protocol | GDB RSP | none | GDB RSP | JDWP | DAP + native session channel + RSP stub |
| Core dump analysis | `gdb core` | `pdb.post_mortem` | same | heap dump (hprof) | `.vdump` (ELF core + TTD tail), minidump, ELF core |
| Memory sanitizers | ASan/MSan/UBSan/TSan/HWASan | none | Miri/ASan | none (JFR leak profiler) | `$asan`, `$msan`, `$ubsan` (+ `$tsan` per directives doc) |
| Thread inspection | `info threads` | `threading` | same | `threads` | per-handle stepping isolation, worker-pool and `$tc` views, fiber view |
| Expression eval | full C/C++ evaluator | `eval` in frame | partial (LLDB Rust plugin) | JDI `evaluate` | interpreter-engine evaluator (pure mode in hover/watch) |
| Pretty printing | Python printers | `repr` | `.natvis`/Python | `toString` | `$formatter` |
| JIT debugging | GDB JIT interface | n/a | n/a | JVMTI `CompiledMethodLoad` | JIT registration + forced Tier-1 on attach |
| GIL / global lock view | n/a | `threading` + `sys._current_frames` | n/a | monitors | Not provided: Vetra has no GIL; the foreign-Python bridge GIL view of Section 10.2 applies only to `$translate` Python snippets |
| Time-travel across processes | `rr` single process tree | none | `rr` | none | per-process `$ttd`; cross-process only through recorded `$chan`/socket inputs |

## 25.2 Contracts

| Facility | Guarantee | Cost model |
| :--- | :--- | :--- |
| Breakpoint insertion | Original instruction byte(s) restored on removal; single-step over a breakpoint uses an out-of-line (displaced) copy so other cores never miss it | `O(1)` per breakpoint |
| Hardware watchpoint | Length 1/2/4/8 bytes, naturally aligned; unaligned or larger regions are split (up to the free slot count) or rejected with `ERR_DEBUG_WATCH_UNALIGNED` / `ERR_DEBUG_HW_SLOTS_EXHAUSTED` | zero overhead until trigger |
| Software watchpoint fallback | Page-protection based when debug registers are exhausted (`allow_page_protect`, default on) | one fault per access to the page |
| TTD recording | Deterministic replay of all non-deterministic inputs (syscalls, timers, RDTSC/RDRAND, interrupts, thread schedule) | bounded by trace ring capacity (`__dbg_ttd__`); `ERR_DEBUG_TTD_TRACE_FULL` |
| Session isolation | Debugger never mutates debuggee memory except by explicit `set`/`patch` commands, which are logged in the TTD trace | n/a |
| Redaction | Secret/physical regions are never returned in any protocol | constant per refused read |
| Detach safety | all patches removed before the first resume after `detach` | `O(patches)` |

## 25.3 Edge Cases

1. **Breakpoint in code being JIT-recompiled**: the interpreter engine deoptimizes the frame (OSR table, `__vm_osr_map__`) before the trap is armed; the breakpoint binds to bytecode offsets in Tier 1 and is re-bound on re-tier-up.
2. **Watchpoint on `$vmem` logical address**: resolved through `__addr_trans_table__` at every compaction epoch; when the backing physical slot moves, the debug register is re-armed atomically with the move (page-table commit gate).
3. **Optimized-out variables**: shown as `<optimized out>` with the DWARF location list that was elided; never fabricated.
4. **Stripped binaries**: `__dbg_dwarf__` strip policy decides whether symbols exist; frame unwinding still works through `.eh_frame` CFI.
5. **Attach to a process under `$recover`**: panic trapping is suspended while the debugger holds the stop event, so the first-chance panic is visible.
6. **Multiple debuggers**: second attach is refused (single tracer), reported with the owner's identity (`ERR_DEBUG_ALREADY_TRACED`).
7. **Security**: attaching to a process using `$tier1_secure_sram` secrets or `__vetragot__` tables requires the elevated debug capability; reads of those regions return a redaction marker.
8. **`fork`/`exec` in the target**: `follow_fork_mode` = `parent` (default), `child`, or `both` (spawns a second session); breakpoints are copied into the child's address space on `fork` and removed on `exec`.
9. **Self-modifying code / `mprotect` of patched pages**: patches are re-asserted on the next stop; a page that becomes non-writable during patch is patched via `/proc/<pid>/mem` / `WriteProcessMemory` (kernel path) instead of the target's own mapping.
10. **Signal during displaced single-step**: the step is abandoned, the original byte restored, and the signal delivered; the breakpoint is re-armed on return.
11. **Debugging at `SISE` hard-real-time**: only `$stepi`, hardware breakpoints and `$ttd` with `memory_delta` backend are allowed; software patches would violate the cycle budget and are refused with `ERR_DEBUG_ARCH_UNSUPPORTED`.
12. **Recursion and `step_over`**: the temporary breakpoint after a call is conditioned on `CFA >= original CFA`, so a recursive callee reaching the same address does not end the step early.
13. **`step_in` into an `$async $fn`**: stops in the continuation's first statement on the *callee* routine; `step_over` waits for the awaited `$handle` to become ready on the *current* routine (fiber-aware stepping, never blocking other routines).

## 25.4 Pure-Vetra Examples

```vetra
# In-source conditional breakpoint with safe logging (proposed statement form, R2-B5-01).
$fn:"drain_queue"(Queue q) -> u32 {
    $var: u32 drained <- 0;
    while (!q.empty()) {
        $var: Item it <- q.pop();
        $breakpoint(condition <- (it.priority > 200 && drained > 1000));
        process(it);
        drained <- drained + 1;
    }
    $ret drained;
}
```

```vetra
# Programmatic session: launch, set a conditional logpoint + data watchpoint, run to the first panic.
$async $fn:"find_first_panic"(str exe) -> Result[StopEvent, DebugError] {
    $var: DebugSession s <- await DebugSession::launch(LaunchSpec { program: exe, args: [], stop_on_entry: true })?;

    s.set_breakpoint(BreakpointSpec {
        file: Option::Some("ingest.vtra"), line: Option::Some(142),
        condition: Option::Some("batch_index > 100 && loss_value > 0.85"),
        log_message: Option::Some("hit batch={batch_index} loss={loss_value}"),
        ignore_count: 0, hardware: false, temporary: false,
        function: Option::None, address: Option::None, handle_filter: Option::None
    });                                                   # logpoint: does not stop, condition runs in-process

    $var: WatchSlot w <- await s.set_watchpoint(WatchSpec {
        vmem_addr: 0x0000_7F00_1000, size: 8, access: AccessKind::Write, condition: Option::None
    })?;

    await s.arm_all()?;
    loop {
        $var: StopEvent ev <- await s.resume(Option::None)?;
        if (ev.reason == StopReason::Panic) { $ret Result::Ok(ev); }
        if (ev.reason == StopReason::Exit)  { $ret Result::Err(DebugError::ERR_DEBUG_NO_SUCH_TARGET); }
    }
}
```

```vetra
$test: "debug_roundtrip_leaves_text_unchanged" {
    $var: DebugSession s <- await DebugSession::launch(LaunchSpec { program: "./testbin/loop", args: [], stop_on_entry: true })?;
    $var: u64 before <- hash_text_segment(&s);
    s.set_breakpoint(BreakpointSpec::at_line("loop.vtra", 7));
    await s.arm_all()?;
    await s.detach(false)?;
    assert_exact(hash_text_segment_of_pid(s.pid()) == before);
}

$bench: "bp_hit_condition_false_fast_path"(iterations: 1_000_000, warmup: 10_000) {
    # Measures the in-process evaluator path (no debugger round trip). Budget: < 100 ns per hit.
    drain_queue_with_cold_condition();
}
```

## 25.5 Platform, Performance & Test Guidance

- **Platform**: Linux uses `ptrace`/`PTRACE_SEIZE` (+ `process_vm_readv`, `/proc/<pid>/mem`); macOS uses Mach exception ports (`task_set_exception_ports`, `thread_get_state`); Windows uses the Win32 Debug API (`WaitForDebugEventEx`, `ContinueDebugEvent`, `GetThreadContext`/`Wow64GetThreadContext`). All three expose the same command semantics; differences are limited to the `handle` table and attach privileges (Section 21.1).
- **Performance budgets**: fast-condition evaluation `< 100 ns` per hit (otherwise it falls back to a debugger round trip, flagged in the session log with `ERR_DEBUG_CONDITION_COMPILE_FAILED` reason `not_inlinable`); breakpoint stop-to-DAP-event latency `< 200 us` local; TTD recording overhead target `< 2%` with Intel PT, `< 10x` slowdown for software-only (`memory_delta`) record; `stackTrace` `< 5 ms` for 100 frames on warm caches.
- **Tests**: scripted sessions (golden transcripts) for every stepping command on x86-64 and AArch64; TTD record/replay equivalence test (replay reaches identical register state at every recorded event); DAP conformance suite (request/response schema validation for every row of Section 17.1); RSP packet fuzzing; DWARF reader fuzzing (`$fuzz: "dwarf_reader"`, `"cfi_program"`, `"loclist"`); sanitizer corpus (one program per shadow-byte class); detach-leaves-no-trace test above; chaos tests that kill the debugger mid-patch and verify the target's text is repaired by the watchdog (`PTRACE_O_EXITKILL` off, patch journal in `/dev/shm`).
- **Benchmarks**: `$bench` over breakpoint insert/remove, step-over of a 1000-iteration loop, `stackTrace(100)`, `readMemory(1 MiB)`, formatter invocation, and TTD checkpoint creation.

## 25.6 Migration Table: C / C++ / Java / Python / Rust -> Vetra

| Source idiom | Equivalent in Vetra |
| :--- | :--- |
| gdb `break f if x > 3` | `$breakpoint: ($name <- "b"){ $fn: "f"; $condition: (x > 3); }` |
| gdb `watch -l *p` | `$watchpoint: { $address: &p; $size: 8; $access: write; }` |
| gdb `catch syscall write` | not provided as a catchpoint: use `$ttd` syscall events and `setExceptionBreakpoints` `signal:*`; syscalls are *recorded* in TTD, not stopped on |
| lldb `type summary add` / `type synthetic add` | `$formatter` with `$summary` / `$children` |
| WinDbg `.natvis` | `$formatter` (no XML) |
| Python `breakpoint()` / `pdb.set_trace()` | `$breakpoint(condition <- true);` in source |
| Python `sys.settrace` tracing callback | `$std::hooks` `RemovableHandle` hooks (Section 15) |
| Java JDWP `EventRequest` | DAP `setBreakpoints`/`setExceptionBreakpoints` or `DebugSession::set_breakpoint` |
| Java JVMTI `SetEventNotificationMode` | `$std::hooks::engines` hook points |
| Rust `dbg!(expr)` | `log("expr = ", expr)` or `$breakpoint { $log_message: "expr={expr}" }` (no stdout side effect in release) |
| Rust `RUST_BACKTRACE=1` | `VETRA_BACKTRACE=1` (frames from CFI, `$panic` second chance) |
| `valgrind --tool=memcheck` | `$asan` + `$msan` (no emulation layer; `~2x` CPU instead of `~20x`) |
| `rr record` / `rr replay` | `$ttd` + `reverse_continue` |
| `perf record -g` / `perf annotate` | Section 23 sampling profiler + `dbg.disasm` with sample overlay |

## 25.6a Sealed Programs (Design Note)

Debugging a program built from a sealed container needs a **debug grant** unless the debugger user is the signer: without it `vetra debug` refuses to launch or attach (`ERR_SEAL_GRANT_REQUIRED`, with `ERR_DEBUG_ATTACH_DENIED` as the OS-level cause), code pages and the protected region stay redacted (`ERR_DEBUG_REDACTED_REGION`), `DEBUG_SYMBOLS` sections are decrypted only with a `symbols` grant, and core dumps and time-travel recordings exclude sealed regions. A grant never widens VVM capabilities. See [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Section 7.

## 25.7 Cross-Links
[`execution-engine.md`](execution-engine.md) · [`interpreter-engine.md`](interpreter-engine.md) · [`memory-safety.md`](memory-safety.md) · [`compilation-engine.md`](compilation-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../std/devtools/std-devtools-library.md`](../std/devtools/std-devtools-library.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)

See also: the in-source and programmatic face of this engine (`breakpoint()` hook, `show` expression printer, rich tracebacks with locals, `$@ Snoop` tracing, the in-process agent API, crash handler, replay scopes, secret redaction) is [`../std/core/std-debug-library.md`](../std/core/std-debug-library.md).


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Time-travel debugging of device work requires determinism mode `reproducible`; the append-only decision log of `__pipeline__`/`__vetragot__` is the replay input (doc 32 Section 11, doc 33 Section 9). Security faults `E9905`, `E9906`, `E9917` are delivered to the debug engine (doc 33 Section 5).

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
