# 18. SIMD Surface and Math Kernel Vectorization

Status: implemented end to end: front end (types, intrinsic registry, lowering) -> VBF verify -> `vdk/lowering` -> x86_64 program; the VBF side is [`../vbf/27-atomic-and-vector-operations.md`](../vbf/27-atomic-and-vector-operations.md) (vector types and `vec.*` operations, atomics). Library: `vetra/std/simd_math`. Gate: `vetra/tests/stdlib/simd_math/run.sh`.

## 1. Survey (what existed)

| Place | Finding |
| :--- | :--- |
| VBF `4-pools-types-and-symbol-tables.md` | type kinds `vec` (element, lanes, feature `VECTOR`) and `svec` (scalable, feature `SVEC`) |
| VBF `6-operation-set.md` Section 1, 11 | lane-wise arithmetic, bitwise, shift, comparison (result `vec` of `i1`), conversion and `select` accept vectors; `vec.splat` `vec.extract` `vec.insert` `vec.shuffle` `vec.reduce` `vec.gather` `vec.scatter` `vec.maskedload` `vec.maskedstore` `vec.select`; reduction bytes (add mul and or xor smin smax umax fadd fmul fmin fmax umin) |
| VBF integer ops | `mulhi.s/u`, `mul.wide.s/u`, `add.sat`, `sub.sat`, `add.carry.sum/out`, `popcnt`, `clz`, `rotl`, `bswap`, `fma` (all lane-wise on vectors) |
| conventions | `containers-vector,matrix,tensor-and-polynomials.md` (`@`, `@*`, `@@`, `*@`), `conditional,control-and-loops.md` (`$bulk`, SIME model, `@simd_align(N)`, `sum_f32_sve2` example), `fraction-and-decimal-dtypes-and-operations.md`, `complex-dtype-and-operations.md` |
| dictionary | `catalog.table` has `simd_op` rows (instruction groups per CPU: SSE/AVX, NEON/SVE, RVV, VSX, LSX, MSA): the lowering matches portable vector operations to them; no source name exists |
| std | `std/math/*` (linalg, matrix_tensor, polynomials, numtheory, advmath_*), `std/crypto` (field and modular), `std/ml_dl`, `std/science`: scalar code, integer or fixed point; no vector intrinsics |
| front end | `intrinsics/registry.vtra` knew only `sys_call`; memory intrinsics (`load_u8` ..) and `sqrt`/`fabs` lower in `expressions/intrinsic.vtra` |

## 2. Vector types

A vector type is spelled `<elem>x<lanes>`: `elem` is `int8 int16 int32 int64 uint8 uint16 uint32 uint64` or `float32 float64`; `lanes` a power of two from 2 to 64 (for example `int32x4`, `uint64x4`, `float32x4`); the VBF portable shapes apply (V5.10). Signedness belongs to the source type and selects the signed or unsigned VBF operation (`vec.sadd_sat`/`vec.uadd_sat`, `vec.slt`/`vec.ult`, `vec.ashr`/`vec.lshr`, `vec.smulhi`/`vec.umulhi`, `vec.smin`/`vec.umin`, `vec.smul_wide_*`/`vec.umul_wide_*`); VBF itself is sign-free. A vector value is one SSA value; a variable of vector type may be reassigned, passed, returned and stored through a pointer. There is no mask type word: a mask is the integer vector of the lane width (VBF section 2): a compare on an integer vector gives the same vector type, on `float32x4` gives `int32x4`, on `float64x2` gives `int64x2`; a true lane is all ones. The front type is listing kind 7 (`cv_lb` lanes, `cv_lr` the element entry, sign in bit 32); VBF text is `vec(%tE, L)`; the module features line names `vector` (and `atomic`) when used.

## 3. Intrinsics (1:1 with VBF)

All are plain calls; operands of one call are of one vector type. A vector load and store through a pointer use `load align` and `store align` with the lane size (unaligned safe; the compact `load.n` is not used for a vector pointee).

