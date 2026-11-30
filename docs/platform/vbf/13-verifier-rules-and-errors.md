# VBF VERIFIER RULES, RESOURCE LIMITS AND ERROR REPORTING

- **NOTE**: A VBF module is untrusted input. This file defines the **verifier**: the ordered checks (structural, identity, type, dataflow, resource), their relation to the 13 checks of the VVM verifier, the two verification levels (safe and canonical), the failure payload, and the mapping to the existing error registry. **No new error code is introduced**: the registry entries `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), `ERR_COMP_CACHE_CORRUPT` (`E9227`), `ERR_COMP_IR_VERIFY_FAILED` (`E9221`), `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`) and the link family are reused; a dedicated band is **PENDING CONVENTION (R8-VBF-06)**. Status: **DESIGN** (version 2.0).
- **NOTE (basis)**: VVM checks in [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) Section 3; VIR verifier in [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.6; registry in [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8; the v2 changes come from the format contract of round 4 (`.dmp/.oth/round4/vbf-v2-format-contract.md`, Section 8).
- **NOTE (what changed in version 2)**: check 4 `names` is replaced by check 4 `ident` (the import identity table); the container check gains the variable section table arithmetic and the VLZ stream rules; the declaration check covers the entity table, roots, exports and graph rows; the control-flow check covers the first-edge rule and derived block parameters; the typing check covers the compact and check forms; the canonical level gains the `V2-nn` row family. Rule ids keep their numbers where the meaning is unchanged and are added at the end of each family.

## Table of Contents

1. [Principles](#1-principles)
2. [Levels](#2-levels)
3. [The Checks in Order](#3-the-checks-in-order)
4. [Check Details](#4-check-details)
5. [Resource Limits](#5-resource-limits)
6. [Failure Payload](#6-failure-payload)
7. [Mapping to the Error Registry](#7-mapping-to-the-error-registry)
8. [Relation to the VVM Verifier](#8-relation-to-the-vvm-verifier)
9. [Cross-Links](#9-cross-links)

---

# 1. Principles

| Principle | Statement |
| :--- | :--- |
| nothing unverified is lowered | the VRE lowers only a module that passed the safe level |
| linear | every check is linear in the module size (dominance with near-linear algorithms); no check iterates to a type fixed point |
| bounded | every count, length and depth is checked against the limits of Section 5 **before** memory is reserved |
| order | checks run in order and stop at the first failure (as the VVM verifier does), so the payload names one rule |
| no trust in producers | the verifier does not assume canonical form, sorted tables or declared features; it checks them |
| safety only | the safe level proves the module is well formed and type-correct; it does **not** re-run the borrow checker or prove source-level memory safety (Section 4.8) |
| no names | a module contains no names; no check reads one, and a name appearing where the format has none is a structural failure of the section that carried it |

# 2. Levels

| Level | Checks | Used by |
| :--- | :--- | :--- |
| **safe** | checks 1 to 17 of Section 3 (check 17 may be skipped on request, rule `V4.05` may be skipped offline), excluding the canonical-only rows; for a module that declares `DCV` also check 18 `recovery` (`vetra dcvbf verify --level=recovery`, [`../dcvbf/13-cli-commands.md`](../dcvbf/13-cli-commands.md) Section 5), which a lowering reader may skip because it ignores the content of kinds 48 to 63 | VRE before lowering, loaders, the compiler cache reader |
| **canonical** | safe plus every row marked "canonical" in files 3 to 9 and the `V2-nn` rows of Section 4.9 | release pipelines, `vbf verify --canonical`, conformance tests |
| **hash-only** | check 1 only | quick integrity test (`vbf hash`) |

# 3. The Checks in Order

| # | Check | What is checked | VVM analogue |
| :-: | :--- | :--- | :--- |
| 1 | `container` | magic, version, header size (96), reserved fields, flags, features known, the variable section table (order, arithmetic `96 + table_length + sum(stored) == file_size`, sizes), compression methods 0, 1 and 2 and their limits, the VLZ stream rules, leaf hashes, `core_hash`, `full_hash` | `header` |
| 2 | `features` | every capability used is declared in `required_features` (types, operations, sections; the new bits `GRAPH`, `VLZ`, `UID64`); `HAS_DEBUG` consistent; `SPEC` consistent with `META`; `UID64` set iff the enumeration is at least `2^32` | `profile` |
| 3 | `encoding` | minimal `ULEB`/`SLEB`; counts consistent with section sizes; no trailing bytes; `body_size` consistent | part of `header`, `opcode` |
| 4 | `ident` | **replaces `names`**: the import identity table `IMPI` (sorted, unique, ordinals, identities) and the canonical uid numbering | `consts` (strtab part), none |
| 5 | `types` | type table rules ([`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 4.2): struct and union without names, `NOMINAL` bit, float kinds 0 to 5, traversal order | `consts` (descriptor part) |
| 6 | `consts` | constant pool and `DATA` rules; global initializers | `consts` |
| 7 | `decl` | `META`, `ENTY` (rows, kinds, `ext`, `KEEP`, roots), `EXPT` runs, entry, `LIBRARY`, body count, `GRPH` rows, variant sets present in `TREQ` | `header` (function table) |
| 8 | `target` | `TREQ` predicates (registry numbers) and variant sets (`VARSET` uids) | none |
| 9 | `opcode` | every opcode assigned (Appendix map of [`6-operation-set.md`](6-operation-set.md) Section 16) and feature-declared; operand templates decode; reserved bytes and `0xFF` rejected; immediates representable as signed; `ret` forms; unused bits zero; selectors in range | `opcode` |
| 10 | `cfg` | block structure without headers, terminators, edges and the first-edge rule, derived parameters, canonical parameter set and order, reachability, derived `PAD` rules, switch order | `branch` |
| 11 | `ssa` | operand distances in range; definition dominates use; value numbering skips the fused and effect forms | `regbounds`, `typestate` (definedness) |
| 12 | `typing` | operand and result types per operation rules; call signatures; edge argument types; memory orders legal; compact forms; checks; aggregates; `intptr` conversions; trap reasons | `typestate` (kind match) |
| 13 | `effects` | `PURE`, `NORETURN`, `INLINE_*` consistency; `never` calls not followed by a use; `bounds` and `trap.if` count as effects (not pure) | none |
| 14 | `eh` | `invoke`, `resume`, landing pads (derived, one pointer parameter) | `exc` |
| 15 | `native` | native imports are identified by a `NATIVE` entry of `IMPI` and carry a defined `cap` class granted by the session | `native` |
| 16 | `limits` | limits of Section 5; entity, import and use counts checked before reserving memory; static frame size, values, blocks, instructions per function, call depth bounds where static | `stack` |
| 17 | `debug` | debug sections well formed (skippable on request): `DBGL` keyed by function uid, `DBGS` with no names; kind 33 is retired | none |
| 18 | `recovery` | **defined by DCVBF** ([`../dcvbf/2-relation-to-vbf-and-extension-mechanism.md`](../dcvbf/2-relation-to-vbf-and-extension-mechanism.md) Section 6): `DCV` declared iff kind 48 present; `DCVM` and `DCVW` parse; kinds 50 to 63 (including the text sections 58 and 59, the `dict_id` rules and the segment-count rule) agree with the `DCVM` section list; `plain_core_hash` equals the recomputed plain projection hash; policy and wrap count agree; reserved fields zero; never needs a key; skippable on request like check 17; runs only on a module that declares `DCV` (a plain module has nothing to check) | none |
| 19 | `polyglot` | **defined by** [`32-polyglot-sections-and-foreign-lowering.md`](32-polyglot-sections-and-foreign-lowering.md) Section 11 (rules `V19.01` to `V19.36`): `PGLM`, `FTYP`, `FRIT`, `FPAY`, `EMHT`, the operations `frt.enter`, `frt.leave`, `pay.run`, `exc.class`, `frt.poll`, isolation and reflection rules; **runs after check 15 `native` and before check 16 `limits`**; only for modules with feature `POLY` | `native` (partly) |

