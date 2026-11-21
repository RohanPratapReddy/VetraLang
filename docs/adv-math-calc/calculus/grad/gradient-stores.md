# Gradient Stores: the hot path store and the cold path store of the derivative catalog

> The two persistent artifacts that the autograd engine ([autograd-engine.md](./autograd-engine.md)) and the gradient shadow tree engine ([gradient-shadow-tree-engine.md](./gradient-shadow-tree-engine.md)) read to compute gradients. Both are built from one source, [derivatives-unified.csv](./derivatives-unified.csv) (id scheme: [derivatives-id-map.md](./derivatives-id-map.md); catalog: [derivatives.md](./derivatives.md); tree: [gradient-tree-container.md](./gradient-tree-container.md)). **This document specifies stores only**: bytes, lookup, tiering, migration, verification. The engines (graph walking, matching, chain rule, emission) are not part of it and are built later on top of the API of section 20.
>
> Code: `vetra/platform/vgr_gradient_store/` (nested modules, facade `vpi.vtra`); code documents: `docs/.vetra/platform/vgr_gradient_store/INTERFACES.md` and `GAPS.md`; tests: `vetra/tests/platform/vgr_gradient_store/`.

## 1. Roles

| Store | File | Magic | Holds | Resident in |
| :--- | :--- | :--- | :--- | :--- |
| **Hot path store** | `.vgsh` | `VGSH` | the compute subset: typed row records, the id and key indexes, the formula and derivative text, the regex pattern sets, the domain table, the tree node tables; every table is a flat array with no pointers | CPU cache, GPU cache, CPU RAM, GPU RAM (section 14) |
| **Cold path store** | `.vgsc` | `VGSC` | the **complete** source: every cell of every row (entry rows, `@domain` rows, `@set` rows) in compressed row groups, plus the id index, the domain table, the tree tables with titles | cold RAM (zram or a RAM disk), NVMe, SATA SSD, HDD |

The cold store is the system of record: it reproduces the source byte for byte (section 22). The hot store is a **cache of the compute subset** that can always be rebuilt from, or checked against, the cold store; text groups of the hot store can be demoted to the cold store and promoted back (section 15). The two stores use the **same row numbering** for entry rows: row `r` is the catalog ordinal `r` (`ordinal` column) in both.

Non-goals: no autograd, no gradient shadow tree, no rule program compilation, no regex matching, no symbolic algebra; no Jacobian metadata (`GradBranchMeta` fields are engine computed, section 13).

## 2. Source contract (`derivatives-unified.csv`)

| Item | Rule |
| :--- | :--- |
| Encoding | bytes; line end is `LF` only; a `CR` byte, a NUL byte or an unterminated last line is refused (`ERR_GS_CSV_SHAPE`) |
| Row 0 | the header line, 44 names (`pid_hex` ... `vbf_hex_derivative`); stored verbatim (section 8, `header_line`); the hot and cold stores both require the same line |
| Quoting | RFC style: a cell is quoted when it starts with `"`; inside, `""` is one `"`; a quoted cell ends at the closing `"` which must be followed by `,` or the line end. A cell with an embedded line end does not occur: the line ends the row (a quote that is open at the line end is `ERR_GS_CSV_SHAPE`) |
| Cells per row | exactly 44, for every row class |
| Row classes | entry rows (cell 1 is `0x` and four hex digits; keyed by `pid_hex`), then `@domain` rows (cell 1 is `@domain`), then `@set` rows (cell 1 is `@set`), in that order and none after; another cell 1 or another order is `ERR_GS_CSV_SHAPE` |
| Entry row keys | `pid` (cell 2) = `pid_hex` (cell 1) = low 16 bits of `word32_hex` (cell 3); `bank` (cell 4) = high 16 bits; `block` (cell 5) = `pid >> 8`; `in_overflow` (cell 6) = 1 iff `pid >= 0xF000`; `ordinal` (cell 8) = row index; a mismatch is `ERR_GS_CSV_VALUE` |
| Entry row id set | ids are unique (a repeated `word32` is `ERR_GS_CSV_VALUE`); the bank is `0` in the committed file, other banks are supported by the overflow table (section 9) |
| Committed file | 48,961 entry rows, 30 `@domain` rows, 53,722 `@set` rows: 102,713 rows after the header; 84,827,711 bytes |

The generated cells 41 to 44 (`vetra_segments`, `vetra_derivative_segment`, `vbf_hex_segments`, `vbf_hex_derivative`) are cells like any other: stored as text, never interpreted by the store except for the derivative tag of cell 42 (section 10).

**Quote canonicality.** The committed file quotes cells 41, 42, 43 of the entry rows always and every other cell (of any row class) only when it contains `,` or `"`; `@domain` and `@set` rows never force a quote. The builder computes `quote_mask` (bit `c-1` set when cell `c` is quoted in every entry row, including the cells that do not need it) and checks that every other cell of every row is quoted if and only if it needs it (contains `,` or `"`). When both hold the header flag `canonical_quote` is 1 and `export_csv` reproduces the source byte for byte; otherwise the flag is 0, the cell values are still exact, and `export_csv` is refused (`ERR_GS_QUOTE_NONCANONICAL`).

## 3. Conventions shared by both stores

