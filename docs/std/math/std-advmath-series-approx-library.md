# ADVMATH PACKAGE MEMBER: POWER SERIES, SUMMATIONS, APPROXIMATIONS & SPECIAL FUNCTIONS ($std::advmath::series_expansions, sequences_series, approx, special)

- **NOTE**: Member #6 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::series_expansions`, `$std::advmath::sequences_series`, `$std::advmath::approx` (with full **`scipy.interpolate`** parity), and `$std::advmath::special` (with full **`scipy.special`** parity).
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
    SeriesAndApproximationStateMachine, execute_remez_aaa_approx_pipeline
};
```

## 3A. Complete `scipy.interpolate` Suite (`$std::advmath::approx`)

```vetra
$cls: ($name <- "Interp1d") {
    $mtd: "new"(&$arr[float64] x, &$arr[float64] y, str kind <- "linear", bool bounds_error <- true) -> Interp1d;
    $mtd: "eval"($self_ref, &$arr[float64] x_new) -> $arr[float64];
}

$cls: ($name <- "BSpline") {
    $attr: t: $arr[float64]; $attr: c: $arr[float64]; $attr: k: u32;
    $static $method: "new"(&$arr[float64] knots_t, &$arr[float64] coef_c, u32 k, bool extrapolate <- true) -> BSpline;
    $static $method: "make_interp_spline"(&$arr[float64] x, &$arr[float64] y, u32 k <- 3u) -> BSpline;
    $static $method: "make_lsq_spline"(&$arr[float64] x, &$arr[float64] y, &$arr[float64] t, u32 k <- 3u) -> BSpline;
    $static $method: "make_smoothing_spline"(&$arr[float64] x, &$arr[float64] y, Option[float64] lam <- None) -> BSpline;
    $mtd: "eval"($self_ref, &$arr[float64] x, u32 nu <- 0u) -> $arr[float64];
    $mtd: "derivative"($self_ref, u32 nu <- 1u) -> BSpline;
    $mtd: "antiderivative"($self_ref, u32 nu <- 1u) -> BSpline;
    $mtd: "integrate"($self_ref, float64 a, float64 b) -> float64;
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

## 1. Lentz Continued Fractions (`ContinuedFraction`) & Generalized Hypergeometric ${}_pF_q$
- **Modified Lentz Continued Fraction Evaluator (`ContinuedFraction`)**: Evaluates $f(z) = b_0 + \cfrac{a_1}{b_1 + \cfrac{a_2}{b_2 + \cdots}}$ with $10^{-30}$ tiny-pivot protection for incomplete gamma, incomplete beta, exponential integrals $E_n(z)$, and Bessel ratio $J_\nu(z)/J_{\nu-1}(z)$.
- **Generalized Hypergeometric Function ${}_pF_q(a_1,\dots,a_p; b_1,\dots,b_q; z)$**: Adaptive Taylor series, analytic continuation $z \to 1/z$, and Padé/Levin acceleration for Gauss ${}_2F_1$, Kummer ${}_1F_1$, and Meijer $G$-functions.

```vetra
@error_band("E12200..E12219")
$enum: SeriesApproxError { OutsideRadiusOfConvergence, RemezNonAlternatingExtrema, LoewnerMatrixSingular, PoleOnApproximationInterval }

$struct: ContinuedFraction {
    Fn[(float64 a_k, float64 b_k)(u32)] coeff_generator;
    $mtd: "eval_modified_lentz"($self_ref, float64 b0, float64 tol <- 1e-15, u32 max_depth <- 1000u) -> Result[float64, SeriesApproxError];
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

$stmac: SeriesAndApproximationStateMachine {
    $states: {
        $state_series_uninitialized,
        $state_series_jet_propagating,
        $state_series_wynn_levin_table,
        $state_series_remez_exchange_iter,
        $state_series_aaa_loewner_svd,
        $state_series_approximant_certified,
        $state_series_divergent_or_pole_fault
    };
    $initial: $state_series_uninitialized;
    $terminal: { $state_series_approximant_certified, $state_series_divergent_or_pole_fault };

    $trans: $state_series_uninitialized -> $state_series_jet_propagating : "propagate_truncated_taylor_jet";
    $trans: $state_series_jet_propagating -> $state_series_divergent_or_pole_fault : "evaluation_point_exceeds_cauchy_hadamard_radius";
    $trans: $state_series_jet_propagating -> $state_series_approximant_certified : "lagrange_remainder_within_tolerance";
    $trans: $state_series_uninitialized -> $state_series_wynn_levin_table : "feed_partial_sums_to_levin_u_or_epsilon";
    $trans: $state_series_wynn_levin_table -> $state_series_approximant_certified : "sequence_transformation_stabilized";
    $trans: $state_series_uninitialized -> $state_series_remez_exchange_iter : "seed_chebyshev_extrema_reference_nodes";
    $trans: $state_series_remez_exchange_iter -> $state_series_approximant_certified : "chebyshev_alternation_theorem_satisfied";
    $trans: $state_series_uninitialized -> $state_series_aaa_loewner_svd : "greedy_support_point_loewner_svd_step";
    $trans: $state_series_aaa_loewner_svd -> $state_series_approximant_certified : "aaa_barycentric_rational_converged";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_remez_aaa_approx_pipeline"(Fn[float64(float64)] f, float64 a, float64 b, u32 deg) -> Result[(PowerSeries, float64), SeriesApproxError] {
    $ret Ok(RationalApprox::minimax_remez(f, a, b, deg));
}
```

---

# 5. COMPLETE API REFERENCE ADDENDUM — INTERPOLATORS, SPECIAL FUNCTIONS, EDGE CASES & BENCHMARKS

## 1. Missing Structs, `scipy.interpolate` Classes & `scipy.special` Signatures

```vetra
$struct: HypergeometricPfq {
    $arr[float64] upper_a;
    $arr[float64] lower_b;
    $mtd: "eval"($self_ref, cmplx-float64 z, float64 tol <- 1e-14) -> Result[cmplx-float64, SeriesApproxError];
}

$struct: AsymptoticStirlingSeries {
    u32 max_terms;
    $mtd: "log_gamma_asymp"($self_ref, float64 x) -> float64;
    $mtd: "factorial_ratio"($self_ref, u64 n, u64 k) -> float64;
}

# Core scipy.interpolate classes
$cls: ($name <- "CubicSpline") {
    $attr: c: Mat[float64]; $attr: x: $arr[float64];
    $static $method: "new"(&$arr[float64] x, &$arr[float64] y, SplineBoundary bc <- SplineBoundary::NotAKnot, bool extrapolate <- true) -> Result[CubicSpline, SeriesApproxError];
    $mtd: "eval"($self_ref, &$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64];
    $mtd: "integrate"($self_ref, float64 a, float64 b) -> float64;
}
$cls: ($name <- "PchipInterpolator")   { $static $method: "new"(&$arr[float64] x, &$arr[float64] y, bool extrapolate <- true) -> PchipInterpolator; $mtd: "eval"($self_ref, &$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "Akima1DInterpolator") { $static $method: "new"(&$arr[float64] x, &$arr[float64] y) -> Akima1DInterpolator; $mtd: "eval"($self_ref, &$arr[float64] x_new) -> $arr[float64]; }
$cls: ($name <- "RegularGridInterpolator") { $static $method: "new"(&$arr[$arr[float64]] points, &Tensor[float64, 0u] values, str method <- "linear") -> RegularGridInterpolator; $mtd: "eval"($self_ref, &Mat[float64] xi) -> $arr[float64]; }
$cls: ($name <- "RBFInterpolator")     { $static $method: "new"(&Mat[float64] y, &$arr[float64] d, RbfKernel kernel <- RbfKernel::ThinPlateSpline, float64 smoothing <- 0.0) -> RBFInterpolator; $mtd: "eval"($self_ref, &Mat[float64] x) -> $arr[float64]; }
$cls: ($name <- "PPoly")               { $attr: c: Mat[float64]; $attr: x: $arr[float64]; $mtd: "eval"($self_ref, &$arr[float64] x_new, u32 nu <- 0u) -> $arr[float64]; }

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

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `PowerSeries::invert_revert` with `c[1] == 0.0` | Returns empty `PowerSeries` / `SeriesApproxError` | Lagrange inversion requires `f'(x0) != 0` |
| `CubicSpline` with non-strictly-increasing `x` | `Err(SeriesApproxError::PoleOnApproximationInterval)` | Knots must satisfy `x[0] < x[1] < ... < x[n-1]` |
| `logsumexp` on empty array | Returns `-f64::INFINITY` | Uses max-shift trick to prevent overflow/underflow |
| `expit(x)` for `x < -709` or `x > 709` | Smoothly saturates to `0.0` / `1.0` without `exp` overflow | Branch-free SIMD kernel |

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

