# STANDARD ADVANCED MATHEMATICS PACKAGE SPECIFICATION ($std::advmath / pkg: std-advmath)

- **NOTE**: This specification defines the **`std-advmath` (`$std::advmath`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.advmath" get .` or `$import: $std::advmath;`).
- **NOTE**: **`std-advmath`** is structured as a modular **7-file Standard Library Package Collection** sharing a single `$pkg` manifest, unified arbitrary/IEEE precision solver tolerances, and `$stmac` convergence orchestration across 13 sub-namespaces covering **Limits & Continuity**, **Forward/Reverse Auto-Diff & Fractional Calculus**, **1D/ND/Oscillatory/QMC Integration**, **2D/3D/ND Mensuration, Area & Volume Finding**, **Scalar/Vector/Tensor Fields (`grad`/`div`/`curl`/`Laplacian`/Helmholtz–Hodge)**, **ODE/Stiff/DAE/BVP/PDE/DDE/SDE Solvers**, **1D/Polynomial/Multivariate Root Finding**, **Deterministic/Constrained/Global Search & Optimization**, **Taylor/Maclaurin/Laurent Power Series & Canonical Expansions**, **Sequences, Closed-Form Faulhaber Summations & Infinite Series Approximation**, **Permutations, Combinations & Probability Theory**, **Polynomial/Rational/Spline Approximations**, and **Special Functions**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER FILE COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-advmath Package Architecture ($default Scope -> AVX-512/SVE2, $vmem.$tier0_cache/$tier1_vram, $pl)   |
|                                                                                                          |
|  [std-advanced-math-library.md]          Umbrella $pkg: "std-advmath", SolverContext, $stmac FSM, $export|
|   ├── std-advmath-calculus-limits-library.md   ::limits, ::diff, ::integrate                             |
|   ├── std-advmath-geometry-fields-library.md   ::geometry_measure, ::fields                              |
|   ├── std-advmath-diffeq-library.md            ::diff_eq (IVP, Stiff BDF/Radau, DAE, BVP, PDE, DDE, SDE) |
|   ├── std-advmath-roots-optimize-library.md    ::roots, ::optimize (1D/Poly/ND, L-BFGS/SLSQP/LP/CMA-ES) |
|   ├── std-advmath-series-approx-library.md     ::series_expansions, ::sequences_series, ::approx, ::special|
|   └── std-advmath-combinatorics-prob-library.md::combinatorics_prob (P/C, Stirling/Catalan, Bayes, Dist) |
+----------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-advmath`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-advanced-math-library.md`](std-advanced-math-library.md) | Package Umbrella (`$std::advmath`) | `$pkg` manifest, `SolverPrecision`, `SolverReport`, `$stmac: advmath_solver_convergence_fsm`, package `$export`, multi-module worked examples |
| **2** | [`std-advmath-calculus-limits-library.md`](std-advmath-calculus-limits-library.md) | `limits`, `diff`, `integrate` | Directional/infinite limits, L'Hôpital/Laurent/Wynn–Epsilon, continuity/path-limits; `Dual64`/`HyperDual`/`RevTape` Auto-Diff, finite/complex-step diff, Fractional calculus; `GK15`/`21`/`61`, Romberg, Chebyshev/Hermite/Laguerre, Tanh–Sinh, Filon/Levin, `dblquad`/`nquad`, Smolyak, `Sobol`/`VEGAS`, flux/contour |
| **3** | [`std-advmath-geometry-fields-library.md`](std-advmath-geometry-fields-library.md) | `geometry_measure`, `fields` | Arc length, curvature/torsion, Frenet–Serret; 2D Shoelace/Green area, moments; Surface of revolution, parametric area, 3D Mesh Divergence volume/area, SDF/Voxel volume, $N$-D `QuickHull`, Hausdorff/Wasserstein; Scalar/Vector/Tensor fields (Cartesian/Cylindrical/Spherical/Curvilinear), `grad`, `div`, `curl`, `laplacian`, `biharmonic`, Helmholtz–Hodge, Gauss/Stokes/Green |
| **4** | [`std-advmath-diffeq-library.md`](std-advmath-diffeq-library.md) | `diff_eq` | `Euler`, `RK4`, `RK45`, `DOP853`, Symplectic (`Verlet`/`Yoshida4`/`GaussIRK`), Stiff `BDF(1..5)`/`RadauIIA5`/`Rodas4`, Index-1 `DAE`, `ZeroCrossingEvent`, `Bvp4c`/`5c` collocation, Shooting, Sturm–Liouville, `MOL`/FDM/FEM/Pseudospectral PDE, `DDE`, `SDE` (`EulerMaruyama`/`Milstein`) |
| **5** | [`std-advmath-roots-optimize-library.md`](std-advmath-roots-optimize-library.md) | `roots`, `optimize` | `Bisection`, `RegulaFalsi`, `BrentQ`, `TOMS748`, `Ridders`, `NewtonRaphson`, `Halley`, `Householder`, `Muller`, `AberthEhrlich`, `Laguerre`, `Broyden`, `PowellHybrid`, `ArcLengthHomotopy`; `NelderMead`, `LBFGS`, `BFGS`, `AdamW`, `LevenbergMarquardt`, `LP`/`QP`/`ADMM`/`SLSQP`/`MILP`, `SimulatedAnnealing`, `DifferentialEvolution`, `CMAES`, `PSO`, `NSGA2`, `BayesianOpt` |
| **6** | [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md) | `series_expansions`, `sequences_series`, `approx`, `special` | `taylor_series`, `maclaurin_series`, `laurent_series`, `ExpansionCatalog` ($\sin/\cos/e^x/\ln/\text{binom}$), Chebyshev economization, `taylor_to_pade`; `ArithmeticProgression`, `GeometricProgression`, `HarmonicSeries`, `sum_natural_numbers`, `sum_squares`, `sum_cubes`, `sum_powers_faulhaber`, convergence tests, `EulerMaclaurin`/`WynnEpsilon`/`Borel`; `BarycentricChebyshev`, `MinimaxRemez`, `Pade`, `AAA`, `PCHIP`/`RBF`/`Kriging`; `digamma`/`zeta`/`Bessel`/`SphericalHarmonicY`/`LambertW` |
| **7** | [`std-advmath-combinatorics-prob-library.md`](std-advmath-combinatorics-prob-library.md) | `combinatorics_prob` | Factorials, `derangements`, `P(n,k)`, `C(n,k)`, Lucas mod-$p$, Stars-and-Bars, `Stirling`, `Bell`, `Catalan`, partitions, Burnside; `BayesUpdater`, Shannon/KL entropy, full Discrete & Continuous `Distribution` suite (`pmf`/`pdf`/`cdf`/`sf`/`ppf`/`mgf`/`fit_mle`), `MarkovChain`, `Markov`/`Chebyshev`/`Chernoff`/`Hoeffding` bounds, CLT/LLN |