| Source name | Operands | Result | VBF operation |
| :--- | :--- | :--- | :--- |
| `simd_splat_<T>(x)`, `simd_zero_<T>()` (integer lanes) | scalar | `T` | `vec.splat` |
| `simd_load_<T>(ptr)`, `simd_store(v, ptr)` | pointer | `T`, void | `load align`, `store align` |
| `simd_extract(v, i)`, `simd_insert(v, x, i)`, `simd_lane_splat(v, i)` | constant lane index below the lane count | element, vector | `vec.extract`, `vec.insert`, `vec.lane_splat` |
| `simd_shuffle(a, b, i0, i1, ...)` | constant lane indices below 2 x lanes | vector of the index count | `vec.shuffle` with `[#i, ...]` |
| `simd_zip_lo`, `simd_zip_hi`, `simd_reverse` | vectors | vector | `vec.zip_lo`, `vec.zip_hi`, `vec.reverse` |
| `simd_select(m, a, b)` | mask, two vectors | vector | `vec.select` |
| `simd_add sub mul` | two vectors (int or float) | vector | `vec.add vec.sub vec.mul` |
| `simd_adds`, `simd_subs` | two int vectors | vector | `vec.sadd_sat`/`vec.uadd_sat`, `vec.ssub_sat`/`vec.usub_sat` |
| `simd_mulhi` | two int vectors | vector | `vec.smulhi`/`vec.umulhi` |
| `simd_mul_wide_lo`, `simd_mul_wide_hi` | int lanes up to 32 bits | lanes of twice the width, half the count | `vec.smul_wide_lo/hi`, `vec.umul_wide_lo/hi` |
| `simd_addc_sum(a, b, c)`, `simd_addc_carry(a, b, c)` | three int vectors (carry in low bit of `c`) | vector | `vec.addc_sum`, `vec.addc_carry` |
| `simd_div` | float vectors | vector | `vec.div` |
| `simd_div`, `simd_rem` (int), `simd_rotl`, `simd_clz` | int vectors | vector | expanded per lane: `vec.extract`, scalar `sdiv/udiv`, `srem/urem` (`rotl`, `clz`), `vec.insert` (a zero lane traps `div0`) |
| `simd_and or xor not` | int vectors | vector | `vec.and vec.or vec.xor vec.not` |
| `simd_shl`, `simd_shr` | value and count vectors | vector | `vec.shl`, `vec.ashr`/`vec.lshr` |
| `simd_neg`, `simd_abs`, `simd_popcnt`, `simd_sqrt` | vector | vector | `vec.neg vec.abs vec.popcnt vec.sqrt` |
| `simd_min`, `simd_max` | two vectors | vector | `vec.smin/umin/fmin`, `vec.smax/umax/fmax` |
| `simd_fma(a, b, c)` | float vectors | vector | `vec.fma` |
| `simd_eq ne lt le gt ge` | two vectors | mask | `vec.eq .. vec.sge/uge` (int), `vec.feq .. vec.fge` (float) |
| `simd_reduce_add mul and or xor min max` | vector | element | `vec.reduce` (add mul and or xor smin umin smax umax; fadd fmul fmin fmax for floats) |
| `simd_dot(a, b)` | two vectors | element | int: `vec.mul` then `vec.reduce add`; float: `vec.fdot` |
| `simd_movemask(v)` | vector | `int64` | `vec.movemask` |
| `simd_cvt_<T>(v)`, `simd_bitcast_<T>(v)` | vector | `T` | `vec.sitofp uitofp fptosi fptoui fcvt trunc zext sext`, `vec.bitcast` (chosen from the lane kinds) |
| `simd_gather_<T>(base, idx, mask, pass)`, `simd_scatter(v, base, idx, mask)` | pointer to the lane type, index vector | `T`, void | `vec.gather`, `vec.scatter` |
| `simd_load_masked_<T>(ptr, mask, pass)`, `simd_store_masked(v, ptr, mask)` | | `T`, void | `vec.maskedload align`, `vec.maskedstore align` |

Atomics and fences (plain names; the pointer operand fixes the integer width; an order word suffix `_relaxed _acquire _release _acqrel _seqcst` selects the order, default `seqcst`): `atomic_load`, `atomic_store`, `atomic_xchg`, `atomic_cmpxchg(p, expected, desired)` (returns the old value), `atomic_add sub and or xor nand smin smax umin umax` (return the old value), `fence`, `fence_load`, `fence_store`, `fence_full`; VBF `atomic.load atomic.store atomic.xchg atomic.cmpxchg atomic.rmw.* fence fence.load fence.store fence.full`. The `$`-prefixed spelling is not routed yet.

Not in the surface: `vec.dot4/dot2`, `vec.hadd`, `vec.widen_*`, `vec.unzip_*`, `vec.trn_*`, `svec`; the VBF set has no scalar `rotl`, `clz`, `popcnt` rows yet, so `simd_rotl` and `simd_clz` fail verification until they exist.

