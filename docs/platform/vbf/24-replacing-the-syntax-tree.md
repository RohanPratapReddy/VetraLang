# VBF: REPLACING THE SYNTAX TREE

- **NOTE**: Status **DESIGN**. Since revision 2.1 the pipeline is `.vtra source -> VBF / DCVBF -> compiled machine code -> execution`. **No whole-program syntax tree exists.** The front end is a streaming pass: it parses, checks and lowers **one declaration or function at a time** into a **function record** (`FREC`, kind 14), appends it to the VBF stream, and **discards all per-function working data** (tokens window, scope chain, local types, temporary values). VBF is the only tree-free program representation between the front end and the back ends; it is the tree-like, OS- and architecture-independent form (blocks, edges, typed SSA values), never a tree of syntax nodes.
- **NOTE (memory bound)**: front-end working set = **one function plus the symbol table** (declaration index, type table, constant pool), i.e. `O(max function size + number of declarations)`, never `O(program size)`. A back end needs the same bound: one function record plus the signatures of its callees.
- **NOTE (rules)**: names of new kinds are four-letter uppercase ids like the existing ones; ids are ASSIGNED here (no clash with [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 5), so no id is PENDING. Streaming layout and the async protocol are in [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md); the recovery side is [`../dcvbf/20-recovery-instead-of-syntax-tree.md`](../dcvbf/20-recovery-instead-of-syntax-tree.md).

## Table of Contents

1. [Pipeline Without a Tree](#1-pipeline-without-a-tree)
2. [Two-Step Declaration and Definition](#2-two-step-declaration-and-definition)
3. [Replacing the Syntax Tree (caveat table)](#3-replacing-the-syntax-tree)
4. [New Sections of Revision 2.1](#4-new-sections-of-revision-21)
5. [Size Budget](#5-size-budget)
6. [Cross-Links](#6-cross-links)

---

# 1. Pipeline Without a Tree

| Step | Unit | Output | Discarded after |
| :-: | :--- | :--- | :--- |
| 1 lex and parse | one top-level item (token window only) | declaration record in `DIDX`, signature types in `TYPS` | the token window |
| 2 check and lower | one function body | one `FREC` (typed SSA blocks, anchors) | scopes, local symbol table, inference variables |
| 3 emit | the record | appended chunk, `lhash` computed | the buffer (after the consumer took it) |
| 4 back end | one `FREC` | machine code for the host or the target | the record (kept in the cache by `lhash`) |
| 5 execution | a function whose callees are bound or lazily stubbed | running code | nothing: stubs are patched when a callee completes |

Top-level statements (script style) are compiled into an anonymous function record, executed at once and dropped; they never enter the final module unless the driver asks (`--keep-toplevel`).

# 2. Two-Step Declaration and Definition

| Item | Rule |
| :--- | :--- |
| declare | a signature (type, calling convention, effect set) is appended to `DIDX` as state `declared` the moment the front end sees the item head; a call may reference a declared uid at once |
| define | the body is lowered later and its `FREC` is appended; the `DIDX` log gains a `defined` record naming the chunk; nothing earlier is rewritten |
| out of order | the front end makes **one cheap header scan** of a source unit (item heads only, bodies skipped by balanced-token counting) so every uid is declared before any body is lowered: forward references resolve without a tree |
| unresolved | a reference to an item no scan found stays an import row (`IMPI`); resolved at link |
| consumer view | a consumer sees a function as `declared` (callable through a stub), `defined` (record available), `poisoned` (an error record, Section 3 row error messages) or `instance` (monomorphized, Section 3) |

# 3. Replacing the Syntax Tree

| Caveat | AST solution | VBF / DCVBF solution |
| :--- | :--- | :--- |
| out-of-order declarations and forward references | walk the whole tree, bind names in a first sweep | header scan declares every item; `DIDX` holds uid, kind, signature type, state; calls reference uids; definition records arrive later (Section 2); no body is parsed twice |
| type inference | iterate over the function tree until constraints settle | inference variables live only in the working data of **one** function; the emitted `FREC` carries fully resolved types; a signature without annotation is inferred from its own body first and published as a declared signature before callers are lowered (callers wait on the callee's `declared` state; a cycle needs an annotation, diagnostic `cycle_in_inference`) |
| generics | keep generic tree, instantiate by tree substitution | generic function = signature with type parameters in `TYPS` plus a generic `FREC` (parameter types symbolic); `INST` (kind 15) lists each instantiation (generic uid, type arguments, result uid); each instance is a **monomorphized `FREC`** with provenance (generic uid + argument types) so tools map it back; identical instantiations share one record |
| whole-program optimization | inline and prune on the program tree or IR | module merge ([`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) Section 4) then VBF-level passes at link time: inliner and dead-code elimination over merged records, identical-function folding by `chash`; the passes read and rewrite function records, never a tree |
| IDE tooling, refactoring, rename, hover | query the AST or CST | DCVBF recovery sections: `RMAP` source map, `RSYM` symbol and type index (uid, role, definition range, uses, type), `RTRV` trivia, `RRNG` range index of `RAST`; query API in [`../dcvbf/20-recovery-instead-of-syntax-tree.md`](../dcvbf/20-recovery-instead-of-syntax-tree.md) Section 3; the editor holds a **per-file** recovery overlay, not a program tree |
| macros and metaprogramming | transform tree branches before codegen | macro expansion is token to token in the streaming lexer; each expansion appends a **macro expansion record** (`MACX`, kind 40: call-site anchor, macro uid, expansion hygiene id, instruction range) and DCVBF `RTOK` keeps the **pre-expansion token section** so tools see through the expansion; compile-time functions run from VBF through the JIT path (Section 5 of the stream document) |
| error messages | partial tree plus surrounding scope | `DIAG` (kind 36) holds one **diagnostic anchor** per VBF instruction (source range id, expansion id); an erroring function becomes a **partial-module recovery record**: its `DIDX` state is `poisoned`, a `FREC` stub with the signature and the instructions lowered so far is kept, and the front end resynchronizes at the next item head, so one error loses neither the scope nor the following items; a poisoned function never lowers (verifier rule `decl`) |
| debugging | AST annotated with locations | `DBGL` (32) lines, `DBGS` (34) scopes, `DBGI` (kind 39) **inlined-frame table and variable location ranges** (per function: inline frame tree as flat rows, value to variable range rows); strippable, non-core |
| semantic checking that needs the whole program (borrow, escape) | whole-function or whole-module walk | per-function pass over the `FREC` (blocks and edges are explicit); cross-function facts are summaries stored in the signature (effect set, ownership of arguments) in `DIDX`, so a caller needs only the callee signature |

Tree capabilities without a tree: the flat inode arrays of [`26-inode-linked-structure.md`](26-inode-linked-structure.md) provide parent, children, siblings, subtree ranges and graph edges in `O(1)`/`O(k)`; the table above names which section answers each caveat, and Section 3 of the inode document maps every AST use. In the Unified 64-Bit (8-Byte) Word Framing (`[Classifier:8 | Header:24 | Payload:32]`), `FREC` instruction streams use Consolidated System Domains (`0x20–0x24`, `Domain 26` subtype `3` `N=64` in UVCF), `PERR`/`DIAG` encode the `0x00` 56-bit `err.vrg` error band (`[0x00:8 | ns:24 | local:32]`), async dispatch uses `0x01` Fast-Ctrl, DCVBF `RTRV` trivia maps to `0x81`, and `INOD`/`ELNK` DAG arrays plus bulk `CNST`/`DATA` use **UVCF** ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) 8-byte header factoring (`[Count:32 | Value:32]` + `K*N`, optional `compressed=1` with `1024×` cap).

# 4. New Sections of Revision 2.1

| Kind | Name | Core | Content |
| :-: | :--- | :-: | :--- |
| 13 | `DIDX` | yes | declaration index: append-only log of declare, define, poison, instance records (stream form) or the final state table (canonical form); defined in the stream document Section 2 |
| 14 | `FREC` | yes | function record chunk: header (provisional uid, signature type, flags, `lhash`), flow body of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) in record-local numbering; canonical form folds all `FREC` into `FLOW` (10) |
| 15 | `INST` | yes | instantiation table: rows (generic uid, argument type list, instance uid, provenance flag) sorted by instance uid; requires feature `GENI` |
| 31 | `TRLR` | framing | stream trailer: record counts, final hashes (not hashed itself) |
| 36 | `DIAG` | no | diagnostic anchors: per function, per instruction a source range id and an expansion id (delta ULEB) |
| 37 | `PERR` | no | partial-module recovery rows: poisoned uid, error code (registry), anchor |
| 39 | `DBGI` | no | inlined frames and variable ranges |
| 40 | `MACX` | no | macro expansion records |

DCVBF kinds 60 to 63 are in [`../dcvbf/20-recovery-instead-of-syntax-tree.md`](../dcvbf/20-recovery-instead-of-syntax-tree.md) Section 4. Kind 38 stays reserved.

# 5. Size Budget

Design targets, label **ESTIMATE** (the prototype encoder must confirm), for the revised encodings; the sizes already measured in [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) stay as they are.

| Item | Budget |
| :--- | :--- |
| chunk framing | kind 1 B, flags 1 B, length 1 to 3 B, check 4 B: at most 9 B per chunk; one `FREC` per function |
| `FREC` header | uid delta 1 B, signature index 1 to 2 B, flags 1 B, `lhash` 16 B in stream form (dropped from the canonical file, recomputed on demand) |
| `DIDX` record | 3 to 5 B per declare, 2 to 4 B per define (log); canonical form 0 extra bytes (folded into `ENTY`) |
| instruction | median 2 B (compact and immediate forms); operand distance 1 B in 90 percent of cases |
| `INST` row | 4 to 8 B; shared instances cost nothing |
| `DIAG` | 0.5 B per instruction (delta coded, VLZ) |
| stream overhead versus canonical | at most 3 percent before VLZ; canonical repack is linear and drops it |

# 6. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`25-streaming-merge-and-async-pipeline.md`](25-streaming-merge-and-async-pipeline.md) · [`../dcvbf/20-recovery-instead-of-syntax-tree.md`](../dcvbf/20-recovery-instead-of-syntax-tree.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
