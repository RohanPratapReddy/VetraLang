# CONCURRENCY PRIMITIVES & LOCK-FREE ARCHITECTURE STANDARD LIBRARY SPECIFICATION ($std::sync)

- **NOTE**: This specification defines hardware atomic operations, memory barriers, lock-free MPMC ring buffers, barriers, and channels for `$std::sync`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::sync` provides high-concurrency synchronization primitives bound directly to hardware cache-coherence protocols (MESI/MOESI):

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::sync::atomic`** | Hardware atomic primitives (`AtomicU64`, `AtomicPtr`, CAS) | `$vmem.$tier0_cache` |
| **`$std::sync::lockfree`** | Lock-free MPMC queues, hazard pointers, epoch reclamation | `$vmem.$tier0_cache` |
| **`$std::sync::barrier`** | Thread barriers, counting semaphores, reader-writer locks | `$vmem.$tier0_cache` |
| **`$std::sync::channel`** | High-performance asynchronous bounded and unbounded channels | `$vmem.$tier2_dram` |

- **ISR Lock-Free Ring & Memory Barrier Bridge**: Top-half/bottom-half lock-free SPSC rings, `MemoryOrder` fences, and IRQ-safe spinlock critical sections integrate directly with `InterruptDisableGuard`, `SoftIrqDispatcher`, and `ThreadedIrqWorker` in [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. HARDWARE ATOMICS & MEMORY ORDERING ($std::sync::atomic)

```vetra
$enum: MemoryOrder {
    Relaxed,
    Acquire,
    Release,
    AcqRel,
    SeqCst
}

$struct: AtomicU64 {
    u64 value;

    $fn:"load"(MemoryOrder order) -> u64;
    $fn:"store"(u64 val, MemoryOrder order) -> void;
    $fn:"fetch_add"(u64 delta, MemoryOrder order) -> u64;
    $fn:"compare_exchange"(u64 expected, u64 desired, MemoryOrder success, MemoryOrder failure) -> Result[u64, u64];
}

$fn:"memory_fence"(MemoryOrder order) -> void;
```

---

# 3. LOCK-FREE MPMC RING BUFFERS ($std::sync::lockfree)

Cacheline-padded, multi-producer multi-consumer ring buffer eliminating false sharing:

```vetra
$class: "MpmcRingBuffer"<T> {
    $field: u64 capacity;
    $field: $buf[u8] storage;
    $field: AtomicU64 head;
    $field: AtomicU64 tail;

    $fn:"push"(T item) -> bool;
    $fn:"pop"() -> Option<T>;
    $fn:"is_empty"() -> bool;
}
```

---

# 4. STATE MACHINE LIFECYCLE MODEL ($stmac)

The state coordination of an asynchronous channel is modeled through `channel_coordination_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_chan_empty {
    $id: 0;
    $name: "CHANNEL_EMPTY";
}

$struct: $state_chan_readable {
    $id: 1;
    $name: "CHANNEL_READABLE";
}

$struct: $state_chan_writable {
    $id: 2;
    $name: "CHANNEL_WRITABLE";
}

$struct: $state_chan_full {
    $id: 3;
    $name: "CHANNEL_FULL";
}

$struct: $state_chan_closed {
    $id: 4;
    $name: "CHANNEL_CLOSED";
}

# State machine declaration
$stmac: ($name <- "channel_coordination_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_chan_empty;

    $transition: ($from <- &$state_chan_empty, $to <- &$state_chan_writable, $guard <- (capacity_ready == true)) {
        $current_state <- &$state_chan_writable;
    }

    $transition: ($from <- &$state_chan_writable, $to <- &$state_chan_readable, $guard <- (item_pushed == true)) {
        $current_state <- &$state_chan_readable;
    }

    $transition: ($from <- &$state_chan_readable, $to <- &$state_chan_full, $guard <- (buffer_saturated == true)) {
        $current_state <- &$state_chan_full;
    }

    $transition: ($from <- &$state_chan_full, $to <- &$state_chan_readable, $guard <- (item_popped == true)) {
        $current_state <- &$state_chan_readable;
    }

    $transition: ($from <- &$state_chan_readable, $to <- &$state_chan_empty, $guard <- (all_drained == true)) {
        $current_state <- &$state_chan_empty;
    }

    $transition: ($from <- &$state_chan_readable, $to <- &$state_chan_closed, $guard <- (channel_shutdown == true)) {
        $current_state <- &$state_chan_closed;
    }
}
```

---

# 5. UNBOUNDED/BOUNDED CHANNELS, SELECT & WORK-STEALING POOLS (`$std::sync::routine`)

Extends `$std::sync` with Go-inspired routine synchronization and lock-free multi-worker scheduling primitives governed by `$traffic_controller` (`$tc`):

## 1. Typed Channel Variants, Multiplexer & WaitGroup
| Primitive | Backing Mechanism | Scheduling & Blocking Behavior |
| :--- | :--- | :--- |
| **`UnbufferedChannel[T]`** | Direct sender-to-receiver rendezvous slot | Synchronous handoff; parks calling `$routine` / `$micro_routine`, never OS `$thread`. |
| **`BoundedChannel[T]`** | Sequence-stamped Vyukov MPMC `$chan_ring` | Lock-free CAS enqueue/dequeue; injects `$tc` backpressure at `$high_watermark`. |
| **`PriorityChannel[T]`** | 3-tier `$p0/$p1/$p2` lock-free lanes | Ensures `$nano_routine` (`$p0`) bypasses bulk `$routine` traffic. |
| **`SelectMultiplexer`** | Randomized fair-poll over channel wait descriptors | Powers `$select` across heterogeneous send/recv/$timeout arms. |
| **`RoutineWaitGroup`** | Cache-padded atomic counter + parked routine queue | Zero-OS-block barrier coordinating massive fan-out `$worker_pool` batches. |
| **`WorkerPoolCoordinator`** | H-T-W-R Chase-Lev thief + `$tc` watermark engine | Balances `$routine`, `$micro_routine`, and `$nano_routine` across SMT siblings. |

```vetra
$struct: $state_pool_idle      { $id: 0; $name: "POOL_IDLE";      }
$struct: $state_pool_active    { $id: 1; $name: "POOL_ACTIVE";    $active_workers: uint32; }
$struct: $state_pool_stealing  { $id: 2; $name: "POOL_STEALING";  $stolen_batches: uint64; }
$struct: $state_pool_throttled { $id: 3; $name: "POOL_THROTTLED"; $watermark_pct: uint8;   }

$stmac: ($name <- "worker_pool_coord_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pool_idle;

    $transition: ($from <- &$state_pool_idle, $to <- &$state_pool_active, $guard <- (tasks_queued > 0)) {
        $current_state <- &$state_pool_active;
    }
    $transition: ($from <- &$state_pool_active, $to <- &$state_pool_stealing, $guard <- (local_dq_empty == true)) {
        $current_state <- &$state_pool_stealing;
    }
    $transition: ($from <- &$state_pool_stealing, $to <- &$state_pool_active, $guard <- (steal_succeeded == true)) {
        $current_state <- &$state_pool_active;
    }
    $transition: ($from <- &$state_pool_active, $to <- &$state_pool_throttled, $guard <- (depth_pct >= high_watermark)) {
        $current_state <- &$state_pool_throttled;
    }
    $transition: ($from <- &$state_pool_throttled, $to <- &$state_pool_active, $guard <- (depth_pct <= low_watermark)) {
        $current_state <- &$state_pool_active;
    }
}
```


---

## 2. Lock-Free Sequence Lock & Hazard Pointer Reclamation (`SeqLock`, `HazardDomain`)
```vetra
$class: "SeqLock"[T: Copy] {
    $field: AtomicU64 seq_version;
    $field: T data_slot;

    $fn:"new"(T initial) -> SeqLock[T];
    $fn:"read_optimistic"() -> T;
    $fn:"write_exclusive"(T updated) -> void;
}

$class: "HazardDomain" {
    $field: u32 max_hazards_per_worker;
    $fn:"protect_ptr"(*const void ptr) -> u64;
    $fn:"retire_ptr"(*mut void ptr) -> void;
    $fn:"scan_and_reclaim"() -> u64;
}
```

---

# 6. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

```vetra
$export: {
    $obj: {MpmcRingBuffer, UnbufferedChannel, BoundedChannel, PriorityChannel, SelectMultiplexer, RoutineWaitGroup, WorkerPoolCoordinator, TrafficControllerBarrier, SeqLock, HazardDomain},
    $enum: { MemoryOrder },
    $fn: { memory_fence },
    $struct: {AtomicU64, $state_chan_empty, $state_chan_readable, $state_chan_writable, $state_chan_full, $state_chan_closed, $state_pool_idle, $state_pool_active, $state_pool_stealing, $state_pool_throttled},
    $stmac: {channel_coordination_fsm, worker_pool_coord_fsm}
}
```

```vetra
at $env:$path::$default <- "std.sync" get { "SeqLock", "AtomicU64", "MemoryOrder" }

$fn:"read_shared_clock_calibration"(&SeqLock[u64] cal_lock) -> u64 {
    $ret cal_lock.read_optimistic();
}
```

---

# 7. EXTENDED API REFERENCE: BARRIERS, ERRORS, SAFETY & PARITY ($std::sync)

## 7.1 Missing Barrier & Atomic Pointer Signatures

`TrafficControllerBarrier` (exported in §6) coordinates cyclic multi-phase barriers with optional leader-election callbacks and timeout cancellation. `AtomicPtr[T]` and `CountingSemaphore` complete `$std::sync::atomic` and `$std::sync::barrier`.

```vetra
$struct:"AtomicPtr[T]" {
    $priv *T _ptr;
    $fn:"load"(&self, MemoryOrder order) -> *T;
    $fn:"store"(&mut self, *T val, MemoryOrder order) -> $void;
    $fn:"compare_exchange"(&mut self, *T expected, *T desired, MemoryOrder success, MemoryOrder failure) -> Result[*T, *T];
}

$obj:"TrafficControllerBarrier" {
    $priv AtomicU64 _generation;
    $priv AtomicU64 _arrived;
    $priv u64 _party_count;

    $fn:"new"(u64 parties) -> Result[TrafficControllerBarrier, SyncError];
    $fn:"arrive_and_wait"(&mut self) -> Result[u64, SyncError];
    $fn:"arrive_and_wait_timeout"(&mut self, u64 timeout_ns) -> Result[u64, SyncError];
    $fn:"arrive_and_drop"(&mut self) -> Result[$void, SyncError];
    $fn:"reset"(&mut self) -> $void;
    $fn:"generation"(&self) -> u64;
}

$obj:"CountingSemaphore" {
    $fn:"new"(u64 initial_permits, u64 max_permits) -> Result[CountingSemaphore, SyncError];
    $fn:"acquire"(&mut self, u64 permits) -> Result[$void, SyncError];
    $fn:"try_acquire"(&mut self, u64 permits) -> bool;
    $fn:"release"(&mut self, u64 permits) -> Result[$void, SyncError];
}
```

## 7.2 Error Codes & Edge-Case Semantics

| Code | Variant | Trigger Condition | Recovery |
| :--- | :--- | :--- | :--- |
| `ERR_SYNC_001` | `ChannelClosed` | `send()` or `recv()` on closed `UnbufferedChannel` / `BoundedChannel` / `PriorityChannel` | Drain remaining buffered items or exit worker loop |
| `ERR_SYNC_002` | `ChannelFull` | `try_send()` when `BoundedChannel` capacity is reached | Apply backpressure or retry with exponential backoff |
| `ERR_SYNC_003` | `WaitTimeout` | `arrive_and_wait_timeout()` or `select_timeout()` deadline elapsed | Inspect barrier generation or cancel pending branch |
| `ERR_SYNC_004` | `InvalidPartyCount` | `TrafficControllerBarrier::new(0)` or `arrive_and_drop()` below 1 party | Validate `parties >= 1` before initialization |
| `ERR_SYNC_005` | `SemaphoreOverflow` | `CountingSemaphore::release()` exceeds `max_permits` | Clamp released permits to `max_permits` |
| `ERR_SYNC_006` | `HazardDomainExhausted` | Thread exceeds `HazardDomain` slot limit without `retire()`/`reclaim()` | Retire stale pointers or widen domain slot table |

* **`SeqLock[T]` Tearing & Retry**: `T` must be trivially copyable (`Copy`) and free of interior pointers. `read_optimistic()` spins if the sequence counter is odd (writer active) or changes between pre-read and post-read acquire fences.
* **`HazardDomain` Reclamation**: Deferred nodes are only freed once no active thread holds a matching hazard pointer; calling `reclaim()` from a pinned reader is safe and skips protected addresses.

## 7.3 Memory Ordering, Thread-Safety & Language Parity

* **Memory Ordering**: `MemoryOrder::Relaxed` provides atomicity only; `Acquire`/`Release` pairs establish happens-before edges across threads; `SeqCst` enforces a single total modification order across all `SeqCst` operations and `memory_fence(MemoryOrder::SeqCst)`.
* **Thread-Safety**: `AtomicU64`, `AtomicPtr[T]`, `MpmcRingBuffer`, `BoundedChannel`, `TrafficControllerBarrier`, `CountingSemaphore`, and `HazardDomain` are thread-safe (`Send + Sync`). `SelectMultiplexer` is thread-local per polling routine.

| Vetra Primitive | C11 / C++20 | Go | Rust | Java |
| :--- | :--- | :--- | :--- | :--- |
| `AtomicU64` / `MemoryOrder` | `std::atomic<uint64_t>` / `std::memory_order` | `sync/atomic.Uint64` | `std::sync::atomic::AtomicU64` | `AtomicLong` / `VarHandle` |
| `TrafficControllerBarrier` | `std::barrier` (C++20) | `sync.WaitGroup` + phase | `std::sync::Barrier` | `CyclicBarrier` |
| `CountingSemaphore` | `std::counting_semaphore` (C++20) | `golang.org/x/sync/semaphore` | `tokio::sync::Semaphore` | `java.util.concurrent.Semaphore` |
| `BoundedChannel[T]` | N/A (custom / TBB) | `make(chan T, n)` | `crossbeam_channel::bounded` | `ArrayBlockingQueue<T>` |

## 7.4 Pure Vetra Test & Verification Example

```vetra
at $env:$path::$default <- "std.sync" get { "TrafficControllerBarrier", "CountingSemaphore" }

$fn:"verify_barrier_and_semaphore"() -> Result[$void, SyncError] {
    TrafficControllerBarrier barrier = TrafficControllerBarrier::new(1)?;
    u64 gen = barrier.arrive_and_wait()?;
    $assert(gen == 1);

    CountingSemaphore sem = CountingSemaphore::new(2, 4)?;
    $assert(sem.try_acquire(2));
    $assert(!sem.try_acquire(1));
    sem.release(1)?;
    $assert(sem.try_acquire(1));
    $ret Ok($void);
}
```

