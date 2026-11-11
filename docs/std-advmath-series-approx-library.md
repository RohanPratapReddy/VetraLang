# ADVMATH PACKAGE MEMBER: POWER SERIES, SUMMATIONS, APPROXIMATIONS & SPECIAL FUNCTIONS ($std::advmath::series_expansions, sequences_series, approx, special)

- **NOTE**: Member #6 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::series_expansions`, `$std::advmath::sequences_series`, `$std::advmath::approx`, and `$std::advmath::special`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. POWER SERIES, TAYLOR / MACLAURIN / LAURENT EXPANSIONS & NUMERICAL APPROXIMATIONS (`$std::advmath::series_expansions`)

## 1. Automated Taylor/Maclaurin Extraction, Series Algebra & Laurent Residues
- **`taylor_series(f, x0, order_N)`** and **`maclaurin_series(f, order_N)`** ($x_0 = 0$): Computes exact $N$-th degree power series $P_N(x) = \sum_{k=0}^{N} \frac{f^{(k)}(x_0)}{k!}(x - x_0)^k$ automatically via truncated Taylor polynomial arithmetic (`TaylorJet[N]`), alongside **Lagrange Remainder Error Bound** $\left|R_N(x)\right| \le \frac{M}{(N+1)!}|x - x_0|^{N+1}$, Cauchy product multiplication, division, composition, **Lagrange Series Reversion** (`series_revert`), term-by-term differentiation/integration, **Laurent Series** around poles ($k \in [-M \dots +N]$, extracting residue $c_{-1}$), **Chebyshev Power-Series Economization** (collapsing degree without exceeding error tolerance), and direct **Taylor-to-Padé** rational acceleration (`taylor_to_pade`).

## 2. Canonical Analytic Expansions & Expansion-Driven Numerical Approximations (`ExpansionCatalog`)
| Analytic Function | Canonical Maclaurin / Taylor Series Representation | Radius $R$ / Acceleration |
| :--- | :--- | :---: |
| **$\sin(x)$ (`maclaurin_sin`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k+1}}{(2k+1)!} = x - \frac{x^3}{3!} + \frac{x^5}{5!} - \frac{x^7}{7!} + \cdots$ | $R = \infty$; range-reduced $\bmod 2\pi$ + Horner |
| **$\cos(x)$ (`maclaurin_cos`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k}}{(2k)!} = 1 - \frac{x^2}{2!} + \frac{x^4}{4!} - \frac{x^6}{6!} + \cdots$ | $R = \infty$; Payne–Hanek range reduction |
| **$\tan(x)$ (`maclaurin_tan`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} 2^{2k}(2^{2k}-1) B_{2k}}{(2k)!} x^{2k-1}$ | $|x| < \frac{\pi}{2}$; Bernoulli numbers $B_{2k}$ |
| **$e^x$ & $a^x$ (`maclaurin_exp`)** | $\sum_{k=0}^{\infty} \frac{x^k}{k!} = 1 + x + \frac{x^2}{2!} + \frac{x^3}{3!} + \cdots$ | $R = \infty$; $2^k e^r$ scaling & squaring |
| **$\ln(1+x)$ & $\ln(x)$ (`maclaurin_ln1p`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} x^k}{k}$; $\ln(x) = 2\sum_{k=0}^{\infty}\frac{1}{2k+1}\left(\frac{x-1}{x+1}\right)^{2k+1}$ | $|x| \le 1$ / $x > 0$ globally via `artanh` |
| **Binomial $(1+x)^\alpha$ (`maclaurin_binomial`)**| $\sum_{k=0}^{\infty} \binom{\alpha}{k} x^k = 1 + \alpha x + \frac{\alpha(\alpha-1)}{2!}x^2 + \cdots$ | $|x| < 1$ for any real $\alpha \in \mathbb{R}$ |
| **$\arctan(x)$, $\arcsin(x)$, $\sinh$, $\cosh$, $\text{erf}(x)$** | Odd/even alternating power series with Gregory–Leibniz / Machin reductions | $|x|\le 1$ / $R=\infty$ |

