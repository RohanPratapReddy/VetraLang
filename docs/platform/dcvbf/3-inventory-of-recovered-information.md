# DCVBF: INVENTORY OF WHAT PLAIN VBF DISCARDS AND WHICH SECTION RESTORES IT

- **NOTE**: Exact source reconstruction needs everything the front end and the canonical VBF writer throw away. This file lists every discarded item, why VBF drops it, and the DCVBF recovery section that carries it. Source of the "discarded" column: the conversion table of [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 6, the name-erasure rules of [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 11 and the canonical-form rule E14 ([`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md) Section 2).
- **NOTE (design choice)**: the core of a VBF module is a CFG in SSA form. Rebuilding structured source from it by heuristics is neither exact nor unique (many sources compile to one CFG). DCVBF therefore stores the **source tree itself** (`RAST`) and uses the core only to **verify** it (recompile and compare hashes, [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 4). The encrypted payload is thus larger than a debug section, and that is the price of exactness.
- **NOTE (status)**: DESIGN.

## Table of Contents

1. [Inventory](#1-inventory)
2. [Source Constructs and Their Recovery](#2-source-constructs-and-their-recovery)
3. [Names](#3-names)
4. [What Is Not Recoverable at Any Level](#4-what-is-not-recoverable-at-any-level)
5. [Size Expectation](#5-size-expectation)
6. [Cross-Links](#6-cross-links)

---

# 1. Inventory

| # | Discarded by plain VBF | Why | Carried by | Needed for level |
| :-: | :--- | :--- | :--- | :--- |
| 1 | source file table: logical names, sizes, content hashes, EOL style, BOM, final newline | not part of code identity | `RSRC` | canonical, byte-identical |
| 2 | source map: which source span produced which instruction | `DBGL` is strippable and per-line only | `RMAP` (spans, node ids) | semantic (verification), all |
| 3 | local, private and parameter names; block labels | only exports and imports keep names ([`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 11) | `RNAM` | semantic |
| 4 | names of compiler temporaries and their origin | internal, nameless in SSA | `RNAM` kind 6 | byte-identical only when a temporary appears in source-visible form (macro hygiene names) |
| 5 | comments, doc comments, blank-line groups | no semantics | `RTRV` | canonical, byte-identical |
| 6 | original literal spellings and number formats (radix, digit separators, escapes, string quote style, suffix) | constants are values, not text | `RLIT` | canonical |
| 7 | expression and statement structure and sugar (operator spelling, compound assignment, UFCS, `$match` arms, loop forms, `$comptime` blocks, decorators, macro and template invocations) | lowered to CFG, expanded, instantiated | `RAST` | semantic (structure), canonical |
| 8 | import statements: order, grouping, aliases, selected names | `IMPT` is sorted and deduplicated | `RIMP` | canonical |
| 9 | source items absent from the core: unreferenced functions, globals, types, `@cfg`-excluded items, evaluated `$comptime` source, items only used by tests | rule E14 removes unreachable entities; the compiler removes excluded code | `RRES` (roots) plus subtrees in `RAST` | semantic (completeness), canonical |
| 10 | generic definitions (VBF instantiates) | monomorphic only in version 1 | `RAST` (the definition tree) | semantic |
| 11 | formatting of the original text relative to the canonical formatter output | no semantics | `RSRC` layout delta | byte-identical |
| 12 | the identity of the canonical formatter used for the canonical text | not in VBF | `RSRC` `fmt_ident` | canonical |

# 2. Source Constructs and Their Recovery

The list of language constructs comes from the convention documents; the exact **node kinds** of the source tree are owned by the compiler front end and are **PENDING CONVENTION (R10-DCV-01)** ([`19-status-licensing-and-pending-conventions.md`](19-status-licensing-and-pending-conventions.md)). The table fixes only the **requirement**: each construct must be representable as a node (or node plus attributes) so that printing the tree reproduces the construct's source form.

| Construct | Why plain VBF loses it | Requirement on `RAST` |
| :--- | :--- | :--- |
| `while`, `for`, `$loop` forms | all become blocks and branches ([`../vbf/5-function-bodies-ssa-and-control-flow.md`](../vbf/5-function-bodies-ssa-and-control-flow.md)) | one node per loop with its header, condition and body children, in source order |
| `$match` and arms, guards, arm order | lowered to `switch`/`brif` chains | arm nodes in original order with patterns and guards |
| compound assignment (`+=`) versus `a = a + b` | one `add` instruction | operator node keeps the written operator in an attribute |
| UFCS `x.f(y)` versus `f(x, y)` | both are one `call` | call node with an attribute naming the written form |
| macro and template invocation | expanded before MIR | invocation node with the raw argument tokens; expanded code is **not** stored as source, only linked through `RMAP` |
| `$comptime` blocks | evaluated; only the result remains | block node with its source; listed in `RRES` when it leaves no code |
| decorators, directives, `@cfg` | resolved at compile time | attribute nodes in original position |
| generics | instantiated | the generic definition tree; instantiations are not stored |
| operator and literal spelling | values only | `RLIT` references and operator attributes |
| `$var` declarations with initializers | become SSA values | declaration nodes with the written type and initializer |
| struct, enum, class declarations and field order | abstract layout, declaration order only | full declaration trees |
| attributes on items (`$export`, visibility) | `EXPT` keeps the export, not the statement form | statement nodes (the export block is a node, see the worked example) |

# 3. Names

| Rule | Statement |
| :--- | :--- |
| alphabet | every recovered identifier is a name in the 6-bit alphabet (codes 1 to 63 after NULL): strict snake case guarantees it, so `RNAM` is a pool exactly like `NAMS` ([`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) Section 3) |
| sigils | the `$` sigil and punctuation are syntax, produced by printing the node kind; they are never part of a stored name |
| non-identifier text | string literals, comments, file names and literal spellings are byte text (`ULEB` length and UTF-8), not names |
| a source name outside the alphabet | cannot occur in a conforming program; the DCVBF writer fails with `ERR_DCV_SOURCE_INVALID` ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)) and never rewrites a name |
| exports and imports | their names are already in `NAMS`; `RNAM` pools are independent, so names may repeat across the two pools |

# 4. What Is Not Recoverable at Any Level

| Item | Reason |
| :--- | :--- |
| source files that were not given to the compiler (build scripts, generated code before generation, other modules of the package) | outside the module |
| host data: absolute paths, user names, timestamps, build directory | forbidden in VBF and in recovery sections (logical names after path remapping only) |
| the compiler build id | in the seal manifest, never in VBF |
| code of other modules linked in (`vbf link`) | each module recovers its own sources; merged modules lose the per-module trees ([`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md)); a linked output is plain VBF or carries the recovery sections of the final module only |
| source of a module compiled without the DCVBF writer enabled | nothing was recorded |

# 5. Size Expectation

No measurement exists (design only). Qualitatively: `RAST` is comparable to the size of the token stream of the source with names replaced by pool indices; `RTRV` is the text of the comments; `RSRC` is small unless the layout delta is large. Because all sections are compressed before encryption (inner `zstd`, [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) Section 6), the stored size is of the order of compressed source. Numbers belong to the first implementation.

# 6. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) · [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)
