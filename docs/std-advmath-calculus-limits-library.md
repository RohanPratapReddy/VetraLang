# ADVMATH PACKAGE MEMBER: LIMITS, CONTINUITY, DIFFERENTIATION & INTEGRATION ($std::advmath::limits, diff, integrate)

- **NOTE**: Member #2 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::limits`, `$std::advmath::diff`, and `$std::advmath::integrate`.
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
    LimitDirection, ContinuityClass, LimitMethod, LimitReport, AsymptoteReport, LimitsEngine,
    FiniteDiffScheme, FractionalDef, Dual64, HyperDual, RevTape, DiffEngine,
    QuadRule1D, OscWeight, McEngineKind, IntegrateEngine
};
```

