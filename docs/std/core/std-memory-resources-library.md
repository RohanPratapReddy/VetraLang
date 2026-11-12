# MEMORY RESOURCES, LOW-LEVEL NEW & SCOPED ALLOCATORS LIBRARY ($std::memory)

- **NOTE**: This specification defines the complete Standard Memory Management & PMR Library (`$std::memory`, aliased as `$std::pmr`), covering `<memory>` (allocator traits, `UniquePtr`, `SharedPtr`, `WeakPtr`, `construct_at`, `destroy_at`, `uninitialized_*`, `assume_aligned`), `<new>` (aligned/nothrow `new` primitives, `AlignVal`, `NewHandler`, `launder`, hardware cache interference sizes), `<memory_resource>` (PMR `MemoryResource`, `PolymorphicAllocator`, `SynchronizedPoolResource`, `UnsynchronizedPoolResource`, `MonotonicBufferResource`), and `<scoped_allocator>` (`ScopedAllocatorAdaptor`) — integrated directly with `$vmem` tiers and [`std-mem-library.md`](std-mem-library.md).
- **NOTE**: For exhaustive bulk/uninitialized memory intrinsics (`MaybeUninit`, `ManuallyDrop`, `Layout`, `Pin`, `secure_zero`) and all safety type castings (`bit_cast`, `Pod`, `$dyn_cast`, `checked_cast`, `$transmute`), see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`$std::memops` / `$std::cast`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | `$vmem` Binding |
| :--- | :--- | :--- | :--- |
| **`$std::memory::smart`** | `<memory>` | `UniquePtr`, `SharedPtr`, `WeakPtr`, `EnableSharedFromThis`, `Allocator`, `AllocatorTraits`, `PointerTraits`, `make_unique`, `make_shared`, `construct_at`, `destroy_at`, `assume_aligned` | `$vmem.$tier2_dram` |
| **`$std::memory::new`** | `<new>` | `AlignVal`, `NoThrow`, `BadAlloc`, `NewHandler`, `allocate_raw`, `deallocate_raw`, `launder`, hardware interference constants | CPU L1 / DRAM |
| **`$std::memory::pmr`** | `<memory_resource>` | `MemoryResource`, `PolymorphicAllocator`, `PoolOptions`, `SynchronizedPoolResource`, `UnsynchronizedPoolResource`, `MonotonicBufferResource` | `$vmem` Tier 0–5 |
| **`$std::memory::scoped`** | `<scoped_allocator>` | `ScopedAllocatorAdaptor[Outer, Inner...]` | Propagated Outer Tier |

---

# 2. SMART POINTERS, ALLOCATOR TRAITS & UNINITIALIZED OPS (`<memory>`)

```vetra
$class: "Allocator"[T] {
    $fn:"allocate"(u64 n) -> Result<*mut T, string>;
    $fn:"deallocate"(*mut T p, u64 n) -> void;
}

$struct: AllocatorTraits[Alloc] {
    $type: ValueType;
    $type: Pointer;
    $type: SizeType;

    $fn:"allocate"(&mut Alloc a, u64 n) -> Result<*mut u8, string>;
    $fn:"deallocate"(&mut Alloc a, *mut u8 p, u64 n) -> void;
    $fn:"construct"[T](&mut Alloc a, *mut T p, *args) -> void;
    $fn:"destroy"[T](&mut Alloc a, *mut T p) -> void;
}

$struct: PointerTraits[Ptr] {
    $type: Pointer;
    $type: ElementType;
    $type: DifferenceType;
    $fn:"pointer_to"(&ElementType r) -> Pointer;
}

$class: "UniquePtr"[T, Deleter <- DefaultDelete[T]] {
    $field: *mut T ptr;
    $fn:"get"() -> *mut T;
    $fn:"release"() -> *mut T;
    $fn:"reset"(*mut T p <- null) -> void;
}

$class: "SharedPtr"[T] {
    $field: *mut T ptr;
    $field: *void ctrl_block;
    $fn:"use_count"() -> i64;
    $fn:"unique"() -> bool;
    $fn:"reset"() -> void;
}

$class: "WeakPtr"[T] {
    $fn:"expired"() -> bool;
    $fn:"lock"() -> SharedPtr[T];
}

$class: "EnableSharedFromThis"[T] {
    $fn:"shared_from_this"() -> SharedPtr[T];
    $fn:"weak_from_this"() -> WeakPtr[T];
}

$fn:"make_unique"[T](*args) -> UniquePtr[T];
$fn:"make_shared"[T](*args) -> SharedPtr[T];
$fn:"allocate_shared"[T, Alloc](Alloc a, *args) -> SharedPtr[T];
$fn:"construct_at"[T](*mut T location, *args) -> *mut T;
$fn:"destroy_at"[T](*mut T location) -> void;
$fn:"uninitialized_copy"[InIter, FwdIter](InIter first, InIter last, FwdIter d_first) -> FwdIter;
$fn:"uninitialized_move"[InIter, FwdIter](InIter first, InIter last, FwdIter d_first) -> FwdIter;
$fn:"assume_aligned"[N: u64, T](*mut T ptr) -> *mut T;
```

