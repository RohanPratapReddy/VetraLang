# DCVBF: INVENTORY OF WHAT PLAIN VBF DISCARDS AND WHICH SECTION AND CODE RESTORES IT

- **NOTE**: Exact source reconstruction needs everything the front end and the canonical VBF writer throw away. This file lists every discarded item, why VBF drops it, the DCVBF recovery section that carries it and the **16-bit construct code** (or code family) of the owner's tables that names it. Codes are written `0xHHHH` with the layout `P + section + category + item`: Parts I and II (constructs, top nibbles `0x1` to `0xF`) and Part III (source-syntax elements, top nibble `0x8`). Source of the "discarded" column: the conversion table of [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) Section 6, the no-names rule of [`../vbf/4-pools-types-and-symbol-tables.md`](../vbf/4-pools-types-and-symbol-tables.md) and the canonical-form dead-entity rule ([`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)).
- **NOTE (design choice)**: the core of a VBF module is a CFG in SSA form with no names. Rebuilding structured source from it by heuristics is neither exact nor unique (many sources compile to one CFG). DCVBF therefore stores the **source tree itself** (`RAST`) and uses the core only to **verify** it (recompile and compare hashes, [`8-emission-and-back-conversion-procedures.md`](8-emission-and-back-conversion-procedures.md) Section 4). Every recovery row refers to its core entity by **uid**, and the uids are ASSIGNED canonically from the code and its imports, so a recompile that reproduces the code reproduces every uid. The encrypted payload is larger than a debug section, and that is the price of exactness.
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