```vetra
$struct: PowerSeries {
    float64 center_x0;
    $arr[float64] coeffs;                   # c_k multiplying (x - x0)^k for k = 0..N
    $opt[float64] radius_of_convergence;

    $mtd:"eval_horner"($self_ref, float64 x) -> float64;
    $mtd:"lagrange_error_bound"($self_ref, float64 x, float64 max_deriv_N1) -> float64;
    $mtd:"derivative"($self_ref) -> PowerSeries;
    $mtd:"antiderivative"($self_ref, float64 const_c <- 0.0) -> PowerSeries;
    $mtd:"compose"($self_ref, &PowerSeries inner_g) -> PowerSeries;
    $mtd:"invert_revert"($self_ref) -> PowerSeries; # Lagrange Inversion Theorem
}

$struct: LaurentSeries {
    float64 center_z0;
    i32 min_power_neg_m;
    $arr[cmplx-float64] coeffs;
    $mtd:"residue_c_minus_1"($self_ref) -> cmplx-float64;
    $mtd:"eval"($self_ref, cmplx-float64 z) -> cmplx-float64;
}

$cls: "ExpansionCatalog" {
    $mtd: "taylor_series"(Fn[TaylorJet(TaylorJet)] f_jet, float64 x0, u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_series"(Fn[TaylorJet(TaylorJet)] f_jet, u32 order_N) -> PowerSeries;
    $mtd: "multivar_taylor_quadratic"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0) -> (float64 f0, $arr[float64] grad, Mat[float64] hessian);
    $mtd: "maclaurin_sin"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_cos"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_tan"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_exp"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_ln1p"(u32 order_N) -> PowerSeries;
    $mtd: "taylor_ln_at_1"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_arctan"(u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_binomial"(float64 alpha, u32 order_N) -> PowerSeries;
    $mtd: "maclaurin_erf"(u32 order_N) -> PowerSeries;
    $mtd: "eval_maclaurin_approx"($string fn_name, float64 x, float64 target_tol <- 1e-15) -> (float64 val, u32 terms_used, float64 est_rem);
    $mtd: "economize_chebyshev"(&PowerSeries p, float64 domain_halfwidth_L, float64 drop_tol) -> PowerSeries;
    $mtd: "taylor_to_pade"(&PowerSeries s, u32 num_deg_L, u32 den_deg_M) -> PadeRational;
}
```

---

# 2. SEQUENCES, CLOSED-FORM SUMMATIONS & INFINITE SERIES APPROXIMATION (`$std::advmath::sequences_series`)

## 1. Arithmetic, Geometric, Harmonic & Faulhaber Closed-Form Summations (`$O(1)` Exact)
| Sequence / Series Family | $n$-th Term Formula ($a_n$) | Exact Finite Sum ($S_n$) / Asymptotic Limit |
| :--- | :--- | :--- |
| **Arithmetic (`ArithmeticProgression`)** | $a_n = a_1 + (n-1)d$ | $S_n = \frac{n}{2}(2a_1 + (n-1)d)$ |
| **Geometric (`GeometricProgression`)** | $a_n = a_1 r^{n-1}$ | $S_n = a_1 \frac{1-r^n}{1-r}$ ($r\ne 1$); $S_\infty = \frac{a_1}{1-r}$ for $|r| < 1$ |
| **Arithmetico-Geometric (`AGP`)** | $a_n = (a + (n-1)d)r^{n-1}$ | Exact rational closed-form $S_n$ & $S_\infty$ ($|r|<1$) |
| **Harmonic (`HarmonicSeries`)** | $h_n = \frac{1}{a + (n-1)d}$ / $\frac{1}{n^p}$ | $H_n = \sum_{k=1}^n \frac{1}{k} = \ln n + \gamma + \frac{1}{2n} - \frac{1}{12n^2} + \cdots$, generalized $H_n^{(p)}$ |
| **First $n$ Natural Numbers (`sum_natural_numbers`)** | $k = 1, 2, \dots, n$ | $\sum_{k=1}^n k = \frac{n(n+1)}{2}$ (`u128` exact); Odd: $n^2$; Even: $n(n+1)$ |
| **Squares of First $n$ Naturals (`sum_squares`)** | $k^2 = 1^2, 2^2, \dots, n^2$ | $\sum_{k=1}^n k^2 = \frac{n(n+1)(2n+1)}{6}$ |
| **Cubes of First $n$ Naturals (`sum_cubes`)** | $k^3 = 1^3, 2^3, \dots, n^3$ | $\sum_{k=1}^n k^3 = \left[\frac{n(n+1)}{2}\right]^2$ |
| **Arbitrary $p$-th Powers (`sum_powers_faulhaber`)** | $k^p$ ($p \in \mathbb{N}_0$) | $\frac{1}{p+1}\sum_{j=0}^p \binom{p+1}{j} B_j\, n^{p+1-j}$ (Faulhaber + Bernoulli!) |
| **Linear Recurrences (`solve_linear_recurrence`)**| $x_n = \sum_{i=1}^k c_i x_{n-i}$ | $O(k^3 \log n)$ companion matrix exponentiation (Fibonacci, Lucas, Tribonacci) |

