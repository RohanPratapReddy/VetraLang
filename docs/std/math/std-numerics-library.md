# NUMERICS, RANDOM, COMPLEX, VALARRAY, RATIO & NUMBERS LIBRARY ($std::numerics)

- **NOTE**: This specification defines the complete Numerics & Special Math Standard Library (`$std::numerics`), covering `<cmath>` elementary/special math and FP classification, `<complex>` complex arithmetic, `<random>` PRNG engines and probability distributions, `<valarray>` vectorized value arrays and slices, `<ratio>` compile-time rational arithmetic, and `<numbers>` mathematical constants — complementing [`std-math-library.md`](std-math-library.md), [`containers-and-constants.md`](../../conventions/containers-and-constants.md), the 7-file [`$std::advmath`](std-advanced-math-library.md) package, and NIST SP 800-90A/B CSPRNGs + constant-time `CtBigUint` / finite-field math in [`$std::crypto::rng`](../crypto/std-crypto-math-rng-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Capabilities | Hardware / Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::numerics::cmath`** | `<cmath>` | Trig, hyperbolic, exp/log, `pow`/`cbrt`/`hypot`, `erf`/`gamma`, rounding, `fma`, IEEE-754 `fpclassify` | FPU / AVX-512 FMA / Libm |
| **`$std::numerics::complex`** | `<complex>` | `Complex[T]` mapped to native `cmplx-*`, `polar`, `proj`, `norm`, complex transcendentals | SIMD Paired Registers |
| **`$std::numerics::random`** | `<random>` | `MinStdRand`, `Mt19937`, `Mt19937_64`, `Xoshiro256StarStar`, `Pcg64`, `RandomDevice`, 13 probability distributions | CPU `RDRAND`/`RDSEED` + L1 |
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
$class: "MinStdRand"        { $field: u32 state; $fn:"seed"(u32 s) -> void; $fn:"next"() -> u32; }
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

## 1. `<valarray>`: `ValArray[T]`, `Slice` & `GSlice`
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
    $fn:"apply"(T fn_ptr(T)) -> ValArray[T];
    $fn:"slice"(ValSlice s) -> ValArray[T];
    $fn:"gslice"(GSlice gs) -> ValArray[T];
    $fn:"mask"(Span[bool] m) -> ValArray[T];
    $fn:"indirect"(Span[u64] idx) -> ValArray[T];
}
```

## 2. `<ratio>`: Compile-Time Rational Arithmetic & SI Prefixes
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

## 3. `<numbers>`: Typed Compile-Time Mathematical Constants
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
    $enum:  { FpCategory },
    $struct: { Complex, ValSlice, GSlice, Ratio, $state_rng_unseeded, $state_rng_hw_entropy, $state_rng_seeded, $state_rng_sampling, $state_rng_hw_fault, $state_rng_jumped },
    $obj:   { RandomDevice, SeedSeq, MinStdRand, Mt19937, Mt19937_64, Xoshiro256StarStar, Pcg64, UniformIntDist, UniformRealDist, BernoulliDist, BinomialDist, PoissonDist, NormalDist, LogNormalDist, ExponentialDist, GammaDist, ChiSquaredDist, CauchyDist, DiscreteDist, PiecewiseConstantDist, ValArray },
    $fn:    { asin, acos, atan, sinh, cosh, tanh, exp2, expm1, log10, log1p, cbrt, hypot, erf, erfc, tgamma, lgamma, fma, ceil, floor, trunc, round, fmod, remainder, copysign, nextafter, fpclassify, isfinite, isinf, isnan, signbit, csqrt, cexp, clog, cpow, csin, ccos },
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

## 1. Error Model (`NumericsError`) & Edge Cases

```vetra
@error_band("E12040..E12059")
$enum: NumericsError {
    DomainError,          # e.g. acosh(x < 1.0), atanh(|x| >= 1.0), beta(-1, 2)
    PoleError,            # e.g. tgamma(0.0), tgamma(-n), atanh(+-1.0)
    RangeOverflow,        # e.g. tgamma(172.0), ratio_mul overflow
    InvalidParameter,     # e.g. NormalDist(stddev <= 0), UniformIntDist(a > b), BinomialDist(p < 0 || p > 1)
    ZeroDenominator,      # Ratio[N, 0] or ratio_div by zero
    EmptyWeights,         # DiscreteDist with empty or all-zero weights
    LengthMismatch,       # ValArray binary op / mask / indirect index length mismatch
    EntropyExhausted      # RandomDevice hardware RDSEED/OS CSPRNG failure
}
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NumericsError` -> `@error_band("E12040..E12059")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 2. C++17 Special Functions & Remaining `<cmath>` Surface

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

## 3. Complete `<complex>`, `<random>`, `<valarray>` & `<ratio>` Extensions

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

## 4. Thread-Safety, Memory Ownership, Performance & Testing

- **Thread-safety & RNG isolation**: All `cmath`, `complex`, `ratio`, and `numbers` functions are pure, reentrant, and `$sync`-safe. PRNG engines (`Mt19937`, `Xoshiro256StarStar`, `Pcg64`) are stateful and NOT shared without synchronization; for multi-threaded Monte Carlo, give each worker a jumped stream (`rng.jump()`, `2^128` period separation) or a `Philox4x32_10` counter keyed by `worker_id`.
- **Memory ownership**: `ValArray[T]` owns a contiguous `$buf[T]` in `$vmem.$tier0_cache` / `$tier2_dram` and frees it on `$drop`; `ValSlice` and `GSlice` are lightweight descriptors; `DiscreteDist` and `PiecewiseConstantDist` own their CDF tables.
- **Complexity & Performance**:
  - `Xoshiro256StarStar::next()`: `O(1)`, ~1.1 ns/op (unrolled SIMD batches reach < 0.3 ns/u64).
  - `NormalDist::sample()`: Ziggurat method (`O(1)` average, 98.4% fast-path branch).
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

