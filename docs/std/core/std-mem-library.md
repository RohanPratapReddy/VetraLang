# STANDARD MEMORY MANAGEMENT & CUSTOM ALLOCATORS LIBRARY ($std::mem)

- **NOTE**: This specification defines the complete Standard Memory Management Library (`$std::mem`, aliased as `$std::alloc`). It provides custom allocators (Arena, Slab, Buddy, Pool, Stack), smart pointers (`Unique`, `Shared`, `Weak`, `Pinned`), DMA page locking (`mlock`), and direct cache-line memory barrier controls.
- **NOTE**: For bulk/cryptographic memory operations (`mem_copy`, `secure_zero`, `MaybeUninit`), layout/provenance APIs, cross-tier `$vmem` DMA/protection ops, and safety type castings (`checked_cast`, `Pod`, `bit_cast`, `$dyn_cast`, `$transmute`), see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`$std::memops` / `$std::cast`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::mem` bridges high-level language safety with kernel-bypass low-level hardware memory management:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::mem::alloc`** | Custom allocators: `ArenaAllocator`, `SlabAllocator`, `BuddyAllocator`, `PoolAllocator`, `StackAllocator` | `$vmem.$tier1_sram` / `$vmem.$tier2_dram` |
| **`$std::mem::smart`** | Ownership & reference counting: `Unique<T>`, `Shared<T>`, `Weak<T>`, `Pinned<T>` | `$vmem.$tier2_dram` |
| **`$std::mem::dma`** | Zero-copy kernel bypass, DMA page locking (`PageLockedBuffer`), HugePages (2MB/1GB) | `$vmem.$tier2_dram` (Pinned RAM) |
| **`$std::mem::barrier`** | CPU memory fences (`mfence`, `sfence`, `lfence`), cache-line flushing (`clflushopt`) | CPU Memory Bus / L1 Cache |