* Integers are little endian; offsets are bytes from the start of the image; all counts are unsigned unless a field is named signed (`i32`).
* Every checksum is **CRC32C** (`hash_crc_crc32c`, the checksum of the compression frames); the source digest is **FNV-1a 64** (`vgr_fnv` family constants: offset basis `0xCBF29CE484222325`, prime `0x100000001B3`).
* Every section except the grid blob is **one sealed segment frame** of the compression engine (`platform/vvm/compression/base/frame.vtra`: 24 byte header, no params, payload, CRC32C trailer, flags bit 0 set, codec `raw` = 0, dtype `untyped` = 255, `elem_count` = number of records of the section). The grid blob is a run of such frames (one per group, section 5). A reader therefore validates a section with `cmp_frame_read` (steps 1 to 6 of the frame validation order) before using one payload byte.
* **Payload alignment.** Every frame starts at an offset congruent to `A - 24` modulo `A`, so that its payload offset `start + 24` is a multiple of `A`. `A` is 64 for the hot store (cache line) and for every group frame in either store, and 4096 for the section frames of the cold store (page; the cold image can then be mapped from the storage tier). The bytes between frames are zero and are checked to be zero.
* All typed arrays are **flat arrays of fixed size records with offsets only** (no pointers, no hashing seeds, no process addresses): the bytes of a section are valid on any device after a plain copy.
* Nothing in an image depends on the host: no time stamps, no host names, no random values; two builds of the same source give identical bytes (section 19).

## 4. Image container (both stores)

### 4.1 Header (128 bytes at offset 0)

| Offset | Size | Field | Rule |
| ---: | ---: | :--- | :--- |
| 0 | 4 | `magic` | `0x48534756` (`VGSH`) hot, `0x43534756` (`VGSC`) cold |
| 4 | 1 | `version` | 1; another value is `ERR_GS_BAD_VERSION` (section 17) |
| 5 | 1 | `kind` | 1 hot, 2 cold; must agree with `magic` |
| 6 | 2 | `flags` | bit 0 `canonical_quote`; bit 1 `packed_groups` (some group frame is not raw); bit 2 `appendable` (hot image, section 16); other bits zero |
| 8 | 4 | `rows_entry` | entry rows (48,961) |
| 12 | 4 | `rows_total` | hot: = `rows_entry`; cold: `rows_entry + domains + sets` |
| 16 | 2 | `ncols` | 44 |
| 18 | 2 | `domains` | `@domain` rows (30) |
| 20 | 4 | `sets` | `@set` rows (53,722) |
| 24 | 2 | `group_rows` | rows per group, 128 |
| 26 | 2 | `section_count` | entries of the section table (at most 32) |
| 28 | 4 | `align` | 64 (hot) or 4096 (cold) |
| 32 | 8 | `table_off` | offset of the section table (128) |
| 40 | 8 | `table_len` | `32 * section_count + 4` |
| 48 | 8 | `total_len` | image length in bytes (hot: bytes in use; the buffer may be longer) |
| 56 | 8 | `source_len` | bytes of the source file |
| 64 | 8 | `source_fnv` | FNV-1a 64 of the source file bytes |
| 72 | 8 | `quote_mask` | section 2 |
| 80 | 8 | `colmask` | columns present in the grid (bit `c-1` = column `c`): cold `2^44-1`; hot section 7.2 |
| 88 | 8 | `grid_cols` | number of columns in the grid (population count of `colmask`) |
| 96 | 4 | `grid_groups` | groups per column: `ceil(grid_rows / group_rows)` |
| 100 | 24 | reserved | zero |
| 124 | 4 | `crc` | CRC32C of bytes 0 to 123 |

`grid_rows` is `rows_entry` for the hot store and `rows_total` for the cold store. The header is read first; any rule above that fails is `ERR_GS_BAD_HEADER` (magic: `ERR_GS_BAD_MAGIC`).

### 4.2 Section table (at `table_off`)

`section_count` entries of 32 bytes, then `u32` CRC32C of the entries.

| Offset | Size | Field | Rule |
| ---: | ---: | :--- | :--- |
| 0 | 2 | `id` | section id (section 4.3); ascending, unique |
| 2 | 1 | `flags` | bit 0 `frame` (the section is one frame); zero for the grid blob |
| 3 | 1 | reserved | zero |
| 4 | 4 | `count` | number of records (or strings, or entries); a frame's `elem_count` equals it |
| 8 | 8 | `off` | start of the frame (or of the first group frame of the blob) |
| 16 | 8 | `len` | bytes of the whole frame (blob: bytes of all group frames including padding) |
| 24 | 8 | reserved | zero |

Rules checked at open: sections lie inside `[table_off + table_len, total_len)`, ascending and without overlap, in the order of the table; each frame section satisfies the alignment rule of section 3; `count` matches the frame; the table ends exactly at `table_off + table_len`; the last section ends exactly at `total_len`.

### 4.3 Section ids

| Id | Name | Form | Hot | Cold |
| ---: | :--- | :--- | :-: | :-: |
| 1 | `header_line` | frame, payload = the CSV header line (no line end) | yes | yes |
| 2 | `grid_directory` | frame, `grid_cols * grid_groups` entries of 32 bytes (section 5.2) | yes | yes |
| 4 | `rows` | frame, `rows_entry` records of 32 bytes (section 6.1) | yes | no |
| 5 | `pid_row` | frame, `u32 x 65536` | yes | yes |
| 6 | `pid_over` | frame, `(word32 u32, row u32)` sorted by word32 | yes | yes |
| 7 | `domains` | frame, `domains` records of 64 bytes (section 12) | yes | yes |
| 8 | `domain_text` | frame, string table (section 6.3): string `i` = name of domain `i` | yes | yes |
| 9 | `domain_rows` | frame, `u32 start[domains+1]` then `u32 row[rows_entry]` | yes | yes |
| 10 | `key_index` | frame, `(key32 u32, row u32) x rows_entry` sorted by `(key32, row)` | yes | yes |
| 11 | `heads` | frame, string table of the distinct `head` values, sorted bytewise (string 0 is the empty head) | yes | no |
| 12 | `head_rows` | frame, `u32 start[heads+1]` then `u32 row[rows_entry]` | yes | no |
| 13 | `enums` | frame, string table of the distinct `pattern_kind` values, sorted bytewise | yes | no |
| 14 | `shards` | frame, one 32 byte record per pattern set shard (section 11) | yes | yes |
| 15 | `sets` | frame, one 32 byte record per `@set` row | yes | no |
| 16 | `set_text` | frame, string table: strings `2i` and `2i+1` = `regex` and `to_class` of set `i` | yes | no |
| 17 | `set_pids` | frame, `u16` pattern ids of all sets, concatenated | yes | no |
| 18 | `tree_branch` | frame, 16 byte `GradBranchRecord` records (section 13) | yes | yes |
| 19 | `tree_names` | frame, string table: strings `2b` and `2b+1` = number text and title of branch `b` | no | yes |
| 20 | `tree_leaf` | frame, `u32 x rows_entry`: branch id of the group that holds each leaf | yes | yes |
| 21 | `grid_blob` | run of group frames; **last section** of the file so that the hot image can append (section 16); id 3 is unused | yes | yes |

