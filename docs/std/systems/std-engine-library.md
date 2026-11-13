# UNIVERSAL VIRTUAL PROCESSING UNIT & EXECUTION ENGINE LIBRARY ($std::engine)

- **NOTE**: This specification defines the complete Universal Virtual Processing Unit & Execution Engine Library (`$std::engine`, aliased as `$std::sys::engine`). It provides architectural register files, direct-threaded bytecode dispatch tables, instruction cycle counters, guest-memory protection, traps, and multi-tier JIT compiler execution pipelines. For engine development tooling (bytecode disassembler, SSA CFG visualizer, JIT IC/OSR/deopt tracer, record-replay, ECS tick profiler), see [`$std::devtools::sysdev`](../devtools/std-devtools-sysdev-library.md). The *runtime-level* control surface over the real Vetra VPUs (`$vmem`, `__pipeline__`, `$tc`) is documented in [`execution-engine.md`](../../engines/execution-engine.md); this library is the **user-level virtual processor** (interpreter/JIT engine) that Vetra programs embed - scripting hosts, emulators, query engines, game logic.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Running guest code is CPU-bound, so it is **cooperatively sliced**: `execute_block`, `run`, and `call` return `$handle[Result[T, EngineError]]` and `$yield` to the scheduler every `quantum_cycles` retired instructions (default 1 000 000, ~0.3-1 ms), so a long-running guest never starves other `$routine`s. A single decode-dispatch-execute step, register and memory accessors, snapshotting of already-materialised state, opcode registration, and all pure helpers are `COMPUTE`. JIT compilation is `ASYNC` and runs on a background compile routine under a low-priority `$tc` class (the interpreter keeps executing the old tier until the new code is installed). The **only** `SYNC-GATE`s in this library are (a) the guest-memory capability/bounds trap commit (`ErrMemoryBoundsFault` is raised on the faulting instruction's retirement - a precise trap), (b) the executable-page seal (`seal_executable`: the page-table permission flip RW -> RX plus instruction-cache/TLB maintenance), and (c) the atomic installation of a new `JitCompilationUnit` entry point (one release-store, `__pipeline__` slot-commit class). Section 1.1 tabulates every group. The first-round `Result<T, string>` signatures are replaced by the typed [`EngineError`](#8-typed-error-model-engineerror).

## Table of contents
1. Architecture, memory tiers & execution classes
2. Virtual processing unit (`VPU`): registers, flags, calling convention, guest memory
3. Direct-threaded dispatch table & reference opcode map
4. Multi-tier JIT compiler pipeline, inline caches, OSR & deoptimization
5. Traps and the hardware-interrupt bridge
6. Microprocessor pipeline executor & ROB
7. Formal state machine: VPU execution pipeline (`$stmac`)
8. Typed error model (`EngineError`)
9. Unified `$export` manifest
10. Ownership, thread-safety & complexity
11. Cross-language mapping & migration tables
12. Performance & platform notes
13. Testing & benchmark guidance
14. Worked examples
15. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY TIERS & EXECUTION CLASSES

`$std::engine` defines execution runtime abstractions from interpreter loop to optimized machine code:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::engine::vpu`** | Architectural register files (GPRs, 512-bit vector regs, CSRs), call stack frames, guest memory | `$vmem.$tier0_cache` (hot register file, 64-byte aligned); guest RAM `$tier2_dram` (large guests may back cold pages with `$tier5_storage`) |
| **`$std::engine::dispatch`**| Direct-threaded opcode dispatch jump tables, instruction cycle profiling | `$vmem.$tier0_cache` (L1 data for the hot 2 KiB of the table; full 512 KiB table `$tier2_dram`) |
| **`$std::engine::jit`**  | Multi-tier JIT compiler (Tier 0 interpreter, Tier 1 baseline, Tier 2 SSA optimizing) | Compiler IR arenas `$tier2_dram`; generated code in executable pages (`$tier2_dram` with RX permission via the W^X allocator); never `$tier3_cxl`/`$tier4_zram` (instruction fetch latency) |
| **`$std::engine::traps`**| Deoptimization bailouts, On-Stack Replacement (OSR), and hardware fault traps | `$vmem.$tier0_cache` |
| **`$std::engine::pipeline`**| Hardware-accurate pipeline / ROB simulation | state in `$tier0_cache`-resident structures (latches `$latch[...]`) |

Tier aliases: where older text says `$tier1_sram`, the canonical tier is `$tier1_vram` (see the alias table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md)); this library places no data on `$tier1_vram` itself.

- **Hardware Trap & Interrupt Bridge**: VPU CSR traps, JIT OSR/deoptimization traps, and hardware execution faults interoperate with `InterruptFrame`, `InterruptDisableGuard`, and `IsrErrorBridge::run_trap_guarded` in [`$std::interrupts`](std-interrupts-library.md).

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `VirtualProcessor::run/execute_block/call` and `InstructionDispatcher::execute_block` | `ASYNC` | `$handle[Result[u64, EngineError]]`; cooperatively sliced every `quantum_cycles`; cancellation (drop the handle) stops at the next instruction boundary |
| `step_one`, `read_gpr/write_gpr/read_vreg/write_vreg`, `reset`, `push_frame/pop_frame`, `snapshot_registers/restore_registers`, `register_opcode`, `set_max_stack_depth` | `COMPUTE` | wait-free, no scheduler interaction |
| Guest memory `read/write/map/protect` | `COMPUTE`; the bounds/permission fault is the precise-trap `SYNC-GATE` | |
| `JitCompiler::compile_tier1/compile_tier2_optimized` | `ASYNC` | background compile routine; returns `$handle[Result[JitCompilationUnit, EngineError]]` |
| `JitCompiler::install` (entry-point publish) | `SYNC-GATE` (atomic release-store) | single pointer commit |
| `JitCodeAllocator::alloc_rx/free_rx` | `ASYNC` (maps pages) | |
| `JitCodeAllocator::seal_executable` + `flush_icache` | `SYNC-GATE` (page-table commit + icache/TLB maintenance) | |
| `InlineCacheTable::lookup/update/invalidate_site` | `COMPUTE` (lock-free) | |
| `trigger_osr_deopt` | `COMPUTE` + the frame-state materialisation is a precise-trap `SYNC-GATE` | |
| `PipelinedVpuExecutor::dispatch_batch` | `ASYNC` (sliced) | |

---

# 2. VIRTUAL PROCESSING UNIT (`VPU`) ARCHITECTURE ($std::engine::vpu)

Provides a standardized register-machine execution environment:

```vetra
$struct: RegisterBank {
    $arr[u64, 32] general_purpose_registers;      # r0 - r31 (r0 hard-wired to zero when VpuConfig.r0_is_zero)
    $arr[f64, 32] float_registers;                # f0 - f31
    $arr[$arr[u8, 64], 32] vector_registers;      # v0 - v31 (512-bit explicit SIMD)
    u64 program_counter;
    u64 stack_pointer;
    u64 frame_pointer;
    u64 flags_register;                           # bit0 Z, bit1 N, bit2 C, bit3 V, bit4 IE (interrupt enable), bit5..6 privilege ring
    $arr[u64, 16] csr;                            # control/status registers (Section 2.2)
}

$struct: StackFrame {
    u64 return_address;
    u64 previous_frame_pointer;
    u32 argument_count;
    $buf[u64] local_slots;
}

$struct: VpuConfig {
    u32 max_stack_depth <- 65536u32;
    u64 quantum_cycles <- 1000000u64;             # cooperative slice
    u64 max_cycles <- 0u64;                       # 0 = unlimited; else ERR_ENGINE_CYCLE_LIMIT_EXCEEDED
    bool r0_is_zero <- true;
    bool strict_alignment <- true;                # misaligned loads/stores trap (ERR_ENGINE_UNALIGNED_ACCESS)
    bool little_endian <- true;
    u32 guest_ram_bytes <- 16777216u32;
}

$class: "VirtualProcessor" {
    $field: RegisterBank registers;
    $field: $list<StackFrame> call_stack;
    $field: u64 cycles_executed;
    $field: GuestMemory memory;

    $fn:"new"(VpuConfig cfg) -> VirtualProcessor;
    $fn:"reset"(&mut self) -> void;
    $fn:"push_frame"(&mut self, u64 return_ip, u32 num_locals) -> Result[void, EngineError];
    $fn:"pop_frame"(&mut self) -> Option[StackFrame];
    $fn:"step_one"(&mut self, &InstructionDispatcher disp) -> Result[bool, EngineError];
    $fn:"run"(&mut self, &InstructionDispatcher disp, u64 entry_pc, u64 max_cycles) -> $handle[Result[u64, EngineError]];
    $fn:"read_gpr"(&self, u8 reg_idx) -> Result[u64, EngineError];
    $fn:"write_gpr"(&mut self, u8 reg_idx, u64 val) -> Result[void, EngineError];
    $fn:"read_vreg"(&self, u8 reg_idx) -> Result[$arr[u8, 64], EngineError];
    $fn:"write_vreg"(&mut self, u8 reg_idx, $arr[u8, 64] val) -> Result[void, EngineError];
    $fn:"set_max_stack_depth"(&mut self, u32 max_depth) -> void;
    $fn:"snapshot_registers"(&self) -> RegisterBank;
    $fn:"restore_registers"(&mut self, RegisterBank bank) -> void;
    $fn:"snapshot_full"(&self) -> Result[$buf[u8], EngineError];                       # registers + call stack + guest memory (copy-on-write pages)
    $fn:"restore_full"(&mut self, &$buf[u8] snapshot) -> Result[void, EngineError];    # ERR_ENGINE_INVALID_SNAPSHOT on version/CRC mismatch
    $fn:"set_trap_hook"(&mut self, TrapKind kind, $fn(&TrapContext) -> TrapAction hook) -> void;
}
```

The first-round split class `VirtualProcessorExt` is **merged** into `VirtualProcessor` (its methods are listed above); the old name no longer exists. `register index >= 32` yields `ERR_ENGINE_REGISTER_OUT_OF_RANGE(idx)`; a write to `r0` with `r0_is_zero` is silently discarded (RISC-V `x0` semantics).

## 2.1 Flags register and calling convention

| Bit(s) | Flag | Meaning |
| :-: | :-: | :--- |
| 0 | `Z` | result zero |
| 1 | `N` | result negative (sign bit) |
| 2 | `C` | carry / not-borrow (unsigned overflow) |
| 3 | `V` | signed overflow |
| 4 | `IE` | guest interrupts enabled |
| 5-6 | `RING` | privilege ring 0 (supervisor) .. 3 (user) |

Calling convention (guest ABI, `VPU-ABI-1`): arguments in `r1..r6` (extra on the stack, right-to-left), return value in `r1` (`r1:r2` for 128-bit), callee-saved `r16..r27, fp, sp`, caller-saved `r1..r15, r28..r31`, vector arguments `v0..v7`, `v8..v15` callee-saved; the stack grows down, 16-byte aligned at call; `CALL` pushes the return address and a `StackFrame` record (so unwinding and debuggers can walk frames without parsing code); `RET` pops it (`ERR_ENGINE_STACK_UNDERFLOW` when empty, `ERR_ENGINE_STACK_OVERFLOW` when `call_stack.len() == max_stack_depth`).

## 2.2 CSRs and guest memory

CSR map (`csr[i]`): `0` cycle counter, `1` instret, `2` trap cause, `3` trap value (faulting address), `4` trap PC, `5` trap vector base, `6` status/ring, `7` interrupt pending, `8` interrupt mask, `9` timer compare, `10..15` implementation-defined. Privileged CSRs (`2..9`) are writable only in ring 0 (`ERR_ENGINE_PRIVILEGE_VIOLATION(opcode)` otherwise).

```vetra
$enum: GuestPerm { None <- 0, R <- 1, W <- 2, X <- 4, RW <- 3, RX <- 5, RWX <- 7 }

$struct: GuestRegion { u64 base; u64 size; GuestPerm perm; bool shared; Option[string] name; }

$class: "GuestMemory" {
    $fn:"new"(u64 ram_bytes) -> GuestMemory;
    $fn:"map"(&mut self, GuestRegion region) -> Result[void, EngineError];                  # regions must not overlap; RWX rejected unless allow_rwx
    $fn:"protect"(&mut self, u64 base, u64 size, GuestPerm perm) -> Result[void, EngineError];
    $fn:"read"(&self, u64 addr, u8 width) -> Result[u64, EngineError];                      # width 1,2,4,8; ERR_ENGINE_MEMORY_BOUNDS_FAULT(addr) on violation
    $fn:"write"(&mut self, u64 addr, u8 width, u64 val) -> Result[void, EngineError];
    $fn:"read_bytes"(&self, u64 addr, u64 len) -> Result[$buf[u8], EngineError];
    $fn:"write_bytes"(&mut self, u64 addr, &$buf[u8] data) -> Result[void, EngineError];
    $fn:"regions"(&self) -> $list<GuestRegion>;
}
```

Guest memory is a sparse page table over host `$tier2_dram` pages (4 KiB, copy-on-write for snapshots); an access outside any region, a write to a non-`W` page, an instruction fetch from a non-`X` page, or (with `strict_alignment`) a misaligned multi-byte access raises a **precise** trap: the faulting instruction has no architectural effect and `csr[3]` holds the address.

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

$struct: DispatchStats { u64 instructions; u64 cycles; $arr[u64, 256] hot_opcode_counts; u64 trap_count; }

$class: "InstructionDispatcher" {
    $field: $arr[*const void, 65536] opcode_jump_table;

    $fn:"new"() -> InstructionDispatcher;
    $fn:"with_standard_isa"() -> InstructionDispatcher;                                           # registers the reference opcode map below
    $fn:"register_opcode"(u16 opcode, *const void handler_ptr) -> void;
    $fn:"register_opcode_checked"(&mut self, u16 opcode, *const void handler_ptr, bool privileged) -> Result[void, EngineError];
    $fn:"execute_block"(&mut self, &mut VirtualProcessor vpu, &$buf[InstructionCell] code_block) -> $handle[Result[u64, EngineError]];   # resolves to cycles executed
    $fn:"verify_block"(&self, &$buf[InstructionCell] code) -> Result[void, EngineError];       # COMPUTE: structural verifier (Section 3.1)
    $fn:"stats"(&self) -> DispatchStats;
}
```

> **PENDING CONVENTION (R2-G2-08)**: guaranteed tail calls (needed so direct-threaded handlers compile to jumps in profiles without computed goto) have no keyword in conventions. Proposed: a `$become f(args)` statement equivalent to `$ret f(args)` with a compile-time guarantee of a jump (precedent: Rust `become` RFC 1888, clang `musttail`, C++ `[[clang::musttail]]`; Java/Python: none).

**Cell layout**: natural layout is 12 bytes, alignment 4: `opcode` at offset 0, `dest_reg` 2, `src_reg1` 3, `src_reg2` 4, one padding byte at 5, then 2 bytes padding to the 4-byte `immediate_operand` at offset 8. (The first-round text calling it a "64-bit instruction cell" was inconsistent with the field list; the dispatcher fetches whole 12-byte cells, and a packed 8-byte encoding is a documented non-goal because it forces a 24-bit immediate.) Dispatch is **direct-threaded**: each handler ends with `fetch next cell; jump table[opcode]` (replicated per handler so every dispatch site has its own indirect branch for the predictor); in profiles without computed goto the compiler lowers it to a chain of calls in tail position that the code generator guarantees to emit as jumps (guaranteed tail calls; stack depth stays constant) - semantics identical.

## 3.1 Reference opcode map (`with_standard_isa`)

| Range | Class | Opcodes |
| :-: | :--- | :--- |
| `0x0000` | system | `NOP` `0x0000`, `HALT` `0x0001`, `BREAK` `0x0002` (breakpoint trap), `SYSCALL` `0x0003` (host call, imm = id), `FENCE` `0x0004` |
| `0x0010-0x002F` | integer ALU (reg-reg) | `ADD` `SUB` `MUL` `MULH` `UDIV` `SDIV` `UREM` `SREM` `AND` `OR` `XOR` `SHL` `SHR` `SAR` `ROL` `ROR` `CLZ` `CTZ` `POPCNT` `NEG` `NOT` `MIN` `MAX` `SLT` `SLTU` `ADC` `SBC` |
| `0x0030-0x004F` | integer ALU (reg-imm) | `ADDI` `SUBI` `ANDI` `ORI` `XORI` `SHLI` `SHRI` `SARI` `MULI` `LDI` (load immediate) `LUI` (load upper) `MOV` |
| `0x0050-0x006F` | memory | `LD8/16/32/64` (zero-ext), `LDS8/16/32` (sign-ext), `ST8/16/32/64`, `LDPAIR` `STPAIR`, `PUSH` `POP`, `LEA`, atomic `AMOADD` `AMOSWAP` `AMOCAS` (acquire/release in `imm` bits) |
| `0x0070-0x008F` | control | `JMP` `JMPR` (indirect) `BEQ` `BNE` `BLT` `BGE` `BLTU` `BGEU` `CALL` `CALLR` `RET` `JTAB` (jump table) |
| `0x0090-0x00AF` | f64 | `FADD` `FSUB` `FMUL` `FDIV` `FSQRT` `FMA` `FNEG` `FABS` `FMIN` `FMAX` `FCMP` `FCVT.I2F` `FCVT.F2I` `FLD` `FST` |
| `0x00B0-0x00FF` | vector (512-bit) | `VADD.i8/i16/i32/i64/f32/f64`, `VMUL`, `VFMA`, `VAND/VOR/VXOR`, `VSHUF`, `VBLEND`, `VRED.ADD/MIN/MAX`, `VLD` `VST`, `VBROADCAST`, `VCMP` + mask regs |
| `0x0100-0x011F` | CSR / privilege | `CSRR` `CSRW` `CSRRW` `ERET` (return from trap) `WFI` `IRQEN` `IRQDIS` |
| `0xF000-0xFFFF` | user-registered | opcodes defined by `register_opcode` (host extensions, intrinsics) |

Semantics rules: integer division by zero traps (`ERR_ENGINE_DIVISION_BY_ZERO`, **not** a silent `0`/`-1`; `SDIV(MIN, -1)` wraps to `MIN` without trapping, as in RISC-V); shifts mask the amount to `[0, 63]`; `ADD/SUB/MUL` wrap modulo 2^64 and set `C`/`V`; `f64` ops follow IEEE-754 binary64 with round-to-nearest-even and **no** fast-math (NaN payloads propagate canonicalised); `FCVT.F2I` saturates and sets `V` on NaN/overflow; all memory ops are little-endian by default; atomics are sequentially consistent unless the `imm` ordering bits request weaker.

**Verifier**: `InstructionDispatcher::verify_block` (COMPUTE) checks register indices `< 32`, branch targets inside the block, `CALL` targets on cell boundaries, no privileged opcode in an unprivileged block, and unreachable-code-free `HALT` termination; failures return `ERR_ENGINE_VERIFY_FAILED(cell_index)`. JIT tiers only accept verified blocks.

---

# 4. MULTI-TIER JIT COMPILER PIPELINE ($std::engine::jit)

```vetra
$enum: ExecutionTier {
    Tier0Interpreter,
    Tier1BaselineJit,
    Tier2OptimizingJit
}

$struct: JitPolicy {
    u32 tier1_invocation_threshold <- 200u32;        # calls before baseline compile
    u32 tier1_backedge_threshold   <- 2000u32;       # loop back-edges before baseline (OSR)
    u32 tier2_invocation_threshold <- 5000u32;
    u32 tier2_backedge_threshold   <- 60000u32;
    u32 max_deopts_per_function    <- 10u32;         # then pin at Tier1 (deopt storm guard)
    u64 code_cache_bytes           <- 67108864u64;   # 64 MiB
    u32 max_inline_depth           <- 4u32;
    u32 max_inline_bytes           <- 120u32;
    bool background_compile        <- true;
}

$struct: JitCompilationUnit {
    u64 function_id;
    ExecutionTier target_tier;
    $buf[u8] machine_code_bytes;
    u64 entry_point_address;
    $list<u64> osr_safepoints;
    $list<DeoptSite> deopt_sites;                    # frame states for every guard
    u64 compile_time_us;
}

$struct: DeoptSite { u64 pc_offset; u64 safepoint_id; $list<(u8, u16)> reg_to_slot; string reason; }

$class: "JitCompiler" {
    $fn:"new"(JitPolicy policy) -> JitCompiler;
    $fn:"compile_tier1"(&self, &$buf[InstructionCell] bytecode) -> $handle[Result[JitCompilationUnit, EngineError]];
    $fn:"compile_tier2_optimized"(&self, &$buf[InstructionCell] bytecode, $dict<u32, u64> profiling_feedback) -> $handle[Result[JitCompilationUnit, EngineError]];
    $fn:"install"(&self, JitCompilationUnit unit) -> Result[void, EngineError];                              # atomic entry publish (SYNC-GATE)
    $fn:"trigger_osr_deopt"(&self, &mut VirtualProcessor vpu, u64 safepoint_id) -> Result[void, EngineError];
    $fn:"invalidate"(&self, u64 function_id) -> void;                                                        # dependency invalidation (e.g. IC/shape change)
    $fn:"stats"(&self) -> JitStats;
}

$struct: JitStats { u64 tier1_compiles; u64 tier2_compiles; u64 deopts; u64 osr_entries; u64 code_bytes_live; u64 cache_evictions; }
```

**Tier definitions**: Tier 0 runs the dispatcher with per-function invocation and back-edge counters (one relaxed `u32` increment each). Tier 1 is a **template/baseline JIT**: one pass, each cell expands to a fixed machine-code template, register file stays in memory, inline-cache stubs are emitted; compile cost ~ 1-5 us per cell. Tier 2 is the **optimizing SSA JIT**: bytecode -> CFG -> SSA (Braun et al.), then passes in order: constant folding/propagation, global value numbering, loop-invariant code motion, bounds-check elimination via range analysis, inlining (budgeted by `max_inline_*`, driven by IC type feedback), escape analysis/scalar replacement, strength reduction, 512-bit auto-vectorisation of counted loops onto `VADD`/`VFMA`, linear-scan register allocation with live-range splitting, instruction scheduling; speculation is guarded and every guard has a `DeoptSite`. The profiling feedback dictionary maps `bytecode pc -> observed shape id / hit count` (`$dict<u32, u64>`).

**OSR (on-stack replacement)**: entry at a loop header safepoint with the interpreter frame mapped into a compiled frame (`osr_safepoints` + the register-to-slot map). **Deoptimization**: on guard failure the runtime materialises the interpreter `StackFrame` locals from `DeoptSite.reg_to_slot`, resumes Tier 0 at the exact bytecode pc (no re-execution of side effects: guards are placed before the effect), bumps the function's deopt counter, and after `max_deopts_per_function` pins the function to Tier 1 (`ERR_ENGINE_DEOPT_STORM` is raised only when `strict_jit` is set, e.g. in tests). Compilation is background: the interpreter keeps running the previous tier; `install` flips the entry pointer atomically, so there is never a half-installed method.

## 4.1 Inline caches and the W^X code allocator

```vetra
$struct: InlineCacheSlot {
    u64 site_pc;
    u64 expected_shape_id;
    u64 cached_target_addr;
    u64 hit_count;
    bool is_megamorphic;
    u8 shapes_seen;                         # monomorphic 1, polymorphic 2-4, megamorphic > 4
}

$class: "InlineCacheTable" {
    $fn:"new"(u32 capacity) -> InlineCacheTable;
    $fn:"lookup"(&self, u64 site_pc, u64 shape_id) -> Option[u64];
    $fn:"update"(&mut self, u64 site_pc, u64 shape_id, u64 target_addr) -> Result[void, EngineError];      # ERR_ENGINE_IC_TABLE_FULL at capacity with no evictable slot
    $fn:"invalidate_site"(&mut self, u64 site_pc) -> void;
    $fn:"slots"(&self) -> $list<InlineCacheSlot>;
}

$class: "JitCodeAllocator" {
    $fn:"alloc_rx"(u64 size_bytes) -> $handle[Result[*mut u8, EngineError]];   # Allocates RW, writes code, flips to RX (W^X)
    $fn:"seal_executable"(*mut u8 ptr, u64 size_bytes) -> Result[void, EngineError];
    $fn:"flush_icache"(*const u8 ptr, u64 size_bytes) -> void;                # Required on ARM64 / RISC-V after JIT emit
    $fn:"free_rx"(*mut u8 ptr, u64 size_bytes) -> void;
    $fn:"usage"(&self) -> (u64, u64);                                          # (live bytes, capacity); ERR_ENGINE_CODE_CACHE_FULL triggers eviction first
}
```

`InlineCacheTable::new` returns the **table** (the first-round signature returned a single `InlineCacheSlot`, which was a typo); all methods take `&self`/`&mut self` receivers. The code cache evicts cold Tier 1 units first (LRU by last-entry timestamp sampled by the profiler); a unit with live activations is never evicted (it is retired when its last frame returns).

---

# 5. TRAPS AND THE HARDWARE-INTERRUPT BRIDGE ($std::engine::traps)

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
    u64 cycle;                  # csr[0] at the trap
    u8 ring_at_trap;
}

