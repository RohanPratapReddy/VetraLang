# END-TO-END PROCESS LIFECYCLE, HARDWARE TIMERS & CONTROL SIGNALS SPECIFICATION

- **NOTE**: This specification defines the complete process control lifecycle, hardware clock and counter synchronization, peripheral enabling/disabling, interrupt vectors, and embedded tiny-pointer conventions of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. PROCESS LIFECYCLE MANAGEMENT ($process, start, pause, restart)

Vetra provides direct operating system process orchestration and containerized execution controls through the `$process` primitive.

## 1. Process Declaration & Resource Allocation
- `$process` declares an isolated execution unit bound to dedicated system resources:

```vetra
$process: ($name <- "telemetry_daemon"){
    $binary: "./telemetry_service.bin";
    $priority: realtime;             # Options: idle, normal, high, realtime
    $affinity: [0, 1, 2, 3];         # CPU cores 0-3
    $memory_limit_mb: 1024;
    $vmem_pool: "global_unified_vmem";
}
```

## 2. Process Lifecycle Controls (`start`, `pause`, `restart`, `checkpoint`, `resume_ckpt`, `migrate_hw`)
- `start`: Initiates execution of a configured process, worker thread, or hardware timer.
- `pause`: Suspends execution, preserving CPU/GPU/MPU register context and freezing `$vmem` state without killing the process.
- `restart`: Gracefully terminates the active execution context, clears ephemeral state, and restarts execution from the entry point.
- `checkpoint` / `resume_ckpt` / `migrate_hw`: Triggers or restores the task's **single lossless hypercompressed, backend-AEAD-encrypted checkpoint** in `$boot_hot_ckpt_zone` (updated via periodic ping-pong atomic overwrite with `E8312` ECC scrubbing and `PWR_FAIL` `IST1`/`IST2` emergency flush `E8313`)—deleting immediately upon clean exit or retaining **`30 min`–`7 days`** on fault/interrupt before auto-reaping so the process can revive after reboot or migrate cleanly onto different hardware (`E8314`).

```vetra
# Process lifecycle commands
start telemetry_daemon;

# Yield CPU and suspend execution during low activity
pause telemetry_daemon;

# Re-initialize process state after configuration update
restart telemetry_daemon;
```

---

# 2. HARDWARE CLOCKS, TIMERS & COUNTERS ($counter, $count, clock, trigger)

Vetra provides hardware-level timing and synchronization primitives designed for multi-instruction, multi-function, and multi-system synchronization.

## 1. Hardware & Software Counters ($counter)
- A `$counter` acts as an autonomic timing and control circuit that maintains state and triggers events when specific count thresholds or clock ticks are reached:

```vetra
$counter: ($name <- "watchdog_timer"){
    $mode: down;                     # Options: up, down, continuous, one_shot
    $start_val: 10000;
    $step: 1;
    $auto_reload: true;
    $on_zero: $fn:"trigger_watchdog_reset"(){
        log("Watchdog expired! Triggering hardware recovery.");
        intr(0x01);                  # trigger debug interrupt
    };
}
```

## 2. Querying Counts ($count)
- `count`: An intrinsic expression that queries the current value of a counter, the number of processed elements in a stream, or hardware loop iterations:

```vetra
uint64 current_ticks = count(watchdog_timer);
uint64 queue_items   = count(telemetry_queue);
```

## 3. Synchronous Clock Pulses (clock)
- `clock`: Emits a synchronous clock pulse that advances all attached counters, shift registers (`SISO`, `PIPO`), and synchronous state machines (`$stmac`) by exactly one cycle:

```vetra
# Advancing hardware units by one clock pulse
clock watchdog_timer;
clock core_state_machine;
```

## 4. Asynchronous Edge & Level Triggers (trigger)
- `trigger`: Emits an asynchronous trigger signal across hardware peripherals, interrupt lines, or state machine event guards:

```vetra
# Triggering event across multiple synchronized subsystems
trigger sensor_sampling_trigger;
trigger core_state_machine(START_TRANSACTION);
```

---

# 3. PERIPHERALS, INTERRUPTS & CPU SLEEP (en, dis-en, intr, hlt)

