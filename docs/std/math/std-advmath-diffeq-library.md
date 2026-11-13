# ADVMATH PACKAGE MEMBER: DIFFERENTIAL EQUATIONS — ODE, STIFF, DAE, BVP, PDE & SDE ($std::advmath::diff_eq)

- **NOTE**: Member #4 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::diff_eq` (with complete **`scipy.integrate` ODE/IVP/BVP** parity: `solve_ivp`, `OdeSolver`, `RK23`, `RK45`, `DOP853`, `Radau`, `BDF`, `LSODA`, `DenseOutput`, `OdeSolution`, `odeint`, `solve_bvp`), directly powering continuous state-space dynamics in [`state-machines.md`](../../conventions/state-machines.md) and [`$std::signals`](std-signals-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. IVP, STIFF, SYMPLECTIC, DAE, BVP, PDE, DDE & SDE SOLVER SUITE (`$std::advmath::diff_eq`)

| Problem Class | Solver Methods (`OdeMethod` / `PdeMethod`) | Stability & Conservation Properties |
| :--- | :--- | :--- |
| **Non-Stiff Explicit IVP** | `Euler`, `Midpoint`, `Heun`, `RK4`, `BogackiShampine23`, **`DormandPrinceRK45`**, **`DOP853`** | Dense continuous Hermite output (`t_eval` free), adaptive PI step-size control |
| **Hamiltonian / Symplectic** | **`VelocityVerlet`**, **`Yoshida4`**, **`GaussLegendreIRK4`/`6`** | Preserves symplectic 2-form & bounded energy drift over $10^7$+ orbits |
| **Stiff ODEs & Index-1 DAEs** | **Variable-Order `BDF(1..5)`**, **L-Stable `RadauIIA5`**, **`Rodas4`/`Rodas5` (Rosenbrock)**, **`ESDIRK4`** | A-stable / L-stable for eigenvalue stiffness ratios $> 10^{12}$, sparse Newton-Krylov / Auto-Diff Jacobian, Mass-matrix $M\dot{y}=f(t,y)$ DAE |
| **Two-Point & Multipoint `BVP`** | **`Bvp4c` / `Bvp5c` (Lobatto IIIA Collocation)**, **`MultipleShooting`**, **`SturmLiouvilleEigen`** | Automatic mesh adaptation across steep boundary layers + unknown parameters $p$ |
| **Partial Differential Eq. (`PDE`)**| **Method of Lines (`MOL`)** (links PDE grid to `BDF`/`RK45`), **FDM (1D–3D)**, **Galerkin `FEM`**, **Chebyshev/FFT Pseudospectral** | Solves Elliptic (Poisson/Helmholtz), Parabolic (Heat/Diffusion), Hyperbolic (Wave/Advection/Burgers) with WENO/TVD limiters & CFL guards |
| **Delay (`DDE`) & Stochastic (`SDE`)** | `BM23`/`BM32` (constant & state-dependent delays $\tau$), **`EulerMaruyama`**, **`Milstein`**, **`StochasticRK` (`SRK`)** | Strong & weak convergence modes for Itô and Stratonovich Wiener processes |

