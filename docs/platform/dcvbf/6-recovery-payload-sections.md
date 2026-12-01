# DCVBF: THE ENCRYPTED RECOVERY SECTIONS (`RSRC` TO `RTX2`)

- **NOTE**: This file defines the **plaintext** layout of kinds 50 to 59 of DCVBF 2.0, as it is before inner compression and encryption ([`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)). The sections are built on the **uid model** of VBF v2: plain VBF holds no names, every recovery row is keyed by the **uid** of the core thing it describes, names are stored **once** in a name table keyed by uid, and all text lives in two compressed text streams. Encodings are those of VBF: canonical `ULEB`/`SLEB`, sorted or dense arrays, sparse key columns delta coded as `key - previous - 1` (the first key absolute), delta coded node columns as `node - previous`. Canonical-form rules of [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) apply: minimal integers, sorted tables where stated, an empty section is omitted, no hash table is ever stored.
- **NOTE (codes)**: the node kinds, trivia kinds and positions, literal kinds, identifier roles and attribute tags of this file are the **16-bit construct codes** of the owner's code tables (Appendix A for Parts I and II, Part III for the syntax elements with the top nibble `0x8`). A code is written `0xHHHH`; for the one-byte items below the stored byte is the item byte of the named category (for example the stored role byte `2` is category `0x3` item `2`, code `0x8302`). The 8-bit dtype tag and the 8-bit container tag are **attributes of type nodes** (value type `tag_byte`) and never appear in plain VBF. Releasing the table as `ast_schema 1` is **PENDING CONVENTION (R14-DCV2-01)**; `ast_schema 0x7F` is reserved for test schemas.
- **NOTE (status)**: DESIGN. The sizes are MEASURED by the prototype toolchain on `convert.vtra` (including `RAST` and `RMAP`, which answers R14-DCV2-08); the byte examples are COMPUTED by the prototype from this layout. The prototype made several choices that the contract left open (the variable-to-value mapping, the source-only roles, the registry codes for compound assignment, `imp_ref` and one-line blocks, and the meaning of an `RMAP` row); they are the defaults of this file until the owner decides (**PENDING CONVENTION (R14-DCV2-11)**, [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 10.1). The worked module is in [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md).

## Table of Contents

1. [Common Conventions](#1-common-conventions)
2. [`RSRC` (50): Source Files and Layout](#2-rsrc-50-source-files-and-layout)
3. [`RMAP` (51): Source Map](#3-rmap-51-source-map)
4. [`RNAM` (52): The Name Table Keyed by uid](#4-rnam-52-the-name-table-keyed-by-uid)
5. [`RTRV` (53): Comments and Documentation](#5-rtrv-53-comments-and-documentation)
6. [`RLIT` (54): Literal Spellings](#6-rlit-54-literal-spellings)
7. [`RAST` (55): The Source Tree](#7-rast-55-the-source-tree)
8. [`RIMP` (56): Imports](#8-rimp-56-imports)
9. [`RRES` (57): Residue](#9-rres-57-residue)
10. [`RTX1` (58) and `RTX2` (59): The Text Streams](#10-rtx1-58-and-rtx2-59-the-text-streams)
11. [Cross-Section Consistency Rules](#11-cross-section-consistency-rules)
12. [Cross-Links](#12-cross-links)

---

# 1. Common Conventions

| Item | Rule |
| :--- | :--- |
| uids | a **uid** is the position of a thing in the canonical enumeration of the module ([`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)); stored as a canonical `ULEB` of the 64-bit value (at most 5 bytes below `2^32`; the upper 32 bits exist only with feature `UID64`) |
| node ids | preorder indices over the whole forest of `RAST` (all files), starting at 0; used by `RMAP`, `RTRV`, `RRES`, `RIMP` |
| file index | position in `RSRC` (files sorted by name bytes); `RAST` lists one root per file in the same order |
| names | **never stored at a use site**: a tree node refers to a name with a `uid_ref` attribute; the name is in `RTX1` segment S1, owned by the row of `RNAM` with that uid |
| text | **no string is stored inline** in a structure section: spellings, comments, file names, tool lines, layout inserts, attribute texts and import texts are strings of the text streams (Section 10), found by position |
| spans | byte offsets into the **original** file bytes (level 2 text), not into the canonical text |
| paths | logical names only, after `--remap-path-prefix`; no absolute path, user or host name |
| no empty sections | a section with no content is omitted; the `DCVM` list matches |

