# CONCURRENCY, THREADS, MUTEXES, FUTURES & COORDINATION LIBRARY ($std::concurrency)

- **NOTE**: This specification defines the complete Concurrency & Multithreading Standard Library (`$std::concurrency`, aliased as `$std::thread`), covering `<thread>` (`Thread`, `JThread`, `StopToken`), `<mutex>` / `<shared_mutex>` (`Mutex`, `RecursiveMutex`, `TimedMutex`, `ScopedLock`, `UniqueLock`, `SharedMutex`, `SharedLock`, `OnceFlag`), `<condition_variable>` (`ConditionVariable`, `ConditionVariableAny`), `<atomic>` (`Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef`), `<future>` (`Future`, `SharedFuture`, `Promise`, `PackagedTask`, `async`), and C++20 coordination primitives `<semaphore>`, `<latch>`, and `<barrier>` — layered over [`std-sync-library.md`](std-sync-library.md) and `$std::routines`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Lowering Target |
| :--- | :--- | :--- | :--- |
| **`$std::concurrency::thread`** | `<thread>` | `Thread`, `JThread`, `StopSource`, `StopToken`, `StopCallback`, `ThreadId`, `this_thread` | `$thread` OS TCB or M:N `$routine` |
| **`$std::concurrency::mutex`** | `<mutex>`, `<shared_mutex>` | `Mutex`, `RecursiveMutex`, `TimedMutex`, `RecursiveTimedMutex`, `LockGuard`, `ScopedLock`, `UniqueLock`, `SharedMutex`, `SharedTimedMutex`, `SharedLock`, `OnceFlag`, `call_once` | OS Futex + `$routine` Park Queue |
| **`$std::concurrency::cv`** | `<condition_variable>` | `ConditionVariable`, `ConditionVariableAny`, `CvStatus` | Waiter Park List + Futex Wake |
| **`$std::concurrency::atomic`** | `<atomic>` | `Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef[T]`, C++20 `wait`/`notify_*` | `lock cmpxchg` / `ldaxr`/`stlxr` |
| **`$std::concurrency::future`** | `<future>` | `Future[T]`, `SharedFuture[T]`, `Promise[T]`, `PackagedTask`, `async`, `Launch` | Shared State Channel / `$worker_pool` |
| **`$std::concurrency::coord`** | `<semaphore>`, `<latch>`, `<barrier>` | `CountingSemaphore`, `BinarySemaphore`, `SyncLatch`, `SyncBarrier` | `$vmem.$tier0_cache` Atomics |

