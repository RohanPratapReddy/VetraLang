# END-TO-END CODE DEBUG ENGINE SPECIFICATION (RUNTIME & HARDWARE INTROSPECTION)

- **NOTE**: This specification defines the complete end-to-end architecture, debug subsystems, hardware introspection interfaces, and diagnostic protocol of the native **Code Debug Engine**. For developer-facing inspectors across WebUI, TUI, CLI, Firmware (`SWD`/`RTT`/`defmt`), Daemons/Kernels/Engines/Drivers (`Lockdep`, `MMIO` diffs, `JIT` deopt traces), and GUI widget trees, see the [`$std::devtools`](../std/devtools/std-devtools-library.md) package.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. For Phase-0 debugger `__xxx__` controls (`__dbg_*__`, `__stackpointer__`, `__addr_trans_table__`, `__addr_ref_table__`) and anti-dunder class rules (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. DEBUG ENGINE ARCHITECTURAL OVERVIEW & DEBUGGING PROTOCOL

## 1. Engine Core Architecture & Introspection Layers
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

## 2. Debug Session Lifecycle & Host Communication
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

---

# 2. BREAKPOINTS, WATCHPOINTS & HARDWARE TRAPS

The debug engine manages hardware-assisted and software-patched traps with zero runtime overhead when disengaged.

## 1. Software Breakpoints ($breakpoint)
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

## 2. Hardware Debug Registers & Instruction Breakpoints
- Hardware breakpoints execute without code mutation, making them safe for read-only `.text` sections and ROM:
  - **x86-64 Architecture**: Utilizes Debug Registers `DR0`–`DR3` (storing 64-bit linear addresses), `DR6` (Debug Status Register indicating trap source), and `DR7` (Debug Control Register configuring local/global enable and execution modes).
  - **ARM64 Architecture**: Utilizes Breakpoint Value Registers (`DBGBVR0`–`DBGBVR15`) and Breakpoint Control Registers (`DBGBCR0`–`DBGBCR15`).

## 3. Data Watchpoints ($watchpoint)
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

## 4. In-Process Fast Condition Evaluation
- Conditional breakpoints evaluate conditions via JIT-compiled inline stubs in the target process address space, avoiding thousands of expensive kernel context switches when conditions evaluate to false.

---

# 3. EXECUTION CONTROL, STEPPING & TIME-TRAVEL DEBUGGING (TTD)

## 1. Stepping Subsystem ($step_in, $step_over, $step_out, $stepi)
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

## 2. Multi-Core & Per-Handle Stepping Isolation
- In multi-core and multi-handle environments, stepping a single handle (`$handle: "h_ingest"`) can cause deadlocks if other handles are frozen.
- **Stepping Modes**:
  - `freeze_all`: Halts all other hardware threads and handles while stepping the active handle.
  - `independent`: Allows background handles to continue running while stepping the active handle.

```vetra
dbg.set_stepping_mode(mode: independent, target_handle: "h_ingest");
```

## 3. Time-Travel Debugging (TTD) & Record/Replay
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

---

# 4. CALL STACK UNWINDING, FRAME INSPECTION & REGISTER STATE CAPTURE

## 1. Frame-Pointerless Call Stack Unwinding (CFI / .eh_frame)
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

## 2. Register State Inspection Across Architectures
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

## 3. GPU Warp & SIMT State Capture
- Inspects GPU compute warps (NVIDIA) and wavefronts (AMD):
  - Programs Counters per warp.
  - **Active Lane Mask**: 32-bit or 64-bit mask showing which SIMT threads are active and which are masked off by branch divergence.
  - Register files allocated per CUDA thread.

---

# 5. MEMORY INSPECTION, SANITIZERS & CACHE SNOOPING

## 1. Address Sanitizer Subsystem ($asan)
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

## 2. Undefined Behavior & Memory Initialization Sanitizer ($msan / $ubsan)
- **Uninitialized Memory Reads**: Traps reads of memory buffers before initialization has occurred.
- **Alignment Violations**: Traps misaligned vector load/store instructions (`MOVAPS`, `VMOVUPS`).
- **Integer Arithmetic Traps**: Flags signed integer overflow/underflow, divide-by-zero, and invalid bit-shift operands.

## 3. Persistent Heap Arena & Leak Analyzer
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

## 4. Cache Line Snooping & Coherence Verification
- Inspects cache line state (`Modified`, `Exclusive`, `Shared`, `Invalid`) across physical cores.
- Verifies that `$clflush` successfully invalidated cache lines and `$clwb` wrote dirty data to DRAM.

---

# 6. DEBUGGING THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)

The debug engine houses dedicated diagnostic analyzers tailored for each of the 4 execution models:

## 1. SISE Debugging (Single Instruction Single Execution)
- **Deterministic Cycle Validation**: Monitors hard real-time execution loops to verify that cycle counts remain deterministic across iterations.
- **Jitter & Latency Analysis**: Traps unexpected interrupt handling or cache miss delays that cause timing jitter.

```vetra
$dbg_concurrency: ($model <- SISE){
    $target_loop: "sise_realtime_loop";
    $max_allowable_jitter_cycles: 12;
    $trap_on_jitter: true;
}
```

## 2. SIME Debugging (Single Instruction Multiple Execution)
- **Vector Lane Value Inspector**: Inspects each vector element across 128-bit, 256-bit, and 512-bit vector units.
- **SIMD Divergence & Lane Predication Profiler**: Visualizes which threads in a warp or vector lane are active during branch conditions (`if-else`), quantifying SIMD efficiency loss.

```vetra
$dbg_concurrency: ($model <- SIME){
    $target_kernel: "sime_vector_engine";
    $inspect_lanes: true;
    $log_divergence: true;           # logs execution cycles wasted on masked-out lanes
}
```

## 3. MISE Debugging (Multiple Instruction Single Execution)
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

## 4. MIME Debugging (Multiple Instruction Multiple Execution)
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

## 1. Queue Depth & Latency Inspection ($p0, $p1, $p2)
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

## 2. Backpressure Watermark Event Tracing
- Traps and logs transitions across queue capacity thresholds:
  - Engagement of backpressure when fill exceeds `$high_watermark` (e.g. 85%).
  - Disengagement of backpressure when fill falls below `$low_watermark` (e.g. 40%).
  - Logs backpressure actions executed (`throttle`, `pause`, `drop`, `reroute`).

## 3. Bus & DMA Contention Analysis
- Diagnoses memory bandwidth bottlenecks and PCIe/CXL link saturation across multiple competing worker handles.

---

# 8. STATE MACHINE DEBUG ENGINE ($stmac)

## 1. The State Struct Invariant & Atomic Transition Tracing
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

## 2. Guard Condition Evaluation Inspector
- Evaluates transition guards in real-time, logging exactly why a state transition passed or failed.

## 3. Continuous Integration Numerical Solvers Stability (Euler / RK4)
- For continuous linear and non-linear systems, the debug engine monitors numerical stability:
  - Detects step-size stiffness, truncation error accumulation, and runaway numerical divergences.

## 4. Chaotic Orbit Attractor Divergence Inspector
- For non-linear chaotic systems (e.g., Lorenz attractor), the inspector tracks orbit divergence:
  - Flags when trajectory drift between synchronized instances exceeds the Lyapunov threshold (`>>>`).

---

# 9. STREAMING PIPELINE DEBUGGING ($pl)

## 1. Pipelined Stream Peeking (|>)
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

## 2. Async Task & Acknowledgment Tracer (async, await, ack)
- Tracks every lightweight async thread spawned by `$async`.
- Verifies that every consumed buffer receives an explicit `ack` signal.
- Identifies unacknowledged buffers causing memory leaks or upstream pipeline backpressure stalls.

## 3. Stage Bottleneck & Latency Profiling
- Measures execution time spent in each individual stage to construct flame graphs and isolate compute bottlenecks.

---

# 10. POLYGLOT FOREIGN BRIDGE DEBUGGER ($translate: true)

## 1. Cross-Boundary Stack Unwinding
- Seamlessly bridges native execution frames and foreign language execution frames (C++, Python, Rust):
  - When native code calls a translated Python kernel, the debug engine unwinds both the native C stack and the Python interpreter virtual frame stack.

```vetra
$unwind_polyglot: {
    $frame: 0 { $lang: "native";  $fn: "matrix_dot";           $pc: 0x7FFF0010; }
    $frame: 1 { $lang: "python";  $fn: "forward_pass";         $file: "model.py"; $line: 42; }
    $frame: 2 { $lang: "native";  $fn: "data_ingest_pipeline"; $pc: 0x7FFF0080; }
}
```

## 2. Python GIL State & Contention Profiler
- Tracks Python Global Interpreter Lock (GIL) transitions:
  - Verifies that `$gil: release` was invoked before intensive multi-core computations.
  - Warns if worker handles stall waiting to acquire the GIL (`$gil: acquire`).

## 3. DLPack Zero-Copy Tensor Pointer Validation
- Audits shared tensor pointers (`<&->`):
  - Validates underlying memory address bounds, byte strides, data type sizes, and device memory residency (CPU DRAM vs GPU VRAM).

---

# 11. CISC (x86-64) VS. RISC (ARM64) VS. GPU DEBUG ENGINE MATRIX

The debug engine abstracts architectural differences through a unified diagnostic interface:

| Debug Feature | x86-64 CISC Architecture | ARM64 RISC Architecture | GPU Accelerator Debugger |
| :--- | :--- | :--- | :--- |
| **Hardware Breakpoints** | `DR0`–`DR3` + `DR7` control register | `DBGBVRn` / `DBGBCRn` registers | Hardware instruction breakpoint traps |
| **Data Watchpoints** | `DR0`–`DR3` (read/write condition in `DR7`) | `DBGWVRn` / `DBGWCRn` registers | Global/Shared memory address watchpoints |
| **Software Trap Opcode** | `0xCC` (`INT 3`) | `0xD4200000` (`BRK #0`) | `BPT` (Breakpoint Trap) instruction |
| **Single-Step Flag** | `RFLAGS.TF` (Trap Flag) | `PSTATE.SS` (Software Step) | Single-warp clock-step execution |
| **Instruction Tracing** | Intel Processor Trace (Intel PT) | ARM CoreSight ETM / ITM | NVIDIA NVBit / AMD ROCm Tracer |
| **Stack Unwinding CFI** | `.eh_frame` (DWARF CFA = RSP/RBP + off) | `.eh_frame` (DWARF CFA = SP/X29 + off) | NVIDIA `.nv_fatbin` Call Frame Tables |
| **Vector State Capture** | AVX-512 `ZMM0`–`ZMM31` (512-bit) | SVE2 `Z0`–`Z31` + `P0`–`P15` masks | SIMT 32-thread / 64-thread Vector Regs |
| **Memory Consistency Races** | Total Store Order (TSO) race detection | Weakly Ordered Memory race checks | Warp synchronization & Barrier race checks |
| **Shadow Memory Mapping** | Fixed high-address shadow mapping | Top-Byte Ignore (TBI) shadow tags | Unified Virtual Memory (UVM) shadow |---

# 12. BOOTSTRAP INTROSPECTION & COMPILER MISCOMPILATION DIAGNOSTICS

## 1. Debugging the Unbootstrapped Compiler (Early-Stage Diagnostic Pipeline)
During the early phases of bootstrapping (Stage 0 $\rightarrow$ Stage 1 $\rightarrow$ Stage 2), the compiler is compiling itself, but full DWARF v5 or CodeView debug symbols, runtime stack unwinding tables, and address sanitizers might not yet be functional.
The **Code Debug Engine** provides a dedicated bootstrap introspection mode (`$std::debug::bootstrap`):
- **Raw AST Node Inspection**: Dumps pre-lowered AST node structures with source code coordinates directly to console streams.
- **SSA Virtual Register Tracing**: Captures value flow across virtual registers (`%0`, `%1`, ...) before register allocation to detect incorrect constant folding or dead-code elimination.
- **Control Flow Graph (CFG) Verifier**: Runs graph reachability and dominator tree validation after every optimization pass to identify broken basic block branches.

```
       Stage 1 Compiler Source (.vtra)
                      |
           [Front-End Parser] ------> [Debug Hook: AST Structure Dump]
                      |
           [Mid-End SSA Lowering] --> [Debug Hook: SSA Value Flow Trace]
                      |
           [Optimization Passes] ---> [Debug Hook: Pass Differential Auditor]
                      |
           [Back-End Code Gen] -----> [Debug Hook: Binary Instruction Disassembler]
                      |
           Emitted Stage 2 Binary
```

## 2. Compiler Miscompilation Bug Hunting (Bisection & Hash Comparison)
A critical challenge in self-hosting compilers is a "miscompilation": when Stage 1 introduces a subtle bug that compiles valid code incorrectly, causing the resulting Stage 2 compiler to crash or generate invalid executables.
The debug engine provides automated miscompilation bisection:
1. **Per-Function Object Diffing**: Compares the `.text` byte sequences of individual functions between Stage 2 and Stage 3 to isolate the exact functions containing diverging machine code.
2. **Pass Bisection Engine**: Automatically toggles optimization passes (e.g. LICM, Loop Unrolling, Vectorization, Escape Analysis) using binary search to identify the single optimization pass responsible for generating corrupted instructions.
3. **Reproducibility Comparator**: Verifies whether code differences are benign (such as non-deterministic symbol ordering or timestamp padding) or true semantic miscompilations.

## 3. Time-Travel Debugging (TTD) of Compiler Phases
The debug engine's Time-Travel Debugging subsystem records instruction traces and memory writes during self-hosting compilation runs:
- Allows compiler developers to step backwards (`step_back`) through the compiler's own execution to trace where an SSA variable was assigned an incorrect type or value.
- Reconstructs compiler stack frames and lexical scopes at the exact point of compiler crash or assertion failure without rerunning the entire build pipeline.

## 4. Bootstrap Debugger State Machine

Every state in the bootstrap debugging lifecycle is modeled strictly as an individual `$struct`.

````vetra
$package: $std::debug::bootstrap;

$struct: $state_dbg_bootstrap_attached {
    $field: target_stage: $u8;       // Stage 0, 1, or 2
    $field: compiler_pid: $u32;
    $field: session_timestamp: $u64;
}

$struct: $state_dbg_compiler_pass_tracing {
    $field: active_pass_name: $str;
    $field: ir_instruction_count: $u64;
    $field: pass_duration_us: $u64;
}

$struct: $state_dbg_ir_verification_active {
    $field: basic_blocks_checked: $u32;
    $field: dominator_tree_valid: $bool;
    $field: ssa_def_use_valid: $bool;
}

$struct: $state_dbg_miscompile_detected {
    $field: offending_pass: $str;
    $field: function_symbol: $str;
    $field: divergence_offset: $u64;
    $field: expected_hash: [$u8; 32];
    $field: actual_hash: [$u8; 32];
}

$struct: $state_dbg_bootstrap_verified_clean {
    $field: total_passes_verified: $u32;
    $field: functions_audited: $u64;
    $field: zero_regressions_confirmed: $bool;
}

$struct: $state_dbg_ttd_rewinding {
    $field: target_pass_index: $u16;
    $field: restored_ssa_snapshots: $u32;
    $field: watchpoint_rearmed: $bool;
}

$stmac: bootstrap_debug_session_fsm {
    $initial: $state_dbg_bootstrap_attached;

    $transition: $state_dbg_bootstrap_attached -> $state_dbg_compiler_pass_tracing;
    $transition: $state_dbg_compiler_pass_tracing -> $state_dbg_ir_verification_active;
    $transition: $state_dbg_ir_verification_active -> $state_dbg_compiler_pass_tracing;
    $transition: $state_dbg_ir_verification_active -> $state_dbg_miscompile_detected;
    $transition: $state_dbg_ir_verification_active -> $state_dbg_bootstrap_verified_clean;
    $transition: $state_dbg_miscompile_detected -> $state_dbg_ttd_rewinding;
    $transition: $state_dbg_ttd_rewinding -> $state_dbg_compiler_pass_tracing;
}
````

## 5. Bootstrap Debugger Classes & Implementations

````vetra
$package: $std::debug::bootstrap;

$struct: CompilerPassTraceRecord {
    $field: pass_index: $u16;
    $field: pass_name: $str;
    $field: pre_pass_ir_hash: [$u8; 32];
    $field: post_pass_ir_hash: [$u8; 32];
    $field: instructions_eliminated: $u32;
}

$class: BootstrapDebugger {
    $field: target_stage: $u8;
    $field: pass_records: [CompilerPassTraceRecord; 64];
    $field: recorded_passes_count: $u32;
    $field: miscompilation_found: $bool;

    $fn: new(stage: $u8) -> BootstrapDebugger {
        $return BootstrapDebugger {
            target_stage: stage,
            pass_records: [CompilerPassTraceRecord { pass_index: 0, pass_name: "", pre_pass_ir_hash: [0; 32], post_pass_ir_hash: [0; 32], instructions_eliminated: 0 }; 64],
            recorded_passes_count: 0,
            miscompilation_found: $false
        };
    }

    $fn: audit_pass(&mut self, pass_name: $str, pre_hash: [$u8; 32], post_hash: [$u8; 32], pruned_count: $u32) -> $bool {
        $if self.recorded_passes_count < 64 {
            self.pass_records[self.recorded_passes_count as $usize] = CompilerPassTraceRecord {
                pass_index: self.recorded_passes_count as $u16,
                pass_name: pass_name,
                pre_pass_ir_hash: pre_hash,
                post_pass_ir_hash: post_hash,
                instructions_eliminated: pruned_count
            };
            self.recorded_passes_count += 1;
            $return $true;
        }
        $return $false;
    }

    $fn: bisect_miscompilation(&mut self, stage2_hashes: [[$u8; 32]; 32], stage3_hashes: [[$u8; 32]; 32], count: $u32) -> $i32 {
        $for i in 0..count {
            $let mut match_ok = $true;
            $for b in 0..32 {
                $if stage2_hashes[i as $usize][b as $usize] != stage3_hashes[i as $usize][b as $usize] {
                    match_ok = $false;
                    $break;
                }
            }
            $if !match_ok {
                self.miscompilation_found = $true;
                $return i as $i32; // Returns index of first diverging function
            }
        }
        $return -1; // Clean
    }
}
````

---

# 13. CONCURRENT ROUTINE, PIPELINE TIMING & WORKER POOL DEBUGGER

Debugging massively concurrent systems spanning tens of thousands of routines and superscalar pipelines requires structured visibility across all H-T-W-R layers:

## 1. Live Multi-Scale Routine & Continuation Frame Inspector
- **`dbg_dump_routines [--tier=routine|micro|nano|all]`**: Enumerates every active `$routine`, reconstructs logical async await chains from stackless `$micro_frame` structs (`$tny-ptr` table walk), and inspects pinned `$nano_reg_ctx` slots without stopping unrelated real-time `$p0` rings.

## 2. Microprocessor Pipeline Stage & Hazard Timeline Visualizer
- Captures cycle-accurate stage occupancy matrices across `$latch` boundaries and `$rob` slots for `none`, `serial`, and `parallel` pipelines:

```text
Cycle | IF       | ID       | EX (W=2)       | MEM      | WB / ROB Retire | Hazard Event
------+----------+----------+----------------+----------+-----------------+------------------------
C04   | pkt#104  | pkt#103  | pkt#101, #102  | pkt#100  | pkt#099         | EX >>| ID ($forward ok)
C05   | pkt#105  | pkt#104  | [STALL BUBBLE] | pkt#102  | pkt#100, #101   | $tc $high_watermark hit
C06   | [FLUSH]  | [FLUSH]  | pkt#104        | -        | pkt#102         | ROB branch squash @ #103
```

## 3. `$chan` / `$select` Wait-For Deadlock Detector & `$tc` Work-Steal Heatmaps
- **Wait-For Cycle Graph**: Periodically traverses blocked `$routine` and `$micro_routine` wait nodes across `$chan<T>` queues and `$select` arms, flagging circular waits (`R_a -> ch1 -> R_b -> ch2 -> R_a`) immediately with exact line attribution.
- **`dbg_tc_heatmap`**: Visualizes per-SMT-hyperthread Chase-Lev deque depths, sibling vs. cross-socket `$steal` frequencies, `$tc` watermark stall durations, **simultaneous `CPU + GPU + MPU` co-execution utilization lanes**, live **`CPU ↔ GPU ↔ MPU` compute-offload / `RAM/VRAM ↔ Storage` spill events** (`anti_oom`, `anti_cpufull`, `anti_gpufull`), barrier-free cross-fetch traffic (`GPU -> CPU DRAM`, `CPU -> GPU VRAM`, `MPU -> DRAM/VRAM`), **host/VPS-wide multi-`.vtra` `task_namespace_id` occupancy, `2^k` exponential clone spawn / minimal-traffic despawn timelines (`$got_shard_clone`, `$tc_worker_clone`, `$sp_mover_clone`), clone heartbeat failover (`E8311`), hardware ECC `CE`/`DUE` scrub & page-retirement counters (`E8312`), `PWR_FAIL` flush telemetry (`E8313`), single-slot lossless AEAD checkpoint compression ratios / `$boot_hot_ckpt_zone` TTLs (`E8314`), async `$async_shadow_ring` queue latency, shadow EBR flip duration (`ns`), `$anti_thrash_cooldown_us` hysteresis windows, `bg_bw_cap_pct <= 15%` bandwidth enforcement, and any `L1`–`L5` catastrophic fallback / `$tier5_storage` WAL activations (`E8309`)** emitted lock-free by `dbg_trace_elastic_route(...)`.

## 4. Hardware-Assisted DWARF/DAP Telemetry & Reverse-Execution Pipeline (`$pl`)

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

## 1. EOL Optional-Semicolon Line & Sub-Segment Mapping
- **Line-Table Alignment**: Because `;` is optional at line endings (`compilation-engine.md`), the Debug Engine maps each EOL virtual `$TOK_SEMI` directly to a DWARF v5 / DAP source coordinate `(line, stmt_col_span)` so `$step_over` / `$step_in` advance cleanly line-by-line without requiring trailing semicolons. When multiple `;`-separated statements share one physical line (or when Best-Practice `;` terminators are present), sub-statement column spans remain individually steppable.
- **Directive Filtering**: Watch expressions and `$breakpoint` resolvers inspect the active `$iffn`/`$ifcls`/`$ifstruct`...`$endif` state from DWARF compile-unit tables so disabled branches are grayed out / unbreakable with explicit `BreakpointUnverified_InactiveDirective` status.

## 2. Two Pseudo-Parallel-Concurrent Debugger Workers with Slight Delta ($\Delta$) (`__par_dep__` / `__dep_delta__`)
- **Worker 1 (`Debugger Lead Symbol & Relocation Indexer`, cursor $t + \Delta$)**: Runs slightly ahead of interactive stepping/inspection (`__dep_delta__`) to populate `ConcurrentFwdSymTable`, DWARF v5 DIE cross-references, and JIT symbol maps—ensuring that watch expressions, `$eval` probes, conditional breakpoints, and type previews referencing `$fn`/`$cls`/`$struct`/containers declared *further down in the file* resolve instantaneously even before execution reaches those source lines.
- **Worker 2 (`Debugger Trailing Stepper & TTD Rewinder`, cursor $t$)**: Trails by $\Delta$ driving single-instruction/source stepping, `DR0`–`DR7`/`DBGBVR` hardware traps, and Time-Travel Debugging (`rewind`/`replay`) with zero dependency-order failures.
- **Phase-0 Control & Best Practice**: Honors `__par_dep__` (`"on"`/`"off"`) and `__dep_delta__` ([dunder-variables-and-special-identifiers.md](../conventions/dunder-variables-and-special-identifiers.md)). Keeping independent types/helpers at the top and dependent logic below remains best practice so live watches and stack traces match natural reading order.

---

# 15. DYNAMIC DEBUG & WATCHPOINT HOOKS (`$std::hooks`)

The Debug Engine connects directly to [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks::engines` & `$std::hooks::code_segments`) so live debugging sessions can attach and detach `RemovableHandle` watchpoints without recompiling:
- **Compiler & Pass Introspection (`CompilerPassHookPoint`)**: Attach `OnAstParse`, `OnSsaLower`, `OnOptPass`, and `OnJitEmit` hooks to dump IR diffs or bisect miscompilations.
- **Live Slab & State Machine Watchpoints (`DataSlabHookPoint`, `ObjectStateHookPoint`)**: Trap `OnWrite`, `OnPageMigrate`, `PreTransition`, and `PostTransition` events directly into Time-Travel Debugging (`rewind`/`replay`) and `dbg_tc_heatmap`.



---

# 16. HYPER-ASYNC TELEMETRY, MINIMAL INTERNAL/BACKEND SYNC GATES, `__pipeline__` INSPECTION & CRASH PAUSE

The Vetra Debug Engine provides non-intrusive introspection across Vetra's **Hyper-Async with Minimal Internal/Backend Synchronous Gates** execution fabric ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)): **only** required, necessary, and important Vetra-internal and backend-necessary operations execute synchronously (hardware breakpoint/watchpoint register arming `DR0–DR7`/`DBGBVR`, `$panic` unwind/abort trap entry, `$vmem` fault quarantine, and catastrophic crash freeze), while **everything else**—PMU probe sampling, trace streaming, DWARF v5 unwinding, `$spec_predict` telemetry, and DAP host protocol I/O—executes **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)**.

## 1. Zero-Overhead Asynchronous Execution Probes
- **Lock-Free Event Tap**: Debug probes and trace loggers write into cache-aligned circular ring buffers asynchronously via hardware performance counters and PMU registers without stalling execution units.
- **Non-Blocking Telemetry**: Live variable sampling, stack unwinds, and DWARF v5 address translations operate asynchronously in background worker threads.

## 2. Real-Time Inspection of Ring-0 `__pipeline__`
- The Debug Engine provides real-time visibility into the Ring-0 internal waitlist pipeline: **`__pipeline__`**.
- **Supervisory Telemetry**: Displays the current depth, priority tier distribution, and predecessor dependency graphs of waitlisted instructions without disturbing Ring-0 scheduler timings.
- **PB-FCFE Latency Profiling**: Measures wait times from submission to dispatch to diagnose concurrency bottlenecks.

## 3. Multi-Step Lookahead Telemetry (`$spec_predict`)
- Monitors the efficiency of the predictive staging engine:
  - **Prediction Hit-Rate Profiling**: Tracks whether anticipated $K$-step branch paths and kernel calls materialized accurately.
  - **Near-Miss Locality Metrics**: Measures the percentage of pre-staged memory blocks and pre-armed MPU/GPU pipeline configurations successfully reused by adjacent execution branches (confirming zero-loss operation).

## 4. Rate Limiter & Worker Pool Elasticity Diagnostics
- Telemetry displays token-bucket depletion rates, kernel throttle events, and worker pool dynamic scale-up/scale-down cycles.
- Logs Traffic Controller OS giveaway instances, showing when and how long Vetra yielded CPU/GPU resources to host background services.

## 5. Free-Only `$vmem` Security & Boundary Audit
- Continuously audits the `$vmem` physical page translation table to verify that **zero host OS or foreign allocated addresses are mapped**.
- Alerts instantly if any attempt is made to reference unauthorized or allocated host memory (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`).

## 6. Catastrophic Crash Interception & Deterministic Synchronous Pause
- If an unhandled panic, fatal bus error, or hardware trap trips:
  1. The Debug Engine intercepts the exception and suppresses immediate process termination.
  2. Triggers **Deterministic Synchronous Crash Pause**: freezes all asynchronous pipelines, drains volatile hardware rings into non-volatile debug dumps, and exposes interactive post-mortem debugging.
  3. Preserves the exact micro-architectural state for root-cause analysis without losing diagnostic context.

## 7. Formal Asynchronous Debug State Machine (`$stmac`)

```vetra
// Explicit Structs for Each Debug State Machine Phase (E4001 compliance)
$struct: $state_adbg_idle {
    $field: timestamp: u64
}

$struct: $state_adbg_sampling_probes {
    $field: probe_id: u32,
    $field: pmu_cycles: u64
}

$struct: $state_adbg_pipeline_inspecting {
    $field: waitlist_depth: u32,
    $field: highest_priority_tier: u8
}

$struct: $state_adbg_lookahead_evaluating {
    $field: prediction_accuracy: f32,
    $field: near_miss_reuse_ratio: f32
}

$struct: $state_adbg_vmem_auditing {
    $field: verified_free_pages: u32,
    $field: zero_foreign_overlap: bool
}

$struct: $state_adbg_catastrophic_trap_intercepted {
    $field: fatal_error_code: u32,
    $field: faulting_ip: u64
}

$struct: $state_adbg_sync_pause_active {
    $field: frozen_fibers_count: u32,
    $field: core_dump_bytes: u64
}

$stmac: AsyncDebugTelemetryFSM {
    $states: [
        $state_adbg_idle,
        $state_adbg_sampling_probes,
        $state_adbg_pipeline_inspecting,
        $state_adbg_lookahead_evaluating,
        $state_adbg_vmem_auditing,
        $state_adbg_catastrophic_trap_intercepted,
        $state_adbg_sync_pause_active
    ]

    $transition: ($state_adbg_idle -> $state_adbg_sampling_probes) on "sample_tick"
    $transition: ($state_adbg_sampling_probes -> $state_adbg_pipeline_inspecting) on "inspect_ring0_pipeline"
    $transition: ($state_adbg_pipeline_inspecting -> $state_adbg_lookahead_evaluating) on "profile_lookahead"
    $transition: ($state_adbg_lookahead_evaluating -> $state_adbg_vmem_auditing) on "audit_vmem_bounds"
    $transition: ($state_adbg_vmem_auditing -> $state_adbg_idle) on "telemetry_cycle_complete"
    $transition: ($state_adbg_sampling_probes -> $state_adbg_catastrophic_trap_intercepted) on "hardware_trap_fired"
    $transition: ($state_adbg_catastrophic_trap_intercepted -> $state_adbg_sync_pause_active) on "engage_synchronous_crash_pause"
    $transition: ($state_adbg_sync_pause_active -> $state_adbg_idle) on "debugger_resumed_or_detached"
}
```

## 8. Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Execution Path | Classification | Operations & Rationale |
| :--- | :--- | :--- |
| **Hardware Breakpoint/Watchpoint Register Arm** | **Minimal Backend Sync Gate** | Programs `DR0–DR7` (x86-64) / `DBGBVR` (ARM64) / GPU trap registers synchronously under core barrier so watchpoints never miss an immediate write. |
| **`$panic` Unwind/Abort Trap & Crash Freeze** | **Minimal Internal Sync Gate** | Intercepts fatal hardware traps (`SIGSEGV`/`#PF`/`ECC`), freezes all async pipelines atomically, and flushes volatile rings before post-mortem inspection. |
| **`$vmem` Bounds Audit Gate** | **Minimal Internal Sync Gate** | Rejects unauthorized host-allocated address mappings (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`) synchronously at translation-table commit. |
| **Trace Streaming, DWARF & TTD Replay** | **Hyper-Async (`$async`, `$handle[T]`)** | Lock-free event ring drains, DWARF v5 CFA resolution, DAP host responses, and Time-Travel Debugging (`__dbg_ttd__`) deltas stream non-blockingly. |
| **PMU Sampling & `$spec_predict` Telemetry** | **Interrupt-Driven (`$intr`, `$intr_cycle`)** | PMU overflow counters trigger `$intr` sample capture; `$intr_cycle` drives Ring-0 `__pipeline__` depth snapshots and `$rate_limiter` diagnostics. |

```vetra
// Hyper-Async Debug Telemetry with Minimal Hardware-Trap Sync Gate
$intr:"on_pmu_overflow"(uint32 core_id, uint64 ip) -> $void {
    __dbg_ring__.push_sample_nonblocking(core_id, ip);
}

$intr_cycle:"pipeline_telemetry_tick"(uint64 tick_ns) -> $void {
    __dbg_telemetry__.sample_ring0_waitlist(tick_ns);
}

$async $fn:"arm_watchpoint_and_stream"(DebugSession sess, uint64 vmem_addr) -> Result[$handle[TraceStream], DebugError] {
    // Minimal Backend Sync Gate: arm DR0-DR7 / DBGBVR synchronously before resuming target
    sess.arm_hw_watchpoint_sync(vmem_addr, size <- 8)?;
    // Hyper-Async: stream hit events and DWARF unwinds without blocking target execution
    $handle[TraceStream] stream <- sess.stream_watchpoint_events_async(vmem_addr);
    ret Ok(stream);
}
```

**Failure & Stability Invariants**:
1. Target threads never observe a half-armed watchpoint or torn `__addr_trans_table__` entry because register programming and address-table rebinding cross a synchronous barrier.
2. On catastrophic trap (`$state_adbg_catastrophic_trap_intercepted`), the sync pause gate freezes all async `$intr` trace workers before draining volatile hardware rings.


---

# 17. REFERENCE SUPPLEMENT: DEBUGGER COMMAND CONTRACTS, PROTOCOL PARITY & SAFETY RULES

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Debugger Parity Matrix

| Capability | C/C++ (gdb/lldb) | Python (`pdb`) | Rust (`rust-gdb`/`rust-lldb`) | Java (`jdb`/JDWP) | Vetra debug engine |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Software breakpoint | `break f` (INT3) | `b file:line` | `break` | `stop at` | `$breakpoint` |
| Conditional breakpoint | `break ... if c` | `b ..., cond` | same | `stop at ... if` | `$breakpoint` with condition compiled to in-process fast evaluator |
| Hardware watchpoint | `watch x` (DR0-DR3) | none | `watch` | field watch | `$watchpoint` (debug registers, max 4 per core on x86-64) |
| Reverse execution | `rr`, gdb record | none | `rr` | none | TTD record/replay (`__dbg_ttd__`) |
| Step in/over/out | `step/next/finish` | `s/n/r` | same | `step/next/step up` | `$step_in`, `$step_over`, `$step_out`, `$stepi` |
| Remote protocol | GDB RSP | none | GDB RSP | JDWP | DAP + native session channel |
| Core dump analysis | `gdb core` | `pdb.post_mortem` | same | heap dump (hprof) | minidump from `-C panic=abort`, TTD trace tail |
| Memory sanitizers | ASan/MSan/UBSan | none | Miri/ASan | none | `$asan`, `$msan`, `$ubsan` |
| Thread inspection | `info threads` | `threading` | same | `threads` | per-handle stepping isolation, worker-pool and `$tc` views |

## 2. Contracts

| Facility | Guarantee | Cost model |
| :--- | :--- | :--- |
| Breakpoint insertion | Original instruction byte(s) restored on removal; single-step over a breakpoint uses an out-of-line copy so other cores never miss it | `O(1)` per breakpoint |
| Hardware watchpoint | Length 1/2/4/8 bytes, naturally aligned; unaligned or larger regions are split or rejected with a diagnostic | zero overhead until trigger |
| Software watchpoint fallback | Page-protection based when debug registers are exhausted | one fault per access to the page |
| TTD recording | Deterministic replay of all non-deterministic inputs (syscalls, timers, RDTSC, interrupts, thread schedule) | bounded by trace ring capacity (`__dbg_ttd__`) |
| Session isolation | Debugger never mutates debuggee memory except by explicit `set`/`patch` commands, which are logged in the TTD trace | n/a |

## 3. Edge Cases

1. **Breakpoint in code being JIT-recompiled**: the interpreter engine deoptimizes the frame (OSR table, `__vm_osr_map__`) before the trap is armed.
2. **Watchpoint on `$vmem` logical address**: resolved through `__addr_trans_table__` at every compaction epoch; when the backing physical slot moves, the debug register is re-armed atomically with the move.
3. **Optimized-out variables**: shown as `<optimized out>` with the DWARF location list that was elided; never fabricated.
4. **Stripped binaries**: `__dbg_dwarf__` strip policy decides whether symbols exist; frame unwinding still works through `.eh_frame` CFI.
5. **Attach to a process under `$recover`**: panic trapping is suspended while the debugger holds the stop event, so the first-chance panic is visible.
6. **Multiple debuggers**: second attach is refused (single tracer), reported with the owner's identity.
7. **Security**: attaching to a process using `$tier1_secure_sram` secrets or `__vetragot__` tables requires the elevated debug capability; reads of those regions return a redaction marker.

## 4. Pure-Vetra Example: Conditional Breakpoint With Safe Logging

```vetra
$fn:"drain_queue"(Queue q) -> uint32 {
    $var: uint32 drained <- 0;
    while (!q.empty()) {
        Item it = q.pop();
        $breakpoint(condition <- (it.priority > 200 && drained > 1000));
        process(it);
        drained <- drained + 1;
    }
    ret drained;
}
```

## 5. Platform, Performance & Test Guidance

- **Platform**: Linux uses `ptrace`/`PTRACE_SEIZE`; macOS uses Mach exception ports; Windows uses the Win32 Debug API. All three expose the same command semantics.
- **Perf**: fast-condition evaluation must stay below ~100 ns per hit; if a condition cannot be compiled to the in-process evaluator it falls back to a debugger round-trip and is flagged in the session log.
- **Tests**: scripted sessions (golden transcripts) for every stepping command on x86-64 and AArch64; TTD record/replay equivalence test (replay reaches identical register state at every recorded event).

## 6. Cross-Links
[`execution-engine.md`](execution-engine.md) · [`interpreter-engine.md`](interpreter-engine.md) · [`memory-safety.md`](memory-safety.md) · [`compilation-engine.md`](compilation-engine.md) · [`testing-and-benchmarking.md`](testing-and-benchmarking.md)
