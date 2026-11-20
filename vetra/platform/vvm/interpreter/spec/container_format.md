# The .vmar container

Little endian, deterministic (no clock, path or host data; two builds of the same input are byte identical). Implemented by `container.vtra` (reader, writer, rehash) and, independently, by `tools/assemble.awk`; the layer `tests/platform/vvm/interpreter/container` requires both to agree byte for byte.

## Header (128 bytes)

| Offset | Size | Field |
| --: | --: | :-- |
| 0 | 8 | magic `56 4D 41 52 0D 0A 1A 00` |
| 8 | 2 | `isa_rev` (1; a loader refuses a higher one) |
| 10 | 2 | `profile_mask` (bit 0 integer, 1 object, 2 runtime, 3 floating point) |
| 12 | 4 | `flags`: bit 0 HAS_PROFILE_DATA, 1 SIGNED, 2 HAS_DEBUG, 3 CHECKED_PROFILE, 4 USES_WIDE (bits 5.. undefined) |
| 16 | 4 | `header_size` (128) |
| 20 | 4 | `section_count` (at most 16) |
| 24 | 8 | `file_size` (must equal the file length) |
| 32 | 32 | `code_sha256` over the CODE payload |
| 64 | 32 | `content_sha256`: SHA-256 over header bytes 0..15, header bytes 96..111, then for every section except SIG in table order `kind(u32) size(u64) payload` |
| 96 | 4 + 4 | `entry_fn_id`, reserved (zero) |
| 104 | 8 | `arena_hint` |
| 112 | 16 | zero |

## Section table and sections

At offset 128, `section_count` entries of 32 bytes: `kind u32, flags u32, offset u64, size u64, crc32c u32, align_log2 u16, rsvd u16`. Kinds are strictly ascending, offsets 16-byte aligned (`align_log2` 4 in written files), payloads behind the table and each other, padding zero, `crc32c` is CRC-32C (reflected 0x82F63B78) of the payload. The file ends at the last payload.

| Kind | Name | Payload (as implemented) |
| :-: | :-- | :-- |
| 1 | CODE | function bodies as words, each function 16-byte aligned; padding words are NOP or ILLEGAL |
| 2 | CONSTS | 16-byte entries: `kind u8, cap_class u8, argc u8, nret u8, aux u32, payload u64`. Kinds 0 i64, 1 u64, 2 f64 bits, 3 f32 bits, 4 string (`aux` length, `payload` DATA offset, NUL behind it), 5 binary, 6..10 descriptors of other profiles, 11 native (`aux` id, class, argc, nret) |
| 3 | TYPES | opaque here |
| 4 | FUNCS | 48-byte entries: `fn_id u32@0, name u32@4 (STRTAB offset), code_off u32@8 (words), code_len u32@12, nregs u16@16, argc u8@18, nret u8@19, flags u32@20 (1 ASYNC, 2 CHECKED, 4 USES_WIDE, 8 HAS_DEFER, 16 LEAF, 32 ADDR_TAKEN_REGS), ic_count u32@24, exc u32@28, line u32@32, refmap u32@36, dbgscope u32@40, osr u32@44` (the last five are byte offsets into their sections, `0xFFFFFFFF` = none) |
| 5 | EXC | per function: `count u32`, then 16-byte records `pc_lo u32, pc_hi u32, handler_pc u32, kind u8, depth u8, pad` |
| 6 | REFMAP | per function: `count u32`, then per safepoint `pc_delta uleb` and `ceil(nregs/8)` bitmap bytes |
| 7 | LINES | per function: `count u32`, rows `pc_delta uleb, file_delta sleb, line_delta sleb, col uleb, flags u8` |
| 8 | ICHINTS | opaque |
| 9 | OSRMAP | per function: `count u32`, records `loop_id u32, header_pc u32, nlive u32`, live entries `vreg u16, kind u8 (0 i64, 1 f64, 2 ref, 3 unit), ref u8` |
| 10 | SIG | signature chain (a container with the SIGNED flag is rejected: no verifier in this build) |
| 11 | STRTAB | entries `len u32` + bytes, referenced by byte offset |
| 12, 13 | DBGSCOPE, SRC | opaque |
| 14 | DATA | read-only image copied to arena offset 0 |
| 15 | GLOBALS | 32-byte entries `name u32, kind u32 (0 zero, 1 initialised), size u64, init_off u64 (DATA offset), pad` |
| 16 | META | module name, producer, dependency count |

Pc values in tables are word indexes inside the function. Deviations from the design text: fixed 16-byte constant records, the per-function table layouts above, the `content_sha256` input definition.