The `canonical` rows are enforced in the same checks when the level is canonical. Check 18 is **not part of plain VBF**: it is the one check the DCVBF set adds ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 3, row 7); a reader that does not know bit 12 never reaches it because check 1 refuses the module (unknown required feature). Failures of check 18 map to `DcvbfError` ([`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md)) as the cause of `ERR_INTERP_BYTECODE_VERIFY` with check name `recovery`.

# 4. Check Details

## 4.1 `container` (check 1)

| Rule id | Failure | Change |
| :-: | :--- | :-: |
| V1.01 | file shorter than the header (96 bytes) | text |
| V1.02 | bad magic | |
| V1.03 | `major` zero, 1 or newer than the verifier (a v2 reader refuses major 1; a v1 reader refuses major 2) | text |
| V1.04 | `header_size` not 96; the reserved `u16` not zero; undefined flag bits | changed |
| V1.05 | unknown required feature bit | |
| V1.06 | `section_count` above 64; table extends past the file | |
| V1.07 | `file_size` differs from the file length or exceeds `2^32 - 1` | |
| V1.08 | section kinds not strictly ascending; kind in a reserved range without `OPTIONAL`; the retired kind 33 or a kind 9 present; `OPTIONAL` on a kind that may not be optional; required section missing; a section with `raw_size` 0 (empty sections are omitted) | text |
| V1.09 | a section payload extends past the end of the file (offsets are implicit, so a gap or an overlap cannot be written) | changed |
| V1.10 | compression bits reserved (3 to 7) or without the matching feature (`ZSTD` for 1, `VLZ` for 2); `raw_size` inconsistent; ratio above 1024; decompression exceeded `raw_size` or ended short | changed |
| V1.11 | `core_hash` mismatch | |
| V1.12 | `full_hash` mismatch | |
| V1.13 | **VLZ stream malformed**: `props` outside the accepted set, unknown `dict_id` (any `dict_id` other than 0 in a plain VBF section), `raw_len` differing from the section `raw_size`, more than 5 virtual bytes read past the end, a distance beyond the history, a match beyond `raw_len`, ratio above 1024, a stored stream whose last byte is `0x00` unless the decoder reads exactly 5 virtual bytes on it | new |
| V1.14 | **table arithmetic**: `96 + table_length + sum(stored_size)` differs from `file_size` | new |

## 4.2 `ident`, `types`, `consts`, `decl`, `target`

The rules are the tables of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) and [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6; each row names its check. Rule ids are `V4.nn` (identity), `V5.nn` (types), `V6.nn` (consts and data), `V7.nn` (declarations), `V8.nn` (target), numbered in table order. The first test list in [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) Section 5 fixes the numbering of the families without an explicit list below when the implementation exists.

**`ident` (check 4), rules `V4.01` to `V4.07`:**

| Rule id | Failure |
| :-: | :--- |
| V4.01 | `IMPI` entries not sorted by `(NATIVE, identity)` ascending (byte comparison) or not unique |
| V4.02 | `nused` zero without `DEP_ONLY`, or `DEP_ONLY` with a non-zero `nused` |
| V4.03 | used ordinals not ascending, or the delta coding malformed |
| V4.04 | a `NATIVE` entry whose identity is not 4 bytes, or a module entry whose identity is not 32 bytes |
| V4.05 | a resolved imported entity disagrees with the importing row in kind or in structural type; needs the imported module (loaded by `core_hash`), **skippable offline**; a missing module is `ERR_COMP_LINK_UNDEFINED_SYMBOL` at load |
| V4.06 | an imported entity that is never referenced by the code (a `call`, `faddr`, `gaddr` or a `TREQ` alternative), or a referenced entity without its ordinal in `IMPI` |
| V4.07 | the uid numbering differs from the canonical traversal of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) (imports first, then roots, then discovery); membership of the root block is checked, its internal order is not (**PENDING CONVENTION (R14-VBF2-01)**) |

**`decl` (check 7), rules `V7.01` to `V7.10`:**

| Rule id | Failure |
| :-: | :--- |
| V7.01 | the `ENTY` row count differs from `sum(nused of IMPI)` plus the local rows |
| V7.02 | an import row (rows `0 .. I-1`) whose entity kind is not 8 to 10, or a local row whose kind is not 0 to 2 (kinds 3 to 7 and 11 to 15 are refused) |
| V7.03 | the `EXT` bit and the `ext` word illegal for the entity kind (a `VARSET` row with `ext`; `EXT` set with `ext` 0; a `GLOBAL` extra without `HAS_ALIGN` or `HAS_INIT`) |
| V7.04 | `KEEP` on an imported row, on an exported row or on the entry |
| V7.05 | the roots (entry, exported entities, `KEEP` entities) are not exactly the first `\|R\|` local uids |
| V7.06 | `EXPT` runs not maximal or not ascending, a run outside the local uids, or an exported uid that is not a `FUNC`, `GLOBAL` or `VARSET` |
| V7.07 | `META.entry` that is not 0 and does not name a local `FUNC` |
| V7.08 | the `LIBRARY` flag differs from `entry == 0` |
| V7.09 | the number of local `FUNC` rows differs from the number of bodies in `FLOW` |
| V7.10 | `GRPH` rows: `prev` and `next` disagree, a pipeline with edges or more than one chain, a state machine whose edges are not strictly ascending by `event`, or a node `fn` that is not a local `FUNC` |

## 4.3 `cfg`, `ssa`, `typing`

| Rule id | Failure |
| :-: | :--- |
| V10.01 | block 0 is the target of an edge |
| V10.02 | a block has no terminator, or a terminator is not last; the body does not end after a terminator exactly at `body_size` |
| V10.03 | an edge target out of range once the last block is known; a later edge whose argument count or argument types differ from the parameters the first edge defined |
| V10.04 | a block is unreachable from block 0 |
| V10.05 | `switch` cases not ascending or not unique, or a case value not representable |
| V10.06 | a pad block (the unwind target of an `invoke`) reached by a normal edge, or whose unwind edge does not define exactly one pointer parameter; the pad is derived, there is no flag |
| V10.07 | `ret` operand type differs from the function result; `ret` in a `NORETURN` function |
| V10.08 | **first-edge rule**: a block other than block 0 has no incoming edge from an earlier block, so its parameters cannot be derived |
| V10.09 | canonical parameter set and order: a parameter whose incoming values are all equal or equal to itself, a dead parameter, parameters not ordered by the ascending key vector of the first edge, or two parameters with equal key vectors (congruent; residual risk **PENDING CONVENTION (R14-VBF2-03)**) |
| V10.10 | the `A` bit set on an edge that is not a first edge, set with `nargs` 0 written, or clear on a first edge with `nargs >= 1` |
| V10.11 | canonical: layout order differs from the reverse postorder of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 7 |
| V10.12 | unbalanced or misplaced `$start` (`0xFFFFFFFE`) / `$end` (`0xFFFFFFFF`) delimiter: payload used outside `MSB 0x20`, missing owning loop/conditional/`0x84` container header, `VbfFastIndex` `start_word_pos`/`end_word_pos` mismatch, or `0xFFFFFFFE`/`0xFFFFFFFF` allocated as a `payload_idx` (`ERR_VBF_CONTROL_FLOW_UNBALANCED`); `.vtra` source occurrence rejected as `E0814_RESERVED_BYTECODE_MARKER` |
| V11.01 | operand distance zero or larger than the number of defined values |
| V11.02 | operand definition does not dominate the use |
| V12.01 | operand types differ where the operation requires equality (including the two operands of `brcmp`) |
| V12.02 | operand or result not of the integer, float, pointer or vector class the operation requires |
| V12.03 | edge argument type differs from the parameter type the first edge defined |
| V12.04 | call argument count or type differs from the callee type (a `fnvar` callee: fixed part); `call.ind`: the type operand is not a function type, the callee is not a `ptr` of tier 2 to that type, or the arguments differ from its parameters |
| V12.05 | invalid memory order for the operation (for example `release` on a load); failure order of `cmpxchg` stronger than the success order |
| V12.06 | `gep.field` on a non-struct type or field index out of range |
| V12.07 | `fptoui` and relatives with a non-float operand; `trunc` to a wider type and `zext`/`sext` to a narrower type (**rewritten**: a conversion between `iN` and `intptr` is allowed in both directions; the width relation is resolved at lowering); `bitcast` between types of different size |
| V12.08 | `vec.shuffle` mask length or index out of range; a `vec.extract`, `vec.insert` or `vec.lane_splat` lane immediate not below the lane count |
| V12.09 | `async.await` operand not a `handle`; `tc.route` on a non-handle |
| V12.10 | a `trap` or `trap.if` reason outside the defined names (1 to 7 and 8 to 11 of the VVM table; [`6-operation-set.md`](6-operation-set.md) Section 13.1) |
| V12.11 | a compact memory form (`load.n`, `store.n`, `store.i`, `gep.field.p`, `gep.elem.ps`, `gep.elem.pu`) whose pointer operand has no sized pointee, or `store.n` whose value type differs from the pointee |
| V12.12 | `gep.field.p` with a pointee that is not a struct or union, or a field index `u` out of range |
| V12.13 | `bounds` operands that are not unsigned integers of one type |
| V12.14 | `trap.if` operand that is not `i1` |
| V12.15 | `extract` or `insert` on a value that is not an aggregate, an index out of range, or an `insert` value of the wrong type |
| V12.16 | `store.i` or `ret.i` whose pointee or result type is not an integer of width at most 64 |
| V12.17 | `iconst` or `iconst.<w>` value outside the signed range of the type width; `iconst.ptr` value not representable on any target width |
| V12.18 | `ptrcast` that changes the tier of the pointer; `ptrtoint` of a non-pointer; `inttoptr` without a pointer type and an `intptr` operand |
| V12.19 | a floating point operation, `fcmp` or conversion whose operands are not of the float, integer (width at most 64) or equal-size types the operation names; `fconst` with a non-float type |
| V12.20 | `fcmp` predicate byte above 15 |
| V12.21 | reserved bits (2 to 7) set in the floating-point flags byte `f` |
| V12.22 | a vector operation whose operand is not a vector or has the wrong lane class (integer or float) for the operation |
| V12.23 | vector operands of different types, a result or conversion type of the wrong shape, an index vector whose lanes or lane count do not match |
| V12.24 | a mask operand that is not the mask type (integer vector of the lane count and width) of the data vector |
| V12.25 | a `vec.reduce` byte above 13 or a reduction class that differs from the lane class |
| V12.30 | a float math operation (extension opcodes `160` to `1B7`) whose operand is not a float ([`29`](29-float-math-number-theory-and-complex-operations.md)) |
| V12.31 | operands of one float math, number theory or complex operation of different types |
| V12.32 | a number theory operation (`1B8` to `1C4`) whose operand is not an integer |
| V12.33 | a complex operation whose operand is not `vec(f32, 2)` or `vec(f64, 2)`, or `cmake` operands that are not two equal `f32` or `f64` |
| V18.10 to V18.15 | `GRAD` section: malformed payload, entity not a function, bad `wrt` or non float type, derivative parameters or result that do not match the mode, text form (document 29 Section 11) |
| V18.20, V18.21 | `SEMH` section: malformed payload, recorded hash differs from the recomputed one |

**`consts` (check 6), rules `V6.01` to `V6.10`** (implemented by the reader; the `GLOBAL` rows of `ENTY` use `V6.05` and `V6.06`):

| Rule | Defect |
| :--- | :--- |
| V6.01 | a `CNST` kind this library does not hold (`wideint`, kind above 6) |
| V6.02 | a constant whose type does not fit its kind: `int` not an integer of width at most 64 or value outside the signed range, `float` not a float type, `zero` not sized, `aggregate` not a struct or array |
| V6.03 | `dataaddr` names a blob that does not exist |
| V6.04 | `dataaddr` offset beyond the blob size |
| V6.05 | an aggregate element that is not an earlier constant; a global initializer that is not a constant of the pool |
| V6.06 | an aggregate with an element count different from its type, an element whose type differs from the field or array element type, an initializer whose type differs from the global type |
| V6.07 | a `cref` operand beyond the pool |
| V6.08 | `DATA` flags with reserved bits, or `align_log2` above 12 |
| V6.09 | a `TEXT` blob that is not valid UTF-8 or holds a NUL byte |
| V6.10 | duplicate blobs or duplicate constants (canonical level) |
| V6.11 | a `bytes` constant whose type is not an array of `int` 8 elements, whose blob does not exist, or whose blob is longer than the array |
| V6.12 | a blob relocation list that is empty or longer than `size / 8`, a slot outside the blob or overlapping the previous one, an unknown target, a data target outside its blob, a function target that is not a function row |
| V6.13 | canonical level: a relocation slot whose eight bytes are not zero; a global initializer that is not constant `0, 1, ...` in global row order; a `cref` of a constant that is not a `dataaddr` |
| V6.14 | a global with type `void`, `never` or `fn`; `MUTABLE` with `READONLY`; `ZEROINIT` with an initializer; a global with neither initializer, `MUTABLE` nor `ZEROINIT`; an alignment that is not a power of two; `gaddr` of an entity that is not a global |

Rule `V9.03` (check 9 `opcode`): an immediate `s` of `.i`, `brcmp.*.i`, `store.i` or `ret.i` not representable in the operand type as signed. Rule `V9.04`: `ret` in a function whose result is `void`, `ret.void` in a function whose result is not `void`, `ret.i` in a function whose result is not an integer type of width at most 64 (the type of a `ret` operand is `V10.07`).

Dominance: block 0 dominates all; immediate dominators are computed in layout (reverse postorder) order with the iterative algorithm of Cooper, Harvey and Kennedy, or the Lengauer-Tarjan algorithm, both near-linear; because layout order is a reverse postorder the first pass already converges for reducible graphs, and irreducible graphs add a bounded number of passes (limit: 8, beyond which the module is rejected as `limits`).

## 4.4 `effects`, `eh`, `native`, `limits`

| Rule id | Failure |
| :-: | :--- |
| V13.01 | a `PURE` function contains a store, an atomic, a call to a non-`PURE` function, a `bounds` or `trap.if`, an `async.*`, `vmem.*` or `intr.*` operation |
| V13.02 | `INLINE_ALWAYS` and `INLINE_NEVER` together |
| V13.03 | a function with result type `never` reaches `ret` |
| V14.01 | `invoke` unwind edge target is not a valid pad (a pad must define exactly the exception pointer) |
| V14.02 | `resume` operand is not a pointer |
| V14.03 | `invoke`, `resume` or a pad used without feature `EH` |
| V15.01 | a native import's capability class (`cap`) is undefined, or not granted by the session; a `NATIVE` entry without a native entity row |
| V16.01 | static frame (sum of constant-size `alloca` bytes at their **target-independent upper bound**) above the policy limit; values, blocks, instructions, entities, imports or uses above the limits of Section 5 |

## 4.5 What "the VVM checks that apply" become

| VVM check | VBF counterpart |
| :--- | :--- |
| 1 `header` | 1 `container`, 3 `encoding`, 7 `decl` |
| 2 `profile` | 2 `features` |
| 3 `opcode` | 9 `opcode` |
| 4 `regbounds` | 11 `ssa` (operand bounds) |
| 5 `branch` | 10 `cfg` |
| 6 `consts` | 4 `ident`, 5 `types`, 6 `consts` |
| 7 `typestate` | 11 `ssa` plus 12 `typing` (no lattice, because values have one type) |
| 8 `refmap` | **not applicable**: reference maps are derived at lowering |
| 9 `ownmove` | **not applicable**: see Section 4.8 |
| 10 `stack` | 16 `limits` |
| 11 `exc` | 14 `eh` |
| 12 `native` | 15 `native` |
| 13 `osr` | **not applicable**: OSR maps are a VM-lowering product |

## 4.6 Typing of values

Each value has one type for its whole life (SSA); there is no kind lattice, no join and no `BOT`/`TOP`. A type is computed per operation (Section 1 of [`6-operation-set.md`](6-operation-set.md)); block parameter types are **derived** from the first incoming edge (they are not stored); function parameter types come from the function type. Equality is structural. A result type taken from the pointee (`load.n`, `gep.*.p*`) is the structural pointee type of the operand's pointer type.

## 4.7 Order of checks and fast rejection

Checks 1 to 3 run on bytes alone; 4 to 8 on the declaration sections; 9 to 16 on bodies; 17 and 18 on the optional debug and recovery sections. The sections are parsed in the order `META`, `IMPI`, `TYPS`, `CNST`, `DATA`, `ENTY`, `EXPT`, `GRPH`, `TREQ`, `FLOW`: the entity table before the flow table because a body needs the type of every callee (finding F24). A reader that cannot afford to parse bodies (for example a size policy) can stop after check 8 and reject by policy.

## 4.8 What the verifier does not prove

| Not proved | Reason | Mitigation |
| :--- | :--- | :--- |
| borrow and ownership soundness (`$own`, `$move`, lifetimes) | borrow facts are erased before MIR output; re-proving them needs the source-level model | the producer is trusted only as far as the **seal** (a signed module comes from a key the policy trusts); an untrusted VBF module is memory-safe only in the sense that every operation is defined and every unsafe access is bounds-checked in checking builds; **PENDING CONVENTION (R8-VBF-05)**: carry move/drop facts so an independent re-check is possible |
| `$const_time` properties | no secret qualification in version 2.0 | **PENDING CONVENTION (R8-VBF-15)** |
| termination | not decidable | resource limits at run time, not verification time |
| equivalence with source | out of scope | conformance testing |
| imported module content | an `IMPI` identity names a module by hash; offline, the verifier cannot see it | rule `V4.05` at load time, when the VRE store supplies the module |

## 4.9 Canonical-level rows

The canonical level adds one family of rows that exist only in version 2, identified by `V2-nn` (the check that runs the row is given). A module that fails one is well formed and safe but not canonical.

| Rule id | Check | Failure |
| :-: | :--- | :--- |
| V2-01 | `ssa` | a dead pure instruction (a pure instruction whose result is unused; division, `load`, `bounds`, `trap.if` and calls are not pure) |
| V2-02 | `opcode` | a general form where a compact form is required: `iconst` for a width of 8, 16, 32 or 64; `load`, `store`, `gep.field`, `gep.elem` where the compact pointee-derived form applies |
| V2-03 | `opcode` | a register form where the immediate form is required: a single-use constant second operand left as `iconst`, a constant first operand of a commutative operation not swapped, a comparison predicate not swapped, `sub.wrap` from a constant 0 instead of `neg.wrap`, a single-use constant `store` value or `ret` value left as `iconst` |
| V2-04 | `cfg` | a fusable `icmp` plus `brif` left unfused |
| V2-05 | `decl` | non-maximal `EXPT` runs |
| V2-06 | `decl` | unsorted keys in a sorted array (`IMPI.used`, `TREQ`, `GRPH` events, profile and line tables) |
| V2-07 | `container` | a section stored with VLZ although the stored size is not smaller than the raw size (the stream-ends-in-`0x00` form is rejected already at the safe level by `V1.13`) |

## 4.10 Unified 64-Bit Framing, UVCF, and `adv-math-calc` Checks (Additive)

The verifier enforces these additive rules (mapping to `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) and the `0x00` 56-bit Error Band of Section 7):

