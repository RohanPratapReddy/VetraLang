# VVM COMPRESSION ENGINE: TEXT AND CODE COMPRESSION, VLZ AND THE SEALED STORE

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). The VLZ stream, its models, dictionaries and normative reference encoder are defined in [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) Section 9 and are **not restated**; this document says how the engine hosts them and how text, code and sealed data are treated.
- **NOTE (what plain VBF has)**: plain VBF version 2 holds no names; the names and comments of a program live in DCVBF recovery text ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)). The 6-bit alphabet of the first draft is a **validated symbol set only** (`[A-Za-z0-9_]+`, first symbol not a digit, at most `255` bytes, `NUL` terminated), not a storage form ([`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md)).

## Table of Contents

1. [Where Text and Code Compression Applies](#1-where-text-and-code-compression-applies)
2. [VLZ in the Engine](#2-vlz-in-the-engine)
3. [Names and Comments](#3-names-and-comments)
4. [Source and Log Text in `$vmem`](#4-source-and-log-text-in-vmem)
5. [Dictionaries](#5-dictionaries)
6. [Sealed-Store Interplay](#6-sealed-store-interplay)
7. [Side Channels](#7-side-channels)

---

# 1. Where Text and Code Compression Applies

| Place | Codec | Owner of the decision |
| :--- | :--- | :--- |
| VBF section (`comp = 2`) | `vlz`, `dict_id 0`, `props 0x00` for binary sections | the VBF producer (VBF document 11 Section 4); the engine supplies the codec |
| DCVBF recovery text, names, comments | `vlz`, `props 0x03`, `dict_id 1` (`RTX1`) or `2` (`RTX2`) | the DCVBF emitter |
| source bundles and resources before sealing | `vlz` (text), `zstd` (binary), by the producer's pinned encoder | the sealing producer ([`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) Section 5.4) |
| compiler and tool working set in `$vmem` (symbol tables, source buffers, logs) | `rank_pack`, `token_rank`, `wavelet_matrix`, `fm_index`, `vlz` by Section 4 and [18](18-compression-stores-and-selection-policy.md) Section 6 | the allocator policy |
| text of `str` values | the character rows of [18](18-compression-stores-and-selection-policy.md) Section 6 | selection policy |

# 2. VLZ in the Engine

| Item | Rule |
| :--- | :--- |
| codec id | `18` ([17](17-compression-codec-catalog-and-frame-formats.md) Section 5.5); the payload is the VLZ stream byte for byte, so a VBF section stream and an engine frame carry the same bytes |
| encoder | the **normative greedy reference encoder** (window `65536`, `lc 3 lp 0 pb 0` for text, `lc 0` for binary, canonical range-coder finish); any other encoder is not byte-exact and is not used where reproducibility is required (VBF, DCVBF, sealed builds) |
| decoder limits | those of the VBF document (output equal to the declared `raw_len`, at most `2^31 - 1`; the frame cap of `2^26` is stricter and applies to frames; ratio `1024`; memory: history is output plus dictionary, model state about `50 KiB`); the stricter limit wins |
| API | `cmp_vlz_encode(src, dict_id, props, dst, dst_cap, &len)`, `cmp_vlz_decode(stream, dst, dst_cap, &len)`, `cmp_vlz_frame_wrap(stream, frame_out)`; status values of [22](22-compression-determinism-errors-performance-and-tests.md) Section 3; the VBF verifier maps every decoder failure to its own registry entry (`V1.13`) and the engine does not change that mapping |
| single implementation | the existing parts `vlz_decoder`, `vlz_reference_encoder`, `vlz_dictionary` of `std/core/compress` move into `codecs` (rule 2 of document 16) and `std/core/compress` re-exports them; the byte-exactness vectors of VBF document 11 Section 9.9 are conformance vectors of the engine ([22](22-compression-determinism-errors-performance-and-tests.md) Section 6) |
| streaming | none required: VLZ streams are decoded whole into a buffer bounded by `raw_len` |
| small inputs | the stream has a three-byte minimum header; the acceptance rule of [18](18-compression-stores-and-selection-policy.md) Section 5 keeps small inputs raw (a `25` byte `FLOW` becomes `26` bytes and stays raw) |

# 3. Names and Comments

Names are `[A-Za-z0-9_]+` (the validated set, `64` symbols), at most `255` bytes. Three storage forms exist:

1. **Persisted** (DCVBF recovery text, logs, sealed bundles): VLZ with dictionary `1` or `2`.
2. **In memory, search heavy** (compiler symbol tables, name interners): a **names column** (the concatenated name bytes without terminators) as `rank_pack` with the **fixed** alphabet of the `64` symbols in ASCII order (exactly `6` bits per character, tight, `75 percent` of the bytes, scan capable) and an **offsets column** (`for_pack` or `delta_pack`). A pinned alphabet is a **store policy**: the frame still lists the alphabet and a decoder never relies on rank order ([17](17-compression-codec-catalog-and-frame-formats.md) Section 4.3); ids are stable across segments, so a name translates once for the whole store.
3. **In memory, sorted** (export tables, sorted symbol lists): **front coding** (shared-prefix length `ULEB`, suffix length `ULEB`, suffix bytes) per leaf segment, then `vlz` on the cold level.