## 1. Unified Differential Equation APIs
```vetra
$enum: OdeMethod       { EulerExplicit, RK4Classic, BogackiShampine23, DormandPrinceRK45, DOP853, VelocityVerlet, Yoshida4, GaussLegendreIRK4, BDF1to5, RadauIIA5, Rodas4, Rodas5 }
$enum: PdeClass        { EllipticPoissonHelmholtz, ParabolicDiffusion, HyperbolicAdvectionWave, MixedNavierBurgers }
$enum: PdeDiscretize   { MethodOfLinesBDF, FiniteDiffCentral, FiniteDiffWENO5, GalerkinFemP1P2, SpectralChebyshevFFT }
$enum: SdeFormulation  { Ito, Stratonovich }

$struct: ZeroCrossingEvent {
    $string name;
    Fn[float64(float64, &$arr[float64])] event_fn; # Root g(t, y) == 0 located accurately via BrentQ!
    i32 direction;                          # -1 falling, 0 either, +1 rising
    bool is_terminal;
}

$struct: OdeResult {
    $arr[float64] t;
    $arr[$arr[float64]] y;
    $arr[$arr[float64]] event_t;
    $arr[$arr[float64]] event_y;
    ConvergenceStatus status;
    u64 nfev; u64 njev; u64 nlu;
    $fn:"eval_dense"($self_ref, float64 t_query) -> $arr[float64];
}

$struct: BvpResult {
    $arr[float64] x_mesh;
    $arr[$arr[float64]] y_sol;
    $arr[float64] unknown_params;
    float64 max_residual;
    bool converged;
}

$cls: "OdeSolver" {
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0, OdeMethod method <- OdeMethod::DormandPrinceRK45, SolverTolerance tol <- default, $arr[ZeroCrossingEvent] events <- []) -> OdeResult;
    $mtd: "solve_dae_mass_matrix"(Mat[float64] mass_M, Fn[$arr[float64](float64, &$arr[float64])] f_dae, Arr[float64:2] t_span, &$arr[float64] y0, &$arr[float64] yp0, SolverTolerance tol <- default) -> OdeResult;
    $mtd: "solve_symplectic_hamiltonian"(Fn[$arr[float64](&$arr[float64])] grad_T_p, Fn[$arr[float64](&$arr[float64])] grad_V_q, &$arr[float64] q0, &$arr[float64] p0, Arr[float64:2] t_span, float64 dt) -> OdeResult;
    $mtd: "solve_bvp"(Fn[$arr[float64](float64, &$arr[float64])] ode_rhs, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc_residual, &$arr[float64] x_init, &$arr[$arr[float64]] y_guess, SolverTolerance tol <- default) -> BvpResult;
    $mtd: "solve_sturm_liouville"(Fn[float64(float64)] p_x, Fn[float64(float64)] q_x, Fn[float64(float64)] w_x, float64 a, float64 b, u32 num_modes) -> ($arr[float64] eigenvalues, $arr[$arr[float64]] eigenfunctions);
    $mtd: "solve_dde"(Fn[$arr[float64](float64, &$arr[float64], &$arr[$arr[float64]])] f_delay, &$arr[float64] lags, Fn[$arr[float64](float64)] history_phi, Arr[float64:2] t_span) -> OdeResult;
    $mtd: "solve_sde"(Fn[$arr[float64](float64, &$arr[float64])] drift_f, Fn[Mat[float64](float64, &$arr[float64])] diffusion_g, Arr[float64:2] t_span, &$arr[float64] y0, float64 dt, SdeFormulation form <- SdeFormulation::Ito, u64 seed <- 0u) -> OdeResult;
}

$cls: "PdeSolver" {
    $mtd: "solve_poisson_2d"(Fn[float64(float64, float64)] rhs_source_f, Arr[float64:2] domain_x, Arr[float64:2] domain_y, u32 nx, u32 ny, PdeDiscretize disc <- PdeDiscretize::SpectralChebyshevFFT) -> Mat[float64];
    $mtd: "solve_mol_parabolic_hyperbolic"(PdeClass pde_type, Fn[$arr[float64](float64, &$arr[float64], &$arr[float64], &$arr[float64])] pde_flux, &$arr[float64] x_grid, &$arr[float64] u0, Arr[float64:2] t_span, $string bc_kind <- "Dirichlet") -> OdeResult;
    $mtd: "compute_cfl_limit"(float64 max_wave_speed_c, float64 diffusivity_nu, float64 dx, float64 safety <- 0.8) -> float64;
}

$export: {
    OdeMethod, PdeClass, PdeDiscretize, SdeFormulation,
    ZeroCrossingEvent, OdeResult, BvpResult, OdeSolver, DenseOutput, OdeSolution, SciPyIntegrateOdeParity,
    PdeSolver, ButcherTableau, StiffnessDetector, ImexRungeKuttaSpec,
    FemMesh2D, DiffEqError, $state_ode_ivp_uninitialized, $state_ode_explicit_rk_stepping,
    $state_ode_stiff_bdf_newton, $state_ode_event_root_locating, $state_ode_bvp_collocation_relax, $state_ode_trajectory_converged,
    $state_ode_step_underflow_or_blowup, DifferentialEquationStateMachine, execute_stiff_imex_pde_pipeline
};

# Complete scipy.integrate IVP/BVP Wrapper Parity:
$trait: DenseOutput { $fn:"eval"(&self, float64 t) -> $arr[float64]; }
$cls: ($name <- "OdeSolution") { $attr: t_min: float64; $attr: t_max: float64; $mtd: "eval"($self_ref, float64 t) -> $arr[float64]; }
$cls: "SciPyIntegrateOdeParity" {
    # Stepper classes: RK23, RK45, DOP853, Radau, BDF, LSODA
    $mtd: "solve_ivp"(Fn[$arr[float64](float64, &$arr[float64])] fun, (float64, float64) t_span, &$arr[float64] y0, str method <- "RK45", bool dense_output <- false) -> OdeResult;
    $mtd: "odeint"(Fn[$arr[float64](&$arr[float64], float64)] func, &$arr[float64] y0, &$arr[float64] t) -> Mat[float64];
    $mtd: "solve_bvp"(Fn[$arr[float64](&$arr[float64], &$arr[float64])] fun, Fn[$arr[float64](&$arr[float64], &$arr[float64])] bc, &$arr[float64] x, &Mat[float64] y) -> BvpResult;
}
```

