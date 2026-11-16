# CONCURRENCY PRIMITIVES & LOCK-FREE ARCHITECTURE STANDARD LIBRARY SPECIFICATION ($std::sync)

- **NOTE**: This specification defines hardware atomic operations, memory orders and fences, lock-free queues/stacks/deques, safe memory reclamation (hazard pointers, epochs, RCU), spin/ticket/MCS locks, sequence locks, one-time cells, barriers/phasers/exchangers, channels (`$chan` backends, `oneshot`, `broadcast`, `watch`), cancellation tokens, per-routine/per-thread storage and striped counters for `$std::sync`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`$state_*`, E4001).
- **NOTE (execution classes)**: Every API below carries one of three classes. `COMPUTE`: pure-local, wait-free or lock-free instruction sequence on the caller (atomics, `try_*`, `unpark`, `is_*`); it never parks the caller. `ASYNC`: the call returns a `$handle[T]` (or is an `$async $fn`) and only parks the awaiting `$routine`/`$micro_routine`, never an OS `$thread`; completion arrives through `$intr`/`$intr_cycle` wake-ups. `SYNC-GATE`: only the minimal Vetra-internal/backend gates (here exclusively `$fence(..., MemScope::System)` that must drain a DMA/PCIe write queue, and the top-half wake-up publish of `Parker::unpark` from an ISR). There is **no** blocking-looking API in this library that is neither async nor a documented gate.
- **NOTE (scope split)**: `$std::sync` owns the lowest layer: atomics, orders, fences, lock-free structures, reclamation, spin/queue locks, cells, barriers, channels, cancellation, local storage. Blocking mutexes (`Mutex`, `RwLock`, `RecursiveMutex`), condition variables, `Thread`/`JThread`, futures and the C++20 `semaphore`/`latch`/`barrier` facades live in [`std-concurrency-library.md`](std-concurrency-library.md) and are layered on this document. `MemoryOrder` and `MemScope` are defined **here** and re-used there.
- **NOTE (see also, ring 0)**: the supervisor-side, strictly non-blocking subset (commit gates, dependency counters, bounded rings, bounded seqlocks, asynchronous grace periods, acknowledged IPI/TLB protocols, with the dunders each serves) is [`../systems/std-ring0-synchronizers-library.md`](../systems/std-ring0-synchronizers-library.md) (`$std::systems::supervisor_sync`); it re-uses `MemoryOrder`, `MemScope` and the lowering table 2.3 defined here and omits every waiting form.

---

## TABLE OF CONTENTS

1. Architecture & sub-namespace layout
2. Hardware atomics & memory ordering
3. Lock-free queues, stacks, deques & reclamation
4. State machine lifecycle model (`$stmac`)
5. Channels, select, wait groups & work-stealing pools
6. Spin locks, sequence locks, cells, parkers, phasers & exchangers
7. Cancellation tokens, memory scopes & routine/thread-local storage
8. Extended API reference: barriers, semaphores, errors, safety & parity
9. Export declarations & worked examples
10. Tests, benchmarks & verification guidance
11. Cross-language migration table

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::sync` provides high-concurrency synchronization primitives bound directly to hardware cache-coherence protocols (MESI/MOESI/MESIF; ARM CHI; CXL.cache where present):

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::sync::atomic`** | Hardware atomic primitives (`AtomicBool`, `AtomicU8..AtomicU128`, `AtomicI8..AtomicI128`, `AtomicUsize`, `AtomicIsize`, `AtomicF32`, `AtomicF64`, `AtomicPtr[T]`, CAS), `MemoryOrder`, `MemScope`, fences | `$vmem.$tier0_cache` (cache-line resident; pointer targets may be any tier, see Section 2.7) |
| **`$std::sync::lockfree`** | Lock-free MPMC/MPSC/SPSC queues, Treiber stack, Michael-Scott queue, Chase-Lev deque, hazard pointers, epoch reclamation, RCU cells | `$vmem.$tier0_cache` (headers/indices) + `$vmem.$tier2_dram` (slots) |
| **`$std::sync::barrier`** | Thread barriers, phasers, exchangers, counting semaphores, reader-writer spin locks | `$vmem.$tier0_cache` |
| **`$std::sync::channel`** | High-performance asynchronous bounded and unbounded channels, `oneshot`, `broadcast`, `watch` | `$vmem.$tier2_dram` |
| **`$std::sync::lock`** | `SpinLock`, `TicketLock`, `McsLock`, `RwSpinLock`, `SeqLock`, `StampedLock` | `$vmem.$tier0_cache` |
| **`$std::sync::cell`** | `OnceCell[T]`, `LazyLock[T]`, `Once`, `Parker`, `Exchanger[T]`, `LongAdder` | `$vmem.$tier0_cache` / `$tier2_dram` |
| **`$std::sync::cancel`** | `CancelSource`, `CancelToken` (the `GAP-SD-04` trailing-parameter convention) | `$vmem.$tier0_cache` |
| **`$std::sync::local`** | `RoutineLocal[T]`, `ThreadLocal[T]`, `$tls`/`$routine_local` storage classes | per-routine control block / per-thread TLS block |
| **`$std::sync::routine`** | Typed channel variants, `SelectMultiplexer`, `RoutineWaitGroup`, `WorkerPoolCoordinator` governed by `$traffic_controller` (`$tc`) | `$vmem.$tier2_dram` |

- **ISR Lock-Free Ring & Memory Barrier Bridge**: Top-half/bottom-half lock-free SPSC rings, `MemoryOrder` fences, and IRQ-safe spinlock critical sections integrate directly with `InterruptDisableGuard`, `SoftIrqDispatcher`, and `ThreadedIrqWorker` in [`$std::interrupts`](../systems/std-interrupts-library.md). An `SpscRing[T]` producer running in a top half performs no allocation and no `$await` (it is `COMPUTE`, `< 50 ns`).
- **Hyper-Async interplay**: `$routine` scheduling is cooperative inside a worker; a spin/ticket/MCS critical section MUST NOT contain `$await`, `$select` or `$yield` (compile error `E_CRITICAL_SECTION_SUSPEND`, `E3000`-range concurrency diagnostic, same rule as `dis-en intr` regions in [`conditional,control-and-loops.md`](../../conventions/conditional,control-and-loops.md)); blocking waits use the `ASYNC` forms of Sections 5/6/8.
- **Memory model**: all ordering statements follow the SC-DRF model of [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) Section 15 (`$fence`, `$compiler_fence`, happens-before axioms, cross-tier coherence axioms).

## 1.1 Progress Guarantees Used In This Document

| Guarantee | Definition | Structures here |
| :--- | :--- | :--- |
| **Wait-free** | every call finishes in a bounded number of its own steps regardless of other threads | atomics `load`/`store`/`fetch_*` (on targets with native RMW), `SpscRing`, `LongAdder::add`, `Parker::unpark`, `CancelToken::is_cancelled`, `SeqLock::read_optimistic` writer-free fast path |
| **Lock-free** | some call always finishes in a bounded number of system-wide steps (individual CAS loops may retry) | `MpmcRingBuffer` (per-slot sequence), `TreiberStack`, `MsQueue`, `MpscQueue` push side, `StealDeque::steal`, `HazardDomain::protect` |
| **Obstruction-free** | a call finishes if it runs in isolation | `SeqLock` reader (retries while a writer is active) |
| **Blocking (ASYNC)** | may park the awaiting routine until a peer acts; never parks an OS thread | channels, barriers, `OnceCell::get_or_init` losers, `Exchanger`, `Phaser` |

## 1.2 Cache-Line Rules

- `CACHE_LINE` is `64` bytes on x86-64 and most AArch64 cores; `128` on Apple M-series performance cores, `POWER10`, and adjacent-line-prefetch-sensitive Intel servers (the constant `$std::sync::CACHE_LINE_PAD` is `128` where the target description says so). Every hot atomic field (`head`, `tail`, `seq_version`, `_generation`, `_arrived`) is wrapped in `CachePadded[T]` (aligned and padded to `CACHE_LINE_PAD`), eliminating false sharing.
- `CachePadded[T]` is a plain `$struct` with `$align(CACHE_LINE_PAD)`; `size_of(CachePadded[AtomicU64]) == CACHE_LINE_PAD`.
- Producer-owned and consumer-owned indices never share a line (Lamport/Vyukov layouts below).

---

# 2. HARDWARE ATOMICS & MEMORY ORDERING ($std::sync::atomic)

## 2.1 `MemoryOrder`, `MemScope` and Fences

```vetra
$enum: MemoryOrder : uint8 {
    Relaxed = 0,   # atomicity only; no cross-thread ordering
    Consume = 1,   # specified as an ALIAS OF Acquire (see below); kept for source parity with C/C++
    Acquire = 2,
    Release = 3,
    AcqRel  = 4,
    SeqCst  = 5
}

$enum: MemScope : uint8 {
    Thread      = 0,   # ordering within one hardware thread (compiler fence only)
    ThreadGroup = 1,   # same core cluster / SMT siblings (default)
    Process     = 2,   # all cores of this process; MESI/MOESI coherent domain
    System      = 3    # cross-device: CPU <-> GPU <-> MPU <-> CXL; drains DMA/PCIe write queues
}

$fn:"memory_fence"(MemoryOrder order) -> $void;                       # == $fence(order, MemScope::ThreadGroup); COMPUTE
$fn:"fence_scoped"(MemoryOrder order, MemScope scope) -> $void;       # == $fence(order, scope); SYNC-GATE only for scope == System
$fn:"compiler_fence"(MemoryOrder order) -> $void;                     # == $compiler_fence(order); emits no CPU instruction
$fn:"spin_loop_hint"() -> $void;                                      # PAUSE (x86-64), YIELD (AArch64), `pause` hint (RISC-V Zihintpause)
$fn:"kill_dependency"[T](T value) -> T;                               # identity; ends a consume-style dependency chain (source parity only)
```

- **`Consume` is an alias of `Acquire`**: the language manual (Section 15.1, `GAP-CONV-14`) specifies `MemoryOrder::Consume` as an alias of `Acquire`, as every production compiler implements it and as C++26 deprecates `consume`. `AtomicXxx::load(MemoryOrder::Consume)` is accepted, emits an `Acquire` load, and raises the lint `L_MEMORY_ORDER_CONSUME` (warn). `kill_dependency` is therefore a no-op identity kept for porting C11/C++ code. The numeric value `1` is stable (ABI of persisted `MemoryOrder` fields) but `Consume` never changes code generation.
- **Valid combinations** (violations are compile errors `InvalidMemoryOrder`, `E3000`-range, `R2-A1-19`; a runtime-computed order that violates the table raises `ERR_SYNC_INVALID_ORDER` in `$dev` and is promoted to `SeqCst` in `$release`):

| Operation | Allowed orders | Rejected orders |
| :--- | :--- | :--- |
| `load`, `wait` | `Relaxed`, `Consume`, `Acquire`, `SeqCst` | `Release`, `AcqRel` |
| `store`, `notify_*` | `Relaxed`, `Release`, `SeqCst` | `Consume`, `Acquire`, `AcqRel` |
| RMW (`swap`, `fetch_*`, `compare_exchange` success) | all six | none |
| `compare_exchange` failure order | `Relaxed`, `Consume`, `Acquire`, `SeqCst`; must not be stronger than the success order (C++17 relaxation: allowed to equal or be weaker; `Release`/`AcqRel` never) | `Release`, `AcqRel`, anything stronger than success |
| fence | `Acquire`, `Release`, `AcqRel`, `SeqCst` | `Relaxed` (no-op, lint `L_EMPTY_FENCE`) |

## 2.2 Atomic Integer, Boolean and Floating-Point Types

All atomic types are `$struct`s wrapping a `$atomic[T]` field, naturally aligned to `size_of(T)` (16-byte types to 16). `T` is `bool`, `u8`/`i8`, `u16`/`i16`, `u32`/`i32`, `u64`/`i64`, `u128`/`i128`, `usize`/`isize`, `f32`/`f64`. Every operation takes an explicit `MemoryOrder`; there is no default (a defaulted `SeqCst` hides cost); the convenience methods `load_seqcst()` etc. are not provided.

```vetra
$struct: AtomicU64 {
    $field: $atomic[u64] value;
}

$impl: AtomicU64 {
    $fn:"new"(u64 initial) -> AtomicU64;                                                # COMPUTE, const-evaluable
    $fn:"load"(MemoryOrder order) -> u64;                                         # COMPUTE, wait-free
    $fn:"store"(u64 val, MemoryOrder order) -> $void;                             # COMPUTE, wait-free
    $fn:"swap"(u64 val, MemoryOrder order) -> u64;                                # COMPUTE; `xchg` / `swpal`
    $fn:"compare_exchange"(u64 expected, u64 desired, MemoryOrder success, MemoryOrder failure) -> Result[u64, u64];
    $fn:"compare_exchange_weak"(u64 expected, u64 desired, MemoryOrder success, MemoryOrder failure) -> Result[u64, u64];
    $fn:"fetch_add"(u64 delta, MemoryOrder order) -> u64;                         # returns previous; wraps on overflow (never UB)
    $fn:"fetch_sub"(u64 delta, MemoryOrder order) -> u64;
    $fn:"fetch_and"(u64 mask, MemoryOrder order) -> u64;
    $fn:"fetch_or"(u64 mask, MemoryOrder order) -> u64;
    $fn:"fetch_xor"(u64 mask, MemoryOrder order) -> u64;
    $fn:"fetch_nand"(u64 mask, MemoryOrder order) -> u64;
    $fn:"fetch_min"(u64 val, MemoryOrder order) -> u64;
    $fn:"fetch_max"(u64 val, MemoryOrder order) -> u64;
    $fn:"fetch_update"[F](MemoryOrder set_order, MemoryOrder fetch_order, F f) -> Result[u64, u64];   # CAS loop; f: u64 -> Option[u64]
    $fn:"bit_set"(u32 bit, MemoryOrder order) -> bool;                            # returns previous bit; `lock bts` / `ldset`
    $fn:"bit_clear"(u32 bit, MemoryOrder order) -> bool;
    $fn:"bit_toggle"(u32 bit, MemoryOrder order) -> bool;
    $fn:"wait"(u64 old, MemoryOrder order) -> $handle[$void];                     # ASYNC: parks the routine while value == old (futex-word backed)
    $fn:"notify_one"() -> $void;                                                    # COMPUTE: wakes one parked waiter
    $fn:"notify_all"() -> $void;
    $fn:"is_lock_free"() -> bool;                                                        # $comptime constant per target
    $fn:"into_inner"() -> u64;                                                       # consumes; no atomic access needed
    $fn:"get_mut"() -> &mut u64;                                                # exclusive access without atomics
}

```

