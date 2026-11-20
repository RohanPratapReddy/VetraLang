# byte_dtype: gaps

| Item | Status |
| :--- | :--- |
| casts, nibbles, bit access, bitwise, shifts, rotates, counting, endianness, ASCII, hex, base64, crc32c, xxhash64, constant time select and compare, zeroize, libc byte routines | done |
| wide blocks byte128 .. byte1k | done as slices (bit loops, not word wide) |
| `$struct` / `$impl` / `$cls` composition, `$operator` overloads, widths as a generic `$_width` | blocked: no user operators or generic struct parameter; word functions take `bits` |
| `$byte` literals `b"..."` in `$rodata`, `transmute_to[T]`, `split_blocks`, `concat_blocks`, `as_bytes` views | not built |
| hardware lowering (POPCNT, LZCNT, BSWAP, ROL), SIMD memchr and memmem, `$vmem` compression and `$secret` exclusion | not built; portable loops only |
| `byte4` nibble packing in arrays | nibbles returned as `uint64`; packing blocked on `Arr[uint4:N]` |
| `Result[$list[byte], HexError]` typed returns | status codes instead |

Rigorous tests needed later: every width, shift counts at and beyond the width, malformed hex and base64, constant time checks, overlap for memmove.
