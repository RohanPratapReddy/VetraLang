# ADVMATH PACKAGE MEMBER: DIFFERENTIAL EQUATIONS — ODE, STIFF, DAE, BVP, PDE & SDE ($std::advmath::diff_eq)

- **NOTE**: Member #4 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::diff_eq` (with complete **`scipy.integrate` ODE/IVP/BVP** parity: `solve_ivp`, `OdeSolver`, `RK23`, `RK45`, `DOP853`, `Radau`, `BDF`, `LSODA`, `DenseOutput`, `OdeSolution`, `odeint`, `solve_bvp`), directly powering continuous state-space dynamics in [`state-machines.md`](../../conventions/state-machines.md) and [`$std::signals`](std-signals-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Engine dunders are never used in library code.
- **NOTE (execution model)**: every solver method below is pure-local `COMPUTE` on the calling routine (no parking, no gate). Each *entry point* (`solve_ivp`, `solve_dae_mass_matrix`, `solve_bvp`, `solve_dde`, `solve_sde`, `solve_sde_ensemble`, `solve_mol_*`) additionally has an `*_async` twin that returns `$handle[Result[T, DiffEqError]]`, completes through `$intr`/`$intr_cycle`, and accepts an optional `CancelToken` ([umbrella Section 2.3](std-advanced-math-library.md)). There is no `SYNC-GATE` in this package; the engine-owned gates (atomic `__pipeline__` slot commit, TLB/page-table commit on workspace growth) are reached only indirectly.
- **NOTE (memory)**: workspaces (Jacobians, LU factors, Krylov bases, stage vectors, dense-output segments) live in `$vmem.$tier2_dram` by default; stage vectors for `N <= 4096` states are placed in `$tier0_cache`; FEM/PDE meshes beyond host RAM use `$tier3_cxl` or `$tier1_vram` (GPU assembly). Dense-output history is bounded by `OdeTolerance.max_steps` and can be spilled with `place_async($tier5_storage)` for very long runs.

---

## Table of Contents

