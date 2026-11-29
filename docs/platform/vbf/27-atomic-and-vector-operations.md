# VBF: ATOMIC OPERATIONS, FENCES AND VECTOR OPERATIONS

- **NOTE**: Status **SPECIFIED, not built in this tree**; planned in `vetra/platform/vbf` (typing, text, writer, link passes) and `vetra/platform/vdk/lowering`; revision **2.2** (additive: opcodes `98` to `A9` and `B0` to `B9` were assigned by [`6-operation-set.md`](6-operation-set.md) and are now implemented; the extension opcodes `100` to `157` are new). This file fixes the exact typing, semantics, encoding and text spelling of those operations and supersedes the vector rows and the vector text of Section 11 of the operation set where they differ (lane index and shuffle mask are immediates, masks are integer vectors, gather and scatter take a base pointer and an index vector).
- **NOTE (scope)**: the vector set is portable: no operation names a target instruction. A lowering maps an operation to a target row when one matches the specified semantics exactly and otherwise expands it per lane over the scalar operations, so every operation lowers on every target that lowers its scalar lane operation ([`14-lowering-to-backends.md`](14-lowering-to-backends.md)).

## Table of Contents

1. [Atomic Operations and Fences](#1-atomic-operations-and-fences)
2. [Vector Types and Masks](#2-vector-types-and-masks)
3. [Encoding](#3-encoding)
4. [Text Spelling](#4-text-spelling)
5. [Vector Operations](#5-vector-operations)
6. [Typing Rules and Rule Ids](#6-typing-rules-and-rule-ids)
7. [Composition Recipes](#7-composition-recipes)
8. [Canonical Form, Hashes and Link Passes](#8-canonical-form-hashes-and-link-passes)
9. [Lowering](#9-lowering)
10. [Tests](#10-tests)
11. [64-Bit Word Framing, UVCF Tensor/Vector Storage & Analytical Signatures](#11-64-bit-word-framing-uvcf-tensorvector-storage--analytical-signatures)

---

# 1. Atomic Operations and Fences

All atomic operations need the feature `ATOMIC` (feature word `atomic`, bit 9); a body that uses one without it is refused with `V2.01`. The order byte `o` is `0` relaxed, `1` acquire, `2` release, `3` acqrel, `4` seqcst; the text words are those names, `consume` is read as `acquire`, and a byte above `4` is `V12.05`. Memory operands are typed pointers; the access width is the width of the pointee.

| Opcode | Text | Template | Result | Typing |
| :-: | :--- | :--- | :--- | :--- |
| `98` | `atomic.load` | `t v o` | `t` | pointee equals `t`; `t` an integer of 8, 16, 32, 64 or 128 bits, a pointer or `intptr`; order relaxed, acquire or seqcst |
| `99` | `atomic.store` | `v v o` | none | (pointer, value); pointee equals the value type; same types as load; order relaxed, release or seqcst |
| `9A` | `atomic.xchg` | `v v o` | value type | (pointer, value); returns the old value; same types as load; any order |
| `9B` | `atomic.cmpxchg` | `v v v o o` | value type | (pointer, expected, desired, success, failure); the three types equal the pointee; returns the old value (success is `old == expected`); failure order is relaxed, acquire or seqcst and no stronger than the success order (strength: relaxed, then acquire and release, then acqrel, then seqcst) |
| `9C` to `A5` | `atomic.rmw.add`, `sub`, `and`, `or`, `xor`, `nand`, `smin`, `smax`, `umin`, `umax` | `v v o` | value type | (pointer, value); integer only; returns the old value; `nand` stores `~(old & val)`; add and sub wrap |
| `A6` | `fence` | `o` | none | order acquire, release, acqrel or seqcst (relaxed is `V12.05`) |
| `A7`, `A8`, `A9` | `fence.load`, `fence.store`, `fence.full` | none | none | hardware and MMIO barriers |

None of them is pure (never removed as dead code). Text: `(%t4, %v12, acquire) -> %v14 : atomic.load`, `(%v12, %v13, release) -> - : atomic.store`, `(%v12, %v13, %v13, seqcst, relaxed) -> %v20 : atomic.cmpxchg`, `(seqcst) -> - : fence`, `() -> - : fence.full`. A misaligned access stays **PENDING CONVENTION (R8-VBF-12)**.

# 2. Vector Types and Masks

`vec(E, L)` is type tag `4` (fields: element type id, lane count), feature `VECTOR` (bit 10, `V2.01` without it). Portable shapes (`V5.10` otherwise): element `i8`, `i16`, `i32`, `i64`, `f32` or `f64`; `L` a power of two of at least 2; the total size `L * sizeof(E)` is 8 to 64 bytes. The family is therefore `i8x8` to `i8x64`, `i16x4` to `i16x32`, `i32x2` to `i32x16`, `i64x2` to `i64x8`, `f32x2` to `f32x16`, `f64x2` to `f64x8`. Layout: lanes contiguous, lane `i` at byte `i * sizeof(E)`, little-endian lane order, alignment equal to the size (at most 64). `zero` of a vector type is the all-zero vector; `load`, `store`, `load.n` and `store.n` with a vector pointee are the whole-vector memory operations (`align 16` is the aligned form, `align 1` the unaligned one; there is no separate vector load or store).

**Mask type.** The mask of a vector type `V` is the integer vector with the lane count and lane width of `V` (for an integer vector `V` itself; `f32xL` has the mask `i32xL`, `f64xL` the mask `i64xL`). A true lane is all ones, a false lane is zero; the operations that read a mask treat any nonzero lane as true. Comparisons produce masks; bitwise operations combine them; `vec.select` and the masked memory operations consume them. (This replaces the `i1` vector of the first draft: all-ones lanes are what the hardware compare and select instructions use.)

# 3. Encoding

Opcodes `B0` to `B9` are single bytes. Every other vector operation has an **extension opcode** `0x100` to `0x1FF`, encoded as the byte `FE` followed by the ULEB of the opcode ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)); an extension opcode outside the assigned rows is `V9.02` (opcode `FF` stays invalid). Two operand letters join the template alphabet of the operation table: `o` (one order byte) and `U` (ULEB count `n`, at most 64, then `n` ULEB lane immediates; text `[#a, #b]`). The `b` operand of `vec.reduce` is the reduction byte of Section 5.

# 4. Text Spelling

An instruction is `(operands) -> dest : mnemonic [flags]`. Types are `%tN` operands, lane immediates `#N`, order and reduction operands words, shuffle masks `[#0, #4, ...]`. A vector type is declared `type %t5 = vec(%t4, 4)` (a derived type that is not in the table prints as `vec(i32, 4)`). Examples: `(%v0, %v1) -> %v20 : vec.add`, `(%v4, #3) -> %v21 : vec.extract`, `(%v0, %v1, %t1, [#0, #16, #1, #17]) -> %v22 : vec.shuffle`, `(add, %v4) -> %v23 : vec.reduce`, `(%t5, %v12, %v4, %v5, %v4) -> %v24 : vec.gather`, `(%t5, %v12, %v5, %v4) -> %v25 : vec.maskedload align 4`.

# 5. Vector Operations

`V` is a vector type, `L` its lane count, `w` its lane bits, `M(V)` its mask type. Lane arithmetic on integers wraps. The ranges are lane classes: **int**, **float**, or either.

| Opcode | Text | Template | Result | Class | Semantics |
| :-: | :--- | :--- | :--- | :-: | :--- |
| `B0` | `vec.splat` | `t v` | `t` | any | every lane is the scalar (its type is the lane type of `t`) |
| `B1` | `vec.extract` | `v u` | lane type | any | lane `u`, an immediate below `L` (`V12.08`) |
| `B2` | `vec.insert` | `v v u` | `V` | any | the vector with lane `u` replaced by the element |
| `157` | `vec.lane_splat` | `v u` | `V` | any | every lane is lane `u` |
| `B3` | `vec.shuffle` | `v v t U` | `t` | any | two vectors of one type, result vector type `t` with the same lane type and any legal lane count `n` equal to the mask length; index `k < L` picks lane `k` of the first operand, `L <= k < 2L` lane `k - L` of the second |
| `B4` | `vec.reduce` | `b v` | lane type | by byte | all lanes combined; bytes: `0` add, `1` mul, `2` and, `3` or, `4` xor, `5` smin, `6` smax, `7` umax, `8` fadd (ordered, lane 0 first), `9` fadd.fast (any association), `10` fmul (ordered), `11` fmin, `12` fmax, `13` umin; bytes 8 to 12 need float lanes, the others integer lanes (`V12.25`) |
| `B9` | `vec.select` | `v v v` | `V` | any | (mask, a, b): lane is `a` where the mask lane is nonzero, else `b`; the mask is `M(V)` (`V12.24`) |
| `100` `101` `102` | `vec.add` `vec.sub` `vec.mul` | `v v` | `V` | either | lane-wise |
| `103` | `vec.div` | `v v` | `V` | float | lane-wise; integer division is not provided (use scalar `udiv` and `sdiv`, which define the zero divisor) |
| `104` to `107` | `vec.smin` `vec.smax` `vec.umin` `vec.umax` | `v v` | `V` | int | signed or unsigned minimum and maximum |
| `108` `109` | `vec.fmin` `vec.fmax` | `v v` | `V` | float | `a < b ? a : b` and `a > b ? a : b` exactly (a NaN operand, or equal zeros, gives the second operand) |
| `10A` `10B` `10C` | `vec.and` `vec.or` `vec.xor` | `v v` | `V` | int | bitwise (also on masks) |
| `10D` `10E` `10F` | `vec.shl` `vec.lshr` `vec.ashr` | `v v` | `V` | int | the count is the unsigned value of the lane of the second operand; a count of at least `w` gives 0 for `shl` and `lshr` and the sign fill for `ashr` |
| `110` to `113` | `vec.sadd_sat` `vec.uadd_sat` `vec.ssub_sat` `vec.usub_sat` | `v v` | `V` | int | saturating signed and unsigned add and subtract |
| `114` `115` | `vec.smulhi` `vec.umulhi` | `v v` | `V` | int | the upper `w` bits of the `2w` bit product (signed or unsigned) |
| `116` | `vec.addc_sum` | `v v v` | `V` | int | `a + b + (cin & 1)`, wrapping |
| `117` | `vec.addc_carry` | `v v v` | `V` | int | 1 when `a + b + (cin & 1)` carries out of the lane, else 0 |
| `118` `119` | `vec.neg` `vec.abs` | `v` | `V` | either | integer negate and absolute value wrap (abs of the minimum is the minimum); float sign flip and sign clear |
| `11A` `11B` `11C` | `vec.not` `vec.sqrt` `vec.popcnt` | `v` | `V` | int, float, int | bitwise not; square root; population count per lane |
| `11D` | `vec.fma` | `v v v` | `V` | float | `a * b + c` with a single rounding |
| `120` to `129` | `vec.eq` `vec.ne` `vec.slt` `vec.sle` `vec.sgt` `vec.sge` `vec.ult` `vec.ule` `vec.ugt` `vec.uge` | `v v` | `M(V)` | int | compare to a mask |
| `12A` to `12F` | `vec.feq` `vec.fne` `vec.flt` `vec.fle` `vec.fgt` `vec.fge` | `v v` | `M(V)` | float | ordered compares (false with a NaN); `fne` is true with a NaN |
| `130` | `vec.movemask` | `v` | `i64` | any | bit `i` is the most significant bit of lane `i` |
| `131` to `134` | `vec.widen_lo_s` `vec.widen_hi_s` `vec.widen_lo_u` `vec.widen_hi_u` | `v` | lanes `2w`, count `L/2` | int, `w <= 32` | sign or zero extension of the low or high half of the lanes |
| `141` to `144` | `vec.smul_wide_lo` `vec.smul_wide_hi` `vec.umul_wide_lo` `vec.umul_wide_hi` | `v v` | lanes `2w`, count `L/2` | int, `w <= 32` | full product of the low or high half lanes |
| `145` `146` | `vec.dot4_s` `vec.dot4_u` | `v v` | `i32` lanes, count `L/4` | `i8` lanes | lane `j` is the sum over `k < 4` of `a[4j+k] * b[4j+k]` (signed or unsigned lanes), `i32` wrapping |
| `147` `148` | `vec.dot2_s` `vec.dot2_u` | `v v` | `i32` lanes, count `L/2` | `i16` lanes | lane `j` is `a[2j]*b[2j] + a[2j+1]*b[2j+1]` |
| `149` | `vec.fdot` | `v v` | lane type | float | `acc = 0; acc = acc + a[i] * b[i]` in lane order, product and sum rounded separately |
| `14A` | `vec.hadd` | `v v` | `V` | either | `r[j] = a[2j] + a[2j+1]` for `j < L/2`, `r[L/2+j] = b[2j] + b[2j+1]` |
| `138` `139` | `vec.sitofp` `vec.uitofp` | `t v` | `t` | int to float | same lane count and lane width (`i32` to `f32`, `i64` to `f64`) |
| `13A` `13B` | `vec.fptosi` `vec.fptoui` | `t v` | `t` | float to int | same lane count and width; saturating, NaN gives 0 |
| `13C` | `vec.fcvt` | `t v` | `t` | float | `f32` to `f64` or back, same lane count |
| `13D` `13E` `13F` | `vec.trunc` `vec.zext` `vec.sext` | `t v` | `t` | int | same lane count; narrower or wider lanes |
| `140` | `vec.bitcast` | `t v` | `t` | any | any vector to a vector of the same total size |
| `150` | `vec.zip_lo` | `v v` | `V` | any | `r[2j] = a[j]`, `r[2j+1] = b[j]` for `j < L/2` |
| `151` | `vec.zip_hi` | `v v` | `V` | any | `r[2j] = a[L/2+j]`, `r[2j+1] = b[L/2+j]` |
| `152` `153` | `vec.unzip_even` `vec.unzip_odd` | `v v` | `V` | any | `r[j] = a[2j]` (or `a[2j+1]`), `r[L/2+j] = b[2j]` (or `b[2j+1]`) |
| `154` `155` | `vec.trn_even` `vec.trn_odd` | `v v` | `V` | any | `r[2j] = a[2j]`, `r[2j+1] = b[2j]` (odd: `a[2j+1]`, `b[2j+1]`) |
| `156` | `vec.reverse` | `v` | `V` | any | `r[j] = a[L-1-j]` |
| `B5` | `vec.gather` | `t v v v v` | `t` | any | (result type, base pointer to the lane type, index vector, mask, pass-through): lane `i` is `base[idx[i]]` (the index lane is signed) when the mask lane is nonzero, else the pass-through lane; the index vector is an integer vector with the lane count of `t`; inactive lanes are not read |
| `B6` | `vec.scatter` | `v v v v` | none | any | (value, base pointer, index vector, mask): active lanes are stored in order from lane 0, a later lane wins on equal addresses |
| `B7` | `vec.maskedload` | `t v v v m` | `t` | any | (result type, base pointer to the lane type, mask, pass-through, flags): lane `i` is `base[i]` when active else the pass-through lane; inactive lanes are not read |
| `B8` | `vec.maskedstore` | `v v v m` | none | any | (value, base pointer, mask, flags): active lanes are stored to `base[i]` |

All value operations except `vec.gather` and `vec.maskedload` are pure; gather and masked load read memory and are not. Misuse is reported with `V12.22` (operand not a vector or the wrong lane class), `V12.23` (operand or result shapes differ), `V12.24` (mask operand of the wrong type), `V12.25` (reduction byte or class), `V12.08` (lane index or shuffle mask) and `V12.11` (base pointer not a pointer to the lane type).

# 6. Typing Rules and Rule Ids

| Rule | Defect |
| :--- | :--- |
| V2.01 | an atomic operation without the feature `ATOMIC`, or a vector type without `VECTOR` |
| V5.10 | a vector type outside the portable shapes of Section 2 (element, lane count, size) |
| V9.02 | an extension opcode outside `100` to `1FF` |
| V12.05 | an invalid order for the operation, or a cmpxchg failure order stronger than the success order |
| V12.08 | a lane index not below the lane count, a shuffle mask whose length differs from the result lane count or whose index is not below twice the lane count |
| V12.22 to V12.25 | as in Section 5 |

# 7. Composition Recipes

Number-theoretic and layout operations are compositions of the operations above, so every lowering gets them for free:

| Goal | Composition |
| :--- | :--- |
| modular multiply of 32 bit lanes by Shoup's method (`n` modulus, `b` and `bp = floor(b * 2^32 / n)` precomputed lane vectors) | `q = vec.umulhi(a, bp)`; `r = vec.sub(vec.mul(a, b), vec.mul(q, n))`; `m = vec.uge(r, n)`; `vec.sub(r, vec.select(m, n, zero))` |
| add with carry chain over limbs | `s = vec.addc_sum(a, b, c)`; `c = vec.addc_carry(a, b, c)` |
| 4 by 4 transpose of `i32x4` rows `r0..r3` | `t0 = vec.zip_lo(r0, r1)`, `t1 = vec.zip_lo(r2, r3)`, `t2 = vec.zip_hi(r0, r1)`, `t3 = vec.zip_hi(r2, r3)`; columns `vec.shuffle(t0, t1, [#0, #1, #4, #5])`, `[#2, #3, #6, #7]` of `t0`, `t1` and the same of `t2`, `t3` |
| accumulating dot product | `vec.add(acc, vec.dot4_s(a, b))` |
| absolute difference of unsigned lanes | `vec.sub(vec.umax(a, b), vec.umin(a, b))` |
| horizontal sum | `vec.reduce add` |

# 8. Canonical Form, Hashes and Link Passes

The writer emits an extension opcode as `FE` plus the ULEB. A vector type is hashed as its tag, then its element type then the lane count (as an array); the type table order is the existing post-order. Dead pure vector instructions are `V2-01` like any other dead pure instruction. The link passes (inlining, dead code elimination, identical function folding) and the stream merge copy the new operand letters (`o`, `U`) unchanged and rewrite value operands as before.

# 9. Lowering

`vdk/lowering` reads `vec(%tE, L)` as an array-like type with the vector alignment and lowers each operation in two ways: through the dictionary rows of the catalog kind `simd_op` (`simd.<op>.<type>`, 128 bit vectors in `xmm0` and `xmm1`, accepted only when the row has no relocation and its behaviour was checked equal to Section 5), and otherwise by unrolled per-lane expansion over the scalar rows and encoders (the universal fallback; it is the only path for integer lanes on `aarch64` and `riscv64`, and for vectors wider than 16 bytes). The listing line `vecscalar` forces the fallback. Atomics and fences use the dictionary rows `<order>_w<bits>` as before. Details and gaps: `docs/.vetra/platform/vdk/lowering/GAPS.md`.

# 10. Tests

`vetra/tests/platform/vbf/check_atomic_vector.vtra` assembles `atomic_vector.vbfs` (every atomic operation, every order form, every vector operation with at least one legal shape), writes, verifies, prints and parses again (text to bytes to text is the identity), runs the link passes, verifies a small canonical module, and checks fourteen mutated listings, each rejected by the rule that names the defect. `vetra/tests/platform/vdk/lowering/run.sh` lowers 65 generated vector listings twice (rows and fallback) on the host and compares standard output with an independent scalar oracle.

# 11. 64-Bit Word Framing, UVCF Tensor/Vector Storage & Analytical Signatures

1. **Unified 64-Bit (8-Byte) Classifier Mapping**:
   - `0x20` (Core/ALU/Control/Containers): houses the portable atomic operations and fences (`98`–`A9`, Section 1).
   - `0x23` (Math/Science/Automata/Engines) & `0x03` (Dunder Objects & Kernels Registry): house vector/tensor math (`B0`–`B9`, `100`–`157`) and CPU/GPU/TPU/VSEAL kernel dispatch.
   - `0x02` (`$vmem` Control): encodes `TIER_ID`, `VMEM_OP`, `SYNC_GATE`, `RESIDENCY_STATE`, `POLICY_FLAGS`, `ADDR_MODE`, `PKEY_DOMAIN`, `GOT_EPOCH_LOW4` + `[tenant:12 | extent:20]` for tiered vector/tensor memory residency.
2. **UVCF Bulk Vector & Tensor Storage**: Large homogeneous vector/tensor constants and weights in `CNST(4)`/`DATA(5)` use UVCF 8-byte header factoring (`[Count Header:32 (run_meta:16 | B:16) | Value Header:32 (mode, domain, subtype, flags, N)] + K + K * N` bits) with zero per-element header and `run_meta` compression/encryption/seal wrappers (`Domain 26` subtype `3`, `N = 64` for 64-bit word streams).
3. **`adv-math-calc` Vector/Tensor Analytical Signatures**: `$tensor`/`$poly`/`$vec`/`$mat` emit `0x84` container words keyed to `SEMH(43)` (`VBFsem1` `canonical_dataflow` `h7`/`h3`/`h1` + analytical signature: `D_32` domain/codomain, arity, purity, differentiability, piecewise breakpoints, algebraic properties) and link into `GRPH(8)` + `INOD(16)` + `ELNK(41)` + `GRAD(42)` UVCF segments for direct AST-free differentiation and linear-algebra DAG construction.
