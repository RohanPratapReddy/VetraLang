# UNIFIED COMPUTE AND MEMORY: THE UNIFIED MEMORY MODEL

- **NOTE**: Part two of six ([`30-...`](30-unified-compute-and-memory-backend-targets.md) targets). Software-level unified memory: **one virtual address plane (`$vmem`)** over host RAM, device memory, pinned/staging memory and compressed tiers, whatever the hardware (discrete, unified or managed). Builds on [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md), the compression set ([`16-...`](16-compression-engine-scope-and-layering.md), [`17-...`](17-compression-codec-catalog-and-frame-formats.md), [`18-...`](18-compression-stores-and-selection-policy.md)) and `__vetragot__` ([`../../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md) registry row).
- **NOTE (controller)**: placement and tier choice come from `__vctrl__`; `__vetragot__` executes the residency orders and keeps the directory (doc 32).
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [One Address Plane](#1-one-address-plane)
2. [Residency States and Tiers](#2-residency-states-and-tiers)
3. [Ownership and Coherence Protocol](#3-ownership-and-coherence-protocol)
4. [Granularity](#4-granularity)
5. [Prefetch, Eviction, Compression](#5-prefetch-eviction-compression)
6. [Zero-Copy Views and Explicit Copies](#6-zero-copy-views-and-explicit-copies)
7. [Versioning and Async Hazards](#7-versioning-and-async-hazards)
8. [Safety](#8-safety)
9. [Per-Hardware Realization](#9-per-hardware-realization)
10. [Tables and Errors](#10-tables-and-errors)

---

# 1. One Address Plane

| Concept | Rule |
| :--- | :--- |
| `$vmem` index | a logical `$vmem` array index is the only handle user code holds; it never names a physical location or device pointer |
| residency | `__vetragot__` owns the logical-to-physical table (its GOT): each logical **extent** maps to zero or more **replicas**, each `(device_ordinal, tier, phys_offset, version)`; a device pointer is materialized only inside a sealed launch packet and is never returned to user code (`E0808` family, plus `E9916`) |
| address plane | 64-bit virtual addresses, partitioned: host plane (ordinary OS mappings), device planes (per device `vaddr` carved at `MAP`), staging plane; the plane id is metadata, not address bits |
| shape | extent = `(vmem_id, offset, length, elem_type)`; tensors are extents plus a strided view record (no copy to reshape) |
| ownership | each extent has exactly one **owner** (ring-3 owner is the `.vtra` task, [`../../engines/memory-safety.md`](../../engines/memory-safety.md)); the *residency owner* below is separate and engine-internal |

# 2. Residency States and Tiers

Tiers (existing names): `$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`. Added per-device meaning: `$tier1_vram` is **per device ordinal** (`$tier1_vram.0`, `.1`); on a unified-memory row `$tier1_vram` aliases `$tier2_dram`. Pinned/staging memory is a pool of `$tier2_dram` marked `pinned`.

Residency state of one replica (`$stmac` in [`33-...`](33-unified-compute-and-memory-command-routing.md) Section 6):

| State | Meaning | Allowed accesses |
| :--- | :--- | :--- |
| `absent` | no replica on this device | none; a `MAP` is needed |
| `host_owned` | authoritative copy in host RAM | CPU read/write; device reads only through a zero-copy view or after a copy |
| `device_owned` | authoritative copy in device memory | owning device read/write; host only via zero-copy view or copy-back |
| `shared_readonly` | identical replicas on several agents, all frozen | any agent read; write requires invalidation (`migrating`) |
| `migrating` | copy or move in flight; source stays authoritative until the fence completes | readers use source; writers blocked (`E9916` if forced) |
| `compressed` | replica held as a compressed frame in a lower tier | none until decompress work item completes |
| `evicting` / `zeroizing` | being demoted or wiped | none |

# 3. Ownership and Coherence Protocol

Software protocol (MSI-like, per extent tile, directory kept by `__vetragot__`):

| Event | Transition | Cost class |
| :--- | :--- | :--- |
| device read of `host_owned` extent, link slow | `host_owned -> migrating -> shared_readonly` (read replica) or stay with zero-copy view if the placement decision allows | one copy engine job |
| device write of `host_owned` extent | `host_owned -> migrating -> device_owned`, host replica becomes `absent` or read-only stale marked | copy + invalidate |
| host read of `device_owned` | `device_owned -> migrating -> shared_readonly` (copy-back) or zero-copy view | copy |
| host write while `shared_readonly` | invalidate all device replicas (async), `-> host_owned` | invalidate |
| two devices read | `shared_readonly` on both, peer copy when `peer_access` flag | peer copy |
| two writers | forbidden by Vetra ownership; second writer waits on the writer's completion fence | none |

Rules: (a) every transition is a work item (`COPY`, `MAP`, `UNMAP`, `HINT`) and is async; (b) the source remains authoritative until the completing fence is signaled (**move on completion**), so an aborted transfer never loses data; (c) the directory commit is one atomic slot commit (the Ring-0 synchronous gate, same budget as the `__pipeline__` slot commit); (d) on unified hardware the protocol collapses to ownership tokens with cache maintenance, not copies.

# 4. Granularity

| Unit | Size | Use |
| :--- | :--- | :--- |
| page | the target page (4096 or 16384) | residency bookkeeping floor |
| tile | `tile_bytes` of the descriptor, default 2 MiB for discrete device planes, 64 KiB for unified rows | unit of migration and of coherence state |
| extent | arbitrary, tile aligned at allocation | unit of ownership |
| block (paged KV) | one vllm block (e.g. 16 tokens x heads x dim) = an integral number of pages | unit of serving residency |

Small extents (smaller than a tile) are packed into slabs; a slab is the migration unit.

# 5. Prefetch, Eviction, Compression

| Mechanism | Rule |
| :--- | :--- |
| prefetch | work graph lookahead: when `__vetragot__` places node N on device D it issues residency `HINT prefetch` for N+1..N+k inputs (k from queue depth); a prefetch is a low-priority `COPY` that is cancelable |
| eviction | per device, LRU-with-cost (score = bytes x (re-fetch cost) / recency); never evict pinned-by-launch or `migrating`; victims are demoted to `$tier2_dram`, then compressed into `$tier4_zram` or spilled to `$tier5_storage` |
| compression | cold replicas are compressed by the compression engine (codec chosen by [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md)); compress and decompress are work items on CPU workers or on the device when a device codec exists; activations use lossless or bounded-error codecs only when the autograd contract allows |
| pressure | watermarks per device (`high` 90 percent, `low` 75 percent): crossing `high` raises an `EVENT mem_pressure`; the scheduler throttles submissions (backpressure) before OOM (`E9904`) |
| tensor lifetime | the compiler's liveness data (VBF function annotations `last_use`) frees or demotes buffers early; activations saved for backward are marked `saved_for_backward` and have eviction priority below recomputed ones |

# 6. Zero-Copy Views and Explicit Copies

| Hardware | Mechanism | Copy engine |
| :--- | :--- | :--- |
| Apple Silicon, APU, SoC | zero-copy view: same pages; cache clean/invalidate at ownership change | none |
| discrete PCIe/NVLink, pinned host | **view over pinned mapped memory** (device reads host at link speed): only when the decision says `access_once` or the working set is smaller than 25 percent of link-hide capacity | none |
| discrete, tile hot | explicit copy via the device **copy engine** (async DMA queue), double buffered | yes |
| managed-memory hardware | optional driver migration used only as a **hint**; `$vmem` residency remains authoritative | driver |
| TPU, Neuron | explicit infeed/outfeed or DMA ring; no host pointers | yes |

A **zero-copy view** is a `VIEW` record `(extent, agent, access, version)` and is invalidated by any ownership change of the extent (checked on launch: `E9920`).

# 7. Versioning and Async Hazards

Every extent tile carries a monotonically increasing `version` (u32 wrap-safe compare, per extent). Each work item records `reads: [(extent, version)]` and `writes: [(extent, new_version)]`.

| Hazard | Rule |
| :--- | :--- |
| read-after-write | a reader's launch packet lists a **fence** on the writer's completion; the scheduler inserts it automatically from versions |
| write-after-read | a writer to a tile with live readers receives a new version (copy-on-write when readers are on another agent) or waits |
| write-after-write | serialized by version order; second writer depends on the first |
| stale view | launch with a stale version is `E9920` |
| cycles | a dependency cycle among fences is detected at submit by the `__pipeline__` Tarjan pass: `E9915` |
| determinism | version order is the deterministic order of effects (determinism modes, scheduler doc Section 11) |

# 8. Safety

| Control | Rule |
| :--- | :--- |
| bounds | every `MAP` records `[base, len)` per device plane; the launch packet carries extent ids not pointers; the executor checks the arguments against the map, out-of-range is `E9918`; GPU kernels get a guard page or a software bounds table when the device lacks an MMU |
| capabilities | a task can only name extents it owns or was granted (capability tokens, command routing doc Section 8) |
| zeroization | freed or demoted-out device memory is zeroized by an async `zeroize` job before reuse by another task; failure `E9925`; `__vetragot__` rotation (CSPRNG offsets) re-keys the logical to physical mapping without moving data |
| integrity | directory tables are CRC32C + TMR protected like the GOT; device-resident copies of secrets are encrypted at rest on discrete devices unless the task opts out |
| isolation | one device context per task group; kernels of different tasks never share a context unless the sandbox policy ([`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md)) permits |

