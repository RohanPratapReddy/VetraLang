# EXPLICIT VECTORIZATION & SIMD INTRINSICS STANDARD LIBRARY SPECIFICATION ($std::simd)

- **NOTE**: This specification defines 128, 256, and 512-bit explicit vectorization types (`f32x16`, `i64x8`), shuffle masks, horizontal reductions, gather/scatter, masked memory access, ISA feature dispatch and AVX-512 / ARM SVE / RISC-V V hardware mappings for `$std::simd`, plus the scalable-vector model, the intrinsic-level escape hatch (`$std::arch`) and the reference kernels (memchr, UTF-8 validation, base64, dot products, GEMM micro-kernel, prefix sum, histogram, sorting network).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden in user-facing code and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (E4001).
- **NOTE (round 2)**: Vector and mask types are `Copy` value types (registers); the previous revision's `$arr[T, N]: name;` field spelling is `$arr[T, N] name;`, `void` is `$void`, and methods take no explicit receiver (owner rule R3-1; bodies reach the instance through `$cslf`). **Execution class**: *every* vector operation in this library is `COMPUTE` -- straight-line register instructions with no I/O, no allocation, no waiting and no `$handle`; the only potentially long-running API is the optional **data-parallel driver** `simd_par_for_each`/`simd_par_reduce` (Section 11.3) which is `ASYNC` because it schedules chunks on the `$tc` worker pool. There is **no `SYNC-GATE`** in this module: `vzeroupper`, `sfence` (non-temporal store completion) and similar instructions are ordering/ABI hygiene instructions issued by the compiler or by explicit `COMPUTE` calls, not engine gates. All errors are `SimdError` (`@error_band("E10980..E10999")`, Section 14) and only appear in the *checked* (`try_*`) forms; the default forms are total (wrapping/saturating/defined-result) or trap in debug builds exactly like integer overflow checks do (`$overflow_checks`).

## Table of contents

1. Architecture, sub-namespaces, ISA mapping
2. Vector value types: 128/256/512-bit, generic `Simd[T, N]` (PENDING), lane types
3. Construction, memory access (aligned, unaligned, masked, gather/scatter, streaming, interleaved)
4. Arithmetic, comparison, bitwise, shift, integer special operations
5. Floating-point operations, math functions and numerics
6. Shuffles, permutes, lookups, compress/expand, conversions and casts
7. Masks and predication (`$std::simd::mask`)
8. Horizontal operations and reductions
9. Scalable vectors: ARM SVE/SVE2/SME, RISC-V V, AVX10 length model
10. Feature detection, dispatch and ISA mapping tables
11. Data-parallel drivers, tails, loops and the `SIME`/`$pico_routine` lane model
12. State-machine lifecycle model (`$stmac`)
13. Reference kernels (worked examples)
14. Typed error model (`SimdError`, `E10980..E10999`) and edge cases
15. Thread-safety, ownership & complexity
16. Equivalent features in other languages and migration table
17. Performance & platform notes
18. Testing & benchmark guidance
19. Export declarations

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::simd` maps directly onto hardware CPU vector registers (`zmm0-zmm31` on x86, `q0-q31`/`z0-z31` on ARM, `v0-v31` on RISC-V):

| Sub-Namespace | Description | Register Width | Target ISA |
| :--- | :--- | :--- | :--- |
| **`$std::simd::v128`** | 128-bit packed vectors (`f32x4`, `i32x4`, `u8x16`) | 128-bit | SSE4.2 / ARM NEON / WASM SIMD128 / RVV (VLEN>=128) |
| **`$std::simd::v256`** | 256-bit packed vectors (`f32x8`, `f64x4`, `i64x4`) | 256-bit | AVX2 / AVX10.1-256 / SVE (VL=256) |
| **`$std::simd::v512`** | 512-bit wide packed vectors (`f32x16`, `i64x8`, `f64x8`) | 512-bit | AVX-512 / AVX10.1-512 / ARM SVE (VL=512) |
| **`$std::simd::scalable`** | length-agnostic vectors `SveF32`, `SveI32`... with runtime `VL` | 128..2048-bit | ARM SVE/SVE2/SME, RISC-V V |
| **`$std::simd::mask`** | Predication and condition mask vectors (`m32x16`, `m64x8`) | Opmask Regs | `k0-k7` / Predicate Regs `p0-p15` / RVV mask `v0` |
| **`$std::simd::kernels`** | tuned reference kernels (memchr, UTF-8, base64, dot, gemm micro-kernel) | n/a | dispatch per ISA |
| **`$std::arch`** | raw intrinsic-level access (`_mm512_*`, `vaddq_f32`, `vsetvl`) in `$unsafe` | n/a | per ISA |

Lane-type naming: `{i|u|f}{bits}x{lanes}` and `bf16xN`/`f16xN` for half precision. Supported lane element types: `i8 i16 i32 i64 u8 u16 u32 u64 f16 bf16 f32 f64` (and `i128`/`u128` only via the scalable/`$std::arch` path). Lane count always equals `register_bits / element_bits`; there is no implicit padding.

Memory tiers: vector registers live in `$vmem.$tier0_cache`-class storage (architectural registers/L1); loads/stores address `$tier2_dram` buffers; GPU-resident data is not vector-register accessible from CPU code (GPU kernels use the accelerator docs, [`std-machine-learning-library`](../ml-dl/std-machine-learning-library.md)).

---

# 2. VECTOR VALUE TYPES

## 2.1 512-bit explicit vector types ($std::simd::v512)

```vetra
$struct: f32x16 {
    $arr[f32, 16] elements;

    $fn:"splat"(f32 val) -> f32x16;
    $fn:"load_aligned"(&$buf[f32] source, u64 offset) -> f32x16;
    $fn:"store_aligned"(&mut $buf[f32] dest, u64 offset) -> $void;

    $fn:"add"(&f32x16 other) -> f32x16;
    $fn:"sub"(&f32x16 other) -> f32x16;
    $fn:"mul"(&f32x16 other) -> f32x16;
    $fn:"div"(&f32x16 other) -> f32x16;
    $fn:"fma"(&f32x16 mult, &f32x16 acc) -> f32x16; # Fused multiply-add: ($cslf * mult) + acc
    $fn:"reduce_sum"() -> f32;
    $fn:"reduce_max"() -> f32;
}

$struct: i64x8 {
    $arr[i64, 8] elements;

    $fn:"splat"(i64 val) -> i64x8;
    $fn:"add"(&i64x8 other) -> i64x8;
    $fn:"bitwise_and"(&i64x8 other) -> i64x8;
    $fn:"bitwise_or"(&i64x8 other) -> i64x8;
}
```

## 2.2 128-bit & 256-bit vector register abstractions (`$std::simd::v128` & `$std::simd::v256`)

Implements the 128-bit (`SSE4.2` / `ARM NEON`) and 256-bit (`AVX2` / `SVE`) vector register structs promised in Section 1:

```vetra
# 128-bit SIMD Register Types ($std::simd::v128)
$struct: f32x4 {
    $arr[f32, 4] lanes;
    $fn:"splat"(f32 val) -> f32x4;
    $fn:"load_aligned"(*const f32 ptr) -> f32x4;
    $fn:"store_aligned"(*mut f32 ptr) -> $void;
    $fn:"fma"(f32x4 b, f32x4 c) -> f32x4;
}

$struct: i32x4 {
    $arr[i32, 4] lanes;
    $fn:"splat"(i32 val) -> i32x4;
}

$struct: u8x16 {
    $arr[u8, 16] lanes;
    $fn:"cmpeq_mask"(u8x16 other) -> u16;
}

# 256-bit SIMD Register Types ($std::simd::v256)
$struct: f32x8 {
    $arr[f32, 8] lanes;
    $fn:"splat"(f32 val) -> f32x8;
    $fn:"load_aligned"(*const f32 ptr) -> f32x8;
    $fn:"store_aligned"(*mut f32 ptr) -> $void;
    $fn:"fma"(f32x8 b, f32x8 c) -> f32x8;
    $fn:"reduce_add"() -> f32;
}

$struct: f64x4 {
    $arr[f64, 4] lanes;
    $fn:"splat"(f64 val) -> f64x4;
    $fn:"fma"(f64x4 b, f64x4 c) -> f64x4;
    $fn:"reduce_add"() -> f64;
}

