# VBF OPERATION SET

- **NOTE**: This file defines every VBF operation: its opcode byte, operand template, result type, `dest_class` and semantics. The operation names are those of the VIR instruction catalog ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4); the VBF set resolves the build-profile-dependent flags of VIR (`.nsw`, `.nuw`, `.ovf`, `.wrap`, `.sat`, shift-count behaviour) into distinct operations so that **the meaning of an operation never depends on the profile or the target**. Version 2.0 assigns **223** operations (Section 16, the complete opcode map). Status: **DESIGN**.
- **NOTE (no undefined behaviour)**: VBF has no `undef`, no `poison`, no undefined behaviour and no unspecified result. Every operation either has a defined result for every input or raises a defined trap (the numbers of the VVM trap table, [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 2.1). The compilation engine states the same rule for VIR ("Vetra defines overflow, shifts, out-of-range float->int ...", Section 16.3 item 8).
- **NOTE (opcode stability)**: an opcode byte once assigned in a released minor keeps its mnemonic, template and semantics forever (the rule of [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 3.2). Unassigned bytes are reserved and rejected. Version 2.0 is a clean break from the design-only version 1 ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)): opcode numbers that keep their v1 number keep their meaning except where a row below says otherwise.
- **NOTE (compact forms)**: version 2 adds compact, immediate and pointee-derived forms (`iconst.<w>`, the `.i` arithmetic family, `brcmp`, `store.i`, `ret.i`, `load.n`, `store.n`, `gep.field.p`, `gep.elem.p*`, `bounds`, `trap.if`, `extract`, `insert`, `ptrcast`) and the floor division pair. The canonical rules that say when each form **must** be used are in Section 9.4. Byte savings quoted here are ESTIMATE until the encoder prototype confirms them ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)). The pointee-derived forms change the "pointers are cast-free" rule of version 1 (they add `ptrcast`): **PENDING CONVENTION (R14-VBF2-08)**, default applied, the owner may veto.

## Table of Contents

