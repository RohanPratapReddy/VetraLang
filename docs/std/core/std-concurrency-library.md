# CONCURRENCY, THREADS, MUTEXES, FUTURES & COORDINATION LIBRARY ($std::concurrency)

- **NOTE**: This specification defines the complete Concurrency & Multithreading Standard Library (`$std::concurrency`, aliased as `$std::thread`), covering `<thread>` (`Thread`, `JThread`, `StopToken`, scoped threads, thread pools), `<mutex>` / `<shared_mutex>` (`Mutex`, `RecursiveMutex`, `TimedMutex`, `ScopedLock`, `UniqueLock`, `SharedMutex`, `SharedLock`, `OnceFlag`, data-owning `Guarded[T]`/`RwGuarded[T]`), `<condition_variable>` (`ConditionVariable`, `ConditionVariableAny`), `<atomic>` (`Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef[T]`, `AtomicStamped[T]`), `<future>` (`Future`, `SharedFuture`, `Promise`, `PackagedTask`, `async`, combinators), and C++20 coordination primitives `<semaphore>`, `<latch>`, and `<barrier>` -- layered over [`std-sync-library.md`](std-sync-library.md) and `$std::routines`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: errors are the typed `$enum` `ConcError` (Section 12.2, band `E14400..E14419`, overflow range; the former ordinals `ERR_CONC_001`..`ERR_CONC_010` are documented aliases). `MemoryOrder` and `MemScope` are **defined in** [`std-sync-library.md`](std-sync-library.md) Section 2.1 (`Consume` is an alias of `Acquire`) and are only re-used here; the earlier local copy of the enum is removed. Every API that can wait is `ASYNC` (Section 1.2): the calling `$routine` parks, **never an OS `$thread`**; the earlier blocking `lock() -> void`/`join() -> Result[void, string]` signatures are now `$handle` forms.

# 0. ASYNC RUNTIME HOOKS USED BY THE COMPILER PIPELINE

The streaming compiler, executor and debugger ([compilation-engine](../../engines/compilation-engine.md) section 0.5) are built on this runtime: `Future` and the `poll(frame, waker) -> Poll` protocol, `Waker`, bounded `$channel` between pipeline stages (default capacity `256`, a full channel suspends the producer), `spawn` for per-function jobs keyed by function hash with deduplication, a worker pool sized by `--compile-threads`, and cancellation tokens (used to cancel superseded LSP and tier-up jobs). `$async`/`$await` lowering is a bootstrap level nine feature: each `$async` function becomes a state machine record whose suspension points are VBF/DCVBF anchors, which is also what the async debugger steps over. `--async-compile=off` runs the same code with an inline single-task executor.


## Table of contents

1. Architecture, execution classes & layering over `$std::sync`
2. Threads, stop tokens, scoped threads, `this_thread` (`<thread>`)
3. Mutexes, shared mutexes, lock wrappers & `call_once` (`<mutex>`, `<shared_mutex>`)
4. Condition variables, atomics & futures
5. Coordination primitives (`<semaphore>`, `<latch>`, `<barrier>`), collectives & prefetch pools
6. Executors and thread pools (`java.util.concurrent`, `concurrent.futures`)
7. Formal state machines (`$stmac`)
8. Export declarations (`$export`)
9. Worked examples
10. Memory model summary and deadlock-avoidance contracts
11. Platform notes
12. Extended API reference: errors, thread-safety, parity, migration, tests & benchmarks

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Lowering Target |
| :--- | :--- | :--- | :--- |
| **`$std::concurrency::thread`** | `<thread>` | `Thread`, `ThreadBuilder`, `JThread`, `StopSource`, `StopToken`, `StopCallback`, `ThreadId`, `ThreadScope`, `CpuSet`, `this_thread` | `$thread` OS TCB or M:N `$routine` |
| **`$std::concurrency::mutex`** | `<mutex>`, `<shared_mutex>` | `Mutex`, `RecursiveMutex`, `TimedMutex`, `RecursiveTimedMutex`, `LockGuard`, `ScopedLock`, `UniqueLock`, `SharedMutex`, `SharedTimedMutex`, `SharedLock`, `OnceFlag`, `call_once`, `Guarded[T]`, `RwGuarded[T]` | OS Futex + `$routine` Park Queue |
| **`$std::concurrency::cv`** | `<condition_variable>` | `ConditionVariable`, `ConditionVariableAny`, `CvStatus` | Waiter Park List + Futex Wake |
| **`$std::concurrency::atomic`** | `<atomic>` | `Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef[T]`, `AtomicStamped[T]`, C++20 `wait`/`notify_*` | `lock cmpxchg` / `ldaxr`/`stlxr` / LSE |
| **`$std::concurrency::future`** | `<future>` | `Future[T]`, `SharedFuture[T]`, `Promise[T]`, `PackagedTask`, `async`, `Launch`, `when_all`, `when_any` | Shared State Channel / `$worker_pool` |
| **`$std::concurrency::coord`** | `<semaphore>`, `<latch>`, `<barrier>` | `CoordSemaphore`, `BinarySemaphore`, `SyncLatch`, `SyncBarrier` | `$vmem.$tier0_cache` Atomics |
| **`$std::concurrency::exec`** | (none; `java.util.concurrent.Executor*`, `concurrent.futures`) | `Executor`, `ThreadPool`, `ScheduledExecutor`, `ExecutorOptions` | `$worker_pool` over `$std::routines` |

- **IRQ-Safe Critical Sections & IPI Wakeup**: Spinlocks, atomic `wait`/`notify_*` cross-core wakeups, and non-preemptible critical sections interoperate with `InterruptDisableGuard`, `$@ IrqCriticalSection`, `LocalApic::send_ipi`, and `ThreadedIrqWorker` in [`$std::interrupts`](../systems/std-interrupts-library.md).
- **Layering**: `$std::sync` provides atomics, spin/ticket locks, channels, `CancelToken`, `Parker`, `TrafficControllerBarrier`, `CountingSemaphore`, `CountDownLatch`, `Once`/`OnceCell`; this library adds the *blocking-looking* OS-style facades on top. Where both define a type of the same name (`CountingSemaphore`) the types are distinct and qualified (`$std::concurrency::CountingSemaphore` wraps `$std::sync::CountingSemaphore` with the C++20 `LeastMaxValue` compile-time bound).
- **Prelude names**: `Guarded[T]` is the Rust `Mutex<T>`/`parking_lot::Mutex<T>` equivalent (the mutex **owns** the data it protects); `Mutex` is the C++ shape (guards no data). References to `Mutex[T]` in sibling documents mean `Guarded[T]`.
- **Relation to `$handle[T]`**: `$handle[T]` is the language-level async result (conventions); `Future[T]`/`Promise[T]` are a library-level *one-shot channel with a separate producer and consumer* (the C++ model). `Future::into_handle()` and `Promise::from_handle()` convert (Section 4.3).

## 1.1 Reader's rules for the Hyper-Async model

1. A lock that may be held across an `$await` must be one of this library's **routine-aware** locks (`Mutex`, `SharedMutex`, `Guarded`, ...): they park routines, not threads. Spin/ticket/MCS locks of `$std::sync` must not be held across `$await`/`$select`/`$yield` (`E_CRITICAL_SECTION_SUSPEND`).
2. A `Thread` is an OS thread running a `$routine` scheduler (`$worker`); `Thread::spawn` is `COMPUTE` (it enqueues thread creation to the engine and returns immediately); the thread's *completion* is awaited with `join()` (`ASYNC`).
3. Priority inheritance (`$pi`) is opt-in per mutex (`MutexOptions.priority_inherit`), implemented by boosting the owner's `$tc` priority class while a higher-priority waiter is parked; it is `COMPUTE` bookkeeping, not a gate.

## 1.2 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `try_lock*`, `unlock*`, `notify_one/all`, `Atomic*` ops (`load/store/exchange/compare_exchange/fetch_*`/`is_lock_free`), `StopSource.request_stop`, `StopToken.stop_requested`, `Promise.set_value/set_exception`, `Future.valid/is_ready`, `SyncLatch.count_down/try_wait`, `CoordSemaphore.release/try_acquire`, `Thread::spawn`/`joinable`/`detach`/`get_id`, `ThreadBuilder.*`, `ThreadPool::submit` (enqueue only) | runs on the caller; never parks; lock-free or a bounded critical section of at most a few hundred cycles |
| **ASYNC** | `Mutex.lock`, `SharedMutex.lock/lock_shared/lock_upgradable`, `Guarded.lock`, `RwGuarded.read/write`, `ScopedLock.acquire_all`, `UniqueLock.lock`, `try_lock_for/until`, `ConditionVariable.wait*`, `Atomic.wait`, `Future.get/wait/wait_for/wait_until`, `SharedFuture.get`, `Thread.join`, `JThread.join`, `call_once` (losers), `CoordSemaphore.acquire/try_acquire_for`, `SyncLatch.wait/arrive_and_wait`, `SyncBarrier.wait/arrive_and_wait`, `this_thread_sleep_for/until`, collectives, `ThreadPool.shutdown`, `parallel_for` | return `$handle[T]`; `await` parks only the awaiting routine/`$micro_routine`; completion via `$intr_cycle`; every ASYNC wait takes the trailing `Option[Deadline] deadline` and `Option[CancelToken] cancel` of the language convention ([`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) Section 15.2): expiry completes with `ERR_CONC_OPERATION_TIMED_OUT`, cancellation with `ERR_CONC_CANCELLED` |
| **SYNC-GATE** | none introduced here | `SeqCst` atomic RMW and `atomic_thread_fence` are hardware instructions, not gates; the only gate adjacent to this library is `fence_scoped(..., MemScope::System)` of `$std::sync` |

---

# 2. THREADS, COOPERATIVE CANCELLATION & THIS_THREAD (`<thread>`)

```vetra
$struct: ThreadId {
    $field: u64 raw_id;
}

$enum: ThreadPriority : u8 { Idle = 0, Low = 1, Normal = 2, High = 3, Realtime = 4 }     # maps to nice / SCHED_* / THREAD_PRIORITY_*; Realtime needs privilege

$struct: CpuSet { $field: $arr[u64] bits; }                                              # one bit per logical CPU; COMPUTE builders: `CpuSet.of([0, 2])`, `.contains(i)`, `.count()`

$class: "StopToken" {
    $field: *void stop_state;
    $fn:"stop_requested"() -> bool;
    $fn:"stop_possible"() -> bool;                                                   # false when the source is gone and no stop was requested (default-constructed token)
    $fn:"as_cancel_token"() -> CancelToken;                                          # bridge to $std::sync::CancelToken (same shared state)
}

$class: "StopSource" {
    $fn:"new"() -> StopSource;
    $fn:"get_token"() -> StopToken;
    $fn:"request_stop"() -> bool;                                                    # true iff THIS call transitioned to stop-requested; runs registered callbacks on the caller
    $fn:"stop_requested"() -> bool;
    $fn:"stop_possible"() -> bool;
}

$class: "StopCallback"[Fn] {
    $fn:"new"(StopToken tok, Fn cb) -> StopCallback[Fn];                                  # runs cb immediately on the caller when stop is already requested; otherwise on the thread calling request_stop; $drop deregisters (waits only if cb is running on another thread)
}

$struct: ThreadBuilder {
    $field: Option[string] name;                                                          # <= 15 bytes on Linux (pthread_setname_np), truncated with a debug warning
    $field: Option[u64] stack_size;                                                       # bytes; >= 16 KiB, rounded up to a page; default 2 MiB
    $field: ThreadPriority priority;
    $field: Option[CpuSet] affinity;
    $field: bool detached;
}
# builder methods (COMPUTE): `with_name`, `with_stack_size`, `with_priority`, `with_affinity`, then `spawn`/`spawn_scoped`

$class: "Thread" {
    $field: ThreadId id;
    $field: bool joinable_flag;

    $fn:"spawn"[Fn](Fn entry, *args) -> Result[Thread, ConcError];                         # COMPUTE; Err(ERR_CONC_THREAD_SPAWN_FAILED) on EAGAIN/ENOMEM; entry and args must be `Send + 'static`
    $fn:"builder"() -> ThreadBuilder;
    $fn:"spawn_with"[Fn](ThreadBuilder b, Fn entry, *args) -> Result[Thread, ConcError];
    $fn:"joinable"() -> bool;
    $fn:"join"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC; Err(ERR_CONC_TASK_PANICKED) carries the panic payload
    $fn:"join_value"[R]() -> $handle[Result[R, ConcError]];                       # for entries returning R (Rust JoinHandle<R>)
    $fn:"detach"() -> Result[$void, ConcError];                                   # COMPUTE
    $fn:"is_finished"() -> bool;                                                      # COMPUTE, Rust is_finished
    $fn:"get_id"() -> ThreadId;
    $fn:"name"() -> Option[string];
    $fn:"set_priority"(ThreadPriority p) -> Result[$void, ConcError];               # ERR_CONC_UNSUPPORTED / PERMISSION via ConcError.os_code
    $fn:"set_affinity"(CpuSet s) -> Result[$void, ConcError];
    $fn:"native_handle"() -> u64;                                                     # $unsafe: pthread_t / HANDLE
    $fn:"hardware_concurrency"() -> u32;                                                   # logical CPUs, 0 when unknown
    $fn:"available_parallelism"() -> u32;                                                  # Rust: respects cgroup quotas / affinity masks; never 0
}

# C++20 cooperative automatically-joining RAII thread
$class: "JThread" {
    $field: Thread inner_thread;
    $field: StopSource stop_src;

    $fn:"spawn"[Fn](Fn entry_with_stop_token, *args) -> Result[JThread, ConcError];        # entry receives its StopToken as the first parameter when it accepts one
    $fn:"request_stop"() -> bool;
    $fn:"get_stop_token"() -> StopToken;
    $fn:"get_stop_source"() -> StopSource;
    $fn:"join"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]];
}