## 2. Convergence Tests & Infinite Series Resummation / Acceleration
- **Convergence Test Engine (`test_series_convergence`)**: Automatically applies $n$-th term divergence test, **d'Alembert Ratio Test**, **Cauchy Root Test**, **Integral Test**, **$p$-Series & Limit Comparison**, **Leibniz Alternating Series Test** (returning guaranteed remainder bound $|S - S_N| \le |a_{N+1}|$), and Dirichlet/Abel tests.
- **High-Precision Infinite Series Approximation**: **Euler–Maclaurin Summation** (`euler_maclaurin_sum`), **Wynn–Epsilon (`eps_table`)**, **Shanks Transformation**, **Levin-$u$/$t$/$v$**, **van Wijngaarden–Euler Alternating Transform**, and **Borel Resummation** for divergent asymptotic expansions!

```vetra
$enum: SeriesConvergenceClass { AbsolutelyConvergent, ConditionallyConvergent, Divergent, InconclusiveHigherOrder }
$enum: InfiniteSumAccel       { EulerMaclaurin, WynnEpsilon, ShanksIterated, LevinU, VanWijngaardenEuler, BorelResum }

$struct: ArithmeticProgression {
    float64 first_a1;
    float64 diff_d;
    $mtd:"nth_term"($self_ref, u64 n) -> float64;
    $mtd:"sum_first_n"($self_ref, u64 n) -> float64;
}

$struct: GeometricProgression {
    float64 first_a1;
    float64 ratio_r;
    $mtd:"nth_term"($self_ref, u64 n) -> float64;
    $mtd:"sum_first_n"($self_ref, u64 n) -> float64;
    $mtd:"sum_infinite"($self_ref) -> $opt[float64]; # None if |r| >= 1
}

$struct: HarmonicSeries {
    $mtd:"harmonic_hn"(u64 n) -> float64;
    $mtd:"generalized_harmonic_hnp"(u64 n, float64 power_p) -> float64;
    $mtd:"nth_hp_term"(float64 a, float64 d, u64 n) -> float64;
}

$cls: "SequenceSumEngine" {
    $mtd: "sum_natural_numbers"(u64 n) -> u128;         # n*(n+1)/2
    $mtd: "sum_odd_naturals"(u64 n) -> u128;            # n^2
    $mtd: "sum_even_naturals"(u64 n) -> u128;           # n*(n+1)
    $mtd: "sum_squares"(u64 n) -> u128;                 # n*(n+1)*(2n+1)/6
    $mtd: "sum_cubes"(u64 n) -> u128;                   # [n*(n+1)/2]^2
    $mtd: "sum_powers_faulhaber"(u64 n, u32 power_p) -> float64;
    $mtd: "sum_agp_finite"(float64 a, float64 d, float64 r, u64 n) -> float64;
    $mtd: "sum_agp_infinite"(float64 a, float64 d, float64 r) -> $opt[float64];
    $mtd: "solve_linear_recurrence"(&$arr[float64] coeffs, &$arr[float64] init_vals, u64 n) -> float64;
    $mtd: "test_series_convergence"(Fn[float64(u64)] term_a_k) -> (SeriesConvergenceClass status, float64 ratio_limit, $string rule_applied);
    $mtd: "euler_maclaurin_sum"(Fn[float64(float64)] f_k, u64 start_k, u8 bernoulli_order <- 8u) -> SolverReport[float64];
    $mtd: "approximate_infinite_series"(Fn[float64(u64)] term_a_k, u64 start_k <- 1u, InfiniteSumAccel method <- InfiniteSumAccel::LevinU, SolverTolerance tol <- default) -> SolverReport[float64];
}
```

---

# 3. FUNCTION, RATIONAL, SPLINE & SPECIAL FUNCTIONS (`$std::advmath::approx`, `special`)