1. [IVP, stiff, symplectic, DAE, BVP, PDE, DDE & SDE solver suite](#1-ivp-stiff-symplectic-dae-bvp-pde-dde--sde-solver-suite-stdadvmathdiff_eq)
2. [IMEX Runge–Kutta, stiffness auto-detection, FEM/WENO5 PDEs & formal `$stmac`](#2-imex-rungekutta-stiffness-auto-detection-femweno5-pdes--formal-stmac-specification)
3. [Numerical-method reference: step control, stability, convergence orders](#3-numerical-method-reference-step-control-stability-convergence-orders)
4. [Complete API reference addendum](#4-complete-api-reference-addendum--struct-definitions-error-semantics--benchmarks)
5. [End-to-end worked examples](#5-end-to-end-worked-examples)
6. [Migration table](#6-migration-table-c--c--java--python--rust---vetra)

---

# 1. IVP, STIFF, SYMPLECTIC, DAE, BVP, PDE, DDE & SDE SOLVER SUITE (`$std::advmath::diff_eq`)

| Problem Class | Solver Methods (`OdeMethod` / `PdeMethod`) | Stability & Conservation Properties |
| :--- | :--- | :--- |
| **Non-Stiff Explicit IVP** | `Euler`, `Midpoint`, `Heun`, `RK4`, `BogackiShampine23` (`RK23`), **`DormandPrinceRK45`** (`RK45`), `Tsit5`, `Verner6`, **`DOP853`**, `AdamsBashforthMoulton`, `BulirschStoerGBS` | Dense continuous Hermite output (`t_eval` free), adaptive PI step-size control |
| **Hamiltonian / Symplectic** | **`VelocityVerlet`**, `Yoshida4`, `Yoshida6`, `BlanesMoan6`, `SymplecticEulerPQ`, **`GaussLegendreIRK4`/`6`** | Preserves symplectic 2-form & bounded energy drift over $10^7$+ orbits |
| **Stiff ODEs & Index-1 DAEs** | **Variable-Order `BDF(1..5)`**, **L-Stable `RadauIIA5`**, **`Rodas4`/`Rodas5` (Rosenbrock)**, **`ESDIRK4`**, `LSODA` (Adams/BDF auto-switch) | A-stable / L-stable for eigenvalue stiffness ratios $> 10^{12}$, sparse Newton-Krylov / Auto-Diff Jacobian, Mass-matrix $M\dot{y}=f(t,y)$ DAE |
| **Two-Point & Multipoint `BVP`** | **`Bvp4c` / `Bvp5c` (Lobatto IIIA Collocation)**, **`MultipleShooting`**, **`SturmLiouvilleEigen`** | Automatic mesh adaptation across steep boundary layers + unknown parameters $p$ |
| **Partial Differential Eq. (`PDE`)**| **Method of Lines (`MOL`)** (links PDE grid to `BDF`/`RK45`), **FDM (1D–3D)**, **Galerkin `FEM`**, **Chebyshev/FFT Pseudospectral** | Solves Elliptic (Poisson/Helmholtz), Parabolic (Heat/Diffusion), Hyperbolic (Wave/Advection/Burgers) with WENO/TVD limiters & CFL guards |
| **Delay (`DDE`) & Stochastic (`SDE`)** | `BM23`/`BM32` (constant & state-dependent delays $\tau$), **`EulerMaruyama`**, **`Milstein`**, **`StochasticRK` (`SRK`)** | Strong & weak convergence modes for Itô and Stratonovich Wiener processes |

## 1.1 Unified Differential Equation APIs
```vetra
$enum: OdeMethod : u8 {
    # explicit, non-stiff
    EulerExplicit, MidpointRK2, HeunRK2, RK4Classic, BogackiShampine23, DormandPrinceRK45, DOP853,
    Tsit5, Verner6, AdamsBashforthMoulton, BulirschStoerGBS,
    # symplectic / geometric
    VelocityVerlet, Yoshida4, Yoshida6, BlanesMoan6, SymplecticEulerPQ, GaussLegendreIRK4, GaussLegendreIRK6,
    # implicit / stiff
    BDF1to5, RadauIIA5, ESDIRK4, Rodas4, Rodas5, LSODA
}
$enum: PdeClass        { EllipticPoissonHelmholtz, ParabolicDiffusion, HyperbolicAdvectionWave, MixedNavierBurgers }
$enum: PdeDiscretize   { MethodOfLinesBDF, FiniteDiffCentral, FiniteDiffWENO5, GalerkinFemP1P2, SpectralChebyshevFFT }
$enum: PdeBoundary     { Dirichlet, Neumann, Robin, Periodic, Outflow }
$enum: SdeFormulation  { Ito, Stratonovich }
$enum: SdeScheme       { EulerMaruyama, Milstein, StochasticHeun, SRA1, SRI1, DriftImplicitTheta }
$enum: SdeNoiseKind    { Diagonal, Commutative, General, Additive }

$struct: ZeroCrossingEvent {
    $string name;
    Fn[float64(float64, &$arr[float64])] event_fn; # Root g(t, y) == 0 located accurately via BrentQ on the dense-output interpolant (no extra rhs evaluations)
    i32 direction;                          # -1 falling, 0 either, +1 rising
    bool is_terminal;
    u32 count;                              # terminate after the count-th crossing (scipy: terminal as an integer); 1 by default
}

$struct: OdeResult {
    $arr[float64] t;                        # accepted step times (or exactly t_eval when given)
    $arr[$arr[float64]] y;                  # y[i] = state at t[i]  (time-major; scipy.integrate.solve_ivp stores y[component][i], the transpose)
    $arr[$arr[float64]] event_t;            # event_t[k] = times at which event k fired
    $arr[$arr[$arr[float64]]] event_y;      # event_y[k][j] = state at event_t[k][j]
    Option[OdeSolution] sol;                # present when dense_output = true
    ConvergenceStatus status;
    bool success;                           # status == Converged (reached t_end) or a terminal event fired
    $string message;
    u64 nfev; u64 njev; u64 nlu;
    $fn:"eval_dense"(float64 t_query) -> Result[$arr[float64], DiffEqError];
}

$struct: BvpResult {
    $arr[float64] x_mesh;
    $arr[$arr[float64]] y_sol;              # y_sol[i] = state at x_mesh[i]
    $arr[float64] unknown_params;
    $arr[float64] rms_residuals;            # per-interval relative collocation residual (Lobatto IIIA)
    Option[OdeSolution] sol;                # C1-continuous cubic spline interpolant
    float64 max_residual;
    u32 niter;                              # Newton iterations of the final mesh
    ConvergenceStatus status;
    bool converged;
}

$cls: "OdeSolver" {
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0, OdeMethod method <- OdeMethod::DormandPrinceRK45, OdeTolerance tol <- default, $arr[ZeroCrossingEvent] events <- [], Option[&$arr[float64]] t_eval <- None, bool dense_output <- false, JacobianSpec jac <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_ivp_async"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0, OdeMethod method <- OdeMethod::DormandPrinceRK45, OdeTolerance tol <- default, $arr[ZeroCrossingEvent] events <- [], Option[CancelToken] cancel <- None) -> $handle[Result[OdeResult, DiffEqError]];
    $mtd: "solve_dae_mass_matrix"(Mat[float64] mass_M, Fn[$arr[float64](float64, &$arr[float64])] f_dae, Arr[float64:2] t_span, &$arr[float64] y0, &$arr[float64] yp0, OdeTolerance tol <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "consistent_initial_conditions"(Mat[float64] mass_M, Fn[$arr[float64](float64, &$arr[float64])] f_dae, float64 t0, &$arr[float64] y_guess) -> Result[($arr[float64] y0, $arr[float64] yp0), DiffEqError];
    $mtd: "solve_symplectic_hamiltonian"(Fn[$arr[float64](&$arr[float64])] grad_T_p, Fn[$arr[float64](&$arr[float64])] grad_V_q, &$arr[float64] q0, &$arr[float64] p0, Arr[float64:2] t_span, float64 dt, OdeMethod method <- OdeMethod::Yoshida4) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_bvp"(Fn[$arr[float64](float64, &$arr[float64])] ode_rhs, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc_residual, &$arr[float64] x_init, &$arr[$arr[float64]] y_guess, OdeTolerance tol <- default, BvpOptions opts <- default) -> Result[BvpResult, DiffEqError];
    $mtd: "solve_sturm_liouville"(Fn[float64(float64)] p_x, Fn[float64(float64)] q_x, Fn[float64(float64)] w_x, float64 a, float64 b, u32 num_modes) -> Result[($arr[float64] eigenvalues, $arr[$arr[float64]] eigenfunctions), DiffEqError];
    $mtd: "solve_dde"(Fn[$arr[float64](float64, &$arr[float64], &$arr[$arr[float64]])] f_delay, &$arr[float64] lags, Fn[$arr[float64](float64)] history_phi, Arr[float64:2] t_span, OdeTolerance tol <- default) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_sde"(Fn[$arr[float64](float64, &$arr[float64])] drift_f, Fn[Mat[float64](float64, &$arr[float64])] diffusion_g, Arr[float64:2] t_span, &$arr[float64] y0, float64 dt, SdeFormulation form <- SdeFormulation::Ito, u64 seed <- 0u, SdeScheme scheme <- SdeScheme::EulerMaruyama) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_sde_ensemble"(Fn[$arr[float64](float64, &$arr[float64])] drift_f, Fn[Mat[float64](float64, &$arr[float64])] diffusion_g, Arr[float64:2] t_span, &$arr[float64] y0, float64 dt, u32 paths, u64 seed <- 0u, SdeScheme scheme <- SdeScheme::Milstein) -> $handle[Result[SdeEnsemble, DiffEqError]];
}

$cls: "PdeSolver" {
    $mtd: "solve_poisson_2d"(Fn[float64(float64, float64)] rhs_source_f, Arr[float64:2] domain_x, Arr[float64:2] domain_y, u32 nx, u32 ny, PdeDiscretize disc <- PdeDiscretize::SpectralChebyshevFFT) -> Result[Mat[float64], DiffEqError];
    $mtd: "solve_helmholtz_2d"(Fn[float64(float64, float64)] rhs_source_f, float64 k_squared, Arr[float64:2] domain_x, Arr[float64:2] domain_y, u32 nx, u32 ny) -> Result[Mat[float64], DiffEqError];
    $mtd: "solve_mol_parabolic_hyperbolic"(PdeClass pde_type, Fn[$arr[float64](float64, &$arr[float64], &$arr[float64], &$arr[float64])] pde_flux, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, PdeBoundary bc_left <- PdeBoundary::Dirichlet, PdeBoundary bc_right <- PdeBoundary::Dirichlet) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_heat_1d"(float64 diffusivity_nu, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, float64 theta <- 0.5) -> Result[OdeResult, DiffEqError];   # theta = 0 explicit, 0.5 Crank-Nicolson, 1 implicit
    $mtd: "solve_advection_weno5"(float64 speed_c, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, PdeBoundary bc <- PdeBoundary::Periodic) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_burgers_1d"(float64 viscosity_nu, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span) -> Result[OdeResult, DiffEqError];
    $mtd: "solve_wave_1d"(float64 speed_c, &$arr[float64] x_grid, &$arr[float64] u0, &$arr[float64] v0, Arr[float64:2] t_span) -> Result[OdeResult, DiffEqError];
    $mtd: "fem_poisson"(&FemMesh2D mesh, Fn[float64(float64, float64)] source_f, FemOrder order <- FemOrder::P1) -> Result[$arr[float64], DiffEqError];
    $mtd: "compute_cfl_limit"(float64 max_wave_speed_c, float64 diffusivity_nu, float64 dx, float64 safety <- 0.8) -> float64;
}

$export: {
    OdeMethod, PdeClass, PdeDiscretize, PdeBoundary, SdeFormulation, SdeScheme, SdeNoiseKind,
    ZeroCrossingEvent, OdeResult, BvpResult, OdeSolver, DenseOutput, OdeSolution, SciPyIntegrateOdeParity,
    OdeStepper, OdeTolerance, JacobianSpec, BvpOptions, SdeEnsemble, BrownianPath,
    PdeSolver, FemOrder, ButcherTableau, StiffnessDetector, ImexRungeKuttaSpec, LSODAOptions,
    FemMesh2D, DiffEqError, $state_ode_ivp_uninitialized, $state_ode_explicit_rk_stepping,
    $state_ode_stiff_bdf_newton, $state_ode_event_root_locating, $state_ode_bvp_collocation_relax, $state_ode_trajectory_converged,
    $state_ode_step_underflow_or_blowup, DifferentialEquationStateMachine, execute_stiff_imex_pde_pipeline
};

# Complete scipy.integrate IVP/BVP Wrapper Parity:
$trait: DenseOutput { $fn:"eval"(float64 t) -> $arr[float64]; }
$cls: ($name <- "OdeSolution") {
    $attr: t_min: float64; $attr: t_max: float64;
    $mtd: "eval"(float64 t) -> $arr[float64];            # t outside [t_min, t_max] extrapolates the last segment (flagged in debug builds)
    $mtd: "eval_many"(&$arr[float64] ts) -> $arr[$arr[float64]];   # vectorised, SIME over ts
    $mtd: "derivative"(float64 t) -> $arr[float64];      # analytic derivative of the interpolant
}
$cls: "SciPyIntegrateOdeParity" {
    # Stepper classes: RK23, RK45, DOP853, Radau, BDF, LSODA
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] fun, (float64, float64) t_span, &$arr[float64] y0, str method <- "RK45", bool dense_output <- false) -> Result[OdeResult, DiffEqError];
    $mtd: "odeint"(Fn[$arr[float64](&$arr[float64], float64)] func, &$arr[float64] y0, &$arr[float64] t) -> Result[Mat[float64], DiffEqError];   # LSODA-based, (y, t) argument order as scipy.integrate.odeint
    $mtd: "solve_bvp"(Fn[$arr[float64](&$arr[float64], &$arr[float64])] fun, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc, &$arr[float64] x, &Mat[float64] y) -> Result[BvpResult, DiffEqError];
}
```

## 1.2 Stepper-level API (`scipy.integrate.OdeSolver` class parity)

`OdeStepper` exposes one-step-at-a-time integration to callers that need custom control flow (co-simulation, interactive plotting, hybrid systems with discrete resets). The high-level `solve_ivp` is a loop over `step()` plus event location and dense-output bookkeeping.

```vetra
$trait: OdeStepper {
    $fn:"t"() -> float64;
    $fn:"y"() -> &$arr[float64];
    $fn:"step_size"() -> float64;                       # h of the last accepted step
    $fn:"direction"() -> i32;                           # +1 forward, -1 backward
    $fn:"step"() -> Result[ConvergenceStatus, DiffEqError];   # one accepted step; Err on rejection loop failure
    $fn:"dense_output"() -> Result[OdeSolution, DiffEqError]; # interpolant over the last accepted step only
    $fn:"nfev"() -> u64;
}
$struct: JacobianSpec {
    JacobianSource source <- JacobianSource::ForwardAD;           # umbrella Section 2.4
    Option[$arr[(u32, u32)]] sparsity <- None;                    # (row, col) nonzero pattern -> SparseColored, sparse LU / GMRES
    Option[(u32, u32)] band <- None;                              # (lband, uband) -> banded LU (LSODA/BDF legacy `ml/mu`)
    u32 refresh_every <- 20u;                                     # Jacobian age limit in steps (reused LU factors in between)
}
$struct: BvpOptions {
    u32 max_nodes <- 1000u;
    u32 max_newton_iters <- 10u;
    Option[Fn[$arr[float64](float64, &$arr[float64], &$arr[float64])]] singular_term_S <- None;  # y' = f + S y / (x - a) at the singular endpoint
    Option[&$arr[float64]] params_p0 <- None;                     # initial guess of unknown parameters p
    $arr[Fn[Mat[float64](float64, &$arr[float64])]] analytic_jac <- [];   # df/dy, optional
}
```

---

# 2. IMEX RUNGE–KUTTA, STIFFNESS AUTO-DETECTION, FEM/WENO5 PDEs & FORMAL `$stmac` SPECIFICATION

## 2.1 Implicit–Explicit (`IMEX`) Additive Runge–Kutta & Automatic Stiffness Switching
- **Automatic Non-Stiff $\leftrightarrow$ Stiff Switching (`StiffnessDetector`)**: Monitors the dominant Lipschitz spectral radius estimate $\|\partial f/\partial y\|$ during `DormandPrinceRK45` integration; if stiffness is detected over 15 consecutive steps, seamlessly switches to L-stable **`RadauIIA5`** or **`BDF(1..5)`** without losing dense Hermite output continuity. The stiffness test is Shampine's: `h * rho(J) > spectral_radius_limit` where `rho(J)` is estimated cheaply from the difference of the last two stage derivatives, `|k7 - k6| / |y7 - y6|` (power-iteration style, no Jacobian formed).
- **IMEX (Implicit–Explicit) Splitting (`ImexRungeKuttaSpec`)**: Integrates $\dot{y} = f_{\text{nonstiff}}(t, y) + g_{\text{stiff}}(t, y)$ by treating advection/nonlinear terms explicitly (5th-order WENO) and stiff diffusion/reaction terms implicitly (L-stable ESDIRK). Built-in pairs: `ARK3(2)4L[2]SA` (Kennedy–Carpenter, 3rd order, 4 stages), `ARK4(3)6L[2]SA` (4th order, 6 stages), `IMEX-SSP3(4,3,3)` (strong-stability-preserving, for hyperbolic limiters). Order conditions couple both tableaux (coupling conditions up to order `p`), so the two `ButcherTableau` values in `ImexRungeKuttaSpec` must be a matched pair; unmatched pairs reduce the order to 1 and are rejected by `ImexRungeKuttaSpec::validate()` with `ERR_DIFF_EQ_UNSUPPORTED_METHOD`.

```vetra
@error_band("E12100..E12119")
$enum: DiffEqError : u16 {
    ERR_DIFF_EQ_STEP_SIZE_UNDERFLOW_MIN_H          = 12100,   # legacy StepSizeUnderflowMinH
    ERR_DIFF_EQ_STIFF_NEWTON_DIVERGENCE            = 12101,   # legacy StiffNewtonDivergence
    ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE              = 12102,   # legacy DaeIndexExceedsOne
    ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY         = 12103,   # legacy CflHyperbolicInstability
    ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN   = 12104,   # legacy BoundaryValueSingularJacobian
    ERR_DIFF_EQ_INVALID_SPAN_OR_TOLERANCE          = 12105,   # t_span non-finite, atol/rtol invalid
    ERR_DIFF_EQ_NONFINITE_RHS                      = 12106,   # rhs returned NaN/inf and h could not be reduced
    ERR_DIFF_EQ_BVP_MESH_EXHAUSTED                 = 12107,   # BvpOptions.max_nodes reached without meeting tol
    ERR_DIFF_EQ_INCONSISTENT_INITIAL_CONDITIONS    = 12108,   # DAE y0/yp0 violate the algebraic constraints
    ERR_DIFF_EQ_EVENT_ROOT_FAILED                  = 12109,   # event bracket found but BrentQ did not converge
    ERR_DIFF_EQ_DELAY_NONPOSITIVE                  = 12110,   # DDE lag <= 0 (use ODE) or history undefined
    ERR_DIFF_EQ_DIM_MISMATCH                       = 12111,   # y0/mass/jac/sparsity dimensions disagree
    ERR_DIFF_EQ_UNSUPPORTED_METHOD                 = 12112,   # method not valid for the problem class (e.g. symplectic on non-separable H)
    ERR_DIFF_EQ_SDE_NOISE_DIM                      = 12113,   # diffusion matrix shape incompatible with noise kind
    ERR_DIFF_EQ_SPARSE_JACOBIAN_PATTERN            = 12114,   # sparsity pattern missing a true nonzero (detected by probe)
    ERR_DIFF_EQ_CANCELLED                          = 12115    # CancelToken fired in an *_async solve
}

$struct: ButcherTableau {
    u32 stages_s;
    u32 order_p;
    u32 embedded_order_p_hat;
    Mat[float64] a_matrix;
    Vec[float64] b_weights;
    Vec[float64] b_hat_embedded;
    Vec[float64] c_nodes;
    bool is_fsal;
    bool is_l_stable;
}

$struct: $state_ode_ivp_uninitialized {
    u64 solver_id;
}

$struct: $state_ode_explicit_rk_stepping {
    float64 t_current;
    float64 dt_step;
    float64 local_error_ratio;
    u32 stiffness_counter;
}

$struct: $state_ode_stiff_bdf_newton {
    u32 bdf_order_k;
    u32 newton_iters;
    float64 lu_jacobian_age;
}

$struct: $state_ode_event_root_locating {
    u32 triggered_event_idx;
    float64 bracket_a_t;
    float64 bracket_b_t;
}

$struct: $state_ode_bvp_collocation_relax {
    u32 mesh_intervals;
    float64 max_collocation_defect;
}

$struct: $state_ode_trajectory_converged {
    u64 accepted_steps;
    u64 rejected_steps;
    float64 final_t;
}

$struct: $state_ode_step_underflow_or_blowup {
    DiffEqError error_code;
    float64 failed_t;
}

# Edge-list form (Form E, state-machines.md Section 1.6.1). Event names are payload-free signals raised by the solver loop itself.
$stmac: ($name <- "DifferentialEquationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_ode_ivp_uninitialized,
        $struct:$state_ode_explicit_rk_stepping,
        $struct:$state_ode_stiff_bdf_newton,
        $struct:$state_ode_event_root_locating,
        $struct:$state_ode_bvp_collocation_relax,
        $struct:$state_ode_trajectory_converged,
        $struct:$state_ode_step_underflow_or_blowup
    ];
    $init: $struct:$state_ode_ivp_uninitialized;

    $transition: (from: $state_ode_ivp_uninitialized,      to: $state_ode_explicit_rk_stepping,    on: initialize_rk45_or_dop853_fsal);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_stiff_bdf_newton,        on: spectral_stiffness_threshold_exceeded);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_event_root_locating,     on: zero_crossing_sign_change_detected);
    $transition: (from: $state_ode_event_root_locating,    to: $state_ode_explicit_rk_stepping,    on: refine_event_time_via_hermite_brentq);
    $transition: (from: $state_ode_stiff_bdf_newton,       to: $state_ode_step_underflow_or_blowup, on: step_size_below_machine_eps_or_nan);
    $transition: (from: $state_ode_stiff_bdf_newton,       to: $state_ode_trajectory_converged,    on: reach_t_end_or_terminal_event);
    $transition: (from: $state_ode_explicit_rk_stepping,   to: $state_ode_trajectory_converged,    on: reach_t_end_horizon);
    $transition: (from: $state_ode_ivp_uninitialized,      to: $state_ode_bvp_collocation_relax,   on: initialize_lobatto_iiia_bvp_mesh);
    $transition: (from: $state_ode_bvp_collocation_relax,  to: $state_ode_trajectory_converged,    on: collocation_defect_below_tolerance);
    $transition: (from: $state_ode_bvp_collocation_relax,  to: $state_ode_step_underflow_or_blowup, on: mesh_exhausted_or_singular_jacobian);
}

# Terminal states: $state_ode_trajectory_converged, $state_ode_step_underflow_or_blowup (no outgoing edge; `restart` re-enters $init).
$fn: "execute_stiff_imex_pde_pipeline"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0) -> Result[OdeResult, DiffEqError] {
    # `$mem` block places the stage buffers; N <= 4096 states stay in $tier0_cache, larger meshes spill to $tier2_dram / $tier1_vram.
    $pl: ($name <- "imex_weno5_radau"; $threading <- SISE) {
        $mem: {$size: "64 KB";};
        $stage: 1 <- $fn:"evaluate_explicit_weno5_advection"(){
            # Compute 5th-order WENO hyperbolic flux reconstruction
        };
        $stage: 2 <- $fn:"solve_implicit_radau_diffusion"(){
            # Factor sparse (M - h*gamma*J) and back-substitute stage increments
        };
    }
    $ret OdeSolver::solve_ivp(rhs_f, t_span, y0, OdeMethod::RadauIIA5, OdeTolerance::default(), []);
}
```

> **Note on the original two-stage pipeline**: the `$pl` above only declares the staging/placement structure; the numerical work of both stages is performed by the registered solver (`ImexRungeKuttaSpec` + `PdeSolver`) when a spec is attached. `execute_stiff_imex_pde_pipeline` is the zero-configuration fallback that runs `RadauIIA5` over the whole right-hand side.

## 2.2 Finite-difference, WENO5, spectral and FEM spatial discretisations

| Discretisation | Formula / basis | Order | Where used | Limiter / guard |
| :--- | :--- | :-: | :--- | :--- |
| Central FD 2nd derivative | `(u_{i+1} - 2u_i + u_{i-1}) / dx^2` | 2 | diffusion, Poisson | none; non-uniform grids use the 3-point variable stencil |
| Central FD 4th/6th order | 5- / 7-point stencils (`-1/12, 4/3, -5/2, 4/3, -1/12`) | 4 / 6 | smooth wave problems | boundary closures via one-sided stencils |
| Upwind FD advection | `(u_i - u_{i-1})/dx` for `c > 0` | 1 | diagnostics only | stable for `c dt/dx <= 1` |
| **WENO5-JS** | three 3rd-order candidate stencils with smoothness indicators `beta_k`, nonlinear weights `w_k = alpha_k / sum(alpha)`, `alpha_k = d_k / (eps + beta_k)^2`, `eps = 1e-6`, ideal weights `d = (1/10, 6/10, 3/10)` | 5 (smooth), 3 near shocks | hyperbolic fluxes, Burgers, advection | Lax–Friedrichs flux splitting; time integration by SSP-RK3 (`strong-stability-preserving`) |
| Chebyshev collocation | nodes `x_j = cos(j*pi/N)`, differentiation matrix `D_N` | spectral (`O(exp(-cN))`) | smooth elliptic problems | dealiasing 2/3 rule for nonlinear terms |
| Fourier pseudospectral | FFT derivative `ik u_hat` | spectral | periodic domains | 2/3 dealiasing |
| Galerkin FEM P1 | hat functions on triangles, stiffness `K_ij = int grad(phi_i)·grad(phi_j)`, mass `M_ij` | 2 (`L2`), 1 (`H1`) | irregular domains | element quality check (min angle) |
| Galerkin FEM P2 | quadratic Lagrange (6-node triangle) | 3 (`L2`), 2 (`H1`) | smoother solutions | same |

**CFL / stability constants** used by `compute_cfl_limit(c, nu, dx, safety)` (returns the maximal explicit `dt`): advection `dt <= dx / |c|`; explicit diffusion in `d` dimensions `dt <= dx^2 / (2 d nu)`; the combined limit is the *minimum*, multiplied by `safety` (default `0.8`). With `c = 0` or `nu = 0` the corresponding term is dropped (not `inf` arithmetic). WENO5 + SSP-RK3 has CFL number `1.0`; RK4 central-FD wave `~2.8/2 = 1.4` (`dt <= 1.4 dx / c`). Violating the limit with an explicit method raises `ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY` when the growth monitor (`||u||` doubling in 10 steps) trips; implicit methods ignore it.

## 2.3 Boundary conditions

| `PdeBoundary` | Imposed | Implementation |
| :--- | :--- | :--- |
| `Dirichlet` | `u(boundary) = g` | eliminate DOF (FEM: lifting, row replacement with symmetric elimination) / overwrite ghost value |
| `Neumann` | `du/dn = g` | one-sided stencil or ghost point `u_{-1} = u_1 - 2 dx g`; FEM natural BC (boundary integral) |
| `Robin` | `a u + b du/dn = g` | combination of the above; reduces to Neumann for `a = 0` |
| `Periodic` | `u(0) = u(L)` | wrap-around indexing (cyclic stencil) or Fourier basis |
| `Outflow` | zero-gradient extrapolation | for hyperbolic problems; ghost = last interior value |

---

# 3. NUMERICAL-METHOD REFERENCE: STEP CONTROL, STABILITY, CONVERGENCE ORDERS

## 3.1 Method table

| `OdeMethod` | Order (embedded) | Stages (FSAL) | Dense-output order | Stability / class | Notes |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `EulerExplicit` | 1 | 1 | 1 (linear) | real-axis limit `-2` | fixed step only |
| `MidpointRK2` / `HeunRK2` | 2 | 2 | 2 | `-2` | fixed step |
| `RK4Classic` | 4 | 4 | 3 (Hermite) | `-2.785` | fixed step |
| `BogackiShampine23` (`RK23`) | 3 (2) | 4 (FSAL) | 3 | `-2.5` | low accuracy, cheap; scipy default for `rtol ~ 1e-3` |
| `DormandPrinceRK45` (`RK45`) | 5 (4) | 7 (FSAL, 6 effective) | 4 (Shampine) | `-3.3066` | **default** non-stiff |
| `Tsit5` | 5 (4) | 7 (FSAL) | 4 | `-3.5` | smaller error constants than DP5 |
| `Verner6` | 6 (5) | 9 | 6 | | high-accuracy non-stiff |
| `DOP853` | 8 (5,3) | 12 (+4 for dense) | 7 | `-6.1` | `rtol <= 1e-8` smooth problems |
| `AdamsBashforthMoulton` | variable 1..12 | 1 `f` eval / step (PECE) | 1..k | non-stiff, multistep | cheap per step, bad for frequent events |
| `BulirschStoerGBS` | extrapolation 2..18 | variable | Hermite | non-stiff, very high accuracy | `rtol <= 1e-12` |
| `VelocityVerlet` | 2 | 1 `grad_V` per step (FSAL) | 2 | symplectic, time-reversible | requires separable `H = T(p) + V(q)` |
| `Yoshida4` | 4 | 3 force evals (composition of 3 Verlet steps) | 4 | symplectic | coefficients below |
| `Yoshida6` / `BlanesMoan6` | 6 | 7 / 6 | 6 | symplectic | `BlanesMoan6` has the smallest error constant |
| `SymplecticEulerPQ` | 1 | 1 | 1 | symplectic | cheap, bounded energy drift only to `O(h)` |
| `GaussLegendreIRK4` / `6` | 4 / 6 | 2 / 3 (implicit) | 4 / 6 | A-stable, symplectic, `|R(∞)| = 1` (not L-stable) | any Hamiltonian (non-separable too) |
| `BDF1to5` | 1..5 variable (NDF) | multistep | 3rd-order quasi-constant interpolant | A-stable only for orders 1, 2; `A(alpha)`: order 3 `86.03 deg`, 4 `73.35 deg`, 5 `51.84 deg` | stiff default for large sparse `N` |
| `RadauIIA5` | 5 | 3 (implicit, stiffly accurate) | 3 (collocation polynomial) | A- and **L-stable** | stiff default for `rtol <= 1e-6`, small/medium `N`; handles index-1 DAE |
| `ESDIRK4` | 4 (3) | 6 | 3 | L-stable, first stage explicit | IMEX base |
| `Rodas4` / `Rodas5` | 4 (3) / 5 (4) | 6 / 8 (linearly implicit) | 3 / 4 | L-stable Rosenbrock; no Newton iteration | cheap when `J` is cheap; DAE index-1 |
| `LSODA` | Adams 1..12 / BDF 1..5, auto | variable | order-dependent | non-stiff -> stiff auto-switching | `odeint` backend, `LSODAOptions` |

Yoshida 4th-order composition: with `w1 = 1/(2 - 2^(1/3))`, `w0 = -2^(1/3)/(2 - 2^(1/3))`, the step is `S(w1 h) o S(w0 h) o S(w1 h)` where `S` is one Verlet step; equivalently drift/kick coefficients `c1 = c4 = w1/2`, `c2 = c3 = (w0 + w1)/2`, `d1 = d3 = w1`, `d2 = w0`. The negative sub-step (`w0 < 0`) is intrinsic to compositions beyond order 2.

## 3.2 Step-size control

Adaptive explicit steppers use the error estimate `err = ||(y_hi - y_lo) / (atol + rtol * max(|y_n|, |y_{n+1}|))||_rms` (`WeightedRms`). A step is accepted iff `err <= 1`. The next step uses the **PI controller** (Gustafsson/Söderlind):

`h_new = h * clamp( safety * err^(-alpha) * err_prev^(beta),  min_factor,  max_factor )`

with `alpha = 0.7 / (q + 1)`, `beta = 0.4 / (q + 1)` (`q` = lower order of the pair), `safety = 0.9`, `min_factor = 0.2`, `max_factor = 10`; after a rejection `max_factor` is forced to `1` and `err_prev` is not updated. The first step (`first_step = 0`) uses the Hairer–Nørsett–Wanner estimator: `d0 = ||y0||`, `d1 = ||f(t0, y0)||`, `h0 = d0, d1 < 1e-5 ? 1e-6 : 0.01 d0/d1`; take an explicit Euler step of size `h0`, `d2 = ||f(t0 + h0, y1) - f(t0, y0)|| / h0`; `h1 = (0.01 / max(d1, d2))^(1/(q+1))` (or `max(1e-6, h0 * 1e-3)` when both are tiny); `h = min(100 h0, h1)`. Implicit methods (`Radau`, `BDF`) additionally bound the step growth by Newton convergence (`max_factor = 1.2` if more than 3 Newton iterations were needed).

**Stiffness-ratio guidance**: explicit methods are limited by `h <= C_stab / rho(J)` (see the "real-axis limit" column); when the estimated number of steps `t_span / h_stab` exceeds `1e5` with `rho(J) * |t_span| > 1e3`, `solve_ivp` returns `StiffFallbackTriggered` and switches (if `StiffnessDetector.allow_switch_back` is false it never returns).

## 3.3 Newton and linear algebra inside implicit steps

- **Simplified Newton**: the Jacobian `J` and the LU factors of `(I - h gamma J)` (BDF) or the 3-stage real/complex-pair factorisation of `RadauIIA5` (one `N x N` real LU and one `N x N` complex LU per Jacobian refresh) are reused across steps until the Newton contraction factor exceeds `0.8` or the step size changes by more than a factor `[0.8, 1.2]` outside the reuse window. Newton tolerance for `RadauIIA5`: `max(10 * eps / rtol, min(0.03, sqrt(rtol)))`; maximal 7 iterations; divergence is declared when the iteration norm increases by more than `1/(1-theta_max)`.
- **Linear solver choice** (automatic by `JacobianSpec`): dense LU `O(N^3)` for `N <= 500`; banded LU `O(N (lband + uband)^2)` when `band` is set; sparse LU (multifrontal) with `sparsity`; matrix-free **Newton–Krylov (GMRES(30) + ILU(0))** when `N > 5000` and only `J*v` products are available (computed by the AD directional derivative `JacobianSource::ForwardAD`, one `f` cost per matvec).
- **DAE index 1**: `M y' = f(t, y)` with singular `M` is handled by `RadauIIA5`, `Rodas4/5` and `BDF`; index detection uses the rank of the `(M - h gamma J)` pencil. Index `>= 2` (pendulum in Cartesian coordinates with the position constraint) is rejected with `ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE`; reduce the index by differentiating the constraint (Baumgarte stabilisation or a projection step are the standard remedies) before calling.

## 3.4 Event location

For each accepted step `[t_n, t_{n+1}]` the sign of every `event_fn(t, y)` is compared at the endpoints; on a sign change in the requested `direction` the solver finds the root with `BrentQ` on the **dense-output interpolant** (so no additional `rhs` evaluation is needed), to a time tolerance of `4 eps * max(|t|, 1)`. Several events in one step are ordered by `t`. A `is_terminal` event truncates `OdeResult` at the event point and sets `success`. Grazing contacts (`g` touching zero without a sign change) are not detected (same limitation as `scipy.integrate.solve_ivp`); use a smaller `max_step` or an event on `g'`.

## 3.5 BVP collocation (`solve_bvp`) algorithm

The default is the 4th-order **Lobatto IIIA** 3-point collocation (the algorithm of MATLAB `bvp4c` / `scipy.integrate.solve_bvp`) on a mesh `x_0 < ... < x_m`, giving a C1 cubic-spline solution. The nonlinear collocation system (size `n(m+1) + k`, `k` unknown parameters) is solved by a damped Newton method with a sparse (block-bordered) Jacobian. The residual-control rule is the relative collocation residual `r_i = ||y' - f(x, y)|| / (1 + ||f||)` in `L2` over each interval. **Mesh refinement**: an interval with `tol < r_i <= 100 tol` gets **one** new node, with `r_i > 100 tol` gets **two** nodes (trisection); the iteration stops when all `r_i <= tol` (`Converged`), or `m` would exceed `max_nodes` (`ERR_DIFF_EQ_BVP_MESH_EXHAUSTED`, status `BudgetExhausted`), or the Jacobian is singular (`ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN`). Singular terms `y' = S y / x + f` at `x = a` use `singular_term_S`. `Bvp5c` uses 5th-order Lobatto with the same refinement. `MultipleShooting` integrates IVPs on `K` sub-intervals (each with `RadauIIA5` or `DOP853`) and solves the matching conditions with `PowellHybridTrustRegion` ([roots-optimize Section 1](std-advmath-roots-optimize-library.md)); it is the fallback for problems whose collocation Newton does not converge from the given `y_guess`. Continuation in a parameter (`lambda`) uses `RootFinderND::track_homotopy`.

## 3.6 Sturm–Liouville eigenproblems

For `-(p y')' + q y = lambda w y` on `[a, b]` with separated boundary conditions, `solve_sturm_liouville` (a) discretises with Chebyshev collocation (`N = 64` to `256`), producing a generalised matrix eigenproblem solved by `QZ`; (b) refines the lowest `num_modes` eigenvalues by shooting with Prüfer variables (the number of zeros of the eigenfunction identifies the mode index, guaranteeing none is skipped); eigenvalues are returned ascending, `lambda_0 < lambda_1 < ...`, eigenfunctions are normalised in the `w`-weighted `L2` norm. Asymptotics (`lambda_n ~ (n pi / integral sqrt(w/p) dx)^2`) are used as a consistency check, failing with `ERR_DIFF_EQ_UNSUPPORTED_METHOD` for singular endpoint problems (use the Legendre/Bessel special-case helpers in [`std-advmath-series-approx-library.md`](std-advmath-series-approx-library.md)).

## 3.7 Delay differential equations

`solve_dde` uses the **method of steps**: on each lag interval the DDE reduces to an ODE with the previously computed dense output providing `y(t - tau_j)`. Requirements and rules: every lag must be `> 0` (`ERR_DIFF_EQ_DELAY_NONPOSITIVE` otherwise); a **discontinuity tree** is propagated (a derivative jump at `t0` reappears at `t0 + tau_j`, `t0 + 2 tau_j`, ... with the order increasing by one at each level), and the integrator is forced to place a mesh point on every tracked breaking point up to order `p + 1`, otherwise the local-error estimate is polluted and the step size collapses. Vanishing delays (`tau(t, y) -> 0`, neutral or state-dependent) are detected and reported through `StepSizeUnderflow`. History is the callable `history_phi(t)` for `t <= t_span[0]`.

## 3.8 Stochastic differential equations

`dX = a(t, X) dt + B(t, X) dW`. Convergence (`h` = step, strong = `E|X_T - X_h|` order, weak = error in `E[phi(X_T)]`):

| `SdeScheme` | Strong order | Weak order | Noise kinds supported | Extra cost / needs |
| :--- | :-: | :-: | :--- | :--- |
| `EulerMaruyama` | 0.5 | 1.0 | all | one `a`, one `B` per step |
| `Milstein` | 1.0 | 1.0 | `Diagonal`, `Additive`, `Commutative` (no Lévy area) | needs `dB/dX` (AD via `Dual64`) |
| `StochasticHeun` | 1.0 (Stratonovich, additive: 1.0) | 1.0 | Stratonovich form | predictor-corrector, 2 `a`,`B` evals |
| `SRA1` | 1.5 (additive noise) | 2.0 | `Additive` | Rößler stochastic RK |
| `SRI1` | 1.0 (general), 1.5 (commutative) | 2.0 | `Diagonal`, `Commutative` | Rößler stochastic RK |
| `DriftImplicitTheta` | 0.5 | 1.0 | stiff drift | Newton solve of the drift term per step |

**Itô vs Stratonovich**: `solve_sde(form <- Stratonovich)` converts to Itô internally by the drift correction `a_Ito_i = a_i + 0.5 * sum_{j,k} B_{kj} dB_{ij}/dX_k`, so `Ito` and `Stratonovich` runs of the same drift/diffusion pair differ by exactly that term. **Reproducible Brownian paths**: `BrownianPath::new(seed, dim)` is a *Virtual Brownian Tree* (Lévy bisection with a counter-based `Philox4x32_10` generator keyed by interval), so `W(t)` is a deterministic function of `(seed, t)` independent of the step sequence; it allows adaptive and rejected steps without re-drawing noise (required for consistent strong convergence) and bit-identical ensembles across CPU/GPU. `solve_sde_ensemble` evaluates `paths` independent paths on the `$worker_pool` (path `i` uses stream `(seed, i)`), returns `SdeEnsemble { mean, variance, sample_paths }` and supports antithetic pairing. Noise dimension mismatch -> `ERR_DIFF_EQ_SDE_NOISE_DIM`.

---

# 4. COMPLETE API REFERENCE ADDENDUM — STRUCT DEFINITIONS, ERROR SEMANTICS & BENCHMARKS

## 4.1 Referenced Structs & Solver Configuration (`OdeTolerance`, `StiffnessDetector`, `ImexRungeKuttaSpec`, `FemMesh2D`)

`OdeTolerance` replaces the diffeq-local `SolverTolerance` of earlier drafts: the package-wide `SolverTolerance` (`abs_tol`, `rel_tol`, `max_iters`, ...) is defined in the umbrella file ([Section 2](std-advanced-math-library.md)) and the two field sets are not compatible. `OdeTolerance::from(&SolverTolerance)` maps `abs_tol -> atol`, `rel_tol -> rtol`, `max_evals / 8 -> max_steps`.

```vetra
$struct: OdeTolerance {
    float64 rtol;                  # Relative tolerance (default: 1e-6)
    float64 atol;                  # Absolute tolerance (default: 1e-9)
    float64 first_step;            # 0.0 = automatic Hairer-Norsett-Wanner initial step estimator
    float64 max_step;              # inf = unbounded
    float64 min_step;              # default: 16.0 * machine_eps
    u64 max_steps;                 # hard step budget (default: 1_000_000)
    $arr[float64] atol_vec;        # optional per-component atol (empty = scalar atol)
    Reproducibility repro;         # umbrella Section 2; default BitExact
    $mtd: "default"() -> OdeTolerance;
    $mtd: "from"(&SolverTolerance t) -> OdeTolerance;
    $mtd: "validate"() -> Result[$void, DiffEqError];   # rtol >= 4 eps (clamped), atol >= 0, max_step >= min_step
}

$struct: StiffnessDetector {
    float64 spectral_radius_limit; # Hairer dominant-eigenvalue * h threshold (default: 3.3 for RK45)
    u32 consecutive_hits;          # steps above threshold before switching to RadauIIA5/BDF (default: 15)
    bool allow_switch_back;        # LSODA-style return to Adams/RK when stiffness subsides
}

$struct: ImexRungeKuttaSpec {
    ButcherTableau explicit_tableau;
    ButcherTableau implicit_tableau;
    bool stiffly_accurate;
    $mtd: "validate"() -> Result[$void, DiffEqError];  # coupling order conditions
    $mtd: "ark3_2_4l"() -> ImexRungeKuttaSpec;
    $mtd: "ark4_3_6l"() -> ImexRungeKuttaSpec;
}

$enum: FemOrder { P1, P2 }

$struct: FemMesh2D {
    $arr[Arr[float64:2]] vertices;
    $arr[Arr[u32:3]] triangles;
    $arr[u32] dirichlet_nodes;
    $arr[u32] neumann_edges;
}

$struct: LSODAOptions {
    u32 max_adams_order;           # up to 12
    u32 max_bdf_order;             # up to 5
    StiffnessDetector detector;
}

$struct: SdeEnsemble { $arr[float64] times; $arr[$arr[float64]] mean; $arr[$arr[float64]] variance; $arr[$arr[$arr[float64]]] sample_paths; u32 paths; }
$cls: "BrownianPath" {
    $mtd: "new"(u64 seed, u32 dim) -> BrownianPath;
    $mtd: "increment"(float64 t0, float64 t1) -> $arr[float64];   # W(t1) - W(t0), deterministic in (seed, t0, t1)
}
```

## 4.2 Execution class, complexity, memory of each entry point

| Entry point | Exec class | Complexity | Workspace / tier |
| :--- | :--- | :--- | :--- |
| `solve_ivp` explicit | `COMPUTE`; `solve_ivp_async` = `ASYNC` | `O(s N)` per step (`s` = stages) | stage matrix `s x N` in `$tier0_cache` for `s N <= 32 KiB`, else `$tier2_dram` |
| `solve_ivp` stiff | same | `O(N^3)` dense LU per refresh, `O(nnz)` sparse, `O(k N)` GMRES | `J`, LU, preconditioner in `$tier2_dram` (`$tier3_cxl` for `N > 10^5` with dense bands) |
| `solve_dae_mass_matrix` | same | as stiff + one `N x N` rank test per refresh | same |
| `solve_symplectic_hamiltonian` | `COMPUTE` | `O(stages * N)` per step, zero allocation per step | `$tier0_cache` |
| `solve_bvp` | same | `O(m n^3)` block-bordered solve per Newton iteration | mesh arrays, spline coefficients `$tier2_dram` |
| `solve_dde` | same | ODE cost + `O(lags * log steps)` dense-output lookups | history ring (dense output) bounded by `max(lags) / h` |
| `solve_sde` / `solve_sde_ensemble` | `COMPUTE` / `ASYNC` (ensemble) | `O(steps * N * m_noise)` per path | path state `$tier0_cache`; ensembles on `$worker_pool` |
| `PdeSolver::solve_poisson_2d` (spectral) | `COMPUTE` | `O(nx ny log(nx ny))` via [`$std::transforms`](std-transforms-library.md) | grids `$tier2_dram`, GPU `$tier1_vram` when `feature gpu_accel` |
| `PdeSolver::fem_poisson` | `COMPUTE` (assembly parallel via `$worker_pool`) | assembly `O(n_elements)`, sparse CG with AMG preconditioner `O(n)` | CSR `$tier2_dram` |

## 4.3 Edge Cases, Error Semantics & Complexity

| Failure / Edge Case | Behaviour / `DiffEqError` | Notes |
| :--- | :--- | :--- |
| `t_span[0] == t_span[1]` | Immediate `OdeResult` with 1 point `(t0, y0)` | Matches `scipy.integrate.solve_ivp` |
| `t_span[1] < t_span[0]` | Backward integration (`dt < 0`) | Supported by all explicit, symplectic, and BDF/Radau solvers |
| `t_span` or `y0` contains NaN/inf | `ERR_DIFF_EQ_INVALID_SPAN_OR_TOLERANCE` | validated before the first rhs call |
| Step size `|h| < min_step` or `NaN` in RHS | `DiffEqError::ERR_DIFF_EQ_STEP_SIZE_UNDERFLOW_MIN_H` (or `..._NONFINITE_RHS` when rhs returns non-finite) | Halts via `$state_ode_step_underflow_or_blowup` |
| Newton fails to converge after `max_iters` | `DiffEqError::ERR_DIFF_EQ_STIFF_NEWTON_DIVERGENCE` | Halves `h` up to 8 times before failing |
| Index >= 2 DAE passed to `solve_dae_mass_matrix` | `DiffEqError::ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE` | Detected via singular `(M - h*gamma*J)` pencil |
| Inconsistent DAE initial values | `ERR_DIFF_EQ_INCONSISTENT_INITIAL_CONDITIONS` | call `consistent_initial_conditions` first |
| Explicit hyperbolic PDE violates CFL | `DiffEqError::ERR_DIFF_EQ_CFL_HYPERBOLIC_INSTABILITY` | Guarded by `compute_cfl_limit` |
| Singular BVP collocation Jacobian | `DiffEqError::ERR_DIFF_EQ_BOUNDARY_VALUE_SINGULAR_JACOBIAN` | Suggests better initial `y_guess` or continuation |
| BVP mesh needs more than `max_nodes` | `ERR_DIFF_EQ_BVP_MESH_EXHAUSTED` (status `BudgetExhausted`) | increase `max_nodes` or relax `tol` |
| DDE lag `<= 0` | `ERR_DIFF_EQ_DELAY_NONPOSITIVE` | use `solve_ivp` for lag-free problems |
| Event bracket without convergence | `ERR_DIFF_EQ_EVENT_ROOT_FAILED` | non-smooth `event_fn`; use `max_step` |
| Symplectic method on non-separable `H` | `ERR_DIFF_EQ_UNSUPPORTED_METHOD` | use `GaussLegendreIRK4/6` |
| `*_async` cancelled | `ERR_DIFF_EQ_CANCELLED` (data: status `Cancelled`) | |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DiffEqError` -> `@error_band("E12100..E12119")` (16 of 20 codes used). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity & Scaling**:
  - Explicit RK (`RK45`, `DOP853`): `O(s * N)` per step (`s = 6` or `12` stages, `N` = state dimension).
  - Stiff `BDF` / `RadauIIA5`: `O(N^3)` dense LU per Jacobian refresh, or `O(nnz)` with `jac_sparsity` + sparse LU / GMRES Krylov.
  - Spectral Chebyshev-FFT Poisson 2D: `O(nx * ny * log(nx * ny))` using [`$std::transforms`](std-transforms-library.md).
- **Thread-Safety & Memory Ownership**: `OdeSolver` and `PdeSolver` methods are reentrant and `$sync`-safe; each invocation allocates its workspace and `OdeResult` dense Hermite segments in `$vmem.$tier0_cache` / `$tier2_dram` and frees temporary stage buffers on return. Parallel parameter sweeps can run across `$worker_pool` lanes with zero shared mutable state. SDE integration uses `Philox4x32_10` / `Xoshiro256StarStar` seeded deterministically via `seed` (Section 3.8). `OdeResult` owns its arrays; `sol` (dense output) owns its coefficient segments and may outlive the solver.
- **Determinism**: with `Reproducibility::BitExact` the step sequence, Newton iteration counts and results are bit-identical on x86-64 and ARM64 (fixed reduction order in norms and LU updates, FMA contraction disabled between statements).

## 4.4 Testing & Benchmark Guidance

```vetra
$test: "advmath_diffeq_rk45_and_symplectic_smoke" {
    # Harmonic oscillator y'' = -y, y(0)=1, y'(0)=0 -> y(2*pi) == 1
    $var: auto lam_3 <- $lambda(float64 t, &$arr[float64] y): [y[1], -y[0]];
    $var: OdeResult res <- OdeSolver::solve_ivp(
        lam_3,
        [0.0, 6.283185307179586], [1.0, 0.0], OdeMethod::DOP853
    ).unwrap();
    $var: $arr[float64] y_end <- res.y[res.y.len() - 1];
    assert_true(abs(y_end[0] - 1.0) < 1e-7);
    assert_true(abs(y_end[1]) < 1e-7);
}

$test: "advmath_diffeq_event_bouncing_ball" {
    # y'' = -9.81, bounce detection by event y == 0 falling, terminal after first hit: t* = sqrt(2 h / g)
    $var: auto lam_4 <- $lambda(float64 t, &$arr[float64] y): y[0];
    $var: ZeroCrossingEvent ground <- ZeroCrossingEvent {
        name <- "ground", event_fn <- lam_4,
        direction <- -1, is_terminal <- true, count <- 1u
    };
    $var: auto lam_5 <- $lambda(float64 t, &$arr[float64] y): [y[1], -9.81];
    $var: OdeResult r <- OdeSolver::solve_ivp(
        lam_5,
        [0.0, 10.0], [10.0, 0.0], OdeMethod::DormandPrinceRK45, OdeTolerance { rtol <- 1e-10, atol <- 1e-12 }, [ground]
    ).unwrap();
    assert_true(abs(r.event_t[0][0] - 1.4278431229270645) < 1e-8);   # sqrt(2*10/9.81)
}

$test: "advmath_diffeq_symplectic_energy_bound" {
    # pendulum H = p^2/2 - cos(q): Yoshida4, h = 0.05, 10^5 steps -> |dH| stays O(h^4), no secular drift
    $var: auto lam_6 <- $lambda(&$arr[float64] p): [p[0]];
    $var: auto lam_7 <- $lambda(&$arr[float64] q): [sin(q[0])];
    $var: OdeResult r <- OdeSolver::solve_symplectic_hamiltonian(
        lam_6,
        lam_7,
        [1.0], [0.0], [0.0, 5000.0], 0.05, OdeMethod::Yoshida4
    ).unwrap();
    $var: float64 h0 <- -cos(1.0);       # p0 = 0, q0 = 1
    $var: float64 worst <- 0.0;
    for (i in 0..r.t.len()) {
        $var: float64 e <- 0.5 * r.y[i][1] * r.y[i][1] - cos(r.y[i][0]);
        worst <- max(worst, abs(e - h0));
    }
    assert_true(worst < 1e-6);
}

$test: "advmath_diffeq_dae_index2_rejected" {
    $var: Result[OdeResult, DiffEqError] r <- OdeSolver::solve_dae_mass_matrix(singular_mass_index2, pendulum_cartesian_rhs, [0.0, 1.0], [1.0, 0.0, 0.0, 0.0, 0.0], [0.0; 5]);
    assert_eq(r.unwrap_err(), DiffEqError::ERR_DIFF_EQ_DAE_INDEX_EXCEEDS_ONE);
}

$bench: "robertson_bdf_vs_radau"(iterations: 200, warmup: 10) {
    # Robertson stiff chemical kinetics on [0, 1e5]; record nfev, njev, nlu and wall time for BDF1to5 vs RadauIIA5
    black_box(OdeSolver::solve_ivp(robertson_rhs, [0.0, 1e5], [1.0, 0.0, 0.0], OdeMethod::BDF1to5).unwrap());
    black_box(OdeSolver::solve_ivp(robertson_rhs, [0.0, 1e5], [1.0, 0.0, 0.0], OdeMethod::RadauIIA5).unwrap());
}
```

- **Benchmark**: measure `solve_ivp` on Robertson stiff chemical kinetics (`[0, 1e5]`) comparing `BDF1to5` vs `RadauIIA5` with `nfev`, `njev`, `nlu`, and wall-clock time via [`$std::profiler`](../core/std-profiler-library.md). Reference expectations (scipy 1.x on the same problem, `rtol = 1e-6`): `BDF` ~ 0.6-1.0k `nfev`, `Radau` ~ 0.3-0.5k `nfev` with ~0.1k LU; Vetra targets are `<= 1.0x` of these counts (identical algorithms) and wall time `<= 0.5x` of CPython+NumPy because the RHS is compiled.

---

# 5. END-TO-END WORKED EXAMPLES

```vetra
$import: {
    OdeSolver, OdeMethod, OdeResult, OdeTolerance, ZeroCrossingEvent, PdeSolver, PdeDiscretize, BvpResult, BvpOptions
} $from "$std::advmath::diff_eq";

$fn: "entry_diffeq_demo"() -> i32 {
    # 1. Van der Pol oscillator (mu = 10.0) solved with Dormand-Prince DOP853
    $var: OdeResult vdp <- OdeSolver::solve_ivp(
        |float64 t, &$arr[float64] y| -> $arr[float64] {
            $ret [y[1], 10.0 * (1.0 - y[0] * y[0]) * y[1] - y[0]];
        },
        [0.0, 20.0], [2.0, 0.0], OdeMethod::DOP853
    ).unwrap();

    # 2. 2D Spectral Chebyshev-FFT Poisson solver on [-1, 1]^2
    $var: auto lam_8 <- $lambda(float64 x, float64 y): -2.0 * 3.141592653589793 * 3.141592653589793 * sin(3.141592653589793 * x) * sin(3.141592653589793 * y);
    $var: Mat[float64] u_poisson <- PdeSolver::solve_poisson_2d(
        lam_8,
        [-1.0, 1.0], [-1.0, 1.0], 32u, 32u, PdeDiscretize::SpectralChebyshevFFT
    ).unwrap();
    $ret 0;
}
```

## 5.1 Lorenz attractor with a Poincare-section event and dense output
```vetra
$fn: "lorenz_section"() -> Result[OdeResult, DiffEqError] {
    $var: float64 sigma <- 10.0; $var: float64 rho <- 28.0; $var: float64 beta <- 8.0 / 3.0;
    $var: auto lam_9 <- $lambda(float64 t, &$arr[float64] y): y[2] - (28.0 - 1.0);
    $var: ZeroCrossingEvent section <- ZeroCrossingEvent {
        name <- "z_eq_rho_minus_1", event_fn <- lam_9,
        direction <- 1, is_terminal <- false, count <- 1u
    };
    $var: auto lam_10 <- $lambda(float64 t, &$arr[float64] y): [sigma * (y[1] - y[0]), y[0] * (rho - y[2]) - y[1], y[0] * y[1] - beta * y[2]];
    $ret OdeSolver::solve_ivp(
        lam_10,
        [0.0, 200.0], [1.0, 1.0, 1.0], OdeMethod::DOP853, OdeTolerance { rtol <- 1e-10, atol <- 1e-12 }, [section], None, true
    );
    # r.event_t[0] holds ~ 400 crossings; chaotic: trajectories at t = 200 depend on rtol beyond ~10 digits, the *event statistics* do not.
}
```

## 5.2 Boundary-value problem: Bratu equation (two solutions, continuation from a guess)
```vetra
$fn: "bratu_lower_branch"() -> Result[BvpResult, DiffEqError] {
    # y'' + exp(y) = 0, y(0) = y(1) = 0. Lower branch y(1/2) ~ 0.1411; upper branch y(1/2) ~ 4.4 (needs a large guess).
    $var: $arr[float64] x <- linspace(0.0, 1.0, 11u);
    $var: auto lam_1 <- $lambda(float64 xi): [0.0, 0.0];
    $var: $arr[$arr[float64]] y_guess <- x.map(lam_1);   # y = [u, u']
    $var: auto lam_11 <- $lambda(float64 xi, &$arr[float64] y): [y[1], -exp(y[0])];
    $var: auto lam_12 <- $lambda(&$arr[float64] ya, &$arr[float64] yb): [ya[0], yb[0]];
    $var: BvpResult sol <- OdeSolver::solve_bvp(
        lam_11,
        lam_12,
        &x, &y_guess, OdeTolerance { rtol <- 1e-8, atol <- 1e-10 }, BvpOptions { max_nodes <- 2000u }
    )?;
    assert_true(sol.converged && abs(sol.sol.unwrap().eval(0.5)[0] - 0.1411) < 2e-3);
    $ret Ok(sol);
}
```

## 5.3 Method of lines: heat equation with analytic check, and a stochastic ensemble
```vetra
$fn: "heat_and_gbm"() -> Result[(float64, float64), DiffEqError] {
    # u_t = nu u_xx on (0, 1), u(0,t) = u(1,t) = 0, u(x,0) = sin(pi x): u(x,t) = exp(-nu pi^2 t) sin(pi x)
    $var: $arr[float64] xg <- linspace(0.0, 1.0, 101u);
    $var: auto lam_2 <- $lambda(float64 x): sin(3.141592653589793 * x);
    $var: $arr[float64] u0 <- xg.map(lam_2);
    $var: OdeResult heat <- PdeSolver::solve_heat_1d(0.1, &xg, &u0, [0.0, 1.0], 0.5)?;
    $var: float64 centre <- heat.y[heat.y.len() - 1][50];
    $var: float64 exact <- exp(-0.1 * 3.141592653589793 * 3.141592653589793);
    assert_true(abs(centre - exact) < 5e-5);                         # 2nd order in dx (1e-4) and in dt

    # Geometric Brownian motion dS = mu S dt + sigma S dW, E[S_T] = S0 exp(mu T): Monte-Carlo with 20_000 Milstein paths
    $var: auto lam_13 <- $lambda(float64 t, &$arr[float64] s): [0.05 * s[0]];
    $var: auto lam_14 <- $lambda(float64 t, &$arr[float64] s): Mat::from_rows([[0.2 * s[0]]]);
    $var: SdeEnsemble ens <- ($await OdeSolver::solve_sde_ensemble(
        lam_13,
        lam_14,
        [0.0, 1.0], [100.0], 1.0 / 252.0, 20_000u, 42u, SdeScheme::Milstein
    ))?;
    $var: float64 mc_mean <- ens.mean[ens.mean.len() - 1][0];
    $ret Ok((centre, mc_mean));      # mc_mean within ~0.5 (3 sigma of the MC error) of 105.127
}
```

## 5.4 Delay differential equation (Hutchinson/Wright) with propagated discontinuities
```vetra
$fn: "hutchinson_dde"() -> Result[OdeResult, DiffEqError] {
    # y'(t) = r y(t) (1 - y(t - tau)), r = 1.8, tau = 1, history phi(t) = 0.5 (t <= 0): limit cycle for r tau > pi/2
    $var: auto lam_15 <- $lambda(float64 t, &$arr[float64] y, &$arr[$arr[float64]] yl): [1.8 * y[0] * (1.0 - yl[0][0])];
    $var: auto lam_16 <- $lambda(float64 t): [0.5];
    $ret OdeSolver::solve_dde(
        lam_15,
        &[1.0], lam_16, [0.0, 60.0], OdeTolerance { rtol <- 1e-8, atol <- 1e-10 }
    );
}
```

---

# 6. MIGRATION TABLE (C / C++ / Java / Python / Rust -> VETRA)

| Capability | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Explicit adaptive RK | GSL `gsl_odeiv2_step_rkf45/rk8pd` | Boost.Odeint `runge_kutta_dopri5` + `controlled/dense_output` | Commons Math `DormandPrince54/853Integrator` | `scipy.integrate.solve_ivp(method="RK45"/"DOP853")` | `ode_solvers::Dopri5/Dop853`, `diffsol` | `OdeMethod::DormandPrinceRK45`/`DOP853` |
| Stiff / implicit | SUNDIALS CVODE (BDF), GSL `msbdf` | Boost.Odeint `rosenbrock4` | Commons Math (none), `ode4j` | `solve_ivp("BDF"/"Radau")`, `LSODA` | `diffsol` BDF/SDIRK | `BDF1to5`, `RadauIIA5`, `Rodas4/5`, `LSODA` |
| Symplectic | none (hand written) | Boost.Odeint `symplectic_rkn_sb3a_mclachlan` | none | none (`scipy`), `sympy` mechanics | `ode_solvers` (no), `dyn` | `VelocityVerlet`, `Yoshida4/6`, `BlanesMoan6`, `GaussLegendreIRK` |
| DAE | SUNDIALS IDA | none | none | `scikits.odes`, `scipy` (index-1 via `Radau` mass) | `diffsol` mass matrix | `solve_dae_mass_matrix`, `consistent_initial_conditions` |
| Events | GSL has none; CVODE rootfinding | Boost.Odeint observers | `EventHandler` | `events=[g]` with `terminal`, `direction` | `ode_solvers` events | `ZeroCrossingEvent { direction, is_terminal, count }` |
| Dense output | CVODE `CVodeGetDky` | `dense_output_runge_kutta` | `StepInterpolator` | `sol=` / `dense_output=True` | `ode_solvers` dense out | `OdeSolution`, `DenseOutput` |
| BVP | none | none | none | `solve_bvp`, MATLAB `bvp4c` | `bvp` crates (immature) | `solve_bvp` (Lobatto IIIA), `MultipleShooting` |
| PDE (MOL/FEM) | FEniCS/deal.II (C++) | FEniCS, deal.II | Gridap, JFEM | `py-pde`, FEniCS, `findiff` | `fenris`, `pde-rs` | `PdeSolver`, `FemMesh2D`, `PdeDiscretize` |
| SDE | none | `SDE` (Boost.Odeint stochastic) | none | `sdeint`, `torchsde`, `diffrax` | `stochastic-rs`, `diffsol` | `solve_sde`, `solve_sde_ensemble`, `BrownianPath` |
| Cancellation | none | `std::stop_token` | `Thread.interrupt` | `KeyboardInterrupt` | `AtomicBool` | `CancelToken` + `*_async` |
| Array layout of solution | row-major `y[i][n]` | `std::vector<state>` | `double[][]` | `y.shape = (n, nt)` (column per time) | `Vec<Vec<f64>>` time-major | `y[i_t][component]` (time-major; the transpose of scipy) |

Not provided: `scipy.integrate.ode` (legacy VODE/ZVODE/DOPRI5 class interface, superseded by `OdeSolver` + `OdeStepper`); `scipy.integrate.complex_ode` (complex-valued states are integrated by splitting into real and imaginary parts: the solvers are `float64`-state only in 1.0); Python-callable `jac=` arguments are the typed `JacobianSpec`.

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `ode_classify`, `ode_solve_symbolic` | ode | class/solution | `Unsolvable` | `ode_solve_numeric` | [ode](../../adv-math-calc/calculus/differential-equations/ode/ode.md) |
| `pde_classify`, `pde_solve_separable` | pde, bc | solution | `NotSeparable` | finite difference | [pde](../../adv-math-calc/calculus/differential-equations/pde/pde.md) |