## 2. Declarative `$pkg` Manifest & Prelude Registration
```vetra
$pkg: {
    $name: "std-advmath",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language & Scientific Computing Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-advmath-calculus-limits-library.md",
            "std-advmath-geometry-fields-library.md",
            "std-advmath-diffeq-library.md",
            "std-advmath-roots-optimize-library.md",
            "std-advmath-series-approx-library.md",
            "std-advmath-combinatorics-prob-library.md"
        ]
    },

    $dependencies: {
        "std-math":       "$default",
        "std-linalg":     "$default",  # Bridged as $std::advmath::linalg, tensors & poly
        "std-science":    "$default",  # Physical sciences consumer (kinematics/EM/thermo/EE/optics/quantum)
        "std-numerics":   "$default",
        "std-simd":       "$default",
        "std-transforms": "$default",
        "std-signals":    "$default"
    },

    $features: {
        "default":   ["autodiff", "quadrature", "fields", "diffeq", "roots", "optimize", "series", "prob"],
        "gpu_accel": ["$tier1_vram", "mc_vegas_parallel", "fem_sparse_cuda_rocm"]
    }
}

# Importing either the entire std-advmath package or individual member sub-libraries:
at $env:$path::$default <- "std.advmath" get .
at $env:$path::$default <- "std.advmath.calculus" get { "Dual64", "RevTape", "limit_eval", "quad_gk" }
at $env:$path::$default <- "std.advmath.fields" get { "VectorField", "curl", "divergence", "helmholtz_hodge_decompose" }
at $env:$path::$default <- "std.advmath.diffeq" get { "DormandPrinceRK45", "RadauIIA5", "BvpCollocation" }
at $env:$path::$default <- "std.advmath.roots_opt" get { "BrentQ", "AberthEhrlich", "LBFGS", "SLSQP", "CMAES" }
at $env:$path::$default <- "std.advmath.series_approx" get { "taylor_series", "maclaurin_series", "ExpansionCatalog", "sum_powers_faulhaber", "AAA" }
at $env:$path::$default <- "std.advmath.prob" get { "permutations_count", "combinations_count", "BayesUpdater", "NormalDist" }
```

