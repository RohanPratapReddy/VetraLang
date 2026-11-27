# VBF CANONICAL FORM AND DETERMINISM

- **NOTE**: A hash is only an identity if one logical module has exactly one byte encoding. This file defines the **canonical form** of a VBF 2.0 module (the sorted and dense arrays, the traversal that assigns uids and ids, the encoding minimality rules, the canonical compact forms, the things that must not appear), the **canonical check** that a verifier can run, and the determinism chain from compiler to lowered binary. Status: **DESIGN**.
- **NOTE (basis)**: the compilation engine's determinism contract (no wall-clock, no absolute path, no pointer value, no thread id, no hash-map iteration order, parallel results committed in sorted order; Section 1.5 of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)) is the producer-side assumption; this file adds the format-side rules. The `.vmar` precedent is [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 10 (`canon`, sorted sections, zero padding).
- **NOTE (ids)**: ids are **assigned** by the canonical traversal of Section 3 from the code and its imports; no other word is used for it. The module holds **no names**, so no table is ordered by a name.
- **NOTE (labels)**: ESTIMATE, MEASURED and COMPUTED have the meaning stated in [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md). Normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 2.3, 2.8.1, 3.3, 3.4.3 and 4.

## Table of Contents

1. [What "Canonical" Covers](#1-what-canonical-covers)
2. [Encoding Rules](#2-encoding-rules)
3. [Id Assignment: The Canonical Traversals](#3-id-assignment-the-canonical-traversals)
4. [Table Ordering Summary](#4-table-ordering-summary)
5. [What the Format Does Not Normalize](#5-what-the-format-does-not-normalize)
6. [Forbidden Content](#6-forbidden-content)
7. [Canonical Check](#7-canonical-check)
8. [Determinism Chain](#8-determinism-chain)
9. [Unified 64-Bit Framing, UVCF Storage, and `adv-math-calc` Canonical Rules (Additive)](#9-unified-64-bit-framing-uvcf-storage-and-adv-math-calc-canonical-rules-additive)
10. [Cross-Links](#10-cross-links)

---

# 1. What "Canonical" Covers

| Level | Statement |
| :--- | :--- |
| byte level | the same logical module always encodes to the same bytes (Sections 2 to 4) |
| logical level | two modules that differ only in the **producer's choices** (instruction order inside a block, order of the root block, which optimization ran) are different modules with different hashes; the format does not normalize optimizer output (Section 5) |
| identity | `core_hash` is the identity of the logical module **and its import closure**; `full_hash` of the module with its debug data |

# 2. Encoding Rules

| # | Rule |
| :-: | :--- |
| E1 | all `ULEB` and `SLEB` values are minimal ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4.1) |
| E2 | all reserved fields are zero |
| E3 | sections appear in ascending kind order, at most once each, with no padding between payloads; the table arithmetic holds (`96 + table_length + sum(stored) == file_size`) |
| E4 | an empty optional section is omitted (a payload that would consist only of a zero count) |
| E5 | counts equal the number of entries; sizes equal the encoded length; no trailing bytes |
| E6 | **sorted arrays**: every sparse key column (`IMPI` identities and ordinals, `EXPT` runs, graph edges, `TREQ` sets, `PROF`, `DBGL`, the DCVBF tables) is strictly ascending by the key of Section 4; a delta-coded key is written as `key - previous - 1` (the first absolute) so that a duplicate cannot be written; **no name bytes ever appear as a key** |
| E7 | tables that the format says are sorted are sorted by the stated key (`IMPI`, `EXPT` runs, variant sets, switch cases, graph edges, `SRCH`, `DBGL`) |
| E8 | tables that the format says are in first-use order follow the traversals of Section 3 (types, constants, data blobs, predicates) and the uid numbering (entities) |
| E9 | no duplicate entries in any pool or table (types are structurally unique except `NOMINAL` structs; constants and blobs distinct) |
| E10 | memory order `consume` is written as `acquire` |
| E11 | float constants and NaN payloads are written bit for bit as given; no NaN is replaced by a canonical NaN |
| E12 | a compressed section's stored bytes are not part of identity (leaf hashes use the raw payload); the stored bytes are **reproducible** because the VLZ reference encoder fixes them byte for byte (Section 8); a section is stored compressed only when that is smaller than raw, and a stored VLZ stream ends in a `0x00` byte only when the decoder reads exactly 5 virtual bytes on it (check `V1.13`) |
| E13 | block order is the canonical reverse postorder of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 7; value numbers follow layout order |
| E14 | an unreachable block, an unreferenced entity, type, constant or data blob, and a **dead pure instruction** (one whose result is unused; division, `load`, `bounds`, `trap.if` and calls are not pure) are not present |
| E15 | retired: the first-draft block flag bits (`COLD`, `LOOP_HEAD`) do not exist; `PAD` is derived from `invoke`, `COLD` is a hint in `PROF`, `LOOP_HEAD` is dropped |
| E16 | **uids are assigned**, not chosen: the numbering equals the canonical traversal of Section 3.1; an entity row stores no uid (its row index is its uid); the root block holds exactly the entry, the exports and the `KEEP` entities (membership is checked, not the order inside the block) |
| E17 | `EXPT` runs are maximal: every run after the first has `gap >= 1` |
| E18 | the dead-import rule: an `IMPI` entry exists only if one of its entities is referenced or it is `DEP_ONLY`; every used ordinal is referenced; used ordinals are ordered by ordinal, never by first use; an imported entity is never re-exported |
| E19 | block parameters are **derived** from the first incoming edge: the canonical form is minimal pruned SSA (a parameter exists only when two different values reach it and it is used) and the parameters of a block are ordered by the first-edge key vector (Section 3.3) |
| E20 | edge arguments: the `A` bit and the argument count are written on the first edge to a block only, and only when the count is not zero; later edges to the same block have `A = 0` |
| E21 | the compact and immediate forms of Section 3.4 are used wherever their condition holds, and never otherwise |
| E22 | `alloca` appears only in the entry block, before any other instruction, in declaration order; untiered pointers and stack slots are tier 0 |
| E23 | `iconst` operands are the signed value of the type width; `iconst.8` to `iconst.64` and `iconst.ptr` carry no type id, and the general `iconst t s` is used only for other widths |
| E24 | `EXT` is set if and only if the `ext` word is not 0; `KEEP` appears only on a local row that is neither exported nor the entry |
| E25 | a struct is never marked `NOMINAL` unless the producer asked for nominal identity; a `NOMINAL` struct is never merged |

# 3. Id Assignment: The Canonical Traversals

Ids are positions, so the order of first discovery defines them. A writer first decides the **set** of live entities (everything reachable from the roots and the imports), then numbers them as follows; the numbering depends only on the logical module and its import set, never on the order in which the compiler created things.

## 3.1 Entities: the uid numbering

| Step | Rule |
| :-: | :--- |
| 1 | **imports first**: the modules of `IMPI` in their sorted order; inside a module the used entities in ascending ordinal (the imported module's own export order); these rows are the uids `0 .. I-1` |
| 2 | **roots**: the entry function (if `META.entry` is not 0), every exported entity and every entity with the `KEEP` flag take the next `\|R\|` uids, in the producer's root order (the source declaration order of the exports and the entry). The order inside the root block is part of the module like the instruction order is; the canonical check validates **membership** only (**PENDING CONVENTION (R14-VBF2-01)**) |
| 3 | **discovery**: scan the function entities in ascending uid order; each body in layout order, instruction by instruction, operands left to right; every local entity reference not yet numbered (`call`, `tailcall`, `invoke`, `faddr`, `gaddr`, `async.spawn`, `routine.spawn`, and for a variant set each alternative in listed order at the moment the set is numbered) takes the next uid. Globals are discovered the same way (they have no body to scan) |
| 4 | an entity that is neither imported, nor a root, nor discovered is **dead** and is not present |

Because the numbering depends on the traversal of bodies, and bodies refer to entities by uid, the writer builds the graph first, numbers it, then encodes (two passes). The **canonical check** recomputes the traversal to confirm the numbering (checks `V4.07`, `V7.09`). The 64-bit extension of the uid (`UID64`) only changes the width of the stored number, never the order ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.1).

Example (MEASURED by the prototype toolchain; the export set follows **PENDING CONVENTION (R14-VBF2-18)**, [`18-worked-example.md`](18-worked-example.md) Section 8.2): `convert.vtra` has 19 exports in source order at uids `0 .. 18`, then the discovered helpers `clib_strto_scan` 19, `clib_tdiv` 20 and `clib_digit_value` 21; no import row exists. `demo_sum` has one entity, `sum_to`, uid 0 (COMPUTED).

## 3.2 Types, constants, data blobs, predicates

| Table | Rule |
| :--- | :--- |
| types | post-order depth-first over type references (pseudocode below); the `pointee` edge of a `ptr` that would close a cycle (its target is on the current stack) is not followed and refers forward by the id the target receives when it completes |
| constants | post-order (elements before aggregates) in order of first use: global initializers (global row order), then `cref` operands in bodies (function order, layout order) |
| data blobs | in order of first reference from the constant pool, then from nothing else (blobs are reached only through `dataaddr` constants) |
| predicates (`TREQ`) | first use: requirement list order after variant sets in `(kind, set uid)` order; within a variant set, alternatives in listed order |

```text
visit(type t):                       # post-order depth first; ids in order of completion
  if t is on the current stack: refer to its future id (only the pointee of a ptr may close a cycle)
  mark t on the stack
  children in order:  ptr: pointee | vec, svec, array, handle: elem | struct, union: fields in order
                      fn, fnvar: parameters in order, then ret
  assign the next id to t; unmark
roots, in this order:
  1. the type of every entity row in uid order (ENTY)
  2. FLOW: for each function in uid order, each block in layout order, each instruction in
     order, each type operand `t` left to right (block parameter types are not stored)
  3. CNST entries in pool order (their types)
```

Derived types (types computed by an operation, such as the result of `mul.wide.s`) are **not** entered in the table unless some table or instruction names them explicitly.

## 3.3 Blocks, values, block parameters

| Item | Rule |
| :--- | :--- |
| blocks | canonical reverse postorder per function; every block except block 0 has at least one predecessor earlier in layout order (its depth-first parent) |
| values | layout order per function: parameters, then per block its parameters, then each instruction with a result; the fused compare-and-branch, `bounds` and `trap.if` define no value |
| block parameters | the number of parameters of block `k > 0` is `nargs` of the first edge to it and the type of parameter `i` is the type of the `i`-th argument of that first edge; they are **minimal pruned SSA**: a parameter whose incoming values are all equal (or equal to itself), and a dead parameter, are rejected (`V10.09`) |
| parameter order | fixed by the first edge: the arguments are listed so that the key vector `(value number on the first edge, value number on the second edge, ...)` is strictly ascending, where an incoming value that is a parameter of the same block counts as infinity; two parameters with equal key vectors would be congruent and must be merged by the writer; congruence that needs partition refinement beyond equal vectors is not detected (**PENDING CONVENTION (R14-VBF2-03)**) |

## 3.4 Canonical compact and immediate forms

| Rule | Statement | Check |
| :--- | :--- | :--- |
| immediate form | a binary operation whose second operand is an `iconst` used only there is written in the `.i` form; for the commutative operations (`add`, `mul`, `and`, `or`, `xor`) a constant first operand is swapped; for a comparison the predicate is swapped (`ult`/`ugt`, `ule`/`uge`, `slt`/`sgt`, `sle`/`sge`; `eq` and `ne` stay) | `V2-03` |
| `neg` | `sub.wrap` with a constant 0 first operand is written as `neg.wrap v` | `V2-03` |
| fused branch | an `icmp.<pred>` whose only use is the `brif` that ends the same block, and that is the last instruction before it, is fused into `brcmp` (immediate form when an operand is a single-use constant) | `V2-04` |
| `store.i`, `ret.i` | a single-use constant that is the stored value (pointee integer of width at most 64) or the returned value is written in the immediate form | `V2-03` |
| `iconst.w` | a standalone constant of width 8, 16, 32 or 64 uses the compact form; `iconst t s` only for other widths | `V2-02` |
| compact memory | a `load` with `t` equal to the pointee and flags `0x0F` is `load.n`; a `store` with flags `0x0F` is `store.n`; `gep.field` with `t` equal to the pointee is `gep.field.p`; `gep.elem` with `t` equal to the pointee and a zero or sign extension is `gep.elem.ps` or `gep.elem.pu` | `V2-02` |
| checks | a bounds check is `bounds` (no block split); `trap.if` for any other conditional trap | `V2-02` |
| dead code | a pure instruction whose result is unused is not present | `V2-01` |

The operations are defined in [`6-operation-set.md`](6-operation-set.md).

# 4. Table Ordering Summary

| Table | Stored as | Key | Order |
| :--- | :--- | :--- | :--- |
| `IMPI` | sorted array | `(NATIVE, identity bytes)` | ascending, memcmp |
| `IMPI.used` | sorted array | ordinal | ascending, delta coded |
| `ENTY` | dense array | uid (the row index, implicit) | uid order (Section 3.1) |
| `EXPT` | sorted array of runs | first uid of a run | ascending, maximal runs |
| `TYPS`, `CNST`, `DATA` | dense arrays in first-use post-order | id (index) | traversal order (Section 3.2), not sorted |
| `GRPH` | dense by graph index; edges sorted | `event` | ascending inside a node |
| `TREQ` variant sets | sorted array | `(kind, set uid)` | ascending; alternatives keep listed order (semantic) |
| `FLOW` | one body per local `FUNC` row | function uid | uid order |
| `PROF`, `DBGL` | sorted | function uid, then `(block, insn)` | ascending |
| `SRCH` | sorted | logical file name bytes | ascending |
| DCVBF `RNAM`, `RTRV`, `RMAP`, `RRES`, `RLIT` | sorted or dense | uid, `(node, position)`, function uid then `(block, insn)`, `node`, `lit_id` | ascending (see [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)) |

No hash table is ever stored: the loader builds its own indexes after parsing (a hash map from the first 8 identity bytes to the module slot, a prefix-sum over export runs, and so on). A sorted key column is rejected if it is not strictly ascending (a duplicate key is a canonical failure `V2-06`); an array whose canonical order is traversal order is verified by recomputing the traversal; all keys are compared as unsigned integers and `IMPI` identities as byte strings.

# 5. What the Format Does Not Normalize

| Not normalized | Consequence |
| :--- | :--- |
| order of independent instructions inside a block | the producer's scheduling is part of the module; a writer is deterministic if its optimizer is |
| choice among equivalent instruction forms where the canonical rules of Section 3.4 do not decide (`select` versus `brif`) | same |
| order of the root block (the entry, exports and `KEEP` entities among themselves) | a producer choice, **PENDING CONVENTION (R14-VBF2-01)**; the check validates membership |
| constant placement (which block holds a shared constant) | same |
| which functions were inlined | same |
| congruent block parameters beyond equal key vectors | **PENDING CONVENTION (R14-VBF2-03)** |
| optimization level | recorded in `META` (informational, in the core hash) |

A **normalizing** pass (canonical scheduling) is deliberately not defined: it would add cost for no security benefit, because identity is bound to the exact bytes by the seal. Producers that need cross-compiler equality (the bootstrap `Stage 2 == Stage 3` check) rely on the compiler's own determinism ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 11).

# 6. Forbidden Content

| Item | Why |
| :--- | :--- |
| **any name**: module name, export or import name, struct or union name, function, global, value or block name, vendor name | version 2 stores no names; names live in DCVBF only ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3); a verifier rejects kind 33 (`DBGN`) |
| 6-bit packing of anything | it is not a storage form in version 2 |
| timestamps, build time, `SOURCE_DATE_EPOCH` | determinism |
| absolute or relative host paths, user names, host names, build directory | determinism and confidentiality; `SRCH` holds remapped logical names only |
| producer or compiler version string | two compiler builds producing the same logical module must produce the same bytes; the compiler build id appears in the **seal manifest**, not in VBF |
| pointer values, hash-map iteration artifacts, thread ids, random values, uninitialized padding | determinism |
| target data (resolved layout, ABI, vector width, CPU feature probes) | G4 |
| `LIR` or machine-level constructs | profile of [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 2 |

# 7. Canonical Check

Two verification levels exist ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 2):

| Level | What it asks | Used by |
| :--- | :--- | :--- |
| **safe** | is the module well formed and type-correct so lowering is safe | the VRE before lowering, the loader |
| **canonical** | additionally, is the encoding exactly the canonical one (rules E1 to E25, the numbering of Section 3, the ordering of Section 4) | `vbf verify --canonical`, release pipelines, the seal producer, regression tests |

The canonical level adds one family of rows beyond the safe checks: a dead pure instruction (`V2-01`), a non-compact form where a compact one is required (`V2-02`), a non-immediate form where the immediate form is required (`V2-03`), a fusable compare and branch left unfused (`V2-04`), non-maximal `EXPT` runs (`V2-05`), unsorted keys (`V2-06`), and an uncompressed section that VLZ would shrink or a stored stream ending in `0x00` (`V2-07`).

A VRE does **not** need the canonical check for safety: a non-canonical but well-formed module lowers correctly; it simply has a different hash than its canonical re-encoding. The seal binds the hash of the bytes it receives. Producers must emit canonical modules; the conformance plan tests that `canon(canon(x)) == canon(x)` and that independent writers agree ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)).

# 8. Determinism Chain

| Link | Guarantee | Defined in |
| :--- | :--- | :--- |
| source to VIR | compiler determinism contract | compilation engine Section 1.5 |
| VIR to VBF | canonical writer: this file | here |
| VBF to hash | leaf, core and full hashes over raw payloads; the import closure is in the core hash through `IMPI` | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| VBF to lowered object | same module + same target triple and CPU baseline + same lowering build id and pass vector gives identical bytes | [`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 8 |
| compression | module identity is independent of compression; a **stored** form is byte-reproducible with the **VLZ reference encoder** (a greedy parse with fixed rules and fixed parameters), which removes the pinned third-party encoder dependency of the first draft; a zstd section is still reproducible only with a pinned encoder recorded by the producer outside the module | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 5 |

The lowered binary is **not** expected to equal the vendor's machine slice; it is reproducible across machines with the same lowering build, target and baseline, which is what lets the manifest check of [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6 be meaningful.

# 9. Unified 64-Bit Framing, UVCF Storage, and `adv-math-calc` Canonical Rules (Additive)

| Area | Canonical & Determinism Rule |
| :--- | :--- |
| **Unified 64-Bit Word Framing** | Words follow `[Byte 7 MSB Classifier:8 (bits[63:56]) \| Bytes 6..4 Header:24 (bits[55:32]) \| Bytes 3..0 Payload/IDs:32 (bits[31:0])]` (UVCF `Domain 26` subtype `3`, `N=64`). Reserved MSB classifiers (`0x05–0x1F`, `0x25–0x7F`) must not be emitted; `0x24` Fixed Constants (`0x0000–0x00CF`) and `0x20–0x23` system domains use minimal canonical IDs. |
| **UVCF Bulk Storage** | Large homogeneous `CNST`/`DATA`, tensors, and `INOD`/`ELNK` DAG arrays use 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) per [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md). `compressed=1` uses `[codec:16][raw_length:64][frame]` with `1024×` cap; leaf hashes are computed over the raw decompressed payload so compression/encryption (`encrypted=1`, `sealed=1`) never alters identity. |
| **`adv-math-calc` Analytical DAGs** | `$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly` emit `0x84` container words linked deterministically in ascending uid order to `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` domain/codomain, differentiability, strictly ascending piecewise breakpoints) and `GRPH(8)`/`INOD(16)`/`ELNK(41)`/`GRAD(42)` UVCF DAGs. |

# 10. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
