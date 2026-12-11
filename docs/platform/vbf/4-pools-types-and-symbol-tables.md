# VBF POOLS, TYPE TABLE, ENTITY AND IMPORT TABLES

- **NOTE**: This file defines the content of the declaration sections of VBF 2.0: `META`, `IMPI` (the import identity table), `TYPS` (type table), `CNST` (constant pool), `DATA` (data blobs), `ENTY` (the entity table), `EXPT` (export runs) and `GRPH` (state-machine and pipeline rows), and the **uid** that identifies every entity. Function bodies (`FLOW`) are in [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md); the operations in [`6-operation-set.md`](6-operation-set.md). Encodings are those of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4. Status: **DESIGN**.
- **NOTE (no names)**: plain VBF stores **no names**: there is no name pool (`NAMS` is removed), no module name, no export or import name, no struct or union name. Entities are identified by uids; names exist only in DCVBF, keyed by uid (Section 3).
- **NOTE (ids)**: type, constant and blob ids are the position in their table (0-based) and are `ULEB`. An **entity id is a uid**: the position of the entity in the canonical enumeration of Section 7. Ids are **assigned** by the canonical order of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3; the producer never chooses them.
- **NOTE (validation)**: each rule below names the check of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) that enforces it (check `names` of the first draft is replaced by check `ident`).
- **NOTE (labels)**: ESTIMATE, MEASURED and COMPUTED have the meaning stated in [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md); normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 2 and 4.

## Table of Contents

