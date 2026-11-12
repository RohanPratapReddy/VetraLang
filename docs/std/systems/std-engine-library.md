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
    $fn:"compile_tier1"(&$buf[InstructionCell] bytecode) -> Result<JitCompilationUnit, string>;
    $fn:"compile_tier2_optimized"(&$buf[InstructionCell] bytecode, $dict<u32, u64> profiling_feedback) -> Result<JitCompilationUnit, string>;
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
    $method: "check_raw_hazard"(u8 src_reg, u8 dst_reg) -> bool { ret src_reg == dst_reg; }
}

$class: "ForwardingUnit" {
    $method: "bypass_ex_to_id"(u8 reg_id, u64 value) -> void {}
}

$class: "ReorderBuffer" {
    $attr: capacity: uint32;
    $method: "commit_in_order"() -> uint32 { ret 0; }
}

$class: "NanoRoutineScheduler" {
    $method: "dispatch_nano_alu"(u16 opcode) -> void {}
}

$class: "PipelinedVpuExecutor" {
    $attr: mode: PipelineMode;
    $attr: issue_width: uint8;
    $attr: forwarding_enabled: bool;

    $method: "dispatch_batch"($buf[InstructionCell] ops) -> uint64 {
        ret 0;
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