---

# 2. SHARED SOLVER PRECISION, DIAGNOSTICS & CONVERGENCE TYPES

- All 6 member libraries share common convergence statuses, condition-number telemetry, and tolerance descriptors defined at the `std-advmath` package root.

```vetra
$enum: SolverPrecision   { Float32, Float64, Float128Quad, Complex64, Complex128, ArbitraryMpFloat }
$enum: ConvergenceStatus { Converged, MaxIterationsReached, StepSizeUnderflow, SingularJacobianOrDivisionZero, DivergedOrNaN, StiffFallbackTriggered, InfeasibleConstraints }

$struct: SolverTolerance {
    float64 abs_tol <- 1e-12;
    float64 rel_tol <- 1e-9;
    u64 max_iters   <- 10000u;
    u64 max_evals   <- 1000000u;
    SolverPrecision precision <- SolverPrecision::Float64;
}

$struct: SolverReport[T <- float64] {
    T result;
    ConvergenceStatus status;
    u64 iterations;
    u64 fn_evals;
    u64 jac_evals;
    float64 estimated_error;
    float64 residual_norm;
    float64 condition_number_est;
    bool converged;
}
```

---

# 3. PACKAGE SOLVER STATE MACHINE (`$stmac`) & UNIFIED `$export` MANIFEST

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_math_init               { u32 active_sublibrary_id; float64 target_abs_tol; float64 target_rel_tol; bool autodiff_enabled; }
$struct: $state_autodiff_jacobian       { u64 tape_nodes; u32 dim_n; u32 dim_m; float64 jac_cond_est; }
$struct: $state_quad_or_ode_step        { float64 current_t_or_a; float64 step_h; float64 err_ratio; bool stiff_detected; }
$struct: $state_root_or_opt_iterate     { u64 iter_count; float64 residual_norm; float64 trust_radius; float64 step_alpha; }
$struct: $state_mesh_pde_relax          { u32 grid_cells; float64 cfl_number; float64 max_residual; }
$struct: $state_field_helmholtz_eval    { float64 div_norm; float64 curl_norm; float64 hodge_orthogonality_err; }
$struct: $state_math_converged          { float64 final_error; u64 total_evals; bool certificate_valid; }
$struct: $state_math_diverged_fallback  { u32 fallback_code; bool switched_to_robust_mode; $string reason; }

$stmac: ($name <- "advmath_solver_convergence_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_math_init, $struct:$state_autodiff_jacobian,
        $struct:$state_quad_or_ode_step, $struct:$state_root_or_opt_iterate,
        $struct:$state_mesh_pde_relax, $struct:$state_field_helmholtz_eval,
        $struct:$state_math_converged, $struct:$state_math_diverged_fallback
    ];
    $init: $struct:$state_math_init;
    $transition: (from: $state_math_init,            to: $state_autodiff_jacobian,      on: trigger, if: $state_math_init.autodiff_enabled === true);
    $transition: (from: $state_math_init,            to: $state_quad_or_ode_step,       on: clock);
    $transition: (from: $state_autodiff_jacobian,   to: $state_root_or_opt_iterate,    on: clock,   if: $state_autodiff_jacobian.jac_cond_est < 1e14);
    $transition: (from: $state_quad_or_ode_step,    to: $state_mesh_pde_relax,         on: trigger, if: $state_quad_or_ode_step.stiff_detected === true);
    $transition: (from: $state_quad_or_ode_step,    to: $state_math_converged,         on: clock,   if: $state_quad_or_ode_step.err_ratio <= 1.0);
    $transition: (from: $state_root_or_opt_iterate, to: $state_math_converged,         on: clock,   if: $state_root_or_opt_iterate.residual_norm <= 1e-10);
    $transition: (from: $state_mesh_pde_relax,      to: $state_field_helmholtz_eval,   on: clock,   if: $state_mesh_pde_relax.cfl_number <= 1.0);
    $transition: (from: $state_field_helmholtz_eval,to: $state_math_converged,         on: clock,   if: $state_field_helmholtz_eval.hodge_orthogonality_err <= 1e-9);
    $transition: (from: *,                          to: $state_math_diverged_fallback, on: fault);
    $transition: (from: $state_math_diverged_fallback, to: $state_math_init,           on: reset);
}

