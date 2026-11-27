# Unified Value Container Format (storage and transfer)

> Status: specification plus reference codec (`vetra/std/core/value_container`, tests in `vetra/tests/stdlib/value_container`). The codec implements every rule of Sections 3 to 12 for domains 0 to 7 and the extension table; what is only specified is listed in Section 17.
>
> **Owner decisions this document implements**
> 1. The container is Vetra's **unified storage value format**: every storage type is defined with it (Section 15 lists the artifacts).
> 2. It is **not** the representation of in-memory typed variables. Every existing dtype, tag and layout of the language conventions is untouched: scalar tags `0x4_` int, `0x5_` uint, `0x6_` float, `0x80` byte, `0xB_` fraction, `0xC_` decimal, complex, string, stack and the rest (see [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md), [`byte-dtype-and-operations.md`](byte-dtype-and-operations.md), [`complex-dtype-and-operations.md`](complex-dtype-and-operations.md), [`fraction-and-decimal-dtypes-and-operations.md`](fraction-and-decimal-dtypes-and-operations.md), [`string-dtype-and-operations.md`](string-dtype-and-operations.md), [`../std/graphs/std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md)). The container gives each dtype a *container code* beside its tag (Section 5); it never replaces a tag.
> 3. It is the **common format for communication and transfer** inside the compiler and the platform: VBF segments over the network for distributed computing, with encoding, decoding, encryption and decryption that lose neither performance nor security (Sections 9 to 12).
> 4. It is the unified format for encoding and decoding any data wherever possible; formats that must keep their own bytes are wrapped, not replaced (Section 15).

## 1. Shape of the format

A **segment** is one run of equal elements:

```
|<------------ fixed, 64 bits ------------>|<-------------- dynamic -------------->|
| count header 32 | value header 32          | K in B bits | pad | K*N payload bits | pad |
| run_meta:16 B:16| mode,domain,subtype,...  |             |     |                  |     |
```

* `K` elements of `N` bits each, back to back, with **no header per element**: a scalar, a 1080p image, a weight matrix and a 4K video frame all cost the same 8 byte fixed part (plus `B` bits for `K`).
* The 64 bit fixed part sits at the segment start in every profile, so one 64 bit load yields `run_meta`, `B`, mode, domain, subtype, flags and `N`; every offset below is one multiply-add.
* Composite values (struct, tensor, address, chunk chains) are built from segments; a payload may contain complete segments.
* Everything is measured in **bits**: `B`, `N`, `K * N`, offsets. Byte positions appear only where a profile aligns to bytes.

Bit order: bit 0 of a buffer is the most significant bit of byte 0. Both header words are big endian, so the first bit off the wire is bit 31 of the count header and the mode bit is the first bit of the value header.

## 2. Terms and notation

`K` count of elements, `B` width of the count field, `N` element width, `run_meta` the high half of the count header, `mode` bit 31 of the value header, `pad` zero bits that only align. `start` is the bit offset of a segment, `data_start` the bit offset of its payload, `end` the bit where the next segment starts. All arithmetic of a decoder is unsigned 64 bit and overflow safe (Section 10).

## 3. Fixed part

### 3.1 Count header (bits 31 to 0 of word 0)

| Bits | Field | Meaning |
| :-: | :--- | :--- |
| 31..16 | `run_meta` | container level flags, table below |
| 15..0 | `B` | width of `K` in bits, 1 to 64; `0` = end marker (Section 3.4); 65 to 65535 are reserved and refused by every profile (`ERR_VALUE_CONTAINER_COUNT_TOO_WIDE`) |

`run_meta` (decision D1: the PDF design left the assignment open):

| `run_meta` bits | Field | Values |
| :-: | :--- | :--- |
| 15..13 | `align` | alignment mode: 0 packed (bit after bit), 1 byte, 2 word of 4 bytes, 3 word of 8 bytes, 4 cache line of 64 bytes for the payload (segments still 8 byte aligned); 5 to 7 refused |
| 12 | `planar` | 0 interleaved (L0 R0 L1 R1, RGBRGB), 1 planar (all of channel 0, then channel 1, ...); only domains 3 and 4, otherwise `ERR_VALUE_CONTAINER_BAD_RUN_META`. It is part of the value: a planar and an interleaved run are two different values |
| 11 | `little` | byte order of `K`, of the element patterns and of every multi byte integer field of struct, tensor and address bodies: 0 big endian, 1 little endian. Must equal the profile (Section 7.1) |
| 10..8 | `dim` | dimensionality hint: 0 none, 1 vector, 2 matrix or image, 3 volume or video, 4 higher; 5 to 7 refused. In a tensor segment and in its element segment it is forced to `min(rank, 4)` (Section 6.4); in every other segment it must be 0 (`ERR_VALUE_CONTAINER_BAD_RUN_META`), so no two byte strings decode to the same value (correction: an earlier revision accepted any hint up to 4 elsewhere) |
| 7 | `sealed` | a seal trailer follows the value (Section 11.1) |
| 6 | `encrypted` | the segment is an encryption wrapper (Section 11.2); only on a byte scalar segment with `N = 8` |
| 5 | `compressed` | the payload bytes are a compressed frame (Section 4.1.1); only on a byte scalar segment with `N = 8` |
| 4 | `continued` | a non final chunk of a longer value (Section 6.6); not on struct, tensor or address |
| 3..0 | reserved | zero (`ERR_VALUE_CONTAINER_RESERVED_BITS_SET`) |

### 3.2 Value header (word 1)

| Bit | Mode 0 (16 + 16, rich metadata, 64 domains) | Mode 1 (8 + 24, large element) |
| :-: | :--- | :--- |
| 31 | 0 | 1 |
| 30..28 | base domain, low 3 bits | base domain (0 to 7) |
| 27..24 | subtype (0 to 15) | subtype (0 to 15) |
| 23..21 | domain extension (high 3 bits of the 6 bit domain) | `N` bits 23..21 |
| 20..16 | flags (5 bits) | `N` bits 20..16 |
| 15..0 | `N` (0 to 65535) | `N` bits 15..0 |

`domain = (word >> 21 & 7) << 3 | (word >> 28 & 7)` in mode 0; mode 1 has domains 0 to 7 and flags 0 by definition. Bits 31 to 24 are in the same place in both modes, so domain and subtype are always read the same way; only the length extraction branches on bit 31. **Mode rule (canonical):** mode 1 if and only if `N > 65535`; a mode 1 header with `N <= 65535` is non canonical. Consequence: a flagged type (decimal, micro float) with `N > 65535` has flags 0 and so is limited to the flag value 0; an element wider than `2^24 - 1` bits does not exist (use a tensor of smaller elements or an address).

### 3.3 Count field, padding and payload

* `K` starts at bit `start + 64`, in `B` bits, big endian MSB first (`little = 0`) or as `B / 8` little endian bytes (`little = 1`, then `B` is a multiple of 8).
* **Canonical width of `K`** (D2): `w = max(1, bit length of K)`; packed layout `B = w`; aligned layouts `B = w` rounded up to a multiple of 8. `K = 0` is therefore `B = 1` (packed) or `B = 8` (aligned) with an all zero field, which is the **empty value**; it is not the end marker. Leading zero bits of the field are only those that the rounding forces.
* `data_start = align_up(start + 64 + B, payload alignment)`; the bits between are zero. Payload alignment by mode: 1, 8, 32, 64, 512 bits.
* `payload_end = data_start + K * N`; `end = align_up(payload_end, segment alignment)` with the segment alignment 1, 8, 32, 64, 64 bits; the bits between are zero. The next segment starts at `end` and a segment must start at a multiple of its own segment alignment.
* Skip the whole segment: `end`. Random access: element `i` is at bit `data_start + i * N`. Both are one multiply-add (Section 13).

### 3.4 End marker

A count header with `B = 0` and `run_meta = 0` is the **end marker**: end of stream or end of file. It is the 32 bit word alone, followed by zero bits up to the segment alignment of the smallest permitted mode of the profile. A nonzero `run_meta` with `B = 0` is `ERR_VALUE_CONTAINER_RESERVED_BITS_SET`.

## 4. Domains

Eight base domains exist in both modes; mode 0 adds 56 extension domains (D3: assignment proposed in the PDF, fixed here).

| Domain | Name | Subtypes (`flags`, `N`) |
| :-: | :--- | :--- |
| 0 | scalar | 4.1 |
| 1 | complex | 4.2 |
| 2 | text | 4.3 |
| 3 | pixel and video | 4.4 |
| 4 | audio and signal | 4.4 |
| 5 | struct | 6.1 |
| 6 | tensor | 6.4 |
| 7 | address | 6.5 |
| 8 to 15 | systems and time | 4.5 |
| 16 to 23 | mathematics and cryptography | 4.5 |
| 24 to 31 | data structures and code | 4.5 |
| 32 to 63 | application, protocol and hardware types | 4.5 |

### 4.1 Scalar (domain 0)

Sixteen subtypes (D4). `N` is the element width; the **canonical value rules** of the last column are checked for every element, because they are what makes a value have one encoding.

| Sub | Name | `N` | flags | Value rules |
| :-: | :--- | :--- | :--- | :--- |
| 0 | bool | 1 | 0 | none |
| 1 | byte | any, at least 1 | 0 | none (opaque bits, also the wrapper of Section 11) |
| 2 | int | any, at least 1 (two's complement) | 0 | none |
| 3 | uint | any, at least 1 | 0 | none |
| 4 | float | 16, 32, 64, 128, ... 16384 (IEEE binary, powers of two) | 0 | canonical NaN |
| 5 | bfloat | 16 | 0 | canonical NaN |
| 6 | micro float | 4 or 8 | 4 bit: 0 (2 exponent, 1 mantissa); 8 bit: 0 (3 exponent, 4 mantissa), 1 (4 exponent, 3 mantissa, E4M3), 2 (5 exponent, 2 mantissa, E5M2) | canonical NaN |
| 7 | fraction | `2W + 1`, `W` 1 to 64 verified | 0 | `[sign:1][num:W][denom:W]`; `denom != 0`; `gcd = 1`; zero is sign 0, num 0, denom 1 |
| 8 | decimal | `1 + 4(E + M)`, `E >= 1`, `M >= 1` | `E - 1` (`E` 1 to 32, and `E + 1 <= (N - 1) / 4`) | `[sign:1][exp: E nibbles][mantissa: M nibbles]`; each nibble 0 to 9; a nonzero mantissa starts with a nonzero digit; a zero mantissa has an all zero exponent |
| 9 | char | 8, 16 or 32 | 0 | `N = 32`: a Unicode scalar value (at most `0x10FFFF`, no surrogate) |
| 10 | void (unit) | 0 | 0 | `K = 1` |
| 11 to 15 | reserved | | | `ERR_VALUE_CONTAINER_BAD_DOMAIN_OR_SUBTYPE` |

**Canonical NaN** (D5): sign 0, exponent all ones, mantissa with only its top bit set (`0x7E00`, `0x7FC00000`, `0x7FF8000000000000`, bfloat `0x7FC0`); the micro floats: E3M4 `0x78`, E5M2 `0x7E`, E4M3 `0x7F` (the pattern `0xFF` is refused), E2M1 has no NaN. Infinities and both zeros keep their bits. Consequence: an encoder canonicalizes NaN and the payload of a quiet or signalling NaN is not preserved by storage; this is the price of one encoding per value (a hash of equal values must be equal). A caller that must keep NaN payloads stores them as byte or uint elements.

`fraction` (`W` above 64) and `decimal` (`N` above 4097) elements are refused with `ERR_VALUE_CONTAINER_UNSUPPORTED_WIDTH` by the reference codec because their value rules need arbitrary precision; the header rules accept them.

#### 4.1.1 Compressed wrapper

`compressed = 1` on a byte scalar segment (`N = 8`) says that the `K` payload bytes are `[codec: 16 bits][raw_length: 64 bits][frame]`, with the codec numbering of [`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md). A decoder bounds `raw_length` by its profile **before** decompressing and never trusts the frame's own size field. The reference codec treats such a wrapper as an opaque byte run and refuses to open it (`ERR_VALUE_CONTAINER_UNSUPPORTED_TRANSFORM`); wiring the codecs is a later step (Section 17). VBF/DCVBF bulk pools (`CNST`/`DATA`, `INOD`/`ELNK` DAG arrays, and `RTX1`/`RTX2` text runs) use this `compressed = 1` wrapper alongside `encrypted = 1` and `sealed = 1` wrappers (Section 11) when transported or stored in UVCF.

### 4.2 Complex (domain 1)

An element is `[real: N/2][imag: N/2]`, real first, `N` even. Subtypes: 0 int, 1 uint (any component width), 2 float (component 16 to 16384, IEEE), 3 bfloat (component 16), 4 micro float (component 4, or 8 with flags 0 to 2 as in 4.1); 5 to 15 reserved. Each float component obeys the canonical NaN rule. The existing complex tags map by the component width (Section 5).

### 4.3 Text (domain 2)

`K` is the number of **code units**, `N` the unit width; flags are 0. A text payload is valid only when well formed, so a string has one encoding.

| Sub | Name | `N` | Rules |
| :-: | :--- | :-: | :--- |
| 0 | utf8 (`str`, `str8`) | 8 | shortest form, no surrogate, nothing above U+10FFFF |
| 1 | utf16 (`str16`) | 16 | every high surrogate followed by a low one, no lone low |
| 2 | utf32 (`str32`) | 32 | Unicode scalar values |
| 3 | cstr | 8 | utf8, `K >= 1`, last unit 0, no other 0 |
| 4 | bstr | 8 | any bytes |
| 5 | ascii seven | 7 | any pattern (packed seven bit units) |
| 6 to 15 | reserved | | |

Normalization (NFC) is not part of the container: two strings that differ in normalization are two values. The empty string is `K = 0`.

### 4.4 Pixel, video, audio (domains 3 and 4)

Dense arrays of `N` bit samples. Flags (D6):

* Pixel subtype: 0 gray, 1 indexed, 2 packed RGB, 3 XRGB, 4 ARGB or RGBA, 5 CMY, 6 CMYK, 7 YUV or YCbCr, 8 float RGBA; others reserved. Flags: bits 1..0 chroma subsampling (0 4:4:4, 1 4:2:2, 2 4:2:0, 3 4:1:1; only subtype 7), bit 2 premultiplied alpha (subtypes 4 and 8), bit 3 reversed channel order (BGR; not subtypes 0, 1, 7), bit 4 reserved 0.
* Audio subtype: 0 LPCM integer, 1 float PCM (`N` 16, 32, 64), 2 mu-law (`N = 8`), 3 A-law (`N = 8`), 4 spectral bin, 5 MIDI, 6 OSC, 7 codec frame (`N = 8`). Flags: bits 2..0 channel layout (0 mono, 1 stereo, 2 three, 3 four, 4 5.1, 5 7.1; 6 and 7 refused), bit 3 unsigned samples (LPCM only), bit 4 reserved 0.

Chroma subsampled video (4:2:0) is stored as planar runs of one segment per plane or as a tensor of planes; the element is one sample of one plane, not an interleaved pixel.

### 4.5 Extension domains (8 to 63)

Mode 0 only. Domains 8 to 31 have an exact `N` and flags 0 per subtype:

| Domain | Name | Subtype: `N` |
| :-: | :--- | :--- |
| 8 | timestamp | 0: int64 nanoseconds since 1970 UTC, 64; 1: int64 seconds, 64 |
| 9 | duration | 0: int64 nanoseconds, 64 |
| 10 | uuid | 0: 128 |
| 11 | network address | 0: IPv4 32; 1: IPv6 128; 2: MAC 48 |
| 12 | OS handle | 0: 64, process local, refused unless `allow_local_addresses` |
| 13 | bitset | 0: 1 (K bits) |
| 16 | digest | 0: SHA-256 256; 1: SHA-512 512; 2: SHA-384 384; 3: SHA3-256 256 |
| 17 | public key | 0: Ed25519 256; 1: X25519 256 |
| 18 | secret key | 0, 1: 256; refused unless `allow_secret_domain` (set only for the inner decode of an encrypted wrapper) |
| 19 | elliptic curve point | 0: P-256 compressed 264; 1: P-256 uncompressed 520; 2: Edwards 256 |
| 20 | quaternion | 0: float32 x4, 128; 1: float64 x4, 256 |
| 21 | interval | 0: int64 pair 128; 1: uint64 pair 128; 2: float64 pair 128 |
| 22 | signature | 0: Ed25519 512 |
| 24 | graph edge | 0: two uint32 64; 1: two uint64 128 |
| 25 | tree node | 0: parent uint32 32 |
| 26 | bytecode | 0: byte 8; 1: halfword 16; 2: word 32; 3: unified 64-bit VBF/DCVBF word 64 |
| 27 | closure reference | 0: content hash of the function 256 |
| 28 | pattern | 0: utf8 source units 8 |
| 14, 15, 23, 29, 30, 31 | reserved | refused |

Domains 32 to 63 are application domains: any subtype, any flags, `N >= 1`, accepted only when the profile sets `allow_user_domains` (the untrusted class does not). The element rules of extension domains are the header rules only; payload meaning belongs to the owner of the domain.

## 5. Cross reference: every Vetra dtype has a container code

The tag column is the language's tag byte and is **not changed**; the container code is `(domain, subtype, N, flags)`. A tag with a width nibble `n` has the byte width `2^n` for the `tag0` rows.

| Dtype (tag) | Container code | Note |
| :--- | :--- | :--- |
| `void` `0x00` | (0, 10, 0, 0), K = 1 | unit |
| `never` `0x10`, `any` `0x20` | none | not storable; an `any` is stored as a variant struct (tag, value) |
| `bool` `0x30` | (0, 0, 1, 0) | the 1 byte ABI form is a memory layout only |
| `int8` .. `int1k` `0x40`..`0x47` | (0, 2, 8 .. 1024, 0) | width `8 * 2^n` |
| `int4` `0x48`, `int2k` `0x49`, `int4k` `0x4A`, `int8k` `0x4B` | (0, 2, 4 / 2048 / 4096 / 8192, 0) | |
| `uint8` .. `uint1k` `0x50`..`0x57` | (0, 3, 8 .. 1024, 0) | |
| `uint4` `0x58`, `uint2k` `0x59`, `uint4k` `0x5A`, `uint8k` `0x5B`, `uint16k` `0x5C` | (0, 3, 4 / 2048 / 4096 / 8192 / 16384, 0) | |
| `float16` .. `float1k` `0x61`..`0x67` | (0, 4, 16 .. 1024, 0) | IEEE binary16 to binary1024 |
| `float4-2e1m` `0x68`, `float8-3e4m` `0x69`, `float8-4e3m` `0x6A` | (0, 6, 4 / 8 / 8, 0 / 0 / 1) | micro float; E5M2 is flags 2 and has no tag yet |
| `float2k` `0x6B` .. `float16k` `0x6E` | (0, 4, 2048 .. 16384, 0) | |
| (bfloat16: no tag) | (0, 5, 16, 0) | **gap G1**: the language has no bfloat16 dtype tag; the container has the code, the dtype conventions must assign one |
| `char8` `0x70`, `char16` `0x71`, `char32` `0x72` | (0, 9, 8 / 16 / 32, 0) | |
| `byte` `0x80` .. `byte1k` `0x87`, `byte4` `0x88` | (0, 1, 8 .. 1024 / 4, 0) | |
| `str` / `str8` `0x90`, `str16` `0x91`, `str32` `0x92` | (2, 0 / 1 / 2, 8 / 16 / 32, 0) | `K` code units |
| `cstr` `0x98`, `bstr` `0x99` | (2, 3 / 4, 8, 0) | |
| `cmplx-float8` .. `cmplx-float1k` `0xA0`..`0xA7` | (1, 2, 2 * (8 .. 1024), 0) | width in the tag = component width |
| `cmplx-int8` .. `cmplx-int64` `0xA8`..`0xAB` | (1, 0, 2 * (8 .. 64), 0) | |
| `cmplx-uint8` .. `cmplx-uint64` `0xAC`..`0xAF` | (1, 1, 2 * (8 .. 64), 0) | |
| `$frac(T)` `0xB_` (`0xB3` for `uint64`; nibble = width variant of `T`) | (0, 7, 2W + 1, 0), `W` = width of `T` | AoS element `[sign][num][denom]`; the SoA form of `$vmem` is an in memory layout |
| `$decimal(E, M)` `0xC_` | (0, 8, 1 + 4(E + M), E - 1) | block `0xC_` as the owner decision; the container code is independent of the tag block |
| `$list`, `$stack`, `$dict`, other container bytes | struct (5, 0 to 3) or tensor (6) | containers are not dtypes; storage chooses struct for heterogeneous, tensor or a scalar run for homogeneous contents |

Nothing in the table changes a tag, a width nibble or a memory layout.

## 6. Composite domains

### 6.1 Struct (domain 5)

A struct segment has `K` records of `N` bits; the body of a record is a sequence of **complete child segments** (a child may itself be a chunk chain or a sealed value). `N` is the body size in bits, so skipping a struct is still one multiply-add. Flags are 0. Subtypes (D7):

* **0 sequential** (compact): children back to back until exactly `N` bits are used; the number of fields is implied.
* **1 indexed** (random access without parsing earlier fields): `[F: uint32][offset: F * uint32]` then the children. Offsets are bytes from the body start; the first child is at `align8(4 + 4F)`, each next child at `align8(end of the previous child)`; the bits between are zero; the last child ends exactly at `N`. `F = 0` is a body of 32 bits. The body is byte aligned (`start` and `N` multiples of 8). Integers follow the `little` bit.
* **2 map**: an even number of children, key then value; keys are **strictly increasing** in the bit by bit order of their segment bits (a shorter prefix sorts first); duplicates are refused. This is what makes a map canonical.
* **3 variant**: exactly two children, a uint scalar segment (`K = 1`, `N` at most 32) as the case tag, then the value.

A record body larger than `2^24 - 1` bits does not exist: put large fields in separate segments and reference them by an address (6.5). At most `max_children` children per record; nesting is bounded by `max_depth`.

### 6.2 Fields in a body

Multi byte integer fields (indexed offsets, tensor descriptor, address fields) are big endian when `little = 0` and little endian when `little = 1`, at any bit position.

### 6.3 Homogeneous bulk data: header factoring

An image, an audio track or a weight matrix is one scalar, pixel or audio segment with `K` = the element count. The 8 byte fixed part replaces a 32 bit header per element (a saving of 100 to 400 percent of the raw size for small elements): 1080p RGB888 costs `3 * 2073600` bytes plus 8 bytes plus `B`. The dimensions go in a tensor descriptor (6.4) or in a metadata struct.

Similarly, VBF/DCVBF bulk pools—`CNST`/`DATA` constant and data runs, `INOD`/`ELNK` DAG arrays (stored as domain 26 subtype 3 `N = 64` unified 64-bit VBF/DCVBF word runs), and `RTX1`/`RTX2` text runs—factor their segment header once across the entire run and compose directly with `compressed = 1` (Section 4.1.1), `encrypted = 1`, and `sealed = 1` (Section 11) wrappers.

### 6.4 Tensor (domain 6)

A tensor segment has `K = 1` and `N` = the body bits. Subtypes: 0 dense, 1 strided. Flags bit 0: 0 row major (last axis fastest), 1 column major; other flag bits 0. The body, in order (D8):

| Field | Size | Rule |
| :--- | :-: | :--- |
| rank | uint16 | 1 to `max_rank` |
| dims | rank * uint64 | each at most `max_count`; the product without overflow at most `max_count` |
| strides | rank * uint64 | subtype 1 only; element counts, each at least 1 |
| padding | zero bits | up to the segment alignment of the element segment |
| element segment | one segment | domain 0, 1, 3, 4 or 8 to 63 (never text, struct, tensor, address); not `continued`; its header is the single element header shared by all elements; it ends exactly at the body end |

Rules: subtype 0 needs `K` of the element segment = product of the dims (0 when a dim is 0); subtype 1 needs `K >= 1 + sum((dim - 1) * stride)` (and `K = 0` when a dim is 0); the `dim` hint of the tensor header and of the element header is `min(rank, 4)`. The element segment may be any size up to `max_payload_bits`; it is exempt from the chunk bound of 6.6 (a tensor is never chunked), so a weight matrix of many gigabytes is one segment in the storage class.

### 6.5 Address (domain 7)

Records of fixed width. Lengths are in bytes and at most `max_payload_bits / 8`. Flags bit 0: the target is itself a container. Subtypes (D9):

| Sub | Name | Record (`N`) | Resolution |
| :-: | :--- | :--- | :--- |
| 0 | absolute fat pointer | `[base: uint64][length: uint64]` (128) | a process address; refused unless `allow_local_addresses`, never valid in storage or on the wire |
| 1 | relative | `[offset: int64][length: uint64]` (128) | target = byte position of the segment start + offset; the target range must lie inside the buffer the segment was decoded from (`ERR_VALUE_CONTAINER_BAD_ADDRESS` otherwise); the segment starts on a byte |
| 2 | content hash | `[algorithm: 8][digest][length: uint64]`, algorithm 1 SHA-256 (328), 2 SHA-512 (584) | resolved by a content store; the digest is the identity, so the reference is verifiable |
| 3 | store reference | `[store id: uint64][offset: uint64][length: uint64]` (192) | resolved by the store that owns the id |

### 6.6 Chunking of long values

Any dense segment (domains 0 to 4, 8 to 63) holds at most `chunk_limit_bits` payload bits (class constants in 10.1). A longer value is a **chunk chain** (D10, the PDF's zero length terminated stream is replaced by the `continued` bit so that no segment ever has `K = 0` in the middle of a value):

* every segment of the chain has the same domain, subtype, flags, `N` and `run_meta` except `continued` (and `sealed`, which is on the first segment only);
* every non final segment has `continued = 1` and exactly `C = floor(chunk_limit_bits / N)` elements; the final segment has `continued = 0` and `1 <= K <= C`;
* a value whose payload fits in `chunk_limit_bits` is a single segment (so the chain form of a short value is non canonical); `N` itself is at most `chunk_limit_bits`;
* the logical element count is the sum of the `K` fields; an element never straddles two segments.

## 7. Profiles

A **profile** is a layout (7.1) and a limit class (10.1). Decoders take the profile as an argument; a segment whose `align` or `little` bit differs from the layout is `ERR_VALUE_CONTAINER_BAD_RUN_META`.

### 7.1 Layouts

| Layout | `align` | `little` | Use | Random access |
| :--- | :-: | :-: | :--- | :--- |
| packed (bit packed storage) | 0 | 0 | densest archival, embedded sensors, bit streams | element `i` at `data_start + i * N` |
| bytes (byte aligned wire) | 1 | 0 | network RPC, IPC, pipes, the canonical form for identity (Section 8) | same |
| mapped (word aligned, mmap) | 2 to 4 (writer default 3) | 1 | databases, model weights, media containers read in place | same; payload 8 byte aligned (mode 3) or 64 byte aligned (mode 4) so scalar loads and SIMD never cross a word |

**Element byte order** (D11): in a layout with `little = 1` an element whose `N` is a multiple of 8 is stored as `N / 8` little endian bytes; every other element (bools, nibbles, seven bit characters, 12 bit samples) is stored most significant bit first, bit after bit, in every layout. So the flag never changes the bits of a bool or nibble array and a little endian machine can load `uint16`, `uint32`, `float32` runs from a mapped file in place.

The layout of a file or stream: a 16 byte preamble `[magic: 4][version: 2][flags: 2][index offset: 8]` is defined by each owner format; the container itself needs only segments, one after another, ended by an end marker. A root index is a map struct from key to address (relative or content hash) placed at the end.

### 7.2 The fast path for `B <= 64`

Every profile refuses `B > 64`, so `K` always fits `uint64` and is read with at most eight byte loads and no loop over the width: `K = load(start + 64, B)`. For a byte aligned layout `B` is 8, 16, 24, 32, 40, 48, 56 or 64 and `data_start` follows from `B` with one mask. A decoder on a 64 bit machine reads the whole fixed part with one big endian load and extracts `run_meta`, `B`, mode, domain, subtype, flags and `N` by shifts and masks; nothing scans.

## 8. Canonical encoding

Hashes, seals and signatures need exactly one encoding per value. The decoder of this document **accepts a byte string if and only if it is the canonical encoding, for its profile, of what it decodes to**; every deviation is an error, not a quirk. The rules (R1 to R16):

| Rule | Statement | Error |
| :-: | :--- | :--- |
| R1 | `B` is the canonical width of `K` (3.3); `K = 0` is `B = 1` or `8`; `B = 0` only for the end marker | `NON_CANONICAL_ENCODING` |
| R2 | mode 1 iff `N > 65535` | `NON_CANONICAL_ENCODING` |
| R3 | every reserved bit (run_meta 3..0, flags a domain does not define, reserved subtypes) is zero | `RESERVED_BITS_SET`, `BAD_FLAGS`, `BAD_DOMAIN_OR_SUBTYPE` |
| R4 | every padding bit (after `K`, after the payload, after an end marker, in tensor and indexed bodies) is zero; segments start at their alignment | `NON_CANONICAL_ENCODING` |
| R5 | no redundant padding: the padding is exactly the amount the alignment demands, no more | by R4 and the position rules |
| R6 | `align` and `little` equal the profile | `BAD_RUN_META` |
| R7 | NaN is the canonical quiet NaN (4.1) | `INVALID_VALUE` |
| R8 | fractions reduced, positive denominator, zero is `0/1`; decimals normalized (4.1) | `INVALID_VALUE` |
| R9 | text is well formed and shortest form (4.3) | `INVALID_VALUE` |
| R10 | map keys strictly increasing, no duplicates (6.1) | `BAD_STRUCT` |
| R11 | indexed struct offsets are exactly the computed ones | `BAD_STRUCT` |
| R12 | the tensor `dim` hint equals `min(rank, 4)` and the descriptor is exact (6.4) | `BAD_TENSOR` |
| R13 | chunk chains are the forced chains of 6.6; a short value is never chunked | `CHUNK_VIOLATION` |
| R14 | the sealed flag is on the first segment of a value only, and a trailer of exactly 48 bytes follows | `SEAL_MISMATCH`, `CHUNK_VIOLATION` |
| R15 | the buffer holds the value (or the stream up to its end marker) and nothing else; in the packed layout the unused bits of the last byte are zero and the buffer is the shortest one | `TRAILING_DATA`, `NON_CANONICAL_ENCODING` |
| R16 | a nonzero dimension hint outside a tensor and its element segment, `planar` outside domains 3 and 4, a transform flag outside a byte wrapper are refused | `BAD_RUN_META` |

Identity of a value (for hashes, seals, signatures, deduplication) is the SHA-256 of its **bytes layout** form; the packed and mapped layouts are re-encodings (`transcode`, Section 17) and a seal made in a layout covers that layout's bytes (the layout is inside the bytes through `align` and `little`, so two layouts never share a tag).

## 9. Security model

The container is parsed from untrusted bytes, so the **decoder never trusts a length**. The order of the checks (the first failure is returned) is:

1. at least 32 bits remain (`TRUNCATED_INPUT`); read `run_meta` and `B`;
2. reserved `run_meta` bits (`RESERVED_BITS_SET`); `B = 0`: end marker rules; `B > 64` (`COUNT_TOO_WIDE`);
3. `align` and `little` against the profile, segment alignment of the start (`BAD_RUN_META`, `NON_CANONICAL_ENCODING`);
4. at least 64 bits remain; read the value header; mode rule (R2);
5. at least `B` more bits remain; read `K`; canonical width (R1);
6. transform and chunk flags against the domain (R16);
7. domain, subtype, `N`, flags and `K` rules of Section 4 (`BAD_DOMAIN_OR_SUBTYPE`, `BAD_ELEMENT_WIDTH`, `BAD_FLAGS`, `BAD_ADDRESS`);
8. limits: `N <= max_elem_bits`, `K <= max_count`; `K * N` without overflow (`K > (2^64 - 1) / N` is `SIZE_OVERFLOW`); `K * N <= max_payload_bits` (`LIMIT_EXCEEDED`);
9. positions with checked arithmetic; **the payload must lie inside the remaining buffer before anything is allocated or scanned** (`TRUNCATED_INPUT`); the padding is zero (R4);
10. only then the payload value rules (4.1 to 4.3, 6.x) run, in time linear in the bytes already proven present.

No function of the codec allocates from a length that it has not checked against the buffer, indexes outside the buffer, or recurses without a depth counter. A hostile `K` or `N` costs one comparison.

### 9.1 Limits

| Limit | Storage | Network | Untrusted |
| :--- | :-: | :-: | :-: |
| `max_elem_bits` (N) | 16 777 215 | 16 777 215 | 1 048 576 |
| `max_count` (K) | 2^46 | 2^32 | 2^26 |
| `max_payload_bits` (K * N) | 2^46 | 2^32 | 2^26 |
| `chunk_limit_bits` | 2^46 | 2^26 | 2^23 |
| `max_depth` (nesting) | 64 | 32 | 16 |
| `max_rank` (tensor) | 32 | 16 | 8 |
| `max_children` (per record) | 1 048 576 | 65 536 | 4 096 |
| user domains (32 to 63) | allowed | allowed | refused |
| secret key domain, absolute addresses, OS handles | refused (set explicitly) | refused | refused |

`verify_payload = 0` skips only the value rules of 4.x for a trusted, sealed store that has verified the seal; all structural checks stay. The numbers are the reference defaults; a caller may tighten them and may loosen only the storage class.

### 9.2 Errors

`ValueContainerError`, band `E14900..E14929`, registered in `platform/vre/registry/err.vrg`:

| Code | Name |
| :-: | :--- |
| `E14900` | `ERR_VALUE_CONTAINER_TRUNCATED_INPUT` |
| `E14901` | `ERR_VALUE_CONTAINER_RESERVED_BITS_SET` |
| `E14902` | `ERR_VALUE_CONTAINER_COUNT_TOO_WIDE` |
| `E14903` | `ERR_VALUE_CONTAINER_NON_CANONICAL_ENCODING` |
| `E14904` | `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED` |
| `E14905` | `ERR_VALUE_CONTAINER_BAD_DOMAIN_OR_SUBTYPE` |
| `E14906` | `ERR_VALUE_CONTAINER_BAD_ELEMENT_WIDTH` |
| `E14907` | `ERR_VALUE_CONTAINER_BAD_FLAGS` |
| `E14908` | `ERR_VALUE_CONTAINER_BAD_RUN_META` |
| `E14909` | `ERR_VALUE_CONTAINER_INVALID_VALUE` |
| `E14910` | `ERR_VALUE_CONTAINER_SIZE_OVERFLOW` |
| `E14911` | `ERR_VALUE_CONTAINER_BAD_STRUCT` |
| `E14912` | `ERR_VALUE_CONTAINER_BAD_TENSOR` |
| `E14913` | `ERR_VALUE_CONTAINER_BAD_ADDRESS` |
| `E14914` | `ERR_VALUE_CONTAINER_DEPTH_EXCEEDED` |
| `E14915` | `ERR_VALUE_CONTAINER_CHUNK_VIOLATION` |
| `E14916` | `ERR_VALUE_CONTAINER_SEAL_MISMATCH` |
| `E14917` | `ERR_VALUE_CONTAINER_ENVELOPE_INVALID` |
| `E14918` | `ERR_VALUE_CONTAINER_DESTINATION_TOO_SMALL` |
| `E14919` | `ERR_VALUE_CONTAINER_UNSUPPORTED_TRANSFORM` |
| `E14920` | `ERR_VALUE_CONTAINER_TRAILING_DATA` |
| `E14921` | `ERR_VALUE_CONTAINER_UNSUPPORTED_WIDTH` |

## 10. Overflow rules and the decoder state

All offsets, counts and products are unsigned 64 bit. A product is formed only after the check `a <= max / b`; a sum only after `a <= max - b`; `align_up` only on a value below `2^63`. Bit offsets are compared with `8 * length` computed once; `position <= total` is established before `total - position` is used. Recursion (struct, tensor, chunk chain) carries a depth that is compared with `max_depth` first, and every child is verified once, so the total work is linear in the input.

## 11. Envelope: seal and encryption for transfer

> Add-only note: the envelope is implemented in its own module `vetra/std/core/value_container/sealed` (facade with `$export`, tests in `tests/stdlib/value_container/sealed`), so the core `value_container` facade has no crypto import and needs no `cr` root; the function names and the format are unchanged. The shape check of the seal trailer (Section 11.1, R14) stays in the core verifier because it needs no key.

Both operations need an aligned layout (bytes or mapped). The primitives are the existing Vetra libraries `std/crypto/primitives` (HMAC-SHA-256 in `hash_hmac`, ChaCha20-Poly1305 in `cipher_chacha_aead`) reached through the facades of `std/crypto/core` and `std/crypto/primitives`.

**Keys and nonces** (D12): a key is never inside a container. A segment carries a 16 byte **key reference** (an identifier the receiver resolves in its key store, for example the truncated hash of the key id); the 32 byte key is fetched by the caller and passed in. A nonce is chosen by the caller (12 bytes: a 32 bit sender id and a 64 bit counter, never reused with a key; no random nonce generation in the codec) and is carried in the wrapper because it is public.

### 11.1 Seal (integrity and origin)

The `sealed` flag of the first segment of a value is set and the value is followed by the **seal trailer**: a byte scalar segment with `K = 48`, no flags, payload `[key reference: 16][tag: 32]`. With the seal key `sk = HMAC-SHA-256(key, "value-seal-v1" || key reference)`, `tag = HMAC-SHA-256(sk, bytes of the value from its first header byte to the end of its last segment, sealed flag set)`. A check recomputes `tag` and compares in constant time (`hmac_verify_ct`). The derivation separates seals from every other use of the key; the key reference is bound by the derivation, so changing it fails the check. The decoder's structural check (shape of the trailer) is independent of the key; the tag check needs the key. Sealing a value that is already sealed is refused. A value inside a struct may be sealed; the trailer is then its sibling child.

### 11.2 Encryption (confidentiality and integrity)

An **encryption wrapper** is a byte scalar segment (`N = 8`, domain 0, subtype 1) with `encrypted = 1` and `K = 44 + L` bytes: `[key reference: 16][nonce: 12][ciphertext: L][tag: 16]`. The plaintext is the complete container bytes of the inner value or values. The cipher is ChaCha20-Poly1305 (RFC 8439); the associated data is **every byte from the first header byte of the wrapper to the end of the nonce** (fixed part, `K`, padding, key reference, nonce), so any change to the header, the length, the key reference or the nonce fails the tag. The tag is verified before any plaintext byte is released; on failure the output is wiped. Decoding the plaintext is a separate call with the limits of the receiver; the secret key domain stays refused unless the receiver sets `allow_secret_domain` for that inner decode. A wrapper can itself be sealed (seal the ciphertext) or be a child of a struct.

### 11.3 Performance and security together

The fixed part, the count and the payload offsets of a wrapper are readable without the key, so a router can skip, count and forward an encrypted segment in `O(1)`. Decryption cost is the cipher's `O(L)`; the container adds no copy (the plaintext is produced into the caller's buffer) and no second pass except the verification walk of Section 9, which runs once on the plaintext. A mapped, sealed file is verified once by its seal and then read in place with `verify_payload = 0`.

## 12. Complexity

* Header decode, `K`, `data_start`, element address, segment skip: `O(1)` for a bounded `B` (at most 64 by every profile), a constant number of operations independent of `K`, `N` and the payload size.
* Verification of a value: `O(size)`, one pass; a trusted sealed store may skip the value rules and keep `O(1)` per segment.
* Encoding: `O(size)`; a single bulk copy for payloads already in the profile bit order.
* Honest limits: this is `O(1)` *given bounded `B`*, not for arbitrarily wide counts (those are refused); skipping a chunk chain is `O(number of chunks)`; a struct field of the sequential subtype is found in `O(fields before it)` (use the indexed subtype for `O(1)`); reading element `i` of a bit packed run with `N` not a multiple of 8 is a shift and mask, not a single load.

## 13. Reference codec

`vetra/std/core/value_container` (import `$import: $sc::value_container::base;`, compile with `--root sc=<std/core>` only; the envelope module also needs `--root cr=<std/crypto>`):

| Part | Content |
| :--- | :--- |
| `errors` | the registered status constants and `value_container_error_name` |
| `bitstream` | MSB first field reads and writes, byte loads and stores |
| `limits` | `ValueLimits`, `value_container_limits_make(layout, klass, &lim)` |
| `count` | alignment modes, canonical `B`, `K` read and write |
| `header` | `ContainerHeader`, strict `header_decode`, `header_encode`, `header_layout`, domain rules |
| `element` | element patterns and the byte order rule |
| `scalar`, `text` | value rules of Sections 4.1 to 4.3 |
| `address`, `tensor`, `struct` | Sections 6.1 to 6.5; `struct` also holds the recursive `verify_segment`, `verify_chain`, `verify_value` |
| `canonical` | `encode_elements`, `encode_payload`, `encode_chunked`, `encode_end`, `decode_value`, `canonical_check` |
| `envelope` (module `value_container_sealed`, not the core facade) | `seal_value`, `seal_check`, `seal_key_reference`, `envelope_encrypt`, `envelope_decrypt` |

Interfaces and status of every section: `value_container/INTERFACES.md` and `value_container/GAPS.md`.

## 14. Worked bytes

All from the test vectors (hex, bytes layout unless stated).

| Value | Bytes |
| :--- | :--- |
| `uint16` `[1, 2, 3]` | `20000008 03000010 03 000100020003` (run_meta `0x2000`, `B = 8`; subtype 3, `N = 16`; `K = 3`) |
| same, packed | `00000002 03000010 c00040008000c0` (`B = 2`, `K = 3` is the two bits `11`, then the payload bit after bit) |
| `uint32` `[1, 0xDEADBEEF]`, mapped | `68000008 03000020 02 00000000000000 01000000 efbeadde` (run_meta `0x6800`: align 3, little; payload at bit 128) |
| `bool` x 5 `[1,0,1,1,0]` | `20000008 00000001 05 b0` |
| `float32` canonical NaN and infinity | `... 04000020 05 3f800000 7fc00000 80000000 7f800000 ff800000` |
| fraction `3/4` (`N = 17`) | `... 07000011 04 018200 ...` (`sign 0, num 0x03, denom 0x04`) |
| utf8 "héllo" | `20000008 20000008 06 68c3a96c6c6f` |
| struct (uint8 7, utf8 "ok") | `20000008 500000a8 01` then the two child segments |
| chunk chain, 5 bytes, limit 32 bits | `20100008 01000008 04 01020304` `20000008 01000008 01 05` |

## 15. Inventory of storage artifacts

Rule (D13): **an existing binary format with its own sections, hashes and readers keeps its bytes**; the container wraps it for storage and transfer (a byte scalar run, a content hash address, a seal or an encryption wrapper). A format the project owns and that has no external reader is **replaced** by container segments. An **adapter** converts between an external standard format and native container values; the external format stays when other tools must read it. Priority: P0 = needed for distributed computing and the first storage wiring, P1 = next, P2 = later, P3 = on demand.

| Artifact (source document) | Mapping | Keeps its format? | Why | Priority |
| :--- | :--- | :--- | :--- | :-: |
| `.vbf` module image and its sections (`platform/vbf`) | wrap: sections as chunked byte segments, section table as an indexed struct of addresses, whole file sealed | yes | own section table, canonical form, hashes and seal binding (VBF 3, 9, 10) are defined and read by the loader, linker and verifier | P0 |
| VBF segments on the network (swarm fabric, distributed compute) | replace framing: each segment is a container value, large ones chunk chains, optionally an encryption wrapper | framing only (built: `platform/vbf/transport`, `docs/platform/vbf/28`) | transfer needs one parser with limits and one seal | P0 |
| `.dcvbf` recovery container (`platform/dcvbf`) | wrap as byte run, encrypted wrapper when the recovery sections are encrypted | yes | own recovery sections and key wrapping | P1 |
| `.vmar` bytecode image (`platform/vvm/2`) | wrap for transfer and cache | yes | own loader format | P2 |
| seal files, `.vseal` / `.vsig`, seal trailers (`platform/seal`) | not wrapped as values; the container has its own seal (Section 11) | yes | their trust model (certificate chains, PE sections) is separate | P3 |
| `err.vrg` error registry (`platform/vre/registry`) | wrap as byte run with a content hash address for distribution | yes | memory mapped, index sorted by code, reader protocol of `vre` 10 | P3 |
| `.vgr` graph and tree files (`std/graphs`) | wrap; the dtype tag bytes inside stay | yes | sections, FNV checks, entropy stage, decoded in place | P2 |
| `.vckpt` checkpoint bundles (debug and checkpoint CLI) | adapter: a map struct of slots (tensors, scalars), encryption wrapper for the hot slot | bundle bytes stay for cold transfer | already AEAD encrypted; the container is the in-slot value format | P1 |
| `.vpkg` package archives, manifests, lock files (`platform/vdk/6`) | wrap archive as byte run | yes | text manifests and archives are read by the package manager | P3 |
| `$vmem` tiers: `$tier4_zram` pages, `$tier5_storage` quantized streams (`engines/vmem-compressed-succinct-store-note`) | replace payload: persistent streams are tensor segments in the mapped layout (64 byte aligned); cold pages are compressed byte wrappers | no | persistent form is owned by the engine; in memory SoA streams stay as they are | P1 |
| `$vmem` SoA streams of `$frac` and complex | in memory unchanged; storage as fraction and complex elements (AoS) or planar runs | in memory yes | owner decision 2 | P1 |
| database pages and rows (`std/db`, embedded store of `engines/database-engine`) | replace payload: columns as dense runs, rows as struct, pages as byte runs with a seal | no | engine owned | P1 |
| SQLite, shelve and dbm files (`std/file/sqlite_hdf_five_binary`) | adapter: values to and from native values | yes | external file formats | P3 |
| compression frames: VLZ, zstd, lz4, deflate, snappy, xz, bzip2 (`std/core/compress`) | compressed wrapper (4.1.1) carries the frame | yes | standard frames with external decoders | P2 |
| cache entries and AI model state caches (`std/cache`, `conventions/caching-and-model-state-cache-conventions`) | replace payload: entry = map struct (key, value, metadata), tensors as tensor segments | no | engine owned | P1 |
| archives `.zip`, `.tar` (`std/file/archive_bundle`) | wrap as byte run only | yes | external standards | P3 |
| JSON and JSONL (`std/file/json_jsonl`) | adapter: JSON value to map, struct and scalar segments | yes | interchange text | P2 |
| CSV, TSV, XML, HTML, YAML, TOML, INI, Markdown, PDF, DOCX, Excel (`std/file/*`) | adapter on demand; the parsed result may be stored natively | yes | external standards | P3 |
| Parquet and Arrow (`std/file/parquet_arrow`), HDF5 datasets | adapter: columns and datasets to dense runs and tensors | yes | external standards | P2 |
| images, audio, video containers (`std/file/media_formats`) | adapter: decoded pixels and samples to domains 3 and 4 | yes | external codecs | P2 |
| model files: safetensors, GGUF, ONNX (`std/file/model_formats`) | adapter; native weights as tensor segments in the mapped layout | yes | interchange formats | P1 |
| training checkpoints and optimizer state (`std/ml_dl`) | replace payload: map struct of tensors | no | owned | P1 |
| lakehouse tables, object store, geospatial formats, notebook cells, external store formats (`std/file/*`) | adapter on demand | yes | external standards | P3 |
| time series and vector index stores (`std/db/time_series`, `std/db/vector_index`) | replace payload: timestamps and values as dense runs, vectors as tensors | no | owned | P2 |
| exchange between compiler parts: syntax and IR dumps, build manifests | replace framing | framing only | internal | P1 |
| profiler and debugger traces (`std/devtools`) | adapter | export text stays | tool formats | P3 |
| in memory dtypes, `$list`, `$stack`, strings, `$tree` and every layout of the language conventions | **not touched** | yes | owner decision 2 | n/a |

The scan covers the documents named; artifacts that appear later follow the same rule. No separate distributed file system format exists in this repository; a file system built on the container would be a P1 row of the same shape.

## 16. Decisions recorded

| Id | Decision |
| :-: | :--- |
| D1 | `run_meta` assignment: align 3, planar 1, little 1, dim 3, sealed, encrypted, compressed, continued, 4 reserved |
| D2 | canonical `B`: minimal bit length (packed), rounded to bytes (aligned); empty value is `B = 1 or 8, K = 0`; `B = 0` only the end marker; every profile refuses `B > 64` |
| D3 | 56 extension domains: 8 to 31 defined with exact `N` per subtype, 32 to 63 application domains, six reserved |
| D4 | 16 scalar subtypes, 11 assigned (bool, byte, int, uint, float, bfloat, micro float, fraction, decimal, char, void), 5 reserved; the 128 bit and wider IEEE floats and 2048 to 16384 bit ints are `N` values, not subtypes |
| D5 | canonical NaN; NaN payloads are not preserved |
| D6 | pixel and audio flag meanings |
| D7 | struct subtypes: sequential, indexed, map (sorted keys), variant |
| D8 | tensor descriptor (rank, dims, strides, shared element segment) |
| D9 | address subtypes: absolute, relative, content hash, store reference |
| D10 | chunking by the `continued` bit and forced chunk size; no zero length terminator |
| D11 | element byte order: little endian bytes when `little` and `N` is a multiple of 8, otherwise MSB first bits |
| D12 | seal = HMAC-SHA-256 trailer with a derived key; encryption = ChaCha20-Poly1305 wrapper; keys by reference, nonces by the caller |
| D13 | existing binary formats keep their bytes; the container wraps them |

## 17. Not built, and open

* Domains 3 to 4 element rules beyond the header rules; extension domain payload semantics.
* The compressed wrapper is defined (4.1.1) but not wired to the codecs; `transcode` between layouts is not built (decode then encode does it).
* Sparse tensor subtypes (coordinate, row compressed) are not defined; subtypes 0 and 1 only.
* The seal is HMAC (shared key); a public key signature trailer (Ed25519, `std/crypto`) is a second trailer kind, not built.
* A dtype tag for bfloat16 (G1) and the exact `0xC_` block of `$decimal` are open in the dtype conventions.
* Rigorous differential tests against a second implementation, fuzzing and performance measurement are for the final pass; the current tests are the targeted vectors in `vetra/tests/stdlib/value_container` (bit exact vectors, 87 rejection cases, hostile lengths, bit flip mutation, seal and encryption with independently computed HMAC and ChaCha20-Poly1305 values).

## 18. Platform storage adapters (built)

The platform side of the inventory in Section 15 is adopted by `vetra/platform/storage_container` (facade `$ps::storage_container`, tests `vetra/tests/platform/storage_container`, status and gaps in its `GAPS.md`). Each adapter value is one sequential record in the bytes layout, `[tag uint][version uint][fields]`, whose tag names the artifact, so a record of one artifact is never read as another. A format with its own sections, hashes and reader keeps its bytes (D13) and is validated by its own reader on write and on read; in memory typed values are not touched. The package is separate from the std and vvm packages it serves because the container facade imports the crypto envelope: a package that imported it would force the crypto root on every consumer.

| Artifact | Adapter | What is stored |
| :--- | :--- | :--- |
| `.vgr` | `vgr_profile` | the file bytes (checked with `vgr_view_open`), readable beside native files through `storage_vgr_open_any`; node value columns of the dtype tags `0x4_`, `0x5_`, `0x6_`, `0x80` as dense runs |
| compression frames | `vmem_tiers` | codec, raw length and the frame bytes, checked with `cmp_frame_read` |
| `$vmem` cold tiers | `vmem_tiers` | page records for tiers 4 and 5 (extent, version, bytes); persistent quantized streams as dense uint or int runs |
| `.vckpt`, process snapshots, platform state files | `bundle` | named slots (scalar, bytes, text, tensor bytes) with a declared count; the hot slot is wrapped by the encryption wrapper of Section 11.2 |
| `err.vrg` | `registry_export` | the file bytes, their SHA-256 and a `vrg_verify` check on both sides |
| FS layer entries (std/core/fs, custom FS) | `fs_object` | kind (object, token, value), name, mode, mtime, payload; a value payload must be a canonical container value |

Not built: the column codec id inside a `.vgr` section table (it would change the `.vgr` format), fraction and complex stream storage, the checkpoint zone and the sfs engine, and the VBF, std/file, std/db, std/cache and std/net rows, which belong to other owners.
