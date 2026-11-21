# VVM EXECUTION ENGINE: INTERPRETER AND TIERED JIT (W^X)

- **NOTE**: This file specifies how the VVM runs verified code: the Tier 1 bytecode machine (implemented), dispatch techniques, safepoints and counters, the tier policy and thresholds, the Tier 2 copy-and-patch JIT, the Tier 3 sea-of-nodes JIT, on-stack replacement, deoptimization, the W^X code cache, inline caches and quickening. Normative sources: [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 3 to 6, 18, 21, 22, 26 (design) and `docs/.vetra/platform/vvm/interpreter/spec/machine.md`, `spec/instruction_set.md` (implemented).
- **NOTE (execution modes, added)**: the VBF executor modes, the tier-up controller, the calling-convention bridge, fallback when the lowering refuses (E9345) and the threshold table (data, not constants) are specified in [`37-vbf-executor-execution-modes-and-tiering.md`](37-vbf-executor-execution-modes-and-tiering.md) Sections 1, 8, 9 and 10 (DESIGN); the executor defaults of that table apply to the VBF executor.
- **NOTE (executor status, added)**: the interpreter that runs VBF (path A) exists as `vetra/platform/vvm/vbf_interpreter`; its counters, candidate rules, queue, lowering probe, cells and events are the tier-up controller of mode `tiered` with thresholds from `launcher/exec_policy.tbl`. The installation of compiled code and the calling-convention bridge are **DESIGN** (the language level of the package has no indirect call; the route through a signal handler entry is in the package `GAPS.md`): a function the lowering accepts gets a simulated cell and runs in the interpreter, so every result equals `interpret`. See doc 37 Section 17.
- **NOTE (status marks)**: **IMPLEMENTED** = Tier 1 integer-profile machine; **DESIGN** = everything else in this file.
- **NOTE**: tier-up numbers are quoted from the interpreter document. The compiler document uses other numbers; both are given (Section 6).

# 0. VBF-BASED TIERS (ASYNC, LAZY)

**Decision (default).** The VVM executes VBF function records: tier zero is the VBF interpreter (`vbf_exec`), tier one the baseline JIT (`jit_baseline`), tier two the optimizing JIT (`jit_opt`); loader maps the function index and decodes/verifies functions lazily on first call; the verifier runs per function (async task keyed by function hash) and a function is executable only after its verify task completes. Tiers, OSR, deopt and thresholds: [interpreter-engine](../../engines/interpreter-engine.md) section 0; executor and code cache: [execution-engine](../../engines/execution-engine.md) section 0. Launcher flags `--jit` and `--tierup` are unchanged in meaning and defaults but now act on VBF; add-only flags: `--jit-tier={zero,one,two,auto}` [`auto`], `--async-compile` [`on`], `--compile-threads` [cores minus one], `--eager-load` [`off`]. The whole run (load, verify, compile, tier-up, tasks) is async on the VVM scheduler.


## 0.1 Execution flow (the JVM diagram)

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

Hand-off interfaces: `loader -> verifier -> interpreter` (a function is executable once its verify task completes; the interpreter always runs first); `verifier -> jit` (a verified function record is published into the stream and the async pipe of `platform/vbf/async_pipeline`; the JIT polls the pipe by uid: ready queues the function, pending retries, poisoned or cancelled is refused); `jit -> interpreter` (the installer publishes the compiled entry into the dispatch cell; calls read the cell).

## 0.2 Module list: `vetra/platform/vvm/jit`

| Part | Role |
| :-- | :-- |
| `queue` | compile queue: hottest first, ties by publication order, duplicate refused, higher tier upgrades, cancel, bounded |
| `profile` | call and back edge counters, argument feedback, tier decision |
| `baseline` | verified words to operation records (x86-64 emitter input), one pass plus target mapping |
| `optimizing` | speculation on stable arguments (guarded at the cell), constant folding, dead branch removal |
| `install` | code cache, W^X mapping, dispatch cells, version, eviction, the call path |
| `deopt` | reasons, interpreter frame rebuild, debugger switch |
| `osr` | OSR variants and entry |
| `sim` | deterministic simulated back-end for other targets and determinism mode |
| `host`, `handoff` | reference interpreter and dispatcher, compile pump, verifier to JIT pipe poll |

## 0.3 Dispatch table, code cache, W^X

Each function has one entry cell: kind (interpreter stub, machine code, simulated), entry address, size, version counter, last-use tick, state. A call reads the cell: interpreter stub means run tier zero; compiled means check the cell guards, then enter. Install is atomic for readers: the entry, the size and the new version are written first and the kind last (single writer, release order); the previous code is unmapped after the switch. The code cache is bounded by bytes and by entries; installing past a limit evicts the least recently used entry (cell back to the interpreter stub, version + 1, state none so the function can queue again). Executable memory (x86-64 Linux): an anonymous private mapping by the raw `mmap` system call, written while read-write, then `mprotect` to read-execute; a mapping is never writable and executable at once (the write-plus-execute request is refused with `ERR_JIT_WX_VIOLATION` and counted); eviction and invalidation `munmap` the pages.

## 0.4 Tier thresholds and flags

Tier zero is the interpreter. Tier one (baseline) after 10 calls (the fixed engine constant); tier two (optimizing) at the first `--tierup` value (1000); OSR when the back edge count crosses the second value (10000). `--jit=on|off`, `--tierup=T1:T2`, `--jit-tier={zero,one,two,auto}` (zero never compiles, one caps at the baseline, two compiles the optimizing tier at the first threshold, auto climbs), `--async-compile=on|off` (off compiles inline at the request), `--compile-threads N` (workers; the cooperative pump of one thread is the deterministic default), `--osr=on|off`. `--max-steps` and `--trace` keep tier zero (exact fuel and exact steps).

## 0.5 Deoptimization: reasons and state transfer

Reasons: `GUARD_ARG` (a speculated argument differs), `DEBUGGER` (a breakpoint or step forces the interpreter), `INVALIDATED` (entry released), `STORM` (three deopts of one function: the entry is released and the function pinned for 60 ticks). Guards run before the first compiled instruction, so the state to transfer is the entry anchor: the interpreter frame is rebuilt at pc 0 with the arguments in v0.. and the other registers zero (from the VBF anchors and DCVBF for deeper anchors); the call then runs in the interpreter and yields the same result. Every deopt pushes a notification event.

## 0.6 Debugger and unified-compute interplay

Breakpoints and stepping force the interpreter: the function's cell is kept but calls skip it (`debug` switch), so the debugger always sees interpreter frames; patching compiled entries is not used. The JIT may target accelerator back ends (`platform/vdk/backends`: gpu, aarch64, fallback) when the vctrl controller places the work there; the compile request carries the placement, the lowering is selected by target id, and a failed lowering falls back to the simulated or CPU entry (unified compute and memory docs 30 to 35).

## 0.7 Errors

Registry namespace of module `vvm/jit` (`vetra/platform/vre/registry`, one namespace per module): `ERR_JIT_NOT_COMPILABLE`, `QUEUE_FULL`, `QUEUE_DUPLICATE`, `QUEUE_EMPTY`, `UNKNOWN_FUNCTION`, `NOT_VERIFIED`, `CANCELLED`, `POISONED`, `EXEC_MEMORY`, `WX_VIOLATION`, `CODE_TOO_LARGE`, `OSR_UNSUPPORTED`, `DEOPT_STORM`, `NO_ENTRY`, `BAD_TIER`, `HOST_UNSUPPORTED` (local numbers 1 to 16).

## Table of Contents

0. [VBF-BASED TIERS (ASYNC, LAZY)](#0-vbf-based-tiers-async-lazy)
1. [Execution Model Overview](#1-execution-model-overview)
2. [Tier 1: The Bytecode Machine (Implemented)](#2-tier-1-the-bytecode-machine-implemented)
3. [Dispatch Techniques](#3-dispatch-techniques)
4. [Safepoints, Fuel and the Pending Word](#4-safepoints-fuel-and-the-pending-word)
5. [Profiling Counters and Heat](#5-profiling-counters-and-heat)
6. [Tier Policy and Thresholds](#6-tier-policy-and-thresholds)
7. [Tier 0: AST and VIR Evaluation](#7-tier-0-ast-and-vir-evaluation)
8. [Inline Caches, Feedback and Quickening](#8-inline-caches-feedback-and-quickening)
9. [Tier 2: Copy-and-Patch JIT](#9-tier-2-copy-and-patch-jit)
10. [Tier 3: Sea-of-Nodes Optimizing JIT](#10-tier-3-sea-of-nodes-optimizing-jit)
11. [Compile Queue, Workers and Budgets](#11-compile-queue-workers-and-budgets)
12. [On-Stack Replacement](#12-on-stack-replacement)
13. [Deoptimization](#13-deoptimization)
14. [The W^X Code Cache](#14-the-wx-code-cache)
15. [Instruction-Cache Coherence per Architecture](#15-instruction-cache-coherence-per-architecture)
16. [Equivalence Contract and Edge Cases](#16-equivalence-contract-and-edge-cases)
17. [Directive Blocks and Configuration Keys](#17-directive-blocks-and-configuration-keys)
18. [Performance Targets Versus Measured](#18-performance-targets-versus-measured)
19. [Cross-Links](#19-cross-links)

---

# 1. Execution Model Overview

```mermaid
graph TD
    A["Verified code object"] --> B{"Execution heat"}
    B -->|"0: single step / REPL"| C["Tier 0: VBF interpreter / VIR evaluator"]
    B -->|"heat > 10"| D["Tier 1: bytecode machine"]
    D -->|"heat >= 1000"| E["Tier 2: copy-and-patch"]
    E -->|"heat >= 10000"| F["Tier 3: sea-of-nodes"]
    D -.->|"OSR"| E
    E -.->|"OSR"| F
    F -.->|"deopt"| D
    E -.->|"deopt"| D
```

Three invariants hold for every tier:

1. the executing routine never waits for the compiler (asynchronous compile, atomic swap of the entry cell);
2. all tiers give bit-identical observable results;
3. any tier can be abandoned: deoptimization always lands in Tier 1 with an exactly reconstructed frame.

---

# 2. Tier 1: The Bytecode Machine (Implemented)

## 2.1 Structure

| Part | Implementation (`src/machine_*.vtra`) |
| :--- | :--- |
| fetch and decode | read a 32-bit word, split the opcode byte, decode operands by format |
| dispatch | `src/dispatch_tree.vtra`, **generated**: a balanced tree of `$if` over the opcode byte in groups of at most eight, because the first language level has neither `switch` nor function pointers |
| handlers | one function `vh_<mnemonic>` per integer-profile opcode (54 handlers; `WIDE` handled by fetch) |
| step | `vm_step` executes exactly one instruction (the step hook; a monitor calls it repeatedly) |
| run | `vm_run` loops `vm_step` |
| trace | with `trace` set, `vm_trace` writes `trace step=<n> fn=<id> pc=<word> op=<MNEMONIC> a=.. b=.. c=.. x1=.. x2=..` to descriptor 2 before each instruction (`--trace`, `--trace-limit N`) |
| restart | `vm_restart` re-runs from the start with the same arena, registers, frames and arguments (used by reverse execution) |
| poll | `vm_poll` at every `SAFEPOINT` and `OSR_ENTRY` |

## 2.2 Reference semantics of the loop

The user-visible semantics of the dispatch loop are exactly those of this ordinary loop (the real machine lowers it differently; see Section 3):

```vetra
$fn:"vm_run"(&mut VmFrame f, &VmCode code) -> Result[Value, InterpError] {
    $var: usize pc <- f.pc;
    while (true) {
        $var: u32 w <- code.words[pc];
        pc += 1;
        switch (w >> 24) {
            case 0x01: { f.reg[(w >> 16) & 0xFF] <- imm16(w); }
            case 0x10: { f.reg[(w >> 16) & 0xFF] <- f.reg[(w >> 8) & 0xFF].i64 + f.reg[w & 0xFF].i64; }
            case 0x20: { if (f.reg[(w >> 8) & 0xFF].truthy()) { pc <- jump_target(w, pc); } }
            case 0xB0: { poll_safepoint(f, pc)?; }
            else:      { $ret Result::Err(InterpError::ERR_INTERP_TRAP); }
        }
    }
}
```

The `else` arm is unreachable for verified code. In the implemented machine an unknown opcode after a poisoned load traps `illegal`.

## 2.3 State owned by the machine

| State | Detail |
| :--- | :--- |
| registers | in the register stack at the top of the arena |
| control stack | array of 64-byte frame records outside the arena |
| `cpu.pending` | request flag; when set, the run loop ends with `RS_PAUSED` and the machine stays resumable |
| counters | per-function invocations and taken back edges |
| native log | bounded log of host-native results for replay (Section 2.5) |
| step counter | for `--max-steps` and traces |

## 2.4 Run results

| Result | Meaning |
| :--- | :--- |
| exited | entry returned or `exit` native; status 0..255 |
| trapped | a trap fired; reason recorded |
| `RS_PAUSED` | pending word set at a poll; resumable |
| fuel | `--max-steps` reached; refused before the instruction runs (trap `fuel`) |

## 2.5 Replay

The machine records the results of the host natives (open, read, write, close, with the bytes a read delivered) in a bounded log. A reverse command restarts the machine and runs it again to the earlier step; natives return the logged results without touching the host, so output is not repeated and input is not consumed twice. Window bounds: `--replay-steps N` (default 1,000,000) and a 16 MiB native log; beyond either bound reverse execution is unavailable. A reverse step costs a replay of the run so far.

---

# 3. Dispatch Techniques

| Technique | Cost per simple op | Used by | Status |
| :--- | :--- | :--- | :-: |
| Balanced `$if` tree over the opcode byte | highest of the table (a few compares per op) | the implemented machine; the bootstrap-compatible portable fallback | IMPLEMENTED |
| Central `switch` plus bounds check | `~8-12` cycles (shared branch mispredicts) | portable fallback when computed goto is unavailable | DESIGN |
| Direct threaded (replicated indirect jump at the end of every handler) | `~3-5` cycles | Tier 1 default on x86-64 and AArch64 | DESIGN |
| Tail-call threaded (guaranteed tail calls) | `~3-4` cycles, no register spills across handlers | Tier 1 when the backend guarantees tail calls | DESIGN |
| Superinstructions | one dispatch per 2-3 ops | selected by profile at quickening | DESIGN |

Computed goto is **not** a user-level construct: the backend lowers a recognised dispatch-loop shape (the plan names it `@vm_dispatch`) into direct-threaded code. Dispatch goes through a *table pointer* so that trace, coverage, profile and debug modes are different tables over the same handlers.

The design ladder of dispatch levels, tied to what the compiler offers:

| Level | Mechanism | Needs |
| :-: | :--- | :--- |
| D0 | binary decision tree of `$if` | first language level (exists) |
| D1 | `$switch` lowered to a dense jump table | compiler rung with `$switch` |
| D2 | replicated-tail direct threading | backend recognition of the dispatch-loop shape |
| D3 | tail-call threading | guaranteed tail calls |

---

# 4. Safepoints, Fuel and the Pending Word

| Item | Rule |
| :--- | :--- |
| Safepoint locations | function entry (`SAFEPOINT`), loop head (`OSR_ENTRY`), calls, back edges |
| Poll | one load and a predictable branch on the pending word |
| Maximum time between polls | bounded; default 1 ms of work (configurable) |
| Fuel | decrementing counter set so that one quantum is about 1 ms of work (calibrated at start; initial guess 20,000 back edges or calls); at zero the slow path checks wall-clock budget, `max_steps` and the rate limiter, then refills; the slow path never blocks the worker |
| Rate limiter | token-bucket limiter meters execution speed against CPU load and memory-bus latency |
| Implemented | counts the poll; if `cpu.pending` is set ends the run loop with `RS_PAUSED`; counters per function |

The pending bits of the design are listed in [`1-architecture-and-goals.md`](1-architecture-and-goals.md) Section 7.2.

---

# 5. Profiling Counters and Heat

| Counter | Updated | Meaning |
| :--- | :--- | :--- |
| `InvocationCounter` | on function entry | calls |
| `BackEdgeCounter` | on every loop iteration (taken back edge) | loop trips |
| `ExecutionHeat` | derived | `Invocation + 8 * BackEdge` |

`vmtool run --counters` prints them on standard error; the monitor's `counters` command shows them. From Tier 1, counters update on every execution; once a function is more than 10 times its Tier 2 threshold the counters switch to 1-in-8 sampling to cap overhead below 3 percent (DESIGN).

---

# 6. Tier Policy and Thresholds

| Transition | Preset `interp-doc` (default, normative) | Preset `compiler-doc` |
| :--- | :--- | :--- |
| Tier 0 to Tier 1 | `heat > 10` (fixed engine constant) | `call_count >= 2` |
| Tier 1 to Tier 2 (whole function) | `heat >= $t1_to_t2` = `1000` (REPL session default `100` via `jit_threshold`) | `call_count >= 1000` or `backedge_count >= 50,000` |
| Tier 1 or 2 to Tier 3, or loop OSR | `heat >= $t2_to_t3_osr` = `10000` | `call_count >= 100,000` or `@hot` |
| OSR trigger | loop back-edge counter crosses the threshold while the loop runs; entry at the next back-edge safepoint of an `OSR_ENTRY` loop | back-edge count `>= 50,000` |
| deopt storm | more than 20 deopts of one function in 10 s: pin to Tier 2, `ERR_INTERP_DEOPT_STORM` (degrade) | 3 deopts: pin to Tier 1 for 60 s |
| `__autograd_jit__` bypass | pre-compile listed kernels at Tier 3 before step 0 | same |

The two presets change numbers, not structure: interpreter {Tier 0 VBF-record evaluation (the title of Section 7 keeps the historical name), Tier 1 bytecode, Tier 2 copy-and-patch, Tier 3 sea-of-nodes} corresponds to compiler {tier 0 constant-evaluation VIR interpreter, no bytecode tier, tier 1 `-O0` template codegen, tiers 2 and 3 `-O2/-O3`}. `deterministic_tiering` (tier-up by invocation count only, compile awaited synchronously) exists for tests.

Pinning: `Session::pin_tier(fn, t)`, the REPL command `:tier fn N` and `$inptreval(..., tier: N)` disable automatic tier-up for the function. Pinning to a tier never compiled enqueues the compile and the call continues in the lower tier until the cell flips.

---

# 7. Tier 0: AST and VIR Evaluation

Tier 0 evaluates the VBF function record (or, for a REPL line, the one declaration just streamed into VBF) directly; it never walks a program-wide tree and builds none. Where the historical design said AST evaluation, the VBF interpreter `vbf_exec` and the per-function VIR evaluator now apply. Tier 0 gives zero start-up latency (`$inptreval("40 + 2")` cold start below 50 microseconds, REPL definitions below 1 ms). The plan shares one VIR evaluator between Tier 0 and the compile-time constant evaluator so that `$cmplreval` and run-time evaluation cannot disagree. Runtime evaluation spellings (`$inptreval`, `$inptrexec`, `$probe`) are owner decisions of 2026-11-13; their destination-type coercion is PENDING CONVENTION R2-B5-04 in the engine document. Tier 0 is DESIGN.

---

# 8. Inline Caches, Feedback and Quickening

## 8.1 Inline-cache states

| State | Contents | Hit cost | Transition |
| :--- | :--- | :--- | :--- |
| `UNINIT` | empty | miss | first execution to `MONO` |
| `MONO` | `(shape id, layout epoch)` to target | 1 compare, 1 load | second shape to `POLY` |
| `POLY` | up to 4 entries | linear scan of at most 4 | fifth shape to `MEGA` |
| `MEGA` | global hash cache keyed `(shape, name)` | hash probe `~10-20 ns` | stays |

Invalidation is epoch based; readers never lock.

## 8.2 Type feedback

Per profiled site: observed operand kinds (bitset), top 4 shape ids, branch taken counts (saturating `u16`), top 4 call-target histogram, loop trip-count histogram buckets (1, 2-8, 9-64, 65+), never-executed flags. Records live in a per-function feedback vector in `$tier2_dram` (16-64 bytes per site) and are the sole input of Tier 3 speculation.

## 8.3 Quickening

A generic opcode may rewrite itself in place (single-writer word store) to a specialized opcode when feedback is stable (`ADD_I64` to `ADD_I64_CHK` to `ADD_F64`; `GETFIELD` to `GETFIELD_MONO_SLOT`; `LOAD_GLOBAL` to `LOAD_GLOBAL_CONST`). A guard failure de-quickens; three failures in 1000 executions pin the site generic. Quickening is why Tier 1 reaches 3-5 cycles per simple op without a JIT.

## 8.4 Superinstructions

`CMP_LT_I64_JMP` (already in the container as a compiler-emitted fusion), `LOAD_MEM_ADD_I64`, `LOAD_CONST_MUL_F64`, `MOVE_RET`, `GETFIELD_CALL_METHOD`. Fusions never cross a safepoint, branch target or `OSR_ENTRY`.

---

# 9. Tier 2: Copy-and-Patch JIT

| Aspect | Specification |
| :--- | :--- |
| Mechanism | pre-compiled machine-code stencils per opcode with holes for register offsets, immediates, constant-pool slots and the continuation; concatenate and patch |
| Compile latency | `< 0.1 ms` per function target, `< 1 ms` hard |
| Stencil library | generated at build time per target (x86-64, AArch64) from the engine's own handlers by the compilation engine; embedded read-only data of about 200-400 KiB per target |
| Emission | copy bytes, patch holes, fall through when the successor is the next opcode; branches patched after layout in `O(code size)` |
| Registers | `v` registers stay in the VM frame (memory) except 4-6 hot loop-carried values pinned to callee-saved machine registers by a linear scan over the loop; keeps OSR transitions cheap |
| Performance | `1.5x`-`4x` over Tier 1; about `2x`-`3x` slower than Tier 3 on numeric loops |
| Zero IR | emits machine code directly from bytecode with no tree or SSA stage (input is the VBF function record) |

---

# 10. Tier 3: Sea-of-Nodes Optimizing JIT

## 10.1 IR

| Aspect | Specification |
| :--- | :--- |
| IR | graph of nodes (values, effects, control) with explicit effect and control edges; floating nodes scheduled late; SSA by construction |
| Node families | `Const`, `Param`, `Phi`, typed arithmetic and logic, `Load`/`Store` (alias class, tier tag), `Call` (direct, indirect, inlined), `Guard` (with deopt id), `LoopHeader`/`LoopExit`, `Safepoint`, `AllocNew` (virtual until escape), `MemBarrier`, `VectorOp`, `Intrinsic` |
| Pipeline | graph from bytecode and feedback, inlining, escape analysis, type specialization, loop optimizations (LICM, unrolling by trip-count feedback, strength reduction, range-check elimination), auto-vectorization, GVN/CSE, dead-code elimination, scheduling, instruction selection, register allocation, emission plus deopt metadata |
| Back half | the plan reuses the compiler back end (SoN to LIR/VIR to isel, register allocation, emission) |
| Compile latency | 1-10 ms per function in the background; hard cap 250 ms or 32 MiB of compiler heap |

## 10.2 Inlining heuristics

Budget `$inlining_depth` (default 4); callee bytecode `<= 35` bytes inlined if hot; `<= 325` bytes if call-site frequency is high; recursive depth 1; never inline across `$async` boundaries or `$yield` points.

## 10.3 Optimization catalogue

| Optimization | Preconditions | Deopt interaction |
| :--- | :--- | :--- |
| type-feedback specialization (monomorphic inlining) | `MONO` cache or single dominant target | guard `class_check` |
| polymorphic inlining (2-4 targets) | `POLY` with top-2 cover `>= 90%` | final guard to deopt or megamorphic call |
| escape analysis and scalar replacement | allocation does not escape | virtual object rematerialized at deopt |
| lock and `$defer` elision | non-escaping resources | none |
| LICM, strength reduction | pure expressions | none |
| range-check elimination | induction variable bounds proven | guard `range_check` hoisted before the loop |
| null and bounds-check elimination by dominance | dominating check | none |
| auto-vectorization | countable loops, no loop-carried dependence | alignment peel guards, scalar fallback |
| `$stmac` transition-table lowering | static transition set | none |
| pipeline loop fusion | stages without cross-stage side effects, no `$latch` observers | deopt reverts to unfused staged execution |
| dead branch elimination | branch never taken in feedback | `unstable_if` guard |
| constant folding with `$comptime` values | compile-time constants | none |
| `$vmem` epoch-check hoisting | single pinned epoch across the loop | stale epoch raises `StaleAddrRefError` (`E8301`), not deopt |

Vectorization widths: AVX2 and AVX-512 on x86-64 (`vzeroupper` discipline), NEON and SVE2 on AArch64 (vector-length agnostic for SVE); reductions only when the operation is associative under the active `float_mode`, so results stay bit-identical across tiers.

---

# 11. Compile Queue, Workers and Budgets

| Item | Rule |
| :--- | :--- |
| Request | `(code object id, tier, OSR entry or whole function, feedback snapshot)` |
| Order | priority queue by `heat / estimated compile cost`; Tier 2 requests outrank Tier 3; duplicates coalesce; an in-flight function is not re-queued |
| Workers | background; default `max(1, cores/4)` Tier 3 workers and 1 Tier 2 worker; never on the executing routine's worker |
| Publication | atomic swap of the function's entry-point cell (single `u64` store release; callers load acquire) |
| Budgets | Tier 2 `< 0.1 ms` target (`< 1 ms` hard); Tier 3 hard cap `250 ms` or `32 MiB`; exceeding it abandons the compile (`ERR_INTERP_JIT_COMPILE_FAILED`, function marked `no-tier3` for a backoff window, execution continues in Tier 2) |
| Back-pressure | queue longer than `4 x workers`: lowest-priority requests dropped (re-armed by later overflows); token bucket limits JIT CPU to `jit_cpu_pct` (default 25 percent of a core on shared hosts) |

---

# 12. On-Stack Replacement

## 12.1 Entry (Tier 1 to Tier 2 or 3 mid-loop)

1. the back-edge counter crosses the threshold while the loop runs;
2. an OSR block is compiled with an entry at the loop header;
3. at the next back-edge safepoint of an `OSR_ENTRY` the transfer code reads the interpreter register window, stores each live register to its machine location per the entry state, and jumps into the compiled loop.

Only loop headers marked `OSR_ENTRY` are entry points. The `OSRMAP` section (Section 7.5 of the image format) lists, per loop, the live registers and their kinds: it is the contract between the verifier, Tier 1 and the compilers. One OSR entry exists per loop header per tier; the outermost loop whose body contains the hot back edge is compiled when it fits the budget, otherwise the inner loop alone.

## 12.2 Exit

Loop exits and guard failures return to Tier 1 through the deopt path; the compiled OSR block never outlives the call (it is attached to the activation, not published as a function entry).

## 12.3 Verification of OSR

The tests force OSR at iteration `k` for every `k` in `0..N` over a corpus of loops and compare final state (layer TL6 in the plan).

---

# 13. Deoptimization

## 13.1 Reasons

| Reason | Raised by | Action |
| :--- | :--- | :--- |
| `class_check` / `type_check` | shape or type guard failure | de-quicken, record failure, maybe recompile with wider feedback |
| `null_check` | `GUARD_NONNULL` | resume in Tier 1 where the non-optional error is raised with the exact span |
| `range_check` | bounds guard | resume, raise the index error at the right statement |
| `overflow` | arithmetic guard in checked profiles | resume, raise overflow trap |
| `unstable_if` | branch assumed untaken | recompile with the branch included |
| `unreached` / `uncommon_trap` | code marked unreachable by feedback | recompile |
| `osr_unsupported` | loop shape not OSR-safe | stay in current tier, `ERR_INTERP_OSR_UNSUPPORTED` logged |
| `layout_epoch` | `$struct`/`$cls` redefinition | invalidate dependents |
| `debugger` | breakpoint armed in this function | force Tier 1 |
| `deopt_storm` | more than 20 deopts of one function in 10 s | pin to Tier 2, `ERR_INTERP_DEOPT_STORM` |

## 13.2 Scope descriptors and procedure

Each guard has a scope descriptor: `(bytecode pc, register map, expression-stack map, virtual objects to rematerialize, locks and defers held)` stored in the code region's metadata area. Procedure: save machine state, look up the descriptor by deopt id, allocate the Tier 1 frame, materialize each register from its machine location (register, spill slot, constant, virtual object), re-enter Tier 1 at the *failing* instruction so it is re-executed generically (idempotent because guards precede side effects). Inlined callees are reconstructed as separate Tier 1 frames, one per inlined scope.

## 13.3 Emitted guard shape

| Architecture | Guard | Exit |
| :--- | :--- | :--- |
| x86-64 | compare of the type tag, conditional jump (macro-fused) | out-of-line stub pushes the deopt id and jumps to the shared trampoline |
| AArch64 | load, compare, conditional branch | stub loads the id and branches to the trampoline |
| GPU | predicated branch to a kernel-wide trap that sets a deopt flag in global memory | host re-launches in the interpreter-managed fallback kernel after kernel completion |

Stubs live in a cold segment (separate page) so the hot path stays dense.

## 13.4 Catastrophic traps

A severe fault (stack corruption, unresolvable dynamic cast, illegal instruction) degrades only the faulted fiber to a deterministic lock-step interpreter, raises a quarantine flag on the function's code epoch (workers keep compiling everything else and hold only the publication of that function's entries) and surfaces a diagnostic without terminating the session.

---

# 14. The W^X Code Cache

## 14.1 Policy

Pages are never writable and executable at once. Emission maps pages `RW`; after code generation and relocation patching, the seal gate flips to `RX` and synchronizes the instruction cache; only then is the entry cell published. Any attempt to create a W and X page is `ERR_INTERP_WX_VIOLATION` (`E9470`), the only error fatal to a session. Dual-mapping (separate RW and RX views of the same pages) is avoided where per-thread write protection suffices; on Linux x86-64 the plan chooses a `memfd` dual mapping so that the gate holds no page flip.

| Platform | Mechanism |
| :--- | :--- |
| Linux, other POSIX | anonymous private mapping, toggled with `mprotect` |
| macOS arm64 | `MAP_JIT` plus per-thread `pthread_jit_write_protect_np` |
| Windows | `VirtualAlloc` then `VirtualProtect` |

## 14.2 Lifecycle

| Phase | Description |
| :--- | :--- |
| Allocate | `RW` pages from the code region (default 128 MB split into hot (Tier 3), warm (Tier 2) and cold-stub segments) |
| Emit and patch | write code, relocations, metadata; execution impossible |
| Seal | gate: `RW` to `RX`, instruction-cache coherence, then publish the entry cell |
| Live | callers jump through the entry cell; direct-call patching uses indirect-through-cell or atomic aligned word patches (x86-64 `rel32`; AArch64 `B imm26` within +-128 MiB, trampolines beyond) under the same two-phase toggle for the affected page only |
| Not-entrant | after invalidation the entry cell is redirected to the lower tier; running activations drain at their next safepoint or are deoptimized lazily on return |
| Reclaim | epoch-based sweeper frees not-entrant code once no activation references it (stack scan at safepoints); compaction only for cold segments |
| Full | `ERR_INTERP_CODECACHE_FULL` (`E9469`): sweeper runs aggressively, Tier 3 compiles pause, execution continues in lower tiers; never fatal |

## 14.3 Seal batching

JIT code is sealed per blob of at most `seal_blob_max` bytes (default 64 KiB, PENDING in the engine document); a larger result is cut into segments, each sealed in its own bounded gate, and the entry cell is published only after every segment is sealed.

## 14.4 Placement

The code region lives in `$tier2_dram`, pinned (not relocatable by `__stackpointer__`) because machine code embeds absolute addresses. Metadata (scope descriptors, debug info, inline caches) is relocatable and referenced by logical `$vmem` coordinates. Compiled code never embeds physical addresses; loads and stores go through handle resolution with a one-entry per-site cache keyed by epoch (about 1 ns on a hit).

---

# 15. Instruction-Cache Coherence per Architecture

| Architecture | Requirement |
| :--- | :--- |
| x86-64 | hardware snoops; no software flush; a serializing instruction before the first execution of freshly written code (guaranteed by the kernel path of `mprotect`) |
| AArch64 | clean data cache to point of unification (`DC CVAU`), invalidate instruction cache (`IC IVAU`), `DSB ISH`, `ISB`; failure is `ERR_INTERP_ICACHE_SYNC_FAILED` (`E9473`) and the code is not published |

These three primitives are engine-internal intrinsics, not callable from user code.

---

# 16. Equivalence Contract and Edge Cases

| # | Rule |
| :-: | :--- |
| 1 | stack depth exceeded raises a recoverable `ERR_INTERP_STACK_DEPTH`, not a native stack overflow |
| 2 | integer overflow is checked in debug profiles (panic), wrapping only through explicit wrapping operators; the integer profile's `+ - *` wrap |
| 3 | fused multiply-add only if all tiers fuse identically; reductions never reassociated |
| 4 | self-modifying or `eval`-like paths invalidate compiled code with the architectural barrier |
| 5 | recursion during OSR: one OSR entry per loop header per tier |
| 6 | debugger attach forces Tier 1 for the affected functions |
| 7 | running activations of a redefined function continue with the old code until return |
| 8 | exception unwinding through JIT frames uses unwind info registered per compiled function; inlined frames expand through scope descriptors so `$defer` and `$drop` run in order |
| 9 | patch windows are per page and signal-safe; live code is never `RW` |
| 10 | `fork` of the host: the code region is excluded from the child unless `fork_jit: copy`; the child restarts in Tier 1 |
| 11 | GPU kernels are not re-entered mid-flight; a deopt flag read after completion triggers the fallback path |
| 12 | runtime `$inptreval` inside a `$comptime` function is a compile error |

---

# 17. Directive Blocks and Configuration Keys

The interpreter directive family (`$interp`, `$jit`, `$osr`, `$code_cache`, `$cache_sync`) is defined by the engine document and remains PENDING CONVENTION R2-B5-04 for `docs/conventions`. Representative forms:

```vetra
$jit: ($name <- "jit_compiler_core"){
    $tier2_threshold: 1000;
    $tier3_threshold: 10000;
    $opt_level: aggressive;
    $vectorize: true;
    $inlining_depth: 4;
}

$osr: ($target_loop <- "matrix_multiply_inner"){
    $trigger_iterations: 5000;
    $action: swap_stack_to_native;
}

$code_cache: ($name <- "jit_executable_pool"){
    $size_mb: 128;
    $wx_enforcement: strict;
    $page_protection: toggle_rw_rx;
}
```

| Phase-0 key | Meaning |
| :--- | :--- |
| `__vm_tierup__` | tier thresholds `$t1_to_t2`, `$t2_to_t3_osr` |
| `__vm_icache__` | inline-cache width and slot count |
| `__vm_osr_map__` | OSR and deopt tables |
| `jit_harden` | constant blinding, layout randomization, retpoline thunks |
| `deterministic_tiering` | test mode |

---

# 18. Performance Targets Versus Measured

| Metric | Design target | Measured (implemented Tier 1) |
| :--- | :--- | :--- |
| Tier 1 dispatch | under about 5 cycles per simple bytecode | switch-tree machine: `33x`-`118x` slower than native on four programs |
| Tier 2 compile | `< 0.1 ms` per function | not built |
| JIT code after warmup | within `1.5x` of AOT `-O2` on numeric kernels | not built |
| `$inptreval("40 + 2")` cold | `< 50 us` | not built |
| REPL definition latency | `< 1 ms` | not built |
| verifier | `50-100 MB/s` | not measured here |
| call overhead | `< 200 ns` Tier 1, `< 20 ns` Tier 2 and 3 | not measured |

Benchmarks the design requires: start-up latency, warm-up curve, steady-state throughput, deopt recovery time, compile throughput, REPL latency, verifier MB/s. Gates are non-flaky: pinned core, medians of at least 15 samples, thresholds with 2x slack; a deterministic VM instruction-count mode serves CI.

---

# 19. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../engines/compilation-engine.md`](../../engines/compilation-engine.md)