- **Family**: `AtomicBool`, `AtomicU8`, `AtomicI8`, `AtomicU16`, `AtomicI16`, `AtomicU32`, `AtomicI32`, `AtomicI64`, `AtomicU128`, `AtomicI128`, `AtomicUsize`, `AtomicIsize` share exactly the method set above with `u64` replaced by the element type (signed variants use arithmetic `fetch_min`/`fetch_max`). `AtomicBool` additionally provides `fetch_not`, `fetch_and`, `fetch_or`, `fetch_xor`, `fetch_nand` on `bool` and drops arithmetic/bit-index methods. `AtomicF32`/`AtomicF64` provide `load`, `store`, `swap`, `compare_exchange(_weak)` (bitwise comparison of the IEEE-754 pattern: `+0.0 != -0.0`, `NaN` equal to the identical `NaN` payload), `fetch_add`, `fetch_sub`, `fetch_min`, `fetch_max` (CAS loop, `O(retries)`, lock-free; same semantics as C++20 `atomic<float>::fetch_add`; non-associative, so the result depends on interleaving: see determinism notes in Section 8.8).
- **`compare_exchange` result convention**: `Ok(previous)` when the exchange happened (`previous == expected`), `Err(actual)` otherwise. `compare_exchange_weak` may fail spuriously (LL/SC targets) and must be used in loops; `compare_exchange` never fails spuriously (on LL/SC targets it is a retry loop around the weak form).
- **`wait`/`notify`**: C++20 `atomic_wait` and Java `LockSupport`/`VarHandle` analogue. `wait` returns when `value != old` is observed after a wake; wake-ups may be spurious, callers loop. The waiter table is a hashed array of futex words (`$tier0_cache`), `O(1)` per operation; `notify_*` with no waiters costs one relaxed load (waiter-count check). Execution class: `wait` is `ASYNC` (`$await a.wait(old, MemoryOrder::Acquire)`), `notify_*` is `COMPUTE`.
- **Lock-freedom**: `is_lock_free()` is `$comptime`: `true` for 1/2/4/8-byte types on every 64-bit target; `AtomicU128`/`AtomicI128` are lock-free on x86-64 with `CMPXCHG16B` (`cpuid.01H:ECX.CX16`) and on AArch64 via `CASP` (LSE, `FEAT_LSE`) or `LDXP`/`STXP`; otherwise they use a sharded seqlock table (`64` shards keyed by address) and `is_lock_free()` is `false`. 128-bit `load` on x86-64 is implemented as `CMPXCHG16B` with equal compare/exchange values (it needs write permission to the page; read-only mappings fall back to the sharded path with `ERR_SYNC_UNSUPPORTED_WIDTH` surfaced only through `$dev` diagnostics).
- **Alignment**: misaligned atomic access is a compile error for statically known addresses and a `$panic` (`SIGBUS`-class trap bridged by `$std::errors::traps`) for dynamic ones; split-lock accesses (crossing a cache line) are **forbidden** (they cost ~1000 cycles on x86 and are traps on AArch64).
- **Overflow**: all `fetch_add`/`fetch_sub` wrap in two's complement in every profile (no `$panic`, no UB); use `fetch_update` with `checked_add` when saturation is wanted.

```vetra
$struct: AtomicPtr[T] {
    $field: $atomic[*mut T] _ptr;
}

$impl: AtomicPtr[T] {
    $fn:"new"(*mut T p) -> AtomicPtr[T];
    $fn:"null"() -> AtomicPtr[T];
    $fn:"load"(MemoryOrder order) -> *mut T;
    $fn:"store"(*mut T val, MemoryOrder order) -> $void;
    $fn:"swap"(*mut T val, MemoryOrder order) -> *mut T;
    $fn:"compare_exchange"(*mut T expected, *mut T desired, MemoryOrder success, MemoryOrder failure) -> Result[*mut T, *mut T];
    $fn:"compare_exchange_weak"(*mut T expected, *mut T desired, MemoryOrder success, MemoryOrder failure) -> Result[*mut T, *mut T];
    $fn:"fetch_update"[F](MemoryOrder set_order, MemoryOrder fetch_order, F f) -> Result[*mut T, *mut T];
    $fn:"fetch_byte_add"(usize offset, MemoryOrder order) -> *mut T;
    $fn:"fetch_byte_sub"(usize offset, MemoryOrder order) -> *mut T;
}

$struct: AtomicFlag {
    $field: $atomic[bool] flag;
}

$impl: AtomicFlag {
    $fn:"test_and_set"(MemoryOrder order) -> bool;     # C `atomic_flag_test_and_set`; always lock-free
    $fn:"clear"(MemoryOrder order) -> $void;
    $fn:"test"(MemoryOrder order) -> bool;             # C++20
}

$struct: CachePadded[T] {
    $field: T inner;
}
```

