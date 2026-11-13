# ADVMATH PACKAGE MEMBER: ROOT FINDING, SEARCHING & OPTIMIZATION ($std::advmath::roots, optimize)

- **NOTE**: Member #5 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::roots`, `$std::advmath::optimize` (complete **`scipy.optimize`** parity), and `$std::advmath::odr` (complete **`scipy.odr`** orthogonal distance regression).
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
    OptimizeResult, Bounds, LinearConstraint, NonlinearConstraint, HessianUpdateStrategy, SR1,
    SciPyOptimizeSuite, ODR, OdrModel, OdrData, OdrRealData, OdrOutput, OdrError,
    CoordinateDescentMl, StochasticGradientSolver, LiblinearDualCd, SmoQuadraticSolver,
    FirstOrderDlOptimizerKernels, LrScheduleMathKernels,
    GlobalOptimizer, LineSearchStrategy, TrustRegionSubproblem, KktOptimalityCertificate,
    MilpBranchAndBoundSpec, RootsOptimizeError, $state_opt_uninitialized, $state_opt_bracket_narrowing,
    $state_opt_wolfe_line_searching, $state_opt_quasi_newton_lbfgs, $state_opt_sqp_kkt_active_set, $state_opt_kkt_stationary_converged,
    $state_opt_infeasible_or_unbounded_fault, RootAndOptimizationStateMachine, execute_constrained_slsqp_pipeline
};
```

## 2A. Canonical `scipy.optimize` & `scipy.odr` Parity (`$std::advmath::optimize`, `$std::advmath::odr`)

```vetra
$struct: OptimizeResult { $arr[float64] x; bool success; i32 status; str message; float64 fun; $arr[float64] jac; usize nfev; usize nit; }
$struct: Bounds { $arr[float64] lb; $arr[float64] ub; bool keep_feasible <- false; }
$struct: LinearConstraint { Mat[float64] A; $arr[float64] lb; $arr[float64] ub; }
$struct: NonlinearConstraint { Fn[$arr[float64](&$arr[float64])] fun; $arr[float64] lb; $arr[float64] ub; }
$trait: HessianUpdateStrategy { $fn:"initialize"(&mut self, usize n, str approx_type) -> void; $fn:"update"(&mut self, &$arr[float64] delta_x, &$arr[float64] delta_grad) -> void; }
$struct: SR1 { bool min_denominator <- true; }

