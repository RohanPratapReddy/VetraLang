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
    RootMethod1D, PolyRootMethod, RootMethodND, RootFinder1D,
    PolyRootSolver, RootFinderND, LocalOptMethod, RobustLossKind,
    GlobalOptMethod, OptConstraints, OptResult, LocalOptimizer,
    GlobalOptimizer, LineSearchStrategy, TrustRegionSubproblem, KktOptimalityCertificate,
    MilpBranchAndBoundSpec, RootsOptimizeError, $state_opt_uninitialized, $state_opt_bracket_narrowing,
    $state_opt_wolfe_line_searching, $state_opt_quasi_newton_lbfgs, $state_opt_sqp_kkt_active_set, $state_opt_kkt_stationary_converged,
    $state_opt_infeasible_or_unbounded_fault, RootAndOptimizationStateMachine, execute_constrained_slsqp_pipeline
};
```

---

# 3. KKT OPTIMALITY CERTIFICATES, STRONG WOLFE LINE SEARCH & FORMAL `$stmac` SPECIFICATION

## 1. Strong Wolfe Line Search, Dogleg / Steihaug–Toint Trust Region & KKT Verification
- **Strong Wolfe & More–Thuente Line Search (`LineSearchStrategy`)**: Certifies both Armijo sufficient decrease $f(x_k + \alpha p_k) \le f(x_k) + c_1 \alpha \nabla f_k^T p_k$ and curvature $|\nabla f(x_k + \alpha p_k)^T p_k| \le c_2 |\nabla f_k^T p_k|$ ($0 < c_1 < c_2 < 1$), guaranteeing positive-definite BFGS/L-BFGS secant updates $y_k^T s_k > 0$!
- **Karush–Kuhn–Tucker (`KKT`) Certificate (`KktOptimalityCertificate`)**: Audits primal feasibility, dual feasibility ($\lambda_j \ge 0$), complementary slackness ($\lambda_j g_j(x^*) = 0$), and stationarity $\|\nabla \mathcal{L}(x^*, \nu^*, \lambda^*)\|_\infty \le \epsilon$.

```vetra
$enum: LineSearchStrategy { ArmijoBacktracking, StrongWolfeMoreThuente, HagerZhangNonMonotone, TrustRegionDogleg, TrustRegionSteihaugCG }
$enum: RootsOptimizeError { BracketSameSignError, UnboundedObjectiveBelow, InfeasibleConstraintSet, LineSearchStepUnderflow, JacobianSingularAtIterate }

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

$stmac: RootAndOptimizationStateMachine {
    $states: {
        $state_opt_uninitialized,
        $state_opt_bracket_narrowing,
        $state_opt_wolfe_line_searching,
        $state_opt_quasi_newton_lbfgs,
        $state_opt_sqp_kkt_active_set,
        $state_opt_kkt_stationary_converged,
        $state_opt_infeasible_or_unbounded_fault
    };
    $initial: $state_opt_uninitialized;
    $terminal: { $state_opt_kkt_stationary_converged, $state_opt_infeasible_or_unbounded_fault };

    $trans: $state_opt_uninitialized -> $state_opt_bracket_narrowing : "verify_opposite_signs_and_start_brentq";
    $trans: $state_opt_bracket_narrowing -> $state_opt_infeasible_or_unbounded_fault : "endpoints_have_same_sign";
    $trans: $state_opt_bracket_narrowing -> $state_opt_kkt_stationary_converged : "bracket_width_at_machine_ulp";
    $trans: $state_opt_uninitialized -> $state_opt_quasi_newton_lbfgs : "initialize_two_loop_lbfgs_recursion";
    $trans: $state_opt_quasi_newton_lbfgs -> $state_opt_wolfe_line_searching : "compute_search_direction_and_probe_alpha";
    $trans: $state_opt_wolfe_line_searching -> $state_opt_quasi_newton_lbfgs : "strong_wolfe_accepted_append_sy_pair";
    $trans: $state_opt_quasi_newton_lbfgs -> $state_opt_kkt_stationary_converged : "gradient_norm_below_tolerance";
    $trans: $state_opt_uninitialized -> $state_opt_sqp_kkt_active_set : "form_quadratic_programming_subproblem";
    $trans: $state_opt_sqp_kkt_active_set -> $state_opt_kkt_stationary_converged : "kkt_primal_dual_feasibility_certified";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_constrained_slsqp_pipeline"(Fn[float64(&$arr[float64])] f, &$arr[float64] x0, OptConstraints cons) -> Result[OptResult, RootsOptimizeError] {
    $pl: (serial, SIME) {
        $stage: "evaluate_revtape_grad_and_constraint_jacobian" {
            # Compute objective gradient and active constraint Jacobian via AutoDiff
        }
        $stage: "solve_active_set_qp_subproblem" {
            # Solve damped BFGS QP subproblem + L1 exact penalty line search
        }
    }
    $ret Ok(LocalOptimizer::minimize(f, x0, LocalOptMethod::SLSQP, cons, default));
}
```

---

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    RootFinder1D, RootMethod1D, PolyRootSolver,
    LocalOptimizer, LocalOptMethod, OptConstraints, OptResult
} $from "$std::advmath::roots_opt";

$fn: "entry_roots_optimize_demo"() -> i32 {
    # 1. Solve x - cos(x) == 0 on [0, 1] via TOMS748 (Dottie number ~ 0.7390851332151607)
    SolverReport[float64] dottie <- RootFinder1D::solve_bracket(fn(float64 x) -> float64 { $ret x - cos(x); }, 0.0, 1.0, RootMethod1D::TOMS748);

    # 2. Minimize 2D Rosenbrock function via L-BFGS
    OptResult res <- LocalOptimizer::minimize(
        fn(&$arr[float64] x) -> float64 {
            float64 d0 <- 1.0 - x[0];
            float64 d1 <- x[1] - x[0] * x[0];
            $ret d0 * d0 + 100.0 * d1 * d1;
        },
        [-1.2, 1.0], LocalOptMethod::LBFGS
    );
    $ret 0;
}
```
