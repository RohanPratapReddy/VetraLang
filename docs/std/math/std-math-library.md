# ADVANCED MATHEMATICS STANDARD LIBRARY SPECIFICATION ($std::math)

- **NOTE**: This specification defines the complete architecture, elementary mathematical routines, matrix linear algebra (BLAS Levels 1-3), Fast Fourier Transform (FFT), and hardware acceleration bindings for `$std::math` (serving as the mathematical foundation for [`$std::graphics`](../graphics-flow/std-graphics-library.md) vectors, quaternions, curves, ray tracing, and physics animations, and paired with the 7-file [`$std::advmath`](std-advanced-math-library.md) package for limits, Auto-Diff/integration, area/volume mensuration, scalar/vector fields, ODE/PDE/SDE solvers, root finding, optimization, Taylor/Maclaurin series & summations, combinatorics & probability, the 5-file [`$std::linalg`](std-matrix-tensor-library.md) package for vector/matrix/tensor operations, Gauss–Jordan, eigenvalues, SVD, Moore–Penrose pseudoinverse & polynomials, [`$std::transforms`](std-transforms-library.md) for spectral/integral transforms, and [`$std::signals`](std-signals-library.md) for filters, sampling, convolutions, state-space localization, ADCs/DACs, and spectral analyzers).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model)**: `$std::math` is pure computation. Free functions never block, never perform I/O and never take a lock, so they are classified **COMPUTE** (run to completion on the calling `$routine`, no `$handle`). The only operations that can run long enough to be worth offloading (`gemm`, `fft_1d`, `ifft_1d`, large `*_arr` kernels) additionally have `*_async` forms returning `$handle[Result[void, MathError]]`, completed through `$intr`/`$intr_cycle` after the `$worker_pool` lane finishes. Nothing in this document is a SYNC-GATE.

## Table of Contents

1. Architecture & Sub-Namespace Layout
2. Elementary Scalar Functions
3. Matrix Linear Algebra & BLAS Integration
4. Fast Fourier Transform (FFT) Engine
5. State Machine Lifecycle Model (`$stmac`)
6. 3D Geometry, Quaternions & Vector Projections
7. Export Declarations & Worked Example
8. Errors, Integer Math, Float Utilities & Cross-Language Parity (8.1 error model, 8.2 integer math, 8.3 float utilities, 8.4 accuracy contract, 8.5 worked example, 8.6 tests, 8.7 extended export)
9. Normative Semantics of Geometry, FFT & GEMM (9.1 conventions, 9.2 Mat4x4, 9.3 Quat4, 9.4 FFT, 9.5 windows, 9.6 GEMM, 9.7 execution classes, 9.8 worked examples, 9.9 tests & benches, 9.10 migration table, 9.11 not provided)
10. Vectorized Elementary-Function Kernels (10.1 scope and inventory, 10.2 accuracy contract, 10.3 special values, 10.4 argument reduction, 10.5 polynomial kernels and coefficient provenance, 10.6 exp/log range handling, 10.7 derived functions, 10.8 evaluation order and FMA profile, 10.9 lane-count independence, 10.10 per-architecture instruction mapping, 10.11 estimates and `rsqrt`, 10.12 test plan and measured results, 10.13 known-wrong forms, 10.14 API surface, exports and PENDING CONVENTIONs, 10.15 special functions, `<math.h>` parity and exact IEEE kernels)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::math` targets high-throughput mathematical computing bound directly to the CPU cache and vector register file.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::math::scalar`** | IEEE 754-2019 floating-point operations (`sin`, `cos`, `sqrt`, `pow`, `log`) | Registers & L1 Cache |
| **`$std::math::matrix`** | Matrix operations, GEMM, LU, QR, Cholesky, SVD, eigenvalues | `$vmem.$tier0_cache` |
| **`$std::math::fft`** | Fast Fourier Transform (1D, 2D), Radix-2/4 butterfly, spectral windows | `$vmem.$tier0_cache` |
| **`$std::math::geometry`** | 3D Transformations, Quaternions, Euler angles, vector projections | Registers / L1 Cache |
| **`$std::math::kernels`** | Vectorized elementary-function kernels (`exp`, `log`, `sin`, `cos`, `atan` and the functions derived from them), width-independent and bit-reproducible; specified in Section 10 | Registers & L1 Cache (coefficient tables in `.rodata`) |

---

# 2. ELEMENTARY SCALAR FUNCTIONS ($std::math::scalar)

Optimized transcendental and algebraic functions with hardware FMA acceleration:

```vetra
$const: f64 PI <- 3.14159265358979323846;
$const: f64 E  <- 2.71828182845904523536;

$fn:"sin"(f64 x) -> f64;
$fn:"cos"(f64 x) -> f64;
$fn:"tan"(f64 x) -> f64;
$fn:"sqrt"(f64 x) -> f64;
$fn:"rsqrt"(f64 x) -> f64;      # strict: 1.0 / sqrt(x), two correctly rounded operations (<= 1.5 ulp), bit-identical on every ISA; estimate + Newton forms are rsqrt_fast*, see 8.4 and 10.11
$fn:"exp"(f64 x) -> f64;
$fn:"log"(f64 x) -> f64;
$fn:"log2"(f64 x) -> f64;
$fn:"pow"(f64 base, f64 exp) -> f64;
$fn:"atan2"(f64 y, f64 x) -> f64;
```

---

# 3. MATRIX LINEAR ALGEBRA & BLAS INTEGRATION ($std::math::matrix)

Provides dense matrix representations with SIMD-aligned stride padding and hardware GEMM acceleration:

```vetra
$struct: Mat4x4 {
    $arr[f32, [4, 4]]: data;

    $fn:"identity"() -> Mat4x4 {
        $ret Mat4x4(data: [
            [1.0, 0.0, 0.0, 0.0],
            [0.0, 1.0, 0.0, 0.0],
            [0.0, 0.0, 1.0, 0.0],
            [0.0, 0.0, 0.0, 1.0]
        ]);
    }

    $fn:"multiply"(&Mat4x4 other) -> Mat4x4;
    $fn:"transpose"() -> Mat4x4;
    $fn:"inverse"() -> Result[Mat4x4, MathError];   # ERR_MATH_SINGULAR_MATRIX, see 9.2
    $fn:"determinant"() -> f32;
}

$fn:"gemm"(
    bool transA, bool transB,
    f64 alpha, &$arr[f64, [any, any]] A,
    &$arr[f64, [any, any]] B,
    f64 beta, &mut $arr[f64, [any, any]] C
) -> Result[void, MathError];   # ERR_MATH_SHAPE_MISMATCH / ERR_MATH_NON_FINITE_INPUT (strict mode), see 9.6
```

---

# 4. FAST FOURIER TRANSFORM (FFT) ENGINE ($std::math::fft)

High-performance spectral analysis routines operating in `$vmem.$tier0_cache`:

```vetra
$struct: Complex64 {
    f64 re;
    f64 im;
}

$enum: WindowFunction {
    Rectangular,
    Hann,
    Hamming,
    BlackmanHarris
}

$fn:"fft_1d"(&mut $arr[Complex64, [any]] signal, WindowFunction window) -> Result[void, MathError];    # forward, unnormalised, see 9.4
$fn:"ifft_1d"(&mut $arr[Complex64, [any]] spectrum) -> Result[void, MathError];                          # inverse, scaled by 1/N
```

---

# 5. STATE MACHINE LIFECYCLE MODEL ($stmac)

The multi-stage FFT computation pipeline is governed by `fft_pipeline_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_fft_configured {
    $id: 0;
    $name: "FFT_CONFIGURED";
}

$struct: $state_fft_windowed {
    $id: 1;
    $name: "FFT_WINDOW_APPLIED";
}

$struct: $state_fft_butterfly_exec {
    $id: 2;
    $name: "FFT_BUTTERFLY_EXECUTING";
}

$struct: $state_fft_normalized {
    $id: 3;
    $name: "FFT_NORMALIZED";
}

$struct: $state_fft_complete {
    $id: 4;
    $name: "FFT_CALCULATION_COMPLETE";
}

$struct: $state_fft_numerical_overflow {
    $id: 5;
    $name: "FFT_NUMERICAL_OVERFLOW_TRAP";
}

# State machine declaration
$stmac: ($name <- "fft_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fft_configured;

    $transition: ($from <- &$state_fft_configured, $to <- &$state_fft_windowed, $guard <- (window_applied == true)) {
        $current_state <- &$state_fft_windowed;
    }

    $transition: ($from <- &$state_fft_windowed, $to <- &$state_fft_butterfly_exec, $guard <- (butterfly_started == true)) {
        $current_state <- &$state_fft_butterfly_exec;
    }

    $transition: ($from <- &$state_fft_butterfly_exec, $to <- &$state_fft_normalized, $guard <- (radix_passes_done == true)) {
        $current_state <- &$state_fft_normalized;
    }

    $transition: ($from <- &$state_fft_normalized, $to <- &$state_fft_complete, $guard <- (output_verified == true)) {
        $current_state <- &$state_fft_complete;
    }

    $transition: ($from <- &$state_fft_butterfly_exec, $to <- &$state_fft_numerical_overflow, $guard <- (nan_or_inf_detected == true)) {
        $current_state <- &$state_fft_numerical_overflow;
    }
}
```

---

# 6. 3D GEOMETRY, QUATERNIONS & VECTOR PROJECTIONS (`$std::math::geometry`)

Implements the `$std::math::geometry` sub-namespace promised in Section 1 for unit Quaternions, Euler angles, 3D rays, bounding volumes, and spherical linear interpolation (`slerp`):

```vetra
$struct: Vec3f {
    $field: f32 x;
    $field: f32 y;
    $field: f32 z;

    $fn:"dot"(Vec3f other) -> f32;
    $fn:"cross"(Vec3f other) -> Vec3f;
    $fn:"normalize"() -> Vec3f;
    $fn:"project_onto"(Vec3f axis) -> Vec3f;
}

$struct: EulerAngles {
    $field: f32 roll_rad;
    $field: f32 pitch_rad;
    $field: f32 yaw_rad;
}

$struct: Quat4 {
    $field: f32 w;
    $field: f32 x;
    $field: f32 y;
    $field: f32 z;

    $fn:"identity"() -> Quat4;
    $fn:"from_axis_angle"(Vec3f axis, f32 angle_rad) -> Quat4;
    $fn:"from_euler"(EulerAngles euler) -> Quat4;
    $fn:"conjugate"() -> Quat4;
    $fn:"normalize"() -> Quat4;
    $fn:"rotate_vec3"(Vec3f v) -> Vec3f;
    $fn:"slerp"(Quat4 target, f32 t) -> Quat4;
    $fn:"to_mat4x4"() -> Mat4x4;
}
```

---

# 7. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

```vetra
$export: {
    $const: { PI, E },
    $enum: { WindowFunction },
    $fn: { sin, cos, tan, sqrt, rsqrt, exp, log, log2, pow, atan2, gemm, fft_1d, ifft_1d },
    $struct: { Mat4x4, Complex64, Vec3f, EulerAngles, Quat4, $state_fft_configured, $state_fft_windowed, $state_fft_butterfly_exec, $state_fft_normalized, $state_fft_complete, $state_fft_numerical_overflow },
    $stmac: { fft_pipeline_fsm }
}
```

```vetra
at $env:$path::$default <- "std.math" get { "Vec3f", "Quat4", "PI" }

$fn:"interpolate_camera_pose"(Quat4 q_start, Quat4 q_end, f32 alpha) -> Vec3f {
    $var: Quat4 q_mid <- q_start.slerp(q_end, alpha);
    $var: Vec3f forward <- Vec3f { x: 0.0, y: 0.0, z: -1.0 };
    $ret q_mid.rotate_vec3(forward);
}
```

---

# 8. ERRORS, INTEGER MATH, FLOAT UTILITIES & CROSS-LANGUAGE PARITY

This addendum completes the `$std::math` surface against C `<math.h>`/`<stdint.h>`, C++ `<cmath>`/`<numeric>`/`<bit>`, Python `math`, Rust `f64`/`i64` inherent methods and Java `java.lang.Math`/`StrictMath`. Transcendental extras (`asinh`, `erf`, `tgamma`, `hypot`, `fma`, `fpclassify`, …) live in [`$std::numerics::cmath`](std-numerics-library.md); everything below is the integer/utility layer that `$std::math` itself owns.

## 8.1 Error Model (`MathError`) & Domain Behaviour

Vetra never uses a global `errno`/`feclearexcept` side channel (C) or a thread-local `matherr` hook. Fallible operations return `Result[T, MathError]`; the infallible `f64` forms follow IEEE 754-2019 default exception handling (quiet NaN / ±Inf results, no trap). Exception *flags* are not observable from `$std::math` (no `fenv` state is read or written); code that needs them uses `$std::numerics::fenv` and the `$fenv` directive.

```vetra
@error_band("E12000..E12019")
$enum: MathError : uint16 {
    ERR_MATH_DOMAIN             = 12000,   # sqrt_checked(-1.0), log_checked(0.0 or negative), acos_checked(|x|>1), normalize of the zero vector (try_normalize)
    ERR_MATH_POLE               = 12001,   # tan_checked at odd multiples of PI/2 within 1 ulp, 1/0 style singularities
    ERR_MATH_RANGE_OVERFLOW     = 12002,   # result magnitude exceeds the target type (checked_* integer ops, exp_checked, factorial(35))
    ERR_MATH_RANGE_UNDERFLOW    = 12003,   # result flushes to zero/subnormal when the strict form is requested
    ERR_MATH_INVALID_ARGUMENT   = 12004,   # NaN input to a strict function, zero modulus, negative count, empty range, ilog2(0)
    ERR_MATH_SINGULAR_MATRIX    = 12005,   # Mat4x4::inverse with |det| <= tol * prod(row norms), see 9.2
    ERR_MATH_NON_FINITE_INPUT   = 12006,   # NaN/Inf fed to fft_1d, gemm or normalize in strict mode
    ERR_MATH_LENGTH_MISMATCH    = 12007,   # fft length not a power of two when FftAlgo::Radix2 is forced; dist() of unequal rank
    ERR_MATH_INEXACT_RESULT     = 12008,   # raised only by the *_exact family (e.g. isqrt_exact of a non-square)
    ERR_MATH_SHAPE_MISMATCH     = 12009,   # gemm: op(A) is m x k but op(B) is not k x n, or C is not m x n
    ERR_MATH_NOT_COPRIME        = 12010,   # mod_inverse(a, m) with gcd(a, m) != 1 (distinct from SINGULAR_MATRIX so callers can match it)
    ERR_MATH_PLAN_UNSUPPORTED   = 12011,   # FftPlan requested for a length/algorithm/ISA combination the engine does not implement
    ERR_MATH_ALIASING           = 12012,   # gemm with C overlapping A or B (only reachable through raw-pointer FFI entry points)
    ERR_MATH_CANCELLED          = 12013,   # *_async handle cancelled through its CancelToken before completion
    ERR_MATH_QUAT_ZERO_NORM     = 12014    # Quat4::try_normalize / slerp of a (near-)zero quaternion
}
```

Codes `12000..12008` are the pre-existing variants (names `DomainError`..`InexactResult` in earlier drafts; the mapping is 1-to-1 in declaration order and is the one fixed by `error-handling-and-diagnostics.md` §8.1). `12009..12014` are new in this revision; `12015..12019` are free headroom. Error mapping of every fallible entry point is tabulated in 9.7.

| Function Form | Domain Violation Result | Rationale / Parity |
| :--- | :--- | :--- |
| `sin`, `cos`, `tan`, `sqrt`, `log`, `pow`, `atan2` (plain) | quiet `NaN` or `±Inf` per IEEE 754 (`sqrt(-1.0) = NaN`, `log(0.0) = -Inf`, `pow(0.0, -1.0) = +Inf`) | C `<math.h>`, C++ `<cmath>`, Rust `f64`, Java `Math`, Python `math` (Python raises `ValueError`; Vetra gives it via `*_checked`) |
| `sqrt_checked`, `log_checked`, `acos_checked`, `pow_checked` | `Err(MathError::ERR_MATH_DOMAIN / ERR_MATH_POLE)` | Python `math.sqrt(-1)` → `ValueError`; Rust `checked_*` spirit |
| `checked_add/sub/mul/div/pow` (integers) | `Err(MathError::ERR_MATH_RANGE_OVERFLOW)` or `Err(MathError::ERR_MATH_INVALID_ARGUMENT)` on `/0` | Rust `checked_*`, Java `Math.addExact` (throws), C++ `__builtin_add_overflow` |
| `wrapping_*` / `saturating_*` | defined modular / clamped result, never an error | Rust `wrapping_*`/`saturating_*`, C unsigned wrap, Java `int` default wrap |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MathError` -> `@error_band("E12000..E12019")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 8.2 Integer Mathematics (`$std::math::int`)