| # | Discarded by plain VBF | Why | Carried by | 16-bit code (family) | Needed for level |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | source file table: logical names, sizes, content hashes, EOL style, BOM, final newline | not part of code identity | `RSRC` (file facts), names in `RTX1` | `0x8A0A` file table entry, `0x8A0C` logical path, `0x8A0B` end-of-line style, `0x8103` BOM, `0x8104`/`0x8105` final newline | canonical, byte-identical |
| 2 | source map: which source span produced which instruction | `DBGL` is strippable and per-line only | `RMAP` (spans, node ids, keyed by function uid) | `0x8A06` source span, `0x8A07` node origin link, `0x8903` expanded-from link, `0x8909` generated code marker | semantic (verification), all |
| 3 | every name: functions, globals, local and private names, parameters, block labels, fields, types, exports and imports (plain VBF holds none) | no names exist in plain VBF | `RNAM` (rows keyed by uid) and the name strings of `RTX1` (uid order, once) | identifier roles `0x8300` to `0x830E` | semantic |
| 4 | names of compiler temporaries and their origin | internal, nameless in SSA | `RNAM` role 6 with `temp_origin` | `0x8306` compiler temporary name, `0x890A` hygiene scope marker | byte-identical only when a temporary appears in source-visible form (macro hygiene names) |
| 5 | comments, doc comments, blank-line groups, tool lines | no semantics | `RTRV` rows (position and kind in one byte) and the texts of `RTX2` | kinds `0x8000` to `0x8005`, positions `0x8C00` to `0x8C05` | canonical, byte-identical |
| 6 | original literal spellings and number formats (radix, digit separators, escapes, string quote style, suffix) | constants are values, not text | `RLIT` (kinds) and the spellings of `RTX2` | kinds `0x8200` to `0x8207`, `0x820A` to `0x820C`; attributes `0x8B02` to `0x8B06`, `0x8B0E` | canonical |
| 7 | expression and statement structure and sugar (operator spelling, compound assignment, UFCS, `$match` arms, loop forms, `$comptime` blocks, decorators, macro and template invocations, delimiters) | lowered to CFG, expanded, instantiated | `RAST` | constructs of Parts I and II (`$while` = `0xC103`, `$match` = `0xC008`, `$for` = `0xC101`, `$loop` = `0xC100`, `$fn` = `0x9000`, `$var` = `0x1000`, ...), expression shapes `0x8500` to `0x850E`, statement shapes `0x8600` to `0x860E`, tokens `0x8400` to `0x840E`, attributes `0x8800` to `0x880B`, macro and comptime `0x8900` to `0x8902`, `0x8907` | semantic (structure), canonical |
| 8 | import statements: order, grouping, aliases, selected names | the `IMPI` table keeps only identities and used ordinals | `RIMP` (statement facts) and the spellings of `RTX2` | `0x8608` import statement, `0x8809` import selector or alias, `0x8A02` import group | canonical |
| 9 | source items absent from the core: unreferenced functions, globals, types, `@cfg`-excluded items, evaluated `$comptime` source, items only used by tests | the dead-entity rule removes unreachable entities; the compiler removes excluded code | `RRES` (roots) plus subtrees in `RAST`; their names are source-only uids | `0x8906` unreferenced, `0x8904` configuration-excluded, `0x8908` evaluated comptime source, `0x8905` test-only, `0x8902` comptime block | semantic (completeness), canonical |
| 10 | generic definitions (VBF instantiates) | monomorphic only | `RAST` (the definition tree) | `0x8907` generic definition | semantic |
| 11 | formatting of the original text relative to the canonical formatter output | no semantics | `RSRC` layout script (inserted bytes in `RTX2`) | `0x8A08` formatting delta, `0x8100` to `0x810C` | byte-identical |
| 12 | the identity of the canonical formatter used for the canonical text | not in VBF | `RSRC` `fmt` field and the tool line of `RTX1` | `0x8A09` formatter identity | canonical |
| 13 | **source types**: the written type spelling (array type, reference, tuple, named type), the 8-bit **dtype tag** (signedness, `char`, `byte`, `string`, `complex`, `bool`, widths) and the 8-bit **container tag** | plain VBF `TYPS` lowers to `i`, `f`, `ptr`, `vec`, `array`, `struct`, `handle`, `union` and erases signedness and source containers | `RAST` type-spelling nodes; the tag byte is an **attribute of the type node** (value type `tag_byte`) and never appears in plain VBF | `0x8700` to `0x870D` type spellings, `0x8707` dtype tag reference, `0x8708` container reference | semantic, canonical |
| 14 | **nominal identity** of structurally equal types (the structural merge rule of `TYPS` makes `CStrtol` and `CStrtoul` one type unless `NOMINAL` is set) | structural uniqueness | `RAST` type nodes and the type-name rows of `RNAM` (role 5, keyed by the type uid) | `0x8305` type name, `0x8700` named type | semantic, canonical |
| 15 | the module name and `$lang`/edition pragmas: `META` carries no module name | names are DCVBF only | `RAST` pragma and module nodes; module path segment names are source-only uids | `0xB002` `$module`, `0x8A00` language pragma, `0x8A01` edition pragma, `0x8308` module path segment | canonical |
| 16 | the order and form of exports as written (an export block) | `EXPT` keeps only runs of local uids | `RAST` export statements; the exported entities are named by the function and global rows of `RNAM` | `0x8609` export statement, `0x8808` export category list, `0x8A03` export group, `0xB103` `$export` | canonical |
| 17 | `adv-math-calc` analytical signatures, `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and symbolic derivative/integral/transform/discrete/logic rule DAGs | VBF unifies equivalent source forms into one entity and `SEMH` `canonical_dataflow` hash | `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)`, and `0x81`–`0x84` classifiers | `0x84` container/pipeline descriptors, `0x81` O(1)-strippable annotations, `RALT`/`RDER` segment tags | semantic (`SEMH` equivalence), canonical |
| 18 | dynamic packages, imports (`IMPI`/`FRIT`/`RIMP`), modules/containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/`PGLM`/`GPUM`), and workspace/FFI/JIT metadata | lowered to core uids and stripped of source-level packaging | `0x82`–`0xFF` 64-bit classifier words (`RIMP`, `RAST`, `RFBL`–`RFRC`, `RLNK`) | `0x82` packages, `0x83` imports, `0x84` modules/containers, `0x85–0xFF` workspace/FFI/JIT | semantic, canonical |

# 2. Source Constructs and Their Recovery

The list of language constructs comes from the convention documents; the **node kinds** of the source tree are the 16-bit construct codes of the owner's tables (Appendix A of the code reference for Parts I and II, Part III for syntax elements). The release of the code table as `ast_schema 1` is **PENDING CONVENTION (R14-DCV2-01)** (it narrows R10-DCV-01 to the release of the table; the attribute value types are final for 2.0). The table fixes the **requirement**: each construct must be representable as a node (or node plus attributes) so that printing the tree reproduces the construct's source form.

| Construct | Why plain VBF loses it | Requirement on `RAST` |
| :--- | :--- | :--- |
| `while`, `for`, `$loop` forms | all become blocks and branches ([`../vbf/5-function-bodies-ssa-and-control-flow.md`](../vbf/5-function-bodies-ssa-and-control-flow.md)) | one node per loop (`0xC103`, `0xC101`, `0xC100`) with its header, condition and body children, in source order |
| `$match` and arms, guards, arm order | lowered to `switch`/`brif`/`brcmp` chains | a `0xC008` node with arm nodes in original order, patterns and guards |
| compound assignment (`+=`) versus `a = a + b` | one `add` instruction | assignment expression `0x8508` or binary expression `0x8507` keeps the written operator in attribute `0x8B00` |
| UFCS `x.f(y)` versus `f(x, y)` | both are one `call` | call expression `0x8500` or method call `0x8501` with attribute `0x8B01` naming the written form |
| macro and template invocation | expanded before MIR | invocation node `0x8900` or `0x8901` with the raw argument tokens; expanded code is **not** stored as source, only linked through `RMAP` (`0x8903`) |
| `$comptime` blocks (`0x2502`) | evaluated; only the result remains | block node `0x8902` with its source; listed in `RRES` when it leaves no code |
| decorators, directives, `@cfg` | resolved at compile time | attribute nodes `0x8800`, `0x8801`, `0x8807` in original position |
| generics | instantiated | the generic definition tree `0x8907`; instantiations are not stored |
| operator and literal spelling | values only | `RLIT` references (`0x8B0E`) and operator attributes |
| `$var` declarations with initializers | become SSA values | binding statement `0x8604` with the written type and initializer; the value name is a uid reference with role 2 |
| struct, enum, class declarations and field order | abstract layout, declaration order only | full declaration trees (`$struct` = `0xA100`, `$enum` = `0xA101`); field names are rows of `RNAM` keyed by the field uid |
| attributes on items (`$export`, visibility) | `EXPT` keeps the export, not the statement form | statement nodes (`0x8609`, item wrapper `0x8607`) and visibility attribute `0x8B07` |
| written types and containers | lowered to `TYPS` entries | type-spelling nodes with the 8-bit dtype tag or container tag as an attribute (`0x8707`, `0x8708`) |
| `$cls`, `$struct`, `$piecewise`, `$pl`/`$ppl` pipelines, and `adv-math-calc` symbolic rule DAGs | unified into single SSA entities and `SEMH` `canonical_dataflow` hashes | `RALT(65)`, `RDER(66)`, `RLNK(64)`, `RAST(55)`, `RTRV(53)` with `0x81`–`0x84` classifiers recover alternative source forms and derivative/integral/transform/discrete/logic rule DAGs without losing `SEMH` equivalence |
| large homogeneous recovery arrays (`RAST`/`RTRV`/`RLIT`/`RTX1`/`RTX2`) | flat variable-length streams without O(1) header factoring | UVCF (`../../conventions/unified-value-container-format.md`) `Domain 26` subtype `3` (`N=64`) 8-byte header factoring (`[Count:32 \| Value:32]` + `K*N` payload) with `compressed=1`, `encrypted=1`, `sealed=1` |

# 3. Names

| Rule | Statement |
| :--- | :--- |
| alphabet | a name is `[A-Za-z0-9_]+`, first symbol not a digit, at most 255 bytes: the **validated symbol set** (the 64 symbols of the former 6-bit alphabet); names are stored one byte per symbol and NUL-terminated in the text stream, compressed by VLZ; there is no 6-bit packing and no name pool |
| stored once, keyed by uid | the name table `RNAM` has one row per named thing, sorted by uid; the k-th row owns the k-th name string of `RTX1`; a name is never written at its use site (`RAST` refers to it with a `uid_ref` attribute) |
| uid order, plain | the strings are in uid order, not sorted and not front coded: MEASURED over 127 std modules, 50,050 bytes in uid order against 64,641 (sorted unique pool plus one index byte per name) and 60,468 (sorted and front coded plus index); on `convert.vtra` alone 285 bytes against 306 to 367 |
| role | the identifier role (the category `0x3` items `0x8300` to `0x830E`) is implied by the uid range (entity function or global, value, block label, field, type) and written as one byte only when it cannot be implied (compiler temporaries, source-only items, module path segments, enum variants, generic parameters, attribute names, macro names, lifetimes, aliases) |
| sigils | the `$` sigil and punctuation are syntax, produced by printing the node kind; they are never part of a stored name |
| non-identifier text | string literals, comments, file names and literal spellings are byte text strings of the text streams, not names |
| a source name outside the symbol set | cannot occur in a conforming program; a name or other text containing a NUL byte cannot be emitted either; the DCVBF writer fails with `ERR_DCV_SOURCE_INVALID` ([`12-dcvbf-error-enum.md`](12-dcvbf-error-enum.md)) and never rewrites a name |
| exports and imports | plain VBF stores no name for them; the exported function and global names are ordinary rows of `RNAM` keyed by the entity uid; imported entities (uids below the import count) carry their **local alias spelling**, if any, in `RNAM`, while the module spelling and the selected names are in `RIMP` |
| casing | type names are snake_case (owner default of open question Q4); `SCREAMING_SNAKE_CASE` stays legal for constants; the symbol set admits both |

# 4. What Is Not Recoverable at Any Level

| Item | Reason |
| :--- | :--- |
| source files that were not given to the compiler (build scripts, generated code before generation, other modules of the package) | outside the module |
| host data: absolute paths, user names, timestamps, build directory | forbidden in VBF and in recovery sections (logical names after path remapping only) |
| the compiler build id | in the seal manifest, never in VBF |
| code of other modules linked in (`vbf link`) | each module recovers its own sources; merged modules lose the per-module trees and identities ([`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md)); a linked output is plain VBF or carries the recovery sections of the final module only; uids are renumbered by the link, so recovery tables of the inputs do not carry over |
| source of a module compiled without the DCVBF writer enabled | nothing was recorded |
| expansion and instantiation texts of macros and generics | not stored (R14-DCV2-07) |

