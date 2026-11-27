# DCVBF: RECOVERY LINKED TO INODES

- **NOTE**: Status **DESIGN**, revision **2.2** (`dcv_minor 1` unchanged; needs VBF `2.2`). The full syntax view (source tree, trivia, tokens, ranges, symbols) hangs off the VBF **inode ids** of [`../vbf/26-inode-linked-structure.md`](../vbf/26-inode-linked-structure.md) instead of forming a separate tree. Navigation is the same `O(1)` array navigation. Tier, encryption and authorization rules of [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) and [`10-recovery-authorization-rules.md`](10-recovery-authorization-rules.md) apply unchanged. Sizes are **ESTIMATE**. Sections 4 to 9 (second expansion of 2.2, additive) extend the links to the complete inode kind set of the VBF file: construct codes and alias spellings, token and trivia records, source ranges, canonical text printing keyed by inode id, per-class recovery data and verifier rules `VR-06` to `VR-12`.

## 1. New Section

The DCVBF band 48 to 63 is exhausted, so the new section takes kind **64** `RLNK` (non-core, tier 1, encrypted). **RESOLVED (R10-DCV-13, kind number)**: 64 is adopted as assigned, with `OPTIONAL` always set by writers so a reader that does not know it skips the section (leaf hash still in `full_hash`); the kind band of DCVBF is closed at 64, and the next recovery kind takes 65 under a new `recovery_features` bit and a minor version, never a reuse of 48 to 63. The error band `E7680..E7699` stays full: failures of RLNK reuse `ERR_DCV_MANIFEST_INVALID` (structure) and `ERR_DCV_SOURCE_INVALID` (rows). `DCVM.recovery_features` gains one bit for `RLNK`.

| Row group | Key | Content |
| :--- | :--- | :--- |
| syntax anchor | VBF inode id | the `RAST` node index of the construct that produced the inode (zero if none), source file id of `RSRC`, range id of `RRNG` |
| node parent | `RAST` node index | the inode owning the node (the **nearest inode ancestor**), so every syntax node maps to an inode in `O(1)` |
| trivia and tokens | inode id | first and last `RTRV` row, first and last `RTOK` token of the construct (delta `ULEB`, two per inode) |
| name | inode id | `RNAM` row (`O(1)`, the row is positional when names are dense) |
| symbol | inode id | `RSYM` row index (role, definition range, use-list head); the use list equals the VBF def-use row of the inode |
| construct code | inode id | the 16-bit construct code (authoritative copy of the VBF `ccode` column, which must equal it) and the **spelling index** of Section 4 (`ULEB`, zero when the canonical spelling was written) |
| source rank | inode id | position of the inode among the children of its parent **in source order**, delta against its storage position (zero when equal; canonical VBF storage order is the canonical uid order, which can differ from source order) |
| token interleave | inode id | run-length list `(after_child delta, token count)`: how the tokens of the inode alternate with its child inodes (Section 5) |