```vetra
# Exact / checked / wrapping / saturating primitives (generic over every integer width i8..i128, u8..u128)
$fn:"checked_add"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_sub"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_mul"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_div"[I](I a, I b) -> Result[I, MathError];   # /0 and MIN / -1 -> Err(ERR_MATH_INVALID_ARGUMENT / ERR_MATH_RANGE_OVERFLOW)
$fn:"checked_pow"[I](I base, u32 exp) -> Result[I, MathError];
$fn:"wrapping_add"[I](I a, I b) -> I;
$fn:"wrapping_mul"[I](I a, I b) -> I;
$fn:"saturating_add"[I](I a, I b) -> I;
$fn:"saturating_sub"[I](I a, I b) -> I;
$fn:"saturating_mul"[I](I a, I b) -> I;
$fn:"overflowing_add"[I](I a, I b) -> (I, bool);
$fn:"overflowing_mul"[I](I a, I b) -> (I, bool);
$fn:"widening_mul"[I](I a, I b) -> (I, I);                 # (low, high) double-width product

# Euclidean / floored division (Python // and %, Java floorDiv/floorMod, Rust div_euclid/rem_euclid)
$fn:"div_floor"[I](I a, I b) -> Result[I, MathError];
$fn:"mod_floor"[I](I a, I b) -> Result[I, MathError];      # sign follows divisor
$fn:"div_euclid"[I](I a, I b) -> Result[I, MathError];
$fn:"rem_euclid"[I](I a, I b) -> Result[I, MathError];     # always >= 0
$fn:"div_ceil"[I](I a, I b) -> Result[I, MathError];

# Number theory (Python math.gcd/lcm/isqrt/comb/perm/factorial, C++ <numeric> gcd/lcm)
$fn:"gcd"[I](I a, I b) -> I;                               # gcd(0,0) = 0; binary (Stein) algorithm
$fn:"lcm"[I](I a, I b) -> Result[I, MathError];            # overflow -> ERR_MATH_RANGE_OVERFLOW
$fn:"extended_gcd"[I](I a, I b) -> (I g, I x, I y);        # Bezout: a*x + b*y = g
$fn:"mod_pow"[I](I base, I exp, I modulus) -> Result[I, MathError];   # square-and-multiply, 128-bit intermediates
$fn:"mod_inverse"[I](I a, I modulus) -> Result[I, MathError];         # Err(ERR_MATH_NOT_COPRIME) if gcd(a, m) != 1
$fn:"isqrt"[I](I n) -> I;                                  # floor(sqrt(n)), exact for all widths
$fn:"icbrt"[I](I n) -> I;
$fn:"ilog2"[I](I n) -> Result[u32, MathError];             # n == 0 -> ERR_MATH_INVALID_ARGUMENT
$fn:"ilog10"[I](I n) -> Result[u32, MathError];
$fn:"factorial"(u32 n) -> Result[u128, MathError];         # n <= 34 for u128 (34! = 2.95e38 < 2^128 = 3.40e38 < 35!); else ERR_MATH_RANGE_OVERFLOW
$fn:"comb"(u64 n, u64 k) -> Result[u128, MathError];       # binomial coefficient
$fn:"perm"(u64 n, u64 k) -> Result[u128, MathError];
$fn:"is_prime"(u64 n) -> bool;                             # deterministic Miller-Rabin, 7 witnesses
$fn:"next_power_of_two"[I](I n) -> Result[I, MathError];
$fn:"is_power_of_two"[I](I n) -> bool;

# Bit utilities (C++ <bit>, Rust count_ones/leading_zeros/rotate_left, Java Integer.bitCount)
$fn:"popcount"[I](I x) -> u32;
$fn:"leading_zeros"[I](I x) -> u32;
$fn:"trailing_zeros"[I](I x) -> u32;
$fn:"rotate_left"[I](I x, u32 n) -> I;
$fn:"rotate_right"[I](I x, u32 n) -> I;
$fn:"byte_swap"[I](I x) -> I;
$fn:"bit_reverse"[I](I x) -> I;
```

| Function | Complexity | Notes |
| :--- | :-: | :--- |
| `gcd` / `extended_gcd` | `O(log min(a,b))` | Stein binary gcd uses `trailing_zeros` (single `TZCNT`/`CTZ` instruction) |
| `mod_pow` | `O(log exp)` multiplications | Not constant-time. Use [`$std::crypto`](../crypto/std-crypto-primitives-library.md) `CtBigUint` for secrets |
| `isqrt` | `O(1)` for `<= 64` bit (hardware `sqrtsd` seed, then one integer correction step), `O(log n)` Newton for `128` bit | The `f64` value is only a seed (relative error `<= 2^-53`, so absolute error `< 1` for `n < 2^64`); the final answer is fixed up and verified in integer arithmetic (`r*r <= n < (r+1)*(r+1)`), so there is no rounding error above `2^53` |
| `comb` / `perm` | `O(min(k, n-k))` | Multiplicative formula with interleaved division, intermediate stays exact |
| `is_prime` | `O(log^3 n)` | Deterministic for all `u64` |

**Division-family semantics** (all four agree when both operands are non-negative; `a = q*b + r` always holds):

| `(a, b)` | truncating `div_trunc`, `rem_trunc` (C, Rust `/` `%`; **not** Vetra `/`, which is true division, nor Vetra `//`/`%`, which are floored: operations.md) | `div_floor`, `mod_floor` (Python, Java `floorDiv`) | `div_euclid`, `rem_euclid` (Rust) | `div_ceil` |
| :--- | :-: | :-: | :-: | :-: |
| `( 7,  2)` | `3, 1` | `3, 1` | `3, 1` | `4` |
| `(-7,  2)` | `-3, -1` | `-4, 1` | `-4, 1` | `-3` |
| `( 7, -2)` | `-3, 1` | `-4, -1` | `-3, 1` | `-3` |
| `(-7, -2)` | `3, -1` | `3, -1` | `4, 1` | `4` |
| `(MIN, -1)` | overflow | `Err(ERR_MATH_RANGE_OVERFLOW)` | `Err(ERR_MATH_RANGE_OVERFLOW)` | `Err(ERR_MATH_RANGE_OVERFLOW)` |
| `(x, 0)` | trap in C (UB) | `Err(ERR_MATH_INVALID_ARGUMENT)` | `Err(ERR_MATH_INVALID_ARGUMENT)` | `Err(ERR_MATH_INVALID_ARGUMENT)` |

**Reference values** (also used by the 8.6 property tests): `extended_gcd(240, 46) = (2, -9, 47)` since `240*(-9) + 46*47 = 2`; `mod_inverse(3, 11) = 4`; `mod_pow(4, 13, 497) = 445`; `lcm(4, 6) = 12`; `isqrt(10^18) = 10^9`; `icbrt(26) = 2`, `icbrt(27) = 3`; `ilog2(1) = 0`, `ilog10(u64::MAX) = 19`; `next_power_of_two(0) = 1`, `next_power_of_two(u64::MAX)` is `Err(ERR_MATH_RANGE_OVERFLOW)`; `widening_mul(u64::MAX, u64::MAX) = (1, 0xFFFF_FFFF_FFFF_FFFE)` (low, high); `comb(52, 5) = 2_598_960`; `perm(52, 5) = 311_875_200`; `is_prime(2^61 - 1) = true` (Mersenne prime), `is_prime(3_215_031_751) = false` (the strong pseudoprime to bases 2, 3, 5, 7); `popcount(0xFF00u16) = 8`; `byte_swap(0x1234u16) = 0x3412`; `rotate_left(0x80u8, 1) = 0x01`; `bit_reverse(0x01u8) = 0x80`.

**Algorithms and constant-time status.** `gcd` is Stein's binary algorithm (shift by `trailing_zeros`, subtract, no division); `mod_pow` is left-to-right square-and-multiply with a `u128` (or `u256` for 128-bit moduli, Montgomery form) intermediate; `mod_inverse` uses `extended_gcd`; `is_prime` is deterministic Miller–Rabin with the 7-base set `{2, 325, 9375, 28178, 450775, 9780504, 1795265022}` (correct for all `n < 2^64`) after trial division by the primes below 64. None of these is constant-time; they must not touch secrets (use `$std::crypto` `CtBigUint`). Execution class of the whole of 8.2: COMPUTE, allocation-free, no locks.

## 8.3 Floating-Point Utilities (`$std::math::scalar` extensions)

```vetra
$const: f64 TAU          <- 6.28318530717958647692;
$const: f64 PI_2         <- 1.57079632679489661923;
$const: f64 PI_4         <- 0.78539816339744830962;
$const: f64 SQRT_2       <- 1.41421356237309504880;
$const: f64 LN_2         <- 0.69314718055994530942;
$const: f64 LN_10        <- 2.30258509299404568402;
$const: f64 EPSILON      <- 2.2204460492503131e-16;   # machine epsilon, == C DBL_EPSILON, Rust f64::EPSILON, Java Math.ulp(1.0)
$const: f64 MIN_POSITIVE <- 2.2250738585072014e-308;
$const: f64 MAX          <- 1.7976931348623157e308;
$const: f32 EPSILON_F32  <- 1.1920929e-7;

$fn:"abs"(f64 x) -> f64;
$fn:"signum"(f64 x) -> f64;                                  # +1.0 / -1.0 (NaN -> NaN); sign of zero is honoured
$fn:"clamp"(f64 x, f64 lo, f64 hi) -> Result[f64, MathError];# lo > hi or NaN bound -> ERR_MATH_INVALID_ARGUMENT
$fn:"min"(f64 a, f64 b) -> f64;                              # NaN-ignoring (IEEE minNum): min(NaN, 1.0) = 1.0
$fn:"max"(f64 a, f64 b) -> f64;
$fn:"minimum"(f64 a, f64 b) -> f64;                          # NaN-propagating (IEEE 754-2019 minimum)
$fn:"maximum"(f64 a, f64 b) -> f64;
$fn:"lerp"(f64 a, f64 b, f64 t) -> f64;                      # exact at t=0 and t=1, monotonic, C++20 std::lerp semantics
$fn:"midpoint"(f64 a, f64 b) -> f64;                         # overflow-free, C++20 std::midpoint
$fn:"mul_add"(f64 x, f64 y, f64 z) -> f64;                   # fused x*y+z with a single rounding (Rust mul_add, C fma)
$fn:"sincos"(f64 x) -> (f64 sin, f64 cos);                   # one range reduction for both
$fn:"to_radians"(f64 deg) -> f64;                            # Python math.radians
$fn:"to_degrees"(f64 rad) -> f64;                            # Python math.degrees
$fn:"powi"(f64 base, i32 exp) -> f64;                        # repeated squaring, Rust powi
$fn:"frexp"(f64 x) -> (f64 mantissa, i32 exponent);          # x = m * 2^e, 0.5 <= |m| < 1
$fn:"ldexp"(f64 m, i32 e) -> f64;                            # Java Math.scalb
$fn:"modf"(f64 x) -> (f64 frac, f64 whole);
$fn:"ulp"(f64 x) -> f64;                                     # Java Math.ulp
$fn:"next_up"(f64 x) -> f64;                                 # Java Math.nextUp, Rust next_up
$fn:"next_down"(f64 x) -> f64;
$fn:"is_close"(f64 a, f64 b, f64 rel_tol <- 1e-9, f64 abs_tol <- 0.0) -> bool;  # Python math.isclose
$fn:"ulps_between"(f64 a, f64 b) -> u64;                     # distance in representable doubles
$fn:"fsum"(&$arr[f64, [any]] values) -> f64;                 # Shewchuk exact partial sums (Python math.fsum)
$fn:"kahan_sum"(&$arr[f64, [any]] values) -> f64;
$fn:"prod"(&$arr[f64, [any]] values) -> f64;
$fn:"dist"(&$arr[f64, [any]] p, &$arr[f64, [any]] q) -> Result[f64, MathError];  # Python math.dist, ERR_MATH_LENGTH_MISMATCH on unequal rank
$fn:"hypot_n"(&$arr[f64, [any]] coords) -> f64;              # Python math.hypot(*coords), scaled to avoid overflow

# Checked and fast variants referenced by 8.1 / 8.4
$fn:"sqrt_checked"(f64 x) -> Result[f64, MathError];         # x < 0 or NaN -> ERR_MATH_DOMAIN
$fn:"log_checked"(f64 x) -> Result[f64, MathError];          # x <= 0 -> ERR_MATH_DOMAIN (x == 0 -> ERR_MATH_POLE), NaN -> ERR_MATH_INVALID_ARGUMENT
$fn:"acos_checked"(f64 x) -> Result[f64, MathError];         # |x| > 1 -> ERR_MATH_DOMAIN
$fn:"pow_checked"(f64 base, f64 exp) -> Result[f64, MathError]; # 0^negative -> ERR_MATH_POLE, negative^non-integer -> ERR_MATH_DOMAIN, overflow -> ERR_MATH_RANGE_OVERFLOW
$fn:"exp_checked"(f64 x) -> Result[f64, MathError];          # x > 709.782712893384 -> ERR_MATH_RANGE_OVERFLOW
$fn:"rsqrt_fast"(f64 x) -> f64;                              # hardware estimate + 1 Newton step, <= 2^-22 relative; result bits are ISA/vendor dependent (10.11)
$fn:"rsqrt_fast2"(f64 x) -> f64;                             # hardware estimate + 2 Newton steps, <= 2^-44 relative; result bits are ISA/vendor dependent (10.11)
$fn:"isqrt_exact"[I](I n) -> Result[I, MathError];           # Err(ERR_MATH_INEXACT_RESULT) when n is not a perfect square
```

**Edge-case table**

| Call | Result | Note |
| :--- | :--- | :--- |
| `signum(-0.0)` | `-1.0` | sign bit honoured (Rust), unlike Java `Math.signum` which returns `-0.0` |
| `clamp(NaN, 0.0, 1.0)` | `NaN` | NaN input is propagated; NaN bounds are rejected |
| `min(NaN, 2.0)` / `minimum(NaN, 2.0)` | `2.0` / `NaN` | choose by NaN policy; both are short fixed branch-free sequences (`vminsd` plus a NaN fix-up mask) |
| `lerp(a, b, 1.0)` | `b` exactly | the naive `a + t*(b-a)` is not exact; Vetra uses the `fma`-compensated form |
| `is_close(0.0, 1e-12)` | `false` | default `abs_tol = 0.0` as in Python; pass `abs_tol` when comparing against zero |
| `powi(0.0, 0)` | `1.0` | consistent with `pow` and C99 Annex F |
| `ldexp(1.0, 2000)` | `+Inf` | no trap; overflow flag is *not* observable (no `fenv`) |

> **Convention (`MATH-GAP-2`)**: Scope-local IEEE 754 rounding control uses `$fenv: ($round <- ...)` and `$std::numerics::fenv::RoundingGuard` as defined in [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md).

## 8.4 Numerical-Accuracy Contract & Platform Notes

| Function Class | Guaranteed Error | Notes |
| :--- | :-: | :--- |
| `sqrt`, `fma`, `mul_add`, `abs`, `copysign` | `0 ulp` (correctly rounded) | IEEE 754 requirement |
| `exp`, `log`, `sin`, `cos` (f64 and f32) | `<= 1 ulp` over the full domain (measured maximum `0.88` ulp f64, `0.96` ulp f32, Section 10.12) | Cody–Waite reduction and the verified kernels of Section 10; the f64 `sin`/`cos` fast range is `abs(x) < 2^19`, Payne–Hanek (10.4.4) above it, so huge arguments are still accurate. The earlier threshold `2^20 * PI` is superseded by 10.4 |
| `expm1`, `log1p`, `sinh`, `cosh`, `asinh`, `atanh` | `<= 2 ulp` (measured `<= 1.78`, Section 10.7) | derived from the primitives with cancellation-safe formulas |
| `tan`, `tanh`, `acosh`, `atan`, `acos` | `<= 3 ulp` (measured `<= 2.62`, Section 10.7) | derived tier |
| `asin` | `<= 4 ulp` (measured `2.98`, Section 10.7) | `atan`-based form |
| `log2`, `atan2`, `pow` | design target `<= 1 ulp`, **not verified by Section 10** | use the `exp`/`log` kernels; no verified bound is claimed until a verified kernel is registered (PENDING CONVENTION MATH-VK-6) |
| `rsqrt` (strict, default) | `<= 1.5` ulp, bit-identical on every ISA | `1.0 / sqrt(x)`: two IEEE-754 correctly rounded operations (`sqrtsd` + `divsd`, `fsqrt` + `fdiv`) |
| `rsqrt_fast`, `rsqrt_fast2` (opt-in) | `<= 2^-22` / `<= 2^-44` relative (3 Newton steps give `<= 2` ulp for f64) | start from the hardware estimate (`RSQRTPS` 12-bit, `VRSQRT14PS` 14-bit, `FRSQRTE` 8-bit) and apply `e -> 1.5 e^2` steps (`1.5*2^-12 -> 2^-22 -> 2^-44 -> 2^-87`). The **error bound is architectural but the result bits are not**: measured on this host `RSQRTPS` and `VRSQRT14PS` differ in 96.55 % of the inputs of `[1, 4)`, and after one Newton step still in 42.08 % (Section 10.11) |
| `sin_fast`, `cos_fast`, `exp_fast` (opt-in) | `<= 4 ulp` | permitted to use SIMD polynomial kernels only |

