# std-sync-library: coverage by `std/core/sync` (thread safe, futex based)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Atomics, fences, the futex and threads exist (processor level intrinsics and system calls); `$handle` waits are timeouts in nanoseconds (0 = wait for ever).

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-sync-library#1 | informative | architecture and sub-namespace layout (progress guarantees, cache line rules) |
| std-sync-library#2 | done | atomics: every operation is one atomic instruction (atomic intrinsics); threaded totals in `threads_atomics` |
| std-sync-library#2.1 | done | MemoryOrder and MemScope (generated), the order validity tables as order_load_ok, order_store_ok, order_cas_failure_ok, order_fence_ok and order_check_*; `memory_fence` and `fence_scoped` emit sfence, lfence or mfence by order, `spin_loop_hint` is pause, `compiler_fence` is a compile time barrier only (the compiler keeps statement order) |
| std-sync-library#2.2 | done | Atomic_<type> for the eight integer widths over the intrinsics: load (relaxed, acquire, seq), store (relaxed, release, seq), swap, compare_exchange (and weak), fetch_add, sub, and, or, xor (lock instructions), nand, min, max, fetch_update (compare-exchange loops), bit_set, bit_clear, bit_toggle, is_lock_free (natural alignment of the cell), into_inner; AtomicBool, AtomicPtr. Float and 128 bit atomics: floats in `sync/lazy` (`SyncAtomicF64`), 128 bit need the wide integer rung |
| std-sync-library#2.3 | blocked-by-rung | ISA lowering reference (instruction selection, G8) |
| std-sync-library#2.4 | informative | compare_exchange loop patterns (usable with compare_exchange and fetch_update) |
| std-sync-library#2.5 | informative | memory order quick guide |
| std-sync-library#2.6 | informative | platform and numerics notes |
| std-sync-library#2.7 | blocked-by-rung | atomic pointer targets and `$vmem` tiers (G9) |
| std-sync-library#2.8 | blocked-by-rung | happens-before verification on native code (G8) |
| std-sync-library#3 | subset | the bounded MPMC ring with sequence stamps is lock free and thread safe (MpmcRing, model fuzz plus a four producer, four consumer test); the other queues, deques and reclamation domains are not built (generics, memory reclamation design) |
| std-sync-library#4 | blocked-by-rung | `$stmac` lifecycle models (G7); Once and Barrier implement their state machines |
| std-sync-library#5 | blocked-by-rung | channels, select, wait groups, worker pools (`$handle`, G8); only the capacity and error codes exist |
| std-sync-library#6 | subset | SpinLock, TicketLock, RwSpinLock (writer waiting bit), SeqLock (writers exclude each other), Once (state machine 0..3, reentrancy by thread id, other threads sleep), Mutex and Condvar (futex) are built and tested under threads; McsLock, StampedLock, OnceCell, LazyLock, Parker, Phaser, Exchanger, LongAdder are not built (they need generics or per thread storage) |
| std-sync-library#7 | subset | CancelSource, child tokens, is_cancelled (acquire loads), throw_if_cancelled; callbacks and `cancelled()` waits need closures and `$handle`; ThreadLocal and RoutineLocal need per thread storage (TLS) |
| std-sync-library#8 | done | CountingSemaphore (try_acquire, blocking acquire with timeout, release wakes), CountDownLatch (wait with timeout), Barrier (arrive, arrive_and_wait with timeout, drop, reset, broken), SyncError with its 19 codes and legacy ids |
| std-sync-library#8.1 | done | barrier, semaphore and latch signatures in the non-blocking and the timeout forms (`$handle` waits are timeouts in nanoseconds: 0 = wait for ever) |
| std-sync-library#8.2 | done | the error codes and legacy table |
| std-sync-library#8.3 | informative | memory ordering and parity |
| std-sync-library#8.4 | informative | platform notes |
| std-sync-library#8.5 | informative | performance notes |
| std-sync-library#8.6 | blocked-by-rung | deadlock and race diagnostics (G8) |
| std-sync-library#8.7 | informative | execution class summary |
| std-sync-library#8.8 | informative | determinism and numerics notes |
| std-sync-library#9 | blocked-by-rung | `$export` lists (G4a) and worked examples with `$handle` (G8); the facade uses `export: $all` |
| std-sync-library#10 | done | tests: oracle table, state machine cases, the model fuzz of the ring, and `threads_atomics` (four threads: exact totals, bit ownership, min and max, an exchange lock, fetch_update) with mutations of the library that must fail |
| std-sync-library#11 | informative | migration table |

## Name map: export symbols without a concrete declaration

Per width names are `Atomic_<type>_...` (AtomicU8, AtomicI8, AtomicU16, AtomicI16, AtomicU32, AtomicI32, AtomicU64, AtomicI64, AtomicUsize, AtomicIsize map to the eight widths); floats and 128 bit atomics (AtomicF32, AtomicF64, AtomicI128, AtomicU128) need G2f and G11. Blocked by a rung (G8 unless noted):
$state_bar_broken $state_bar_gathering $state_bar_tripped $state_chan_closed $state_chan_empty $state_chan_full $state_chan_readable $state_chan_writable $state_once_done $state_once_poisoned $state_once_running $state_once_uninit $state_pool_active $state_pool_idle $state_pool_stealing $state_pool_throttled AtomicF32 AtomicF64 AtomicFlag AtomicI128 AtomicI16 AtomicI32 AtomicI64 AtomicI8 AtomicIsize AtomicShared AtomicU128 AtomicU16 AtomicU32 AtomicU64 AtomicU8 AtomicUsize barrier_cycle_fsm BoundedChannel broadcast BroadcastChannel BroadcastReceiver BroadcastSender CachePadded CancelRegistration CancelSource CancelToken channel_bounded channel_coordination_fsm channel_priority channel_unbounded channel_unbuffered EpochDomain EpochGuard EpochHandle Exchanger HazardDomain HazardGuard kill_dependency LazyLock LongAdder McsGuard McsLock McsNode MpmcRingBuffer MpscQueue MsQueue OnceCell once_cell_fsm oneshot OneshotChannel OneshotReceiver OneshotSender Parker Phaser PoolStats PriorityChannel PrioritySender RcuCell RcuReadGuard ReadGuard Receiver RoutineLocal RoutineWaitGroup SelectMultiplexer SelectOutcome Sender SpinGuard SpscConsumer SpscProducer SpscRing Stamp StampedLock StealDeque StealResult ThreadLocal TicketGuard TrafficControllerBarrier TreiberStack UnboundedChannel UnbufferedChannel Unparker Unsent watch WatchChannel WatchReceiver WatchSender WeakSender worker_pool_coord_fsm WorkerPoolCoordinator WriteGuard 

The `$state_*` names are `$stmac` states (G7); the Once, barrier, channel and pool machines have no state structs here.

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/sync/RENAMES.md.

Generic Once, Guarded and float atomics live in the separate module `sync_lazy` (level 8), thread safe (see its GAPS.md).