# Scoped threads (Rust std::thread::scope, Java StructuredTaskScope, Python TaskGroup): threads may BORROW locals; the scope cannot exit before all of them finished
$class: "ThreadScope" {
    $fn:"spawn"[Fn, R](Fn entry) -> ScopedJoinHandle[R];                            # entry may capture borrows of the enclosing frame (no 'static bound)
}
$class: "ScopedJoinHandle"[R] { $fn:"join"() -> $handle[Result[R, ConcError]]; $fn:"is_finished"() -> bool; }
$fn:"thread_scope"[R, F](F body) -> $handle[Result[R, ConcError]];                         # ASYNC: awaits every spawned thread; if any panicked, completes with Err(ERR_CONC_TASK_PANICKED) after joining ALL

# this_thread utilities
$fn:"this_thread_get_id"() -> ThreadId;                                                    # COMPUTE
$fn:"this_thread_yield"() -> void;                                                         # COMPUTE: sched_yield / SwitchToThread; inside a routine use `$yield`
$fn:"this_thread_sleep_for"(Duration d, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC: parks on the $tc timer wheel
$fn:"this_thread_sleep_until"(Instant t, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];
$fn:"this_thread_name"() -> Option[string];
$fn:"this_thread_set_name"(string name) -> void;
```

- **`Thread` vs `JThread` drop behaviour**: dropping a `Thread` while `joinable() == true` triggers `$panic("Thread dropped without join or detach")`. `$drop` cannot park, so `JThread.$drop` calls `request_stop()` and enqueues a **background join on the `$tc` reaper** (the thread's captured state therefore must be `Send + 'static`, or the thread must be spawned through `ThreadScope`, whose exit is awaited); `jthread.join().await` joins explicitly and propagates errors.
- **`Thread::spawn` bounds**: `entry` and `args` are moved into the new thread and must be `Send + 'static` (no borrows of the caller's frame). `thread_scope` lifts the `'static` bound because its exit is awaited.
- **Panics** in a thread are caught at the thread boundary (panic isolation, error document Section 6) and surfaced by `join` as `Err(ERR_CONC_TASK_PANICKED)` with the `PanicPayload` in `ConcErrorInfo.payload`; a detached thread's panic goes to `$tc.dead_letter_ch` and the panic hook.
- **`StopToken` model**: stop is a **one-way, sticky** flag with registered callbacks (`StopCallback`) executed exactly once either at registration (already stopped) or by the thread that requests the stop. `StopCallback`s must not throw/panic and must not call `request_stop` on the same source (re-entrancy is safe but pointless).
- **`std::thread::id` ordering/hash**: `ThreadId` is `Eq + Ord + Hash`; ids are never reused during a process lifetime (monotonic `u64`), unlike `pthread_t`.
- **Stack size**: threads run `$routine` workers with segmented stacks; `stack_size` bounds the *native* stack used by `$extern` foreign calls and deep recursion in `$thread` bodies; exceeding it is a stack-overflow `$panic` (error document Section 2.8).

---

# 3. MUTEXES, SHARED MUTEXES & LOCK GUARDS (`<mutex>`, `<shared_mutex>`)

```vetra
$enum: LockTag : uint8 {
    Default   = 0,
    DeferLock = 1,
    TryToLock = 2,
    AdoptLock = 3
}

$struct: MutexOptions {
    $field: bool priority_inherit;     # `$pi`: boost the owner's $tc priority while a higher-priority waiter is parked
    $field: bool fair;                 # FIFO handoff; default false: barging allowed for throughput with eventual fairness (a waiter parked > 1 ms forces the next release to hand off, as parking_lot)
    $field: bool poison_on_panic;      # default false: a panic while locked releases the lock (guards unlock in $drop); true: later lock() fails with ERR_CONC_POISONED (Rust std::sync::Mutex behaviour)
    $field: bool robust;               # lock owner death (thread killed) hands the lock to the next waiter flagged `owner_died` (pthread robust mutex)
}

$trait: BasicLockable { $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]]; $fn:"unlock"() -> void; }
$trait: Lockable : BasicLockable { $fn:"try_lock"() -> bool; }

$class: "Mutex" {
    $field: $atomic[u32] futex_word;                # 0 unlocked, 1 locked, 2 locked+waiters
    $fn:"new"() -> Mutex;
    $fn:"with_options"(MutexOptions o) -> Mutex;
    $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC; the uncontended path (CAS 0->1) completes inline
    $fn:"try_lock"() -> bool;                                                         # COMPUTE; may fail spuriously only under heavy contention (never on an unlocked mutex)
    $fn:"unlock"() -> void;                                                           # COMPUTE; unlock by a non-owner: debug panic / release UB (ERR_CONC_NOT_OWNER via the try_ guard APIs)
    $fn:"is_locked"() -> bool;                                                        # diagnostic only, inherently racy
}

$class: "RecursiveMutex" {
    $field: $atomic[u64] owner_tid;
    $field: u32 recursion_depth;
    $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # re-entrant for the OWNING THREAD/ROUTINE; max depth 2^31-1 (ERR_CONC_INVALID_ARGUMENT on overflow)
    $fn:"try_lock"() -> bool;
    $fn:"unlock"() -> void;
}

$class: "TimedMutex" {
    $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];
    $fn:"try_lock"() -> bool;
    $fn:"try_lock_for"(Duration timeout) -> $handle[bool];                           # ASYNC; equivalent to lock(deadline = Deadline::after(timeout)) mapped to bool
    $fn:"try_lock_until"(Instant deadline) -> $handle[bool];
    $fn:"unlock"() -> void;
}

$class: "SharedMutex" {
    $field: $atomic[i64] rw_state;       # >=0 reader count, -1 exclusive writer; bit 62 = writer-waiting (writer preference: new readers queue behind a waiting writer)
    $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];          # Exclusive write lock (ASYNC)
    $fn:"try_lock"() -> bool;
    $fn:"unlock"() -> void;
    $fn:"lock_shared"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # Concurrent reader lock (ASYNC)
    $fn:"try_lock_shared"() -> bool;
    $fn:"unlock_shared"() -> void;
    $fn:"lock_upgradable"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]];    # parking_lot upgradable read: coexists with readers, excludes writers and other upgradables
    $fn:"upgrade"() -> $handle[Result[$void, ConcError]];                             # upgradable -> exclusive; waits for readers to drain
    $fn:"downgrade"() -> void;                                                        # exclusive -> shared, atomically (no writer can slip in)
}

$type: RecursiveTimedMutex <- TimedMutex;       # recursion is NOT inherited: the C++ RecursiveTimedMutex is `TimedMutex` created with `with_options` + `RecursiveMutex` semantics; use RecursiveMutex.lock(deadline)
$type: SharedTimedMutex    <- SharedMutex;      # all SharedMutex waits already take a Deadline

# Data-owning forms (Rust Mutex[T]/RwLock[T], Java synchronized fields): the data is reachable ONLY through a guard
$class: "Guarded"[T] {
    $fn:"new"(T value) -> Guarded[T];
    $fn:"lock"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[GuardedRef[T], ConcError]];   # GuardedRef derefs to &mut T; $drop unlocks
    $fn:"try_lock"() -> Option[GuardedRef[T]];
    $fn:"get_mut"() -> &mut T;                                                    # exclusive access proves exclusivity: no locking
    $fn:"into_inner"() -> Result[T, ConcError];                                        # Err(ERR_CONC_POISONED) when poisoned
    $fn:"is_poisoned"() -> bool;
    $fn:"clear_poison"() -> void;
}
$class: "RwGuarded"[T] {
    $fn:"new"(T value) -> RwGuarded[T];
    $fn:"read"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[ReadGuardRef[T], ConcError]];     # derefs to &T
    $fn:"write"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[WriteGuardRef[T], ConcError]];   # derefs to &mut T
    $fn:"try_read"() -> Option[ReadGuardRef[T]];
    $fn:"try_write"() -> Option[WriteGuardRef[T]];
}

# RAII Lock Wrappers & Once Initialization (C++ shapes over BasicLockable)
$class: "LockGuard"[M]   { $field: *mut M mtx; $fn:"acquire"(&mut M m, Option[Deadline] deadline <- Option::None) -> $handle[Result[LockGuard[M], ConcError]]; $fn:"adopt"(&mut M m) -> LockGuard[M]; }       # $drop unlocks exactly once
$class: "ScopedLock"     { $fn:"acquire_all"(*mut_locks) -> $handle[Result[ScopedLock, ConcError]]; }          # Deadlock-free ordering (std::lock): try-and-backoff + canonical address order
$class: "UniqueLock"[M]  { $field: *mut M mtx; $field: bool owns; $fn:"new"(&mut M m, LockTag tag <- LockTag::Default) -> $handle[Result[UniqueLock[M], ConcError]]; $fn:"lock"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]]; $fn:"try_lock"() -> bool; $fn:"unlock"() -> void; $fn:"owns_lock"() -> bool; $fn:"release"() -> *mut M; $fn:"mutex"() -> *mut M; }
$class: "SharedLock"[M]  { $field: *mut M mtx; $field: bool owns; $fn:"new"(&mut M m, LockTag tag <- LockTag::Default) -> $handle[Result[SharedLock[M], ConcError]]; $fn:"lock"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]]; $fn:"try_lock"() -> bool; $fn:"unlock"() -> void; $fn:"owns_lock"() -> bool; }

$struct: OnceFlag {
    $field: $atomic[u32] done_state;           # 0 = fresh, 1 = running, 2 = done, 3 = panicked (retry allowed, C++ exceptional execution)
}
$fn:"call_once"[Fn](&mut OnceFlag flag, Fn func, *args) -> $handle[Result[$void, ConcError]];   # winner runs func inline on its own routine; losers park (ASYNC) until done; if func panics the flag returns to "fresh" and one loser retries
```

- **Locking order and hold-across-await**: holding a `Mutex` across `$await` is **permitted** (waiters park, the thread runs other routines) but is the main source of latency tail and deadlock; the debug profile records `held-across-await` and warns when the hold exceeds 10 ms (`W_LOCK_HELD_ACROSS_AWAIT`, lint id pending in the registry). `Guarded`/`RwGuarded` guards are `Send`, so they may cross `$await`; `std::sync` spin guards are `!Send`.
- **Unlock by non-owner** is a contract violation: `Mutex.unlock` of a mutex locked by another routine is checked in the debug profile (`$panic` via `ERR_CONC_NOT_OWNER`) and unspecified in `$release`; use `LockGuard` to make it unrepresentable.
- **Relock by owner** (non-recursive `Mutex`, same routine): debug profile detects it and fails the `lock` with `ERR_CONC_DEADLOCK_WOULD_OCCUR` instead of parking forever; `$release` parks (a true deadlock).
- **`SharedMutex` fairness**: writer-preferring (a waiting writer blocks new readers), reader starvation is bounded by the writer's critical section; `lock_shared` called recursively by the same reader while a writer waits **can deadlock** (as POSIX `pthread_rwlock`): documented, detected in debug.
- **Lock-order graph** (debug profile, `vetra test --lock-graph`): every acquisition records `held -> acquired` edges per routine; a cycle fails the acquiring `lock` with `ERR_CONC_DEADLOCK_WOULD_OCCUR` and prints both stacks (lockdep/`ThreadSanitizer` lock-order-inversion analogue).
- **`ScopedLock.acquire_all`** uses a try-and-backoff + canonical address ordering algorithm (C++ `std::lock`) so acquiring `[m1, m2]` and `[m2, m1]` concurrently can never deadlock; it accepts any mix of `Lockable` types.
- **Complexity/cost**: uncontended `Mutex.lock`+`unlock` is two atomic RMW (< 15 ns); contended `lock` parks in the `$tc` hash-bucketed waiter table (`O(1)`), wake-up cost one `futex_wake`/`ulock_wake` or a routine-queue push when the waiter is a routine on the same worker.

---

# 4. CONDITION VARIABLES, FULL ATOMICS & FUTURES

## 4.1 `<condition_variable>`

```vetra
$enum: CvStatus : uint8 {
    NoTimeout = 0,
    Timeout   = 1
}