- **Full Standard Library Interrupts & Controllers**: For the complete multi-architecture vector tables (`x86-64`, `ARM64`, `RISC-V`, `Cortex-M NVIC`), programmable controllers (`IdtBuilder`, `LocalApic`, `IoApic`, `MsiXTable`, `GicV3Controller`, `RiscvPlic`, `ArmNvic`), RAII `InterruptDisableGuard`, `TimerInterrupt`, `CustomInterruptBuilder`, `$@ InterruptHandler` decorators, and `$std::errors` fault bridges, see [`$std::interrupts`](../std/systems/std-interrupts-library.md).

## 1. Peripheral & Interrupt Line Enables (en, dis-en)
- `en`: Enables a specified hardware peripheral, global interrupt line, or direct memory access (DMA) channel.
- `dis-en`: Disables a specified hardware peripheral or globally masks interrupts to create an atomic, non-preemptible critical section.

```vetra
# Enter atomic critical section
dis-en intr;                         # globally mask interrupts
atomic_hardware_register_update();
en intr;                             # re-enable interrupts

# Peripheral control
en dma_channel_0;
dis-en uart_receiver;
```

## 2. Software & Hardware Interrupt Traps (intr)
- `intr(code)` dispatches a direct software trap or defines the entry vector for hardware interrupt service routines (ISR):
  - `intr(0x80)`: Native OS system call invocation.
  - `intr(0x01)`: Debug single-step trap.
  - `intr(0x03)`: Software breakpoint trap (`0xCC` / `BRK #0`).
  - `intr(0x0E)`: Page fault exception.
  - `intr(0xFA)`: MISE multi-core consensus voting disparity fault.

```vetra
$fn:"handle_hardware_fault"() {
    if (voltage_critical){
        intr(0xFA);                  # dispatch critical emergency trap
    }
}
```

## 3. Processor Halt & Low-Power States (hlt)
- `hlt`: Suspends processor execution immediately, placing the core or hardware controller into a low-power sleep state until the next hardware interrupt or clock pulse awakens it:

```vetra
# Halting execution in embedded wait loop
while (waiting_for_sensor_data){
    hlt;                             # sleep until hardware IRQ wakes up core
}
```

---

# 4. EMBEDDED CONSTRAINED TINY POINTERS ($tny-ptr)

For memory-constrained microcontrollers, digital signal processors (DSPs), and specialized hardware caches, Vetra introduces **Tiny Pointers** (`tny-ptr`).

## 1. Tiny Pointer Architecture
- Standard 64-bit pointers consume 8 bytes of storage, which creates unacceptable overhead in systems with only 16 KB–64 KB of total RAM.
- `tny-ptr`: A compact 8-bit, 16-bit, or 32-bit offset-based pointer that references memory relative to an arena base address (`$vmem` arena anchor).

| Pointer Type | Storage Size | Addressable Range | Typical Use Case |
| :--- | :--- | :--- | :--- |
| `tny-ptr:8` | 1 byte (8-bit) | 256 bytes relative to base | Local scratchpad registers, SIMD micro-structs |
| `tny-ptr:16` | 2 bytes (16-bit) | 64 KB relative to base | Microcontrollers (ARM Cortex-M0, RISC-V RV32E) |
| `tny-ptr:32` | 4 bytes (32-bit) | 4 GB relative to base | Embedded high-density cache arrays, GPU shared memory |

## 2. Tiny Pointer Usage & Base Pointer Anchoring

```vetra
# Base arena anchored in $vmem
$vmem_arena: ($name <- "embedded_sram"; $base <- 0x20000000; $size <- 64KB);

# Declaring tiny pointer with 16-bit offset
tny-ptr:16 sensor_reading_ptr = &embedded_sram[0x0400];

# Dereferencing automatically computes: Base (0x20000000) + Offset (0x0400)
int32 value = *sensor_reading_ptr;
```

---

# 5. STATE MACHINE SYNCHRONIZATION INTEGRATION ($stmac)

The hardware control primitives (`clock`, `trigger`, `counter`, `hlt`) drive state machine execution:
- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_offline {
    $id: 0;
    $name: "OFFLINE";
    $power_state: "sleep";
}

$struct: $state_active {
    $id: 1;
    $name: "ACTIVE";
    $power_state: "full";
}

$struct: $state_clock_pulsing {
    $id: 2;
    $name: "CLOCK_PULSING";
    $cycle_tick: uint64;
}

$struct: $state_interrupt_masked {
    $id: 3;
    $name: "INTERRUPT_MASKED";
    $irq_vector: uint8;
}