## 4. Vectorization patterns of the math domains

| Domain | Pattern | Kernel (`std/simd_math`) |
| :--- | :--- | :--- |
| vectors | dot: lane accumulators with `mul` and `add`, one `reduce` at the end; axpy: splat alpha; sum and max: `reduce`; scalar tail loop | `vector_simd` |
| matrix | multiply: splat `a[i][p]`, multiply a row of `b`, accumulate across `p` (four output columns per register); transpose: 4x4 blocks with `shuffle` in two stages | `matrix_simd` |
| tensor | contraction over the contiguous axis as lane dot products; elementwise (Hadamard) as lane `mul` | `tensor_simd` |
| polynomials | Horner across four evaluation points; product as scaled row updates; transform butterfly `x +- w*y` over lanes | `poly_simd` |
| modular | add: `add`, compare, `select`; mul: Barrett (`mulhi` by `floor(2^64/p)`, `mul`, subtract, conditional subtract) and Montgomery (`mulhi` of the product, `mul` by `p^-1`, `mulhi` by `p`, conditional add); both for `uint64` lanes | `modular_simd` |
| fields | GF(p): the modular kernels; GF(2^n) and carryless multiply: per bit mask `0 - (b & 1)`, `and`, `xor`, shift, conditional xor of the reduction polynomial (hardware carryless multiply is a lowering match for the whole ladder) | `field_simd` |
| number theory | batched gcd and extended Euclid inverse with a done mask: divisors replaced by one in finished lanes, loop until `reduce_or` of the active mask is zero; power by square and multiply with a scalar exponent | `numtheory_simd` |
| decimal | scaled integers: add is lane add; multiply and rescale divide by a power of ten with rounding half away from zero on the magnitude, sign restored with `select` | `decimal_simd` |
| fractions | normalize with the batched gcd, positive denominator by `select`; add and multiply by lane products then normalize | `fraction_simd` |
| complex, float matrices | same patterns with `float32x4` (`fma` for the multiply-add chain); planned | GAPS |

Rule for every kernel: a scalar reference with the same name stem and suffix `_ref`; the SIMD kernel suffix `_simd`; the scalar tail loop handles `n mod lanes`; results are bit-identical to the reference (integers, no reassociation issue).

## 5. Front end implementation

New files: `frontend/types/simd_type.vtra` (type words, kind 7, feature bit), `frontend/intrinsics/simd.vtra` (names and codes; `cv_intr_find` returns `100 + code`), `frontend/expressions/simd.vtra` (lowering; argument slots nest so a call may contain calls; atomics). Hooks (small hunks): `cv_ty_front`, `cv_fr_scalar`, `cv_ty_ncomp`, `cv_to_put` (type line), `cv_intr_find`, `lower.vtra` call dispatch, `driver/convert.vtra` (features line), package export lists. The front end also gained `cv_edge_fix` (`emit/blocks.vtra`, called by `cv_branch_to`): an edge that passes another parameter of its target block (a loop that exchanges variables, the Euclid loop) goes through `add.i #0` first; the VBF check V10.09 reads every parameter of the target as the parameter itself (`vbf_key_of` in `vbf/functions/cfg.vtra`), which rejected such loops; the proper fix is there (compare the parameter index).

## 6. Conversion and test status

`tests/stdlib/simd_math/run.sh`: the reference kernels run natively and equal an independent model (`oracle.expect`); every SIMD part converts and verifies; the whole SIMD unit is built by `vdk_pipeline_build.sh` (front end, verifier, lowering, x86_64) and its output equals `oracle.expect`; `ops_main.vtra` (widening, carry, gather, select, min, rem, div, popcnt, atomics, fences) and `float_main.vtra` (float64x2 fma, mul, reduce, min, compare; float32x4 add) run and equal their expectations.

## 7. Open items

- Lowering has no dictionary row for scalar float to integer conversion (`(x * 100.0) as int64`), so float results are printed as bit patterns in the test.
- Scalar `rotl`, `clz`, `popcnt` operations are absent from the VBF operation table, so `simd_rotl` and `simd_clz` cannot verify.
- `load.n` of a vector pointee is rejected by the verifier (V12.22); the front end uses `load align`.
- `svec`, `dot4/dot2`, `hadd`, `widen_*`, `unzip`, `trn`, the `$atomic_*` spelling, native bootstrap compiler support for `simd_*` names.
- Vector parameters work through the scalar paths; vectors wider than the target register file lower per lane in `vdk/lowering`.