- **IRQ-Safe Critical Sections & IPI Wakeup**: Spinlocks, atomic `wait`/`notify_*` cross-core wakeups, and non-preemptible critical sections interoperate with `InterruptDisableGuard`, `$@ IrqCriticalSection`, `LocalApic::send_ipi`, and `ThreadedIrqWorker` in [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. THREADS, COOPERATIVE CANCELLATION & THIS_THREAD (`<thread>`)

```vetra
$struct: ThreadId {
    $field: u64 raw_id;
}

$class: "StopToken" {
    $field: *void stop_state;
    $fn:"stop_requested"() -> bool;
    $fn:"stop_possible"() -> bool;
}

$class: "StopSource" {
    $fn:"new"() -> StopSource;
    $fn:"get_token"() -> StopToken;
    $fn:"request_stop"() -> bool;
    $fn:"stop_requested"() -> bool;
}

$class: "StopCallback"[Fn] {
    $fn:"new"(StopToken tok, Fn cb) -> StopCallback[Fn];
}

$class: "Thread" {
    $field: ThreadId id;
    $field: bool joinable_flag;

    $fn:"spawn"[Fn](Fn entry, *args) -> Thread;
    $fn:"joinable"() -> bool;
    $fn:"join"() -> Result[void, string];
    $fn:"detach"() -> Result[void, string];
    $fn:"get_id"() -> ThreadId;
    $fn:"hardware_concurrency"() -> u32;
}

# C++20 cooperative automatically-joining RAII thread
$class: "JThread" {
    $field: Thread inner_thread;
    $field: StopSource stop_src;

    $fn:"spawn"[Fn](Fn entry_with_stop_token, *args) -> JThread;
    $fn:"request_stop"() -> bool;
    $fn:"get_stop_token"() -> StopToken;
    $fn:"join"() -> Result[void, string];
}

# this_thread utilities
$fn:"this_thread_get_id"() -> ThreadId;
$fn:"this_thread_yield"() -> void;
$fn:"this_thread_sleep_for"(Duration d) -> void;
$fn:"this_thread_sleep_until"(Instant t) -> void;
```

---

# 3. MUTEXES, SHARED MUTEXES & LOCK GUARDS (`<mutex>`, `<shared_mutex>`)

```vetra
$enum: LockTag : uint8 {
    Default   = 0,
    DeferLock = 1,
    TryToLock = 2,
    AdoptLock = 3
}

$class: "Mutex" {
    $field: $atomic[u32] futex_word;
    $fn:"new"() -> Mutex;
    $fn:"lock"() -> void;
    $fn:"try_lock"() -> bool;
    $fn:"unlock"() -> void;
}

$class: "RecursiveMutex" {
    $field: $atomic[u64] owner_tid;
    $field: u32 recursion_depth;
    $fn:"lock"() -> void;
    $fn:"try_lock"() -> bool;
    $fn:"unlock"() -> void;
}

$class: "TimedMutex" {
    $fn:"lock"() -> void;
    $fn:"try_lock"() -> bool;
    $fn:"try_lock_for"(Duration timeout) -> bool;
    $fn:"try_lock_until"(Instant deadline) -> bool;
    $fn:"unlock"() -> void;
}

$class: "SharedMutex" {
    $field: $atomic[i64] rw_state;       # >=0 reader count, -1 exclusive writer
    $fn:"lock"() -> void;                # Exclusive write lock
    $fn:"try_lock"() -> bool;
    $fn:"unlock"() -> void;
    $fn:"lock_shared"() -> void;         # Concurrent reader lock
    $fn:"try_lock_shared"() -> bool;
    $fn:"unlock_shared"() -> void;
}

$type: RecursiveTimedMutex <- TimedMutex;
$type: SharedTimedMutex    <- SharedMutex;

# RAII Lock Wrappers & Once Initialization
$class: "LockGuard"[M]   { $field: *mut M mtx; $fn:"new"(&mut M m) -> LockGuard[M]; }
$class: "ScopedLock"     { $fn:"acquire_all"(*mut_locks) -> ScopedLock; }  # Deadlock-free ordering
$class: "UniqueLock"[M]  { $field: *mut M mtx; $field: bool owns; $fn:"lock"() -> void; $fn:"unlock"() -> void; $fn:"owns_lock"() -> bool; }
$class: "SharedLock"[M]  { $field: *mut M mtx; $field: bool owns; $fn:"lock"() -> void; $fn:"unlock"() -> void; }

$struct: OnceFlag {
    $field: $atomic[u32] done_state;
}
$fn:"call_once"[Fn](&mut OnceFlag flag, Fn func, *args) -> void;
```

---

# 4. CONDITION VARIABLES, FULL ATOMICS & FUTURES

## 1. `<condition_variable>`
```vetra
$enum: CvStatus : uint8 {
    NoTimeout = 0,
    Timeout   = 1
}

$class: "ConditionVariable" {
    $field: $atomic[u32] seq;
    $fn:"new"() -> ConditionVariable;
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
    $fn:"wait"(&mut UniqueLock[Mutex] lock) -> void;
    $fn:"wait_pred"[Pred](&mut UniqueLock[Mutex] lock, Pred p) -> void;
    $fn:"wait_for"(&mut UniqueLock[Mutex] lock, Duration d) -> CvStatus;
    $fn:"wait_until"(&mut UniqueLock[Mutex] lock, Instant t) -> CvStatus;
}

$type: ConditionVariableAny <- ConditionVariable;
```

## 2. `<atomic>`: Generic `Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef[T]`
```vetra
$struct: AtomicFlag {
    $field: $atomic[bool] flag;
    $fn:"test_and_set"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"clear"(MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"test"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
}

$struct: AtomicBool {
    $field: $atomic[bool] val;
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"store"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"exchange"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"compare_exchange_strong"(&mut bool expected, bool desired) -> bool;
    $fn:"wait"(bool old, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
}

$class: "Atomic"[T] {
    $field: $atomic[T] raw;
    $fn:"is_lock_free"() -> bool;
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"store"(T desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"exchange"(T desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"compare_exchange_weak"(&mut T expected, T desired) -> bool;
    $fn:"compare_exchange_strong"(&mut T expected, T desired) -> bool;
    $fn:"fetch_add"(T delta, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"fetch_sub"(T delta, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"wait"(T old, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
}

$type: AtomicRef[T] <- Atomic[T];
$fn:"atomic_thread_fence"(MemoryOrder ord) -> void;
```

## 3. `<future>`: Asynchronous `Promise[T]`, `Future[T]`, `SharedFuture[T]`, `PackagedTask`, `async`
```vetra
$enum: Launch : uint8 {
    Async    = 0x01,  # Dedicated OS $thread or $worker_pool
    Deferred = 0x02,  # Lazy evaluation upon .get()
    Routine  = 0x04   # Asynchronous ~$routine spawn
}

$enum: FutureStatus : uint8 {
    Ready    = 0,
    Timeout  = 1,
    Deferred = 2
}

$class: "Future"[T] {
    $field: *void shared_state;
    $fn:"get"() -> Result[T, string];
    $fn:"valid"() -> bool;
    $fn:"wait"() -> void;
    $fn:"wait_for"(Duration d) -> FutureStatus;
    $fn:"share"() -> SharedFuture[T];
}

$class: "SharedFuture"[T] {
    $field: *void shared_state;
    $fn:"get"() -> Result[&T, string];
    $fn:"valid"() -> bool;
    $fn:"wait"() -> void;
}

$class: "Promise"[T] {
    $field: *void shared_state;
    $fn:"new"() -> Promise[T];
    $fn:"get_future"() -> Future[T];
    $fn:"set_value"(T val) -> void;
    $fn:"set_exception"(ExceptionPtr err) -> void;
}

$class: "PackagedTask"[R] {
    $fn:"new"[Fn](Fn task) -> PackagedTask[R];
    $fn:"get_future"() -> Future[R];
    $fn:"invoke"(*args) -> void;
}

$fn:"async"[Fn, R](Launch policy, Fn func, *args) -> Future[R];
```

---

# 5. C++20 COORDINATION PRIMITIVES (`<semaphore>`, `<latch>`, `<barrier>`)

```vetra
# 1. Counting & Binary Semaphores (<semaphore>)
$class: "CountingSemaphore"[LeastMaxValue: i64 <- 65535] {
    $field: $atomic[i64] counter;
    $fn:"new"(i64 desired) -> CountingSemaphore[LeastMaxValue];
    $fn:"release"(i64 update <- 1) -> void;
    $fn:"acquire"() -> void;
    $fn:"try_acquire"() -> bool;
    $fn:"try_acquire_for"(Duration d) -> bool;
    $fn:"max"() -> i64 { $ret LeastMaxValue; }
}

$type: BinarySemaphore <- CountingSemaphore[1];

# 2. Single-Use Countdown Latch (<latch>)
$class: "SyncLatch" {
    $field: $atomic[i64] counter;
    $fn:"new"(i64 expected) -> SyncLatch;
    $fn:"count_down"(i64 n <- 1) -> void;
    $fn:"try_wait"() -> bool;
    $fn:"wait"() -> void;
    $fn:"arrive_and_wait"(i64 n <- 1) -> void;
}

# 3. Reusable Phase Barrier (<barrier>)
$class: "SyncBarrier"[CompletionFn <- DefaultNoopCompletion] {
    $field: $atomic[i64] expected_cnt;
    $field: $atomic[u64] phase_epoch;
    $field: CompletionFn on_complete;

    $fn:"new"(i64 expected, CompletionFn cb <- CompletionFn::default()) -> SyncBarrier[CompletionFn];
    $fn:"arrive"(i64 n <- 1) -> u64;    # Returns arrival token
    $fn:"wait"(u64 arrival_token) -> void;
    $fn:"arrive_and_wait"() -> void;
    $fn:"arrive_and_drop"() -> void;
}

# Deep Learning Collective All-Reduce & Async DataLoader Prefetch Workers (backing $std::dl::distributed & DataLoader over $pshard/$preg/$pbuf)
$enum: CollectiveBackendKind : uint8 { NCCL = 0, GLOO = 1, MPI = 2, UCC = 3 }
$enum: ReduceOp : uint8 { SUM = 0, AVG = 1, PRODUCT = 2, MIN = 3, MAX = 4 }

$class: "CollectiveCommBackend" {
    $field: CollectiveBackendKind backend;
    $field: i32 world_size;
    $field: i32 rank;

    $fn:"init_process_group"(CollectiveBackendKind backend <- CollectiveBackendKind::NCCL, i32 rank <- 0, i32 world_size <- 1) -> CollectiveCommBackend;
    $fn:"all_reduce_preg"(&$self, $mut $preg[float32] grad_bucket, ReduceOp op <- ReduceOp::SUM, bool async_op <- false) -> Option[Future[void]];
    $fn:"all_reduce_pshard"(&$self, $mut $pshard[float32] sharded_tensor, ReduceOp op <- ReduceOp::SUM) -> void;
    $fn:"broadcast_pbuf"(&$self, $mut $pbuf[float32] buf, i32 src_rank <- 0) -> void;
    $fn:"all_gather_pshard"(&$self, $mut $plist[$preg[float32]] out_list, &$pshard[float32] shard) -> void;
    $fn:"reduce_scatter_pshard"(&$self, $mut $pshard[float32] out_shard, &$plist[$preg[float32]] in_list, ReduceOp op <- ReduceOp::SUM) -> void;
    $fn:"barrier"(&$self) -> void;
}

$class: "AsyncPrefetchWorkerPool"[T] {
    $field: u32 num_workers;
    $field: u32 prefetch_factor;
    $field: bool pin_memory;

    $fn:"new"(u32 num_workers <- 4u, u32 prefetch_factor <- 2u, bool pin_memory <- true) -> AsyncPrefetchWorkerPool[T];
    $fn:"submit_batch_task"($mut self, Fn[T(u64)] producer, u64 batch_idx) -> Future[T];
    $fn:"shutdown"($mut self) -> void;
}
```

---

# 6. FORMAL STATE MACHINE: MUTEX CONTENTION & FUTEX WAKEUP ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_mtx_unlocked      { $id: 0; $name: "MTX_UNLOCKED"; }
$struct: $state_mtx_locked_no_w   { $id: 1; $name: "MTX_LOCKED_UNCONTENDED"; }
$struct: $state_mtx_contended     { $id: 2; $name: "MTX_CONTENDED_FUTEX_WAITERS"; $waiters: uint32; }
$struct: $state_mtx_waking        { $id: 3; $name: "MTX_FUTEX_WAKE_HANDOFF"; }
$struct: $state_mtx_shared_read   { $id: 4; $name: "MTX_SHARED_READERS_ACTIVE"; $readers: uint32; }
$struct: $state_mtx_timed_out     { $id: 5; $name: "MTX_DEADLINE_TIMED_OUT"; }

$stmac: ($name <- "concurrent_mutex_futex_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_mtx_unlocked;

    $transition: ($from <- &$state_mtx_unlocked, $to <- &$state_mtx_locked_no_w, $guard <- (cas_0_to_1_ok == true)) {
        $current_state <- &$state_mtx_locked_no_w;
    }
    $transition: ($from <- &$state_mtx_locked_no_w, $to <- &$state_mtx_contended, $guard <- (contender_parked == true)) {
        $current_state <- &$state_mtx_contended;
    }
    $transition: ($from <- &$state_mtx_contended, $to <- &$state_mtx_waking, $guard <- (owner_unlocked == true)) {
        $current_state <- &$state_mtx_waking;
    }
    $transition: ($from <- &$state_mtx_waking, $to <- &$state_mtx_unlocked, $guard <- (all_waiters_drained == true)) {
        $current_state <- &$state_mtx_unlocked;
    }
    $transition: ($from <- &$state_mtx_unlocked, $to <- &$state_mtx_shared_read, $guard <- (lock_shared_acquired == true)) {
        $current_state <- &$state_mtx_shared_read;
    }
    $transition: ($from <- &$state_mtx_contended, $to <- &$state_mtx_timed_out, $guard <- (try_lock_for_expired == true)) {
        $current_state <- &$state_mtx_timed_out;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:  { LockTag, CvStatus, Launch, FutureStatus, CollectiveBackendKind, ReduceOp },
    $struct: { ThreadId, OnceFlag, AtomicFlag, AtomicBool, $state_mtx_unlocked, $state_mtx_locked_no_w, $state_mtx_contended, $state_mtx_waking, $state_mtx_shared_read, $state_mtx_timed_out },
    $obj:   { StopToken, StopSource, StopCallback, Thread, JThread, Mutex, RecursiveMutex, TimedMutex, RecursiveTimedMutex, SharedMutex, SharedTimedMutex, LockGuard, ScopedLock, UniqueLock, SharedLock, ConditionVariable, ConditionVariableAny, Atomic, AtomicRef, Future, SharedFuture, Promise, PackagedTask, CountingSemaphore, BinarySemaphore, SyncLatch, SyncBarrier, CollectiveCommBackend, AsyncPrefetchWorkerPool },
    $fn:    { this_thread_get_id, this_thread_yield, this_thread_sleep_for, this_thread_sleep_until, call_once, atomic_thread_fence, async },
    $stmac: { concurrent_mutex_futex_fsm }
}
```

---

# 8. PRACTICAL JTHREAD & COOPERATIVE STOP_TOKEN EXAMPLE

```vetra
at $env:$path::$default <- "std.concurrency" get { "JThread", "StopToken", "SyncLatch" }

$fn:"spawn_cooperative_workers"() -> void {
    $var: SyncLatch ready_latch <- SyncLatch.new(1);
    $var: JThread worker <- JThread.spawn($fn(StopToken tok) -> void {
        ready_latch.count_down(1);
        while (!tok.stop_requested()) {
            break;
        }
    });
    ready_latch.wait();
    worker.request_stop();
}
```

---

# 9. EXTENDED API REFERENCE: MEMORY ORDER, ERRORS, SAFETY & PARITY (`$std::concurrency`)

## 1. `MemoryOrder` & Atomic Guarantees

```vetra
$enum: MemoryOrder : uint8 {
    Relaxed = 0,   # Atomicity only; no cross-thread happens-before ordering
    Consume = 1,   # Data-dependency ordering (promoted to Acquire on most targets)
    Acquire = 2,   # Prevents subsequent reads/writes from reordering before this load
    Release = 3,   # Prevents prior reads/writes from reordering after this store
    AcqRel  = 4,   # Combined Acquire + Release for read-modify-write ops
    SeqCst  = 5    # Total sequential consistency across all threads
}
```

- **Lock-free guarantee**: `Atomic[T].is_lock_free()` is `$comptime`-evaluable; 1/2/4/8-byte aligned primitives are lock-free on all 64-bit targets, and 16-byte `Atomic[u128]` uses `cmpxchg16b` (x86_64) / `ldxp+stxp` (AArch64) or falls back to a sharded spinlock table when unsupported.

## 2. Edge Cases & Deadlock-Avoidance Contracts

- **`Thread` vs `JThread` drop behavior**: dropping a `Thread` while `joinable() == true` triggers `$panic("Thread dropped without join or detach")`. `JThread.$drop` automatically calls `request_stop()` and `join()`.
- **Spurious wakeups**: `ConditionVariable.wait` and `Atomic.wait` may wake spuriously; callers MUST re-check the predicate in a `while` loop or use `wait_pred`.
- **`ScopedLock` deadlock freedom**: `ScopedLock.acquire_all(...)` uses a try-and-backoff + canonical address ordering algorithm (C++ `std::lock`) so acquiring `[m1, m2]` and `[m2, m1]` concurrently can never deadlock.
- **`Promise` / `Future` single-shot vs shared**: calling `Future.get()` transfers ownership and invalidates `valid()`; use `future.share()` to obtain a `SharedFuture[T]` for multiple readers. Dropping an unfulfilled `Promise` sets `ERR_CONC_003` (`BROKEN_PROMISE`) on the `Future`.
- **`SyncBarrier` phase drop**: `arrive_and_drop()` decrements both the current phase counter and the expected count for all future phases; calling `wait()` after `arrive_and_drop()` is invalid (`ERR_CONC_008`).

## 3. Error Codes (`ERR_CONC_001`–`ERR_CONC_010`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_CONC_001` | `NOT_JOINABLE` | `Thread.join()` or `detach()` on already joined/detached/moved `Thread` |
| `ERR_CONC_002` | `RESOURCE_DEADLOCK_WOULD_OCCUR` | `Thread.join()` called on self (`this_thread_get_id() == self.id`) |
| `ERR_CONC_003` | `BROKEN_PROMISE` | `Promise` dropped before `set_value` or `set_exception` |
| `ERR_CONC_004` | `FUTURE_ALREADY_RETRIEVED` | `Promise.get_future()` called more than once |
| `ERR_CONC_005` | `NO_STATE` | `Future.get()` / `wait()` called on invalid (`valid() == false`) `Future` |
| `ERR_CONC_006` | `SEMAPHORE_COUNT_INVALID` | `CountingSemaphore` initialized `< 0` or `release()` exceeds `LeastMaxValue` |
| `ERR_CONC_007` | `LATCH_COUNT_NEGATIVE` | `SyncLatch.new(n)` or `count_down(n)` with `n < 0` or underflow |
| `ERR_CONC_008` | `BARRIER_ARRIVE_OVERFLOW` | More arrivals than `expected_cnt` or `wait()` after `arrive_and_drop()` |
| `ERR_CONC_009` | `THREAD_SPAWN_FAILED` | OS thread creation failed (`EAGAIN` / `ENOMEM`) |
| `ERR_CONC_010` | `OPERATION_TIMED_OUT` | `try_lock_for`, `wait_for`, or `try_acquire_for` deadline elapsed |

## 4. Thread-Safety, Platform Notes & Parity

- **Platform primitives**: Linux uses `futex(FUTEX_WAIT_BITSET / FUTEX_WAKE)` + `clone3`/`pthread`; Windows uses `WaitOnAddress` + `SRWLOCK`; macOS uses `os_unfair_lock` / `__ulock_wait`. When executing inside an M:N `$routine`, blocking calls yield cooperatively to the `$tc` scheduler instead of blocking the OS carrier thread.
- **Memory ownership**: `Thread.spawn` moves captured arguments into the new thread's stack frame; all captures must satisfy `Send`.

| Feature | C11 | C++20 | Python | Rust | Java | Vetra (`$std::concurrency`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Auto-joining thread | – | `std::jthread` | `Thread` | `std::thread::scope` | `Thread` / `ExecutorService` | `JThread` + `StopToken` |
| Mutex / RWLock | `mtx_t` | `std::mutex`, `shared_mutex` | `threading.Lock`, `RLock` | `std::sync::Mutex`, `RwLock` | `ReentrantLock`, `ReadWriteLock` | `Mutex`, `SharedMutex`, `ScopedLock` |
| Atomics + wait | `<stdatomic.h>` | `std::atomic::wait` | – | `std::sync::atomic` | `java.util.concurrent.atomic` | `Atomic[T]` + `wait`/`notify_*` |
| Future / Promise | – | `std::future`, `promise` | `concurrent.futures.Future` | `Future` (`async`) | `CompletableFuture` | `Future[T]`, `Promise[T]` |
| Latch / Barrier / Sem | – | `<latch>`, `<barrier>`, `<semaphore>` | `threading.Barrier`, `Semaphore` | `tokio::sync::Semaphore` | `CountDownLatch`, `CyclicBarrier` | `SyncLatch`, `SyncBarrier`, `CountingSemaphore` |

## 5. Test & Benchmark Guidance

- **TSan / Loom-style model checking**: run `Mutex`, `SharedMutex`, `RingBuffer`, and `SyncBarrier` tests under Vetra's deterministic scheduler permutation harness (`vetra test --sched-fuzz`) to catch missing `Acquire`/`Release` fences.
- **Contention benchmark**: measure uncontended `Mutex.lock`/`unlock` (< 15 ns) and 8-thread `SharedMutex` read-heavy (99% read / 1% write) scaling.

```vetra
at $env:$path::$default <- "std.concurrency" get { "Mutex", "ScopedLock", "Promise", "Future", "Thread" }

$fn:"transfer_with_scoped_lock"(&mut Mutex from_mtx, &mut Mutex to_mtx, &mut i64 a, &mut i64 b, i64 amt) -> void {
    $var: ScopedLock guard <- ScopedLock.acquire_all(from_mtx, to_mtx);
    a <- a - amt;
    b <- b + amt;
}
```