Ids 22 to 63 are reserved for later versions of the same format version family (section 17); a reader refuses an id it does not know when the section is marked required (every id of this version is required), so ids can only be added with a version bump.

## 5. The row group grid (cell storage of both stores)

The grid stores the text of cells, column by column, in groups of `group_rows` (128) consecutive rows; the last group has the remainder. A group frame is the unit of compression, of verification and of migration.

### 5.1 Group frame

One segment frame (section 3) with `dtype` 255, `raw_len` = `4 * n + total cell bytes` and, for a raw frame, `elem_count` = rows `n` of the group (1 to 128). A packed frame carries the element count its codec writes (the raw length in bytes); the row count `n` of a group is always known from the grid geometry (`min(128, grid_rows - 128 * group)`) and is passed to the reader:

```
raw payload (what the frame decodes to)
  u32 end[n]        end offset of cell i, counted from the first cell byte; end[i] >= end[i-1]; end[-1] = 0
  bytes cells       the cell values, concatenated, in row order (no separators, no quotes)
```

* The cell value is the **decoded** cell: quotes removed, `""` replaced by `"`. A cell may be empty (`end[i] = end[i-1]`).
* The frame codec is `raw` (0) in the hot store at build time and `raw` or `zstd` (17, level 3) in the cold store and for a packed group of the hot store; readers also accept `lz_four` (16) and `snappy` (19) frames (the extension codecs are registered on the default context at open). The packer keeps the zstd frame only when the group is at least 64 bytes and the frame saves at least 6.25 percent of the raw payload (the acceptance rule of `cmp_page_compress`), otherwise the raw frame stays; the choice is a pure function of the bytes, so it is deterministic. Measured on the committed catalog: the cold image is 18.9 MB for 84.8 MB of source (the raw cell bytes of the cold grid are about 85 MB).
* Rules at read: `cmp_frame_read` (header, checksum, known codec, ratio cap), then for the decoded payload: `raw_len >= 4n`, `end[n-1] = raw_len - 4n`, the ends non-decreasing. A violation is `ERR_GS_BAD_GROUP`.

### 5.2 Grid directory (section `grid_directory`)

`grid_cols * grid_groups` entries in **column major order** (`index = slot * grid_groups + group`; `slot` = rank of the column among the set bits of `colmask`). Each entry is the 32 byte directory entry of the compression engine (`cmp_dir_put`, `cmp_dir_ok`):

| Offset | Size | Field |
| ---: | ---: | :--- |
| 0 | 8 | `frame_ref`: offset of the group frame **inside the grid blob** (cold: always; hot: when the level is not swapped) |
| 8 | 4 | `epoch`: 1 at build; +1 at every promotion or demotion of this group |
| 12 | 1 | `level`: 0 raw (resident), 2 packed (resident), 3 swapped (not in this image; the cold store has it) |
| 13 | 1 | `flags`: bit 0 pinned, bit 1 dirty (never set by this format), bit 3 scrubbed (a swapped hot entry whose frame bytes were zeroed) |
| 14 | 1 | `codec_id` of the frame |
| 15 | 1 | zero |
| 16 | 4 | `raw_len` of the group payload |
| 20 | 4 | `frame_len` (0 when swapped) |
| 24 | 2 | `heat` (access heat, section 15) |
| 26 | 2 | `last_touch` (window counter of the last access) |
| 28 | 4 | CRC32C of bytes 0 to 27 |

Rules: `cmp_dir_ok`; level 0 or 2 requires `frame_len >= 28` and a frame that lies inside the blob (subtraction form: `frame_ref <= blob_len` and `frame_len <= blob_len - frame_ref`), 64 byte payload alignment; level 0 requires codec 0; level 2 requires a codec other than 0; level 3 requires `frame_len = 0`, `frame_ref = 0` and is refused in the cold store (a cold store holds every group); within one image, frames do not overlap.

### 5.3 Reading a cell

