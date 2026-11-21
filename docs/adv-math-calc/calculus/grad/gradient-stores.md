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

Non-goals: no autograd, no gradient shadow tree, no rule program compilation, no regex matching. The derivative metadata (`GradBranchMeta`, jacobian shape and sparsity, cost) is derived at build time from the cells by the fixed rules of section 25 (a few hundred lines of lexer, parser, differentiation by the basic rules and cost count, not a symbolic algebra system); incremental rebuild is section 26 and the crash safe save is section 27.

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
| 4 | 1 | `version` | 2 (a reader accepts 1 and 2; 0 is `ERR_GS_BAD_VERSION`, above 2 `ERR_GS_UNSUPPORTED`; section 17) |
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
| 100 | 24 | reserved (version 1: zero; version 2: section 25.10) | version 2: `u16` reader version needed (2), `u16` `meta_rules` (1), `u32` symbolic rows, `u32` numeric fallback rows, `u32` not applicable rows, `u32` rows with agreement flag 1, `u32` zero |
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

Rules checked at open (the ids ascend, except that the grid blob, id 21, is always the last entry: version 2 adds the ids 22 to 24 before it): sections lie inside `[table_off + table_len, total_len)`, ascending and without overlap, in the order of the table; each frame section satisfies the alignment rule of section 3; `count` matches the frame; the table ends exactly at `table_off + table_len`; the last section ends exactly at `total_len`.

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
| 22 | `row_meta` | frame, `rows_entry` records of 32 bytes (section 25.8); version 2 | yes | yes |
| 23 | `row_numeric` | frame, one 32 byte record per numeric fallback row (section 25.8); version 2 | yes | yes |
| 24 | `branch_meta` | frame, 8 byte `GradBranchMeta` records, one per distinct value (section 25.9); version 2 | yes | yes |

Ids 25 to 63 are reserved for later versions of the same format version family (section 17); a reader refuses an id it does not know when the section is marked required (every id of this version is required), so ids can only be added with a version bump.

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

**Branch record (16 bytes = `GradBranchRecord`):** `leaf_lo u32` (first leaf ordinal), `leaf_hi u32` (one past the last), `parent u16` (root: 0), `first_child u16`, `child_count u16` (a group has none: its children are leaves), `meta_id u16` (version 1: always 0; version 2: the index of the branch in `branch_meta`, section 25.9: the jacobian kind, cost class, compile policy and tier hint are derived at build time from the rows of the branch, section 25).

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

* `version` is 2 (add-only over version 1: sections 22 to 24 and the header bytes 100 to 123, section 25.10). A reader accepts the versions it knows (1 and 2); a larger version is `ERR_GS_UNSUPPORTED`, a smaller or zero version is `ERR_GS_BAD_VERSION`. A new version may add sections (ids 22 to 63) and may reinterpret reserved fields; every reserved field is zero in the version that reserves it and checked to be zero, so a reader never accepts bytes that a later writer would have used (a version 1 reader refuses a version 2 image).
* `rows_entry`, `domains`, `sets`, `ncols` and the column list come from the source; the store is **rebuilt** when the catalog changes (from scratch, or incrementally, section 26: the result is the same bytes). Ids are permanent, so a rebuilt store maps every unchanged id to the same data; rows may move.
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
| metadata | `meta_row` (classify one row: `GsMtRec`), `meta_row_get`, `meta_numeric_get`, `meta_branch_get`, `verify_meta` (section 25) |
| update | `build_reuse`, `update_build`, `update_same_source`, `diff_rows` (section 26) |
| save | `save_files`, `save_recover` (section 27) |

**Command line tool** (`vetra/platform/vgr_gradient_store/tool/`, built by `gradient_store.sh`): a `.vtra` program whose command is the first argument; the file commands below the list take paths (`build-files`, `update-files`, `recover-files`, `copy-save`, `dump-meta` reads descriptor 3), the others use inherited descriptors (3, 4, 5): `build-both` (stdin source; stdout hot image; descriptor 3 cold image), `verify` (3 hot, 4 cold, 5 source), `export-csv` (3 cold), `dump-cold` (3 cold), `dump-hot` (3 hot), `lookup W...` (3 hot), `stats` (3 hot, 4 cold), `migrate-check` (3 hot, 4 cold), `dump-meta` (3 hot or cold: the metadata lines of section 25.11), `probe PATH`, and the path commands `build-files CSV HOT COLD`, `update-files OLD_HOT OLD_COLD CSV HOT COLD`, `recover-files HOT [COLD]`, `copy-save SRC DST` (each save command takes a last argument `die:N` for the fault injection of section 27).

