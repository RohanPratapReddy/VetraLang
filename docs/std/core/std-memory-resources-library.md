# MEMORY RESOURCES, LOW-LEVEL NEW & SCOPED ALLOCATORS LIBRARY ($std::memory)

- **NOTE**: This specification defines the complete Standard Memory Management & PMR Library (`$std::memory`, aliased as `$std::pmr`), covering `<memory>` (allocator traits, `UniquePtr`, `SharedPtr`, `WeakPtr`, atomic smart pointers, `construct_at`, `destroy_at`, the full `uninitialized_*` family, `to_address`, `align`, `assume_aligned`, uses-allocator construction), `<new>` (aligned/nothrow allocation primitives, `AlignVal`, `NewHandler`, `launder`, hardware cache interference sizes), `<memory_resource>` (PMR `MemoryResource`, `PolymorphicAllocator`, `SynchronizedPoolResource`, `UnsynchronizedPoolResource`, `MonotonicBufferResource`, plus the Vetra tier/arena/stats/guard resources) and `<scoped_allocator>` (`ScopedAllocatorAdaptor`) -- integrated directly with `$vmem` tiers and [`std-mem-library.md`](std-mem-library.md).
- **NOTE**: For exhaustive bulk/uninitialized memory intrinsics (`MaybeUninit`, `ManuallyDrop`, `Layout`, `Pin`, `secure_zero`) and all safety type castings (`bit_cast`, `Pod`, `$dyn_cast`, `checked_cast`, `$transmute`), see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`$std::memops` / `$std::cast`). The *native* Vetra ownership types (`Unique[T]`, `Shared[T]`, `Weak[T]`, `Pinned[T]`) and the `Allocator` **trait** live in [`std-mem-library.md`](std-mem-library.md); this document provides the C++-shaped facade (`UniquePtr`, `SharedPtr`, `WeakPtr`, `StdAllocator[T]`, PMR) on top of them and the bridges between the two worlds (Section 4.5).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: the six canonical `$vmem` tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) are used throughout; aliases resolve per the table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md). Errors are the typed `$enum` `MemResError` (Section 9.2, band `E14480..E14499`); the former ordinal ids `ERR_PMR_001`..`ERR_PMR_006` are documented aliases. The C++ type `Allocator[T]` of the earlier text is renamed `StdAllocator[T]` because `Allocator` is the **trait** of `$std::mem` (name clash in the prelude).

## Table of contents

1. Architecture, naming bridge & execution classes
2. Smart pointers, allocator traits & uninitialized operations (`<memory>`)
3. Low-level `new`, alignment & cache-interference constants (`<new>`)
4. Polymorphic memory resources (`<memory_resource>`) and Vetra resources
5. Scoped allocator adaptor (`<scoped_allocator>`) and uses-allocator construction
6. Formal state machines (`$stmac`)
7. Export declarations (`$export`)
8. Worked examples
9. Extended API reference: PMR contracts, errors, safety, parity, tests & migration

---

# 1. ARCHITECTURE, NAMING BRIDGE & EXECUTION CLASSES

| Sub-Namespace | C++ Header Mapping | Core Components | `$vmem` Binding |
| :--- | :--- | :--- | :--- |
| **`$std::memory::smart`** | `<memory>` | `UniquePtr`, `UniquePtrArray`, `SharedPtr`, `WeakPtr`, `AtomicSharedPtr`, `AtomicWeakPtr`, `EnableSharedFromThis`, `OwnerLess`, `StdAllocator`, `AllocatorTraits`, `PointerTraits`, `make_unique`, `make_shared`, `construct_at`, `destroy_at`, `destroy`, `destroy_n`, `uninitialized_*`, `to_address`, `align`, `assume_aligned` | `$vmem.$tier2_dram` |
| **`$std::memory::new`** | `<new>` | `AlignVal`, `NoThrow`, `BadAlloc`, `BadArrayNewLength`, `NewHandler`, `allocate_raw`, `deallocate_raw`, `launder`, hardware interference constants | CPU L1 / DRAM |
| **`$std::memory::pmr`** | `<memory_resource>` | `MemoryResource`, `PolymorphicAllocator`, `PoolOptions`, `SynchronizedPoolResource`, `UnsynchronizedPoolResource`, `MonotonicBufferResource`, `NewDeleteResource`, `NullResource`, `TierResource`, `AllocatorResource`, `StatsResource`, `GuardResource` | `$vmem` Tier 0-5 |
| **`$std::memory::scoped`** | `<scoped_allocator>` | `ScopedAllocatorAdaptor[Outer, Inner...]`, `uses_allocator`, `uses_allocator_construction_args` | Propagated Outer Tier |

## 1.1 Execution classes (Hyper-Async contract)

No function of this library parks an OS `$thread`. Every API is exactly one of the following classes:

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | all pointer-wrapper operations, `UniquePtr.*`, `SharedPtr.*` (atomic RMW on the control block is a hardware operation, not a park), `construct_at`, `destroy_*`, `uninitialized_*`, `MonotonicBufferResource.allocate` (bump), pool `allocate`/`deallocate` fast paths, `align`, `assume_aligned`, `launder`, `new_handler` invocation | runs on the caller; never parks; allocation fast paths are lock-free per core |
| **ASYNC** | `*_async` forms of every refill/spill path: `allocate_raw_async` (request `>= huge_threshold`, default 2 MiB, or a tier that is not `$tier2_dram`), `TierResource.allocate_async` (page population, HMM/DMA first touch, `$tier3_cxl`/`$tier5_storage` mapping), `PoolResource.reserve_async`, upstream chunk refill whose upstream is an `ASYNC` resource | return `$handle[Result[T, MemResError]]`; `await` parks only the awaiting `$routine`; completion via `$intr_cycle`. The synchronous names below are the fast path and return `Err(ERR_MEMRES_WOULD_BLOCK)` instead of waiting when the fast path cannot satisfy the request and the call site is inside a no-wait region (`$isr`, `$nano_routine @tc_priority(p0)`) |
| **SYNC-GATE** | none introduced here | `AtomicSharedPtr` and `SharedPtr` use hardware atomics (a `SeqCst` RMW is *not* a gate). The page-table/TLB commit of a freshly mapped chunk and constant-time zeroization (`GuardResource` with `zero_on_free`) are the engine gates already owned by [`std-mem-library.md`](std-mem-library.md) Section 1.1 and reused unchanged |

## 1.2 Hyper-Async interplay rules

1. A `MemoryResource` handed to a `$routine` must be `Send`; a `$micro_routine` frame may only own an `UnsynchronizedPoolResource`/`MonotonicBufferResource` created on the same worker (thread-confined resources carry a `worker_id` stamp checked in the debug profile, `ERR_MEMRES_THREAD_CONFINED`).
2. `$await` inside the body of `construct`/`destroy` customisation points is rejected statically (`E3000`-range concurrency diagnostic): construction and destruction run to completion on the calling routine.
3. Resources are `$drop`-ordered: containers allocate from the resource, therefore the resource must be declared **before** (and dropped after) every container using it; the borrow checker enforces this through the `'r` region of `PolymorphicAllocator['r, T]` (lifetimes per the lifetime section of the struct/classes conventions).

---

# 2. SMART POINTERS, ALLOCATOR TRAITS & UNINITIALIZED OPS (`<memory>`)

## 2.1 `StdAllocator[T]`, `AllocatorTraits` and `PointerTraits`

```vetra
# C++ std::allocator<T>: stateless, equal-to-all-instances, backed by the engine's default allocator.
$class: "StdAllocator"[T] {
    $fn:"new"() -> StdAllocator[T];
    $fn:"allocate"(u64 n) -> Result[*mut T, MemResError];      # n * size_of[T] with checked multiplication
    $fn:"allocate_at_least"(u64 n) -> Result[AllocationResult[T], MemResError];   # C++23: may return more than n
    $fn:"deallocate"(*mut T p, u64 n) -> void;                 # n MUST equal the allocate count (debug profile checks)
    $fn:"max_size"() -> u64;                                         # floor(isize::MAX / size_of[T])
    $fn:"rebind"[U]() -> StdAllocator[U];
}

$struct: AllocationResult[T] { $field: *mut T ptr; $field: u64 count; }

$struct: AllocatorTraits[Alloc] {
    $type: ValueType;
    $type: Pointer;
    $type: ConstPointer;
    $type: SizeType;
    $type: DifferenceType;
    # propagation / equality policy (all compile-time constants; defaults in brackets)
    $const: bool PROPAGATE_ON_CONTAINER_COPY_ASSIGNMENT;   # [false]
    $const: bool PROPAGATE_ON_CONTAINER_MOVE_ASSIGNMENT;   # [false]
    $const: bool PROPAGATE_ON_CONTAINER_SWAP;              # [false]
    $const: bool IS_ALWAYS_EQUAL;                          # [true when Alloc is an empty type]

    $fn:"allocate"(&mut Alloc a, u64 n) -> Result[*mut u8, MemResError];
    $fn:"allocate_hint"(&mut Alloc a, u64 n, *const void hint) -> Result[*mut u8, MemResError];   # hint ignored unless Alloc defines it
    $fn:"deallocate"(&mut Alloc a, *mut u8 p, u64 n) -> void;
    $fn:"construct"[T](&mut Alloc a, *mut T p, *args) -> void;            # uses-allocator construction (Section 5.2)
    $fn:"destroy"[T](&mut Alloc a, *mut T p) -> void;
    $fn:"max_size"(&Alloc a) -> u64;
    $fn:"select_on_container_copy_construction"(&Alloc a) -> Alloc;       # [returns a.clone()]
    $fn:"rebind"[U](&Alloc a) -> Alloc;                                   # rebind_alloc / rebind_traits
}

$struct: PointerTraits[Ptr] {
    $type: Pointer;
    $type: ElementType;
    $type: DifferenceType;
    $fn:"pointer_to"(&ElementType r) -> Pointer;
    $fn:"to_address"(Pointer p) -> *mut ElementType;                      # O(1); `fancy` pointers (tier-tagged) strip the tag here
}
```