$cls: "SciPyOptimizeSuite" {
    # All 14 minimize methods: Nelder-Mead, Powell, CG, BFGS, Newton-CG, L-BFGS-B, TNC, COBYLA, COBYQA, SLSQP, trust-constr, dogleg, trust-ncg, trust-exact, trust-krylov
    $mtd: "minimize"(Fn[float64(&$arr[float64])] fun, &$arr[float64] x0, str method <- "BFGS", Option[&Bounds] bounds <- None, float64 tol <- 1e-8) -> OptimizeResult;
    $mtd: "minimize_scalar"(Fn[float64(float64)] fun, Option[(float64, float64)] bounds <- None, str method <- "brent") -> OptimizeResult;
    $mtd: "root"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str method <- "hybr") -> OptimizeResult;
    $mtd: "root_scalar"(Fn[float64(float64)] f, (float64, float64) bracket, str method <- "brentq") -> OptimizeResult;
    $mtd: "least_squares"(Fn[$arr[float64](&$arr[float64])] fun, &$arr[float64] x0, str loss <- "linear") -> OptimizeResult;
    $mtd: "nnls"(&Mat[float64] A, &$arr[float64] b) -> ($arr[float64] x, float64 rnorm);
    $mtd: "lsq_linear"(&Mat[float64] A, &$arr[float64] b, &Bounds bounds) -> OptimizeResult;
    $mtd: "curve_fit"(Fn[float64(float64, &$arr[float64])] f, &$arr[float64] xdata, &$arr[float64] ydata, &$arr[float64] p0) -> ($arr[float64] popt, Mat[float64] pcov);
    $mtd: "linprog"(&$arr[float64] c, Option[&Mat[float64]] A_ub <- None, Option[&$arr[float64]] b_ub <- None, str method <- "highs") -> OptimizeResult;
    $mtd: "milp"(&$arr[float64] c, &$arr[uint8] integrality, Option[&Bounds] bounds <- None) -> OptimizeResult;
    $mtd: "linear_sum_assignment"(&Mat[float64] cost_matrix, bool maximize <- false) -> ($arr[usize] row_ind, $arr[usize] col_ind);
    $mtd: "quadratic_assignment"(&Mat[float64] A, &Mat[float64] B, str method <- "faq") -> OptimizeResult;
    $mtd: "isotonic_regression"(&$arr[float64] y, bool increasing <- true) -> OptimizeResult;
    $mtd: "basinhopping"(Fn[float64(&$arr[float64])] func, &$arr[float64] x0, u32 niter <- 100u) -> OptimizeResult;
    $mtd: "shgo"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> OptimizeResult;
    $mtd: "dual_annealing"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> OptimizeResult;
    $mtd: "direct"(Fn[float64(&$arr[float64])] func, &$arr[(float64, float64)] bounds) -> OptimizeResult;
    $mtd: "check_grad"(Fn[float64(&$arr[float64])] func, Fn[$arr[float64](&$arr[float64])] grad, &$arr[float64] x0) -> float64;
    $mtd: "approx_fprime"(&$arr[float64] xk, Fn[float64(&$arr[float64])] f, float64 eps <- 1.49e-8) -> $arr[float64];
    # Vectorized elementwise root/minimum finders: elementwise.find_minimum, find_root, bracket_root, bracket_minimum
}

# $std::advmath::odr — Complete scipy.odr (Orthogonal Distance Regression)
@error_band("E12160..E12179")
$enum: OdrError { OdrInputError, OdrStop, OdrWarning }
$struct: OdrModel { Fn[float64(&$arr[float64], &$arr[float64])] fcn; bool implicit <- false; } # Built-ins: polynomial, exponential, multilinear, quadratic, unilinear
$struct: OdrData  { $arr[float64] x; $arr[float64] y; Option[$arr[float64]] we; Option[$arr[float64]] wd; }
$struct: OdrRealData { $arr[float64] x; $arr[float64] y; $arr[float64] sx; $arr[float64] sy; }
$struct: OdrOutput { $arr[float64] beta; $arr[float64] sd_beta; Mat[float64] cov_beta; $arr[float64] delta; $arr[float64] eps; float64 res_var; }

$cls: ($name <- "ODR") {
    $static $method: "new"(&OdrData data, &OdrModel model, &$arr[float64] beta0) -> ODR;
    $mtd: "run"($mut self) -> Result[OdrOutput, OdrError];
    $mtd: "restart"($mut self, u32 iter <- 10u) -> Result[OdrOutput, OdrError];
}