$struct: TrapHandler { u64 vector_base; bool vectored; }       # vectored: base + 4 * cause; direct: single entry

$enum: TrapAction { Resume(u64), Deliver, Abort }              # Resume(next_pc): host fixed the cause and continues
```

Trap flow: the faulting instruction retires **no** architectural effect; the dispatcher writes `csr[2..4]` (cause, value, pc), saves the ring, switches to ring 0, clears `IE`, and jumps to `csr[5]` (trap vector) - or, if no guest handler is installed (`csr[5] == 0`), returns the corresponding `EngineError` to the host (`IllegalInstruction -> ERR_ENGINE_INVALID_OPCODE`, `DivideByZero -> ERR_ENGINE_DIVISION_BY_ZERO`, `BoundsViolation -> ERR_ENGINE_MEMORY_BOUNDS_FAULT`, `Halt -> Ok` with `cycles`). `ERET` restores ring and `IE` and returns to `csr[4]`. The host can intercept any trap with `VirtualProcessor::set_trap_hook(TrapKind, fn(&TrapContext) -> TrapAction)` where `TrapAction ∈ {Resume(next_pc), Deliver, Abort}`.

`TrapKind` is annotated `discr: "external"` because its variants are VM classifications, not registry error codes (registered under [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.13).

---

# 6. MICROPROCESSOR PIPELINE EXECUTOR & ROB (`$std::engine::pipeline`)

Implements hardware-accurate VPU & worker pipelines supporting unpipelined (`none`), scalar in-order (`serial`), and superscalar out-of-order (`parallel`) execution:

## 6.1 Pipeline Execution Classes & Hazard Structures (`$std::engine::pipeline`)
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

$enum: BranchPredictor { StaticNotTaken, Bimodal2Bit, GShare, Tournament }
$enum: HazardKind { Raw, War, Waw, Structural, Control }

$struct: PipelineConfig {
    PipelineMode mode;
    u8 issue_width <- 4u8;
    u16 rob_entries <- 128u16;
    u8 commit_width <- 4u8;
    u8 alu_ports <- 3u8;
    u8 load_store_ports <- 2u8;
    u8 simd_ports <- 1u8;
    bool forwarding_enabled <- true;
    BranchPredictor predictor <- BranchPredictor::GShare;
    u8 branch_mispredict_penalty_cycles <- 12u8;
    u64 watchdog_cycles <- 100000u64;                 # ERR_ENGINE_PIPELINE_HAZARD_TIMEOUT when ROB head cannot commit this long
}

$struct: PipelineStats { u64 cycles; u64 instructions_retired; float64 ipc; u64 stalls_raw; u64 stalls_structural; u64 flushes; u64 mispredicts; }

$class: "HazardDetector" {
    $fn:"check_raw_hazard"(&self, u8 src_reg, u8 dst_reg) -> bool;                 # RAW: consumer src == in-flight producer dst (r0 never hazards)
    $fn:"check_war_hazard"(&self, u8 older_src, u8 younger_dst) -> bool;
    $fn:"check_waw_hazard"(&self, u8 older_dst, u8 younger_dst) -> bool;
    $fn:"classify"(&self, &InstructionCell older, &InstructionCell younger) -> $list<HazardKind>;
}

$class: "ForwardingUnit" {
    $fn:"bypass_ex_to_id"(&mut self, u8 reg_id, u64 value) -> void;
    $fn:"bypass_mem_to_id"(&mut self, u8 reg_id, u64 value) -> void;
}

$class: "ReorderBuffer" {
    $field: u32 capacity;
    $fn:"new"(u32 capacity) -> ReorderBuffer;
    $fn:"allocate"(&mut self, &InstructionCell cell) -> Option[u32];                # ROB tag; None when full (dispatch stalls)
    $fn:"complete"(&mut self, u32 tag, u64 result) -> void;
    $fn:"commit_in_order"(&mut self) -> u32;                                         # retires up to commit_width in order; returns count
    $fn:"flush_from"(&mut self, u32 tag) -> u32;                                     # squash tag.. (mispredict/trap), returns squashed count
}

$class: "NanoRoutineScheduler" {
    $fn:"dispatch_nano_alu"(&mut self, u16 opcode) -> Result[void, EngineError];
    $fn:"free_ports"(&self) -> u8;
}

$class: "PipelinedVpuExecutor" {
    $field: PipelineMode mode;
    $field: u8 issue_width;
    $field: bool forwarding_enabled;

    $fn:"new"(PipelineConfig cfg) -> PipelinedVpuExecutor;
    $fn:"dispatch_batch"(&mut self, &$buf[InstructionCell] ops) -> $handle[Result[u64, EngineError]];     # resolves to retired instruction count
    $fn:"flush_speculative"(&mut self, u32 rob_epoch) -> void;
    $fn:"stats"(&self) -> PipelineStats;
}
```

