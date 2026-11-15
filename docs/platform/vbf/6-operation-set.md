# VBF OPERATION SET

- **NOTE**: This file defines every VBF operation: its opcode byte, operand template, result type and semantics. The operation names are those of the VIR instruction catalog ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4); the VBF set resolves the build-profile-dependent flags of VIR (`.nsw`, `.nuw`, `.ovf`, `.wrap`, `.sat`, shift-count behaviour) into distinct operations so that **the meaning of an operation never depends on the profile or the target**. Status: **DESIGN**.
- **NOTE (no undefined behaviour)**: VBF has no `undef`, no `poison`, no undefined behaviour and no unspecified result. Every operation either has a defined result for every input or raises a defined trap (the numbers of the VVM trap table, [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 2.1). The compilation engine states the same rule for VIR ("Vetra defines overflow, shifts, out-of-range float->int ...", Section 16.3 item 8).
- **NOTE (opcode stability)**: an opcode byte once assigned in a released minor keeps its mnemonic, template and semantics forever (the rule of [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 3.2). Unassigned bytes are reserved and rejected.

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
17. [Cross-Links](#17-cross-links)

---

# 1. Conventions

| Convention | Rule |
| :--- | :--- |
| type of an operation | derived from the operation and operand types; the table's **Result** column states the rule; `T` is the type of the first value operand |
| lane-wise | arithmetic, bitwise, shift, comparison, conversion and select operations accept `vec` or `svec` operands (all operands the same type) and apply lane by lane; a comparison on vectors yields a vector of `i1` with the same lane count |
| signedness | integers carry none; the operation says (`s`, `u`) |
| width | `N` is the bit width of integer type `T` |
| derived types | a result type that is not named by any operand need not occur in `TYPS`; the verifier compares types structurally |
| traps | `div0` 1, `overflow` 2, `shift_range` 5, `oob` 6, `unreachable` 7 and the others of the VVM table; a trap is exact and terminates the current routine (the VM and native back ends deliver it as in [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) Section 3) |
| feature | the required feature bit of [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 7.2 that must be declared when the operation is used; `-` means none |
| execution class | `ASYNC`, `COMPUTE` or `SYNC-GATE` of the operation (the platform terms of [`../0-index.md`](../0-index.md) Section 5) appears in Section 14 |

# 2. Operand Templates

| Letter | Meaning | Encoding |
| :-: | :--- | :--- |
| `v` | value operand | `ULEB` distance ([`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 4) |
| `t` | type id | `ULEB` |
| `s` | signed immediate | `SLEB` |
| `u` | unsigned immediate | `ULEB` |
| `b` | byte immediate | `u8` |
| `B` | block index | `ULEB` |
| `E` | edge: block, argument count, arguments | `ULEB ULEB (ULEB)*` |
| `F` | function id (index into `FUNC`) | `ULEB` |
| `G` | global id | `ULEB` |
| `I` | import index | `ULEB` |
| `C` | constant pool index | `ULEB` |
| `L` | value list: count then values | `ULEB (ULEB)*` |
| `m` | memory flags byte | `u8`, Section 9.1 |
| `f` | floating-point flags byte | `u8`, Section 7.1 |
| `o` | memory order byte | `u8`, Section 10.1 |

# 3. Constants and Addresses

| Opcode | Mnemonic | Template | Result | Feature | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `10` | `iconst` | `t s` | `t` (integer type of width at most 64) | - | integer constant; the value is truncated to the width by sign extension rules: it must be representable in `t` as signed or as unsigned (a value outside both is rejected) |
| `11` | `iconst.wide` | `t u bytes(n)` | `t` | `WIDEINT` if `N > 128` | integer wider than 64 bits; `n` bytes, two's complement little-endian, minimal length |
| `12` | `fconst` | `t bytes(w)` | `t` (float) | `FLOATX` for f80, f128 | float bit pattern, `w` = 2, 2, 4, 8, 10, 16 by kind |
| `13` | `zero` | `t` | `t` | - | all-zero value of any sized type |
| `14` | `cref` | `C` | type of the pool entry | - | value of a constant pool entry (aggregate, data address) |
| `15` | `gaddr` | `G` | `ptr<T, tier>` of the global | - | address of a global |
| `16` | `faddr` | `F` | `ptr<fn type, tier 2>` | - | address of a defined function |
| `17` | `iaddr` | `I` | `ptr` to the import's type | - | address of an imported function or data object |

A constant that is used once in a block is written inline; a constant used in several blocks may be defined in the block that dominates the uses. The canonical writer does not hoist or duplicate constants beyond what the producing optimizer emitted ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 5).

# 4. Integer Arithmetic

Arithmetic modes are explicit. `wrap` returns the low `N` bits. `ovf` traps with `overflow` (2) when the mathematical result does not fit. `sat` clamps to the representable range. `s` and `u` select the interpretation.

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `20` | `add.wrap` | `v v` | `T` | wrapping add |
| `21` | `add.ovf.s` | `v v` | `T` | signed add, trap on overflow |
| `22` | `add.ovf.u` | `v v` | `T` | unsigned add, trap on carry out |
| `23` | `add.sat.s` | `v v` | `T` | signed saturating add |
| `24` | `add.sat.u` | `v v` | `T` | unsigned saturating add |
| `25` | `sub.wrap` | `v v` | `T` | wrapping subtract |
| `26` | `sub.ovf.s` | `v v` | `T` | signed subtract, trap on overflow |
| `27` | `sub.ovf.u` | `v v` | `T` | unsigned subtract, trap on borrow |
| `28` | `sub.sat.s` | `v v` | `T` | signed saturating subtract |
| `29` | `sub.sat.u` | `v v` | `T` | unsigned saturating subtract |
| `2A` | `mul.wrap` | `v v` | `T` | wrapping multiply |
| `2B` | `mul.ovf.s` | `v v` | `T` | signed multiply, trap on overflow |
| `2C` | `mul.ovf.u` | `v v` | `T` | unsigned multiply, trap on overflow |
| `2D` | `mul.sat.s` | `v v` | `T` | signed saturating multiply |
| `2E` | `mul.sat.u` | `v v` | `T` | unsigned saturating multiply |
| `2F` | `neg.wrap` | `v` | `T` | two's complement negate, wrapping |
| `30` | `udiv` | `v v` | `T` | unsigned divide; divisor 0 traps `div0` (1) |
| `31` | `sdiv` | `v v` | `T` | signed divide, **truncating toward zero**; divisor 0 traps `div0` (1); minimum value divided by `-1` traps `overflow` (2) |
| `32` | `urem` | `v v` | `T` | unsigned remainder; divisor 0 traps `div0` |
| `33` | `srem` | `v v` | `T` | signed remainder with the sign of the dividend; divisor 0 traps `div0`; minimum value by `-1` traps `overflow` |
| `34` | `mulhi.s` | `v v` | `T` | high `N` bits of the signed `2N`-bit product |
| `35` | `mulhi.u` | `v v` | `T` | high `N` bits of the unsigned product |
| `36` | `mul.wide.s` | `v v` | `i2N` | full signed product |
| `37` | `mul.wide.u` | `v v` | `i2N` | full unsigned product |
| `38` | `add.carry.sum` | `v v v` | `T` | `a + b + c` wrapping; third operand is `i1` |
| `39` | `add.carry.out` | `v v v` | `i1` | carry out of `a + b + c` |
| `3A` | `sub.borrow.diff` | `v v v` | `T` | `a - b - c` wrapping |
| `3B` | `sub.borrow.out` | `v v v` | `i1` | borrow out of `a - b - c` |

The rounding of `sdiv` and `srem` is fixed here as truncation (C semantics); the floor division of the Vetra language is lowered by the front end to `sdiv` plus an adjustment. The compilation engine does not state the rounding of its `sdiv`: **PENDING CONVENTION (R8-VBF-11)** asks that engine to adopt this definition. The VM lowering adapts to the VVM `FLOORDIV_I64` ([`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) Section 4). A multi-limb expansion of integers wider than 64 bits is a lowering concern (`adc`/`sbb` chains), not a VBF concern ([`14-lowering-to-backends.md`](14-lowering-to-backends.md)).

# 5. Bitwise, Shift and Bit Manipulation

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `40` | `and` | `v v` | `T` | bitwise and |
| `41` | `or` | `v v` | `T` | bitwise or |
| `42` | `xor` | `v v` | `T` | bitwise xor |
| `43` | `not` | `v` | `T` | bitwise complement |
| `44` | `shl.def` | `v v` | `T` | shift left; count (unsigned, type `T`) at least `N` gives 0 |
| `45` | `lshr.def` | `v v` | `T` | logical shift right; count at least `N` gives 0 |
| `46` | `ashr.def` | `v v` | `T` | arithmetic shift right; count at least `N` gives the sign fill |
| `47` | `shl.trap` | `v v` | `T` | as `shl.def` but count at least `N` traps `shift_range` (5) |
| `48` | `lshr.trap` | `v v` | `T` | as `lshr.def`, traps |
| `49` | `ashr.trap` | `v v` | `T` | as `ashr.def`, traps |
| `4A` | `rotl` | `v v` | `T` | rotate left by count modulo `N` |
| `4B` | `rotr` | `v v` | `T` | rotate right by count modulo `N` |
| `4C` | `popcnt` | `v` | `T` | number of one bits |
| `4D` | `clz` | `v` | `T` | leading zeros; `N` for input 0 |
| `4E` | `ctz` | `v` | `T` | trailing zeros; `N` for input 0 |
| `4F` | `bswap` | `v` | `T` | byte reversal; `N` a multiple of 16 |
| `50` | `bitrev` | `v` | `T` | bit reversal |
| `51` | `bext` | `v v` | `T` | parallel bit extract (mask second operand) |
| `52` | `bdep` | `v v` | `T` | parallel bit deposit |

The producer chooses `.def` or `.trap` from the build profile (`$release` uses `.def`, `$dev` uses `.trap`, as the compilation engine's catalog states); the choice is thereby part of the module, not of the lowering.

# 6. Comparison and Select

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `58` | `icmp.eq` | `v v` | `i1` | equal |
| `59` | `icmp.ne` | `v v` | `i1` | not equal |
| `5A` | `icmp.ult` | `v v` | `i1` | unsigned less |
| `5B` | `icmp.ule` | `v v` | `i1` | unsigned less or equal |
| `5C` | `icmp.ugt` | `v v` | `i1` | unsigned greater |
| `5D` | `icmp.uge` | `v v` | `i1` | unsigned greater or equal |
| `5E` | `icmp.slt` | `v v` | `i1` | signed less |
| `5F` | `icmp.sle` | `v v` | `i1` | signed less or equal |
| `60` | `icmp.sgt` | `v v` | `i1` | signed greater |
| `61` | `icmp.sge` | `v v` | `i1` | signed greater or equal |
| `62` | `fcmp` | `b v v` | `i1` | floating-point compare; predicate byte of Section 6.1 |
| `63` | `select` | `v v v` | type of the second operand | `cond ? a : b`; both arms are evaluated (no side effects); `cond` is `i1` or a vector of `i1` |

`icmp` also compares pointers of the same type (equality and unsigned order of the target address).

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

Ordered predicates are false when either operand is NaN (the compilation engine's example: "ordered greater-than: false if either operand is NaN").

# 7. Floating Point

Default semantics are strict IEEE 754 with round-to-nearest-even: no reassociation, no contraction of multiply and add into a fused operation unless the `f` byte permits it.

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `68` | `fadd` | `f v v` | `T` | add |
| `69` | `fsub` | `f v v` | `T` | subtract |
| `6A` | `fmul` | `f v v` | `T` | multiply |
| `6B` | `fdiv` | `f v v` | `T` | divide (division by zero is the IEEE result, not a trap) |
| `6C` | `frem` | `f v v` | `T` | remainder with the sign of the dividend (the `fmod` convention) |
| `6D` | `fma` | `f v v v` | `T` | fused multiply-add with a single rounding; a target without hardware fma must emulate exactly |
| `6E` | `fneg` | `v` | `T` | sign flip (exact, no rounding) |
| `6F` | `fabs` | `v` | `T` | absolute value (exact) |
| `70` | `fsqrt` | `f v` | `T` | square root |
| `71` | `fcvt` | `t v` | `t` | float to float conversion (extension exact, truncation round to nearest even) |

## 7.1 Floating-point flags byte `f`

| Bit | Name | Meaning |
| :-: | :--- | :--- |
| 0 | `contract` | a multiply feeding an add may be fused (the `contract` flag of VIR) |
| 1 | `fast` | reassociation and reciprocal rewriting allowed (implies `contract`); the producer sets it only from an explicit `$fenv` or attribute permission |
| 2 to 7 | reserved | zero |

Target-dependent rounding modes and `$fenv` environment changes are not operations of version 1: **PENDING CONVENTION (R8-VBF-14)**.

# 8. Conversions

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `78` | `trunc` | `t v` | `t` | integer narrowing (drop high bits) |
| `79` | `zext` | `t v` | `t` | zero extension |
| `7A` | `sext` | `t v` | `t` | sign extension |
| `7B` | `fptoui` | `t v` | `t` | float to unsigned; out of range or NaN traps `overflow` (2) |
| `7C` | `fptosi` | `t v` | `t` | float to signed; out of range or NaN traps `overflow` |
| `7D` | `fptoui.sat` | `t v` | `t` | saturating; NaN gives 0 |
| `7E` | `fptosi.sat` | `t v` | `t` | saturating; NaN gives 0 |
| `7F` | `uitofp` | `t v` | `t` | unsigned to float, round to nearest even |
| `80` | `sitofp` | `t v` | `t` | signed to float, round to nearest even |
| `81` | `bitcast` | `t v` | `t` | reinterpret between types of equal bit size, both integer, float or vector (never a pointer) |
| `82` | `ptrtoint` | `v` | `intptr` | pointer to pointer-sized integer |
| `83` | `inttoptr` | `t v` | `t` (pointer) | pointer-sized integer to pointer; `$unsafe` source construct; bounds and tier are not checked |

`bitcast` between a vector and an integer observes the lane order of the **element index** (lane 0 is the lowest-numbered bits of the integer in a little-endian interpretation); a lowering for a big-endian target adjusts. This is the one place where byte order is visible in the operation set; modules that use it for sizes other than whole-vector copies are target-specialized (feature `SPEC`, [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 8).

# 9. Memory and the Memory Model

VBF's memory model is that of Vetra's `$vmem` ([`../../engines/memory-safety.md`](../../engines/memory-safety.md), [`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](../vvm/6-memory-model-vmem-heap-stacks-and-safety.md)): typed pointers carry a tier tag `0..5`; the tag is an abstract annotation, and the 256-bit pointer format of the memory-safety engine is a lowering detail. Plain loads and stores are **non-atomic**: a data race on non-atomic accesses is a program error that the type system (`Send`/`Sync`, ownership) prevents in safe code, and the atomic operations of Section 10 define the ordering. There is no undefined behaviour: safe code cannot produce an out-of-bounds access, and `$unsafe` out-of-bounds accesses trap in `$dev` (`oob`, 6) and are erroneous in `$release` as in the language definition.

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `88` | `load` | `t v m` | `t` | load a value of type `t` through the pointer |
| `89` | `store` | `v v m` | `void` | store the first operand through the pointer in the second |
| `8A` | `gep.field` | `v t u` | pointer to the field | address of field `u` of the struct or union type `t`; same tier as the operand |
| `8B` | `gep.elem` | `v t v` | `ptr<t, tier>` | `ptr + index * sizeof(t)`; the index is `intptr` (signed); the stride is resolved at lowering |
| `8C` | `gep.byte` | `v v` | same pointer type | `ptr + byte offset` (offset `intptr`, signed) |
| `8D` | `memcpy` | `v v v m` | `void` | copy `len` bytes; ranges must not overlap |
| `8E` | `memmove` | `v v v m` | `void` | copy `len` bytes, overlap allowed |
| `8F` | `memset` | `v v v m` | `void` | fill `len` bytes with the `i8` value |
| `90` | `alloca` | `t b` | `ptr<t, tier b>` | one frame slot of type `t`; freed at function exit |
| `91` | `alloca.n` | `t b v` | `ptr<t, tier b>` | `count` frame slots (count `intptr`); count zero gives a unique valid pointer |
| `92` | `layout.size` | `t` | `intptr` | `$sizeof(t)` resolved at lowering |
| `93` | `layout.align` | `t` | `intptr` | `$alignof(t)` resolved at lowering |
| `94` | `layout.offset` | `t u` | `intptr` | offset of field `u` of struct `t`, resolved at lowering |
| `95` | `assume.range.s` | `v s s` | `T` | the same value, asserted to lie in the closed signed range |
| `96` | `assume.range.u` | `v u u` | `T` | the same value, asserted to lie in the closed unsigned range |
| `97` | `target.query` | `b` | `intptr` | a target property folded to a constant at lowering ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 9) |

## 9.1 Memory flags byte `m`

| Bits | Name | Meaning |
| :-: | :--- | :--- |
| 0 to 3 | `align` | `0` to `14`: the pointer is aligned to `2^align` bytes (guaranteed by the producer); `15`: aligned to the natural alignment of the accessed type, resolved at lowering |
| 4 | `volatile` | access must not be elided, merged or reordered with other volatile accesses |
| 5 | `nontemporal` | streaming hint (`cache.stream_store` family); semantics unchanged |
| 6 | `nonnull` | a loaded pointer value is asserted non-null (`!nonnull`) |
| 7 | `noalias` | the address does not alias any other pointer accessed by the function (`!noalias`) |

`!noalias` and `!range` are **assertions**: a violation is erroneous behaviour that a sanitizer build detects ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4, "Debug/meta"); all other flags are semantic hints that cannot change results. A guaranteed alignment greater than the target supports is a lowering error only if the target cannot honour an `align` it was given for an `alloca`-like allocation; for accesses it is simply stronger than needed.

Rules: `store`'s value operand must not be `void`; `load` and `store` types must be sized; loads and stores through pointers whose pointee type disagrees are allowed (pointers are cast-free in VBF): the access type is the `t` of `load` or the type of the stored value, and the access must lie within an object of the program (checked at run time only in checking builds).

# 10. Atomics and Fences

The orders are those of the compilation engine: `relaxed`, `acquire`, `release`, `acqrel`, `seqcst`; `consume` is an alias of `acquire` and is **canonicalized to `acquire`** by the writer. Lowering to x86-64 TSO and to AArch64's weak, multi-copy-atomic model is in [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Sections 5.7 and 6.7.

## 10.1 Order byte `o`

| Byte | Order |
| :-: | :--- |
| 0 | `relaxed` |
| 1 | `acquire` |
| 2 | `release` |
| 3 | `acqrel` |
| 4 | `seqcst` |

| Opcode | Mnemonic | Template | Result | Feature | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `98` | `atomic.load` | `t v o` | `t` | `ATOMIC` | order `relaxed`, `acquire` or `seqcst` |
| `99` | `atomic.store` | `v v o` | `void` | `ATOMIC` | order `relaxed`, `release` or `seqcst` |
| `9A` | `atomic.xchg` | `v v o` | `T` of value | `ATOMIC` | exchange; returns the old value |
| `9B` | `atomic.cmpxchg` | `v v v o o` | `T` of expected | `ATOMIC` | pointer, expected, desired, success order, failure order; returns the old value (success is `old == expected`); the failure order is not `release` or `acqrel` and not stronger than the success order |
| `9C` | `atomic.rmw.add` | `v v o` | `T` | `ATOMIC` | returns the old value; wrapping |
| `9D` | `atomic.rmw.sub` | `v v o` | `T` | `ATOMIC` | |
| `9E` | `atomic.rmw.and` | `v v o` | `T` | `ATOMIC` | |
| `9F` | `atomic.rmw.or` | `v v o` | `T` | `ATOMIC` | |
| `A0` | `atomic.rmw.xor` | `v v o` | `T` | `ATOMIC` | |
| `A1` | `atomic.rmw.nand` | `v v o` | `T` | `ATOMIC` | `~(old & val)` |
| `A2` | `atomic.rmw.smin` | `v v o` | `T` | `ATOMIC` | |
| `A3` | `atomic.rmw.smax` | `v v o` | `T` | `ATOMIC` | |
| `A4` | `atomic.rmw.umin` | `v v o` | `T` | `ATOMIC` | |
| `A5` | `atomic.rmw.umax` | `v v o` | `T` | `ATOMIC` | |
| `A6` | `fence` | `o` | `void` | `ATOMIC` | thread fence of the given order (not `relaxed`) |
| `A7` | `fence.load` | none | `void` | `ATOMIC` | load barrier for hardware and MMIO ordering |
| `A8` | `fence.store` | none | `void` | `ATOMIC` | store barrier |
| `A9` | `fence.full` | none | `void` | `ATOMIC` | full barrier |

Atomic operations accept integer and pointer types of width at most 128 bits. Whether an access is lock-free is a target property resolved at lowering (a target without a 128-bit atomic uses a lock or a library routine; the result is the same). The behaviour of a misaligned atomic access is **PENDING CONVENTION (R8-VBF-12)** (proposed: trap `oob`).

# 11. Vectors

Fixed vector types (`vec`, feature `VECTOR`) and scalable vectors (`svec`, feature `SVEC`) are portable: a lowering legalizes a vector wider than the target supports by splitting or scalarizing; a scalable vector lowers to SVE2 or RVV where present and to a fixed width otherwise ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.4).

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `B0` | `vec.splat` | `t v` | `t` | broadcast a scalar to every lane of vector type `t` |
| `B1` | `vec.extract` | `v v` | element type | lane at the `intptr` index; index at least the lane count traps `oob` (6) |
| `B2` | `vec.insert` | `v v v` | vector type | vector, element, index; out-of-range traps `oob` |
| `B3` | `vec.shuffle` | `v v t u (u)*` | `t` (vector) | two vectors of one type, result type, mask length `n`, `n` lane indices each below `2 * lanes` |
| `B4` | `vec.reduce` | `b v` | element type | reduction of all lanes; operation byte of Section 11.1 |
| `B5` | `vec.gather` | `t v v v m` | `t` | result type, vector of pointers, `i1` mask, pass-through vector |
| `B6` | `vec.scatter` | `v v v m` | `void` | value vector, vector of pointers, mask |
| `B7` | `vec.maskedload` | `t v v v m` | `t` | result type, base pointer, mask, pass-through |
| `B8` | `vec.maskedstore` | `v v v m` | `void` | value, base pointer, mask |
| `B9` | `vec.select` | `v v v` | vector type | lane-wise select with a mask vector |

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

| Opcode | Mnemonic | Template | Result | Semantics |
| :-: | :--- | :--- | :--- | :--- |
| `C0` | `call` | `F L` | result type of the function | direct call of a defined function (or a variant set) |
| `C1` | `call.ind` | `v t L` | result of `t` | indirect call through a pointer value with function type `t` |
| `C2` | `call.imp` | `I L` | result of the import type | call of an imported function or native; for a native the capability class is checked |

The calling convention is **not** part of the call: the callee's `FUNC` or `IMPT` entry states `ABI_C` or the Vetra convention, and the back end applies the target ABI (SysV AMD64, Win64, AAPCS64, ...) to the abstract signature ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 3). Argument count and types must match the callee type exactly; a `fnvar` callee accepts extra arguments after the fixed ones, each of a scalar or pointer type. A call whose callee returns `never` must be the last operation before `unreachable` or a terminator that does not use its result.

# 13. Terminators, Traps and Exceptions

| Opcode | Mnemonic | Template | Feature | Semantics |
| :-: | :--- | :--- | :-: | :--- |
| `00` | `ret` | `v` or none | - | return; the operand is present exactly when the function result is not `void` |
| `01` | `br` | `E` | - | unconditional jump |
| `02` | `brif` | `v E E` | - | condition (`i1`), then edge, else edge |
| `03` | `switch` | `v E u (s E)*` | - | selector, default edge, case count, then cases (value, edge) in ascending value order |
| `04` | `unreachable` | none | - | traps with `unreachable` (7) |
| `05` | `tailcall` | `F L` | - | call whose result is returned; callee result type equals the caller's |
| `06` | `invoke` | `F L E E` | `EH` | call with normal edge and unwind edge |
| `07` | `invoke.ind` | `v t L E E` | `EH` | indirect `invoke` |
| `08` | `resume` | `v` | `EH` | continue unwinding with the exception value |
| `09` | `trap` | `b` | - | raise VVM trap reason `1` to `11`; other values rejected |
| `0A` | `tailcall.ind` | `v t L` | - | indirect tail call |

The `invoke` edges pass **no** arguments on the normal edge except the call result when the callee result is not `void`: the normal edge's first argument is implicitly the call result (the encoding lists only the explicit arguments, the result is appended by definition); the unwind edge passes the exception value as its only argument.

# 14. Domain Operations: `$vmem`, `$async`, `$pl`, State Machines, Secrets

These operations carry the first-class domain constructs that VIR retains ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3.2) so a back end can lower them for its target. Operand shapes follow the VIR examples; operations without an example in the engine documents are marked **PENDING CONVENTION (R8-VBF-13)**: their operand typing is the minimal one needed for decoding and is to be replaced by the engine's op-level specification when it exists.

| Opcode | Mnemonic | Template | Result | Feature | Class | Semantics |
| :-: | :--- | :--- | :--- | :-: | :-: | :--- |
| `D0` | `buf.shift.left` | `v v` | `void` | - | COMPUTE | shift the buffer pointed to by the first operand by `elements` (`intptr`) elements |
| `D1` | `buf.shift.right` | `v v` | `void` | - | COMPUTE | |
| `D2` | `buf.rot.left` | `v v` | `void` | - | COMPUTE | rotate |
| `D3` | `buf.rot.right` | `v v` | `void` | - | COMPUTE | |
| `D4` | `tc.route` | `v v u` | `void` | `ASYNC` | ASYNC | route a packet through a traffic controller handle at priority lane `u` (0, 1, 2 for `$p0`, `$p1`, `$p2`) |
| `D5` | `cache.prefetch` | `v b b` | `void` | - | COMPUTE | pointer, level (1 to 3), intent (0 read, 1 write); a hint only |
| `D6` | `cache.clwb` | `v` | `void` | - | COMPUTE | write back one cache line; semantics on a target without it: no-op where the target is coherent, otherwise the equivalent |
| `D7` | `cache.stream_store` | `v v` | `void` | - | COMPUTE | non-temporal store (pointer, value) |
| `D8` | `ct.select` | `v v v` | `T` | `CT` | COMPUTE | constant-time select by an all-ones or all-zero mask; **never lowered to a branch** |
| `D9` | `mem.wipe` | `v v` | `void` | `CT` | COMPUTE | zero `len` bytes; side effect always, never deleted or merged |
| `DA` | `async.spawn` | `F L` | `handle<result>` | `ASYNC` | ASYNC | start the function as an asynchronous task |
| `DB` | `async.await` | `v` | the handle's element type | `ASYNC` | ASYNC | wait for the handle (non-blocking suspension in the runtime) |
| `DC` | `async.ack` | `v` | `void` | `ASYNC` | ASYNC | acknowledge completion of a handle |
| `DD` | `intr.raise` | `v` | `void` | `ASYNC` | SYNC-GATE (top half only) | raise interrupt vector (`intptr`) |
| `DE` | `vmem.alloc` | `b v u` | `ptr<i8, tier b>` | `VMEM` | ASYNC | tier, size (`intptr`), alignment (power of two) |
| `DF` | `vmem.free` | `v` | `void` | `VMEM` | ASYNC | |
| `E0` | `vmem.migrate` | `v b` | `handle<void>` | `VMEM` | ASYNC | move the allocation to the given tier |
| `E1` | `vmem.pin` | `v` | `void` | `VMEM` | SYNC-GATE | page-table commit |
| `E2` | `vmem.unpin` | `v` | `void` | `VMEM` | SYNC-GATE | |
| `E3` | `stmac.step` | `v v` | `void` | `ASYNC` | SYNC-GATE (single CAS commit) | state pointer, event; **PENDING CONVENTION (R8-VBF-13)** |
| `E4` | `chan.send` | `v v` | `void` | `ASYNC` | ASYNC | channel, value; **PENDING CONVENTION (R8-VBF-13)** |
| `E5` | `chan.recv` | `t v` | `t` | `ASYNC` | ASYNC | result type, channel; **PENDING CONVENTION (R8-VBF-13)** |
| `E6` | `routine.spawn` | `F L` | `handle<result>` | `ASYNC` | ASYNC | start a `$routine`; **PENDING CONVENTION (R8-VBF-13)** |
| `E7` | `routine.yield` | none | `void` | `ASYNC` | ASYNC | yield at a safepoint; **PENDING CONVENTION (R8-VBF-13)** |

## 14.1 `$vmem`

The tier byte is `0` to `5` (`$tier0_cache` .. `$tier5_storage`); any use of a tier other than 0 requires `VMEM`. A target that lacks a tier maps it to the nearest existing one according to its `$vmem` tier mapping in [`../../vetra/targets.md`](../../vetra/targets.md) Section 2; a target that cannot honour `vmem.pin` of a device tier refuses the module with `ERR_COMP_UNSUPPORTED_TARGET`.

## 14.2 `$async` and `$pl`

`async.*`, `routine.*`, `chan.*` and `tc.*` express the Hyper-Async model; a `$pl` pipeline is lowered to these operations plus loop hints before VBF is written; stage-level lowering to GPU kernels is a back-end matter ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 5). `async.await` is non-blocking suspension in the runtime and a continuation in a lowered state machine; neither a blocking wait nor a scheduler is specified in the format.

## 14.3 Secrets

`ct.select` and `mem.wipe` survive optimization in count (monotonic non-decreasing), as the VIR verifier requires. The `$const_time` region and `secret` qualification are **not** representable in version 1: **PENDING CONVENTION (R8-VBF-15)**; until then a lowering must treat functions containing `ct.select` or `mem.wipe` conservatively (no branch on a value derived from a `ct.select` mask).

# 15. Intrinsics and Target Operations

VBF has **no target intrinsics** (no operation names an x86, AArch64, PTX or other instruction). Operations that exist only on some targets are expressed as portable operations that the lowering matches to instructions: `fma` (to `vfmadd`, `fmadd`), `popcnt`, `clz`, `ctz`, `bext`/`bdep`, `rotl`/`rotr`, `bswap`, `mulhi`, `vec.reduce`, matrix tiles as `vec` or `array` operations lowered by the tensor engine to AMX, SME, tensor cores or MXUs. A source-level target intrinsic is accepted only inside a function variant guarded by a target predicate ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 6), whose body is then written in portable operations or imports a native.

# 16. Opcode Map Summary

| Range | Family | Section |
| :-: | :--- | :-: |
| `00` to `0A` | terminators | 13 |
| `10` to `17` | constants and addresses | 3 |
| `20` to `3B` | integer arithmetic | 4 |
| `40` to `52` | bitwise, shifts, bit manipulation | 5 |
| `58` to `63` | comparison and select | 6 |
| `68` to `71` | floating point | 7 |
| `78` to `83` | conversions | 8 |
| `88` to `97` | memory | 9 |
| `98` to `A9` | atomics and fences | 10 |
| `B0` to `B9` | vectors | 11 |
| `C0` to `C2` | calls | 12 |
| `D0` to `E7` | domain operations | 14 |
| `FE` | extension prefix (`ULEB` extended opcode follows) | [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) Section 10 |
| `FF` | invalid | |
| all others | reserved (rejected) | |

Count: terminators 11, constants 8, integer 28, bitwise 19, compare 12, float 10, conversions 12, memory 16, atomics 18, vectors 10, calls 3, domain 24; total 171 assigned operations.

# 17. Cross-Links

[`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) · [`5-function-bodies-ssa-and-control-flow.md`](5-function-bodies-ssa-and-control-flow.md) · [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) · [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) · [`../vvm/9-exceptions-traps-and-error-enums.md`](../vvm/9-exceptions-traps-and-error-enums.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) · [`../../engines/memory-safety.md`](../../engines/memory-safety.md)