# Large-Scale Machine Learning Convex, Coordinate-Descent, SGD/SAGA & SMO QP Solvers (backing $std::ml)
$cls: "CoordinateDescentMl" {
    $mtd: "solve_elastic_net"(&Mat[float64] X, &$arr[float64] y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4, bool positive <- false) -> ($arr[float64] w, float64 dual_gap, u32 n_iter);
    $mtd: "solve_multitask_enet"(&Mat[float64] X, &Mat[float64] Y, float64 l1_reg, float64 l2_reg, u32 max_iter <- 1000u, float64 tol <- 1e-4) -> (Mat[float64] W, float64 dual_gap, u32 n_iter);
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
}
```

---

# 3. KKT OPTIMALITY CERTIFICATES, STRONG WOLFE LINE SEARCH & FORMAL `$stmac` SPECIFICATION

## 1. Strong Wolfe Line Search, Dogleg / Steihaug–Toint Trust Region & KKT Verification
- **Strong Wolfe & More–Thuente Line Search (`LineSearchStrategy`)**: Certifies both Armijo sufficient decrease $f(x_k + \alpha p_k) \le f(x_k) + c_1 \alpha \nabla f_k^T p_k$ and curvature $|\nabla f(x_k + \alpha p_k)^T p_k| \le c_2 |\nabla f_k^T p_k|$ ($0 < c_1 < c_2 < 1$), guaranteeing positive-definite BFGS/L-BFGS secant updates $y_k^T s_k > 0$!
- **Karush–Kuhn–Tucker (`KKT`) Certificate (`KktOptimalityCertificate`)**: Audits primal feasibility, dual feasibility ($\lambda_j \ge 0$), complementary slackness ($\lambda_j g_j(x^*) = 0$), and stationarity $\|\nabla \mathcal{L}(x^*, \nu^*, \lambda^*)\|_\infty \le \epsilon$.

```vetra
$enum: LineSearchStrategy { ArmijoBacktracking, StrongWolfeMoreThuente, HagerZhangNonMonotone, TrustRegionDogleg, TrustRegionSteihaugCG }
@error_band("E12180..E12199")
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

---

# 5. COMPLETE API REFERENCE ADDENDUM — TRUST-REGION, MILP, EDGE CASES & BENCHMARKS

## 1. Missing Structs & Elementwise Vectorized Root/Minimum Finders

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

# scipy.optimize.elementwise vectorized SIMD/batch finders
$fn:"elementwise_find_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 rtol <- 1e-12) -> ($arr[float64] x, $arr[bool] success);
$fn:"elementwise_find_minimum"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] a, &$arr[float64] b, float64 tol <- 1e-8) -> ($arr[float64] x, $arr[float64] f_val, $arr[bool] success);
$fn:"elementwise_bracket_root"(Fn[$arr[float64](&$arr[float64])] f, &$arr[float64] xl, &$arr[float64] xr) -> ($arr[float64] a, $arr[float64] b, $arr[bool] valid);
```

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / `RootsOptimizeError` | Notes |
| :--- | :--- | :--- |
| `solve_bracket(f, a, b)` with `f(a)*f(b) > 0` | `BracketSameSignError` | If `f(a) == 0` or `f(b) == 0`, returns endpoint immediately in 2 evals |
| `linprog` with unbounded objective | `UnboundedObjectiveBelow` (`status = 3`) | Dual infeasibility detected by HiGHS/Mehrotra presolve |
| `Bounds.lb[i] > Bounds.ub[i]` | `InfeasibleConstraintSet` (`status = 2`) | Audited before first iteration |
| `L-BFGS(m)` memory & time | `O(m * n)` per iteration (`m = 10` default) | Two-loop recursion in `$vmem.$tier0_cache` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OdrError` -> `@error_band("E12160..E12179")`; `RootsOptimizeError` -> `@error_band("E12180..E12199")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `RootFinder1D`, `LocalOptimizer`, and `GlobalOptimizer` are stateless & `$sync`-safe; `GlobalOptimizer` parallelizes population evaluations (`cma_es`, `differential_evolution`, `nsga2_multiobjective`) across `$worker_pool`. `OptResult` and `OptimizeResult` own their output arrays.

```vetra
$test: "advmath_roots_and_lbfgs_smoke" {
    SolverReport[float64] r <- RootFinder1D::solve_bracket(
        fn(float64 x) -> float64 { $ret x * x - 2.0; }, 1.0, 2.0, RootMethod1D::BrentQ
    );
    assert_true(abs(r.result - 1.4142135623730951) < 1e-12);

    OptResult opt <- LocalOptimizer::minimize(
        fn(&$arr[float64] x) -> float64 { $ret (x[0] - 3.0) * (x[0] - 3.0) + (x[1] + 2.0) * (x[1] + 2.0); },
        [0.0, 0.0], LocalOptMethod::LBFGS
    );
    assert_true(abs(opt.x_opt[0] - 3.0) < 1e-6 && abs(opt.x_opt[1] + 2.0) < 1e-6);
}
```