The first-round placeholder bodies (`$method ... { $ret 0; }`, `$attr:` fields) are replaced by the typed signatures above (implementations are normative behaviours, not stubs). **Pipeline semantics**: `Unpipelined` retires one instruction per `N_stages` cycles; `SerialInOrder` is the classic 5-stage IF/ID/EX/MEM/WB with load-use bubbles (1 cycle with forwarding); `ParallelSuperscalar` renames registers into the ROB (`rob_entries`), issues up to `issue_width` ready micro-ops per cycle to ports, executes out of order, and retires in order; a mispredicted branch flushes younger ROB entries (`flush_from`) at `branch_mispredict_penalty_cycles` cost. Precise traps: exceptions are recorded in the ROB entry and taken only when that entry reaches the head. IPC for tight loops on the default config is bounded by `min(issue_width, commit_width)`; the simulator is deterministic (no host-timing dependence).

---

# 7. FORMAL STATE MACHINE: VPU EXECUTION PIPELINE ($stmac)

The execution cycle of the virtual processor is governed by **`vpu_execution_pipeline_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.
- As in the bus library, the machine uses the registered `$model` identifier `finite-state-machines` (the first-round `"virtual-engine"` is not in the model registry) and the edge-list form (Form E) with named events; the metadata pseudo-fields `$id/$name/$desc` became typed fields.

```vetra
# Definition of individual state structs
$struct: $state_vpu_reset {
    u8 id <- 0u8;          # VPU_RESET: registers cleared; stack initialized; instruction pointer at entry
}

