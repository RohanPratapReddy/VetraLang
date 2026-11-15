# DCVBF: THE ENCRYPTED RECOVERY SECTIONS (`RSRC` TO `RRES`)

- **NOTE**: This file defines the **plaintext** layout of kinds 50 to 57, as it is before inner compression and encryption ([`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md)). Encodings are those of VBF: canonical `ULEB`/`SLEB`, `text` = `ULEB` byte count then UTF-8 bytes (the byte text pool style of [`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) Section 1), `name` = 6-bit pool entry. Rules E1 to E15 of [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) apply: minimal integers, sorted tables where stated, an empty section is omitted.
- **NOTE (what is open)**: the **node kinds and attribute tags** of `RAST`, the `form` byte of `RIMP`, and the `temp_origin` codes are owned by the compiler front end and are **PENDING CONVENTION** (R10-DCV-01, R10-DCV-03). This file fixes the **framing** (how nodes are stored), which is enough to parse, hash and carry a tree without knowing node meanings. The worked example uses a clearly marked example schema.
- **NOTE (status)**: DESIGN; the bytes of the worked example were produced by a private script and are in [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md).

## Table of Contents

1. [Common Conventions](#1-common-conventions)
2. [`RSRC` (50): Source Files and Layout](#2-rsrc-50-source-files-and-layout)
3. [`RMAP` (51): Source Map](#3-rmap-51-source-map)
4. [`RNAM` (52): Recovered Names](#4-rnam-52-recovered-names)
5. [`RTRV` (53): Comments and Documentation](#5-rtrv-53-comments-and-documentation)
6. [`RLIT` (54): Literal Spellings](#6-rlit-54-literal-spellings)
7. [`RAST` (55): The Source Tree](#7-rast-55-the-source-tree)
8. [`RIMP` (56): Imports](#8-rimp-56-imports)
9. [`RRES` (57): Residue](#9-rres-57-residue)
10. [Cross-Section Consistency Rules](#10-cross-section-consistency-rules)
11. [Cross-Links](#11-cross-links)

---

# 1. Common Conventions

| Item | Rule |
| :--- | :--- |
| node ids | preorder indices over the whole forest of `RAST` (all files), starting at 0; used by `RMAP`, `RTRV`, `RRES`, `RIMP` |
| file index | position in `RSRC`; `RAST` lists one root per file in the same order |
| names | indices into the pool of `RNAM` (sorted by symbol code, same layout as `NAMS`) |
| spans | byte offsets into the **original** file bytes (level 2 text), not into the canonical text |
| paths | logical names only, after `--remap-path-prefix`; no absolute path, user or host name, as in `SRCH` |
| no empty sections | a section with no content is omitted; the `DCVM` list matches |

# 2. `RSRC` (50): Source Files and Layout

| Part | Encoding |
| :--- | :--- |
| `file_count` | `ULEB` |
| per file, sorted by name bytes | fields below |

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `name` | `text` | logical file name |
| `size` | `ULEB` | byte length of the original file |
| `sha256` | `bytes(32)` | SHA-256 of the original file |
| `eol` | `u8` | `0` LF, `1` CRLF, `2` CR, `3` mixed |
| `flags` | `u8` | bit 0 UTF-8 BOM present, bit 1 final newline present, bits 2 to 7 zero |
| `canon_sha256` | `bytes(32)` | SHA-256 of the canonical formatted text; 32 zero bytes when `fidelity` is 0 |
| `fmt_ident` | `text` | identity of the canonical formatter; empty when `fidelity` is 0 |
| `layout_delta` | `text` (bytes) | edit script from canonical text to original; empty when `fidelity` is below 2 |

Layout delta: a sequence of operations, each a `ULEB` `v` with `n = v >> 2` and `kind = v & 3`:

| `kind` | Operation | Following bytes |
| :-: | :--- | :--- |
| 0 | copy `n` bytes from the canonical text at the cursor | none |
| 1 | insert `n` bytes | `n` literal bytes |
| 2 | skip (delete) `n` bytes of the canonical text | none |
| 3 | reserved | refuse |

The cursor starts at 0; after the last operation the cursor equals the canonical text length (checked). The script is minimal when no two adjacent operations of the same kind exist.

# 3. `RMAP` (51): Source Map

| Part | Encoding |
| :--- | :--- |
| `func_count` | `ULEB` (functions that have rows), then per function sorted by function index: |
| `function` | `ULEB` index in `FUNC` |
| `nrows` | `ULEB` |
| rows | sorted by `(block, insn)` |
| `entity_count` | `ULEB` after all functions |
| entities | sorted by `(kind, index)` |

Row:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `block` | `ULEB` | block index |
| `insn` | `ULEB` | instruction index within the block (terminator included), as in `DBGL` ([`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) Section 2.2) |
| `file_delta` | `SLEB` | change of file index from the previous row of the function (first row absolute) |
| `start_delta` | `SLEB` | change of the span start byte from the previous row of the function (first row absolute) |
| `len` | `ULEB` | span length in bytes |
| `node` | `ULEB` | node id of the source tree node that produced the instruction |

Entity: `kind` `u8` (`0` function, `1` global, `2` type), `index` `ULEB`, `node` `ULEB` (the declaring node). Instructions generated by the compiler without a source span (drop elaboration, inlining) are not listed; absence means "generated".

Macro and template expansions: code produced by an expansion is mapped to the **invocation** node; the expansion body is not stored as source (**PENDING CONVENTION R10-DCV-06**: whether intermediate expansion trees are carried for debugging).

# 4. `RNAM` (52): Recovered Names

| Part | Encoding |
| :--- | :--- |
| pool | `count` `ULEB` and the 6-bit name stream, exactly the layout of `NAMS` ([`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 3.2 and 3.3) |
| `entry_count` | `ULEB` |
| entries | sorted by `(kind, owner, index)` |

Entry: `kind` `u8`, `owner` `ULEB`, `index` `ULEB`, `name` `ULEB` (pool index); for `kind` 6 a `temp_origin` `ULEB` follows.

| `kind` | Meaning | `owner` | `index` |
| :-: | :--- | :--- | :--- |
| 0 | function | 0 | function index |
| 1 | global | 0 | global index |
| 2 | value (parameter, block parameter, result) | function index | value number |
| 3 | block label | function index | block index |
| 4 | struct field | type index | field index |
| 5 | type | 0 | type index |
| 6 | compiler temporary with a source-visible name (for example a hygiene name of an expansion) | function index | value number |
| 7 | source item absent from the core | 0 | index of the entry in `RRES` |

Kinds 0 to 5 coincide with the `DBGN` kinds ([`../vbf/8-debug-and-optional-sections.md`](../vbf/8-debug-and-optional-sections.md) Section 3), so a debugger can read `RNAM` through the same code once the tier 1 key is available. `temp_origin` codes are **PENDING CONVENTION (R10-DCV-03)**. Names used only by `RAST` and not by an entry (for example the name of a source item that is also exported) still appear in the pool.

# 5. `RTRV` (53): Comments and Documentation

| Part | Encoding |
| :--- | :--- |
| `item_count` | `ULEB` |
| items | sorted by `(node, position)`, stable among equals |

Item: `node` `ULEB`, `position` `u8` (`0` leading, `1` trailing on the same line, `2` inner, `3` dangling at the end of a block), `kind` `u8`, then:

| `kind` | Meaning | Payload |
| :-: | :--- | :--- |
| 0 | line comment | `text` including its marker bytes exactly as written |
| 1 | block comment | `text` including delimiters |
| 2 | doc comment | `text` including delimiters (the `'''` and `"""` forms of the language) |
| 3 | blank lines | `ULEB` number of blank lines |

Example bytes (one leading line comment `# keep for later` on node 1): `01 | 01 00 00 | 10 23 20 6B 65 65 70 20 66 6F 72 20 6C 61 74 65 72`.

# 6. `RLIT` (54): Literal Spellings

| Part | Encoding |
| :--- | :--- |
| `lit_count` | `ULEB` |
| entries | `lit_id` `ULEB` (dense, ascending from 0), `kind` `u8`, `spelling` `text` |

| `kind` | Literal |
| :-: | :--- |
| 0 | integer |
| 1 | float |
| 2 | string |
| 3 | char |
| 4 | bytes (`b"..."`) |
| 5 | C string (`c"..."`) |
| 6 | format string (`f"..."`) |
| 7 | doc string |

`spelling` is the exact token text: radix prefix, digit separators, escapes, suffix, quotes. Entries are unique by `(kind, spelling)`; `RAST` nodes refer to them with attribute value type `lit_ref`. The numeric **value** is in the core; `RLIT` only restores the spelling.

# 7. `RAST` (55): The Source Tree

| Part | Encoding |
| :--- | :--- |
| `ast_schema` | `ULEB`: names the node-kind and attribute-tag registry (R10-DCV-01); `0x7F` is reserved for **test schemas** (not normative) |
| `file_count` | `ULEB`, equals `RSRC` |
| `roots` | `file_count` `ULEB` node ids |
| `node_count` | `ULEB` |
| nodes | `node_count` nodes in preorder |

Node:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `kind` | `ULEB` | node kind (schema-defined) |
| `child_count` | `ULEB` | number of children; children follow in preorder after this node's attributes |
| `attr_count` | `ULEB` | number of attributes |
| attributes | `attr_count` x (`tag` `ULEB`, `vtype` `u8`, value) | in ascending `tag` order, each tag at most once |

| `vtype` | Value | Encoding |
| :-: | :--- | :--- |
| 0 | unsigned | `ULEB` |
| 1 | signed | `SLEB` |
| 2 | `name_ref` | `ULEB` index in the `RNAM` pool |
| 3 | `lit_ref` | `ULEB` `lit_id` of `RLIT` |
| 4 | `imp_ref` | `ULEB` index of a statement in `RIMP` |
| 5 | `type_ref` | `ULEB` type id of `TYPS` |
| 6 | `node_ref` | `ULEB` node id |
| 7 | bytes | `text` |
| 8 | flag | no value bytes |

Tree rules: node ids are implicit; the forest is well formed when the preorder consumption of `child_count` yields exactly `file_count` complete trees whose roots are the listed ids; an unknown `vtype`, a `*_ref` out of range or a trailing byte is `ERR_DCV_SOURCE_INVALID`. The format stores the **un-expanded, un-instantiated** source: macro invocations, generic definitions and `$comptime` blocks are nodes ([`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) Section 2).

# 8. `RIMP` (56): Imports

| Part | Encoding |
| :--- | :--- |
| `stmt_count` | `ULEB` |
| statements | in **original source order across files** (index = `imp_ref`) |

Statement: `form` `u8` (the import statement form of the language; values are schema-owned, R10-DCV-01), `module` `text` (the module spelling as written), `alias` `text` (empty when none), `selection_count` `ULEB`, then `selection_count` `text` items in written order. The import grammar itself is the one of [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md); this section stores only the statement facts so that order, grouping and aliases survive the sorted, deduplicated `IMPT` table.

# 9. `RRES` (57): Residue

| Part | Encoding |
| :--- | :--- |
| `entry_count` | `ULEB` |
| entries | sorted by `node` |

Entry: `node` `ULEB` (root of an item subtree stored in `RAST`), `item_kind` `u8` (`0` other, `1` function, `2` global, `3` type, `4` module-level statement), `reason` `u8`:

| `reason` | Meaning |
| :-: | :--- |
| 0 | unreferenced (removed by canonical rule E14) |
| 1 | excluded by configuration (`@cfg` or profile) |
| 2 | evaluated at compile time (`$comptime`), source retained |
| 3 | used only by tests |

Example bytes (one unreferenced function, node 1): `01 | 01 01 00`.

# 10. Cross-Section Consistency Rules

| Rule | Checked by |
| :--- | :--- |
| every `name_ref` is below the `RNAM` pool count | decompiler step 7 |
| every `lit_ref`, `imp_ref` is in range; `RLIT` has no unused entry (canonical) | same |
| every `node` in `RMAP`, `RTRV`, `RRES`, and every `node_ref` is below `node_count` | same |
| `RAST` `file_count` equals `RSRC` `file_count`; file indices in `RMAP` are below it | same |
| `RMAP` function, block and instruction indices exist in the core | same (after core parse) |
| `RNAM` kinds 2, 3 reference existing functions, values, blocks | same |
| `RRES` nodes are roots of subtrees not referenced from `RMAP` | same |
| sections of tier 1 never refer to ids that exist only in tier 2 except by number | by construction |

A failure is `ERR_DCV_SOURCE_INVALID` after a successful decryption and plaintext-hash check: the plaintext was authentic but not well formed.

# 11. Cross-Links

[`3-inventory-of-recovered-information.md`](3-inventory-of-recovered-information.md) · [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) · [`5-recovery-manifest-and-wrap-sections.md`](5-recovery-manifest-and-wrap-sections.md) · [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) · [`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) · [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md)
