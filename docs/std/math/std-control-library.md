# STANDARD CONTROL SYSTEMS ENGINEERING PACKAGE ($std::control / pkg: std-control)

- **NOTE**: This specification defines the complete, exhaustive **Standard Control Systems Engineering Library Package** (`pkg: std-control` / **`$std::control`**), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.control" get .` or `$import: $std::control;`).
- **NOTE**: `$std::control` provides end-to-end parity with Python Control (`python-control`), MATLAB Control System Toolbox, SciPy Signal LTI/DLTI, and industrial/aerospace/process control engineering across 7 dedicated sub-namespaces (`deps`, `tf`, `laplace_ss`, `analysis`, `pid`, `statespace_design`, `advanced`), explicitly wired via `$pkg.$dependencies` onto [`$std::transforms`](std-transforms-library.md), [`$std::signals`](std-signals-library.md), [`$std::linalg`](std-matrix-tensor-library.md), [`$std::advmath`](std-advanced-math-library.md), [`$std::math`](std-math-library.md), [`$std::science`](../science/std-physics-library.md), [`$std::routines`](../core/std-routines-library.md), and [`$std::flowchart`](../core/std-flowchart-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: design, analysis and synthesis functions (`lqr`, `place_kn`, `bode`, `hinfsyn`, `balred`, `identify_subspace`, ...) are pure-local `COMPUTE`; the heavy ones (`hinfsyn`, `h2syn`, `mussv`, `ncfsyn`, `identify_subspace`, `identify_era_okid`, `identify_dmdc`, `identify_sindy`, `NonlinearMpc::solve_multiple_shooting`, `rlocus` over `> 10^4` gains, `hinfinity_norm`) additionally have an `*_async` twin returning `$handle[Result[T, ControlDomainError]]` (completes via `$intr`/`$intr_cycle`, honours a `CancelToken`, [umbrella Section 2.3](std-advanced-math-library.md)). **Runtime-loop objects** (`PidController::update`, `Pid2DofController`, `LuenbergerObserver::step`, `ReducedOrderObserver::step`, `KalmanFilterSS::predict`/`update_joseph_form`, `DisturbanceObserver::estimate_disturbance`, `ClfCbfQpSafetyFilter::filter_control`, `MpcController::compute_control`, `SmithPredictor::step`) are `COMPUTE` with a **static worst-case execution time and zero heap allocation per call**; they are meant to run inside a sampled-data `$nano_routine`/`$micro_routine` released by a periodic `$intr_cycle` timer tick. There is **no user-callable `SYNC-GATE`** in this package: the only gates a control loop touches are engine-owned (the top-half ISR acknowledge of the timer interrupt and the atomic `__pipeline__` slot commit when a `$pl` stage hands a sample buffer over).
- **NOTE (memory)**: loop state (integrators, observer states, Kalman covariance, MPC warm-start) lives in `$vmem.$tier0_cache`; models (`TransferFunction`, `StateSpaceSystem`, FRD cubes) in `$tier2_dram`; batched Monte-Carlo robustness sweeps and large FRD/Gramian computations may be placed in `$tier1_vram` (GPU). The six canonical `$vmem` tiers are `$tier0_cache`..`$tier5_storage` ([`containers-and-constants.md`](../../conventions/containers-and-constants.md)); identification datasets larger than DRAM stream from `$tier5_storage` through `$std::streams`.
- **NOTE (numerics)**: all state-space algorithms use balanced, orthogonal (QR/Schur/SVD/QZ) decompositions; no algorithm forms the controllability/observability matrices for *decisions* (only for display when `n <= 6`), because `rank([B AB ... A^(n-1)B])` is numerically meaningless for `n > ~8`; rank decisions use the staircase/PBH algorithms (Section 6).
- > **PENDING CONVENTION (R2-D1-05/06)**: matrix helper names (`Mat::from_rows`, `Mat.at(i, j)`, `eye`, `zeros_mat`) and the `$mut T x` parameter spelling follow the dominant corpus usage and are to be reconciled in the audit (`gaps/D1.md`).

## Table of Contents

1. [Package manifest, architecture & dependency bridges (incl. execution classes, 1.3)](#1-package-manifest-pkg-architecture--cross-library-dependency-bridges-stdcontroldeps)
2. [SISO/MIMO transfer functions, ZPK, FRD, delays & block diagrams](#2-sisomimo-transfer-functions-zpk-frd-delays--block-diagrams-stdcontroltf)
3. [Laplace / Z <-> state-space models, realizations & discretization](#3-laplace--z-transform-leftrightarrow-state-space-models-realizations--discretization-stdcontrollaplace_ss)
4. [Classical control analysis, stability criteria & frequency domain](#4-classical-control-analysis-stability-criteria--frequency-domain-stdcontrolanalysis)
5. [Industrial PID controllers, auto-tuners & classical compensators](#5-industrial-pid-controllers-auto-tuners--classical-compensators-stdcontrolpid)
6. [Modern state-space controller & observer designs](#6-modern-state-space-controller--observer-designs-stdcontrolstatespace_design)
7. [Model reduction, robust H2/Hinf/mu, MPC, nonlinear & system ID](#7-model-reduction-robust-h_2h_inftymu-mpc-nonlinear--system-id-stdcontroladvanced)
8. [Formal real-time control state machine & sampled-data pipelines](#8-formal-real-time-control-state-machine-stmac--sampled-data-pl-pipelines)
9. [Complete `$export` surface & worked end-to-end examples](#9-complete-export-surface--worked-end-to-end-control-examples)
10. [Edge cases, real-time ownership, determinism & benchmark guidance](#10-edge-cases-real-time-ownership-determinism--benchmark-guidance)
11. [Migration table (python-control / MATLAB / SciPy -> Vetra)](#11-migration-table-python-control--matlab--scipy--slycot--c--c--java--rust---vetra)


---

# 1. PACKAGE MANIFEST (`$pkg`), ARCHITECTURE & CROSS-LIBRARY DEPENDENCY BRIDGES (`$std::control::deps`)

```text
+----------------------------------------------------------------------------------------------------------+
|  std-control Package Architecture ($default Scope -> Linalg/Transforms/Signals/AdvMath + $stmac + $pl)   |
|                                                                                                          |
|  [External Dependencies ($pkg.$dependencies)]                                                            |
|   ├── $std::transforms : LaplaceRational, LaplaceSolver (Talbot/Stehfest/Weeks), ZRational, Discretize   |
|   ├── $std::signals    : ConvolveEngine (1D/Cont/OLS/OLA/UPOLS/NUPOLS), LinearStateSpace, EKF/UKF/LPV    |
|   ├── $std::linalg     : Mat/Vec, SylvesterLyapunovSolver (CARE/DARE/Lyap/Sylv), Decompositions (QZ/SVD) |
|   └── $std::advmath    : OdeSolver (RK45/BDF/Radau), PolyRootSolver (Aberth), SciPyOptimizeSuite (QP/SQP)|
|         │                                                                                                |
|         ▼                                                                                                |
|  [$std::control Sub-Namespaces]                                                                          |
|   ├── ::deps              : ControlConvolutionBridge, ControlTransformBridge (Impulse/Poly/Laplace/Z)    |
|   ├── ::tf                : SISO/MIMO TransferFunction, ZPK, FRD, Padé Delay, LFT/Redheffer, Mason Gain  |
|   ├── ::laplace_ss        : H(s)/H(z) <-> StateSpaceSystem & Descriptor E*dx (CCF/OCF/Modal/Jordan/Bal)  |
|   ├── ::analysis          : Step/Impulse/Lsim, Routh-Hurwitz, Jury, Kharitonov, Bode/Nyquist/RLocus, RGA |
|   ├── ::pid               : 1-DOF/2-DOF Anti-Windup PID, 8 Auto-Tuners, Lead/Lag, Smith Predictor, IMC   |
|   ├── ::statespace_design : Ctrb/Obsv/Kalman Decomp, Acker/Kautsky-Nichols, LQR/LQI, Luenberger/DOB/LQG |
|   └── ::advanced          : Balred/HankelMR, H2/Hinf/Mu-Syn, Linear/Nonlinear MPC, SMC/MRAC/CBF, N4SID   |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Declarative `$pkg` Manifest & Sub-Namespace Affinity

| Sub-Namespace | Primary Responsibilities | Primary Dependency & Hardware Affinity |
| :--- | :--- | :--- |
| **`$std::control::deps`** | Explicit bridges for `ConvolveEngine` impulse/disturbance convolution & polynomial arithmetic (`$std::signals`), and Laplace/$Z$/Tustin/ZOH transforms (`$std::transforms`) | `$std::transforms` + `$std::signals` / `$tier0_cache` |
| **`$std::control::tf`** | SISO/MIMO `TransferFunction`, `ZeroPoleGain`, `FrequencyResponseData`, transport delays, `pade`, algebraic block ops, `connect`, `lft`, `redheffer_star`, `MasonGainEngine` | `$std::linalg` Poly/Mat + `$std::signals::convolve` |
| **`$std::control::laplace_ss`** | Bi-directional `LaplaceRational`/`ZRational`/`tf`/`zpk` $\leftrightarrow$ `StateSpaceSystem`/`DescriptorStateSpace`, `CCF`/`OCF`/`Modal`/`Jordan`/`Gilbert`/`Balanced`/`Wolovich`, `markov_to_ss`, `c2d`/`d2c`/`d2d` | `$std::transforms::laplace` + `$std::signals::statespace` |
| **`$std::control::analysis`** | `step`/`impulse`/`initial`/`lsim`, `step_info`, $K_p/K_v/K_a$, `routh_hurwitz`, `jury_test`, `kharitonov_test`, `lyapunov_stability_cert`, `bode`, `nyquist`, `nichols`, `rlocus`, `allmargin`, Gang of Four/Six, `h2_norm`, `hinfinity_norm`, `rga` | `$std::linalg` Eigen/Schur + `$std::advmath::roots` |
| **`$std::control::pid`** | `PidController` (Parallel/ISA/Series), `Pid2DofController`, derivative filter, back-calc/clamp/incremental anti-windup, bumpless transfer, 8 `PidTuner` methods + Relay auto-tune, Lead/Lag/Notch, `SmithPredictor`, `IMC`, `CascadeControlLoop` | `$tier0_cache` / Real-Time Deterministic FPU |
| **`$std::control::statespace_design`** | `ctrb`/`obsv`/Gramians/`PBH`/`kalman_decompose`, `acker`/`place_kn`/`assign_eigenstructure`, `lqi`/prefilter, `lqr`/`dlqr`/`lqt`/`lqr_finite_horizon`, Full & Reduced-Order `LuenbergerObserver`, `DOB`/`ESO`/`ADRC`, `KalmanFilterSS`/`lqe`/`dlqe`, `lqg`/`lqg_ltr` | `$std::linalg::SylvesterLyapunovSolver` + BLAS |
| **`$std::control::advanced`** | `balred`/`hankelmr`/`modred`, `h2syn`/`hinfsyn`/`mixsyn`/`ncfsyn`/`mussv`/`diskmargin`, Condensed/Sparse/Nonlinear `MPC`, `SMC`/`SuperTwisting`/`Backstepping`/`MRAC`/`LPV`/`CLF-CBF-QP`/`ILC`, `SysId` (`ARX`/`ARMAX`/`N4SID`/`ERA`/`DMDc`/`SINDy`) | `$std::advmath::optimize` QP/SQP + `$std::linalg` SVD |

```vetra
$pkg: {
    $name: "std-control",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, Control Theory & Dynamical Systems Group"],
    $license: "Apache-2.0",

    $dependencies: {
        "std-transforms": "$default",  # LaplaceRational, LaplaceSolver, ZRational, ZTransformSolver, DiscretizeMethod, FftPlan
        "std-signals":    "$default",  # ConvolveEngine, PartitionedConvolverPl, LinearStateSpace, NonlinearLocalizer, EKF/UKF
        "std-linalg":     "$default",  # Mat, Vec, Decompositions (eig/schur/qz/svd/qr), SylvesterLyapunovSolver (CARE/DARE)
        "std-advmath":    "$default",  # OdeSolver (RK45/BDF/Radau), PolyRootSolver, SciPyOptimizeSuite (QP/SQP), Dual64
        "std-math":       "$default",  # Complex64, expm, trig & elementary scalars
        "std-science":    "$default",  # Optional SI physical plant units & electromechanical models
        "std-routines":   "$default",  # Deterministic $pl / $pipeline sampled-data control loops
        "std-flowchart":  "$default"   # $stmac finite-state-machine safety interlocks & mode transitions
    },

    $prelude_exports: {
        "$std::control": {
            "deps":              "$std::control::deps",
            "tf":                "$std::control::tf",
            "laplace_ss":        "$std::control::laplace_ss",
            "analysis":          "$std::control::analysis",
            "pid":               "$std::control::pid",
            "statespace_design": "$std::control::statespace_design",
            "advanced":          "$std::control::advanced"
        }
    }
}

at $env:$path::$default <- "std.control" get .
at $env:$path::$default <- "std.transforms" get { "LaplaceRational", "LaplaceSolver", "ZRational", "ZTransformSolver", "DiscretizeMethod" }
at $env:$path::$default <- "std.signals" get { "ConvolveEngine", "PartitionedConvolverPl", "LinearStateSpace", "NonlinearStateSpace", "GainScheduledMesh", "NonlinearLocalizer" }
at $env:$path::$default <- "std.linalg" get { "Mat", "Vec", "SylvesterLyapunovSolver", "Decompositions" }
at $env:$path::$default <- "std.advmath" get { "OdeSolver", "PolyRootSolver", "SciPyOptimizeSuite" }
```

## 1.2 Explicit Transformation & Convolution Dependency Bridges (`$std::control::deps`)

```vetra
@error_band("E12220..E12239")
$enum: ControlDomainError : u16 {
    ERR_CONTROL_DOMAIN_DIMENSION_MISMATCH            = 12220,   # legacy DimensionMismatch
    ERR_CONTROL_DOMAIN_NON_PROPER_TRANSFER_FUNCTION  = 12221,   # legacy NonProperTransferFunction
    ERR_CONTROL_DOMAIN_ALGEBRAIC_LOOP_SINGULAR       = 12222,   # legacy AlgebraicLoopSingular: I - D1*D2 (or I + G(inf)H(inf)) singular in feedback/connect
    ERR_CONTROL_DOMAIN_UNCONTROLLABLE_SYSTEM         = 12223,   # legacy UncontrollableSystem
    ERR_CONTROL_DOMAIN_UNOBSERVABLE_SYSTEM           = 12224,   # legacy UnobservableSystem
    ERR_CONTROL_DOMAIN_RICCATI_NO_STABILIZING_SOLUTION = 12225, # legacy RiccatiNoStabilizingSolution (also used for "RiccatiSolutionFailed")
    ERR_CONTROL_DOMAIN_LMI_OR_QP_INFEASIBLE          = 12226,   # legacy LmiOrQpInfeasible
    ERR_CONTROL_DOMAIN_DELAY_EXCEEDS_HORIZON         = 12227,   # legacy DelayExceedsHorizon
    ERR_CONTROL_DOMAIN_UNSTABLE_CLOSED_LOOP          = 12228,   # legacy UnstableClosedLoop
    ERR_CONTROL_DOMAIN_NON_SQUARE_MIMO_REQUIRED      = 12229,   # legacy NonSquareMimoRequired
    ERR_CONTROL_DOMAIN_INVALID_SAMPLE_TIME           = 12230,   # Ts <= 0 where a sampled system is required, or Ts mismatch between blocks
    ERR_CONTROL_DOMAIN_TIMEBASE_MISMATCH             = 12231,   # continuous and discrete blocks combined without c2d/d2c
    ERR_CONTROL_DOMAIN_DESCRIPTOR_INDEX_HIGH         = 12232,   # descriptor system with index >= 2 (impulsive modes) passed to an index-1-only routine
    ERR_CONTROL_DOMAIN_ACTUATOR_LIMITS_INVALID       = 12233,   # u_min > u_max, du_max <= 0, or slew limit incompatible with Ts
    ERR_CONTROL_DOMAIN_HINF_GAMMA_NOT_FOUND          = 12234,   # no stabilising controller for any gamma in [gamma_min, gamma_max]
    ERR_CONTROL_DOMAIN_NONFINITE_INPUT               = 12235,   # NaN/inf in a model matrix, gain or measurement
    ERR_CONTROL_DOMAIN_CANCELLED                     = 12236,   # CancelToken fired in an *_async synthesis
    ERR_CONTROL_DOMAIN_NO_REAL_LOGARITHM             = 12237    # d2c: Ad has eigenvalues on the closed negative real axis (principal logarithm is complex)
}

$cls: "ControlConvolutionBridge" {
    # Wraps $std::signals::convolve (`ConvolveEngine`, `PartitionedConvolverPl`) for control workflows
    $mtd: "polynomial_convolve_mul"(&$arr[float64] p_coeffs, &$arr[float64] q_coeffs) -> $arr[float64] {
        $ret ConvolveEngine::convolve_1d(p_coeffs, q_coeffs, ConvOutputShape::Full, ConvMethod::AutoDispatch);
    }
    $mtd: "polynomial_deconv"(&$arr[float64] num_coeffs, &$arr[float64] den_coeffs) -> ($arr[float64] quotient, $arr[float64] remainder);
    $mtd: "impulse_convolve_response"(&$arr[float64] impulse_h, &$arr[float64] input_u, float64 dt) -> $arr[float64];
    $mtd: "continuous_duhamel_convolve"(ContinuousSignal h_t, ContinuousSignal u_t, &$arr[float64] t_grid) -> $arr[float64] {
        $ret ConvolveEngine::convolve_continuous(h_t, u_t, t_grid, 0.0, t_grid[t_grid.len() - 1u]);
    }
    $mtd: "streaming_plant_filter_pl"(&$arr[float64] fir_kernel, u32 block_size) -> PartitionedConvolverPl;
}

$cls: "ControlTransformBridge" {
    # Wraps $std::transforms::laplace (`LaplaceRational`, `LaplaceSolver`) & z_transform (`ZRational`, `DiscretizeMethod`)
    $mtd: "tf_to_laplace_rational"(const &TransferFunction tf_siso) -> Result[LaplaceRational, ControlDomainError];
    $mtd: "laplace_rational_to_tf"(const &LaplaceRational H_s) -> TransferFunction;
    $mtd: "tf_to_z_rational"(const &TransferFunction tf_disc) -> Result[ZRational, ControlDomainError];
    $mtd: "z_rational_to_tf"(const &ZRational H_z, float64 Ts) -> TransferFunction;
    $mtd: "inverse_laplace_impulse"(const &LaplaceRational H_s, &$arr[float64] t_grid, InvLaplaceMethod method <- InvLaplaceMethod::AnalyticPfeResidues) -> $arr[float64];
    $mtd: "inverse_laplace_transcendental"(Fn[cmplx-float64(cmplx-float64)] F_s_with_delay, &$arr[float64] t_grid, InvLaplaceMethod method <- InvLaplaceMethod::TalbotContour) -> $arr[float64] {
        $ret LaplaceSolver::inverse_numeric(F_s_with_delay, t_grid, method);
    }
    $mtd: "frequency_sweep_fft"(&$arr[float64] impulse_ir, float64 fs_hz) -> ($arr[float64] freq_hz, $arr[cmplx-float64] H_jw);
}
```

## 1.3 Execution classes, sampled-data timing model and budgets

| API group | Class | Timing / allocation contract |
| :--- | :--- | :--- |
| Model construction & algebra (`TransferFunction::siso/mul/add`, `BlockDiagramEngine::*`, `connect_named`) | `COMPUTE` | allocates result in `$tier2_dram`; `O(p m (deg)^2)` |
| Conversions & discretisation (`tf2ss`, `c2d`, `d2c`, `balred`) | `COMPUTE` (`O(n^3)`) | workspace `O(n^2)`, no gate |
| Analysis (`bode`, `nyquist`, `step_response`, `stability_margins`, `routh_hurwitz`, `jury_test`) | `COMPUTE` | `bode`/`nyquist` are `O(N_w n^2)` (Hessenberg-reduced evaluation, `O(n^2)` per frequency); `step_response` `O(N_t n^2)` |
| Heavy synthesis & identification (`hinfsyn`, `h2syn`, `mussv`, `ncfsyn`, `identify_*`, `solve_multiple_shooting`) | `COMPUTE`; `*_async` = `ASYNC` | iterations bounded by `max_iters`; cancellable |
| **Runtime loop objects** (`PidController::update`, `Pid2DofController`, `LuenbergerObserver::step`, `KalmanFilterSS::predict/update_joseph_form`, `DisturbanceObserver::estimate_disturbance`, `SmithPredictor::step`, `ClfCbfQpSafetyFilter::filter_control`) | `COMPUTE`, **hard-real-time safe** | fixed iteration count, no heap allocation, no unbounded loop, no gate; WCET is a documented function of `n`, `m`, `p` (Section 10.2) |
| `MpcController::compute_control` | `COMPUTE`, **soft/firm real-time** | active-set / ADMM QP with a *fixed iteration cap* (`max_qp_iters`, default 50) and warm start from the shifted previous solution; returns the best feasible iterate when the cap is hit (status in the `Result`'s `Ok` payload is never silently success) |
| `*_async` forms and `$pl` sampled-data pipelines | `ASYNC` | released by `$intr_cycle`; handles complete via `$intr` |

A sampled-data loop is a periodic routine: a hardware timer raises an interrupt every `Ts`; the **top-half ISR** only acknowledges the interrupt and releases the loop routine (this acknowledge is the single engine-owned `SYNC-GATE` involved, class "top-half ISR ack"); the control law then runs as a `$nano_routine` (stack-less, `<= 128-512 B` frame) on the `$p0` lane of the `$tc`, so deadlines are met without OS-thread preemption. Sensor reads and actuator writes complete through `$intr` (ADC/DAC DMA end-of-transfer), never by polling. The computational delay (sensor read -> actuator write) is a first-class model parameter: designs that assume zero delay must append `DelayModeler::absorb_input_output_delays` (one-sample delay `z^{-1}` for the standard "read, compute, write at the next tick" implementation).

---

# 2. SISO/MIMO TRANSFER FUNCTIONS, ZPK, FRD, DELAYS & BLOCK DIAGRAMS (`$std::control::tf`)

- **Continuous & Discrete Polynomial Basis**: Represents causal, improper (descriptor-backed), and MIMO rational transfer matrices $G(s) \in \mathbb{C}^{p \times m}$ and $G(z)$ in either descending positive powers of $z$ or DSP negative powers $z^{-1}$ (`PolyVarNotation`), with explicit transport delays $e^{-s \tau_{ij}}$ (`io_delay_matrix`) and Padé approximants $e^{-s\tau} \approx \frac{N_r(-s\tau)}{D_r(s\tau)}$.
- **Topological Block Reduction (`MasonGainEngine`)**: Builds directed signal-flow graphs (nodes, weighted rational edges) and evaluates Mason's Gain Formula $T(s) = \frac{1}{\Delta(s)}\sum_{k} P_k(s)\Delta_k(s)$ automatically enumerating all forward paths, individual feedback loops, and non-touching loop combinations!

```vetra
$enum: TimeDomainKind   { ContinuousTime, DiscreteTime, StaticGain }
$enum: PolyVarNotation  { LaplaceS, DiscreteZ, DiscreteQ, BackwardShiftZInv, DeltaOperator }
$enum: LftPortKind      { LowerLft, UpperLft }

$struct: TimeBase {
    TimeDomainKind kind;
    float64 dt;                             # 0.0 => ContinuousTime; > 0.0 => Ts; -1.0 => unspecified discrete Ts
    PolyVarNotation var_symbol <- PolyVarNotation::LaplaceS;
    $mtd:"is_continuous"() -> bool { $ret $cslf.kind == TimeDomainKind::ContinuousTime; }
    $mtd:"is_discrete"() -> bool { $ret $cslf.kind == TimeDomainKind::DiscreteTime; }
}

$struct: TimeDelaySpec {
    $arr[float64] input_delay;              # Length m (seconds if continuous, integer/fractional samples if discrete)
    $arr[float64] output_delay;             # Length p
    Mat[float64] io_delay_matrix;           # p x m elementwise transport delay matrix tau_{ij}
    bool has_nonzero_delay;
}

$struct: SignalPortSpec {
    $string system_name;
    $list[$string] input_names;             # Length m
    $list[$string] output_names;            # Length p
    $list[$string] state_names;             # Length n (empty for pure TF/ZPK/FRD)
}

$struct: TransferFunction {
    # MIMO [p x m] matrix of descending-power rational polynomials: num[i][j](var) / den[i][j](var)
    u32 num_outputs_p;
    u32 num_inputs_m;
    $arr[$arr[$arr[float64]]] num;          # [p][m][deg_num + 1]
    $arr[$arr[$arr[float64]]] den;          # [p][m][deg_den + 1]
    TimeBase timebase;
    TimeDelaySpec delays;
    SignalPortSpec ports;

    $mtd:"siso"(&$arr[float64] num_coeffs, &$arr[float64] den_coeffs, float64 dt <- 0.0, float64 io_delay <- 0.0) -> TransferFunction;
    $mtd:"mimo"(&$arr[$arr[$arr[float64]]] num_mat, &$arr[$arr[$arr[float64]]] den_mat, float64 dt <- 0.0) -> TransferFunction;
    $mtd:"eval"(cmplx-float64 s_or_z) -> Mat[cmplx-float64];
    $mtd:"freqresp"(&$arr[float64] omega_rad_s) -> $arr[Mat[cmplx-float64]];
    $mtd:"poles"() -> $arr[cmplx-float64];
    $mtd:"zeros"() -> $arr[cmplx-float64];
    $mtd:"dcgain"() -> Mat[float64];
    $mtd:"is_proper"() -> bool;
    $mtd:"relative_degree"() -> Mat[i32]; # deg(den) - deg(num) per (i, j) channel
    $mtd:"minreal"(float64 tol <- 1e-9) -> TransferFunction;
    $mtd:"pade"(u32 order_n <- 3u, Option[u32] num_order <- None) -> TransferFunction;
    $mtd:"to_zpk"() -> ZeroPoleGain;
    $mtd:"to_ss"(SsRealizationKind form <- SsRealizationKind::ControllableCanonical) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"to_laplace_siso"() -> Result[LaplaceRational, ControlDomainError];
    $mtd:"to_z_siso"() -> Result[ZRational, ControlDomainError];
    $mtd:"add"(&TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"sub"(&TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"mul"(&TransferFunction other) -> Result[TransferFunction, ControlDomainError]; # Series cascade G1 * G2
    $mtd:"div"(&TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"inv"() -> Result[TransferFunction, ControlDomainError];
    $mtd:"negate"() -> TransferFunction;
}

$struct: ZeroPoleGain {
    u32 num_outputs_p;
    u32 num_inputs_m;
    $arr[$arr[$arr[cmplx-float64]]] zeros;  # [p][m][nz]
    $arr[$arr[$arr[cmplx-float64]]] poles;  # [p][m][np]
    Mat[float64] gain_K;                    # [p x m] scalar high-frequency gains
    TimeBase timebase;
    TimeDelaySpec delays;
    SignalPortSpec ports;

    $mtd:"siso"(&$arr[cmplx-float64] z, &$arr[cmplx-float64] p, float64 k, float64 dt <- 0.0) -> ZeroPoleGain;
    $mtd:"eval"(cmplx-float64 s_or_z) -> Mat[cmplx-float64];
    $mtd:"to_tf"() -> TransferFunction;
    $mtd:"to_ss"() -> StateSpaceSystem;
    $mtd:"minreal"(float64 tol <- 1e-9) -> ZeroPoleGain;
}

$struct: FrequencyResponseData {
    # Non-parametric empirical MIMO frequency response cube G(j*omega)
    $arr[float64] omega_rad_s;              # Length N_w sorted ascending
    $arr[Mat[cmplx-float64]] fresp;         # Length N_w of [p x m] complex matrices
    TimeBase timebase;
    SignalPortSpec ports;

    $mtd:"from_system"(&TransferFunction sys, &$arr[float64] omega_rad_s) -> FrequencyResponseData;
    $mtd:"from_fft_sweep"(&$arr[float64] excitation_u, &$arr[float64] response_y, float64 fs_hz, u32 nfft <- 4096u) -> FrequencyResponseData;
    $mtd:"eval_interp"(float64 omega) -> Mat[cmplx-float64];
    $mtd:"fit_transfer_function"(u32 num_order, u32 den_order) -> TransferFunction; # Vector Fitting / Levy
}

$cls: "DelayModeler" {
    # Rational Padé & Thiran approximations of continuous/fractional transport delays e^(-s * tau)
    $mtd: "pade_coeffs"(float64 tau_sec, u32 den_order_n, Option[u32] num_order_m <- None) -> ($arr[float64] num, $arr[float64] den);
    $mtd: "pade_tf"(float64 tau_sec, u32 order_n) -> TransferFunction;
    $mtd: "thiran_fractional_delay_z"(float64 delay_samples_D, u32 filter_order_N) -> TransferFunction;
    $mtd: "absorb_input_output_delays"(&StateSpaceSystem sys, u32 pade_order <- 3u) -> StateSpaceSystem;
}

$cls: "BlockDiagramEngine" {
    # Algebraic interconnection of SISO/MIMO TransferFunctions & StateSpaceSystems
    $mtd: "series_tf"(&TransferFunction sys1, &TransferFunction sys2) -> Result[TransferFunction, ControlDomainError];
    $mtd: "parallel_tf"(&TransferFunction sys1, &TransferFunction sys2) -> Result[TransferFunction, ControlDomainError];
    $mtd: "feedback_tf"(&TransferFunction forward_G, &TransferFunction feedback_H, i32 sign <- -1) -> Result[TransferFunction, ControlDomainError];
    $mtd: "series_ss"(&StateSpaceSystem sys1, &StateSpaceSystem sys2) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "parallel_ss"(&StateSpaceSystem sys1, &StateSpaceSystem sys2) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "feedback_ss"(&StateSpaceSystem sys1, &StateSpaceSystem sys2, i32 sign <- -1) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "append_ss"(&$arr[StateSpaceSystem] systems) -> StateSpaceSystem; # Block-diagonal augmentation
    $mtd: "connect_named"(&$arr[StateSpaceSystem] blocks, &$arr[$string] inputs, &$arr[$string] outputs, Option[&$arr[$string]] summation_laws <- None) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "lft"(&StateSpaceSystem M_gen, &StateSpaceSystem Delta_or_K, LftPortKind side <- LftPortKind::LowerLft, u32 nu <- 1u, u32 ny <- 1u) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "redheffer_star"(&StateSpaceSystem P_top, &StateSpaceSystem K_bot, u32 dim_u, u32 dim_y) -> Result[StateSpaceSystem, ControlDomainError];
}

$struct: SignalFlowEdge { $string from_node; $string to_node; TransferFunction gain_tf; }
$struct: MasonGainReport {
    TransferFunction closed_loop_tf;
    $list[$string] forward_paths;
    $list[$string] feedback_loops;
    TransferFunction determinant_delta;
}

$cls: "MasonGainEngine" {
    $mtd: "compute_gain"(&$arr[SignalFlowEdge] graph_edges, $string source_node, $string sink_node) -> Result[MasonGainReport, ControlDomainError];
}
```

## 2.1 Numerical notes: Padé/Thiran delays, conditioning, interconnection and time-base rules

Of the delay approximations, `vetra/vdk/vre/vlib/_base/math/signal/delays.vtra` has the diagonal continuous approximant (orders 1 to 10) and the sampled fractional delay all pass (orders 1 to 20), each returned as coefficient lists; unequal degrees and the transfer function types of section 2 are not built.

**Padé approximation of `e^{-s tau}`** (`DelayModeler::pade_coeffs`, `TransferFunction::pade`): the diagonal `[n/n]` approximant is `N_n(-s tau) / N_n(s tau)` with `N_n(x) = sum_{k=0}^{n} c_k x^k`, `c_k = (2n - k)! n! / ((2n)! k! (n - k)!)`. Examples: `n = 1`: `(1 - s tau/2) / (1 + s tau/2)`; `n = 2`: `(1 - s tau/2 + (s tau)^2/12) / (1 + s tau/2 + (s tau)^2/12)`; `n = 3`: `(1 - s tau/2 + (s tau)^2/10 - (s tau)^3/120) / (1 + s tau/2 + (s tau)^2/10 + (s tau)^3/120)`. The result is **all-pass** (`|P(j omega)| = 1`) with `n` right-half-plane zeros (non-minimum phase), so a Padé-delayed loop carries the same fundamental bandwidth limit as the true delay (`omega_c < ~1/tau`). The phase error of order `n` is below `1 deg` for `omega tau <= ~n`; `n = 3` covers `omega tau <= 3`. Asymmetric `[m/n]` (`num_order != den_order`) trades an improper-free strictly proper delay (`m = n - 1`) for a high-frequency roll-off.

**Thiran fractional delay** (`DelayModeler::thiran_fractional_delay_z`): all-pole `H(z) = z^{-N} D(z^{-1}) ... / D(z)` with `D(z) = sum_{k=0}^{N} (-1)^k C(N, k) prod_{n=0}^{N} (D_s - N + n) / (D_s - N + k + n) z^{-k}`; it is stable iff the delay in samples `D_s > N - 1`, has exactly flat magnitude `|H| = 1`, and maximally flat group delay at `omega = 0`. Preferred for discrete implementations with non-integer sample delays.

**Conditioning rules.** (a) Polynomial TF coefficients lose accuracy for `deg > ~10` (Wilkinson-type root sensitivity): prefer `ZeroPoleGain` or a state-space model for high-order work, and convert TF -> SS with `BalancedGramian` or `ModalDiagonal` realizations instead of the companion form when `n > 8`. (b) `minreal(tol)` cancels pole-zero pairs with `|z - p| < tol * max(1, |p|)`; the tolerance is *relative* and unit-dependent, so use it on dimensionless (scaled) models. (c) `relative_degree[i][j] = deg(den) - deg(num)` per channel: `< 0` marks an improper channel (`ERR_CONTROL_DOMAIN_NON_PROPER_TRANSFER_FUNCTION` in `to_ss` unless routed through `DescriptorStateSpace`).

**Interconnection (`BlockDiagramEngine`) dimension rules.** `series_tf(G1, G2)` = `G2 * G1` with output of `G1` feeding input of `G2`: requires `G1.p == G2.m`. `parallel_tf` requires equal `(p, m)`. `feedback_tf(G, H, sign)` = `G (I - sign G H)^{-1}` (`sign = -1` negative feedback: `G (I + G H)^{-1}`); the loop is **well posed** iff `I + D_G D_H` (D = direct feedthrough / high-frequency gain) is non-singular, otherwise `ERR_CONTROL_DOMAIN_ALGEBRAIC_LOOP_SINGULAR`. `lft` and `redheffer_star` follow the Zhou–Doyle–Glover definitions (`F_l(M, K) = M11 + M12 K (I - M22 K)^{-1} M21`, `F_u(M, Delta) = M22 + M21 Delta (I - M11 Delta)^{-1} M12`). Dimension errors -> `ERR_CONTROL_DOMAIN_DIMENSION_MISMATCH`.

**Time-base rules** (`TimeBase`): `dt = 0` continuous; `dt > 0` sampled with that period; `dt = -1` "discrete, period unspecified" (adopts the other operand's `dt` when combined). Combining continuous with sampled blocks, or two sampled blocks with different `dt`, is `ERR_CONTROL_DOMAIN_TIMEBASE_MISMATCH` (resample explicitly with `d2d`); `Ts <= 0` where a sampled system is required is `ERR_CONTROL_DOMAIN_INVALID_SAMPLE_TIME`. Input/output delays are kept symbolic in `TimeDelaySpec`: frequency responses use the exact `e^{-j omega tau}`, simulation of a continuous delayed plant uses `solve_dde` ([diffeq](std-advanced-math-library.md) Section 3.7) or a Padé state augmentation, and discrete delays of `k` samples are absorbed as `k` extra states (`z^{-k}`).

---

# 3. LAPLACE / $Z$ TRANSFORM $\leftrightarrow$ STATE-SPACE MODELS, REALIZATIONS & DISCRETIZATION (`$std::control::laplace_ss`)

- Implements complete algebraic and numerical conversions between **Laplace / $Z$ Rational Models** (`LaplaceRational`, `ZRational`, `TransferFunction`, `ZeroPoleGain`) and **State-Space Realizations** (`StateSpaceSystem`, `DescriptorStateSpace`):
  - **Controllable Canonical (`CCF`) & Controller Form**: Directly reads characteristic polynomial coefficients $a_0,\dots,a_{n-1}$ into the companion bottom/top row; makes Ackermann/pole-placement explicit.
  - **Observable Canonical (`OCF`) & Observer Form**: Dual transpose companion realization making output injection gain $L$ explicit.
  - **Modal Diagonal & Real-Schur Block Jordan Realization (`ModalDiagonal`, `JordanForm`)**: Decouples physical modes $(\sigma \pm j\omega)$ and handles repeated eigenvalues via Jordan superdiagonal $1$ blocks.
  - **Minimal Gilbert / Ho–Kalman SVD Realization (`MinimalGilbert`, `HoKalman`)**: Extracts minimal state order $n_{\min} = \text{rank}(\mathcal{H})$ directly from MIMO transfer-function residues or Markov parameters $H_k = C A^{k-1} B$!
  - **Balanced Gramian Realization (`BalancedGramian`)**: Equalizes $W_c = W_o = \Sigma = \text{diag}(\sigma_1 \ge \dots \ge \sigma_n)$ for numerically well-conditioned realizations and $H_\infty$-bounded model reduction.
  - **MIMO Block-Companion / Wolovich & Descriptor Realization (`DescriptorStateSpace`: $E\dot{x} = Ax + Bu,\; y = Cx + Du$)**: Handles improper transfer functions ($s$-differentiators / PID without filter / algebraic DAE constraints) via `QZ` generalized eigenvalues!
  - **Resolvent Identity (`ss2laplace`)**: Computes exact MIMO symbolic/rational $H(s) = C (sI - A)^{-1} B + D$ via Faddeev–LeVerrier recursion $M_k = A M_{k-1} + c_{n-k} I$ or determinant adjugates.

```vetra
$enum: SsRealizationKind {
    General, ControllableCanonical, ObservableCanonical,
    ControllerForm, ObserverForm, ModalDiagonal,
    JordanBlock, MinimalGilbert, BalancedGramian, MimoWolovichCompanion
}

$struct: StateSpaceSystem {
    Mat[float64] A;                         # n x n Dynamics matrix
    Mat[float64] B;                         # n x m Input matrix
    Mat[float64] C;                         # p x n Output matrix
    Mat[float64] D;                         # p x m Feedthrough matrix
    u32 num_states_n;
    u32 num_inputs_m;
    u32 num_outputs_p;
    TimeBase timebase;
    TimeDelaySpec delays;
    SignalPortSpec ports;
    Option[Mat[float64]] E_descriptor;      # Optional n x n descriptor matrix (None => E = I)

    $mtd:"create"(Mat[float64] A, Mat[float64] B, Mat[float64] C, Mat[float64] D, float64 dt <- 0.0) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"from_signals_lti"(const &LinearStateSpace lti) -> StateSpaceSystem;
    $mtd:"to_signals_lti"() -> LinearStateSpace;
    $mtd:"is_discrete"() -> bool;
    $mtd:"is_descriptor"() -> bool { $ret $cslf.E_descriptor.is_some(); }
    $mtd:"eval"(cmplx-float64 s_or_z) -> Mat[cmplx-float64]; # C (sE - A)^-1 B + D
    $mtd:"poles"() -> $arr[cmplx-float64];
    $mtd:"tzero"() -> $arr[cmplx-float64]; # MIMO Rosenbrock system-matrix transmission zeros via QZ
    $mtd:"dcgain"() -> Result[Mat[float64], ControlDomainError];
    $mtd:"similarity_transform"(&Mat[float64] T) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"to_tf"() -> TransferFunction;
    $mtd:"to_zpk"() -> ZeroPoleGain;
    $mtd:"to_laplace_matrix"() -> $arr[$arr[LaplaceRational]];
    $mtd:"c2d"(float64 Ts, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold, float64 prewarp_rad_s <- 0.0) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"d2c"(DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold, float64 prewarp_rad_s <- 0.0) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"d2d"(float64 new_Ts, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"minreal"(float64 tol <- 1e-9) -> StateSpaceSystem;
    $mtd:"bind_stmac"($string sm_name) -> $stmac;
    # Zero-allocation single step for sampled-data loops: x_next = A x + B u ; y = C x + D u (discrete systems). Callers pass preallocated outputs.
    $mtd:"advance"(&$arr[float64] x_k, &$arr[float64] u_k, $mut $arr[float64] x_next, $mut $arr[float64] y_k) -> void;   # O(n^2 + n m + p n), COMPUTE
}

$struct: DescriptorStateSpace {
    StateSpaceSystem base_ss;               # Guaranteed E_descriptor.is_some()
    $mtd:"from_improper_tf"(&TransferFunction improper_G) -> DescriptorStateSpace;
    $mtd:"reduce_index1_dae"() -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"generalized_eigenvalues"() -> $arr[cmplx-float64]; # QZ generalized eig(A, E)
}

$cls: "LaplaceStateSpaceEngine" {
    # Exhaustive conversions: Laplace / Z / ZPK <-> State-Space + Discretization
    $mtd: "laplace_to_ss"(const &LaplaceRational H_s, SsRealizationKind form <- SsRealizationKind::ControllableCanonical) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "laplace_matrix_to_ss"(const &$arr[$arr[LaplaceRational]] G_s, SsRealizationKind form <- SsRealizationKind::MinimalGilbert) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "z_rational_to_ss"(const &ZRational H_z, float64 Ts, SsRealizationKind form <- SsRealizationKind::ControllableCanonical) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "tf2ss"(const &TransferFunction sys_tf, SsRealizationKind form <- SsRealizationKind::ControllableCanonical) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "ss2tf"(const &StateSpaceSystem sys_ss) -> TransferFunction;
    $mtd: "ss2laplace"(const &StateSpaceSystem sys_ss, u32 output_i <- 0u, u32 input_j <- 0u) -> Result[LaplaceRational, ControlDomainError];
    $mtd: "faddeev_leverrier_resolvent"(&Mat[float64] A, &Mat[float64] B, &Mat[float64] C, &Mat[float64] D) -> ($arr[Mat[float64]] M_k, $arr[float64] char_poly);
    $mtd: "zpk2ss"(const &ZeroPoleGain sys_zpk, SsRealizationKind form <- SsRealizationKind::ModalDiagonal) -> StateSpaceSystem;
    $mtd: "ss2zpk"(const &StateSpaceSystem sys_ss, u32 input_j <- 0u) -> ZeroPoleGain;
    $mtd: "tf2zpk"(const &TransferFunction sys_tf) -> ZeroPoleGain;
    $mtd: "zpk2tf"(const &ZeroPoleGain sys_zpk) -> TransferFunction;
    $mtd: "markov_parameters"(const &StateSpaceSystem sys_ss, u32 horizon_K) -> $arr[Mat[float64]]; # H_k = C A^(k-1) B
    $mtd: "markov_to_ss_ho_kalman"(&$arr[Mat[float64]] H_markov, Option[u32] target_order <- None, float64 dt <- 0.0) -> StateSpaceSystem;
    $mtd: "c2d_tf"(const &TransferFunction G_s, float64 Ts, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold, float64 prewarp_rad_s <- 0.0) -> TransferFunction;
    $mtd: "d2c_tf"(const &TransferFunction G_z, DiscretizeMethod method <- DiscretizeMethod::BilinearTustin, float64 prewarp_rad_s <- 0.0) -> Result[TransferFunction, ControlDomainError];
}
```

## 3.1 Discretisation methods (`c2d` / `d2c` / `d2d`) and realization rules

| `DiscretizeMethod` | Map / definition | Properties | Failure / notes |
| :--- | :--- | :--- | :--- |
| `ZeroOrderHold` | `A_d = e^{A T}`, `B_d = int_0^T e^{A tau} d tau B`, computed from one matrix exponential of `[[A, B], [0, 0]] T` (Van Loan) | exact for piecewise-constant input; preserves stability; `d2c` is the matrix logarithm | `d2c`: `A_d` with an eigenvalue on the closed negative real axis has no real logarithm -> `ERR_CONTROL_DOMAIN_NO_REAL_LOGARITHM`; `A_d` singular (a pole at `z = 0`) has no logarithm and returns the same error |
| `FirstOrderHold` | triangle-hold (piecewise-linear input): augmented-state exact discretisation using `e^{[[A,B,0],[0,0,I/T],[0,0,0]] T}` | exact for piecewise-linear input; non-causal reconstruction realised with one extra state | the realised model has `n + m` states (minimal-order option projects it back) |
| `BilinearTustin` | `s = (2/T)(z - 1)/(z + 1)`; `A_d = (I - A T/2)^{-1}(I + A T/2)` | maps the open LHP onto the open unit disc (stability preserved exactly), frequency warping `tan(omega_d T/2) = omega_c T/2` | fails if `I - A T/2` singular (pole at `2/T`) |
| `PrewarpedTustin` | `s = omega_0 / tan(omega_0 T/2) * (z - 1)/(z + 1)` | exact frequency match at `omega_0` (`prewarp_rad_s`), e.g. a notch centre | `omega_0 < pi/T` required |
| `MatchedPoleZero` | poles/zeros map by `z = e^{s T}`; finite-gain match at DC (or `prewarp`) ; zeros at infinity go to `z = -1` | preserves pole/zero locations in the `s -> z` sense | not state-space native: goes through `ZeroPoleGain` |
| `ImpulseInvariance` | `H_d(z) = T Z{h(k T)}` | aliasing above `pi/T`; only strictly proper `G` | |

`c2d` with `ZeroOrderHold` for a system with an **input delay** `tau = (d + f) T` (`d` integer samples, `0 <= f < 1`) uses the modified-`z` form: `d` extra states plus a fractional-delay sub-model. Sampling-time guidance: choose `T <= 1 / (10 * omega_bandwidth)`; the library warns (`ERR_CONTROL_DOMAIN_INVALID_SAMPLE_TIME` only for `T <= 0`) via the `control.ts_too_large` profiler tag when the largest pole magnitude satisfies `|p|_max T > 1`.

**Realizations** (`SsRealizationKind`): for `H(s) = (b_{n-1} s^{n-1} + ... + b_0)/(s^n + a_{n-1} s^{n-1} + ... + a_0) + d`: `ControllableCanonical` has `A` = companion with bottom row `[-a_0 ... -a_{n-1}]`, `B = e_n`, `C = [b_0 ... b_{n-1}]`, `D = d`; `ObservableCanonical` is its transpose dual. Companion forms have eigenvalue condition numbers that grow roughly like the Wilkinson polynomial sensitivities (`> 1e8` already at `n = 10`), so they are suitable for pole placement/`acker` with `n <= 6`; `ModalDiagonal` (real block diagonal with `2 x 2` blocks `[[sigma, omega], [-omega, sigma]]`) and `BalancedGramian` are the numerically sound choices. `MinimalGilbert` requires distinct poles; `markov_to_ss_ho_kalman` factors the block Hankel matrix `H = U Sigma V^T`, takes the order from the singular-value gap (or `target_order`) and returns `A = Sigma^{-1/2} U_1^T U_2 Sigma^{1/2}` (shifted Hankel), a minimal and balanced realization of the data. The Faddeev–LeVerrier recursion (`M_0 = I`, `M_k = A M_{k-1} + c_{n-k+1} I`, `c_{n-k} = -tr(A M_{k-1}')/k`) is `O(n^4)` and numerically unstable beyond `n ~ 12`; it exists for exact/rational arithmetic (`ArbitraryMpFloat`, `Fraction`) only.

---

# 4. CLASSICAL CONTROL ANALYSIS, STABILITY CRITERIA & FREQUENCY DOMAIN (`$std::control::analysis`)

Built so far in `vetra/vdk/vre/vlib/_base/math/signal/criteria.vtra`: the Routh table with both special rows (a zero leading entry is replaced by a small number, $10^{-7}$ of the largest coefficient, not by a symbolic limit), the discrete unit circle test by stepping the degree down (equivalent to the Jury conditions, no table returned) and rise time, settling time, overshoot and peak of a sampled step response with a given final value. State space models, discretisation, simulation, gramians and Riccati designs are in `signal/statespace.vtra` and single loop margins in `signal/margins.vtra`; the other contents of this section are not built.

- **Time-Domain Simulation & Step Metrics (`TimeResponseEngine`)**: Computes `step_response`, `impulse_response`, `initial_response`, and `forced_response` (`lsim` via matrix-exponential ZOH/FOH for LTI or `OdeSolver` / `ConvolveEngine` for continuous/delayed plants) plus complete `StepInfoMetrics` and static error constants ($K_p, K_v, K_a$).
- **Exact Algebraic & Uncertain Polynomial Stability (`StabilityEngine`)**:
  - **Routh–Hurwitz Array (`routh_hurwitz`)**: Constructs full table, handles Case 1 (zero leading pivot $\to \varepsilon$ limit) and Case 2 (all-zero row $\to$ auxiliary polynomial derivative exposing symmetric & $j\omega$ imaginary roots), and counts exact RHP poles $Z_+$.
  - **Jury & Bistritz Discrete Stability Tables (`jury_test`, `bistritz_test`)**: Verifies all discrete roots satisfy $|z_k| < 1$.
  - **Kharitonov Interval Robustness (`kharitonov_test`)**: Checks Hurwitz stability across the entire continuous interval family $\sum [ \underline{a}_k, \overline{a}_k ] s^k$ in $O(1)$ by testing the 4 extreme Kharitonov polynomials $K_1(s), K_2(s), K_3(s), K_4(s)$!
  - **Lyapunov Stability Certification**: Solves $A^T P + P A = -Q$ (or $A^T P A - P = -Q$) via `SylvesterLyapunovSolver` and verifies $P \succ 0$ via Cholesky eigenvalues.
- **Frequency-Domain, Root Locus, Norms & MIMO Interaction (`FrequencyControlEngine`)**:
  - `bode`, `nyquist` (with contour indentation around imaginary-axis/origin poles + Cauchy $N = Z - P$ encirclement count), `nichols` (with $M$-circle / $N$-circle grids), `root_locus` / `rlocus` (breakaway/break-in points, asymptote centroid/angles, $j\omega$ crossings, departure/arrival angles), `stability_margins` / `allmargin`, `bandwidth`, **Gang of Four / Six Sensitivity Quartet** ($S, T, PS, CS, S_i, T_i$), **$H_2$ Norm (`h2_norm`)**, **$H_\infty$ Norm (`hinfinity_norm` Bruinsma–Steinbuch Hamiltonian bisection)**, **Hankel Singular Values (`hsvd`)**, and **Bristol Relative Gain Array (`rga`)** + **Niederlinski Index**!

```vetra
$struct: TimeResponseData {
    $arr[float64] time;                     # Length N_t
    Tensor[float64] outputs;                # [p x m x N_t] or [p x N_t]
    Tensor[float64] states;                 # [n x m x N_t] (populated for StateSpaceSystem)
    $arr[float64] inputs;                   # Applied excitation trajectory
}

$struct: StepInfoMetrics {
    float64 rise_time;                      # 10% -> 90% of steady-state value
    float64 settling_time;                  # Time after which |y(t) - y_ss| <= tol * |y_ss|
    float64 settling_min;
    float64 settling_max;
    float64 overshoot_pct;
    float64 undershoot_pct;
    float64 peak;
    float64 peak_time;
    float64 steady_state_value;
}

$struct: StaticErrorConstants {
    u32 system_type_free_integrators;       # Count of open-loop poles at s = 0 (or z = 1)
    float64 Kp_position;                    # lim G(s), s -> 0
    float64 Kv_velocity;                    # lim s*G(s), s -> 0
    float64 Ka_acceleration;                # lim s^2*G(s), s -> 0
    float64 ess_step;
    float64 ess_ramp;
    float64 ess_parabola;
}

$struct: DampingModeEntry {
    cmplx-float64 pole;
    float64 natural_freq_wn_rad_s;
    float64 damping_ratio_zeta;
    float64 time_constant_tau_sec;
}

$struct: RouthHurwitzResult {
    Mat[float64] routh_table;
    bool is_strictly_stable;
    bool has_jw_axis_roots;
    u32 num_rhp_poles;
    u32 num_lhp_poles;
    u32 num_jw_poles;
    $arr[float64] auxiliary_poly_coeffs;
}

$struct: KharitonovResult {
    bool robustly_stable;
    $arr[float64] k1_coeffs; $arr[float64] k2_coeffs;
    $arr[float64] k3_coeffs; $arr[float64] k4_coeffs;
    $arr[bool] k_stable_flags;
}

$struct: StabilityMarginReport {
    float64 gain_margin_linear;             # Inf if no phase crossover
    float64 gain_margin_db;
    float64 phase_margin_deg;
    float64 vector_sensitivity_margin_sm;   # 1 / ||S||_inf (closest distance to -1+0j)
    float64 wcg_rad_s;                      # Phase crossover frequency (angle = -180 deg)
    float64 wcp_rad_s;                      # Gain crossover frequency (|L| = 1)
    float64 delay_margin_sec;               # Max tolerable unmodeled time delay before instability
    bool is_closed_loop_stable;
}

$struct: RootLocusData {
    $arr[float64] gains_k;
    Mat[cmplx-float64] root_branches;       # [N_k x n_poles]
    float64 asymptote_centroid;
    $arr[float64] asymptote_angles_rad;
    $arr[cmplx-float64] breakaway_points;
    $arr[float64] jw_crossings_omega;
    $arr[float64] jw_crossing_gains;
}

$struct: GangOfSixResult {
    TransferFunction S_output;              # (I + P*C)^-1
    TransferFunction T_complementary;       # P*C*(I + P*C)^-1
    TransferFunction PS_load_disturbance;   # P*(I + C*P)^-1
    TransferFunction CS_control_effort;     # C*(I + P*C)^-1
    TransferFunction Si_input_sensitivity;  # (I + C*P)^-1
    TransferFunction Ti_input_comp;         # C*P*(I + C*P)^-1
}

$cls: "TimeResponseEngine" {
    $mtd: "step_response"(const &StateSpaceSystem sys, Option[&$arr[float64]] t_eval <- None, u32 input_idx <- 0u) -> TimeResponseData;
    $mtd: "impulse_response"(const &StateSpaceSystem sys, Option[&$arr[float64]] t_eval <- None, u32 input_idx <- 0u) -> TimeResponseData;
    $mtd: "initial_response"(const &StateSpaceSystem sys, &$arr[float64] x0, Option[&$arr[float64]] t_eval <- None) -> TimeResponseData;
    $mtd: "forced_response"(const &StateSpaceSystem sys, &$arr[float64] t_grid, &Mat[float64] u_traj, Option[&$arr[float64]] x0 <- None) -> TimeResponseData;
    $mtd: "step_info"(&$arr[float64] y_resp, &$arr[float64] t_grid, float64 settling_thresh <- 0.02) -> StepInfoMetrics;
    $mtd: "static_error_constants"(const &TransferFunction open_loop_L) -> StaticErrorConstants;
    $mtd: "damp"(const &StateSpaceSystem sys) -> $arr[DampingModeEntry];
}

$cls: "StabilityEngine" {
    $mtd: "routh_hurwitz"(&$arr[float64] char_poly_desc, float64 epsilon_sub <- 1e-7) -> RouthHurwitzResult;
    $mtd: "jury_test"(&$arr[float64] z_char_poly_desc) -> (bool is_stable, Mat[float64] jury_table);
    $mtd: "bistritz_test"(&$arr[float64] z_char_poly_desc) -> (bool is_stable, u32 outside_unit_circle_count);
    $mtd: "kharitonov_test"(&$arr[float64] poly_min, &$arr[float64] poly_max) -> KharitonovResult;
    $mtd: "lyapunov_stability_cert"(const &StateSpaceSystem sys, Option[&Mat[float64]] Q <- None) -> (bool certified_stable, Mat[float64] P_lyap);
}

$cls: "FrequencyControlEngine" {
    $mtd: "bode"(const &StateSpaceSystem sys, Option[&$arr[float64]] omega <- None, bool dB <- true, bool deg <- true, bool unwrap_phase <- true) -> ($arr[float64] w, Tensor[float64] mag, Tensor[float64] phase);
    $mtd: "nyquist"(const &TransferFunction open_loop_L, &$arr[float64] omega, bool indent_jw_poles <- true) -> ($arr[cmplx-float64] contour_pts, i32 encirclements_N, bool closed_loop_stable);
    $mtd: "nichols"(const &TransferFunction open_loop_L, &$arr[float64] omega) -> ($arr[float64] mag_db, $arr[float64] phase_deg);
    $mtd: "root_locus"(const &TransferFunction open_loop_L, Option[&$arr[float64]] kvect <- None, bool complementary_neg_k <- false) -> RootLocusData;
    $mtd: "stability_margins"(const &TransferFunction open_loop_L) -> StabilityMarginReport;
    $mtd: "allmargin"(const &TransferFunction open_loop_L) -> $list[StabilityMarginReport];
    $mtd: "bandwidth"(const &TransferFunction closed_loop_T, float64 db_drop <- -3.0) -> float64;
    $mtd: "gang_of_six"(const &TransferFunction plant_P, const &TransferFunction ctrl_C) -> Result[GangOfSixResult, ControlDomainError];
    $mtd: "h2_norm"(const &StateSpaceSystem sys) -> Result[float64, ControlDomainError];
    $mtd: "hinfinity_norm"(const &StateSpaceSystem sys, float64 rel_tol <- 1e-6) -> Result[(float64 gamma_peak, float64 peak_omega), ControlDomainError];
    $mtd: "hankel_singular_values"(const &StateSpaceSystem sys) -> Result[$arr[float64], ControlDomainError];
    $mtd: "rga"(const &TransferFunction mimo_G, float64 omega_rad_s <- 0.0) -> Result[Mat[cmplx-float64], ControlDomainError]; # Bristol Lambda = G o (G^-1)^T (elementwise product)
    $mtd: "niederlinski_index"(const &TransferFunction mimo_G_dc) -> float64;
    $mtd: "pole_zero_map"(const &StateSpaceSystem sys) -> ($arr[cmplx-float64] poles, $arr[cmplx-float64] zeros);
    $mtd: "sigma_response"(const &StateSpaceSystem sys, &$arr[float64] omega) -> Mat[float64];   # singular values of G(j w), [N_w x min(p, m)], descending
    $mtd: "is_stable"(const &StateSpaceSystem sys, float64 margin <- 0.0) -> bool;              # max Re(p) < -margin (continuous) / max |p| < 1 - margin (discrete)
    $mtd: "sensitivity_peak"(const &TransferFunction open_loop_L) -> (float64 Ms, float64 Mt);   # ||S||_inf, ||T||_inf (Ms, Mt <= 2 for classical margins GM >= 2, PM >= 30 deg)
    $mtd: "hinfinity_norm_async"(const &StateSpaceSystem sys, float64 rel_tol <- 1e-6, Option[CancelToken] cancel <- None) -> $handle[Result[(float64, float64), ControlDomainError]];
}
```

## 4.1 Algorithm notes (conventions, formulas, failure modes)

- **Routh–Hurwitz**: for `p(s) = a_0 s^n + a_1 s^{n-1} + ... + a_n` the number of right-half-plane roots equals the number of sign changes in the first column; a zero leading pivot is replaced by `epsilon_sub` (`1e-7` relative) and the limit taken symbolically (sign analysis for `epsilon -> 0+`); an all-zero row signals symmetric root pairs about the origin: the auxiliary polynomial `A(s)` built from the row above is differentiated and its coefficients continue the table, and `A(s)`'s roots (`+-j omega` or real pairs) are reported through `auxiliary_poly_coeffs`/`num_jw_poles`. Necessary condition shortcut: any coefficient `<= 0` (with `a_0 > 0`) already proves instability.
- **Jury test**: `p(z) = a_0 z^n + ... + a_n`, `a_0 > 0`: stable iff `p(1) > 0`, `(-1)^n p(-1) > 0`, `|a_n| < a_0` and the `n - 2` Jury-table conditions `|b_0| > |b_{n-1}|`, ... hold; Bistritz's table is the numerically gentler variant (fewer cancellations).
- **Margins**: `GM = 1 / |L(j omega_pc)|` with `angle L(j omega_pc) = -180 deg`; `PM = 180 deg + angle L(j omega_gc)` with `|L(j omega_gc)| = 1`; **delay margin** `DM = min over gain crossovers of (PM_rad / omega_gc)`; **vector (modulus) margin** `Sm = 1 / ||S||_inf` (the minimum distance of `L(j omega)` to `-1`). Typical acceptability: `GM >= 6 dB`, `PM >= 45 deg`, `Ms <= 1.4..2`.
- **Nyquist criterion**: with `P` open-loop poles in the closed RHP and `N` the number of **clockwise** encirclements of `-1 + 0j` by `L(s)` along the full D-contour (the `jw`-axis from `-j inf` to `+j inf` closed by an infinite semicircle, indented by a semicircle of radius `epsilon` into the RHP around every open-loop imaginary-axis pole), `Z = N + P` closed-loop RHP poles; stable iff `Z = 0`. The result `encirclements_N` of `nyquist()` uses this clockwise-positive convention (the `N = Z - P` form quoted in Section 4's prose is the counter-clockwise-positive spelling of the same theorem).
- **Root locus**: `n` poles, `m` zeros: `n - m` asymptotes with angles `(2 k + 1) 180 deg / (n - m)` and centroid `sigma_a = (sum p_i - sum z_i)/(n - m)`; real-axis segments lie left of an odd number of real poles+zeros; breakaway/break-in points solve `d K(s)/d s = 0` on the real axis (`K(s) = -1/L(s)`); `j omega` crossings follow from the Routh table of `1 + K L(s)`; departure angle from a complex pole `p`: `180 deg - sum angle(p - p_j) + sum angle(p - z_i)`.
- **Time-response details**: `step_info` rise time is 10%-90% of `y_ss`, settling time uses the `settling_thresh` band (default 2%) about `y_ss`, overshoot `100 (peak - y_ss)/|y_ss|` (zero for monotone responses); when `t_eval` is `None` the horizon is `T_end = max(10 / min |Re(p)|, 20 / omega_max)` (capped at `1e6 * Ts`) for stable systems; unstable systems use `5 / max Re(p)`. `lsim`-style `forced_response` uses exact ZOH discretisation for piecewise-constant inputs (FOH for piecewise-linear) so there is no integration error; `OdeSolver` is used only for delayed/nonlinear plants.
- **System norms**: `h2_norm` = `sqrt(trace(B^T W_o B))` = `sqrt(trace(C W_c C^T))` with `W_c`, `W_o` from the Lyapunov equations (continuous: `A W_c + W_c A^T + B B^T = 0`; discrete: `A W_c A^T - W_c + B B^T = 0`); an unstable system returns `Err(ERR_CONTROL_DOMAIN_UNSTABLE_CLOSED_LOOP)`, a continuous system with `D != 0` has infinite `H2` norm and returns `Ok(+inf)`. `hinfinity_norm` uses the Bruinsma–Steinbuch quadratically convergent algorithm on the Hamiltonian `H_gamma = [[A + B R^-1 D^T C, B R^-1 B^T], [-C^T (I + D R^-1 D^T) C, -(A + B R^-1 D^T C)^T]]`, `R = gamma^2 I - D^T D`: `||G||_inf < gamma` iff `H_gamma` has no imaginary-axis eigenvalue (for `gamma > sigma_max(D)`); the peak frequency is returned alongside.
- **RGA / interaction**: `Lambda(omega) = G(j omega) o (G(j omega)^{-1})^T`; rows and columns sum to 1; pairing on diagonal entries close to 1 is preferred and negative steady-state `lambda_ii` means integral action in that loop is destabilising. The Niederlinski index `NI = det G(0) / prod_i g_ii(0)`: `NI < 0` => the pairing is unstable under any decentralized integral control.
- **Failure modes**: improper TF to `step_response` of a `StateSpaceSystem` is impossible (use the descriptor form); `bode` on a model with `jw`-axis poles evaluates exactly on the axis (returns `inf` magnitude), the sweep avoids the exact pole frequency by a relative offset `1e-9`; `nyquist(indent_jw_poles = false)` on such systems yields a contour through infinity.

---

# 5. INDUSTRIAL PID CONTROLLERS, AUTO-TUNERS & CLASSICAL COMPENSATORS (`$std::control::pid`)

Built so far in `vetra/vdk/vre/vlib/_base/math/signal/regulation.vtra`, with parallel gains: the backward difference update of section 5.1 with setpoint weights, limits and a slew limit; the clamping, back calculation and incremental anti windup modes; return from manual operation; the tuning rules of the table below (named by their method in the code) and the ultimate gain from a relay cycle. The observer anti windup mode, other discretisations, series form conversion, identification from recorded oscillations, compensators, the delay predictor and the compound loop structures are not built.

- **Complete PID Topology Coverage**: Ideal/Standard ISA ($K_p(1 + \frac{1}{T_i s} + \frac{T_d s}{\frac{T_d}{N}s + 1})$), Parallel ($K_p + \frac{K_i}{s} + \frac{K_d s}{\tau_f s + 1}$), Series/Interacting, **2-DOF PID** with setpoint weighting $(b, c)$, **Derivative-on-Measurement** & **Proportional-on-Measurement** (zero kick on step setpoints), **Anti-Windup** (`BackCalculation` tracking time $T_t$, `ConditionalClamping`, `ObserverApproach`, `IncrementalVelocityForm`), **Bumpless Manual $\leftrightarrow$ Auto Mode Switching**, Output Rate Slew Limiter, and **8 Industrial Tuning Engines** (`ZieglerNicholsOpenLoop`, `ZieglerNicholsUltimateGain`, `CohenCoon`, `TyreusLuyben`, `ChienHronesReswick`, `IMC_Skogestad`, `AMIGO`, `RelayFeedbackAutoTune` Åström–Hägglund limit-cycle identification).
- **Process & Frequency Compensators**: `PhaseLead`, `PhaseLag`, `LeadLagCompensator`, `NotchCompensator`, `WashoutFilter`, **`SmithPredictor`** (eliminates dead-time $e^{-s\tau}$ from feedback characteristic equation $1 + C(s)G_0(s)$!), **`InternalModelController` (`IMC`)**, **`FeedforwardController`**, **`CascadeControlLoop`**, **`OverrideSelectorControl`**, and **`SplitRangeControl`**.

```vetra
$enum: PidForm             { Parallel, StandardISA, SeriesInteracting, Ideal2DOF }
$enum: AntiWindupMode      { None, ConditionalClamping, BackCalculation, ObserverApproach, IncrementalVelocity }
$enum: PidDiscretizeMethod { ForwardEuler, BackwardEuler, TrapezoidalTustin, MatchedZ }
$enum: PidTuningRule       {
    ZieglerNicholsOpenLoop, ZieglerNicholsClosedLoop, CohenCoon,
    TyreusLuyben, ChienHronesReswick0Pct, ChienHronesReswick20Pct,
    IMC_SkogestadSIMC, AMIGO_AstromHagglund
}

$struct: PidGains {
    PidForm form <- PidForm::Parallel;
    float64 kp; float64 ki; float64 kd;
    float64 filter_N <- 20.0;               # Derivative filter divisor Tf = Td / N (or 1/tau_f)
    float64 setpoint_weight_b <- 1.0;       # 2-DOF proportional setpoint weight in [0, 1]
    float64 setpoint_weight_c <- 0.0;       # 2-DOF derivative setpoint weight (0.0 => deriv on measurement!)
    float64 u_min <- -1e9;
    float64 u_max <- 1e9;
    float64 du_max_per_sec <- 1e9;          # Actuator slew-rate limit
    float64 tracking_time_Tt <- 1.0;        # Back-calculation anti-windup constant
    AntiWindupMode anti_windup <- AntiWindupMode::BackCalculation;
    PidDiscretizeMethod disc_method <- PidDiscretizeMethod::TrapezoidalTustin;
}

$cls: "PidController" {
    $field: PidGains gains;
    $field: float64 sample_period_Ts;
    $field: float64 integral_state;
    $field: float64 deriv_filter_state;
    $field: float64 prev_error;
    $field: float64 prev_measurement;
    $field: float64 prev_output;
    $field: bool is_manual_mode;

    $mtd: "create"(PidGains gains, float64 Ts) -> PidController;
    $mtd: "update"(float64 setpoint_r, float64 measurement_y, float64 ff_bias <- 0.0) -> float64;
    $mtd: "bumpless_transfer_to_auto"(float64 current_manual_u, float64 current_r, float64 current_y) -> void;
    $mtd: "to_tf"() -> TransferFunction;
    $mtd: "to_ss"() -> StateSpaceSystem;
    $mtd: "reset"() -> void;
}

$cls: "Pid2DofController" {
    # Explicit 2-DOF transfer realization C_fb(s) and C_ff(s) with independent setpoint tracking vs disturbance rejection
    $field: PidGains gains;
    $mtd: "to_two_port_tf"() -> (TransferFunction ref_channel_Cr, TransferFunction meas_channel_Cy);
    $mtd: "to_ss"() -> StateSpaceSystem; # 2 inputs [r, y], 1 output u
}

$struct: FopdtPlantParams { float64 dc_gain_K; float64 time_constant_T; float64 dead_time_L; }

$cls: "PidTuner" {
    $mtd: "tune_from_fopdt"(FopdtPlantParams plant, PidTuningRule rule, float64 imc_tau_c <- 1.0) -> PidGains;
    $mtd: "tune_from_ultimate"(float64 ultimate_gain_Ku, float64 ultimate_period_Tu, PidTuningRule rule <- PidTuningRule::ZieglerNicholsClosedLoop) -> PidGains;
    $mtd: "identify_fopdt_step"(&$arr[float64] step_y, &$arr[float64] t_grid, float64 step_du) -> FopdtPlantParams;
    $mtd: "relay_feedback_autotune"(float64 relay_amp_d, float64 hysteresis_eps, &$arr[float64] y_osc, float64 Ts) -> (float64 Ku, float64 Tu, PidGains tuned);
    $mtd: "loop_shape_optimize"(const &TransferFunction plant_P, float64 target_wcp, float64 target_pm_deg <- 60.0) -> PidGains;
}

$cls: "ClassicalCompensators" {
    $mtd: "phase_lead_design"(float64 phase_boost_deg, float64 center_omega_rad_s, float64 dc_gain <- 1.0) -> TransferFunction;
    $mtd: "phase_lag_design"(float64 zero_omega_rad_s, float64 attenuation_beta, float64 dc_gain <- 1.0) -> TransferFunction;
    $mtd: "lead_lag"(float64 z_lead, float64 p_lead, float64 z_lag, float64 p_lag, float64 gain <- 1.0) -> TransferFunction;
    $mtd: "notch_compensator"(float64 w0_rad_s, float64 zeta_zero, float64 zeta_pole) -> TransferFunction;
    $mtd: "washout_highpass"(float64 tau_w_sec) -> TransferFunction;
}

$cls: "SmithPredictor" {
    # Cancels dead-time e^(-tau*s) from loop characteristic polynomial: u -> C_primary -> G_model*(1 - e^(-tau*s))
    $field: PidController primary_ctrl;
    $field: TransferFunction delay_free_model_G0;
    $field: float64 modeled_dead_time_sec;
    $field: TransferFunction robustness_filter_F;
    $mtd: "step"(float64 setpoint_r, float64 measured_y, float64 Ts) -> float64;
}

$cls: "InternalModelController" {
    # Youla / IMC Q-parameterization: C = Q / (1 - Q * G_tilde) with exact invertible/non-invertible Blaschke factorization
    $field: TransferFunction plant_model_tilde;
    $field: TransferFunction lowpass_filter_f;
    $mtd: "synthesize_imc_q"(const &TransferFunction G_tilde, u32 filter_order_r, float64 lambda_tau_c) -> (TransferFunction Q_imc, TransferFunction C_equivalent);
}

$cls: "ProcessLoopTopologies" {
    $mtd: "feedforward_dynamic"(const &TransferFunction disturbance_Gd, const &TransferFunction process_Gp) -> TransferFunction;
    $mtd: "cascade_closed_loop"(const &TransferFunction C_outer, const &TransferFunction C_inner, const &TransferFunction P_inner, const &TransferFunction P_outer) -> TransferFunction;
}
```

## 5.1 PID forms, discrete implementation, anti-windup and tuning-rule table

**Continuous forms** (`PidForm`). Parallel: `u = Kp e + Ki/s e + Kd s/(tau_f s + 1) e`. ISA/standard: `u = Kp (1 + 1/(Ti s) + Td s/((Td/N) s + 1)) e`, so `Ki = Kp/Ti`, `Kd = Kp Td`, `tau_f = Td/N` (default `N = 20`, practical range 8-20). Series/interacting: `u = Kp' (1 + 1/(Ti' s)) (1 + Td' s)` with the exact conversion `Kp = Kp'(1 + Td'/Ti')`, `Ti = Ti' + Td'`, `Td = Ti' Td'/(Ti' + Td')`. **2-DOF**: `u = Kp (b r - y) + Ki/s (r - y) + Kd s/(tau_f s + 1) (c r - y)`; `b in [0, 1]` weights the setpoint in the proportional term, `c = 0` is derivative-on-measurement (no derivative kick on setpoint steps).

**Discrete implementation** (`PidController::update`, zero-allocation, `O(1)`): with sample period `Ts`, derivative on measurement, filtered derivative by the selected `PidDiscretizeMethod` (default `TrapezoidalTustin`; below uses `BackwardEuler` for the derivative state, which is unconditionally stable), tracking-time anti-windup:

```vetra
# Reference algorithm of PidController::update (declared in Section 5). Assumes kp != 0 for the ISA-derived Tf = (kd/kp)/N.
$fn:"pid_update_reference"($mut PidController pc, float64 setpoint_r, float64 measurement_y, float64 ff_bias <- 0.0) -> float64 {
    $var: float64 e <- setpoint_r - measurement_y;
    $var: float64 p <- pc.gains.kp * (pc.gains.setpoint_weight_b * setpoint_r - measurement_y);
    $var: float64 tf <- pc.gains.kd / pc.gains.kp / pc.gains.filter_N;          # Tf = Td / N  (kd = Kp Td)
    # filtered derivative of (c r - y): backward-Euler discretisation of Kd s / (Tf s + 1)
    $var: float64 d_in <- pc.gains.setpoint_weight_c * setpoint_r - measurement_y;
    $var: float64 d <- (tf * pc.deriv_filter_state + pc.gains.kd * (d_in - pc.prev_error)) / (tf + pc.sample_period_Ts);
    $var: float64 u_unsat <- p + pc.integral_state + d + ff_bias;
    $var: float64 u_sat <- clamp(u_unsat, pc.gains.u_min, pc.gains.u_max);
    # slew limit relative to the previous output
    $var: float64 du <- pc.gains.du_max_per_sec * pc.sample_period_Ts;
    u_sat <- clamp(u_sat, pc.prev_output - du, pc.prev_output + du);
    # integrator: Ki e + back-calculation (u_sat - u_unsat)/Tt  (Tt ~ sqrt(Ti Td) classical choice)
    pc.integral_state <- pc.integral_state + pc.sample_period_Ts * (pc.gains.ki * e + (u_sat - u_unsat) / pc.gains.tracking_time_Tt);
    pc.deriv_filter_state <- d;  pc.prev_error <- d_in;  pc.prev_measurement <- measurement_y;  pc.prev_output <- u_sat;
    $ret u_sat;
}
```

The loop has no branches that depend on data except the two saturation clamps (implemented branch-free with `min`/`max`), so the WCET is a constant of about 40 flops. Anti-windup modes: `ConditionalClamping` freezes the integrator while `u_unsat != u_sat` and `e` has the saturation's sign; `BackCalculation` as above (tracking constant `Tt`, rule of thumb `Tt = sqrt(Ti Td)` for PID and `Tt = Ti/2` for PI); `ObserverApproach` runs the integrator through a saturation-aware observer; `IncrementalVelocity` computes `Delta u_k` and saturates the *sum* (windup-free by construction, bumpless on manual/auto switch). **Bumpless transfer** (`bumpless_transfer_to_auto`): presets `integral_state` so that `u_k` equals the last manual output: `I = u_manual - p - d - ff`.

**Tuning rules** (`PidTuningRule`; `K`, `T`, `L` = FOPDT gain, time constant, dead time; `Ku`, `Tu` ultimate gain/period). Gains are `(Kp, Ti, Td)`:

| Rule | P | PI | PID |
| :--- | :--- | :--- | :--- |
| `ZieglerNicholsOpenLoop` | `T/(K L)` | `0.9 T/(K L)`, `Ti = 3.33 L` | `1.2 T/(K L)`, `Ti = 2 L`, `Td = 0.5 L` |
| `ZieglerNicholsClosedLoop` | `0.5 Ku` | `0.45 Ku`, `Ti = Tu/1.2` | `0.6 Ku`, `Ti = Tu/2`, `Td = Tu/8` |
| `TyreusLuyben` (closed-loop, less oscillatory) | | `Ku/3.2`, `Ti = 2.2 Tu` | `Ku/2.2`, `Ti = 2.2 Tu`, `Td = Tu/6.3` |
| `CohenCoon` | | `(1/K)(T/L)(0.9 + L/(12 T))`, `Ti = L (30 + 3L/T)/(9 + 20 L/T)` | `(1/K)(T/L)(4/3 + L/(4T))`, `Ti = L (32 + 6L/T)/(13 + 8L/T)`, `Td = 4L/(11 + 2L/T)` |
| `ChienHronesReswick0Pct` (set-point, 0% overshoot) | `0.3 T/(K L)` | `0.35 T/(K L)`, `Ti = 1.2 T` | `0.6 T/(K L)`, `Ti = T`, `Td = 0.5 L` |
| `ChienHronesReswick20Pct` (set-point, 20% overshoot) | `0.7 T/(K L)` | `0.6 T/(K L)`, `Ti = T` | `0.95 T/(K L)`, `Ti = 1.357 T`, `Td = 0.473 L` |
| `IMC_SkogestadSIMC` (`tau_c` = desired closed-loop time constant) | | `Kp = T/(K (tau_c + L))`, `Ti = min(T, 4 (tau_c + L))` | for second-order lag `T1, T2`: `Td = T2`, `Ti = min(T1, 4(tau_c + L))` (`Tc = L` is the recommended "tight" default) |
| `AMIGO_AstromHagglund` | | `Kp = (0.15/K) + (0.35 - L T/(L + T)^2) T/(K L)`, `Ti = 0.35 L + 13 L T^2/(T^2 + 12 L T + 7 L^2)` | `Kp = (1/K)(0.2 + 0.45 T/L)`, `Ti = (0.4 L + 0.8 T)/(L + 0.1 T) L`, `Td = 0.5 L T/(0.3 L + T)` |

**Relay feedback auto-tune** (Åström–Hägglund): a relay of amplitude `d` with hysteresis `eps` forces a limit cycle of amplitude `a` and period `Tu`; the describing-function estimate is `Ku = 4 d / (pi sqrt(a^2 - eps^2))` (`= 4d/(pi a)` for `eps = 0`), after which `tune_from_ultimate` applies the chosen rule. `relay_feedback_autotune` requires at least 4 stable oscillation periods in `y_osc` and a period-to-period spread below 5%.

**Smith predictor.** For `P(s) = G_0(s) e^{-L s}`: the controller output `u` is fed to the delay-free model `G_0`; the feedback signal is `y + G_0 u (1 - e^{-s L_m})` so that with a perfect model the characteristic equation becomes `1 + C(s) G_0(s) = 0` (delay removed from the loop). The robustness filter `F(s)` (`robustness_filter_F`) is inserted in the prediction path to restore robustness against `L` mismatch: stability margins degrade quickly when `|L_m - L| > ~0.3 L` or for an unstable `G_0`, where the Smith predictor is **not** applicable (use a modified Smith / Watanabe-Ito or MPC).

---

# 6. MODERN STATE-SPACE CONTROLLER & OBSERVER DESIGNS (`$std::control::statespace_design`)

- **Controllability, Observability & Kalman Canonical Decomposition (`StructuralEngine`)**:
  - `ctrb` ($\mathcal{C} = [B, AB, \dots, A^{n-1}B]$) & `obsv` ($\mathcal{O} = [C^T, A^T C^T, \dots]^T$), Controllability/Observability Gramians ($W_c, W_o$ solved via `SylvesterLyapunovSolver`), **Popov–Belevitch–Hautus (PBH) Eigenvector Tests** (`is_stabilizable`, `is_detectable`), Staircase reduction (`ctrbf`, `obsvf`), and full **Kalman 4-Subspace Canonical Decomposition** (`kalman_decompose` partitioning into $co, c\bar{o}, \bar{c}o, \bar{c}\bar{o}$).
- **State-Feedback Controller Designs (`StateFeedbackDesigner` & `ServoTrackDesigner`)**:
  - **`acker` & `place_kn`**: SISO Ackermann's formula and MIMO **Kautsky–Nichols–Van Dooren** robust orthogonal pole assignment minimizing eigenvalue sensitivity $\kappa(V)$!
  - **`lqr` / `dlqr` / `lqr_finite_horizon` / `lqt`**: Optimal Continuous/Discrete Quadratic Regulators (including cross-coupling matrix $N$: $\int (x^T Q x + u^T R u + 2 x^T N u)\,dt$) powered by `SylvesterLyapunovSolver::solve_continuous_are` / `solve_discrete_are`, plus backward finite-horizon Differential Riccati integration!
  - **Integral Action & Servo Tracking (`lqi`, `prefilter_nbar`, `feedforward_nx_nu`)**: Zero steady-state error under constant reference commands and step load disturbances!
- **State-Space Observer & Estimator Designs (`ObserverDesigner` & `OutputFeedbackDesigner`)**:
  - **Full-Order Luenberger Observer (`LuenbergerObserver`)**: Continuous/discrete $\dot{\hat{x}} = (A - LC)\hat{x} + (B - LD)u + Ly$.
  - **Reduced-Order Luenberger Observer (`ReducedOrderObserver` / Gopinath)**: Minimum state order $n - p$ reconstructing only unmeasured state components!
  - **Disturbance Observer (`DisturbanceObserver` / `DOB`) & Extended State Observer (`ExtendedStateObserver` / `ADRC`)**: Augments $\dot{d} = 0$ (lumped unmodeled dynamics + load disturbance) as state $x_{n+1} = d$ and actively cancels $\hat{d}$ in real time!
  - **Kalman Filters (`lqe`, `dlqe`, `KalmanFilterSS`, `EKF`/`UKF` bridge)**: Steady-state Kalman–Bucy / discrete optimal estimator, Joseph-form stabilized covariance update, Information Filter, Square-Root QR filter.
  - **Separation-Principle Regulators (`SeparationPrincipleRegulator`, `lqg`, `lqg_ltr`)**: Combines $(K_c, L_o)$ into output-feedback compensator $K(s)$ with closed-loop eigenvalue separation check and **Doyle–Stein Loop Transfer Recovery (`lqg_ltr`)** recovering target full-state LQR margins!

```vetra
$enum: KalmanSubspaceKind   { ControllableObservable, ControllableUnobservable, UncontrollableObservable, UncontrollableUnobservable }
$enum: GramianKind          { ControllabilityWc, ObservabilityWo }
$enum: LtrRecoveryChannel   { PlantInputRecovery, PlantOutputRecovery }

$struct: KalmanDecompositionResult {
    StateSpaceSystem canonical_sys;
    Mat[float64] transform_T;               # Similarity transformation matrix
    u32 dim_co; u32 dim_c_no; u32 dim_nc_o; u32 dim_nc_no;
    StateSpaceSystem minimal_co_sys;        # Minimal controllable & observable subsystem
}

$struct: LqrSolution {
    Mat[float64] K_gain;                    # State-feedback gain u = -K x (+ N_bar r)
    Mat[float64] P_riccati;                 # Unique stabilizing CARE/DARE solution
    $arr[cmplx-float64] closed_loop_poles;  # eig(A - B*K)
    float64 gain_margin_lower;              # Guaranteed >= 0.5 for standard LQR!
    float64 phase_margin_deg;               # Guaranteed >= 60 deg for standard continuous LQR!
}

$struct: LqeSolution {
    Mat[float64] L_kalman_gain;             # Observer innovation gain
    Mat[float64] P_error_cov;               # Posterior estimation error covariance
    $arr[cmplx-float64] observer_poles;     # eig(A - L*C)
}

$cls: "StructuralEngine" {
    $mtd: "ctrb"(const &Mat[float64] A, const &Mat[float64] B) -> Mat[float64];
    $mtd: "obsv"(const &Mat[float64] A, const &Mat[float64] C) -> Mat[float64];
    $mtd: "gram"(const &StateSpaceSystem sys, GramianKind kind <- GramianKind::ControllabilityWc) -> Result[Mat[float64], ControlDomainError];
    $mtd: "pbh_stabilizable"(const &Mat[float64] A, const &Mat[float64] B, bool discrete <- false) -> (bool ok, $arr[cmplx-float64] uncontrollable_modes);
    $mtd: "pbh_detectable"(const &Mat[float64] A, const &Mat[float64] C, bool discrete <- false) -> (bool ok, $arr[cmplx-float64] unobservable_modes);
    $mtd: "ctrbf"(const &Mat[float64] A, const &Mat[float64] B, const &Mat[float64] C) -> (Mat[float64] Abar, Mat[float64] Bbar, Mat[float64] Cbar, Mat[float64] T, u32 n_ctrl);
    $mtd: "obsvf"(const &Mat[float64] A, const &Mat[float64] B, const &Mat[float64] C) -> (Mat[float64] Abar, Mat[float64] Bbar, Mat[float64] Cbar, Mat[float64] T, u32 n_obsv);
    $mtd: "kalman_decompose"(const &StateSpaceSystem sys, float64 tol <- 1e-9) -> KalmanDecompositionResult;
}

$cls: "StateFeedbackDesigner" {
    $mtd: "acker"(const &Mat[float64] A, const &Mat[float64] B, &$arr[cmplx-float64] desired_poles) -> Result[Mat[float64], ControlDomainError];
    $mtd: "place_kn"(const &Mat[float64] A, const &Mat[float64] B, &$arr[cmplx-float64] desired_poles) -> Result[(Mat[float64] K, float64 cond_V), ControlDomainError];
    $mtd: "assign_eigenstructure"(const &Mat[float64] A, const &Mat[float64] B, &$arr[cmplx-float64] desired_poles, &Mat[cmplx-float64] desired_eigvecs) -> Result[Mat[float64], ControlDomainError];
    $mtd: "lqr"(const &Mat[float64] A, const &Mat[float64] B, const &Mat[float64] Q, const &Mat[float64] R, Option[&Mat[float64]] N <- None) -> Result[LqrSolution, ControlDomainError];
    $mtd: "dlqr"(const &Mat[float64] A, const &Mat[float64] B, const &Mat[float64] Q, const &Mat[float64] R, Option[&Mat[float64]] N <- None) -> Result[LqrSolution, ControlDomainError];
    $mtd: "lqr_finite_horizon"(const &Mat[float64] A, const &Mat[float64] B, const &Mat[float64] Q, const &Mat[float64] R, const &Mat[float64] Q_terminal, &$arr[float64] t_grid) -> $arr[Mat[float64]];
}

$cls: "ServoTrackDesigner" {
    # Integral action & reference feedforward gains (u = -K x + N_bar r  or  u = -Kx x - Ki z)
    $mtd: "prefilter_nbar"(const &StateSpaceSystem sys, const &Mat[float64] K_gain) -> Result[Mat[float64], ControlDomainError];
    $mtd: "feedforward_nx_nu"(const &StateSpaceSystem sys) -> Result[(Mat[float64] N_x, Mat[float64] N_u), ControlDomainError];
    $mtd: "lqi"(const &StateSpaceSystem sys, const &Mat[float64] Q_aug, const &Mat[float64] R) -> Result[LqrSolution, ControlDomainError]; # Augmented [x; z_int]
    $mtd: "lqt_track"(const &StateSpaceSystem sys, const &Mat[float64] Q, const &Mat[float64] R, const &Mat[float64] ref_traj, float64 T_horizon) -> ($arr[Mat[float64]] K_t, $arr[$arr[float64]] v_ff);
}

$cls: "LuenbergerObserver" {
    $field: StateSpaceSystem plant;
    $field: Mat[float64] L_gain;
    $field: $arr[float64] x_hat;
    $mtd: "design_by_poles"(const &StateSpaceSystem sys, &$arr[cmplx-float64] observer_poles) -> Result[LuenbergerObserver, ControlDomainError];
    $mtd: "step"(&$arr[float64] u_k, &$arr[float64] y_k, float64 dt_or_Ts) -> $arr[float64];
    $mtd: "to_observer_ss"() -> StateSpaceSystem; # Inputs: [u; y], Output: x_hat
}

$cls: "ReducedOrderObserver" {
    # Gopinath minimum-order (n - p) observer assuming C = [I_p  0] after coordinate permutation T_perm
    $field: Mat[float64] F_dyn; $field: Mat[float64] G_u; $field: Mat[float64] H_y;
    $field: Mat[float64] L_reduced; $field: Mat[float64] T_state_perm;
    $field: $arr[float64] z_hat;
    $mtd: "design_gopinath"(const &StateSpaceSystem sys, &$arr[cmplx-float64] reduced_poles) -> Result[ReducedOrderObserver, ControlDomainError];
    $mtd: "step"(&$arr[float64] u_k, &$arr[float64] y_k, float64 dt_or_Ts) -> $arr[float64];
}

$cls: "DisturbanceObserver" {
    # Lumped input/output disturbance augmentation + ADRC Linear Extended State Observer (LESO)
    $field: StateSpaceSystem augmented_sys;
    $field: Mat[float64] L_aug;
    $mtd: "design_dob"(const &StateSpaceSystem sys, const &Mat[float64] B_dist, &$arr[cmplx-float64] aug_poles) -> Result[DisturbanceObserver, ControlDomainError];
    $mtd: "design_adrc_eso"(u32 relative_order_r, float64 observer_bw_wo, float64 input_gain_b0) -> DisturbanceObserver;
    $mtd: "estimate_disturbance"(&$arr[float64] u_k, &$arr[float64] y_k, float64 dt) -> ($arr[float64] x_hat, $arr[float64] d_hat);
}

$cls: "KalmanFilterSS" {
    $field: StateSpaceSystem sys;
    $field: Mat[float64] Q_proc_cov; $field: Mat[float64] R_meas_cov;
    $field: Mat[float64] P_cov; $field: $arr[float64] x_hat;
    $mtd: "lqe"(const &Mat[float64] A, const &Mat[float64] G_noise, const &Mat[float64] C, const &Mat[float64] Q, const &Mat[float64] R, Option[&Mat[float64]] N <- None) -> Result[LqeSolution, ControlDomainError];
    $mtd: "dlqe"(const &Mat[float64] A, const &Mat[float64] G_noise, const &Mat[float64] C, const &Mat[float64] Q, const &Mat[float64] R) -> Result[LqeSolution, ControlDomainError];
    $mtd: "predict"(&$arr[float64] u_k) -> void;
    $mtd: "update_joseph_form"(&$arr[float64] y_k) -> ($arr[float64] x_post, $arr[float64] innovation);
}

$cls: "SeparationPrincipleRegulator" {
    # Dynamic output-feedback compensator K(s) combining state-feedback K_c and observer L_o
    $field: StateSpaceSystem compensator_K; # dx_hat = (A - B*K_c - L_o*C + L_o*D*K_c)*x_hat + L_o*y, u = -K_c*x_hat
    $field: $arr[cmplx-float64] controller_poles;
    $field: $arr[cmplx-float64] observer_poles;
    $mtd: "reg"(const &StateSpaceSystem plant, const &Mat[float64] K_c, const &Mat[float64] L_o) -> SeparationPrincipleRegulator;
    $mtd: "lqg"(const &StateSpaceSystem plant, const &Mat[float64] Q_state, const &Mat[float64] R_ctrl, const &Mat[float64] Q_proc, const &Mat[float64] R_meas) -> Result[SeparationPrincipleRegulator, ControlDomainError];
    $mtd: "lqg_ltr"(const &StateSpaceSystem plant, const &Mat[float64] K_or_L_target, float64 recovery_rho_q, LtrRecoveryChannel side <- LtrRecoveryChannel::PlantInputRecovery) -> Result[SeparationPrincipleRegulator, ControlDomainError];
    $mtd: "verify_separation_principle"(const &StateSpaceSystem plant) -> ($arr[cmplx-float64] cl_poles, float64 max_eigen_discrepancy);
}
```

## 6.1 Design formulas, guarantees and rank decisions

- **Rank decisions without `ctrb`/`obsv` matrices**: `kalman_decompose`, `ctrbf`, `obsvf` use the Rosenbrock/Van Dooren staircase algorithm (a sequence of orthogonal transformations with rank decisions by SVD of `n_i x m` blocks against `tol * ||[A B]||`), and `pbh_stabilizable`/`pbh_detectable` test `rank [lambda I - A, B]` only at the unstable eigenvalues (`Re lambda >= 0` continuous, `|lambda| >= 1` discrete). The explicit `ctrb(A, B)` matrix is provided for display and symbolic work; its numerical rank is unreliable for `n > ~8` because `A^k B` columns align with the dominant eigenvector.
- **Gramians**: continuous `A W_c + W_c A^T + B B^T = 0`, `A^T W_o + W_o A + C^T C = 0` (Bartels–Stewart / Hammarling square-root method, `O(n^3)`); discrete `A W_c A^T - W_c + B B^T = 0`. Requires a Hurwitz (Schur) `A`; otherwise `ERR_CONTROL_DOMAIN_UNSTABLE_CLOSED_LOOP`.
- **Pole placement**: Ackermann `K = [0 ... 0 1] C_ctrb^{-1} phi_d(A)` (SISO only; `acker` warns when `cond(C_ctrb) > 1e8`); `place_kn` (Kautsky–Nichols–Van Dooren, method 0 or 1) minimises `cond(V)` of the closed-loop eigenvector matrix, the robust choice for MIMO and `n > 5`; repeated desired poles are allowed up to multiplicity `m` (number of inputs) in `place_kn`. Uncontrollable modes cannot be moved: `ERR_CONTROL_DOMAIN_UNCONTROLLABLE_SYSTEM`.
- **LQR**: minimise `J = int (x^T Q x + u^T R u + 2 x^T N u) dt` (`Q - N R^-1 N^T >= 0`, `R > 0`): solve `A^T P + P A - (P B + N) R^-1 (B^T P + N^T) + Q = 0` for the stabilising `P >= 0` (Schur / Hamiltonian method), `K = R^-1 (B^T P + N^T)`. Discrete (`dlqr`): `P = A^T P A - (A^T P B + N)(R + B^T P B)^-1 (B^T P A + N^T) + Q`, `K = (R + B^T P B)^-1 (B^T P A + N^T)`. Guaranteed (SISO / diagonal `R`, continuous): gain margin `(1/2, inf)`, phase margin `>= 60 deg`, return difference `|1 + K (sI - A)^-1 B| >= 1` — the guarantee does **not** carry to discrete LQR or to LQG. Failure: `(A, B)` not stabilisable or `(Q^{1/2}, A)` not detectable -> `ERR_CONTROL_DOMAIN_RICCATI_NO_STABILIZING_SOLUTION`.
- **Finite-horizon / tracking**: `lqr_finite_horizon` integrates the differential Riccati equation `-dP/dt = A^T P + P A - P B R^-1 B^T P + Q`, `P(T) = Q_f` backwards (stiff-safe via `RadauIIA5`, [diffeq](std-advanced-math-library.md)); `lqt_track` adds the feed-forward `v` from `-dv/dt = (A - B K)^T v + Q r`.
- **LQI**: augment `z' = r - y` giving `[x; z]` with `A_a = [[A, 0], [-C, 0]]`, `B_a = [[B], [-D]]`; solve LQR on `(A_a, B_a, Q_aug, R)`, `u = -K_x x - K_i z`. Requires `rank [[A, B], [C, D]] = n + p` (no transmission zero at the origin) and `m >= p`.
- **Observers**: Luenberger `x_hat' = A x_hat + B u + L (y - C x_hat - D u)`, error dynamics `A - L C`; pole placement by the dual `place_kn(A^T, C^T)`; poles are typically `2..6x` faster than the controller's. Reduced-order (Gopinath) of order `n - p`. **Kalman**: steady-state `lqe`: `A P + P A^T - P C^T R^-1 C P + G Q G^T = 0`, `L = P C^T R^-1`; discrete predict-update with the **Joseph form** `P^+ = (I - K C) P^- (I - K C)^T + K R K^T`, which keeps `P` symmetric positive semi-definite under rounding (the short form `(I - K C) P^-` does not); the square-root (QR) filter propagates `P^{1/2}`. Process-noise matrices must satisfy `Q >= 0`, `R > 0`.
- **Separation principle & LQG/LTR**: the closed-loop spectrum of observer-based state feedback is `eig(A - B K) union eig(A - L C)` exactly (`verify_separation_principle` checks this to `1e-10`); however **LQG has no guaranteed robustness margins** (Doyle 1978), which `lqg_ltr` repairs asymptotically: for plant-input recovery use `Q_filter = Q_0 + rho B V B^T`, `rho -> inf` (recovers the LQR loop `K (sI - A)^-1 B` at the plant input when `G` is minimum phase and `D = 0`); non-minimum-phase plants cannot be recovered at frequencies near RHP zeros.
- **DOB / ADRC (LESO)**: augment the plant with `x_{n+1} = d` (`d' = 0` model); the linear ESO of bandwidth `omega_o` places all `n + 1` observer poles at `-omega_o` (`L = [beta_1 ... beta_{n+1}]` with `beta_i = C(n+1, i) omega_o^i`); the control law cancels `d_hat / b_0`. Typical `omega_o = 3..10 omega_c`; noise sensitivity grows as `omega_o^{n+1}`.

---

# 7. MODEL REDUCTION, ROBUST $H_2/H_\infty/\mu$, MPC, NONLINEAR & SYSTEM ID (`$std::control::advanced`)

- **Model Order Reduction (`ModelReductionEngine`)**: `balred` (`Truncate` vs `MatchDC` singular perturbation residualization with guaranteed $H_\infty$ bound $\|G - G_r\|_\infty \le 2\sum_{k=r+1}^n \sigma_k$), `hankelmr`, `modred`.
- **Optimal & Robust Control (`RobustControlEngine`)**: `augw` (Weighted Generalized LFT Plant $P(s)$), `h2syn`, `hinfsyn` (Glover–Doyle 2-Riccati $\gamma$-bisection), `mixsyn` ($W_1 S / W_2 KS / W_3 T$), `ncfsyn` (McFarlane–Glover coprime factor shaping), `mussv`/`musyn` (Structured Singular Value $\mu$ bounds + $D$-$K$ iteration), `diskmargin` (simultaneous gain/phase robustness disks).
- **Model Predictive Control (`MpcController`, `NonlinearMpc`)**: Condensed & sparse QP MPC powered by `$std::advmath::SciPyOptimizeSuite`, horizon $(N_p, N_c)$, input/slew-rate/output bounds, Soft Slack Penalties, Terminal LQR Cost + Maximal Output Admissible Set, and Multiple-Shooting Nonlinear MPC (`Dual64` auto-diff sensitivities).
- **Nonlinear, Adaptive & Safety-Critical Control (`NonlinearControlEngine`)**: Lyapunov stability & LaSalle certification, Lie Feedback Linearization (bridging `std-signals::linearize`), Sliding Mode (`SMC` + chattering-free `SuperTwistingSOSMC`), Backstepping, MRAC (`MIT` & Lyapunov rules), Gain Scheduling (`LpvGainScheduledController` via `GainScheduledMesh`), **CLF-CBF-QP Safety Filter (`ClfCbfQpSafetyFilter`)**, and Iterative Learning Control (`ILC`).
- **System Identification (`SystemIdentificationEngine`)**: Excitation (`PRBS`, `ChirpSweep`, `Multisine`), Prediction-Error Models (`ARX`, `ARMAX`, `OE`, `BoxJenkins`), Subspace ID (`N4SID`, `MOESP`, `CVA` Hankel SVD), `ERA`/`OKID`, `DMDc`, and `SINDy`.

```vetra
$enum: ReductionMode       { Truncate, MatchDC_SingularPerturb, OptimalHankelNorm }
$enum: SysIdMethod         { ARX, ARMAX, OutputError, BoxJenkins, SubspaceN4SID, SubspaceMOESP, EraOkid, DMDc, SINDy }
$enum: SmcReachingLaw      { ConstantRate, PowerRate, BoundaryLayerTanh, SuperTwistingSOSMC }

$cls: "ModelReductionEngine" {
    $mtd: "balred"(const &StateSpaceSystem sys, u32 reduced_order_r, ReductionMode mode <- ReductionMode::Truncate) -> Result[(StateSpaceSystem G_r, float64 hinf_bound_2sum), ControlDomainError];
    $mtd: "hankelmr"(const &StateSpaceSystem sys, u32 reduced_order_r) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd: "modred"(const &StateSpaceSystem sys, &$arr[u32] eliminated_mode_indices, bool match_dc <- true) -> StateSpaceSystem;
}

$struct: RobustSynthResult {
    StateSpaceSystem controller_K;
    StateSpaceSystem closed_loop_N;
    float64 achieved_gamma_or_mu;
    bool converged;
}

$cls: "RobustControlEngine" {
    $mtd: "augw"(const &StateSpaceSystem plant_G, Option[&TransferFunction] W1_perf <- None, Option[&TransferFunction] W2_ctrl <- None, Option[&TransferFunction] W3_rob <- None) -> StateSpaceSystem;
    $mtd: "h2syn"(const &StateSpaceSystem P_gen, u32 n_meas, u32 n_ctrl) -> Result[RobustSynthResult, ControlDomainError];
    $mtd: "hinfsyn"(const &StateSpaceSystem P_gen, u32 n_meas, u32 n_ctrl, float64 gamma_min <- 0.01, float64 gamma_max <- 1e4, float64 tol <- 1e-4) -> Result[RobustSynthResult, ControlDomainError];
    $mtd: "mixsyn"(const &StateSpaceSystem G, &TransferFunction W1, Option[&TransferFunction] W2 <- None, Option[&TransferFunction] W3 <- None) -> Result[RobustSynthResult, ControlDomainError];
    $mtd: "ncfsyn"(const &StateSpaceSystem G_shaped, float64 factor_rel <- 1.0) -> Result[(StateSpaceSystem K_loop, float64 emax_margin), ControlDomainError];
    $mtd: "mussv"(const &FrequencyResponseData M_delta, &$arr[(u32 blk_r, u32 blk_c, bool is_real)] blk_struct) -> ($arr[float64] mu_upper, $arr[float64] mu_lower);
    $mtd: "diskmargin"(const &TransferFunction L, float64 skew <- 0.0) -> (float64 alpha_disk, float64 gm_low, float64 gm_high, float64 pm_deg);
}

$struct: MpcConstraints {
    $arr[float64] u_min; $arr[float64] u_max;
    $arr[float64] du_min; $arr[float64] du_max;
    $arr[float64] y_min; $arr[float64] y_max;
    float64 soft_slack_rho <- 1e5;
}

$cls: "MpcController" {
    $field: StateSpaceSystem model_d;
    $field: u32 horizon_Np; $field: u32 control_Nc;
    $field: Mat[float64] Q_y; $field: Mat[float64] R_du; $field: Mat[float64] P_terminal;
    $field: MpcConstraints constraints;

    $mtd: "create"(const &StateSpaceSystem discrete_sys, u32 Np, u32 Nc, const &Mat[float64] Q, const &Mat[float64] R, MpcConstraints cons) -> MpcController;
    $mtd: "compute_control"(&$arr[float64] x_curr, &$arr[float64] u_prev, &Mat[float64] y_ref_window) -> Result[($arr[float64] u_opt0, $arr[float64] opt_traj), ControlDomainError];
}

$cls: "NonlinearMpc" {
    $field: NonlinearStateSpace nl_plant;
    $mtd: "solve_multiple_shooting"(&$arr[float64] x0, &Mat[float64] x_ref_traj, u32 Np, float64 dt, Fn[float64(&$arr[float64], &$arr[float64])] stage_cost) -> Result[Mat[float64], ControlDomainError];
}

$cls: "ClfCbfQpSafetyFilter" {
    # Minimizes ||u - u_nom||^2 subject to CBF safety h_dot(x,u) + alpha(h(x)) >= 0 and CLF convergence V_dot <= -gamma*V + delta
    $field: Fn[$arr[float64](&$arr[float64])] lie_Lf_h;
    $field: Fn[Mat[float64](&$arr[float64])] lie_Lg_h;
    $field: Fn[float64(float64)] class_k_alpha;
    $mtd: "filter_control"(&$arr[float64] x_curr, &$arr[float64] u_nominal, float64 barrier_h_val) -> Result[($arr[float64] u_safe, bool filter_active), ControlDomainError];
}

$cls: "NonlinearControlEngine" {
    $mtd: "smc_step"(&$arr[float64] sliding_s, float64 gain_k, float64 boundary_phi, SmcReachingLaw law <- SmcReachingLaw::SuperTwistingSOSMC, float64 dt <- 0.001) -> $arr[float64];
    $mtd: "mrac_lyapunov_update"(&$arr[float64] theta_hat, float64 tracking_err_e, &$arr[float64] regressor_phi, float64 gamma_adapt, float64 dt) -> $arr[float64];
    $mtd: "backstepping_cascade_step"(float64 x1, float64 x2, float64 x1_ref, float64 k1, float64 k2, Fn[float64(float64)] f1, Fn[float64(float64, float64)] f2, float64 g2) -> float64;
    $mtd: "lpv_scheduled_control"(const &GainScheduledMesh lpv_mesh, &$arr[Mat[float64]] K_lqr_cells, &$arr[float64] x_curr, &$arr[float64] theta_sched) -> $arr[float64];
    $mtd: "ilc_trial_update"(&$arr[float64] u_trial_k, &$arr[float64] err_trial_k, const &Mat[float64] Q_learn, const &Mat[float64] L_learn) -> $arr[float64];
}

$cls: "SystemIdentificationEngine" {
    $mtd: "generate_prbs"(u32 length_N, u32 lfsr_bits <- 7u, float64 amplitude <- 1.0) -> $arr[float64];
    $mtd: "identify_arx"(&Mat[float64] u_data, &Mat[float64] y_data, u32 na, u32 nb, u32 nk, float64 Ts) -> TransferFunction;
    $mtd: "identify_subspace"(const &Mat[float64] u_data, const &Mat[float64] y_data, u32 order_n, float64 Ts, SysIdMethod method <- SysIdMethod::SubspaceN4SID) -> (StateSpaceSystem id_sys, $arr[float64] hankel_svs);
    $mtd: "identify_era_okid"(&$arr[Mat[float64]] impulse_or_io_data, u32 order_n, float64 Ts) -> StateSpaceSystem;
    $mtd: "identify_dmdc"(const &Mat[float64] X_snapshots, const &Mat[float64] U_inputs, u32 rank_r, float64 Ts) -> StateSpaceSystem;
    $mtd: "identify_sindy"(const &Mat[float64] X_data, const &Mat[float64] dX_dt, float64 sparsity_lambda <- 0.05) -> Mat[float64];
}
```

## 7.1 Synthesis conditions, formulations and algorithms

- **Balanced truncation / reduction**: `A_r` = leading `r x r` block of the balanced realization (`W_c = W_o = diag(sigma_1 >= ... >= sigma_n)`); stability and `||G - G_r||_inf <= 2 sum_{k > r} sigma_k` (and `>= sigma_{r+1}`) hold for stable `G`; the square-root algorithm (Hammarling factors + SVD of `L_o^T L_c`) avoids forming the possibly ill-conditioned balancing transform. `MatchDC_SingularPerturb` (residualisation) preserves `G(0)` exactly at the cost of high-frequency accuracy; `OptimalHankelNorm` (`hankelmr`, Glover) achieves `||G - G_r||_H = sigma_{r+1}`.
- **`H2` synthesis**: for `P` with `D_11 = 0`, assumptions `(A, B_2)` stabilisable, `(C_2, A)` detectable, no `jw`-axis zeros in `P_12`/`P_21`: the optimal controller is the LQG one (two Riccati equations, `X_2`, `Y_2`).
- **`H-infinity` synthesis** (`hinfsyn`, Doyle–Glover–Khargonekar–Francis, 2-Riccati): a stabilising `K` with `||F_l(P, K)||_inf < gamma` exists iff (i) `H_inf` and `J_inf` Hamiltonians have stabilising solutions `X_inf >= 0`, `Y_inf >= 0` and (ii) `rho(X_inf Y_inf) < gamma^2`; `gamma` is bisected in `[gamma_min, gamma_max]` to relative `tol`; if no `gamma` in the interval satisfies (i)-(ii), `ERR_CONTROL_DOMAIN_HINF_GAMMA_NOT_FOUND`; assumptions on rank of `D_12`, `D_21` and no imaginary-axis zeros are checked first. The central controller is full order (`n_P` states); reduce with `balred`. `mixsyn` solves `|| [W1 S; W2 K S; W3 T] ||_inf < gamma` (classical loop shaping, `W1` low-pass for performance, `W3` high-pass for robustness). `ncfsyn` (McFarlane–Glover) returns `gamma = 1/epsilon_max`; `epsilon_max > 0.3` means good robustness of the shaped plant.
- **Structured singular value** `mu`: `mu_Delta(M) = 1 / min{ sigma_max(Delta) : det(I - M Delta) = 0 }`; `mussv` returns the standard bounds: upper `inf_D sigma_max(D M D^-1)` (convex in `D`, scaling matrices commuting with the block structure `blk_struct`) and a power-iteration lower bound; `musyn` alternates `H-inf` synthesis (K-step) with `D`-scaling fitting (D-step); the iteration may stall at a local optimum (no convergence guarantee). `diskmargin` returns the largest disk of simultaneous gain/phase variation `alpha` with skew `skew` (Seiler et al.).
- **MPC formulation** (`MpcController`): prediction `x_{k+j+1} = A x_{k+j} + B u_{k+j}`, cost `sum_{j=0}^{Np-1} ||y_{k+j} - r||_{Q_y}^2 + ||Delta u_{k+j}||_{R_du}^2 + ||x_{k+Np}||_P^2` with terminal weight `P` from the DARE solution (stability by the terminal-cost argument), control horizon `Nc <= Np` (moves blocked after `Nc`). **Condensed QP**: `min 0.5 U^T H U + f^T U` with `H = Gamma^T Q_bar Gamma + R_bar`, `Gamma` the lower block-triangular impulse-response (Toeplitz) matrix; constraints `u_min <= u <= u_max`, `du_min <= Delta u <= du_max`, `y_min - slack <= y <= y_max + slack` with `slack >= 0` penalised by `soft_slack_rho` (`1e5` default; an exact-penalty weight larger than the largest multiplier keeps constraints satisfied whenever feasible). Recursive feasibility needs a terminal set: the **maximal output admissible set** (Gilbert–Tan) of the closed-loop `x^+ = (A - B K_lqr) x`, computed in at most `~n_c` halfspace tests. Cost per call `O((Nc m)^3)` dense (`~10-100 us` for `Nc m <= 20`), active-set or ADMM with a hard iteration cap and warm start from the shifted previous solution (`u_{k+1|k} = [u_{1|k-1} ... u_{Nc-1|k-1}, u_{Nc-1|k-1}]`).
- **Nonlinear MPC**: direct multiple shooting, `Np` shooting nodes with continuity constraints `s_{j+1} = Phi(s_j, u_j)` (integrated by `RK4` or `RadauIIA5` from [diffeq](std-advanced-math-library.md)), sensitivities by `Dual64` forward AD, solved by SQP (`SLSQP`/`TrustConstr`, [roots-optimize](std-advanced-math-library.md)); real-time iteration scheme performs one SQP step per sampling instant.
- **CLF-CBF-QP**: control barrier function `h(x) >= 0` safe set; the condition `L_f h(x) + L_g h(x) u + alpha(h(x)) >= 0` (`alpha` extended class-K) renders the set forward invariant; the filter solves `min ||u - u_nom||^2 s.t. L_f h + L_g h u + alpha(h) >= 0` (plus a relaxed CLF constraint `L_f V + L_g V u <= -gamma V + delta`). For a **single CBF constraint** the QP has the closed form `u = u_nom + max(0, -(L_f h + L_g h u_nom + alpha(h))) L_g h^T / ||L_g h||^2`, so `filter_control` is `O(m)` branch-light and real-time safe; with several constraints it is solved by a small active-set QP with a fixed iteration cap (`ERR_CONTROL_DOMAIN_LMI_OR_QP_INFEASIBLE` if the constraints conflict, in which case the CBF constraint has priority over the CLF). A relative-degree-2 barrier requires a high-order CBF (HOCBF).
- **Sliding mode**: sliding variable `s`; reaching laws `ConstantRate`: `s' = -k sign(s)`; `PowerRate`: `s' = -k |s|^a sign(s)`, `0 < a < 1`; `BoundaryLayerTanh`: `sign(s) -> tanh(s/phi)` (chattering reduction, loss of finite-time convergence); `SuperTwistingSOSMC`: `u = -k_1 |s|^{1/2} sign(s) + v`, `v' = -k_2 sign(s)` (continuous control, second-order sliding; `k_1 = 1.5 sqrt(C)`, `k_2 = 1.1 C` for disturbance derivative bound `C`).
- **MRAC**: `MIT` rule `theta' = -gamma e phi` (no stability guarantee) vs Lyapunov rule `theta_hat' = -Gamma phi e` + projection/sigma-modification for robustness.
- **System identification**: `PRBS` of `lfsr_bits` bits has period `2^bits - 1` (max-length LFSR taps: 7 bits `x^7 + x^6 + 1`, 9 bits `x^9 + x^5 + 1`); `ARX` is linear least squares on the regressor `[-y_{k-1} ... -y_{k-na}, u_{k-nk} ... u_{k-nk-nb+1}]` (QR, covariance `sigma^2 (Phi^T Phi)^-1`); `ARMAX`/`OE`/`BoxJenkins` are nonlinear prediction-error minimisation (Gauss–Newton with Levenberg–Marquardt damping); **N4SID**: block Hankel matrices of inputs/outputs, oblique projection `O_i = Y_f /_{U_f} W_p`, SVD `O_i = U S V^T` with order `n` from the singular-value gap, `Gamma_i = U_1 S_1^{1/2}`, then `A`, `C` from the shift structure and `B`, `D` by linear least squares; `MOESP` uses orthogonal projection (`RQ` factorisation); `ERA`/`OKID` identify from impulse/Markov parameters; `DMDc` (dynamic mode decomposition with control) fits `X_{k+1} = [A B][X_k; U_k]` by truncated SVD of rank `r`; `SINDy` solves a sparse regression `dX/dt = Theta(X) Xi` by sequentially thresholded least squares (`sparsity_lambda`). Persistent excitation of order `>= n + nb` is required; insufficient excitation produces a rank-deficient `Phi` flagged by `condition_number_est`.

---

# 8. FORMAL REAL-TIME CONTROL STATE MACHINE (`$stmac`) & SAMPLED-DATA `$pl` PIPELINES

- **Strict Invariant**: Every individual state inside `RealTimeControlLoopStateMachine` is declared as a dedicated **`$struct: $state_*`** (`E4001`), governing manual/open-loop operation, bumpless tracking initialization, closed-loop PID/LQR/MPC execution, anti-windup clamping, observer transient convergence, CBF safety barrier overrides, and safe watchdog shutdown.
- The machine uses the guarded-block form (Form G, [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1) with the `finite-state-machines` model. It is stepped once per sampling tick (`clock`); guards read the machine's **input record** `ctrl_in` (a `CtrlLoopInputs` value written by the sampling routine immediately before `clock`; guards are pure). The active-state commit is the engine's single SYNC-GATE; everything else is `COMPUTE`.

> **PENDING CONVENTION (R2-D1-03)**: the conventions do not define how a `$stmac` obtains its external inputs: guards in the corpus read free identifiers. This file uses a single `$var: CtrlLoopInputs ctrl_in` record in the enclosing scope as the machine's input channel (single writer = sampling routine, read by pure guards). The owner of [`state-machines.md`](../../conventions/state-machines.md) must confirm either this capture rule or a typed `$input:` declaration.

```vetra
$struct: CtrlLoopInputs {
    bool sensors_calibrated;
    bool auto_enable_req;
    bool state_observer_enabled;
    float64 innovation_norm;
    bool actuator_saturated;
    bool cbf_barrier_approached;
    bool watchdog_fault;
    bool operator_reset;
}

$struct: $state_ctrl_uninitialized       { u8 id <- 0; bool watchdog_armed; }                                   # "CTRL_UNINITIALIZED"
$struct: $state_ctrl_manual_openloop     { u8 id <- 1; float64 manual_cmd_u; }                                  # "CTRL_MANUAL_OPENLOOP"
$struct: $state_ctrl_bumpless_tracking   { u8 id <- 2; float64 integrator_preloaded; }                          # "CTRL_BUMPLESS_TRACKING"
$struct: $state_ctrl_observer_converging { u8 id <- 3; float64 est_residual_norm; }                             # "CTRL_OBSERVER_CONVERGING"
$struct: $state_ctrl_auto_closedloop     { u8 id <- 4; u64 loop_cycle_count; }                                  # "CTRL_AUTO_CLOSEDLOOP"
$struct: $state_ctrl_antiwindup_clamped  { u8 id <- 5; float64 saturation_excess_du; }                          # "CTRL_ANTIWINDUP_CLAMPED"
$struct: $state_ctrl_cbf_safety_override { u8 id <- 6; float64 barrier_h_margin; }                              # "CTRL_CBF_SAFETY_OVERRIDE"
$struct: $state_ctrl_fault_safe_shutdown { u8 id <- 7; ControlDomainError fault_code; }                          # "CTRL_FAULT_SAFE_SHUTDOWN"

$var: CtrlLoopInputs ctrl_in;      # machine input record (single writer: the sampling routine)

$stmac: ($name <- "RealTimeControlLoopStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_ctrl_uninitialized;

    # Watchdog fault is reachable from every operating state (Form G has no wildcard source, so one edge per state)
    $transition: ($from <- &$state_ctrl_manual_openloop, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_bumpless_tracking, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_observer_converging, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_antiwindup_clamped, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_cbf_safety_override, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (ctrl_in.watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
    $transition: ($from <- &$state_ctrl_uninitialized, $to <- &$state_ctrl_manual_openloop, $guard <- (ctrl_in.sensors_calibrated == true)) {
        $current_state <- &$state_ctrl_manual_openloop;
    }
    $transition: ($from <- &$state_ctrl_manual_openloop, $to <- &$state_ctrl_bumpless_tracking, $guard <- (ctrl_in.auto_enable_req == true)) {
        $current_state <- &$state_ctrl_bumpless_tracking;
    }
    $transition: ($from <- &$state_ctrl_bumpless_tracking, $to <- &$state_ctrl_observer_converging, $guard <- (ctrl_in.state_observer_enabled == true)) {
        $current_state <- &$state_ctrl_observer_converging;
    }
    $transition: ($from <- &$state_ctrl_bumpless_tracking, $to <- &$state_ctrl_auto_closedloop, $guard <- (ctrl_in.state_observer_enabled == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_observer_converging, $to <- &$state_ctrl_auto_closedloop, $guard <- (ctrl_in.innovation_norm < 1e-3)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_antiwindup_clamped, $guard <- (ctrl_in.actuator_saturated == true)) {
        $current_state <- &$state_ctrl_antiwindup_clamped;
    }
    $transition: ($from <- &$state_ctrl_antiwindup_clamped, $to <- &$state_ctrl_auto_closedloop, $guard <- (ctrl_in.actuator_saturated == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_cbf_safety_override, $guard <- (ctrl_in.cbf_barrier_approached == true)) {
        $current_state <- &$state_ctrl_cbf_safety_override;
    }
    $transition: ($from <- &$state_ctrl_cbf_safety_override, $to <- &$state_ctrl_auto_closedloop, $guard <- (ctrl_in.cbf_barrier_approached == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    # Leaving the fault state requires an explicit operator action (never automatic)
    $transition: ($from <- &$state_ctrl_fault_safe_shutdown, $to <- &$state_ctrl_uninitialized, $guard <- (ctrl_in.operator_reset == true)) {
        $current_state <- &$state_ctrl_uninitialized;
    }
}
```

**Semantics.** `ctrl_in.watchdog_fault` is raised by the watchdog `$intr` handler (its top half only sets the flag: ISR acknowledge, SYNC-GATE class); the machine reaches `$state_ctrl_fault_safe_shutdown` at the next tick, whose entry action drives the actuator to its declared safe value (`u_safe`, held in the actuator driver, not computed by the loop). Transition selection follows declaration order within a source state ([`state-machines.md`](../../conventions/state-machines.md) Section 1.7); the fault edges are declared **first**, so a watchdog fault always pre-empts a simultaneous nominal event (`auto_enable_req`, saturation, barrier approach) - the safe default for safety-critical loops. The numeric `id` payloads (0..7) are the codes written to the black-box recorder. Leaving the fault state is never automatic: only `operator_reset` returns the machine to `$state_ctrl_uninitialized`, from where calibration and bumpless start-up repeat.

## 8.1 The sampled-data loop

```vetra
# One tick of a DOB + PID + CBF loop; WCET constant for fixed (n, m, p); no heap allocation (u_out is caller-owned).
$fn: "execute_sampled_control_pipeline"(
    $mut PidController pid, $mut DisturbanceObserver dob, &ClfCbfQpSafetyFilter cbf,
    &$arr[float64] y_stream, &$arr[float64] r_stream, float64 Ts, $mut $arr[float64] u_out
) -> Result[$void, ControlDomainError] {
    $var: float64 u_prev <- 0.0;
    for (k in 0..y_stream.len()) {
        # Stage 1: sense & estimate (observer state x_hat, lumped disturbance d_hat) in L1-resident buffers
        $var: ($arr[float64] x_hat, $arr[float64] d_hat) <-- dob.estimate_disturbance(&[u_prev], &[y_stream[k]], Ts);
        # Stage 2: nominal PID command with disturbance cancellation
        $var: float64 u_nom <- pid.update(r_stream[k], y_stream[k]) - d_hat[0];
        # Stage 3: CLF/CBF safety projection before the actuator write (forward invariance of h(x) >= 0)
        $var: ($arr[float64] u_safe, bool active) <-- cbf.filter_control(&x_hat, &[u_nom], barrier_value(&x_hat))?;
        u_out[k] <- u_safe[0];
        u_prev <- u_safe[0];
    }
    $ret Ok(());
}
```

The three numbered stages map one-to-one onto a `$pl: ($name <- "sampled_control_pl"; $threading <- SISE)` with three `$stage` entries when the loop must be split across two cores (stage 1 on the estimator core, stages 2-3 on the control core); samples then cross stages by the engine's atomic `__pipeline__` slot commit (SYNC-GATE class, not user-callable) with a bounded latency of one pipeline slot (one extra sample of computational delay, which must be included in the plant model, Section 1.3). For hard-real-time single-core use keep the plain `$fn` form released by the timer `$intr_cycle`.

---

# 9. COMPLETE `$export` SURFACE & WORKED END-TO-END CONTROL EXAMPLES

## 9.1 Module `$export` Surface

```vetra
$export: {
    # Dependencies Re-Exported & Bridges ($std::control::deps)
    LaplaceRational, LaplaceSolver, ZRational, ZTransformSolver, DiscretizeMethod, InvLaplaceMethod,
    ConvolveEngine, PartitionedConvolverPl, LinearStateSpace, SylvesterLyapunovSolver, ConvergenceStatus, CancelToken,
    ControlDomainError, ControlConvolutionBridge, ControlTransformBridge,

    # Transfer Functions, ZPK, FRD & Block Diagrams ($std::control::tf)
    TimeDomainKind, PolyVarNotation, LftPortKind, TimeBase, TimeDelaySpec, SignalPortSpec,
    TransferFunction, ZeroPoleGain, FrequencyResponseData, DelayModeler, BlockDiagramEngine,
    SignalFlowEdge, MasonGainReport, MasonGainEngine,

    # Laplace / Z <-> State-Space Realizations & Discretization ($std::control::laplace_ss)
    SsRealizationKind, StateSpaceSystem, DescriptorStateSpace, LaplaceStateSpaceEngine,

    # Analysis, Time/Frequency Responses & Stability ($std::control::analysis)
    TimeResponseData, StepInfoMetrics, StaticErrorConstants, DampingModeEntry,
    RouthHurwitzResult, KharitonovResult, StabilityMarginReport, RootLocusData, GangOfSixResult,
    TimeResponseEngine, StabilityEngine, FrequencyControlEngine,

    # PID & Classical Compensators ($std::control::pid)
    PidForm, AntiWindupMode, PidDiscretizeMethod, PidTuningRule, PidGains,
    PidController, Pid2DofController, FopdtPlantParams, PidTuner, ClassicalCompensators,
    SmithPredictor, InternalModelController, ProcessLoopTopologies,

    # Modern State-Space Controllers & Observers ($std::control::statespace_design)
    KalmanSubspaceKind, GramianKind, LtrRecoveryChannel, KalmanDecompositionResult,
    LqrSolution, LqeSolution, StructuralEngine, StateFeedbackDesigner, ServoTrackDesigner,
    LuenbergerObserver, ReducedOrderObserver, DisturbanceObserver, KalmanFilterSS,
    SeparationPrincipleRegulator,

    # Advanced Control, Robust, MPC, Nonlinear & SysId ($std::control::advanced)
    ReductionMode, SysIdMethod, SmcReachingLaw, RobustSynthResult, MpcConstraints,
    ModelReductionEngine, RobustControlEngine, MpcController, NonlinearMpc,
    ClfCbfQpSafetyFilter, NonlinearControlEngine, SystemIdentificationEngine,

    # Real-Time State Machine & Pipeline
    $state_ctrl_uninitialized, $state_ctrl_manual_openloop, $state_ctrl_bumpless_tracking,
    $state_ctrl_observer_converging, $state_ctrl_auto_closedloop, $state_ctrl_antiwindup_clamped,
    $state_ctrl_cbf_safety_override, $state_ctrl_fault_safe_shutdown,
    CtrlLoopInputs, RealTimeControlLoopStateMachine, execute_sampled_control_pipeline, pid_update_reference
};
```

## 9.2 Example 1 — Laplace $H(s)$ with Transport Delay $\to$ Padé + `laplace_to_ss` + Routh–Hurwitz + Bode/Nyquist Margins

```vetra
at $env:$path::$default <- "std.control" get .
at $env:$path::$default <- "std.transforms.laplace" get { "LaplaceRational", "LaplaceRocKind", "InvLaplaceMethod" }

# 1. Start from a continuous LaplaceRational plant from $std::transforms: G0(s) = 2 / (s^2 + 3s + 2)
$var: LaplaceRational G_lap <- LaplaceRational {
    num_coeffs <- [2.0], den_coeffs <- [1.0, 3.0, 2.0],
    roc_kind <- LaplaceRocKind::RightHalfPlane
};

# 2. Lift into TransferFunction with 0.25s transport delay, apply 3rd-order Padé, convert Laplace -> Balanced State-Space!
$var: TransferFunction G_base <- ControlTransformBridge::laplace_rational_to_tf(G_lap);
$var: TransferFunction P_delay <- DelayModeler::pade_tf(0.25, 3u);
$var: TransferFunction G_pade <- BlockDiagramEngine::series_tf(G_base, P_delay).unwrap();
$var: StateSpaceSystem ss_bal <- LaplaceStateSpaceEngine::tf2ss(G_pade, SsRealizationKind::BalancedGramian).unwrap();

# 3. Verify algebraic stability via Routh-Hurwitz & extract Bode / Nyquist margins + step metrics
$var: RouthHurwitzResult routh <- StabilityEngine::routh_hurwitz([1.0, 3.0, 2.0], 1e-7);
$var: StabilityMarginReport margins <- FrequencyControlEngine::stability_margins(G_pade);
$var: TimeResponseData step_out <- TimeResponseEngine::step_response(ss_bal, None, 0u);
$var: StepInfoMetrics step_metrics <- TimeResponseEngine::step_info(&step_out.outputs.slice_row(0u), &step_out.time, 0.02);
assert_true(routh.is_strictly_stable && margins.gain_margin_linear > 2.0);   # L = G_pade: |L| < 1 for all w > 0 (no gain crossover, PM = inf); phase crossover near 3.3 rad/s gives GM ~ 6.7
```

## 9.3 Example 2 — 2-DOF Anti-Windup PID + Smith Predictor + Convolution Disturbance Propagation (`$std::signals`)

```vetra
at $env:$path::$default <- "std.control" get .

# 1. Identify FOPDT reaction curve -> tune IMC Skogestad PID with back-calculation anti-windup & N=20 deriv filter
$var: FopdtPlantParams proc <- FopdtPlantParams { dc_gain_K <- 1.8, time_constant_T <- 12.0, dead_time_L <- 2.5 };
$var: PidGains imc_gains <- PidTuner::tune_from_fopdt(proc, PidTuningRule::IMC_SkogestadSIMC, 3.0);
imc_gains.u_min <- -10.0; imc_gains.u_max <- 10.0; imc_gains.anti_windup <- AntiWindupMode::BackCalculation;

$var: PidController pid_ctrl <- PidController::create(imc_gains, 0.05);
$var: TransferFunction G0 <- TransferFunction::siso([1.8], [12.0, 1.0], 0.0, 0.0);
$var: SmithPredictor smith <- SmithPredictor {
    primary_ctrl <- pid_ctrl, delay_free_model_G0 <- G0,
    modeled_dead_time_sec <- 2.5, robustness_filter_F <- TransferFunction::siso([1.0], [1.5, 1.0], 0.0, 0.0)
};

# 2. Propagate sensor disturbance through closed-loop impulse response using $std::signals::convolve (`ControlConvolutionBridge`)
$var: $arr[float64] t_grid_sec <- linspace(0.0, 120.0, 2401u);              # dt = 0.05 s, matching the controller period
$var: auto lam_step <- $lambda(float64 t): (t >= 10.0) ? 1.0 : 0.0;
$var: $arr[float64] disturbance_step <- t_grid_sec.map(lam_step);
$var: $arr[float64] d_impulse_resp <- ControlTransformBridge::inverse_laplace_impulse(
    ControlTransformBridge::tf_to_laplace_rational(G0).unwrap(), &t_grid_sec, InvLaplaceMethod::AnalyticPfeResidues
);
$var: $arr[float64] y_disturbed <- ControlConvolutionBridge::impulse_convolve_response(&d_impulse_resp, &disturbance_step, 0.05);
```

## 9.4 Example 3 — MIMO State-Space Pole Placement (`place_kn`), Reduced-Order Observer, `LQI` & `LQG/LTR`

```vetra
at $env:$path::$default <- "std.control" get .

# 1. Construct 4-state MIMO system, verify Kalman controllability/observability decomposition & transmission zeros
# Two coupled oscillators (positions q1, q2 measured, one force input per mass): states [q1, v1, q2, v2]
$var: Mat[float64] A_4x4 <- Mat::from_rows([[0.0, 1.0, 0.0, 0.0], [-2.0, -0.5, 1.0, 0.0], [0.0, 0.0, 0.0, 1.0], [1.0, 0.0, -3.0, -0.4]]);
$var: Mat[float64] B_4x2 <- Mat::from_rows([[0.0, 0.0], [1.0, 0.0], [0.0, 0.0], [0.0, 1.0]]);
$var: Mat[float64] C_2x4 <- Mat::from_rows([[1.0, 0.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0]]);
$var: StateSpaceSystem plant <- StateSpaceSystem::create(A_4x4, B_4x2, C_2x4, zeros_mat(2u, 2u), 0.0).unwrap();
$var: KalmanDecompositionResult kdec <- StructuralEngine::kalman_decompose(plant, 1e-9);
assert_true(kdec.dim_co == 4u);

# 2. Compare robust Kautsky-Nichols pole placement vs. LQI integral servo & Gopinath reduced-order observer
$var: (Mat[float64] K_kn, float64 cond_V) <-- StateFeedbackDesigner::place_kn(A_4x4, B_4x2, [-2.0+1.0j, -2.0-1.0j, -4.5+0.0j, -6.0+0.0j]).unwrap();
$var: LqrSolution lqi_sol <- ServoTrackDesigner::lqi(plant, eye(6), 0.1 * eye(2)).unwrap();
$var: ReducedOrderObserver red_obs <- ReducedOrderObserver::design_gopinath(plant, [-10.0+0.0j, -12.0+0.0j]).unwrap();

# 3. Recover full-state LQR margins at plant input via Doyle-Stein LQG/LTR & verify Separation Principle!
$var: LqeSolution lqe_ref <- KalmanFilterSS::lqe(A_4x4, eye(4), C_2x4, eye(4), 0.05 * eye(2), None).unwrap();
$var: SeparationPrincipleRegulator ltr_reg <- SeparationPrincipleRegulator::lqg_ltr(plant, lqi_sol.K_gain.slice_cols(0u, 4u), 1e4, LtrRecoveryChannel::PlantInputRecovery).unwrap();
$var: ($arr[cmplx-float64] cl_poles, float64 sep_err) <-- ltr_reg.verify_separation_principle(plant);
assert_true(sep_err < 1e-10);
```

## 9.5 Example 4 — Constrained MPC, `ADRC` Extended State Observer, `ClfCbfQp` Safety Shield & `N4SID`

```vetra
at $env:$path::$default <- "std.control" get .

# 1. Identify discrete state-space plant directly from PRBS input/output test data via N4SID subspace SVD
#    u_mat ([1024 x 2], two PRBS channels) and y_mat ([1024 x 2]) are the recorded excitation/response matrices; x_curr, u_prev, y_ref_horizon come from the running loop
$var: $arr[float64] u_prbs <- SystemIdentificationEngine::generate_prbs(1024u, 9u, 1.0);
$var: (StateSpaceSystem plant_d, $arr[float64] hsv) <-- SystemIdentificationEngine::identify_subspace(u_mat, y_mat, 4u, 0.02, SysIdMethod::SubspaceN4SID);

# 2. Configure constrained receding-horizon MPC + ADRC Extended State Observer + CBF Safety Filter
$var: MpcConstraints cons <- MpcConstraints {
    u_min <- [-5.0, -5.0], u_max <- [5.0, 5.0], du_min <- [-1.0, -1.0], du_max <- [1.0, 1.0],
    y_min <- [-2.0, -2.0], y_max <- [2.0, 2.0], soft_slack_rho <- 1e5
};
$var: MpcController mpc <- MpcController::create(plant_d, 20u, 5u, eye(2), 0.1 * eye(2), cons);
$var: DisturbanceObserver eso <- DisturbanceObserver::design_adrc_eso(2u, 25.0, 1.5);
$var: ($arr[float64] u_opt, $arr[float64] traj) <-- mpc.compute_control(&x_curr, &u_prev, &y_ref_horizon).unwrap();
```

## 9.6 Example 5 — LQR on a double integrator (closed-form check), zero-order-hold discretisation and SIMC PI

```vetra
at $env:$path::$default <- "std.control" get .

# Double integrator x'' = u, Q = I, R = 1: P = [[sqrt(3), 1], [1, sqrt(3)]], K = [1, sqrt(3)], closed loop s^2 + sqrt(3) s + 1 (zeta = 0.866, wn = 1)
$var: Mat[float64] A2 <- Mat::from_rows([[0.0, 1.0], [0.0, 0.0]]);
$var: Mat[float64] B2 <- Mat::from_rows([[0.0], [1.0]]);
$var: LqrSolution lq <- StateFeedbackDesigner::lqr(A2, B2, eye(2), Mat::from_rows([[1.0]]), None).unwrap();
assert_true(abs(lq.K_gain.at(0u, 0u) - 1.0) < 1e-9 && abs(lq.K_gain.at(0u, 1u) - 1.7320508075688772) < 1e-9);
assert_true(lq.phase_margin_deg >= 60.0);          # continuous LQR guarantee

# ZOH discretisation at Ts = 0.1 s: Ad = [[1, 0.1], [0, 1]], Bd = [[0.005], [0.1]] (exact: the matrix exponential of a nilpotent A truncates)
$var: StateSpaceSystem sys_c <- StateSpaceSystem::create(A2, B2, Mat::from_rows([[1.0, 0.0]]), zeros_mat(1u, 1u), 0.0).unwrap();
$var: StateSpaceSystem sys_d <- sys_c.c2d(0.1, DiscretizeMethod::ZeroOrderHold, 0.0).unwrap();
assert_true(abs(sys_d.A.at(0u, 1u) - 0.1) < 1e-14 && abs(sys_d.B.at(0u, 0u) - 0.005) < 1e-14);

# SIMC tuning for FOPDT K = 1.8, T = 12, L = 2.5, tau_c = 3: Kc = T/(K (tau_c + L)) = 12/(1.8 * 5.5) = 1.2121, Ti = min(T, 4 (tau_c + L)) = 12
$var: PidGains g <- PidTuner::tune_from_fopdt(FopdtPlantParams { dc_gain_K <- 1.8, time_constant_T <- 12.0, dead_time_L <- 2.5 }, PidTuningRule::IMC_SkogestadSIMC, 3.0);
assert_true(abs(g.kp - 1.2121212121212122) < 1e-9 && abs(g.kp / g.ki - 12.0) < 1e-9);
```

---

# 10. EDGE CASES, REAL-TIME OWNERSHIP, DETERMINISM & BENCHMARK GUIDANCE

## 10.1 Edge Cases & Real-Time Guarantees

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| Improper `TransferFunction` (`deg(num) > deg(den)`) | Rejected by `tf2ss` (`ControlDomainError::ERR_CONTROL_DOMAIN_NON_PROPER_TRANSFER_FUNCTION`) | Frequency-response (`bode`/`nyquist`) remains valid; route through `DescriptorStateSpace::from_improper_tf` |
| Unstabilizable `(A, B)` or undetectable `(A, C)` in `lqr`/`lqe` | `Err(ControlDomainError::ERR_CONTROL_DOMAIN_RICCATI_NO_STABILIZING_SOLUTION)` | Audited via `StructuralEngine::kalman_decompose` |
| Uncontrollable pair in `acker`/`place_kn` | `ERR_CONTROL_DOMAIN_UNCONTROLLABLE_SYSTEM` | the uncontrollable modes are listed by `pbh_stabilizable` |
| Infeasible `MpcController` hard constraints | Relaxes output bounds via `soft_slack_rho` penalty; input bounds stay hard | Guarantees bounded control output on real-time plant; if even the input constraints are inconsistent, `ERR_CONTROL_DOMAIN_LMI_OR_QP_INFEASIBLE` |
| `PidController::update` / `StateSpaceSystem::advance` | `O(1)` / `O(n^2)` deterministic, **zero heap allocation** | Safe inside hard-real-time sampled-data loops |
| `feedback_*` with `I + D_G D_H` singular | `ERR_CONTROL_DOMAIN_ALGEBRAIC_LOOP_SINGULAR` | insert a delay or a strictly proper block |
| Continuous + sampled blocks combined, or `Ts` mismatch | `ERR_CONTROL_DOMAIN_TIMEBASE_MISMATCH` | resample with `d2d`/`c2d` first |
| `PidGains.u_min > u_max` or `du_max_per_sec <= 0` | `ERR_CONTROL_DOMAIN_ACTUATOR_LIMITS_INVALID` | validated in `PidController::create` |
| `hinfsyn` finds no stabilising controller in `[gamma_min, gamma_max]` | `ERR_CONTROL_DOMAIN_HINF_GAMMA_NOT_FOUND` | widen the range or relax the weights |
| `d2c` with `A_d` having negative real eigenvalues | `ERR_CONTROL_DOMAIN_NO_REAL_LOGARITHM` | use `PrewarpedTustin` for `d2c` |
| NaN/inf in a model matrix or measurement | `ERR_CONTROL_DOMAIN_NONFINITE_INPUT` (runtime loops return the previous safe command and set the fault flag instead of propagating NaN) | |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ControlDomainError` -> `@error_band("E12220..E12239")` (18 of 20 codes used; `E12238..E12239` are free headroom). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `TransferFunction` and `StateSpaceSystem` own their coefficient matrices in `$vmem.$tier0_cache` / `$tier2_dram` and are `$sync`-safe when read-only; `PidController` and `MpcController` hold per-loop integrator/horizon state (mutating operations).

## 10.2 Worst-case execution time contracts of the runtime-loop objects

Counts are floating-point operations per call (multiply-add = 2), for a plant with `n` states, `m` inputs, `p` outputs; they are the contract the benchmarks below enforce (x86-64 AVX2/AVX-512 and ARM64 NEON/SVE2 are within 1.5x of the flop count at `n <= 32`).

| Object / method | Flops | Memory touched | Allocation |
| :--- | :--- | :--- | :--- |
| `PidController::update` | ~40 | 7 scalars | none |
| `Pid2DofController` update | ~60 | 9 scalars | none |
| `StateSpaceSystem::advance` (discrete) | `2 (n^2 + n m + p n + p m)` | `A, B, C, D` read-only + 2 vectors | none |
| `LuenbergerObserver::step` | `2 (n^2 + n (m + p))` | `A - L C` precomputed | none |
| `KalmanFilterSS::predict` | `~ 6 n^3` | `P` (n x n) | none (workspace owned by the object) |
| `KalmanFilterSS::update_joseph_form` | `~ 6 n^2 p + 4 n p^2 + p^3` (Cholesky of `S`) | `P`, `K`, `S` | none |
| `ClfCbfQpSafetyFilter::filter_control` (single constraint, closed form) | `~ 4 m + 10` | `L_g h` (m) | none |
| `MpcController::compute_control` | `<= max_qp_iters * O((Nc m)^2)` (warm-started active set), `O((Nc m)^3)` cold factorisation | `H`, `f`, constraint matrices | pre-sized at `create` |

A sampled loop's *budget* is `Ts - (sensor DMA latency + actuator DMA latency + pipeline slot)`; `vetra bench --realtime` fails a loop whose measured p99.9 execution time exceeds 70% of its budget.

```vetra
$test: "control_routh_and_pid_smoke" {
    $var: RouthHurwitzResult r <- StabilityEngine::routh_hurwitz([1.0, 3.0, 2.0], 1e-7);
    assert_true(r.is_strictly_stable);
    $var: RouthHurwitzResult r_unstable <- StabilityEngine::routh_hurwitz([1.0, -1.0, 2.0], 1e-7);
    assert_true(!r_unstable.is_strictly_stable);
}
```

```vetra
$test: "control_lqr_double_integrator_closed_form" {
    $var: LqrSolution lq <- StateFeedbackDesigner::lqr(Mat::from_rows([[0.0, 1.0], [0.0, 0.0]]), Mat::from_rows([[0.0], [1.0]]), eye(2), Mat::from_rows([[1.0]]), None).unwrap();
    assert_true(abs(lq.P_riccati.at(0u, 0u) - 1.7320508075688772) < 1e-10);
    assert_true(abs(lq.P_riccati.at(0u, 1u) - 1.0) < 1e-10 && abs(lq.P_riccati.at(1u, 1u) - 1.7320508075688772) < 1e-10);
}

$test: "control_riccati_unstabilizable_rejected" {
    # A = diag(1, -1), B = [0; 1]: the unstable mode x1 is uncontrollable -> no stabilising solution
    $var: Result[LqrSolution, ControlDomainError] r <- StateFeedbackDesigner::lqr(Mat::from_rows([[1.0, 0.0], [0.0, -1.0]]), Mat::from_rows([[0.0], [1.0]]), eye(2), Mat::from_rows([[1.0]]), None);
    assert_eq(r.unwrap_err(), ControlDomainError::ERR_CONTROL_DOMAIN_RICCATI_NO_STABILIZING_SOLUTION);
}

$test: "control_pade_is_allpass" {
    $var: TransferFunction pd <- DelayModeler::pade_tf(0.5, 3u);
    $var: Mat[cmplx-float64] g <- pd.eval(0.0 + 4.0j);
    assert_true(abs(abs(g.at(0u, 0u)) - 1.0) < 1e-12);       # |P(j w)| = 1 for the diagonal Pade approximant
}

$test: "control_antiwindup_recovers_after_saturation" {
    $var: PidGains gains <- PidGains { kp <- 2.0, ki <- 4.0, kd <- 0.0, u_min <- -1.0, u_max <- 1.0, tracking_time_Tt <- 0.5, anti_windup <- AntiWindupMode::BackCalculation };
    $var: PidController pid <- PidController::create(gains, 0.01);
    for (k in 0..2000) { pid.update(10.0, 0.0); }          # 20 s of hard saturation
    $var: float64 u_after <- 0.0;
    for (k in 0..300) { u_after <- pid.update(0.0, 1.0); } # setpoint dropped: output must leave +1 quickly (no windup tail)
    assert_true(u_after < 0.0);
}

$test: "control_jury_known_polynomials" {
    # z^2 - 0.5 z + 0.06 = (z - 0.2)(z - 0.3): stable; z^2 - 2 z + 2 has roots 1 +- j (|z| = 1.414): unstable
    $var: (bool st, Mat[float64] t1) <-- StabilityEngine::jury_test(&[1.0, -0.5, 0.06]);
    $var: (bool un, Mat[float64] t2) <-- StabilityEngine::jury_test(&[1.0, -2.0, 2.0]);
    assert_true(st && !un);
}

$bench: "pid_update_1m"(iterations: 1_000_000, warmup: 10_000) {
    $var: PidController pid <- PidController::create(PidGains { kp <- 1.2, ki <- 0.1, kd <- 0.05 }, 0.001);
    black_box(pid.update(1.0, 0.5));        # contract: <= 25 ns on x86-64 @3 GHz, zero allocations (checked by --alloc-trace)
}

$bench: "kalman_update_joseph_n8"(iterations: 100_000, warmup: 1_000) {
    black_box(kf8.update_joseph_form(&y_sample));   # contract: <= 3 us for n = 8, p = 2
}

$bench: "hinfinity_norm_n20"(iterations: 100, warmup: 5) {
    black_box(FrequencyControlEngine::hinfinity_norm(&sys20, 1e-6));
}
```

---

# 11. MIGRATION TABLE (PYTHON-CONTROL / MATLAB / SCIPY / SLYCOT / C / C++ / JAVA / RUST -> VETRA)

| Capability | python-control | MATLAB Control System Toolbox | SciPy (`signal`, `linalg`) | C / C++ / Java / Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Transfer function | `tf(num, den, dt)` | `tf`, `zpk`, `frd` | `TransferFunction`, `ZerosPolesGain` | C++ `control-toolbox`; Java Commons Math (none); Rust `control-rs` | `TransferFunction::siso/mimo`, `ZeroPoleGain`, `FrequencyResponseData` |
| State space | `ss(A,B,C,D)` | `ss`, `dss` | `StateSpace` | Eigen + manual; Rust `nalgebra` | `StateSpaceSystem`, `DescriptorStateSpace` |
| Conversion | `tf2ss`, `ss2tf`, `c2d`, `sample_system` | `tf`, `ss`, `c2d`, `d2c` | `tf2ss`, `ss2tf`, `cont2discrete` | | `LaplaceStateSpaceEngine::*`, `StateSpaceSystem::c2d/d2c/d2d` |
| Interconnection | `series`, `parallel`, `feedback`, `append`, `connect`, `interconnect` | `series`, `parallel`, `feedback`, `connect`, `lft`, `starp` | none | | `BlockDiagramEngine::*` |
| Time response | `step_response`, `impulse_response`, `forced_response`, `step_info` | `step`, `impulse`, `lsim`, `stepinfo` | `step`, `impulse`, `lsim` | | `TimeResponseEngine::*` |
| Frequency analysis | `bode_plot`, `nyquist_plot`, `nichols_plot`, `margin`, `freqresp` | `bode`, `nyquist`, `nichols`, `margin`, `allmargin`, `sigma` | `bode`, `freqresp`, `dbode` | | `FrequencyControlEngine::*` |
| Root locus | `root_locus_plot` | `rlocus` | none | | `FrequencyControlEngine::root_locus` |
| Stability tests | `stability_margins` | `isstable`, none for Routh | none | | `StabilityEngine::{routh_hurwitz, jury_test, bistritz_test, kharitonov_test}` |
| Pole placement | `place`, `acker` | `place`, `acker` | `place_poles` | | `place_kn`, `acker`, `assign_eigenstructure` |
| LQR/LQE | `lqr`, `dlqr`, `lqe`, `dlqe` | `lqr`, `dlqr`, `lqi`, `kalman`, `lqg` | `solve_continuous_are`, `solve_discrete_are` | | `lqr`, `dlqr`, `lqi`, `lqe`, `dlqe`, `lqg`, `lqg_ltr` |
| Observers | `ObserverBasedController`, `place` on dual | `estim`, `reg` | | | `LuenbergerObserver`, `ReducedOrderObserver`, `DisturbanceObserver`, `SeparationPrincipleRegulator` |
| Gramians/decomp | `gram`, `ctrb`, `obsv`, `balanced_reduction`, `minimal_realization`, `modal_form` | `gram`, `ctrb`, `obsv`, `balreal`, `balred`, `minreal`, `canon`, `ctrbf` | | | `StructuralEngine`, `ModelReductionEngine` |
| Robust control | `slycot`: `h2syn`, `hinfsyn` via `mixsyn` | `h2syn`, `hinfsyn`, `mixsyn`, `ncfsyn`, `musyn`, `diskmargin` | none | | `RobustControlEngine::*` |
| MPC | `do_mpc`, `cvxpy`, `acados`, `casadi` (external) | MPC Toolbox `mpc` | none | C `acados`, `OSQP`; Rust `clarabel` | `MpcController`, `NonlinearMpc` |
| PID tuning | `simple-pid` (external) | `pidtune`, `pidstd` | none | Java `PIDController`; C `PID_v1` | `PidController`, `Pid2DofController`, `PidTuner` |
| System ID | `fit_iosystem`, `slycot` n4sid | `n4sid`, `arx`, `armax`, `oe`, `bj`, `era`, `okid` | `scipy.signal.system_identification` (none) | | `SystemIdentificationEngine::*` |
| Delay | `pade` | `pade`, `thiran` | none | | `DelayModeler::pade_coeffs/pade_tf/thiran_fractional_delay_z` |
| Real-time loops | none (Python) | Simulink Coder / Embedded Coder | | C `PID_v1`; Zephyr/FreeRTOS control tasks | zero-allocation `COMPUTE` objects driven by `$intr_cycle`, `$nano_routine` |

## 11.1 Parity ledger summary

The full line-by-line ledger (python-control, MATLAB CST/Robust Control/MPC/System ID toolboxes, `scipy.signal` LTI/DLTI, `slycot` routines) is in `/root/projects/Vetra/.dmp/.oth/round2/ledgers/std__math__std-control-library.md.md`. Consciously not provided: Simulink-style graphical block-diagram files (`.slx`; covered by `$flowchart`/`$stmac`), symbolic Laplace manipulation (`sympy.physics.control`: use `$std::transforms` rational types), `python-control` plotting front-ends (`bode_plot` draws; Vetra returns data, plotting is [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md)), and Fortran `slycot` binding mechanics (the algorithms - SLICOT `SB02OD`, `SB10AD`, `AB09AD`, `SB16AD` - are the intended numerical references for the Riccati, `H-inf`, balanced-truncation and `mu` solvers).


---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `lti_from_laplace`, `stability_schur_jury` | tf | model/verdict | `Improper` | numeric poles | [laplace](../../adv-math-calc/transforms/laplacian/laplace-transforms.md), [difference-equations](../../adv-math-calc/discrete/calculus/difference-equations/difference-equations.md) |
