# ADVMATH PACKAGE MEMBER: POWER SERIES, SUMMATIONS, APPROXIMATIONS & SPECIAL FUNCTIONS ($std::advmath::series_expansions, sequences_series, approx, special)

- **NOTE**: Member #6 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::series_expansions`, `$std::advmath::sequences_series`, `$std::advmath::approx` (with full **`scipy.interpolate`** parity), and `$std::advmath::special` (with full **`scipy.special`** parity).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (round 2)**: every error is the typed `$enum` [`SeriesApproxError`](#12-error-model-seriesapproxerror-band-e12200e12219) (`@error_band("E12200..E12219")`); bare variant names of the earlier draft are retired. Methods take no explicit receiver parameter (owner decision R3-1); read-only versus mutating behaviour is stated in each method contract. Every blocking-looking API states its execution class in section 6 (`COMPUTE`, `ASYNC`; no `SYNC-GATE`).

## Table of contents

1. Power series, Taylor/Maclaurin/Laurent expansions (`series_expansions`)
2. Sequences, closed-form sums, convergence tests & acceleration (`sequences_series`)
3. Function, rational, spline & special-function core (`approx`, `special`) and the `scipy.interpolate` suite
4. Continued fractions, hypergeometric `pFq` & the formal `$stmac`
5. Typed signatures, edge cases, error banding & smoke test
6. Execution model, tier policy & numeric contracts
7. Taylor jets, power-series algebra & Laurent series
8. Sequence transformations, convergence acceleration & summation formulas
9. Chebyshev series, minimax (Remez), Padé & AAA rational approximation
10. Interpolation & splines: full `scipy.interpolate` surface
11. Special functions: algorithms, identities, accuracy & full `scipy.special` triage
12. Error model (`SeriesApproxError`)
13. Migration table
14. Golden tests & benchmarks
15. Cross-references

---

# 1. POWER SERIES, TAYLOR / MACLAURIN / LAURENT EXPANSIONS & NUMERICAL APPROXIMATIONS (`$std::advmath::series_expansions`)

## 1.1 Automated Taylor/Maclaurin Extraction, Series Algebra & Laurent Residues
- **`taylor_series(f, x0, order_N)`** and **`maclaurin_series(f, order_N)`** ($x_0 = 0$): Computes exact $N$-th degree power series $P_N(x) = \sum_{k=0}^{N} \frac{f^{(k)}(x_0)}{k!}(x - x_0)^k$ automatically via truncated Taylor polynomial arithmetic (`TaylorJet[N]`), alongside **Lagrange Remainder Error Bound** $\left|R_N(x)\right| \le \frac{M}{(N+1)!}|x - x_0|^{N+1}$, Cauchy product multiplication, division, composition, **Lagrange Series Reversion** (`series_revert`), term-by-term differentiation/integration, **Laurent Series** around poles ($k \in [-M \dots +N]$, extracting residue $c_{-1}$), **Chebyshev Power-Series Economization** (collapsing degree without exceeding error tolerance), and direct **Taylor-to-Padé** rational acceleration (`taylor_to_pade`).

## 1.2 Canonical Analytic Expansions & Expansion-Driven Numerical Approximations (`ExpansionCatalog`)
| Analytic Function | Canonical Maclaurin / Taylor Series Representation | Radius $R$ / Acceleration |
| :--- | :--- | :---: |
| **$\sin(x)$ (`maclaurin_sin`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k+1}}{(2k+1)!} = x - \frac{x^3}{3!} + \frac{x^5}{5!} - \frac{x^7}{7!} + \cdots$ | $R = \infty$; range-reduced $\bmod 2\pi$ + Horner |
| **$\cos(x)$ (`maclaurin_cos`)** | $\sum_{k=0}^{\infty} \frac{(-1)^k x^{2k}}{(2k)!} = 1 - \frac{x^2}{2!} + \frac{x^4}{4!} - \frac{x^6}{6!} + \cdots$ | $R = \infty$; Payne–Hanek range reduction |
| **$\tan(x)$ (`maclaurin_tan`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} 2^{2k}(2^{2k}-1) B_{2k}}{(2k)!} x^{2k-1}$ | $|x| < \frac{\pi}{2}$; Bernoulli numbers $B_{2k}$ |
| **$e^x$ & $a^x$ (`maclaurin_exp`)** | $\sum_{k=0}^{\infty} \frac{x^k}{k!} = 1 + x + \frac{x^2}{2!} + \frac{x^3}{3!} + \cdots$ | $R = \infty$; $2^k e^r$ scaling & squaring |
| **$\ln(1+x)$ & $\ln(x)$ (`maclaurin_ln1p`)** | $\sum_{k=1}^{\infty} \frac{(-1)^{k-1} x^k}{k}$; $\ln(x) = 2\sum_{k=0}^{\infty}\frac{1}{2k+1}\left(\frac{x-1}{x+1}\right)^{2k+1}$ | $-1 < x \le 1$ (diverges at $x=-1$) / $x > 0$ globally via `artanh` |
| **Binomial $(1+x)^\alpha$ (`maclaurin_binomial`)**| $\sum_{k=0}^{\infty} \binom{\alpha}{k} x^k = 1 + \alpha x + \frac{\alpha(\alpha-1)}{2!}x^2 + \cdots$ | $|x| < 1$ for any real $\alpha \in \mathbb{R}$ |
| **$\arctan(x)$, $\arcsin(x)$, $\sinh$, $\cosh$, $\text{erf}(x)$** | Odd/even alternating power series; argument reduction for $\arctan$ by $\arctan x = 2\arctan\frac{x}{1+\sqrt{1+x^2}}$ (Gregory–Leibniz series; Machin-type identities for $\pi$) | $|x|\le 1$ / $R=\infty$ |

```vetra
$struct: PowerSeries {
    float64 center_x0;
    $arr[float64] coeffs;                   # c_k multiplying (x - x0)^k for k = 0..N
    $opt[float64] radius_of_convergence;

    $mtd:"eval_horner"(float64 x) -> float64;
    $mtd:"lagrange_error_bound"(float64 x, float64 max_deriv_N1) -> float64;
    $mtd:"derivative"() -> PowerSeries;
    $mtd:"antiderivative"(float64 const_c <- 0.0) -> PowerSeries;
    $mtd:"compose"(&PowerSeries inner_g) -> PowerSeries;
    $mtd:"invert_revert"() -> PowerSeries; # Lagrange Inversion Theorem
}

$struct: LaurentSeries {
    float64 center_z0;
    i32 min_power_neg_m;
    $arr[cmplx-float64] coeffs;
    $mtd:"residue_c_minus_1"() -> cmplx-float64;
    $mtd:"eval"(cmplx-float64 z) -> cmplx-float64;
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

## 2.1 Arithmetic, Geometric, Harmonic & Faulhaber Closed-Form Summations (`$O(1)` Exact)
| Sequence / Series Family | $n$-th Term Formula ($a_n$) | Exact Finite Sum ($S_n$) / Asymptotic Limit |
| :--- | :--- | :--- |
| **Arithmetic (`ArithmeticProgression`)** | $a_n = a_1 + (n-1)d$ | $S_n = \frac{n}{2}(2a_1 + (n-1)d)$ |
| **Geometric (`GeometricProgression`)** | $a_n = a_1 r^{n-1}$ | $S_n = a_1 \frac{1-r^n}{1-r}$ ($r\ne 1$); $S_\infty = \frac{a_1}{1-r}$ for $|r| < 1$ |
| **Arithmetico-Geometric (`AGP`)** | $a_n = (a + (n-1)d)r^{n-1}$ | Exact rational closed-form $S_n$ & $S_\infty$ ($|r|<1$) |
| **Harmonic (`HarmonicSeries`)** | $h_n = \frac{1}{a + (n-1)d}$ / $\frac{1}{n^p}$ | $H_n = \sum_{k=1}^n \frac{1}{k} = \ln n + \gamma + \frac{1}{2n} - \frac{1}{12n^2} + \cdots$, generalized $H_n^{(p)}$ |
| **First $n$ Natural Numbers (`sum_natural_numbers`)** | $k = 1, 2, \dots, n$ | $\sum_{k=1}^n k = \frac{n(n+1)}{2}$ (`u128` exact); Odd: $n^2$; Even: $n(n+1)$ |
| **Squares of First $n$ Naturals (`sum_squares`)** | $k^2 = 1^2, 2^2, \dots, n^2$ | $\sum_{k=1}^n k^2 = \frac{n(n+1)(2n+1)}{6}$ |
| **Cubes of First $n$ Naturals (`sum_cubes`)** | $k^3 = 1^3, 2^3, \dots, n^3$ | $\sum_{k=1}^n k^3 = \left[\frac{n(n+1)}{2}\right]^2$ |
| **Arbitrary $p$-th Powers (`sum_powers_faulhaber`)** | $k^p$ ($p \in \mathbb{N}_0$) | $\frac{1}{p+1}\sum_{j=0}^p \binom{p+1}{j} B_j\, n^{p+1-j}$ (Faulhaber, Bernoulli convention $B_1 = +\tfrac12$; $p=4$, $n=10$ gives $25333$) |
| **Linear Recurrences (`solve_linear_recurrence`)**| $x_n = \sum_{i=1}^k c_i x_{n-i}$ | $O(k^3 \log n)$ companion matrix exponentiation (Fibonacci, Lucas, Tribonacci) |

## 2.2 Convergence Tests & Infinite Series Resummation / Acceleration
- **Convergence Test Engine (`test_series_convergence`)**: Automatically applies $n$-th term divergence test, **d'Alembert Ratio Test**, **Cauchy Root Test**, **Integral Test**, **$p$-Series & Limit Comparison**, **Leibniz Alternating Series Test** (returning guaranteed remainder bound $|S - S_N| \le |a_{N+1}|$), and Dirichlet/Abel tests.
- **High-Precision Infinite Series Approximation**: **Euler–Maclaurin Summation** (`euler_maclaurin_sum`), **Wynn–Epsilon (`eps_table`)**, **Shanks Transformation**, **Levin-$u$/$t$/$v$**, **van Wijngaarden–Euler Alternating Transform**, and **Borel Resummation** for divergent asymptotic expansions!

```vetra
$enum: SeriesConvergenceClass { AbsolutelyConvergent, ConditionallyConvergent, Divergent, InconclusiveHigherOrder }
$enum: InfiniteSumAccel       { Auto, EulerMaclaurin, WynnEpsilon, ShanksIterated, LevinU, VanWijngaardenEuler, BorelResum, CohenVillegasZagier, Richardson }

$struct: ArithmeticProgression {
    float64 first_a1;
    float64 diff_d;
    $mtd:"nth_term"(u64 n) -> float64;
    $mtd:"sum_first_n"(u64 n) -> float64;
}

