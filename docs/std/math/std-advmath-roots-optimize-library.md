# ADVMATH PACKAGE MEMBER: ROOT FINDING, SEARCHING & OPTIMIZATION ($std::advmath::roots, optimize)

- **NOTE**: Member #5 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::roots`, `$std::advmath::optimize` (complete **`scipy.optimize`** parity), and `$std::advmath::odr` (complete **`scipy.odr`** orthogonal distance regression).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders are never used in library code.
- **NOTE (execution model)**: every solver method is pure-local `COMPUTE` on the calling routine (no parking, no gate); every entry point named in Section 6.1 has an `*_async` twin returning `$handle[Result[T, RootsOptimizeError]]` that completes through `$intr`/`$intr_cycle` and honours a `CancelToken`/`SolverBudget` ([umbrella Section 2.3](std-advanced-math-library.md)). Population solvers (`cma_es`, `differential_evolution`, `particle_swarm`, `nsga2_multiobjective`) evaluate candidates in parallel on the `$worker_pool` and join with a `$wait_group`; they never park an OS thread. There is no user-callable `SYNC-GATE` in this package.
- **NOTE (memory)**: iterates, gradients and L-BFGS history (`2 m n` floats) live in `$vmem.$tier0_cache` when they fit in 32 KiB and in `$tier2_dram` otherwise; DL-optimizer state (`$preg` buffers) is owned by the `$param` placement (`$tier1_vram` / `$tier0_cache`, [`containers-and-constants.md`](../../conventions/containers-and-constants.md)); MILP node pools and BayesOpt Gram matrices use `$tier2_dram` (spilling to `$tier3_cxl` above a configurable cap).
- > **PENDING CONVENTION (R2-D1-06)**: parameter-borrow spelling `$mut T x` and `$static $mtd:` follow the dominant corpus usage; the owner has not yet fixed the receiver/borrow notation. See `gaps/D1.md` (also R2-D1-05 for matrix helper names).

---

## Table of Contents

