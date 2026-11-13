# UNIVERSAL VIRTUAL PROCESSING UNIT & EXECUTION ENGINE LIBRARY ($std::engine)

- **NOTE**: This specification defines the complete Universal Virtual Processing Unit & Execution Engine Library (`$std::engine`, aliased as `$std::sys::engine`). It provides architectural register files, direct-threaded bytecode dispatch tables, instruction cycle counters, and multi-tier JIT compiler execution pipelines. For engine development tooling (bytecode disassembler, SSA CFG visualizer, JIT IC/OSR/deopt tracer, record-replay, ECS tick profiler), see [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::engine` defines execution runtime abstractions from interpreter loop to optimized machine code:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::engine::vpu`** | Architectural register files (GPRs, 512-bit vector regs, CSRs), call stack frames | `$vmem.$tier0_cache` (Registers) |
| **`$std::engine::dispatch`**| Direct-threaded opcode dispatch jump tables, instruction cycle profiling | `$vmem.$tier0_cache` (L1 Instruction) |
| **`$std::engine::jit`**  | Multi-tier JIT compiler (Tier 0 interpreter, Tier 1 baseline, Tier 2 SSA optimizing) | `$vmem.$tier1_sram` / Executable RAM |
| **`$std::engine::traps`**| Deoptimization bailouts, On-Stack Replacement (OSR), and hardware fault traps | `$vmem.$tier0_cache` |

- **Hardware Trap & Interrupt Bridge**: VPU CSR traps, JIT OSR/deoptimization traps, and hardware execution faults interoperate with `InterruptFrame`, `InterruptDisableGuard`, and `IsrErrorBridge::run_trap_guarded` in [`$std::interrupts`](std-interrupts-library.md).

---

# 2. VIRTUAL PROCESSING UNIT (`VPU`) ARCHITECTURE ($std::engine::vpu)

Provides a standardized register-machine execution environment:

```vetra
$struct: RegisterBank {
    $arr[u64, 32]: general_purpose_registers; # r0 - r31
    $arr[f64, 32]: float_registers;           # f0 - f31
    $arr[$arr[u8, 64], 32]: vector_registers; # v0 - v31 (512-bit explicit SIMD)
    u64 program_counter;
    u64 stack_pointer;
    u64 frame_pointer;
    u64 flags_register;
}

$struct: StackFrame {
    u64 return_address;
    u64 previous_frame_pointer;
    u32 argument_count;
    $buf[u64]: local_slots;
}

$class: "VirtualProcessor" {
    $field: RegisterBank registers;
    $field: $list<StackFrame>: call_stack;
    $field: u64 cycles_executed;

    $fn:"reset"(&mut VirtualProcessor self) -> void;
    $fn:"push_frame"(&mut VirtualProcessor self, u64 return_ip, u32 num_locals) -> void;
    $fn:"pop_frame"(&mut VirtualProcessor self) -> Option<StackFrame>;
}
```

---

# 3. DIRECT-THREADED DISPATCH TABLE ($std::engine::dispatch)

Decodes instructions and invokes direct jump vectors with zero branch-prediction overhead:

```vetra
$struct: InstructionCell {
    u16 opcode;
    u8 dest_reg;
    u8 src_reg1;
    u8 src_reg2;
    u32 immediate_operand;
}

$class: "InstructionDispatcher" {
    $field: $arr[*const void, 65536]: opcode_jump_table;

    $fn:"new"() -> InstructionDispatcher;
    $fn:"register_opcode"(u16 opcode, *const void handler_ptr) -> void;
    $fn:"execute_block"(&mut VirtualProcessor vpu, &$buf[InstructionCell] code_block) -> u64; # Returns cycles executed
}
```

---

# 4. MULTI-TIER JIT COMPILER PIPELINE ($std::engine::jit)

```vetra
$enum: ExecutionTier {
    Tier0Interpreter,
    Tier1BaselineJit,
    Tier2OptimizingJit
}

$struct: JitCompilationUnit {
    u64 function_id;
    ExecutionTier target_tier;
    $buf[u8]: machine_code_bytes;
    u64 entry_point_address;
    $list<u64>: osr_safepoints;
}

$class: "JitCompiler" {
    $fn:"compile_tier1"(&$buf[InstructionCell] bytecode) -> Result[JitCompilationUnit, string];
    $fn:"compile_tier2_optimized"(&$buf[InstructionCell] bytecode, $dict<u32, u64> profiling_feedback) -> Result[JitCompilationUnit, string];
    $fn:"trigger_osr_deopt"(VirtualProcessor vpu, u64 safepoint_id) -> void;
}
```

---

# 5. FORMAL STATE MACHINE: VPU EXECUTION PIPELINE ($stmac)

The execution cycle of the virtual processor is governed by **`vpu_execution_pipeline_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_vpu_reset {
    $id: 0;
    $name: "VPU_RESET";
    $desc: "Registers cleared; stack initialized; instruction pointer at entry";
}

$struct: $state_vpu_fetching {
    $id: 1;
    $name: "INSTRUCTION_FETCHING";
    $desc: "Fetching next 64-bit instruction cell from instruction memory cache";
}

$struct: $state_vpu_decoding {
    $id: 2;
    $name: "INSTRUCTION_DECODING";
    $desc: "Extracting opcode, register addresses, and immediate operands";
}

$struct: $state_vpu_executing {
    $id: 3;
    $name: "INSTRUCTION_EXECUTING";
    $desc: "Executing arithmetic, vector, or control instruction; updating registers";
}

$struct: $state_vpu_jit_compiling {
    $id: 4;
    $name: "JIT_COMPILING";
    $desc: "Hot execution loop threshold reached; background SSA compilation active";
}

$struct: $state_vpu_trap_halt {
    $id: 5;
    $name: "TRAP_HALT";
    $desc: "Division by zero, illegal opcode, memory boundary breach, or halt opcode";
}

# State machine declaration
$stmac: ($name <- "vpu_execution_pipeline_fsm"; $model <- "virtual-engine") {
    $current_state: &$state_vpu_reset;

    $transition: ($from <- &$state_vpu_reset, $to <- &$state_vpu_fetching, $guard <- (start_execution == true)) {
        $current_state <- &$state_vpu_fetching;
    }

    $transition: ($from <- &$state_vpu_fetching, $to <- &$state_vpu_decoding, $guard <- (instruction_available == true)) {
        $current_state <- &$state_vpu_decoding;
    }

    $transition: ($from <- &$state_vpu_decoding, $to <- &$state_vpu_executing, $guard <- (opcode_valid == true)) {
        $current_state <- &$state_vpu_executing;
    }

    $transition: ($from <- &$state_vpu_executing, $to <- &$state_vpu_fetching, $guard <- (more_instructions == true)) {
        $current_state <- &$state_vpu_fetching;
    }

    $transition: ($from <- &$state_vpu_executing, $to <- &$state_vpu_jit_compiling, $guard <- (hot_loop_detected == true)) {
        $current_state <- &$state_vpu_jit_compiling;
    }

    $transition: ($from <- &$state_vpu_jit_compiling, $to <- &$state_vpu_executing, $guard <- (jit_installed == true)) {
        $current_state <- &$state_vpu_executing;
    }

    $transition: ($from <- &$state_vpu_executing, $to <- &$state_vpu_trap_halt, $guard <- (trap_or_halt == true)) {
        $current_state <- &$state_vpu_trap_halt;
    }
}
```

---

# 6. MICROPROCESSOR PIPELINE EXECUTOR & ROB (`$std::engine::pipeline`)

Implements hardware-accurate VPU & worker pipelines supporting unpipelined (`none`), scalar in-order (`serial`), and superscalar out-of-order (`parallel`) execution:

## 1. Pipeline Execution Classes & Hazard Structures (`$std::engine::pipeline`)
- **`PipelinedVpuExecutor`**: Configurable K-stage executor switching dynamically between `PipelineMode.Unpipelined`, `PipelineMode.SerialInOrder`, and `PipelineMode.ParallelSuperscalar`.
- **`HazardDetector`**: Inspects operand registers across `$latch[IF_ID..MEM_WB]` to detect Read-After-Write (`RAW`), Write-After-Read (`WAR`), Write-After-Write (`WAW`), structural resource conflicts, and control branch hazards.
- **`ForwardingUnit`**: Resolves `RAW` dependencies zero-cycle via `EX >>| ID` / `MEM >>| ID` bypass buses without injecting `$stall` bubbles.
- **`ReorderBuffer` (`$rob`)**: Tracks in-flight `$nano_routine` micro-ops dispatched to parallel reservation stations, retiring results strictly in program sequence and squashing mis-speculated branches via `$flush`.
- **`NanoRoutineScheduler`**: Dispatches zero-stack `$nano_routine` tasks directly into free ALU/SIMD execution ports governed by `$tc` `$p0`.

```vetra
$enum: PipelineMode {
    Unpipelined,
    SerialInOrder,
    ParallelSuperscalar
}

$class: "HazardDetector" {
    $method: "check_raw_hazard"(u8 src_reg, u8 dst_reg) -> bool { $ret src_reg == dst_reg; }
}

$class: "ForwardingUnit" {
    $method: "bypass_ex_to_id"(u8 reg_id, u64 value) -> void {}
}

$class: "ReorderBuffer" {
    $attr: capacity: uint32;
    $method: "commit_in_order"() -> uint32 { $ret 0; }
}

$class: "NanoRoutineScheduler" {
    $method: "dispatch_nano_alu"(u16 opcode) -> void {}
}

$class: "PipelinedVpuExecutor" {
    $attr: mode: PipelineMode;
    $attr: issue_width: uint8;
    $attr: forwarding_enabled: bool;

    $method: "dispatch_batch"($buf[InstructionCell] ops) -> uint64 {
        $ret 0;
    }
    $method: "flush_speculative"(uint32 rob_epoch) -> void {}
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        VirtualProcessor,
        InstructionDispatcher,
        JitCompiler,
        PipelinedVpuExecutor,
        HazardDetector,
        ForwardingUnit,
        ReorderBuffer,
        NanoRoutineScheduler
    };
    $struct: {
        RegisterBank,
        StackFrame,
        InstructionCell,
        JitCompilationUnit,
        $state_vpu_reset,
        $state_vpu_fetching,
        $state_vpu_decoding,
        $state_vpu_executing,
        $state_vpu_jit_compiling,
        $state_vpu_trap_halt
    };
    $enum: {
        ExecutionTier,
        PipelineMode
    };
    $stmac: {
        vpu_execution_pipeline_fsm
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. VPU Register Manipulation & Opcode Execution
```vetra
at $env:$path::$default <- "std.engine" get { "VirtualProcessor", "InstructionDispatcher", "InstructionCell" }

$fn:"run_vector_computation"() -> void {
    $var: VirtualProcessor vpu <- VirtualProcessor();
    vpu.reset();

    $var: InstructionDispatcher dispatcher <- InstructionDispatcher.new();

    # Simple compute loop
    $var: $buf[InstructionCell] code <- $buf[InstructionCell].new(4);
    # [0] Load immediate 100 into r1
    # [1] Load immediate 200 into r2
    # [2] Add r1 + r2 -> r3
    # [3] Halt

    u64 elapsed_cycles <- dispatcher.execute_block(vpu, code);
    $std::io::println("Executed in {elapsed_cycles} CPU cycles.");
}
```

---

# 9. TYPED ERROR MODEL & EXTENDED VPU / JIT / TRAP APIS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `EngineError` -> `@error_band("E10360..E10379")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 1. Typed `EngineError` Enum & Helpers

```vetra
@error_band("E10360..E10379")
$enum: EngineError {
    ErrInvalidOpcode(u16),      # Unregistered or privileged opcode in current ring
    ErrRegisterOutOfRange(u8),  # Register index >= 32
    ErrStackOverflow,           # VPU call_stack depth exceeded max_stack_depth
    ErrStackUnderflow,          # pop_frame() on empty call_stack
    ErrDivisionByZero,          # Integer divide/modulo by zero trap
    ErrMemoryBoundsFault(u64),  # Unmapped or non-readable/writable VPU guest address
    ErrJitAllocFailed,          # W^X executable page mmap / VirtualAlloc failed
    ErrJitCompileFailed(string),# Bytecode verification or SSA lowering failed
    ErrDeoptSafepointMissing,   # OSR/deoptimization safepoint ID not found
    ErrPipelineHazardTimeout    # ROB commit stalled beyond watchdog cycle limit
}

$fn:"engine_error_message"(EngineError err) -> string;
$fn:"engine_error_is_recoverable"(EngineError err) -> bool;
```

## 2. Extended VPU, Trap, Inline-Cache & JIT Memory APIs

```vetra
@error_band("E13770..E13789", discr: "external")
$enum: TrapKind {
    IllegalInstruction,
    DivideByZero,
    BoundsViolation,
    Breakpoint,
    OsrDeoptimize,
    Halt
}

$struct: TrapContext {
    TrapKind kind;
    u64 faulting_pc;
    u64 faulting_address;
    u64 safepoint_id;
}

$struct: InlineCacheSlot {
    u64 site_pc;
    u64 expected_shape_id;
    u64 cached_target_addr;
    u64 hit_count;
    bool is_megamorphic;
}

$class: "VirtualProcessorExt" {
    $fn:"step_one"(&mut VirtualProcessor self, InstructionDispatcher &disp) -> Result[bool, EngineError];
    $fn:"read_gpr"(&VirtualProcessor self, u8 reg_idx) -> Result[u64, EngineError];
    $fn:"write_gpr"(&mut VirtualProcessor self, u8 reg_idx, u64 val) -> Result[void, EngineError];
    $fn:"set_max_stack_depth"(&mut VirtualProcessor self, u32 max_depth) -> void;
    $fn:"snapshot_registers"(&VirtualProcessor self) -> RegisterBank;
    $fn:"restore_registers"(&mut VirtualProcessor self, RegisterBank bank) -> void;
}

$class: "JitCodeAllocator" {
    $fn:"alloc_rx"(u64 size_bytes) -> Result[*mut u8, EngineError]; # Allocates RW, writes code, flips to RX (W^X)
    $fn:"seal_executable"(*mut u8 ptr, u64 size_bytes) -> Result[void, EngineError];
    $fn:"flush_icache"(*const u8 ptr, u64 size_bytes) -> void;     # Required on ARM64 / RISC-V after JIT emit
    $fn:"free_rx"(*mut u8 ptr, u64 size_bytes) -> void;
}

$class: "InlineCacheTable" {
    $fn:"new"(u32 capacity) -> InlineCacheSlot;
    $fn:"lookup"(u64 site_pc, u64 shape_id) -> Option<u64>;
    $fn:"update"(u64 site_pc, u64 shape_id, u64 target_addr) -> void;
    $fn:"invalidate_site"(u64 site_pc) -> void;
}
```

**Edge cases**:
- `JitCodeAllocator` strictly enforces **W^X** (Write XOR Execute): pages are never simultaneously writable and executable (`E_VPU_WX_VIOLATION` on violation). On ARM64/RISC-V, `flush_icache()` must be called after `seal_executable()` before jumping to `entry_point_address` to synchronize split I/D caches.
- `trigger_osr_deopt` reconstructs interpreter `StackFrame` locals from the safepoint's register-to-slot map and transfers control back to Tier 0 without dropping live values.
- `InstructionDispatcher.register_opcode` on an already-registered opcode overwrites the jump-table slot; `execute_block` with an unregistered opcode jumps to the default trap stub returning `ErrInvalidOpcode(opcode)`.

---

# 10. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `VirtualProcessor` | yes | no | Owns `RegisterBank` + `call_stack` | `O(1)` per instruction step |
| `InstructionDispatcher` | yes | yes (immutable post-init jump table) | Owns 64K-entry jump table (`512 KiB`) | `O(1)` direct-threaded dispatch |
| `JitCompiler` | yes | yes (thread-safe compilation queue) | Borrows bytecode; returns owned `JitCompilationUnit` | `O(N)` Tier-1; `O(N log N)` Tier-2 SSA |
| `JitCompilationUnit` | yes | yes (sealed RX pages) | Owns executable code buffer | `O(1)` call entry |
| `ReorderBuffer` | yes | no | Owns circular ROB ring | `O(1)` dispatch/commit |

---

# 11. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Direct-threaded dispatch | GCC computed-goto (`&&label`) | computed-goto ext | CPython `ceval.c` | `tailcall` / loop match | HotSpot template interp | `InstructionDispatcher` |
| Multi-tier JIT | `libgccjit` / LLVM C | LLVM OrcJIT | `PyPy` / CPython 3.13 JIT | `cranelift` / `inkwell` | Graal / HotSpot C1+C2 | `JitCompiler` |
| W^X code alloc + icache | `mmap(PROT_EXEC)` + `__builtin___clear_cache` | OS-specific | `ctypes` + `mmap` | `memmap2` + icache | JVM internal `CodeCache` | `JitCodeAllocator` |
| OSR & deoptimization | custom | custom | PyPy/V8 internal | `wasmtime` / custom | HotSpot OSR | `trigger_osr_deopt` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Direct-Threaded Dispatch**: `InstructionDispatcher` keeps the `65536`-entry jump table (`512 KiB` on 64-bit) aligned to 64-byte cache lines; hot opcodes (`0..255`) fit in `2 KiB` (`32` cache lines) inside L1D.
- **ARM64 / Apple Silicon**: `MAP_JIT` + `pthread_jit_write_protect_np` is handled transparently by `JitCodeAllocator.alloc_rx` and `seal_executable`.
- **x86_64**: Hardware I/D cache coherency is automatic, making `flush_icache()` a zero-cost no-op while preserving portable source code.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Test Tier-0 vs. Tier-1 vs. Tier-2 equivalence by running the same bytecode corpus across all 3 `ExecutionTier` modes and asserting bit-identical `RegisterBank` states and `TrapContext` outputs.
- Mandatory test matrix: (1) stack overflow/underflow traps, (2) `ErrInvalidOpcode`, (3) OSR mid-loop promotion & deoptimization bailout, (4) `PipelinedVpuExecutor` `RAW`/`WAR`/`WAW` hazard & `$flush` correctness, (5) W^X `JitCodeAllocator` seal + `flush_icache`.
- Benchmark instructions-per-second (MIPS) on tight integer loops, inline-cache polymorphic call sites, and 512-bit vector register workloads.

---

# 14. ADDITIONAL PRACTICAL EXAMPLES

## 2. Tier-2 JIT Compilation with OSR Safepoints & W^X Seal
```vetra
at $env:$path::$default <- "std.engine" get {
    "JitCompiler", "JitCompilationUnit", "JitCodeAllocator", "InstructionCell"
}

$fn:"compile_hot_kernel"(&$buf[InstructionCell] bytecode) -> Result[JitCompilationUnit, EngineError] {
    $var: $dict<u32, u64> profile <- $dict<u32, u64>.new();
    profile.insert(0, 100_000); # Hot loop at PC 0
    $var: JitCompilationUnit unit <- JitCompiler.compile_tier2_optimized(bytecode, profile)
        .map_err(($fn(string e) -> EngineError { $ret EngineError.ErrJitCompileFailed(e); }))?;
    JitCodeAllocator.flush_icache(unit.entry_point_address as *const u8, unit.machine_code_bytes.len() as u64);
    $ret Ok(unit);
}
```

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $obj: { VirtualProcessorExt, JitCodeAllocator, InlineCacheTable };
    $struct: { TrapContext, InlineCacheSlot };
    $enum: { EngineError, TrapKind };
    $fn: { engine_error_message, engine_error_is_recoverable }
}
```