1. [Section Order and Dependencies](#1-section-order-and-dependencies)
2. [META](#2-meta)
3. [No Names in Plain VBF (the Validated Symbol Set)](#3-no-names-in-plain-vbf-the-validated-symbol-set)
4. [TYPS: The Type Table](#4-typs-the-type-table)
5. [CNST: The Constant Pool](#5-cnst-the-constant-pool)
6. [DATA: Data Blobs](#6-data-data-blobs)
7. [The uid, Entity Kinds and uid Assignment](#7-the-uid-entity-kinds-and-uid-assignment)
8. [IMPI: The Import Identity Table](#8-impi-the-import-identity-table)
9. [ENTY: The Entity Table](#9-enty-the-entity-table)
10. [EXPT: Exports](#10-expt-exports)
11. [GRPH: State-Machine and Pipeline Rows](#11-grph-state-machine-and-pipeline-rows)
12. [Closed World, Linking and Plugins](#12-closed-world-linking-and-plugins)
13. [Name Erasure Summary](#13-name-erasure-summary)
14. [UVCF Bulk Pools, 0x84 Containers & Analytical Signatures](#14-uvcf-bulk-pools-0x84-containers--analytical-signatures)
15. [Cross-Links](#15-cross-links)

---

# 1. Section Order and Dependencies

```text
META
IMPI            <- references nothing (identities are hashes or native namespace ids)
TYPS            <- references TYPS (earlier ids; forward ids only as pointee)
DATA            <- no references
CNST            <- references TYPS, DATA, CNST (earlier)
ENTY            <- references IMPI (row count), TYPS, CNST
EXPT            <- references ENTY (local uids)
GRPH            <- references ENTY (function uids)
TREQ            <- references ENTY (variant set uids), registry numbers
FLOW            <- references everything above (entity uids, types, constants)
```

A reference to a missing table (for example a type id when `TYPS` is absent) is a `decl` failure. Parsing order is the order of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 9.

# 2. META

One record, no count. **The module has no name.**

| Order | Field | Encoding | Rule |
| :-: | :--- | :--- | :--- |
| 1 | `ver_major`, `ver_minor`, `ver_patch` | three `ULEB` | module version (semantic version of the library, not the VBF version) |
| 2 | `pof` | `u8` | bits 0 to 1 profile (`0` `$dev`, `1` `$release`, `2` `$bootstrap`, `3` `$baremetal`: the values of the CLI `--profile`, [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 1.1); bits 2 to 4 optimization level already applied (`0` to `3`, `4` size, `5` minimal size; `0` means "no pass beyond the front end's constant folding"); bits 5 to 6 endian (`0` little, `1` big, `2` not specialized, erased); bit 7 zero |
| 3 | `ptr_width` | `ULEB` | `0` erased; otherwise the assumed pointer width in bits (32, 64, 128, 256) |
| 4 | `lang` | `ULEB` | source language level (`$lang`); `0` not declared (recorded, one byte) |
| 5 | `entry` | `ULEB` | `0` none (`LIBRARY` flag set), otherwise the **uid** of the entry function plus one |

Rules:

1. `ptr_width` non-zero, or endian not equal to `2`, requires feature `SPEC` (and `SPEC` set requires at least one of them); the reason is a type or constant that cannot stay target-erased ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 8). Lowering for a target that disagrees is refused with `ERR_COMP_UNSUPPORTED_TARGET`. Endian values above 2 are rejected.
2. The profile fixes the meaning of arithmetic modes already resolved in the bodies (`$dev` modules use trapping forms where `$release` modules use wrapping forms); it is informational for tools and part of the core hash.
3. `entry` names a local function entity (kind `FUNC`, Section 7.2) whose type has at most the entry parameters of the VRE launcher ([`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md) Section 7); it must not be a variant set (`V7.07`). The `LIBRARY` flag equals "`entry` is 0" (`V7.08`).
4. There is **no producer string, no timestamp, no path and no name**; two compilers that produce the same logical module produce the same bytes (Section 9 of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)).

Example (COMPUTED): `convert.vtra` has version 0.0.0, profile `$release`, opt 0, endian erased, pointer width erased, `lang` 0, entry none: `pof = 1 + (0 << 2) + (2 << 5) = 0x41`; the payload is `00 00 00 41 00 01 00` (7 bytes; the `01` is `lang`). `demo_sum` (opt 1, no `$lang`, library): `00 00 00 45 00 00 00`.

# 3. No Names in Plain VBF (the Validated Symbol Set)

**Decision.** The name pool `NAMS`, the debug name section `DBGN`, the module name in `META`, export and import names, struct and union names, target predicate names and vendor section names are **all removed** from VBF. A name is never stored in the core, never stored in a debug section and never used as a key. The source of truth for names is DCVBF: one name table keyed by uid, stored once, plus its text in the recovery text streams ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)).

| Item that had a name in the first draft | Version 2 |
| :--- | :--- |
| module | no name; identity is `core_hash` plus the import closure |
| exported function or global | an exported uid (Section 10); no name |
| imported symbol | an ordinal in the imported module's export list (Section 8); no name |
| struct, union | no name; `NOMINAL` bit when nominal identity must survive (Section 4.1) |
| target predicate key and feature | a registry number ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6) |
| vendor section | a `u32` vendor id (**PENDING CONVENTION (R14-VBF2-12)**) |
| debug names of values, blocks, fields | DCVBF name table keyed by uid |

**The 6-bit alphabet is not a storage form.** The first draft packed identifiers into a 6-bit stream. Version 2 has no such stream. What remains is the **validated symbol set**, a rule of DCVBF only: a name is `[A-Za-z0-9_]+`, its first symbol is not a digit, it has at most 255 bytes, and it is stored as one byte per character (the codec's literal model learns the 63 used symbols; no bit packing). `NUL` terminates a string in the DCVBF text stream. The Vetra language follows strict snake case ([`naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md): identifier grammar `[A-Za-z_][A-Za-z0-9_]*`, limit 255 symbols = `E0817`); type names are snake case and `SCREAMING_SNAKE_CASE` stays legal for constants; this set neither redefines nor enforces any casing. The rule, its checks and the DCVBF table are in [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md) and [`../dcvbf/3-inventory-of-recovered-information.md`](../dcvbf/3-inventory-of-recovered-information.md).

A producer that meets a source identifier outside the symbol set cannot emit DCVBF recovery text for it; plain VBF is not affected because it holds no identifier. The open mangling convention for monomorphized instance names (**R8-VBF-17**) and the casing categories (**R8-VBF-16**, tracked as R11-NAME-01 to R11-NAME-03) concern DCVBF names only and are recorded in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md).

**Run-time type information.** The compilation engine derives the canonical `$typeid` hash from a type name ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.3). With no struct or union name in plain VBF, a program that keeps run-time type information carries that hash as ordinary constant data produced by the front end (an 8-byte constant in `CNST`); the mechanism is decided in [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 7, and its engine-side consequence is **PENDING CONVENTION (R14-VBF2-17)**.

# 4. TYPS: The Type Table

Payload: `count` (`ULEB`), then `count` entries. An entry is a one-byte tag followed by tag-specific fields. Types are structurally unique (no two entries are equal) except `NOMINAL` structs (Section 4.1).

| Tag | Name | Fields | Meaning |
| :-: | :--- | :--- | :--- |
| `01` | `int` | `width` `ULEB` (1 to 16384) | integer of `width` bits; no signedness (operations carry it); width above 128 needs `WIDEINT`; `i1` is width 1 |
| `02` | `float` | `kind` `u8`: `0` f16, `1` bf16, `2` f32, `3` f64, `4` f80, `5` f128 | IEEE binary formats (and bf16); `4`, `5` need `FLOATX`; values 6 and above are reserved (micro-floats and floats above 128 bits are lowered by the front end) |
| `03` | `ptr` | `pointee` `ULEB` type id, `tier` `u8` (0 to 5) | pointer to `pointee` in `$vmem` tier `tier`; tiers 1 to 5 need `VMEM`; the width of a pointer is **not** stated |
| `04` | `vec` | `elem` `ULEB`, `lanes` `ULEB` | fixed-length vector; `elem` is `i8`, `i16`, `i32`, `i64`, `f32` or `f64`, `lanes` a power of two of at least 2, total size 8 to 64 bytes (rule `V5.10`); needs `VECTOR`; see [`27-atomic-and-vector-operations.md`](27-atomic-and-vector-operations.md) |
| `05` | `svec` | `elem` `ULEB`, `min_lanes` `ULEB` (at least 1) | scalable vector: a multiple of `min_lanes` lanes chosen by the target; needs `SVEC` |
| `06` | `array` | `elem` `ULEB`, `count` `ULEB` | array of `count` elements |
| `07` | `struct` | `layout` `u8`, `align` `ULEB`, `nfields` `ULEB`, `nfields` field type ids | record **without a name**; see Section 4.1 |
| `08` | `handle` | `elem` `ULEB` | execution handle of a `$handle[T]`; needs `ASYNC` |
| `09` | `void` | none | no value |
| `0A` | `never` | none | type of a call that does not return |
| `0B` | `fn` | `nparams` `ULEB`, `nparams` type ids, `ret` `ULEB` | function type; one result (`void` for none); aggregate results use a struct |
| `0C` | `fnvar` | as `fn` | function type with trailing variadic arguments (C ABI only) |
| `0D` | `union` | `align` `ULEB`, `nfields` `ULEB`, field type ids | `@repr(C)` union without a name: all fields at offset 0 |
| `0E` | `intptr` | none | pointer-sized integer (target width); the type of `layout.size`, `layout.align`, `layout.offset`, `ptrtoint` and of `iconst.ptr`; `zext`, `sext` and `trunc` between `iN` and `intptr` are legal ([`6-operation-set.md`](6-operation-set.md)) |

Changes against the first draft: `struct` loses its optional `name` path (`07 layout align nfields fields`), `union` loses its name (`0D align nfields fields`), bit 7 of the struct `layout` byte is `NOMINAL`, layout code `4` is the split array layout of `@repr(soa)`, and float kinds above 5 are reserved.

## 4.1 Struct layout (abstract) and nominal identity

The low bits of `layout` select the layout rule; **bit 7 is `NOMINAL`**, so the byte is `layout` or `0x80 | layout`.

| `layout` | Meaning | Source |
| :-: | :--- | :--- |
| 0 | `@repr(auto)`: fields in declaration order for source semantics; lowering orders them by **descending alignment, ties by declaration order** | **PENDING CONVENTION (R8-VBF-07)**: the conventions say the compiler MAY reorder to minimise padding and "the layout is not a stable ABI" ([`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section on layout); VBF needs one deterministic rule, which this proposes |
| 1 | `@repr(C)`: declaration order, C padding rules of the active ABI | conventions |
| 2 | `@repr(packed)`: alignment capped at 1 | conventions |
| 3 | `@repr(transparent)`: exactly one field; size, alignment, ABI of the field | conventions (newtype layout, [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md)) |
| 4 | `@repr(soa)`: the value is declaration order like layout 1, but an **array** of the type is stored by column (`inheritance-and-composition.md` Section 8.3); valid only where the field sizes tile the value exactly | conventions |
| bit 7 | `NOMINAL` | the entry is never merged with a structurally equal entry; equality of `NOMINAL` types is by id; default off |

`align` is the explicit `@align(N)` value (`0` means natural alignment, otherwise a power of two). No offset, size or padding is stored anywhere ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 4).

**Merge rule.** Structural uniqueness merges nominally distinct types with equal structure (for example the two `convert.vtra` structs `CStrtol` and `CStrtoul`, or `LDivT` and `LLDivT`); the nominal identity is a DCVBF fact (type nodes of `RAST`). A producer that needs distinct types sets `NOMINAL`. Cost if used for the five nominal structs of `convert.vtra`: six more type entries, about 40 bytes (ESTIMATE; the first draft measured 66 bytes with names kept).

**`i1` in memory.** A value of type `i1` occupies one byte in memory: a store writes `0` or `1`, a load yields `byte != 0`.

## 4.2 Type table rules

| Rule | Check |
| :--- | :--- |
| every type id is below `count`; a field or element id refers to an **earlier** entry, except the `pointee` of a `ptr`, which may refer to any entry (this is the only way a recursive type is expressed) | `types` |
| a struct, union or array that contains itself **by value** (directly or through other by-value fields) is rejected | `types` |
| `ptr` tier is 0 to 5; no seventh tier exists ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.5) | `types` |
| `int` width 1 to 16384; `vec` and `svec` element is an `int` or `float` type; `fn` parameters are not `void` or `never` | `types` |
| `float` kind is 0 to 5 | `types` |
| `fn` result may be `void` or `never`; a `never`-returning function must never reach `ret` (see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)) | `types`, `cfg` |
| a type used but whose feature bit is not declared is rejected | `features` |
| nesting depth at most 64 | `types` |
| entries are pairwise distinct, `NOMINAL` structs excepted (canonical) | `types` (canonical) |
| entries follow the post-order of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3.2 (canonical) | `types` (canonical) |
| tier aliases (`$tier1_hbm`, ...) never appear; they were resolved to `tier0`..`tier5` before VIR construction | n/a (compiler) |

Enumerations, `Option`, `Result`, closures and state-machine states have no type tag: the front end has lowered them to integers, structs and pointers before MIR (`$stmac` states are individual `$struct` types by the state-struct invariant, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.3).

Size (MEASURED by the prototype toolchain): the `convert.vtra` type table has 23 entries and 112 bytes in version 2 (116 bytes in the first draft, which stored struct names).

# 5. CNST: The Constant Pool

The pool holds constants that are **not** cheap to repeat inline: aggregates and data addresses. Scalar integer and float constants used by instructions are written inline (`iconst`, `iconst.8` to `iconst.64`, `iconst.ptr`, `fconst`, [`6-operation-set.md`](6-operation-set.md) Section 3). The pool is unchanged by version 2. Payload: `count` then entries; an entry is a kind byte plus fields.

| Kind | Name | Fields | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `int` | `type` `ULEB`, `value` `SLEB` | integer of at most 64 bits (element of an aggregate) |
| 1 | `float` | `type` `ULEB`, bytes (2, 2, 4, 8, 10 or 16 by float kind) | float bit pattern, little-endian |
| 2 | `dataaddr` | `blob` `ULEB`, `offset` `ULEB` | address of byte `offset` of a data blob; type is `ptr` to `int` 8 in tier 2 |
| 3 | `zero` | `type` `ULEB` | all-zero value of any type |
| 4 | `aggregate` | `type` `ULEB`, `n` `ULEB`, `n` constant indices | struct, array, vector or union constant; each index refers to an **earlier** entry |
| 5 | `wideint` | `type` `ULEB`, `nbytes` `ULEB`, bytes | integer wider than 64 bits, two's complement, little-endian, minimal length (no redundant sign bytes) |
| 6 | `bytes` | `type` `ULEB`, `blob` `ULEB` | an array of `int` 8 whose leading bytes are the bytes of the data blob and whose remaining bytes are zero; the blob is at most as long as the array (the initial contents of a global that is larger than its initialized prefix) |

| Rule | Check |
| :--- | :--- |
| every referenced type, blob and constant id is in range; aggregate elements are earlier entries (the pool is a DAG in index order) | `consts` |
| the element count and element types match the aggregate type; a union constant has exactly one element | `consts` |
| `float` byte length matches the type; no NaN canonicalization is applied (the payload bits are the value) | `consts` |
| `dataaddr` offset is at most the blob size (one past the end is allowed) | `consts` |
| a `bytes` constant has an array type of `int` 8 elements, an existing blob, and a blob not longer than the array | `consts` |
| entries are pairwise distinct (canonical) | `consts` (canonical) |

Floating-point NaN payloads are preserved bit for bit; a back end that cannot preserve a payload must refuse, not alter ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 6).

**Implemented subset (`vetra/platform/vbf/pools`).** `CNST` kinds `int`, `float` (kinds `f16`, `bf16`, `f32`, `f64`), `dataaddr`, `zero` and `aggregate` (struct and array); the type of a `dataaddr` is derived (`ptr` to `i8`, tier 2) and is not a pool row. `wideint`, vectors and unions are refused (`V6.01`). The capacities are 512 constants, 2048 aggregate elements, 256 blobs and 16384 blob bytes. `gaddr` has the type `ptr<T, tier 0>` of the global value type `T`. Rules `V6.01` to `V6.10`: [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md). Types named only by constants follow the bodies in the canonical type order (constant types in pool order after the last function body).

# 6. DATA: Data Blobs

Payload: `count` then entries (the `RELOC` flag and the relocation list are the only change of version 2 to this section):

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `flags` | `u8` | bit 0 `TEXT` (UTF-8 text; the lowering appends a NUL byte), bit 1 `RELOC` (a relocation list follows the bytes), bits 2 to 7 zero |
| `align_log2` | `u8` | 0 to 12 |
| `size` | `ULEB` | byte count |
| `bytes` | `bytes(size)` | content |
| `nreloc` | `ULEB` | only with `RELOC`: number of relocations, 1 to `size / 8` |
| relocations | `nreloc` entries | each `gap` `ULEB` (distance from the end of the previous 8 byte slot, the first from byte 0), `target` `u8` (0 data address, 1 function address), then for target 0 `blob` `ULEB` and `offset` `ULEB`, for target 1 the function `uid` `ULEB` |

| Rule | Check |
| :--- | :--- |
| a `TEXT` blob is valid UTF-8 and contains no NUL byte | `data` |
| a relocation slot lies inside its blob and slots do not overlap; the target blob exists and its offset is at most its size; a function target is a function row (local or imported); in canonical form the eight bytes of every slot are zero in the file (the address is written when the module is laid out) | `data` |
| blobs are pairwise distinct (canonical: duplicates are merged) | `data` (canonical) |
| a blob is **opaque bytes**: a multi-byte value stored in a blob is read in the byte order of the target, so a writer that reads a blob with a multi-byte load must set the `META` endian (feature `SPEC`); a verifier cannot detect this misuse | **PENDING CONVENTION (R8-VBF-08)**: typed tables should be expressed as aggregate constants (Section 5); a typed-blob form is not defined |

Mutable initialized data is a global (Section 9) whose initializer is a constant; a blob is always read-only. **Addresses inside data** (the tables of a class, tables of strings) are expressed with the `RELOC` flag of the blob: the slots are filled with the address of a function entity or of a place in a blob when the module is laid out, so such a table stays static, read-only data with no start-up code (decision of the owner, 2026-11-30, closing the question of Section 6). String literal contents are program data and stay in blobs.

# 7. The uid, Entity Kinds and uid Assignment

## 7.1 The uid: 32 bits, with 64 bits only on overflow

| Item | Rule |
| :--- | :--- |
| definition | a **uid** is the position of a thing in the canonical enumeration of Section 7.3; it is a counter value, so two things never share a uid inside one link closure |
| width | 32 bits normally. The logical uid is `upper:lower` (two `u32`); the **upper 32 bits are present only when the enumeration exceeds `2^32 - 1` things**; the upper part is **not** a scope or module id |
| encoding | wherever a uid is stored it is a canonical `ULEB` of the 64-bit value `(upper << 32) \| lower`; a uid below `2^32` is at most 5 bytes and has no upper part, a uid from `2^32` on carries the upper part automatically in the higher `ULEB` groups (at most 10 bytes). Deltas of sparse tables (`uid_delta`) are `ULEB` as well, so a delta is small in either case |
| declaration | required feature `UID64` is set **iff** the total enumeration count of Section 7.2 (computed from the decoded core) is at least `2^32`; a 32-bit reader refuses such a module before parsing; a module without `UID64` whose `ULEB` uid exceeds `0xFFFFFFFF` is rejected |
| in plain VBF | plain VBF stores uids only for entities (call, address, export, entry, variant set, graph rows); entity counts are at most `2^22`, so `UID64` can only be needed by DCVBF name keys for modules with more than `2^32` enumerated things (the values and blocks of all functions) |

## 7.2 The entity kind (VBF-owned, 4 bits)

The first design asked for a construct id per row. **Plain VBF has no 16-bit construct code**: each entity row carries a 4-bit **entity kind** from a small VBF-owned space; the 16-bit source construct codes (the construct registry, Appendix A and Part III of `vetra-types-and-constructs.md`) are used by DCVBF only (the node kinds of `RAST`).

| Argument | Evidence |
| :--- | :--- |
| VBF is a lowered IR | many source constructs lower to one IR entity: `$fn`, methods, lambdas, closures and `$stmac` state handlers all become a function; `$const`, `$static`, `$rodata` become a global or a constant; `$struct`, `$enum`, `$class` become `TYPS` entries; the source construct is not recoverable from the core, which is the intellectual-property goal of the lowered-IR choice |
| size | a 16-bit code costs 2 bytes per row; the entity kind plus the `KEEP` and `EXT` flags cost no extra byte (one byte `b0` carries all three): 22 rows save 44 bytes (ESTIMATE) |
| stability | the construct code space is a target inventory that grows; an IR table must not change with it |

Entity kinds (`b0 & 0x0F`):

| Value | Name | Local | Meaning |
| :-: | :--- | :-: | :--- |
| 0 | `FUNC` | yes | a function with a body in `FLOW` |
| 1 | `GLOBAL` | yes | a global variable |
| 2 | `VARSET` | yes | a variant set (function or global; `TREQ` lists the alternatives) |
| 3 to 7 | reserved local | | refused (**PENDING CONVENTION (R14-VBF2-16)**) |
| 8 | `IMP_FUNC` | no (import) | imported function |
| 9 | `IMP_DATA` | no | imported data object |
| 10 | `IMP_NATIVE` | no | imported native service |
| 11 to 15 | reserved import | | refused |

The DCVBF **uid space** (used only to key DCVBF tables) enumerates, in this order and in contiguous ranges: entities `[0, E)` (imports first); types `[E, E + T)` (uid = `E` plus the type id); struct and union fields `[E + T, E + T + F)` in `TYPS` order; then, for each function entity in uid order, its values (`nvals` of them, value number = position) followed by its blocks (`nblocks` of them); then residue and source-only items. `nvals` and `nblocks` come from the decoded `FLOW`, so the enumeration is reproducible from the core alone ([`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md)).

## 7.3 How uids are assigned (canonical traversal)

The writer decides the set of live entities, then numbers them in this order. The result depends only on the logical module and on its import set, never on the order in which the compiler created things.

| Step | Rule |
| :-: | :--- |
| 1 | **imports first**: modules in `IMPI` order (sorted, Section 8); inside a module the used entities in ascending ordinal; the imported entity rows are the uids `0 .. I-1` |
| 2 | **roots**: the local entities that are roots (the entry function if `META.entry` is not 0, every exported entity, every entity with the `KEEP` flag) take the next `\|R\|` uids, `I .. I+\|R\|-1`, in the producer's root order (the source declaration order of the exports and the entry; this order is a producer choice that is part of the module, like instruction order in [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 5; the canonical check validates **membership** of the root block, not the order inside it: **PENDING CONVENTION (R14-VBF2-01)**) |
| 3 | **discovery**: scan the function entities in ascending uid order; each body in layout order, instruction by instruction, operands left to right; every local entity reference not yet numbered (`call`, `tailcall`, `invoke`, `faddr`, `gaddr`, `async.spawn`, `routine.spawn`, and for a variant set each alternative in listed order at the moment the set is numbered) takes the next uid. Global rows are discovered the same way; they have no body to scan |
| 4 | an entity that is neither imported, nor a root, nor discovered is **dead** and is not present |
| 5 | types, constants and data blobs follow the post-order of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3 |

Reproducibility test: run the traversal on the decoded module; the numbering must equal the stored order (checks `V4.07` and `V7.09`). Example (MEASURED by the prototype toolchain; the export set follows **PENDING CONVENTION (R14-VBF2-18)**, [`18-worked-example.md`](18-worked-example.md) Section 8.2): in `convert.vtra` the 19 exports (`c_strtoll` ... `c_ldiv`, in source order) are uids `0 .. 18`; no import row exists (the `status` dependency is a dependency-only entry with no rows); the helpers are discovered: `clib_strto_scan` 19, `clib_tdiv` 20, `clib_digit_value` 21. Function ids are no longer alphabetical because no name exists to sort by.

# 8. IMPI: The Import Identity Table

`IMPI` (kind 2) records **which modules the uids were assigned against** and **which exports of each are used**, so a loader can reproduce the assignment and the verifier can detect a changed import.

| Part | Encoding | Rule |
| :--- | :--- | :--- |
| `nmod` | `ULEB` | number of entries; at most `2^16` |
| entries | `nmod` entries | sorted by `(NATIVE, identity)` ascending, `identity` compared as bytes (memcmp); unique |

Entry:

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `mflags` | `u8` | bit 0 `NATIVE` (a host native table, not a module); bit 1 `DEP_ONLY` (compile-time dependency only: constants or types were folded; `nused` is 0 and no entity row exists); bits 2 to 7 zero |
| `identity` | `bytes(32)` or `bytes(4)` | for a module: **the imported module's `core_hash`**; for `NATIVE`: a `u32` little-endian native namespace id (registry **PENDING CONVENTION (R14-VBF2-09)**) |
| `nused` | `ULEB` | number of used entities; zero only with `DEP_ONLY` |
| `used` | `nused` `ULEB` | ascending: the first is the ordinal, each next is `ordinal - previous - 1` |

**Ordinal.** For a module, the ordinal of an exported entity is its index in the imported module's own export list, taken in ascending uid (the expanded runs of its `EXPT`). Only exported entities can be imported. For a `NATIVE` entry the ordinal is the native service id.

**Assignment reproduced by the loader.** The loader walks `IMPI` in order; for entry `j` with `used = [o_0, o_1, ...]` it resolves `identity` to the imported module (by `core_hash`, in the VRE module store), looks up the exported uid of each `o_k`, and gives the importing module's import row `base_j + k` (`base_j` is the sum of `nused` of the earlier entries) that entity. It then checks that the kind and the structural type of the row equal the imported entity's declared kind and type (`V4.05`). A missing module is `ERR_COMP_LINK_UNDEFINED_SYMBOL`; a module with a different `core_hash` is a different module, so a rebuilt dependency makes the importer's identity stale (Section 12).

**Dead-import elimination rule (canonical).**

1. An `IMPI` entry exists if and only if at least one of its entities is referenced by the code (a `call`, `faddr`, `gaddr` or a `TREQ` alternative) or it is `DEP_ONLY`.
2. Every used ordinal is referenced at least once.
3. Used ordinals are ordered by ordinal, not by first use (so adding a use elsewhere never renumbers the others).
4. An imported entity is never re-exported.

**Compile-time dependencies.** A module whose constants or struct types were folded from a source module records that module as a `DEP_ONLY` entry. The cost for `convert.vtra` is 35 bytes (MEASURED by the prototype toolchain: `nmod` 1, `mflags` 1, identity 32, `nused` 1). The identity is a placeholder until the imported source (`status.vtra`) has its own version 2 module: **PENDING CONVENTION (R14-VBF2-04)**; the encoder prints the stand-in it used and flags it.

Encoding examples (COMPUTED by hand): one dependency-only module with identity `H` (32 bytes) is `01 02 H 00` (`nmod 1`, `mflags 0x02`, `H`, `nused 0`) = 35 bytes. One module with identity `H` and used ordinals 0, 1, 5 is `01 00 H 03 00 00 03` (`nmod 1`, `mflags 0`, `H`, `nused 3`, ordinal 0, delta 0 for 1, delta `5 - 1 - 1 = 3` for 5).

| Rule | Check |
| :--- | :--- |
| `IMPI` sorted and unique | `ident` (`V4.01`) |
| `nused` zero only with `DEP_ONLY` | `ident` (`V4.02`) |
| used ordinals ascending, delta well formed | `ident` (`V4.03`) |
| `NATIVE` entries use 4-byte identities | `ident` (`V4.04`) |
| resolved imported entities agree with the row kind and type (needs the imported module; skippable offline) | `ident` (`V4.05`) |
| every used import is referenced and no unused one is present | `ident` (`V4.06`) |
| the uid numbering equals the canonical traversal of Section 7.3 | `ident` (`V4.07`) |

# 9. ENTY: The Entity Table

| Part | Encoding |
| :--- | :--- |
| `count` | `ULEB`: rows `E = I + L` (imports plus locals); the import rows must equal `sum(nused of IMPI)` |
| rows | `count` rows in uid order; **the uid is the row index and is not stored** |

Row:

| Field | Encoding | Rule |
| :--- | :--- | :--- |
| `b0` | `u8` | bits 0 to 3 entity kind (Section 7.2); bit 4 `KEEP` (a root that is not exported and keeps the entity alive without entering the interface hash); bit 5 `EXT` (an `ext` word follows the type); bits 6 and 7 zero |
| `type` | `ULEB` | `TYPS` id: a `fn` type for functions, imported functions and natives; the value type for globals and imported data |
| `cap` | `u8` | present only for `IMP_NATIVE`: the capability class (below) |
| `ext` | `ULEB` | present if and only if `EXT`; Section 9.1 |
| global extras | | present only for `GLOBAL` rows whose `ext` has `HAS_ALIGN` and/or `HAS_INIT`: `align` `ULEB` first (`0` natural, otherwise a power of two), then `init` `ULEB` (a `CNST` index) |

Rows `0 .. I-1` must have entity kind 8 to 10; rows `I ..` kind 0 to 2. The local `FUNC` rows, in uid order, are exactly the bodies of `FLOW`, in that order.

Capability classes use the numbers of the VVM class table ([`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md) Section 4.1): `1` files, `2` memory, `3` exit; the design classes (network, process, foreign, environment) get numbers when **R6-VVM-07** assigns them: **PENDING CONVENTION (R8-VBF-09)**.

## 9.1 The `ext` word

| Entity kind | Bits |
| :--- | :--- |
| `FUNC`, `IMP_FUNC`, `IMP_NATIVE` | 0 `WEAK`, 1 `ABI_C` (C calling convention, `$extern: "C"`), 2 `COLD`, 3 `NORETURN`, 4 `PURE`, 5 `INLINE_ALWAYS`, 6 `INLINE_NEVER`, 7 `KERNEL` (reserved, **PENDING CONVENTION (R8-VBF-10)**, tracked as R14-VBF2-13) |
| `GLOBAL`, `IMP_DATA` | 0 `MUTABLE`, 1 `THREAD_LOCAL`, 2 `WEAK`, 3 `READONLY`, 4 `ZEROINIT`, 5 `HAS_ALIGN`, 6 `HAS_INIT` |
| `VARSET` | none (`ext` must be absent) |

The `VARIANT_SET` flag of the first draft is replaced by entity kind 2. The `PINNED` import flag is gone: every import is pinned by the `core_hash` identity of its `IMPI` entry.

| Rule | Check |
| :--- | :--- |
| counts equal `sum(nused)` plus the local rows | `decl` (`V7.01`) |
| import rows have kind 8 to 10, local rows 0 to 2 | `decl` (`V7.02`) |
| `EXT` is set if and only if `ext` is not 0; the `ext` bits are legal for the kind | `decl` (`V7.03`) |
| `KEEP` only on a local row that is not exported and not the entry (an exported entity needs no `KEEP`) | `decl` (`V7.04`) |
| `type` is a `fn` type for function, import-function and native rows (`fnvar` only with `ABI_C`); a global's type is not `void`, `never` or `fn` | `decl` |
| `MUTABLE` and `READONLY` are exclusive; `ZEROINIT` requires no `init`; a non-`ZEROINIT` global without `init` and not `MUTABLE` is rejected | `decl` |
| the initializer constant's type equals the global's type | `consts` |
| `NORETURN` requires the result type to be `never` or the body to end without `ret` (checked by `cfg`) | `decl` |
| `INLINE_ALWAYS` and `INLINE_NEVER` are exclusive | `decl` |
| `PURE` functions contain no store, atomic, call to a non-`PURE` function, `async.*`, `vmem.*`, `bounds` or `trap.if` operation | `effects` |
| a native's capability class is a defined class; the session must grant it | `native` |
| local `FUNC` count equals the number of bodies in `FLOW` | `decl` (`V7.09`) |

A global is addressed with `gaddr`; an entity of any kind is addressed by its uid. Run-time initialization code is ordinary functions called by the entry function (the module initializer convention is **R6-VVM-12**, [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 9). Attribute spellings in the compilation engine (`@pure`, `@used`, `@hot`, `@no_mono`) are themselves **PENDING CONVENTION (R2-B4-17)**; VBF stores the semantic effect (`PURE`, `COLD`), never the source attribute.

Row examples (COMPUTED): a plain exported function of type 1: `00 01`. A function with `PURE` of type 3: `20 03 10` (`b0 = 0x20`, type 3, `ext = 0x10`). A global of type 2, mutable, with alignment 8 and initial constant 5: `21 02 61 08 05` (`ext = MUTABLE + HAS_ALIGN + HAS_INIT = 1 + 32 + 64 = 0x61`). An imported function of type 4: `08 04`. A `KEEP` helper function of type 1: `10 01`. The `demo_sum` table is `01 00 01` (one row, a function of type 1). The `convert.vtra` table is 22 rows of 2 bytes plus the count, 45 bytes (ESTIMATE: 19 exported rows, 3 helper rows, none `KEEP`, none `EXT`).

# 10. EXPT: Exports

Exports are a **sorted list of local uids stored as runs**. They carry **no name**.

| Part | Encoding |
| :--- | :--- |
| `nruns` | `ULEB` |
| runs | each `gap` `ULEB`, `len` `ULEB` (at least 1) |

The exported uids are the union of the runs, in ascending order. The first run's `gap` counts from `I` (the first local uid); every next `gap` counts from the end of the previous run, so `gap >= 1` for every run after the first: runs are **maximal** (canonical). Every exported uid is a local `FUNC`, `GLOBAL` or `VARSET`; an exported entity is not a function that is only a variant alternative (exporting the variant set uid is allowed). `META.entry` is a uid plus one or 0.

| Rule | Check |
| :--- | :--- |
| runs ascending, maximal, local and in range | `decl` (`V7.06`) |
| roots are exactly the first `\|R\|` local uids: the entry, the exported uids and the `KEEP` rows | `decl` (`V7.05`) |
| non-maximal runs (canonical) | `decl` (canonical, `V2-05`) |

An exported entity's *interface* is its uid kind plus the canonical structure of its type; the module's `interface_hash` is computed from exactly these ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5). Examples (COMPUTED): `convert.vtra` exports 19 entities at uids `0 .. 18` with `I = 0`: `01 00 13` (3 bytes, against 89 bytes with names in the first draft). `demo_sum`: `01 00 01`.

# 11. GRPH: State-Machine and Pipeline Rows

Only state-machine and pipeline rows carry explicit previous and next links; instructions in `FLOW` never carry links. `GRPH` (kind 8, feature `GRAPH`) holds them.

| Part | Encoding |
| :--- | :--- |
| `ngraphs` | `ULEB`; the graph index is the position |
| graph | `gkind` `u8` (`0` state machine, `1` pipeline), `nnodes` `ULEB`, then `nnodes` nodes |
| node | `fn` `ULEB` (uid of the local `FUNC` that implements the state or stage), `prev` `ULEB` (node index plus one, 0 none), `next` `ULEB` (node index plus one, 0 none), `nedges` `ULEB`, then `nedges` edges |
| edge | `event` `ULEB`, `target` `ULEB` (node index) |

Rules (`V7.10`): `prev` and `next` agree (`next` of node `a` is `b` implies `prev` of `b` is `a`); a pipeline has `nedges` 0 for every node and exactly one chain; a state machine's edges are sorted by `event` ascending and events are unique per node; every `fn` is a local `FUNC`. `stmac.step` has the template `u v v` (graph index, state pointer, event); this closes **R8-VBF-13** for `stmac.step` only, the rest of that item stays open as **PENDING CONVENTION (R14-VBF2-14)**. Graph rows are sorted arrays (dense by graph index, nodes dense, edges sorted by event).

# 12. Closed World, Linking and Plugins

| Topic | Rule |
| :--- | :--- |
| ids are closure-relative | uids are meaningful only inside the module and the imports named by its `IMPI`; a different import (another core hash) is a different closure |
| rebuild on change | a rebuilt dependency has a new `core_hash`; the importer's `IMPI` is then stale and the importer must be rebuilt (`ERR_COMP_LINK_UNDEFINED_SYMBOL` at load); this is the same lock-hash binding as [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) and [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) |
| `vbf link` | merging resolves every `IMPI` entry against the supplied modules, renumbers (the steps of Section 7.3 on the merged set), drops the resolved entries and keeps the unresolved ones; the result is a new module with a new `core_hash` ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md)) |
| dynamic modules and plugins | cannot share uids with the host automatically; the VRE builds a load-time map (host import ordinal to plugin export ordinal) from the plugin's `IMPI` and the host's `EXPT`; a stable plugin interface descriptor is **PENDING CONVENTION (R14-VBF2-05)** |
| DCVBF | the name table is keyed by uid, hence bound to the same closure; recovering names needs only the core and `RIMP` (imported entities have local alias names in `RNAM`) |

# 13. Name Erasure Summary

| Entity | Name kept in plain VBF? | Where kept otherwise |
| :--- | :-: | :--- |
| module | no | `core_hash` plus the import closure is the identity; DCVBF `RSRC` has file names |
| exported function or global | no (an exported uid) | DCVBF `RNAM`, keyed by uid |
| imported symbol | no (module `core_hash` plus ordinal) | DCVBF `RNAM` (local alias) and `RIMP` (module spelling) |
| internal function, global, local value, block | no | DCVBF `RNAM` |
| struct or union | no (`NOMINAL` bit only) | DCVBF `RAST` type nodes and `RNAM` |
| field | no | DCVBF `RNAM` |
| target predicate key and feature | no (registry number) | published registry |
| vendor section | no (`u32` vendor id) | vendor registry |
| string literal contents | yes, as data | data blobs are program data |
| source file path | never | `SRCH` carries a logical name after `--remap-path-prefix` and a content hash; DCVBF `RSRC` |

# 14. UVCF Bulk Pools, 0x84 Containers & Analytical Signatures

1. **UVCF Bulk Storage for `CNST(4)` and `DATA(5)`**: Large homogeneous pool entries (tensors, weights, images, audio, and bulk arrays) use UVCF 8-byte header factoring (`[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K + K * N` payload bits, [`../../conventions/unified-value-container-format.md`](../../conventions/unified-value-container-format.md)) with zero per-element header. `run_meta` bit 5 `compressed=1` wraps `[codec:16][raw_length:64][frame]` (Zstd, VLZ `dict_id=0/1/2`, LZ4, neural codecs; `raw_length` pre-allocation bound and `1024×` cap), bit 6 `encrypted=1`, and bit 7 `sealed=1`.
2. **Dynamic Packages, Imports & `0x84` Containers in 64-Bit Word Framing**:
   - `0x82`: Dynamic Packages, Package Imports & Management (per-code/task; Pure Vetra, Mixed, Pure Foreign).
   - `0x83`: Dynamic Imports & Symbol Bindings (`IMPI`/`FRIT`/`RIMP`, dead-import eliminated per Section 8).
   - `0x84`: Dynamic Modules & Containers (`$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM`).
   - `0x21`: Consolidated `D_32` Dtypes domain; `0x24`: Fixed Constants `0x0000–0x00CF`.
3. **`adv-math-calc` Analytical Signature Capture & Direct DAG Storage**:
   - Functions (`$fn`/`$mtd`/`$lambda`), classes/structs (`$cls`/`$struct`), `$piecewise` (domain-partition predicates + per-piece sub-expressions), `$pl`/`$ppl` (differentiable pipelines + parametric vs static tags `E6001..E6005`), `$stmac`, and `$tensor`/`$poly`/`$vec`/`$mat` emit `0x84` container words keyed to `SEMH(43)` (`VBFsem1` `canonical_dataflow` `h7`/`h3`/`h1` + analytical signature: `D_32` domain/codomain, arity, purity, differentiability, piecewise breakpoints, algebraic properties).
   - `GRPH(8)` + `INOD(16)` + `ELNK(41)` + `GRAD(42)` store flat pointer-free preorder DAGs and CSR adjacency as UVCF homogeneous segments so all 4 `adv-math-calc` domains (gradients/integrals/limits/residues/ODE/PDE, transforms, discrete/logic/proofs/sets/graphs, math/series/polys/linalg) construct computation and rule DAGs directly from VBF/DCVBF without an AST.

# 15. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`../dcvbf/6-recovery-payload-sections.md`](../dcvbf/6-recovery-payload-sections.md) · [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) · [`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md)

> **RESOLVED owner decision 2026-11-19 (new dtypes in `TYPS`):** `$cmplx`, `$byte`, `$str`, `$frac`, `$decimal` and `$stack` lower to existing `struct` / `vec` / `ptr` entries by their field layouts in `.dmp/.fmt/vetra-dtypes.md` §7; no new `TYPS` kind is proposed. Their source tags exist only in DCVBF.

> **Decision (owner, 2026-11-19)**: small strings follow `string-dtype-and-operations.md` (no 23-byte small-string optimisation; empty never allocates); minimum capacity `str` 16, `$list` 8, `$stack` 8; `$stack` header 32 bytes (`top`, `limit` and the buffer fields), `$list` header 24 bytes, each per its own spec; scalar dtypes (`$cmplx`, `$byte`, `$frac`, `$decimal`), `$stack` and `$str` live in `std/core` (`std/dsa` re-exports `$stack`); VBF and DCVBF tags `0xB_` for `$frac` and `0xC_` for `$decimal` (`$decimal` moves to the next free block if it clashes with the `float256` .. `float16k` family); `byte` alignment 1, owned buffers 8-aligned at allocation.
