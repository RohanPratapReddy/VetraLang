# byte_dtype: interfaces

Facade `vpi.vtra`; import `$import: $sc::byte_dtype;`. Level 1 (plus `hash` for xxhash). Prefix `byt_`; status `int64` (0 success, `ERR_BYTE_*`). Alignment of a byte is 1; owned buffers are 8 aligned.

| Part | Exports |
| :--- | :--- |
| `errors` | status, `BYTE_ALIGN`, `BYTE_BUFFER_ALIGN`, DCVBF tags (`BYTE_TAG_*`, 0x80 .. 0x88) |
| `word` | `Byte {uint8 raw}`; casts, nibbles, bit get/set/clear/toggle, and/or/xor/not, shl, shr, rotl, rotr, count/leading/trailing ones and zeros, reverse_bits, swap_bytes, parity, to/from le and be (words of 4, 8, 16, 32, 64 bits as `uint64`), byte array conversions, `byt_ct_eq`, `byt_ct_select` |
| `block` | wide blocks as `&[uint8]` (index 0 most significant): bitwise ops, shl, shr, rotl, rotr, counting, parity, swap, reverse, `byt_blk_ct_eq`, `byt_blk_ct_select`, zeroize, fill, copy |
| `ascii` | `byt_is_ascii*`, `byt_to_ascii_uppercase/lowercase` |
| `codec` | hex and base64 encode and decode, `byt_crc32c`, `byt_xxhash64` (xxh3 64), libc style `byt_memchr memrchr memcmp bcmp memcpy memmove memset memmem` |
