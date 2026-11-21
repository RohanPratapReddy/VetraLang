# VGR: THE VETRA GRAPH AND TREE STORAGE FORMAT (`.vgr`, MODULE `$std::graph::vgr`)

- **NOTE**: this file specifies the binary file format `.vgr` that stores **both graphs and trees**, in the nodes-and-leaves-are-structs model of the Vetra containers ([`../core/std-data-structures-library.md`](../core/std-data-structures-library.md), [`../core/std-data-structures-library.md`](../core/std-data-structures-library.md), `$tree` and `$graph` of [`../../conventions/containers-and-constants.md`](../../conventions/containers-and-constants.md)). The reference module is `vetra/std/graphs/vgr/`; the byte examples of Section 19 are reproduced byte for byte by `vetra/tests/stdlib/graphs/vgr_spec_bytes`.
- **NOTE (labels)**: **COMPUTED** is a byte string produced by a private oracle that implements this text independently of the module; **MEASURED** is a number printed by the module tests; **ESTIMATE** is a design target that no test checks.
- **NOTE (scalar tags)**: this revision fixes only the scalar dtype tag bytes it uses: `0x40`..`0x43` int8..int64, `0x50`..`0x53` uint8..uint64, `0x60`..`0x63` float, `0x80` byte, where the low nibble is the base 2 logarithm of the byte width; `0x42` (int32) and `0x80` (byte) are the tags already fixed by [`../../platform/vbf/26-inode-linked-structure.md`](../../platform/vbf/26-inode-linked-structure.md) Section 12; the others follow the same nibble rule and are **pending the dtype tag table of the datatype conventions** ([`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) Section 7.8 links here). Any other tag is `ERR_VGR_DTYPE`.

> **OWNER RULE (explicit).** Graphs and trees are **processed, loaded into memory and cached in INODE form**: explicit inode records (`parent`, `first_child`, `next_sibling`, `subtree_end`, link slots, CSR link arrays, struct columns). **LOUDS, balanced parentheses (BP) and the other tree codings (delta CSR, Elias-Fano, column codecs) are ONLY a storage and transport compression encoding.** They are decoded (expanded) into the explicit inode form when a file is loaded. Algorithms, queries, search, navigation, caches and the unified `$vmem` tiers **never run on LOUDS or BP**, because rank and select navigation is slow to process. The compressed form is judged by size and by exact round trip, never by navigation speed.

## Table of Contents

1. [Purpose and logical model](#1-purpose-and-logical-model)
2. [File conventions](#2-file-conventions)
3. [The header (96 bytes)](#3-the-header-96-bytes)
4. [Section table and streaming trailer](#4-section-table-and-streaming-trailer)
5. [Integrity: checks, core hash, full hash](#5-integrity-checks-core-hash-full-hash)
6. [SCHM: node struct and edge payload descriptors](#6-schm-node-struct-and-edge-payload-descriptors)
7. [NODE: the node table](#7-node-the-node-table)
8. [EDGE: CSR links and payload](#8-edge-csr-links-and-payload)
9. [Column codecs](#9-column-codecs)
10. [ORDR: storage order](#10-ordr-storage-order)
11. [TOPO: the physical topology encodings](#11-topo-the-physical-topology-encodings)
12. [Succinct primitives](#12-succinct-primitives)
13. [The loader, the explicit inode form and the cache layout](#13-the-loader-the-explicit-inode-form-and-the-cache-layout)
14. [Writer, staging and streaming](#14-writer-staging-and-streaming)
15. [Canonical form, versioning, memory mapped reads](#15-canonical-form-versioning-memory-mapped-reads)
16. [Verifier rules](#16-verifier-rules)
17. [Errors](#17-errors)
18. [Conversions and the inode correspondence](#18-conversions-and-the-inode-correspondence)
19. [Worked examples](#19-worked-examples)
20. [Comparison with other formats](#20-comparison-with-other-formats)
21. [Status and cross-links](#21-status-and-cross-links)

---

# 1. Purpose and logical model

One `.vgr` file holds exactly **one graph or one tree**. The logical model is the **inode model** of [`../../platform/vbf/26-inode-linked-structure.md`](../../platform/vbf/26-inode-linked-structure.md):

| Item | Rule |
| :--- | :--- |
| node | a **struct** (the node struct of `SCHM`); its `id` is stable and its `pos` is its dense position `0 .. n-1` in storage order (see the record below); every node is one inode of the generic user kind (Section 18) |
| tree | root first (position 0); the file says breadth first (`bfs`) or depth first preorder (`dfs`); parent, children and subtree are recoverable from the topology (Section 11) |
| graph | the start node first (position 0); the rest in **levels in the order a Dijkstra or A\* search settles them** (Section 10); the **spanning forest** of that search is the inode topology; every arc is also stored in the CSR link array |
| edge | a **struct**, a plain **dtype**, or a **conditional union** (one arm per condition tag stored per arc), chosen in `SCHM` |
| directed | flag; an undirected graph stores both arcs of every edge |
| weighted | flag set exactly when an edge payload exists; the cost of an arc is its first payload field (Section 6) |

**The logical inode record.** Every node is one record of four fields, `id, value, pos, parent_id`:

| Field | Rule |
| :--- | :--- |
| `id` | the stable node id; unique; it survives reordering (the `ORDR` entry of the position; `INDX` holds the inverse) |
| `value` | **any struct or dtype** (scalar, string, struct, container), described by the node struct of `SCHM`; stored in the `NODE` columns, indexed by `pos` |
| `pos` | the dense storage position `0 .. n-1` (preorder for depth first, level order otherwise); unique |
| `parent_id` | the `id` of the parent, the sentinel `NONE` (`0xFFFFFFFF`) for a root; a parent precedes its child (`pos(parent) < pos(child)`) |

`id` may differ from `pos`; when the order is the identity the id to pos map is not needed (`vgr_rec_identity`). For a **graph**, `parent_id` is the parent in the spanning forest of the search; the arcs themselves stay in the CSR links. `parent`, `first_child`, `next_sibling`, `subtree_end` and the CSR rows are **derived accelerators** over `pos` (rebuilt from `parent_id` and `pos` by `vgr_derive_links`); they are not fields of the record. The explicit in memory rule is unchanged: LOUDS and BP are storage compression only. Access: `vgr_rec_id`, `vgr_rec_pos`, `vgr_rec_value`, `vgr_rec_parent_id`.

Navigation API of the loaded explicit form (module `vgr`): `parent`, `first_child`, `next_sibling`, `subtree_end`, `child_count`, `child_at`, `children_of`, `ancestors`, `subtree`, `neighbors`, `level_of`, `node_field`, `arc_cost`.

# 2. File conventions

| Rule | Value |
| :--- | :--- |
| format | **binary only**; no text form exists in the file; `vgr_dump` prints a text view on demand (like `err.vrg`) |
| words | fixed width, **little endian**; integers in compressed streams are canonical ULEB128 |
| alignment | every section starts at a multiple of 8; every section length is a multiple of 8, so a file has **no padding between sections**; padding inside a section is defined per section and is zero |
| extension, magic | `.vgr`; magic `89 56 47 52 0D 0A 1A 0A` (`0x89`, `VGR`, CR LF, Ctrl-Z, LF; the same newline and 7-bit traps as VBF) |
| reserved | every reserved field is zero; a verifier rejects a non-zero reserved field |
| ids | node ids are dense positions; the original ids of the source container are kept in `ORDR` (`orig`) |
| names | none in the file (a name index is reserved, Section 21) |

# 3. The header (96 bytes)

| Offset | Size | Field | Rule |
| --: | --: | :--- | :--- |
| 0 | 8 | `magic` | Section 2 |
| 8 | 2 | `major` | `1` |
| 10 | 2 | `minor` | `0`; any other value is `ERR_VGR_BAD_VERSION` in this revision |
| 12 | 4 | `flags` | table below |
| 16 | 4 | `node_count` | `n`; zero in a streaming file (the trailer carries it) |
| 20 | 4 | `edge_count` | arcs `m` of a graph; zero for a tree; zero in a streaming file |
| 24 | 2 | `section_count` | at most 16; zero in a streaming file |
| 26 | 6 | reserved | zero |
| 32 | 32 | `core_hash` | SHA-256 (Section 5); zero in a streaming file |
| 64 | 32 | `full_hash` | SHA-256 (Section 5); zero in a streaming file |

| Bit | Flag | Meaning |
| --: | :--- | :--- |
| 0 | `TREE` | kind: 1 tree, 0 graph |
| 1 | `DIRECTED` | arcs are directed (graphs) |
| 2 | `WEIGHTED` | an edge payload exists (derived: set exactly when the edge schema is present) |
| 3 | `DFS` | tree order: 1 depth first preorder, 0 breadth first (trees only) |
| 4 | `NODE_SCHEMA` | the node struct has fields |
| 5 | `EDGE_SCHEMA` | an edge payload descriptor exists |
| 6 | `COMPRESSED` | column codecs and the delta CSR block are used (Sections 8, 9, 12) |
| 7 | `STREAMING` | no section table in front; counts, table and hashes live in a trailer (Section 4) |
| 8 | `PARENTS` | non-core section `PARN` (parent per position) is present |
| 9 | `ID_INDEX` | non-core section `INDX` (position of each original id) is present |
| 10 | `NAME_INDEX` | reserved (name index); a file with it set is `ERR_VGR_UNSUPPORTED` |
| 11 | `SHARED` | reserved (hash consed subtree sharing); `ERR_VGR_UNSUPPORTED` |

Bits 12 to 31 are zero. The **physical topology encoding** (explicit, louds, bp) is chosen per `TOPO` section, not by a header flag.

# 4. Section table and streaming trailer

Canonical section order and presence: `SCHM` (when bit 4 or 5 is set), `NODE`, `EDGE` (graphs), `ORDR`, `TOPO`, `INDX` (bit 9), `PARN` (bit 8). Core sections: `SCHM NODE EDGE ORDR TOPO`; `INDX` and `PARN` are derived data and non-core.

Table entry, 16 bytes: `tag` (4 ASCII bytes), `length` u32, `check` u32 (FNV-1a 32 bit of the payload), `codec` u8, 3 zero. The `codec` byte is the optional **entropy stage** over the whole payload: `0` none; `1` order zero range coder of the compression engine ([`../../platform/vvm/16-compression-engine-scope-and-layering.md`](../../platform/vvm/16-compression-engine-scope-and-layering.md) to doc 24 define the engines and the selection policy); other values reserved. This revision writes and accepts only `0` (`ERR_VGR_UNSUPPORTED` otherwise). The tree aware coding of Sections 9 to 12 is applied first; an entropy stage would sit on top of it.

Layout (not streaming): header, table (`16 * section_count` bytes), payloads. Payload `i+1` starts at the next multiple of 8 after payload `i` (never a gap, since lengths are multiples of 8). No bytes after the last payload.

**Streaming layout** (`STREAMING`): header (counts, `section_count`, hashes zero), payloads from offset 96, then the trailer:

```text
table entries (16 * section_count) | node_count u32 | edge_count u32 | core_hash 32 | full_hash 32 | section_count u32 | trailer_length u32 | "VGRT"
```

`trailer_length = 16 * section_count + 84` and counts the whole trailer. A reader locates it from the end. Header bytes 32 to 95 must be zero in a streaming file.

# 5. Integrity: checks, core hash, full hash

```text
leaf(s)    = SHA-256("VGRleaf" 00 || tag(4) || length u32le || payload)
core_input = "VGRcore" 00 || major u16le || (flags & 0x087F) u32le || node_count u32le || edge_count u32le || leaf(core sections in table order)
core_hash  = SHA-256(core_input)
full_input = "VGRfull" 00 || major u16le || minor u16le || (flags & 0x0F7F) u32le || node_count u32le || edge_count u32le || core_hash || leaf(non-core sections in table order)
full_hash  = SHA-256(full_input)
```

The core mask keeps kind, directed, weighted, order, schema bits, compressed and shared; the full mask clears only `STREAMING` (layout, not content), so a streamed and a plain file of the same content have equal hashes. Per section, `check` (FNV-1a 32) lets a reader reject one damaged section without hashing the file. Identity is over the encoded bytes: the same graph in plain and compressed form has different core hashes (canonical form, Section 15, fixes one encoding per option set).

# 6. SCHM: node struct and edge payload descriptors

Payload: `node_fields` u8, `edge_mode` u8, `node_stride` u16, `edge_slot` u16, `arms` u16, then the node tags, then the edge descriptor, padded to 8.

| Part | Rule |
| :--- | :--- |
| node struct | `node_fields` (at most 8) tag bytes; **natural layout**: field `k` at the next multiple of its width, stride = end rounded to the widest field; padding zero; endianness little |
| `edge_mode` 0 | no payload |
| `edge_mode` 1 | one dtype: one tag byte; slot = its width |
| `edge_mode` 2 | struct: field count u8 then tags (at most 8); natural layout; slot = stride |
| `edge_mode` 3 | **conditional union**: per arm (at most 4, ascending distinct `cond`): `cond` u8, `kind` u8 (0 none, 1 dtype with one tag, 2 struct with 1 to 4 tags), `count` u8, tags; the per-arc **condition tag** is stored in `EDGE`; slot = widest arm rounded up to 8 (at least 8); an arm of kind none stores zero words |
| cost | the cost of an arc is its first field (the dtype itself, or the first field of the arm; an arm of kind none costs zero); a graph without payload costs one per arc |

`node_stride` and `edge_slot` are redundant and verified.

# 7. NODE: the node table

Header: `count` u32, `stride` u32 (raw layout) or zero (column layout). Records are in storage order.

| Form | Layout |
| :--- | :--- |
| plain | array of structs, `count * stride` bytes, natural layout, padding zero, section padded to 8 |
| compressed | **struct of arrays**: one column per field in field order (Section 9), section padded to 8 |

Hot topology (Section 13) and cold payload columns are separate in memory; in the file the node struct columns are the cold part.

# 8. EDGE: CSR links and payload

Header: `arcs` u32, 4 zero. Rows are in storage positions; targets are storage positions; **each row is sorted ascending by target** (ties by original arc order) so the bytes are canonical.

| Part | Plain | Compressed |
| :--- | :--- | :--- |
| offsets and targets | `offsets` u32[n+1], `targets` u32[arcs], padded to 8 | the **delta CSR block** (Section 12): offsets as an Elias-Fano sequence, targets as zigzag-first then ULEB gaps |
| condition tags (mode 3) | `u8[arcs]` padded to 8 | one byte-width column |
| payload | `arcs * slot` bytes (struct in natural layout; union slot as 8 byte words), padded to 8 | one column per field (mode 1, 2), one 8 byte word column per slot word (mode 3) |

Trees have no `EDGE` section; their links are the topology.

# 9. Column codecs

A column is `codec` u8, `width` u8 (bytes of the value), 2 zero, `body_len` u32, body. Values are the zero extended `width` byte patterns.

| Id | Codec | Body | Access |
| --: | :--- | :--- | :--- |
| 0 | raw | `n * width` bytes | O(1) |
| 1 | for (frame of reference) | `base` u64, `bits` u8, 7 zero, packed `v - base` (LSB first bit packing) | O(1) |
| 2 | delta | `bits` u8, 3 zero, `blocks` u32, `anchors` u64[blocks] (first value of every block of 32), packed zigzag deltas (zero for the first of a block) | O(32) |
| 3 | rle | `runs` u32, 4 zero, `values` u64[runs], `starts` u32[runs] | O(log runs) |
| 4 | dict | `count` u32, `bits` u8, 3 zero, sorted `dict` u64[count] (at most 256), packed indexes | O(1) |

**Selection policy** (the engine policy of [`../../platform/vvm/18-compression-stores-and-selection-policy.md`](../../platform/vvm/18-compression-stores-and-selection-policy.md), restricted to these codecs): encode the column with every applicable codec, keep the smallest body, ties to the lower id. Deterministic: the same column always gets the same codec and parameters. Packed bit streams are zero padded to whole bytes. A verifier recomputes shape (lengths, `bits`, sorted dictionaries, increasing run starts, indexes below the dictionary size).

# 10. ORDR: storage order

Header (16 bytes): `starts` u32 (start nodes stored first; 1 in every file of this revision), `levels` u32, `algo` u8 (0 dijkstra, 1 astar, 2 bfs, 3 dfs), 7 zero.

**Graphs.** Position 0 is the start node. Nodes are stored in the order a search **settles** them; a **level** is a maximal run of nodes with equal key pair `(g, h)`, `g` the cost of the shortest path from the start, `h` the heuristic (always 0 for `algo` 0). Within a level the nodes ascend by original id. Nodes the search never reaches form the last level, `g = 0xFFFFFFFFFFFFFFFF`, `h = 0`, ascending by original id.

| Part | Plain | Compressed |
| :--- | :--- | :--- |
| level offsets | u32[levels+1] padded to 8 | widths as ULEB (first width, then zigzag width deltas) in a block `u32 bytes, u32 0, bytes` padded to 8 |
| level keys | `levels * 24` bytes: `g` u64, `h` u64, `tie` u32, 4 zero | three columns (`g`, `h` width 8; `tie` width 4) |
| `orig` (original id per position) | u32[n] padded to 8 | one column, width 4 |

`tie` is the original id of the first node of the level: the tie-break of the selection key. The selection rule that a reader can **resume**: among open nodes pick the minimum `(g + h, h, original id)`. With a consistent heuristic (`h(u) <= cost(u,v) + h(v)` for every arc; checked by the builder, `ERR_VGR_HEURISTIC`) the settled `f = g + h` never decreases (verified), and for Dijkstra `g` strictly increases from level to level. A\* continues past its goal until every node is placed, so the file is a total order.

**Trees.** `bfs`: level offsets (nodes of equal depth), then `orig`; `dfs`: `levels = 0`, then `orig`. Plain and compressed layouts as above. Children of a node keep their source order (an ordered tree); the order is breadth first or depth first preorder, stated by flag 3 and by `algo`.

# 11. TOPO: the physical topology encodings

The logical topology is the inode topology: for a tree the tree, for a graph the **spanning forest** of the search (`parent(i)` is the node whose arc fixed `g(i)`; unreached nodes have no parent). Header (16 bytes): `codec` u8, 3 zero, `chunks` u32, `chunk_nodes` u32, 4 zero.

| Codec | Name | Body | Used by |
| --: | :--- | :--- | :--- |
| 0 | explicit | `parent`, `first_child`, `next_sibling`, `subtree_end` as four u32[n] arrays (each padded to 8); `NONE = 0xFFFFFFFF`; `subtree_end` is `NONE` for breadth first | trees; streaming appends, in place edits, interop |
| 3 | explicit parent | `parent` u32[n] | graphs |
| 1 | louds | `chunks` chunk directory entries (`nodes` u32, `bytes` u32) then the chunk bit vector blocks (Section 12) | breadth first trees |
| 2 | bp | one directory entry then one bit vector block | depth first trees |

**LOUDS**: bits `1 0`, then `1^c 0` for each node in storage (level) order, `c` its child count: `2n + 1` bits. **Chunked**: a chunk is a node range `[from, to)` with its own bit vector block; the string `10` opens chunk 0 only; the concatenation of the chunks is the whole LOUDS string, so chunks decode independently and in parallel. **BP**: preorder, `1` opens a node, `0` closes it: `2n` bits (one chunk in this revision). The explicit arrays are **derived** from the parents (children ascend by position), so the three codecs are interchangeable and **convert losslessly and canonically**: `decode(louds or bp)` re-encoded as explicit is byte for byte the explicit file (tested).

`first_child`, `next_sibling` and `subtree_end` of the explicit codec must equal the values derived from `parent`; a depth first `subtree_end(i) = i + subtree size`, the inode `subtree_end` of the VBF inode format (descendants of `n` are the contiguous ids `[n, subtree_end(n))`).

# 12. Succinct primitives

| Primitive | Layout |
| :--- | :--- |
| bit vector block | `nbits` u32, `minflag` u32 (zero in this revision), `ceil(nbits/64)` u64 words (bit `i` is bit `i mod 8` of byte `i / 8`), directory `u32[nb+1]`, `nb = ceil(nbits/256)`: ones before each block of 256 bits (the last entry is the total); padded to 8. **rank** adds the directory entry and a bounded scan; **select** binary searches the directory then scans one block: O(log n). The directory costs 12.5 percent of the words (ESTIMATE; the loader does not need it) |
| Elias-Fano block | `count` u32, `l` u8, 3 zero, `universe` u64 (the last value), low `l` bits per value packed (padded to 8), high bits as a bit vector block of `count + (universe >> l) + 1` bits with a one at `(v >> l) + i`; `l = floor(log2(universe / count))` (0 when `universe < count`) |
| ULEB128 | canonical (no redundant zero groups) |
| delta CSR block | `rows` u32, `arcs` u32, `varlen` u32, 4 zero, Elias-Fano(arc offsets, `rows + 1` values), Elias-Fano(byte offsets of the rows in the stream), the ULEB stream (first target as zigzag of `target - row`, then gaps `target - previous`), padded to 8 |

All of these are **decoded sequentially by the loader** (one pass over the bits or bytes); `rank`, `select` and the random access functions exist for tools and for the verifier of the layout, not for queries.

# 13. The loader, the explicit inode form and the cache layout

| Item | Rule |
| :--- | :--- |
| loaded form | `VgrMem`: `parent`, `first_child`, `next_sibling`, `subtree_end`, `orig`, `pos` (inverse), level offsets, level keys; for graphs the CSR links (`off`, `tgt`) and payload; node struct columns. All are runs of 64 bit words of one pool |
| hot and cold | hot topology arrays (parent, links, levels, CSR) are contiguous and apart from the cold payload columns, so a traversal touches only hot lines; a navigation step reads one or two words |
| cache lines | the inode records of the interop view (Section 18) are packed 16 bytes per node (`parent`, `first_child`, `next_sibling`, `subtree_end`), four per 64 byte line, and 8-byte aligned in the file (explicit codec); the `$vmem` tiers cache these arrays and the CSR rows, never a LOUDS or BP string |
| plain load | explicit, plain sections are fixed width little endian arrays: a memory mapped file is read in place (zero decode); this revision copies them into the pool |
| compressed load | **chunked streaming decode**: LOUDS chunks are independent node ranges, so a loader decodes them in parallel (one task per chunk) into disjoint ranges of the explicit arrays, then numbers children level by level; huge files can expand **lazily per chunk** (a chunk is expanded when first touched); delta CSR rows decode from their byte offsets, columns decode value by value |
| decode throughput | ESTIMATE: 1 to 2 nodes per ns per core for LOUDS, 0.5 to 1 arc per ns for delta CSR; plain loads are bounded by memory bandwidth |

Size versus load time (ESTIMATE unless marked; one million node tree, 8 byte struct per node):

| Form on disk | Bytes per node | Load work | Load time class |
| :--- | --: | :--- | :--- |
| plain, explicit topology | 20 + struct | none (mapped) or one copy | instant |
| plain, louds topology | 4.4 + struct | one sequential pass | milliseconds per million nodes |
| compressed, louds, columns | about 3 + compressed struct | one pass plus column decode | tens of milliseconds |
| compressed, entropy stage on top (reserved) | smaller still | plus the entropy decode | memory bandwidth class |

**MEASURED** on the test corpus (random trees of 1 to 40 nodes with two small struct fields): compressed louds files are 55 percent of the plain explicit files; random digraphs with delta CSR and columns are 50 percent. Larger inputs approach the bits per node figures above.

# 14. Writer, staging and streaming

The writer takes the explicit in memory form and an option set: `COMPRESSED`, `STREAMING`, `PARENTS`, `ID_INDEX`, the topology codec and the LOUDS chunk size. Sections are written in the canonical order; the bytes are a function of the input and the options only (Section 15).

* **Streaming**: no section table in front; payloads are appended and the trailer (counts, table, hashes) is written last, so nothing before it is patched. Nodes can be appended level by level into an **explicit staging area** (the explicit codec is append-friendly: `parent`, `first_child`, `next_sibling` of finished levels never change); on close the staging area is **compacted** into louds or bp when the option asks for it.
* **Chunked LOUDS**: each chunk of N nodes has its own bit vector block and a directory entry; the directories add 5 to 10 percent over the bare 2 bits per node (ESTIMATE); an in place edit rebuilds the chunk that holds the node and every later chunk's child numbering is unaffected because chunks store child **counts**, not ids.
* **Builders** (module `order`): `vgr_tree_build` (bfs or dfs of child lists), `vgr_graph_search` (Dijkstra or A\*, the heuristic checked consistent first), `vgr_graph_relabel` (CSR in storage positions, rows sorted).

# 15. Canonical form, versioning, memory mapped reads

* **Canonical bytes**: sections in the order of Section 4; every padding byte zero; rows of `EDGE` sorted; children in source order; codec per column by the Section 9 policy; chunk size is an option recorded in the directory. The same graph and options always give the same file.
* **Versioning**: `major` 1, `minor` 0. A reader refuses a newer major; reserved flags and fields make a later minor unambiguous.
* **Memory mapped reads**: the 96 byte header and the table are read first; a plain explicit file needs no further parsing: each array is at `section offset + array offset` (all multiples of 8). A reader must check `check` or the hashes before trusting a mapping that may be damaged.

# 16. Verifier rules

`vgr_verify` runs the rules in order and returns the first violated one (Section 17).

| Rule | Check | Error |
| :--- | :--- | :--- |
| R1 | magic, major 1, minor 0, reserved zero, flags known, no reserved flag set | `BAD_MAGIC`, `BAD_VERSION`, `RESERVED_NONZERO`, `BAD_FLAGS`, `UNSUPPORTED` |
| R2 | section list equals the canonical list of the flags; lengths fit; no trailing bytes; trailer shape | `SECTION_TABLE`, `TRUNCATED`, `TRAILING_BYTES`, `TRAILER` |
| R3 | codec byte zero | `UNSUPPORTED` |
| R4 | per section FNV check | `SECTION_CHECK` |
| R5 | core and full hash | `CORE_HASH`, `FULL_HASH` |
| R6 | schema shape, dtype tags, redundant stride and slot | `SCHEMA`, `DTYPE` |
| R7 | node table length, column codecs, zero padding | `NODE_TABLE`, `CODEC` |
| R8 | CSR offsets monotone from 0 to `arcs`, rows sorted, targets below `n`, union tags known | `EDGE_TABLE` |
| R9 | `orig` is a permutation; level offsets strictly increasing from 0 to `n`; `tie` equals `orig` of the level start; `h = 0` for Dijkstra; `f` never decreases (A\*), `g` strictly increases (Dijkstra); only the last level may be unreached | `ORDER`, `LEVEL_KEYS` |
| R10 | topology decodes; parents precede children, one root; breadth first parents ascend and levels equal depth changes; depth first parents lie on the current path (preorder nesting); explicit links equal the derived links | `TOPOLOGY` |
| R11 | graphs: the parent arc exists with cost `g(child) - g(parent)`; no arc improves a label (`g(v) <= g(u) + cost`) | `TOPOLOGY`, `LEVEL_KEYS` |
| R13 | records: `id` unique and below `n`, `pos` dense and the inverse of `id`, `parent_id` exists and precedes the child | `ID_DUPLICATE`, `POS_RANGE`, `PARENT_MISSING`, `PARENT_ORDER` |
| R12 | `INDX` is the inverse of `orig`; `PARN` equals the parents | `INDEX` |

The inode rules of [`../../platform/vbf/26-inode-linked-structure.md`](../../platform/vbf/26-inode-linked-structure.md) Section 7 (parent before child, `subtree_end` nesting, preorder contiguity) apply to R10 unchanged. The loader decodes after R4 and R5, so a damaged compressed section never reaches a decoder; `vgr_load` alone trusts its input.

# 17. Errors

Registered in the global registry under the namespace of the module `vgr` (`vetra/platform/vre/registry`); the module `errors.vtra` holds the constants and `vgr_error_text`.

| Name | Meaning |
| :--- | :--- |
| `ERR_VGR_TRUNCATED`, `BAD_MAGIC`, `BAD_VERSION`, `RESERVED_NONZERO`, `BAD_FLAGS` | header shape (R1) |
| `ERR_VGR_SECTION_TABLE`, `SECTION_CHECK`, `CORE_HASH`, `FULL_HASH`, `TRAILER`, `TRAILING_BYTES` | container and integrity (R2 to R5) |
| `ERR_VGR_SCHEMA`, `DTYPE`, `NODE_TABLE`, `EDGE_TABLE`, `CODEC` | tables (R6 to R8) |
| `ERR_VGR_ORDER`, `LEVEL_KEYS`, `TOPOLOGY`, `INDEX` | order and topology (R9 to R12) |
| `ERR_VGR_ID_DUPLICATE`, `POS_RANGE`, `PARENT_MISSING`, `PARENT_ORDER` | inode record rules (R13) |
| `ERR_VGR_CAPACITY`, `ARGUMENT`, `RANGE`, `UNSUPPORTED` | caller errors and reserved features |
| `ERR_VGR_HEURISTIC`, `NEGATIVE_COST`, `NOT_TREE`, `CYCLE_IN_TREE`, `SHARED_FORM` | builder errors |

# 18. Conversions and the inode correspondence

| Direction | Function | Rule |
| :--- | :--- | :--- |
| csr store to `.vgr` graph | `vgr_graph_from_store` | int64 `off`, `cols`, weights; edge payload dtype uint64; Dijkstra or A\* order from a start node |
| `.vgr` graph to csr store | `vgr_graph_to_store` | original ids; rows sorted by target (stable for equal targets) |
| child lists to `.vgr` tree | `vgr_tree_from_store` | root and order flag; the children keep their order |
| `.vgr` tree to child lists | `vgr_tree_to_store` | original ids |

**Inode correspondence.** Position `i` is inode `i`; `parent`, `first_child`, `next_sibling`, `subtree_end` are the inode link fields of the VBF inode record; depth first files are the inode **preorder** with `subtree_end` (the `ELNK` arrays of the inode format are the CSR links of a graph). Every node is one inode of the **generic user node kind**: kind code **58** (`data_node`) of the kind-set mechanism of the inode format, in the kind set `data`; code **59** (`data_link`) names the link arrays; the kinds 0 to 57 of the inode format are not changed. The node struct schema is the `type` slot of the user kind (`SCHM` plays the role of the type pool entry); the payload reference is the position itself (the struct columns are indexed by position). A tool that walks code trees can therefore walk a `$tree` container with the same queries. Conversion between the `.vgr` explicit form and a VBF `INOD` section copies the four link arrays and the kind and flag columns (all constant here).

# 19. Worked examples

Common data. **Tree** (`vgr_spec_bytes`): original ids 0 to 4, root 3, children of 3 are `[0, 4]`, children of 0 are `[2, 1]`; node struct `{ byte kind; int32 weight }` (tags `80 42`, stride 8, `kind` at 0, `weight` at 4), `kind = depth + 1` (3 has kind 1, 0 and 4 kind 2, 2 and 1 kind 3), `weight = 10 * (id + 1)`. Breadth first order of original ids `[3, 0, 4, 2, 1]`, depth first `[3, 0, 2, 1, 4]`.

**Graph**: 6 nodes, directed, original ids 0 to 5, node struct `{ uint16 label }` (tag `51`, `label = 100 + id`), edge payload a **conditional union**: condition 0 an arm of kind dtype `uint32` (cost), condition 1 an arm of kind struct `{ uint32 cost; byte flag }` (slot 8; the cost is the low 4 bytes of the word, `flag` at byte 4). Arcs `source > target (cost, condition, flag)`: `0 > 3 (2, 0)`, `0 > 4 (9, 0)`, `1 > 0 (1, 0)`, `1 > 4 (3, 1, 8)`, `2 > 0 (4, 0)`, `2 > 1 (1, 1, 7)`, `3 > 5 (3, 0)`, `4 > 5 (1, 0)`; start node 2.

**Dijkstra** from 2: distances `2:0, 1:1, 0:2, 3:4, 4:4, 5:5`; levels `[2] [1] [0] [3 4] [5]` with keys `g = 0, 1, 2, 4, 5`, `h = 0`, `tie = 2, 1, 0, 3, 5`; `orig = [2, 1, 0, 3, 4, 5]`; spanning parents by position `NONE, 0, 1, 2, 1, 4` (node 4 settles through 1: 1 + 3). Rows by position, sorted by target position: `0: [1 (1, cond 1, flag 7), 2 (4, cond 0)]`, `1: [2 (1), 4 (3, cond 1, flag 8)]`, `2: [3 (2), 4 (9)]`, `3: [5 (3)]`, `4: [5 (1)]`, `5: []`: offsets `0 2 4 6 7 8 8`, targets `1 2 2 4 3 4 5 5`, condition tags `1 0 0 1 0 0 0 0`, payload words `1+7<<32, 4, 1, 3+8<<32, 2, 9, 3, 1`.

**A\*** from 2 with the consistent heuristic `h = [4, 3, 4, 3, 1, 0]` (distance estimate to node 5): settle order `2, 1, 4, 5, 0, 3`, `f = 4, 4, 5, 5, 6, 7` (never decreasing), six singleton levels with keys `(g, h) = (0,4) (1,3) (4,1) (5,0) (2,4) (4,3)`; `orig = [2, 1, 4, 5, 0, 3]`.

Hand computation of the structures that the bytes below contain: the breadth first tree has child counts `[2, 2, 0, 0, 0]` by position, so its LOUDS string is `10 110 110 0 0 0` (11 bits), word `0x6D` (bits 0, 2, 3, 5, 6 set); the depth first tree has subtree sizes `[5, 3, 1, 1, 1]`, so its BP string is `( ( ( ) ( ) ) ( ) )` (10 bits), word `0x97` (bits 0, 1, 2, 4, 7 set). Explicit topology of the breadth first tree: `parent = NONE 0 0 1 1`, `first_child = 1 3 NONE NONE NONE`, `next_sibling = NONE 2 NONE 4 NONE`, `subtree_end = NONE x 5`.

## 19.1 Tree, breadth first, explicit topology (392 bytes, COMPUTED)

Header (96 bytes):

```text
895647520d0a1a0a010000001100000005000000000000000400000000000000
53dd8fe358f7b185338873b4c1d1aec07ad1c0ce355a77507524eefd6efad956
f36f801a220a68756eea211a2207db68382813cb52c4f4e4d34b6199eef98ae4
```

Section table (4 entries of 16 bytes: tag, length, FNV check, codec, zero):

```text
5343484d10000000f594d7db00000000
4e4f4445300000003363a97200000000
4f52445238000000d67f4a4100000000
544f504f7000000071ca680600000000
```

SCHM (16 bytes at offset 160):

```text
02000800000000008042000000000000
```

NODE (48 bytes at offset 176):

```text
05000000080000000100000028000000020000000a0000000200000032000000
030000001e0000000300000014000000
```

ORDR (56 bytes at offset 224):

```text
0100000003000000020000000000000000000000010000000300000005000000
030000000000000004000000020000000100000000000000
```

TOPO (112 bytes at offset 280):

```text
00000000000000000000000000000000ffffffff000000000000000001000000
01000000000000000100000003000000ffffffffffffffffffffffff00000000
ffffffff02000000ffffffff04000000ffffffff00000000ffffffffffffffff
ffffffffffffffffffffffff00000000
```

## 19.2 Tree, depth first, explicit topology (376 bytes, COMPUTED)

Sections as 19.1 with flags `0x19`; `ORDR` is `01000000 00000000 03 00...` (starts 1, levels 0, algo 3) then `orig` = `3 0 2 1 4`; `subtree_end` = `5 4 3 4 5` (hand computed: preorder ends).

Header (96 bytes):

```text
895647520d0a1a0a010000001900000005000000000000000400000000000000
1dcd08fc495ed835ac868b2f8d91ab0dbe07623db19c5e7050f1b9e96a17bc58
93ea4065cb5bb37c7d05c15e14b420c3b977456a62b01adbe01c15032313b1b0
```

Section table (4 entries of 16 bytes: tag, length, FNV check, codec, zero):

```text
5343484d10000000f594d7db00000000
4e4f44453000000073e0111a00000000
4f52445228000000d3fdcff600000000
544f504f70000000defa991000000000
```

SCHM (16 bytes at offset 160):

```text
02000800000000008042000000000000
```

NODE (48 bytes at offset 176):

```text
05000000080000000100000028000000020000000a000000030000001e000000
03000000140000000200000032000000
```

ORDR (40 bytes at offset 224):

```text
0100000000000000030000000000000003000000000000000200000001000000
0400000000000000
```

TOPO (112 bytes at offset 264):

```text
00000000000000000000000000000000ffffffff000000000100000001000000
00000000000000000100000002000000ffffffffffffffffffffffff00000000
ffffffff0400000003000000ffffffffffffffff000000000500000004000000
03000000040000000500000000000000
```

## 19.3 The same tree with LOUDS and with BP topology (COMPUTED)

The `TOPO` section of the breadth first tree with codec 1, and of the depth first tree with codec 2 (`chunks = 1`, `chunk_nodes = 5`, directory entry `nodes = 5, bytes = 24`, then the bit vector block: `nbits` 11 or 10, `minflag` 0, the word, directory `0, 5`):

TOPO (48 bytes at offset 280):

```text
0100000001000000050000000000000005000000180000000b00000000000000
6d000000000000000000000005000000
```

TOPO (48 bytes at offset 264):

```text
0200000001000000050000000000000005000000180000000a00000000000000
97000000000000000000000005000000
```

## 19.4 Graph, Dijkstra order, union edge payload (592 bytes, COMPUTED)

Header (96 bytes):

```text
895647520d0a1a0a010000003600000006000000080000000500000000000000
aa934f20637a3891f702f83ec8aad7b5dededd15d590561a3db66881a8d28334
145edafafff949dd753586b5d71f38cb170f03ce4913fbb3f4ad2a0bd31d5066
```

Section table (5 entries of 16 bytes: tag, length, FNV check, codec, zero):

```text
5343484d180000003123f69800000000
4e4f44451800000038fb379b00000000
4544474590000000e70b948800000000
4f524452b8000000e4220d4100000000
544f504f28000000e4cfd07500000000
```

SCHM (24 bytes at offset 176):

```text
010302000800020051000101520102025280000000000000
```

NODE (24 bytes at offset 200):

```text
060000000200000066006500640067006800690000000000
```

EDGE (144 bytes at offset 224):

```text
0800000000000000000000000200000004000000060000000700000008000000
0800000001000000020000000200000004000000030000000400000005000000
0500000000000000010000010000000001000000070000000400000000000000
0100000000000000030000000800000002000000000000000900000000000000
03000000000000000100000000000000
```

ORDR (184 bytes at offset 368):

```text
0100000005000000000000000000000000000000010000000200000003000000
0500000006000000000000000000000000000000000000000200000000000000
0100000000000000000000000000000001000000000000000200000000000000
0000000000000000000000000000000004000000000000000000000000000000
0300000000000000050000000000000000000000000000000500000000000000
020000000100000000000000030000000400000005000000
```

TOPO (40 bytes at offset 552):

```text
03000000000000000000000000000000ffffffff000000000100000002000000
0100000004000000
```

## 19.5 Graph, A\* variant

Same sections; `ORDR` has `algo` 1, six levels, level offsets `0 1 2 3 4 5 6`, keys `(g,h,tie) = (0,4,2) (1,3,1) (4,1,4) (5,0,5) (2,4,0) (4,3,3)`, `orig = 2 1 4 5 0 3`; spanning parents by position `NONE 0 1 2 1 4`; rows and payload follow the new positions (file of 624 bytes, COMPUTED, hex in `vetra/tests/stdlib/graphs/vgr_spec_bytes.expect`).

## 19.6 Compressed forms (MEASURED)

The compressed forms are not given byte by byte; the tests check exact round trips and size ratios on 1 to 40 node trees and digraphs of up to 40 nodes and 120 arcs (Section 13) and the equality of every loaded form with the builder's explicit form.

# 20. Comparison with other formats

| Form | Graphs | Trees | Struct nodes and edges | Order stored | Integrity | Compression | Streaming |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `.vgr` | yes | yes | yes, typed (struct, dtype, union) | search order with resumable level keys; bfs or dfs | per section check, core and full hash | tree aware (louds, bp, delta CSR, columns) | append plus trailer |
| plain CSR arrays | yes | as graph | no | no | none | none | no |
| GraphML, DOT, GML | yes | as graph | text attributes | no | none | none | no |
| Newick | no | yes | labels and lengths only | one preorder text | none | none | text |
| Parquet like columnar | as tables | as tables | columns | no | per page checks | per column codecs | row groups |
| VBF inode section | no | yes (code trees) | fixed inode kinds | preorder | module hashes | delta ULEB | yes |

# 21. Status and cross-links

Built (module `vetra/std/graphs/vgr`): everything above except the reserved items: the entropy stage (`codec` byte 1), the name index, the shared (hash consed) form, multi start searches, parallel decode, lazy per chunk expansion and mapped zero decode loads (the code copies plain arrays into the pool). `docs/.vetra/std/graphs/vgr/GAPS.md` lists them.

Cross-links: [`../core/std-data-structures-library.md`](../core/std-data-structures-library.md) Section 5 formats, [`../core/std-algorithms-library.md`](../core/std-algorithms-library.md), [`../core/std-data-structures-library.md`](../core/std-data-structures-library.md), [`../../platform/vbf/26-inode-linked-structure.md`](../../platform/vbf/26-inode-linked-structure.md), [`../../platform/vbf/10-integrity-hashes-and-seal-binding.md`](../../platform/vbf/10-integrity-hashes-and-seal-binding.md), [`../../platform/vvm/16-compression-engine-scope-and-layering.md`](../../platform/vvm/16-compression-engine-scope-and-layering.md), [`../../engines/vmem-compressed-succinct-store-note.md`](../../engines/vmem-compressed-succinct-store-note.md), [`../../conventions/dsa-containers-and-algorithms-conventions.md`](../../conventions/dsa-containers-and-algorithms-conventions.md).

## Container profile (add-only)

A `.vgr` file can be stored or transferred wrapped in the unified value container (`docs/conventions/unified-value-container-format.md` Sections 15 and 18): the native bytes are carried unchanged as a byte run, so the format above is not altered and native files stay readable. `storage_vgr_wrap`, `storage_vgr_unwrap` and `storage_vgr_open_any` (either form) and the node value column helpers `storage_vgr_column_put` and `storage_vgr_column_get` live in `vetra/platform/storage_container/vgr_profile.vtra`. A column codec id inside the section table is not defined.

## Value container mapping
The module's storage values map onto the unified value container (part `vgr_container` of the library):

* .vgr image: image wrap: text schema, uint version, text kind, byte run, SHA-256 address; functions `vgr_to_container`, `vgr_from_container`.

Wrap only (file image kept byte exact); column level mapping lives in the platform storage container profile, not here. Float data is passed as bit patterns; the container refuses non canonical NaN.