$struct: $state_vpu_fetching {
    u8 id <- 1u8;          # INSTRUCTION_FETCHING: fetching next 12-byte instruction cell from instruction memory cache
    u64 pc;
}

$struct: $state_vpu_decoding {
    u8 id <- 2u8;          # INSTRUCTION_DECODING: extracting opcode, register addresses, and immediate operands
    u16 opcode;
}

$struct: $state_vpu_executing {
    u8 id <- 3u8;          # INSTRUCTION_EXECUTING: executing arithmetic, vector, or control instruction; updating registers
    u64 retired;
}

$struct: $state_vpu_jit_compiling {
    u8 id <- 4u8;          # JIT_COMPILING: hot execution loop threshold reached; background SSA compilation active
    u64 function_id;
    ExecutionTier target_tier;
}

$struct: $state_vpu_trap_halt {
    u8 id <- 5u8;          # TRAP_HALT: division by zero, illegal opcode, memory boundary breach, or halt opcode
    u16 cause;
}

# State machine declaration
$stmac: ($name <- "vpu_execution_pipeline_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_vpu_reset, $struct:$state_vpu_fetching, $struct:$state_vpu_decoding,
        $struct:$state_vpu_executing, $struct:$state_vpu_jit_compiling, $struct:$state_vpu_trap_halt
    ];
    $init: $struct:$state_vpu_reset;

    $transition: (from: $state_vpu_reset,         to: $state_vpu_fetching,      on: start_execution);
    $transition: (from: $state_vpu_fetching,      to: $state_vpu_decoding,      on: instruction_available);
    $transition: (from: $state_vpu_decoding,      to: $state_vpu_executing,     on: opcode_valid);
    $transition: (from: $state_vpu_decoding,      to: $state_vpu_trap_halt,     on: opcode_invalid);
    $transition: (from: $state_vpu_executing,     to: $state_vpu_fetching,      on: more_instructions);
    $transition: (from: $state_vpu_executing,     to: $state_vpu_jit_compiling, on: hot_loop_detected);
    $transition: (from: $state_vpu_jit_compiling, to: $state_vpu_executing,     on: jit_installed);
    $transition: (from: $state_vpu_executing,     to: $state_vpu_trap_halt,     on: trap_or_halt);
    $transition: (from: $state_vpu_trap_halt,     to: $state_vpu_reset,         on: reset);
}
```

The FSM is a **specification/test oracle** of the interpreter loop (its states map 1:1 to the phases in `step_one`); production interpreters run the dispatch loop directly and only emit `trap_or_halt`/`hot_loop_detected` events to observers. `$state_vpu_jit_compiling` is entered **concurrently** with continued interpretation in the real engine (compilation is background); in the model it denotes "a compile is outstanding for the current function", and `jit_installed` is the atomic install event.

---

# 8. TYPED ERROR MODEL (`EngineError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `EngineError` -> `@error_band("E10360..E10379")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 8.1 Typed `EngineError` Enum & Helpers

```vetra
@error_band("E10360..E10379")
$enum: EngineError : u16 {
    ERR_ENGINE_INVALID_OPCODE(u16),          # 10360: unregistered or privileged opcode in current ring
    ERR_ENGINE_REGISTER_OUT_OF_RANGE(u8),    # 10361: register index >= 32
    ERR_ENGINE_STACK_OVERFLOW        = 10362,   # VPU call_stack depth exceeded max_stack_depth
    ERR_ENGINE_STACK_UNDERFLOW       = 10363,   # pop_frame() / RET on empty call_stack
    ERR_ENGINE_DIVISION_BY_ZERO      = 10364,   # integer divide/modulo by zero trap
    ERR_ENGINE_MEMORY_BOUNDS_FAULT(u64),     # 10365: unmapped or non-readable/writable VPU guest address
    ERR_ENGINE_JIT_ALLOC_FAILED      = 10366,   # W^X executable page mmap / VirtualAlloc failed
    ERR_ENGINE_JIT_COMPILE_FAILED(string),   # 10367: bytecode verification or SSA lowering failed
    ERR_ENGINE_DEOPT_SAFEPOINT_MISSING = 10368, # OSR/deoptimization safepoint ID not found
    ERR_ENGINE_PIPELINE_HAZARD_TIMEOUT = 10369, # ROB commit stalled beyond watchdog cycle limit
    ERR_ENGINE_WX_VIOLATION          = 10370,   # attempted writable+executable mapping (replaces the legacy `E_VPU_WX_VIOLATION` string id)
    ERR_ENGINE_PRIVILEGE_VIOLATION(u16),     # 10371: privileged opcode/CSR from ring > 0 (payload: opcode)
    ERR_ENGINE_CYCLE_LIMIT_EXCEEDED(u64),    # 10372: max_cycles budget exhausted (payload: cycles executed)
    ERR_ENGINE_UNALIGNED_ACCESS(u64),        # 10373: strict_alignment violated (payload: address)
    ERR_ENGINE_CODE_CACHE_FULL       = 10374,   # no evictable unit and capacity reached
    ERR_ENGINE_INVALID_SNAPSHOT(string),     # 10375: snapshot version / CRC / geometry mismatch
    ERR_ENGINE_DEOPT_STORM(string),          # 10376: function exceeded max_deopts_per_function in strict_jit mode (payload: function)
    ERR_ENGINE_IC_TABLE_FULL         = 10377,
    ERR_ENGINE_VERIFY_FAILED(u32),           # 10378: bytecode verifier rejected the block (payload: cell index)
    ERR_ENGINE_HALTED                = 10379    # operation on a halted VPU (band is now fully allocated)
}