---

# 3. LOW-LEVEL NEW, ALIGNMENT & CACHE INTERFERENCE CONSTANTS (`<new>`)

```vetra
# Hardware L1 Cache-Line Interference Constants (64-byte architecture)
$const: u64 hardware_destructive_interference_size  <- 64;   # Min offset to avoid false sharing
$const: u64 hardware_constructive_interference_size <- 64;   # Max size to promote true sharing

$struct: AlignVal { $field: u64 align_bytes; }
$struct: NoThrow  {}
$const: NoThrow nothrow <- NoThrow {};

$struct: BadAlloc            { $field: str message; }
$struct: BadArrayNewLength   { $field: str message; }

$fn:"allocate_raw"(u64 bytes, AlignVal alignment <- AlignVal { align_bytes: 16 }) -> Result<*mut void, BadAlloc>;
$fn:"allocate_raw_nothrow"(u64 bytes, NoThrow tag) -> *mut void;
$fn:"deallocate_raw"(*mut void ptr, u64 bytes, AlignVal alignment) -> void;
$fn:"set_new_handler"(void handler()) -> void();
$fn:"get_new_handler"() -> void();
$fn:"launder"[T](*mut T p) -> *mut T;
```

---

# 4. POLYMORPHIC MEMORY RESOURCES — PMR (`<memory_resource>`) & SCOPED ALLOCATORS (`<scoped_allocator>`)

## 1. PMR Abstract Interface & Built-In Pools (`<memory_resource>`)
```vetra
$struct: PoolOptions {
    $field: u64 max_blocks_per_chunk;
    $field: u64 largest_required_pool_block;
}

$cls: ($name <- "MemoryResource") {
    $method: "allocate"(u64 bytes, u64 alignment <- 8) -> Result<*mut void, string>;
    $method: "deallocate"(*mut void p, u64 bytes, u64 alignment <- 8) -> void;
    $method: "is_equal"(&MemoryResource other) -> bool;
}

$class: "PolymorphicAllocator"[T <- u8] {
    $field: *mut MemoryResource upstream_res;
    $fn:"new"(*mut MemoryResource r <- get_default_resource()) -> PolymorphicAllocator[T];
    $fn:"allocate"(u64 n) -> *mut T;
    $fn:"deallocate"(*mut T p, u64 n) -> void;
    $fn:"resource"() -> *mut MemoryResource;
}

$class: "MonotonicBufferResource" {
    $field: *mut void current_buf;
    $field: u64 remaining_bytes;
    $field: *mut MemoryResource upstream;

    $fn:"new"(*mut void initial_buf, u64 buf_size, *mut MemoryResource up <- get_default_resource()) -> MonotonicBufferResource;
    $fn:"release"() -> void;            # Bulk O(1) release of all upstream chunks
    $fn:"upstream_resource"() -> *mut MemoryResource;
}

$class: "UnsynchronizedPoolResource" {
    $field: PoolOptions opts;
    $field: *mut MemoryResource upstream;
    $fn:"new"(PoolOptions options <- PoolOptions::default(), *mut MemoryResource up <- get_default_resource()) -> UnsynchronizedPoolResource;
    $fn:"release"() -> void;
}

$class: "SynchronizedPoolResource" {
    $field: PoolOptions opts;
    $field: *mut MemoryResource upstream;
    $fn:"new"(PoolOptions options <- PoolOptions::default(), *mut MemoryResource up <- get_default_resource()) -> SynchronizedPoolResource;
    $fn:"release"() -> void;
}

$fn:"new_delete_resource"() -> *mut MemoryResource;
$fn:"null_memory_resource"() -> *mut MemoryResource;  # Always returns Err / BadAlloc
$fn:"get_default_resource"() -> *mut MemoryResource;
$fn:"set_default_resource"(*mut MemoryResource r) -> *mut MemoryResource;
```

