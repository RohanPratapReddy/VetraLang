# VVM THREADING, `$async`, `$pl` PIPELINES & SCHEDULING

- **NOTE**: This file defines the VVM concurrency model: the four execution models, the routine scales, fibers, channels, the `$async`/`$handle` model, `$pl` pipelines, the Traffic Controller (`$tc`) lanes, the scheduler, the interrupt top-half and bottom-half split, and the relation to Java threads. Normative sources: [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 7, 8, 10, 14, 18, [`../engines/execution-engine.md`](../../engines/execution-engine.md) Sections 3, 4, 7, 9 and the runtime plan. Nothing here is built in the integer-profile machine, which is single-threaded and cooperative by absence of the P2 opcodes.
- **NOTE (status marks)**: **IMPLEMENTED**: single mutator, deterministic, step hook and pause; **DESIGN**: everything else.
- **NOTE**: opcodes quoted (`SPAWN_RTN`, `CHAN_SEND`, `YIELD`, `AWAIT`, `PIPE_PUSH`, ...) are P2 rows of [`3-instruction-set-reference.md`](3-instruction-set-reference.md).

## Table of Contents

1. [Concurrency Model Overview](#1-concurrency-model-overview)
2. [The Four Execution Models](#2-the-four-execution-models)
3. [Routine Scales and Fibers](#3-routine-scales-and-fibers)
4. [`$async`, `$handle` and `await`](#4-async-handle-and-await)
5. [Channels and `$select`](#5-channels-and-select)
6. [`$pl` Pipelines and `$ppl`](#6-pl-pipelines-and-ppl)
7. [The Traffic Controller (`$tc`)](#7-the-traffic-controller-tc)
8. [The Scheduler](#8-the-scheduler)
9. [Interrupts and the Top-Half Bottom-Half Split](#9-interrupts-and-the-top-half-bottom-half-split)
10. [Blocking Regions and Native Calls](#10-blocking-regions-and-native-calls)
11. [Ring-0 `__pipeline__` Waitlist](#11-ring-0-pipeline-waitlist)
12. [Determinism and Debugging of Concurrency](#12-determinism-and-debugging-of-concurrency)
13. [Java Threading Comparison](#13-java-threading-comparison)
14. [Errors](#14-errors)
15. [Worked Examples](#15-worked-examples)
16. [Cross-Links](#16-cross-links)

---

# 1. Concurrency Model Overview

| Concept | VVM realisation | Java analogue |
| :--- | :--- | :--- |
| unit of concurrent work | routine (four scales) running as a green fiber | virtual thread |
| OS thread | worker thread (carrier) multiplexing many routines | carrier thread / platform thread |
| waiting for a result | `await` on a `$handle[T]` | `Future.get`, `CompletableFuture` |
| message passing | typed channels with ownership transfer | `BlockingQueue`, `Exchanger` |
| streaming | `$pl` pipelines | streams, reactive pipelines |
| priority and QoS | `$tc` lanes `$p0`, `$p1`, `$p2` | thread priorities (weak), executors |
| global lock | **none** (no GIL; interpreter state is per routine) | none (JVM) |
| memory model | ownership proves data-race freedom; atomics for sharing | Java Memory Model |

All operations are classified `ASYNC`, `COMPUTE` or `SYNC-GATE`. A routine never blocks its worker: waiting is a park of the fiber, not of the thread, except inside declared blocking regions (Section 10).

---

# 2. The Four Execution Models

The interpreter and JIT support the four native concurrency models across all tiers.

| Model | Meaning | Tier 0 and 1 | Tier 2 and 3 |
| :--- | :--- | :--- | :--- |
| `SISE` | single instruction, single execution | sequential on an isolated hardware thread | loop compiled to straight machine code, no OS preemption, cycle-accurate timing |
| `SIME` | single instruction, multiple execution | vector operations emulated by loop-iterated virtual registers | native vector instructions (AVX, NEON, SVE) |
| `MISE` | multiple instruction, single execution | redundant execution with voting (divergence `ERR_EXEC_MISE_DIVERGENCE`, `E9447`, interrupt vector `0xFA`) | compiled redundant lanes |
| `MIME` | multiple instruction, multiple execution | combined CPU, GPU and MPU mesh | per-device kernels sharing one `$vmem` graph |

A `$bulk` declaration selects a model and processing units; representative form:

```vetra
$bulk: ($name <- "interp_sise_loop"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"realtime_step"(tick){
        $ret sample_sensor_raw(tick);
    };
}
```

---

# 3. Routine Scales and Fibers

## 3.1 The four scales

| Scale | Frame | Runs | Spawn cost target | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `$routine` | stackful (16 KiB / 64 KiB / 256 KiB / 1 MiB class chosen by static frame analysis) | scheduler lanes; may park | `< 200 ns` | prologue stack check |
| `$micro_routine` | stackless `$struct` state of 128-512 B in a `$micro_frame` slab | run to completion between declared `$yield` points; continuations of netpoll and IRQ events | `< 80 ns` | never preempted |
| `$nano_routine` | register window, 0 B | called inline by the scheduler from the `$p0` ring | `< 30 ns` | no blocking, no allocation |
| `$pico_routine` | SIME lane mask | lockstep in one instruction stream | `< 50 ns` | no run-time component |

## 3.2 Fibers in the bytecode VM

Tier 1 fibers are `{FiberId, FrameRec stack, register-stack chain, state, wait-token}` multiplexed on a per-worker run queue. `SPAWN_RTN`, `CHAN_SEND`, `CHAN_RECV`, `SELECT_POLL`, `YIELD` and `AWAIT` suspend and resume fiber states in user space in about 40 ns with no OS thread per routine. Until multiple workers exist the scheduler is single-worker, cooperative and deterministic (round-robin by fiber id); the VM debugger uses the same scheduler so thread interleavings are reproducible.

## 3.3 Context switch

`ctx_switch(from, to)` saves callee-saved registers, stack pointer, `mxcsr` and the x87 control word into the outgoing routine's control block and loads the same from the incoming one. A new routine starts at a synthetic frame whose return address is the routine entry, which calls the entry function then the routine-exit stub (publishes the handle result, switches to the scheduler stack, never returns). The stubs come from naked-function templates the backend must emit.

## 3.4 Tier interaction

| Tier | Routine handling |
| :--- | :--- |
| Tier 1 | fibers as above; `$micro_routine` frames inline in tier-0 slabs |
| Tier 2, 3 | stackless continuations of hot `$micro_routine` state machines compile to computed-jump blocks; hot `$par_for` or `$pipelining: parallel` stages specialize to SIMD or worker-pool kernels with lock-free work-steal queues |
| inlining | never across `$async` boundaries or `$yield` points |

---

# 4. `$async`, `$handle` and `await`

## 4.1 Semantics

| Construct | Meaning |
| :--- | :--- |
| `$async $fn` | function that may suspend; flag `ASYNC` in `FUNCS` |
| `$handle[T]` | future for a value of type `T`; completes through `$intr` or `$intr_cycle` |
| `await h` | park the fiber until `h` completes; returns `T` |
| `ack` | acknowledgement used by channel and pipeline protocols |
| spawn | `spawn_routine[T](SpawnOpts, body) -> Result[$handle[T], ExecEngineError]` (engine API) |

Errors across handles follow the error model: a panic inside a routine is isolated at the routine boundary (`$recover`), and the handle completes with the failure; supervision strategies restart or escalate.

## 4.2 Execution classes of operations

Every evaluation, tier-up, compile and REPL operation is `ASYNC` unless labelled `SYNC-GATE`. Synchronous gates are bounded O(1)-class commits listed in [`1-architecture-and-goals.md`](1-architecture-and-goals.md) Section 7.

## 4.3 Cancellation and deadlines

`ERR_EXEC_CANCELLED` (`E9457`) and `ERR_EXEC_DEADLINE_EXCEEDED` (`E9456`) are the registry values; deadlines are timer-wheel inserts and cancellation sets the `CANCEL` pending bit checked at safepoints.

---

# 5. Channels and `$select`

| Aspect | Rule |
| :--- | :--- |
| creation | `CHAN_NEW` (P2) or a `$chan[T, cap: N]` declaration |
| send and receive | `CHAN_SEND` and `CHAN_RECV`; sending a value moves ownership (`$move`), zero copy |
| closing | `CHAN_CLOSE` |
| multiplexing | `$select` with `case v <- ch` arms and `$timeout(duration)` arms, lowered to `SELECT_POLL` |
| hand-off | a rendezvous hand-off gives the receiver the sender's remaining quantum (`runnext`) |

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

---

# 6. `$pl` Pipelines and `$ppl`

## 6.1 Pipelines

A `$pl` declares stages joined by `|>` with latches between them. The VM executes pipelines single-step (`PIPE_PUSH` advances a stage, `PIPE_LATCH` captures a latch value, `PIPE_FLUSH` drains) and the JIT may fuse stages into one loop.

| Aspect | Rule |
| :--- | :--- |
| declaration | `$pl: ($name <- ...; $threading <- SISE; $pipelining <- serial; $issue_width <- 1)` with `$stage` lines |
| lifecycle | `start`, `pause`, `restart`, `hlt` controls |
| fusion | allowed only for stages without cross-stage side effects and without `$latch` observers; deoptimization reverts to staged execution |
| fault isolation | a faulting stage is isolated; squashing uses the reorder buffer (`$rob`) for precise exceptions |
| `$ppl` | parametric model pipeline for ML workloads, executed by the same machinery |

## 6.2 The bytecode dispatch loop as a pipeline

The interpreter documents its own dispatch as a five-stage `$pl`:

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

This is a *specification view* of how the machine's own stages map to pipeline primitives; the implemented machine realises dispatch as a decision tree and has no pipeline runtime.

---

# 7. The Traffic Controller (`$tc`)

## 7.1 Lanes

| Lane | Policy | Defaults |
| :-: | :--- | :--- |
| `$p0` | immediate dispatch; preemptive: arrival on another worker sets the target's preempt bit; never preempted by `$p2` | ring 256 slots, weight 60 (interpreter example: 70) |
| `$p1` | weighted fair queueing, stride scheduling over flows, `quantum = weight * 1 ms` | ring 4096, weight 30 (example: 20) |
| `$p2` | slack-only background dispatch; promoted one lane after `starvation_bound = 8 * quantum` so it never starves | ring 16384, weight 10 |

The CLI flag `--tc-qos=<p0:p1:p2>` defaults to `60:25:15` and must sum to 100 (`ERR_CLI_TC_QOS_INVALID`); the engine rejects weights that do not sum to 100 or give `$p0` zero (`ERR_EXEC_TC_CONFIG_INVALID`, `E9446`). Representative definition:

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

## 7.2 Back-pressure

Engage at `queue_fill >= $high_watermark`, release at `<= $low_watermark`. `$action`: `throttle` (halves the lane's rate-limiter refill), `pause` (new spawns fail with retryable `ERR_EXEC_POOL_SATURATED`, `E9443`), `drop` (admission of new ingress of the lowest lane only). Tier 3 inlines watermark comparisons into compiled ingestion routines.

## 7.3 Co-execution

`$tc` signals `gpufull`, `cpufull` or `oom` at the 0.85 watermark; execution pauses at the next safepoint (under 1 us), `__stackpointer__` streams cold data to lower tiers, compute is rebalanced across CPU, GPU and MPU kernels and execution resumes without halting the session.

---

# 8. The Scheduler

## 8.1 Threads and processors

| Level | Realisation |
| :--- | :--- |
| `H` | hardware thread or core; topology feeds the steal order |
| `T` (OS thread) | worker thread created by the OS abstraction layer; one per logical worker by default; a pool of standby carriers (cap `max_workers`, default `4 x hyperthreads`) |
| `W` | logical worker context owning a Chase-Lev deque, `runnext`, `$p0` ring, timer wheel and slab caches; count = online CPUs permitted by affinity and cgroup limits, overridable by `__exec_sched__` and `__hw_pu_map__` |
| `R` | routines of the four scales |
| `sysmon` | background thread (interval 20 us backing off to 10 ms idle) that retakes a worker from a thread inside a blocking region longer than `$syscall_handoff_us` (20 us), requests preemption of routines running past their quantum, forces a netpoll if no worker polls, advances epoch reclamation and computes the next timer deadline |

## 8.2 The scheduler loop

Order of each worker iteration:

1. drain the top-half ring into continuations;
2. `$p0` ring (polled every iteration);
3. `runnext` (channel hand-off), then the local LIFO pop;
4. `$p1` every 32 ticks for bounded tail latency; global injector every 61 ticks for fairness;
5. `__pipeline__` waitlist batch (priority-based first-come-first-executed);
6. steal: SMT sibling, same L3, same socket, NUMA, taking half of the victim;
7. poll I/O and timers;
8. park: spin at most 2 us (at most half of the workers spin), then futex park.

Idle workers are woken by the thread that publishes work; the wake is skipped if some worker is already spinning.

## 8.3 Timers and I/O

Per-worker hierarchical timer wheel of 5 levels by 64 slots with a 1 ms base tick (about 12.4 days range), O(1) insert and cancel; sub-millisecond deadlines use one timer descriptor per worker. Monotonic clock only. The network poller uses one completion-queue instance per NUMA node with edge-triggered readiness as the fallback where the queue API is unavailable.

## 8.4 Quanta and preemption

A routine runs for about 1 ms of work between polls; preemption is cooperative at safepoints (back edges and calls); `$p0` arrivals set the target's preempt bit. In the bytecode VM the quantum is the fuel counter of the execution engine.

## 8.5 Implemented

One mutator, no scheduler: `vm_step` runs one instruction, the pending word pauses the run loop, and the debugger monitor drives the machine; this is the deterministic baseline the plan reuses for the first multi-fiber scheduler.

---

# 9. Interrupts and the Top-Half Bottom-Half Split

| Item | Rule |
| :--- | :--- |
| software interrupt | `intr(code)`; vectors use x86 numbering as the architecture-neutral id (`0x01` debug, `0x06` invalid opcode, `0x0E` page fault, `0x12` machine check, `0x80` native call, `0xFA` voting disparity); AArch64 maps through the exception classes |
| top half (`$intr`, no-exception) | acknowledges the vector, appends a record to a cache-aligned single-producer ring, returns in under 50 ns (`SYNC-GATE`) |
| bottom half | a `$nano_routine` or `$micro_routine` continuation under `$intr_cycle` (`ASYNC`) |
| reserved vectors | `0xF0` to `0xFE` other than `0xFA` are engine-reserved; user vectors through `$std::interrupts` |
| critical sections | `dis-en intr` and `en intr` bracket atomic hardware sequences (hosted programs use bounded critical sections only) |
| VM traps | a trap is two-halved: top half records `(code, fn_id, pc, fiber)` into the trap slot and sets the pending bit; bottom half classifies, builds the diagnostic with source span, unwinds through `EXC` tables and quarantines the code epoch |

---

# 10. Blocking Regions and Native Calls

Calls marked blocking (`@blocking` foreign calls, carrier-only system calls, fault-in) enter a blocking region: the worker's state is `SYSCALL` with a timestamp; if `sysmon` finds it older than `$syscall_handoff_us` it moves the logical worker (deque and rings) to a standby carrier. When the original thread returns it parks in the standby pool. Standby count beyond `max_workers` is `ERR_EXEC_POOL_SATURATED` (`E9443`). A spawn attempted inside a gate is `ERR_EXEC_SPAWN_BLOCKED_IN_GATE` (`E9445`). Foreign calls obey the contract of the translational bridge: carrier replacement and blocking isolation; a hung native call is interrupted through the bridge cancellation hook when `$timeout_ms` expires. See [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md).

---

# 11. Ring-0 `__pipeline__` Waitlist

Pending bytecode instructions whose dependencies (register handles) are unresolved are placed in the internal Ring-0 `__pipeline__` waitlist, strictly isolated from user-level `$pl` and `$ppl`. Dispatch discipline is priority-based first-come-first-executed. The slot commit is a gate (one 16-byte compare-and-swap); scheduling of the waitlist is asynchronous. Asynchronous lookahead (`$spec_predict`) pre-stages constants and pre-warms inline caches for the next K instructions; mispredicted branches reuse pre-warmed state with near-zero flush cost.

---

# 12. Determinism and Debugging of Concurrency

| Mode | Behaviour |
| :--- | :--- |
| default Tier 1 single worker | round-robin by fiber id; fully reproducible |
| multi-worker | order depends on stealing and timing; not reproducible without recording |
| debugger | VM engine uses the deterministic scheduler; time travel records scheduling decisions; `$tc` queue depth, channel and routine views are inspectable ([`11-debugging-profiling-and-checkpoint-interfaces.md`](11-debugging-profiling-and-checkpoint-interfaces.md)) |
| tests | in-process routine isolation after process-per-shard isolation; concurrency tests run with deterministic tiering |

---

# 13. Java Threading Comparison

| Topic | Java | VVM |
| :--- | :--- | :--- |
| user-visible thread object | `Thread` | none; routines are spawned, handles awaited |
| monitors, `synchronized` | per-object monitors | none; ownership plus channels plus `$atomic[T]`; `$mutex` in the library for explicit locking |
| `volatile`, memory model | JMM | ownership proves freedom from data races; atomics and fences |
| thread pools | `ExecutorService` | worker pool sized by `-j`, `$tc` lanes |
| virtual threads | yes (JDK 21) | the default routine model |
| interrupts | `Thread.interrupt` | `$intr` events and cancellation handles |
| priority | advisory | lanes with weights and a starvation bound |
| deadlock detection | external tools | wait-for edges visible in `$chan`, `$mutex`, `$tc` wait spans |

---

# 14. Errors

| Registry value | Code | Meaning |
| :--- | :-: | :--- |
| `ERR_EXEC_POOL_SATURATED` | `E9443` | retryable, `$tc` admission refused |
| `ERR_EXEC_STACK_OVERFLOW` | `E9444` | guard page hit, routine terminated |
| `ERR_EXEC_SPAWN_BLOCKED_IN_GATE` | `E9445` | spawn inside a gate |
| `ERR_EXEC_TC_CONFIG_INVALID` | `E9446` | bad weights or watermarks |
| `ERR_EXEC_MISE_DIVERGENCE` | `E9447` | voting disparity |
| `ERR_EXEC_TRAP_UNHANDLED` | `E9448` | trap with no handler |
| `ERR_EXEC_SHUTDOWN_IN_PROGRESS` | `E9450` | operation during shutdown |
| `ERR_EXEC_DEADLINE_EXCEEDED` | `E9456` | deadline |
| `ERR_EXEC_CANCELLED` | `E9457` | cancellation |
| `ERR_INTERP_STACK_DEPTH` | `E9466` | frame limit |

---

# 15. Worked Examples

## 15.1 Await a handle

```vetra
$async $fn:"fetch_one"(str key) -> Result[str, ExecEngineError] {
    $var: $handle[str] h <- lookup_async(key);
    $var: str v <- await h;
    $ret Result::Ok(v);
}
```

`lookup_async` stands for any `$async` function returning a handle. Deadlines are expressed with `$timeout(duration)` arms of `$select` over channels (Section 5); the deadline itself is a timer-wheel insert, not a thread sleep.

## 15.2 Producer and consumer with ownership transfer

```vetra
$async $fn:"pipeline_demo"() -> $void {
    $var: $chan[$buf[u8], cap: 4] ch;
    ~> $routine:"producer"(ch);
    $var: $buf[u8] block <- await ch.recv();
    consume(block);
}
```

The buffer moves through the channel; the producer cannot touch it after sending (`$move`), so no lock is required.

---

# 16. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md) · [`../engines/execution-engine.md`](../../engines/execution-engine.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../engines/process-and-hardware-control.md`](../../engines/process-and-hardware-control.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Section 8 (scheduler) extends from CPU routines to a device set: pools, queues, placement, determinism modes in doc 32; Section 11 (`__pipeline__` waitlist) gains the sealed entry points and queues of doc 33 Sections 2 and 9.

Set: [`30`](30-unified-compute-and-memory-backend-targets.md) targets · [`31`](31-unified-compute-and-memory-model.md) memory · [`32`](32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](34-unified-compute-and-memory-worked-example.md) example · [`35`](35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
