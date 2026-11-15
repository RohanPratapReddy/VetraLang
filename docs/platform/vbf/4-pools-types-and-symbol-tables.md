# VBF POOLS, TYPE TABLE AND SYMBOL TABLES

- **NOTE**: This file defines the content of the declaration sections: `META`, `NAMS` (the 6-bit name pool), `TYPS` (type table), `CNST` (constant pool), `DATA` (data blobs), `IMPT`, `EXPT`, `GLOB` and `FUNC`. Function bodies are in [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md); the operations in [`6-operation-set.md`](6-operation-set.md). Encodings are those of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 4. Status: **DESIGN**.
- **NOTE (ids)**: every table is indexed by its position (0-based). An index into a table is a `ULEB` unless stated. Ids are dense and assigned by the canonical order of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3.
- **NOTE (validation)**: each rule below names the check of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) that enforces it.

## Table of Contents

1. [Section Order and Dependencies](#1-section-order-and-dependencies)
2. [META](#2-meta)
3. [NAMS: The Name Pool (6-Bit Alphabet)](#3-nams-the-name-pool-6-bit-alphabet)
4. [TYPS: The Type Table](#4-typs-the-type-table)
5. [CNST: The Constant Pool](#5-cnst-the-constant-pool)
6. [DATA: Data Blobs](#6-data-data-blobs)
7. [IMPT: Imports](#7-impt-imports)
8. [EXPT: Exports](#8-expt-exports)
9. [GLOB: Globals](#9-glob-globals)
10. [FUNC: Function Declarations](#10-func-function-declarations)
11. [Name Erasure Summary](#11-name-erasure-summary)
12. [Cross-Links](#12-cross-links)

---

# 1. Section Order and Dependencies

```text
META
NAMS            <- referenced by META, TYPS (struct names), IMPT, EXPT, TREQ
TYPS            <- references NAMS, TYPS (earlier ids; forward ids only as pointee)
DATA            <- no references
CNST            <- references TYPS, DATA, CNST (earlier)
IMPT            <- references NAMS, TYPS
GLOB            <- references TYPS, CNST
FUNC            <- references TYPS
EXPT            <- references NAMS, FUNC, GLOB
TREQ            <- references NAMS, FUNC, GLOB
BODY            <- references everything above
```

A reference to a missing table (for example a type id when `TYPS` is absent) is a `decl` failure.

# 2. META

One record, no count.

| Order | Field | Encoding | Rule |
| :-: | :--- | :--- | :--- |
| 1 | `name` | `path` (Section 3.5, `head` at least 2) | module name path (for example `demo_sum` is `02 00`, `$std::io` is root plus `io`); required |
| 2 | `ver_major` | `ULEB` | module version (semantic version of the library, not the VBF version) |
| 3 | `ver_minor` | `ULEB` | |
| 4 | `ver_patch` | `ULEB` | |
| 5 | `profile` | `u8` | build profile the module was lowered from: `0` `$dev`, `1` `$release`, `2` `$bootstrap`, `3` `$baremetal` (the values of the CLI `--profile`, [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 1.1) |
| 6 | `opt` | `u8` | optimization level already applied: `0` to `3`, `4` size, `5` minimal size |
| 7 | `ptr_width` | `ULEB` | `0` erased; otherwise the assumed pointer width in bits (32, 64, 128, 256) |
| 8 | `endian` | `u8` | `0` little, `1` big, `2` not specialized (erased: target-resolved at lowering); the same numbering as the `endian` target query and the `target_endian` predicate, with `2` as the "not specialized" escape; values above 2 are rejected |
| 9 | `entry` | `ULEB` | `0` none (`LIBRARY` flag set), otherwise function id plus one |

Rules:

1. `ptr_width` non-zero, or `endian` not equal to `2`, requires feature `SPEC` (and `SPEC` set requires at least one of them); the reason is a type or constant that cannot stay target-erased ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 8). Lowering for a target that disagrees is refused with `ERR_COMP_UNSUPPORTED_TARGET`.
2. `profile` fixes the meaning of arithmetic modes already resolved in the bodies (`$dev` modules use trapping forms where `$release` modules use wrapping forms); it is informational for tools and part of the core hash.
3. `entry` names a function whose type has at most the entry parameters of the VRE launcher ([`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md) Section 7); the function must not be a variant set.
4. There is **no producer string, no timestamp and no path**; two compilers that produce the same logical module produce the same bytes (Section 9 of [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)).

# 3. NAMS: The Name Pool (6-Bit Alphabet)

**Owner requirement.** Every identifier stored in a VBF module (variable, constant, function, type, class, struct, enum, variant, field, module, label, import, export) is written in a **6-bit alphabet** instead of 8-bit ASCII. Non-identifier text (string literals, documentation strings, debug source text, file names) is **not** a name: string literals are data blobs (Section 6) and debug text lives in separate byte pools of the debug sections ([`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) Section 2.3); neither is affected by this section.

## 3.1 The alphabet

Exactly 64 symbols, code `0` to `63`:

| Codes | Symbols | Count |
| :-: | :--- | :-: |
| 0 | `NULL` (the delimiter) | 1 |
| 1 to 26 | `a` to `z` | 26 |
| 27 to 52 | `A` to `Z` | 26 |
| 53 to 62 | `0` to `9` | 10 |
| 63 | `_` (underscore) | 1 |

As a string: `{NULL}abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_`. The code order of the alphabet is `NULL` < lowercase < uppercase < digits < underscore; it differs from ASCII order (where digits precede uppercase, uppercase precedes underscore, and underscore precedes lowercase) and **all ordering in VBF uses code order**.

| Rule | Check |
| :--- | :--- |
| a name consists of one or more symbols from codes 1 to 63 | `names` |
| the first symbol of a name is not a digit (codes 53 to 62) | `names` |
| a name has at most 255 symbols (the name of a monomorphized generic instance is the plain name plus a generic-argument hash suffix of letters, digits and underscores; the mangling rule is **PENDING CONVENTION (R8-VBF-17)**, exports of instances are named by it) | `names` |
| there is no other character: `::`, `$`, `-`, `.`, `@`, Unicode, spaces are not in the alphabet | `names` |

A compiler that meets a source identifier outside the alphabet (a conforming program cannot, because the language is strict snake case, Section 3.7) fails the VBF emission with `ERR_COMP_IR_VERIFY_FAILED` (`E9221`) naming the identifier; a verifier given a module whose pool decodes to a non-conforming name rejects it with `ERR_INTERP_BYTECODE_VERIFY` (`E9467`), check `names`. No name is ever silently mapped, truncated or escaped.

## 3.2 Pool layout and delimiters

Payload: `count` (`ULEB`, the number of names), then **one bit stream** of 6-bit symbols:

```text
NULL name_0 NULL name_1 NULL ... NULL name_{n-1} NULL
```

A name is bracketed by `NULL` at its start and its end, and **consecutive names share the delimiter**: `n` names use `n + 1` delimiters. With `L` the total number of name symbols (sum of the name lengths), the stream has `S = L + n + 1` symbols. The stream is empty (and the whole section omitted) when `n = 0`.

## 3.3 Bit packing

| Property | Rule |
| :--- | :--- |
| order | **MSB-first**: symbol 0 occupies bits 7..2 of stream byte 0; symbol 1 occupies bits 1..0 of byte 0 and bits 7..4 of byte 1; four symbols fill three bytes exactly |
| group | symbols `4k .. 4k+3` occupy bytes `3k .. 3k+2`: `byte0 = s0 << 2 \| s1 >> 4`, `byte1 = (s1 & 15) << 4 \| s2 >> 2`, `byte2 = (s2 & 3) << 6 \| s3` |
| end of stream | padding zero bits up to the next **byte** boundary; the padding is the **minimum** (0, 2, 4 or 6 bits, equal to `(8 - (6 * S mod 8)) mod 8`); non-zero padding or more padding than the minimum is rejected |
| stream length | `ceil(6 * S / 8)` bytes, i.e. `ceil(3 * S / 4)`; the section's `raw_size` must equal the `count` field's length plus this value |
| deterministic | the packing is defined bit by bit and independent of host endianness |

Padding zero bits are a (partial) `NULL` symbol, which is why the rule can be read as "pad with `NULL` symbols to the byte boundary, minimally"; the decoder never reads them as a name because it stops after `count` names.

**Why MSB-first.** (1) Comparing two packed streams byte by byte (`memcmp`) orders names exactly as their symbol sequences are ordered, so a tool can sort, merge and binary-search packed names without unpacking; with LSB-first packing a symbol is split across bytes in reversed significance and byte comparison no longer agrees with symbol order. (2) It is the order of base64 and of every big-endian bit reader, so the table in Section 3.8 is the same on every host. (3) The decode shift table (Section 3.6) is regular: the same four-symbol, three-byte group repeats. LSB-first has a marginally cheaper extraction on little-endian machines with a 64-bit load; MSB-first needs a byte swap on those machines, which is one instruction per eight bytes and was judged cheaper than losing byte-order comparability.

**Word alignment.** A 3-byte group (four symbols) is the natural "word"; a decoder that wants group-aligned input copies the stream into a buffer zero-extended to a multiple of 3 bytes. The format stores no group padding (it would cost up to 2 bytes per pool).

## 3.4 Interning, dedup, ordering and references

| Rule | Detail | Check |
| :--- | :--- | :--- |
| order | names are in **strictly increasing order of their symbol codes** (lexicographic; a name that is a proper prefix of another comes first because it ends in `NULL` = 0) | `names` |
| uniqueness | follows from strict order; a duplicate is rejected | `names` |
| interning | a name that no table of the module references is non-canonical and rejected in canonical check | `names` (canonical) |
| reference | **by index**: name `i` is the `i`-th name of the sorted pool, referenced as a `ULEB` index; **offsets are never used** (a bit offset into a 6-bit stream is awkward and not byte-addressable) | `decl` |
| index construction | a reader makes one pass over the stream to record the start of each name (an array of `n` bit offsets) | |
| debug names | names that only the debug sections use are **not** in `NAMS`; they live in a pool of identical encoding inside `DBGN`, so stripping debug leaves the core hash unchanged | `names` |

## 3.5 Qualified paths

`::` is not in the alphabet and no qualified name is stored as one name. A **path** is a segment list:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `head` | `ULEB` | `(nseg << 1) \| root` |
| `segments` | `nseg` name indices (`ULEB`) | one name per `::` segment, outermost first |

`root` is `1` when the path begins with the reserved standard namespace (`$std::io` is `root = 1`, segments `io`); the sigil `$` is not stored. `nseg` is at least 1, at most 64. A path position that is optional in a table uses `head = 0` for "none" and says so. The exact treatment of other sigil-prefixed special names (`$init`, `$drop`, `$call` hooks, `$main`) is **PENDING CONVENTION (R8-VBF-16)**: they never appear as stored names today because bodies and declarations are anonymous and the entry function is named by index in `META`.

Example: the path `$std::io::print_line` has the root marker for `$std` and two stored segments, `io` and `print_line`, so `head = (2 << 1) | 1 = 5` followed by the two name indices. The path `demo_sum` has one segment and no root: `head = (1 << 1) | 0 = 2` followed by one index (`02 00` in the worked example).

## 3.6 Fast encode and decode

Encode: map each byte through a 256-entry table `code[ch]` (0 for any byte outside the alphabet, which the writer rejects first), then pack groups of four symbols into three bytes with the shifts of Section 3.3. Decode: for each 3-byte group compute `s0 = b0 >> 2`, `s1 = (b0 & 3) << 4 | b1 >> 4`, `s2 = (b1 & 15) << 2 | b2 >> 6`, `s3 = b2 & 63`, then map through a 64-entry table `ch[code]`.

| Step | Table or operation | Cost |
| :--- | :--- | :--- |
| symbol to character | 64-byte lookup `ch[]` | one load per symbol |
| character to symbol | 256-byte lookup `code[]` | one load per character |
| group decode | 3 loads (or one 32-bit load plus byte swap), 4 shift-and-mask expressions | no branches |
| SIMD | four symbols per 3 bytes maps to byte shuffles plus `and`/shift on 16- or 32-byte vectors (the same as base64 decoding with a 6-bit table in place of the base64 alphabet); the character lookup becomes a 64-entry table lookup (`pshufb`, `tbl`) or a range-compare sequence (`a`..`z`, `A`..`Z`, `0`..`9`, `_`) | design note, not a measurement |
| validation | the delimiter positions are found by comparing symbols with zero (a vector compare); a first-symbol-digit test is one range compare per name start | |

## 3.7 Strict snake case and the alphabet

The Vetra language follows **strict snake case** for all code identifiers: lowercase letters, digits and underscores are the normal case; the uppercase range exists for constants (`SCREAMING_SNAKE_CASE`) and for spec-mandated names. The exact casing categories (which identifier kinds are lowercase, which are uppercase, whether type names are snake case) are defined by [`naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) (identifier grammar `[A-Za-z_][A-Za-z0-9_]*`, hard limit 255 symbols per name = `E0817`, casing table; type-name casing is PENDING R11-NAME-01); this set does **not** redefine them and does **not** enforce any casing: the verifier enforces only the alphabet and the first-symbol rule. The remaining open casing choices are **PENDING CONVENTION (R8-VBF-16, tracked as R11-NAME-01..03 in the conventions)** and are recorded in [`23-implementation-status-and-pending-conventions.md`](23-implementation-status-and-pending-conventions.md) (existing documents under `docs/conventions` still show `UpperCamelCase` type names such as `InterpError` and `TargetDescriptor`; both fit the alphabet).

## 3.8 Size against 8-bit ASCII

For `n` names of total length `L` symbols:

| Encoding | Bytes | Note |
| :--- | :--- | :--- |
| 6-bit, NULL-delimited (this format) | `ceil(3 * (L + n + 1) / 4)` | exactly three quarters of the next row before the ceiling |
| 8-bit ASCII, NULL-delimited | `L + n + 1` | same delimiter structure; the 6-bit form is **25% smaller** before the byte-boundary rounding |
| 8-bit ASCII, one length byte per name (lengths below 128) | `L + n` | the usual layout |

Saving against the NULL-delimited ASCII form: `(L + n + 1) - ceil(3 * (L + n + 1) / 4)` bytes, i.e. `floor((L + n + 1) / 4)`. Worked example (computed with `awk`): the module of [`18-worked-example.md`](18-worked-example.md) has two names, `demo_sum` (8 symbols) and `sum_to` (6 symbols): `n = 2`, `L = 14`, `S = 17`; 6-bit stream `ceil(51 / 4) = 13` bytes (102 bits, 2 padding bits); ASCII NULL-delimited 17 bytes; ASCII length-prefixed 16 bytes; saving against the delimited ASCII form 4 bytes (23.5%); against the length-prefixed form 3 bytes (18.8%). The more names share delimiters, the closer the saving gets to 25%.

## 3.9 Test vectors

Computed by hand and verified with `awk`. Symbols are codes of Section 3.1; the stream is padded to a byte boundary with zero bits.

| Names (in pool order) | Symbols (including delimiters) | Packed bytes (hex) |
| :--- | :--- | :--- |
| `a` | 0, 1, 0 | `00 10 00` |
| `a`, `b` | 0, 1, 0, 2, 0 | `00 10 02 00` |
| `x` | 0, 24, 0 | `01 80 00` |
| `abc`, `abd`, `z_9`, `Z` (not sorted: encoder test only) | 0, 1, 2, 3, 0, 1, 2, 4, 0, 26, 63, 62, 0, 52, 0 | `00 10 83 00 10 84 01 af fe 03 40 00` |
| `main`, `MAX_LEN`, `x1` (not sorted: encoder test only) | 0, 39, 27, 50, 63, 38, 31, 40, 0, 13, 1, 9, 14, 0, 24, 54, 0 | `02 76 f2 fe 67 e8 00 d0 49 38 06 36 00` |
| `demo_sum`, `sum_to` | 0, 4, 5, 13, 15, 63, 19, 21, 13, 0, 19, 21, 13, 63, 20, 15, 0 | `00 41 4d 3f f4 d5 34 04 d5 37 f5 0f 00` |

Hand check of the first row: symbols `000000 000001 000000` are the 18 bits `000000000001000000`, padded with six zero bits to 24 bits: bytes `00000000 00010000 00000000` = `00 10 00`. Hand check of the second group of the last row: symbols 15, 63, 19, 21 are `001111 111111 010011 010101`; the 24 bits `00111111 11110100 11010101` are `3f f4 d5`. The two rows marked "not sorted" show the packing only; a pool in a module is always sorted (`main` sorts before `MAX_LEN` because lowercase codes precede uppercase codes).

Invalid inputs for the verifier tests: a name starting with a digit (`9lives`), a name with a symbol outside the alphabet (`a-b`, `a::b`), a name of 256 symbols, a pool whose padding bits are not zero, a pool with one extra padding byte, two equal names, two names out of order, a pool whose last symbol is not `NULL`, a pool with fewer than `count` names.

# 4. TYPS: The Type Table

Payload: `count` (`ULEB`), then `count` entries. An entry is a one-byte tag followed by tag-specific fields. Types are structurally unique (no two entries are equal).

| Tag | Name | Fields | Meaning |
| :-: | :--- | :--- | :--- |
| `01` | `int` | `width` `ULEB` (1 to 16384) | integer of `width` bits; no signedness (operations carry it); width above 128 needs `WIDEINT`; `i1` is width 1 |
| `02` | `float` | `kind` `u8`: `0` f16, `1` bf16, `2` f32, `3` f64, `4` f80, `5` f128 | IEEE binary formats (and bf16); `4`, `5` need `FLOATX` |
| `03` | `ptr` | `pointee` `ULEB` type id, `tier` `u8` (0 to 5) | pointer to `pointee` in `$vmem` tier `tier`; tiers 1 to 5 need `VMEM`; the width of a pointer is **not** stated |
| `04` | `vec` | `elem` `ULEB`, `lanes` `ULEB` (at least 1) | fixed-length vector; `elem` is an integer or float type; needs `VECTOR` |
| `05` | `svec` | `elem` `ULEB`, `min_lanes` `ULEB` (at least 1) | scalable vector: a multiple of `min_lanes` lanes chosen by the target; needs `SVEC` |
| `06` | `array` | `elem` `ULEB`, `count` `ULEB` | array of `count` elements |
| `07` | `struct` | `layout` `u8`, `align` `ULEB`, `name` optional `path`, `nfields` `ULEB`, `nfields` field type ids | record; see Section 4.1 |
| `08` | `handle` | `elem` `ULEB` | execution handle of a `$handle[T]`; needs `ASYNC` |
| `09` | `void` | none | no value |
| `0A` | `never` | none | type of a call that does not return |
| `0B` | `fn` | `nparams` `ULEB`, `nparams` type ids, `ret` `ULEB` | function type; one result (`void` for none); aggregate results use a struct |
| `0C` | `fnvar` | as `fn` | function type with trailing variadic arguments (C ABI only) |
| `0D` | `union` | `align` `ULEB`, `name` optional `path`, `nfields` `ULEB`, field type ids | `@repr(C)` union: all fields at offset 0 |
| `0E` | `intptr` | none | pointer-sized integer (target width); the type of `layout.size`, `layout.align`, `layout.offset`, `ptrtoint`, `gep.elem` indices |

## 4.1 Struct layout (abstract)

| `layout` | Meaning | Source |
| :-: | :--- | :--- |
| 0 | `@repr(auto)`: fields in declaration order for source semantics; lowering orders them by **descending alignment, ties by declaration order** | **PENDING CONVENTION (R8-VBF-07)**: the conventions say the compiler MAY reorder to minimise padding and "the layout is not a stable ABI" ([`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) Section on layout); VBF needs one deterministic rule, which this proposes |
| 1 | `@repr(C)`: declaration order, C padding rules of the active ABI | conventions |
| 2 | `@repr(packed)`: alignment capped at 1 | conventions |
| 3 | `@repr(transparent)`: exactly one field; size, alignment, ABI of the field | conventions (newtype layout, [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md)) |

`align` is the explicit `@align(N)` value (`0` means natural alignment, otherwise a power of two). `name` is a `path` whose `head` is `0` for an anonymous struct; names are written only when the program keeps run-time type information (`$rtti` not false), because the canonical `$typeid` hash is derived from the name ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.3). No offset, size or padding is stored anywhere ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 4).

## 4.2 Type table rules

| Rule | Check |
| :--- | :--- |
| every type id is below `count`; a field or element id refers to an **earlier** entry, except the `pointee` of a `ptr`, which may refer to any entry (this is the only way a recursive type is expressed) | `types` |
| a struct, union or array that contains itself **by value** (directly or through other by-value fields) is rejected | `types` |
| `ptr` tier is 0 to 5; no seventh tier exists ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.5) | `types` |
| `int` width 1 to 16384; `vec` and `svec` element is an `int` or `float` type; `fn` parameters are not `void` or `never` | `types` |
| `fn` result may be `void` or `never`; a `never`-returning function must never reach `ret` (see [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md)) | `types`, `cfg` |
| a type used but whose feature bit is not declared is rejected | `features` |
| nesting depth at most 64 | `types` |
| entries are pairwise distinct (canonical) | `types` (canonical) |
| tier aliases (`$tier1_hbm`, ...) never appear; they were resolved to `tier0`..`tier5` before VIR construction | n/a (compiler) |

Enumerations, `Option`, `Result`, closures and state-machine states have no type tag: the front end has lowered them to integers, structs and pointers before MIR (`$stmac` states are individual `$struct` types by the state-struct invariant, [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.3).

# 5. CNST: The Constant Pool

The pool holds constants that are **not** cheap to repeat inline: aggregates and data addresses. Scalar integer and float constants used by instructions are written inline (`iconst`, `fconst`, [`6-operation-set.md`](6-operation-set.md) Section 3). Payload: `count` then entries; an entry is a kind byte plus fields.

| Kind | Name | Fields | Meaning |
| :-: | :--- | :--- | :--- |
| 0 | `int` | `type` `ULEB`, `value` `SLEB` | integer of at most 64 bits (element of an aggregate) |
| 1 | `float` | `type` `ULEB`, bytes (2, 2, 4, 8, 10 or 16 by float kind) | float bit pattern, little-endian |
| 2 | `dataaddr` | `blob` `ULEB`, `offset` `ULEB` | address of byte `offset` of a data blob; type is `ptr` to `int` 8 in tier 2 |
| 3 | `zero` | `type` `ULEB` | all-zero value of any type |
| 4 | `aggregate` | `type` `ULEB`, `n` `ULEB`, `n` constant indices | struct, array, vector or union constant; each index refers to an **earlier** entry |
| 5 | `wideint` | `type` `ULEB`, `nbytes` `ULEB`, bytes | integer wider than 64 bits, two's complement, little-endian, minimal length (no redundant sign bytes) |

| Rule | Check |
| :--- | :--- |
| every referenced type, blob and constant id is in range; aggregate elements are earlier entries (the pool is a DAG in index order) | `consts` |
| the element count and element types match the aggregate type; a union constant has exactly one element | `consts` |
| `float` byte length matches the type; no NaN canonicalization is applied (the payload bits are the value) | `consts` |
| `dataaddr` offset is at most the blob size (one past the end is allowed) | `consts` |
| entries are pairwise distinct (canonical) | `consts` (canonical) |

Floating-point NaN payloads are preserved bit for bit; a back end that cannot preserve a payload must refuse, not alter ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 6).

# 6. DATA: Data Blobs

Payload: `count` then entries:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `flags` | `u8` | bit 0 `TEXT` (UTF-8 text; the lowering appends a NUL byte), bits 1 to 7 zero |
| `align_log2` | `u8` | 0 to 12 |
| `size` | `ULEB` | byte count |
| `bytes` | `bytes(size)` | content |

| Rule | Check |
| :--- | :--- |
| a `TEXT` blob is valid UTF-8 and contains no NUL byte | `data` |
| blobs are pairwise distinct (canonical: duplicates are merged) | `data` (canonical) |
| a blob is **opaque bytes**: a multi-byte value stored in a blob is read in the byte order of the target, so a writer that reads a blob with a multi-byte load must set `META.endian` (feature `SPEC`); a verifier cannot detect this misuse | **PENDING CONVENTION (R8-VBF-08)**: typed tables should be expressed as aggregate constants (Section 5); a typed-blob form is not defined |

Mutable initialized data is a global (Section 9) whose initializer is a constant; a blob is always read-only.

# 7. IMPT: Imports

Payload: `count` then entries:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `kind` | `u8` | `0` function, `1` data object, `2` native service |
| `flags` | `u8` | bit 0 `PINNED` (a core hash follows), bit 1 `WEAK`, bit 2 `ABI_C` (C calling convention, `$extern: "C"`), bits 3 to 7 zero |
| `module` | `path` | module that defines the symbol (for example `$std::io`); for `native` the logical namespace of the host table |
| `name` | `path` | symbol name (a path, so a method of a type is `type::method`) |
| `type` | `ULEB` type id | `fn` or `fnvar` for kinds 0 and 2; the value type for kind 1 |
| `cap` | `u8` | present only for `kind` 2: capability class |
| `pin` | `bytes(32)` | present only with `PINNED`: required `core_hash` of the providing module |

Capability classes use the numbers of the VVM class table ([`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md) Section 4.1): `1` files, `2` memory, `3` exit; the design classes (network, process, foreign, environment) get numbers when **R6-VVM-07** assigns them: **PENDING CONVENTION (R8-VBF-09)**.

| Rule | Check |
| :--- | :--- |
| entries sorted by `(module path, name path)` with the order of Section 8, unique pairs | `decl` |
| `type` is a `fn`/`fnvar` for kinds 0 and 2; `ABI_C` only with function or native kinds; `fnvar` only with `ABI_C` | `decl` |
| a native's capability class is a defined class; the session must grant it (`native` check) | `native` |

An **import index** is the position in this table. An imported symbol is bound at lowering or link time ([`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) Section 4). System services are reached only through function imports of the standard library and native imports; there is no system-call instruction ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 7).

# 8. EXPT: Exports

Payload: `count` then entries:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `name` | `path` | exported symbol name |
| `kind` | `u8` | `0` function, `1` global |
| `index` | `ULEB` | function id or global id |

| Rule | Check |
| :--- | :--- |
| entries sorted by the path as a **list of name indices compared lexicographically** (equivalently by symbol codes segment by segment), paths unique; a `root` path sorts before a non-root path | `decl` |
| `index` in range for its kind | `decl` |
| the exported entity is not a function that is only a variant alternative; exporting the variant set id is allowed | `decl` |

An exported symbol's *interface* is its name plus the canonical structure of its type; the module's `interface_hash` is computed from exactly these ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5).

# 9. GLOB: Globals

Payload: `count` then entries:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `type` | `ULEB` | value type (not `void`, `never`, `fn`) |
| `flags` | `ULEB` | bit 0 `MUTABLE`, bit 1 `THREAD_LOCAL`, bit 2 `WEAK`, bit 3 `READONLY`, bit 4 `ZEROINIT`, bit 5 `VARIANT_SET` |
| `align` | `ULEB` | `0` natural, otherwise a power of two |
| `init` | `ULEB` | `0` none, otherwise constant index plus one |

| Rule | Check |
| :--- | :--- |
| `MUTABLE` and `READONLY` are exclusive; `ZEROINIT` requires `init` 0; a non-`ZEROINIT` global without `init` and not `MUTABLE` is rejected | `decl` |
| the initializer constant's type equals the global's type | `consts` |
| `VARIANT_SET` entries have no `init` and appear in `TREQ` ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6) | `decl` |

A global is addressed with `gaddr`. Run-time initialization code is ordinary functions called by the entry function (the module initializer convention is **R6-VVM-12**, [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 9).

# 10. FUNC: Function Declarations

Payload: `count` then entries:

| Field | Encoding | Meaning |
| :--- | :--- | :--- |
| `type` | `ULEB` | a `fn` type |
| `flags` | `ULEB` | bit 0 `WEAK`, 1 `ABI_C`, 2 `COLD`, 3 `NORETURN`, 4 `PURE`, 5 `INLINE_ALWAYS`, 6 `INLINE_NEVER`, 7 `KERNEL` (reserved, **PENDING CONVENTION (R8-VBF-10)**), 8 `VARIANT_SET` |

There is no name: a function's external name is its `EXPT` entry; its debug name is in `DBGN`. A `VARIANT_SET` entry has no body; every other entry has exactly one body, in `BODY` order.

| Rule | Check |
| :--- | :--- |
| `type` is a `fn` type (`fnvar` only with `ABI_C`) | `decl` |
| `NORETURN` requires the result type to be `never` or the body to end without `ret` (checked by `cfg`) | `decl` |
| `INLINE_ALWAYS` and `INLINE_NEVER` are exclusive | `decl` |
| `PURE` functions contain no store, atomic, call to a non-`PURE` function, `async.*` or `vmem.*` operation | `effects` |
| number of bodies in `BODY` equals the number of entries without `VARIANT_SET` | `decl` |

Attribute spellings in the compilation engine (`@pure`, `@used`, `@hot`, `@no_mono`) are themselves **PENDING CONVENTION (R2-B4-17)**; VBF stores the semantic effect (`PURE`, `COLD`), never the source attribute.

# 11. Name Erasure Summary

| Entity | Name kept in the core? | Where kept otherwise |
| :--- | :-: | :--- |
| module | yes (`META.name`) | needed for linking and `pin` |
| exported function or global | yes (`EXPT`) | |
| imported symbol | yes (`IMPT`, with module) | |
| internal function, global, local value, block | no | `DBGN` (strippable) |
| struct or union | only with RTTI | |
| field | never in the core | `DBGS` |
| string literal contents | yes, as data | data blobs are program data |
| source file path | never | `SRCH` carries a logical name after `--remap-path-prefix` and a content hash |

# 12. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) · [`../../conventions/datatypes,buffers,registers-and-containers.md`](../../conventions/datatypes,buffers,registers-and-containers.md) · [`../../conventions/struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md)
