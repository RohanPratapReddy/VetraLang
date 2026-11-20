# STANDARD MEMORY MANAGEMENT & CUSTOM ALLOCATORS LIBRARY ($std::mem)

- **NOTE**: This specification defines the complete Standard Memory Management Library (`$std::mem`, aliased as `$std::alloc`). It provides the `Allocator` interface, custom allocators (Arena, Slab, Buddy, Pool, Stack, TLSF, combinators), smart pointers (`Unique`, `Shared`, `Weak`, `Pinned`), DMA page locking (`mlock`), allocator statistics, and direct cache-line memory barrier controls.
- **NOTE**: For bulk/cryptographic memory operations (`mem_copy`, `secure_zero`, `MaybeUninit`), layout/provenance APIs (`Layout`, `NonNull`), cross-tier `$vmem` DMA/protection ops, and safety type castings (`checked_cast`, `Pod`, `bit_cast`, `$dyn_cast`, `$transmute`), see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) (`$std::memops` / `$std::cast`). C++ `<memory>` smart pointers/`<memory_resource>` PMR parity lives in [`std-memory-resources-library.md`](std-memory-resources-library.md) (`$std::memory`); this document owns the *Vetra-native* allocators with `$vmem` tier binding and the ownership primitives built on them.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: tier names follow the six canonical `$vmem` tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`); the previous `$tier1_sram` is the documented alias of `$tier0_cache`/`$tier1_vram` (alias table in [`containers-and-constants.md`](../../conventions/containers-and-constants.md)). Errors are the typed `$enum` `MemError` (section 11.4). Method receivers keep the dominant forms of this file (gap `R2-A5-02`).

## Table of contents

1. Architecture & sub-namespace layout (execution classes)
2. The `Allocator` interface, `AllocStats` and tier policy
3. Custom allocator architecture (`$std::mem::alloc`): Arena, Slab, Buddy, Pool, Stack, TLSF, combinators
4. Smart pointers & ownership primitives (`$std::mem::smart`)
5. Hardware DMA & page-locked memory (`$std::mem::dma`)
6. Hardware memory barriers & cache controls (`$std::mem::barrier`)
7. Allocation diagnostics (`$std::mem::diag`)
8. Formal state machine: buddy allocator split & coalesce (`$stmac`)
9. Export declarations (`$export`)
10. Practical ingestion & usage examples
11. Extended API reference: allocator matrix, errors, safety & parity

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::mem` bridges high-level language safety with kernel-bypass low-level hardware memory management:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::mem::alloc`** | `Allocator` interface, custom allocators: `ArenaAllocator`, `SlabAllocator`, `BuddyAllocator`, `PoolAllocator`, `StackAllocator`, `TlsfAllocator`, combinators (`FallbackAllocator`, `StatsAllocator`, `GuardedAllocator`) | `$vmem.$tier0_cache` (on-die scratch, alias `$tier1_sram`) / `$vmem.$tier2_dram` |
| **`$std::mem::smart`** | Ownership & reference counting: `Unique[T]`, `Shared[T]`, `Weak[T]`, `Pinned[T]` | `$vmem.$tier2_dram` |
| **`$std::mem::dma`** | Zero-copy kernel bypass, DMA page locking (`PageLockedBuffer`), HugePages (2MB/1GB), scatter-gather lists, IOMMU mapping | `$vmem.$tier2_dram` (Pinned RAM) |
| **`$std::mem::barrier`** | CPU memory fences (`mfence`, `sfence`, `lfence`, `dmb`), cache-line flushing (`clflushopt`, `clwb`, `dc cvac`), prefetch, non-temporal hints | CPU Memory Bus / L1 Cache |
| **`$std::mem::diag`** | Allocation statistics, leak tracking, high-water marks, fragmentation index | metadata only (`$tier2_dram`) |

- **ISR Zero-Heap & IST Stack Bridge**: Hard top-half ISRs enforce zero-heap allocation (`$@ IrqNoAllocGuard`, `IsrHeapAllocForbidden` `E8210`) using `$vmem.$tier0_cache`-resident (`$tier1_sram` alias) scratch / dedicated `IST` stacks (`IdtBuilder::bind_ist_stack`), DMA `PageLockedBuffer` completion IRQs, and SMP TLB shootdown barriers via [`$std::interrupts`](../systems/std-interrupts-library.md). Inside a hard ISR only `StackAllocator` over the ISR scratch region and pre-sized `PoolAllocator`s are legal; every other allocator raises `E8210`.

## 1.1 Execution classes

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | `alloc`/`allocate`/`deallocate`/`reset`/`pop_to_marker`/`Unique.*`/`Shared.clone`/`downgrade`/`upgrade` (atomic RMW is a hardware operation, not a park) | runs on the caller; never parks; allocation fast paths are lock-free per-core (slab magazines, arena bump) |
| **ASYNC** | `PageLockedBuffer.alloc` (the `mlock`/hugepage reservation and IOMMU map are kernel work), `HugePagePool.reserve`, `GrowingArena` upstream chunk refill when the upstream is a `$tier5_storage`/`$tier3_cxl` mapping | return `$handle[Result[...]]`; `await` parks only the awaiting routine; completion via `$intr_cycle`. The fast path (`Arena`, `Slab`, `Pool`, `Stack`, `Buddy`, `Tlsf` on an already-mapped region) is COMPUTE |
| **SYNC-GATE** | the page-table/TLB *commit* of a new slab region (`valloc` of the backing chunk; population is lazy and ASYNC) and the constant-time zeroization inside `Unique.drop_secret`/`secure_zero` | the only gates this library touches; both are engine-internal and bounded (< 2 us commit for a 2 MiB mapping) |
| fences | `memory_fence_*`, `cache_line_flush*`, `cache_line_prefetch` | ISA instructions (hardware ordering), not scheduling events; they are *not* SYNC-GATEs. A *durability* fence toward `$tier5_storage` is the strict-durability SYNC-GATE owned by [`std-fs-library.md`](std-fs-library.md), not this library |

---

# 2. THE `Allocator` INTERFACE, `AllocStats` AND TIER POLICY

Every allocator in section 3 implements the `Allocator` trait; containers (`$list`, `$hash_table`, ...) and smart pointers are generic over it (`Unique[T, A]`, section 4). The default allocator of a program is the `$tier2_dram` slab allocator of the engine ([`containers-and-constants.md`](../../conventions/containers-and-constants.md) section on tier rules); `$std::mem` allocators are opt-in at the declaration site.

```vetra
$enum: AllocatorKind : u8 { Arena = 0, Slab = 1, Buddy = 2, Pool = 3, Stack = 4, Tlsf = 5, Fallback = 6, Stats = 7, Guarded = 8 }

$struct: AllocStats {
    u64 allocations;          # successful allocate calls
    u64 deallocations;
    u64 failed_allocations;
    u64 bytes_in_use;
    u64 bytes_high_water;
    u64 bytes_reserved;       # backing region size (capacity)
    u64 live_objects;
    f64 fragmentation_index;  # 1 - largest_free_block / total_free (0.0 for arena/pool/stack)
}

$trait: Allocator {
    # allocate `layout.size` bytes aligned to `layout.align`; contents uninitialized
    $fn:"allocate"(Layout layout) -> Result[NonNull[u8], MemError];
    $fn:"allocate_zeroed"(Layout layout) -> Result[NonNull[u8], MemError];       # default: allocate + mem_zero
    # `layout` MUST equal the layout used at allocation (debug profile checks, ERR_MEM_DOUBLE_FREE_OR_FOREIGN_PTR)
    $fn:"deallocate"(NonNull[u8] ptr, Layout layout) -> void;
    $fn:"deallocate_checked"(NonNull[u8] ptr, Layout layout) -> Result[void, MemError];   # debug-profile validation variant (double free / foreign pointer / layout mismatch)
    $fn:"grow"(NonNull[u8] ptr, Layout old, Layout new) -> Result[NonNull[u8], MemError];     # preserves old.size bytes
    $fn:"shrink"(NonNull[u8] ptr, Layout old, Layout new) -> Result[NonNull[u8], MemError];
    $fn:"owns"(NonNull[u8] ptr) -> bool;                                          # O(1) range test; false for foreign pointers
    $fn:"stats"() -> AllocStats;
    $fn:"kind"() -> AllocatorKind;
}