- **Determinism**: Results are bit-identical across x86-64 (SSE2 with exact software `fma`, AVX2, AVX-512), AArch64 (NEON/SVE2) and RISC-V (`V`) for every function of Sections 8.4 and 10 **under one FMA profile** (10.8) because the kernels use only the IEEE-754 correctly rounded operations `+ - * / sqrt fma`, integer bit operations and exact rounding to an integer; lane count and ISA never enter (10.9). Two things are excluded and are never part of the bit-identical tier: hardware estimates (`RSQRTPS`, `RCPPS`, `VRSQRT14PS`, `VRCP14PS`, `FRSQRTE`, `FRECPE`: only the error bound is architectural, 10.11) and any use of `$fast_math` (FTZ/DAZ, Estrin where a Horner kernel is registered, estimate seeds). The `_fast` tier is allowed to differ per ISA.
- **Thread-safety**: Every free function in `$std::math` is pure, reentrant, allocation-free and `$sync`-safe. `fft_1d`, `gemm` and `Mat4x4::inverse` operate only on caller-owned buffers; two threads may call them concurrently provided that their `&mut` buffers do not alias (guaranteed by the borrow checker).
- **Memory ownership**: Inputs are borrowed (`&`), outputs written through `&mut`; no function retains a reference after returning. `fft_1d` plans are cached per-length in `$vmem.$tier0_cache` and freed when the process exits or `fft_plan_cache_clear()` is called.
- **Vectorisation**: `&$arr[f64, [any]]` overloads of `sin`/`cos`/`exp`/`log`/`sqrt` (`sin_arr`, `exp_arr`, …) process 8 lanes (AVX-512), 4 lanes (AVX2/NEON×2) per iteration and finish with a tail that runs **the same kernel** (masked lanes or a scalar twin with the identical operation sequence, 10.9); a different scalar algorithm in the tail is a conformance error because element `i` would then depend on the array length. Length 0 is a no-op.

## 8.5 Worked Example — Safe Integer & Float Utilities

```vetra
at $env:$path::$default <- "std.math" get { "checked_mul", "gcd", "lcm", "is_close", "fsum", "isqrt", "MathError" }

$fn:"reduce_ratio"(i64 num, i64 den) -> Result[(i64, i64), MathError] {
    $var: i64 g <- gcd(num, den);
    if (g == 0) { $ret Err(MathError::ERR_MATH_INVALID_ARGUMENT); }
    $ret Ok((num / g, den / g));
}

$fn:"scaled_area"(i64 w, i64 h, i64 scale) -> Result[i64, MathError] {
    $var: i64 area <- checked_mul(w, h)?;
    $ret checked_mul(area, scale);          # RangeOverflow propagated with the ? operator
}

$fn:"stable_mean"(&$arr[f64, [any]] xs) -> f64 {
    $ret fsum(xs) / (xs.len() as f64);      # exact partial sums, immune to catastrophic cancellation
}
```

## 8.6 Testing & Benchmark Guidance

```vetra
$test: "math_integer_and_float_utility_smoke" {
    assert_eq(gcd(48, 18), 6);
    assert_eq(isqrt(u64::MAX), 4294967295u64);
    assert_eq(checked_add(i32::MAX, 1), Err(MathError::ERR_MATH_RANGE_OVERFLOW));
    assert_eq(rem_euclid(-7, 3).unwrap(), 2);
    assert_eq(mod_floor(-7, 3).unwrap(), 2);
    assert_true(is_close(0.1 + 0.2, 0.3, 1e-9, 0.0));
    assert_eq(fsum(&[0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]), 1.0);
    assert_eq(clamp(2.0, 0.0, 1.0).unwrap(), 1.0);
}
```

- **Property tests**: for random `a, b`, assert `a == div_euclid(a,b) * b + rem_euclid(a,b)`, `0 <= rem_euclid < |b|`, `gcd(a,b) * lcm(a,b) == |a*b|`, and `isqrt(n)^2 <= n < (isqrt(n)+1)^2`.
- **Accuracy tests**: compare against a 128-bit reference (`Float128Quad` from [`$std::advmath`](std-advanced-math-library.md)) on 10^7 log-uniform samples; the maximum observed error must not exceed the table in 8.4.
- **Benchmarks**: use `benchmark_fn` from [`$std::profiler`](../core/std-profiler-library.md) with `warmup: 100`, `iters: 1_000_000`; report ns/op and ulp-error side by side. Pin to one core and disable frequency scaling before comparing ISAs.
- **See also**: [`std-numerics-library.md`](std-numerics-library.md) (special functions, complex, random), [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) (general matrices), [`std-transforms-library.md`](std-transforms-library.md) (general FFT planners).

## 8.7 Extended `$export` Surface for Sections 8 and 9

```vetra
$export: {
    $enum: { MathError },
    $const: { TAU, PI_2, PI_4, SQRT_2, LN_2, LN_10, EPSILON, MIN_POSITIVE, MAX, EPSILON_F32 },
    $fn: { checked_add, checked_sub, checked_mul, checked_div, checked_pow, wrapping_add, wrapping_mul,
           saturating_add, saturating_sub, saturating_mul, overflowing_add, overflowing_mul, widening_mul,
           div_floor, mod_floor, div_euclid, rem_euclid, div_ceil, gcd, lcm, extended_gcd, mod_pow, mod_inverse,
           isqrt, icbrt, ilog2, ilog10, factorial, comb, perm, is_prime, next_power_of_two, is_power_of_two,
           popcount, leading_zeros, trailing_zeros, rotate_left, rotate_right, byte_swap, bit_reverse,
           abs, signum, clamp, min, max, minimum, maximum, lerp, midpoint, mul_add, sincos, to_radians, to_degrees,
           powi, frexp, ldexp, modf, ulp, next_up, next_down, is_close, ulps_between, fsum, kahan_sum, prod, dist, hypot_n,
           sqrt_checked, log_checked, acos_checked, pow_checked, rsqrt_fast, rsqrt_fast2, isqrt_exact,
           fft_plan, fft_1d_with, fft_execute, fft_1d_async, fft_plan_cache_clear, gemm_async, gemm_raw },
    $enum: { FftAlgo },
    $struct: { FftPlan, Mat4x4Ext, Quat4Ext }
}
```

---

# 9. NORMATIVE SEMANTICS OF GEOMETRY, FFT & GEMM

Sections 3, 4 and 6 declare the signatures; this section fixes the conventions that make them implementable and testable: memory order, handedness, normalisation, rounding and error behaviour. All formulas below are normative.

## 9.1 Conventions (handedness, layout, units)

| Topic | Convention | Consequence |
| :--- | :--- | :--- |
| Coordinate system | Right-handed, `+X` right, `+Y` up, `+Z` toward the viewer (so the camera forward vector in Section 7 is `(0, 0, -1)`) | `cross(x, y) = z` |
| Matrix layout | `Mat4x4.data[row][col]`, row-major, 64-byte aligned (`@align(64)`), one cache line per matrix at `f32` | the 16 `f32` fit one AVX-512 register |
| Vector convention | column vectors, `v' = M * v`; translation lives in `data[0..2][3]` | `a.multiply(b)` applies `b` first, then `a` |
| Angles | radians everywhere (`*_rad`); `to_radians`/`to_degrees` convert | no degree-taking overloads |
| Rotation sense | right-hand rule, active (rotates the vector, not the frame) | `from_axis_angle(+Z, PI/2).rotate_vec3(+X) = +Y` |
| Euler order | aerospace `ZYX` (yaw about `Z`, then pitch about `Y`, then roll about `X`, intrinsic): `q = q_z(yaw) * q_y(pitch) * q_x(roll)` | gimbal lock at `pitch = ±PI/2` |
| Scalar width | geometry types are `f32` (GPU-friendly); `f64` variants are the generic `Vec3[T]`/`Quat[T]` of `$std::linalg` | no implicit `f32 -> f64` mixing in one expression |

## 9.2 `Mat4x4` semantics

| Operation | Definition | Complexity | Notes |
| :--- | :--- | :-: | :--- |
| `identity()` | `I4` | `O(1)` | constant folded; no allocation |
| `multiply(&other)` | `C[i][j] = sum_k $cslf[i][k] * other[k][j]` | 64 mul + 48 add (`64` FMA) | four `vfmadd231ps` broadcasts per output row on AVX2; `fmla` lanes on NEON; fixed `k` order, so the result is bit-identical on every ISA that has FMA |
| `transpose()` | `C[i][j] = $cslf[j][i]` | 16 moves | `vunpcklps`/`vshufps` 4x4 transpose, in registers |
| `determinant()` | Laplace expansion along row 0 using shared 2x2 sub-determinants (`s0..s5`, `c0..c5`), 24 mul | `O(1)` | exact for integer-valued entries below `2^24` (the f32 mantissa) |
| `inverse()` | adjugate / determinant using the same `s0..s5, c0..c5` | `O(1)` (~ 100 flops) | singular test below |

**Singularity test (scale-invariant).** `inverse()` returns `Err(MathError::ERR_MATH_SINGULAR_MATRIX)` when `|det| <= tol * prod_i ||row_i||_2` with `tol = 16 * EPSILON_F32` (about `1.9e-6`) — by Hadamard's inequality `|det| <= prod_i ||row_i||_2`, so the ratio lies in `[0, 1]` and is independent of the overall scale of the matrix (an absolute `det_epsilon` would wrongly reject a valid matrix scaled by `1e-3`, since `det` scales with the fourth power). `inverse_with(tol: f32) -> Result[Mat4x4, MathError]` overrides `tol`; `tol = 0.0` rejects only an exact zero determinant. A matrix containing NaN/Inf returns `ERR_MATH_NON_FINITE_INPUT`. For rigid transforms `inverse_rigid()` (rotation transpose plus `-R^T t`) is `O(1)`, never fails and is preferred.

```vetra
$struct: Mat4x4Ext {
    # extension constructors/inverses (all COMPUTE, allocation-free)
    $fn:"translation"(Vec3f t) -> Mat4x4;
    $fn:"scale"(Vec3f s) -> Mat4x4;
    $fn:"rotation"(Quat4 q) -> Mat4x4;                                 # == q.to_mat4x4()
    $fn:"look_at"(Vec3f eye, Vec3f target, Vec3f up) -> Result[Mat4x4, MathError];        # ERR_MATH_DOMAIN if eye == target or up parallel to forward
    $fn:"perspective"(f32 fov_y_rad, f32 aspect, f32 z_near, f32 z_far) -> Result[Mat4x4, MathError];   # depth range [0, 1] (Vulkan/WebGPU/D3D); ERR_MATH_DOMAIN if z_near <= 0 or z_far <= z_near
    $fn:"orthographic"(f32 l, f32 r, f32 b, f32 t, f32 n, f32 f) -> Result[Mat4x4, MathError];
    $fn:"inverse_with"(&Mat4x4 m, f32 tol) -> Result[Mat4x4, MathError];
    $fn:"inverse_rigid"(&Mat4x4 m) -> Mat4x4;
    $fn:"transform_point"(&Mat4x4 m, Vec3f p) -> Vec3f;                # w = 1, divides by w' when w' != 1
    $fn:"transform_dir"(&Mat4x4 m, Vec3f d) -> Vec3f;                  # w = 0
}
```

## 9.3 `Vec3f` and `Quat4` semantics

`Vec3f.dot(o) = x*o.x + y*o.y + z*o.z` (FMA chain, fixed order). `cross` is the right-handed cross product `(y*oz - z*oy, z*ox - x*oz, x*oy - y*ox)` (each component one `fnmadd` of two products, so `cross(a, a) = 0` exactly). `normalize()` follows the scalar policy of 8.1 (zero vector yields NaN components); `try_normalize() -> Result[Vec3f, MathError]` returns `ERR_MATH_DOMAIN` for `|v| == 0`, `ERR_MATH_NON_FINITE_INPUT` for NaN/Inf. `project_onto(axis) = axis * (dot($cslf, axis) / dot(axis, axis))`; a zero `axis` yields NaN (plain) or `ERR_MATH_DOMAIN` (`try_project_onto`).

`Quat4` is the Hamilton quaternion `q = w + x i + y j + z k`, `i^2 = j^2 = k^2 = ijk = -1`, stored `(w, x, y, z)`. Library functions assume **unit** quaternions unless stated; `normalize()` restores `|q| = 1`, and every constructor except `identity` returns a unit quaternion to within `2 * EPSILON_F32`.

| Operation | Formula |
| :--- | :--- |
| `from_axis_angle(axis, a)` | `w = cos(a/2)`, `(x, y, z) = sin(a/2) * axis / |axis|`; zero axis -> identity |
| `from_euler(e)` | with `cr = cos(roll/2)`, `sr = sin(roll/2)`, `cp, sp` for pitch, `cy, sy` for yaw: `w = cr*cp*cy + sr*sp*sy`, `x = sr*cp*cy - cr*sp*sy`, `y = cr*sp*cy + sr*cp*sy`, `z = cr*cp*sy - sr*sp*cy` |
| `conjugate()` | `(w, -x, -y, -z)`; equals the inverse for unit `q` |
| `normalize()` | `q / |q|`; `|q| = 0` -> NaN (plain) or `ERR_MATH_QUAT_ZERO_NORM` (`try_normalize`) |
| `rotate_vec3(v)` | `u = (x, y, z)`; `t = 2 * (u × v)`; `v' = v + w*t + u × t` (15 mul, equals `q v q*` without forming the product) |
| `slerp(target, t)` | `d = dot($cslf, target)`; if `d < 0` negate `target` and `d` (shortest arc); if `d > 0.9995` use normalised linear interpolation (avoids `0/0` in `sin`); else `th = acos(d)`, `result = (sin((1-t)*th) * $cslf + sin(t*th) * target) / sin(th)`. `t` is not clamped: `t` outside `[0, 1]` extrapolates along the great circle |
| `to_mat4x4()` | for unit `q`: row 0 `[1-2(y²+z²), 2(xy-wz), 2(xz+wy), 0]`, row 1 `[2(xy+wz), 1-2(x²+z²), 2(yz-wx), 0]`, row 2 `[2(xz-wy), 2(yz+wx), 1-2(x²+y²), 0]`, row 3 `[0, 0, 0, 1]` |
| `to_euler()` (added) | `roll = atan2(2(wx+yz), 1-2(x²+y²))`, `pitch = asin(clamp(2(wy-zx), -1, 1))`, `yaw = atan2(2(wz+xy), 1-2(y²+z²))`; at `|pitch| = PI/2` roll is set to `0` and yaw absorbs the rotation (gimbal lock) |

Double cover: `q` and `-q` encode the same rotation; equality of rotations is `abs(dot(a, b)) >= 1 - 2*EPSILON_F32`, not component equality. Composition is `(a * b).rotate_vec3(v) = a.rotate_vec3(b.rotate_vec3(v))`; `a.mul(&b)` is declared in the extended surface below.

```vetra
$struct: Quat4Ext {
    $fn:"mul"(&Quat4 a, &Quat4 b) -> Quat4;                        # Hamilton product, 16 mul / 12 add
    $fn:"dot"(&Quat4 a, &Quat4 b) -> f32;
    $fn:"try_normalize"(&Quat4 q) -> Result[Quat4, MathError];
    $fn:"to_euler"(&Quat4 q) -> EulerAngles;
    $fn:"angle_between"(&Quat4 a, &Quat4 b) -> f32;                # 2*acos(min(1, abs(dot))), in [0, PI]
    $fn:"nlerp"(&Quat4 a, &Quat4 b, f32 t) -> Quat4;
    $fn:"from_to_rotation"(Vec3f from, Vec3f to) -> Quat4;         # shortest-arc rotation; antiparallel inputs pick any orthogonal axis deterministically
    $fn:"look_rotation"(Vec3f forward, Vec3f up) -> Result[Quat4, MathError];
}
```

## 9.4 FFT semantics (`fft_1d`, `ifft_1d`)

