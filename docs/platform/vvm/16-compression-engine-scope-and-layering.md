# VVM COMPRESSION ENGINE: SCOPE, LAYERING AND MODULE MAP (`platform/vvm/compression`)

- **NOTE (decision, owner)**: the Vetra compression engine lives in the VVM package as `platform/vvm/compression`, because `$vmem` is the VVM's memory plane. The engine `vmem_succinct_store` (note [`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md)) becomes a part of it; `std/core/compress` ([`../../std/core/std-compress-library.md`](../../std/core/std-compress-library.md)) stays the user-level library on top.
- **NOTE (set)**: documents 16 to 24 of this folder are one specification: [16](16-compression-engine-scope-and-layering.md) scope and layering, [17](17-compression-codec-catalog-and-frame-formats.md) frame and codec formats, [18](18-compression-stores-and-selection-policy.md) stores and selection by dtype, [19](19-compression-llm-weights-kv-and-neural-codec.md) LLM weights, KV, activations and the neural codec, [20](20-compression-text-code-vlz-and-sealed-interplay.md) text, code, VLZ and sealing, [21](21-compression-vmem-integration.md) `$vmem` integration, [22](22-compression-determinism-errors-performance-and-tests.md) determinism, errors, performance, tests, vectors, [23](23-compression-prototype-port-and-module-parts.md) prototype port and parts, [24](24-compression-gap-list.md) gap list.
- **NOTE (status marks)**: **DESIGN** (specified, not built), **BUILT** (exists in `vetra/`), **ESTIMATE** (a target, not measured), **COMPUTED** (derived by exact arithmetic or by a scratch tool outside the repository), **MEASURED** (observed on the C prototype), **PENDING** (needs owner confirmation).
- **NOTE (rules of this set)**: snake_case, no digits in new identifiers (sizes are spelled: `nibble`, `byte`, `word`), no C in the repository (the prototype is mapped in [23](23-compression-prototype-port-and-module-parts.md), never ported), the engine is `.vtra` only, the engine invents no registry code outside the band proposed in [22](22-compression-determinism-errors-performance-and-tests.md) Section 3.

## Table of Contents

