# VBF 3: the unified container

Status: **normative target for every Vetra tool** (compl, mvc, pbc, the executor, seal, installer). Adopted by the owner's go-ahead of 2026-12-13; implementation follows [../../audit/vbf-v3-build-plan.md](../../audit/vbf-v3-build-plan.md). Until a tool is migrated it still writes and reads VBF 2.0, described in files 3 to 12 of this folder; those files describe the format that migration removes.

Origin: the draft `.dmp/.vbf/vbf-v3-unified-container.md` of 2026-12-12 (owner decisions 1 to 6 confirmed), copied here whole, with the rulings of the next section applied. The measurements of sections 18 to 20 were taken on a model and a benchmark, not on a built writer.

## 0. Rulings that close the gaps of the draft (2026-12-13)

These make the text byte exact. Each was needed to write a test vector; the vector and an independent reader are in `tests/vetrac/vbf3/` (`reference.py`, `run_tests.py`, `vectors/minimal.vbf`).

| # | Ruling |
|:-:|:--|
| R1 | **Slots 12 to 15** are the code tables `GOW`, `GDK`, `GSH`, `GSO` (kinds `0002:0002` to `0002:0005`, core); **slots 16 and 17** are `GDB` data blobs and `GDR` data relocations (kinds `0001:0009` and `0001:000A`, core; R13). Slots 0 to 17 are always present, so a table directory has at least 18 records. The slot is the table's position in the directory; an empty table has `row_count` 0, flags core, alignment 8 and the leaf hash of empty content. |
| R2 | The rows of a structure table are stored in a chunk as **one byte run** (UVCF domain 0, subtype 1, `N = 8`, `K = rows * row_size`), not as a struct run of rows: a struct run's body is child segments, and a row is not one. Fields inside a row are little endian. This replaces the "row records" line of 9.1. |
| R3 | A chunk is a sequential struct segment (domain 5, subtype 0, `K = 1`) whose body is the member runs back to back. `payload_offset` of the chunk record is the file offset of the **first byte of the first member's payload**; the other members are found through the column records' `array_offset`, counted from that offset. |
| R4 | The segments are in the **mapped layout** (`align` 3, `little` 1, so run_meta `0x6800`). A chunk body is at most 2^24 - 1 bits (2 MiB); a writer closes a chunk before that. Body bits above 65535 use the mode 1 value header. |
| R5 | **Hash encodings.** All integers are little endian. `leaf`: `"VBF3leaf"`, `kind` u64, core flag u32 (1 or 0), `row_count` u64, `row_size` u32, the table's column records (32 bytes each, as stored), then every chunk's raw payload bytes (`raw_length` bytes from `payload_offset`) in chunk order. `core_hash`: `"VBF3core"`, `major` u16, `required_features` u32, `flags & 2` u16, then the leaf of every core table in slot order. `full_hash`: `"VBF3full"`, `minor` u16, `flags` u16, `core_hash`, then the leaf of every non-core table in ascending `kind`. `directory_hash`: SHA-256 of the table directory, column directory and chunk directory arrays concatenated, without the alignment padding between them. The 8 byte `short_hash` of a chunk is the first 8 bytes of SHA-256 of its raw payload. |
| R6 | Column `dtype` is **0** in the structure tables for now; `width_bits` and `offset_in_row` carry the layout. The dtype list is owned by `.dmp/.fmt`; when it names the codes, the column records are updated and the vectors regenerated. |
| R7 | **Result dtype** (open item 9): carried in the 24-bit header of the operation word, so the word table `GOW` holds distinct (operation, flags, result dtype) triples. Size to be measured when the writer exists (build plan, step D). |
| R8 | **Firmware profile** (open item 6): may omit every non-core table; it may not omit a core table or the shape tables (`GOW`, `GDK`, `GSH`, `GSO`), and a library may leave `GOT` empty. |
| R9 | **Table kinds.** A table in slot 0 to 15 has exactly the kind of its slot (R1). A table in slot 18 or above is of class `0x05` and carries the optional flag (bit 1); no other kind is registered yet, so any other table is refused. |
| R10 | **Refusal list of the reader** (section 13): bad magic; `major` not 3; `header_size` not 192; `file_size` not the real length; `alignment` not 64; an unknown preamble flag or required feature; non-zero reserved fields; `table_count` 0 or above 4096; directories overlapping or outside the file; `directory_hash` wrong; reference width not 0 to 4; column or chunk ranges outside their directories; a table whose kind is not the kind of its slot; a segment, payload or data range outside the file, unaligned, before `blob_base`, or not after the end of the chunk before it in directory order; chunk row counts that do not add up; a chunk that names another table; a wrong leaf, `core_hash` or `full_hash` (the last three on demand). Each has a failing case in `run_tests.py`. |
| R11 | **Row ids start at 1**; 0 means "none" in every reference. `first_id` is 1 and `last_id` is `row_count` for a table with rows; an empty table has `first_id`, `last_id`, `first_column` and `first_chunk` 0. A chunk's `first_row` is 1 plus the rows of the chunks before it. |
| R12 | **Chunk blobs follow the chunk directory order**: each segment starts at or after the end of the one before it, and the first at or after `blob_base`. Overlap is then one linear pass. |
| R13 | **Data blobs are tables, not constants.** The draft folded the data blobs of version 2 into `GCT`, which has no place for their flags, alignment or relocations. They are `GDB` (one row per blob, 32 bytes: `flags` u8, `align_log2` u8, reserved u16, `size` u32, `offset` u64 into `GBH`, `first_reloc` u32, `reloc_count` u32, reserved u64) and `GDR` (one row per relocation, 24 bytes: `target` u8 (0 data address, 1 function address), reserved 3, `gap` u32, `a` u64 (blob, or function uid), `b` u64 (offset, 0 for a function)). |
| R14 | **Row layouts of the declaration tables** (they replace the layouts of section 21 where they differ; all fields little endian; a value that does not fit its field is refused by the writer, never cut). `GMT` 32 bytes as section 21, with `profile` = `pof` bits 0 to 1, `endian` = `pof` bits 5 to 6, byte 14 = (`pof` bits 2 to 4) or (`pof` bit 7 shifted to bit 3), `entry` = the META entry value, `flags` = the preamble flags of version 2. `GMI` 48 bytes: identity 32 bytes (a 4 byte native namespace id is padded), `mflags` u32, `identity_length` u32 (4 or 32), `used_count` u32, reserved u32. `GTT` 16 bytes: `tag` u8 (**the tag numbers of version 2: 1 int to 14 intptr**, so `fnvar` stays 12, `union` 13, `intptr` 14), `flags` u8 (float kind, pointer tier, struct layout), reserved u16, `aux` u32 (width, lanes, count, alignment, parameter count), `fields_offset` u32 and `fields_count` u32 (into `GRA`: pointee, element, struct fields, function parameters then result). `GCT` 24 bytes: `kind` u8 (**the kind numbers of version 2: 0 int to 6 bytes**), reserved 3, `type` u32, `value` u64 (the integer; a `GBH` offset for float and wide integers; the blob for data address and bytes; a `GRA` offset for an aggregate), `aux` u64 (byte count, element count, or the offset in the blob). `GIT` 24 bytes, one row per import row, in import order: `kind` u8 (8 to 10), reserved, `cap` u8, reserved, `module` u32 (row of `GMI`), `ordinal` u32, `type` u32, `ext` u32, reserved u32. `GFT` 32 bytes, one row per local function or variant set: `kind` u8 (0 or 2), `keep` u8, reserved u16, `uid` u32, `type` u32, `ext` u32, `first_op` u32, `op_count` u32, `name` u32, `chunk` u32. `GVT` 32 bytes, one row per local global: `kind` u8 (1), `keep` u8, reserved u16, `uid` u32, `type` u32, `ext` u32, `align` u32, `init` u32, reserved u64. The local entity order of the version 2 table is recovered by sorting `GFT` and `GVT` rows on `uid`. |
| R15 | **Class descriptors.** `GTT` also carries tag 15 (a class type of compl): `flags` 0, `aux` the class flags word, `GRA` entries: the parent id plus one (0 for none) followed by the field type ids. The class section of version 2 (kind 12, `clas_build`) is carried verbatim, as bytes, in the table `GCL` (kind `0001:000B`, slot 18, core and optional) until its content is described by tables of its own. The private compiler stream (kind 21), written when an operation has no `FLOW` translation, is refused: v3 holds standard operations only. |
| R16 | **Code tables.** An operation is its opcode word (`GOW`: class `0x20`, payload the opcode of version 2, provisional until the registry names them) and its operands **in stream order**, each with a kind: 0 a value (distance back), 1 an item of `GDK`, 2 a block edge. `GDK` is a byte table (row size 1) of items, each its class byte (1 type, 2 signed immediate, 3 unsigned immediate, 4 byte, 5 entity, 6 constant, 7 raw bytes, 8 high half of raw bytes), its value as ULEB (a signed immediate as its 64 bit two's complement) and, for class 7, one byte with the byte count; a reader decodes the table once when the module is opened. An edge operand is one number `zigzag(delta) << 20 | has_arguments << 19 | argument_count` and is followed by that many value operands. A list whose count is written in the stream (call arguments, switch cases) carries its count as an unsigned item, so a reader needs no per-opcode template, only the three encodings. A shape is the word index, the operand count and the operands as `ULEB(number << 2 | kind)`; shapes are numbered in order of first use; `GSO` (u32 rows) holds the byte offset of every 16th shape, so a reader scans at most 15 shapes. The result flag and the block start of an operation are not stored: the shape gives them. The header of a code chunk is 24 bytes (`n` u32, `nt` u16, reserved u16, `nesc` u32, `flags` u32 with bit 0 = 3 byte shape ids, two reserved u32); the arrays follow in the order of section 10, each padded to 8 bytes. `ref_width` of `GOT` is 2 or 3 and `lookup_mode` 3. A chunk is a run of whole functions closed at 4096 operations or more. `GFT` rows of kind 0 take `first_op` (id of the function's first operation, from 1), `op_count` and `chunk` (1 plus the chunk's position in `GOT`); the bodies of `FLOW` are the kind 0 rows in uid order. |
| R18 | **Native form of the function section and of the cleartext recovery sections.** Kind 21 is the tables (2, 21) and (2, 25) to (2, 30); `DCVM` and `DCVW` are the tables (4, 48), (4, 72) and (4, 49); the section is written back byte for byte. Details in the last section of this document. |

## 1. Goal

One file layout for every Vetra artifact: code modules, recovery data, column stores, caches. No tool has a private format. A reader maps the file once and then every access is pointer arithmetic over arrays of fixed-size records.

Properties that must hold:

1. **One magic, one preamble, one directory.** No per-tool preamble.
2. **Memory mapped, contiguous.** The whole file is one array of 64-byte-aligned blobs. Nothing is parsed; nothing is allocated; nothing is executed on load.
3. **Everything is a table.** Code, types, constants, names, debug data, recovery data and column data are tables of the same shape, described by the same directory records.
4. **The directory says how to read every table.** First and last id, row size in bytes, column split format, chunk geometry, reference width, key range, hash. A reader needs nothing else to find any row.
5. **Names are never part of identity.**

---

## 2. Decisions

These five were open in the previous draft; the owner delegated them on 2026-12-12 ("write this into a doc, then follow recommended and suggested").

| # | Question | Decision | Why |
|:-:|:--|:--|:--|
| 1 | Back-patched preamble offset, or a trailer? | **Directory at the front, back-patched on close.** No trailer. A stream that cannot seek is sent as whole containers. | The reader's first read is the directory; a trailer costs a seek to the end and a second place that can disagree. Compiler and tool outputs are seekable files. |
| 2 | Which class for tables? | **`0x05`, not `0x25`.** | The workbook reserves `0x05`–`0x1F` for "VM boot, stack/frame, GC/tier interrupts, P0 engine gates and **loader intrinsics**", and `0x25`–`0x7F` for future standard-library domains (`$std::net`, `$std::db` and so on). A container and its tables are loader-level, so `0x05` fits and leaves the stdlib range alone. This changes what I said in chat (`0x25`). **Confirmed by the owner on 2026-12-12.** |
| 3 | Operand width | **Superseded by decision 6.** Operands are no longer stored as separately sized references: they live inside shapes (section 10). The 1, 2 or 4 byte width remains only for the full shape id of an escaped operation (2 or 3 bytes). | This is the vcol principle (MSB-prefix elimination, chunk-local dictionary). A fixed 32 bits would waste three bytes per operand in a typical function. |
| 4 | DCVBF: separate magic or flag? | **A flag.** Recovery tables are ordinary non-core tables; required feature bit 12 (`DCV`) says they are present. | One magic, one reader. Stripping recovery removes tables and clears the bit, as today. |
| 5 | Keep the big-endian bytes profile for identity? | **No.** The mapped (little-endian, aligned) layout is the only canonical form. Packed and bytes profiles remain only as optional wire transports that are converted at the edge and never hashed. | Identity must be computed over what readers actually map. Two canonical forms would mean two identities. |
| 6 | How is code coded? | **One coding for all code: the Dynamic Indexing Table (section 10).** The lean arrays are not part of the format. Confirmed by the owner on 2026-12-12 ("follow recommended"). | The DIT is 0.80 times today's FLOW and walks 4.95 ns/op with packed records against 4.1 for the lean arrays at 2.2 times their size (section 20.5). One coding means one reader. |

Decisions this draft takes against existing documents:

| Document | Decision | Overturned |
|:--|:--|:--|
| UVCF D13 | "existing binary formats keep their bytes" | for `.vbf`, `.dcvbf`, `.vcol` |
| UVCF §7.1 | the 16-byte preamble "is defined by each owner format" | fixed once, here |
| VBF spec 3, 4, 5 | section table, ULEB sizes, byte-level FLOW | replaced by directory arrays and word chunks |
| vcol | JSON header, VCL5 and VCL6 prefixes | replaced by the preamble and directory |

---

## 3. The file

```
0              preamble            192 bytes
192            table directory     table_count  x 192 bytes
..             column directory    column_count x  32 bytes     (64-byte aligned start)
..             chunk directory     chunk_count  x 128 bytes     (64-byte aligned start)
blob_base      blobs               one UVCF segment per chunk, each 64-byte aligned, zero padded
file_size
```

All offsets are `u64` bytes from the start of the file. All structures are little endian. There is no trailer.

The "information blobs" are the three directories; the "data blobs" are the chunks. Every chunk is reached from its directory record; no chunk contains a pointer to another.

---

## 4. Preamble (192 bytes)

| Offset | Size | Field | Rule |
|--:|--:|:--|:--|
| 0 | 8 | `magic` | `89 56 42 46 0D 0A 1A 0A` (the existing VBF magic: major 3 is how an old reader refuses the file) |
| 8 | 2 | `major` | 3 |
| 10 | 2 | `minor` | 0 |
| 12 | 2 | `header_size` | 192 |
| 14 | 2 | `flags` | bit 0 non-core tables present, bit 1 library (no entry), bit 2 dynamic classes bound (a `BIND` table is present); other bits zero |
| 16 | 4 | `required_features` | the VBF feature bits (WIDEINT, SVEC, EH, ASYNC, VMEM, CT, FLOATX, TCOND, ATOMIC, VECTOR, SPEC, DCV, GRAPH, UID64, GENI, POLY, GPUX); an unknown bit means refuse. `ZSTD` and `VLZ` keep their bits |
| 20 | 4 | `optional_features` | reserved, zero |
| 24 | 8 | `file_size` | equals the real length |
| 32 | 4 | `alignment` | 64 |
| 36 | 4 | reserved | 0 |
| 40 | 4 | `table_count` | at most 4096 |
| 44 | 4 | `column_count` | |
| 48 | 4 | `chunk_count` | |
| 52 | 4 | reserved | 0 |
| 56 | 8 | `table_dir_offset` | 192 |
| 64 | 8 | `column_dir_offset` | multiple of 64 |
| 72 | 8 | `chunk_dir_offset` | multiple of 64 |
| 80 | 8 | `blob_base` | multiple of 64; first byte after the chunk directory |
| 88 | 8 | reserved | 0 |
| 96 | 32 | `directory_hash` | SHA-256 of the three directory arrays exactly as stored |
| 128 | 32 | `core_hash` | identity (section 12) |
| 160 | 32 | `full_hash` | identity plus non-core tables |

---

## 5. Table directory record (192 bytes)

One record for every table. This is the information the reader needs to use the table without looking at its data.

| Offset | Size | Field | Meaning |
|--:|--:|:--|:--|
| 0 | 8 | `kind` | the table's word in the registry (section 9) |
| 8 | 4 | `flags` | bit 0 core, bit 1 optional, bit 2 sorted by key, bit 3 chunks compressed, bit 4 chunks encrypted, bit 5 sealed, bit 6 zero-copy (no wrapper), bit 7 SoA chunks padded to `rows_per_chunk` |
| 12 | 1 | `lookup_mode` | 0 flat vector, 1 volumetric (page, group, chunk, offset), 2 unique, 3 variable chunks (code) |
| 13 | 1 | `ref_width` | width in bytes of references stored in this table's arrays: 1, 2 or 4; 0 means "chosen per chunk" (see chunk flags). For the code table it is the width of a full shape id (2 or 3) |
| 14 | 1 | `row_split` | 0 rows stored together (AoS), 1 columns stored apart (SoA) |
| 15 | 1 | `codec` | 0 none, 1 zstd, 2 VLZ (only when `flags` bit 3 is set) |
| 16 | 8 | `row_count` | total rows |
| 24 | 8 | `first_id` | id of the first row (start value) |
| 32 | 8 | `last_id` | id of the last row, inclusive (end value) |
| 40 | 4 | `row_size` | bytes of one whole row (AoS); for SoA the sum of the column widths rounded up; 0 for variable-chunk tables |
| 44 | 4 | `column_count` | columns of this table |
| 48 | 4 | `first_column` | index of its first column in the column directory |
| 52 | 4 | `chunk_count` | |
| 56 | 4 | `first_chunk` | index of its first chunk in the chunk directory |
| 60 | 4 | `rows_per_chunk` | rows in every chunk but the last; 0 when chunks vary |
| 64 | 8 | `data_offset` | byte offset of the first chunk segment (start of the table's data) |
| 72 | 8 | `data_end` | byte offset one past the last chunk segment, padding included |
| 80 | 8 | `raw_size` | bytes after decompression |
| 88 | 8 | `cardinality` | unique values (volumetric and dictionary tables) |
| 96 | 8 | `bit_breaks` | up to eight `u8` bit widths of the MSB-to-LSB split, as vcol's `bit_breaks` |
| 104 | 8 | `min_value` | smallest key (pruning) |
| 112 | 8 | `max_value` | largest key |
| 120 | 4 | `alignment` | 8 or 64 |
| 124 | 4 | reserved | 0 |
| 128 | 32 | `hash` | content hash of the table (section 12) |
| 160 | 32 | reserved | zero |

Slot rule: slots 0 to 17 are always present and always the same table, so the hot readers index them directly. Slots 18 and up are optional tables (everything else) in ascending `kind` order.

| Slot | Table | Slot | Table |
|:-:|:--|:-:|:--|
| 0 | `GMT` module facts | 8 | `GAT` attributes |
| 1 | `GMI` imported modules | 9 | `GRA` reference array |
| 2 | `GTT` types | 10 | `GBH` blob heap |
| 3 | `GCT` constants | 11 | `BIND` class binding |
| 4 | `GIT` imports | 12 | `GOW` opcode words |
| 5 | `GVT` globals | 13 | `GDK` global items |
| 6 | `GFT` functions | 14 | `GSH` shapes |
| 7 | `GOT` operations | 15 | `GSO` shape offsets |
| | | 16 | `GDB` data blobs |
| | | 17 | `GDR` data relocations |

An empty table has `row_count = 0`.

---

## 6. Column directory record (32 bytes)

This is the "column split format". A table's columns are consecutive records starting at `first_column`.

| Offset | Size | Field | Meaning |
|--:|--:|:--|:--|
| 0 | 4 | `column_id` | |
| 4 | 2 | `dtype` | canonical 16-bit dtype code of the workbook (`0x4002` int32, `0x6003` float64, ...); 0 means raw bytes or a reference |
| 6 | 2 | `width_bits` | 4, 8, 16, 32, 64, 128, ...; 0 means "the chunk's reference width" |
| 8 | 4 | `offset_in_row` | byte offset inside the row (AoS) |
| 12 | 1 | `split` | how the column is stored: 0 whole, 1 nibble packed, 2 byte-stream split (floats), 3 base plus delta (integers), 4 date split (year, month, day), 5 time split (h, m, s, ms, us, ns), 6 dictionary coded, 7 block-local dictionary with bit-packed pointers (4096-row blocks), 8 adaptive text |
| 13 | 1 | `sub_count` | number of parts the split produces; the parts are the next `sub_count` column records |
| 14 | 1 | `codec` | per-column codec when different from the table's |
| 15 | 1 | `flags` | bit 0 sorted, bit 1 nullable, bit 2 signed |
| 16 | 4 | `dict_table` | table index of its dictionary, or `0xFFFFFFFF` |
| 20 | 4 | `name` | name id in `GNT`, or 0 |
| 24 | 4 | `array_offset` | SoA: byte offset of this column's array inside a chunk, constant when chunks are padded to `rows_per_chunk`; `0xFFFFFFFF` when chunks vary |
| 28 | 2 | `elems_per_row` | 1; 0 for an auxiliary array sized by the chunk header |
| 30 | 2 | reserved | 0 |

---

## 7. Chunk directory record (128 bytes)

| Offset | Size | Field | Meaning |
|--:|--:|:--|:--|
| 0 | 4 | `table` | index into the table directory |
| 4 | 4 | `chunk_id` | position inside the table |
| 8 | 8 | `first_row` | id of the chunk's first row (start value) |
| 16 | 4 | `row_count` | rows in the chunk |
| 20 | 4 | `flags` | bits 0 to 1 reference width (0 one byte, 1 two, 2 four), bit 2 compressed, bit 3 encrypted, bit 4 constant block (no payload, one value) |
| 24 | 8 | `seg_offset` | byte offset of the chunk's UVCF segment (64-byte aligned) |
| 32 | 8 | `payload_offset` | byte offset of the payload inside the file; fixes the variable length of the segment header |
| 40 | 8 | `stored_length` | bytes of the segment including padding |
| 48 | 8 | `raw_length` | payload bytes after decompression |
| 56 | 8 | `msb_path` | volumetric path `[page:16 | group:16 | chunk:16 | reserved:16]` |
| 64 | 8 | `min_value` | smallest key in the chunk |
| 72 | 8 | `max_value` | largest key in the chunk |
| 80 | 8 | `short_hash` | first 8 bytes of the chunk's SHA-256 |
| 88 | 40 | reserved | 0 |

Every chunk blob is one UVCF segment (domain and subtype given by the table kind). This is how the sealed, encrypted, compressed and continued wrappers apply to any table without a second mechanism.

---

## 8. Rules for finding a row

Given table `T` and row id `r`:

1. Chunk: if `rows_per_chunk` is not 0, `k = (r - first_id) / rows_per_chunk`; otherwise binary search the table's chunks by `first_row`.
2. Row inside the chunk: `i = r - chunk.first_row`.
3. AoS table: address = `payload_offset + i * row_size + column.offset_in_row`.
4. SoA table with fixed chunks: address = `payload_offset + column.array_offset + i * width`.
5. SoA table with variable chunks (code): the column arrays follow the chunk header in column order, each padded to 8 bytes; offsets are the prefix sums of `row_count * width`, computed once when the chunk is entered.
6. Volumetric tables: `msb_path` from the chunk directory prunes chunks before any chunk is touched; a key outside a chunk's `min_value`..`max_value` is skipped.

Widths: `width_bits` 4 is two rows per byte, high nibble first. A reference column of width 0 uses the chunk's reference width.

---

## 9. The table registry (class `0x05`)

A table kind is a 64-bit word `[0x05 | header:24 | sub_domain:16 | kind:16]`. The header carries the same format-mode bits as other words and is otherwise zero.

| Sub-domain | Content | Kinds |
|:-:|:--|:--|
| `0000` | module | `0001` GMT, `0002` GMI, `0003` BIND |
| `0001` | structure | `0001` GTT, `0002` GCT, `0003` GIT, `0004` GVT, `0005` GFT, `0006` GAT, `0007` GRA, `0008` GBH |
| `0002` | code | `0001` GOT |
| `0003` | names and debug (non-core) | `0001` GNT, `0002` GNH, `0003` GDM |
| `0004` | recovery (DCVBF, non-core) | the kind number is the existing section number: 48 DCVM, 49 DCVW, 50 RSRC, 51 RMAP, 52 RNAM, 53 RTRV, 54 RLIT, 55 RAST, 56 RIMP, 57 RRES, 58 RTX1, 59 RTX2, 60 to 71 as in the DCVBF spec |
| `0005` | column store | `0001` column group, `0002` dictionary, `0003` linker (volumetric chunk table), `0004` `msb_hash_dir`, `0005` schema transforms, `0006` row-group directory |
| `0006` | state machines and pipelines | `0001` GST, `0002` GTR, `0003` GPS (section 9.2) |
| `0007` | target variants | `0001` GVP, `0002` GVS (section 9.2) |
| `0008` | other artifacts | reserved: bytecode images, graphs, checkpoints, caches |
| `0009` to `FFFF` | reserved | refused unless the table is optional |

Dynamic classes (`0x85`–`0xFF`) may appear inside words. Their meaning is given by `BIND` (class to package content hash), which is mandatory when preamble `flags` bit 2 is set. Without it a dynamic class means nothing and the file is refused.

The structure tables keep the row layouts of section 21 of this document (`GMT` 32 bytes, `GMI` 32, `GTT` 16, `GCT` 24, `GIT` 24, `GVT` 24, `GFT` 24, `GAT` 16, `GNT` 16, `GDM` 16), now described by column records. One addition: `GFT` takes a `chunk` field (its reserved word at offset 20) so a function finds its code chunk directly.

### 9.1 How a chunk is a UVCF segment (domain and subtype)

A UVCF segment is one run of `K` equal elements. A chunk holds several arrays of different widths, so a chunk is a **struct segment** (domain 5) whose members are one run each, in the order the table kind fixes. The chunk directory records where each array starts, so a reader never walks the struct; the members exist so that the wrappers (sealed, encrypted, compressed, continued) and generic UVCF tools apply to every table.

| Array | UVCF domain, subtype | `N` |
|:--|:--|:-:|
| operation words | 26 (bytecode), subtype 3 (unified 64-bit word) | 64 |
| references, counts, indices | 0 (scalar), unsigned integer | 8, 16 or 32 |
| dictionary of global references | 0 (scalar), unsigned integer | 32 |
| row records of structure tables | 5 (struct), sequential | the row size in bits |
| names and text heaps | 2 (text), UTF-8 | 8 |
| constants (bytes, wide integers) | 0 (scalar), byte | 8 |
| hashes | 16 (digest), SHA-256 | 256 |
| floats in column stores | 0 (scalar), float | 32 or 64 |
| dates and times | 8 (timestamp) or the split parts as unsigned integers | 8 to 64 |
| unused rows in a padded SoA chunk | the same run, zero filled | |

The table directory's `kind` fixes the member list of every table kind; a chunk whose members disagree with the kind is refused. Domains 32 to 63 are not used by any table.

---

### 9.2 Tables for the remaining VBF sections

| Area | Sub-domain, kind | Core | Row layout |
|:--|:--|:-:|:--|
| state machines | `0006`, `0001` `GST` states | yes | state id (4), parent state (4), entry operation (4), exit operation (4), flags (4), reserved (4) = 24 |
| | `0006`, `0002` `GTR` transitions | yes | from (4), to (4), guard operation (4), action operation (4), event (4), flags (4) = 24 |
| pipelines | `0006`, `0003` `GPS` stages | yes | stage id (4), first operation (4), operation count (4), input channel (4), output channel (4), mode and flags (4) = 24 |
| target variants | `0007`, `0001` `GVP` predicates | yes | predicate id (4), op (4), left (4), right (4) = 16; predicates over registry feature words, as a tree stored by index |
| | `0007`, `0002` `GVS` variant sets | yes | set id (4), member function reference (4), predicate id (4), flags (4) = 16 |
| hints (profile, execution tier, emission) | no table: advisory rows of `GAT` | no | keys `0x8000` and above |
| debug anchors | `0003`, `0004` `GSF` source files | no | file id (4), name (4), content hash index (4), flags (4) = 16 |
| | `0003`, `0005` `GLN` lines | no | operation (4), line (4), scope (4), column (2), file (2) = 16, sorted by operation |
| | `GDM.anchor` | no | index into `GLN` |

Sub-domains `0006` (state machines and pipelines) and `0007` (variants) replace the earlier reservation of `0006` as "other artifacts"; that reservation moves to `0008`.

---

## 10. Code: the `GOT` table, coded through the Dynamic Indexing Table (DIT)

An operation is not stored as fields. It is stored as **one small index** into a table that is ranked by how often each *shape* is used. A **shape** is an operation together with its operand pattern: the 64-bit registry word, the operand kinds, short distances, dictionary items and block deltas. The most frequent shapes of a chunk get the lowest numbers, so the common instructions cost one byte or less.

**Three levels, each a plain array:**

```
module   GOW  opcode words        u64[nop]       the distinct full 64-bit registry words of the module (class | header | sub_domain:op)
         GDK  global items        u32[K]         entities, constants and types that operands name
         GSH  shapes              bytes          per shape: word index (u8/u16), operand count (u8), operands as ULEB(value << 2 | kind)
         GSO  shape offsets       u32[S]         byte offset of each shape in GSH            (this makes a shape lookup O(1))
chunk    local[nt]                u16|u24        shape ids of the chunk's hottest shapes, most used first (nt <= 254)
         idx[n]                   u8             one entry per operation: 0..254 = position in local, 255 = escape
         full[nesc]               u16|u24        shape id of each escaped operation
         esc, res, blk            bitsets        escaped | has a result | starts a block, 1 bit per operation
         checkpoints              3 x u32        every 256 operations: escape rank, value id, block rank
header (24 B)                     n u32 | nt u16 | nesc u32 | flags
```

Operand kinds in a shape: 0 a value, as the distance back to its definition; 1 a global item, as an index into `GDK`; 2 a block target, as `zigzag(delta)` relative to the next block. Operands appear in the canonical order: values, global items, block targets, edge arguments. Because the operands are *relative*, the same code anywhere in the module gives the same shape, which is why a handful of shapes covers most operations.

**Dynamic ranking.** The writer counts the shapes of each chunk and numbers them by use: the hottest shape is local index 0. A different chunk has a different ranking, so it needs no global agreement. The module-level shape table is built once; the chunks only point into it. This is the vcol block-local dictionary of global ids, applied to instructions.

**Reading an operation (O(1)):**

1. `v = idx[i]`; if `v < 255` the shape is `local[v]`;
2. otherwise `r = checkpoint[i/256].escape + popcount(esc bits below i)` and the shape is `full[r]`;
3. the shape gives the word (`GOW[word]`) and its operands at `GSH + GSO[shape]`.

The value id of operation `i` is `checkpoint.value + popcount(res bits below i)`; its block is `checkpoint.block + popcount(blk bits below i)`. A reader should expand the shapes once at load into **packed 16-byte records** (word index, operand count, up to three operands inline, an overflow offset for longer ones) and build a pointer table of each chunk's hot shapes; this is reader-side and does not change the file. It took about 1.5 ms for 25,685 shapes (section 20.5), and makes a walk about 4.95 ns per operation instead of 9.6.

**Chunk size.** About 4096 operations by default (section 18.2). The writer closes a chunk early if the shape count would make `local` exceed 254 entries of useful coverage.

**Editing.** Changing one operation means changing its `idx` entry (or its `full` entry) and, if its shape is new, appending a shape to `GSH` and `GSO`. The shape table only grows within a module; nothing is renumbered.

Results are numbered in order, block parameters are explicit `param` operations, rows are in reverse postorder inside a function. Operations have no private record: compl's VIR and mvc's IR become views over these arrays.

**Result types.** A shape could include the result dtype as an item, which makes types explicit with no per-operation column. The parser used for the measurements does not infer implicit result types, so shapes there carry only types that appear as an explicit operand. The cost of folding the full result type in is not measured.

### 10.9 Not part of the format: the lean arrays

The coding below was measured as variant C in section 19. It is kept here only as the record of what was measured and why the DIT replaced it: with packed shape records the DIT walks nearly as fast (4.95 against 4.1 ns/op) at 0.45 times the size. **It is not a chunk coding of the format** (decision 6).

#### Lean chunk layout

This replaces the first layout of section 10 (one 64-bit word, a result type, a parent, a first value id, an operand start, two counts and a reference array per operation, about 22 bytes per operation). That layout is kept in section 18 as "draft arrays" because it was measured. The layout below is variant C of section 19.

**Principle.** The 64-bit registry word is a *dictionary entry*, not a per-operation field. A chunk holds only a handful of distinct words, so each operation stores a 1-byte index into the chunk's word dictionary; operands are short distances or small dictionary indices in 1-byte slots, with a bit-ranked escape for the rest. No per-operation pointer, counter or parent is stored, so all of those are O(1) from checkpoints and bitsets.

**A chunk is a run of whole functions**, about 4096 operations by default (section 18.2); the writer closes it early when dictionary plus values would exceed 60,000 entries.

**Chunk layout** (arrays padded to 8 bytes; `n` operations):

```
header (24 B)      n u32 | nop u16 | ntyp u16 | ndict u32 | nesc u32 | extbytes u32 | flags u32
opdict[nop]        u64     the distinct full 64-bit registry words used here (class | header | sub_domain:op)
typedict[ntyp]     u32     global type references
dict[ndict]        u32     global references (constants, globals, functions, imports, types), hottest first
opix[n]            u8 | u16    index into opdict       (u16 when nop > 256; flags bit 0)
a[n], b[n], c[n]   u8      inline operand slots
res, blk, esc      bitsets, 1 bit per operation, in 64-bit words:  has a result | starts a block | escaped
checkpoints        3 x u32 for every 64 operations: value id at the start, escape rank at the start, block rank at the start
extoff[nesc]       u16 | u32   byte offset of each escaped operation's record in ext   (flags bit 4)
ext                records of escaped operations: count u8, then count references of w bytes
```

`flags`: bit 0 `opix` is 16 bits, bit 1 type index is 16 bits, bits 2-3 `w` (0: 1 byte, 1: 2 bytes, 2: 4 bytes), bit 4 `extoff` is 32 bits, bit 5 no type column, bit 6 three inline slots. A table directory record says which of these a table uses; the lean code layout is bit 5 and bit 6 set.

**Operand order inside an operation:** (1) value operands in template order, (2) dictionary operands (types, entities, constants, immediates) in template order, (3) block targets in edge order, (4) edge arguments.

**Slot codes** (`0` no operand, `255` the operation is escaped):

| Operand | Code `1..254` means |
|:--|:--|
| a value | the distance back to the defining value (as VBF operands do today) |
| a dictionary item | `1 +` its position in `dict` (hot entries first, so the 253 most used are inline) |
| a block target | `1 + zigzag(block delta)`, the delta being relative to the next block |

An operation is **escaped** when it has more than three operands or any operand does not fit its code (for example a value defined more than 254 values earlier). Its slot `a` is 255 and all its operands are in `ext`, as absolute local indices: values `[dict | values]`, dictionary items by position, blocks by the local operation index of their first operation.

**Random access, all O(1):**

- operation word: `opdict[opix[i]]`;
- value id of operation `i`: `checkpoint[i/64].value + popcount(res bits below i in its word)`;
- escape record of operation `i`: `rank = checkpoint[i/64].escape + popcount(esc bits below i)`, then `ext + extoff[rank]`;
- block of operation `i`: `checkpoint[i/64].block + popcount(blk bits below i)`.

Results of operations are numbered in order, block parameters are explicit `param` operations, and rows are in reverse postorder inside a function.

**Result types.** The measured layout carries none (variant C). To keep result types explicit without a column, the 24-bit header of the word carries the result dtype (the 16-bit canonical code) and the 8-bit flag byte, so the word dictionary becomes the table of distinct (operation, flags, result type) triples. This is not measured; if a chunk then has more than 256 distinct words, `opix` becomes 16 bits and costs one more byte per operation (variant C would then be about 7.8 bytes per operation, or about 2.0 times today's FLOW).

Operations have no private record. compl's VIR and mvc's IR become views over these arrays.

---

## 11. Data: the column store as tables

The vcol store is not a second format. Its parts are table kinds of sub-domain `0005`:

| vcol part | Table |
|:--|:--|
| columns (raw numpy arrays, text blobs) | column groups, one column record each, `split` giving the decomposition |
| per-table dictionaries and surrogate ids | dictionary tables, referenced by `dict_table` |
| linker table of N-dimensional chunks | linker table with `lookup_mode` 1 and `bit_breaks` |
| `table_index_meta` (lookup mode, index bytes, chunk size, bit breaks, cardinality) | the table directory record itself |
| `col_table`, `table_col_map` | the column directory |
| `chunk_index` | the chunk directory |
| `msb_hash_dir` | table `0004` |
| VCL6 row groups and their directory | repeated chunks plus the row-group directory table `0006` |
| streaming tuner, `pread` cursor | runtime policy; not part of the format |

Rows inside a column chunk have implicit ids (sorted into chunk order at write time), as in vcol.

---

## 12. Identity and integrity

```
leaf(table) = SHA-256( "VBF3leaf" || kind || flags&core || row_count || row_size ||
                        column directory records of the table (layout fields only) ||
                        the raw payload of every chunk, in order, after decompression )
core_hash   = SHA-256( "VBF3core" || major || required_features || (flags & library) || leaf of each core table, in slot order )
full_hash   = SHA-256( "VBF3full" || minor || flags || core_hash || leaf of each non-core table, in kind order )
```

- Offsets, padding, codec and wrapper flags are not in a leaf: moving or recompressing a blob does not change identity.
- `directory_hash` covers the directories as stored, so tampering with an offset is caught without reading any data.
- The signature stays outside the file (the seal layer signs `core_hash`), as in VBF today.
- Names and debug data are non-core and can be stripped without changing `core_hash`.

---

## 13. Reader (fast path)

1. Map the file read-only. Check the magic, `major`, `header_size`, `file_size` against the real size.
2. **One validation pass over the directories** (no data is touched):
   - every count times its record size fits inside its array, and the arrays fit in the file;
   - every `data_offset`, `data_end`, `seg_offset`, `payload_offset` and `stored_length` lies inside the file, is aligned, and chunks do not overlap;
   - `first_id`, `last_id` and chunk `first_row` and `row_count` agree;
   - kinds are registered or optional;
   - reference widths are 1, 2 or 4.
3. After that pass every access is an address computation; no per-access check is needed.
4. Hash checks are separate and lazy: `directory_hash` always, leaves on demand.
5. Unknown optional tables are skipped; an unknown mandatory table or feature bit is a refusal.

## 14. Writer

1. Write the preamble and reserve the directories (the writer knows the table and column counts, and counts chunks as it goes, or reserves a bound).
2. Append chunks, each as a 64-byte-aligned UVCF segment, filling directory records.
3. Close: write the directories, compute hashes, back-patch the preamble.
4. A non-seekable transport receives the finished file, or several smaller finished files.

---

## 15. What it replaces

| Today | Becomes |
|:--|:--|
| VBF section table, ULEB sizes, 96-byte header | preamble and directories |
| byte FLOW, edges, distances | `GOT` chunks coded through the DIT (section 10) |
| META, IMPI, TYPS, CNST, DATA, ENTY, EXPT | `GMT`, `GMI`/`GIT`, `GTT`, `GCT`/`GBH`, `GVT`/`GFT`, the visibility column |
| DCVBF | the same file with recovery tables and feature bit 12 |
| vcol VCL5 / VCL6 / JSON header | the same file with column-store tables |
| compl VIR (56-byte record), mvc IR | views over the `GOT` arrays |
| UVCF segments | unchanged; they are the blobs |

## 16. Limits

Carried over from VBF section 8 and UVCF section 9: offsets are 64-bit, so the format itself allows files above 4 GiB (the old `file_size` limit of 2^32 is lifted; a reader may still set a lower policy limit); `table_count` at most 4096; integer width 16384 bits; instructions per function 2^22; the preamble and directories are bounds-checked before any data is read.

## 17. Open items

1. ~~The exact UVCF domain and subtype for each table kind~~ Settled in section 9.1.
2. ~~Whether `0x05` is accepted for the table registry~~ Settled: the owner confirmed `0x05` on 2026-12-12.
3. ~~Chunk size~~ Measured and settled in section 18.2.
4. ~~Mixed byte order~~ Measured and settled in section 18.3.
5. ~~State machines, pipelines, target variants, hints and debug anchors~~ Settled in section 9.2.
6. ~~Which table kinds a bare-metal or firmware profile may omit~~ Settled: ruling R8.
7. Measured in section 18 for the code arrays only (size by model, walking speed by benchmark). Not yet measured: a built writer and reader, cold reads from disk, the directory validation pass, hashing, and the other tables.
8. ~~The code arrays are about six times larger than today's FLOW~~ Addressed by the lean layout of section 10, measured in section 19: about 1.8 times today's size, 3.3 times smaller than the draft arrays.
9. ~~Result dtype as a shape item, or in the word header~~ Settled: ruling R7 (word header); its size is still to be measured.
10. ~~Whether the lean arrays stay as a second chunk coding~~ Settled: the DIT is the only code coding (decision 6, confirmed by the owner on 2026-12-12).
11. The benchmark programs that produced sections 18 to 20 are saved in `.dmp/.vbf/bench/` (see `README.md` there); they are not in the repository's tests.

---

## 18. Measurements (2026-12-12)

Machine: see 18.5. All numbers below were produced by `model.py`, `export.py` and `bench.c` in the scratch folder of the session that wrote this section; they are reproducible from four real VBF files compiled by compl:

| Sample | Functions | Operations | Current FLOW |
|:--|:-:|:-:|:-:|
| a small program (runtime library only) | 103 | 7,193 | 23,665 B |
| the compiler itself | 2,843 | 460,684 | 1,766,239 B |
| the whole lowering program | 5,236 | 717,225 | 2,763,089 B |
| (a second small program) | 99 | 6,911 | 22,788 B |

### 18.1 Size of the code arrays (model, estimated)

The model decodes the real FLOW of each file and re-lays the same operations out as section 10 describes. Estimates, not measurements of a built writer: parameters are not counted, a call is assumed to define a value, three base types are added to each dictionary, and each chunk is charged 128 B directory + 16 + 9 x 16 B segment headers + 32 B alignment. Compression is zlib level 6 and lzma preset 6 of the arrays, per chunk.

| Sample, chunk target | Chunks | Arrays | Total with fixed costs | x current FLOW | zlib | lzma | widths |
|:--|:-:|--:|--:|:-:|--:|--:|:--|
| compiler, 1 function per chunk | 2,843 | 9.89 MB | 10.87 MB | 6.15 | 4.21 MB | 3.72 MB | 1 B: 2,010, 2 B: 833 |
| compiler, 256 operations | 1,417 | 10.27 MB | 10.79 MB | 6.11 | 3.78 MB | 3.14 MB | 1 B: 231, 2 B: 1,186 |
| **compiler, 4096 operations** | 126 | 10.19 MB | 10.30 MB | **5.83** | 3.38 MB | 2.36 MB | 2 B: 126 |
| compiler, 65536 operations | 8 | 15.52 MB | 15.59 MB | 8.83 | 3.35 MB | 1.76 MB | 4 B: 7, 2 B: 1 |
| lowering program, 4096 | 192 | 15.92 MB | 16.11 MB | 5.83 | 5.33 MB | 3.69 MB | 2 B: 192 |
| lowering program, 65536 | 11 | 24.33 MB | 24.46 MB | 8.85 | 5.28 MB | 2.77 MB | 4 B: 11 |
| small program, 4096 | 2 | 156 KB | 159 KB | 6.73 | 52.9 KB | 36.7 KB | 2 B |

Reference: the current FLOW compresses to 645 KB (zlib) and 472 KB (lzma) for the compiler, 1.01 MB and 730 KB for the lowering program. The new arrays compress to about **5 times** those figures.

Where the bytes go, per operation, at chunk target 4096 (compiler): word 8.00, refs 3.84, type 2.00, parent 2.00, value0 2.00, opbase 2.00, nin 1.00, nout 1.00, dictionary 0.28; total 22.1 B/op against 3.83 B/op today. Two columns are derivable: `value0` and `opbase` are prefix sums of `nout` and `nin`, and `parent` follows from the block starts. Without them the arrays would be about 16 B/op (about 4.2 times today), a figure computed from the breakdown, not separately built.

### 18.2 Chunk size (settles open item 3)

- The size of the arrays is nearly flat from 256 to 16,384 operations per chunk (5.8 to 6.2 times); the fixed cost per chunk is what separates one function per chunk (about 6.2 times) from larger chunks.
- Compression keeps improving with chunk size (compiler, lzma: 3.72 MB at one function per chunk, 2.36 MB at 4096, 1.76 MB at 65536) because the dictionary and the operation words repeat across functions.
- **At about 32,000 operations the reference width jumps from 2 to 4 bytes**, because dictionary plus values no longer fit in 16 bits. At 65536 the arrays grow by half (5.83 to 8.83 times). This is the only cliff.
- Traversal speed at the compiler sample: 8.00 ns per operation at 64-operation chunks, 7.86 at 256, 7.50 at 1024, 7.27 at 4096, 7.18 at 16384, 7.57 at 65536 (width 4). A 10% span.

**Decision.** The writer's default target is **4096 operations**, a writer parameter that is not part of the format (the chunk directory records every chunk's size). The writer closes a chunk early when dictionary plus values would exceed 60,000, so the width never drops to 4 bytes by accident. Small functions are packed together; a function larger than the target gets its own chunk.

### 18.3 Byte order of the UVCF fixed part (settles open item 4)

A C microbenchmark decodes the 64-bit fixed part (run_meta, B, mode, domain, subtype, N): 1M headers, best of 9 passes, one core.

| | big endian + byte swap | little endian |
|:--|:-:|:-:|
| independent headers | 3.18 ns | 2.82 ns |
| dependent chain | 8.97 ns | 8.37 ns |

The difference is 0.36 to 0.6 ns per header. A chunk of 4096 operations takes about 29,000 ns to walk (7.27 ns per operation), so one header decode per chunk is **about 0.002%** of the work.

**Decision.** Keep UVCF unchanged: the fixed part stays big endian; everything else in this file stays little endian. No amendment to UVCF is needed. Revisit only if a chunk becomes so small that the header decode is a measurable share.

### 18.4 Speed of walking the code (what the layout buys)

Each walk visits every operation and every operand and sums them. The current form is decoded with a template table in C (`TMPL`, as compl's own decoder does), the new form reads the arrays. Data is warm in cache; both forms are in memory before timing. Best of 9, one core.

| Sample | Byte stream, ns/op | Arrays with `opbase`, ns/op | Arrays without `opbase` (running base), ns/op | Speed-up |
|:--|:-:|:-:|:-:|:-:|
| small program (4096) | 13.86 | 6.43 | 7.03 | 2.2x |
| compiler (4096) | 15.27 | 7.27 | 7.60 | 2.1x |
| lowering program (4096) | 15.50 | 7.74 | 8.05 | 2.0x |

So the arrays walk **about 2 times faster**, and dropping `opbase` costs about 4% of that. Caveats: the byte-stream decoder is a straightforward template interpreter; a decoder specialised per opcode would be faster than the one measured. The test does not include cold reads from disk, page faults on a mapped file, hashing, or any work done on the operands. The 6-times larger file costs memory bandwidth and page-cache space that this test does not charge.

### 18.5 Method and machine

Intel Xeon Gold 6230R at 2.1 GHz, 6 virtual cores in a KVM guest (so timing noise is possible), L2 1 MiB per core, L3 as reported by the guest 214.5 MiB (larger than every array tested, so the larger samples were walked from L3, not from main memory). One core pinned for the C runs (`taskset`), gcc `-O2`, no `-march=native`. Python 3 for the model. A second Python job was running on another core during the small-sample runs.

---

## 19. The lean layout, measured (2026-12-12)

Same samples, machine and method as section 18; `model2.py` builds the chunks (estimated sizes, real arrays), `bench2.c` walks them. Variants: **A** two inline slots, a type column; **B** two slots, no type column; **C** three slots, no type column (the layout of section 10). Chunk target 4096.

### 19.1 Size

| Sample | Variant | Total | B per op | x today's FLOW | zlib | lzma | Escaped ops |
|:--|:-:|--:|--:|:-:|--:|--:|:-:|
| small program (7,193 ops) | draft arrays | 159,328 | 22.2 | 6.73 | 52,853 | 36,652 | |
| | A | 45,848 | 6.37 | 1.94 | 22,420 | 20,460 | 10.2% |
| | B | 38,648 | 5.37 | 1.63 | 20,805 | 19,176 | 10.2% |
| | **C** | 43,040 | 5.98 | 1.82 | 19,358 | 17,824 | 5.9% |
| compiler (460,684 ops) | draft arrays | 10,301,672 | 22.4 | 5.83 | 3,381,980 | 2,355,420 | |
| | A | 3,501,784 | 7.60 | 1.98 | 1,795,182 | 1,559,204 | 27.1% |
| | B | 3,040,632 | 6.60 | 1.72 | 1,698,593 | 1,484,868 | 27.1% |
| | **C** | 3,125,168 | 6.78 | 1.77 | 1,462,195 | 1,298,368 | 18.1% |

Today's FLOW of the compiler sample is 1,766,239 B (3.83 B/op), compressed 645,373 (zlib) and 472,072 (lzma). So variant C is **3.3 times smaller than the draft arrays**, about 1.8 times today's FLOW raw, and about 2.3 times (zlib) to 2.75 times (lzma) today's compressed size.

Why operations escape in the compiler sample (27.1% with two slots, 18.1% with three; a separate first count of the causes, with a slightly different dictionary order, gave 31.4% for two slots and these figures): calls (callee plus arguments, 45,804 of them), two-target branches (condition and two targets, 16,019), loads and stores whose address was defined more than 254 values earlier (50,895; a consequence of the development profile keeping every local in a stack slot whose address is made at the start of the function), and dictionary indices above 253 (22,619). A build that keeps locals in values would shrink the last two causes; that is not measured.

### 19.2 Speed (ns per operation, warm cache, one core, compiler sample)

| | Byte stream today | Draft arrays | Lean A | Lean B | **Lean C** |
|:--|:-:|:-:|:-:|:-:|:-:|
| walk every operation and operand | 19.5 | 8.3 | 5.65 | 5.46 | **4.11** |
| fetch one random operation and its operands | 6,982 | 74 | 81 | 82 | **71** |

- Walking: variant C is **4.8 times faster** than today's byte stream and 2.0 times faster than the draft arrays.
- Random access: today's stream has no index inside a function, so a fetch decodes from the start of the function (about 7 microseconds on average, with 2,843 functions of up to thousands of operations). The array layouts fetch in about 71 to 82 ns, which is the latency of cache misses on a 3 to 10 MB working set, and about **100 times faster**.
- The earlier run of the byte stream gave 15.3 ns per operation; this run 19.5. The machine is a shared virtual guest, so absolute numbers vary by 20% between runs; the ratios between layouts in one run are stable.
- Not measured: cold reads from disk, page faults on a mapped file, any work on the operands beyond summing them, writing or modifying.

### 19.3 Decision

Adopt variant C as the code layout (section 10). The only operation that costs more than the draft is building a chunk (the writer must rank dictionary entries by use and compute the escapes); the reader and the in-place edit paths stay pointer arithmetic.

---

## 20. The Dynamic Indexing Table, measured (2026-12-12)

Same samples, machine and method as sections 18 and 19. `model3.py` and `model3b.py` build the tables (sizes are estimated with the same per-chunk overheads as before), `bench3.c` and `bench4.c` walk the real exported arrays. "Today" is the current byte-level FLOW of the same file.

### 20.1 How much code the ranked shapes cover (compiler sample, 460,684 operations, 25,685 distinct shapes)

| Chunk target | Hottest 15 (4 bits) | Next 255 (1 byte) | The rest (full id) |
|:-:|:-:|:-:|:-:|
| 1024 | 39.4% | 44.2% | 16.4% |
| 4096 | 36.7% | 33.6% | 29.7% |
| 16384 | 34.6% | 29.3% | 36.0% |

With a single byte tier of 254 shapes: 82.1% at 1024, **69.3% at 4096**, 63.2% at 16384. The 4-bit tier adds no size advantage (3.04 against 3.06 B/op at 4096), so the layout uses one byte tier.

### 20.2 Size

| Sample | Layout | Total | B per op | x today | zlib | lzma |
|:--|:--|--:|--:|:-:|--:|--:|
| compiler | draft arrays (section 18) | 10,301,672 | 22.4 | 5.83 | 3,381,980 | 2,355,420 |
| | lean arrays, variant C | 3,125,168 | 6.78 | 1.77 | 1,462,195 | 1,298,368 |
| | DIT, nibble and byte tiers | 1,398,720 | 3.04 | 0.79 | | |
| | **DIT, one byte tier, 4096** | 1,411,064 | **3.06** | **0.80** | 975,357 | 949,688 |
| | today's FLOW | 1,766,239 | 3.83 | 1.00 | 645,373 | 472,072 |
| lowering program | **DIT, one byte tier, 4096** | 2,274,924 | **3.17** | **0.82** | 1,604,922 | 1,569,244 |

Per operation (compiler, 4096): the byte index 1.00, full ids for escapes 0.61, bitsets 0.38, checkpoints 0.05, local tables 0.14; module level: shape table 0.31, shape offsets 0.22, global items 0.11. The DIT is **2.2 times smaller than the lean arrays and 7.3 times smaller than the draft arrays**, and 20% smaller than today's FLOW. Compressed, today's byte stream is still smaller (about 1.5 times for zlib, 2.0 times for lzma), because a byte stream is already dense.

### 20.3 Speed (ns per operation, warm cache, one core)

| Compiler sample | Byte stream today | Lean arrays C | DIT, shapes decoded on the fly | **DIT, shapes expanded at load** |
|:--|:-:|:-:|:-:|:-:|
| walk every operation | 20.0 | 4.1 | 14.7 | **9.6** |
| fetch one random operation | 7,077 | 71 | 96 | **88** |

Lowering program: walk 19.9 against 9.1 expanded (14.6 on the fly), random fetch 5,924 against 96 expanded (114 on the fly). The two DIT decoders give identical results on every checked operation, and the walk checksums are equal.

So the DIT walks 2.1 times faster than today's stream and fetches an operation about 80 times faster, with 20% less space. The lean arrays walk 2.3 times faster than the DIT. The extra cost of the DIT is two dependent lookups per operation (local table, then shape) and a branch on the escape. Not measured: cold reads, page faults, writing or editing, the writer's cost of ranking.

### 20.4 Decision

The code layout is the DIT with one byte tier (section 10); the lean arrays are not part of the format (decision 6).

### 20.5 Packed shape records, and hash tables and tiny pointers (2026-12-12)

**Question:** can the DIT use hash tables, or tiny pointers, to cut the walk and random-fetch time further?

**Where the time goes.** A walk reads, for each operation, its index byte, then the local table, then (in separate arrays) the shape's offset, word index, operand count and operands: a chain of dependent loads. Random fetch adds the chunk search and the rank computation.

**What was measured** (compiler sample, warm cache, one core; `bench5.c`). Every variant produces the same checksum as the previous decoder.

| Lookup of a shape | Walk, ns/op | Random fetch, ns |
|:--|:-:|:-:|
| separate arrays (section 20.3) | 8.93 | 79.3 |
| **packed 16-byte records, array index** | **4.95** | **63.8** |
| packed records through a hash table | 7.15 | 73.6 |

On the lowering program: 9.03, 5.11, 7.41 ns/op and 89.8, 71.8, 85.4 ns for fetch. The packed array lookup is the fastest in every row; the hash table costs 2.2 ns per operation and 10 to 14 ns per fetch more than indexing, even with the same packed records.

**Hash tables.** An array index is already the cheapest O(1) lookup there is: one address computation and one load. A hash table is O(1) *expected*: it adds the hash, the probe and a key comparison, and a probe can miss in the cache. It cannot beat an index when the id is already the position, which it is here. Hash tables are the right tool where the key is *content*, not position:

- the **writer** interning a shape (is this operation pattern already in `GSH`? what is its id?), a hash from shape content to shape id, built in memory, never stored;
- the **linker** and tools looking up an entity by content hash or by name across modules;
- the existing `msb_hash_dir` of the column store.

None of these is on the read path of the code arrays.

**Tiny pointers.** Tiny pointers (a hash-table technique that stores a location in a few bits, valid only together with the key) shrink *pointer size* at the price of recomputing a hash on every dereference. They do not reduce time. They also need a key to dereference with; an operation's reference to its shape has no key other than the shape itself. The references that exist here are already small: one byte for the hottest 254 shapes of a chunk, 2 bytes for the rest. The part that could shrink is the 0.61 B/op of full ids for escaped operations, and a tiny pointer would not apply to it for the reason above. So tiny pointers do not fit this layout.

**What did help.** The packed shape record: it replaces four separate loads with one, which cut the walk from 8.93 to 4.95 ns/op (1.8 times) and the random fetch by 20%. That is **4.0 times faster than today's byte stream for walking and about 113 times faster for random access**, at 0.80 times today's size. Loading costs 0.7 ms (directory and expansion) plus about 0.8 ms (packed records and local pointers) for the compiler sample, 1.0 ms plus 1.2 ms for the lowering program (the hash table in the comparison costs another 0.8 to 0.9 ms; it is not part of the layout).

---

## 21. Row layouts of the structure tables

Core tables carry identity (they feed the module's core hash). Non-core tables do not.

| Table | Core | Record | Purpose |
|:--|:-:|:-:|:--|
| `GMT` | yes | 32 | module facts (one row) |
| `GMI` | yes | 32 | imported modules |
| `GTT` | yes | 16 | types |
| `GCT` | yes | 24 | constants and data |
| `GIT` | yes | 24 | imports |
| `GVT` | yes | 24 | global variables |
| `GFT` | yes | 24 | functions |
| `GOT` | yes | 32 | operations |
| `GRA` | yes | 4 per entry | the shared array of 32-bit references |
| `GAT` | yes (keys below 0x8000) | 16 | attributes |
| `GBH` | yes | bytes | blob heap for byte constants |
| `GNT` | no | 16 | names |
| `GNH` | no | bytes | name text heap |
| `GDM` | no | 16 | debug map |

### GMT (module facts, one row, 32 bytes)

| Offset | Size | Field | Notes |
|--:|--:|:--|:--|
| 0 | 2 | version-major | module version |
| 2 | 2 | version-minor | |
| 4 | 2 | version-patch | |
| 6 | 2 | reserved | |
| 8 | 1 | profile | 0 development, 1 release, 2 bootstrap, 3 bare metal |
| 9 | 1 | endian | 0 little, 1 big, 2 erased |
| 10 | 2 | pointer-width | bits; 0 erased |
| 12 | 2 | language | source language level |
| 14 | 2 | reserved | |
| 16 | 4 | entry | function reference, or 0 for a library |
| 20 | 4 | flags | bit 0 library |
| 24 | 8 | reserved | |

### GMI (imported modules, 32 bytes)

The 32-byte core hash of the imported module. Row index is the module id.

### GTT (types, 16 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | tag |
| 1 | 1 | flags (bit 7 nominal; for `fn` bit 0 variadic) |
| 2 | 2 | reserved |
| 4 | 4 | aux (width, count, lanes, float kind, tier or layout) |
| 8 | 4 | fields-offset (index into `GRA`) |
| 12 | 4 | fields-count |

Tags: 1 int, 2 float, 3 ptr (field 0 pointee), 4 vec, 5 svec, 6 array, 7 struct, 8 handle, 9 void, 10 never, 11 fn (fields: parameter types then result), 12 union, 13 intptr.

### GCT (constants, 24 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | kind |
| 1 | 3 | reserved |
| 4 | 4 | type |
| 8 | 8 | value |
| 16 | 8 | aux |

| kind | meaning | value | aux |
|:-:|:--|:--|:--|
| 1 | int (64 bits or less) | the bits | 0 |
| 2 | float | the bit pattern | 0 |
| 3 | zero of any type | 0 | 0 |
| 4 | aggregate | offset into `GRA` | element count |
| 5 | wide int | offset into `GBH` | byte count |
| 6 | bytes (an array of bytes, for example a string or a blob) | offset into `GBH` | byte count |
| 7 | data address | row of a bytes constant | byte offset inside it |
| 8 | function address | function reference | 0 |

### GIT (imports, 24 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | kind |
| 1 | 1 | visibility |
| 2 | 2 | reserved |
| 4 | 4 | module (module reference, or the native namespace) |
| 8 | 4 | ordinal |
| 12 | 4 | type |
| 16 | 4 | name |
| 20 | 4 | reserved |

An import is identified by what it is, not by its name: a module hash plus an ordinal, or a native namespace plus an ordinal.

### GVT (global variables, 24 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | kind |
| 1 | 1 | visibility |
| 2 | 2 | flags (bit 0 secret, bits 1-3 memory tier, bit 4 zero initialized, bit 5 volatile) |
| 4 | 4 | type |
| 8 | 4 | init (constant reference, or 0) |
| 12 | 4 | alignment |
| 16 | 4 | name |
| 20 | 4 | reserved |

### GFT (functions, 24 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | calling-convention |
| 1 | 1 | visibility |
| 2 | 2 | flags (bit 0 entry, bit 1 exported, bit 2 no return, bit 3 inline hint) |
| 4 | 4 | type |
| 8 | 4 | first-op |
| 12 | 4 | op-count |
| 16 | 4 | name |
| 20 | 4 | reserved |

### GOT (operations, 32 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 8 | word (the 64-bit operation word: class, header flags, payload) |
| 8 | 4 | parent (operation reference: block, scope or function; 0 for a top-level row) |
| 12 | 4 | type (result type of the first output, or 0) |
| 16 | 4 | operand-offset (index into `GRA`) |
| 20 | 4 | value-base (value id of the first output) |
| 24 | 2 | input-count |
| 26 | 2 | output-count |
| 28 | 4 | reserved |

- Operands are stored **only** in `GRA`. The word carries the operation, its header flags, and an immediate in its payload when it fits in 32 bits; a larger immediate is a constant reference in `GRA`.
- Output *k* of an operation has value id `value-base + k`, so a reader can start at any row.
- A branch target is a block reference; the edge arguments follow it as ordinary operands, in the order of the target's parameters.
- Rows are in function order (as `GFT` says), and inside a function in reverse postorder.

### GAT (attributes, 16 bytes)

entity reference (4), key (2, keys below `0x8000` affect code generation and are core), reserved (2), value reference (4), reserved (4). For section placement, interrupt number, external link name, raw assembly text, alignment, and similar.

### GNT (names, 16 bytes)

| Offset | Size | Field |
|--:|--:|:--|
| 0 | 1 | kind |
| 1 | 1 | visibility |
| 2 | 2 | reserved |
| 4 | 4 | parent (the entity the name belongs to) |
| 8 | 4 | text-offset (into `GNH`) |
| 12 | 4 | text-length |

### GDM (debug map, 16 bytes)

target reference (4), name (4), anchor (4, for source positions, defined later), reserved (4). Maps values, blocks and operations to names and source positions.

---

## 22. Enumerations

| Field | Values |
|:--|:--|
| name kind | 1 module, 2 function, 3 global, 4 import, 5 type, 6 field, 7 value (parameter or local), 8 label, 9 constant, 10 variant |
| visibility | 0 module-private, 1 package, 2 exported, 3 foreign (FFI) |
| import kind | 1 module function, 2 module global, 3 module constant, 4 native system call, 5 native processor service, 6 native graphics operation, 7 foreign symbol |
| global kind | 1 global, 2 static, 3 constant, 4 thread local |
| calling convention | 0 Vetra, 1 C ABI, 2 interrupt handler, 3 naked, 4 graphics kernel |
| profile | 0 development, 1 release, 2 bootstrap, 3 bare metal |

---




## Native and recovery sections carried verbatim (R17)

Until their content is described by tables, the sections of version 2 that have no table of their own are carried as optional tables in the slots after the class table, in ascending kind, one row per byte (`row_size` 1), cut into chunks of at most 1 MiB:

| Section | Kind word (sub domain, kind) | Flags |
|---|---|---|
| 21 to 24 (the stream, the assembly blocks, the symbols and the target of mvc) | 2, 21 to 24 | core, optional |
| 32 to 65535 (recovery) | 2, the section kind | optional (not core) |

**Native form of the function section and of the cleartext recovery sections (ruling R18, 2026-12-14).** Two of the sections above are tables of rows now, not a byte run:

| Section | Tables (sub domain, kind) | Row |
|---|---|---|
| 21 (the function section of mvc and of the compl programs that carry it) | (2, 21) head, flags core and optional; (2, 25) string pool and (2, 26) data image, one byte for each row; (2, 27) relocations; (2, 28) functions; (2, 29) types of the functions, one byte for each row; (2, 30) operations | head: four numbers of 8 bytes (pool bytes, data bytes, relocations, functions); relocation: place and target, 8 bytes each; function: number, struct return, parameters, result, slots, types, labels, operations, 4 bytes each; operation: operation, type, destination, first, second, immediate (signed), position, 8 bytes each |
| 48 (`DCVM`) and 49 (`DCVW`) | (4, 48) the fixed part of the manifest, one row of 160 bytes; (4, 72) one row of 68 bytes for each entry (kind 2, tier 1, inner compression 1, stored length 8, raw length 8, nonce prefix 16, plaintext hash 32); (4, 49) one row of 100 bytes for each wrap record | the count of rows is the count of the section; optional, not core |

The section is written back byte for byte from its tables. A function section whose stream is not canonical (a number written longer than it has to be, a length that does not end where the content ends) is refused; a manifest or wrap list that is not canonical is carried as bytes in (2, 48) and (2, 49) instead, with both of them together, so the sections keep their order. A container that has (2, 21) with one byte for each row is the earlier form and is read as it was. The recovery sections of kinds 50 and above are encrypted segments (the text streams also compressed): a table of their rows would be the cipher text cut in pieces, so they stay one byte for each row, by design, until a recovery format that keeps its structure outside the cipher exists. The `GOT` rows for the operations of mvc (a shape table over its operations) are not made: the rows above keep the operations of the stream as they are written and the back ends read them from there.

The identity hashes cover the core ones, so a recovery module has the plain hash (without the recovery feature) in its manifest, as in version 2. A module that has no section of kind 2 to 6 (IMPI, TYPS, CNST, DATA, ENTY) marks it in the reserved field of its `GMT` row: bit k set means the section of kind k is absent, its table is empty, and the section is not written back. Every table is cut at a row boundary into chunks of at most 1 MiB; a single function whose operations alone exceed a chunk is refused.
