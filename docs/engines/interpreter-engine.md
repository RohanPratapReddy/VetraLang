# END-TO-END CODE INTERPRETER & JUST-IN-TIME (JIT) ENGINE SPECIFICATION

- **NOTE**: This specification defines the complete end-to-end architecture, multi-tier execution models, single-step compilation-to-execution pipeline, and JIT compiler runtime of the native **Code Interpreter & JIT Engine**. For deterministic `.vmar` VM bytecode, VBF function records, and constant-pool cache persistence, see [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::marshal`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. For Phase-0 interpreter/JIT `__xxx__` controls (`__vm_*__`, `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`, plus startup weights-update JIT controls `__autograd_jit__` & `__autograd_jit_kernel_table__`) and anti-dunder class rules (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution classes)**: all evaluation, tier-up, JIT compilation and REPL operations are `ASYNC` (they return a `$handle[T]` or complete through `$intr` / `$intr_cycle`) unless labelled `SYNC-GATE`. The only synchronous gates of this engine are: the trap/safepoint top half (ISR acknowledge and the atomic `__pipeline__` slot commit), the page-table/TLB commit that makes JIT code executable (W^X `RW` -> `RX` plus I-cache coherence), the OSR/deoptimization frame commit, the capability/ECC trap, and constant-time zeroization of freed secret-bearing frames. Every gate is a bounded O(1)-class commit under the Non-Blocking Contract of Section 18.8; Section 18.7, Section 18.9 (stage table) and Section 24.3 tabulate them.
- **NOTE (error codes)**: engine failures are values of `InterpError` (`@error_band("E9460..E9499")`, Section 24.1). `$vmem`/`__vetragot__`/ECC faults keep their registry codes `E8301`-`E8317`.
- **NOTE (directive family and evaluation spellings)**: the interpreter directive blocks (`$interp`, `$jit`, `$osr`, `$code_cache`, `$cache_sync`) and the runtime forms `$inptreval("<source>" ...)` / `$inptrexec('''...''')` / `$probe { ... }` are **defined by this document**. Owner decision (2026-11-13): the old keyword `$eval` is retired; compile-time evaluation is `$cmplreval <const-expr>` (`docs/conventions/containers-and-constants.md` Section 1.5), run-time interpreter evaluation is `$inptreval(...)`, and the live-probe block is `$probe { ... }`. The three are distinct keywords, so no whitespace rule is needed (Section 2.4).

> **Owner decision (2026-11-13)**: `$inptreval(...)` (run-time expression evaluation), `$inptrexec('''...''')` (run-time statement/block executor of the interpreter) and `$probe { ... }` (live-probe block) are final spellings; `$exec` is reserved for the *executor* only (the execution engine and build-rule commands such as `$mk_rule: { $exec: ... }`), never for the interpreter. The interpreter directive family (`$interp`, `$jit`, `$osr`, `$code_cache`, `$cache_sync`) is specified normatively by this document (Sections 2, 23, 24) and remains **PENDING CONVENTION (R2-B5-04)** for `docs/conventions/`.

# 0. VBF-DIRECT TIERED EXECUTION (SUPERSEDES THE AST-WALKING INTERPRETER)

**Decision (default).** The interpreter has no AST and no tree-walking mode. The path is `source -> streaming front end -> VBF -> compiler JIT -> executor`, exactly the pipeline in [`compilation-engine.md`](compilation-engine.md) section 0.1; this engine owns the execution side and **the whole process is async** (compile, verify, tier-up, load, run, debug events are tasks scheduled by function hash on the `$async` runtime). Module names (platform/vvm/interpreter): `vbf_exec` (tier zero VBF interpreter), `jit_baseline` (tier one), `jit_opt` (tier two), `executor` (loader, code cache, task model). Wherever older chapters say "AST interpreter" or "bytecode walk" read "`vbf_exec` over VBF records"; top-level statements and `vetra eval` lines are lowered by the streaming front end into a one-shot VBF function, run, and freed (HolyC style).

## 0.1 Tiers

| Tier | Module | Input | Entry condition | Notes |
| :--- | :--- | :--- | :--- | :--- |
| zero | `vbf_exec` | verified VBF function record, decoded in place (no copy) | first call, or `--jit-tier=zero` | threaded dispatch over VBF instructions; counters in a side table per function hash |
| one | `jit_baseline` | VBF record | invocation count at or above the existing `--tierup` threshold (default unchanged) | one linear pass, template per VBF instruction, direct into executable memory; runs on a background task; compile-time target microseconds per function |
| two | `jit_opt` | VBF record plus callee records by hash | hot loop/call counters at the existing second threshold (unchanged) | SSA built from VBF, inlining, loop opts, register allocation; background task with its own arena; result is installed atomically |

`--jit` (enable tiers one and two), `--tierup` (thresholds) and the other launcher flags keep their meaning and defaults; they now act on VBF. New flag `--jit-tier={zero,one,two,auto}` [`auto`] caps/forces the tier; `--async-compile` [`on`] allows background tier-up and compile-on-demand; `--compile-threads` [cores minus one].

## 0.2 OSR and deoptimization

- **OSR**: backedge counters in `vbf_exec` and `jit_baseline`; on threshold the loop header is a VBF **anchor** (see DCVBF); `jit_opt` compiles an OSR entry whose live-in set is the anchor's variable table; the running frame is converted in place at the next backedge. Frame conversion is a task on the executing thread at a safepoint.
- **Deopt**: optimized code carries, per guard and call site, a DCVBF **deopt map** (VBF anchor id plus value locations). On guard failure (type speculation, inline cache miss, debugger breakpoint, invalidated callee) the frame is rebuilt as a `vbf_exec` frame at the anchor and execution continues in tier zero; the function's tier counters are reset with exponential backoff [first retry after `2x` threshold].
- Inlined frames are reconstructed from the inline table during deopt and during stack walks.

## 0.3 Async model

Compile and tier-up requests are jobs keyed by function hash, deduplicated; the interpreter never waits for tier one/two (it keeps running the lower tier and the new code is picked up at the next call through the patched entry). Compile-on-demand for a not-yet-lowered callee suspends only the calling task (`await`), not the thread. User `$async` functions run as state machines (`poll` protocol) on the same scheduler. `--async-compile=off` is deterministic single-task mode.

## 0.4 Decisions

| Decision | Default | Status |
| :--- | :--- | :--- |
| No AST-walking interpreter; tier zero executes VBF | yes | decided |
| Tier-up thresholds | unchanged from current `--tierup` defaults | decided |
| Tier-two compile on separate thread | yes | decided |
| Deopt target is tier zero | yes | decided |
| Profile persistence across runs (warm start from cached code) | on, content-addressed cache | decided |
| Type-feedback inline caches in tier zero | on | PENDING measure of dispatch cost |


## Table of Contents

- [0. VBF-DIRECT TIERED EXECUTION (SUPERSEDES THE AST-WALKING INTERPRETER)](#0-vbf-direct-tiered-execution-supersedes-the-ast-walking-interpreter)
- [1. ARCHITECTURAL OVERVIEW & SINGLE-STEP COMPILATION-EXECUTION PIPELINE](#1-architectural-overview--single-step-compilation-execution-pipeline)
- [2. INTERACTIVE REPL & SINGLE-STEP DYNAMIC EVALUATORS ($inptreval, $inptrexec)](#2-interactive-repl--single-step-dynamic-evaluators-inptreval-inptrexec)
- [3. BYTECODE VIRTUAL MACHINE & INSTRUCTION SET ARCHITECTURE (ISA)](#3-bytecode-virtual-machine--instruction-set-architecture-isa)
- [4. JUST-IN-TIME (JIT) COMPILER ENGINE & TIERED COMPILATION](#4-just-in-time-jit-compiler-engine--tiered-compilation)
- [5. ON-STACK REPLACEMENT (OSR) & DEOPTIMIZATION ($osr, $deopt)](#5-on-stack-replacement-osr--deoptimization-osr-deopt)
- [6. EXECUTABLE MEMORY MANAGEMENT & CODE CACHE (W^X SECURITY & CACHE COHERENCE)](#6-executable-memory-management--code-cache-wx-security--cache-coherence)
- [7. INTERPRETING & JIT-COMPILING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)](#7-interpreting--jit-compiling-the-4-concurrency-models-sise-sime-mise-mime)
- [8. TRAFFIC CONTROLLER INTEGRATION IN THE JIT RUNTIME ($tc)](#8-traffic-controller-integration-in-the-jit-runtime-tc)
- [9. STATE MACHINE MODEL INTERPRETATION & JIT COMPILATION ($stmac)](#9-state-machine-model-interpretation--jit-compilation-stmac)
- [10. STREAMING PIPELINE SINGLE-STEP EXECUTION ($pl)](#10-streaming-pipeline-single-step-execution-pl)
- [11. POLYGLOT FOREIGN JIT EXECUTION ($translate: true)](#11-polyglot-foreign-jit-execution-translate-true)
- [12. CISC (x86-64) VS. RISC (ARM64) VS. GPU JIT & INTERPRETER MATRIX](#12-cisc-x86-64-vs-risc-arm64-vs-gpu-jit--interpreter-matrix)
- [13. METACIRCULAR SEED INTERPRETATION & CROSS-PLATFORM BOOTSTRAPPING](#13-metacircular-seed-interpretation--cross-platform-bootstrapping)
- [14. INTERPRETED & JIT EXECUTION OF MULTI-SCALE ROUTINES & PIPELINED WORKERS](#14-interpreted--jit-execution-of-multi-scale-routines--pipelined-workers)
- [15. WEIGHTS-UPDATE STARTUP JIT PRE-COMPILATION (`__autograd_jit__` & `__autograd_jit_kernel_table__`)](#15-weights-update-startup-jit-pre-compilation-__autograd_jit__--__autograd_jit_kernel_table__)
- [16. OPTIONAL SEMICOLONS, DIRECTIVES & DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) INTERPRETER EXECUTION](#16-optional-semicolons-directives--dual-pseudo-parallel-concurrent-delta-offset-interpreter-execution)
- [17. INTERPRETER / JIT `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__` & ELASTIC `CPU↔GPU` / `STORAGE` RELOCATION](#17-interpreter--jit-__stackpointer__-__addr_trans_table__-__addr_ref_table__--elastic-cpugpu--storage-relocation)
- [18. HYPER-ASYNC BYTECODE VM, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & DEOPT FALLBACK](#18-hyper-async-bytecode-vm-minimal-internalbackend-sync-gates-ring-0-__pipeline__--deopt-fallback)
- [19. BYTECODE ISA SPECIFICATION (TIER 1)](#19-bytecode-isa-specification-tier-1)
- [20. BYTECODE VERIFIER, LOADING & `.vmar` CONTAINER](#20-bytecode-verifier-loading--vmar-container)
- [21. INLINE CACHES, TYPE FEEDBACK & QUICKENING](#21-inline-caches-type-feedback--quickening)
- [22. JIT COMPILATION PIPELINE IN DETAIL](#22-jit-compilation-pipeline-in-detail)
- [23. REPL, DYNAMIC EVALUATION SEMANTICS & SANDBOX](#23-repl-dynamic-evaluation-semantics--sandbox)
- [24. INTERPRETER/JIT API REFERENCE & `InterpError`](#24-interpreterjit-api-reference--interperror)
- [25. SECURITY HARDENING, DEBUGGER & `$vmem` INTERACTION](#25-security-hardening-debugger--vmem-interaction)
- [26. REFERENCE SUPPLEMENT: VM CONTRACTS, TIERING GUARANTEES & CROSS-LANGUAGE PARITY](#26-reference-supplement-vm-contracts-tiering-guarantees--cross-language-parity)

---

## 0.5 Dispatch table, compiled entries and the JIT hand-off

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

Interpreter side of the flow: the machine keeps a function dispatch table with one entry slot per function (interpreter stub or compiled entry) and a version counter, counts calls and back edges per function, publishes a function to the compile queue when its call count reaches the threshold, drains the queue at safepoints (`SAFEPOINT`, `OSR_ENTRY`: the cooperative compile thread), calls a compiled entry instead of pushing a frame when the slot has one, switches to the compiled loop at an `OSR_ENTRY` once the back edge count crosses the second threshold, and lands deoptimizations (`DEOPT`, guard failure, debugger) by returning the slot to the stub. Implemented in `vetra/platform/vvm/interpreter/jit_slots.vtra` (simulated compiled entries, same operation records as the JIT) and `vetra/platform/vvm/jit` (machine code, optimizing tier, deopt, OSR variants). Options: `--jit on|off`, `--tierup T1:T2`, `--async-compile`, `--jit-tier`, `--osr`, `--jit-stats`; off by default in `vmtool`.

# 1. ARCHITECTURAL OVERVIEW & SINGLE-STEP COMPILATION-EXECUTION PIPELINE

## 1.1 Engine Core Philosophy & Subsystem Responsibilities
The **Code Interpreter & Just-In-Time (JIT) Engine** is the native interactive execution subsystem that provides single-step **Source Compilation $\rightarrow$ Machine Execution** with zero intermediate disk artifacts. It enables immediate interactive evaluation, high-throughput scripting, dynamic code evaluation, and seamless escalation to bare-metal native execution via multi-tiered runtime compilation across x86-64 CISC, ARM64 RISC, GPUs, and virtualized vCPU/vGPU environments.

Its core responsibilities include:
1. **Single-Step In-Memory Compilation & Execution**: Ingesting raw source code strings (one declaration or expression at a time, streamed into VBF function records), performing instant semantic checking, lowering to executable memory blocks (`mmap` / `VirtualAlloc`), and executing directly via hardware function pointers in a single uninterrupted operation.
2. **Multi-Tiered Execution Orchestration**: Dynamically promoting code across 4 distinct execution tiers based on runtime execution heat:
   - **Tier 0 (VBF Interpreter, `vbf_exec`)**: Zero-startup latency ($0\text{ ms}$ compilation time) for interactive REPL commands, configuration evaluation, and one-off scripts.
   - **Tier 1 (Bytecode Virtual Machine)**: Register-based bytecode engine providing 5-10x faster execution than the unoptimized tier-zero evaluation with near-zero compilation cost (full ISA in Section 19).
   - **Tier 2 (Baseline JIT Compiler)**: Copy-and-Patch / Template JIT emitting native machine code directly from bytecode without intermediate optimization passes.
   - **Tier 3 (Optimizing JIT Compiler)**: Sea-of-Nodes SSA IR optimizer performing aggressive inlining, loop vectorization (AVX-512 / SVE2), escape analysis, and profile-guided optimization (PGO).
3. **On-Stack Replacement (OSR)**: Seamlessly migrating actively executing loops from Tier 1 interpreted bytecode into Tier 2/3 compiled machine code mid-loop without resetting variable state.
4. **Speculative Deoptimization ($deopt)**: Safeguarding optimized code with deoptimization bailout guards that reconstruct interpreter stack frames whenever runtime type assumptions are invalidated.
5. **Executable Code Cache Management**: Managing memory pools adhering to the W^X (Write XOR Execute) security protocol and enforcing architectural Instruction Cache (I-Cache) coherence.
6. **Unified Subsystem Interfacing**: Executing all 4 native concurrency models (`SISE`, `SIME`, `MISE`, `MIME`), the Traffic Controller (`$tc`), state machines (`$stmac`), streaming pipelines (`$pl`), and foreign polyglot modules (`$translate: true`) directly in the interpreter/JIT runtime.

```mermaid
graph TD
    A[Source String / Declaration Stream] --> B{Execution Heat Profile}
    B -->|Heat = 0: Single-Step / REPL| C[Tier 0: VBF Interpreter]
    B -->|Heat > 10: Loop / Frequent Call| D[Tier 1: Bytecode Virtual Machine]
    D -->|Heat > 1000: Hot Function| E[Tier 2: Baseline Template JIT]
    E -->|Heat > 10000: Ultra-Hot Loop| F[Tier 3: Optimizing Sea-of-Nodes JIT]
    D -.->|On-Stack Replacement OSR| E
    E -.->|On-Stack Replacement OSR| F
    F -.->|Speculative Bailout: $deopt| D
    C & D & E & F --> G[Direct Hardware Execution: CPU / GPU]
```

---

# 2. INTERACTIVE REPL & SINGLE-STEP DYNAMIC EVALUATORS ($inptreval, $inptrexec)

The engine provides an interactive Read-Eval-Print-Loop (REPL) and programmatic dynamic evaluation primitives that compile and execute code on a single step.

## 2.1 Single-Step Expression Evaluator ($inptreval)
- `$inptreval` parses an expression, lowers it directly in memory, executes it, and returns the strongly typed result value:

```vetra
# Single-step expression evaluation
int64 result = $inptreval("40 + 2");

# Dynamic evaluation within existing lexical scope
float64 norm = $inptreval("sqrt(x * x + y * y)", context: {x: 3.0, y: 4.0});
```

## 2.2 Dynamic Statement & Block Executor ($inptrexec)
- `$inptrexec` evaluates arbitrary code blocks, updates runtime state, registers new structs or functions, and executes side effects:

```vetra
$inptrexec('''
    $struct: $runtime_metric {
        $id: int32;
        $val: float64;
    }

    $runtime_metric m = {$id: 101, $val: 99.4};
    log("Allocated dynamic metric: ", m.$val);
''');
```

## 2.3 Interactive REPL Session Controller ($interp)
- Manages an interactive shell session, maintaining persistent symbol tables, incremental type inference, and command history:

```vetra
$interp: ($name <- "interactive_session"){
    $mode: tiered;                   # Options: ast_only, bytecode_only, baseline_jit, tiered
    $default_tier: 0;
    $jit_threshold: 100;             # session override: promote after 100 evaluations (global default is `__vm_tierup__` $t1_to_t2 = 1000)
    $sandbox: {
        $max_memory_mb: 512;
        $timeout_ms: 1000;
        $allow_io: true;
    };
}
```


**See also**: colourising REPL input, prompts and tracebacks (per-keystroke lexical highlighting with restartable line state, bracket matching, `NO_COLOR` and terminal-depth rules) is specified in [`../std/core/std-syntax-highlighting-library.md`](../std/core/std-syntax-highlighting-library.md) Section 11.1; the session symbol table of this section is its optional semantic layer.

## 2.4 `$inptreval` / `$inptrexec` / `$probe` Semantics and Distinction from Compile-Time `$cmplreval`

| Property | Runtime `$inptreval("...")` / `$inptrexec('''...''')` (this document) | Compile-time `$cmplreval <const-expr>` (`containers-and-constants.md` Section 1.5) |
| :--- | :--- | :--- |
| Spelling | `$inptreval(` followed by a `str`-typed argument list | `$cmplreval` followed by a constant expression, e.g. `$cmplreval pow2_ceil(1000)` (distinct keyword; no whitespace rule) |
| When it runs | at program run time, in a `Session` | during compilation, in the constant evaluator (step budget `1_000_000`) |
| Operand | any `str`, parsed and checked then | a `$comptime $fn` call or constant expression, checked at compile time |
| Result | `Result[Value, InterpError]` (or a typed destination with implicit `?`, Section 23.1) | the constant value itself (a compile error `ERR_CONST_STEP_LIMIT` on failure) |
| Side effects | allowed (`$inptrexec`), subject to the sandbox | none (pure) |
| Allowed in `$comptime $fn` | no | yes |

`$inptrexec` has no compile-time counterpart. `$inptreval`'s optional named arguments are `context:` (a `$dict[str, Value]` literal of bindings visible to the expression) and `tier:` (`0`..`3`, pin the tier for this evaluation).

---

# 3. BYTECODE VIRTUAL MACHINE & INSTRUCTION SET ARCHITECTURE (ISA)

## 3.1 Register-Based Bytecode Architecture (Tier 1)
- The Tier 1 Bytecode VM employs a **register-based** virtual instruction set architecture rather than a stack-based design.
- **Virtual Registers**: Each function activation frame allocates a set of virtual registers (`v0`–`v255`), significantly reducing the push/pop memory traffic typical of stack VMs.
- **Instruction Format**: 32-bit fixed-width bytecode words:
  - `[31:24]` Opcode (8 bits)
  - `[23:16]` Destination Register `vDest` (8 bits)
  - `[15:8]`  Source Register 1 `vSrc1` (8 bits)
  - `[7:0]`   Source Register 2 / Immediate `vSrc2` (8 bits)

## 3.2 Bytecode Instruction Set Sample

| Opcode | Mnemonic | Operation | Description |
| :--- | :--- | :--- | :--- |
| `0x01` | `LOAD_IMM` | $vDest \leftarrow Imm$ | Loads immediate constant into virtual register |
| `0x02` | `LOAD_MEM` | $vDest \leftarrow [vSrc1 + off]$ | Loads value from memory address |
| `0x03` | `STORE_MEM` | $[vDest + off] \leftarrow vSrc1$ | Stores value to memory address |
| `0x10` | `ADD_I64` | $vDest \leftarrow vSrc1 + vSrc2$ | 64-bit integer addition |
| `0x11` | `MUL_F64` | $vDest \leftarrow vSrc1 \times vSrc2$ | 64-bit floating point multiplication |
| `0x20` | `JMP_COND` | if ($vSrc1$) $PC \leftarrow Target$ | Conditional branch on predicate register |
| `0x30` | `CALL_DIRECT` | Call $TargetFn$ | Invokes function with argument register window |
| `0x40` | `STMAC_SWAP` | $vDest \leftarrow \&TargetState$ | Atomic state struct pointer update |
| `0x50` | `TC_ROUTE` | Route packet through $vSrc1$ | Injects packet into Traffic Controller queue |
| `0x60` | `PIPE_PUSH` | Push payload to stage pipe | Advances pipeline stage via `\|>` |

## 3.3 Direct Threaded Code Dispatch (Computed Goto)
- The bytecode interpreter loop uses direct threaded dispatch (`computed goto`) to eliminate the overhead of `switch-case` bounds-checking and branch misprediction:

Computed goto is **not** a user-level Vetra construct (see [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) Section 15.6: "computed goto in user code: not provided; the interpreter engine uses it internally"). It is a *backend lowering* of the dispatch loop below: the compiler emits one copy of the `fetch; decode; indirect-jump` tail at the end of every handler, so each handler has its own indirect branch and the CPU's branch predictor learns per-handler successor patterns (typically 5-15% fewer mispredictions than a single shared `switch` jump).

The user-visible semantics of the dispatch loop are exactly those of this ordinary Vetra `switch`:

```vetra
# Reference semantics of Tier-1 dispatch (the backend lowers this to direct-threaded code).
$fn:"vm_run"(&mut VmFrame f, &VmCode code) -> Result[Value, InterpError] {
    $var: usize pc <- f.pc;
    while (true) {
        $var: u32 w <- code.words[pc];
        pc += 1;
        switch (w >> 24) {                       # opcode in bits [31:24]
            case 0x01: { f.reg[(w >> 16) & 0xFF] <- imm16(w); }                         # LOAD_IMM
            case 0x10: { f.reg[(w >> 16) & 0xFF] <- f.reg[(w >> 8) & 0xFF].i64 + f.reg[w & 0xFF].i64; }   # ADD_I64 (wrapping; checked form is ADD_I64_CHK)
            case 0x20: { if (f.reg[(w >> 8) & 0xFF].truthy()) { pc <- jump_target(w, pc); } }             # JMP_COND
            case 0xB0: { poll_safepoint(f, pc)?; }                                       # SAFEPOINT
            else:      { $ret Result::Err(InterpError::ERR_INTERP_TRAP); }               # unknown opcode (verifier makes this unreachable)
        }
    }
}
```

| Dispatch technique | Cost per simple op | Used by |
| :--- | :--- | :--- |
| Central `switch` + bounds check | ~8-12 cycles (shared branch mispredicts) | portable fallback (`__vm_icache__` unset, bootstrap seeds without computed goto) |
| Direct-threaded (replicated indirect jump) | ~3-5 cycles | Tier 1 default on x86-64/AArch64 |
| Tail-call threaded (musttail handlers, `[[clang::musttail]]`-class) | ~3-4 cycles, no register spills across handlers | Tier 1 when the backend guarantees guaranteed tail calls |
| Superinstructions (fused `CMP_LT_I64+JMP_COND`, `LOAD_MEM+ADD_I64`) | ~1 dispatch per 2-3 ops | selected by profile at Tier-1 quickening (Section 21.4) |


---

# 4. JUST-IN-TIME (JIT) COMPILER ENGINE & TIERED COMPILATION

The JIT compiler dynamically compiles hot code paths into machine code in executable memory.

## 4.1 Dynamic Execution Profiling & Hot-Path Counters
- Every function and loop header maintains execution invocation counters:
  - `InvocationCounter`: Incremented on function entry.
  - `BackEdgeCounter`: Incremented on every loop iteration.
  - $\text{ExecutionHeat} = \text{InvocationCounter} + (\text{BackEdgeCounter} \times 8)$
- When $\text{ExecutionHeat}$ crosses threshold limits, compilation is requested **asynchronously**: the executing routine never waits for the compiler (Section 22.1); the new entry point is swapped atomically when ready. The thresholds are the `__vm_tierup__` keys `$t1_to_t2` (default `1000`) and `$t2_to_t3_osr` (default `10000`); the Tier 0 -> Tier 1 promotion (`heat > 10`) is a fixed engine constant.

## 4.2 Baseline JIT (Tier 2 - Copy-and-Patch / Stencil JIT)
- **Compilation Latency**: $<0.1\text{ ms}$ per function.
- **Mechanism**: The baseline compiler uses pre-compiled native machine code templates ("stencils") for each bytecode opcode. It concatenates the stencils in memory and patches the virtual register offsets and immediate values directly into the binary stream.
- **Zero IR Overhead**: Emits valid x86-64 or ARM64 machine code directly from bytecode without an intermediate tree or SSA representation (input is the VBF function record).

## 4.3 Optimizing JIT (Tier 3 - Sea-of-Nodes SSA Compiler)
- **Compilation Latency**: 1–10 ms per function (background compilation).
- **Optimization Passes**:
  1. **Type Feedback Specialization**: Replaces polymorphic call sites with direct speculative inlined calls based on observed runtime types.
  2. **Escape Analysis & Scalar Replacement**: Identifies temporary structs that do not escape function scope and allocates their fields directly into hardware CPU registers, eliminating heap allocations.
  3. **Auto-Vectorization**: Analyzes loops and converts scalar arithmetic into 256-bit AVX2, 512-bit AVX-512, or ARM64 SVE2 vector instructions.
  4. **Dead Code Elimination & Loop Invariant Code Motion (LICM)**: Hoists invariant calculations outside loops.

```vetra
$jit: ($name <- "jit_compiler_core"){
    $tier2_threshold: 1000;          # compiles to baseline native code
    $tier3_threshold: 10000;         # triggers optimizing SSA JIT
    $opt_level: aggressive;
    $vectorize: true;
    $inlining_depth: 4;
}
```

---

# 5. ON-STACK REPLACEMENT (OSR) & DEOPTIMIZATION ($osr, $deopt)

## 5.1 On-Stack Replacement (OSR)
- **The Problem**: A long-running loop (e.g. 10,000,000 iterations) might start in the Tier 1 Bytecode VM. Without OSR, the program would be forced to wait until the function finishes before the newly compiled JIT code could be executed.
- **The OSR Solution**:
  1. The VM detects that the loop back-edge counter has exceeded the JIT threshold while the loop is actively executing.
  2. The JIT compiler compiles the loop into a specialized OSR native code block with an entry point mapped to the current loop header.
  3. The runtime inspects the active bytecode virtual registers (`v0`–`vN`), writes their values into the corresponding CPU machine registers (e.g., `RAX`, `RBX`, `X0`, `X1`), updates the instruction pointer to point to the compiled native loop, and resumes execution seamlessly mid-loop.

```vetra
$osr: ($target_loop <- "matrix_multiply_inner"){
    $trigger_iterations: 5000;
    $action: swap_stack_to_native;
}
```

## 5.2 Speculative Deoptimization ($deopt)
- **Bailout Guards**: Optimizing JIT compilers make speculative assumptions (e.g., "variable `x` is always a 64-bit integer"). If an assumption is violated at runtime (e.g., `x` receives a float or custom struct), the native code cannot safely continue.
- **Deoptimization Protocol**:
  1. A native guard instruction (`CMP` + `JNE deopt_trampoline`) detects the type violation.
  2. Control branches to a JIT deoptimization trampoline.
  3. The trampoline reads the CPU machine registers and memory locations, reconstructs the Bytecode VM virtual registers and frame stack, and resumes execution inside the Tier 1 interpreter exactly at the failing instruction.

Emitted guard shape (machine-level; the instruction sequences below are *emitted bytes*, not Vetra source):

| Arch | Guard sequence | Deopt exit |
| :--- | :--- | :--- |
| x86-64 | `cmp dword [rdi + type_tag_offset], TYPE_INT64` ; `jne <deopt_stub_k>` (macro-fused `cmp+jcc`, 1 uop) | out-of-line stub `k` pushes the deopt-id and jumps to the shared trampoline |
| AArch64 | `ldr w16, [x0, #type_tag_offset]` ; `cmp w16, #TYPE_INT64` ; `b.ne <deopt_stub_k>` | stub `k`: `movz w17, #k` ; `b deopt_trampoline` |
| GPU (PTX/SASS) | predicated `@!p bra` to a kernel-wide `trap` that sets a deopt flag in global memory, read by the host after kernel completion | host-side re-launch in the interpreter-managed fallback kernel |

Stubs live in a cold section of the code region (separate page) so the hot path stays dense; the stub table is indexed by deopt-id and maps to the scope descriptors of Section 22.5.

---

# 6. EXECUTABLE MEMORY MANAGEMENT & CODE CACHE (W^X SECURITY & CACHE COHERENCE)

The JIT engine allocates, secures, and maintains executable machine code in memory.

## 6.1 Executable Memory Allocation & W^X Security
- **Platform Allocations**:
  - Windows: `VirtualAlloc` requesting `MEM_COMMIT | MEM_RESERVE`.
  - POSIX (Linux/macOS): `mmap` with `MAP_ANONYMOUS | MAP_PRIVATE`.
- **W^X Policy (Write XOR Execute)**:
  - Memory pages are **NEVER** simultaneously writable and executable.
  - When the JIT compiler emits machine code, the page is mapped as `RW` (Read-Write).
  - Once code generation and relocation patching are complete, permissions are toggled to `RX` (Read-Execute) via `VirtualProtect` or `mprotect`.
  - On Apple Silicon (ARM64 macOS), the engine utilizes `pthread_jit_write_protect_np()` to toggle thread-local JIT write permissions with minimal overhead.

```vetra
$code_cache: ($name <- "jit_executable_pool"){
    $size_mb: 128;
    $wx_enforcement: strict;         # memory is strictly W^X
    $page_protection: toggle_rw_rx;
}
```

## 6.2 Hardware Instruction Cache (I-Cache) Coherence
When machine code is written by the CPU, it resides in the Data Cache (D-Cache). Before the CPU can execute these instructions, the Instruction Cache (I-Cache) must be synchronized with the modified D-Cache.
- **x86-64 CISC Architecture**:
  - Hardware enforces cache snooping coherence between D-cache and I-cache. The CPU automatically detects code writes; explicit software flushing is not required.
- **ARM64 RISC Architecture**:
  - Harvard architecture with independent D-Cache and I-Cache requiring explicit software synchronization:
    1. Clean D-Cache to Point of Unification: `DC CVAU, Xt`
    2. Invalidate I-Cache to Point of Unification: `IC IVAU, Xt`
    3. Memory Barrier: `DSB ISH` (Data Synchronization Barrier)
    4. Instruction Barrier: `ISB` (Instruction Synchronization Barrier)

```vetra
# Architectural cache sync operation (engine-internal SYNC-GATE; shown for the declaration form only).
$cache_sync: (addr: 0x7FFF00400000, size: 4096){
    $dcache_clean_to_pou();          # DC CVAU per line on ARM64; no-op on x86-64
    $icache_invalidate_to_pou();     # IC IVAU per line on ARM64; no-op on x86-64
    $instruction_sync_barrier();     # DSB ISH + ISB on ARM64; serializing instruction before first execute on x86-64
}
```

The three primitives are the only operations that exist inside `$cache_sync`; they are intrinsics of the engine backend (see [`../vetra/`](../vetra/) architecture documents for the exact instruction encodings) and are **not** callable from user code.

---

# 7. INTERPRETING & JIT-COMPILING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)

The interpreter/JIT provides full support for all 4 execution models across all tiers:

## 7.1 SISE in the JIT/Interpreter (Single Instruction Single Execution)
- **Tier 0/1**: Evaluates instructions sequentially on an isolated hardware thread.
- **Tier 2/3 JIT**: Compiles the loop directly to bare-metal instructions with zero OS preemption and zero JIT pause stutter, guaranteeing cycle-accurate deterministic timing.

```vetra
$bulk: ($name <- "interp_sise_loop"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"realtime_step"(tick){
        $ret sample_sensor_raw(tick);
    };
}
```

## 7.2 SIME in the JIT/Interpreter (Single Instruction Multiple Execution)
- **Tier 0/1**: Emulates vector operations using loop-iterated virtual registers.
- **Tier 2/3 JIT**: Emits native vector instructions:
  - x86-64: Emits AVX2 (256-bit) and AVX-512 (512-bit) instructions (`VADDPS`, `VMULPS`).
  - ARM64: Emits SVE2 / NEON instructions (`FADD`, `FMUL`).
  - GPU: JIT-compiles inline PTX (NVIDIA) or HSAIL/AMDGPU machine code directly to GPU compute streams.

```vetra
$bulk: ($name <- "interp_sime_kernel"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 1024; $threads: 2048;};

    $kernel: $fn:"vector_scale"(Arr[float32:2048] data, float32 scale_factor){
        $ret data * scale_factor;     # compiled directly to GPU warp instructions
    }
}
```

## 7.3 MISE in the JIT/Interpreter (Multiple Instruction Single Execution)
- **Tier 0/1**: Executes all 3 instruction streams sequentially in bytecode, verifies consensus, and triggers `$vote`.
- **Tier 2/3 JIT**: Compiles the 3 streams into parallel CPU hardware execution pipes, utilizing hardware atomic comparison registers for majority voting and trapping `intr(0xFA)` upon disparity.

```vetra
$bulk: ($name <- "interp_mise_arbiter"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};
    $target: &actuator_output;

    $stream: 1 <- $fn:"calc_a"(input){ $ret input * 1.02; };
    $stream: 2 <- $fn:"calc_b"(input){ $ret input + (input * 0.02); };
    $stream: 3 <- $fn:"calc_c"(input){ $ret input * alpha_const; };

    $vote: (mode: majority_exact, tolerance: 0.005){
        if ($consensus){
            $target <- $consensus_value;
        } else {
            intr(0xFA);
        }
    }
}
```

## 7.4 MIME in the JIT/Interpreter (Multiple Instruction Multiple Execution)
- **Tier 0/1**: Schedules handles asynchronously across an interpreted green-thread pool.
- **Tier 2/3 JIT**: Compiles handles into native OS worker threads pinned to physical cores with lock-free ring-buffer channels.

```vetra
$bulk: ($name <- "interp_mime_grid"; $model <- MIME){
    $pu: {$type: "cpu"; $cores: 4; $handles: ["h_in", "h_out"];};

    $handle: "h_in" <- $async $fn:"recv"(){
        data = socket.recv();
        ack "h_in";
    };

    $handle: "h_out" <- $async $fn:"send"(){
        storage.write(data);
        ack "h_out";
    };
}
```

---

# 8. TRAFFIC CONTROLLER INTEGRATION IN THE JIT RUNTIME ($tc)

## 8.1 Dynamic Priority Ingestion ($p0, $p1, $p2)
- In the interpreter, `$tc` maintains dynamic priority queues:
  - `$p0`: Immediate dispatch.
  - `$p1`: Standard round-robin dispatch.
  - `$p2`: Background idle-cycle dispatch.

```vetra
$traffic_controller: ($name <- "interp_tc"){
    $priority_queues: {
        $p0: (weight: 70, preemptive: true);
        $p1: (weight: 20, preemptive: false);
        $p2: (weight: 10, preemptive: false);
    };

    $backpressure: {
        $high_watermark: 0.80;
        $low_watermark: 0.35;
        $action: throttle;
    };
}
```

## 8.2 JIT-Inlined Backpressure Watermark Gates
- The Tier 3 JIT inlines watermark threshold comparisons directly into the compiled ingestion routines:
  - Eliminates dynamic function call overhead during packet ingestion.
  - Generates atomic branch instructions directly jumping to throttle handlers when queue fill exceeds `$high_watermark`.

---

# 9. STATE MACHINE MODEL INTERPRETATION & JIT COMPILATION ($stmac)

## 9.1 The State Struct Invariant in Interpreted and JIT Execution
- **CRITICAL INVARIANT**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **Interpreter Execution**: The interpreter maintains a reference to the active state struct pointer:
  $$\text{ActiveStatePointer} \leftarrow \&\text{TargetStateStruct}$$
- **JIT Compilation**: The JIT compiler lowers state transitions into direct computed jump tables or hardware branch tables, updating the active struct pointer via an atomic memory store.

```vetra
# Definition of individual state structs
$struct: $state_standby {
    $id: 0;
    $name: "STANDBY";
    $energy_mode: "low";
}

$struct: $state_active {
    $id: 1;
    $name: "ACTIVE";
    $energy_mode: "high";
}

$struct: $state_halted {
    $id: 2;
    $name: "HALTED";
    $energy_mode: "off";
}

# State machine binding
$stmac: ($name <- "interp_device_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_standby;

    $transition: ($from <- &$state_standby, $to <- &$state_active, $guard <- (cmd == WAKEUP)){
        $current_state <- &$state_active;
    }

    $transition: ($from <- &$state_active, $to <- &$state_halted, $guard <- (cmd == SHUTDOWN)){
        $current_state <- &$state_halted;
    }
}
```

## 9.2 JIT Compilation of Continuous & Chaotic State Models
- For continuous linear/non-linear systems and chaotic attractors, the Tier 3 JIT compiles numerical integration solvers (Euler / RK4) into vectorized hardware instruction loops, updating continuous variables directly in vector registers:
  $$x_{t+1} = x_t + v_t \cdot \Delta t$$

---

# 10. STREAMING PIPELINE SINGLE-STEP EXECUTION ($pl)

## 10.1 Single-Step Pipe Evaluation (|>)
- The interpreter evaluates pipelines interactively stage-by-stage:

```vetra
$pl: ($name <- "interp_stream_pl"){
    $stage: 1 <- $fn:"ingest"(raw){ $ret parse_json(raw); };
    $stage: 2 <- $fn:"clean"(data){ $ret sanitize_records(data); };
    $stage: 3 <- $fn:"store"(clean_data){ $ret db.insert(clean_data); };
}

# Single-step piped execution
output = raw_payload |> interp_stream_pl;
```

## 10.2 JIT Loop Fusion for Pipeline Stages
- In Tier 3 JIT mode, the compiler merges Stage 1, Stage 2, and Stage 3 into a single fused loop:
  - Eliminates intermediate buffer allocations between stages.
  - Keeps intermediate transformed values directly in CPU registers throughout the entire pipeline stream.

---

# 11. POLYGLOT FOREIGN JIT EXECUTION ($translate: true)

## 11.1 On-the-Fly Dynamic Foreign Snippet Compilation
- In an interactive session or single-step script, foreign language snippets can be evaluated on-the-fly:

```vetra
$import: "matrix_ops.cpp" as $cpp_ops {
    $translate: true;
    $target: "native";
}

# Direct invocation of dynamic compiled C++ kernel
$var: Result[Tensor[f32], InterpError] res <- $cpp_ops.fast_gemm(mat_a, mat_b);
```

## 11.2 Dynamic Python GIL State Handling ($gil: release)
- When executing foreign Python computations, the JIT engine automatically emits `PyEval_SaveThread()` before calling foreign kernels and restores the GIL with `PyEval_RestoreThread()` upon return, allowing seamless multi-threaded execution across interpreter handles.

## 11.3 Zero-Copy DLPack Tensor Sharing
- Native arrays (`Arr[dtype:shape]`) directly wrap foreign tensor pointers (`<&->`) with zero memory copies, allowing instantaneous interaction between interpreted scripts and PyTorch / TensorFlow tensors.

## 11.4 Execution Class, Errors and Trust of Foreign Snippets

| Step | Execution class | Failure (`InterpError`, band E9460..E9499) |
| :--- | :--- | :--- |
| Snippet hash lookup in `.cache/$translate/` | COMPUTE | cache integrity failure -> recompile (`ERR_TRN_CACHE_INTEGRITY` of [`translational-engine.md`](translational-engine.md)) |
| Foreign compile (clang / rustc / nvcc / python3 child) | ASYNC (`$handle`, child process completes through `$intr`) | `ERR_INTERP_FOREIGN_SNIPPET` (wraps the `TranslateError` payload) |
| Code-cache publication of the stub | COMPUTE; W^X flip + i-cache sync is the SYNC-GATE class of Section 12 | `ERR_INTERP_WX_VIOLATION`, `ERR_INTERP_ICACHE_SYNC_FAILED` |
| Call into foreign code | COMPUTE on the caller's lane; Python callee is bracketed by `$gil: scoped_release` | foreign failure -> `ERR_INTERP_TRAP` with `ForeignError` payload |

A session created with `SessionConfig.allow_foreign = false` rejects every `$translate: true` import with `ERR_INTERP_SANDBOX_VIOLATION` (payload `"foreign"`). Snippets inherit the session capability set; they never gain file or network access the session lacks.

```vetra
$test: "foreign_snippet_blocked_in_sandbox" {
    $var: Session s <- Session::new(SessionConfig { allow_foreign: false, ..SessionConfig::default() });
    $var: Result[Value, InterpError] r <- ($await s.eval_async("$import: \"matrix_ops.cpp\" as $cpp_ops { $translate: true; }"));
    assert_eq(r.err().unwrap(), InterpError::ERR_INTERP_SANDBOX_VIOLATION);
}
```

> **PENDING CONVENTION (R2-AFIX-03)**: `SessionConfig.allow_foreign` and the `..default()` struct-update spelling are proposed; `SessionConfig` of Section 24.2 currently lists sandbox capabilities only.

Upstream parity: GraalVM Truffle polyglot (`Context.eval("python", src)`, `allowAllAccess(false)` is the analogue of `allow_foreign = false`), JNI/Panama FFM downcalls, CPython `ctypes`/`cffi` inline compilation, Julia `ccall` + `PyCall`, and V8 WebAssembly instantiation (module compile is async, instantiation is sandboxed).

---

# 12. CISC (x86-64) VS. RISC (ARM64) VS. GPU JIT & INTERPRETER MATRIX

| Feature | x86-64 CISC Architecture | ARM64 RISC Architecture | GPU Accelerator JIT Runtime |
| :--- | :--- | :--- | :--- |
| **Instruction Encoding** | Variable-length (1–15 bytes) | Fixed-width (32-bit / 4 bytes) | Variable PTX / SASS Encoding |
| **I-Cache Coherence** | Hardware snooping (Automatic) | Software cache flush (`ISB` + `DC/IC`) | Driver cache invalidation / flush |
| **Calling Convention** | System V AMD64 (`RDI`, `RSI`, `RDX`, `RCX`, `R8`, `R9`) / Windows x64 | AAPCS64 (`X0`–`X7`) | CUDA ABI / Uniform Parameter Regs |
| **W^X Memory Toggling** | `VirtualProtect` / `mprotect` (`RX` $\leftrightarrow$ `RW`) | `pthread_jit_write_protect_np` | Unified memory protection via driver |
| **Trampoline Jump** | `JMP [rel32]` / `MOV RAX, imm64; JMP RAX` | `B <imm26>` / `LDR X16, =addr; BR X16` | Dynamic function pointer call |
| **OSR State Restoration** | Restores RAX–R15, RSP, RBP, RFLAGS | Restores X0–X30, SP, PC, NZCV | Restores Thread Register File |
| **Vector Code Emission** | AVX2 (256-bit) / AVX-512 (512-bit) | NEON (128-bit) / SVE2 (Scalable) | SIMT 32-thread Warp Instructions |
| **Atomic State Swap** | `XCHG rax, [rdi]` / `LOCK CMPXCHG` | `SWP x0, x1, [x2]` / `STLR` | `atom.exch` / `atom.cas` |
| **Deopt Bailout Cost** | Low (~150 CPU cycles) | Low (~120 CPU cycles) | High (Host-Device Context Sync) |

---

# 13. METACIRCULAR SEED INTERPRETATION & CROSS-PLATFORM BOOTSTRAPPING

## 13.1 The Interpreter as Universal Stage 0 Seed Engine
When porting Vetra to a brand new hardware architecture (e.g. RISC-V, WebAssembly, bare-metal microcontroller, or novel accelerator) where no native compiler binary exists, the **Interpreter & JIT Engine** serves as the universal Stage 0 seed evaluator.
Because the Tier 0 VBF interpreter and Tier 1 bytecode VM are highly portable and require only a simple runtime environment, they execute Vetra's native compiler source files directly in memory.

```
       +-------------------------------------------------------+
       | Native Compiler Source Code (compiler/*.vtra)         |
       +---------------------------+---------------------------+
                                   |
                Evaluated Directly in Memory (Zero-Disk)
                                   v
       +---------------------------+---------------------------+
       | Metacircular Interpreter ($std::interpreter)          |
       | - Tier 0: VBF Function Evaluation                  |
       | - Tier 1: Bytecode Virtual Machine                    |
       | - Stage 0 Seed Evaluator                              |
       +---------------------------+---------------------------+
                                   |
              Emits First Native Binary for New Architecture
                                   v
       +---------------------------+---------------------------+
       | Target Architecture Native Stage 1 Binary             |
       | (RISC-V / ARM64 / WebAssembly Executable)             |
       +-------------------------------------------------------+
```

## 13.2 Metacircular Evaluation of the Native Compiler
The compiler is written in Vetra itself. In metacircular mode, the interpreter's `$inptreval` and `$inptrexec` primitives load compiler source modules sequentially:
1. `lexer.vtra`: Evaluated to create the runtime Tokenizer instance.
2. `parser.vtra`: Evaluated to construct the declaration-parsing routines.
3. `ssa_ir.vtra`: Evaluated to build intermediate representation transformation graphs.
4. `codegen_target.vtra`: Evaluated to emit target-specific binary instructions.

Once all compiler modules are loaded into the interpreter's environment, the interpreter executes `CompilerMain::build(manifest)` to produce the target's standalone native Stage 1 binary.

## 13.3 Interpreter-to-JIT Self-Escalation Pipeline During Bootstrapping
During early seed compilation, compiling large codebases via the Tier 0 VBF interpreter can be CPU-intensive. The engine leverages its tiered architecture to self-accelerate:
- **Tier 0 $\rightarrow$ Tier 1 Escalation**: High-frequency compiler functions (such as token character scanning, string interning, and identifier lookups) quickly exceed call heat thresholds (`call_count > 10`) and are promoted to Tier 1 register bytecode.
- **Tier 1 $\rightarrow$ Tier 2 Copy-and-Patch JIT**: Core parser loops and basic-block lowering routines hit the hot threshold (`heat > 1000`) and are compiled directly into native machine code blocks via the baseline JIT compiler.
- **Self-JIT Compilation**: The JIT compiler compiles the remaining parts of the compiler, cutting the total bootstrapping cycle time by over 80%.

## 13.4 Cross-Platform Seeding Architecture
For cross-platform porting, the seeder uses the target architecture's instruction definitions:
- The host runs the interpreter in cross-evaluation mode.
- The interpreter loads the target architecture's back-end module (e.g. `codegen_riscv64.vtra`).
- The interpreter compiles the entire compiler codebase and writes out an ELF binary formatted with the target's machine architecture ID (e.g. `EM_RISCV` / `EM_AARCH64`).
- The resulting binary is copied to the target hardware where it executes natively as the new platform's Stage 1 compiler.

## 13.5 Interpreter Bootstrap Seeding State Machine

Every state in the interpreter bootstrap seeding lifecycle is modeled strictly as an individual `$struct` (`E4001`); the machine uses the edge-list form (Form E) of [`state-machines.md`](../conventions/state-machines.md) Section 1.6.1.

```vetra
$struct: $state_seed_source_ingested {
    u32 module_count;
    u64 total_source_bytes;
    $buf[u8] source_manifest_hash;       # BLAKE3-256 of the sorted (path, content-hash) manifest
}

$struct: $state_seed_ast_evaluating {
    u32 active_module_index;
    u64 ast_nodes_processed;
    u8  evaluation_tier;                 # 0 = VBF interpreter
}

$struct: $state_seed_bytecode_escalated {
    u32  promoted_functions_count;
    u64  bytecode_instruction_count;
    bool jit_acceleration_active;
}

$struct: $state_seed_osr_tierup_verified {
    u32  hot_loop_count;
    u64  jit_stub_address;
    bool deopt_guard_armed;
}

$struct: $state_seed_stage1_binary_emitted {
    str        target_architecture;
    u64        emitted_binary_bytes;
    Arr[u8:32] binary_sha256;
}

$struct: $state_seed_target_handover_complete {
    bool target_host_verified;
    u64  handover_timestamp;
}

$stmac: ($name <- "interpreter_bootstrap_seeding_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_seed_source_ingested, $struct:$state_seed_ast_evaluating,
              $struct:$state_seed_bytecode_escalated, $struct:$state_seed_osr_tierup_verified,
              $struct:$state_seed_stage1_binary_emitted, $struct:$state_seed_target_handover_complete];
    $init: $struct:$state_seed_source_ingested;

    $transition: (from: $state_seed_source_ingested,     to: $state_seed_ast_evaluating,           on: "begin_eval");
    $transition: (from: $state_seed_ast_evaluating,      to: $state_seed_bytecode_escalated,       on: "heat_threshold");
    $transition: (from: $state_seed_bytecode_escalated,  to: $state_seed_osr_tierup_verified,      on: "osr_verified");
    $transition: (from: $state_seed_osr_tierup_verified, to: $state_seed_stage1_binary_emitted,    on: "codegen_done");
    $transition: (from: $state_seed_stage1_binary_emitted, to: $state_seed_target_handover_complete, on: "binary_verified_on_target");
}
```

Exactly one path exists (a seeding run has no cycles); a failure at any state ends the `$stmac` with `ERR_INTERP_SEED_TARGET_UNSUPPORTED` or the failing diagnostic of the compiler under evaluation (never a silent partial binary: the output file is written to a temporary name and renamed only after `$state_seed_stage1_binary_emitted` verified its SHA-256).

## 13.6 Metacircular Seeder Classes & Implementations

```vetra
$struct: SeedModuleInfo {
    str  module_name;
    str  file_path;
    bool is_loaded;
}

$cls: "MetacircularEvaluator" {
    $field: Arr[SeedModuleInfo:16] loaded_modules;
    $field: u32 module_count;
    $field: u8  active_tier;
    $field: str target_arch;

    $static $mtd:"new"(str target) -> MetacircularEvaluator {
        $ret MetacircularEvaluator {
            loaded_modules: $zeroed(),
            module_count: 0,
            active_tier: 0,
            target_arch: target
        };
    }

    # Registers one compiler source module; false (no panic) when the 16-slot table is full.
    $mtd:"load_compiler_source"(str name, str path) -> bool {
        if ($cslf.module_count >= 16) { $ret false; }
        $cslf.loaded_modules[$cslf.module_count as usize] = SeedModuleInfo { module_name: name, file_path: path, is_loaded: true };
        $cslf.module_count += 1;
        $ret true;
    }

    # Evaluates the compiler entry `CompilerMain::compile_all_to_binary(target_arch, output_path)` in the
    # interpreter and writes the Stage 1 binary. ASYNC: the evaluation runs on the interpreter's worker pool.
    $async $mtd:"emit_stage1_binary"(str output_path) -> Result[u64, InterpError] {
        $var: $handle[u64] h <- $cslf.eval_compiler_entry(output_path);
        $ret Result::Ok(await h?);
    }
}
```

The four seed module slots of Section 13.2 (`lexer.vtra`, `parser.vtra`, `ssa_ir.vtra`, `codegen_target.vtra`) plus the standard library subset the compiler needs fill at most 16 slots; larger seeds register a *module bundle* as one slot (`.vmar`, [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md)).

# 14. INTERPRETED & JIT EXECUTION OF MULTI-SCALE ROUTINES & PIPELINED WORKERS

The multi-tier VM seamlessly executes asynchronous `$routine`, `$micro_routine`, `$nano_routine`, `$chan`, and pipelined `$pl` topologies identically across interpreted debug sessions and Tier 2/3 JIT production runs:

## 14.1 Tier 1 Bytecode VM Cooperative Green Scheduler
- Bytecode instructions `OP_SPAWN_RTN` (`~>`), `OP_CHAN_SEND` (`<-`), `OP_CHAN_RECV`, `OP_SELECT_POLL`, and `OP_YIELD` suspend/resume VM fiber states in user space in `~40 ns` without creating native OS threads per routine.
- Stackless `$micro_routine` bytecode frames keep active VM register windows inline inside `$tier0_cache` slabs.

## 14.2 Interactive Live Probes (`$probe`) Across Routines & Channels
- Developers can inject live probes via the `$probe { ... }` block (statements, not a string):

```vetra
$probe {
    $var: $chan[int32, cap: 8] test_ch;
    ~> $micro_routine:"producer"(test_ch);
    $select {
        case v <- test_ch: { log("Observed live channel item:", v); }
        case $timeout(5ms): { log("Channel empty"); }
    }
}
```

## 14.3 Tier 2 / Tier 3 JIT Emission of Continuations & Parallel Pipelines
- **Stackless Continuation JIT**: Compiles hot `$micro_routine` switch-dispatch state machines into direct computed-jump machine code blocks (`JMP [state_table + state_id * 8]`).
- **JIT Vectorization of `$nano_routine` & `$tc` Parallel `$pl` Stages**: When Tier 3 OSR detects a hot `$par_for` or `$pipelining: parallel` stage, it specializes native `W`-wide SIMD / worker-pool kernels paired directly with lock-free `$tc` work-steal queues.

## 14.4 Bytecode Dispatch & Inline-Cache Superinstruction Pipeline (`$pl`)

```vetra
$pl: ($name <- "vbc_dispatch_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "vbc_tc_governor";
    $stage: "IF"  <- $nano_routine:"fetch_vbc_opcode"()         |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"decode_operands_ic"()       |> $latch[ID_EX];
    $stage: "EX"  <- $micro_routine:"exec_threaded_handler"()   |> $latch[EX_MEM];
    $stage: "MEM" <- $nano_routine:"update_profile_counter"()   |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"retire_vreg_writeback"();
}
```

---

# 15. WEIGHTS-UPDATE STARTUP JIT PRE-COMPILATION (`__autograd_jit__` & `__autograd_jit_kernel_table__`)

When [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) activates Phase-0 controls (`__autograd_jit__`, `__autograd_jit_kernel_table__`, `__autograd_mod__`, `__autograd_clp__`), the Interpreter/JIT engine **bypasses Tier-0/Tier-1 warmup heat thresholds** (`__vm_tierup__`) and directly pre-compiles fused VJP backward + `@param.chg` weight-update micro-kernels (`fused_rms_vjp`, `fused_swiglu_vjp`, `fused_adamw_param_chg`, `agc_norm_reduce`) into executable code caches *before* step `0` executes, mapping `$preg` optimizer slots pre-bound by `__autograd_preg_slot_map__`.

```vetra
# Top-level Phase-0 Interpreter/JIT startup binding for Weights Update Engine
__autograd_jit__              <- { $precompile_step0: true; $tier: 3; $osr_bypass: true; $fuse_param_chg: true; };
__autograd_jit_kernel_table__ <- [ "fused_rms_vjp", "fused_swiglu_vjp", "fused_adamw_param_chg", "agc_norm_reduce" ];
```

## 15.1 Pre-Compilation Sequence, Cost and Failure Modes

1. **Collect**: the Phase-0 table `__autograd_jit_kernel_table__` is read once at session start; each name is resolved to a VJP/update kernel descriptor (shape-polymorphic, specialised on `dtype` and `__autograd_mod__`).
2. **Compile (ASYNC)**: kernels are compiled concurrently, one `$routine` per kernel on the `$worker_pool`; the session's first `step()` awaits the join handle (`$handle[()]`), not a thread join. Tier is `3` (optimizing) because `$tier: 3` is requested; there is no Tier-1 profile, so type feedback is replaced by the static `dtype` and shape attributes of the model graph.
3. **Publish (SYNC-GATE class)**: each code blob is written RW, sealed RX (W^X), instruction-cache-synchronised (`ISB` + `DC CVAU`/`IC IVAU` on AArch64, nothing on x86-64), then its entry is stored with release semantics into the kernel table consulted by `__vm_tierup__` dispatch.
4. **Fallback**: a kernel that fails to compile reports `ERR_INTERP_JIT_COMPILE_FAILED` (degrade-level); the step runs the same kernel at Tier 1 (bytecode) and `TierStats.deopts` is not incremented, because no optimized code was ever entered.

| Property | Value |
| :--- | :--- |
| Warm-up time | one compile per kernel, bounded by the JIT compile budget; paid once per process (cacheable on disk by content hash) |
| Determinism | fused and unfused kernels are bit-identical unless `__autograd_mod__` permits reassociation; otherwise the compile fails closed |
| Steady state | zero tier transitions in the training loop; `osr_entries == 0` is expected (`$osr_bypass: true`) |

```vetra
$test: "autograd_jit_precompiles_before_step0" {
    $var: Session s <- Session::new(SessionConfig::default());
    $var: TierStats before <- s.stats();
    ($await s.eval_async("train.step(batch0)"))?;
    $var: TierStats after <- s.stats();
    assert_eq(after.osr_entries - before.osr_entries, 0u64);       # no OSR: kernels were already tier 3
    assert_eq(after.deopts - before.deopts, 0u64);
    assert(after.tier3_compiles - before.tier3_compiles >= 4u64);  # the four kernels of the table
}
```

Upstream parity: PyTorch `torch.compile` (Inductor/Triton AOT warm-up and `mode="reduce-overhead"` CUDA graphs), XLA ahead-of-time compilation (`jax.jit(...).lower().compile()`), HotSpot `-Xcomp`/`CompileThreshold=0` and `-XX:+AlwaysPreTouch`, V8 `--always-turbofan` and `%PrepareFunctionForOptimization`; GraalVM `-Dgraal.CompileImmediately`.

---

# 16. OPTIONAL SEMICOLONS, DIRECTIVES & DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) INTERPRETER EXECUTION

## 16.1 EOL Segment Parsing in REPL, `$inptreval`, and `$inptrexec`
- **Optional Semicolon Rule**: Interactive REPL lines, `$inptreval("...")`, and `$inptrexec('''...''')` chunks apply the exact same EOL statement-termination rule as the AOT compiler (`$TOK_SEMI` inserted automatically at balanced newlines when no continuation operator trails). Explicit trailing `;` allows chaining multiple statements on one REPL line (`$var: i32 x <- 10; x * 2;`) and remains **strongly recommended Best Practice** in saved scripts.
- **Directive Filtering**: `$iffn` / `$ifcls` / `$ifstruct` / ... `$endif` blocks execute cleanly inside interpreted chunks against live interpreter symbol tables + Worker 1's ahead-of-line scan.

## 16.2 Two Pseudo-Parallel-Concurrent Interpreter Workers with Slight Delta ($\Delta$) (`__par_dep__` / `__dep_delta__`)
To prevent script and dynamic execution errors when callers or dependent classes/functions precede their dependencies in source text:
1. **Worker 1 (`VM Lead Forward Scanner`, cursor $t + \Delta$)**: Runs ahead of active evaluation by $\Delta$ tokens/blocks (`__dep_delta__`, expanding across the loaded buffer on forward reference) to populate **`ConcurrentFwdSymTable`** with stub signatures and type layouts for `$fn`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac`, and containers (`$var`, `$buf`, `$arr`, `$list`, `$dict`, `$tree`, `$graph`, `$pl`, `$ppl`).
2. **Worker 2 (`VM Trailing Evaluator & JIT Emitter`, cursor $t$)**: Executes VBF function records (`Tier 0`), lowers bytecode (`Tier 1`), or triggers template/optimizing JIT (`Tier 2/3`) slightly behind Worker 1. Calling a function or instantiating a class/struct declared *later* in the `.vtra` script or `$inptrexec` chunk seamlessly compiles/lazily materializes Worker 1's forward entry and executes cleanly without throwing `UndeclaredSymbol`.
3. **Phase-0 Toggle & Canonical Best Practice**: Controlled globally at Phase-0 via **`__par_dep__ <- "on"`** (default; `"off"` enforces strict single-pass top-down script evaluation) and **`__dep_delta__ <- 64u`** (`dunder-variables-and-special-identifiers.md`). **Best Practice**: Keep independent declarations (`$const`, `$enum`, `$struct`, helper `$fn`, base `$cls`) at the top and dependent entry/caller blocks below so Worker 2 incurs zero lookahead wait stalls and remains portable to strict `__par_dep__ <- "off"` environments.

## 16.3 Edge Cases of the Forward Scanner

| Case | Behaviour |
| :--- | :--- |
| Forward reference to a symbol defined later in the same buffer | Worker 1 stubs it in `ConcurrentFwdSymTable`; Worker 2 resolves the call when it reaches the line, or waits (ASYNC park, not spin) if the body is not yet verified |
| Reference never defined within the loaded buffer | `ERR_INTERP_UNDEFINED_SYMBOL` raised at the use site, only after Worker 1 has scanned the whole buffer |
| Redefinition after a stub was handed out | `ERR_INTERP_REDEFINITION_CONFLICT`; stubs are immutable once a call has been compiled against them |
| `__par_dep__ <- "off"` | single pass; any forward reference is `ERR_INTERP_UNDEFINED_SYMBOL` immediately (matches CPython module execution order) |
| REPL line-at-a-time input | there is nothing ahead to scan; Worker 1 idles and the rule degenerates to strict top-down |
| `$inptrexec` chunk with a syntax error beyond cursor `t + Delta` | reported lazily when Worker 1 reaches it (`ERR_INTERP_PARSE_FAILED`), earlier statements have already run |

```vetra
$test: "forward_reference_resolves_with_par_dep_on" {
    $var: Session s <- Session::new(SessionConfig::default());      # __par_dep__ default "on"
    $var: Value v <- ($await s.eval_async("""
        $var: i64 r <- later(20i64);
        $fn:"later"(i64 x) -> i64 { $ret x + 1i64; }
        r
    """))?;
    assert_eq(v.as_i64(), 21i64);
}

$test: "forward_reference_is_error_with_par_dep_off" {
    $var: Session s <- Session::new(SessionConfig { par_dep: false, ..SessionConfig::default() });
    $var: Result[Value, InterpError] r <- ($await s.eval_async("later(1i64); $fn:\"later\"(i64 x) -> i64 { $ret x; }"));
    assert_eq(r.err().unwrap(), InterpError::ERR_INTERP_UNDEFINED_SYMBOL);
}
```

> **PENDING CONVENTION (R2-AFIX-03)**: `SessionConfig.par_dep` (a per-session override of the Phase-0 `__par_dep__` register, since user code may not write dunders) is a proposed field.

Upstream parity: CPython and Ruby evaluate top-down (forward reference to a later `def` fails with `NameError`/`NoMethodError` at call time, not at parse time), JavaScript hoists function declarations (but not `let`/`const`, TDZ), Julia/Scala REPLs and Jupyter evaluate cell by cell, Haskell `ghci` needs `:{ ... :}` blocks for mutually recursive definitions. Vetra's two-worker scan gives hoisting semantics without a language-level hoisting rule.

---

# 17. INTERPRETER / JIT `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__` & ELASTIC `CPU↔GPU` / `STORAGE` RELOCATION

In long-running interactive REPL sessions, heavy-parameter DL model inference/training scripts, high-traffic concurrent `$inptreval`/`$inptrexec` workers, and multi-tier JIT execution, dead temporaries and short-lived containers accumulate rapidly while GPU/CPU/RAM capacity fluctuates. The Interpreter & JIT Engine keeps logical **`$vmem` global array coordinates 100% invariant** while eliminating `OOM`, `cpufull`, and `gpufull` halts:

1. **Per-Frame Temporary Flush & Contiguous Slide (`__stackpointer__`)**:
   - After each `$inptreval`, `$inptrexec`, loop epoch, model forward/backward micro-step, or Tier 1 Bytecode VM frame return, completed temporaries in the per-function evaluation arena and virtual register window (`v0`–`v255`) are flushed and zeroed.
   - Surviving REPL bindings, model weights/KV blocks, and active containers are compacted contiguously via `__stackpointer__` + `$dfrag`, freeing tail arenas before `$sandbox.$max_memory_mb` or physical RAM/VRAM saturates.
2. **Combined `CPU + GPU + MPU` JIT Co-Execution & Barrier-Free Cross-Fetch (`$vmem`)**:
   - Unlike legacy interpreters that silo Python/C code onto CPU-only (`RAM`) vs. GPU-only (`VRAM`), Tier 1 Bytecode VM and Tier 2/3 JIT simultaneously dispatch mixed kernels across **CPU cores + GPU SMs + NPU/MPU tiles** on one live `$vmem` graph—letting GPU kernels cross-fetch CPU DDR5/CXL directly and CPU cores cross-fetch GPU HBM3 VRAM directly without `cudaMemcpy` stalls.
   - When [`$tc`](execution-engine.md) signals `gpufull`, `cpufull`, or `oom` (`>= 0.85` watermark), Tier 1–3 execution pauses cleanly at the next safepoint (`< 1 us`), lets `__stackpointer__` stream cold tensors/worker states to `$tier2_dram` / `$tier4_zram` / `$tier5_storage`, rebalances compute across CPU/GPU/MPU JIT kernels, and resumes transparently without halting the REPL or service task.
3. **Dynamic Handle Resolution & OSR Backpatching (`__addr_trans_table__`, `__addr_ref_table__`)**:
   - Tier 1 `LOAD_MEM`/`STORE_MEM`, Tier 2/3 JIT inline caches (`__vm_icache__`), and OSR/`$deopt` frame reconstruction tables (`__vm_osr_map__`) stay coherent across compactions and compute/storage relocations: updated `(phys_tier, compute_node, phys_ptr, epoch_gen)` mappings live inside **`__addr_trans_table__`**, while every VM stack slot, closure capture, and `$inptreval` context handle in **`__addr_ref_table__`** is rewritten atomically before resuming execution.
   - Any stale REPL variable handle or invalid dynamic cast referencing a flushed object fails cleanly with `StaleAddrRefError` (`E8301`) rather than crashing the interpreter or accessing neighboring live containers.
4. **Strict `$vmem`-Only Operands, Periodic `__vetragot__` Rotation & Canonical `Origin ± Delta` Evaluation (`E8306`–`E8308`)**:
   - The Interpreter VM and Tier 2/3 JIT inline caches (`__vm_icache__`) store and evaluate **only logical `$vmem` array indices** linked through Ring-0-sealed [`__vetragot__`](../conventions/dunder-variables-and-special-identifiers.md)—never caching raw physical RAM, GPU VRAM, or Storage addresses.
   - Any interpreted expression, `$inptreval` probe, or FFI call attempting to inspect `__vetragot__` (`E8306`) or forge/dereference a physical address (`E8307`) traps immediately. When periodic CSPRNG rotation increments `got_epoch`, JIT inline caches rebind transparently via `__addr_trans_table__` while any leaked/spoofed pre-rotation offset raises `GotEpochExpiredError` (`E8308`).
   - Across long-running REPLs and large scripts, identical values share 1 physical canonical `Origin` and similar variables/containers store compact `±delta` patches in backend RAM/VRAM/Storage: Tier 1 `LOAD_MEM` & JIT loads materialize `origin ± delta` transparently without altering container semantics, while `STORE_MEM` / container writes execute `__vetragot__` CoW / re-delta so unrelated variables never alias.
   - **Zero-Syscall Fast-Path & Catastrophic Interpreter Fallback**: Hot Tier 1–3 inline caches (`__vm_icache__`) run lock-free off the Ring-0 background rotation/compaction/dedup plane (`< 1 ns`, zero REPL jitter). If Tier 2/3 JIT, GPU/MPU context, shadow `__vetragot__` build, or CoW staging encounters a catastrophic fault, the interpreter cleanly deoptimizes via `__vm_osr_map__` into standalone Tier 1 CPU execution (`L1`–`L4`) and `IST1` WAL containment (`L5` / `E8309`) without terminating the REPL or active script.
5. **Host/VPS Singleton `$vmem` Attachment & Sharded `__vetragot__` Clone Dispatch**:
   - Multiple concurrent `.vtra` scripts, REPL sessions, and `$inptreval`/`$inptrexec` jobs on the same host/VPS attach as isolated `task_namespace_id` tenants to the **single host-wide `$vetra_host_ctrl` + unified `$vmem` array** (`E8310` split-brain blocked)—preventing cross-script memory/GPU collisions while deduplicating common immutable/CoW values across sessions.
   - Under exponential `$inptreval`/`$inptrexec` bursts, Tier 1–3 VM dispatch routes lock-free across dynamically spawned `__vetragot__` (`$got_shard_clone`) and `$tc`/`__stackpointer__` clones with zero VM pause or re-JITting, automatically draining and collapsing back to the solo singleton once traffic subsides (with `E8311` sibling work-stealing if any clone faults).
6. **VM/JIT Bit-Flip ECC Scrubbing & Portable ISA-Neutral OSR Checkpointing (`E8312`–`E8314`)**:
   - Inline caches (`__vm_icache__`), bytecode slabs, and `__vm_osr_map__` safepoint tables are continuously CRC32C/ECC-scrubbed (`E8312` parity repair on bit-flips).
   - Periodically (and on `PWR_FAIL`/`NMI` catastrophic shutdown traps, `E8313`), the interpreter emits a compact ISA-neutral `__vm_osr_map__` + virtual-register (`v0..v255`) snapshot into the task's **single lossless hypercompressed, backend-AEAD-encrypted slot** in `$boot_hot_ckpt_zone`—deleted immediately on clean exit or retained `30m..7d` on fault before auto-reap—allowing paused/crashed scripts and REPLs to resume identically on reboot OR re-JIT cleanly onto completely different CPU/GPU hardware (`E8314`).


---

# 18. HYPER-ASYNC BYTECODE VM, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & DEOPT FALLBACK

The Vetra Interpreter & JIT Engine ([`interpreter-engine.md`](interpreter-engine.md)) uses a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (frame/opcode trap top half, the W^X page-table commit with I-cache coherence sync, OSR safepoint/deoptimization frame commits, and Ring-0 `__pipeline__` slot commits), while **everything else**—bytecode fiber dispatch, REPL `$inptreval`/`$inptrexec`, Tier-2/3 JIT compilation, `$spec_predict` lookahead decoding, and `$vmem` relocation—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 18.1 Asynchronous Bytecode Dispatch & Coroutine Fibers
- **Non-Blocking Evaluation Loop**: Bytecode instructions (`LOAD_MEM`, `STORE_MEM`, `CALL_INDIR`, `TENSOR_GEMM`, `POLY_DIV`) execute as cooperative, asynchronous fiber coroutines.
- **Zero Thread Stalls**: Long-running bytecode operations yield asynchronously to the scheduler, allowing concurrent fibers and REPL evaluations to progress with zero blocking.

## 18.2 Ring-0 `__pipeline__` Bytecode Instruction Waitlisting
- During intense concurrency surges or recursive `$inptreval`/`$inptrexec` bursts, pending bytecode instructions whose dependencies are incomplete are placed into the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Privilege**: `__pipeline__` operates within the Ring-0 supervisor boundary, strictly isolated from userland `$pl` and `$ppl`.
- **PB-FCFE Execution**: Waitlisted bytecode instructions are dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor register handles become resolved.

## 18.3 Asynchronous Multi-Step Lookahead Bytecode Decoding (`$spec_predict`)
- An internal sliding lookahead window scans $K$ bytecode instructions in advance:
  - **Operand Pre-Fetching**: Pre-stages constant pool items and variable handles from free `$vmem` into L1 register files.
  - **JIT Inline Cache Pre-Warming**: Pre-compiles anticipated hot call targets into Tier-2 machine code before the instruction counter reaches the call site.
  - **Zero-Loss Near-Miss Invariant**: If a dynamic conditional branch deviates from the prediction, pre-warmed inline caches and pre-fetched operands for adjacent branch targets are reused with near-zero flush penalty.

## 18.4 Self-Sustaining Rate-Limited Evaluation Loop
- The interpreter incorporates an asynchronous token-bucket rate limiter that meters bytecode execution speeds relative to CPU load and memory bus latency, preventing interpreter runaway loops from freezing host system services.

## 18.5 Catastrophic Bytecode Traps & Synchronous Deoptimization Fallback
- If a severe bytecode fault (stack corruption, unresolvable dynamic cast, or illegal instruction trap) occurs:
  1. The VM intercepts the fault before process crash.
  2. Degrades **only the faulted fiber** to a **deterministic deoptimization fallback mode**: captures an OSR safepoint snapshot, raises a *quarantine flag* on the affected function's code epoch (JIT workers keep compiling everything else and only hold the *publication* of that function's entries), and runs the fiber in a strict single-step lock-step interpreter that yields to the scheduler after every step, so other fibers and REPL input keep running. A VM-integrity trap (corruption of the VM's own structures, not of guest state) may still stop all JIT publication until the snapshot is taken (**PENDING R3-NB-05**).
  3. Quarantines the offending instruction, safely surfaces a rich diagnostic report, and recovers the REPL or script context without crashing.

## 18.6 Formal Asynchronous Interpreter State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Interpreter State Machine Phase (E4001 compliance)
$struct: $state_ainterp_idle               { u64 timestamp; }
$struct: $state_ainterp_waitlisted         { u32 fiber_id; u64 instruction_pc; u8 priority_tier; }
$struct: $state_ainterp_lookahead_decoding { u32 fiber_id; u32 lookahead_depth; }
$struct: $state_ainterp_async_executing    { u32 fiber_id; u16 opcode; }
$struct: $state_ainterp_near_miss_reused   { u32 fiber_id; u32 reused_icache_entries; }
$struct: $state_ainterp_catastrophic_trap  { u32 fiber_id; u32 trap_reason_code; }
$struct: $state_ainterp_sync_deopt_fallback { u32 fiber_id; u64 osr_safepoint_pc; }

$stmac: ($name <- "AsyncInterpreterVMStateFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_ainterp_idle, $struct:$state_ainterp_waitlisted,
              $struct:$state_ainterp_lookahead_decoding, $struct:$state_ainterp_async_executing,
              $struct:$state_ainterp_near_miss_reused, $struct:$state_ainterp_catastrophic_trap,
              $struct:$state_ainterp_sync_deopt_fallback];
    $init: $struct:$state_ainterp_idle;

    $transition: (from: $state_ainterp_idle,               to: $state_ainterp_waitlisted,          on: "bytecode_surge");
    $transition: (from: $state_ainterp_waitlisted,         to: $state_ainterp_lookahead_decoding,  on: "lookahead_decode");
    $transition: (from: $state_ainterp_lookahead_decoding, to: $state_ainterp_async_executing,     on: "dispatch_fiber");
    $transition: (from: $state_ainterp_async_executing,    to: $state_ainterp_near_miss_reused,    on: "branch_diverged");
    $transition: (from: $state_ainterp_near_miss_reused,   to: $state_ainterp_async_executing,     on: "adjacent_target_reused");
    $transition: (from: $state_ainterp_async_executing,    to: $state_ainterp_idle,                on: "queue_drained");
    $transition: (from: $state_ainterp_async_executing,    to: $state_ainterp_catastrophic_trap,   on: "fatal_vm_trap");
    $transition: (from: $state_ainterp_catastrophic_trap,  to: $state_ainterp_sync_deopt_fallback, on: "engage_synchronous_deopt");
    $transition: (from: $state_ainterp_sync_deopt_fallback, to: $state_ainterp_idle,               on: "safepoint_restored");
}
```

A fatal trap can only be raised from `$state_ainterp_async_executing`; traps detected while a fiber is waitlisted or decoding are deferred to its next dispatch (bounded by one safepoint interval, default `1 ms` of work).

## 18.7 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Class | Operations & Rationale |
| :--- | :--- | :--- |
| **Frame/opcode trap top half & OSR safepoint commit** | `SYNC-GATE` (top-half ISR ack + atomic frame commit) | Acknowledges illegal-instruction / stack-overflow traps, captures OSR safepoint frames and commits `$deopt` register state atomically before fallback. |
| **W^X code-page `RW`->`RX` transition & I-cache sync** | `SYNC-GATE` (TLB/page-table commit) | `mprotect`/`VirtualProtect`/`pthread_jit_write_protect_np` plus `__clear_cache`-class / `DC CVAU`+`IC IVAU`+`DSB ISH`+`ISB` so stale instructions are never fetched. |
| **Ring-0 `__pipeline__` slot commit** | `SYNC-GATE` (atomic slot commit) | Commits PB-FCFE waitlist slots (`cmpxchg16b` / `ldaxp`+`stlxp`, one lock-free 16-byte CAS) and, on a catastrophic trap, raises the per-function quarantine flag of Section 18.5 (it does not freeze JIT workers). |
| **Zeroization of freed secret-bearing frames** | `SYNC-GATE` (constant-time zeroization) | Frames that held `$tier1_secure_sram` values are wiped in constant time on frame pop and on deopt. |
| **Bytecode fibers, `$inptreval`/`$inptrexec`, Tier-2/3 JIT compilation, code-cache sweeping, `.vmar` I/O** | `ASYNC` (`$async`, `$handle[T]`) | Cooperative bytecode fibers, interactive evaluations, background compilation, all return `$handle[T]`. |
| **Hot-path profiling & `$spec_predict` decode** | `ASYNC` (`$intr`, `$intr_cycle`) | Safepoint/PMU counters fire `$intr` tier-up triggers; `$intr_cycle` drives `$spec_predict` operand pre-fetch and token-bucket rate metering. |

```vetra
# Hyper-Async interpreter & JIT pipeline. Phase-0 dunders are never named inside functions (E0801);
# handlers reach engine services through the injected `VmAgent` handle.
$intr:"on_jit_tierup_threshold"(u32 fn_id, u64 hot_count) -> $void {
    VmAgent::current().jit().enqueue_tier3_compile(fn_id, hot_count);        # enqueue only, returns immediately
}

$intr_cycle:"vm_rate_and_icache_tick"(u64 tick_ns) -> $void {
    VmAgent::current().vm().replenish_eval_tokens(tick_ns);
}

$async $fn:"eval_with_jit_async"(&mut VmSession vm, str expr) -> Result[Value, InterpError] {
    # ASYNC: parse and run Tier-1/2 evaluation without blocking the caller's worker.
    $var: $handle[Value] res_fut <- vm.eval_async(expr);
    # The only SYNC-GATE on this path is inside the JIT code-page seal (W^X + I-cache sync).
    $ret Result::Ok(await res_fut?);
}
```

**Failure & Stability Invariants**:
1. Newly emitted Tier-2/3 native code is never executable until the W^X `RX` page-table commit + I-cache coherence barrier completes (the `SYNC-GATE` above).
2. Any fatal bytecode trap (`$state_ainterp_catastrophic_trap`) triggers the bounded OSR safepoint commit so no partially deoptimized frame is ever resumed by an async worker; the lock-step fallback that follows is per fiber and cooperative (Section 18.5), never a stop-the-world.


---


## 18.8 Non-Blocking Contract (shared with the compiler)

The interpreter obeys the same rules NB-01..NB-10 as the compiler ([`compilation-engine.md`](compilation-engine.md) Section 15.8): a gate body is bounded (`gate_ops_max`, default `256`), allocation-free and I/O-free (NB-01); a gate is one atomic publish of a staged object (NB-02); joins are dependency counters and `await` parks only a fiber (NB-03); COMPUTE yields at safepoints (NB-04); backpressure returns `Pending` (NB-05); order is by key, not arrival (NB-06); gates do not nest (NB-07); cancellation never waits (NB-08); gates are measured (NB-09). Interpreter-specific rules:

| Rule | Statement |
| :--- | :--- |
| IB-01 | **Seal batching.** JIT code is sealed per blob of at most `seal_blob_max` bytes (default `64 KiB`, **PENDING R3-NB-01**); a larger compile result is cut into segments, each sealed in its own bounded gate, and the entry cell is published (one atomic store) only after every segment is sealed, so an unsealed segment is never reachable. |
| IB-02 | **The page-table flip leaves the gate where the platform allows.** Where the host offers per-thread write protection (`pthread_jit_write_protect_np`) or a dual mapping of the same physical pages (a writable view and an executable view, e.g. `memfd` double-mapping on Linux), the writer uses the writable view and no process-wide `RW`->`RX` flip happens; the gate then contains only the instruction-cache coherence step and the entry publish. On hosts with neither (plain `mprotect`/`VirtualProtect`) the flip stays in the gate, limited to the pages of one blob (IB-01). Policy and platform list: **PENDING R3-NB-04**. |
| IB-03 | **Deopt is scoped.** A deopt or trap affects the faulting fiber and the code epoch of the affected function; other fibers and all JIT workers continue (Section 18.5). |
| IB-04 | **Secret zeroization is bounded.** Constant-time zeroization of a popped frame is O(frame size) and is a gate only for frames up to `max_secret_frame_bytes` (default `4096`, **PENDING R3-NB-01**); a larger secret-bearing region is made unreachable (quarantined) at the gate and wiped by an ASYNC constant-time task before its memory is reused. |
| IB-05 | **Traps are two-halved.** The top half acknowledges the trap and enqueues a handler task (O(1)); all classification, diagnostics and recovery run in the ASYNC bottom half. |
| IB-06 | **Input never blocks evaluation.** The REPL reader runs on its own fiber; a long evaluation never delays prompt handling, `:cancel`, or other sessions. |

## 18.9 Interpreter Pipeline Map (Stage Table)

| # | Stage | Input -> Output | Granularity | Execution class | Gate? |
| :-: | :--- | :--- | :--- | :--- | :--- |
| I0 | Session admit + limit check | request -> admitted request | per request | COMPUTE (O(1)) | no |
| I1 | Lex + parse (dual-worker $\Delta$-offset, Section 16) | bytes -> token window -> declaration parse | per buffer / per line | ASYNC | no |
| I2 | Name resolution + `ConcurrentFwdSymTable` | declaration signature -> bound function data | per definition | ASYNC (a forward reference parks the fiber) | no |
| I3 | Type inference + feedback seeding | bound function data -> typed function data | per function | ASYNC | no |
| I4 | Bytecode emission (Tier 0/1) | typed function data -> VBF function record / `.vmar` code object | per function | ASYNC | no |
| I5 | Bytecode verification (Section 20) | code object -> verified code object | per code object | ASYNC | no |
| I6 | Dispatch (Tier 0/1) | verified code -> effects | per fiber, between safepoints | COMPUTE (slice = safepoint interval, default `1 ms` of work, NB-04), ASYNC across fibers | no |
| I7 | Profiling + tier-up request | counters -> compile request | per function / loop | ASYNC (`$intr` handler: enqueue only, O(1)) | no |
| I8 | Tier-2/3 compile (Section 22) | feedback + bytecode -> machine code (RW) | per request, on JIT workers | ASYNC | no |
| I9 | Seal | RW blob -> sealed RX blob | per blob of `<= seal_blob_max` | COMPUTE (stage) + gate | **SYNC-GATE** (bounded, IB-01/IB-02) |
| I10 | Entry publish | sealed blob -> entry cell | per function | atomic store | **SYNC-GATE-class, O(1)** (same gate as I9 when the platform needs no flip) |
| I11 | OSR / deopt commit | live frame -> lower-tier frame | per frame, `O(live registers)` bounded by `max_frame_regs` | top half **SYNC-GATE**, remainder ASYNC (IB-03, IB-05) | yes (bounded) |
| I12 | Sweep, checkpoint, `.vmar` I/O | not-entrant code, sessions -> reclaimed memory, slots | per epoch / per artifact | ASYNC | no |

Stage order is a data dependency (NB-10): I2 of a definition starts when its I1 output is published, and a function runs in Tier 0/1 immediately after I5 while its Tier-2/3 compile (I7..I10) proceeds in the background; execution never waits for I8, and the entry cell moves to the new code only at I10.

### 18.9.1 Gate inventory

| Gate | Primitive | Bound | Moved out of the gate into ASYNC |
| :--- | :--- | :--- | :--- |
| Seal (I9) | instruction-cache coherence (none on x86-64; `DC CVAU`/`IC IVAU`+`ISB` on AArch64) plus the page flip only where IB-02 requires it (one `mprotect` over at most 16 pages on x86-64) | one blob, `<= seal_blob_max` | emission, patching, relocation, verification of the blob |
| Entry publish (I10) | one atomic store | O(1) | nothing remains: the blob was fully built and sealed |
| Trap top half / OSR commit (I11) | ack + one frame commit | `O(max_frame_regs)` | trap classification, diagnostics, recovery, lock-step fallback |
| `__pipeline__` slot commit | one 16-byte CAS | O(1) | waitlist scheduling, PB-FCFE dispatch |
| Secret-frame zeroization | constant-time wipe | `<= max_secret_frame_bytes` | wipe of larger regions (quarantine at the gate, wipe ASYNC) |
| `$vmem` mapping commit | one page-table update | one request, `<= gate_pin_pages_max` pages (default `512`) | placement, tier choice, zero-fill (lazy) |

---

# 19. BYTECODE ISA SPECIFICATION (TIER 1)

## 19.1 Encoding Formats

Instructions are 32-bit little-endian words. The first byte is always the opcode. Three base formats:

| Format | Layout (bit ranges) | Use |
| :--- | :--- | :--- |
| **ABC** | `[31:24]` op, `[23:16]` A, `[15:8]` B, `[7:0]` C | three-register ops (`vDest`=A, `vSrc1`=B, `vSrc2`/imm8=C) |
| **ABx** | `[31:24]` op, `[23:16]` A, `[15:0]` Bx (unsigned) or sBx (signed, two's complement) | constant-pool index, 16-bit immediates, short branches (`sBx` is a word offset) |
| **Ax** | `[31:24]` op, `[23:0]` Ax (signed word offset) | long jumps, `CALL_DIRECT` target index |

`WIDE` (`0xFF`) is a prefix: the *next* word is decoded with 16-bit register fields (the following 32-bit extension word supplies the high bytes of A, B, C), allowing frames of up to `65535` virtual registers. Plain frames use `v0`-`v255`; the compiler emits `WIDE` only for functions whose register pressure exceeds 256 after register allocation. Immediates larger than 16 bits use `LOAD_CONST` with a constant-pool index (pool entries: `i64`, `u64`, `f64`, `f32`, `str` handle, `$bin`, function descriptor, type descriptor, `$vmem` array coordinate).

Register file layout: `v0`..`v(argc-1)` hold arguments, then locals, then temporaries; `v255` (or the last register) is the *accumulator scratch* never allocated to user values. Registers are 64-bit slots; 128-bit values use a pair `(vN, vN+1)`; vector/tensor values are *handles* into `$vmem` (never inline). Every register slot carries a 1-bit *ref* flag in the frame's reference bitmap so safepoints can enumerate roots precisely (needed for `$gc` regions and for OSR/deopt).

## 19.2 Opcode Map

Opcode block layout (the table is authoritative; blocks group related ops, they are not strictly sorted by type):

| Block | Range | Family |
| :--- | :--- | :--- |
| 0 | `0x00`-`0x0F` | misc, loads/stores, moves |
| 1 | `0x10`-`0x1F` | integer / float arithmetic and bitwise |
| 2 | `0x20`-`0x2F` | control flow |
| 3 | `0x30`-`0x3F` | calls, returns, closures |
| 4 | `0x40`-`0x4F` | state machines (`$stmac`) |
| 5 | `0x50`-`0x5F` | concurrency, channels, `$tc` |
| 6 | `0x60`-`0x6F` | pipelines (`$pl`) |
| 7 | `0x70`-`0x7F` | `$vmem` / allocation |
| 8 | `0x80`-`0x8F` | comparison, conversion |
| 9 | `0x90`-`0x9F` | vector / tensor / polynomial |
| 10 | `0xA0`-`0xAF` | atomics and fences |
| 11 | `0xB0`-`0xBF` | safepoints, guards, deopt, OSR |
| 12 | `0xC0`-`0xCF` | objects, fields, dynamic dispatch |
| 15 | `0xFE`, `0xFF` | `ILLEGAL` (always traps), `WIDE` prefix |

### Block 0 and 1 (data movement, arithmetic)

| Opcode | Mnemonic | Fmt | Semantics |
| :--- | :--- | :--- | :--- |
| `0x00` | `NOP` | - | no operation (alignment/patch space) |
| `0x01` | `LOAD_IMM` | ABx | `vA <- sBx` (sign-extended 16-bit immediate) |
| `0x02` | `LOAD_MEM` | ABC | `vA <- [vB + C*stride(type)]` through `$vmem` handle; bounds + epoch checked |
| `0x03` | `STORE_MEM` | ABC | `[vA + C*stride] <- vB`; CoW/re-delta when the target is a deduplicated `Origin` (Section 17 item 4) |
| `0x04` | `LOAD_CONST` | ABx | `vA <- const_pool[Bx]` |
| `0x05` | `MOVE` | ABC | `vA <- vB` |
| `0x06` | `LOAD_LOCAL_CAPTURE` | ABC | `vA <- closure.captures[B]` |
| `0x07` | `STORE_LOCAL_CAPTURE` | ABC | `closure.captures[A] <- vB` |
| `0x08` | `LOAD_GLOBAL` | ABx | `vA <- global_table[Bx]` (inline-cached, Section 21) |
| `0x09` | `STORE_GLOBAL` | ABx | `global_table[Bx] <- vA` |
| `0x0A` | `LOAD_ZERO` | ABC | zero `vA` (and clears the ref flag) |
| `0x10` | `ADD_I64` | ABC | `vA <- vB + vC` (wrapping; see `ADD_I64_CHK`) |
| `0x11` | `MUL_F64` | ABC | `vA <- vB * vC` (IEEE-754 binary64, current rounding mode) |
| `0x12` | `SUB_I64` / `0x13` `MUL_I64` | ABC | wrapping integer ops |
| `0x14` | `DIV_I64` / `0x15` `REM_I64` | ABC | trap on divisor `0` (`InterpError::ERR_INTERP_TRAP` code `div0`) and on `INT_MIN / -1` in checked profiles; floor-division operator `//` lowers to `FLOORDIV_I64` (`0x16`) |
| `0x17` | `ADD_I64_CHK` / `SUB_I64_CHK` (`0x18`) / `MUL_I64_CHK` (`0x19`) | ABC | overflow -> overflow trap (checked profiles, `$overflow_checks`) |
| `0x1A` | `ADD_F64` / `SUB_F64` (`0x1B`) / `DIV_F64` (`0x1C`) | ABC | IEEE-754; `NaN` payload propagation as specified in Section 26.2 |
| `0x1D` | `AND_I64` / `OR_I64` (`0x1E`) / `XOR_I64` (`0x1F`) | ABC | bitwise; shifts `SHL`/`SHR`/`SAR`/`ROTL` are in block 8 |

### Block 2 and 3 (control flow, calls)

| Opcode | Mnemonic | Fmt | Semantics |
| :--- | :--- | :--- | :--- |
| `0x20` | `JMP_COND` | ABx | `if (vA != 0) pc += sBx` |
| `0x21` | `JMP_NCOND` | ABx | `if (vA == 0) pc += sBx` |
| `0x22` | `JMP` | Ax | `pc += Ax` (backward jumps carry a back-edge counter increment and a safepoint poll) |
| `0x23` | `SWITCH_TABLE` | ABx | dense jump table `const_pool[Bx]`, index `vA`; out-of-range falls through to the default |
| `0x24` | `CMP_LT_I64_JMP` | ABC+ext | fused compare-and-branch superinstruction (Section 21.4) |
| `0x30` | `CALL_DIRECT` | Ax | call function `Ax` in the module's function table; argument window = next `argc` registers |
| `0x31` | `CALL_INDIR` | ABC | call through `vB` (function value / closure); polymorphic inline cache |
| `0x32` | `CALL_NATIVE` | ABx | FFI/`$translate` boundary call; releases `$gil`-equivalent foreign locks per Section 11.2 |
| `0x33` | `TAILCALL` | Ax | reuses the caller frame (guaranteed; `$ret f(x)` in tail position) |
| `0x34` | `RET` | ABC | return `vA` (or `$void` when `A = 0xFF`); runs `$defer`/`$drop` of the frame in LIFO order first |
| `0x35` | `CLOSURE_NEW` | ABx | allocate closure for function descriptor `Bx`, capture list from following words |
| `0x36` | `CALL_METHOD` | ABC+ext | virtual/trait-object call through the receiver's vtable slot (inline-cached) |

### Block 4-6 (Vetra runtime constructs)

| Opcode | Mnemonic | Fmt | Semantics |
| :--- | :--- | :--- | :--- |
| `0x40` | `STMAC_SWAP` | ABC | `vA <- &TargetState` atomic active-state-pointer commit (the single internal gate of a `$stmac`); `B` = machine id, `C` = target state id |
| `0x41` | `STMAC_TRIGGER` | ABC | enqueue event `C` on machine `B` (MPSC ring), returns `$handle` in `vA` |
| `0x42` | `STMAC_READ` | ABC | seqlock snapshot of the active state struct into `vA` |
| `0x50` | `TC_ROUTE` | ABC | inject packet `vB` into `$tc` queue class `C` (`$p0`/`$p1`/`$p2`) |
| `0x51` | `SPAWN_RTN` (`OP_SPAWN_RTN`, `~>`) | ABx | spawn routine/micro/nano/pico routine `Bx`; handle in `vA` |
| `0x52` | `CHAN_SEND` (`OP_CHAN_SEND`) | ABC | send `vB` on channel `vA`; parks the fiber if full |
| `0x53` | `CHAN_RECV` (`OP_CHAN_RECV`) | ABC | receive into `vA` from channel `vB` |
| `0x54` | `SELECT_POLL` (`OP_SELECT_POLL`) | ABx | poll `$select` arm table `Bx`, branch to ready arm |
| `0x55` | `YIELD` (`OP_YIELD`, scheduler `$yield`) | - | return the fiber to the runqueue (not generator `$yld`) |
| `0x56` | `AWAIT` | ABC | park until handle `vB` completes; result in `vA`; polls `$intr` completion slot |
| `0x57` | `ACK` | ABC | acknowledge consumed buffer/handle `vA` |
| `0x58` | `INTR_RAISE` | ABx | `intr(v)`: only the top half is synchronous |
| `0x60` | `PIPE_PUSH` | ABC | push `vB` into stage `C` of pipeline `vA` (`\|>`) |
| `0x61` | `PIPE_LATCH` | ABC | `$latch` boundary commit |
| `0x62` | `PIPE_FLUSH` | ABC | `$flush(stages)` squash of younger tokens |

### Block 7-12 (memory, conversions, vectors, atomics, guards, objects)

| Opcode | Mnemonic | Semantics |
| :--- | :--- | :--- |
| `0x70` `VALLOC` / `0x71` `VDEALLOC` | `$vmem` mapping commit (page-table `SYNC-GATE`); zero-fill lazy |
| `0x72` `ALLOC` / `0x73` `DEALLOC` / `0x74` `CALLOC` | slab allocator on the caller (COMPUTE) |
| `0x75` `TIER_HINT` | advisory placement hint (`$tier0_cache`..`$tier5_storage`), never changes semantics |
| `0x80` `CMP_EQ_I64` / `CMP_LT_I64` (`0x81`) / `CMP_LE_I64` (`0x82`) / `CMP_EQ_F64` (`0x83`) / `CMP_LT_F64` (`0x84`) | predicate results `0/1` in `vA` |
| `0x85` `SHL` / `0x86` `SHR` / `0x87` `SAR` / `0x88` `ROTL` | shift counts masked to the width; out-of-range counts trap in checked profiles |
| `0x89` `CVT_I64_F64` / `CVT_F64_I64` (saturating) / `CVT_F64_F32` / `CVT_*` | numeric conversions per [`operations.md`](../conventions/operations.md) |
| `0x90` `TENSOR_GEMM` | dispatch `C <- A @ B` to the Tensor Engine; ASYNC (returns handle) |
| `0x91` `VEC_ADD_F32X8` / `VEC_FMA_F32X8` | fixed-width vector ops emulated or mapped to AVX2/NEON by tier |
| `0x92` `POLY_DIV` | polynomial division (`ERR_POLY_ZERO_DIVISOR` `E9108` on zero divisor) |
| `0xA0` `ATOMIC_LOAD` / `ATOMIC_STORE` / `ATOMIC_CAS` / `ATOMIC_FETCH_ADD` / `FENCE` | memory orders `Relaxed`/`Acquire`/`Release`/`AcqRel`/`SeqCst` in the `C` field |
| `0xB0` `SAFEPOINT` | poll: pending tier-up/OSR/deopt/GC/debugger-stop requests |
| `0xB1` `GUARD_TYPE` | check `vA`'s type tag against `Bx`; mismatch -> deopt id (only emitted in Tier 2/3 code; the bytecode form is a no-op) |
| `0xB2` `GUARD_RANGE` / `0xB3` `GUARD_SHAPE` / `0xB4` `GUARD_NONNULL` | bounds / layout-epoch / null guards (Tier 2/3) |
| `0xB5` `OSR_ENTRY` | loop-header marker: valid OSR entry; carries the loop id for the OSR map |
| `0xB6` `DEOPT` | unconditional bailout (unreachable-code, uncommon-path) |
| `0xC0` `GETFIELD` / `SETFIELD` (`0xC1`) | `$struct`/`$cls` field access by (shape id, slot) with inline cache |
| `0xC2` `NEW_STRUCT` / `NEW_CLS` (`0xC3`) | construct; classes run `$init` |
| `0xFE` | `ILLEGAL` | always traps (`ERR_INTERP_TRAP` code `illegal`); fills unused code space and poisoned patch slots |
| `0xFF` | `WIDE` | prefix (Section 19.1) |

Opcodes not listed are reserved (`ERR_INTERP_BYTECODE_VERIFY` at load time). The `.vmar` header carries the ISA revision; a loader refuses a higher revision than it implements.

## 19.3 Calling Convention of the VM

A call writes arguments into consecutive registers starting at the caller's `call window` base `W`; the callee's frame *overlaps* the caller's window (callee `v0` == caller `W`), so arguments are passed with **zero copies**. Return values are written to the callee's `v0` (which is the caller's window base) and, for `$ret (a, b)`, `v0`/`v1`. Frames are heap-allocated segments (default segment `64 KiB`, chain on overflow) so deep recursion raises `ERR_INTERP_STACK_DEPTH` (default limit `1_000_000` frames or `256 MiB`, whichever first) rather than overflowing the native stack. Each frame header: return pc, code object, saved window base, handler/defer list head, reference bitmap pointer, tier-entry counter.

---

# 20. BYTECODE VERIFIER, LOADING & `.vmar` CONTAINER

> **See also (VBF)**: the `.vmar` is a *lowering target*, not the portable payload; the portable, target-erased bytecode format that the VRE lowers on another OS or CPU (and from which a `.vmar` can be produced) is [`../platform/vbf/1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md) (VBF 2.0 is nameless: entity and flow tables identified by uid; a `.vmar` lowered from it takes its symbol names from the build, not from the module).

Every code object entering Tier 1 (compiled from source, loaded from `.vmar`, or produced by `$inptrexec`) passes the **verifier** exactly once; verification is `ASYNC` per module and cached by content hash. Verified code is trusted by the tiers; unverified code never executes.

| Check | Rule | Failure |
| :--- | :--- | :--- |
| Opcode validity | every opcode is defined for the module's ISA revision; `ILLEGAL` only in padding | `ERR_INTERP_BYTECODE_VERIFY` |
| Register bounds | every A/B/C < frame size; `WIDE` extension word follows `WIDE`; call windows fit | same |
| Branch targets | every target is an instruction start within the same function; no jump into the middle of a `WIDE`/extension pair; loop headers carry `OSR_ENTRY` when they are back-edge targets | same |
| Constant pool | indices < pool size; kinds match the consuming opcode (`LOAD_CONST` of a `str` into a float op is rejected) | same |
| Type-state | a forward data-flow pass assigns each register a kind (`i64`, `f64`, `ref`, `handle`, `unit`, `unknown`); ops consume matching kinds; the *ref bitmaps* at every safepoint are computed here | same |
| `$own`/`$move` discipline | a moved register is dead until redefined (mirrors the borrow checker; `E0382` is raised at compile time, the verifier re-checks for bytecode from untrusted `.vmar`) | same |
| Stack depth | maximum frame size and window nesting bounded (`<= 65535` registers) | same |
| Exception/defer tables | handler ranges nest properly, `$defer` blocks are well-formed | same |
| Hash integrity | SHA-256 of the code section matches the `.vmar` header (and, for signed modules, the signature chain) | `ERR_INTERP_BYTECODE_VERIFY` (integrity subcode) |

Cost: `O(code size)` with `~50-100 MB/s` throughput, i.e. `< 10 ms` for a typical `1 MiB` module; the verification result is cached in `$tier5_storage` keyed by module hash + ISA revision.

**`.vmar` layout** (serialization owner: [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md)): magic, ISA revision, flags, section table: `code`, `consts`, `types`, `functions`, `exception tables`, `ref bitmaps`, `debug line table` (bytecode offset -> source span), `inline-cache hints` (optional, from a previous run's profile), `osr map`, `signature`. Persistence of profile data lets a warmed process re-start with tier decisions pre-seeded (CPython has no such cache; HotSpot's CDS/AppCDS and .NET ReadyToRun/Tiered PGO are the precedents).

---

# 21. INLINE CACHES, TYPE FEEDBACK & QUICKENING

## 21.1 Inline Cache States

Each dynamic-dispatch site (`GETFIELD`/`SETFIELD`, `CALL_INDIR`, `CALL_METHOD`, `LOAD_GLOBAL`, polymorphic arithmetic in `$inptreval` code) owns a cache slot. State machine (per site; transitions are single-writer by the owning worker, readers lock-free):

| State | Contents | Hit cost | Transition |
| :--- | :--- | :--- | :--- |
| `UNINIT` | empty | miss | first execution -> `MONO` |
| `MONO` | `(shape/type id, layout epoch) -> target` | 1 compare + 1 load | second shape -> `POLY` |
| `POLY` | up to `4` entries (`__vm_icache__` configures width and slot count) | linear scan of <= 4 | fifth shape -> `MEGA` |
| `MEGA` | global hash cache keyed `(shape, name)` | hash probe `~10-20 ns` | stays |

Invalidation is **epoch-based**: every type layout carries an epoch; a layout change (REPL redefinition of a `$struct`/`$cls`, Section 23.3) bumps the epoch, and cache entries compare the stored epoch lazily on use. Readers never lock; the stale entry simply misses and refills.

## 21.2 Type Feedback Records

Beyond caches, each *profiled* site records: observed operand kinds bitset (`i64`, `f64`, `ref`, `str`, ...), observed shape ids (top 4), branch taken/not-taken counts (saturating `u16`), call-target histograms (top 4), loop trip-count histogram buckets (`1`, `2-8`, `9-64`, `65+`), and "never executed" flags. Records live in a per-function *feedback vector* in `$tier2_dram` (`~16-64 B` per site) and are the sole input of Tier-3 speculation (Section 22.4). Sampling: Tier 1 updates counters on every execution; once a function is `> 10x` its tier-2 threshold the counters switch to 1-in-8 sampling to cap overhead (`< 3%`).

## 21.3 Quickening

On first execution of a generic opcode the handler may *rewrite itself in place* (single-writer, word-sized store) to a specialized opcode when feedback is stable: `ADD_I64` (generic dynamic add in `$inptreval` code) -> `ADD_I64_CHK` -> `ADD_F64`; `GETFIELD` -> `GETFIELD_MONO_SLOT`; `LOAD_GLOBAL` -> `LOAD_GLOBAL_CONST`. A guard failure *de-quickens* the instruction (rewrites the generic opcode back) and bumps the site's failure counter; three failures in a window of 1000 executions pin the site generic (`MEGA`). Quickening is why Tier 1 reaches `3-5` cycles per simple op without a JIT.

## 21.4 Superinstructions

Profile-selected fusions, emitted by the *peephole* stage at Tier-1 compile time or by quickening: `CMP_LT_I64_JMP` (compare + branch), `LOAD_MEM_ADD_I64`, `LOAD_CONST_MUL_F64`, `MOVE_RET`, `GETFIELD_CALL_METHOD`. Fusions never cross a safepoint, a branch target or an `OSR_ENTRY` marker, so OSR and debugger breakpoints (which bind to unfused bytecode offsets, Section 25) stay exact.

---

# 22. JIT COMPILATION PIPELINE IN DETAIL

## 22.1 Compile Queue and Scheduling

- Triggers (`$intr` tier-up counters, Section 18) enqueue a *compile request* `(code object id, tier, OSR entry or whole-function, feedback snapshot)` onto a priority queue ordered by `heat / estimated compile cost` (hot, cheap first; Tier-2 requests outrank Tier-3). Duplicate requests coalesce; a function with an in-flight compile is not re-queued.
- Compilation runs on **background JIT workers** (default `max(1, cores/4)` Tier-3 workers and `1` Tier-2 worker; configurable); they never run on the executing routine's worker. The requester continues in the lower tier and picks up the new entry through an atomic swap of the function's *entry-point cell* (single `u64` store, release; callers load with acquire).
- **Compile budget**: Tier-2 `< 0.1 ms/function` target (`< 1 ms` hard); Tier-3 `1-10 ms` typical, hard cap `250 ms` or `32 MiB` of compiler heap; exceeding the cap abandons the compile (`ERR_INTERP_JIT_COMPILE_FAILED`, function marked `no-tier3` for a backoff window, execution continues in Tier 2).
- Back-pressure: when the queue is longer than `4 x workers` the lowest-priority requests are dropped (re-armed by later counter overflows); the token-bucket rate limiter (Section 18.4) throttles JIT CPU to `jit_cpu_pct` (default `25%` of a core on shared hosts).

## 22.2 Tier-2 Template (Copy-and-Patch) JIT Details

- **Stencils**: for each bytecode opcode, an ahead-of-time compiled machine-code fragment with *holes* (relocations) for the register offsets, immediates, constant-pool slots and the continuation address. The stencil library is generated at build time for each target (x86-64, AArch64) from the engine's own handlers by the compilation engine ([`compilation-engine.md`](compilation-engine.md)); it is embedded `$rodata` (`~200-400 KiB` per target).
- **Emission**: copy the stencil bytes, patch the holes (`memcpy` + a few stores), emit the next stencil directly after (fallthrough, no jump when the successor is the next opcode). Branches are patched after the whole function is laid out (`O(code size)`).
- **Calling convention**: Tier-2 code keeps `v`-registers in the VM frame (memory) except for 4-6 hot loop-carried values pinned to callee-saved machine registers by a trivial linear-scan over the loop; this keeps OSR transitions cheap (Section 22.6).
- **Performance**: `1.5x`-`4x` over Tier 1, `~2x`-`3x` slower than Tier 3 on numeric loops.

## 22.3 Tier-3 Sea-of-Nodes IR

| Aspect | Specification |
| :--- | :--- |
| IR | graph of *nodes* (values, effects, control) with explicit effect and control edges; floating nodes scheduled late (global code motion); SSA by construction |
| Node families | `Const`, `Param`, `Phi`, arithmetic/logic (typed), `Load`/`Store` (with alias class, tier tag), `Call` (direct/indirect/inlined), `Guard` (with deopt id), `LoopHeader`/`LoopExit`, `Safepoint`, `AllocNew` (virtual until escape), `MemBarrier`, `VectorOp`, `Intrinsic` |
| Pipeline | build graph from bytecode + feedback -> inlining -> escape analysis -> type specialization -> loop opts (LICM, unrolling by trip-count feedback, strength reduction, range-check elimination) -> auto-vectorization -> GVN/CSE -> dead-code elimination -> scheduling -> instruction selection (pattern DAG) -> linear-scan or graph-coloring register allocation -> emission + deopt metadata |
| Inlining heuristics | budget `$inlining_depth` (default `4`), callee bytecode size `<= 35` bytes always inline if hot, `<= 325` bytes if call-site frequency high (HotSpot `MaxInlineSize`/`FreqInlineSize` precedent); recursive inlining depth `1`; never inline across `$async` boundaries or `$yield` points |
| Speculation inputs | the feedback vector (Section 21.2); every speculation is guarded (`Guard` node) with a deopt id |
| Vectorization | countable loops with no loop-carried dependence after alias analysis; width selection AVX2/AVX-512 (x86-64, `vzeroupper` discipline), NEON/SVE2 (AArch64; vector-length agnostic loops for SVE); reductions only when the operation is associative under the active `float_mode` (otherwise fast-math-free, order-preserving partial reductions are not used, preserving bitwise results across tiers; see Section 26.2) |
| Output | position-dependent code in the executable code region with embedded constants (relocated via the code region's own relocation table) |

## 22.4 Optimization Catalogue (Tier 3)

| Optimization | Preconditions | Deopt interaction |
| :--- | :--- | :--- |
| Type-feedback specialization (monomorphic inlining) | `MONO` cache or single dominant target | guard on shape/target; deopt `class_check` |
| Polymorphic inlining (up to 2-4 targets) | `POLY` with top-2 cover `>= 90%` | final guard -> deopt or megamorphic call |
| Escape analysis + scalar replacement | allocation does not escape (flow-insensitive + control-sensitive) | virtual object *rematerialized* at deopt from scope descriptor |
| Lock/`$defer` elision | non-escaping resources | none |
| Loop-invariant code motion, strength reduction | pure expressions | none |
| Range-check elimination | induction variable bounds proven from loop guards | guard `range_check` hoisted before the loop |
| Null/bounds-check elimination via dominance | dominating check | none |
| Auto-vectorization | Section 22.3 | alignment peel guards; fallback scalar loop |
| `$stmac` transition table lowering | machine with static transition set | none |
| Pipeline loop fusion (Section 10.2) | stages without cross-stage side effects, no `$latch` observers | deopt reverts to unfused staged execution |
| Dead-code/unreachable-branch elimination | branch never taken in feedback | `unstable_if` guard |
| Constant folding with `$comptime` values | compile-time constants | none |
| Bounds-check/`$vmem` epoch check hoisting | single pinned epoch across the loop (epoch re-validated at safepoints) | stale epoch -> `StaleAddrRefError` `E8301` path (not deopt) |

## 22.5 Deoptimization Reasons and Frame Metadata

| Deopt reason | Raised by | Action after deopt |
| :--- | :--- | :--- |
| `class_check` / `type_check` | shape/type guard failure | de-quicken cache, record failure, maybe recompile with wider feedback |
| `null_check` | `GUARD_NONNULL` | resume in Tier 1 where the *non-optional* error is raised with exact source span |
| `range_check` | bounds guard | resume, raise `E0401`-class index error at the right statement |
| `overflow` | arithmetic guard in checked profiles | resume, raise overflow trap |
| `unstable_if` | branch assumed untaken | recompile with the branch included |
| `unreached` / `uncommon_trap` | code marked unreachable by feedback | recompile |
| `osr_unsupported` | loop shape not OSR-safe | stay in current tier, `ERR_INTERP_OSR_UNSUPPORTED` logged |
| `layout_epoch` | `$struct`/`$cls` redefinition (REPL) | invalidate dependents (Section 23.3) |
| `debugger` | breakpoint armed in this function | force Tier 1 (Section 25) |
| `deopt_storm` | `> 20` deopts of one function in 10 s | pin to Tier 2, log `ERR_INTERP_DEOPT_STORM` |

Each guard has a **scope descriptor**: `(bytecode pc, register map, expression-stack map, virtual objects to rematerialize, locks/`$defer` held)` stored compactly in the code region's metadata area. Deopt procedure: save machine state, look up the descriptor by deopt-id, allocate the Tier-1 frame, materialize each register from its machine location (register, spill slot, constant, virtual object), re-enter the interpreter at the *failing* instruction so it is re-executed generically (idempotent by construction: guards precede side effects). Frames of inlined callees are reconstructed as separate Tier-1 frames (one per inlined scope).

## 22.6 OSR Entry and Exit Details

- **Entry** (Tier 1 -> 2/3 mid-loop): the OSR block's *entry state* lists, per live register at the loop header, its machine location in the compiled loop; the transfer code reads the interpreter register window and stores/loads accordingly, then jumps to the compiled loop body. Only loop headers marked `OSR_ENTRY` are entry points; the back-edge counter triggers entry at the next back-edge safepoint.
- **Exit**: loop exits and guard failures return to Tier 1 through the deopt path; the compiled OSR block never outlives the call (it is attached to the activation, not published as a function entry).
- **Nested loops**: the outermost loop whose body contains the hot back-edge is compiled when it fits the budget, otherwise the inner loop alone; one OSR entry per loop header per tier (edge case 5 of Section 26.3).

## 22.7 Code Cache Lifecycle

| Phase | Description |
| :--- | :--- |
| Allocate | `RW` page(s) from the code region (default `$size_mb: 128`, split into *hot* (Tier 3), *warm* (Tier 2), *cold stubs* segments to keep hot code dense and reduce iTLB pressure) |
| Emit & patch | write code, relocations and metadata; no execution possible (W^X) |
| Seal | `SYNC-GATE`: `RW` -> `RX`, I-cache coherence (Section 6.2), then the entry-point cell is published |
| Live | callers jump through the entry cell; patching of direct-call sites uses *indirect-through-cell* or atomic 4/8-byte patches on aligned words (x86-64 `rel32`; AArch64 `B imm26` within +-128 MiB, trampolines beyond) under the same two-phase RW toggle for the *affected page only* |
| Not-entrant | after invalidation (deopt, redefinition, tier replacement) the entry cell is redirected to the lower tier; running activations drain at their next safepoint or are deoptimized lazily on return |
| Reclaim (sweeper) | an epoch-based sweeper frees *not-entrant* code once no activation (stack scan at safepoints) references it; compaction of the code region is optional and only applied to cold segments |
| Full cache | `ERR_INTERP_CODECACHE_FULL`: sweeper runs aggressively, Tier-3 compiles pause, execution continues in lower tiers; never aborts the program |

Code-region allocations are `$vmem` objects: the code cache lives in `$tier2_dram`, pinned (not relocatable by `__stackpointer__`) because machine code embeds absolute addresses; the *metadata* (scope descriptors, debug info, ICs) is relocatable and referenced by logical `$vmem` coordinates.

---

# 23. REPL, DYNAMIC EVALUATION SEMANTICS & SANDBOX

## 23.1 Evaluation Units

| Unit | Entry | Scope | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Expression | `$inptreval("expr")` / `Session::eval` | session scope (or explicit `context`) | `Result[Value, InterpError]` | parse -> check -> lower -> run in the lowest tier; type of the value known at runtime (`Value` carries a type descriptor) |
| Statement block | `$inptrexec('''...''')` / `Session::exec` | session scope; declarations persist | `Result[$void, InterpError]` | may define `$struct`/`$fn`/`$cls`/`$enum`/`$stmac`; each `$inptrexec` is one *compilation unit* |
| Module | `Session::load_module(path)` | new module namespace | `Result[ModuleId, InterpError]` | resolves `$import`, verifies (Section 20) |
| REPL line | REPL loop | session scope | printed value | incomplete input is *buffered* (balanced-brace/triple-quote/`$` continuation detection); `Enter` on a balanced line evaluates |

Typed destinations: `int64 result = $inptreval("40 + 2");` is shorthand for evaluating and *coercing* the `Value` to the destination type with `?` semantics: a `Result::Err` or a type mismatch (`ERR_INTERP_TYPE_MISMATCH`) propagates to the enclosing `Result`-returning function, or becomes a `$panic` in a `$void` context. The explicit, always-valid spelling is `$var: Result[int64, InterpError] r <- $inptreval("40 + 2");`.

> **PENDING CONVENTION (R2-B5-04)**: the destination-type coercion of `$inptreval("...")` (implicit `?`) and the explicit `Result` form above are proposed; the core conventions only define the compile-time `$inptreval <const-expr>`.

## 23.2 Session State

A `Session` owns: the symbol table (module -> name -> binding), the type environment, the *definition history* (monotonic version counter per name), a history ring (`history_size` default `1000`), sandbox limits, the feedback vectors, and an arena in `$vmem`. Sessions are isolated (separate `task_namespace_id` tenants of the host `$vmem`, `E8310`); two sessions never share mutable bindings unless a `$chan` is explicitly connected.

## 23.3 Redefinition Semantics

| Redefinition | Behaviour |
| :--- | :--- |
| New binding for an existing `$var` | rebinds (new definition version); old value dropped (`$drop` runs) |
| `$fn` with the same signature | replaces the function body; callers *already compiled* call through the entry-point cell, so Tier 2/3 callers automatically reach the new body after the cell swap; inlined copies are invalidated (deopt reason `layout_epoch`/`callee_redefined`) |
| `$fn` with a different signature | creates a new overload; no existing caller changes; conflicting ambiguity is `ERR_INTERP_REDEFINITION_CONFLICT` |
| `$struct`/`$cls`/`$enum` layout change | bumps the type epoch; *existing instances keep the old layout* and are tagged `legacy`; accessing a legacy instance with new code is an error unless a migration function was registered (`Session::register_migration(old_type, new_type, migrate_fn)`) |
| `$stmac` redefinition | allowed only when the machine is stopped (`hlt`); active state structs are migrated by name when compatible |
| `$const` | cannot be redefined (`ERR_INTERP_REDEFINITION_CONFLICT`) |

Dependency tracking: each compiled function records the definition versions it depends on; a redefinition marks dependents *not-entrant* (Section 22.7) and they re-tier from Tier 1. Cost `O(dependents)`.

## 23.4 REPL Meta-Commands

The meta-command prefix is `:` at the start of a line (never valid Vetra at statement start). These are REPL front-end commands, not language constructs:

| Command | Effect | Execution class |
| :--- | :--- | :--- |
| `:help [cmd]` | list commands | COMPUTE |
| `:type <expr>` | print static type without evaluating | COMPUTE |
| `:ast <expr>` / `:bc <fn>` / `:ir <fn>` | dump per-function working data (or the recovered `RAST` of the unit) / bytecode / Tier-3 IR (after the last compile) | COMPUTE |
| `:tier <fn>` / `:tier <fn> 0..3` | show / pin a function's tier (pinning disables auto tier-up for it) | ASYNC for 2/3 |
| `:jit on\|off`, `:osr on\|off`, `:specialize on\|off` | session toggles of tiers/features | COMPUTE |
| `:time <expr>` | evaluate and print wall/CPU time, tier mix, GC/alloc counters | ASYNC |
| `:mem` | session memory (per `$tier`), code-cache usage, IC states | COMPUTE |
| `:load <file>` / `:save <file>` | load a module / persist session definitions as a `.vmar` + source | ASYNC |
| `:reset` | drop the session state (keeps limits) | ASYNC |
| `:history [n]`, `:!n` | replay history | COMPUTE |
| `:sandbox` | print effective sandbox limits | COMPUTE |
| `:quit` | end the session; flushes the checkpoint slot if enabled | ASYNC |

## 23.5 Sandbox Enforcement (`$sandbox`)

The `$interp` directive's `$sandbox` block is *enforced*, not advisory:

| Key | Enforcement | Violation |
| :--- | :--- | :--- |
| `$max_memory_mb` | allocation accounting at the allocator hook (per-session arena + heap objects) | `ERR_INTERP_MEMORY_LIMIT` (evaluation aborted, session survives) |
| `$timeout_ms` | per-evaluation wall budget checked at safepoints (back-edges and calls) and by the rate limiter; a hung native call is interrupted via the foreign bridge cancellation hook | `ERR_INTERP_TIMEOUT` |
| `$allow_io` | capability set: `fs`, `net`, `process`, `ffi`, `env`; the flag `true` means *all granted to the session's host capabilities*, finer lists `["fs:read:/data"]` narrow them | `ERR_INTERP_SANDBOX_VIOLATION` (names the capability) |
| `max_steps` (optional) | abstract step budget (bytecodes retired) | `ERR_INTERP_TIMEOUT` |
| `max_stack_frames` | frame count | `ERR_INTERP_STACK_DEPTH` |
| `allow_foreign` | `$translate` snippet compilation (Section 11.1) allowed or not | `ERR_INTERP_FOREIGN_SNIPPET` |

Untrusted code evaluation additionally runs with *reduced JIT trust*: no Tier-3 (fewer speculative compiled primitives), constant blinding on (Section 25.2), no `$translate`, and the session's `$vmem` namespace carries no `$tier1_secure_sram` capability.

## 23.6 Error Handling in the REPL

Any `InterpError` leaves the session consistent: partially defined declarations of a failed `$inptrexec` are *rolled back atomically* (definitions are staged in a scratch namespace and merged on success). A `$panic` inside evaluated code is caught at the session boundary, printed with the `error_id` string and stack (source spans via the bytecode line table) and does not terminate the process unless `--panic-exits` is set. The REPL prints errors as the same structured diagnostics the compiler produces (`E####` code, primary span, fix-it).

---

# 24. INTERPRETER/JIT API REFERENCE & `InterpError`

Module path `$std::interpreter` (`$std::compiler` for the AOT entry points); the directive blocks of Sections 2-6 are declarative front-ends for the same API.

## 24.1 Types

```vetra
$enum: TierKind    : u8 { Ast = 0, Bytecode = 1, BaselineJit = 2, OptimizingJit = 3 }
$enum: EvalMode    : u8 { AstOnly = 0, BytecodeOnly = 1, BaselineJit = 2, Tiered = 3 }

$struct: SandboxLimits {
    u32 max_memory_mb;          # default 512
    u32 timeout_ms;             # default 1000 per evaluation
    u64 max_steps;              # 0 = unlimited
    u32 max_stack_frames;       # default 1_000_000
    $list[str] capabilities;    # e.g. ["fs:read:/data", "net:connect:*.example.org:443"]
    bool allow_foreign;
}

$struct: SessionConfig {
    EvalMode mode;              # $mode
    u8  default_tier;           # $default_tier
    u32 jit_threshold;          # $jit_threshold (session override of $t1_to_t2)
    SandboxLimits sandbox;
    u32 history_size;
}

$struct: TierStats { u64 tier0_evals; u64 tier1_instr; u64 tier2_compiles; u64 tier3_compiles; u64 deopts; u64 osr_entries; u64 code_cache_bytes; }

@error_band("E9460..E9499")
$enum: InterpError : u16 {
    ERR_INTERP_PARSE_FAILED,             # E9460
    ERR_INTERP_TYPE_MISMATCH,            # E9461 result/destination or operand kind mismatch
    ERR_INTERP_UNDEFINED_SYMBOL,         # E9462 (only when __par_dep__ lookahead cannot resolve it)
    ERR_INTERP_SANDBOX_VIOLATION,        # E9463 payload: capability name
    ERR_INTERP_TIMEOUT,                  # E9464 wall budget or max_steps
    ERR_INTERP_MEMORY_LIMIT,             # E9465
    ERR_INTERP_STACK_DEPTH,              # E9466
    ERR_INTERP_BYTECODE_VERIFY,          # E9467 payload: check name, function, pc
    ERR_INTERP_JIT_COMPILE_FAILED,       # E9468 compile abandoned (budget, unsupported construct); execution continues in the lower tier
    ERR_INTERP_CODECACHE_FULL,           # E9469 degrade-level, never fatal
    ERR_INTERP_WX_VIOLATION,             # E9470 an attempt to make a page W and X at once (engine bug / attack); fatal to the session
    ERR_INTERP_DEOPT_STORM,              # E9471 degrade-level
    ERR_INTERP_OSR_UNSUPPORTED,          # E9472 degrade-level
    ERR_INTERP_ICACHE_SYNC_FAILED,       # E9473 the platform cache-maintenance call failed; code not published
    ERR_INTERP_FOREIGN_SNIPPET,          # E9474 $translate snippet compile/run failure or disallowed
    ERR_INTERP_REDEFINITION_CONFLICT,    # E9475
    ERR_INTERP_SEED_TARGET_UNSUPPORTED,  # E9476 stage-0 seeding for an architecture without a back-end module
    ERR_INTERP_TRAP                      # E9477 illegal opcode, div0, overflow, stack corruption (payload: reason code)
}
```

> **PENDING CONVENTION (R2-B5-05)**: the slot `E9460..E9499` (TOOLCHAIN growth range; `E9440..E9459` is `ExecEngineError`, `E9400..E9439` is `DebugError`) must be added to the enum-slot table of `error-handling-and-diagnostics.md` Section 8.12 by the registry post-pass.

## 24.2 `Session`

Thread-safety: a `Session` is owned by one routine; `eval_async`/`exec_async` may be called from any routine (requests are serialized on the session's lock-free ring, FIFO per caller). Allocation: evaluator arena in `$tier2_dram`, flushed per evaluation (Section 17 item 1).

```vetra
$cls: "Session" {
    $static $mtd:"new"(SessionConfig cfg) -> Session;                                            # COMPUTE, O(1)
    $mtd:"eval_async"(str source) -> $handle[Result[Value, InterpError]];             # ASYNC
    $mtd:"eval_in"(str source, &$dict[str, Value] ctx) -> $handle[Result[Value, InterpError]];
    $mtd:"exec_async"(str source) -> $handle[Result[$void, InterpError]];
    $mtd:"load_module"(str path) -> $handle[Result[ModuleId, InterpError]];
    $mtd:"call"(str fn_path, $list[Value] args) -> $handle[Result[Value, InterpError]];
    $mtd:"tier_of"(str fn_path) -> Option[TierKind];                                      # COMPUTE
    $mtd:"pin_tier"(str fn_path, TierKind t) -> Result[$void, InterpError];
    $mtd:"stats"() -> TierStats;                                                            # COMPUTE, wait-free snapshot
    $mtd:"checkpoint"() -> $handle[Result[$void, InterpError]];                             # ISA-neutral OSR-map snapshot (Section 17 item 6)
    $mtd:"reset"() -> $handle[Result[$void, InterpError]];
}
```

| Method | Complexity | Class | Errors |
| :--- | :--- | :--- | :--- |
| `eval_async` | parse `O(n)`, check `O(n log n)`, run bounded by sandbox | `ASYNC` | `PARSE_FAILED`, `TYPE_MISMATCH`, `UNDEFINED_SYMBOL`, `TIMEOUT`, `MEMORY_LIMIT`, `TRAP` |
| `exec_async` | as above; declarations staged then merged | `ASYNC` | as above + `REDEFINITION_CONFLICT` |
| `load_module` | verifier `O(code)`; file I/O async | `ASYNC` | `BYTECODE_VERIFY`, `SANDBOX_VIOLATION` |
| `call` | call overhead `< 200 ns` Tier 1; `< 20 ns` Tier 2/3 | `ASYNC` | `TYPE_MISMATCH`, `TRAP` |
| `pin_tier` | `O(1)` (compile is async) | `COMPUTE` | `JIT_COMPILE_FAILED` reported on the later compile handle |
| `checkpoint` | `O(live registers + OSR map)` | `ASYNC`; one AEAD slot write | `MEMORY_LIMIT` |

## 24.3 Execution-Class Summary

| Class | Operations |
| :--- | :--- |
| `SYNC-GATE` (minimal) | trap/safepoint top half and OSR/deopt frame commit; W^X `RX` commit + I-cache sync; Ring-0 `__pipeline__` slot commit; constant-time zeroization of secret-bearing frames; capability/ECC trap entry; each bounded by NB-01 and IB-01..IB-05 (Sections 18.8, 18.9.1) |
| `ASYNC` | everything else: `eval`/`exec`/`load`/`call`, tier-up requests, JIT compilation, code sweeping, verifier runs, checkpointing, `.vmar` I/O |
| `COMPUTE` | `tier_of`, `stats`, `:type`/`:ast`/`:bc`, bytecode dispatch inside one fiber between safepoints |

---

# 25. SECURITY HARDENING, DEBUGGER & `$vmem` INTERACTION

## 25.1 Threat Model for Generated Code

| Threat | Mitigation |
| :--- | :--- |
| Code injection via writable+executable pages | strict W^X (Section 6.1); `ERR_INTERP_WX_VIOLATION` on any attempt; separate RW and RX *mappings* of the same physical pages are **not** used (dual-mapping avoided on platforms where `MAP_JIT`/`pthread_jit_write_protect_np` suffices) |
| JIT spraying / constant smuggling | immediate **constant blinding** (XOR with per-function random key) for untrusted-source code when `jit_harden: true` (default for `$inptreval` of untrusted input); code layout randomization (random inter-function padding `0..4 KiB`, random stencil ordering within a function) |
| Spectre-v1/v2 style leaks | `lfence`-free by default; masked index arithmetic for bounds checks on untrusted evaluation (`index & mask` after `GUARD_RANGE`); retpoline-style indirect-call thunks (x86-64) or `BTI`+`CSDB` (AArch64) when `jit_harden: true` |
| Control-flow hijack | CET/IBT `endbr64` at indirect targets (x86-64), BTI landing pads (AArch64); shadow stack friendly (no non-`call`/`ret` stack pivoting; deopt uses explicit frame rewriting) |
| Type confusion from wrong speculation | every speculation is a guard; the verifier prevents forged type tags in `.vmar`; Tier-3 assumes only what the feedback vector (engine-written) says |
| Bytecode tampering | verifier + SHA-256/signature (Section 20) |
| Secret leakage via inline caches / deopt frames | `$tier1_secure_sram` values are never cached in ICs; secret-bearing frames are zeroized on pop and on deopt (constant-time zeroization `SYNC-GATE`) |
| Resource exhaustion | sandbox budgets (Section 23.5), code-cache cap, compile budget (Section 22.1) |

## 25.2 Interaction with the Debug Engine

Per [`debug-engine.md`](debug-engine.md): attaching a debugger forces the *affected functions* to Tier 1 (deopt reason `debugger`); breakpoints bind to **unfused** bytecode offsets (superinstructions are split on demand, Section 21.4) and are re-bound after any re-tier-up; `$inptreval` expressions typed by the debugger run in Tier 0/1 in *pure mode* (no side effects). JIT code regions are registered with the debugger (`jit:<id>` modules with the bytecode-offset map, inlining tree and scope descriptors) so stack traces show inlined frames. Debugger writes to registers during a stop are applied to the Tier-1 frame; a stopped Tier-2/3 frame is first deoptimized.

## 25.3 `$vmem` and Relocation Interaction

Compiled code never embeds physical addresses. Loads/stores take *logical `$vmem` coordinates* and go through the handle-resolution fast path (`__addr_trans_table__` lookup with a one-entry per-site cache keyed by epoch; `~1 ns` on hit). Loop-invariant resolution is hoisted per safepoint interval (Section 22.4); a relocation epoch change observed at the next safepoint refreshes the cached resolutions. The JIT code region itself is pinned (not relocated); everything *data-like* it references is not.

---

# 26. REFERENCE SUPPLEMENT: VM CONTRACTS, TIERING GUARANTEES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 26.1 Cross-Language Parity Matrix

| Capability | C | C++ | Python (CPython 3.13) | Rust | Java (HotSpot) | JavaScript (V8) | Vetra interpreter engine |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Execution model | native | native | adaptive bytecode interpreter (+ experimental copy-and-patch JIT, PEP 744) | native (+ Miri interpreter) | bytecode + tiered JIT | Ignition -> Sparkplug -> Maglev -> TurboFan | Tier 0 VBF interpreter, Tier 1 bytecode, Tier 2 copy-and-patch, Tier 3 sea-of-nodes, OSR |
| Dispatch | n/a | n/a | computed goto | n/a | template interpreter | bytecode handlers (CSA/Torque) | direct-threaded with inline caches (`__vm_icache__`) |
| Tier-up trigger | n/a | n/a | specialization warm-up counters (a few executions per site) | n/a | `Tier3InvocationThreshold=200`, `Tier4InvocationThreshold=5000`, back-edge `Tier4BackEdgeThreshold=40000` | budget-based interrupt | `__vm_tierup__` (`1000` / `10000`) + `ExecutionHeat` |
| Deoptimization | n/a | n/a | specialization miss (de-quicken) | n/a | uncommon traps | deopt (bailout) | OSR safepoint deopt table (`__vm_osr_map__`), scope descriptors |
| OSR | n/a | n/a | none | n/a | yes | yes | yes (Section 22.6) |
| Garbage collection | none | none | refcount + cycle GC | none (ownership) | generational GC | generational GC | ownership + `$gc` safe-points for managed regions |
| REPL | `cling`-like | `cling` | `python -i` / `code` | `evcxr` | `jshell` | Node REPL | interpreter REPL with `$vmem`-backed session state |
| Dynamic eval | none | `cling`/ORC `LLJIT` | `eval`/`exec`/`compile` | `evcxr` | `javax.script`, `jshell` API | `eval` / `new Function` | `$inptreval` / `$inptrexec` with enforced sandbox |
| Embedding API | n/a | n/a | C API | `pyo3`-like | JNI/JVMTI | V8 embedder API | polyglot bridge via `$translate` (see [`translational-engine.md`](translational-engine.md)), `Session` API (Section 24) |
| Code cache persistence | n/a | n/a | `.pyc` (bytecode only) | n/a | CDS / AppCDS | code cache (snapshot) | `.vmar` with optional profile section |
| GIL | n/a | n/a | yes (3.13 free-threaded build optional) | n/a | none | none (per isolate) | Not provided: no GIL; each routine has its own interpreter state |
| JIT W^X handling | n/a | n/a | `mprotect` | n/a | `MAP_JIT` on macOS | `MAP_JIT` / `pthread_jit_write_protect_np` | Section 6.1 |

Other precedents informing the design: PyPy (tracing JIT with deopt via guards and resume data), LuaJIT (trace compiler, `DYNASM` stencils), JavaScriptCore (LLInt -> Baseline -> DFG -> FTL), .NET (tiered compilation Tier0 -> Tier1 with OSR since .NET 7 and dynamic PGO), GraalVM Truffle (AST interpreter specialization + partial evaluation; Vetra's Tier 0 is analogous but without partial evaluation), wasmtime/Cranelift (copy-and-patch alternatives rejected for Tier 3 because sea-of-nodes gives better GVN/LICM), CPython 3.13 tier-2 uop optimizer (similar to Tier 1 superinstructions + trace-style specialization).

## 26.2 Contracts

| Property | Guarantee |
| :--- | :--- |
| Semantic equivalence | All tiers MUST produce bit-identical observable results (including floating-point rounding mode, `NaN` payload propagation: the payload of the *first operand that is a NaN* is propagated and quieted, matching x86 SSE/AArch64 default-NaN rules after canonicalization by the `float_mode` setting; and integer overflow behavior per profile) |
| Safepoints | Polled at loop back-edges and calls; maximum time between polls is bounded (configurable, default 1 ms of work); a runaway native/foreign call is bounded by `$timeout_ms` |
| Tier-up | Never blocks the executing routine; compilation happens on a background worker and the entry point is swapped atomically |
| Deopt | Reconstructs the Tier-1 frame from the OSR map exactly; no state is lost, including pending `$defer` blocks |
| Inline-cache invalidation | Triggered by type-layout changes; invalidation is epoch-based (readers never lock) |
| Memory | Bytecode and JIT code live in a W^X-managed region; pages are never simultaneously writable and executable |
| Thread-safety | Interpreter state is per-routine; shared heap objects follow the ownership rules in [`memory-safety.md`](memory-safety.md) |
| Determinism | for a fixed input and `float_mode`, results are tier-independent; tier *timing* is not deterministic unless `deterministic_tiering` is configured in tests (tier-up by invocation count only, compile completion awaited synchronously in test harnesses) |
| Failure containment | any `InterpError` other than `ERR_INTERP_WX_VIOLATION` leaves the session usable |

## 26.3 Edge Cases

1. **Stack depth**: bytecode frames are heap-allocated segments; exceeding the configured depth raises a recoverable `ERR_INTERP_STACK_DEPTH`, not a native stack overflow.
2. **Integer overflow**: checked in debug profiles (panic), wrapping only through explicit wrapping operators.
3. **Float determinism across tiers**: fused multiply-add is only used in a tier if the others are guaranteed to fuse identically, otherwise it is disabled; reductions are never reassociated by the vectorizer (Section 22.3).
4. **Self-modifying code / `eval`-like paths**: compiled code is invalidated and the cache flushed with the required instruction-cache barrier per architecture (`ISB`/`IC IVAU` on AArch64).
5. **Recursion in JIT-compiled code during OSR**: handled by compiling an OSR entry per loop header only once per tier.
6. **Debugger attach**: forces Tier-1 for the affected functions so breakpoints map to bytecode offsets.
7. **Redefinition during execution**: running activations of the old definition continue with the old code until return (their code is retained until the sweeper proves no references, Section 22.7); new calls see the new definition.
8. **Exception unwinding through JIT frames**: the unwinder uses the code region's registered unwind info (CFI/`.pdata`-equivalent) emitted per compiled function; inlined frames are expanded through scope descriptors so `$defer`/`$drop` run in the right order.
9. **Signals/interrupts during `RW` patch windows**: patch windows are per-page and signal-safe (only the thread holding the patch lock writes; other threads cannot execute the page being patched because the page is `RW` (non-executable) only for sealed-new or not-entrant code, never for live code).
10. **Fork in the host process**: the code region is `MADV_DONTFORK` for the child unless `fork_jit: copy` is set (the child restarts in Tier 1 by default).
11. **GPU deopt**: kernels are not re-entered mid-flight; a deopt flag read after kernel completion triggers re-execution via the fallback path (Section 12 matrix).
12. **`$inptreval` inside a `$comptime` context**: not allowed (compile-time `$inptreval` is a different construct); runtime `$inptreval(...)` in a `$comptime $fn` is a compile error.

## 26.4 Pure-Vetra Examples

```vetra
$fn:"fib"(uint64 n) -> uint64 {
    if (n < 2) { $ret n; }
    $ret fib(n - 1) + fib(n - 2);
}

$test: "tier_equivalence_fib" {
    uint64 cold = fib(25);              # runs in Tier-1
    warm_up(fib, iterations <- 100000); # forces Tier-2/3 compilation
    uint64 hot = fib(25);               # runs in JIT-compiled tier
    assert_exact(cold == hot);
}
```

```vetra
# A sandboxed evaluation service: untrusted expressions, budgets enforced, session survives errors.
$async $fn:"evaluate_untrusted"(&mut Session s, str expr) -> Result[f64, InterpError] {
    $var: $handle[Result[Value, InterpError]] h <- s.eval_async(expr);
    $match await h {
        Result::Ok(v)  => { $ret Result::Ok(v.as_f64()?); }
        Result::Err(e) => {
            if (e == InterpError::ERR_INTERP_TIMEOUT || e == InterpError::ERR_INTERP_MEMORY_LIMIT) {
                log("rejected untrusted expression: ", e.error_id());    # session remains usable
            }
            $ret Result::Err(e);
        }
    }
}

$test: "sandbox_timeout_leaves_session_usable" {
    $var: Session s <- Session::new(SessionConfig {
        mode: EvalMode::Tiered, default_tier: 0, jit_threshold: 1000, history_size: 100,
        sandbox: SandboxLimits { max_memory_mb: 64, timeout_ms: 50, max_steps: 0, max_stack_frames: 100000, capabilities: [], allow_foreign: false }
    });
    $var: Result[Value, InterpError] r1 <- await s.eval_async("loop { }");
    assert_true(r1.err() == Option::Some(InterpError::ERR_INTERP_TIMEOUT));
    $var: Result[Value, InterpError] r2 <- await s.eval_async("40 + 2");
    assert_true(r2.unwrap().as_i64() == 42);
}
```

```vetra
$bench: "tier_warmup_curve_fib30"(iterations: 20, warmup: 0) {
    # Records (time per call) over the first 200 calls: Tier0 -> Tier1 -> Tier2 -> Tier3 plateaus.
    $measure: ["first_call_ns", "p50_ns_after_warmup", "time_to_peak_ms", "deopt_count"];
    fib(30);
}
```

## 26.5 Performance, Platform & Test Guidance

- **Targets**: Tier-1 dispatch under ~5 cycles per simple bytecode; Tier-2 compile `< 0.1 ms/function`; JIT code within 1.5x of AOT `-O2` on numeric kernels after warmup; `$inptreval("40 + 2")` cold start `< 50 us` (Tier 0, no compilation); REPL line latency `< 1 ms` for definitions.
- **Platform**: W^X handled via `mprotect` (Linux), `MAP_JIT` + `pthread_jit_write_protect_np` (macOS arm64), `VirtualProtect` (Windows); AArch64 requires the cache-maintenance sequence of Section 6.2; Linux x86-64 requires nothing but a serializing instruction before the first execution of freshly written code (guaranteed by the kernel path of `mprotect`).
- **Tests**: differential testing across tiers (random programs from the grammar fuzzer, compare outputs including `NaN` payloads), deopt-storm stress tests, fuzzing the bytecode verifier (`$fuzz: "bytecode_verifier"` over `.vmar` bytes), OSR equivalence at *every* back-edge of a corpus of loops (force OSR at iteration `k` for `k in 0..N`, compare final state), sandbox escape tests (every capability key), code-cache exhaustion test, redefinition-while-running test.
- **Benchmarks**: startup latency, warmup curve (time to peak throughput), steady-state throughput, deopt recovery time, compile throughput (functions/s), REPL latency, bytecode verifier MB/s.

## 26.6 Migration Table: C / C++ / Java / Python / Rust -> Vetra

| Source idiom | Equivalent in Vetra |
| :--- | :--- |
| Python `eval("1+2")` / `exec(code, globals)` | `$inptreval("1+2")` / `$inptrexec('''code''')` in a `Session` (explicit sandbox) |
| Python `compile(src, name, "exec")` + `exec` | `Session::load_module` from source -> verified code object |
| Python `ast.parse` / `dis.dis` | `:ast` / `:bc` meta-commands |
| JavaScript `new Function(...)` | `Session::eval_in` with explicit `ctx` |
| Java `jshell` / `ScriptEngine.eval` | REPL / `Session::eval_async` |
| Java `-XX:+PrintCompilation`, `-XX:TieredStopAtLevel=1` | `:tier`, `:jit off`, `$interp { $mode: bytecode_only }` |
| Java `Compiler.disable()` / `-Xint` | `$mode: ast_only` / `bytecode_only` |
| C++ `cling` / ORC `LLJIT::addIRModule` | `Session::exec_async` with `$translate` snippets (Section 11) |
| Rust `evcxr` | Vetra REPL (compiled units, not rustc invocations) |
| `libgccjit` / LLVM `MCJIT` | not provided for user code: JIT is the engine's own tiered pipeline; AOT is the compilation engine |
| `mmap(PROT_EXEC)` hand-rolled JIT | not provided: executable memory is only created by the engine under W^X |
| CPython `sys.setswitchinterval` | not applicable (no GIL); safepoint interval via `__vm_tierup__`/engine config |

## 26.6a Sealed Code (Design Note)

When a sealing scope is on, `Session::load_module` of a sealed `.vmar` or container first passes the seal checks (framing, signature, trust, revocation, rollback; then wrap opening, decryption and plaintext hashes inside the seal agent) and only then runs the 13 verifier checks of Section 20 on the **decrypted** image; code generated inside a session (`$inptrexec`, REPL input) is local and not sealed. Redefinition of sealed modules needs a newly verified container. Decrypted bytecode lives in a protected, locked, non-dumpable region and JIT output derived from it is not persisted. With every scope off nothing changes. See [`../platform/seal/6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) Sections 1, 2 and 8 and [`../platform/seal/3-container-format.md`](../platform/seal/3-container-format.md) Section 8.1 (the `SIG` section).

## 26.6b Directory Packages in Sessions and Images

`Session::load_module(path)` (Section on the session API) and the REPL accept a **directory path**: a directory holding `vpi.vtra` loads as a directory package (the facade's export surface is bound, children are loaded in `$module` order, `$pkg_init` runs once after them); a directory without `vpi.vtra` is rejected with `ERR_PKG_VPI_NOT_A_PACKAGE`. `$import: pkg::dir` inside a snippet resolves exactly as in the compiler ([`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10). Loaded images carry no `vpi.vtra` source: the package is a `.vlib` member with an interface record and an initialisation entry, run once per session, lazily under `$lazy`. `Session` module caches are keyed by the tree hash of the package.

## 26.7 Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`translational-engine.md`](translational-engine.md) · [`regex-parser-engine.md`](regex-parser-engine.md) · [`memory-safety.md`](memory-safety.md) · [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

The interpreter and baseline JIT are the last two rows of the fallback order (doc 30 Section 8) and the interim path while an accelerator body is compiling; tier-up swaps in a lowered body at a safe point. `await` on a device-backed `$handle[T]` suspends the routine only (doc 33 Section 7); `QUERY`/poll are side-effect free. Interpreter lives at `platform/vvm/interpreter`.

Set: [`30`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
