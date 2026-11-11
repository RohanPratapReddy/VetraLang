# ADVMATH PACKAGE MEMBER: DIFFERENTIAL EQUATIONS — ODE, STIFF, DAE, BVP, PDE & SDE ($std::advmath::diff_eq)

- **NOTE**: Member #4 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::diff_eq`, directly powering continuous state-space dynamics in [`state-machines.md`](state-machines.md) and [`$std::signals`](std-signals-library.md).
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

$export: { OdeMethod, PdeClass, PdeDiscretize, SdeFormulation, ZeroCrossingEvent, OdeResult, BvpResult, OdeSolver, PdeSolver };
```