---

# 2. IMEX RUNGE–KUTTA, STIFFNESS AUTO-DETECTION, FEM/WENO5 PDEs & FORMAL `$stmac` SPECIFICATION

## 1. Implicit–Explicit (`IMEX`) Additive Runge–Kutta & Automatic Stiffness Switching
- **Automatic Non-Stiff $\leftrightarrow$ Stiff Switching (`StiffnessDetector`)**: Monitors the dominant Lipschitz spectral radius estimate $\|\partial f/\partial y\|$ during `DormandPrinceRK45` integration; if stiffness is detected over 15 consecutive steps, seamlessly switches to L-stable **`RadauIIA5`** or **`BDF(1..5)`** without losing dense Hermite output continuity!
- **IMEX (Implicit–Explicit) Splitting (`ImexRungeKuttaSpec`)**: Integrates $\dot{y} = f_{\text{nonstiff}}(t, y) + g_{\text{stiff}}(t, y)$ by treating advection/nonlinear terms explicitly (5th-order WENO) and stiff diffusion/reaction terms implicitly (L-stable ESDIRK).

```vetra
@error_band("E12100..E12119")
$enum: DiffEqError { StepSizeUnderflowMinH, StiffNewtonDivergence, DaeIndexExceedsOne, CflHyperbolicInstability, BoundaryValueSingularJacobian }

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

$stmac: DifferentialEquationStateMachine {
    $states: {
        $state_ode_ivp_uninitialized,
        $state_ode_explicit_rk_stepping,
        $state_ode_stiff_bdf_newton,
        $state_ode_event_root_locating,
        $state_ode_bvp_collocation_relax,
        $state_ode_trajectory_converged,
        $state_ode_step_underflow_or_blowup
    };
    $initial: $state_ode_ivp_uninitialized;
    $terminal: { $state_ode_trajectory_converged, $state_ode_step_underflow_or_blowup };

    $trans: $state_ode_ivp_uninitialized -> $state_ode_explicit_rk_stepping : "initialize_rk45_or_dop853_fsal";
    $trans: $state_ode_explicit_rk_stepping -> $state_ode_stiff_bdf_newton : "spectral_stiffness_threshold_exceeded";
    $trans: $state_ode_explicit_rk_stepping -> $state_ode_event_root_locating : "zero_crossing_sign_change_detected";
    $trans: $state_ode_event_root_locating -> $state_ode_explicit_rk_stepping : "refine_event_time_via_hermite_brentq";
    $trans: $state_ode_stiff_bdf_newton -> $state_ode_step_underflow_or_blowup : "step_size_below_machine_eps_or_nan";
    $trans: $state_ode_stiff_bdf_newton -> $state_ode_trajectory_converged : "reach_t_end_or_terminal_event";
    $trans: $state_ode_explicit_rk_stepping -> $state_ode_trajectory_converged : "reach_t_end_horizon";
    $trans: $state_ode_ivp_uninitialized -> $state_ode_bvp_collocation_relax : "initialize_lobatto_iiia_bvp_mesh";
    $trans: $state_ode_bvp_collocation_relax -> $state_ode_trajectory_converged : "collocation_defect_below_tolerance";
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "execute_stiff_imex_pde_pipeline"(Fn[$arr[float64](float64, &$arr[float64])] rhs_f, Arr[float64:2] t_span, &$arr[float64] y0) -> Result[OdeResult, DiffEqError] {
    $pl: (serial, SIME) {
        $stage: "evaluate_explicit_weno5_advection" {
            # Compute 5th-order WENO hyperbolic flux reconstruction
        }
        $stage: "solve_implicit_radau_diffusion" {
            # Factor sparse (M - h*gamma*J) and back-substitute stage increments
        }
    }
    $ret Ok(OdeSolver::solve_ivp(rhs_f, t_span, y0, OdeMethod::RadauIIA5, default, []));
}
```

---

# 3. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    OdeSolver, OdeMethod, OdeResult, PdeSolver, PdeDiscretize
} $from "$std::advmath::diff_eq";

