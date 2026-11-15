# NUMERICS, RANDOM, COMPLEX, VALARRAY, RATIO & NUMBERS LIBRARY ($std::numerics)

- **NOTE**: This specification defines the complete Numerics & Special Math Standard Library (`$std::numerics`), covering `<cmath>` elementary/special math and FP classification, `<complex>` complex arithmetic, `<random>` PRNG engines and probability distributions, `<valarray>` vectorized value arrays and slices, `<ratio>` compile-time rational arithmetic, and `<numbers>` mathematical constants — complementing [`std-math-library.md`](std-math-library.md), [`containers-and-constants.md`](../../conventions/containers-and-constants.md), the 7-file [`$std::advmath`](std-advanced-math-library.md) package, and NIST SP 800-90A/B CSPRNGs + constant-time `CtBigUint` / finite-field math in [`$std::crypto::rng`](../crypto/std-crypto-math-rng-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: every error is the typed `$enum` [`NumericsError`](#14-error-model-numericserror-band-e12040e12059) (`@error_band("E12040..E12059")`, variants `ERR_NUMERICS_*`); the earlier bare variant names are retired. The receiver and `$class`/`$field` forms of this file are the dominant existing ones (owner has not chosen the final notation; gaps `R2-D4-01`, `R2-D4-02`). Execution classes are stated in section 10.

## Table of contents

1. Architecture & sub-namespace layout
2. Special math & IEEE-754 classification (`cmath`)
3. Complex arithmetic
4. Random engines & probability distributions
5. `valarray`, `ratio`, `numbers`
6. Formal state machine: PRNG seeding
7. Export declarations
8. Practical example
9. Complete API reference: error model (9.1), C++17 special functions (9.2), complex/random/valarray/ratio extensions (9.3), thread-safety & tests (9.4)
10. Execution model, tiers & numeric contracts
11. Floating-point environment, C23/C++23 `<cmath>` completion, complex semantics
12. Random number generation in depth
13. `valarray`, `ratio` and exact rationals in depth
14. Error model
15. Migration table
16. Golden tests & benchmarks
17. Cross-references

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Capabilities | Hardware / Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::numerics::cmath`** | `<cmath>` | Trig, hyperbolic, exp/log, `pow`/`cbrt`/`hypot`, `erf`/`gamma`, rounding, `fma`, IEEE-754 `fpclassify` | FPU / AVX-512 FMA / Libm |
| **`$std::numerics::complex`** | `<complex>` | `Complex[T]` mapped to native `cmplx-*`, `polar`, `proj`, `norm`, complex transcendentals | SIMD Paired Registers |
| **`$std::numerics::random`** | `<random>` | `MinStdRand0`, `MinStdRand`, `Mt19937`, `Mt19937_64`, `Xoshiro256StarStar`, `Pcg64`, `SplitMix64`, `Philox4x32_10`, `JavaRandom`, `RandomDevice`, all 20 `<random>` distributions plus 11 additional (section 12) | CPU `RDRAND`/`RDSEED` + L1 |
| **`$std::numerics::valarray`** | `<valarray>` | `ValArray[T]`, `Slice`, `GSlice`, `SliceArray`, `GSliceArray`, `MaskArray`, `IndirectArray` | `$vmem.$tier0_cache` (`SIME`) |
| **`$std::numerics::ratio`** | `<ratio>` | `Ratio[Num, Den]`, `ratio_add/sub/mul/div`, SI prefixes (`atto`..`exa`) | `$comptime` Zero-Overhead |
| **`$std::numerics::numbers`** | `<numbers>` | `e_v`, `log2e_v`, `log10e_v`, `pi_v`, `inv_pi_v`, `inv_sqrtpi_v`, `ln2_v`, `ln10_v`, `sqrt2_v`, `sqrt3_v`, `egamma_v`, `phi_v` | `.rodata` / Immediates |

---

# 2. SPECIAL MATH & IEEE-754 CLASSIFICATION (`$std::numerics::cmath` — `<cmath>`)

```vetra
$enum: FpCategory : uint8 {
    Zero      = 0,
    Subnormal = 1,
    Normal    = 2,
    Infinite  = 3,
    NaN       = 4
}

# Trigonometric & Inverse
$fn:"asin"(f64 x) -> f64;
$fn:"acos"(f64 x) -> f64;
$fn:"atan"(f64 x) -> f64;
$fn:"sinh"(f64 x) -> f64;
$fn:"cosh"(f64 x) -> f64;
$fn:"tanh"(f64 x) -> f64;
$fn:"asinh"(f64 x) -> f64;
$fn:"acosh"(f64 x) -> f64;
$fn:"atanh"(f64 x) -> f64;

# Exponential, Logarithmic & Power
$fn:"exp2"(f64 x) -> f64;
$fn:"expm1"(f64 x) -> f64;
$fn:"log10"(f64 x) -> f64;
$fn:"log1p"(f64 x) -> f64;
$fn:"cbrt"(f64 x) -> f64;
$fn:"hypot"(f64 x, f64 y) -> f64;
$fn:"hypot3"(f64 x, f64 y, f64 z) -> f64;

# Error, Gamma & FMA
$fn:"erf"(f64 x) -> f64;
$fn:"erfc"(f64 x) -> f64;
$fn:"tgamma"(f64 x) -> f64;
$fn:"lgamma"(f64 x) -> f64;
$fn:"fma"(f64 x, f64 y, f64 z) -> f64;

# Rounding, Remainder & Classification
$fn:"ceil"(f64 x) -> f64;
$fn:"floor"(f64 x) -> f64;
$fn:"trunc"(f64 x) -> f64;
$fn:"round"(f64 x) -> f64;
$fn:"fmod"(f64 x, f64 y) -> f64;
$fn:"remainder"(f64 x, f64 y) -> f64;
$fn:"copysign"(f64 mag, f64 sgn) -> f64;
$fn:"nextafter"(f64 from, f64 to) -> f64;
$fn:"fpclassify"(f64 x) -> FpCategory;
$fn:"isfinite"(f64 x) -> bool;
$fn:"isinf"(f64 x) -> bool;
$fn:"isnan"(f64 x) -> bool;
$fn:"signbit"(f64 x) -> bool;
```

---

# 3. COMPLEX ARITHMETIC (`$std::numerics::complex` — `<complex>`)

Wraps native Vetra `cmplx-float32`, `cmplx-float64`, and `cmplx-float128` types with full standard C++ polar, norm, projection, and transcendental operations:

```vetra
$struct: Complex[T <- f64] {
    $field: T re;
    $field: T im;

    $fn:"new"(T r <- 0.0, T i <- 0.0) -> Complex[T];
    $fn:"polar"(T rho, T theta <- 0.0) -> Complex[T];
    $fn:"real"() -> T { $ret re; }
    $fn:"imag"() -> T { $ret im; }
    $fn:"abs"() -> T;
    $fn:"arg"() -> T;
    $fn:"norm"() -> T;
    $fn:"conj"() -> Complex[T];
    $fn:"proj"() -> Complex[T];
}

$fn:"csqrt"[T](Complex[T] z) -> Complex[T];
$fn:"cexp"[T](Complex[T] z) -> Complex[T];
$fn:"clog"[T](Complex[T] z) -> Complex[T];
$fn:"cpow"[T](Complex[T] base, Complex[T] exp) -> Complex[T];
$fn:"csin"[T](Complex[T] z) -> Complex[T];
$fn:"ccos"[T](Complex[T] z) -> Complex[T];
```

---

# 4. RANDOM ENGINES & PROBABILITY DISTRIBUTIONS (`$std::numerics::random` — `<random>`)

```vetra
# 1. Non-deterministic Hardware Entropy & Seed Sequence
$class: "RandomDevice" {
    $fn:"new"(String token <- String::from_literal("rdseed")) -> RandomDevice;
    $fn:"next_u32"() -> u32;
    $fn:"entropy"() -> f64;
}

$class: "SeedSeq" {
    $field: Vector[u32] pool;
    $fn:"generate"(Span[u32] out_seeds) -> void;
}

# 2. Deterministic PRNG Engines
$class: "MinStdRand"        { $field: u32 state; $fn:"seed"(u32 s) -> void; $fn:"next"() -> u32; }   # multiplier 48271 (C++ minstd_rand); 16807 is MinStdRand0, section 12.1
$class: "Mt19937"           { $field: $arr[u32, 624] mt; $field: u32 idx; $fn:"seed"(u32 s) -> void; $fn:"next"() -> u32; $fn:"discard"(u64 z) -> void; }
$class: "Mt19937_64"        { $field: $arr[u64, 312] mt; $field: u32 idx; $fn:"seed"(u64 s) -> void; $fn:"next"() -> u64; $fn:"discard"(u64 z) -> void; }
$class: "Xoshiro256StarStar"{ $field: $arr[u64, 4] s; $fn:"seed"(u64 s0) -> void; $fn:"next"() -> u64; $fn:"jump"() -> void; }
$class: "Pcg64"             { $field: uint128 state; $field: uint128 inc; $fn:"seed"(uint128 initstate, uint128 initseq) -> void; $fn:"next"() -> u64; }

# 3. Statistical Distributions
$class: "UniformIntDist"[IntT <- i64]   { $field: IntT a; $field: IntT b; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "UniformRealDist"[FltT <- f64]  { $field: FltT a; $field: FltT b; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "BernoulliDist"                 { $field: f64 p; $fn:"sample"[Gen](&mut Gen g) -> bool; }
$class: "BinomialDist"[IntT <- i64]     { $field: IntT t; $field: f64 p; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "PoissonDist"[IntT <- i64]      { $field: f64 mean; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "NormalDist"[FltT <- f64]       { $field: FltT mean; $field: FltT stddev; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "LogNormalDist"[FltT <- f64]    { $field: FltT m; $field: FltT s; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "ExponentialDist"[FltT <- f64]  { $field: FltT lambda; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "GammaDist"[FltT <- f64]        { $field: FltT alpha; $field: FltT beta; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "ChiSquaredDist"[FltT <- f64]   { $field: FltT n; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "CauchyDist"[FltT <- f64]       { $field: FltT a; $field: FltT b; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "DiscreteDist"[IntT <- u64]     { $field: Vector[f64] weights; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "PiecewiseConstantDist"[FltT <- f64] { $field: Vector[FltT] intervals; $field: Vector[FltT] densities; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
```

---

# 5. VECTORIZED VALUE ARRAYS, RATIONALS & MATHEMATICAL CONSTANTS

## 5.1 `<valarray>`: `ValArray[T]`, `Slice` & `GSlice`
```vetra
$struct: ValSlice {
    $field: u64 start;
    $field: u64 size;
    $field: u64 stride;
}

$struct: GSlice {
    $field: u64 start;
    $field: Vector[u64] sizes;
    $field: Vector[u64] strides;
}

$class: "ValArray"[T] {
    $field: $buf[T] data;

    $fn:"new"(u64 count <- 0) -> ValArray[T];
    $fn:"size"() -> u64;
    $fn:"sum"() -> T;
    $fn:"min"() -> T;
    $fn:"max"() -> T;
    $fn:"shift"(i64 count) -> ValArray[T];
    $fn:"cshift"(i64 count) -> ValArray[T];
    $fn:"apply"(Fn[T(T)] fn_ptr) -> ValArray[T];
    $fn:"slice"(ValSlice s) -> ValArray[T];
    $fn:"gslice"(GSlice gs) -> ValArray[T];
    $fn:"mask"(Span[bool] m) -> ValArray[T];
    $fn:"indirect"(Span[u64] idx) -> ValArray[T];
}
```

## 5.2 `<ratio>`: Compile-Time Rational Arithmetic & SI Prefixes
```vetra
$struct: Ratio[Num: i64, Den: i64] {
    $const: i64 num <- Num;
    $const: i64 den <- Den;
}

$type: atto  <- Ratio[1, 1_000_000_000_000_000_000];
$type: femto <- Ratio[1, 1_000_000_000_000_000];
$type: pico  <- Ratio[1, 1_000_000_000_000];
$type: nano  <- Ratio[1, 1_000_000_000];
$type: micro <- Ratio[1, 1_000_000];
$type: milli <- Ratio[1, 1_000];
$type: centi <- Ratio[1, 100];
$type: deci  <- Ratio[1, 10];
$type: deca  <- Ratio[10, 1];
$type: hecto <- Ratio[100, 1];
$type: kilo  <- Ratio[1_000, 1];
$type: mega  <- Ratio[1_000_000, 1];
$type: giga  <- Ratio[1_000_000_000, 1];
$type: tera  <- Ratio[1_000_000_000_000, 1];
$type: peta  <- Ratio[1_000_000_000_000_000, 1];
$type: exa   <- Ratio[1_000_000_000_000_000_000, 1];
```

## 5.3 `<numbers>`: Typed Compile-Time Mathematical Constants
```vetra
$const: f64 e_v          <- 2.71828182845904523536;
$const: f64 log2e_v      <- 1.44269504088896340736;
$const: f64 log10e_v     <- 0.43429448190325182765;
$const: f64 pi_v         <- 3.14159265358979323846;
$const: f64 tau_v        <- 6.28318530717958647692;
$const: f64 inv_pi_v     <- 0.31830988618379067154;
$const: f64 inv_sqrtpi_v <- 0.56418958354775628695;
$const: f64 ln2_v        <- 0.69314718055994530942;
$const: f64 ln10_v       <- 2.30258509299404568402;
$const: f64 sqrt2_v      <- 1.41421356237309504880;
$const: f64 sqrt3_v      <- 1.73205080756887729353;
$const: f64 inv_sqrt3_v  <- 0.57735026918962576451;
$const: f64 egamma_v     <- 0.57721566490153286061;
$const: f64 phi_v        <- 1.61803398874989484820;
```

---

# 6. FORMAL STATE MACHINE: PRNG ENTROPY SEEDING & DISTRIBUTION SAMPLING ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_rng_unseeded   { $id: 0; $name: "RNG_UNSEEDED"; }
$struct: $state_rng_hw_entropy { $id: 1; $name: "RNG_RDSEED_ENTROPY_COLLECTED"; }
$struct: $state_rng_seeded     { $id: 2; $name: "RNG_ENGINE_SEEDED"; $calls: uint64; }
$struct: $state_rng_sampling   { $id: 3; $name: "RNG_DISTRIBUTION_SAMPLING"; }
$struct: $state_rng_hw_fault   { $id: 4; $name: "RNG_ENTROPY_SOURCE_FAULT"; }
$struct: $state_rng_jumped     { $id: 5; $name: "RNG_STREAM_JUMPED_2POW128"; }

$stmac: ($name <- "prng_entropy_seeding_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rng_unseeded;

    $transition: ($from <- &$state_rng_unseeded, $to <- &$state_rng_hw_entropy, $guard <- (hw_entropy_ok == true)) {
        $current_state <- &$state_rng_hw_entropy;
    }
    $transition: ($from <- &$state_rng_hw_entropy, $to <- &$state_rng_seeded, $guard <- (state_initialized == true)) {
        $current_state <- &$state_rng_seeded;
    }
    $transition: ($from <- &$state_rng_seeded, $to <- &$state_rng_sampling, $guard <- (dist_invoked == true)) {
        $current_state <- &$state_rng_sampling;
    }
    $transition: ($from <- &$state_rng_sampling, $to <- &$state_rng_seeded, $guard <- (sample_returned == true)) {
        $current_state <- &$state_rng_seeded;
    }
    $transition: ($from <- &$state_rng_unseeded, $to <- &$state_rng_hw_fault, $guard <- (hw_entropy_ok == false)) {
        $current_state <- &$state_rng_hw_fault;
    }
    $transition: ($from <- &$state_rng_seeded, $to <- &$state_rng_jumped, $guard <- (parallel_jump_invoked == true)) {
        $current_state <- &$state_rng_jumped;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { e_v, log2e_v, log10e_v, pi_v, tau_v, inv_pi_v, inv_sqrtpi_v, ln2_v, ln10_v, sqrt2_v, sqrt3_v, inv_sqrt3_v, egamma_v, phi_v },
    $enum:  { FpCategory, FpRound, NumericsError },
    $struct: { Complex, ValSlice, GSlice, Ratio, FpFlags, Rational, $state_rng_unseeded, $state_rng_hw_entropy, $state_rng_seeded, $state_rng_sampling, $state_rng_hw_fault, $state_rng_jumped },
    $obj:   { RandomDevice, SeedSeq, MinStdRand, Mt19937, Mt19937_64, Xoshiro256StarStar, Pcg64, UniformIntDist, UniformRealDist, BernoulliDist, BinomialDist, PoissonDist, NormalDist, LogNormalDist, ExponentialDist, GammaDist, ChiSquaredDist, CauchyDist, DiscreteDist, PiecewiseConstantDist, ValArray, StudentTDist, FisherFDist, WeibullDist, ExtremeValueDist, GeometricDist, NegativeBinomialDist, PiecewiseLinearDist, Philox4x32_10, SplitMix64, MinStdRand0, JavaRandom, BetaDist, TriangularDist, ParetoDist, VonMisesDist, LaplaceDist, LogisticDist, ZipfDist, HypergeometricDist, MultinomialDist, DirichletDist, MultivariateNormalDist, FpEnv, ValArrayExt },
    $trait: { RandomEngine },
    $fn:    { asin, acos, atan, sinh, cosh, tanh, exp2, expm1, log10, log1p, cbrt, hypot, erf, erfc, tgamma, lgamma, fma, ceil, floor, trunc, round, fmod, remainder, copysign, nextafter, fpclassify, isfinite, isinf, isnan, signbit, csqrt, cexp, clog, cpow, csin, ccos, ctan, csinh, ccosh, ctanh, casin, cacos, catan, casinh, cacosh, catanh, clog10, cabs, carg, cproj, cexp_pi, cis, roots_of_unity, nearbyint, rint, lrint, lround, fdim, fmax, fmin, remquo, scalbn, ilogb, logb, isnormal, isunordered, hypot3, pown, powr, rootn, compoundn, exp10, exp2m1, exp10m1, log2p1, log10p1, sinpi, cospi, tanpi, asinpi, acospi, atanpi, atan2pi, roundeven, fromfp, ufromfp, nextup, nextdown, nexttoward, fmaximum, fminimum, fmaximum_num, fminimum_num, fmaximum_mag, fminimum_mag, totalorder, totalordermag, getpayload, setpayload, setpayloadsig, nan_with_tag, issignaling, issubnormal, iscanonical, llogb, fadd_narrow, fsub_narrow, fmul_narrow, fdiv_narrow, ffma_narrow, fsqrt_narrow, lerp, midpoint, lgamma_r, iseqsig, beta, riemann_zeta, expint, cyl_bessel_j, cyl_bessel_i, cyl_bessel_k, cyl_neumann, sph_bessel, sph_neumann, ellint_1, ellint_2, ellint_3, comp_ellint_1, comp_ellint_2, comp_ellint_3, legendre, assoc_legendre, sph_legendre, hermite, laguerre, assoc_laguerre, shuffle, sample_without_replacement, choice, choices, shuffle_partial, get_random_bits, random_bytes, unit_sphere_point },
    $stmac: { prng_entropy_seeding_fsm }
}
```

---

# 8. PRACTICAL PRNG & COMPLEX TRANSCENDENTAL EXAMPLE

```vetra
at $env:$path::$default <- "std.numerics" get { "Xoshiro256StarStar", "NormalDist", "Complex", "cexp", "pi_v" }

$fn:"simulate_gaussian_phasor"(u64 seed) -> Complex[f64] {
    $var: Xoshiro256StarStar rng;
    rng.seed(seed);
    $var: NormalDist[f64] gauss <- NormalDist[f64] { mean: 0.0, stddev: 1.0 };
    $var: f64 phase <- gauss.sample(&mut rng) * pi_v;
    $ret cexp(Complex[f64]::new(0.0, phase));
}
```

---

# 9. COMPLETE API REFERENCE, SPECIAL FUNCTIONS, ERROR MODEL & BENCHMARKS

This section completes `$std::numerics` against C `<cmath>`/`<fenv.h>`, C++17/20 `<cmath>` (mathematical special functions), `<complex>`, `<random>`, `<valarray>`, `<ratio>`, `<numbers>`, Python `cmath`/`random`, Rust `num`, and Java `StrictMath`/`Random`.

## 9.1 Error Model (`NumericsError`) & Edge Cases

```vetra
@error_band("E12040..E12059")
$enum: NumericsError : uint16 {
    ERR_NUMERICS_DOMAIN_ERROR = 12040,          # e.g. acosh(x < 1.0), atanh(|x| >= 1.0), beta(-1, 2)
    ERR_NUMERICS_POLE_ERROR = 12041,            # e.g. tgamma(0.0), tgamma(-n), atanh(+-1.0)
    ERR_NUMERICS_RANGE_OVERFLOW = 12042,        # e.g. tgamma(172.0), ratio_mul overflow
    ERR_NUMERICS_INVALID_PARAMETER = 12043,     # e.g. NormalDist(stddev <= 0), UniformIntDist(a > b), BinomialDist(p < 0 || p > 1)
    ERR_NUMERICS_ZERO_DENOMINATOR = 12044,      # Ratio[N, 0] or ratio_div by zero
    ERR_NUMERICS_EMPTY_WEIGHTS = 12045,         # DiscreteDist with empty or all-zero weights
    ERR_NUMERICS_LENGTH_MISMATCH = 12046,       # ValArray binary op / mask / indirect index length mismatch
    ERR_NUMERICS_ENTROPY_EXHAUSTED = 12047,     # RandomDevice hardware RDSEED/OS CSPRNG failure
    ERR_NUMERICS_RANGE_UNDERFLOW = 12048,       # checked forms whose non-zero result underflows
    ERR_NUMERICS_NOT_REPRESENTABLE = 12049,     # lrint/lround/fromfp/ilogb out of range, Rational::from_f64_exact(nan)
    ERR_NUMERICS_STATE_CORRUPT = 12050,         # engine restore with malformed state
    ERR_NUMERICS_INDEX_OUT_OF_BOUNDS = 12051,   # valarray slice past the end
    ERR_NUMERICS_UNSUPPORTED_ENV = 12052        # FpEnv::with_round on a target without the mode
}
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NumericsError` -> `@error_band("E12040..E12059")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 9.2 C++17 Special Functions & Remaining `<cmath>` Surface

```vetra
# Rounding, remainder & exponent manipulation
$fn:"nearbyint"(f64 x) -> f64;
$fn:"rint"(f64 x) -> f64;
$fn:"lrint"(f64 x) -> Result[i64, NumericsError];
$fn:"lround"(f64 x) -> Result[i64, NumericsError];
$fn:"fdim"(f64 x, f64 y) -> f64;                          # max(x - y, 0.0)
$fn:"fmax"(f64 x, f64 y) -> f64;
$fn:"fmin"(f64 x, f64 y) -> f64;
$fn:"remquo"(f64 x, f64 y) -> (f64 rem, i32 quo);
$fn:"scalbn"(f64 x, i32 n) -> f64;
$fn:"ilogb"(f64 x) -> Result[i32, NumericsError];
$fn:"logb"(f64 x) -> f64;
$fn:"isnormal"(f64 x) -> bool;
$fn:"isunordered"(f64 x, f64 y) -> bool;

# C++17 Mathematical Special Functions (generic over f32 / f64)
$fn:"beta"[F](F x, F y) -> F;
$fn:"riemann_zeta"[F](F x) -> F;
$fn:"expint"[F](F x) -> F;
$fn:"cyl_bessel_j"[F](F nu, F x) -> F;
$fn:"cyl_bessel_i"[F](F nu, F x) -> F;
$fn:"cyl_bessel_k"[F](F nu, F x) -> F;
$fn:"cyl_neumann"[F](F nu, F x) -> F;
$fn:"sph_bessel"[F](u32 n, F x) -> F;
$fn:"sph_neumann"[F](u32 n, F x) -> F;
$fn:"ellint_1"[F](F k, F phi) -> F;
$fn:"ellint_2"[F](F k, F phi) -> F;
$fn:"ellint_3"[F](F k, F nu, F phi) -> F;
$fn:"comp_ellint_1"[F](F k) -> F;
$fn:"comp_ellint_2"[F](F k) -> F;
$fn:"comp_ellint_3"[F](F k, F nu) -> F;
$fn:"legendre"[F](u32 l, F x) -> F;
$fn:"assoc_legendre"[F](u32 l, u32 m, F x) -> F;
$fn:"sph_legendre"[F](u32 l, u32 m, F theta) -> F;
$fn:"hermite"[F](u32 n, F x) -> F;
$fn:"laguerre"[F](u32 n, F x) -> F;
$fn:"assoc_laguerre"[F](u32 n, u32 m, F x) -> F;
```

## 9.3 Complete `<complex>`, `<random>`, `<valarray>` & `<ratio>` Extensions

```vetra
# Remaining complex transcendentals (branch cuts match C99 Annex G / C++ <complex>)
$fn:"ctan"[T](Complex[T] z) -> Complex[T];
$fn:"csinh"[T](Complex[T] z) -> Complex[T];
$fn:"ccosh"[T](Complex[T] z) -> Complex[T];
$fn:"ctanh"[T](Complex[T] z) -> Complex[T];
$fn:"casin"[T](Complex[T] z) -> Complex[T];
$fn:"cacos"[T](Complex[T] z) -> Complex[T];
$fn:"catan"[T](Complex[T] z) -> Complex[T];
$fn:"casinh"[T](Complex[T] z) -> Complex[T];
$fn:"cacosh"[T](Complex[T] z) -> Complex[T];
$fn:"catanh"[T](Complex[T] z) -> Complex[T];
$fn:"clog10"[T](Complex[T] z) -> Complex[T];

# Counter-based parallel PRNG & additional C++ <random> distributions
$class: "Philox4x32_10" { $field: $arr[u32, 4] ctr; $field: $arr[u32, 2] key; $fn:"next_u32x4"() -> $arr[u32, 4]; $fn:"seek"(u128 offset) -> void; }
$class: "SplitMix64"    { $field: u64 state; $fn:"seed"(u64 s) -> void; $fn:"next"() -> u64; }
$class: "StudentTDist"[FltT <- f64]        { $field: FltT n; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "FisherFDist"[FltT <- f64]         { $field: FltT m; $field: FltT n; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "WeibullDist"[FltT <- f64]         { $field: FltT a; $field: FltT b; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "ExtremeValueDist"[FltT <- f64]    { $field: FltT a; $field: FltT b; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "GeometricDist"[IntT <- i64]       { $field: f64 p; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "NegativeBinomialDist"[IntT <- i64]{ $field: IntT k; $field: f64 p; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "PiecewiseLinearDist"[FltT <- f64] { $field: Vector[FltT] intervals; $field: Vector[FltT] densities; $fn:"sample"[Gen](&mut Gen g) -> FltT; }

# Python random-style sequence helpers
$fn:"shuffle"[T, Gen](&mut $arr[T, [any]] seq, &mut Gen rng) -> void;
$fn:"sample_without_replacement"[T, Gen](&$arr[T, [any]] pop, u64 k, &mut Gen rng) -> Result[Vector[T], NumericsError];

# Compile-time Ratio arithmetic ($comptime)
$fn:"$comptime ratio_add"[N1: i64, D1: i64, N2: i64, D2: i64]() -> (i64, i64);
$fn:"$comptime ratio_sub"[N1: i64, D1: i64, N2: i64, D2: i64]() -> (i64, i64);
$fn:"$comptime ratio_mul"[N1: i64, D1: i64, N2: i64, D2: i64]() -> (i64, i64);
$fn:"$comptime ratio_div"[N1: i64, D1: i64, N2: i64, D2: i64]() -> (i64, i64);
```

## 9.4 Thread-Safety, Memory Ownership, Performance & Testing

- **Thread-safety & RNG isolation**: All `cmath`, `complex`, `ratio`, and `numbers` functions are pure, reentrant, and `$sync`-safe. PRNG engines (`Mt19937`, `Xoshiro256StarStar`, `Pcg64`) are stateful and NOT shared without synchronization; for multi-threaded Monte Carlo, give each worker a jumped stream (`rng.jump()`, `2^128` period separation) or a `Philox4x32_10` counter keyed by `worker_id`.
- **Memory ownership**: `ValArray[T]` owns a contiguous `$buf[T]` in `$vmem.$tier0_cache` / `$tier2_dram` and frees it on `$drop`; `ValSlice` and `GSlice` are lightweight descriptors; `DiscreteDist` and `PiecewiseConstantDist` own their CDF tables.
- **Complexity & Performance**:
  - `Xoshiro256StarStar::next()`: `O(1)`, ~1.1 ns/op (unrolled SIMD batches reach < 0.3 ns/u64).
  - `NormalDist::sample()`: Ziggurat method (`O(1)` average, about 98.8% of draws on the fast path with 256 layers).
  - `ValArray` element-wise ops fuse into single-pass AVX-512 / NEON loops with zero temporary allocations when chained.
- **Warning**: `$std::numerics::random` PRNGs (`Mt19937`, `Xoshiro256StarStar`, `Pcg64`, `Philox4x32_10`) are **NOT cryptographically secure**. Use [`$std::crypto::rng`](../crypto/std-crypto-math-rng-library.md) for keys, nonces, or tokens.

```vetra
$test: "numerics_special_complex_and_rng_smoke" {
    assert_true(abs(cyl_bessel_j(0.0, 0.0) - 1.0) < 1e-12);
    assert_true(abs(erf(0.0)) < 1e-15);
    $var: Complex[f64] i_unit <- Complex[f64]::new(0.0, 1.0);
    $var: Complex[f64] euler <- cexp(Complex[f64]::new(0.0, pi_v));
    assert_true(abs(euler.real() + 1.0) < 1e-12);
    assert_true(abs(euler.imag()) < 1e-12);

    $var: Xoshiro256StarStar rng;
    rng.seed(42u64);
    $var: u64 a <- rng.next();
    rng.seed(42u64);
    assert_eq(a, rng.next());

    $var: $arr[i32, [4]] xs <- [1, 2, 3, 4];
    shuffle(&mut xs, &mut rng);
    assert_eq(xs.len(), 4);
}
```

---

# 10. EXECUTION MODEL, TIERS & NUMERIC CONTRACTS

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| `cmath` scalar functions, `complex`, `ratio`, `numbers`, engine `next()` / `seed()` / `jump()`, distribution `sample()`, `ValArray` element-wise ops on `<= 2^22` elements | COMPUTE (inline, allocation-free except `ValArray` results, no locks) | Never parks. Long `ValArray` loops insert a cooperative `$yield` every `2^14` element-steps. |
| `RandomDevice::next_u32` / `fill` | COMPUTE when the CPU `RDSEED` instruction succeeds (bounded retry loop, 10 attempts); falls back to the OS CSPRNG | The OS fallback is ASYNC: `next_u32_async`, `fill_async` return `$handle[Result[T, NumericsError]]`, completion through `$intr_cycle`. The synchronous `next_u32` is only legal in `$boot`/`$test` contexts and otherwise compiles to the `await` of the async form on the calling `$routine`; it never blocks an OS thread. |
| `ValArray` ops above `2^22` elements, bulk `fill_async` of engines and distributions | ASYNC | Return `$handle`; `$tier1_vram` buffers are filled by device kernels (Philox counter blocks). |
| SYNC-GATE | none | This library owns no top-half ISR, TLB commit, capability trap, ECC trap, zeroization or durability fence. (`RandomDevice` zeroizes its internal pool with the constant-time zeroization gate of the allocator, which is the allocator's gate.) |

**Memory.** Engine states are plain `$struct`s in the owner's frame (`Mt19937` 2 496 B, `Mt19937_64` 2 504 B, `Xoshiro256StarStar` 32 B, `Pcg64` 32 B, `SplitMix64` 8 B, `Philox4x32_10` 24 B). `DiscreteDist` owns an alias table (`2 n` words) in `$tier0_cache` up to 32 KiB and `$tier2_dram` above; `ValArray` owns its `$buf[T]` (64-byte aligned).

**Floating-point contract.**
- Unchecked functions follow C99 Annex F / IEEE 754-2019 default exception handling: invalid operation returns a quiet `nan`, pole returns `+-inf`, overflow returns `+-inf` (round-to-nearest), no trap. The `Result`-returning forms (`lrint`, `lround`, `ilogb`, `sample_without_replacement`, `Rational` operations) use `ERR_NUMERICS_*`.
- Accuracy targets (design targets verified by section 16): `exp2`, `log10`, `cbrt`, `hypot`, `erf`, `erfc` `<= 1 ulp`; `expm1` and `log1p` `<= 2 ulp` (the cancellation-safe kernels of [`std-math-library.md`](std-math-library.md) Section 10.7 measured `1.35` and `1.42` ulp, so the former `<= 1 ulp` target is withdrawn until a tighter kernel is registered); `sinh`, `cosh`, `asinh`, `atanh` `<= 2`, `tanh`, `acosh`, `atan` `<= 3`, `asin` `<= 4` ulp (same section; the Abramowitz and Stegun `erf` rational form is *not* a `<= 1 ulp` kernel: `1.5e-7` absolute only, see its Section 10.13); `tgamma`, `lgamma` `<= 4 ulp` (`lgamma` near its zeros `1` and `2` `<= 4 ulp` *absolute* `1e-15`); the C++17 special functions `<= 8 ulp` in the documented domains; complex `csqrt`, `cexp`, `clog`, `cpow` `<= 4 ulp` in each component away from branch cuts; `fma`, `fmod`, `remainder`, `copysign`, `nextafter`, rounding functions are **exact** (correctly rounded / error-free).
- Reproducibility: kernels are evaluated under `$fenv: ($round <- FE_TONEAREST)`; no FMA re-association crosses a kernel boundary, so results are bit-identical on x86-64 and ARM64 for a fixed compiler version. All PRNG engines are bit-exact integer algorithms and therefore identical on every platform and endianness; distributions built on `f64` arithmetic (`NormalDist`, `GammaDist`, ...) are reproducible under the same `$fenv` rule and use only correctly-rounded operations plus `exp`, `ln`, `sqrt`, `tan` of the library.

---

# 11. FLOATING-POINT ENVIRONMENT (`$std::numerics::fenv`), C23/C++23 `<cmath>` COMPLETION & COMPLEX SEMANTICS

## 11.1 `fenv`: scoped exception flags and rounding

C's global `fegetround`/`fesetround`/`feclearexcept` state is replaced by the scoped `$fenv: (...) { ... }` directive (rounding constants of [`containers-and-constants.md`](../../conventions/containers-and-constants.md) section 3.9). Flags are *read* through the typed API below; there is no process-global flag word.

```vetra
$enum: FpRound : uint8 { ToNearest = 0, Downward = 1, Upward = 2, TowardZero = 3 }

$struct: FpFlags {                       # FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW | FE_UNDERFLOW | FE_INEXACT
    bool invalid;  bool div_by_zero;  bool overflow;  bool underflow;  bool inexact;
    $mtd:"any"() -> bool;
    $mtd:"bits"() -> u8;        # bit0 invalid, bit1 div_by_zero, bit2 overflow, bit3 underflow, bit4 inexact
}

$cls: "FpEnv" {
    $static $method: "test_flags"() -> FpFlags;                                      # fetestexcept, flags raised in the current $fenv scope
    $static $method: "clear_flags"() -> void;                                        # feclearexcept(FE_ALL_EXCEPT)
    $static $method: "raise_flags"(FpFlags f) -> void;                               # feraiseexcept
    $static $method: "get_round"() -> FpRound;                                       # fegetround
    $static $method: "with_round"[R](FpRound mode, Fn[R()] body) -> R;               # scoped fesetround; restored on every exit path
    $static $method: "hold_exceptions"[R](Fn[R()] body) -> (R value, FpFlags raised); # feholdexcept + feupdateexcept in one call
    $static $method: "supports_round"(FpRound mode) -> bool;
}
```

`with_round` on a target without the mode returns the body result under `ToNearest` only when `supports_round` is `true`; otherwise it fails at compile time (`$fenv` constant) or with `ERR_NUMERICS_UNSUPPORTED_ENV` at run time. Subnormal flush modes (`FTZ`/`DAZ` on x86-64, `FZ` on ARM64) are **off** by default and cannot be set from this library (they change results of `cmath`); `$fenv: ($ftz <- on)` is a build-profile decision.

## 11.2 C23 / C++23 `<cmath>` surface not in section 2 or 9

```vetra
# Integer-power, root and pi-scaled families (C23 7.12)
$fn:"pown"(f64 x, i64 n) -> f64;                      # x^n, exact-integer exponent, pown(0,0) = 1
$fn:"powr"(f64 x, f64 y) -> f64;                      # exp(y ln x) for x >= 0; powr(0,0) = nan (differs from pow)
$fn:"rootn"(f64 x, i64 n) -> f64;                     # real n-th root, rootn(-8, 3) = -2; n = 0 -> nan
$fn:"compoundn"(f64 x, i64 n) -> f64;                 # (1 + x)^n (interest rate form), accurate for tiny x
$fn:"exp10"(f64 x) -> f64;
$fn:"exp2m1"(f64 x) -> f64;                           # 2^x - 1
$fn:"exp10m1"(f64 x) -> f64;
$fn:"log2p1"(f64 x) -> f64;                           # log2(1 + x)
$fn:"log10p1"(f64 x) -> f64;
$fn:"sinpi"(f64 x) -> f64;                            # sin(pi x), exact zeros at integers
$fn:"cospi"(f64 x) -> f64;                            # exact zeros at half-integers
$fn:"tanpi"(f64 x) -> f64;
$fn:"asinpi"(f64 x) -> f64;
$fn:"acospi"(f64 x) -> f64;
$fn:"atanpi"(f64 x) -> f64;
$fn:"atan2pi"(f64 y, f64 x) -> f64;
# Rounding to integer-valued floats and from-fp conversions
$fn:"roundeven"(f64 x) -> f64;                        # ties to even
$fn:"fromfp"(f64 x, i32 rounding, u32 width) -> Result[i64, NumericsError];     # ERR_NUMERICS_NOT_REPRESENTABLE when out of width
$fn:"ufromfp"(f64 x, i32 rounding, u32 width) -> Result[u64, NumericsError];
# Ordering and IEEE 754-2019 operations
$fn:"nextup"(f64 x) -> f64;
$fn:"nextdown"(f64 x) -> f64;
$fn:"nexttoward"(f64 from, f128 to) -> f64;
$fn:"fmaximum"(f64 x, f64 y) -> f64;                  # NaN if either is NaN; -0 < +0
$fn:"fminimum"(f64 x, f64 y) -> f64;
$fn:"fmaximum_num"(f64 x, f64 y) -> f64;              # NaN only if both NaN (== fmax)
$fn:"fminimum_num"(f64 x, f64 y) -> f64;
$fn:"fmaximum_mag"(f64 x, f64 y) -> f64;
$fn:"fminimum_mag"(f64 x, f64 y) -> f64;
$fn:"totalorder"(f64 x, f64 y) -> bool;               # IEEE totalOrder: -nan < -inf < ... < -0 < +0 < ... < +inf < +nan
$fn:"totalordermag"(f64 x, f64 y) -> bool;
$fn:"getpayload"(f64 x) -> f64;
$fn:"setpayload"(f64 payload) -> f64;                 # quiet nan with payload
$fn:"setpayloadsig"(f64 payload) -> f64;
$fn:"nan_with_tag"(&str tag) -> f64;                  # C nan("...")
$fn:"issignaling"(f64 x) -> bool;
$fn:"issubnormal"(f64 x) -> bool;
$fn:"iscanonical"(f64 x) -> bool;
$fn:"llogb"(f64 x) -> Result[i64, NumericsError];
# Narrowing arithmetic (C23 fadd, dsub, ...: one rounding for f128 -> f64 etc.)
$fn:"fadd_narrow"[Wide, Narrow](Wide x, Wide y) -> Narrow;
$fn:"fsub_narrow"[Wide, Narrow](Wide x, Wide y) -> Narrow;
$fn:"fmul_narrow"[Wide, Narrow](Wide x, Wide y) -> Narrow;
$fn:"fdiv_narrow"[Wide, Narrow](Wide x, Wide y) -> Narrow;
$fn:"ffma_narrow"[Wide, Narrow](Wide x, Wide y, Wide z) -> Narrow;
$fn:"fsqrt_narrow"[Wide, Narrow](Wide x) -> Narrow;
# C++20/23 helpers and the signed-gamma form
$fn:"lerp"(f64 a, f64 b, f64 t) -> f64;               # exact at t = 0, 1; monotonic; no overflow for finite a, b
$fn:"midpoint"(f64 a, f64 b) -> f64;                  # overflow-safe average, round-to-even
$fn:"lgamma_r"(f64 x) -> (f64 log_abs_gamma, i32 sign);
$fn:"iseqsig"(f64 x, f64 y) -> bool;                  # equality that raises FE_INVALID on NaN
```

Exact reference values enforced by the tests: `sinpi(1.0) == 0.0` (whereas `sin(pi_v) = 1.2246467991473532e-16`), `cospi(0.5) == 0.0`, `sinpi(0.5) == 1.0`; `remainder(5.0, 3.0) == -1.0` while `fmod(5.0, 3.0) == 2.0`; `roundeven(2.5) == 2.0`, `round(2.5) == 3.0`, `round(-2.5) == -3.0` (half away from zero); `rootn(-8.0, 3) == -2.0`; `pown(2.0, -2) == 0.25`; `expm1(1e-10) == 1.00000000005e-10`; `log1p(1e-10) == 9.9999999995e-11` (to the last bit); `lgamma_r(-0.5) == (1.265512123484645, -1)`; `tgamma(5.0) == 24.0`; `lerp(2.0, 6.0, 0.25) == 3.0`.

## 11.3 Complex semantics (C99 Annex G / C++ `<complex>`)

| Topic | Rule |
| :--- | :--- |
| Layout | `Complex[T]` is two contiguous `T` (`re`, `im`), identical to native `cmplx-float32/64/128` and to C `_Complex`/`std::complex` (so `$extern` calls pass it by value in the platform's complex convention) |
| `abs` | `hypot(re, im)`, no spurious overflow; `norm = re^2 + im^2` is *not* scaled (documented difference from `abs^2`) |
| Division | Baudin–Smith robust algorithm (scales by the larger of `|c|`, `|d|`); `(1+0i)/(0+0i) = (inf, nan)`; infinite/zero special cases follow Annex G |
| Multiplication | `(ac - bd, ad + bc)` with `fma`-based error-compensated products (`Kahan`), recovers `inf*inf` special cases per Annex G.5.1 |
| `csqrt` | principal root, `re >= 0`; `csqrt(-1 + 0i) = +i`, `csqrt(-1 - 0i) = -i` (sign of zero imaginary part selects the side of the cut) |
| `clog` | principal, `im in (-pi, pi]`; `clog(-1 + 0i) = (0, +pi)`, `clog(-1 - 0i) = (0, -pi)`; cut along the negative real axis |
| `casin`, `cacos`, `catan`, `casinh`, `cacosh`, `catanh` | cuts: `asin`/`acos` on the real axis outside `[-1, 1]`; `atan` on the imaginary axis outside `(-i, i)`; `asinh` on the imaginary axis outside `(-i, i)`; `acosh` on `(-inf, 1)`; `atanh` on the real axis outside `[-1, 1]`; continuity follows the sign of the zero part |
| `cpow(z, w)` | `exp(w clog(z))`, `cpow(0, w)`: `0` for `Re w > 0`, `nan` for `Re w < 0`; integer `w` uses repeated squaring (exact for small powers) |
| `cexp(iπ)` | `-1 + 1.2246467991473532e-16 i` (imaginary part is the rounding of `sin(pi_v)`; use `cexp_pi(x)` = `cospi + i sinpi` for exact zeros) |
| Not-a-number | `isnan(z) = isnan(re) \| isnan(im)`; `isinf(z)` true if either part infinite even when the other is `nan` |

```vetra
$fn:"cabs"[T](Complex[T] z) -> T;
$fn:"carg"[T](Complex[T] z) -> T;
$fn:"cproj"[T](Complex[T] z) -> Complex[T];            # any infinite part -> (inf, +-0)
$fn:"cexp_pi"[T](T x) -> Complex[T];                   # exp(i pi x), exact on multiples of 1/2
$fn:"cis"[T](T theta) -> Complex[T];                   # exp(i theta)
$fn:"csinc_ccsc"[T](Complex[T] z) -> Complex[T];
$fn:"roots_of_unity"[T](u32 n) -> $arr[Complex[T]];    # exp(2 pi i k / n), k = 0..n-1, exact for n | 8
```

---

# 12. RANDOM NUMBER GENERATION IN DEPTH

## 12.1 Engine specifications and known-answer vectors

| Engine | Algorithm (parameters) | State / period | Known answer (checked by the tests) |
| :--- | :--- | :--- | :--- |
| `MinStdRand0` | LCG `x <- 16807 x mod (2^31 - 1)` | 31 bit / `2^31 - 2` | seed `1`, 10000th output `1043618065` |
| `MinStdRand` | LCG `x <- 48271 x mod (2^31 - 1)` | 31 bit / `2^31 - 2` | seed `1`, 10000th output `399268537` |
| `Mt19937` | Matsumoto–Nishimura, `w = 32, n = 624, m = 397, r = 31`, `a = 0x9908B0DF`, tempering `(u, d) = (11, 0xFFFFFFFF), (s, b) = (7, 0x9D2C5680), (t, c) = (15, 0xEFC60000), l = 18`, seeding `x_i = 1812433253 (x_{i-1} xor (x_{i-1} >> 30)) + i` | 19937 bit / `2^19937 - 1` | default seed `5489`: first output `3499211612`, 10000th output `4123659995` |
| `Mt19937_64` | `w = 64, n = 312, m = 156, r = 31`, `a = 0xB5026F5AA96619E9`, tempering `(29, 0x5555555555555555), (17, 0x71D67FFFEDA60000), (37, 0xFFF7EEE000000000), 43`, seeding multiplier `6364136223846793005` | 19968 bit | seed `5489`: 10000th output `9981545732273789042` |
| `Xoshiro256StarStar` | `result = rotl(s1 * 5, 7) * 9`, `t = s1 << 17`, `s2 ^= s0; s3 ^= s1; s1 ^= s2; s0 ^= s3; s2 ^= t; s3 = rotl(s3, 45)`; seeded by four `SplitMix64` outputs (never all-zero state) | 256 bit / `2^256 - 1`; `jump()` advances `2^128`, `long_jump()` advances `2^192` (Blackman–Vigna jump polynomials) | passes BigCrush; up to `2^128` non-overlapping streams |
| `Pcg64` | PCG-XSL-RR 128/64: state `s <- s * M + inc` with `M = 0x2360ED051FC65DA44385DF649FCCF645`, output `rotr64(hi64(s) xor lo64(s), s >> 122)`; `inc` odd | 128 bit / `2^128`; `2^127` streams by `inc` | seeded per `Pcg64::seed(initstate, initseq)` |
| `SplitMix64` | `s += 0x9E3779B97F4A7C15; z = s; z = (z xor (z >> 30)) * 0xBF58476D1CE4E5B9; z = (z xor (z >> 27)) * 0x94D049BB133111EB; out = z xor (z >> 31)` | 64 bit / `2^64` | seed `0`: first output `0xE220A8397B1DCDAF` |
| `Philox4x32_10` | counter-based (Salmon et al.), 10 rounds, multipliers `0xD2511F53`, `0xCD9E8D57`, Weyl constants `0x9E3779B9`, `0xBB67AE85` | counter 128 bit, key 64 bit; random access via `seek` | counter `0`, key `0` -> `6627e8d5 e169c58d bc57ac4c 9b00dbd8`; counter and key all ones -> `408f276d 41c83b0e a20bc7c6 6d5451fd` |
| `JavaRandom` | 48-bit LCG `x <- (x * 0x5DEECE66D + 0xB) mod 2^48`, `seed ^ 0x5DEECE66D` initial scrambling | 48 bit | bit-compatible with `java.util.Random` for migrated simulations |

`discard(z)` costs `O(z)` for MT and the LCGs, `O(log z)` for `Pcg64` (LCG skip-ahead), `O(1)` for `Philox4x32_10::seek`. `state_bytes()` / `restore(&bytes)` serialise the exact state (`ERR_NUMERICS_STATE_CORRUPT` on a wrong length or an all-zero xoshiro state); this replaces `random.getstate/setstate`, C++ `operator<<`/`>>` on engines and Rust `serde` impls.

```vetra
$class: "MinStdRand0" { $field: u32 state; $fn:"seed"(u32 s) -> void; $fn:"next"() -> u32; $fn:"discard"(u64 z) -> void; }
$class: "JavaRandom"  { $field: u64 state; $fn:"seed"(i64 s) -> void; $fn:"next_i32"() -> i32; $fn:"next_bounded"(i32 bound) -> Result[i32, NumericsError]; $fn:"next_gaussian"() -> f64; }

$trait: "RandomEngine" {                                          # the Gen bound of every distribution
    $fn:"next_u64"() -> u64;
    $fn:"next_u32"() -> u32;
    $fn:"fill_bytes"(&mut $arr[u8, [any]] out) -> void;
    $fn:"state_bytes"() -> $arr[u8, [any]];
    $fn:"restore"(&$arr[u8, [any]] bytes) -> Result[void, NumericsError];
    $fn:"discard"(u64 z) -> void;
}

$class: "Philox4x32_10Ext" {
    $fn:"with_counter_key"($arr[u32, 4] ctr, $arr[u32, 2] key) -> Philox4x32_10;
}
```

`SeedSeq::spawn(n)` derives `n` independent child seed sequences (NumPy `SeedSequence.spawn`): each child hashes `(entropy, spawn_key ++ [i])` with the 32-bit hashmix of `std::seed_seq` (`multiplier 0x43b0d7e5`/`0x931e8875`), so streams are statistically independent without relying on `jump`. Per-routine generators are the rule: there is no shared global RNG and no `ThreadLocalRandom` (Java) or `thread_rng()` (Rust): each `$routine` receives an engine by value or `$move`, which keeps simulations reproducible under any scheduling.

## 12.2 Distribution algorithms, parameters and moments

| Distribution | Sampling algorithm | Parameters (invalid -> `ERR_NUMERICS_INVALID_PARAMETER`) | Mean / variance |
| :--- | :--- | :--- | :--- |
| `UniformIntDist[a, b]` | Lemire nearly-divisionless unbiased bounded integer (one 64x64->128 multiply, rejection only on the low word) | `a <= b` | `(a+b)/2`, `((b-a+1)^2 - 1)/12` |
| `UniformRealDist[a, b)` | `a + (b - a) * ((u64 >> 11) * 2^-53)`; result in `[a, b)` (never `b`, rounding guarded) | `a < b`, finite | `(a+b)/2`, `(b-a)^2/12` |
| `BernoulliDist(p)` | `u64 < floor(p * 2^64)` | `0 <= p <= 1` | `p`, `p(1-p)` |
| `BinomialDist(t, p)` | inversion for `t p < 10`, BTPE (Kachitvichyanukul-Schmeiser) otherwise | `t >= 0`, `0 <= p <= 1` | `t p`, `t p (1-p)` |
| `PoissonDist(mean)` | Knuth multiplication for `mean < 10`, PTRS transformed rejection (Hormann) otherwise | `mean > 0`, finite | `mean`, `mean` |
| `NormalDist(mean, sd)` | Ziggurat (Marsaglia-Tsang, 256 layers; the fast path accepts `~ 98.8 %` of draws), tail by Marsaglia's method | `sd > 0` | `mean`, `sd^2` |
| `LogNormalDist(m, s)` | `exp(Normal(m, s))` | `s > 0` | `exp(m + s^2/2)`, `(exp(s^2) - 1) exp(2m + s^2)` |
| `ExponentialDist(lambda)` | Ziggurat (256 layers), or `-ln(1 - U)/lambda` for the tail | `lambda > 0` | `1/lambda`, `1/lambda^2` |
| `GammaDist(alpha, beta)` | Marsaglia-Tsang (2000) squeeze for `alpha >= 1`; `Gamma(alpha) = Gamma(alpha+1) U^{1/alpha}` for `alpha < 1`; `beta` is the **scale** (as in C++) | `alpha > 0`, `beta > 0` | `alpha beta`, `alpha beta^2` |
| `ChiSquaredDist(n)` | `Gamma(n/2, 2)` | `n > 0` | `n`, `2n` |
| `StudentTDist(n)` | `Normal / sqrt(ChiSquared(n)/n)` | `n > 0` | `0` (`n > 1`), `n/(n-2)` (`n > 2`) |
| `FisherFDist(m, n)` | `(Chi(m)/m)/(Chi(n)/n)` | `m, n > 0` | `n/(n-2)` (`n > 2`) |
| `CauchyDist(a, b)` | `a + b tan(pi (U - 1/2))` | `b > 0` | undefined |
| `WeibullDist(a, b)` | `b (-ln(1 - U))^{1/a}` | `a, b > 0` | `b Gamma(1 + 1/a)` |
| `ExtremeValueDist(a, b)` | `a - b ln(-ln(1 - U))` (Gumbel, max) | `b > 0` | `a + b gamma_E` |
| `GeometricDist(p)` | `floor(ln(1 - U)/ln(1 - p))` (failures before first success) | `0 < p <= 1` | `(1-p)/p`, `(1-p)/p^2` |
| `NegativeBinomialDist(k, p)` | Gamma-Poisson mixture `Poisson(Gamma(k, (1-p)/p))` | `k > 0`, `0 < p <= 1` | `k(1-p)/p` |
| `DiscreteDist(weights)` | Walker/Vose alias table, `O(n)` build, `O(1)` sample | weights `>= 0`, finite, sum `> 0` (`ERR_NUMERICS_EMPTY_WEIGHTS`) | |
| `PiecewiseConstantDist`, `PiecewiseLinearDist` | inverse CDF by binary search over the cumulative table | strictly increasing `intervals`, `len(densities) = len(intervals)-1` (constant) or `len(intervals)` (linear) | |

All integer distributions return the type parameter `IntT` and reject a mean or `t` not representable in it (`ERR_NUMERICS_RANGE_OVERFLOW`).

## 12.3 Added distributions and Python/Rust/NumPy helper parity

```vetra
$class: "BetaDist"[FltT <- f64]        { $field: FltT alpha; $field: FltT beta; $fn:"sample"[Gen](&mut Gen g) -> FltT; }        # Gamma ratio / Cheng BB
$class: "TriangularDist"[FltT <- f64]  { $field: FltT low; $field: FltT high; $field: FltT mode; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "ParetoDist"[FltT <- f64]      { $field: FltT scale; $field: FltT shape; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "VonMisesDist"[FltT <- f64]    { $field: FltT mu; $field: FltT kappa; $fn:"sample"[Gen](&mut Gen g) -> FltT; }          # Best-Fisher
$class: "LaplaceDist"[FltT <- f64]     { $field: FltT mu; $field: FltT b; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "LogisticDist"[FltT <- f64]    { $field: FltT mu; $field: FltT s; $fn:"sample"[Gen](&mut Gen g) -> FltT; }
$class: "ZipfDist"[IntT <- u64]        { $field: u64 n; $field: f64 s; $fn:"sample"[Gen](&mut Gen g) -> IntT; }                  # rejection-inversion (Hormann-Derflinger)
$class: "HypergeometricDist"[IntT <- u64] { $field: u64 total; $field: u64 successes; $field: u64 draws; $fn:"sample"[Gen](&mut Gen g) -> IntT; }
$class: "MultinomialDist"              { $field: u64 n; $field: Vector[f64] p; $fn:"sample"[Gen](&mut Gen g) -> Vector[u64]; }   # conditional binomials
$class: "DirichletDist"                { $field: Vector[f64] alpha; $fn:"sample"[Gen](&mut Gen g) -> Vector[f64]; }              # normalised Gammas
$class: "MultivariateNormalDist"       { $field: Vector[f64] mean; $field: Mat[f64] cholesky_l; $fn:"sample"[Gen](&mut Gen g) -> Vector[f64]; }

$fn:"choice"[T, Gen](&$arr[T, [any]] pop, &mut Gen rng) -> Result[T, NumericsError];                                         # ERR_NUMERICS_EMPTY_WEIGHTS on empty
$fn:"choices"[T, Gen](&$arr[T, [any]] pop, u64 k, &mut Gen rng, Option[&$arr[f64, [any]]] weights <- None) -> Result[Vector[T], NumericsError];   # with replacement
$fn:"shuffle_partial"[T, Gen](&mut $arr[T, [any]] seq, u64 k, &mut Gen rng) -> void;                                         # Fisher-Yates first k
$fn:"get_random_bits"[Gen](u32 k, &mut Gen rng) -> Result[u128, NumericsError];                                              # k <= 128
$fn:"random_bytes"[Gen](u64 n, &mut Gen rng) -> Vector[u8];
$fn:"unit_sphere_point"[Gen](u32 dim, &mut Gen rng) -> Vector[f64];                                                           # normalised Gaussian vector
```

`shuffle` is Fisher–Yates (`i` from `n-1` down to `1`, `j = UniformInt[0, i]`), unbiased for any engine with a full-period `next_u64`; `sample_without_replacement` of `k` from `n` uses Floyd's algorithm for `k << n` (`O(k)` memory) and a partial Fisher–Yates for `k > n/2` (`ERR_NUMERICS_INVALID_PARAMETER` if `k > n`).

---

# 13. `valarray`, `ratio` AND EXACT RATIONALS IN DEPTH

## 13.1 `ValArray` semantics (C++ `<valarray>` exactly)

> **PENDING CONVENTION (R2-D4-02)**: function-valued parameters are spelled `Fn[R(Args)]` in the std docs; the conventions define the `$fn(Args) -> R` pointer type and `Fn(Args) -> R` trait, not the bracket spelling.

- `slice(start, size, stride)` selects `start + i * stride`, `i = 0..size-1`; `gslice(start, sizes, strides)` selects `start + sum_k i_k * strides[k]` with the **last** size varying fastest (row-major over the `sizes` vector). A selection reaching past the end returns `ERR_NUMERICS_INDEX_OUT_OF_BOUNDS`.
- `shift(n)` moves elements toward lower indices for `n > 0` (`[1,2,3,4].shift(1) = [2,3,4,0]`, vacated slots are `T::default`); `cshift(n)` rotates (`[1,2,3,4].cshift(1) = [2,3,4,1]`, negative `n` rotates right).
- Compound assignment through `SliceArray`/`GSliceArray`/`MaskArray`/`IndirectArray` writes into the parent (`a.slice(s) += 1`); the proxy is a borrow of the parent for its lifetime (the `$borrow_checker` rejects overlapping writable proxies).
- Binary operations require equal lengths (`ERR_NUMERICS_LENGTH_MISMATCH`); a scalar operand broadcasts. Expression templates are replaced by a fused-loop compiler pass: `a * b + c` is one pass without temporaries.
- Reductions: `sum`, `min`, `max`, `product`; `sum` uses the pairwise tree of section 10; `apply(Fn[T(T)])` is the typed replacement of the function-pointer form (gap `R2-D4-02`).

```vetra
$class: "ValArrayExt"[T] {
    $fn:"product"() -> T;
    $fn:"apply"(Fn[T(T)] f) -> ValArray[T];
    $fn:"resize"(u64 n, T fill <- 0) -> void;
    $fn:"swap_with"(&mut ValArray[T] other) -> void;
    $fn:"get_slice"(ValSlice s) -> Result[ValArray[T], NumericsError];
    $fn:"assign_slice"(ValSlice s, &ValArray[T] rhs) -> Result[void, NumericsError];
    $fn:"pow_elem"(&ValArray[T] exponent) -> Result[ValArray[T], NumericsError];
    $fn:"atan2_elem"(&ValArray[T] x) -> Result[ValArray[T], NumericsError];
    $fn:"to_vec"() -> Vector[T];
}
```

## 13.2 `Ratio` (compile time) and `Rational[I]` (run time)

`Ratio[N, D]` is reduced at compile time by `gcd`, the sign is carried by the numerator, `D == 0` is a compile error (`ERR_NUMERICS_ZERO_DENOMINATOR`), and `ratio_add/sub/mul/div` fail to compile on `i64` overflow of the *reduced* result (`ERR_NUMERICS_RANGE_OVERFLOW`; intermediate products use `i128`, so `ratio_mul(1/3_000_000_000, 3_000_000_000/1)` is exact). `ratio_equal`, `ratio_less` and friends compare by cross-multiplication in `i128`. The run-time counterpart (Python `fractions.Fraction`, Rust `num_rational::Ratio`) is below.

```vetra
$fn:"$comptime ratio_equal"[N1: i64, D1: i64, N2: i64, D2: i64]() -> bool;
$fn:"$comptime ratio_less"[N1: i64, D1: i64, N2: i64, D2: i64]() -> bool;

$struct: Rational[I <- i64] {                           # always in lowest terms, den > 0
    I num;  I den;
    $fn:"new"(I n, I d) -> Result[Rational[I], NumericsError];                    # d == 0 -> ERR_NUMERICS_ZERO_DENOMINATOR
    $fn:"from_f64_exact"(f64 x) -> Result[Rational[I], NumericsError];           # nan/inf or unrepresentable -> ERR_NUMERICS_NOT_REPRESENTABLE
    $fn:"to_f64"() -> f64;                                               # correctly rounded
    $fn:"add"(&Rational[I] o) -> Result[Rational[I], NumericsError];  # ERR_NUMERICS_RANGE_OVERFLOW on reduced overflow
    $fn:"sub"(&Rational[I] o) -> Result[Rational[I], NumericsError];
    $fn:"mul"(&Rational[I] o) -> Result[Rational[I], NumericsError];
    $fn:"div"(&Rational[I] o) -> Result[Rational[I], NumericsError];
    $fn:"floor"() -> I;
    $fn:"ceil"() -> I;
    $fn:"round_half_even"() -> I;
    $fn:"limit_denominator"(I max_den) -> Rational[I];                 # best approximation (continued fractions), Python Fraction.limit_denominator
    $fn:"cmp"(&Rational[I] o) -> i32;
}
```

`Rational` addition uses Knuth's gcd-based algorithm (`g = gcd(d1, d2)`, one reduction) to delay overflow. Exactness check: `Rational::new(1, 3)? + Rational::new(1, 6)? == Rational::new(1, 2)?` and `Rational::from_f64_exact(0.1)` is `3602879701896397 / 36028797018963968`. `limit_denominator` of `3.141592653589793` with `max_den = 1000` is `355/113`.

Arbitrary-precision `Decimal`/`BigInt`/`BigFloat` (Python `decimal`, Java `BigDecimal`) are out of scope here: integers wider than `128` bit are in [`std-crypto-math-rng-library.md`](../crypto/std-crypto-math-rng-library.md) (`CtBigUint`) and the big-number types of [`std-advanced-math-library.md`](std-advanced-math-library.md).

---

# 14. ERROR MODEL (`NumericsError`, band `E12040..E12059`)

The enum of section 9.1 is the single error type of this file. `E12040`-`E12047` keep their original numbers (the eight variants of the first draft, renamed to the `ERR_NUMERICS_*` spelling); `E12048`-`E12052` are new; `E12053`-`E12059` stay free.

| Code | Variant | Raised by |
| :--- | :--- | :--- |
| `E12040` | `ERR_NUMERICS_DOMAIN_ERROR` | `*_checked` forms outside the domain, `Rational::from_f64_exact(nan)` is `E12049` instead |
| `E12041` | `ERR_NUMERICS_POLE_ERROR` | `*_checked` forms at a pole (`tgamma(0)`, `atanh(1)`) |
| `E12042` | `ERR_NUMERICS_RANGE_OVERFLOW` | `ratio_*`/`Rational` overflow, integer-distribution mean out of `IntT` |
| `E12043` | `ERR_NUMERICS_INVALID_PARAMETER` | every distribution/engine parameter check, `sample_without_replacement` with `k > n` |
| `E12044` | `ERR_NUMERICS_ZERO_DENOMINATOR` | `Ratio[_, 0]`, `Rational::new(_, 0)`, division by a zero `Rational` |
| `E12045` | `ERR_NUMERICS_EMPTY_WEIGHTS` | `DiscreteDist` with empty/all-zero weights, `choice` of an empty population |
| `E12046` | `ERR_NUMERICS_LENGTH_MISMATCH` | `ValArray` binary ops, masks, indirect indices |
| `E12047` | `ERR_NUMERICS_ENTROPY_EXHAUSTED` | `RandomDevice` hardware and OS source both failed |
| `E12048` | `ERR_NUMERICS_RANGE_UNDERFLOW` | `*_checked` forms whose result is non-zero but subnormal/zero after underflow |
| `E12049` | `ERR_NUMERICS_NOT_REPRESENTABLE` | `lrint`, `lround`, `fromfp`, `ilogb`/`llogb` of `0`/`inf`/`nan`, `Rational::from_f64_exact` |
| `E12050` | `ERR_NUMERICS_STATE_CORRUPT` | `restore` with a malformed state |
| `E12051` | `ERR_NUMERICS_INDEX_OUT_OF_BOUNDS` | `ValArray` slices past the end |
| `E12052` | `ERR_NUMERICS_UNSUPPORTED_ENV` | `FpEnv::with_round` on a target without that mode |

---

# 15. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Vetra |
| :--- | :--- |
| C `<math.h>` (C23), `<fenv.h>` | sections 2, 9, 11 (`fenv` replaced by scoped `$fenv` + `FpEnv`) |
| C `rand`/`srand`/`RAND_MAX`, POSIX `random`, `drand48`, `rand_r` | N-A (`rand` has unspecified quality and global state): `MinStdRand0` reproduces `minstd`; `Pcg64`/`Xoshiro256StarStar` replace them; `JavaRandom` reproduces `java.util.Random`; `drand48` is `x <- 0x5DEECE66D x + 0xB mod 2^48` = `JavaRandom` core |
| C++ `<random>`: `std::mt19937`, `minstd_rand0`, `random_device`, `seed_seq`, `uniform_int_distribution`, ..., `discrete_distribution`, `piecewise_*` | section 4, 9.3, 12 (all 20 `<random>` distributions present; `ranlux`/`knuth_b`/`shuffle_order_engine` are N-A, obsolete engines) |
| C++ `<complex>`, `<valarray>`, `<ratio>`, `<numbers>`, `<cmath>` special functions | sections 3, 5, 9, 11, 13 |
| Java `Math`/`StrictMath` (`floorDiv`, `fma`, `ulp`, `IEEEremainder`, `scalb`, `nextUp`, `rint`, `cbrt`, `hypot`, `expm1`, `log1p`, `toIntExact`, `multiplyHigh`), `java.util.Random`, `SplittableRandom`, `ThreadLocalRandom` | sections 2, 9 and [`std-math-library.md`](std-math-library.md) (integer exact ops); `JavaRandom`; `SplittableRandom` = `SeedSeq::spawn`/`SplitMix64`; `ThreadLocalRandom` N-A |
| Python `math` (`fsum`, `isqrt`, `ulp`, `nextafter`, `frexp`, `ldexp`, `modf`, `remainder`, `fma`, `cbrt`, `exp2`, `sumprod`, `isclose`), `cmath` (`polar`, `rect`, `phase`, `isclose`, `cis`-like), `random`, `fractions`, `statistics.NormalDist` | [`std-math-library.md`](std-math-library.md), sections 2, 3, 12, 13 (`random.gauss` = `NormalDist`, `betavariate` = `BetaDist`, `vonmisesvariate` = `VonMisesDist`, `triangular` = `TriangularDist`, `paretovariate` = `ParetoDist`, `getrandbits` = `get_random_bits`, `randbytes` = `random_bytes`, `SystemRandom` = `RandomDevice`) |
| NumPy `random.Generator`, `SeedSequence`, `PCG64`, `Philox`, `SFC64`, `MT19937`; `numpy.random.default_rng().spawn` | `Pcg64`, `Philox4x32_10` (NumPy's `Philox` is the 4x64-10 variant: N-A, only 4x32-10 is specified), `Mt19937`, `SeedSeq::spawn`; `SFC64` N-A |
| Rust `num` (`Complex`, `Ratio`, `Float`), `rand`, `rand_distr`, `rand_pcg`, `rand_xoshiro`, `rand_chacha` | `Complex`, `Rational`/`Ratio`, section 2, 4, 12; ChaCha CSPRNG: [`std-crypto-math-rng-library.md`](../crypto/std-crypto-math-rng-library.md) |
| Boost.Math special functions (`tgamma`, `beta`, `erf_inv`, `ellint_*`, `zeta`, ...) / `boost::multiprecision` | section 9.2 and [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) section 3 (special functions); multiprecision N-A (see above) |

---

# 16. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "numerics_engine_known_answers" {
    $var: Mt19937 mt;
    mt.seed(5489u32);
    assert_eq(mt.next(), 3499211612u32);
    mt.discard(9998u64);
    assert_eq(mt.next(), 4123659995u32);                      # 10000th output (C++ [rand.predef] requirement)

    $var: Mt19937_64 mt64;
    mt64.seed(5489u64);
    mt64.discard(9999u64);
    assert_eq(mt64.next(), 9981545732273789042u64);

    $var: MinStdRand0 lcg0;  lcg0.seed(1u32);  lcg0.discard(9999u64);
    assert_eq(lcg0.next(), 1043618065u32);
    $var: MinStdRand lcg1;   lcg1.seed(1u32);  lcg1.discard(9999u64);
    assert_eq(lcg1.next(), 399268537u32);

    $var: SplitMix64 sm;  sm.seed(0u64);
    assert_eq(sm.next(), 0xE220A8397B1DCDAFu64);

    $var: Philox4x32_10 ph <- Philox4x32_10Ext::with_counter_key([0u32, 0u32, 0u32, 0u32], [0u32, 0u32]);
    assert_eq(ph.next_u32x4(), [0x6627e8d5u32, 0xe169c58du32, 0xbc57ac4cu32, 0x9b00dbd8u32]);
    $var: Philox4x32_10 ph1 <- Philox4x32_10Ext::with_counter_key([0xffffffffu32, 0xffffffffu32, 0xffffffffu32, 0xffffffffu32], [0xffffffffu32, 0xffffffffu32]);
    assert_eq(ph1.next_u32x4(), [0x408f276du32, 0x41c83b0eu32, 0xa20bc7c6u32, 0x6d5451fdu32]);
}

$test: "numerics_cmath_c23_and_complex_edges" {
    assert_eq(sinpi(1.0), 0.0);
    assert_eq(cospi(0.5), 0.0);
    assert_eq(remainder(5.0, 3.0), -1.0);
    assert_eq(fmod(5.0, 3.0), 2.0);
    assert_eq(roundeven(2.5), 2.0);
    assert_eq(round(-2.5), -3.0);
    assert_eq(rootn(-8.0, 3), -2.0);
    assert_eq(pown(2.0, -2), 0.25);
    assert_eq(expm1(1e-10), 1.00000000005e-10);
    assert_eq(tgamma(5.0), 24.0);
    $var: auto lg <- lgamma_r(-0.5);
    assert_true(abs(lg.log_abs_gamma - 1.265512123484645) < 1e-15);
    assert_eq(lg.sign, -1);
    assert_eq(totalorder(-0.0, 0.0), true);
    assert_eq(totalorder(nan, inf), false);

    $var: Complex[f64] c <- csqrt(Complex[f64]::new(-1.0, 0.0));
    assert_eq(c.imag(), 1.0);
    $var: Complex[f64] cn <- csqrt(Complex[f64]::new(-1.0, -0.0));
    assert_eq(cn.imag(), -1.0);
    assert_eq(clog(Complex[f64]::new(-1.0, 0.0)).imag(), pi_v);
    assert_eq(clog(Complex[f64]::new(-1.0, -0.0)).imag(), -pi_v);
    assert_eq(cexp_pi[f64](1.0).imag(), 0.0);
    $var: auto flags <- FpEnv::hold_exceptions(|| 1.0 / 0.0);
    assert_eq(flags.raised.div_by_zero, true);
}

$test: "numerics_rational_distributions_and_valarray" {
    assert_eq(Rational[i64]::new(1, 3).unwrap().add(&Rational[i64]::new(1, 6).unwrap()).unwrap(), Rational[i64]::new(1, 2).unwrap());
    $var: Rational[i64] r <- Rational[i64]::from_f64_exact(0.1).unwrap();
    assert_eq(r.num, 3602879701896397i64);
    assert_eq(r.den, 36028797018963968i64);
    assert_eq(Rational[i64]::from_f64_exact(3.141592653589793).unwrap().limit_denominator(1000i64), Rational[i64]::new(355, 113).unwrap());
    assert_eq(ValArray[i32]::from([1, 2, 3, 4]).shift(1).to_vec(), [2, 3, 4, 0]);
    assert_eq(ValArray[i32]::from([1, 2, 3, 4]).cshift(1).to_vec(), [2, 3, 4, 1]);

    $var: Xoshiro256StarStar rng;  rng.seed(42u64);
    $var: NormalDist[f64] nd <- NormalDist[f64] { mean: 2.0, stddev: 3.0 };
    $var: f64 s1 <- 0.0;  $var: f64 s2 <- 0.0;
    for ($var: u64 i in 0..1_000_000) { $var: f64 x <- nd.sample(&mut rng); s1 <- s1 + x; s2 <- s2 + x * x; }
    $var: f64 mean <- s1 / 1.0e6;
    $var: f64 var_ <- s2 / 1.0e6 - mean * mean;
    assert_true(abs(mean - 2.0) < 5.0 * 3.0 / 1000.0);          # five standard errors
    assert_true(abs(var_ - 9.0) < 0.15);
}

$bench: "mt19937_vs_xoshiro_vs_pcg64_u64"(iterations: 100, warmup: 10) {
    $var: Xoshiro256StarStar x;  x.seed(1u64);
    $var: Pcg64 p;               p.seed(1u128, 1u128);
    $var: u64 acc <- 0u64;
    for ($var: u64 i in 0..10_000_000) { acc <- acc ^ x.next() ^ p.next(); }
    black_box(acc);
}

$bench: "normal_ziggurat_100m"(iterations: 5, warmup: 1) {
    $var: Xoshiro256StarStar x;  x.seed(7u64);
    $var: NormalDist[f64] nd <- NormalDist[f64] { mean: 0.0, stddev: 1.0 };
    $var: f64 acc <- 0.0;
    for ($var: u64 i in 0..100_000_000) { acc <- acc + nd.sample(&mut x); }
    black_box(acc);
}
```

---

# 17. CROSS-REFERENCES

- Base math and integer math: [`std-math-library.md`](std-math-library.md) (elementary functions, `gcd`/`isqrt`/`ulp`/`fsum`); special functions of the `scipy.special` surface: [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md); package parent [`std-advanced-math-library.md`](std-advanced-math-library.md); probability objects: [`std-advmath-combinatorics-prob-library.md`](std-advmath-combinatorics-prob-library.md).
- Cryptographic randomness: [`std-crypto-math-rng-library.md`](../crypto/std-crypto-math-rng-library.md); statistical/ML sampling users: [`std-ml-library.md`](../ml-dl/std-ml-library.md).
- Conventions: [`containers-and-constants.md`](../../conventions/containers-and-constants.md) (section 3.8-3.9 constants and `$fenv`), [`directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) (`$fenv` directive), [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8, [`state-machines.md`](../../conventions/state-machines.md).

---

# 18. VERIFIED C `<math.h>` SEMANTICS, COMPILER LOWERING, `long double` FORMATS AND LIBM ACCURACY

This section adds measured facts about the C library surface that sections 2, 9 and 11 mirror. It changes no signature. Every row says how it was checked: **RUN** (a C program executed on the development host: glibc 2.43, x86-64, gcc 15.2.0, `-O0 -fno-builtin -frounding-math` so that the library, not the constant folder, answers), **DISASM** (clang 21.1.8 `-O2 -S` for `x86_64-linux-gnu`, `aarch64-linux-gnu`, `riscv64-linux-gnu`; assembled/inspected, foreign architectures never executed), **HEADER** (compiler predefined macros or `/usr/include`), **DOC** (standard text or vendor manual, not re-checked here). Rows that are `DOC` only are marked **UNVERIFIED**. The Vetra rules stay those of 8.1 and 11.1: no `errno`, no observable flag side channel outside `$fenv`; the C behaviour below is what an FFI binding or a conformance test of the `<math.h>` parity claims must expect.

## 18.1 Exceptions and `errno` of the C library (RUN, glibc 2.43, `math_errhandling == 3` = `MATH_ERRNO | MATH_ERREXCEPT`)

`INV` = FE_INVALID, `DIV` = FE_DIVBYZERO, `OVF` = FE_OVERFLOW, `UNF` = FE_UNDERFLOW, `INX` = FE_INEXACT. `errno` is `0` when the table says `-`.

| Call | Result | Flags | `errno` |
| :--- | :--- | :--- | :--- |
| `sqrt(-1)` / `sqrt(-0.0)` / `sqrt(+Inf)` | NaN / `-0` / `+Inf` | `INV` / none / none | `EDOM` / `-` / `-` |
| `log(+-0)`, `log2(0)`, `log1p(-1)` | `-Inf` | `DIV` | `ERANGE` |
| `log(-1)`, `log10(-1)`, `log1p(-2)` | NaN | `INV` | `EDOM` |
| `logb(0)` | `-Inf` | `DIV` | **`-`** (no `errno`) |
| `pow(+0, -1)`, `pow(-0, -3)`, `pow(-0, -2)` | `+Inf`, `-Inf`, `+Inf` | `DIV` | `ERANGE` |
| `pow(-1, 0.5)` | NaN | `INV` | `EDOM` |
| `pow(2, 1024)` / `pow(2, -1080)` | `+Inf` / `+0` | `OVF INX` / `UNF INX` | `ERANGE` |
| `pow(1, NaN)`, `pow(NaN, 0)`, `pow(+-Inf, 0)`, `pow(0, 0)` | `1` | none | `-` |
| `exp(1000)`, `exp2(1024)`, `expm1(1000)`, `sinh(1000)`, `cosh(1000)` | `+Inf` | `OVF INX` | `ERANGE` |
| `exp(-1000)` / `exp(-745.2)` | `+0` | `UNF INX` | `ERANGE` |
| `exp(-745.0)` (nonzero subnormal `4.94e-324`) | subnormal | `UNF INX` | **`-`** (no `errno`) |
| `exp(-Inf)`, `expm1(-Inf)` | `0`, `-1` | none | `-` |
| `sin/cos/tan(+-Inf)`, `asin(2)`, `acos(-2)`, `acosh(0.5)`, `atanh(2)` | NaN | `INV` | `EDOM` |
| `atanh(1)` | `+Inf` | `DIV` | `ERANGE` |
| `fmod(1, 0)`, `fmod(Inf, 1)`, `remainder(1, 0)` | NaN | `INV` | `EDOM` |
| `fmod(1, Inf)`, `fmod(-5, 3)`, `fmod(-0, 1)` | `1`, `-2`, `-0` | none | `-` |
| `ilogb(0)`, `ilogb(NaN)` / `ilogb(+Inf)` | `INT_MIN` (`FP_ILOGB0 == FP_ILOGBNAN == INT_MIN`) / `INT_MAX` | `INV` | `EDOM` |
| `scalbn(1, 1024)`, `ldexp(DBL_MAX, 1)`, `scalbln(1, 2^40)` | `+Inf` | `OVF INX` | `ERANGE` |
| `scalbn(1, -1075)`, `scalbn(3, INT_MIN)` / `scalbn(1, -1074)` | `+0` / `4.94e-324` | `UNF INX` / none | `ERANGE` / `-` |
| `nextafter(DBL_MAX, +Inf)` | `+Inf` | `OVF INX` | `ERANGE` |
| `nextafter(+-0, 1)` / `nextafter(DBL_MIN, 0)` | `+-4.94e-324` / subnormal | `UNF INX` | `-` / `ERANGE` |
| `lrint(1e30)`, `lrint(NaN)`, `lround(1e30)`, `llround(NaN)`, `lrint(9.3e18)` | `LLONG_MIN` (x86-64 `cvtsd2si` "integer indefinite") | `INV` | `-` |
| `lgamma(0)`, `lgamma(-1)` / `lgamma(+-Inf)` | `+Inf` | `DIV` / none | `ERANGE` / `-` |
| `tgamma(+0)` / `tgamma(-0)` | `+Inf` / `-Inf` | `DIV` | `ERANGE` |
| `tgamma(-1)`, `tgamma(-Inf)` | NaN | `INV` | `EDOM` |
| `tgamma(171)` / `tgamma(172)` | `7.257415615307999e306` / `+Inf` | `INX` / `OVF INX` | `-` / `ERANGE` |
| `erfc(27.3)`, `erfc(30)` | `+0` | `UNF INX` | `ERANGE` |
| `fma(Inf, 0, 1)` / `fma(Inf, 0, NaN)` | NaN | `INV` / **none** | `-` |
| `rint(2.5)`, `rint(3.5)`, `rint(-0.4)` | `2`, `4`, `-0` | `INX` | `-` |
| `nearbyint(2.5)`, `round`, `trunc`, `ceil`, `floor`, `roundeven` | integral value | **no `INX`** | `-` |
| `cbrt(-8)` | `-2` (exact) | `INX` (raised although exact) | `-` |

Facts the table implies and the Vetra checked forms must not copy blindly: (1) `errno` and the flags disagree in places (`logb(0)` sets `DIV` but not `errno`; a nonzero subnormal `exp` result sets `UNF` but not `errno`); (2) `fma(Inf, 0, NaN)` raising nothing is a glibc choice (C23 leaves it open); (3) the C `ilogb` sentinels (`INT_MIN`, `INT_MAX`) are what `ilogb`/`llogb` in 9.2 and 11.2 turn into `ERR_NUMERICS_NOT_REPRESENTABLE`; (4) `lrint`/`lround` out of range return `LLONG_MIN` on x86-64 (the instruction's indefinite value), whereas AArch64 `fcvtzs`/`fcvtas` saturate and map NaN to 0 (**DOC**, UNVERIFIED here); a binding that wants one behaviour must test the range first, as 9.2's `Result` return does. musl never sets `errno` (`math_errhandling == MATH_ERREXCEPT`), and Apple libm documents the same; MSVC's UCRT sets `errno` for some functions: **UNVERIFIED** (not run).

## 18.2 Special values, signed zero, NaN payload, quotient bits and rounding mode (RUN)

| Item | Checked result |
| :--- | :--- |
| `atan2(+0, -0)`, `atan2(-0, -0)`, `atan2(+0, +0)`, `atan2(Inf, Inf)` | `+pi`, `-pi`, `+0`, `pi/4` (no flag) |
| `hypot(Inf, NaN)`, `hypot(DBL_MAX, DBL_MAX)` | `+Inf` (no flag), `1.4142135623730951e308` (`INX`, no overflow: the scaled algorithm of a correct `hypot`) |
| `fmax(NaN, 1)`, `fmin(NaN, NaN)` | `1`, NaN |
| `fmin(-0, +0)`, `fmax(-0, +0)` | glibc library call returns **`+0`** for both, whereas gcc's constant folding of the same expression returned `-0`: C leaves the sign of a zero result of `fmin`/`fmax` unspecified; only C23 `fminimum_num`/`fmaximum_num` (11.2) order `-0 < +0`. A conformance test must not assert the sign |
| `round(0.5)`, `round(-0.5)`, `round(2.5)`, `round(0.49999999999999994)` | `1`, `-1`, `3`, `0` (the formula `floor(x + 0.5)` returns `1` for the last input: forbidden as a lowering of `round`) |
| `rint(2.5)`, `rint(3.5)`, `roundeven(2.5)` | `2`, `4`, `2` |
| `remquo(10, 3)`, `remquo(-10, 3)`, `remquo(7, 2)` | remainder `1` quo `3`; remainder `-1` quo `-3`; remainder `-1` quo `4` (7/2 = 3.5 ties to even 4, so `remquo` agrees with `remainder`, not with `fmod`) |
| `remquo(1e20, 3)` quotient | only the low bits are meaningful; the number of bits kept is implementation-defined (C requires at least 3): glibc runtime gave `5`, the compiler's folded value was `553997653` |
| `frexp(+Inf)`, `frexp(NaN)`, `frexp(0)` | returns `+Inf`/NaN/`0`, `*exp = 0` (C says unspecified for Inf/NaN); `frexp(1e-310)` normalises: `0.5752618...`, `exp = -1029` |
| `modf(+Inf)`, `modf(-0)`, `modf(-2.5)` | frac `+0` int `+Inf`; frac `-0` int `-0`; frac `-0.5` int `-2` |
| `logb(1e-310)`, `ilogb(1e-310)` | `-1030` (subnormals are normalised first) |
| `copysign(NaN, -1)`, `signbit(-NaN)` | sign bit honoured on NaN: `-NaN`, `1` |
| `nan("0x123")` | bits `0x7ff8000000000123` (payload kept); `sqrt(-1)` and `Inf - Inf` give `0xfff8000000000000` on x86-64 (default NaN has the sign bit set); AArch64's default NaN is positive `0x7ff8...`: **DOC**, UNVERIFIED here. NaN sign and payload are therefore never part of a bit-exact contract (matches 10.3) |
| `fpclassify` constants (glibc `<math.h>`) | `FP_NAN = 0`, `FP_INFINITE = 1`, `FP_ZERO = 2`, `FP_SUBNORMAL = 3`, `FP_NORMAL = 4`. `FpCategory` in section 2 numbers `Zero = 0 ... NaN = 4`: it is **not** the C numbering, so an FFI layer must map the values, never cast them |
| `fma(3, 0x1.5555555555555p-2, -1)` vs `3*0x1.5555555555555p-2 - 1` | `-5.551115123125783e-17` (single rounding) vs `0` (two roundings, `INX`) |
| `sin(M_PI)`, `cos(M_PI/2)`, `tan(M_PI/2)` | `1.2246467991473532e-16`, `6.123233995736766e-17`, `16331239353195370` (the argument is not pi/2: the case for `sinpi`/`cospi`, 11.2) |

**Dynamic rounding mode (RUN, `fesetround`)**: `rint(2.5)` / `rint(-2.5)` give `2 / -2` (nearest), `2 / -3` (downward), `3 / -2` (upward), `2 / -2` (toward zero); `nearbyint` and `lrint` follow the same table; `round(2.5) = 3` in every mode (it never reads the mode). Basic operations and glibc's `sqrt`, `exp` and `sin` also honour the mode: `1/3` upward is `0.33333333333333338`, `sqrt(2)` downward / upward `1.4142135623730949 / 1.4142135623730952`, `exp(1)` nearest / downward / upward `2.7182818284590451 / 2.718281828459045 / 2.7182818284590456`. Whether a given libm honours the mode for transcendental functions is **not** guaranteed by C; the Vetra kernels of `std-math-library.md` 10 fix `RN` (10.2) and therefore do not depend on it.

## 18.3 How a compiler lowers `<math.h>` calls (DISASM, clang 21.1.8 `-O2`, double precision)

`-fno-math-errno` is the Vetra-relevant setting (no `errno` side channel); the default C setting additionally keeps a call to the library for the error path. `imm` is the `roundsd`/`vrndscale` immediate.

| Call | x86-64 SSE2 baseline | x86-64 + SSE4.1 / AVX2+FMA | AArch64 | RISC-V `rv64gc` (and with `Zfa`) |
| :--- | :--- | :--- | :--- | :--- |
| `sqrt` | `sqrtsd`; with errno on: `xorpd`, `ucomisd`, `jb sqrt@PLT`, `sqrtsd` | `sqrtsd` / `vsqrtsd` | `fsqrt` (errno on: `fsqrt`, `fcmp`, `b.vs` to the library call) | `fsqrt.d` |
| `fma` | library call `fma` | `vfmadd213sd` (needs `-mfma`; SSE4.1 alone still calls `fma`) | `fmadd` | `fmadd.d` |
| `fabs` | `andps` with `0x7fff...` | `vandps` | `fabs` | `fabs.d` |
| `copysign` | `andps`, `andps`, `orps` | same | `movi`, `fneg`, `bif` | `fsgnj.d` |
| `floor`, `ceil`, `trunc` | call | `roundsd` imm `9`, `10`, `11` | `frintm`, `frintp`, `frintz` | inline: compare `abs(x)` with `2^52`, `fcvt.l.d` (`rdn`/`rup`/`rtz`), `fcvt.d.l`, `fsgnj.d`; `Zfa`: `fround.d ... rdn/rup/rtz` |
| `roundeven` (C23) | call | `roundsd` imm `8` | `frintn` | same inline form with `rne`; `Zfa`: `fround.d ... rne` |
| `rint` | call | `roundsd` imm `4` (current mode, may raise inexact) | `frintx` | inline with dynamic mode; `Zfa`: `froundnx.d` |
| `nearbyint` | call | `roundsd` imm `12` (current mode, no inexact) | `frinti` | call (`Zfa`: `fround.d`, dynamic mode) |
| `round` (half away from zero) | call | **no single instruction**: `andpd` sign, `orpd` the constant `0.5 - 1ulp`, `addsd`, `roundsd` imm `11` | `frinta` | inline with `rmm`; `Zfa`: `fround.d ... rmm` |
| `lrint` / `lround` | call / call | `cvtsd2si` (errno off) / call | `frintx` + `fcvtzs` (errno off) / `fcvtas` | `fcvt.l.d` (dynamic) / `fcvt.l.d ... rmm` |
| `fmin`, `fmax` | `minsd`/`maxsd` **plus** `cmpunordsd` and an `andpd/andnpd/orpd` fix-up | `minsd` + `cmpunordsd` + `blendvpd` (`vminsd` + `vcmpunordsd` + `vblendvpd`) | `fminnm`, `fmaxnm` | `fmin.d`, `fmax.d` |
| `isnan`, `signbit` | `ucomisd` + `setp`; `movmskpd` + `and` | same | `fcmp` + `cset vs`; `fmov` + `lsr` | `feq.d` + `xori`; `fmv.x.d` + `srli` |
| `isinf`, `isfinite` | integer compare of `abs(bits)` with `0x7ff0000000000000` | same | same idea | same idea |
| `fmod`, `ldexp`/`scalbn`, `exp`, ... | library call | library call | library call | library call |

`roundsd`/`vrndscale` immediate layout (SDM Vol. 2, confirmed by the emitted values): bits 1:0 choose nearest `0`, down `1`, up `2`, zero `3`; bit 2 selects "use `MXCSR.RC`" instead of bits 1:0; bit 3 suppresses the precision (inexact) exception. So `floor = 9`, `ceil = 10`, `trunc = 11`, `roundeven = 8`, `rint = 4`, `nearbyint = 12`. The values `0x01/0x02/0x03` (no bit 3) are legal but raise inexact, and `rint`/`nearbyint` are **not** "round to nearest even": they follow the dynamic mode (18.2).

Consequences recorded for the Vetra kernels and for `std-simd-library.md` Section 2 (`round_even`, `round_away`): `round_away` costs more than one instruction on x86-64 and RISC-V without `Zfa`; `fmin`/`fmax` (NaN-ignoring) are a short sequence on x86-64 and one instruction on AArch64 (`fminnm`) and RISC-V (`fmin.d`; RISC-V orders `-0 < +0` per the ISA manual, **DOC**), while the NaN-propagating `minimum`/`maximum` of 8.3 map to AArch64 `fmin`/`fmax` and to bare `minsd` only when the NaN case is handled by the operand order (10.10). `FRINTA` and `fcvtas` implement ties-away natively on AArch64; x86-64 has neither.

## 18.4 `long double` per ABI (HEADER: predefined macros of clang 21.1.8 and `sizeof`; DISASM for the lowering)

| Target (triple) | `sizeof(long double)` | `LDBL_MANT_DIG` | `LDBL_MAX_EXP` | Format | Arithmetic lowering |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `x86_64-linux-gnu`, `x86_64-apple-darwin`, `x86_64-w64-mingw32` | 16 | 64 | 16384 | x87 80-bit extended (explicit integer bit), padded to 16 | x87: `fldt`, `faddp`, `fmulp`, `fsqrt`, `fucompi`; `fma`/`floor` are calls (`fmal@PLT`, `floorl@PLT`) |
| `i686-linux-gnu` | 12 | 64 | 16384 | x87 80-bit, padded to 12 | x87 |
| `aarch64-linux-gnu`, `riscv64-linux-gnu`, `s390x-linux-gnu` | 16 | 113 | 16384 | IEEE binary128 | software: `__addtf3`, `__multf3`, `__lttf2`, `__trunctfdf2`; `sqrtl`, `fmal`, `floorl` are libm calls |
| `aarch64-apple-darwin`, `aarch64-pc-windows-msvc`, `x86_64-pc-windows-msvc` | 8 | 53 | 1024 | identical to `double` | the `double` instructions (`fadd`, `fsqrt`, `fmadd`, ...) |

Consequences for Vetra: `f128` of the numerics types (`cmplx-float128`, `nexttoward(f64, f128)`) is **binary128 everywhere** and is never "`long double`"; a C `long double` crossing the FFI boundary must be bound by target (x87 80-bit / binary128 / binary64) and never by `sizeof` alone (12 and 16 both occur for the 80-bit format); x87 values also carry an unused 6 or 8 padding bytes that must not enter hashes or comparisons. PowerPC double-double is outside this verification (**UNVERIFIED**).

## 18.5 Measured accuracy of glibc 2.43 `libm` on the development host (RUN)

Method: `1 500 000` random arguments per function, log-uniform over the stated interval (random sign where marked `+-`), reference = the `long double` function of the same libm (x87, 64 bits) for `double`, the `double` function for `float`; error in ulp of the exact-result binade. The figures are sampled maxima (lower bounds of the true maximum), not proofs.

| `double` function (interval) | max ulp | `double` function (interval) | max ulp |
| :--- | :-: | :--- | :-: |
| `exp` `[1e-3, 700]+-`, `exp2` | 0.506, 0.509 | `sinh` `[1e-6, 700]+-` | **1.732** |
| `expm1` `[1e-10, 700]+-` | 0.809 | `cosh` | 1.009 |
| `log` `[1e-300, 1e300]` / `log2` | 0.500 / 0.512 | `tanh` `[1e-6, 20]+-` | **2.131** |
| `log10` | **1.545** | `asinh`, `acosh`, `atanh` | 0.501, 0.500, 0.500 |
| `log1p` `[1e-12, 1e10]` | 0.801 | `cbrt` `[1e-300, 1e300]+-` | **3.205** |
| `sin`, `cos` `[1e-6, 1e5]+-` / `tan` | 0.515 / 0.550 | `erf` `[1e-6, 6]+-` / `erfc` `[1e-3, 26]` | 0.500 / 0.501 |
| `asin`, `acos`, `atan` | 0.513, 0.516, 0.516 | `tgamma` `[1e-3, 170]` / `lgamma` `[1e-3, 1e6]` | 0.501 / 0.500 |
| `pow` `x in [1e-3, 1e3]`, `y in [-30, 30]` | 0.506 | `hypot` / `atan2` | 0.533 / 0.519 |

`float` functions (`expf`, `exp2f`, `sinf`, `cosf`, `tanf`, `asinf`, `acosf`, `atanf`, `sinhf`, `coshf`, `tanhf`, `erff`, `erfcf`, `tgammaf`, `lgammaf`, `cbrtf`, `powf`): at most `0.56` ulp (`sinf`, `cosf`), `logf` `0.805`, `log2f` `0.730`, all others `<= 0.502`. glibc evaluates them in `double` and rounds, so they are nearly correctly rounded; this is **not** a property of other libms (musl, MSVC UCRT, Apple libm and the GPU `libdevice`/`MUFU` paths: accuracy classes **UNVERIFIED** here; the vendor documents list maximum ulp per function and must be read per version). Use: a differential test of a Vetra kernel against glibc must allow the Vetra contract of `std-math-library.md` 8.4 plus the glibc maximum of this table (for example `1 + 0.5` ulp for `exp`, `1 + 3.2` ulp for `cbrt` against its `<= 1 ulp` target); the four glibc outliers (`cbrt` `3.2`, `tanh` `2.1`, `sinh` `1.7`, `log10` `1.5`) are the functions where the host library is the less accurate side, so for them the reference should be a `long double` or multiple-precision evaluation, not glibc.

## 18.6 Corrections to the source material on `<cmath>` (RUN or DISASM unless stated)

The saved chat that motivated this section (CPU/GPU "silicon mapping" of `<cmath>`) contains the following errors; none is reproduced in the specification above.

| Claim in the source | Checked statement |
| :--- | :--- |
| `cbrt`: Kahan seed `0x2A5137A0 + I/3` plus **one** Halley step "boosts accuracy from 5 bits to all 24 bits (< 0.5 ULP)" | seed error `3.27e-2` (4.9 bits, RUN over `2 000 000` floats); after one Halley step `2.24e-5` (about 376 ulp); after two steps `2.3e-7` (about 4 ulp, not `< 0.5`): a float32 `cbrtf` needs the two steps plus a final correction step. The Halley form `y*((y^3 + 2x)/(2y^3 + x))` overflows (`2y^3 + x` exceeds `FLT_MAX`) from `x = 1.13e38` and loses accuracy for `x < 5.8e-39` (`y^3` underflows): both ends need range scaling. The constant `0x55555556` multiply-high is exact for all `i < 2^31` |
| `nextafter` as "integer add of 1 to the float bits" with one `vpaddd {k1}` | wrong for negative `x` (the step must move toward zero: subtract), for `+-0` (`bits - 1` of `+0` is NaN: result must be `+-4.94e-324` with the sign of the direction), for `NaN` and for `+Inf` (`bits + 1` is NaN), and ignores the direction when `y` is on the other side; also `nextafter` raises `UNF INX` for subnormal results and `OVF INX` at `DBL_MAX` (18.1). The correct kernel is sign-magnitude aware: `step = (x < y) == (x >= 0) ? +1 : -1` on `abs(bits)` with the zero and NaN cases handled first |
| `round(x)` = `vrndscaleps ..., 0x03` (also listed for ARM `frinta` correctly) | `0x03` is `trunc`; x86-64 has no ties-away rounding instruction (18.3) |
| `nearbyint`/`rint` = "round to nearest even" with `vrndscaleps 0x00`, ARM `frintn`/`frintx` | `rint`/`nearbyint` use the **current** rounding mode (imm `4` / `12`, ARM `frintx` / `frinti`); `frintn` and imm `8` are `roundeven` |
| `fmin`/`fmax` = `VMINPS`/`VMAXPS` "NaN-safe" | `minps/minsd` return the **second** operand when either is NaN or both are zero: they are not `fmin`; a NaN fix-up is required (18.3). The NVIDIA line "`min.NaN.f32` ... non-NaN propagating" contradicts itself: PTX `min.NaN` **propagates** NaN, the plain `min` ignores it (**DOC**, UNVERIFIED here) |
| `fmod` GPU kernel "exact" with `rcp.approx` and `mul.rz` quotient chunks | an approximate reciprocal can overshoot the quotient by one and drive the partial remainder negative or leave it `>= abs(y)` after the loop; an exact `fmod` is a shift-and-subtract on the integer significands (or an FMA loop with a correctly rounded quotient estimate): reasoned from the instruction semantics, **not run** |
| `cyl_bessel_i` `I0`: polynomial in `t = (x/3.75)^2` used up to `|x| = 7.5`, hex constants `0x40611EB8 ... 0x3B962FC9`, asymptotic branch a single `fma` | the Abramowitz and Stegun 9.8.1 polynomial is valid for `|x| <= 3.75` only (relative error `6.7e-9` at `3.75`, `4.98e-7` at `4`, `9.8e-3` at `7.5`); the listed hex constants decode to `3.51749992, 3.08968115, 1.20710683, 0.265887678, 0.0360799506, 0.00458333315` instead of `3.5156229, 3.0899424, 1.2067492, 0.2659732, 0.0360768, 0.0045813` (relative error of the result up to `2.4e-4` on `[0, 3.75]`); the one-term asymptotic form `0.39894229 + 0.05/x` has relative error `1.4e-3` at `x = 7.6` and `2.2e-5` at `50` (A&S 9.8.2 needs 9 terms in `3.75/x`: `<= 1.5e-8` at `3.75`, `3e-7` at `50`) |
| `erff` hex constants (A&S 7.1.26) | `a4`, `a3`, `a2` decode to `-1.45186841, 1.42135441, -0.284499973` but the comments (and the formula) are `-1.453152027, 1.421413741, -0.284496736`: error up to `9e-4` relative; `0x3EA7BA05` (`p`), `0x3F87DC22` (`a5`), `0x3E827907` (`a1`), the clamp `3.92` (`1 - erf(3.92) = 2.96e-8 < 2^-25`) are right |
| `comp_ellint_1` "4 AGM iterations achieve full accuracy" | relative error of `K(k)` after 4 iterations: `k = 0.9` `5.6e-16`, `0.99` `2.2e-10`, `0.9999` `3.4e-6`, `1 - 1e-7` `6.8e-4`, `1 - 1e-12` `1.9e-2`: the count must be adaptive (stop when `abs(a - g) <= eps * a`), and `k' = sqrt((1 - k)(1 + k))` replaces `sqrt(1 - k*k)` near 1. `K = pi / (2 AGM(1, k'))` itself is right |
| `digamma`: shift to `x >= 6`, then `ln x - 1/(2x) - z2*(1/12 - z2/120 + z2^2/252 - z2^3/240)`, `z2 = 1/x^2` | **correct**: relative error `<= 2.8e-10` at `x = 0.5, 1, 2, 5` (double evaluation); the listed code covers `x > 0` only, `x <= 0` needs the reflection `psi(1 - x) - pi / tan(pi x)` with poles at the non-positive integers, and the routine `call`s `avx512_logf16_kernel` without saving `zmm1` (calling convention not stated) |
| Hermite recurrence `H_(k+1) = 2x H_k - 2k H_(k-1)` in `vfmsub213ps` | **correct** (`H_2`, `H_3`, `H_4` match the closed forms); it is only valid for `n >= 2` as written |
| `hypot` scaling, `lerp` two-FMA form, `frexp`/`ilogb` bit manipulation, classification via `vfpclassps` imm `0x81`/`0x18` | consistent with 18.2 (checked by instruction semantics and the table above) |
| `MUFU.TANH (sm_80+)` | the PTX `tanh.approx.f32` instruction is documented from `sm_75`: **DOC**, UNVERIFIED here; the `MUFU.*` SASS opcode names are not verified (no NVIDIA toolchain on the host) |

**Test obligations derived** (for `$test` blocks of this file): the table values of 18.1 and 18.2 as known answers where Vetra defines the same value (not `errno`, not flags outside `$fenv`, not NaN payload/sign, not `fmin(-0, +0)` sign); `round(0.49999999999999994) == 0`; `rint(2.5) == 2` under `ToNearest`, `3` under `Upward`; `nextafter` on `{+0, -0, 1, -1, DBL_MAX, +Inf, NaN}` in both directions; `cbrt` over all float exponents including `>= 1.13e38` and subnormals; `comp_ellint_1(1 - 1e-7)` to `1e-12` relative.