## 1.1 The DCVBF uid Space

The recovery tables are keyed by an enumeration that **extends the core uids**. It is reproducible from the decoded core alone, so the tables can be checked against the core. The ranges are contiguous and in this order:

| Order | Range | Content |
| :-: | :--- | :--- |
| 1 | `[0, E)` | entities, imports first (the entity table rows; `E = I + L`) |
| 2 | `[E, E + T)` | types: `E` plus the `TYPS` id |
| 3 | `[E + T, E + T + F)` | struct and union fields in `TYPS` order, the field index inside each type |
| 4 | per function entity in uid order | its values (`nvals` of them, value number = position) followed by its blocks (`nblocks` of them); `nvals` and `nblocks` come from the decoded flow table |
| 5 | from `core_uid_count` on | **source-only** items: first the residue entries of `RRES` (uid `core_uid_count + index`), then other source-only names (module path segments, enum variants, generic parameters, aliases, attribute and macro names, lifetimes) in first-occurrence order of `RAST` |

`core_uid_count` is the size of the first four ranges. If it reaches `2^32` the module declares `UID64` and every uid here is a `ULEB` of the 64-bit value.

# 2. `RSRC` (50): Source Files and Layout

| Part | Encoding |
| :--- | :--- |
| `file_count` | `ULEB` (equals the number of file names in segment S2) |
| per file, in the order of segment S2 (sorted by name bytes) | fields below |

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `size` | `ULEB` | byte length of the original file |
| `sha256` | `bytes(32)` | SHA-256 of the original file |
| `eol` | `u8` | `0` LF, `1` CRLF, `2` CR, `3` mixed (the end-of-line style items `0x8100` to `0x8102`) |
| `flags` | `u8` | bit 0 UTF-8 BOM present (`0x8103`), bit 1 final newline present (`0x8104`), bits 2 to 7 zero |
| `canon_sha256` | `bytes(32)` | SHA-256 of the canonical formatted text; 32 zero bytes when `fidelity` is 0 |
| `fmt` | `ULEB` | index into segment S3 plus one (the formatter identity of this file); `0` none (fidelity 0) |
| `nops` | `ULEB` | number of operations of the layout script; `0` when `fidelity` is below 2 |
| ops | `nops` x `ULEB` | the layout script |

The file name is the next string of S2 (in file order), the formatter identity a string of S3. Layout script: each operation is a `ULEB` `v` with `n = v >> 2` and `kind = v & 3`:

| `kind` | Operation | Source of bytes |
| :-: | :--- | :--- |
| 0 | copy `n` bytes from the canonical text at the cursor | none |
| 1 | insert `n` bytes | the next string of segment **S6** of `RTX2` (a string of exactly `n` bytes, taken in file and operation order) |
| 2 | skip (delete) `n` bytes of the canonical text | none |
| 3 | reserved | refuse |

The inserted bytes are **not** inline in `RSRC` any more: they are text of the tier 2 stream, so a holder of tier 1 only sees the file table and never layout bytes. The cursor starts at 0; after the last operation the cursor equals the canonical text length (checked). The script is minimal when no two adjacent operations of the same kind exist. A first line starting with `#!` (`0x8004`) is a trivia item of `RTRV` (kind 4, position file start, Section 5), not a field of `RSRC`.

# 3. `RMAP` (51): Source Map

| Part | Encoding |
| :--- | :--- |
| `func_count` | `ULEB` (functions that have rows), then per function, ascending by function uid: |
| `uid_delta` | `ULEB`: the function entity uid, delta coded as `uid - previous - 1` (first absolute); every uid is a local `FUNC` entity |
| `nrows` | `ULEB` |
| rows | sorted by `(block, insn)` |
| `entity_count` | `ULEB` after all functions |
| entities | sorted by uid: `uid_delta` `ULEB`, `node` `ULEB` (the entity kind is implied by the uid range) |