Syntax nodes that are **not** entities (expressions, statements, punctuation) stay in the `RAST` subtree of their function exactly as in [`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md); the **owning inode** and the node range of that subtree are in `RLNK`, so the syntax tree of a function is the contiguous node range `[first_node, last_node)` of one inode, not a pointer tree.

## 2. Navigation

| Query | Answer | Cost |
| :--- | :--- | :-: |
| `syntax_of(inode)` | `RAST` node range | `O(1)` |
| `inode_at(file, offset)` | `RRNG` to node, node parent to inode | `O(log n)` |
| `parent_syntax(node)` and siblings | `RAST` preorder with `subtree_end` per node, same rules as `INOD` | `O(1)` |
| `trivia_of(inode)`, `tokens_of(inode)` | row range of `RLNK` | `O(1)` |
| `children_of(inode)`, `ancestors`, `subtree` | VBF inode API (no decryption needed) | `O(k)`, `O(1)` |
| `references_of(inode)`, `rename(inode, name)` | `RSYM` through `RLNK`, VBF def-use rows | `O(k)` |

Only the segments of the functions touched are decrypted (per-function granularity of file 20).

## 3. Streaming, Merge, Verifier

| Topic | Rule |
| :--- | :--- |
| emission | after each `FREC` and its `INOD` chunk, the function's `RLNK` rows are appended as one AEAD segment keyed by the same provisional inode ids; fix-ups follow the VBF fix-up rows |
| merge | `RLNK` keys and inode references are remapped through the VBF id remap table; `RAST` node indexes are rebased by the node count of the left side; no existing row is rewritten |
| canonical finish | keys become canonical inode ids, rows sorted ascending by key |
| verifier (check 18 `recovery`) | rules `VR-01` every key is an inode id in range and of a kind that may carry recovery data; `VR-02` node parent targets are ancestors-or-self in the inode tree and node ranges nest inside the owning function range; `VR-03` row ranges inside `RTRV`, `RTOK`, `RNAM`, `RSYM` and no overlap between sibling inodes; `VR-04` keys strictly ascending in canonical form; `VR-05` anchors agree with `DIAG` and `PERR` rows; failures are `ERR_DCV_MANIFEST_INVALID` (structure) or `ERR_DCV_SOURCE_INVALID` (rows), both with cause `ERR_INTERP_BYTECODE_VERIFY`; no new code (band `E7680..E7699` is full) |
| hash and seal | `RLNK` is non-core, tier 1, in `full_hash` and in the plaintext hash of its segment; stripping recovery removes it with the other recovery sections and leaves `INOD` untouched ([`9-strip-recovery-and-downgrade-resistance.md`](9-strip-recovery-and-downgrade-resistance.md)) |

## 4. Construct Codes, Alias Spellings and Syntax-Element Codes

| Item | Rule |
| :--- | :--- |
| code per inode | the construct code of the VBF kind (kind table of VBF Section 9) is stored once per inode in `RLNK`; a code of Part III (top nibble `0x8`) is stored where the inode **is** a syntax element (a literal, a call, a block, a type constructor); the same 16-bit space is used, bit 15 tells the part |
| alias spellings | an alias shares the code of its construct: `$yld` and `$yield` are `0x3001`; `$fn` and `fn` are `0x9000`; `$cls` and `$class`, `$mtd` and `$method`, `$pipeline` and `$pl`, `$micro_routine` and `$mrtn`, `$matmul` and `@` (all 37 alias spellings of the registry). `RLNK` stores the **canonical code** and a **spelling index**: `0` the first spelling of the registry row (`$yld`, `$fn`), `k` the `k`-th alias in the order of the alias table. The index is written with the attribute tag `0x8B00` (written spelling) of the node. Reading a code never needs the index |
| spelling modes | `exact` printing writes the recorded spelling; `canonical` printing writes spelling `0` (or the spelling the formatter identity `0x8A09` names); the choice is a printing mode, never a data difference |
| dtype and container spellings | a type spelling inode (`dtype` `0x8707`, `container` `0x8708`) stores the one-byte tag or container byte as the attribute of the node; it must equal the low byte of the VBF layout word of the inode (rule `VR-08`); the plain `TYPS` tag is unchanged |
| excluded and absent source | source removed by `@cfg`, test-only, unreferenced or evaluated at compile time has **no inode**; `RRES` rows (reasons `0x8904`, `0x8905`, `0x8906`, `0x8908`) are keyed by the nearest surviving inode and the position among its children |
| derived entities | `capture`, `expansion` and `pattern` inodes have no construct code; their `RLNK` code row is zero and their text comes from their tokens |

## 5. Token, Trivia and Range Records

Syntax elements that are not entities (VBF Section 14) are **records hung on an inode**, never inodes. Carriers of the 164 Part III elements by primary section: `RAST` `80`, `RSRC` `19`, `RNAM` `16`, node attribute tags `16`, `RTRV` `11`, `RLIT` `11`, `RMAP` `4`, `RRES` `4`, `RIMP` `3`.

| Record | Key and content | Relation to the inode |
| :--- | :--- | :--- |
| token (`RTOK` row, element codes of categories `0x4`, the operator and keyword codes of Parts I and II, names) | owner inode, element code, spelling index, reference (`lit_ref` `0x8B0E`, `name_ref` `0x8B0F`, or none) | tokens of one inode are consecutive rows (`first` and `last` of the `RLNK` trivia and tokens group); their order is source order |
| interleave | `RLNK` token interleave list | token `t` of an inode is printed after the first `c` child inodes in source rank; `c = 0` means before the first child |
| trivia (`RTRV` row) | owner inode, kind (`0x8000` to `0x8005`), position (`0x8C00` leading, `0x8C01` trailing on the same line, `0x8C02` inner with the token ordinal, `0x8C03` dangling, `0x8C04` file start, `0x8C05` file end), text index | `0x8C00` attaches to the inode that begins at the next token; `0x8C01` to the inode that ends the line; `0x8C03` only to inodes with a child list (`module`, `scope`, `struct`, `class`, `enum`, `trait`, `impl`, `stmac`, `pipeline`, `attribute`, `manifest`) |
| layout (`RSRC` delta) | `0x8100` to `0x810C`: line ends, indentation, runs, continuation, padding | keyed by byte position in the canonical text, not by inode; replayed after printing |
| literal spelling (`RLIT`) | kind `0x8200` to `0x820C` | referenced by the `literal` inode through `lit_ref`; the `literal` inode `def` slot (VBF `CNST` index) holds the value |
| name (`RNAM`) | role `0x8300` to `0x830E`; one row per inode that declares a name | positional when names are dense; a `name_ref` inode stores `name_ref` to the row of its target |
| source range (`RRNG`) | range id, file id of `RSRC`, byte start and end | the VBF `range` column of the inode; nested ranges nest exactly as the tree (VBF rule `VI-04`); tokens and trivia tile an inode range minus the ranges of its children |
| provenance (`RMAP`) | `0x8903` expanded-from, `0x8909` generated marker, `0x890A` hygiene scope, `0x8A06` span, `0x8A07` origin | keyed by inodes with flag `GENERATED` or by `macro_call` |
| import and export facts | `RIMP` rows for `0x8608`, `0x8809`, `0x8A02`; `0xB3xx` property keys are tokens of the `import` inode | keyed by the `import` or `export` inode |

## 6. Canonical Text Printing Keyed by Inode Id

`print(n, mode)` is defined on the inode tree and the `RLNK` rows only; it needs no `RAST` pointer tree.

| Step | Action |
| :-: | :--- |
| 1 | emit the leading trivia of `n` (position `0x8C00`) |
| 2 | take the children of `n` ordered by source rank (a stable sort by the `RLNK` source rank row, linear when all ranks are zero) |
| 3 | for `c` from `0` to `child_count`: emit the tokens of `n` whose interleave count is `c` (inner trivia at their ordinals between them), then, if `c < child_count`, `print(child_c, mode)` |
| 4 | emit the trailing trivia (`0x8C01`) and, for kinds with a child list, the dangling trivia (`0x8C03`) |
| 5 | separate adjacent tokens by the spacing rules of the formatter named by `0x8A09`: no space before `,` `;` `)` `]` `}` `.`, no space after `(` `[` `.`, one space around binary operators, `<-`, and keywords, a block opens on the same line; canonical mode applies them, `exact` mode replays the `RSRC` layout delta instead |

Modes: `canonical` (formatter output, spelling `0`), `exact` (original bytes, recorded spelling and layout delta), `expanded` (the `expansion` subtree of each `macro_call` is printed instead of the raw `RTOK` call tokens; inodes with `GENERATED` are skipped in `canonical` and `exact`). Excluded source (`RRES`) is printed only in `exact` mode at its recorded position. Cost: `O(tokens + inodes)`, streamable per function; `print(n)` of one inode costs the size of its subtree (VBF subtree range), and only the segments of the functions touched are decrypted.

## 7. Worked Example

Source line inside a function, kset `full`, line feed, final newline present: `$var: int32 x <- 5;  # five` followed by `$yield x;`.

| Inode | VBF kind | Code | Spelling | Tokens (element, interleave count) | Trivia | Reference |
| :-: | :--- | :-: | :-: | :--- | :--- | :--- |
| 20 | `stmt` | `0x8604` | `0` | `$var` `0x1000` (0), `:` `0x8408` (0), `<-` `0x7000` (1), `;` `0x8407` with `0x8B0C` (2) | `0x8000` `# five`, position `0x8C01` | |
| 21 | `variable` | `0x1000` | `0` | `int32` `0x8707` with tag byte `0x42` (0), name `0x8302` (0) | | `name_ref` to the `RNAM` row of `x` |
| 22 | `literal` | `0x8200` | `0` | none | | `lit_ref` to the `RLIT` row with spelling `5` |
| 23 | `stmt` | `0x3001` | `1` | `$yield` as spelling `1` of `0x3001` (0) | | |
| 24 | `name_ref` | `0x8302` | `0` | none | | `name_ref` to `x`, `def` = 21 |

`print(20, canonical)`: trivia none; children by rank `21`, `22`; tokens with count `0`: `$var`, `:`; `print(21)` writes `int32 x`; tokens with count `1`: `<-`; `print(22)` writes `5`; tokens with count `2`: `;`; trailing trivia `# five`; result `$var: int32 x <- 5;  # five`. `print(23, canonical)` writes `$yld x;` and `exact` writes `$yield x;`: one code `0x3001`, spelling index `1`. The layout delta (`0x8106` space run of two, `0x8100`, `0x8104`) is replayed in `exact` mode; in `canonical` mode the formatter's two spaces before a trailing comment give the same bytes.

## 8. Recovery Data per Class

| Class (VBF kinds) | Recovery data in `RLNK` and the sections it keys |
| :--- | :--- |
| `module`, `manifest`, `manifest_item` | file root `0x8600`, `RSRC` file facts, shebang and pragmas (`0x8004`, `0x8A00`, `0x8A01`); manifest key and value as tokens, spelled value in `RLIT` |
| `function`, `closure`, `suite`, `routine` | name (`RNAM` role `0x8300`), parameter list tokens, attributes as `attribute` inodes, doc comment `0x8002` leading; a closure also lists its captures only as inodes (no text) |
| `struct`, `class`, `enum`, `trait`, `impl`, `variant`, `field`, `alias` | names (`0x8305`, `0x8304`, `0x8309`), member list braces as tokens, type spellings as `dtype`, `container`, `type_ctor` inodes, derive and attribute inodes |
| `type_param`, `bound`, `instance` | generic parameter names (`0x830A`, lifetimes `0x830D`), constraint clauses as `bound` inodes, generic application `0x8701` spelled by its tokens; the uninstantiated generic keeps its tree (`0x8907` is the `GENERIC` flag) |
| `stmac`, `state`, `transition`, `event` | state and event names, `$states`, `out`, `prob`, `eval` tokens of a transition; the state graph is printed from the `transition` inodes in source rank |
| `pipeline`, `pipe_unit`, `flow_node`, `engine_decl` | names and clause tokens; flowchart edge operators (`0x76xx`) are tokens between `flow_node` children |
| `import`, `export` | `RIMP` rows, selector and alias (`0x8809`), group order (`0x8A02`, `0x8A03`), property keys as tokens |
| `macro`, `macro_call`, `expansion` | the raw argument tokens of the call (`RTOK`), `RMAP` expanded-from (`0x8903`) and hygiene marker (`0x890A`); the generated subtree is printed only in `expanded` mode |
| `attribute` | `@name(...)` or `$@ name(...)` tokens, argument tokens, `RNAM` role `0x830B` |
| `stmt`, `branch`, `arm`, `loop`, `handler`, `ct_guard`, `label`, `scope` | keyword and punctuation tokens with interleave counts, labels (`0x8303`), block braces, `ct_guard` taken arm only with the excluded arms in `RRES` |
| `expr_*`, `literal`, `range`, `pattern`, `name_ref` | operator tokens (`0x8B00` written spelling), parentheses (`0x8B0B`), literal spellings (`RLIT`), name spellings (`RNAM` role of `ccode`) |
| `dtype`, `container`, `dunder` | the written tag or container spelling (`0x8707`, `0x8708`), dunder names as `RNAM` rows (the closed registry of 70) |

## 9. Verifier Rules for the Expanded Links

Check 18 `recovery`, same error names as Section 3 (`ERR_DCV_MANIFEST_INVALID` for structure, `ERR_DCV_SOURCE_INVALID` for rows; no new code).

| Rule | Statement |
| :--- | :--- |
| VR-06 | the `RLNK` code row equals the VBF `ccode` column of the inode; the code is the canonical code of its alias group; the spelling index is below the spelling count of the group; a code of Part III is stored only on a kind that Section 9 of the VBF file maps it to |
| VR-07 | token records: the tokens of an inode are consecutive, in source order, interleave counts are non-decreasing and at most the child count, and element codes belong to the class allowed for the kind (a delimiter code on any kind, a keyword code only of the construct of the inode or of a legal part of it) |
| VR-08 | a type spelling inode carries a tag or container byte equal to the low byte of its VBF layout word; reserved tags are refused |
| VR-09 | trivia: position codes are legal for the owner (`0x8C03` only on kinds with a child list, `0x8C04` and `0x8C05` only on the file root), the ordinal of an inner item is below the token count, trailing items are on the last line of the inode range |
| VR-10 | ranges tile: for every inode the ranges of its children are nested, disjoint and ordered by source rank, and the tokens plus trivia cover exactly the rest of the range under fidelity `exact` |
| VR-11 | source rank is a permutation of the children of every parent (rank row zero or a valid delta); `GENERATED` inodes appear only under an `expansion` and the `macro_call` above it has `RTOK` raw tokens |
| VR-12 | print and re-lower: `print(root, exact)` reproduces the original file bytes hash (`RSRC` content hash) at fidelity `exact`; `print(root, canonical)` equals the output of the formatter named by `0x8A09`; an `exact` mismatch is `ERR_DCV_SOURCE_INVALID` |

## 10. Unified 64-Bit Framing, UVCF Bulk Storage, and `adv-math-calc` DAG Recovery

1. **Unified 64-Bit (8-Byte) Word Framing**: Every VBF/DCVBF word uses `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]` (`operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12): `0x00` 56-bit Error Band (`[0x00:8 | ns:24 | local:32]`), `0x01` Signals/Syscalls/`SIGTERM`/IRQs, `0x02` `$vmem` Control, `0x03` Dunders & Kernels, `0x04` Translational Engine, `0x05–0x1F` Reserved (`27`), `0x20–0x24` 5 System Domains, `0x25–0x7F` Free Sys (`91`), `0x80` User Custom IRQs (`R3<->R3` + `0x01` chaining), `0x81` DCVBF Comments/Docstrings/Trivia (`RTRV`/`RLIT`/`RSRC`/`RTX2`), `0x82` Dynamic Packages, `0x83` Dynamic Imports, `0x84` Dynamic Modules & Containers, `0x85–0xFF` Dynamic Workspace/3rd-Party/FFI/JIT.
2. **`0x81` (`ATTACH_POS=6` Inode-Hung) + `0x84` Container Signatures**: In `RLNK`, `0x81` words with `ATTACH_POS=6` (inode-hung) attach comments, docstrings, trivia, literal spellings, and source layout directly to their owning VBF inode ID without a separate pointer tree. `0x84` container signature words bind module and container descriptors to their inode subtrees.
3. **`adv-math-calc` Analytical Signature & DAG Recovery**: Together with `RALT` and `RDER` ([`22-alternative-source-forms.md`](22-alternative-source-forms.md)), `0x81` (`ATTACH_POS=6`) + `0x84` container signatures + `RLNK` DAG links (`INOD`/`ELNK`) recover analytical signatures and source DAGs for functions, classes (`$cls`), `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and `adv-math-calc` domains (gradients, integrals, transforms, discrete, logic).
4. **UVCF Bulk Storage & Compression**: Bulk `CNST`/`DATA` pools, `INOD`/`ELNK` DAG arrays, and `RTX1`/`RTX2` text runs are stored in UVCF (`domain 26 subtype 3`, `unified 64-bit VBF/DCVBF word 64`, `N = 64`) using `compressed=1`, `encrypted=1`, and `sealed=1` wrappers ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)).

# Cross-Links

[`20-recovery-instead-of-syntax-tree.md`](20-recovery-instead-of-syntax-tree.md) · [`2-relation-to-vbf-and-extension-mechanism.md`](2-relation-to-vbf-and-extension-mechanism.md) · [`../vbf/26-inode-linked-structure.md`](../vbf/26-inode-linked-structure.md)