## 21. Memory model of the implementation

Nothing allocates inside the library: every function takes slices. Tools obtain buffers from the host (`io_alloc`, anonymous pages) sized from the input: the source (84.8 MB), the cell index (two `u32` per cell: 36 MB), the output images. Hot mount: no copy of the image (borrow); cold mount: borrow; text access through `scratch` slices provided by the caller.

## 22. Verification: nothing missing, cell by cell

1. **Cold export.** `export_csv_rows` of the cold store reproduces the source file **byte for byte** (header line, every cell of every row, quoting by the canonical rule of section 2); the test compares with `cmp`.
2. **Oracle dump.** An independent AWK program (character state machine, not the builder's scanner) reads the source and prints `row<TAB>col<TAB>escaped value` for the cells under test; the store tool prints the same lines from the store (`dump-cold`, `dump-hot`, one line per cell, the escape of `\`, tab and line feed); the two outputs are compared with `cmp`. Run for all 44 columns of all rows of the cold store and for the hot column set of the hot store (typed fields formatted back, text cells from the grid).
3. **Row count and id check.** Entry rows, domain rows, set rows counted by class against `grep -c`; every `pid_hex` of the source found by `find_pid` and every `word32` by `find_word`, mapping to the row whose `pid_hex` cell equals it; every pid not in the source is not found.
4. **Pair check.** `verify_pair(hot, cold)`: for every entry row the hot typed fields formatted equal the cold cells; for every hot column the hot group text equals the cold group text; sets and domains likewise.
5. **Structure check.** Hostile frame tests on a small image (every truncation, every single byte flip, reserved bytes, version, kinds, directory entries, string tables): no trap, every flip refused by `verify_deep` or harmless to the cells it did not touch.
6. **Determinism.** Two builds equal; hot and cold built from the same file in two orders equal.
7. **Metadata oracle.** `oracle/meta_dump.awk` against `dump-meta` (section 25.11): every row, branch and count line equal on the committed catalog; the small fixtures and the hostile texts (section 25.12) in `run.sh`.
8. **Incremental rebuild.** For every kind of change (a corrected cell, a removed set row, an appended entry row, the same source) the update of the old stores is byte identical to the full build of the new source and rebuilds only the groups that changed (section 26).
9. **Crash safe save.** The kill after each step 1 to 13 for one file and for the pair, the power loss variant, the concurrent reader (section 27).

## 23. Measured sizes (committed catalog)

Measured by `run_full.sh` on the committed catalog (84,827,711 byte source): hot image 36,747,176 bytes (of which the typed core is about 8.9 MB before the text groups, the five hot text columns and the pattern sets making up the rest), cold image 18,866,600 bytes (44 columns of 102,713 rows, zstd packed groups), 48,961 entry rows, 30 domain rows, 53,722 set rows in 16 shards, 70,531 pattern ids, 1,283 distinct heads, 9 pattern kinds, 4,483 tree branches. Build time of both images from the source: about 41 seconds on one core; deep verify of both and the pairing check: about 36 seconds; export of the cold store to source bytes: 9 seconds; migration of every hot group (pack all, swap all out, promote all back, pair check): about 32 seconds. The sizes are outputs of the build, not part of the format.

## 24. Error codes (band `E12560..E12599`)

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
| E12580 | `ERR_GS_META_ABSENT` | a metadata read on an image of the first format version (section 25.10) |
| E12581 | `ERR_GS_JOURNAL` | the journal of a save exists (a second writer or an unrecovered crash, section 27) |
| E12582 | `ERR_GS_SAVE_VERIFY` | the temporary file read back differs from the image that was written (section 27) |
| E12583 | `ERR_GS_UPDATE_BASE` | the old images of an incremental rebuild are not a paired hot and cold store (section 26) |

Zero is success; negative numbers are never produced; compression frame statuses (`ERR_CMP_*`, band `E8380..E8399`) pass through unchanged where the frame engine is the source.

## 25. Derivative metadata: jacobian shape and sparsity, partial formula reference, cost, tier hints (add-only, format version 2)

The catalog has no column for the Jacobian or the cost of a row. This section derives them **at build time** from the cells the source has: the `expression` (16), the `derivative` (17), the `kind` (15) and the tag of cell 42, by a sequence of small functions that apply the basic rules of the catalog (sum, difference, product, quotient, power, chain rule, the table of known elementary derivatives of `derivatives.md`). Where no rule applies the derivative is taken numerically (central difference, section 25.6). Nothing is estimated by hand: every number is a function of the source bytes (determinism, section 19).

Background used (standard results, no library): the cost of a derivative program as the weighted operation count of its expression DAG with shared subexpressions counted once, and the memory as the number of its temporaries (Griewank and Walther, *Evaluating Derivatives*, chapters 2 to 4); the Jacobian sparsity pattern as the structural non-zero pattern, found by differentiating symbolically and keeping the entries that are not the constant zero (Curtis, Powell and Reid; Gebremedhin, Manne and Pothen); the central difference with the step `h = cbrt(eps) * max(1, |x|)` that balances truncation error `O(h^2)` against rounding error `O(eps / h)` (Nocedal and Wright, *Numerical Optimization* section 8.1; *Numerical Recipes* section 5.7), with the Richardson estimate `|D(2h) - D(h)| / 3` of the truncation term.

### 25.1 Methods

| `method` | Name | Meaning | Rows (committed catalog) |
| ---: | :--- | :--- | ---: |
| 1 | `symbolic` | the derivative is derived by the rules (a `Row` whose expression parses and has a rule for every call) or defined by the rule text (a `Rule` row whose right hand side parses) | 2,668 |
| 2 | `numeric_fallback` | the expression parses and every call can be evaluated but at least one call has no derivative rule (`floor`, `sign`, `min`, `fmod`, ...): the derivative value at a probe point is computed by the central difference | 18 |
| 0 | `not_applicable` | the cells hold no function to differentiate (prose, a theorem, a name) or the function cannot be evaluated: no number is invented | 46,275 |

The rows with `method` 0 are not an error: 93 percent of the catalog is prose (section 10 of `derivatives-id-map.md`); the engine computes them at run time with the `#numeric` segment of cell 42 (`deriv_tag` 4). Reasons of `method` 0 (`reason`): 1 the text is not a formula (a character outside the alphabet of 25.2): 10,773; 2 it does not parse: 34,012; 3 a call has no rule and cannot be evaluated: 186; 4 no probe point inside the domain: 0; 5 the rule text on the right hand side does not parse: 1,304; 6 empty text; 7 too large (more than 512 tokens, 256 expression nodes or 16 inputs).

### 25.2 Steps one and two: lexer and parser

Alphabet: the space; numbers `digits [. digits] [e|E [+|-] digits]` (a number is at most `1e300`); names `[A-Za-z_][A-Za-z0-9_]*` followed by any number of `'` (a prime is part of the name: `f'` is another name than `f`); the operators `+ - * / ( ) ,` and `**`. Any other byte (a colon, a bar, a word separator that is not a space, `^`) makes the row `not_applicable` with reason 1. Grammar (precedence climbing, `- x ** 2` is `- (x ** 2)`, `**` is right associative):

```
expr = term { ("+" | "-") term }       term  = unary { ("*" | "/") unary }
unary = ("-" | "+") unary | power      power = atom [ "**" unary ]
atom  = number | name | name "(" expr [ "," expr ] ")" | "(" expr ")"
```

`e` and `pi` (not followed by a parenthesis) are the constants. A call has one or two arguments; `pow(a, b)` is the power; a call of a name of the function table (25.3) must have its argument count; any other called name is an **opaque call** (the function symbol of a rule: `f(x)`, `g(f(x))`). A name that is not a constant and not called is an **input**; the inputs are numbered in order of first appearance, at most 16. For a `Rule` row only the right hand side is parsed, in the mode where the called opaque names are inputs too (the operands of the rule). The text of the derivative cell of a `Row` (mode free) is parsed only for the agreement flag (25.7).

Nodes live in a pool: kind (number, variable, e, pi, negation, sum, difference, product, quotient, power, call, opaque call), two children, an argument count, a function id and a value; children have smaller indexes than their parent, so every later step is a pass over the indexes (no recursion over shared nodes). Nodes 0 to 3 are the constants 0, 1, 2, 3.

### 25.3 Table of known functions

| Ids | Names | Arguments | Evaluated | Rule | Weight |
| :--- | :--- | ---: | :-: | :-: | ---: |
| 1 to 6 | `exp`; `ln`, `log` (natural); `log2`; `log10`; `sqrt`; `cbrt` | 1 | yes | yes | 20 (`sqrt` 4) |
| 7 to 12 | `sin cos tan cot sec csc` | 1 | yes | yes | 20 |
| 13 to 15 | `asin acos atan` with the aliases `arcsin arccos arctan` | 1 | yes | yes | 20 |
| 16 to 21 | `sinh cosh tanh coth sech csch` | 1 | yes | yes | 20 |
| 22 to 24 | `asinh acosh atanh` with `arsinh arcsinh`, `arcosh arccosh`, `artanh arctanh` | 1 | yes | yes | 20 |
| 25, 26 | `abs` `fabs`; `sigmoid` `sigma` `logistic` | 1 | yes | yes | 1; 24 |
| 27 to 31 | `sign floor ceil round trunc` | 1 | yes | **no** | 1 |
| 32 to 36 | `atan2 hypot fmin`(`min`) `fmax`(`max`) `fmod` | 2 | yes | **no** | 20 (`min`, `max` 1) |
| 37 to 40 | `erf erfc Gamma`(`gamma`, `tgamma`) `lgamma` | 1 | no | yes | 60 |
| 41 | `digamma` `psi` | 1 | no | no | 60 |

Evaluation is done by `float_kernel` of the store (basic IEEE operations only: exp by range reduction and a Taylor polynomial, ln by the `atanh` series, sine and cosine by reduction to `[-pi/4, pi/4]`, arctangent by two halvings, square root by Newton steps, powers with integer exponent up to 64 by repeated multiplication and otherwise `exp(b ln a)` for `a > 0`): the same bits on every host, about 1e-15 relative accuracy on the probe ranges. A value is **bad** when it is not finite or its magnitude is 1e22 or more (NaN, infinity and overflow are one state); a division by zero is bad; every node with a bad operand is bad.

### 25.4 Step four: the partial derivatives

For every input `i` one pass over the parse nodes in index order computes `D[n]`, the derivative node of node `n`, with `i` as the variable of differentiation:

| Node | Derivative |
| :--- | :--- |
| number, `e`, `pi` | `0` |
| variable | `1` for input `i`, else `0` |
| `-a` | `-a'` |
| `a + b`, `a - b` | `a' + b'`, `a' - b'` |
| `a b` | `a' b + a b'` |
| `a / b` | `(a' b - a b') / b ** 2` |
| `a ** b`, `b` a number `n` | `n a ** (n - 1) a'` |
| `a ** b`, `b'` is `0` | `b a ** (b - 1) a'` |
| `a ** b`, `a'` is `0` | `a ** b ln a b'` (without `ln a` when `a` is `e`) |
| `a ** b` | `a ** b (b' ln a + b a' / a)` |
| `f(u)`, `f` known | `f'(u) u'` with `f'` from the table below |
| `g(u)`, `g` opaque, one argument | `g'(u) u'` with `g'` an opaque node |

Known derivatives `f'(u)`: `exp` itself; `ln` `1/u`; `log2` `1/(u ln 2)`; `log10` `1/(u ln 10)`; `sqrt` `1/(2 sqrt(u))`; `cbrt` `1/(3 cbrt(u) ** 2)`; `sin` `cos(u)`; `cos` `-sin(u)`; `tan` `1 + tan(u) ** 2`; `cot` `-(1 + cot(u) ** 2)`; `sec` `sec(u) tan(u)`; `csc` `-csc(u) cot(u)`; `asin` `1/sqrt(1 - u ** 2)`; `acos` its negative; `atan` `1/(1 + u ** 2)`; `sinh` `cosh(u)`; `cosh` `sinh(u)`; `tanh` and `coth` `1 - f(u) ** 2`; `sech` `-sech(u) tanh(u)`; `csch` `-csch(u) coth(u)`; `asinh` `1/sqrt(u ** 2 + 1)`; `acosh` `1/sqrt(u ** 2 - 1)`; `atanh` `1/(1 - u ** 2)`; `abs` `sign(u)`; `sigmoid` `f(u) (1 - f(u))`; `erf` `(2/sqrt(pi)) exp(-u ** 2)`; `erfc` its negative; `Gamma` `Gamma(u) digamma(u)`; `lgamma` `digamma(u)`.

**Smart constructors** (the only simplification): a sum or difference drops a zero operand (`0 - b` is `-b`), a product with a zero operand is `0` and drops a one, a quotient with a zero numerator is `0` and drops a divisor one, a negated `0` is `0`. A **rule is missing** when any call node of the expression is a known function without rule (`sign floor ceil round trunc`, the two argument functions, `digamma`) or an opaque call with two arguments.

The partial for input `i` is a non-zero node, or the constant 0. **`affects`**, the sparsity pattern, is the bit set `{ i : partial i is not the node 0 }` over the inputs: bit `i` says that input `i` affects the single output (`n_out` is 1: an expression row is a scalar function of its inputs, so its Jacobian is `1 x n_in`).

### 25.5 Step six: cost, memory, depth

Over the nodes reachable from the non-zero partials (shared nodes counted once): `ops` is the sum of the weights, `mem` the number of reachable nodes that are not number, variable, `e`, `pi`, `depth` the longest path in nodes. Weights: negation, sum, difference, product 1; quotient 4; power with a number exponent 4, otherwise 24; a call the weight of 25.3; opaque call 0 (an operand of the rule, supplied by the caller); number, variable, `e`, `pi` 0. **`cost`** (`CostClass` of `gradient-tree-container.md` section 4): 2 `C2_Special` when a reachable call is `erf erfc Gamma lgamma digamma`; else 0 `C0_Arith` when `ops` is at most 4; else 1 `C1_Elementary`; 4 `C4_Iterative` for a numeric fallback (non closed form); 255 (unknown) for `not_applicable`. **`tier`** (`$vmem` tier hint): 0 for a symbolic row of class 0 or 1 with `ops` at most 64; 2 for the other symbolic rows and every numeric fallback; for `not_applicable` by the tag of cell 42: 4 for `#numeric`, 2 for `#exact #approx #lookup`, 5 for none.

For a `Rule` row the measured DAG is the parse tree of the right hand side (its own arithmetic: `f'(x) + g'(x)` costs 1).

### 25.6 Step eight: the numeric fallback

Probe points `p` in order: 0.5, 1.5, 0.25, 2.5, 0.75, 3.5. Every input takes the value `p`, the primary input (the input called `x`, else the first) is shifted. For the first probe `k` whose four values `f(p + h)`, `f(p - h)`, `f(p + 2h)`, `f(p - 2h)` are not bad:

```
h     = cbrt(eps) * max(1, |p|)      eps = 2 ** -52,  cbrt(eps) = 6.0554544523933395e-6
d     = (f(p + h) - f(p - h)) / (2 h)                     the stored derivative value
d2    = (f(p + 2h) - f(p - 2h)) / (4 h)
bound = |d2 - d| / 3  +  eps (|f(p + h)| + |f(p - h)|) / (2 h)
```

`h` is a deterministic function of `p` alone (the constant of the `#numeric` segment of cell 42). The bound is the Richardson estimate of the truncation error `c h^2` plus the rounding error of the two function values; it is an estimate, not a guarantee (near a kink such as the one of `floor` it is large, which is how the stored number says that the point is not smooth). The row stores `p` (as the probe index), `h`, `d` and `bound` as IEEE binary64 bit patterns. `ops` is `2 F + 6` with `F` the weight of `f` (two evaluations, a difference, a product and a quotient), `mem` and `depth` (plus 2) those of `f`, `jac` is 9 (`NumericOnly`), `affects` is the set of inputs that occur in `f` (structural dependence only: flag bit 2) and `tier` 2. When no probe point works the row is `not_applicable` with reason 4.

### 25.7 Step nine: the row record

`gs_meta_row` classifies one row in this order: a `Rule` row parses its right hand side (`method` 1, `jac` 0 `StructuralRule`, `rule` 10, `n_in` the operands, `affects` all of them); a `Row` parses the expression, then: rule missing and evaluable and at least one input: numeric fallback; rule missing otherwise: reason 3; else symbolic with `jac` 1 (`Scalar`) for fewer than two inputs and 3 (`Dense`, `R^n -> R`) for two or more. `rule` is the top node of the expression: 1 constant, 2 variable, 3 sum or negation, 4 product, 5 quotient, 6 power, 7 chain (a call whose argument is not a plain variable), 8 elementary (a call of a plain variable), 9 opaque call, 10 structural rule.

**Partial formula reference.** The formula of the partial with respect to the primary input is the text of cell 17 of the same row (and its executable segment, cell 42): the record keeps the index of the primary input (`primary`, 255 when there is none) and the **agreement flag**: when the text of cell 17 parses (mode free, every name evaluates to the probe value, an opaque call is bad) and the derived partial is evaluable, both are evaluated at the first probe point where both are finite and compared with the tolerance `|a - b| <= (1 + |b|) / 10^6`: flag 1 agrees (333 rows of the catalog), 2 differs (70 rows: the catalog text defines another object, for example `k**n * e**(k*x)` is the n-th derivative and `u'` is the derivative of another function), 0 not checked (2,265 rows: the text does not parse or a function cannot be evaluated). The flag never changes the stored derivative; it tells an engine whether the catalog text and the rules say the same.

### 25.8 Record layouts (section ids 22 to 24)

**`row_meta` (22), 32 bytes per entry row in row order (hot and cold, byte identical):**

| Offset | Size | Field |
| ---: | ---: | :--- |
| 0 | 1 | `method` (0, 1, 2) |
| 1 | 1 | `jac`: `JacobianKind` 0 `StructuralRule`, 1 `Scalar`, 3 `Dense`, 9 `NumericOnly`, 255 unknown (add-only value of the enum) |
| 2 | 1 | `n_in` inputs (at most 16) |
| 3 | 1 | `n_out` (1; 0 for `not_applicable`) |
| 4 | 1 | `rule` (25.7) |
| 5 | 1 | `cost` (`CostClass` 0 to 4, 255 unknown) |
| 6 | 1 | `tier` (0, 2, 4, 5) |
| 7 | 1 | `primary` input index (255 none) |
| 8 | 4 | `affects` sparsity bit set (bit `i` = input `i`) |
| 12 | 4 | `ops` (saturating) |
| 16 | 2 | `mem` (saturating) |
| 18 | 2 | `depth` (saturating) |
| 20 | 1 | `flags`: bits 0 and 1 agreement (0, 1, 2; 3 is invalid), bit 2 structural dependence only, other bits zero |
| 21 | 1 | `reason` (0 when `method` is not 0; 1 to 7 otherwise) |
| 22 | 2 | zero |
| 24 | 4 | `fd_index`: index in `row_numeric` for `method` 2, else `0xFFFFFFFF` |
| 28 | 4 | zero |

**`row_numeric` (23), 32 bytes per numeric fallback row, ascending by row:** `u32 row`, `u32 probe` (0 to 5), `u64 h`, `u64 d`, `u64 bound` (binary64 bit patterns). **`branch_meta` (24), 8 bytes per distinct value:** the `GradBranchMeta` of `gradient-tree-container.md` section 4: `u8 jacobian`, `u8 cost`, `u8 compile`, `u8 tier_hint`, `u16 domain_policy` (0), `u16` zero.

### 25.9 Branch metadata

The branch record keeps `meta_id`: the index of its `GradBranchMeta` in `branch_meta`. The record of branch `b` is computed from the row records of its leaves (`leaf_lo .. leaf_hi - 1`): `jacobian` the most frequent known `jac` (the smallest on a tie; 255 when no leaf has one); `cost` the maximum known `cost` of the leaves (4 when none is known: the leaves are computed at run time by the numeric segment); `compile` 0 `EagerAtBuild` when at least half of the leaves are symbolic, else 1 `LazyOnFirstUse` when any leaf is symbolic or numeric, else 2 `InterpretOnly`; `tier_hint` 0 for cost 0 or 1, 2 for cost 2 or 3, 4 for cost 4. The distinct records are stored once, in the order of first use by branch id, and branches share them (the committed catalog has 17 for its 4,483 branches). `domain_policy` is 0 (no domain data in the source).

### 25.10 Format version, header and checks

The format version is **2** (add-only). A reader accepts versions 1 and 2 (`ERR_GS_UNSUPPORTED` above 2, `ERR_GS_BAD_VERSION` for 0); an image of version 1 has none of the sections 22 to 24, every reserved header byte zero, `meta_id` 0, and answers `ERR_GS_META_ABSENT` to the metadata reads; a writer always writes version 2. Header bytes 100 to 123, reserved in version 1, hold in version 2: `u16` the reader version needed (2), `u16` `meta_rules` (1: the version of the rules of this section; a larger value is `ERR_GS_UNSUPPORTED`), `u32` rows `symbolic`, `u32` `numeric_fallback`, `u32` `not_applicable` (their sum is `rows_entry`), `u32` rows whose agreement flag is 1, `u32` zero. Section order: ids ascend in the table except that the grid blob (21) stays the **last** section (the hot image appends to it), so a version 2 table reads `... 18, (19 cold), 20, 22, 23, 24, 21`. Both stores hold all three sections; the pair check (section 22) compares them byte for byte.

`gs_verify_meta` (part of `gs_verify_tables`): every record inside its ranges and with zero padding; the counts equal the header; the numeric table is ascending by row and linked both ways with the rows of method 2; every `meta_id` is in range; the `branch_meta` entry of every branch equals the aggregate recomputed from the row records, and the table has no unused entry.

### 25.11 Verification against the independent oracle

`vetra/tests/platform/vgr_gradient_store/oracle/meta_dump.awk` re-implements section 25 in awk (strings and recursion instead of byte offsets and node passes, the awk library functions instead of `float_kernel`) and prints the lines of the store tool command `dump-meta`: one line per entry row with the 14 integer fields, the numeric rows, one line per branch and the counts. `oracle/meta_compare.awk` compares the two dumps: every field of every row, every branch line and the counts are equal; for the 18 numeric rows the probe index is equal and the stored central difference (micro units) and bound (pico units) agree within `1 + 1e-6 |v|` and `8 + 1e-3 |b|`. The committed catalog: 53,463 lines, all equal.

### 25.12 Hostile texts

The lexer, parser and evaluator treat the cells as untrusted text: a byte outside the alphabet, an unbalanced parenthesis, a missing operand, a call with three arguments, a number whose exponent is above 300, more than 512 tokens, more than 256 nodes, more than 16 inputs, a division by zero, a negative base with a fractional exponent and a result of magnitude 1e22 or more all end in a `not_applicable` row with a reason (or a bad value that makes the probe point unusable), never in a trap; no function allocates (fixed arrays) and every index is checked against its bound before use. The tests feed each of these texts.

## 26. Incremental rebuild after a catalog change (add-only)

The catalog changes by adding, correcting and retiring rows; ids are permanent (section 17), rows may move. A rebuild from scratch costs about 42 seconds; an update touches only what changed.

### 26.1 Rule

`gs_update_build(b, old_hot, old_cold, hot_dst, cold_dst, pack, ...)` takes the build state prepared on the **new** source (`gs_build_prepare`: the source is parsed and every typed table and the metadata derived from it, which is cheap) and the two mounted old images, which must be paired (`ERR_GS_UPDATE_BASE` otherwise). It builds the new images exactly as `gs_build_hot` and `gs_build_cold` do, except for the group frames of the grid (the expensive part: building the group and packing it with zstd): for every (column, group) the old image is consulted at the **same position**; the old frame is copied byte for byte when

1. the old group exists with the same row count,
2. it is resident (hot: raw; cold: packed, or raw when its payload is under 64 bytes, where the packer never packs, so the packer's own decision would be the same), and
3. it decodes to exactly the payload bytes the new source gives (the old frame is verified by its CRC32C while it is loaded).

Every other group is built and packed again. Because the frame of a group is a pure function of its payload bytes and the packing rule (section 5.1), **the result is byte identical to the full build of the new source** (the tests compare with `cmp`), including after an old hot image went through migration (its non raw groups are rebuilt as raw, which is what the full build writes). The id tables, the key index, the metadata sections and the header are derived from the new source in both cases, so ids are stable by construction: an unchanged id maps to the same data, a row that moved has a new ordinal and a new row number only.

A change that does not move rows (a corrected cell, a retired row kept as a tombstone, rows appended at the end) rebuilds only the groups that contain the changed rows (and the last group when the row count changed). A row inserted or removed in the middle moves every later row, so every group from there on differs and is rebuilt; this is a property of the layout (128 consecutive rows per group), not of the update. The source binding (`source_len`, `source_fnv`) of the old image says whether the source changed at all: `gs_update_same_source` is true when the new source equals the bound one, and then every group is copied.

### 26.2 Report

The tool prints `hot_groups_reused G rebuilt R` and the same for the cold image. `GsUpdateStats` holds the four counts.

### 26.3 Row level diff

`gs_diff_rows(old_cold, new_cold, wordv, hit, ...)` matches the entry rows of the old and the new cold store by id (`word32`): `added` (only in the new), `removed` (only in the old), `moved` (the ordinal differs), `changed` (a cell other than `ordinal` and `source_line`, which are positions, differs), `unchanged` (same id, same ordinal, equal cells). A row at the same ordinal whose 44 groups were all copied is unchanged without reading a cell; only the other rows are compared, column by column with the rows ascending (one group decode per column run). Domain rows (cells 1 2 3 7 20 to 25) and set rows (cells 1 2 8 15 to 18) are compared by position inside their class; the difference of the counts is `set_rows_added` or `set_rows_removed`. The tool command `update-files` prints the report.

## 27. Crash safe save (add-only)

`gs_save_files(path_a, image_a, path_b, image_b, count, die_at, work)` saves one store file or the pair (hot then cold) so that after a crash at **any** point the files are exactly the old ones or exactly the new ones, never a mix, and a reader that has the old file open or opens it during the save sees complete content. The protocol (POSIX: `open` with create-exclusive, `write`, `fsync`, `link`, `rename`, `unlink`):

| Step | Action |
| ---: | :--- |
| 1, 2 | create `PATH.jrn` with `O_EXCL` (a second writer, or a crash that was not recovered, is `ERR_GS_JOURNAL`) and write the journal: magic `VGSJ`, version 1, count, per file the new length, the CRC32C and the FNV-1a 64 of the new content and whether the file existed, and the CRC32C of the journal (the CRC32C alone is not enough here: every frame of an image ends with its own CRC32C, so the CRC32C of a whole image barely depends on its content; two different images of the same length can share it, which the tests found) |
| 3 | `fsync` the journal and the directory |
| 4, 5, 6 | write `PATH.tmp` (a new file in the same directory, so the rename is atomic), `fsync` it, `fsync` the directory |
| 7 | read each temporary file back and compare length, CRC32C and FNV-1a 64 with the journal (`ERR_GS_SAVE_VERIFY`; the temporary files and the journal are removed) |
| 8 | hard link the old file to `PATH.bak` (the rollback copy; a link, so the old inode lives on for the readers that have it open) |
| 9, 10 | `rename` the temporary file over the file, for each file in turn (the commit points) |
| 11, 12, 13 | `fsync` the directory, remove the journal, remove the backups |

`gs_save_recover(path_a, path_b, count, work, &outcome)` decides from the journal and the checksums of the files: no journal or a torn one (it does not match its own checksum: the save never reached its first rename) removes the temporary files and backups (outcome 0 for no journal, 2 for a torn one); a valid journal where every file is already the new content or has a complete verified temporary file **rolls forward** (renames what is left; outcome 1); otherwise **rolls back** (a file that was already replaced goes back from `PATH.bak`, or is removed when it did not exist; outcome 2). Recovery is idempotent (every action tests its precondition), so a crash during recovery is repaired by running it again. The pair is one transaction: a journal with two entries rolls both files forward or both back.

Fault injection: `die_at = N` makes the process end with status 137 (no cleanup, as under `kill -9`) right after step N. The tests kill the save after each of the 13 steps, for one file and for the pair, run the recovery and check that the files are byte identical to the old set or to the new set (steps 1 to 4: old; 5 to 13: new), that no temporary, backup or journal file is left, and that a power loss variant (a temporary file truncated before the recovery) rolls back. A reader test keeps a descriptor open on the old file across a complete save and reads the old bytes from it while a new open reads the new bytes.

Not covered: a host that reorders or loses `fsync` (a disk that lies), and two writers that bypass the journal. The temporary files and the journal live next to the target file (same file system).

### 27.1 Measured (committed catalog, format version 2)

Hot image 38,314,920 bytes, cold image 20,443,560 bytes (the metadata adds 1,566,752 + 576 + 136 bytes to each; the cold image grows by 1.6 MB, the hot one likewise). Build of both images from the source: about 42 seconds (the metadata costs under one second). Incremental update after one corrected cell: 1,914 of 1,915 hot groups and 35,331 of 35,332 cold groups copied, one row reported changed, about 21 seconds (the source is still parsed and every typed table derived; the time saved is the grid encoding), result byte identical to the full build. Whole gate `run_full.sh`: about 12 minutes.