$struct: $state_watchdog_triggered {
    $id: 4;
    $name: "WATCHDOG_TRIGGERED";
    $remaining_ticks: uint64;
}

$struct: $state_halted_low_power {
    $id: 5;
    $name: "HALTED_LOW_POWER";
    $wake_mask: uint32;
}

$stmac: ($name <- "hardware_power_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_offline;

    $transition: ($from <- &$state_offline, $to <- &$state_active, $guard <- (wakeup_signal == true)){
        $current_state <- &$state_active;
        en dma_channel_0;            # enable hardware peripheral on transition
    }

    $transition: ($from <- &$state_active, $to <- &$state_clock_pulsing, $guard <- (clock_edge == true)){
        $current_state <- &$state_clock_pulsing;
    }

    $transition: ($from <- &$state_clock_pulsing, $to <- &$state_interrupt_masked, $guard <- (critical_section == true)){
        $current_state <- &$state_interrupt_masked;
    }

    $transition: ($from <- &$state_interrupt_masked, $to <- &$state_watchdog_triggered, $guard <- (counter_zero == true)){
        $current_state <- &$state_watchdog_triggered;
    }

    $transition: ($from <- &$state_active, $to <- &$state_halted_low_power, $guard <- (sleep_signal == true)){
        $current_state <- &$state_halted_low_power;
        dis-en dma_channel_0;
        hlt;                         # halt CPU into low-power sleep
    }
}
```

---

# SMT HYPERTHREAD TOPOLOGY, PMU PIPELINE TELEMETRY & CLOCKED NANO-ROUTINES

To ground multi-scale routines and microprocessor-style pipelines directly in silicon topology, hardware control exposes SMT sibling discovery, Performance Monitoring Unit (PMU) hazard counters, and clocked latch synchronization:

## 1. SMT Hyperthread Sibling Discovery & Core Isolation
- Enumerates physical cores and logical SMT sibling pairs (`thread_siblings_list` / CPUID `0x1F` / MPIDR affinity) so `$tc` steals cache-warm tasks between siblings sharing L1/L2 caches before touching remote cores.

```vetra
$struct: SmtCorePair {
    $physical_core_id: uint16;
    $primary_ht_id: uint16;
    $sibling_ht_id: uint16;
    $l2_cache_kb: uint32;
}

