# ADVMATH PACKAGE MEMBER: LIMITS, CONTINUITY, DIFFERENTIATION & INTEGRATION ($std::advmath::limits, diff, integrate)

- **NOTE**: Member #2 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::limits`, `$std::advmath::diff` (with **`scipy.differentiate`** parity), and `$std::advmath::integrate` (with full **`scipy.integrate`** quadrature parity).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. LIMITS, CONTINUITY & SEQUENCE ACCELERATION (`$std::advmath::limits`)

## 1. Directional Limits, Indeterminate Forms & Asymptotes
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
    $fn:"var"($mut self, float64 init_val) -> u64;
    $fn:"backward"($mut self, u64 scalar_output_id) -> $arr[float64]; # Full gradient vector d(out)/d(vars)
    $fn:"clear"($mut self) -> void;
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
$enum: QuadRule1D   { GK15, GK21, GK61, Romberg, TanhSinhDoubleExp, ClenshawCurtis, GaussLegendre, GaussHermite, GaussLaguerre }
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

---

# 4. SPARSE JACOBIAN COLORING, HIGH-ORDER TAYLOR JETS & FORMAL `$stmac` SPECIFICATION

## 1. Graph-Colored Sparse Jacobians/Hessians & Multi-Scale Quadrature Pipelines
- **Coleman–More Distance-2 Graph Coloring (`SparseJacobianColoring`)**: Compresses sparse $m \times n$ Jacobians and symmetric Hessians into $p \ll n$ compressed seed directions, evaluating the full sparse Jacobian in $p$ batched SIMD `Dual64` passes!
- **Adaptive Gauss–Kronrod Subdivision Queue (`$pl: parallel, SIME`)**: Maintains a max-heap priority queue of sub-intervals $[a_k, b_k]$ ranked by local Kronrod–Gauss error discrepancy $|I_{K21} - I_{G10}|$, bisecting the top-$K$ worst intervals in parallel across SIMD lanes.

```vetra
@error_band("E12060..E12079")
$enum: CalculusError { IndeterminateEssentialSingularity, TapeMemoryExhausted,SubdivisionLimitExceeded, NonIntegrablePoleDetected }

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

$stmac: CalculusQuadStateMachine {
    $states: {
        $state_calc_expr_uninitialized,
        $state_calc_limit_extrapolating,
        $state_calc_autodiff_forward_sweep,
        $state_calc_autodiff_reverse_adjoint,
        $state_calc_quad_adaptive_bisect,
        $state_calc_converged_certified,
        $state_calc_singularity_or_nan_fault
    };
    $initial: $state_calc_expr_uninitialized;
    $terminal: { $state_calc_converged_certified, $state_calc_singularity_or_nan_fault };

    $trans: $state_calc_expr_uninitialized -> $state_calc_limit_extrapolating : "begin_wynn_epsilon_or_lhopital_limit";
    $trans: $state_calc_limit_extrapolating -> $state_calc_converged_certified : "extrapolation_difference_below_tol";
    $trans: $state_calc_expr_uninitialized -> $state_calc_autodiff_forward_sweep : "trace_wengert_primal_graph";
    $trans: $state_calc_autodiff_forward_sweep -> $state_calc_autodiff_reverse_adjoint : "propagate_cotangent_adjoints_backward";
    $trans: $state_calc_autodiff_reverse_adjoint -> $state_calc_converged_certified : "gradient_and_hessian_assembled";
    $trans: $state_calc_expr_uninitialized -> $state_calc_quad_adaptive_bisect : "seed_gauss_kronrod_21_root_interval";
    $trans: $state_calc_quad_adaptive_bisect -> $state_calc_singularity_or_nan_fault : "non_integrable_pole_or_nan_encountered";
    $trans: $state_calc_quad_adaptive_bisect -> $state_calc_converged_certified : "global_kronrod_error_within_tolerance";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_adaptive_gk_pipeline"(Fn[float64(float64)] f, float64 a, float64 b) -> Result[SolverReport[float64], CalculusError] {
    $pl: (parallel, SIME) {
        $stage: "evaluate_21_point_kronrod_abscissas" {
            # Vectorized 21-point Gauss-Kronrod quadrature evaluation
        }
        $stage: "accumulate_gauss10_kronrod21_error" {
            # Compute embedded 10-point Gauss vs 21-point Kronrod error estimate
        }
    }
    $ret Ok(IntegrateEngine::quad_gk(f, a, b, QuadRule1D::GK21, default));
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
    LimitReport lim <- LimitsEngine::limit_eval(fn(float64 x) -> float64 { $ret sin(x) / x; }, 0.0, LimitDirection::TwoSided, LimitMethod::AutoCascade);

    # 2. Exact 4th-order central difference & GK61 high-accuracy quadrature
    float64 d2f <- DiffEngine::deriv_numeric(fn(float64 x) -> float64 { $ret exp(x); }, 1.0, 2u);
    SolverReport[float64] q <- IntegrateEngine::quad_gk(fn(float64 x) -> float64 { $ret 1.0 / (1.0 + x * x); }, -1.0, 1.0, QuadRule1D::GK61);
    $ret 0;
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — DUAL128, ORTHOGONAL QUADRATURE, EDGE CASES & BENCHMARKS

## 1. Missing Structs, `Dual64` Algebra & Orthogonal Quadrature Rules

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

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `quad_gk(f, a, b)` with `a == b` | Returns `0.0` with `0.0` error in `O(1)` | Zero function evaluations |
| `quad_gk(f, a, b)` with `a > b` | Returns `-quad_gk(f, b, a)` | Signed Riemann orientation |
| Infinite bounds `(-inf, +inf)` or `[a, +inf)` | Automatic algebraic / `tanh-sinh` coordinate map | No manual substitution required |
| Integrand returns `NaN` or non-integrable pole | `CalculusError::NonIntegrablePoleDetected` | Halts via `$state_calc_singularity_or_nan_fault` |
| `RevTape` exceeds `$vmem` arena budget | `CalculusError::TapeMemoryExhausted` | Call `tape.clear()` between optimization steps |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `CalculusError` -> `@error_band("E12060..E12079")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity**: `Dual64` forward mode is `O(1)` per scalar input (`O(N)` for full gradient); `RevTape` reverse mode is `O(1)` backward sweeps for scalar outputs regardless of `N`; `GK21` is `O(21 * subdivisions)`.
- **Thread-safety & Memory ownership**: `LimitsEngine`, `DiffEngine`, and `IntegrateEngine` methods are reentrant and `$sync`-safe; `RevTape` is thread-local / single-owner (`&mut self`).

```vetra
$test: "advmath_calculus_dual_and_quad_smoke" {
    # d/dx (sin(x^2)) at x = 1.0 == 2 * cos(1.0)
    (float64 v, float64 dv) <- DiffEngine::deriv_forward_dual(
        fn(Dual64 x) -> Dual64 { $ret dual_sin(x * x); }, 1.0
    );
    assert_true(abs(dv - 2.0 * cos(1.0)) < 1e-13);

    # int_0^pi sin(x) dx == 2.0
    SolverReport[float64] q <- IntegrateEngine::quad_gk(
        fn(float64 x) -> float64 { $ret sin(x); }, 0.0, 3.141592653589793, QuadRule1D::GK21
    );
    assert_true(abs(q.value - 2.0) < 1e-12);
}
```