Comments are free text: policy `text` (lc `3`), `token_rank` for large comment corpora, VLZ with dictionary `1` when persisted. Names occurring in the public dictionary cost a few bits when persisted with dictionary `1` (the design purpose of the dictionary); user-private names are never added to a released dictionary.

# 4. Source and Log Text in `$vmem`

| Case | Rule |
| :--- | :--- |
| a source file buffer being edited or compiled | `cl_raw` while writable; read-only snapshots (parse results referencing it) may move to `cl_scan` (`rank_pack` aligned `8`); identifier search runs on the ids |
| a corpus of sources (a package, an index) from `1 MiB` | `token_rank` per segment plus `wavelet_matrix` and `fm_index` over the ranked ids: `count`, `locate` of an identifier or phrase in microseconds without decoding; `extract(start, len)` returns the lines around a hit |
| logs and traces | append-only: the open tail segment stays `cl_raw`, closed segments are `chain(token_rank, rans)` or `vlz`; search by `fm_index` per closed segment |
| code that is executed | **never compressed in the code cache** (W^X pages, [`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md)); only the `.vmar` image bytes at rest follow the VBF rules |

# 5. Dictionaries

A dictionary contains **public text only** and is part of a format version (VLZ dictionaries) or of a tenant namespace (tenant dictionaries of [17](17-compression-codec-catalog-and-frame-formats.md) Section 8). Rules: a released dictionary is never changed; decoders keep every old dictionary forever; a frame names the dictionary and records its `xxh_sixty_four`; training a dictionary on `$secret` data or on data of another tenant is forbidden (`ERR_VMEM_POLICY_VIOLATION`); a tenant dictionary is built from the tenant's own non-secret segments by a deterministic procedure (counts descending, then bytes ascending, fixed size cap `65536` bytes) so that the same inputs give the same dictionary.

# 6. Sealed-Store Interplay

Order of operations (unchanged by this engine, restated as the contract the engine enforces):

```text
canonical bytes -> engine compress (frame) -> AEAD seal (seal layer or swap encryption) -> stored bytes
stored bytes -> AEAD verify and decrypt -> frame checks (crc32c, limits) -> engine decompress -> canonical bytes
```

| Rule | Statement |
| :-: | :--- |
| 1 | **Compress before encrypt, never after.** The engine refuses to compress a segment it recognizes as ciphertext: the entropy gate (order-zero entropy above `7.85` bits per byte) selects `raw`; a sealed container is opaque to the engine. |
| 2 | **Identity hashes cover the raw canonical bytes** (VBF `core_hash` and `full_hash` rules); the engine's `crc32c` is an integrity code of the frame, never an identity. |
| 3 | **The seal layer does not recompress a module**; the engine does not look inside sealed containers and sealing does not call the engine except through the producer's own compression step. |
| 4 | **Swapped frames at rest** (`cl_swapped` on a host with swap encryption enabled): compress, then AEAD per frame; key per tenant namespace; nonce unique per `(segment id, epoch)`; additional authenticated data is the frame header (`24` bytes) plus the directory slot; verification precedes any decode and any use of `raw_len`; failure is `ERR_CMP_TAMPER`. |
| 5 | **Checkpoints** (memory-safety Section 10.3) compress then encrypt with their own AEAD chunk header; they use the codecs and transforms of this engine and keep their chunk format. |
| 6 | **Decompression bombs inside sealed data**: limits are checked on the decrypted frame header before output starts; a sealed section never raises the limits. |
| 7 | **Rematerialization**: re-encoding for another platform ([`../vre`](../vre)) recomputes frames from the canonical bytes with the same encoder, so frame bytes are reproducible and sealed builds stay verifiable. |

# 7. Side Channels

| Channel | Mitigation |
| :--- | :--- |
| ratio oracle (an attacker who can inject text next to a secret and observe the compressed length) | secrets are never compressed; a segment belongs to **one tenant**; segments of different trust levels are never merged; shared dictionaries are public-only |
| length leak of swapped frames | frames at `cl_swapped` are padded to `4096` bytes; policy `hide_length` pads to power-of-two size classes |
| timing of decode | decode time depends on `raw_len` and the codec, not on data values, for the packers and `rans`; LZ-class codecs are data dependent and are used only for non-secret data |
| deduplication across tenants | compressed frames are never deduplicated across tenants (`Origin +- Delta` applies to raw pages of one tenant namespace only) |

---

# 8. Cross-Links

[`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) · [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md) · [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md) · [`../dcvbf/7-recovery-encryption-and-key-wrapping.md`](../dcvbf/7-recovery-encryption-and-key-wrapping.md)
