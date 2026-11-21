# VVM COMPRESSION ENGINE: FRAME, CODEC CATALOG AND EXACT FORMATS

- **NOTE**: part of the set introduced in [`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md). All integers are **little endian**; bit streams are **LSB first** (element `i` of width `b` starts at bit `i*b`); the last byte is padded with zero bits and a decoder rejects a nonzero pad (`ERR_CMP_BAD_FRAME`).
- **NOTE (rule)**: every numbered format value here (ids, magics, field offsets) is data; identifiers in code use words (`codec_rank_pack`, not a number).
- **NOTE (vectors)**: bytes marked COMPUTED are listed with their inputs in [`22-compression-determinism-errors-performance-and-tests.md`](22-compression-determinism-errors-performance-and-tests.md) Section 6.

## Table of Contents

1. [Frame Format](#1-frame-format-one-compressed-segment)
2. [Decode Validation Order](#2-decode-validation-order)
3. [Codec Catalog](#3-codec-catalog)
4. [Packers and Transforms (exact layouts)](#4-packers-and-transforms-exact-layouts)
5. [Entropy and General Block Codecs](#5-entropy-and-general-block-codecs)
6. [Succinct Structures](#6-succinct-structures)
7. [Chains and Containers](#7-chains-and-containers)
8. [Dictionaries](#8-dictionaries)
9. [Limits](#9-limits)

---

# 1. Frame Format (one compressed segment)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 4 | `magic` | `0x47534356` (bytes `56 43 53 47`) |
| 4 | 1 | `version` | `1`; any other value is `ERR_CMP_BAD_FRAME` |
| 5 | 1 | `codec_id` | Section 3 |
| 6 | 1 | `dtype_tag` | the DCVBF dtype tag of the element (`0x4_` int, `0x5_` uint, `0x6_` float, `0x7_` char, `0x8_` byte, `0x9_` string, `0xA_` complex, `0xB_` `$frac`, `0xC_` `$decimal`, [`../dcvbf`](../dcvbf)); `0xFF` untyped bytes |
| 7 | 1 | `flags` | bit0 `checksum` (trailer present), bit1 `dict_used`, bit2 `lossy`, bit3 `scan_capable` (must equal the catalog), bit4 `chained`, bits 5 to 7 zero |
| 8 | 4 | `raw_len` | uncompressed bytes, at most `2^26` (64 MiB) |
| 12 | 4 | `elem_count` | number of elements of the dtype (`raw_len` when untyped) |
| 16 | 2 | `params_len` | bytes of the parameter block |
| 18 | 2 | `reserved` | zero |
| 20 | 4 | `payload_len` | bytes of the payload |
| 24 | `params_len` | `params` | per codec |
| next | `payload_len` | `payload` | per codec |
| last | 4 | `crc32c` | present iff `checksum`; Castagnoli (reflected polynomial `0x82F63B78`, init and final xor `0xFFFFFFFF`) over every byte before it |

Frame size is `24 + params_len + payload_len (+ 4)`. The checksum flag is **required** for frames at level `cl_swapped` and in store images; it is optional for resident frames, where the engine instead verifies the checksum at promotion and on sampled reads ([`21-compression-vmem-integration.md`](21-compression-vmem-integration.md) Section 9). `crc32c` detects corruption; tamper detection against an adversary uses the authenticated layers of Section 9 of document 21, never `crc32c` alone.

# 2. Decode Validation Order

A decoder performs, in this order, and stops at the first failure: (1) at least `28` bytes (or `24` without checksum) else `ERR_CMP_BAD_FRAME`; (2) `magic`, `version`, `reserved`, flag bits 5 to 7; (3) `24 + params_len + payload_len (+4)` equals the bytes supplied (a container with explicit lengths supplies exactly one frame) else `ERR_CMP_BAD_FRAME`; (4) the checksum else `ERR_CMP_CHECKSUM_MISMATCH`; (5) `codec_id` known (or provided) else `ERR_CMP_UNKNOWN_CODEC`; `scan_capable` and `lossy` agree with the catalog else `ERR_CMP_BAD_FRAME`; (6) `raw_len <= min(2^26, caller max_out)` and `raw_len <= max_ratio(codec) * max(payload_len, 1)` else `ERR_CMP_OUTPUT_LIMIT`; destination smaller than `raw_len` is `ERR_CMP_DST_TOO_SMALL`; (7) parameters validated (`ERR_CMP_BAD_PARAMS`); (8) decode with every write bounded by `raw_len`; the codec reports `ERR_CMP_BAD_FRAME` for any inconsistency found (index beyond a table, length mismatch at the end, nonzero padding).

# 3. Codec Catalog

`class`: P packer, T transform (chain step only), E entropy coder, B general block codec, S succinct structure, C container, M model-data codec. `scan`: equality, range and pattern queries without producing the raw bytes. `ext`: extension codec supplied by a provider (`std/core/compress`), not part of the core set. `ratio` is the largest `raw_len / payload_len` a decoder accepts.

| id | name | class | scan | lossy | ratio | params | payload | Section |
| :-: | :--- | :-: | :-: | :-: | --: | :--- | :--- | :-: |
| `00` | `raw` | P | yes | no | 1 | none | the bytes | 4.1 |
| `01` | `zero` | P | yes | no | exempt | none | empty (`raw_len` bytes of `00`) | 4.1 |
| `02` | `rle` | P | no | no | 65 | none | control and literal bytes | 4.2 |
| `03` | `rank_pack` | P | yes | no | 8 | unit, bits, mode, alphabet | packed ranked ids | 4.3 |
| `04` | `for_pack` | P | yes | no | 64 | unit, signed, bits, base | packed offsets | 4.4 |
| `05` | `delta_pack` | P | partial | no | 64 | unit, signed, bits, first | packed zigzag deltas | 4.5 |
| `06` | `codebook` | P | yes | no | 64 | unit, bits, entries, table | packed ids | 4.6 |
| `07` | `bitvector` | P | yes | no | 8 | stride | bits plus rank directory | 4.7 |
| `08` | `sparse_bitmask` | P | yes | no | 64 | unit | mask plus nonzero elements | 4.8 |
| `09` | `byte_shuffle` | T | no | no | n/a | unit | byte planes | 4.9 |
| `0A` | `xor_stride` | T | no | no | n/a | unit, stride | xor deltas | 4.10 |
| `0B` | `soa_split` | C | by part | no | per part | count, kind | sub-frames | 7.2 |
| `0C` | `token_rank` | P | yes | no | 16 | id bytes, dictionary | token ids | 4.11 |
| `0D` | `repair_grammar` | P | no | no | 256 | symbol bytes, counts | rules plus sequence | 4.12 |
| `0E` | `rans` | E | no | no | 64 | scale, table | final state plus bytes | 5.1 |
| `0F` | `chain` | C | no | no | per step | step list | last step payload | 7.1 |
| `10` | `lz_four` | B | no | no | 255 | level | LZ4 block | 5.2 |
| `11` | `zstd` | B | no | no | 1024 | level, dict | one zstd frame | 5.3 |
| `12` | `deflate` | B, ext | no | no | 1032 | level | raw DEFLATE stream | 5.4 |
| `13` | `snappy` | B, ext | no | no | 64 | none | Snappy raw stream | 5.4 |
| `14` | `lzma` | B, ext | no | no | 1024 | props | `.lzma` body | 5.4 |
| `15` | `bzip_two` | B, ext | no | no | 1024 | level | bzip2 stream | 5.4 |
| `18` | `vlz` | B | no | no | 1024 | none | VLZ stream | 5.5 |
| `20` | `wavelet_matrix` | S | yes | no | 8 | sigma, levels, n | level bit planes | 6.1 |
| `21` | `fm_index` | S | yes | no | n/a | n, sigma, sample, primary | counts, BWT, samples | 6.2 |
| `22` | `louds` | S | yes | no | n/a | node count | degree bits | 6.3 |
| `23` | `csr_delta` | S | yes | no | n/a | nodes, edges | two sub-frames | 6.4 |
| `30` | `quant_block` | M | yes | yes | 16 | tier, group, flags | scales and codes | doc 19 |
| `31` | `quant_outlier` | M | yes | yes | 16 | k, columns | sidecar plus base | doc 19 |
| `32` | `quant_codebook` | M | yes | yes | 32 | width, entries | table plus codes | doc 19 |
| `33` | `micro_float_pack` | M | yes | by dtype | 8 | format | packed micro floats | doc 19 |
| `38` | `neural_ac` | M | no | no | 1024 | model, block | arithmetic coded blocks | doc 19 |
| `80` .. `FF` | reserved for tenant and vendor codecs | | | | | | | never in conformance |

Ids `16`, `17`, `19` .. `1F`, `24` .. `2F`, `34` .. `37`, `39` .. `7F` are reserved and are `ERR_CMP_UNKNOWN_CODEC`.

# 4. Packers and Transforms (exact layouts)

## 4.1 `raw` and `zero`

`raw`: payload is the segment bytes. `zero`: `payload_len == 0`; the segment is `raw_len` bytes of `00`; it is the canonical form of an all-zero segment (the encoder must choose it). Scan: every query evaluates on the constant.

## 4.2 `rle`

Payload is a sequence of tokens. Control byte `c` with `c < 128`: a literal run, the next `c + 1` bytes are copied. Control byte `c >= 128`: a repeat, the next one byte is written `c - 128 + 3` times (`3 .. 130`). The encoder scans left to right; a run of at least three equal bytes becomes a repeat (split at 130); other bytes join literal runs of at most 128. Example: `61 61 61 61 61 62 63` encodes to `82 61 01 62 63` (COMPUTED by hand). Used mainly after `byte_shuffle` planes and for sparse pages; not scan capable.

## 4.3 `rank_pack` (the HybridStore codec)

The frequency-ranked alphabet of the prototype, generalised to units of one, two or four bytes.

| Params offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 1 | `unit_bytes` | `1`, `2` or `4`; `raw_len == elem_count * unit_bytes` |
| 1 | 1 | `bits` | tight mode: `max(1, ceil(log2(alphabet_len)))`; aligned mode: the smallest of `4`, `8`, `16` that fits (`unit_bytes 4` only tight or aligned `16`) |
| 2 | 1 | `pack_mode` | `0` tight, `1` aligned |
| 3 | 1 | reserved | zero |
| 4 | 4 | `alphabet_len` | `1 .. 2^bits` (at most `65536`) |
| 8 | `alphabet_len * unit_bytes` | `alphabet` | the distinct units, in **rank order** |

Rank order: count descending, then unit value ascending (as an unsigned little-endian integer). Id `i` is the position of the unit in `alphabet`. Rank order is the encoder rule of the `ranked` store policy; a decoder only reads the table, so the `fixed` store policy (names, [20](20-compression-text-code-vlz-and-sealed-interplay.md) Section 3) may list a pinned order. Payload: `elem_count` ids of `bits` bits each, packed LSB first. Decode: `id >= alphabet_len` is `ERR_CMP_BAD_FRAME`. An empty segment is `raw`, never `rank_pack`.

Operations on the payload without decoding: **translate** a pattern once (every unit must be in the alphabet, else the match count is zero and no scan runs); **aligned** modes scan with `memmem`-class byte comparison (`bits` 8 or 16) or the nibble-shifted pair of images (`bits` 4); **tight** modes compare against `bits` shifted images of the pattern (`bits` values of the shift, `lcm(bits, 8) / 8` bytes per image period) with a mask on the first and last byte; both return exactly the element offsets of the matches, including overlapping ones. `get(i)` reads `bits` bits at `i*bits`. `count_eq(u)` translates `u` and counts ids. `decode_slice(start, len)` decodes only that window.

## 4.4 `for_pack` (frame of reference)

Params (`16` bytes): `unit_bytes` (`1`, `2`, `4`, `8`), `signed` (`0`/`1`), `bits` (`1 .. 64`), reserved zero byte, `base` (`u64`, two's complement when signed). Payload: `v[i] - base` (taken in the unit width, always non-negative by construction because `base` is the minimum) packed with `bits` bits, `bits = max(1, bitlen(max - min))`. Range, equality, `min`, `max` and `sum` (`base * n + sum(offsets)`) evaluate on offsets: a bound `x` below `base` clamps to "less than all", a bound above `base + 2^bits - 1` clamps to "greater than all". Wider integers use the byte-plane path of [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md) Section 4.

## 4.5 `delta_pack`

Params as `for_pack` with `base` holding the first value and `bits` the width of the largest zigzag delta. Payload: `elem_count - 1` values `zigzag(v[i] - v[i-1])`, `zigzag(d) = (d << 1) ^ (d >> 63)` in the unit width (wrapping subtraction). Random access needs a prefix sum; stores keep a **sample table** every `256` elements in the store directory (`prefix value`, `bit offset`), so `get(i)` costs at most `255` additions. Scan is partial: `count_eq` and range queries on the sampled prefix values prune whole blocks, remaining blocks run a running sum. Example: `100,101,103,106,110` has `base 100`, deltas `1,2,3,4`, zigzag `2,4,6,8`, `bits 4`, payload `42 86` (COMPUTED by hand).

## 4.6 `codebook`

Params: `unit_bytes` (`1 .. 64`), `bits`, `2` reserved zero bytes, `entry_count` (`u32`), then `entry_count * unit_bytes` table bytes in rank order (count descending, then unit value ascending as an unsigned integer over the bytes read most significant first). Payload: ids tight packed. It serves wide integers, hashes, UUIDs, floats (a LUT indexed by id, kept in `$tier0_cache` for `entry_count * unit_bytes <= 512` bytes) and enum-like columns. `rank_pack` is the same idea specialised to text units with the aligned scan modes; `codebook` is always tight.

## 4.7 `bitvector`

Params: `dir_stride` (`u16`, `0` none or a multiple of `64`, default `512`). Payload: `ceil(elem_count / 8)` bit bytes, then, if `dir_stride > 0`, `ceil(elem_count / dir_stride)` `u32` counts, entry `k` = number of set bits before bit `k * dir_stride`. `rank1(i)` = directory entry plus popcount within the block; `select1(k)` binary searches the directory then scans one block; `rank0 = i - rank1`. Example: bits `1 0 1 1 0 0 0 1 1` give bytes `8d 01`, five set bits, `rank1(5) = 3`, `select1(2) = 3` (COMPUTED by hand).

## 4.8 `sparse_bitmask`

Params: `unit_bytes`. Payload: a presence mask (`ceil(elem_count / 8)` bytes, bit set when the element is nonzero), then the nonzero elements in order, `unit_bytes` each. Zero-skipping scans, `count` and `sum` read only the nonzero stream. The encoder uses it when more than `75 percent` of the elements are zero.

## 4.9 `byte_shuffle`

Params: `unit_bytes` (`2 .. 64`). Payload: byte plane `k` (byte `k` of every element, little endian) for `k = 0 .. unit_bytes - 1`, planes concatenated, then the `raw_len mod unit_bytes` trailing bytes unchanged. For floats the highest plane holds sign and exponent bits and compresses far better than the mantissa planes. Chain step only.

## 4.10 `xor_stride`

Params: `unit_bytes`, `stride` (`u16` elements, default `1`). Output element `i` is input element `i` xor input element `i - stride` for `i >= stride`; the first `stride` elements are unchanged. Decode runs forward. Chain step only; used for time series and tensor rows.

## 4.11 `token_rank` (word layer)

Tokenizer (deterministic, reversible): a **word token** is a maximal run of bytes in `0-9`, `A-Z`, `a-z`, `_` or `>= 0x80`; every other byte is a one-byte token. Ids `0 .. 255` are the literal bytes; id `256 + k` is dictionary entry `k`. Dictionary candidates are word tokens of length at least `3` with `count >= 2` and `gain = count * (len - id_bytes) - (len + 1) > 0`, ranked count descending then bytes ascending (unsigned lexicographic); at most `65280` entries with `id_bytes 2`, otherwise `id_bytes 4`.

Params: `id_bytes` (`2` or `4`), `3` reserved zero bytes, `entry_count` (`u32`), then `entry_count` entries, each `ULEB128 length` plus bytes. Payload: `elem_count` ids of `id_bytes`, `elem_count` counting tokens (so `elem_count != raw_len`). Pattern search tokenizes the pattern with the stored dictionary using **longest match at word boundaries only**; a pattern that starts or ends inside a word token falls back to the byte level of that boundary token (the store keeps a boundary flag per query, `ERR_CMP_NOT_SCAN_CAPABLE` is never returned, the scan degrades to decoding the boundary tokens). Source for the layer idea: the owner's hierarchical character, word, phrase concept.

## 4.12 `repair_grammar` (phrase layer)

Re-Pair style grammar. Ids `0 .. 255` terminals, rule `k` has id `256 + k`. Build: repeatedly take the adjacent pair with the highest count in the current sequence (ties: smallest left id, then smallest right id), replace its non-overlapping occurrences left to right by a new rule, stop when the best count is below `2` or at `rule_limit` (default `4096`, at most `2^20`). Params: `sym_bytes` (`2` or `4`), `3` reserved zero bytes, `rule_count` (`u32`), `seq_len` (`u32`). Payload: `rule_count` pairs (`left`, `right`, `sym_bytes` each), then `seq_len` ids. Validation before any output: a rule references only smaller ids; the expanded length of every rule is computed with saturating `u64` arithmetic and the expanded length of the sequence must equal `raw_len` (a bomb never starts to expand). Decode on demand uses the table of expanded lengths. Not scan capable.

# 5. Entropy and General Block Codecs

## 5.1 `rans` (static, byte alphabet)

Params: `scale_bits` (`12`, fixed), `unit_bytes` (`1`), `sym_count` (`u16`, `1 .. 256`), then `sym_count` entries (`symbol u8`, `freq u16`), symbols ascending, every `freq >= 1`, sum `4096`. Let `M = 4096`, `L = 2^23`, `start[s]` the cumulative frequency before `s`.

**Normalisation** (deterministic): `freq[s] = max(1, floor(count[s] * 4096 / total))`; add `4096 - sum` to the symbol with the largest `freq` (ties: smallest symbol).

**Encode**: `x = L`; for symbols **in reverse order**: `x_max = ((L >> 12) << 8) * freq[s]`; while `x >= x_max` emit byte `x & 255`, `x >>= 8`; then `x = ((x / freq[s]) << 12) + (x mod freq[s]) + start[s]`. Finally emit the four bytes of `x` from most significant to least. The payload is the emitted byte sequence **reversed**, so it starts with `x` least significant byte first, followed by the renormalisation bytes in the order the decoder consumes them.

**Decode**: `x` = first four bytes (little endian); for each symbol: `slot = x & 4095`, find `s` with `start[s] <= slot < start[s] + freq[s]`, `x = freq[s] * (x >> 12) + slot - start[s]`, while `x < L` read one byte into `x`. After `elem_count` symbols `x` must equal `L` and every payload byte must be consumed, else `ERR_CMP_BAD_FRAME` (a built-in integrity check). Independent segments give parallel decode; there is no interleaved multi-state form in version one. Vector: [22](22-compression-determinism-errors-performance-and-tests.md) Section 6.

## 5.2 `lz_four`

Params: `level` (`u8`, informational, `0` fast). Payload: one LZ4 **block** (no frame header); the decoded size must equal `raw_len` exactly. Encoder: the normative greedy matcher of the library (hash of four bytes, 64 KiB window, acceleration `1`); the match finder is deterministic ([22](22-compression-determinism-errors-performance-and-tests.md) Section 1).

## 5.3 `zstd`

Params: `level` (`u8`), and when `dict_used`: `dict_id` (`u32`) and `dict_xxh_sixty_four` (`u64`). Payload: exactly one Zstandard frame (RFC 8878) with the content size present and equal to `raw_len`, window at most `8 MiB`, checksum flag clear (the outer `crc32c` covers it). Core-set encoder: fast levels `1 .. 3` (hash chain depth by level); higher levels belong to the library.

## 5.4 Extension codecs

`deflate` (raw RFC 1951 stream), `snappy` (raw stream), `lzma` (the `.lzma` coder bytes, params: `props u8`), `bzip_two` (one stream): the payload is the verbatim output of the library codec and the decoder checks that exactly `raw_len` bytes result. They need a registered provider (rule 3 of document 16).

## 5.5 `vlz`

Payload: one VLZ stream exactly as [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md) Section 9.2 defines it (`props`, `dict_id` ULEB, `raw_len` ULEB, range coder bytes); its `raw_len` must equal the frame `raw_len`. The decoder limits of that document apply and are stricter than the frame limits where they differ (memory, ratio `1024`).

# 6. Succinct Structures

## 6.1 `wavelet_matrix`

Params: `sigma` (`u32`, alphabet size, ids are ranks of a `rank_pack` or `codebook` alphabet), `levels` (`u8`, `ceil(log2(sigma))`, at least `1`), `n` (`u32`). Payload, for level `l = 0 .. levels - 1` (most significant bit first): `zeros_l` (`u32`), the level bit array (`n` bits padded to a multiple of `64` bits), the rank directory (one `u32` per `512` bits). Construction per level: stable partition of the current order, zeros first. `access(i)`, `rank(c, i)` and `count_range` cost `O(levels)`; `select` costs `O(levels * log n)` through the directory. The built subset has `access` and `rank` without directories ([`../../../docs/.vetra/engines/vmem_succinct_store/GAPS.md`](../../../docs/.vetra/engines/vmem_succinct_store/GAPS.md)); the directory form is this specification.

## 6.2 `fm_index`

Params: `n` (`u32`), `sigma` (`u32`), `sample` (`u32`, suffix array sampling distance, default `32`, power of two), `primary` (`u32`, BWT row of the text start). Payload: `C` array (`sigma + 1` `u32`), a `wavelet_matrix` sub-frame holding the BWT, the sampled suffix array (`ceil(n / sample)` `u32`). The text is followed by an implicit sentinel smaller than every symbol. Suffix array: prefix doubling with ties broken by position (deterministic). `count(pattern)` is backward search, `O(|pattern| * levels)`; `locate` walks `LF` to a sampled row, at most `sample - 1` steps; `extract(start, len)` walks `LF` backward from a sampled row. Build memory is `O(n)` words; the segment limit `2^26` bounds it.

## 6.3 `louds`

Params: `node_count` (`u32`). Payload: a `bitvector` payload (with directory) of `2 * node_count + 1` bits: the super root `10`, then for every node in breadth-first order `degree` ones followed by a zero. `first_child`, `parent`, `degree`, `next_sibling` follow from `rank` and `select` (`parent(x) = select0(rank1(x) ...)` as in the standard LOUDS formulas).

## 6.4 `csr_delta`

Params: `node_count`, `edge_count` (`u32` each). Payload: two sub-frames: row offsets as `for_pack`, targets as `delta_pack` restarting at every row (first target of a row stored as `zigzag(target - row_id)`), neighbor lists sorted ascending. `degree(v)` reads two offsets; neighbors decode one row.

# 7. Chains and Containers

## 7.1 `chain` (`0F`)

Params: `step_count` (`u8`, `1 .. 3`), then per step: `codec_id` (`u8`), `step_params_len` (`u16`), `step_params`. The outer `payload` is the output of the **last** step; decoding runs steps in reverse, each producing the input of the previous one, each step's declared output length being stored as a `u32` in its step params prefix (`step_raw_len`, the first four bytes of `step_params`). Allowed shapes: `transform, entropy` (for example `byte_shuffle, rans`), `transform, transform, entropy`, `packer, block`. Nesting a chain inside a chain, or two entropy or two block steps, is `ERR_CMP_BAD_PARAMS`.

## 7.2 `soa_split` (`0B`)

Params: `part_count` (`u8`), `layout_kind` (`u8`: `1` complex `(re, im)`, `2` `$frac` `(sign, num, denom)`, `3` `$decimal` `(sign, exp, mantissa)`, `4` record, one part per field in declaration order). Payload: `part_count` complete **sub-frames** concatenated, each with its own header and checksum, each with `elem_count` equal to the outer one. Decode reassembles array-of-structures order. Each part picks its own codec (a real signal collapses `im` to `zero`).

# 8. Dictionaries

| `dict_id` | Meaning |
| :-: | :--- |
| `0` | none |
| `1` | VLZ dictionary 1 (`8780` bytes, content hash frozen in document 11 of the VBF set) |
| `2` | dictionary 1 followed by the caller's plaintext of tier one (VLZ only) |
| `3 .. 65535` | reserved for engine-shipped dictionaries (none yet) |
| `65536` and above | tenant dictionaries: registered per tenant namespace; the frame records the `xxh_sixty_four` of the dictionary and a mismatch is `ERR_CMP_DICT_MISMATCH` |

A tenant dictionary is visible only to its tenant; a frame never refers to a dictionary of another tenant; dictionaries are `$rodata` and never contain secret material (training on secret data is forbidden).

# 9. Limits

| Limit | Value | Error |
| :--- | :--- | :--- |
| `raw_len` per frame | at most `2^26` | `ERR_CMP_OUTPUT_LIMIT` |
| ratio | per codec (Section 3), `raw_len <= ratio * max(payload_len, 1)` | `ERR_CMP_OUTPUT_LIMIT` |
| chain length | `3` | `ERR_CMP_BAD_PARAMS` |
| sub-frame depth | `2` (a `soa_split` part may be a `chain`, never another `soa_split`) | `ERR_CMP_BAD_PARAMS` |
| alphabet and table sizes | `rank_pack` `65536`, `codebook` entries at most `elem_count`, `repair_grammar` rules `2^20` | `ERR_CMP_BAD_PARAMS` |
| unit width for packers | `rank_pack` `4` bytes, `for_pack` `8`, `codebook` `64` | `ERR_CMP_UNSUPPORTED_DTYPE` at selection, `ERR_CMP_BAD_PARAMS` at decode |

---

# 10. Cross-Links

[`16-compression-engine-scope-and-layering.md`](16-compression-engine-scope-and-layering.md) · [`18-compression-stores-and-selection-policy.md`](18-compression-stores-and-selection-policy.md) · [`19-compression-llm-weights-kv-and-neural-codec.md`](19-compression-llm-weights-kv-and-neural-codec.md) · [`20-compression-text-code-vlz-and-sealed-interplay.md`](20-compression-text-code-vlz-and-sealed-interplay.md) · [`../../std/core/std-compress-library.md`](../../std/core/std-compress-library.md)

## Errata (add-only, 2026-11-21)

- **Section 4.4 and 4.5, `for_pack` and `delta_pack` params**: the text says `16` bytes; its own field list (`unit_bytes`, `signed`, `bits`, reserved byte, `base` u64) sums to `12` bytes and vector V6 of document 22 uses `12`. The vectors are normative: params are `12` bytes in the implementation. Text corrected here, not above.
- **Section 4.12 `repair_grammar`**: "highest count" means non overlapping occurrences counted left to right (a run `aaa` counts the pair `aa` once).
- **Section 4.11 `token_rank`**: the params block is at most 65535 bytes, so the dictionary is cut in rank order at that size (at most 16383 entries; `id_bytes 4` is accepted by the decoder, never written).
- **Section 5.4 `lzma`**: payload is the LZMA1 coder bytes without the 13 byte `.lzma` header, size known; an end marker is accepted; the output slice needs `raw_len + 1` bytes.
- **Section 6.1 `wavelet_matrix`** params are 9 bytes (`sigma` u32, `levels` u8, `n` u32); **6.2 `fm_index`**: samples hold the row of the suffix at text position `k * sample`; **6.4 `csr_delta`**: explicit form and stream definition in `compression/codecs.vtra`.
- **Section 3, `neural_ac` (56)**: params 44 bytes (model_id 32, tokenizer_id u32, block_len u32, total_bits u8 = 12, snap_bits u8 = 0, filter_id u8, reserved), built-in integer model class only; **`quant_outlier` (49)** params 24 bytes, **`quant_codebook` (50)** params 12 + 2 * 2^bits, **`micro_float_pack` (51)** carries the lossy flag always (catalog bit per codec); layouts in `compression/weights`.

## 11. Addendum (add-only, 2026-11-21): catalog id `24` `balanced_parens`, dictionary frames, entropy format dictionaries

- **Catalog id `24`** (decimal 36), class `S`, scan yes, lossy no, ratio cap `8`: balanced parentheses. Layout of Section 4.7 (`bitvector`: params `dir_stride` `u16`, payload the bits then the sampled count directory) under this id; bit `1` is an open parenthesis. Decode rules in addition to those of `bitvector`: even bit count, equal numbers of ones and zeros, no prefix with more closes than opens (violation: `ERR_CMP_BAD_FRAME`). Encode refuses an unbalanced sequence (`ERR_CMP_BAD_PARAMS`); `dir_stride` zero means `512`. The id leaves the reserved range `24` .. `2F` of Section 3.
- **Dictionary bound frames** (`dict_used`, Section 8) are decoded by a decoder that takes the registry and the tenant from the caller (`cmp_decode_tenant`); the decoder without a registry answers `ERR_CMP_DICT_MISMATCH`, so one tenant cannot name another tenant's dictionary.
- **Entropy format dictionaries** (RFC 8878 Section 5; magic `EC30A437`) are tenant dictionaries of kind `2`: the Huffman table, the offset, match length and literal length FSE tables and the three repeat offsets are the state at the start of every frame (treeless literals and repeat mode are legal in the first block); the frame names the dictionary by its id (the id inside the dictionary must equal the registered id); the registry accepts such a dictionary only when it parses strictly (repeat offsets nonzero and not above the content size, content at least one byte).