- **ISR Zero-Heap & IST Stack Bridge**: Hard top-half ISRs enforce zero-heap allocation (`$@ IrqNoAllocGuard`, `IsrHeapAllocForbidden` `E8210`) using `$vmem.$tier1_sram` / dedicated `IST` stacks (`IdtBuilder::bind_ist_stack`), DMA `PageLockedBuffer` completion IRQs, and SMP TLB shootdown barriers via [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. CUSTOM ALLOCATOR ARCHITECTURE ($std::mem::alloc)

Standard general-purpose heap allocators suffer from fragmentation and indeterminate latency. `$std::mem` provides deterministic custom allocators:

## 1. Monotonic Arena Allocator (`ArenaAllocator`)
Allocates memory via an incrementing pointer. Deallocation is an $O(1)$ bulk operation that resets the cursor:

```vetra
$class: "ArenaAllocator" {
    $field: *mut u8 buffer_start;
    $field: u64 total_capacity;
    $field: u64 current_offset;

    $fn:"new"(u64 capacity_bytes) -> ArenaAllocator;
    $fn:"alloc"[T](u64 count) -> Result<*mut T, string>;
    $fn:"reset"() -> void;
    $fn:"bytes_allocated"() -> u64;
    $fn:"bytes_remaining"() -> u64;
}
```

## 2. Slab Allocator for Fixed-Sized Objects (`SlabAllocator`)
Maintains pools of identical-sized memory blocks with zero internal fragmentation and instantaneous $O(1)$ reuse:

```vetra
$class: "SlabAllocator"[T] {
    $field: u64 object_size;
    $field: u64 capacity_per_slab;
    $field: *void free_list_head;

    $fn:"new"(u64 initial_slabs) -> SlabAllocator[T];
    $fn:"allocate"() -> Result<*mut T, string>;
    $fn:"deallocate"(*mut T ptr) -> void;
}
```

## 3. Binary Buddy Allocator (`BuddyAllocator`)
Splits large blocks into power-of-2 sub-blocks to satisfy variable allocation requests, automatically coalescing buddies upon release:

```vetra
$struct: BuddyNode {
    u64 block_size;
    bool is_free;
    u64 memory_offset;
}

$class: "BuddyAllocator" {
    $field: u64 min_block_size;
    $field: u64 max_block_size;
    $field: *mut u8 pool_base;

    $fn:"new"(u64 min_size, u64 max_size) -> BuddyAllocator;
    $fn:"allocate"(u64 size) -> Result<*mut u8, string>;
    $fn:"deallocate"(*mut u8 ptr) -> void;
}
```

---

## 4. Fixed-Chunk Pool Allocator & LIFO Stack Allocator (`PoolAllocator`, `StackAllocator`)
Implements `PoolAllocator` and `StackAllocator` promised in Section 1:
```vetra
$class: "PoolAllocator" {
    $field: u64 chunk_size;
    $field: u64 total_chunks;
    $fn:"new"(u64 chunk_bytes, u64 chunk_count) -> PoolAllocator;
    $fn:"alloc_chunk"() -> Result<*mut u8, string>;
    $fn:"free_chunk"(*mut u8 ptr) -> void;
}

$class: "StackAllocator" {
    $field: *mut u8 base_ptr;
    $field: u64 capacity;
    $field: u64 marker_offset;
    $fn:"new"(u64 capacity_bytes) -> StackAllocator;
    $fn:"push_alloc"(u64 bytes, u64 align) -> Result<*mut u8, string>;
    $fn:"pop_to_marker"(u64 saved_marker) -> void;
}
```

---

# 3. SMART POINTERS & OWNERSHIP PRIMITIVES ($std::mem::smart)

## 1. Exclusive Zero-Cost Pointer (`Unique<T>`)
Strict single-owner semantic with deterministic RAII deallocation:
```vetra
$class: "Unique"[T] {
    $field: *mut T raw_ptr;

    $fn:"new"(T value) -> Unique[T];
    $fn:"get"() -> &T;
    $fn:"get_mut"() -> &mut T;
    $fn:"into_raw"(Unique[T] self) -> *mut T;
    $fn:"from_raw"(*mut T ptr) -> Unique[T];
}
```

## 2. Thread-Safe Atomic Reference Counted Pointer (`Shared<T>`)
Enables shared ownership across concurrent threads using atomic increment/decrement on the reference block:
```vetra
$class: "Shared"[T] {
    $field: *mut T raw_ptr;
    $field: *mut $atomic[u64] ref_count;

    $fn:"new"(T value) -> Shared[T];
    $fn:"clone"(&Shared[T] self) -> Shared[T];
    $fn:"strong_count"(&Shared[T] self) -> u64;
    $fn:"downgrade"(&Shared[T] self) -> Weak[T];
}

$class: "Weak"[T] {
    $field: *mut T raw_ptr;
    $field: *mut $atomic[u64] ref_count;

    $fn:"upgrade"(&Weak[T] self) -> Option<Shared[T]>;
}
```

## 3. Pinned Memory Pointer (`Pinned<T>`)
Guarantees that the underlying value will never be moved or relocated in virtual memory, essential for asynchronous DMA operations:
```vetra
$class: "Pinned"[T] {
    $field: *mut T raw_ptr;

    $fn:"pin"(T value) -> Pinned[T];
    $fn:"as_ref"(&Pinned[T] self) -> &T;
}
```

---

# 4. HARDWARE DMA & PAGE-LOCKED MEMORY ($std::mem::dma)

To enable true kernel-bypass DMA transfers between system RAM and NVMe controllers or GPUs, virtual pages must be locked in physical memory:

```vetra
$struct: PageLockDescriptor {
    u64 virtual_address;
    u64 physical_bus_address;
    u64 size_bytes;
    bool is_hugepage;
}

$class: "PageLockedBuffer" {
    $field: *mut u8 memory_ptr;
    $field: PageLockDescriptor descriptor;

    $fn:"alloc"(u64 size_bytes, bool use_2mb_hugepages) -> Result<PageLockedBuffer, string>;
    $fn:"get_bus_address"() -> u64; # Physical address for PCIe DMA controllers
    $fn:"free"() -> void;
}
```

---

# 5. HARDWARE MEMORY BARRIERS & CACHE CONTROLS ($std::mem::barrier)

Provides direct access to CPU instruction pipeline synchronization and cache line management:

```vetra
$fn:"memory_fence_acquire"() -> void;
$fn:"memory_fence_release"() -> void;
$fn:"memory_fence_full"() -> void;
$fn:"cache_line_flush"(*const void address) -> void; # clflushopt
$fn:"cache_line_prefetch"(*const void address, u32 locality_hint) -> void;
```

---

# 6. FORMAL STATE MACHINE: BUDDY ALLOCATOR SPLIT & COALESCE ($stmac)

The dynamic block management of the Buddy Allocator is governed by **`buddy_allocator_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_buddy_ready {
    $id: 0;
    $name: "BUDDY_POOL_READY";
    $desc: "Memory pool initialized and free-lists organized by power-of-two tiers";
}

$struct: $state_buddy_splitting {
    $id: 1;
    $name: "BLOCK_SPLITTING";
    $desc: "No exact block match; dividing larger power-of-two parent block into twin buddies";
}

$struct: $state_buddy_allocated {
    $id: 2;
    $name: "BLOCK_ALLOCATED";
    $desc: "Exact fitting block tagged as active and returned to caller";
}

$struct: $state_buddy_coalescing {
    $id: 3;
    $name: "BUDDY_COALESCING";
    $desc: "Released block merged with its adjacent twin buddy back into parent tier";
}

$struct: $state_buddy_oom_fault {
    $id: 4;
    $name: "OUT_OF_MEMORY_FAULT";
    $desc: "Insufficient contiguous blocks to satisfy requested allocation size";
}

$struct: $state_buddy_hugepage_pinned {
    $id: 5;
    $name: "BUDDY_HUGEPAGE_DMA_PINNED";
    $desc: "Contiguous 2MB/1GB buddy region locked in physical RAM for PCIe DMA";
}

# State machine declaration
$stmac: ($name <- "buddy_allocator_fsm"; $model <- "memory-allocator") {
    $current_state: &$state_buddy_ready;

    $transition: ($from <- &$state_buddy_ready, $to <- &$state_buddy_allocated, $guard <- (exact_match_found == true)) {
        $current_state <- &$state_buddy_allocated;
    }

    $transition: ($from <- &$state_buddy_ready, $to <- &$state_buddy_splitting, $guard <- (needs_split == true)) {
        $current_state <- &$state_buddy_splitting;
    }

    $transition: ($from <- &$state_buddy_splitting, $to <- &$state_buddy_allocated, $guard <- (target_size_reached == true)) {
        $current_state <- &$state_buddy_allocated;
    }

    $transition: ($from <- &$state_buddy_allocated, $to <- &$state_buddy_coalescing, $guard <- (block_freed == true)) {
        $current_state <- &$state_buddy_coalescing;
    }

    $transition: ($from <- &$state_buddy_coalescing, $to <- &$state_buddy_ready, $guard <- (coalescing_done == true)) {
        $current_state <- &$state_buddy_ready;
    }

    $transition: ($from <- &$state_buddy_ready, $to <- &$state_buddy_oom_fault, $guard <- (pool_exhausted == true)) {
        $current_state <- &$state_buddy_oom_fault;
    }

    $transition: ($from <- &$state_buddy_allocated, $to <- &$state_buddy_hugepage_pinned, $guard <- (dma_mlock_requested == true)) {
        $current_state <- &$state_buddy_hugepage_pinned;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        ArenaAllocator,
        SlabAllocator,
        BuddyAllocator,
        PoolAllocator,
        StackAllocator,
        Unique,
        Shared,
        Weak,
        Pinned,
        PageLockedBuffer
    };
    $fn: {
        memory_fence_acquire,
        memory_fence_release,
        memory_fence_full,
        cache_line_flush,
        cache_line_prefetch
    };
    $struct: {
        BuddyNode,
        PageLockDescriptor,
        $state_buddy_ready,
        $state_buddy_splitting,
        $state_buddy_allocated,
        $state_buddy_coalescing,
        $state_buddy_oom_fault,
        $state_buddy_hugepage_pinned
    };
    $stmac: {
        buddy_allocator_fsm
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. High-Speed Frame Allocations with `ArenaAllocator`
```vetra
at $env:$path::$default <- "std.mem" get { "ArenaAllocator" }

$fn:"render_game_frame"() -> void {
    # 64MB monotonic memory arena for per-frame temporary physics objects
    $var: ArenaAllocator frame_arena <- ArenaAllocator.new(64 * 1024 * 1024);

    # Fast sub-nanosecond pointer bump allocations
    $var: Result<*mut f32, string> vertex_scratch <- frame_arena.alloc[f32](10000);

    # Complete zero-cost instantaneous reclamation for next frame
    frame_arena.reset();
}
```

## 2. Kernel-Bypass Direct DMA Buffer Allocation
```vetra
at $env:$path::$default <- "std.mem" get { "PageLockedBuffer" }

$fn:"setup_nic_ring_buffer"() -> void {
    # Allocate 4MB page-locked memory backed by 2MB HugePages
    $var: Result<PageLockedBuffer, string> dma_buf_res <- PageLockedBuffer.alloc(4 * 1024 * 1024, true);

    $match (dma_buf_res) {
        Ok(buf) -> {
            u64 bus_addr <- buf.get_bus_address();
            $std::io::println("DMA Page Locked: Physical Bus Address = 0x{bus_addr:X}");
        },
        Err(err) -> $std::io::println("Failed to pin DMA pages: {err}")
    }
}
```

---

# 9. EXTENDED API REFERENCE: ALLOCATOR MATRIX, ERRORS, SAFETY & PARITY (`$std::mem`)

## 1. Allocator Complexity & Alignment Matrix

| Allocator | Alloc Time | Free Time | Fragmentation | Thread-Safety | `$vmem` Backing |
| :--- | :-: | :-: | :--- | :--- | :--- |
| `ArenaAllocator` | O(1) bump | O(1) bulk `reset()` | 0% external | `Send` (single-writer) | `$tier2_dram` |
| `SlabAllocator[T]` | O(1) freelist | O(1) freelist | 0% internal | `Send` (sharded per-core optional) | `$tier1_sram` / `$tier2_dram` |
| `BuddyAllocator` | O(log(max/min)) | O(log(max/min)) coalesce | Internal power-of-2 rounding | `Send` (external lock for MT) | `$tier2_dram` |
| `PoolAllocator` | O(1) | O(1) | Fixed chunk size | `Send` | `$tier2_dram` |
| `StackAllocator` | O(1) | O(1) `pop_to_marker` | 0% (strict LIFO) | `Send` | `$tier1_sram` / `$tier2_dram` |

## 2. Edge Cases & Ownership Contracts

- **Zero-sized & zero-count allocations**: `ArenaAllocator.alloc[T](0)` returns a valid, `align_of[T]()`-aligned non-null sentinel pointer without advancing `current_offset`.
- **Alignment rounding**: all allocators honor `align_of[T]()` (or explicit `align` in `StackAllocator.push_alloc`, which must be a power of two, else `ERR_MEM_002`).
- **`BuddyAllocator` power-of-two invariant**: `min_size >= 64` and `max_size >= min_size` MUST both be powers of two (`ERR_MEM_001` otherwise).
- **`Shared[T]` reference cycles**: `Shared[T]` uses atomic strong/weak refcounts (`Arc` semantics); cyclic `Shared` graphs leak unless broken with `Weak[T]`.
- **`Pinned[T]` & `__stackpointer__`**: `Pinned[T]` marks the underlying `$vmem` slot non-relocatable in `__addr_trans_table__` so background compaction never moves the physical address during active DMA.
- **`PageLockedBuffer` privileges**: if `mlock` / `VirtualLock` exceeds `RLIMIT_MEMLOCK` or 2 MiB HugePages are unavailable, `alloc` returns `Err(ERR_MEM_004)` without leaking virtual mappings.

## 3. Error Codes (`ERR_MEM_001`–`ERR_MEM_008`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_MEM_001` | `INVALID_BUDDY_BOUNDS` | `min_size` / `max_size` not power of two or `min_size > max_size` |
| `ERR_MEM_002` | `INVALID_ALIGNMENT` | `align` is 0 or not a power of two |
| `ERR_MEM_003` | `ALLOCATOR_OUT_OF_MEMORY` | Arena, slab, buddy, pool, or stack capacity exhausted |
| `ERR_MEM_004` | `DMA_PAGE_LOCK_FAILED` | `mlock` / `VirtualLock` / HugePage reservation denied (`ENOMEM` / `EPERM`) |
| `ERR_MEM_005` | `INVALID_STACK_MARKER` | `StackAllocator.pop_to_marker` passed marker `> current_offset` |
| `ERR_MEM_006` | `DOUBLE_FREE_OR_FOREIGN_PTR` | `deallocate` / `free_chunk` given pointer outside allocator range (debug profile) |
| `ERR_MEM_007` | `SHARED_REFCOUNT_OVERFLOW` | `Shared[T]` clone exceeded `u64::MAX / 2` references |
| `ERR_MEM_008` | `DMA_BUS_ADDR_UNAVAILABLE` | Unprivileged process lacks `/proc/self/pagemap` or IOMMU bus address mapping |

## 4. Thread-Safety, Platform Notes & Parity

- **Smart pointers**: `Unique[T]` is `Send` if `T: Send` and `Sync` if `T: Sync`. `Shared[T]` and `Weak[T]` are `Send + Sync` when `T: Send + Sync` (atomic `fetch_add`/`fetch_sub` with `Release`/`Acquire` fence on drop).
- **Barriers & cache ops**: `memory_fence_acquire/release/full` lower to `dmb ish` (AArch64) or compiler barrier + `mfence` (x86_64). `cache_line_flush` lowers to `clflushopt` (x86_64) or `dc cvac` (AArch64).

| Feature | C | C++ | Python | Rust | Java | Vetra (`$std::mem`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Arena / Pool | – | `std::pmr::monotonic_buffer_resource` | – | `bumpalo` | `Arena` (FFM) | `ArenaAllocator`, `PoolAllocator` |
| Exclusive pointer | `malloc` / `free` | `std::unique_ptr` | – | `Box<T>` | – | `Unique[T]` |
| Atomic ref-count | – | `std::shared_ptr` / `weak_ptr` | refcount + GC | `Arc<T>` / `Weak<T>` | GC | `Shared[T]`, `Weak[T]` |
| Pinned / DMA memory | `mlock` | – | `mmap.mlock` | `Pin<Box<T>>` | `MemorySegment` | `Pinned[T]`, `PageLockedBuffer` |

## 5. Test & Benchmark Guidance

- **Leak & cycle tests**: allocate 10⁵ `Unique[T]` and `Shared[T]` objects across threads; verify `strong_count() == 1` after worker join and `Weak.upgrade().is_none()` after last `Shared` drop.
- **Allocator benchmark**: measure `ArenaAllocator.alloc` (< 2 ns) and `SlabAllocator.allocate`/`deallocate` (< 5 ns) vs general-purpose heap.