$export: {
    SolverPrecision, ConvergenceStatus, SolverTolerance, SolverReport,
    advmath_solver_convergence_fsm, $std::advmath::limits, $std::advmath::diff, $std::advmath::integrate,
    $std::advmath::geometry_measure, $std::advmath::fields, $std::advmath::diff_eq, $std::advmath::roots,
    $std::advmath::optimize, $std::advmath::series_expansions, $std::advmath::sequences_series, $std::advmath::approx,
    $std::advmath::special, $std::advmath::combinatorics_prob, Interval64, AffineForm,
    ValidatedNumericsEngine, MultiPrecisionContext, $state_math_interval_validated, $state_math_arbitrary_mp_promoted
};
```

---

# 4. PACKAGE-WIDE END-TO-END WORKED EXAMPLES

## 1. Example 1 — Limits, Forward/Reverse Auto-Diff, `Taylor`/`Maclaurin` + Adaptive `GK21` & 3D Mesh Volume
```vetra
at $env:$path::$default <- "std.advmath" get .

# 1. Resolve indeterminate limits (sin(x) - x)/x^3 -> -1/6 and (1 + 1/n)^n -> e via Wynn-Epsilon
$var: LimitReport lim_sinc3 <- limits.limit_eval(fn(float64 x) { ret (sin(x) - x) / (x * x * x); }, 0.0);
$var: float64 e_approx <-- limits.limit_sequence_accel(fn(u64 n) { ret pow(1.0 + 1.0 / (n as float64), n as float64); });

# 2. Extract exact 9th-order Maclaurin series of sin(x) and Padé [4/4] acceleration + Reverse-Mode Auto-Diff gradient
$var: PowerSeries sin_mac <- series_expansions.ExpansionCatalog::maclaurin_sin(9u);
$var: PadeRational pade_sin <- series_expansions.taylor_to_pade(&sin_mac, 4u, 4u);

# 3. Adaptive Gauss-Kronrod GK21 improper integral + 3D Closed Mesh Divergence Volume & Area
$var: SolverReport[float64] gauss_int <- integrate.quad_gk(fn(float64 x) { ret exp(-x * x); }, -f64::INFINITY, f64::INFINITY);
$var: (float64 vol, float64 surf_area) <-- geometry_measure.mesh_signed_volume_area(&closed_turbine_mesh);
```

## 2. Example 2 — Curvilinear Vector Fields (`Curl`, `Div`, `Laplacian`, Helmholtz–Hodge) & Probability
```vetra
at $env:$path::$default <- "std.advmath" get .

# 1. Exact analytical Faulhaber summations (sum 1..n, squares, cubes) & Euler-Maclaurin Basel series
$var: u128 s1 <- sequences_series.sum_natural_numbers(1000u);   # 500500
$var: u128 s2 <- sequences_series.sum_squares(1000u);           # 333833500
$var: u128 s3 <- sequences_series.sum_cubes(1000u);             # 250500250000 == s1^2
$var: float64 basel <- sequences_series.euler_maclaurin_sum(fn(float64 k) { ret 1.0 / (k * k); }, 1u);

# 2. Vector field divergence, curl & Helmholtz-Hodge decomposition F = -grad(phi) + curl(A) + h
$var: HelmholtzResult hh <- fields.helmholtz_hodge_decompose(&velocity_grid_3d);
$var: bool irrotational <- fields.is_conservative(&potential_grid_3d, 1e-8);

# 3. Permutations, Combinations & Bayesian Posterior update on Binomial observations
$var: u128 ways <- combinatorics_prob.combinations_count(52u, 5u);
$var: BetaDist prior <- BetaDist { alpha <- 2.0, beta <- 2.0 };
$var: BetaDist post <- combinatorics_prob.BayesUpdater::beta_binomial(prior, successes <- 14u, trials <- 20u);
```

## 3. Example 3 — Stiff Robertson Chemical `BDF` ODE, Non-Linear `BVP` & 2D `MOL` Heat PDE
```vetra
at $env:$path::$default <- "std.advmath.diffeq" get .

