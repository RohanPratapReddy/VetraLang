# ADVMATH PACKAGE MEMBER: LIMITS, CONTINUITY, DIFFERENTIATION & INTEGRATION ($std::advmath::limits, diff, integrate)

- **NOTE**: Member #2 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::limits`, `$std::advmath::diff` (with **`scipy.differentiate`** parity), and `$std::advmath::integrate` (with full **`scipy.integrate`** quadrature parity).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); the machine below uses the edge-list form (Form E) of [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1.
- **NOTE (execution classes)**: every entry states one of `COMPUTE` (pure inline compute, neither `ASYNC` nor a gate; the user callback runs on the caller's stack and the call is bounded by `SolverTolerance.max_evals`), `ASYNC` (returns a `$handle[Result[T, CalculusError]]`, completes through `$intr`/`$intr_cycle`, cooperatively cancellable with the `CancelToken` of the package umbrella) or `SYNC-GATE`. This library contains **no** `SYNC-GATE`; the only gate it touches is the TLB/page-table commit when a `RevTape` arena grows (owned by `$vmem`, see 6.3).
- **NOTE (shared types)**: `SolverTolerance`, `SolverReport[T]`, `ConvergenceStatus` and `CancelToken` are defined once in [`std-advanced-math-library.md`](std-advanced-math-library.md) Section 2 and are never redefined here. A non-`Converged` status is data (`Ok(report)`); `Err(CalculusError)` is returned only for misuse, non-finite callbacks or when `FailurePolicy::Strict` is selected. `SolverReport.result` is the value field (not `.value`).

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Limits, continuity, sequence acceleration (1.1 API, 1.2 algorithms and worked results, 1.3 series sums `nsum`) | 5 | End-to-end worked example |
| 2 | Differentiation (2.1 modes, 2.2 stencils and step choice, 2.3 forward/reverse/Taylor-mode AD, 2.4 fractional) | 6 | Addendum: `Dual128`, quadrature tables, errors, edge cases, tests |
| 3 | Integration (3.1 rule catalog, 3.2 QUADPACK mapping, 3.3 multi-dimensional, 3.4 vector calculus) | 7 | Execution classes, async twins, migration tables |
| 4 | Sparse colouring, Taylor jets, `$stmac` | 8 | Gaps and cross-references |

---

# 1. LIMITS, CONTINUITY & SEQUENCE ACCELERATION (`$std::advmath::limits`)

## 1.1 Directional Limits, Indeterminate Forms & Asymptotes
- Resolves `0/0`, `inf/inf`, `0*inf`, `inf-inf`, `1^inf`, `0^0`, `inf^0` automatically via a cascaded symbolic/numerical solver: **Dual-Jet L'Hôpital Iteration** -> **Laurent/Taylor Local Extraction** -> **Richardson Extrapolation** ($h \to h/2^k$) -> **Wynn–Epsilon / Aitken $\Delta^2$ / Levin-$u$ Acceleration**.
- Supports **Multivariate Path Limits** ($\lim_{\mathbf{x}\to\mathbf{x}_0} f(\mathbf{x})$ along linear rays, parabolic curves $y = k x^2$, and polar $r\to 0$ sweeps) to certify path independence or prove non-existence, plus Big-$O$/$\Theta$/$o$/$\sim$ asymptotic ratio checks and Squeeze-Theorem bracket verification.

```vetra
$enum: LimitDirection     { TwoSided, LeftHandMinus, RightHandPlus, PlusInfinity, MinusInfinity, ComplexModulusZero }
$enum: ContinuityClass    { Continuous, RemovableDiscontinuity, JumpDiscontinuity, InfiniteAsymptoticPole, EssentialOscillatory }
$enum: LimitMethod        { AutoCascade, DualJetLHopital, RichardsonHalving, WynnEpsilonSeq, LevinUTransform, LaurentExtract }

$struct: LimitReport {
    bool exists;
    float64 value;
    float64 left_limit;
    float64 right_limit;
    float64 estimated_error;
    ContinuityClass continuity;
    $string indeterminate_form_resolved;    # e.g. "0/0", "1^inf", "none"
}

$struct: AsymptoteReport {
    $arr[float64] vertical_poles_x;
    $opt[float64] horizontal_pos_inf_y;
    $opt[float64] horizontal_neg_inf_y;
    $opt[(float64 m, float64 c)] oblique_line_y_mx_c;
}

$cls: "LimitsEngine" {
    $mtd: "limit_eval"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir <- LimitDirection::TwoSided, LimitMethod method <- LimitMethod::AutoCascade) -> LimitReport;
    $mtd: "limit_sequence_accel"(Fn[float64(u64)] a_n, u64 max_terms <- 64u) -> (bool converged, float64 limit_val, float64 err_est);
    $mtd: "limit_multivariate_path_check"(Fn[float64(&$arr[float64])] f_nd, &$arr[float64] x0, u32 angular_probes <- 16u) -> (bool path_independent, float64 common_limit, float64 min_val, float64 max_val);
    $mtd: "check_continuity"(Fn[float64(float64)] f, float64 x0) -> ContinuityClass;
    $mtd: "find_asymptotes"(Fn[float64(float64)] f, float64 x_min, float64 x_max) -> AsymptoteReport;
    $mtd: "verify_squeeze"(Fn[float64(float64)] lower_g, Fn[float64(float64)] mid_f, Fn[float64(float64)] upper_h, float64 a) -> LimitReport;
    $mtd: "asymptotic_equivalence"(Fn[float64(float64)] f, Fn[float64(float64)] g, LimitDirection dir <- LimitDirection::PlusInfinity) -> ($string notation, float64 ratio_limit);
}
```

## 1.2 Limit Algorithms, Failure Modes & Worked Results

`limit_eval` never evaluates `f` at the target point `a` itself (a removable singularity such as `sin(x)/x` at 0 would return `NaN`); it samples the punctured neighbourhood `a +- h_k` with `h_k = h_0 / 2^k` and applies the cascade below. Each stage returns `(estimate, error_estimate)`; the cascade stops at the first stage whose error estimate satisfies `err <= abs_tol + rel_tol * |estimate|`.

| Stage | Applies when | Formula | Error behaviour |
| :--- | :--- | :--- | :--- |
| 1. Dual-jet L'Hôpital | `f = p/q` with `p(a) = q(a) = 0` (or both `+-inf`) and `p`, `q` are jet-evaluable | `lim p/q = p^(m)(a) / q^(m)(a)` for the first `m <= max_lhopital_depth` with `q^(m)(a) != 0`, derivatives from `TaylorJet` | exact up to jet rounding; stops with `ERR_CALC_INDETERMINATE_ESSENTIAL_SINGULARITY` when every order up to the depth is `0/0` |
| 2. Richardson halving | smooth one-sided approach, `f(a+h) = L + c_p h^p + O(h^(p+1))` | `T_(k,m) = T_(k,m-1) + (T_(k,m-1) - T_(k-1,m-1)) / (2^(p m) - 1)`, tableau of `richardson_levels` rows | error estimate `|T_(k,k) - T_(k,k-1)|`; breaks down when the roundoff floor `eps * |f| / h` exceeds the truncation term (the algorithm stops at the row where the estimate stops decreasing) |
| 3. Wynn-epsilon (Shanks) | sequence `s_n = f(a + h_n)` with geometric `h_n` (linear convergence) | `eps_(k+1)^(n) = eps_(k-1)^(n+1) + 1 / (eps_k^(n+1) - eps_k^(n))`, `eps_0^(n) = s_n`, `eps_(-1)^(n) = 0`; even columns `eps_(2j)` are the accelerated estimates | exact for sequences that are sums of `j` geometric terms; guarded against `0` denominators by dropping the column (reports `Stalled`) |
| 4. Aitken `Delta^2` / Levin-`u` | sequence limit (`limit_sequence_accel`) | `a_n - (a_(n+1) - a_n)^2 / (a_(n+2) - 2 a_(n+1) + a_n)`; Levin-`u` uses remainder estimate `omega_n = n a_n` (Levin 1973) | Aitken doubles the order of linearly convergent sequences; useless for logarithmic convergence (`a_n = 1/n`), where Levin-`u` or Richardson in `1/n` is used |
| 5. Laurent extraction | `f` is meromorphic near `a` | residue/Laurent coefficients from `TaylorJet` of `(x - a)^m f(x)`; `m` = pole order | pole order detected by the slope of `log|f|` vs `log|x - a|` |

**Indeterminate-form rewrites** (`indeterminate_form_resolved` reports the form that was rewritten):

| Form | Rewrite before stage 1-3 |
| :--- | :--- |
| `0 * inf` | `f g = f / (1/g)` -> `0/0` |
| `inf - inf` | common-denominator / conjugate form `f - g = (1/g - 1/f) / (1/(f g))` |
| `1^inf`, `0^0`, `inf^0` | `exp(g ln f)` with the exponent form re-evaluated as `0 * inf` |

**Worked results the implementation must reproduce** (used as `$test` oracles, absolute error `<= 1e-10` unless noted):

| Limit | Value | Notes |
| :--- | :---: | :--- |
| `lim_(x->0) sin(x)/x` | `1` | stage 1 (`p'/q' = cos(0)/1`) |
| `lim_(x->0) (e^x - 1 - x)/x^2` | `1/2` | stage 1, depth 2 |
| `lim_(x->0) (1 - cos x)/x^2` | `1/2` | cancellation-free in stage 1 (stage 2 alone loses ~8 digits at `h = 1e-4`) |
| `lim_(x->0+) x^x` | `1` | `0^0` rewrite to `exp(x ln x)`, `x ln x -> 0` |
| `lim_(x->inf) (1 + 1/x)^x` | `e = 2.718281828459045` | `1^inf` rewrite; `PlusInfinity` direction maps `x = 1/t`, `t -> 0+` |
| `lim_(x->0) 1/x` two-sided | does not exist | `left_limit = -inf`, `right_limit = +inf`, `exists = false`, class `InfiniteAsymptoticPole` |
| `lim_(x->0) sin(1/x)` | does not exist | class `EssentialOscillatory`; `min_val = -1`, `max_val = 1` from path sampling |
| `lim_((x,y)->(0,0)) x y / (x^2 + y^2)` | does not exist | rays `y = k x` give `k/(1+k^2)`; `limit_multivariate_path_check` returns `path_independent = false`, `min_val = -0.5`, `max_val = 0.5` |

> **Multivariate caveat**: path probing (`angular_probes` rays plus the parabolas `y = k x^2`) can *refute* a limit but never *prove* one. `path_independent = true` therefore means "no tested path disagrees"; the report's `estimated_error` is the spread over probes and the result is only certified when the callback additionally provides a polar bound through `verify_squeeze`.

```vetra
$struct: LimitOptions {
    SolverTolerance tol            <- default;    # abs_tol 1e-12, rel_tol 1e-9 unless overridden
    float64 initial_step_h         <- 1e-2;       # h_0, scaled by max(1, |a|)
    u32     richardson_levels      <- 12u;
    u32     max_lhopital_depth     <- 4u;
    u32     wynn_columns           <- 10u;
    bool    certify_two_sided      <- true;       # evaluate both sides even for TwoSided requests with a continuous f
}

$cls: "LimitsEngineEx" {
    # COMPUTE; bounded by tol.max_evals callback invocations
    $mtd: "limit_eval_ex"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir, &LimitOptions opts) -> Result[LimitReport, CalculusError];
    # COMPUTE; a_n is evaluated for n = 1..max_terms, one callback per term
    $mtd: "limit_sequence_levin"(Fn[float64(u64)] a_n, u64 max_terms <- 64u) -> Result[SolverReport[float64], CalculusError];
    # ASYNC twin for expensive callbacks: completes through $intr, cancellable
    $async $mtd: "limit_eval_async"(Fn[float64(float64)] f, float64 target_a, LimitDirection dir, &LimitOptions opts, &CancelToken cancel) -> Result[LimitReport, CalculusError];
}
```

## 1.3 Series Sums and Products (`nsum`, `nprod`)

Closed-form summations (Faulhaber, geometric, harmonic) live in [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) Section 2; the entries here are the *numerical* sums of an arbitrary term function, i.e. `scipy.integrate.nsum` and `mpmath.nsum`/`nprod`.

| Entry | Method | Notes |
| :--- | :--- | :--- |
| `nsum(f, lo, hi, tol)` finite `hi` | pairwise (cascade) summation + Neumaier compensation | error `O(eps log n)` instead of `O(eps n)`; result independent of thread count when `Reproducibility::BitExact` |
| `nsum(f, lo, +inf, tol)` | direct partial sums to a tail test, then Euler-Maclaurin tail `sum_(k>=N) f(k) ~= integral_N^inf f + f(N)/2 - sum B_(2j)/(2j)! f^(2j-1)(N)`; alternating series use Euler transform / Levin-`u` | convergence test is performed first (ratio, root, integral); divergent input returns `status = DivergedOrNaN` |
| `nprod(f, lo, hi)` | `exp(nsum(ln f))` with sign tracking; zero factors short-circuit to `0` | `f(k) <= 0` handled by sign counter, never by `ln` of a negative |

```vetra
$cls: "SeriesSum" {
    # COMPUTE
    $mtd: "nsum"(Fn[float64(i64)] term, i64 lo, Option[i64] hi, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "nprod"(Fn[float64(i64)] factor, i64 lo, Option[i64] hi, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
}
```

---

# 2. AUTOMATIC, NUMERICAL & FRACTIONAL DIFFERENTIATION (`$std::advmath::diff`)

| Differentiation Mode | Mathematical Basis | Derivative Precision | Primary Use Case |
| :--- | :--- | :---: | :--- |
| **Forward Auto-Diff (`Dual64`, `Dual128`)** | Dual number algebra $a + b\varepsilon$ ($\varepsilon^2 = 0$); `HyperDual` adds $\varepsilon_1\varepsilon_2$ | **Machine exact** ($10^{-16}$) | 1st/2nd derivs, JVP $J\mathbf{v}$, ODE/DAE stiff Jacobians |
| **Reverse Auto-Diff (`RevTape`)** | Operator-overloaded Wengert DAG + adjoint backpropagation | **Machine exact** ($O(1)$ per scalar loss) | Full gradients $\nabla f \in \mathbb{R}^n$, VJP $\mathbf{v}^T J$, optimization |
| **Complex-Step (`ComplexStep`)** | $f'(x) \approx \text{Im}(f(x + i h)) / h$ ($h \sim 10^{-20}$) | **Zero cancellation error!** | Analytic real functions supporting `cmplx-float64` |
| **Finite Differences + Richardson** | Forward/Backward/Central ($O(h^2)/O(h^4)/O(h^6)$) + $h$-halving extrapolation | $O(h^p)$ controllable | Black-box legacy functions, verification |
| **Fractional Derivatives (`Caputo`, `RL`)** | ${}^C D_t^\alpha f(t)$, Grünwald–Letnikov ($\alpha \in \mathbb{R}^+$) | $O(h)$ / Spectral | Viscoelasticity, anomalous diffusion, fractional control |

```vetra
$enum: FiniteDiffScheme { ForwardO1, BackwardO1, CentralO2, CentralO4, CentralO6, RichardsonExtrap, ComplexStepDeriv }
$enum: FractionalDef    { Caputo, RiemannLiouville, GrunwaldLetnikov }

$struct: Dual64 {
    float64 val;
    float64 deriv;
    $fn:"constant"(float64 c) -> Dual64;
    $fn:"variable"(float64 x) -> Dual64;
}

$struct: HyperDual {                        # Exact f(x), df/dx, df/dy, and mixed d^2f/dxdy!
    float64 f0; float64 f1; float64 f2; float64 f12;
}

$cls: "RevTape" {                           # Reverse-Mode Automatic Differentiation Tape
    $fn:"new"() -> RevTape;
    $fn:"var"(float64 init_val) -> u64;
    $fn:"backward"(u64 scalar_output_id) -> $arr[float64]; # Full gradient vector d(out)/d(vars)
    $fn:"clear"() -> void;
}

$cls: "DiffEngine" {
    $mtd: "deriv_forward_dual"(Fn[Dual64(Dual64)] f, float64 x) -> (float64 val, float64 df);
    $mtd: "deriv_numeric"(Fn[float64(float64)] f, float64 x, u32 order <- 1u, FiniteDiffScheme scheme <- FiniteDiffScheme::CentralO4, float64 h <- 1e-5) -> float64;
    $mtd: "grad"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> $arr[float64];
    $mtd: "jacobian"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> Mat[float64];
    $mtd: "hessian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> Mat[float64];
    $mtd: "jvp"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> ($arr[float64] y, $arr[float64] Jv);
    $mtd: "directional_deriv"(Fn[float64(&$arr[float64])] f, &$arr[float64] x, &$arr[float64] unit_dir_v) -> float64;
    $mtd: "fractional_deriv"(Fn[float64(float64)] f, float64 alpha, float64 t_eval, float64 t0 <- 0.0, FractionalDef def <- FractionalDef::Caputo) -> float64;
}
```

## 2.1 Finite-Difference Stencils, Optimal Step and Accuracy

With machine epsilon `eps = 2^-52 = 2.22e-16` the total error of a `p`-th order stencil is `C h^p |f^(p+1)| + eps |f| / h`, minimised at `h* ~ (eps |f| / (p C |f^(p+1)|))^(1/(p+1))`. The defaults below are those used when the caller passes `h = NaN` (recommended; the explicit `h <- 1e-5` default of `deriv_numeric` is a fixed compromise for `CentralO4`).

| Scheme | Stencil for `f'(x)` | Truncation error | `h*` (relative to `max(|x|, 1)`) | Best attainable error |
| :--- | :--- | :--- | :---: | :---: |
| `ForwardO1` | `(f(x+h) - f(x)) / h` | `-h f''/2` | `sqrt(eps) = 1.5e-8` | `~ 1e-8` |
| `BackwardO1` | `(f(x) - f(x-h)) / h` | `+h f''/2` | `1.5e-8` | `~ 1e-8` |
| `CentralO2` | `(f(x+h) - f(x-h)) / (2h)` | `-h^2 f^(3)/6` | `eps^(1/3) = 6.1e-6` | `~ 1e-11` |
| `CentralO4` | `(-f(x+2h) + 8 f(x+h) - 8 f(x-h) + f(x-2h)) / (12h)` | `h^4 f^(5)/30` | `eps^(1/5) = 7.4e-4` | `~ 1e-13` |
| `CentralO6` | `(f(x+3h) - 9 f(x+2h) + 45 f(x+h) - 45 f(x-h) + 9 f(x-2h) - f(x-3h)) / (60h)` | `-h^6 f^(7)/140` | `eps^(1/7) = 4.2e-3` | `~ 1e-14` |
| `ComplexStepDeriv` | `Im f(x + i h) / h` | `-h^2 f^(3)/6` | `h = 1e-20` (no cancellation, so `h` may be arbitrarily small) | `~ eps` |
| Second derivative, central O2 | `(f(x+h) - 2 f(x) + f(x-h)) / h^2` | `h^2 f^(4)/12` | `eps^(1/4) = 1.2e-4` | `~ 1e-8` |

`deriv_numeric(f, x, order >= 3)` builds the stencil with **Fornberg's algorithm** (weights of any derivative order on arbitrary node sets, `O(n^2)` per stencil) instead of tabulated coefficients; `order` is limited to `1..=8` (`ERR_CALC_STEP_SIZE_INVALID` otherwise). **Complex step restrictions**: `f` must be analytic and must not use `abs`, `max`, comparisons or `conj` on the perturbed argument (`ERR_CALC_NON_ANALYTIC_COMPLEX_STEP` when the imaginary part of a branch-free probe `f(x + i 1e-30)` differs from the real-path derivative by more than `1e-6` relative).

```vetra
$struct: StencilWeights {
    $arr[float64] nodes;                  # offsets in units of h, e.g. [-2, -1, 0, 1, 2]
    $arr[float64] weights;                # sum_i w_i f(x + nodes_i h) / h^deriv_order
    u32 deriv_order;
    u32 accuracy_order;                   # p in O(h^p)
}

$cls: "FiniteDifferenceTools" {
    # COMPUTE, O(n^2); Fornberg 1988 recurrence, exact rational weights for integer nodes
    $mtd: "fornberg_weights"(&$arr[float64] nodes, u32 deriv_order, float64 x0 <- 0.0) -> Result[StencilWeights, CalculusError];
    # numpy.gradient: second-order interior, edge_order 1 or 2 at the ends; non-uniform spacing supported
    $mtd: "gradient_samples"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, u8 edge_order <- 1u) -> Result[$arr[float64], CalculusError];
    # numpy.diff: n-th discrete difference, output length len - n
    $mtd: "diff_samples"(&$arr[float64] y, u32 n <- 1u) -> Result[$arr[float64], CalculusError];
    # scipy.misc.derivative / findiff: optimal-step derivative of order 1..8 using Richardson on the chosen scheme
    $mtd: "derivative_richardson"(Fn[float64(float64)] f, float64 x, u32 order <- 1u, float64 h0 <- 0.5, u32 levels <- 6u) -> SolverReport[float64];
    # Complex step, requires analytic f; COMPUTE
    $mtd: "deriv_complex_step"(Fn[cmplx-float64(cmplx-float64)] f, float64 x, float64 h <- 1e-20) -> Result[float64, CalculusError];
}
```

## 2.2 Forward, Reverse and Taylor-Mode Automatic Differentiation

**Choosing the mode** (`DiffEngine::jacobian` picks automatically, `JacobianMode::Auto`): for `f: R^n -> R^m` forward mode costs `n` passes (one per column), reverse mode `m` passes (one per row), each `c * cost(f)` with `c ~ 2-3` forward and `c ~ 3-4` reverse (Griewank-Walther). Forward is chosen when `n <= m`, reverse otherwise; with a sparsity pattern the pass count is the colouring number `p` of Section 4.1 instead of `n` or `m`.

| Quantity | Cost (in evaluations of `f`) | Memory | Method |
| :--- | :--- | :--- | :--- |
| gradient of scalar `f: R^n -> R` | `~ 4` (independent of `n`) | `O(ops)` tape | reverse (`RevTape::backward`) |
| directional derivative / `jvp` | `~ 2.5` | `O(1)` extra | forward (`Dual64`) |
| `vjp` (`v^T J`) | `~ 4` | `O(ops)` | reverse |
| dense Jacobian `m x n` | `min(n, m) * c` | forward `O(1)`, reverse `O(ops)` | `JacobianMode::{Forward, Reverse, Auto}` |
| Hessian-vector product `H v` | `~ 10` | `O(ops)` | forward-over-reverse (`hvp`) |
| dense Hessian | `n` hvp = `~ 10 n` | `O(ops)` | forward-over-reverse; symmetric colouring when sparse |
| `k`-th order Taylor coefficients of a univariate `f` | `O(k^2)` per elementary op (naive), `O(k log k)` with FFT convolution for `k > 64` | `O(k)` per node | Taylor mode (`TaylorJet[N]`) |

**Taylor-mode propagation** (the algebra behind `TaylorJet`): for jets `x = sum x_j t^j` the product is the Cauchy convolution `(x y)_k = sum_(j=0..k) x_j y_(k-j)`, and elementary functions use the recurrences
- `y = exp(x)`: `y_k = (1/k) sum_(j=1..k) j x_j y_(k-j)`, `y_0 = exp(x_0)`;
- `y = ln(x)`: `y_k = (x_k - (1/k) sum_(j=1..k-1) j y_j x_(k-j)) / x_0`;
- `s = sin(x), c = cos(x)`: `s_k = (1/k) sum_(j=1..k) j x_j c_(k-j)`, `c_k = -(1/k) sum_(j=1..k) j x_j s_(k-j)`;
- `y = x^a`: `y_k = (1/(k x_0)) sum_(j=1..k) (a j - (k - j)) x_j y_(k-j)`.
The `k`-th derivative is `k! * c_k` (exact to rounding; no step size and no cancellation, unlike repeated finite differences). This is the engine of the `limit_eval` L'Hôpital stage (Section 1.2) and of `series_expansions::taylor_series` in the series member.

**Reverse-tape memory control.** `RevTape` stores one node (`value`, `parent ids`, `partials`, 40 bytes for binary ops) per elementary operation in a `$vmem.$tier2_dram` arena that spills to `$tier3_cxl` above `tape_spill_bytes`. `RevTape::checkpointed(segments)` applies Griewank's binomial *revolve* schedule: with `s` snapshots a program of `L` steps is reversed with `O(L^(1+1/s))` recomputation and `O(s)` live segments instead of `O(L)` tape; `segments = 0` disables it. Exhausting the arena budget returns `ERR_CALC_TAPE_MEMORY_EXHAUSTED`. The tensor-scale autograd used by `$std::ml` is the separate WUBE engine ([`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md)); `RevTape` is the scalar-loss tape for numerical analysis code and does **not** share state with WUBE.

```vetra
$enum: JacobianMode { Auto, Forward, Reverse, Sparse }

$struct: Dual2 {                          # second-order forward: f, f', f'' (num-dual `Dual2`, JAX `jet` order 2)
    float64 v0; float64 v1; float64 v2;   # value, first, second derivative (NOT divided by 2)
    $fn:"variable"(float64 x) -> Dual2;
    $fn:"constant"(float64 c) -> Dual2;
    $operator: "+"(const &Dual2 r) -> Dual2 { $ret Dual2 { v0: $cslf.v0 + r.v0, v1: $cslf.v1 + r.v1, v2: $cslf.v2 + r.v2 }; }
    $operator: "*"(const &Dual2 r) -> Dual2 {
        # (fg)'' = f'' g + 2 f' g' + f g''
        $ret Dual2 { v0: $cslf.v0 * r.v0, v1: $cslf.v1 * r.v0 + $cslf.v0 * r.v1,
                     v2: $cslf.v2 * r.v0 + 2.0 * $cslf.v1 * r.v1 + $cslf.v0 * r.v2 };
    }
}

$cls: "RevTapeEx" {
    # COMPUTE; records 40-byte nodes; growth beyond arena budget -> ERR_CALC_TAPE_MEMORY_EXHAUSTED
    $mtd: "checkpointed"(u32 segments, u64 tape_spill_bytes <- 268435456u) -> Result[RevTape, CalculusError];
    $mtd: "vjp"(&$arr[u64] outputs, &$arr[float64] cotangent) -> $arr[float64];
}

$cls: "DiffEngineEx" {
    # COMPUTE unless suffixed _async
    $mtd: "jacobian_mode"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, JacobianMode mode <- JacobianMode::Auto) -> Result[Mat[float64], CalculusError];
    $mtd: "vjp"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> ($arr[float64] y, $arr[float64] vTJ);
    $mtd: "hvp"(Fn[float64(&$arr[float64])] f, &$arr[float64] x, &$arr[float64] v) -> $arr[float64];     # forward-over-reverse
    $mtd: "linearize"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> (Fn[$arr[float64](&$arr[float64])] jvp_at_x, $arr[float64] y);
    $mtd: "taylor_coeffs"(Fn[float64(float64)] f, float64 x0, u32 order) -> Result[$arr[float64], CalculusError]; # c_k = f^(k)(x0)/k!, order <= 64
    $mtd: "laplacian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> float64;                         # trace of Hessian via n hvp
    $mtd: "divergence"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x) -> float64;
    $mtd: "curl3"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x) -> Result[Arr[float64:3], CalculusError];
    # Register a hand-written derivative rule (JAX custom_jvp/custom_vjp, PyTorch autograd.Function):
    $mtd: "register_custom_rule"($string op_name, Fn[$arr[float64](&$arr[float64])] forward, Fn[$arr[float64](&$arr[float64], &$arr[float64])] backward) -> Result[$void, CalculusError];
    $async $mtd: "jacobian_async"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x, JacobianMode mode, &CancelToken cancel) -> Result[Mat[float64], CalculusError];
}
```

> **PENDING CONVENTION (R2-D5-01)**: `$operator: "+"(const &T r)` (no explicit receiver; the instance is reached as `$cslf`) is the conventions' spelling (oop-and-meta-programming.md Section 10.1); the struct-literal form `Dual2 { v0: .., v1: .. }` with `name: value` fields follows the dominant usage of the std docs (the conventions only show `$cslf`/`$build` forms). Both are used here as written elsewhere in `std/`.

## 2.3 Fractional Derivatives: Definitions and Schemes

For `0 < alpha < 1` (extended to `n-1 < alpha < n` by `n = ceil(alpha)`):
- Riemann-Liouville: `D^alpha f(t) = (1/Gamma(n - alpha)) d^n/dt^n integral_(t0)^t (t - tau)^(n-alpha-1) f(tau) d tau`.
- Caputo: `D^alpha f(t) = (1/Gamma(n - alpha)) integral_(t0)^t (t - tau)^(n-alpha-1) f^(n)(tau) d tau`; relates to RL by `D^alpha_C f = D^alpha_RL f - sum_(k<n) f^(k)(t0) (t - t0)^(k-alpha) / Gamma(k - alpha + 1)`, so the two agree only when `f^(k)(t0) = 0` for `k < n`. Caputo is the right choice for initial-value problems with ordinary initial data.
- Grunwald-Letnikov (the discrete scheme): `D^alpha f(t) ~= h^(-alpha) sum_(k=0..N) w_k f(t - k h)`, `w_0 = 1`, `w_k = w_(k-1) (1 - (alpha + 1)/k)`; first-order accurate (`O(h)`), equal to RL for sufficiently smooth `f`.
- **L1 scheme** used for Caputo with `0 < alpha < 1` on grid `t_j = t0 + j h`: `D^alpha f(t_N) ~= (h^(-alpha) / Gamma(2 - alpha)) sum_(j=0..N-1) b_j (f(t_(N-j)) - f(t_(N-j-1)))`, `b_j = (j+1)^(1-alpha) - j^(1-alpha)`; error `O(h^(2-alpha))`.
Test oracle: `D^alpha t^p = Gamma(p + 1)/Gamma(p + 1 - alpha) t^(p-alpha)` (RL with `t0 = 0`, `p > -1`); `alpha = 1/2`, `f = t`, `t = 1` gives `Gamma(2)/Gamma(1.5) = 1.1283791670955126`. Cost is `O(N)` per evaluation point (memory kernel), `O(N log N)` per full grid with FFT convolution; the history kernel makes fractional operators non-local: `fractional_deriv` must be given the whole grid and cannot be restarted from a mid-point without `t0`.

---

# 3. NUMERICAL, OSCILLATORY, CONTOUR & HIGH-DIMENSIONAL INTEGRATION (`$std::advmath::integrate`)

| Quadrature / Integral Engine | Domain & Weight Function | Strength / Specialty |
| :--- | :---: | :--- |
| **`Midpoint` / `Trapezoidal` / `Simpson` / `Boole`** | Tabular or analytic $[a,b]$ | Fast composite fixed-grid rules for sampled curves |
| **`Romberg`** | Smooth $[a,b]$ | Richardson extrapolation on dyadic trapezoidal refinements |
| **Adaptive `GaussKronrod` (`GK15`, `GK21`, `GK61`)** | $[a,b]$ or $[a, \pm\infty]$ (`quad_gk`) | General-purpose gold-standard adaptive integrator with tight error bound |
| **`GaussLegendre` / `GaussChebyshev` / `GaussHermite` / `GaussLaguerre`** | Weights $1$, $1/\sqrt{1-x^2}$, $e^{-x^2}$, $e^{-x}$ | Exponential convergence for orthogonal weight integrals |
| **`ClenshawCurtis` & `TanhSinh` (Double Exponential)** | Endpoint singularities $(x-a)^{-\alpha}$ | Integrates cusp/logarithmic endpoint blowups smoothly |
| **Oscillatory `Filon` / `Levin` / `QAWO`** | $\int f(x)\cos(\omega x)dx$, $\sin(\omega x)$ | Rapid oscillations $\omega \gg 1$ without requiring $\omega$-dense grids |
| **`dblquad` / `tplquad` / `nquad` & Sparse `Smolyak`** | Bounded/Curved $2\text{D}$–$8\text{D}$ regions | Variable inner limits $g_1(x) \le y \le g_2(x)$ |
| **Quasi-Monte Carlo (`Sobol`, `Halton`) & `VEGAS` MC** | $d > 8$ hypercubes $[a_i, b_i]^d$ | High-dimensional integrals with importance-sampling variance reduction |
| **Line, Surface Flux & Complex Contour** | $\int_C f ds$, $\int_C \mathbf{F}\cdot d\mathbf{r}$, $\iint_S \mathbf{F}\cdot d\mathbf{S}$, $\oint_\gamma f(z)dz$ | Vector calculus & complex residue integration |

```vetra
$enum: QuadRule1D   { GK15, GK21, GK61, Romberg, TanhSinhDoubleExp, ClenshawCurtis, GaussLegendre, GaussHermite, GaussLaguerre, PattersonNonAdaptive, DoublyAdaptiveClenshawCurtis }
$enum: OscWeight    { CosineOmegaX, SineOmegaX }
$enum: McEngineKind { SobolQmc, HaltonQmc, VegasAdaptiveImportance, PlainPseudoRandom }

$cls: "IntegrateEngine" {
    $mtd: "quad_gk"(Fn[float64(float64)] f, float64 a, float64 b, QuadRule1D rule <- QuadRule1D::GK21, SolverTolerance tol <- default) -> SolverReport[float64];
    $mtd: "quad_oscillatory"(Fn[float64(float64)] f, float64 a, float64 b, OscWeight weight, float64 omega) -> SolverReport[float64];
    $mtd: "cauchy_principal_value"(Fn[float64(float64)] f, float64 a, float64 b, float64 pole_c) -> SolverReport[float64];
    $mtd: "quad_samples"(&$arr[float64] x_grid, &$arr[float64] y_vals, $string rule <- "Simpson") -> float64;
    $mtd: "dblquad"(Fn[float64(float64, float64)] f, float64 ax, float64 bx, Fn[float64(float64)] y_lo, Fn[float64(float64)] y_hi) -> SolverReport[float64];
    $mtd: "tplquad"(Fn[float64(float64, float64, float64)] f, float64 ax, float64 bx, Fn[float64(float64)] y_lo, Fn[float64(float64)] y_hi, Fn[float64(float64, float64)] z_lo, Fn[float64(float64, float64)] z_hi) -> SolverReport[float64];
    $mtd: "monte_carlo_nd"(Fn[float64(&$arr[float64])] f_nd, &$arr[float64] lo, &$arr[float64] hi, u64 samples <- 100000u, McEngineKind kind <- McEngineKind::VegasAdaptiveImportance) -> SolverReport[float64];
    $mtd: "line_integral_scalar"(Fn[float64(&$arr[float64])] f, Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> float64;
    $mtd: "line_integral_vector"(Fn[$arr[float64](&$arr[float64])] F, Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> float64;
    $mtd: "flux_surface"(Fn[$arr[float64](&$arr[float64])] F, Fn[$arr[float64](float64, float64)] surf_r, float64 u0, float64 u1, float64 v0, float64 v1) -> float64;
    $mtd: "contour_complex"(Fn[cmplx-float64(cmplx-float64)] f_z, Fn[cmplx-float64(float64)] gamma_t, float64 t0, float64 t1) -> cmplx-float64;
}

$export: {
    LimitDirection, ContinuityClass, LimitMethod, LimitReport,
    AsymptoteReport, LimitsEngine, FiniteDiffScheme, FractionalDef,
    Dual64, HyperDual, RevTape, DiffEngine, SciPyIntegrateDifferentiateParity,
    QuadRule1D, OscWeight, McEngineKind, IntegrateEngine,
    TaylorJet, SparseJacobianColoring, KronrodNodeTable, CalculusError,
    $state_calc_expr_uninitialized, $state_calc_limit_extrapolating, $state_calc_autodiff_forward_sweep, $state_calc_autodiff_reverse_adjoint,
    $state_calc_quad_adaptive_bisect, $state_calc_converged_certified, $state_calc_singularity_or_nan_fault, CalculusQuadStateMachine,
    execute_adaptive_gk_pipeline
};

# Complete scipy.integrate & scipy.differentiate Functional Parity:
$cls: "SciPyIntegrateDifferentiateParity" {
    # Integration: quad, quad_vec, dblquad, tplquad, nquad, fixed_quad, trapezoid, simpson, romb,
    # cumulative_trapezoid, cumulative_simpson, tanhsinh, cubature, qmc_quad, lebedev_rule, newton_cotes,
    # roots_legendre, roots_chebyt, roots_chebyu, roots_jacobi, roots_laguerre, roots_hermite, roots_gegenbauer
    $mtd: "quad"(Fn[float64(float64)] func, float64 a, float64 b, float64 epsabs <- 1.49e-8, float64 epsrel <- 1.49e-8) -> (float64 y, float64 abserr);
    $mtd: "quad_vec"(Fn[$arr[float64](float64)] f, float64 a, float64 b, float64 epsabs <- 1e-200, float64 epsrel <- 1e-8) -> ($arr[float64] res, float64 err);
    $mtd: "nquad"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] ranges) -> (float64 y, float64 abserr);
    $mtd: "fixed_quad"(Fn[float64(float64)] func, float64 a, float64 b, usize n <- 5u) -> (float64 val, Option[float64] none);
    $mtd: "trapezoid"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0) -> float64;
    $mtd: "simpson"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0) -> float64;
    $mtd: "romb"(&$arr[float64] y, float64 dx <- 1.0) -> float64;
    $mtd: "cumulative_trapezoid"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, Option[float64] initial <- None) -> $arr[float64];
    $mtd: "cumulative_simpson"(&$arr[float64] y, Option[&$arr[float64]] x <- None, float64 dx <- 1.0, Option[float64] initial <- None) -> $arr[float64];
    $mtd: "tanhsinh"(Fn[float64(float64)] f, float64 a, float64 b) -> SolverReport[float64];
    $mtd: "cubature"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, str rule <- "gk21") -> SolverReport[$arr[float64]];
    $mtd: "qmc_quad"(Fn[float64(&$arr[float64])] func, &$arr[float64] a, &$arr[float64] b, u32 n_estimates <- 8u, u32 n_points <- 1024u) -> (float64 integral, float64 standard_error);
    # scipy.differentiate: derivative, jacobian, hessian
    $mtd: "derivative"(Fn[float64(float64)] f, float64 x, float64 initial_step <- 0.5) -> SolverReport[float64];
    $mtd: "jacobian"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] x) -> SolverReport[Mat[float64]];
    $mtd: "hessian"(Fn[float64(&$arr[float64])] f, &$arr[float64] x) -> SolverReport[Mat[float64]];
}
```

## 3.1 Rule Catalog: Nodes, Exactness and Error Terms

| Rule | Nodes / formula | Exact for degree | Error term |
| :--- | :--- | :---: | :--- |
| Midpoint (composite, `n` panels, `h = (b-a)/n`) | `h sum f(a + (i - 1/2) h)` | 1 | `(b-a) h^2 f''/24` |
| Trapezoid | `h (f_0/2 + f_1 + .. + f_(n-1) + f_n/2)` | 1 | `-(b-a) h^2 f''/12`; spectrally accurate for smooth periodic integrands |
| Simpson 1/3 (`n` even) | `h/3 (f_0 + 4 f_1 + 2 f_2 + .. + f_n)` | 3 | `-(b-a) h^4 f^(4)/180` |
| Simpson 3/8 | `3h/8 (f_0 + 3 f_1 + 3 f_2 + f_3)` per 3 panels | 3 | `-(b-a) h^4 f^(4)/80` |
| Boole (`n` multiple of 4) | `2h/45 (7 f_0 + 32 f_1 + 12 f_2 + 32 f_3 + 7 f_4)` | 5 | `-8 (b-a) h^6 f^(6)/945` |
| Romberg `R(k, m)` | `R(k,m) = R(k,m-1) + (R(k,m-1) - R(k-1,m-1)) / (4^m - 1)`, `R(k,0)` trapezoid with `2^k` panels | `2m + 1` at column `m` | needs `2^k + 1` samples (`romb` requires that sample count) |
| Gauss-Legendre `n` points | roots of `P_n`, `w_i = 2 / ((1 - x_i^2) P_n'(x_i)^2)` | `2n - 1` | `(b-a)^(2n+1) (n!)^4 / ((2n+1) ((2n)!)^3) f^(2n)` |
| Gauss-Kronrod `G_n K_(2n+1)` | Kronrod extension reusing the `n` Gauss nodes; pairs `G7K15`, `G10K21`, `G30K61` | `3n + 1` (Kronrod) | QUADPACK estimate `err = |K - G|` rescaled (Section 3.2) |
| Clenshaw-Curtis | Chebyshev extrema `cos(k pi / n)`, weights by DCT-I | `n` (but comparable to Gauss in practice) | nested (reuses nodes when `n` doubles) |
| Tanh-sinh (double exponential) | `x = tanh((pi/2) sinh t)`, `w = (pi/2) cosh t / cosh^2((pi/2) sinh t)`, step `h` halved per level | analytic integrands with endpoint singularities | doubly-exponential: digits roughly double per level |
| Exp-sinh / sinh-sinh | `x = exp((pi/2) sinh t)` on `[0, inf)`; `x = sinh((pi/2) sinh t)` on `(-inf, inf)` | analytic integrands | double-exponential decay of the transformed integrand |
| Gauss-Hermite / Laguerre / Jacobi | roots of `H_n`, `L_n^(a)`, `P_n^(a,b)` via Golub-Welsch eigenproblem of the Jacobi matrix | `2n - 1` | weights `e^(-x^2)`, `x^a e^(-x)`, `(1-x)^a (1+x)^b` |

Nodes and weights for `n <= 100` (Legendre) / `n <= 512` (others) are generated by Golub-Welsch (`O(n^2)`) with Newton polishing, or by Bogaert's asymptotic `O(n)` method for Legendre `n > 100`; **tables are never hard-coded** except the pairs `G7K15`, `G10K21`, `G30K61`, `G15K31`, which are stored as `KronrodNodeTable` constants (Section 6.1) so the adaptive loop has no start-up cost.

## 3.2 QUADPACK / GSL Mapping and the Adaptive Loop

| QUADPACK / GSL | Vetra | Purpose |
| :--- | :--- | :--- |
| `QNG` / `gsl_integration_qng` | `quad_gk` with `QuadRule1D::GK21` and `max_subdivisions = 1` (Patterson 10/21/43/87 non-adaptive family: `QuadRule1D::PattersonNonAdaptive`) | smooth integrands, no subdivision |
| `QAG` / `gsl_integration_qag` | `quad_gk` (GK15/GK21/GK61 selected by the `rule` argument) | adaptive bisection |
| `QAGS` / `gsl_integration_qags` | `quad_gk` with `extrapolate = true` (epsilon algorithm on the bisection sequence) | endpoint singularities |
| `QAGP` | `quad_points(f, a, b, &breakpoints)` | known interior singularities / discontinuities |
| `QAGI` | `quad_gk` with infinite bounds (maps `x = a + (1-t)/t`) | `(a, inf)`, `(-inf, b)`, `(-inf, inf)` |
| `QAWC` | `cauchy_principal_value` | `PV integral f(x)/(x - c) dx` |
| `QAWS` | `quad_algebraic_log` | weights `(x-a)^alpha (b-x)^beta log^mu` |
| `QAWO` | `quad_oscillatory` | `integral f(x) cos(omega x) dx`, modified Clenshaw-Curtis with Chebyshev moments |
| `QAWF` | `quad_fourier_infinite` | `integral_a^inf f(x) cos/sin(omega x) dx` by summing half-period integrals with the epsilon algorithm |
| `gsl_integration_cquad` | `QuadRule1D::DoublyAdaptiveClenshawCurtis` | robust against NaN/Inf at isolated points |
| `gsl_integration_glfixed` / `fixed_quad` | `quad_gauss_fixed(n)` | fixed-order Gauss-Legendre |
| `gsl_integration_romberg` | `QuadRule1D::Romberg` | smooth |

**Adaptive loop (`GK21`)**: maintain a max-heap keyed on each interval's error `e_i`; repeatedly pop the worst interval, bisect it, evaluate both halves, push them, update `I = sum I_i`, `E = sum e_i` until `E <= max(abs_tol, rel_tol |I|)`, `subdivisions == max_subdivisions` (default 50 for QUADPACK parity, 1000 here) or the roundoff detector fires. **Error scaling** (QUADPACK): with `resasc = integral |f - I/(b-a)|` from the Kronrod nodes, `err = |K - G|`, `err <- resasc * min(1, (200 err / resasc)^(3/2))` when `resasc != 0`, then `err <- max(err, 50 eps * resabs)`; this is why the reported error is almost always conservative and why a computed `err` below `50 eps * resabs` is never returned. Returned statuses: `Converged`, `MaxIterationsReached` (subdivision limit; `ERR_CALC_SUBDIVISION_LIMIT_EXCEEDED` only under `FailurePolicy::Strict`), `DivergedOrNaN` (non-finite value; `ERR_CALC_NON_INTEGRABLE_POLE_DETECTED` when the bisection concentrates at one abscissa while `e_i` grows), `Stalled` (roundoff detected: integrand noisy at the requested tolerance).

```vetra
$cls: "IntegrateEngineEx" {
    # COMPUTE: bounded by max_subdivisions * 21 callback calls per level
    $mtd: "quad_points"(Fn[float64(float64)] f, float64 a, float64 b, &$arr[float64] breakpoints, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "quad_algebraic_log"(Fn[float64(float64)] f, float64 a, float64 b, float64 alpha, float64 beta, u8 log_mode <- 0u, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];   # log_mode: 0 none, 1 ln(x-a), 2 ln(b-x), 3 both
    $mtd: "quad_fourier_infinite"(Fn[float64(float64)] f, float64 a, OscWeight weight, float64 omega, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];
    $mtd: "quad_gauss_fixed"(Fn[float64(float64)] f, float64 a, float64 b, u32 n <- 5u) -> float64;
    $mtd: "exp_sinh"(Fn[float64(float64)] f, float64 a, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];            # [a, inf)
    $mtd: "sinh_sinh"(Fn[float64(float64)] f, SolverTolerance tol <- default) -> Result[SolverReport[float64], CalculusError];                         # (-inf, inf)
    $mtd: "newton_cotes_composite"(&$arr[float64] y, float64 dx, u8 points <- 5u) -> Result[float64, CalculusError];                                   # 2..=9 point closed formulas
    $async $mtd: "quad_gk_async"(Fn[float64(float64)] f, float64 a, float64 b, QuadRule1D rule, SolverTolerance tol, &CancelToken cancel) -> Result[SolverReport[float64], CalculusError];
}
```

## 3.3 Multi-Dimensional Integration: Method Selection

| Dimension / region | Method | Convergence | Cost | Notes |
| :--- | :--- | :--- | :--- | :--- |
| 2-3, curved limits | nested adaptive GK (`dblquad`, `tplquad`) | as 1-D per level | `(21 s)^d` worst case | inner tolerance is tightened by `1/ (b-a)` of the outer level so the outer sum stays within budget |
| `d <= 8`, smooth, box | `cubature` (adaptive Genz-Malik / GK product rule) | `O(2^-m)` per refinement | `(2^d + 2d^2 + 2d + 1)` nodes per Genz-Malik cell | `scipy.integrate.cubature` parity; vector-valued integrands supported |
| `d <= ~10`, sparse smooth | Smolyak sparse grid (Clenshaw-Curtis / Gauss-Patterson) level `L` | `O(N^-r (log N)^((d-1)(r+1)))` | `O(2^L L^(d-1))` points | beats the tensor grid's `O(N^d)` |
| `d > ~8` | quasi-Monte Carlo (Sobol with Owen scrambling, Halton with Faure-Tezuka) | `O((log N)^d / N)` | `O(N d)` | randomised QMC gives a standard error from `n_estimates` independent scramblings (`qmc_quad`) |
| any `d`, rough / peaked | VEGAS adaptive importance sampling (Lepage) | `O(1/sqrt(N))` with reduced variance | `O(N d)` | grid adaptation over `iterations`; report includes `chi2/dof` consistency check (values `>> 1` mean the iterations disagree) |
| any `d`, few samples | plain MC | `O(1/sqrt(N))` | `O(N d)` | error `sigma_f V / sqrt(N)` |
| spherical `S^2` | Lebedev rules (orders 3..131, octahedral symmetry) | exact to degree = order | tabulated | `lebedev_rule` |

All MC/QMC engines are **deterministic given a seed** (counter-based `Philox4x32-10` streams, one independent stream per worker; sample count is rounded up to a multiple of the lane count). `monte_carlo_nd_async` runs worker lanes under `$pl` with `SIME` and reduces with a fixed tree order, so the result is bit-identical for any number of workers when `Reproducibility::BitExact`.

## 3.4 Vector Calculus Integrals (definitions)
- Scalar line integral: `integral_C f ds = integral_(t0)^(t1) f(r(t)) |r'(t)| dt` (`line_integral_scalar`; `|r'|` from `Dual64` forward derivative of the curve).
- Work/circulation: `integral_C F . dr = integral F(r(t)) . r'(t) dt`.
- Flux: `iint_S F . dS = iint F(r(u,v)) . (r_u x r_v) du dv`; orientation follows the sign of `r_u x r_v` (flip by swapping `(u, v)`); the engine reports `ERR_CALC_DIMENSION_MISMATCH` when `F` or the curve are not 3-vectors (flux) or `n`-vectors of equal length (line integrals).
- Complex contour: `oint f(z) dz = integral f(gamma(t)) gamma'(t) dt`; for periodic `gamma` the trapezoid rule on `t` is spectrally accurate (exponential in the number of nodes), so `contour_complex` uses `contour_pts = 2^k` trapezoid nodes with doubling until stable. Test oracle: `oint_(|z|=1) dz/z = 2 pi i`, `oint_(|z|=1) z^n dz = 0` for `n != -1`.

---

# 4. SPARSE JACOBIAN COLORING, HIGH-ORDER TAYLOR JETS & FORMAL `$stmac` SPECIFICATION

## 4.1 Graph-Colored Sparse Jacobians/Hessians & Multi-Scale Quadrature Pipelines
- **Coleman–More Distance-2 Graph Coloring (`SparseJacobianColoring`)**: Compresses sparse $m \times n$ Jacobians and symmetric Hessians into $p \ll n$ compressed seed directions, evaluating the full sparse Jacobian in $p$ batched SIMD `Dual64` passes!
- **Adaptive Gauss–Kronrod Subdivision Queue (`$pl: parallel, SIME`)**: Maintains a max-heap priority queue of sub-intervals $[a_k, b_k]$ ranked by local Kronrod–Gauss error discrepancy $|I_{K21} - I_{G10}|$, bisecting the top-$K$ worst intervals in parallel across SIMD lanes.

```vetra
@error_band("E12060..E12079")
$enum: CalculusError : u16 {
    ERR_CALC_INDETERMINATE_ESSENTIAL_SINGULARITY = 12060,   # legacy IndeterminateEssentialSingularity: every L'Hopital order up to max_lhopital_depth is 0/0
    ERR_CALC_TAPE_MEMORY_EXHAUSTED               = 12061,   # legacy TapeMemoryExhausted: RevTape arena + spill budget exceeded
    ERR_CALC_SUBDIVISION_LIMIT_EXCEEDED          = 12062,   # legacy SubdivisionLimitExceeded (FailurePolicy::Strict only)
    ERR_CALC_NON_INTEGRABLE_POLE_DETECTED        = 12063,   # legacy NonIntegrablePoleDetected: NaN/inf concentrated at one abscissa
    ERR_CALC_INVALID_BOUNDS                      = 12064,   # NaN bound, or a == b == +-inf, or break point outside (a, b)
    ERR_CALC_DIMENSION_MISMATCH                  = 12065,   # vector/curve/surface/grid lengths incompatible
    ERR_CALC_NON_ANALYTIC_COMPLEX_STEP           = 12066,   # complex-step probe found a non-analytic operation in f
    ERR_CALC_STEP_SIZE_INVALID                   = 12067,   # h <= 0, non-finite h, or derivative order outside 1..=8
    ERR_CALC_INVALID_FRACTIONAL_ORDER            = 12068,   # alpha <= 0 (or alpha integer with a non-integer-order scheme requested)
    ERR_CALC_JET_ORDER_OVERFLOW                  = 12069,   # taylor order > 64 or exceeds TaylorJet[N] capacity
    ERR_CALC_COLORING_PATTERN_INCONSISTENT       = 12070,   # supplied sparsity pattern misses a structural non-zero found at run time
    ERR_CALC_CALLBACK_NON_FINITE                 = 12071,   # user callback returned NaN/inf where finite required (not an isolated singular point)
    ERR_CALC_OSCILLATORY_PARAM_INVALID           = 12072,   # omega == 0 or non-finite for QAWO/QAWF weights
    ERR_CALC_PATH_LIMIT_INCONCLUSIVE             = 12073,   # multivariate probing exhausted without agreement or refutation
    ERR_CALC_CUSTOM_RULE_CONFLICT                = 12074    # register_custom_rule for an op name that already has a rule
}

$struct: TaylorJet[N <- 8u] {
    Arr[float64:N] jet_coeffs;              # c_k = f^(k)(x0) / k!
}

$struct: SparseJacobianColoring {
    u32 num_colors_p;
    $arr[u32] column_color_map;
    Mat[float64] compressed_seed_matrix;
}

$struct: $state_calc_expr_uninitialized {
    u64 task_id;
}

$struct: $state_calc_limit_extrapolating {
    u32 richardson_tableau_row;
    float64 wynn_epsilon_est;
    float64 step_delta;
}

$struct: $state_calc_autodiff_forward_sweep {
    u64 primal_ops_count;
    u32 directional_seeds_active;
}

$struct: $state_calc_autodiff_reverse_adjoint {
    u64 adjoint_nodes_remaining;
    float64 grad_l2_norm;
}

$struct: $state_calc_quad_adaptive_bisect {
    u32 active_subintervals;
    float64 global_integral_sum;
    float64 global_error_bound;
}

$struct: $state_calc_converged_certified {
    float64 final_value;
    float64 certified_abs_error;
    u64 total_fn_evals;
}

$struct: $state_calc_singularity_or_nan_fault {
    CalculusError error_code;
    float64 offending_abscissa_x;
}

# Edge-list form (Form E, state-machines.md 1.6.1). Execution class: ASYNC actor; the active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "CalculusQuadStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_calc_expr_uninitialized, $struct:$state_calc_limit_extrapolating,
        $struct:$state_calc_autodiff_forward_sweep, $struct:$state_calc_autodiff_reverse_adjoint,
        $struct:$state_calc_quad_adaptive_bisect, $struct:$state_calc_converged_certified,
        $struct:$state_calc_singularity_or_nan_fault
    ];
    $init: $struct:$state_calc_expr_uninitialized;

    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_limit_extrapolating,       on: trigger);   # begin_wynn_epsilon_or_lhopital_limit
    $transition: (from: $state_calc_limit_extrapolating,       to: $state_calc_converged_certified,       on: clock, if: $state_calc_limit_extrapolating.step_delta <= 1e-12);
    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_autodiff_forward_sweep,    on: trigger);   # trace_wengert_primal_graph
    $transition: (from: $state_calc_autodiff_forward_sweep,    to: $state_calc_autodiff_reverse_adjoint,  on: clock);     # propagate_cotangent_adjoints_backward
    $transition: (from: $state_calc_autodiff_reverse_adjoint,  to: $state_calc_converged_certified,       on: clock, if: $state_calc_autodiff_reverse_adjoint.adjoint_nodes_remaining == 0u);
    $transition: (from: $state_calc_expr_uninitialized,        to: $state_calc_quad_adaptive_bisect,      on: trigger);   # seed_gauss_kronrod_21_root_interval
    $transition: (from: $state_calc_quad_adaptive_bisect,      to: $state_calc_singularity_or_nan_fault,  on: fault);     # non_integrable_pole_or_nan_encountered
    $transition: (from: $state_calc_quad_adaptive_bisect,      to: $state_calc_converged_certified,       on: clock, if: $state_calc_quad_adaptive_bisect.global_error_bound <= 1e-10);
}

# Working set: stack + $vmem.$tier0_cache (one 21-node panel per lane); heap of intervals in $vmem.$tier2_dram.
# Execution class: ASYNC (returns $handle); the callback `f` must be reentrant and is invoked from SIME lanes.
$pl: ($name <- "adaptive_gk_pipeline"; $threading <- SIME; $pipelining <- parallel; $issue_width <- 2) {
    $stage: 1 <- $fn:"evaluate_21_point_kronrod_abscissas"(Fn[float64(float64)] f, &KronrodNodeTable tbl, float64 lo, float64 hi) -> (float64 k21, float64 g10, float64 resabs, float64 resasc) {
        # 21 independent callback evaluations (SIME lanes); symmetric pairs f(c-dx), f(c+dx) summed before weighting
        $ret quad_panel_gk21(f, &tbl, lo, hi);
    };
    $stage: 2 <- $fn:"accumulate_gauss10_kronrod21_error"(float64 k21, float64 g10, float64 resabs, float64 resasc) -> float64 {
        # QUADPACK scaling of |K21 - G10| (Section 3.2)
        float64 e <- abs(k21 - g10);
        e <- (resasc != 0.0 && e != 0.0) ? resasc * min(1.0, pow(200.0 * e / resasc, 1.5)) : e;
        $ret max(e, 50.0 * 2.220446049250313e-16 * resabs);
    };
}

$fn: "execute_adaptive_gk_pipeline"(Fn[float64(float64)] f, float64 a, float64 b) -> Result[SolverReport[float64], CalculusError] {
    $ret IntegrateEngine::quad_gk(f, a, b, QuadRule1D::GK21, default);
}
```

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    LimitsEngine, LimitDirection, LimitMethod,
    DiffEngine, Dual64, IntegrateEngine, QuadRule1D
} $from "$std::advmath::calculus";