1. [Root finding: 1D bracketed, open/high-order, polynomial & multivariate](#1-root-finding--1d-bracketed-openhigh-order-polynomial--multivariate-stdadvmathroots)
2. [Deterministic, constrained & global search / optimisation](#2-deterministic-constrained--global-search--optimization-stdadvmathoptimize)
3. [KKT certificates, strong Wolfe line search & formal `$stmac`](#3-kkt-optimality-certificates-strong-wolfe-line-search--formal-stmac-specification)
4. [End-to-end worked examples](#4-end-to-end-worked-examples)
5. [Algorithm reference tables](#5-algorithm-reference-tables-orders-defaults-stopping-rules)
6. [Complete API reference addendum: trust-region, MILP, elementwise finders, errors, benchmarks](#6-complete-api-reference-addendum--trust-region-milp-edge-cases--benchmarks)
7. [Migration table](#7-migration-table-c--c--java--python--rust---vetra)

---

# 1. ROOT FINDING — 1D BRACKETED, OPEN/HIGH-ORDER, POLYNOMIAL & MULTIVARIATE (`$std::advmath::roots`)

| Root-Finding Class | Available Algorithms | Convergence Order / Guarantees |
| :--- | :--- | :--- |
| **1D Bracketed ($f(a)f(b)\le 0$)** | `Bisection` ($p=1$), `RegulaFalsiIllinois`, `RegulaFalsiAndersonBjorck`, `Ridders`, **`BrentQ`**, **`TOMS748`** | Guaranteed convergence; `BrentQ` / `TOMS748` achieve superlinear $\approx 1.84$–$2.7\times$ with zero failures |
| **1D Open & High-Order** | `Secant` ($1.618$), **`NewtonRaphson`** ($p=2$), **`Halley`** ($p=3$, uses $f, f', f''$), **`Householder`** ($p=d+1$), `Steffensen` ($p=2$ deriv-free), `Muller` (complex) | Rapid local convergence with safe guarded step fallback; supports `Dual64`/`HyperDual` exact derivs |
| **All-Roots Polynomial Solvers** | `CompanionQR` (Francis eigen), **`AberthEhrlich`**, **`Laguerre`**, `Bairstow` (real quad factors), **`SturmRealIsolation`** | Finds *all* $N$ complex/real roots simultaneously (cubic local convergence in `AberthEhrlich`) |
| **Multivariate Non-Linear $F(\mathbf{x})=\mathbf{0}$**| `MultivarNewton` (Armijo damped), **`BroydenGood` / `BroydenBad`**, **`PowellHybrid` (`hybr`/`hybrj`)**, **`LevenbergMarquardt`**, `AndersonMixing`, `NewtonKrylov`, `DfSane`, **`ArcLengthHomotopy`** | Trust-region dogleg globalized convergence + continuation tracking past turning-point bifurcations |
| **Fixed point $x = g(x)$** | `Picard`, `AitkenDelta2`, `SteffensenFixedPoint` (the `scipy.optimize.fixed_point` accelerator) | linear / quadratic (Steffensen) |

```vetra
$enum: RootMethod1D   {
    Bisection, RegulaFalsiIllinois, RegulaFalsiAndersonBjorck, Ridders, BrentQ, TOMS748,
    Secant, NewtonRaphson, SafeguardedNewton, Halley, HouseholderOrder4, Steffensen, MullerComplex
}
$enum: PolyRootMethod { AberthEhrlich, CompanionMatrixQR, LaguerreDeflate, BairstowRealQuad, JenkinsTraub }
$enum: RootMethodND   {
    MultivarNewtonArmijo, BroydenGood, BroydenBad, PowellHybridTrustRegion, LevenbergMarquardtSystem,
    AndersonMixing, NewtonKrylov, DfSane, ArcLengthContinuation
}
$enum: FixedPointMethod { Picard, AitkenDelta2, SteffensenFixedPoint }

$struct: RootResults {                          # scipy.optimize.RootResults parity
    float64 root;
    u64 iterations;
    u64 function_calls;
    bool converged;
    ConvergenceStatus flag;
}

$cls: "RootFinder1D" {
    $mtd: "solve_bracket"(Fn[float64(float64)] f, float64 a, float64 b, RootMethod1D method <- RootMethod1D::BrentQ, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_bracket_async"(Fn[float64(float64)] f, float64 a, float64 b, RootMethod1D method <- RootMethod1D::BrentQ, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[SolverReport[float64], RootsOptimizeError]];
    $mtd: "solve_newton_dual"(Fn[Dual64(Dual64)] f_dual, float64 x0, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_newton_safeguarded"(Fn[Dual64(Dual64)] f_dual, float64 a, float64 b, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];   # Newton step inside the bracket, bisection when it leaves (rtsafe)
    $mtd: "solve_halley"(Fn[HyperDual(HyperDual)] f_hdual, float64 x0, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_secant"(Fn[float64(float64)] f, float64 x0, float64 x1, SolverTolerance tol <- default) -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "solve_muller"(Fn[cmplx-float64(cmplx-float64)] f, cmplx-float64 x0, cmplx-float64 x1, cmplx-float64 x2, SolverTolerance tol <- default) -> Result[SolverReport[cmplx-float64], RootsOptimizeError];
    $mtd: "isolate_all_brackets"(Fn[float64(float64)] f, float64 x_min, float64 x_max, u32 subdivisions <- 256u) -> $arr[(float64 a, float64 b)];
    $mtd: "expand_bracket"(Fn[float64(float64)] f, float64 x0, float64 initial_step <- 0.1, float64 growth <- 1.6, u32 max_expansions <- 60u) -> Result[(float64, float64), RootsOptimizeError];   # outward geometric search for a sign change
    $mtd: "fixed_point"(Fn[float64(float64)] g, float64 x0, FixedPointMethod method <- FixedPointMethod::SteffensenFixedPoint, SolverTolerance tol <- default) -> Result[RootResults, RootsOptimizeError];
}

# Coefficient order: every `coeffs_desc` argument below is DESCENDING (highest degree first, as numpy.roots); the ascending-order `Poly[T]` of std-linalg-polynomials-library.md converts with `Poly::to_desc()` / `Poly::from_desc()` (O(d) reverse).
$cls: "PolyRootSolver" {
    $mtd: "solve_all"(&$arr[cmplx-float64] coeffs_desc, PolyRootMethod method <- PolyRootMethod::AberthEhrlich) -> Result[$arr[cmplx-float64], RootsOptimizeError];
    $mtd: "aberth_ehrlich"(&$arr[float64] real_coeffs_desc) -> Result[$arr[cmplx-float64], RootsOptimizeError];
    $mtd: "sturm_real_root_count"(&$arr[float64] coeffs_desc, float64 a, float64 b) -> u32;
    $mtd: "descartes_sign_changes"(&$arr[float64] coeffs_desc) -> u32;              # upper bound on positive real roots
    $mtd: "root_bounds"(&$arr[cmplx-float64] coeffs_desc) -> (float64 cauchy_upper, float64 fujiwara_upper, float64 lower_bound);
    $mtd: "squarefree_part"(&$arr[float64] coeffs_desc) -> $arr[float64];            # Yun: p / gcd(p, p'); detects multiplicities
    $mtd: "polish_roots"(&$arr[cmplx-float64] coeffs_desc, &$arr[cmplx-float64] approx_roots, u32 newton_steps <- 3u) -> $arr[cmplx-float64];
    $mtd: "solve_in_precision"(&$arr[float64] coeffs_desc, MultiPrecisionContext ctx) -> Result[$arr[cmplx-float64], RootsOptimizeError];   # for Wilkinson-type ill-conditioning
}

$cls: "RootFinderND" {
    $mtd: "solve_system"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x0, RootMethodND method <- RootMethodND::PowellHybridTrustRegion, SolverTolerance tol <- default, JacobianSource jac <- JacobianSource::ForwardAD) -> Result[SolverReport[$arr[float64]], RootsOptimizeError];
    $mtd: "solve_system_async"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x0, RootMethodND method <- RootMethodND::PowellHybridTrustRegion, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[SolverReport[$arr[float64]], RootsOptimizeError]];
    $mtd: "track_homotopy"(Fn[$arr[float64](&$arr[float64], float64)] H_x_lambda, &$arr[float64] x0_at_0, float64 lambda_end <- 1.0) -> Result[$arr[(float64 lambda, $arr[float64] x)], RootsOptimizeError];
}
```

## 1.1 1D method details and selection

| Method | Order `p` / evals per iter -> efficiency index | Needs | Failure modes | Defaults |
| :--- | :--- | :--- | :--- | :--- |
| `Bisection` | 1 (halves the bracket) / 1 eval -> 1 | bracket | none | iteration count `ceil(log2((b - a) / tol_x))`, `tol_x = abs_tol + rel_tol |x|` |
| `RegulaFalsiIllinois` | 1.442 / 1 | bracket | none (Illinois halves the stale endpoint's `f` weight) | |
| `RegulaFalsiAndersonBjorck` | ~1.7 / 1 | bracket | none | |
| `Ridders` | 2 per iter, 2 evals -> `sqrt(2) = 1.414` | bracket | none; requires `f` real-valued | |
| `BrentQ` | superlinear (inverse quadratic interpolation + secant + bisection safeguard) | bracket | none; worst case `<= (log2((b-a)/tol))^2` evals | `xtol = abs_tol`, `rtol = max(rel_tol, 4 eps)` |
| `TOMS748` | asymptotic efficiency `1.6511` (4 evals per 3.. cycle: Alefeld–Potra–Shi) | bracket | none; fewest evals of bracketing methods on smooth `f` | |
| `Secant` | `(1 + sqrt 5)/2 = 1.618` / 1 | two starts | divergence, `f(x1) = f(x0)` -> `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE` | |
| `NewtonRaphson` | 2 / 1 `f` + 1 `f'` (AD: dual number, `~2x` cost) -> `1.414` | `f'` (`Dual64`) | overshoot, `f' = 0`, cycles | |
| `SafeguardedNewton` | 2 locally, bisection fallback | bracket + `f'` | none | |
| `Halley` | 3 / `f`, `f'`, `f''` (`HyperDual` gives both in one pass) -> `1.442` | `f''` | as Newton | |
| `HouseholderOrder4` | 4 / `f, f', f'', f'''` | derivatives | as Newton | `d` selectable (`p = d + 1`) |
| `Steffensen` | 2 / 2 evals, derivative-free -> `1.414` | start | stalls when `g'(x*) = 1` | |
| `MullerComplex` | `1.839` / 1 | three starts | complex arithmetic only; real roots may drift off axis -> polished | |

**Multiple roots.** For a root of multiplicity `m > 1`, Newton degrades to linear convergence with rate `(m-1)/m`; the library detects this when successive error ratios stay `> 0.45` over 5 iterations, estimates `m = round(1 / (1 - r))`, switches to the modified step `x - m f/f'` (restores order 2), and reports `RootResults.flag = Converged` with a warning counter `roots.multiplicity_detected`. Bracketing methods cannot find an even-multiplicity root (no sign change): `solve_bracket` then returns `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN`; use `expand_bracket` on `f'` or `squarefree_part` for polynomials.

**Bracket validity.** `solve_bracket(f, a, b)` evaluates `f(a)`, `f(b)`: `f(a) == 0` or `f(b) == 0` returns that endpoint after exactly 2 evaluations; same signs (`f(a) f(b) > 0`) -> `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN`; NaN at an endpoint -> `ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE`; `a > b` is swapped silently. Discontinuous `f` with a sign change (e.g. `1/x` on `[-1, 1]`) converges to the *discontinuity*, which is reported with `residual_norm > tol` and `estimated_error` small - callers must check `residual_norm`.

## 1.2 Polynomial roots: algorithms, bounds and conditioning

- **`AberthEhrlich`** (default for all-roots): simultaneous iteration `z_i <- z_i - w_i / (1 - w_i * sum_{j != i} 1/(z_i - z_j))`, `w_i = p(z_i)/p'(z_i)`; local order 3; initial approximations on a circle of radius from the Cauchy/Fujiwara bound with a non-symmetric angular offset (avoids symmetric stagnation); `O(n^2)` per sweep, `~10-20` sweeps for well-separated roots; stopping when every `|p(z_i)| <= 4 n eps * sum |a_k| |z_i|^k` (a backward-error criterion, tighter than the residual test).
- **`CompanionQR`**: eigenvalues of the balanced companion matrix by Francis double-shift QR (`O(n^3)`, backward stable in the coefficient norm); robust default for `n <= 20`; the balancing step is mandatory (accuracy of small roots).
- **`LaguerreDeflate`**: cubic convergence for simple real roots, almost globally convergent; deflation error growth is mitigated by forward/backward deflation chosen by root magnitude and by final polishing against the original polynomial.
- **`JenkinsTraub`** (three-stage `CPOLY`/`RPOLY`): the production general-purpose solver for large degree (`n > 50`), `O(n^2)`.
- **`BairstowRealQuad`**: real quadratic factors of real polynomials, locally quadratic; fails near complex conjugate multiple roots.
- **Counting/isolation**: `sturm_real_root_count(p, a, b)` is exact (Sturm sequence with sign counting on the squarefree part); `descartes_sign_changes` gives an upper bound for positive roots with equal parity.
- **Bounds**: Cauchy `1 + max |a_k / a_n|`, Fujiwara `2 max(|a_{n-1}/a_n|, |a_{n-2}/a_n|^{1/2}, ..., |a_0/(2 a_n)|^{1/n})` (the latter is sharper); the lower bound is the Cauchy bound of the reversed polynomial.
- **Ill-conditioning**: the Wilkinson polynomial `prod_{k=1}^{20} (x - k)` has root condition numbers of order `10^13`-`10^14` (largest near roots 14-16); `Float64` retains almost no correct digits in the middle roots for `n = 20` when the coefficients are rounded. `solve_in_precision` runs the solver in `MultiPrecisionContext` (`>= 128` bits recommended) and rounds at the end. A `SolverReport.condition_number_est > 1e14` triggers the umbrella's automatic promotion ([umbrella Section 5.3](std-advanced-math-library.md)).
- **Multiplicities**: `squarefree_part` (Yun) and `polish_roots` cluster roots with `|z_i - z_j| < 10 * (n eps)^{1/m}` into multiplicity-`m` groups; the clustered root is reported with its multiplicity in `SolverReport` metadata.

## 1.3 Multivariate methods

| `RootMethodND` | Update / step | Jacobian | Globalisation | Best for |
| :--- | :--- | :--- | :--- | :--- |
| `MultivarNewtonArmijo` | solve `J dx = -F`, backtrack `||F(x + a dx)|| <= (1 - c a)||F||`, `c = 1e-4` | exact/AD/FD | Armijo line search on `||F||^2` | smooth, good start |
| `BroydenGood` / `BroydenBad` | rank-1 secant update of `J` (good) or `J^-1` (bad) | initial FD/AD, then updates | line search | expensive `F`, moderate `n` |
| `PowellHybridTrustRegion` (`hybr`/`hybrj`) | dogleg between Newton and steepest-descent (Cauchy) steps, `MINPACK` | FD (`hybr`) or exact (`hybrj`), Broyden updates | trust region `delta` | **default**, `n <= 1000` |
| `LevenbergMarquardtSystem` (`lm`) | `(J^T J + mu D^T D) dx = -J^T F` | exact/FD | adaptive `mu` | over/under-determined, rank-deficient |
| `AndersonMixing` (`anderson`) | `x_{k+1} = x_k + beta F_k - sum gamma_i ...` over a window `m = 5` | none | none | fixed-point style maps, large `n` |
| `NewtonKrylov` (`krylov`) | inexact Newton with GMRES, forcing term `eta_k` (Eisenstat–Walker) | matrix-free `J v` (AD directional) | line search | `n > 10^4`, PDE discretisations |
| `DfSane` | spectral residual method, derivative-free, nonmonotone line search | none | nonmonotone | very large `n`, no `J` |
| `ArcLengthContinuation` | pseudo-arclength predictor-corrector (Keller) on `H(x, lambda) = 0` | exact/AD | step control on arclength | turning points, bifurcations |

`track_homotopy(H, x0, lambda_end)` returns the branch as `(lambda, x)` pairs; `lambda` is non-monotone at fold points, which is why the interface is arclength-parameterised. Termination: `lambda_end` crossed, a singular `[H_x | H_lambda]` (branch point -> `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE`), or the step size underflows.

---

# 2. DETERMINISTIC, CONSTRAINED & GLOBAL SEARCH / OPTIMIZATION (`$std::advmath::optimize`)

## 2.1 Optimization Families & Mathematical Programming
| Optimization Category | Algorithms & Methods | Handles |
| :--- | :--- | :--- |
| **1D & Derivative-Free N-D** | `GoldenSection`, `Brent1D`, `BoundedBrent`, **`NelderMead`**, **`Powell`**, `COBYLA`, `COBYQA` | Unimodal 1D & noisy non-differentiable functions |
| **First-Order & Quasi-Newton** | `GradientDescent` (Armijo/Wolfe), `ConjugateGradient` (`FR`/`PR`/`HS`), **`L-BFGS`** / **`BFGS`**, `NewtonCG`, `TrustRegionNewton` (`dogleg`, `trust-ncg`, `trust-exact`, `trust-krylov`), **`AdamW`** | Smooth & large-scale $n \sim 10^6$ problems with `RevTape` gradients |
| **Non-Linear Least Squares** | **`GaussNewton`**, **`LevenbergMarquardt`** (`curve_fit` with `Linear`, `Huber`, `SoftL1`, `Cauchy` robust losses), `TrustRegionReflective` (`trf`), `Dogbox` | Curve/surface model fitting & sensor calibration |
| **Linear, Convex & Constrained** | **`LP`** (`RevisedSimplex` / `MehrotraInteriorPoint`), **`QP` / `ADMM`**, **`SLSQP`**, **`ALM`** (Augmented Lagrangian), `InteriorPoint`, `trust-constr`, `MILP` Branch-and-Bound, `NNLS`, `BoundedLSQ` | Linear/quadratic equality $h(x)=0$, inequality $g(x)\le 0$, box & integer vars |
| **Combinatorial** | `LinearSumAssignment` (Jonker–Volgenant), `QuadraticAssignment` (`FAQ`, `2opt`), `IsotonicRegressionPAVA` | assignment, matching, monotone fits |
| **Global Search & Metaheuristics**| `MultistartSobol`, **`SimulatedAnnealing` (Dual)**, **`DifferentialEvolution`**, **`CMAES`**, **`ParticleSwarm` (`PSO`)**, **`NSGA2` (Multi-Objective Pareto)**, **`BayesianOpt` (GP + EI/UCB)**, `Basinhopping`, `SHGO`, `DIRECT`, `Brute` | Non-convex multi-modal black-box search & Pareto trade-off fronts |

```vetra
$enum: LocalOptMethod  {
    NelderMead, Powell, ConjugateGradPR, ConjugateGradFR, ConjugateGradHS, BFGS, LBFGS, NewtonCG,
    TrustRegionNewton, TrustRegionExact, TrustRegionKrylov, TrustConstr, AdamW, SLSQP, AugmentedLagrangian,
    COBYLA, COBYQA, TNC
}
$enum: RobustLossKind  { L2Standard, Huber, SoftL1, Cauchy, Arctan }
$enum: LeastSquaresMethod { TrustRegionReflective, Dogbox, LevenbergMarquardtMinpack }
$enum: GlobalOptMethod { MultistartSobol, DualSimulatedAnnealing, DifferentialEvolution, CMAES, ParticleSwarmPSO, Nsga2Pareto, BayesianGaussianProcess, Basinhopping, Shgo, Direct, Brute }
$enum: DeStrategy { Best1Bin, Best1Exp, Rand1Bin, Rand1Exp, RandToBest1Bin, Best2Bin, Rand2Bin, CurrentToBest1Bin }
$enum: AcquisitionFn { ExpectedImprovement, UpperConfidenceBound, ProbabilityOfImprovement, LogEi }
$enum: LinprogMethod { HighsAuto, HighsDualSimplex, HighsInteriorPoint }

$struct: OptConstraints {
    $arr[Fn[float64(&$arr[float64])]] eq_h;         # h_i(x) == 0
    $arr[Fn[float64(&$arr[float64])]] ineq_g;       # g_j(x) <= 0
    $opt[$arr[float64]] lower_bounds;
    $opt[$arr[float64]] upper_bounds;
}

$struct: OptResult {
    $arr[float64] x_opt;
    float64 fun_val;
    $arr[float64] grad_at_opt;
    $arr[float64] lagrange_multipliers;
    ConvergenceStatus status;
    u64 nit; u64 nfev;
    u64 njev; u64 nhev;                              # gradient / Hessian(-vector) evaluations
    Option[Mat[float64]] hess_inv;                   # BFGS dense inverse Hessian estimate (L-BFGS: operator form via LbfgsInvHessProduct)
}

$cls: "LocalOptimizer" {
    $mtd: "minimize_1d"(Fn[float64(float64)] f, float64 a, float64 b, $string method <- "Brent1D") -> Result[SolverReport[float64], RootsOptimizeError];
    $mtd: "minimize"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, LocalOptMethod method <- LocalOptMethod::LBFGS, OptConstraints cons <- default, SolverTolerance tol <- default, JacobianSource grad <- JacobianSource::ReverseAD) -> Result[OptResult, RootsOptimizeError];
    $mtd: "minimize_async"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, LocalOptMethod method <- LocalOptMethod::LBFGS, OptConstraints cons <- default, SolverTolerance tol <- default, Option[CancelToken] cancel <- None) -> $handle[Result[OptResult, RootsOptimizeError]];
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] residual_r, &$arr[float64] x0, RobustLossKind loss <- RobustLossKind::L2Standard, float64 f_scale <- 1.0, LeastSquaresMethod method <- LeastSquaresMethod::TrustRegionReflective, Option[&Bounds] bounds <- None) -> Result[OptResult, RootsOptimizeError];
    $mtd: "linprog"(&$arr[float64] c, Mat[float64] A_ub, &$arr[float64] b_ub, Mat[float64] A_eq <- default, &$arr[float64] b_eq <- default, LinprogMethod method <- LinprogMethod::HighsAuto) -> Result[OptResult, RootsOptimizeError];
    $mtd: "quadprog"(Mat[float64] H_psd, &$arr[float64] c, Mat[float64] A_ineq, &$arr[float64] b_ineq, $string solver <- "ADMM") -> Result[OptResult, RootsOptimizeError];
}

$cls: "GlobalOptimizer" {
    $mtd: "cma_es"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, float64 sigma0 <- 0.3, u64 max_evals <- 10000u, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "differential_evolution"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, u32 pop_mult <- 15u, DeStrategy strategy <- DeStrategy::Best1Bin, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "simulated_annealing"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, &$arr[float64] lo, &$arr[float64] hi, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "particle_swarm"(Fn[float64(&$arr[float64])] f, &$arr[float64] lo, &$arr[float64] hi, u32 swarm_size <- 64u, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "bayesian_optimize"(Fn[float64(&$arr[float64])] expensive_f, &$arr[float64] lo, &$arr[float64] hi, u32 budget_evals <- 50u, AcquisitionFn acq <- AcquisitionFn::ExpectedImprovement, u64 seed <- 0u) -> Result[OptResult, RootsOptimizeError];
    $mtd: "nsga2_multiobjective"(Fn[$arr[float64](&$arr[float64])] objectives_f, &$arr[float64] lo, &$arr[float64] hi, u32 pop_size <- 100u, u32 generations <- 250u, u64 seed <- 0u) -> Result[($arr[$arr[float64]] pareto_x, $arr[$arr[float64]] pareto_objs), RootsOptimizeError];
    $mtd: "cma_es_async"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, float64 sigma0 <- 0.3, u64 max_evals <- 10000u, u64 seed <- 0u, Option[CancelToken] cancel <- None) -> $handle[Result[OptResult, RootsOptimizeError]];
}

$export: {
    RootMethod1D, PolyRootMethod, RootMethodND, FixedPointMethod, RootResults, RootFinder1D,
    PolyRootSolver, RootFinderND, LocalOptMethod, RobustLossKind, LeastSquaresMethod,
    GlobalOptMethod, DeStrategy, AcquisitionFn, LinprogMethod, OptConstraints, OptResult, LocalOptimizer,
    OptimizeResult, Bounds, LinearConstraint, NonlinearConstraint, HessianUpdateStrategy, BFGS, SR1, LbfgsInvHessProduct,
    SciPyOptimizeSuite, ODR, OdrModel, OdrData, OdrRealData, OdrOutput, OdrJob, OdrError,
    CoordinateDescentMl, StochasticGradientSolver, LiblinearDualCd, SmoQuadraticSolver,
    FirstOrderDlOptimizerKernels, LrScheduleMathKernels,
    GlobalOptimizer, LineSearchStrategy, TrustRegionSubproblem, KktOptimalityCertificate,
    MilpBranchAndBoundSpec, RootsOptimizeError, $state_opt_uninitialized, $state_opt_bracket_narrowing,
    $state_opt_wolfe_line_searching, $state_opt_quasi_newton_lbfgs, $state_opt_sqp_kkt_active_set, $state_opt_kkt_stationary_converged,
    $state_opt_infeasible_or_unbounded_fault, RootAndOptimizationStateMachine, execute_constrained_slsqp_pipeline
};
```

## 2.2 Canonical `scipy.optimize` & `scipy.odr` Parity (`$std::advmath::optimize`, `$std::advmath::odr`)

```vetra
$struct: OptimizeResult { $arr[float64] x; bool success; i32 status; str message; float64 fun; $arr[float64] jac; usize nfev; usize njev; usize nhev; usize nit; Option[Mat[float64]] hess_inv; }
$struct: Bounds { $arr[float64] lb; $arr[float64] ub; bool keep_feasible <- false; }   # keep_feasible: iterates never leave the box (interior-point projections)
$struct: LinearConstraint { Mat[float64] A; $arr[float64] lb; $arr[float64] ub; }       # lb <= A x <= ub
$struct: NonlinearConstraint { Fn[$arr[float64](&$arr[float64])] fun; $arr[float64] lb; $arr[float64] ub; Option[Fn[Mat[float64](&$arr[float64])]] jac <- None; }
$trait: HessianUpdateStrategy { $fn:"initialize"(usize n, str approx_type) -> void; $fn:"update"(&$arr[float64] delta_x, &$arr[float64] delta_grad) -> void; }
$struct: BFGS { float64 exception_strategy_min_curvature <- 1e-8; bool skip_update_on_small_curvature <- true; }   # damped BFGS (Powell damping) when y^T s < 0.2 s^T B s in constrained mode
$struct: SR1 { float64 min_denominator <- 1e-8; }     # symmetric rank-one update, skipped when |s^T (y - B s)| < min_denominator * ||s|| ||y - B s||
$struct: LbfgsInvHessProduct { usize m; $arr[$arr[float64]] sk; $arr[$arr[float64]] yk; $mtd: "matvec"(&$arr[float64] v) -> $arr[float64]; }

$cls: "SciPyOptimizeSuite" {
    # All minimize methods: Nelder-Mead, Powell, CG, BFGS, Newton-CG, L-BFGS-B, TNC, COBYLA, COBYQA, SLSQP, trust-constr, dogleg, trust-ncg, trust-exact, trust-krylov
    $mtd: "minimize"(Fn[float64(&$arr[float64])] fun, &$arr[float64] x0, str method <- "BFGS", Option[&Bounds] bounds <- None, float64 tol <- 1e-8) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "minimize_scalar"(Fn[float64(float64)] fun, Option[(float64, float64)] bounds <- None, str method <- "brent") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "root"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str method <- "hybr") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "root_scalar"(Fn[float64(float64)] f, (float64, float64) bracket, str method <- "brentq") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str loss <- "linear") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "nnls"(&Mat[float64] A, &$arr[float64] b) -> Result[($arr[float64] x, float64 rnorm), RootsOptimizeError];
    $mtd: "lsq_linear"(&Mat[float64] A, &$arr[float64] b, &Bounds bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "curve_fit"(Fn[float64(float64, &$arr[float64])] f, &$arr[float64] xdata, &$arr[float64] ydata, &$arr[float64] p0) -> Result[($arr[float64] popt, Mat[float64] pcov), RootsOptimizeError];
    $mtd: "linprog"(&$arr[float64] c, Option[&Mat[float64]] A_ub <- None, Option[&$arr[float64]] b_ub <- None, str method <- "highs") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "milp"(&$arr[float64] c, &$arr[uint8] integrality, Option[&Bounds] bounds <- None) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "linear_sum_assignment"(&Mat[float64] cost_matrix, bool maximize <- false) -> Result[($arr[usize] row_ind, $arr[usize] col_ind), RootsOptimizeError];
    $mtd: "quadratic_assignment"(&Mat[float64] A, &Mat[float64] B, str method <- "faq") -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "isotonic_regression"(&$arr[float64] y, bool increasing <- true) -> OptimizeResult;
    $mtd: "basinhopping"(Fn[float64(&$arr[float64])] func, &$arr[float64] x0, u32 niter <- 100u) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "shgo"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "dual_annealing"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "direct"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "brute"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64, float64)] ranges_with_step, bool polish <- true) -> Result[OptimizeResult, RootsOptimizeError];
    $mtd: "fixed_point"(Fn[float64(float64)] func, float64 x0, float64 xtol <- 1e-8) -> Result[float64, RootsOptimizeError];
    $mtd: "check_grad"(Fn[float64(&$arr[float64])] func, Fn[$arr[float64](&$arr[float64])] grad, &$arr[float64] x0) -> float64;
    $mtd: "approx_fprime"(&$arr[float64] xk, Fn[float64(&$arr[float64])] f, float64 eps <- 1.49e-8) -> $arr[float64];
    $mtd: "rosen"(&$arr[float64] x) -> float64;            # scipy.optimize.rosen / rosen_der / rosen_hess helpers (test functions)
    # Vectorized elementwise root/minimum finders: elementwise.find_minimum, find_root, bracket_root, bracket_minimum (Section 6.1)
}

# $std::advmath::odr — Complete scipy.odr (Orthogonal Distance Regression)
@error_band("E12160..E12179")
$enum: OdrError : u16 {
    ERR_ODR_INPUT_ERROR            = 12160,   # legacy OdrInputError: inconsistent data/model/beta dimensions
    ERR_ODR_STOP                   = 12161,   # legacy OdrStop: ODRPACK info code indicating a stopping condition (see table in 2.3)
    ERR_ODR_WARNING                = 12162,   # legacy OdrWarning: converged with a warning (info 1..3 of ODRPACK)
    ERR_ODR_DIM_MISMATCH           = 12163,   # x/y/we/wd/sx/sy lengths disagree
    ERR_ODR_SINGULAR_COVARIANCE    = 12164,   # J^T W J singular: parameters not identifiable from the data
    ERR_ODR_NONFINITE_MODEL        = 12165    # model function returned NaN/inf at a data point
}
$struct: OdrModel {
    Fn[float64(&$arr[float64], &$arr[float64])] fcn;
    bool implicit <- false;
    Option[Fn[$arr[float64](&$arr[float64], &$arr[float64])]] fjacb <- None;
    Option[Fn[$arr[float64](&$arr[float64], &$arr[float64])]] fjacd <- None;
    $static $mtd: "unilinear"() -> OdrModel;                   # beta0 + beta1 x
    $static $mtd: "multilinear"() -> OdrModel;
    $static $mtd: "polynomial"(u32 order) -> OdrModel;
    $static $mtd: "exponential"() -> OdrModel;                  # beta0 + exp(beta1 x)
    $static $mtd: "quadratic"() -> OdrModel;
}
$struct: OdrData  { $arr[float64] x; $arr[float64] y; Option[$arr[float64]] we; Option[$arr[float64]] wd; $mtd: "from_real"(&OdrRealData r) -> OdrData; }   # we = 1/sy^2, wd = 1/sx^2
$struct: OdrRealData { $arr[float64] x; $arr[float64] y; $arr[float64] sx; $arr[float64] sy; }   # weights derived as 1/sx^2, 1/sy^2
$struct: OdrOutput { $arr[float64] beta; $arr[float64] sd_beta; Mat[float64] cov_beta; $arr[float64] delta; $arr[float64] eps; float64 res_var; float64 sum_square; float64 sum_square_delta; float64 sum_square_eps; i32 info; $arr[$string] stopreason; }
$enum: OdrJob { ExplicitOdr, ExplicitOls, ImplicitOdr, FullFit, RestartFromPrevious }   # scipy `set_job(fit_type, deriv, var_calc, ...)` condensed

$cls: ($name <- "ODR") {
    $static $mtd: "new"(&OdrData data, &OdrModel model, &$arr[float64] beta0) -> Result[ODR, OdrError];
    $mtd: "set_job"(OdrJob job) -> void;
    $mtd: "run"() -> Result[OdrOutput, OdrError];
    $mtd: "restart"(u32 iter <- 10u) -> Result[OdrOutput, OdrError];
}

# Large-Scale Machine Learning Convex, Coordinate-Descent, SGD/SAGA & SMO QP Solvers (backing $std::ml)
$cls: "CoordinateDescentMl" {
    $mtd: "solve_elastic_net"(&Mat[float64] X, &$arr[float64] y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4, bool positive <- false) -> ($arr[float64] w, float64 dual_gap, u32 n_iter);
    $mtd: "solve_multitask_enet"(&Mat[float64] X, &Mat[float64] Y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4) -> (Mat[float64] W, float64 dual_gap, u32 n_iter);
    $mtd: "lasso_path"(&Mat[float64] X, &$arr[float64] y, &$arr[float64] alphas, float64 tol <- 1e-4) -> Mat[float64];   # warm-started coordinate descent along a decreasing alpha grid
}

$cls: "StochasticGradientSolver" {
    $mtd: "fit_sgd_epoch"(&Mat[float64] X, &$arr[float64] y, str loss <- "hinge", str penalty <- "l2", float64 alpha <- 0.0001, str learning_rate <- "optimal", float64 eta0 <- 0.01) -> ($arr[float64] w, float64 intercept);
    $mtd: "fit_sag_saga"(&Mat[float64] X, &$arr[float64] y, str solver <- "saga", float64 C <- 1.0, float64 l1_ratio <- 0.0, u32 max_iter <- 100u) -> (Mat[float64] coef, $arr[float64] intercept);
}

$cls: "LiblinearDualCd" {
    $mtd: "solve_l1_l2_linear"(&Mat[float64] X, &$arr[i64] y, str loss <- "squared_hinge", str penalty <- "l2", float64 C <- 1.0, bool dual <- true, float64 tol <- 1e-4) -> (Mat[float64] w, $arr[float64] b);
}

$cls: "SmoQuadraticSolver" {
    # Platt Sequential Minimal Optimization for C-SVC, Nu-SVC, Epsilon-SVR & OneClassSVM
    $mtd: "solve_svc_dual"(&Mat[float64] K_gram, &$arr[float64] y_pm1, float64 C <- 1.0, float64 tol <- 1e-3) -> ($arr[float64] dual_coef, float64 bias_b, $arr[usize] support_idx);
    $mtd: "solve_svr_dual"(&Mat[float64] K_gram, &$arr[float64] y, float64 C <- 1.0, float64 epsilon <- 0.1, float64 tol <- 1e-3) -> ($arr[float64] dual_coef, float64 bias_b, $arr[usize] support_idx);
}

# Deep Learning First-Order Optimizer & LR Schedule Numerical Kernels (backing $std::dl::optim over $param/$preg/$pslice/$pbuf)
$cls: "FirstOrderDlOptimizerKernels" {
    # Decoupled & adaptive parameter update kernels operating ONLY on $param/$preg/$pslice/$pbuf containers
    $mtd: "sgd_momentum_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] momentum_buf, float64 lr, float64 momentum <- 0.0, float64 dampening <- 0.0, float64 weight_decay <- 0.0, bool nesterov <- false) -> void;
    $mtd: "adam_adamw_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, $mut $preg[float32] exp_avg_sq, Option[$mut $preg[float32]] max_exp_avg_sq, u64 step_t, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.999, float64 eps <- 1e-8, float64 weight_decay <- 0.01, bool decoupled <- true, bool amsgrad <- false) -> void;
    $mtd: "nadam_radam_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, $mut $preg[float32] exp_avg_sq, u64 step_t, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.999, float64 eps <- 1e-8, bool rectified <- false) -> void;
    $mtd: "rmsprop_adagrad_adadelta_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] sq_avg, $mut $preg[float32] acc_delta, float64 lr, float64 alpha <- 0.99, float64 eps <- 1e-8, str variant <- "rmsprop") -> void;
    $mtd: "lion_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] exp_avg, float64 lr, float64 beta1 <- 0.9, float64 beta2 <- 0.99, float64 weight_decay <- 0.0) -> void;
    $mtd: "sophia_hutchinson_step"($mut $param[float32] w, &$preg[float32] grad, $mut $preg[float32] m_t, $mut $preg[float32] hessian_diag, u64 step_t, float64 lr, float64 rho <- 0.04, float64 beta1 <- 0.965, float64 beta2 <- 0.99) -> void;
    $mtd: "muon_newton_schulz_step"($mut $param[float32] w_2d, &$preg[float32] grad_2d, $mut $preg[float32] momentum_buf, float64 lr, float64 momentum <- 0.95, u32 ns_steps <- 5u) -> void;
    $mtd: "lamb_lars_trust_ratio"(&$param[float32] w, &$preg[float32] update, float64 min_trust <- 0.0) -> float64;
    $mtd: "ftrl_proximal_step"($mut $param[float32] w, &$pslice[float32] sparse_grad, $mut $preg[float32] accum, $mut $preg[float32] linear, float64 lr, float64 lr_power <- -0.5, float64 l1 <- 0.0, float64 l2 <- 0.0) -> void;
    $mtd: "clip_grad_norm_preg"(&$arr[$mut $preg[float32]] grads, float64 max_norm, float64 norm_type <- 2.0) -> float64;
    $mtd: "polyak_ema_update"($mut $pbuf[float32] shadow, &$param[float32] current_w, float64 decay <- 0.999) -> void;
}

$cls: "LrScheduleMathKernels" {
    $mtd: "cosine_annealing_lr"(float64 base_lr, float64 eta_min, u64 step_t, u64 t_max) -> float64;
    $mtd: "one_cycle_lr"(float64 max_lr, u64 step_t, u64 total_steps, float64 pct_start <- 0.3, float64 div_factor <- 25.0, float64 final_div_factor <- 1e4) -> float64;
    $mtd: "polynomial_decay_lr"(float64 base_lr, float64 end_lr, u64 step_t, u64 total_iters, float64 power <- 1.0) -> float64;
    $mtd: "linear_warmup_cosine_lr"(float64 base_lr, u64 step_t, u64 warmup_steps, u64 total_steps, float64 min_lr <- 0.0) -> float64;
    $mtd: "step_decay_lr"(float64 base_lr, u64 step_t, u64 step_size, float64 gamma <- 0.1) -> float64;
    $mtd: "exponential_decay_lr"(float64 base_lr, u64 step_t, float64 gamma) -> float64;
    $mtd: "cosine_warm_restarts_lr"(float64 base_lr, float64 eta_min, u64 step_t, u64 t_0, u32 t_mult <- 1u) -> float64;
}
```

## 2.3 ODR (`scipy.odr`) details

Orthogonal distance regression minimises `sum_i [ w_eps_i (y_i - f(x_i + delta_i; beta))^2 + w_delta_i delta_i^2 ]` over `beta` *and* the input corrections `delta` (errors-in-variables), using the trust-region Levenberg–Marquardt of ODRPACK95 on the augmented parameter vector (`p + n` unknowns, exploiting the arrow-head sparsity so the cost is `O(n p^2)`, not `O((n+p)^3)`). `OdrData.we`/`wd` are the weights (inverse variances); `OdrRealData` derives them from `sx`, `sy`. `cov_beta = res_var * (J^T W J)^-1` (unscaled by `res_var` when `OdrJob::FullFit` requests the covariance as-is), `sd_beta = sqrt(diag(cov_beta))`. Setting `wd = 0` reduces to ordinary least squares (`OdrJob::ExplicitOls`). Stopping information (`OdrOutput.info`, ODRPACK convention, read as `info mod 10` first): `1` sum-of-squares convergence, `2` parameter convergence, `3` both, `4` iteration limit reached (`max_iter` default 50); `5` and above are stops: problem-specific errors map to `ERR_ODR_STOP` with `stopreason` explaining which (e.g. "numerical error detected", "singular covariance matrix"). Built-in models: `unilinear` (`beta0 + beta1 x`), `multilinear`, `polynomial(order)`, `exponential` (`beta0 + exp(beta1 x)`), `quadratic`.

---

# 3. KKT OPTIMALITY CERTIFICATES, STRONG WOLFE LINE SEARCH & FORMAL `$stmac` SPECIFICATION

## 3.1 Strong Wolfe Line Search, Dogleg / Steihaug–Toint Trust Region & KKT Verification
- **Strong Wolfe & More–Thuente Line Search (`LineSearchStrategy`)**: Certifies both Armijo sufficient decrease $f(x_k + \alpha p_k) \le f(x_k) + c_1 \alpha \nabla f_k^T p_k$ and curvature $|\nabla f(x_k + \alpha p_k)^T p_k| \le c_2 |\nabla f_k^T p_k|$ ($0 < c_1 < c_2 < 1$), guaranteeing positive-definite BFGS/L-BFGS secant updates $y_k^T s_k > 0$! Defaults: `c1 = 1e-4`; `c2 = 0.9` for quasi-Newton, `c2 = 0.1` for nonlinear CG (needs a more exact line search); initial step `alpha_0 = 1` for quasi-Newton, `alpha_0 = min(1, 1.01 * 2 (f_k - f_{k-1}) / (g_k^T p_k))` for the first iteration of CG/steepest descent; bracketing growth factor `2`..`10`, then `zoom` with cubic interpolation safeguarded to `[0.1, 0.9]` of the interval; at most 20 function evaluations per search (`ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW` beyond it or when `alpha < 1e-16`).
- **Karush–Kuhn–Tucker (`KKT`) Certificate (`KktOptimalityCertificate`)**: Audits primal feasibility, dual feasibility ($\lambda_j \ge 0$), complementary slackness ($\lambda_j g_j(x^*) = 0$), and stationarity $\|\nabla \mathcal{L}(x^*, \nu^*, \lambda^*)\|_\infty \le \epsilon$.

```vetra
$enum: LineSearchStrategy { ArmijoBacktracking, StrongWolfeMoreThuente, HagerZhangNonMonotone, TrustRegionDogleg, TrustRegionSteihaugCG }
@error_band("E12180..E12199")
$enum: RootsOptimizeError : u16 {
    ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN           = 12180,   # legacy BracketSameSignError
    ERR_ROOTS_OPTIMIZE_UNBOUNDED_OBJECTIVE_BELOW   = 12181,   # legacy UnboundedObjectiveBelow
    ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET   = 12182,   # legacy InfeasibleConstraintSet
    ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW  = 12183,   # legacy LineSearchStepUnderflow
    ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE = 12184,  # legacy JacobianSingularAtIterate
    ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE         = 12185,   # f/F/grad returned NaN/inf at the start point or an endpoint
    ERR_ROOTS_OPTIMIZE_DIM_MISMATCH                = 12186,   # x0/bounds/constraint dimensions disagree
    ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD          = 12187,   # e.g. BFGS requested with general constraints, CG with bounds
    ERR_ROOTS_OPTIMIZE_MILP_NODE_LIMIT             = 12188,   # MilpBranchAndBoundSpec.max_nodes exhausted
    ERR_ROOTS_OPTIMIZE_POLY_NONCONVERGENCE         = 12189,   # all-roots solver did not converge (report carries partial roots)
    ERR_ROOTS_OPTIMIZE_ASSIGNMENT_INFEASIBLE       = 12190,   # cost matrix has a row/column with no finite entry
    ERR_ROOTS_OPTIMIZE_INVALID_PROBLEM             = 12191,   # negative swarm/population size, empty bounds, NaN bounds
    ERR_ROOTS_OPTIMIZE_CANCELLED                   = 12192,   # CancelToken fired in an *_async solve
    ERR_ROOTS_OPTIMIZE_HESSIAN_INDEFINITE          = 12193    # trust-region exact / Newton-CG detected negative curvature with no direction of descent
}

$struct: KktOptimalityCertificate {
    float64 stationarity_grad_lagrangian_norm;
    float64 primal_eq_violation_max;
    float64 primal_ineq_violation_max;
    float64 complementary_slackness_max;
    bool second_order_sosc_satisfied;
}

$struct: $state_opt_uninitialized {
    u64 problem_id;
}

$struct: $state_opt_bracket_narrowing {
    float64 a_left;
    float64 b_right;
    float64 f_mid;
}

$struct: $state_opt_wolfe_line_searching {
    float64 trial_alpha;
    float64 directional_deriv;
    u32 zoom_iters;
}

$struct: $state_opt_quasi_newton_lbfgs {
    u32 history_pairs_m;
    float64 grad_inf_norm;
    float64 secant_curvature_ys;
}

$struct: $state_opt_sqp_kkt_active_set {
    u32 active_ineq_constraints;
    float64 merit_function_val;
}

$struct: $state_opt_kkt_stationary_converged {
    KktOptimalityCertificate kkt_cert;
    float64 optimal_objective;
}

$struct: $state_opt_infeasible_or_unbounded_fault {
    RootsOptimizeError error_code;
}

# Edge-list form (Form E); events are payload-free signals raised by the solver loop.
$stmac: ($name <- "RootAndOptimizationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_opt_uninitialized,
        $struct:$state_opt_bracket_narrowing,
        $struct:$state_opt_wolfe_line_searching,
        $struct:$state_opt_quasi_newton_lbfgs,
        $struct:$state_opt_sqp_kkt_active_set,
        $struct:$state_opt_kkt_stationary_converged,
        $struct:$state_opt_infeasible_or_unbounded_fault
    ];
    $init: $struct:$state_opt_uninitialized;

    $transition: (from: $state_opt_uninitialized,           to: $state_opt_bracket_narrowing,            on: verify_opposite_signs_and_start_brentq);
    $transition: (from: $state_opt_bracket_narrowing,       to: $state_opt_infeasible_or_unbounded_fault, on: endpoints_have_same_sign);
    $transition: (from: $state_opt_bracket_narrowing,       to: $state_opt_kkt_stationary_converged,     on: bracket_width_at_machine_ulp);
    $transition: (from: $state_opt_uninitialized,           to: $state_opt_quasi_newton_lbfgs,           on: initialize_two_loop_lbfgs_recursion);
    $transition: (from: $state_opt_quasi_newton_lbfgs,      to: $state_opt_wolfe_line_searching,         on: compute_search_direction_and_probe_alpha);
    $transition: (from: $state_opt_wolfe_line_searching,    to: $state_opt_quasi_newton_lbfgs,           on: strong_wolfe_accepted_append_sy_pair);
    $transition: (from: $state_opt_wolfe_line_searching,    to: $state_opt_infeasible_or_unbounded_fault, on: step_underflow_or_nonfinite);
    $transition: (from: $state_opt_quasi_newton_lbfgs,      to: $state_opt_kkt_stationary_converged,     on: gradient_norm_below_tolerance);
    $transition: (from: $state_opt_uninitialized,           to: $state_opt_sqp_kkt_active_set,           on: form_quadratic_programming_subproblem);
    $transition: (from: $state_opt_sqp_kkt_active_set,      to: $state_opt_kkt_stationary_converged,     on: kkt_primal_dual_feasibility_certified);
    $transition: (from: $state_opt_sqp_kkt_active_set,      to: $state_opt_infeasible_or_unbounded_fault, on: qp_subproblem_infeasible);
}

# Terminal states: $state_opt_kkt_stationary_converged, $state_opt_infeasible_or_unbounded_fault.
$fn: "execute_constrained_slsqp_pipeline"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, OptConstraints cons) -> Result[OptResult, RootsOptimizeError] {
    $pl: ($name <- "slsqp_autodiff_qp"; $threading <- SISE) {
        $mem: {$size: "128 KB";};
        $stage: 1 <- $fn:"evaluate_revtape_grad_and_constraint_jacobian"(){
            # Compute objective gradient and active constraint Jacobian via AutoDiff
        };
        $stage: 2 <- $fn:"solve_active_set_qp_subproblem"(){
            # Solve damped BFGS QP subproblem + L1 exact penalty line search
        };
    }
    $ret LocalOptimizer::minimize(f, x0, LocalOptMethod::SLSQP, cons, SolverTolerance::default(), JacobianSource::ReverseAD);
}
```

## 3.2 Constrained methods: contracts

| Method | Constraints accepted | Hessian info | Notes |
| :--- | :--- | :--- | :--- |
| `SLSQP` (Kraft) | bounds + equality + inequality | damped BFGS of the Lagrangian | L1 merit function; QP via least-squares (LSQ) subproblem; `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` when the linearised system is inconsistent |
| `TrustConstr` | all | BFGS / SR1 / exact | equality-only -> Byrd–Omojokun trust-region SQP; inequalities -> barrier/interior point; returns multipliers |
| `AugmentedLagrangian` | equality + inequality | any unconstrained inner method | `rho` growth `x10` while violation does not drop `x4`; multiplier update `lambda <- lambda + rho h` |
| `LBFGS` (`L-BFGS-B`) | bounds only | limited memory `m = 10` | projected gradient (Cauchy point) + subspace minimisation; `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` for general constraints |
| `TNC` | bounds | truncated Newton | gradient required |
| `COBYLA`/`COBYQA` | inequality (+ bounds) | none (linear / quadratic models) | derivative-free; `COBYQA` builds quadratic models from `(n+1)(n+2)/2` points |
| `BFGS`, `NewtonCG`, CG, `NelderMead`, `Powell` | none (bounds for `Powell`, `NelderMead`) | | `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` when general constraints given |

---

# 4. END-TO-END WORKED EXAMPLES

```vetra
$import: {
    RootFinder1D, RootMethod1D, PolyRootSolver,
    LocalOptimizer, LocalOptMethod, OptConstraints, OptResult
} $from "$std::advmath::roots_opt";

$fn: "entry_roots_optimize_demo"() -> i32 {
    # 1. Solve x - cos(x) == 0 on [0, 1] via TOMS748 (Dottie number ~ 0.7390851332151607)
    $var: auto lam_1 <- $lambda(float64 x): x - cos(x);
    $var: SolverReport[float64] dottie <- RootFinder1D::solve_bracket(lam_1, 0.0, 1.0, RootMethod1D::TOMS748).unwrap();

    # 2. Minimize 2D Rosenbrock function via L-BFGS
    $var: OptResult res <- LocalOptimizer::minimize(
        |&$arr[float64] x| -> float64 {
            $var: float64 d0 <- 1.0 - x[0];
            $var: float64 d1 <- x[1] - x[0] * x[0];
            $ret d0 * d0 + 100.0 * d1 * d1;
        },
        [-1.2, 1.0], LocalOptMethod::LBFGS
    ).unwrap();
    $ret 0;
}
```

## 4.1 Linear programming, assignment, and a certified constrained minimum
```vetra
$fn: "lp_assignment_kkt"() -> Result[$void, RootsOptimizeError] {
    # LP: minimize -x - 2y  s.t.  x + y <= 4, x <= 3, y <= 3, x,y >= 0  -> optimum (1, 3), objective -7
    $var: OptResult lp <- LocalOptimizer::linprog(
        &[-1.0, -2.0], Mat::from_rows([[1.0, 1.0], [1.0, 0.0], [0.0, 1.0]]), &[4.0, 3.0, 3.0]
    )?;
    assert_true(abs(lp.fun_val + 7.0) < 1e-9 && abs(lp.x_opt[0] - 1.0) < 1e-9 && abs(lp.x_opt[1] - 3.0) < 1e-9);

    # Linear sum assignment: the classic 3x3 cost matrix, optimum 5 with assignment (0->1, 1->0, 2->2)
    $var: SciPyOptimizeSuite suite <- SciPyOptimizeSuite {};
    $var: ($arr[usize] rows, $arr[usize] cols) <-- suite.linear_sum_assignment(&Mat::from_rows([[4.0, 1.0, 3.0], [2.0, 0.0, 5.0], [3.0, 2.0, 2.0]]), false)?;
    assert_true(cols == [1u, 0u, 2u]);

    # SLSQP: minimize (x - 1)^2 + (y - 2.5)^2  s.t.  x - 2y + 2 >= 0, -x - 2y + 6 >= 0, -x + 2y + 2 >= 0, x,y >= 0  (scipy tutorial) -> (1.4, 1.7)
    $var: auto lam_7 <- $lambda(&$arr[float64] p): -(p[0] - 2.0 * p[1] + 2.0);
    $var: auto lam_8 <- $lambda(&$arr[float64] p): -(-p[0] - 2.0 * p[1] + 6.0);
    $var: auto lam_9 <- $lambda(&$arr[float64] p): -(-p[0] + 2.0 * p[1] + 2.0);
    $var: OptConstraints cons <- OptConstraints {
        ineq_g <- [
            lam_7,
            lam_8,
            lam_9
        ],
        lower_bounds <- Some([0.0, 0.0])
    };
    $var: auto lam_2 <- $lambda(&$arr[float64] p): (p[0] - 1.0) * (p[0] - 1.0) + (p[1] - 2.5) * (p[1] - 2.5);
    $var: OptResult sq <- execute_constrained_slsqp_pipeline(lam_2, &[2.0, 0.0], cons)?;
    assert_true(abs(sq.x_opt[0] - 1.4) < 1e-6 && abs(sq.x_opt[1] - 1.7) < 1e-6);
    $ret Ok(());
}
```

## 4.2 Robust nonlinear fit, global search and polynomial roots
```vetra
$fn: "fit_global_roots"() -> Result[$void, RootsOptimizeError] {
    # curve_fit y = a exp(-b x), noiseless data from (a, b) = (2.5, 1.3)
    $var: $arr[float64] xs <- linspace(0.0, 4.0, 40u);
    $var: auto lam_3 <- $lambda(float64 x): 2.5 * exp(-1.3 * x);
    $var: $arr[float64] ys <- xs.map(lam_3);
    $var: SciPyOptimizeSuite suite <- SciPyOptimizeSuite {};
    $var: auto lam_4 <- $lambda(float64 x, &$arr[float64] p): p[0] * exp(-p[1] * x);
    $var: ($arr[float64] popt, Mat[float64] pcov) <-- suite.curve_fit(lam_4, &xs, &ys, &[1.0, 1.0])?;
    assert_true(abs(popt[0] - 2.5) < 1e-8 && abs(popt[1] - 1.3) < 1e-8);

    # Global: 5-D Rastrigin (global minimum 0 at the origin, ~10^5 local minima) by CMA-ES, 4 restarts handled internally (IPOP)
    $var: OptResult g <- GlobalOptimizer::cma_es(
        |&$arr[float64] x| -> float64 { $var: float64 s <- 10.0 * (x.len() as float64); for (xi in x) { s <- s + xi * xi - 10.0 * cos(6.283185307179586 * xi); } $ret s; },
        &[-5.12; 5], &[5.12; 5], 2.0, 60000u, 7u
    )?;
    assert_true(g.fun_val < 1e-6);

    # Polynomial: x^4 - 3.5 x^2 + 1 -> +-1.78497, +-0.56023
    $var: $arr[cmplx-float64] r <- PolyRootSolver::aberth_ehrlich(&[1.0, 0.0, -3.5, 0.0, 1.0])?;
    assert_true(r.len() == 4u);
    $ret Ok(());
}
```

## 4.3 Orthogonal distance regression with errors in both variables
```vetra
$fn: "odr_line"() -> Result[OdrOutput, OdrError] {
    $var: OdrRealData d <- OdrRealData { x <- [0.0, 0.9, 1.8, 2.6, 3.3, 4.4, 5.2, 6.1, 6.5, 7.4], y <- [5.9, 5.4, 4.4, 4.6, 3.5, 3.7, 2.8, 2.8, 2.4, 1.5],
                                          sx <- [0.03, 0.03, 0.04, 0.035, 0.07, 0.11, 0.13, 0.22, 0.74, 1.0], sy <- [1.0, 0.74, 0.5, 0.35, 0.22, 0.22, 0.12, 0.12, 0.1, 0.04] };
    $var: OdrData data <- OdrData::from_real(&d);
    $var: ODR odr <- ODR::new(&data, &OdrModel::unilinear(), &[1.0, 0.0])?;
    $ret odr.run();     # Pearson/York classical data set: reference solution beta ~ (5.48, -0.48)
}
```

---

# 5. ALGORITHM REFERENCE TABLES (ORDERS, DEFAULTS, STOPPING RULES)

## 5.1 Local unconstrained methods

| `LocalOptMethod` | Per-iteration cost | Memory | Convergence | Default stopping (`SolverTolerance` mapped) |
| :--- | :--- | :--- | :--- | :--- |
| `NelderMead` | 1-2 `f` (n+1 simplex vertices); coefficients reflection `1`, expansion `2`, contraction `0.5`, shrink `0.5`; adaptive (Gao–Han) `alpha=1, beta=1+2/n, gamma=0.75-1/(2n), delta=1-1/n` when `n > 2` | `O(n^2)` | none proven (McKinnon counterexample) | simplex `xtol` and `ftol` both `<= abs_tol` / `rel_tol` |
| `Powell` | line searches along conjugate directions (Brent), `~n` line searches per cycle | `O(n^2)` | quadratic termination in `n` cycles | `ftol` |
| `ConjugateGradPR/FR/HS` | 1 `f`+`grad` per line-search trial; `beta_PR = max(0, g_{k+1}^T(g_{k+1}-g_k)/||g_k||^2)` (PR+ guarantees descent) | `O(n)` | superlinear with restarts every `n` | `||g||_inf <= gtol` (`1e-5` default) |
| `BFGS` | `O(n^2)` update of the inverse Hessian `H_{k+1} = (I - rho s y^T) H (I - rho y s^T) + rho s s^T`, `rho = 1/(y^T s)`; skip when `y^T s <= eps ||s|| ||y||` | `O(n^2)` | superlinear | `||g||_inf <= gtol` |
| `LBFGS` | two-loop recursion `O(m n)`, `m = 10` | `O(m n)` | linear-superlinear | `ftol = 2.2e-9`, `gtol = 1e-5`, `max_ls = 20` |
| `NewtonCG` | Hessian-vector products (`HyperDual` or `FD of grad`) per CG step; truncated by forcing term `min(0.5, sqrt(||g||))` | `O(n)` | quadratic (inexact) | `avextol = 1e-5` |
| `TrustRegionNewton` (`dogleg`) | one Cholesky per iteration; dogleg path between Cauchy and Newton points | `O(n^2)` | quadratic, global | `gtol`, `trust radius < 1e-12` |
| `TrustRegionExact` | Moré–Sorensen secular equation, Cholesky with shifts | `O(n^3)` | quadratic, handles negative curvature | |
| `TrustRegionKrylov` / `Steihaug` | Lanczos / truncated CG on the trust-region subproblem, `O(k n)` | `O(k n)` | large-scale | `max_cg_iters` |
| `AdamW` | `O(n)` | `O(2n)` | stochastic | fixed `max_iters` (no stationarity test) |

## 5.2 Least squares and robust losses

For residual vector `f(x)` and scale `f_scale = s`: `rho(z)` with `z = (f_i/s)^2` and the per-residual cost `0.5 s^2 rho(z)`:

| `RobustLossKind` | `rho(z)` | Behaviour |
| :--- | :--- | :--- |
| `L2Standard` (`linear`) | `z` | ordinary LS |
| `Huber` | `z` if `z <= 1`, else `2 sqrt(z) - 1` | linear for large residuals |
| `SoftL1` | `2 (sqrt(1 + z) - 1)` | smooth `L1`-`L2` blend |
| `Cauchy` | `ln(1 + z)` | strong outlier suppression, non-convex |
| `Arctan` | `arctan(z)` | bounded influence, non-convex |

`TrustRegionReflective` (`trf`) handles bounds with affine scaling (Coleman–Li); `Dogbox` is a rectangular-trust-region dogleg for small bounded problems; `LevenbergMarquardtMinpack` (MINPACK `lmder`) is unbounded and requires `m >= n`. `curve_fit` returns `pcov = (J^T J)^-1 * s^2` with `s^2 = ||r||^2 / (m - n)` (`absolute_sigma = false`); a singular `J^T J` yields `pcov = inf` (flagged by `SolverReport.condition_number_est`).

## 5.3 Linear, quadratic, mixed-integer and combinatorial solvers

| Solver | Algorithm | Complexity | Defaults / limits |
| :--- | :--- | :--- | :--- |
| `linprog` `HighsDualSimplex` | revised dual simplex with Devex pricing, bound flipping | exponential worst case, near `O((m+n)^2.5)` typical | presolve on, `primal/dual_feasibility_tolerance = 1e-7` |
| `linprog` `HighsInteriorPoint` | Mehrotra predictor-corrector, optional crossover | `O(sqrt(n) L)` iterations (~15-60 in practice) | `ipm_optimality_tolerance = 1e-8` |
| `quadprog` `ADMM` | OSQP: `rho` adaptive (init `0.1`), `sigma = 1e-6`, `alpha = 1.6`, factorisation reused | `O(nnz)` per iter after one LDL | `eps_abs = eps_rel = 1e-3` -> map from `SolverTolerance` |
| `milp` | branch-and-cut (HiGHS): presolve, cuts (Gomory, MIR, cover), strong branching, node LP warm start | exponential worst case | `mip_rel_gap = 1e-4`, `time_limit_sec`, `max_nodes` ([6.1](#61-missing-structs--elementwise-vectorized-rootminimum-finders)) |
| `linear_sum_assignment` | Jonker–Volgenant shortest augmenting path | `O(n^3)` | rectangular matrices supported; `+inf` entries mark forbidden pairs |
| `quadratic_assignment` `faq` | Frank–Wolfe on the doubly-stochastic relaxation + LSAP projection | `O(n^3)` per iteration | local optimum; `2opt` refinement |
| `isotonic_regression` | pool-adjacent-violators (PAVA) | `O(n)` | weights supported |
| `nnls` | Lawson–Hanson active set | `O(n^3)` worst | |

## 5.4 Global and metaheuristic methods

| Method | Key parameters and defaults | Notes |
| :--- | :--- | :--- |
| `cma_es` | `lambda = 4 + floor(3 ln n)`, `mu = lambda/2`, log-weights, `c_sigma`, `d_sigma`, `c_c`, `c_1`, `c_mu` from Hansen's default formulas; `sigma0 = 0.3 * (hi - lo)` scaled; IPOP restarts doubling `lambda` | invariant to rotation and monotone transforms; boundary handling by resampling/penalty; stops at `tolfun = 1e-12`, `tolx = 1e-11` or `max_evals` |
| `differential_evolution` | `F in [0.5, 1.0]` dithered, `CR = 0.7`, `popsize = pop_mult * n` (15n), `Best1Bin` default | `Rand1Bin` more exploratory; deferred (generation) updating for parallel evaluation, immediate for serial |
| `particle_swarm` | Clerc constriction `w = 0.7298`, `c1 = c2 = 1.49618`, `swarm_size = 64`, ring or global topology | no convergence proof; good on smooth multimodal |
| `simulated_annealing` (Dual) | generalised SA: visiting `q_v = 2.62`, acceptance `q_a = -5.0`, `T_0 = 5230`, restart ratio `2e-5`, local search by L-BFGS-B | `scipy.optimize.dual_annealing` parity |
| `bayesian_optimize` | GP with Matérn-5/2 kernel + ARD length scales, marginal likelihood by L-BFGS, acquisition `ExpectedImprovement` (`xi = 0.01`) / `UCB (kappa = 2)`, Sobol initial design `max(2n, 8)` points | cost `O(t^3)` in evaluations `t` (Cholesky); best for `n <= 20`, `budget <= ~500` |
| `nsga2_multiobjective` | fast non-dominated sort `O(M N^2)`, crowding distance, SBX crossover (`eta_c = 15`), polynomial mutation (`eta_m = 20`, `p_m = 1/n`) | returns the rank-0 Pareto front |
| `basinhopping` | random displacement `stepsize = 0.5` adaptive to 50% acceptance, Metropolis `T = 1.0`, local `minimize` | `niter` hops |
| `shgo` | simplicial homology global optimisation: Sobol/simplicial sampling, minimiser pool from the homology complex | finds all local minima for Lipschitz problems; constraint support |
| `direct` | DIviding RECTangles, deterministic, `eps = 1e-4`, `locally_biased` variant | Lipschitz-free; converges as `eval` budget grows |
| `brute` | grid evaluation then local polish | `O(prod ranges)` |

All stochastic methods draw from `Philox4x32_10` keyed by `(seed, worker_lane)`; with `Reproducibility::BitExact` results are bit-identical regardless of the number of pool threads (population evaluated in fixed index order, reduced in fixed order).

## 5.5 DL optimizer update equations (reference for the kernels)

`g` gradient, `lr` learning rate, `wd` weight decay, step `t`:

| Kernel | Update |
| :--- | :--- |
| `sgd_momentum_step` | `v <- mu v + (1 - dampening) g`; Nesterov: `g' = g + mu v`; `w <- w - lr (v or g')`; coupled `wd`: `g <- g + wd w` |
| `adam_adamw_step` | `m <- b1 m + (1 - b1) g`; `v <- b2 v + (1 - b2) g^2`; `m_hat = m/(1 - b1^t)`, `v_hat = v/(1 - b2^t)`; `w <- w - lr m_hat / (sqrt(v_hat) + eps)`; AdamW (`decoupled`): additionally `w <- w - lr wd w`; `amsgrad`: `v_max <- max(v_max, v)` used in place of `v` |
| `nadam_radam_step` | NAdam: Nesterov-corrected `m`; RAdam: `rho_inf = 2/(1 - b2) - 1`, `rho_t = rho_inf - 2 t b2^t / (1 - b2^t)`; rectified step when `rho_t > 5` else SGD-with-momentum step |
| `rmsprop_adagrad_adadelta_step` | RMSprop `s <- a s + (1 - a) g^2`, `w <- w - lr g/(sqrt(s) + eps)`; Adagrad `s <- s + g^2`; Adadelta uses `acc_delta` (`dx = sqrt(acc_delta + eps)/sqrt(s + eps) g`) |
| `lion_step` | `c = b1 m + (1 - b1) g`; `w <- w - lr (sign(c) + wd w)`; `m <- b2 m + (1 - b2) g` |
| `sophia_hutchinson_step` | `m <- b1 m + (1 - b1) g`; `w <- w - lr clip(m / max(rho h, eps), 1)` with Hutchinson diagonal-Hessian estimate `h` refreshed every `k` steps |
| `muon_newton_schulz_step` | momentum `B <- mu B + g`; orthogonalise by `ns_steps` of the quintic Newton–Schulz iteration `X <- a X + b (X X^T) X + c (X X^T)^2 X` with `(a, b, c) = (3.4445, -4.7750, 2.0315)` on `X = B / ||B||_F`; `w <- w - lr * scale * X` (2-D weights only; others fall back to AdamW) |
| `lamb_lars_trust_ratio` | `r = ||w|| / ||update||` (1 when either is 0), clipped below by `min_trust`; step `lr * r * update` |
| `ftrl_proximal_step` | `n <- n + g^2`; `sigma = (n_new^(-lr_power) - n_old^(-lr_power))/lr`; `z <- z + g - sigma w`; `w = -(z - sign(z) l1) / ((beta + sqrt(n))/lr + l2)` if `|z| > l1`, else `0` |
| schedules | cosine annealing `eta = eta_min + 0.5 (base - eta_min)(1 + cos(pi t / T_max))`; one-cycle: warm-up from `max_lr/div_factor` to `max_lr` over `pct_start * total_steps` then cosine to `max_lr/(div_factor * final_div_factor)`; polynomial `eta = (base - end)(1 - t/T)^power + end`; warm restarts `T_i = T_0 * T_mult^i` |

---

# 6. COMPLETE API REFERENCE ADDENDUM — TRUST-REGION, MILP, EDGE CASES & BENCHMARKS

## 6.1 Missing Structs & Elementwise Vectorized Root/Minimum Finders

```vetra
$struct: TrustRegionSubproblem {
    float64 trust_radius_delta;
    float64 max_radius;
    float64 eta_accept;            # step acceptance ratio threshold (default: 0.1)
    u32 max_cg_iters;              # Steihaug-Toint CG iteration cap
}

$struct: MilpBranchAndBoundSpec {
    $arr[uint8] integrality;       # 0 = continuous, 1 = integer, 2 = semi-continuous
    float64 mip_rel_gap;           # default: 1e-4
    float64 time_limit_sec;
    u64 max_nodes;
}

# scipy.optimize.elementwise vectorized SIMD/batch finders (SIME across the lane dimension; one independent problem per lane)
$fn:"elementwise_find_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 rtol <- 1e-12) -> ($arr[float64] x, $arr[bool] success);
$fn:"elementwise_find_minimum"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 tol <- 1e-8) -> ($arr[float64] x, $arr[float64] f_val, $arr[bool] success);
$fn:"elementwise_bracket_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] xl, &$arr[float64] xr) -> ($arr[float64] a, $arr[float64] b, $arr[bool] valid);
$fn:"elementwise_bracket_minimum"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] xl, &$arr[float64] xm, &$arr[float64] xr) -> ($arr[float64] a, $arr[float64] b, $arr[float64] c, $arr[bool] valid);
```

Elementwise finders evaluate `f` on the whole lane vector per iteration (one call advances all problems); converged lanes are masked off (predication), and the call returns when all lanes have converged or failed. Execution class `COMPUTE`; with a GPU-resident `f` the lane arrays live in `$tier1_vram`.

## 6.2 Execution class, complexity, memory

| Entry point | Exec | Cost per iteration | Memory |
| :--- | :--- | :--- | :--- |
| `solve_bracket` / `solve_secant` / ... | `COMPUTE` (`*_async` = `ASYNC`) | 1-2 `f` evals (+ derivative) | `O(1)` |
| `PolyRootSolver::aberth_ehrlich` | `COMPUTE` | `O(n^2)` | `O(n)` |
| `PolyRootSolver::solve_all` `CompanionQR` | `COMPUTE` | `O(n^3)` total | `O(n^2)` |
| `RootFinderND::solve_system` Powell hybrid | `COMPUTE` | `O(n^3)` LU/QR per Jacobian + `n` evals (FD) | `O(n^2)` |
| `LocalOptimizer::minimize` L-BFGS | `COMPUTE` | `O(m n)` + line-search evals | `O(m n)` |
| `LocalOptimizer::minimize` SLSQP | `COMPUTE` | `O(n^3)` QP per iter | `O((n + m_c)^2)` |
| `GlobalOptimizer::*` | `COMPUTE`; `*_async` / pool-parallel evaluation = `ASYNC` internally | `lambda` evals per generation | `O(lambda n)` (CMA: `O(n^2)` covariance) |
| `milp` | `COMPUTE`; `time_limit_sec` bounds wall time | LP per node | node pool in `$tier2_dram` |
| `FirstOrderDlOptimizerKernels::*` | `COMPUTE` (device kernels `ASYNC` through `$ppl`) | `O(n)` elementwise, fused | `$param/$preg` tier of the parameter |

## 6.3 Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `RootsOptimizeError` | Notes |
| :--- | :--- | :--- |
| `solve_bracket(f, a, b)` with `f(a)*f(b) > 0` | `ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN` | If `f(a) == 0` or `f(b) == 0`, returns endpoint immediately in 2 evals |
| NaN/inf `f` at start or endpoint | `ERR_ROOTS_OPTIMIZE_NONFINITE_OBJECTIVE` | later non-finite values are handled by the line search (step shrinks) |
| `linprog` with unbounded objective | `ERR_ROOTS_OPTIMIZE_UNBOUNDED_OBJECTIVE_BELOW` (`status = 3`) | Dual infeasibility detected by HiGHS/Mehrotra presolve |
| `Bounds.lb[i] > Bounds.ub[i]` | `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` (`status = 2`) | Audited before first iteration |
| Constraint set infeasible (LP/QP/SLSQP/MILP) | `ERR_ROOTS_OPTIMIZE_INFEASIBLE_CONSTRAINT_SET` | `OptResult.status = InfeasibleConstraints` returned as data for `minimize`/`linprog` unless `FailurePolicy::Strict` |
| Strong-Wolfe search fails (`alpha < 1e-16` or 20 evals) | `ERR_ROOTS_OPTIMIZE_LINE_SEARCH_STEP_UNDERFLOW` | L-BFGS resets history once, then fails |
| Singular Jacobian at the iterate (Newton/hybr/Secant) | `ERR_ROOTS_OPTIMIZE_JACOBIAN_SINGULAR_AT_ITERATE` | LM fallback is attempted first for `PowellHybridTrustRegion` |
| Method incompatible with constraints | `ERR_ROOTS_OPTIMIZE_UNSUPPORTED_METHOD` | table in 3.2 |
| `max_nodes` exhausted (MILP) | `ERR_ROOTS_OPTIMIZE_MILP_NODE_LIMIT` | incumbent and bound returned in `OptResult` |
| All-roots solver does not converge | `ERR_ROOTS_OPTIMIZE_POLY_NONCONVERGENCE` | partial roots in the report; retry with `CompanionQR` |
| `L-BFGS(m)` memory & time | `O(m * n)` per iteration (`m = 10` default) | Two-loop recursion in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OdrError` -> `@error_band("E12160..E12179")` (6 of 20 used); `RootsOptimizeError` -> `@error_band("E12180..E12199")` (14 of 20 used). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `RootFinder1D`, `LocalOptimizer`, and `GlobalOptimizer` are stateless & `$sync`-safe; `GlobalOptimizer` parallelizes population evaluations (`cma_es`, `differential_evolution`, `nsga2_multiobjective`) across `$worker_pool`. `OptResult` and `OptimizeResult` own their output arrays. The user objective is called concurrently by population solvers: it must be `Fn` (shared borrow, no captured `&mut`), enforced by the borrow checker (`E2000`-range).
- **Determinism**: `Reproducibility::BitExact` (default) makes every solver's iterate sequence bit-identical on x86-64/ARM64/scalar fallback and independent of pool size (Section 5.4).

```vetra
$test: "advmath_roots_and_lbfgs_smoke" {
    $var: auto lam_10 <- $lambda(float64 x): x * x - 2.0;
    $var: SolverReport[float64] r <- RootFinder1D::solve_bracket(
        lam_10, 1.0, 2.0, RootMethod1D::BrentQ
    ).unwrap();
    assert_true(abs(r.result - 1.4142135623730951) < 1e-12);

    $var: auto lam_11 <- $lambda(&$arr[float64] x): (x[0] - 3.0) * (x[0] - 3.0) + (x[1] + 2.0) * (x[1] + 2.0);
    $var: OptResult opt <- LocalOptimizer::minimize(
        lam_11,
        [0.0, 0.0], LocalOptMethod::LBFGS
    ).unwrap();
    assert_true(abs(opt.x_opt[0] - 3.0) < 1e-6 && abs(opt.x_opt[1] + 2.0) < 1e-6);
}

$test: "advmath_bracket_same_sign_error" {
    $var: auto lam_5 <- $lambda(float64 x): x * x + 1.0;
    $var: Result[SolverReport[float64], RootsOptimizeError] r <- RootFinder1D::solve_bracket(lam_5, -1.0, 1.0);
    assert_eq(r.unwrap_err(), RootsOptimizeError::ERR_ROOTS_OPTIMIZE_BRACKET_SAME_SIGN);
}

$test: "advmath_newton_multiple_root_detection" {
    # f = (x - 1)^3 has a triple root: plain Newton is linear (rate 2/3); the solver must still converge to 1e-8 within 60 evals
    $var: auto lam_6 <- $lambda(Dual64 x): (x - 1.0) * (x - 1.0) * (x - 1.0);
    $var: SolverReport[float64] r <- RootFinder1D::solve_newton_dual(lam_6, 3.0).unwrap();
    assert_true(abs(r.result - 1.0) < 1e-5 && r.fn_evals <= 60u);
}

$test: "advmath_strong_wolfe_rosenbrock_iterations" {
    # L-BFGS on 2-D Rosenbrock from (-1.2, 1): <= 45 iterations to ||g||_inf < 1e-8, reaches (1, 1) within 1e-6
    $var: OptResult o <- LocalOptimizer::minimize(rosenbrock, [-1.2, 1.0], LocalOptMethod::LBFGS, OptConstraints::default(), SolverTolerance { abs_tol <- 1e-8, rel_tol <- 0.0 }).unwrap();
    assert_true(o.nit <= 45u && abs(o.x_opt[0] - 1.0) < 1e-6 && abs(o.x_opt[1] - 1.0) < 1e-6);
}

$test: "advmath_cmaes_reproducible_for_equal_seed" {
    # BitExact: stream per (seed, lane index) and fixed reduction order -> identical iterate sequences on every run and pool size
    $var: OptResult a <- GlobalOptimizer::cma_es(sphere_5d, &[-5.0; 5], &[5.0; 5], 1.0, 20000u, 3u).unwrap();
    $var: OptResult b <- GlobalOptimizer::cma_es(sphere_5d, &[-5.0; 5], &[5.0; 5], 1.0, 20000u, 3u).unwrap();
    assert_true(a.x_opt == b.x_opt && a.nfev == b.nfev);
}

$bench: "lbfgs_rosenbrock_1000d"(iterations: 50, warmup: 5) {
    black_box(LocalOptimizer::minimize(rosenbrock_nd, &linspace(-1.2, 1.0, 1000u), LocalOptMethod::LBFGS));
}

$bench: "aberth_ehrlich_degree_200"(iterations: 20, warmup: 2) {
    black_box(PolyRootSolver::aberth_ehrlich(&chebyshev_t_coeffs(200u)));   # compare against CompanionQR (O(n^3)) and JenkinsTraub
}
```

---

# 7. MIGRATION TABLE (C / C++ / Java / Python / Rust -> VETRA)

| Capability | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Bracketed root | GSL `gsl_root_fsolver_brent` | `boost::math::tools::toms748_solve`, `bracket_and_solve_root` | Commons Math `BrentSolver` | `scipy.optimize.brentq`, `toms748`, `root_scalar` | `roots::find_root_brent` | `RootFinder1D::solve_bracket(..., BrentQ/TOMS748)` |
| Newton / Halley | GSL `gsl_root_fdfsolver_newton` | `boost::math::tools::newton_raphson_iterate`, `halley_iterate`, `schroder_iterate` | `NewtonRaphsonSolver` | `scipy.optimize.newton` | `roots::find_root_newton_raphson` | `solve_newton_dual`, `solve_halley`, `solve_newton_safeguarded` |
| Polynomial roots | GSL `gsl_poly_complex_solve` (companion QR) | Boost `polynomial` roots (Eigen), `boost::math::tools::quartic_roots` | Commons Math `LaguerreSolver` | `numpy.roots`, `numpy.polynomial.Polynomial.roots` | `polynomen`, `nalgebra` eigenvalues | `PolyRootSolver` (Aberth, CompanionQR, JenkinsTraub, ...) |
| System of equations | MINPACK `hybrd`, GSL `gsl_multiroot_fsolver_hybrid` | Eigen `unsupported/NonLinearOptimization` | Commons Math `NewtonSolver` (none) | `scipy.optimize.root/fsolve` | `argmin` Newton, `nalgebra` | `RootFinderND::solve_system` |
| Unconstrained min | GSL `gsl_multimin_fdfminimizer_vector_bfgs2`, `nlopt` | `dlib::find_min`, `LBFGS++`, `ceres` | Commons Math `NonLinearConjugateGradientOptimizer`, `BOBYQAOptimizer` | `scipy.optimize.minimize` | `argmin::solver::quasinewton::LBFGS`, `optimization` | `LocalOptimizer::minimize`, `SciPyOptimizeSuite::minimize` |
| Least squares | MINPACK `lmder`, GSL `gsl_multifit_nlinear` | Ceres, `Eigen::LevenbergMarquardt` | Commons Math `LevenbergMarquardtOptimizer` | `scipy.optimize.least_squares`, `curve_fit` | `levenberg-marquardt`, `argmin` | `least_squares`, `curve_fit` |
| LP / MILP | GLPK, lp_solve, HiGHS C API | HiGHS, OR-Tools, CLP | Commons Math `SimplexSolver`, `ojAlgo` | `scipy.optimize.linprog/milp` (HiGHS) | `good_lp`, `highs`, `minilp` | `linprog`, `milp`, `MilpBranchAndBoundSpec` |
| QP | OSQP, qpOASES | `OSQP-eigen`, `qpmad` | `ojAlgo` | `cvxopt`, `osqp` | `osqp`, `clarabel` | `quadprog` (ADMM), `SLSQP`, `TrustConstr` |
| Global | NLopt `GN_DIRECT`, `ISRES` | `libcmaes`, `pagmo2` | Commons Math `CMAESOptimizer` | `scipy.optimize.differential_evolution/shgo/dual_annealing/basinhopping`, `cma`, `pyswarms`, `scikit-optimize` | `argmin::solver::particleswarm`, `cmaes` | `GlobalOptimizer::*`, `SciPyOptimizeSuite::{shgo, dual_annealing, direct, basinhopping}` |
| Multi-objective | none | `pagmo2` NSGA-II | `MOEA Framework` | `pymoo`, `deap` | `moors`, `nsga` | `nsga2_multiobjective` |
| Assignment | none | `lemon`, `dlib::max_cost_assignment` | `jgrapht` Hungarian | `scipy.optimize.linear_sum_assignment` | `pathfinding::kuhn_munkres` | `linear_sum_assignment` (Jonker–Volgenant) |
| Orthogonal distance regression | ODRPACK95 (Fortran) | none | none | `scipy.odr` | none | `ODR`, `OdrModel`, `OdrData`, `OdrRealData` |
| Autodiff gradients | manual | `ceres::Jet`, `autodiff` | none | `jax.grad`, `torch.autograd` | `autodiff`, `num-dual` | `JacobianSource::{ForwardAD, ReverseAD}` via `Dual64`/`RevTape` |
| DL optimizers | none | `libtorch` `torch::optim` | DL4J updaters | `torch.optim.*`, `optax` | `burn::optim`, `candle-nn::optim` | `FirstOrderDlOptimizerKernels`, `LrScheduleMathKernels` |

Not provided: `scipy.optimize.minimize(method="Custom")` / Python callback objects (replaced by `SolverCallback`); GIL-bound `multiprocessing` workers in `differential_evolution(workers=)` (replaced by the `$worker_pool`); `scipy.optimize.show_options` and the `OptimizeWarning` machinery (statuses are `ConvergenceStatus` data); `scipy.optimize.LbfgsInvHessProduct` is provided as `LbfgsInvHessProduct`; `scipy.optimize.Bounds`/`LinearConstraint`/`NonlinearConstraint`/`BFGS`/`SR1`/`HessianUpdateStrategy` are provided as in Section 2.2.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `solve_equation` | eq(s), vars | solutions | `NoSolution`, `Underdetermined` | numeric root finder | [solve](../../adv-math-calc/math/algebra/solve/solve.md) |