1. [Purpose and Scope](#1-purpose-and-scope)
2. [Layering](#2-layering)
3. [Module Map of `platform/vvm/compression`](#3-module-map-of-platformvvmcompression)
4. [Vocabulary](#4-vocabulary)
5. [Design Principles](#5-design-principles)
6. [Source Reconciliation (what the sources say, what is kept)](#6-source-reconciliation)
7. [Cross-Links](#7-cross-links)

---

# 1. Purpose and Scope

The engine gives every `$vmem` allocation the means to occupy less memory without losing the ability to be read, searched and sliced cheaply. It specifies:

| Area | Content | Document |
| :--- | :--- | :--- |
| frame and codec catalog | one self-describing, checksummed frame; codec ids; per-codec parameters and block layouts | 17 |
| stores | `HybridStore` (ranked alphabet), `SuccinctVmemStore` (lanes, wavelet, FM, LOUDS, CSR), columnar and record stores | 18 |
| selection | one deterministic policy mapping dtype and container to codecs, including `$frac`, `$decimal`, `cmplx-*`, `byte*`, `str*`, `$stack`, `$list`, maps, sets, tensors | 18 |
| model data | quantization tiers, grouping, outliers, entropy coding, decode on demand, layer streaming, KV and activation compression, error bounds, the neural (language-model) codec | 19 |
| text and code | VLZ for VBF and DCVBF names and comments, dictionaries, the sealed-store order of operations | 20 |
| `$vmem` | compression levels, thresholds, promotion and demotion, pinning, segments, views, scan without decompress, writes, concurrency, async, memory safety | 21 |
| rules | determinism, error band, performance targets, tests, conformance vectors | 22 |
| code | port rules for the prototype, parts of the module | 23 |

Not in scope: the `$tier4_zram` page compressor of [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 1.3 keeps its own contract (cold, whole page, `lz4`/`zstd`), now implemented by this engine's `cl_packed` level ([21](21-compression-vmem-integration.md)); the checkpoint hypercompression of memory-safety Section 10.3 reuses the codecs and transforms of [17](17-compression-codec-catalog-and-frame-formats.md) and keeps its own chunk format; archives (`tar`, `zip`) and streaming objects stay in `std/core/compress`; file systems and network protocols that compress are consumers, not parts.

---

# 2. Layering

```mermaid
graph TD
    APP["programs and std libraries"] --> LIB["std/core/compress: one-shot buffer API, streams, archives, library-only codecs"]
    APP --> MEMLIB["std/core/mem, std memory resources: allocator and store registration"]
    LIB --> ENG
    MEMLIB --> ENG
    subgraph ENG["platform/vvm/compression (this engine)"]
        REG["registry"] --> COD["codecs (frame, transforms, entropy, general block codecs)"]
        HS["hybrid_store, succinct_store, columnar_store"] --> COD
        LLM["llm_weights, neural_codec"] --> COD
        TXT["text_code (VLZ, dictionaries)"] --> COD
        TIERS["vmem_tiers, views, async_io, safety"] --> HS
    end
    ENG --> VMEM["platform/vvm/memory: $vmem tiers, translation tables, page_migrate"]
    ENG -. "seal layer hooks (compress then encrypt)" .-> SEAL["platform/seal"]
```

| Rule | Statement |
| :-: | :--- |
| 1 | **No lower layer depends on a higher one** ([`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) invariant 9): the engine imports nothing from `std/`. |
| 2 | **One implementation per core codec.** The core set (frame, `crc32c`, `xxh_thirty_two`, `xxh_sixty_four`, bit io, range coder, `rans`, canonical Huffman, `lz_four`, `zstd` decoder and fast encoder, `vlz`) is implemented once, inside `codecs`. `std/core/compress` re-exports them and keeps the library-only codecs (`deflate`, `zlib`, `gzip`, `snappy`, `lzma`, `xz`, `bzip_two`, archives, stream objects). The physical move of the existing parts is a gap-list item ([24](24-compression-gap-list.md)). |
| 3 | **Extension codecs** (library-only ones) are reachable from the engine through the registry hook `codec_provider` only when a provider registered at start-up; a frame with such a codec id on a host without provider is `ERR_CMP_UNKNOWN_CODEC`. |
| 4 | **The library is the user surface**: programs call `compress::*`; `$vmem` placement, levels, segments and views are driven by the memory library and by the allocator policy, never by user code calling codec functions on live `$vmem` pages. |
| 5 | **Compression is a property of a segment**, never of a type: a type contributes a selection rule ([18](18-compression-stores-and-selection-policy.md)), the segment carries the codec. |
| 6 | **Secrets are never compressed** ([`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 1.3.1): a segment of a `$secret` allocation is refused with `ERR_VMEM_POLICY_VIOLATION` (`E8345`). |

---

# 3. Module Map of `platform/vvm/compression`

Folder `vetra/platform/vvm/compression/`, facade `vpi.vtra`, each part a file named by function, `INTERFACES.md` and `GAPS.md` required ([`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 2.1).

| Part | Content | Specified in |
| :--- | :--- | :--- |
| `errors` | status values of the band `VmemCompressError`, `cmp_error_name` | 22 |
| `codecs` | frame reader and writer, checksum, bit io, transforms (`byte_shuffle`, `xor_stride`, `delta`), packers (`rank_pack`, `for_pack`, `delta_pack`, `codebook`, `bitvector`, `sparse_bitmask`, `soa_split`), `rle`, `rans`, `lz_four`, `zstd` | 17 |
| `registry` | codec table (id, name, flags, limits, provider), selection policy functions, dictionary registry | 17, 18 |
| `hybrid_store` | ranked alphabet store over bytes and units: build, `get`, `find`, `count`, `decode_slice`, save and mount | 18 |
| `succinct_store` | lane store, wavelet matrix, FM index, LOUDS, CSR | 18 |
| `columnar_store` | record, tensor, map and graph stores built from column segments | 18 |
| `llm_weights` | block quantization, outliers, weight image, tile index, layer streaming, KV and activation codecs | 19 |
| `neural_codec` | predictor contract, integer arithmetic coder, block framing, raw bypass | 19 |
| `text_code` | VLZ, dictionaries, name-table rules, sealed-store order | 20 |
| `vmem_tiers` | levels, heat tracking, thresholds, promotion, demotion, segment directory | 21 |
| `views` | `CompressedView`, pin interplay, scan and slice operations | 21 |
| `safety` | limits, quotas, zeroization, tamper checks, secret exclusion | 21 |
| `async_io` | async compress, decompress, swap in and out, completion protocol | 21 |

Existing code that becomes part of this module and its mapping: [23](23-compression-prototype-port-and-module-parts.md) Section 3.

---

# 4. Vocabulary

| Term | Meaning |
| :--- | :--- |
| **unit** | the smallest symbol a codec ranks or packs: a byte, a `char16`, a `char32`, an element of a lane |
| **segment** | a contiguous logical range of a `$vmem` allocation, `segment_bytes` raw bytes (default `65536`), aligned to `$vpage`; the unit of compression, residency and checksum |
| **frame** | the serialized, self-describing, checksummed form of one compressed segment ([17](17-compression-codec-catalog-and-frame-formats.md) Section 2) |
| **codec** | a reversible (or declared lossy) transform plus coder with an id in the catalog |
| **store** | a collection of segments plus a directory giving random access, search and slicing |
| **level** | one of `cl_raw`, `cl_scan`, `cl_packed`, `cl_swapped` ([21](21-compression-vmem-integration.md) Section 2) |
| **scan capable** | a codec whose payload supports equality, range and pattern queries without producing the raw bytes |
| **view** | a borrowed, bounds-checked window over a segment or store, never owning data |

---

# 5. Design Principles

1. **Keep hot data queryable while compressed**; use opaque block codecs only for cold data (`cl_packed`, `cl_swapped`).
2. **Quantize queries, not corpora**: a query is translated into the compressed domain once, `O(|query|)`.
3. **Every frame is self-describing**: nothing needed to decode lives outside the frame except a named dictionary or model identified by hash.
4. **Deterministic**: the same input, policy and engine version give byte-identical frames ([22](22-compression-determinism-errors-performance-and-tests.md) Section 1).
5. **Bounded**: every decoder knows its output bound before it writes the first byte.
6. **Lossless by default**: a lossy codec is used only on data whose declaration allows it (`$param` family weights and activations on request, [19](19-compression-llm-weights-kv-and-neural-codec.md)), carries the `lossy` flag and a recorded error bound.
7. **One table per fact**: codec ids, limits and error values each have one source (the registry part and the band of [22](22-compression-determinism-errors-performance-and-tests.md)).

---

# 6. Source Reconciliation

| Item | What the sources say | Kept in this specification |
| :--- | :--- | :--- |
| prototype ratio | the C prototype maps each byte to a rank id stored in **one byte**; its own run prints `Compressed Store RAM Size: 225000 bytes (100.0% of original)` (MEASURED); nibble packing and 16-bit ids are described in the prose but not implemented | the ranked alphabet is a **packing** plus a **scan** property, not a size reduction by itself: `rank_pack` reaches `62.5%` on the prototype corpus only in tight mode (5 bits for 29 symbols, COMPUTED), `100%` aligned ([23](23-compression-prototype-port-and-module-parts.md) Section 2) |
| comparison table | an "in-memory succinct" row with `15 to 30 percent of raw` | an ESTIMATE that needs token or entropy layers: order-zero entropy of the prototype corpus is `4.44` bits per byte, `55.5%` (COMPUTED); word tokens and entropy codecs are the layers that approach it |
| parallel search | the architectural note cites `hybrid_store_search_parallel` (OpenMP) | the prototype file has no such function; the chunk-with-overlap rule is specified here as the contract ([21](21-compression-vmem-integration.md) Section 6) |
| ties in rank | the prototype sorts with a stable bubble sort, so equal counts keep ascending byte value | kept as the normative tie rule: count descending, symbol ascending |
| `decode_slice` bounds | prototype tests `start + length > data_len` (can overflow) | checked as `start <= len && length <= len - start` |
| neural coder total | the arithmetic coder of the sources uses a total of `16384`, impossible for a `151936` entry vocabulary with a floor of one | total is `2^24` ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 7) |
| `$tier4_zram` | memory-safety: cold page compression, decompress on touch | realised as level `cl_packed`; scan-capable segments stay in `cl_scan` |

# 7. Cross-Links

[`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../../engines/weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)
