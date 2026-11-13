# ADVANCED MATHEMATICS STANDARD LIBRARY SPECIFICATION ($std::math)

- **NOTE**: This specification defines the complete architecture, elementary mathematical routines, matrix linear algebra (BLAS Levels 1-3), Fast Fourier Transform (FFT), and hardware acceleration bindings for `$std::math` (serving as the mathematical foundation for [`$std::graphics`](../graphics-flow/std-graphics-library.md) vectors, quaternions, curves, ray tracing, and physics animations, and paired with the 7-file [`$std::advmath`](std-advanced-math-library.md) package for limits, Auto-Diff/integration, area/volume mensuration, scalar/vector fields, ODE/PDE/SDE solvers, root finding, optimization, Taylor/Maclaurin series & summations, combinatorics & probability, the 5-file [`$std::linalg`](std-matrix-tensor-library.md) package for vector/matrix/tensor operations, Gauss–Jordan, eigenvalues, SVD, Moore–Penrose pseudoinverse & polynomials, [`$std::transforms`](std-transforms-library.md) for spectral/integral transforms, and [`$std::signals`](std-signals-library.md) for filters, sampling, convolutions, state-space localization, ADCs/DACs, and spectral analyzers).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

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
$fn:"rsqrt"(f64 x) -> f64;      # Fast inverse square root with Newton-Raphson refinement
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
    $fn:"inverse"() -> Result[Mat4x4, string];
    $fn:"determinant"() -> f32;
}

$fn:"gemm"(
    bool transA, bool transB,
    f64 alpha, &$arr[f64, [any, any]] A,
    &$arr[f64, [any, any]] B,
    f64 beta, &mut $arr[f64, [any, any]] C
) -> void;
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

$fn:"fft_1d"(&mut $arr[Complex64, [any]] signal, WindowFunction window) -> void;
$fn:"ifft_1d"(&mut $arr[Complex64, [any]] spectrum) -> void;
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

# 8. COMPLETE API REFERENCE ADDENDUM — ERRORS, INTEGER MATH, FLOAT UTILITIES & CROSS-LANGUAGE PARITY

This addendum completes the `$std::math` surface against C `<math.h>`/`<stdint.h>`, C++ `<cmath>`/`<numeric>`/`<bit>`, Python `math`, Rust `f64`/`i64` inherent methods and Java `java.lang.Math`/`StrictMath`. Transcendental extras (`asinh`, `erf`, `tgamma`, `hypot`, `fma`, `fpclassify`, …) live in [`$std::numerics::cmath`](std-numerics-library.md); everything below is the integer/utility layer that `$std::math` itself owns.

## 1. Error Model (`MathError`) & Domain Behaviour

Vetra never uses a global `errno`/`feclearexcept` side channel (C) or a thread-local `matherr` hook. Fallible operations return `Result<T, MathError>`; the infallible `f64` forms follow IEEE 754-2019 default exception handling (quiet NaN / ±Inf results, no trap).

```vetra
@error_band("E12000..E12019")
$enum: MathError {
    DomainError,          # e.g. sqrt_checked(-1.0), log_checked(0.0 or negative), acos_checked(|x|>1)
    PoleError,            # e.g. tan_checked at odd multiples of PI/2 within 1 ulp, 1/0 style singularities
    RangeOverflow,        # result magnitude exceeds the target type (checked_* integer ops, exp_checked)
    RangeUnderflow,       # result flushes to zero/subnormal when the strict form is requested
    InvalidArgument,      # NaN input to a strict function, zero modulus, negative count, empty range
    SingularMatrix,       # Mat4x4::inverse with |det| <= det_epsilon
    NonFiniteInput,       # NaN/Inf fed to fft_1d, gemm or normalize
    LengthMismatch,       # fft_1d length not a power of two when the radix-2 plan is forced
    InexactResult         # raised only by the *_exact family (e.g. isqrt_exact of a non-square)
}
```