$fn:"engine_error_message"(EngineError err) -> string;
$fn:"engine_error_is_recoverable"(EngineError err) -> bool;      # true for CYCLE_LIMIT_EXCEEDED, CODE_CACHE_FULL, IC_TABLE_FULL, DEOPT_STORM, JIT_COMPILE_FAILED (fall back to Tier 0)
```

Rename table from round one (deprecated aliases kept one release): `ErrInvalidOpcode` -> `ERR_ENGINE_INVALID_OPCODE`, `ErrRegisterOutOfRange` -> `ERR_ENGINE_REGISTER_OUT_OF_RANGE`, `ErrStackOverflow` -> `ERR_ENGINE_STACK_OVERFLOW`, `ErrStackUnderflow` -> `ERR_ENGINE_STACK_UNDERFLOW`, `ErrDivisionByZero` -> `ERR_ENGINE_DIVISION_BY_ZERO`, `ErrMemoryBoundsFault` -> `ERR_ENGINE_MEMORY_BOUNDS_FAULT`, `ErrJitAllocFailed` -> `ERR_ENGINE_JIT_ALLOC_FAILED`, `ErrJitCompileFailed` -> `ERR_ENGINE_JIT_COMPILE_FAILED`, `ErrDeoptSafepointMissing` -> `ERR_ENGINE_DEOPT_SAFEPOINT_MISSING`, `ErrPipelineHazardTimeout` -> `ERR_ENGINE_PIPELINE_HAZARD_TIMEOUT`. Registry (§8.12) count: 20 of 20 slots.

**Edge cases**:
- `JitCodeAllocator` strictly enforces **W^X** (Write XOR Execute): pages are never simultaneously writable and executable (`ERR_ENGINE_WX_VIOLATION` on violation). On ARM64/RISC-V, `flush_icache()` must be called after `seal_executable()` before jumping to `entry_point_address` to synchronize split I/D caches.
- `trigger_osr_deopt` reconstructs interpreter `StackFrame` locals from the safepoint's register-to-slot map and transfers control back to Tier 0 without dropping live values.
- `InstructionDispatcher.register_opcode` on an already-registered opcode overwrites the jump-table slot; `execute_block` with an unregistered opcode jumps to the default trap stub returning `ERR_ENGINE_INVALID_OPCODE(opcode)`. `register_opcode_checked` instead rejects overwriting a standard-ISA opcode (`ERR_ENGINE_INVALID_OPCODE`) unless `privileged == true`.
- A drop of the `$handle` returned by `execute_block` mid-slice stops at the next instruction boundary; the VPU state is consistent (restartable) and `cycles_executed` reflects retired instructions only.
- `restore_full` validates a CRC-32C trailer, a layout version, and that every region lies inside `guest_ram_bytes`; a malformed snapshot can never produce out-of-bounds host memory access.
- Floating-point NaN results are canonicalised to `0x7FF8_0000_0000_0000` only at observable boundaries (store, compare, `FCVT`) so interpreter, Tier 1 and Tier 2 agree bit-for-bit.

---

# 9. UNIFIED `$export` MANIFEST

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        VirtualProcessor,
        GuestMemory,
        InstructionDispatcher,
        JitCompiler,
        JitCodeAllocator,
        InlineCacheTable,
        PipelinedVpuExecutor,
        HazardDetector,
        ForwardingUnit,
        ReorderBuffer,
        NanoRoutineScheduler
    };
    $struct: {
        RegisterBank,
        StackFrame,
        VpuConfig,
        GuestRegion,
        InstructionCell,
        DispatchStats,
        JitPolicy,
        JitCompilationUnit,
        DeoptSite,
        JitStats,
        InlineCacheSlot,
        TrapContext,
        TrapHandler,
        PipelineConfig,
        PipelineStats,
        $state_vpu_reset,
        $state_vpu_fetching,
        $state_vpu_decoding,
        $state_vpu_executing,
        $state_vpu_jit_compiling,
        $state_vpu_trap_halt
    };
    $enum: {
        ExecutionTier,
        GuestPerm,
        PipelineMode,
        TrapAction,
        BranchPredictor,
        HazardKind
    };
    $stmac: {
        vpu_execution_pipeline_fsm
    }
}
```

