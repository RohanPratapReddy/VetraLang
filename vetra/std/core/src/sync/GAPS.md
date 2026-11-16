# std-sync-library: coverage by `std/core/src/sync` (language level 1c, single thread correct subset)

Status values: `done`, `subset` (implemented with the deviations named), `blocked-by-rung` (needs the rung; nothing invented), `informative`. Atomic read-modify-write, fences, futex, threads and `$handle` waits are rung G8: every row marked G8 is requested in `tests/tools/compiler_requests.table`.

| Section id | Status | Notes |
| :--- | :--- | :--- |
| std-sync-library#1 | informative | architecture and sub-namespace layout (progress guarantees, cache line rules) |
| std-sync-library#2 | subset | atomics: values and semantics exact, single thread only (G8 for real atomicity) |
| std-sync-library#2.1 | done | MemoryOrder and MemScope (generated), the order validity tables as order_load_ok, order_store_ok, order_cas_failure_ok, order_fence_ok and order_check_*; fences and hints exist as no-ops (G8 for instructions) |
| std-sync-library#2.2 | subset | Atomic_<type> for the eight integer widths (load, store, swap, compare_exchange, compare_exchange_weak, fetch_add, fetch_sub, fetch_and, fetch_or, fetch_xor, fetch_nand, fetch_min, fetch_max, fetch_update, bit_set, bit_clear, bit_toggle, is_lock_free, into_inner; checked against 1440 awk oracle rows), AtomicBool, AtomicPtr; floats (G2f), 128 bit (G11), wait and notify (G8) are not provided |
| std-sync-library#2.3 | blocked-by-rung | ISA lowering reference (instruction selection, G8) |
| std-sync-library#2.4 | informative | compare_exchange loop patterns (usable with compare_exchange and fetch_update) |
| std-sync-library#2.5 | informative | memory order quick guide |
| std-sync-library#2.6 | informative | platform and numerics notes |
| std-sync-library#2.7 | blocked-by-rung | atomic pointer targets and `$vmem` tiers (G9) |
| std-sync-library#2.8 | blocked-by-rung | happens-before verification on native code (G8) |
| std-sync-library#3 | subset | lock-free structures: the bounded ring with sequence stamps (MpmcRing, model fuzzed); the other queues, deques and reclamation domains are blocked-by-rung G8 (they need atomic CAS to be meaningful) |
| std-sync-library#4 | blocked-by-rung | `$stmac` lifecycle models (G7); Once and Barrier implement their state machines |
| std-sync-library#5 | blocked-by-rung | channels, select, wait groups, worker pools (`$handle`, G8); only the capacity and error codes exist |
| std-sync-library#6 | subset | SpinLock, TicketLock, RwSpinLock, SeqLock, Once (state machine 0..3 with reentrancy and poison codes) are implemented; McsLock, StampedLock, OnceCell, LazyLock, Parker, Phaser, Exchanger, LongAdder are blocked-by-rung G8 (and G3a) |
| std-sync-library#7 | subset | CancelSource, child tokens, is_cancelled, throw_if_cancelled (CancelState); callbacks and `cancelled()` are G8; ThreadLocal and RoutineLocal are blocked-by-rung G8 |
| std-sync-library#8 | subset | CountingSemaphore (permits, overflow code), CountDownLatch, Barrier (arrival index, release, drop, reset, broken), SyncError with its 19 codes and legacy ids (generated, tested against the doc) |
| std-sync-library#8.1 | subset | barrier, semaphore and latch signatures in their non-blocking form |
| std-sync-library#8.2 | done | the error codes and legacy table |
| std-sync-library#8.3 | informative | memory ordering and parity |
| std-sync-library#8.4 | informative | platform notes |
| std-sync-library#8.5 | informative | performance notes |
| std-sync-library#8.6 | blocked-by-rung | deadlock and race diagnostics (G8) |
| std-sync-library#8.7 | informative | execution class summary |
| std-sync-library#8.8 | informative | determinism and numerics notes |
| std-sync-library#9 | blocked-by-rung | `$export` lists (G4a) and worked examples with `$handle` (G8); the facade uses `export: $all` |
| std-sync-library#10 | subset | tests: oracle table, state machine cases and the model fuzz of the ring; threaded stress needs G8 |
| std-sync-library#11 | informative | migration table |

## Name map: export symbols without a concrete declaration

Per width names are `Atomic_<type>_...` (AtomicU8, AtomicI8, AtomicU16, AtomicI16, AtomicU32, AtomicI32, AtomicU64, AtomicI64, AtomicUsize, AtomicIsize map to the eight widths); floats and 128 bit atomics (AtomicF32, AtomicF64, AtomicI128, AtomicU128) need G2f and G11. Blocked by a rung (G8 unless noted):
$state_bar_broken $state_bar_gathering $state_bar_tripped $state_chan_closed $state_chan_empty $state_chan_full $state_chan_readable $state_chan_writable $state_once_done $state_once_poisoned $state_once_running $state_once_uninit $state_pool_active $state_pool_idle $state_pool_stealing $state_pool_throttled AtomicF32 AtomicF64 AtomicFlag AtomicI128 AtomicI16 AtomicI32 AtomicI64 AtomicI8 AtomicIsize AtomicShared AtomicU128 AtomicU16 AtomicU32 AtomicU64 AtomicU8 AtomicUsize barrier_cycle_fsm BoundedChannel broadcast BroadcastChannel BroadcastReceiver BroadcastSender CachePadded CancelRegistration CancelSource CancelToken channel_bounded channel_coordination_fsm channel_priority channel_unbounded channel_unbuffered EpochDomain EpochGuard EpochHandle Exchanger HazardDomain HazardGuard kill_dependency LazyLock LongAdder McsGuard McsLock McsNode MpmcRingBuffer MpscQueue MsQueue OnceCell once_cell_fsm oneshot OneshotChannel OneshotReceiver OneshotSender Parker Phaser PoolStats PriorityChannel PrioritySender RcuCell RcuReadGuard ReadGuard Receiver RoutineLocal RoutineWaitGroup SelectMultiplexer SelectOutcome Sender SpinGuard SpscConsumer SpscProducer SpscRing Stamp StampedLock StealDeque StealResult ThreadLocal TicketGuard TrafficControllerBarrier TreiberStack UnboundedChannel UnbufferedChannel Unparker Unsent watch WatchChannel WatchReceiver WatchSender WeakSender worker_pool_coord_fsm WorkerPoolCoordinator WriteGuard 

The `$state_*` names are `$stmac` states (G7); the Once, barrier, channel and pool machines have no state structs here.

Renamed identifiers (owner decision): code names differ from the doc in one place where the permanent naming rule forces it; the table is in tests/stdlib/sync/RENAMES.md.

Generic Once, Guarded and float atomic models live in the separate module `sync_lazy` (level 8) so that sync stays level 1 for its many importers; real threads and memory orders stay blocked.
