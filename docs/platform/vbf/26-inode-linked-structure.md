# VBF: INODE-LINKED STRUCTURE (SECTIONS `INOD` AND `ELNK`)

- **NOTE**: Status **DESIGN**, revision **2.2** (additive on 2.1). VBF has no program-wide tree ([`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md)). This file gives VBF every capability an AST gives (parent, children, siblings, ancestors, descendants, subtree ranges, call graph in and out, type hierarchy, containment, def-use, scope chains, source ranges, instantiation links) with **flat arrays, fixed-size records, no pointers, no per-node allocation, `O(1)` navigation, `O(k)` children, streamable**. The model is the file-system inode: one small record per entity, direct slots for common edges, an indirect table for long lists. Companion: [`../dcvbf/21-recovery-inode-links.md`](../dcvbf/21-recovery-inode-links.md). All sizes are **ESTIMATE** until the prototype encoder confirms them.

## Table of Contents

1. [The `INOD` Section](#1-the-inod-section)
2. [Encoding, Sizes, Order, Hashes](#2-encoding-sizes-order-hashes)
3. [Link Arrays (`ELNK`)](#3-link-arrays-elnk)
4. [Navigation API and Streaming](#4-navigation-api-and-streaming)
5. [Capability and Size Tables](#5-capability-and-size-tables)
6. [Merge, Link and Renumbering](#6-merge-link-and-renumbering)
7. [Verifier Rules, Errors, Seal](#7-verifier-rules-errors-seal)
8. [Cross-Links](#8-cross-links)

---

# 1. The `INOD` Section

| Item | Rule |
| :--- | :--- |
| kind | core kind **16** `INOD` (first free core slot, [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5); derived edge arrays are non-core kind **41** `ELNK` (Section 3) |
| inode id | the dense entity id of the module: position in the array (not stored). It equals the 32-bit lower uid of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 9; a merged module qualifies it with a module id (`mod:u32` + `id:u32` = 64-bit global id, Section 6) |
| numbering | **preorder**: a node precedes its descendants, so descendants of `n` are exactly the contiguous ids `[n, subtree_end(n))` |
| tree | left-child / right-sibling stored as `first_child` and `next_sibling`; in canonical preorder both are **implied** (`first_child = n + 1` when `subtree_end > n + 1`; `next_sibling = subtree_end(n)` when it is below `subtree_end(parent)`) and are stored only in the stream (linked) form where ids are provisional and not yet preorder |
| record | fixed logical fields: `kind`, `flags`, `parent`, `first_child`, `next_sibling`, `subtree_end`, direct slots `type`, `def`, `scope`, `range`, and `indirect` (index into the indirect table or zero) |
| `range` slot | logically direct, physically a column of `ELNK` (non-core), so source positions never enter `core_hash` |
| blocks and instructions | an instruction is **not** an inode (too many); it is addressed as a **site id** = (function inode, instruction index). A basic block is an inode only when the function has flag `BLKNODE` (debuggers, linters); its `first_insn` and `insn_count` are its direct slots |

Inode kinds (6-bit code, values only):

| Code | Kind | Parent | Direct slots used |
| :-: | :--- | :--- | :--- |
| 0 | `module` | none or merged root | none |
| 1 | `function` | module, type, impl, scope | `type` = signature, `scope` = enclosing |
| 2 | `global` | module | `type` |
| 3 | `import` | module | `def` = resolved export inode (or zero), `type` |
| 4 | `struct` | module, scope | `type` |
| 5 | `class` | module, scope | `type`, `def` = base class |
| 6 | `enum` | module, scope | `type` |
| 7 | `trait` | module, scope | `type` |
| 8 | `variant` | enum | `type` = payload |
| 9 | `field` | struct, class | `type` |
| 10 | `param` | function | `type` |
| 11 | `variable` | scope | `type` |
| 12 | `block` | function | `first_insn`, `insn_count` |
| 13 | `scope` | function, scope | `scope` = enclosing |
| 14 | `type_param` | generic entity | `type` = bound |
| 15 | `instance` | module | `def` = generic inode, `type` |
| 16 | `macro` | module | none |
| 17 | `alias` | module, scope | `type` |
| 18 | `impl` | module | `type` = implementing type, `def` = trait |
| 19 | `constant` | module, scope | `type` |

`flags`: `OPEN` (subtree_end not final, stream form), `LINKED` (explicit links stored), `INDIRECT`, `POISONED` (mirrors `DIDX`), `BLKNODE`, `GENERIC`, `EXPORTED`, `HASRANGE`.

# 2. Encoding, Sizes, Order, Hashes

Canonical stored form is a column-wise delta stream, `ULEB` everywhere ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 7), in this field order per inode: `kind` (1 B), `flags` (1 B, or merged with kind when flags are zero), `parent_delta` = `n - parent` (`ULEB`), `size` = `subtree_end - n` (`ULEB`, 1 for a leaf), `type` (`ULEB`, zero = none, else `type_index + 1`), `def_delta` (zigzag against `n`, only when the kind uses `def`), `scope_delta` (`n - scope`). A checkpoint table every `32` inodes (byte offset and the running state) gives random access in at most 31 decodes (bounded, so `O(1)`). A cache or non-sealed file may set section flag `WIDE`: **fixed 32-byte records** (eight `u32` for `kind|flags`, `parent`, `first_child`, `next_sibling`, `subtree_end`, `type`, `def`, `scope`), mmap-able, true `O(1)`. `WIDE` is never canonical.

| Entity kind | Encoded bytes ESTIMATE |
| :--- | :-: |
| function | 8 to 12 |
| global, constant, alias | 6 to 8 |
| struct, class, enum, trait | 7 to 10 |
| field, param, variant, type_param | 4 to 6 |
| variable, scope | 4 to 6 |
| block (`BLKNODE`) | 5 to 7 |
| import, impl, instance | 7 to 10 |
| macro | 4 to 6 |
| average over a typical module | 8 to 16 budget, about 9 expected |

Canonical order: the canonical traversal of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3 defines the preorder; children of a node are sorted by their canonical uid order; the same traversal numbers `ENTY`, so inode id equals entity id and `INOD` has no remap table in canonical form. Hashes: `INOD` is core and has an ordinary section leaf hash; `ELNK` is non-core, enters `full_hash` only ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 2.1); per-function `lhash` and `chash` are unchanged because function-local inode records are derivable from the `FREC` and are not part of its payload.

# 3. Link Arrays (`ELNK`)

Every graph is a set of edges `(source id, target id, label)`. Two physical forms:

| Form | Layout | Use |
| :--- | :--- | :--- |
| **tree form** (list) | out-degree up to `2` in the two direct slots; larger lists in the **indirect table**: entry = (`count`, `block`), blocks of `16` target deltas with a `next` block id, up to three levels (single, double, triple indirect, as in ext inodes); append-only | stream form, graphs still growing, small graphs |
| **array form** (CSR) | `offsets` (`n + 1` delta `ULEB`) and `targets` (sorted delta `ULEB`, optional parallel `labels`); the reverse graph is the transpose stored the same way | canonical form of every graph read by tools or passes |

Rule: a graph is stored in array form in canonical output when its edge count is at least `n`; below that it stays as direct slots plus indirect entries. A producer in stream form always uses the tree form and the finisher converts in one linear pass (counting sort for the transpose).

| Graph | Source to target | Label |
| :--- | :--- | :--- |
| call out and in | caller function to callee function; reverse = `callers` | call-site id (function, instruction index) |
| type graph | struct and class to `field` inodes (containment), type to base, `impl` to trait and to implementing type | edge role (field, base, impl, bound) |
| instantiation | `instance` to generic inode (mirrors `INST` rows of kind 15, which stay authoritative) | argument list index |
| def-use | definition inode to use sites; reverse `defs_of(site)` | site id |
| scope chain | `scope` inode to enclosing `scope` (also the `scope` slot); `variable` to declaring scope | none |
| import graph | `import` inode to resolved export inode (`IMPI`) | ordinal |
| macro links | call-site to `macro` inode and to the `MACX` record index | expansion id |
| diagnostic anchors | site id to `DIAG` row; `poisoned` inode to `PERR` row | row index |
| source map | inode and site to range index, then `SRCH` file id and `DBGL` line | range index |

`ELNK` content is **derived**: it can be rebuilt from `ENTY`, `FLOW`, `TYPS`, `INST`, `IMPI`, `MACX`, `DIAG`, `DBGS`, `DBGL`; it is therefore non-core, strippable, and `vbf verify` can recompute and compare it (rule `VI-12`).

# 4. Navigation API and Streaming

VBF-level queries (library part `inode`, proposal; every call is on an opened module, ids are `u32`, global ids `u64`):

| Query | Meaning | Cost |
| :--- | :--- | :-: |
| `parent(n)` | parent id | `O(1)` |
| `first_child(n)`, `next_sibling(n)` | LCRS step (implied in canonical form) | `O(1)` |
| `children_of(n)` | iterate children via `first_child` then `next_sibling` | `O(k)` |
| `subtree(n)` | the id range `[n, subtree_end(n))` | `O(1)` |
| `is_ancestor(a, d)` | `a <= d < subtree_end(a)` | `O(1)` |
| `ancestors(n)` | follow `parent` | `O(depth)` |
| `lca(a, b)` | climb by `subtree_end` containment | `O(depth)` |
| `callees(f)`, `callers(f)` | CSR rows | `O(k)` |
| `uses(d)`, `defs(site)` | def-use rows | `O(k)` |
| `type_of(n)` | `type` slot | `O(1)` |
| `scope_of(n)`, `scope_chain(n)` | `scope` slot, then repeat | `O(1)`, `O(depth)` |
| `range_of(n)` | `range` column | `O(1)` |
| `fields_of(t)`, `bases_of(t)`, `instances_of(g)` | type graph rows | `O(k)` |
| `entity_at(site)` | function inode by site id | `O(1)` |

Streaming producer: the function's inodes (function, params, scopes, variables, optional blocks) are emitted as an `INOD` chunk **right after the `FREC`** of that function with provisional ids from the declaration counter; a function-local subtree is complete at emission, so its `subtree_end` is final (`OPEN` clear). Containers whose children are still arriving (module, struct, class, enum, trait, impl) are emitted `OPEN` and closed by **fix-up rows** `(inode, field, value)` appended as a chunk (append-only, last row wins, same rule as `supersede` in [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) Section 2); the `TRLR` (kind 31) carries a **fix-up index** (chunk sequence of the last fix-up per container) so a reader applies the overlay without scanning. Forward edges (`type`, `def`, `scope`, callees) are immutable once emitted. Reverse edges (`callers`, `uses`, `instances_of`) are complete only at `TRLR`; before that they are marked `OPEN` and a consumer needing them waits on the `linked` state of the uid (the `await` protocol of the stream document Section 5). Async consumers (the lowering pipeline, passes, tools) may therefore navigate **down and up** and read **forward edges** of any completed function without waiting for the end of the stream.

# 5. Capability and Size Tables

| AST capability | Inode structure that provides it |
| :--- | :--- |
| traversal (pre-order, post-order, level) | preorder array scan; post-order = reverse of `subtree_end` closing; children via LCRS |
| scopes and name resolution | `scope` slot and scope chain; `scope` inodes; `variable` parent = scope; names live only in DCVBF |
| type check and inference results | `type` slot per inode; type graph; the `FREC` carries resolved types |
| rename and refactor | `uses(d)` def-use rows plus DCVBF `RSYM` keyed by inode; core hash unchanged |
| hover and go to definition | `type_of`, `def` slot, `range_of`, DCVBF names |
| optimization passes (inline, dce, icf, licm) | call graph in and out, `subtree` ranges for containment, `chash` per function |
| codegen and lowering | `FLOW` bodies plus inode `type` and `parent` for layout; `INST` provenance |
| formatter | DCVBF `RAST` and trivia hung off inodes ([`../dcvbf/21-recovery-inode-links.md`](../dcvbf/21-recovery-inode-links.md)) |
| linter and borrow-style summaries | def-use rows, scope chains, block inodes, effect summaries in `DIDX` |
| debugger stack and inline frames | `DBGI` plus `parent` chain of inlined function inodes, `range_of` |
| macro expansion view | macro links to `MACX`, DCVBF `RTOK` |
| diagnostics | diagnostic anchors (`DIAG`, `PERR`), `range_of`, `ancestors` for context |
| containment and hierarchy queries | `subtree`, `is_ancestor`, type graph |
| generics and instantiation | instantiation edges, `INST` provenance |

| Representation | Bytes per entity ESTIMATE | Notes |
| :--- | :-: | :--- |
| pointer-based AST node (64-bit: header, kind, parent, first child, next sibling, type, symbol pointers, allocator overhead) | 64 to 96 | per-node allocation, pointer chasing, not streamable |
| `INOD` canonical (ULEB deltas) | 8 to 12 | about 85 percent smaller than the AST node |
| `INOD` `WIDE` | 32 | about 55 to 65 percent smaller, mmap-able |
| `ELNK` link arrays | 2 to 4 per edge | derived, strippable |
| total tree-navigation overhead of a module | about 10 to 16 per entity, 2 to 4 per edge | AST: 100 or more per entity, ESTIMATE |

# 6. Merge, Link and Renumbering

| Rule | Statement |
| :--- | :--- |
| id widening | after a merge an id is the pair (`mod`, `id`); module `A` keeps `mod 0`, `B` becomes `mod 1`; `ELNK` targets use the 64-bit form only for cross-module edges (flag per row group) |
| append | `merge(A, B)` appends the `INOD` records of `B` with every id increased by `base = count(A)` (preorder preserved) and records the **id remap table** (`B` id to merged id, sorted `ULEB` pairs, working data, not stored) |
| re-parenting | the module inode of `B` becomes a child of a merged root inode (kind `module`); the root's `subtree_end` is patched by a fix-up row; no record of `A` is rewritten |
| imports | an `import` inode of either side whose `IMPI` row resolves to an export of the other gets its `def` slot set through the remap; the edge is also recorded in the import graph |
| edges | call, type, def-use and scope edges of `B` are remapped through the table; reverse arrays are transposed at finish |
| canonical finish | renumber by the canonical preorder, drop `LINKED` explicit links, convert graphs to array form (Section 3), rebuild `ELNK`, drop the remap table |
| link-time passes | inlining and dead-code elimination mark inodes dead; a dead function and its subtree are removed by range deletion and a compaction pass that renumbers once |

# 7. Verifier Rules, Errors, Seal

The rules are the family **`VI-nn`** (inode), run in check 6 `decl` (structure) and, for `ELNK`, check 17 `debug` level skipping. No new error code: failures map to `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with the check name and rule id in the payload ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7); the band for a dedicated family stays **PENDING CONVENTION (R8-VBF-06)**.

| Rule | Level | Statement |
| :--- | :-: | :--- |
| VI-01 | safe | record count equals the entity count of `ENTY`; every `kind` known |
| VI-02 | safe | `parent(n) < n` for every inode except the root(s); no cycle is possible and none is accepted |
| VI-03 | safe | `n < subtree_end(n) <= count`; `subtree_end(n) <= subtree_end(parent(n))` |
| VI-04 | safe | nesting: ranges of two nodes are nested or disjoint (no partial overlap) |
| VI-05 | safe | parent/child consistency: `n` lies in the range of `parent(n)`, and the first child and next sibling (stored or implied) have `parent` equal to `parent(n)` |
| VI-06 | safe | children of a node chain through `next_sibling` exactly to the end of its range (no skipped or duplicated child) |
| VI-07 | safe | every `type`, `def`, `scope`, `insn` slot and every edge target is in range; `type` indexes `TYPS`; `scope` is a `scope` inode or zero and an ancestor of `n` |
| VI-08 | safe | kind rules of Section 1 (`field` parent is `struct` or `class`, `param` parent is `function`, `block` only with `BLKNODE`, and so on) |
| VI-09 | safe | indirect entries: block chains finite, total equals `count`, depth at most three |
| VI-10 | safe | `OPEN` is clear and no fix-up is pending in a non-stream module |
| VI-11 | canonical | preorder equals the canonical traversal; children in canonical uid order; `first_child` and `next_sibling` not stored |
| VI-12 | canonical | `ELNK` arrays sorted ascending per row, `offsets` monotone, equal to the recomputed derived graphs; checkpoint table exact |

Limits are checked before memory is reserved (check 16 `limits`): inode count at most `2^32 - 1` per module, nesting depth at most `4096`, edge count per row at most `2^24`. **Seal interplay**: `INOD` is core and sits in `core_hash`, so a signature covers tree shape; `ELNK` is in `full_hash` only, and `vbf strip --derived` may remove it without touching the core hash; a reader that finds `ELNK` missing rebuilds it in one linear pass. A module in stream form is never sealed (stream document Section 1).

# 8. Cross-Links

[`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) · [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`../dcvbf/21-recovery-inode-links.md`](../dcvbf/21-recovery-inode-links.md)