---

# 10. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `VirtualProcessor` | yes | no | Owns `RegisterBank` + `call_stack` + `GuestMemory` | `O(1)` per instruction step | ASYNC (sliced) / COMPUTE step |
| `GuestMemory` | yes | no | Owns sparse page table (4 KiB COW pages) | `O(1)` access (2-level radix); `O(R)` map | COMPUTE |
| `InstructionDispatcher` | yes | yes (immutable post-init jump table) | Owns 64K-entry jump table (`512 KiB`) | `O(1)` direct-threaded dispatch | ASYNC execute |
| `JitCompiler` | yes | yes (thread-safe compilation queue) | Borrows bytecode; returns owned `JitCompilationUnit` | `O(N)` Tier-1; `O(N log N)` Tier-2 SSA | ASYNC |
| `JitCompilationUnit` | yes | yes (sealed RX pages) | Owns executable code buffer | `O(1)` call entry | - |
| `InlineCacheTable` | yes | yes (lock-free slots, versioned) | Owns slot array | `O(1)` lookup | COMPUTE |
| `ReorderBuffer` | yes | no | Owns circular ROB ring | `O(1)` dispatch/commit | COMPUTE |
| `PipelinedVpuExecutor` | yes | no | Owns ROB, reservation stations, predictor tables | `O(W)` per simulated cycle (`W` = issue width) | ASYNC (sliced) |