`cell(row, col)`: group `g = row // 128`, in-group index `i = row % 128`, `slot` from `colmask`, the entry, the frame, the decoded payload (raw: in place; packed: decoded into the caller's scratch of at least `raw_len` bytes), then `[4n + end[i-1], 4n + end[i])`. A cell is returned as a borrowed range (raw group) or as a range of the scratch (packed group); the verified check of the frame runs once per group per mount (the mount keeps one verified byte per group in a caller supplied slice).

## 6. Typed tables (shared definitions)

### 6.1 Row record, 32 bytes (`rows`, hot only)

| Offset | Size | Field | Source cell |
| ---: | ---: | :--- | :--- |
| 0 | 4 | `word32` | 3 (`bank << 16 | pid`) |
| 4 | 4 | `ordinal` | 8 |
| 8 | 4 | `key32` | 18 (parsed from 8 lowercase hex digits) |
| 12 | 4 | `source_line` | 19 |
| 16 | 2 | `pid` | 2 |
| 18 | 2 | `head_sym` | 28 (index into `heads`) |
| 20 | 1 | `domain_id` | 7 (index into `domains`) |
| 21 | 1 | `kind` | 15: 0 `Rule`, 1 `Row` |
| 22 | 1 | `pattern_kind` | 26 (index into `enums`) |
| 23 | 1 | `confidence` | 27: 0 `strong`, 1 `medium`, 2 `weak` |
| 24 | 1 | `arity` | 29 (255 when the cell is empty; a value above 254 is `ERR_GS_CSV_VALUE`) |
| 25 | 1 | `block` | 5 |
| 26 | 1 | `flags` | bit 0 `in_overflow` (6), bit 1 `has_derivative` (cell 17 not empty), bit 2 `has_hex_derivative` (cell 44 not empty and not `none`), bit 3 `has_pattern_regex` (the row's pid is in some set), others zero |
| 27 | 1 | `deriv_tag` | section 10 |
| 28 | 4 | reserved | zero |

Every typed field is derived from a cell and **formatted back to the same text** when the hot store is verified (section 22): `pid_hex` is `0x` + 4 uppercase hex digits, `word32_hex` is `0x` + 8 uppercase hex digits, `key32` is 8 lowercase hex digits, decimal cells have no sign, no leading zero and no space. The builder refuses (`ERR_GS_CSV_VALUE`) a source whose text is not the canonical form of its value, so a typed table never hides a text difference. The cells of the row that have no typed field are in the grid.

### 6.2 Numbers

Hex cells are parsed strictly (digits `0-9A-F` for pid cells, `0-9a-f` for key cells; no prefix other than `0x` where stated); decimal cells accept `0` or a non zero digit followed by digits (at most 18 digits).

### 6.3 String table form

`u32 count; u32 off[count + 1]; bytes`. String `i` is `bytes[off[i] .. off[i+1])`; `off[0] = 0`; the offsets are non-decreasing and `off[count]` is the byte count that follows. Strings are compared bytewise where a table is sorted.

## 7. Hot path store layout (`.vgsh`)

### 7.1 Order of sections in the file

`header (128)`, `section table`, then the sections of the Hot column of section 4.3 in id order. The core group (every typed section except the sets, the grid directory and the grid blob) is what a point lookup, an id lookup, a domain scan and a head dispatch touch; it is designed to sit in the CPU L2 or the GPU cache. The text group (grid directory, grid blob, sets, set text, set pids) is RAM resident and is the part that tiering demotes. Sizes are in section 23.

### 7.2 Columns held by the hot grid

`colmask` bits for the cells that carry **formula and derivative text**: 16 `expression`, 17 `derivative`, 41 `vetra_segments`, 42 `vetra_derivative_segment`, 44 `vbf_hex_derivative`. Hot typed fields cover the rest of the compute subset (cells 1 to 8, 15, 18, 19, 26 to 29). The remaining cells (the part, chapter and group names 9 to 14, the domain copies 20 to 25, the regex cells 30 to 40, `vbf_hex_segments` 43) are held by the cold store only; the sets are in the hot typed tables (section 11) and in the cold grid.

Hot coverage after build, cell by cell: cells `{1 to 8, 15 to 19, 26 to 29, 41, 42, 44}` of every entry row are reproducible from the hot store alone; cells 2, 3, 7, 20 to 25 of every `@domain` row; cells 1, 2, 8, 15, 16, 17, 18 of every `@set` row.

### 7.3 Cost of a lookup (design numbers)

| Operation | Touches |
| :--- | :--- |
| id to row | `pid_row[pid]` (4 bytes, one cache line); bank not zero: binary search of `pid_over` |
| row record | 32 bytes (two records per cache line) |
| key to rows | binary search of `key_index` (17 probes for 48,961 rows), then the equal run |
| head dispatch | `head_rows`, `heads` (CSR): the rows of a head are contiguous in ordinal order |
| formula text | `grid_directory` entry (32 bytes) + one group payload (raw: in place) |

## 8. Cold path store layout (`.vgsc`)

`header (128)`, `section table`, then the sections of the Cold column in id order. Section frames are 4096 payload aligned (section 3); the grid blob starts on a 4096 payload boundary. The grid holds **all 44 columns of all 102,713 rows**. Sizes (committed file, measured, section 23): the raw cell bytes are about the source size; with the packer the blob is a fraction of it.

Row numbering in the cold grid: entry rows `0 .. rows_entry-1`, `@domain` rows `rows_entry .. rows_entry+domains-1`, `@set` rows after that (source order). The `shards` table holds, for every shard, the cold row range of its set rows.

Device classes of the cold tier: cold RAM (a RAM backed file or a zram backed tier), NVMe, SATA SSD, HDD. The image is the same for all of them; the **access plan** (read unit, prefetch, whether to keep the image packed) differs (section 14.4).

## 9. Id to row lookup

* `word32 = (bank << 16) | pid`. Valid when `bank != 0xFFFF` (an invalid word is `ERR_GS_RANGE`) and the id is not in `0xFF00`-`0xFFFF` as a pid of bank 0 (those are system ids; a lookup answers not found).
* Bank 0: `row = pid_row[pid]`; `0xFFFFFFFF` means unassigned (`ERR_GS_NOT_FOUND`). The table has 65,536 entries (256 KB).
* Other banks: binary search of `pid_over` (sorted by `word32`, no duplicates; empty for the committed catalog). Bank 0 ids never appear in `pid_over`.
* `pid_row` and `pid_over` must agree with the rows (every row's `word32` maps to its own row; every `pid_row` entry that is not `0xFFFFFFFF` is in range and points at a row with that pid); deep verify checks both directions.
* The leaf ordinal is not stable across catalog rebuilds; the id is. The row number of a store is only meaningful with that store.

## 10. Derivative expression and formula storage

Per entry row, in the hot grid (all cells exact text): `expression` (16), `derivative` (17), `vetra_segments` (41, the `[form, ...]` list), `vetra_derivative_segment` (42), `vbf_hex_derivative` (44). The hot row record carries `deriv_tag`, the tag at the start of cell 42:

| `deriv_tag` | Cell 42 starts with | Meaning (derivatives-id-map.md section 7) | Count (committed) |
| ---: | :--- | :--- | ---: |
| 0 | (empty cell) | none | 0 |
| 1 | `#exact` | translated derivative, checked against a central difference | 762 |
| 2 | `#approx` | Taylor polynomial | 61 |
| 3 | `#lookup` | 33 knot table | 1,456 |
| 4 | `#numeric` | central difference with `h = cbrt(eps) * max(|x|, 1)` | 46,682 |
| 255 | any other text | kept as text; counted by the verify report | 0 |

`formula(row)` returns borrowed ranges of the five cells plus the tag; the part of cell 42 after the tag and one space is the executable derivative segment (the engines own its interpretation). The VBF hex of cell 44 is kept as text (`none` or lower case hex); the store never converts it.

## 11. Pattern sets and regex pattern shards

The `@set` rows are the deduplicated regular expressions sharded for `PatternSet` (derivatives-regex.md): cell 2 shard name, cell 8 index in the shard, cell 15 kind, cell 16 regex, cell 17 `to_class`, cell 18 pattern ids (space separated `0xHHHH`, uppercase).

**Shard record (32 bytes, section `shards`):**

| Offset | Size | Field |
| ---: | ---: | :--- |
| 0 | 1 | `name_len` (1 to 15) |
| 1 | 1 | `kind`: 0 `flat`, 1 `chain`, 2 `text`, 3 `name`, 4 `name-weak` (another kind text is `ERR_GS_CSV_VALUE`) |
| 2 | 2 | reserved, zero |
| 4 | 4 | `first_set`: index of the shard's first set (hot: into `sets`; both stores also keep `first_row`) |
| 8 | 4 | `count` |
| 12 | 4 | `first_row`: cold grid row of the shard's first set row |
| 16 | 16 | `name` (zero padded) |

Shards are ordered by first appearance in the source; their set rows are contiguous (a shard whose rows are not contiguous is `ERR_GS_CSV_SHAPE`); a shard holds at most 4,000 sets in the committed file (the `PatternSet` bound is 4,096; larger shards are `ERR_GS_LIMIT`).

**Set record (32 bytes, section `sets`, hot):**

| Offset | Size | Field |
| ---: | ---: | :--- |
| 0 | 4 | `index` (cell 8) |
| 4 | 4 | `pid_first`: index into `set_pids` |
| 8 | 4 | `pid_count` |
| 12 | 2 | `shard` |
| 14 | 2 | reserved, zero |
| 16 | 16 | reserved, zero |

The regex and `to_class` strings are strings `2i` and `2i+1` of `set_text`. `set_pids` holds the 16 bit ids of the cell 18 list in order; bank is 0 for all of them (the cell form `0xHHHH` is bank 0; a longer id text is `ERR_GS_CSV_VALUE`). A pid that is not an entry row's pid is accepted (a pattern may reference a retired id; deep verify counts them in the report).

Lookups: `set_count`, `shard_count`, `shard(i)`, `set(i)` (record, regex range, class range, pids range), `pattern_ids_of(row)` is not stored (the engines build it from `set_pids` when needed; the flag `has_pattern_regex` says whether a row appears at all).

## 12. Domain table

The 30 `@domain` rows (29 domains plus `RESV`). **Domain record (64 bytes, section `domains`):**

| Offset | Size | Field | Cell |
| ---: | ---: | :--- | :--- |
| 0 | 2 | `first_pid` | 2 (`0xHHHH`) |
| 2 | 2 | `last_pid` | 3 |
| 4 | 1 | `first_block` | 21 (`0xHH`) |
| 5 | 1 | `blocks` | 22 |
| 6 | 2 | `capacity` | 23 |
| 8 | 2 | `assigned` | 24 |
| 10 | 2 | reserved, zero | |
| 12 | 4 | `free` (**signed**: `PROB` is `-1425`) | 25 |
| 16 | 1 | `code_len` (1 to 15) | 7 |
| 17 | 15 | `code` (zero padded) | 7 |
| 32 | 4 | `name_off` | 20 (offset into `domain_text` bytes, derived from the table) |
| 36 | 4 | `name_len` | |
| 40 | 4 | `entries`: entry rows whose domain is this one | derived |
| 44 | 4 | `rows_start`: index of its first row in `domain_rows` | derived |
| 48 | 16 | reserved, zero | |

`domain_id` of a row is the index of the record whose `code` equals cell 7. The domain of a pid is `pid >> 8` looked up in the block ranges for pids below `0xF000`; for the overflow range `0xF000`-`0xF7FF` it is the row's own `domain_id`. `domain_rows` lists the rows of each domain in ascending ordinal; the sum of `entries` equals `rows_entry`. Iteration by domain = a contiguous run of `domain_rows`.

## 13. Gradient tree node tables

The tree of gradient-tree-container.md (root, part, chapter, group, leaf) derived from cells 9 to 14. Branch ids are assigned level by level (root 0, then parts in source order, then the chapters grouped by their part, then the groups grouped by their chapter), so the children of a branch are contiguous.

**Branch record (16 bytes = `GradBranchRecord`):** `leaf_lo u32` (first leaf ordinal), `leaf_hi u32` (one past the last), `parent u16` (root: 0), `first_child u16`, `child_count u16` (a group has none: its children are leaves), `meta_id u16` (always 0: `GradBranchMeta` is computed by the engine; the store has no source for jacobian, cost class or tier hints).

Rules at build: the rows of each part, chapter and group are contiguous in source order (else `ERR_GS_CSV_SHAPE`); the number text (`9`, `11`, `13`) is unique per node and its title (`10`, `12`, `14`) is the same on every row of the node; at most 65,535 branches (`ERR_GS_LIMIT`). Committed catalog: 1 + 540 + 1,004 + 2,938 = 4,483 branches. `tree_leaf[r]` is the group branch of leaf `r`. `tree_names` (cold) holds the number text and the title of every branch (the root has two empty strings).

## 14. Device placement as capability probes

The stores never assume a topology. Placement is computed from a **capability record** (the record of `platform/vvm/memory/capability.vtra`: tier mask, GPU device count, memory limit, NVMe and zram presence, probe or injected source) and from the sizes of the sections. A probe that fails is an absence in the record, never an error.

### 14.1 Targets

| Placement target | Tier (platform/vvm/memory/tiers) | Fallback when absent |
| :--- | :--- | :--- |
| CPU cache (L2 or L3) | `VMT_CACHE` 0 | CPU RAM |
| GPU cache (L2 or shared memory) | `VMT_CACHE` 0 with the device mask bit | GPU RAM, then CPU RAM |
| GPU RAM | `VMT_VRAM` 1 | CPU RAM |
| CPU RAM | `VMT_DRAM` 2 | packed in CPU RAM, then the cold store |
| Cold RAM (zram, RAM disk) | `VMT_ZRAM` 4 | storage tier |
| NVMe, SATA SSD, HDD | `VMT_STORAGE` 5 with a device class | the file as it is, read through |

`vmt_chain_next` (the fallback chain of memory-safety 4.4) orders the fallbacks; the plan is a pure function of the capability record and the sizes, so a record can be injected for tests and for hosts with no probe (no GPU, no NVMe, no zram: everything lands in CPU RAM and the file).

### 14.2 Placement plan

| Section class | Sections | Preferred | Rule |
| :--- | :--- | :--- | :--- |
| `core` | 4 to 14, 18, 20 (hot) | cache (tier 0) when the core size is at most one quarter of the cache budget, else GPU RAM when a device exists and the caller asked for a device image, else CPU RAM | the core is mounted as one flat copy: the bytes are the device image |
| `text` | grid blob and sets (hot) | CPU RAM; demoted per group under pressure (section 15) | |
| `cold` | cold image | cold RAM when the capability record has zram or a RAM backed tier and the image fits within 5 percent of RAM, else storage | storage device class from the probe |

### 14.3 GPU images

A device image is **the unmodified bytes of the core sections**: a copy of the `rows`, `pid_row`, `key_index`, `domains`, `domain_rows`, `heads`, `head_rows`, `tree_*` payloads (each is a flat array with offsets only). The id lookup on a device is one indexed load (`pid_row`), the key lookup a binary search; no hash table, no pointer fix-up. Transferring the image needs the unified memory controller (`platform/vvm/unified_memory`); this host has no device, so the store builds the plan, the section list and the sizes and leaves the transfer to the controller (the staging copy is a plain byte copy; the fallback is the CPU RAM mount of the same bytes). The cache residency of a section is a hint (`madvise`-like) and is recorded in the plan only.

### 14.4 Storage device class

| Class | Probe | Access plan (read unit, prefetch) |
| :--- | :--- | :--- |
| 1 NVMe | block device name starts with `nvme` | read unit 4096, prefetch 2 groups |
| 2 SATA SSD | `queue/rotational` = 0, not NVMe | read unit 4096, prefetch 4 groups |
| 3 HDD | `queue/rotational` = 1 | read unit 1 MiB, prefetch 16 groups (sequential runs), packed image preferred |
| 4 cold RAM | zram or ram disk name | read unit 4096, prefetch 1 group |
| 0 unknown | no answer (network or overlay file systems, containers) | read unit 4096, prefetch 2 groups |

The probe reads `/proc/self/mountinfo`, takes the device of the longest mount point that is a directory prefix of the path (a source that is not under `/dev/` answers nothing), strips the partition suffix (`nvme0n1p2` to `nvme0n1`, `sda1` to `sda`) and reads `/sys/block/<device>/queue/rotational`. Every step is optional; a failure leaves the class 0.

## 15. Promotion and demotion

Unit: one group frame of the hot grid (`level` 0 raw, 2 packed, 3 swapped). The decision function is `cmp_tier_decide` of the compression engine with the default policy `cmp_policy_default` (raw to packed under pressure when idle, packed to swapped under deepen pressure or after the archive time, promotions by heat; emergency pressure may demote any idle group); the store adds only the mapping `scan` to `packed` (text groups have no scan-capable codec).

* **Heat.** `gs_touch(group)` increments `heat` (`cmp_heat_hit`) and sets `last_touch` to the window counter given by the caller; `gs_decay` decays `heat` by the idle windows (`cmp_heat_decay`). Counters are 16 bit and saturate; they are part of the directory entry and re-sealed with the entry CRC. Because every entry carries its own CRC32C inside the directory frame, the frame CRC does not change when a valid entry is replaced by another valid entry (the CRC of a message followed by its own CRC is constant): the entry CRC is the guard of an entry, the frame CRC guards the rest of the frame; `gs_hot_seal` rewrites the frame CRC anyway and migration steps call it.
* **Pressure.** `pressure_permille(used, budget)` over the hot blob (`vmt_pressure_permille`); the budget is the text group budget of the placement result.
* **Demote raw to packed.** Re-encode the group frame with the packer (section 5.1) and replace it in the blob. **Demote packed to swapped.** Mark the entry swapped (`level` 3, `frame_len` 0, `frame_ref` 0, `scrubbed` flag) and zero the old frame bytes; allowed only when a cold store exists whose group is **byte identical after decode** (the decoded end offsets and cell bytes of the first `n` rows of the cold group, compared byte by byte; the cold group of the boundary column group holds more rows than the hot one, so only the prefix is compared and promoted). **Promote swapped to raw or packed.** Take the frame from the cold store (decode and verify; re-encode raw for level 0), append it to the end of the hot blob, patch the directory entry (epoch + 1).
* **Capacity.** The hot image carries `capacity` bytes of free room after `total_len`; append fails with `ERR_GS_DST_TOO_SMALL` when it is full. `compact` rebuilds the blob without the dead frames (deterministic: groups in directory order), which also rewrites the directory offsets, the section table entry, `total_len` and the header CRC.
* **Atomicity.** A migration step is: write the new frame bytes, then the directory entry (single 32 byte entry with its own CRC), then the header fields. A reader that sees an entry whose CRC is wrong refuses (`ERR_GS_BAD_DIRECTORY`); a torn step never exposes half a frame because the entry is switched last. (The store is single writer; concurrent readers are the engine's concern, with the epoch field as the validation token as in `cmp_seg_read_begin`.)

## 16. Hot image growth

The hot image buffer may be larger than `total_len` (flag `appendable`): only the grid blob grows (it is the last section). Section table entry of the blob, `total_len`, header CRC and table CRC are rewritten by every append and compact. All typed sections are immutable after build.

## 17. Versioning and compatibility

* `version` is 1 for this format. A reader accepts exactly the versions it knows; a larger version is `ERR_GS_UNSUPPORTED`, a smaller or zero version is `ERR_GS_BAD_VERSION`. A new version may add sections (ids 22 to 63) and may reinterpret reserved fields; every reserved field is zero in version 1 and checked to be zero, so a version 1 reader never accepts bytes that a later writer would have used.
* `rows_entry`, `domains`, `sets`, `ncols` and the column list come from the source; the store is **rebuilt** when the catalog changes. Ids are permanent, so a rebuilt store maps every unchanged id to the same data; rows may move.
* `source_len` and `source_fnv` bind an image to its source; `verify_source` compares them with a given source buffer (the staleness check).
* Banks: ids with `bank != 0` are supported by `pid_over`; `0xFFFF` is invalid.
* A hot image and a cold image are paired when their `source_fnv`, `source_len`, `rows_entry`, `domains`, `sets` and `group_rows` are equal; a migration between unpaired images is refused (`ERR_GS_INCONSISTENT`).

## 18. Hostile input rules

A store file is untrusted bytes. `open` performs the structure walk before any payload read, all arithmetic is in the subtraction form (`a <= limit - b`), all counts are bounded:

| Limit | Value |
| :--- | :--- |
| image length | at most 4 GiB (`ERR_GS_LIMIT` above) |
| `rows_entry`, `sets` | at most 2^22 |
| `ncols` | exactly 44 (this format version) |
| `domains` | at most 255 |
| `group_rows` | exactly 128 |
| `section_count` | at most 32 |
| group frame raw length | at most 1,049,088 bytes (`128 * (4 + 8192)`: a cell above 8 KiB is `ERR_GS_LIMIT`) |
| string table count | at most 2^22; offsets non-decreasing |
| branches | at most 65,535 |

* Every frame passes `cmp_frame_read` (checksum included) before use; the header CRC, the section table CRC and every directory entry CRC are checked at open; the frame CRC of a group is checked on first use (and by `verify`).
* Reserved fields must be zero; padding must be zero; the image must end exactly at `total_len`; trailing bytes are refused.
* A lookup never indexes outside a section: row, column, group, string index are range checked (`ERR_GS_RANGE`) before the offset arithmetic; a table entry that points outside its target (a `pid_row` row above `rows_entry`, an `end` offset above the payload) is `ERR_GS_BAD_GROUP` or `ERR_GS_INCONSISTENT`, not a trap.
* Packed groups: the decoder gets `max_out = raw_len` bounded by the 1,049,088 byte limit; the ratio cap of the codec catalog applies.
* `verify` (deep) re-derives every typed table from the cells where the cold store is present, and checks the hot store alone for self consistency (section 22).
* No store call allocates; every output goes to a caller supplied slice; no call blocks.

## 19. Determinism

Two builds of the same source with the same options give identical bytes: no timestamps, no host data, no hash seeds, sorted tables with total orders (`key_index` by `(key32, row)`, `heads` and `enums` bytewise), deterministic codec choice (section 5.1), group order and column order fixed. The test suite builds twice and compares.

## 20. API (library, `$import: $ps::vgr_gradient_store;`)

All functions return an `int64` status (0 success, otherwise a code of section 24) and give values through out parameters. Names are in `docs/.vetra/platform/vgr_gradient_store/INTERFACES.md`; the groups:

| Group | Functions (prefix `gs_`) |
| :--- | :--- |
| build | `build_prepare` (stage the source, parse every typed field, measure sets and tree), `build_hot`, `build_cold` (with or without packed groups), `build_size_hint` |
| mount | `open` (borrow an image of either kind, validate structure and every section frame), `set_cache` (one packed group decode cache), `sec_has`, `sec_payload`, `sec_size`, `sec_items`, `verify_sections`, `verify_tables`, `verify_deep`, `verify_pair`, `verify_source` |
| id lookup | `find_word`, `find_pid`, `row_get` |
| key and head | `find_key` (first index and run length), `key_at`, `head_find`, `head_run`, `head_row_at` |
| formula | `formula_cell` (expression, derivative, segments, derivative segment, hex derivative), `formula_tag`, `cell_get` and `cell_copy` (any column of a mounted image), `hot_cell_text`, `hot_domain_text`, `hot_set_text` (text of the covered cells formatted back from the typed tables) |
| iterate | `domain_get`, `domain_code`, `domain_name`, `domain_rows`, `scan_ordinals`, `scan_pids` |
| sets | `shard_get`, `set_get`, `set_text` (regex and to_class), `set_pid` |
| tree | `branch_get`, `branch_name` (cold), `leaf_branch` |
| tiering | `place_sections` (placement from a capability record), `classify_storage`, `base_block_name`, `mount_device`, `probe_storage`, `class_rule`, `core_sizes`, `pressure`, `touch`, `decay`, `decide_level`, `demote_group`, `promote_group`, `sweep`, `hot_seal`, `hot_compact`, `hot_free` |
| export | `export_header`, `export_group` (cold to source lines, or one dump line per cell), `export_work_bytes` |

**Command line tool** (`vetra/platform/vgr_gradient_store/tool/`, built by `gradient_store.sh`): a `.vtra` program whose command is the first argument and whose files are inherited descriptors (3, 4, 5) so that no path handling is needed: `build-both` (stdin source; stdout hot image; descriptor 3 cold image), `verify` (3 hot, 4 cold, 5 source), `export-csv` (3 cold), `dump-cold` (3 cold), `dump-hot` (3 hot), `lookup W...` (3 hot), `stats` (3 hot, 4 cold), `migrate-check` (3 hot, 4 cold) and `probe PATH`.

## 21. Memory model of the implementation

Nothing allocates inside the library: every function takes slices. Tools obtain buffers from the host (`io_alloc`, anonymous pages) sized from the input: the source (84.8 MB), the cell index (two `u32` per cell: 36 MB), the output images. Hot mount: no copy of the image (borrow); cold mount: borrow; text access through `scratch` slices provided by the caller.

## 22. Verification: nothing missing, cell by cell

1. **Cold export.** `export_csv_rows` of the cold store reproduces the source file **byte for byte** (header line, every cell of every row, quoting by the canonical rule of section 2); the test compares with `cmp`.
2. **Oracle dump.** An independent AWK program (character state machine, not the builder's scanner) reads the source and prints `row<TAB>col<TAB>escaped value` for the cells under test; the store tool prints the same lines from the store (`dump-cold`, `dump-hot`, one line per cell, the escape of `\`, tab and line feed); the two outputs are compared with `cmp`. Run for all 44 columns of all rows of the cold store and for the hot column set of the hot store (typed fields formatted back, text cells from the grid).
3. **Row count and id check.** Entry rows, domain rows, set rows counted by class against `grep -c`; every `pid_hex` of the source found by `find_pid` and every `word32` by `find_word`, mapping to the row whose `pid_hex` cell equals it; every pid not in the source is not found.
4. **Pair check.** `verify_pair(hot, cold)`: for every entry row the hot typed fields formatted equal the cold cells; for every hot column the hot group text equals the cold group text; sets and domains likewise.
5. **Structure check.** Hostile frame tests on a small image (every truncation, every single byte flip, reserved bytes, version, kinds, directory entries, string tables): no trap, every flip refused by `verify_deep` or harmless to the cells it did not touch.
6. **Determinism.** Two builds equal; hot and cold built from the same file in two orders equal.

## 23. Measured sizes (committed catalog)

Measured by `run_full.sh` on the committed catalog (84,827,711 byte source): hot image 36,747,176 bytes (of which the typed core is about 8.9 MB before the text groups, the five hot text columns and the pattern sets making up the rest), cold image 18,866,600 bytes (44 columns of 102,713 rows, zstd packed groups), 48,961 entry rows, 30 domain rows, 53,722 set rows in 16 shards, 70,531 pattern ids, 1,283 distinct heads, 9 pattern kinds, 4,483 tree branches. Build time of both images from the source: about 41 seconds on one core; deep verify of both and the pairing check: about 36 seconds; export of the cold store to source bytes: 9 seconds; migration of every hot group (pack all, swap all out, promote all back, pair check): about 32 seconds. The sizes are outputs of the build, not part of the format.

## 24. Error codes (band `E12560..E12579`)

| Code | Name | Meaning |
| ---: | :--- | :--- |
| E12560 | `ERR_GS_BAD_MAGIC` | the image does not start with a known magic |
| E12561 | `ERR_GS_BAD_VERSION` | version zero or unknown smaller version |
| E12562 | `ERR_GS_BAD_HEADER` | header field outside its rule, reserved nonzero, header CRC |
| E12563 | `ERR_GS_BAD_TABLE` | section table rule, alignment, overlap, count mismatch |
| E12564 | `ERR_GS_SECTION_CHECK` | a section frame fails the frame rules or its CRC |
| E12565 | `ERR_GS_BAD_GROUP` | a group payload violates section 5.1 |
| E12566 | `ERR_GS_BAD_DIRECTORY` | a directory entry violates section 5.2 |
| E12567 | `ERR_GS_CSV_SHAPE` | source: cell count, quote, row class order, contiguity |
| E12568 | `ERR_GS_CSV_VALUE` | source: a cell value outside the rules of section 2 or 6 |
| E12569 | `ERR_GS_LIMIT` | a count or size above the limits of section 18 |
| E12570 | `ERR_GS_RANGE` | row, column, group, string or id outside its range |
| E12571 | `ERR_GS_NOT_FOUND` | id, key or name not present |
| E12572 | `ERR_GS_DST_TOO_SMALL` | the caller's output slice is too small |
| E12573 | `ERR_GS_INCONSISTENT` | typed table and cells disagree, or two images are not paired |
| E12574 | `ERR_GS_WRONG_KIND` | an operation on the wrong kind of image |
| E12575 | `ERR_GS_NOT_RESIDENT` | the group is swapped out of this image |
| E12576 | `ERR_GS_QUOTE_NONCANONICAL` | export refused (section 2) |
| E12577 | `ERR_GS_IO` | the host refused a read or a write |
| E12578 | `ERR_GS_TIER_STATE` | a migration step that the group level does not allow |
| E12579 | `ERR_GS_UNSUPPORTED` | a newer version, a bank or a feature this build does not have |

Zero is success; negative numbers are never produced; compression frame statuses (`ERR_CMP_*`, band `E8380..E8399`) pass through unchanged where the frame engine is the source.