# 9. Per-Hardware Realization

| Row | `$tier1_vram` | Typical policy |
| :--- | :--- | :--- |
| `x86_64_*`, `aarch64_*` CPU only | absent; `$tier2_dram` is the plane | NUMA first-touch, huge pages |
| `apple_silicon_*` | alias of `$tier2_dram` | zero-copy view, ownership token, no migration |
| `nvidia_*`, discrete AMD, Intel | per-device VRAM | copy engine, pinned staging pool, peer copy |
| MI300-class, GH200-class | unified-managed with hot HBM | residency authoritative, driver migration off by default |
| `google_tpu_xla`, `aws_neuron` | device HBM | whole-buffer infeed/outfeed, executable-owned layouts |

# 10. Tables and Errors

Directory record (32 B): `extent_id u64 | tile u32 | device u16 | tier u8 | state u8 | version u32 | owner_task u32 | flags u32 | crc32c u32`. Errors: `E9904` device out of memory, `E9916` residency conflict, `E9917` coherence violation, `E9918` map out of bounds, `E9919` copy failed, `E9920` version stale, `E9925` zeroize failed (enum: command routing doc Section 10).

---

# Cross-Links

[`21-unified-compute-and-memory-scheduler.md`](32-unified-compute-and-memory-scheduler.md) · [`22-unified-compute-and-memory-command-routing.md`](33-unified-compute-and-memory-command-routing.md) · [`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md)