$struct: TierPolicy {
    str tier;                 # "$tier0_cache" | "$tier1_vram" | "$tier2_dram" | "$tier3_cxl" | "$tier4_zram" | "$tier5_storage"
    bool numa_local;          # bind to the NUMA node of the creating worker
    bool huge_pages;          # request 2 MiB pages for regions >= 2 MiB
    bool zero_on_free;        # constant-time zero of released memory (secret arenas)
}
```

Rules shared by all allocators:

- **Alignment**: `layout.align` must be a power of two `>= 1`, else `Err(ERR_MEM_INVALID_ALIGNMENT)`; the returned pointer is a multiple of `align`; zero-sized requests return a dangling `align`-aligned non-null pointer (never dereferenceable, `deallocate` of it is a no-op) without consuming capacity.
- **Overflow**: `layout.size` is already a checked `usize` from `Layout::from_size_align`; array helpers (`alloc_slice`) multiply with checked arithmetic and return `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY` on overflow.
- **Tier**: the tier is chosen at construction (`TierPolicy`); pointers carry their tier in the high bits of the 256-bit logical address (compact_64 mode stores it in the page-table entry), so `deallocate` always routes to the right backend. A `$tier5_storage` allocator is a file-backed mapping accessed with `O_DIRECT` ASYNC I/O and is only constructible with `ArenaAllocator::on_storage` / `PoolAllocator::on_storage`.
- **`$vmem` relocation**: pointers handed out are *logical* (`$vmem`) pointers and stay valid across background compaction; `Pinned[T]` / `PageLockedBuffer` opt out of relocation (section 4.3, 5).

---

# 3. CUSTOM ALLOCATOR ARCHITECTURE ($std::mem::alloc)

Standard general-purpose heap allocators suffer from fragmentation and indeterminate latency. `$std::mem` provides deterministic custom allocators:

## 3.1 Monotonic Arena Allocator (`ArenaAllocator`)
Allocates memory via an incrementing pointer. Deallocation is an $O(1)$ bulk operation that resets the cursor. Bump-pointer fast path: `cur = align_up(cur, align); new = cur + size; if new > end -> OOM; cur = new` (3-5 instructions, no atomics on the single-writer form). `ArenaAllocator::new_shared` advances the cursor with a compare-and-swap loop (lock-free, exact alignment and exact fit, section 3.1.1); a fixed-alignment `fetch_add` variant is wait-free but never trims (3.1.1).

```vetra
$class: "ArenaAllocator" {
    $field: *mut u8 buffer_start;
    $field: u64 total_capacity;
    $field: u64 current_offset;

    $fn:"new"(u64 capacity_bytes) -> Result[ArenaAllocator, MemError];                         # $tier2_dram, committed lazily
    $fn:"with_policy"(u64 capacity_bytes, TierPolicy policy) -> Result[ArenaAllocator, MemError];
    $fn:"on_storage"(str path, u64 capacity_bytes) -> $handle[Result[ArenaAllocator, MemError]];   # $tier5_storage mapping (ASYNC open)
    $fn:"alloc"[T](u64 count) -> Result[*mut T, MemError];
    $fn:"alloc_zeroed"[T](u64 count) -> Result[*mut T, MemError];
    $fn:"place"[T](T value) -> Result[&mut T, MemError];                                       # move a value in; registers its $drop (see notes)
    $fn:"new_shared"(u64 capacity_bytes) -> Result[ArenaAllocator, MemError];                    # lock-free CAS cursor (3.1.1), usable from several routines and threads
    $fn:"alloc_slice"[T](u64 count) -> Result[&mut [T], MemError];                              # uninitialized elements exposed as MaybeUninit by the borrow checker
    $fn:"alloc_str"(&str s) -> Result[&str, MemError];                                          # copies bytes into the arena
    $fn:"marker"() -> ArenaMarker;                                                              # O(1) save point
    $fn:"rewind"(ArenaMarker m) -> Result[void, MemError];                                      # O(1) partial reset; ERR_MEM_INVALID_STACK_MARKER if m > current_offset
    $fn:"scope"() -> ArenaScope;                                                                # RAII: rewinds on $drop
    $fn:"reset"() -> void;
    $fn:"bytes_allocated"() -> u64;
    $fn:"bytes_remaining"() -> u64;
}

$struct: ArenaMarker { u64 offset; u64 generation; }     # generation bumps on reset(): stale markers rejected