- **Tagged pointers / ABA**: `TaggedPtr[T]` packs `{ptr: *mut T, tag: u64}` into 128 bits and is manipulated through `AtomicU128` (`DCAS`); the tag increments on every successful swap. 48-bit pointer-bit stealing (low-bit tags) is allowed only with `$align >= 8` payloads and never with ARM `TBI`/`PAC` enabled (the compiler's pointer-authentication profile rejects it, `E5000`-range).

## 2.3 ISA Lowering Reference

| Operation | x86-64 | AArch64 (`FEAT_LSE`) | AArch64 (LL/SC) | RISC-V (A ext.) |
| :--- | :--- | :--- | :--- | :--- |
| `load(Relaxed)` | `mov` | `ldr` | `ldr` | `ld` |
| `load(Acquire)` | `mov` | `ldar` | `ldar` | `ld; fence r,rw` |
| `load(SeqCst)` | `mov` | `ldar` | `ldar` | `fence rw,rw; ld; fence r,rw` |
| `store(Relaxed)` | `mov` | `str` | `str` | `sd` |
| `store(Release)` | `mov` | `stlr` | `stlr` | `fence rw,w; sd` |
| `store(SeqCst)` | `xchg` (or `mov; mfence`) | `stlr` | `stlr` | `fence rw,w; sd; fence rw,rw` |
| `swap` | `xchg` | `swp{a,l,al}` | `ldaxr/stlxr` loop | `amoswap.{aq,rl,aqrl}` |
| `fetch_add` | `lock xadd` | `ldadd{a,l,al}` | `ldaxr; add; stlxr` loop | `amoadd` |
| `fetch_or/and/xor` | `lock or/and/xor` when result unused, else `cmpxchg` loop | `ldset`/`ldclr`/`ldeor` | LL/SC loop | `amoor/and/xor` |
| `fetch_min/max` | `cmpxchg` loop | `ldsmin`/`ldsmax`/`ldumin`/`ldumax` | LL/SC loop | `amomin/max[u]` |
| `compare_exchange` | `lock cmpxchg` | `cas{a,l,al}` | `ldaxr/stlxr` loop | `lr.{aq,rl}` / `sc` loop |
| `bit_set` | `lock bts` | `ldset` + test | LL/SC | `amoor` + test |
| 128-bit CAS | `lock cmpxchg16b` | `casp{a,l,al}` | `ldaxp/stlxp` loop | none (sharded fallback) |
| fence `Acquire` | none (compiler fence) | `dmb ishld` | `dmb ishld` | `fence r,rw` |
| fence `Release` | none (compiler fence) | `dmb ish` | `dmb ish` | `fence rw,w` |
| fence `SeqCst` | `mfence` | `dmb ish` | `dmb ish` | `fence rw,rw` |
| `$fence(.., System)` | `mfence` (+ `sfence` for write-combining/NT stores) | `dsb sy` | `dsb sy` | `fence iorw,iorw` |
| `spin_loop_hint` | `pause` | `yield` (or `isb` on cores where `yield` is a NOP) | `yield` | `pause` hint |

> **NOTE**: this table records the standard mappings used by mainstream C11/C++ compilers (Cambridge/`cl.cam.ac.uk` C/C++11 mappings, Linux `atomic_t` implementations). It is the reference design for the Vetra backends; `targets.md` owns the per-target truth and the audit wave must verify rows against the Intel SDM Vol. 2/3, Arm ARM `DDI 0487` (Chapters B2/C6) and the RISC-V unprivileged spec ch. 14 (Zalrsc/Zaamo) before release.

## 2.3.1 Compiled-Output Check of the Lowering Table

Method: the C11 operations of Section 2.3 (`atomic_load/store/fetch_add/exchange/compare_exchange_{strong,weak}`, `atomic_thread_fence`, `atomic_flag_*`, 32-bit `_Atomic int`) were compiled with `clang 21.1.8 -O2 -S` for `x86_64-linux-gnu`, `aarch64-linux-gnu` (`-march=armv8-a` = LL/SC, and `-march=armv8.1-a` = LSE) and `riscv64-linux-gnu -march=rv64gc` (assemble-only; none of the non-x86 code was run). x86-64 was additionally compiled with `gcc 15.2`. Result: every row of Section 2.3 for `load`, `store`, `swap`, `fetch_add`, `compare_exchange` matches; the refinements below are the facts a backend must follow.

| Operation (32-bit) | x86-64 | AArch64 LL/SC | AArch64 LSE | RV64GC |
| :--- | :--- | :--- | :--- | :--- |
| `load(SeqCst)` | `mov` | `ldar` | `ldar` | `fence rw,rw; lw; fence r,rw` |
| `store(SeqCst)` | `xchg` | `stlr` only (**no** trailing `dmb`) | `stlr` only | `fence rw,w; sw; fence rw,rw` |
| `fetch_add(Relaxed)` | `lock xadd` | `ldxr; add; stxr; cbnz` | `ldadd` | `amoadd.w` |
| `fetch_add(AcqRel)` and `(SeqCst)` | `lock xadd` | `ldaxr; add; stlxr; cbnz` | `ldaddal` | `amoadd.w.aqrl` |
| `swap(SeqCst)` | `xchg` | `ldaxr; stlxr` loop | `swpal` | `amoswap.w.aqrl` |
| `compare_exchange(AcqRel, Acquire)` | `lock cmpxchg` | `ldaxr; cmp; stlxr` loop, `clrex` on mismatch | `casal` | `lr.w.aq; ... sc.w.rl` loop |
| `compare_exchange_weak(Relaxed)` | `lock cmpxchg` | `ldxr; cmp; stxr` (no retry loop emitted: weak) | `cas` | `lr.w; ... sc.w` loop |
| fence `Acquire` | no instruction (compiler barrier only) | `dmb ishld` | `dmb ishld` | `fence r,rw` |
| fence `Release` | no instruction (compiler barrier only) | `dmb ish` | `dmb ish` | `fence rw,w` |
| fence `SeqCst` | `lock or $0,(%rsp)` (clang `-64(%rsp)`) | `dmb ish` | `dmb ish` | `fence rw,rw` |
| `atomic_flag` test-and-set(Acquire) | `xchg` (byte) | `ldaxrb; stxrb` loop | `swpab` | masked word `lr.w.aq; sc.w` loop (rv64gc has no byte AMO) |
| `atomic_flag` clear(Release) | `mov` | `stlrb` | `stlrb` | `fence rw,w; sb` |

Corrections to Section 2.3 and to common folklore, all from the output above:

- **x86-64 `SeqCst` fence is `lock or`, not `mfence`**: both `gcc 15.2` and `clang 21` emit a locked read-modify-write of a stack word (`lock orq $0,(%rsp)` / `lock orl $0,-64(%rsp)`); the table row "fence `SeqCst` = `mfence`" is only the portable spelling. `mfence` stays required for ordering non-temporal / write-combining stores (Section 2.6, `$fence(.., System)`). The `SeqCst` store is `xchg` (both compilers), never `mov; mfence`.
- **AArch64 `SeqCst` store is a single `stlr`** (RCsc `ldar`/`stlr` pairing makes it sequentially consistent); a store followed by `dmb ish` is a known-wrong (over-fenced) lowering.
- **x86-64 acquire/release fences emit nothing** (only a scheduling barrier; clang prints `#MEMBARRIER`).
- **`Relaxed` on LL/SC AArch64 uses `ldxr/stxr`; `AcqRel`/`SeqCst` use `ldaxr/stlxr`** (the `a`/`l` forms), as Section 2.3 states.
- A `load(Acquire)` on x86-64 and a `store(Release)` on x86-64 are plain `mov`: verified.

Not checked here (documentation only): `ldapr` RCpc selection, `casp`/`cmpxchg16b`, `FEAT_LSE2` unaligned atomics, RISC-V `Zabha` byte/halfword AMOs.

## 2.4 `compare_exchange` Loops: Canonical Patterns

```vetra
# Lock-free saturating increment: the CAS loop must re-read on failure and keep the work pure.
$fn:"saturating_inc"(&AtomicU32 counter, u32 limit) -> u32 {
    $var: u32 cur <- counter.load(MemoryOrder::Relaxed);
    while (true) {
        if (cur >= limit) { $ret cur; }
        match (counter.compare_exchange_weak(cur, cur + 1u, MemoryOrder::AcqRel, MemoryOrder::Relaxed)) {
            case Ok(prev):  { $ret prev; }
            case Err(seen): { cur <- seen; spin_loop_hint(); }
        }
    }
    $ret cur;
}

# Reference counting with the required orders (Boost.Atomic / Rust Arc pattern)
$fn:"release_ref"(&AtomicU64 strong) -> bool {
    if (strong.fetch_sub(1u, MemoryOrder::Release) == 1u) {
        memory_fence(MemoryOrder::Acquire);       # synchronises with every earlier Release decrement before the drop runs
        $ret true;                                # caller drops the payload
    }
    $ret false;
}
```

## 2.5 Memory-Order Quick Guide

- Use `Relaxed` for statistics counters, ID generators, and any atomic whose value does not publish other memory.
- Use `Release` store / `Acquire` load to publish a payload (flag + data pattern). `AcqRel` on RMW that both consumes and publishes (lock hand-off, refcount decrement).
- Use `SeqCst` only where a total order across **different** atomics matters (Dekker/Peterson-style flags, `IRIW`); on x86 a `SeqCst` **store** costs a full `xchg`/`mfence` (~20-30 cycles), loads are free; on ARM `ldar`/`stlr` pairs are sequentially consistent by construction (RCsc).
- The store-buffering test (`r1=0 && r2=0` forbidden) requires `SeqCst` on all four operations (litmus table in language reference Section 15.1).

## 2.6 Platform and Numerics Notes

- **x86-64 TSO**: every `load`/`store` is already acquire/release; only `SeqCst` stores and fences emit instructions; `Relaxed` must still be a compiler barrier-free atomic (the compiler may reorder `Relaxed` operations, the CPU will not). Non-temporal stores (`movnt*`) and write-combining memory are **not** ordered by TSO; use `$fence(Release, System)` (`sfence`).
- **AArch64 / RISC-V weak memory**: acquire/release require `ldar`/`stlr` (or fences) as in the table; `ldapr` (RCpc, `FEAT_LRCPC`) is used for `Acquire` loads of `AtomicPtr`/`consume`-like patterns when the target enables it (weaker than RCsc `ldar`, still correct for `Acquire`).
- **GPU / TPU**: device-side atomics (`atomicAdd`, `red.global.*`, HBM atomics) are exposed through `$std::gpu::atomic` with `MemScope::System`; host-side atomics on `$tier1_vram` mappings are legal only through BAR/UVM mappings that report atomic support (`ERR_SYNC_UNSUPPORTED_WIDTH` otherwise); TPU has no host-coherent atomics (use channels).
- **Determinism**: integer atomics are deterministic *per interleaving*; `AtomicF32/F64::fetch_add` is not associative, so parallel reductions that need bitwise reproducibility must use a fixed-shape tree (`$std::reduce::deterministic`) instead of a shared float atomic.
- **Persistent memory / `$tier5_storage`**: atomics on mapped storage give *visibility* ordering only; durability needs the strict durability fence (`clwb` + `sfence`, or the storage `fsync` gate), the single SYNC-GATE of that tier.

## 2.7 Atomic Pointer Targets and `$vmem` Tiers

An `AtomicPtr[T]` word lives in `$tier0_cache`/`$tier2_dram`; the pointee may live in any tier but the pointer carries its tier in the high address bits (256-bit address mode stores it in the page-table entry in `compact_64` mode). A pointer to `$tier4_zram` or `$tier5_storage` data must not be dereferenced after an `AtomicPtr::load` without holding a `HazardGuard`/`EpochGuard`, because the page-in path may relocate the backing page (`E8301`-class stale `__addr_ref_table__` entry otherwise).

## 2.8 The Happens-Before Contract in Practice, Compiler Lowering Rule and Native Verification

This section restates the memory-model chapter of [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) 15.1 in the form a library author needs, ties each order to the lowering the compiler must emit, and records what was verified by running code. It adds no new order and no new error code (`InvalidMemoryOrder`, `ERR_SYNC_INVALID_ORDER` and `L_MEMORY_ORDER_CONSUME` of 2.1 are reused).

**What each order promises (and what it does not).**

| Order | Promise | Not promised | Typical use |
| :--- | :--- | :--- | :--- |
| `Relaxed` | the operation is atomic (no torn value) and every atomic location has one total *modification order* seen consistently by all threads (per-location coherence: CoRR, CoWR, CoRW, CoWW hold for every order) | any order between two different locations; being a compiler barrier on any target (the compiler may reorder `Relaxed` operations even on x86-64; the CPU will not reorder most of them) | statistics, ID generators, the offset word of a bump arena |
| `Acquire` (load, or RMW read half) | later reads and writes of the thread are not moved before it; if it reads the value written by a `Release` (or stronger) store/RMW, that store **synchronizes-with** it and everything sequenced before the store is visible after the load | anything about a load that reads an older value: no edge is formed unless the value read is the released one (or a later value of its release sequence: a chain of RMWs) | lock acquire, flag poll, reading a published pointer |
| `Release` (store, or RMW write half) | earlier reads and writes of the thread are not moved after it | ordering of the store relative to *later* operations of the thread (a later load may complete before the store is visible: this is the store-buffering window) | lock release, publishing a buffer |
| `AcqRel` (RMW only) | both halves on one atomic step | total order across variables | refcount decrement, hand-off |
| `SeqCst` | all `SeqCst` operations (including `SeqCst` fences) appear in one global order consistent with every thread's program order; this is the only order that forbids the store-buffering outcome | nothing for operations of weaker order on the same variable: mixing orders on one variable removes the global-order guarantee for the weaker operations, so a variable is either used with `SeqCst` everywhere or never | Dekker/Peterson flags, `IRIW` |
| `Consume` | none beyond `Acquire`: alias (2.1) | dependency-only ordering | source parity only |

- **Release sequence**: a `Release` store `W` followed by RMWs by other threads on the same location keeps synchronizing readers of any value in that chain with `W` (this is why a reference-count decrement chain needs only `Release` per decrement and one `Acquire` fence before the drop, 2.4).
- **Fences**: `fence(Release)` before a `Relaxed` store behaves like a `Release` store; `fence(Acquire)` after a `Relaxed` load behaves like an `Acquire` load; `fence(SeqCst)` orders store-then-load pairs across variables. A fence needs an atomic access on each side to form an edge; a fence alone synchronizes nothing.
- **x86-64 (TSO)**: only the store-then-load pair may be reordered by the hardware (the store buffer); loads are not reordered with older loads, stores not with older stores, stores not with older loads. Hence `Acquire`, `Release` and `AcqRel` need no instruction on x86-64, a `SeqCst` store needs a locked instruction (`xchg`), and a `SeqCst` load is a plain `mov`. All RMWs and `xchg` are full barriers. This is a property of the hardware only: the compiler still treats the orders as written.
- **Never mix with plain access**: a non-atomic location is protected only when every conflicting pair is ordered by happens-before; the compiler reports provable violations as `DataRaceViolation` (`E3000`-range, `R2-A1-19`).
- **ABA and width**: a CAS on a pointer or an index compares values, not histories; a node popped and re-pushed at the same address passes the compare. Remedies in order of preference: a monotonic offset that is never reused between resets (the bump arena: no ABA while no `reset` runs concurrently), a generation counter packed next to the value (`cmpxchg16b` / `casp` tagged heads, 3.3), hazard pointers or epochs (3.5).
- **Alignment**: an atomic access is atomic only if the location is naturally aligned and does not straddle a cache line (a cache-line-split `lock` operation on x86-64 is still atomic but takes a bus lock that stalls every core; Linux can fault or throttle it with `split_lock_detect`; `FEAT_LSE2` on AArch64 relaxes this only inside a 16-byte granule; a misaligned `cmpxchg16b` faults with `#GP`).

**Compiler lowering rule.** The compiler lowers every atomic operation by the table of 2.3, which is the library statement of `compilation-engine.md` 5.7 (x86-64), 6.7 (AArch64) and `language-keywords-and-state-machines-reference.md` 15.1.2: the key is *(operation, order constant, target feature set)*. (1) The order argument must be a compile-time constant after inlining; a runtime-computed order is checked in `$dev` (`ERR_SYNC_INVALID_ORDER`) and promoted to `SeqCst` in `$release` (2.1). (2) The lowering is never weaker than the table; the compiler may only strengthen where the target has no cheaper correct form (`Consume` becomes `Acquire`; an `Acquire` load uses `ldapr` only when the target enables `FEAT_LRCPC`). (3) LSE forms (`cas*`, `ldadd*`, `swp*`) are selected by target feature or by the outline-atomics helpers; without them the `ldxr`/`stxr` loops of 2.3 are emitted, with `clrex` on the exit paths that leave a reservation open. (4) A `compare_exchange_weak` in a loop lowers to a single `ldxr`/`stxr` attempt inside the user's loop on LL/SC targets; `_strong` adds the retry loop. (5) `$fence` lowers by scope (2.1); `Release`/`Acquire` fences are compiler barriers only on x86-64. (6) RISC-V uses the fence-based sequences of 2.3 until `R5-MEM-03` fixes the `.aqrl` alternative.

**Native verification (x86-64, executed).** The two canonical litmus tests were run on two real threads (blocks 6.19 of the x86-64 group-E table, 20 million message-passing rounds and 8 million store-buffering rounds per variant over four runs):

| Test | Plain `mov` store/load | `xchg` store | `mov` + `mfence` |
| :--- | :--- | :--- | :--- |
| MP: `flag` seen but payload stale | 0 in 20,000,000 rounds | n/a | n/a |
| SB: `r0 = r1 = 0` | observed: 208, 1017, 472 and 2695 in four runs of 2,000,000 rounds | 0 in 8,000,000 | 0 in 8,000,000 |

So `Acquire`/`Release` message passing holds on this hardware at no cost, and a `SeqCst` store lowered to a plain `mov` would be wrong (the outcome the model forbids is observable about once per 750 to 9,600 rounds). The same blocks give the spin-lock and futex-mutex costs of 5.15 and 6.20 (uncontended pair about 18 ns, four contending threads about 56 to 68 ns per pair for the mutex and 77 to 83 ns for a test-and-test-and-set spin lock on this 6-vCPU VM; the library keeps the bounded-spin-then-park policy of the execution engine). **Not verified**: the weak-memory targets. The AArch64 and RISC-V sequences are compiler output assembled only; a Relaxed message-passing test that *does* show violations on real AArch64 hardware is the missing positive control and must run before the audit wave signs the table.

**Corrections to the circulating C11 tables** (found when the lowering table of a reviewed source text was compared with compiler output and the manuals): `SeqCst` loads are not fenced on x86-64 (plain `mov`) and neither loads nor stores need `dmb` on AArch64 (`ldar`/`stlr` are RCsc); the x86-64 `SeqCst` fence is a locked stack OR (2.3.1), not necessarily `mfence`; an `acq_rel` RMW is `ldaxr`/`stlxr` (or `ldaddal`/`casal`), not a pair of `ldar`/`stlr`; `memory_order_consume` is `Acquire` on every compiler; a lock-free CAS loop is lock-free, not wait-free; and a spin lock that loops on `xchg` without a read-only wait and `spin_loop_hint` hammers the line (the TATAS form of 6.20 is the minimum).

> **PENDING CONVENTION (R5-MEM-03)**: the RISC-V `SeqCst` mapping (fence-based sequences versus `.aqrl` AMOs and `lr.aq`/`sc.rl`) is not fixed for the extra RISC-V target; `compilation-engine.md` has no RISC-V atomic lowering section and `targets.md` (read only here) does not list the target. Until chosen, 2.3 records the fence-based mapping emitted by clang 21 and GCC.

---

# 3. LOCK-FREE QUEUES, STACKS, DEQUES & RECLAMATION ($std::sync::lockfree)

## 3.1 `MpmcRingBuffer[T]` (bounded, Vyukov sequence-stamped)

Cacheline-padded, multi-producer multi-consumer ring buffer eliminating false sharing. Capacity is rounded up to a power of two `>= 2`. Each slot holds `{seq: AtomicU64, value: MaybeUninit[T]}`; `enqueue_pos`/`dequeue_pos` live on separate padded lines.

```vetra
$class: "MpmcRingBuffer"[T] {
    $field: u64 capacity;
    $field: u64 mask;
    $field: $buf[u8] storage;                    # capacity * (slot header + T)
    $field: CachePadded[AtomicU64] head;         # dequeue position
    $field: CachePadded[AtomicU64] tail;         # enqueue position

    $fn:"new"(u64 requested_capacity) -> Result[MpmcRingBuffer[T], SyncError];   # ERR_SYNC_INVALID_PARTY_COUNT never; ERR_SYNC_UNSUPPORTED_WIDTH when capacity > 2^31
    $fn:"push"(T item) -> bool;           # COMPUTE, lock-free; false = full (the item is consumed: use try_push to get it back)
    $fn:"try_push"(T item) -> Result[$void, Unsent[T]];   # returns the item on Full
    $fn:"pop"() -> Option[T];               # COMPUTE, lock-free; None = empty
    $fn:"is_empty"() -> bool;               # approximate under concurrency
    $fn:"len"() -> u64;                     # approximate, never exceeds capacity
    $fn:"capacity"() -> u64;
}

$struct: Unsent[T] {
    $field: T value;                             # the rejected value is handed back, never dropped silently
    $field: SyncError reason;
}
```

- **Algorithm (enqueue)**: `pos <- tail.load(Relaxed)`; loop: `cell <- slot[pos & mask]`; `seq <- cell.seq.load(Acquire)`; `dif <- seq - pos` (signed): `dif == 0` -> try `tail.compare_exchange_weak(pos, pos+1, Relaxed, Relaxed)` then write `value` and `cell.seq.store(pos+1, Release)`; `dif < 0` -> full; `dif > 0` -> `pos <- tail.load(Relaxed)`. **Dequeue** mirrors with `seq == pos+1` and publishes `cell.seq.store(pos + mask + 1, Release)`.
- **Complexity**: `O(1)` expected per operation, lock-free, `2` cache-line transfers per uncontended operation; throughput scales to about the memory-system limit (`~50-120 M ops/s` on a 16-core x86-64 with 8-byte payloads; benchmark in Section 10).
- **Memory**: `capacity * (8 + size_of(T) rounded to 8)` bytes in `$tier2_dram` plus `2 * CACHE_LINE_PAD` for indices; slot array is `$align(CACHE_LINE_PAD)`.
- **ABA/safety**: sequence stamps (monotonic `u64`, wrap after `1.8e19` operations) make slot reuse ABA-safe; no reclamation needed.
- **Drop**: remaining items are dropped in FIFO order on `$drop`.

## 3.2 `SpscRing[T]`, `MpscQueue[T]` (wait-free / intrusive)

```vetra
$class: "SpscRing"[T] {
    $field: u64 capacity;
    $field: CachePadded[AtomicU64] head;         # consumer-owned; cached copy kept by producer
    $field: CachePadded[AtomicU64] tail;         # producer-owned; cached copy kept by consumer
    $field: $buf[u8] storage;

    $fn:"new"(u64 requested_capacity) -> Result[SpscRing[T], SyncError];
    $fn:"split"() -> (SpscProducer[T], SpscConsumer[T]);       # endpoints are Send, not Sync: single producer/consumer by construction
}

$impl: SpscProducer[T] {
    $fn:"push"(T item) -> Result[$void, Unsent[T]];      # COMPUTE, wait-free; ISR-safe
    $fn:"free_slots"() -> u64;
}
$impl: SpscConsumer[T] {
    $fn:"pop"() -> Option[T];                              # COMPUTE, wait-free
    $fn:"peek"() -> Option[&T];
    $fn:"pop_batch"(&mut $buf[T] out, u64 max) -> u64;   # one acquire load per batch
}

$class: "MpscQueue"[T] {
    $field: CachePadded[AtomicPtr[MpscNode[T]]] head;   # producers swap here (wait-free push)
    $field: MpscNode[T] stub;
    $field: *mut MpscNode[T] tail;                       # consumer-private

    $fn:"new"() -> MpscQueue[T];
    $fn:"push"(T item) -> $void;                  # COMPUTE, wait-free (one `swap` + one release store); allocates one node from `$std::mem` slab
    $fn:"pop"() -> Result[Option[T], SyncError];# ERR_SYNC_INCONSISTENT when a producer is mid-push (queue "inconsistent" window); retry
}
```

- **`SpscRing`** is Lamport's queue with cached opposite index (the producer re-reads `head` only when its cached value says "full"): `1` cache-line transfer per `capacity` operations in steady state; wait-free on both sides; ideal for ISR top half -> bottom half hand-off ([`std-interrupts-library.md`](../systems/std-interrupts-library.md)) and `$pl` stage latches.
- **`MpscQueue`** is Vyukov's intrusive MPSC list: `push` is one `swap` on `head` then one `Release` store of `prev.next`; between the two the consumer can observe an *inconsistent* queue (`pop` reports `ERR_SYNC_INCONSISTENT`); it never loses items. Used for `$tc` wake lists and actor mailboxes.

## 3.3 `TreiberStack[T]`, `MsQueue[T]`

```vetra
$class: "TreiberStack"[T] {
    $field: AtomicU128 head;                     # {ptr, tag}: DCAS defeats ABA without reclamation of the node address
    $fn:"new"() -> TreiberStack[T];
    $fn:"push"(T item) -> $void;          # COMPUTE, lock-free
    $fn:"pop"() -> Option[T];               # COMPUTE, lock-free
    $fn:"is_empty"() -> bool;
}

$class: "MsQueue"[T] {                           # Michael-Scott two-lock-free queue, nodes protected by an EpochDomain
    $field: AtomicPtr[MsNode[T]] head;
    $field: AtomicPtr[MsNode[T]] tail;
    $field: Shared[EpochDomain] domain;
    $fn:"new"(Shared[EpochDomain] domain) -> MsQueue[T];
    $fn:"push"(T item) -> $void;          # COMPUTE, lock-free; helps advance a lagging tail
    $fn:"pop"() -> Option[T];               # COMPUTE, lock-free
}
```

- When `AtomicU128` is not lock-free (Section 2.2) `TreiberStack` falls back to hazard-pointer protection and `is_lock_free()` on the stack reports `false` at `$comptime`.

## 3.4 Chase-Lev Work-Stealing Deque (`StealDeque[T]`)

```vetra
$class: "StealDeque"[T] {
    $field: CachePadded[AtomicI64] top;          # thieves CAS here
    $field: CachePadded[AtomicI64] bottom;       # owner only
    $field: AtomicPtr[DequeBuffer[T]] buffer;    # grows by doubling; old buffers retired through an EpochDomain

    $fn:"new"(u64 initial_capacity) -> StealDeque[T];
    $fn:"push"(T item) -> $void;          # OWNER ONLY; COMPUTE, wait-free apart from growth
    $fn:"pop"() -> Option[T];               # OWNER ONLY; LIFO end; one `SeqCst` fence on the last-element race
    $fn:"steal"() -> StealResult[T];        # any thread; FIFO end; lock-free
    $fn:"len"() -> u64;                     # approximate
}

$enum: StealResult[T] {
    Empty,
    Retry,                                       # lost a CAS race; caller may immediately retry or try another victim
    Success(T)
}
```

- Memory orders follow Le, Pop, Cohen, Nardelli (PPoPP 2013): `steal` loads `top` (`Acquire`), a `SeqCst` fence, loads `bottom` (`Acquire`), then CAS on `top` (`SeqCst`); `pop` decrements `bottom`, `SeqCst` fence, then reads `top`. This is the H-T-W-R scheduler's per-worker `$micro_routine` run queue.
- Growth doubles the circular buffer; the old buffer is retired via the owner's `EpochGuard` and freed after all thieves unpin.

## 3.5 Safe Memory Reclamation

Lock-free structures must not free a node another thread may still dereference. Three schemes are provided; choose per structure:

| Scheme | Cost per access | Reclamation latency | Unbounded garbage if a reader stalls? | Used by |
| :--- | :--- | :--- | :--- | :--- |
| **Hazard pointers** (`HazardDomain`) | `1` store + `1` `SeqCst` fence + `1` reload per protected pointer | bounded: `O(H*N)` unreclaimed nodes (H slots per worker, N workers) | **No** (wait-free bound) | `TreiberStack` fallback, small structures, ISR-adjacent code |
| **Epoch-based** (`EpochDomain`) | `1` load + `1` store + `1` fence per pin (amortised over many accesses) | two epochs (`>= 2` quiescent advances) | **Yes** (a pinned but stalled thread blocks reclamation; `EpochGuard` is therefore cooperative-yield aware) | `MsQueue`, `StealDeque` buffers, `RcuCell` |
| **RCU / grace periods** (`RcuCell`) | readers: `0` instructions beyond an acquire load | one grace period (all readers quiescent) | reader-bounded | read-mostly config/routing tables |

```vetra
$class: "HazardDomain" {
    $field: u32 max_hazards_per_worker;
    $fn:"new"(u32 slots_per_worker, u32 max_workers) -> Result[HazardDomain, SyncError];
    $fn:"protect_ptr"(*const void ptr) -> Result[u64, SyncError];     # slot index; ERR_SYNC_HAZARD_EXHAUSTED when the worker's K slots are full
    $fn:"protect"[T](&AtomicPtr[T] src) -> Result[HazardGuard[T], SyncError];   # load-publish-validate loop, lock-free
    $fn:"clear"(u64 slot) -> $void;
    $fn:"retire_ptr"(*mut void ptr, $fn(*mut void) -> $void deleter) -> $void;
    $fn:"scan_and_reclaim"() -> u64;                                     # returns number of nodes freed
    $fn:"pending"() -> u64;
}

$struct: HazardGuard[T] {
    $field: *mut T ptr;
    $field: u64 slot;
    $fn:"get"() -> *mut T;
}
```

- **Protect protocol**: `loop { p <- src.load(Acquire); slot.store(p, Release); fence(SeqCst); if src.load(Acquire) == p { break } }`. The fence orders the hazard publication before the validation re-read (the classic Michael 2004 requirement; on x86 it is an `mfence`/`xchg`, ~20 cycles; asymmetric-fence optimisation via `membarrier(2)` on the reclaimer side is used on Linux).
- **Reclamation**: a retired node goes to a worker-local list; when `len >= R = 2 * H * N` (H slots, N workers) `scan_and_reclaim` snapshots all hazard slots into a sorted array and frees every retired node not present: `O(R log(H*N))`, amortised `O(1)` per retire.
- `HazardGuard::drop` clears the slot (release store).

```vetra
$class: "EpochDomain" {
    $fn:"new"() -> EpochDomain;
    $fn:"register"() -> EpochHandle;                     # per worker; cheap, cached in the routine control block
    $fn:"collect"() -> u64;                              # advance the global epoch if all pinned workers observed it; returns bytes freed
}

$impl: EpochHandle {
    $fn:"pin"() -> EpochGuard;                           # COMPUTE: local epoch <- global epoch (1 load, 1 store, 1 SeqCst fence on the first pin of a nesting)
    $fn:"is_pinned"() -> bool;
}

$impl: EpochGuard {
    $fn:"defer"[F](F destroy) -> $void;                # runs destroy after two epochs; F: FnOnce() -> $void + Send
    $fn:"defer_destroy"[T](*mut T ptr) -> $void;
    $fn:"flush"() -> $void;                              # push local garbage to the global queue
    $fn:"repin"() -> $void;                          # re-observe the global epoch (long loops)
}
```

- **Rule**: an `EpochGuard` must not live across an `$await`/`$yield` unless the structure is declared `@epoch_yield_safe` (the guard then unpins at the suspension point and the routine re-pins on resume; pointers loaded before the suspension are invalidated). Violations are linted `L_EPOCH_ACROSS_AWAIT` (warn in `$dev`, deny in `$release`).
- **Bound**: with `K` workers each retiring at rate `r` and a pin duration `<= d`, unreclaimed garbage is `O(K * r * d)`.

```vetra
$class: "RcuCell"[T] {
    $field: AtomicPtr[RcuBox[T]] current;
    $fn:"new"(T initial) -> RcuCell[T];
    $fn:"read"() -> RcuReadGuard[T];                     # COMPUTE, wait-free: acquire load + reader-section registration (no writes to shared lines)
    $fn:"update"[F](F f) -> $handle[$void];            # ASYNC: copy-update-publish, then waits one grace period before freeing the old value
    $fn:"replace"(T next) -> $handle[$void];
    $fn:"synchronize"() -> $handle[$void];               # ASYNC: completes when all pre-existing readers are quiescent
}

$class: "AtomicShared"[T] {                                   # ArcSwap analogue
    $fn:"new"(Shared[T] initial) -> AtomicShared[T];
    $fn:"load"() -> Shared[T];                           # lock-free; hazard-slot protected increment of the strong count
    $fn:"store"(Shared[T] v) -> $void;
    $fn:"swap"(Shared[T] v) -> Shared[T];
    $fn:"compare_and_swap"(&Shared[T] current, Shared[T] next) -> Result[Shared[T], Shared[T]];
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

    $transition: ($from <- &$state_chan_empty, $to <- &$state_chan_closed, $guard <- (channel_shutdown == true)) {
        $current_state <- &$state_chan_closed;
    }

    $transition: ($from <- &$state_chan_writable, $to <- &$state_chan_closed, $guard <- (channel_shutdown == true)) {
        $current_state <- &$state_chan_closed;
    }

    $transition: ($from <- &$state_chan_full, $to <- &$state_chan_closed, $guard <- (channel_shutdown == true)) {
        $current_state <- &$state_chan_closed;
    }
}
```

- **Close semantics**: `close()` is idempotent; buffered items remain receivable (`CHANNEL_CLOSED` still drains), new sends fail with `ERR_SYNC_CHANNEL_CLOSED`, and every parked sender/receiver is woken with that error (drained receivers get `ERR_SYNC_DISCONNECTED`). Dropping the last `Sender` closes; dropping the last `Receiver` closes and drops buffered items.

## 4.1 Barrier Cycle FSM (`barrier_cycle_fsm`)

```vetra
$struct: $state_bar_gathering { $id: 0; $name: "BARRIER_GATHERING"; $arrived: uint64; }
$struct: $state_bar_tripped   { $id: 1; $name: "BARRIER_TRIPPED";   $generation: uint64; }
$struct: $state_bar_broken    { $id: 2; $name: "BARRIER_BROKEN";    $cause: uint16; }

$stmac: ($name <- "barrier_cycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_bar_gathering;

    $transition: ($from <- &$state_bar_gathering, $to <- &$state_bar_tripped, $guard <- (arrived == party_count)) {
        $current_state <- &$state_bar_tripped;
    }
    $transition: ($from <- &$state_bar_tripped, $to <- &$state_bar_gathering, $guard <- (leader_action_done == true)) {
        $current_state <- &$state_bar_gathering;
    }
    $transition: ($from <- &$state_bar_gathering, $to <- &$state_bar_broken, $guard <- (timeout_or_cancel_or_reset == true)) {
        $current_state <- &$state_bar_broken;
    }
}
```

## 4.2 Once-Cell FSM (`once_cell_fsm`)

```vetra
$struct: $state_once_uninit    { $id: 0; $name: "ONCE_UNINIT"; }
$struct: $state_once_running   { $id: 1; $name: "ONCE_RUNNING"; $initialiser_routine: uint64; }
$struct: $state_once_done      { $id: 2; $name: "ONCE_DONE"; }
$struct: $state_once_poisoned  { $id: 3; $name: "ONCE_POISONED"; }

$stmac: ($name <- "once_cell_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_once_uninit;

    $transition: ($from <- &$state_once_uninit, $to <- &$state_once_running, $guard <- (cas_won == true)) {
        $current_state <- &$state_once_running;
    }
    $transition: ($from <- &$state_once_running, $to <- &$state_once_done, $guard <- (init_returned == true)) {
        $current_state <- &$state_once_done;
    }
    $transition: ($from <- &$state_once_running, $to <- &$state_once_uninit, $guard <- (init_panicked == true && cell_is_retryable == true)) {
        $current_state <- &$state_once_uninit;
    }
    $transition: ($from <- &$state_once_running, $to <- &$state_once_poisoned, $guard <- (init_panicked == true && cell_is_retryable == false)) {
        $current_state <- &$state_once_poisoned;
    }
}
```

---

# 5. CHANNELS, SELECT, WAIT GROUPS & WORK-STEALING POOLS (`$std::sync::routine`, `$std::sync::channel`)

Extends `$std::sync` with Go-inspired routine synchronization and lock-free multi-worker scheduling primitives governed by `$traffic_controller` (`$tc`):

## 5.1 Typed Channel Variants, Multiplexer & WaitGroup

| Primitive | Backing Mechanism | Scheduling & Blocking Behavior |
| :--- | :--- | :--- |
| **`UnbufferedChannel[T]`** | Direct sender-to-receiver rendezvous slot | Synchronous handoff in the data sense (value moves when both sides are present); `send`/`recv` are `ASYNC` and park the calling `$routine` / `$micro_routine`, never an OS `$thread`. |
| **`BoundedChannel[T]`** | Sequence-stamped Vyukov MPMC `$chan_ring` | Lock-free CAS enqueue/dequeue; injects `$tc` backpressure at `$high_watermark`; `send` parks only when full. |
| **`UnboundedChannel[T]`** | Segmented linked list of 4096-slot blocks (`MpscQueue` per segment) | `send` is `COMPUTE` (never parks; allocates a segment per 4096 items from the `$tier2_dram` slab); memory is the only limit (`ERR_SYNC_CHANNEL_FULL` is never raised; allocation failure is `BadAlloc`). |
| **`PriorityChannel[T]`** | 3-tier `$p0/$p1/$p2` lock-free lanes | Ensures `$nano_routine` (`$p0`) bypasses bulk `$routine` traffic; receivers drain `$p0` before `$p1` before `$p2` with an aging counter (`1 : 8 : 64`) so `$p2` cannot starve. |
| **`OneshotChannel[T]`** | single atomic slot + waiter | exactly one `send`; receiver completes once; sender drop yields `ERR_SYNC_DISCONNECTED` to the receiver. |
| **`BroadcastChannel[T]`** | ring of `cap` slots with per-receiver cursor (`T: Clone`) | every receiver observes every message; slow receivers skip with `ERR_SYNC_LAGGED(skipped)`. |
| **`WatchChannel[T]`** | `{version: AtomicU64, value: RcuCell[T]}` | receivers observe only the latest value; `changed()` completes when `version` advances. |
| **`SelectMultiplexer`** | Randomized fair-poll over channel wait descriptors | Powers `$select` across heterogeneous send/recv/`$timeout` arms. |
| **`RoutineWaitGroup`** | Cache-padded atomic counter + parked routine queue | Zero-OS-block barrier coordinating massive fan-out `$worker_pool` batches. |
| **`WorkerPoolCoordinator`** | H-T-W-R Chase-Lev thief + `$tc` watermark engine | Balances `$routine`, `$micro_routine`, and `$nano_routine` across SMT siblings. |

## 5.2 Endpoint API (`Sender[T]`, `Receiver[T]`) and Constructors

```vetra
$fn:"channel_unbuffered"[T]() -> (Sender[T], Receiver[T]);
$fn:"channel_bounded"[T](u64 capacity) -> Result[(Sender[T], Receiver[T]), SyncError];   # capacity >= 1 (0 means unbuffered)
$fn:"channel_unbounded"[T]() -> (Sender[T], Receiver[T]);
$fn:"channel_priority"[T]() -> (PrioritySender[T], Receiver[T]);
$fn:"oneshot"[T]() -> (OneshotSender[T], OneshotReceiver[T]);
$fn:"broadcast"[T: Clone](u64 capacity) -> Result[(BroadcastSender[T], BroadcastReceiver[T]), SyncError];
$fn:"watch"[T](T initial) -> (WatchSender[T], WatchReceiver[T]);

$impl: Sender[T] {
    $fn:"send"(T value, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, Unsent[T]]];   # ASYNC
    $fn:"try_send"(T value) -> Result[$void, Unsent[T]];       # COMPUTE; reason is ERR_SYNC_CHANNEL_FULL or ERR_SYNC_CHANNEL_CLOSED
    $fn:"close"() -> $void;                                       # COMPUTE, idempotent
    $fn:"is_closed"() -> bool;
    $fn:"len"() -> u64;
    $fn:"capacity"() -> Option[u64];                              # None for unbounded
    $fn:"clone"() -> Sender[T];                                   # MPMC: senders are cheap `Shared` handles
    $fn:"downgrade"() -> WeakSender[T];                           # does not keep the channel open
}

$impl: Receiver[T] {
    $fn:"recv"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, SyncError]];   # ASYNC
    $fn:"try_recv"() -> Result[T, SyncError];                     # COMPUTE; ERR_SYNC_CHANNEL_EMPTY or ERR_SYNC_DISCONNECTED
    $fn:"recv_batch"(&mut $buf[T] out, u64 max, Option[Deadline] deadline <- Option::None) -> $handle[Result[u64, SyncError]];   # ASYNC; drains up to max items in one wake-up
    $fn:"iter"() -> $iter[T];                                     # blocking-style iteration via `$await` inside an $async consumer: ends on ERR_SYNC_DISCONNECTED
    $fn:"close"() -> $void;
    $fn:"len"() -> u64;
    $fn:"clone"() -> Receiver[T];                                 # work-sharing consumers; each item delivered to exactly one receiver
}
```

- **Return-the-value rule**: a failed send never drops the payload; `Unsent[T].value` carries it back (Rust `SendError(T)`, Java `BlockingQueue.offer` boolean + caller keeps the reference).
- **Fairness**: parked senders and receivers are queued FIFO per channel; `send`/`recv` wake exactly one peer; `$select` among several ready arms picks uniformly at random (xoshiro seeded per routine; `--sched-fuzz` makes it deterministic).
- **Ordering**: per-sender FIFO is guaranteed; across senders the order is the linearisation order of the enqueue CAS; a single `Receiver` observes a total order consistent with it.
- **Happens-before** (language reference Section 15.1, axiom 3): `send(m)` happens-before the matching `recv` returning `m`; for a channel of capacity `C` the `k`-th receive happens-before the `(k+C)`-th send completes; `close()` happens-before every `recv` that returns `ERR_SYNC_DISCONNECTED`.
- **Language mapping**: `$chan[T, cap: N]` declares a `BoundedChannel[T]` pair when `N > 0`, an `UnbufferedChannel[T]` when `N == 0`; `ch <- v` and `v <- ch` are `send(...)`/`recv(...)` with `await` implied inside `$async` contexts; `$select { case v <- rx: ...  case $timeout(d): ... case _ <- cancel.cancelled(): ... }` lowers to `SelectMultiplexer::select`.
- **Deadline/Cancel**: expiry completes the handle with `ERR_SYNC_WAIT_TIMEOUT` (mapped to `TimeoutError` at the `$std::errors` boundary); cancellation completes with `ERR_SYNC_CANCELLED` (mapped to `CancelledError`). Passing `Option::None` costs zero allocation and no timer registration.
- **Backpressure**: crossing `$high_watermark` (default `75%` of capacity) raises a `$tc` throttle signal consumed by producers declared `@backpressure_aware`; falling below `$low_watermark` (`25%`) releases it.

```vetra
$class: "SelectMultiplexer" {
    $fn:"new"() -> SelectMultiplexer;
    $fn:"recv_arm"[T](&Receiver[T] rx) -> u32;                       # returns arm index
    $fn:"send_arm"[T](&Sender[T] tx, T value) -> u32;
    $fn:"timeout_arm"(Duration d) -> u32;
    $fn:"cancel_arm"(CancelToken token) -> u32;
    $fn:"select"() -> $handle[SelectOutcome];                          # ASYNC: completes with the winning arm
    $fn:"try_select"() -> Option[SelectOutcome];                       # COMPUTE: one fair poll round
}

$struct: SelectOutcome {
    $field: u32 arm;
    $field: Result[AnyValue, SyncError] result;                                 # received value (recv arm), $void (send arm), or the error
}

$class: "RoutineWaitGroup" {
    $field: CachePadded[AtomicU64] counter;
    $fn:"new"() -> RoutineWaitGroup;
    $fn:"add"(u64 n) -> $void;                                           # COMPUTE; add before spawning
    $fn:"done"() -> $void;                                                 # COMPUTE; counter underflow is a $panic (ERR_SYNC_INVALID_PARTY_COUNT in Result forms)
    $fn:"wait"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, SyncError]];   # ASYNC
    $fn:"count"() -> u64;
}
```

## 5.3 Worker Pool Coordination FSM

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
    $transition: ($from <- &$state_pool_stealing, $to <- &$state_pool_idle, $guard <- (all_victims_empty == true)) {
        $current_state <- &$state_pool_idle;
    }
}
```

```vetra
$class: "WorkerPoolCoordinator" {
    $fn:"new"(u32 workers, u64 deque_capacity) -> Result[WorkerPoolCoordinator, SyncError];
    $fn:"submit"($fn() -> $void task, u8 priority <- 1u) -> Result[$void, SyncError];   # COMPUTE: push to the submitting worker's StealDeque or the global injector
    $fn:"steal_round"(u32 thief) -> StealResult[$fn() -> $void];                        # random victim order, up to `workers - 1` probes
    $fn:"shutdown"(Option[Deadline] deadline <- Option::None) -> $handle[Result[$void, SyncError]];   # ASYNC: drains queues then joins workers
    $fn:"stats"() -> PoolStats;
}
```

---

# 6. SPIN LOCKS, SEQUENCE LOCKS, CELLS, PARKERS, PHASERS & EXCHANGERS

## 6.1 Spin, Ticket, MCS and Reader-Writer Spin Locks

```vetra
$class: "SpinLock"[T] {
    $field: AtomicBool locked;
    $field: T data;
    $fn:"new"(T value) -> SpinLock[T];
    $fn:"lock"() -> SpinGuard[T];                 # COMPUTE: busy-waits with exponential `spin_loop_hint`; bounded spin (default 2^10 iterations) then falls back to `$yield`-free OS `sched_yield`
    $fn:"try_lock"() -> Option[SpinGuard[T]];     # COMPUTE
}

