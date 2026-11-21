# VVM COMPRESSION ENGINE: LLM WEIGHTS, KV CACHE, ACTIVATIONS AND THE NEURAL CODEC

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). Frames and the shared codecs: [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md). Related owner documents: [`autograd-engine.md`](../../adv-math-calc/calculus/grad/autograd-engine.md), [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 15, [`../../conventions/caching-and-model-state-cache-conventions.md`](../../conventions/caching-and-model-state-cache-conventions.md).
- **NOTE (two different things)**: the owner's source material covers (a) a **neural codec**, a language model used as the probability model of an arithmetic coder to compress files, and (b) running models from compact weight files. Weight, KV and activation compression for `$vmem` (Sections 2 to 9) is the engine's own design for (b), built on the quantization conventions of memory-safety Section 15; the neural codec (Sections 10 to 14) is (a). The sources describe a Qwen3-0.6B-Base (BF16) example; here the model is **a parameter**.
- **NOTE (status)**: every ratio and speed in this document is an ESTIMATE unless it says COMPUTED (exact arithmetic on stated shapes); nothing here was measured on a model.

## Table of Contents

1. [Scope, Lossy Policy and Declarations](#1-scope-lossy-policy-and-declarations)
2. [Quantization Tiers](#2-quantization-tiers)
3. [`quant_block` Exact Format](#3-quant_block-exact-format)
4. [`quant_codebook` and `micro_float_pack`](#4-quant_codebook-and-micro_float_pack)
5. [Outlier Handling (`quant_outlier`)](#5-outlier-handling-quant_outlier)
6. [Entropy Coding of Quantized Data](#6-entropy-coding-of-quantized-data)
7. [Weight Image and Layer Streaming](#7-weight-image-and-layer-streaming)
8. [KV Cache and Recurrent State](#8-kv-cache-and-recurrent-state)
9. [Activations and Error Bounds](#9-activations-and-error-bounds)
10. [Neural Codec: Contract](#10-neural-codec-contract)
11. [Neural Codec: Arithmetic Coder](#11-neural-codec-arithmetic-coder)
12. [Neural Codec: Frame and Blocks](#12-neural-codec-frame-and-blocks)
13. [Neural Codec: Routing and Filters](#13-neural-codec-routing-and-filters)
14. [Neural Codec: Determinism Gate and Cost](#14-neural-codec-determinism-gate-and-cost)

---

# 1. Scope, Lossy Policy and Declarations

| Rule | Statement |
| :-: | :--- |
| 1 | **Lossless by default.** The `$param` family keeps fixed declared element widths; lossless packers (`sparse_bitmask`, `codebook`, `chain(byte_shuffle, rans)`) apply without a declaration. |
| 2 | **Lossy tiers need a declaration** on the allocation (a quantization tier, group size, outlier mode and an error bound). The frame carries the `lossy` flag, the tier and the bound. **PENDING owner confirmation: the spelling of the declaration** (memory-safety Section 15.1 names `$qscale_slab` sidecars and the formats `INT4`, `NF4`, `FP8`, but no declaration keyword). |
| 3 | Secrets are never compressed or quantized. |
| 4 | Frozen quantized base slabs are read-only (`PKEY_FROZEN_QBASE`, `E8315` on a write), adapters stay full precision ([`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 15.1). |
| 5 | A lossy frame is decoded only through its own decoder; "compressing again" a decoded lossy tensor is a new lossy step with a new bound. |

# 2. Quantization Tiers

Symmetric block quantization; `qmax = 2^(bits-1) - 1` (`1` for ternary). Bits per weight `bpw = bits + 16 / g` for a symmetric group of `g` with an `f16` scale (`+ 16 / g` more with a zero point). Maximum error is `scale / 2` per element (Section 9). Default groups follow the ESTIMATE of accuracy-per-bit practice: `32` for eight bits, `64` for six to four, `128` for three and ternary.

| Tier name (`quant_tier`) | Id | Bits | `qmax` | Default `g` | `bpw` | Max error as a fraction of the group `absmax` (COMPUTED `1 / (2 * qmax)`) |
| :--- | :-: | :-: | --: | --: | --: | --: |
| `quant_eight` | 1 | 8 | 127 | 32 | 8.5 | 0.39 % |
| `quant_six` | 2 | 6 | 31 | 64 | 6.25 | 1.61 % |
| `quant_five` | 3 | 5 | 15 | 64 | 5.25 | 3.33 % |
| `quant_four` | 4 | 4 | 7 | 64 | 4.25 | 7.14 % |
| `quant_three` | 5 | 3 | 3 | 128 | 3.125 | 16.7 % |
| `quant_ternary` | 6 | 2 | 1 | 128 | 2.125 | 50 % |

Companion formats: `fp8` and `fp4` micro floats ([4](#4-quant_codebook-and-micro_float_pack)), non-uniform codebooks such as NF4 (`quant_codebook`), asymmetric groups (flag `asymmetric`). Group sizes are powers of two, `4 .. 256`; sizes below `16` exist **only for conformance vectors**.

# 3. `quant_block` Exact Format

Layout of the payload for a tensor of `rows` by `cols` elements (a vector is one row), row-major. Groups run along a row; a row is virtually padded with zeros to `cols_pad = ceil(cols / g) * g`, padding is stored (code of zero) and dropped at decode, so every group has `g` elements and every group record has the same size.

| Params offset | Size | Field |
| --: | --: | :--- |
| 0 | 1 | `tier` (`1 .. 6`) |
| 1 | 1 | `group_log` (`g = 1 << group_log`, `2 .. 8`) |
| 2 | 1 | `flags`: bit0 `asymmetric`, bit1 `planar` (Section 6) |
| 3 | 1 | reserved, zero |
| 4 | 4 | `rows` |
| 8 | 4 | `cols` |

**Encode, symmetric** (deterministic, every step IEEE single precision with round to nearest even): `absmax = max(|x|)` of the group; `s32 = absmax / qmax` (`f32` division); `sh = f16(s32)` (round to nearest even), `sd = f32(sh)`; if `sd == 0` all codes are the zero code; else `q = clamp(rne(x / sd), -qmax, qmax)`, stored code `u = q + 2^(bits-1)` (offset binary: `1 .. 2^bits - 1`, `0` unused). **Decode**: `x' = f32(q) * sd` in `f32`. Group record (not planar): `sh` (`u16` little endian) then `g` codes packed tight LSB first, padded to a byte; record size `2 + ceil(g * bits / 8)` bytes, so group `k` starts at `24 + params_len + k * record_size`.

**Asymmetric**: `lo`, `hi` the group minimum and maximum, `levels = 2^bits - 1`; `s32 = (hi - lo) / levels`, `sh = f16(s32)`, `sd = f32(sh)`, `zh = f16(lo)`, `zd = f32(zh)`; `q = clamp(rne((x - zd) / sd), 0, levels)` stored directly; decode `x' = zd + f32(q) * sd`. Record: `sh`, `zh`, codes. `sd == 0` gives all codes zero.

**Scan without widening**: `count_eq` against a value is not supported (quantization is not exact); supported in place: block `dot(q_vec)` computing `sd * sum(code_offset_corrected * q_vec)` per group, `absmax` and `argmax` per group from the scales, group-level zero skipping (a group with `sd == 0`).

Worked vector (conformance profile, `g = 4`, `quant_four`): [22](22-compression-determinism-errors-performance-and-tests.md) Section 6.

# 4. `quant_codebook` and `micro_float_pack`

**`quant_codebook`** (non-uniform levels, for example NF4): params `bits` (`u8`, `2 .. 8`), `group_log` (`u8`), `flags` (`u8`), reserved, `rows`, `cols` (`u32` each), then `2^bits` table entries (`f16`, ascending, the largest magnitude `tmax`). Per group: `s32 = absmax / tmax`, `sh = f16(s32)`, `sd = f32(sh)`; code = index of the table entry nearest to `x / sd`, ties to the lower index; decode `x' = f32(table[code]) * sd`. Record: `sh` plus tight packed codes. The table is data in the frame; **the engine ships no default table** (a value like NF4 is supplied by the model producer and recorded; PENDING: whether the engine registry should ship named tables).

**`micro_float_pack`**: params `format` (`u8`: `1` `float4-2e1m`, `2` `float8-3e4m`, `3` `float8-4e3m`; the dtypes of [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md)). Payload: the element bit patterns packed tight (`4` or `8` bits). Lossless for data that is already in the format; converting from a wider float uses round to nearest even and **saturates** (`$saturate: true`), flagged lossy by the declaration. A `$tier0_cache` lookup table of at most `256` decoded values accelerates dequantization and dot products.

# 5. Outlier Handling (`quant_outlier`)

Large-magnitude values dominate `absmax` and spoil the resolution of the other values of a group. Two deterministic modes (params: `mode` `u8`, `k` `u8`, `ncols` `u32`, reserved):

| Mode | Rule | Layout |
| :-: | :--- | :--- |
| `1` per group top-k | the `k` (`1 .. 4`) elements of largest `|x|` per group (ties: lowest index) are removed: their codes are the zero code, the scale is computed over the **remaining** elements; a group shorter than `k` removes all | payload: an inner `quant_block` payload (group records), then per group `k` entries (`index u8`, `value f16`) ascending by index |
| `2` outlier columns | columns whose absolute maximum exceeds `outlier_threshold` (a `f32` in params, default `6.0` for weights-activation matrices in the ESTIMATE of mixed-precision practice) are removed from the quantized matrix (zero code) and stored dense | payload: inner `quant_block` payload, `ncols` column indices (`u32` ascending), `rows * ncols` values `f16` column-major |

Decode dequantizes the inner payload, then overwrites the outlier positions. Error: an outlier element is stored with `f16` rounding (relative `2^-11`); the remaining elements have error at most `sd / 2` with the **reduced** `absmax`. Default `k`: `0` for `quant_eight`, `1` for `quant_four` and below (design default, tunable by the declaration). `quant_outlier` frames are scannable in the same way as `quant_block` plus the sidecar.

# 6. Entropy Coding of Quantized Data

Quantized codes are far from uniform (weights are close to a bell shape), so an entropy coder helps on **cold** levels. Rules:

- Flag `planar` of `quant_block` stores **all** group scales first (`2 * groups` bytes, or `4 *` asymmetric) and then **all codes one per byte** (unpacked), so that `rans` sees byte symbols. The frame is then `chain(quant_block planar, rans)` (the shape `packer, entropy` of [17](17-compression-codec-catalog-and-frame-formats.md) Section 7.1).
- Entropy coding needs independence for decode on demand: the **tile is the segment** (`weight_segment_bytes`, default `262144` raw bytes, a whole number of groups and rows); every tile has its own table.
- ESTIMATE: the packed `quant_four` stream of a bell-shaped weight tensor has order-zero entropy near `3.6 .. 3.9` bits per code, so `rans` saves `3 .. 10 percent` over tight packing; at `quant_eight` the saving is larger. Not measured.
- A tile in `cl_scan` (used directly by GEMV) is **never** entropy coded; entropy coding belongs to `cl_packed` and `cl_swapped`.

# 7. Weight Image and Layer Streaming

A **weight image** (`store_kind 7`) is a store image ([18](18-compression-stores-and-selection-policy.md) Section 1) with a tensor table. Properties taken from the owner's flat-binary approach: no parsing at start-up, fixed offsets, `64`-byte alignment of every tile, one mapping of the whole file, layer-by-layer advice.

| Part | Content |
| :--- | :--- |
| header | store image header plus `model_id` (`32` bytes, a cryptographic digest supplied by the producer, the algorithm named in `hash_alg` `u8`), `quant_tier` default, `layer_count`, `flags` (`tied_embedding`) |
| tensor table | per tensor: name (`ULEB` length plus UTF-8), `dtype_tag`, `rank`, `dims` (`u32` each), `layout_kind` (`0` row major, `1` fused q, k, v along rows, `2` gate and up interleaved by row pairs, `3` row panels of `panel_rows`), `panel_rows`, `tier`, `group_log`, `segment_first`, `segment_count`, `raw_bytes` (`u64`), `role_mask` (a tied embedding has roles `embed` and `head`: one tensor, two roles) |
| directory and frames | as the store image; frames of one layer are contiguous |

Layout transforms (`layout_kind`) are done offline by the producer so that inner loops need no transposition; the engine stores and returns the bytes in that order and does not interpret them.

**Worked example** (COMPUTED from the shapes of the sources: Qwen3-0.6B-Base, `28` layers, hidden `1024`, intermediate `3072`, `16` heads, `8` KV heads, head dimension `128`, vocabulary `151936`, tied embeddings): `596,057,088` parameters; BF16 `1,192,114,176` bytes (`1,192,114,240` with the `64`-byte header of the source's layout; every tensor size is a multiple of `256`, so tiles are `64`-aligned without padding); one layer has `15,731,200` parameters (`31,462,400` bytes BF16).

| Form | Bytes (parameters only, norms and tables excluded) | `bpw` |
| :--- | --: | --: |
| BF16 | 1,192,114,176 | 16 |
| `quant_eight`, `g = 32` | 633,310,656 | 8.5 |
| `quant_four`, `g = 32` | 335,282,112 | 4.5 |
| `quant_four`, `g = 64` | 316,655,328 | 4.25 |

**Decode on demand**: a GEMV or GEMM reads a tile, dequantizes group by group into `$tier0_cache` and never materializes a full tensor in `$tier1_vram`; tile dequantization commits per `$tc` time coordinate as in memory-safety Section 15.2.

**Layer streaming** (weights larger than the resident tiers): layers are `cl_swapped` frames mounted demand-paged from `$tier5_storage`; while layer `i` computes, layer `i + 1` and `i + 2` are recalled (`page_migrate` Recall, `$spec_predict` window `K = 2`, [`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 4.5) into a double-buffered staging region of `2 * layer_bytes`; embeddings and final norm stay `cl_raw` or `cl_scan` and are pinned. ESTIMATE: a `quant_four` layer of the example is about `8.4 MB`; at `3 GB/s` of one NVMe drive that is `2.8 ms`, which is below one layer of compute for batched prefill but above one layer of single-token decode on a fast device, so single-token decode needs the next layer fetched `K` layers ahead and the weights partly resident.

# 8. KV Cache and Recurrent State

| Item | Rule |
| :--- | :--- |
| size | COMPUTED for the example: `2 * layers * kv_heads * head_dim * 2` bytes `= 114,688` bytes per token in BF16; `32768` tokens `= 3,758,096,384` bytes (`3.5 GiB`); `quant_four` `g = 32` (`4.5` bpw): `0.98 GiB`; `quant_eight` `g = 32`: `1.86 GiB` |
| segment | per layer, per KV head, `kv_segment_tokens` (default `256`) tokens; the unit of compression, residency and eviction |
| keys | quantized **per channel across a token group** (`kv_group_tokens`, default `32`: one scale per channel per token group): a few channels carry outliers consistently across tokens, so channel-wise scales isolate them |
| values | quantized **per token along the head dimension** (`g = head_dim` or a divisor) |
| residual window | the newest `kv_residual_tokens` (default `128`) tokens stay full precision in `cl_raw`; when a token group is complete it is quantized as one block |
| sink tokens | the first `kv_sink_tokens` (default `4`) positions stay full precision |
| default tiers | keys `quant_four`, values `quant_four`; first and last layers `quant_eight`; lossy flag set; design defaults (ESTIMATE of accuracy, to be tuned by the test plan of [22](22-compression-determinism-errors-performance-and-tests.md)) |
| attention | scores `q . k` accumulate on the quantized keys with the scale applied per channel group; values are dequantized into `$tier0_cache` per block; no full-precision copy of the cache exists |
| positions | the codec stores the tensor it is given; whether keys are stored before or after rotary encoding, and how a window slice or eviction preserves positions, follows the cache conventions (never middle-slice a rotary-encoded sequence without re-basing) |
| sharing | prefix segments shared by clones are `cl_scan` read-only frames referenced by `Origin`; private suffixes are written as new segments |
| recurrent state | layers with a **fixed-size recurrent state** (the delta-rule linear-attention layers of the owner's hybrid backbone sketch, informative) hold no growing KV; their live state is **never lossy-compressed** (it is rewritten every token and error would accumulate); it may be stored at `quant_eight` or lossless only inside checkpoints (`cl_swapped`) |

# 9. Activations and Error Bounds

**Activations** saved for backward at checkpoint boundaries: lossless `chain(byte_shuffle, rans)` or `chain(byte_shuffle, zstd)` by default (ESTIMATE `1.2 .. 1.5x` on BF16); lossy `quant_eight` per token (`g = hidden` or a divisor, the scale computed dynamically per token) with outlier columns (mode `2`) on declaration; the straight-through estimator of the weights engine treats the quantization as identity in the backward pass.

**Error bounds** (COMPUTED): with `sd = f32(f16(absmax / qmax))` and `qmax <= 127`, every element of a symmetric group satisfies `|x - x'| <= sd / 2`. Proof sketch: for an unclamped element rounding gives at most `sd / 2`; an element is clamped only if `|x| / sd > qmax`, which needs `sd < absmax / qmax`, and then the clamp error is `|x| - qmax * sd <= qmax * (absmax / qmax - sd) <= absmax * 2^-11 <= (qmax * 2^-11) * (absmax / qmax) < 0.063 * s32 < sd / 2` for `qmax <= 127`. Asymmetric groups: `|x - x'| <= sd / 2 + 2^-10 * max(|lo|, |hi|)` (derived; to be confirmed by the property tests). Outlier elements: relative `2^-11`. Whole-tensor bound: the maximum over groups; stored in the weight image tensor table as an `f32` `err_bound`.

**Verification**: `verify_error` (default `true` for lossy frames) recomputes the dequantized values at encode time, compares each element with the bound and returns `ERR_CMP_ERROR_BOUND_EXCEEDED` instead of a frame. The decode side never checks a bound (it cannot know the original); it checks structure and checksum.

# 10. Neural Codec: Contract

`neural_ac` (`38`) is the codec of the owner's idea of compressing distribution artifacts (compiler, toolchain, standard library, sources) with a language model: **arithmetic coding with the model's next-token distribution** (the encoder and the decoder run the same model on the same context).

| Item | Statement |
| :--- | :--- |
| use | **offline and archive levels only** (`cl_swapped`, distribution packages); never on a live `$vmem` level (a forward pass per token is far too slow for demand paging) |
| model | a parameter: `model_id` (`32` bytes) of a weight image (Section 7) plus `tokenizer_id`; the decoder compares the identity of the image it holds and fails with `ERR_CMP_MODEL_MISMATCH`; a base (not instruction tuned) model is preferred because its distribution matches raw file entropy |
| tokenizer | byte-level BPE, a **bijection** between bytes and token ids: encoding then decoding must reproduce the bytes exactly for every input including arbitrary binary; the encoder verifies `decode(encode(x)) == x` per block before coding and falls back to feeding single byte tokens (ids of the byte table) when a block fails |
| predictor | `predict(context) -> logits` over the vocabulary, **bit exact** between compressor and decompressor (Section 14) |
| blocks | independent blocks (Section 12): context resets at the block start; enables parallel decode and bounded memory (a small KV cache) |
| deployment size | the model is a one-time cost (about `1.1 GiB` BF16 in the example; the owner's sources also consider a `~600 MB` FP8 form and a Q8 form `~640 MB`); the decompressor runtime must stay small, so the predictor runs on the VVM's own tensor kernels and the weight image is mounted, not loaded |

# 11. Neural Codec: Arithmetic Coder

The coder of the sources, normative here: 32-bit range, carry-free with pending bits (Rissanen and Pasco renormalization).

Constants: `MAX = 0xFFFFFFFF`, `HALF = 0x80000000`, `QUARTER = 0x40000000`, `THREE_QUARTERS = 0xC0000000`. **Total** `T = 2^24`. For a vocabulary of `V` tokens a distribution is an integer table `freq[i] >= 1` with `sum = T` (a floor of one for every token; `V <= 2^24` required). The sources' total of `16384` cannot give a floor of one to a vocabulary of `151,936`, hence `T = 2^24`.

**CDF construction** (integer only): from the snapped logits compute weights `w[i]` in fixed point (Section 14), `W = sum w`; `freq[i] = 1 + floor(w[i] * (T - V) / W)` using `u64` arithmetic; the remainder `T - sum freq` is added to the token with the largest `w` (ties: lowest id). `cdf[0] = 0`, `cdf[i+1] = cdf[i] + freq[i]`.

**Encode token `i`**: `width = high - low + 1`; `high = low + (width * cdf[i+1]) / T - 1`; `low = low + (width * cdf[i]) / T` (`u64` products); then loop: if `high < HALF` emit `0` then `pending` ones; else if `low >= HALF` emit `1` then `pending` zeros, `low -= HALF`, `high -= HALF`; else if `low >= QUARTER` and `high < THREE_QUARTERS` then `pending += 1`, `low -= QUARTER`, `high -= QUARTER`; else stop; after each of the first three cases `low = (low << 1) & MAX`, `high = ((high << 1) | 1) & MAX`. **Flush**: `pending += 1`; emit `0` if `low < QUARTER` else `1`, followed by `pending` complementary bits. Bits are packed MSB first into bytes; the final byte is padded with zero bits.

**Decode**: read `32` bits (zeros past the end) into `value`; per token compute the same `cdf`, `scaled = ((value - low + 1) * T - 1) / width`, find the token `i` with `cdf[i] <= scaled < cdf[i+1]`, then update `low` and `high` as in the encoder and mirror the renormalization on `value` (shift in the next bit). The message length is **explicit** (`token_count` of the block), no end-of-message token.

# 12. Neural Codec: Frame and Blocks

Params of the `neural_ac` frame: `model_id` (`32` bytes), `tokenizer_id` (`u32`), `block_len` (`u32` raw bytes per block, default `16384`, range `8192 .. 32768` as in the sources), `total_bits` (`u8`, `24`), `snap_bits` (`u8`, `6`), `filter_id` (`u8`, Section 13), reserved zero byte. Payload: for each block in order: `token_count` (`u32`), `coded_len` (`u32`), `coded_len` bytes of coder output. Block `j` covers raw bytes `[j * block_len, min(raw_len, (j + 1) * block_len))` **after** the filter. Decode of a block starts from an empty context (a beginning-of-sequence token if the model defines one) and is independent of every other block; the decoder checks `sum(decoded bytes) == raw_len` and each block length. The frame `ratio` cap is `1024`.

# 13. Neural Codec: Routing and Filters

The classifier decides **before** any model run (sources: route by entropy and type; already compressed data must bypass the model):

| Input class | Route | Filter id | Expected (ESTIMATE, owner source claim, unverified) |
| :--- | :--- | :-: | :--- |
| entropy above `7.85` bits per byte, or already compressed (`png`, `jpg`, `mp3`, `mp4`, `zst`, `gz`) | `raw` frame (bypass; the source's `FLAG_RAW_STORE`) | `0` | `0` percent expansion beyond the frame |
| source code, `json`, markdown, IR | direct byte-level model | `0` | much better than `zstd` at high levels (`2` to `4x` smaller claimed) |
| executables and libraries | branch and call address filter (`x86_64`, `ARM64`: relative targets to absolute) then the model | `1` x86, `2` arm | `10` to `25 percent` better than without |
| `epub`, `docx`, `jar`, `apk` | inflate the archive entries, model the text and code entries | `0` (per entry) | much better on the text and code |
| `pdf` | inflate `FlateDecode` streams, model the text-heavy ones | `0` | |
| uncompressed `wav`, `bmp` | optional multi-byte channel delta or row delta | `3` | comparable to lossless audio and image codecs |

A set of files is first packed into a **deterministic uncompressed archive** (no compression inside, fixed entry order and metadata) so that the model sees cross-file context. All filters are reversible and are applied before blocking; the filter id is recorded in the frame.

# 14. Neural Codec: Determinism Gate and Cost

The arithmetic decoder desynchronizes on a single differing probability, so the predictor obeys:

1. **Snapping**: logits are rounded to multiples of `2^-snap_bits` (`snap_bits = 6`) before the exponential, so rounding differences below half a step cannot move a boundary; the exponential and the normalization run in integer fixed point from a table (no hardware `exp`).
2. **Fixed reduction order**: every dot product and normalization reduces in an order that depends only on the shapes (a fixed tree over `16`-lane groups), never on thread count, batch size or device; no atomic reductions; no kernel selection by batch size; compression (prefill of whole blocks) and decompression (token by token) use the **same** per-token computation.
3. **Accumulation** in `f32` with no fused multiply-add unless the platform's fused operation is proven to give the same bits (the default is separate multiply and add); BF16 weights, `f32` accumulators.
4. **Cross-hardware gate** (a conformance requirement): a corpus compressed on device A decompresses bit-identically on device B for every pair of supported devices; any mismatch fails the build of that kernel.
5. A frame produced under a different `model_id`, `tokenizer_id`, `snap_bits` or `total_bits` is rejected before decoding.

Cost (ESTIMATE, formula first): one forward pass is about `2 * parameters` operations per token (`1.19 GFLOP` for the example); a block of `16384` bytes is about `4096` to `6000` tokens for code and text; decode speed per block stream is one forward pass per token, so throughput comes from decoding many blocks at once (the sources suggest `64` to `128` blocks batched). The codec pays off for artifacts that are distributed once and unpacked rarely; it is **not** a candidate for `$vmem` levels.

Informative: the owner's sources sketch a unified multimodal vocabulary (control, bytes, text, image and audio codes in one id space of `2^19`) and a hybrid linear-attention backbone as a future predictor; neither is required by this specification, both fit as a different `model_id` and `tokenizer_id`. Lossy image and audio tokenizers would need a residual stream to be lossless; the engine's rule is that `neural_ac` is lossless or not used.

---

# 15. Cross-Links

[`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md) · [`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) · [`22-compression-determinism-errors-performance-and-tests.md`](22-compression-determinism-errors-performance-and-tests.md) · [`../../std/ml-dl`](../../std/ml-dl)

## 16. Add-only notes from the third build round (2026-11-21)

- Section 12: the reserved zero byte after `filter_id` carries `filter_arg` (the distance `1 .. 255` of filter `3`, zero for the other filters). Section 13: filter `1` converts the 25 bit relative operand of `E8` and `E9` to an absolute target (encode from the highest offset down, decode from offset zero up), filter `2` converts the 26 bit offset of `BL` words, filter `3` is a byte delta. The entropy gate is measured on the stream the model sees (after the filter).
- Sections 10 and 14: the external predictor is a plug-in with a weight blob identified by its SHA-256 digest (the frame `model_id`), integer arithmetic only, registered per context; see `vetra/platform/vvm/compression/base/neural/transformer.vtra` for the blob layout. The engine ships no trained model.
- Section 8: residual window, sink tokens and the first and last layer tier rule are built as the cache owner policy image in `compression/kvcache/window.vtra`.

## 17. Add-only notes: the large model class (2026-11-21, owner decision)

Full design in [`40-neural-large-model-class.md`](40-neural-large-model-class.md) (DESIGN ONLY; nothing built). Summary rows against the sections above:

| This document | Addition |
| :--- | :--- |
| Section 7 (weight image) | the large class mounts a **VMCW image** (flat binary, `512` byte header, descriptor, layer table, tensor table of `96` byte records, math tables, vocabulary, `4096` aligned data extents, optional shards, no extent across a shard boundary), doc 40 Section 4; weights larger than RAM are streamed through the `$vmem` tiers with a pinned set, a layer ring and an expert cache, doc 40 Section 6 |
| Section 8 (KV cache and state) | the large class keeps KV entries as defined integers (`i16` mantissas plus a shift, or `i8` groups) and delta rule states as `i64`; the floating point `quant_block` encoders are not on its numeric path; the kvcache policy struct (sink, residual, group) is reused for spills and primers, doc 40 Section 10 |
| Section 10 (contract) | a second class `class_large` (codec id `39` `neural_ac_large`, up to `10,000,000,000` parameters, BF16 default); the small class (codec `38`, dimension at most `32`) stays the default; the tokenizer is a byte level vocabulary with a mandatory single byte token per byte value, the decoder never tokenizes, segmentation is encoder policy, so any byte stream is codable (doc 40 Section 7); the rule "bijection" is replaced for this class by "concatenation of token bytes equals the block, verified by `crc32c`" |
| Section 11 (coder) | the coder is unchanged except `T = 2^total_bits` with `total_bits` in `24 .. 30` (default `28` for the large class: the floor of one costs `V / T`) |
| Section 12 (frame) | codec `39` params are `64` bytes and the payload has a block directory with variable blocks, per block `crc32c` and check records, doc 40 Section 12 |
| Section 14 (determinism) | the large class replaces rules 1 to 3 (snapping, fixed reduction order, `f32` accumulation) by **exact integer numerics**: BF16 bit patterns decode to exact integers, every dot product is an exact integer sum (associative, so order, threads, batch size and device cannot matter), non linear functions are integer functions over table data bound by `model_id`; rule 4 (cross hardware gate) and rule 5 (reject foreign identity) stay; proof sketch and conformance plan in doc 40 Section 14 |
| Section 16, third round notes | `model_id` of the large class is a Merkle identity (`SHA-256` tree over `1 MiB` chunks, lazy per chunk verification), doc 40 Section 5 |
| Cost note (Section 14) | honest numbers for a `10 B` class: CPU `~8` bytes per second, GPU tens of KB per second with an exact integer matrix path (all ESTIMATE), doc 40 Section 13 |
