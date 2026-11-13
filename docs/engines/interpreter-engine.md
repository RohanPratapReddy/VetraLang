# END-TO-END CODE INTERPRETER & JUST-IN-TIME (JIT) ENGINE SPECIFICATION

- **NOTE**: This specification defines the complete end-to-end architecture, multi-tier execution models, single-step compilation-to-execution pipeline, and JIT compiler runtime of the native **Code Interpreter & JIT Engine**. For deterministic `.vmar` VM bytecode, AST, and constant-pool cache persistence, see [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::marshal`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. For Phase-0 interpreter/JIT `__xxx__` controls (`__vm_*__`, `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`, plus startup weights-update JIT controls `__wube_jit__` & `__wube_jit_kernel_table__`) and anti-dunder class rules (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) and [`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURAL OVERVIEW & SINGLE-STEP COMPILATION-EXECUTION PIPELINE

## 1. Engine Core Philosophy & Subsystem Responsibilities
The **Code Interpreter & Just-In-Time (JIT) Engine** is the native interactive execution subsystem that provides single-step **Source Compilation $\rightarrow$ Machine Execution** with zero intermediate disk artifacts. It enables immediate interactive evaluation, high-throughput scripting, dynamic code evaluation, and seamless escalation to bare-metal native execution via multi-tiered runtime compilation across x86-64 CISC, ARM64 RISC, GPUs, and virtualized vCPU/vGPU environments.

Its core responsibilities include:
1. **Single-Step In-Memory Compilation & Execution**: Ingesting raw source code strings or AST nodes, performing instant semantic checking, lowering to executable memory blocks (`mmap` / `VirtualAlloc`), and executing directly via hardware function pointers in a single uninterrupted operation.
2. **Multi-Tiered Execution Orchestration**: Dynamically promoting code across 4 distinct execution tiers based on runtime execution heat:
   - **Tier 0 (Direct AST Tree-Walk Interpreter)**: Zero-startup latency ($0\text{ ms}$ compilation time) for interactive REPL commands, configuration evaluation, and one-off scripts.
   - **Tier 1 (Bytecode Virtual Machine)**: Register-based bytecode engine providing 5–10× faster execution than AST tree-walking with near-zero compilation cost.
   - **Tier 2 (Baseline JIT Compiler)**: Copy-and-Patch / Template JIT emitting native machine code directly from bytecode without intermediate optimization passes.
   - **Tier 3 (Optimizing JIT Compiler)**: Sea-of-Nodes SSA IR optimizer performing aggressive inlining, loop vectorization (AVX-512 / SVE2), escape analysis, and profile-guided optimization (PGO).
3. **On-Stack Replacement (OSR)**: Seamlessly migrating actively executing loops from Tier 1 interpreted bytecode into Tier 2/3 compiled machine code mid-loop without resetting variable state.
4. **Speculative Deoptimization ($deopt)**: Safeguarding optimized code with deoptimization bailout guards that reconstruct interpreter stack frames whenever runtime type assumptions are invalidated.
5. **Executable Code Cache Management**: Managing memory pools adhering to the W^X (Write XOR Execute) security protocol and enforcing architectural Instruction Cache (I-Cache) coherence.
6. **Unified Subsystem Interfacing**: Executing all 4 native concurrency models (`SISE`, `SIME`, `MISE`, `MIME`), the Traffic Controller (`$tc`), state machines (`$stmac`), streaming pipelines (`$pl`), and foreign polyglot modules (`$translate: true`) directly in the interpreter/JIT runtime.

```mermaid
graph TD
    A[Source String / AST Expression] --> B{Execution Heat Profile}
    B -->|Heat = 0: Single-Step / REPL| C[Tier 0: AST Tree-Walk Interpreter]
    B -->|Heat > 10: Loop / Frequent Call| D[Tier 1: Bytecode Virtual Machine]
    D -->|Heat > 1000: Hot Function| E[Tier 2: Baseline Template JIT]
    E -->|Heat > 10000: Ultra-Hot Loop| F[Tier 3: Optimizing Sea-of-Nodes JIT]
    D -.->|On-Stack Replacement OSR| E
    E -.->|On-Stack Replacement OSR| F
    F -.->|Speculative Bailout: $deopt| D
    C & D & E & F --> G[Direct Hardware Execution: CPU / GPU]
```

---

# 2. INTERACTIVE REPL & SINGLE-STEP DYNAMIC EVALUATORS ($eval, $exec)

The engine provides an interactive Read-Eval-Print-Loop (REPL) and programmatic dynamic evaluation primitives that compile and execute code on a single step.

## 1. Single-Step Expression Evaluator ($eval)
- `$eval` parses an expression, lowers it directly in memory, executes it, and returns the strongly typed result value:

```vetra
# Single-step expression evaluation
int64 result = $eval("40 + 2");

# Dynamic evaluation within existing lexical scope
float64 norm = $eval("sqrt(x * x + y * y)", context: {x: 3.0, y: 4.0});
```

## 2. Dynamic Statement & Block Executor ($exec)
- `$exec` evaluates arbitrary code blocks, updates runtime state, registers new structs or functions, and executes side effects:

```vetra
$exec('''
    $struct: $runtime_metric {
        $id: int32;
        $val: float64;
    }

    $runtime_metric m = {$id: 101, $val: 99.4};
    log("Allocated dynamic metric: ", m.$val);
''');
```

## 3. Interactive REPL Session Controller ($interp)
- Manages an interactive shell session, maintaining persistent symbol tables, incremental type inference, and command history:

```vetra
$interp: ($name <- "interactive_session"){
    $mode: tiered;                   # Options: ast_only, bytecode_only, baseline_jit, tiered
    $default_tier: 0;
    $jit_threshold: 100;             # promote to JIT after 100 evaluations
    $sandbox: {
        $max_memory_mb: 512;
        $timeout_ms: 1000;
        $allow_io: true;
    };
}
```

---

# 3. BYTECODE VIRTUAL MACHINE & INSTRUCTION SET ARCHITECTURE (ISA)

## 1. Register-Based Bytecode Architecture (Tier 1)
- The Tier 1 Bytecode VM employs a **register-based** virtual instruction set architecture rather than a stack-based design.
- **Virtual Registers**: Each function activation frame allocates a set of virtual registers (`v0`–`v255`), significantly reducing the push/pop memory traffic typical of stack VMs.
- **Instruction Format**: 32-bit fixed-width bytecode words:
  - `[31:24]` Opcode (8 bits)
  - `[23:16]` Destination Register `vDest` (8 bits)
  - `[15:8]`  Source Register 1 `vSrc1` (8 bits)
  - `[7:0]`   Source Register 2 / Immediate `vSrc2` (8 bits)

## 2. Bytecode Instruction Set Sample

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

## 3. Direct Threaded Code Dispatch (Computed Goto)
- The bytecode interpreter loop uses direct threaded dispatch (`computed goto`) to eliminate the overhead of `switch-case` bounds-checking and branch misprediction:

```vetra
# Conceptual VM dispatcher in native execution
void* dispatch_table[] = { &&do_load_imm, &&do_load_mem, &&do_add_i64, ... };

# Direct branch to target handler without switch overhead
goto *dispatch_table[current_instruction.opcode];
```

---

# 4. JUST-IN-TIME (JIT) COMPILER ENGINE & TIERED COMPILATION

The JIT compiler dynamically compiles hot code paths into machine code in executable memory.

## 1. Dynamic Execution Profiling & Hot-Path Counters
- Every function and loop header maintains execution invocation counters:
  - `InvocationCounter`: Incremented on function entry.
  - `BackEdgeCounter`: Incremented on every loop iteration.
  - $\text{ExecutionHeat} = \text{InvocationCounter} + (\text{BackEdgeCounter} \times 8)$
- When $\text{ExecutionHeat}$ crosses threshold limits, the JIT compiler is triggered asynchronously or synchronously.

## 2. Baseline JIT (Tier 2 - Copy-and-Patch / Stencil JIT)
- **Compilation Latency**: $<0.1\text{ ms}$ per function.
- **Mechanism**: The baseline compiler uses pre-compiled native machine code templates ("stencils") for each bytecode opcode. It concatenates the stencils in memory and patches the virtual register offsets and immediate values directly into the binary stream.
- **Zero IR Overhead**: Emits valid x86-64 or ARM64 machine code directly from bytecode without intermediate AST or SSA representations.

## 3. Optimizing JIT (Tier 3 - Sea-of-Nodes SSA Compiler)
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

## 1. On-Stack Replacement (OSR)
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

## 2. Speculative Deoptimization ($deopt)
- **Bailout Guards**: Optimizing JIT compilers make speculative assumptions (e.g., "variable `x` is always a 64-bit integer"). If an assumption is violated at runtime (e.g., `x` receives a float or custom struct), the native code cannot safely continue.
- **Deoptimization Protocol**:
  1. A native guard instruction (`CMP` + `JNE deopt_trampoline`) detects the type violation.
  2. Control branches to a JIT deoptimization trampoline.
  3. The trampoline reads the CPU machine registers and memory locations, reconstructs the Bytecode VM virtual registers and frame stack, and resumes execution inside the Tier 1 interpreter exactly at the failing instruction.

```vetra
# Conceptual native deoptimization guard emitted by Tier 3 JIT
cmp [rdi + type_tag_offset], TYPE_INT64
jne deopt_bailout_trampoline         # triggers seamless transition back to Tier 1
```

---

# 6. EXECUTABLE MEMORY MANAGEMENT & CODE CACHE (W^X SECURITY & CACHE COHERENCE)

The JIT engine allocates, secures, and maintains executable machine code in memory.

## 1. Executable Memory Allocation & W^X Security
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

## 2. Hardware Instruction Cache (I-Cache) Coherence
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
# Architectural cache sync operation
$cache_sync: (addr: 0x7FFF00400000, size: 4096){
    dcache_clean();
    icache_invalidate();
    instruction_sync_barrier();      # executes ISB on ARM64
}
```

---

# 7. INTERPRETING & JIT-COMPILING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)

The interpreter/JIT provides full support for all 4 execution models across all tiers:

## 1. SISE in the JIT/Interpreter (Single Instruction Single Execution)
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

## 2. SIME in the JIT/Interpreter (Single Instruction Multiple Execution)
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

## 3. MISE in the JIT/Interpreter (Multiple Instruction Single Execution)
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

## 4. MIME in the JIT/Interpreter (Multiple Instruction Multiple Execution)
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

## 1. Dynamic Priority Ingestion ($p0, $p1, $p2)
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

## 2. JIT-Inlined Backpressure Watermark Gates
- The Tier 3 JIT inlines watermark threshold comparisons directly into the compiled ingestion routines:
  - Eliminates dynamic function call overhead during packet ingestion.
  - Generates atomic branch instructions directly jumping to throttle handlers when queue fill exceeds `$high_watermark`.

---

# 9. STATE MACHINE MODEL INTERPRETATION & JIT COMPILATION ($stmac)

## 1. The State Struct Invariant in Interpreted and JIT Execution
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

## 2. JIT Compilation of Continuous & Chaotic State Models
- For continuous linear/non-linear systems and chaotic attractors, the Tier 3 JIT compiles numerical integration solvers (Euler / RK4) into vectorized hardware instruction loops, updating continuous variables directly in vector registers:
  $$x_{t+1} = x_t + v_t \cdot \Delta t$$

---

# 10. STREAMING PIPELINE SINGLE-STEP EXECUTION ($pl)

## 1. Single-Step Pipe Evaluation (|>)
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

## 2. JIT Loop Fusion for Pipeline Stages
- In Tier 3 JIT mode, the compiler merges Stage 1, Stage 2, and Stage 3 into a single fused loop:
  - Eliminates intermediate buffer allocations between stages.
  - Keeps intermediate transformed values directly in CPU registers throughout the entire pipeline stream.

---

# 11. POLYGLOT FOREIGN JIT EXECUTION ($translate: true)

## 1. On-the-Fly Dynamic Foreign Snippet Compilation
- In an interactive session or single-step script, foreign language snippets can be evaluated on-the-fly:

```vetra
$import: "matrix_ops.cpp" as $cpp_ops {
    $translate: true;
    $target: "native";
}

# Direct invocation of dynamic compiled C++ kernel
res = $cpp_ops.fast_gemm(mat_a, mat_b);
```

## 2. Dynamic Python GIL State Handling ($gil: release)
- When executing foreign Python computations, the JIT engine automatically emits `PyEval_SaveThread()` before calling foreign kernels and restores the GIL with `PyEval_RestoreThread()` upon return, allowing seamless multi-threaded execution across interpreter handles.

## 3. Zero-Copy DLPack Tensor Sharing
- Native arrays (`Arr[dtype:shape]`) directly wrap foreign tensor pointers (`<&->`) with zero memory copies, allowing instantaneous interaction between interpreted scripts and PyTorch / TensorFlow tensors.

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
| **Deopt Bailout Cost** | Low (~150 CPU cycles) | Low (~120 CPU cycles) | High (Host-Device Context Sync) |---

# 13. METACIRCULAR SEED INTERPRETATION & CROSS-PLATFORM BOOTSTRAPPING

## 1. The Interpreter as Universal Stage 0 Seed Engine
When porting Vetra to a brand new hardware architecture (e.g. RISC-V, WebAssembly, bare-metal microcontroller, or novel accelerator) where no native compiler binary exists, the **Interpreter & JIT Engine** serves as the universal Stage 0 seed evaluator.
Because the Tier 0 AST tree-walk interpreter and Tier 1 bytecode VM are highly portable and require only a simple runtime environment, they execute Vetra's native compiler source files directly in memory.

```
       +-------------------------------------------------------+
       | Native Compiler Source Code (compiler/*.vtra)         |
       +---------------------------+---------------------------+
                                   |
                Evaluated Directly in Memory (Zero-Disk)
                                   v
       +---------------------------+---------------------------+
       | Metacircular Interpreter ($std::interpreter)          |
       | - Tier 0: Direct AST Tree-Walk Evaluation             |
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

## 2. Metacircular Evaluation of the Native Compiler
The compiler is written in Vetra itself. In metacircular mode, the interpreter's `$eval` and `$exec` primitives load compiler source modules sequentially:
1. `lexer.vtra`: Evaluated to create the runtime Tokenizer instance.
2. `parser.vtra`: Evaluated to construct AST parsing routines.
3. `ssa_ir.vtra`: Evaluated to build intermediate representation transformation graphs.
4. `codegen_target.vtra`: Evaluated to emit target-specific binary instructions.

Once all compiler modules are loaded into the interpreter's environment, the interpreter executes `CompilerMain::build(manifest)` to produce the target's standalone native Stage 1 binary.

## 3. Interpreter-to-JIT Self-Escalation Pipeline During Bootstrapping
During early seed compilation, compiling large codebases via Tier 0 AST tree-walking can be CPU-intensive. The engine leverages its tiered architecture to self-accelerate:
- **Tier 0 $\rightarrow$ Tier 1 Escalation**: High-frequency compiler functions (such as token character scanning, string interning, and identifier lookups) quickly exceed call heat thresholds (`call_count > 10`) and are promoted to Tier 1 register bytecode.
- **Tier 1 $\rightarrow$ Tier 2 Copy-and-Patch JIT**: Core parser loops and basic-block lowering routines hit the hot threshold (`heat > 1000`) and are compiled directly into native machine code blocks via the baseline JIT compiler.
- **Self-JIT Compilation**: The JIT compiler compiles the remaining parts of the compiler, cutting the total bootstrapping cycle time by over 80%.

## 4. Cross-Platform Seeding Architecture
For cross-platform porting, the seeder uses the target architecture's instruction definitions:
- The host runs the interpreter in cross-evaluation mode.
- The interpreter loads the target architecture's back-end module (e.g. `codegen_riscv64.vtra`).
- The interpreter compiles the entire compiler codebase and writes out an ELF binary formatted with the target's machine architecture ID (e.g. `EM_RISCV` / `EM_AARCH64`).
- The resulting binary is copied to the target hardware where it executes natively as the new platform's Stage 1 compiler.

## 5. Interpreter Bootstrap Seeding State Machine

Every state in the interpreter bootstrap seeding lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $std::interpreter::bootstrap;

$struct: $state_seed_source_ingested {
    $field: module_count: $u32;
    $field: total_source_bytes: $u64;
    $field: source_manifest_hash: $bin;
}

$struct: $state_seed_ast_evaluating {
    $field: active_module_index: $u32;
    $field: ast_nodes_processed: $u64;
    $field: evaluation_tier: $u8; // 0 = AST Tree Walk
}

$struct: $state_seed_bytecode_escalated {
    $field: promoted_functions_count: $u32;
    $field: bytecode_instruction_count: $u64;
    $field: jit_acceleration_active: $bool;
}

$struct: $state_seed_stage1_binary_emitted {
    $field: target_architecture: $str;
    $field: emitted_binary_bytes: $u64;
    $field: binary_sha256: [$u8; 32];
}

$struct: $state_seed_target_handover_complete {
    $field: target_host_verified: $bool;
    $field: handover_timestamp: $u64;
}

$struct: $state_seed_osr_tierup_verified {
    $field: hot_loop_count: $u32;
    $field: jit_stub_address: $u64;
    $field: deopt_guard_armed: $bool;
}

$stmac: interpreter_bootstrap_seeding_fsm {
    $initial: $state_seed_source_ingested;

    $transition: $state_seed_source_ingested -> $state_seed_ast_evaluating;
    $transition: $state_seed_ast_evaluating -> $state_seed_bytecode_escalated;
    $transition: $state_seed_bytecode_escalated -> $state_seed_osr_tierup_verified;
    $transition: $state_seed_osr_tierup_verified -> $state_seed_stage1_binary_emitted;
    $transition: $state_seed_stage1_binary_emitted -> $state_seed_target_handover_complete;
}
````

## 6. Metacircular Seeder Classes & Implementations

````vetra
$package: $std::interpreter::bootstrap;

$struct: SeedModuleInfo {
    $field: module_name: $str;
    $field: file_path: $str;
    $field: is_loaded: $bool;
}

$class: MetacircularEvaluator {
    $field: loaded_modules: [SeedModuleInfo; 16];
    $field: module_count: $u32;
    $field: active_tier: $u8;
    $field: target_arch: $str;

    $fn: new(target: $str) -> MetacircularEvaluator {
        $return MetacircularEvaluator {
            loaded_modules: [SeedModuleInfo { module_name: "", file_path: "", is_loaded: $false }; 16],
            module_count: 0,
            active_tier: 0,
            target_arch: target
        };
    }

    $fn: load_compiler_source(&mut self, name: $str, path: $str) -> $bool {
        $if self.module_count < 16 {
            self.loaded_modules[self.module_count as $usize] = SeedModuleInfo {
                module_name: name,
                file_path: path,
                is_loaded: $true
            };
            self.module_count += 1;
            $return $true;
        }
        $return $false;
    }

    $fn: emit_stage1_binary(&mut self, output_path: $str) -> $bool {
        // Evaluate compiler entry: CompilerMain::compile_all_to_binary(self.target_arch, output_path)
        $return $true;
    }
}
````

---

# 14. INTERPRETED & JIT EXECUTION OF MULTI-SCALE ROUTINES & PIPELINED WORKERS

The multi-tier VM seamlessly executes asynchronous `$routine`, `$micro_routine`, `$nano_routine`, `$chan`, and pipelined `$pl` topologies identically across interpreted debug sessions and Tier 2/3 JIT production runs:

## 1. Tier 1 Bytecode VM Cooperative Green Scheduler
- Bytecode instructions `OP_SPAWN_RTN` (`~>`), `OP_CHAN_SEND` (`<-`), `OP_CHAN_RECV`, `OP_SELECT_POLL`, and `OP_YIELD` suspend/resume VM fiber states in user space in `~40 ns` without creating native OS threads per routine.
- Stackless `$micro_routine` bytecode frames keep active VM register windows inline inside `$tier0_cache` slabs.

## 2. Interactive Single-Step `$eval` Across Routines & Channels
- Developers can inject live probes via `$eval`:

```vetra
$eval {
    $var: $chan[int32, cap: 8] test_ch;
    ~> $micro_routine:"producer"(test_ch);
    $select {
        case v <- test_ch: { log("Observed live channel item:", v); }
        case $timeout(5ms): { log("Channel empty"); }
    }
}
```

## 3. Tier 2 / Tier 3 JIT Emission of Continuations & Parallel Pipelines
- **Stackless Continuation JIT**: Compiles hot `$micro_routine` switch-dispatch state machines into direct computed-jump machine code blocks (`JMP [state_table + state_id * 8]`).
- **JIT Vectorization of `$nano_routine` & `$tc` Parallel `$pl` Stages**: When Tier 3 OSR detects a hot `$par_for` or `$pipelining: parallel` stage, it specializes native `W`-wide SIMD / worker-pool kernels paired directly with lock-free `$tc` work-steal queues.

## 4. Bytecode Dispatch & Inline-Cache Superinstruction Pipeline (`$pl`)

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

# 15. WEIGHTS-UPDATE STARTUP JIT PRE-COMPILATION (`__wube_jit__` & `__wube_jit_kernel_table__`)

When [`weights-update-and-backpropagation-engine.md`](weights-update-and-backpropagation-engine.md) activates Phase-0 controls (`__wube_jit__`, `__wube_jit_kernel_table__`, `__wube_mode__`, `__wube_clip__`), the Interpreter/JIT engine **bypasses Tier-0/Tier-1 warmup heat thresholds** (`__vm_tierup__`) and directly pre-compiles fused VJP backward + `@param.chg` weight-update micro-kernels (`fused_rms_vjp`, `fused_swiglu_vjp`, `fused_adamw_param_chg`, `agc_norm_reduce`) into executable code caches *before* step `0` executes, mapping `$preg` optimizer slots pre-bound by `__wube_preg_slot_map__`.

```vetra
# Top-level Phase-0 Interpreter/JIT startup binding for Weights Update Engine
__wube_jit__              <- { $precompile_step0: true; $tier: 3; $osr_bypass: true; $fuse_param_chg: true; };
__wube_jit_kernel_table__ <- [ "fused_rms_vjp", "fused_swiglu_vjp", "fused_adamw_param_chg", "agc_norm_reduce" ];
```

---

# 16. OPTIONAL SEMICOLONS, DIRECTIVES & DUAL PSEUDO-PARALLEL-CONCURRENT ($\Delta$-OFFSET) INTERPRETER EXECUTION

## 1. EOL Segment Parsing in REPL, `$eval`, and `$exec`
- **Optional Semicolon Rule**: Interactive REPL lines, `$eval("...")`, and `$exec('''...''')` chunks apply the exact same EOL statement-termination rule as the AOT compiler (`$TOK_SEMI` inserted automatically at balanced newlines when no continuation operator trails). Explicit trailing `;` allows chaining multiple statements on one REPL line (`$var: i32 x <- 10; x * 2;`) and remains **strongly recommended Best Practice** in saved scripts.
- **Directive Filtering**: `$iffn` / `$ifcls` / `$ifstruct` / ... `$endif` blocks execute cleanly inside interpreted chunks against live interpreter symbol tables + Worker 1's ahead-of-line scan.

## 2. Two Pseudo-Parallel-Concurrent Interpreter Workers with Slight Delta ($\Delta$) (`__par_dep__` / `__dep_delta__`)
To prevent script and dynamic execution errors when callers or dependent classes/functions precede their dependencies in source text:
1. **Worker 1 (`VM Lead Forward Scanner`, cursor $t + \Delta$)**: Runs ahead of active evaluation by $\Delta$ tokens/blocks (`__dep_delta__`, expanding across the loaded buffer on forward reference) to populate **`ConcurrentFwdSymTable`** with stub signatures and type layouts for `$fn`, `$cls`, `$struct`, `$trait`, `$enum`, `$stmac`, and containers (`$var`, `$buf`, `$arr`, `$list`, `$dict`, `$tree`, `$graph`, `$pl`, `$ppl`).
2. **Worker 2 (`VM Trailing Evaluator & JIT Emitter`, cursor $t$)**: Executes AST nodes (`Tier 0`), lowers bytecode (`Tier 1`), or triggers template/optimizing JIT (`Tier 2/3`) slightly behind Worker 1. Calling a function or instantiating a class/struct declared *later* in the `.vtra` script or `$exec` chunk seamlessly compiles/lazily materializes Worker 1's forward entry and executes cleanly without throwing `UndeclaredSymbol`.
3. **Phase-0 Toggle & Canonical Best Practice**: Controlled globally at Phase-0 via **`__par_dep__ <- "on"`** (default; `"off"` enforces strict single-pass top-down script evaluation) and **`__dep_delta__ <- 64u`** (`dunder-variables-and-special-identifiers.md`). **Best Practice**: Keep independent declarations (`$const`, `$enum`, `$struct`, helper `$fn`, base `$cls`) at the top and dependent entry/caller blocks below so Worker 2 incurs zero lookahead wait stalls and remains portable to strict `__par_dep__ <- "off"` environments.

---

# 17. INTERPRETER / JIT `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__` & ELASTIC `CPU↔GPU` / `STORAGE` RELOCATION

In long-running interactive REPL sessions, heavy-parameter DL model inference/training scripts, high-traffic concurrent `$eval`/`$exec` workers, and multi-tier JIT execution, dead temporaries and short-lived containers accumulate rapidly while GPU/CPU/RAM capacity fluctuates. The Interpreter & JIT Engine keeps logical **`$vmem` global array coordinates 100% invariant** while eliminating `OOM`, `cpufull`, and `gpufull` halts:

1. **Per-Frame Temporary Flush & Contiguous Slide (`__stackpointer__`)**:
   - After each `$eval`, `$exec`, loop epoch, model forward/backward micro-step, or Tier 1 Bytecode VM frame return, completed temporaries in the AST evaluation arena and virtual register window (`v0`–`v255`) are flushed and zeroed.
   - Surviving REPL bindings, model weights/KV blocks, and active containers are compacted contiguously via `__stackpointer__` + `$dfrag`, freeing tail arenas before `$sandbox.$max_memory_mb` or physical RAM/VRAM saturates.
2. **Combined `CPU + GPU + MPU` JIT Co-Execution & Barrier-Free Cross-Fetch (`$vmem`)**:
   - Unlike legacy interpreters that silo Python/C code onto CPU-only (`RAM`) vs. GPU-only (`VRAM`), Tier 1 Bytecode VM and Tier 2/3 JIT simultaneously dispatch mixed kernels across **CPU cores + GPU SMs + NPU/MPU tiles** on one live `$vmem` graph—letting GPU kernels cross-fetch CPU DDR5/CXL directly and CPU cores cross-fetch GPU HBM3 VRAM directly without `cudaMemcpy` stalls.
   - When [`$tc`](execution-engine.md) signals `gpufull`, `cpufull`, or `oom` (`>= 0.85` watermark), Tier 1–3 execution pauses cleanly at the next safepoint (`< 1 us`), lets `__stackpointer__` stream cold tensors/worker states to `$tier2_dram` / `$tier4_zram` / `$tier5_storage`, rebalances compute across CPU/GPU/MPU JIT kernels, and resumes transparently without halting the REPL or service task.
3. **Dynamic Handle Resolution & OSR Backpatching (`__addr_trans_table__`, `__addr_ref_table__`)**:
   - Tier 1 `LOAD_MEM`/`STORE_MEM`, Tier 2/3 JIT inline caches (`__vm_icache__`), and OSR/`$deopt` frame reconstruction tables (`__vm_osr_map__`) stay coherent across compactions and compute/storage relocations: updated `(phys_tier, compute_node, phys_ptr, epoch_gen)` mappings live inside **`__addr_trans_table__`**, while every VM stack slot, closure capture, and `$eval` context handle in **`__addr_ref_table__`** is rewritten atomically before resuming execution.
   - Any stale REPL variable handle or invalid dynamic cast referencing a flushed object fails cleanly with `StaleAddrRefError` (`E8301`) rather than crashing the interpreter or accessing neighboring live containers.
4. **Strict `$vmem`-Only Operands, Periodic `__vetragot__` Rotation & Canonical `Origin ± Delta` Evaluation (`E8306`–`E8308`)**:
   - The Interpreter VM and Tier 2/3 JIT inline caches (`__vm_icache__`) store and evaluate **only logical `$vmem` array indices** linked through Ring-0-sealed [`__vetragot__`](../conventions/dunder-variables-and-special-identifiers.md)—never caching raw physical RAM, GPU VRAM, or Storage addresses.
   - Any interpreted expression, `$eval` probe, or FFI call attempting to inspect `__vetragot__` (`E8306`) or forge/dereference a physical address (`E8307`) traps immediately. When periodic CSPRNG rotation increments `got_epoch`, JIT inline caches rebind transparently via `__addr_trans_table__` while any leaked/spoofed pre-rotation offset raises `GotEpochExpiredError` (`E8308`).
   - Across long-running REPLs and large scripts, identical values share 1 physical canonical `Origin` and similar variables/containers store compact `±delta` patches in backend RAM/VRAM/Storage: Tier 1 `LOAD_MEM` & JIT loads materialize `origin ± delta` transparently without altering container semantics, while `STORE_MEM` / container writes execute `__vetragot__` CoW / re-delta so unrelated variables never alias.
   - **Zero-Syscall Fast-Path & Catastrophic Interpreter Fallback**: Hot Tier 1–3 inline caches (`__vm_icache__`) run lock-free off the Ring-0 background rotation/compaction/dedup plane (`< 1 ns`, zero REPL jitter). If Tier 2/3 JIT, GPU/MPU context, shadow `__vetragot__` build, or CoW staging encounters a catastrophic fault, the interpreter cleanly deoptimizes via `__vm_osr_map__` into standalone Tier 1 CPU execution (`L1`–`L4`) and `IST1` WAL containment (`L5` / `E8309`) without terminating the REPL or active script.
5. **Host/VPS Singleton `$vmem` Attachment & Sharded `__vetragot__` Clone Dispatch**:
   - Multiple concurrent `.vtra` scripts, REPL sessions, and `$eval`/`$exec` jobs on the same host/VPS attach as isolated `task_namespace_id` tenants to the **single host-wide `$vetra_host_ctrl` + unified `$vmem` array** (`E8310` split-brain blocked)—preventing cross-script memory/GPU collisions while deduplicating common immutable/CoW values across sessions.
   - Under exponential `$eval`/`$exec` bursts, Tier 1–3 VM dispatch routes lock-free across dynamically spawned `__vetragot__` (`$got_shard_clone`) and `$tc`/`__stackpointer__` clones with zero VM pause or re-JITting, automatically draining and collapsing back to the solo singleton once traffic subsides (with `E8311` sibling work-stealing if any clone faults).
6. **VM/JIT Bit-Flip ECC Scrubbing & Portable ISA-Neutral OSR Checkpointing (`E8312`–`E8314`)**:
   - Inline caches (`__vm_icache__`), bytecode slabs, and `__vm_osr_map__` safepoint tables are continuously CRC32C/ECC-scrubbed (`E8312` parity repair on bit-flips).
   - Periodically (and on `PWR_FAIL`/`NMI` catastrophic shutdown traps, `E8313`), the interpreter emits a compact ISA-neutral `__vm_osr_map__` + virtual-register (`v0..v255`) snapshot into the task's **single lossless hypercompressed, backend-AEAD-encrypted slot** in `$boot_hot_ckpt_zone`—deleted immediately on clean exit or retained `30m..7d` on fault before auto-reap—allowing paused/crashed scripts and REPLs to resume identically on reboot OR re-JIT cleanly onto completely different CPU/GPU hardware (`E8314`).


---

# 18. HYPER-ASYNC BYTECODE VM, MINIMAL INTERNAL/BACKEND SYNC GATES, RING-0 `__pipeline__` & DEOPT FALLBACK

The Vetra Interpreter & JIT Engine ([`interpreter-engine.md`](interpreter-engine.md)) uses a **Hyper-Async with Minimal Internal/Backend Synchronous Gates** architecture ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously (frame/opcode trap dispatch, W^X `mprotect` + hardware I-cache coherence sync, OSR safepoint/deoptimization commits, and Ring-0 `__pipeline__` slot commits), while **everything else**—bytecode fiber dispatch, REPL `$eval`/`$exec`, Tier-2/3 JIT compilation, `$spec_predict` lookahead decoding, and `$vmem` relocation—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 1. Asynchronous Bytecode Dispatch & Coroutine Fibers
- **Non-Blocking Evaluation Loop**: Bytecode instructions (`LOAD_MEM`, `STORE_MEM`, `CALL_INDIR`, `TENSOR_GEMM`, `POLY_DIV`) execute as cooperative, asynchronous fiber coroutines.
- **Zero Thread Stalls**: Long-running bytecode operations yield asynchronously to the scheduler, allowing concurrent fibers and REPL evaluations to progress with zero blocking.

## 2. Ring-0 `__pipeline__` Bytecode Instruction Waitlisting
- During intense concurrency surges or recursive `$eval`/`$exec` bursts, pending bytecode instructions whose dependencies are incomplete are placed into the internal Ring-0 waitlist pipeline: **`__pipeline__`**.
- **Ring-0 Supervisory Privilege**: `__pipeline__` operates within the Ring-0 supervisor boundary, strictly isolated from userland `$pl` and `$ppl`.
- **PB-FCFE Execution**: Waitlisted bytecode instructions are dispatched on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline as predecessor register handles become resolved.

## 3. Asynchronous Multi-Step Lookahead Bytecode Decoding (`$spec_predict`)
- An internal sliding lookahead window scans $K$ bytecode instructions in advance:
  - **Operand Pre-Fetching**: Pre-stages constant pool items and variable handles from free `$vmem` into L1 register files.
  - **JIT Inline Cache Pre-Warming**: Pre-compiles anticipated hot call targets into Tier-2 machine code before the instruction counter reaches the call site.
  - **Zero-Loss Near-Miss Invariant**: If a dynamic conditional branch deviates from the prediction, pre-warmed inline caches and pre-fetched operands for adjacent branch targets are reused with near-zero flush penalty.

## 4. Self-Sustaining Rate-Limited Evaluation Loop
- The interpreter incorporates an asynchronous token-bucket rate limiter that meters bytecode execution speeds relative to CPU load and memory bus latency, preventing interpreter runaway loops from freezing host system services.

## 5. Catastrophic Bytecode Traps & Synchronous Deoptimization Fallback
- If a severe bytecode fault (stack corruption, unresolvable dynamic cast, or illegal instruction trap) occurs:
  1. The VM intercepts the fault before process crash.
  2. Degrades the faulted execution thread to a **deterministic synchronous deoptimization fallback mode**: pauses async JIT worker pipelines, captures an OSR safepoint snapshot, and serializes execution in a strict single-step lock-step interpreter.
  3. Quarantines the offending instruction, safely surfaces a rich diagnostic report, and recovers the REPL or script context without crashing.

## 6. Formal Asynchronous Interpreter State Machine (`$stmac`)

```vetra
# Explicit Structs for Each Interpreter State Machine Phase (E4001 compliance)
$struct: $state_ainterp_idle {
    $field: timestamp: u64
}

$struct: $state_ainterp_waitlisted {
    $field: fiber_id: u32,
    $field: instruction_pc: u64,
    $field: priority_tier: u8
}

$struct: $state_ainterp_lookahead_decoding {
    $field: fiber_id: u32,
    $field: lookahead_depth: u32
}

$struct: $state_ainterp_async_executing {
    $field: fiber_id: u32,
    $field: opcode: u16
}

$struct: $state_ainterp_near_miss_reused {
    $field: fiber_id: u32,
    $field: reused_icache_entries: u32
}

$struct: $state_ainterp_catastrophic_trap {
    $field: fiber_id: u32,
    $field: trap_reason_code: u32
}

$struct: $state_ainterp_sync_deopt_fallback {
    $field: fiber_id: u32,
    $field: osr_safepoint_pc: u64
}

$stmac: AsyncInterpreterVMStateFSM {
    $states: [
        $state_ainterp_idle,
        $state_ainterp_waitlisted,
        $state_ainterp_lookahead_decoding,
        $state_ainterp_async_executing,
        $state_ainterp_near_miss_reused,
        $state_ainterp_catastrophic_trap,
        $state_ainterp_sync_deopt_fallback
    ]

    $transition: ($state_ainterp_idle -> $state_ainterp_waitlisted) on "bytecode_surge"
    $transition: ($state_ainterp_waitlisted -> $state_ainterp_lookahead_decoding) on "lookahead_decode"
    $transition: ($state_ainterp_lookahead_decoding -> $state_ainterp_async_executing) on "dispatch_fiber"
    $transition: ($state_ainterp_async_executing -> $state_ainterp_near_miss_reused) on "branch_diverged"
    $transition: ($state_ainterp_near_miss_reused -> $state_ainterp_async_executing) on "adjacent_target_reused"
    $transition: ($state_ainterp_async_executing -> $state_ainterp_catastrophic_trap) on "fatal_vm_trap"
    $transition: ($state_ainterp_catastrophic_trap -> $state_ainterp_sync_deopt_fallback) on "engage_synchronous_deopt"
    $transition: ($state_ainterp_sync_deopt_fallback -> $state_ainterp_idle) on "safepoint_restored"
}
```

## 7. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Frame/Opcode Trap & OSR Safepoint Commit** | **Minimal Internal Sync Gate** | Dispatches illegal-instruction/stack-overflow traps, captures OSR safepoint frames, and commits `$deopt` register state atomically before fallback. |
| **W^X Code-Page `mprotect` & I-Cache Sync** | **Minimal Backend Sync Gate** | Transitions JIT code pages from `RW` to `RX` and executes `__clear_cache` / `ISBs` synchronously so stale instructions are never fetched. |
| **Ring-0 `__pipeline__` Slot Commit** | **Minimal Internal Sync Gate** | Commits PB-FCFE waitlist slots (`cmpxchg16b`/`ldaxp`) and freezes async JIT workers on catastrophic VM traps. |
| **Bytecode Fibers, `$eval`/`$exec` & Tier-2/3 JIT** | **Hyper-Async (`$async`, `$handle[T]`)** | Cooperative bytecode fibers, interactive REPL evaluations, and background Tier-2/3 Sea-of-Nodes JIT compilation execute non-blockingly via `$handle[T]`. |
| **Hot-Path Profiling & `$spec_predict` Decode** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | Safepoint/PMU counters fire `$intr` tier-up triggers; `$intr_cycle` drives `$spec_predict` operand pre-fetch and token-bucket rate metering. |

```vetra
# Hyper-Async Interpreter & JIT Pipeline with Minimal W^X/Deopt Sync Gates
$intr:"on_jit_tierup_threshold"(uint32 fn_id, uint64 hot_count) -> $void {
    __interp_jit__.enqueue_tier3_compile_async(fn_id, hot_count);
}

$intr_cycle:"vm_rate_and_icache_tick"(uint64 tick_ns) -> $void {
    __interp_vm__.replenish_eval_tokens(tick_ns);
}

$async $fn:"eval_with_jit_async"(VmSession vm, string expr) -> Result[$handle[Value], VmError] {
    # Hyper-Async: parse and run Tier-1/2 evaluation non-blockingly
    $handle[Value] res_fut <- vm.eval_async(expr);
    # Minimal Backend Sync Gate occurs only inside JIT code-page seal (W^X + I-cache sync)
    $ret Ok(res_fut);
}
```

**Failure & Stability Invariants**:
1. Newly emitted Tier-2/3 native code is never executable until the synchronous W^X `mprotect(RX)` + I-cache coherence barrier completes.
2. Any fatal bytecode trap (`$state_ainterp_catastrophic_trap`) triggers the synchronous OSR safepoint gate so no partially deoptimized frame is ever resumed by an async worker.


---

# 19. REFERENCE SUPPLEMENT: VM CONTRACTS, TIERING GUARANTEES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Parity Matrix

| Capability | C | C++ | Python (CPython) | Rust | Java (HotSpot) | Vetra interpreter engine |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Execution model | native | native | bytecode eval loop | native (+ Miri interpreter) | bytecode + tiered JIT | Tier-1 bytecode, Tier-2/3 JIT with OSR |
| Dispatch | n/a | n/a | computed goto | n/a | template interpreter | threaded dispatch with inline caches (`__vm_icache__`) |
| Tier-up trigger | n/a | n/a | adaptive specialization (3.11+) | n/a | invocation/back-edge counters | thresholds from `__vm_tierup__` |
| Deoptimization | n/a | n/a | specialization miss | n/a | uncommon traps | OSR safepoint deopt table (`__vm_osr_map__`) |
| Garbage collection | none | none | refcount + cycle GC | none (ownership) | generational GC | ownership + `$gc` safe-points for managed regions |
| REPL | `cling`-like | `cling` | `python -i` | `evcxr` | `jshell` | interpreter REPL with `$vmem`-backed session state |
| Embedding API | n/a | n/a | C API | `pyo3`-like | JNI/JVMTI | polyglot bridge via `$translate` (see [`translational-engine.md`](translational-engine.md)) |

## 2. Contracts

| Property | Guarantee |
| :--- | :--- |
| Semantic equivalence | All tiers MUST produce bit-identical observable results (including floating-point rounding mode and NaN payload propagation) |
| Safepoints | Polled at loop back-edges and calls; maximum time between polls is bounded (configurable, default 1 ms of work) |
| Tier-up | Never blocks the executing routine; compilation happens on a background worker and the entry point is swapped atomically |
| Deopt | Reconstructs the Tier-1 frame from the OSR map exactly; no state is lost, including pending `$defer` blocks |
| Inline-cache invalidation | Triggered by type-layout changes; invalidation is epoch-based (readers never lock) |
| Memory | Bytecode and JIT code live in a W^X-managed region; pages are never simultaneously writable and executable |
| Thread-safety | Interpreter state is per-routine; shared heap objects follow the ownership rules in [`memory-safety.md`](memory-safety.md) |

## 3. Edge Cases

1. **Stack depth**: bytecode frames are heap-allocated segments; exceeding the configured depth raises a recoverable `error`, not a native stack overflow.
2. **Integer overflow**: checked in debug profiles (panic), wrapping only through explicit wrapping operators.
3. **Float determinism across tiers**: fused multiply-add is only used in a tier if the others are guaranteed to fuse identically, otherwise it is disabled.
4. **Self-modifying code / `eval`-like paths**: compiled code is invalidated and the cache flushed with the required instruction-cache barrier per architecture (`ISB`/`IC IVAU` on AArch64).
5. **Recursion in JIT-compiled code during OSR**: handled by compiling an OSR entry per loop header only once per tier.
6. **Debugger attach**: forces Tier-1 for the affected functions so breakpoints map to bytecode offsets.
> **Convention (`ERR-RANGE`)**: Engine diagnostics occupy `E9200`–`E9899` (`E9200`–`E9299` compiler/driver/test toolchain, `E9300`–`E9399` bootstrap targets, `E9500`–`E9599` accelerator gates, `E9600`–`E9699` ML/DL runtime, `E9700`–`E9799` network/process/security) as defined in §8 of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md); engine diagnostics are numeric struct/table codes, and any engine `$enum` MUST carry `@error_band(...)`.

## 4. Pure-Vetra Example: Tier-Up Equivalence Test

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

## 5. Performance, Platform & Test Guidance

- **Targets**: Tier-1 dispatch under ~5 cycles per simple bytecode; JIT code within 1.5x of AOT `-O2` on numeric kernels after warmup.
- **Platform**: W^X handled via `mprotect` (Linux), `MAP_JIT` + `pthread_jit_write_protect_np` (macOS arm64), `VirtualProtect` (Windows).
- **Tests**: differential testing across tiers (random programs, compare outputs), deopt-storm stress tests, fuzzing the bytecode verifier.
- **Benchmarks**: startup latency, warmup curve (time to peak throughput), steady-state throughput.

## 6. Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`debug-engine.md`](debug-engine.md) · [`execution-engine.md`](execution-engine.md) · [`translational-engine.md`](translational-engine.md) · [`regex-parser-engine.md`](regex-parser-engine.md)