Row:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `block` | `ULEB` | block index in **layout order** of the v2 flow table |
| `insn` | `ULEB` | instruction index within the block, **the terminator counted**, as in `DBGL` ([`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md)) |
| `file_delta` | `SLEB` | change of file index from the previous row of the function (first row absolute) |
| `start_delta` | `SLEB` | change of the span start byte from the previous row of the function (first row absolute) |
| `len` | `ULEB` | span length in bytes (the source span element `0x8A06`) |
| `node` | `ULEB` | node id of the `RAST` node that produced the instruction (the node origin link `0x8A07`) |

Instructions generated by the compiler without a source span (drop elaboration, inlining) are not listed; absence means "generated" (`0x8909`). **Reference compiler (compl):** it lists every instruction instead: a generated one has `len` 0, no file or start change and the node of the nearest source instruction, and an expansion table (`expansion_count`, rows `uid_delta`, `node`) follows the entities; see [`26-compl-implementation-decisions.md`](26-compl-implementation-decisions.md) Section 2b. Block and instruction indices refer to the v2 flow table: a fused compare-and-branch is one instruction, and `bounds` and `trap.if` do not split blocks, so indices differ from a v1 layout. Macro and template expansions: code produced by an expansion is mapped to the **invocation** node (`0x8903` expanded-from link); the expansion body is not stored as source (**PENDING CONVENTION R14-DCV2-07**: whether intermediate expansion trees are carried).

# 4. `RNAM` (52): The Name Table Keyed by uid

| Part | Encoding |
| :--- | :--- |
| `n_rows` | `ULEB` |
| `core_uid_count` | `ULEB`: the size of the core part of the uid space (Section 1.1), checked against the decoded core |
| rows | `n_rows` rows sorted by uid, strictly ascending |

Row: `ULEB((uid_delta << 1) | X)` with `uid_delta = uid - previous - 1` (the first uid absolute).

| `X` | Following bytes | Role |
| :-: | :--- | :--- |
| 0 | none | the role is **implied by the uid range**: entity `FUNC` or `GLOBAL` by its entity kind, a value, a block label, a field, a type |
| 1 | `role` `u8`; for role 6 a `temp_origin` `ULEB` follows | the item of category `0x3` of the owner's code table |

| `role` | Code | Meaning |
| :-: | :-: | :--- |
| 0 | `0x8300` | function |
| 1 | `0x8301` | global |
| 2 | `0x8302` | value (parameter, block parameter, result) |
| 3 | `0x8303` | block label |
| 4 | `0x8304` | field |
| 5 | `0x8305` | type |
| 6 | `0x8306` | compiler temporary with a source-visible name (a hygiene name of an expansion); the `temp_origin` code is a value of the registry below |
| 7 | `0x8307` | absent item (a source item that is not in the core) |
| 8 | `0x8308` | module path segment |
| 9 | `0x8309` | enum variant |
| `A` | `0x830A` | generic parameter |
| `B` | `0x830B` | attribute or directive name |
| `C` | `0x830C` | macro or template name |
| `D` | `0x830D` | lifetime |
| `E` | `0x830E` | alias |

**The `temp_origin` registry (R14-DCV2-04, decided 2026-12-01).** The registry is owned by the front end that writes the module (R10-DCV-03); the registry of the reference front end (`compl`) is the table below. A code names **what made the temporary**; the name itself is the spelling in the source. The set is closed and add-only; codes `0` to `63` are for the language, `64` to `127` for native front ends of other languages (their entries are in the foreign registry of `PGLM`), `128` to `255` are reserved.

| `temp_origin` | Made by | Example |
| :-: | :--- | :--- |
| 0 | the expansion of a macro or template (a hygiene name, `0x890A`) | a loop counter that a macro introduces |
| 1 | the result of a `$comptime` block that leaves a named value | the constant a `$comptime` block defines |
| 2 | a decorator parameter that the wrapper of an application binds as a constant | `$n` of `$dec: Add($n: int64 = 10)` in the wrapper of `$@Add(5)` |
| 3 | a state machine input: a field generated from a free name of a guard | `start` and `progress` of the machine of a `$stmac` |
| 4 | a member that a derive plug-in generates (`$@derive`) | a generated `eq` or `hash` method name |
| 5 | the binding of a generic parameter in an instance | `T` bound to `int64` in the instance of `pick[int64]` |
| 6 | a variable that the lowering of a source form introduces and the source shows (an iterator of a `$for`, the hidden slot of a value-returning `$if`) | the iterator of `$for` when a name is kept for diagnostics |

`compl` writes no row with `X = 1` and role 6 today (it has no macro expansion and its tree names no temporaries); the rows of the table are produced by the front ends that have the forms. A reader that finds a code outside the table keeps the row and reports it as an unknown origin; it never refuses the section for it.

The k-th row owns the k-th string of segment S1 of `RTX1`. Names are therefore stored **once**, keyed by uid, never at the use site. Rows with a uid at or above `core_uid_count` are **source-only**: first the residue entries of `RRES` (uid `core_uid_count + index`, role 7), then other source-only names in first-occurrence order of `RAST`; their `X` is 1. Names of imported entities (uid below the import count `I`) are the local alias spellings, if any; the module and selection spellings are in `RIMP`. A name is `[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes (Section 11, check 3).

Example (COMPUTED by hand): `demo_sum`, whose DCVBF uid space is entities `[0, 1)` (`sum_to`), types `[1, 3)`, no fields, function 0 values `[3, 9)` (`n` = uid 3, the constant 4, `acc` 5, `i` 6, two adds 7 and 8) and blocks `[9, 13)`:

| Row | uid | Delta | Byte |
| :-: | :-: | :-: | :-: |
| 1 | 0 (`sum_to`) | 0 | `00` |
| 2 | 3 (`n`) | `3 - 0 - 1 = 2` | `04` |
| 3 | 5 (`acc`) | `5 - 3 - 1 = 1` | `02` |
| 4 | 6 (`i`) | `6 - 5 - 1 = 0` | `00` |

Payload: `n_rows 4`, `core_uid_count 13`, then the four rows: `04 0D 00 04 02 00` (6 bytes). The strings `sum_to`, `n`, `acc`, `i` are the first four strings of S1, in row order.

# 5. `RTRV` (53): Comments and Documentation

| Part | Encoding |
| :--- | :--- |
| `item_count` | `ULEB` |
| items | sorted by `(node, position)`, stable among equals |

Item: `node_delta` `ULEB` (`node - previous_node`; the first node absolute), then `pk` `u8`:

| `pk` bits | Field | Values |
| :-: | :--- | :--- |
| 0 to 2 | position (category `0xC`, codes `0x8C00` to `0x8C05`) | `0` leading, `1` trailing on the same line, `2` inner, `3` dangling at the end of a block, `4` file start, `5` file end |
| 3 to 5 | kind (category `0x0`, codes `0x8000` to `0x8005`) | `0` line comment, `1` block comment, `2` doc comment, `3` blank lines, `4` shebang or tool line, `5` tool directive comment |
| 6 and 7 | line breaks before the unit (add-only, 2026-12-01) | `0` none, `1` a line break, `2` a blank line or more: the number of line breaks that the file had between the comment and the unit before it, kept by a writer that names the formatter `vfmt::0:0:0` in the tool line (the rebuilt canonical text depends on it); zero in every other module and always zero for kind 3 |

For kind 3 a `ULEB` count of blank lines follows; for every other kind the text (including its marker bytes or delimiters, exactly as written) is the next string of segment **S5** of `RTX2`, in `RTRV` order. Kind 5 is a line comment with tool meaning kept as written (the Part III table carries it as `RTRV` kind 0 plus an attribute; here it has its own kind so no attribute is needed).

Example (COMPUTED by hand): one leading line comment `# keep for later` on node 1. `item_count 1`, `node_delta 1`, `pk = 0 | (0 << 3) = 00`: `01 01 00`; the text `# keep for later` followed by NUL is the first string of S5.

- **Unified 64-Bit Wire Word (`CLS = 0x81`)**: In the unified 64-bit operational framing (`operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12), every operational word is `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]`:
  - `0x00`: 56-bit Error Band (`[0x00:8 | ns:24 | local:32]`, `err.vrg`, `DcvbfError` `E7680..E7699`); `0x01`–`0x80`: signals/syscalls/`$vmem`/dunders/translational/system domains/user custom IRQs.
  - **`0x81`**: DCVBF comments, docstrings, trivia & source-recovery annotations (`RTRV`/`RLIT`/`RSRC`/`RTX2`) — `bits[55:32]` carry `TRIVIA_KIND[55:52]`, `ATTACH_POS[51:49]`, `STRIPPABLE[48]`, `DCV_TIER[47:46]`, `FIDELITY[45:44]`, `TEXT_CODEC[43:42]`, `DOC_FMT[41:40]`, `DCV_SECTION[39:36]`, `SEG_OR_FLAGS[35:32]`, and `bits[31:0]` carry `[node_or_inode_id:15 | rtx2_str_or_blank_cnt:16]` or a 31-bit dense row index. Strippable in **O(1)** without altering `core_hash`.
  - **`0x82`**: Dynamic Packages (Pure Vetra, Mixed, Pure Foreign); **`0x83`**: Dynamic Imports (`IMPI`/`FRIT`/`RIMP`); **`0x84`**: Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`); **`0x85–0xFF`**: Dynamic Workspace/3rd-Party/FFI/JIT.

## 5.1 UVCF Bulk Storage & `adv-math-calc` DAG Recovery

- **UVCF (`../../conventions/unified-value-container-format.md`)**: Large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`) use 8-byte header factoring (`[Count:32 | Value:32]` + `K*N` payload) in `Domain 26` subtype `3` (`N=64`), with `compressed=1` (`[codec:16][raw_length:64][frame]`, VLZ `dict_id=1/2`), `encrypted=1` (Tier 1/2 segment AEAD), and `sealed=1` (VSEAL manifest tag `0017`).
- **`adv-math-calc` Analytical Signature & DAG Recovery**: `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)`, and `0x81`–`0x84` recover functions, `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs without losing `SEMH` `canonical_dataflow` equivalence.

# 6. `RLIT` (54): Literal Spellings

| Part | Encoding |
| :--- | :--- |
| `lit_count` | `ULEB` |
| entries | `lit_count` entries in first-use order; `lit_id` is the row index (dense) |

Entry: `kind` `u8` (category `0x2`, items `0` to `7` as below; the items 8 to `C` stay `RAST` attributes or attribute-plus-kind), then the spelling is the next string of segment **S4** of `RTX2`, in `lit_id` order.

| `kind` | Code | Literal |
| :-: | :-: | :--- |
| 0 | `0x8200` | integer |
| 1 | `0x8201` | float |
| 2 | `0x8202` | string |
| 3 | `0x8203` | char |
| 4 | `0x8204` | bytes (`b"..."`) |
| 5 | `0x8205` | C string (`c"..."`) |
| 6 | `0x8206` | format string (`f"..."`) |
| 7 | `0x8207` | doc string |

`spelling` is the exact token text: radix prefix, digit separators, escapes, suffix, quotes (the written forms also appear as attributes `0x8B02` to `0x8B06` when the tree needs them separately). Entries are unique by `(kind, spelling)`; `RAST` nodes refer to them with attribute value type `lit_ref` (tag `0x8B0E`). The numeric **value** is in the core; `RLIT` only restores the spelling.

# 7. `RAST` (55): The Source Tree

| Part | Encoding |
| :--- | :--- |
| `ast_schema` | `ULEB`: `1` = the construct registry of the owner's code tables, Parts I to III, as released with 2.0; `0x7F` is reserved for **test schemas** (not normative); further ids are R14-DCV2-09 |
| `file_count` | `ULEB`, equals `RSRC` |
| `roots` | `file_count` `ULEB` node ids |
| `node_count` | `ULEB` |
| nodes | `node_count` nodes in preorder |

Node:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `kind` | **`u16` little-endian** | the **16-bit construct code**: a construct of Parts I and II (for example `$while` = `0xC103`, bytes `03 C1`) or a Part III syntax element (`0x8500` call expression, `0x8602` block, `0x8702` array type, `0x8707` dtype tag reference, `0x8708` container reference); a fixed 16 bits is smaller than a `ULEB` for every code (2 bytes against 3) |
| `child_count` | `ULEB` | number of children; children follow in preorder after this node's attributes |
| `attr_count` | `ULEB` | number of attributes |
| attributes | `attr_count` x (`tag` `u8`, `vtype` `u8`, value) | in ascending `tag` order, each tag at most once; `tag` is the **item byte of category `0xB`** (the full code is `0x8B00 \| tag`); `0xFF` escapes to a following `u16le` full code for later extensions |

Attribute value types:

| `vtype` | Value | Encoding |
| :-: | :--- | :--- |
| 0 | unsigned | `ULEB` |
| 1 | signed | `SLEB` |
| 2 | `uid_ref` | `ULEB` uid in the full DCVBF uid space (Section 1.1); the successor of the version 1 name reference, used by tag `0x8B0F` |
| 3 | `lit_ref` | `ULEB` `lit_id` of `RLIT` (tag `0x8B0E`) |
| 4 | `imp_ref` | `ULEB` index of a statement in `RIMP` |
| 5 | `type_ref` | `ULEB` type id of `TYPS` |
| 6 | `node_ref` | `ULEB` node id |
| 7 | `text_ref` | `ULEB` index of a string of segment S7 of `RTX2` |
| 8 | flag | no value bytes |
| 9 | `tag_byte` | `u8`: the 8-bit **dtype tag** of the dtype table on a `0x8707` node, or the 8-bit **container tag** of the container table on a `0x8708` node |
| 10 | `code16` | `u16` little-endian: a construct code used as a value |

**Reference compiler (compl):** it writes the tree only on request (`--emit-tree`), under `ast_schema 1` when every file classifies (the codes come from the table generated into `bytecode/construct_words.vtra`) and under the test schema `0x7F` otherwise (text that is not Vetra); the node kinds, attributes, name rows, the shape below statements and the source map rows it writes are listed in [`26-compl-implementation-decisions.md`](26-compl-implementation-decisions.md) Section 5. Two details of this file that the reference compiler settles: the import reference attribute, which category `0xB` has no tag for, is written with the escape tag `0xFF` and the full code `0x8608`; a subscript is the index expression `0x8502` whose second child is the bracket group `0x850C`.

**Attribute `0x8B10`, line breaks before the unit (add-only, 2026-12-01; tag byte 16, value type 0).** A `ULEB` of six bits: bits 0 and 1 are the number of line breaks that the file had before the unit of the node itself (its token, or its opening delimiter), bits 2 and 3 before its closing delimiter, bits 4 and 5 before its `;`; each value is `0` none, `1` a line break, `2` a blank line or more. The attribute is written, when its value is not zero, by a writer that names the formatter `vfmt::0:0:0` in the tool line, and by no other. Together with the `RTRV` bits 6 and 7 it gives the formatter the one fact about the file's layout that the canonical text depends on and the tree did not keep (the formatter keeps the line breaks inside groups and ends statements by them, [`../vdk/21-vetra-fmt-formatter-specification.md`](../vdk/21-vetra-fmt-formatter-specification.md) Sections 2.2 and 5.3).

The 8-bit dtype tag is an attribute of type nodes only and never appears in plain VBF (whose `TYPS` lowers types). The format stores the **un-expanded, un-instantiated** source: macro invocations, generic definitions and `$comptime` blocks are nodes ([`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) Section 2).

Worked line (the construct tables' own example): `$var: int32 x <- 5;  # five` is, in preorder, the nodes below (the flat list shows kinds and attributes; child structure is fixed by the schema and is not part of the example):

| Order | `kind` | Meaning | Attributes |
| :-: | :-: | :--- | :--- |
| 0 | `0x8600` | file root | none |
| 1 | `0x8604` | binding statement | `0x8B0C` explicit semicolon present (flag) |
| 2 | `0x1000` | `$var` | none |
| 3 | `0x8302` | value name `x` | `0x8B0F` `uid_ref` to the value uid |
| 4 | `0x8707` | dtype tag reference | `tag_byte 0x42` (`int32`: base `4` int, width nibble `2` = 32 bit) |
| 5 | `0x7000` | `<-` | none |
| 6 | `0x8200` | integer literal | `0x8B0E` `lit_ref` to the `RLIT` entry with spelling `5` |

The comment `# five` is an `RTRV` item on node 1 with position `0x8C01` (trailing on the same line) and kind `0x8000`; the two spaces before it are a space run (`0x8106`) in the layout script of `RSRC`.

# 8. `RIMP` (56): Imports

| Part | Encoding |
| :--- | :--- |
| `stmt_count` | `ULEB` |
| statements | in **original source order across files** (index = `imp_ref`) |

Statement: `form` `u8` (the import statement form of the language; values are schema-owned, R14-DCV2-01), `has_alias` `u8`, `selection_count` `ULEB`; the module spelling, the alias (when `has_alias` is 1) and the selections (in written order) are the next strings of segment **S8** of `RTX2`. The statement is the import statement element `0x8608`, the selections and alias are `0x8809`, grouping is `0x8A02`. The import grammar itself is the one of [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md); this section stores only the statement facts so that order, grouping and aliases survive the identity-only `IMPI` table of plain VBF (which records the imported module's `core_hash` and the used ordinals, not any spelling).

# 9. `RRES` (57): Residue

| Part | Encoding |
| :--- | :--- |
| `entry_count` | `ULEB` |
| entries | sorted by `node` |

Entry: `node` `ULEB` (root of an item subtree stored in `RAST`), `item_kind` `u8` (`0` other, `1` function, `2` global, `3` type, `4` module-level statement), `reason` `u8`:

| `reason` | Code | Meaning |
| :-: | :-: | :--- |
| 0 | `0x8906` | unreferenced (removed by the dead-entity rule of canonical form) |
| 1 | `0x8904` | excluded by configuration (`@cfg` or profile) |
| 2 | `0x8908` | evaluated at compile time (`$comptime`), source retained |
| 3 | `0x8905` | used only by tests |

Entry `k` has the source-only uid `core_uid_count + k` and its name is a row of `RNAM` with role 7. Example (COMPUTED by hand): one unreferenced function, node 1: `01 | 01 01 00`.

# 10. `RTX1` (58) and `RTX2` (59): The Text Streams

Each is a VLZ stream ([`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md): `props`, `dict_id`, `raw_len`, range coder bytes) that is the **inner** form of the section (`inner_comp 2` in `DCVM`): `RTX1` has `dict_id 1` (the frozen public-names dictionary), `RTX2` has `dict_id 2` (dictionary 1 followed by the plaintext of `RTX1`, so cross-class matches survive). The plaintext after decompression is `S1 S2 S3` for `RTX1` and `S4 S5 S6 S7 S8` for `RTX2`.

## 10.1 The Canonical Text Layout

One string is a byte sequence terminated by `0x00`; strings contain no `0x00` byte (a source with a NUL byte cannot be emitted: `ERR_DCV_SOURCE_INVALID`); empty strings are legal.

| Segment | Stream | Content, in this order | Count comes from |
| :-: | :--- | :--- | :--- |
| S1 | `RTX1` | **names**, in uid order, one per `RNAM` row | `RNAM.n_rows` |
| S2 | `RTX1` | file names (logical, remapped), sorted by bytes | `RSRC.file_count` |
| S3 | `RTX1` | tool lines: the formatter identity of each file that has one | `RSRC` files with `fmt` set |
| S4 | `RTX2` | literal spellings, in `lit_id` order | `RLIT.lit_count` |
| S5 | `RTX2` | comment and doc texts (kinds that carry text), in `RTRV` order | `RTRV` items with text |
| S6 | `RTX2` | layout insert bytes, in file and operation order | `RSRC` layout operations of kind 1 |
| S7 | `RTX2` | attribute texts (`text_ref` values), in `RAST` order | `RAST` attributes of `vtype` 7 |
| S8 | `RTX2` | import statement texts: module spelling, alias, selections, in `RIMP` order | `RIMP` |

There are **no offset tables**: a string is found by position (the k-th string of a segment). The decoder splits the decompressed stream by counting `0x00` bytes; the stream must end exactly after the last string (leftover or missing bytes are `ERR_DCV_SOURCE_INVALID`). The ids that would index offsets are the row positions of `RNAM`, `RLIT`, `RTRV`, `RAST`, `RIMP`, `RSRC`, which are already sorted or dense arrays.

## 10.2 Why Names Are in uid Order, and Why Two Streams

| Question | Decision and evidence |
| :--- | :--- |
| names sorted, front coded, or in uid order | **uid order, plain**: each uid owns one string and equal names on different uids are repeated, which LZ matching makes nearly free; an index column would be pure overhead. MEASURED over 127 std modules (159,578 raw bytes of declared names): 50,050 bytes in uid order, 64,641 for a sorted unique pool plus one index byte per name, 60,468 sorted and front coded plus index; on `convert.vtra` alone 285 bytes against 306 to 367 |
| symbol set | the 6-bit alphabet is a **validated symbol set only**: `[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes, one byte per character; `NUL` is the terminator; type names are snake_case (owner default Q4), `SCREAMING_SNAKE_CASE` stays legal for constants |
| one stream or two | the tier model (tier 1 names and map, tier 2 everything else, separate keys) forces two encrypted sections; the text is one layout split at the tier boundary, and `RTX2` primes its decoder with the `RTX1` plaintext. MEASURED for `convert.vtra` by the prototype toolchain: one stream 1448 B (dictionary 1) or 1510 B (none), two streams with priming **1473 B** (+1.7 percent against the single stream); tier 1 text 780 B raw to 308 B (338 B without a dictionary), tier 2 text 2617 B raw to 1165 B (1228 B with dictionary 1 only). The owner may drop the tier boundary for text (**PENDING CONVENTION R14-DCV2-03**) |
| decode order | a tier 2 holder always holds the tier 1 key, so `RTX1` then `RTX2` is always possible |

Example (COMPUTED): the tier 1 text of `demo_sum` is `sum_to NUL n NUL acc NUL i NUL demo_sum.vtra NUL` (29 bytes, S1 four names then S2 one file name); its VLZ stream with `dict_id 1` is `03 01 1d 89 9b db 0b 64 60 64 f2 b4 5e ac 9b c4 4f a7 62 30 c5 c7 e9 77 28 58 5d f0` (28 bytes; 32 bytes without a dictionary).

# 11. Cross-Section Consistency Rules

Static checks after decryption and the plaintext hash; a failure is `ERR_DCV_SOURCE_INVALID` (the plaintext was authentic but not well formed), a resource problem `ERR_DCV_RESOURCE_LIMIT`.

| # | Check |
| :-: | :--- |
| 1 | `RNAM` rows strictly ascending by uid; `core_uid_count` equals the enumeration of the decoded core; every implied role matches its uid range |
| 2 | every `uid_ref` is below `core_uid_count` plus the source-only count; a `uid_ref` of role 0 or 1 refers to a `FUNC`, `GLOBAL`, `VARSET` or import entity row |
| 3 | every name string is `[A-Za-z0-9_]+`, not starting with a digit, at most 255 bytes |
| 4 | the segment counts of Section 10.1 consume the decompressed text exactly |
| 5 | every `RMAP` function uid is a local `FUNC`; block and instruction indices exist in the flow table |
| 6 | `RAST` structure: `child_count` consumption yields exactly `file_count` complete trees whose roots are the listed ids; every `*_ref` is in range; an unknown `vtype` or `tag` order violation or a trailing byte is invalid; every `kind` is a code of the schema |
| 7 | `RTX2` exists only with `RTX1`; `RTX1` has `dict_id 1`, `RTX2` has `dict_id 2` |
| 8 | every `lit_ref`, `imp_ref` is in range; `RLIT` has no unused entry (canonical) |
| 9 | every `node` in `RMAP`, `RTRV`, `RRES`, and every `node_ref` is below `node_count` |
| 10 | `RAST` `file_count` equals `RSRC` `file_count`; file indices in `RMAP` are below it |
| 11 | `RRES` nodes are roots of subtrees not referenced from `RMAP` |
| 12 | sections of tier 1 never refer to ids that exist only in tier 2 except by number (by construction) |

# 12. Cross-Links

[`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) · [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) · [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) · [`../vbf/11-compression-and-size-analysis.md`](../vbf/11-compression-and-size-analysis.md)

> **RESOLVED owner decision 2026-11-19 (new dtype tags):** `$frac($_dtype)` and `$decimal($_esize, $_msize)` have no row in the 8-bit dtype tag table of `.dmp/.fmt/vetra-dtypes.md` (MSB `0xB` to `0xF` reserved); proposed rows `0xB_` (`$frac`) and `0xC_` (`$decimal`). `$cmplx`, `$byte`, `$str` keep tags `0xA_`, `0x8_`, `0x9_`. No container tag change (`$stack[T]` = `0x46`).

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