```vetra
$enum: SplineBoundary { NaturalZeroSecondDeriv, ClampedFirstDeriv, NotAKnot, Periodic }
$enum: RbfKernel      { ThinPlateSpline, Gaussian, Multiquadric, PolyharmonicSpline3 }

$struct: PadeRational {
    $arr[float64] num_p;
    $arr[float64] den_q;
    $mtd:"eval"($self_ref, float64 x) -> float64;
}

$struct: AaaRational {                      # Adaptive Antoulas-Anderson barycentric rational approximant
    $arr[cmplx-float64] support_pts_z;
    $arr[cmplx-float64] func_vals_f;
    $arr[cmplx-float64] weights_w;
    $mtd:"eval"($self_ref, cmplx-float64 z) -> cmplx-float64;
    $mtd:"poles_and_residues"($self_ref) -> ($arr[cmplx-float64] poles, $arr[cmplx-float64] residues);
}

$cls: "BarycentricChebyshev" {
    $mtd: "fit"(Fn[float64(float64)] f, float64 a, float64 b, u32 degree_N <- 32u) -> BarycentricChebyshev;
    $mtd: "fit_adaptive"(Fn[float64(float64)] f, float64 a, float64 b, float64 tol <- 1e-13) -> BarycentricChebyshev; # Automatic chop!
    $mtd: "eval"($self_ref, float64 x) -> float64;
    $mtd: "roots"($self_ref) -> $arr[float64];
    $mtd: "integrate_domain"($self_ref) -> float64;
}

$cls: "RationalApprox" {
    $mtd: "minimax_remez"(Fn[float64(float64)] f, float64 a, float64 b, u32 poly_deg) -> (PowerSeries best_poly, float64 max_err_E);
    $mtd: "pade_from_series"(&PowerSeries s, u32 L, u32 M) -> PadeRational;
    $mtd: "aaa"(&$arr[cmplx-float64] z_samples, &$arr[cmplx-float64] f_vals, float64 tol <- 1e-13) -> AaaRational;
}

$cls: "SplineAndSurrogate" {
    $mtd: "cubic_spline"(&$arr[float64] x, &$arr[float64] y, SplineBoundary bc <- SplineBoundary::NotAKnot) -> Fn[float64(float64)];
    $mtd: "pchip_monotone"(&$arr[float64] x, &$arr[float64] y) -> Fn[float64(float64)];
    $mtd: "akima_spline"(&$arr[float64] x, &$arr[float64] y) -> Fn[float64(float64)];
    $mtd: "rbf_interpolate"(&$arr[$arr[float64]] pts, &$arr[float64] vals, RbfKernel kernel, float64 smooth <- 0.0) -> Fn[float64(&$arr[float64])];
    $mtd: "kriging_gp_fit"(&$arr[$arr[float64]] X, &$arr[float64] y, float64 noise_var <- 1e-8) -> Fn[(float64 mean, float64 std)(&$arr[float64])];
}

$cls: "SpecialFunctions" {
    $mtd: "digamma"(float64 x) -> float64;
    $mtd: "zeta"(float64 s) -> float64;
    $mtd: "bessel_j"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_y"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_i"(float64 nu, float64 x) -> float64;
    $mtd: "bessel_k"(float64 nu, float64 x) -> float64;
    $mtd: "airy_ai_bi"(float64 x) -> (float64 ai, float64 aip, float64 bi, float64 bip);
    $mtd: "spherical_harmonic_y"(u32 l, i32 m, float64 theta, float64 phi) -> cmplx-float64;
    $mtd: "elliptic_k_e"(float64 m) -> (float64 K_first, float64 E_second);
    $mtd: "lambert_w"(cmplx-float64 z, i32 branch_k <- 0) -> cmplx-float64;
    $mtd: "faddeeva_w"(cmplx-float64 z) -> cmplx-float64;
}

$export: {
    PowerSeries, LaurentSeries, ExpansionCatalog, SeriesConvergenceClass, InfiniteSumAccel,
    ArithmeticProgression, GeometricProgression, HarmonicSeries, SequenceSumEngine,
    SplineBoundary, RbfKernel, PadeRational, AaaRational, BarycentricChebyshev, RationalApprox,
    SplineAndSurrogate, SpecialFunctions
};
```