- **Fancy pointers**: in Vetra every `$vmem` pointer is a *logical* pointer. `PointerTraits[TierPtr[T]]::to_address` resolves the logical address to a CPU-visible address **only** for a CPU-resident tier (`$tier0_cache`, `$tier2_dram`, mapped `$tier3_cxl`/`$tier4_zram`); for `$tier1_vram` it returns `Err` through the `try_` variant `PointerTraits::try_to_address` (ERR_MEMRES_TIER_NOT_ADDRESSABLE). Raw dereference of a device pointer is rejected at compile time by the cross-tier cast rule of the memops library.
- `IS_ALWAYS_EQUAL` is what lets container move-assignment skip element-wise moves and what makes `StdAllocator` zero-sized.
- `allocate_at_least` exists so that `$list`/`String` can adopt the real capacity (size-class rounding) without a second query.

## 2.2 `UniquePtr`, `UniquePtrArray` and deleters

```vetra
$struct: DefaultDelete[T] {}
$struct: DefaultDeleteArray[T] {}

$class: "UniquePtr"[T, Deleter <- DefaultDelete[T]] {
    $field: *mut T ptr;
    $field: Deleter deleter;                          # empty deleters occupy no storage (EBO analogue): size_of == size_of[*mut T]
    $fn:"new"(*mut T p, Deleter d <- Deleter::default()) -> UniquePtr[T, Deleter];
    $fn:"null"() -> UniquePtr[T, Deleter];
    $fn:"get"() -> *mut T;
    $fn:"get_deleter"() -> &Deleter;
    $fn:"release"() -> *mut T;               # relinquishes ownership, no delete
    $fn:"reset"(*mut T p <- null) -> void; # deletes the old pointee after installing p
    $fn:"swap"(&mut UniquePtr[T, Deleter] other) -> void;
    $fn:"is_null"() -> bool;                     # contextual conversion to bool in C++
    $fn:"as_ref"() -> Option[&T];
    $fn:"as_mut"() -> Option[&mut T];
    $fn:"into_unique"() -> Unique[T];             # bridge to $std::mem::Unique (only when Deleter is DefaultDelete)
}

# C++ unique_ptr<T[]>: array form, tracks length (C++ does not), bounds-checked indexing
$class: "UniquePtrArray"[T] {
    $field: *mut T ptr;
    $field: u64 len;
    $fn:"get"() -> *mut T;
    $fn:"len"() -> u64;
    $fn:"index"(u64 i) -> Result[&T, MemResError];            # ERR_MEMRES_OUT_OF_RANGE
    $fn:"index_mut"(u64 i) -> Result[&mut T, MemResError];
    $fn:"as_slice"() -> &[T];
    $fn:"as_mut_slice"() -> &mut [T];
    $fn:"release"() -> (*mut T, u64);
    $fn:"reset"() -> void;
}
```

- `UniquePtr` is move-only; copying is a compile error. Dropping calls `deleter(ptr)` iff `ptr != null`, exactly once. A custom deleter may be a plain `$fn(*mut T) -> void`, a closure, or a stateful struct; a **throwing** (panicking) deleter during `$drop` follows the double-panic rule of the error document (abort).
- `make_unique[T](args...)` value-initialises (zero for scalars), `make_unique_for_overwrite[T]()` leaves scalars uninitialised (C++20), `make_unique_array[T](n)` / `make_unique_array_for_overwrite[T](n)` build a `UniquePtrArray` with a **checked** `n * size_of[T]`.
- Comparison, hashing (`$std::hash::hash(ptr_value)`), and ordering of `UniquePtr` compare the stored address; `owner_before` is not needed (unique ownership).

## 2.3 `SharedPtr`, `WeakPtr`, `EnableSharedFromThis`, `OwnerLess`

```vetra
$class: "SharedPtr"[T] {
    $field: *mut T ptr;                       # stored pointer (may differ from the owned one: aliasing constructor)
    $field: *void ctrl_block;                 # [strong: $atomic[u64]][weak: $atomic[u64]][deleter][allocator]

    $fn:"from_raw"(*mut T p) -> Result[SharedPtr[T], MemResError];                          # allocates a control block
    $fn:"from_raw_with"[D](*mut T p, D deleter) -> Result[SharedPtr[T], MemResError];       # D runs when strong hits 0
    $fn:"aliasing"[U](&SharedPtr[U] owner, *mut T stored) -> SharedPtr[T];                  # shares owner's control block
    $fn:"clone"() -> SharedPtr[T];                                                     # strong += 1 (Relaxed)
    $fn:"get"() -> *mut T;
    $fn:"use_count"() -> u64;                                                          # observational only, never a synchronisation tool
    $fn:"unique"() -> bool;                                                            # C++ removed in C++20; kept as use_count == 1 sugar
    $fn:"reset"() -> void;
    $fn:"swap"(&mut SharedPtr[T] other) -> void;
    $fn:"owner_before"[U](&SharedPtr[U] other) -> bool;                              # ownership-based strict weak order
    $fn:"owner_hash"() -> u64;
    $fn:"owner_equal"[U](&SharedPtr[U] other) -> bool;
    $fn:"downgrade"() -> WeakPtr[T];
    $fn:"into_shared"() -> Shared[T];                                                   # bridge to $std::mem::Shared (same control-block layout)
}

$class: "WeakPtr"[T] {
    $fn:"new"() -> WeakPtr[T];
    $fn:"expired"() -> bool;
    $fn:"lock"() -> Option[SharedPtr[T]];       # CAS loop on strong; never resurrects a dropped value (C++ returns an empty shared_ptr)
    $fn:"use_count"() -> u64;
    $fn:"reset"() -> void;
    $fn:"owner_before"[U](&WeakPtr[U] other) -> bool;
}

$class: "EnableSharedFromThis"[T] {
    $fn:"shared_from_this"() -> Result[SharedPtr[T], MemResError];    # ERR_MEMRES_NOT_SHARED_OWNED before a SharedPtr owns $cslf
    $fn:"weak_from_this"() -> WeakPtr[T];
}

$struct: OwnerLess {}                                    # comparator: orders SharedPtr/WeakPtr by owner, so mixed maps work
```

- **Casts** (`static_pointer_cast`, `dynamic_pointer_cast`, `const_pointer_cast`, `reinterpret_pointer_cast`): `shared_ptr_static_cast[U, T](&SharedPtr[T]) -> SharedPtr[U]` (only for compile-time related types), `shared_ptr_dyn_cast[U, T](&SharedPtr[T]) -> Option[SharedPtr[U]]` (RTTI check via the cast library `$dyn_cast`, result shares the control block), `shared_ptr_const_cast`/`shared_ptr_reinterpret_cast` (the latter `$unsafe`).
- **Control block**: one `$atomic[u64]` strong count, one weak count (strong owners together hold one implicit weak). `strong -> 0` runs the deleter in place on the dropping routine; `weak -> 0` frees the block. Counts saturate-trap (`ERR_MEMRES_REFCOUNT_OVERFLOW`) above `u64::MAX/2`.
- **`make_shared[T](args)`** fuses object and control block in one allocation: one `allocate`, better locality, but the storage is only freed when the last weak reference dies; `allocate_shared[T, A](a, args)` does the same through allocator `A` (the control block remembers a rebound copy of `a`). `make_shared_for_overwrite[T]()` and `make_shared_array[T](n)` (C++20 `shared_ptr<T[]>`) exist; the array form stores `n` in the control block.
- **Memory orders**: increment `Relaxed`; decrement `Release`; the dropper that observes `1 -> 0` issues an `Acquire` fence before running the deleter (identical to `Arc`).
- **Cycles** leak exactly as in C++/Rust: break them with `WeakPtr`. A debug-profile `LeakTracker` (see `std-mem-library.md` Section 7) reports unreachable cycles at process exit.