## 2. Scoped Allocator Adaptor (`<scoped_allocator>`)
```vetra
$class: "ScopedAllocatorAdaptor"[OuterAlloc] {
    $field: OuterAlloc outer;
    $fn:"outer_allocator"() -> &OuterAlloc;
    $fn:"construct"[T](*mut T p, *args) -> void;   # Automatically passes inner allocator to nested containers
}
```

---

# 5. FORMAL STATE MACHINE: PMR MONOTONIC & POOL RESOURCE LIFECYCLE ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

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
    $transition: ($from <- &$state_pmr_bumping, $to <- &$state_pmr_bulk_released, $guard <- (release_called == true)) {
        $current_state <- &$state_pmr_bulk_released;
    }
    $transition: ($from <- &$state_pmr_bumping, $to <- &$state_pmr_pool_recycled, $guard <- (block_deallocated_to_pool == true)) {
        $current_state <- &$state_pmr_pool_recycled;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { hardware_destructive_interference_size, hardware_constructive_interference_size, nothrow },
    $struct: { AllocatorTraits, PointerTraits, AlignVal, NoThrow, BadAlloc, BadArrayNewLength, PoolOptions, $state_pmr_primed, $state_pmr_bumping, $state_pmr_upstream_spill, $state_pmr_bulk_released, $state_pmr_null_trap, $state_pmr_pool_recycled },
    $obj:   { Allocator, UniquePtr, SharedPtr, WeakPtr, EnableSharedFromThis, MemoryResource, PolymorphicAllocator, MonotonicBufferResource, UnsynchronizedPoolResource, SynchronizedPoolResource, ScopedAllocatorAdaptor },
    $fn:    { make_unique, make_shared, allocate_shared, construct_at, destroy_at, uninitialized_copy, uninitialized_move, assume_aligned, allocate_raw, allocate_raw_nothrow, deallocate_raw, set_new_handler, get_new_handler, launder, new_delete_resource, null_memory_resource, get_default_resource, set_default_resource },
    $stmac: { pmr_monotonic_pool_fsm }
}
```

---

# 7. PRACTICAL PMR MONOTONIC ARENA EXAMPLE

```vetra
at $env:$path::$default <- "std.memory" get { "MonotonicBufferResource", "PolymorphicAllocator", "null_memory_resource" }