1. [Conventions](#1-conventions)
2. [Operand Templates](#2-operand-templates)
3. [Constants and Addresses](#3-constants-and-addresses)
4. [Integer Arithmetic](#4-integer-arithmetic)
5. [Bitwise, Shift and Bit Manipulation](#5-bitwise-shift-and-bit-manipulation)
6. [Comparison and Select](#6-comparison-and-select)
7. [Floating Point](#7-floating-point)
8. [Conversions](#8-conversions)
9. [Memory and the Memory Model](#9-memory-and-the-memory-model)
10. [Atomics and Fences](#10-atomics-and-fences)
11. [Vectors](#11-vectors)
12. [Calls](#12-calls)
13. [Terminators, Traps and Exceptions](#13-terminators-traps-and-exceptions)
14. [Domain Operations: `$vmem`, `$async`, `$pl`, State Machines, Secrets](#14-domain-operations-vmem-async-pl-state-machines-secrets)
15. [Intrinsics and Target Operations](#15-intrinsics-and-target-operations)
16. [Opcode Map Summary](#16-opcode-map-summary)
17. [Unified 64-Bit (8-Byte) Classifier & Consolidated Domain Mapping](#17-unified-64-bit-8-byte-classifier--consolidated-domain-mapping)
18. [Cross-Links](#18-cross-links)

---

# 1. Conventions

| Convention | Rule |
| :--- | :--- |
| type of an operation | derived from the operation and operand types; the table's **Result** column states the rule; `T` is the type of the first value operand |
| `dest_class` | every opcode table has a `dest_class` column (decision Q5): `value` (defines a value that takes the next value number), `effect` (defines no value; a side effect or a trap), `control` (a terminator). The class decides the destination of the canonical text form `(sources) -> dest : op` ([`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)): `%vN`, `-` or `ctl`. A call or `async.await` whose result type is `void` is `effect`; otherwise `value` |
| lane-wise | arithmetic, bitwise, shift, comparison, conversion and select operations accept `vec` or `svec` operands (all operands the same type) and apply lane by lane; a comparison on vectors yields a vector of `i1` with the same lane count. The immediate (`.i`) and fused-compare (`brcmp`) forms are scalar only |
| signedness | integers carry none; the operation says (`s`, `u`) |
| width | `N` is the bit width of integer type `T` |
| derived types | a result type that is not named by any operand need not occur in `TYPS`; the verifier compares types structurally |
| `intptr` | the integer type with the width of a pointer; `iN` to `intptr` conversions are legal (Section 8) |
| traps | `div0` 1, `overflow` 2, `shift_range` 5, `oob` 6, `unreachable` 7 and the others of the VVM table (Section 13.1); a trap is exact and terminates the current routine (the VM and native back ends deliver it as in [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 3) |
| feature | the required feature bit of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) that must be declared when the operation is used; `-` means none |
| execution class | `ASYNC`, `COMPUTE` or `SYNC-GATE` of the operation (the platform terms of [`../0-index.md`](../0-index.md) Section 5) appears in Section 14 |
| immediates | an immediate operand `s` must be representable in the operand type **as signed** (a value outside `[-2^(N-1), 2^(N-1))` is rejected: finding F2, check `V9.03`) |

# 2. Operand Templates

| Letter | Meaning | Encoding |
| :-: | :--- | :--- |
| `v` | value operand | `ULEB` distance ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 4) |
| `t` | type id | `ULEB` |
| `s` | signed immediate | `SLEB` |
| `u` | unsigned immediate | `ULEB` |
| `b` | byte immediate | `u8` |
| `E` | edge | `ULEB(zz(target - (cur_block + 1)) << 1 \| A)`, then `ULEB(nargs)` only when `A = 1`, then the argument distances ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 6.1) |
| `X` | entity uid (function, global, variant set, import: imported entities are entities too) | `ULEB`, an **assigned** uid |
| `C` | constant pool index | `ULEB` |
| `L` | value list: count then values | `ULEB (ULEB)*` |
| `m` | memory flags byte | `u8`, Section 9.1 |
| `f` | floating-point flags byte | `u8`, Section 7.1 |
| `o` | memory order byte | `u8`, Section 10.1 |

Removed letters: `B` (blocks are reached only through edges), `F`, `G` and `I` (all replaced by `X`).

# 3. Constants and Addresses

| Opcode | Mnemonic | Template | Result | `dest_class` | Feature | Semantics |
| :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| `10` | `iconst` | `t s` | `t` (integer type of any width up to 64) | value | - | general integer constant; **canonical only for widths other than 8, 16, 32, 64** (an `i1`, an `i24`, ...); the operand is the **signed** value of the type width, a value outside `[-2^(N-1), 2^(N-1))` is rejected (finding F2) |
| `11` | `iconst.wide` | `t u bytes(n)` | `t` | value | `WIDEINT` if `N > 128` | integer wider than 64 bits; `n` bytes, two's complement little-endian, minimal length |
| `12` | `fconst` | `t bytes(w)` | `t` (float) | value | `FLOATX` for f80, f128 | float bit pattern, `w` = 2, 2, 4, 8, 10, 16 by kind |
| `13` | `zero` | `t` | `t` | value | - | all-zero value of any sized type; with `store` it is the canonical zero-filled object (finding F10) |
| `14` | `cref` | `C` | type of the pool entry | value | - | value of a constant pool entry (aggregate, data address) |
| `15` | `gaddr` | `X` | `ptr<T, tier>` of the global | value | - | address of a global entity (local or imported) |
| `16` | `faddr` | `X` | `ptr<fn type, tier 2>` | value | - | address of a function entity (local or imported) |
| `18` | `iconst.8` | `s` | `i8` | value | - | compact constant; no type id (1 byte less than `iconst`) |
| `19` | `iconst.16` | `s` | `i16` | value | - | as above |
| `1A` | `iconst.32` | `s` | `i32` | value | - | as above |
| `1B` | `iconst.64` | `s` | `i64` | value | - | as above |
| `1C` | `iconst.ptr` | `s` | `intptr` | value | - | pointer-sized integer constant (finding F3); the value must be representable on every target width, so a value outside the signed 32-bit range needs target specialization |

`17 iaddr` is **removed**: an imported function or data object is an entity, so `faddr` and `gaddr` address it. Byte `17` is reserved.

A constant that is used once in a block is written inline; a constant used in several blocks may be defined in the block that dominates the uses. The canonical writer does not hoist or duplicate constants beyond what the producing optimizer emitted ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md)). A single-use constant that is the second operand of a binary operation, the stored value of a `store`, the returned value of a `ret` or an operand of a compare that feeds a `brif` is **not** written as an `iconst`: it is folded into the immediate form (Sections 4.1, 9.2, 13). In the `convert.vtra` ESTIMATE the number of standalone `iconst` operations falls from 156 to about 11.

# 4. Integer Arithmetic

Arithmetic modes are explicit. `wrap` returns the low `N` bits. `ovf` traps with `overflow` (2) when the mathematical result does not fit. `sat` clamps to the representable range. `s` and `u` select the interpretation.

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `20` | `add.wrap` | `v v` | `T` | value | wrapping add |
| `21` | `add.ovf.s` | `v v` | `T` | value | signed add, trap on overflow |
| `22` | `add.ovf.u` | `v v` | `T` | value | unsigned add, trap on carry out |
| `23` | `add.sat.s` | `v v` | `T` | value | signed saturating add |
| `24` | `add.sat.u` | `v v` | `T` | value | unsigned saturating add |
| `25` | `sub.wrap` | `v v` | `T` | value | wrapping subtract |
| `26` | `sub.ovf.s` | `v v` | `T` | value | signed subtract, trap on overflow |
| `27` | `sub.ovf.u` | `v v` | `T` | value | unsigned subtract, trap on borrow |
| `28` | `sub.sat.s` | `v v` | `T` | value | signed saturating subtract |
| `29` | `sub.sat.u` | `v v` | `T` | value | unsigned saturating subtract |
| `2A` | `mul.wrap` | `v v` | `T` | value | wrapping multiply |
| `2B` | `mul.ovf.s` | `v v` | `T` | value | signed multiply, trap on overflow |
| `2C` | `mul.ovf.u` | `v v` | `T` | value | unsigned multiply, trap on overflow |
| `2D` | `mul.sat.s` | `v v` | `T` | value | signed saturating multiply |
| `2E` | `mul.sat.u` | `v v` | `T` | value | unsigned saturating multiply |
| `2F` | `neg.wrap` | `v` | `T` | value | two's complement negate, wrapping; also the canonical form of `sub.wrap` with a constant 0 first operand |
| `30` | `udiv` | `v v` | `T` | value | unsigned divide; divisor 0 traps `div0` (1) |
| `31` | `sdiv` | `v v` | `T` | value | signed divide, **truncating toward zero**; divisor 0 traps `div0` (1); minimum value divided by `-1` traps `overflow` (2) |
| `32` | `urem` | `v v` | `T` | value | unsigned remainder; divisor 0 traps `div0` |
| `33` | `srem` | `v v` | `T` | value | signed remainder with the sign of the dividend; divisor 0 traps `div0`; minimum value by `-1` traps `overflow` |
| `34` | `mulhi.s` | `v v` | `T` | value | high `N` bits of the signed `2N`-bit product |
| `35` | `mulhi.u` | `v v` | `T` | value | high `N` bits of the unsigned product |
| `36` | `mul.wide.s` | `v v` | `i2N` | value | full signed product |
| `37` | `mul.wide.u` | `v v` | `i2N` | value | full unsigned product |
| `38` | `add.carry.sum` | `v v v` | `T` | value | `a + b + c` wrapping; third operand is `i1` |
| `39` | `add.carry.out` | `v v v` | `i1` | value | carry out of `a + b + c` |
| `3A` | `sub.borrow.diff` | `v v v` | `T` | value | `a - b - c` wrapping |
| `3B` | `sub.borrow.out` | `v v v` | `i1` | value | borrow out of `a - b - c` |
| `3C` | `sdiv.fl` | `v v` | `T` | value | signed division **rounding toward negative infinity** (floor); divisor 0 traps `div0` (1); minimum value by `-1` traps `overflow` (2) (finding F19) |
| `3D` | `srem.fl` | `v v` | `T` | value | signed floor remainder (sign of the divisor, `a - b * sdiv.fl(a, b)`); same traps (finding F19) |

The rounding of `sdiv` and `srem` is fixed here as truncation (C semantics). The floor division of the Vetra language is now the operation pair `sdiv.fl`, `srem.fl`; a front end no longer lowers it to `sdiv` plus an adjustment (ESTIMATE: the pair replaces 20 instructions in `convert.vtra`, -50 bytes incremental). The compilation engine does not state the rounding of its `sdiv`: **PENDING CONVENTION (R8-VBF-11)** asks that engine to adopt this definition and the floor pair. The VM lowering adapts to the VVM `FLOORDIV_I64` ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4). A multi-limb expansion of integers wider than 64 bits is a lowering concern (`adc`/`sbb` chains), not a VBF concern ([`14-lowering-to-backends.md`](14-lowering-to-backends.md)).

## 4.1 Immediate arithmetic

The register operation with the second operand a constant: template `v s`, result `T`, `dest_class` value. The constant `s` must be representable in `T` as signed. The shift forms are the `.def` forms of Section 5 (a count of at least `N` gives 0, or the sign fill for `ashr`).

| Opcode | Mnemonic | Meaning (`a` the value operand) | Opcode | Mnemonic | Meaning |
| :-: | :--- | :--- | :-: | :--- | :--- |
| `C3` | `add.i` | `add.wrap a, s` | `C9` | `shl.i` | `shl.def a, s` |
| `C4` | `sub.i` | `sub.wrap a, s` | `CA` | `lshr.i` | `lshr.def a, s` |
| `C5` | `mul.i` | `mul.wrap a, s` | `CB` | `ashr.i` | `ashr.def a, s` |
| `C6` | `and.i` | `and a, s` | `CC` | `udiv.i` | `udiv a, s` (a constant 0 traps `div0` at run time, as the register form) |
| `C7` | `or.i` | `or a, s` | `CD` | `sdiv.i` | `sdiv a, s` |
| `C8` | `xor.i` | `xor a, s` | `CE` | `urem.i` | `urem a, s` |
| | | | `CF` | `srem.i` | `srem a, s` |

Only the `wrap` mode of add, sub and mul has an immediate form; the `ovf` and `sat` modes use the register form with an `iconst`. The canonical rules (swap of a constant first operand for the commutative operations) are in Section 9.4. ESTIMATE for `convert.vtra`: 20 immediate operations and 4 `neg.wrap` rewrites, -54 bytes.

# 5. Bitwise, Shift and Bit Manipulation

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `40` | `and` | `v v` | `T` | value | bitwise and |
| `41` | `or` | `v v` | `T` | value | bitwise or |
| `42` | `xor` | `v v` | `T` | value | bitwise xor |
| `43` | `not` | `v` | `T` | value | bitwise complement |
| `44` | `shl.def` | `v v` | `T` | value | shift left; count (unsigned, type `T`) at least `N` gives 0 |
| `45` | `lshr.def` | `v v` | `T` | value | logical shift right; count at least `N` gives 0 |
| `46` | `ashr.def` | `v v` | `T` | value | arithmetic shift right; count at least `N` gives the sign fill |
| `47` | `shl.trap` | `v v` | `T` | value | as `shl.def` but count at least `N` traps `shift_range` (5) |
| `48` | `lshr.trap` | `v v` | `T` | value | as `lshr.def`, traps |
| `49` | `ashr.trap` | `v v` | `T` | value | as `ashr.def`, traps |
| `4A` | `rotl` | `v v` | `T` | value | rotate left by count modulo `N` |
| `4B` | `rotr` | `v v` | `T` | value | rotate right by count modulo `N` |
| `4C` | `popcnt` | `v` | `T` | value | number of one bits |
| `4D` | `clz` | `v` | `T` | value | leading zeros; `N` for input 0 |
| `4E` | `ctz` | `v` | `T` | value | trailing zeros; `N` for input 0 |
| `4F` | `bswap` | `v` | `T` | value | byte reversal; `N` a multiple of 16 |
| `50` | `bitrev` | `v` | `T` | value | bit reversal |
| `51` | `bext` | `v v` | `T` | value | parallel bit extract (mask second operand) |
| `52` | `bdep` | `v v` | `T` | value | parallel bit deposit |

**Decision of the owner (2026-11-30): the `.def` forms are the rule in every profile.** The language defines a shift by a count of at least the width (0, or the sign fill for an arithmetic right shift), and the result of a shift never depends on the profile or the target (the processors differ: x86 reduces the count modulo the width, AArch64 uses the low bits of the count in another way), so a producer writes `.def` in `$dev` and in `$release` alike. A back end drops the range test when the count is a constant below the width or proven so. The `.trap` forms stay in the operation set for producers that ask for a trap explicitly (a source construct that wants `shift_range`); no profile selects them. The `.trap` shifts have no immediate form.

# 6. Comparison and Select

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `58` | `icmp.eq` | `v v` | `i1` | value | equal |
| `59` | `icmp.ne` | `v v` | `i1` | value | not equal |
| `5A` | `icmp.ult` | `v v` | `i1` | value | unsigned less |
| `5B` | `icmp.ule` | `v v` | `i1` | value | unsigned less or equal |
| `5C` | `icmp.ugt` | `v v` | `i1` | value | unsigned greater |
| `5D` | `icmp.uge` | `v v` | `i1` | value | unsigned greater or equal |
| `5E` | `icmp.slt` | `v v` | `i1` | value | signed less |
| `5F` | `icmp.sle` | `v v` | `i1` | value | signed less or equal |
| `60` | `icmp.sgt` | `v v` | `i1` | value | signed greater |
| `61` | `icmp.sge` | `v v` | `i1` | value | signed greater or equal |
| `62` | `fcmp` | `b v v` | `i1` | value | floating-point compare; predicate byte of Section 6.1 |
| `63` | `select` | `v v v` | type of the second operand | value | `cond ? a : b`; both arms are evaluated (no side effects); `cond` is `i1` or a vector of `i1` |

`icmp` also compares pointers of the same type (equality and unsigned order of the target address). The predicate order `eq ne ult ule ugt uge slt sle sgt sge` of `58` to `61` is the predicate order of the fused branches of Section 13.2: `brcmp.<pred>` is `E8 + (icmp opcode - 0x58)`, `brcmp.<pred>.i` is `F2 + (icmp opcode - 0x58)`. An `icmp` that satisfies the fusion rule of Section 9.4 is **not** written: it is part of its `brcmp`.

## 6.1 `fcmp` predicates

| Byte | Name | Meaning |
| :-: | :--- | :--- |
| 0 | `false` | always false |
| 1 | `oeq` | ordered and equal |
| 2 | `ogt` | ordered and greater |
| 3 | `oge` | ordered and greater or equal |
| 4 | `olt` | ordered and less |
| 5 | `ole` | ordered and less or equal |
| 6 | `one` | ordered and not equal |
| 7 | `ord` | neither operand is NaN |
| 8 | `uno` | at least one operand is NaN |
| 9 | `ueq` | unordered or equal |
| 10 | `ugt` | unordered or greater |
| 11 | `uge` | unordered or greater or equal |
| 12 | `ult` | unordered or less |
| 13 | `ule` | unordered or less or equal |
| 14 | `une` | unordered or not equal |
| 15 | `true` | always true |

Ordered predicates are false when either operand is NaN (the compilation engine's example: "ordered greater-than: false if either operand is NaN"). `fcmp` has no fused branch: a float compare feeding a `brif` stays two operations.

# 7. Floating Point

Default semantics are strict IEEE 754 with round-to-nearest-even: no reassociation, no contraction of multiply and add into a fused operation unless the `f` byte permits it. The float kinds are `f16`, `bf16`, `f32`, `f64`, `f80`, `f128`; micro-floats below 16 bits and floats above 128 bits do not exist in VBF and are lowered by the front end (decision Q3).

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `68` | `fadd` | `f v v` | `T` | value | add |
| `69` | `fsub` | `f v v` | `T` | value | subtract |
| `6A` | `fmul` | `f v v` | `T` | value | multiply |
| `6B` | `fdiv` | `f v v` | `T` | value | divide (division by zero is the IEEE result, not a trap) |
| `6C` | `frem` | `f v v` | `T` | value | remainder with the sign of the dividend (the `fmod` convention) |
| `6D` | `fma` | `f v v v` | `T` | value | fused multiply-add with a single rounding; a target without hardware fma must emulate exactly |
| `6E` | `fneg` | `v` | `T` | value | sign flip (exact, no rounding) |
| `6F` | `fabs` | `v` | `T` | value | absolute value (exact) |
| `70` | `fsqrt` | `f v` | `T` | value | square root |
| `71` | `fcvt` | `t v` | `t` | value | float to float conversion (extension exact, truncation round to nearest even) |

## 7.1 Floating-point flags byte `f`

| Bit | Name | Meaning |
| :-: | :--- | :--- |
| 0 | `contract` | a multiply feeding an add may be fused (the `contract` flag of VIR) |
| 1 | `fast` | reassociation and reciprocal rewriting allowed (implies `contract`); the producer sets it only from an explicit `$fenv` or attribute permission |
| 2 to 7 | reserved | zero |

Target-dependent rounding modes and `$fenv` environment changes are not operations of version 2.0: **PENDING CONVENTION (R8-VBF-14)**.

# 8. Conversions

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `78` | `trunc` | `t v` | `t` | value | integer narrowing (drop high bits); legal from `iN` to `intptr` and from `intptr` to `iN` (finding F3) |
| `79` | `zext` | `t v` | `t` | value | zero extension; legal between `iN` and `intptr` |
| `7A` | `sext` | `t v` | `t` | value | sign extension; legal between `iN` and `intptr` |
| `7B` | `fptoui` | `t v` | `t` | value | float to unsigned; out of range or NaN traps `overflow` (2) |
| `7C` | `fptosi` | `t v` | `t` | value | float to signed; out of range or NaN traps `overflow` |
| `7D` | `fptoui.sat` | `t v` | `t` | value | saturating; NaN gives 0 |
| `7E` | `fptosi.sat` | `t v` | `t` | value | saturating; NaN gives 0 |
| `7F` | `uitofp` | `t v` | `t` | value | unsigned to float, round to nearest even |
| `80` | `sitofp` | `t v` | `t` | value | signed to float, round to nearest even |
| `81` | `bitcast` | `t v` | `t` | value | reinterpret between types of equal bit size, both integer, float or vector (never a pointer; use `ptrcast` for the pointee) |
| `82` | `ptrtoint` | `v` | `intptr` | value | pointer to pointer-sized integer |
| `83` | `inttoptr` | `t v` | `t` (pointer) | value | pointer-sized integer to pointer; `$unsafe` source construct; bounds and tier are not checked |

For `iN` to `intptr` (finding F3) the extension or truncation is to the **target pointer width**, resolved at lowering: `zext` of an `i32` to `intptr` is a zero extension on a 64-bit target and a no-op on a 32-bit one. The rule lets a 32-bit source index reach `gep.elem` without a per-width conversion type (ESTIMATE: the 15 `zext` before `gep.elem` in `convert.vtra` disappear, -45 bytes, because `gep.elem.pu` and `gep.elem.ps` accept any integer index).

`bitcast` between a vector and an integer observes the lane order of the **element index** (lane 0 is the lowest-numbered bits of the integer in a little-endian interpretation); a lowering for a big-endian target adjusts. This is the one place where byte order is visible in the operation set; modules that use it for sizes other than whole-vector copies are target-specialized (feature `SPEC`, [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 8).

# 9. Memory and the Memory Model

VBF's memory model is that of Vetra's `$vmem` ([`../../engines/memory-safety.md`](../../engines/memory-safety.md), [`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](../vvm/6-memory-model-vmem-heap-stacks-and-safety.md)): typed pointers carry a tier tag `0..5`; the tag is an abstract annotation, and the 256-bit pointer format of the memory-safety engine is a lowering detail. Untiered pointers and stack slots are **tier 0** (finding F21). Plain loads and stores are **non-atomic**: a data race on non-atomic accesses is a program error that the type system (`Send`/`Sync`, ownership) prevents in safe code, and the atomic operations of Section 10 define the ordering. There is no undefined behaviour: safe code cannot produce an out-of-bounds access, and `$unsafe` out-of-bounds accesses trap in `$dev` (`oob`, 6) and are erroneous in `$release` as in the language definition. An `i1` in memory is **one byte**: a store writes `0` or `1`, a load yields `byte != 0` (finding F9).

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `88` | `load` | `t v m` | `t` | value | load a value of type `t` through the pointer; general form |
| `89` | `store` | `v v m` | `void` | effect | store the first operand through the pointer in the second; general form |
| `8A` | `gep.field` | `v t u` | pointer to the field | value | address of field `u` of the struct or union type `t`; same tier as the operand; general form |
| `8B` | `gep.elem` | `v t v` | `ptr<t, tier>` | value | `ptr + index * sizeof(t)`; the index is any integer of width at most 64 or `intptr`, **sign-extended**; the stride is resolved at lowering; general form |
| `8C` | `gep.byte` | `v v` | same pointer type | value | `ptr + byte offset` (offset `intptr`, signed) |
| `8D` | `memcpy` | `v v v m` | `void` | effect | copy `len` bytes; ranges must not overlap |
| `8E` | `memmove` | `v v v m` | `void` | effect | copy `len` bytes, overlap allowed |
| `8F` | `memset` | `v v v m` | `void` | effect | fill `len` bytes with the `i8` value |
| `90` | `alloca` | `t b` | `ptr<t, tier b>` | value | one frame slot of type `t`; freed at function exit; **only in the entry block, before any other instruction, in declaration order** (finding F10) |
| `91` | `alloca.n` | `t b v` | `ptr<t, tier b>` | value | `count` frame slots (count `intptr`); count zero gives a unique valid pointer; same placement rule when the count is a constant |
| `92` | `layout.size` | `t` | `intptr` | value | `$sizeof(t)` resolved at lowering |
| `93` | `layout.align` | `t` | `intptr` | value | `$alignof(t)` resolved at lowering |
| `94` | `layout.offset` | `t u` | `intptr` | value | offset of field `u` of struct `t`, resolved at lowering |
| `95` | `assume.range.s` | `v s s` | `T` | value | the same value, asserted to lie in the closed signed range |
| `96` | `assume.range.u` | `v u u` | `T` | value | the same value, asserted to lie in the closed unsigned range |
| `97` | `target.query` | `b` | `intptr` | value | a target property folded to a constant at lowering ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 9) |

The general forms `load`, `store`, `gep.field` and `gep.elem` are **canonical only when a compact form of Section 9.2 does not apply** (finding F8, rule in Section 9.4). Aggregate `load` and `store` (a struct or array value through a pointer) are legal.

## 9.1 Memory flags byte `m`

| Bits | Name | Meaning |
| :-: | :--- | :--- |
| 0 to 3 | `align` | `0` to `14`: the pointer is aligned to `2^align` bytes (guaranteed by the producer); `15`: aligned to the natural alignment of the accessed type, resolved at lowering |
| 4 | `volatile` | access must not be elided, merged or reordered with other volatile accesses |
| 5 | `nontemporal` | streaming hint (`cache.stream_store` family); semantics unchanged |
| 6 | `nonnull` | a loaded pointer value is asserted non-null (`!nonnull`) |
| 7 | `noalias` | the address does not alias any other pointer accessed by the function (`!noalias`) |

`!noalias` and `!range` are **assertions**: a violation is erroneous behaviour that a sanitizer build detects ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4, "Debug/meta"); all other flags are semantic hints that cannot change results. A guaranteed alignment greater than the target supports is a lowering error only if the target cannot honour an `align` it was given for an `alloca`-like allocation; for accesses it is simply stronger than needed. The byte `0x0F` (natural alignment, no other flag) is the value the compact memory forms imply; it is written in the text as `align natural` ([`17-textual-form-vbfs.md`](17-textual-form-vbfs.md)), and a numeric alignment prints in **bytes** (finding F20).

Rules: `store`'s value operand must not be `void`; `load` and `store` types must be sized. A pointer value has a **pointee type** (`ptr<T, tier>`); the general `load` and `store` allow the access type to differ from the pointee (the access type is the `t` of `load` or the type of the stored value, and the access must lie within an object of the program, checked at run time only in checking builds). The compact forms of Section 9.2 take the access type **from the pointee** and need a sized pointee; a producer that wants a different view changes the pointee with `ptrcast` (Section 9.3) or uses the general form (**PENDING CONVENTION (R14-VBF2-08)**).

## 9.2 Compact memory forms (pointee-derived)

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `AA` | `load.n` | `v` | pointee type of `v` | value | load with natural alignment (`m = 0x0F`) and no flags; the loaded type is the pointee of the pointer operand |
| `AB` | `store.n` | `v v` | `void` | effect | store with natural alignment and no flags; operands are the value, then the pointer; the pointee must equal the value type |
| `AC` | `store.i` | `v s` | `void` | effect | store the constant `s` through the pointer; the pointee must be an integer type of width at most 64 and `s` representable as signed |
| `AD` | `gep.field.p` | `v u` | pointer to the field | value | `gep.field` with the struct or union type taken from the pointee of the operand; `u` in range |
| `AE` | `gep.elem.ps` | `v v` | same pointer type | value | `ptr + index * sizeof(pointee)`; index any integer of width at most 64 or `intptr`, **sign-extended** to the pointer width |
| `AF` | `gep.elem.pu` | `v v` | same pointer type | value | as `AE`, index **zero-extended** (or truncated modulo `2^pointer width` on narrower targets) |

MEASURED for `convert.vtra` by the prototype toolchain: `load.n`, `store.n` and `gep.field.p` together save 190 bytes (finding F8; the contract estimate of 205 bytes included the dropped type operand of the general `gep.elem`, which the prototype counts in step 4); the re-encoded body contains 44 `load.n` (88 bytes), 22 `store.n` (66 bytes), 38 `gep.field.p` (114 bytes), 15 `gep.elem.pu` (45 bytes) and 42 `store.i` (153 bytes; `store.i` and `ret.i` together save 114 bytes).

## 9.3 Aggregates, checks and the pointer cast

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `BA` | `gep.elem.u` | `v t v` | `ptr<t, tier>` | value | the general form of `gep.elem.pu` with an explicit element type: index **zero-extended** |
| `BB` | `extract` | `v u` | field or element type | value | field `u` of a struct value or element `u` of an array value (finding F5) |
| `BC` | `insert` | `v v u` | aggregate type | value | the aggregate (first operand) with field or element `u` replaced by the second operand (finding F5) |
| `BD` | `bounds` | `v v` | `void` | effect | **non-terminating** check: traps `oob` (6) when the first operand, an unsigned integer, is `>=` the second (same type); no block split, no shared trap block (finding F4) |
| `BE` | `trap.if` | `v b` | `void` | effect | non-terminating trap with reason `b` (Section 13.1) when the `i1` operand is true (finding F4) |
| `BF` | `ptrcast` | `t v` | `ptr<t, tier of v>` | value | changes the pointee type of a pointer; generates no code; keeps the tier |

`extract` and `insert` carry aggregates in values; there is no `slice` type: a `str` or slice is scalarized by the producer into a pointer and a length (`ptr<i8>`, `i64`), a producer contract (**PENDING CONVENTION (R14-VBF2-02)**, default: scalarization, no slice type). `bounds` is unsigned only (**PENDING CONVENTION (R14-VBF2-15)**, default: unsigned; a negative index converted unsigned is already out of bounds). ESTIMATE for `convert.vtra`: 15 `bounds` replace 15 checks that cost 188 bytes in the v1 encoding (138 + 45 + 5) with 45 bytes, and remove 16 blocks.

## 9.4 Canonical rules for the compact and immediate forms (finding F12)

A canonical writer uses exactly one form of every construct; the verifier rows are `V2-01` to `V2-04` of [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md).

| Rule | Statement |
| :--- | :--- |
| immediate form | a binary operation whose second operand is an `iconst` used only there is written in the `.i` form (Section 4.1); for the commutative operations (`add`, `mul`, `and`, `or`, `xor`) a constant **first** operand is swapped; for a comparison the predicate is swapped (`ult`/`ugt`, `ule`/`uge`, `slt`/`sgt`, `sle`/`sge`; `eq` and `ne` stay) |
| `neg` | `sub.wrap` with a constant 0 first operand is written as `neg.wrap v` |
| fused branch | an `icmp.<pred>` with integer operands whose only use is the `brif` that ends the same block, and that is the last instruction before it, is fused into `brcmp` (the immediate form when an operand is a single-use constant) |
| `store.i`, `ret.i` | a single-use constant that is the stored value (pointee integer of width at most 64) or the returned value is written in the immediate form |
| `iconst.<w>` | a standalone constant of width 8, 16, 32, 64 uses the compact form; `iconst t s` only for other widths |
| compact memory | a `load` with `t` equal to the pointee and `m == 0x0F` is `load.n`; a `store` with `m == 0x0F` and a value of the pointee type is `store.n`; `gep.field` with `t` equal to the pointee is `gep.field.p`; `gep.elem` with `t` equal to the pointee is `gep.elem.ps` or `gep.elem.pu` according to the extension |
| checks | a bounds check is `bounds`; `trap.if` for any other conditional trap; the shared trap block is no longer needed |
| dead code | a pure instruction whose result is unused is not present (extends rule E14); division, `load`, `bounds`, `trap.if` and calls are **not** pure (finding F23) |
| `alloca` | only in the entry block, before any other instruction, in declaration order; a zero-filled object is `zero` plus `store` (finding F10) |

# 10. Atomics and Fences

Implemented; exact typing and text in [`27-atomic-and-vector-operations.md`](27-atomic-and-vector-operations.md) Section 1.

The orders are those of the compilation engine: `relaxed`, `acquire`, `release`, `acqrel`, `seqcst`; `consume` is an alias of `acquire` and is **canonicalized to `acquire`** by the writer. Lowering to x86-64 TSO and to AArch64's weak, multi-copy-atomic model is in [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 5.7 and 6.7.

## 10.1 Order byte `o`

| Byte | Order |
| :-: | :--- |
| 0 | `relaxed` |
| 1 | `acquire` |
| 2 | `release` |
| 3 | `acqrel` |
| 4 | `seqcst` |

| Opcode | Mnemonic | Template | Result | `dest_class` | Feature | Semantics |
| :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| `98` | `atomic.load` | `t v o` | `t` | value | `ATOMIC` | order `relaxed`, `acquire` or `seqcst` |
| `99` | `atomic.store` | `v v o` | `void` | effect | `ATOMIC` | order `relaxed`, `release` or `seqcst` |
| `9A` | `atomic.xchg` | `v v o` | `T` of value | value | `ATOMIC` | exchange; returns the old value |
| `9B` | `atomic.cmpxchg` | `v v v o o` | `T` of expected | value | `ATOMIC` | pointer, expected, desired, success order, failure order; returns the old value (success is `old == expected`); the failure order is not `release` or `acqrel` and not stronger than the success order |
| `9C` | `atomic.rmw.add` | `v v o` | `T` | value | `ATOMIC` | returns the old value; wrapping |
| `9D` | `atomic.rmw.sub` | `v v o` | `T` | value | `ATOMIC` | |
| `9E` | `atomic.rmw.and` | `v v o` | `T` | value | `ATOMIC` | |
| `9F` | `atomic.rmw.or` | `v v o` | `T` | value | `ATOMIC` | |
| `A0` | `atomic.rmw.xor` | `v v o` | `T` | value | `ATOMIC` | |
| `A1` | `atomic.rmw.nand` | `v v o` | `T` | value | `ATOMIC` | `~(old & val)` |
| `A2` | `atomic.rmw.smin` | `v v o` | `T` | value | `ATOMIC` | |
| `A3` | `atomic.rmw.smax` | `v v o` | `T` | value | `ATOMIC` | |
| `A4` | `atomic.rmw.umin` | `v v o` | `T` | value | `ATOMIC` | |
| `A5` | `atomic.rmw.umax` | `v v o` | `T` | value | `ATOMIC` | |
| `A6` | `fence` | `o` | `void` | effect | `ATOMIC` | thread fence of the given order (not `relaxed`) |
| `A7` | `fence.load` | none | `void` | effect | `ATOMIC` | load barrier for hardware and MMIO ordering |
| `A8` | `fence.store` | none | `void` | effect | `ATOMIC` | store barrier |
| `A9` | `fence.full` | none | `void` | effect | `ATOMIC` | full barrier |

Atomic operations accept integer and pointer types of width at most 128 bits. Whether an access is lock-free is a target property resolved at lowering (a target without a 128-bit atomic uses a lock or a library routine; the result is the same). The behaviour of a misaligned atomic access is **PENDING CONVENTION (R8-VBF-12)** (proposed: trap `oob`). Atomics keep their explicit type and order bytes: they have no pointee-derived compact form.

# 11. Vectors

Fixed vector types (`vec`, feature `VECTOR`) and scalable vectors (`svec`, feature `SVEC`) are portable: a lowering legalizes a vector wider than the target supports by splitting or scalarizing; a scalable vector lowers to SVE2 or RVV where present and to a fixed width otherwise ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4).

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `B0` | `vec.splat` | `t v` | `t` | value | broadcast a scalar to every lane of vector type `t` |
| `B1` | `vec.extract` | `v u` | element type | value | lane at the immediate index (below the lane count, rule V12.08) |
| `B2` | `vec.insert` | `v v u` | vector type | value | vector, element, immediate lane index |
| `B3` | `vec.shuffle` | `v v t U` | `t` (vector) | value | two vectors of one type, result type, list `U` of `n` lane immediates each below `2 * lanes` |
| `B4` | `vec.reduce` | `b v` | element type | value | reduction of all lanes; operation byte of Section 11.1 |
| `B5` | `vec.gather` | `t v v v v` | `t` | value | result type, base pointer, index vector, mask vector, pass-through vector |
| `B6` | `vec.scatter` | `v v v v` | `void` | effect | value vector, base pointer, index vector, mask vector |
| `B7` | `vec.maskedload` | `t v v v m` | `t` | value | result type, base pointer, mask vector, pass-through |
| `B8` | `vec.maskedstore` | `v v v m` | `void` | effect | value, base pointer, mask vector |
| `B9` | `vec.select` | `v v v` | vector type | value | lane-wise select: mask vector, a, b |

Masks are integer vectors (all ones for true), the further vector operations (arithmetic, compare, widening, dot products, conversions, shuffles) use extension opcodes `100` to `157` (byte `FE` then the ULEB), and the exact rules are in [`27-atomic-and-vector-operations.md`](27-atomic-and-vector-operations.md).

`vec.extract` and `vec.insert` address lanes of a **vector**; `extract` and `insert` of Section 9.3 address fields and elements of a struct or array **value**.

## 11.1 Reduction operation byte

| Byte | Operation | Byte | Operation |
| :-: | :--- | :-: | :--- |
| 0 | `add` | 7 | `umax` |
| 1 | `mul` | 8 | `fadd` (ordered, lane 0 first) |
| 2 | `and` | 9 | `fadd.fast` (unordered tree) |
| 3 | `or` | 10 | `fmul` |
| 4 | `xor` | 11 | `fmin` |
| 5 | `smin` | 12 | `fmax` |
| 6 | `smax` | 13 | `umin` |

Reductions of floats are ordered unless the byte says `fast`; the ordering rule is what keeps results identical across targets.

# 12. Calls

| Opcode | Mnemonic | Template | Result | `dest_class` | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `C0` | `call` | `X L` | result type of the entity's `fn` type | value, or effect for a `void` result | direct call of a function entity: a local function, an imported function or native, or a variant set |
| `C1` | `call.ind` | `v t L` | result of `t` | value, or effect for a `void` result | indirect call through a pointer value with function type `t` |

Implementation (`call.ind`): operands `v t L` in this order (callee value, function type, argument values); typing rule V12.04 (the type operand is a function type, the callee value has type `ptr<t, tier 2>` as produced by `faddr`, the argument count and types equal the parameters, the result is the result type of `t`, none for `void`); the operation is not pure; the inliner never inlines through it, a function that contains it is not inlined, and dead code elimination keeps every `faddr` target because the entity operand is a reference like `call`. Text form: `(%v0, %t1, %v2) -> %v3 : call.ind`.

`C2 call.imp` is **removed**: an imported function or native is an entity and is called with `call`; for a native the capability class (the `cap` byte of its entity row) is checked. Byte `C2` is reserved.

The calling convention is **not** part of the call: the callee's entity row states `ABI_C` or the Vetra convention, and the back end applies the target ABI (SysV AMD64, Win64, AAPCS64, ...) to the abstract signature ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 3). Argument count and types must match the callee type exactly; a `fnvar` callee accepts extra arguments after the fixed ones, each of a scalar or pointer type. A call whose callee returns `never` must be the last operation before `unreachable` or a terminator that does not use its result. A call is never pure for the dead-code rule: an unused call result does not remove the call.

# 13. Terminators, Traps and Exceptions

| Opcode | Mnemonic | Template | `dest_class` | Feature | Semantics |
| :-: | :--- | :--- | :-: | :-: | :--- |
| `00` | `ret` | `v` | control | - | return the value; **always has the operand** (finding F17: the instruction length no longer depends on the function type) |
| `0B` | `ret.void` | none | control | - | return from a function whose result type is `void` |
| `0C` | `ret.i` | `s` | control | - | return the constant `s` as the function result; the result type is an integer type of width at most 64 and `s` is representable as signed |
| `01` | `br` | `E` | control | - | unconditional jump |
| `02` | `brif` | `v E E` | control | - | condition (`i1`), then edge, else edge |
| `03` | `switch` | `v E u (s E)*` | control | - | selector, default edge, case count, then cases (value, edge) in ascending value order |
| `04` | `unreachable` | none | control | - | traps with `unreachable` (7) |
| `05` | `tailcall` | `X L` | control | - | call whose result is returned; callee result type equals the caller's |
| `06` | `invoke` | `X L E E` | control | `EH` | call with normal edge and unwind edge |
| `07` | `invoke.ind` | `v t L E E` | control | `EH` | indirect `invoke` |
| `08` | `resume` | `v` | control | `EH` | continue unwinding with the exception value |
| `09` | `trap` | `b` | control | - | raise VVM trap reason `b` (Section 13.1) |
| `0A` | `tailcall.ind` | `v t L` | control | - | indirect tail call |

The `invoke` edges follow the derived-parameter rule of [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 6.2: the normal edge defines one extra leading parameter for the call result when the callee result is not `void` (the encoding lists only the explicit arguments, the result is appended by definition); the unwind edge defines exactly one parameter, the exception pointer.

## 13.1 Trap reasons (finding F17)

`trap b` and `trap.if v b` take a reason from the VVM trap table. Defined names:

| Byte | Name | Note |
| :-: | :--- | :--- |
| 1 | `div0` | divisor zero |
| 2 | `overflow` | arithmetic or conversion overflow |
| 3 | `null` | reserved |
| 4 | `align` | reserved |
| 5 | `shift_range` | shift count out of range |
| 6 | `oob` | out of bounds |
| 7 | `unreachable` | |
| 8 to 11 | | as [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 2.1 |

Other values are rejected (`V12.10`).

## 13.2 Fused compare-and-branch

A fused branch is one terminator that is an integer compare and a conditional branch: if `icmp.<pred> a b` holds, the first edge is taken, else the second. It defines **no value** (the `i1` of the unfused form never exists). Template `v v E E` (register form) or `v s E E` (immediate form, the second operand is the constant `s`, representable in the operand type as signed). The operands are integers; version 2.0 does not fuse a pointer comparison (the writer leaves `icmp` plus `brif`).

| Predicate | Register form | Immediate form | Predicate | Register form | Immediate form |
| :--- | :-: | :-: | :--- | :-: | :-: |
| `eq` | `E8` `brcmp.eq` | `F2` `brcmp.eq.i` | `slt` | `EE` `brcmp.slt` | `F8` `brcmp.slt.i` |
| `ne` | `E9` `brcmp.ne` | `F3` `brcmp.ne.i` | `sle` | `EF` `brcmp.sle` | `F9` `brcmp.sle.i` |
| `ult` | `EA` `brcmp.ult` | `F4` `brcmp.ult.i` | `sgt` | `F0` `brcmp.sgt` | `FA` `brcmp.sgt.i` |
| `ule` | `EB` `brcmp.ule` | `F5` `brcmp.ule.i` | `sge` | `F1` `brcmp.sge` | `FB` `brcmp.sge.i` |
| `ugt` | `EC` `brcmp.ugt` | `F6` `brcmp.ugt.i` | | | |
| `uge` | `ED` `brcmp.uge` | `F7` `brcmp.uge.i` | | | |

All twenty are `dest_class` control and have no feature. MEASURED for `convert.vtra`: 64 compare-and-branch sites, 53 of them immediate; the register form saves 141 bytes and the immediate form a further 107 bytes of the re-encoded body ([`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md)).

# 14. Domain Operations: `$vmem`, `$async`, `$pl`, State Machines, Secrets

These operations carry the first-class domain constructs that VIR retains ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.2) so a back end can lower them for its target. Operand shapes follow the VIR examples; operations without an example in the engine documents are marked **PENDING CONVENTION (R8-VBF-13)**: their operand typing is the minimal one needed for decoding and is to be replaced by the engine's op-level specification when it exists. The remainder of R8-VBF-13 after the `stmac.step` decision is **PENDING CONVENTION (R14-VBF2-14)**.

| Opcode | Mnemonic | Template | Result | `dest_class` | Feature | Class | Semantics |
| :-: | :--- | :--- | :--- | :-: | :-: | :-: | :--- |
| `D0` | `buf.shift.left` | `v v` | `void` | effect | - | COMPUTE | shift the buffer pointed to by the first operand by `elements` (`intptr`) elements |
| `D1` | `buf.shift.right` | `v v` | `void` | effect | - | COMPUTE | |
| `D2` | `buf.rot.left` | `v v` | `void` | effect | - | COMPUTE | rotate |
| `D3` | `buf.rot.right` | `v v` | `void` | effect | - | COMPUTE | |
| `D4` | `tc.route` | `v v u` | `void` | effect | `ASYNC` | ASYNC | route a packet through a traffic controller handle at priority lane `u` (0, 1, 2 for `$p0`, `$p1`, `$p2`) |
| `D5` | `cache.prefetch` | `v b b` | `void` | effect | - | COMPUTE | pointer, level (1 to 3), intent (0 read, 1 write); a hint only |
| `D6` | `cache.clwb` | `v` | `void` | effect | - | COMPUTE | write back one cache line; semantics on a target without it: no-op where the target is coherent, otherwise the equivalent |
| `D7` | `cache.stream_store` | `v v` | `void` | effect | - | COMPUTE | non-temporal store (pointer, value) |
| `D8` | `ct.select` | `v v v` | `T` | value | `CT` | COMPUTE | constant-time select by an all-ones or all-zero mask; **never lowered to a branch** |
| `D9` | `mem.wipe` | `v v` | `void` | effect | `CT` | COMPUTE | zero `len` bytes; side effect always, never deleted or merged |
| `DA` | `async.spawn` | `X L` | `handle<result>` | value | `ASYNC` | ASYNC | start the function entity as an asynchronous task |
| `DB` | `async.await` | `v` | the handle's element type | value, or effect for `void` | `ASYNC` | ASYNC | wait for the handle (non-blocking suspension in the runtime) |
| `DC` | `async.ack` | `v` | `void` | effect | `ASYNC` | ASYNC | acknowledge completion of a handle |
| `DD` | `intr.raise` | `v` | `void` | effect | `ASYNC` | SYNC-GATE (top half only) | raise interrupt vector (`intptr`) |
| `DE` | `vmem.alloc` | `b v u` | `ptr<i8, tier b>` | value | `VMEM` | ASYNC | tier, size (`intptr`), alignment (power of two) |
| `DF` | `vmem.free` | `v` | `void` | effect | `VMEM` | ASYNC | |
| `E0` | `vmem.migrate` | `v b` | `handle<void>` | value | `VMEM` | ASYNC | move the allocation to the given tier |
| `E1` | `vmem.pin` | `v` | `void` | effect | `VMEM` | SYNC-GATE | page-table commit |
| `E2` | `vmem.unpin` | `v` | `void` | effect | `VMEM` | SYNC-GATE | |
| `E3` | `stmac.step` | `u v v` | `void` | effect | `GRAPH` | SYNC-GATE (single CAS commit) | graph index (a row of `GRPH`, [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md)), state pointer, event; changes its v1 template `v v`; closes R8-VBF-13 for `stmac.step` only |
| `E4` | `chan.send` | `v v` | `void` | effect | `ASYNC` | ASYNC | channel, value; **PENDING CONVENTION (R8-VBF-13)** |
| `E5` | `chan.recv` | `t v` | `t` | value | `ASYNC` | ASYNC | result type, channel; **PENDING CONVENTION (R8-VBF-13)** |
| `E6` | `routine.spawn` | `X L` | `handle<result>` | value | `ASYNC` | ASYNC | start a `$routine` entity; **PENDING CONVENTION (R8-VBF-13)** |
| `E7` | `routine.yield` | none | `void` | effect | `ASYNC` | ASYNC | yield at a safepoint; **PENDING CONVENTION (R8-VBF-13)** |

## 14.1 `$vmem`

The tier byte is `0` to `5` (`$tier0_cache` .. `$tier5_storage`); any use of a tier other than 0 requires `VMEM`. A target that lacks a tier maps it to the nearest existing one according to its `$vmem` tier mapping in [`../../vetra/targets.md`](../../vetra/targets.md) Section 2; a target that cannot honour `vmem.pin` of a device tier refuses the module with `ERR_COMP_UNSUPPORTED_TARGET`.

## 14.2 `$async` and `$pl`

`async.*`, `routine.*`, `chan.*` and `tc.*` express the Hyper-Async model; a `$pl` pipeline is lowered to these operations plus loop hints before VBF is written (the explicit prev and next links of state machines and pipelines live in `GRPH`, never in the instruction stream); stage-level lowering to GPU kernels is a back-end matter ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 5). `async.await` is non-blocking suspension in the runtime and a continuation in a lowered state machine; neither a blocking wait nor a scheduler is specified in the format.

## 14.3 Secrets

`ct.select` and `mem.wipe` survive optimization in count (monotonic non-decreasing), as the VIR verifier requires. The `$const_time` region and `secret` qualification are **not** representable in version 2.0: **PENDING CONVENTION (R8-VBF-15)**; until then a lowering must treat functions containing `ct.select` or `mem.wipe` conservatively (no branch on a value derived from a `ct.select` mask).

# 15. Intrinsics and Target Operations

VBF has **no target intrinsics** (no operation names an x86, AArch64, PTX or other instruction). Operations that exist only on some targets are expressed as portable operations that the lowering matches to instructions: `fma` (to `vfmadd`, `fmadd`), `popcnt`, `clz`, `ctz`, `bext`/`bdep`, `rotl`/`rotr`, `bswap`, `mulhi`, `vec.reduce`, matrix tiles as `vec` or `array` operations lowered by the tensor engine to AMX, SME, tensor cores or MXUs. A source-level target intrinsic is accepted only inside a function variant guarded by a target predicate ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6), whose body is then written in portable operations or imports a native. The compact, immediate, fused and check forms of this version are portable operations as well: each has a defined expansion into the general forms, and a back end may re-fuse them.

# 16. Opcode Map Summary

Opcode `FF` is invalid; `FE` is the extension prefix (a `ULEB` extended opcode follows); every byte not listed is reserved and rejected. Reserved bytes: `0D` to `0F`, `17`, `1D` to `1F`, `3E`, `3F`, `C2`, `FC`, `FD` and every byte not in the table (`17` and `C2` are the removed `iaddr` and `call.imp`).

| Range | Operations | Family | Section | Change against v1 |
| :-: | :--- | :--- | :-: | :--- |
| `00` to `0A` | `ret v`, `br E`, `brif v E E`, `switch`, `unreachable`, `tailcall X L`, `invoke X L E E`, `invoke.ind`, `resume`, `trap b`, `tailcall.ind` | terminators | 13 | `ret` always has `v`; edges changed; callee `X` |
| `0B`, `0C` | `ret.void`, `ret.i s` | terminators | 13 | new |
| `10` to `16` | `iconst`, `iconst.wide`, `fconst`, `zero`, `cref`, `gaddr X`, `faddr X` | constants and addresses | 3 | `17 iaddr` removed |
| `18` to `1C` | `iconst.8`, `iconst.16`, `iconst.32`, `iconst.64`, `iconst.ptr` | compact constants | 3 | new |
| `20` to `3B` | add, sub, mul in `wrap`/`ovf`/`sat` forms, `neg.wrap`, `udiv`, `sdiv`, `urem`, `srem`, `mulhi`, `mul.wide`, carry ops | integer arithmetic | 4 | unchanged |
| `3C`, `3D` | `sdiv.fl`, `srem.fl` | floor division | 4 | new |
| `40` to `52` | bitwise, shifts, bit manipulation | bitwise | 5 | unchanged |
| `58` to `63` | `icmp.eq` .. `icmp.sge`, `fcmp`, `select` | comparison and select | 6 | unchanged |
| `68` to `71` | floating point | floating point | 7 | unchanged |
| `78` to `83` | `trunc`, `zext`, `sext`, float conversions, `bitcast`, `ptrtoint`, `inttoptr` | conversions | 8 | `intptr` rule |
| `88` to `97` | `load t v m`, `store v v m`, `gep.field`, `gep.elem` (signed index), `gep.byte`, memcpy family, `alloca`, layout, assume, target | memory, general forms | 9 | `alloca` entry-block rule |
| `98` to `A9` | atomics and fences | atomics | 10 | unchanged |
| `AA` to `AF` | `load.n`, `store.n`, `store.i`, `gep.field.p`, `gep.elem.ps`, `gep.elem.pu` | compact memory | 9.2 | new |
| `B0` to `B9` | vectors | vectors | 11 | unchanged |
| `BA` to `BF` | `gep.elem.u`, `extract`, `insert`, `bounds`, `trap.if`, `ptrcast` | checks, aggregates, cast | 9.3 | new |
| `C0`, `C1` | `call X L`, `call.ind` | calls | 12 | `C2 call.imp` removed |
| `C3` to `CF` | `add.i`, `sub.i`, `mul.i`, `and.i`, `or.i`, `xor.i`, `shl.i`, `lshr.i`, `ashr.i`, `udiv.i`, `sdiv.i`, `urem.i`, `srem.i` (all `v s`) | immediate arithmetic | 4.1 | new |
| `D0` to `E7` | domain operations | domain | 14 | `E3 stmac.step u v v` |
| `E8` to `F1` | `brcmp.<pred>` (`v v E E`) | fused compare and branch, register | 13.2 | new |
| `F2` to `FB` | `brcmp.<pred>.i` (`v s E E`) | fused compare and branch, immediate | 13.2 | new |
| `FC`, `FD` | reserved | | | |
| `FE` | extension prefix (`ULEB` extended opcode follows) | | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 10 | |
| `FF` | invalid | | | |

Count: terminators 13, fused branches 20, constants and addresses 12 (7 general, 5 compact), integer arithmetic 43 (28 v1, 2 floor, 13 immediate), bitwise 19, compare 12, float 10, conversions 12, memory and checks 28 (16 v1, 6 compact, 6 checks, aggregates, cast), atomics 18, vectors 10, calls 2, domain 24; total **223** assigned operations (the 171 of version 1, minus `iaddr` and `call.imp` = 169, plus 2 terminator forms, 5 compact constants, 2 floor operations, 6 compact memory operations, 6 check, aggregate and cast operations, 13 immediate operations and 20 fused branches).

# 17. Unified 64-Bit (8-Byte) Classifier & Consolidated Domain Mapping

When operations, control signals, or container directives are emitted as unified 64-bit (8-byte) VBF/DCVBF words (UVCF `Domain 26` subtype `3`, `N = 64`), every word has the framing `[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]` (canonical table in `.dmp/.vbf/operational-bytecodes-v14.xlsx` `Header Classifier` & `VBF & DCVBF Spec` Tables 1 & 4–12):

| Classifier (`Byte 7`) | Band / Domain | Mapping & Semantics |
| :-: | :--- | :--- |
| `0x00` | Error Band & Diagnostics | `[0x00:8 | ns:24 | local:32]`, `err.vrg`, `ns` `0..16777215` |
| `0x01` | Signals, Syscalls, `SIGTERM` & Interrupts | 3B ~1–10 cycle Ring-0<->3 Fast-Ctrl for `__pipeline__`/`__vetragot__`/`__vctrl__` governing `n >> 10,000` serial/parallel async tasks + 4B bands/wave desc |
| `0x02` | `$vmem` Control | `TIER_ID`, `VMEM_OP`, `SYNC_GATE`, `RESIDENCY_STATE`, `POLICY_FLAGS`, `ADDR_MODE`, `PKEY_DOMAIN`, `GOT_EPOCH_LOW4` + `[tenant:12 | extent:20]` |
| `0x03` | Dunder Objects & Kernels Registry | **108** Phase-0 `__xxx__` dunders (71 core `0x0..0xA` + 37 extended `0xB..0xF`, IDs `0x0001..0x0F07`) + CPU/GPU/TPU/VSEAL/VRE/Autograd/Polyglot kernels |
| `0x04` | Translational Engine | Forward Foreign->VBF/DCVBF->Machine Code; Reverse Vetra/VBF/DCVBF->Target Source->Compile & Exec |
| `0x05–0x1F` | System Reserved | `27` reserved system slots |
| `0x20` | Consolidated Domain: Core / ALU / Control / Containers | Maps the v2.0 core integer, bitwise, compare, memory, call, and terminator operations (Sections 3–6, 8–10, 12–13) |
| `0x21` | Consolidated Domain: `D_32` Dtypes | Canonical `D_32` dtype descriptors |
| `0x22` | Consolidated Domain: IO / Formatting | Native IO and formatting operations |
| `0x23` | Consolidated Domain: Math / Science / Automata / Engines | Float, vector, `$tensor`/`$poly`/`$vec`/`$mat`, and `adv-math-calc` analytical operations |
| `0x24` | Consolidated Domain: Fixed Constants | Fixed constants `0x0000–0x00CF` |
| `0x25` | Consolidated Domain: Keywords & Dollar-Words Registry | Non-container/non-constant `$`-words & keywords across 11 banks (`0x0..0xA`: `$alias`, `$break`, `$continue`, `$async`, `$sync`, `$overload`, `$dec`, `$@`, `$before`/`$after`/`$around`/`$proceed`, `@add`/`@chg`/`@rm`, etc.; excludes containers, constants, dtypes, dunders, errors, `$start`/`$end`) |
| `0x26–0x7F` | Free System Expansion | `90` expansion slots |
| `0x80` | Custom User-Defined Interrupts | `Ring-3 <-> Ring-3` + mandatory `0x80 -> 0x01` dependency chaining for `Ring-0 <-> Ring-3` |
| `0x81` | DCVBF Comments, Docstrings, Trivia & Recovery | `RTRV`/`RLIT`/`RSRC`/`RTX2`, `O(1)` strippable |
| `0x82` | Dynamic Packages, Imports & Management | Per-code/task; Pure Vetra, Mixed, Pure Foreign |
| `0x83` | Dynamic Imports & Symbol Bindings | `IMPI`/`FRIT`/`RIMP`, dead-import eliminated |
| `0x84` | Dynamic Modules & Containers | `$mod`/`$struct`/`$cls`/`$fn`/`$trait`/`$enum`/`$stmac`/`$pl`/`$ppl`/Foreign `PGLM`/`GPUM` + `SEMH` analytical signature binding |
| `0x85–0xFF` | Dynamic Workspace, 3rd-Party, FFI & JIT | Workspace (`27`), 3rd-Party Packages, FFI/Plugins & JIT/Ephemeral Extensions |

**Reserved 4-Byte Scope Delimiter Payloads (Bytes 3..0, Bytecode-Only):**
- `0xFF 0xFF 0xFF 0xFE` (`0xFFFFFFFE`, `$start`): Opens a loop, conditional, or `0x84` container body in VBF/DCVBF (`MSB 0x20`, header `[kind:2 | scope_idx:22]`).
- `0xFF 0xFF 0xFF 0xFF` (`0xFFFFFFFF`, `$end`): Closes the matching loop, conditional, or `0x84` container body (`MSB 0x20`, header `[kind:2 | scope_idx:22]`).
- **Global exclusion**: `0xFFFFFFFE` and `0xFFFFFFFF` are never allocated as `payload_idx` (`0x0000_0001..0xFFFF_FFFD` allocatable) and are rejected if written in `.vtra` source (`E0814_RESERVED_BYTECODE_MARKER`).

### MSB `0x03` Canonical 108-Entry Dunder Registry (`0x0001..0x0F07`)

Every Phase-0 `__xxx__` dunder singleton is encoded under MSB `0x03` (`OBJ_KIND=0`, `LIFECYCLE_OP[52:50]`, `PRIV_SCOPE[49:48]`, `WIDTH_OR_ARCH[47:45]`, `DET_SEAL[44:42]`, `EXEC_CLASS[41:40]`, `DOMAIN_BANK[39:36]`, `ABI_REV[35:32]`, `dunder_id[31:0] = (bank << 8) | local_id`):
- **Core Banks (`0x0..0xA` — 71 entries)**: `0x0` Compiler (`0x0001..0x0009`), `0x1` Executor/Ring-0 (`0x0101..0x0104`, incl. mandatory `__pipeline__` & `__vctrl__`), `0x2` Traffic Controller (`0x0201..0x0202`), `0x3` Hardware/PU (`0x0301`), `0x4` Interpreter/VM (`0x0401..0x0403`), `0x5` Debugger (`0x0501..0x0503`), `0x6` `$vmem`/VMMU/`__vetragot__` (`0x0601..0x060B`), `0x7` Autograd (`0x0701..0x0708`), `0x8` Network (`0x0801..0x0808`), `0x9` Database (`0x0901..0x0908`), `0xA` `.vtramk` Build (`0x0A01..0x0A0E`).
- **Extended Engine Banks (`0xB..0xF` — 37 entries)**: `0xB` Agentic Chain & Graph (`0x0B01..0x0B08`), `0xC` Cache Engine (`0x0C01..0x0C08`), `0xD` DSA Engine (`0x0D01..0x0D08`), `0xE` Modern Agent Orchestration (`0x0E01..0x0E06`), `0xF` Swarm/DCompute/Mesh (`0x0F01..0x0F07`).

# 18. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`17-textual-form-vbfs.md`](17-textual-form-vbfs.md) · [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) · [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md)