## 2.4 Atomic smart pointers (`std::atomic<shared_ptr>`, `atomic<weak_ptr>`) and `out_ptr`

```vetra
$class: "AtomicSharedPtr"[T] {
    $field: $atomic[u128] tagged_slot;            # {ptr, 16-bit ABA tag, spin-free split refcount}; falls back to a sharded lock table when no 128-bit CAS
    $fn:"new"(SharedPtr[T] initial <- SharedPtr[T]::null()) -> AtomicSharedPtr[T];
    $fn:"load"(MemoryOrder ord <- MemoryOrder::SeqCst) -> SharedPtr[T];
    $fn:"store"(SharedPtr[T] desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> void;
    $fn:"exchange"(SharedPtr[T] desired, MemoryOrder ord <- MemoryOrder::SeqCst) -> SharedPtr[T];
    $fn:"compare_exchange_strong"(&mut SharedPtr[T] expected, SharedPtr[T] desired) -> bool;   # compares owner AND stored pointer
    $fn:"compare_exchange_weak"(&mut SharedPtr[T] expected, SharedPtr[T] desired) -> bool;
    $fn:"wait"(SharedPtr[T] old, MemoryOrder ord <- MemoryOrder::SeqCst) -> $handle[$void];     # ASYNC: parks the routine while value == old
    $fn:"notify_one"() -> void;
    $fn:"notify_all"() -> void;
    $fn:"is_lock_free"() -> bool;
}

$class: "AtomicWeakPtr"[T] { $fn:"load"() -> WeakPtr[T]; $fn:"store"(WeakPtr[T] w) -> void; $fn:"exchange"(WeakPtr[T] w) -> WeakPtr[T]; }

# C++23 out_ptr / inout_ptr: adapters that let C-style `T**` out-parameters feed smart pointers safely
$class: "OutPtr"[SP, P]   { $fn:"new"(&mut SP sp) -> OutPtr[SP, P];   $fn:"as_out"() -> *mut *mut P; }   # $drop resets sp with the written pointer
$class: "InOutPtr"[SP, P] { $fn:"new"(&mut SP sp) -> InOutPtr[SP, P]; $fn:"as_inout"() -> *mut *mut P; } # releases sp first, then resets with the result
```

`AtomicSharedPtr.load` is the copy-on-read lock-free read side used for RCU-style configuration swaps; `store`/`exchange` publish with `Release` or stronger. Equivalent patterns elsewhere: Rust `arc-swap`, Java `AtomicReference[T]` over GC objects, C++20 `std::atomic<std::shared_ptr<T>>`.

## 2.5 Construction, destruction and the `uninitialized_*` family

```vetra
$fn:"construct_at"[T](*mut T location, *args) -> *mut T;                   # placement-new; location must be properly aligned storage for T
$fn:"destroy_at"[T](*mut T location) -> void;                              # runs T::$drop in place, storage untouched
$fn:"destroy"[FwdIter](FwdIter first, FwdIter last) -> void;
$fn:"destroy_n"[FwdIter](FwdIter first, u64 n) -> FwdIter;

# Every uninitialized_* algorithm is exception-safe: if element k's construction panics/returns Err, elements [0, k) are destroyed in reverse order before the error is propagated.
$fn:"uninitialized_default_construct"[FwdIter](FwdIter first, FwdIter last) -> void;     # default-init: scalars left indeterminate
$fn:"uninitialized_default_construct_n"[FwdIter](FwdIter first, u64 n) -> FwdIter;
$fn:"uninitialized_value_construct"[FwdIter](FwdIter first, FwdIter last) -> void;       # value-init: scalars zeroed
$fn:"uninitialized_value_construct_n"[FwdIter](FwdIter first, u64 n) -> FwdIter;
$fn:"uninitialized_fill"[FwdIter, T](FwdIter first, FwdIter last, &T value) -> void;
$fn:"uninitialized_fill_n"[FwdIter, T](FwdIter first, u64 n, &T value) -> FwdIter;
$fn:"uninitialized_copy"[InIter, FwdIter](InIter first, InIter last, FwdIter d_first) -> FwdIter;
$fn:"uninitialized_copy_n"[InIter, FwdIter](InIter first, u64 n, FwdIter d_first) -> (InIter, FwdIter);
$fn:"uninitialized_move"[InIter, FwdIter](InIter first, InIter last, FwdIter d_first) -> FwdIter;
$fn:"uninitialized_move_n"[InIter, FwdIter](InIter first, u64 n, FwdIter d_first) -> (InIter, FwdIter);
$fn:"uninitialized_relocate"[T](*mut T src, u64 n, *mut T dst) -> void;                  # bitwise move for trivially-relocatable T (C++26 trivial relocation analogue)

$fn:"to_address"[Ptr](Ptr p) -> *mut u8;                                   # fancy-pointer -> raw
$fn:"addressof"[T](&T r) -> *const T;                                      # defeats user `&`-overloads (none exist in Vetra; kept for porting parity)
$fn:"align"(u64 alignment, u64 size, &mut *mut void ptr, &mut u64 space) -> *mut void;   # std::align: bumps ptr to next aligned slot if size fits in space, else null
$fn:"assume_aligned"[N: u64, T](*mut T ptr) -> *mut T;                     # compile-time promise: UB-free only if ptr % N == 0 (debug profile asserts)
```

- Complexities: all `O(n)`; `uninitialized_copy`/`move` over `Pod` element types lower to one `memcpy`/`memmove` (`$std::memops::mem_copy`), `uninitialized_fill` of a zero value lowers to `memset`, `uninitialized_value_construct` for scalars to `mem_zero`.
- **Ranges overloads** (`std::ranges::uninitialized_*`) are the same functions taking an `$iter`/slice pair; the iterator/sentinel pair form is covered by `FwdIter` generics (`std-iterators-and-algorithms-library.md`).
- `std::pointer_safety`, `declare_reachable`, `declare_no_pointers` are N-A (removed in C++23; Vetra has no conservative GC).
- `align` mutates both `ptr` and `space` only on success. With `space < size + padding` it returns null and leaves them unchanged.

## 2.6 Rust / Java / Python correspondence for ownership types

| Concept | C++ | Rust | Java | Python | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Unique owner | `unique_ptr<T>` | `Box<T>` | (GC) | (GC) | `UniquePtr[T]` / native `Unique[T]` |
| Shared owner | `shared_ptr<T>` | `Arc<T>` / `Rc<T>` | strong reference | reference | `SharedPtr[T]` / native `Shared[T]` (single-thread `Rc` analogue: `Shared[T]` with `$local` placement) |
| Non-owning observer | `weak_ptr<T>` | `Weak<T>` | `WeakReference` | `weakref.ref` | `WeakPtr[T]` |
| Atomic swap of shared state | `atomic<shared_ptr>` | `arc_swap::ArcSwap` | `AtomicReference` | n/a | `AtomicSharedPtr[T]` |
| Cleaner/finaliser | destructor | `Drop` | `Cleaner` | `weakref.finalize` | `$drop` (deterministic) |
| Clone-on-write | n/a | `Cow<T>` / `Arc::make_mut` | n/a | n/a | `Shared::make_mut` (native) |
| Observer pointer | `observer_ptr` (TS) | `&T` / `NonNull<T>` | n/a | n/a | N-A: use `&T` / `NonNull[T]` |

---

# 3. LOW-LEVEL NEW, ALIGNMENT & CACHE INTERFERENCE CONSTANTS (`<new>`)

```vetra
# Hardware L1 Cache-Line Interference Constants (64-byte architecture; per-target override in Section 9.3)
$const: u64 hardware_destructive_interference_size  <- 64;   # Min offset to avoid false sharing
$const: u64 hardware_constructive_interference_size <- 64;   # Max size to promote true sharing

$struct: AlignVal { $field: u64 align_bytes; }
$struct: NoThrow  {}
$const: NoThrow nothrow <- NoThrow {};

$struct: BadAlloc            { $field: str message; $field: u64 requested_bytes; $field: u64 requested_align; }
$struct: BadArrayNewLength   { $field: str message; $field: u64 element_count; $field: u64 element_size; }

$fn:"allocate_raw"(u64 bytes, AlignVal alignment <- AlignVal { align_bytes: 16 }) -> Result[*mut void, BadAlloc];
$fn:"allocate_raw_nothrow"(u64 bytes, NoThrow tag) -> *mut void;                       # null on failure, never invokes the new handler
$fn:"allocate_raw_async"(u64 bytes, AlignVal alignment, VmemTier tier <- VmemTier::Tier2Dram) -> $handle[Result[*mut void, BadAlloc]];   # ASYNC (Section 1.1)
$fn:"allocate_array"[T](u64 count) -> Result[*mut T, BadArrayNewLength];               # checked count * size_of[T]
$fn:"deallocate_raw"(*mut void ptr, u64 bytes, AlignVal alignment) -> void;
$fn:"deallocate_raw_sized"(*mut void ptr, u64 bytes) -> void;                          # sized delete: bytes MUST equal the allocation size
$fn:"set_new_handler"(NewHandler handler) -> NewHandler;                               # returns the previous handler
$fn:"get_new_handler"() -> NewHandler;
$fn:"launder"[T](*mut T p) -> *mut T;                                                  # pointer-provenance barrier after in-place object replacement

$type: NewHandler <- Option[$fn() -> NewHandlerAction];
$enum: NewHandlerAction : u8 { Retry = 0, GiveUp = 1 }
```

