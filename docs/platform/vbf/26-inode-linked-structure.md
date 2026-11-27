# VBF: INODE-LINKED STRUCTURE (SECTIONS `INOD` AND `ELNK`)

- **NOTE**: Status **DESIGN**, revision **2.2** (additive on 2.1). VBF has no program-wide tree ([`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md)). This file gives VBF every capability an AST gives (parent, children, siblings, ancestors, descendants, subtree ranges, call graph in and out, type hierarchy, containment, def-use, scope chains, source ranges, instantiation links) with **flat arrays, fixed-size records, no pointers, no per-node allocation, `O(1)` navigation, `O(k)` children, streamable**. The model is the file-system inode: one small record per entity, direct slots for common edges, an indirect table for long lists. Companion: [`../dcvbf/21-recovery-inode-links.md`](../dcvbf/21-recovery-inode-links.md). Sections 8 to 14 (second expansion of 2.2, additive: kind ids `0` to `19`, `INOD` and `ELNK` numbers and all 2.1 ids unchanged) make the kind set **complete**: every entity, type, container, dunder and construct class of the construct registry has an inode kind or a documented reason it has none, with a kind grammar, per-class link rules, worked examples and verifier rules. All sizes are **ESTIMATE** until the prototype encoder confirms them.

## Table of Contents

1. [The `INOD` Section](#1-the-inod-section)
2. [Encoding, Sizes, Order, Hashes](#2-encoding-sizes-order-hashes)
3. [Link Arrays (`ELNK`)](#3-link-arrays-elnk)
4. [Navigation API and Streaming](#4-navigation-api-and-streaming)
5. [Capability and Size Tables](#5-capability-and-size-tables)
6. [Merge, Link and Renumbering](#6-merge-link-and-renumbering)
7. [Verifier Rules, Errors, Seal](#7-verifier-rules-errors-seal)
8. [Kind Sets and Record Extensions](#8-kind-sets-and-record-extensions)
9. [The Complete Inode Kind Table](#9-the-complete-inode-kind-table)
10. [The Kind Grammar](#10-the-kind-grammar)
11. [Link Rules per Class](#11-link-rules-per-class)
12. [Dtype and Container Layout in Type-Graph Inodes](#12-dtype-and-container-layout-in-type-graph-inodes)
13. [Worked Examples](#13-worked-examples)
14. [Consistency Table](#14-consistency-table)
15. [UVCF Homogeneous Segments & adv-math-calc Analytical DAG Pipeline](#15-uvcf-homogeneous-segments--adv-math-calc-analytical-dag-pipeline)
16. [Cross-Links](#16-cross-links)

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

`flags`: `OPEN` (subtree_end not final, stream form), `LINKED` (explicit links stored), `INDIRECT`, `POISONED` (mirrors `DIDX`), `BLKNODE`, `GENERIC`, `EXPORTED`, `HASRANGE`; Section 8 adds `BODYNODE` and `GENERATED`. The table above lists kinds `0` to `19`; kinds `20` to `57` and the construct codes of every kind are in Section 9.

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
| state graph | `state` to `state` (target of its `transition` inode or `GRPH` edge); mirrors `GRPH` | event inode |
| pipeline graph | `pipe_unit` to the next `pipe_unit`, `pipeline` to its units; mirrors `GRPH` chain | none |
| flow graph | `flow_node` to `flow_node` (visual edges of a flowchart) | operator code (the edge operator of the construct registry) |
| capture graph | `closure` to the captured variable or parameter inode (mirrors the `capture` inode `def` slot) | capture mode (by value, shared, mutable) |
| override graph | method to the overridden method; `impl` to trait items | none |
| attribute graph | `attribute` to the annotated inode (the parent) and to the inode it names, if any | none |

`ELNK` edge arrays are **derived**; its two columns `range` and `ccode` (Section 8) are stored, non-core and strippable. The edge arrays can be rebuilt from `ENTY`, `FLOW`, `TYPS`, `INST`, `IMPI`, `MACX`, `DIAG`, `DBGS`, `DBGL`; it is therefore non-core, strippable, and `vbf verify` can recompute and compare it (rule `VI-12`).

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

The rules are the family **`VI-nn`** (inode), run in check 6 `decl` (structure) and, for `ELNK` and `VI-23`, check 17 `debug` level skipping. No new error code: failures map to `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) with the check name and rule id in the payload ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7); the band for a dedicated family stays **PENDING CONVENTION (R8-VBF-06)**.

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
| VI-13 | safe | kind set: `kset` is `0`, `1` or `2`; every `kind` is at most `19` for `0`, a tier `E` kind of Section 9 for `1`, any known kind for `2`; `BODYNODE` only on `function`, `closure`, `suite`, `state` and only with `kset` `2`; tier `B` kinds only inside a `BODYNODE` owner |
| VI-14 | safe | record size per kind: a record carries exactly the field set of its kind (Section 9 letters); a slot outside the set is zero; the `scope` slot of `dtype`, `container`, `type_ctor`, `engine_decl` is a layout word (no scope check); a `WIDE` record is 32 bytes with zero padding for every kind |
| VI-15 | safe | child-kind legality: for every inode the pair (`kind(parent)`, `kind(n)`) is in the grammar of Section 10; the roots are `module` or `manifest`; a shared code resolves to the kind its parent allows |
| VI-16 | safe | arity and order of Section 10: one body per function, closure and suite, last; `loop` has exactly one `scope` child and it is last; `expr_op` and `expr_access` child counts by `ccode`; `branch` children order (condition, then arms); `pattern` form derivable |
| VI-17 | safe | `def` target kind per kind: `import` to an export or function or global or zero; `export` to a declaration; `instance` to an inode with `GENERIC`; `closure` to a function; `capture` to a `variable` or `param` that is an ancestor-scope of the closure; `impl` to a `trait` or zero; `class` to a `class`; `transition` to a `state` of the same `stmac`; `pipe_unit` to a `function`; `macro_call` to a `macro`; `name_ref` to a declaration whose role equals its `ccode`; `label` to a `loop` or `scope`; `dtype`, `container`, `type_ctor` to a type node |
| VI-18 | safe | layout word: tag is not reserved and its base class equals the kind (`dtype` tag with a dtype nibble, `container` byte with a container nibble); own `2` or `3` requires growth `0`, `lazy` clear and minimum capacity `0`; `lazy` only with own `1`; `fixed` requires the tag to be `int`, `uint`, `float`, `bool` or a `cmplx` family and the width at most 32 bits (64 only with the top-of-file control) and excludes `elastic`; `secret` excludes any compression mark; header units equal the table value of the tag where the table fixes it; the node of a `$frac`, `$decimal`, byte or string element under a parametric container is refused (pending rule) |
| VI-19 | safe | flags: `GENERATED` only on inodes inside an `expansion` subtree; `GENERIC` only on an inode with a `type_param` child; `EXPORTED` only on declarations under a `module`; `BLKNODE` and `BODYNODE` exclusive per function |
| VI-20 | canonical | `ELNK` `ccode` column: every code is in the code set of the kind (Section 9), is the canonical code of its alias group, and the zigzag delta decodes to a value that is a known code or zero; kinds `capture`, `expansion`, `pattern` have zero |
| VI-21 | safe | qualifier list: sorted, unique, every entry in class `qual` of Section 14, no pair the conventions exclude (for example abstract with final), entries only on kinds with `Q` |
| VI-22 | canonical | the state, pipeline, capture, override, flow and attribute graphs equal the recomputation from the tree slots, `GRPH` and `FLOW` (state edge endpoints are states of one `stmac`, the label is an event of it; flow labels are edge operator codes) |
| VI-23 | debug | consistency (tool `vbf verify --kinds`): the mapping of Section 14 is total over the construct registry; every code seen in a module maps to a kind allowed by the parent |