$fn: "entry_diffeq_demo"() -> i32 {
    # 1. Van der Pol oscillator (mu = 10.0) solved with Dormand-Prince DOP853
    OdeResult vdp <- OdeSolver::solve_ivp(
        fn(float64 t, &$arr[float64] y) -> $arr[float64] {
            $ret [y[1], 10.0 * (1.0 - y[0] * y[0]) * y[1] - y[0]];
        },
        [0.0, 20.0], [2.0, 0.0], OdeMethod::DOP853
    );

    # 2. 2D Spectral Chebyshev-FFT Poisson solver on [-1, 1]^2
    Mat[float64] u_poisson <- PdeSolver::solve_poisson_2d(
        fn(float64 x, float64 y) -> float64 { $ret -2.0 * 3.141592653589793 * 3.141592653589793 * sin(3.141592653589793 * x) * sin(3.141592653589793 * y); },
        [-1.0, 1.0], [-1.0, 1.0], 32u, 32u, PdeDiscretize::SpectralChebyshevFFT
    );
    $ret 0;
}
```

---

# 4. COMPLETE API REFERENCE ADDENDUM — STRUCT DEFINITIONS, ERROR SEMANTICS & BENCHMARKS

## 1. Referenced Structs & Solver Configuration (`SolverTolerance`, `StiffnessDetector`, `ImexRungeKuttaSpec`, `FemMesh2D`)

```vetra
$struct: SolverTolerance {
    float64 rtol;                  # Relative tolerance (default: 1e-6)
    float64 atol;                  # Absolute tolerance (default: 1e-9)
    float64 first_step;            # 0.0 = automatic Hairer-Norsett-Wanner initial step estimator
    float64 max_step;              # inf = unbounded
    float64 min_step;              # default: 16.0 * machine_eps
    u64 max_steps;                 # hard step budget (default: 1_000_000)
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
}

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
```

## 2. Edge Cases, Error Semantics & Complexity

| Failure / Edge Case | Behaviour / `DiffEqError` | Notes |
| :--- | :--- | :--- |
| `t_span[0] == t_span[1]` | Immediate `OdeResult` with 1 point `(t0, y0)` | Matches `scipy.integrate.solve_ivp` |
| `t_span[1] < t_span[0]` | Backward integration (`dt < 0`) | Supported by all explicit, symplectic, and BDF/Radau solvers |
| Step size `|h| < min_step` or `NaN` in RHS | `DiffEqError::StepSizeUnderflowMinH` | Halts via `$state_ode_step_underflow_or_blowup` |
| Newton fails to converge after `max_iters` | `DiffEqError::StiffNewtonDivergence` | Halves `h` up to 8 times before failing |
| Index >= 2 DAE passed to `solve_dae_mass_matrix` | `DiffEqError::DaeIndexExceedsOne` | Detected via singular `(M - h*gamma*J)` pencil |
| Explicit hyperbolic PDE violates CFL | `DiffEqError::CflHyperbolicInstability` | Guarded by `compute_cfl_limit` |
| Singular BVP collocation Jacobian | `DiffEqError::BoundaryValueSingularJacobian` | Suggests better initial `y_guess` or continuation |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DiffEqError` -> `@error_band("E12100..E12119")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Complexity & Scaling**:
  - Explicit RK (`RK45`, `DOP853`): `O(s * N)` per step (`s = 6` or `12` stages, `N` = state dimension).
  - Stiff `BDF` / `RadauIIA5`: `O(N^3)` dense LU per Jacobian refresh, or `O(nnz)` with `jac_sparsity` + sparse LU / GMRES Krylov.
  - Spectral Chebyshev-FFT Poisson 2D: `O(nx * ny * log(nx * ny))` using [`$std::transforms`](std-transforms-library.md).
- **Thread-Safety & Memory Ownership**: `OdeSolver` and `PdeSolver` methods are reentrant and `$sync`-safe; each invocation allocates its workspace and `OdeResult` dense Hermite segments in `$vmem.$tier0_cache` / `$tier2_dram` and frees temporary stage buffers on return. Parallel parameter sweeps can run across `$worker_pool` lanes with zero shared mutable state. SDE integration uses `Philox4x32_10` / `Xoshiro256StarStar` seeded deterministically via `seed`.

## 3. Testing & Benchmark Guidance

```vetra
$test: "advmath_diffeq_rk45_and_symplectic_smoke" {
    # Harmonic oscillator y'' = -y, y(0)=1, y'(0)=0 -> y(2*pi) == 1
    OdeResult res <- OdeSolver::solve_ivp(
        fn(float64 t, &$arr[float64] y) -> $arr[float64] { $ret [y[1], -y[0]]; },
        [0.0, 6.283185307179586], [1.0, 0.0], OdeMethod::DOP853
    );
    $var: $arr[float64] y_end <- res.y[res.y.len() - 1];
    assert_true(abs(y_end[0] - 1.0) < 1e-7);
    assert_true(abs(y_end[1]) < 1e-7);
}
```

- **Benchmark**: measure `solve_ivp` on Robertson stiff chemical kinetics (`[0, 1e5]`) comparing `BDF1to5` vs `RadauIIA5` with `nfev`, `njev`, `nlu`, and wall-clock time via [`$std::profiler`](../core/std-profiler-library.md).

