# VBF CANONICAL FORM AND DETERMINISM

- **NOTE**: A hash is only an identity if one logical module has exactly one byte encoding. This file defines the **canonical form** of a VBF module (the ordering of every table, the traversal that assigns ids, the encoding minimality rules, the things that must not appear), the **canonical check** that a verifier can run, and the determinism chain from compiler to lowered binary. Status: **DESIGN**.
- **NOTE (basis)**: the compilation engine's determinism contract (no wall-clock, no absolute path, no pointer value, no thread id, no hash-map iteration order, parallel results committed in sorted order; Section 1.5 of [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)) is the producer-side assumption; this file adds the format-side rules. The `.vmar` precedent is [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 10 (`canon`, sorted sections, zero padding).

## Table of Contents

1. [What "Canonical" Covers](#1-what-canonical-covers)
2. [Encoding Rules](#2-encoding-rules)
3. [Id Assignment: The Canonical Traversal](#3-id-assignment-the-canonical-traversal)
4. [Table Ordering Summary](#4-table-ordering-summary)
5. [What the Format Does Not Normalize](#5-what-the-format-does-not-normalize)
6. [Forbidden Content](#6-forbidden-content)
7. [Canonical Check](#7-canonical-check)
8. [Determinism Chain](#8-determinism-chain)
9. [Cross-Links](#9-cross-links)

---

# 1. What "Canonical" Covers

| Level | Statement |
| :--- | :--- |
| byte level | the same logical module always encodes to the same bytes (Sections 2 to 4) |
| logical level | two modules that differ only in the **producer's choices** (instruction order inside a block, which optimization ran) are different modules with different hashes; the format does not normalize optimizer output (Section 5) |
| identity | `core_hash` is the identity of the logical module; `full_hash` of the module with its debug data |

# 2. Encoding Rules

| # | Rule |
| :-: | :--- |
| E1 | all `ULEB` and `SLEB` values are minimal ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4.1) |
| E2 | all reserved fields are zero |
| E3 | sections appear in ascending kind order, at most once each, with no padding between payloads |
| E4 | an empty optional section is omitted (a payload that would consist only of a zero count) |
| E5 | counts equal the number of entries; sizes equal the encoded length; no trailing bytes |
| E6 | name pools are sorted, unique, minimally padded ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3) |
| E7 | tables that the format says are sorted are sorted by the stated key (imports, exports, variant sets, switch cases, `SRCH`, `DBGN`, `DBGL`) |
| E8 | tables that the format says are in first-use order follow the traversal of Section 3 (types, constants, data blobs, predicates, functions, globals) |
| E9 | no duplicate entries in any pool or table (types are structurally unique; constants and blobs distinct) |
| E10 | memory order `consume` is written as `acquire` |
| E11 | float constants and NaN payloads are written bit for bit as given; no NaN is replaced by a canonical NaN |
| E12 | a compressed section's stored bytes are not part of identity (leaf hashes use the raw payload); the stored bytes are canonical only when a pinned encoder is used (Section 8) |
| E13 | block order is the canonical reverse postorder of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 7; value numbers follow layout order |
| E14 | an unreachable block, an unreferenced function, global, type, constant, data blob or name is not present |
| E15 | `bflags` hint bits are written from the same rule everywhere: `COLD` when the producer marked the block cold; `LOOP_HEAD` when the block is the target of a back edge of the DFS of Section 7 of file 5 |

# 3. Id Assignment: The Canonical Traversal

Ids are positions, so the order of first discovery defines them. A writer first decides the **set** of live entities (everything reachable from the roots), then numbers them as follows; the numbering depends only on the logical module, never on the order in which the compiler created things.

| Entity | Rule |
| :--- | :--- |
| roots | the entry function (if any), then the exported functions and globals in export order (export order is sorted by path, so it does not depend on ids) |
| functions | breadth-first from the roots: the queue holds functions; processing a function scans its body in layout order, instruction by instruction, operands left to right, and appends each **newly** referenced function (`call`, `tailcall`, `invoke`, `faddr`, `async.spawn`, `routine.spawn`, and for a variant set every alternative in listed order) to the queue; ids are assigned in queue order; variant sets are numbered where first referenced |
| globals | in order of first reference during the same scan; exported globals first in export order |
| imports | sorted by `(module path, name path)` (not first use) |
| types | post-order depth-first over type references, starting from, in this order: imports, globals, functions (`FUNC` order), then type operands in bodies in function order and layout order, then constants; the `pointee` edge of a `ptr` that would close a cycle (its target is on the current DFS stack) is not followed and refers forward by the id the target receives when it completes |
| constants | post-order (elements before aggregates) in order of first use: global initializers (global order), then `cref` operands in bodies (function order, layout order) |
| data blobs | in order of first reference from the constant pool, then from nothing else (blobs are reached only through `dataaddr` constants) |
| predicates (`TREQ`) | first use: requirement list order after variant sets in `(kind, set)` order; within a variant set, alternatives in listed order |
| names | sorted by symbol code ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 3.4); index = rank |
| blocks | canonical reverse postorder per function |
| values | layout order per function |

Because function numbering depends on traversal of bodies, and bodies refer to functions by id, the writer builds the graph first, numbers it, then encodes (two passes). The reader never needs the traversal: ids are explicit. The **canonical check** recomputes the traversal to confirm the numbering.

Derived types (types computed by an operation, such as the result of `mul.wide.s`) are **not** entered in the table unless some table or instruction names them explicitly.

# 4. Table Ordering Summary

| Table | Order | Key |
| :--- | :--- | :--- |
| `NAMS` | sorted | symbol codes |
| `TYPS` | first use (post-order) | traversal |
| `CNST` | first use (post-order) | traversal |
| `DATA` | first reference | traversal |
| `IMPT` | sorted | `(module path, name path)` |
| `EXPT` | sorted | path |
| `GLOB` | first reference | traversal |
| `FUNC` | first reference (breadth-first) | traversal |
| `BODY` | `FUNC` order | |
| `TREQ` predicates | first use | traversal |
| `TREQ` sets | sorted | `(kind, set)` |
| `SRCH` | sorted | logical name bytes |
| `DBGN`, `DBGL` | sorted | `(kind, owner, index)`, function index then position |

Path order: compare the segment index lists lexicographically; a shorter list that is a prefix of a longer one comes first; a `root` path sorts before a non-root path.

# 5. What the Format Does Not Normalize

| Not normalized | Consequence |
| :--- | :--- |
| order of independent instructions inside a block | the producer's scheduling is part of the module; a writer is deterministic if its optimizer is |
| choice among equivalent instruction forms (`select` versus `brif`, `sub 0, x` versus `neg.wrap`) | same |
| constant placement (which block holds a shared constant) | same |
| which functions were inlined | same |
| optimization level | recorded in `META.opt` (informational, in the core hash) |

A **normalizing** pass (canonical scheduling) is deliberately not defined: it would add cost for no security benefit, because identity is bound to the exact bytes by the seal. Producers that need cross-compiler equality (the bootstrap `Stage 2 == Stage 3` check) rely on the compiler's own determinism ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 11).

# 6. Forbidden Content

| Item | Why |
| :--- | :--- |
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
| **canonical** | additionally, is the encoding exactly the canonical one (rules E1 to E15, Section 3 numbering, ordering) | `vbf verify --canonical`, release pipelines, the seal producer, regression tests |

A VRE does **not** need the canonical check for safety: a non-canonical but well-formed module lowers correctly; it simply has a different hash than its canonical re-encoding. The seal binds the hash of the bytes it receives. Producers must emit canonical modules; the conformance plan tests that `canon(canon(x)) == canon(x)` and that independent writers agree ([`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md)).

# 8. Determinism Chain

| Link | Guarantee | Defined in |
| :--- | :--- | :--- |
| source to VIR | compiler determinism contract | compilation engine Section 1.5 |
| VIR to VBF | canonical writer: this file | here |
| VBF to hash | leaf, core and full hashes over raw payloads | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| VBF to lowered object | same module + same target triple and CPU baseline + same lowering build id and pass vector gives identical bytes | [`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 8 |
| compression | module identity is independent of compression; a **stored** form is byte-reproducible only with a pinned encoder: the zstd frame without dictionary, content size present, checksum off, fixed level and fixed encoder version recorded by the producer outside the module | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 5 |

The lowered binary is **not** expected to equal the vendor's machine slice; it is reproducible across machines with the same lowering build, target and baseline, which is what lets the manifest check of [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) Section 6 be meaningful.

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