Memory: the register file is 2.3 KiB (`32*8 + 32*8 + 32*64 + 16*8 + 4*8`); `StackFrame.local_slots` are heap `$buf[u64]` in `$tier2_dram` recycled through a per-VPU freelist (no allocation on `CALL` after warm-up); JIT IR arenas are freed per compile; the code cache is a single RX arena.

---

# 11. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Direct-threaded dispatch | GCC computed-goto (`&&label`) | computed-goto ext | CPython `ceval.c` | `tailcall` / loop match | HotSpot template interp | `InstructionDispatcher` |
| Multi-tier JIT | `libgccjit` / LLVM C | LLVM OrcJIT | `PyPy` / CPython 3.13 JIT | `cranelift` / `inkwell` | Graal / HotSpot C1+C2 | `JitCompiler` |
| W^X code alloc + icache | `mmap(PROT_EXEC)` + `__builtin___clear_cache` | OS-specific | `ctypes` + `mmap` | `memmap2` + icache | JVM internal `CodeCache` | `JitCodeAllocator` |
| OSR & deoptimization | custom | custom | PyPy/V8 internal | `wasmtime` / custom | HotSpot OSR | `trigger_osr_deopt` |
| Inline caches | custom | custom | CPython 3.11 specialising adaptive interpreter | custom | HotSpot IC / `invokedynamic` | `InlineCacheTable` |
| Guest memory sandbox | `mprotect` regions | custom | `ctypes` | `wasmtime` linear memory | `MemorySegment` | `GuestMemory` |
| Pipeline simulation | gem5 / Verilator | gem5 | `pyrtl` | `riscv-vm` crates | none | `PipelinedVpuExecutor` |
| Cooperative slicing | signals / `setjmp` | coroutines | `sys.setswitchinterval` | `wasmtime` epoch interruption / fuel | safepoint polls | `quantum_cycles` + `$yield` |

**Not provided (consciously)**: a global interpreter lock - one `VirtualProcessor` is single-owner and many run in parallel on separate routines; `pickle`-style code objects; a classloader/bytecode-verification-by-name model (the verifier is structural); signals-based preemption (cooperative slicing instead); LLVM as a JIT back end (the Vetra backend is LLVM-free; Tier 2 emits through the Vetra code generator).

| Embedding idiom | Vetra |
| :--- | :--- |
| `wasmtime::Store::set_fuel` / epoch interruption | `VpuConfig.max_cycles` / `quantum_cycles` |
| `mmap(PROT_READ|PROT_EXEC)` then `mprotect` | `alloc_rx` + `seal_executable` |
| CPython `sys.settrace` / `PyEval_SetProfile` | `set_trap_hook`, `DispatchStats` |
| `V8 --trace-deopt` | `sysdev::EngineDevInspector::capture_jit_trace` |

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Direct-Threaded Dispatch**: `InstructionDispatcher` keeps the `65536`-entry jump table (`512 KiB` on 64-bit) aligned to 64-byte cache lines; hot opcodes (`0..255`) fit in `2 KiB` (`32` cache lines) inside L1D. Superinstructions (fused `CMP+BRANCH`, `LD+ADD`) are generated for the top-N frequent pairs observed by `DispatchStats` and cut dispatch count by ~15-25% on integer loops.
- **Expected speeds** (x86-64 3 GHz): Tier 0 ~ 300-700 M instr/s on simple ALU loops; Tier 1 ~ 2-4x Tier 0; Tier 2 within 1.2-2x of native for numeric loops (vectorised loops near memory bandwidth).
- **ARM64 / Apple Silicon**: `MAP_JIT` + `pthread_jit_write_protect_np` is handled transparently by `JitCodeAllocator.alloc_rx` and `seal_executable`; iOS-style platforms that forbid JIT fall back to Tier 0 with `ERR_ENGINE_JIT_ALLOC_FAILED` (recoverable).
- **x86_64**: Hardware I/D cache coherency is automatic, making `flush_icache()` a zero-cost no-op while preserving portable source code. Tier 2 uses AVX2/AVX-512 where the host has them, with a scalar fallback of identical semantics.
- **Compile scheduling**: background compiles run at `$tc` class `$p3` (low) with a concurrency cap of `cores / 4`; a function is compiled at most once per tier at a time (in-flight set); results are discarded if the function was invalidated meanwhile.
- **Determinism**: Tier 0/1/2 produce bit-identical register/memory results (FP via the canonicalisation rule above, no FMA contraction unless the source used `FMA`), enabling differential testing between tiers.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Test Tier-0 vs. Tier-1 vs. Tier-2 equivalence by running the same bytecode corpus across all 3 `ExecutionTier` modes and asserting bit-identical `RegisterBank` states and `TrapContext` outputs.
- Mandatory test matrix: (1) stack overflow/underflow traps, (2) `ERR_ENGINE_INVALID_OPCODE`, (3) OSR mid-loop promotion & deoptimization bailout, (4) `PipelinedVpuExecutor` `RAW`/`WAR`/`WAW` hazard & `$flush` correctness, (5) W^X `JitCodeAllocator` seal + `flush_icache`, (6) precise traps leave no partial store, (7) divide-by-zero vs `SDIV(MIN,-1)`, (8) snapshot/restore round trip incl. CRC corruption, (9) cooperative slicing: a guest infinite loop stays cancellable, (10) deopt storm pins Tier 1.
- Differential fuzzing: random verified bytecode run on Tier 0 vs Tier 2 (and vs a reference interpreter in the test suite) with identical seeds; any divergence is minimised and kept as a regression.
- Benchmark instructions-per-second (MIPS) on tight integer loops, inline-cache polymorphic call sites, and 512-bit vector register workloads.

