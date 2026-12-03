# END-TO-END UNIFIED VIRTUAL MEMORY ($vmem) & MEMORY SAFETY SPECIFICATION

- **NOTE**: This specification defines the complete end-to-end architecture, 256-bit scalable unified virtual memory topology, compile-time borrow-checking, dynamic tier assignment, and memory safety mechanics of the native **`$vmem` Subsystem**.
- **NOTE**: For the complete Standard Library API covering bulk/cryptographic memory operations, strict-provenance pointers, `Pin`, cross-tier `$vmem` DMA/protection ops, and all safety type castings (`checked_cast`, `Pod`, `bit_cast`, `$dyn_cast`, `$transmute`), see [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) (`$std::memops` / `$std::cast`). For hardware `#PF` page-fault traps, dedicated `IST` interrupt stack slots, and SMP TLB shootdown IPIs, see [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) (`$std::interrupts`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form. Phase-0 `$vmem` array & tier modification dunders (`__vmem_*__`) are governed by [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md); they are engine/compiler-only and never appear in library examples in this document except where a Phase-0 root-file binding is itself the subject.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); see [`state-machines.md`](../conventions/state-machines.md).
- **NOTE (execution model)**: `$vmem` follows the Hyper-Async model. Every operation in this document is classified `ASYNC` (returns `$handle[T]` and completes through `$intr` / `$intr_cycle`), `SYNC-GATE` (one of the minimal Vetra-internal/backend gates: top-half ISR ack, atomic `__pipeline__` slot commit, TLB/page-table commit, capability/ECC trap, constant-time zeroization, strict durability fence), or `COMPUTE` (pure, non-blocking, no gate; compile-time checks and wait-free loads). The API tables in Section 18 carry an explicit `Exec` column; the gate inventory is in Section 16.6.
- **NOTE (canonical tiers)**: `$vmem` has exactly **six** tiers: `$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`. Variant spellings (`$tier1_sram`, `$tier1_hbm`, `$tier1_secure_sram`, `$tier3_nvme`, `$tier3_gpuram`, `$tier4_net`, ...) are aliases of a canonical tier, resolved by the alias table in [`containers-and-constants.md`](../conventions/containers-and-constants.md) ("`$vmem` Six-Tier Model and Tier Alias Table"). This document uses only canonical names.
- **NOTE (error codes)**: every `$vmem` error lives in the registry band `E8300`-`E8399` ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8.6); Section 18.4 lists the legacy fault set `E8301`-`E8317`, the `VmemErrc` slot `E8320..E8339` (owned by the std-errors library) and the engine slot `E8340..E8379` (new, owned by this document).

## Table of Contents

| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Architectural overview & the unified `$vmem` concept | 10 | ECC, bit-flip protection, checkpointing & cross-hardware resume |
| 2 | 256-bit universal addressing, pointer encoding & the `$vmem` controller | 11 | Hardware protection & segmentation-fault elimination |
| 3 | Borrow-checker engine (`$own`, `$move`, `$ref`, `$mut_ref`, lifetimes) | 12 | `$stmac` state-struct safety integration |
| 4 | Compiler placement, tier policy & dynamic page migration | 13 | Cross-architectural hardware matrix |
| 5 | Unified addressing across SISE / SIME / MISE / MIME | 14 | Routine borrow safety, `Send`/`Sync` proofs & pinned latches |
| 6 | Traffic controller integration & collision elimination | 15 | Backpropagation & weights-update `$vmem` scenarios |
| 7 | Precise generational GC & heap compaction (`$gc`, `$dfrag`) | 16 | Hyper-async memory ops, free-only invariant & sync gates |
| 8 | `__stackpointer__`, translation/reference tables & the compaction FSM | 17 | Allocation, mapping & lifetime API (`$std::vmem`) |
| 9 | Sealed `__vetragot__`, deduplication, async control plane & singleton | 18 | Reference supplement: contracts, errors, edge cases, parity, tests |

---

# 1. ARCHITECTURAL OVERVIEW & THE UNIFIED VIRTUAL MEMORY CONCEPT (`$vmem`)

## 1.1 Engine Core Philosophy, Unified Memory Space & Zero-Barrier Cross-Fetch
The **`$vmem` Subsystem** establishes a single, cohesive, Vetra-owned unified virtual memory space that spans all physical and virtual memory resources across the entire heterogeneous computing fabric (**CPU cores + GPU SMs + NPU/MPU/TPU accelerators**):
- **Breaking Single-Device Silos (Combined `CPU + GPU + MPU` Memory Access)**: Unlike conventional languages that segregate CPU Host RAM from GPU VRAM behind manual `cudaMemcpy` barriers and bounce buffers, `$vmem` allows **GPU SMs & MPUs/NPUs to directly cross-reference and cross-fetch data in CPU Host DDR5 / CXL**, and **CPU cores to directly cross-reference and cross-fetch data in GPU HBM3 VRAM / MPU SRAM**, using the identical logical `$vmem` address with zero serialization barriers—powering simultaneous mixed CPU+GPU+MPU execution on heavy workloads, DL training, and inference.
- **CPU L1/L2/L3 Caches & GPU/MPU Caches**: Transparently mapped as ultra-low-latency cache tiers ($<1\text{ ns} - 10\text{ ns}$).
- **GPU High-Bandwidth Video RAM (HBM3 / GDDR6) & MPU Scratchpads**: High-throughput accelerator memory ($2.4\text{ TB/s}$).
- **System Host Memory (DDR5 DRAM)**: Low-latency general system memory ($100\text{ GB/s}$).
- **CXL 3.0 Coherent Memory Fabric**: Cache-coherent disaggregated expansion memory pools (`CXL.mem` / `CXL.cache`).
- **Storage-Converted RAM (ZRAM / Compressed Paging)**: Compressed high-speed volatile storage memory tiers.
- **Direct NVMe Solid-State Storage**: Ultra-high-capacity kernel-bypass persistent storage arrays.

## 1.2 Strict `$vmem`-Only Addressing, Host/VPS Singleton Controller & Zero Physical-Address Access
- **VPS/Host-Wide Singleton Backend Controller & Single `$vmem` Array**: On any physical host, VM, or VPS, **exactly one** `$vetra_host_ctrl` singleton backend controller governs **one single unified `$vmem` global memory array** shared across *all* concurrent `.vtra` code files, processes, and task executions. Independent `.vtra` tasks attach as `PKEY`/`MPK`-isolated `task_namespace_id` tenants (`Bits [255:64]` in `__vmem_addr_partition_map__`) instead of booting competing memory managers—preventing inter-file VRAM/DRAM/Storage/queue collisions (`HostSingletonCollisionError` `E8310`) while enabling secure cross-file `Origin ± Delta` deduplication.
- **Total Memory Control**: Every byte of memory allocated by any program on the host is owned, tracked, and managed exclusively inside that unified **`$vmem`** array.
- **Strict `$vmem`-Only Pointer Invariant (Zero Physical RAM/CPU/GPU/Storage Access)**: Every pointer, reference, `$ref`, `$tny-ptr`, `*const T`, `*mut T`, FFI handle, and container cursor accesses **ONLY** Vetra's logical `$vmem` global array—**NEVER**, directly or indirectly, actual raw physical addresses in Host DDR5 RAM, CPU/GPU caches, GPU HBM3 VRAM, CXL, ZRAM, or NVMe Storage (`ForbiddenPhysicalAddressError` `E8307`).
- **Sealed `__vetragot__` Indirection & Zero-Leak Guarantee**: Logical `$vmem` handles link to physical tiers solely through Ring-0/MPK-sealed **`__vetragot__`** (*Vetra Global Offset Table*, forbidden to user code: `E8306`) with periodic CSPRNG offset rotation (`got_epoch++`), paired with compile-time ownership, non-lexical lifetimes, and precise compaction so no leaked address can ever be exploited and no block escapes reclamation.

## 1.3 The Six Canonical Tiers: Hardware Classes, Characteristic Numbers & Visibility

The figures below are *design-point* numbers used by the placement heuristics and by the `$bench` baselines of Section 18.7; the real values are read from the tier inventory at start-up (`__vmem_tiers__`, versioned descriptor table, re-validated and clamped at load - never silently grown). `$tc` uses the same descriptors to price migrations.

| Tier | Canonical name | Hardware class | Latency (load-to-use) | Peak bandwidth (per device) | Typical capacity | Coherence domain | Visible to |
| :-: | :--- | :--- | :---: | :---: | :---: | :--- | :--- |
| 0 | `$tier0_cache` | CPU L1/L2/L3, GPU shared memory / L2, MPU/NPU SRAM scratchpad | `< 1 ns` - `10 ns` (L1 `~1 ns`, LLC `~10-40 ns`) | `> 1 TB/s` aggregate L1 | KBs-MBs per core/SM/tile (`64 KB`-`384 MB` LLC) | MESI/MOESI (CPU), GPU L2 coherence, explicit for scratchpads | the owning compute unit; other units reach it only through `$tc` cross-fetch |
| 1 | `$tier1_vram` | GPU HBM3/HBM3e/GDDR6X/GDDR7, accelerator-local DRAM | `~300-600 ns` (GPU), `~1-2 us` from CPU over PCIe/NVLink-C2C | `0.9-3.35 TB/s` (HBM3), `~1 TB/s` (GDDR6X) | `16-192 GB` | device coherence; CPU-visible via HMM / UVM-style fault-on-touch, NVLink-C2C coherent, or CXL.cache | GPU SMs natively; CPU/MPU by cross-fetch |
| 2 | `$tier2_dram` | Host DDR4/DDR5/LPDDR5X DRAM (NUMA-aware) | `~80-120 ns` local, `~150-250 ns` remote NUMA | `~50-100 GB/s` per socket (DDR5 8-ch `~300 GB/s`) | `16 GB`-`4 TB` | CPU cache-coherent; device-coherent through ATS/PRI IOMMU | CPU natively; GPU/MPU/DMA by cross-fetch |
| 3 | `$tier3_cxl` | CXL 2.0/3.x Type-3 memory expanders, pooled/shared memory, fabric-attached (RDMA) memory | `~170-400 ns` (CXL.mem), `~2-5 us` (RDMA pool) | `~32-64 GB/s` per x16 link | `256 GB`-`PBs` pooled | CXL.cache/CXL.mem, back-invalidate (CXL 3.x); software coherence for RDMA pools | CPU/GPU through the fabric; remote nodes through `extended_256` addressing |
| 4 | `$tier4_zram` | Compressed RAM pool (zram/zswap-class; LZ4 / Zstd), storage-converted RAM | `~2-10 us` (decompress) | limited by codec (`~2-5 GB/s` LZ4 per core) | `2-4x` the DRAM it replaces | software; page is decompressed into tier 2 on touch | CPU (the compression engine); other units via `$tc` staging |
| 5 | `$tier5_storage` | NVMe SSD / ZNS / persistent memory (kernel-bypass `O_DIRECT`, io_uring, SPDK-class) | `~10-100 us` (NVMe read), `~1-10 ms` (SATA/HDD) | `~3-14 GB/s` per drive (PCIe 4/5 x4) | `TB` - `PB` | none (durability domain); writes become durable only at a strict durability fence | storage DMA; everything else by staging into tier 2/1 |

Tier ordering is a *distance* order (`$tier0` nearest compute, `$tier5` farthest). `$tc` migrations are priced as `latency + bytes / bandwidth` of the slower end; `page_migrate` (Section 4.3) never skips more than two tiers in one hop unless the source is `$tier5_storage` and the destination `$tier2_dram`/`$tier1_vram` (direct-storage path, GDS/GPUDirect-Storage class).

### 1.3.1 Which tier a value may live in (permission matrix)

| Value class | `$tier0_cache` | `$tier1_vram` | `$tier2_dram` | `$tier3_cxl` | `$tier4_zram` | `$tier5_storage` |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| Hot scalars, `$micro_frame`, `$latch`/`$rob` | pinned (Section 14.2) | spill | spill | no | no | no |
| `$param` / `$preg` weights, activations | tile only | home | spill | spill | cold | checkpoint |
| General heap (`$own`, `$list`, `$dict`) | no (cache is transparent) | no | **default home** | spill | cold | no |
| Page-locked DMA staging (`PageLockedBuffer`, `PinGuard[T]`) | no | yes | yes (pinned) | yes (pinned) | **never** | no |
| Secret material (`$tier1_secure_sram` alias, keys) | no | secure region only | **never** (no swap) | never | **never** (no compress/dedup) | never |
| `$vetra_host_ctrl` metadata, `__vetragot__`, translation tables | no | no | Ring-0 sealed pages | no | no | WAL only |
| Persistent / checkpoint data | no | no | staging | no | no | home (`$boot_hot_ckpt_zone`) |

Secret-tagged allocations are excluded from `$tier4_zram` (compression side channels), from dedup (`Origin +- Delta`), from `$tier5_storage` paging, and are zeroized in constant time on drop (the one `SYNC-GATE` of Section 16.6). Violations raise `ERR_VMEM_POLICY_VIOLATION`.

## 1.4 Tenancy, Ownership Domains & What `$vmem` Replaces

- **Tenant**: one `.vtra` task = one `task_namespace_id` (256-bit) + one `PKEY` domain. All tenants of a host share the one `$vmem` array under the `$vetra_host_ctrl` singleton (Section 9.4).
- **Owner**: every live allocation has exactly one owner (a variable, a field, or a channel slot); ownership is checked statically by `$borrow_checker` (Section 3) and re-checked dynamically only at trust boundaries (`$unsafe` FFI, cross-tenant sharing, `$dyn` casts).
- **Provided instead of**: `malloc/free`, `mmap/munmap/mprotect/madvise/mlock/mremap`, `cudaMalloc/cudaMallocManaged/cudaMemcpy`, NUMA `mbind`, hugetlb/THP tuning, `zram`/`zswap` configuration, KSM; all are expressed as `$vmem` policy plus the typed API of Section 17. There is deliberately **no** user-visible raw-pointer-to-physical-address operation, no `brk/sbrk`, no `fork`-style address-space cloning (`fork` semantics are Section 18.3 edge case 4), no GIL, no conservative stack scanning.

---

# 2. 256-BIT UNIVERSAL ADDRESSING, POINTER ENCODING & THE `$vmem` CONTROLLER

## 2.1 256-Bit Universal Addressing Architecture & Dual-Mode Active Footprint
To ensure future-proof scaling for planetary-scale distributed fabrics, exascale supercomputing, and disaggregated CXL memory grids, `$vmem` standardizes on a **256-bit universal address format** (`uint256`), while defaulting to a **lower 64-bit active footprint** (`compact_64`) to conserve memory and preserve CPU/GPU cache line density.

### 2.1.1 256-Bit Universal Address Layout
```
+---------------------------------------------------------------------------------------------------------------+
|                                        256-Bit Universal $vmem Address                                        |
+-------------------------------+-------------------------------+-------------------------------+---------------+
| Bits [255:192] (64 bits)      | Bits [191:128] (64 bits)      | Bits [127:64] (64 bits)       | Bits [63:0]   |
| Cluster & Tenant Fabric ID    | Hardware Node & Tier Tag      | Arena ID & Page Directory High| Local Offset  |
+-------------------------------+-------------------------------+-------------------------------+---------------+
| <----------------- Upper 192 Bits (Context-Inherited in 64-Bit Mode) --------------------> | < Active 64 > |
+---------------------------------------------------------------------------------------------------------------+
```

### 2.1.2 Addressing Modes
1. **`compact_64` (Default Active Mode)**:
   - Pointers consume standard 8 bytes (64 bits) in registers and memory, storing `Bits [63:0]`.
   - The upper 192 bits are implicitly inherited from the execution context's active `$fabric_id`, `$node_id`, and `$arena_id` registers.
   - Saves memory and ensures 100% cache line efficiency on current 64-bit architectures (x86-64, ARM64, and current GPUs).
2. **`medium_128` (Rack-Scale / CXL Mode)**:
   - Pointers expand to 16 bytes (128 bits), explicitly addressing multi-socket nodes and coherent CXL expansion pools (`Bits [127:0]`).
3. **`extended_256` (Exascale Fabric Mode)**:
   - Pointers expand to full 32 bytes (256 bits), carrying complete global fabric, hardware node, tier, and local offset coordinates for direct cross-datacenter RDMA memory dereferencing.

```mermaid
graph TD
    subgraph VMEM["Unified Virtual Memory Space ($vmem) - 256-Bit Universal Layout"]
        direction TB
        T0["Tier 0: CPU & GPU Caches (L1/L2/L3, Shared Memory)"]
        T1["Tier 1: GPU VRAM (HBM3 / GDDR6)"]
        T2["Tier 2: System Host RAM (DDR5 DRAM)"]
        T3["Tier 3: CXL 3.0 Coherent Far Memory"]
        T4["Tier 4: Storage-Converted RAM (ZRAM Compressed Pool)"]
        T5["Tier 5: Direct NVMe / Persistent Storage Arrays"]
    end

    subgraph ENGINE["Language Memory Orchestration Layer"]
        BC["Borrow-Checker ($borrow_checker)"]
        TC["Traffic Controller ($tc)"]
        GC["Precise GC & Defragmenter ($dfrag)"]
        MIG["Dynamic Page Migrator (page_migrate)"]
    end

    BC & TC & GC & MIG --> VMEM
    VMEM --> CORES["Heterogeneous Compute: CPU Cores / GPU Warps / DMA Channels"]
```

## 2.2 Declarative Unified Memory Controller ($vmem)

```vetra
$vmem: ($name <- "global_unified_vmem"){
    $address_format: 256;            # 256-bit universal address format for future scaling
    $active_width: 64;               # lower 64-bit active mode by default to save memory
    $address_mode: compact_64;       # Options: compact_64 (default), medium_128, extended_256

    $tiers: {
        $tier0_cache:   (type: "cache",      coherence: MESI);
        $tier1_vram:    (type: "gpu_vram",   capacity: "32 GB", bandwidth: "2.4 TB/s");
        $tier2_dram:    (type: "host_dram",  capacity: "64 GB", bandwidth: "100 GB/s");
        $tier3_cxl:     (type: "cxl_fabric", capacity: "256 GB");
        $tier4_zram:    (type: "comp_swap",  capacity: "128 GB", algorithm: lz4);
        $tier5_storage: (type: "nvme_pci",   capacity: "4 TB",   direct_io: true);
    };
    $policy: strict_safety;          # enforces borrow-checking, guard pages, and zero-leak tracking
}
```

## 2.3 Phase-0 `$vmem` Unified Memory Array Updates (`__vmem_*__`)
Before `$vmem` tier descriptors initialize for runtime execution, top-level Phase-0 engine dunders (`__vmem_tiers__`, `__vmem_addrs__`, `__vmem_slabs__`, `__vmem_numa__`, `__vmem_dfrag__`, `__vmem_addr_partition_map__`, and `__vmem_tier5_nvme_direct_io_partition_table__`) execute first in the compiler to mutate `$vmem` tier/slab/NUMA arrays directly; they are 1-to-1 unique, width-bounded (`<=12`/`28`/`60` inner chars), closed-registry verified, and strictly forbidden inside functions or classes ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)).

- **`$vmem` Control Wire Word (`CLS = 0x02`)**: Runtime `$vmem` control commands use MSB classifier `0x02` (`bits[63:56]`) + 3B `$vmem` header (`bits[55:32]`: `TIER_ID[55:53]`, `VMEM_OP[52:49]`, `SYNC_GATE[48]`, `RESIDENCY_STATE[47:45]`, `POLICY_FLAGS[44:42]`, `ADDR_MODE[41:40]`, `PKEY_DOMAIN[39:36]`, `GOT_EPOCH_LOW4[35:32]`) + 4B `[tenant_or_pool_id:12 | extent_or_slab_id:20]` payload (`bits[31:0]`).

## 2.4 `$vmem` Controller Keys, Defaults & Validation Rules

| Key | Type | Default | Validation (violation -> error) | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `$name` | `str` | `"global_unified_vmem"` | unique per host controller (`E8310` on duplicate attach) | one controller per host; tasks attach as tenants |
| `$address_format` | `uint` | `256` | must be `256` | architectural width; fixed |
| `$active_width` | `uint` | `64` | `64`, `128` or `256`; must match `$address_mode` | cache-line density control |
| `$address_mode` | enum | `compact_64` | `compact_64` \| `medium_128` \| `extended_256`; width mixing across a library boundary -> `ERR_VMEM_POLICY_INVALID` | mirrors `__vmem_addrs__` |
| `$tiers` | map `tier -> descriptor` | all six canonical tiers | unknown tier name -> `ERR_VMEM_POLICY_INVALID`; alias names resolve to their canonical tier; a tier whose hardware is absent is marked `absent` (not an error) | capacities are clamped to the real inventory at load, never silently grown |
| `$tiers.<t>.type` | `str` | per tier (`cache`, `gpu_vram`, `host_dram`, `cxl_fabric`, `comp_swap`, `nvme_pci`) | must match the tier's hardware class | selects the allocator back-end |
| `$tiers.<t>.capacity` | size string | probed | `"32 GB"`-style; `0` disables the tier | advisory upper bound for planning |
| `$tiers.<t>.bandwidth` | rate string | probed | `"2.4 TB/s"`-style | prices migrations in `$tc` |
| `$tiers.$tier0_cache.coherence` | enum | `MESI` | `MESI` \| `MOESI` \| `MESIF` \| `none` | informational for the planner |
| `$tiers.$tier4_zram.algorithm` | enum | `lz4` | `lz4` \| `zstd` \| `lzo` | compression codec; secrets never enter this tier |
| `$tiers.$tier5_storage.direct_io` | bool | `true` | must be `true` for kernel-bypass paths | `O_DIRECT`/io_uring/SPDK |
| `$policy` | enum | `strict_safety` | `strict_safety` \| `performance` \| `realtime` | `strict_safety` enables guard pages, zero-leak tracking, synchronous MTE; `realtime` pre-populates and disables lazy faults and background dedup on the hot lane |

`$vmem` itself is a declaration processed at compile/boot time; its runtime effect is on the *host controller* (Section 9.4). The declaration is `COMPUTE` (pure configuration); applying it to a running controller (`vmem_set_policy`) is a `SYNC-GATE` table commit and is only legal at the package root (Phase-0 rule for `__vmem_*__`).

## 2.5 Pointer Encoding, Tagging & Provenance

### 2.5.1 Field-level layout per addressing mode

| Mode | Stored width | Fields stored in the pointer | Fields inherited from the execution context | Typical use |
| :--- | :-: | :--- | :--- | :--- |
| `compact_64` | 8 B | `Bits [63:0]`: `[63:60]` tier tag (4 bit), `[59:56]` reserved/`MTE`-style colour (4 bit, see 2.5.2), `[55:0]` local offset inside the active arena (56 bit = 64 PB window) | `$fabric_id`, `$node_id`, `$arena_id` registers (`Bits [255:64]`) | default; single-host code, GPU kernels |
| `medium_128` | 16 B | `Bits [127:0]`: arena id + page-directory high part + the `compact_64` word | `$fabric_id`, `$node_id` | rack-scale / CXL pools |
| `extended_256` | 32 B | all 256 bits | none | cross-datacenter RDMA dereference |

In `compact_64` mode the tier tag is advisory (a hint for the hardware fast path); the authoritative tier of a page is always the `__addr_trans_table__` record. A pointer whose hint disagrees with the table is *not* an error: the access is redirected and the hint is refreshed lazily (hint-miss counter in `vmem_stats`). Pointer *width* changes (`compact_64 -> medium_128`) are a per-program build property (`__vmem_addrs__`); mixing widths across a dynamic library boundary is rejected by the loader (`ERR_VMEM_POLICY_INVALID`).

### 2.5.2 Pointer tagging, colouring & authentication (hardware mapping)

| Vetra concept | x86-64 realisation | ARM64 realisation | RISC-V realisation | GPU / accelerator |
| :--- | :--- | :--- | :--- | :--- |
| Tier/colour tag in pointer high bits | Linear Address Masking (LAM U48/U57) or software masking before every dereference | Top-Byte Ignore (TBI, bits `[63:56]`) | pointer masking extension (`Smmpm`/`Ssnpm`) | uniform pointer model, tag stripped by the address unit |
| Allocation colour (use-after-free / overflow detection) | software shadow (`$asan` mode) | Memory Tagging Extension (MTE, 4-bit colour per 16 B granule, SYNC or ASYNC fault mode) | none (software shadow) | warp-level bounds checker; scratchpad parity |
| Return/code-pointer authentication | CET shadow stack + IBT (`ENDBR64`) | PAC (`PACIASP`/`AUTIASP`) + BTI | Zicfiss/Zicfilp | n/a |
| Domain switch (tenant / frozen-vs-trainable) | Intel MPK (`WRPKRU`, 16 keys) | MPAM / Permission Overlay Extension (POE, ARMv9.4) | PMP / Smepmp (machine mode) | Green Contexts / MIG-style partition |

`$vmem` MTE policy: colour is assigned at allocation (`vmem_alloc`), re-coloured on free and on every compaction move (so a stale pointer faults even if the address is reused); the fault mode is `SYNC` in `$dev` and `$test`, `ASYNC` (imprecise, batched) in `$release` unless `$policy: strict_safety` forces `SYNC`. A colour mismatch is `ERR_VMEM_TAG_MISMATCH` and is translated by Section 11.3.

### 2.5.3 Provenance & pointer arithmetic rules

1. A `$vmem` pointer carries *provenance*: `(handle_id, epoch_gen, tenant, permission set)`. Provenance is never stored in the 64-bit word; it is the key into `__addr_ref_table__` (Section 8.2). Arithmetic that stays inside `[base, base + len]` of the originating handle keeps provenance; arithmetic that leaves it yields a *poisoned* pointer that may be copied and compared but not dereferenced (`ERR_VMEM_POISONED_POINTER`).
2. Integer-to-pointer casts are rejected outside `$unsafe`; inside `$unsafe` they re-derive provenance only from an explicit `expose_provenance`/`with_exposed_provenance` pair (strict-provenance API of [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) Section 4).
3. Pointer comparison orders by `(tier-independent logical address)`; two pointers into different handles compare unordered (the comparison returns `Option[Ordering]` = `None`) except for `==`.
4. `p + n` on a `$ref`/`$mut_ref`-derived element pointer is `COMPUTE` and bounds-checked against the borrowed slice; the check is elided when the compiler proves the index in range (loop-bound analysis, `$assume` facts).
5. The pointer value itself never encodes a physical address; anything that would reveal one (`/proc/self/pagemap`-style probes, `%cr3`, device BARs) is `ForbiddenPhysicalAddressError` (`E8307`).

```vetra
# Strict-provenance round trip over a tiny arena index (no raw physical address involved).
$fn:"slot_ptr_roundtrip"($ref(&Arr[uint32:1024]) arena, usize index) -> Option[$ref(&uint32)] {
    $if (index >= arena.len()) { $ret None; }       # COMPUTE bounds check, never a trap
    $ret Some(&arena[index]);                       # provenance (handle, epoch, perms) is inherited
}

$test: "oob_pointer_is_poisoned_not_dereferenced" {
    $own Arr[uint32:16] a = allocate($vmem.$tier2_dram);   # zero-filled by `$zero_on_free` pool policy
    $var: Option[$ref(&uint32)] p <- slot_ptr_roundtrip(&a, 99);
    assert(p.is_none());
}
```

### 2.5.4 Alignment, size classes & slab geometry

| Request | Rounded to | Backing | Notes |
| :--- | :--- | :--- | :--- |
| `1-16 B` | 16 B class | per-core slab in `$tier2_dram` (default) | 16 B = MTE granule; `$micro_frame` slabs are 64 KB aligned |
| `17 B - 32 KB` | 8 geometric classes per power of two (`12.5 %` max internal waste) | per-core slab, 2 MB hugepage-backed | `__vmem_slabs__.$page_bytes` default `2097152` |
| `32 KB - 1 MB` | page multiple | `$vmem` arena page runs | guard page after each run when `$guard_pages: true` |
| `> 1 MB` | 2 MB hugepage multiple (1 GB when `$huge_1g: true`) | dedicated mapping | zero-copy `page_migrate` unit |
| DMA / device-visible | 64 B (cache line) minimum, `4096` for NVMe `O_DIRECT` | `PageLockedBuffer` | must be pinned (Section 17.4) |

Alignment is a power of two `>= align_of[T]`, at most `1 GB`; anything else is `ERR_VMEM_INVALID_ALIGNMENT`. `count * size_of[T]` overflow is `ERR_VMEM_SIZE_OVERFLOW` (checked multiplication; never wraps).

---

# 3. BORROW-CHECKER ENGINE (`$borrow_checker`, `$own`, `$move`, `$ref`, `$mut_ref`)

Vetra features an advanced compile-time **Borrow-Checker** operating directly on the unified `$vmem` space. It guarantees memory safety, thread safety, and data-race freedom without requiring a runtime garbage collector for uniquely owned objects.

## 3.1 Linear Ownership Semantics ($own)
- Every resource allocated in `$vmem` has exactly one owner variable at any given moment.
- When the owner goes out of scope, the memory block is automatically freed and returned to the `$vmem` pool immediately ($0\text{ ms}$ pause):

```vetra
# Ownership allocation inside $vmem
$own Arr[float32:1024] tensor_buf = allocate($vmem.$tier1_vram);

# Memory is automatically freed when tensor_buf exits scope
```

## 3.2 Move Semantics ($move)
- Assigning an owned variable to another variable transfers ownership.
- The original variable is invalidated at compile-time; subsequent reads cause a static compilation error:

```vetra
$own Arr[float32:1024] primary_buf = allocate($vmem.$tier2_dram);

# Ownership moved to consumer_buf; primary_buf is statically invalidated
$own Arr[float32:1024] consumer_buf = $move(primary_buf);

# primary_buf.read(); # COMPILE ERROR: Use of moved value 'primary_buf'
```

## 3.3 Borrowing Rules & The Aliasing XOR Mutability Theorem
At any point in execution, a `$vmem` allocation may have:
1. **Any number of immutable references (`$ref`)**: Multiple readers can concurrently read the data across CPU cores and GPU lanes.
2. **OR exactly ONE exclusive mutable reference (`$mut_ref`)**: A single writer has exclusive mutation rights.
3. **NEVER BOTH**: Concurrent readers and writers are strictly forbidden at compile time.

```vetra
$own Arr[int32:256] sensor_data = allocate($vmem.$tier2_dram);

# Valid: Multiple concurrent immutable borrows
$ref(&Arr[int32:256]) reader1 = &sensor_data;
$ref(&Arr[int32:256]) reader2 = &sensor_data;

# Invalid: Cannot borrow mutably while immutable borrows are active
# $mut_ref(&mut Arr[int32:256]) writer = &mut sensor_data; # COMPILE ERROR: Aliasing violation
```