| Function Form | Domain Violation Result | Rationale / Parity |
| :--- | :--- | :--- |
| `sin`, `cos`, `tan`, `sqrt`, `log`, `pow`, `atan2` (plain) | quiet `NaN` or `±Inf` per IEEE 754 (`sqrt(-1.0) = NaN`, `log(0.0) = -Inf`, `pow(0.0, -1.0) = +Inf`) | C `<math.h>`, C++ `<cmath>`, Rust `f64`, Java `Math`, Python `math` (Python raises `ValueError`; Vetra gives it via `*_checked`) |
| `sqrt_checked`, `log_checked`, `acos_checked`, `pow_checked` | `Err(MathError::DomainError / PoleError)` | Python `math.sqrt(-1)` → `ValueError`; Rust `checked_*` spirit |
| `checked_add/sub/mul/div/pow` (integers) | `Err(MathError::RangeOverflow)` or `Err(MathError::InvalidArgument)` on `/0` | Rust `checked_*`, Java `Math.addExact` (throws), C++ `__builtin_add_overflow` |
| `wrapping_*` / `saturating_*` | defined modular / clamped result, never an error | Rust `wrapping_*`/`saturating_*`, C unsigned wrap, Java `int` default wrap |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MathError` -> `@error_band("E12000..E12019")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 2. Integer Mathematics (`$std::math::int`)

```vetra
# Exact / checked / wrapping / saturating primitives (generic over every integer width i8..i128, u8..u128)
$fn:"checked_add"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_sub"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_mul"[I](I a, I b) -> Result[I, MathError];
$fn:"checked_div"[I](I a, I b) -> Result[I, MathError];   # /0 and MIN / -1 -> Err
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
$fn:"lcm"[I](I a, I b) -> Result[I, MathError];            # overflow -> RangeOverflow
$fn:"extended_gcd"[I](I a, I b) -> (I g, I x, I y);        # Bezout: a*x + b*y = g
$fn:"mod_pow"[I](I base, I exp, I modulus) -> Result[I, MathError];   # square-and-multiply, 128-bit intermediates
$fn:"mod_inverse"[I](I a, I modulus) -> Result[I, MathError];         # Err if gcd(a, m) != 1
$fn:"isqrt"[I](I n) -> I;                                  # floor(sqrt(n)), exact for all widths
$fn:"icbrt"[I](I n) -> I;
$fn:"ilog2"[I](I n) -> Result[u32, MathError];             # n == 0 -> InvalidArgument
$fn:"ilog10"[I](I n) -> Result[u32, MathError];
$fn:"factorial"(u32 n) -> Result[u128, MathError];         # n <= 34 for u128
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
| `isqrt` | `O(1)` for `<= 64` bit (hardware `sqrtsd` + one correction step), `O(log n)` Newton for `128` bit | Never goes through `f64` for the final answer, so no rounding error above `2^53` |
| `comb` / `perm` | `O(min(k, n-k))` | Multiplicative formula with interleaved division, intermediate stays exact |
| `is_prime` | `O(log^3 n)` | Deterministic for all `u64` |

## 3. Floating-Point Utilities (`$std::math::scalar` extensions)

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
$fn:"clamp"(f64 x, f64 lo, f64 hi) -> Result[f64, MathError];# lo > hi or NaN bound -> InvalidArgument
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
$fn:"dist"(&$arr[f64, [any]] p, &$arr[f64, [any]] q) -> Result[f64, MathError];  # Python math.dist, LengthMismatch on unequal rank
$fn:"hypot_n"(&$arr[f64, [any]] coords) -> f64;              # Python math.hypot(*coords), scaled to avoid overflow
```

**Edge-case table**

| Call | Result | Note |
| :--- | :--- | :--- |
| `signum(-0.0)` | `-1.0` | sign bit honoured (Rust), unlike Java `Math.signum` which returns `-0.0` |
| `clamp(NaN, 0.0, 1.0)` | `NaN` | NaN input is propagated; NaN bounds are rejected |
| `min(NaN, 2.0)` / `minimum(NaN, 2.0)` | `2.0` / `NaN` | choose by NaN policy; both are branch-free `vminsd` sequences |
| `lerp(a, b, 1.0)` | `b` exactly | the naive `a + t*(b-a)` is not exact; Vetra uses the `fma`-compensated form |
| `is_close(0.0, 1e-12)` | `false` | default `abs_tol = 0.0` as in Python; pass `abs_tol` when comparing against zero |
| `powi(0.0, 0)` | `1.0` | consistent with `pow` and C99 Annex F |
| `ldexp(1.0, 2000)` | `+Inf` | no trap; overflow flag is *not* observable (no `fenv`) |

> **Convention (`MATH-GAP-2`)**: Scope-local IEEE 754 rounding control uses `$fenv: ($round <- ...)` and `$std::numerics::fenv::RoundingGuard` as defined in [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md).

## 4. Numerical-Accuracy Contract & Platform Notes