$class: "TicketLock"[T] {                              # FIFO fair; two counters on separate lines
    $field: CachePadded[AtomicU32] next_ticket;
    $field: CachePadded[AtomicU32] now_serving;
    $field: T data;
    $fn:"lock"() -> TicketGuard[T];
    $fn:"try_lock"() -> Option[TicketGuard[T]];
}

$class: "McsLock"[T] {                                 # queue lock: each waiter spins on its own cache line
    $field: AtomicPtr[McsNode] tail;
    $field: T data;
    $fn:"lock"(&mut McsNode node) -> McsGuard[T];
}

$class: "RwSpinLock"[T] {
    $field: AtomicU32 state;                           # bit 31 = writer, bit 30 = writer-waiting, bits 0..29 = reader count
    $field: T data;
    $fn:"read"() -> ReadGuard[T];
    $fn:"write"() -> WriteGuard[T];
    $fn:"try_read"() -> Option[ReadGuard[T]];
    $fn:"try_write"() -> Option[WriteGuard[T]];
}
```

- **Rules**: (1) the critical section is `$await`/`$yield`-free (compile-time `E_CRITICAL_SECTION_SUSPEND`); (2) guards are RAII (`$drop` releases with `Release`); (3) spin locks are **not** poisoned by `$panic` (the guard's `$drop` runs during unwind; the protected data may be torn: documented, same as C++ `std::mutex`); (4) never use in an ISR bottom half that may be preempted by the same lock's top half: use `IrqSpinLock` ([`std-interrupts-library.md`](../systems/std-interrupts-library.md), disables the local IRQ line first).
- **Complexity**: uncontended `lock`+`unlock` = `1` RMW + `1` store (`~10-20 ns`); `TicketLock` is FIFO fair but all waiters spin on `now_serving` (coherence storm `O(N)` per release); `McsLock` has `O(1)` cache-line transfers per hand-off, preferred above `~8` contenders.
- **Priority inversion**: spin locks have no inheritance; do not hold across code that can be preempted by a `$p0` `$nano_routine` needing the same lock. Use `$std::concurrency::Mutex` with `$pi` (priority inheritance, ASYNC) for that.
- **Memory orders**: `lock` = successful RMW with `Acquire`; `unlock` = `Release` store; `TicketLock::lock` waits on `now_serving.load(Acquire)`.

## 6.2 Sequence Lock & Stamped Lock (`SeqLock`, `StampedLock`)

```vetra
$class: "SeqLock"[T: Copy] {
    $field: AtomicU64 seq_version;
    $field: T data_slot;

    $fn:"new"(T initial) -> SeqLock[T];
    $fn:"read_optimistic"() -> T;                 # COMPUTE, obstruction-free: retries while a writer is active
    $fn:"write_exclusive"(T updated) -> $void;  # COMPUTE: writers must be serialised externally (single writer or a SpinLock)
    $fn:"try_read"(u32 max_retries) -> Result[T, SyncError];   # ERR_SYNC_WAIT_TIMEOUT after max_retries
}