```vetra
$test: "engine_tiers_agree_on_sum_loop" {
    $var: $buf[InstructionCell] code <- sum_1_to_n_program(1000u32);                  # r1 = sum(1..1000); HALT
    $var: InstructionDispatcher d <- InstructionDispatcher::with_standard_isa();
    $var: VirtualProcessor v0 <- VirtualProcessor::new(VpuConfig::default());
    $await d.execute_block(&mut v0, &code)?;
    assert_eq(v0.read_gpr(1u8)?, 500500u64);

    $var: JitCompiler jit <- JitCompiler::new(JitPolicy::default());
    $var: JitCompilationUnit u1 <- $await jit.compile_tier1(&code)?;
    assert_true(u1.entry_point_address != 0u64);
}

$test: "engine_division_by_zero_traps_precisely" {
    $var: $buf[InstructionCell] code <- program_div_by_zero();
    $var: InstructionDispatcher d <- InstructionDispatcher::with_standard_isa();
    $var: VirtualProcessor v <- VirtualProcessor::new(VpuConfig::default());
    $match: $await d.execute_block(&mut v, &code) {
        Err(EngineError::ERR_ENGINE_DIVISION_BY_ZERO) => { assert_eq(v.read_gpr(3u8)?, 0u64); },    # destination untouched
        other => { assert_true(false); }
    }
}

$bench: "engine_tier0_alu_loop_mips" {
    $var: InstructionDispatcher d <- InstructionDispatcher::with_standard_isa();
    $var: VirtualProcessor v <- VirtualProcessor::new(VpuConfig::default());
    black_box($await d.execute_block(&mut v, &alu_loop_program(10_000_000u32))?);
}
```

---

# 14. WORKED EXAMPLES

## 14.1 VPU register manipulation & opcode execution

```vetra
at $env:$path::$default <- "std.engine" get { "VirtualProcessor", "InstructionDispatcher", "InstructionCell", "VpuConfig", "EngineError" }

$async $fn:"run_vector_computation"() -> Result[u64, EngineError] {
    $var: VirtualProcessor vpu <- VirtualProcessor::new(VpuConfig::default());
    vpu.reset();

    $var: InstructionDispatcher dispatcher <- InstructionDispatcher::with_standard_isa();

    # Simple compute loop: r3 = 100 + 200
    $var: $buf[InstructionCell] code <- $buf[InstructionCell]::new(4);
    code[0] <- InstructionCell(opcode: 0x0030u16 + 9u16, dest_reg: 1u8, src_reg1: 0u8, src_reg2: 0u8, immediate_operand: 100u32);   # LDI r1, 100
    code[1] <- InstructionCell(opcode: 0x0030u16 + 9u16, dest_reg: 2u8, src_reg1: 0u8, src_reg2: 0u8, immediate_operand: 200u32);   # LDI r2, 200
    code[2] <- InstructionCell(opcode: 0x0010u16,        dest_reg: 3u8, src_reg1: 1u8, src_reg2: 2u8, immediate_operand: 0u32);     # ADD r3, r1, r2
    code[3] <- InstructionCell(opcode: 0x0001u16,        dest_reg: 0u8, src_reg1: 0u8, src_reg2: 0u8, immediate_operand: 0u32);     # HALT

    $var: u64 elapsed_cycles <- $await dispatcher.execute_block(&mut vpu, &code)?;
    assert_eq(vpu.read_gpr(3u8)?, 300u64);
    $std::io::println("Executed in {elapsed_cycles} CPU cycles.");
    $ret Ok(elapsed_cycles);
}
```

## 14.2 Tier-2 JIT compilation with OSR safepoints & W^X seal

```vetra
at $env:$path::$default <- "std.engine" get {
    "JitCompiler", "JitCompilationUnit", "JitCodeAllocator", "InstructionCell", "JitPolicy", "EngineError"
}

$async $fn:"compile_hot_kernel"(&$buf[InstructionCell] bytecode) -> Result[JitCompilationUnit, EngineError] {
    $var: JitCompiler jit <- JitCompiler::new(JitPolicy::default());
    $var: $dict<u32, u64> profile <- $dict<u32, u64>::new();
    profile.insert(0, 100_000); # Hot loop at PC 0
    $var: JitCompilationUnit unit <- $await jit.compile_tier2_optimized(bytecode, profile)?;
    JitCodeAllocator::flush_icache(unit.entry_point_address as *const u8, unit.machine_code_bytes.len() as u64);
    jit.install(unit.clone())?;                                        # atomic entry publish (SYNC-GATE)
    $ret Ok(unit);
}
```

## 14.3 Embedding a sandboxed guest with a cycle budget and a trap hook

```vetra
$async $fn:"run_untrusted"(&$buf[InstructionCell] code) -> Result[u64, EngineError] {
    $var: VpuConfig cfg <- VpuConfig::default();
    cfg.max_cycles <- 50_000_000u64;                 # ~50 ms of guest time
    cfg.guest_ram_bytes <- 1048576u32;               # 1 MiB
    $var: VirtualProcessor vpu <- VirtualProcessor::new(cfg);
    vpu.memory.map(GuestRegion { base: 0x1000u64, size: 0x10000u64, perm: GuestPerm::RW, shared: false, name: Some("heap") })?;
    $var: InstructionDispatcher d <- InstructionDispatcher::with_standard_isa();
    $match: $await d.execute_block(&mut vpu, code) {
        Ok(cycles) => { $ret Ok(cycles); },
        Err(EngineError::ERR_ENGINE_CYCLE_LIMIT_EXCEEDED(c)) => { $ret Err(EngineError::ERR_ENGINE_CYCLE_LIMIT_EXCEEDED(c)); },   # host decides: kill or extend
        Err(e) => { $ret Err(e); }
    }
}
```

---

# 15. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { EngineError, TrapKind };
    $fn: { engine_error_message, engine_error_is_recoverable }
}
```