$class: "ConditionVariable" {
    $field: $atomic[u32] seq;
    $fn:"new"() -> ConditionVariable;
    $fn:"notify_one"() -> void;                                                      # COMPUTE; no waiters: one relaxed load
    $fn:"notify_all"() -> void;
    $fn:"wait"(&mut UniqueLock[Mutex] lock, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];                   # ASYNC: atomically releases lock, parks, re-acquires on wake; may wake spuriously
    $fn:"wait_pred"[Pred](&mut UniqueLock[Mutex] lock, Pred p, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # loops until p() is true
    $fn:"wait_for"(&mut UniqueLock[Mutex] lock, Duration d) -> $handle[Result[CvStatus, ConcError]];
    $fn:"wait_until"(&mut UniqueLock[Mutex] lock, Instant t) -> $handle[Result[CvStatus, ConcError]];
}

# condition_variable_any: works with ANY BasicLockable (SharedLock, Guarded guards, custom locks) and with StopToken (C++20 interruptible wait)
$class: "ConditionVariableAny" {
    $fn:"new"() -> ConditionVariableAny;
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
    $fn:"wait"[L: BasicLockable](&mut L lock, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];
    $fn:"wait_pred"[L: BasicLockable, Pred](&mut L lock, Pred p, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];
    $fn:"wait_stop"[L: BasicLockable, Pred](&mut L lock, StopToken stop, Pred p) -> $handle[Result[bool, ConcError]];   # returns pred() at wake; false when stopped with pred still false
}
```

- **Spurious wakeups**: `ConditionVariable.wait` and `Atomic.wait` may wake spuriously; callers MUST re-check the predicate in a `while` loop or use `wait_pred`.
- **Lost wakeups** are impossible when the predicate is modified under the same mutex before `notify_*`; `notify_*` without holding the mutex is allowed (and often faster) but then the predicate must still be written under it.
- `Mutex` and `ConditionVariable` pair by *type*: `ConditionVariable` accepts only `UniqueLock[Mutex]` (no `RecursiveMutex`: its recursion count cannot be released atomically); everything else goes through `ConditionVariableAny`.
- `notify_all_at_thread_exit` (C++11) is provided as `notify_all_on_drop(UniqueLock[Mutex] lock)`: it returns a guard that unlocks and notifies when the calling routine/thread frame unwinds.

## 4.2 `<atomic>`: Generic `Atomic[T]`, `AtomicBool`, `AtomicFlag`, `AtomicRef[T]`, `AtomicStamped[T]`

`MemoryOrder` (`Relaxed`, `Consume`==`Acquire`, `Acquire`, `Release`, `AcqRel`, `SeqCst`) and the valid-combination table are defined in [`std-sync-library.md`](std-sync-library.md) Section 2.1; `Atomic[T]` here is the C++-shaped generic facade over the width-specific `AtomicU8..AtomicU64`/`AtomicPtr[T]` types of that document. All members except `wait` are `COMPUTE`.

```vetra
$struct: AtomicFlag {
    $field: $atomic[bool] flag;
    $fn:"test_and_set"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"clear"(MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"test"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"wait"(bool old, MemoryOrder ord <- MemoryOrder::SeqCst) -> $handle[$void];     # ASYNC (C++20 atomic_flag::wait)
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
}

$struct: AtomicBool {
    $field: $atomic[bool] val;
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"store"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"exchange"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"compare_exchange_strong"(&mut bool expected, bool desired, MemoryOrder success <- MemoryOrder::SeqCst, MemoryOrder failure <- MemoryOrder::SeqCst) -> bool;
    $fn:"compare_exchange_weak"(&mut bool expected, bool desired, MemoryOrder success <- MemoryOrder::SeqCst, MemoryOrder failure <- MemoryOrder::SeqCst) -> bool;
    $fn:"fetch_and"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"fetch_or"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"fetch_xor"(bool v, MemoryOrder ord <- MemoryOrder::SeqCst) -> bool;
    $fn:"wait"(bool old, MemoryOrder ord <- MemoryOrder::SeqCst) -> $handle[$void];
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
}

$class: "Atomic"[T] {                          # T: Pod, size 1/2/4/8 (16 with cmpxchg16b/LSE128); other sizes use the sharded lock table (is_lock_free() == false)
    $field: $atomic[T] raw;
    $const: bool IS_ALWAYS_LOCK_FREE;           # $comptime
    $fn:"new"(T v) -> Atomic[T];
    $fn:"is_lock_free"() -> bool;
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"store"(T desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"exchange"(T desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"compare_exchange_weak"(&mut T expected, T desired, MemoryOrder success <- MemoryOrder::SeqCst, MemoryOrder failure <- MemoryOrder::SeqCst) -> bool;
    $fn:"compare_exchange_strong"(&mut T expected, T desired, MemoryOrder success <- MemoryOrder::SeqCst, MemoryOrder failure <- MemoryOrder::SeqCst) -> bool;
    $fn:"fetch_add"(T delta, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;       # integers: wrapping; floats (C++20): CAS loop; pointers (Atomic[*mut U]): scaled by size_of[U]
    $fn:"fetch_sub"(T delta, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"fetch_and"(T mask, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;        # integers only
    $fn:"fetch_or"(T mask, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"fetch_xor"(T mask, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"fetch_nand"(T mask, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;       # Rust fetch_nand
    $fn:"fetch_min"(T v, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;           # C++26 / Rust fetch_min
    $fn:"fetch_max"(T v, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"fetch_update"[F](MemoryOrder set_order, MemoryOrder fetch_order, F f) -> Result[T, T];   # Rust: CAS loop applying f: T -> Option[T]
    $fn:"wait"(T old, MemoryOrder ord <- MemoryOrder::SeqCst) -> $handle[$void];  # ASYNC: returns when value != old is observed after a wake (spurious wakeups possible)
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
}

# std::atomic_ref (C++20): atomic operations on an EXISTING non-atomic object for the lifetime of the AtomicRef (no aliasing mix with plain access meanwhile)
$class: "AtomicRef"['r, T] {
    $fn:"new"(&'r mut T target) -> AtomicRef['r, T];                                       # target must be align_of[T]-aligned to the required atomic alignment (>= size): ERR_CONC_INVALID_ARGUMENT in debug
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"store"(T desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"fetch_add"(T delta, MemoryOrder ord <- MemoryOrder::SeqCst) -> T;
    $fn:"compare_exchange_strong"(&mut T expected, T desired, MemoryOrder success <- MemoryOrder::SeqCst, MemoryOrder failure <- MemoryOrder::SeqCst) -> bool;
}

# Java AtomicStampedReference / AtomicMarkableReference: ABA defence by pairing a pointer with a 16-bit stamp in one 128-bit (or 64-bit tagged) word
$class: "AtomicStamped"[T] {
    $fn:"new"(*mut T ptr, u16 stamp) -> AtomicStamped[T];
    $fn:"get"() -> (*mut T, u16);
    $fn:"compare_and_set"(*mut T expected_ptr, *mut T new_ptr, u16 expected_stamp, u16 new_stamp) -> bool;
}

$fn:"atomic_thread_fence"(MemoryOrder ord) -> void;                                    # alias of $std::sync memory_fence(ord)
$fn:"atomic_signal_fence"(MemoryOrder ord) -> void;                                    # compiler_fence: orders only against a signal/interrupt handler on the same thread
$fn:"atomic_notify_all_global"() -> void;                                              # wakes every waiter of every address in the $tier0 waiter table (diagnostic/shutdown)
```

- **Correct aliasing note**: `AtomicRef[T]` is **not** an alias of `Atomic[T]` (the earlier `$type: AtomicRef[T] <- Atomic[T];` was wrong): `Atomic[T]` owns its storage, `AtomicRef` borrows one; mixing plain and atomic accesses on the borrowed object while an `AtomicRef` exists is a data race (borrow-checked: the `&'r mut T` is held for `'r`).
- **Lock-free guarantee**: `Atomic[T].is_lock_free()` is `$comptime`-evaluable; 1/2/4/8-byte aligned primitives are lock-free on all 64-bit targets, and 16-byte `Atomic[u128]` uses `cmpxchg16b` (x86_64) / `ldxp+stxp` or LSE `caspal` (AArch64) or falls back to a sharded spinlock table when unsupported. ISA lowering of every operation per target: [`std-sync-library.md`](std-sync-library.md) Section 2.3.
- **`wait`/`notify`**: the waiter table is hashed on the **address** (`$tier0_cache` futex-word array); `notify_*` on an address with no waiters costs one relaxed load. Values `wait` compares are bit-compared (`NaN != NaN` pitfall avoided: floats compare by bit pattern).
- **`compare_exchange_weak`** may fail spuriously (LL/SC); use it in loops. Failure ordering must not be stronger than success ordering and never `Release`/`AcqRel` (compile error `InvalidMemoryOrder`, `E3000`-range).
- Java `LongAdder`/`DoubleAdder`/`LongAccumulator` -> `LongAdder` in `$std::sync` (striped, contention-free counters); `VarHandle` modes -> `MemoryOrder` (`plain`=Relaxed non-atomic access, `opaque`/`acquire`/`release`/`volatile` = Relaxed/Acquire/Release/SeqCst).

## 4.3 `<future>`: Asynchronous `Promise[T]`, `Future[T]`, `SharedFuture[T]`, `PackagedTask`, `async`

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
    $fn:"get"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, ConcError]];   # ASYNC; consumes the future (valid() becomes false); a panic in the task completes with Err(ERR_CONC_TASK_PANICKED)
    $fn:"valid"() -> bool;
    $fn:"is_ready"() -> bool;                                                          # COMPUTE: true when get() would not park
    $fn:"wait"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC, does not consume
    $fn:"wait_for"(Duration d) -> $handle[FutureStatus];
    $fn:"wait_until"(Instant t) -> $handle[FutureStatus];
    $fn:"share"() -> SharedFuture[T];
    $fn:"into_handle"() -> $handle[Result[T, ConcError]];                               # bridge to the language-level $handle
    $fn:"from_handle"($handle[Result[T, ConcError]] h) -> Future[T];
    $fn:"then"[U, F](F f, Launch policy <- Launch::Routine) -> Future[U];             # continuation (C++ TS future::then, Java thenApply); F: T -> U runs after completion; errors propagate untouched
    $fn:"and_then"[U, F](F f, Launch policy <- Launch::Routine) -> Future[U];         # F: T -> Future[U] (Java thenCompose)
    $fn:"recover"[F](F f) -> Future[T];                                               # F: ConcError -> Result[T, ConcError] (Java exceptionally)
    $fn:"ready"(T v) -> Future[T];                                                          # make_ready_future
    $fn:"failed"(ConcError e) -> Future[T];                                                 # exceptional ready future
}

$class: "SharedFuture"[T] {
    $field: *void shared_state;
    $fn:"get"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[&T, ConcError]];      # many readers; the reference lives as long as any SharedFuture
    $fn:"valid"() -> bool;
    $fn:"wait"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]];
    $fn:"wait_for"(Duration d) -> $handle[FutureStatus];
    $fn:"clone"() -> SharedFuture[T];
}

$class: "Promise"[T] {
    $field: *void shared_state;
    $fn:"new"() -> Promise[T];
    $fn:"get_future"() -> Result[Future[T], ConcError];                            # ERR_CONC_FUTURE_ALREADY_RETRIEVED on the second call
    $fn:"set_value"(T val) -> Result[$void, ConcError];                          # COMPUTE; ERR_CONC_PROMISE_ALREADY_SATISFIED on a second set; wakes the consumer
    $fn:"set_exception"(ExceptionPtr err) -> Result[$void, ConcError];
    $fn:"set_value_at_thread_exit"(T val) -> Result[$void, ConcError];           # visible when the setting thread/routine's frame unwinds
    $fn:"from_handle"($handle[Result[T, ConcError]] h) -> Future[T];                        # adopt a language-level handle as a ready-when-complete Future
}

$class: "PackagedTask"[R] {
    $fn:"new"[Fn](Fn task) -> PackagedTask[R];
    $fn:"get_future"() -> Result[Future[R], ConcError];
    $fn:"invoke"(*args) -> void;                                                 # COMPUTE: runs the task on the CALLER, stores the result/panic in the shared state
    $fn:"make_ready_at_thread_exit"(*args) -> void;
    $fn:"reset"() -> Result[$void, ConcError];                                     # re-arm with a fresh shared state
    $fn:"valid"() -> bool;
}

$fn:"async"[Fn, R](Launch policy, Fn func, *args) -> Future[R];                              # COMPUTE: spawns per policy; Deferred runs `func` lazily on the first get()/wait() of the awaiting routine
$fn:"when_all"[T](&$list[Future[T]] fs) -> Future[$list[T]];                                  # completes when all complete; first error wins after all finished
$fn:"when_any"[T](&$list[Future[T]] fs) -> Future[(u64, T)];                                  # index + value of the first to complete (C++ TS when_any, Java anyOf)
```

- **Single-shot vs shared**: `Future.get()` consumes the future and invalidates `valid()`; use `future.share()` to obtain a `SharedFuture[T]` for multiple readers. Dropping an unfulfilled `Promise` completes the `Future` with `Err(ERR_CONC_BROKEN_PROMISE)`.
- **Launch policies**: `Async` -> a pool thread (`$worker_pool`, never an unbounded `std::thread` per call); `Routine` -> a `~$routine` on the current worker group (cheapest; recommended); `Deferred` -> lazy, executes inline on first `get`/`wait`; `wait_for` on a deferred future returns `FutureStatus::Deferred` without running it (C++ semantics). The destructor-blocking behaviour of `std::async` futures (a famous C++ footgun) does **not** exist: dropping a `Future` neither blocks nor cancels (the task detaches); use `JThread`/`ThreadScope` or `StopToken` for structured cancellation.
- **Exceptions**: `ExceptionPtr` and `rethrow_exception` are the error-library types ([`std-errors-library.md`](std-errors-library.md)); a `$panic` inside the task is captured as `PanicPayload` and reported as `ERR_CONC_TASK_PANICKED`.
- **Memory model**: `set_value` *synchronizes-with* the return of `get`/`wait` observing it (release/acquire on the shared-state state word).
- **Cost**: one shared-state allocation per promise (48 B header + `T`); `async` with `Routine` policy: one routine frame; `Future::ready` allocates nothing when `T` fits in a register pair (inline state).

---

# 5. C++20 COORDINATION PRIMITIVES (`<semaphore>`, `<latch>`, `<barrier>`)

```vetra
# 1. Counting & Binary Semaphores (<semaphore>)
$class: "CoordSemaphore"[LeastMaxValue: i64 <- 65535] {
    $field: $atomic[i64] counter;
    $fn:"new"(i64 desired) -> Result[CoordSemaphore[LeastMaxValue], ConcError];         # ERR_CONC_SEMAPHORE_COUNT_INVALID for desired < 0 or > LeastMaxValue
    $fn:"release"(i64 update <- 1) -> Result[$void, ConcError];                      # COMPUTE; wakes `update` waiters FIFO; over LeastMaxValue -> ERR_CONC_SEMAPHORE_COUNT_INVALID
    $fn:"acquire"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC
    $fn:"try_acquire"() -> bool;
    $fn:"try_acquire_for"(Duration d) -> $handle[bool];
    $fn:"try_acquire_until"(Instant t) -> $handle[bool];
    $fn:"max"() -> i64 { $ret LeastMaxValue; }
}

$type: BinarySemaphore <- CoordSemaphore[1];
# Naming (audit AU1): the C++20 `std::counting_semaphore` mapping is `CoordSemaphore`; the name `CountingSemaphore` is owned by `$std::sync` (permit-weighted, runtime max; see std-sync-library.md section 8.1).

# 2. Single-Use Countdown Latch (<latch>)
$class: "SyncLatch" {
    $field: $atomic[i64] counter;
    $fn:"new"(i64 expected) -> Result[SyncLatch, ConcError];                                 # ERR_CONC_LATCH_COUNT_NEGATIVE for expected < 0
    $fn:"count_down"(i64 n <- 1) -> Result[$void, ConcError];                          # COMPUTE; underflow -> ERR_CONC_LATCH_COUNT_NEGATIVE
    $fn:"try_wait"() -> bool;
    $fn:"wait"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC
    $fn:"arrive_and_wait"(i64 n <- 1) -> $handle[Result[$void, ConcError]];
}

# 3. Reusable Phase Barrier (<barrier>)
$class: "SyncBarrier"[CompletionFn <- DefaultNoopCompletion] {
    $field: $atomic[i64] expected_cnt;
    $field: $atomic[u64] phase_epoch;
    $field: CompletionFn on_complete;

    $fn:"new"(i64 expected, CompletionFn cb <- CompletionFn::default()) -> Result[SyncBarrier[CompletionFn], ConcError];
    $fn:"arrive"(i64 n <- 1) -> Result[u64, ConcError];                                # COMPUTE: returns arrival token; more arrivals than expected_cnt -> ERR_CONC_BARRIER_ARRIVE_OVERFLOW
    $fn:"wait"(u64 arrival_token, Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, ConcError]];   # ASYNC
    $fn:"arrive_and_wait"() -> $handle[Result[$void, ConcError]];
    $fn:"arrive_and_drop"() -> Result[$void, ConcError];                                 # COMPUTE
}
```

The completion function runs exactly once per phase on the last arriver *before* any waiter is released (C++20 `barrier` semantics; `noexcept` is not required: a panicking completion breaks the barrier and completes every waiter with `ERR_CONC_TASK_PANICKED`). `SyncLatch`/`SyncBarrier`/`CoordSemaphore` delegate to `CountDownLatch`/`TrafficControllerBarrier`/`$std::sync::CoordSemaphore` ([`std-sync-library.md`](std-sync-library.md) Section 8.1); `Phaser`/`Exchanger`/`RoutineWaitGroup` (Java/Go) live there.

## 5.1 Deep-learning collectives and async dataloader workers

```vetra
# Deep Learning Collective All-Reduce & Async DataLoader Prefetch Workers (backing $std::dl::distributed & DataLoader over $pshard/$preg/$pbuf)
$enum: CollectiveBackendKind : uint8 { NCCL = 0, GLOO = 1, MPI = 2, UCC = 3 }
$enum: ReduceOp : uint8 { SUM = 0, AVG = 1, PRODUCT = 2, MIN = 3, MAX = 4 }

$class: "CollectiveCommBackend" {
    $field: CollectiveBackendKind backend;
    $field: i32 world_size;
    $field: i32 rank;

    $fn:"init_process_group"(CollectiveBackendKind backend <- CollectiveBackendKind::NCCL, i32 rank <- 0, i32 world_size <- 1) -> $handle[Result[CollectiveCommBackend, ConcError]];   # ASYNC rendezvous
    $fn:"all_reduce_preg"($mut $preg[float32] grad_bucket, ReduceOp op <- ReduceOp::SUM) -> $handle[Result[$void, ConcError]];
    $fn:"all_reduce_pshard"($mut $pshard[float32] sharded_tensor, ReduceOp op <- ReduceOp::SUM) -> $handle[Result[$void, ConcError]];
    $fn:"broadcast_pbuf"($mut $pbuf[float32] buf, i32 src_rank <- 0) -> $handle[Result[$void, ConcError]];
    $fn:"all_gather_pshard"($mut $plist[$preg[float32]] out_list, &$pshard[float32] shard) -> $handle[Result[$void, ConcError]];
    $fn:"reduce_scatter_pshard"($mut $pshard[float32] out_shard, &$plist[$preg[float32]] in_list, ReduceOp op <- ReduceOp::SUM) -> $handle[Result[$void, ConcError]];
    $fn:"barrier"() -> $handle[Result[$void, ConcError]];
    $fn:"destroy_process_group"() -> $handle[Result[$void, ConcError]];
}

$class: "AsyncPrefetchWorkerPool"[T] {
    $field: u32 num_workers;
    $field: u32 prefetch_factor;
    $field: bool pin_memory;

    $fn:"new"(u32 num_workers <- 4u, u32 prefetch_factor <- 2u, bool pin_memory <- true) -> AsyncPrefetchWorkerPool[T];
    $fn:"submit_batch_task"(Fn[T(u64)] producer, u64 batch_idx) -> Future[T];
    $fn:"shutdown"() -> $handle[Result[$void, ConcError]];
}
```

- All collectives are `ASYNC` (stream-ordered on the device; the handle completes when the collective finished on this rank). PyTorch's `async_op=False` = `await` the handle; `async_op=True` = keep the handle and `await` later (the former `bool async_op` / `Option[Future[void]]` parameters are removed; the migration table in Section 12.5 shows the mapping).
- A failed or timed-out peer completes every outstanding collective on every rank with `Err(ERR_CONC_COLLECTIVE_FAILED)`; the group is then unusable until re-created (NCCL abort semantics). `all_reduce` with `ReduceOp::AVG` on integer buffers is rejected (`ERR_CONC_INVALID_ARGUMENT`).
- `AsyncPrefetchWorkerPool.shutdown` drains queued batches and joins workers; `pin_memory` allocates batches page-locked (`$std::mem::dma`) so the copy to `$tier1_vram` can overlap compute.

---

# 6. EXECUTORS AND THREAD POOLS (`$std::concurrency::exec`)

Java's `Executor`/`ExecutorService`/`ScheduledExecutorService` and Python's `concurrent.futures` have no C++ `<thread>` equivalent; they are the idiomatic way to run many short tasks without a thread per task and are provided on top of `$worker_pool`/`$std::routines`.

```vetra
$struct: ExecutorOptions {
    $field: u32 threads;               # 0 = available_parallelism()
    $field: u64 queue_capacity;        # 0 = unbounded; bounded queues reject with ERR_CONC_EXECUTOR_REJECTED (AbortPolicy) unless `caller_runs`
    $field: bool caller_runs;          # saturated -> run the task on the submitting routine (back-pressure, Java CallerRunsPolicy)
    $field: bool work_stealing;        # per-worker Chase-Lev deques (std::sync::StealDeque) vs one shared MPMC queue
    $field: Option[string] name_prefix;
    $field: Option[ThreadPriority] priority;
}

$trait: Executor {
    $fn:"submit"[F, R](F task) -> Result[Future[R], ConcError];                      # COMPUTE enqueue; ERR_CONC_EXECUTOR_SHUTDOWN after shutdown, ERR_CONC_EXECUTOR_REJECTED when saturated
    $fn:"execute"[F](F task) -> Result[$void, ConcError];                            # fire-and-forget (Java Executor.execute)
}

$class: "ThreadPool" {
    $fn:"new"(ExecutorOptions o <- ExecutorOptions::default()) -> Result[ThreadPool, ConcError];
    $fn:"submit"[F, R](F task) -> Result[Future[R], ConcError];
    $fn:"execute"[F](F task) -> Result[$void, ConcError];
    $fn:"map"[T, U, F](&[T] items, F f) -> $handle[Result[$list[U], ConcError]];     # concurrent.futures Executor.map: ordered results; first error wins after all finished
    $fn:"parallel_for"[F](u64 begin, u64 end, u64 grain, F body) -> $handle[Result[$void, ConcError]];   # ForkJoin-style range split; grain 0 = auto
    $fn:"shutdown"(bool graceful <- true, Option[Deadline] deadline <- Option::None) -> $handle[Result[u64, ConcError]];   # ASYNC; graceful drains the queue, otherwise queued tasks complete with ERR_CONC_CANCELLED; returns the number of tasks that did not run
    $fn:"active_count"() -> u32;
    $fn:"queued_count"() -> u64;
}

$class: "ScheduledExecutor" {
    $fn:"new"(ExecutorOptions o <- ExecutorOptions::default()) -> Result[ScheduledExecutor, ConcError];
    $fn:"schedule"[F, R](Duration delay, F task) -> Result[Future[R], ConcError];
    $fn:"schedule_at_fixed_rate"[F](Duration initial, Duration period, F task) -> Result[ScheduledHandle, ConcError];       # fixed start times (catch-up bursts bounded to 1)
    $fn:"schedule_with_fixed_delay"[F](Duration initial, Duration delay, F task) -> Result[ScheduledHandle, ConcError];     # delay measured from the end of the previous run
    $fn:"shutdown"() -> $handle[Result[u64, ConcError]];
}
$class: "ScheduledHandle" { $fn:"cancel"() -> bool; $fn:"is_cancelled"() -> bool; }
```

- A pool drop without `shutdown` performs a non-graceful shutdown on the `$tc` reaper (cannot park in `$drop`). Tasks are `Send + 'static` closures; borrowed-capture parallelism uses `thread_scope`.
- `Executor.execute` task panics are isolated: the worker survives, the panic goes to the panic hook and `$tc.dead_letter_ch`; `submit` surfaces the panic through the `Future`.
- Not provided: Java `ForkJoinPool` common-pool singleton and `CompletableFuture.supplyAsync` implicit pool (use an explicit `ThreadPool`/`Launch::Routine`), Python `ProcessPoolExecutor` (process library), `multiprocessing.pool.ThreadPool` (same as `ThreadPool`).

## 6.1 Thread-Pool and Task-Queue Design Facts (verified by a native reference pool)

The pool of this section follows the classic design: a fixed set of workers, one bounded circular queue of `(function, argument)` records allocated once, one lock, a *not-empty* condition for workers and a *not-full* condition for producers. The design below was checked by building the reference C pool (mutex plus two condition variables, 1024 slots, 4 workers) on the reference host (Intel Xeon Gold 6230R VM, 6 vCPUs) and measuring it; the conclusions are rules for `ThreadPool`, `$worker_pool` and `parallel_for`.

| Rule | Statement | Evidence / reason |
| :--- | :--- | :--- |
| Predicate loops | every wait re-checks its predicate in a `while` loop (`count == 0 && !shutdown` for workers, `count == capacity && !shutdown` for producers); a wake means "look again", never "the condition holds" | spurious wakeups are allowed by every platform primitive (futex, `WaitOnAddress`, `__ulock_wait`; `std-sync-library.md` 8.4) |
| Bounded queue, allocated once | the ring holds the records by value; no allocation per submit; `queue_capacity` is rounded up to a power of two so the index wrap is a mask, not a `%` | the `%` of the textbook version costs a `div` per operation under the lock |
| Run outside the lock | a worker dequeues under the lock and runs the task after releasing it | otherwise the pool serialises (the 10 us task row below would not scale) |
| Back-pressure is a policy, not an accident | a full queue either **rejects** (`ERR_CONC_EXECUTOR_REJECTED`, the default `AbortPolicy`), **runs the task on the caller** (`caller_runs`), or **blocks the producer** until space appears (the reference design); `ExecutorOptions` defines only the first two (`PENDING CONVENTION R5-MEM-04`: a `block` policy needs an ASYNC `submit`, because a COMPUTE call must not park) | an unbounded queue only moves the overload into memory |
| Shutdown protocol | (1) set `shutdown` **under the lock**; (2) wake *all* workers and *all* blocked producers (`broadcast`, never `signal`); (3) workers keep draining while `count > 0` and exit only when `shutdown && count == 0` (graceful), or drop the queue (immediate: queued tasks complete with `ERR_CONC_CANCELLED`, `shutdown` returns the number that did not run); (4) producers woken by shutdown return `ERR_CONC_EXECUTOR_SHUTDOWN` and must free their own argument; (5) join every worker; (6) only then free the queue and the lock | step (6) must not run while any thread is still inside `submit`: a producer that has been woken but has not yet re-acquired the lock touches freed memory (the reference C version has this use-after-free unless all producers are joined first); `ThreadPool` avoids it by reference-counting the pool state in every `submit` call and in the `shutdown` handle |
| Failure of creation | thread creation failure after `k` of `n` workers is an error: the pool shuts the `k` workers down (steps 1 to 6) and returns `ConcError`, never a half pool; allocation of the queue is checked | the reference C version ignores both |
| Argument ownership | a task that was not accepted (`false`, rejected, shutdown) still belongs to the submitter; `submit` returns the closure in the error value so it is dropped exactly once | `Send + 'static` closures; the leak of the textbook `free(arg)`-in-task design on a failed submit disappears |
| Panics | a task panic is isolated (the worker survives, section 6 above) | unchanged |

**Measured cost of the single-lock design** (4 workers, the task is a tight integer loop; 0.73 iterations per nanosecond calibrated at start; `serial` is the same tasks run inline on one thread):

| Task cost | Tasks | Serial per task | Pool per task | Speedup with 4 workers |
| :--- | -: | -: | -: | -: |
| 0 ns | 500,000 | 9.4 ns | 795 ns | 0.01 |
| 100 ns | 500,000 | 67 ns | 579 ns | 0.12 |
| 1 us | 500,000 | 968 ns | 953 ns | 1.02 |
| 10 us | 100,000 | 9.9 us | 3.6 us | 2.76 |
| 100 us | 20,000 | 101 us | 26.5 us | 3.82 (95 percent efficiency) |

So the dispatch overhead is about 0.6 to 0.8 us per task (about 1.3 million tasks per second through one lock and two condition variables), the break-even task is about 1 us, and a task must be about **10 us or more** to reach 70 percent efficiency with 4 workers. Rules that follow: (1) batch small tasks into chunks of at least about 10 us of work (`parallel_for` does this with its `grain`); (2) when the producer rate exceeds about 1 million tasks per second, replace the shared queue with per-worker queues and stealing (`work_stealing <- true`, the Chase-Lev deques of `std-sync-library.md` 3.4) or a sharded MPMC ring; (3) never run more runnable OS threads than hardware threads across all pools (intra-op plus inter-op pools are two pools: size them so their sum does not oversubscribe; `$tc` enforces it).

**Grain size for `parallel_for` (measured).** A 32-bit fused multiply-add plus ReLU over `n` elements, serial AVX2 kernel versus an OpenMP-style fork-join over 6 threads with static chunks rounded to 64 bytes: an empty parallel region costs about 26 to 30 us on this host; the parallel version breaks even at about 32,768 to 65,536 elements (serial 8 to 26 us), reaches 3.5 to 5.7 times at 131,072 to 262,144 elements (serial 77 to 250 us), and **loses its benefit again beyond the cache**: from about one million elements (4 MB per array, outside L2) the speedup is only 1.0 to 1.7 times because the loop is memory-bandwidth bound, so adding threads does not help. The auto grain of `parallel_for(grain = 0)` is therefore `max(min_grain, ceil(n / (8 * workers)))` where `min_grain` is the number of elements that cost about 20 us serial, calibrated at startup by timing the body (default for a one-FMA 4-byte element: 32,768, the value PyTorch uses as `at::internal::GRAIN_SIZE`, which counts **elements**, not bytes, whatever informal texts say), and the chunk count never exceeds `8 * workers` (enough for balance, few enough to keep the dispatch cost under 10 percent). Chunk boundaries are rounded to the cache-line size so two workers never write the same line (false sharing, `std-mem-library.md` 3.1.1). The calibration constant is `PENDING CONVENTION R5-MEM-05` (no `$tc` constant names it).

---

# 7. FORMAL STATE MACHINES ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

## 7.1 Mutex contention & futex wake-up (`concurrent_mutex_futex_fsm`)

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
    $transition: ($from <- &$state_mtx_locked_no_w, $to <- &$state_mtx_unlocked, $guard <- (owner_unlocked == true && no_waiters == true)) {
        $current_state <- &$state_mtx_unlocked;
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
    $transition: ($from <- &$state_mtx_waking, $to <- &$state_mtx_locked_no_w, $guard <- (waiter_won_handoff == true && waiters_remaining == false)) {
        $current_state <- &$state_mtx_locked_no_w;
    }
    $transition: ($from <- &$state_mtx_waking, $to <- &$state_mtx_contended, $guard <- (waiter_won_handoff == true && waiters_remaining == true)) {
        $current_state <- &$state_mtx_contended;
    }
    $transition: ($from <- &$state_mtx_unlocked, $to <- &$state_mtx_shared_read, $guard <- (lock_shared_acquired == true)) {
        $current_state <- &$state_mtx_shared_read;
    }
    $transition: ($from <- &$state_mtx_shared_read, $to <- &$state_mtx_unlocked, $guard <- (last_reader_released == true)) {
        $current_state <- &$state_mtx_unlocked;
    }
    $transition: ($from <- &$state_mtx_contended, $to <- &$state_mtx_timed_out, $guard <- (try_lock_for_expired == true)) {
        $current_state <- &$state_mtx_timed_out;
    }
    $transition: ($from <- &$state_mtx_timed_out, $to <- &$state_mtx_contended, $guard <- (waiter_removed_still_contended == true)) {
        $current_state <- &$state_mtx_contended;
    }
}
```

## 7.2 Future shared-state lifecycle (`future_shared_state_fsm`)

```vetra
$struct: $state_fut_empty      { $id: 0; $name: "FUT_EMPTY_WAITING"; $waiters: uint32; }
$struct: $state_fut_deferred   { $id: 1; $name: "FUT_DEFERRED_LAZY"; }
$struct: $state_fut_ready      { $id: 2; $name: "FUT_READY_VALUE"; }
$struct: $state_fut_failed     { $id: 3; $name: "FUT_READY_ERROR"; }
$struct: $state_fut_broken     { $id: 4; $name: "FUT_BROKEN_PROMISE"; }
$struct: $state_fut_consumed   { $id: 5; $name: "FUT_CONSUMED"; }

$stmac: ($name <- "future_shared_state_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fut_empty;

    $transition: ($from <- &$state_fut_empty, $to <- &$state_fut_ready, $guard <- (set_value_called == true)) {
        $current_state <- &$state_fut_ready;
    }
    $transition: ($from <- &$state_fut_empty, $to <- &$state_fut_failed, $guard <- (set_exception_or_task_panicked == true)) {
        $current_state <- &$state_fut_failed;
    }
    $transition: ($from <- &$state_fut_empty, $to <- &$state_fut_broken, $guard <- (promise_dropped_unsatisfied == true)) {
        $current_state <- &$state_fut_broken;
    }
    $transition: ($from <- &$state_fut_deferred, $to <- &$state_fut_ready, $guard <- (first_get_ran_task_ok == true)) {
        $current_state <- &$state_fut_ready;
    }
    $transition: ($from <- &$state_fut_ready, $to <- &$state_fut_consumed, $guard <- (get_called_on_unique_future == true)) {
        $current_state <- &$state_fut_consumed;
    }
    $transition: ($from <- &$state_fut_failed, $to <- &$state_fut_consumed, $guard <- (get_called_on_unique_future == true)) {
        $current_state <- &$state_fut_consumed;
    }
}
```

---

# 8. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:  { ConcError, LockTag, CvStatus, Launch, FutureStatus, CollectiveBackendKind, ReduceOp, ThreadPriority },
    $struct: { ThreadId, CpuSet, ThreadBuilder, MutexOptions, ExecutorOptions, OnceFlag, AtomicFlag, AtomicBool, $state_mtx_unlocked, $state_mtx_locked_no_w, $state_mtx_contended, $state_mtx_waking, $state_mtx_shared_read, $state_mtx_timed_out, $state_fut_empty, $state_fut_deferred, $state_fut_ready, $state_fut_failed, $state_fut_broken, $state_fut_consumed },
    $trait: { BasicLockable, Lockable, Executor },
    $obj:   { StopToken, StopSource, StopCallback, Thread, JThread, ThreadScope, ScopedJoinHandle, Mutex, RecursiveMutex, TimedMutex, RecursiveTimedMutex, SharedMutex, SharedTimedMutex, Guarded, RwGuarded, LockGuard, ScopedLock, UniqueLock, SharedLock, ConditionVariable, ConditionVariableAny, Atomic, AtomicRef, AtomicStamped, Future, SharedFuture, Promise, PackagedTask, CoordSemaphore, BinarySemaphore, SyncLatch, SyncBarrier, CollectiveCommBackend, AsyncPrefetchWorkerPool, ThreadPool, ScheduledExecutor, ScheduledHandle },
    $fn:    { this_thread_get_id, this_thread_yield, this_thread_sleep_for, this_thread_sleep_until, this_thread_name, this_thread_set_name, thread_scope, call_once, atomic_thread_fence, atomic_signal_fence, atomic_notify_all_global, async, when_all, when_any },
    $stmac: { concurrent_mutex_futex_fsm, future_shared_state_fsm }
}
```

---

# 9. WORKED EXAMPLES

## 9.1 JThread & cooperative StopToken

```vetra
at $env:$path::$default <- "std.concurrency" get { "JThread", "StopToken", "SyncLatch", "this_thread_sleep_for", "ConcError" }

$async $fn:"spawn_cooperative_workers"() -> Result[$void, ConcError] {
    $var: SyncLatch ready_latch <- SyncLatch.new(1)?;
    $var: JThread worker <- JThread.spawn($fn(StopToken tok) -> void {
        ready_latch.count_down(1);
        while (!tok.stop_requested()) {
            # a real worker drains its queue here; the sleep is the cooperative cancellation point
            this_thread_sleep_for(Duration::from_millis(5)).await;
        }
    })?;
    await ready_latch.wait(None, None)?;
    worker.request_stop();
    await worker.join(None)?;
    $ret Ok(());
}
```

## 9.2 Deadlock-free transfer with `ScopedLock`, and a data-owning `Guarded`

```vetra
at $env:$path::$default <- "std.concurrency" get { "Mutex", "ScopedLock", "Guarded", "ConcError" }

$async $fn:"transfer_with_scoped_lock"(&mut Mutex from_mtx, &mut Mutex to_mtx, &mut i64 a, &mut i64 b, i64 amt) -> Result[$void, ConcError] {
    $var: ScopedLock guard <- await ScopedLock.acquire_all(from_mtx, to_mtx)?;     # canonical address order: transfer(a,b) and transfer(b,a) cannot deadlock
    a <- a - amt;
    b <- b + amt;
    $ret Ok(());                                                                    # guard unlocks both in $drop
}

$struct: Account { $field: i64 balance; $field: u64 version; }

$async $fn:"deposit"(&Guarded[Account] acct, i64 amt) -> Result[u64, ConcError] {
    $var: GuardedRef[Account] g <- await acct.lock(None, None)?;                    # the only way to reach `Account`
    g.balance <- g.balance + amt;
    g.version <- g.version + 1u;
    $ret Ok(g.version);
}
```

## 9.3 Producer/consumer with `ConditionVariable` and a predicate

```vetra
at $env:$path::$default <- "std.concurrency" get { "Mutex", "UniqueLock", "ConditionVariable", "ConcError", "Deadline" }

$struct: BoundedQueue { $field: Mutex m; $field: ConditionVariable not_empty; $field: ConditionVariable not_full; $field: $list[u64] items; $field: u64 cap; }

$async $fn:"push"(&mut BoundedQueue q, u64 v) -> Result[$void, ConcError] {
    $var: UniqueLock[Mutex] lk <- await UniqueLock.new(&mut q.m, LockTag::Default)?;
    await q.not_full.wait_pred(&mut lk, ($fn() -> bool { $ret q.items.len() < q.cap; }), Some(Deadline::after(Duration::from_secs(1))), None)?;
    q.items.push(v);
    q.not_empty.notify_one();                                                       # predicate written under the lock before the notify
    $ret Ok(());
}

$async $fn:"pop"(&mut BoundedQueue q) -> Result[u64, ConcError] {
    $var: UniqueLock[Mutex] lk <- await UniqueLock.new(&mut q.m, LockTag::Default)?;
    await q.not_empty.wait_pred(&mut lk, ($fn() -> bool { $ret q.items.len() > 0u; }), None, None)?;
    $var: u64 v <- q.items.remove(0u);
    q.not_full.notify_one();
    $ret Ok(v);
}
```

## 9.4 Fan-out with `async`, `when_all` and a scoped thread borrowing a local

```vetra
at $env:$path::$default <- "std.concurrency" get { "async", "Launch", "when_all", "thread_scope", "Future", "ConcError" }

$async $fn:"parallel_sum"(&[u64] data) -> Result[u64, ConcError] {
    $var: $list[Future[u64]] parts <- $list.new();
    for (chunk in data.chunks(4096u)) {
        parts.push(async(Launch::Routine, $fn() -> u64 { $ret chunk.iter().sum(); }));
    }
    $var: $list[u64] sums <- await when_all(&parts).get(None, None)?;
    $ret Ok(sums.iter().sum());
}

$async $fn:"borrowing_scope"(&mut $list[u64] v) -> Result[$void, ConcError] {
    # scoped threads may borrow `v`; the scope cannot exit before both halves finished
    $ret await thread_scope($fn(&ThreadScope s) -> $void {
        $var: (&mut [u64], &mut [u64]) halves <- v.split_at_mut(v.len() / 2u);
        $var: ScopedJoinHandle[$void] a <- s.spawn($fn() -> $void { for (x in halves.0) { x <- x * 2u; } });
        $var: ScopedJoinHandle[$void] b <- s.spawn($fn() -> $void { for (x in halves.1) { x <- x + 1u; } });
    });
}
```

---

# 10. MEMORY MODEL SUMMARY AND DEADLOCK-AVOIDANCE CONTRACTS

## 10.1 `MemoryOrder` & atomic guarantees

`MemoryOrder` is defined by [`std-sync-library.md`](std-sync-library.md) Section 2.1 with these meanings (summary, `Consume` is an alias of `Acquire`):

| Order | Guarantee |
| :--- | :--- |
| `Relaxed` | Atomicity only; no cross-thread happens-before ordering |
| `Acquire` | Prevents subsequent reads/writes from reordering before this load |
| `Release` | Prevents prior reads/writes from reordering after this store |
| `AcqRel` | Combined Acquire + Release for read-modify-write ops |
| `SeqCst` | Total sequential consistency across all `SeqCst` operations |

- **Happens-before edges created by this library**: `unlock` -> next `lock` of the same mutex (release/acquire on the futex word); `notify` -> the wake-up return of a `wait` on the same predicate+mutex; `Promise::set_value` -> `Future::get` return; `StopSource::request_stop` -> any `stop_requested() == true` and the start of every `StopCallback`; `SyncLatch::count_down` reaching 0 -> every `wait` return; `SyncBarrier` completion function -> every release of that phase; `Thread::spawn` call -> start of the entry function; end of the entry function -> `join` return; `call_once` winner's completion -> every loser's return.
- **Data-race rule**: unsynchronised concurrent access (at least one write) to a non-atomic location is a data race: the borrow checker rejects it statically for safe code (`Send`/`Sync` + `&`/`&mut`); in `$unsafe` it is undefined behaviour exactly as in C++/Rust.
- **Lock-free vs wait-free** claims in this library are per operation and listed with each API; `Atomic[T]` ops on 16-byte `T` without hardware support are *blocking* (sharded spin table) and must not be used from an ISR (`is_lock_free()` is the check).

## 10.2 Edge Cases & Deadlock-Avoidance Contracts

- **`Thread` vs `JThread` drop behavior**: see Section 2.
- **Spurious wakeups**: `ConditionVariable.wait` and `Atomic.wait` may wake spuriously; callers MUST re-check the predicate in a `while` loop or use `wait_pred`.
- **`ScopedLock` deadlock freedom**: `ScopedLock.acquire_all(...)` uses a try-and-backoff + canonical address ordering algorithm (C++ `std::lock`) so acquiring `[m1, m2]` and `[m2, m1]` concurrently can never deadlock.
- **`Promise` / `Future` single-shot vs shared**: calling `Future.get()` transfers ownership and invalidates `valid()`; use `future.share()` to obtain a `SharedFuture[T]` for multiple readers. Dropping an unfulfilled `Promise` completes the `Future` with `ERR_CONC_BROKEN_PROMISE`.
- **`SyncBarrier` phase drop**: `arrive_and_drop()` decrements both the current phase counter and the expected count for all future phases; calling `wait()` after `arrive_and_drop()` is invalid (`ERR_CONC_BARRIER_ARRIVE_OVERFLOW`).
- **Fork safety**: a child created by `fork()` (via the process library) inherits only the forking thread; all library mutexes are re-initialised in the child by the `fork` handler (`pthread_atfork` analogue); using a pre-fork `Guarded` whose lock was held by another thread in the child is `ERR_CONC_POISONED`.
- **Signal/ISR safety**: only `COMPUTE` operations marked lock-free (atomics, `try_lock` on spin locks from `$std::sync`, `Promise::set_value` into a pre-allocated state, `notify_*`) may be called from a top-half ISR; `Mutex.lock` is never ISR-safe.
- **Priority inversion**: use `MutexOptions.priority_inherit` for locks shared between `$p0` `$nano_routine`s and lower classes.

---

# 11. PLATFORM NOTES

- **Platform primitives**: Linux uses `futex(FUTEX_WAIT_BITSET / FUTEX_WAKE)` (+ `FUTEX_LOCK_PI` for `priority_inherit`) + `clone3`/`pthread`; Windows uses `WaitOnAddress` + `SRWLOCK` (+ `InitializeConditionVariable`); macOS uses `os_unfair_lock` / `__ulock_wait` (`UL_COMPARE_AND_WAIT`); FreeBSD `_umtx_op`. When executing inside an M:N `$routine`, blocking calls yield cooperatively to the `$tc` scheduler instead of blocking the OS carrier thread.
- **Memory ownership**: `Thread.spawn` moves captured arguments into the new thread's stack frame; all captures must satisfy `Send`.
- **x86-64 vs AArch64**: x86-64 `lock`-prefixed RMWs are sequentially consistent already (`Acquire`/`Release` orders cost nothing extra); AArch64 uses `ldaxr`/`stlxr` loops or LSE `casal`/`ldadd*` (v8.1) — `Relaxed` orders use the non-`a`/`l` forms. `ConditionVariable`'s `seq` word is a 32-bit futex so 64-bit futexes (`FUTEX2`) are not required.
- **Thread naming/affinity/priority**: Linux `pthread_setname_np`, `sched_setaffinity`, `sched_setscheduler`; Windows `SetThreadDescription`, `SetThreadAffinityMask`/`SetThreadGroupAffinity` (processor groups > 64 CPUs handled in `CpuSet`), `SetThreadPriority`; macOS has no hard affinity (`THREAD_AFFINITY_POLICY` is a hint) and QoS classes map `ThreadPriority`.
- **Containers**: `available_parallelism()` honours cgroup v2 `cpu.max` and cpuset; `hardware_concurrency()` does not.

## 11.1 Verified Linux Thread and Futex Trace, and Cross-OS Syscall Numbers

Method: C programs using `pthread_create`, `pthread_mutex_lock`, `pthread_cond_wait`, `pthread_join` and C11 `thrd_create`/`thrd_join`, run on this host (Linux, glibc 2.43, x86-64) under `strace -f`. Numbers come from `<asm/unistd_64.h>` and `<linux/futex.h>`.

- **Thread creation** (both `pthread_create` and `thrd_create` produce the identical call): an `mmap(NULL, 8392704, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS|MAP_STACK)` for the stack (8 MiB default + guard page), then `clone3({flags=CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD|CLONE_SYSVSEM|CLONE_SETTLS|CLONE_PARENT_SETTID|CLONE_CHILD_CLEARTID, ...})`. The set includes `CLONE_SYSVSEM`, `CLONE_PARENT_SETTID` and `CLONE_CHILD_CLEARTID`, which informal descriptions usually omit. The new thread then runs `rseq(.., 0x21, 0, 0x53053053)` and `set_robust_list(.., 24)` itself.
- **Join**: the joiner sleeps in `futex(child_tid_addr, FUTEX_WAIT_BITSET|FUTEX_CLOCK_REALTIME, tid, NULL, FUTEX_BITSET_MATCH_ANY)`; the kernel wakes it when the exiting thread's `CLONE_CHILD_CLEARTID` word is cleared (no explicit wake call from user space).
- **Uncontended mutex**: zero syscalls (a user-space CAS). **Contended mutex** (observed, 3-state word 0 unlocked / 1 locked / 2 locked-with-waiters): the waiter issues `futex(addr, FUTEX_WAIT_PRIVATE, 2, NULL)` and the unlocker, seeing state 2, issues `futex(addr, FUTEX_WAKE_PRIVATE, 1)` (returns 1 = one waiter woken). This matches the `concurrent_mutex_futex_fsm` of Section 7.1.
- **Condition variable**: `pthread_cond_wait` blocks in `futex(.., FUTEX_WAIT_BITSET_PRIVATE|FUTEX_CLOCK_REALTIME, 0, NULL, FUTEX_BITSET_MATCH_ANY)`; `pthread_cond_signal` issues `FUTEX_WAKE_PRIVATE` with count 1.
- Constants (headers): `FUTEX_WAIT` 0, `FUTEX_WAKE` 1, `FUTEX_WAIT_BITSET` 9, `FUTEX_PRIVATE_FLAG` 128, `FUTEX_CLOCK_REALTIME` 256.

| Syscall | Linux x86-64 | Linux AArch64 / RISC-V (generic table) | Darwin (XNU `syscalls.master`) |
| :--- | :--- | :--- | :--- |
| `futex` | 202 | 98 | not applicable (`ulock_wait` 515, `ulock_wake` 516) |
| `clone3` | 435 | 435 | not applicable (`bsdthread_create` 360) |
| `mmap` | 9 | 222 | 197 |
| `brk` / `munmap` / `mremap` | 12 / 11 / 25 | 214 / 215 / 216 | not applicable |

Verification status: Linux columns verified from headers and strace on x86-64 (AArch64/RISC-V numbers from the header, not run). Darwin numbers verified against the published XNU `bsd/kern/syscalls.master` (fetched). **Windows NT system service numbers are not stable ABI** (they change between builds); Vetra bridges must call the `ntdll`/`kernel32` exports (`WaitOnAddress`, `CreateThread`, `VirtualAlloc`) and never embed an SSN; hard-coded Windows numbers or ARM64 `svc` immediates seen in informal sources are **unverified** and not part of this spec.

---

# 12. EXTENDED API REFERENCE: ERRORS, THREAD-SAFETY, PARITY, MIGRATION, TESTS & BENCHMARKS (`$std::concurrency`)

## 12.1 Parity (feature matrix)

| Feature | C11 | C++20 | Python | Rust | Java | Vetra (`$std::concurrency`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Thread | `thrd_t` | `std::thread` | `threading.Thread` | `std::thread::spawn` | `Thread` / virtual threads | `Thread` (OS) / `$routine` (virtual) |
| Auto-joining thread | -- | `std::jthread` | `Thread` + `with` | `std::thread::scope` | `StructuredTaskScope` / `ExecutorService` | `JThread` + `StopToken` / `thread_scope` |
| Mutex / RWLock | `mtx_t` | `std::mutex`, `shared_mutex` | `threading.Lock`, `RLock` | `std::sync::Mutex`, `RwLock`, `parking_lot` | `ReentrantLock`, `ReadWriteLock`, `StampedLock` | `Mutex`, `SharedMutex`, `Guarded`, `RwGuarded` |
| Condition variable | `cnd_t` | `std::condition_variable(_any)` | `threading.Condition` | `std::sync::Condvar` | `Condition` / `Object.wait` | `ConditionVariable(Any)` |
| Atomics + wait | `<stdatomic.h>` | `std::atomic::wait`, `atomic_ref` | -- | `std::sync::atomic` | `java.util.concurrent.atomic`, `VarHandle` | `Atomic[T]` + `wait`/`notify_*`, `AtomicRef` |
| Future / Promise | -- | `std::future`, `promise`, `async` | `concurrent.futures.Future` | `Future` (`async`), `oneshot` | `CompletableFuture`, `FutureTask` | `Future[T]`, `Promise[T]`, `async` |
| Latch / Barrier / Sem | -- | `<latch>`, `<barrier>`, `<semaphore>` | `threading.Barrier`, `Semaphore`, `Event` | `Barrier`, `tokio::sync::Semaphore` | `CountDownLatch`, `CyclicBarrier`, `Semaphore`, `Phaser` | `SyncLatch`, `SyncBarrier`, `CoordSemaphore` |
| Executor | -- | (P2300 `std::execution`, C++26) | `ThreadPoolExecutor` | `rayon::ThreadPool`, `tokio` runtime | `ExecutorService`, `ForkJoinPool` | `ThreadPool`, `ScheduledExecutor` |
| Thread-local storage | `thread_local` | `thread_local` | `threading.local` | `thread_local!` | `ThreadLocal` | `ThreadLocal`/`RoutineLocal` (`$std::sync`) |
| Stop token | -- | `std::stop_token` | -- | -- | `Thread.interrupt` | `StopToken`/`CancelToken` |
| Not provided | `thrd_exit` mid-stack (skips `$drop`) | `std::thread::detach` of non-`'static` captures | GIL, `threading.settrace` (hooks library) | `thread::park` outside `Parker` | `synchronized` monitors, `Thread.stop/suspend` | N-A (see `$std::sync` Not provided list) |

## 12.2 Error enum `ConcError` (`E14400..E14419`)

> **Registry note (was R2-C6-01)**: band `E14400..E14419` (`ConcError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E14400..E14419")
$enum: ConcError : u16 {
    ERR_CONC_NOT_JOINABLE               = 14400,   # Thread.join()/detach() on already joined/detached/moved Thread
    ERR_CONC_DEADLOCK_WOULD_OCCUR       = 14401,   # join on self, relock of a non-recursive Mutex by its owner, or a lock-order cycle (debug profile)
    ERR_CONC_BROKEN_PROMISE             = 14402,   # Promise dropped before set_value or set_exception
    ERR_CONC_FUTURE_ALREADY_RETRIEVED   = 14403,   # Promise.get_future() called more than once
    ERR_CONC_NO_STATE                   = 14404,   # Future.get()/wait() on an invalid (valid() == false) Future
    ERR_CONC_SEMAPHORE_COUNT_INVALID    = 14405,   # CoordSemaphore initialised < 0 or release() exceeds LeastMaxValue
    ERR_CONC_LATCH_COUNT_NEGATIVE       = 14406,   # SyncLatch.new(n) or count_down(n) with n < 0 or underflow
    ERR_CONC_BARRIER_ARRIVE_OVERFLOW    = 14407,   # more arrivals than expected_cnt or wait() after arrive_and_drop()
    ERR_CONC_THREAD_SPAWN_FAILED        = 14408,   # OS thread creation failed (EAGAIN / ENOMEM)
    ERR_CONC_OPERATION_TIMED_OUT        = 14409,   # try_lock_for, wait_for, or try_acquire_for deadline elapsed
    ERR_CONC_NOT_OWNER                  = 14410,   # unlock of a mutex not held by the caller
    ERR_CONC_POISONED                   = 14411,   # lock of a poisoned Guarded/Mutex (poison_on_panic) or one orphaned by fork
    ERR_CONC_CANCELLED                  = 14412,   # CancelToken/StopToken cancelled the wait
    ERR_CONC_INVALID_ARGUMENT           = 14413,   # zero threads, bad stack size, bad affinity, misaligned AtomicRef, recursion overflow, AVG on integers
    ERR_CONC_TASK_PANICKED              = 14414,   # thread/task panicked; payload in ConcErrorInfo.payload
    ERR_CONC_EXECUTOR_SHUTDOWN          = 14415,   # submit after shutdown
    ERR_CONC_EXECUTOR_REJECTED          = 14416,   # bounded queue saturated and caller_runs is false
    ERR_CONC_PROMISE_ALREADY_SATISFIED  = 14417,   # set_value/set_exception on an already satisfied Promise
    ERR_CONC_COLLECTIVE_FAILED          = 14418,   # a collective failed or a peer disappeared; process group unusable
    ERR_CONC_UNSUPPORTED                = 14419    # priority/affinity/robust feature unavailable on this OS or without privilege
}

$struct: ConcErrorInfo {
    $field: ConcError kind;
    $field: i32 os_code;                  # errno / GetLastError when relevant, else 0
    $field: Option[PanicPayload] payload; # for ERR_CONC_TASK_PANICKED
    $field: string detail;
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_CONC_001` | `ERR_CONC_NOT_JOINABLE` | `Thread.join()` or `detach()` on already joined/detached/moved `Thread` |
| `ERR_CONC_002` | `ERR_CONC_DEADLOCK_WOULD_OCCUR` | `Thread.join()` called on the thread itself (`this_thread_get_id() == $cslf.id`) (and the new mutex cases) |
| `ERR_CONC_003` | `ERR_CONC_BROKEN_PROMISE` | `Promise` dropped before `set_value` or `set_exception` |
| `ERR_CONC_004` | `ERR_CONC_FUTURE_ALREADY_RETRIEVED` | `Promise.get_future()` called more than once |
| `ERR_CONC_005` | `ERR_CONC_NO_STATE` | `Future.get()` / `wait()` called on invalid (`valid() == false`) `Future` |
| `ERR_CONC_006` | `ERR_CONC_SEMAPHORE_COUNT_INVALID` | `CoordSemaphore` initialized `< 0` or `release()` exceeds `LeastMaxValue` |
| `ERR_CONC_007` | `ERR_CONC_LATCH_COUNT_NEGATIVE` | `SyncLatch.new(n)` or `count_down(n)` with `n < 0` or underflow |
| `ERR_CONC_008` | `ERR_CONC_BARRIER_ARRIVE_OVERFLOW` | More arrivals than `expected_cnt` or `wait()` after `arrive_and_drop()` |
| `ERR_CONC_009` | `ERR_CONC_THREAD_SPAWN_FAILED` | OS thread creation failed (`EAGAIN` / `ENOMEM`) |
| `ERR_CONC_010` | `ERR_CONC_OPERATION_TIMED_OUT` | `try_lock_for`, `wait_for`, or `try_acquire_for` deadline elapsed |
| (new) | `ERR_CONC_NOT_OWNER` ... `ERR_CONC_UNSUPPORTED` | see enum comments |

The band is **full** (20 of 20). Relation to `$std::sync`'s `SyncError` (`E13900..E13919`): waits on the **`$std::sync`** primitives complete with `SyncError` (`ERR_SYNC_WAIT_TIMEOUT`, `ERR_SYNC_CANCELLED`); the facades of this library convert them to `ConcError` kinds (`ERR_CONC_OPERATION_TIMED_OUT`, `ERR_CONC_CANCELLED`) through `From[SyncError]`. The `ERR_CONC_NNN` ordinals are names only (error document Section 8.9).

## 12.3 Thread-safety & ownership

| Type | `Send` | `Sync` | Notes |
| :--- | :-: | :-: | :--- |
| `Mutex`, `RecursiveMutex`, `TimedMutex`, `SharedMutex`, `ConditionVariable(Any)`, `OnceFlag`, `Atomic*`, `StopSource`, `StopToken`, `SyncLatch`, `SyncBarrier`, `CoordSemaphore`, `ThreadPool` | yes | yes | all methods take `&self` |
| `Guarded[T]`, `RwGuarded[T]` | iff `T: Send` | iff `T: Send` (Guarded) / `T: Send + Sync` (RwGuarded) | guards are `Send` (may cross `$await`) |
| `Thread`, `JThread`, `Future[T]`, `Promise[T]`, `PackagedTask` | iff `T: Send` | no | single owner; `SharedFuture[T]` is `Sync` iff `T: Sync` |
| `LockGuard`, `UniqueLock`, `SharedLock`, `ScopedLock` | yes | no | `$drop` unlocks on whichever routine drops it; migration between routines is fine |
| `AtomicRef['r, T]` | iff `T: Send` | yes | borrows its target |

## 12.4 Migration: C/C++/Java/Python/Rust -> Vetra

| Source idiom | Vetra equivalent |
| :--- | :--- |
| C++ `std::lock_guard lk(m);` | `$var: LockGuard[Mutex] lk <- await LockGuard.acquire(&mut m, None)?;` |
| C++ `std::scoped_lock l(a, b);` | `await ScopedLock.acquire_all(a, b)?` |
| C++ `cv.wait(lk, pred);` | `await cv.wait_pred(&mut lk, pred, None, None)?;` |
| C++ `auto f = std::async(std::launch::async, g);` | `$var: Future[R] f <- async(Launch::Async, g);` |
| C++ `std::jthread t([](std::stop_token st){...});` | `JThread.spawn($fn(StopToken st) -> void {...})?` |
| Rust `let m = Mutex::new(0); *m.lock().unwrap() += 1;` | `$var: Guarded[i64] m <- Guarded.new(0); (await m.lock(None, None)?).deref_mut() <- ...;` |
| Rust `thread::scope(\|s\| { s.spawn(...); });` | `await thread_scope($fn(&ThreadScope s) -> $void { s.spawn(...); })?` |
| Rust `handle.join().unwrap()` | `await handle.join(None, None)?` (panic -> `ERR_CONC_TASK_PANICKED`) |
| Java `executor.submit(callable).get()` | `await (pool.submit(task)?).get(None, None)?` |
| Java `CompletableFuture.supplyAsync(f).thenApply(g)` | `async(Launch::Routine, f).then(g, Launch::Routine)` |
| Java `ReentrantReadWriteLock` | `SharedMutex` (+ `RecursiveMutex` if re-entrancy is genuinely needed) |
| Java `synchronized (o) { o.wait(); }` | `Mutex` + `ConditionVariable` (no monitors) |
| Python `with lock:` | `$var: LockGuard[Mutex] g <- await LockGuard.acquire(&mut lock, None)?;` |
| Python `ThreadPoolExecutor().map(f, xs)` | `await pool.map(xs, f)?` |
| PyTorch `dist.all_reduce(t, async_op=True)` | `$var: $handle[Result[$void, ConcError]] h <- backend.all_reduce_preg(t); ... await h;` |
| PyTorch `dist.all_reduce(t)` | `await backend.all_reduce_preg(t)?` |

## 12.5 Test & Benchmark Guidance

- **TSan / Loom-style model checking**: run `Mutex`, `SharedMutex`, `RingBuffer`, and `SyncBarrier` tests under Vetra's deterministic scheduler permutation harness (`vetra test --sched-fuzz`) to catch missing `Acquire`/`Release` fences; enable `--lock-graph` to detect lock-order inversions.
- **Contention benchmark**: measure uncontended `Mutex.lock`/`unlock` (< 15 ns) and 8-thread `SharedMutex` read-heavy (99% read / 1% write) scaling; `Guarded` vs `Mutex` overhead must be < 2%.
- **Stress**: 10^6 `Promise`/`Future` pairs across 16 threads with random drop of either side; no leak, every `Future` completes (value, error or broken promise); 10^5 `JThread` spawn/stop/drop cycles leave no live OS thread.
- **Cancellation correctness**: every `ASYNC` wait must complete within one scheduling quantum of `CancelToken::cancel`/deadline expiry; assert no waiter remains parked in the `$tc` waiter table afterwards.

```vetra
at $env:$path::$default <- "std.concurrency" get { "Mutex", "ScopedLock", "Promise", "Future", "Thread" }

$async $fn:"transfer_with_scoped_lock_checked"(&mut Mutex from_mtx, &mut Mutex to_mtx, &mut i64 a, &mut i64 b, i64 amt) -> Result[$void, ConcError] {
    $var: ScopedLock guard <- await ScopedLock.acquire_all(from_mtx, to_mtx)?;
    a <- a - amt;
    b <- b + amt;
    $ret Ok(());
}

$test: "promise_dropped_breaks_future" {
    $var: Promise[u64] p <- Promise.new();
    $var: Future[u64] f <- p.get_future().unwrap();
    drop(p);
    assert_eq(f.get(None, None).await_blocking_in_test().unwrap_err(), ConcError::ERR_CONC_BROKEN_PROMISE);
}

$test: "latch_underflow_is_an_error" {
    $var: SyncLatch l <- SyncLatch.new(1).unwrap();
    assert_eq(l.count_down(1).is_ok(), true);
    assert_eq(l.count_down(1).unwrap_err(), ConcError::ERR_CONC_LATCH_COUNT_NEGATIVE);
    assert_eq(l.try_wait(), true);
}

$test: "scoped_lock_ab_ba_never_deadlocks" {
    $var: Mutex a <- Mutex.new();   $var: Mutex b <- Mutex.new();
    $var: $list[Thread] ts <- $list.new();
    for (i in 0..8) {
        ts.push(Thread.spawn($fn() -> void { for (j in 0..1000) { ScopedLock.acquire_all(&a, &b).await_blocking_in_test().unwrap(); } }).unwrap());
    }
    for (t in ts) { t.join(None, None).await_blocking_in_test().unwrap(); }
}

$bench: "mutex_uncontended_lock_unlock"(iterations: 2_000_000, warmup: 100_000) {
    $var: Mutex m <- Mutex.new();
    m.lock(None, None).await_blocking_in_test().unwrap();
    m.unlock();
}
```

---

# 13. PYTHON `_thread` LOW-LEVEL API (ADD-ONLY EXTENSION)

Python `_thread` is the primitive layer under `threading`. Names are mapped onto the types above; the module surface is exposed as `$std::concurrency::lowthread` for source compatibility. Python `threading` names are tracked in the gap analysis separately and are not repeated here.

## 13.1 Functions

| Python | Vetra signature | Class | Notes |
| :--- | :--- | :--- | :--- |
| `start_new_thread(function, args, kwargs)` | `start_new_thread[Fn](Fn entry, *args) -> Result[u64, ConcError]` | `COMPUTE` | detached `Thread::spawn`; returns the thread ident; `ERR_CONC_THREAD_SPAWN_FAILED` |
| `start_joinable_thread(function, handle, daemon)` | `start_joinable_thread[Fn](Fn entry, bool daemon <- true) -> Result[ThreadHandle, ConcError]` | `COMPUTE` | `daemon` threads are detached from process-exit waiting (`ThreadBuilder.detached`) |
| `interrupt_main(signum <- SIGINT)` | `interrupt_main(i32 signum <- 2) -> Result[$void, ConcError]` | `COMPUTE` | simulates the signal in the entry thread; `ERR_CONC_SIGNAL_INVALID` for out-of-range |
| `exit()` / `exit_thread()` | `exit_thread() -> !` | `COMPUTE` | unwinds the calling thread through `$thread_exit` (drops run); in the entry thread it is an ordinary `exit(0)` request |
| `allocate_lock()` / `allocate()` | `allocate_lock() -> LowLock` | `COMPUTE` | creates a non-recursive lock (see 13.2) |
| `get_ident()` | `get_ident() -> u64` | `COMPUTE` | `this_thread_get_id().raw_id` |
| `get_native_id()` | `get_native_id() -> u64` | `COMPUTE` | OS tid (`gettid`, `GetCurrentThreadId`) |
| `_count()` | `thread_count() -> u64` | `COMPUTE` | number of live non-main threads started through this layer or `Thread` |
| `stack_size([size])` | `stack_size(Option[u64] size <- None) -> Result[u64, ConcError]` | `SYNC-GATE` | returns previous default (0 = platform default); `Some(n)` sets default for later threads; `ERR_CONC_STACK_SIZE_INVALID` if `0 < n < 32768` |
| `daemon_threads_allowed()` | `daemon_threads_allowed() -> bool` | `COMPUTE` | `true` on this runtime |
| `_set_sentinel()` / `_make_thread_handle(ident)` / `_get_main_thread_ident()` / `_is_main_interpreter()` / `_shutdown()` | `main_thread_ident() -> u64`, `is_main_thread() -> bool` | `COMPUTE` | `_set_sentinel`, `_shutdown` are internal join-at-exit machinery owned by the runtime shutdown sequence; decision: out of scope |
| `_excepthook(args)` / `_ExceptHookArgs` | `thread_except_hook(ThreadExceptArgs a) -> void` ; `$struct: ThreadExceptArgs { exc_type, exc_value, exc_traceback, thread: Option[ThreadId] }` | `COMPUTE` | default prints to `stderr`; replaceable with `set_thread_except_hook(Option[$fn(ThreadExceptArgs) -> void])` (`SYNC-GATE`); `threading.excepthook` is the same hook |
| `_local` | `ThreadLocal[T]` (`$std::sync::local`) | | alias class `LowLocal` kept; attributes are keys in a `$map[str, Value]` per thread |

## 13.2 Constants and classes

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `TIMEOUT_MAX` | `TIMEOUT_MAX: Duration` | largest accepted timeout: `Duration::from_secs(9223372036)` (`i64` ns bound) |
| `error` | `ConcError` | `_thread.error` is `RuntimeError`; maps to the `ConcError` family |
| `LockType` / `lock` | `LowLock` | non-recursive lock usable from any thread (no owner check on release) |
| `RLock` | `LowRLock` | re-entrant lock; alias over `RecursiveMutex` |
| `_ThreadHandle` | `ThreadHandle` | returned by `start_joinable_thread` |
| `_local` | `LowLocal` | see above |

```vetra
$class: "LowLock" {                                                                          # _thread.lock
    $fn:"acquire"(bool blocking <- true, Option[Duration] timeout <- Option::None) -> $handle[Result[bool, ConcError]];   # acquire_lock alias; ASYNC; true = acquired; blocking=false -> immediate; timeout>TIMEOUT_MAX -> ERR_CONC_TIMEOUT_TOO_LARGE; blocking=false with a timeout -> ERR_CONC_ARGUMENT_CONFLICT
    $fn:"release"() -> Result[$void, ConcError];                                            # release_lock alias; ERR_CONC_NOT_LOCKED when not held
    $fn:"locked"() -> bool;                                                                  # locked_lock alias; racy diagnostic
    $fn:"enter"() -> $handle[Result[bool, ConcError]];   $fn:"exit"() -> Result[$void, ConcError];   # __enter__/__exit__; `$with` form
    $fn:"at_fork_reinit"() -> void;                                                          # _at_fork_reinit: reset to unlocked in a forked child
}
$class: "LowRLock" {
    $fn:"acquire"(bool blocking <- true, Option[Duration] timeout <- Option::None) -> $handle[Result[bool, ConcError]];
    $fn:"release"() -> Result[$void, ConcError];                                            # ERR_CONC_NOT_OWNER when the caller does not own it
    $fn:"is_owned"() -> bool;                                                                # _is_owned
    $fn:"release_save"() -> Result[(u32, u64), ConcError];                                   # _release_save: (count, owner) -- used by condition waits
    $fn:"acquire_restore"((u32, u64) state) -> $handle[Result[$void, ConcError]];            # _acquire_restore
    $fn:"enter"() -> $handle[Result[bool, ConcError]];   $fn:"exit"() -> Result[$void, ConcError];
    $fn:"at_fork_reinit"() -> void;
}
$class: "ThreadHandle" {
    $field: u64 ident;
    $fn:"join"(Option[Duration] timeout <- Option::None) -> $handle[Result[bool, ConcError]];   # true when finished; false on timeout
    $fn:"is_done"() -> bool;
    $fn:"set_done"() -> void;                                                                # _set_done: internal, used by runtime shutdown
}
```

## 13.3 New error names (add-only, numbers PENDING)

`ERR_CONC_SIGNAL_INVALID`, `ERR_CONC_STACK_SIZE_INVALID`, `ERR_CONC_TIMEOUT_TOO_LARGE`, `ERR_CONC_ARGUMENT_CONFLICT`, `ERR_CONC_NOT_LOCKED`. Already defined and reused: `ERR_CONC_THREAD_SPAWN_FAILED`, `ERR_CONC_NOT_OWNER`, `ERR_CONC_OPERATION_TIMED_OUT`. Registry request: extend `ConcError` or open a follow-on band (number PENDING).

## 13.4 Test list

1. `start_new_thread` runs the entry once, returns an ident equal to the thread's own `get_ident`.
2. `start_joinable_thread` + `ThreadHandle.join` true/false by timeout; `is_done` after completion.
3. `LowLock`: acquire/release cycle, non-blocking acquire when held, timeout expiry, release of an unlocked lock errors, cross-thread release allowed.
4. `LowRLock`: re-entrant depth, release by non-owner error, `release_save`/`acquire_restore` round trip.
5. `stack_size` get/set/reject below minimum; new thread honors it.
6. `interrupt_main` delivers the interrupt to the entry thread; invalid signal rejected.
7. `exit_thread` drops locals and ends only the calling thread.
8. `thread_except_hook` called for an uncaught error in a spawned thread; default prints to `stderr`.
9. `TIMEOUT_MAX` bound: `acquire(timeout <- TIMEOUT_MAX + 1)` errors.

---

# 14. PYTHON `queue`, `asyncio`, `threading`, `concurrent.futures`, `contextvars` GAPS (ADD-ONLY EXTENSION)

Names missing from the sections above. Timeouts are `Duration`; errors are `ConcError` with new names in 14.6.

## 14.1 `queue`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `Queue(maxsize=0)`, `LifoQueue`, `PriorityQueue`, `SimpleQueue` | `Queue[T]`, `LifoQueue[T]`, `PriorityQueue[T]`, `SimpleQueue[T]` | `new(usize maxsize)` | `maxsize 0` is unbounded |
| `put(item, block, timeout)`, `get(block, timeout)` | `put`, `get` | `-> $handle[Result[$void/T, ConcError]]` | |
| `put_nowait(item)` | `put_nowait` | `(T item) -> Result[$void, ConcError]` | `ERR_CONC_QUEUE_FULL` |
| `get_nowait()` | `get_nowait` | `() -> Result[T, ConcError]` | `ERR_CONC_QUEUE_EMPTY` |
| `task_done()` | `task_done` | `() -> Result[$void, ConcError]` | `ERR_CONC_TASK_DONE_EXCESS` when called more than items put |
| `join()` | `join` | `() -> $handle[Result[$void, ConcError]]` | waits until all items processed |
| `qsize()`, `empty()`, `full()` | `qsize`, `is_empty`, `is_full` | racy diagnostics | |
| `shutdown(immediate=False)` | `shutdown` | `(bool immediate) -> $void` | after shutdown `put` fails `ERR_CONC_QUEUE_SHUTDOWN`; `get` drains then fails; `immediate` drops items and settles `join` |
| `Empty`, `Full`, `ShutDown` | `ERR_CONC_QUEUE_EMPTY`, `ERR_CONC_QUEUE_FULL`, `ERR_CONC_QUEUE_SHUTDOWN` | | |
| `SimpleQueue.put`, `get`, `put_nowait`, `get_nowait`, `empty`, `qsize` | same | | reentrant-safe; no `task_done`/`join` |
| Queue attributes `mutex`, `not_empty`, `not_full`, `all_tasks_done`, `unfinished_tasks`, `queue`, `_init`, `_qsize`, `_put`, `_get` | `unfinished_tasks() -> usize`; others internal | | subclass hooks `init_storage`, `put_item`, `get_item` via `$trait QueueStorage` |

## 14.2 `asyncio` (names added)

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `open_connection(host, port, *, limit, ssl, ...)` | `open_connection` | `(&str host, uint16 port, ConnOpts o) -> $handle[Result[(StreamReader, StreamWriter), ConcError]]` | |
| `start_server(client_connected_cb, host, port, ...)` | `start_server` | `(ClientCb cb, &str host, uint16 port, ServerOpts o) -> $handle[Result[AsyncServer, ConcError]]` | |
| `open_unix_connection`, `start_unix_server` | same | | Unix only |
| `StreamReader` | `StreamReader` | `read(int64 n)`, `readline`, `readexactly(uint64 n)`, `readuntil(&uint8[] sep)`, `at_eof`, `feed_data`, `feed_eof`, `set_exception`, `exception`, `limit`; iteration by line | `ERR_CONC_INCOMPLETE_READ`, `ERR_CONC_LIMIT_OVERRUN` |
| `StreamWriter` | `StreamWriter` | `write`, `writelines`, `write_eof`, `can_write_eof`, `close`, `is_closing`, `wait_closed`, `drain`, `get_extra_info`, `transport`, `start_tls` | |
| `run_in_executor(executor, func, *args)` | `run_in_executor` | `[F, R](Option[Executor] ex, F f) -> $handle[Result[R, ConcError]]` | `None` uses the default pool |
| `to_thread(func, *args, **kwargs)` | `to_thread` | `[F, R](F f) -> $handle[Result[R, ConcError]]` | copies the `Context` (14.5) |
| `as_completed(aws, *, timeout)` | `as_completed` | `[T](&$handle[T][] hs, Option[Duration] t) -> $iter[$handle[Result[T, ConcError]]]` | yields in completion order; 3.13 async-iterator form also |
| `create_subprocess_exec(program, *args, stdin, stdout, stderr)` | `create_subprocess_exec` | `(&str prog, str[] args, StdioOpts o) -> $handle[Result[AsyncProcess, ConcError]]` | |
| `create_subprocess_shell(cmd, ...)` | `create_subprocess_shell` | `(&str cmd, StdioOpts o) -> $handle[Result[AsyncProcess, ConcError]]` | `Process`: `pid`, `returncode`, `wait`, `communicate(Option[uint8[]] input)`, `send_signal`, `terminate`, `kill`, `stdin`, `stdout`, `stderr` |
| `gather`, `wait`, `wait_for`, `shield`, `timeout`, `timeout_at`, `sleep`, `TaskGroup`, `Runner`, `run`, `Lock`, `Event`, `Condition`, `Semaphore`, `BoundedSemaphore`, `Barrier`, `Queue`, `LifoQueue`, `PriorityQueue`, `QueueShutDown` | verify each is mapped in sections 1 to 12; any missing is added with the same name and Python semantics | | |
| `get_running_loop`, `get_event_loop`, `new_event_loop`, `set_event_loop`, `current_task`, `all_tasks`, `create_task`, `ensure_future`, `iscoroutine`, `iscoroutinefunction`, `isfuture`, `run_coroutine_threadsafe`, `wrap_future`, `Future`, `Task`, `Handle`, `TimerHandle`, `AbstractEventLoop`, `Protocol`, `Transport` families | verify; `run_coroutine_threadsafe(h, loop) -> ConcFuture[T]`, `wrap_future` converts a `concurrent.futures.Future` | | event-loop objects map onto the routine scheduler; `loop.call_soon`, `call_later`, `call_at`, `call_soon_threadsafe`, `time`, `run_until_complete`, `run_forever`, `stop`, `close`, `is_running`, `is_closed`, `create_server`, `create_connection`, `add_reader`, `add_writer`, `remove_reader`, `remove_writer`, `sock_*`, `getaddrinfo`, `getnameinfo`, `add_signal_handler`, `remove_signal_handler`, `set_debug`, `get_debug`, `set_exception_handler`, `call_exception_handler`, `set_task_factory`, `shutdown_asyncgens`, `shutdown_default_executor` are listed as methods of `EventLoop` |

## 14.3 `threading`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `BoundedSemaphore(value=1)` | `BoundedSemaphore` | `new(uint32 value) -> Result[BoundedSemaphore, ConcError]` | `release` beyond initial value: `ERR_CONC_SEMAPHORE_OVER_RELEASE` |
| `current_thread()` | `current_thread` | `() -> ThreadRef` | |
| `get_ident()` | `get_ident` | `() -> uint64` | same as `_thread` |
| `main_thread()` | `main_thread` | `() -> ThreadRef` | |
| `active_count()`, `enumerate()` | `active_count`, `enumerate_threads` | `() -> usize` / `() -> ThreadRef[]` | |
| `get_native_id()`, `stack_size`, `settrace`, `setprofile`, `gettrace`, `getprofile`, `settrace_all_threads`, `setprofile_all_threads`, `excepthook`, `ExceptHookArgs`, `__excepthook__`, `TIMEOUT_MAX`, `local`, `Timer`, `Barrier`, `BrokenBarrierError`, `Event`, `Condition`, `Lock`, `RLock`, `Semaphore`, `Thread` | verify each; trace and profile hooks route to `std-profiler-library.md` | | |
| `Thread` members | `name`, `ident`, `native_id`, `daemon`, `start`, `run`, `join(Option[Duration])`, `is_alive`, `getName`/`setName` as `name`/`set_name` | | |

## 14.4 `concurrent.futures`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `as_completed(fs, timeout=None)` | `as_completed_futures` | `[T](&ConcFuture[T][] fs, Option[Duration] t) -> $iter[ConcFuture[T]]` | `ERR_CONC_TIMEOUT` on expiry; duplicates yielded once |
| `wait(fs, timeout, return_when)` | `wait_futures` | `(&ConcFuture[] fs, Option[Duration] t, WaitMode m) -> (ConcFuture[], ConcFuture[])` | `WaitMode { FirstCompleted, FirstException, AllCompleted }` |
| `InterpreterPoolExecutor(max_workers, thread_name_prefix, initializer, initargs)` | `IsolatePoolExecutor` | `new(usize max_workers, ...)` | workers are isolated runtimes with no shared memory; arguments and results cross by copy (`$sendable` check, `ERR_CONC_NOT_SENDABLE`) |
| `Executor.submit`, `map(fn, *iterables, timeout, chunksize)`, `shutdown(wait, cancel_futures)` | verify; `map` returns `$iter[R]`; `shutdown(bool wait, bool cancel_futures)` | | |
| `ThreadPoolExecutor`, `ProcessPoolExecutor`, `Future`, `CancelledError`, `TimeoutError`, `InvalidStateError`, `BrokenExecutor`, `BrokenThreadPool`, `BrokenProcessPool` | verify; error values `ERR_CONC_CANCELLED`, `ERR_CONC_TIMEOUT`, `ERR_CONC_INVALID_STATE`, `ERR_CONC_BROKEN_EXECUTOR` | | |
| `Future` methods | `cancel`, `cancelled`, `running`, `done`, `result(Option[Duration])`, `exception(Option[Duration])`, `add_done_callback`, `set_running_or_notify_cancel`, `set_result`, `set_exception` | | |

## 14.5 `contextvars`

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `copy_context()` | `copy_context` | `() -> Context` | snapshot of all `ContextVar` values; O(1) persistent map |
| `Context.run(callable, *args, **kwargs)` | `run` | `[F, R](&Context ctx, F f) -> Result[R, ConcError]` | `ERR_CONC_CONTEXT_ENTERED` when already entered |
| `Context.copy()`, `get(var, default)`, `__getitem__`, `__contains__`, `__len__`, `__iter__`, `keys`, `values`, `items` | `copy`, `get`, `index`, `contains`, `len`, `iter`, `keys`, `values`, `items` | | |
| `ContextVar(name, *, default)` | `ContextVar[T]` | `new(&str name, Option[T] default)`; `name`, `get(Option[T] default) -> Result[T, ConcError]` (`ERR_CONC_CONTEXT_LOOKUP`), `set(T) -> Token[T]`, `reset(Token[T]) -> Result[$void, ConcError]` | |
| `Token` | `Token[T]` | `var`, `old_value: Option[T]`, `MISSING` constant `TOKEN_MISSING` | `ERR_CONC_TOKEN_USED`, `ERR_CONC_TOKEN_WRONG_CONTEXT` |

## 14.6 New error names (add-only, numbers PENDING)

`ERR_CONC_QUEUE_EMPTY`, `ERR_CONC_QUEUE_FULL`, `ERR_CONC_QUEUE_SHUTDOWN`, `ERR_CONC_TASK_DONE_EXCESS`, `ERR_CONC_SEMAPHORE_OVER_RELEASE`, `ERR_CONC_INCOMPLETE_READ`, `ERR_CONC_LIMIT_OVERRUN`, `ERR_CONC_INVALID_STATE`, `ERR_CONC_BROKEN_EXECUTOR`, `ERR_CONC_NOT_SENDABLE`, `ERR_CONC_CONTEXT_ENTERED`, `ERR_CONC_CONTEXT_LOOKUP`, `ERR_CONC_TOKEN_USED`, `ERR_CONC_TOKEN_WRONG_CONTEXT`. Names already defined earlier (`ERR_CONC_TIMEOUT`, `ERR_CONC_CANCELLED`) are reused.

## 14.7 Test list

1. `Queue`: bounded put/get timeouts, `put_nowait`/`get_nowait` errors, `task_done` and `join`, over-`task_done`, `shutdown` normal and immediate, `LifoQueue` and `PriorityQueue` ordering, `SimpleQueue` reentrancy.
2. `StreamReader`/`StreamWriter` over loopback: `readuntil`, `readexactly` incomplete, limit overrun, `drain` backpressure, `start_tls`.
3. `to_thread` and `run_in_executor` propagate `Context`; `as_completed` order and timeout.
4. `create_subprocess_exec`: `communicate`, `terminate`, `returncode`.
5. `BoundedSemaphore` over-release; `current_thread`, `main_thread`, `enumerate_threads` counts.
6. `as_completed_futures`, `wait_futures` modes, `IsolatePoolExecutor` copy semantics and non-sendable rejection.
7. `copy_context` isolation, `Context.run` reentry error, `ContextVar` token reset rules.


## Additional source libraries: concurrency runtime (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `async-std` | async runtime with std like api | async rung of the concurrency module (tasks, channels, timers) |
| `async-trait` | macro for async methods in traits | trait and async rung; no macro needed (traits support async methods) |
| `oneTBB` | task parallelism and concurrent containers | thread pool, parallel for and concurrent containers of the concurrency and sync modules |
| `socket.io` | event based bidirectional web channel | channels of `std-loom-channels-library.md` over the websocket support of net |

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `concurrency_container_task_message_encode` / `_decode` | record `task_message` | schema text `task_message`, version 1, then the fields in parameter order |
| `concurrency_container_future_result_encode` / `_decode` | record `future_result` | schema text `future_result`, version 1, then the fields in parameter order |