$class: "StampedLock"[T] {                             # Java StampedLock analogue
    $fn:"write_lock"() -> $handle[Stamp];         # ASYNC
    $fn:"read_lock"() -> $handle[Stamp];          # ASYNC
    $fn:"try_optimistic_read"() -> Stamp;         # COMPUTE; returns 0 when a writer holds the lock
    $fn:"validate"(Stamp s) -> bool;            # COMPUTE: acquire-fence + seq compare
    $fn:"try_convert_to_write"(Stamp s) -> Option[Stamp];
    $fn:"unlock"(Stamp s) -> Result[$void, SyncError];       # ERR_SYNC_LOCK_NOT_OWNED on a stale/foreign stamp
}
```

- **`SeqLock` protocol**: writer: `s <- seq.load(Relaxed); seq.store(s+1, Relaxed); fence(Release); copy data; seq.store(s+2, Release)` (odd = writing). Reader: `s1 <- seq.load(Acquire)`; retry if odd; copy `data_slot` with relaxed atomic word loads (to avoid a formal data race on `T`); `fence(Acquire)`; `s2 <- seq.load(Relaxed)`; retry if `s1 != s2`.
- **Constraints**: `T` is trivially copyable, `<= 128` bytes recommended, **no interior pointers** (a torn pointer must never be dereferenced). Readers never write shared lines (perfect read scaling); writers starve readers if they write continuously (use for rarely-updated calibration/clock data such as the TSC-to-nanosecond mapping of [`std-time-library.md`](std-time-library.md)).

## 6.3 `Once`, `OnceCell[T]`, `LazyLock[T]`

```vetra
$struct: Once {
    $field: AtomicU32 state;                           # see once_cell_fsm: 0 uninit, 1 running, 2 done, 3 poisoned
}
$impl: Once {
    $fn:"new"() -> Once;
    $fn:"call_once"[F](F init) -> $handle[Result[$void, SyncError]];   # ASYNC for losers; the winner runs `init` inline on its own routine; ERR_SYNC_POISONED after a panicking init
    $fn:"is_completed"() -> bool;                 # COMPUTE: one Acquire load
}

$class: "OnceCell"[T] {
    $fn:"new"() -> OnceCell[T];
    $fn:"get"() -> Option[&T];                    # COMPUTE, wait-free once initialised
    $fn:"set"(T value) -> Result[$void, T];     # COMPUTE: Err(value) when already set
    $fn:"get_or_init"[F](F init) -> $handle[&T];       # ASYNC for losers; init panics reset the cell (retryable)
    $fn:"get_or_try_init"[E, F](F init) -> $handle[Result[&T, E]];     # init returns Result; Err leaves the cell empty
    $fn:"take"() -> Option[T];
    $fn:"into_inner"() -> Option[T];
}

