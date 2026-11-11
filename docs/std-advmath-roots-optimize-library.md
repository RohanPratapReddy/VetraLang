# ADVMATH PACKAGE MEMBER: ROOT FINDING, SEARCHING & OPTIMIZATION ($std::advmath::roots, optimize)

- **NOTE**: Member #5 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::roots` and `$std::advmath::optimize`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. ROOT FINDING — 1D BRACKETED, OPEN/HIGH-ORDER, POLYNOMIAL & MULTIVARIATE (`$std::advmath::roots`)

| Root-Finding Class | Available Algorithms | Convergence Order / Guarantees |
| :--- | :--- | :--- |
| **1D Bracketed ($f(a)f(b)\le 0$)** | `Bisection` ($p=1$), `RegulaFalsiIllinois`, `RegulaFalsiAndersonBjorck`, `Ridders`, **`BrentQ`**, **`TOMS748`** | Guaranteed convergence; `BrentQ` / `TOMS748` achieve superlinear $\approx 1.84$–$2.7\times$ with zero failures |
| **1D Open & High-Order** | `Secant` ($1.618$), **`NewtonRaphson`** ($p=2$), **`Halley`** ($p=3$, uses $f, f', f''$), **`Householder`** ($p=d+1$), `Steffensen` ($p=2$ deriv-free), `Muller` (complex) | Rapid local convergence with safe guarded step fallback; supports `Dual64`/`HyperDual` exact derivs |
| **All-Roots Polynomial Solvers** | `CompanionQR` (Francis eigen), **`AberthEhrlich`**, **`Laguerre`**, `Bairstow` (real quad factors), **`SturmRealIsolation`** | Finds *all* $N$ complex/real roots simultaneously (cubic local convergence in `AberthEhrlich`!) |
| **Multivariate Non-Linear $F(\mathbf{x})=\mathbf{0}$**| `MultivarNewton` (Armijo damped), **`BroydenGood` / `BroydenBad`**, **`PowellHybrid` (`hybr`/`hybrj`)**, **`LevenbergMarquardt`**, **`ArcLengthHomotopy`** | Trust-region dogleg globalized convergence + continuation tracking past turning-point bifurcations |

```vetra
$enum: RootMethod1D   { Bisection, RegulaFalsiIllinois, Ridders, BrentQ, TOMS748, Secant, NewtonRaphson, Halley, HouseholderOrder4, Steffensen, MullerComplex }
$enum: PolyRootMethod { AberthEhrlich, CompanionMatrixQR, LaguerreDeflate, BairstowRealQuad }
$enum: RootMethodND   { MultivarNewtonArmijo, BroydenGood, BroydenBad, PowellHybridTrustRegion, LevenbergMarquardtSystem, ArcLengthContinuation }

$cls: "RootFinder1D" {
    $mtd: "solve_bracket"(Fn[float64(float64)] f, float64 a, float64 b, RootMethod1D method <- RootMethod1D::BrentQ, SolverTolerance tol <- default) -> SolverReport[float64];
    $mtd: "solve_newton_dual"(Fn[Dual64(Dual64)] f_dual, float64 x0, SolverTolerance tol <- default) -> SolverReport[float64];
    $mtd: "solve_halley"(Fn[HyperDual(HyperDual)] f_hdual, float64 x0, SolverTolerance tol <- default) -> SolverReport[float64];
    $mtd: "isolate_all_brackets"(Fn[float64(float64)] f, float64 x_min, float64 x_max, u32 subdivisions <- 256u) -> $arr[(float64 a, float64 b)];
}

$cls: "PolyRootSolver" {
    $mtd: "solve_all"(&$arr[cmplx-float64] coeffs_desc, PolyRootMethod method <- PolyRootMethod::AberthEhrlich) -> $arr[cmplx-float64];
    $mtd: "aberth_ehrlich"(&$arr[float64] real_coeffs_desc) -> $arr[cmplx-float64];
    $mtd: "sturm_real_root_count"(&$arr[float64] coeffs_desc, float64 a, float64 b) -> u32;
}

$cls: "RootFinderND" {
    $mtd: "solve_system"(Fn[$arr[float64](&$arr[float64])] F, &$arr[float64] x0, RootMethodND method <- RootMethodND::PowellHybridTrustRegion, SolverTolerance tol <- default) -> SolverReport[$arr[float64]];
    $mtd: "track_homotopy"(Fn[$arr[float64](&$arr[float64], float64)] H_x_lambda, &$arr[float64] x0_at_0, float64 lambda_end <- 1.0) -> $arr[(float64 lambda, $arr[float64] x)];
}
```

---

# 2. DETERMINISTIC, CONSTRAINED & GLOBAL SEARCH / OPTIMIZATION (`$std::advmath::optimize`)

## 1. Optimization Families & Mathematical Programming
| Optimization Category | Algorithms & Methods | Handles |
| :--- | :--- | :--- |
| **1D & Derivative-Free N-D** | `GoldenSection`, `Brent1D`, **`NelderMead`**, **`Powell`**, `COBYLA` | Unimodal 1D & noisy non-differentiable functions |
| **First-Order & Quasi-Newton** | `GradientDescent` (Armijo/Wolfe), `ConjugateGradient` (`FR`/`PR`/`HS`), **`L-BFGS`** / **`BFGS`**, `NewtonCG`, `TrustRegionNewton`, **`AdamW`** | Smooth & large-scale $n \sim 10^6$ problems with `RevTape` gradients |
| **Non-Linear Least Squares** | **`GaussNewton`**, **`LevenbergMarquardt`** (`curve_fit` with `Linear`, `Huber`, `SoftL1`, `Cauchy` robust losses) | Curve/surface model fitting & sensor calibration |
| **Linear, Convex & Constrained** | **`LP`** (`RevisedSimplex` / `MehrotraInteriorPoint`), **`QP` / `ADMM`**, **`SLSQP`**, **`ALM`** (Augmented Lagrangian), `InteriorPoint`, `MILP` Branch-and-Bound | Linear/quadratic equality $h(x)=0$, inequality $g(x)\le 0$, box & integer vars |
| **Global Search & Metaheuristics**| `MultistartSobol`, **`SimulatedAnnealing` (Dual)**, **`DifferentialEvolution`**, **`CMAES`**, **`ParticleSwarm` (`PSO`)**, **`NSGA2` (Multi-Objective Pareto)**, **`BayesianOpt` (GP + EI/UCB)** | Non-convex multi-modal black-box search & Pareto trade-off fronts |

```vetra
$enum: LocalOptMethod  { NelderMead, Powell, ConjugateGradPR, BFGS, LBFGS, TrustRegionNewton, AdamW, SLSQP, AugmentedLagrangian }
$enum: RobustLossKind  { L2Standard, Huber, SoftL1, Cauchy, Arctan }
$enum: GlobalOptMethod { MultistartSobol, DualSimulatedAnnealing, DifferentialEvolution, CMAES, ParticleSwarmPSO, Nsga2Pareto, BayesianGaussianProcess }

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
}

$cls: "LocalOptimizer" {
    $mtd: "minimize_1d"(Fn[float64(float64)] f, float64 a, float64 b, $string method <- "Brent1D") -> SolverReport[float64];
    $mtd: "minimize"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, LocalOptMethod method <- LocalOptMethod::LBFGS, OptConstraints cons <- default, SolverTolerance tol <- default) -> OptResult;
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] residual_r, &$arr[float64] x0, RobustLossKind loss <- RobustLossKind::L2Standard, float64 f_scale <- 1.0) -> OptResult;
    $mtd: "linprog"(&$arr[float64] c, Mat[float64] A_ub, &$arr[float64] b_ub, Mat[float64] A_eq <- default, &$arr[float64] b_eq <- default) -> OptResult;
    $mtd: "quadprog"(Mat[float64] H_psd, &$arr[float64] c, Mat[float64] A_ineq, &$arr[float64] b_ineq, $string solver <- "ADMM") -> OptResult;
}

$cls: "GlobalOptimizer" {
    $mtd: "cma_es"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, float64 sigma0 <- 0.3, u64 max_evals <- 10000u) -> OptResult;
    $mtd: "differential_evolution"(Fn[float64(&$arr[float64])] f, &$arr[float64] bounds_lo, &$arr[float64] bounds_hi, u32 pop_mult <- 15u) -> OptResult;
    $mtd: "simulated_annealing"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, &$arr[float64] lo, &$arr[float64] hi) -> OptResult;
    $mtd: "particle_swarm"(Fn[float64(&$arr[float64])] f, &$arr[float64] lo, &$arr[float64] hi, u32 swarm_size <- 64u) -> OptResult;
    $mtd: "bayesian_optimize"(Fn[float64(&$arr[float64])] expensive_f, &$arr[float64] lo, &$arr[float64] hi, u32 budget_evals <- 50u) -> OptResult;
    $mtd: "nsga2_multiobjective"(Fn[$arr[float64](&$arr[float64])] objectives_f, &$arr[float64] lo, &$arr[float64] hi, u32 pop_size <- 100u) -> ($arr[$arr[float64]] pareto_x, $arr[$arr[float64]] pareto_objs);
}

$export: {
    RootMethod1D, PolyRootMethod, RootMethodND, RootFinder1D, PolyRootSolver, RootFinderND,
    LocalOptMethod, RobustLossKind, GlobalOptMethod, OptConstraints, OptResult, LocalOptimizer, GlobalOptimizer
};
```

