# ARCHITECTURAL NOTE: HYPERFAST, HYPER-LOW-MEMORY & HYPER-LOW-COMPUTE COMPRESSED `$vmem` ACCESS (ALL VETRA DTYPES)

- **Parent Specification**: [`memory-safety.md`](memory-safety.md) (`$vmem` Unified Virtual Memory & Memory Safety Specification)
- **Type & Container References**: [`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md), [`vetra-dtypes.md`](../../.dmp/.fmt/vetra-dtypes.md), [`vetra-containers.md`](../../.dmp/.fmt/vetra-containers.md)
- **Source Prototype & Analysis**: [`mem compress.pdf`](../../.dmp/.compress/mem%20compress.pdf), [`hybrid_store.c`](../../.dmp/.compress/code/hybrid_store.c), [`main.c`](../../.dmp/.compress/code/main.c)
- **NOTE (purpose)**: This architectural note defines how Vetra's `$vmem` subsystem and its multi-tier backend (`$tier0_cache` CPU/GPU/MPU caches, `$tier1_vram` GPU HBM3/GDDR6X, `$tier2_dram` Host DDR5, `$tier3_cxl` CXL 3.0, `$tier4_zram`, and `$tier5_storage` NVMe) achieve **hyperfast access/retrieval**, **hyper-low memory footprint**, and **hyper-low compute** across **all Vetra datatypes and containers** (scalars, wide ints/floats, complex numbers, text, structs/enums, tensors, and graphs) by combining **frequency-ranked quantization / bit-packing**, **zero-decompression succinct/SIMD scanning**, and **zero-copy demand-paged `$vmem` views**.
- **NOTE (relation to `$tier4_zram` & `Origin ± Delta`)**: As defined in [`memory-safety.md`](memory-safety.md) Section 1.3, `$tier4_zram` provides cold page-level compression (LZ4/Zstd) that must decompress into `$tier2_dram` on touch. By contrast, the **Succinct / Quantized `$vmem` Store** architecture described in this note keeps hot and warm data **directly searchable, sliceable, and indexable in its compressed representation** across `$tier0_cache`–`$tier5_storage` without inflating pages back into raw UTF-8 or pointer-heavy objects.
- **NOTE (security invariant)**: Per [`memory-safety.md`](memory-safety.md) Section 1.3.1, secret-tagged allocations (`$secret`, `$tier1_secure_sram`) are **strictly excluded** from frequency-ranked compression, dictionary sharing, and deduplication to prevent compression side-channel leaks (`ERR_VMEM_POLICY_VIOLATION`).

---

## 1. Core Architectural Problem & Solution

Standard stream/block compression (DEFLATE, Gzip, or cold whole-page compression) minimizes storage size but imposes **catastrophic CPU and latency overhead** on random access and search because entire blocks must be decompressed before a single byte or token can be inspected.

To simultaneously optimize **latency**, **RAM/VRAM footprint**, and **compute cycles** across `$vmem`, Vetra combines three orthogonal mechanisms:

1. **Frequency-Ranked Quantization & Hierarchical Bit-Packing (Storage Layer)**:
   - Rank symbols, subwords, or phrases by descending frequency (PageRank / frequency-count ordering) so the most common symbols receive the smallest integer IDs.
   - Pack into the narrowest uniform fixed-width representation (`<= 16` symbols → 4-bit nibble-packed; `<= 256` → `uint8`; `<= 65536` → `uint16`), eliminating pointer overhead and string-object headers.
   - Optional multi-layer linguistic hierarchy:
     - **Layer 1 (Character / Byte Rank)**: Frequency-ranked `char_to_id` / `id_to_char` nibble or byte tables.
     - **Layer 2 (Subword / Word Token Library)**: BPE/WordPiece-style token IDs packed as `uint16` / `uint32` arrays.
     - **Layer 3 (Phrase / Grammar Rules)**: Grammar-based rules (Sequitur / Re-Pair style) for recurring multi-token clauses.
2. **Zero-Decompression In-Place Search & Succinct Indexing (Compute Layer)**:
   - Queries are quantized **once** (`O(|pattern|)`) into compact token IDs via `char_to_id` / token lookup, rather than decompressing the corpus.
   - Contiguous `uint8` / `uint16` `$vmem` buffers are scanned **in-place** via SIMD vector instructions (CPU AVX-512 / NEON `memmem`-class scanning) or GPU warp-parallel lane compares (`$pico_routine` / `SIME`).
   - For multi-gigabyte indexed corpora, **Wavelet Trees** (`O(1)` / `O(log σ)` `rank`, `select`, and `access` near Shannon entropy) and **FM-Index / Compressed Suffix Arrays** (BWT + entropy coding) enable microsecond substring/regex retrieval without full decompression.
3. **Zero-Copy Views & Demand-Paged `$tier5_storage` Backing (Memory & I/O Layer)**:
   - Slices (`[start : start + len]`) return lightweight `$vmem` views/descriptors (`zero_copy_slice`) with **zero heap allocation and zero data duplication**.
   - Only the small matched slice is selectively decoded via `id_to_char` (`decode_slice`) when human-readable output is required.
   - Persistent quantized streams on `$tier5_storage` are demand-paged directly into `$vmem` (POSIX `mmap(PROT_READ, MAP_PRIVATE)` / `O_DIRECT` + `io_uring` / GPUDirect Storage), allowing multi-gigabyte datasets to mount instantly while faulting in only queried pages.

---

## 2. Multi-Tier `$vmem` Backend Mapping

| `$vmem` Tier | Hardware Substrate | Role in Compressed / Succinct `$vmem` Pipeline | Why It Minimizes Footprint, Latency & Compute |
| :-: | :--- | :--- | :--- |
| **0** | `$tier0_cache` (CPU L1/L2/L3, GPU Shared/L2, MPU SRAM) | Holds frequency LUTs (`char_to_id[256]`, `id_to_char[256]` = 512 B total), quantized query vectors, and active SIMD/warp scan windows | 512 B LUT fits entirely inside L1D / GPU LDS (`< 1 ns`); uniform `uint8`/`uint16` tokens maximize cache-line density and coalesced loads |
| **1** | `$tier1_vram` (GPU HBM3 / GDDR6X, Accelerator DRAM) | Holds hot quantized token tensors/streams for GPU SM warp-parallel pattern matching, Wavelet Tree bitvectors, and selective decode | Replaces bloated string/object graphs with dense `uint8`/`uint16` arrays; enables TB/s coalesced HBM3 scans with zero CPU bounce copies |
| **2** | `$tier2_dram` (Host DDR4/DDR5, NUMA-aware) | Default home for quantized `HybridStore` arrays, demand-paged `mmap` fault targets, and multi-core OpenMP/`$par_for` chunked scans | Zero pointer chasing; NUMA-local parallel scans saturate memory bandwidth at near-zero CPU decode cost |
| **3** | `$tier3_cxl` (CXL 3.0 Pooled / Fabric Memory) | Hosts shared read-only quantized corpora and dictionary tables across sockets/nodes via `compact_64` / `medium_128` / `extended_256` `$vmem` views | Multiple compute nodes scan the same compressed CXL pool without duplicating data into local DRAM |
| **4** | `$tier4_zram` (Cold Compressed RAM Pool) | Cold page-level LZ4/Zstd backing for inactive non-secret pages | Complementary to hot succinct stores: cold regions spill to `$tier4_zram`, while hot queryable regions stay directly scannable in `$tier1`/`$tier2` |
| **5** | `$tier5_storage` (NVMe SSD / `io_uring` / GDS) | Stores serialized quantized token streams (`hybrid_store_save`) and succinct index blocks for instant demand-paged mounting (`hybrid_store_load_mmap`) | Eliminates eager `read()` + `malloc()` full-file loading; OS/VMM pages in only touched 4 KB / 2 MB `$vpage` regions on demand |

---

## 3. Parallel Execution Model (`SIME` / `MIME` & `$tc` Integration)

To scale zero-decompression search across multi-core CPUs and GPU/MPU fabrics, `$vmem` applies **Zero-Copy Chunk Partitioning with Boundary Overlap** (as prototyped in `hybrid_store_search_parallel` with OpenMP):

1. **Zero-Copy Chunking**: A `$vmem` token buffer of length `N` is logically partitioned across `T` workers (`$par_for` / `$tc` worker clones) via base-offset pointer arithmetic (`base + tid * chunk_size`) with zero buffer copies.
2. **Boundary Overlap Safety (`p_len - 1`)**: Each non-final chunk extends by `(pattern_len - 1)` bytes/tokens into the next chunk so patterns straddling core or page boundaries are never missed.
3. **Lock-Free Aggregation**: Per-worker match counts are combined via lock-free reduction (`reduction(+:total_matches)` / atomic `__pipeline__` or `$rob` slot commit), avoiding mutex contention.
4. **Execution Classification (`memory-safety.md` Section 16)**:
   - **Query quantization & slice view creation**: `COMPUTE` (pure, non-blocking, zero gate).
   - **In-memory SIMD / warp chunk scan**: `COMPUTE` (or `ASYNC` returning `$handle[T]` when dispatched across `$tc` workers / GPU streams).
   - **Demand-paged fault from `$tier5_storage` / `$tier3_cxl` migration**: `ASYNC` (completes via `$intr` / `$intr_cycle`, or `SYNC-GATE` only at page-table/TLB commit).

---

## 4. Reference Prototype Mapping (`hybrid_store.c` → `$vmem`)

| Prototype Component (`hybrid_store.c`) | `$vmem` / Vetra Subsystem Equivalent | Performance / Footprint Property |
| :--- | :--- | :--- |
| `char_to_id[256]`, `id_to_char[256]` | `$tier0_cache`-resident 512 B LUT (or `$rodata` deduplicated table) | Constant-time $O(1)$ encode/decode per symbol; fits in 8 cache lines |
| `store->data` (`uint8_t*` / `uint16_t*`) | Contiguous `$vmem` buffer (`$buf` / `$arr`) in `$tier2_dram` or `$tier1_vram` | Uniform fixed-width stream; zero object/pointer overhead |
| `hybrid_store_load_mmap` (`mmap(PROT_READ, MAP_PRIVATE)`) | Demand-paged `$tier5_storage` → `$tier2_dram` / `$tier1_vram` `$vmem` mapping | Instant mount of GB-scale corpora; zero RAM duplication |
| `hybrid_store_search` (`memmem` on `query_tokens`) | `SIME` SIMD / GPU warp-parallel scan directly on quantized `$vmem` stream | Zero decompression; hardware-vectorized throughput |
| `hybrid_store_search_parallel` (`#pragma omp parallel`) | `$par_for` + `$tc` chunked scan with `(p_len - 1)` boundary overlap | Linear multi-core / multi-SM scaling with zero lock contention |
| `hybrid_store_decode_slice(start, len)` | Zero-copy `$pslice` / view + selective `id_to_char` decode on match window | Only requested result bytes are ever inflated |

---

## 5. Universal Extrapolation Across All Vetra Datatypes (`SuccinctVmemStore[T]`)

The `HybridStore` pattern (`char_to_id` / `id_to_char` + contiguous `uint8`/`uint16` stream + `memmem` + `mmap` + `decode_slice`) generalizes directly to **every Vetra datatype** by replacing `char` with a typed **`Codec[T]`** (`encode_val[T]` / `decode_val[T]`) that maps values into compact, SIMD-scannable `$vmem` lanes:

| Vetra Dtype Family | Compressed `$vmem` Representation | Zero-Decompression Operations (In-Place) | Selective Decode / View |
| :--- | :--- | :--- | :--- |
| **Text & Characters** (`char8`/`char16`/`char32`, `str`, `cstr`, `bstr`) | Frequency-ranked 4-bit nibble, `uint8`, or `uint16` token IDs; Wavelet Tree / FM-Index + optional BPE/grammar layers | Query quantized once (`O(\|pattern\|)`); SIMD `memmem` / warp scan; `rank`, `select`, `access` | `$pslice` / zero-copy view; `id_to_char` on matched window only |
| **Logical & Raw Octets** (`bool`, `byte4`, `byte`) | `bool` packed as 1-bit bitvectors (`64` per `uint64` word) across declarations & control-flow predicates, with `1`-byte ABI fallback; `byte4` packed 2-per-byte; `byte` frequency-ranked or RLE-bitmask | Popcount, bitwise `AND`/`OR`/`XOR`, SIMD byte-mask match, `rank1`/`select1` directly on packed bits | Unpack single bit/nibble via shift+mask on read (`> 0` → `1`, `<= 0` → `0`) |
| **Signed & Unsigned Integers** (`int4`–`int8k`, `uint4`–`uint16k`) | **Frame-of-Reference (FoR) + Delta bit-packing** (`min + delta` in `uint4`/`uint8`/`uint16`) for numeric ranges; **Frequency-Ranked Dictionary IDs** (`uint8`/`uint16`) for repeated or wide `128b`–`16kb` keys (UUIDs, hashes, post-quantum keys) | Equality (`==`, `===`), range predicates (`<`, `>`, `..`, `..=`), `min`/`max`, `COUNT`, and `SUM` (`base * count + sum(deltas)`) via AVX-512 / SVE2 / GPU warp comparisons without widening to `64b`–`16kb` | Reconstruct `base + delta` or `id_to_int[id]` only for matched indices |
| **Floating-Point & Micro-Floats** (`float4-2e1m`, `float8-3e4m`, `float8-4e3m`, `float16`–`float16k`) | **Frequency-Ranked Codebook LUT** (`4b`/`8b`/`16b` IDs → `id_to_float` LUT in `$tier0_cache` L1/LDS); **Zero/Sparsity Bitmask + Non-Zero Packed Stream**; or **Exponent-Shared / Truncated-Mantissa** lanes | Exact/tolerance match, histogram/mode, sparse zero-skipping, and **LUT-assisted dot products / `SIME` GEMV** directly on `uint4`/`uint8` codebook indices in `$tier1_vram` / `$tier0_cache` | `id_to_float[id]` or exponent+mantissa reassembly only on final output slice |
| **Complex Numbers** (`cmplx-int*`, `cmplx-uint*`, `cmplx-float*`) | **SoA Split (`re[]` + `im[]`)** with independent compression per component (e.g., purely real or sparse-imaginary signals collapse `im[]` to a tiny bitmask) | Independent SIMD scans on `re[]` or `im[]`, conjugate (`im` sign flip in LUT), and fast magnitude-bound rejection without interleaving AoS padding | Recombine `{ re[i], im[i] }` only for requested slice indices |

> **NOTE (Boolean 1-Bit & Control-Flow Packing with 1-Byte Fallback):** Giving `bool` a full 1-byte (`8`-bit) slot in memory wastes 7 bits per value. Vetra keeps **1 byte as the fallback / ABI-visible representation** (and in source semantics `bool` behaves as a 1-byte logical value where **any value `> 0` converts to `1` and any value `<= 0` converts to `0`**), while the compiler **counts and packs all booleans** not only at variable/field definitions, but also across **conditional and control-flow statements** (`$if`/`$elif`/`$else`, `$switch`/`$case`, `$match`, loop predicates) — assigning **1 bit each** (or compact **multi-bit packed words** for multi-branch `if`/`else if`/`else` and `switch`/`case` state/predicate groups) in `$vmem` and registers so zero bits are wasted.

---

## 6. Extrapolation to Vetra Containers & Composite Structures

| Vetra Container / Construct | Compressed `$vmem` Layout | Why It Saves Memory, Compute & Latency |
| :--- | :--- | :--- |
| **Records & Algebraic Types** (`$struct`, `$enum`, `$union`, `$tuple`, `$stmac` `$state_*`) | **Columnar / SoA Decomposition**: split homogeneous arrays into per-field compressed `$vmem` columns (`$enum` tags in 4-bit/8-bit IDs, `bool`s in bitsets, numerics in FoR/codebooks, strings in `HybridStore`) | Predicate pushdown (e.g. `records[i].state == $state_ready`) scans **only** the 4-bit/8-bit tag column in `$tier0_cache`; untouched columns remain cold on `$tier5_storage` |
| **Tensors, Matrices & Parametric ML** (`$vec`, `$mat`, `$tensor`, `$poly`, `$diagconv`, `$param`..`$ppl`) | 4-bit (`int4`/`uint4`/`float4-2e1m`) & 8-bit (`float8-*`) codebook indices in `$tier1_vram` HBM3 + `$tier0_cache` dequant LUTs; sparse CSR/bitmask for `$diagconv` and pruned weights. **Parametric container exception:** `$param`..`$ppl` do not use elastic width stretching (fixed precision), **must still support `$vmem` compression**, allow only `int`/`uint`/`float`/`bool` (atomic) + `complex` (non-atomic), cap at **32 bits** (`64` bits only via top-of-file Vetra env variable; `> 64` forbidden) | Multiplies effective HBM3 capacity and bandwidth (`2–8×`); `$stop_grad` / frozen weights demand-page directly from `$tier5_storage` via GDS; `$pslice` views avoid tensor copies |
| **Associative, Sequence & Graph Containers** (`$arr`, `$list`, `$dict`, `$hash_table`, `$set`, `$btree_map`, `$tree`, `$graph`) | **Succinct LOUDS bitvectors** (`$tree`) and **delta-packed CSR** (`$graph`) instead of `64b`/`256b` `$vmem` node pointers; dictionary-encoded keys/values in `$dict` / `$set` / `$hash_table` | Eliminates pointer-chasing cache misses across `$tier2_dram` / `$tier3_cxl`; parent/child/degree queries run in `O(1)` via `rank`/`select` on cache-resident bitvectors |
| **Hardware Buffers & Registers** (`$buf`, `$reg`, `$vpage`, `$chan`, `$rob`) | Uniform `uint8`/`uint16` ring slabs aligned to `$tier0_cache` cache lines and `$vpage` boundaries (`4 KB` / `2 MB`) | Matches `SISO`/`SIPO`/`PIPO`/`FIFO` streaming topologies with zero scatter-gather overhead |

---

## 7. Summary of Design Rules for `$vmem` Backends

1. **Keep Hot Data Queryable While Compressed**: Prefer uniform `nibble`/`uint8`/`uint16` frequency-ranked streams, FoR deltas, SoA columns, and succinct bitvectors in `$tier0`–`$tier3` over opaque block compression whenever data is actively searched, filtered, or sliced.
2. **Quantize Queries, Not Corpora**: Always translate search patterns, equality keys, and range bounds into the compressed domain once (`O(|query|)`), never decompress the target `$vmem` region for scanning.
3. **Decompose Composite Types into SoA Columns**: Store `$struct`, `$enum`, `cmplx-*`, and `$state_*` collections column-wise so queries only fault in and scan the relevant column pages.
4. **Demand-Page `$tier5_storage` & Slice by View**: Back large read-mostly stores from `$tier5_storage` via demand paging (`mmap`/GDS) and expose sub-ranges exclusively as zero-copy `$vmem` views (`$pslice`), decoding only final output windows.
5. **Enforce `$secret` Isolation**: Never apply frequency ranking, codebook/dictionary deduplication, or compression to `$secret`-tagged `$vmem` allocations (`ERR_VMEM_POLICY_VIOLATION`).


---

## 8. Added Rows: `$frac`, `$decimal`, `str16`/`str32`, `$stack` (RESOLVED owner decision 2026-11-19)

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.

| Construct | Compressed `$vmem` Representation | In-Place Operations | Allocation Rule |
| :--- | :--- | :--- | :--- |
| `$frac($_dtype)` | SoA `(sign[] 1-bit, num[], denom[])`, `num`/`denom` at narrowest active unsigned width | `O(1)` sign test, `denom == 1` integer test, compare via cross product | Value type; arrays elastic up to `$_dtype`; zero is `sign == false, num == 0, denom == 1` |
| `$decimal($_esize, $_msize)` | `sign` bitvector + nibble-packed `exp` and `mantissa` (2 nibbles per byte), trailing zero nibbles elided | Nibble-wise sign/exponent compare without widening | Allocated by active nibble count; stretches up to `$_esize`/`$_msize` |
| `str16` / `str32` | `char8` tokens until a wider scalar is stored, then `uint16`/`uint32`; Wavelet Tree / FM-Index for large read-mostly data | Same as `str` row of §5 | Empty never allocates; owned growth doubles from `16` bytes |
| `$stack[T]` | Contiguous slab (`capacity` slots); cold bottom pages may go to `$tier4_zram`/`$tier3_cxl` under `__stackpointer__` | Top-of-stack stays resident; cold pages fault on deep `pop` | `capacity == 0` until first push; `max(capacity * 2, top + additional)` growth |


---

## 9. Full Specification and Reconciled Numbers (add-only, 2026-11-20)

> **Decision (owner)**: the compression engine lives in the VVM package as `platform/vvm/compression`; the engine `engines/vmem_succinct_store` becomes a part of it; `std/core/compress` stays the user-level library on top. The complete specification is [`../platform/vvm/16-compression-engine-scope-and-layering.md`](../platform/vvm/16-compression-engine-scope-and-layering.md) to [`24-compression-gap-list.md`](../platform/vvm/24-compression-gap-list.md); this note stays the architectural summary and the source of Sections 5, 6 and 8 (dtype and container rows), which the specification keeps and extends ([`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Sections 6 and 7).

| Statement of this note | Reconciled value (specification) |
| :--- | :--- |
| the prototype "compresses" text by frequency rank | the prototype stores each rank id in **one byte**: `225000` bytes in, `225000` bytes out (`100.0 percent`, MEASURED); the ranked alphabet is a packing and scan property; tight `rank_pack` of the same corpus (`29` distinct bytes, `5` bits) is `140625` bytes (`62.5 percent`, COMPUTED); order-zero entropy is `4.44` bits per byte (`55.5 percent`) |
| nibble packing for `<= 16` symbols, `uint8` for `<= 256`, `uint16` for `<= 65536` | the aligned modes of `rank_pack` (`4`, `8`, `16` bits) plus a tight mode of any width `1 .. 16`; units of `1`, `2` and `4` bytes; `rank_pack` of [`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md) Section 4.3 |
| `hybrid_store_search_parallel` (OpenMP) | not present in the prototype file; the chunk-and-overlap contract is normative in [`../platform/vvm/21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) Section 6 |
| `$tier4_zram` (Section 2, row 4) holds cold LZ4 or Zstd pages | realised as level `cl_packed`; the scan-capable forms of this note are level `cl_scan`; the swapped form is `cl_swapped` ([`../platform/vvm/21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) Section 2) |
| `15 to 30 percent of raw` for token arrays (source comparison table) | ESTIMATE only; needs word tokens or entropy coding; no measurement exists |
| `Codec[T]` with `encode_val` and `decode_val` (Section 5) | the codec catalog and frame of document 17; the selection policy of document 18 Section 5 |
| `$secret` exclusion (header note, Section 7 rule 5) | unchanged; enforced by the engine with `ERR_VMEM_POLICY_VIOLATION` (`E8345`) |
| the prototype's bugs (uninitialised `char_to_id` for absent bytes, wrapping bounds test, `NUL` terminated results, unvalidated mapped ids) | corrected in the contract; list in [`../platform/vvm/23-compression-prototype-port-and-module-parts.md`](../platform/vvm/23-compression-prototype-port-and-module-parts.md) Section 2 |

Error codes: the built engine's local values `14400 .. 14404` and `14499` collide with a registered band and are replaced by the proposed band `E8380..E8399` (**PENDING owner confirmation**, [`../platform/vvm/22-compression-determinism-errors-performance-and-tests.md`](../platform/vvm/22-compression-determinism-errors-performance-and-tests.md) Section 3).

## 10. LOUDS, balanced parentheses and CSR forms for graphs and trees (`.vgr`)

The succinct tree and graph forms of [`../std/graphs/std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md) (LOUDS of 2 bits per node, balanced parentheses, delta coded CSR with Elias-Fano offsets, column codecs for node and edge structs) are **storage and transport encodings**: they are decoded into explicit inode arrays when loaded; queries, caches and the `$vmem` tiers use the explicit form, never rank and select navigation on LOUDS.