$class: "LazyLock"[T] {
    $fn:"new"($fn() -> T init) -> LazyLock[T];         # const-evaluable
    $fn:"force"() -> $handle[&T];                 # ASYNC for losers; a panicking init poisons the lazy forever
}
```

- **Reentrancy**: the initialiser calling `get_or_init` on the same cell from the same routine is detected (owner routine id recorded in `$state_once_running`) and returns `ERR_SYNC_ONCE_REENTRANT` instead of deadlocking (Java class-init and C++ `call_once` leave this undefined; Python `RLock` hides it). Cross-cell cycles (A's init waits B's, B's waits A's) are detected like static-initialisation cycles (`$panic("static initialisation cycle: A -> B -> A")`, [`oop-and-meta-programming.md`](../../conventions/oop-and-meta-programming.md) Section 5.3).
- **Ordering**: the winner's writes to `T` happen-before every later `get`/`get_or_init` return (Release store of `state = done`, Acquire loads).
- **Replaces**: C++ `std::call_once`/`once_flag`, function-local statics, Rust `OnceLock`/`LazyLock`/`once_cell`, Java double-checked locking holder idiom, Python module-level cached imports.

## 6.4 `Parker` (park/unpark permit)

```vetra
$struct: Parker {
    $field: AtomicU32 state;                           # 0 empty, 1 notified, 2 parked
}
$impl: Parker {
    $fn:"new"() -> Parker;
    $fn:"park"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, SyncError]];   # ASYNC: consumes the permit or parks the routine
    $fn:"unpark"() -> $void;                      # COMPUTE, wait-free: sets the permit, wakes the parked routine; ISR-callable (the top-half wake publish is the SYNC-GATE)
    $fn:"unparker"() -> Unparker;                 # cheap Send + Sync handle
}
```

- At most one permit is buffered (`unpark` before `park` makes the next `park` return immediately); spurious returns are allowed, callers re-check their predicate (Java `LockSupport.park`, Rust `thread::park`, Linux `futex(FUTEX_WAIT)` rationale).

## 6.5 `Phaser` and `Exchanger[T]`

```vetra
$class: "Phaser" {                                     # Java Phaser analogue: dynamic parties, tiered
    $fn:"new"(u32 initial_parties) -> Phaser;
    $fn:"register"() -> Result[u32, SyncError];   # returns the current phase; ERR_SYNC_PHASE_TERMINATED once terminated
    $fn:"arrive"() -> Result[u32, SyncError];     # COMPUTE: signal without waiting; returns the arrival phase
    $fn:"arrive_and_await"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[u32, SyncError]];   # ASYNC
    $fn:"arrive_and_deregister"() -> Result[u32, SyncError];
    $fn:"await_advance"(u32 phase) -> $handle[Result[u32, SyncError]];     # ASYNC
    $fn:"phase"() -> u32;
    $fn:"is_terminated"() -> bool;
    $fn:"force_termination"() -> $void;
}

$class: "Exchanger"[T] {
    $fn:"new"() -> Exchanger[T];
    $fn:"exchange"(T mine, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, SyncError]];   # ASYNC: pairs two routines and swaps values
}
```

- `Phaser` phase counter is a `u31` with bit 31 = terminated; parties and arrived counts are packed into one `AtomicU64` (`unarrived:u16 | parties:u16 | phase:u31 | term:u1`), so `arrive` is one `fetch_sub`; maximum `65535` parties per node, larger counts use tiering (a tree of phasers, `parent` link).
- `Exchanger` uses an elimination-array slot with a single CAS; unmatched exchanges time out per `deadline` with `ERR_SYNC_WAIT_TIMEOUT` and return the caller's own value to the `Unsent`-style error context.

## 6.6 `LongAdder`, `StripedCounter`

```vetra
$class: "LongAdder" {
    $fn:"new"() -> LongAdder;
    $fn:"add"(i64 x) -> $void;                  # COMPUTE: base CAS, else per-worker cell; contention-free in the common case
    $fn:"increment"() -> $void;
    $fn:"sum"() -> i64;                           # COMPUTE: O(cells); NOT an atomic snapshot (concurrent adds may be partially visible)
    $fn:"reset"() -> $void;
    $fn:"sum_then_reset"() -> i64;
}
```

- Cells are `CachePadded[AtomicI64]` indexed by the `$tc` worker index (workers are pinned to hyperthreads; routines migrate, so per-routine keys would cause false sharing); the cell array grows to the next power of two on repeated CAS failure, up to the worker count (Java `Striped64`).

---

# 7. CANCELLATION TOKENS, MEMORY SCOPES & ROUTINE/THREAD-LOCAL STORAGE

## 7.1 `CancelSource` / `CancelToken` (`GAP-SD-04`)

The trailing `deadline`/`cancel` parameter convention of [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) Section 15.2 is implemented here (`Deadline` lives in [`std-time-library.md`](std-time-library.md)).

```vetra
$class: "CancelSource" {
    $fn:"new"() -> CancelSource;
    $fn:"token"() -> CancelToken;
    $fn:"cancel"() -> $void;                      # COMPUTE, idempotent; wakes every waiter (ASYNC completions) via the waiter list
    $fn:"is_cancelled"() -> bool;
}

$class: "CancelToken" {
    $fn:"none"() -> CancelToken;                       # never cancelled; zero allocation
    $fn:"is_cancelled"() -> bool;                 # one relaxed atomic load (~1 ns)
    $fn:"cancelled"() -> $handle[$void];          # ASYNC: completes on cancellation
    $fn:"child"() -> CancelToken;                 # cancelled when the parent is, or individually
    $fn:"clone"() -> CancelToken;                 # shares state
    $fn:"register"[F](F callback) -> CancelRegistration;   # callback runs once on cancel (Rust tokio-util CancellationToken, C++ std::stop_callback)
    $fn:"throw_if_cancelled"() -> Result[$void, SyncError]; # ERR_SYNC_CANCELLED
}
```

- Dropping a `CancelSource` does **not** cancel. State is `{cancelled: AtomicBool, waiters: lock-free list, children: lock-free list}` in `$tier2_dram`; `child()` links under a CAS push. `cancel()` is `O(waiters + children)` and sets `cancelled` with `Release`; `is_cancelled` loads with `Acquire` (happens-before axiom 6).
- A callback registered after cancellation runs immediately on the registering routine.

## 7.2 Routine-Local and Thread-Local Storage

> **PENDING CONVENTION (R2-A1-15)**: thread/routine-local storage has no language form in `docs/conventions/`. Proposed (shared with `R2-A3-30`): the storage class `$tls` on `$static` bindings (one instance per OS `$thread`/hyperthread-bound worker, zero- or `$comptime`-initialised, destroyed at thread exit) and the attribute modifier `$routine_local` (one instance per `$routine`, destroyed at routine exit). The library forms below are always available without any language support.

| Upstream | Form | Vetra |
| :--- | :--- | :--- |
| C `_Thread_local`, C++ `thread_local` | per-thread variable | `$tls $static` (PENDING) / `ThreadLocal[T]` |
| Java `ThreadLocal<T>`, `InheritableThreadLocal` | map keyed by thread | `ThreadLocal[T]` (`get`/`set`/`remove`/`with_initial`); `RoutineLocal[T]` with `inherit: bool` (copies the parent's value at spawn) |
| Python `threading.local`, `contextvars.ContextVar` | per-thread / per-task | `ThreadLocal[T]` / `RoutineLocal[T]` (`ContextVar` semantics: value follows the routine across worker migration) |
| Rust `thread_local!` + `LocalKey::with` | closure access | `ThreadLocal[T].with(f)` |

```vetra
$class: "RoutineLocal"[T] {
    $fn:"new"($fn() -> T init) -> RoutineLocal[T];     # const-evaluable; `init` runs lazily once per routine on first access
    $fn:"with"[R]($fn(&mut T) -> R f) -> R;     # COMPUTE; the reference must not escape `f`
    $fn:"get"() -> T;                             # T: Clone
    $fn:"set"(T value) -> Option[T];            # returns the previous value
    $fn:"take"() -> Option[T];
    $fn:"remove"() -> $void;
    $fn:"inherit_on_spawn"(bool enabled) -> $void;
}

$class: "ThreadLocal"[T] {
    $fn:"new"($fn() -> T init) -> ThreadLocal[T];
    $fn:"with"[R]($fn(&mut T) -> R f) -> R;
    $fn:"get"() -> T;
    $fn:"set"(T value) -> Option[T];
    $fn:"remove"() -> $void;
}
```

- **Do not key state by thread id inside a `$routine`**: routines migrate between workers; thread-keyed state would silently change identity at any `$await`. `ThreadLocal[T]` access across an `$await` is linted `L_TLS_ACROSS_AWAIT` (the worker may differ after resume). Destructors of thread-locals run at thread exit in reverse creation order; a thread-local destructor must not access another thread-local created later (`$panic` in `$dev`).
- Storage: `RoutineLocal` values live in the routine control block's local map (`$vmem.$tier2_dram`, small-map inline up to 4 entries, then a hash map); `ThreadLocal` values in the per-thread TLS block (ELF `PT_TLS` / Windows TLS slots / Mach `pthread_key`), lookup `O(1)`.

---

# 8. EXTENDED API REFERENCE: BARRIERS, SEMAPHORES, ERRORS, SAFETY & PARITY ($std::sync)

## 8.1 Barrier, Semaphore & Latch Signatures

`TrafficControllerBarrier` coordinates cyclic multi-phase barriers with optional leader-election callbacks and timeout cancellation. `AtomicPtr[T]` and `CountingSemaphore` complete `$std::sync::atomic` and `$std::sync::barrier`. `SyncLatch`/`SyncBarrier`/`CountingSemaphore` facades in [`std-concurrency-library.md`](std-concurrency-library.md) delegate to these types.

```vetra
$obj:"TrafficControllerBarrier" {
    $priv CachePadded[AtomicU64] _generation;
    $priv CachePadded[AtomicU64] _arrived;
    $priv u64 _party_count;

    $fn:"new"(u64 parties) -> Result[TrafficControllerBarrier, SyncError];
    $fn:"with_leader"[F](u64 parties, F leader_action) -> Result[TrafficControllerBarrier, SyncError];   # leader_action runs once per phase on the last arriver before release
    $fn:"arrive_and_wait"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[u64, SyncError]];   # ASYNC; returns the arrival index (0 = leader)
    $fn:"arrive_and_wait_timeout"(u64 timeout_ns) -> $handle[Result[u64, SyncError]];   # ASYNC; legacy spelling of deadline = Deadline::after(timeout_ns)
    $fn:"arrive_and_drop"() -> Result[$void, SyncError];     # COMPUTE: reduces the party count for this and later phases
    $fn:"reset"() -> $void;                                   # breaks the barrier: waiters complete with ERR_SYNC_BROKEN_BARRIER, then a new cycle begins
    $fn:"generation"() -> u64;
    $fn:"parties"() -> u64;
    $fn:"is_broken"() -> bool;
}

$obj:"CountingSemaphore" {
    $fn:"new"(u64 initial_permits, u64 max_permits) -> Result[CountingSemaphore, SyncError];
    $fn:"acquire"(u64 permits, Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, SyncError]];   # ASYNC; FIFO-fair
    $fn:"try_acquire"(u64 permits) -> bool;                 # COMPUTE
    $fn:"release"(u64 permits) -> Result[$void, SyncError]; # COMPUTE; ERR_SYNC_SEMAPHORE_OVERFLOW above max_permits
    $fn:"available"() -> u64;
    $fn:"drain"() -> u64;                                     # takes every available permit
}

