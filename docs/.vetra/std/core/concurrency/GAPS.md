# concurrency: status of std-concurrency-library.md

Tests: `tests/stdlib/core/algo/concurrency_threads`, `concurrency_pool` (real threads and the sync primitives under contention, exact totals), `concurrency_container`, `concurrency_futures`, `rigor_band_concurrency`.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 threads | built | `threads` part: `ConcThread`, `conc_thread_spawn` (raw clone, mapped stack with a guard page, kernel tid word), `conc_thread_join` (futex wait on the tid word the kernel clears, timeout, entry value), `conc_thread_detach` and `conc_threads_reap`, thread id, yield, sleep, name (prctl), `conc_hardware_concurrency` (sched_getaffinity), affinity and priority (nice). `Thread` as a class with `$drop`, `JThread`, `StopToken`, `ThreadScope`: blocked by classes, closures with captures and `$handle` (see language-feature-requests) |
| 3 futures, cooperative polling | done (`futures`, level 9) | `ConcYield`, async `conc_sum_yielding`, `conc_block_on[F]`, `conc_join_two[A, B]` over the poll protocol, `conc_scope_run_two` with closures; no wakers (async runtime) |
| 3 mutexes, 4 condition variables | built | `Mutex`, `Condvar` of `sync/base/mutex` (three state futex lock, sequence futex condition variable) |
| 4.2 atomics | built | `Atomic_<type>` of `sync/base` over the atomic intrinsics |
| 5 semaphore, latch, barrier | built twice | the thread safe, blocking forms are `CountingSemaphore`, `CountDownLatch`, `Barrier` of `sync/base`; `coord` keeps the single thread counting models `CoordSemaphore` state, latch and `CoordBarrier` (renamed from `Barrier`, which `sync/base` owns) |
| 6 executors | built (fixed pool) | `exec` part: `ConcPool` with a bounded circular queue, one lock and the not-empty and not-full conditions (design facts 6.1), submit, blocking submit with timeout, caller-runs and abort policies, wait idle, `parallel_for`, graceful and immediate shutdown with the dropped count, counters. Not built: futures returned by `submit` (generics), work stealing deques, `ScheduledExecutor` (needs closures and timers on the pool) |
| 7 state machines | blocked | `$stmac` |
| 12.2 ConcError | done | numbers and names |

The stub answers `conc_thread_spawn()` and `conc_executor_run()` (ENOSYS) are gone; `CONC_E_NOSYS` is removed.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters task_message, future_result | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `concurrency_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
