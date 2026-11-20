# VVM COMPRESSION ENGINE: DETERMINISM, ERROR BAND, PERFORMANCE TARGETS, TESTS AND CONFORMANCE VECTORS

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md).
- **NOTE (vectors)**: bytes in Section 6 are COMPUTED by a throwaway scratch tool outside the repository (the platform rule against host scripting applies to repository tooling: [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) invariant 10) and checked by hand arithmetic where marked; the prototype figures are MEASURED on the C prototype of the owner's sources. The Vetra conformance suite must reproduce every vector with `.vtra` code; until it does, treat the vectors as expected values, not as passing tests.
- **NOTE (registry)**: the band of Section 3 is **PENDING owner confirmation**: the registry row for it is not yet added to [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md).

## Table of Contents

1. [Determinism and Reproducibility Rules](#1-determinism-and-reproducibility-rules)
2. [Versions and Compatibility](#2-versions-and-compatibility)
3. [Error Band `VmemCompressError`](#3-error-band-vmemcompresserror)
4. [Test Strategy](#4-test-strategy)
5. [Performance Targets (ESTIMATE)](#5-performance-targets-estimate)
6. [Conformance Vectors](#6-conformance-vectors)

---

# 1. Determinism and Reproducibility Rules

| # | Rule |
| :-: | :--- |
| 1 | **Pure encoders**: `frame = encode(input bytes, dtype, policy, engine rule version)`; no dependence on time, thread count, addresses, hash-map iteration order, host word size or endianness. |
| 2 | **Explicit orders**: every alphabet, dictionary, table and tie is ordered by a stated key (count descending, then value ascending; codec id ascending). No unordered container is iterated. |
| 3 | **Integers in selection**: statistics and size estimates use integer arithmetic. The entropy estimate `entropy_cost(counts) = sum(count * L[(count * 4096) / total])` uses a table `L[k] = round(65536 * log2(4096 / k))`, `k = 1 .. 4096`, built once by the integer iterated-squaring binary logarithm with `16` fraction bits, round half up; there is no floating point in selection. |
| 4 | **Floating point only in model data codecs**, only IEEE single precision with round to nearest even, `f16` conversion round to nearest even, **no fused multiply-add contraction**, no fast-math, no reassociation; reductions in a fixed tree ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 14). |
| 5 | **Parallelism does not change bytes**: segments are encoded independently and concatenated in order; intra-segment parallelism is allowed only where the result equals the sequential result. |
| 6 | **SIMD equals scalar**: every vector path returns exactly the bytes and results of the scalar path (test gate, Section 4). |
| 7 | **Decoders** depend only on the frame and the named dictionary or model; a decoder is deterministic for valid and invalid input (same status). |
| 8 | **Lossless**: `decode(encode(x)) == x` always. **Lossy**: `decode` of a frame is deterministic and within the recorded bound; `encode(decode(f))` need not equal `f`. |
| 9 | **Reproducible builds**: a producer that needs byte-identical frames (VBF, DCVBF, sealed builds) uses the normative encoders (VLZ reference encoder; frames of this document with `encoder_rule_version 1`) and records the version; **PENDING**: the place where the manifest of a build records `encoder_rule_version` (VBF header or seal manifest). |
| 10 | **Neural codec**: determinism across hardware is a gate ([19](19-compression-llm-weights-kv-and-neural-codec.md) Section 14). |

# 2. Versions and Compatibility

Frame `version` is `1`; a decoder refuses other values. A change to a **decoder-visible** format is a new `codec_id` or a new frame version; a change to an **encoder rule** (a tie rule, a threshold, the acceptance rule) that changes frame bytes without changing decodability bumps `encoder_rule_version` and keeps old frames decodable forever. Codec ids are never reused. The legacy image of the built `vmem_succinct_store` (seven words, magic `0x56534D53`) is read by an importer and never written.

# 3. Error Band `VmemCompressError`

No unused slot exists in the engine slot `E8340..E8379` of `VmemEngineError` (`E8340..E8355` used, but that slot belongs to the memory-safety document), so the proposal uses the **free** block `E8380..E8399` of the `$vmem` band `E8300..E8399` (registry: "`E8380`-`E8399` are free"). **PENDING owner confirmation**: registry row, doc owner of the enum, and the umbrella addition `Compress(VmemCompressError)` in `VmemFailure`.

```vetra
@error_band("E8380..E8399")
$enum: VmemCompressError : uint16 {
    ERR_CMP_UNKNOWN_CODEC = 8380,        # codec id not in the catalog and no provider
    ERR_CMP_BAD_FRAME,                   # 8381  magic, version, reserved bits, lengths, tables or padding invalid
    ERR_CMP_CHECKSUM_MISMATCH,           # 8382  crc32c of the frame differs
    ERR_CMP_OUTPUT_LIMIT,                # 8383  raw_len above the cap, ratio above the codec cap, or expansion limit hit
    ERR_CMP_DST_TOO_SMALL,               # 8384  destination or slab smaller than required
    ERR_CMP_BAD_PARAMS,                  # 8385  parameter block invalid for the codec, or a bad argument
    ERR_CMP_DICT_MISMATCH,               # 8386  dictionary id or hash differs from the one recorded
    ERR_CMP_VIEW_STALE,                  # 8387  epoch or alphabet epoch changed under a view or translated query
    ERR_CMP_TAMPER,                      # 8388  AEAD tag or directory authentication failed
    ERR_CMP_ERROR_BOUND_EXCEEDED,        # 8389  lossy encode would exceed the declared bound
    ERR_CMP_MODEL_MISMATCH,              # 8390  weight image or tokenizer differs from the frame's model
    ERR_CMP_NONDETERMINISTIC,            # 8391  verify round trip failed (codec bug), segment left raw
    ERR_CMP_QUOTA_EXCEEDED,              # 8392  live decoded scratch quota of the tenant exceeded
    ERR_CMP_UNSUPPORTED_DTYPE,           # 8393  dtype or container has no candidate (selection)
    ERR_CMP_TIER_STATE,                  # 8394  illegal level transition (pinned, transitioning, secret)
    ERR_CMP_ASYNC_CANCELLED,             # 8395  async job cancelled, no visible change
    ERR_CMP_OUT_OF_RANGE,                # 8396  index or window outside the store
    ERR_CMP_NOT_FOUND,                   # 8397  lookup found nothing where a result was required
    ERR_CMP_NOT_SCAN_CAPABLE,            # 8398  operation needs a scan-capable level or codec
    ERR_CMP_NOT_IMPLEMENTED              # 8399  registered, not built
}
```

Existing codes that are **not** new: secret allocation submitted: `ERR_VMEM_POLICY_VIOLATION` (`E8345`); pin over quota: `E8346`; pinned relocation: `E8347`; frozen slab write: `E8315`; invalid controller key: `E8344`; stale address reference: `E8301`.

**Mapping of the built engine** (`vmem_succinct_store`, local values `14400..14404`, `14499`; note that `E14400..E14439` is registered to `Conc/Clib`, so the local values collide with a registered band and must be replaced):

| Local value | Name | New value |
| --: | :--- | --: |
| 14400 | `ERR_VMS_BAD_ARGUMENT` | 8385 `ERR_CMP_BAD_PARAMS` |
| 14401 | `ERR_VMS_OUT_OF_RANGE` | 8396 `ERR_CMP_OUT_OF_RANGE` |
| 14402 | `ERR_VMS_NOT_FOUND` | 8397 `ERR_CMP_NOT_FOUND` |
| 14403 | `ERR_VMS_CORRUPT` | 8381 `ERR_CMP_BAD_FRAME` |
| 14404 | `ERR_VMS_NO_SPACE` | 8384 `ERR_CMP_DST_TOO_SMALL` |
| 14499 | `ERR_VMS_NOT_IMPLEMENTED` | 8399 `ERR_CMP_NOT_IMPLEMENTED` |

**Mapping to the library band** (`CompressError`, `E8860..E8869`, [`../../std/core/std-compress-library.md`](../../std/core/std-compress-library.md) Section 8.4): `BAD_FRAME` to `ERR_COMP_CORRUPT_HEADER_OR_MAGIC`, `CHECKSUM_MISMATCH` to `ERR_COMP_CHECKSUM_MISMATCH`, `OUTPUT_LIMIT` to `ERR_COMP_DECOMPRESSION_LIMIT_EXCEEDED`, `DST_TOO_SMALL` to `ERR_COMP_DST_BUFFER_TOO_SMALL`, `DICT_MISMATCH` to `ERR_COMP_DICTIONARY_MISMATCH`; every other engine value passes through unchanged. A numeric status never changes its value across layers.

# 4. Test Strategy

Fast pass first (known-answer vectors of Section 6 and small round trips for every codec), rigorous pass last, in `tests/platform/vvm/compression/`; case names carry no digits or hyphens.

| Group | Cases | Oracle |
| :--- | :--- | :--- |
| known answers | every vector of Section 6, the VLZ vectors of VBF document 11 Section 9.9 | expected bytes |
| round trip | every codec over generated kinds (constant, runs, ramp, random, text, sparse, few symbols, all symbols) and lengths `0 .. 70000`, all tight widths `1 .. 16`, all units | `decode(encode(x)) == x` |
| scan equivalence | `find`, `count`, `get`, `count_eq`, `count_range` on compressed frames against the same query on decoded bytes, patterns of length `1 .. 64`, straddling segment and bit boundaries, overlapping matches | decoded reference |
| selection | exact size formulas against real encoders; tie rules; acceptance rule at the boundary; all-zero and tiny inputs; secrets refused | formula and fixed expectations |
| header fuzz | every field mutated, truncated at every byte, trailing bytes, reserved bits, huge lengths | status, never a fault, never a write outside `dst` |
| bit flip sweep | flip each bit of small frames | checksum mismatch or a defined status |
| bombs | maximal ratio inputs per codec, `repair_grammar` with chained rules, chain depth, quota exhaustion | `ERR_CMP_OUTPUT_LIMIT` or `ERR_CMP_QUOTA_EXCEEDED` before output grows |
| determinism | encode twice, on different thread counts and hosts (little and big endian emulation), scalar versus SIMD, interpreter versus compiled | identical bytes |
| lossy bounds | random and adversarial tensors (single huge outlier, all equal, zeros, denormals, `inf` and `nan` rejected with `ERR_CMP_BAD_PARAMS`) | `|x - x'| <= sd / 2` per element, outlier modes per Section 5 of document 19 |
| levels and views | transition state machine over random operation sequences with a model checker; epoch protocol stress with `64` readers and a mover; pin, unpin, write overlay, merge, alphabet epoch change | no stale read, no lost write, no leak ([`../../engines/memory-safety.md`](../../engines/memory-safety.md) Section 18.7 style) |
| memory safety | freed scratch is zero, cross-tenant slab reuse zero, secret exclusion, frozen slab writes, tamper on sealed frames | inspection and error codes |
| pressure | simulated tier pressure ramps: thresholds, hysteresis, no thrash (transitions per segment per second bounded) | counters |
| neural codec | cross-hardware gate, tokenizer bijection on binary files, raw bypass, block independence | document 19 Section 14 |
| benchmarks | Section 5 operations, three sizes each | recorded, compared with the targets |
| differential with library codecs | `lz_four`, `zstd`, `vlz` frames against the library decoders and against reference tools run outside the repository | equal output |

# 5. Performance Targets (ESTIMATE)

ESTIMATE, single core, data resident in cache or DRAM as stated, **native or fully compiled tier**; the bytecode interpreter (Tier 1) is expected to run these at one to two orders of magnitude lower speed until the compiled tiers exist ([`5-execution-engine-interpreter-and-tiered-jit.md`](5-execution-engine-interpreter-and-tiered-jit.md)). None of these was measured; the only measured figures are the prototype's.

| Operation | Target |
| :--- | :--- |
| `rank_pack` aligned `8` bit scan (memmem class) | `>= 8 GB/s` (DRAM bound) |
| `rank_pack` tight `5` bit scan, shifted images | `>= 2 GB/s` |
| `for_pack` / `codebook` `get` | `>= 200 M` operations per second |
| `for_pack` slice decode | `>= 4 GB/s` of output |
| `delta_pack` slice decode (prefix sum) | `>= 2 GB/s` |
| `bitvector` popcount, `rank1` with directory | `>= 20 GB/s`, `<= 20 ns` per rank |
| `wavelet_matrix` `access` / `rank` | `<= 100 ns` per level step set for `sigma <= 256` |
| `fm_index` `count` | `<= 0.3 us` per pattern symbol, index resident |
| `rans` decode / encode (byte, single state) | `>= 0.5 GB/s` / `>= 0.3 GB/s` |
| `lz_four` decode / encode (fast) | `>= 2 GB/s` / `>= 0.4 GB/s` |
| `zstd` decode / encode (level `1 .. 3`) | `>= 0.8 GB/s` / `>= 0.3 GB/s` |
| `vlz` decode / encode (reference) | `>= 40 MB/s` / `>= 10 MB/s` |
| `quant_block` dequantize, `quant_four` | `>= 4 GB/s` of output |
| fault from `$tier5_storage` to `cl_packed` | device latency (`10 .. 100 us`) plus decode of one segment |
| demote `cl_raw -> cl_scan` background rate | `>= 1 GB/s` per `$nano_routine` core |
| directory overhead / frame overhead | `0.05 percent` at `65536`; `28` bytes per frame |

**Ratio targets and exact figures**: prototype corpus (`225000` bytes, `29` distinct units): tight `rank_pack` `140625` bytes, `62.5 percent` (COMPUTED); aligned `8` bit `225000`, `100 percent` (COMPUTED and MEASURED on the prototype); order-zero entropy `4.4411` bits per byte, `124906` bytes, `55.5 percent` (COMPUTED, a bound for any order-zero coder, `rans` adds its `4` byte state and table); `token_rank` on this highly repetitive corpus is far smaller (nine word tokens per sentence); on ordinary English text `token_rank` targets `40 .. 55 percent` and `chain(token_rank, rans)` `30 .. 45 percent` (ESTIMATE, not measured); sorted integer columns with small deltas approach `bits / unit_bits` of `delta_pack`.

# 6. Conformance Vectors

All frames use `dtype_tag ff`, flags `01` (checksum present), `encoder_rule_version 1`.

**V1 `raw` of `abc`** (`31` bytes): header `56435347 01 00 ff 01 03000000 03000000 0000 0000 03000000`, payload `616263`, trailer `536c8f00`. Full: `564353470100ff0103000000030000000000000003000000616263536c8f00`. Check value of the checksum routine: `crc32c("123456789") = 0xE3069283`; `crc32c("") = 0`.

**V2 `zero` of `4096` bytes** (`28` bytes): `564353470101ff0100100000001000000000000000000000817ba8c4`.

**V3 `rank_pack` of `abracadabra`** (`46` bytes). Counts: `a 5`, `b 2`, `r 2`, `c 1`, `d 1`; alphabet in rank order `a b r c d` (`61 62 72 63 64`); `alphabet_len 5`, tight `bits 3`; ids `0 1 2 0 3 0 4 0 1 2 0`. Params (`13` bytes): `01 03 00 00 05000000 6162726364`. Payload (`11 * 3 = 33` bits, `5` bytes): `88 30 10 11 00` (first byte by hand: ids `0,1,2` give bits `000`, `001`, `010` LSB first: `0b10_001_000 = 0x88`). Frame: header `564353470103ff010b0000000b0000000d00000005000000`, params `01030000050000006162726364`, payload `8830101100`, trailer `3e3f092e` (`46` bytes). Aligned variants of the same ids: nibble `100203042100`, byte `0001020003000400010200`. Queries: pattern `abra` translates to ids `0 1 2 0`, matches at element offsets `0` and `7`; `decode_slice(4, 4)` is `cada`; `count_eq(a)` is `5`; pattern `abz` does not translate (no match, no scan).

**V4 prototype corpus** (the base sentence `The quick brown fox jumps over the lazy dog. ` repeated `5000` times, `225000` bytes; MEASURED by the C prototype and COMPUTED): `29` distinct bytes; rank order begins `20 6f 65 68 72 75` (space `45000`, `o 20000`, `e 15000`, then `h`, `r`, `u` with `10000` each in ascending byte order); the full alphabet in rank order is ` oehru.Tabcdfgijklmnpqstvwxyz`; `bits 5` tight gives `140625` bytes; `find("brown fox")` gives `5000` matches, the first `5` at `10, 55, 100, 145, 190`; `find("lazy dog")` first `5` at `35, 80, 125, 170, 215`; `decode_slice(4, 21)` is `quick brown fox jumps`. The prototype prints `Compressed Store RAM Size: 225000 bytes (100.0% of original)` (one byte per id).

**V5 `rle`**: `61 61 61 61 61 62 63` gives payload `82 61 01 62 63` (by hand).

**V6 `for_pack`**: values `100 101 103 106 110` (`uint8`, unsigned): params `01 00 04 00 6400000000000000` (`unit 1`, `signed 0`, `bits 4`, reserved, `base 100`), payload `10 63 0a` (offsets `0 1 3 6 10`). `delta_pack` of the same: `base 100`, zigzag deltas `2 4 6 8`, `bits 4`, payload `42 86`.

**V7 `bitvector`**: bits `1 0 1 1 0 0 0 1 1`, no directory: payload `8d 01`; `popcount 5`; `rank1(5) = 3`; `select1(0) = 0`, `select1(1) = 2`, `select1(2) = 3`.

**V8 `rans`**: input `abracadabra`; counts `a 5, b 2, r 2, c 1, d 1`, total `11`; normalized frequencies (`scale 4096`): `a 1864`, `b 744`, `r 744`, `c 372`, `d 372` (`floor(5 * 4096 / 11) = 1861`, `floor(2 * 4096 / 11) = 744`, `floor(4096 / 11) = 372`; sum `4093`, the deficit `3` goes to `a`: `1864`); table in params: `sym_count 5`, entries ascending by symbol. Payload (`6` bytes): `8a 26 88 2b 7e 20` (state `0x2b88268a` little endian, then two renormalization bytes); the decoder ends with `x == 2^23` and all bytes consumed.

**V9 `quant_block`**, conformance profile `g = 4` (`group_log 2`), `quant_four`, symmetric, one row of `4`: input `0.5 -1.0 0.25 0.75`; `absmax 1.0`, `s32 = 1 / 7 = 0.142857...`, `f16` bits `0x3092` (`sd = 0.142822265625`); codes `q = 4 -7 2 5`, stored `u = q + 8 = 12 1 10 13`; record: `92 30` (scale little endian) then nibbles `1c da`. Dequantized: `0.5712890625 -0.999755859375 0.28564453125 0.714111328125`; maximum error `0.0712890625 <= sd / 2 = 0.0714111328125`. `quant_eight`, `g = 4`, same input: `s32 = 1 / 127`, `f16` bits `0x2008`, codes `64 -127 32 95`, stored `u = q + 128 = c0 01 a0 df`; record `08 20 c0 01 a0 df`.

**V10 `vlz` frame** of the VBF vector for `a` (`03 00 01 30 80`, VBF document 11 Section 9.9): frame `564353470118ff010100000001000000000000000500000003000130808c3a13ce` (header, payload `0300013080`, trailer `8c3a13ce`).

**V11 negative cases**: V1 with magic `00` first byte: `ERR_CMP_BAD_FRAME`; V1 with one payload bit flipped: `ERR_CMP_CHECKSUM_MISMATCH`; V1 with `raw_len` `2^26 + 1` and a matching checksum: `ERR_CMP_OUTPUT_LIMIT`; V3 with `alphabet_len` `6` and `5` entries present: `ERR_CMP_BAD_FRAME`; V3 payload id `5` in a `5` unit alphabet (valid checksum): `ERR_CMP_BAD_FRAME`; codec id `16`: `ERR_CMP_UNKNOWN_CODEC`; destination of `2` bytes for V1: `ERR_CMP_DST_TOO_SMALL`.

---

# 7. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`17-compression-codec-catalog-and-frame-formats.md`](17-compression-codec-catalog-and-frame-formats.md) · [`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) · [`23-compression-prototype-port-and-module-parts.md`](23-compression-prototype-port-and-module-parts.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md)