$obj:"CountDownLatch" {
    $fn:"new"(u64 count) -> CountDownLatch;
    $fn:"count_down"() -> $void;                              # COMPUTE; idempotent at zero
    $fn:"wait"(Option[Deadline] deadline <- Option::None, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, SyncError]];   # ASYNC
    $fn:"count"() -> u64;
}
```

- **Barrier algorithm**: `_arrived.fetch_add(1, AcqRel)`; the last arriver (`old == parties - 1`) runs `leader_action`, resets `_arrived` to `0` and bumps `_generation` with `Release`, then wakes all parked routines; others park on `_generation` change (`atomic wait`). Memory: `2 * CACHE_LINE_PAD + 8` bytes. Complexity `O(1)` per arrival; wake-up `O(parties)` batched through `$tc`.
- **Semaphore**: permit counter plus FIFO waiter queue; `release(n)` wakes waiters in arrival order while permits suffice (no barging past a queued larger request: strict FIFO avoids starvation).
- **Panic safety**: `TrafficControllerBarrier` is broken (not poisoned) when a participant's routine panics before arrival and its `ArriveGuard` is dropped: remaining waiters complete with `ERR_SYNC_BROKEN_BARRIER`.

## 8.2 Error Codes & Edge-Case Semantics

All errors of `$std::sync` are the band-mapped enum `SyncError` (band `E13900..E13919`, core-std tail block `E13900..E13999`, chosen to avoid the `E13260..E13399` slots taken by sibling docs; registry request `R2-C1-01`). The former ordinal ids `ERR_SYNC_001`..`ERR_SYNC_006` are kept as documented aliases (symbolic ordinal ids are names, never numeric codes: registry Section 8.9).

```vetra
@error_band("E13900..E13919")
$enum: SyncError : uint16 {
    ERR_SYNC_CHANNEL_CLOSED       = 13900,   # legacy ERR_SYNC_001
    ERR_SYNC_CHANNEL_FULL         = 13901,   # legacy ERR_SYNC_002
    ERR_SYNC_WAIT_TIMEOUT         = 13902,   # legacy ERR_SYNC_003
    ERR_SYNC_INVALID_PARTY_COUNT  = 13903,   # legacy ERR_SYNC_004
    ERR_SYNC_SEMAPHORE_OVERFLOW   = 13904,   # legacy ERR_SYNC_005
    ERR_SYNC_HAZARD_EXHAUSTED     = 13905,   # legacy ERR_SYNC_006
    ERR_SYNC_CANCELLED            = 13906,
    ERR_SYNC_CHANNEL_EMPTY        = 13907,
    ERR_SYNC_DISCONNECTED         = 13908,
    ERR_SYNC_POISONED             = 13909,
    ERR_SYNC_INVALID_ORDER        = 13910,
    ERR_SYNC_ONCE_REENTRANT       = 13911,
    ERR_SYNC_LOCK_NOT_OWNED       = 13912,
    ERR_SYNC_BROKEN_BARRIER       = 13913,
    ERR_SYNC_LAGGED               = 13914,   # broadcast receiver skipped messages
    ERR_SYNC_PHASE_TERMINATED     = 13915,
    ERR_SYNC_UNSUPPORTED_WIDTH    = 13916,   # atomic width / alignment not available on this target or mapping
    ERR_SYNC_INCONSISTENT         = 13917,   # MpscQueue observed mid-push; retry
    ERR_SYNC_CAPACITY             = 13918    # capacity not representable (zero, not power-of-two-roundable, > 2^31)
}
```

| Legacy id | Variant | Trigger Condition | Recovery |
| :--- | :--- | :--- | :--- |
| `ERR_SYNC_001` | `ERR_SYNC_CHANNEL_CLOSED` | `send()` on a closed channel; `recv()` on a closed channel after wake-up of a parked receiver | Drain remaining buffered items or exit worker loop |
| `ERR_SYNC_002` | `ERR_SYNC_CHANNEL_FULL` | `try_send()` when `BoundedChannel` capacity is reached | Apply backpressure or retry with exponential backoff |
| `ERR_SYNC_003` | `ERR_SYNC_WAIT_TIMEOUT` | `arrive_and_wait_timeout()`, `select` timeout arm, any `deadline` expiry | Inspect barrier generation or cancel pending branch |
| `ERR_SYNC_004` | `ERR_SYNC_INVALID_PARTY_COUNT` | `TrafficControllerBarrier::new(0)`, `arrive_and_drop()` below 1 party, `RoutineWaitGroup::done` underflow | Validate `parties >= 1` before initialization |
| `ERR_SYNC_005` | `ERR_SYNC_SEMAPHORE_OVERFLOW` | `CountingSemaphore::release()` exceeds `max_permits` | Clamp released permits to `max_permits` |
| `ERR_SYNC_006` | `ERR_SYNC_HAZARD_EXHAUSTED` | Thread exceeds `HazardDomain` slot limit without `retire()`/`reclaim()` | Retire stale pointers or widen domain slot table |
| - | `ERR_SYNC_CANCELLED` | `CancelToken` observed cancelled by an operation | Release resources via `$defer`; surfaces as `CancelledError` through `$std::errors` |
| - | `ERR_SYNC_CHANNEL_EMPTY` | `try_recv()` with no item and live senders | Retry later or `$await recv()` |
| - | `ERR_SYNC_DISCONNECTED` | all senders dropped/closed and the buffer is drained; `oneshot` sender dropped without sending | Terminate the consumer loop |
| - | `ERR_SYNC_POISONED` | `Once`/`LazyLock` initialiser panicked | Re-create the cell; the value is unrecoverable |
| - | `ERR_SYNC_INVALID_ORDER` | dynamic `MemoryOrder` rejected by Section 2.1 table (`$dev` only) | Fix the order; `$release` promotes to `SeqCst` |
| - | `ERR_SYNC_ONCE_REENTRANT` | initialiser re-enters its own cell | Hoist the inner init out of the initialiser |
| - | `ERR_SYNC_LOCK_NOT_OWNED` | `StampedLock::unlock` with a stale or foreign stamp | Do not reuse stamps |
| - | `ERR_SYNC_BROKEN_BARRIER` | barrier `reset()`, a participant dropped without arriving, or a timed-out waiter | Re-create or `reset()` and re-synchronise |
| - | `ERR_SYNC_LAGGED` | broadcast receiver fell more than `capacity` messages behind (the skipped count is returned in the `BroadcastReceiver::lagged()` counter) | Resume from the oldest retained message |
| - | `ERR_SYNC_PHASE_TERMINATED` | `Phaser` operation after termination | Stop participating |
| - | `ERR_SYNC_UNSUPPORTED_WIDTH` | atomic width/alignment/mapping unsupported (`AtomicU128` on read-only page; device-memory atomics) | Use a lock-protected value or a channel |
| - | `ERR_SYNC_INCONSISTENT` | `MpscQueue::pop` caught a producer mid-publish | Retry (never loses data) |
| - | `ERR_SYNC_CAPACITY` | capacity zero (where invalid) or too large | Choose a valid capacity |

* **`SeqLock[T]` Tearing & Retry**: `T` must be trivially copyable (`Copy`) and free of interior pointers. `read_optimistic()` spins if the sequence counter is odd (writer active) or changes between pre-read and post-read acquire fences.
* **`HazardDomain` Reclamation**: Deferred nodes are only freed once no active thread holds a matching hazard pointer; calling `reclaim()` from a pinned reader is safe and skips protected addresses.
* **Double close / double send-after-close** are not errors for `close()` (idempotent) but `send` after close always returns the value in `Unsent`.
* **Lost wake-up freedom**: every ASYNC waiter registers in the waiter list *before* its final predicate re-check (futex-style), and every state change that can satisfy a waiter publishes with `Release` then reads the waiter count with `SeqCst` (a `fence(SeqCst)` pair); there is no window in which a waiter parks after the last wake.

## 8.3 Memory Ordering, Thread-Safety & Language Parity

* **Memory Ordering**: `MemoryOrder::Relaxed` provides atomicity only; `Acquire`/`Release` pairs establish happens-before edges across threads; `SeqCst` enforces a single total modification order across all `SeqCst` operations and `memory_fence(MemoryOrder::SeqCst)`. `Consume` is an alias of `Acquire` (Section 2.1).
* **Thread-Safety**: `AtomicXxx`, `AtomicPtr[T]`, `MpmcRingBuffer`, `BoundedChannel`, `TrafficControllerBarrier`, `CountingSemaphore`, `HazardDomain`, `EpochDomain`, `CancelSource`/`CancelToken`, `LongAdder`, `OnceCell`, `Parker`/`Unparker` are `Send + Sync`. `SelectMultiplexer` is thread-local per polling routine (`Send`, not `Sync`). `SpscProducer`/`SpscConsumer`/`StealDeque::push`/`pop` are `Send` but single-owner. `EpochGuard`, `HazardGuard`, `SpinGuard` are `!Send` (they must be dropped on the routine/thread that created them).

| Vetra Primitive | C11 / C++20 | Go | Rust | Java |
| :--- | :--- | :--- | :--- | :--- |
| `AtomicU64` / `MemoryOrder` | `std::atomic<uint64_t>` / `std::memory_order` | `sync/atomic.Uint64` | `std::sync::atomic::AtomicU64` | `AtomicLong` / `VarHandle` |
| `AtomicPtr[T]` | `std::atomic<T*>` | `atomic.Pointer[T]` | `AtomicPtr<T>` | `AtomicReference<T>` |
| `AtomicFlag` | `atomic_flag` | n/a | `AtomicBool` | `AtomicBoolean` |
| `memory_fence` / `compiler_fence` | `atomic_thread_fence` / `atomic_signal_fence` | n/a | `fence` / `compiler_fence` | `VarHandle.fullFence` |
| `TrafficControllerBarrier` | `std::barrier` (C++20) | `sync.WaitGroup` + phase | `std::sync::Barrier` | `CyclicBarrier` |
| `Phaser` | n/a | n/a | n/a (`crossbeam::sync::WaitGroup` partial) | `Phaser` |
| `Exchanger[T]` | n/a | unbuffered chan pairing | n/a | `Exchanger<V>` |
| `CountingSemaphore` | `std::counting_semaphore` (C++20) | `golang.org/x/sync/semaphore` | `tokio::sync::Semaphore` | `java.util.concurrent.Semaphore` |
| `CountDownLatch` | `std::latch` (C++20) | `sync.WaitGroup` | `crossbeam WaitGroup` | `CountDownLatch` |
| `BoundedChannel[T]` | N/A (custom / TBB `concurrent_bounded_queue`) | `make(chan T, n)` | `crossbeam_channel::bounded`, `std::sync::mpsc::sync_channel` | `ArrayBlockingQueue<T>` |
| `UnboundedChannel[T]` | N/A | n/a (unbounded via goroutine) | `std::sync::mpsc::channel`, `crossbeam_channel::unbounded` | `LinkedBlockingQueue<T>` |
| `OneshotChannel[T]` | `std::promise<T>` | `chan T` (cap 1) | `tokio::sync::oneshot` | `CompletableFuture<T>` |
| `BroadcastChannel[T]` | n/a | n/a | `tokio::sync::broadcast` | `SubmissionPublisher` (partial) |
| `WatchChannel[T]` | n/a | n/a | `tokio::sync::watch` | n/a |
| `SelectMultiplexer` / `$select` | n/a | `select` | `crossbeam_channel::select!`, `tokio::select!` | `Selector` (NIO, partial) |
| `MpmcRingBuffer[T]` | `moodycamel::ConcurrentQueue`, Vyukov | n/a | `crossbeam::queue::ArrayQueue` | `ArrayBlockingQueue` / LMAX Disruptor |
| `SpscRing[T]` | `boost::lockfree::spsc_queue` | n/a | `rtrb`, `ringbuf` | `JCTools SpscArrayQueue` |
| `MpscQueue[T]` | `boost::lockfree::queue` (MPMC) | n/a | `crossbeam::queue::SegQueue`, `tokio mpsc` | `JCTools MpscLinkedQueue` |
| `TreiberStack` / `MsQueue` | `boost::lockfree::stack/queue` | n/a | `crossbeam::queue::SegQueue` | `ConcurrentLinkedDeque` / `ConcurrentLinkedQueue` |
| `StealDeque[T]` | TBB task arena | goroutine run queues | `crossbeam::deque::Worker/Stealer` | `ForkJoinPool` WorkQueue |
| `HazardDomain` | `std::hazard_pointer` (C++26), Folly | n/a | `haphazard`, `crossbeam` (epoch) | n/a (GC) |
| `EpochDomain` | `libcds`, Folly RCU | n/a | `crossbeam-epoch` | n/a (GC) |
| `RcuCell[T]` / `AtomicShared[T]` | `std::rcu_*` (C++26), `userspace-rcu` | `atomic.Value` | `arc-swap` | `AtomicReference` + immutable snapshot |
| `SpinLock` / `TicketLock` / `McsLock` | `pthread_spin_lock`, Linux qspinlock | n/a | `spin::Mutex` | n/a |
| `SeqLock[T]` | Linux `seqlock_t` | n/a | `seqlock` crate | `StampedLock` optimistic read |
| `StampedLock[T]` | n/a | n/a | n/a | `StampedLock` |
| `OnceCell[T]` / `LazyLock[T]` / `Once` | `std::call_once` / `once_flag` | `sync.Once`, `sync.OnceValue` | `OnceLock` / `LazyLock` / `Once` | holder-class idiom, `Lazy` (Guava Suppliers.memoize) |
| `Parker` | `std::atomic::wait` | n/a | `thread::park` / `unpark` | `LockSupport.park` / `unpark` |
| `LongAdder` | n/a | n/a | n/a (`crossbeam::utils::CachePadded` cells) | `LongAdder` |
| `CachePadded[T]` | `std::hardware_destructive_interference_size` | `cpu.CacheLinePad` | `crossbeam::utils::CachePadded` | `@Contended` |
| `CancelSource` / `CancelToken` | `std::stop_source` / `stop_token` | `context.Context` | `tokio_util::sync::CancellationToken` | `Thread.interrupt` / `CompletableFuture.cancel` |
| `RoutineLocal[T]` / `ThreadLocal[T]` | `thread_local` | `context.Value` / n/a | `thread_local!` / tokio `task_local!` | `ThreadLocal<T>` / `ScopedValue` |

Not provided (with reason): **GIL** (no interpreter lock; `Send`/`Sync` + borrow checker); **`volatile` as a synchronisation primitive** (Java-style volatile = `AtomicXxx` with `SeqCst`; C-style `volatile` has no ordering meaning: R2-A1-17); **`synchronized` blocks/monitors** (use `Mutex` + `ConditionVariable` from std-concurrency); **`Thread.stop`/`Thread.suspend`** (unsafe by design); **`std::shared_ptr` atomic free functions** (`AtomicShared[T]` replaces them); **consume-ordered dependency chains** (alias of `Acquire`).

## 8.4 Platform Notes

| Platform | Park/wake mechanism backing `ASYNC` waits | Notes |
| :--- | :--- | :--- |
| Linux | `futex(2)` (`FUTEX_WAIT_BITSET`/`FUTEX_WAKE`, private flag), `membarrier(2)` for asymmetric hazard fences | PI futexes (`FUTEX_LOCK_PI`) for `$pi` mutexes |
| macOS / iOS | `__ulock_wait2`/`__ulock_wake` (`os_sync_wait_on_address` on 14.4+) | no `futex`; 16 KiB pages |
| Windows | `WaitOnAddress` / `WakeByAddressSingle/All` (`Synch-Window` APIs) | 64 KiB allocation granularity |
| FreeBSD | `_umtx_op(UMTX_OP_WAIT_UINT_PRIVATE)` | |
| Bare metal / `$baremetal` | `wfe`/`sev` (AArch64), `hlt` + IPI (x86), `wfi` (RISC-V); no waiter tables: waits degrade to `spin_loop_hint` loops bounded by `$yield`-free `$intr` | `$tc` absent: `ASYNC` waits return a handle completed by the ISR |

## 8.5 Performance Notes

- Uncontended atomic RMW: `~5-20 cycles` (L1 hit, `lock`-prefixed on x86); contended on one line across sockets: `100-300+ ns`.
- `MpmcRingBuffer`: scales sub-linearly past one socket; shard by worker (`LongAdder` idea) when throughput exceeds `~100 M ops/s`.
- `SpscRing` batched (`pop_batch`, 32 items): `>1 G items/s` on one core pair for 8-byte items.
- Use `Relaxed` counters + a single `Release` publish; avoid `SeqCst` in hot paths on ARM.
- Pad **per-worker** data, not just shared data (`CachePadded` around each `LongAdder` cell and each deque `top`/`bottom`).

## 8.6 Deadlock, Livelock & Race Diagnostics

- `vetra test --sched-fuzz` randomises the `$tc` interleaving (seeded, replayable) and enables the happens-before race detector (vector clocks per atomic location) reporting `DataRaceViolation`-class findings (`E3000`-range); `--detect-lock-order` records lock acquisition graphs for `SpinLock`/`TicketLock`/`McsLock`/`RwSpinLock` and reports cycles (`L_LOCK_ORDER_CYCLE`).
- A wait that is never satisfied (`$await` on a channel whose senders are all parked) is reported by the `$tc` stuck-routine detector after `--stuck-after 30s` (default) with the routine's `Backtrace` and wait descriptor; no thread is blocked, so the process stays responsive.

## 8.7 Execution-Class Summary

| API group | Class | Why |
| :--- | :--- | :--- |
| `AtomicXxx::load/store/swap/fetch_*/compare_exchange*`, `bit_*`, `fence`, `compiler_fence` | COMPUTE | single instruction sequences; no scheduler involvement |
| `AtomicXxx::wait`, `Parker::park`, channel `send/recv/recv_batch`, `Barrier::arrive_and_wait`, `Semaphore::acquire`, `Phaser::arrive_and_await`, `Exchanger::exchange`, `RoutineWaitGroup::wait`, `OnceCell::get_or_init` (losers), `RcuCell::update` | ASYNC | park the awaiting routine; wake via `$intr_cycle` |
| `try_send`, `try_recv`, `try_lock`, `try_acquire`, `unpark`, `notify_*`, `CancelSource::cancel` | COMPUTE | never park |
| `$fence(.., MemScope::System)` | SYNC-GATE (capability/ECC-class gate draining DMA/PCIe queues) | the only synchronous gate of this library besides the ISR top-half `Parker::unpark` publish |
| `SpinLock::lock` etc. | COMPUTE (bounded busy-wait) | holds no scheduler resource; critical section forbids suspension |

## 8.8 Determinism and Numerics Notes

- `AtomicF32/F64::fetch_add` results depend on the interleaving (floating-point addition is not associative); reproducible sums need `$std::reduce::deterministic`.
- `compare_exchange` on floats compares bit patterns (`NaN != NaN` semantics of `==` do not apply).
- `LongAdder::sum` is not linearizable (it may miss concurrent adds); use `AtomicI64` when a linearizable counter is required.
- Channel `$select` randomisation is seedable (`--sched-seed`) for reproducible tests.

---

# 9. EXPORT DECLARATIONS ($export) & WORKED EXAMPLES

```vetra
$export: {
    $obj: {MpmcRingBuffer, SpscRing, MpscQueue, TreiberStack, MsQueue, StealDeque, HazardDomain, EpochDomain, RcuCell, AtomicShared, UnbufferedChannel, BoundedChannel, UnboundedChannel, PriorityChannel, OneshotChannel, BroadcastChannel, WatchChannel, SelectMultiplexer, RoutineWaitGroup, WorkerPoolCoordinator, TrafficControllerBarrier, CountingSemaphore, CountDownLatch, Phaser, Exchanger, SeqLock, StampedLock, SpinLock, TicketLock, McsLock, RwSpinLock, Once, OnceCell, LazyLock, Parker, LongAdder, CancelSource, CancelToken, RoutineLocal, ThreadLocal},
    $enum: { MemoryOrder, MemScope, SyncError, StealResult },
    $fn: { memory_fence, fence_scoped, compiler_fence, spin_loop_hint, kill_dependency, channel_unbuffered, channel_bounded, channel_unbounded, channel_priority, oneshot, broadcast, watch },
    $struct: {SpscProducer, SpscConsumer, Sender, Receiver, WeakSender, PrioritySender, OneshotSender, OneshotReceiver, BroadcastSender, BroadcastReceiver, WatchSender, WatchReceiver, PoolStats, Stamp, SpinGuard, TicketGuard, McsGuard, McsNode, ReadGuard, WriteGuard, Unparker, CancelRegistration, RcuReadGuard, AtomicBool, AtomicFlag, AtomicU8, AtomicI8, AtomicU16, AtomicI16, AtomicU32, AtomicI32, AtomicU64, AtomicI64, AtomicU128, AtomicI128, AtomicUsize, AtomicIsize, AtomicF32, AtomicF64, AtomicPtr, CachePadded, Unsent, SelectOutcome, HazardGuard, EpochHandle, EpochGuard, $state_chan_empty, $state_chan_readable, $state_chan_writable, $state_chan_full, $state_chan_closed, $state_pool_idle, $state_pool_active, $state_pool_stealing, $state_pool_throttled, $state_bar_gathering, $state_bar_tripped, $state_bar_broken, $state_once_uninit, $state_once_running, $state_once_done, $state_once_poisoned},
    $stmac: {channel_coordination_fsm, worker_pool_coord_fsm, barrier_cycle_fsm, once_cell_fsm}
}
```

```vetra
at $env:$path::$default <- "std.sync" get { "SeqLock", "AtomicU64", "MemoryOrder" }