- **Measured meaning of the constant** (Intel Xeon Gold 6230R VM, x86-64): four threads each incrementing their own 8-byte counter with `lock xadd` cost 67 ns per operation at an 8-byte stride, 49 ns at 32 bytes and 6.4 ns at 64 bytes; 128 and 256 bytes cost the same as 64 (6.5 ns), so `64` is sufficient there. The per-target override of 9.3 and `$std::sync::CACHE_LINE_PAD` carry the larger values (128 on Apple M-series, POWER; 256 on A64FX) where vendors document them; the executed evidence and the allocator consequences (pad per-thread headers, not the fields of one shared header) are in `std-mem-library.md` 3.1.1. A `MonotonicBufferResource` is single-writer by design (its not-thread-safe note): the thread-safe forms are one resource per worker (no atomics, 1.1 ns per request measured) or a `SynchronizedResource` decorator; a lock-free shared bump over one region is `ArenaAllocator::new_shared` and is not a `MemoryResource` variant (`PENDING CONVENTION R5-MEM-01`).

- **New-handler protocol** (`std::set_new_handler`): when `allocate_raw` fails it invokes the handler in a loop. The handler returns `Retry` (it freed something) or `GiveUp`; `GiveUp` or an absent handler yields `Err(BadAlloc)` (C++ throws `bad_alloc`; Vetra has no throwing allocation, an Err is returned). The handler runs on the **requesting** routine and must itself obey the exec-class rules (no `$await`). At most 8 retries per call, then `GiveUp` is forced (`ERR_MEMRES_NEW_HANDLER_LIVELOCK`).
- **Alignment**: `align_bytes` must be a power of two `>= 1`; the default 16 satisfies `max_align_t` on x86-64/AArch64. Over-aligned requests (`> 4096`) are served from page-granular chunks of the active resource.
- **Overflow**: `allocate_array[T](n)` computes `n * size_of[T]` with overflow check; failure is `Err(BadArrayNewLength)` (no wrap-around, unlike C `malloc(n*s)`).
- **Zero-size**: `allocate_raw(0, _)` returns a dangling, non-null, `align`-aligned pointer that must not be dereferenced; `deallocate_raw` of it is a no-op.
- **`launder`** is the only sanctioned way to obtain a pointer to a *new* object living in the storage of a destroyed one when the old pointer's provenance or `const`-ness would otherwise make optimisations assume the old value; for `Pod` types it is the identity at the machine level.
- C `malloc`/`calloc`/`realloc`/`free`/`aligned_alloc` are provided by [`std-clib-library.md`](std-clib-library.md) (`c_malloc`...) as raw FFI; Vetra code should use this section or an `Allocator`.

---

# 4. POLYMORPHIC MEMORY RESOURCES — PMR (`<memory_resource>`) & VETRA RESOURCES

## 4.1 `MemoryResource` interface and `PolymorphicAllocator`

```vetra
$struct: PoolOptions {
    $field: u64 max_blocks_per_chunk;          # 0 = implementation default (1024); capped at 1 << 20
    $field: u64 largest_required_pool_block;   # 0 = default (1 MiB); rounded up to a power of two; larger requests go to upstream directly
}

$trait: MemoryResource {
    # Public non-virtual interface (NVI) forwards to the do_* hooks after checking alignment/size invariants
    $fn:"allocate"(u64 bytes, u64 alignment <- 8) -> Result[*mut void, MemResError];
    $fn:"deallocate"(*mut void p, u64 bytes, u64 alignment <- 8) -> void;
    $fn:"is_equal"(&dyn MemoryResource other) -> bool;
    $fn:"do_allocate"(u64 bytes, u64 alignment) -> Result[*mut void, MemResError];
    $fn:"do_deallocate"(*mut void p, u64 bytes, u64 alignment) -> void;
    $fn:"do_is_equal"(&dyn MemoryResource other) -> bool;
    $fn:"tier"() -> VmemTier;                      # tier of the memory this resource hands out
    $fn:"stats"() -> Option[AllocStats];             # Some for resources that track; None otherwise
}

$class: "PolymorphicAllocator"['r, T <- u8] {
    $field: &'r mut dyn MemoryResource upstream_res;
    $fn:"new"(&'r mut dyn MemoryResource r) -> PolymorphicAllocator['r, T];
    $fn:"with_default"() -> PolymorphicAllocator['static, T];                 # uses get_default_resource()
    $fn:"allocate"(u64 n) -> Result[*mut T, MemResError];
    $fn:"deallocate"(*mut T p, u64 n) -> void;
    $fn:"allocate_bytes"(u64 nbytes, u64 align <- 8) -> Result[*mut void, MemResError];
    $fn:"deallocate_bytes"(*mut void p, u64 nbytes, u64 align <- 8) -> void;
    $fn:"allocate_object"[U](u64 n <- 1) -> Result[*mut U, MemResError];
    $fn:"deallocate_object"[U](*mut U p, u64 n <- 1) -> void;
    $fn:"new_object"[U](*args) -> Result[*mut U, MemResError];     # allocate_object + construct (uses-allocator, Section 5.2)
    $fn:"delete_object"[U](*mut U p) -> void;                      # destroy + deallocate_object
    $fn:"construct"[U](*mut U p, *args) -> void;
    $fn:"resource"() -> &dyn MemoryResource;
    $fn:"select_on_container_copy_construction"() -> PolymorphicAllocator['static, T];   # returns with_default(): never inherits a scoped resource
}

$fn:"new_delete_resource"() -> &'static mut dyn MemoryResource;     # process-wide singleton over the engine default allocator; thread-safe
$fn:"null_memory_resource"() -> &'static mut dyn MemoryResource;    # always Err(ERR_MEMRES_BAD_ALLOC)
$fn:"get_default_resource"() -> &'static mut dyn MemoryResource;    # atomic pointer load (Acquire)
$fn:"set_default_resource"(&'static mut dyn MemoryResource r) -> &'static mut dyn MemoryResource;   # atomic exchange (AcqRel); returns previous
```

- **NVI checks** (`allocate`): `alignment` must be a power of two (`ERR_MEMRES_ALIGNMENT_NOT_POW2`), `bytes > isize::MAX` -> `ERR_MEMRES_SIZE_OVERFLOW`. `deallocate` with `bytes`/`alignment` that differ from the allocation call is a contract violation detected by `GuardResource` (debug) and otherwise undefined behaviour of the allocator, not of the language.
- **`is_equal` semantics**: `a.is_equal(b)` is `true` iff memory allocated through `a` may be deallocated through `b`. The default `do_is_equal` is identity; `new_delete_resource` and `null_memory_resource` compare equal only to themselves; two `TierResource`s are equal iff same tier and same `upstream`.
- **Default-resource lifetime**: `set_default_resource(r)` requires `r` to outlive every container created afterwards that falls back to the default; the `'static` region of the parameter makes this a compile-time guarantee (use a leaked/`$static` resource).
- **Copy propagation**: `PolymorphicAllocator` never propagates on container copy/move/swap (`PROPAGATE_ON_CONTAINER_* == false`); a copy-constructed PMR container uses `with_default()`, so a heap-escaping copy cannot dangle onto a caller's stack-local `MonotonicBufferResource`. Move-assignment between containers with unequal resources degrades to element-wise move.

## 4.2 `MonotonicBufferResource`

```vetra
$class: "MonotonicBufferResource" {
    $field: *mut void current_buf;
    $field: u64 remaining_bytes;
    $field: u64 next_chunk_bytes;             # geometric growth: max(request, prev * 2), first = max(initial_buf_size, 1 KiB)
    $field: *mut dyn MemoryResource upstream;

    $fn:"new"(*mut void initial_buf, u64 buf_size, *mut dyn MemoryResource up <- get_default_resource()) -> MonotonicBufferResource;
    $fn:"with_initial_size"(u64 initial_size, *mut dyn MemoryResource up <- get_default_resource()) -> MonotonicBufferResource;
    $fn:"release"() -> void;         # O(#chunks): returns all upstream chunks, resets to the initial buffer
    $fn:"upstream_resource"() -> *mut dyn MemoryResource;
    $fn:"bytes_used"() -> u64;
    $fn:"chunk_count"() -> u64;
}
```