# 5. Size Expectation

The recovery **text** of `convert.vtra` (22 functions, 5 `$const`, 2 `$struct`, `$import: ./status`) is MEASURED by the prototype toolchain with the reference VLZ: tier 1 text 780 B raw to 308 B with dictionary 1; tier 2 text 2617 B raw to 1165 B with dictionary 2; **1473 B** for all recovery text, against 1448 B for one single stream with dictionary 1 (the price of the tier boundary is 1.7 percent). The structure sections are measured too (R14-DCV2-08 is answered): `RAST` 9238 B raw and 1600 B with inner VLZ (1451 nodes), `RMAP` 1475 B and 1033 B, `RNAM` 151 B and 67 B, `RTRV` 118 B and 56 B, `RLIT` 33 B and 15 B, `RSRC` 74 B and 51 B, `RIMP` 4 B; all recovery sections together are 12,566 B raw and 4299 B stored with inner VLZ ([`16-test-vectors-and-worked-example.md`](16-test-vectors-and-worked-example.md) Section 7). Every section may be compressed before encryption (inner VLZ, required for the text streams, [`7-recovery-encryption-and-key-wrapping.md`](7-recovery-encryption-and-key-wrapping.md) Section 6); structure tables (uids, codes, offsets) are numbers and are run through the same codec only when that makes them smaller. The stored size is about 45 percent of the source size (4299 of 9468 B for `convert.vtra`, before the 16-byte AEAD tags).

# 6. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`4-round-trip-fidelity-levels.md`](4-round-trip-fidelity-levels.md) · [`6-recovery-payload-sections.md`](6-recovery-payload-sections.md) · [`../vbf/2-relation-to-vir-vmar-and-conversions.md`](../vbf/2-relation-to-vir-vmar-and-conversions.md) · [`../vbf/9-canonical-form-and-determinism.md`](../vbf/9-canonical-form-and-determinism.md)