- **Transform pair**: `X[k] = sum_{n=0}^{N-1} x[n] * exp(-2*PI*i*k*n/N)` (forward, unnormalised); `x[n] = (1/N) * sum_k X[k] * exp(+2*PI*i*k*n/N)` (inverse). `ifft_1d(fft_1d(x)) == x` up to rounding; Parseval holds as `sum |x[n]|^2 = (1/N) * sum |X[k]|^2`.
- **Windowing**: `fft_1d` multiplies `signal[n]` by `w[n]` of 9.5 *before* transforming, in place. `ifft_1d` takes no window and never un-windows.
- **Lengths**: any `N >= 1`. Powers of two use iterative radix-2 / split-radix decimation-in-time with a bit-reversal permutation (`O(N log2 N)`, about `5 N log2 N` real flops); other lengths use Bluestein's chirp-z algorithm (pads to the next power of two `>= 2N-1`, three power-of-two FFTs). `fft_1d_with(signal, window, FftAlgo::Radix2)` on a non-power-of-two length returns `ERR_MATH_LENGTH_MISMATCH`. `N = 0` returns `ERR_MATH_INVALID_ARGUMENT`.
- **Plans**: twiddle tables `W_N^k` are computed once per `(N, direction, precision)` with each factor evaluated from an exact `sincos` (not by recurrence), cached in `$vmem.$tier0_cache` (or `$tier2_dram` when `N * 16 B` exceeds half the L2 slice), and shared read-only across routines; `fft_plan_cache_clear()` drops them.
- **Accuracy**: relative RMS error `<= c * EPSILON * log2(N)` with `c ~ 1`; DC and Nyquist bins of a real input are exactly real.
- **Memory**: in place, `O(1)` extra for radix-2; Bluestein allocates `2 * next_pow2(2N-1) * 16 B` scratch from `$vmem.$tier2_dram` (`Err(ERR_MATH_PLAN_UNSUPPORTED)` only if the request exceeds the plan limit `2^31` points).
- **Non-finite input**: by default NaN/Inf propagate by IEEE rules; with the build-profile key `math.strict` set the call scans the input once and returns `ERR_MATH_NON_FINITE_INPUT`; this pre-scan is the state `$state_fft_numerical_overflow` of Section 5 when it triggers mid-run.

> **PENDING CONVENTION (R2-D3-01)**: the build-profile key `math.strict` (and its manifest spelling) is not defined in `directives-and-build-profiles.md`; proposed form is a boolean profile key `math.strict` default `false` in `$dev`/`$test`, `false` in `$release`, `true` in `$safety_critical`.

```vetra
$enum: FftAlgo { Auto, Radix2, Radix4, SplitRadix, Bluestein }

$struct: FftPlan { u64 len; FftAlgo algo; bool inverse; $arr[Complex64, [any]] twiddles; }

$fn:"fft_plan"(u64 len, FftAlgo algo, bool inverse) -> Result[FftPlan, MathError];
$fn:"fft_1d_with"(&mut $arr[Complex64, [any]] signal, WindowFunction window, FftAlgo algo) -> Result[void, MathError];
$fn:"fft_execute"(&FftPlan plan, &mut $arr[Complex64, [any]] data) -> void;           # plan already validated; infallible
$fn:"fft_1d_async"(&mut $arr[Complex64, [any]] signal, WindowFunction window) -> $handle[Result[void, MathError]];
$fn:"fft_plan_cache_clear"() -> void;
```

## 9.5 Window functions

All windows are **periodic** (DFT-even): `w[n]` is evaluated at `phase = 2*PI*n/N`, `n = 0..N-1`, which is the correct form for spectral analysis (the symmetric form divides by `N-1` and is for filter design in [`$std::signals`](std-signals-library.md)). Coefficients are stored per `(N, window)` in the plan cache.

| `WindowFunction` | `w[n]` | Coherent gain `mean(w)` | Equivalent noise bandwidth (bins) | Highest side-lobe |
| :--- | :--- | :-: | :-: | :-: |
| `Rectangular` | `1` | `1.0` | `1.000` | `-13.3 dB` |
| `Hann` | `0.5 - 0.5 cos(phase)` | `0.5` | `1.500` | `-31.5 dB` |
| `Hamming` | `0.54 - 0.46 cos(phase)` | `0.54` | `1.363` | `-42.7 dB` |
| `BlackmanHarris` (4-term) | `0.35875 - 0.48829 cos(phase) + 0.14128 cos(2 phase) - 0.01168 cos(3 phase)` | `0.35875` | `2.004` | `-92 dB` |

Amplitude recovery: a bin-centred tone of amplitude `A` produces `|X[k]| = A * N * G / 2` with `G` the coherent gain, so a unit tone at `N = 1024` reads `512` (rectangular), `256` (Hann).

## 9.6 GEMM semantics

`gemm(transA, transB, alpha, A, B, beta, C)` computes `C <- alpha * op(A) * op(B) + beta * C` with `op(X) = X` or `X^T`. Shape rule: `op(A)` is `m x k`, `op(B)` is `k x n`, `C` is `m x n`, otherwise `ERR_MATH_SHAPE_MISMATCH` and `C` is untouched. BLAS special cases are kept exactly (they matter for NaN hygiene): `beta == 0` means `C` is **not read** (garbage or NaN in `C` is overwritten, never multiplied); `alpha == 0` means `A` and `B` are not read; `k == 0` degenerates to `C <- beta * C`. Cost is `2*m*n*k` flops. Execution: COMPUTE below `2^18` flops; above that the implementation tiles into `MC x KC x NC` panels sized to the `$tier0_cache` slices (typical `MC = 192`, `KC = 256`, `NC = 4096` for `f64` on a 1 MiB L2 / 32 MiB L3 part), packs `A` and `B` panels into aligned scratch, and runs an FMA register-tile micro-kernel (`6 x 8` `f64` = 12 `ymm` accumulators on AVX2; `8 x 24` on AVX-512). `$worker_pool` lanes split the `NC`/`MC` loops only (never `KC`), so every `C[i][j]` accumulates its `k` terms in one fixed order: results are **bit-identical for any thread count**. `gemm_async(...)` returns `$handle[Result[void, MathError]]`. A call whose `C` overlaps `A` or `B` is rejected at compile time by the borrow checker; the raw-pointer FFI entry point `gemm_raw` returns `ERR_MATH_ALIASING` when it can prove overlap.

```vetra
$fn:"gemm_async"(bool transA, bool transB, f64 alpha, &$arr[f64, [any, any]] A, &$arr[f64, [any, any]] B,
                 f64 beta, &mut $arr[f64, [any, any]] C) -> $handle[Result[void, MathError]];
$fn:"gemm_raw"(u8 transA, u8 transB, i64 m, i64 n, i64 k, f64 alpha, $ptr[f64] A, i64 lda, $ptr[f64] B, i64 ldb,
               f64 beta, $ptr[f64] C, i64 ldc) -> Result[void, MathError];       # BLAS dgemm column-major argument order, FFI only
```

## 9.7 Execution class, error mapping, memory

| API | Class | Errors (`MathError::`) | Allocation / tier | Thread-safety |
| :--- | :--- | :--- | :--- | :--- |
| scalar functions of Section 2 / 8.3 | COMPUTE | none (IEEE); `*_checked`: `ERR_MATH_DOMAIN`, `ERR_MATH_POLE`, `ERR_MATH_RANGE_OVERFLOW` | none | pure, reentrant |
| integer ops of 8.2 | COMPUTE | `ERR_MATH_RANGE_OVERFLOW`, `ERR_MATH_INVALID_ARGUMENT`, `ERR_MATH_NOT_COPRIME`, `ERR_MATH_INEXACT_RESULT` | none | pure |
| `Mat4x4.*`, `Vec3f.*`, `Quat4.*` | COMPUTE | `ERR_MATH_SINGULAR_MATRIX`, `ERR_MATH_NON_FINITE_INPUT`, `ERR_MATH_DOMAIN`, `ERR_MATH_QUAT_ZERO_NORM` | none (registers) | pure |
| `fft_1d`, `ifft_1d`, `fft_1d_with` | COMPUTE (`N <= 4096`) | `ERR_MATH_LENGTH_MISMATCH`, `ERR_MATH_INVALID_ARGUMENT`, `ERR_MATH_NON_FINITE_INPUT`, `ERR_MATH_PLAN_UNSUPPORTED` | twiddles in `$tier0_cache`/`$tier2_dram`; Bluestein scratch `$tier2_dram` | concurrent calls on disjoint buffers; plan cache is lock-free read-mostly |
| `fft_1d_async`, `gemm_async` | ASYNC (`$handle`) | adds `ERR_MATH_CANCELLED` | as above plus packed panels | handle is `Send`; cancellation checked between panels |
| `gemm`, `gemm_raw` | COMPUTE or ASYNC by size (above) | `ERR_MATH_SHAPE_MISMATCH`, `ERR_MATH_NON_FINITE_INPUT` (strict), `ERR_MATH_ALIASING` | packed panels `<= (MC*KC + KC*NC) * 8 B` per lane in `$tier0_cache`/`$tier2_dram` | disjoint `C` regions may run concurrently |

## 9.8 Worked examples

```vetra
at $env:$path::$default <- "std.math" get { "Quat4", "Vec3f", "Mat4x4", "Complex64", "WindowFunction", "fft_1d", "ifft_1d", "gemm", "PI", "MathError", "is_close" }

# 1. Rotate +X by 90 degrees about +Z, then compose with a translation.
$fn:"demo_rotation"() -> Result[Vec3f, MathError] {
    $var: Vec3f z_axis <- Vec3f { x: 0.0, y: 0.0, z: 1.0 };
    $var: Quat4 q <- Quat4::from_axis_angle(z_axis, PI / 2.0);
    $var: Vec3f r <- q.rotate_vec3(Vec3f { x: 1.0, y: 0.0, z: 0.0 });       # (0, 1, 0) to within 2 ulp(f32)
    $var: Mat4x4 m <- Mat4x4Ext::translation(Vec3f { x: 5.0, y: 0.0, z: 0.0 }).multiply(&q.to_mat4x4());
    $ret Ok(Mat4x4Ext::transform_point(&m, Vec3f { x: 1.0, y: 0.0, z: 0.0 }));   # (5, 1, 0)
}

# 2. Locate a 100 Hz tone sampled at 1024 Hz and verify its amplitude (bin-centred, N = 1024).
$fn:"demo_tone_bin"() -> Result[u64, MathError] {
    $const: u64 N <- 1024u;
    $var: $arr[Complex64, [any]] sig <- [Complex64 { re: 0.0, im: 0.0 }; N];
    $for (n $in 0u..N) {
        sig[n] <- Complex64 { re: sin(2.0 * PI * 100.0 * (n as f64) / 1024.0), im: 0.0 };
    }
    fft_1d(&mut sig, WindowFunction::Rectangular)?;
    $var: u64 peak <- 0u;
    $var: f64 best <- 0.0;
    $for (k $in 0u..(N / 2u)) {
        $var: f64 mag <- sqrt(sig[k].re * sig[k].re + sig[k].im * sig[k].im);
        $if (mag > best) { best <- mag; peak <- k; }
    }
    # peak == 100, best ~= 512.0 (= A * N / 2), sig[924] is the conjugate image bin
    $ret Ok(peak);
}

# 3. C <- 2*A*B^T + 0.5*C on 3x3 operands.
$fn:"demo_gemm"(&$arr[f64, [any, any]] A, &$arr[f64, [any, any]] B, &mut $arr[f64, [any, any]] C) -> Result[void, MathError] {
    $ret gemm(false, true, 2.0, A, B, 0.5, C);
}
```

## 9.9 Additional tests & benchmarks

```vetra
$test: "math_geometry_fft_gemm_conformance" {
    $var: Quat4 q <- Quat4::from_axis_angle(Vec3f { x: 0.0, y: 0.0, z: 1.0 }, PI / 2.0);
    $var: Vec3f r <- q.rotate_vec3(Vec3f { x: 1.0, y: 0.0, z: 0.0 });
    assert_close(r.x, 0.0, 1e-6, 1e-6); assert_close(r.y, 1.0, 1e-6, 1e-9); assert_close(r.z, 0.0, 1e-6, 1e-6);

    # slerp midpoint of identity and 90 degrees about Z is 45 degrees about Z
    $var: Quat4 mid <- Quat4::identity().slerp(q, 0.5);
    assert_close(mid.w, cos(PI / 8.0), 1e-6, 1e-9); assert_close(mid.z, sin(PI / 8.0), 1e-6, 1e-9);

    # singular 4x4 (two equal rows) is rejected, identity inverts to itself
    assert_eq(Mat4x4::identity().inverse().unwrap().data, Mat4x4::identity().data);
    $var: Mat4x4 sing <- Mat4x4 { data: [[1.0, 2.0, 3.0, 4.0], [1.0, 2.0, 3.0, 4.0], [0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0]] };
    assert_eq(sing.inverse().err().unwrap(), MathError::ERR_MATH_SINGULAR_MATRIX);

    # FFT of a unit impulse is flat ones; Parseval and round trip
    $var: $arr[Complex64, [any]] imp <- $arr::filled(8u, Complex64 { re: 0.0, im: 0.0 });
    imp[0] <- Complex64 { re: 1.0, im: 0.0 };
    fft_1d(&mut imp, WindowFunction::Rectangular).unwrap();
    $for (k $in 0u..8u) { assert_close(imp[k].re, 1.0, 1e-15, 1e-18); assert_close(imp[k].im, 0.0, 1e-15, 1e-15); }
    ifft_1d(&mut imp).unwrap();
    assert_close(imp[0].re, 1.0, 1e-15, 1e-18);

    # gemm: beta == 0 must ignore NaN in C
    $var: $arr[f64, [any, any]] a <- [[1.0, 2.0], [3.0, 4.0]];
    $var: $arr[f64, [any, any]] b <- [[1.0, 0.0], [0.0, 1.0]];
    $var: $arr[f64, [any, any]] c <- [[f64::NAN, f64::NAN], [f64::NAN, f64::NAN]];
    gemm(false, false, 1.0, &a, &b, 0.0, &mut c).unwrap();
    assert_eq(c, [[1.0, 2.0], [3.0, 4.0]]);
    assert_eq(gemm(false, false, 1.0, &a, &[[1.0, 2.0, 3.0]], 0.0, &mut c).err().unwrap(), MathError::ERR_MATH_SHAPE_MISMATCH);
}

$bench: "math_fft_1d_4096_f64_complex"(iterations: 20_000, warmup: 500) {
    # reports ns/FFT and GFLOP/s using 5*N*log2(N) flops; expected >= 8 GFLOP/s per AVX2 core, bit-identical across thread counts
}
$bench: "math_gemm_512x512x512_f64"(iterations: 200, warmup: 10) {
    # flops = 2*512^3 = 268.4 MFLOP; expected >= 70 % of core FMA peak on AVX2/AVX-512 cores
}
$bench: "math_quat_slerp_1m"(iterations: 100, warmup: 5) {
    # 1e6 slerps over random unit pairs; reports ns/op (expected < 30 ns scalar, < 6 ns SIMD-batched)
}
```