- `allocate`: align the cursor, bump; if it does not fit, request a new chunk from `upstream` (`max(request + align, next_chunk_bytes)`) and bump in it. `O(1)` amortised; no per-allocation header.
- `deallocate` is a no-op (`O(1)`); memory returns only at `release()`/`$drop`. Peak footprint = sum of all allocations ever made since the last release (document this: long-lived monotonic resources leak by design).
- Not thread-safe (`Send`, not `Sync`). Wrap in `SynchronizedResource` (Section 4.5) or use one per routine.
- Backing a monotonic resource with `null_memory_resource()` upstream turns it into a *fixed-capacity* arena: the first allocation that does not fit returns `Err(ERR_MEMRES_BAD_ALLOC)` deterministically -- the standard pattern for hard-real-time frames.

## 4.3 Pool resources

```vetra
$class: "UnsynchronizedPoolResource" {
    $field: PoolOptions opts;
    $field: *mut dyn MemoryResource upstream;
    $fn:"new"(PoolOptions options <- PoolOptions::default(), *mut dyn MemoryResource up <- get_default_resource()) -> UnsynchronizedPoolResource;
    $fn:"release"() -> void;
    $fn:"options"() -> PoolOptions;      # the effective (clamped, rounded) options
    $fn:"upstream_resource"() -> *mut dyn MemoryResource;
    $fn:"pool_count"() -> u64;           # number of size classes
    $fn:"reserve_async"(u64 bytes_per_class) -> $handle[Result[$void, MemResError]];   # ASYNC pre-population of every class
}

$class: "SynchronizedPoolResource" {
    $field: PoolOptions opts;
    $field: *mut dyn MemoryResource upstream;
    $fn:"new"(PoolOptions options <- PoolOptions::default(), *mut dyn MemoryResource up <- get_default_resource()) -> SynchronizedPoolResource;
    $fn:"release"() -> void;
    $fn:"options"() -> PoolOptions;
    $fn:"upstream_resource"() -> *mut dyn MemoryResource;
}
```

| Aspect | Specified behaviour |
| :--- | :--- |
| Size classes | powers of two from `8` B (min, never below `alignment`) up to the effective `largest_required_pool_block`; request `n` bytes with alignment `a` uses class `next_pow2(max(n, a))` |
| Over-size requests | `max(n, a) > largest_required_pool_block` bypass the pools and go to `upstream` verbatim (tracked so `deallocate` routes back) |
| Chunk | `blocks_per_chunk` doubles per refill from 1 up to `max_blocks_per_chunk`; chunk memory comes from `upstream` as one allocation per refill |
| Free list | LIFO intrusive singly linked list per class (`Unsynchronized`); per-core magazine of 64 blocks + global per-class free list (`Synchronized`, lock-free Treiber stack with tagged head) |
| `release()` / `$drop` | returns every chunk to `upstream`; outstanding blocks become dangling (documented contract, like C++) |
| Complexity | `allocate`/`deallocate` `O(1)` (class lookup = `clz`); refill `O(1)` upstream call per chunk |
| Memory overhead | zero per block; fragmentation up to 50% worst case from power-of-two rounding (ledger: `stats()` reports `bytes_requested` vs `bytes_reserved`) |

## 4.4 Vetra resources: tier, arena, stats, guard

These are Vetra additions (no `<memory_resource>` equivalent) that connect PMR to the `$vmem` model and to the allocators of `std-mem-library.md`.

```vetra
$class: "TierResource" {
    $field: VmemTier tier;
    $field: TierPolicy policy;                                   # numa_local, huge_pages, zero_on_free (std-mem-library.md Section 2)
    $fn:"new"(VmemTier tier, TierPolicy policy <- TierPolicy::default_for(tier)) -> Result[TierResource, MemResError];   # ERR_MEMRES_TIER_UNAVAILABLE if absent
    $fn:"allocate_async"(u64 bytes, u64 alignment <- 64) -> $handle[Result[*mut void, MemResError]];          # ASYNC: page population, HMM first touch
}   # implements MemoryResource; allocate() is the fast path from the tier's slab and returns ERR_MEMRES_WOULD_BLOCK when it would have to map pages

$class: "AllocatorResource"[A: Allocator] {                      # adapter: any $std::mem Allocator -> MemoryResource
    $fn:"new"(A alloc) -> AllocatorResource[A];
    $fn:"into_inner"() -> A;
}

$class: "StatsResource" {                                       # decorator: counts allocations; delegates to upstream
    $fn:"new"(*mut dyn MemoryResource up) -> StatsResource;
    $fn:"snapshot"() -> AllocStats;
    $fn:"reset_counters"() -> void;
}

$class: "GuardResource" {                                       # decorator (debug profile): canaries, size/alignment-at-free checks, optional zero_on_free
    $fn:"new"(*mut dyn MemoryResource up, bool zero_on_free <- false) -> GuardResource;
    $fn:"verify_all"() -> Result[$void, MemResError];      # ERR_MEMRES_HEAP_CORRUPTION
}

$class: "SynchronizedResource" {                                # decorator: serialises any resource behind a ticket lock (no OS park; spin-then-yield)
    $fn:"new"(*mut dyn MemoryResource up) -> SynchronizedResource;
}
```

## 4.5 Bridges between `$std::mem` and `$std::memory`

| From | To | Operation | Notes |
| :--- | :--- | :--- | :--- |
| `$std::mem::Allocator` (trait) | `MemoryResource` | `AllocatorResource[A]` | `layout.size`/`align` forwarded 1:1 |
| `MemoryResource` | `$std::mem::Allocator` | `ResourceAllocator::new(&mut res)` | `grow`/`shrink` = allocate+copy+deallocate |
| `UniquePtr[T]` (default deleter) | `Unique[T]` | `into_unique` | no reallocation |
| `SharedPtr[T]` | `Shared[T]` | `into_shared` | control-block layouts identical `[strong][weak][value]`; fused only if built by `make_shared` |
| `StdAllocator[T]` | `Allocator` | blanket `$impl[T]: Allocator for StdAllocator[T]` | size/align from `Layout` |
| `PolymorphicAllocator['r, T]` | containers | `$list[T, PolymorphicAllocator['r, T]]` | container type parameter, as with `Vec<T, A>` in Rust |

---

# 5. SCOPED ALLOCATOR ADAPTOR (`<scoped_allocator>`) & USES-ALLOCATOR CONSTRUCTION

## 5.1 `ScopedAllocatorAdaptor`

```vetra
$class: "ScopedAllocatorAdaptor"[OuterAlloc, InnerAllocs...] {
    $field: OuterAlloc outer;
    $field: TypeList[InnerAllocs...] inner_types;                  # zero-size marker; inner allocator values are stored in order
    $fn:"new"(OuterAlloc outer, InnerAllocs... inner) -> ScopedAllocatorAdaptor[OuterAlloc, InnerAllocs...];
    $fn:"outer_allocator"() -> &OuterAlloc;
    $fn:"inner_allocator"() -> &ScopedAllocatorAdaptor[InnerAllocs...];   # peels one level; the last level repeats itself
    $fn:"allocate"(u64 n) -> Result[*mut u8, MemResError];          # forwards to outer
    $fn:"deallocate"(*mut u8 p, u64 n) -> void;
    $fn:"construct"[T](*mut T p, *args) -> void;        # uses-allocator construction with inner_allocator()
    $fn:"destroy"[T](*mut T p) -> void;
    $fn:"rebind"[U]() -> ScopedAllocatorAdaptor[OuterAlloc, InnerAllocs...];
}
```

Propagation rules (identical to C++ `scoped_allocator_adaptor`): the outermost allocator allocates the element storage; elements that are themselves allocator-aware containers receive `inner_allocator()` at construction, so a `$list[String, ScopedAllocatorAdaptor[A]]` allocates both the list buffer and every string buffer from arena `A`. Equality is `outer == outer && inner == inner`. The `$vmem` tier of the outer allocator is inherited by every nested container built through the adaptor; mixing tiers requires an explicit inner allocator for the other tier.

## 5.2 Uses-allocator construction

```vetra
$trait: UsesAllocator[A] { $const: bool VALUE; }                        # true when T declares an allocator-accepting constructor
$fn:"uses_allocator"[T, A]() -> bool;                                   # $comptime
$fn:"uses_allocator_construction_args"[T, A](&A alloc, *args) -> UsesAllocatorArgs;   # C++20: selects leading-allocator / trailing-allocator / none
$fn:"make_obj_using_allocator"[T, A](&A alloc, *args) -> T;
$fn:"uninitialized_construct_using_allocator"[T, A](*mut T p, &A alloc, *args) -> *mut T;
```

Selection order for constructing `T` with allocator `A` and arguments `args`: (1) `T` does not use an allocator -> plain `T(args)`; (2) `T::new_in(alloc, args)` (leading allocator) if present; (3) `T::new(args, alloc)` (trailing allocator); anything else is a compile error `ERR_MEMRES_NO_ALLOCATOR_CTOR` (diagnosed at monomorphisation, per the generics library).

---