Limits are checked before memory is reserved (check 16 `limits`): inode count at most `2^32 - 1` per module, nesting depth at most `4096`, edge count per row at most `2^24`. **Seal interplay**: `INOD` is core and sits in `core_hash`, so a signature covers tree shape; `ELNK` is in `full_hash` only, and `vbf strip --derived` may remove it without touching the core hash; a reader that finds `ELNK` missing rebuilds it in one linear pass. A module in stream form is never sealed (stream document Section 1).

# 8. Kind Sets and Record Extensions

VBF stays a **lowered IR** (owner answer A, 2026-11-15; [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.2): plain VBF carries no 16-bit construct code in a core section. The inode kinds below are **structure** (what a node is), the construct codes are **detail** (which construct spelled it) and live in a non-core column. Both stay navigable in `O(1)`.

| Kind set (`kset`, `u8` in the `INOD` section header, hashed with the core) | Kinds present | Use |
| :-: | :--- | :--- |
| `0` `ir` | `0` to `19` (first draft of 2.2) | smallest sealed builds; every other class folds into these kinds (column `ir` fold of Section 9) |
| `1` `entity` | `ir` plus every kind of tier `E` in Section 9 (`20` to `41`, `43`) | default for tools, linters, debuggers, link-time passes |
| `2` `full` | `entity` plus every kind of tier `B` (`42`, `44` to `57`) | formatter, refactoring, DCVBF-bearing builds: the multi-tree form that covers everything an AST covered |

A reader may always **fold** a module to a lower set (`vbf strip --inode-detail <set>`, proposal): a kind folds to its `ir` fold kind, or its record is dropped when the fold is `omitted` and its children are re-parented to the nearest kept ancestor (preorder and `subtree_end` recomputed in one linear pass). Tier `B` records exist only inside a function, closure or suite that has flag `BODYNODE`; without the flag the body is addressed by site ids exactly as in Section 1 (an instruction is still never an inode).

| Extension | Rule |
| :--- | :--- |
| kind byte | bits `0` to `5` the kind; bit `6` flag `BODYNODE`, bit `7` flag `GENERATED` (the inode was produced by a macro, template or comptime expansion). The 2.2 flags byte is unchanged; flags are now ten bits |
| `ccode` column | non-core column of `ELNK`: the 16-bit construct code of the construct registry as a **zigzag `ULEB` delta against the default code of the kind** (one byte when equal, two or three when not); zero means no code. An **alias spelling shares the code of its construct** (`$yld` and `$yield` store one code); the spelling is a DCVBF fact |
| qualifier list | binding, ownership, visibility, memory-tier, topology, ordering and modifier qualifiers (Section 14, class `qual`) are a sorted list of `u16` codes in the **indirect table** of the inode (flag `INDIRECT`); no record grows |
| literal and constant slot | for kinds that use `L`, the `def` slot holds the `CNST` index plus one (zero when none) |
| layout word | for kinds `dtype`, `container`, `type_ctor`, `engine_decl` the `scope` slot is **not** a scope: it is the layout word of Section 12 (such kinds are never scoped) |
| `WIDE` | record stays **32 bytes** for every kind: the 16 spare bits of word zero hold a copy of `ccode` (cache form only, never canonical, never hashed); slots a kind does not use must be zero; `range` and `ccode` columns remain in `ELNK` |
| canonical size | fixed field set per kind (letters of Section 9): `K` kind byte (flags merged when zero), `P` parent delta, `Z` size are always present (3 bytes); each slot letter adds 1 to 2 bytes; a kind never stores a field outside its set, so the record length is a function of the kind and the slot values only |

# 9. The Complete Inode Kind Table

Tier `E` entity (stored from kset `entity`), tier `B` body (kset `full`, inside a `BODYNODE` owner). Slots: `T` type (`TYPS` index plus one), `D` def, `S` scope, `A` layout word (in the `S` slot), `Q` qualifier list, `L` literal (`CNST` index plus one in `D`). Codes are written as `0x` hex of the 16-bit code; `a to b` is the contiguous run of one category. Kind ids `0` to `19` keep their 2.2 numbers.

| Id | Kind | Tier | Construct codes mapped | Slots | Bytes | `ir` fold |
| :-: | :--- | :-: | :--- | :-: | :-: | :--- |
| 0 | `module` | E | `0xB000` to `0xB003` (std, package, module, namespace), `0x8600` file root, `0x8601` module body | none | 3 | root |
| 1 | `function` | E | `0x9000`, `0x9001` (fn, main), `0x9100`, `0x9101` (method, operator), `0x9300`, `0x9301` (init, drop), `0x9400`, `0x9401` (fw, eval), `0x9501` (dec), `0x9600` to `0x960F` (hooks), `0xD008` (kernel) | T S Q | 5 to 9 | root |
| 2 | `global` | E | `0x1000`, `0x1001` (module level), `0x1200` static, `0x1300` rodata, `0xA003` object, `0x6200` to `0x6202` handles | T Q | 4 to 7 | root |
| 3 | `import` | E | `0xB100`, `0xB101`, `0xB102`, `0xB200`, `0x8608` | T D | 5 to 8 | root |
| 4 | `struct` | E | `0xA100`, `0xA102` (struct, union), `0xD20E` to `0xD211` (routine handle types) | T | 4 to 6 | root |
| 5 | `class` | E | `0xA000`, `0xA001`, `0xA002` | T D | 5 to 8 | root |
| 6 | `enum` | E | `0xA101`, `0xA600` (Result), `0xA603` (Option) | T | 4 to 6 | root |
| 7 | `trait` | E | `0xA200` | T | 4 to 6 | root |
| 8 | `variant` | E | `0xA103`, `0xA601`, `0xA602`, `0xA604`, `0xA605` | T | 4 to 5 | root |
| 9 | `field` | E | `0xA300`, `0xA301`, `0xE101` (current state) | T Q | 4 to 6 | root |
| 10 | `param` | E | `0x860B` | T Q | 4 to 6 | root |
| 11 | `variable` | E | `0x1000`, `0x1001` (local), `0xA003` (local object) | T S Q | 5 to 7 | root |
| 12 | `block` | E | none (basic block from `FLOW`, flag `BLKNODE`) | first_insn, insn_count | 5 to 7 | root |
| 13 | `scope` | E | `0x8602` block, `0x8902` comptime block, `0x890A` hygiene scope, `0x9302` defer | S | 4 to 5 | root |
| 14 | `type_param` | E | `0x1A00`, `0x1A01` (lifetimes); type and const parameters have no code (derived, Section 14) | T | 4 to 5 | root |
| 15 | `instance` | E | `0x8701` generic application, `0x8901` template instantiation site | T D | 5 to 8 | root |
| 16 | `macro` | E | `0xA500` (build synthesizer) | none | 3 to 4 | root |
| 17 | `alias` | E | `0x2000` type, `0x2001` newtype | T | 4 to 6 | root |
| 18 | `impl` | E | `0xA201` impl, `0xA400` companion | T D | 5 to 8 | root |
| 19 | `constant` | E | `0x1100` | T Q L | 4 to 7 | root |
| 20 | `export` | E | `0xB103`, `0xB104`, `0xB400` (export all), `0x8609` | T D | 5 to 8 | omitted |
| 21 | `closure` | E | `0x9200` | T D S Q | 6 to 10 | `function` |
| 22 | `capture` | E | none (derived from the free variables of a closure or async frame) | T D | 4 to 6 | omitted |
| 23 | `stmac` | E | `0xE000` to `0xE00A` (formal models), `0xE200` to `0xE604` and the other named machines of categories `0xE2` to `0xE6` (70), `0xB408`, `0x2501` (async frame) | T D Q | 5 to 8 | omitted (`GRPH` authoritative) |
| 24 | `state` | E | `0xE105`; `0x9300` as qualifier marks the initial state | T D Q | 5 to 8 | omitted |
| 25 | `transition` | E | `0xE102`, `0xE103` | T D | 5 to 8 | omitted |
| 26 | `event` | E | `0xE107` | T | 4 to 5 | omitted |
| 27 | `pipeline` | E | `0xB40D`, `0xB40E`, `0xB40F`, `0xB410`, `0xD000`, `0xD003` to `0xD007` | T Q | 4 to 7 | omitted |
| 28 | `pipe_unit` | E | `0xD001` (the pipeline step construct) | T D | 5 to 8 | omitted |
| 29 | `routine` | E | `0xD200` to `0xD20D` | T D Q | 5 to 9 | `function` |
| 30 | `flow_node` | E | `0xF000` to `0xF019` | T | 4 to 6 | omitted |
| 31 | `suite` | E | `0xC300` to `0xC308` | T S | 5 to 8 | `function` |
| 32 | `engine_decl` | E | `0x4100` to `0x4103`, `0xD300` to `0xD319` | T A | 5 to 9 | omitted |
| 33 | `manifest` | E | `0x8600` (file root of a manifest or build file) | none | 3 | omitted |
| 34 | `manifest_item` | E | `0xB500` to `0xB52C`, `0xB600` to `0xB60D`, `0x880A`, `0x880B` | L D | 4 to 7 | omitted |
| 35 | `attribute` | E | `0x5000` to `0x501A`, `0x5100` to `0x510B`, `0x5200` to `0x5205`, `0x5300` to `0x530B`, `0x5400` to `0x5417`, `0x5500` to `0x5520`, `0x5600` to `0x5612`, `0x1901`, `0x1902`, `0x9500`, `0xA401` to `0xA403`, `0xE106`, `0x8800`, `0x8801`, `0x8805`, `0x8806`, `0x8A00`, `0x8A01` | D | 4 to 7 | omitted |
| 36 | `bound` | E | `0x870B` constraint clause, `0xE104` state invariant | T D | 5 to 8 | omitted |
| 37 | `dtype` | E | `0x8707` (the tag byte is in the layout word) | A D | 5 to 9 | omitted |
| 38 | `container` | E | `0x8708`, `0x8702`, `0xB401` to `0xB407`, `0xB409` to `0xB40C`, `0xD002` (the container byte is in the layout word) | A D T | 6 to 10 | omitted |
| 39 | `dunder` | E | all 70 dunder codes `0x0001` to `0x0A0E` (the subsystem is the category nibble) | T | 4 to 6 | omitted |
| 40 | `macro_call` | E | `0x8900` | D | 5 to 8 | omitted |
| 41 | `expansion` | E | none (derived: the generated product of one call) | none | 3 to 4 | omitted |
| 42 | `label` | B | `0x3008`, `0xC109`, `0x8606` | D | 4 to 6 | omitted |
| 43 | `type_ctor` | E | `0x8703` to `0x8706`, `0x8709`, `0x870A`, `0x870D` | A D T | 6 to 10 | omitted |
| 44 | `stmt` | B | `0x3000` to `0x3007`, `0x3100` to `0x310C`, `0x3200` to `0x320F` except `0x3202`, `0x8603`, `0x8604`, `0x8605`, `0xC007`, `0xA501`, and the statement-position intrinsics of Section 14 | T D | 4 to 7 | omitted |
| 45 | `branch` | B | `0xC000`, `0xC004`, `0xC008`, `0xC00A`, `0xC00C`, `0xC00D` | T | 4 to 5 | omitted |
| 46 | `arm` | B | `0xC001`, `0xC002`, `0xC003`, `0xC005`, `0xC006`, `0xC009` | none | 3 to 4 | omitted |
| 47 | `loop` | B | `0xC100` to `0xC105`, `0xC00B` | S | 4 to 5 | omitted |
| 48 | `handler` | B | `0xC200` to `0xC203`, `0x9604` (finally, in a try position) | S | 3 to 5 | omitted |
| 49 | `ct_guard` | B | `0xC400` to `0xC42D`, `0x8807` (only the taken arm is stored; excluded arms are DCVBF `RRES`) | none | 3 to 4 | omitted |
| 50 | `expr_call` | B | `0x8500`, `0x8501`, the call-position intrinsics of Section 14, `0xC204`, `0xC205` | T D | 5 to 8 | omitted |
| 51 | `expr_op` | B | `0x8505` to `0x8509`, `0x7000` to `0x7006`, `0x7100` to `0x7106`, `0x7200` to `0x720E`, `0x7300` to `0x731A`, `0x7400` to `0x7404`, `0x7500` to `0x750F`, `0x3202`, `0x1801`, `0x1903` | T D | 4 to 7 | omitted |
| 52 | `expr_access` | B | `0x8502`, `0x8503`, `0x8504`, `0x1B00`, `0x1B01`, `0xA404`, `0xA405` | T D | 4 to 7 | omitted |
| 53 | `expr_agg` | B | `0x850B` to `0x850E` | T | 4 to 5 | omitted |
| 54 | `literal` | B | `0x8200` to `0x820C` | T L | 4 to 7 | omitted |
| 55 | `range` | B | `0x850A`, `0xC106` | T | 4 to 5 | omitted |
| 56 | `pattern` | B | none (the form is derived from slots and children, Section 10) | T D | 4 to 6 | omitted |
| 57 | `name_ref` | B | `0x8300` to `0x8306`, `0x8309`, `0x830A`, `0x830D`, `0x830E` (the role code of the referenced name) | T D | 4 to 7 | omitted |

Shared codes: a code that the registry assigns once but that is used in two positions takes the kind **allowed by the parent** (Section 10): `0x9300` init is a `function` under a type and a `state` marker under a `stmac`; `0x9604` is a `function` (hook) or a `handler`; `0x1000` and `0x1001` are `global` under a module and `variable` elsewhere; `0xA003` likewise; `0x2501` is a qualifier of a function and the code of its `stmac` frame. Operators are not separate inodes: the operator is the `ccode` of its `expr_op` (shape codes `0x8506` and `0x8507` are used when the operator has no code of its own); ranges are `range` inodes; the flowchart edge operators are labels of the flow graph (Section 11). Average canonical size over a typical `full` function body is about 5 bytes per inode (ESTIMATE); over an `entity` module about 5 to 6 bytes plus one byte of `ccode` column.

# 10. The Kind Grammar

Groups: `DECL` = `function global constant struct class enum trait impl alias macro import export stmac pipeline routine suite engine_decl flow_node`; `POOL` = `dtype container type_ctor instance dunder`; `EXPR` = `expr_call expr_op expr_access expr_agg literal range name_ref closure branch scope`; `STMTSET` = `stmt branch loop handler ct_guard scope label variable constant macro_call expansion attribute`.

| Parent kind | Allowed child kinds |
| :--- | :--- |
| (root) | `module`, `manifest` (a merged root has only `module` children) |
| `module` | `DECL`, `POOL`, `attribute`, `macro_call`, `expansion`, `ct_guard`, `module` (namespace) |
| `function` | `param type_param bound attribute scope block closure stmac label` |
| `global`, `constant` | `attribute`, `EXPR` (initializer, kset `full`) |
| `struct` | `field function constant global alias type_param bound attribute ct_guard macro_call expansion` |
| `class` | the `struct` set plus `impl struct` |
| `enum` | `variant function constant alias type_param bound attribute impl ct_guard macro_call expansion` |
| `trait` | `function constant alias type_param bound attribute` |
| `variant` | `field attribute` |
| `impl` | `function constant global alias type_param bound attribute ct_guard macro_call expansion` |
| `field`, `param` | `attribute`, `EXPR` (default), `pattern` (param only) |
| `variable` | `attribute`, `EXPR` (initializer) |
| `scope` | `STMTSET`, `DECL`, `EXPR` |
| `type_param` | `bound attribute` |
| `alias` | `type_param attribute` |
| `import`, `export` | `attribute` |
| `macro` | `param attribute` |
| `macro_call` | `expansion` |
| `expansion` | `DECL STMTSET EXPR field variant param` |
| `closure` | `param capture type_param bound attribute scope block EXPR label` |
| `stmac` | `state transition event field bound attribute function type_param` |
| `state` | `transition field attribute function scope` |
| `transition` | `EXPR attribute` |
| `event` | `field attribute` |
| `pipeline` | `pipe_unit pipeline function field attribute type_param` |
| `pipe_unit` | `function field attribute` |
| `routine` | `function scope attribute param` |
| `flow_node` | `flow_node attribute EXPR scope` |
| `suite` | `param scope attribute` |
| `engine_decl` | `field attribute` |
| `manifest` | `manifest_item` |
| `manifest_item` | `manifest_item literal` |
| `attribute` | `attribute literal name_ref EXPR` |
| `stmt` | `EXPR variable constant label pattern scope` |
| `branch` | `EXPR pattern scope arm stmt` |
| `arm` | `pattern EXPR scope stmt` |
| `loop` | `pattern variable EXPR range scope label` |
| `handler` | `handler variable pattern scope EXPR` |
| `ct_guard` | `ct_guard STMTSET DECL EXPR field variant param` |
| `expr_call` | `EXPR` |
| `expr_op` | `EXPR pattern type_ctor` |
| `expr_access`, `expr_agg`, `range` | `EXPR` |
| `pattern` | `pattern literal range variable` |
| `block`, `capture`, `bound`, `instance`, `dtype`, `container`, `type_ctor`, `dunder`, `label`, `literal`, `name_ref` | none (leaves; edges of types and operands are link arrays, Section 11) |

Arity and order rules: a function, closure or suite has at most one body (`scope` or, for a closure, one `EXPR`), and it is the last child; a `loop` has exactly one `scope` child and it is last; a `branch` with code `0xC000` is `EXPR`, `scope`, then arms only; `0xC004` and `0xC008` are `EXPR` then arms only; `0xC00C` has exactly three `EXPR` children; an `arm` has its `pattern` first (absent for the `0xC002` and `0xC006` arms); `expr_op` has one child (unary), two (binary, assignment, indexed forms) or three (conditional), and a cast has an `EXPR` then a `type_ctor`; `expr_access` index form has two children, field form one; `range` has zero to two; `stmt` with code `0x3000` or `0x3001` has at most one child. **Pattern forms** need no code: leaf with `def` zero is a wildcard; leaf with a `variable` child is a binding; a `literal` or `range` child is a value pattern; `def` = `variant`, `struct` or `class` inode with sub-`pattern` children is a destructuring pattern; two or more `pattern` alternatives under one arm are an or-pattern.

# 11. Link Rules per Class

Edges are labelled as in Section 3; every forward edge is also a direct slot where the kind has one (`def` for an out-degree of one: `import`, `export`, `instance`, `capture`, `transition`, `macro_call`, `name_ref`, `label`), so those edges never need an array row, only their transpose.

| Class (kinds) | Call graph | Type graph | Def-use | Scope chain | Other graphs |
| :--- | :--- | :--- | :--- | :--- | :--- |
| function, method, hook, init, drop, kernel | out and in nodes; call label is the site id | `type` = signature; `impl` or `struct` to method as role member | defs are `param`, `variable`; uses are `name_ref` (kset `full`) or site ids | `scope` slot = enclosing scope, a method's is its `impl` | override graph for `0xA403`; instantiation when `GENERIC` |
| closure | calls through the closure value reach it by `def` of the `name_ref`; a direct call is an ordinary edge | `type` = function type; the environment is the captured set | the `capture` inode is the definition seen inside the body | `scope` slot = the scope where it is created | capture graph (tree form, few edges) |
| async function | the function plus the `await` call edges, label has the await bit | the `stmac` frame `type` is a struct whose fields are the saved locals | saved locals are `field` inodes of the frame, uses go through them | frame states share the function scope | state graph: state to state, label = the site id of the await |
| struct, class, union | none | containment edges to `field`; `class` `def` = base; `impl` edges | field uses: defs are `field` inodes | `scope` of a nested type = enclosing scope | instances when generic |
| enum, variant | none | containment to `variant`; `variant` `type` = payload | patterns and constructors use `variant` by `def` | none | none |
| trait, impl | none | `impl` `def` = trait, `type` = implementing type; trait items to impl items | method uses | none | override graph |
| type_param, bound, instance | none | `type_param` `type` = bound; `bound` `def` = trait; `instance` `def` = generic, `type` = instantiated | none | none | instantiation edges, argument list index into `INST` (authoritative) |
| alias, newtype | none | `type` = target type; `newtype` is nominal (own `TYPS` id) | uses by `name_ref` | enclosing | none |
| dtype | none | leaf; `def` = base dtype (`cmplx` to its component, `$frac` to its integer, `$decimal` to `uint4`, `str` to its character dtype); layout word | none | none | none |
| container | none | `def` = element type; roles key and value from the `INST` argument row; layout word | none | none | none |
| type_ctor | none | `def` = operand type; reference and pointer carry own = borrowed in the layout word | none | none | none |
| dunder | none | `type` = singleton type | uses are engine reads (def-use rows by `def` of `name_ref`) | none | none |
| stmac, state, transition, event | handler functions are call-graph nodes | `type` = state struct | state field uses | none | state graph, `GRPH` mirrors it |
| pipeline, pipe_unit, routine | `routine` is a call target (spawn edge) | none | none | none | pipeline graph chain, `GRPH` mirrors it |
| flow_node | none | none | none | none | flow graph, label = edge operator code |
| engine_decl | none | `A` layout word, `type` = descriptor | uses by `name_ref` | none | none |
| import, export | none | `import` `type`; `export` `type` | `def` = resolved export or exported entity | none | import graph (`IMPI`), export runs (`EXPT`) |
| macro, macro_call, expansion | none | none | generated inodes are ordinary definitions with `GENERATED` | `scope` kind `0x890A` is the hygiene scope | macro links to `MACX`; `range` of a generated inode is the call range |
| attribute | none | none | none | none | attribute graph |
| manifest, manifest_item | none | none | `def` = `IMPI` row (dependency items) | none | none |
| body kinds (`stmt`, `branch`, `arm`, `loop`, `handler`, `ct_guard`, `expr_*`, `literal`, `range`, `pattern`, `name_ref`, `label`) | `expr_call` `def` = callee, so call edges equal `FLOW` call sites | `type` slot per expression | `name_ref` `def` = declaration; `pattern` `def` = declared `variable` | `scope` kinds and `loop` `scope` slot | label `def` = the loop or scope it names |

Physical form per graph (rule of Section 3 unchanged: array form when the edge count is at least the inode count `n`): call graph, def-use and type graph are normally array form in whole-program canonical output (edge count above `n`) and tree form in small modules; the transposes (`callers`, `uses`, `instances_of`) follow the form of their forward graph; state, pipeline, flow, capture, override and attribute graphs are nearly always below `n` and stay as direct slots plus indirect entries; the scope chain is only the `scope` slot and never an array. Example sizes in Section 13 show both forms.

# 12. Dtype and Container Layout in Type-Graph Inodes

Dtype, container, reference and descriptor nodes live as children of the module (the type pool, children in canonical uid order) and are the type-graph nodes the `type` and `def` slots point to. Their memory layout and allocation rules (the dtype layout rules and the container allocation rules of the language conventions) are a **layout word** `A` kept in the `scope` slot. Capacity and size are runtime values and are never in an inode; only the **rules** are.

| Bits | Field | Values |
| :-: | :--- | :--- |
| `0` to `7` | tag | the one-byte dtype tag or container byte (dtype base nibble and width nibble, or container type nibble and container nibble); reserved tags are refused |
| `8` to `9` | own | `0` plain value, always owned; `1` owned heap (capacity may exceed length); `2` borrowed view (capacity zero, zero allocation); `3` literal in read-only data (capacity zero) |
| `10` | lazy | the empty state allocates nothing and constructs no element (capacity zero until first growth; only with own `1`) |
| `11` | elastic | the declared width is a ceiling: storage may be narrower and stretches on demand (all non-parametric numeric, character and byte dtypes) |
| `12` | fixed | fixed element width, no stretching (parametric family); compression is still mandatory |
| `13` | secret | never compressed or deduplicated (violation is `ERR_VMEM_POLICY_VIOLATION`) |
| `14` to `16` | growth | `0` none (fixed, view, value); `1` double from the minimum; `2` reserve rule: the larger of twice the capacity and the used count plus the request; `3` per-core slab pool; `4` node descriptors in slab pools; `5` to `7` reserved |
| `17` to `20` | align | `0` alignment of the element type; `k` greater than zero alignment `2^(k-1)` bytes |
| `21` to `26` | header | header size in 8-byte units (zero: variable, derived from the argument list) |
| `27` to `31` | min capacity | log2 of the minimum capacity (zero when none) |

Reference words (ESTIMATE where the source says PENDING; computed by the bit table above):

| Node | Layout word | Reading |
| :--- | :-: | :--- |
| `int32` | `0x00060842` | tag `0x42`, plain value, elastic ceiling, alignment 4 |
| `cmplx-float32` | `0x000608A2` | tag `0xA2`, plain value, components are ceilings, alignment of the component |
| `byte` | `0x00020080` | tag `0x80`, plain value, alignment 1 |
| `$secret` byte buffer | `0x00022080` | the same with `secret` set |
| `$frac(uint64)` | `0x006808B3` | tag `0xB3` (owner decision for the `$frac` block), 24-byte header, alignment 8 |
| `$str` owned | `0x20884590` | tag `0x90`, owned, lazy, doubling from sixteen bytes, 32-byte header, alignment 8 |
| `&str` borrowed | `0x00880290` | the same tag, own `2`, no growth, header still 32 bytes, capacity zero |
| `$str` literal in `$rodata` | `0x00880390` | own `3` |
| `$stack[T]` owned | `0x008E8546` | tag `0x46`, lazy, reserve rule, slab alignment 64, 32-byte header (data, top, capacity, epoch) |
| `$list[int32]` owned | `0x18604540` | tag `0x40`, lazy, doubling from eight elements, 24-byte header |
| `&$list[int32]` borrowed | `0x00280240` | tag `0x40`, own `2`, handle header of one unit |

How the rules appear: an **owned** value and its **borrowed** view are two nodes (`container` with own `1` and `type_ctor` with own `2`, linked by `def`), so a function signature taking a borrowed list points at the view node and a local that owns a list points at the owner node; an **empty** container is the owner node with `lazy` set (the rule is on the type, the empty state is a run-time value); elements of a container are the `def` edge to the element dtype node, which carries its own word (so a list of `cmplx-float32` is a `container` over a `dtype` with `0x000608A2`, and `$vmem` may store it as split compressed columns without a different node); the parametric family sets `fixed` and its element dtype must be `int`, `uint`, `float`, `bool` or a `cmplx` form (rule `VI-18`); `$frac`, `$decimal`, `byte` and string elements in a parametric container are **PENDING** in the sources and are refused until the owner decides. Plain `TYPS` is unchanged (lowered tags); the layout word is the only place plain VBF keeps the source dtype tag, and only from kset `entity`.

# 13. Worked Examples

All ids are canonical preorder. Columns: `n` inode id, `par` parent, `size` = `subtree_end - n`, `T` `TYPS` index plus one, `D` def, `S` scope, `cc` construct code. Types in each example are numbered from one in the order stated. Illustrative Vetra, not a test vector.

## 13.1 Struct with a method (kset `entity`)

```vetra
$struct: point { int32 x; int32 y; }
$impl: point {
    $mtd: sum(&point self) -> int32 { $ret self.x + self.y; }
}
$fn: main() -> int32 {
    $var: point p <- point(1, 2);
    $ret p.sum();
}
```

Types: `t1` `int32`, `t2` `point`, `t3` `fn(&point) -> int32`, `t4` `fn() -> int32`, `t5` `&point`.

| n | kind | par | size | T | D | S | cc |
| :-: | :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| 0 | `module` | | 10 | | | | `0x8600` |
| 1 | `struct` | 0 | 3 | 2 | | | `0xA100` |
| 2 | `field` | 1 | 1 | 1 | | | `0xA301` |
| 3 | `field` | 1 | 1 | 1 | | | `0xA301` |
| 4 | `impl` | 0 | 3 | 2 | | | `0xA201` |
| 5 | `function` | 4 | 2 | 3 | | | `0x9100` |
| 6 | `param` | 5 | 1 | 5 | | | `0x860B` |
| 7 | `function` | 0 | 3 | 4 | | | `0x9000` |
| 8 | `scope` | 7 | 2 | | | | `0x8602` |
| 9 | `variable` | 8 | 1 | 2 | | 8 | `0x1000` |

Canonical bytes: `3 + 4 + 4 + 4 + 5 + 5 + 4 + 5 + 4 + 5 = 43` (4.3 per inode); `ccode` column `11` bytes (nine zero deltas, the method code differs from the kind default by `0x100`, zigzag `0x200`, two bytes). Links (every graph is below `n = 10` edges, so **tree form**, direct slots): call graph `7 -> 5` label site `(7, 1)`; type graph containment `1 -> [2, 3]` role field and `4 -> 1` role impl (the `impl` inode `T` slot); def-use `uses(9) = [(7, 1)]`, `uses(6) = [(5, 0), (5, 1)]`, `uses(2) = [(5, 0)]`, `uses(3) = [(5, 1)]`; scope chain `9 -> 8`. Were the call graph above `n` edges, array form would read `offsets` over rows `0..9` (`[0,0,0,0,0,0,0,0,1,1,1]`), `targets = [5]`, `labels = [(7,1)]`.

Body of `sum` under kset `full` (flag `BODYNODE` on `5`; ids from `5`, later ids shift by seven):

| n | kind | par | size | D | cc |
| :-: | :--- | :-: | :-: | :-: | :-: |
| 5 | `function` | 4 | 9 | | `0x9100` |
| 6 | `param` | 5 | 1 | | `0x860B` |
| 7 | `scope` | 5 | 7 | | `0x8602` |
| 8 | `stmt` | 7 | 6 | | `0x3000` |
| 9 | `expr_op` | 8 | 5 | | `0x7300` |
| 10 | `expr_access` | 9 | 2 | 2 | `0x8504` |
| 11 | `name_ref` | 10 | 1 | 6 | `0x8302` |
| 12 | `expr_access` | 9 | 2 | 3 | `0x8504` |
| 13 | `name_ref` | 12 | 1 | 6 | `0x8302` |

`uses(6) = [11, 13]`, `uses(2) = [10]`, `uses(3) = [12]`: the def-use rows now point at body inodes; the site ids still address the instructions.

## 13.2 Generic instantiation and a container-using function (kset `entity`)

```vetra
$fn: first[T](&$list[T] xs) -> T { $ret xs[0]; }
$fn: use_it() -> int32 { $var: $list[int32] v <- $list[int32](); $ret first[int32](&v); }
```

Types: `t1` `fn(&$list[T]) -> T`, `t2` `fn() -> int32`, `t3` `$list[int32]`, `t4` `fn(&$list[int32]) -> int32`, `t5` `&$list[int32]`.

| n | kind | par | size | T | D | S/A | cc / flags |
| :-: | :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| 0 | `module` | | 11 | | | | `0x8600` |
| 1 | `function` | 0 | 3 | 1 | | | `0x9000`, `GENERIC` |
| 2 | `type_param` | 1 | 1 | | | | |
| 3 | `param` | 1 | 1 | | | | `0x860B` |
| 4 | `function` | 0 | 3 | 2 | | | `0x9000` |
| 5 | `scope` | 4 | 2 | | | | `0x8602` |
| 6 | `variable` | 5 | 1 | 3 | | S 5 | `0x1000` |
| 7 | `dtype` | 0 | 1 | | | A `0x00060842` | `0x8707` |
| 8 | `container` | 0 | 1 | 3 | 7 | A `0x18604540` | `0x8708` |
| 9 | `type_ctor` | 0 | 1 | 5 | 8 | A `0x00280240` | `0x8703` |
| 10 | `instance` | 0 | 1 | 4 | 1 | | `0x8701` |

Links: instantiation `10 -> 1` (argument list row of `INST`); call graph `4 -> 10` (the call site resolves to the instance, whose `def` is the generic `1`); type graph `9 -> 8 -> 7` (borrowed view, owner `$list`, element `int32`) with layout words stating borrowed, owned and lazy, and elastic ceiling; def-use `uses(6) = [(4, 2)]`; the type parameter `2` is what the `type` slots of `3` and of the signature refer to, and flag `GENERIC` marks `1`. The `$list` owner node and its borrowed view are two inodes, so the signature of `first` points at the view and the local `v` points at the owner.

## 13.3 Closure and async function (kset `entity`)

```vetra
$fn: make_adder(int32 k) -> $fn(int32) -> int32 {
    $ret $lambda(int32 a) -> int32 { $ret a + k; };
}
$async $fn: fetch(int32 id) -> int32 {
    $var: int32 r <- $await get(id);
    $ret r + 1;
}
$fn: get(int32 id) -> int32;
```

| n | kind | par | size | D | cc / qualifiers | note |
| :-: | :--- | :-: | :-: | :-: | :--- | :--- |
| 0 | `module` | | 14 | | `0x8600` | |
| 1 | `function` | 0 | 6 | | `0x9000` | `make_adder` |
| 2 | `param` | 1 | 1 | | `0x860B` | `k` |
| 3 | `scope` | 1 | 4 | | `0x8602` | body block |
| 4 | `closure` | 3 | 3 | 1 | `0x9200` | `D` = the creating function, `S` = 3 |
| 5 | `param` | 4 | 1 | | `0x860B` | `a` |
| 6 | `capture` | 4 | 1 | 2 | none | captures `k`, by value |
| 7 | `function` | 0 | 6 | | `0x9000`, qualifier `0x2501` | `fetch`, async |
| 8 | `param` | 7 | 1 | | `0x860B` | `id` |
| 9 | `stmac` | 7 | 4 | 7 | `0x2501` | async frame, `D` = the poll function |
| 10 | `state` | 9 | 1 | 7 | `0xE105` | entry |
| 11 | `state` | 9 | 1 | 7 | `0xE105` | after the await |
| 12 | `field` | 9 | 1 | | `0xA301` | saved local `r` |
| 13 | `function` | 0 | 1 | | `0x9000` | `get` (no body) |

Links: capture graph `4 -> [2]` (also the `capture` `def` slot of `6`); inside the closure body the use of `k` has `def = 6`; call graph `7 -> 13` label site `(7, 0)` with the await bit; state graph `10 -> 11` label site `(7, 0)` (tree form, one edge); a transition inode is not needed for an async frame, edges alone describe it; the frame fields (`12`) are the locals that live across the await; `fetch` is an ordinary function seen from outside.

## 13.4 State machine (kset `entity`)

```vetra
$stmac: door {
    $states: closed, open;  $init: closed;
    $transition: closed on push -> open;
    $transition: open on pull -> closed;
}
```

| n | kind | par | size | D | cc / qualifiers | note |
| :-: | :--- | :-: | :-: | :-: | :--- | :--- |
| 0 | `module` | | 8 | | `0x8600` | |
| 1 | `stmac` | 0 | 7 | | `0xE000` | finite state machine |
| 2 | `state` | 1 | 2 | | `0xE105`, qualifier `0x9300` | `closed`, initial |
| 3 | `transition` | 2 | 1 | 4 | `0xE102` | to `open` |
| 4 | `state` | 1 | 2 | | `0xE105` | `open` |
| 5 | `transition` | 4 | 1 | 2 | `0xE102` | to `closed` |
| 6 | `event` | 1 | 1 | | `0xE107` | `push` |
| 7 | `event` | 1 | 1 | | `0xE107` | `pull` |

State graph (tree form): `2 -> 4` label `6`, `4 -> 2` label `7`; it equals the `GRPH` rows of the machine (node edges sorted by event, events unique per node, rule `V7.10`).

## 13.5 Macro expansion (kset `entity`)

```vetra eol
$build: make_getter(name, ty) { /* generates one accessor function */ }
$struct: s { int32 a; }
make_getter(a, int32)
```

| n | kind | par | size | D | cc / flags |
| :-: | :--- | :-: | :-: | :-: | :--- |
| 0 | `module` | | 8 | | `0x8600` |
| 1 | `macro` | 0 | 1 | | `0xA500` |
| 2 | `struct` | 0 | 2 | | `0xA100` |
| 3 | `field` | 2 | 1 | | `0xA301` |
| 4 | `macro_call` | 0 | 4 | 1 | `0x8900` |
| 5 | `expansion` | 4 | 3 | | none, `GENERATED` |
| 6 | `scope` | 5 | 2 | | `0x890A` hygiene scope, `GENERATED` |
| 7 | `function` | 6 | 1 | | `0x9000`, `GENERATED` |

Macro links: `4 -> 1` and `MACX` record `0`; the generated function `7` has the call range as `range` (and DCVBF `RMAP` expanded-from link `0x8903`); the expansion is a real subtree, so deleting the call removes the generated items by range deletion.

## 13.6 Pattern, range and match (kset `full`)

```vetra
$match n { 0..=9 => $ret 1; _ => $ret 0; }
```

Ids relative to the `match`: `0` `branch` `0xC008` (size 13), `1` `name_ref` `n` `0x8302`, `2` `arm` `0xC009` (size 7), `3` `pattern` (size 4), `4` `range` `0x850A` (size 3), `5` and `6` `literal` `0x8200`, `7` `stmt` `0x3000` (size 2), `8` `literal`, `9` `arm` (size 4), `10` `pattern` (leaf, `D` zero: wildcard), `11` `stmt` `0x3000`, `12` `literal`. Children of `0` are `1`, `2`, `9`; of `2` are `3`, `7`.

# 14. Consistency Table

Every code of the construct registry (Parts I and II, 870 codes), Part III (164 syntax elements), the dunders (70), the container bytes (61) and the dtype tags (13) has an inode kind or a documented reason. Classes: kind (an inode kind of Section 9), `qual` (member of the qualifier list of the owning inode), `token` (a token record of the owner, no inode), `edge` (a link label), `flag` (an inode flag), `rres` (a DCVBF resolution record).

| Range (count) | Disposition |
| :--- | :--- |
| `0x10` (2) | `variable`, `global` |
| `0x11` to `0x13` (3) | `constant`, `global`, `global` |
| `0x14` to `0x17` (4) | `qual` (secret, volatile, atomic, uninit) |
| `0x18` (4) | `qual` (own, ref, mut ref); `expr_op` (move) |
| `0x19` (4) | `qual` (unsafe); `attribute` (borrow checker, borrow audit); `expr_op` (transmute) |
| `0x1A` (2) | `type_param` |
| `0x1B` (2) | `expr_access` |
| `0x1C` (3) | `qual` |
| `0x20` (2) | `alias` |
| `0x21` to `0x23` (12) | `expr_call` (reflection and size queries, folded to constants by comptime) |
| `0x24` to `0x26` (13) | `qual` (modifiers, async, comptime, visibility; `0x2501` also the code of an async frame `stmac`) |
| `0x30` (9) | `stmt` (8), `label` (1) |
| `0x31` (13) | `stmt` |
| `0x32` (16) | `stmt` (15), `expr_op` (1, the propagate operator) |
| `0x40` (13) | `qual` (placement tiers) |
| `0x41` (4) | `engine_decl` |
| `0x42` to `0x44` (46) | `expr_call` (or `stmt` in statement position) |
| `0x45` (4) | `expr_call` (2 fences), `token` (2 ordering and scope enumerations) |
| `0x46` (36) | `expr_call` or `stmt` (34), `qual` (2) |
| `0x50` to `0x56` (133) | `attribute` |
| `0x60` to `0x61` (25) | `expr_call` |
| `0x62` (3) | `global` |
| `0x70` to `0x75` (77) | `expr_op` |
| `0x76` (17) | `edge` (flow graph label) |
| `0x90` to `0x91`, `0x94`, `0x96` (22) | `function` |
| `0x92` (1) | `closure` |
| `0x93` (3) | `function` (2), `scope` (1) |
| `0x95` (2) | `attribute` (1), `function` (1) |
| `0xA0` (4) | `class` (3), `global` or `variable` (1) |
| `0xA1` (4) | `struct`, `enum`, `struct`, `variant` |
| `0xA2` to `0xA3` (4) | `trait`, `impl`, `field` (2) |
| `0xA4` (6) | `impl` (1), `attribute` (3), `expr_access` (2) |
| `0xA5` (2) | `macro`, `stmt` |
| `0xA6` (6) | `enum` (2), `variant` (4) |
| `0xB0` (4) | `module` |
| `0xB1` (5) | `import` (3), `export` (2) |
| `0xB2` (1) | `import` |
| `0xB3` (10) | `token` (import property keys, owned by the `import`) |
| `0xB4` (17) | `export` (1), `container` (11), `stmac` (1), `pipeline` (4) |
| `0xB5` to `0xB6` (59) | `manifest_item` |
| `0xC0` (14) | `branch` (6), `arm` (6), `stmt` (1), `loop` (1) |
| `0xC1` (10) | `loop` (6), `range` (1), `token` (2), `label` (1) |
| `0xC2` (6) | `handler` (4), `expr_call` (2) |
| `0xC3` (9) | `suite` |
| `0xC4` (46) | `ct_guard` |
| `0xD0` (9) | `pipeline` (6), `pipe_unit` (1), `container` (1), `function` (1) |
| `0xD1` (17) | `qual` (topologies) |
| `0xD2` (18) | `routine` (14), `struct` (4) |
| `0xD3` (26) | `engine_decl` |
| `0xE0` (11) | `stmac` |
| `0xE1` (11) | `state`, `field`, `transition` (2), `bound`, `attribute`, `event`, `token` (4) |
| `0xE2` to `0xE6` (70) | `stmac` (named machines) |
| `0xF0` (26) | `flow_node` |

Counts: **870** codes in total; **779** have an inode kind of their own; **56** are `qual` (`0x14` to `0x17` 4, `0x18` 3, `0x19` 1, `0x1C` 3, `0x24` to `0x26` 13, `0x40` 13, `0x46` 2, `0xD1` 17); **18** are `token` (`0x45` 2, `0xB3` 10, `0xC1` 2, `0xE1` 4); **17** are `edge` (`0x76`). None is without a disposition.

| Part III category (count) | Mapped to a kind | Not an entity, reason |
| :--- | :--- | :--- |
| `0x0` comments (6) | none | `token`: trivia rows of `RTRV` hung on the owner |
| `0x1` whitespace and layout (13) | none | `token`: layout deltas of `RSRC` |
| `0x2` literal spellings (13) | `literal` (13) | |
| `0x3` names (15) | `name_ref` (11: `0x8300` to `0x8306`, `0x8309`, `0x830A`, `0x830D`, `0x830E`) | 4 are `RNAM` rows only (`0x8307`, `0x8308`, `0x830B`, `0x830C`); declaration names are `RNAM` rows of the declaring inode |
| `0x4` delimiters (15) | none | `token` records |
| `0x5` expression nodes (15) | `expr_call` (2), `expr_access` (3), `expr_op` (5), `range` (1), `expr_agg` (4) | |
| `0x6` statements and declarations (15) | 10: `module` (`0x8600`, `0x8601`), `scope` (`0x8602`), `stmt` (`0x8603` to `0x8605`), `label`, `import`, `export`, `param` | 5: item wrapper (folded into qualifiers and `attribute` children), parameter list, argument list, argument, member list (the children of their owner in order) |
| `0x7` type spellings (14) | `type_ctor` (7), `instance` (1), `container` (2), `dtype` (1), `bound` (1) | 2: named type and inferred type (resolved into the `type` slot) |
| `0x8` attribute syntax (12) | `attribute` (4), `ct_guard` (1), `manifest_item` (2) | 5 `token` (argument list, positional and named arguments, export category list, import selector) |
| `0x9` macro and provenance (11) | `macro_call` (1), `instance` (1), `scope` (2) | 7: expanded-from link (`edge`), four `rres` reasons (`0x8904`, `0x8905`, `0x8906`, `0x8908`), generic definition (`flag` `GENERIC`), generated marker (`flag` `GENERATED`) |
| `0xA` structure and metadata (13) | `attribute` (2) | 11: import and export groups, regions (`token`), span and origin (`range` column and `RMAP`), file facts (`RSRC`) |
| `0xB` node attribute tags (16) | none | `token` attributes of a record (never entities) |
| `0xC` attachment positions (6) | none | positions of `RTRV` rows |

Counts: **164** syntax elements; **74** map to an inode kind (`13 + 11 + 15 + 10 + 12 + 7 + 4 + 2`), **90** are documented non-entities (`6 + 13 + 4 + 15 + 5 + 2 + 5 + 7 + 11 + 16 + 6`).

| Other registry | Count | Kind |
| :--- | :-: | :--- |
| dunders `0x0001` to `0x0A0E` | 70 | `dunder` |
| container bytes (twelve base, eight ownership, four array, eight map, seven sequence, four tree, nine algebraic, nine parametric) | 61 | `container` (layout word carries the byte) |
| dtype tags (base nibble `0x0` to `0xA` plus `$frac` and `$decimal`) | 13 | `dtype` (layout word carries the tag) |
| kinds without a construct code | 4 | `capture`, `expansion`, `pattern`, and generic type or const `type_param`s: derived entities, `ccode` zero |

Intrinsic positions: the call-position or statement-position choice for categories `0x42` to `0x46` and `0x60` to `0x61` follows the parent: a child of `scope` is a `stmt` wrapping an `expr_call`, a child of an `EXPR` is an `expr_call`.

# 15. UVCF Homogeneous Segments & adv-math-calc Analytical DAG Pipeline

1. **UVCF Homogeneous Segments for `INOD(16)` and `ELNK(41)`**: Both the preorder inode array (`INOD`) and the CSR adjacency arrays (`ELNK`: `offsets`, `targets`, `labels`, `range`, `ccode`) serialize as UVCF homogeneous segments with 8-byte header factoring (`[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K + K * N` bits), eliminating per-element headers and supporting `run_meta` bit 5 `compressed=1` (`[codec:16][raw_length:64][frame]`, VVM codec catalog: Zstd, VLZ `dict_id=0/1/2`, LZ4, neural codecs, `1024×` cap), bit 6 `encrypted=1`, and bit 7 `sealed=1`.
2. **64-Bit Word Classifier Integration**:
   - `0x84` Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`) bind each container inode to its `SEMH(43)` entry.
   - `0x81` DCVBF Comments, Docstrings, Trivia & Source-Recovery Annotations (`RTRV`/`RLIT`/`RSRC`/`RTX2`) remain `O(1)` strippable via non-core sections without altering `INOD` or `core_hash`.
3. **`adv-math-calc` Analytical Signature & AST-Free DAG Construction**:
   - Functions (`$fn`/`$mtd`/`$lambda`), classes/structs (`$cls`/`$struct`), `$piecewise` (domain-partition predicates + per-piece sub-expressions), `$pl`/`$ppl` (differentiable pipelines + parametric vs static tags `E6001..E6005`), `$stmac`, and `$tensor`/`$poly`/`$vec`/`$mat` emit `0x84` container words keyed to `SEMH(43)` (`VBFsem1` `canonical_dataflow` `h7`/`h3`/`h1` + analytical signature: `D_32` domain/codomain, arity, purity, differentiability, piecewise breakpoints, algebraic properties).
   - `GRPH(8)` + `INOD(16)` + `ELNK(41)` + `GRAD(42)` store flat pointer-free preorder DAGs and CSR adjacency as UVCF homogeneous segments so all 4 `adv-math-calc` domains (gradients/integrals/limits/residues/ODE/PDE, transforms, discrete/logic/proofs/sets/graphs, math/series/polys/linalg) build computation and rule DAGs directly from VBF/DCVBF without an AST.

# 16. Cross-Links

[`24-replacing-the-syntax-tree.md`](24-replacing-the-syntax-tree.md) · [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`../dcvbf/21-recovery-inode-links.md`](../dcvbf/21-recovery-inode-links.md)