$struct: GeometricProgression {
    float64 first_a1;
    float64 ratio_r;
    $mtd:"nth_term"(u64 n) -> float64;
    $mtd:"sum_first_n"(u64 n) -> float64;
    $mtd:"sum_infinite"() -> $opt[float64]; # None if |r| >= 1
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

## 3.1 Rational, spline and special-function core

```vetra
$enum: SplineBoundary { NaturalZeroSecondDeriv, ClampedFirstDeriv, NotAKnot, Periodic }
$enum: RbfKernel      { ThinPlateSpline, Gaussian, Multiquadric, PolyharmonicSpline3 }

$struct: PadeRational {
    $arr[float64] num_p;
    $arr[float64] den_q;
    $mtd:"eval"(float64 x) -> float64;
}

$struct: AaaRational {                      # Adaptive Antoulas-Anderson barycentric rational approximant
    $arr[cmplx-float64] support_pts_z;
    $arr[cmplx-float64] func_vals_f;
    $arr[cmplx-float64] weights_w;
    $mtd:"eval"(cmplx-float64 z) -> cmplx-float64;
    $mtd:"poles_and_residues"() -> ($arr[cmplx-float64] poles, $arr[cmplx-float64] residues);
}

$cls: "BarycentricChebyshev" {
    $mtd: "fit"(Fn[float64(float64)] f, float64 a, float64 b, u32 degree_N <- 32u) -> BarycentricChebyshev;
    $mtd: "fit_adaptive"(Fn[float64(float64)] f, float64 a, float64 b, float64 tol <- 1e-13) -> BarycentricChebyshev; # Automatic chop!
    $mtd: "eval"(float64 x) -> float64;
    $mtd: "roots"() -> $arr[float64];
    $mtd: "integrate_domain"() -> float64;
}

$cls: "RationalApprox" {
    $mtd: "minimax_remez"(Fn[float64(float64)] f, float64 a, float64 b, u32 poly_deg) -> Result[(PowerSeries best_poly, float64 max_err_E), SeriesApproxError];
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
    # Complete scipy.special Parity Coverage:
    # - Airy & Bessel/Hankel/Struve/Kelvin/Mathieu: airy, airye, ai_zeros, bi_zeros, itairy, jv, yv, iv, kv,
    #   hankel1, hankel2, spherical_jn/yn/in/kn, riccati_jn/yn, struve, modstruve, mathieu_a/b/cem/sem, kelvin, ber, bei
    # - Elliptic Integrals & Jacobian Functions: ellipj, ellipk, ellipkm1, ellipkinc, ellipe, ellipeinc, elliprc, elliprd, elliprf, elliprg, elliprj
    # - Gamma, Beta & Psi/Pochhammer: gamma, gammaln, loggamma, rgamma, gammainc, gammaincinv, gammaincc, gammainccinv, beta, betaln, betainc, betaincinv, psi, digamma, polygamma, poch
    # - Error, Dawson, Fresnel & Voigt: erf, erfc, erfcx, erfi, erfinv, erfcinv, dawsn, fresnel, voigt_profile, wofz
    # - Orthogonal Polynomial Evaluators: eval_legendre, eval_chebyt, eval_chebyu, eval_jacobi, eval_laguerre, eval_genlaguerre, eval_hermite, eval_hermitenorm, eval_gegenbauer
    # - Hypergeometric, Parabolic, Zeta & Logistic/Entropy/CDF: hyp2f1, hyp1f1, hyperu, hyp0f1, pbdv, pbvv, zeta, zetac, spence, wrightomega,
    #   expit, logit, log_expit, softmax, log_softmax, logsumexp, entr, rel_entr, kl_div, huber, pseudo_huber, boxcox, boxcox1p, inv_boxcox,
    #   ndtr, ndtri, stdtr, chdtr, fdtr, gdtr, pdtr, bdtr, nbdtr, kolmogorov, kolmogi, smirnov, smirnovi, comb, perm, stirling2
}

$export: {
    PowerSeries, LaurentSeries, ExpansionCatalog, SeriesConvergenceClass,
    InfiniteSumAccel, ArithmeticProgression, GeometricProgression, HarmonicSeries,
    SequenceSumEngine, SplineBoundary, RbfKernel, PadeRational,
    AaaRational, BarycentricChebyshev, RationalApprox, SplineAndSurrogate,
    Interp1d, BarycentricInterpolator, KroghInterpolator, CubicSpline, PchipInterpolator, Akima1DInterpolator,
    CubicHermiteSpline, BSpline, NdBSpline, BPoly, PPoly, NdPPoly, RegularGridInterpolator,
    LinearNDInterpolator, NearestNDInterpolator, CloughTocher2DInterpolator, RBFInterpolator,
    UnivariateSpline, LSQUnivariateSpline, BivariateSpline, RectBivariateSpline, SmoothBivariateSpline,
    InterpolateOps, SpecialFunctions, ContinuedFraction, HypergeometricPfq, AsymptoticStirlingSeries,
    SeriesApproxError, $state_series_uninitialized, $state_series_jet_propagating, $state_series_wynn_levin_table,
    $state_series_remez_exchange_iter, $state_series_aaa_loewner_svd, $state_series_approximant_certified, $state_series_divergent_or_pole_fault,
    SeriesAndApproximationStateMachine, execute_remez_aaa_approx_pipeline,
    TaylorJet, WynnEpsilonTable, ChebyshevSeries, Fitpack, FitpackSpline, PPolyOps, FloaterHormannInterpolator,
    InterpolatedUnivariateSpline, InterpExtrapolation, PiecewisePolyBasis,
    sum_powers_faulhaber_exact, bernoulli_number, cohen_villegas_zagier, aitken_delta2, wynn_epsilon, richardson_extrapolate,
    unit_circle_samples, pchip_interpolate, barycentric_interpolate, krogh_interpolate, approximate_taylor_polynomial,
    make_splrep, make_splprep, gamma, gammaln, loggamma, rgamma, polygamma, beta, betaln, betaincinv, gammaincinv,
    erfcx, erfi, dawsn, wofz, exp1, expn, sici, spence, lpmv, sph_harm_y, ellipkinc, ellipeinc, ellipj, elliprf,
    owens_t, ndtri, log_ndtr, xlogy, xlog1py, exprel, cosm1, powm1, comb_exact,
    roots_legendre, roots_hermite, roots_laguerre, roots_jacobi, try_gammaln, try_hyp2f1
};
```

## 3.2 Complete `scipy.interpolate` Suite (`$std::advmath::approx`)

```vetra
$cls: ($name <- "Interp1d") {
    $mtd: "new"(&$arr[float64] x, &$arr[float64] y, str kind <- "linear", bool bounds_error <- true) -> Interp1d;
    $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64];
}

$cls: ($name <- "BSpline") {
    $attr: t: $arr[float64]; $attr: c: $arr[float64]; $attr: k: u32;
    $static $method: "new"(&$arr[float64] knots_t, &$arr[float64] coef_c, u32 k, bool extrapolate <- true) -> BSpline;
    $static $method: "make_interp_spline"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u) -> BSpline;
    $static $method: "make_lsq_spline"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] t, u32 k <- 3u) -> BSpline;
    $static $method: "make_smoothing_spline"(&$arr[float64] x, &$arr[float64] y, Option[float64] lam <- None) -> BSpline;
    $mtd: "eval"(&$arr[float64] x, u32 nu <- 0u) -> $arr[float64];
    $mtd: "derivative"(u32 nu <- 1u) -> BSpline;
    $mtd: "antiderivative"(u32 nu <- 1u) -> BSpline;
    $mtd: "integrate"(float64 a, float64 b) -> float64;
}

# Full scipy.interpolate Classes & Functions:
# - 1D Piecewise & Polynomial Interpolators: CubicSpline, PchipInterpolator, Akima1DInterpolator,
#   CubicHermiteSpline, BarycentricInterpolator, KroghInterpolator, BPoly, PPoly, FloaterHormannInterpolator
# - N-D Grid & Scattered Interpolators: RegularGridInterpolator, NdBSpline, NdPPoly,
#   LinearNDInterpolator, NearestNDInterpolator, CloughTocher2DInterpolator, RBFInterpolator
# - FITPACK Splines: UnivariateSpline, InterpolatedUnivariateSpline, LSQUnivariateSpline,
#   BivariateSpline, SmoothBivariateSpline, LSQBivariateSpline, RectBivariateSpline, RectSphereBivariateSpline
$cls: "InterpolateOps" {
    $mtd: "interpn"(&$arr[$arr[float64]] points, &Tensor[float64, 0u] values, &Mat[float64] xi, str method <- "linear") -> $arr[float64];
    $mtd: "griddata"(&Mat[float64] points, &$arr[float64] values, &Mat[float64] xi, str method <- "linear") -> $arr[float64];
    $mtd: "lagrange"(&$arr[float64] x, &$arr[float64] w) -> Polynomial[float64];
    $mtd: "pade"(&$arr[float64] an, usize m, Option[usize] n <- None) -> (Polynomial[float64] p, Polynomial[float64] q);
}
```

---

# 4. CONTINUED FRACTIONS, GENERALIZED HYPERGEOMETRIC ${}_pF_q$ & FORMAL `$stmac` SPECIFICATION

## 4.1 Lentz Continued Fractions (`ContinuedFraction`) & Generalized Hypergeometric ${}_pF_q$
- **Modified Lentz Continued Fraction Evaluator (`ContinuedFraction`)**: Evaluates $f(z) = b_0 + \cfrac{a_1}{b_1 + \cfrac{a_2}{b_2 + \cdots}}$ with $10^{-30}$ tiny-pivot protection for incomplete gamma, incomplete beta, exponential integrals $E_n(z)$, and Bessel ratio $J_\nu(z)/J_{\nu-1}(z)$.
- **Generalized Hypergeometric Function ${}_pF_q(a_1,\dots,a_p; b_1,\dots,b_q; z)$**: Adaptive Taylor series, analytic continuation $z \to 1/z$, and Padé/Levin acceleration for Gauss ${}_2F_1$, Kummer ${}_1F_1$, and Meijer $G$-functions.

```vetra
@error_band("E12200..E12219")
$enum: SeriesApproxError : uint16 {
    ERR_SERIES_APPROX_OUTSIDE_RADIUS_OF_CONVERGENCE = 12200,
    ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA = 12201,
    ERR_SERIES_APPROX_LOEWNER_MATRIX_SINGULAR = 12202,
    ERR_SERIES_APPROX_POLE_ON_INTERVAL = 12203,
    ERR_SERIES_APPROX_KNOTS_NOT_INCREASING = 12204,
    ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM = 12205,
    ERR_SERIES_APPROX_ORDER_TOO_LARGE = 12206,
    ERR_SERIES_APPROX_NOT_CONVERGED = 12207,
    ERR_SERIES_APPROX_DOMAIN = 12208,
    ERR_SERIES_APPROX_OVERFLOW = 12209,
    ERR_SERIES_APPROX_SINGULAR_PADE = 12210,
    ERR_SERIES_APPROX_LENGTH_MISMATCH = 12211,
    ERR_SERIES_APPROX_INVALID_PARAMETER = 12212,
    ERR_SERIES_APPROX_DIVERGENT_SERIES = 12213,
    ERR_SERIES_APPROX_NO_BRANCH = 12214
}

$struct: ContinuedFraction {
    Fn[(float64 a_k, float64 b_k)(u32)] coeff_generator;
    $mtd: "eval_modified_lentz"(float64 b0, float64 tol <- 1e-15, u32 max_depth <- 1000u) -> Result[float64, SeriesApproxError];
}

$struct: $state_series_uninitialized {
    u64 job_id;
}

$struct: $state_series_jet_propagating {
    u32 current_degree_k;
    float64 estimated_radius_R;
}

$struct: $state_series_wynn_levin_table {
    u32 tableau_diagonal;
    float64 accelerated_partial_sum;
    float64 delta_estimate;
}

$struct: $state_series_remez_exchange_iter {
    u32 exchange_sweep;
    float64 equioscillation_deviation;
    float64 minimax_error_E;
}

$struct: $state_series_aaa_loewner_svd {
    u32 barycentric_degree_m;
    float64 max_greedy_residual;
}

$struct: $state_series_approximant_certified {
    float64 uniform_inf_norm_error;
    u32 final_degree_or_terms;
}

$struct: $state_series_divergent_or_pole_fault {
    SeriesApproxError error_code;
}

$stmac: ($name <- "SeriesAndApproximationStateMachine"; $model <- finite-state-machines) {
    $states: [$struct:$state_series_uninitialized, $struct:$state_series_jet_propagating, $struct:$state_series_wynn_levin_table, $struct:$state_series_remez_exchange_iter, $struct:$state_series_aaa_loewner_svd, $struct:$state_series_approximant_certified, $struct:$state_series_divergent_or_pole_fault];
    $init: $struct:$state_series_uninitialized;
    # terminal states (no outgoing transition): $state_series_approximant_certified, $state_series_divergent_or_pole_fault

    $transition: (from: $state_series_uninitialized, to: $state_series_jet_propagating, on: trigger);   # "propagate_truncated_taylor_jet"
    $transition: (from: $state_series_jet_propagating, to: $state_series_divergent_or_pole_fault, on: trigger);   # "evaluation_point_exceeds_cauchy_hadamard_radius"
    $transition: (from: $state_series_jet_propagating, to: $state_series_approximant_certified, on: trigger);   # "lagrange_remainder_within_tolerance"
    $transition: (from: $state_series_uninitialized, to: $state_series_wynn_levin_table, on: trigger);   # "feed_partial_sums_to_levin_u_or_epsilon"
    $transition: (from: $state_series_wynn_levin_table, to: $state_series_approximant_certified, on: trigger);   # "sequence_transformation_stabilized"
    $transition: (from: $state_series_uninitialized, to: $state_series_remez_exchange_iter, on: trigger);   # "seed_chebyshev_extrema_reference_nodes"
    $transition: (from: $state_series_remez_exchange_iter, to: $state_series_approximant_certified, on: trigger);   # "chebyshev_alternation_theorem_satisfied"
    $transition: (from: $state_series_uninitialized, to: $state_series_aaa_loewner_svd, on: trigger);   # "greedy_support_point_loewner_svd_step"
    $transition: (from: $state_series_aaa_loewner_svd, to: $state_series_approximant_certified, on: trigger);   # "aaa_barycentric_rational_converged"
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_remez_aaa_approx_pipeline"(Fn[float64(float64)] f, float64 a, float64 b, u32 deg) -> Result[(PowerSeries, float64), SeriesApproxError] {
    $ret RationalApprox::minimax_remez(f, a, b, deg);
}
```

---

# 5. TYPED SIGNATURES, EDGE CASES, ERROR BANDING & SMOKE TEST

## 5.1 Missing Structs, `scipy.interpolate` Classes & `scipy.special` Signatures

```vetra
$struct: HypergeometricPfq {
    $arr[float64] upper_a;
    $arr[float64] lower_b;
    $mtd: "eval"(cmplx-float64 z, float64 tol <- 1e-14) -> Result[cmplx-float64, SeriesApproxError];
}

$struct: AsymptoticStirlingSeries {
    u32 max_terms;
    $mtd: "log_gamma_asymp"(float64 x) -> float64;
    $mtd: "factorial_ratio"(u64 n, u64 k) -> float64;
}

# Core scipy.interpolate classes
$cls: ($name <- "CubicSpline") {
    $attr: c: Mat[float64]; $attr: x: $arr[float64];
    $static $method: "new"(&$arr[float64] x, &$arr[float64] y, SplineBoundary bc <- SplineBoundary::NotAKnot, bool extrapolate <- true) -> Result[CubicSpline, SeriesApproxError];
    $mtd: "eval"(&$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64];
    $mtd: "integrate"(float64 a, float64 b) -> float64;
}
$cls: ($name <- "PchipInterpolator")   { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, bool extrapolate <- true) -> PchipInterpolator; $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "Akima1DInterpolator") { $static $method: "new"(&$arr[float64] x, &$arr[float64] y) -> Akima1DInterpolator; $mtd: "eval"(&$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "RegularGridInterpolator") { $static $method: "new"(&$arr[$arr[float64]] points, &Tensor[float64, 0u] values, str method <- "linear") -> RegularGridInterpolator; $mtd: "eval"(&Mat[float64] xi) -> $arr[float64]; }
$cls: ($name <- "RBFInterpolator")     { $static $method: "new"(&Mat[float64] y, &$arr[float64] d, RbfKernel kernel <- RbfKernel::ThinPlateSpline, float64 smoothing <- 0.0) -> RBFInterpolator; $mtd: "eval"(&Mat[float64] x) -> $arr[float64]; }
$cls: ($name <- "PPoly")               { $attr: c: Mat[float64]; $attr: x: $arr[float64]; $mtd: "eval"(&$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64]; }

# Key scipy.special typed signatures
$fn:"gammainc"(float64 a, float64 x) -> float64;
$fn:"gammaincc"(float64 a, float64 x) -> float64;
$fn:"betainc"(float64 a, float64 b, float64 x) -> float64;
$fn:"erfinv"(float64 y) -> float64;
$fn:"erfcinv"(float64 y) -> float64;
$fn:"fresnel"(float64 x) -> (float64 ssa, float64 csa);
$fn:"hyp2f1"(float64 a, float64 b, float64 c, float64 z) -> float64;
$fn:"hyp1f1"(float64 a, float64 b, float64 x) -> float64;
$fn:"expit"(float64 x) -> float64;
$fn:"logit"(float64 p) -> float64;
$fn:"logsumexp"(&$arr[float64] a) -> float64;
$fn:"voigt_profile"(float64 x, float64 sigma, float64 gamma) -> float64;
```

## 5.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `PowerSeries::invert_revert` with `c[1] == 0.0` | `Err(SeriesApproxError::ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM)` (E12205) | Lagrange inversion requires `f'(x0) != 0` |
| `CubicSpline` with non-strictly-increasing `x` | `Err(SeriesApproxError::ERR_SERIES_APPROX_KNOTS_NOT_INCREASING)` (E12204) | Knots must satisfy `x[0] < x[1] < ... < x[n-1]` |
| `logsumexp` on empty array | Returns `-inf` | Uses max-shift trick to prevent overflow/underflow |
| `expit(x)` for very negative / positive `x` | No `exp` overflow; subnormal for `-745.13 < x < -708.4` (`expit(-709) = 1.2e-308`), exactly `0.0` for `x <= -745.13`, exactly `1.0` for `x >= 36.74` | Sign-split `exp(x)/(1+exp(x))` vs `1/(1+exp(-x))`, branch-free SIMD kernel (details in section 11.3) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SeriesApproxError` -> `@error_band("E12200..E12219")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `PowerSeries`, `AaaRational`, `CubicSpline`, and `BSpline` own their coefficient arrays in `$vmem.$tier0_cache` / `$tier2_dram`; all `.eval()` and `SpecialFunctions` calls are pure and `$sync`-safe.

```vetra
$test: "advmath_series_approx_and_special_smoke" {
    $var: PowerSeries s <- ExpansionCatalog::maclaurin_sin(7u);
    assert_true(abs(s.eval_horner(0.5) - sin(0.5)) < 1e-8);
    assert_eq(SequenceSumEngine::sum_cubes(10u), 3025u128);
    assert_true(abs(erfinv(erf(0.75)) - 0.75) < 1e-12);
    assert_true(abs(logsumexp(&[0.0, 0.0]) - ln2_v) < 1e-12);
}
```

---

# 6. EXECUTION MODEL, TIER POLICY & NUMERIC CONTRACTS

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Evaluation kernels (`eval`, `eval_horner`, `derivative`, closed-form sums, every scalar `SpecialFunctions` entry, `ContinuedFraction::eval_modified_lentz`) | COMPUTE (synchronous on the calling `$routine`, never parks, never takes a lock) | Loops longer than `2^14` element-steps insert a cooperative `$yield` so a long `eval` over a million points never starves peers on the same `$tc` lane. |
| Fitting / table construction (`BarycentricChebyshev::fit_adaptive`, `RationalApprox::minimax_remez`, `RationalApprox::aaa`, `SplineAndSurrogate::rbf_interpolate`, `kriging_gp_fit`, `approximate_infinite_series`, `BSpline::make_smoothing_spline`, `RBFInterpolator::new`) | COMPUTE for `n <= 4096` samples or `deg <= 64`; larger problems use the `*_async` variants | Every `*_async` variant returns `$handle[Result[T, SeriesApproxError]]` immediately; completion is delivered through `$intr_cycle`; `await h` parks only the awaiting routine. The blocking-looking synchronous call of NumPy/SciPy never blocks an OS thread here. |
| Batched evaluation on `$tier1_vram` (`eval` over `&Tensor` / `$arr` of `>= 65 536` points when a `$gpu` target is present) | ASYNC (`$handle[$arr[float64]]`) | Kernel launch is asynchronous; the only gate is the device-side completion `$intr`. |
| SYNC-GATE | none | This library owns no top-half ISR, page-table commit, capability trap or durability fence. Scratch memory comes from the caller's `$tc` arena; the TLB commit of a fresh slab is the allocator's gate. |

**Memory and tier policy.** Coefficient/knot/weight arrays of `PowerSeries`, `PadeRational`, `ChebyshevSeries`, `CubicSpline`, `BSpline`, `PPoly`, `AaaRational` live in `$vmem.$tier0_cache` while the total is `<= 32 KiB` (fits L1d with the evaluation vector) and in `$tier2_dram` otherwise; `RBFInterpolator` / `kriging_gp_fit` dense systems (`n^2` doubles) are placed in `$tier2_dram` and promoted to `$tier1_vram` when a GPU target is available and `n >= 2048`. `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` are never selected implicitly; a caller may pin a table with the `@Hod: "vmem_tier"(...)` decorator exactly as in section 4.

**Floating-point contract.**
- All kernels are IEEE-754 binary64 unless the signature says `float32`/`cmplx-float64`. Unchecked scalar forms follow C99 Annex F: domain errors return `nan`, poles return `+-inf`, and no `Result` is allocated; the `try_*` companion (e.g. `try_gammaln`, `try_hyp2f1`) returns `Result[float64, SeriesApproxError]` with `ERR_SERIES_APPROX_DOMAIN`.
- `nan` in, `nan` out without an error. `-0.0` is preserved (`erf(-0.0) == -0.0`, `expit(-0.0) == 0.5`).
- Reproducibility: kernels are evaluated under `$fenv: ($round <- FE_TONEAREST)`; the compiler barrier forbids FMA re-association across a kernel boundary, so results are bit-identical on x86-64 (AVX2/AVX-512) and ARM64 (NEON/SVE2) for a fixed compiler version. Parallel reductions (`logsumexp` on a tensor, `sum_powers_faulhaber` over a batch) use a fixed pairwise tree whose shape depends only on `n`, never on the thread count.
- Accuracy targets (design targets verified by the golden tests of section 14, not guarantees of the hardware): `exp`-class, `gamma`, `erf`, `expit`, `logit` `<= 2 ulp`, `erfc` `<= 3 ulp` (`gamma`, `gammaln`, `erf`, `erfc` delegate to the verified kernels of [`std-numerics-library.md`](std-numerics-library.md) Section 19, whose measured maxima are `1.67`, `2.52`, `1.19`, `2.69` ulp); Bessel/Airy/Struve `<= 8 ulp` for `|x| <= 1000`, relative error `<= 1e-13` beyond; elliptic and Carlson integrals `<= 4 ulp`; incomplete gamma/beta `<= 1e-14` relative; `hyp2f1`/`hyp1f1` `<= 1e-12` relative away from the unit circle and Stokes lines (documented per row in section 11).

---

# 7. TAYLOR JETS, POWER-SERIES ALGEBRA & LAURENT SERIES

## 7.1 `TaylorJet`: truncated power-series arithmetic

`TaylorJet` (referenced by `ExpansionCatalog::taylor_series`) is the value type of forward-mode Taylor arithmetic: a pair `(x0, c[0..=N])` representing `sum_k c[k] (x - x0)^k + O((x - x0)^{N+1})`, with `c[k] = f^{(k)}(x0) / k!`. A user function written against `TaylorJet` is differentiated to order `N` in one forward pass at `O(N^2)` per multiplication (no symbolic expansion, no finite differences).

```vetra
$struct: TaylorJet {
    float64 x0;
    $arr[float64] c;                                   # c[k] = f^(k)(x0) / k!; length N + 1

    $mtd:"variable"(float64 x0, u32 order_N) -> TaylorJet;            # c = [x0, 1, 0, ...]
    $mtd:"constant"(float64 v, u32 order_N) -> TaylorJet;
    $mtd:"degree"() -> u32;
    $mtd:"add"(&TaylorJet o) -> TaylorJet;                 # O(N)
    $mtd:"neg"() -> TaylorJet;
    $mtd:"mul"(&TaylorJet o) -> TaylorJet;                 # truncated Cauchy product, O(N^2)
    $mtd:"div"(&TaylorJet o) -> Result[TaylorJet, SeriesApproxError];   # ERR_SERIES_APPROX_POLE_ON_INTERVAL if o.c[0] == 0
    $mtd:"exp"() -> TaylorJet;
    $mtd:"ln"() -> Result[TaylorJet, SeriesApproxError];     # c[0] > 0 required
    $mtd:"powf"(float64 alpha) -> Result[TaylorJet, SeriesApproxError];
    $mtd:"sqrt"() -> Result[TaylorJet, SeriesApproxError];
    $mtd:"sin_cos"() -> (TaylorJet sin, TaylorJet cos);      # coupled recurrence, one pass
    $mtd:"atan"() -> TaylorJet;
    $mtd:"derivative"() -> TaylorJet;                        # drops one order of accuracy
    $mtd:"eval"(float64 x) -> float64;                     # Horner, O(N)
}
```

The recurrences used by the kernels (`a`, `b` input jets, `e`, `l`, `s`, `c` output jets, all `O(N^2)` total):

| Operation | Recurrence for `k = 0..N` | Requirement |
| :--- | :--- | :--- |
| Product `a*b` | `p_k = sum_{i=0}^{k} a_i b_{k-i}` | none |
| Quotient `a/b` | `q_k = (a_k - sum_{i=1}^{k} b_i q_{k-i}) / b_0` | `b_0 != 0` |
| `e = exp(a)` | `e_0 = exp(a_0)`, `e_k = (1/k) sum_{j=1}^{k} j a_j e_{k-j}` | none |
| `l = ln(a)` | `l_0 = ln(a_0)`, `l_k = (a_k - (1/k) sum_{j=1}^{k-1} j l_j a_{k-j}) / a_0` | `a_0 > 0` |
| `p = a^alpha` | `p_0 = a_0^alpha`, `p_k = (1/(k a_0)) sum_{j=1}^{k} (alpha j - (k - j)) a_j p_{k-j}` | `a_0 > 0` (or `alpha` integer) |
| `r = sqrt(a)` | `p = a^{1/2}` special case; `r_k = (a_k - sum_{j=1}^{k-1} r_j r_{k-j}) / (2 r_0)` | `a_0 > 0` |
| `(s, c) = (sin a, cos a)` | `s_k = (1/k) sum_{j=1}^{k} j a_j c_{k-j}`, `c_k = -(1/k) sum_{j=1}^{k} j a_j s_{k-j}` | none |
| `t = atan(a)` | `d = 1 + a*a` (product), `t_k = (k a_k - sum_{j=1}^{k-1} j t_j d_{k-j}) / (k d_0)` | none |

Composition `f(g(x))` of two jets uses Brent-Kung (`O(N^2 sqrt(N))`) for `N > 32` and the Horner-by-Cauchy-product method (`O(N^3)`) below; `series_revert` uses the Lagrange inversion formula `[x^n] f^{-1}(x) = (1/n) [w^{n-1}] (w / f(w))^n` (valid when `f(0) = 0`, `f'(0) != 0`; `c[1] == 0` returns `ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM`).

## 7.2 Radius of convergence, truncation bounds and economisation

| Quantity | Formula / method | Notes |
| :--- | :--- | :--- |
| Cauchy–Hadamard radius | `1/R = limsup |c_k|^{1/k}` | `radius_of_convergence` is `None` when the jet is too short to certify; the estimate from the last 8 coefficients is reported with its Domb–Sykes slope as `estimated_radius_R` (state `$state_series_jet_propagating`). |
| Ratio / Domb–Sykes | `c_k / c_{k-1} ~ (1/R)(1 - (1+g)/k)` | Linear fit of the ratio against `1/k` gives `R` and the singularity exponent `g`. |
| Cauchy estimate | `|c_k| <= M(r) / r^k`, `M(r) = max_{|z-x0|=r} |f|` | Used to bound the tail of complex-analytic functions. |
| Lagrange remainder | `|R_N(x)| <= M_{N+1} |x - x0|^{N+1} / (N+1)!` | `M_{N+1} >= max |f^{(N+1)}|` on the interval is supplied by the caller. |
| Alternating tail | `|R_N| <= |c_{N+1} (x - x0)^{N+1}|` when terms decrease in magnitude | Checked by `eval_maclaurin_approx`. |
| Economisation | replace `x^k` by the Chebyshev polynomial identity `x^k = 2^{1-k} T_k + ...`, drop trailing `T_j` while the sum of dropped `|a_j|` stays `<= drop_tol` | `economize_chebyshev`; the result has degree `<= N`, error `<= drop_tol + R_N`. |

Additional canonical expansions (beyond the table of section 1.2); every row is checked by the `$test` in section 14:

| Function | Series (first terms) | Radius |
| :--- | :--- | :---: |
| `tan x` | `x + x^3/3 + 2x^5/15 + 17x^7/315 + 62x^9/2835 + ...` | `pi/2` |
| `tanh x` | `x - x^3/3 + 2x^5/15 - 17x^7/315 + ...` | `pi/2` |
| `sec x` | `1 + x^2/2 + 5x^4/24 + 61x^6/720 + ...` (Euler numbers) | `pi/2` |
| `arcsin x` | `x + x^3/6 + 3x^5/40 + 5x^7/112 + ...` | `1` |
| `W(x)` (Lambert, principal) | `sum_{n>=1} (-n)^{n-1} x^n / n!` | `1/e` |
| `erf x` | `(2/sqrt(pi)) sum_{k>=0} (-1)^k x^{2k+1} / (k! (2k+1))` | `inf` |
| `J_0(x)` | `sum_{k>=0} (-1)^k (x/2)^{2k} / (k!)^2` | `inf` |
| `1/Gamma(x)` | `x + gamma x^2 + (gamma^2/2 - pi^2/12) x^3 + ...` | `inf` |

## 7.3 `LaurentSeries` and residues

`LaurentSeries` stores `c_k` for `k in [-m, N]` around `z0`. `residue_c_minus_1` returns `c_{-1}`; for a pole of known order `p`, `ExpansionCatalog::laurent_at_pole(f_jet, z0, p, N)` multiplies by `(z - z0)^p`, Taylor-expands the regular part in one jet pass and shifts the index, so no contour integral is needed. When `p` is unknown the contour method `c_k = (1/(2 pi i)) oint f(z) (z - z0)^{-k-1} dz` is evaluated with the trapezoid rule on `M = 64` points of a circle of radius `r` (exponentially convergent for analytic annuli), at `O(M N)` cost. A pole on the circle gives `ERR_SERIES_APPROX_POLE_ON_INTERVAL`.

```vetra
# Taylor jets: differentiate g(x) = exp(x) - sin(x)/x to order 6 at x0 = 0.5 in one forward pass.
$fn:"g_demo"(TaylorJet x) -> Result[TaylorJet, SeriesApproxError] {
    $var: auto sc <- x.sin_cos();
    $var: TaylorJet q <- sc.sin.div(&x)?;               # ERR_SERIES_APPROX_POLE_ON_INTERVAL if x.c[0] == 0
    $ret x.exp().add(&q.neg());
}

$fn:"jet_demo"() -> Result[float64, SeriesApproxError] {
    $var: TaylorJet x <- TaylorJet::variable(0.5, 6u);
    $var: TaylorJet y <- g_demo(x)?;
    # y.c[k] = g^(k)(0.5) / k!, so the third derivative is 3! * y.c[3]
    $ret 6.0 * y.c[3];
}
```

---

# 8. SEQUENCE TRANSFORMATIONS, CONVERGENCE ACCELERATION & SUMMATION FORMULAS

## 8.1 Convergence tests (`test_series_convergence`)

| Test | Condition | Verdict |
| :--- | :--- | :--- |
| `n`-th term | `lim a_n != 0` | Divergent |
| Ratio (d'Alembert) | `L = lim |a_{n+1}/a_n|` | `L < 1` absolutely convergent, `L > 1` divergent, `L == 1` inconclusive |
| Root (Cauchy) | `L = limsup |a_n|^{1/n}` | same thresholds, strictly stronger than the ratio test |
| Raabe | `R = lim n (|a_n/a_{n+1}| - 1)` | `R > 1` convergent, `R < 1` divergent |
| Gauss | `|a_n/a_{n+1}| = 1 + h/n + O(n^{-1-e})` | `h > 1` convergent, `h <= 1` divergent |
| Integral | `a_n = f(n)`, `f` positive decreasing | converges iff `int_1^inf f` finite; remainder `int_{N+1}^inf f <= R_N <= int_N^inf f` |
| Comparison / limit comparison | `a_n / b_n -> c in (0, inf)` | same class as `sum b_n` |
| Leibniz | `a_n` decreasing to 0, alternating | convergent; `|S - S_N| <= |a_{N+1}|` |
| Dirichlet / Abel | bounded partial sums times monotone null sequence | conditionally convergent |
| Condensation (Cauchy) | `a_n` decreasing | `sum a_n` and `sum 2^k a_{2^k}` have the same class |

The numerical limit for the ratio/root tests is estimated from `n = 2^8 .. 2^16` by Richardson extrapolation of `|a_{n+1}/a_n|`; `InconclusiveHigherOrder` is returned (no error) when `|L - 1| < 1e-6` and Raabe/Gauss do not decide.

## 8.2 Sequence transformations and their domains

| Method | Formula | Best for | Cost |
| :--- | :--- | :--- | :--- |
| Aitken `Delta^2` | `A_n = S_n - (S_{n+1} - S_n)^2 / (S_{n+2} - 2 S_{n+1} + S_n)` | linearly convergent `S_n - S ~ r^n` | `O(1)` per term |
| Shanks `e_k` | ratio of Hankel determinants of `S_n .. S_{n+2k}`; `e_1 =` Aitken | sums of `k` exponentials | `O(k^3)` direct, `O(k^2)` via Wynn |
| Wynn epsilon | `eps_{-1}^{(n)} = 0`, `eps_0^{(n)} = S_n`, `eps_{k+1}^{(n)} = eps_{k-1}^{(n+1)} + 1 / (eps_k^{(n+1)} - eps_k^{(n)})`; even columns `eps_{2k}^{(n)} = e_k(S_n)` | linear + alternating | `O(m^2)` for `m` terms |
| Richardson | `R_n = (2^p S_{2n} - S_n) / (2^p - 1)` for `S_n = S + c n^{-p} + ...` | logarithmic convergence with known power `p` | `O(1)` per level |
| Levin `u` | `L_k^{(n)} = sum_{j=0}^{k} (-1)^j C(k,j) ((b+n+j)/(b+n+k))^{k-1} S_{n+j}/w_{n+j}  /  sum_j (-1)^j C(k,j) ((b+n+j)/(b+n+k))^{k-1} / w_{n+j}` with `w_n = (b+n) a_n` | logarithmic (`zeta(2)`-like) and mixed | `O(k)` per column |
| Levin `t` / `v` | `w_n = a_n` (`t`), `w_n = a_n a_{n+1} / (a_n - a_{n+1})` (`v`) | alternating (`t`), both (`v`) | `O(k)` |
| Euler / van Wijngaarden | repeated averaging of partial sums of an alternating series | alternating, monotone terms | `O(m^2)` |
| Cohen–Villegas–Zagier | Chebyshev-weighted sum, error `~ (3 + 2 sqrt(2))^{-n}` after `n` terms | alternating `sum (-1)^k a_k` with `a_k` a moment sequence | `O(n)` |
| Euler–Maclaurin | `sum_{k=a}^{b} f(k) = int_a^b f + (f(a) + f(b))/2 + sum_{j=1}^{p} B_{2j}/(2j)! (f^{(2j-1)}(b) - f^{(2j-1)}(a)) + R_p` | smooth `f` (tail sums, `zeta`, `psi`) | `O(p)` after one integral |
| Padé-Borel | Borel transform `B(t) = sum a_k t^k / k!`, Padé `[L/M]`, Laplace integral | divergent asymptotic series | `O(n^3)` |

`approximate_infinite_series` selects the accelerator from the measured convergence class when `method` is the sentinel `InfiniteSumAccel::Auto`; the enum values `Auto`, `CohenVillegasZagier` and `Richardson` are appended to `InfiniteSumAccel` (declaration in section 2.2).

**Worked numbers (reproduced by the `$test` of section 14).**
- `ln 2 = 1 - 1/2 + 1/3 - ...`: the 9th raw partial sum is `0.7456349206`, error `5.2e-2`; Wynn `eps_8` built from the same nine partial sums is `0.69314733235`, error `1.5e-7`; Cohen–Villegas–Zagier with `n = 8` terms gives `0.6931471987`, error `1.8e-8`.
- `zeta(2) = sum 1/k^2`: Euler–Maclaurin with the default direct-sum cutoff `N = 10` (first nine terms summed directly), tail from `N = 10`, `p = 3` gives `1.6449340668808`, error `3.3e-11` (raw partial sum error `1.05e-1`).
- `H_100 = 5.187377517639621`; the asymptotic form `ln n + gamma + 1/(2n) - 1/(12 n^2)` gives `5.18737751755629`, the difference `8.3e-11` equals the next term `1/(120 n^4)`.

## 8.3 Closed-form power sums

`sum_powers_faulhaber(n, p) = (1/(p+1)) sum_{j=0}^{p} C(p+1, j) B_j n^{p+1-j}` uses the Bernoulli numbers with the convention **`B_1 = +1/2`** (the convention that makes the formula sum `1^p + ... + n^p`; with `B_1 = -1/2` the sum would run `0 .. n-1`). Exact check: `p = 4`, `n = 10` gives `25333`. `B_0 = 1`, `B_2 = 1/6`, `B_4 = -1/30`, `B_6 = 1/42`, `B_8 = -1/30`, `B_10 = 5/66`, `B_12 = -691/2730`; odd `B_j = 0` for `j >= 3`. The table is stored as exact `Ratio` pairs up to `B_60`; larger `p` returns `ERR_SERIES_APPROX_ORDER_TOO_LARGE`.

```vetra
$fn:"sum_powers_faulhaber_exact"(u64 n, u32 power_p) -> Result[u128, SeriesApproxError];   # ERR_SERIES_APPROX_OVERFLOW when the sum exceeds 2^128 - 1
$fn:"bernoulli_number"(u32 j) -> Result[(i128 num, u128 den), SeriesApproxError];           # exact, j <= 60
$fn:"cohen_villegas_zagier"(Fn[float64(u64)] a_k, u32 n_terms <- 24u) -> float64;
$fn:"aitken_delta2"(&$arr[float64] partial_sums) -> $arr[float64];
$fn:"wynn_epsilon"(&$arr[float64] partial_sums) -> WynnEpsilonTable;
$fn:"richardson_extrapolate"(&$arr[float64] seq, float64 p, float64 ratio <- 2.0) -> $arr[float64];

$struct: WynnEpsilonTable {
    $arr[$arr[float64]] columns;                        # columns[0] = eps_{-1} (zeros), columns[1] = S_n, ...
    $mtd:"best_estimate"() -> (float64 value, float64 error_estimate);   # last even-column entry vs previous even column
}
```

```vetra
# Sum 1/k^2 exactly to ~1e-11 with Euler-Maclaurin and verify against pi^2/6
$fn:"zeta2_demo"() -> Result[float64, SeriesApproxError] {
    $var: SolverReport[float64] r <- SequenceSumEngine::euler_maclaurin_sum(|float64 k| 1.0 / (k * k), 1u64, 3u8);
    $ret r.value;                                       # 1.6449340668808 (pi^2/6 = 1.6449340668482)
}
```

---

# 9. CHEBYSHEV SERIES, MINIMAX (REMEZ), PADÉ & AAA RATIONAL APPROXIMATION

## 9.1 Chebyshev series (`ChebyshevSeries`)

`BarycentricChebyshev` is the evaluation form; `ChebyshevSeries` is the coefficient form `f(x) ~ sum_{k=0}^{n} a_k T_k(t)`, `t = (2x - (a+b))/(b-a)`, with `a_k` computed from the `n+1` Chebyshev points of the second kind `t_j = cos(pi j / n)` by a type-I DCT in `O(n log n)`. Evaluation uses Clenshaw's recurrence `b_k = a_k + 2 t b_{k+1} - b_{k+2}`, `f = b_0 - t b_1` (backward stable, `O(n)`). `fit_adaptive` doubles `n` (16, 32, 64, ... up to `2^20`) until the trailing 15% of coefficients fall below `tol * max|a_k|` ("chop"), then truncates; it returns `ERR_SERIES_APPROX_NOT_CONVERGED` if the limit is reached (non-smooth `f`).

```vetra
$struct: ChebyshevSeries {
    float64 a;  float64 b;
    $arr[float64] coeff;                                # a_0..a_n
    $mtd:"fit"(Fn[float64(float64)] f, float64 a, float64 b, u32 n) -> ChebyshevSeries;
    $mtd:"fit_adaptive"(Fn[float64(float64)] f, float64 a, float64 b, float64 tol <- 1e-13) -> Result[ChebyshevSeries, SeriesApproxError];
    $mtd:"eval_clenshaw"(float64 x) -> float64;
    $mtd:"derivative"() -> ChebyshevSeries;     # b_{k-1} = b_{k+1} + 2 k a_k
    $mtd:"antiderivative"() -> ChebyshevSeries;
    $mtd:"integrate_domain"() -> float64;       # Clenshaw-Curtis: 2 a_{2j}/(1-4j^2) summed over j
    $mtd:"roots"() -> Result[$arr[float64], SeriesApproxError];   # colleague-matrix eigenvalues, O(n^3), see std-linalg-decompositions
    $mtd:"to_power_series"() -> PowerSeries;    # ill-conditioned beyond n ~ 30; diagnostic only
}
```

Fact table: Chebyshev truncation error `<= sum_{k>n} |a_k|`; for `f` analytic inside the Bernstein ellipse with parameter `rho > 1`, `|a_k| = O(rho^{-k})`; the Lebesgue constant of Chebyshev nodes is `Lambda_n ~ (2/pi) ln n + 0.9625` (`n = 32` gives `3.17`), whereas equispaced nodes give `Lambda_n ~ 2^{n+1} / (e n ln n)`, the origin of the Runge phenomenon on `1/(1+25x^2)`. Barycentric weights for second-kind Chebyshev points are `w_j = (-1)^j` with `w_0` and `w_n` halved; `p(x) = (sum_j w_j f_j / (x - x_j)) / (sum_j w_j / (x - x_j))`, evaluation `O(n)`, stable.

## 9.2 Minimax approximation (`minimax_remez`)

By the Chebyshev equioscillation theorem the best degree-`n` polynomial approximation to continuous `f` on `[a, b]` is the unique `p` whose error `e = f - p` attains `+-E` with alternating sign at `n + 2` points. The Remez exchange loop: (1) start from the Chebyshev extrema; (2) solve the linear system `f(x_i) - p(x_i) = (-1)^i E`, `i = 0..n+1`, for the coefficients and `E`; (3) locate the `n + 2` extrema of `e` (golden-section on each sign interval) and exchange; (4) stop when `(max|e| - |E|) / |E| < 1e-6` (de la Vallée Poussin: `|E| <= E_best <= max|e|`). Non-alternating extrema (flat `f`, degree too high for the working precision) give `ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA`. Rational minimax `[m/k]` uses the same exchange with the nonlinear system solved by a Newton step (`minimax_remez_rational`).

Closed-form reference: the best linear approximation of `e^x` on `[0, 1]` is `p(x) = (e - 1) x + c`, `c = (1 + (e-1)(1 - ln(e-1))) / 2 = 0.8940665837`, with `E = 0.1059334163` attained at `x = 0, ln(e-1), 1`. The `$test` of section 14 asserts these numbers.

## 9.3 Padé approximants

`pade_from_series(s, L, M)` returns `[L/M]` with `q_0 = 1`: the denominator solves the Toeplitz system `sum_{j=1}^{M} q_j c_{L+i-j} = -c_{L+i}`, `i = 1..M` (LU with partial pivoting; Levinson when the matrix is genuinely Toeplitz), then `p_i = sum_{j=0}^{min(i,M)} q_j c_{i-j}`. A singular system (defect) triggers the `[L-1/M-1]` reduction; if all reductions fail the call returns `ERR_SERIES_APPROX_SINGULAR_PADE`. Example: `[2/2]` of `e^x` is `(1 + x/2 + x^2/12) / (1 - x/2 + x^2/12)`, error `x^5/720` at leading order; `[2/1]` of `ln(1+x)` is `x (6 + x) / (6 + 4x)`. Padé poles may land inside the data interval ("Froissart doublets"); `PadeRational::spurious_poles(tol)` lists pole/zero pairs closer than `tol`.

## 9.4 AAA (adaptive Antoulas–Anderson) rational approximation

```vetra
$fn:"unit_circle_samples"(u64 n, float64 radius <- 1.0) -> $arr[cmplx-float64];   # radius * exp(2 pi i j / n), j = 0..n-1
```

AAA builds a barycentric rational `r(z) = (sum_j w_j f_j / (z - z_j)) / (sum_j w_j / (z - z_j))` by greedy selection: at each step the sample with the largest residual `|f(Z_i) - r(Z_i)|` becomes a support point, and `w` is the right singular vector of the Loewner matrix `A_{ij} = (F_i - f_j) / (Z_i - z_j)` for the smallest singular value (`$state_series_aaa_loewner_svd`). Stops at `max_j residual <= tol * max|F|` (default `1e-13`) or degree 100; `LoewnerMatrixSingular` is raised when all sample values are identical constants of zero variance. Poles/residues come from a generalised eigenproblem of size `m + 1`. A sample point coinciding with a pole of `f` gives `ERR_SERIES_APPROX_POLE_ON_INTERVAL`.

```vetra
# Remez minimax of exp on [0,1], then check the equioscillation level
$fn:"remez_demo"() -> Result[float64, SeriesApproxError] {
    $var: auto lam_1 <- $lambda(float64 x): exp(x);
    $var: auto r <- RationalApprox::minimax_remez(lam_1, 0.0, 1.0, 1u)?;
    # r.best_poly.coeffs = [0.8940665837, 1.7182818285], r.max_err_E = 0.1059334163
    $ret r.max_err_E;
}

# AAA on 400 samples of tan(z) on the circle |z| = 3 (encloses the poles +-pi/2): recovers them
$fn:"aaa_poles_demo"() -> Result[$arr[cmplx-float64], SeriesApproxError] {
    $var: $arr[cmplx-float64] z <- unit_circle_samples(400u, 3.0);
    $var: $arr[cmplx-float64] f <- z.map(|cmplx-float64 w| sin(w) / cos(w));
    $var: AaaRational r <- RationalApprox::aaa(&z, &f, 1e-13)?;
    $var: auto pr <- r.poles_and_residues();
    $ret pr.poles;
}
```

---

# 10. INTERPOLATION & SPLINES — FULL `scipy.interpolate` SURFACE

## 10.1 Mathematical definitions fixed by this library

| Method | Definition | Complexity | Boundary / parameters |
| :--- | :--- | :--- | :--- |
| Piecewise-linear | `s(x) = y_i + (x - x_i)(y_{i+1} - y_i)/(x_{i+1} - x_i)` | build `O(n)`, eval `O(log n)` | `x` strictly increasing (`ERR_SERIES_APPROX_KNOTS_NOT_INCREASING`) |
| Cubic spline | `C^2` piecewise cubic, tridiagonal system for the second derivatives | build `O(n)`, eval `O(log n)` | `NaturalZeroSecondDeriv` `s''(x_0) = s''(x_n) = 0`; `ClampedFirstDeriv` `s'` given; `NotAKnot` third derivative continuous at `x_1`, `x_{n-1}` (default; needs `n >= 4`); `Periodic` `y_0 == y_n` |
| PCHIP | `C^1`, shape preserving; Fritsch–Carlson / Fritsch–Butland harmonic-mean slopes `d_i = (w_1 + w_2) / (w_1/m_{i-1} + w_2/m_i)` | `O(n)` | zero slope at local extrema; monotone data stays monotone |
| Akima / makima | `C^1`, slopes from a weighted average `d_i = (|m_{i+1} - m_i| m_{i-1} + |m_{i-1} - m_{i-2}| m_i) / (...)`; makima adds `|m_{i-1}| + |m_i|` | `O(n)` | local (no ringing) |
| B-spline | `S(x) = sum c_i B_{i,k}(x)`, de Boor recurrence `B_{i,k} = (x - t_i)/(t_{i+k} - t_i) B_{i,k-1} + (t_{i+k+1} - x)/(t_{i+k+1} - t_{i+1}) B_{i+1,k-1}` | eval `O(k^2)` | knot vector non-decreasing; `len(t) = len(c) + k + 1` |
| Smoothing spline | minimise `sum w_i (y_i - s(x_i))^2 + lambda int s''(x)^2 dx` (Reinsch); default `lambda` by GCV | `O(n)` banded | `lam <- None` selects GCV |
| FITPACK `UnivariateSpline` | minimise knots subject to `sum (w (y - s))^2 <= s` | iterative | `s = 0` interpolates, default `s = len(w)` |
| RBF | `s(x) = sum lambda_i phi(|x - x_i|) + poly(x)`; `phi` in `ThinPlateSpline` `r^2 ln r`, `Gaussian` `exp(-(eps r)^2)`, `Multiquadric` `sqrt(1 + (eps r)^2)`, `PolyharmonicSpline3` `r^3` | fit `O(n^3)`, eval `O(n)` (neighbour mode `O(k)`) | `smooth` adds `smooth * I` to the system; kernel needs polynomial degree `>= 1` for conditionally positive definite kernels |
| Kriging / GP | posterior mean `k_*^T (K + sigma^2 I)^{-1} y`, variance `k_{**} - k_*^T (K + sigma^2 I)^{-1} k_*` | fit `O(n^3)` Cholesky | `noise_var >= 1e-12` else `ERR_SERIES_APPROX_INVALID_PARAMETER` |

Evaluation outside the knot range: `extrapolate <- true` continues the end polynomial piece (cubic splines) or the end Padé/B-spline basis; `false` returns `nan`; `bounds_error <- true` (`Interp1d` only) returns `ERR_SERIES_APPROX_DOMAIN`. Execution class: build and eval are COMPUTE; `RBFInterpolator::new`/`kriging_gp_fit` expose `*_async` forms (section 6).

## 10.2 `scipy.interpolate` public-API triage (module index of SciPy 1.14/1.15)

| SciPy symbol | Vetra item | Status |
| :--- | :--- | :--- |
| `interp1d` | `Interp1d` | legacy facade, kept for migration; new code uses `CubicSpline`/`make_interp_spline` |
| `interp2d` | none | removed in SciPy 1.14; N-A (replaced by `RectBivariateSpline`, `RegularGridInterpolator`) |
| `CubicSpline`, `CubicHermiteSpline`, `PchipInterpolator`, `Akima1DInterpolator`, `BarycentricInterpolator`, `KroghInterpolator`, `FloaterHormannInterpolator`, `AAA` | classes of sections 3.1/5.1/10.3, `AaaRational` | COVERED / ADDED |
| `pchip_interpolate`, `barycentric_interpolate`, `krogh_interpolate` | `$fn` wrappers (10.3) | ADDED |
| `PPoly`, `BPoly`, `NdPPoly`, `BSpline`, `NdBSpline` | classes; `PPoly::from_spline`, `BPoly::from_derivatives`, `BPoly::from_power_basis` | COVERED / ADDED |
| `make_interp_spline`, `make_lsq_spline`, `make_smoothing_spline`, `make_splrep`, `make_splprep` | `BSpline::` statics | COVERED / ADDED |
| `splrep`, `splprep`, `splev`, `splint`, `sproot`, `spalde`, `splder`, `splantider`, `insert` | `Fitpack` function family (10.3) | ADDED |
| `bisplrep`, `bisplev`, `dblint` | `Fitpack::bisplrep`, `bisplev`, `dblint` | ADDED |
| `UnivariateSpline`, `InterpolatedUnivariateSpline`, `LSQUnivariateSpline` | `UnivariateSpline`, `InterpolatedUnivariateSpline`, `LSQUnivariateSpline` | COVERED / ADDED |
| `BivariateSpline`, `SmoothBivariateSpline`, `LSQBivariateSpline`, `RectBivariateSpline`, `RectSphereBivariateSpline`, `LSQSphereBivariateSpline`, `SmoothSphereBivariateSpline` | same class names | COVERED (first five) / ADDED (sphere variants) |
| `RegularGridInterpolator`, `interpn`, `LinearNDInterpolator`, `NearestNDInterpolator`, `CloughTocher2DInterpolator`, `griddata`, `RBFInterpolator`, `Rbf`, `NdPPoly` | classes / `InterpolateOps` | COVERED; legacy `Rbf` N-A (superseded by `RBFInterpolator`) |
| `lagrange`, `approximate_taylor_polynomial`, `pade` | `InterpolateOps::lagrange`, `approximate_taylor_polynomial`, `pade` | COVERED / ADDED |
| `splmake`, `spleval`, `spline` | none | removed in SciPy 0.19+; N-A |

## 10.3 Added signatures

```vetra
$enum: InterpExtrapolation { Extrapolate, ReturnNaN, Periodic, Error }
$enum: PiecewisePolyBasis  { Power, Bernstein }

$struct: FitpackSpline {                                # (t, c, k) triple of splrep
    $arr[float64] t;  $arr[float64] c;  u32 k;
}

$cls: "Fitpack" {
    $static $method: "splrep"(&$arr[float64] x, &$arr[float64] y, Option[&$arr[float64]] w <- None, u32 k <- 3u, float64 s <- -1.0) -> Result[FitpackSpline, SeriesApproxError];
    $static $method: "splprep"(&$arr[$arr[float64]] u_coords, u32 k <- 3u, float64 s <- -1.0) -> Result[(FitpackSpline, $arr[float64] u), SeriesApproxError];   # parametric curve
    $static $method: "splev"(&$arr[float64] x, &FitpackSpline tck, u32 der <- 0u, Option[bool] ext <- None) -> $arr[float64];
    $static $method: "splint"(float64 a, float64 b, &FitpackSpline tck) -> float64;
    $static $method: "sproot"(&FitpackSpline tck) -> $arr[float64];
    $static $method: "spalde"(float64 x, &FitpackSpline tck) -> $arr[float64];     # all derivatives 0..k at x
    $static $method: "splder"(&FitpackSpline tck, u32 n <- 1u) -> FitpackSpline;
    $static $method: "splantider"(&FitpackSpline tck, u32 n <- 1u) -> FitpackSpline;
    $static $method: "insert"(float64 x, &FitpackSpline tck, u32 m <- 1u) -> FitpackSpline;   # Boehm knot insertion
    $static $method: "bisplrep"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] z, u32 kx <- 3u, u32 ky <- 3u, float64 s <- -1.0) -> Result[$arr[float64], SeriesApproxError];
    $static $method: "bisplev"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] tck) -> Mat[float64];
    $static $method: "dblint"(float64 xa, float64 xb, float64 ya, float64 yb, &$arr[float64] tck) -> float64;
}

$fn:"pchip_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x, u32 der <- 0u) -> $arr[float64];
$fn:"barycentric_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x) -> $arr[float64];
$fn:"krogh_interpolate"(&$arr[float64] xi, &$arr[float64] yi, &$arr[float64] x, u32 der <- 0u) -> $arr[float64];   # Hermite data: repeated xi
$fn:"approximate_taylor_polynomial"(Fn[float64(float64)] f, float64 x, u32 degree, float64 scale, Option[u32] order <- None) -> Polynomial[float64];
$fn:"make_splrep"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u, float64 s <- 0.0, Option[&$arr[float64]] t <- None) -> Result[BSpline, SeriesApproxError];
$fn:"make_splprep"(&$arr[$arr[float64]] x, u32 k <- 3u, float64 s <- 0.0) -> Result[(BSpline, $arr[float64] u), SeriesApproxError];

$cls: "PPolyOps" {
    $static $method: "from_spline"(&BSpline tck) -> PPoly;
    $static $method: "from_bernstein_basis"(&BPoly bp) -> PPoly;
    $static $method: "from_derivatives"(&$arr[float64] xi, &$arr[$arr[float64]] yi, Option[&$arr[i64]] orders <- None) -> BPoly;   # Hermite
    $static $method: "solve"(&PPoly pp, float64 y <- 0.0, bool discontinuity <- true, bool extrapolate <- true) -> $arr[float64];
    $static $method: "roots"(&PPoly pp, bool discontinuity <- true, bool extrapolate <- true) -> $arr[float64];
    $static $method: "extend"($mut PPoly pp, &Mat[float64] c, &$arr[float64] x) -> void;
}

$cls: "FloaterHormannInterpolator" {
    $static $method: "new"(&$arr[float64] points, &$arr[float64] values, u32 d <- 3u) -> Result[FloaterHormannInterpolator, SeriesApproxError];   # barycentric rational, no real poles
    $mtd: "eval"(&$arr[float64] x) -> $arr[float64];
}

$cls: "UnivariateSpline" {
    $static $method: "new"(&$arr[float64] x, &$arr[float64] y, Option[&$arr[float64]] w <- None, u32 k <- 3u, Option[float64] s <- None) -> Result[UnivariateSpline, SeriesApproxError];
    $mtd: "eval"(&$arr[float64] x, u32 nu <- 0u) -> $arr[float64];
    $mtd: "derivative"(u32 n <- 1u) -> UnivariateSpline;
    $mtd: "antiderivative"(u32 n <- 1u) -> UnivariateSpline;
    $mtd: "integral"(float64 a, float64 b) -> float64;
    $mtd: "roots"() -> $arr[float64];
    $mtd: "get_knots"() -> $arr[float64];
    $mtd: "get_residual"() -> float64;
    $mtd: "set_smoothing_factor"(float64 s) -> void;
}
$cls: "InterpolatedUnivariateSpline" { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u) -> Result[UnivariateSpline, SeriesApproxError]; }
$cls: "LSQUnivariateSpline"          { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] t, u32 k <- 3u) -> Result[UnivariateSpline, SeriesApproxError]; }
```

```vetra
# Smooth noisy samples, then integrate and locate zeros with one spline object.
$fn:"spline_workflow"(&$arr[float64] t, &$arr[float64] y) -> Result[(float64 area, $arr[float64] zeros), SeriesApproxError] {
    $var: UnivariateSpline s <- UnivariateSpline::new(t, y, None, 3u, Some(0.05 * t.len() as float64))?;
    $ret (s.integral(t[0], t[t.len() - 1u]), s.roots());
}
```

---

# 11. SPECIAL FUNCTIONS — ALGORITHMS, IDENTITIES, ACCURACY & FULL `scipy.special` TRIAGE

## 11.1 Algorithm per family

| Family | Algorithm used by `$std::advmath::special` | Domain notes | Design accuracy |
| :--- | :--- | :--- | :--- |
| `gamma`, `gammaln`, `loggamma`, `rgamma`, `gammasgn` | Lanczos (`g = 7`, `n = 9`) for `x in (0.5, 140)`, reflection `Gamma(x)Gamma(1-x) = pi / sin(pi x)` for `x < 0.5`, Stirling series `ln Gamma(x) ~ (x - 1/2) ln x - x + (1/2) ln(2 pi) + sum_k B_{2k} / (2k(2k-1) x^{2k-1})` for `x >= 15` | poles at `0, -1, -2, ...` return `+-inf` (`gamma`) / `+inf` (`gammaln`); `gamma(x)` overflows for `x > 171.62`; `loggamma` is the complex principal branch | `<= 2 ulp` |
| `digamma`/`psi`, `polygamma(n, x)` | recurrence `psi(x+1) = psi(x) + 1/x` up to `x >= 6`, then `psi(x) ~ ln x - 1/(2x) - sum B_{2k}/(2k x^{2k})`; reflection `psi(1-x) - psi(x) = pi cot(pi x)`; `polygamma` via Hurwitz zeta `psi^{(n)}(x) = (-1)^{n+1} n! zeta(n+1, x)` | `psi(1) = -gamma = -0.5772156649015329` | `<= 3 ulp` |
| `zeta`, `zetac`, Hurwitz `zeta(s, q)` | Euler–Maclaurin with `N = 12` direct terms and 8 Bernoulli corrections; functional equation for `Re s < 0`; `zetac(s) = zeta(s) - 1` accurate for large `s` | `zeta(2) = pi^2/6`, `zeta(-1) = -1/12`, pole at `s = 1` | `<= 2 ulp` |
| `beta`, `betaln`, `betainc`, `betaincinv`, `gammainc`, `gammaincc`, `gammaincinv`, `gammainccinv` | series for small `x`, Lentz continued fraction for large `x` (section 4.1), `ln B(a,b) = ln Gamma(a) + ln Gamma(b) - ln Gamma(a+b)`; inverses by Halley iteration from the Temme/Wilson-Hilferty start | `a, b > 0`, `x in [0, 1]` | `<= 1e-14` rel. |
| `erf`, `erfc`, `erfcx`, `erfi`, `erfinv`, `erfcinv`, `dawsn`, `wofz`, `voigt_profile` | W. J. Cody rational minimax for `erf`/`erfc` (three ranges), `erfcx(x) = exp(x^2) erfc(x)` continued fraction for `x > 26`, Humlíček/Weideman `w(z)`; `erfinv` initial guess (Giles) plus two Newton steps; `voigt_profile(x, sigma, gamma) = Re w((x + i gamma)/(sigma sqrt 2)) / (sigma sqrt(2 pi))` | `erf(1) = 0.8427007929497149`, `erfinv(0.5) = 0.4769362762044699`; `erfinv(+-1) = +-inf` | `<= 2 ulp` |
| `jv`, `yv`, `iv`, `kv` (`bessel_j/y/i/k`), `jve`, `yve`, `ive`, `kve`, `hankel1/2`, `spherical_jn/yn/in/kn` | power series `|x| < 2`, Miller backward recurrence for `J_nu` of integer order, Temme's method for `Y_nu`, `K_nu` near `x -> 0`, Hankel asymptotic expansion `J_nu(x) ~ sqrt(2/(pi x)) (P cos chi - Q sin chi)` for `x > max(25, nu^2/2)`, uniform (Debye) expansion for large order | `Y_nu(x)` and `K_nu(x)` require `x > 0` (else `nan` / `-inf` at `0`); `I_nu`, `K_nu` have scaled variants `e^{-|x|} I_nu`, `e^x K_nu` to avoid overflow | `<= 8 ulp`, `|x| <= 1000` |
| `ai_zeros`, `airy`, `airye`, `itairy` | Maclaurin series `|x| < 5`, Bessel-function relation `Ai(x) = (1/pi) sqrt(x/3) K_{1/3}(2 x^{3/2} / 3)` for `x > 0`, `J_{+-1/3}` form for `x < 0` | `Ai(0) = 0.3550280538878172`; `ai_zeros(n)` via Newton on asymptotic starts | `<= 4 ulp` |
| `ellipk`, `ellipkm1`, `ellipe`, `ellipkinc`, `ellipeinc`, `ellipj`, `elliprc/rd/rf/rg/rj` | arithmetic–geometric mean for complete integrals, Carlson symmetric duplication for `R_C, R_D, R_F, R_G, R_J` and incomplete forms, descending Landen transformation for `ellipj` | parameter `m = k^2 in (-inf, 1]` (scipy convention; `ellipk(0.5) = 1.8540746773013717`, `ellipe(0.5) = 1.3506438810476755`); `ellipk(1) = +inf` | `<= 4 ulp` |
| `lambertw` (`lambert_w`) | principal and `k = -1` branches by Halley iteration `w_{n+1} = w_n - (w e^w - z) / (e^w (w+1) - (w+2)(w e^w - z)/(2w+2))` from series/asymptotic starts; branch point `z = -1/e` | `W_0(1) = 0.5671432904097838` (Omega constant); real branch `-1` only for `z in [-1/e, 0)`; other `k` complex; invalid `k` returns `ERR_SERIES_APPROX_NO_BRANCH` | `<= 2 ulp` |
| `hyp2f1`, `hyp1f1`, `hyperu`, `hyp0f1`, `HypergeometricPfq` | power series `|z| < 0.9`, Pfaff/Euler transformations, `z -> 1/z`, `z -> 1 - z` connection formulas, Gauss summation at `z = 1`; `hyp1f1` Kummer transformation `1F1(a;b;z) = e^z 1F1(b-a;b;-z)` | integer `c <= 0` is a pole unless the series terminates | `<= 1e-12` rel. |
| `eval_legendre`, `eval_chebyt/u/c/s`, `eval_jacobi`, `eval_gegenbauer`, `eval_laguerre`, `eval_genlaguerre`, `eval_hermite`, `eval_hermitenorm`, `eval_sh_*` | three-term recurrences (forward, `O(n)`), Jacobi for non-integer degree through `hyp2f1` | degree `n >= 0` | `<= n ulp` |
| `roots_legendre`, `roots_chebyt`, `roots_laguerre`, `roots_hermite`, `roots_jacobi`, `roots_gegenbauer`, `roots_genlaguerre`, `roots_sh_*` | Golub–Welsch (eigenvalues of the symmetric Jacobi matrix, weights `w_i = mu_0 v_{i,0}^2`); Glaser–Liu–Rokhlin `O(n)` for Legendre `n >= 150` | nodes ascending; weights sum to `mu_0` | nodes `<= 4 ulp` |
| `ndtr`, `log_ndtr`, `ndtri`, `ndtri_exp`, `bdtr`, `bdtrc`, `bdtri`, `nbdtr`, `pdtr`, `pdtrc`, `stdtr`, `stdtrit`, `chdtr`, `chdtrc`, `chdtri`, `fdtr`, `fdtrc`, `gdtr`, `gdtrc`, `kolmogorov`, `kolmogi`, `smirnov`, `smirnovi`, `owens_t`, `tklmbda`, `chndtr`, `nctdtr`, `nbdtrc`, `btdtr` | expressed through `gammainc`/`betainc`/`erfc`; `ndtri` Wichura AS 241; `kolmogorov` Marsaglia–Tsang–Wang | see `std-math-library.md` §probability and `std-advmath-combinatorics-prob-library.md` for the probability-object API | `<= 1e-13` rel. |
| `expit`, `logit`, `log_expit`, `softmax`, `log_softmax`, `logsumexp`, `entr`, `rel_entr`, `kl_div`, `huber`, `pseudo_huber`, `boxcox`, `boxcox1p`, `inv_boxcox`, `inv_boxcox1p`, `xlogy`, `xlog1py`, `exprel`, `cbrt`, `exp2`, `exp10`, `round`, `sindg`, `cosdg`, `tandg`, `cotdg`, `radian`, `cosm1`, `powm1` | direct formulas with the overflow-safe reformulations noted in 11.3 | see 11.3 | `<= 2 ulp` |
| `comb`, `perm`, `binom`, `factorial`, `factorial2`, `factorialk`, `stirling2`, `bernoulli`, `euler`, `poch`, `lmbda`, `jn_zeros`, `jnp_zeros`, `jnyn_zeros`, `jnjnp_zeros`, `y0_zeros`, `y1_zeros`, `fresnel_zeros`, `fresnelc_zeros`, `erf_zeros`, `ber/bei/ker/kei` + derivatives + zeros, `mathieu_*`, `pbdv/pbvv/pbwa`, `obl_*`, `pro_*`, `lpmv`, `lpn`, `lqn`, `lpmn`, `clpmn`, `sph_harm`/`sph_harm_y`, `struve`, `modstruve`, `itstruve0`, `it2struve0`, `itmodstruve0`, `wright_bessel`, `wrightomega`, `spence`, `fresnel`, `sici`, `shichi`, `exp1`, `expi`, `expn`, `dawsn` | per-function series/recurrences as in Zhang & Jin, *Computation of Special Functions*, and the Cephes library | `sph_harm_y(n, m, theta, phi)` takes `theta` = polar angle; the older `sph_harm(m, n, azimuth, polar)` swaps argument order and is not provided (N-A, argument-order trap) | `<= 1e-12` rel. |
| `seterr`, `geterr`, `errstate`, `SpecialFunctionWarning`, `SpecialFunctionError`, `get_include`, `loggamma` ufunc machinery | global errstate | N-A: no process-global floating-point mode (`$fenv` is scoped); errors are `Result` or NaN | n/a |

## 11.2 Identities enforced by the golden tests

| Identity | Tolerance |
| :--- | :--- |
| `Gamma(1/2)^2 = pi`, `Gamma(n+1) = n!` (`Gamma(5) = 24`), `Gamma(x+1) = x Gamma(x)` | `4 ulp` |
| `psi(1) = -gamma`, `psi(x+1) - psi(x) = 1/x` | `4 ulp` |
| `erf(x) + erfc(x) = 1`, `erf(-x) = -erf(x)`, `erfinv(erf(x)) = x` for `|x| < 5` | `4 ulp`, `1e-12` |
| `zeta(2) = pi^2/6`, `zeta(4) = pi^4/90`, `zeta(-1) = -1/12`, `zeta(0) = -1/2` | `4 ulp` |
| `W(x) e^{W(x)} = x`; `W_0(1) = 0.5671432904097838` | `4 ulp` |
| `J_0(0) = 1`, `J_0(1) = 0.7651976865579666`; Wronskian `J_nu Y_{nu+1} - J_{nu+1} Y_nu = -2/(pi x)` | `1e-13` |
| `E(m) K(1-m) + E(1-m) K(m) - K(m) K(1-m) = pi/2` (Legendre) | `1e-14` |
| `Ai(0) = 0.3550280538878172`, `Ai(x) Bi'(x) - Ai'(x) Bi(x) = 1/pi` | `1e-14` |
| `expit(logit(p)) = p` for `p in (1e-300, 1 - 1e-16)` | `4 ulp` |

## 11.3 Edge cases and overflow-safe forms

| Function | Edge | Behaviour |
| :--- | :--- | :--- |
| `logsumexp(a)` | empty input | `-inf`; all `-inf` gives `-inf`; any `+inf` gives `+inf`; `nan` propagates. Computed as `m + ln(sum exp(a_i - m))`, `m = max a_i` |
| `expit(x)` | `x -> -inf` | `expit(x) = exp(x) / (1 + exp(x))` for `x < 0`, `1 / (1 + exp(-x))` otherwise. No overflow anywhere. Values for `-745.13 < x < -708.4` are **subnormal** (`expit(-709) = 1.2e-308`), not zero; the result saturates to `0.0` only for `x <= -745.13` and to `1.0` for `x >= 36.74` (where `1 + e^{-x} == 1` in binary64) |
| `logit(p)` | `p = 0`, `p = 1`, outside `[0, 1]` | `-inf`, `+inf`, `nan` |
| `log_expit(x)` | large `|x|` | `-log1p(exp(-x))` for `x >= 0`, `x - log1p(exp(x))` for `x < 0`; never `ln(0)` |
| `entr(x)` / `rel_entr(x, y)` / `kl_div(x, y)` | `x = 0`, negative | `entr(0) = 0`, `entr(x < 0) = -inf`; `rel_entr(0, y >= 0) = 0`, `rel_entr(x > 0, 0) = +inf`; `kl_div(x, y) = x ln(x/y) - x + y` |
| `softmax(a)` | any | `exp(a - max a) / sum(...)`; sums to `1` within `2 ulp * n`; `nan` propagates |
| `gammaln(x)` | `x <= 0` integer | `+inf` |
| `gamma(x)` | `x > 171.62...` | `+inf` (overflow flag via `try_gamma` -> `ERR_SERIES_APPROX_DOMAIN`) |
| `comb(n, k)` | `k > n` or negative | `0`; exact mode returns `u128` with `ERR_SERIES_APPROX_OVERFLOW` above `2^128` |

## 11.4 Added special-function signatures

```vetra
$fn:"gamma"(float64 x) -> float64;                                 # poles -> +-inf, overflow -> +inf
$fn:"gammaln"(float64 x) -> float64;
$fn:"loggamma"(cmplx-float64 z) -> cmplx-float64;                  # principal branch, continuous on the cut plane
$fn:"rgamma"(float64 x) -> float64;                                # 1/Gamma(x), entire, zero at poles
$fn:"polygamma"(u32 n, float64 x) -> float64;
$fn:"beta"(float64 a, float64 b) -> float64;
$fn:"betaln"(float64 a, float64 b) -> float64;
$fn:"betaincinv"(float64 a, float64 b, float64 y) -> float64;
$fn:"gammaincinv"(float64 a, float64 y) -> float64;
$fn:"erfcx"(float64 x) -> float64;                                 # exp(x^2) erfc(x)
$fn:"erfi"(float64 x) -> float64;
$fn:"dawsn"(float64 x) -> float64;
$fn:"wofz"(cmplx-float64 z) -> cmplx-float64;
$fn:"exp1"(cmplx-float64 z) -> cmplx-float64;                      # E_1(z)
$fn:"expn"(u32 n, float64 x) -> float64;                           # E_n(x)
$fn:"sici"(float64 x) -> (float64 si, float64 ci);
$fn:"spence"(float64 z) -> float64;                                # dilogarithm Li_2(1 - z)
$fn:"lpmv"(float64 m, float64 v, float64 x) -> float64;
$fn:"sph_harm_y"(u32 n, i32 m, float64 theta_polar, float64 phi_azimuth) -> cmplx-float64;
$fn:"ellipkinc"(float64 phi, float64 m) -> float64;
$fn:"ellipeinc"(float64 phi, float64 m) -> float64;
$fn:"ellipj"(float64 u, float64 m) -> (float64 sn, float64 cn, float64 dn, float64 ph);
$fn:"elliprf"(float64 x, float64 y, float64 z) -> float64;         # Carlson R_F, args >= 0 with at most one zero
$fn:"owens_t"(float64 h, float64 a) -> float64;
$fn:"ndtri"(float64 p) -> float64;
$fn:"log_ndtr"(float64 x) -> float64;
$fn:"xlogy"(float64 x, float64 y) -> float64;                      # 0 when x == 0 (even for y == 0)
$fn:"xlog1py"(float64 x, float64 y) -> float64;
$fn:"exprel"(float64 x) -> float64;                                # (e^x - 1)/x, 1 at 0
$fn:"cosm1"(float64 x) -> float64;                                 # cos(x) - 1 without cancellation
$fn:"powm1"(float64 x, float64 y) -> float64;                      # x^y - 1
$fn:"comb_exact"(u64 n, u64 k) -> Result[u128, SeriesApproxError];
$fn:"roots_legendre"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_hermite"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_laguerre"(u32 n) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"roots_jacobi"(u32 n, float64 alpha, float64 beta) -> (Vec[float64] nodes, Vec[float64] weights);
$fn:"try_gammaln"(float64 x) -> Result[float64, SeriesApproxError];
$fn:"try_hyp2f1"(float64 a, float64 b, float64 c, float64 z) -> Result[float64, SeriesApproxError];
```

```vetra
# Gauss-Legendre quadrature of exp over [0, 1] with 8 nodes: error < 1e-15 (exact for degree <= 15)
$fn:"gauss_legendre_exp"() -> float64 {
    $var: auto q <- roots_legendre(8u);
    $var: float64 acc <- 0.0;
    for ($var: u64 i in 0..8) {
        acc <- acc + 0.5 * q.weights[i] * exp(0.5 * (q.nodes[i] + 1.0));
    }
    $ret acc;                                           # e - 1 = 1.718281828459045
}
```

---

# 12. ERROR MODEL (`SeriesApproxError`, band `E12200..E12219`)

The enum of section 4.1 is the single error type of this file. Codes `E12200`-`E12203` keep their original numbers (formerly the bare variants `OutsideRadiusOfConvergence`, `RemezNonAlternatingExtrema`, `LoewnerMatrixSingular`, `PoleOnApproximationInterval`); `E12204`-`E12214` are new; `E12215`-`E12219` stay free. No code is reused with a different meaning.

| Code | Variant | Raised by | Recovery |
| :--- | :--- | :--- | :--- |
| `E12200` | `ERR_SERIES_APPROX_OUTSIDE_RADIUS_OF_CONVERGENCE` | `PowerSeries::eval_horner` certified mode, jet propagation | use `taylor_to_pade` or re-expand at a nearer centre |
| `E12201` | `ERR_SERIES_APPROX_REMEZ_NON_ALTERNATING_EXTREMA` | `minimax_remez` | lower degree, or fit in `ChebyshevSeries` |
| `E12202` | `ERR_SERIES_APPROX_LOEWNER_MATRIX_SINGULAR` | `aaa`, `FloaterHormannInterpolator::new` | add distinct sample values |
| `E12203` | `ERR_SERIES_APPROX_POLE_ON_INTERVAL` | `TaylorJet::div`, `AaaRational::eval` at a support pole, Laurent contour | shift the interval or use `PadeRational::spurious_poles` |
| `E12204` | `ERR_SERIES_APPROX_KNOTS_NOT_INCREASING` | every spline constructor | sort and deduplicate `x` |
| `E12205` | `ERR_SERIES_APPROX_REVERSION_ZERO_LINEAR_TERM` | `series_revert`, `PowerSeries::invert_revert` | handle the branch point manually (Puiseux) |
| `E12206` | `ERR_SERIES_APPROX_ORDER_TOO_LARGE` | `bernoulli_number` (`j > 60`), jets above `order 1024`, `sum_powers_faulhaber` | use asymptotic / float forms |
| `E12207` | `ERR_SERIES_APPROX_NOT_CONVERGED` | `fit_adaptive`, `approximate_infinite_series`, Lentz `max_depth` | raise `max_depth`, change accelerator |
| `E12208` | `ERR_SERIES_APPROX_DOMAIN` | `try_*` special functions, `Interp1d` with `bounds_error` | check domain |
| `E12209` | `ERR_SERIES_APPROX_OVERFLOW` | `*_exact` integer forms | use the `float64` form |
| `E12210` | `ERR_SERIES_APPROX_SINGULAR_PADE` | `pade_from_series` | reduce `[L/M]` |
| `E12211` | `ERR_SERIES_APPROX_LENGTH_MISMATCH` | `x`/`y`/`w` arrays of different length | fix input |
| `E12212` | `ERR_SERIES_APPROX_INVALID_PARAMETER` | `tol <= 0`, `k` out of range, `noise_var < 1e-12` | fix input |
| `E12213` | `ERR_SERIES_APPROX_DIVERGENT_SERIES` | `approximate_infinite_series` when `test_series_convergence` is `Divergent` and no resummation method is requested | use `BorelResum` |
| `E12214` | `ERR_SERIES_APPROX_NO_BRANCH` | `lambert_w` with an invalid branch for the argument | pick `k = 0` or `-1` |

---

# 13. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Equivalent | Vetra |
| :--- | :--- | :--- |
| C `tgamma`, `lgamma`, `erf`, `erfc` (`<math.h>`) | same | `gamma`, `gammaln`, `erf`, `erfc` (this file) and `std::numerics::cmath` |
| C++17 `std::riemann_zeta`, `std::cyl_bessel_j`, `std::comp_ellint_1` | `<cmath>` special functions | `zeta`, `bessel_j`, `ellipk` (this file; `m = k^2` convention differs from the C++ `k` modulus) |
| Boost.Math `tgamma_ratio`, `ibeta`, `ellint_rf`, `lambert_w0` | Boost.Math | `gamma`/`exp(gammaln(a) - gammaln(b))`, `betainc`, `elliprf`, `lambert_w(z, 0)` |
| Java `org.apache.commons.math3.special.Gamma`, `Erf`, `Beta` | Apache Commons Math | `gamma`, `gammaln`, `digamma`, `erf`, `beta` |
| Python `math.gamma`, `math.erf`, `math.comb` | stdlib | `gamma`, `erf`, `comb_exact` |
| `scipy.special.*` | SciPy | section 11 triage (every public name accounted) |
| `scipy.interpolate.*` | SciPy | section 10.2 triage |
| `scipy.misc.derivative`, `numpy.polynomial.chebyshev` | SciPy/NumPy | `TaylorJet`, `ChebyshevSeries` |
| `mpmath.nsum`, `mpmath.richardson`, `mpmath.shanks`, `mpmath.pade`, `mpmath.chebyfit`, `mpmath.taylor` | mpmath | `approximate_infinite_series`, `richardson_extrapolate`, `aitken_delta2`/`wynn_epsilon`, `pade_from_series`, `ChebyshevSeries::fit`, `taylor_series` |
| SymPy `series`, `limit`, `summation`, `Sum.euler_maclaurin` | SymPy | `ExpansionCatalog::taylor_series`, `std::advmath::calculus` limits, `sum_powers_faulhaber`, `euler_maclaurin_sum` |
| Chebfun `chebfun`, `remez`, `aaa` | MATLAB toolboxes | `ChebyshevSeries::fit_adaptive`, `minimax_remez`, `aaa` |
| Rust `statrs::function::gamma`, `special::Gamma`, `puruspe`, `spfunc`, `ndarray-interp`, `splines` | crates | `gamma`, `gammaln`, `CubicSpline`, `BSpline` |

---

# 14. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "series_taylor_coefficients_and_remainders" {
    $var: PowerSeries t <- ExpansionCatalog::maclaurin_tan(10u);
    assert_true(abs(t.coeffs[1] - 1.0) < 1e-15);
    assert_true(abs(t.coeffs[3] - 1.0 / 3.0) < 1e-15);
    assert_true(abs(t.coeffs[5] - 2.0 / 15.0) < 1e-15);
    assert_true(abs(t.coeffs[7] - 17.0 / 315.0) < 1e-15);
    assert_true(abs(t.coeffs[9] - 62.0 / 2835.0) < 1e-15);
    # Lagrange bound for sin at x = 0.5, N = 7: |R| <= 0.5^9 / 9! = 5.4e-9
    $var: PowerSeries s <- ExpansionCatalog::maclaurin_sin(7u);
    assert_true(abs(s.eval_horner(0.5) - sin(0.5)) <= s.lagrange_error_bound(0.5, 1.0));
}

$test: "series_acceleration_reference_values" {
    # ln 2 from nine partial sums: raw error 5.2e-2, Wynn eps_8 error 1.5e-7, CVZ(n=8) error 1.8e-8
    $var: $arr[float64] ps <- [1.0, 0.5, 0.8333333333333333, 0.5833333333333333, 0.7833333333333332, 0.6166666666666666, 0.7595238095238095, 0.6345238095238095, 0.7456349206349207];
    $var: WynnEpsilonTable w <- wynn_epsilon(&ps);
    $var: auto be <- w.best_estimate();
    assert_true(abs(be.value - ln2_v) < 2e-7);
    assert_true(abs(cohen_villegas_zagier(|u64 k| 1.0 / (k as float64 + 1.0), 8u) - ln2_v) < 2e-8);
    assert_eq(sum_powers_faulhaber_exact(10u64, 4u).unwrap(), 25333u128);
    assert_eq(SequenceSumEngine::sum_cubes(10u), 3025u128);
}

$test: "series_remez_and_special_identities" {
    $var: auto lam_2 <- $lambda(float64 x): exp(x);
    $var: auto r <- RationalApprox::minimax_remez(lam_2, 0.0, 1.0, 1u).unwrap();
    assert_true(abs(r.max_err_E - 0.1059334163) < 1e-9);
    assert_true(abs(r.best_poly.coeffs[1] - (e_v - 1.0)) < 1e-12);
    assert_true(abs(erf(1.0) - 0.8427007929497149) < 1e-15);
    assert_true(abs(erfinv(0.5) - 0.4769362762044699) < 1e-14);
    assert_true(abs(SpecialFunctions::lambert_w(1.0 + 0.0j, 0).abs() - 0.5671432904097838) < 1e-15);
    assert_true(abs(gammaln(100.0) - 359.1342053695754) < 1e-12);
    assert_true(abs(digamma(1.0) + egamma_v) < 1e-15);
    assert_eq(logsumexp(&[]), -inf);
    assert_true(expit(-709.0) > 0.0);          # subnormal, not zero
    assert_eq(expit(-746.0), 0.0);
    assert_eq(expit(40.0), 1.0);
}

$bench: "special_gamma_bessel_throughput"(iterations: 200, warmup: 20) {
    $var: auto lam_3 <- $lambda(float64 x): gamma(x * 0.1) + bessel_j(2.5, x);
    $var: Vec[float64] xs <- Vec::linspace(0.1, 150.0, 1_000_000u64);
    black_box(xs.map(lam_3));
}

$bench: "chebyshev_fit_adaptive_runge"(iterations: 50, warmup: 5) {
    black_box(ChebyshevSeries::fit_adaptive(|float64 x| 1.0 / (1.0 + 25.0 * x * x), -1.0, 1.0, 1e-13));
}
```

---

# 15. CROSS-REFERENCES

- Package parent and sibling members: [`std-advanced-math-library.md`](std-advanced-math-library.md) (`SolverReport`, `SolverTolerance`, `ConvergenceStatus`), [`std-advmath-calculus-limits-library.md`](std-advmath-calculus-limits-library.md) (limits, Romberg/Richardson integration), [`std-advmath-roots-optimize-library.md`](std-advmath-roots-optimize-library.md) (root finding used by `roots`), [`std-advmath-combinatorics-prob-library.md`](std-advmath-combinatorics-prob-library.md) (distributions built on `gammainc`/`betainc`), [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) (Taylor-series ODE integrators reuse `TaylorJet`).
- Base math: [`std-math-library.md`](std-math-library.md) (`sin`, `exp`, `ln2_v`), [`std-numerics-library.md`](std-numerics-library.md) (C++17 special functions, `<numbers>` constants), [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) (`Polynomial[T]`, colleague matrices), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (SVD for AAA, Cholesky for RBF/GP), [`std-transforms-library.md`](std-transforms-library.md) (DCT for Chebyshev coefficients).
- Conventions: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8 (bands), [`state-machines.md`](../../conventions/state-machines.md) (`$stmac`), [`containers-vector,matrix,tensor-and-polynomials.md`](../../conventions/containers-vector,matrix,tensor-and-polynomials.md).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `series_expand`, `series_sum`, `test_series_convergence` | expr/term | series/verdict | `Divergent` | Pade/acceleration | [series](../../adv-math-calc/math/series/series.md) |
| `sequence_closed_form`, `sequence_limit` | recurrence | form | `NoClosedForm` | numeric iterate | [sequences](../../adv-math-calc/math/sequences/sequences.md) |
| `approximate_function` (Pade, Chebyshev, minimax) | f, interval, degree | approximant + error bound | `NoConvergence` | AAA | [functional-approx](../../adv-math-calc/math/functional-approx/functional-approx.md) |
| `laurent_series` | f, point | series + residue | `NotMeromorphic` | numeric | [residues](../../adv-math-calc/calculus/residues/residues.md) |