## 3.4 Lifetimes & Outliving Analysis ($lifetime, 'a, 'static)
- Every reference carries a lifetime representing the scope in which the underlying `$vmem` allocation remains valid.
- The borrow-checker enforces that no reference can outlive its owner:

```vetra
$fn:"process_stream"['a]($ref(&'a Arr[float32:1024]) input_slice) -> $ref(&'a float32) {
    # Returns reference bound strictly to lifetime 'a
    $ret &input_slice[0];
}
```

- **Non-Lexical Lifetimes (NLL)**: Lifetimes end at the last point of actual use, rather than at the lexical closing brace (`}`), allowing immediate mutable re-borrowing as soon as immutable usage terminates.

## 3.5 Borrow Kinds, Reborrows, Two-Phase Borrows & Split Borrows

| Borrow kind | Surface form | Aliasing rule | Lifetime ends at | Execution class |
| :--- | :--- | :--- | :--- | :--- |
| Shared borrow | `$ref(&T)` / `&x` | any number; no `$mut_ref` live | last use (NLL) | `COMPUTE` (zero code) |
| Exclusive borrow | `$mut_ref(&mut T)` / `&mut x` | exactly one; no `$ref` live | last use (NLL) | `COMPUTE` |
| Reborrow | `&*r`, `&mut *r` | child borrow nests inside parent; parent frozen until child dies | last use of child | `COMPUTE` |
| Two-phase borrow | `v.push(v.len())` | the `&mut v` auto-borrow is *reserved* (acts as `&`) until the call activates it | activation point | `COMPUTE` |
| Split (field) borrow | `&mut s.a`, `&mut s.b` simultaneously | disjoint fields of a local `$struct` | last use of each | `COMPUTE` |
| Split (slice) borrow | `split_at_mut(i)` | two disjoint `$mut_ref` halves | last use of each | `COMPUTE` + `O(1)` bounds check |
| Pinned borrow | `PinGuard[T]` (Section 17.4) | no relocation while alive; counted in `__addr_ref_table__` | `$drop` | `SYNC-GATE` (pin commit only) |
| Interior-mutability borrow | `RefCell[T].borrow_mut()` | checked dynamically (`BorrowMutError`) | guard `$drop` | `COMPUTE` + single-thread counter |
| Cross-tier borrow | `$ref` of a `$tier1_vram` slab held by a CPU routine | same static rules; additionally the slab may not be relocated *to a tier the borrower cannot read* while borrowed | last use | `COMPUTE` (check at `page_migrate` plan time) |

A `$mut_ref` to a `$vmem` slab that is also referenced by an in-flight DMA descriptor is rejected statically when the descriptor was built from a `PinGuard` (the guard *is* a live borrow of the buffer); this is what turns "DMA while the CPU writes" from a data race into a compile error.

```vetra
$fn:"two_phase_example"($mut_ref(&mut $list[uint32]) v) -> void {
    # Reserved &mut v, then v.len() reads through the reservation, then push activates the borrow.
    v.push(v.len() as uint32);                    # accepted (two-phase)
}

$fn:"split_borrow_example"($mut_ref(&mut Arr[float32:1024]) a) -> float32 {
    $var: ($mut_ref(&mut [float32]), $mut_ref(&mut [float32])) halves <- a.split_at_mut(512);
    halves.0[0] <- 1.0;                           # disjoint exclusive borrows may live together
    halves.1[0] <- 2.0;
    $ret halves.0[0] + halves.1[0];
}
```

## 3.6 Lifetime Elision, Outlives Bounds & `$vmem` Region Lifetimes