| Area | Rule |
| :--- | :--- |
| **64-Bit Word & MSB Classifier** (`Domain 26` subtype `3`, `N=64`) | Every 64-bit word must decode `[Byte 7 MSB Classifier:8 (bits[63:56]) \| Bytes 6..4 Header:24 (bits[55:32]) \| Bytes 3..0 Payload/IDs:32 (bits[31:0])]`. Reserved MSB classifiers `0x05–0x1F` (`27`) and unallocated `0x25–0x7F` (`91`) are rejected (`opcode`/`features`). `0x01` Fast-Ctrl (3B Ring-0<->3 for `__pipeline__`/`__vetragot__`/`__vctrl__` + 4B bands/wave desc) and `0x80` User IRQs (`R3<->R3` + `0x80->0x01` chaining) require session capability grant (`native`). `0x24` Fixed Constants are bounded to `0x0000–0x00CF`. |
| **UVCF `raw_length` & Wrappers** | For UVCF segments ([`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md), `[Count:32 \| Value:32]` + `K*N` payload for `CNST`/`DATA`, tensors, `INOD`/`ELNK` DAG arrays), `compressed=1`, `encrypted=1`, and `sealed=1` are valid **only** on byte scalar (`N=8`) segments (`container`). When `compressed=1`, `[codec:16][raw_length:64][frame]` is checked so `raw_length` fits policy limits and the `1024×` decompression ratio cap **before** allocating or decompressing. |
| **`SEMH(43)` / `GRAD(42)` & `$piecewise` / `$ppl` DAGs** | `0x84` container words (`$fn`, `$cls`/`$struct`, `$piecewise`, `$pl`/`$ppl`, `$stmac`, `$tensor`/`$poly`) linked to `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` (`0x21`) domain/codomain, differentiability) and `GRAD(42)` / `GRPH(8)` / `INOD(16)` / `ELNK(41)` UVCF DAGs are checked for: (1) valid `D_32` domain/codomain tags; (2) strictly ascending, non-overlapping `$piecewise` breakpoints (`V18.20`/`V18.21`); (3) acyclic `GRPH`/`INOD`/`ELNK` DAGs for `$pl`/`$ppl` and `$stmac` (`V7.10`); (4) matching `GRAD(42)` derivative signatures (`V18.10–V18.15`). |

# 5. Resource Limits

The global limits of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) apply (file size `2^32 - 1`, 64 sections, `raw_size` of one section `2^31 - 1`, total `raw_size` 2 GiB, ratio 1024). Additional limits enforced by `limits` (design defaults, tightened by policy):

| Quantity | Limit |
| :--- | :--- |
| imported modules (`IMPI` entries) | `2^16` |
| entity rows (`ENTY`) | `2^22` |
| used entities per imported module | `2^22` |
| types | `2^22`; nesting depth 64 |
| constants | `2^24` |
| blocks per function | `2^20` |
| values per function | `2^22` |
| instructions per function | `2^22` |
| edge arguments, call arguments, `switch` cases | 65535 |
| dominator passes (irreducible) | 8 |
| names | none in plain VBF (the 255-symbol rule moved to the DCVBF name table) |
| verification time | proportional to size; a policy wall-clock bound may abort with `ERR_INTERP_TIMEOUT` |
| memory during verification | at most a small constant factor of the module size plus per-function tables, bounded by `values` and `blocks` |

Removed limits: names `2^24` and path segments 64. Exceeding a limit is a verification failure, never a crash or an allocation attempt beyond the limit.

# 6. Failure Payload

A failure is reported as one line (shape only, text stable within a release line):

```text
vbf.verify: check=<name> rule=<Vnn.nn|V2-nn> fn=<uid|-> bb=<index|-> insn=<index|-> detail="<text>"
```

| Field | Meaning |
| :--- | :--- |
| `check` | the check name of Section 3 |
| `rule` | the stable rule id of Section 4 |
| `fn` | the **uid of the function entity** (not an index; uids are assigned by the canonical traversal), `-` when not applicable |
| `bb`, `insn` | block index in layout order, instruction index in the block counting the terminator and counting effect forms (`-` when not applicable) |
| `detail` | short text; never contains module bytes beyond a bounded excerpt |

Payload texts are stable within a release line and tests compare them exactly (the VVM practice).

# 7. Mapping to the Error Registry

| Situation | Registry entry | Notes |
| :--- | :--- | :--- |
| verification failure in the VRE or a loader (including a malformed VLZ stream, `V1.13`) | `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) | payload of Section 6 |
| VBF read from the compiler cache or a `.virb`-profile file failed integrity or major check | `ERR_COMP_CACHE_CORRUPT` (`E9227`) | logged at warning level, treated as a miss, rebuild continues (compilation engine Section 16) |
| the VIR obtained from a verified VBF fails the VIR verifier after lowering starts | `ERR_COMP_IR_VERIFY_FAILED` (`E9221`) | an ICE class entry; writes a reproducer bundle |
| target cannot lower the module (feature, variant, specialization, tier, unknown registry number) | `ERR_COMP_UNSUPPORTED_TARGET` (`E9223`) | |
| undefined import at link or lowering (an `IMPI` identity that resolves to no module, or whose ordinal has no export) | `ERR_COMP_LINK_UNDEFINED_SYMBOL` (`E9224`) | a rebuilt dependency has a new `core_hash`, so the importer's identity is stale |
| duplicate export across a link set | `ERR_COMP_LINK_DUPLICATE_SYMBOL` (`E9225`) | |
| relocation range at assembly | `ERR_COMP_RELOC_OVERFLOW` (`E9226`) | |
| capability not granted | `ERR_INTERP_SANDBOX_VIOLATION` (`E9463`) | |
| time or memory budget exceeded during verification | `ERR_INTERP_TIMEOUT` (`E9464`), `ERR_INTERP_MEMORY_LIMIT` (`E9465`) | |
| a DCVBF module fails check 18 `recovery` | a `DcvbfError` member ([`../dcvbf/12-dcvbf-error-enum.md`](../dcvbf/12-dcvbf-error-enum.md), `E7680..E7699`) as the cause of `ERR_INTERP_BYTECODE_VERIFY` | check name `recovery` |
| hash or signature mismatch against the seal manifest | the seal set's `SealError` entries | defined by [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) and its later files, not here |
| Unified 64-bit `0x00` 56-bit Error Band (`err.vrg`) | `[0x00:8 \| ns:24 \| local:32]` (`ns` `0..16777215`) | 64-bit word encoding for all registry entries above (`E9467`, `E9221..E9227`, `E9463..E9465`, `E7680..E7699`, `E1-1000..E1-1139`) |

The row "a producer cannot express a name in the alphabet" of version 1 is gone: a module has no names. Process exit statuses follow the unified CLI table ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 1.2): `1` for compile-class failures; `8` for signature or registry failures; `6` is reserved for checkpoint integrity and is **not** used for VBF; the VM-tool statuses `65` (verifier rejection) and `67` (load failure) are the closest precedents and are reused only by a `vbf`-aware VVM tool, **PENDING CONVENTION (R8-VBF-22)**.

# 8. Relation to the VVM Verifier

The VVM verifier checks a **runnable** image whose registers, frames and typestate are fixed; the VBF verifier checks a **portable** module whose registers are virtual and whose types are explicit. They share the structure (ordered checks, first failure wins, payload with check, function and position, exact texts) and the registry entry `ERR_INTERP_BYTECODE_VERIFY`, so tooling that handles one handles the other. A `.vmar` produced by the VM lowering is verified **again** by the VVM verifier at load; VBF verification does not replace it.

# 9. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`6-operation-set.md`](6-operation-set.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) · [`21-security-considerations.md`](21-security-considerations.md) · [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) · [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) · [`../../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