# arena that chains fixed-size chunks from an upstream allocator instead of failing (bumpalo-style)
$class: "GrowingArena" {
    $fn:"new"(u64 chunk_bytes <- 65536, &mut dyn Allocator upstream) -> GrowingArena;
    $fn:"alloc"[T](u64 count) -> Result[*mut T, MemError];
    $fn:"reset"() -> void;               # keeps the largest chunk, returns the rest upstream
    $fn:"chunk_count"() -> u64;
}
```

Notes: objects placed in an arena are **never individually dropped**; the arena runs `$drop` only for values stored through `Arena.place[T](value)` which registers a drop-list node (16 B) in the arena itself (`reset`/`rewind` run the registered drops in reverse allocation order before moving the cursor). Raw `alloc[T]` returns uninitialised storage. `bytes_remaining` is `capacity - current_offset` *before* alignment padding of the next request.

### 3.1.1 Thread-Safe Arenas: Three Designs, Correctness Rules and Measured Costs

An arena is a cursor over one region; making it thread-safe means choosing who may move the cursor. Three designs exist; the choice is a cost and capability trade, measured on the reference host (Intel Xeon Gold 6230R VM, 6 vCPUs; micro-benchmarks of 16-byte requests, 4,000,000 per thread; only the ratios are portable). The executed x86-64 form of the CAS design with a four-thread byte-level audit is in [`vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) 5.20 and [`6-...`](../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) 6.18; the AArch64 and RISC-V forms are in [`vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) 3.6 (assembled only).

| Design | Cursor update | Alignment | Progress | Cost per request, 1 / 2 / 4 threads | Use |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Per-thread arena** (one `ArenaAllocator` per `$thread`/worker `W`) | plain add, no atomic | any (`align_up` on the real address) | wait-free (no sharing) | 1.1 / 1.1 / 1.2 ns | hot paths, per-request scratch, per-worker slabs; the default recommendation |
| **Shared exact** (`new_shared`: CAS on the offset) | `compare_exchange_weak(Relaxed, Relaxed)` loop | any power of two, padding computed from the real address | lock-free, **not** wait-free | 11.7 / 94 / 367 ns | irregular or cold producers that must share one region |
| **Shared fixed** (proposed `new_shared_fixed`, `PENDING CONVENTION R5-MEM-01`: fetch_add) | `fetch_add(round_up(size, A))` | one constant `A` (power of two) fixed at construction | wait-free on targets with native RMW (`lock xadd`, `ldadd`) | 6.9 / 29 / 69 ns | fixed-size record streams (log entries, packets) |

Correctness rules (each is exercised by the executed audit unless noted):

1. **Alignment is a property of the address.** Round the *address* (`base + offset`) up to the alignment, not only the size. Rounding sizes to 16 (a common textbook version) keeps chunks 16-aligned only when `base` is 16-aligned and every request is a multiple of 16, and silently ignores a request for 64. The alignment must be a power of two and non-zero (`ERR_MEM_INVALID_ALIGNMENT`).
2. **Overflow-safe arithmetic.** Reject `size > capacity` first; then check the carry of `base + cur + align - 1` and of `aligned_offset + size`; compare *offsets* with the capacity, never a computed pointer with the end. A hostile `size` of `2^64 - 8` must return `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY` and must not change the cursor.
3. **A failed request changes nothing** (CAS design: the exits precede the `compare_exchange`). A rejected request must not consume the remaining space.
4. **Memory order.** The cursor update is `Relaxed`: the atomic RMW already guarantees disjoint ranges. The *contents* of a chunk are published by whatever passes the pointer on (`Release` store or channel send, `Acquire` load or receive), never by the allocation.
5. **ABA.** Between resets the cursor only grows, so a value seen by the loop can recur only after a `reset` or a rewind. Therefore `reset()` of a shared arena requires a quiescent point (no thread inside `alloc`, no live chunk used afterwards; `ArenaMarker.generation` makes a stale marker fail with `ERR_MEM_INVALID_STACK_MARKER`). Concurrent release exists only in stack form: `release_top(end, mark)` is a CAS from the owner's end offset back to its mark and succeeds only while the owner's chunk is still the top, so it can never free another thread's chunk. **Trimming is forbidden**: lowering the cursor after another thread advanced it hands the same bytes to two threads, so alignment padding in the fixed design stays reserved (an earlier draft of this document said the `fetch_add` form "trims"; that sentence is withdrawn).
6. **Fixed design bounds.** The over-advanced cursor of a failed `fetch_add` must be treated as exhausted (`old + size > capacity`), a pre-load of the cursor above the capacity returns exhaustion without another add, and `size <= capacity` is checked first, so the drift stays below `threads * max_size` over the capacity and the 64-bit cursor cannot wrap.
7. **Zeroing and reuse.** Fresh `$tier2_dram` pages are zero; memory returned after `reset` is not (use `alloc_zeroed`). A chunk that crosses a page boundary of an arena created with `on_storage` is faulted in on first touch and may park on the page-in path (ASYNC at the tier boundary, not in the allocator).

**False sharing rules (measured).** (a) Per-thread arena *headers* (cursor, bound) of different threads must not share a cache line: 24-byte headers adjacent in an array cost 17.3 ns per request at four threads against 2.7 ns when each header is padded to a 64-byte line (6.4 times), 9.3 against 2.5 ns at two threads; the same effect for plain atomic counters at strides 8, 16, 32, 64, 128 and 256 bytes is 67.1, 68.2, 48.8, 6.4, 6.5, 6.5 ns per `fetch_add` with four threads. (b) Padding the cursor away from `base`/`capacity` *inside one shared arena header* gave no gain (every allocating thread writes that line anyway): 12.1 / 98.8 / 407 ns against 11.7 / 94.2 / 367 ns. The shared header still places the cursor alone on its line so that non-allocating readers of `base`/`capacity` are not invalidated (not measured separately). (c) Chunks of one shared arena that are handed to different threads can themselves share a line: per-thread hot objects are requested with `align = CACHE_LINE_PAD` or taken from a per-thread arena. (d) Cache-line size facts used by `CACHE_LINE_PAD` (`std-sync-library.md` 1.2): x86-64 Intel and AMD 64 bytes (measured here: a 64-byte stride already removes the penalty, 128 buys nothing on this CPU; adjacent-line prefetch can make 128 useful for streaming patterns, not measured); AArch64 reports it in `CTR_EL0.DminLine` (log2 of the line in 4-byte words; 64 bytes on typical Neoverse/Cortex-A cores, 128 reported by `hw.cachelinesize` on Apple M-series, 256 on Fujitsu A64FX); POWER9/10 128 bytes; RISC-V is implementation defined (read from the device tree `cache-block-size` or `riscv_hwprobe`). The non-x86 values are from vendor documentation and were not measured on this host; the target description (`targets.md`, read only) is the owner of the per-target value (`PENDING CONVENTION R5-MEM-02`: the table of per-target line sizes is not in `targets.md`).

**Mark/rewind interplay.** `marker()`/`rewind()` and `scope()` are valid on a per-thread arena (nested scopes release in reverse order, registered drops run first). On a shared arena a nested scope is only valid if the owner has exclusive use, which the type system expresses by `&mut ArenaAllocator`; shared use goes through `release_top`. `rewind` never moves the cursor above its current value (`ERR_MEM_INVALID_STACK_MARKER`).

> **PENDING CONVENTION (R5-MEM-01)**: names and signatures of the fixed-alignment shared form (`new_shared_fixed(capacity, align)`) and of the stack-form concurrent release (`release_top`) are proposals; conventions define neither. `new_shared` keeps its signature and now means the exact CAS design.

## 3.2 Slab Allocator for Fixed-Sized Objects (`SlabAllocator`)
Maintains pools of identical-sized memory blocks with zero internal fragmentation and instantaneous $O(1)$ reuse. Slabs are 64 KiB (or `huge_pages`: 2 MiB) regions carved into `capacity_per_slab = floor((slab_bytes - header) / stride)` objects, `stride = align_up(size_of[T](), max(align_of[T](), 8))`; each slab keeps an intrusive free list (the first word of a free object points to the next, so a use-after-free write is detectable by the debug-profile poison pattern `0xDD`). Slabs sit on three lists (`full`, `partial`, `empty`); allocation takes from the `partial` head. A **per-core magazine** (two arrays of 32 object pointers, loaded/unloaded in whole magazines from the depot) makes the common path lock-free and cache-local (Bonwick magazine layer); cross-thread frees go to the freeing core's magazine and migrate lazily.

```vetra
$class: "SlabAllocator"[T] {
    $field: u64 object_size;
    $field: u64 capacity_per_slab;
    $field: *void free_list_head;

    $fn:"new"(u64 initial_slabs) -> Result[SlabAllocator[T], MemError];
    $fn:"with_policy"(u64 initial_slabs, TierPolicy policy) -> Result[SlabAllocator[T], MemError];
    $fn:"allocate"() -> Result[*mut T, MemError];
    $fn:"allocate_init"(T value) -> Result[*mut T, MemError];          # allocate + move value in (no uninitialised window)
    $fn:"deallocate"(*mut T ptr) -> void;                              # runs T's $drop only via deallocate_drop
    $fn:"deallocate_drop"(*mut T ptr) -> void;
    $fn:"shrink"() -> u64;                                             # returns number of empty slabs released to the tier
    $fn:"slab_count"() -> u64;
    $fn:"live_objects"() -> u64;
}
```

Cache coloring: successive slabs start their first object at offsets `0, 64, 128, ...` (up to the slab tail slack) to spread objects over cache sets. `shrink` keeps one empty slab as a hysteresis reserve.

## 3.3 Binary Buddy Allocator (`BuddyAllocator`)
Splits large blocks into power-of-2 sub-blocks to satisfy variable allocation requests, automatically coalescing buddies upon release. Block size `2^k` with `min_size <= 2^k <= max_size`; one free list per order plus a split-bit bitmap (1 bit per pair of buddies, `xor` toggle on split/merge: `buddy_offset = offset ^ block_size`). Allocation of size `s`: order `k = ceil(log2(max(s, min_size)))`; find the smallest free order `>= k`, split downward pushing the upper halves onto lower free lists. Free: toggle the pair bit; if the buddy is free, remove it from its list and merge, repeat upward.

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

    $fn:"new"(u64 min_size, u64 max_size) -> Result[BuddyAllocator, MemError];    # both powers of two, min_size >= 64
    $fn:"allocate"(u64 size) -> Result[*mut u8, MemError];
    $fn:"deallocate"(*mut u8 ptr) -> void;                                         # size recovered from the order tag
    $fn:"block_size_of"(*mut u8 ptr) -> u64;
    $fn:"largest_free_block"() -> u64;
    $fn:"free_bytes"() -> u64;
    $fn:"fragmentation_index"() -> f64;
    $fn:"free_list_lengths"() -> $list[u64];                                       # one entry per order (diagnostic)
}
```

Worst-case internal fragmentation is 50% (a request of `2^k + 1` rounds to `2^(k+1)`); external fragmentation is bounded because buddies always re-merge. The pool base is aligned to `max_size`, so every block of order `k` is `2^k`-aligned (usable directly for hugepage-aligned DMA regions).

## 3.4 Fixed-Chunk Pool Allocator & LIFO Stack Allocator (`PoolAllocator`, `StackAllocator`)
Implements `PoolAllocator` and `StackAllocator` promised in Section 1:
```vetra
$class: "PoolAllocator" {
    $field: u64 chunk_size;
    $field: u64 total_chunks;
    $fn:"new"(u64 chunk_bytes, u64 chunk_count) -> Result[PoolAllocator, MemError];
    $fn:"new_shared"(u64 chunk_bytes, u64 chunk_count) -> Result[PoolAllocator, MemError];     # CAS free list (ABA-safe tagged head), `Sync`
    $fn:"on_storage"(str path, u64 chunk_bytes, u64 chunk_count) -> $handle[Result[PoolAllocator, MemError]];
    $fn:"alloc_chunk"() -> Result[*mut u8, MemError];
    $fn:"free_chunk"(*mut u8 ptr) -> void;
    $fn:"free_chunks"() -> u64;
    $fn:"index_of"(*mut u8 ptr) -> Option[u64];                  # chunk index, None for foreign pointers
}

$struct: StackMarker { u64 offset; u64 generation; }

$class: "StackAllocator" {
    $field: *mut u8 base_ptr;
    $field: u64 capacity;
    $field: u64 marker_offset;
    $fn:"new"(u64 capacity_bytes) -> Result[StackAllocator, MemError];
    $fn:"over"(*mut u8 region, u64 capacity_bytes) -> StackAllocator;        # adopt caller memory (ISR scratch, IST stack top)
    $fn:"push_alloc"(u64 bytes, u64 align) -> Result[*mut u8, MemError];
    $fn:"marker"() -> StackMarker;
    $fn:"pop_to_marker"(u64 saved_marker) -> Result[void, MemError];
    $fn:"pop_to"(StackMarker m) -> Result[void, MemError];
    $fn:"scope"() -> StackScope;                                              # RAII pop on $drop
}
```

`PoolAllocator` uses an index-based free list in a side array when `chunk_bytes < 8` (chunks too small to embed a pointer) and an intrusive free list otherwise; `free_chunk` verifies `(ptr - base) % chunk_size == 0` in `debug`. `StackAllocator.pop_to_marker` must pop in strict LIFO order (a marker newer than `current_offset` is `ERR_MEM_INVALID_STACK_MARKER`).

## 3.5 Real-Time TLSF Allocator (`TlsfAllocator`) and combinators

For general variable-size allocation with **O(1) worst case** (the allocator of choice for `$baremetal`, `$realtime`, and hard-deadline routines), `TlsfAllocator` implements the Two-Level Segregated Fit algorithm (Masmano et al.): first-level index `fl = floor(log2 size)`, second-level subdivision into `2^SLI` classes (`SLI <- 5` -> 32 sub-classes), two bitmaps found with `ffs`/`fls`, immediate boundary-tag coalescing. Per-allocation overhead is one 16-byte header; fragmentation is typically < 15% on mixed workloads.

```vetra
$class: "TlsfAllocator" {
    $fn:"new"(u64 pool_bytes) -> Result[TlsfAllocator, MemError];
    $fn:"over"(*mut u8 region, u64 pool_bytes) -> Result[TlsfAllocator, MemError];     # adopt memory; no OS calls at all
    $fn:"add_pool"(*mut u8 region, u64 bytes) -> Result[void, MemError];                # grow with a second region
    $fn:"allocate"(u64 size, u64 align <- 8) -> Result[*mut u8, MemError];
    $fn:"deallocate"(*mut u8 ptr) -> void;
    $fn:"reallocate"(*mut u8 ptr, u64 new_size) -> Result[*mut u8, MemError];
    $fn:"check_integrity"() -> Result[void, MemError];                                   # walks all blocks; debug/test only
}

# combinators implementing Allocator over other allocators
$class: "FallbackAllocator" {     # try `primary`, on ERR_MEM_ALLOCATOR_OUT_OF_MEMORY use `secondary`; routing by owns()
    $fn:"new"(&mut dyn Allocator primary, &mut dyn Allocator secondary) -> FallbackAllocator;
}
$class: "StatsAllocator" {        # wraps any allocator and records AllocStats with relaxed atomics
    $fn:"new"(&mut dyn Allocator inner) -> StatsAllocator;
    $fn:"snapshot"() -> AllocStats;
}
$class: "GuardedAllocator" {      # electric-fence style: guard pages + 8-byte canaries + 0xDD poison; debug/test builds only
    $fn:"new"(&mut dyn Allocator inner, u32 canary_bytes <- 8) -> GuardedAllocator;
    $fn:"verify_all"() -> Result[void, MemError];                         # ERR_MEM_HEAP_CORRUPTION on a damaged canary
}
```

`GuardedAllocator` turns an overflow into an immediate protection fault (E8316 allocated-space violation, `ERR_VMEM_ALLOCATED_SPACE_VIOLATION`) at the exact instruction; in `release` it is a pass-through and compiles to nothing.

---

# 4. SMART POINTERS & OWNERSHIP PRIMITIVES ($std::mem::smart)

All smart pointers are `$drop`-driven RAII (conventions: lifecycle order in [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) section 4.4). Move semantics are the default; `Shared.clone` is an explicit, counted copy.

## 4.1 Exclusive Zero-Cost Pointer (`Unique[T]`)
Strict single-owner semantic with deterministic RAII deallocation (`sizeof == pointer`, no refcount, no header):
```vetra
$class: "Unique"[T] {
    $field: *mut T raw_ptr;

    $fn:"new"(T value) -> Result[Unique[T], MemError];                       # default allocator
    $fn:"new_in"[A: Allocator](T value, &mut A alloc) -> Result[Unique[T], MemError];
    $fn:"get"() -> &T;
    $fn:"get_mut"() -> &mut T;
    $fn:"into_inner"() -> T;                                   # moves the value out and frees the box
    $fn:"leak"() -> &mut T;                                    # never freed; for process-lifetime singletons
    $fn:"into_raw"() -> *mut T;
    $fn:"from_raw"(*mut T ptr) -> Unique[T];                                 # $unsafe: ptr must come from into_raw of the same allocator
    $fn:"drop_secret"() -> void;                               # constant-time zero (secure_zero) then free; the SYNC-GATE of section 1.1
}
```

## 4.2 Thread-Safe Atomic Reference Counted Pointer (`Shared[T]`)
Enables shared ownership across concurrent threads using atomic increment/decrement on the reference block. Layout: `[strong: u64][weak: u64][value]` in one allocation; the weak count includes one implicit weak held by all strong owners together (so the block is freed when `weak` hits 0). `clone`: `strong.fetch_add(1, Relaxed)` (overflow check at `u64::MAX/2`, `ERR_MEM_SHARED_REFCOUNT_OVERFLOW`); drop: `strong.fetch_sub(1, Release)`; last owner issues an `Acquire` fence, drops `T`, then releases the implicit weak.

```vetra
$class: "Shared"[T] {
    $field: *mut T raw_ptr;
    $field: *mut $atomic[u64] ref_count;

    $fn:"new"(T value) -> Result[Shared[T], MemError];
    $fn:"new_cyclic"(fn(&Weak[T]) -> T build) -> Result[Shared[T], MemError];     # self-referential graphs without leaks
    $fn:"clone"() -> Shared[T];
    $fn:"strong_count"() -> u64;
    $fn:"weak_count"() -> u64;
    $fn:"downgrade"() -> Weak[T];
    $fn:"ptr_eq"(&Shared[T] a, &Shared[T] b) -> bool;
    $fn:"get_mut"() -> Option[&mut T];                         # Some only when strong == 1 and weak == 0
    $fn:"make_mut"() -> &mut T;                                # clone-on-write when shared (T: Clone)
    $fn:"try_unwrap"() -> Result[T, Shared[T]];                     # Ok when sole owner
}

$class: "Weak"[T] {
    $field: *mut T raw_ptr;
    $field: *mut $atomic[u64] ref_count;

    $fn:"upgrade"() -> Option[Shared[T]];                            # CAS loop on strong: never resurrects a dropped value
    $fn:"strong_count"() -> u64;
    $fn:"clone"() -> Weak[T];
}
```

`Shared[T]` provides **no interior mutability**: mutate shared data through `Shared[Guarded[T]]` ([`std-concurrency-library.md`](std-concurrency-library.md); `Guarded[T]` is the data-owning mutex, `Mutex[T]` in sibling docs is its alias) or the safety cells of [`$std::memops::safety`](std-memory-ops-and-casting-library.md). Single-thread-only counting (`Rc`) is intentionally not provided as a separate type: the compiler lowers the counts to non-atomic operations when escape analysis proves that no clone of the `Shared` ever crosses a routine boundary (an optimisation visible only in performance, no source annotation), keeping one type.

## 4.3 Pinned Memory Pointer (`Pinned[T]`)
Guarantees that the underlying value will never be moved or relocated in virtual memory, essential for asynchronous DMA operations and self-referential `$async` frames:
```vetra
$class: "Pinned"[T] {
    $field: *mut T raw_ptr;

    $fn:"pin"(T value) -> Result[Pinned[T], MemError];
    $fn:"pin_in"[A: Allocator](T value, &mut A alloc) -> Result[Pinned[T], MemError];
    $fn:"as_ref"() -> &T;
    $fn:"as_mut"() -> &mut T;                 # allowed only for T: Unpin; otherwise an $unsafe projection
    $fn:"into_unpinned"() -> Option[T];            # Some only for T: Unpin
}
```
A `Pinned[T]` marks the `$vmem` slot non-relocatable (section 11.2), so a background `vmem_compact_*` pass never moves it; dropping runs `T::$drop` in place and then unpins.

---

# 5. HARDWARE DMA & PAGE-LOCKED MEMORY ($std::mem::dma)

To enable true kernel-bypass DMA transfers between system RAM and NVMe controllers or GPUs, virtual pages must be locked in physical memory. Locking and the IOMMU mapping are kernel operations: **`PageLockedBuffer.alloc` is ASYNC** (returns a `$handle`), the page-table commit inside it is the only SYNC-GATE.

```vetra
$enum: DmaDirection : u8 { ToDevice = 0, FromDevice = 1, Bidirectional = 2 }
$enum: DmaCoherence : u8 { Coherent = 0, Streaming = 1 }

$struct: PageLockDescriptor {
    u64 virtual_address;
    u64 physical_bus_address;
    u64 size_bytes;
    bool is_hugepage;
    u32 numa_node;
    bool iommu_mapped;
}

$struct: SgEntry { u64 bus_address; u32 length; }       # one physically contiguous run (scatter-gather element)

$class: "PageLockedBuffer" {
    $field: *mut u8 memory_ptr;
    $field: PageLockDescriptor descriptor;

    $fn:"alloc"(u64 size_bytes, bool use_2mb_hugepages) -> $handle[Result[PageLockedBuffer, MemError]];
    $fn:"alloc_on_node"(u64 size_bytes, u32 numa_node, bool use_1gb_hugepages <- false) -> $handle[Result[PageLockedBuffer, MemError]];
    $fn:"get_bus_address"() -> Result[u64, MemError];                  # Physical/IOVA address for PCIe DMA controllers
    $fn:"scatter_gather"() -> $list[SgEntry];                          # 1 entry for hugepage buffers
    $fn:"sync_for_device"(DmaDirection dir, u64 offset, u64 len) -> void;   # cache clean (clwb / dc cvac) before the device reads
    $fn:"sync_for_cpu"(DmaDirection dir, u64 offset, u64 len) -> void;      # cache invalidate (dc ivac) after the device wrote; no-op on coherent x86-64 DMA
    $fn:"as_slice_mut"() -> &mut [u8];
    $fn:"free"() -> void;                                              # also run by $drop; unpin is a deferred ASYNC request, the VA stays reserved until completion
}

$class: "HugePagePool" {
    $fn:"reserve"(u64 pages_2mb, u32 numa_node) -> $handle[Result[u64, MemError]];       # returns pages actually reserved
    $fn:"available"(u32 numa_node) -> u64;
    $fn:"release"(u64 pages_2mb) -> void;
}

$fn:"memlock_limit"() -> Result[u64, MemError];       # RLIMIT_MEMLOCK / working-set quota in bytes (u64::MAX = unlimited)
```

Behaviour:

- A hugepage-backed buffer is physically contiguous per 2 MiB (1 GiB) page, so `scatter_gather()` has `ceil(size / page)` entries; a 4 KiB-page buffer has up to `size/4096` entries and is *not* guaranteed contiguous; `get_bus_address` of such a buffer returns `ERR_MEM_DMA_BUS_ADDR_UNAVAILABLE` unless an IOMMU maps it contiguously (IOVA mode).
- **Cache coherence**: x86-64 PCIe DMA is cache-coherent (snoops the CPU caches), so `sync_*` are no-ops; AArch64 SoCs without ACE-lite coherence require the `dc cvac`/`dc ivac` maintenance (`Streaming`), and `Coherent` buffers are mapped Device-nGnRE/non-cacheable instead.
- **Platform**: Linux `mlock2(MLOCK_ONFAULT excluded)`, `MAP_HUGETLB|MAP_HUGE_2MB/1GB`, VFIO/IOMMUFD for IOVA, `/proc/self/pagemap` PFN needs `CAP_SYS_ADMIN`; Windows `VirtualLock` + `MEM_LARGE_PAGES` (requires `SeLockMemoryPrivilege`), `MmGetPhysicalAddress` in-kernel only; baremetal targets use the identity-mapped physical region directly.
- **Failure**: quota exceeded or hugepages unavailable -> `Err(ERR_MEM_DMA_PAGE_LOCK_FAILED)` with no leaked mapping; missing privilege for bus addresses -> `Err(ERR_MEM_DMA_BUS_ADDR_UNAVAILABLE)` (the buffer stays valid; use the IOVA path through `$std::driver`).

---

# 6. HARDWARE MEMORY BARRIERS & CACHE CONTROLS ($std::mem::barrier)

Provides direct access to CPU instruction pipeline synchronization and cache line management. These are ISA instructions (not scheduling events, not SYNC-GATEs); atomics with ordering live in [`std-sync-library.md`](std-sync-library.md) and [`std-concurrency-library.md`](std-concurrency-library.md).

```vetra
$enum: Locality : u8 { NonTemporal = 0, L3 = 1, L2 = 2, L1 = 3 }

$fn:"memory_fence_acquire"() -> void;
$fn:"memory_fence_release"() -> void;
$fn:"memory_fence_full"() -> void;
$fn:"compiler_fence"(MemoryOrder order) -> void;                       # no instruction; only forbids compiler reordering
$fn:"cache_line_flush"(*const void address) -> void;                   # clflush/clflushopt (invalidating write-back) / dc civac
$fn:"cache_line_writeback"(*const void address) -> void;               # clwb / dc cvac (keep line, make persistent-visible)
$fn:"cache_line_flush_range"(*const void address, u64 len) -> void;    # iterates per cache line, then one ordering fence
$fn:"cache_line_prefetch"(*const void address, Locality locality) -> void;
$fn:"cache_line_size"() -> u64;                                        # 64 (x86-64, most AArch64); 128 on Apple M-series
$fn:"spin_loop_hint"() -> void;                                        # pause / yield
$fn:"store_non_temporal"(*mut void dst, u64 value) -> void;            # movnti / stnp; followed by memory_fence_release to publish
```

Lowering (x86-64 per Intel SDM vol. 2/3; AArch64 per Arm ARM):

| API | x86-64 | AArch64 | Guarantee |
| :--- | :--- | :--- | :--- |
| `memory_fence_acquire` | compiler barrier only (loads are not reordered with older loads, TSO) | `dmb ishld` | later loads/stores not hoisted above earlier loads |
| `memory_fence_release` | compiler barrier only (stores are not reordered with older loads/stores, TSO) | `dmb ish` | earlier loads/stores not sunk below later stores |
| `memory_fence_full` | `mfence` (or `lock or dword [rsp], 0`, cheaper on most cores) | `dmb ish` | sequential-consistency fence incl. store->load |
| `cache_line_flush` | `clflushopt` (CPUID.7:EBX[23]) else `clflush` | `dc civac` | line invalidated everywhere in the coherence domain; weakly ordered, follow with a fence |
| `cache_line_writeback` | `clwb` (CPUID.7:EBX[24]) else `clflushopt` | `dc cvap` (ARMv8.2-DCPoP) else `dc cvac` | data reaches memory; line may stay cached |
| `cache_line_prefetch(L1/L2/L3/NT)` | `prefetcht0/t1/t2/prefetchnta` | `prfm pldl1keep/pldl2keep/pldl3keep/pldl1strm` | hint only; never faults |
| `store_non_temporal` | `movnti` (weakly ordered, write-combining) | `stnp` | needs `sfence`/`dmb ishst` to order against later stores |
| `spin_loop_hint` | `pause` | `yield` (or `isb` on Neoverse N2+ per Arm guidance) | power/SMT-friendly busy-wait |

Rules: a flush range of `len` bytes touches `ceil((addr % line + len) / line)` lines; all ranged variants end with exactly one release-class fence so the caller never needs a separate one. Fences between hardware threads are removed by the compiler on a `$baremetal` target whose build profile declares exactly one hardware thread; compiler fences and device-ordering fences (MMIO/DMA) are never removed.

---

# 7. ALLOCATION DIAGNOSTICS ($std::mem::diag)

```vetra
$struct: LeakRecord { u64 address; u64 size; u64 align; str alloc_site; u64 age_ms; }

$class: "LeakTracker" {
    $fn:"attach"(&mut dyn Allocator inner) -> LeakTracker;       # wraps an allocator; records (address, size, backtrace id) per live block
    $fn:"live_blocks"() -> $list[LeakRecord];
    $fn:"report"() -> str;                                      # grouped by alloc_site
    $fn:"assert_no_leaks"() -> Result[void, MemError];          # ERR_MEM_LEAK_DETECTED listing the first 16 blocks
}

$fn:"alloc_stats_all"() -> $list[(str, AllocStats)];            # every registered allocator, name -> stats (lock-free snapshot)
$fn:"fragmentation_index"(&AllocStats s) -> f64;
```

Leak tracking costs one 48-byte record + one hash-table op per allocation and is compiled in only under `$debug` or `--leak-check`. Address-sanitizer shadow poisoning of free blocks is delegated to [`$std::memops::safety`](std-memory-ops-and-casting-library.md) (`asan_poison_region`): every allocator in section 3 poisons freed storage when the sanitizer profile is active.

---

# 8. FORMAL STATE MACHINE: BUDDY ALLOCATOR SPLIT & COALESCE ($stmac)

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

# 9. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy (one authoritative block):

```vetra
$export: {
    $obj: {
        ArenaAllocator,
        GrowingArena,
        SlabAllocator,
        BuddyAllocator,
        PoolAllocator,
        StackAllocator,
        TlsfAllocator,
        FallbackAllocator,
        StatsAllocator,
        GuardedAllocator,
        Unique,
        Shared,
        Weak,
        Pinned,
        PageLockedBuffer,
        HugePagePool,
        LeakTracker,
        Allocator
    };
    $fn: {
        memory_fence_acquire,
        memory_fence_release,
        memory_fence_full,
        compiler_fence,
        cache_line_flush,
        cache_line_writeback,
        cache_line_flush_range,
        cache_line_prefetch,
        cache_line_size,
        spin_loop_hint,
        store_non_temporal,
        memlock_limit,
        alloc_stats_all,
        fragmentation_index
    };
    $struct: {
        AllocStats,
        TierPolicy,
        ArenaMarker,
        StackMarker,
        BuddyNode,
        PageLockDescriptor,
        SgEntry,
        LeakRecord,
        $state_buddy_ready,
        $state_buddy_splitting,
        $state_buddy_allocated,
        $state_buddy_coalescing,
        $state_buddy_oom_fault,
        $state_buddy_hugepage_pinned
    };
    $enum: {
        MemError,
        AllocatorKind,
        DmaDirection,
        DmaCoherence,
        Locality
    };
    $stmac: {
        buddy_allocator_fsm
    }
}
```

---

# 10. PRACTICAL INGESTION & USAGE EXAMPLES

## 10.1 High-Speed Frame Allocations with `ArenaAllocator`
```vetra
at $env:$path::$default <- "std.mem" get { "ArenaAllocator" }

$fn:"render_game_frame"() -> Result[void, MemError] {
    # 64MB monotonic memory arena for per-frame temporary physics objects
    $var: ArenaAllocator frame_arena <- ArenaAllocator.new(64 * 1024 * 1024)?;

    # Fast sub-nanosecond pointer bump allocations
    $var: *mut f32 vertex_scratch <- frame_arena.alloc[f32](10000)?;

    # Nested temporary region: rewound automatically when `scope` is dropped
    {
        $var: ArenaScope tmp <- frame_arena.scope();
        $var: *mut u32 indices <- frame_arena.alloc[u32](30000)?;
        # ... build index buffer ...
    }   # <- marker rewind, indices storage reclaimed in O(1)

    # Complete zero-cost instantaneous reclamation for next frame
    frame_arena.reset();
    $ret Ok(());
}
```

## 10.2 Kernel-Bypass Direct DMA Buffer Allocation
```vetra
at $env:$path::$default <- "std.mem" get { "PageLockedBuffer" }

$async $fn:"setup_nic_ring_buffer"() -> void {
    # Allocate 4MB page-locked memory backed by 2MB HugePages (ASYNC: kernel pin + IOMMU map)
    $var: Result[PageLockedBuffer, MemError] dma_buf_res <- await PageLockedBuffer.alloc(4 * 1024 * 1024, true);

    $match (dma_buf_res) {
        Ok(buf) => {
            $match (buf.get_bus_address()) {
                Ok(bus_addr) => $std::io::println("DMA Page Locked: Physical Bus Address = 0x{bus_addr:X}"),
                Err(e)       => $std::io::println("pinned but no bus address: {e}")
            }
        },
        Err(err) => $std::io::println("Failed to pin DMA pages: {err}")
    }
}
```

## 10.3 Per-core object pool for tasks (slab) with leak assertion in tests
```vetra
at $env:$path::$default <- "std.mem" get { "SlabAllocator", "LeakTracker" }

$struct: Task { u64 id; u32 state; $arr[u8, 40]: payload; }

$fn:"spawn_batch"(&mut SlabAllocator[Task] slab, u64 n) -> Result[$list[*mut Task], MemError] {
    $var: $list[*mut Task] out <- $list::with_capacity(n);
    for (i in 0..n) {
        out.push(slab.allocate_init(Task { id: i, state: 0u32, payload: [0u8; 40] })?);
    }
    $ret Ok(out);
}

$test: "slab_reuses_freed_slots_lifo_per_core" {
    $var: SlabAllocator[Task] slab <- SlabAllocator[Task].new(1u64).unwrap();
    $var: *mut Task a <- slab.allocate().unwrap();
    slab.deallocate(a);
    $var: *mut Task b <- slab.allocate().unwrap();
    assert_eq(a, b);                       # magazine returns the most recently freed object
    assert_eq(slab.live_objects(), 1u64);
}
```

## 10.4 Buddy allocator: split, coalesce, fragmentation
```vetra
$test: "buddy_coalesces_back_to_one_block" {
    $var: BuddyAllocator b <- BuddyAllocator.new(64u64, 4096u64).unwrap();
    $var: *mut u8 p1 <- b.allocate(64u64).unwrap();
    $var: *mut u8 p2 <- b.allocate(64u64).unwrap();
    $var: *mut u8 p3 <- b.allocate(1000u64).unwrap();      # rounds to 1024
    assert_eq(b.block_size_of(p3), 1024u64);
    b.deallocate(p1); b.deallocate(p2); b.deallocate(p3);
    assert_eq(b.largest_free_block(), 4096u64);            # everything merged
    assert_eq(b.fragmentation_index(), 0.0);
}

$test: "buddy_invalid_bounds" {
    assert_eq(BuddyAllocator.new(48u64, 4096u64).unwrap_err(), MemError::ERR_MEM_INVALID_BUDDY_BOUNDS);
    assert_eq(BuddyAllocator.new(64u64, 100u64).unwrap_err(), MemError::ERR_MEM_INVALID_BUDDY_BOUNDS);
}
```

---

# 11. EXTENDED API REFERENCE: ALLOCATOR MATRIX, ERRORS, SAFETY & PARITY (`$std::mem`)

## 11.1 Allocator Complexity & Alignment Matrix

| Allocator | Alloc Time | Free Time | Fragmentation | Thread-Safety | `$vmem` Backing | Per-alloc overhead |
| :--- | :-: | :-: | :--- | :--- | :--- | :-: |
| `ArenaAllocator` | O(1) bump | O(1) bulk `reset()` / `rewind` | 0% external | `Send` (single-writer); `new_shared` lock-free CAS (3.1.1) | `$tier2_dram` (or `$tier5_storage` via `on_storage`) | 0 B |
| `GrowingArena` | O(1) amortised | O(chunks) `reset` | 0% external, tail waste per chunk | `Send` | upstream allocator | 0 B (+16 B chunk header) |
| `SlabAllocator[T]` | O(1) magazine / freelist | O(1) magazine / freelist | 0% internal (stride padding only) | `Sync` (per-core magazines + depot lock-free) | `$tier0_cache` (small hot slabs, alias `$tier1_sram`) / `$tier2_dram` | 0 B |
| `BuddyAllocator` | O(log(max/min)) | O(log(max/min)) coalesce | Internal power-of-2 rounding (<= 50%) | `Send` (external lock for MT) | `$tier2_dram` | 0 B (order bitmap side table) |
| `PoolAllocator` | O(1) | O(1) | Fixed chunk size | `Send` (`Sync` with `PoolAllocator::new_shared` CAS free list) | `$tier2_dram` | 0 B |
| `StackAllocator` | O(1) | O(1) `pop_to_marker` | 0% (strict LIFO) | `Send` | `$tier0_cache` / `$tier2_dram` | 0 B |
| `TlsfAllocator` | O(1) worst case | O(1) worst case | typically < 15% | `Send` (external lock for MT) | adopted region | 16 B |

## 11.2 Edge Cases & Ownership Contracts

- **Zero-sized & zero-count allocations**: `ArenaAllocator.alloc[T](0)` returns a valid, `align_of[T]()`-aligned non-null sentinel pointer without advancing `current_offset`.
- **Alignment rounding**: all allocators honor `align_of[T]()` (or explicit `align` in `StackAllocator.push_alloc`, which must be a power of two, else `ERR_MEM_INVALID_ALIGNMENT`).
- **`BuddyAllocator` power-of-two invariant**: `min_size >= 64` and `max_size >= min_size` MUST both be powers of two (`ERR_MEM_INVALID_BUDDY_BOUNDS` otherwise).
- **`Shared[T]` reference cycles**: `Shared[T]` uses atomic strong/weak refcounts (`Arc` semantics); cyclic `Shared` graphs leak unless broken with `Weak[T]` (use `Shared::new_cyclic` to build self-referential nodes).
- **`Pinned[T]` & `__stackpointer__`**: `Pinned[T]` marks the underlying `$vmem` slot non-relocatable in `__addr_trans_table__` so background compaction never moves the physical address during active DMA (engine-side; user code never names the dunder).
- **`PageLockedBuffer` privileges**: if `mlock` / `VirtualLock` exceeds `RLIMIT_MEMLOCK` or 2 MiB HugePages are unavailable, `alloc` completes with `Err(ERR_MEM_DMA_PAGE_LOCK_FAILED)` without leaking virtual mappings.
- **Double free / foreign pointer**: `deallocate` of a pointer outside the allocator range or not on a block boundary is `ERR_MEM_DOUBLE_FREE_OR_FOREIGN_PTR` in `debug` (returned from the checked `deallocate_checked` variant, `$panic` from the unchecked one); in `release` the behaviour is unspecified but memory-safe for Arena/Pool/Stack/Slab (the bitmap/free-list is validated by a single compare).
- **Use after reset**: `ArenaMarker`/`StackMarker` carry a generation; a marker from before `reset()` is rejected with `ERR_MEM_INVALID_STACK_MARKER`; raw pointers into a reset arena are the caller's responsibility (borrow-checked when obtained through `alloc_slice`).
- **Allocation inside `$drop` or ISR**: allocators other than `StackAllocator`/`PoolAllocator` raise `E8210` in hard-ISR context; during `$drop` all allocators are legal but must not allocate from the allocator being destroyed.
- **Out-of-memory policy**: allocators never `$panic` on OOM; they return `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY`. The `$vmem` elastic spill (to `$tier4_zram`/`$tier5_storage`) is a policy of the *default* allocator, not of the fixed-capacity allocators here.

## 11.3 Platform notes

- **x86-64**: `clflushopt`/`clwb` availability via CPUID leaf 7; non-temporal stores bypass the cache hierarchy (write-combining buffers of 64 B); hugepage alignment 2 MiB/1 GiB. **ARM64**: DC ops require EL0 access (`SCTLR_EL1.UCI`) - Vetra enables it for user mode on Linux >= 4.x through the `dc cvac` fallback `cacheflush` syscall when denied; `dmb ish` for the inner-shareable domain. **GPU**: `$tier1_vram` allocators are arena-per-stream (see [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) vmem section). **TPU/NPU**: not provided (device-managed memory).
- `GuardedAllocator` needs an MMU (guard pages); on MMU-less `$baremetal` targets it degrades to canaries only.

## 11.4 Error enum `MemError` (`E13960..E13979`)

> **Registry note (was R2-C2-01)**: band `E13960..E13979` (`MemError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E13960..E13979")
$enum: MemError : u16 {
    ERR_MEM_INVALID_BUDDY_BOUNDS = 13960,
    ERR_MEM_INVALID_ALIGNMENT = 13961,
    ERR_MEM_ALLOCATOR_OUT_OF_MEMORY = 13962,
    ERR_MEM_DMA_PAGE_LOCK_FAILED = 13963,
    ERR_MEM_INVALID_STACK_MARKER = 13964,
    ERR_MEM_DOUBLE_FREE_OR_FOREIGN_PTR = 13965,
    ERR_MEM_SHARED_REFCOUNT_OVERFLOW = 13966,
    ERR_MEM_DMA_BUS_ADDR_UNAVAILABLE = 13967,
    ERR_MEM_HEAP_CORRUPTION = 13968,
    ERR_MEM_LEAK_DETECTED = 13969,
    ERR_MEM_TIER_UNAVAILABLE = 13970,
    ERR_MEM_POOL_INTEGRITY = 13971
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_MEM_001` | `ERR_MEM_INVALID_BUDDY_BOUNDS` | `min_size` / `max_size` not power of two, `min_size < 64`, or `min_size > max_size` |
| `ERR_MEM_002` | `ERR_MEM_INVALID_ALIGNMENT` | `align` is 0 or not a power of two |
| `ERR_MEM_003` | `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY` | Arena, slab, buddy, pool, stack or TLSF capacity exhausted; size arithmetic overflow |
| `ERR_MEM_004` | `ERR_MEM_DMA_PAGE_LOCK_FAILED` | `mlock` / `VirtualLock` / HugePage reservation denied (`ENOMEM` / `EPERM`) |
| `ERR_MEM_005` | `ERR_MEM_INVALID_STACK_MARKER` | `StackAllocator.pop_to_marker` / `ArenaAllocator.rewind` passed marker `> current_offset` or stale generation |
| `ERR_MEM_006` | `ERR_MEM_DOUBLE_FREE_OR_FOREIGN_PTR` | `deallocate` / `free_chunk` given pointer outside allocator range or already free (debug profile) |
| `ERR_MEM_007` | `ERR_MEM_SHARED_REFCOUNT_OVERFLOW` | `Shared[T]` clone exceeded `u64::MAX / 2` references |
| `ERR_MEM_008` | `ERR_MEM_DMA_BUS_ADDR_UNAVAILABLE` | Unprivileged process lacks `/proc/self/pagemap` or IOMMU bus address mapping |
| (new) | `ERR_MEM_HEAP_CORRUPTION` | `GuardedAllocator.verify_all` / `TlsfAllocator.check_integrity` found a damaged canary or boundary tag |
| (new) | `ERR_MEM_LEAK_DETECTED` | `LeakTracker.assert_no_leaks` found live blocks |
| (new) | `ERR_MEM_TIER_UNAVAILABLE` | requested `TierPolicy.tier` absent on this host (no CXL, no GPU) |
| (new) | `ERR_MEM_POOL_INTEGRITY` | free-list loop / misaligned chunk detected in `PoolAllocator`/`SlabAllocator` |

Slots `E13972..E13979` are reserved. The ordinals are names only (error document section 8.9).

## 11.5 Thread-Safety & Parity

- **Smart pointers**: `Unique[T]` is `Send` if `T: Send` and `Sync` if `T: Sync`. `Shared[T]` and `Weak[T]` are `Send + Sync` when `T: Send + Sync` (atomic `fetch_add`/`fetch_sub` with `Release`/`Acquire` fence on drop).
- **Barriers & cache ops**: lowering table in section 6.

| Feature | C | C++ | Python | Rust | Java | Vetra (`$std::mem`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Arena / Pool | - | `std::pmr::monotonic_buffer_resource` | - | `bumpalo` | `Arena` (FFM) | `ArenaAllocator`, `GrowingArena`, `PoolAllocator` |
| Slab / object cache | `kmem_cache` (Linux kernel) | `pmr::unsynchronized_pool_resource` | - | `slab` crate | - | `SlabAllocator[T]` |
| Real-time allocator | TLSF (`tlsf.c`) | - | - | `rlsf` | - | `TlsfAllocator` |
| Allocator interface | `malloc`/`free` | `std::allocator_traits` | - | `core::alloc::Allocator` | `MemorySegment.Allocator` | `$trait Allocator` |
| Exclusive pointer | `malloc` / `free` | `std::unique_ptr` | - | `Box<T>` | - | `Unique[T]` |
| Atomic ref-count | - | `std::shared_ptr` / `weak_ptr` | refcount + GC | `Arc<T>` / `Weak<T>` | GC | `Shared[T]`, `Weak[T]` |
| Pinned / DMA memory | `mlock`, `dma_alloc_coherent` | - | `mmap.mlock` | `Pin<Box<T>>` | `MemorySegment` | `Pinned[T]`, `PageLockedBuffer` |
| Fences / cache ops | `atomic_thread_fence`, `__builtin_prefetch`, `_mm_clflushopt` | `std::atomic_thread_fence`, `<immintrin.h>` | - | `core::sync::atomic::fence`, `core::arch` | `VarHandle.fullFence` | `memory_fence_*`, `cache_line_*` |
| Leak detection | `valgrind`, `LeakSanitizer` | same | `tracemalloc` | `dhat`, miri | JFR | `LeakTracker` |

**Migration (equivalent -> Vetra):** `std::pmr::monotonic_buffer_resource r{buf, n}` -> `ArenaAllocator::new(n)`; `bumpalo::Bump::new()` -> `GrowingArena::new(chunk, upstream)`; `Arc::new(x)` -> `Shared::new(x)?`; `Rc::new(x)` -> `Shared::new(x)` (non-atomic counts chosen by escape analysis); `Box::new(x)` -> `Unique::new(x)?`; `Box::leak(b)` -> `Unique::leak(b)`; `mlock(p, n)` -> `PageLockedBuffer::alloc(n, false)`; `_mm_prefetch(p, _MM_HINT_T0)` -> `cache_line_prefetch(p, Locality::L1)`; `std::atomic_thread_fence(memory_order_seq_cst)` -> `memory_fence_full()`.

**Not provided (N-A):** `malloc_usable_size`-style size queries on general pointers (the `Layout` is always supplied; `block_size_of` exists only on the buddy allocator); `alloca` (use `StackAllocator::scope` or a fixed `$arr`); JVM GC and `WeakReference` queues (deterministic `$drop` + `Weak[T]`); Python `ctypes` buffers (see FFI in the modules docs); `Cow[T]` is part of the strings/collections libraries.

## 11.6 Test & Benchmark Guidance

- **Leak & cycle tests**: allocate 10^5 `Unique[T]` and `Shared[T]` objects across threads; verify `strong_count() == 1` after worker join and `Weak.upgrade().is_none()` after last `Shared` drop.
- **Allocator benchmark**: measure `ArenaAllocator.alloc` (< 2 ns) and `SlabAllocator.allocate`/`deallocate` (< 5 ns) vs general-purpose heap; `TlsfAllocator` worst-case latency (p100 over 10^7 mixed ops) must stay < 1 us on the reference core.
- **Differential/property test**: random alloc/free sequence against a model (`$dict` of live blocks): no overlap of live ranges, every pointer aligned, `bytes_in_use` equals the sum of live sizes, `Buddy` ends fully coalesced when empty.
- **Fuzz**: `vetra fuzz` target feeding `(op, size, align)` triples to `GuardedAllocator(TlsfAllocator)`; `verify_all()` must hold after every step.

```vetra
$test: "shared_weak_cycle_breaks" {
    $var: Shared[u64] s <- Shared[u64].new(7u64).unwrap();
    $var: Weak[u64] w <- s.downgrade();
    assert_eq(s.strong_count(), 1u64);
    assert_eq(w.upgrade().is_some(), true);
    drop(s);
    assert_eq(w.upgrade().is_none(), true);
}

$bench: "arena_alloc_u64"(iterations: 1000, warmup: 10) {
    $var: ArenaAllocator a <- ArenaAllocator.new(1048576u64).unwrap();
    for (i in 0..100000) { black_box(a.alloc[u64](1u64).unwrap()); }
    a.reset();
}

$bench: "slab_alloc_free_task"(iterations: 500, warmup: 5) {
    $var: SlabAllocator[u64] s <- SlabAllocator[u64].new(1u64).unwrap();
    for (i in 0..100000) { $var: *mut u64 p <- s.allocate().unwrap(); s.deallocate(p); }
}
```

## 11.7 Reference Behaviour of the C Library Heap (glibc malloc, verified)

Purpose: `$std::clib` and `$std::mem::sys` bridges (`malloc`/`aligned_alloc`/`realloc` over the host libc) must not assume more than the table below. Method: small C programs run on this host (glibc 2.43, x86-64 Linux, `gcc 15.2`), observed with `malloc_usable_size`, `errno` and `strace -e trace=brk,mmap,munmap`. Values are glibc-specific; other libcs (musl, Darwin, BSD, Windows UCRT) differ and are **not** claimed by this section.

| Fact | Observed |
| :--- | :--- |
| Minimum chunk / usable size | `malloc(0)`, `malloc(1)`, `malloc(24)` all give `malloc_usable_size == 24`; `malloc(25)` and `malloc(32)` give 40; `malloc(100)` gives 104 (usable = 8 + 16k, header 8 B, 16 B granule) |
| Returned alignment | 16 B for every size tested; `alignof(max_align_t) == 16`, `sizeof(max_align_t) == 32` |
| `malloc(SIZE_MAX)` and `calloc(2^62, 8)` | `NULL`, `errno == ENOMEM` (`calloc` detects the multiplication overflow) |
| `aligned_alloc(64, 100)` | succeeds (glibc does not enforce the C11 "size is a multiple of alignment" rule; do not rely on it elsewhere) |
| `aligned_alloc(3, 12)`, `posix_memalign(.., 3, ..)` | `NULL` with `EINVAL`, and `22` returned, respectively: alignment must be a power of two (and, for `posix_memalign`, a multiple of `sizeof(void*)`) |
| `aligned_alloc(4096, 8192)`, `posix_memalign(.., 64, 10)` | returned address is a multiple of the alignment |
| `realloc` shrink 100 to 50 and regrow to 100 | same pointer both times (in place) |
| `realloc` 100 to 200000 | pointer moved (data preserved by copy) |
| `realloc(NULL, n)` | behaves as `malloc(n)` |
| `realloc(p, 0)` | frees `p` and returns `NULL` (glibc; C23 made this undefined, so portable code must never call it) |
| `free(NULL)` | no-op |

**mmap threshold** (strace on a fresh process per size). The 128 KiB default applies to the *chunk* size (request + 8 B header, rounded to 16 B), not the request: `malloc(131000)` is served by `brk` (usable 131000), `malloc(131071)`, `malloc(131072)`, `malloc(131073)` each issue an anonymous `mmap(NULL, 135168, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS)` (usable 135144 = 135168 - 24) and `free` issues the matching `munmap(.., 135168)`. The threshold is **dynamic**: in one process, `malloc(200000)` (mmap, 200704 B) followed by `free` followed by `malloc(200000)` is served from the `brk` heap the second time (the freed mmapped chunk raised the threshold). `mallopt(M_MMAP_THRESHOLD, n)` or `MALLOC_MMAP_THRESHOLD_` pins it. A kernel-visible consequence: first-touch page faults of mmapped chunks return zeroed pages, but `malloc` memory is **not** guaranteed zero (only `calloc` is; `calloc` may skip the memset for fresh mmapped chunks; this last point is documented glibc behaviour, not measured here).

Linux x86-64 syscall numbers behind these paths (from `<asm/unistd_64.h>`): `brk` 12, `mmap` 9, `munmap` 11, `mremap` 25. AArch64 and RISC-V use the generic table (`<asm-generic/unistd.h>`): `brk` 214, `munmap` 215, `mremap` 216, `mmap` 222, `mprotect` 226, `madvise` 233.

Contract consequences for Vetra bridges: always check for `NULL`; never read `malloc_usable_size` slack as owned (Section 11 "Not provided (N-A)" stands: the `Layout` is always supplied); treat `aligned_alloc` as requiring `size % alignment == 0` and a power-of-two alignment; never pass size 0 to `realloc`.

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.


---

# 12. Compressed Stores Above the Allocators (add-only, 2026-11-20)

`$std::mem` allocators stay uncompressed and unaware of codecs. Compression of `$vmem` memory is a backend of the VVM (`platform/vvm/compression`, [`../../platform/vvm/16-compression-engine-scope-and-layering.md`](../../platform/vvm/16-compression-engine-scope-and-layering.md)); this library only **registers** a store with it: the `CompressedStoreHook` record (`kind`, lane width, `secret`) and `MemCompress_check` / `MemCompress_register`, where a `secret` allocation is refused with `ERR_VMEM_POLICY_VIOLATION` (`E8345`) and the registration answers success once a backend is present. The hook `kind` values map to codec ids by a table in the engine registry ([`../../platform/vvm/23-compression-prototype-port-and-module-parts.md`](../../platform/vvm/23-compression-prototype-port-and-module-parts.md) Section 3). Pinned (`PinGuard`) and page-locked regions are promoted to uncompressed form before the pin completes ([`../../platform/vvm/21-compression-vmem-integration.md`](../../platform/vvm/21-compression-vmem-integration.md) Section 4). No new error codes are added here.