$struct: i64x4 {
    $arr[i64, 4] lanes;
    $fn:"splat"(i64 val) -> i64x4;
}
```

## 2.3 The complete named-type catalogue

Every named type below exposes the **same method surface** (Sections 3-8) specialised to its element type; operations that make no sense for the element class are simply absent (no float shifts, no integer `sqrt`). The seven types spelled out above are the normative declaration style; the rest are generated by the compiler from the generic form (**PENDING CONVENTION (R2-G1-10)**: the generic `Simd[T, N]` type with const-generic lane count; Rust `Simd<T, N>`, C++ `std::simd::basic_simd<T, Abi>` (C++26, P1928), Java `Vector<E>` + `VectorSpecies<E>`, C `__m128`/`__m256`/`__m512` untyped registers, Python `numpy` ndarrays; named aliases below are the stable surface).

| 128-bit | 256-bit | 512-bit | Element |
| :--- | :--- | :--- | :--- |
| `i8x16` `u8x16` | `i8x32` `u8x32` | `i8x64` `u8x64` | 8-bit integer |
| `i16x8` `u16x8` `f16x8` `bf16x8` | `i16x16` `u16x16` `f16x16` `bf16x16` | `i16x32` `u16x32` `f16x32` `bf16x32` | 16-bit integer / half / bfloat16 |
| `i32x4` `u32x4` `f32x4` | `i32x8` `u32x8` `f32x8` | `i32x16` `u32x16` `f32x16` | 32-bit |
| `i64x2` `u64x2` `f64x2` | `i64x4` `u64x4` `f64x4` | `i64x8` `u64x8` `f64x8` | 64-bit |

Masks: `m8x16 m16x8 m32x4 m64x2`, `m8x32 ... m64x4`, `m8x64 m16x32 m32x16 m64x8`. Mask representation is ISA-specific but the API is not: AVX-512/SVE/RVV use true predicate registers (1 bit per lane, `kmov`-able), SSE/AVX2/NEON use vector-wide all-ones/zero lane masks; `Mask::to_bitmask() -> u64` and `Mask::from_bitmask(u64)` convert (`movemask` / `vpmovmskb` / `cmpeq + ushrn` on NEON).

Layout: a vector is `size_of = bits/8` bytes, `align_of = bits/8` (capped at 64). `repr` is a plain array of lanes in lane order (lane 0 at the lowest address, little-endian lanes), so `bytemuck`-style reinterpretation (`bitcast`, Section 6.5) between same-width vectors is a no-op.

---

# 3. CONSTRUCTION & MEMORY ACCESS

All of these are `COMPUTE`.

```vetra
$class: "SimdMem" {
    # construction
    $fn:"splat"[V, T](T val) -> V;                                            # broadcast
    $fn:"from_array"[V, T, N](&$arr[T, N] a) -> V;
    $fn:"to_array"[V, T, N](&V v) -> $arr[T, N];
    $fn:"iota"[V, T](T start, T step) -> V;                                   # [start, start+step, ...]
    $fn:"zero"[V]() -> V;
    $fn:"lane"[V, T](&V v, u32 index) -> T;                                   # index must be a compile-time constant < N
    $fn:"with_lane"[V, T](&V v, u32 index, T val) -> V;
    $fn:"try_lane"[V, T](&V v, u32 index) -> Result[T, SimdError];            # runtime index; ErrLaneIndexOutOfRange

    # contiguous loads/stores
    $fn:"load_aligned"[V, T](*const T ptr) -> V;                              # UB-free only if ptr % align_of(V) == 0 (checked in debug: ErrMisaligned)
    $fn:"load_unaligned"[V, T](*const T ptr) -> V;                            # vmovdqu / ldr q / vle
    $fn:"store_aligned"[V, T](&V v, *mut T ptr) -> $void;
    $fn:"store_unaligned"[V, T](&V v, *mut T ptr) -> $void;
    $fn:"load_slice_or"[V, T](&[T] s, T fallback) -> V;                       # loads min(len, N) lanes, rest = fallback; never reads past the slice (safe tail)
    $fn:"store_slice"[V, T](&V v, &mut [T] s) -> u32;                         # stores min(len, N) lanes, returns count
    $fn:"load_dup_lane"[V, T](*const T ptr) -> V;                             # load scalar + broadcast (vbroadcastss / ld1r)

    # masked access: masked-off lanes are NOT accessed (no page fault, no store)
    $fn:"masked_load"[V, T, M](*const T ptr, &M mask, &V fallback) -> V;      # vmovups{k} / maskload / ld1 pg
    $fn:"masked_store"[V, T, M](&V v, *mut T ptr, &M mask) -> $void;
    $fn:"expand_load"[V, T, M](*const T ptr, &M mask, &V fallback) -> V;      # vexpandps / sve compact inverse: loads popcount(mask) contiguous elements into the selected lanes
    $fn:"compress_store"[V, T, M](&V v, *mut T ptr, &M mask) -> u32;          # vcompressps / svcompact: stores selected lanes contiguously, returns count

    # gather / scatter
    $fn:"gather"[V, T, I](*const T base, &I indices, u8 scale) -> V;          # vpgatherdd / ld1w (gather) / vluxei
    $fn:"gather_masked"[V, T, I, M](*const T base, &I indices, u8 scale, &M mask, &V fallback) -> V;
    $fn:"scatter"[V, T, I](&V v, *mut T base, &I indices, u8 scale) -> $void; # AVX-512 / SVE only; emulated (lane loop) elsewhere
    $fn:"scatter_masked"[V, T, I, M](&V v, *mut T base, &I indices, u8 scale, &M mask) -> $void;
    $fn:"try_gather"[V, T, I](&[T] base, &I indices) -> Result[V, SimdError]; # bounds-checked form; ErrGatherIndexOutOfBounds

    # streaming and prefetch
    $fn:"store_nontemporal"[V, T](&V v, *mut T ptr) -> $void;                  # vmovntps / stnp: bypasses cache; must be followed by `stream_fence()` before other cores read
    $fn:"stream_fence"() -> $void;                                             # sfence (x86) / dmb ishst; ordering of non-temporal stores
    $fn:"prefetch_read"[T](*const T ptr, u8 locality) -> $void;               # prefetcht0/1/2/nta, prfm pldl1keep..
    $fn:"prefetch_write"[T](*const T ptr, u8 locality) -> $void;              # prefetchw, prfm pstl1keep

    # structure-of-arrays helpers
    $fn:"load_interleaved2"[V, T](*const T ptr) -> (V, V);                    # de-interleave AoS pairs (ld2, vpermt2/shuffles)
    $fn:"load_interleaved3"[V, T](*const T ptr) -> (V, V, V);                 # RGB -> R,G,B planes (ld3)
    $fn:"load_interleaved4"[V, T](*const T ptr) -> (V, V, V, V);              # RGBA (ld4)
    $fn:"store_interleaved2"[V, T](&V a, &V b, *mut T ptr) -> $void;
    $fn:"store_interleaved3"[V, T](&V a, &V b, &V c, *mut T ptr) -> $void;
    $fn:"store_interleaved4"[V, T](&V a, &V b, &V c, &V d, *mut T ptr) -> $void;
}
```

Memory-model and safety rules:
- **Alignment**: `*_aligned` requires natural vector alignment (16/32/64 B); violating it raises `#GP` on x86 for legacy-SSE `movaps`, an alignment fault on strict ARM configurations; in debug builds the library checks and reports `ErrMisaligned(addr)`. VEX/EVEX-encoded loads (`vmovups`) tolerate misalignment but a cache-line split costs ~2x; hence `load_unaligned` is the default recommendation, aligned forms are for hot loops with `$vmem` 64-byte-aligned buffers.
- **Masked access** never touches masked-off lanes: a fault-free tail at the end of a buffer or page boundary is therefore legal (AVX-512 `k` masks and SVE predicates suppress faults; SSE/AVX2 `maskmov` suppresses faults for AVX2 `vmaskmovps`/`vpmaskmovd` loads; the NEON fallback uses a scalar tail so the guarantee holds on every ISA).
- **Gather/scatter**: indices are signed 32/64-bit lane vectors scaled by `scale` in {1,2,4,8}; a gather on an ISA without hardware support (NEON, SSE) is a lane loop and is flagged `W_SIMD_EMULATED_GATHER` (id pending the lint registry, gap `R2-B2-02`); overlapping scatter indices are well-defined only in **lane order** (the highest lane wins), identical on every ISA (the emulated loop is in lane order; AVX-512 `vpscatterdd` also guarantees that order, SVE `st1w` scatter does for the first-fault-free case).
- **Non-temporal stores** are weakly ordered: another core may observe them after later ordinary stores; `stream_fence()` restores order. They require alignment.
- **Strict aliasing**: vector loads/stores are *may-alias* accesses (the type of the vector is not the type of memory), so the compiler never uses TBAA to reorder them against scalar accesses.

---

# 4. ARITHMETIC, COMPARISON, BITWISE, SHIFT & INTEGER SPECIAL OPERATIONS

All `COMPUTE`, all lanewise unless stated. `V` is any vector type of the correct element class; `M` its mask type.

## 4.1 Arithmetic