$fn: "entry_calculus_limits_demo"() -> i32 {
    # 1. Limit of sin(x)/x as x -> 0
    $var: auto lam_1 <- $lambda(float64 x): sin(x) / x;
    LimitReport lim <- LimitsEngine::limit_eval(lam_1, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);

    # 2. Second derivative of e^x at 1 by the 4th-order central stencil (expected 2.718281828459045, |err| < 1e-8)
    $var: auto lam_2 <- $lambda(float64 x): exp(x);
    float64 d2f <- DiffEngine::deriv_numeric(lam_2, 1.0, 2u);
    # 3. int_-1^1 dx/(1+x^2) = 2 atan(1) = pi/2 = 1.5707963267948966 by GK61
    $var: auto lam_3 <- $lambda(float64 x): 1.0 / (1.0 + x * x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(lam_3, -1.0, 1.0, QuadRule1D::GK61);
    assert_close(q.result, 1.5707963267948966, 1e-14, 0.0, "atan integral");
    assert_close(d2f, 2.718281828459045, 1e-8, 0.0, "d2/dx2 exp");
    $ret 0;
}

# Worked example 2: exact gradient and Hessian-vector product by AD, GK on a singular integrand, nsum
$fn: "entry_calculus_ad_and_singular_demo"() -> i32 {
    # Rosenbrock f(x, y) = (1-x)^2 + 100 (y - x^2)^2, minimum at (1, 1)
    $var: $arr[float64] x <- [-1.2, 1.0];
    $var: auto lam_rosen <- $lambda(&$arr[float64] p): (1.0 - p[0]) * (1.0 - p[0]) + 100.0 * (p[1] - p[0] * p[0]) * (p[1] - p[0] * p[0]);
    $var: $arr[float64] g <- DiffEngine::grad(lam_rosen, &x);
    # analytic gradient at (-1.2, 1): [2(x-1) - 400 x (y - x^2), 200 (y - x^2)] = [-215.6, -88.0]
    assert_close(g[0], -215.6, 1e-13, 0.0, "grad_x");
    assert_close(g[1],  -88.0, 1e-13, 0.0, "grad_y");

    # Endpoint singularity: int_0^1 ln(x) dx = -1 (tanh-sinh handles the log blow-up at 0 without help)
    $var: auto lam_4 <- $lambda(float64 t): log(t);
    SolverReport[float64] ln_int <- IntegrateEngine::quad_gk(lam_4, 0.0, 1.0, QuadRule1D::TanhSinhDoubleExp);
    assert_close(ln_int.result, -1.0, 1e-13, 0.0, "int ln");

    # Basel sum sum_{k>=1} 1/k^2 = pi^2/6 = 1.6449340668482264 (Euler-Maclaurin tail)
    $var: auto lam_5 <- $lambda(i64 k): 1.0 / ((k as float64) * (k as float64));
    SolverReport[float64] basel <- SeriesSum::nsum(lam_5, 1, None, default).unwrap();
    assert_close(basel.result, 1.6449340668482264, 1e-12, 0.0, "basel");
    $ret 0;
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — DUAL128, ORTHOGONAL QUADRATURE, EDGE CASES & BENCHMARKS

## 6.1 Missing Structs, `Dual64` Algebra & Orthogonal Quadrature Rules

```vetra
$struct: Dual128 {
    float128 val;
    float128 deriv;
    $fn:"constant"(float128 c) -> Dual128;
    $fn:"variable"(float128 x) -> Dual128;
}

$struct: KronrodNodeTable {
    u32 order_n;                   # e.g. 15, 21, 61
    $arr[float64] abscissas_x;
    $arr[float64] kronrod_weights;
    $arr[float64] gauss_weights;
}

# Dual64 elementary & transcendental overloads (chain rule: f(a+b*eps) = f(a) + f'(a)*b*eps)
$fn:"dual_sin"(Dual64 x) -> Dual64;
$fn:"dual_cos"(Dual64 x) -> Dual64;
$fn:"dual_exp"(Dual64 x) -> Dual64;
$fn:"dual_log"(Dual64 x) -> Dual64;
$fn:"dual_sqrt"(Dual64 x) -> Dual64;
$fn:"dual_pow"(Dual64 base, float64 exp) -> Dual64;

# Orthogonal quadrature nodes & weights (scipy.special.roots_* parity)
$fn:"roots_legendre"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_chebyt"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_chebyu"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_jacobi"(u32 n, float64 alpha, float64 beta) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_laguerre"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_hermite"(u32 n) -> ($arr[float64] x, $arr[float64] w);
$fn:"roots_gegenbauer"(u32 n, float64 alpha) -> ($arr[float64] x, $arr[float64] w);
$fn:"lebedev_rule"(u32 order) -> ($arr[Arr[float64:3]] unit_pts, $arr[float64] weights);
$fn:"newton_cotes"(u32 rn, i32 equal <- 0) -> ($arr[float64] weights, float64 error_coeff);
```

## 6.2 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `quad_gk(f, a, b)` with `a == b` | Returns `0.0` with `0.0` error in `O(1)` | Zero function evaluations |
| `quad_gk(f, a, b)` with `a > b` | Returns `-quad_gk(f, b, a)` | Signed Riemann orientation |
| Infinite bounds `(-inf, +inf)` or `[a, +inf)` | Automatic algebraic / `tanh-sinh` coordinate map | No manual substitution required |
| Integrand returns `NaN` or non-integrable pole | `CalculusError::ERR_CALC_NON_INTEGRABLE_POLE_DETECTED` | Halts via `$state_calc_singularity_or_nan_fault` |
| `RevTape` exceeds `$vmem` arena budget | `CalculusError::ERR_CALC_TAPE_MEMORY_EXHAUSTED` | Call `tape.clear()` between optimization steps, or use `RevTapeEx::checkpointed` |
| `a` or `b` is `NaN` | `Err(ERR_CALC_INVALID_BOUNDS)` | checked before any callback call |
| `f` returns `NaN` at one isolated abscissa (e.g. `sin(x)/x` at `0.0`) | the point is dropped and the interval re-bisected; `status = Converged` with a `fn_evals` penalty | the QUADPACK nodes never hit an endpoint, so interior singular points are met only by chance; tanh-sinh never evaluates endpoints |
| `f` returns `+-inf` / `NaN` on a whole sub-interval | `Err(ERR_CALC_CALLBACK_NON_FINITE)` | distinguishes a bad callback from a genuine pole |
| non-integrable pole, e.g. `1/x` on `[-1, 1]` | `status = DivergedOrNaN` (`Err(ERR_CALC_NON_INTEGRABLE_POLE_DETECTED)` when strict) | use `cauchy_principal_value` for the PV |
| `omega == 0` in `quad_oscillatory` | `Err(ERR_CALC_OSCILLATORY_PARAM_INVALID)` | for `cos` weight reduce to `quad_gk`; for `sin` the integral is `0` |
| `deriv_numeric(order = 0)` | returns `f(x)` | `order > 8` -> `ERR_CALC_STEP_SIZE_INVALID` |
| `fractional_deriv` with integer `alpha` | falls back to the integer-order stencil (Caputo and RL coincide up to the initial-data terms) | `alpha <= 0` -> `ERR_CALC_INVALID_FRACTIONAL_ORDER` |
| Jacobian with a user sparsity pattern that misses a non-zero | `Err(ERR_CALC_COLORING_PATTERN_INCONSISTENT)` after a one-pass verification probe with a random dense seed | pattern is verified once per colouring, cached in the `SparseJacobianColoring` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CalculusError` -> `@error_band("E12060..E12079")` (15 of 20 codes used: `E12060..E12074`; `E12075..E12079` free headroom). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity**: `Dual64` forward mode is `O(1)` per scalar input (`O(N)` for full gradient); `RevTape` reverse mode is `O(1)` backward sweeps for scalar outputs regardless of `N`; `GK21` is `O(21 * subdivisions)`.
- **Thread-safety & Memory ownership**: `LimitsEngine`, `DiffEngine`, and `IntegrateEngine` methods are reentrant and `$sync`-safe provided the user callback is; `RevTape` is thread-local / single-owner (mutating operations). Result structs (`SolverReport`, `LimitReport`, `Mat`) own their `$vmem` buffers (default `$tier2_dram`; `Mat` results of GPU callbacks stay in `$tier1_vram`). Quadrature scratch (21-node panels, Fornberg stencils) lives on the stack / `$tier0_cache`; the interval heap and `RevTape` arena are `$tier2_dram` (tape spill `$tier3_cxl`).
- **Determinism / numerics**: `Reproducibility::BitExact` (default) fixes the reduction order (pairwise summation over a fixed tree, no FMA re-association across panel boundaries), so results are identical on x86-64 (AVX2/AVX-512) and ARM64 (NEON/SVE2) and for any worker count; `Reproducibility::Fast` allows lane-width-dependent reduction and FMA contraction (differences stay within `a few ulp` of the sum). Callbacks are never evaluated speculatively beyond the nodes the rule defines, so a user callback with side effects sees a deterministic call sequence (per lane).

```vetra
$test: "advmath_calculus_dual_and_quad_smoke" {
    # d/dx (sin(x^2)) at x = 1.0 == 2 * cos(1.0)
    $var: auto lam_13 <- $lambda(Dual64 x): dual_sin(x * x);
    (float64 v, float64 dv) <- DiffEngine::deriv_forward_dual(
        lam_13, 1.0
    );
    assert_close(dv, 2.0 * cos(1.0), 1e-13, 0.0, "forward dual derivative");

    # int_0^pi sin(x) dx == 2.0
    $var: auto lam_14 <- $lambda(float64 x): sin(x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(
        lam_14, 0.0, 3.141592653589793, QuadRule1D::GK21
    );
    assert_close(q.result, 2.0, 1e-12, 0.0, "int_0^pi sin");
}

$test: "advmath_calculus_edge_cases" {
    # a == b: zero evaluations
    $var: auto lam_6 <- $lambda(float64 x): 1.0 / 0.0;
    SolverReport[float64] z <- IntegrateEngine::quad_gk(lam_6, 2.0, 2.0, QuadRule1D::GK21);
    assert_eq(z.result, 0.0); assert_eq(z.fn_evals, 0u64);
    # reversed bounds flip the sign
    $var: auto lam_7 <- $lambda(float64 x): x;
    SolverReport[float64] r <- IntegrateEngine::quad_gk(lam_7, 1.0, 0.0, QuadRule1D::GK21);
    assert_close(r.result, -0.5, 1e-14, 0.0, "reversed bounds");
    # limits: sin(x)/x -> 1, and 1/x two-sided does not exist
    $var: auto lam_8 <- $lambda(float64 x): sin(x) / x;
    LimitReport l1 <- LimitsEngine::limit_eval(lam_8, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);
    assert_true(l1.exists); assert_close(l1.value, 1.0, 1e-10, 0.0, "sinc limit");
    $var: auto lam_9 <- $lambda(float64 x): 1.0 / x;
    LimitReport l2 <- LimitsEngine::limit_eval(lam_9, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);
    assert_false(l2.exists);
    assert_eq(l2.continuity, ContinuityClass::InfiniteAsymptoticPole);
    # fractional derivative oracle: D^{1/2} t at t = 1 is Gamma(2)/Gamma(1.5)
    $var: auto lam_10 <- $lambda(float64 t): t;
    float64 fd <- DiffEngine::fractional_deriv(lam_10, 0.5, 1.0, 0.0, FractionalDef::RiemannLiouville);
    assert_close(fd, 1.1283791670955126, 5e-3, 0.0, "RL half derivative (O(h) scheme)");
}

$bench: "quad_gk21_smooth_exp"(iterations: 1000, warmup: 50) {
    $var: auto lam_11 <- $lambda(float64 x): exp(-x * x);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(lam_11, -4.0, 4.0, QuadRule1D::GK21);
    black_box(&q);
}

$bench: "revtape_grad_rosenbrock_1000d"(iterations: 100, warmup: 10) {
    $var: $arr[float64] x <- $arr::filled(1000u64, 1.0);
    $var: $arr[float64] g <- DiffEngine::grad(rosenbrock_nd, &x);   # one reverse sweep, cost independent of n
    black_box(&g);
}
```

## 6.3 Helper Definitions, `$vmem` Behaviour and Additive Export

```vetra
# Single-panel Gauss-Kronrod (used by the GK21 pipeline of Section 4.1); COMPUTE, 21 callback calls
$fn:"quad_panel_gk21"(Fn[float64(float64)] f, &KronrodNodeTable tbl, float64 lo, float64 hi) -> (float64 k21, float64 g10, float64 resabs, float64 resasc);

# Gamma-weighted L1 scheme weights for Caputo with 0 < alpha < 1: b_j = (j+1)^(1-alpha) - j^(1-alpha)
$fn:"caputo_l1_weights"(float64 alpha, u64 n) -> Result[$arr[float64], CalculusError];

# Grunwald-Letnikov weights w_k = (-1)^k C(alpha, k); recurrence, O(n)
$fn:"gl_weights"(float64 alpha, u64 n) -> Result[$arr[float64], CalculusError];

$export: {
    LimitOptions, LimitsEngineEx, SeriesSum, StencilWeights, FiniteDifferenceTools,
    JacobianMode, Dual2, RevTapeEx, DiffEngineEx, IntegrateEngineEx,
    quad_panel_gk21, caputo_l1_weights, gl_weights
};
```

`$vmem` summary: stack/`$tier0_cache` for panels, Taylor jets (`TaylorJet[N]`, `N <= 64` = 512 B) and Fornberg weights; `$tier2_dram` for the interval heap (`O(max_subdivisions)` entries of 32 B), tapes and result matrices; `$tier3_cxl` only for tape spill and Smolyak grids above `2^26` points; `$tier1_vram` only when the callback itself is a GPU kernel. No call in this library allocates inside the inner node loop.

---

# 7. EXECUTION CLASSES, ASYNC TWINS & MIGRATION TABLES

## 7.1 Execution Class of Every API Group

| API group | Class | Complexity | Memory / tier | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `limit_eval`, `check_continuity`, `find_asymptotes`, `verify_squeeze`, `asymptotic_equivalence` | `COMPUTE` | `O(levels * 2^levels)` callbacks worst case, typically `< 200` | stack | bounded by `tol.max_evals` |
| `limit_multivariate_path_check` | `COMPUTE` (`ASYNC` twin for expensive `f_nd`) | `O(angular_probes * levels)` | stack | refutation-only (see 1.2) |
| `limit_sequence_accel`, `limit_sequence_levin`, `nsum`, `nprod` | `COMPUTE` | `O(max_terms^2)` for Wynn, `O(N)` for sums | `$tier0_cache` table `O(max_terms^2)` | Neumaier/pairwise summation |
| `Dual64`/`Dual128`/`HyperDual`/`Dual2` algebra, `dual_*` functions | `COMPUTE` (inline, no call overhead after inlining) | `O(1)` per op, 2-4x primal cost | registers | `Dual64` is a 16-byte POD that vectorises as 2 lanes |
| `deriv_numeric`, `derivative_richardson`, `gradient_samples`, `diff_samples`, `fornberg_weights` | `COMPUTE` | `O(order)`..`O(order^2)` callbacks | stack | |
| `grad`, `jvp`, `vjp`, `hvp`, `jacobian`, `hessian` (user callback not `$async`) | `COMPUTE` | see 2.2 | tape in `$tier2_dram` | `RevTape` allocation grows by TLB/page-table commit (the only gate, owned by `$vmem`) |
| `*_async` twins (`limit_eval_async`, `quad_gk_async`, `jacobian_async`, `monte_carlo_nd_async`, `dblquad_async`) | `ASYNC` | as the sync form | as above | return `$handle[Result[..]]`, complete via `$intr_cycle`, check `CancelToken` once per outer iteration (`ERR_ADV_MATH_CANCELLED` when it fires) |
| `quad_gk`, `quad_points`, `quad_oscillatory`, `cauchy_principal_value`, `tanhsinh`, `romb`, `trapezoid`, `simpson`, `cumulative_*` | `COMPUTE` | `O(21 * subdivisions)` | `$tier2_dram` heap | |
| `dblquad`, `tplquad`, `nquad`, `cubature`, `monte_carlo_nd`, `qmc_quad`, `flux_surface` | `COMPUTE` for `<= 2^16` evaluations, otherwise the runtime routes to the `ASYNC` twin and the sync form returns `Err(ERR_ADV_MATH_BUDGET_EXHAUSTED)` | `O(evals)` | `$tier2_dram` | the `2^16` threshold is `SolverTolerance.max_evals` default scaled by `$tc` priority; blocking on a big integral inside a routine would violate the Hyper-Async rule |
| `roots_*`, `lebedev_rule`, `newton_cotes` | `COMPUTE` (table lookup / `O(n^2)` Golub-Welsch) | `O(n^2)` | `$tier2_dram` result | cached per `(family, n)` in a lock-free table (`$sync`-safe) |
| `$stmac` / `$pl` pipeline | `ASYNC` | n/a | state arena in `$tier0_cache` | state-pointer commit is the one SYNC-GATE |

```vetra
# ASYNC integration of an expensive callback with cancellation; the caller never blocks
$async $fn:"integrate_with_deadline"(Fn[float64(float64)] f) -> Result[float64, CalculusError] {
    $var: CancelToken tok <- CancelToken::new();
    $var: $handle[Result[SolverReport[float64], CalculusError]] h <- ~> IntegrateEngineEx::quad_gk_async(f, 0.0, 1.0e3, QuadRule1D::GK61, default, &tok);
    $var: Result[SolverReport[float64], CalculusError] r <- await h;
    $var: auto lam_12 <- $lambda(SolverReport[float64] rep): rep.result;
    $ret r.map(lam_12);
}
```

## 7.2 Migration Table: Upstream Equivalent -> Vetra

| Source | Upstream call | Vetra |
| :--- | :--- | :--- |
| C (GSL) | `gsl_integration_qags`, `qagi`, `qawo`, `qawf`, `qaws`, `qawc`, `qagp`, `qng`, `cquad`, `glfixed` | Section 3.2 table |
| C (GSL) | `gsl_deriv_central/forward/backward` | `deriv_numeric(.., CentralO4 / ForwardO1 / BackwardO1)` (GSL's adaptive `h` = `h = NaN`) |
| C (GSL) | `gsl_monte_plain / miser / vegas` | `monte_carlo_nd` with `PlainPseudoRandom` / `VegasAdaptiveImportance` (`MISER` recursive stratified: `McEngineKind::MiserStratified` PENDING, see Section 8) |
| C (GSL) | `gsl_sum_levin_u_accel / utrunc_accel` | `limit_sequence_levin` / `nsum` |
| C++ (Boost.Math) | `quadrature::tanh_sinh / exp_sinh / sinh_sinh / gauss<double, N> / gauss_kronrod / trapezoidal / naive_monte_carlo` | `TanhSinhDoubleExp`, `exp_sinh`, `sinh_sinh`, `quad_gauss_fixed`, `GK15/21/61`, `Romberg`/`trapezoid`, `monte_carlo_nd` |
| C++ (Boost.Math) | `differentiation::finite_difference_derivative`, `complex_step_derivative`, `autodiff::make_fvar<T, N>` | `deriv_numeric`, `deriv_complex_step`, `TaylorJet[N]` / `taylor_coeffs` |
| C++ (Eigen unsupported) | `AutoDiffScalar`, `NumericalDiff` | `Dual64` / `jacobian_mode(Forward)`, `deriv_numeric` |
| Java (Commons Math) | `SimpsonIntegrator`, `RombergIntegrator`, `TrapezoidIntegrator`, `LegendreGaussIntegrator`, `IterativeLegendreGaussIntegrator` | `quad_samples("Simpson")` / `Romberg` / `quad_gauss_fixed` / `GaussLegendre` |
| Java (Commons Math) | `DerivativeStructure`, `FiniteDifferencesDifferentiator`, `SparseGradient` | `TaylorJet[N]`, `deriv_numeric`, sparse colouring |
| Python (SciPy) | `quad`, `quad_vec`, `dblquad`, `tplquad`, `nquad`, `fixed_quad`, `trapezoid`, `simpson`, `romb`, `cumulative_trapezoid`, `cumulative_simpson`, `qmc_quad`, `cubature`, `tanhsinh`, `nsum`, `lebedev_rule`, `newton_cotes` | `SciPyIntegrateDifferentiateParity` (Section 3) + `SeriesSum::nsum` (1.3) |
| Python (SciPy) | `solve_ivp`, `odeint`, `ode`, `solve_bvp` | N-A here: owned by [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) |
| Python (SciPy) | `differentiate.derivative / jacobian / hessian`, `misc.derivative` (removed), `numpy.gradient`, `numpy.diff` | `derivative`/`jacobian`/`hessian` (Section 3), `derivative_richardson`, `gradient_samples`, `diff_samples` |
| Python (JAX) | `grad`, `value_and_grad`, `jacfwd`, `jacrev`, `hessian`, `jvp`, `vjp`, `linearize`, `custom_jvp`, `custom_vjp`, `experimental.jet` | `RevTape::backward`, `jacobian_mode(Forward / Reverse)`, `hessian`, `jvp`, `vjp`, `linearize`, `register_custom_rule`, `taylor_coeffs` |
| Python (PyTorch) | `autograd.functional.jacobian / hessian / jvp / vjp / hvp`, `torch.autograd.grad` | `DiffEngineEx` for scalar-parameter numerical code; tensor autograd is WUBE (`$std::ml`) |
| Python (mpmath / SymPy) | `mpmath.diff`, `taylor`, `limit`, `nsum`, `nprod`, `quad`, `quadts`, `quadgl`, `richardson`, `shanks`, `levin`; `sympy.limit` (Gruntz) | `taylor_coeffs`, `limit_eval`, `nsum`/`nprod`, `quad_gk` with `TanhSinhDoubleExp` / `GaussLegendre`, Richardson/Wynn/Levin stages. Symbolic Gruntz limits: Not provided (numerical certification only, with the jet-based `0/0` resolution) |
| Rust | `num-dual` (`Dual`, `Dual2`, `Dual3`, `HyperDual`), `autodiff`, `peroxide`, `gauss-quad`, `quadrature`, `tanh-sinh` | `Dual64`, `Dual2`, `HyperDual`, `TaylorJet[N]`, `GaussLegendre`/`GK*`, `TanhSinhDoubleExp` |
| Not provided | GIL-bound `ctypes` QUADPACK callbacks; interactive `Mathematica`-style symbolic integration (Risch) | integrands are Vetra closures (no FFI trampoline); symbolic integration is outside the numerical library |

---

# 8. GAPS AND CROSS-REFERENCES

> **PENDING CONVENTION (R2-D5-02)**: `$@Hod: "vmem_tier"(...)` (seed spelling) is not defined in `conventions/`; it was removed here and the working-set tier is stated in prose/comments. A per-function tier placement decorator would be `$@vmem_tier($tier0_cache)`; until the conventions define it, tier placement is decided by the allocator at the declaration site (containers-and-constants.md Section 5, `$vmem` tier rules).

> **PENDING CONVENTION (R2-D5-03)**: `McEngineKind::MiserStratified` (GSL `MISER` recursive stratified sampling) is listed in the migration table but not added to the `McEngineKind` enum; proposed as an additive variant after the registry/enum freeze of the owner of `std-advmath`.

- Cross-links: [`std-advanced-math-library.md`](std-advanced-math-library.md) (`SolverReport`, `CancelToken`), [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) (closed-form sums, `taylor_series`, Wynn/Levin in `sequences_series`), [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) (`solve_ivp`), [`std-linalg-decompositions-solvers-library.md`](std-linalg-decompositions-solvers-library.md) (`Mat`, QR/SVD used by `lstsq` stencils), [`std-transforms-library.md`](std-transforms-library.md) (FFT convolution for fractional kernels and Filon weights), [`weights-update-and-backpropagation-engine.md`](../../engines/weights-update-and-backpropagation-engine.md) (WUBE tensor autograd), [`state-machines.md`](../../conventions/state-machines.md).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `derivative`, `gradient`, `jacobian`, `hessian` | expr, vars | expr | `DomainError` | finite differences | [grad](../../adv-math-calc/calculus/grad/derivatives.md) |
| `integrate`, `integrate_definite` | expr, var, bounds | expr + domain + C | `NonElementary`, `Diverges` | adaptive quadrature | [integral](../../adv-math-calc/calculus/integral/integrals.md) |
| `limit` | expr, point, side | value/Inf | `Undetermined` | series hand-off | [limits](../../adv-math-calc/calculus/limits/limits.md) |
| `residue`, `contour_integral` | f, pole/contour | complex | `EssentialSingularity` | numeric contour | [residues](../../adv-math-calc/calculus/residues/residues.md) |


## Additional source libraries: symbolic math (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `gmpy2` | arbitrary precision numbers | decimal and fraction modules (big integers) |