$fn:"read_shared_clock_calibration"(&SeqLock[u64] cal_lock) -> u64 {
    $ret cal_lock.read_optimistic();
}
```

## 9.1 Worked Example: Pipeline With Bounded Channel, Deadline and Cancellation

```vetra
$use: $std::sync::{channel_bounded, Sender, Receiver, CancelSource, CancelToken, RoutineWaitGroup, SyncError};
$use: $std::time::{Deadline, Duration};

$async $fn:"producer"(Sender[u64] tx, u64 count, CancelToken cancel) -> Result[$void, SyncError] {
    $var: u64 i <- 0u;
    while (i < count) {
        match (await tx.send(i, Option::Some(Deadline::after(Duration::from_millis(50u))), Option::Some(cancel.clone()))) {
            case Ok(_): { i <- i + 1u; }
            case Err(unsent): {
                if (unsent.reason == SyncError::ERR_SYNC_WAIT_TIMEOUT) { continue; }   # backpressure: retry the same value
                $ret Err(unsent.reason);                                               # closed or cancelled
            }
        }
    }
    tx.close();
    $ret Ok($void);
}

$async $fn:"consumer"(Receiver[u64] rx, CancelToken cancel) -> Result[u64, SyncError] {
    $var: u64 sum <- 0u;
    while (true) {
        match (await rx.recv(Option::None, Option::Some(cancel.clone()))) {
            case Ok(v): { sum <- sum + v; }
            case Err(SyncError::ERR_SYNC_DISCONNECTED): { $ret Ok(sum); }
            case Err(e): { $ret Err(e); }
        }
    }
    $ret Ok(sum);
}

$test: "bounded_pipeline_sums_0_to_999" {
    $var: (Sender[u64], Receiver[u64]) ch <- channel_bounded[u64](64u).unwrap();
    $var: CancelSource src <- CancelSource::new();
    $var: $handle[Result[$void, SyncError]] p <- ~> producer(ch.0, 1000u, src.token());
    $var: $handle[Result[u64, SyncError]] c <- ~> consumer(ch.1, src.token());
    assert_eq(await p, Ok($void));
    assert_eq(await c, Ok(499500u));
}
```

## 9.2 Worked Example: Lock-Free Statistics With `LongAdder` and `SeqLock` Snapshot

```vetra
$struct: StatsSnapshot { $field: u64 requests; $field: u64 errors; $field: f64 p99_ms; }

$class: "RequestStats" {
    $field: LongAdder requests;
    $field: LongAdder errors;
    $field: SeqLock[StatsSnapshot] published;

    $fn:"record"(bool ok) -> $void {
        $cslf.requests.increment();
        if (!ok) { $cslf.errors.increment(); }
    }
    $fn:"publish"(f64 p99_ms) -> $void {                # single publisher routine
        $cslf.published.write_exclusive(StatsSnapshot {
            requests: $cslf.requests.sum() as u64,
            errors:   $cslf.errors.sum() as u64,
            p99_ms:   p99_ms
        });
    }
    $fn:"snapshot"() -> StatsSnapshot { $ret $cslf.published.read_optimistic(); }   # wait-free for readers in the common case
}
```

## 9.3 Worked Example: Hazard-Protected Treiber Pop (reference implementation sketch)

```vetra
$fn:"hp_pop"[T](&AtomicPtr[Node[T]] head, &HazardDomain hd) -> Result[Option[T], SyncError] {
    while (true) {
        $var: HazardGuard[Node[T]] g <- hd.protect(head)?;          # publish + validate
        $var: *mut Node[T] top <- g.get();
        if (top == null) { $ret Ok(Option::None); }
        $var: *mut Node[T] next <- (*top).next.load(MemoryOrder::Relaxed);
        match (head.compare_exchange_weak(top, next, MemoryOrder::AcqRel, MemoryOrder::Relaxed)) {
            case Ok(_): {
                $var: T value <- ptr_read(&(*top).value);
                hd.retire_ptr(top as *mut void, free_node[T]);       # freed only when no hazard slot holds `top`
                $ret Ok(Option::Some(value));
            }
            case Err(_): { spin_loop_hint(); }
        }
    }
    $ret Ok(Option::None);
}
```

---

# 10. TESTS, BENCHMARKS & VERIFICATION GUIDANCE

```vetra
at $env:$path::$default <- "std.sync" get { "TrafficControllerBarrier", "CountingSemaphore", "SyncError" }

$async $fn:"verify_barrier_and_semaphore"() -> Result[$void, SyncError] {
    $var: TrafficControllerBarrier barrier <- TrafficControllerBarrier::new(1u)?;
    $var: u64 idx <- await barrier.arrive_and_wait()?;
    assert_eq(idx, 0u);                                   # sole party is the leader
    assert_eq(barrier.generation(), 1u);

    $var: CountingSemaphore sem <- CountingSemaphore::new(2u, 4u)?;
    assert_true(sem.try_acquire(2u));
    assert_true(!sem.try_acquire(1u));
    sem.release(1u)?;
    assert_true(sem.try_acquire(1u));
    assert_eq(sem.release(9u), Err(SyncError::ERR_SYNC_SEMAPHORE_OVERFLOW));
    $ret Ok($void);
}

$test: "atomic_cas_and_orders" {
    $var: AtomicU64 a <- AtomicU64::new(5u);
    assert_eq(a.compare_exchange(5u, 7u, MemoryOrder::AcqRel, MemoryOrder::Acquire), Ok(5u));
    assert_eq(a.compare_exchange(5u, 9u, MemoryOrder::AcqRel, MemoryOrder::Acquire), Err(7u));
    assert_eq(a.fetch_add(u64::MAX, MemoryOrder::Relaxed), 7u);   # wraps: 7 + MAX == 6
    assert_eq(a.load(MemoryOrder::Relaxed), 6u);
}

$test: "mpmc_ring_fifo_and_full" {
    $var: MpmcRingBuffer[u32] q <- MpmcRingBuffer::new(4u).unwrap();
    for ($var: u32 i in 0u..4u) { assert_true(q.push(i)); }
    assert_true(!q.push(99u));                            # full
    assert_eq(q.pop(), Option::Some(0u));
    assert_true(q.push(99u));
}

$test: "once_cell_reentrancy_detected" {
    $var: OnceCell[u32] cell <- OnceCell::new();
    $var: auto r <- await cell.get_or_try_init($lambda: Err(SyncError::ERR_SYNC_ONCE_REENTRANT));     # stands for an initialiser that re-entered `cell`
    assert_eq(r, Err(SyncError::ERR_SYNC_ONCE_REENTRANT));
    assert_true(cell.get().is_none());
}

$bench: "mpmc_ring_push_pop"(iterations: 5_000_000, warmup: 500_000) {
    $var: MpmcRingBuffer[u64] q <- MpmcRingBuffer::new(1024u).unwrap();
    q.push(1u);
    $std::bench::black_box(q.pop());
}

$bench: "atomic_fetch_add_relaxed"(iterations: 50_000_000, warmup: 1_000_000) {
    $var: AtomicU64 a <- AtomicU64::new(0u);
    $std::bench::black_box(a.fetch_add(1u, MemoryOrder::Relaxed));
}
```

- **Litmus tests**: ship `store buffering`, `message passing`, `load buffering`, `IRIW`, `CoRR` (table in language reference Section 15.1) as `$test` fixtures under `--sched-fuzz` with the herd7-style outcome set per target; a failing forbidden outcome fails the target's conformance suite.
- **Stress**: `loom`-style exhaustive interleaving for structures with `<= 3` threads and `<= 6` operations each (`vetra test --model-check`); fuzz `$fuzz: "mpmc_ops"` driven by random op sequences checked against a sequential `$queue` model (linearizability by Wing-Gong).
- **Sanitizers**: `--sanitize thread` instruments atomics and locks (`TSan`-compatible happens-before), `--sanitize memory` validates reclamation (no use-after-retire).

---

# 11. CROSS-LANGUAGE MIGRATION TABLE

| Need | C11 | C++23 | Java 21 | Python 3.13 | Rust 2024 | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Atomic counter | `atomic_fetch_add_explicit` | `std::atomic<T>::fetch_add` | `AtomicLong.getAndAdd` | `itertools.count` + lock (no atomics) | `AtomicU64::fetch_add` | `AtomicU64::fetch_add(d, MemoryOrder::Relaxed)` |
| Publish flag | `atomic_store_explicit(release)` | same | `volatile` write | n/a (GIL) / `threading.Event` | `store(Release)` | `store(v, MemoryOrder::Release)` |
| Fence | `atomic_thread_fence` | same | `VarHandle.fullFence` | n/a | `fence` | `memory_fence(order)` / `$fence` |
| Spin-wait hint | `_mm_pause` | `std::this_thread::yield` / `_mm_pause` | `Thread.onSpinWait` | n/a | `std::hint::spin_loop` | `spin_loop_hint()` |
| Bounded MPMC queue | custom | `moodycamel` / TBB | `ArrayBlockingQueue` | `queue.Queue(maxsize)` | `crossbeam ArrayQueue` | `MpmcRingBuffer[T]` / `BoundedChannel[T]` |
| Go-style channel | n/a | n/a | `SynchronousQueue` | `asyncio.Queue` | `mpsc::sync_channel` | `channel_bounded[T](n)` / `$chan[T, cap: n]` |
| Select on channels | n/a | n/a | n/a | `asyncio.wait(FIRST_COMPLETED)` | `select!` | `$select { case ... }` |
| Wait group | n/a | `std::latch` | `CountDownLatch` | `threading.Barrier` / manual | `WaitGroup` (crossbeam) | `RoutineWaitGroup` / `CountDownLatch` |
| Cyclic barrier | `pthread_barrier_t` | `std::barrier` | `CyclicBarrier` | `threading.Barrier` | `std::sync::Barrier` | `TrafficControllerBarrier` |
| One-time init | `pthread_once` / `call_once` (C11) | `std::call_once` | holder class | module import | `OnceLock` | `OnceCell[T]` / `Once` |
| Lazy global | function-local static | function-local static | `Holder.INSTANCE` | module global | `LazyLock` | `LazyLock[T]` |
| Thread-local | `_Thread_local` | `thread_local` | `ThreadLocal` | `threading.local` | `thread_local!` | `ThreadLocal[T]` / `RoutineLocal[T]` / `$tls` (PENDING R2-A1-15) |
| Cancellation | none | `std::stop_token` | `Thread.interrupt` | `asyncio.Task.cancel` | `CancellationToken` | `CancelSource` / `CancelToken` |
| Hazard/epoch reclamation | none | `hazard_pointer` (C++26) | GC | GC | `crossbeam-epoch` | `HazardDomain` / `EpochDomain` |
| Read-mostly snapshot | none | `atomic<shared_ptr>` | `AtomicReference` | rebind global | `ArcSwap` | `AtomicShared[T]` / `RcuCell[T]` |
| Striped counter | none | none | `LongAdder` | none | none | `LongAdder` |