$fn:"parse_frame_with_stack_pmr"() -> void {
    $var: $arr[u8, 4096] stack_slab;
    $var: MonotonicBufferResource arena <- MonotonicBufferResource.new(&stack_slab[0], 4096, null_memory_resource());
    $var: PolymorphicAllocator[u64] alloc <- PolymorphicAllocator[u64].new(&arena);
    $var: *mut u64 scratch <- alloc.allocate(64);
    arena.release();
}
```

---

# 8. EXTENDED API REFERENCE: PMR CONTRACTS, ERRORS, SAFETY & PARITY (`$std::memory`)

## 1. PMR Ownership, Propagation & Edge Cases

- **Allocator equality (`is_equal`)**: deallocating a pointer `p` through `res_b` when allocated by `res_a` is valid **only** if `res_a.is_equal(&res_b) == true`; otherwise `ERR_PMR_003` is raised in `debug` profile.
- **`PolymorphicAllocator` copy propagation**: `PolymorphicAllocator` does NOT propagate on container copy/move/swap; copying a PMR container uses `get_default_resource()` so a heap-escaping copy never dangles onto a caller's stack-local `MonotonicBufferResource`.
- **`MonotonicBufferResource` no-op `deallocate`**: individual `deallocate()` calls are O(1) no-ops; all upstream chunks are freed in bulk on `release()` or `$drop`.
- **`make_shared` vs `SharedPtr` control block**: `make_shared[T]` fuses object + control block into one allocation; if `WeakPtr`s outlive all `SharedPtr`s, `T.$drop` runs immediately when strong count hits 0, while the fused memory slab is freed only when weak count also hits 0.
- **`null_memory_resource()`**: every `allocate()` call returns `Err(BadAlloc)` immediately—ideal as the upstream resource for fixed stack buffers to catch unexpected spills deterministically.

## 2. Error Codes (`ERR_PMR_001`–`ERR_PMR_006`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_PMR_001` | `BAD_ALLOC` | `allocate_raw` or `MemoryResource.allocate` failed (OOM or `null_memory_resource`) |
| `ERR_PMR_002` | `BAD_ARRAY_NEW_LENGTH` | Requested element count * `sizeof(T)` overflows `u64` |
| `ERR_PMR_003` | `RESOURCE_MISMATCH_DEALLOC` | Pointer deallocated on a `MemoryResource` where `is_equal == false` |
| `ERR_PMR_004` | `ALIGNMENT_NOT_POWER_OF_TWO` | `AlignVal` or `assume_aligned[N]` has `N == 0` or non-power-of-two |
| `ERR_PMR_005` | `ENABLE_SHARED_FROM_UNOWNED` | `EnableSharedFromThis.shared_from_this()` called before `SharedPtr` owns `self` |
| `ERR_PMR_006` | `DANGLING_UPSTREAM_RESOURCE` | Pool or monotonic resource outlived its `upstream` `MemoryResource` |

## 3. Thread-Safety, Platform Notes & Parity

- **Thread-safety**: `new_delete_resource()`, `null_memory_resource()`, and `SynchronizedPoolResource` are `Send + Sync`. `set_default_resource` / `get_default_resource` use `SeqCst` atomic pointer exchange. `UnsynchronizedPoolResource` and `MonotonicBufferResource` are `Send` only (zero locking overhead).
- **Cache interference constants**: `hardware_destructive_interference_size` (`64` B on x86_64/AArch64; `128` B on Apple M-series L1/L2 prefetch pairs when targeting `apple-darwin`).

| Feature | C++17/20 | Rust | Java | Vetra (`$std::memory`) |
| :--- | :--- | :--- | :--- | :--- |
| PMR interface | `std::pmr::memory_resource` | `allocator_api::Allocator` | `SegmentAllocator` | `MemoryResource`, `PolymorphicAllocator` |
| Monotonic / Pool | `monotonic_buffer_resource`, `synchronized_pool_resource` | `bumpalo` / `typed-arena` | `Arena.ofConfined` / `ofShared` | `MonotonicBufferResource`, `SynchronizedPoolResource` |
| Smart pointers | `unique_ptr`, `shared_ptr`, `weak_ptr` | `Box`, `Arc`, `Weak` | GC | `UniquePtr`, `SharedPtr`, `WeakPtr` |
| Cache-line padding | `hardware_destructive_interference_size` | `crossbeam_utils::CachePadded` | `@Contended` | `hardware_destructive_interference_size` |

## 4. Test & Benchmark Guidance

- **Zero-spill verification**: back `MonotonicBufferResource` with `null_memory_resource()` and assert `BadAlloc` (`ERR_PMR_001`) triggers at exact capacity boundary without leaking prior constructions (`uninitialized_copy` rolls back constructed elements on error).
- **MT pool benchmark**: compare `SynchronizedPoolResource` vs `UnsynchronizedPoolResource` (thread-local) vs `new_delete_resource()` on 64 B..4 KiB mixed allocations across 8 threads.