# 6. FORMAL STATE MACHINES (`$stmac`)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

## 6.1 PMR monotonic & pool resource lifecycle (`pmr_monotonic_pool_fsm`)

```vetra
$struct: $state_pmr_primed          { $id: 0; $name: "PMR_BUFFER_PRIMED"; }
$struct: $state_pmr_bumping         { $id: 1; $name: "PMR_FAST_CURSOR_BUMPING"; $bytes_used: uint64; }
$struct: $state_pmr_upstream_spill  { $id: 2; $name: "PMR_UPSTREAM_GEOMETRIC_SPILL"; }
$struct: $state_pmr_bulk_released   { $id: 3; $name: "PMR_MONOTONIC_BULK_RELEASED"; }
$struct: $state_pmr_null_trap       { $id: 4; $name: "PMR_NULL_RESOURCE_BAD_ALLOC"; }
$struct: $state_pmr_pool_recycled   { $id: 5; $name: "PMR_FREELIST_SLAB_RECYCLED"; }

$stmac: ($name <- "pmr_monotonic_pool_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_pmr_primed;

    $transition: ($from <- &$state_pmr_primed, $to <- &$state_pmr_bumping, $guard <- (alloc_fits_inline == true)) {
        $current_state <- &$state_pmr_bumping;
    }
    $transition: ($from <- &$state_pmr_bumping, $to <- &$state_pmr_upstream_spill, $guard <- (remaining_lt_req == true)) {
        $current_state <- &$state_pmr_upstream_spill;
    }
    $transition: ($from <- &$state_pmr_upstream_spill, $to <- &$state_pmr_null_trap, $guard <- (upstream_is_null_res == true)) {
        $current_state <- &$state_pmr_null_trap;
    }
    $transition: ($from <- &$state_pmr_upstream_spill, $to <- &$state_pmr_bumping, $guard <- (new_chunk_acquired == true)) {
        $current_state <- &$state_pmr_bumping;
    }
    $transition: ($from <- &$state_pmr_bumping, $to <- &$state_pmr_bulk_released, $guard <- (release_called == true)) {
        $current_state <- &$state_pmr_bulk_released;
    }
    $transition: ($from <- &$state_pmr_bulk_released, $to <- &$state_pmr_primed, $guard <- (initial_buffer_rearmed == true)) {
        $current_state <- &$state_pmr_primed;
    }
    $transition: ($from <- &$state_pmr_bumping, $to <- &$state_pmr_pool_recycled, $guard <- (block_deallocated_to_pool == true)) {
        $current_state <- &$state_pmr_pool_recycled;
    }
    $transition: ($from <- &$state_pmr_pool_recycled, $to <- &$state_pmr_bumping, $guard <- (alloc_fits_inline == true)) {
        $current_state <- &$state_pmr_bumping;
    }
}
```

## 6.2 `SharedPtr` control-block lifecycle (`shared_ctrl_block_fsm`)

```vetra
$struct: $state_ctrl_live          { $id: 0; $name: "CTRL_STRONG_LIVE"; $strong: uint64; }
$struct: $state_ctrl_expired       { $id: 1; $name: "CTRL_STRONG_ZERO_WEAK_LIVE"; $weak: uint64; }
$struct: $state_ctrl_freed         { $id: 2; $name: "CTRL_BLOCK_FREED"; }

$stmac: ($name <- "shared_ctrl_block_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ctrl_live;

    $transition: ($from <- &$state_ctrl_live, $to <- &$state_ctrl_expired, $guard <- (strong_dec_reached_zero == true && weak_extra > 0)) {
        $current_state <- &$state_ctrl_expired;     # object destroyed in place, storage kept (fused make_shared slab)
    }
    $transition: ($from <- &$state_ctrl_live, $to <- &$state_ctrl_freed, $guard <- (strong_dec_reached_zero == true && weak_extra == 0)) {
        $current_state <- &$state_ctrl_freed;
    }
    $transition: ($from <- &$state_ctrl_expired, $to <- &$state_ctrl_freed, $guard <- (weak_dec_reached_zero == true)) {
        $current_state <- &$state_ctrl_freed;
    }
}
```

`WeakPtr.lock` is only allowed to move `strong` from `n >= 1` to `n + 1`; from `0` it fails, so `$state_ctrl_expired -> $state_ctrl_live` does **not** exist (no resurrection).

---

# 7. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { hardware_destructive_interference_size, hardware_constructive_interference_size, nothrow },
    $enum:  { MemResError, NewHandlerAction },
    $struct: { AllocatorTraits, PointerTraits, AllocationResult, DefaultDelete, DefaultDeleteArray, OwnerLess, AlignVal, NoThrow, BadAlloc, BadArrayNewLength, PoolOptions, $state_pmr_primed, $state_pmr_bumping, $state_pmr_upstream_spill, $state_pmr_bulk_released, $state_pmr_null_trap, $state_pmr_pool_recycled, $state_ctrl_live, $state_ctrl_expired, $state_ctrl_freed },
    $trait: { MemoryResource, UsesAllocator },
    $obj:   { StdAllocator, UniquePtr, UniquePtrArray, SharedPtr, WeakPtr, AtomicSharedPtr, AtomicWeakPtr, OutPtr, InOutPtr, EnableSharedFromThis, PolymorphicAllocator, MonotonicBufferResource, UnsynchronizedPoolResource, SynchronizedPoolResource, TierResource, AllocatorResource, StatsResource, GuardResource, SynchronizedResource, ScopedAllocatorAdaptor },
    $type:  { NewHandler },
    $fn:    { make_unique, make_unique_for_overwrite, make_unique_array, make_unique_array_for_overwrite, make_shared, make_shared_for_overwrite, make_shared_array, allocate_shared, shared_ptr_static_cast, shared_ptr_dyn_cast, shared_ptr_const_cast, shared_ptr_reinterpret_cast, construct_at, destroy_at, destroy, destroy_n, uninitialized_default_construct, uninitialized_default_construct_n, uninitialized_value_construct, uninitialized_value_construct_n, uninitialized_fill, uninitialized_fill_n, uninitialized_copy, uninitialized_copy_n, uninitialized_move, uninitialized_move_n, uninitialized_relocate, to_address, addressof, align, assume_aligned, allocate_raw, allocate_raw_nothrow, allocate_raw_async, allocate_array, deallocate_raw, deallocate_raw_sized, set_new_handler, get_new_handler, launder, new_delete_resource, null_memory_resource, get_default_resource, set_default_resource, uses_allocator, uses_allocator_construction_args, make_obj_using_allocator, uninitialized_construct_using_allocator },
    $stmac: { pmr_monotonic_pool_fsm, shared_ctrl_block_fsm }
}
```

---

# 8. WORKED EXAMPLES

## 8.1 Stack-backed monotonic arena with a deterministic spill trap

```vetra
at $env:$path::$default <- "std.memory" get { "MonotonicBufferResource", "PolymorphicAllocator", "null_memory_resource" }

$fn:"parse_frame_with_stack_pmr"() -> Result[u64, MemResError] {
    $var: $arr[u8, 4096] stack_slab;
    # Fixed capacity: upstream is the null resource, so a 4097th byte fails instead of silently hitting the heap.
    $var: MonotonicBufferResource arena <- MonotonicBufferResource.new(&stack_slab[0], 4096, null_memory_resource());
    $var: PolymorphicAllocator[u64] alloc <- PolymorphicAllocator[u64].new(&arena);
    $var: *mut u64 scratch <- alloc.allocate(64)?;           # 512 B bumped from the stack slab
    $var: Result[*mut u64, MemResError] big <- alloc.allocate(1024);          # 8 KiB: does not fit -> Err(ERR_MEMRES_BAD_ALLOC)
    $match (big) {
        Ok(_)  => { $ret Err(MemResError::ERR_MEMRES_BAD_ALLOC); },
        Err(e) => { $ret Ok(arena.bytes_used()); }
    }
}
```

## 8.2 Per-request pool resource feeding PMR containers

```vetra
at $env:$path::$default <- "std.memory" get { "UnsynchronizedPoolResource", "PolymorphicAllocator", "PoolOptions", "StatsResource", "new_delete_resource" }