# Pin real-time $nano_routine $p0 worker exclusively to primary HT while sibling drains telemetry
@smt_affinity(sibling = false)
$nano_routine: "pinned_irq_poll"(HardwareRegister status_reg) -> uint32 {
    dis-en intr;
    $var: uint32 val <- status_reg.read_volatile();
    en intr;
    ret val;
}
```

## 2. PMU Pipeline Stall & IPC Counters + Clocked `$latch` Synchronization
- `$counter` binds directly to hardware PMU events (`INST_RETIRED`, `CPU_CLK_UNHALTED`, `IDQ_UOPS_NOT_DELIVERED`, `RESOURCE_STALLS`, `BR_MISP_RETIRED`), feeding `$tc` congestion governors and `$debug` timeline traces.
- `$clock` pulses advance synchronous `$latch[IF_ID..MEM_WB]` registers and trigger lockstep `SIME` `$nano_routine` execution waves; 16-bit `$tny-ptr` indices compactly reference `$micro_frame` continuations inside L1-resident scratch slabs.



---

# 6. ASYNCHRONOUS PROCESS/THREAD LIFECYCLE, HARDWARE PRE-ARMING, OS GIVEAWAY & CATASTROPHIC RECOVERY

Vetra unifies operating system process orchestration, hardware accelerators, and bare-metal execution units into a **100% asynchronous, non-blocking control plane** ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)).

## 1. Asynchronous Process & Thread Lifecycle Primitives
- **Non-Blocking Control (`$process`, `$start`, `$pause`, `$restart`)**: Process instantiation, suspension, and resumption execute completely asynchronously without blocking the calling context or halting the OS scheduler.
- **Ring-0 `__pipeline__` Waitlist Coordination**: High-volume asynchronous process and thread commands are sequenced inside the Ring-0 internal waitlist pipeline `__pipeline__` on a **Priority-Based First-Come-First-Executed (PB-FCFE)** basis, preventing thread explosion and resource exhaustion.

## 2. Asynchronous Multi-Step Lookahead & Hardware Pipeline Pre-Arming
- Coordinated through `$spec_predict`, the hardware controller monitors upcoming instruction sequences $K$ steps in advance:
  - **MPU Systolic Arrays & Matrix Units**: Pre-configured with matrix tile dimensions, precision formats, and memory pointers before the calling thread reaches the dispatch boundary.
  - **GPU Warps & Context Queues**: Pre-warmed and allocated in advance to eliminate launch latency.
  - **Zero-Loss Near-Miss Locality Retention**: If a process branches or alters its trajectory, the pre-armed hardware configurations and staged registers are immediately repurposed for adjacent execution paths with zero cycle loss.

## 3. Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway")
- Vetra's hardware and process scheduling strictly enforces system friendliness: **Vetra tasks will never choke, starve, or freeze host OS background tasks, system services, or external applications**.
- When the runtime senses OS CPU/GPU pressure or receives high-priority OS interrupts, it triggers **Cooperative Priority Giveaway**:
  - Automatically yields CPU execution slices and reduces GPU kernel submission rates.
  - Pauses background fibers and defers lower-priority `__pipeline__` waitlist instructions until host system load normalizes.

## 4. Internal Interrupt Cycles (`$intr_cycle`) & Event Coordination
- Process state changes, timer expirations (`$clock`, `$trigger`), and hardware DMA signals trigger internal interrupt cycles:
  - **Top-half ISR (`$intr` / `$noexcept`)**: Latches status registers into zero-heap cache rings within sub-nanosecond intervals.
  - **Bottom-half routines**: Dispatch process continuation routines immediately upon hardware readiness.

## 5. Catastrophic Process Fault Recovery & Deterministic Synchronous Fallback
- If a process encounters an unrecoverable kernel panic, illegal hardware instruction fault, or deadlocked interrupt cascade:
  1. The system intercepts the panic via the Interrupt Supervisor and prevents an ungraceful system halt.
  2. Degrades the faulted process domain to a **deterministic synchronous fallback mode**: pauses async pipelines, serializes active worker threads, and executes diagnostic checkpoints.
  3. Safely terminates or resets the faulted process context, reclaims its unallocated `$vmem` resources, and restores overall system stability.

## 6. Formal Process Lifecycle State Machine (`$stmac`)

```vetra
// Explicit Structs for Each Process State Machine Phase (E4001 compliance)
$struct: $state_proc_idle {
    $field: timestamp: u64
}

$struct: $state_proc_pipeline_waitlist {
    $field: process_id: u32,
    $field: priority_tier: u8,
    $field: queue_position: u32
}

$struct: $state_proc_hardware_prearmed {
    $field: process_id: u32,
    $field: mpu_tile_mask: u32,
    $field: gpu_stream_id: u32
}

$struct: $state_proc_async_running {
    $field: process_id: u32,
    $field: active_fiber_count: u32
}

$struct: $state_proc_os_yielding {
    $field: process_id: u32,
    $field: os_load_level: u8,
    $field: yield_cycles: u64
}

$struct: $state_proc_catastrophic_trap {
    $field: process_id: u32,
    $field: hardware_trap_code: u32
}

$struct: $state_proc_sync_fallback {
    $field: process_id: u32,
    $field: recovered_clean: bool
}

$stmac: AsyncProcessLifecycleFSM {
    $states: [
        $state_proc_idle,
        $state_proc_pipeline_waitlist,
        $state_proc_hardware_prearmed,
        $state_proc_async_running,
        $state_proc_os_yielding,
        $state_proc_catastrophic_trap,
        $state_proc_sync_fallback
    ]

    $transition: ($state_proc_idle -> $state_proc_pipeline_waitlist) on "process_spawn_surge"
    $transition: ($state_proc_pipeline_waitlist -> $state_proc_hardware_prearmed) on "lookahead_prearm"
    $transition: ($state_proc_hardware_prearmed -> $state_proc_async_running) on "dispatch_execution"
    $transition: ($state_proc_async_running -> $state_proc_os_yielding) on "os_starvation_sensed"
    $transition: ($state_proc_os_yielding -> $state_proc_async_running) on "os_starvation_cleared"
    $transition: ($state_proc_async_running -> $state_proc_catastrophic_trap) on "fatal_process_fault"
    $transition: ($state_proc_catastrophic_trap -> $state_proc_sync_fallback) on "engage_synchronous_recovery"
    $transition: ($state_proc_sync_fallback -> $state_proc_idle) on "process_reset_complete"
}
```