1. **Elision** (identical to [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) Section 30): one input lifetime is assigned to every elided output lifetime; with several inputs and an instance method (reached through `$cslf`) the instance's lifetime wins; otherwise the signature must be annotated (`ERR_BORROW_ELISION_AMBIGUOUS`).
2. **Outlives**: `'a: 'b` means `'a` outlives `'b`; a reference field of a `$struct` requires an explicit lifetime parameter on the struct.
3. **Region lifetimes**: every `$vmem` arena, `ArenaAllocator` epoch and `PageLockedBuffer` introduces a *region lifetime*; references into it cannot be `$move`d out of the region owner. `ArenaAllocator.reset()` is a mutating operation (exclusive access to the arena), so it cannot run while any `$ref` into the arena is live - the static replacement for the use-after-arena-reset bug class.
4. **`'static`-like data** (read-only program image, `$const` tables) lives in an immutable `$tier2_dram` region mapped `PROT_READ`; its references are valid for the program duration. (The conventions define `'a`; the literal `'static` spelling used by some imported snippets is accepted as the name of the program-duration region lifetime.)
5. **Non-lexical + flow-sensitive**: lifetimes are sets of control-flow points (Polonius-style location-insensitive subset constraints are the compiler's *semantic* model; the implementation is the NLL region inference of the compilation engine). Conditional returns of borrows (`$if c { $ret &a } $else { $ret &b }`) are accepted when both arms outlive the caller's use.

> **PENDING CONVENTION (R2-B1-01)**: borrow-checker diagnostics other than `E0382` (use after move), `E0401` (index bounds), `E0502` (aliasing XOR mutability) and `E2104` (use after channel handoff) have only symbolic ids in this document (`ERR_BORROW_*`); they need numeric codes in the `E2000`-`E2999` borrow-checker band. Proposed forms are logged in `gaps/B1.md`.

> **Kernel build (2026-12-03)**: `vetra/vdk/tools/vetrac/kernels/vmem` answers the same conditions at run time and uses `E2001` (`ERR_BORROW_DOUBLE_MUT`), `E2002` (assign while borrowed), `E2003` (move out of borrow), `E2004` (dangling), `E2005` (elision ambiguous), `E2006` (across suspension), `E2007` (`Send`), `E2008` (`Sync`), `E2009` (unsafe only), in the order of the table of Section 3.7. The compile time form of these diagnostics belongs to the compiler.

## 3.7 Borrow-Checker Diagnostics Catalog

| Diagnostic | Registry id | Condition | Fix-it |
| :--- | :--- | :--- | :--- |
| use of moved value | `E0382` | read/borrow after `$move(x)` or after pass-by-value of a non-`Copy` type | clone, borrow, or re-assign before use |
| aliasing XOR mutability | `E0502` | `$mut_ref` requested while `$ref`/`$mut_ref` live (or vice versa) | split the scope; end the shared borrow earlier; use `split_at_mut` |
| index out of bounds | `E0401` | constant index `>= len` | fix the index; use `get(i) -> Option` |
| use after channel handoff | `E2104` | `x` used after `ch <- $move(x)` | clone before sending |
| second mutable borrow | `ERR_BORROW_DOUBLE_MUT` | two `$mut_ref` of one place live together | reborrow sequentially |
| assign while borrowed | `ERR_BORROW_ASSIGN_BORROWED` | write/move of a place with a live borrow | wait for last use; clone |
| move out of borrow | `ERR_BORROW_MOVE_OUT` | `$move(*r)` through `$ref`/`$mut_ref` | `replace`/`take` or clone |
| borrow outlives owner | `ERR_BORROW_DANGLING` | reference returned/stored past the owner's scope | return owned value; extend owner |
| elision ambiguous | `ERR_BORROW_ELISION_AMBIGUOUS` | several input lifetimes, none elidable | annotate `['a]` |
| borrow across suspension | `ERR_BORROW_ACROSS_AWAIT` | a `$ref` into a movable frame is held across `$await`/`$yield` and the owner can relocate | `PinGuard[T]` / pinned frame |
| `Send` violation | `ERR_BORROW_NOT_SEND` | non-`Send` value moved to another routine/handle | use `$arc`/`$chan`, or keep thread-local |
| `Sync` violation | `ERR_BORROW_NOT_SYNC` | `$ref` of a non-`Sync` value shared across routines | `$atomic[T]`/lock/`$frozen` |
| unsafe-only operation | `ERR_BORROW_NEEDS_UNSAFE` | raw pointer deref / `$transmute` outside `$unsafe` | wrap in `$unsafe` with `$safety:` justification |

## 3.8 Ownership Containers, Interior Mutability & Escape Hatches

- **Single owner**: `$own T`, `Unique[T]` (`into_raw`, `from_raw`, `get`, `get_mut`).
- **Shared owner**: `Shared[T]` (atomic refcount, `Weak[T]` for cycles), `$arc` alias for cross-routine sharing; non-atomic `Rc`-style sharing is not provided (routines migrate between threads, so every shared count must be atomic or routine-local `$frozen`).
- **Interior mutability**: `Cell[T]`, `RefCell[T]` (single-thread, `!Sync`), `OnceCell`, `LazyCell`, and `$atomic[T]` (cross-thread). Their runtime checks are `COMPUTE`.
- **Escape hatches** (all `$unsafe`): raw `*const T`/`*mut T` (still `$vmem` logical pointers, Section 2.5), `$transmute`, `NonNull[T]`, `MaybeUninit[T]`, `ManuallyDrop[T]`, FFI handles. An `$unsafe` block must carry a `$safety:` comment string that `vetra check --unsafe-audit` extracts; each unsafe block is an *audit point*: the engine records it in the unsafe-audit FSM of the std-memops library and, at the FFI boundary, takes the `PinGuard` sync gate of Section 16.6.
- **Drop order**: locals in reverse declaration order; struct fields in declaration order; temporaries at the end of the enclosing statement; `$drop` may not panic across a `$vmem` free (double-panic aborts to the `E8309` fallback). Moves out of a `Drop` type's fields are rejected.

## 3.9 Memory Models Compared & the Vetra Aliasing Model

| Model | Used by | Core rule | Vetra position |
| :--- | :--- | :--- | :--- |
| C/C++ strict aliasing + `restrict` | C23, C++23 | type-based alias analysis; `restrict` promises no alias | Not provided as a user promise; the compiler *proves* non-aliasing from `$mut_ref`, so `restrict`-grade optimisation is automatic and safe |
| Java Memory Model | Java 21 | happens-before; data races are defined but unspecified values | Vetra: data races are compile errors on safe code (Section 3.3); `$atomic[T]` orders as `MemoryOrder` (Relaxed/Acquire/Release/AcqRel/SeqCst; `Consume` is an alias of `Acquire`) |
| Rust Stacked Borrows / Tree Borrows | Rust 2024 + Miri | per-location borrow stack/tree; UB on violation | Vetra's `$borrow_checker` is the static analogue; `$unsafe` code is dynamically checked by the `vmem` + `address` sanitizers (`$sanitize: [vmem, address]`, Section 18.7), which validate tier tags, ownership and provenance; a full Miri-style borrow-tree interpreter mode is not defined by the conventions (gap R2-B1-02) |
| CPython refcount + GIL | CPython 3.13 | refcount frees promptly, GIL serialises bytecode | Not provided (no GIL); promptness comes from `$own` scope frees, cycles from `$gc` |
| C11/C++11 atomics | C/C++ | `memory_order_*` | `$atomic[T]` + `MemoryOrder`, lowered per ISA (x86 TSO: `MOV` for acquire/release, `XCHG`/`LOCK` for SeqCst stores; ARM64: `LDAR`/`STLR`, `LDAXR`/`STLXR` or LSE `CAS`/`LDADD`) |

---

# 4. COMPILER PLACEMENT, TIER POLICY & DYNAMIC PAGE MIGRATION

Memory management in `$vmem` is a cooperative effort between static compile-time tier placement and dynamic runtime tier migration.

## 4.1 Compiler Static Tier Placement Hints ($tier_hint)
- During code generation, the compiler analyzes variable lifetimes, access frequencies, and compute kernels:
  - High-intensity matrix arrays are tagged with `$tier_hint: vram`.
  - Sequential streaming buffers are tagged with `$tier_hint: dram`.
  - Infrequently accessed historical state archives are tagged with `$tier_hint: zram` or `$tier_hint: storage`.

```vetra
# Compiler-directed initial allocation tier hints
$own Arr[float32:4096, 4096] weights @tier_hint(vram) = load_model_weights();
$own Arr[uint8:1048576] log_stream    @tier_hint(storage) = open_telemetry_log();
```

## 4.2 Compiler Instruction Lowering Across Addressing Modes
- The compiler lowers pointer operations based on the active `$address_mode`:
  - **In `compact_64` mode (default)**: Lowers to standard 64-bit scalar operations (`MOV reg, [ptr]` on x86-64, `LDR Xn, [Xm]` on ARM64), eliminating pointer size inflation.
  - **In `extended_256` mode**: Emits 256-bit vector operations (`VMOVDQA64` on AVX-512, paired SVE registers on ARM64) and coordinates inter-node routing via the Traffic Controller.

## 4.3 Execution Engine Dynamic Page Migration (page_migrate)
- The execution engine continuously monitors hardware access heat maps across all memory tiers:
  - **Promotion**: When a page in Tier 2 (DRAM) or Tier 4 (ZRAM) experiences high access frequency ($>10,000\text{ hits/sec}$), the engine promotes it asynchronously to Tier 1 (HBM3 VRAM) via direct DMA.
  - **Demotion**: Inactive pages are compressed into Tier 4 (ZRAM) or flushed to Tier 5 (NVMe).

```vetra
# Dynamic migration managed transparently by the execution engine
page_migrate(from: $vmem.$tier2_dram, to: $vmem.$tier1_vram, pages: 4096);
```

## 4.4 Tier Selection, Fallback Chains & Allocation Policy

Placement is decided in this order: (1) an explicit `@tier_hint(...)` on the declaration; (2) the allocator chosen at the declaration site (default `$tier2_dram`; GPU stream arenas `$tier1_vram`; `PageLockedBuffer` pinned `$tier2_dram`; mapped files `$tier5_storage`); (3) the compiler's static analysis (Section 4.1); (4) the runtime heat map (Section 4.3). A hint is a *preference*: when the preferred tier cannot satisfy the request, the allocation walks a **fallback chain**.

| Preferred tier | Default fallback chain (nearest first) | Never falls back to | On total exhaustion |
| :--- | :--- | :--- | :--- |
| `$tier0_cache` (pinned latch/scratch) | `$tier1_vram` -> `$tier2_dram` | `$tier4_zram`, `$tier5_storage` | `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED` |
| `$tier1_vram` | `$tier2_dram` -> `$tier3_cxl` -> `$tier4_zram` | `$tier5_storage` for hot data (allowed for `@tier_hint(storage)` only) | as above; `gpufull` also triggers the CPU reroute of Section 8.1 |
| `$tier2_dram` (default) | `$tier3_cxl` -> `$tier4_zram` -> `$tier5_storage` (cold only) | `$tier1_vram` unless the value is device-visible | `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED`; infallible allocators panic with `E8304`/`E8309` class diagnostics, `try_alloc` APIs return `Err` |
| `$tier3_cxl` | `$tier2_dram` -> `$tier4_zram` | `$tier1_vram` | as above |
| `$tier4_zram` | `$tier5_storage` | caches | as above |
| `$tier5_storage` | none (persistence is a contract) | everything | `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` (`E8317`) for checkpoint data, `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED` otherwise |

The chain is configurable per allocator/arena through `$policy` (`strict_safety` forbids a fallback that would cross a trust boundary: secret data never leaves its permitted tiers, Section 1.3.1). A fallback is reported to the caller as the *actual* tier in `Buffer[T].tier()` and in the allocation event (`$tc` telemetry), so code that needs a guarantee checks the tier or uses `vmem_alloc_exact` (Section 17.2) which fails instead of falling back.

## 4.5 `page_migrate`: Plan, Cost Model, Hysteresis & Failure Semantics

`page_migrate(from, to, pages)` is the *policy-level* operation; the executed unit is a **migration plan** `(handle_id, page_range, src_tier, dst_tier, mode)` committed by `$tc`.

| Phase | What happens | Exec class |
| :--- | :--- | :--- |
| 1. Plan | `$tc` prices the move: `cost = latency(src, dst) + bytes / min(bw(src), bw(dst))`; rejects when `cost > budget` of the `$p2` lane (`$bg_bw_cap_pct`, default `15`) | `COMPUTE` |
| 2. Pin check | pinned pages (`PinGuard`) are skipped; a *requested* move of a pinned slab is `ERR_VMEM_PINNED_RELOCATION` | `COMPUTE` |
| 3. Stage | DMA copy into the destination (`copy_engine` / GDS / NVMe read); source remains authoritative; dirty tracking via write-protect or hardware dirty bit | `ASYNC` (`$intr_cycle` completion) |
| 4. Catch-up | pages dirtied during staging are re-copied (bounded: at most 3 rounds, then freeze-and-copy of the residue) | `ASYNC` |
| 5. Commit | `__addr_trans_table__` record flips `(phys_ptr, phys_tier, epoch_gen+1)`; TLB shootdown IPI / `tlbi`; old frame released after the EBR grace period | **`SYNC-GATE`** (table + TLB commit) |

Promotion / demotion triggers (defaults, all overridable through `__vmem_dfrag__` thresholds):

| Trigger | Condition | Action | Hysteresis |
| :--- | :--- | :--- | :--- |
| Promote | `> 10,000 hits/s` on a page for two consecutive 100 ms windows | tier 2/4 -> tier 1 (direct DMA) | cool-down `$anti_thrash_cooldown_us = 250` before the page may be demoted |
| Demote cold | no access for `$cold_after_ms = 2000` and tier pressure `>= 0.85` | tier 1 -> 2, tier 2 -> 4 (LZ4) or 3 | cannot re-promote within one window |
| Demote to storage | cold for `$archive_after_s = 300` and tier-4 pressure `>= 0.85` | tier 4 -> 5 (compressed block) | `$low_watermark: 0.40` to stop |
| Recall (prefetch) | `$spec_predict` expects the page within `K` steps | tier 5/4 -> tier 2/1 | none (near-miss pages stay, Section 16.2) |

Failure semantics: a failed *stage* leaves the source authoritative (no data motion is visible to the program); a failed *commit* (translation conflict, `E8302`) aborts the plan and re-queues it with back-off; a destination fault during stage degrades to the `E8309` L2/L4 containment of Section 9.3 for that plan only.

## 4.6 NUMA, Hugepages & Population Policy

- **NUMA**: `__vmem_numa__` (Phase-0) lists `(node, tier, weight)`; default policy is *first-touch by the owning routine's node*, interleave for arenas larger than `32 GB`, and `bind` for `PageLockedBuffer` (device-local node). `numa_hint(Node)` on an allocation is the typed replacement for `mbind(MPOL_BIND/PREFERRED/INTERLEAVE)`.
- **Hugepages**: `2 MB` pages are the default slab page (`$page_bytes: 2097152`); `1 GB` pages only when requested (`$huge_1g: true`) and available. Splitting a huge page for partial migration is `O(512)` table updates; `$dfrag` re-coalesces (`$coalesce_hugepages: true`). There is no transparent-hugepage *khugepaged* latency tail: coalescing runs on the `$p2` lane only.
- **Population**: `eager` (touch + zero now, for real-time `@realtime` tasks), `lazy` (default; first access faults into `$tc`, which maps a zeroed frame), `on_demand_remote` (HMM/UVM-style: page materialises in the tier of the first accessing device). Lazily populated pages are zero-filled by constant-time `zero_page` (SIMD non-temporal stores); fresh-from-OS zero pages are tracked as zero and never stored in tier 4/5.

## 4.7 Worked Example: Tier-Aware Streaming Pipeline

```vetra
# Stream a large dataset through VRAM with a double buffer; cold shards live in tier 4/5.
# `ShardIndex`, `consume_shard`, `Shard` are application types; the vmem_* calls are Section 17.
$fn:"stream_shards"(&ShardIndex idx, usize shard_bytes) -> Result[uint64, VmemFailure] {
    $own Buffer[uint8] front <- vmem_alloc_exact[uint8](shard_bytes, $tier1_vram, 4096)?;
    $own Buffer[uint8] back  <- vmem_alloc_exact[uint8](shard_bytes, $tier1_vram, 4096)?;
    $var: uint64 processed <- 0u;

    $for (shard in idx.shards()) {
        # Prefetch the NEXT shard into the idle buffer while the current one is consumed (ASYNC).
        $var: $handle[Result[void, VmemFailure]] fetch <- vmem_fill_async(&mut back, shard.next_extent());
        $var: uint64 n <- $await consume_shard(&front, shard)?;     # kernel launch is ASYNC
        processed <- processed + n;
        ($await fetch)?;                 # parks this routine only; no OS thread blocks
        swap(&mut front, &mut back);     # ownership swap, zero copy
    }
    $ret Ok(processed);
}
```

---

# 5. UNIFIED ADDRESSING ACROSS THE 4 CONCURRENCY MODELS (SISE, SIME, MISE, MIME)

Because `$vmem` provides a single, uniform address space across all compute elements, the traditional dichotomy between "host pointers" and "device pointers" is completely abolished.

## 5.1 Universal Pointer Dereferenceability
- Any reference into `$vmem` is directly dereferenceable by CPU cores, GPU vector warps, and storage DMA engines alike.
- In `compact_64` mode (default), references occupy 8 bytes; when scaled to `extended_256` mode via properties, references expand to 32-byte global coordinates with zero syntax changes.
- Eliminates manual pointer marshalling, host-to-device memory copies (`cudaMemcpy`), and address translations.

## 5.2 Concurrency Model Integration

### 5.2.1 SISE (Single Instruction Single Execution)
- Serial real-time execution loops operate on unified `$vmem` addresses with cycle-accurate determinism. Zero translation overhead guarantees minimal latency jitter.

```vetra
$bulk: ($name <- "vmem_sise_loop"; $model <- SISE){
    $pu: {$type: "cpu"; $cores: 1; $threads: 1;};

    $stage: 1 <- $routine:"cycle_exact_step"($ref(&$vmem) mem_ref){
        # Direct zero-overhead dereference in unified memory
        $ret mem_ref.read_sensor();
    };
}
```

### 5.2.2 SIME (Single Instruction Multiple Execution)
- Vector units (AVX-512, ARM SVE2) and GPU warps execute parallel vector loads and stores directly against contiguous `$vmem` slices:
- Hardware memory controllers coalesce accesses across vector lanes with zero address translation penalties.

```vetra
$bulk: ($name <- "vmem_sime_kernel"; $model <- SIME){
    $pu: {$type: "gpu"; $cores: 2048; $threads: 4096;};

    $kernel: $fn:"vector_normalize"($mut_ref(&mut Arr[float32:4096]) vec_ref){
        # All 4096 lanes execute coalesced load across unified $vmem slice
        vec_ref = vec_ref * inv_norm;
    }
}
```

### 5.2.3 MISE (Multiple Instruction Single Execution)
- In triple-modular redundancy fault-tolerant computing, all 3 independent instruction streams operate on the **exact same `$vmem` address** simultaneously:
- Eliminates redundant memory buffers; all 3 streams read from a single shared immutable `$vmem` slice, and the lockstep voting arbiter writes consensus directly to the target `$vmem` location.

```vetra
$bulk: ($name <- "vmem_mise_voter"; $model <- MISE){
    $pu: {$type: "cpu"; $cores: 3; $threads: 3;};
    $target: &actuator_vmem_slot;

    # Triple modular streams reading same unified $vmem slice
    $stream: 1 <- $fn:"calc_1"($ref(&input_vmem)){ $ret input_vmem * 1.01; };
    $stream: 2 <- $fn:"calc_2"($ref(&input_vmem)){ $ret input_vmem + (input_vmem * 0.01); };
    $stream: 3 <- $fn:"calc_3"($ref(&input_vmem)){ $ret input_vmem * gain_factor; };

    $vote: (mode: majority_exact){
        $target <- $consensus_value;
    }
}
```

### 5.2.4 MIME (Multiple Instruction Multiple Execution)
- Distributed handles (`h_ingest`, `h_compute`, `h_egress`) pass ownership of `$vmem` buffers between handles via `$move` semantics with **zero memory copies**:
- Ingest handle reads data directly from NVMe into `$vmem` Tier 1 (VRAM); compute handle processes it directly in place; egress handle commits it to network sockets.
- In `extended_256` mode, handles span across multi-datacenter cluster nodes with direct global address routing.

```vetra
$bulk: ($name <- "vmem_mime_pipeline"; $model <- MIME){
    $pu: {$type: "cpu"; $cores: 4; $handles: ["h_in", "h_out"];};

    $handle: "h_in" <- $async $fn:"ingest_stage"(){
        $own Arr[uint8:65536] packet = read_socket_to_vmem();
        # Ownership moved to output handle with ZERO memory copying
        send_to_handle("h_out", $move(packet));
        ack "h_in";
    };

    $handle: "h_out" <- $async $fn:"egress_stage"($own Arr[uint8:65536] consumed_packet){
        write_vmem_to_storage($move(consumed_packet));
        ack "h_out";
    };
}
```

## 5.3 Memory Visibility, Ordering & Safety Rules per Concurrency Model

| Model | Who may alias a slab | Ordering guarantee | `$vmem` rule that makes it safe | Typical failure it prevents |
| :--- | :--- | :--- | :--- | :--- |
| SISE | one routine | program order | single owner; no sharing | none needed; cycle-exact determinism |
| SIME | lanes of one warp/vector unit read-write *disjoint lane slices* of one `$mut_ref`; read-only broadcast via `$ref` | lock-step within the vector/warp; `bar.sync`/`$barrier` across warps | slice splitting is a compile-time partition (`split_at_mut`, tile views); overlapping lane writes rejected (`ERR_BORROW_DOUBLE_MUT`) | lane write conflicts, uncoalesced hazards |
| MISE | three redundant streams read one immutable `$ref`; only the voter writes | consensus before commit; the voter's single write is the visible effect | `$ref` is immutable for the whole vote window; the voter holds the only `$mut_ref` to the actuator slot | divergent writes to a safety-critical slot, TMR input skew |
| MIME | each handle owns its buffers; transfer by `$move` only | release/acquire at the `$chan_ring` hand-off (`MemoryOrder::Release` on send, `Acquire` on receive) | ownership moves; no shared mutable state, so no locks | data race, double free, use after handoff (`E2104`) |

Execution classes in the four examples above: `$stage`/`$stream` bodies are `COMPUTE`; `$handle: ... <- $async $fn` bodies are `ASYNC`; the voter's commit and the `$chan_ring` hand-off index publication are `SYNC-GATE` only in the sense of one release store (no blocking).

## 5.4 Cross-Device Pointer Rules (CPU / GPU / MPU / DMA)

1. A `$ref`/`$mut_ref` into `$vmem` is valid on every compute unit that the slab's *visibility set* includes; the set defaults to `{CPU}` for tier 2, `{GPU, CPU(cross-fetch)}` for tier 1, `{all}` for tier 3 with `CXL.cache`, `{CPU}` for tier 4/5. `vmem_share(buf, units)` widens it (Section 17.5); widening to a unit that cannot reach the tier is `ERR_VMEM_TIER_UNAVAILABLE`.
2. Cross-fetch (GPU reads CPU DRAM, CPU reads VRAM) is *coherent* where the hardware supports it (NVLink-C2C, CXL.cache, AXI-ACE, PCIe ATS/PRI + HMM) and *software-staged* otherwise: `$tc` stages the touched pages into a tier both units can reach and re-points the translation record; user code never sees the difference except through latency.
3. A kernel launch (`$kernel`) captures its operand borrows for the duration of the launch: the host may not obtain a conflicting borrow until the launch's `$handle` completes (the borrow is attached to the handle, not to a lexical scope).
4. Atomics across units use the weakest common scope: `$atomic[T]` with `MemoryScope::{Cluster, Device, System}` selects `atom.cta/gpu/sys` (PTX) or `AT_*` scoped atomics; system-scope atomics are only valid on tiers with hardware coherence (tier 2 with ATS, tier 3 CXL.cache); otherwise `ERR_VMEM_PROTECTION_CONFLICT`.

> **PENDING CONVENTION (R2-B1-03)**: `MemoryScope::{Cluster, Device, System}` (scoped atomics for `$atomic[T]`) is not defined in `docs/conventions/`; proposed here as an optional second argument of the atomic operations, defaulting to `System` on CPU targets and `Device` in `$kernel` bodies.

---

# 6. TRAFFIC CONTROLLER INTEGRATION & ADDRESS COLLISION ELIMINATION (`$tc`)

## 6.1 Absolute Elimination of Address Collisions & Mismatches
- In conventional heterogeneous systems, address collisions occur when CPU host virtual addresses clash with GPU device virtual addresses or PCIe DMA bus physical addresses.
- In `$vmem`, the entire computing system operates under a single, non-overlapping global virtual address space.
- Address collisions, duplicate physical page mappings, and invalid pointer casts between architectures are mathematically impossible.

## 6.2 Direct Peer-to-Peer (P2P) Memory Routing & Upper 192-Bit Decoding
- The **Traffic Controller** (`$tc`) orchestrates both **data tier movements** across `$vmem` physical tiers (`$tier0_cache` ↔ `$tier1_vram` ↔ `$tier2_dram` ↔ `$tier3_cxl` ↔ `$tier4_zram` ↔ `$tier5_storage`) AND **elastic compute routing (`CPU ↔ GPU`)**:
  - In `extended_256` mode, `$tc` inspects `Bits [255:128]` to identify cluster fabrics, compute affinity (`CPU`/`GPU`/`NPU`), and hardware tiers, routing packets over InfiniBand/RoCEv2 or PCIe P2P without host CPU bounce buffers.
  - In `compact_64` mode, routing is handled within local MMU/DMA channels at wire speed.
  - Under `oom`, `cpufull` (CPU core/L1-L3/RAM saturation), or `gpufull` (GPU VRAM/SM saturation), `$tc` works lock-step with `__stackpointer__`, `__addr_trans_table__`, and `__addr_ref_table__` to throttle, compact, spill cold blocks to ZRAM/NVMe storage, and migrate compute shards across CPU ↔ GPU so **no running task halts due to full usage**.

```vetra
$traffic_controller: ($name <- "vmem_tc_arbiter"){
    $priority_queues: {
        $p0: (weight: 60, preemptive: true);   # Low-latency hot compute / VRAM / L1-L3 cache transactions
        $p1: (weight: 30, preemptive: false);  # Host DRAM / CPU<->GPU elastic compute spillover
        $p2: (weight: 10, preemptive: false);  # Background ZRAM & NVMe storage page-out / prefetch
    };

    $backpressure: {
        $high_watermark: 0.85;                # 85% mem / cpufull / gpufull saturation triggers elastic route
        $low_watermark: 0.40;
        $action: reroute;                     # Elastic CPU<->GPU + RAM/VRAM<->Storage movement before throttle/pause
    };
}
```

## 6.3 Priority Lanes, Routes & Congestion Rules

| Lane | Weight (default) | Preemptive | Carries | Admission rule | Exec class |
| :-: | :-: | :-: | :--- | :--- | :--- |
| `$p0` | 60 | yes | hot compute traffic: tier 0/1 transactions, `$latch`/`$rob`, kernel operand staging | always admitted up to `$p0_burst_bytes`; may preempt `$p1`/`$p2` DMA at 4 KB granularity | `ASYNC` |
| `$p1` | 30 | no | tier 2 <-> tier 1 elastic CPU/GPU spill, anti-`cpufull` bursts, prefetch of the next layer | admitted while lane utilisation `< $high_watermark` | `ASYNC` |
| `$p2` | 10 | no | background: tier 4/5 page-out, dedup scans, rotation, checkpoint writes, `$dfrag` | token bucket capped at `$bg_bw_cap_pct` (default `15 %`) of the slowest link; cool-down `$anti_thrash_cooldown_us` | `ASYNC` |

| Route | Hardware path | Used when |
| :--- | :--- | :--- |
| intra-device | cache hierarchy / SM shared memory | `compact_64`, same unit |
| CPU <-> GPU | NVLink-C2C / PCIe P2P + ATS (coherent) or `copy_engine` (staged) | tier 1 <-> tier 2 |
| device <-> device | NVLink / Infinity Fabric / PCIe P2P BAR | tier 1 of two GPUs |
| host <-> pool | CXL.mem load/store | tier 3 |
| node <-> node | RoCEv2 / InfiniBand RDMA read/write into a registered region | `extended_256`, fabric tier 3 |
| storage staging | NVMe `O_DIRECT` / io_uring / GPUDirect-Storage class | tier 4/5 <-> 2/1 |

Congestion control: `$tc` runs a per-link credit scheme (credits = in-flight bytes / link BDP). When `$high_watermark (0.85)` is crossed the action `reroute` moves *compute* before it throttles *data*; `throttle` is the fallback and only ever delays `$p1`/`$p2`. Lane starvation is bounded: a lane waits at most `3 x` its weighted share window (`weighted deficit round robin`, DWRR, quantum = lane weight x 4 KB).

---

# 7. PRECISE GENERATIONAL GARBAGE COLLECTOR & HEAP COMPACTION (`$gc`, `$dfrag`)

For cyclic data structures and shared graph nodes where single ownership cannot be determined at compile time, the engine provides a precise generational Garbage Collector (`$gc`) coupled with memory compaction (`$dfrag`).

## 7.1 Hybrid Reclamation Architecture
- **Compile-Time RAII / Borrow-Checker**: Reclaims >90% of allocations immediately at scope termination with zero GC runtime overhead.
- **Precise Generational GC**: Scans only designated dynamic shared arenas (`$shared`) using exact stack map safe-point roots.
  - Generational division: Young Generation (Nursery) and Tenured Generation (Old Arena).
  - Safe-point polling at loop headers and pipeline boundaries.

## 7.2 Heap Compaction & Defragmentation ($dfrag)
- **Elimination of Fragmentation**: As dynamic allocations are freed, memory arenas can suffer from external fragmentation.
- The `$dfrag` engine compacts live objects into contiguous blocks:
  1. Identifies live objects surviving GC sweeps.
  2. Relocates live objects contiguously at the base of the `$vmem` arena.
  3. Updates all `$vmem` reference pointers via forwarding tables (updating 8-byte pointers in `compact_64` mode and 32-byte descriptors in `extended_256` mode).
  4. Releases completely vacated 2 MB and 1 GB hugepages back to the OS or storage pool.

```vetra
# Triggering memory defragmentation and compaction
$dfrag: ($target_arena <- $vmem.$tier2_dram){
    $compact_threshold: 0.25;         # compacts when fragmentation exceeds 25%
    $coalesce_hugepages: true;       # merges free pages into 2 MB / 1 GB hugepages
}
```

## 7.3 Collector Design: Generations, Barriers, Safepoints & Pause Budget

| Parameter | Default | Range | Meaning |
| :--- | :--- | :--- | :--- |
| `$gc_young_bytes` | `min(64 MB, 1/16 of $tier2_dram heap)` | `1 MB`-`4 GB` | nursery size per `$shared` arena; bump-allocated, copying (semispace Cheney with survivor aging) |
| `$gc_tenure_age` | `2` survivals | `1`-`15` | survivals before promotion to the old arena |
| `$gc_old_policy` | `concurrent_mark_compact` | `mark_sweep`, `concurrent_mark_compact`, `region_evacuate` | old-generation algorithm (non-moving sweep, or concurrent mark + `$dfrag` evacuation) |
| `$gc_pause_target_us` | `200` | `50`-`10,000` | soft stop-time target for the *synchronous part* of a cycle (root scan hand-off + final remark) |
| `$gc_card_bytes` | `512` | `128`-`4096` | card granule for the old->young remembered set |
| `$gc_threads` | `max(1, cores/8)` | `1`-`64` | concurrent worker routines on the `$p2` lane |
| `$gc_trigger_occupancy` | `0.70` | `0.30`-`0.95` | old-gen occupancy that starts a concurrent cycle |

1. **Roots** are exact: stack maps emitted per safepoint (loop headers, calls, `$await`/`$yield` points), register maps for `$nano_routine` frames, `$micro_frame` slabs (the frame layout is a `$struct`, so its pointer fields are known), global `$static` tables and `$tny-ptr`-indexed arenas (indices are scanned through the arena base). No conservative scanning exists; an ambiguous word is a compiler bug, not a runtime heuristic.
2. **Barriers**: stores of an old->young pointer take a *card-marking post-write barrier* (one shifted byte store, `COMPUTE`); concurrent marking uses a *snapshot-at-the-beginning (SATB) pre-write barrier* active only while a cycle is marking (`~1-3 %` mutator overhead during marking, `0` otherwise). Load barriers are not used: `$dfrag` relocation is hidden behind `__addr_trans_table__` (Section 8), so a moved object is reached through the translation record instead of a self-healing load barrier.
3. **Safepoints**: polled at loop back-edges (one load + predictable branch of a per-routine `safepoint_flag` word in `$tier0_cache`) and calls; a routine blocked in an `$await` is already at a safepoint. Reaching a safepoint is `ASYNC`: the collector posts a request and continues; only the *handshake* that publishes a routine's root set is a `SYNC-GATE` of `O(roots)`.
4. **Pause budget**: stop-the-world is **zero** for ownership frees and for `$dfrag` relocation; the only synchronous pieces are the per-routine root hand-off (`<= $gc_pause_target_us` summed over a cycle) and the final epoch flip of the translation table (a single atomic commit). Everything else - marking, sweeping, evacuation, forwarding-table update - is concurrent.
5. **Finalization**: `$drop` runs deterministically for owned values; GC-managed (`$shared`) objects with a `$drop` get *resurrection-free* finalization on a dedicated `$p2` finalizer routine, in dependency order of the finalizer graph (a finalizer may not resurrect its object; attempting it is `ERR_VMEM_POLICY_VIOLATION`). `Weak[T]` upgrade returns `None` once the strong set is empty and the weak slot was cleared by the cycle (clear-before-finalize).
6. **Large objects** (`> 1 MB`) are allocated directly in the old arena in dedicated page runs; they are never copied by the nursery collector and are evacuated only by `$dfrag` when a whole run becomes sparse.

```vetra
# Tune the collector for a latency-critical service: small nursery, aggressive concurrent cycles.
$gc: ($name <- "svc_gc"){
    $young_bytes: 33554432;            # 32 MB nursery
    $tenure_age: 2;
    $old_policy: concurrent_mark_compact;
    $pause_target_us: 100;
    $trigger_occupancy: 0.60;
    $threads: 2;
}

# Cyclic graph of $shared nodes: ownership cannot free it, the collector must.
$struct: Node {
    $shared Option[Weak[Node]] parent;
    $list[$shared Node] children;
}

$test: "collector_reclaims_shared_cycle" {
    {
        $var: $shared Node a <- $shared Node { parent <- None, children <- $list:new() };
        $var: $shared Node b <- $shared Node { parent <- Some(Shared::downgrade(&a)), children <- $list:new() };
        a.children.push(b.clone());            # strong a -> b, weak b -> a: no leak, but
        b.children.push(a.clone());            # a strong b -> a closes a real cycle
    }                                          # both roots die here; only the cycle remains
    $var: GcStats st <- $await gc;             # ASYNC; parks only this test routine
    assert(st.bytes_reclaimed > 0);
}
```

> **PENDING CONVENTION (R2-B1-04)**: the declarative `$gc: (...)` tuning block (keys `$young_bytes`, `$tenure_age`, `$old_policy`, `$pause_target_us`, `$trigger_occupancy`, `$threads`) and the `GcStats` field names (`bytes_reclaimed`, `cycles`) are proposed here by analogy with the existing `$dfrag: (...)` block; the conventions define only the statement forms `gc` / `dfrag` and the handle types `$handle[GcStats]` / `$handle[DfragStats]` ([`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) Section 8.5).

## 7.4 Collector Comparison & Migration Table

| Concern | Java (G1 / ZGC / Shenandoah) | Go GC | CPython (`gc`, refcount) | Rust | C/C++ | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Primary reclamation | tracing GC for everything | tracing GC for everything | refcount + cycle collector | ownership / `Drop` | manual / RAII | **ownership first (> 90 % of frees)**, GC only for `$shared` cyclic graphs |
| Generational | G1/ZGC-gen yes | no (non-generational) | 3 generations (cycle detector only) | n/a | n/a | yes (nursery + old) |
| Compaction | G1 region evacuation, ZGC/Shenandoah concurrent relocation with load barriers | no compaction | no | no | none | concurrent `$dfrag` through address translation (no load barrier) |
| Pause target | G1 `-XX:MaxGCPauseMillis`, ZGC `< 1 ms` | `~100-500 us` | `stop-the-world` cycle detector | none | none | `$gc_pause_target_us` (root hand-off only) |
| Weak refs / finalizers | `WeakReference`, `Cleaner`, finalizers (deprecated) | `runtime.SetFinalizer`, weak pointers | `weakref`, `__del__` | `Weak`, `Drop` | destructors | `Weak[T]`, deterministic `$drop`, resurrection-free finalizer routine |
| Manual control | `System.gc()`, flags | `runtime.GC()`, `GOGC` | `gc.collect()`, `gc.freeze()` | n/a | n/a | statement forms `gc;` / `gc(pool);` (return `$handle[GcStats]`) and the `$gc` tuning block |
| Memory limit | `-Xmx`, containers aware | `GOMEMLIMIT` | n/a | allocator limits | `ulimit -v` / cgroup | `$memory_limit_mb` on `$process`, per-tenant tier quota |

---

# 8. `__stackpointer__`, TRANSLATION/REFERENCE TABLES & THE COMPACTION FSM

## 8.1 `__stackpointer__` Invariant Logical `$vmem` + Elastic Backend Movement (`CPU ↔ GPU` & `RAM/VRAM ↔ Storage`)
While Vetra's **`$vmem` logical global unified memory array** and program addresses remain **100% invariant** to user code and DL/concurrent kernels, **`__stackpointer__`** continuously drives both **backend memory movement** and **backend compute migration** under [`$tc`](execution-engine.md) arbitration across CPU/GPU caches (`$tier0_cache`), GPU VRAM (`$tier1_vram`), Host DDR5 RAM (`$tier2_dram`), CXL (`$tier3_cxl`), storage-converted ZRAM (`$tier4_zram`), and NVMe Storage (`$tier5_storage`):

| Logical Plane (`$vmem` Invariant) | Physical Backend Action Driven by `__stackpointer__` + `$tc` | Workload Trigger |
| :--- | :--- | :--- |
| Same logical `$arr`/`$param`/`$preg` coordinates | **1. Flush & Contiguous Compaction**: Immediately flush finished variables/containers (`$zero_on_free`) and slide active surviving & new variables into contiguous lower offsets (`$dfrag`). | Scope exit, `$gc` sweep, fragmentation $> 25\%$ |
| Same logical tensor / KV-cache handle | **2. Anti-`gpufull` Spill & GPU→CPU Reroute**: Stream cold model weights, optimizer moments (`$preg`), activations, and paged KV caches `$tier1_vram -> $tier2_dram / $tier4_zram / $tier5_storage`; offload overflowing matrix/expert/inference micro-batches onto CPU AVX-512/AMX `MIME` lanes. | Heavy-parameter LLM/MoE training or long-context inference (`gpufull >= 0.85`) |
| Same logical `$routine` / `$buf` queue coordinate | **3. Anti-`cpufull` Spill & CPU→GPU Burst**: Compact live task containers, stream dormant worker states/queues to `$tier4_zram / $tier5_storage`, and burst data-parallel / SIMD compute slices onto free GPU `SIME` warps with `$tc` shaping. | High-traffic concurrent/parallel requests (`cpufull >= 0.85`) |
| Same logical `$vmem` address read/write | **4. Predictive Storage↔RAM/VRAM Recall**: Ahead of the next Transformer layer, backward VJP block, or awakened `$routine`, prefetch pages from `$tier5_storage / $tier4_zram -> $tier2_dram / $tier1_vram` without blocking the task. | Hysteresis recovery (`<= 0.40`) or next-layer prefetch |

```text
LOGICAL $vmem VIEW (100% UNCHANGED TO USER PROGRAM / DL KERNELS):
[ Handle A @ 0x0010 | Handle B @ 0x2000 | Handle C @ 0x8000 ]  <-- Addresses NEVER break or drift
         |                   |                   |
  =====  __addr_trans_table__  +  __addr_ref_table__ (Atomic Lock-Step Remap + Epoch Check)  =====
         v                   v                   v
PHYSICAL BACKEND (MOVED BY __stackpointer__ + $tc TO PREVENT OOM / CPUFULL / GPUFULL HALT):
- Compute Nodes : GPU SM/Warp <==== $tc Elastic Compute Route ====> CPU Core (AVX-512 / AMX)
- Memory Tiers  : [Live A + B Contiguous in VRAM/DRAM] <==> [ZRAM / NVMe Storage ($tier5_storage)]
```

## 8.2 `__addr_trans_table__` & `__addr_ref_table__` Coherent Relocation & Illegal-Access Blocking
Because live variables, containers, model shards, and compute kernels physically relocate between CPU/GPU and Cache/VRAM/RAM/ZRAM/Storage during execution while `$vmem` logical addresses stay constant, Vetra enforces hardware-assisted reference integrity through two closed Phase-0 engine tables (never addressable inside user `$fn`/`$cls` — exposed read-only via [`$std::memops::vmem`](../std/core/std-memory-ops-and-casting-library.md)):

| Phase-0 Engine Table | Tracked Record Tuple | Exact Runtime Guarantee |
| :--- | :--- | :--- |
| **`__addr_trans_table__`** *(Address Translation Table)* | `(handle_id, logical_vaddr, phys_ptr, byte_len, phys_tier, compute_node, coherence_domain, epoch_gen, flags)` | Maps the **invariant logical `$vmem` address** to the live physical address (`CPU`/`GPU`/`MPU`/`NPU` + `$tier0_cache..$tier5_storage`) across compaction, barrier-free `GPU↔CPU↔MPU` cross-fetch (`MESI`/`CXL.cache`/`NVLink-C2C`/`HMM`), compute swaps, and storage spills (`CLWB` + [`$std::interrupts`](../std/systems/std-interrupts-library.md) TLB shootdown IPI). |
| **`__addr_ref_table__`** *(Address Reference Table)* | `(ref_slot_id, referent_id, ref_site_addr, borrow_kind, compute_affinity, coherence_domain, epoch_gen, valid_bit)` | Registers every active `&`, `&mut`, `$ref`, `$tny-ptr`, tensor slice, cross-device `CPU↔GPU↔MPU` pointer, container cursor, and closure capture. Atomically backpatches pointers during relocation AND **invalidates (`valid_bit <- 0`, `epoch_gen += 1`) refs to flushed objects**. |

- **Zero Forbidden / Cross-Object Corruption**: If buggy FFI code, a deferred callback, or a stale handle attempts to dereference a flushed address—or reads an operand mid-flight after CPU↔GPU / Storage migration—the epoch/reference check verifies `ref.epoch_gen == trans.epoch_gen`, `valid_bit == 1`, and matching MPK/MTE keys, trapping any mismatch (`StaleAddrRefError` `E8301` / `IllegalRelocatedAccessError` `E8302`).
## 8.3 Compaction, Elastic Routing & Address Translation State Machine (`vmem_compaction_reloc_fsm`)

```vetra
$struct: $state_cmp_idle                 { $id: 0;  $name: "CMP_IDLE_CONTIGUOUS"; $sp_offset: uint64; }
$struct: $state_cmp_flushing_dead        { $id: 1;  $name: "CMP_FLUSHING_COMPLETED_VARS"; $reclaimed_bytes: uint64; }
$struct: $state_cmp_sliding_live         { $id: 2;  $name: "CMP_SLIDING_SURVIVING_DATA"; $moved_bytes: uint64; }
$struct: $state_cmp_storage_stream       { $id: 3;  $name: "CMP_STREAMING_RAM_VRAM_STORAGE"; $spilled_bytes: uint64; }
$struct: $state_cmp_compute_reroute      { $id: 4;  $name: "CMP_REROUTING_CPU_GPU_COMPUTE"; $rerouted_tasks: uint32; }
$struct: $state_cmp_got_rekey_rotate     { $id: 5;  $name: "CMP_ROTATING_VETRAGOT_OFFSETS"; $got_epoch: uint64; }
$struct: $state_cmp_got_dedup_delta_cow  { $id: 6;  $name: "CMP_GOT_DEDUP_DELTA_COW"; $origin_slot: uint64; $delta_bytes: uint32; $cow_promoted: bool; }
$struct: $state_cmp_async_shadow_stage   { $id: 7;  $name: "CMP_ASYNC_SHADOW_PRESTAGE"; $shadow_slot: uint64; $bg_bw_pct: uint8; }
$struct: $state_cmp_backpatch_refs       { $id: 8;  $name: "CMP_BACKPATCHING_ADDR_REF_TABLE"; $refs_updated: uint32; }
$struct: $state_cmp_commit_trans         { $id: 9;  $name: "CMP_COMMITTED_TRANS_EPOCH"; $epoch_gen: uint64; }
$struct: $state_cmp_illegal_trapped       { $id: 10; $name: "CMP_STALE_OR_ILLEGAL_ACCESS_TRAP"; $err_code: uint32; }
$struct: $state_cmp_catastrophic_fallback  { $id: 11; $name: "CMP_CATASTROPHIC_FALLBACK_SURVIVE"; $fallback_level: uint8; $wal_flushed: bool; }
$struct: $state_cmp_clone_spawn_shard      { $id: 12; $name: "CMP_ASYNC_EXPONENTIAL_CLONE_SPAWN"; $active_clones: uint32; $shard_bits: uint8; }
$struct: $state_cmp_clone_drain_despawn    { $id: 13; $name: "CMP_ASYNC_MIN_TRAFFIC_CLONE_DESPAWN"; $drained_entries: uint64; $remaining_clones: uint32; }
$struct: $state_cmp_ecc_failover_repair    { $id: 14; $name: "CMP_ECC_FAILOVER_RECONSTRUCT"; $retired_pages: uint32; $reconstructed_blocks: uint64; }
$struct: $state_cmp_periodic_hw_ckpt       { $id: 15; $name: "CMP_PERIODIC_AEAD_HOT_CKPT"; $ping_pong_slot: uint8; $compressed_bytes: uint64; }

$stmac: ($name <- "vmem_compaction_reloc_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_cmp_idle;

    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_flushing_dead, $guard <- (var_usage_completed == true || oom_pressure_high == true || cpufull_high == true || gpufull_high == true)) {
        $current_state <- &$state_cmp_flushing_dead;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_async_shadow_stage, $guard <- (bg_shadow_prestage_ready == true)) {
        $current_state <- &$state_cmp_async_shadow_stage;
    }
    $transition: ($from <- &$state_cmp_async_shadow_stage, $to <- &$state_cmp_got_rekey_rotate, $guard <- (got_periodic_timer_fired == true)) {
        $current_state <- &$state_cmp_got_rekey_rotate;
    }
    $transition: ($from <- &$state_cmp_async_shadow_stage, $to <- &$state_cmp_got_dedup_delta_cow, $guard <- (shared_origin_write_or_redelta == true)) {
        $current_state <- &$state_cmp_got_dedup_delta_cow;
    }
    $transition: ($from <- &$state_cmp_async_shadow_stage, $to <- &$state_cmp_catastrophic_fallback, $guard <- (shadow_build_failed_or_pool_empty == true)) {
        $current_state <- &$state_cmp_catastrophic_fallback;
    }
    $transition: ($from <- &$state_cmp_flushing_dead, $to <- &$state_cmp_sliding_live, $guard <- (live_gaps_detected == true)) {
        $current_state <- &$state_cmp_sliding_live;
    }
    $transition: ($from <- &$state_cmp_sliding_live, $to <- &$state_cmp_storage_stream, $guard <- (tier_headroom_low == true)) {
        $current_state <- &$state_cmp_storage_stream;
    }
    $transition: ($from <- &$state_cmp_storage_stream, $to <- &$state_cmp_compute_reroute, $guard <- (cpufull_or_gpufull == true)) {
        $current_state <- &$state_cmp_compute_reroute;
    }
    $transition: ($from <- &$state_cmp_sliding_live, $to <- &$state_cmp_backpatch_refs, $guard <- (contiguous_slide_ok == true && compute_or_tier_spill_not_needed == true)) {
        $current_state <- &$state_cmp_backpatch_refs;
    }
    $transition: ($from <- &$state_cmp_storage_stream, $to <- &$state_cmp_backpatch_refs, $guard <- (tier_spill_done == true && cpufull_or_gpufull == false)) {
        $current_state <- &$state_cmp_backpatch_refs;
    }
    $transition: ($from <- &$state_cmp_compute_reroute, $to <- &$state_cmp_backpatch_refs, $guard <- (compute_handoff_ready == true)) {
        $current_state <- &$state_cmp_backpatch_refs;
    }
    $transition: ($from <- &$state_cmp_got_rekey_rotate, $to <- &$state_cmp_backpatch_refs, $guard <- (got_offsets_rerandomized == true)) {
        $current_state <- &$state_cmp_backpatch_refs;
    }
    $transition: ($from <- &$state_cmp_got_dedup_delta_cow, $to <- &$state_cmp_backpatch_refs, $guard <- (cow_or_redelta_committed == true)) {
        $current_state <- &$state_cmp_backpatch_refs;
    }
    $transition: ($from <- &$state_cmp_backpatch_refs, $to <- &$state_cmp_commit_trans, $guard <- (all_refs_updated == true)) {
        $current_state <- &$state_cmp_commit_trans;
    }
    $transition: ($from <- &$state_cmp_commit_trans, $to <- &$state_cmp_idle, $guard <- (epoch_barrier_cleared == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_catastrophic_fallback, $to <- &$state_cmp_idle, $guard <- (fallback_contained_ok == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_catastrophic_fallback, $guard <- (ring_overflow_or_hw_link_drop == true)) {
        $current_state <- &$state_cmp_catastrophic_fallback;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_clone_spawn_shard, $guard <- (exp_traffic_burst_detected == true && clone_count < clone_max_per_host)) {
        $current_state <- &$state_cmp_clone_spawn_shard;
    }
    $transition: ($from <- &$state_cmp_clone_spawn_shard, $to <- &$state_cmp_idle, $guard <- (ebr_shard_flip_done == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_clone_spawn_shard, $to <- &$state_cmp_catastrophic_fallback, $guard <- (clone_pool_exhausted_or_fault == true)) {
        $current_state <- &$state_cmp_catastrophic_fallback;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_clone_drain_despawn, $guard <- (solo_load_cooldown_elapsed == true && clone_count > 1)) {
        $current_state <- &$state_cmp_clone_drain_despawn;
    }
    $transition: ($from <- &$state_cmp_clone_drain_despawn, $to <- &$state_cmp_idle, $guard <- (clone_ring_drained_zero_drop == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_ecc_failover_repair, $guard <- (ecc_ce_retire_or_due_trap == true)) {
        $current_state <- &$state_cmp_ecc_failover_repair;
    }
    $transition: ($from <- &$state_cmp_ecc_failover_repair, $to <- &$state_cmp_idle, $guard <- (ecc_page_retired_or_parity_restored == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_periodic_hw_ckpt, $guard <- (ckpt_timer_or_pwr_fail_fired == true)) {
        $current_state <- &$state_cmp_periodic_hw_ckpt;
    }
    $transition: ($from <- &$state_cmp_periodic_hw_ckpt, $to <- &$state_cmp_idle, $guard <- (atomic_slot_superblock_flipped == true)) {
        $current_state <- &$state_cmp_idle;
    }
    $transition: ($from <- &$state_cmp_idle, $to <- &$state_cmp_illegal_trapped, $guard <- (epoch_mismatch_or_stale_ref == true || got_tamper_or_phys_addr == true)) {
        $current_state <- &$state_cmp_illegal_trapped;
    }
}
```

## 8.4 Table Record Layouts, Epoch Protocol & Reader Algorithm

### 8.4.1 Record layouts (Ring-0 sealed; shown for the read-only introspection view of `$std::memops::vmem`)

| Table | Field | Bits | Meaning |
| :--- | :--- | :-: | :--- |
| `__addr_trans_table__` | `handle_id` | 64 | stable identity of the allocation (never reused within a `got_epoch`) |
| | `logical_vaddr` | 64 (`compact_64`) / 256 | invariant `$vmem` address |
| | `phys_ptr` | 64 | sealed physical (or device-virtual) location; never exposed |
| | `byte_len` | 48 | allocation length |
| | `phys_tier` | 3 (+ 1 spare) | `0`-`5` |
| | `compute_node` | 8 | CPU socket / GPU / MPU id owning the frame |
| | `coherence_domain` | 8 | MESI / CXL.cache / NVLink-C2C / none |
| | `epoch_gen` | 64 | bumped on every relocation commit |
| | `flags` | 16 | `PINNED`, `SECRET`, `FROZEN`, `ORIGIN_SHARED`, `DELTA`, `QUARANTINE`, `ZERO`, `MIGRATING` |
| `__addr_ref_table__` | `ref_slot_id` | 64 | slot of the registered reference |
| | `referent_id` | 64 | `handle_id` of the target |
| | `ref_site_addr` | 64 | where the reference value itself lives (for back-patching) |
| | `borrow_kind` | 3 | `OWN`, `SHARED`, `EXCL`, `RAW`, `CURSOR`, `CAPTURE`, `DEVICE` |
| | `compute_affinity` | 8 | unit that holds the reference |
| | `epoch_gen` | 64 | epoch the reference was last validated against |
| | `valid_bit` | 1 | cleared when the referent is flushed |

Both tables are open-addressed hash tables keyed by `handle_id` / `ref_slot_id` (`$slots: 65536` initial, power-of-two growth at load `0.7`), CRC32C-protected rows and TMR-protected headers (Section 10.1). The `ref` table registers references **lazily**: a reference is entered only when the object it points to becomes *relocatable and shared* (cross-routine, cross-unit, or stored in a container). Local, statically owned borrows that cannot outlive a safepoint are not registered, so the common case costs nothing.

### 8.4.2 Relocation commit protocol (per object, wait-free for readers)

1. **Stage**: copy bytes to the destination; the source stays valid; the record's `MIGRATING` flag is set (readers keep using `phys_ptr`).
2. **Freeze writers** (only for objects with an active `$mut_ref` and dirty pages): mark the destination dirty-tracked; residual copy rounds (Section 4.5).
3. **Publish**: write the new `phys_ptr`/`phys_tier`/`compute_node`, then `epoch_gen += 1` with a single release store (`SYNC-GATE`: this *is* the table commit).
4. **Back-patch**: walk `__addr_ref_table__` rows of the `referent_id` and update `ref_site_addr` values that embed physical hints (only needed for `RAW`/device-side references; logical references need none).
5. **Invalidate**: TLB shootdown (`invlpg` + IPI batch on x86-64, `tlbi` + `dsb ish` on ARM64, device ATC invalidate for GPU/MPU), then EBR grace period.
6. **Retire**: after all routines have passed a quiescent point, the old frame returns to its tier pool (and is zeroized if `$zero_on_free`).

**Reader**: a dereference loads `(phys_ptr, epoch_gen)` twice around the access on the *slow path* (seqlock-style); the fast path is the hardware TLB hit and needs no table access because step 5 invalidates every stale translation before step 6. A reader that observes `epoch_gen` change mid-access retries once, then falls into the sync trap (`StaleAddrRefError` `E8301` if the reference itself was invalidated, `IllegalRelocatedAccessError` `E8302` if an operand was read mid-flight outside the protocol).

### 8.4.3 Invariants

| ID | Invariant | Enforced by |
| :-: | :--- | :--- |
| I1 | A logical address never changes during the life of a handle | no API exposes `logical_vaddr` mutation |
| I2 | At most one authoritative physical location per handle at any instant | commit is a single store |
| I3 | No pinned handle is relocated | pin refcount `> 0` -> planner skips; request -> `ERR_VMEM_PINNED_RELOCATION` |
| I4 | A freed handle's `valid_bit` is cleared before its frame is reused | free path ordering + EBR |
| I5 | `epoch_gen` is monotonic per handle | single writer (`$vetra_host_ctrl` mover) |
| I6 | A secret-flagged handle is never staged through tier 4/5 or deduplicated | planner filter |
| I7 | Relocation never changes `Origin`/`Delta` semantics observable by code | CoW rules of Section 9.2 |

```vetra
# Read-only introspection through the std-memops bridge (never touches the sealed tables directly).
# AddrTransEntry / vmem_translate_addr are defined in std-memory-ops-and-casting-library.md Section 5.
$fn:"describe_slab"(uint64 logical_vaddr) -> Result[str, AnyError] {
    $var: AddrTransEntry e <- vmem_translate_addr(logical_vaddr)?;   # sanitized copy: tier, epoch, state only
    $ret Ok(format("tier={} epoch={} state={}", e.tier_id, e.epoch_gen, e.state));
}
```

---

# 9. SEALED `__vetragot__`, DEDUPLICATION, ASYNC CONTROL PLANE & HOST SINGLETON

## 9.1 Sealed `__vetragot__` *(Vetra Global Offset Table)* & Periodic CSPRNG Offset Rotation
Every pointer and address dereference in Vetra operates **strictly over `$vmem` logical coordinates**—direct or indirect access to physical RAM, CPU caches, GPU VRAM, CXL, or NVMe Storage addresses is completely blocked:
1. **Ring-0 / MPK Sealed `__vetragot__` (`vetragot` = 8 chars, Phase-0 Engine-Only)**: `__vetragot__` is the sole internal linkage table mapping logical `$vmem` handles to hidden physical backend offsets across `__addr_trans_table__` + `__addr_ref_table__`. It resides in enclave/Ring-0-locked pages (`PROT_NONE`, `PKRU=0` to user code); any attempt by `$fn`, `$cls`, FFI, reflection, or inline asm to inspect, dereference, scan, or modify `__vetragot__` fails at compile time (`E0801..E0803`, `E0808`) or traps immediately (`ForbiddenVetraGotAccessError` `E8306`).
2. **Physical Address Forgery & Leak Prevention**: Trying to fabricate, cast, or dereference a raw physical DDR5/VRAM/Cache/Storage pointer outside `$vmem` traps immediately via `#PF`/`#GP` (`$std::interrupts`) into `ForbiddenPhysicalAddressError` (`E8307`).
3. **Periodic Stochastic CSPRNG Offset Re-Randomization (Moving-Target ASLR)**: Every `$rekey_interval_ms` (jittered by `$csprng_jitter_us`), the hardware CSPRNG rotates all internal physical linking offsets inside `__vetragot__`, scrubs superseded slots, increments `got_epoch`, and updates `__addr_trans_table__` + `__addr_ref_table__` lock-step behind an EBR barrier. Valid user `$vmem` handles stay 100% seamless, while any attacker-harvested/cached old offset immediately expires (`GotEpochExpiredError` `E8308`), neutralizing ROP/JOP, heap spray, and cross-device ASLR bypasses.

## 9.2 Canonical `Origin` Deduplication & `±Delta` Compression via `__vetragot__` (Zero-Alias Mutation)
Across variables, containers (`$arr`, `$buf`, `$list`, `$dict`, `$struct`, `$reg`), types, and DL tensors (`$param`, `$preg`, `$pbuf`), identical or near-identical values keep **completely independent logical `$vmem` coordinates**, while **`__vetragot__`** eliminates redundant physical storage across `$tier0_cache` (CPU/GPU cache), `$tier1_vram` (GPU HBM3), `$tier2_dram` (Host DDR5), `$tier3_cxl`, `$tier4_zram`, and `$tier5_storage` (NVMe):

```text
LOGICAL $vmem ARRAY (Independent Per-Variable / Per-Container / Per-Type Coordinates):
  $arr A @ 0x1000 == [1000, 2000, 3000]
  $buf B @ 0x4000 == [1000, 2000, 3000]    (Exact duplicate across container & type)
  $arr C @ 0x7000 == [1000, 2005, 2997]    (Similar: diff is idx1:+5, idx2:-3)
         |                  |                  |
  ======= __vetragot__ Linker (Origin Slot + Delta Mode + +-Delta Ref + Refcount + got_epoch) =======
         |                  |                  |
         v                  v                  v
PHYSICAL BACKEND (CPU/GPU Cache + RAM + GPU VRAM + CXL + ZRAM + NVMe Storage):
  Canonical Origin #1 (refcount=3) : [1000, 2000, 3000]   <-- Stored ONCE physically!
  Compact +-Delta Slot (for C)     : { +5 @ 1, -3 @ 2 }   <-- Tiny residual; independent CoW on write!
```

1. **Read Semantics (`Origin ± Delta` Reconstruction)**:
   - On `ExactOriginRef` (`delta = 0`), reads fetch directly from the single canonical `Origin` block across CPU/GPU/MPU without duplicating memory.
   - On `SignedNumericDelta` or `SparsePatchDelta`, hardware/JIT reconstructs `canonical_origin ± delta` directly into active registers on load (`$borrow_checker` sees independent logical ownership—zero observable difference to code).
2. **Zero-Alias Mutation & Copy-on-Write (`CoW` / Re-Delta Rules)**: When any variable or container at logical address $V$ changes value, `__vetragot__` updates linkage atomically in `$state_cmp_got_dedup_delta_cow` so sibling variables/containers are **never** altered:
   - **In-Threshold Re-Delta**: Computes `new_delta = new_val - origin`; updates only `$V`'s small `±delta` slot in-place when $|\Delta| \le \text{delta\_threshold\_ratio}$.
   - **Shared-Origin CoW Re-Anchor (`origin_refcount > 1`)**: Forks/promotes a clean writable origin (or re-anchors siblings to a replica) before mutating `$V`, leaving all sibling containers untouched.
   - **Convergent Match**: If `$V`'s new value matches another existing physical `Origin`, `__vetragot__` re-links `$V` (`delta = 0`) to that canonical slot and decrements/reclaims the old slot via `__stackpointer__`.
   - **Divergent Standalone Promotion**: If the delta grows larger than `$delta_threshold_ratio`, promotes `$V` cleanly to `StandaloneUnique` (or seeds a new `Origin` cluster).

## 9.3 Asynchronous Zero-STW Ring-0 Control Plane, Anti-Thrash Stability & L1–L5 Catastrophic Crash Fallback
To deliver both **hyperfast bare-metal speed** and **unbreakable survival under catastrophic faults**, all `$vmem`, Ring-0 `__vetragot__`, `__stackpointer__`, `Origin ± delta`, and `CPU + GPU + MPU` operations split into a `< 1 ns` hardware fast-path plus an asynchronous background plane with a 5-level survival ladder:
1. **Zero-Syscall Hardware Fast-Path (`< 1 ns`) & Async `$chan_ring` / `io_uring` SQPOLL**: Normal `$vmem` reads/writes resolve via L1 TLB + `PKRU`/MPAM + inline L1 shadow `got_epoch` checks with zero `SYSCALL` or Stop-The-World (`STW`) pauses; hardware Ring-0 traps fire **only** on real security faults (`E8306`–`E8308`). Mutations, dedup scans, compaction, and tier spills communicate over cache-padded wait-free `$chan_ring` rings and `io_uring` `SQPOLL` DMA queues.
2. **Double-Buffered Shadow `__vetragot__` Flip & Pre-Staged CoW Pool**: CSPRNG offset rotation builds `got_epoch + 1` in shadow pages asynchronously, flips in 1 cycle via atomic EBR pointer exchange (`LOCK CMPXCHG16B`), coalesces SMP TLB IPIs, and maintains a `pre_staged_cow_pool` so writes never block on allocation.
3. **Anti-Thrash Hysteresis & `$p0` Bandwidth Shielding**: Background `$p2` daemons respect `$high_watermark: 0.85` / `$low_watermark: 0.40`, `$anti_thrash_cooldown_us: 250`, and `$bg_bw_cap_pct: 15`, guaranteeing zero compute starvation or ping-pong thrashing.
4. **5-Level Catastrophic Crash Fallback Ladder (`L1`–`L5`, Zero Total Crash)**:
   - **L1 (`$chan_ring` Full / Async Stall)**: Drain overflowing slots inline on spare `$p1` CPU cores while shedding `$p2` dedup/rotation scans (`bg_bw -> 0%`).
   - **L2 (`pre_staged_cow_pool` Empty / `±Delta` Fault)**: Bypass `±delta`/dedup compression immediately into unshared standalone emergency pages in `$tier2_dram` / `$tier4_zram` / `$tier5_storage`, preserving all shared `Origin` siblings safely.
   - **L3 (`Shadow __vetragot__` Flip Abort / CSPRNG Timeout)**: Atomic rollback keeps the verified active `got_epoch` live with zero downtime (`shadow_rollback_on_abort: true`) and quarantines only faulty domains (`E8306`–`E8308`).
   - **L4 (`GPU Hang / TDR / MPU or CXL/NVLink Drop`)**: Freeze only the faulted accelerator queue, keep logical `$vmem` handles invariant, and seamlessly drain remaining compute on surviving CPU cores (+ healthy MPUs) from mirrored `$tier2_dram` / `$tier5_storage` state.
   - **L5 (`#DF` / `#MC` / `DualSaturation` Emergency Journal)**: Dedicated `IST1` interrupt stack (`$std::interrupts`) commits an epoch-consistent `$vmem` WAL to `$tier5_storage`, contains the fault into recoverable `CatastrophicVmemFallbackError` (`E8309`) instead of silent panic/`SIGSEGV`, and supports instant resume.

## 9.4 Host/VPS Singleton Controller, Multi-Task Collision Elimination & Asynchronous Exponential Clone Spawn/Despawn
To keep every `.vtra` execution on a machine/VPS collision-free while scaling elastically from tiny scripts to extreme exponential traffic spikes:
1. **System / VPS-Wide Singleton Backend Controller (`$vetra_host_ctrl`)**: A single host-wide Ring-0 lease + supervisor daemon owns **one unified `$vmem` array** across all `.vtra` files and processes on the VPS (`$host_vmem_singleton: true`). Each task attaches via a unique 256-bit `task_namespace_id` + `PKRU`/`PKEY` domain so concurrent jobs never collide on logical addresses, HBM3/DDR5/NVMe allocations, or device queues (`E8310` split-brain blocked). Shared immutable/CoW objects across *different* `.vtra` files still deduplicate to 1 physical `Origin` + per-task `±delta` under strict tenant ACL isolation.
2. **Asynchronous Exponential Clone Spawning (`__vetragot__`, `$tc`, `__stackpointer__`, Dedup/Cross-Fetch)**: When lock-free EWMA + burst-derivative telemetry (`dq_dt`, `ring_fill_pct >= 0.75`) detects an exponential workload surge and existing workers' hands are full, subsystems spawn `2^k` asynchronous clones (`$got_shard_clone` Ring-0 shadow replicas partitioned by `LogicalSlotRange`, `$tc_worker_clone`, `$sp_mover_clone`, `$delta_worker_clone`) from `$clone_warm_pool` with **zero STW pauses**, syncing Ring-0 `__vetragot__` tables via 1-cycle EBR flips (`got_epoch++`).
3. **Minimal-Traffic Despawn & Anti-Thrash Hysteresis**: When load drops below `$clone_despawn_solo_wm` (`0.25`) continuously across `$clone_despawn_cooldown_ms` (`500 ms`), excess clones drain all `$async_shadow_ring` entries with zero loss, merge shard ownership back to the primary singleton behind an EBR flip, `secure_zero` transient buffers, and despawn back to solo (`1`).
4. **Catastrophic Clone & Split-Brain Failover (`E8310` / `E8311` + `L1`–`L5`)**: Duplicate-controller split-brain attempts fail cleanly (`HostSingletonCollisionError` `E8310`). If a spawned clone stalls/crashes or clone capacity saturates (`ClonePoolExhaustedOrFaultError` `E8311`), a `< 50 us` heartbeat watchdog revokes its shard lease and sibling clones or the primary host singleton work-steal its ring (`L1`–`L5` containment via `E8309`) with zero dropped work.


## 9.5 Deduplication Engine Details (`Origin +- Delta`) & Comparison with KSM / zswap / String Interning

| Aspect | Specification |
| :--- | :--- |
| Granularity | page-aligned `4 KB` units inside slabs (`2 MB` huge pages are split on demand); sub-page dedup only for `Immutable` containers with explicit `@dedup(block = 64)` |
| Candidate detection | rolling 64-bit content hash per cold page (`xxh3`-class, keyed per boot), computed by the `$p2` `$nano_routine` scanner; candidates are confirmed by full `memcmp` (hash alone is never trusted, so a collision cannot merge unequal pages) |
| Delta modes | `ExactOriginRef` (`delta = 0`), `SignedNumericDelta` (per-element `+-delta` for fixed-width numeric arrays), `SparsePatchDelta` (list of `(index, byte-patch)` pairs); `StandaloneUnique` is the default |
| Delta threshold | `$delta_threshold_ratio` (default `0.25`): a page is delta-encoded only if `delta_bytes <= ratio * page_bytes`; above it the page is promoted to `StandaloneUnique` |
| Write path | writes to an origin-shared page take a write fault into `$state_cmp_got_dedup_delta_cow`: re-delta (in threshold), CoW re-anchor (`origin_refcount > 1`), convergent re-link, or divergent promotion (Section 9.2) |
| Scope | within one tenant by default; across tenants only for objects marked `@shared_immutable` and only under tenant ACL (Section 9.4); never for secrets (I6), never in `$tier0_cache`/`$tier1_vram` hot working sets unless `@dedup(device = true)` |
| Cost model | scanner bandwidth capped by `$bg_bw_cap_pct`; expected saving reported by `vmem_dedup_delta_stats` (`saved_bytes`, `shared_origin_count`, `delta_linked_count`) |
| Security | cross-tenant dedup timing channel (write-fault latency reveals a page exists elsewhere) is closed by *always-CoW-latency padding*: every write fault to a shared page is delayed to a fixed budget (`$cow_latency_floor_us`, default `8`) |

| Facility | Linux KSM | zswap / zram | Python string interning | JVM string dedup (G1) | Vetra `__vetragot__` dedup |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Unit | 4 KB anonymous pages (madvise-opt-in) | compressed pages | immutable `str` | `char[]` of `String` | page / tagged container |
| Similar-but-not-equal pages | no (exact only) | compressed independently | no | no | yes (`+-Delta`) |
| Write semantics | CoW | decompress on fault | immutable | immutable | CoW with re-delta / re-anchor |
| Isolation | known cross-VM side channel | n/a | process-local | JVM-local | padded CoW latency, tenant ACL |

## 9.6 CSPRNG Offset Rotation: Algorithm & Costs

1. **Timer** (`$intr_cycle`, period `$rekey_interval_ms` with jitter `$csprng_jitter_us`; defaults in the dunder doc: `50 ms` / `500 us`) wakes the Ring-0 rotation routine on the `$p2` lane.
2. **Shadow build**: for each row of the shadow `__vetragot__` page set, draw `r = HW_CSPRNG(128)` (RDSEED/RNDR, mixed with a ChaCha20 stream re-keyed from the TPM/HW seed each `2^20` draws), compute the new sealed offset `o' = o XOR PRF_K(handle_id, got_epoch+1)`, and write it. The shadow is built entirely off-line; no mutator observes it.
3. **Flip**: one `LOCK CMPXCHG16B` (x86-64) / `CASP` (ARM64) swaps the active-set pointer and `got_epoch` pair (`SYNC-GATE`: atomic table commit; coalesced TLB IPIs).
4. **Scrub**: superseded rows are overwritten with random bytes with a constant-time `secure_zero` of the key schedule, then freed after the EBR grace period.
5. **Abort**: any timeout (CSPRNG starved, shadow build late) rolls back to the verified active epoch (`shadow_rollback_on_abort: true`, L3 containment) and quarantines the faulty domain; rotation is retried after `2^k x` back-off.

Costs: shadow build `O(handles)` on the background lane (about `20-60 ns` per row), flip `O(1)`, mutator impact `0` (no STW; at most one extra L1 shadow-epoch compare on the slow path). A stolen offset expires after at most `rekey_interval_ms + jitter`; use of an expired offset is `GotEpochExpiredError` (`E8308`).

## 9.7 Exponential Clone Scaling: Control Law & Bounds

- **Signal**: EWMA of ring fill `f_t = a * fill_t + (1-a) * f_(t-1)` (`a = 0.3`) and its derivative `df/dt` over a `10 ms` window. Spawn condition: `f_t >= 0.75` **and** `df/dt > 0` **and** `clone_count < clone_max_per_host`.
- **Spawn**: `n -> min(2n, clone_max_per_host)` (doubling, i.e. `2^k`), clones come from `$clone_warm_pool` (pre-initialised shadow replicas) so spawn latency is a pointer flip, not an allocation; shard assignment partitions the logical slot range by the high `shard_bits` of the slot hash.
- **Despawn**: after `solo_load_cooldown_ms` (`500`) below `$clone_despawn_solo_wm` (`0.25`) the *most recently spawned* half drains its `$async_shadow_ring` (zero loss), merges shard ownership back, `secure_zero`s transient buffers, and exits.
- **Bounds**: `clone_max_per_host` defaults to `min(16, physical_cores / 2)`; exceeding it is `ClonePoolExhaustedOrFaultError` (`E8311`) only when the burst *also* exceeds the spare capacity of all existing clones.
- **Failure**: a clone that misses its `< 50 us` heartbeat has its shard lease revoked; neighbours work-steal the ring (Chase-Lev deque on the ring descriptors) with zero dropped work.

---

# 10. ECC, BIT-FLIP PROTECTION, CHECKPOINTING & CROSS-HARDWARE RESUME

Vetra protects every byte of `$vmem`, control metadata, and live hardware execution state against cosmic-ray/rowhammer bit-flips, silicon ECC failures, sudden power loss, and machine replacement:
## 10.1 Bit-Flip Guarding & Multi-Layer Hardware ECC Failover (`E8312`)
   - **TMR / CRC32C Ring-0 Control Tables**: Ring-0 `__vetragot__`, `__addr_trans_table__`, `__addr_ref_table__`, and `__stackpointer__` headers maintain CRC32C + Triple-Modular Redundancy (`$tmr_control_tables: true`), scrubbed asynchronously by `$p2` daemons every `$ecc_scrub_interval_ms` (`100 ms`).
   - **CE Page Retirement & DUE Parity Reconstruction**: Correctable Errors (`CE`) exceeding `$ecc_retire_ce_threshold` (`8`) trigger non-blocking relocation via `$async_shadow_ring` and permanent bad-page retirement. Uncorrectable Errors (`DUE` / `#MC` / `SError`) reconstruct lost cache lines/pages live from healthy `Canonical Origin ± Delta` replicas, cross-DIMM/cross-tier Reed-Solomon/XOR parity shards, or the latest verified checkpoint (`HardwareEccUncorrectableError` `E8312` raised only if all replicas fail).

## 10.2 Catastrophic Shutdown Survival (`PWR_FAIL` / `NMI` / Thermal Trip, `E8313`)
On `PWR_FAIL`, UPS low-battery, `PROCHOT#`, or `NMI`, `$std::interrupts` jumps immediately to `IST1`/`IST2` within the `5–20 ms` capacitor/PLP window, quiesces GPU/MPU DMA rings, and flushes dirty registers + VM `__vm_osr_map__` + tail `$vmem` deltas via non-temporal `$stream_store` / `O_DIRECT` + `FUA` into the task's hot checkpoint slot (`E8313`).

## 10.3 Single-Slot Lossless Hypercompressed & Backend-Encrypted Periodic Checkpointing (`O(1)` Footprint, `E8314`)
   - **4-Stage Bit-Exact Lossless Hypercompression (*Compress-Then-Encrypt*)**: (i) `__stackpointer__` pre-trim + sparse zero-page RLE (`0 B` zero pages), (ii) `Canonical Origin ± Delta` dedup, (iii) exponent-mantissa byte-shuffle + XOR-stride transpose, and (iv) dictionary `Zstd`/`FSE` (`zstd -19` background, SIMD `LZ4-HC` on `PWR_FAIL`), achieving maximum space reduction with 100% bit-exact recovery.
   - **Backend-Only AEAD Encryption in Boot-Adjacent Hot Storage (`$boot_hot_ckpt_zone`)**: Sealed via `AES-256-GCM` / `XChaCha20-Poly1305` under a Ring-0 / TPM-HKDF backend-only key so **only `$vetra_host_ctrl` can decrypt it**, stored in a dedicated raw NVMe/flash partition sitting adjacent to OS firmware/boot (`O_DIRECT` + `FUA`, zero OS filesystem/swap slowdown).
   - **Single Checkpoint per Task (`Slot A ↔ Slot B` Atomic Overwrite) & Auto-Cleanup**: Strictly **ONE** logical checkpoint exists per `task_namespace_id`, atomically overwriting alternating ping-pong halves (`atomic_superblock_flip`) every `$ckpt_interval_ms` (`250 ms`) so disk usage stays `O(1)`. Upon **clean completion**, `$vetra_host_ctrl` immediately `secure_zero`s, crypto-shreds the key, and NVMe-`TRIM`s both halves (`$ckpt_delete_on_success: true`). Upon **error/interrupt/exception/shutdown**, the checkpoint is retained for a user-chosen **`30 min` to `7 days` (`$ckpt_fault_retention_sec` clamped `[1800, 604800]`)** for restart/migration, then automatically reaped and `TRIM`med when expired (`$ckpt_auto_reap_expired: true`).

## 10.4 Same-Host Revival & Cross-Hardware Migration (`x86_64 <-> ARM64` / Heterogeneous GPU)
On reboot or migration to completely different silicon, `$vetra_host_ctrl` decrypts and verifies the checkpoint (`E8314` on tamper), scrubs ECC, mints fresh CSPRNG `__vetragot__` offsets (`got_epoch++`), re-tiers `$vmem` slabs (`HBM3 <-> DDR5 <-> CXL <-> Storage`), re-hydrates native JIT frames through portable ISA-neutral `__vm_osr_map__` IR, and resumes execution with invariant logical `$vmem` addresses.

## 10.5 ECC Taxonomy, RAS Counters & Policy Table

| Layer | Mechanism | Detects / corrects | Vetra action |
| :--- | :--- | :--- | :--- |
| DRAM on-die ECC (DDR5) | `128+8` SEC inside the die | 1-bit per 128-bit word (invisible to the host) | none (counted via vendor telemetry when exposed) |
| SECDED (72,64) side-band ECC | Hamming SECDED per 64-bit word | corrects 1-bit (CE), detects 2-bit (DUE) | CE: count + log; DUE: `#MC` / `SError` -> Section 10.1 |
| Chipkill / SDDC / ADDDC | symbol-based Reed-Solomon across DIMM devices | corrects a whole failed device | CE storm triggers bank retirement; policy `ChipkillCrcParity` |
| Patrol scrub / demand scrub | hardware walks memory correcting latent CEs | prevents CE accumulation into DUE | `$ecc_scrub_interval_ms` (`100`) additionally scrubs Ring-0 tables in software |
| GPU ECC (HBM/GDDR) | SEC-DED per 32 B, row remapping | CE counted, DUE -> `Xid`-class event | DUE: freeze accelerator queue (L4 containment), page retirement through row remap |
| Cache/SRAM parity | parity or SECDED in L1/L2/L3 | machine-check on uncorrectable | `#MC` -> `IST1` handler (Section 10.2), re-fetch from memory if the line was clean |
| Row-hammer mitigation | TRR/pTRR, refresh management | probabilistic | `$vmem` places guard rows around Ring-0 table pages and `$vmem` page-table pages (`rowhammer_guard_rows = 2`) |
| End-to-end CRC | CRC32C on `$vmem` control tables and checkpoint chunks | corruption anywhere in path | mismatch -> `E8312` (tables) or `E8314` (checkpoint) |

`$ecc_retire_ce_threshold` (default `8`) correctable errors within `$ecc_ce_window_s` (`3600`) on one physical page retire it: the page content is relocated through the normal migration plan (so logical addresses never change), the frame is added to the quarantine list (`ERR_VMEM_QUARANTINED_BANK` is returned only if a request insists on a retired frame), and `vmem_ecc_failover_stats` reports `(ce_total, due_total, retired_pages, reconstructed_blocks)`.

```vetra
# Policy: TMR on control tables + aggressive page retirement for a safety-critical node.
# HwExecutionCheckpointPolicy / vmem_configure_ecc_and_checkpoint: std-memory-ops-and-casting-library.md Section 5.
$fn:"configure_safety_node"() -> Result[void, AnyError] {
    $var: HwExecutionCheckpointPolicy pol <- HwExecutionCheckpointPolicy {
        ecc_mode <- EccFailoverMode::TmrLockstepAndParity,
        ecc_scrub_interval_ms <- 100u32,
        ecc_retire_ce_threshold <- 4u32,         # stricter than the default 8
        tmr_control_tables <- true,
        ckpt_enable <- true,
        ckpt_interval_ms <- 250u32,              # the engine floor
        single_atomic_overwrite <- true,
        lossless_hypercompress <- true,
        aead_backend_only <- true,
        boot_adjacent_hot_zone <- true,
        delete_on_success <- true,
        fault_retention_sec <- 86400u32,         # 24 h, inside [1800, 604800]
        auto_reap_expired <- true,
        portable_isa_neutral <- true
    };
    $ret vmem_configure_ecc_and_checkpoint(pol);
}
```

## 10.6 Checkpoint Slot Layout, Write Protocol & Restore Algorithm

### 10.6.1 On-media layout of `$boot_hot_ckpt_zone`

| Region | Size | Content |
| :--- | :--- | :--- |
| Zone header | 4 KB | magic, format version, host-key id (HKDF salt), geometry, `slot_count = 2` |
| Superblock A / B | 4 KB each | `(seq_no u64, task_namespace_id u256, chunk_count, total_bytes, merkle_root, aead_tag, crc32c)` |
| Slot A data | `quota / 2` | chunk stream (below) |
| Slot B data | `quota / 2` | chunk stream |

Chunk stream: `[header(chunk_id, kind, raw_len, comp_len, crc32c of ciphertext)] [AEAD ciphertext]` repeated; `kind` in `{CPU_REGS, GPU_WARP, MPU_TILE, PROCESS, VMEM_PAGES, VMEM_DELTAS, OSR_MAP, GOT_SEED}`. `VMEM_PAGES` are 2 MB groups after the 4-stage hypercompression (Section 10.3 pipeline: pre-trim/zero-RLE, Origin+-Delta, exponent-mantissa shuffle + XOR-stride, Zstd/FSE or LZ4-HC on `PWR_FAIL`).

### 10.6.2 Write protocol (crash-consistent, `O(1)` footprint)

1. Take a quiescent epoch snapshot (`got_epoch++`; async - routines only reach a safepoint, no STW).
2. Write all chunks of the *inactive* slot with `O_DIRECT` (ASYNC `io_uring`/SPDK submissions; completion via `$intr_cycle`).
3. **Strict durability fence** (`SYNC-GATE`): issue `FLUSH`/`FUA` for the slot data and wait for completion.
4. Write the inactive superblock (`seq_no = active.seq_no + 1`, `merkle_root`, tag) with `FUA`.
5. The *atomic superblock flip* is the single 4 KB write of step 4: recovery picks the superblock with the higher valid `seq_no`; a torn write leaves the previous slot intact (torn writes are detected by `crc32c` + AEAD tag).
6. On `PWR_FAIL`/`NMI`: skip step 1's quiesce (take whatever is consistent per-chunk), use LZ4-HC and non-temporal `$stream_store` from the `IST1` handler within the `5-20 ms` PLP window (`E8313` if the flush cannot complete); the superblock is written last.

Cost model: `T_ckpt ~= dirty_bytes / (comp_ratio * min(compress_bw, nvme_write_bw))`; with `250 ms` interval and typical dirty rates the steady-state background bandwidth stays below `$bg_bw_cap_pct` of the NVMe link. `--ckpt-interval` of the CLI has the same default and floor (`250 ms`, `ERR_CLI_041` below it); see [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md).

### 10.6.3 Restore algorithm (same host or different silicon)

1. Locate the zone (`vmem_restore_probe`), read both superblocks, choose the highest valid `seq_no`; if neither is valid -> `ERR_VMEM_CHECKPOINT_NOT_FOUND`.
2. Derive the AEAD key from the host/TPM HKDF seed; verify each chunk tag and CRC; any failure -> `E8314` and fall back to the other slot (never load partial state).
3. Mint fresh `__vetragot__` offsets (`got_epoch++`) - the checkpoint stores *logical* state and the GOT *seed*, never old physical offsets.
4. Re-tier slabs for the new inventory (`HBM3 <-> DDR5 <-> CXL <-> Storage`; clamped to what exists), rebuild `__addr_trans_table__`/`__addr_ref_table__`.
5. Re-hydrate native frames through the ISA-neutral OSR map (`x86_64 <-> ARM64`, GPU vendor change re-JITs kernels from VIR), resume with invariant logical addresses.
6. Delete rules: clean exit -> crypto-shred key + `TRIM` both halves (`$ckpt_delete_on_success`); fault/interrupt -> retain `$ckpt_fault_retention_sec` (clamped `[1800, 604800]`), then reap.

| Facility | CRIU | DMTCP | BLCR | JVM CRaC | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Granularity | whole Linux process tree | process group (user-space) | kernel module | JVM heap + threads | `task_namespace_id` incl. GPU/MPU state |
| Cross-hardware resume | same arch only | same arch | same kernel | same arch/JVM | **`x86_64 <-> ARM64`, heterogeneous GPU** (via OSR/VIR) |
| Encryption at rest | none built in | none | none | none | AEAD, host-key only |
| Footprint | one image per dump | one image | one image | one image | exactly one slot pair per task (`O(1)`) |
| Consistency | stop-the-world freeze | coordinator barrier | stop | safepoint | epoch snapshot (async, no STW) |

---

# 11. HARDWARE PROTECTION & SEGMENTATION FAULT ELIMINATION

The `$vmem` architecture guarantees that native programs will **never crash with unhandled operating system segmentation faults** (`SIGSEGV` on Linux, `0xC0000005` Access Violation on Windows).

## 11.1 Hardware Guard Pages & Address Canaries
- Every memory arena, dynamic buffer, and handle stack in `$vmem` is bounded by hardware guard pages mapped with permissions `PROT_NONE` / `PAGE_NOACCESS`.
- Any out-of-bounds read or write immediately triggers a clean hardware trap.

## 11.2 Memory Protection Keys (Intel MPK / ARM PKEY)
- Hardware memory protection keys partition `$vmem` into isolated security domains:
  - User memory domains cannot corrupt kernel-bypass DMA buffers.
  - Worker handle stacks cannot overwrite neighboring handle spaces.

## 11.3 Deterministic Exception Translation
- When an illegal memory access or guard page hit occurs, the engine intercepts the hardware fault and converts it into a structured, catchable language exception (`MemoryOutOfBoundsError`):

```vetra
try {
    # Attempting to access out-of-bounds index
    value = tensor_slice[out_of_bounds_index];
} except (MemoryOutOfBoundsError err) {
    log("Cleanly trapped memory violation at address: ", err.$fault_address);
    # Engine recovers gracefully without crashing the process
}
```

## 11.4 Fault Translation Table (OS Signal / Exception -> Vetra Error)

| Hardware event | Linux signal / `si_code` | Windows | Vetra translation | Catchable? |
| :--- | :--- | :--- | :--- | :---: |
| Guard-page hit / OOB access | `SIGSEGV` `SEGV_ACCERR` | `0xC0000005` | `MemoryOutOfBoundsError` (`E0401` when statically provable) | yes |
| Unmapped logical address | `SIGSEGV` `SEGV_MAPERR` | `0xC0000005` | `StaleAddrRefError` (`E8301`) or `ForbiddenPhysicalAddressError` (`E8307`) | yes |
| Stale ref after relocation/free | (would be UAF) | (would be UAF) | `IllegalRelocatedAccessError` (`E8302`) | yes |
| MPK/PKEY violation | `SIGSEGV` `SEGV_PKUERR` | n/a | `ERR_VMEM_PROTECTION_CONFLICT` (frozen slab: `E8315`) | yes |
| MTE tag mismatch | `SIGSEGV` `SEGV_MTESERR` (sync) / `SEGV_MTEAERR` (async) | n/a | `ERR_VMEM_TAG_MISMATCH` | yes |
| W^X violation (write to code / exec of data) | `SIGSEGV` | `0xC0000005` | `ERR_VMEM_WX_VIOLATION` | yes |
| Uncorrectable ECC | `SIGBUS` `BUS_MCEERR_AR/AO` | `0xC0000006`/`MACHINE_CHECK` | `HardwareEccUncorrectableError` (`E8312`) after replica recovery fails | yes |
| Stack overflow into guard | `SIGSEGV` on the alt stack | `STACK_OVERFLOW` | `StackOverflowError` (routine stacks grow; overflow only at the hard cap) | yes |
| Double fault / machine check | `SIGSEGV`/`SIGBUS` on `IST1` | bugcheck | `CatastrophicVmemFallbackError` (`E8309`) -> L5 WAL | contained |
| Misaligned atomic / `SIGBUS` `BUS_ADRALN` | `SIGBUS` | `DATATYPE_MISALIGNMENT` | `ERR_VMEM_INVALID_ALIGNMENT` | yes |

Translation is `SYNC-GATE` (capability/ECC trap class): the top-half handler runs on the alternate/IST stack, classifies the fault against `__addr_trans_table__`, and either repairs transparently (stale hint, lazy population, relocated page) or raises the structured error into the faulting routine; the process never receives a raw signal.

```vetra
$fn:"read_with_recovery"($ref(&Buffer[float32]) buf, usize idx) -> Result[float32, VmemFailure] {
    try {
        $ret Ok(buf[idx]);                      # COMPUTE bounds check normally; a trap only for exotic faults
    } $catch (MemoryOutOfBoundsError err) {
        log("oob at {}", err.$fault_address);
        $ret Err(VmemFailure::Fault(StaleAddrRefError));
    }
}
```

## 11.5 Defence-in-Depth Matrix (C/C++/Java/Python/Rust vs Vetra)

| Mitigation | C / C++ (Linux) | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Spatial safety | none (ASan opt-in) | array bounds exceptions | `IndexError` | bounds-checked indexing | bounds check `COMPUTE`, guard pages, MTE |
| Temporal safety | none (ASan/HWASan, `-fsanitize=memtag`) | GC | refcount | borrow checker | `$own`/`$borrow_checker` + epoch-checked refs + MTE recolour |
| Data races | `-fsanitize=thread` | JMM, `synchronized` | GIL | `Send`/`Sync` | `Send`/`Sync` proofs, `$tsan` |
| Control-flow integrity | CFI (`-fsanitize=cfi`), CET, BTI, PAC | n/a | n/a | CFI (nightly), CET | `$sanitize: [cfi, shadow-stack]`, CET/BTI/PAC mapping (Section 2.5.2) |
| ASLR | per-load, static between runs | n/a | n/a | PIE | **continuous** CSPRNG re-randomization of physical offsets (`__vetragot__`) |
| W^X | `PROT_WRITE|PROT_EXEC` forbidden by SELinux/PaX | JIT with mprotect flips | n/a | n/a | JIT pages are write-xor-execute with `ERR_VMEM_WX_VIOLATION`; flips are `SYNC-GATE` (table commit) |
| Stack protection | canaries, `-fstack-clash-protection` | n/a | n/a | stack probes | guard pages + probes for every routine stack growth; hardware shadow stack |
| Heap hardening | hardened_malloc, scudo, GWP-ASan | n/a | pymalloc arenas | allocator-dependent | quarantine of freed frames for one EBR period, MTE recolour, randomised slab freelists, guard runs |
| Capability hardware | CHERI (Morello) | n/a | n/a | CHERI Rust fork | CHERI maps onto logical pointers + provenance (Section 2.5.3); a CHERI target stores provenance in the capability instead of the ref table |
| Zero-on-free | `memset_s`, `explicit_bzero` | n/a | n/a | `zeroize` crate | `$zero_on_free` slab policy; `secure_zero` constant-time for secrets |

---

# 12. STATE MACHINE STRUCT-STATE SAFETY INTEGRATION (`$stmac`)

## 12.1 The State Struct Safety Invariant
- **CRITICAL INVARIANT**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **Static Arena Placement**: All state structs are allocated in immutable, read-only `$vmem` memory arenas at initialization:
  - Prevents state corruption, buffer overflows into state descriptors, and invalid state pointers.

```vetra
# Individual state structs defined in immutable $vmem
$struct: $state_init {
    $id: 0;
    $name: "INITIALIZING";
    $vmem_tier: "tier0_cache";
}

$struct: $state_ready {
    $id: 1;
    $name: "READY";
    $vmem_tier: "tier0_cache";
}

$struct: $state_error {
    $id: 2;
    $name: "ERROR";
    $vmem_tier: "tier0_cache";
}

$struct: $state_tier_migrating {
    $id: 3;
    $name: "TIER_MIGRATING";
    $src_tier: str;
    $dst_tier: str;
}

$struct: $state_dfrag_compacting {
    $id: 4;
    $name: "DFRAG_COMPACTING";
    $coalesced_hugepages: uint32;
}

$struct: $state_mpk_isolated {
    $id: 5;
    $name: "MPK_ISOLATED";
    $pkey_domain: uint8;
}

# State machine binding
$stmac: ($name <- "vmem_safe_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_init;

    $transition: ($from <- &$state_init, $to <- &$state_ready, $guard <- (ready == true)){
        # Atomic pointer swap in $vmem, borrow-checked for data-race freedom
        $current_state <- &$state_ready;
    }

    $transition: ($from <- &$state_ready, $to <- &$state_tier_migrating, $guard <- (hot_page_detected == true)){
        $current_state <- &$state_tier_migrating;
    }

    $transition: ($from <- &$state_tier_migrating, $to <- &$state_dfrag_compacting, $guard <- (frag_high == true)){
        $current_state <- &$state_dfrag_compacting;
    }

    $transition: ($from <- &$state_dfrag_compacting, $to <- &$state_mpk_isolated, $guard <- (domain_locked == true)){
        $current_state <- &$state_mpk_isolated;
    }

    $transition: ($from <- &$state_ready, $to <- &$state_error, $guard <- (fault == true)){
        $current_state <- &$state_error;
    }
}
```

## 12.2 Data-Race Freedom in State Transitions
- The borrow-checker verifies that state transitions ($\text{ActiveStatePointer} \leftarrow \&\text{TargetStateStruct}$) are atomic and that no thread holds a dangling reference to an intermediate state struct during transitions across all 11 state models.

---

# 13. CROSS-ARCHITECTURAL HARDWARE MATRIX (CISC, RISC, GPU & MPU/NPU ACCELERATORS)

| Feature | x86-64 CISC Architecture | ARM64 RISC Architecture | GPU Accelerator Runtime | MPU / NPU / Matrix Accelerator |
| :--- | :--- | :--- | :--- | :--- |
| **Universal Addressing** | 256-bit architectural format (lower 64-bit active mode default) | 256-bit architectural format (lower 64-bit active mode default) | Uniform 256-bit Unified Virtual Addressing (UVA) with 64-bit compact default | Uniform 256-bit `$vmem` UVA aperture directly referencing CPU DDR5 & GPU VRAM |
| **Hardware MMU Translation** | 5-level Page Tables (PML5 - 57-bit), IOMMU | 4-level Translation Tables (VMSAv8-64 - 52-bit), SMMU | GPU Page Migration Engine / Heterogeneous Memory Management (HMM) | ATS/PRI IOMMU + CXL 3.0 Type 1/2 coherent device MMU |
| **Hardware Pointer Tagging** | Linear Address Masking (LAM - 57-bit) | Top-Byte Ignore (TBI - bits 63:56) | Uniform Pointer Model with hardware boundary traps | Descriptor/tile capability tags validated against `__addr_ref_table__` |
| **Hardware Memory Tagging** | N/A (software shadow bytes) | Memory Tagging Extension (MTE - 4-bit keys) | Warp-level out-of-bounds trap checkers | Hardware tile scratchpad bounds & parity scrubbers |
| **Memory Protection Keys** | Intel MPK (`WRPKRU` / `RDPKRU`) | ARM Memory Partitioning & Monitoring (MPAM) | Hardware Compute Partitioning / Green Contexts | Per-tenant MPU/NPU command queue & SRAM isolation keys |
| **Direct Cross-Fetch & P2P** | PCIe Direct P2P / CXL 3.0 Type 3 / NVLink-C2C | PCIe P2P / AXI-ACE Coherent Fabric | NVLink-C2C / Infinity Fabric P2P (zero-barrier CPU RAM cross-fetch) | CXL.cache / AXI-ACE / Direct DMA fetching CPU DRAM & GPU VRAM natively |
| **Cache Line Invalidation** | `CLFLUSH` / `CLWB` instructions | `DC CIVAC` / `DC CVAC` instructions | Cache flush / invalidation driver primitives | Tile scratchpad writeback & CXL.cache snoop invalidation |
| **Streaming Direct Store** | `MOVNTDQ [rdi], zmm` | `STNP q0, q1, [x0]` | Surface store with `.cs` cache bypass | Systolic/tensor DMA non-temporal writeback to `$tier1_vram` or `$tier2_dram` |

## 13.1 Additional Platform Rows (RISC-V, Apple Silicon, TPU/NPU, Windows/macOS Host Notes)

| Feature | RISC-V (RV64GC + H) | Apple Silicon (M-series, ARM64) | Google TPU / XLA-class | Windows / macOS host |
| :--- | :--- | :--- | :--- | :--- |
| Virtual memory | Sv39/Sv48/Sv57 page tables, `Svnapot` (64 KB NAPOT), `Svpbmt` (memory-type bits) | 16 KB base pages, 4-level tables | device-managed HBM, host-visible via PCIe DMA windows only | NT VAD tree + `VirtualAlloc2` / Mach VM (`mach_vm_allocate`) |
| Hugepages | 2 MB megapage, 1 GB gigapage | 32 MB / 1 GB via `MAP_JIT`/superpage hints (OS-dependent) | n/a (large static buffers) | large pages (`MEM_LARGE_PAGES`, requires privilege) / superpage |
| Protection keys | PMP / ePMP (M-mode), no user-level keys yet | Permission Overlay (POE) on ARMv9.4 cores; otherwise page permissions | per-tenant HBM partitions | `VirtualProtect` / `mach_vm_protect` (no user-level keys on Windows) |
| Memory tagging | none (software shadow) | MTE on supported cores (A-series/M-series with MTE); PAC always on arm64e | n/a | n/a |
| Atomics | `A` extension (`LR/SC`, `AMO*`), `Zacas` (CAS), `Zabha` (byte/halfword AMO) | LSE (`CAS`, `LDADD`, `SWP`) | none (single-owner) | n/a |
| Cache maintenance | `Zicbom` (`cbo.clean/flush/inval`), `Zicboz` (`cbo.zero`), `Zicbop` (prefetch) | `DC CVAC/CIVAC/ZVA` | n/a | `FlushViewOfFile` / `msync` equivalents |
| Cross-fetch to accelerator | via PCIe/CXL | unified memory (CPU/GPU/ANE share DRAM, tier 2 is also device-visible) | DMA only (staged) | `D3D12` / Metal shared heaps (staged by `$tc`) |
| Notes | the `$tier1_vram` abstraction is empty on unified-memory systems: tier 1 aliases tier 2 and the migration cost is `0` | the same | tier 1 is the only compute-visible tier | mmap-style file mapping for tier 5 uses `CreateFileMapping` / `mmap` |

On **unified-memory** hardware (Apple Silicon, integrated GPUs, GH200/MI300A-class APUs) the descriptor table marks tiers 1 and 2 as *coherent aliases*: placement hints still validate, `page_migrate` between them is a no-op commit (translation record `phys_tier` flips with no copy), and the planner prefers placing in whichever physical pool has headroom.

## 13.2 ISA Lowering of `$vmem` Primitives

| Primitive | x86-64 | ARM64 | RISC-V | GPU (PTX / AMDGCN) |
| :--- | :--- | :--- | :--- | :--- |
| `vmem_prefetch` (read, keep in L1/L2) | `PREFETCHT0/T1` | `PRFM PLDL1KEEP/PLDL2KEEP` | `prefetch.r` (`Zicbop`) | `prefetch.global.L1/L2` / `s_prefetch_data` |
| non-temporal prefetch / stream | `PREFETCHNTA`, `MOVNTDQ`/`VMOVNTDQ` | `PRFM PLDL1STRM`, `STNP` | `prefetch.r` + `cbo.flush` | `.cs` / `.cg` cache-hint stores |
| write-back line to memory (durability) | `CLWB` (fallback `CLFLUSHOPT`/`CLFLUSH`) + `SFENCE` | `DC CVAP` (persist) / `DC CVAC` + `DSB ISH` | `cbo.clean` + `fence` | `membar.sys` / flush driver primitive |
| zero a cache line | `rep stosb` (ERMS) / `VMOVDQA` zero + NT | `DC ZVA` | `cbo.zero` | memset kernel / bulk zero-fill copy engine |
| domain switch (PKRU) | `WRPKRU` (`~20` cycles) | `MSR POR_EL0` (POE) | n/a | stream/context switch |
| TLB invalidation | `INVLPG` + IPI, `INVPCID`; `INVLPGB` (AMD broadcast) | `TLBI VAE1IS` + `DSB ISH` | `SFENCE.VMA` + SBI remote fence | ATC invalidate / `tlbi` equivalent in driver |
| atomic publish of table commit | `LOCK CMPXCHG16B` | `CASP` (LSE) / `LDXP/STXP` | `Zacas` `amocas.q` | `atom.cas.b128` (sm_90+) |
| memory tag set/check | n/a | `IRG`, `STG`, `LDG` (MTE) | n/a | n/a |

All sequences above are emitted by the backend, never written in user code; they are listed so that the bootstrap docs ([`vetra-bootstrap-arch-x86-64.md`](../vetra/vetra-bootstrap-arch-x86-64.md), [`vetra-bootstrap-arch-aarch64.md`](../vetra/vetra-bootstrap-arch-aarch64.md)) and `$std::memops::vmem` have one authority for the *intent* of each lowering.

---

# 14. MULTI-SCALE ROUTINE BORROW SAFETY, SEND/SYNC PROOFS & PINNED LATCHES

When thousands of `$routine`, `$micro_routine`, and `$nano_routine` tasks migrate freely across SMT hyperthreads via `$tc` Chase-Lev work stealing, the static `$borrow_checker` enforces strict data-race freedom without runtime garbage-collection stalls.

## 14.1 Cross-Tier `Send` / `Sync` Proofs & Zero-Copy Channel Ownership (`$move`)
- **`Send` Marker**: Guarantees unique ownership (`$own`) of a value or `$vmem` buffer can transfer safely across `$hyperthread`, `$routine`, `$micro_routine`, and `$nano_routine` worker migrations.
- **`Sync` Marker**: Guarantees shared immutable (`$ref`) or atomically synchronized (`atomic[...]`, `$chan_ring`) data can be read simultaneously across hyperthreads without torn reads.
- **Zero-Copy `$move` over `$chan[T]`**: Sending a non-copy payload (`task_ch <- $move(packet_buf);`) transfers logical ownership statically at compile time—copying only a single 64-bit pointer / 16-bit `$tny-ptr` across the lock-free ring and invalidating further access in the sender routine.

```vetra
$fn:"dispatch_zero_copy"($own $buf[PIPO:4096] tx_buf, $chan[$buf[PIPO:4096]] pipe_ch) {
    # Ownership transfers statically to whichever worker pops tx_buf from pipe_ch
    pipe_ch <- $move(tx_buf);
    # Compile Error [E2104]: use of moved value `tx_buf` after channel handoff
}
```

## 14.2 Compact `$tny-ptr` Micro-Routine Frame Safety & Tier-0 Latch Pinning
- **`$micro_routine` 16-Bit `$tny-ptr` Verification**: Stackless micro-routine `$micro_frame` structs are arena-allocated inside page-aligned 64 KB slabs, ensuring 16-bit `$tny-ptr` continuations never suffer aliasing or out-of-slab indexing (hardware guard page + compile-time offset verification).
- **`$tier0_cache` Pinning for `$latch` & `$rob`**: Microprocessor pipeline latches (`$latch[IF_ID..MEM_WB]`) and active `$rob` entries are pinned in `$vmem.$tier0_cache` / DMA-coherent memory with non-preemptible ownership tokens across each clock cycle so background OS page swaps cannot corrupt in-flight speculative state.

---

# 15. BACKPROPAGATION & WEIGHTS-UPDATE `$vmem` OPTIMIZATION SCENARIOS

For complete integration between `$vmem`, differentiable deep learning training, and low-bit quantization, see [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) and [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) (`$std::quant`):

- **Tiered `Checkpointing`, Combined `CPU + GPU + MPU` Co-Execution & Anti-`gpufull`/`cpufull`/`OOM` Routing**: Boundary activations stream asynchronously via `page_migrate` (`$tier1_vram` HBM3 <-> `$tier2_dram` HugePages / `$tier3_cxl` / `$tier4_zram` LZ4 / `$tier5_storage` NVMe), while recomputable elementwise ops die immediately in scope-bound `$own` RAII or `$tier0_cache` SRAM; FP32 `$preg` optimizer states ($m_t, v_t, h_t$) partition across tiers via Phase-0 `__autograd_preg_slot_map__` and `__vmem_numa__`. Because `$vmem` is globally unified with barrier-free cross-fetch, heavy-parameter model training, inference, and concurrent tasks run **simultaneously across CPU cores + GPU SMs + NPU/MPU accelerators** (zero idle silicon and zero manual `cudaMemcpy` bottlenecks), while `__stackpointer__` + `$tc` transparently spill cold slabs to storage and rebalance compute so `OOM`, `cpufull`, or `gpufull` never terminate a job.
- **Zero-Copy `$move`, Epoch `ArenaAllocator`, `$dfrag`, `$tc` & MPK Isolation**: Activation handoffs across async offload handles use zero-copy `$move`; per-step VJP tapes allocate in monotonic `ArenaAllocator` blocks compacted by `$dfrag` and `__stackpointer__`; `$tc` isolates backward GEMMs (`$p0`) from NVMe checkpoint dumps (`$p2`); `ForwardForwardEngine` reuses a double-buffered `$tier0_cache`/`$tier1_vram` ping-pong slab; and Intel MPK / ARM PKEY + guard pages isolate frozen `$std::ml` (`ml::*`) experts from trainable `$dl::*` `$param`/`$preg` arenas.

## 15.1 Quantized Low-Bit `$vmem` Slab Packing, `MPK` Isolation & `PagedAdamW8bit` Tiering
- **Sub-Byte & Low-Bit `$pbuf` Slab Packing (`4x–8x` VRAM Savings)**: Quantized base weights (`NF4`, `INT4`, `INT2`, `FP8 E4M3/E5M2`, `NVFP4/MXFP4`, `AWQ`, `GPTQ`, `EXL2` variable-bitrate, `GGUF K-quants`) are bit-packed directly inside 256-bit aligned `$vmem` `$pbuf` slabs (`$tier1_vram` or `$tier2_dram`) with companion `$qscale_slab` metadata sidecars (block scales, zero-points, and `amax` rolling histories). Tile dequantization executes zero-copy into `$tier0_cache` SRAM / TensorCore registers without ever materializing full FP16/BF16 weight tensors in `$tier1_vram`.
- **`MPK` / `PKEY` Frozen-Base vs. Trainable-Adapter Isolation**: For `QLoRA` / `DoRA` fine-tuning, `$vmem` assigns hardware protection key `PKEY_FROZEN_QBASE` (read-only) to the quantized `$pbuf` base slabs and `PKEY_TRAINABLE_ADAPTER` (read-write) to the tiny `BF16`/`FP16` `$param` adapter matrices (`A`, `B`, `mag`). Any stray backward write targeting a frozen quantized slab faults deterministically (`ERR_VMEM_FROZEN_SLAB_WRITE`, `E8315`) before corrupting shared weights.
- **Paged Low-Bit Optimizer & Quantized Activation/KV Slabs**: `PagedAdamW8bit`, `Lion8bit`, and `AdamW4bit` store 8-bit/4-bit block-quantized momentum/variance states in `$tier2_dram` HugePages and migrate active micro-tiles asynchronously via `page_migrate` ahead of `@param.chg`. Saved forward activations and long-context KV caches compress to `FP8`/`INT8`/`NF4` slabs inside `$vmem`, cutting activation memory by an additional `50%–75%`.

## 15.2 Time-Asynchronous `$vmem` Execution Conventions During Quantized Backprop
- **Monotonic `$tc` (Time-Coordinate) Ordering**: Every quantized tile dequantization, `FakeQuantize` STE gradient pass, `amax` delayed-scale update, and `PagedAdamW8bit` commit is tagged with a monotonic `$tc` time-coordinate—eliminating global `cudaDeviceSynchronize`-style barriers.
- **`$async_shadow_ring` & `got_epoch++` EBR**: Gradient reduction, `PagedAdamW8bit` host-device paging, and stale quantized tile reclamation execute on wait-free `$async_shadow_ring` slots governed by `got_epoch++` Epoch-Based Reclamation (EBR), guaranteeing zero read-after-free hazards while hiding PCIe/CXL latency behind backward GEMMs.
- **`Origin ± Delta` CoW & `2^k` Exponential Clones**: Multiple `2^k` data-parallel or speculative worker clones share a single deduplicated read-only quantized `$pbuf` origin via `__vetragot__` (`Origin`), recording only sparse `Origin ± Delta` adapter and scale updates in private CoW `$param` slabs.
- **Barrier-Free `CPU + GPU + MPU` Cross-Fetch & `DNI`/`FF` Modes**: Quantized tile dequantization on MPU/NPU SRAM, TensorCore backward matmuls on GPU, and `PagedAdamW8bit` state updates on CPU AMX/AVX-512 overlap barrier-free; unlocked `DNI` (Do-Not-Interrupt) windows shield active TensorCore micro-kernels while `FF` (Fast-Forward) advances independent `$tc` lanes speculatively.

```vetra
$struct: $vmem_qslab_descriptor {
    u64 slab_id;
    str quant_format;      # "nf4" | "int4" | "int2" | "fp8_e4m3" | "nvfp4" | "awq" | "gptq" | "exl2" | "gguf_k"
    u32 bits_per_weight;
    u32 group_size;
    u32 pkey_domain;       # PKEY_FROZEN_QBASE (read-only) | PKEY_TRAINABLE_ADAPTER (rw)
    u64 tc_epoch;          # monotonic $tc time-coordinate
    bool origin_cow_dedup; # shared via Phase-0 GOT Origin ± Delta
}

$cls: "VmemQuantAsyncSlabController" {
    $field: u64 current_tc;
    $field: u64 got_epoch;
    $field: u32 shadow_ring_slots;

    $mtd: "pack_quant_pbuf_slab"(str fmt, u32 bits, u32 group_sz, bool mpk_readonly) -> $vmem_qslab_descriptor;
    $mtd: "alloc_qlora_adapter_slab"(u64 bytes, u64 origin_slab_id) -> u64;
    $mtd: "async_migrate_paged_opt8"(u64 opt_slab_id, str from_tier, str to_tier, u64 tc_target) -> bool;
    $mtd: "advance_ebr_shadow_ring"(bool dni_locked, bool ff_speculative) -> u64;
}

$fn:"vmem_qlora_async_step"($mut VmemQuantAsyncSlabController ctrl, u64 base_slab_id, u64 adapter_slab_id, u64 opt8_slab_id) -> u64 {
    # 1. Prefetch 8-bit paged optimizer slab asynchronously behind backward pass
    $var: bool migrating <- ctrl.async_migrate_paged_opt8(opt8_slab_id, "$tier2_dram", "$tier1_vram", ctrl.current_tc + 1u);
    # 2. Advance $async_shadow_ring + got_epoch++ EBR with DNI compute shielding & FF speculative $tc
    $var: u64 next_tc <- ctrl.advance_ebr_shadow_ring(true, true);
    $ret next_tc;
}
```

---

# 16. HYPER-ASYNC MEMORY OPS WITH MINIMAL SYNC GATES, STRICT FREE-ONLY `$vmem` INVARIANT & CATASTROPHIC ECC/BUS FALLBACK

The `$vmem` memory subsystem enforces mathematical guarantees of memory safety, **Hyper-Async execution with Minimal Internal/Backend Synchronous Gates**, and strict physical isolation across heterogeneous architectures ([`../conventions/containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md)). Only required, necessary, and important Vetra-internal and backend-necessary memory gates (shadow stackpointer bounds/capability traps, uncorrectable ECC traps, page-table/TLB shootdown commits, and unsafe FFI borrow barriers) execute synchronously; everything else—tier migrations, Merkle deduplication, ASLR offset shuffling, and background scrubbing—executes asynchronously via `$intr` / `$intr_cycle` interrupts and `$async` / `$handle[T]` calls.

## 16.1 Strict Free-Memory Invariant (The Zero-Violation Law)
To guarantee that cross-process memory corruption and illegal access can **never physically occur**, `$vmem` enforces an unbreachable hardware invariant:
- **Exclusively Free, Unallocated Physical Spaces**: `$vmem` probes, converts, and maps **strictly and exclusively physical memory addresses that are unallocated, free, and untouched by the host operating system, host kernel, and external CPU/GPU processes**.
- **Absolute Exclusion of Host/OS Allocated Memory**: Under no circumstances does `$vmem` reference, overlap with, or convert any memory page, register block, or storage sector that is currently claimed or allocated by an external process.
- **MMU Boundary Guard Verification**: Every address translation pass runs through hardware boundary filters that verify free status before table insertion. Any attempt to touch an allocated address raises `ERR_VMEM_ALLOCATED_SPACE_VIOLATION` (`E8316`) and halts the offending operation immediately without polluting foreign state.

## 16.2 Zero-Wait-Time Asynchronous Memory, Cache & Storage Hierarchy
- **Non-Blocking Asynchronous Migrations**: Page promotions and demotions between all six canonical tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`; the spellings `$tier1_sram` and `$tier3_nvme` are aliases of `$tier0_cache`/`$tier1_vram` and `$tier5_storage`) occur asynchronously via hardware DMA and DirectStorage engines with `$intr`/`$intr_cycle` completion interrupts, without halting active threads.
- **Speculative Lookahead Pre-Staging**: Coordinated with the multi-step lookahead engine (`$spec_predict`), cache lines and memory slabs needed for the next $K$ instructions are streamed asynchronously into execution-adjacent tiers.
- **Near-Miss Locality Retention Invariant**: If a speculative branch takes an alternate path, the pre-staged cache lines and tensor pages are retained in cache/SRAM due to spatial and temporal locality. They are seamlessly reused by subsequent or adjacent operations with zero flush penalty, ensuring speculative pre-staging is **never a loss-making operation**.

## 16.3 Memory Coordination via Internal Interrupt Cycles (`$intr_cycle`)
- **Top-Half Memory ISRs (`$noexcept`)**: When DMA engines or NVMe controllers complete a block transfer, hardware/virtual interrupt traps fire into zero-heap SPSC ring buffers in `$tier0_cache`.
- **Bottom-Half Wakeup**: Memory workers immediately flip page valid bits, unfreeze dependent continuation handles, and advance execution without polling loops.

## 16.4 Catastrophic Memory Failure Recovery & Synchronous Fallback
- In the event of catastrophic physical faults (uncorrectable multi-bit ECC errors, memory bus deadlocks, or page table corruption), the memory supervisor **never allows the system to crash or freeze**.
- It triggers an emergency **deterministic synchronous fallback**:
  1. Freezes asynchronous DMA channels and drains in-flight write buffers synchronously.
  2. Isolates the corrupted physical page bank into a quarantine list.
  3. Re-routes execution through synchronous lock-step memory accesses from verified-clean backup arenas.
  4. Recovers state from transaction checkpoints and safely restores normal asynchronous operation.

## 16.5 Formal Memory Safety Lifecycle State Machine (`$stmac`)

```vetra
# Explicit structs for each memory state-machine phase (E4001 compliance)
$struct: $state_vmem_probing_free {
    u64 physical_probe_base;
    u64 scanned_bytes;
}

$struct: $state_vmem_mapped_free {
    u64 vmem_logical_base;
    u32 physical_page_count;
    u8  tier_id;
}

$struct: $state_vmem_async_prefetching {
    u64 transfer_handle_id;
    u8  target_tier;
    u32 lookahead_step_origin;
}

$struct: $state_vmem_page_ready {
    u64 transfer_handle_id;
    u64 latency_ns;
}

$struct: $state_vmem_near_miss_reused {
    u64 retained_page_id;
    u64 reused_by_task_id;
}

$struct: $state_vmem_catastrophic_ecc_fault {
    u64 faulty_physical_addr;           # sealed: appears only in the Ring-0 log, never to user code
    u32 syndrome_bits;
}

$struct: $state_vmem_sync_recovery {
    u32 quarantined_pages;
    u64 recovered_checkpoint_id;
}

# Edge-list (Form E) syntax: one form per $stmac, never mixed with the guarded-block form.
$stmac: ($name <- "VmemAsyncMemorySafetyFSM"; $model <- "finite-state-machines") {
    $states: [$struct:$state_vmem_probing_free, $struct:$state_vmem_mapped_free,
              $struct:$state_vmem_async_prefetching, $struct:$state_vmem_page_ready,
              $struct:$state_vmem_near_miss_reused, $struct:$state_vmem_catastrophic_ecc_fault,
              $struct:$state_vmem_sync_recovery];
    $init: $struct:$state_vmem_probing_free;

    $transition: (from: $state_vmem_probing_free,           to: $state_vmem_mapped_free,           on: free_space_verified);
    $transition: (from: $state_vmem_mapped_free,            to: $state_vmem_async_prefetching,     on: lookahead_trigger_prefetch);
    $transition: (from: $state_vmem_async_prefetching,      to: $state_vmem_page_ready,            on: dma_irq_completed);
    $transition: (from: $state_vmem_async_prefetching,      to: $state_vmem_near_miss_reused,      on: speculative_branch_diverged);
    $transition: (from: $state_vmem_near_miss_reused,       to: $state_vmem_page_ready,            on: adjacent_task_consumed);
    $transition: (from: $state_vmem_async_prefetching,      to: $state_vmem_catastrophic_ecc_fault, on: hardware_ecc_trip);
    $transition: (from: $state_vmem_catastrophic_ecc_fault, to: $state_vmem_sync_recovery,         on: engage_synchronous_quarantine);
    $transition: (from: $state_vmem_sync_recovery,          to: $state_vmem_mapped_free,           on: quarantine_complete_resumed);
}
```

Execution class: every transition is driven by an `$intr`/`$intr_cycle` signal and runs on the owning `$nano_routine`; `hardware_ecc_trip` is delivered by the top-half ISR (SYNC-GATE ack only). The active-state-pointer commit of each transition is the single-CAS gate of [`state-machines.md`](../conventions/state-machines.md) Section 1.6.2. The transition `catastrophic_ecc_fault -> sync_recovery -> mapped_free` is the synchronous fallback of Section 16.4 expressed as states.

## 16.6 Synchronous Gates vs. Asynchronous Interrupt & Call Pipeline

| Memory Operation | Classification | Mechanism | Purpose & Invariant |
| :--- | :--- | :--- | :--- |
| Shadow `__stackpointer__` bounds & MPK/PKEY capability trap | **Sync Gate (Vetra-Internal)** | Hardware fault / `WRPKRU` | Prevents out-of-bounds or unauthorized tier access before any load/store commits |
| Uncorrectable ECC (`DUE`, `E8312`) & bus fault trap | **Sync Gate (Backend-Necessary)** | Top-half `$intr` + bank quarantine | Halts corrupted DMA/read path immediately and fails over to TMR/parity replica |
| Page-table / TLB shootdown & `__addr_trans_table__` commit | **Sync Gate (Backend-Necessary)** | `invlpg` / `tlbi` + EBR barrier | Guarantees no stale physical mapping survives across cores after compaction or remap |
| Ownership / `$borrow_checker` barrier at `$unsafe` FFI boundary | **Sync Gate (Vetra-Internal)** | `PinGuard[T]` refcount lock | Fixes physical PFN in `__addr_ref_table__` for the exact duration of foreign DMA |
| Tiered DDR5/VRAM/CXL/ZRAM/NVMe DMA promotions & demotions | **Async Call & Interrupt** | `$async` + `$intr_cycle` DMA IRQ | Moves cold/hot slabs in the background while logical `$vmem` handles remain live |
| `__vetragot__` Merkle dedup & 4-stage hypercompression | **Async Background** | `$nano_routine` worker + `$intr` | Deduplicates `Origin ± Delta` pages without stalling mutator threads |
| Periodic CSPRNG ASLR offset re-randomization (`got_epoch++`) | **Async Background** | `$intr_cycle` timer + EBR | Rotates physical offsets behind an epoch barrier without blocking active `$vmem` handles |


### Pure-Vetra Sync-Gate + Async-DMA Migration Example

```vetra
# Gate 1 (SYNC-GATE): migration lease. Gate 3 (SYNC-GATE): table/TLB commit. The copy between them is ASYNC.
# MigrationLease is the engine-internal transient lease (not a user PinGuard): it blocks other movers
# ($dfrag, a second plan) but, unlike a user pin, it is the holder that is allowed to relocate the slab.
$async $fn:"migrate_slab_hyper_async"($mut_ref(&mut Buffer[float32]) buf, VmemTier target) -> Result[void, VmemFailure] {
    # 1. Minimal internal sync gate: fail fast if the slab is user-pinned (ERR_VMEM_PINNED_RELOCATION),
    #    verify the free-only destination boundary (E8316 on violation), set the MIGRATING flag.
    $var: MigrationLease lease <- vmem_migrate_begin(&mut *buf, target)?;

    # 2. Stage the copy and park only this routine until the DMA completion interrupt ($intr_cycle).
    ($await lease.stage())?;

    # 3. Commit: flip (phys_ptr, phys_tier, epoch_gen+1), TLB shootdown, EBR retire of the old frame.
    lease.commit()?;
    $ret Ok(());
}
```

`vmem_migrate` of Section 17.3 performs exactly this sequence internally; the example shows the individual gates for audit purposes. `vmem_migrate_begin` and `MigrationLease` are backend primitives and are not part of the public `$std::vmem` surface. A *user* `PinGuard` (Section 17.4) is the opposite case: while one is alive `vmem_migrate_begin` returns `ERR_VMEM_PINNED_RELOCATION`.
### Failure & Stability Invariants
- **Strict Free-Only Gate**: No async DMA or `$vmem` mapping may bypass the synchronous MMU boundary filter (`E8316`).
- **Epoch-Safe Relocation**: `__stackpointer__` compaction never moves a slab while `PinGuard[T]` is active; TLB shootdown commits synchronously before the old physical frame is recycled.

---

# 17. ALLOCATION, MAPPING & LIFETIME API (`$std::vmem`)

> **Convention (`ENG-API-SIG`)**: engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md). `$std::vmem` is the *engine-level* contract of this document; the user-facing library façade (`$std::memops::vmem`, with `VmemTier`-typed `vmem_migrate(buf, from, to, async_dma)` and `vmem_pin_pages`) is specified in [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) Section 5 and is implemented in terms of the symbols below (mapping in Section 17.8).

Execution classes used below: `COMPUTE` (pure/wait-free/inline), `ASYNC` (returns `$handle[T]`, completes through `$intr`/`$intr_cycle`), `SYNC-GATE` (minimal gate of Section 16.6). Every fallible function returns `Result[_, VmemFailure]` (`VmemFailure` is defined in Section 18.4).

## 17.1 Types

| Type | Kind | Meaning |
| :--- | :--- | :--- |
| `VmemTier` | enum-like (six canonical tier constants `$tier0_cache`..`$tier5_storage`; aliases resolve at compile time) | placement target |
| `Buffer[T]` | owned slab handle (`$own`), `Send`, `!Sync` unless `T: Sync` and frozen | `{ handle_id: u64, ptr: $vmem logical, len: usize, align: usize, tier: VmemTier (actual), flags }`; `$drop` frees (secret flag -> constant-time zeroize first) |
| `PinGuard[T]` | RAII guard, `!Send` across routines unless explicitly `into_shared()` | pins a `Buffer[T]` (or a sub-range) against relocation; counted in `__addr_ref_table__` |
| `PageLockedBuffer[T]` | `Buffer[T]` with `PINNED|DMA` flags from creation | device-visible staging memory |
| `MappedFile` | owned mapping of a `$tier5_storage` extent | `Buffer[uint8]`-like window with `flush`/`advise` |
| `VmemAdvice` | enum | `WillNeed`, `DontNeed`, `Sequential`, `Random`, `Hot`, `Cold`, `NoDedup`, `NoCompress`, `Huge`, `NoHuge`, `Secret` |
| `VmemPerm` | bit set | `Read`, `Write`, `Exec` (`Write|Exec` rejected: W^X) |
| `DurabilityMode` | enum | `None`, `Async` (queued), `Strict` (fence: the one durability `SYNC-GATE`) |
| `ComputeUnit` | enum | `Cpu`, `Gpu(idx)`, `Mpu(idx)`, `Npu(idx)`, `Dma` (alias of `ComputeTarget` of the std-memops library) |
| `VmemTierStats` | struct | `{ capacity, used, pinned, quarantined, free_runs, largest_free_run, hint_misses, promotions, demotions, pressure: f32 }` |

> **PENDING CONVENTION (R2-B1-06)**: the helper types of this table and of Sections 17.3-17.5 (`FrozenBuffer[T]`, `MappedFile`, `MapMode`, `Extent`, `DmaHandle`, `NumaNode`, `NumaPolicy`, `TierDescriptor`, `VmemAdvice`, `VmemPerm`, `DurabilityMode`) are proposed engine-level library types; they are not defined by `docs/conventions/`. Their field-level definitions belong in the `$std::vmem` module spec and are logged in `gaps/B1.md`.

## 17.2 Allocation & Release

| Symbol | Signature | Complexity | Thread-safety | Exec | Ownership / behaviour |
| :--- | :--- | :---: | :--- | :---: | :--- |
| `vmem_alloc` | `$fn:"vmem_alloc"[T](usize count, VmemTier tier, usize align) -> Result[$own Buffer[T], VmemFailure]` | `O(1)` slab, `O(log P)` page runs | lock-free per-core slab | `COMPUTE` (a chunk refill from the tier is `ASYNC` internally; the caller sees a short park only when the slab is empty) | uninitialized (reads rejected by `$msan` in `$dev`); walks the fallback chain (Section 4.4); `Buffer.tier()` reports the actual tier |
| `vmem_alloc_zeroed` | same | `O(count)` unless fresh zero page | same | `COMPUTE` | zero-filled; fresh OS pages tracked as zero (no write) |
| `vmem_alloc_exact` | same | same | same | `COMPUTE` | **no fallback**: `ERR_VMEM_TIER_UNAVAILABLE` / `ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED` instead of a different tier |
| `vmem_alloc_async` | `$async $fn:"vmem_alloc_async"[T](usize count, VmemTier tier, usize align) -> Result[$own Buffer[T], VmemFailure]` | `O(pages)` | same | `ASYNC` | for `>= 2 MiB`: reservation + population off the caller's routine |
| `vmem_realloc` | `$fn:"vmem_realloc"[T]($mut_ref Buffer[T] buf, usize new_count) -> Result[void, VmemFailure]` | `O(len)` worst case; in place when the run can grow; relocation uses a migration plan | exclusive `$mut_ref` | `COMPUTE`/`ASYNC` (relocating grow) | logical address stays valid only for in-place growth; on relocation the *handle* is stable and `ptr` is the new logical address (existing borrows prevent the call statically) |
| drop (free) | implicit `$drop` | `O(1)` | any owner | `COMPUTE`; `SYNC-GATE` for the constant-time zeroization of `Secret` buffers | quarantines the frame for one EBR period; recolours (MTE); returns to tier pool; double free impossible by ownership |
| `vmem_alloc_secret` | `$fn:"vmem_alloc_secret"(usize bytes) -> Result[$own Buffer[uint8], VmemFailure]` | `O(bytes)` | per-core | `COMPUTE` | `$tier1_secure_sram` alias semantics when a secure region exists, otherwise locked `$tier2_dram`; never swapped, compressed, deduplicated or checkpointed in the clear (sealed in the checkpoint under the host key only) |

Alignment `align` must be a power of two `>= align_of[T]` and `<= 1 GB`; `count * size_of[T]` overflow -> `ERR_VMEM_SIZE_OVERFLOW`; `count == 0` returns a valid dangling-but-aligned sentinel (no allocation; indexing is a bounds error, `E0401`).

## 17.3 Movement & Residency

| Symbol | Signature | Complexity | Thread-safety | Exec | Behaviour |
| :--- | :--- | :---: | :--- | :---: | :--- |
| `vmem_migrate` | `$async $fn:"vmem_migrate"[T]($mut_ref Buffer[T] buf, VmemTier target) -> Result[void, VmemFailure]` | `O(bytes)` DMA | serialised per page; wait-free logical pointer | `ASYNC` + `SYNC-GATE` (table/TLB commit) | logical address invariant; pinned buffer -> `ERR_VMEM_PINNED_RELOCATION` |
| `vmem_prefetch` | `$fn:"vmem_prefetch"[T]($ref Buffer[T] buf, VmemTier target, uint32 lookahead) -> void` | `O(1)` enqueue | wait-free SPSC enqueue | `ASYNC` (fire-and-forget hint) | non-owning; never fails; near-miss pages stay (Section 16.2) |
| `vmem_fill_async` | `$async $fn:"vmem_fill_async"[T]($mut_ref Buffer[T] dst, $ref Extent src) -> Result[void, VmemFailure]` | `O(bytes)` | exclusive `$mut_ref` for the duration (borrow attached to the handle) | `ASYNC` | `Extent` names a storage/network/other-buffer source; direct-storage path when `src` is `$tier5_storage` |
| `vmem_lock` / `vmem_unlock` | `$fn:"vmem_lock"[T]($ref Buffer[T] buf) -> Result[void, VmemFailure]` | `O(pages)` | atomic flag | `COMPUTE` | forbids demotion to tier 4/5 (`mlock` analogue); counted against `$lock_quota` (`ERR_VMEM_PIN_QUOTA_EXCEEDED`) |
| `vmem_advise` | `$fn:"vmem_advise"[T]($ref Buffer[T] buf, VmemAdvice a) -> void` | `O(1)` | atomic flag update | `COMPUTE` | `madvise` analogue; purely advisory except `Secret` (permanent, one-way) |
| `vmem_numa_hint` | `$fn:"vmem_numa_hint"[T]($mut_ref Buffer[T] buf, NumaNode node, NumaPolicy p) -> Result[void, VmemFailure]` | `O(pages)` plan | exclusive | `ASYNC` (moves pages) | `mbind` analogue; `Bind`, `Preferred`, `Interleave` |

## 17.4 Pinning for Device Access (the FFI/DMA gate)

| Symbol | Signature | Complexity | Thread-safety | Exec | Behaviour |
| :--- | :--- | :---: | :--- | :---: | :--- |
| `vmem_pin` | `$fn:"vmem_pin"[T]($ref Buffer[T] buf) -> Result[PinGuard[T], VmemFailure]` | `O(1)` | atomic refcount increment on `__addr_ref_table__` | **`SYNC-GATE`** (pin commit; backend-necessary) | relocation impossible while any guard lives; counted against `$pin_quota` (`ERR_VMEM_PIN_QUOTA_EXCEEDED`); guard is a live shared borrow |
| `PinGuard.slot_id` | `$fn:"slot_id"() -> uint64` | `O(1)` | read-only | `COMPUTE` | stable identity for DMA descriptors (never a physical address) |
| `PinGuard.bus_handle` | `$fn:"bus_handle"(ComputeUnit dev) -> Result[DmaHandle, VmemFailure]` | `O(1)` | read-only | `COMPUTE` | opaque IOMMU-mapped handle for the device; the physical address stays sealed |
| `PinGuard.into_shared` | `$fn:"into_shared"() -> $arc[PinGuard[T]]` | `O(1)` | atomic | `COMPUTE` | lets several routines/handles hold one pin; last drop unpins |
| `$drop` | implicit | `O(1)` | any | `COMPUTE` | decrements the pin; `__addr_ref_table__` entry released |

An `$unsafe` FFI call that receives a pointer into `$vmem` must receive it through a `PinGuard` (the compiler rejects a bare `*const T` crossing the boundary: `ERR_BORROW_NEEDS_UNSAFE`), so the foreign code sees a stable address for exactly the duration of the call.

## 17.5 Protection, Sharing, Mapping & Durability

| Symbol | Signature | Complexity | Exec | Behaviour |
| :--- | :--- | :---: | :---: | :--- |
| `vmem_protect` | `$fn:"vmem_protect"[T]($mut_ref Buffer[T] buf, VmemPerm perm) -> Result[void, VmemFailure]` | `O(pages)` | **`SYNC-GATE`** (page-table/TLB commit) | `mprotect` analogue; `Write|Exec` -> `ERR_VMEM_WX_VIOLATION`; conflicts with PKEY/frozen flags -> `ERR_VMEM_PROTECTION_CONFLICT` |
| `vmem_freeze` | `$fn:"vmem_freeze"[T]($own Buffer[T] buf) -> FrozenBuffer[T]` | `O(pages)` | `SYNC-GATE` (commit) | permanently read-only, `Sync`, deduplicable, shareable across routines without locks |
| `vmem_share` | `$fn:"vmem_share"[T]($ref FrozenBuffer[T] buf, ComputeUnit unit) -> Result[void, VmemFailure]` | `O(1)` | `COMPUTE` | widens the visibility set (Section 5.4); `ERR_VMEM_TIER_UNAVAILABLE` if unreachable |
| `vmem_map_file` | `$async $fn:"vmem_map_file"(PathBuf path, uint64 offset, usize len, MapMode mode) -> Result[$own MappedFile, VmemFailure]` | `O(1)` mapping, pages on demand | `ASYNC` | `mmap` analogue in `$tier5_storage`; pages fault into tier 2 via `$tc`; `ERR_VMEM_MAP_FAILED` |
| `vmem_sync` | `$async $fn:"vmem_sync"[T]($ref Buffer[T] buf, DurabilityMode m) -> Result[void, VmemFailure]` | `O(dirty)` | `ASYNC` for `Async`; **`SYNC-GATE`** (strict durability fence) for `Strict` | `msync`/`fsync` analogue; `Strict` = `FUA`/`CLWB`+`SFENCE` before return |
| `vmem_checkpoint` | `$async $fn:"vmem_checkpoint"(str slot_id) -> Result[uint64, VmemFailure]` | `O(dirty_pages)` | `ASYNC` + durability fence | writes the hypercompressed snapshot (Section 10.6); returns `seq_no` |
| `vmem_restore` | `$async $fn:"vmem_restore"(uint64 task_namespace_id, CheckpointTargetKind k) -> Result[uint64, VmemFailure]` | `O(state)` | `ASYNC` | Section 10.6.3; `ERR_VMEM_CHECKPOINT_NOT_FOUND` / `E8314` |
| `vmem_stats` | `$fn:"vmem_stats"(VmemTier tier) -> VmemTierStats` | `O(1)` | `COMPUTE` | atomic relaxed snapshot; zero allocation |
| `vmem_tier_info` | `$fn:"vmem_tier_info"(VmemTier tier) -> Result[TierDescriptor, VmemFailure]` | `O(1)` | `COMPUTE` | capacity/bandwidth/coherence from `__vmem_tiers__`; `ERR_VMEM_TIER_UNAVAILABLE` when the tier is absent |

## 17.6 Worked Examples

### 17.6.1 Page-locked DMA staging with an explicit durability fence

```vetra
$fn:"stage_and_persist"(&[float32] samples, PathBuf out_path) -> Result[uint64, VmemFailure] {
    # 1. allocate pinned staging memory in host DRAM (no fallback: DMA needs tier 2 or 1)
    $own Buffer[float32] stage <- vmem_alloc_exact[float32](samples.len(), $tier2_dram, 4096)?;
    copy_from_slice(&mut stage, samples);                       # std-memops bulk copy (COMPUTE)

    # 2. pin: the only SYNC-GATE on this path; the guard is a live borrow of `stage`
    $var: PinGuard[float32] pin <- vmem_pin[float32](&stage)?;

    # 3. map the destination in tier 5 and DMA into it (ASYNC)
    $own MappedFile dst <- ($await vmem_map_file(out_path, 0u64, stage.len() * 4, MapMode::ReadWrite))?;
    ($await vmem_fill_async(&mut dst.as_buffer(), &Extent::of_pinned(&pin)))?;

    # 4. strict durability fence: one SYNC-GATE, returns only when the data is durable
    ($await vmem_sync(&dst.as_buffer(), DurabilityMode::Strict))?;
    $ret Ok((stage.len() * 4) as uint64);                       # pin and buffers drop in reverse order
}
```

### 17.6.2 Secret key buffer: no swap, no dedup, constant-time zeroization

```vetra
# The caller receives the key still inside its secret buffer; it is zeroized when the caller drops it.
$fn:"make_ephemeral_key"(&[uint8] salt) -> Result[$own Buffer[uint8], VmemFailure] {
    $own Buffer[uint8] key <- vmem_alloc_secret(32)?;          # locked, excluded from tier 4/5, dedup and plaintext checkpoints
    derive_key_into(&mut key, salt);                             # crypto library, COMPUTE
    $ret Ok($move(key));                                         # ownership moves out; zeroize-then-free runs at the final drop
}
```

### 17.6.3 `$test` / `$bench`

```vetra
$test: "alloc_reports_actual_tier_and_exact_fails_without_fallback" {
    $own Buffer[uint8] a <- vmem_alloc[uint8](4096, $tier1_vram, 64).unwrap();
    assert(a.tier() == $tier1_vram || a.tier() == $tier2_dram);       # fallback allowed
    $var: Result[$own Buffer[uint8], VmemFailure] b <- vmem_alloc_exact[uint8](usize::MAX / 2, $tier1_vram, 64);
    assert_eq(b.unwrap_err(), VmemFailure::Engine(VmemEngineError::ERR_VMEM_SIZE_OVERFLOW));
}

$test: "pinned_buffer_refuses_migration" {
    $own Buffer[float32] t <- vmem_alloc[float32](1024, $tier2_dram, 64).unwrap();
    $var: PinGuard[float32] g <- vmem_pin[float32](&t).unwrap();
    # While `g` lives, `t` is borrowed shared, so the &mut needed by vmem_migrate is a compile error;
    # the dynamic path (through a Shared handle) must still fail:
    assert_eq(migrate_via_handle(&t, $tier1_vram), Err(VmemFailure::Engine(VmemEngineError::ERR_VMEM_PINNED_RELOCATION)));
    drop(g);
}

$bench: "vmem_alloc_free_4k_tier2"(iterations: 1_000_000, warmup: 10_000) {
    $own Buffer[uint8] b <- vmem_alloc[uint8](4096, $tier2_dram, 64).unwrap();
    black_box(&b);
}
```

Expected `$bench` envelope (design targets, bare metal): `vmem_alloc`+drop `4 KB` tier 2 `< 60 ns`; `vmem_pin`+drop `< 40 ns`; `vmem_alloc_async` for `2 MiB` returns to the caller in `< 1 us` (population completes later); `vmem_migrate` 2 MB tier 2 -> tier 1 over NVLink-C2C `~120 us` (bandwidth-bound).

## 17.7 Migration Table: C / C++ / Java / Python / Rust -> Vetra

| Task | C / POSIX | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| allocate | `malloc`, `calloc`, `aligned_alloc` | `new`, `std::make_unique`, `std::pmr` | `new`, `ByteBuffer.allocateDirect`, `Arena.allocate` | `bytearray`, `mmap.mmap(-1, n)` | `Box::new`, `Vec::with_capacity`, `alloc::alloc` | `vmem_alloc[T]` / `vmem_alloc_zeroed` / `allocate($vmem.<tier>)` |
| free | `free` | RAII | GC / `Arena.close` | refcount | `Drop` | `$drop` at scope end |
| resize | `realloc` | `vector::reserve/resize` | `ArrayList.ensureCapacity` | `list.append` | `Vec::reserve` | `vmem_realloc` |
| map file | `mmap`, `munmap`, `msync` | `boost::interprocess::mapped_region` | `FileChannel.map`, `MemorySegment.map` | `mmap.mmap(fd, ...)` | `memmap2::Mmap` | `vmem_map_file`, `vmem_sync` |
| protect | `mprotect`, `pkey_mprotect` | same | n/a | n/a | `region::protect` | `vmem_protect`, MPK via `PKEY` domains |
| advise | `madvise`, `posix_fadvise` | same | n/a | `mmap.madvise` | `memmap2::Advice` | `vmem_advise` |
| lock in RAM | `mlock`, `mlockall` | same | n/a | n/a | `region::lock` | `vmem_lock`, `vmem_alloc_secret` |
| NUMA | `mbind`, `numa_alloc_onnode` | `libnuma` | `-XX:+UseNUMA` | `os.sched_setaffinity` (no mem) | `libnuma` crate | `vmem_numa_hint` |
| huge pages | `MAP_HUGETLB`, THP | same | `-XX:+UseLargePages` | n/a | `MAP_HUGETLB` flag | `VmemAdvice::Huge`, `$page_bytes`, `$huge_1g` |
| pin for DMA | `mlock` + `ioctl` | `cudaHostRegister` | n/a | `torch.Tensor.pin_memory` | `cust::memory::LockedBuffer` | `vmem_pin` / `PageLockedBuffer` |
| device copy | `cudaMemcpy`, `hipMemcpy` | `thrust::copy` | n/a | `tensor.to("cuda")` | `cudarc` copy | `vmem_migrate` / `vmem_fill_async` (zero API difference between CPU and GPU pointers) |
| managed memory | `cudaMallocManaged` | same | n/a | n/a | `cust` unified memory | default (`$vmem` is unified; `vmem_share`) |
| arena / bump | custom | `std::pmr::monotonic_buffer_resource` | `Arena` | n/a | `bumpalo` | `ArenaAllocator` (`$std::mem::alloc`) |
| secure zero | `explicit_bzero`, `memset_s` | `OPENSSL_cleanse` | `Arrays.fill` (not guaranteed) | n/a | `zeroize` | `secure_zero`, `vmem_alloc_secret` |
| fork / CoW | `fork` | same | n/a | `os.fork` | `nix::fork` | not provided: use `$process` + `checkpoint`/`resume_ckpt`; CoW via `Origin +- Delta` |
| leak check | `valgrind --leak-check`, ASan LSan | same | heap dumps | `tracemalloc` | `Miri`, `cargo-valgrind` | `$sanitize: [leak, vmem]`, `vmem_stats` |

## 17.8 Mapping to the `$std::memops::vmem` Library Façade

| Engine symbol (this document) | Library symbol (`std-memory-ops-and-casting-library.md` Section 5) | Difference |
| :--- | :--- | :--- |
| `vmem_migrate(buf, target)` (ASYNC, returns `$handle`) | `vmem_migrate(region, from_tier, to_tier, async_dma)` (`Result[void, SystemError]`) | the library form takes an untyped byte region and an explicit source tier and can run synchronously (`async_dma = false`: parks the caller until completion, never blocks an OS thread); both reduce to one migration plan |
| `vmem_pin(buf) -> PinGuard` | `vmem_pin_pages(region, prefer_hugepages) -> Result[uint64, SystemError]` | the library returns a DMA bus address for foreign hardware; the engine form returns an RAII guard and never reveals a physical address (bus handle via `bus_handle(dev)`) |
| `vmem_prefetch(buf, tier, lookahead)` | `vmem_prefetch(region, locality_hint_0_to_3)` | cache-line hint vs tier-level staging |
| `vmem_checkpoint` / `vmem_restore` | `vmem_trigger_hw_checkpoint` / `vmem_resume_hw_checkpoint` | the library form returns the manifest; the engine form returns the sequence number |

> **PENDING CONVENTION (R2-B1-05)**: the two API layers return different error types (`VmemFailure` here, `SystemError` / `AnyError` in the library). Proposed: the library re-exports `VmemFailure` and adds `From[VmemFailure] for SystemError`; logged for the owner of `std-memory-ops-and-casting-library.md`.

---

# 18. REFERENCE SUPPLEMENT: CONTRACTS, ERROR CODES, EDGE CASES, PARITY & TEST GUIDANCE

## 18.1 Cross-Language Memory Safety & Virtual Memory Parity Matrix

| Capability | C | C++ | Python | Rust | Java | Vetra (`$vmem` + `$borrow_checker`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Ownership & lifetimes | manual (`malloc`/`free`) | RAII (`unique_ptr`, `shared_ptr`) | refcount + cyclic `gc` | compile-time affine ownership + lifetimes (`'a`) | tracing GC (`G1`/`ZGC`) | compile-time `$own`/`$move`/`$ref`/`$mut_ref`/`$lifetime` + generational `$gc`/`$dfrag` |
| Polymorphic allocators | custom `malloc` wrappers | `std::pmr::memory_resource` | `PyMemAllocatorEx` | `GlobalAlloc` / `Allocator` | off-heap `Arena` (FFM API) | `$vmem` 6-tier arenas (`$tier0_cache`..`$tier5_storage`) + `$tier_hint` |
| Virtual memory mapping | `mmap` / `VirtualAlloc` | same | `mmap` module | `libc::mmap` / `memmap2` | `FileChannel.map` / `MemorySegment` | 256-bit universal `$vmem` addressing (`compact_64` / `medium_128` / `extended_256`) |
| Hardware isolation | `mprotect` | `mprotect` | n/a | `mprotect` | `MemorySegment` scope | hardware guard pages + Intel MPK (`PKRU`) / ARM PKEY / MTE |
| Compaction / defrag | none (`jemalloc` arenas) | none | none (arena pools) | none | ZGC/G1 relocating GC | wait-free `__stackpointer__` + `$dfrag` with invariant logical `$vmem` addresses |
| Deduplication | KSM (OS-level) | n/a | string interning | n/a | G1 string dedup | `__vetragot__` canonical `Origin` + `+-delta` CoW deduplication |
| ECC / fault survival | `SIGBUS` / crash | `SIGBUS` / crash | crash | `SIGBUS` / crash | JVM `hs_err` crash | `CE`/`DUE` ECC quarantine + TMR parity + synchronous fallback (`E8312`) |
| Memory-model | C11 `memory_order` | C++11 `std::memory_order` | GIL | `core::sync::atomic::Ordering` | JMM | `MemoryOrder` (`Consume` aliases `Acquire`) |
| Sanitizers | ASan/MSan/UBSan/TSan, Valgrind | same | `tracemalloc`, `faulthandler` | Miri, ASan (nightly) | `-Xcheck:jni`, `jcmd GC.heap_dump` | `$sanitize: [address, undefined, thread, memory, leak, vmem, memtag, hwaddress]` |
| Checkpoint / restore | CRIU / DMTCP | same | `pickle` of data only | none standard | CRaC | single-slot AEAD hypercompressed checkpoint, cross-hardware resume |
| Pointer provenance | PNVI-ae-udi proposals, `uintptr_t` | `std::launder`, `start_lifetime_as` | n/a | strict provenance APIs | n/a | provenance = `(handle, epoch, perms)` keyed in `__addr_ref_table__`; strict-provenance API in std-memops |
| Not provided in Vetra | `alloca`-style unchecked stack growth, `brk/sbrk`, unchecked `realloc` aliasing | placement-new on foreign memory without `$unsafe`, `reinterpret_cast` aliasing | GIL | `forget`-leak as a safety feature (kept as `$unsafe` `ManuallyDrop`) | `Unsafe.allocateMemory` / JNI raw pointers | raw physical address access, conservative GC, OS-level overcommit semantics |

## 18.2 Contract Quick Index

The authoritative signatures are in Section 17; this index repeats the five historically documented intrinsics with their contract columns so existing cross-references keep working.

| Symbol / Intrinsic | Signature | Complexity | Thread-Safety | Memory Ownership | Exec |
| :--- | :--- | :---: | :--- | :--- | :---: |
| `vmem_alloc` | `$fn:"vmem_alloc"[T](usize count, VmemTier tier, usize align) -> Result[$own Buffer[T], VmemFailure]` | `O(1)` slab / `O(log P)` page | Lock-free per-core slab; epoch-synced | Transfers `$own` to caller; auto-reclaimed on `$drop` | `COMPUTE` |
| `vmem_pin` | `$fn:"vmem_pin"[T]($ref Buffer[T] buf) -> Result[PinGuard[T], VmemFailure]` | `O(1)` | Atomic refcount increment on `__addr_ref_table__` | Prevents `$dfrag` / `__stackpointer__` relocation until `PinGuard` drops | `SYNC-GATE` |
| `vmem_migrate` | `$async $fn:"vmem_migrate"[T]($mut_ref Buffer[T] buf, VmemTier target) -> Result[void, VmemFailure]` | `O(N)` async DMA | Wait-free logical pointer; serialized per-page migration | Logical `$vmem` address remains 100% invariant | `ASYNC` + commit gate |
| `vmem_prefetch` | `$fn:"vmem_prefetch"[T]($ref Buffer[T] buf, VmemTier target, uint32 lookahead) -> void` | `O(1)` enqueue | Wait-free SPSC ring enqueue | Non-owning hint; near-miss retained by locality | `ASYNC` |
| `vmem_checkpoint` | `$async $fn:"vmem_checkpoint"(str slot_id) -> Result[uint64, VmemFailure]` | `O(dirty_pages)` | Quiescent epoch snapshot (`got_epoch++`) | Writes hypercompressed snapshot to `$boot_hot_ckpt_zone` | `ASYNC` + durability fence |
| `vmem_stats` | `$fn:"vmem_stats"(VmemTier tier) -> VmemTierStats` | `O(1)` | Atomic relaxed snapshot | Value copy; zero allocation | `COMPUTE` |

## 18.3 Edge Cases & Required Behavior

1. **Zero-byte allocation (`count == 0`)**: Returns a valid non-null sentinel `$own Buffer[T]` aligned to `align`; dereferencing index `0` is a compile/runtime bounds error (`E0401`), never UB.
2. **Non-power-of-two alignment**: Rejected immediately with `VmemEngineError::ERR_VMEM_INVALID_ALIGNMENT` (must be a power of two `>= align_of[T]`).
3. **DMA while pinned vs. unpinned**: Unpinned buffers may be relocated transparently by `__stackpointer__`; hardware DMA engines MUST acquire `PinGuard[T]` so the physical frame stays fixed for the transfer duration.
4. **Fork / child process isolation**: `fork` is not provided; a spawned `$process` receives a fresh `task_namespace_id` and PKEY domain, and `__vetragot__` offsets and `MPK` keys are never inherited (a `$process` clone is created through `checkpoint` + `resume_ckpt`, which re-keys with `got_epoch++`), preventing cross-process offset leakage.
5. **ABA problem on lock-free slab reuse**: Mitigated by 64-bit `epoch_gen` tags inside `__addr_trans_table__` and `__addr_ref_table__` and by one-EBR-period quarantine of freed frames.
6. **Allocation inside a top-half ISR**: forbidden (`$noexcept` top halves cannot allocate); use a pre-allocated `$chan_ring` slot (Section 16.3).
7. **Out-of-memory in an infallible allocation (`allocate(...)` without `?`)**: walks the fallback chain, then compacts (`$dfrag`) once, then spills cold slabs; if still unsatisfiable the routine panics with an `E8304`/`E8309`-class diagnostic and the host controller checkpoints per Section 10 - the *process* does not receive `SIGKILL` from an OOM killer because `$vmem` is the only memory authority on the host.
8. **Reentrancy**: `vmem_*` calls are reentrant across routines; a `$drop` that itself allocates is allowed, but allocating from a `$drop` that runs during an `E8309` L5 flush is rejected (`ERR_VMEM_POLICY_VIOLATION`).
9. **Huge page splits under pin**: pinning a sub-range of a 2 MB page pins the whole page (`PinGuard.len()` still reports the requested range; `vmem_stats.pinned` counts whole pages).
10. **Tier absent on the host** (no GPU, no CXL): the descriptor marks the tier `absent`; `vmem_alloc(..., $tier1_vram, ..)` follows the chain, `vmem_alloc_exact` returns `ERR_VMEM_TIER_UNAVAILABLE`, and `$tier_hint(vram)` degrades silently to the next tier (with a one-time `$tc` telemetry note).
11. **Clock / time-travel**: checkpoint restore on a host whose wall clock is behind the checkpoint rejects `$ckpt_fault_retention_sec` arithmetic with a monotonic-clock fallback; retention is computed from the monotonic boot-adjacent counter stored in the superblock, not wall time.
12. **Concurrent migrate + free**: free wins; the migration plan observes `valid_bit == 0` at commit and aborts silently (the staged destination frame is released).

## 18.4 Error Codes, Registry Bands & Enums

All `$vmem` codes live in the `VMEM` band `E8300`-`E8399` of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) Section 8.6. Layout: legacy struct-style fault set `E8301`-`E8317` (codes kept verbatim), `E8318`-`E8319` reserved, `VmemErrc` `E8320..E8339` (owned by the std-errors library), **engine slot `E8340..E8379`** (owned by this document, symbolic `ERR_VMEM_*` variants), `E8380`-`E8399` free.

| Code | Name | Trigger Condition | Required Engine Behavior |
| :--- | :--- | :--- | :--- |
| `E0382` | `UseAfterMove` | Reading or borrowing a `$own` value after `$move` | Compile-time rejection in `$borrow_checker`; zero runtime overhead |
| `E0401` | index bounds | constant or checked index outside a `Buffer`/`Arr` | compile error when provable, otherwise `MemoryOutOfBoundsError` |
| `E0502` | `AliasingXorMutability` | Creating `$mut_ref` while `$ref` or another `$mut_ref` is live | Compile-time rejection; suggests scope split |
| `E8301` | `StaleAddrRefError` | dereference of a reference invalidated by free/flush (`valid_bit == 0`) | trap, structured error, reference tombstoned |
| `E8302` | `IllegalRelocatedAccessError` | operand read mid-flight across relocation outside the protocol | trap + retry through the translation record; fails after one retry |
| `E8303` | `AddrTransMissError` | logical address has no translation record | trap; classified as stale or forged |
| `E8304` | `CompactionOomExhaustedError` | compaction/spill cannot create headroom | escalate to `E8309` L2/L4 containment |
| `E8305` | `ElasticRouteSaturatedError` | no unit/tier can accept the rerouted work | throttle `$p1`/`$p2`; report to `$tc` |
| `E8306` | `ForbiddenVetraGotAccessError` | User/runtime code attempts to read/mutate `__vetragot__` | Hardware trap (`PROT_NONE` / `PKRU=0`) + compile-time reject (`E0801..E0808`) |
| `E8307` | `ForbiddenPhysicalAddressError` | fabricate/cast/dereference a raw physical address | `#PF`/`#GP` translated; operation rejected |
| `E8308` | `GotEpochExpiredError` | use of a pre-rotation physical offset | reject; fresh handle lookup required |
| `E8309` | `CatastrophicVmemFallbackError` | L4/L5 containment engaged (`#DF`, `#MC`, dual saturation) | WAL + contained fallback, never silent panic |
| `E8310` | `HostSingletonCollisionError` | second host controller attempts to attach | attach refused (split-brain blocked) |
| `E8311` | `ClonePoolExhaustedOrFaultError` | clone capacity exhausted or clone fault | lease revoked, work stolen |
| `E8312` | `HardwareEccUncorrectableError` | `DUE` multi-bit ECC error during DMA or slab read | Quarantines physical bank, fails over to TMR/parity replica, enters sync fallback |
| `E8313` | `CatastrophicShutdownCheckpointError` | emergency flush cannot complete inside the PLP window | previous slot remains the recovery point |
| `E8314` | `CheckpointRestoreCorruptOrIncompatibleError` | AEAD tag or CRC32C mismatch on `$boot_hot_ckpt_zone` restore | Falls back to prior verified epoch slot; never loads partial state |
| `E8315` | `ERR_VMEM_FROZEN_SLAB_WRITE` | Backward/optimizer write targets a frozen quantized slab | Deterministic fault before shared weights are corrupted; write rejected |
| `E8316` | `ERR_VMEM_ALLOCATED_SPACE_VIOLATION` | Mapping touches OS/foreign-allocated physical memory | MMU boundary filter rejects insertion; halts offending op cleanly |
| `E8317` | `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` | Single-slot hypercompressed checkpoint exceeds reserved boot zone | Compacts dead gaps via `__stackpointer__` and retries once before returning `Err` |
| `E8340`-`E8379` | `VmemEngineError` variants (below; `E8356`-`E8358` added by Section 19) | see enum | see enum |

```vetra
# Legacy fault set E8301..E8317: struct-style, codes kept verbatim (registry sec. 8.6).
$struct: VmemFaultCode {
    u32 code;
    str error_id;                       # always "E" + code
    str symbol;
}
$const: VmemFaultCode StaleAddrRefError                <- VmemFaultCode { code <- 8301u, error_id <- "E8301", symbol <- "StaleAddrRefError" };
$const: VmemFaultCode IllegalRelocatedAccessError      <- VmemFaultCode { code <- 8302u, error_id <- "E8302", symbol <- "IllegalRelocatedAccessError" };
$const: VmemFaultCode AddrTransMissError               <- VmemFaultCode { code <- 8303u, error_id <- "E8303", symbol <- "AddrTransMissError" };
$const: VmemFaultCode CompactionOomExhaustedError      <- VmemFaultCode { code <- 8304u, error_id <- "E8304", symbol <- "CompactionOomExhaustedError" };
$const: VmemFaultCode ElasticRouteSaturatedError       <- VmemFaultCode { code <- 8305u, error_id <- "E8305", symbol <- "ElasticRouteSaturatedError" };
$const: VmemFaultCode ForbiddenVetraGotAccessError     <- VmemFaultCode { code <- 8306u, error_id <- "E8306", symbol <- "ForbiddenVetraGotAccessError" };
$const: VmemFaultCode ForbiddenPhysicalAddressError    <- VmemFaultCode { code <- 8307u, error_id <- "E8307", symbol <- "ForbiddenPhysicalAddressError" };
$const: VmemFaultCode GotEpochExpiredError             <- VmemFaultCode { code <- 8308u, error_id <- "E8308", symbol <- "GotEpochExpiredError" };
$const: VmemFaultCode CatastrophicVmemFallbackError    <- VmemFaultCode { code <- 8309u, error_id <- "E8309", symbol <- "CatastrophicVmemFallbackError" };
$const: VmemFaultCode HostSingletonCollisionError      <- VmemFaultCode { code <- 8310u, error_id <- "E8310", symbol <- "HostSingletonCollisionError" };
$const: VmemFaultCode ClonePoolExhaustedOrFaultError   <- VmemFaultCode { code <- 8311u, error_id <- "E8311", symbol <- "ClonePoolExhaustedOrFaultError" };
$const: VmemFaultCode HardwareEccUncorrectableError    <- VmemFaultCode { code <- 8312u, error_id <- "E8312", symbol <- "HardwareEccUncorrectableError" };
$const: VmemFaultCode CatastrophicShutdownCheckpointError <- VmemFaultCode { code <- 8313u, error_id <- "E8313", symbol <- "CatastrophicShutdownCheckpointError" };
$const: VmemFaultCode CheckpointRestoreCorruptOrIncompatibleError <- VmemFaultCode { code <- 8314u, error_id <- "E8314", symbol <- "CheckpointRestoreCorruptOrIncompatibleError" };
$const: VmemFaultCode ERR_VMEM_FROZEN_SLAB_WRITE       <- VmemFaultCode { code <- 8315u, error_id <- "E8315", symbol <- "ERR_VMEM_FROZEN_SLAB_WRITE" };
$const: VmemFaultCode ERR_VMEM_ALLOCATED_SPACE_VIOLATION <- VmemFaultCode { code <- 8316u, error_id <- "E8316", symbol <- "ERR_VMEM_ALLOCATED_SPACE_VIOLATION" };
$const: VmemFaultCode ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED <- VmemFaultCode { code <- 8317u, error_id <- "E8317", symbol <- "ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED" };

# New symbolic members of this document: enum slot E8340..E8379, absolute discriminants.
@error_band("E8340..E8379")
$enum: VmemEngineError : uint16 {
    ERR_VMEM_INVALID_ALIGNMENT = 8340,      # align not a power of two, < align_of[T], or > 1 GB; misaligned atomic
    ERR_VMEM_SIZE_OVERFLOW,                 # 8341  count * size_of[T] overflows usize / exceeds the arena
    ERR_VMEM_TIER_UNAVAILABLE,              # 8342  tier absent on this host or unreachable by the requesting unit
    ERR_VMEM_FALLBACK_CHAIN_EXHAUSTED,      # 8343  every tier of the permitted chain is full
    ERR_VMEM_POLICY_INVALID,                # 8344  policy rejected (mixed pointer widths, unknown key, bad threshold)
    ERR_VMEM_POLICY_VIOLATION,              # 8345  operation forbidden by the active policy (secret tier rule, resurrection, ...)
    ERR_VMEM_PIN_QUOTA_EXCEEDED,            # 8346  pinned/locked bytes exceed $pin_quota / $lock_quota
    ERR_VMEM_PINNED_RELOCATION,             # 8347  migrate/compact/realloc requested on a pinned slab
    ERR_VMEM_NOT_OWNER,                     # 8348  task_namespace_id does not own the handle
    ERR_VMEM_PROTECTION_CONFLICT,           # 8349  protect/share request conflicts with PKEY, frozen flag or coherence domain
    ERR_VMEM_WX_VIOLATION,                  # 8350  Write|Exec requested or exec of a writable page
    ERR_VMEM_TAG_MISMATCH,                  # 8351  memory-tag (MTE) colour mismatch
    ERR_VMEM_POISONED_POINTER,              # 8352  dereference of a pointer that left its provenance range
    ERR_VMEM_MAP_FAILED,                    # 8353  file/shared mapping failed
    ERR_VMEM_CHECKPOINT_NOT_FOUND,          # 8354  restore found no valid superblock
    ERR_VMEM_QUARANTINED_BANK,              # 8355  request insists on a retired/quarantined frame
    ERR_VMEM_CAPABILITY_INVALID,            # 8356  capability record malformed or inconsistent (Section 19.2)
    ERR_VMEM_ASYNC_QUEUE_FULL,              # 8357  request queue of an async operation is full (Section 19.8)
    ERR_VMEM_BACKEND_CALL_FAILED            # 8358  every backend of the chain refused the call (Section 19.3)
}

# Umbrella error of every fallible $vmem operation (cf. AlgebraFailure in the tensor/container docs).
$enum: VmemFailure {
    Fault(VmemFaultCode),                   # E8301..E8317
    Errc(VmemErrc),                         # E8320..E8339  (std-errors-library.md Section 14)
    Engine(VmemEngineError)                 # E8340..E8355
}
```

Compile-time borrow-checker diagnostics (`E0382`, `E0502`, `E2104`, `ERR_BORROW_*` of Section 3.7) are not `$vmem` runtime errors and are not members of `VmemFailure`.

## 18.5 Pure-Vetra Worked Example: Pinned Zero-Copy DMA Staging

```vetra
$struct: $state_dma_idle {
    uint64 slot_id;
}

$struct: $state_dma_pinned {
    uint64 slot_id;
    uint64 byte_len;
}

$struct: $state_dma_completed {
    uint64 slot_id;
    uint64 crc32c;
}

# Edge-list (Form E): every state is its own $struct; transitions are driven by events, so no free guard variables exist.
$stmac: ($name <- "vmem_dma_stage_fsm"; $model <- "finite-state-machines") {
    $states: [$struct:$state_dma_idle, $struct:$state_dma_pinned, $struct:$state_dma_completed];
    $init: $struct:$state_dma_idle;

    $transition: (from: $state_dma_idle,   to: $state_dma_pinned,    on: pin_committed);     # raised after the vmem_pin SYNC-GATE succeeds
    $transition: (from: $state_dma_pinned, to: $state_dma_completed, on: dma_irq_completed);  # raised by the $intr_cycle DMA completion IRQ
}

$fn:"stage_tensor_dma"(usize elems) -> Result[uint64, VmemFailure] {
    $own Buffer[float32] buf <- vmem_alloc[float32](elems, $tier2_dram, 64)?;
    $var: PinGuard[float32] pinned <- vmem_pin[float32](&buf)?;     # SYNC-GATE: pin commit
    vmem_prefetch[float32](&buf, $tier1_vram, 2);                   # ASYNC hint, never fails
    $var: uint64 staged_bytes <- (elems * 4) as uint64;
    # `pinned` drops first (reverse declaration order), releasing the __addr_ref_table__ pin; then `buf` is freed.
    $ret Ok(staged_bytes);
}
```

## 18.6 Performance, Platform & Test Guidance

- **Performance notes**: Keep hot working sets in `$tier0_cache` / `$tier1_vram`; avoid cross-NUMA `vmem_migrate` inside tight loops; batch `vmem_prefetch` with lookahead `K >= 2` so DMA latency hides behind compute; prefer `vmem_alloc_zeroed` over `alloc` + loop-fill (fresh zero pages cost nothing); group short-lived objects in an `ArenaAllocator` epoch (one `reset()` instead of `N` frees); pin once and reuse the `PinGuard` for repeated launches instead of pin/unpin per kernel.
- **Platform notes**: x86-64 uses Intel MPK (`WRPKRU` < 20 cycles) for zero-syscall domain switches; ARM64 uses PKEY/MTE tag checks; GPU/MPU targets rely on `__addr_trans_table__` P2P BAR mappings; unified-memory targets alias tiers 1 and 2 (Section 13.1); Windows/macOS hosts map `vmem_protect`/`vmem_map_file` to `VirtualProtect`/`CreateFileMapping` and `mach_vm_protect`/`mmap`.
- **Test & benchmark guidance**: Run `$asan`, `$msan`, and `$ubsan` builds on all `$unsafe`/DMA boundaries; run with `$sanitize: [vmem, memtag]` to validate tier tags, allocated-space and checkpoint quota (`E8301`-`E8317`); use `$bench` with `$measure: ["tlb_misses", "page_faults", "dma_bw_gbps"]`; fuzz `vmem_alloc`/`vmem_migrate` interleavings under `$tc` stress with `$fuzz`.

## 18.7 Test & Benchmark Catalog

| Area | Test (`$test` / `$fuzz` / `$bench`) | Pass condition |
| :--- | :--- | :--- |
| Borrow checker | one compile-fail case per row of Section 3.7 | exact diagnostic id + fix-it |
| Alignment/size | `vmem_alloc` with `align in {0, 3, 4096, 2 GB}`, `count = usize::MAX` | correct `ERR_VMEM_INVALID_ALIGNMENT` / `ERR_VMEM_SIZE_OVERFLOW`, never a wrap |
| Fallback chain | exhaust tier 1, request tier 1 | default allocator lands in tier 2 (`tier()` reports it); `vmem_alloc_exact` errors |
| Pinning | pin + `page_migrate` + `$dfrag` storm | pinned address constant, migration skipped |
| Relocation protocol | 64 reader routines hammer a slab while the mover migrates it 10^5 times | zero stale reads; `epoch_gen` strictly monotonic |
| Dedup | create `N` identical + near-identical pages, write to each | siblings unchanged; `saved_bytes` matches; CoW latency floor honoured |
| GOT rotation | rotate at `1 ms` for `10^6` rounds under load | no valid handle fails; stale offset always `E8308` |
| ECC | inject CE storm / DUE (software fault injector) | page retired, no data loss, `E8312` only with all replicas failed |
| Checkpoint | kill -9 at random points during checkpoint write (power-loss simulator) | restore always yields the previous or the new consistent slot; tampered tag -> `E8314` |
| Guard pages / MPK | write to guard, frozen slab, wrong PKEY | exact error per Section 11.4, process survives |
| Fuzz | `$fuzz` over `vmem_alloc/realloc/migrate/protect/advise` op sequences with a model checker | no invariant I1-I7 violation |
| Bench | `vmem_alloc`+free `4 KB`, `vmem_pin`, `vmem_migrate 2 MB`, `page_migrate` storm, translation lookup | within the Section 17.6.3 envelope |

## 18.8 Upstream Surfaces Triaged for this Document

| Upstream | Surface | Disposition |
| :--- | :--- | :--- |
| C / POSIX | `malloc` family, `mmap`/`mprotect`/`madvise`/`mlock`/`mremap`/`msync`/`mincore`, `posix_memalign`, `brk` | mapped (Section 17.7); `brk`, `mremap` MAYMOVE aliasing, `mincore` page-residency probing: **not provided** (residency is `vmem_stats`) |
| Linux mm | NUMA `mbind`/`set_mempolicy`, hugetlb/THP, `userfaultfd`, KSM, zram/zswap, DAMON, `memfd`, `process_vm_readv`, cgroup v2 `memory.*` | NUMA/hugetlb/zram/KSM concepts folded into tiers, policy and dedup; `userfaultfd` realised as `$tc` lazy population; cross-process `process_vm_*` **not provided** (tenant isolation) |
| C++ `<memory>` | `unique_ptr`, `shared_ptr`, `weak_ptr`, `pmr`, `align`, `launder`, `start_lifetime_as`, `assume_aligned` | mapped (Section 3.8, 2.5.3); `launder` replaced by provenance rules |
| Java | `java.lang.foreign` (`Arena`, `MemorySegment`, `Linker`), `ByteBuffer`, `Unsafe`, G1/ZGC/Shenandoah, `Cleaner`, `Reference` types | Section 7.4 + Section 17.7; `Unsafe` **not provided** (`$unsafe` is checked) |
| Python | `gc`, `weakref`, `tracemalloc`, `mmap`, `ctypes`, `memoryview` | Section 7.4, 17.7, 18.1 |
| Rust | ownership/borrowing, `Box`/`Rc`/`Arc`/`Pin`/`Cell`/`RefCell`/`MaybeUninit`/`ManuallyDrop`, `alloc::alloc`, `Allocator`, strict provenance, Miri | Sections 3, 2.5.3, 17; `Rc` **not provided** (atomic or frozen sharing only) |
| Hardware | MPK/PKU, LAM, CET, MTE, BTI, PAC, POE, CHERI, PMP, IOMMU ATS/PRI, CXL, HMM, UVM, ECC/chipkill, TRR | Sections 2.5.2, 10.5, 11.4-11.5, 13 |
| Allocators / sanitizers / tools | jemalloc, tcmalloc, mimalloc, scudo, hardened_malloc, ASan/HWASan/MSan/UBSan/TSan/KASAN/GWP-ASan, Valgrind, CRIU/DMTCP | Sections 2.5.4, 11.5, 10.6, 18.7 |

## 18.9 Cross-Links
[`compilation-engine.md`](compilation-engine.md) · [`execution-engine.md`](execution-engine.md) · [`process-and-hardware-control.md`](process-and-hardware-control.md) · [`security-and-cryptography.md`](security-and-cryptography.md) · [`tensor-engine.md`](tensor-engine.md) · [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) · [`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) · [`../conventions/containers-and-constants.md`](../conventions/containers-and-constants.md) · [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) · [`../std/core/std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) · [`../std/systems/std-interrupts-library.md`](../std/systems/std-interrupts-library.md)

> **RESOLVED (owner decision 2026-11-19): non-atomic dtype and container memory rules.** Per [`vmem-compressed-succinct-store-note.md`](vmem-compressed-succinct-store-note.md) (§5 and §6, with the added rows for `$frac`, `$decimal`, `str16`/`str32` and `$stack`) and `.dmp/.fmt/vetra-dtypes.md` §7 and `.dmp/.fmt/vetra-containers.md` §9: empty values never allocate (`capacity == 0`); owned growth is geometric (`str` from `16` bytes, `$list` from `8`, `$stack` `max(capacity * 2, top + additional)`); borrowed views and slices are zero-allocation `$vmem` descriptors; `$cmplx`, `$frac`, record collections store as SoA columns; `$secret` data is never compressed or deduplicated (`ERR_VMEM_POLICY_VIOLATION`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.


---

## 18.10 Compressed `$vmem` Safety Rules (add-only, 2026-11-20)

The compression engine (`platform/vvm/compression`, [`../platform/vvm/16-compression-engine-scope-and-layering.md`](../platform/vvm/16-compression-engine-scope-and-layering.md) to [`24`](../platform/vvm/24-compression-gap-list.md)) implements `$tier4_zram` and the scan-capable and swapped forms of the compressed store note. Rules it adds to this document (full text: [`../platform/vvm/21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) Section 9):

1. **Levels, not tiers**: `cl_raw`, `cl_scan`, `cl_packed` (the `$tier4_zram` contract), `cl_swapped` (`$tier5_storage`); the six canonical tiers are unchanged.
2. **Bounds**: every decode writes only inside the declared `raw_len`; sizes and table lengths are validated before the first output byte; windows are checked as `start <= n && len <= n - start`.
3. **Bombs**: per-frame cap `2^26` bytes, per-codec ratio cap, expansion checks before output, per-tenant quota of live decoded scratch (default the smaller of `64 MiB` and `5 percent` of the tenant's `$tier2_dram`).
4. **Zeroization**: decoded scratch, mutable-window buffers and tenant dictionaries are `secure_zero`ed on release; frame slabs reused by another tenant are zeroed first.
5. **Tamper and corruption**: `crc32c` at promotion and mount and by scrub; AEAD verified before decode for sealed swapped frames; a failing segment is marked bad and never yields stale or partial data.
6. **Secrets** (Section 1.3.1) are never compressed, quantized, dictionary-trained or deduplicated; a mixed allocation is refused at creation.
7. **Pinning**: pinning a region promotes its compressed segments to `cl_raw` first; a view pin pins frames only; pinned segments never go below `cl_scan` or to `cl_swapped`.
8. **Cross-tenant**: compressed frames are never deduplicated across tenants and never carry `Origin +- Delta` deltas; segments belong to one tenant.
9. **No faults**: a corrupt or hostile frame yields a status, never a process fault (Section 10.3 law).
10. **Errors**: new codes in the proposed band `E8380..E8399` (`VmemCompressError`, **PENDING owner confirmation**; the umbrella `VmemFailure` would gain `Compress(VmemCompressError)`); the existing `E8315`, `E8344`, `E8345`, `E8346`, `E8347` apply unchanged.


---

## 18.11 Exploit-Class Prevention for `$vmem` and Memory Safety (add-only, 2026-11-20)

This section maps five public vulnerability classes onto the rules of this document. For each: the mechanism, the exposure of `$vmem` and the memory-safety rules (including the compressed levels of Section 18.10), the rule that closes it, and the verification obligation. Rule ids `MSX-n` are local to this section. Tests are **requirements**; none is claimed to exist unless a repository path is named. Gaps are listed as open items (Section 18.11.7).

### 18.11.1 Trusted length field: buffer over-read (Heartbleed class)

- **Mechanism**: a peer states a length (a payload size, count, offset) and the implementation copies that many bytes from a buffer that holds fewer; the surplus is adjacent memory (keys, other tenants' data) returned to the peer.
- **Exposure here**: every `$vmem` consumer that decodes a stored structure: compression frames (`raw_len`, `elem_count`, `params_len`, `payload_len`, table lengths, LZ back-reference distance and length, run lengths), value containers (count `K`, element width `N`, chunk lengths), VBF and DCVBF records, translation and reference table records (Section 8.4), checkpoint images (Section 10.5), views and `$pslice` windows (`start`, `len`), rank/select directories and offsets of succinct structures.
- **Already protected**: bounds checks on every slice and array access are never removed by a profile (`directives-and-build-profiles.md`: bounds checks are not controlled by `$overflow_checks`); fat pointers carry length; `$unsafe` is checked, not `Unsafe`; freed scratch is zeroed (Section 18.10 rule 4) so a stale-buffer over-read leaks nothing; the value container decoder checks the payload against the remaining buffer before any allocation (`unified-value-container-format.md` Section 9, with checked `K * N`); the compression frame decode order of `../platform/vvm/17-compression-codec-catalog-and-frame-formats.md` Section 2 validates sizes before the first output byte; every window is `start <= n && len <= n - start` (Section 18.10 rule 2).
- **Rules**:
  - **MSX-1**: no length, count or offset read from bytes is used to allocate, copy, index or loop before it has been compared with the real size of the buffer that must contain what it describes; the comparison is written in the subtraction form (`len <= n - pos`), never `pos + len <= n`.
  - **MSX-2**: all arithmetic on decoded quantities (`K * N`, `base + count * stride`, `pos + len`, shifts by decoded amounts) is overflow-checked or proven in range; an overflow is a status, not a wrap.
  - **MSX-3**: a copy whose source is a view never exceeds the view's own length, whatever the descriptor says; the length of a reply is derived from bytes actually read, never echoed from the request.
  - **MSX-4**: a decoder consumes exactly the bytes it was given: trailing bytes after the last element, non-zero padding and reserved bits set are errors (`ERR_CMP_BAD_FRAME`, `ERR_VALUE_CONTAINER_RESERVED_BITS_SET`), because a parser that tolerates surplus bytes lets two parsers disagree.
  - **MSX-5**: a hostile length costs one comparison: limits (Section 18.10 rule 3; value container Section 9.1 untrusted column) are checked before work proportional to the length.
- **Verification obligations**: for every decoder of stored or transferred structures: hostile length (`0`, `1`, `n`, `n + 1`, `2^32 - 1`, `2^63`, `2^64 - 1`), truncation at every byte offset, one trailing byte, each reserved bit set, an offset pointing before the start and past the end, and a length that makes `pos + len` wrap; each must return a registered status (`ERR_CMP_BAD_FRAME`, `ERR_CMP_OUTPUT_LIMIT`, `ERR_VALUE_CONTAINER_TRUNCATED_INPUT`, `ERR_VALUE_CONTAINER_SIZE_OVERFLOW`) with no write outside the destination and no read outside the source. Native lowering tests must show that an out-of-range index and a lying length trap with the registered bounds error and not read memory (requirement; the existing lowering case `tests/platform/vdk/lowering/cases/bounds_trap.vbfs` covers the single trap, the length-lie sweep is open).

### 18.11.2 Evaluation of data as code (Log4Shell and Shellshock classes)

- **Mechanism**: Log4Shell: logged text is re-scanned at runtime for `${...}` lookups, one of which (JNDI) loads remote code. Shellshock: an environment variable value is parsed by the shell as program text, so data becomes commands; shell-string command construction has the same failure.
- **Exposure here**: low by construction, but three places need a rule. (1) Diagnostics, trap messages and `$vmem` fault records interpolate addresses, tier names, tenant ids and error ids into text. (2) The controller keys and environment-style configuration of Section 2.4 and 17 (`$vmem` controller parameters, `$tier_hint`) are read from the top-of-file environment declarations and, in the launcher, from process environment. (3) Helper processes (a CXL or storage agent, a `page_migrate` helper) could be started from a command string.
- **Already protected**: `f"..."` interpolation is resolved at compile time and checked (`../conventions/strings-and-encoding.md`, compile-time checked interpolation; injection note); runtime formatting is by typed arguments; `$comptime`/`$const` evaluation runs in a sandbox without I/O (`../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md`).
- **Rules**:
  - **MSX-6**: no `$vmem` diagnostic, log or fault record text is ever scanned for lookup, expansion or format directives after it is produced; stored strings (tenant names, labels, filenames inside a store image) are inert bytes when printed, and control characters in them are escaped on output.
  - **MSX-7**: an environment variable or a configuration value is an inert string. It is never parsed as code, never expanded recursively, never used to select a type, a function or a library by name; a value that is parsed (a size, a tier number) goes through the strict integer parser and a bad value is an error, not a default.
  - **MSX-8**: a helper process is started from an argument vector (program path plus an array of arguments), never from a single command string, and with an explicit environment; the authority to start it is a capability held by the controller (Section 9), not ambient.
  - **MSX-9**: the engine performs no network or file lookup as a side effect of formatting, logging or decoding a store.
- **Verification obligations**: a fault record and a log call with the payloads `${jndi:ldap://x}`, `$(id)`, `%n%s%s`, `{0}`, and `\x1b]0;` in a tenant label must print literally; environment values containing `() { :;}; cmd`, newlines, `=` and NUL must be rejected or carried as inert text; a static check that the engine sources contain no API taking a single command string (open item OI-2).

### 18.11.3 Insecure deserialization and implicit execution (React2Shell class)

- **Mechanism**: a wire payload is deserialized by instantiating types or calling constructors named in the data, walking prototype chains (`__proto__`, `constructor`), or yielding an object that a runtime treats as awaitable (a `then` member), so attacker data selects code that runs.
- **Exposure here**: stored structures that name something: codec ids in frames, `dtype_tag`, container domain and subtype, extension domains 8 to 63 and user domains 32 to 63 of the value container, `chained` frames (a chain of codecs), checkpoint images that restore objects, dictionaries and grammar rules (`repair_grammar`) that reference other rules, and `$stmac` state tables (Section 12) restored from a store.
- **Already protected**: the value container is data-only: domains, subtypes and widths are closed tables, user domains are refused in the untrusted profile, secret key domains, absolute addresses and OS handles are refused (`unified-value-container-format.md` Section 9.1); the compression frame names a codec by a closed numeric id and an unknown id is `ERR_CMP_UNKNOWN_CODEC`; `chain` depth is bounded; decoders depend only on the frame and a named dictionary or model (`../platform/vvm/22-compression-determinism-errors-performance-and-tests.md` Section 1 rule 7).
- **Rules**:
  - **MSX-10**: decoding a stored structure is data-only and schema-driven: the schema (a closed table known to the decoder at build time) decides which field has which type; no decoder instantiates a type, calls a constructor, loads a library, or resolves a function or class from a name or address found in the data.
  - **MSX-11**: a dictionary or table found in the data is an index space, not a namespace: keys of a decoded map are looked up in the map and never in the object or method table of the runtime; a key spelled `__proto__`, `constructor`, `then`, `__init__` or similar is an ordinary key with no effect on dispatch.
  - **MSX-12**: no member name has implicit meaning to the runtime on a data value: awaiting, iterating, formatting, comparing, hashing and dropping are dispatched by the static type, never by the presence of a member of that name in data; there is no duck-typed thenable.
  - **MSX-13**: decoded rule graphs (grammar rules, codec chains, LOUDS or CSR indexes, translation tables) are checked acyclic and of bounded depth and total expansion before use; a reference to a rule or entry number outside the table is an error.
  - **MSX-14**: a checkpoint or store image restores only inert data of closed types; code pointers, function ids and handles are re-created by the loader from its own tables, never read from the image.
- **Verification obligations**: frames with unknown, reserved and out-of-range `codec_id`, `dtype_tag`, domain and subtype; a chain deeper than the cap; a grammar with a self-referencing rule and with a rule number beyond the table; a map with keys `__proto__`, `constructor`, `then`; an image containing a function id: each rejected with a registered status and no effect.

### 18.11.4 Decompression and expansion amplification

- **Mechanism**: a small input declares or produces a very large output (zip bomb, back-reference loop, grammar that doubles per level), exhausting memory or time; a declared output size smaller than the real one overflows the destination.
- **Exposure here**: all codecs of the compression engine (LZ back-references in `lz_four`, `zstd`, `vlz`; `rle` runs; `repair_grammar`; `token_rank`; `rank_pack` widths), the compressed wrapper of the value container (Section 4.1.1), `$tier4_zram` promotion.
- **Already protected**: per-frame cap `2^26` bytes, per-codec ratio cap and expansion checks before output, tenant quota of live decoded scratch (Section 18.10 rule 3); every write bounded by `raw_len` (rule 2); `ERR_CMP_OUTPUT_LIMIT`, `ERR_CMP_QUOTA_EXCEEDED`.
- **Rules**:
  - **MSX-15**: the output limit is enforced as output is produced, not only from the declared `raw_len`; a back-reference is valid only if its distance is at least 1 and not beyond the bytes already produced, and its length does not pass the declared end; the decoder ends with exactly `raw_len` bytes produced and the whole payload consumed (MSX-4).
  - **MSX-16**: decoder work is bounded by a function of the input size and the declared output size (no unbounded loop on a rule or chain); the bound is recorded per codec next to its ratio cap.
- **Verification obligations**: the `bombs` group of the compression test strategy (document 22 Section 4) with maximal-ratio inputs per codec, zero distance, distance beyond the produced bytes, overlapping copies, declared `raw_len` one smaller and one larger than the produced size.

### 18.11.5 Authority boundaries and untrusted storage

- **Mechanism**: ambient authority (any code may open files, sockets or map memory) turns any parser bug into full compromise; unauthenticated frames let an adversary choose what the decoder sees.
- **Exposure here**: `$tier5_storage` demand paging (`mmap`, `io_uring`, GPUDirect), `$tier3_cxl` shared pools, cross-tenant frames, the sealed `__vetragot__` and translation tables (Section 8, 9).
- **Already protected**: `$vmem`-only addressing and no physical addresses in user code (Section 1.2); tenants' segments are never shared (Section 18.10 rule 8); AEAD is verified before decode for sealed swapped frames and `crc32c` is checked at promotion and mount (rule 5, and `crc32c` is documented as corruption detection only); secrets are never compressed (rule 6); a corrupt frame yields a status, never a fault (rule 9).
- **Rules**:
  - **MSX-17**: a frame or image that crosses a trust boundary (storage, CXL pool, network, another tenant's page) is authenticated before it is decoded; `crc32c` alone is never accepted as authentication for such input.
  - **MSX-18**: access to storage, mappings and helper processes is by capability: an object held by the controller or passed to the function, naming the exact region, file or process and the allowed rights (read, write, map, execute); decoding code receives bytes and a destination, never a path or a handle it could open on its own.
  - **MSX-19**: a store image mounted read-only stays read-only for all views; a mapping is never writable and executable at once.
- **Verification obligations**: a swapped frame with one flipped ciphertext bit, a replayed older frame, a frame from another tenant: `ERR_CMP_TAMPER` or `ERR_VMEM_*` before any output; a decoder compiled with no I/O import, checked by the import list of its unit.

### 18.11.6 Trusting trust: reproducible builds and diverse double-compiling

- **Mechanism**: a compromised compiler inserts a defect into the programs it compiles, including later compilers, so source review of the engine proves nothing; the defense is a build whose output is a pure function of its inputs and a second, independently derived compiler whose output can be compared (diverse double-compiling).
- **Exposure here**: the `$vmem` engine, the borrow checker, the bounds-check lowering and the compression engine are produced by the Vetra toolchain; a tampered toolchain could drop a bounds check or a limit.
- **Already protected**: the bootstrap chain from an assembly seed with byte-identical second and third generations, and the DDC analysis, are specified in [`../platform/vdk/12-bootstrap-and-reproducible-builds.md`](../platform/vdk/12-bootstrap-and-reproducible-builds.md) (Sections 3, 8, 10) with the second chain state in [`../platform/vdk/17-bootstrap-chain-state.md`](../platform/vdk/17-bootstrap-chain-state.md); compression frames are produced by pure encoders (document 22 Section 1).
- **Rules**:
  - **MSX-20**: the build of the `$vmem` engine and of the compression engine is reproducible: no timestamps, absolute paths, random seeds, environment or locale dependence, iteration over unordered containers, or thread-count dependence reaches an output; two builds in different directories, at different times and with different `umask` and environment produce identical bytes.
  - **MSX-21**: the release of the engine records the hashes of its inputs and outputs, and a release is accepted only if the output was reproduced by an independent path (the seed-built bootstrap compiler and the front end, VBF and lowering chain are two such paths; a C reference build of a small subset is a third); the fraction of the engine that is verified by the second path is stated in the release record and is not rounded up.
  - **MSX-22**: bounds checks, overflow-checked arithmetic and the limits of Section 18.11.1 are present in the compiled engine as an auditable property: a conformance program set (index past the end, lying length, overflowing sum) is compiled by each independent path and each compiled program must trap with the registered status.
- **Verification obligations**: a build-twice comparison of the engine units; a scan of the outputs for embedded timestamps, absolute paths and seeds; the conformance programs of MSX-22 on each compiler path.

### 18.11.7 Open items

| Id | Item |
| :-: | :--- |
| OI-1 | The rule texts above are not yet enforced by a lint over the engine sources (no API that re-parses lookups, no single-string process start, no raw pointer intrinsic outside an unsafe-marked unit); the unit-level `$unsafe` marker is not defined in the bootstrap compiler (it rejects `$unsafe` as an unknown keyword). |
| OI-2 | No fuzz or mutation harness exists for the compression frame, value container and VBF decoders; the requirements of 18.11.1 and 18.11.4 are not yet tests. |
| OI-3 | The ratio cap per codec (MSX-16) and the work bound per codec are not tabulated in the codec catalog. |
| OI-4 | The release record of MSX-21 (hashes, verified fraction) has no format; `../platform/vvm/22-compression-determinism-errors-performance-and-tests.md` Section 1 rule 9 lists the manifest place as PENDING. |
| OI-5 | The authentication boundary of MSX-17 for `$tier3_cxl` pools shared between nodes has no specified key hierarchy. |
| OI-6 | Capability objects for storage and mapping (MSX-18) are specified here in principle only; the standard library I/O layer still uses free functions over raw descriptors. |

> **Kernel build (2026-12-03)**: OI-4: the release record is a text of lines `vmem_release 1`, `input <sha256> <relative name>`, `output <sha256> <relative name>`, `reproduced <n> of <m>`, `verified_permille <v>` (rounded down); `vm_release_*` writes it and `tests/vdk/kernels/vmem/reproducible.sh` checks two builds, scans for paths and runs the conformance programs on the direct and the container path. OI-5: pool keys are derived host master, pool, node pair, key epoch (`vm_pool_key`, `vm_pool_seal`, `vm_pool_open`). OI-6: `vm_scap_dir`, `vm_scap_narrow`, `vm_scap_map` are the capability objects of this kernel; the standard I/O layer is not part of it. OI-1 stays open. A second compiler written independently of the first does not exist yet, so the second path of MSX-21 is the back end run alone from the container.

### 18.11.8 What the fixed 64-bit container header gives, and what it does not (add-only, 2026-11-20)

The unified value container ([`../conventions/unified-value-container-format.md`](../conventions/unified-value-container-format.md) Section 3) opens every value with a fixed 64-bit part: the count header (`run_meta`, `B`) and the value header (mode, domain, subtype, flags, element bit length `N`). A decoder reads those 8 bytes first, at fixed offsets, before any variable data. That has the following effects on the exploit classes of 18.11.1 to 18.11.6.

| Property of the fixed part | Effect |
| :--- | :--- |
| The element width `N`, the domain and the subtype are stated before the payload and fix the exact bit layout of every element | The decoder never infers a layout from the payload bytes; there is no parser state that payload data can change (Shellshock and React2Shell class). |
| `B` and then `K` give the exact payload size `K x N` bits before one payload bit is read | The total size is known and can be compared with the remaining buffer and with the profile limits before any allocation or copy; a length that exceeds what was received is rejected, not copied (Heartbleed class). |
| Domain and subtype select from closed tables | A stored value can only name a type that the table defines; nothing is instantiated by name and no key reaches dispatch (React2Shell class). |
| One canonical encoding per value | The same bytes cannot be parsed in two ways, so a check made on the header cannot be bypassed by an alternative reading. |

The header does not protect by itself. A header is data supplied by the sender, and the Heartbleed mistake was to trust a length the sender wrote. The protection comes from what the decoder does with the fixed part:

1. **Claims are checked, not trusted.** `B`, `K`, `N`, rank, dimensions and offsets are compared with the real remaining buffer length (subtraction form, overflow-safe) and with the profile limits, before any allocation or copy. A header that claims more than was received is `ERR_VALUE_CONTAINER_*` rejected (rules MSX-1 to MSX-6).
2. **The header is covered by the seal.** For transfer and storage with a seal (container Section 11), the MAC covers the canonical bytes including the fixed part, and a frame is authenticated before it is decoded (MSX-17); otherwise a changed header would be accepted as a different, well-formed value.
3. **Canonical form is enforced on decode.** A header that is valid but not minimal (larger `B` than needed, Mode 1 for a small `N`, non-zero reserved bits, trailing bytes) is rejected, so a hash or signature over the value identifies exactly one byte string.
4. **Nothing in memory is changed through the header.** The decoder writes only to buffers it sized from checked values; the header never supplies an address or a function to call. The address domain carries a reference (relative offset, content hash, store reference) that is resolved through the capability rules of 18.11.5, and an absolute address is refused unless the profile allows it.

Stated plainly: the fixed 64-bit part makes every length, width and type explicit and early, which is what makes the checks above cheap and uniform; it is the checks, the limits, the canonical rule and the seal that prevent a malicious value from reading or changing memory.


---

# 19. PORTABLE BACKENDS AND CAPABILITY DISCOVERY (add-only, 2026-11-21)

`$vmem` works on every host that lets a program run: any CPU architecture, any operating system that exposes memory calls, with or without NUMA, huge pages, CXL, an accelerator, compressed swap or fast storage. Every tier has a **portable software backend**; hardware features are **optional accelerators** found at run time and used when present. A missing feature is never an error and never changes a guarantee.

## 19.1 Principle: the exposed topology is the topology

The capability probe reads what the operating system exposes (`/sys/devices/system/node`, `/proc/meminfo`, `/proc/swaps`, `/sys/fs/cgroup` limits, `sched_getaffinity`, `get_mempolicy` and `mbind` where permitted, `getrlimit`) and that **is** the topology of `$vmem`. Whether the host is physical or virtual, a container or not, is irrelevant and is **never branched on**: a hypervisor that masks NUMA ids or addresses changes nothing, because the visible node ids, memory ranges and page sizes are taken as the real values and the `$vmem` address space is the abstract 256-bit space of Section 1.2 (no physical-address access exists). There is no "degraded mode" for any host kind. A host that exposes less (one NUMA node, no huge pages, a denied system call, a read-only file system, a memory limit) is described by the same capability record and handled by the same fallback chains.

## 19.2 What is probed

| Capability | Source | Record field | Absent means |
| :--- | :--- | :--- | :--- |
| page size | `AT_PAGESZ`, default 4096 | `page_size` | default 4096 |
| huge pages | `Hugepagesize:` in `/proc/meminfo`, `madvise(MADV_HUGEPAGE)` result | `huge_size` (0 absent) | normal pages |
| NUMA nodes | `/sys/devices/system/node/online` (list syntax) | `numa_nodes` (at least 1) | one node |
| mlock limit | `getrlimit(RLIMIT_MEMLOCK)` | `mlock_limit` | secrets use soft lock (zeroize, no-dump) |
| userfault and madvise | probe call on a scratch page | `madvise_mask`, `uffd` | advice is skipped |
| memfd | `memfd_create` probe | `memfd` | file in a scratch directory, else anonymous |
| compressed swap | `/proc/swaps` line with `zram` | `zram` | tier 4 is software only (always) |
| NVMe and DAX files | `/sys/block/nvme*`, mount of a `dax` file system | `nvme`, `dax` | tier 5 uses ordinary files |
| accelerator memory | closed host-call table of the VVM (device count) | `gpu` | tier 1 is a pinned host region |
| CXL regions | `/sys/bus/cxl/devices`, memory-only NUMA nodes | `cxl` | tier 3 is a second DRAM region |
| MPK/PKU, MTE, CHERI | `/proc/cpuinfo` flags `pku` `ospke`, `Features` `mte`, host-call answer | `mpk`, `mte`, `cheri` | optional hardening layer is skipped |
| memory limit | `memory.max` (v2) or `memory/memory.limit_in_bytes` (v1); `max` or a huge value means unlimited | `limit_bytes` (0 none) | tier capacities are not clamped |
| denied calls | every call returns `-ENOSYS` or `-EPERM` | `denied_mask` | all calls are available |
| latency class per tier | table of Section 1.3 or measured | `lat_class[0..5]` | typical value of the tier |

The **capability record** is a fixed array of 64-bit words (`CAP_*` indices in `memory/capability`): the fields above, a `source` word (0 probed, 1 injected), and a derived `tier_mask` (bit t set when tier t has a real accelerator behind it; tiers without one are served by the portable backend and are always usable). Probing never faults: each probe is one call or one file read whose failure is a recorded absence.

## 19.3 Backend selection per tier

| Tier | Accelerated backend (when the record shows it) | Portable backend (always) |
| :--- | :--- | :--- |
| 0 cache | none needed | software cache over tier 2 (a small anonymous region with the tier-0 API); no hardware dependence |
| 1 vram | accelerator memory through the closed host-call table | pinned (best effort) and aligned host region with the same API |
| 2 dram | huge pages and NUMA bind hints when present | anonymous mapping with guard pages |
| 3 cxl | CXL region when exposed | second DRAM region, latency class recorded in the allocation |
| 4 zram | host compressed swap is not used for `$vmem` pages | pages packed by the compression engine in DRAM (software) |
| 5 storage | DAX or NVMe files | `memfd`, else an unlinked file in a scratch directory (sparse), else anonymous memory flagged not durable |

Selection walks the chains of Section 4.4: the preferred tier first, then its fallbacks. Within one tier the order is accelerated, then portable. A backend that answers `ENOSYS`, `EPERM`, `ENOMEM` or `EROFS` is skipped and the next one is tried; the actual backend is reported with the allocation (`backend_kind`). When every mapping call is denied the last backend is a caller-provided static arena.

## 19.4 Guarantees hold on the portable backend

Isolation (a region belongs to one tenant, ranges never overlap), W^X (no region is writable and executable), zeroization (bytes are cleared before a region is released, always, not only for secrets), bounds (every read and write is checked against the length of the allocation in software; guard pages are an additional layer), epochs (a free or a move bumps the epoch of the translation row), quarantine until the grace period, and the free-only invariant of Section 16.1 are enforced by `$vmem` itself. A denied `mprotect` falls back to software permission checks; a denied `mlock` falls back to zeroize plus `MADV_DONTDUMP` where available and is reported as a soft lock.

## 19.5 Optional hardening layers

MPK, MTE, CHERI, hardware ECC reporting and DMA bypass are **layers on top**. The probe reports them; when absent they are skipped silently (never `E8351`, never `E8312` for a missing feature). The software equivalents are always on: colour tags in the compact pointer word (Section 2.5), CRC32C per page and the triple redundancy option (Section 10), epoch checks.

## 19.6 Hosts that expose less

- **Memory limits**: the probe reads the cgroup files; tier capacities are clamped to the limit.
- **Denied calls**: each host call wrapper accepts a deny mask in tests and maps `ENOSYS` and `EPERM` to a recorded absence plus the next backend.
- **Read-only file systems**: tier 5 file creation fails with `EROFS`; the chain continues with `memfd` or anonymous memory.
- **Scratch directory for tier 5**: the caller names a directory (`cap_probe_scratch` checks that a file can be created there); a region that ended up in anonymous memory because no file backend worked carries the `not durable` flag. Which file system the directory lives on is not interpreted.

## 19.7 Test strategy

Every requirement is tested twice: on the portable backend (real Linux x86_64 mappings, no real fault is ever triggered: bounds and probes only) and on a **fake capability backend** that builds capability records with NUMA nodes, huge pages, CXL regions and an accelerator present, and with every combination present or absent. Fallback chains are tested by injecting denial of single calls and of all calls.

## 19.8 Implementation map

`platform/vvm/memory`: `capability` (record, probe, parsers), `backend_portable` (real regions), `backend_fake` (injected records, latency classes, placement records), `resilience` (CRC, triple redundancy, checkpoint, async queues), `store` (same section 17 functions over the simulation or, when a backend is attached, over real regions). Errors: `E8356` capability record invalid, `E8357` async queue full, `E8358` backend call failed with no further backend.

Current limits of the implementation: the node count comes from `/sys/devices/system/node/online`; `sched_getaffinity`, `get_mempolicy` and `mbind` are not issued yet (the node is recorded in the allocation); accelerator and CXL devices appear as placement records on the portable region until the closed host-call table of the VVM provides device memory.


---

# 20. DYNAMIC BUDGET FOR `$vmem` POOLS (add-only, 2026-12-02)

`$vmem` does not take all the free memory of the host. Every tier has a **budget**: a promise of bytes that is reserved lazily (address space only), grows in steps when the pool is under pressure, shrinks when it is idle, and gives memory back when other processes need it. The budget is never larger than what the host can give beyond a headroom that stays free for the others.

## 20.1 Sizing rules

1. **Start small.** The initial budget of a tier is `init_bytes`, or `init_percent` of the memory that is *free now* on the host (free = `MemAvailable`, limited by the control group `memory.max` minus current use, and zero when `memory.high` is reached), clamped to `[min_bytes, max]`, and never into the headroom.
2. **Headroom.** `headroom` is the larger of `headroom_bytes` and `headroom_percent` of the total. A growth never takes the last headroom; a request that would is refused with `E8360`.
3. **Growth** happens when utilisation (`used / budget`) is above `band_high`, or when requests wait (`pending`). The step is the larger of `grow_step`, `pending`, and `budget * (grow_factor - 1000) / 1000`, cut to the room that is free beyond the headroom and to `max`. A growth for a failed allocation ignores the cool-down; a growth from the manager obeys it.
4. **Shrink** happens when utilisation is below `band_low` for `cooldown_ms` and nothing waits: the budget goes down toward `used / mid-band` by at most `shrink_step`, never below `min_bytes`; the live data is compacted first, the vacated pages are returned to the host (remap), and idle committed pages are trimmed after `idle_ms`.
5. **Yield.** When the budget is above what the free memory allows (`committed + free - headroom`), the tier yields first: trim, compact, send the coldest objects down to `$tier4_zram`, compact again, lower the budget as far as the live data allows. Growth then pauses until the host is calm again.
6. **External feedback** comes from `MemAvailable`, the pressure stall information (`some avg10`, in hundredths of a percent; at 1000 or more growth pauses), the control group files, resource limits, and for the other tiers the free bytes of the device (VRAM, CXL, storage minus a reserved percent). On a host with less information the probe is partial and the safe default is used.
7. **Caches** (`$tier0_cache`) are partitioned only: at most half of the cache bytes are ever given to `$vmem`.
8. **Resume** after a checkpoint re-sizes every budget from the memory that is free *then*; objects that no longer fit in `$tier2_dram` are restored into the next tier of the chain.
9. **Clean failure.** When the budget cannot be satisfied the call returns `E8359` (maximum reached) or `E8360` (headroom protected) or `E8362` (external pressure); nothing is half done.

## 20.2 Keys (added to the table of Section 2.4)

| Key | Default | Range | Meaning |
| :--- | :--- | :--- | :--- |
| `init_bytes` | 8 MiB | `>= 0` | initial budget (zero: use the percent) |
| `init_percent` | 2 | `0..100` | initial budget as percent of the free memory |
| `min_bytes` | 4 MiB | `<= max` | lower bound of the budget |
| `max_bytes` | 0 | `>= min` | upper bound (zero: `max_percent` of the free memory) |
| `max_percent` | 40 (caches 50 at most, other tiers 90 at most) | `1..90` | upper bound as percent of the free memory |
| `headroom_bytes` | 64 MiB | `>= 0` | memory that stays free for the others |
| `headroom_percent` | 10 | `0..90` | the same as percent of the total |
| `grow_step` | 8 MiB | `>= 4096` | least step of a growth |
| `grow_factor` | 1500 | `1000..8000` | growth by factor in thousandths |
| `shrink_step` | 8 MiB | `>= 4096` | most that one shrink takes away |
| `band_high` / `band_low` | 800 / 300 | `band_low < band_high <= 1000` | hysteresis band of the utilisation, thousandths |
| `cooldown_ms` | 100 | `>= 0` | least time between two resizes |
| `idle_ms` | 2000 | `>= 1` | idle time before free committed pages are trimmed |

## 20.3 API and errors

`vmem_set_budget(tier, init_bytes, init_percent, min_bytes, max_bytes, max_percent, headroom_bytes)` sets the common keys at once and resizes the tier now; a zero percent leaves the key as it is. `vmem_budget_stats(tier, out)` fills 21 words: reserved, budget, used, committed, external free, headroom, pending, grows, shrinks, yields, denied, pressure, peak, trimmed, min, max, slack, allowed, paused, boot free, live allocations. A value that is outside its range is `E8361` and the call changes nothing.

| Code | Name | When |
| :--- | :--- | :--- |
| `E8359` | `ERR_VMEM_BUDGET_EXCEEDED` | the budget is at its maximum |
| `E8360` | `ERR_VMEM_HEADROOM_PROTECTED` | the growth would take the headroom of the others |
| `E8361` | `ERR_VMEM_BUDGET_INVALID` | a key out of range, unknown tier |
| `E8362` | `ERR_VMEM_EXTERNAL_PRESSURE` | the host is under pressure, growth is paused |
| `E8363` | `ERR_VMEM_RESIZE_COOLDOWN` | a resize inside the cool-down |
| `E8364` | `ERR_VMEM_QUIESCED` | the controller is quiesced (supervision) |
| `E8365` | `ERR_VMEM_DEADLINE` | a bounded drain or flush ran out of its window |
| `E8366` | `ERR_VMEM_LIFETIME` | a region closes while a longer lived scope refers to its objects |
| `E8367` | `ERR_VMEM_ADDRESS_COLLISION` | the check of the unified address space found an overlap |
| `E8368`-`E8372` | domain denied, bad field, send refused, stack overflow, rule graph invalid | Sections 11, 14, 18.11 |

All lie in the band `E8340`-`E8379` of Section 18.4.

## 20.4 Edge cases

- **Nothing free**: the tier starts at its minimum; an allocation larger than the budget grows it only inside the headroom, otherwise it follows the fallback chain.
- **Host pressure while growing**: growth pauses (`paused = 1`), the manager yields; allocations of a tenant never starve because forced growth for an allocation is still allowed inside the headroom rule.
- **Shrink below the live data**: refused (`E8304`); the manager compacts first and tries again on the next tick.
- **Several tiers on the same pool** (`$tier2_dram`, `$tier4_zram`, host `$tier5_storage`): the promises of the others are subtracted from the room.
- **Never above the budget**: used pages, committed pages and the budget are checked by `vm_free_memory_check`.

# 21. `$vmem` AS THE LAYER ABOVE THE RING 0 KERNELS (add-only, 2026-12-02)

`$vmem` is the layer that user code talks to. Frames, page tables, the offset table and the controller decisions belong to `__vmmu__`, `__vetragot__`, `__vctrl__` and `__pipeline__`; `$vmem` does not write them again.

## 21.1 Adapters

Thin adapters, by name, with portable fallbacks that can be replaced at run time: `allocate_frames`, `free_frames`, `resize_tier`, `retire_frame`, `compact_tier`, `map`, `unmap`, `translate`, `reverse_translate`, `pin`, `unpin`, `shootdown`, `info` (unit); `got_seal`, `got_unseal`, `got_rotate`, `dedup_lookup`, `dedup_register`, `dependency` (offset table); `ctrl_event`, `ctrl_poll_order`, `ctrl_budget`, `ctrl_heartbeat` (controller); `notify_free` (the free of a handle). `bridge.vtra` binds the unit and the offset table to the real functions of `__vmmu__` and `__vetragot__`: each operation is made in the table of `$vmem` (which owns the bytes of the portable backends), mirrored in the unit and checked by it; the first refusal of the kernel is the refusal of the call. The controller `__vctrl__` and `__pipeline__` are ring-zero modules: the compiler's privilege lattice (`E11330`) forbids a call from the user layer into them, so the integration runs the other way: they issue signed orders, which `$vmem` polls through `ctrl_poll_order` and applies (quiesce, drain, resume, reset, shrink, checkpoint, rekey, yield, stop growth).

## 21.2 Supervision hooks

`health()`, `quiesce()`, `drain(max_steps)`, `resume()`, `reset(level)`, `on_signal(sig)`, `status()`. `drain` and the flush on `SIGTERM` or power failure are bounded (`E8365` when the window ends, with the emergency window of the checkpoint); there is no panic, no blocking wait, and every error is typed and contained. With the bridge, the same hooks go through the unit as well (`vmem_bridge_*`).

## 21.3 Further rules made executable

Fault translation table (Section 11.4) and guard classification; key domains; the ladder of five fallbacks (Section 9.3) with its gates (no allocation in a top half handler or during the flush of level five); the state machines of Sections 12.1, 16.5 and 18.5 with every state record in a frozen arena; infallible allocation; process clones by copy and rekey; collector keys of Section 7.3; the rules of Sections 18.10 and 18.11 for decoded data (subtraction form of ranges, checked arithmetic, inert text, strict numbers, acyclic rule graphs, scratch quotas, authenticated frames before decode).

# 22. IMPLEMENTATION MAP OF `vetra/vdk/tools/vetrac/kernels/vmem` (add-only, 2026-12-02)

The few large files are the owner's explicit choice over the nested layout. `core.vtra`: controller, keys, tiers with portable backends, budget, sealed offset table, tables, allocator, pointers, adapters. `store.vtra`: frames, codecs (raw, zero, run length, lz four, rank pack, for, delta, codebook, bit vector, sparse mask, byte shuffle, xor stride, soa split, token rank, repair, rans, chain, zstd container, vlz, wavelet matrix, fm index, level order tree, balanced parentheses, graph rows, quantized forms, micro floats, context mixing coder), scan, selection. `resilience.vtra`: error correction, parity, triple words, authenticated encryption, fault injection. `engine.vtra`: API, dedup, migration, compaction, queue, budget manager, supervision, checkpoint, collector, borrows, traffic controller, faults, state machines, ladder. `bridge.vtra`: binding to `__vmmu__` and `__vetragot__`. Tests: `tests/vdk/kernels/vmem/*.vtra` with `run_tests.sh`.

Added 2026-12-03 in `engine.vtra`: the library facade (`vmem_alloc` family of Section 17.8), generational collector with byte budgets, clone control law, checkpoint lifecycle with per snapshot keys, dedup tenant scope and write floor, quantized slabs, traffic controller lanes and link credits (`vm_tc_*`), completion interrupt ring (`vm_isr_*`, `vm_cont_*`), shared pins, numbered borrow checks, container growth rules, release record, pool keys, capability objects for mapping.