## 9.10 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Difference |
| :--- | :--- | :--- |
| C `sin/cos/sqrt/pow/atan2`, C++ `std::sin`..., Java `Math.sin`, Rust `f64::sin`, Python `math.sin` | `sin/cos/sqrt/pow/atan2` | IEEE results, no `errno`; Python's `ValueError` is `*_checked` |
| C `fma`, Rust `mul_add`, Java `Math.fma`, Python 3.13 `math.fma` | `mul_add` | single rounding on every ISA (software fallback when no FMA) |
| C++ `std::gcd/lcm/midpoint/lerp/popcount/rotl/bit_ceil`, Rust `gcd` (num-integer), Python `math.gcd/lcm/isqrt/comb/perm/factorial` | `gcd/lcm/midpoint/lerp/popcount/rotate_left/next_power_of_two/isqrt/comb/perm/factorial` | `lcm`/`comb`/`factorial` return `Result` instead of UB/`OverflowError` |
| Rust `checked_*`/`wrapping_*`/`saturating_*`/`overflowing_*`, Java `Math.addExact`, C `__builtin_*_overflow` | same names | explicit; no ambient overflow flag |
| Rust `div_euclid/rem_euclid`, Java `floorDiv/floorMod`, Python `//` `%` | `div_euclid/rem_euclid`, `div_floor/mod_floor` (note: Vetra's `//` operator is floor division, but `mod_floor` is the named form for generic `I`) | table in 8.2 |
| Python `math.isclose/fsum/dist/hypot/prod`, `math.nextafter`, `math.ulp` | `is_close/fsum/dist/hypot_n/prod`, `next_up`/`next_down`, `ulp` | same tolerances/defaults |
| GLM `glm::quat`/`slerp`/`lookAt`/`perspective`, Eigen `Quaternion`/`AngleAxis`, Rust `glam`, Java JOML | `Quat4`, `slerp`, `Mat4x4Ext::look_at/perspective` | right-handed, depth `[0,1]`, column vectors |
| FFTW `fftw_plan_dft_1d`, NumPy `numpy.fft.fft`, Rust `rustfft`, Java Commons Math `FastFourierTransformer`, KissFFT | `fft_plan` / `fft_1d` | forward unnormalised, inverse `1/N` (same as FFTW + manual scale, NumPy default) |
| CBLAS `cblas_dgemm`, Eigen `A*B`, NumPy `A @ B`, Rust `matrixmultiply` | `gemm` / `gemm_raw` | `beta == 0` ignores `C` (BLAS rule), deterministic summation order |

## 9.11 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| C `errno`/`math_errhandling`, `feclearexcept` flag polling inside `<math.h>` calls | no ambient state; see `$std::numerics::fenv` and `$fenv` |
| Java `StrictMath` as a separate class | all `<= 1 ulp` kernels here are already bit-reproducible across ISAs (8.4); `_fast` tier is explicit opt-in |
| Python arbitrary-precision `int` `math.*` overloads | fixed widths `i8..i128`; arbitrary precision lives in `$std::advmath` `ArbitraryMpFloat` and `BigInt` |
| `long double` (`sinl`...) | `f128` forms are in `$std::numerics` (`Float128Quad`) |
| GIL-style global math state, `locale`-dependent formatting | none exists; formatting is in `$std::strings` |

---

# 10. VECTORIZED ELEMENTARY-FUNCTION KERNELS (`$std::math::kernels`)

- **NOTE (scope)**: this section specifies Vetra's **own** `exp`, `log`, `sin`, `cos` (+`tan`) and `atan` kernels and the functions derived from them (`expm1`, `log1p`, `sinh`, `cosh`, `tanh`, `asinh`, `acosh`, `atanh`, `asin`, `acos` and the reciprocal families). They are not a binding to a platform `libm`, `SVML`, `SLEEF` or `Highway`. The scalar functions of Section 2 (`sin`, `cos`, `exp`, `log`, ...) are **the same kernels at lane count one**; there is no second, scalar-only algorithm (10.9).
- **NOTE (what is verified)**: every number in this section was measured. binary64 `exp`/`log`/`sin`/`cos` were executed as AVX2+FMA, AVX-512 and scalar x86-64 assembly (the fences of [`../../vetra/x86_64/5-std-math-mldl-advmath.md`](../../vetra/x86_64/5-std-math-mldl-advmath.md) Section 5.11) against references computed with 90-digit decimal arithmetic (cross-checked against `bc -l` at 420 digits on 252 values: worst relative difference `1.4e-82`). binary32 kernels were swept **exhaustively** (every finite input of the stated range) by an operation-for-operation C emulation against `long double` references. The AArch64 forms are tabulated in [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) Section 4.8 and were only assembled, never executed (PENDING CONVENTION ARM-VK-1 there). Items that were not measured say so.
- **NOTE (conventions)**: pure Vetra only in `vetra` fences; instruction names appear in tables and prose; no new error code (the checked forms reuse `MathError`, Section 8.1; the kernels themselves never fail: IEEE special values, Section 10.3). Coefficient tables are bit patterns (`u64`/`u32` arrays read through `f64::from_bits`/`f32::from_bits`) because a hexadecimal-float literal is not defined (PENDING CONVENTION MATH-VK-1).

## 10.1 Scope, inventory and what is normative

| Kernel | Type | Role | Executed / measured as |
| :--- | :--- | :--- | :--- |
| `exp` | f64, f32 | core primitive: `e^x`, input of every exponential-type derived function | f64: scalar, 4-lane AVX2+FMA, 8-lane AVX-512 asm; f32: exhaustive C emulation over `[-104, 89]` |
| `log` | f64, f32 | core primitive: `ln x`, input of every inverse-hyperbolic function | f64: same three widths; f32: exhaustive over all 2 139 095 039 positive finite inputs |
| `sincos` (`sin`, `cos`, `tan`) | f64, f32 | core primitive: one range reduction, both results | f64: scalar and 4-lane asm (AVX-512 form derived by the mapping rule, executed, not shown); f32: exhaustive over `abs(x) < 2^17` |
| `atan` | f64 (f32 coefficient set only) | core primitive for the inverse trigonometric family | f64: C implementation of the fixed operation sequence, 100 000 samples; f32 set fitted, not swept (PENDING CONVENTION MATH-VK-5) |
| derived functions | f64 | Section 10.7 | f64: C implementation calling the executed asm `exp`/`log`/`sincos` |

Normative here: the **operation sequences** (10.4 to 10.8) and the **coefficient tables** (10.5). A conforming implementation may choose any instructions that produce the same value for every operation of the sequence (10.10); it may not change the sequence (order of operations, constants, scheme, interval) because that changes result bits (10.8, 10.9). The accuracy figures of 10.2 are the **contract**; the measured figures document margin, they are not part of the contract.

## 10.2 Accuracy contract

`ulp(y)` is the spacing of the binade of the **exact** result: `2^(floor(log2 |y|) - 52)` for f64 (`- 23` for f32), never below the subnormal quantum `2^-1074` (`2^-149`). The error of a computed `y'` is `|y' - y| / ulp(y)`; a correctly rounded result has `<= 0.5`. Rounding mode is round-to-nearest-even (MXCSR `0x1F80` / `FPCR.RMode = RN`, FTZ/DAZ clear).

| Function | Fast range of the kernel | Contract | Measured max (samples) | Not correctly rounded in |
| :--- | :--- | :-: | :-: | :-: |
| `exp` f64 | all inputs (clamped to `[-746, 710]`) | `<= 1 ulp` | `0.753` (2.2 M: uniform on `[-745, 710]`, `[-1, 1]`, near `k ln2 + ln2/2`, random bit patterns, integers) | `2.06 %` of results |
| `log` f64 | all positive inputs incl. subnormals | `<= 1 ulp` | `0.830` (1.9 M: random bit patterns, subnormals, `1 +- 2^-k`, `[0.5, 3]`, binade edges) | `1.98 %` |
| `sin` f64 | `abs(x) < 2^19` (fast), Payne–Hanek above | `<= 1 ulp` | `0.823` fast range (1.8 M incl. 0.45 M within 4 doubles of `k pi/2`, `k <= 2^18`); `0.640` Payne–Hanek (1 008 arguments up to `DBL_MAX`) | `1.82 %` |
| `cos` f64 | same | `<= 1 ulp` | `0.876` fast range; `0.692` Payne–Hanek | `1.90 %` |
| `exp` f32 | `[-104, 89]` (clamped) | `<= 1 ulp` | `0.779` exhaustive: 2 239 889 410 inputs | `0.195 %` |
| `log` f32 | all positive finite | `<= 1 ulp` | `0.928` exhaustive: 2 139 095 039 inputs | `0.648 %` |
| `sin`, `cos` f32 | `abs(x) < 2^17` | `<= 1 ulp` | `0.960` exhaustive: 2 415 919 104 results | `0.560 %` |

Subnormal results of `exp` and subnormal inputs of `log` are inside the contract (10.6). The derived functions have their own tiers (10.7). The contract is stated for the **FUSED profile** (10.8); the SPLIT profile is deterministic but carries no accuracy claim (PENDING CONVENTION MATH-VK-4).

## 10.3 Special values (verified)

| Input | `exp` | `log` | `sin` | `cos` |
| :--- | :--- | :--- | :--- | :--- |
| `NaN` (any payload) | quiet `NaN` | quiet `NaN` | quiet `NaN` | quiet `NaN` |
| `+Inf` | `+Inf` | `+Inf` | `NaN` | `NaN` |
| `-Inf` | `+0` | `NaN` | `NaN` | `NaN` |
| `+0` / `-0` | `1` | `-Inf` (both zeros) | `+0` / `-0` (sign kept) | `1` |
| `x < 0` finite | `exp(x)` | canonical `NaN` | odd: `sin(-x) = -sin(x)` bit for bit | even: `cos(-x) = cos(x)` bit for bit |
| subnormal `x` | `1` (`abs(x) < 2^-54`) | exact: subnormals are scaled by `2^54` | `x` | `1` |
| `x > 709.782712893384` | `+Inf` | `x` finite: ordinary | | |
| `x < -745.1332191019412` | `+0` | | | |
| `x = 1` | `e` rounded | `+0` exactly | | |

Rules: a kernel never raises, never traps and never writes a flag the caller can observe (Section 8.1); the `NaN` it returns is *a* quiet `NaN` (hardware default or the input quieted); the compare/hash layer canonicalises it (snippet 5 of the x86-64 tables). `exp` boundary values `709.782712893384` and `-745.1332191019412` are the last inputs that round to a finite non-zero result. Everything in this table was checked on all three widths.

## 10.4 Argument reduction

### 10.4.1 `exp` (Cody–Waite, two constants)

`x` is clamped to `[-746, 710]` with the operand order that keeps `NaN` (x86 `maxpd`/`minpd` return the **second** operand when either is `NaN`; AArch64 `fmax`/`fmin` propagate `NaN` while `fmaxnm`/`fminnm` would drop it, see 10.10). Then `t = x * LOG2E` (one rounding), `kd = rint(t)` (round to nearest even, exact for `|t| < 2^51`), `rh = x - kd*LN2_HI` (exact: `LN2_HI` has 12 trailing zero bits so `kd*LN2_HI` is exact for `|kd| < 4096`; `|kd| <= 1076` here), `r = rh - kd*LN2_LO` and the rounding error of that last step `rl = (rh - r) - kd*LN2_LO`. `|r| <= ln(2)/2 + 2^-50` (the product `t` can differ from the exact `x/ln2` by a rounding, which is harmless: the polynomial is accurate slightly outside the fit interval). `LN2_HI + LN2_LO` reproduces `ln 2` to `1.9e-31`; times `|kd| <= 1076` this is `2e-28`, far below `2^-54`.

### 10.4.2 `log` (interval `[3/4, 3/2)`, integer extraction)

Write `x = m * 2^k` with `m` in `[3/4, 3/2)`; then `f = m - 1` is exact (Sterbenz) and `|f|` lies in `[-1/4, 1/2)`, so `s = f/(2+f)` satisfies `-1/7 <= s <= 1/5` and `z = s^2 <= 1/25`. The interval is **normative** because it is the only one that every ISA can produce with identical results: integer path `tmp = bits(x) - bits(0.75)`, `k = sign_extend_12(tmp >> 52)`, `bits(m) = (tmp & 0x000FFFFFFFFFFFFF) + bits(0.75)` (AVX2/NEON/SSE2/scalar, no 64-bit arithmetic shift needed: the 12-bit field is sign-extended with an xor and a subtract), and `vgetmantpd` interval code `3` = `[3/4, 3/2)` on AVX-512 (with `k = getexp(x) - getexp(m)`, which corrects the `m >= 1` case). The `[sqrt(2)/2, sqrt(2))` interval of fdlibm has no native AVX-512 form and would force a different `f` on that ISA, hence different bits. Subnormal inputs are multiplied by `2^54` (exact) and `54` is subtracted from `k`; the AVX-512 `vgetexp`/`vgetmant` normalise subnormals in hardware and give the same `(k, m)`.

### 10.4.3 `sin`/`cos` (Cody–Waite, three constants, double-double remainder)

`t = x * TWO_OVER_PI`, `kd = rint(t)`, `k = (int64) kd` (exact). The reduced argument is carried as a pair `(rh, rl)` with `rh + rl = x - kd*pi/2` to about `2^-100` relative: `r1 = fma(-kd, PIO2_1, x)` (**exact** for `|x| < 2^19`), `ph + pl = kd*PIO2_2` (exact product pair through `fma`), `(t2, te) = TwoSum(r1, -ph)`, `rl = fma(-kd, PIO2_3, (te - pl))`, then `rh = t2 + rl` and `rl = (t2 - rh) + rl` (Fast2Sum). `PIO2_1 + PIO2_2 + PIO2_3 = pi/2` to `5.6e-50`. The fast range ends at `|x| < 2^19` (`k < 2^20`); lanes outside it are flagged and handled by 10.4.4. With only two constants and a rounded `r` the measured error was `1.43` ulp (a first version of this kernel); the double-double remainder is what brings it under 1 ulp.

### 10.4.4 Payne–Hanek (`|x| >= 2^19`, scalar slow path)

For a finite double `x = M * 2^e` (`M` a 53-bit integer) take `T = floor(2/pi * 2^1216)` as 19 `u64` words (below). `P = M * T` (a 1269-bit product), `x * 2/pi = P * 2^(e - 1216)`: the integer part modulo 4 is the quadrant, the fraction `f` is rounded to the nearest integer offset (`f` in `[-1/2, 1/2)`), and `r = f * pi/2` is formed in double-double (`rh = RN(r)`, `rl = RN(r - rh)`) with `pi` to 128 bits. The kernel of 10.5 then runs unchanged on `(quadrant, rh, rl)`. Table, most significant word first (the binary point precedes the first word; `sha256` of the 152 big-endian bytes is `89147e4dcd2158f2732cf1c5d0955f0edfdb79cdbb5ee6b39099c5ea508f81e5`):

```vetra
$const: $arr[u64:19] TWO_OVER_PI_1216 <- [
    0xA2F9836E4E441529, 0xFC2757D1F534DDC0, 0xDB6295993C439041,
    0xFE5163ABDEBBC561, 0xB7246E3A424DD2E0, 0x06492EEA09D1921C,
    0xFE1DEB1CB129A73E, 0xE88235F52EBB4484, 0xE99C7026B45F7E41,
    0x3991D639835339F4, 0x9C845F8BBDF9283B, 0x1FF897FFDE05980F,
    0xEF2F118B5A0A6D1F, 0x6D367ECF27CB09B7, 0x4F463F669E5FEA2D,
    0x7527BAC7EBE5F17B, 0x3D0739F78A5292EA, 0x6BFB5FB11F8D5D08,
    0x56033046FC7B6BAB
];
```

Verified by an integer model of exactly this algorithm: 3 009 arguments (random exponents up to the largest double, `2^19`, `DBL_MAX`, `1e22`, `6381956970095103 * 2^797`) reproduce the quadrant of an exact 520-digit reduction in every case and `rh + rl` to a worst relative error of `2^-107`; the famous hard case gives `r = 4.687165924254628e-19`. End to end (reduction followed by the 10.5 kernel emulated operation by operation) 1 008 huge arguments give maxima of `0.640` ulp (`sin`) and `0.692` ulp (`cos`). **No assembly or Vetra implementation of the slow path is provided in this change** (PENDING CONVENTION MATH-VK-3); the vector kernels raise the per-lane flag instead.

### 10.4.5 Reduction constants

| Constant | f64 bit pattern | Value / construction |
| :--- | :--- | :--- |
| `LOG2E` | `0x3FF71547652B82FE` | `RN(1/ln 2)` |
| `LN2_HI` | `0x3FE62E42FEFA3000` | `ln 2` truncated to 41 significant bits (12 trailing zero bits) |
| `LN2_LO` | `0x3D53DE6AF278ECE6` | `RN(ln 2 - LN2_HI)`; `ln 2 - HI - LO = 1.95e-31` |
| `TWO_OVER_PI` | `0x3FE45F306DC9C883` | `RN(2/pi)` |
| `PIO2_1` | `0x3FF921FB54442D18` | `RN(pi/2)` |
| `PIO2_2` | `0x3C91A62633145C07` | `RN(pi/2 - PIO2_1)` |
| `PIO2_3` | `0xB91F1976B7ED8FBC` | `RN(pi/2 - PIO2_1 - PIO2_2)`; residual `5.6e-50` |
| `PIO4_1`, `PIO4_2` | `0x3FE921FB54442D18`, `0x3C81A62633145C07` | `pi/4` as a two-term constant (`PIO2_1/2`, `PIO2_2/2`), used by `atan` |
| `SHIFT` | `0x4338000000000000` | `1.5 * 2^52`: `(t + SHIFT) - SHIFT = rint(t)` and `bits(t + SHIFT) - bits(SHIFT) = rint(t)` as an int64 for `abs(t) < 2^51` |
| `EXP_HI`, `EXP_LO` | `0x4086300000000000`, `0xC087500000000000` | clamp `710.0`, `-746.0` |
| f32 `LN2_HI`, `LN2_LO`, `LOG2E` | `0x3F317200`, `0x35BFBE8E`, `0x3FB8AA3B` | `ln 2` truncated to 16 bits, `RN32(ln 2 - hi)`, `RN32(1/ln 2)` |
| f32 `TWO_OVER_PI`, `PIO2_1..3` | `0x3F22F983`; `0x3FC90FDB`, `0xB33BBD2E`, `0xA6F72CED` | `RN32(2/pi)`; the three-part `pi/2` |
| f32 `SHIFT` | `0x4B400000` | `1.5 * 2^23` |

## 10.5 Polynomial kernels and coefficient provenance

**Provenance rules (normative).** A coefficient set is **data**, never hand-typed constants inside code. (1) It is produced by a weighted minimax (Remez) fit carried out with at least 90 decimal digits (the fits here used 110 digits) of a *reduced function* that removes the exactly known leading terms (so those terms are exact in the evaluation and only the remainder carries error). (2) The fit weight is the reciprocal of the function being reconstructed, so the criterion is **relative** error of the final result. (3) The coefficients are then rounded to the target type and the **rounded** polynomial is re-measured; only the rounded error (last column below) is quoted. (4) The table carries degree, interval, weight, scheme (10.8), tool and the rounded error, and the published array is the bit pattern. (5) A new kernel is registered only with its measured end-to-end error from a sweep of 10.12. The fits are reproducible: the exchange algorithm converges when the `n + 2` extrema of the weighted error equal the levelled error to `1e-20`.

| Kernel | Type | Reduced function and interval | Degree | Ideal minimax rel. error | Rounded-coefficient rel. error |
| :--- | :--- | :--- | :-: | :-: | :-: |
| `exp` | f64 | `Q(r) = (e^r - 1 - r)/r^2` on `abs(r) <= ln(2)/2`, in `r` | 9 (10 coefficients) | 2^-57.9 | 2^-56.3 |
| `log` | f64 | `R(z) = (2 atanh(s) - 2 s)/(s z)`, `z = s^2`, `s = f/(2+f)`, `0 <= z <= 1/25`, in `z` | 7 (8 coefficients) | 2^-62.7 | 2^-61.4 |
| `sin` | f64 | `S(z) = (sin r - r)/r^3`, `z = r^2`, `0 <= z <= pi^2/16`, in `z` | 5 (6 coefficients) | 2^-57.9 | 2^-56.4 |
| `cos` | f64 | `C(z) = (cos r - 1 + z/2)/z^2`, `z = r^2`, `0 <= z <= pi^2/16`, in `z` | 5 (6 coefficients) | 2^-64.0 | 2^-59.7 |
| `atan` | f64 | `A(z) = (atan t - t)/t^3`, `z = t^2`, `0 <= z <= (sqrt(2)-1)^2`, in `z` | 10 (11 coefficients) | 2^-59.4 | 2^-57.4 |
| `exp` | f32 | `Q(r) = (e^r - 1 - r)/r^2` on `abs(r) <= ln(2)/2`, in `r` | 4 (5 coefficients) | 2^-28.3 | 2^-28.0 |
| `log` | f32 | `R(z) = (2 atanh(s) - 2 s)/(s z)`, `z = s^2`, `s = f/(2+f)`, `0 <= z <= 1/25`, in `z` | 2 (3 coefficients) | 2^-28.4 | 2^-28.3 |
| `sin` | f32 | `S(z) = (sin r - r)/r^3`, `z = r^2`, `0 <= z <= pi^2/16`, in `z` | 2 (3 coefficients) | 2^-28.0 | 2^-26.8 |
| `cos` | f32 | `C(z) = (cos r - 1 + z/2)/z^2`, `z = r^2`, `0 <= z <= pi^2/16`, in `z` | 2 (3 coefficients) | 2^-33.0 | 2^-32.4 |
| `atan` | f32 | `A(z) = (atan t - t)/t^3`, `z = t^2`, `0 <= z <= (sqrt(2)-1)^2`, in `z` | 4 (5 coefficients) | 2^-30.5 | 2^-28.3 |

How each polynomial is used (Horner in the stated variable is normative, 10.8):

| Kernel | Evaluation (FUSED profile; every `fma` is a single rounding) |
| :--- | :--- |
| `exp` | `Q = Horner(q9 .. q0, r)`; `s = 1 + r`; `err = r - (s - 1)` (Fast2Sum, `abs(r) < 1`); `tail = fma(Q, r*r, err) + rl`; `p = s + tail` (this last addition is the only large rounding); result `p * 2^k` (10.6) |
| `log` | `s = f/(2+f)`, `z = s*s`, `Rt = Horner(l7 .. l0, z) * z`, `hfsq = (0.5*f)*f`, `t = hfsq + Rt`, `u = fma(t, s, k*LN2_LO)`, `w = (hfsq - u) - f`, result `fma(k, LN2_HI, -w)`; `k*LN2_HI` is exact so the result for `k = 0` is `f - hfsq + s*(hfsq + Rt)` with no extra rounding |
| `sin` | `P = Horner(s5 .. s0, z)` with `z = rh*rh`; `tail = fma(P, z*rh, rl)`; `sin_r = rh + tail` |
| `cos` | `P = Horner(c5 .. c0, z)`; `hz = 0.5*z`, `w = 1 - hz`, `tail0 = (1 - w) - hz`; `q = fma(P, z*z, tail0)`, `q = fma(-rh, rl, q)`; `cos_r = w + q` |
| quadrant | `swap = k & 1` selects `cos_r` for `sin(x)` and `sin_r` for `cos(x)`; the sign bit of `sin(x)` is `k & 2`, of `cos(x)` is `(k + 1) & 2` (xor into the sign bit); `sin(+-0) = +-0` is restored by an explicit select because the reduction loses the sign of `-0` |
| `atan` | `a = abs(x)`; if `a > 1`: `a' = 1/a`, else `a' = a`; if `a' > sqrt(2) - 1`: `t = (a' - 1)/(a' + 1)` and `base = pi/4`, else `t = a'`, `base = 0`; `A = Horner(a10 .. a0, t*t)`; `r = fma(A * (t*t), t, t)`; `c = r` when `base = 0`, else `c = (PIO4_1 + r) + PIO4_2`; for `a > 1` the result is `(PIO2_1 - c) + PIO2_2`; the sign of `x` is copied |

Coefficient tables (binary64, then binary32). The value of an entry is `f64::from_bits(entry)` / `f32::from_bits(entry)`; ascending powers.

```vetra
# f64: coefficients c0..cN ascending; the value is f64::from_bits(entry)
$const: $arr[u64:10] EXP_Q_F64_BITS <- [0x3FE000000000000A, 0x3FC55555555554FA, 0x3FA555555555088C, 0x3F81111111127B9D, 0x3F56C16C184266DE, 0x3F2A01A012A69052, 0x3EFA0199A16DF60C, 0x3EC71DF253BE4167, 0x3E928AD68A509E1D, 0x3E5AD7F77FEA9CB0];
$const: $arr[u64:8] LOG_L_F64_BITS <- [0x3FE555555555554F, 0x3FD999999999C0F7, 0x3FD24924921EC0D9, 0x3FCC71C7488D8EC4, 0x3FC745C4C7AE5E12, 0x3FC3B358BAF4A24A, 0x3FC0DCF13AB50A09, 0x3FC1B69ED0EA5C7E];
$const: $arr[u64:6] SIN_S_F64_BITS <- [0xBFC5555555555548, 0x3F8111111110F7D0, 0xBF2A01A019BFDF03, 0x3EC71DE3567D4896, 0xBE5AE5E5A9291691, 0x3DE5D8FD1FCF0EC1];
$const: $arr[u64:6] COS_C_F64_BITS <- [0x3FA555555555554B, 0xBF56C16C16C14F91, 0x3EFA01A019C844F5, 0xBE927E4F7EAC4BC6, 0x3E21EE9D7B4E3F05, 0xBDA8FA49A0861A9B];
$const: $arr[u64:11] ATAN_A_F64_BITS <- [0xBFD555555555553D, 0x3FC99999999957CD, 0xBFC24924922AA4E4, 0x3FBC71C70E50E24A, 0xBFB745CF8C36D1B1, 0x3FB3B111794840D6, 0xBFB10EBA8C06AD7F, 0x3FADF0E7FB2564F1, 0xBFA9CCF7CD4B89DA, 0x3FA37CE1ACC517A9, 0xBF9255B343F13203];

# f32: coefficients c0..cN ascending; the value is f32::from_bits(entry)
$const: $arr[u32:5] EXP_Q_F32_BITS <- [0x3EFFFFFE, 0x3E2AAA49, 0x3D2AAC79, 0x3C091CEA, 0x3AB51226];
$const: $arr[u32:3] LOG_L_F32_BITS <- [0x3F2AAADA, 0x3ECC9585, 0x3E9B7232];
$const: $arr[u32:3] SIN_S_F32_BITS <- [0xBE2AAAA3, 0x3C08839D, 0xB94CA1F0];
$const: $arr[u32:3] COS_C_F32_BITS <- [0x3D2AAAA5, 0xBAB6061A, 0x37CCF5CE];
$const: $arr[u32:5] ATAN_A_F32_BITS <- [0xBEAAAAA5, 0x3E4CC8CB, 0xBE11DA91, 0x3DD8F618, 0xBD78F6C6];
```

Decimal values for review (17 significant digits f64, 9 f32; the bit patterns above are authoritative):

| Kernel | f64 coefficients c0 .. cN |
| :--- | :--- |
| `exp` | `5.0000000000000111e-01`, `1.6666666666666413e-01`, `4.1666666666530267e-02`, `8.3333333334943364e-03`, `1.3888888943597781e-03`, `1.9841269506770898e-04`, `2.4801493136097612e-05`, `2.7557586274666723e-06`, `2.7630233951018168e-07`, `2.5000069565431402e-08` |
| `log` | `6.6666666666666596e-01`, `4.0000000000055941e-01`, `2.8571428556007344e-01`, `2.2222224276185021e-01`, `1.8181667089514569e-01`, `1.5391072395984146e-01`, `1.3174262396394479e-01`, `1.3838563157034750e-01` |
| `sin` | `-1.6666666666666630e-01`, `8.3333333333221182e-03`, `-1.9841269829589539e-04`, `2.7557313621385676e-06`, `-2.5050747762850355e-08`, `1.5896230157221844e-10` |
| `cos` | `4.1666666666666595e-02`, `-1.3888888888873056e-03`, `2.4801587288851704e-05`, `-2.7557314179296740e-07`, `2.0875700841974730e-09`, `-1.1358536521387682e-11` |
| `atan` | `-3.3333333333333198e-01`, `1.9999999999953247e-01`, `-1.4285714280166595e-01`, `1.1111110782156533e-01`, `-9.0908977252928805e-02`, `7.6920597181245526e-02`, `-6.6630992113166684e-02`, `5.8478593261222296e-02`, `-5.0391906557496660e-02`, `3.8062145557474843e-02`, `-1.7905045530186580e-02` |

| Kernel | f32 coefficients c0 .. cN |
| :--- | :--- |
| `exp` | `4.99999940e-01`, `1.66665211e-01`, `4.16683890e-02`, `8.36871006e-03`, `1.38146128e-03` |
| `log` | `6.66669488e-01`, `3.99578243e-01`, `3.03605616e-01` |
| `sin` | `-1.66666552e-01`, `8.33216030e-03`, `-1.95152825e-04` |
| `cos` | `4.16666456e-02`, `-1.38873165e-03`, `2.44331568e-05` |
| `atan` | `-3.33333164e-01`, `1.99984714e-01`, `-1.42435327e-01`, `1.05938137e-01`, `-6.07822165e-02` |

## 10.6 `exp` and `log` range handling

- **`exp` scaling**: `k = rint(x * log2e)` lies in `[-1076, 1024]`. The result is `(p * 2^k1) * 2^k2` with `k1 = floor(k/2)` and `k2 = k - k1`, both powers of two built by integer addition into the exponent field (`(k_i + 1023) << 52`, always a normal exponent). `p * 2^k1` is exact (normal), so the second multiplication is the **only rounding of the scaling step**, and it rounds once into the subnormal range: gradual underflow is exact to one rounding of the unscaled value. A one-multiplication scheme `p * 2^k` would overflow the exponent field for `k > 1023` and produce garbage for `k < -1022`. AVX-512 uses `vscalefpd` (one correctly rounded operation, identical result); AArch64 uses the integer form (SVE: `fscale`).
- **`exp` overflow and underflow** need no mask: the clamp `[-746, 710]` sends `+Inf` and everything above `709.78...` through the same path to `+Inf` (`k = 1024` gives `p * 2^512 * 2^512`), and `-Inf` and everything below `-745.13...` to `+0` (`p * 2^-538 * 2^-538` rounds to zero). `NaN` survives the clamp because the second operand is `x` and flows through the arithmetic as `NaN`.
- **`exp` near `1`**: `exp(x) = 1` exactly for `|x| < 2^-54` (`k = 0`, `r = x`, `tail` far below half an ulp).
- **`log` of subnormals**: lanes with `x < 2^-1022` (including zero and negative lanes, which are overwritten later) use `x * 2^54` and `k - 54`. `log(+-0) = -Inf`, `log(x < 0) = NaN`, `log(+Inf) = +Inf`, `log(NaN) = NaN` are selected after the polynomial by three masks (compare `==0`, compare `<0`, compare not-less-or-equal than `DBL_MAX`), so no lane takes a branch.
- **`sin`/`cos` out of range**: lanes with `|x| >= 2^19`, `+-Inf` or `NaN` are detected with one unordered compare; the kernel writes `x - x` (`NaN` for `Inf` and `NaN`) into them and reports the bit mask of lanes that need Payne–Hanek (10.4.4); finite huge lanes are re-evaluated by the slow path and are then bit-identical across widths because the same helper runs per lane.

## 10.7 Derived functions: cancellation-safe forms

Every function below is a fixed composition of the primitives, `sqrt`, division and the two helper kernels `expm1` and `log1p`. All thresholds are part of the definition. Tiers are the contract; measured maxima come from 100 000 samples per function concentrated on the cancellation regions (executed: C implementation of the sequences, calling the asm primitives).

| Function | Cancellation-safe definition | Contract | Measured max |
| :--- | :--- | :-: | :-: |
| `expm1(x)` | `x < -37.42994775023705` gives `-1`; `abs(x) < 2^-54` gives `x`; reduce as `exp`; `k = 0`: `r + fma(Q, r*r, rl)`; `1 <= k <= 53`: `fma(2^k, em, 2^k - 1)` with `em = r + fma(Q, r*r, rl)`; `k < 0`: `p = s + (eh + err)` with `s`, `err` as in 10.5 and `eh = fma(Q, r*r, rl)`, result `fma(2^k, p, -1)`; `k >= 54`: `exp(x)`; overflow as `exp` | `<= 2` | `1.35` |
| `log1p(x)` | `abs(x) < 2^-54` gives `x`; `u = 1 + x`, `c = (1 - (u - bb)) + (x - bb)` with `bb = u - 1` (TwoSum error); `log(u) + c/u` | `<= 2` | `1.42` |
| `sinh(x)` | `abs(x) < 2^-26` gives `x`; `abs(x) < 22`: `t = expm1(abs(x))`, `0.5*(t + t/(t+1))` (`0.5*(2t - t*t/(t+1))` for `abs(x) < 1`); `22 <= abs(x) < 709.78`: `0.5*exp(abs(x))`; up to `710.4758600739439`: `w = exp(abs(x)/2)`, `(0.5*w)*w`; above: `+Inf`; sign copied | `<= 2` | `1.75` |
| `cosh(x)` | `abs(x) < ln2/2`: `t = expm1(abs(x))`, `1 + t*t/(2(1+t))` (`1` for `abs(x) < 2^-27`); `< 22`: `0.5*e + 0.5/e` with `e = exp(abs(x))`; `< 709.78`: `0.5*exp`; up to `710.4758600739439`: `(0.5*w)*w`, `w = exp(abs(x)/2)`; above `+Inf` | `<= 2` | `1.52` |
| `tanh(x)` | `abs(x) >= 22` gives `+-1`; `abs(x) < 2^-28`: `x`; `abs(x) >= 1`: `t = expm1(2abs(x))`, `1 - 2/(t+2)`; else `t = expm1(-2abs(x))`, `-t/(t+2)`; sign copied | `<= 3` | `2.54` |
| `asinh(x)` | `abs(x) < 2^-28`: `x`; `abs(x) > 2^28`: `log(abs(x)) + ln2`; `abs(x) > 2`: `log(2abs(x) + 1/(sqrt(x*x+1) + abs(x)))`; else `log1p(abs(x) + x*x/(1 + sqrt(1 + x*x)))`; sign copied | `<= 2` | `1.78` |
| `acosh(x)` | `x < 1`: `NaN`; `x = 1`: `0`; `x >= 2^28`: `log(x) + ln2`; `x > 2`: `log(2x - 1/(x + sqrt(x*x-1)))`; else `t = x - 1`, `log1p(t + sqrt(2t + t*t))` | `<= 3` | `2.30` |
| `atanh(x)` | `abs(x) > 1`: `NaN`; `abs(x) = 1`: `+-Inf`; `abs(x) < 2^-28`: `x`; `abs(x) < 0.5`: `t = 2abs(x)`, `0.5*log1p(t + t*abs(x)/(1-abs(x)))`; else `0.5*log1p(2abs(x)/(1-abs(x)))`; sign copied | `<= 2` | `1.69` |
| `tan(x)` | `sin(x)/cos(x)` of the kernel outputs, `abs(x) < 2^19` (Payne–Hanek above); poles are not special-cased (`cos` is never exactly zero in binary64) | `<= 3` | `2.04` |
| `atan(x)` | the `atan` row of 10.5; `atan(+-Inf) = +-pi/2`, `atan(NaN) = NaN` | `<= 3` | `2.19` |
| `asin(x)` | `abs(x) > 1`: `NaN`; `abs(x) = 1`: `+-pi/2`; else `atan(x / sqrt((1 - abs(x))(1 + abs(x))))`, sign copied | `<= 4` | `2.98` |
| `acos(x)` | `abs(x) > 1`: `NaN`; `x = 1`: `0`; `x = -1`: `pi`; else `2 * atan(sqrt((1 - x)/(1 + x)))` | `<= 3` | `2.62` |
| `sec`, `csc` | `1/cos(x)`, `1/sin(x)` | not measured | |
| `cot(x)` | `cos(x)/sin(x)` from the kernel outputs (not `1/tan`: one division, not two) | not measured | |
| `sech`, `csch`, `coth` | `1/cosh(x)`, `1/sinh(x)`, `cosh(x)/sinh(x)` (`coth` for `abs(x) >= 22` is `+-1`) | not measured | |
| `asec`, `acsc`, `acot` | `acos(1/x)`, `asin(1/x)`, `atan(1/x)` (`x > 0`) or `atan(1/x) + pi` (`x < 0`, range `(0, pi)`) | not measured; PENDING CONVENTION MATH-VK-2 | |
| `asech`, `acsch`, `acoth` | `acosh(1/x)`, `asinh(1/x)`, `atanh(1/x)` | not measured | |

The "not measured" rows compose a measured function with one correctly rounded division; their bound is the inner bound plus the condition number of the composition times `0.5` ulp, and no tier is claimed for them. The principal-value ranges of `acot`, `asec` and `acsc` differ between texts (`acot` in `(0, pi)` versus `(-pi/2, pi/2]`); the table fixes `(0, pi)` for `acot` and `[0, pi]` / `[-pi/2, pi/2]` for `asec` / `acsc` until the owner confirms (PENDING CONVENTION MATH-VK-2). `atan2(y, x)` is `atan(y/x)` with the quadrant correction of C99 Annex F; it is not measured here (MATH-VK-6).

## 10.8 Evaluation order: Horner versus Estrin, and the FMA profile

- **Horner is normative.** Every polynomial of 10.5 is evaluated in Horner form, highest coefficient first, one `fma` per step, in the variable named in the table. The kernel entry of 10.14 records the scheme (`KernelScheme::HORNER`). Reason: Horner has the smallest evaluation rounding error for these coefficient magnitudes and a single, unambiguous operation order; the dependent chain of 9 `fma` (about `9 * 4 = 36` cycles) is **hidden by throughput** because a vector or array loop carries at least four independent registers (the loop interleaves independent groups; the interleaving changes timing, never a result).
- **Estrin is a registered alternative scheme, never an optimisation switch.** `KernelScheme::ESTRIN` evaluates `a_j = fma(c_{2j+1}, x, c_{2j})`, `b_j = fma(a_{2j+1}, x^2, a_{2j})`, `c_0 = fma(b_1, x^4, b_0)`, ... in the fixed tree stated in the kernel entry. **Horner and Estrin give different bits**: measured on the `exp` polynomial `Q` over 2 000 000 random `r`, `39.21 %` of the results differ and the largest difference is `2` ulp of `Q`; both are accurate (polynomial contribution to the relative error of `e^r`: Horner `0.141 * 2^-53`, Estrin `0.221 * 2^-53`, 20 000 points). A target must therefore use the scheme recorded for the kernel on **every** path (scalar, vector, every ISA); it may not use Estrin "because the target has more ports". Estrin is useful only as a different registered kernel (`exp_estrin`), accepted after the 10.12 sweeps, and as the scheme of `$fast_math` where results may differ.
- **Latency is not part of the value.** Measured on this host (TSC ticks, dependent chain including call, return and one loop `fma`): Horner `28.4`, Estrin `15.7`, loop-only baseline `5.7`, i.e. about `22.7` versus `10.0` ticks per evaluation; and the results are identical regardless of instruction scheduling: Horner 1-lane versus 4-lane `0` mismatches of 2 000 000, Estrin 1-lane versus 4-lane `0` mismatches of 2 000 000.
- **FMA profile.** The kernels are defined in the **FUSED** profile: each `fma` of 10.5 is one rounding, executed by `vfmadd*`/`fmla`, or on a target without FMA by the exact software `fma` (`vetra_horner_fma` / software routine of [`../../vetra/x86_64/5-std-math-mldl-advmath.md`](../../vetra/x86_64/5-std-math-mldl-advmath.md) snippet 8, never `mulsd` + `addsd`). The **SPLIT** profile replaces each `fma(a, b, c)` by a rounded multiply followed by a rounded add; it is a build-profile choice (the `$fp_contract` rule 6 of [`../systems/std-simd-library.md`](../systems/std-simd-library.md) Section 5.2 and the x86-64 numeric contract: never silent contraction) that is bit-identical across ISAs *within* the profile but gives different bits from FUSED and **has no accuracy contract** (not measured; PENDING CONVENTION MATH-VK-4). The trigonometric reduction constants of 10.4.3 are defined only for FUSED (`PIO2_1` has 53 bits, so `kd*PIO2_1` is exact only through `fma`).

## 10.9 Lane-count independence

**Rule.** For every kernel `K` and every input `x`, `K(x)` has the same bit pattern whether it is evaluated alone (scalar), as one lane of any vector width (128, 256, 512 bits, any SVE length), in any lane position, in a tail or in a full vector, on any ISA, and with any interleaving of independent evaluations. Corollaries: (a) element `i` of an array result never depends on the array length or alignment; (b) the tail of an array loop executes the same operation sequence (a masked vector or a scalar *twin*), never a different algorithm; (c) results do not depend on the thread that computes them.

**How the kernels guarantee it.** (1) Every step is a lane-wise IEEE-754 operation (`+ - * /`, `sqrt`, `fma`, `rint`), an integer operation on the bit pattern, or a bit select; there is no horizontal operation, no data-dependent loop count and no lane-dependent branch (special values are handled by masks computed per lane and applied by selects). (2) Values that two ISAs could produce differently are produced by a rule, not by an instruction: `kd = rint(t)` is "round to nearest even" (`vroundpd 8`, `vrndscalepd 0`, `frintn`, or the shift trick, all equal for `|t| < 2^51`), the `log` interval is `[3/4, 3/2)` (10.4.2), the scaling is "one correctly rounded multiplication of an exact value" (`vscalefpd` equals the two-multiplication form), `min`/`max` operand order keeps `NaN`. (3) No estimate instruction (10.11) and no reduction across lanes appears. (4) FTZ/DAZ are off; the x86 `MXCSR` is `0x1F80` and AArch64 `FPCR.FZ = 0`, `FPCR.FIZ = 0`, `FPCR.AH = 0`. (5) The scalar twin is the same sequence with `sd`/scalar forms (a mechanical rewrite, table in the x86-64 tables Section 5.11).

**Measured.** All counts are exact bit-pattern comparisons of 1.8 M to 2.2 M inputs per function including the special values: `exp` scalar versus 4-lane versus 8-lane AVX-512: `0` mismatches; `log` (AVX-512 using `vgetexppd`/`vgetmantpd`, the other two using the integer extraction): `0` mismatches; `sin` and `cos` scalar versus 4-lane versus 8-lane: `0` mismatches; `sin(-x) = -sin(x)` and `cos(-x) = cos(x)` bit for bit: `0` violations over every finite fast-range input tested.

## 10.10 Per-architecture instruction mapping

The table lists, for each operation of the kernels, an instruction that yields the *specified value*. "Rule" cells name the value, not only the instruction.

| Operation (value) | Scalar baseline (SSE2, x86-64-v1) | AVX2 + FMA | AVX-512F/DQ | AArch64 NEON (f64x2) | SVE / SVE2 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `fma(a,b,c)`, `-(a*b)+c` | exact software `fma` (never `mulsd`+`addsd`) | `vfmadd231pd`, `vfnmadd231pd`, `vfmadd213pd` | same | `fmla`, `fmls` (fused; accumulator is the destination) | `fmla`, `fmls`, `fmad` |
| `rint` to nearest even | `(t + SHIFT) - SHIFT` with `addsd`/`subsd` | `vroundpd` imm `8` or the shift trick | `vrndscalepd` imm `0` | `frintn` | `frintn z.d, p/m` |
| integer `k` from `kd` | `bits(t + SHIFT) - bits(SHIFT)` (`psubq`) | `vpsubq` | same, or `vcvtpd2qq` (DQ) | `fcvtns`/`fcvtzs v.2d` | `fcvtzs z.d` |
| `p * 2^k` | two `mulsd` with exponent-built powers | `vpsllq`/`vpaddq`/`vpsrlq` + two `vmulpd` | `vscalefpd` (one op) | `shl`/`add`/`sshr .2d` + two `fmul` | `fscale` |
| `log` reduction `(k, m)` in `[3/4, 3/2)` | `psubq`, `pand`, `psrlq`, xor/sub sign-extension | the same (no `vpsraq` in AVX2) | `vgetexppd` + `vgetmantpd` imm `3`, `k = getexp(x) - getexp(m)`; or `vpsraq` form | `sub`, `and`, `ushr`, `sshr` | `flogb` (SVE2) + integer form |
| compare / select | `cmppd` + `andpd`/`andnpd`/`orpd` | `vcmppd` + `vblendvpd` | `vcmppd k` + `vblendmpd {k}` | `fcmgt`/`fcmeq`/`fcmge` + `bsl`/`bit`/`bif` | `fcmgt p` + `sel` |
| clamp keeping `NaN` | `maxsd`/`minsd` with `x` as the **second** operand | `vmaxpd`/`vminpd` same rule | same | `fmax`/`fmin` (propagate `NaN`); never `fmaxnm`/`fminnm` | `fmax`/`fmin` (not `fmaxnm`) |
| `div`, `sqrt` (correctly rounded) | `divsd`, `sqrtsd` | `vdivpd`, `vsqrtpd` | same | `fdiv`, `fsqrt` | `fdiv`, `fsqrt` |
| sign / abs / copysign | `xorpd`, `andpd`, `orpd` | `vxorpd`, `vandpd` | `vpxorq`, `vpandq` | `fneg`, `fabs`, `eor`, `and` | `fneg`, `fabs`, `eor` |
| 64-bit arithmetic shift | none (xor/sub sign-extension) | none (same) | `vpsraq` | `sshr v.2d` | `asr z.d` |
| per-lane flag to scalar | `movmskpd` | `vmovmskpd` | `kmovw` after `vcmppd k` | `umaxv` / `fcmgt` + `addv` | `cntp`, `ptest` |
| reciprocal / rsqrt estimate | **not used** (10.11) | **not used** | **not used** | **not used** | **not used** |

Environment: x86-64 `MXCSR = 0x1F80`; AArch64 `FPCR.FZ = 0`, `FPCR.DN = 0` is allowed (NaN payloads are not part of the contract), `FPCR.AH = 0`. Vector width of the target (SSE2 2 lanes, AVX2 4, AVX-512 8, NEON 2, SVE 2 to 32) changes only throughput.

## 10.11 Estimates and `rsqrt`: the verified determinism rule

The hardware estimate instructions give only an **architectural error bound**, not an architectural value: `RSQRTPS`/`RCPPS` relative error `<= 1.5 * 2^-12`, `VRSQRT14PS`/`VRCP14PS` `<= 2^-14`, `FRSQRTE`/`FRECPE` about `2^-8`. The vendors implement different tables. Measured on this host (Intel Xeon Gold 6230R): over every float in `[1, 4)` (16 777 216 inputs), `RSQRTPS` and `VRSQRT14PS` return different bits for `16 198 400` inputs (`96.55 %`); the largest relative errors are `3.261e-4 = 2^-11.58` (`RSQRTPS`, inside the `1.5 * 2^-12` bound) and `6.000e-5 = 2^-14.02` (`VRSQRT14PS`); after one Newton step `y * (1.5 - 0.5 * x * y * y)` with `fma` the two still differ for `7 060 095` inputs (`42.08 %`). An AMD core and an AArch64 core were not available; the SDM text guarantees only the bound, so the same difference must be assumed there.

**Rule (replaces the cross-ISA bit-identity claim previously made for `rsqrtps` plus Newton steps).** (1) Strict `rsqrt(x)` is `1.0 / sqrt(x)`, two correctly rounded operations: bit-identical everywhere, `<= 1.5` ulp. (2) A result computed from an estimate instruction is bit-reproducible **only on one ISA and one microarchitecture family**; it belongs to the `_fast` tier (`rsqrt_fast`, `rsqrt_fast2`, `$fast_math`) and its documented accuracy is the bound after the stated Newton steps, which holds on every ISA because the Newton map `e -> 1.5 e^2` only needs the architectural bound. (3) `RSQRTPS` is a binary32 instruction: an f64 `rsqrt_fast*` must scale the argument into the binary32 normal range (or use `VRSQRT14PD`, AVX-512F) before and after, else `cvtpd2ps` overflows, flushes or denormalises. (4) If a bit-identical estimate-seeded form is wanted, the seed must be **software-defined integer arithmetic**; measured: seed `0x5FE6EB50C7B537A9 - (bits(x) >> 1)` followed by `y = y * fma(-0.5 * x * y, y, 1.5)` needs **four** steps for f64 (`3` steps leave `2.9e5 * 2^-53`) and then has error `2.215 * 2^-53` relative over 2 000 000 random doubles (about `2.2` ulp, not `<= 2`); it uses only integer subtract/shift and `fma`, so it is bit-identical on every ISA. It is slower than `sqrt` + `div` on current cores and is therefore not the default.

## 10.12 Test plan and measured results

1. **Reference values**: multiprecision references, at least 50 digits (the measured runs used 90). Cross-check the reference tool against an independent one on a sample before trusting it (here: `bc -l` at 420 digits, 252 values, worst relative difference `1.4e-82`).
2. **Exhaustive binary32 sweeps** wherever the domain is at most `2^32` inputs: `exp` over `[-104, 89]` (2 239 889 410 inputs: max `0.7791` ulp, histogram `<= 0.5`: 2 235 529 704, `<= 0.55`: 3 839 634, `<= 0.6`: 465 310, `<= 0.7`: 50 701, `<= 0.8`: 4 061, nothing above), `log` over all positive finite floats (max `0.9275` ulp at `x = 0x1.796f7ap+0`; `<= 0.5`: 2 125 237 396, `<= 0.55`: 11 279 716, `<= 0.6`: 1 534 959, `<= 0.7`: 967 765, `<= 0.8`: 73 423, `<= 0.9`: 1 772, `<= 1.0`: 8), `sin`/`cos` over `|x| < 2^17` (max `0.9597` ulp at `x = 0x1.98a18cp+16`; `<= 0.9`: 2 570 values, `<= 1.0`: 19). The f32 sets are emulated operation for operation (`fmaf`, `-ffp-contract=off`).
3. **Random binary64 sweeps** (xorshift64, fixed seeds, reproducible): per function at least 1.5 M samples drawn from the classes: uniform over the whole domain, uniform in `[-1, 1]`, log-uniform magnitudes, random bit patterns, subnormals, `1 +- 2^-k`, binade edges, **near multiples of `pi/2`** (every double within 4 steps of `k*RN(pi/2)`, `k <= 2^18`), near overflow/underflow thresholds. Required outputs: max ulp with its input, share of results not correctly rounded, count above 1 ulp (here `0` for all four).
4. **Special-value table** (10.3): every row on every width; `NaN`, `+-Inf`, `+-0`, subnormals, thresholds, `sin(-x) = -sin(x)` and `cos(-x) = cos(x)` bit for bit.
5. **Width and ISA identity**: bitwise comparison scalar versus 4-lane versus 8-lane over the whole sample set (10.9); on a second ISA, the SHA-256 of the output buffer per `--mcpu` level must be equal.
6. **Scheme equality**: Horner versus Estrin measured as in 10.8 (they are expected to differ; the test asserts that each scheme equals itself across widths).
7. **Reduction**: `(k mod 4, rh + rl)` against an exact reduction for `|x| < 2^19` near multiples of `pi/2` and, for the slow path, 3 000+ huge arguments (`2^-107` relative here).
8. **Derived functions**: 100 000 samples per function concentrated on the cancellation regions (small `|x|` for `sinh`, `tanh`, `asinh`, `atanh`; `x` near `1` for `acosh`; `|x|` near `1` for `atanh`, `asin`, `acos`; thresholds `22`, `709.78`, `710.4758600739439`).
9. **Reproducibility of the fits**: re-run the exchange algorithm from the published reduced function and interval; the rounded error must match the table to the printed digits.

## 10.13 Known-wrong forms (must not be used)

These forms appear in published "fast SIMD" kernels (an LLM-written compendium was audited for this specification); each row was **executed** and the measured damage is shown. The kernels of this section avoid every one of them.

| Wrong form | Measured defect | Corrected here by |
| :--- | :--- | :--- |
| f32 `exp`: clamp `x` to `[-88.376, 88.376]`, `2^n` from `(n + 127) << 23` | for `x <= -87.34` returns `0` although the true result is subnormal (`exp(-88) = 6.05e-39` returned `0`); for `88.376 < x <= 88.7228` returns `2.406e38` (true `3.33e38`, `38 %` off) and for larger `x` still `2.406e38` instead of `+Inf`; `1.26` ulp in the normal range | clamp beyond the thresholds and two-step scaling (10.6) |
| f32 `exp` in assembly: one `LN2` constant, polynomial of degree 5 through `vfmadd213ps`, `ln2` as `0.69314718056f` | `41.6` ulp (at `x = 75.9`) from the truncated polynomial and the single-constant reduction | two-constant reduction, degree-9/4 verified fit |
| `log` with the Taylor series `1/7 .. 1/2` presented as "minimax" over `[sqrt(2)/2, sqrt(2))` | `2659` ulp (`0.7071`); `log(0) = -88.03`, `log(-1) = -177.4`, `log(+Inf) = 88.72`, `log(NaN) = 89.13`, `log(1e-40) = -88.02` (true `-92.10`): no special-value or subnormal handling | Remez fit (10.5), masks (10.6), subnormal scaling |
| `log` in assembly: 2-term core `r - r*r/2`, and on AVX-512 `0.5 - r^4` | errors of order `1e-2` relative; the AVX-512 form is not a logarithm | 10.5 |
| `sin` kernel with `SIN_C2` unused, `cos` kernel with `COS_C1`/`COS_C2` unused (assembly) | `604` ulp and `5410` ulp at `abs(r) = pi/4` | full degree-5 tables |
| `cos(x) := sin(x + pi/2)` | `1.1e7` ulp near `x = pi/2` (the float addition destroys the zero) | increment the quadrant (`(k + 1) & 2`, 10.5) |
| `sin`/`cos` single float `PI_OVER_2` reduction, or three float constants without compensated remainder | `1.55` ulp over `abs(x) < 100` with three constants; worse with one | double-double remainder (10.4.3) |
| AVX-512 quadrant test `vptestmd k1, zmm, [127]` | tests seven bits instead of bit 0: lanes with `k = 2` swap incorrectly | test against `1` (bit 0) only |
| `tanh = (e^(2x) - 1)/(e^(2x) + 1)` | `NaN` for `x >= 44.4` (f32; `Inf/Inf`) and `1.79e4` ulp at `x = 1.7e-6` | `expm1` form with threshold `22` |
| `sinh = (e^x - e^-x)/2` | `9.9e5` ulp at `x = 4e-7`; overflows early (`cosh(89)` finite in f32, returned `Inf`) | `expm1` form and the half-argument tail (10.7) |
| `asinh = ln(abs(x) + sqrt(x^2 + 1))` | `4.5e5` ulp at `x = 1.2e-6`; `x^2` overflows for large `abs(x)` | `log1p` form and `log(2abs(x))` tail |
| `acosh = ln(x + sqrt(x-1) sqrt(x+1))` | `984` ulp at `x = 1.0000004` | `t = x - 1`, `log1p(t + sqrt(2t + t^2))` |
| `atanh = 0.5 ln((1+x)/(1-x))` | `5.2e5` ulp at `x = 1.1e-6` | `log1p(2x/(1-x))` form |
| `acos(x) = pi/2 - asin(x)` | catastrophic cancellation near `x = 1` | `2 atan(sqrt((1-x)/(1+x)))` |
| `asin(x) = atan(x/sqrt(1-x^2))` with `1 - x^2` | cancellation in `1 - x^2` | `sqrt((1-abs(x))(1+abs(x)))` |
| `acot(x) = pi/2 - atan(x)` presented as an identity valid for all `x` | range `(0, pi)` only; cancellation for large `x` | convention fixed in 10.7 (MATH-VK-2) |
| `atan` kernel `z + z^3(-0.3276 + 0.1593 z^2 - 0.0465 z^4)` | `3842` ulp (relative `2.3e-4`) on `[0, 1]` | argument reduction to `sqrt(2) - 1` and the degree-10 fit |
| `NEON` leaf routines that call each other with `bl` and return with `ret` without saving `x30` | the second `bl` overwrites the link register: the routine returns into itself | save/restore the link register in non-leaf routines |
| NEON `tst v6.4s, v2.4s, v6.4s` | not an AArch64 instruction (`cmtst`) | `cmtst` or `and` + `cmeq` |
| Gaussian `exp(-x^2)` with `min(abs(x), 9.4)` | for every `abs(x) >= 9.4` returns `4.22e-39` (subnormal) instead of `0` for `abs(x) > 10.2`; the claim "underflows to `0.0f` as soon as `x > 9.4`" is false (`exp(-88.36)` is subnormal) | clamp at the real threshold; split `x*x` into an exact high part and a remainder (the published masking trick is correct) |
| `erf` from Abramowitz and Stegun 7.1.26 labelled "full precision" | absolute error `1.5e-7` only; `2.1e4` ulp at `x = 1.8e-4` | verified kernel: [`std-numerics-library.md`](std-numerics-library.md) Section 19.3 (`erf` `1.19` ulp, `erfc` `2.69` ulp measured) |
| `lgamma` Stirling shifted by `+2` and `tgamma = exp(lgamma)` | absolute error `2.0e-5` at `x = 30`; `tgamma` inherits it times the magnitude (about 70 ulp at `x = 30`); no reflection for `x <= 0` although described | verified kernels: `std-numerics-library.md` 19.4 (`tgamma` `1.67` ulp: exact factors, no `exp(lgamma)`) and 19.5 (`lgamma`: six fits, Stirling from 12, reflection) |
| "one Newton step brings `rsqrtps` to full 24-bit accuracy" | one step reaches `2^-22` (`e -> 1.5 e^2` from `1.5 * 2^-12`), about two bits short of the binary32 `2^-24` | 10.11 |
| hardware estimates presented as cross-ISA reproducible | `RSQRTPS` and `VRSQRT14PS` differ in 96.55 % of inputs | 10.11 |

## 10.14 API surface, exports and PENDING CONVENTIONs

```vetra
$enum: KernelScheme : uint8 { HORNER = 0, ESTRIN = 1 }     # evaluation order recorded per kernel (10.8)
$enum: FmaProfile   : uint8 { FUSED = 0, SPLIT = 1 }       # SPLIT carries no accuracy contract (10.8)

$struct: KernelSpec {
    $str name;                  # "exp", "log", "sin", "cos", "atan", ...
    u8 degree;                  # of the reduced-function polynomial
    KernelScheme scheme;        # normative evaluation order
    FmaProfile profile;         # profile the accuracy figures were measured in
    $arr[u64] coef_bits;        # ascending powers; f64::from_bits
    f64 max_rel_err_fit;        # rounded-coefficient error of the fit (10.5)
    f64 max_ulp_measured;       # end-to-end, from the 10.12 sweep
}

# Lane-wise kernels over the explicit vector types of $std::simd (Section 2 there). The scalar f64/f32 forms of Section 2 are the one-lane case.
$fn:"exp_f64x2"(f64x2 x) -> f64x2;       $fn:"exp_f64x4"(f64x4 x) -> f64x4;       $fn:"exp_f64x8"(f64x8 x) -> f64x8;
$fn:"log_f64x2"(f64x2 x) -> f64x2;       $fn:"log_f64x4"(f64x4 x) -> f64x4;       $fn:"log_f64x8"(f64x8 x) -> f64x8;
$fn:"sincos_f64x4"(f64x4 x) -> (f64x4 sin, f64x4 cos, u8 slow_lanes);   # slow_lanes: bit i set = lane i needs Payne-Hanek (10.4.4)
$fn:"exp_f32x8"(f32x8 x) -> f32x8;       $fn:"log_f32x8"(f32x8 x) -> f32x8;       $fn:"sincos_f32x8"(f32x8 x) -> (f32x8 sin, f32x8 cos, u8 slow_lanes);
$fn:"kernel_spec"(&$str name, FmaProfile profile) -> Result[KernelSpec, MathError];   # ERR_MATH_PLAN_UNSUPPORTED when the name/profile pair is not registered

$export: {
    $enum: { KernelScheme, FmaProfile },
    $struct: { KernelSpec },
    $const: { EXP_Q_F64_BITS, LOG_L_F64_BITS, SIN_S_F64_BITS, COS_C_F64_BITS, ATAN_A_F64_BITS,
              EXP_Q_F32_BITS, LOG_L_F32_BITS, SIN_S_F32_BITS, COS_C_F32_BITS, ATAN_A_F32_BITS, TWO_OVER_PI_1216 },
    $fn: { exp_f64x2, exp_f64x4, exp_f64x8, log_f64x2, log_f64x4, log_f64x8, sincos_f64x4,
           exp_f32x8, log_f32x8, sincos_f32x8, kernel_spec }
}
```

| Id | PENDING CONVENTION | State |
| :--- | :--- | :--- |
| MATH-VK-1 | hexadecimal-float literal syntax and constant evaluation of `f64::from_bits` in `$const` arrays | tables use `u64`/`u32` bit patterns; confirm that `from_bits` is `$const`-evaluable |
| MATH-VK-2 | principal-value ranges of `acot`, `asec`, `acsc` and the reciprocal-function names | 10.7 fixes `acot` in `(0, pi)`, `asec` in `[0, pi]`, `acsc` in `[-pi/2, pi/2]`; needs owner confirmation |
| MATH-VK-3 | Payne–Hanek slow-path helper (`reduce_pio2_big`) | algorithm and 19-word table specified and verified in a model (10.4.4); no assembly or Vetra implementation, vector kernels only flag the lanes |
| MATH-VK-4 | SPLIT FMA profile accuracy | deterministic but not measured; no ulp claim; the trigonometric constants are FUSED-only |
| MATH-VK-5 | `atan` f32 coefficient set and the f64 `atan` as assembly | f32 set fitted (Remez, rounded error `2^-28.3`) but not swept; f64 `atan` measured only through the C implementation of the sequence |
| MATH-VK-6 | `log2`, `atan2`, `pow` kernels | design targets of 8.4 stand, no verified kernel here |
| MATH-VK-7 | generic lane-count signature (`Simd[T, N]`) | explicit widths used until the `$std::simd` generic type is defined (that spec marks it PENDING) |

## 10.15 Special functions, `<math.h>` parity and exact IEEE kernels

The kernels of this section are the building blocks of the special-function kernels of [`std-numerics-library.md`](std-numerics-library.md) Section 19, which are executed in snippet 14 of [`../../vetra/x86_64/5-std-math-mldl-advmath.md`](../../vetra/x86_64/5-std-math-mldl-advmath.md): `erfc`, `erf` and the negative-argument `lgamma` call the `exp` and `log` kernels of 10.4 to 10.6 through their 4-lane form (so their bits are the bits of 10.9), `tgamma` uses no `exp` or `log`, `sinpi`/`cospi` have their own exact reduction (`x - k/2`, no `pi` constant). Three facts follow for this section.

1. **Rounding mode.** The `exp` kernel's `(t + SHIFT) - SHIFT` rounding and every `fma`-compensated form assume `RN`; measured, `erfc` reaches `1.7e5` ulp when the rounding control is `Upward` (numerics 19.10). The 10.2 statement "the rounding mode is round-to-nearest-even" is therefore a **requirement on the caller or on the `$fenv` scope** (save, load `MXCSR = 0x1F80`, call, restore), not a property that survives a directed-rounding scope.
2. **Accuracy of dependents.** A function that composes a kernel of this section with a correctly rounded operation inherits the contract of 10.2 plus the condition of the composition: `erfc` `<= 3` ulp (`exp` `0.75` + table `<= 1.8` + one rounding), `lgamma` for `x < 0` `<= 4` ulp of `max(1, abs(result))`. The tables of numerics 19.3 and 19.5 are Chebyshev interpolants (near-minimax), not exchange-algorithm fits; their floors (`0.8` to `1.8` of `2^-53`) are rounding floors.
3. **The `<math.h>` parity table.** Every function of C23 7.12, the C++17 special functions and the `<fenv.h>` surface has a row (Vetra name, tier, special values, policy) in numerics Section 20; `log2`, `atan2`, `pow` remain design targets (MATH-VK-6). The exact operations `fma`, `frexp`, `ldexp`, `fmod`, `remainder`, `nextafter` are specified in numerics 20.4 and were compared bit for bit with glibc (`0` mismatches in 3 000 000 pairs each).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| pointers only | - | - | - | - | see [catalog index](std-advanced-math-library.md) |

# ADDENDUM (add-only): PYTHON `decimal` CONTEXT SURFACE

Decimal arithmetic context, rounding constants and signals not yet listed. Error type `MathError`; names below are added to the band at PENDING numbers.

## A.1 Rounding constants (variables)

`$enum: DecimalRounding { RoundCeiling, RoundDown, RoundFloor, RoundHalfDown, RoundHalfEven, RoundHalfUp, RoundUp, RoundZeroFiveUp }` (Python `ROUND_CEILING ROUND_DOWN ROUND_FLOOR ROUND_HALF_DOWN ROUND_HALF_EVEN ROUND_HALF_UP ROUND_UP ROUND_05UP`; the last is spelled `RoundZeroFiveUp` to avoid digits). Exported constants carry the Python names in upper snake form (`ROUND_HALF_EVEN`, ..., `ROUND_ZERO_FIVE_UP`).

Other variables: `MAX_PREC`, `MAX_EMAX`, `MIN_EMIN`, `MIN_ETINY` (`int64` limits), `HAVE_THREADS`, `HAVE_CONTEXTVAR` (`bool`, both true), and the preset contexts `DEFAULT_CONTEXT`, `BASIC_CONTEXT`, `EXTENDED_CONTEXT`.

## A.2 Signals (Python exception classes become flag/trap members)

`$enum: DecimalSignal { Clamped, InvalidOperation, DivisionByZero, Inexact, Rounded, Subnormal, Overflow, Underflow, FloatOperation }`; `DecimalException` is the common error supertype; `ERR_MATH_DEC_INVALID_OPERATION` (Python `InvalidOperation`, with condition subtypes `ConversionSyntax`, `DivisionImpossible`, `DivisionUndefined`, `InvalidContext`) is returned when the `InvalidOperation` trap is enabled, otherwise the result is NaN and the flag is set. Same rule for each signal: trap set gives `Err`, trap clear gives the IEEE special value plus a flag.

## A.3 Context functions and class

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `getcontext()` | `get_decimal_context() -> &DecimalContext` | per-task context (no thread-local global) |
| `setcontext(ctx)` | `set_decimal_context(DecimalContext ctx) -> void` | copies |
| `localcontext(ctx, **kw)` | `local_decimal_context(Option[&DecimalContext] ctx, DecimalContextOverrides kw) -> DecimalScope` | `$defer`-style scope guard restores the previous context on drop |
| `Context(prec, rounding, Emin, Emax, capitals, clamp, flags, traps)` | `$class: "DecimalContext" { $field: uint32 prec; $field: DecimalRounding rounding; $field: int64 emin; $field: int64 emax; $field: bool capitals; $field: bool clamp; $field: $set[DecimalSignal] flags; $field: $set[DecimalSignal] traps; }` | |
| `Context.copy()` `.clear_flags()` `.clear_traps()` `.create_decimal(num)` `.create_decimal_from_float(f)` `.Etiny()` `.Etop()` | `copy clear_flags clear_traps create_decimal create_decimal_from_float etiny etop` | |
| `Context.abs add compare compare_signal compare_total compare_total_mag copy_abs copy_decimal copy_negate copy_sign divide divide_int divmod exp fma is_canonical is_finite is_infinite is_nan is_normal is_qnan is_signed is_snan is_subnormal is_zero ln log10 logb logical_and logical_invert logical_or logical_xor max max_mag min min_mag minus multiply next_minus next_plus next_toward normalize number_class plus power quantize radix remainder remainder_near rotate same_quantum scaleb shift sqrt subtract to_eng_string to_integral to_integral_exact to_integral_value to_sci_string` | `$method` of the same snake name on `DecimalContext` (arguments converted through `create_decimal`); `log10` spelled `log_ten`, `logical_*` unchanged | one-to-one with the `Decimal` methods |

## A.4 `Decimal` class methods (for parity checking)

`Decimal(value, context)`: `adjusted as_integer_ratio as_tuple canonical compare compare_signal compare_total compare_total_mag conjugate copy_abs copy_negate copy_sign exp fma from_float from_number is_canonical is_finite is_infinite is_nan is_normal is_qnan is_signed is_snan is_subnormal is_zero ln log10 logb logical_and logical_invert logical_or logical_xor max max_mag min min_mag next_minus next_plus next_toward normalize number_class quantize radix real imag remainder_near rotate same_quantum scaleb shift sqrt to_eng_string to_integral to_integral_exact to_integral_value`, plus operators and `__format__`. Vetra spelling is the snake name (`log10` is `log_ten`; `real`/`imag` return `Decimal`). Decimal storage is a `uint128` coefficient or `$big` plus sign/exponent per the numerics `Rational` conventions; no floats required except `from_float`/`as_float` (float gate).

## A.5 Tests

Rounding table for each mode on `1.5, 2.5, -1.5, 2.51`; trap versus flag behavior for each signal; `local_decimal_context` restores previous precision after scope; `quantize`, `divmod`, `sqrt`, `ln`, `exp` known answers at precision 28; limits constants.


## Python `math.integer` (3.15) name checklist (add-only)

`math.integer` groups the exact integer functions that also exist in `math`: `isqrt`, `gcd`, `lcm`, `comb`, `perm`, `factorial`, with the same semantics (non-negative arguments for `isqrt`, `comb`, `perm`, `factorial`; `gcd`/`lcm` accept several arguments). Vetra maps all of them to the integer families already specified above: `isqrt`, `isqrt_exact`, `gcd`, `lcm`, `comb`, `perm`, `factorial`; the module path `math.integer` is the same facade (no second module is created). Errors: `ERR_MATH_DOMAIN` for negative arguments, `ERR_MATH_RANGE_OVERFLOW` when the result does not fit; arbitrary size results use the big integer rung (the `decimal` and `fraction` modules cover the exact arithmetic meanwhile).