| Operation | Methods | Integer semantics | Float semantics | Lowering (x86 / NEON / SVE / RVV) |
| :--- | :--- | :--- | :--- | :--- |
| add / sub | `add`, `sub` | wrapping (two's complement) | IEEE-754 | `paddX`/`vaddps` / `add`,`fadd` / `add`,`fadd` / `vadd`,`vfadd` |
| saturating add/sub | `add_sat`, `sub_sat` | clamp to `[MIN, MAX]` of the element type (signed and unsigned) | n/a | `paddsb/w`,`paddusb/w` (8/16-bit only) / `sqadd`,`uqadd` / `sqadd` / `vsadd(u)` ; 32/64-bit: compare+blend |
| checked | `checked_add`, `checked_sub`, `checked_mul` -> `(V, M overflow)` | overflow mask | n/a | add + compare |
| mul | `mul` | low half of the product (wrapping) | IEEE | `pmulld`,`vpmullq`(AVX512DQ) / `mul` / `mul` / `vmul` ; 64-bit mul on AVX2 is emulated from 32x32 |
| widening mul | `mul_widen_lo`, `mul_widen_hi`, `mul_even`, `mul_odd` -> double-width | exact | n/a | `pmuldq/pmuludq`, `pmovzx`+`pmul` / `smull`,`umull(2)` / `smullb/t` / `vwmul(u)` |
| high mul | `mul_high` | upper half of the full product (signed/unsigned variants) | n/a | `pmulhw/pmulhuw` / `sqdmulh` family / `smulh` / `vmulh(u)` ; fixed-point arithmetic building block |
| rounding high mul | `mul_high_round` | `(a*b + 2^(B-1)) >> B` | n/a | `pmulhrsw` / `sqrdmulh` |
| multiply-add | `madd` (pairs: `a0*b0 + a1*b1` into next-wider lane) | exact | n/a | `pmaddwd`, `pmaddubsw` / `smlal` / `sdot`... |
| fused multiply-add | `fma(mult, acc)`, `fms`, `fnma`, `fnms` | n/a | single rounding | `vfmadd231ps` etc. / `fmla`,`fmls` / `fmla` / `vfmacc` |
| div | `div` | not provided for integers (use `div_const` via multiply-high) | IEEE | `divps` / `fdiv` (A64 only) / `fdiv` / `vfdiv` |
| neg / abs | `neg`, `abs`, `abs_diff` | `abs(MIN) = MIN` (wrapping); `abs_diff` -> unsigned type | exact sign-bit ops | `pabsX`, `psubX`+blend / `abs`,`sabd`,`uabd` / ... |
| min / max | `min`, `max`, `clamp(lo, hi)` | exact | NaN rules in 5.2 | `pminXX/pmaxXX`, `minps` / `smin`,`fmin`,`fminnm` ... |
| average | `avg_round` (`(a + b + 1) >> 1` without overflow) | unsigned 8/16 | n/a | `pavgb/pavgw` / `urhadd` |
| remainder / floor-div by constant | `div_const(c)`, `rem_const(c)` | magic-number multiply (Granlund-Montgomery) | n/a | `pmuludq` + shifts |

## 4.2 Comparison (returns a mask) and selection

```vetra
$class: "SimdCmp" {
    $fn:"eq"[V, M](&V a, &V b) -> M;       $fn:"ne"[V, M](&V a, &V b) -> M;
    $fn:"lt"[V, M](&V a, &V b) -> M;       $fn:"le"[V, M](&V a, &V b) -> M;
    $fn:"gt"[V, M](&V a, &V b) -> M;       $fn:"ge"[V, M](&V a, &V b) -> M;
    $fn:"is_nan"[V, M](&V a) -> M;         $fn:"is_finite"[V, M](&V a) -> M;      $fn:"is_inf"[V, M](&V a) -> M;
    $fn:"unordered"[V, M](&V a, &V b) -> M;                                      # either lane NaN
    $fn:"select"[V, M](&M mask, &V if_true, &V if_false) -> V;                   # per-lane ternary (blend)
    $fn:"between"[V, M](&V x, &V lo, &V hi) -> M;                                # lo <= x <= hi, single compare via unsigned-subtract trick for integers
    $fn:"sign_mask"[V, M](&V a) -> M;                                            # lanes with the sign bit set
}
```

Comparison semantics: signed/unsigned follow the element type (SSE/AVX2 lack unsigned compares: lowered via sign-flip XOR + signed compare, or `pmaxu`+`pcmpeq`); float compares are ordered-quiet for `eq/lt/le/gt/ge` (false on NaN), `ne` is unordered-quiet (true on NaN), matching IEEE and Rust/C. Result masks are `M` (true predicate on AVX-512/SVE/RVV, all-ones lane on SSE/AVX2/NEON).

## 4.3 Bitwise and shifts

| Operation | Methods | Notes |
| :--- | :--- | :--- |
| and / or / xor / not / and-not | `bitwise_and`, `bitwise_or`, `bitwise_xor`, `bitwise_not`, `and_not` (`a & !b`) | on float vectors operate on the bit pattern (`vandps`) |
| ternary logic | `ternary(a, b, c, imm8)` | AVX-512 `vpternlogd` (any 3-input boolean function in one instruction); emulated with and/or elsewhere |
| shift by constant | `shl_const[N]`, `shr_const[N]` (logical for unsigned, arithmetic for signed), `sar_const`, `rotl_const`, `rotr_const` | shift counts `>= element bits` produce **0** (logical) / sign fill (arithmetic) for the *variable* forms, constant forms require `N < bits` at compile time |
| per-lane variable shift | `shl_var`, `shr_var`, `sar_var`, `rotl_var`, `rotr_var` | `vpsllvd/q` (AVX2 32/64-bit), `vpsllvw` (AVX-512BW); `ushl/sshl` (NEON); `lsl/lsr/asr` (SVE); `vsll/vsrl/vsra` (RVV); 8-bit lanes emulated |
| funnel shift | `funnel_shl(a, b, n)`, `funnel_shr` | AVX-512 VBMI2 `vpshld/vpshrd`; emulated |
| population count | `popcount` | AVX-512 BITALG (8/16-bit), VPOPCNTDQ (32/64-bit); NEON `cnt` (8-bit) + widening; SVE `cnt`; RVV Zvbb `vcpop`; otherwise nibble-LUT (`pshufb`) + `psadbw` |
| leading/trailing zeros | `leading_zeros`, `trailing_zeros` | AVX-512CD `vplzcntd/q`; `clz` (NEON/SVE); emulated via float-convert trick or `popcount` |
| byte swap / bit reverse | `swap_bytes`, `reverse_bits` | `pshufb` / `rev`,`rbit` / SVE `revb`,`rbit` |
| carry-less multiply | `clmul_lo`, `clmul_hi` (64x64 -> 128 per 128-bit lane) | `pclmulqdq` / `vpclmulqdq` (VPCLMULQDQ for 256/512) / `pmull` / RVV Zvbc: used by CRC-32/CRC-64 and GHASH |
| GF(2^8) | `gf2p8_mul`, `gf2p8_affine` | x86 GFNI (`vgf2p8mulb`, `vgf2p8affineqb`), SVE2 `bext`/AES extensions; emulated by LUT |
| AES / SHA | see `$std::crypto` (they use `$std::arch` `aesenc`/`sha256rnds2`) | not exposed as generic lanewise ops |
| bit gather/scatter | `bit_extract(mask)`, `bit_deposit(mask)` | `pext/pdep` (BMI2) per 64-bit lane (AVX-512 `vpshufbitqmb` related), SVE2 `bext/bdep` |
| lane compare + movemask | `to_bitmask` | `pmovmskb`, `movmskps` |

## 4.4 Integer special operations

| Operation | Methods | Semantics |
| :--- | :--- | :--- |
| widen / narrow | `widen_lo`, `widen_hi`, `widen_even`, `widen_odd`; `narrow`, `narrow_sat`, `narrow_trunc` | sign- or zero-extend per element type; narrowing truncates (`narrow_trunc`) or saturates (`narrow_sat`: `packsswb/packuswb`, `sqxtn/uqxtn`) |
| sum of absolute differences | `sad_u8` -> `u64x(N/8)` | `psadbw` / `uabdl`+`uadalp`; backbone of motion estimation and `memcmp`-like scans |
| dot-product accumulate | `dot_i8_i32(a, b, acc)` | AVX-VNNI/AVX-512 VNNI `vpdpbusd` (u8 x i8), `vpdpwssd` (i16 x i16); ARM dotprod `sdot/udot`/`usdot`; SVE `sdot`; RVV Zvqdotq; emulated with `madd` |
| matrix tile | see `$std::arch::amx` / SME in Section 9.3 | outer-product accumulate on 2D tile registers |
| table lookup | Section 6.3 | |
| conflict detect | `conflict_mask` | AVX-512CD `vpconflictd` (finds duplicate indices inside a vector, for safe histogram updates); SVE2 `histcnt` |
| histogram | `histogram_u8` (256-bin) | built on conflict detection or privatised per-lane counters (Section 13.7) |

---

# 5. FLOATING-POINT OPERATIONS, MATH FUNCTIONS & NUMERICS

## 5.1 Operations

| Group | Methods | Notes |
| :--- | :--- | :--- |
| basic | `sqrt`, `rcp_est`, `rsqrt_est`, `rcp_refined`, `rsqrt_refined` | `rcp_est`/`rsqrt_est` are hardware estimates (`vrcp14ps` 14-bit, `rcpps` 12-bit, NEON `frecpe` 8-bit): **ISA-dependent results**; `*_refined` adds Newton-Raphson steps to reach full precision and is bit-reproducible only per ISA |
| rounding | `floor`, `ceil`, `trunc`, `round_even` (banker's), `round_away`, `round_mode(RoundingMode)` | `roundps`/`vrndscaleps` / `frintm/p/z/n/a` |
| sign/magnitude | `abs`, `neg`, `copysign`, `sign` | bit operations |
| min/max | `min`, `max` (IEEE `minNum/maxNum`: NaN loses), `min_propagate_nan`, `max_propagate_nan` (NaN wins), `min_total_order`, `max_total_order` | x86 `minps` returns the *second operand* when either is NaN, so the library emits the compare+blend sequence to obtain the documented behaviour (`fmin/fmaxnm` natively on ARM) |
| fused | `fma`, `fms`, `fnma`, `fnms` | exact single rounding, **always** hardware or correct software emulation (never a separate mul + add): determinism guarantee |
| scaling | `ldexp`, `frexp`, `get_exponent`, `get_mantissa`, `scalef` | `vscalefps`, `vgetexpps`, `vgetmantps` |
| classify | `fpclass(mask_of_classes)` | `vfpclassps` (AVX-512DQ): NaN, +/-Inf, +/-0, denormal, negative |
| transcendental (vector libm) | `exp`, `exp2`, `expm1`, `log`, `log2`, `log10`, `log1p`, `pow`, `sin`, `cos`, `tan`, `sincos`, `asin`, `acos`, `atan`, `atan2`, `sinh`, `cosh`, `tanh`, `erf`, `erfc`, `lgamma`, `cbrt`, `hypot` | polynomial/table implementations (SLEEF/SVML class): accuracy tiers `Ulp1` (<= 1 ULP, default), `Ulp35` (<= 3.5 ULP, faster), `Ulp4096` (approximate `exp/log/tanh` for ML, bf16-level) selected by the `SimdMathPrecision` parameter; every function is documented with its maximum ULP error and is **identical across ISAs when `Ulp1`** (same algorithm, FMA required, same rounding of constants). The `Ulp1` kernels of `exp`, `log`, `sin`, `cos` and the functions derived from them are specified, with coefficient tables, special values, the `[3/4, 3/2)` `log` interval and the lane-count independence rule, in [`../math/std-math-library.md`](../math/std-math-library.md) Section 10 (measured `<= 0.96` ulp, zero mismatches between scalar, 4-lane and 8-lane forms); `log2`, `pow`, `atan2`, `erf`, `lgamma` have no verified kernel yet |
| conversion | int<->float, `f32<->f16`, `f32<->bf16`, `f64<->f32`, float<->fixed | Section 6.5 |
| complex | `cmul`, `cmul_conj`, `cmla` on interleaved (re, im) pairs | AVX-512 `vfmaddsub`, ARM `fcmla` (FEAT_FCMA) / SVE `fcmla`, RVV via widening |

```vetra
$enum: SimdMathPrecision { Ulp1, Ulp35, Ulp4096 }
$enum: RoundingMode { NearestEven, TowardZero, TowardPositive, TowardNegative, AwayFromZero }
```

## 5.2 Determinism and numerics rules

1. **IEEE-754 binary32/64** semantics for `add/sub/mul/div/sqrt/fma/min/max/convert` are exact and ISA-independent.
2. **Denormals**: FTZ/DAZ is **off** by default (`$std::simd::fp_env::set_flush_denormals(true)` enables it per thread and is the documented route to avoid the 100-150 cycle denormal penalty in DSP/ML loops). Setting it changes results and is process-visible: it is a scoped RAII guard `FlushDenormalsGuard`.
3. **Rounding mode** is the per-thread FP environment (`MXCSR.RC` / `FPCR.RMode`), default nearest-even; `round_mode` ignores it.
4. **NaN payloads** are propagated as the hardware does (quiet NaN of the first NaN operand on x86; default NaN on ARM when `FPCR.DN`): code must not depend on payload bits. `bit-exact reproducibility across ISAs` is guaranteed only for operations excluding NaN payload and estimates.
5. **Reductions**: `reduce_sum`/`reduce_product` use a fixed tree order **specified by lane count** (pairwise by halves: lane `i` + lane `i + N/2`, recursively), so the result is the same on every ISA for the same type, but it differs from left-to-right scalar summation; `reduce_sum_ordered` is strictly left-to-right (slower, `N-1` dependent adds). `reduce_min/max` are NaN-aware per 5.1.
6. Fused vs unfused: `a.mul(b).add(c)` is *never* contracted into an FMA unless the program opts in with `$fp_contract: fast` (build profile); explicit `fma` is always fused.
7. `f16`/`bf16` arithmetic: `bf16` ops widen to `f32`, compute, and round back (round-to-nearest-even) unless AVX-512 BF16 `vdpbf16ps` / ARM BFDOT is selected through `dot_bf16_f32`; native `f16` arithmetic (AVX-512 FP16, ARMv8.2-FP16) is used when present, else widen-compute-narrow (identical results because the widened operation is exact for add/mul on f16 inputs when rounded once -- except `fma`, which rounds once in f32 then once to f16 and is therefore documented as "double rounding" on fallback ISAs).
8. **Transcendental kernels** (`exp`, `log`, `sin`, `cos`, `tan`, `atan` and everything derived from them at `Ulp1`) are lane-count and ISA independent: element `i` of the result is a function of element `i` of the input only, with the same bits for scalar, any vector width and any tail handling; the tail of a `map`/`for_each_chunk` loop must run the same kernel (masked vector or an identical scalar twin), never a different algorithm. The rule, the instruction mapping and the measurements are in the math spec Section 10.9 and 10.10. Hardware estimates (`rcp_est`, `rsqrt_est`) are excluded from it (rule 5.1) and `$fast_math` may leave it.

---

# 6. SHUFFLES, PERMUTES, LOOKUPS, COMPRESS/EXPAND & CONVERSIONS

## 6.1 Shuffle and permute (compile-time and runtime indices)

```vetra
$class: "SimdShuffle" {
    # constant lane patterns (const-evaluated; lowered to the cheapest instruction: unpack, shufps, vperm2f128, ext, zip/uzp/trn...)
    $fn:"swizzle"[V](&V a, &$arr[u32, N] pattern) -> V;                        # out[i] = a[pattern[i]]
    $fn:"shuffle2"[V](&V a, &V b, &$arr[u32, N] pattern) -> V;                 # indices 0..N-1 pick from a, N..2N-1 from b
    $fn:"reverse"[V](&V a) -> V;
    $fn:"rotate_lanes_left"[V](&V a, u32 count) -> V;                          # `valignd` / `ext`
    $fn:"rotate_lanes_right"[V](&V a, u32 count) -> V;
    $fn:"shift_lanes_left"[V](&V a, u32 count) -> V;                           # zero fill (`pslldq` on bytes)
    $fn:"shift_lanes_right"[V](&V a, u32 count) -> V;
    $fn:"concat_shift"[V](&V lo, &V hi, u32 count) -> V;                       # `palignr` / `vext`
    $fn:"interleave_lo"[V](&V a, &V b) -> V;                                   # a0 b0 a1 b1 ... (`punpckl*`, `zip1`)
    $fn:"interleave_hi"[V](&V a, &V b) -> V;
    $fn:"deinterleave_even"[V](&V a, &V b) -> V;                               # `uzp1`
    $fn:"deinterleave_odd"[V](&V a, &V b) -> V;                                # `uzp2`
    $fn:"broadcast_lane"[V](&V a, u32 index) -> V;
    $fn:"extract_half"[V, H](&V a, u32 which) -> H;                            # 512 -> 256, 256 -> 128
    $fn:"insert_half"[V, H](&V a, &H h, u32 which) -> V;
    $fn:"combine"[H, V](&H lo, &H hi) -> V;
    $fn:"transpose_4x4"(&mut $arr[f32x4, 4] rows) -> $void;                    # in-register 4x4 f32 transpose (unpack + movelh/hl)
    $fn:"transpose_8x8"(&mut $arr[f32x8, 8] rows) -> $void;
    $fn:"transpose_16x16"(&mut $arr[f32x16, 16] rows) -> $void;

    # runtime-index permutes
    $fn:"permute"[V, I](&V source, &I indices) -> V;                           # out[i] = source[indices[i] mod N] ; `vpermps`, `vpermd`, `vpermw`(BW), `vpermb`(VBMI), SVE `tbl`, RVV `vrgather`
    $fn:"permute2"[V, I](&V a, &V b, &I indices) -> V;                         # two-table permute (`vpermt2ps`, `tbl2`)
    $fn:"permute_masked"[V, I, M](&V source, &I indices, &M mask, &V fallback) -> V;
}
```

`vector_permute(f32x16 source, i32x16 indices) -> f32x16` (Section 7) is the f32x16 specialisation. Index semantics are uniform: indices are taken **modulo the lane count** by `permute` (hardware `vpermd` uses the low `log2 N` bits; where the hardware instead zeroes out-of-range lanes (`pshufb` with bit 7, NEON `tbl`), the library offers `lookup_or_zero` below to make the choice explicit).

## 6.2 Compress / expand / select-by-mask

| Operation | Method | Semantics | Lowering |
| :--- | :--- | :--- | :--- |
| compress | `compress(v, mask) -> V` + `popcount(mask)` | selected lanes packed into the low lanes, rest undefined (or zero with `compress_zero`) | AVX-512 `vcompressps`; SVE `compact`; RVV `vcompress`; SSE/AVX2: LUT of `pshufb` controls (256-entry for 8 lanes, `pext`-assisted) |
| expand | `expand(v, mask) -> V` | inverse of compress | `vexpandps`; SVE emulated with `splice`/`tbl` |
| left-pack (filter) | `left_pack(v, mask, dst) -> u32` | store the selected lanes contiguously (SIMD `filter`/stream compaction) | `compress_store` |

## 6.3 Byte-lookup tables (`pshufb` family)

```vetra
$class: "SimdLookup" {
    $fn:"lookup16"(&u8x16 table, &u8x16 indices) -> u8x16;                    # out[i] = table[indices[i] & 15]  (pshufb with high bits masked; NEON `tbl` 1-reg with OOB->0 variant `lookup16_or_zero`)
    $fn:"lookup16_or_zero"(&u8x16 table, &u8x16 indices) -> u8x16;            # out[i] = (indices[i] < 16) ? table[indices[i]] : 0
    $fn:"lookup32"(&u8x32 table, &u8x32 indices) -> u8x32;                    # per-128-bit-lane on AVX2 (`vpshufb`), full 32-entry on AVX-512VBMI/SVE `tbl`
    $fn:"lookup64"(&u8x64 table, &u8x64 indices) -> u8x64;                    # AVX-512 VBMI `vpermb`; emulated with two `vpermi2b`
    $fn:"lookup128"(&$arr[u8x16, 8] table, &u8x16 indices) -> u8x16;          # 128-entry table; NEON `tbl` with 4-8 registers
}
```

Lookup tables are the key primitive for popcount, base64, hex, UTF-8 classification, GF(2^8) and Huffman decoding (kernels in Section 13). `lookup32` on AVX2 operates **independently in each 128-bit half** (a hardware property) and is documented so; portable code uses `lookup16`.

## 6.4 Conversions

| From -> To | Methods | Semantics |
| :--- | :--- | :--- |
| int <-> float | `to_f32`, `to_f64`, `to_i32_trunc`, `to_i32_round`, `to_i32_sat` (saturating, NaN -> 0), `to_u32_*`, `to_i64_*` | `cvttps2dq` returns `0x80000000` for out-of-range / NaN: the library's default `to_i32_trunc` is **defined** (saturating, NaN -> 0, matching Rust `as`); the raw hardware behaviour is available as `to_i32_trunc_raw` |
| f32 <-> f16 / bf16 | `to_f16`, `from_f16`, `to_bf16` (round-to-nearest-even), `to_bf16_trunc`, `from_bf16` | `vcvtps2ph` (F16C), `vcvtneps2bf16` (AVX512-BF16) / `fcvtn`, `bfcvt`; software fallback bit manipulation |
| f32 <-> f8 | `to_e4m3`, `to_e5m2`, `from_e4m3`, `from_e5m2` | saturating by default (OCP FP8); AVX10.2 `vcvt*2phf8` / Hopper-class on GPUs |
| widen/narrow | Section 4.4 | |
| f64 <-> f32 | `to_f32_pair`, `to_f64_lo/hi` | |
| fixed-point | `to_fixed[FRAC]`, `from_fixed[FRAC]` | scaled round |
| bitcast | `bitcast[W](v)` | reinterpret bits, same total width, no instruction |
| zero/sign extend bytes | `u8_to_u32_lanes`, `i8_to_i32_lanes` | `pmovzxbd` / `ushll` chains |
| mask <-> bitmask <-> vector | `Mask::to_bitmask`, `from_bitmask`, `to_vector`, `from_vector` | all-ones lane vector <-> predicate register |

---

# 7. MASKS & CONDITIONAL VECTOR PREDICATION ($std::simd::mask)

Branch-free algorithms utilizing vector masks:

```vetra
$struct: m32x16 {
    u16 bitmask;

    $fn:"select"(f32x16 if_true, f32x16 if_false) -> f32x16;
    $fn:"any"() -> bool;
    $fn:"all"() -> bool;
    $fn:"none"() -> bool;
    $fn:"count"() -> u32;                         # popcount
    $fn:"first_set"() -> Option[u32];             # tzcnt / svbrka+cntp / vfirst
    $fn:"last_set"() -> Option[u32];
    $fn:"and"(&m32x16 o) -> m32x16;  $fn:"or"(&m32x16 o) -> m32x16;  $fn:"xor"(&m32x16 o) -> m32x16;  $fn:"not"() -> m32x16;
    $fn:"from_count"(u32 n) -> m32x16;                 # first n lanes set (tail masks: `(1 << n) - 1`, `svwhilelt`, RVV `vsetvl` implicit)
    $fn:"to_bitmask"() -> u64;
    $fn:"from_bitmask"(u64 bits) -> m32x16;
    $fn:"prefix_mask_before_first"() -> m32x16;   # lanes strictly before the first set lane (SVE `brkb`, `blsmsk`)
}

$fn:"vector_blend"(m32x16 mask, f32x16 a, f32x16 b) -> f32x16;
$fn:"vector_permute"(f32x16 source, i32x16 indices) -> f32x16;
```

(`m64x8` is declared with the same surface in Section 14.2 with `u8 bitmask`; mask types for every lane width follow the table of Section 2.3.) Mask-register costs: AVX-512 `kmov` between GPR and `k` is 1-3 cycles; `kortest` sets flags for `any/all/none` without leaving the mask domain; on AVX2/NEON `any/all` need a `movemask`/`umaxv`. Prefer *mask-domain* loops (`while !mask.none()`) on AVX-512/SVE.

Masked (predicated) operations: every arithmetic/bitwise/shuffle method has a `*_masked(mask, fallback_or_src)` form (`add_masked`, `mul_masked`, `fma_masked`, ...) that compiles to `{k}` / `{z}` merge- or zero-masking on AVX-512, `op_m`/`op_z` on SVE and `vm`-masked ops on RVV; elsewhere to `select(mask, op(a, b), fallback)`. Merge vs zero is explicit: `*_masked(mask, src)` merges lanes from `src`; `*_maskz(mask)` zeroes them. Masked-off lanes **do not raise floating-point exceptions** (AVX-512/SVE guarantee), but the emulated path computes then blends: FP flag side effects are not observable through `$fp_env` in portable code.

---

# 8. HORIZONTAL OPERATIONS & REDUCTIONS

| Method | Result | Order | Notes |
| :--- | :--- | :--- | :--- |
| `reduce_sum`, `reduce_add` | scalar | pairwise tree (Section 5.2) | for integers exact modulo 2^bits |
| `reduce_sum_ordered` | scalar | left-to-right | `N-1` dependent adds |
| `reduce_product` | scalar | pairwise tree | |
| `reduce_min`, `reduce_max` | scalar | NaN-aware (Section 5.1) | `phminposuw` for u16x8 min+index; `fminv`/`smaxv` on NEON |
| `reduce_and`, `reduce_or`, `reduce_xor` | scalar | any | |
| `reduce_min_index`, `reduce_max_index` | `(value, lane)` | first occurrence wins ties | argmin/argmax in one pass |
| `prefix_sum_inclusive`, `prefix_sum_exclusive` | vector | log-step (`log2 N` shift+add) | scan; used by Section 13.6 |
| `segmented_reduce` | vector | | by-key partial sums within a vector |
| `dot(a, b)` | scalar | pairwise tree of lanewise products (`fma`-fused) | `reduce_sum(a.mul(b))` with fused first level |
| `any`, `all`, `none`, `count` on masks | bool / u32 | | Section 7 |

`reduce_*` return the element type; for narrow integer elements a widening variant (`reduce_sum_widen -> i64`/`u64`) avoids overflow without a separate widen step (`psadbw` for u8, `uaddlv`/`saddlv`).

---

# 9. SCALABLE VECTORS: ARM SVE/SVE2/SME, RISC-V V, AVX10

## 9.1 Length-agnostic model

```vetra
$struct: ScalableConfig {
    u32 vl_bits;                 # current vector length (SVE: 128..2048 in 128-bit steps; RVV: VLEN * LMUL)
    u32 vlen_min;                # architectural minimum guaranteed on every conforming implementation
    bool is_streaming;           # SME streaming mode active
    u8 lmul_x8;                  # RVV register grouping: 1/8 .. 8 encoded x8 (1,2,4,8,16,32,64)
}

$class: "Scalable" {
    $fn:"config"() -> ScalableConfig;                                          # COMPUTE: cached CNTB / `vlenb` read
    $fn:"lanes"[T]() -> u32;                                                   # lanes of element type T at the current VL (SVE `cntw`; RVV `vsetvl` AVL=inf)
    $fn:"while_lt"[M](u64 i, u64 n) -> M;                                      # predicate with lanes i..min(i+VL, n): SVE `whilelt`, RVV `vsetvl`: THE loop-control primitive (no scalar tail needed)
    $fn:"set_vl"(u64 requested_lanes, u8 sew_bits) -> u32;                     # RVV `vsetvli`: returns the granted lane count (<= requested); SVE returns min(requested, lanes)
}
```

Loop pattern (vector-length agnostic, tail-free):

```vetra
$fn:"vla_saxpy"(f32 a, *const f32 x, *mut f32 y, u64 n) -> $void {
    $var: u64 i <- 0u;
    while (i < n) {
        $var: PredF32 pg <- Scalable::while_lt(i, n);                 # all-lanes mask except the final partial iteration
        $var: SveF32 vx <- SimdMem::masked_load(x + i, &pg, &SveF32::zero());
        $var: SveF32 vy <- SimdMem::masked_load(y + i, &pg, &SveF32::zero());
        SimdMem::masked_store(&vx.fma_masked(&pg, &SveF32::splat(a), &vy), y + i, &pg);
        i <- i + (Scalable::lanes[f32]() as u64);
    }
}
```

Scalable types (`SveF32`, `SveF64`, `SveI8..SveU64`, `PredF32`...) are **sizeless** at compile time: they cannot be stored in structs or arrays of static size, cannot be `sizeof`'d, and can only be passed/returned by value in registers (ABI: AAPCS64 SVE PCS). Fixed-size `f32x16` on an SVE machine with VL=512 is the same register; with VL=256 it is lowered to two registers (`2 x z`), with VL=128 to four, transparently (Section 17).

## 9.2 ISA-specific feature tables

| Feature set | Key capability | `SimdIsaFeature` |
| :--- | :--- | :--- |
| x86: SSE2 (baseline x86-64), SSSE3 (`pshufb`), SSE4.1 (blend, `ptest`, `pmulld`), SSE4.2 (`pcmpestri`, `crc32`, `popcnt`) | 128-bit | `Sse2`..`Sse42` |
| x86: AVX, AVX2 (256-bit int, gather, variable shifts), FMA3, F16C, BMI1/BMI2 (`pext/pdep/tzcnt`), VAES, VPCLMULQDQ | 256-bit | `Avx`, `Avx2`, `Fma3`, `F16c`, `Bmi2`, `Vaes`, `Vpclmulqdq` |
| x86: AVX-512 F (core, masks, scatter), CD (conflict/lzcnt), BW (8/16-bit), DQ (64-bit mul, fpclass), VL (256/128-bit EVEX forms), VBMI/VBMI2, VNNI, BF16, FP16, IFMA (52-bit multiply-add), VPOPCNTDQ, BITALG, GFNI | 512-bit + 128/256 with masks | `Avx512F`, `Avx512Cd`, `Avx512Bw`, `Avx512Dq`, `Avx512Vl`, `Avx512Vbmi`, `Avx512Vbmi2`, `Avx512Vnni`, `Avx512Bf16`, `Avx512Fp16`, `Avx512Ifma`, `Avx512Vpopcntdq`, `Avx512Bitalg`, `Gfni` |
| x86: AVX-VNNI (VEX 256-bit), AVX-IFMA, AVX-NE-CONVERT, AVX10.1 (AVX-512 feature set at 128/256/512 selectable), AVX10.2 (FP8 conversions, min/max NaN-propagating, saturating converts), APX (32 GPRs) | | `AvxVnni`, `Avx10_1`, `Avx10_2` |
| x86: AMX-TILE, AMX-INT8, AMX-BF16, AMX-FP16 (8 tile registers, 1 KiB each, TMUL) | matrix tiles | `AmxTile`, `AmxInt8`, `AmxBf16`, `AmxFp16` |
| ARM: NEON (ASIMD), FP16, BF16, DotProd, I8MM, FCMA, AES/PMULL/SHA, SHA3, SM4 | 128-bit | `ArmNeon`, `ArmFp16`, `ArmBf16`, `ArmDotprod`, `ArmI8mm` |
| ARM: SVE, SVE2 (integer DSP, `bext/bdep`, `match/nmatch`, `histcnt`, crypto), SVE2.1, SME/SME2 (streaming mode, ZA tile array, `fmopa` outer product) | scalable | `ArmSve`, `ArmSve2`, `ArmSme`, `ArmSme2` |
| RISC-V: V (1.0), Zvfh, Zvfbfmin, Zvbb (bit manip), Zvbc (clmul), Zvkn (crypto), Zvqdotq | scalable (VLEN 128-65536) | `RiscvV`, `RiscvZvbb`, `RiscvZvbc` |
| WebAssembly: SIMD128, relaxed-simd | 128-bit | `WasmSimd128`, `WasmRelaxedSimd` |

The original enum entries `Sse42`, `Avx2`, `Fma3`, `Avx512F`, `Avx512Bw`, `ArmNeon`, `ArmSve`, `ArmSve2`, `RiscvV` are kept (Section 10.1) and extended.

## 9.3 Matrix tile extensions (AMX / SME)

```vetra
$class: "MatrixTile" {
    $fn:"configure"(TileConfig cfg) -> Result[$void, SimdError];                           # AMX `ldtilecfg` (needs OS permission via arch_prctl; ErrFeatureUnsupported otherwise) / SME `smstart`
    $fn:"zero"(u8 tile) -> $void;
    $fn:"load"(u8 tile, *const $void ptr, u64 stride_bytes) -> $void;
    $fn:"store"(u8 tile, *mut $void ptr, u64 stride_bytes) -> $void;
    $fn:"mma_bf16"(u8 acc, u8 a, u8 b) -> $void;                                           # tdpbf16ps / SME fmopa (BF16 widening)
    $fn:"mma_i8"(u8 acc, u8 a, u8 b, bool a_signed, bool b_signed) -> $void;               # tdpbssd/tdpbsud/tdpbusd/tdpbuud / smopa
    $fn:"release"() -> $void;                                                              # tilerelease / smstop
}
$struct: TileConfig { u8 palette; u8 rows_per_tile; u16 colsb_per_tile; u8 num_tiles; }
```

Tile state is large (8 KiB AMX) and is saved/restored lazily by the scheduler (XSAVE area `XTILEDATA`); a routine that holds a configured tile must not be preempted onto another worker (the `$tc` pins the `$routine` for the tile's lifetime; documented in [`std-kernel-library.md`](std-kernel-library.md) scheduler section).

---

# 10. FEATURE DETECTION, DISPATCH & ISA MAPPING

## 10.1 Detection

```vetra
$enum: SimdIsaFeature {
    Sse42,
    Avx2,
    Fma3,
    Avx512F,
    Avx512Bw,
    ArmNeon,
    ArmSve,
    ArmSve2,
    RiscvV,
    # added in round 2
    Sse2, Ssse3, Sse41, Avx, F16c, Bmi1, Bmi2, Popcnt, Vaes, Vpclmulqdq, Gfni,
    Avx512Cd, Avx512Dq, Avx512Vl, Avx512Vbmi, Avx512Vbmi2, Avx512Vnni, Avx512Bf16, Avx512Fp16, Avx512Ifma, Avx512Vpopcntdq, Avx512Bitalg,
    AvxVnni, Avx10_1, Avx10_2, AmxTile, AmxInt8, AmxBf16, AmxFp16,
    ArmFp16, ArmBf16, ArmDotprod, ArmI8mm, ArmSme, ArmSme2,
    RiscvZvbb, RiscvZvbc, WasmSimd128, WasmRelaxedSimd
}

$fn:"cpu_has_simd_feature"(SimdIsaFeature feat) -> bool;
$fn:"active_vector_width_bits"() -> u32; # Returns 128, 256, 512, or SVE VL
$fn:"preferred_vector_width_bits"() -> u32;        # what the dispatcher selects for f32 loops (256 on AVX-512 parts with licence-based down-clocking, 512 elsewhere)
$fn:"detected_features"() -> $list[SimdIsaFeature];
$fn:"os_enabled"(SimdIsaFeature feat) -> bool;      # CPUID says yes AND the OS enabled the state (XGETBV XCR0 bits 1,2,5,6,7; AMX XTILEDATA permission; SVE `prctl(PR_SVE_SET_VL)`)
```

Detection sources: x86 `CPUID` leaves 1, 7 (sub-leaves 0 and 1), `0xD`, `0x14`, `0x24` (AVX10) plus `XGETBV` (a CPU that advertises AVX but whose OS did not set `XCR0.YMM` must report **false**: the check is `cpuid && os_enabled`); ARM `ID_AA64ISAR0/1_EL1`, `ID_AA64PFR0_EL1` (SVE) via `getauxval(AT_HWCAP/HWCAP2)` or the `mrs` trap emulation (Linux) / `sysctlbyname` (macOS) / `IsProcessorFeaturePresent` (Windows); RISC-V `hwprobe` syscall / `misa` / device tree `riscv,isa`. The result is cached once at process start (`COMPUTE`, `O(1)`).

## 10.2 Function multiversioning and dispatch

```vetra
$struct: SimdDispatch[F] { $list[(SimdIsaFeature, F)] candidates; F fallback; }        # first candidate whose feature set is present wins; `fallback` is the baseline ISA body

$class: "Dispatcher" {
    $fn:"resolve"[F](&SimdDispatch[F] d) -> F;                                # COMPUTE: run once, cache in a function pointer (IFUNC-style); idempotent, thread-safe (relaxed atomic store of the same value)
    $fn:"force"(SimdIsaFeature ceiling) -> $void;                             # test hook / `VETRA_SIMD_MAX=avx2`: caps the ISA the dispatcher may select
}
```

Compiler-level equivalents (conventions): `@cfg(target_feature = "avx512f")` for static selection (see [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md)); `@target_feature("avx2")` / `@multiversion` per-function ISA attributes are **PENDING CONVENTION (R2-A4-09)** (reused gap id) -- until adopted use the `Dispatcher` above. The baseline for `x86-64` is SSE2; `x86-64-v2` (SSE4.2), `-v3` (AVX2+FMA+BMI2), `-v4` (AVX-512 F/BW/CD/DQ/VL) are the standard psABI microarchitecture levels used as `$target_cpu` values.

## 10.3 Universal ISA mapping table (representative operations)

| Operation (f32 lanes) | SSE4.2 / AVX2 / AVX-512 | ARM NEON / SVE | RISC-V V | WASM SIMD128 |
| :--- | :--- | :--- | :--- | :--- |
| add | `addps` / `vaddps ymm` / `vaddps zmm` | `fadd v.4s` / `fadd z.s` | `vfadd.vv` | `f32x4.add` |
| fma | `vfmadd231ps` | `fmla` | `vfmacc.vv` | `f32x4.relaxed_madd` (relaxed) |
| compare lt | `cmpltps` / `vcmpps k` | `fcmgt` / `fcmlt p` | `vmflt.vv` | `f32x4.lt` |
| blend | `blendvps` / `vblendmps k` | `bsl` / `sel` | `vmerge.vvm` | `v128.bitselect` |
| shuffle (const) | `shufps`, `vpermilps`, `vperm2f128` | `zip/uzp/trn/ext` | `vslideup/down`, `vrgather` | `i8x16.shuffle` |
| permute (runtime) | `vpermps` | `tbl` / SVE `tbl` | `vrgather.vv` | `i8x16.swizzle` (bytes) |
| horizontal add | `haddps`/shuffles | `faddv` / `faddv` | `vfredusum` (unordered) / `vfredosum` | shuffle tree |
| masked store | `vmaskmovps` / `vmovups{k}` | scalar tail / `st1w pg` | `vse32.v` with `v0.t` | n/a (scalar tail) |
| gather | `vgatherdps` / `vgatherdps k` | none / `ld1w (gather)` | `vluxei32` | none |
| convert i32->f32 | `cvtdq2ps` | `scvtf` | `vfcvt.f.x.v` | `f32x4.convert_i32x4_s` |
| sqrt | `sqrtps` | `fsqrt` | `vfsqrt.v` | `f32x4.sqrt` |

`rcp_est`/`rsqrt_est`, `RC` semantics and horizontal-reduction association differ by ISA as stated in Section 5; the table lists *an* instruction, not the only valid lowering.

---

# 11. DATA-PARALLEL DRIVERS, TAILS, LOOPS & THE `SIME` LANE MODEL

## 11.1 Tails and chunking helpers

```vetra
$class: "SimdChunks" {
    $fn:"for_each_chunk"[V, T](&[T] s, $fn(V) -> $void body, $fn(V, u32) -> $void tail_body) -> $void;     # COMPUTE: full-width chunks then one masked tail
    $fn:"map"[V, T](&[T] src, &mut [T] dst, $fn(V) -> V f) -> Result[$void, SimdError];                    # ErrLengthMismatch if src.len != dst.len; chunks + masked tail
    $fn:"fold"[V, T, A](&[T] src, A init, $fn(A, V) -> A f, $fn(A, A) -> A combine) -> A;                  # vector accumulators, then horizontal combine
    $fn:"zip_map"[V, T](&[T] a, &[T] b, &mut [T] dst, $fn(V, V) -> V f) -> Result[$void, SimdError];
}
```

Tail strategies (selected by `TailMode`, default `Masked`): `Masked` (predicated load/store, no scalar loop; AVX-512/SVE/RVV native, AVX2 via `maskmov`), `Overlap` (re-process the last full vector overlapping the previous one -- valid only for idempotent element-wise maps), `Scalar` (scalar epilogue), `Pad` (caller guarantees padded buffers; `$vmem` allocations are 64-byte padded on request via `PaddedBuf`).

## 11.2 Predicated vector lane dispatch & `SimdWarpRoutineBatch` (`$pico_routine` / `SIME`)

Maps Tier 1 `$nano_routine` and Tier 0 `$pico_routine` (`$warp_routine`) executions directly across wide hardware vector lanes (`AVX-512` `zmm` / `ARM SVE2` `z0-z31`) inside `SIME` parallel pipelines:

- Executes `16` (`f32x16`) or `8` (`i64x8`) independent `$nano_routine` data elements per single lockstep clock cycle using mask registers (`m32x16` / `k0-k7` / `P0-P15`) for divergent branch predication without spawning scalar OS threads.
- Pairs seamlessly with `$pipelining: parallel` (`SIME`) so multiple SIMD units run overlapped fetch/decode/FMA/masked-store stages across `$tc` `$worker_pool` cores.

```vetra
$struct: SimdWarpRoutineBatch {
    $active_lane_mask: m32x16;
    $lanes_f32: f32x16;
    $pipeline_depth: uint8;
}

$pico_routine: "sime_predicated_saxpy"(f32x16 a, f32x16 x, f32x16 y, m32x16 mask) -> f32x16 {
    @lane_predicated(mask);
    $ret (a * x) + y;
}
```

Divergence model: an `$if` on a lane-vector predicate inside a `$pico_routine` is compiled to *both-sides-executed with masks* (the active mask narrows on each side, a side with an all-false mask is skipped via `kortest` branch), exactly the SIMT-on-SIMD (ISPC / `if` predication) technique; loops continue until the active mask is empty. `@lane_predicated(mask)` is the existing translational-engine directive (see [`translational-engine.md`](../../engines/translational-engine.md)); there is no divergence stack because scalar control flow only changes at mask-empty points.

## 11.3 Multi-core driver (ASYNC)

```vetra
$class: "SimdPar" {
    $fn:"par_for_each"[V, T](&mut [T] data, $fn(V) -> V f, ParOptions opts) -> $handle[Result[$void, SimdError]];       # ASYNC: splits into cache-aware chunks over the `$tc` worker pool, each chunk runs `SimdChunks::map`
    $fn:"par_reduce"[V, T, A](&[T] data, A init, $fn(A, V) -> A f, $fn(A, A) -> A combine, ParOptions opts) -> $handle[A];   # ASYNC: per-worker accumulators combined in a fixed (deterministic) tree order
}

$struct: ParOptions { u64 min_chunk_elems <- 16384; Option[u32] max_workers; bool deterministic_reduce <- true; TailMode tail <- TailMode::Masked; }
$enum:   TailMode { Masked, Overlap, Scalar, Pad }
```

`min_chunk_elems` keeps parallel chunks >= 64 KiB (several L1 misses amortised, false sharing avoided: chunk boundaries are rounded to 64-byte lines); with `deterministic_reduce` the number of partial accumulators equals the number of chunks (not the number of workers), so results are bit-identical regardless of core count.

- **Measured limits of the default** (Intel Xeon Gold 6230R VM, 6 vCPUs, AVX2): a one-FMA-plus-ReLU `f32` kernel costs `~0.25 ns` per element in L1, so `16384` elements are `~4 us`, below the `~26-30 us` fork-join cost of a parallel region: the real break-even is `32,768-65,536` elements and the gain is `3.5-5.7x` at `131,072-262,144`; above `~1 M` elements (outside L2) the same kernel is memory-bound and 6 threads give only `1.0-1.7x`. `min_chunk_elems` is therefore a floor, and the scheduler takes `max(min_chunk_elems, calibrated min grain)` (`std-concurrency-library.md` 6.1, `PENDING CONVENTION R5-MEM-05`). Single-thread numbers for the same loop: scalar `~0.88 ns/element` and AVX2 `~0.24 ns/element` in L1 (`3.6x`), but `1.47` versus `1.21 ns/element` at 10 M elements (`1.2x`, DRAM-bound at about `13 GB/s` of traffic): the informal claim that a naive C loop is "50x slower" than a vectorised, threaded kernel does not hold for an optimising compiler (`-O3` auto-vectorises the naive loop), and a vector instruction is not "one clock" (an AVX2 FMA has 4-cycle latency and a throughput of one or two per cycle).

---

# 12. STATE MACHINE LIFECYCLE MODEL ($stmac)

The execution stages of a pipelined SIMD tensor processing kernel are governed by `simd_vector_pipeline_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_simd_unaligned {
    $id: 0;
    $name: "SIMD_UNALIGNED_BUFFER";
}

$struct: $state_simd_aligned_load {
    $id: 1;
    $name: "SIMD_ALIGNED_LOAD";
}

$struct: $state_simd_fma_exec {
    $id: 2;
    $name: "SIMD_FMA_EXECUTING";
}

$struct: $state_simd_masked_store {
    $id: 3;
    $name: "SIMD_MASKED_STORE";
}

$struct: $state_simd_drained {
    $id: 4;
    $name: "SIMD_PIPELINE_DRAINED";
}

$struct: $state_simd_vzeroupper {
    $id: 5;
    $name: "SIMD_AVX_VZEROUPPER_CLEAN";
}

$struct: $state_simd_peeling {
    $id: 6;
    $name: "SIMD_ALIGNMENT_PEEL";
}

$struct: $state_simd_tail_masked {
    $id: 7;
    $name: "SIMD_TAIL_MASKED";
}

# State machine declaration
$stmac: ($name <- "simd_vector_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_simd_unaligned;

    $transition: ($from <- &$state_simd_unaligned, $to <- &$state_simd_peeling, $guard <- (misaligned_prefix_bytes > 0)) {
        $current_state <- &$state_simd_peeling;
    }

    $transition: ($from <- &$state_simd_peeling, $to <- &$state_simd_aligned_load, $guard <- (buffer_aligned_64b == true)) {
        $current_state <- &$state_simd_aligned_load;
    }

    $transition: ($from <- &$state_simd_unaligned, $to <- &$state_simd_aligned_load, $guard <- (buffer_aligned_64b == true)) {
        $current_state <- &$state_simd_aligned_load;
    }

    $transition: ($from <- &$state_simd_aligned_load, $to <- &$state_simd_fma_exec, $guard <- (vector_registers_loaded == true)) {
        $current_state <- &$state_simd_fma_exec;
    }

    $transition: ($from <- &$state_simd_fma_exec, $to <- &$state_simd_aligned_load, $guard <- (full_vectors_remaining == true)) {
        $current_state <- &$state_simd_aligned_load;
    }

    $transition: ($from <- &$state_simd_fma_exec, $to <- &$state_simd_tail_masked, $guard <- (remainder_lanes > 0)) {
        $current_state <- &$state_simd_tail_masked;
    }

    $transition: ($from <- &$state_simd_tail_masked, $to <- &$state_simd_masked_store, $guard <- (tail_computed == true)) {
        $current_state <- &$state_simd_masked_store;
    }

    $transition: ($from <- &$state_simd_fma_exec, $to <- &$state_simd_masked_store, $guard <- (fma_complete == true)) {
        $current_state <- &$state_simd_masked_store;
    }

    $transition: ($from <- &$state_simd_masked_store, $to <- &$state_simd_drained, $guard <- (cache_lines_flushed == true)) {
        $current_state <- &$state_simd_drained;
    }

    $transition: ($from <- &$state_simd_drained, $to <- &$state_simd_vzeroupper, $guard <- (upper_lanes_zeroed == true)) {
        $current_state <- &$state_simd_vzeroupper;
    }
}
```

---

# 13. REFERENCE KERNELS (WORKED EXAMPLES)

All kernels have a scalar reference, an ISA-dispatched fast path and are required to produce **identical** results (property-tested against the scalar version).

## 13.1 SAXPY with masked tail (original example)

```vetra
at $env:$path::$default <- "std.simd" get {
    "f32x16", "m32x16", "cpu_has_simd_feature", "SimdIsaFeature",
    "masked_load_f32x16", "masked_store_f32x16"
}

$fn:"saxpy_512"(f32 a, *const f32 x, *mut f32 y, u64 len) -> $void {
    $var: f32x16 va <- f32x16::splat(a);
    $var: u64 i <- 0;
    while (i + 16 <= len) {
        $var: f32x16 vx <- f32x16::load_aligned(x, i);
        $var: f32x16 vy <- f32x16::load_aligned(y, i);
        $var: f32x16 res <- va.fma(vx, vy);
        res.store_aligned(y, i);
        i <- i + 16;
    }
    $if (i < len) {
        $var: u16 rem_mask <- ((1u32 << (len - i)) - 1u32) as u16;
        $var: m32x16 tail <- m32x16(bitmask: rem_mask);
        $var: f32x16 vx <- masked_load_f32x16(x + i, tail, f32x16::splat(0.0));
        $var: f32x16 vy <- masked_load_f32x16(y + i, tail, f32x16::splat(0.0));
        masked_store_f32x16(y + i, tail, va.fma(vx, vy));
    }
}
```

## 13.2 `memchr` / byte search (SSE2/AVX2/AVX-512/NEON/SVE)

```vetra
$fn:"memchr_u8x32"(&[u8] hay, u8 needle) -> Option[u64] {
    $var: u8x32 pat <- u8x32::splat(needle);
    $var: u64 i <- 0u;
    while (i + 32u <= hay.len()) {
        $var: u8x32 chunk <- SimdMem::load_unaligned[u8x32, u8](hay.as_ptr() + i);
        $var: u64 bits <- SimdCmp::eq(&chunk, &pat).to_bitmask();      # pmovmskb
        $if (bits != 0u) { $ret Some(i + (bits.trailing_zeros() as u64)); }
        i <- i + 32u;
    }
    # tail: masked load never reads past the slice
    $var: u8x32 chunk <- SimdMem::load_slice_or[u8x32, u8](hay[i..], 0u8);
    $var: u64 bits <- SimdCmp::eq(&chunk, &pat).to_bitmask() & ((1u64 << (hay.len() - i)) - 1u64);
    $ret $if (bits != 0u) { Some(i + (bits.trailing_zeros() as u64)) } $else { None };
}
```

## 13.3 UTF-8 validation (Keiser-Lemire range algorithm)

Per 64-byte block: classify high nibbles with three `lookup16` tables (`byte_1_high`, `byte_1_low`, `byte_2_high`), AND them to obtain error bits, check continuation counts with `concat_shift` (previous-block carry), and OR into a running error vector; ASCII-only blocks (`movemask == 0`) take a fast path that only checks the carry. Result `Ok(())` or `Err(first_invalid_byte_offset)` (offset recovered by re-scan of the failing block with the scalar validator). Reference throughput target: >= 10 GB/s/core on AVX2, >= 20 GB/s/core on AVX-512 VBMI. Used by [`std-strings-and-format-library.md`](../core/std-strings-and-format-library.md) `str::from_utf8`.

## 13.4 Base64 encode/decode

Encode: `load` 48 bytes -> `permute` (VBMI `vpermb` or `pshufb`) into 4-byte groups -> `mul_high`/shift trick (`pmulhuw`, `pmullw`) to extract four 6-bit fields -> `lookup` translate (range-offset `pshufb` table: 0-25 `A-Z`, 26-51 `a-z`, 52-61 `0-9`, `+`, `/` via `sub_sat` + `compare` selector) -> store 64 chars. Decode: classify chars via `lookup16` on hi/lo nibbles (error if invalid), translate with `madd` (`pmaddubsw` + `pmaddwd`) to pack four 6-bit values into 3 bytes, `permute` to compact, store 48 bytes. Whitespace skipping and URL-safe alphabets are table swaps. Costs: ~0.2 cycles/byte AVX2.

## 13.5 Dot product and GEMM micro-kernel

```vetra
$fn:"dot_f32"(&[f32] a, &[f32] b) -> f32 {
    $var: f32x16 acc0 <- f32x16::splat(0.0);  $var: f32x16 acc1 <- f32x16::splat(0.0);
    $var: f32x16 acc2 <- f32x16::splat(0.0);  $var: f32x16 acc3 <- f32x16::splat(0.0);      # 4 independent accumulators hide the 4-cycle FMA latency
    $var: u64 i <- 0u;
    while (i + 64u <= a.len()) {
        acc0 <- SimdMem::load_unaligned[f32x16, f32](a.as_ptr() + i).fma(SimdMem::load_unaligned[f32x16, f32](b.as_ptr() + i), acc0);
        acc1 <- SimdMem::load_unaligned[f32x16, f32](a.as_ptr() + i + 16u).fma(SimdMem::load_unaligned[f32x16, f32](b.as_ptr() + i + 16u), acc1);
        acc2 <- SimdMem::load_unaligned[f32x16, f32](a.as_ptr() + i + 32u).fma(SimdMem::load_unaligned[f32x16, f32](b.as_ptr() + i + 32u), acc2);
        acc3 <- SimdMem::load_unaligned[f32x16, f32](a.as_ptr() + i + 48u).fma(SimdMem::load_unaligned[f32x16, f32](b.as_ptr() + i + 48u), acc3);
        i <- i + 64u;
    }
    $var: f32 total <- acc0.add(&acc1).add(&acc2.add(&acc3)).reduce_sum();
    while (i < a.len()) { total <- total + a[i] * b[i]; i <- i + 1u; }          # scalar tail (reduction order documented: not bit-identical to a scalar loop)
    $ret total;
}
```

GEMM micro-kernel (`MR x NR` register tile, BLIS/GotoBLAS structure): on AVX-512 the f32 kernel is `6 x 32` (12 accumulators of `f32x16` -> 24 of the 32 `zmm`), on AVX2 `6 x 16` (12 of 16 `ymm`), on NEON `8 x 12`, on SVE `VL`-dependent `4 x (3*VL)`; per k-step: broadcast `A[i,k]` (`load_dup_lane`), load `B[k, j..j+VL]`, `fma` into `C[i][j]` -- `MR*NR/VL` FMAs per `MR + NR/VL` loads. Panels are packed to contiguous MR/NR strips (cache blocking `MC x KC x NC` from L2/L3 sizes). Full tensor-level GEMM is in the tensor engine; this is the CPU kernel it calls. Executed reference kernels (not a normative alternative to the table above): an AVX-512F `8 x 32` and an AVX2+FMA `6 x 16` micro-kernel with the accumulation contract "`fma` in ascending `k` from `+0.0`, then one add into `C`" are bit-exact against an `fmaf`-ordered scalar reference at 9 shapes and independent of the thread count ([`../../vetra/x86_64/5-std-math-mldl-advmath.md`](../../vetra/x86_64/5-std-math-mldl-advmath.md) Section 5.12); blocking, grain-size and false-sharing rules are in [`../../engines/tensor-engine.md`](../../engines/tensor-engine.md) Section 9.2.

## 13.6 Prefix sum (scan)

`prefix_sum_inclusive` in-register: `v += shift_lanes_left(v, 1); v += shift_lanes_left(v, 2); v += shift_lanes_left(v, 4); v += shift_lanes_left(v, 8)` (4 steps for 16 lanes) then add the running carry `broadcast_lane(last)` between vectors: 4 shift+add steps per 16 elements.

## 13.7 Histogram (u8, 256 bins)

Privatised counters: 4 independent `[u32; 256]` tables (avoid store-to-load forwarding stalls from repeated bytes), byte loop unrolled by 4, tables summed with `f32x16`/`i32x16` adds at the end. With AVX-512CD `conflict_mask` a gather-add-scatter variant processes 16 bytes at once; falls back to the privatised scalar-increment kernel when conflicts are dense. Reference: ~1.2 cycles/byte.

## 13.8 Sorting network

Bitonic sort of 16 `i32` in one `i32x16` register: 10 compare-exchange stages, each `min`/`max` + `permute`/`shuffle2` (fixed patterns), then merge steps for larger runs; used as the base case of the vectorised quicksort/merge sort of `$std::algo` (`sort_unstable`).

---

# 14. TYPED ERROR MODEL & EXTENDED SIMD OPERATIONS

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SimdError` -> `@error_band("E10980..E10999")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 14.1 `SimdError`

```vetra
$struct: LengthPair { u64 a; u64 b; }

@error_band("E10980..E10999")
$enum: SimdError {
    ErrFeatureUnsupported(SimdIsaFeature) <- 10980, # required ISA extension absent or not OS-enabled
    ErrMisaligned(u64)                    <- 10981, # aligned access at an address not multiple of the vector alignment
    ErrLaneIndexOutOfRange(u32)           <- 10982,
    ErrLengthMismatch(LengthPair)         <- 10983, # payload struct: (src_len, dst_len)
    ErrGatherIndexOutOfBounds(u64)        <- 10984,
    ErrShuffleIndexInvalid(u32)           <- 10985, # constant pattern index >= 2*N
    ErrScalableVlUnsupported(u32)         <- 10986, # requested vector length not supported by the hardware
    ErrDispatchEmpty                      <- 10987, # Dispatcher without fallback
    ErrUnsupportedLaneType(str)           <- 10988,
    ErrNotPowerOfTwo(u64)                 <- 10989, # lane count / table size requirement
    ErrOverlap                            <- 10990, # src and dst ranges alias in a non-in-place API
    ErrTileConfigInvalid(str)             <- 10991, # AMX palette / SME ZA configuration rejected
    ErrTilePermissionDenied               <- 10992, # OS refused XTILEDATA permission
    ErrFpEnvUnavailable                   <- 10993,
    ErrMaskWidthMismatch(LengthPair)      <- 10994, # payload struct: (expected lanes, actual lanes)
    ErrUnsortedInput                      <- 10995  # sorting-network precondition
}
# 10996..10999: reserved for the library
```

## 14.2 Extended SIMD operations & edge cases

```vetra
$struct: i32x16 {
    $arr[i32, 16] lanes;
    $fn:"splat"(i32 val) -> i32x16;
    $fn:"add"(i32x16 other) -> i32x16;
    $fn:"cmp_gt"(i32x16 other) -> m32x16;
}

$struct: f64x8 {
    $arr[f64, 8] lanes;
    $fn:"splat"(f64 val) -> f64x8;
    $fn:"fma"(f64x8 mult, f64x8 acc) -> f64x8;
    $fn:"reduce_sum"() -> f64;
}

$struct: m64x8 {
    u8 bitmask;
    $fn:"select"(f64x8 if_true, f64x8 if_false) -> f64x8;
    $fn:"any"() -> bool;
    $fn:"all"() -> bool;
}

$fn:"load_unaligned_f32x16"(*const f32 ptr) -> f32x16;
$fn:"store_unaligned_f32x16"(*mut f32 ptr, f32x16 vec) -> $void;
$fn:"masked_load_f32x16"(*const f32 ptr, m32x16 mask, f32x16 fallback) -> f32x16;
$fn:"masked_store_f32x16"(*mut f32 ptr, m32x16 mask, f32x16 vec) -> $void;
$fn:"vzeroupper_if_needed"() -> $void;
$fn:"reduce_sum_ordered_f32x16"(f32x16 v) -> f32;
```

**Edge cases**:
- Calling `load_aligned` or `store_aligned` with a pointer not aligned to `16` bytes (`v128`), `32` bytes (`v256`), or `64` bytes (`v512`) triggers `#GP` on x86 SSE/AVX or alignment fault on strict ARM targets; use `load_unaligned_*` or `masked_load_*` for tail elements.
- `masked_load_f32x16` and `masked_store_f32x16` suppress page faults on masked-off (`0`) lanes (`VMOVUPS k1`), making tail-loop processing safe right up to page boundaries.
- Floating-point `reduce_sum()` performs tree-reduction (`log2(N)` steps), which is **not** bit-identical to left-to-right scalar summation due to IEEE-754 non-associativity; use `reduce_sum_ordered` (if strict reproducibility is required) at higher latency.
- Shifts by `>= element bits` with the variable forms return 0 (logical) or the sign fill (arithmetic) on **every** ISA (the library masks/blends where the hardware wraps the count, as NEON `ushl` with negative counts or x86 `psllw` with counts > 15 differ).
- Integer division by zero is not provided on vectors; `div_const(0)` is a compile-time error.
- Mixing legacy SSE and VEX/EVEX code without `vzeroupper` costs 70+ cycles on pre-Skylake and creates false dependencies on all cores; the compiler inserts `vzeroupper` at `$extern` boundaries and function exits that dirtied upper lanes (Section 17).
- On ARM64 big.LITTLE with asymmetric SVE (different VLs per core class) the vector length is read per-thread at routine start; migrating a routine between cores of different VL while it holds scalable registers is forbidden by the scheduler (affinity to the core class; `ErrScalableVlUnsupported` if a requested VL exceeds the core's).
- The result of `rcp_est`/`rsqrt_est` differs between Intel (14-bit `vrcp14ps` / 12-bit `rcpps`), AMD (differently-valued 12-bit tables) and ARM (8-bit `frecpe`): never rely on them for reproducible output; `*_refined` gives per-ISA stable full-precision results (<= 1 ULP) but not cross-ISA bit equality.
- `f16`/`bf16` conversions round-to-nearest-even and handle denormals/NaN/Inf per IEEE; the `bf16` truncating variant (`to_bf16_trunc`) is faster and used by quantisation kernels but biases results.

---

# 15. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `f32x4` / `i32x4` / `u8x16` | yes | yes | Plain value (16-byte register) | `O(1)` per vector op |
| `f32x8` / `f64x4` / `i64x4` | yes | yes | Plain value (32-byte register) | `O(1)` per vector op |
| `f32x16` / `i64x8` / `f64x8` / `i32x16` | yes | yes | Plain value (64-byte register) | `O(1)` op; `O(log L)` horizontal reduce (`L` lanes) |
| `m32x16` / `m64x8` | yes | yes | Plain value (opmask/predicate) | `O(1)` |
| scalable types (`SveF32`...) | **no** (sizeless; only register-passed) | -- | Register only | `O(1)` per op at the runtime VL |
| `MatrixTile` state | no | no | Pinned to the owning `$routine`/worker until `release` | `O(rows*cols*K/..)` per `mma` |
| `Dispatcher` / `SimdDispatch[F]` | yes | yes (idempotent publish) | Static function-pointer cell | `O(1)` after first resolve |
| `SimdPar` handles | yes | yes | Borrows the data slice until the handle completes | `O(n / W)` over `W` workers |

All fixed-size SIMD types are `Copy` value types with zero heap allocation and zero destructor overhead. Thread-safety of kernels: they hold no shared mutable state; the per-thread FP environment (`MXCSR`/`FPCR`, `FlushDenormalsGuard`) is thread-local and saved/restored across `$routine` migration by the scheduler.

---

# 16. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (Intrinsics) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Portable SIMD vectors | `<immintrin.h>` / `<arm_neon.h>` | `std::experimental::simd` (P0214) / `std::simd` (C++26) | `numpy` vectorized ops | `std::simd` (`portable_simd`) | `jdk.incubator.vector` | `f32x4`, `f32x8`, `f32x16`, `f64x8` |
| Predicated masks | `__mmask16` / `svbool_t` | `simd_mask[T]` | boolean ndarray mask | `Mask[T, N]` | `VectorMask[E]` | `m32x16`, `m64x8` |
| FMA | `_mm512_fmadd_ps` | `std::fma` | `numpy` ufunc | `SimdFloat::mul_add` | `FloatVector.fma` | `.fma(mult, acc)` |
| CPU feature dispatch | `__builtin_cpu_supports` | `<immintrin.h>` + cpuid | `cpuinfo` | `is_x86_feature_detected!` | `VectorSpecies.ofPreferred` | `cpu_has_simd_feature` |
| Gather/scatter | `_mm512_i32gather_ps` | `simd` `partial_load` | `numpy` fancy indexing | `Simd::gather_or` | `fromArray(.., indexMap)` | `SimdMem::gather` / `scatter` |
| Compress/expand | `_mm512_mask_compress_ps` | none | `numpy` boolean index | none (portable) | `compress`/`expand` | `compress`, `compress_store` |
| Shuffle/permute | `_mm256_permutevar8x32_ps` | `std::simd_shuffle` | `numpy.take` | `swizzle_dyn`, `simd_swizzle!` | `rearrange(VectorShuffle)` | `SimdShuffle::permute`, `swizzle` |
| Table lookup | `_mm_shuffle_epi8` | none | `numpy` LUT indexing | `swizzle_dyn` (u8) | `rearrange` | `SimdLookup::lookup16` |
| Scalable vectors | ACLE `sv*` | `<arm_sve.h>` | none | none (experimental) | `SPECIES_PREFERRED` | `Scalable`, `SveF32` |
| Matrix tiles | `_tile_dpbf16ps` | none | none | `core::arch` amx (unstable) | none | `MatrixTile` |
| Auto-dispatch/multiversion | `target_clones`, ifunc | `[[gnu::target_clones]]` | none | `multiversion` crate | JIT | `Dispatcher`, `@multiversion` (PENDING R2-A4-09) |
| Vector math (libm) | SVML / SLEEF | SVML via compiler | `numpy` (SVML) | `sleef` crate | `jdk.incubator.vector` lanewise math | `SimdMathPrecision` family |
| Not provided | x87 FPU stack, MMX (`__m64`), `_mm_empty` | `<xmmintrin.h>` legacy MMX types | -- | `Simd[T, N]` for arbitrary N (non power-of-two lane counts) | auto-vectorisation reports (`-XX:+PrintAssembly`) | lane counts that are not powers of two; MMX |

Migration notes: `_mm512_loadu_ps(p)` -> `load_unaligned_f32x16(p)`; `_mm512_fmadd_ps(a,b,c)` -> `a.fma(b, c)`; `_mm512_cmp_ps_mask(a,b,_CMP_LT_OQ)` -> `SimdCmp::lt(a, b)`; `_mm512_mask_blend_ps(k,a,b)` -> `m.select(b, a)`; `_mm256_movemask_epi8` -> `Mask::to_bitmask`; `_mm_shuffle_epi8` -> `lookup16`; Rust `Simd::<f32, 16>::from_slice` -> `load_slice_or`; Java `FloatVector.SPECIES_512` -> `f32x16`; `svwhilelt_b32(i, n)` -> `Scalable::while_lt(i, n)`; `__builtin_cpu_supports("avx2")` -> `cpu_has_simd_feature(SimdIsaFeature::Avx2)`.

---

# 17. PERFORMANCE & PLATFORM NOTES

- **AVX-512 Frequency & `vzeroupper`**: On older Intel cores, heavy 512-bit execution can down-clock turbo frequency; transitioning from AVX-256/512 back to legacy SSE requires `vzeroupper_if_needed()` (automatically inserted by `vetrac` at ABI boundaries, or explicitly via `$state_simd_vzeroupper`).
- **ARM SVE / SVE2**: When targeting scalable vectors (`ArmSve`), `f32x16` maps to `512-bit` SVE when `VL == 512`, or transparently unrolls across `4 x 128-bit` NEON/SVE-128 registers when `VL == 128` without changing source code.
- **Alignment**: Allocate buffers with 64-byte alignment (`$vmem` / `DmaAllocator`) to maximize L1D cache-line utilization and avoid split-line loads.
- **Preferred width**: `preferred_vector_width_bits()` returns 256 on Skylake-X/Cascade-Lake class parts where license-based frequency reduction makes 512-bit worthwhile only for FMA-bound kernels (not for memory-bound or mixed code), 512 on Zen 4/5 and Sapphire Rapids+ (no meaningful down-clock; Zen 4 executes 512-bit as double-pumped 256-bit), and the SVE VL on ARM. The dispatcher uses it for default choices; a kernel may override.
- **Latency/throughput** (reference, Golden Cove / Zen 4 class): FMA latency 4 cycles, throughput 2/cycle (2x512 or 3-4x256 depending on core); `vpermps` zmm 3 cycle latency; `vgatherdps` zmm ~20 cycles for 16 lanes (prefer contiguous loads + permute when the table fits in registers); `vpcompress` to memory is slow on Zen 4 (microcoded, ~100+ cycles) -- use register compress + store there (the dispatcher knows: `Dispatcher` has a per-microarchitecture quirk table).
- **Cache blocking**: loops streaming more than the LLC use non-temporal stores (`store_nontemporal`) with `stream_fence()` at the end; sizes below 1/2 of L2 keep temporal stores.
- **Memory bandwidth bound kernels** (saxpy, reductions on large arrays) saturate DRAM with 128-bit vectors on many cores; extra width does not help -- the benchmark guidance Section 18 separates compute-bound from bandwidth-bound.
- **Denormals**: FTZ/DAZ via `FlushDenormalsGuard` (Section 5.2); `MXCSR.DAZ` requires `MXCSR_MASK` support check (`fxsave` mask).
- **Auto-vectoriser interaction**: explicit SIMD code is never re-vectorised or reassociated by the optimiser (float reassociation only under `$fp_contract: fast`/`$vectorize` fast-math opt-in); scalar loops may be auto-vectorised under `$vectorize` (build profile) and are verified against the explicit kernels in tests.
- **Platform**: Windows (`vzeroupper` on `__vectorcall` boundaries; AVX-512 state save needs the OS XSAVE feature), macOS Apple Silicon (NEON only, SME on M4; no SVE), Linux (SVE VL set via `prctl(PR_SVE_SET_VL)`), WASM (128-bit fixed, relaxed-simd optional), RISC-V (VLEN discovered at runtime via `vlenb`).

---

# 18. TESTING & BENCHMARK GUIDANCE

- Test every SIMD kernel against a scalar reference implementation across lengths `0`, `1`, `15`, `16`, `17`, `63`, `64`, `65`, and non-aligned pointers (`+1` element offset) to catch tail-mask bugs.
- Use `cpu_has_simd_feature` runtime dispatch tests under QEMU (`-cpu max` vs. `-cpu IvyBridge` / `-cpu cortex-a53`) to verify fallback paths.
- Benchmark in GFLOP/s and memory bandwidth (GiB/s) using `$std::profiler` hardware PMC counters (vector FMA retired vs. cache misses).
- Cross-ISA conformance: run the full op suite with `Dispatcher::force(...)` set to each of {baseline, SSE4.2, AVX2, AVX-512, NEON, SVE-128, SVE-512, RVV-256} (under QEMU/native) and assert **identical outputs** for all non-estimate, non-NaN-payload operations; vector math functions at tier `Ulp1` are checked against a correctly-rounded reference (MPFR-class) with a maximum of 1 ULP on a dense random + edge-value grid.
- Property tests (shrinking): lane permutations round-trip (`permute` with the inverse permutation), `compress` then `expand` restores selected lanes, `narrow_sat(widen(x)) == x`, `prefix_sum` equals scalar scan, `reduce_*` equals tree-order scalar reference, masked ops never touch masked-off memory (guarded by `mprotect`'d guard pages).
- Fuzz the byte kernels (UTF-8, base64, memchr) with `libFuzzer`-class corpus mutation against the scalar reference.

```vetra
$test: "simd_masked_tail_does_not_fault_at_page_end" {
    $var: GuardedBuf buf <- GuardedBuf::with_trailing_guard_page(70u64);     # 70 f32 elements then PROT_NONE page
    $var: m32x16 tail <- m32x16::from_count(6u32);
    $var: f32x16 v <- masked_load_f32x16(buf.ptr_at(64u64), tail, f32x16::splat(0.0));   # reads 6 lanes, 10 masked lanes must not fault
    assert_eq(tail.count(), 6u32);
    masked_store_f32x16(buf.ptr_at(64u64), tail, v);
}

$test: "simd_reduce_sum_tree_order_is_isa_independent" {
    $var: f32x16 v <- f32x16::from_array(&generated_f32_with_cancellation());
    $var: f32 baseline <- v.reduce_sum();
    $for (isa in [SimdIsaFeature::Sse42, SimdIsaFeature::Avx2, SimdIsaFeature::Avx512F]) {
        Dispatcher::force(isa);
        assert_eq(v.reduce_sum().to_bits(), baseline.to_bits());
    }
}

$test: "simd_shift_count_ge_width_is_zero" {
    $var: u32x4 a <- u32x4::splat(0xFFFFFFFFu32);
    $var: u32x4 r <- a.shl_var(&u32x4::from_array(&[0u32, 31u32, 32u32, 200u32]));
    assert_eq(r.to_array(), [0xFFFFFFFFu32, 0x80000000u32, 0u32, 0u32]);
}

$bench: "simd_dot_f32_1m" {
    $var: $buf[f32] a <- random_f32(1048576u64);   $var: $buf[f32] b <- random_f32(1048576u64);
    bench_iter($lambda: dot_f32(a.as_slice(), b.as_slice()));         # compute-bound target on AVX-512: >= 80% of peak L2-resident FMA throughput
}

$bench: "simd_saxpy_256m_bandwidth" {
    $var: $buf[f32] x <- random_f32(268435456u64);   $var: $buf[f32] y <- random_f32(268435456u64);
    bench_iter($lambda: saxpy_512(2.0, x.as_ptr(), y.as_mut_ptr(), 268435456u64));   # bandwidth-bound: report GiB/s vs STREAM triad
}
```

---

# 19. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $fn: {vector_blend, vector_permute, sime_predicated_saxpy},
    $struct: {f32x4, i32x4, u8x16, f32x8, f64x4, i64x4, f32x16, i64x8, m32x16, $state_simd_unaligned, $state_simd_aligned_load, $state_simd_fma_exec, $state_simd_masked_store, $state_simd_drained, $state_simd_vzeroupper, SimdWarpRoutineBatch},
    $stmac: { simd_vector_pipeline_fsm }
}
```

## 19.1 Addendum export declarations ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $struct: { i32x16, f64x8, m64x8, LengthPair, ScalableConfig, TileConfig, ParOptions, SimdDispatch,
               $state_simd_peeling, $state_simd_tail_masked };
    $enum: { SimdIsaFeature, SimdError, SimdMathPrecision, RoundingMode, TailMode };
    $obj: { SimdMem, SimdCmp, SimdShuffle, SimdLookup, Scalable, MatrixTile, Dispatcher, SimdChunks, SimdPar };
    $fn: {
        cpu_has_simd_feature, active_vector_width_bits, preferred_vector_width_bits, detected_features, os_enabled,
        load_unaligned_f32x16, store_unaligned_f32x16,
        masked_load_f32x16, masked_store_f32x16, vzeroupper_if_needed, reduce_sum_ordered_f32x16,
        memchr_u8x32, dot_f32, vla_saxpy
    }
}
```

> **PENDING CONVENTION (R2-G1-10)**: generic `Simd[T, N]` / `Mask[T, N]` const-generic vector types; named aliases are normative until adopted (see Section 2.3). **PENDING CONVENTION (R2-A4-09)** (reused): `@target_feature` / `@multiversion` function ISA attributes. **PENDING CONVENTION (R2-G1-11)**: sizeless scalable vector types (`SveF32`, `PredF32`, ...) as a language-level "register-only" type class (cannot be stored in fields/arrays, no `sizeof`); C ACLE `svfloat32_t` (sizeless types), C++ same via ACLE, Rust `core::arch` scalable types unstable, Java `Vector<E>` with `SPECIES_PREFERRED` (heap objects, not sizeless). Proposed: `$sizeless` marker trait enforced by the compiler. The lint `W_SIMD_EMULATED_GATHER` is pending the engine lint registry (R2-B2-02).


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

SIMD paths are the CPU fallback for every accelerator kernel: vector widths and tile shapes per target in doc 30 Section 6 (AVX2/AVX-512/AMX, NEON/SVE/SME, Apple AMX).

Set: [`30`](../../platform/vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../../platform/vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../../platform/vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../../platform/vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../../platform/vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../../platform/vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
