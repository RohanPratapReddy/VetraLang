# VVM COMPRESSION ENGINE: `$vmem` INTEGRATION (LEVELS, THRESHOLDS, VIEWS, WRITES, ASYNC, MEMORY SAFETY)

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). The memory model it plugs into: [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) and [`../../engines/memory-safety.md`](../../engines/memory-safety.md) (tiers Section 1.3, placement and `page_migrate` Section 4, relocation Section 8, dedup Section 9, execution classes Section 16).
- **NOTE (what is added)**: the engine is a **backend of the `$vmem` controller**: it holds the segment directory of every compressed allocation, performs the level transitions that `page_migrate` plans, and answers reads, scans and slices on compressed segments. No new tier is added; the six canonical tiers are unchanged.
- **NOTE (numbers)**: thresholds are **design defaults** (reusing the values of memory-safety Section 4.5 where they exist) and are tunable; performance figures are in [22](22-compression-determinism-errors-performance-and-tests.md) Section 5.

## Table of Contents

1. [Backend Role and Segments](#1-backend-role-and-segments)
2. [Compression Levels](#2-compression-levels)
3. [Thresholds, Promotion and Demotion](#3-thresholds-promotion-and-demotion)
4. [Pinned Regions](#4-pinned-regions)
5. [Zero-Copy Views and Scan Without Decompress](#5-zero-copy-views-and-scan-without-decompress)
6. [Parallel Scan](#6-parallel-scan)
7. [Write Path](#7-write-path)
8. [Concurrency and Async Protocol](#8-concurrency-and-async-protocol)
9. [Memory Safety](#9-memory-safety)
10. [Controller Keys](#10-controller-keys)
11. [Interplay With Migration, Dedup, Checkpoint and Compaction](#11-interplay-with-migration-dedup-checkpoint-and-compaction)

---

# 1. Backend Role and Segments

A compressed allocation is a **store** ([18](18-compression-stores-and-selection-policy.md)) whose segments live in `$vmem` slabs; a **segment directory** (resident, `cl_raw`, in `$tier2_dram`) maps element positions to frames. Segment size: `segment_bytes` default `65536`, a power of two, `4096 .. 2097152` (a `$vpage` of `4 KiB` up to a `2 MiB` hugepage); `4096` for untyped page-level segments of the `$tier4_zram` pool; frames start `64`-byte aligned.

Resident directory entry (`32` bytes):

| Field | Size | Meaning |
| :--- | --: | :--- |
| `frame_ref` | 8 | logical `$vmem` handle of the frame slab (never a physical address) |
| `epoch` | 4 | incremented at every commit that changes `frame_ref` or `level` |
| `level` | 1 | `cl_raw`, `cl_scan`, `cl_packed`, `cl_swapped`, `transitioning`, `bad` |
| `flags` | 1 | `pinned`, `dirty`, `overlay_present`, `scrubbed` |
| `codec_id` | 1 | codec of the current frame (`00` for `cl_raw` without frame) |
| `reserved` | 1 | zero |
| `raw_len` | 4 | raw bytes of the segment |
| `frame_len` | 4 | frame bytes |
| `heat` | 2 | decayed hit counter |
| `last_touch` | 2 | window tick of the last access |
| `check` | 4 | `crc32c` of the entry fields above (detects directory corruption) |

Directory overhead is `32 / 65536 = 0.05 percent` of the raw bytes at the default segment size.

# 2. Compression Levels

| Level | Name | Residence | Form | Operations without full decode | Relation to existing tiers |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 0 | `cl_raw` | tiers `0`, `1`, `2`, `3` | the bytes | everything | ordinary `$vmem` |
| 1 | `cl_scan` | tiers `0` to `3` (device scans in `$tier1_vram`) | scan-capable frame: `rank_pack`, `token_rank`, `for_pack`, `delta_pack`, `codebook`, `bitvector`, `sparse_bitmask`, `quant_block`, succinct structures | scan, count, get, slice decode, dot products | **compressed-resident, directly usable** |
| 2 | `cl_packed` | tier `2`, `3`, or the `$tier4_zram` pool | entropy or LZ frame: `rans` chains, `lz_four`, `zstd`, `vlz`, `repair_grammar` | none (decode on touch) | the contract of `$tier4_zram`: cold page compression |
| 3 | `cl_swapped` | tier `5` (demand-paged image), or a pooled tier `3` for shared read-only frames | the same frame, checksummed, optionally AEAD sealed, `4 KiB` padded | none; promotion needed | **compressed-swapped**; mountable store image |

Allowed transitions: adjacent levels in both directions, plus `cl_raw -> cl_packed` for write-once data and any level `-> cl_raw` on a write. A transition produces a **new** frame (never in place) and commits through the epoch protocol (Section 8). `cl_packed` frames of untyped pages use `zstd` or `lz_four` through the selection rule (`raw` when the acceptance rule fails).

Secret allocations are never in any level other than `cl_raw` in their permitted tiers (memory-safety Section 1.3.1).

# 3. Thresholds, Promotion and Demotion

Heat is tracked per segment: a hit counter sampled per `100 ms` window, decayed by half per idle window. Pressure is the occupancy ratio of the tier that holds the segment.

| Event | Condition (design default) | Action | Hysteresis |
| :--- | :--- | :--- | :--- |
| begin compressing | pressure `>= 0.70` and segment idle (`$cold_after_ms = 2000`) and not pinned and not dirty | `cl_raw -> cl_scan` (only if the selection yields a scan-capable frame; else stay) | stop below `$low_watermark = 0.40` |
| deepen | pressure `>= 0.85` and idle `$cold_after_ms` | `cl_scan -> cl_packed` (selection with `level_cap >= cl_packed`) | not within `$compress_cooldown_ms = 200` of a promotion |
| swap out | pressure `>= 0.85` and idle `$archive_after_s = 300` | `cl_packed -> cl_swapped` (async write, durability fence at tier 5) | stop at `$low_watermark` |
| emergency | pressure `>= 0.95` | any idle segment may jump to `cl_packed` or `cl_swapped`; the fallback chain of memory-safety Section 4.4 applies | none |
| fault (touch) | a read of a `cl_swapped` segment | `cl_swapped -> cl_packed` resident, then decode window or promote | demand priority lane |
| promote for scans | hits `> 1000` per second for two windows on a `cl_packed` segment | `cl_packed -> cl_scan` (re-encode from the decoded bytes) | `$anti_thrash_cooldown_us = 250` |
| promote hot | hits `> 10000` per second for two windows ([`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 4.5) and capacity available | `cl_scan -> cl_raw` (or device tier `1`) | cannot demote within `$compress_cooldown_ms` |
| write | a write to a non-`cl_raw` segment | Section 7 | |
| recall (prefetch) | `$spec_predict` expects the segment within `K` steps | `cl_swapped -> cl_packed -> cl_scan` ahead of use | none |

Background budget: compression and decompression work is a `$nano_routine` class job with a per-tenant cap (default `10 percent` of one core, `$compress_cpu_pct`); demand faults are exempt from the cap and use the highest `$tc` lane. A tenant over its quota gets no new background compression until under it.

# 4. Pinned Regions

| Rule | Statement |
| :-: | :--- |
| 1 | `vmem_pin` / `PinGuard` (DMA, FFI) on a region promotes every compressed segment of it to **`cl_raw`** first (async; the pin completes after the commit); the pin quota counts the raw bytes (`ERR_VMEM_PIN_QUOTA_EXCEEDED`, `E8346`, when promotion would exceed it). |
| 2 | A **view pin** (`pin_view`, read-only) pins the *frame* instead of decoded data: the frame cannot be moved, freed or re-encoded while pinned; scans and slices work; DMA of decoded data does not. |
| 3 | A pinned segment is never demoted below `cl_scan` and never swapped; relocation attempts raise `ERR_VMEM_PINNED_RELOCATION` (`E8347`). |
| 4 | Page-locked DMA staging is never in the `$tier4_zram` pool (memory-safety Section 1.3.1). |
| 5 | The top segment of a `$stack`, the header of any container and any `$latch` / `$rob` slab are pinned `cl_raw` by their owners. |

# 5. Zero-Copy Views and Scan Without Decompress

`CompressedView`: `{ dir_ref, first_segment, elem_start, elem_len, codec_id, epoch, flags }`, a **borrow** (it owns nothing, allocates nothing). Operations (`cmp_view_*`, status plus out parameters):

| Operation | Behaviour |
| :--- | :--- |
| `sub(start, len)` | bounds checked (`start <= n && len <= n - start`), no copy |
| `get(i, &unit)` | one element; `O(1)` `rank_pack`, `for_pack`, `codebook`; `O(256)` `delta_pack`; `O(levels)` wavelet |
| `translate(query)` | maps a pattern or key to the compressed domain once; the result is bound to the **alphabet epoch** of the segments it was built against |
| `find`, `count` | scan without decoding on `cl_scan` frames (Section 6); on `cl_packed` and deeper the engine promotes to `cl_scan` for repeated queries (heat) or decodes through a bounded scratch window for a single query |
| `decode_slice(start, len, dst)` | decodes exactly that window into the caller's buffer; scratch is bounded by one segment |
| `raw(&slice)` | only when the segment is `cl_raw` or a `raw` frame: returns an ordinary zero-copy `$pslice` |
| `dot`, `sum`, `min`, `max`, `count_range` | on lane and quantized frames, in place |

Validity: a view stays valid while the borrow is live **and** `entry.epoch == view.epoch`; every operation re-checks the epoch before and after touching the frame (seqlock style, Section 8). A mismatch makes the operation re-resolve the segment through the directory once (the view keeps its positions, which are element indices) and, if the alphabet epoch changed under a translated query, return `ERR_CMP_VIEW_STALE` so the caller re-translates. A view never exposes a pointer into a frame.

Scan support per codec: [17](17-compression-codec-catalog-and-frame-formats.md) Section 3 (`scan` column). Scan cost model: a scan reads the packed payload once (`bits / 8` bytes per element) and does no allocation.

# 6. Parallel Scan

Zero-copy chunking with boundary overlap (the contract of the memory note, Section 3, now normative for compressed stores):

1. Work units are **segments**; a store with fewer segments than workers splits a segment at byte offsets that are multiples of `lcm(bits, 8) / 8` bytes, aligned so a unit starts on an element boundary.
2. Each unit extends by `pattern_len - 1` elements into the next unit so matches that straddle a boundary are found exactly once (a match is attributed to the unit that contains its **first** element).
3. Per-worker counts and offset lists are reduced lock-free (atomic add, or `$rob` slot commit); offsets are merged ascending.
4. Classes: `translate` and slice creation are `COMPUTE`; the scan is `COMPUTE`, or `ASYNC` returning a `$handle` when dispatched to `$tc` workers or a GPU stream; a fault from `cl_swapped` is `ASYNC` (completes through `$intr`); only the directory commit is `SYNC-GATE`.

# 7. Write Path

Frames are **immutable** once committed. Writes use an **overlay**:

| Case | Behaviour |
| :--- | :--- |
| write to a `cl_raw` segment | ordinary store; marks `dirty`; the segment becomes eligible for compression again only after `$cold_after_ms` without writes |
| write to a `cl_scan` segment | appended to the segment's **write log** (resident, `<= 64` entries of up to `64` bytes each, in `$tier2_dram`); reads consult the log after the frame; flag `overlay_present` |
| log full, or more than `25 percent` of the segment changed | promote to `cl_raw` (decode), apply the log, `dirty` |
| write to `cl_packed` or `cl_swapped` | promote one level (fault in, then as above); a single small write may stay in the log if the segment is `cl_scan` after promotion |
| value outside the alphabet or the representable range of the codec | stays in the log; the merge re-selects the codec and may bump the **alphabet epoch**; translated queries built before the merge fail with `ERR_CMP_VIEW_STALE` and are re-translated |
| append | the tail segment is `cl_raw`; when it fills, the full segment is encoded asynchronously; appends never wait for the encoder |
| mutable window | `cmp_view_open_mut(start, len)` decodes the window into an owned scratch buffer (`$mut_ref`, aliasing XOR mutability applies to the window), `commit` writes the changes as log entries (or a new frame), `abort` drops the scratch (zeroized, Section 9) |
| secret data | refused at allocation; never reaches this path |

Merge (re-encode) is a background `ASYNC` job: decode the frame, apply the log, select, encode into a **fresh** slab, then commit (Section 8).

# 8. Concurrency and Async Protocol

**Readers never block.** They use the epoch protocol of memory-safety Section 8.4.2: load `(frame_ref, epoch)`, access the frame, load `(frame_ref, epoch)` again; unequal means a commit happened, retry once through the directory, then return `ERR_CMP_VIEW_STALE` only for translated queries. **Writers/transitions** build the new frame in a fresh slab, then commit by replacing the entry's `(frame_ref, level, codec_id, epoch + 1)` under the entry's sequence counter (odd while committing); the old frame is freed after the **epoch-based reclamation grace period** (no reader holds the old epoch). One transition per segment at a time (level `transitioning` is set by a compare and swap; a second request coalesces into the first).

| Async operation | Signature (final spelling) | Completion |
| :--- | :--- | :--- |
| compress, deepen | `$async $fn cmp_async_transition(seg, target_level) -> $handle[status]` | `$intr` / `$intr_cycle`, handle resolves with the status |
| decompress, promote | `$async $fn cmp_async_promote(seg, target_level) -> $handle[status]` | as above |
| swap out / in | `$async $fn cmp_async_swap(seg, direction) -> $handle[status]` | durability fence for out; verified read for in |
| mount an image | `$async $fn cmp_async_mount(image) -> $handle[store]` | directory validated, no frame read until touched |

**Cancellation and failure**: the source frame stays authoritative until the commit; a cancelled or failed job leaves no visible change (`ERR_CMP_ASYNC_CANCELLED`); a destination fault degrades to the containment of memory-safety Section 9.3 for that job only. **Priority lanes** (`$tc`): demand fault > promote for scan > deepen > swap out > scrub. **Thread safety**: stores are readable from any number of workers; each overlay log is lock-free append, one merger at a time. Under MIME, a store is transferred by `$move` and carries its directory; frames are never shared writable.

# 9. Memory Safety

| Concern | Rule |
| :--- | :--- |
| bounds | every decoder writes only inside `dst[0 .. raw_len)`; `raw_len` and every table size are validated **before** the first output byte and before any allocation; index arithmetic is overflow checked as `start <= n && len <= n - start`; ids beyond a table are `ERR_CMP_BAD_FRAME`; views carry bounds |
| bombs | per-frame cap `2^26`, per-codec ratio cap, `repair_grammar` expanded-length check before expansion, `max_steps = 64 * raw_len` for LZ-class decoders, per-call `max_out`, chain length `3`, per-tenant **live decoded scratch quota** `$decompress_quota` (default `64 MiB` or `5 percent` of the tenant's `$tier2_dram`, whichever is smaller; exceeding it is `ERR_CMP_QUOTA_EXCEEDED`) |
| zeroization | decoded scratch buffers, temporary alphabets, dictionaries built for a tenant and mutable-window buffers are `secure_zero`ed (constant time, never elided) on release; frames freed to a slab reused by **another tenant** are zeroed first; the default is zero-on-release, an allocation may opt out only when declared public |
| secrets | no secret segment is compressed, quantized, scanned through the engine or dictionary-trained (`ERR_VMEM_POLICY_VIOLATION`, `E8345`); a mixed allocation is refused at creation |
| tamper detection | `crc32c` verified at every promotion from `cl_packed` or `cl_swapped`, at mount, and by a background **scrub** of resident `cl_packed` frames every `$scrub_interval_s = 600`; AEAD tag verified first for sealed swapped frames (`ERR_CMP_TAMPER`); the directory entry has its own `check`; a failing segment is marked `bad`, reads return the error (never stale or partial data), and the owner is notified through `$intr` |
| bit flips | a flipped bit in a compressed frame can corrupt a whole segment (amplification), so the checksum is checked **before** a decode result is used; hardware ECC (memory-safety Section 10) remains the primary defence; a frame whose backing page was retired is re-fetched from `cl_swapped` or the source when available, else `bad` |
| provenance | frames and scratch are ordinary `$vmem` allocations with handles; no engine API takes or returns a physical address; views are borrows; scratch is `$own` |
| no code in frames | frames are data, never executable; code caches are never compressed |
| frozen data | a frozen slab's frames stay immutable; a write attempt is `ERR_VMEM_FROZEN_SLAB_WRITE` (`E8315`) |
| no faults | a corrupt or hostile frame produces a status, never a process fault (memory-safety Section 10.3) |

# 10. Controller Keys

The `$vmem` controller gains one optional block (**PENDING owner confirmation of the spelling**: the dunder control registry is closed and its change belongs to the dunder owner; the block below is the *content* the registry would hold).

| Key | Type | Default | Range | Meaning |
| :--- | :--- | :--- | :--- | :--- |
| `compress.enabled` | bool | `true` | | engine active |
| `compress.segment_bytes` | uint | `65536` | `4096 .. 2097152`, power of two | segment size |
| `compress.goal` | enum | `balanced` | `scan`, `balanced`, `size` | selection goal ([18](18-compression-stores-and-selection-policy.md)) |
| `compress.level_cap` | enum | `cl_swapped` | any level | deepest level allowed |
| `compress.begin_pressure` | float | `0.70` | `0.5 .. 0.95` | Section 3 |
| `compress.deepen_pressure` | float | `0.85` | `0.6 .. 0.98` | |
| `compress.cold_after_ms` | uint | `2000` | `100 .. 600000` | shares `$cold_after_ms` |
| `compress.cooldown_ms` | uint | `200` | `10 .. 10000` | `$compress_cooldown_ms` |
| `compress.cpu_pct` | uint | `10` | `1 .. 100` | background budget |
| `compress.decompress_quota` | size | `64 MiB` | | live scratch per tenant |
| `compress.verify` | bool | `true` | | round trip check of new frames below `cl_scan` |
| `compress.swap_encryption` | bool | `false` | | AEAD per swapped frame |
| `compress.hide_length` | bool | `false` | | size-class padding |
| `tiers.tier_four_zram.algorithm` | enum | `lz_four` | `lz_four`, `zstd` | the existing `algorithm` key, now naming engine codecs (`lzo` is not provided) |

Out-of-range values are rejected by the controller with `ERR_VMEM_POLICY_INVALID` (`E8344`).

# 11. Interplay With Migration, Dedup, Checkpoint and Compaction

| Subsystem | Rule |
| :--- | :--- |
| `page_migrate` | a migration may name a level transition; the staging step builds the new frame, the commit step flips the directory entry (`SYNC-GATE`); a failed staging step leaves the source authoritative; moving a `cl_scan` frame between tiers `2` and `1` is a byte copy of the frame (no re-encode) |
| `Origin +- Delta` dedup | applies to **raw** pages inside one tenant namespace; compression is applied after dedup; compressed frames are never deduplicated across tenants and never carry deltas |
| checkpoint | a checkpoint of a store may include `cl_swapped` frames **by reference** (the frame is already compressed and checksummed) instead of recompressing; chunk kind `vmem_compressed_frame` (**PENDING**: addition to the chunk kind list of memory-safety Section 10.3) |
| compaction and relocation | `frame_ref` is a logical handle; relocation of a frame follows the commit protocol of memory-safety Section 8.4 and is invisible to views (epoch bump) |
| `$gc` | stores are `$own` objects; frames are freed with the store; no collector involvement |
| ECC retirement | see Section 9, bit flips |

---

# 12. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md) · [`22-compression-determinism-errors-performance-and-tests.md`](22-compression-determinism-errors-performance-and-tests.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md)

## 13. Container storage forms (add-only)

For storage and transfer, a compression frame and a cold `$vmem` page (tiers 4 and 5) are wrapped in the unified value container (`docs/conventions/unified-value-container-format.md` Sections 15 and 18): the frame bytes are unchanged and are checked by `cmp_frame_read` on write and on read; a page record adds tier, extent and version. Persistent quantized streams are dense scalar runs. In memory SoA streams are unchanged. Adapters: `vetra/platform/storage_container/vmem_tiers.vtra`.
