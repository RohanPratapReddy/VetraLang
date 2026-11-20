# VETRA BYTE DTYPE (`$byte($_width)`) & OPERATIONS SPECIFICATION

- **Source Conventions & References:** [`datatypes,buffers,registers-and-containers.md`](datatypes,buffers,registers-and-containers.md), [`struct,classes-and-functions.md`](struct,classes-and-functions.md), [`oop-and-meta-programming.md`](oop-and-meta-programming.md), [`constants,notations-and-operators.md`](constants,notations-and-operators.md), [`vetra-dtypes.md`](../../.dmp/.fmt/vetra-dtypes.md), [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)
- **NOTE (purpose):** This convention defines Vetra's non-atomic elementary `byte` (`0x8`) type in canonical `$struct` + `$impl` + `$cls` form and catalogs its complete non-arithmetic raw-octet, nibble, bitwise, shift/rotate, endianness, hardware-intrinsic, ASCII/hex/base64, and constant-time security operation surface.
- **NOTE (semantic separation from `uint*`):** Although `byte` shares an `8`-bit (`uint8`) storage representation, **`byte` is explicitly non-arithmetic**: implicit `+`, `-`, `*`, `/` are **forbidden** on `byte` values to eliminate accidental arithmetic or numeric promotion on raw wire protocols, compressed streams, MMIO registers, and cryptographic keys (analogous to C++ `std::byte`). Arithmetic requires an explicit `to_uint()` / `to_u8()` conversion.

---

## 1. Canonical `$struct: $byte($_width)`, DCVBF Encoding & `$cls: $byte` Composition

### 1.1 Struct Layout, Inherent `$impl` & Class Composition

Per [`struct,classes-and-functions.md`](struct,classes-and-functions.md) (Sections 2.5 & 4) and [`oop-and-meta-programming.md`](oop-and-meta-programming.md) (`R3-1`), all methods use implicit `$cslf` with no explicit `self` receiver:

```vetra
$struct: $byte($_width = uint8) {
    $_width raw;
}

$impl: $byte {
    # All raw-octet, nibble, bitwise, shift/rotate, endian, hardware intrinsic,
    # ASCII/hex/base64, and constant-time security methods (Sections 2–7).
    # Receiver rule (R3-1): no explicit `self` parameter; instance is `$cslf`.
    # In-place `*_` methods return `-> &$cslf`; value methods return `-> $byte($_width)`.

    $mtd: to_u8() -> uint8              { $ret $transmute[uint8]($cslf.raw); }
    $mtd: low_nibble() -> byte4         { $ret $byte[uint4]($cslf.raw & 0x0F); }
    $mtd: high_nibble() -> byte4        { $ret $byte[uint4](($cslf.raw >&s 4) & 0x0F); }
    $mtd: ct_eq(other: $byte) -> bool   { $ret $const_time(($cslf.raw ^ other.raw) == 0); }

    $static $fn: "from_u8"(val: uint8) -> $byte(uint8) { $ret $byte(val); }
    $operator: "&"(other: $byte) -> $byte($_width) { $ret $byte($cslf.raw & other.raw); }
    $operator: "^"(other: $byte) -> $byte($_width) { $ret $byte($cslf.raw ^ other.raw); }
}

$cls: $byte(*args, **kwargs) {
    $struct: $byte($_width);
    $impl:   $byte;
}
```

### 1.2 Width Variants & DCVBF 1-Byte Tags

| Variant | DCVBF 1-Byte Tag (`vetra-dtypes.md`) | Width | Primary Role |
| :--- | :---: | :---: | :--- |
| `byte` *(canonical)* | `0x80` (`MSB=0x8, tag0=0b000`) | `8`-bit (1 B) | Standard non-arithmetic raw octet (`uint8` storage) |
| `byte16` | `0x81` (`MSB=0x8, tag0=0b001`) | `16`-bit (2 B) | 2-byte opaque block / wire word |
| `byte32` | `0x82` (`MSB=0x8, tag0=0b010`) | `32`-bit (4 B) | 4-byte opaque block / CRC/word |
| `byte64` | `0x83` (`MSB=0x8, tag0=0b011`) | `64`-bit (8 B) | 8-byte opaque block / SIMD word (`uint64` packed bits) |
| `byte128` | `0x84` (`MSB=0x8, tag0=0b100`) | `128`-bit (16 B) | 16-byte block (UUID / AES block / SSE lane) |
| `byte256` | `0x85` (`MSB=0x8, tag0=0b101`) | `256`-bit (32 B) | 32-byte block (SHA-256 digest / AVX2 lane) |
| `byte512` | `0x86` (`MSB=0x8, tag0=0b110`) | `512`-bit (64 B) | 64-byte cache-line / AVX-512 block |
| `byte1k` | `0x87` (`MSB=0x8, tag0=0b111`) | `1024`-bit (128 B) | 128-byte wide hardware/crypto block |
| `byte4` *(special)* | `0x88` (`MSB=0x8, tag1=0b1000`) | `4`-bit (nibble) | Sub-byte nibble (packed 2-per-byte in `Arr`/`$vmem`) |

