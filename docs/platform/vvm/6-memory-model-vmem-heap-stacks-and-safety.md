# VVM MEMORY MODEL: `$vmem` TIERS, HEAP, REGIONS, ARENAS, STACKS, FRAMES & THE MEMORY-SAFETY ENGINE

- **NOTE**: This file states the memory model of the VVM exactly as the documents define it and as the implemented machine realises it. Normative sources: [`../engines/memory-safety.md`](../../engines/memory-safety.md) (`$vmem`, ownership, `$gc`, relocation, ECC, checkpoint), [`../engines/execution-engine.md`](../../engines/execution-engine.md) Sections 2, 5, [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Sections 17, 19.3, 25.3 and `docs/.vetra/platform/vvm/interpreter/spec/instruction_set.md` (implemented machine).
- **NOTE (policy in one sentence)**: Vetra is ownership-first and arena-oriented: values are reclaimed deterministically by compile-time ownership (more than 90 percent of frees); a precise generational collector exists **only** for designated `$shared` cyclic graphs; there is no conservative scanning and no global heap collector. The implemented machine has one bump arena and frees nothing. Details and the cross-document conflict note in Section 7.
- **NOTE (status marks)**: **IMPLEMENTED** (integer-profile machine: one arena, bounds-checked access, register stack) / **DESIGN** (`$vmem` tiers, relocation, collector, ECC, checkpoint) / **PLATFORM**.
- **NOTE (error codes)**: all codes quoted are registry entries of `VmemFaultCode` (`E8301..E8317`) and `VmemEngineError` (`E8340..E8355`).

## Table of Contents

1. [Memory Model Overview](#1-memory-model-overview)
2. [The Implemented Guest Arena](#2-the-implemented-guest-arena)
3. [The `$vmem` Model (Design)](#3-the-vmem-model-design)
4. [Addressing, Pointers and Provenance](#4-addressing-pointers-and-provenance)
5. [Heap, Regions and Arenas](#5-heap-regions-and-arenas)
6. [Ownership, Borrowing and Lifetimes](#6-ownership-borrowing-and-lifetimes)
7. [Reclamation: Ownership First, Collector for `$shared`](#7-reclamation-ownership-first-collector-for-shared)
8. [Stacks and Frames](#8-stacks-and-frames)
9. [Relocation, Compaction and Address Translation](#9-relocation-compaction-and-address-translation)
10. [The Memory-Safety Engine](#10-the-memory-safety-engine)
11. [Placement, Tier Policy and Migration](#11-placement-tier-policy-and-migration)
12. [Tenancy, Sealing, Deduplication and the Host Singleton](#12-tenancy-sealing-deduplication-and-the-host-singleton)
13. [ECC, Checkpoint and Resume](#13-ecc-checkpoint-and-resume)
14. [Memory Model and Concurrency](#14-memory-model-and-concurrency)
15. [Allocation API (Engine-Level View)](#15-allocation-api-engine-level-view)
16. [Errors and Fault Translation](#16-errors-and-fault-translation)
17. [Worked Examples](#17-worked-examples)
18. [Cross-Links](#18-cross-links)

---

# 1. Memory Model Overview

| Layer | What it is | Status |
| :--- | :--- | :-: |
| Guest address space | the addresses a program can name: arena offset plus `0x1000`, bounds-checked on every access | IMPLEMENTED |
| `$vmem` | the host-wide unified virtual memory: six tiers, logical coordinates, relocation, one controller per host | DESIGN |
| Ownership | `$own`, `$move`, `$ref`, `$mut_ref`, lifetimes; compile-time reclamation | DESIGN (checker); verifier re-checks `$move` (IMPLEMENTED) |
| Collector | precise generational `$gc` for `$shared` arenas, `$dfrag` compaction | DESIGN |
| Safety engine | guard pages, protection keys, fault translation, sanitizers, borrow checking | DESIGN |

The VVM guarantees two properties regardless of tier: (1) **no guest access escapes its arena or its tenant** (a violation traps), and (2) **no pointer ever carries a raw physical address** (`ForbiddenPhysicalAddressError` `E8307`).

---

# 2. The Implemented Guest Arena

## 2.1 Layout

One arena per VM instance, zero-filled, never executable. Default 128 MiB (`--arena-mb`).

| Offsets | Content | Access |
| :--- | :--- | :--- |
| `[0, rodata)` | the `DATA` image (strings, tables, binary constants) | read-only; stores trap `oob` |
| after rodata | globals, each 16-byte aligned | read/write |
| after globals | heap: bump allocator behind the `mmap` native | read/write |
| top | register stack (default 32 MiB, `--stack-mb`) | read/write |

Outside the arena: the control stack (64-byte frame records) and the machine's own state.

## 2.2 Addressing and checks

`guest address = arena offset + 0x1000`. Valid addresses are `[0x1000, 0x1000 + len)`. Every load and store of `n` bytes checks `offset <= len - n` with one unsigned compare, which also rejects addresses below `0x1000` (the null page). A failure traps `oob` (message `memory`); at the native boundary a bad pointer or range traps `native`.

## 2.3 The heap

`mmap(len)` is a guest bump allocation: it returns a page-aligned block of the arena; `len <= 0` returns `-22`; exhaustion returns `-12`. There is no free in this profile: the arena is released when the instance ends. The allocation hook is where `max_memory_mb` accounting attaches in sessions (DESIGN).

## 2.4 Determinism consequence

Guest pointer values are arena-relative and identical across runs and machines. A natively compiled program prints host addresses; the VM prints guest addresses, so pointer values are excluded from differential comparison.

## 2.5 What the integer profile does not have

References, `REF` kinds, object headers, a collector, `ALLOC`/`DEALLOC`, `$vmem` opcodes: all belong to P1 and P2.

---

# 3. The `$vmem` Model (Design)

`$vmem` is a single, Vetra-owned unified virtual memory space spanning the whole heterogeneous fabric. On any host exactly one `$vetra_host_ctrl` singleton governs one `$vmem` array shared by all `.vtra` tasks; tasks attach as isolated tenants.

## 3.1 The six tiers

Figures are design-point numbers; real values are read from the tier inventory at start-up and clamped, never silently grown.

| Tier | Name | Hardware class | Latency | Typical capacity | Visible to |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 0 | `$tier0_cache` | CPU L1/L2/L3, GPU shared memory, accelerator SRAM scratchpad | `< 1 ns` to `10 ns` (LLC `10-40 ns`) | KBs to MBs per core (LLC up to `384 MB`) | the owning compute unit |
| 1 | `$tier1_vram` | GPU HBM, GDDR, accelerator-local DRAM | `300-600 ns` on the GPU, `1-2 us` from the CPU | `16-192 GB` | GPU natively; others by cross-fetch |
| 2 | `$tier2_dram` | host DDR/LPDDR (NUMA aware) | `80-120 ns` local, `150-250 ns` remote | `16 GB` to `4 TB` | CPU natively |
| 3 | `$tier3_cxl` | CXL expanders, pooled and fabric-attached memory | `170-400 ns` (CXL.mem), `2-5 us` (RDMA pool) | `256 GB` to PBs | CPU and GPU through the fabric |
| 4 | `$tier4_zram` | compressed RAM pool (LZ4, Zstd, LZO) | `2-10 us` (decompress) | `2-4x` the DRAM replaced | CPU; others via staging |
| 5 | `$tier5_storage` | NVMe, ZNS, persistent memory (kernel bypass) | `10-100 us` (NVMe) | TBs to PBs | storage DMA; others by staging |

Tier order is a *distance* order. Migrations are priced as `latency + bytes / bandwidth` of the slower end; a migration never skips more than two tiers in one hop except storage to DRAM or VRAM (direct-storage path).

## 3.2 What may live where

| Value class | Allowed tiers |
| :--- | :--- |
| hot scalars, `$micro_frame`, `$latch`/`$rob` | tier 0 pinned, spill to 1 and 2 |
| `$param` / `$preg` weights and activations | tier 1 home, spill 2, 3; cold 4; checkpoint 5 |
| general heap (`$own`, `$list`, `$dict`) | tier 2 default home; spill 3; cold 4 |
| page-locked DMA staging | tiers 1, 2, 3 pinned; never tier 4 |
| secret material | secure region only; never tier 2 swap, never compressed, never deduplicated, never tier 5 paging |
| host controller metadata, translation tables | Ring-0 sealed pages in tier 2; write-ahead log in tier 5 |
| persistent and checkpoint data | tier 5 (`$boot_hot_ckpt_zone`) |

Secret-tagged allocations are excluded from tier 4 (compression side channels), from deduplication and from storage paging, and are zeroized in constant time on drop; a violation raises `ERR_VMEM_POLICY_VIOLATION` (`E8345`).

## 3.3 The declarative controller

```vetra
$vmem: ($name <- "global_unified_vmem"){
    $address_format: 256;
    $active_width: 64;
    $address_mode: compact_64;

    $tiers: {
        $tier0_cache:   (type: "cache",      coherence: MESI);
        $tier1_vram:    (type: "gpu_vram",   capacity: "32 GB", bandwidth: "2.4 TB/s");
        $tier2_dram:    (type: "host_dram",  capacity: "64 GB", bandwidth: "100 GB/s");
        $tier3_cxl:     (type: "cxl_fabric", capacity: "256 GB");
        $tier4_zram:    (type: "comp_swap",  capacity: "128 GB", algorithm: lz4);
        $tier5_storage: (type: "nvme_pci",   capacity: "4 TB",   direct_io: true);
    };
    $policy: strict_safety;
}
```

| Key | Default | Valid values |
| :--- | :--- | :--- |
| `$address_format` | `256` | must be `256` |
| `$active_width` | `64` | `64`, `128`, `256`; must match `$address_mode` |
| `$address_mode` | `compact_64` | `compact_64`, `medium_128`, `extended_256` (width mixing across a library boundary: `ERR_VMEM_POLICY_INVALID`, `E8344`) |
| `$policy` | `strict_safety` | `strict_safety` (guard pages, zero-leak tracking, synchronous tag checks), `performance`, `realtime` (pre-populate, no lazy faults, no background dedup on the hot lane) |
| tier `capacity` | probed | advisory upper bound; `0` disables the tier |
| tier `algorithm` (tier 4) | `lz4` | `lz4`, `zstd`, `lzo` |
| tier `direct_io` (tier 5) | `true` | must be `true` for kernel-bypass paths |

Applying a policy to a running controller is a gate (table commit) and is legal only at the package root.

---

# 4. Addressing, Pointers and Provenance

## 4.1 Universal address

`$vmem` standardizes on a 256-bit universal address with a 64-bit default active footprint:

```text
Bits [255:192]  Cluster and tenant fabric id
Bits [191:128]  Hardware node and tier tag
Bits [127:64]   Arena id and page-directory high
Bits [63:0]     Local offset
```

| Mode | Pointer size | Use |
| :--- | :--- | :--- |
| `compact_64` | 8 bytes (default) | upper 192 bits inherited from the context's `$fabric_id`, `$node_id`, `$arena_id` |
| `medium_128` | 16 bytes | rack-scale, CXL |
| `extended_256` | 32 bytes | exascale fabric, cross-datacenter RDMA |

The implemented machine uses a plain 64-bit guest address (`compact_64` semantics with a single arena).

## 4.2 Strict `$vmem`-only pointers

Every pointer, `$ref`, `$tny-ptr`, raw `*const T`/`*mut T`, FFI handle and container cursor holds a *logical* `$vmem` coordinate. Logical handles reach physical tiers only through the Ring-0, key-protected `__vetragot__` (Vetra global offset table), which is forbidden to user code (`E8306`) and rotated periodically under a CSPRNG (`got_epoch++`); a leaked pre-rotation offset raises `GotEpochExpiredError` (`E8308`).

## 4.3 Provenance

Pointer arithmetic stays inside the provenance range of the allocation; a dereference of a pointer that left it is `ERR_VMEM_POISONED_POINTER` (`E8352`). Hardware tagging (memory-tag colours) maps to `ERR_VMEM_TAG_MISMATCH` (`E8351`).

## 4.4 Tiny pointers

`$tny-ptr` stores a 16-bit (or smaller) offset against an anchored base arena for constrained frames; dereference computes `base + offset` with a bounds check.

---

# 5. Heap, Regions and Arenas

| Concept | Meaning |
| :--- | :--- |
| arena | contiguous region with one lifetime; bump-allocated; freed as a whole. The implemented machine's guest arena is the instance-wide arena |
| slab | same-size-class objects back to back; used for stacks and `$micro_frame` frames |
| region (`$vmem` arena) | an arena placed in a tier with a policy; large objects (above 1 MB) take dedicated page runs in the old arena |
| heap | the default tier-2 home of owned allocations (`$own`, `$list`, `$dict`) |
| `$shared` arena | designated dynamic arena scanned by the collector |
| nursery and old arena | the two generations of a `$shared` arena |

Alignment and size classes are validated by the allocator: alignment not a power of two, below `align_of[T]` or above 1 GB is `ERR_VMEM_INVALID_ALIGNMENT` (`E8340`); `count * size_of[T]` overflow is `ERR_VMEM_SIZE_OVERFLOW` (`E8341`).

---

# 6. Ownership, Borrowing and Lifetimes

| Rule | Statement |
| :--- | :--- |
| Single owner | every live allocation has exactly one owner: a variable, a field or a channel slot |
| Move | `$move` transfers ownership; the source is statically dead (`E0382`); the verifier re-checks this for untrusted bytecode (`ownmove`) |
| Borrows | aliasing XOR mutability: many `$ref` or one `$mut_ref`; two-phase and split borrows supported |
| Lifetimes | non-lexical; elision rules; `'static` |
| Shared ownership | `Shared[T]` (atomic refcount) with `Weak[T]`; `$arc` alias for cross-routine sharing; non-atomic sharing is not provided |
| Interior mutability | `Cell`, `RefCell`, `OnceCell`, `LazyCell`, `$atomic[T]` |
| Escape hatches | `$unsafe` raw pointers, `$transmute`, `NonNull`, `MaybeUninit`, `ManuallyDrop`, FFI handles; each `$unsafe` block carries a `$safety:` string and is an audit point |
| Drop order | locals in reverse declaration order, fields in declaration order, temporaries at statement end; `$drop` may not panic across a `$vmem` free |

The borrow checker is a *compile-time* engine (VDK); the VVM sees its result as the absence of use-after-free and as the `ownmove` check.

---

# 7. Reclamation: Ownership First, Collector for `$shared`

## 7.1 What the documents state

| Statement | Source |
| :--- | :--- |
| compile-time ownership reclaims more than 90 percent of allocations at scope end with zero collector overhead | `memory-safety.md` Section 7.1 |
| a precise generational collector scans only designated `$shared` arenas using exact stack-map roots | same |
| no conservative scanning exists; an ambiguous word is a compiler bug | Section 7.3 |
| stop-the-world is zero for ownership frees and for `$dfrag` relocation; only the per-routine root hand-off and the final epoch flip are synchronous | Section 7.3 |
| `$drop` runs deterministically for owned values; `$shared` objects with `$drop` get resurrection-free finalization on a dedicated lane | Section 7.3 |
| `vm` has no GIL | engine documents |

Conclusion: **the policy is ownership/arena first with an opt-in precise collector**, not "no GC anywhere". The owner-level shorthand "manual/arena based" describes the default and the implemented machine; the collector is real in the documents and is therefore specified here.

## 7.2 Collector parameters (design)

| Parameter | Default | Range |
| :--- | :--- | :--- |
| `$gc_young_bytes` | `min(64 MB, 1/16 of $tier2_dram heap)` | `1 MB`-`4 GB` |
| `$gc_tenure_age` | `2` survivals | `1`-`15` |
| `$gc_old_policy` | `concurrent_mark_compact` | `mark_sweep`, `concurrent_mark_compact`, `region_evacuate` |
| `$gc_pause_target_us` | `200` | `50`-`10,000` |
| `$gc_card_bytes` | `512` | `128`-`4096` |
| `$gc_threads` | `max(1, cores/8)` | `1`-`64` |
| `$gc_trigger_occupancy` | `0.70` | `0.30`-`0.95` |

The declarative `$gc: (...)` block and the `GcStats` field names are **PENDING CONVENTION (R2-B1-04)** in `memory-safety.md`; the language defines only the statement forms `gc` and `dfrag` and the handle types `$handle[GcStats]`, `$handle[DfragStats]`.

## 7.3 Mechanics

| Item | Design |
| :--- | :--- |
| Roots | stack maps per safepoint (loop headers, calls, `$await`, `$yield` points); register maps of `$nano_routine` frames; `$micro_frame` slabs; `$static` tables; `$tny-ptr` arenas |
| Barriers | card-marking post-write barrier for old-to-young stores (one shifted byte store); snapshot-at-the-beginning pre-write barrier only while marking (`1-3%` overhead then, `0` otherwise); **no load barrier**: relocation is hidden behind the translation table |
| Safepoints | polled at back edges and calls; reaching one is asynchronous, only the root-publishing handshake is a gate |
| Pause budget | per-routine root hand-off summed over a cycle within `$gc_pause_target_us`, plus one atomic epoch flip |
| Finalization | resurrection-free on a dedicated lane in dependency order; attempting resurrection is `ERR_VMEM_POLICY_VIOLATION`; `Weak[T]` upgrade returns `None` after the weak slot is cleared (clear-before-finalize) |
| Large objects | above 1 MB directly in the old arena; never copied by the nursery collector; evacuated only by `$dfrag` when a whole run is sparse |

## 7.4 VVM contract for collection

A VM tier that wants to run a collector must supply at every safepoint an exact reference bitmap (the `REFMAP` section, recomputed and checked by the verifier). In the integer profile the maps are all zero, so there is nothing to scan.

## 7.5 Comparison

| Concern | Java (G1, ZGC, Shenandoah) | Go | CPython | Rust | Vetra VVM |
| :--- | :--- | :--- | :--- | :--- | :--- |
| primary reclamation | tracing GC for everything | tracing GC | refcount plus cycle collector | ownership | ownership first, GC for `$shared` cycles only |
| generational | yes | no | cycle detector only | n/a | yes (nursery plus old) |
| compaction | region evacuation, concurrent relocation with load barriers | none | none | none | concurrent `$dfrag` through translation tables, no load barrier |
| manual control | `System.gc()`, flags | `runtime.GC()` | `gc.collect()` | n/a | statements `gc;` and `gc(pool);` returning `$handle[GcStats]` |
| memory limit | `-Xmx` | `GOMEMLIMIT` | n/a | allocator limits | `$memory_limit_mb` on `$process`, per-tenant tier quota, `--vmem-limit` |

---

# 8. Stacks and Frames

## 8.1 Implemented

| Item | Value |
| :--- | :--- |
| register stack | one contiguous region at the top of the arena, default 32 MiB; `LEA_REG` yields a valid guest address |
| control stack | array of 64-byte `FrameRec` records outside the arena; limit `--max-frames` (default 1,000,000) |
| frame layout | registers `v0..v(nregs-1)`; callee `v0` overlaps the caller's call window |
| exhaustion | trap `stack_depth` (message `stack`) |
| frame record fields | return pc, code address, caller base, defer head, refmap, `fn_id`/`nregs`/`argc`/`nret`, invocation counter and flags, handler head |

## 8.2 Design

| Item | Design |
| :--- | :--- |
| register-stack segments | heap-allocated segments of 64 KiB chained on overflow (replaced in the implementation by one segment) |
| depth limit | 1,000,000 frames or 256 MiB whichever first, `ERR_INTERP_STACK_DEPTH` (`E9466`) |
| routine stacks (`$routine`) | stackful, size classes 16 KiB, 64 KiB, 256 KiB, 1 MiB chosen by static frame analysis (default 16 KiB; `$max_stack` default 1 MiB), carved from stack-slab pages in `$vmem` tier 2 so checkpoints capture them at invariant offsets |
| `$micro_routine` frames | stackless `$struct` state of 128-512 bytes in `$micro_frame` slabs (64 KiB aligned) |
| `$nano_routine` | register window, 0 bytes |
| overflow defence | compiler prologue check against the worker's stack limit; a `PROT_NONE` guard page at slab boundaries and for the two large size classes; hard cap raises `ERR_EXEC_STACK_OVERFLOW` (`E9444`) |
| frame flush | after each evaluation or frame return, completed temporaries are flushed and zeroed; secret-bearing frames are zeroized in constant time |

## 8.3 Reference bitmaps

Every register slot has an (implicit) ref flag in the safepoint bitmap; the verifier computes it. OSR and deoptimization use the same bitmaps and the `OSRMAP`.

---

# 9. Relocation, Compaction and Address Translation

| Mechanism | Design |
| :--- | :--- |
| `__stackpointer__` | invariant logical coordinates while backend placement slides: temporaries are flushed and surviving data compacted contiguously, freeing tail arenas |
| `__addr_trans_table__` | `(phys_tier, compute_node, phys_ptr, epoch_gen)` mappings behind logical coordinates |
| `__addr_ref_table__` | every VM stack slot, closure capture and context handle rewritten atomically before resuming after relocation |
| epoch protocol | readers pin an epoch; commit flips the table in one atomic step; a stale reference fails with `StaleAddrRefError` (`E8301`) instead of crashing |
| `$dfrag` | identifies live objects, relocates them to the base of the arena, updates references through forwarding tables (8-byte pointers in `compact_64`, 32-byte descriptors in `extended_256`), releases vacated 2 MB and 1 GB hugepages |
| compaction trigger | fragmentation above `$compact_threshold` (default 0.25) |
| JIT interaction | compiled code never embeds physical addresses; a relocation epoch change observed at the next safepoint refreshes cached resolutions; the code region itself is pinned |

Illegal access after relocation: `IllegalRelocatedAccessError` (`E8302`); translation miss: `AddrTransMissError` (`E8303`); compaction out of memory: `CompactionOomExhaustedError` (`E8304`); elastic route saturated: `ElasticRouteSaturatedError` (`E8305`).

---

# 10. The Memory-Safety Engine

## 10.1 Layers

| Layer | Mechanism | Catches |
| :-: | :--- | :--- |
| 1 | borrow checker (compile time) | use after free, aliasing violations, data races |
| 2 | verifier (load time) | use of moved registers, wrong kinds, out-of-range registers, bad branch targets |
| 3 | bounds-checked guest access (Tier 1) or guard-page and compare checks (Tier 2, 3) | out-of-bounds, null |
| 4 | hardware guard pages and address canaries around arenas, buffers and handle stacks | overruns |
| 5 | memory protection keys (MPK, PKEY) | cross-domain writes: user domains cannot corrupt DMA buffers; worker stacks cannot overwrite neighbours |
| 6 | memory tagging (where available) | tag mismatch |
| 7 | sanitizers (`$asan`, `$msan`, `$ubsan`) in debug builds | heap errors, uninitialised reads, undefined behaviour |
| 8 | ECC and scrubbing | bit flips |
| 9 | free-only invariant | never touching memory allocated by the host OS or other processes |

## 10.2 Free-only invariant

`$vmem` maps strictly physical memory that is unallocated and untouched by the host OS, kernel and external processes. Every translation passes a boundary guard that verifies free status; touching an allocated address raises `ERR_VMEM_ALLOCATED_SPACE_VIOLATION` (`E8316`) and halts the offending operation without polluting foreign state.

## 10.3 No segmentation faults

A program can never crash with an unhandled `SIGSEGV` (Windows access violation) caused by guest code: the engine intercepts the hardware fault on an alternate stack, classifies it against the translation table and either repairs it (lazy population, stale hint, relocated page) or raises a structured error into the faulting routine.

## 10.4 Sanitizer set

| Sanitizer | Detects | Cost model |
| :--- | :--- | :--- |
| `$asan` | use after free, overflow, leaks | shadow memory proportional to the heap |
| `$msan` | reads of uninitialised memory | shadow memory |
| `$ubsan` | undefined behaviour (overflow, bad shifts, misalignment) | instrumentation |

Reports carry kind, address, access size and allocation stack (`ERR_DEBUG_SANITIZER_REPORT`, `E9417`).

---

# 11. Placement, Tier Policy and Migration

Placement order: (1) explicit `@tier_hint(...)` on the declaration; (2) the allocator chosen at the declaration site; (3) compiler static analysis; (4) the runtime heat map. A hint is a preference; a fallback is reported as the actual tier in `Buffer[T].tier()`.

| Preferred tier | Fallback chain | Never falls back to |
| :--- | :--- | :--- |
| 0 | 1, then 2 | 4, 5 |
| 1 | 2, 3, 4 | 5 for hot data |
| 2 (default) | 3, 4, 5 (cold only) | 1 unless device-visible |
| 3 | 2, 4 | 1 |
| 4 | 5 | caches |
| 5 | none | everything |

Total exhaustion is `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED` (`E8343`) for fallible allocation; infallible allocators panic with `E8304`/`E8309`-class diagnostics. `page_migrate` plans migrations with a cost model and hysteresis; it moves hot pages toward compute and cold pages toward storage and fails with `ERR_EXEC_PAGE_MIGRATE_REFUSED` (`E9454`) when refused. Unavailable tier: `ERR_VMEM_TIER_UNAVAILABLE` (`E8342`). Pinned relocation: `ERR_VMEM_PINNED_RELOCATION` (`E8347`); pin quota: `ERR_VMEM_PIN_QUOTA_EXCEEDED` (`E8346`).

---

# 12. Tenancy, Sealing, Deduplication and the Host Singleton

| Item | Design |
| :--- | :--- |
| tenant | one `.vtra` task is one `task_namespace_id` (256-bit) plus one key domain; a duplicate controller attach is `HostSingletonCollisionError` (`E8310`) |
| ownership check | handle not owned by the tenant: `ERR_VMEM_NOT_OWNER` (`E8348`) |
| sealed tables | `__vetragot__` and the translation tables live on Ring-0 sealed pages |
| deduplication | canonical `Origin` values shared with compact `+-delta` patches for similar values; copy-on-write at store; never for secrets |
| clones | under bursts the controller spawns sharded clones with exponential scaling and collapses to the singleton when idle; a faulting clone is `ClonePoolExhaustedOrFaultError` (`E8311`) |
| catastrophic ladder | L1 to L5; L5 write-ahead-log containment is `CatastrophicVmemFallbackError` (`E8309`) |

---

# 13. ECC, Checkpoint and Resume

| Item | Design |
| :--- | :--- |
| bit-flip guarding | multi-layer ECC with CRC32C scrubbing of caches, bytecode slabs and safepoint tables; uncorrectable: `HardwareEccUncorrectableError` (`E8312`) |
| catastrophic shutdown | power-fail and NMI traps flush a checkpoint in 5-20 ms (`E8313`) |
| checkpoint | single-slot (ping-pong slot pair) lossless hypercompressed, backend-AEAD-encrypted snapshot of the task in `$boot_hot_ckpt_zone`; default interval 250 ms (also the floor); TTL 30 min to 7 days on fault, immediate secure deletion on clean exit; quota error `E8317`; restore errors `E8314` |
| VM content of a checkpoint | ISA-neutral OSR map plus virtual-register snapshot, so a task can resume identically on reboot or re-JIT onto different CPU or GPU hardware |
| VVM interface | `Session::checkpoint`; launcher `--ckpt-enable`; see [`11-debugging-profiling-and-checkpoint-interfaces.md`](11-debugging-profiling-and-checkpoint-interfaces.md) |

---

# 14. Memory Model and Concurrency

| Rule | Statement |
| :--- | :--- |
| data-race freedom | enforced statically by ownership and `Send`/`Sync` proofs for routines across tiers; `$move` through channels transfers ownership with zero copy |
| ordering | x86-64 is TSO; AArch64 is weakly ordered; atomics and `FENCE` (P2) carry the required barriers; the engine selects barriers per architecture |
| visibility per model | rules for SISE, SIME, MISE, MIME in `memory-safety.md` Section 5.3 |
| code publication | the entry-cell store is release, callers load acquire |
| shared collector data | card marking and snapshot barriers as in Section 7.3 |
| cross-device | pointers dereferenceable from CPU, GPU and accelerator by cross-fetch; DMA through page-locked buffers |

Misaligned atomic: `ERR_VMEM_INVALID_ALIGNMENT` (`E8340`).

---

# 15. Allocation API (Engine-Level View)

The typed API lives in `$std::vmem` (`memory-safety.md` Section 17). The VVM-visible operations:

| Operation | Class | Notes |
| :--- | :--- | :--- |
| allocate in a tier with alignment | ASYNC | returns the actual tier; exact variant fails instead of falling back |
| free | COMPUTE | ownership free |
| pin and unpin | gate (`PinGuard`) | quota-bound |
| protect and share | ASYNC | conflict with a key domain or frozen slab: `ERR_VMEM_PROTECTION_CONFLICT` (`E8349`); frozen slab write: `E8315` |
| migrate | ASYNC | gates: lease and table commit |
| map file | ASYNC | `ERR_VMEM_MAP_FAILED` (`E8353`) |
| execute from data | forbidden | `ERR_VMEM_WX_VIOLATION` (`E8350`) |

In bytecode these correspond to `ALLOC`, `DEALLOC`, `CALLOC`, `TIER_HINT` (P1) and `VALLOC`, `VDEALLOC` (P2); the implemented profile has only the `mmap` native.

---

# 16. Errors and Fault Translation

| Hardware event | Linux signal | Vetra translation |
| :--- | :--- | :--- |
| guard-page hit, OOB | `SIGSEGV` access error | `MemoryOutOfBoundsError` (`E0401` when statically provable) |
| unmapped logical address | `SIGSEGV` map error | `StaleAddrRefError` (`E8301`) or `ForbiddenPhysicalAddressError` (`E8307`) |
| stale reference after relocation | (would be use after free) | `IllegalRelocatedAccessError` (`E8302`) |
| key violation | `SIGSEGV` key error | `ERR_VMEM_PROTECTION_CONFLICT`; frozen slab `E8315` |
| tag mismatch | `SIGSEGV` tag error | `ERR_VMEM_TAG_MISMATCH` (`E8351`) |
| W^X violation | `SIGSEGV` | `ERR_VMEM_WX_VIOLATION` (`E8350`) |
| uncorrectable ECC | `SIGBUS` | `HardwareEccUncorrectableError` (`E8312`) |
| stack overflow into guard | `SIGSEGV` on the alternate stack | `StackOverflowError` |
| double fault, machine check | `SIGSEGV`/`SIGBUS` on a dedicated stack | `CatastrophicVmemFallbackError` (`E8309`), contained |
| misaligned atomic | `SIGBUS` | `ERR_VMEM_INVALID_ALIGNMENT` |

In the implemented machine the same classes appear as traps `oob` (memory), `stack_depth`, `native`. Translation runs in the capability/ECC trap gate; the process never receives a raw signal.

---

# 17. Worked Examples

## 17.1 Ownership-based reclamation

```vetra
$fn:"sum_squares"(u64 n) -> u64 {
    $var: $list[u64] values <- $list:new();
    $var: u64 i <- 0;
    $while (i < n) {
        values.push(i * i);
        i <- i + 1;
    }
    $var: u64 total <- 0;
    $var: u64 j <- 0;
    $while (j < n) {
        total <- total + values[j];
        j <- j + 1;
    }
    $ret total;
}
```

`values` is owned by the function; it is dropped and its storage freed at scope end with no collector involvement.

## 17.2 A `$shared` cycle collected by `$gc`

```vetra
$struct: Node {
    $shared Option[Weak[Node]] parent;
    $list[$shared Node] children;
}

$test: "collector_reclaims_shared_cycle" {
    {
        $var: $shared Node a <- $shared Node { parent <- None, children <- $list:new() };
        $var: $shared Node b <- $shared Node { parent <- Some(Shared::downgrade(&a)), children <- $list:new() };
        a.children.push(b.clone());
        b.children.push(a.clone());
    }
    $var: GcStats st <- $await gc;
    assert(st.bytes_reclaimed > 0);
}
```

Ownership cannot free the strong cycle; the collector does, only because the nodes are `$shared`.

## 17.3 Guest memory in the implemented machine (prose)

A program calling `mmap(4096)` receives a page-aligned guest block; writing past the end of the arena traps `oob`; writing into a string literal traps `oob` because `DATA` is read-only; calling through a wild pointer traps `memory` or `native` rather than crashing the host.

---

# 18. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md) · [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../engines/execution-engine.md`](../../engines/execution-engine.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

`$tier1_vram` is per device ordinal and aliases `$tier2_dram` on unified-memory hardware; replica states `absent`, `host_owned`, `device_owned`, `shared_readonly`, `migrating`, `compressed`, `evicting`; version-based hazard fences (doc 31).

Set: [`30`](30-unified-compute-and-memory-backend-targets.md) targets · [`31`](31-unified-compute-and-memory-model.md) memory · [`32`](32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](34-unified-compute-and-memory-worked-example.md) example · [`35`](35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.


---

# 19. Compression Backend (add-only, 2026-11-20)

The compression engine `platform/vvm/compression` is the backend of the `$vmem` controller for compressed memory ([`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) to [`24-compression-gap-list.md`](24-compression-gap-list.md)). Memory-model consequences: (1) compressed allocations are **stores of segments** with a resident directory; the six tiers are unchanged and a segment has one of four **levels** (`cl_raw`, `cl_scan`, `cl_packed` = the `$tier4_zram` contract, `cl_swapped` = the demand-paged `$tier5_storage` image) ([`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) Section 2); (2) level transitions are planned by `page_migrate` and committed by the epoch protocol of Section 9 above; (3) views over compressed data are borrows with an epoch and never expose a pointer into a frame; (4) pinning promotes compressed segments to `cl_raw` first; (5) secrets are never compressed; (6) new codes in the proposed band `E8380..E8399` (**PENDING owner confirmation**); the quoted `VmemFaultCode` and `VmemEngineError` values are unchanged. Compression safety rules: [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 18.10.