# Stiff Robertson kinetics (scales 0.04, 1e4, 3e7 -> RadauIIA5 / Gear BDF)
$var: OdeResult stiff_sol <- OdeSolver::solve_ivp(
    fn(float64 t, &$arr[float64] y) -> $arr[float64] {
        ret [-0.04*y[0] + 1e4*y[1]*y[2], 0.04*y[0] - 1e4*y[1]*y[2] - 3e7*y[1]*y[1], 3e7*y[1]*y[1]];
    },
    t_span <- [0.0, 1e5], y0 <- [1.0, 0.0, 0.0], method <- OdeMethod::RadauIIA5
);
```

## 4. Example 4 — `Aberth–Ehrlich` Polynomial Roots, Constrained `SLSQP` + Global `CMA-ES` & `AAA` Rational
```vetra
at $env:$path::$default <- "std.advmath.roots_opt" get .
at $env:$path::$default <- "std.advmath.series_approx" get .

$var: $arr[cmplx-float64] poly_roots <- roots.PolyRootSolver::aberth_ehrlich([1.0, 0.0, -3.5, 0.0, 1.0]);
$var: OptResult cma <- optimize.GlobalOptimizer::cma_es(rosenbrock_nd, bounds_lo <- [-5.0; 10], bounds_hi <- [5.0; 10]);
$var: AaaRational rat_fn <- approx.RationalApprox::aaa(&z_pts, &f_vals, tol <- 1e-13);
```

---

# 5. VALIDATED INTERVAL ARITHMETIC, AFFINE FORMS & ARBITRARY-PRECISION PROMOTION (`$std::advmath::validated`)

## 1. IEEE-1788 Rigorous Interval Arithmetic (`Interval64`) & Affine Forms (`AffineForm`)
- **Directed-Rounding Interval Enclosure (`Interval64`)**: Tracks guaranteed lower and upper bounds $[\underline{x}, \overline{x}]$ with hardware FPU directed rounding (`FE_DOWNWARD` / `FE_UPWARD`), Interval Newton–Krawczyk root existence/uniqueness verification, and dependency-free **Affine Arithmetic (`AffineForm`)** $\hat{x} = x_0 + \sum_{i=1}^m x_i \epsilon_i$ ($\epsilon_i \in [-1, 1]$) that eliminates the interval wrapping effect!
- **Automatic Precision Promotion (`MultiPrecisionContext`)**: When `SolverReport.condition_number_est > 1e14`, `std-advmath` automatically promotes ill-conditioned inner products, polynomial roots, or stiff ODE steps from `Float64` to `Float128Quad` (double-double / IEEE quad) or arbitrary-mantissa `ArbitraryMpFloat`.

```vetra
$struct: Interval64 {
    float64 inf_lo;
    float64 sup_hi;

    $mtd: "hull"(float64 a, float64 b) -> Interval64;
    $mtd: "width"($self_ref) -> float64;
    $mtd: "midpoint"($self_ref) -> float64;
    $mtd: "contains"($self_ref, float64 x) -> bool;
    $fn:"add"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"sub"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"mul"($self_ref, &Interval64 rhs) -> Interval64;
    $fn:"div"($self_ref, &Interval64 rhs) -> Result[Interval64, $string];
}

$struct: AffineForm {
    float64 central_x0;
    $arr[(u32 noise_id, float64 coeff)] noise_terms;
    float64 rounding_rad;
    $mtd: "to_interval"($self_ref) -> Interval64;
}

$struct: $state_math_interval_validated {
    Interval64 enclosure_box;
    bool krawczyk_unique_root_certified;
}

$struct: $state_math_arbitrary_mp_promoted {
    u32 mantissa_bits;
    float64 achieved_residual;
}

$cls: "ValidatedNumericsEngine" {
    $mtd: "krawczyk_root_enclosure"(Fn[Interval64(Interval64)] f_int, Fn[Interval64(Interval64)] df_int, Interval64 search_box) -> (bool unique_root_proven, Interval64 tight_enclosure);
    $mtd: "quad_validated_rigorous"(Fn[Interval64(Interval64)] f_int, float64 a, float64 b, u32 subdivisions <- 256u) -> Interval64;
}
```