- **`$vmem` Compression & `HybridStore` Rules:** Plain `byte` arrays compress natively via frequency-ranked byte/nibble IDs, RLE bitmasks, and SIMD `memmem` scanning ([`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md)). **`$secret`-tagged `byte` buffers** (`$secret` keys/nonces in `$tier1_secure_sram`) are strictly **excluded** from compression and `Origin ± Delta` deduplication (`ERR_VMEM_POLICY_VIOLATION`).

---

## 2. Construction, Explicit Casts & Nibble/Bit Accessors (`$impl: $byte`)

| Category | Methods / Signatures | Semantics |
| :--- | :--- | :--- |
| **Checked / Explicit Casts** | `from_u8(val: uint8) -> $byte`, `to_u8() -> uint8`, `from_i8(val: int8) -> $byte`, `to_i8() -> int8`, `from_uint(val: $_width) -> $byte($_width)`, `to_uint() -> $_width` | Explicit boundary conversion between raw octets and arithmetic integers (no implicit numeric coercion) |
| **Nibble Operations (`byte4`)** | `from_nibbles(high: byte4, low: byte4) -> byte`, `low_nibble() -> byte4`, `high_nibble() -> byte4`, `to_nibbles() -> (byte4, byte4)` | Splits/combines 4-bit nibbles (matching `Arr` sub-byte low-nibble-first / wire order) |
| **Bit Indexing & Mutation** | `test_bit(idx: uint8) -> bool`, `get_bit(idx: uint8) -> uint8`, `set_bit_(idx: uint8) -> &$cslf`, `clear_bit_(idx: uint8) -> &$cslf`, `toggle_bit_(idx: uint8) -> &$cslf` | Bounds-checked single-bit read and in-place mutation (`idx < width_bits`) |

---

## 3. Bitwise Logic, Shifts & Hardware Rotates

| Operation | Methods & Operators | Semantics |
| :--- | :--- | :--- |
| **Logical Bitwise Ops** | `bitand` (`&`), `bitor` (`\|`), `bitxor` (`^`), `bitnot` (`~`) | Pure `COMPUTE` bitwise operations over matching `$byte($_width)` widths |
| **In-Place Bitwise** | `bitand_(other)`, `bitor_(other)`, `bitxor_(other)`, `bitnot_()` | Mutates `$cslf.raw` in place and returns `&$cslf` |
| **Bitwise Shifts** | `shl(bits: uint32)` (`<&s`), `shr(bits: uint32)` (`>&s`), in-place `shl_`, `shr_` | Logical zero-filling left/right shift within width |
| **Hardware Rotates** | `rotl(bits: uint32)` (`<&r`), `rotr(bits: uint32)` (`>&r`), in-place `rotl_`, `rotr_` | Circular bit rotation lowering directly to `ROL`/`ROR` instructions |
| **Buffer-Level Shifts/Rotates** | `<<&s`, `>>&s`, `<<&r`, `>>&r` | Multi-byte stream/register-buffer shift and rotate operators (`$buf` / `$reg` / `byte16`–`byte1k`) |

---

## 4. Bit-Counting & Hardware Intrinsics

| Method | Hardware Lowering | Semantics |
| :--- | :--- | :--- |
| `count_ones()` | `POPCNT` / `VPOPCNTDQ` | Total number of `1` bits |
| `count_zeros()` | `width - popcnt` | Total number of `0` bits |
| `leading_zeros()` | `LZCNT` / `CLZ` | Number of leading `0` bits from MSB |
| `trailing_zeros()` | `TZCNT` / `CTZ` | Number of trailing `0` bits from LSB |
| `leading_ones()` / `trailing_ones()` | `LZCNT(~x)` / `TZCNT(~x)` | Leading or trailing consecutive `1` bits |
| `reverse_bits()` | `RBIT` / bit-permute | Reverses bit order (`bit[i] <-> bit[W - 1 - i]`) |
| `swap_bytes()` | `BSWAP` | Reverses byte order of multi-byte blocks (`byte16`–`byte1k`) |
| `parity()` | `PF` / `popcnt & 1` | Returns `bool` / `1`-bit even parity flag |

---

## 5. Endianness, Wire Serialization & Checksums (`byte16`–`byte1k`)

| Method | Signature / Semantics |
| :--- | :--- |
| `to_le()` / `to_be()` / `from_le()` / `from_be()` | Converts wide byte blocks between host byte order and little/big-endian wire order (zero-cost no-op when host matches target endianness) |
| `to_le_bytes()` / `to_be_bytes()` / `from_le_bytes(&[byte])` / `from_be_bytes(&[byte])` | Decomposes multi-byte blocks into `Arr[byte:N]` or reassembles from byte arrays |
| `as_bytes()` / `as_mut_bytes()` | Zero-copy view of `byte16`–`byte1k` as `&[byte]` / `&mut [byte]` |
| `split_blocks()` / `concat_blocks()` | Splits/combines wide blocks (`byte512` ↔ `8 x byte64`, etc.) |
| `crc32c()` / `xxhash64()` | Hardware-accelerated CRC32C / non-cryptographic checksum over byte slices |

---

## 6. ASCII Classification, Hex & Base64 Encoding

| Category | Methods | Semantics |
| :--- | :--- | :--- |
| **ASCII Predicates** | `is_ascii()`, `is_ascii_alphabetic()`, `is_ascii_digit()`, `is_ascii_hexdigit()`, `is_ascii_alphanumeric()`, `is_ascii_whitespace()`, `is_ascii_control()`, `is_ascii_graphic()` | Inspects `byte` as raw 7-bit ASCII without decoding UTF-8 |
| **ASCII Case** | `to_ascii_uppercase()`, `to_ascii_lowercase()` | Converts ASCII letters `'a'..'z'` / `'A'..'Z'` while leaving other octets untouched |
| **Text Wire Codecs** | `to_hex() -> $own str`, `from_hex(&str) -> Result[$list[byte], HexError]`, `to_base64() -> $own str`, `from_base64(&str) -> Result[$list[byte], Base64Error]` | Lowercase/uppercase hex & RFC 4648 Base64 encoding/decoding |

---

## 7. Constant-Time Security, Zeroization & `$vmem` Slice Operations

| Method | Exec Class | Semantics |
| :--- | :---: | :--- |
| `ct_eq(other)` / `ct_select(cond: bool, a, b)` | `COMPUTE` (`$const_time`) | Constant-time equality and branchless conditional select (zero data-dependent timing/cache side channels) |
| `zeroize_()` | `SYNC-GATE` (`$secret`) | Constant-time wipe (`explicit_bzero` / compiler-barrier wipe) executed automatically on `$drop` for `$secret` buffers |
| `transmute_to[T]()` (`$unsafe`) | `COMPUTE` | Explicitly reinterprets fixed-width byte block into target POD type `T` |
| `as_slice()` / `copy_from_slice_(&[byte])` / `fill_(val: byte)` | `COMPUTE` / `ASYNC` | Zero-copy `$vmem` byte slicing (`b"..."` literals in `$rodata`), fast SIMD `memcpy` / `memset` |



---

## Compressed `$vmem` Bytes (add-only, 2026-11-20)

`byte` arrays use `rank_pack` (aligned 8 or 4 bit, tight), `rle`, `zero` and `chain(rle, rans)`; `byte4` packs two per byte; wide `byte16`..`byte1k` blocks are `codebook` units (up to 64 bytes) or byte-plane chains; `byte` stays non-arithmetic, so no range or sum operation is offered on its compressed forms ([`../platform/vvm/18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) Section 6, frames: [`../platform/vvm/17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md)).
