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

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::math` targets high-throughput mathematical computing bound directly to the CPU cache and vector register file.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::math::scalar`** | IEEE 754-2019 floating-point operations (`sin`, `cos`, `sqrt`, `pow`, `log`) | Registers & L1 Cache |
| **`$std::math::matrix`** | Matrix operations, GEMM, LU, QR, Cholesky, SVD, eigenvalues | `$vmem.$tier0_cache` |
| **`$std::math::fft`** | Fast Fourier Transform (1D, 2D), Radix-2/4 butterfly, spectral windows | `$vmem.$tier0_cache` |
| **`$std::math::geometry`** | 3D Transformations, Quaternions, Euler angles, vector projections | Registers / L1 Cache |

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
$fn:"rsqrt"(f64 x) -> f64;      # 1/sqrt(x): hardware estimate + 3 Newton-Raphson steps (<= 2 ulp), see 8.4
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
| `mod_pow` | `O(log exp)` multiplications | Not constant-time. Use [`$std::crypto`](../crypto/std-crypto-math-rng-library.md) `CtBigUint` for secrets |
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
$fn:"rsqrt_fast"(f64 x) -> f64;                              # 1 Newton step, <= 2^-22 relative
$fn:"rsqrt_fast2"(f64 x) -> f64;                             # 2 Newton steps, <= 2^-44 relative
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
| `sin`, `cos`, `tan`, `exp`, `log`, `log2`, `atan2`, `pow` | `<= 1 ulp` over the full domain | Range reduction uses Payne–Hanek above `|x| > 2^20 * PI`, so huge arguments are still accurate |
| `rsqrt` | `<= 2` ulp (`~2^-52` relative) after **3** Newton steps from the 12-bit hardware estimate (`RSQRTPS`/`FRSQRTE`): each step maps relative error `e` to `~1.5 e^2`, so `1.5*2^-12 -> 2^-22 -> 2^-44 -> 2^-87` (below the f64 rounding floor) | `rsqrt_fast` (1 step) is `<= 2^-22` relative, `rsqrt_fast2` (2 steps) is `<= 2^-44`; the correctly rounded reference is `1.0 / sqrt(x)` (`<= 1.5` ulp, two roundings) |
| `sin_fast`, `cos_fast`, `exp_fast` (opt-in) | `<= 4 ulp` | permitted to use SIMD polynomial kernels only |

- **Determinism**: Results are bit-identical across x86-64 (AVX2/AVX-512), AArch64 (NEON/SVE2) and RISC-V (`V`) for the `<= 1 ulp` tier, because the portable kernels use only `+ - * / sqrt fma`. The `_fast` tier is allowed to differ per ISA.
- **Thread-safety**: Every free function in `$std::math` is pure, reentrant, allocation-free and `$sync`-safe. `fft_1d`, `gemm` and `Mat4x4::inverse` operate only on caller-owned buffers; two threads may call them concurrently provided that their `&mut` buffers do not alias (guaranteed by the borrow checker).
- **Memory ownership**: Inputs are borrowed (`&`), outputs written through `&mut`; no function retains a reference after returning. `fft_1d` plans are cached per-length in `$vmem.$tier0_cache` and freed when the process exits or `fft_plan_cache_clear()` is called.
- **Vectorisation**: `&$arr[f64, [any]]` overloads of `sin`/`cos`/`exp`/`log`/`sqrt` (`sin_arr`, `exp_arr`, …) process 8 lanes (AVX-512), 4 lanes (AVX2/NEON×2) per iteration and fall back to a scalar tail loop; length 0 is a no-op.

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