$fn:"handle_request"(&[u8] payload) -> Result[u64, MemResError] {
    $var: StatsResource stats <- StatsResource.new(new_delete_resource());
    $var: UnsynchronizedPoolResource pool <- UnsynchronizedPoolResource.new(
        PoolOptions { max_blocks_per_chunk: 256, largest_required_pool_block: 4096 }, &stats);
    $var: $list[String, PolymorphicAllocator['_, String]] words <- $list.new_in(PolymorphicAllocator.new(&pool));
    words.push(String.from_str_in("alpha", PolymorphicAllocator.new(&pool)));
    words.push(String.from_str_in("beta",  PolymorphicAllocator.new(&pool)));
    $var: AllocStats s <- stats.snapshot();
    $ret Ok(s.allocations);
}   # pool released here: all chunks return to `stats` -> new_delete in one pass
```

## 8.3 `SharedPtr` observer graph with `WeakPtr` back-edges and `AtomicSharedPtr` config swap

```vetra
at $env:$path::$default <- "std.memory" get { "SharedPtr", "WeakPtr", "AtomicSharedPtr", "make_shared" }

$struct: Node { $field: String name; $field: $list[SharedPtr[Node]] children; $field: WeakPtr[Node] parent; }

$fn:"attach"(&SharedPtr[Node] parent, SharedPtr[Node] child) -> void {
    child.get().parent <- parent.downgrade();        # back-edge is weak: no cycle
    parent.get().children.push(child);
}

$var: AtomicSharedPtr[Config] g_config <- AtomicSharedPtr[Config].new(make_shared[Config](Config.default()));

$fn:"reload_config"(Config next) -> void {
    g_config.store(make_shared[Config](next));       # readers keep their snapshot alive via their own SharedPtr
}
$fn:"read_threads"() -> u32 {
    $var: SharedPtr[Config] snap <- g_config.load();
    $ret snap.get().threads;
}
```

## 8.4 `ScopedAllocatorAdaptor` for a nested container tree

```vetra
at $env:$path::$default <- "std.memory" get { "ScopedAllocatorAdaptor", "AllocatorResource", "PolymorphicAllocator" }

$fn:"build_index"(&mut ArenaAllocator arena) -> Result[u64, MemResError] {
    $var: AllocatorResource[ArenaAllocator] res <- AllocatorResource.new(arena.clone_handle());
    $var: ScopedAllocatorAdaptor[PolymorphicAllocator['_, u8]] sa <- ScopedAllocatorAdaptor.new(PolymorphicAllocator.new(&res));
    # outer list buffer AND every inner String buffer come from `res`; one arena.reset() frees the whole index
    $var: $list[String, ScopedAllocatorAdaptor[PolymorphicAllocator['_, u8]]] idx <- $list.new_in(sa);
    idx.push(String.from_str("alpha"));
    $ret Ok(idx.len());
}
```

---

# 9. EXTENDED API REFERENCE: PMR CONTRACTS, ERRORS, SAFETY & PARITY (`$std::memory`)

## 9.1 PMR ownership, propagation & edge cases

- **Allocator equality (`is_equal`)**: deallocating a pointer `p` through `res_b` when allocated by `res_a` is valid **only** if `res_a.is_equal(&res_b) == true`; otherwise `ERR_MEMRES_RESOURCE_MISMATCH_DEALLOC` is raised in `debug` profile (reported through `GuardResource`/`StatsResource` or the debug engine hook).
- **`PolymorphicAllocator` copy propagation**: see Section 4.1; copying a PMR container uses `get_default_resource()`.
- **`MonotonicBufferResource` no-op `deallocate`**: individual `deallocate()` calls are O(1) no-ops; all upstream chunks are freed in bulk on `release()` or `$drop`.
- **`make_shared` vs `SharedPtr` control block**: `make_shared[T]` fuses object + control block into one allocation; if `WeakPtr`s outlive all `SharedPtr`s, `T.$drop` runs immediately when strong count hits 0, while the fused memory slab is freed only when the weak count also hits 0.
- **`null_memory_resource()`**: every `allocate()` call returns `Err(ERR_MEMRES_BAD_ALLOC)` immediately -- ideal as the upstream resource for fixed stack buffers to catch unexpected spills deterministically.
- **Alignment**: pools never return memory aligned less than requested; a request with `alignment > block size` is promoted to class `next_pow2(alignment)`.
- **Sized deallocation**: `deallocate(p, bytes, align)` MUST pass the original `bytes` and `align`; pools use `bytes` to find the class without a header lookup.
- **Cross-routine hand-off**: a block allocated on routine A from an `UnsynchronizedPoolResource` and freed on routine B is a data race (`ERR_MEMRES_THREAD_CONFINED` in debug); use `SynchronizedPoolResource`.
- **Determinism**: pool/monotonic allocation addresses are a pure function of the request sequence given identical upstream behaviour (no ASLR inside a chunk), which is what makes replay (`vetra debug --replay`) of allocator-sensitive bugs possible; `new_delete_resource()` is deterministic only under `$deterministic` profile (engine slab allocator with fixed seeds).

## 9.2 Error enum `MemResError` (`E14480..E14499`)

> **Registry note (was R2-C6-01)**: band `E14480..E14499` (`MemResError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12. The core-std overflow range `E14000..E14999` holds the C6 libraries (`GenericsError` moved to the compile-time slot `E3800..E3839` by owner decision R3; `ConcError E14400..E14419`, `ClibErrorKind E14420..E14439`, `HooksError E14460..E14479`, `MemResError E14480..E14499`) because `E13000..E13999` has no free 20-code slot left.

```vetra
@error_band("E14480..E14499")
$enum: MemResError : u16 {
    ERR_MEMRES_BAD_ALLOC                 = 14480,   # allocate_raw / MemoryResource.allocate failed (OOM or null_memory_resource)
    ERR_MEMRES_BAD_ARRAY_NEW_LENGTH      = 14481,   # element count * size_of[T] overflows u64
    ERR_MEMRES_RESOURCE_MISMATCH_DEALLOC = 14482,   # deallocate on a resource where is_equal == false
    ERR_MEMRES_ALIGNMENT_NOT_POW2        = 14483,   # AlignVal / assume_aligned[N] / allocate alignment is 0 or not a power of two
    ERR_MEMRES_NOT_SHARED_OWNED          = 14484,   # shared_from_this before a SharedPtr owns $cslf
    ERR_MEMRES_DANGLING_UPSTREAM         = 14485,   # pool or monotonic resource outlived its upstream
    ERR_MEMRES_SIZE_OVERFLOW             = 14486,   # byte count exceeds isize::MAX
    ERR_MEMRES_OUT_OF_RANGE              = 14487,   # UniquePtrArray / SharedPtr array index out of range
    ERR_MEMRES_REFCOUNT_OVERFLOW         = 14488,   # strong/weak count above u64::MAX / 2
    ERR_MEMRES_WOULD_BLOCK               = 14489,   # fast path cannot satisfy the request; use the *_async form
    ERR_MEMRES_TIER_UNAVAILABLE          = 14490,   # requested $vmem tier absent on this host
    ERR_MEMRES_TIER_NOT_ADDRESSABLE      = 14491,   # fancy pointer to a device tier cannot be dereferenced on the CPU
    ERR_MEMRES_THREAD_CONFINED           = 14492,   # worker-confined resource used from another routine/thread (debug)
    ERR_MEMRES_HEAP_CORRUPTION           = 14493,   # GuardResource found a damaged canary / size mismatch
    ERR_MEMRES_NEW_HANDLER_LIVELOCK      = 14494,   # new-handler returned Retry more than 8 times
    ERR_MEMRES_NO_ALLOCATOR_CTOR         = 14495    # uses-allocator construction found no suitable constructor
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_PMR_001` | `ERR_MEMRES_BAD_ALLOC` | `allocate_raw` or `MemoryResource.allocate` failed (OOM or `null_memory_resource`) |
| `ERR_PMR_002` | `ERR_MEMRES_BAD_ARRAY_NEW_LENGTH` | Requested element count * `size_of[T]` overflows `u64` |
| `ERR_PMR_003` | `ERR_MEMRES_RESOURCE_MISMATCH_DEALLOC` | Pointer deallocated on a `MemoryResource` where `is_equal == false` |
| `ERR_PMR_004` | `ERR_MEMRES_ALIGNMENT_NOT_POW2` | `AlignVal` or `assume_aligned[N]` has `N == 0` or non-power-of-two |
| `ERR_PMR_005` | `ERR_MEMRES_NOT_SHARED_OWNED` | `EnableSharedFromThis.shared_from_this()` called before `SharedPtr` owns `$cslf` |
| `ERR_PMR_006` | `ERR_MEMRES_DANGLING_UPSTREAM` | Pool or monotonic resource outlived its `upstream` `MemoryResource` (debug profile; statically rejected where regions prove it) |
| (new) | `ERR_MEMRES_SIZE_OVERFLOW` ... `ERR_MEMRES_NO_ALLOCATOR_CTOR` | see the enum comments above |

Slots `E14496..E14499` are reserved. The `ERR_PMR_NNN` ordinals are names only (error document Section 8.9). `BadAlloc`/`BadArrayNewLength` payload structs are returned by the C++-shaped `<new>` functions; `MemResError` is the registry-bound enum used by everything else.

## 9.3 Thread-safety, platform notes & parity

- **Thread-safety**: `new_delete_resource()`, `null_memory_resource()`, `SynchronizedPoolResource`, `SynchronizedResource` and `AtomicSharedPtr` are `Send + Sync`. `set_default_resource`/`get_default_resource` use an atomic pointer exchange (`AcqRel`/`Acquire`). `UnsynchronizedPoolResource`, `MonotonicBufferResource`, `StatsResource` (non-atomic counters) and `GuardResource` are `Send` only (zero locking overhead). `SharedPtr` is `Send + Sync` iff `T: Send + Sync`; `UniquePtr` is `Send` iff `T: Send`.
- **Cache interference constants**: `hardware_destructive_interference_size` is `64` B on x86-64 and generic AArch64, `128` B on Apple M-series (L2 prefetch pairs) and on Neoverse-N2/V2 server cores, `256` B on IBM z. Selected from the target triple at build time (`vetra build --target`); both constants are `$comptime` values.
- **x86-64 / ARM64 notes**: `AtomicSharedPtr` uses `cmpxchg16b` (x86-64, requires `-mcx16`, always present on supported targets) / `ldxp`-`stxp` or LSE `caspal` (AArch64 v8.1+) for the 128-bit tagged slot; targets without 128-bit CAS use a sharded lock table and report `is_lock_free() == false`. `launder` and `assume_aligned` emit no instructions but feed alias-analysis metadata.
- **GPU/TPU**: `TierResource[$tier1_vram]` allocates from the device allocator through the driver engine; the returned pointer is device-logical and may be passed only to kernels/DMA descriptors. Host `UniquePtr` of such a pointer must use a device deleter (`TierDeleter`).

| Feature | C++17/20/23 | Rust | Java | Python | Vetra (`$std::memory`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| PMR interface | `std::pmr::memory_resource` | `allocator_api2::Allocator` | `SegmentAllocator` | -- | `MemoryResource`, `PolymorphicAllocator` |
| Monotonic / Pool | `monotonic_buffer_resource`, `(un)synchronized_pool_resource` | `bumpalo`, `typed-arena`, `slab` | `Arena.ofConfined/ofShared` | -- | `MonotonicBufferResource`, `(Un)SynchronizedPoolResource` |
| Smart pointers | `unique_ptr`, `shared_ptr`, `weak_ptr` | `Box`, `Arc`, `Weak` | GC references | GC | `UniquePtr`, `SharedPtr`, `WeakPtr` |
| Atomic shared pointer | `atomic<shared_ptr>` | `ArcSwap` | `AtomicReference` | -- | `AtomicSharedPtr` |
| Uninitialised ops | `std::uninitialized_*`, `ranges::` variants | `MaybeUninit`, `ptr::write` | -- | -- | `uninitialized_*`, `uninitialized_relocate` |
| Cache-line padding | `hardware_destructive_interference_size` | `crossbeam_utils::CachePadded` | `@Contended` | -- | `hardware_destructive_interference_size` |
| Scoped allocator | `scoped_allocator_adaptor` | (per-container `A` parameter) | -- | -- | `ScopedAllocatorAdaptor` |
| Aligned alloc | `aligned_alloc`, `operator new(align_val_t)` | `alloc::alloc(Layout)` | `MemorySegment.allocateNative` | `ctypes` | `allocate_raw(bytes, AlignVal)` |
| Not provided | `pointer_safety`, `declare_reachable`, `observer_ptr`, throwing `new` | `Rc` as a separate type | `finalize()` | `__del__` | N-A (see Section 2.5, 2.6, 3) |

## 9.4 Migration: C/C++/Java/Python/Rust -> Vetra

| Source idiom | Vetra equivalent |
| :--- | :--- |
| `auto p = std::make_unique<T>(a, b);` | `$var: UniquePtr[T] p <- make_unique[T](a, b);` |
| `std::shared_ptr<T> s = std::make_shared<T>();` | `$var: SharedPtr[T] s <- make_shared[T]();` |
| `std::pmr::monotonic_buffer_resource r{buf, sizeof buf, std::pmr::null_memory_resource()};` | `MonotonicBufferResource.new(&buf[0], size_of_val(buf), null_memory_resource())` |
| `std::pmr::vector<int> v{&r};` | `$list[i32, PolymorphicAllocator['_, i32]]` built with `$list.new_in(PolymorphicAllocator.new(&r))` |
| `void* p = aligned_alloc(64, n); ... free(p);` | `allocate_raw(n, AlignVal { align_bytes: 64 })?` / `deallocate_raw(p, n, AlignVal { align_bytes: 64 })` |
| `std::uninitialized_copy(first, last, dst)` | `uninitialized_copy(first, last, dst)` (same rollback guarantee) |
| Rust `Box::new(x)` / `Arc::new(x)` | `make_unique[T](x)` / `make_shared[T](x)` (or native `Unique`/`Shared`) |
| Rust `Arc::downgrade(&a)` / `Weak::upgrade` | `a.downgrade()` / `w.lock()` (returns `Option[SharedPtr]`) |
| Java `try (Arena a = Arena.ofConfined()) { ... }` | `$var: MonotonicBufferResource a <- ...;` scope exit runs `release()` via `$drop` |
| Python `weakref.ref(obj)()` | `WeakPtr.lock()` |

## 9.5 Test & benchmark guidance

- **Zero-spill verification**: back `MonotonicBufferResource` with `null_memory_resource()` and assert `ERR_MEMRES_BAD_ALLOC` triggers at the exact capacity boundary without leaking prior constructions (`uninitialized_copy` rolls back constructed elements on error).
- **MT pool benchmark**: compare `SynchronizedPoolResource` vs `UnsynchronizedPoolResource` (routine-local) vs `new_delete_resource()` on 64 B..4 KiB mixed allocations across 8 threads.
- **Property tests**: random alloc/free against a model (`$dict` of live ranges): no overlap, alignment honoured, `release()` returns every chunk (`StatsResource` allocation count == deallocation count).
- **Fuzz**: `vetra fuzz` feeding `(op, size, align)` to `GuardResource(PoolResource)`; `verify_all()` must hold after every step.

```vetra
$test: "monotonic_over_null_upstream_traps_at_capacity" {
    $var: $arr[u8, 256] slab;
    $var: MonotonicBufferResource r <- MonotonicBufferResource.new(&slab[0], 256, null_memory_resource());
    assert_eq(r.allocate(128, 8).is_ok(), true);
    assert_eq(r.allocate(128, 8).is_ok(), true);
    assert_eq(r.allocate(8, 8).unwrap_err(), MemResError::ERR_MEMRES_BAD_ALLOC);
    r.release();
    assert_eq(r.allocate(256, 8).is_ok(), true);
}

$test: "shared_ptr_weak_never_resurrects" {
    $var: SharedPtr[u64] s <- make_shared[u64](7u64);
    $var: WeakPtr[u64] w <- s.downgrade();
    assert_eq(w.lock().is_some(), true);
    s.reset();
    assert_eq(w.expired(), true);
    assert_eq(w.lock().is_none(), true);
}

$test: "uninitialized_copy_rolls_back_on_failure" {
    $var: Counted[4] src <- Counted.fail_on_third_copy();
    $var: $arr[Counted, 4] dst;
    $var: Result[$void, MemResError] r <- try_uninitialized_copy(src.iter(), dst.begin());
    assert_eq(r.is_err(), true);
    assert_eq(Counted.live_count(), 0u64);            # elements 0 and 1 were destroyed in reverse order
}

$bench: "pool_alloc_free_64b"(iterations: 200, warmup: 20) {
    $var: UnsynchronizedPoolResource p <- UnsynchronizedPoolResource.new(PoolOptions::default(), new_delete_resource());
    for (i in 0..100000) { $var: *mut void b <- p.allocate(64, 8).unwrap(); p.deallocate(b, 64, 8); }
}

$bench: "monotonic_bump_16b"(iterations: 200, warmup: 20) {
    $var: MonotonicBufferResource m <- MonotonicBufferResource.with_initial_size(1048576, new_delete_resource());
    for (i in 0..50000) { black_box(m.allocate(16, 8).unwrap()); }
    m.release();
}
```

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.


---

# 10. Compression-Aware Resources (add-only, 2026-11-20)

Memory resources (`$std::memory` PMR) allocate raw bytes and never compress. A resource may be wrapped by the compressed-store registration of `$std::mem` (Section 12 of [`std-mem-library.md`](std-mem-library.md)) so that read-mostly containers built on it become **stores** of the VVM compression engine ([`../../platform/vvm/18-compression-stores-and-selection-policy.md`](../../platform/vvm/18-compression-stores-and-selection-policy.md)). Rules: `monotonic` and `pool` resources hand out whole segments only when their block size is a multiple of the engine segment size (`65536` by default); a `synchronized` or `unsynchronized` wrapper never shares a writable store between threads (frames are immutable, the write overlay is per segment, [`../../platform/vvm/21-compression-vmem-integration.md`](../../platform/vvm/21-compression-vmem-integration.md) Section 7); `SharedPtr` observers of a store hold a view (a borrow with an epoch), not a pointer into a frame; `MemResError` (`E14480..E14499`) is unchanged and engine failures keep the `E8380..E8399` values (**PENDING owner confirmation**).