| Function Class | Guaranteed Error | Notes |
| :--- | :-: | :--- |
| `sqrt`, `fma`, `mul_add`, `abs`, `copysign` | `0 ulp` (correctly rounded) | IEEE 754 requirement |
| `sin`, `cos`, `tan`, `exp`, `log`, `log2`, `atan2`, `pow` | `<= 1 ulp` over the full domain | Range reduction uses Payne–Hanek above `|x| > 2^20 * PI`, so huge arguments are still accurate |
| `rsqrt` | `<= 2^-52` relative after 2 Newton steps | the 1-step variant is `rsqrt_fast` with `<= 2^-22` relative |
| `sin_fast`, `cos_fast`, `exp_fast` (opt-in) | `<= 4 ulp` | permitted to use SIMD polynomial kernels only |

- **Determinism**: Results are bit-identical across x86-64 (AVX2/AVX-512), AArch64 (NEON/SVE2) and RISC-V (`V`) for the `<= 1 ulp` tier, because the portable kernels use only `+ - * / sqrt fma`. The `_fast` tier is allowed to differ per ISA.
- **Thread-safety**: Every free function in `$std::math` is pure, reentrant, allocation-free and `$sync`-safe. `fft_1d`, `gemm` and `Mat4x4::inverse` operate only on caller-owned buffers; two threads may call them concurrently provided that their `&mut` buffers do not alias (guaranteed by the borrow checker).
- **Memory ownership**: Inputs are borrowed (`&`), outputs written through `&mut`; no function retains a reference after returning. `fft_1d` plans are cached per-length in `$vmem.$tier0_cache` and freed when the process exits or `fft_plan_cache_clear()` is called.
- **Vectorisation**: `&$arr[f64, [any]]` overloads of `sin`/`cos`/`exp`/`log`/`sqrt` (`sin_arr`, `exp_arr`, …) process 8 lanes (AVX-512), 4 lanes (AVX2/NEON×2) per iteration and fall back to a scalar tail loop; length 0 is a no-op.

## 5. Worked Example — Safe Integer & Float Utilities

```vetra
at $env:$path::$default <- "std.math" get { "checked_mul", "gcd", "lcm", "is_close", "fsum", "isqrt", "MathError" }

$fn:"reduce_ratio"(i64 num, i64 den) -> Result[(i64, i64), MathError] {
    $var: i64 g <- gcd(num, den);
    if (g == 0) { $ret Err(MathError::InvalidArgument); }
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

## 6. Testing & Benchmark Guidance

```vetra
$test: "math_integer_and_float_utility_smoke" {
    assert_eq(gcd(48, 18), 6);
    assert_eq(isqrt(u64::MAX), 4294967295u64);
    assert_eq(checked_add(i32::MAX, 1), Err(MathError::RangeOverflow));
    assert_eq(rem_euclid(-7, 3).unwrap(), 2);
    assert_eq(mod_floor(-7, 3).unwrap(), 2);
    assert_true(is_close(0.1 + 0.2, 0.3, 1e-9, 0.0));
    assert_eq(fsum(&[0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]), 1.0);
    assert_eq(clamp(2.0, 0.0, 1.0).unwrap(), 1.0);
}
```

- **Property tests**: for random `a, b`, assert `a == div_euclid(a,b) * b + rem_euclid(a,b)`, `0 <= rem_euclid < |b|`, `gcd(a,b) * lcm(a,b) == |a*b|`, and `isqrt(n)^2 <= n < (isqrt(n)+1)^2`.
- **Accuracy tests**: compare against a 128-bit reference (`Float128Quad` from [`$std::advmath`](std-advanced-math-library.md)) on 10^7 log-uniform samples; the maximum observed error must not exceed the table in Section 4.
- **Benchmarks**: use `benchmark_fn` from [`$std::profiler`](../core/std-profiler-library.md) with `warmup: 100`, `iters: 1_000_000`; report ns/op and ulp-error side by side. Pin to one core and disable frequency scaling before comparing ISAs.
- **See also**: [`std-numerics-library.md`](std-numerics-library.md) (special functions, complex, random), [`std-linalg-vectors-matrices-library.md`](std-linalg-vectors-matrices-library.md) (general matrices), [`std-transforms-library.md`](std-transforms-library.md) (general FFT planners).

## 7. Extended `$export` Surface for Section 8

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
           powi, frexp, ldexp, modf, ulp, next_up, next_down, is_close, ulps_between, fsum, kahan_sum, prod, dist, hypot_n }
}
```
