# STANDARD CONTROL SYSTEMS ENGINEERING PACKAGE ($std::control / pkg: std-control)

- **NOTE**: This specification defines the complete, exhaustive **Standard Control Systems Engineering Library Package** (`pkg: std-control` / **`$std::control`**), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.control" get .` or `$import: $std::control;`).
- **NOTE**: `$std::control` provides end-to-end parity with Python Control (`python-control`), MATLAB Control System Toolbox, SciPy Signal LTI/DLTI, and industrial/aerospace/process control engineering across 7 dedicated sub-namespaces (`deps`, `tf`, `laplace_ss`, `analysis`, `pid`, `statespace_design`, `advanced`), explicitly wired via `$pkg.$dependencies` onto [`$std::transforms`](std-transforms-library.md), [`$std::signals`](std-signals-library.md), [`$std::linalg`](std-matrix-tensor-library.md), [`$std::advmath`](std-advanced-math-library.md), [`$std::math`](std-math-library.md), [`$std::science`](../science/std-science-library.md), [`$std::routines`](../core/std-routines-library.md), and [`$std::flowchart`](../graphics-flow/std-flowchart-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx`) is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

## 1. Declarative `$pkg` Manifest & Sub-Namespace Affinity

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

## 2. Explicit Transformation & Convolution Dependency Bridges (`$std::control::deps`)

```vetra
@error_band("E12220..E12239")
$enum: ControlDomainError {
    DimensionMismatch, NonProperTransferFunction, AlgebraicLoopSingular,
    UncontrollableSystem, UnobservableSystem, RiccatiNoStabilizingSolution,
    LmiOrQpInfeasible, DelayExceedsHorizon, UnstableClosedLoop, NonSquareMimoRequired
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
    $mtd:"is_continuous"($self_ref) -> bool { $ret self.kind == TimeDomainKind::ContinuousTime; }
    $mtd:"is_discrete"($self_ref) -> bool { $ret self.kind == TimeDomainKind::DiscreteTime; }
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
    $mtd:"eval"($self_ref, cmplx-float64 s_or_z) -> Mat[cmplx-float64];
    $mtd:"freqresp"($self_ref, &$arr[float64] omega_rad_s) -> $arr[Mat[cmplx-float64]];
    $mtd:"poles"($self_ref) -> $arr[cmplx-float64];
    $mtd:"zeros"($self_ref) -> $arr[cmplx-float64];
    $mtd:"dcgain"($self_ref) -> Mat[float64];
    $mtd:"is_proper"($self_ref) -> bool;
    $mtd:"relative_degree"($self_ref) -> Mat[i32]; # deg(den) - deg(num) per (i, j) channel
    $mtd:"minreal"($self_ref, float64 tol <- 1e-9) -> TransferFunction;
    $mtd:"pade"($self_ref, u32 order_n <- 3u, Option[u32] num_order <- None) -> TransferFunction;
    $mtd:"to_zpk"($self_ref) -> ZeroPoleGain;
    $mtd:"to_ss"($self_ref, CanonicalForm form <- CanonicalForm::ControllableCanonical) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"to_laplace_siso"($self_ref) -> Result[LaplaceRational, ControlDomainError];
    $mtd:"to_z_siso"($self_ref) -> Result[ZRational, ControlDomainError];
    $mtd:"add"($self_ref, &TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"sub"($self_ref, &TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"mul"($self_ref, &TransferFunction other) -> Result[TransferFunction, ControlDomainError]; # Series cascade G1 * G2
    $mtd:"div"($self_ref, &TransferFunction other) -> Result[TransferFunction, ControlDomainError];
    $mtd:"inv"($self_ref) -> Result[TransferFunction, ControlDomainError];
    $mtd:"negate"($self_ref) -> TransferFunction;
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
    $mtd:"eval"($self_ref, cmplx-float64 s_or_z) -> Mat[cmplx-float64];
    $mtd:"to_tf"($self_ref) -> TransferFunction;
    $mtd:"to_ss"($self_ref) -> StateSpaceSystem;
    $mtd:"minreal"($self_ref, float64 tol <- 1e-9) -> ZeroPoleGain;
}

$struct: FrequencyResponseData {
    # Non-parametric empirical MIMO frequency response cube G(j*omega)
    $arr[float64] omega_rad_s;              # Length N_w sorted ascending
    $arr[Mat[cmplx-float64]] fresp;         # Length N_w of [p x m] complex matrices
    TimeBase timebase;
    SignalPortSpec ports;

    $mtd:"from_system"(&TransferFunction sys, &$arr[float64] omega_rad_s) -> FrequencyResponseData;
    $mtd:"from_fft_sweep"(&$arr[float64] excitation_u, &$arr[float64] response_y, float64 fs_hz, u32 nfft <- 4096u) -> FrequencyResponseData;
    $mtd:"eval_interp"($self_ref, float64 omega) -> Mat[cmplx-float64];
    $mtd:"fit_transfer_function"($self_ref, u32 num_order, u32 den_order) -> TransferFunction; # Vector Fitting / Levy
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
    $mtd:"to_signals_lti"($self_ref) -> LinearStateSpace;
    $mtd:"is_discrete"($self_ref) -> bool;
    $mtd:"is_descriptor"($self_ref) -> bool { $ret self.E_descriptor.is_some(); }
    $mtd:"eval"($self_ref, cmplx-float64 s_or_z) -> Mat[cmplx-float64]; # C (sE - A)^-1 B + D
    $mtd:"poles"($self_ref) -> $arr[cmplx-float64];
    $mtd:"tzero"($self_ref) -> $arr[cmplx-float64]; # MIMO Rosenbrock system-matrix transmission zeros via QZ
    $mtd:"dcgain"($self_ref) -> Result[Mat[float64], ControlDomainError];
    $mtd:"similarity_transform"($self_ref, &Mat[float64] T) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"to_tf"($self_ref) -> TransferFunction;
    $mtd:"to_zpk"($self_ref) -> ZeroPoleGain;
    $mtd:"to_laplace_matrix"($self_ref) -> $arr[$arr[LaplaceRational]];
    $mtd:"c2d"($self_ref, float64 Ts, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold, float64 prewarp_rad_s <- 0.0) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"d2c"($self_ref, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold, float64 prewarp_rad_s <- 0.0) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"d2d"($self_ref, float64 new_Ts, DiscretizeMethod method <- DiscretizeMethod::ZeroOrderHold) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"minreal"($self_ref, float64 tol <- 1e-9) -> StateSpaceSystem;
    $mtd:"bind_stmac"($self_ref, $string sm_name) -> $stmac;
}

$struct: DescriptorStateSpace {
    StateSpaceSystem base_ss;               # Guaranteed E_descriptor.is_some()
    $mtd:"from_improper_tf"(&TransferFunction improper_G) -> DescriptorStateSpace;
    $mtd:"reduce_index1_dae"($self_ref) -> Result[StateSpaceSystem, ControlDomainError];
    $mtd:"generalized_eigenvalues"($self_ref) -> $arr[cmplx-float64]; # QZ generalized eig(A, E)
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

---

# 4. CLASSICAL CONTROL ANALYSIS, STABILITY CRITERIA & FREQUENCY DOMAIN (`$std::control::analysis`)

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
    $mtd: "rga"(const &TransferFunction mimo_G, float64 omega_rad_s <- 0.0) -> Result[Mat[cmplx-float64], ControlDomainError]; # Bristol Lambda = G * G^-T
    $mtd: "niederlinski_index"(const &TransferFunction mimo_G_dc) -> float64;
}
```

---

# 5. INDUSTRIAL PID CONTROLLERS, AUTO-TUNERS & CLASSICAL COMPENSATORS (`$std::control::pid`)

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
    $mtd: "update"($self_mut, float64 setpoint_r, float64 measurement_y, float64 ff_bias <- 0.0) -> float64;
    $mtd: "bumpless_transfer_to_auto"($self_mut, float64 current_manual_u, float64 current_r, float64 current_y) -> void;
    $mtd: "to_tf"($self_ref) -> TransferFunction;
    $mtd: "to_ss"($self_ref) -> StateSpaceSystem;
    $mtd: "reset"($self_mut) -> void;
}

$cls: "Pid2DofController" {
    # Explicit 2-DOF transfer realization C_fb(s) and C_ff(s) with independent setpoint tracking vs disturbance rejection
    $field: PidGains gains;
    $mtd: "to_two_port_tf"($self_ref) -> (TransferFunction ref_channel_Cr, TransferFunction meas_channel_Cy);
    $mtd: "to_ss"($self_ref) -> StateSpaceSystem; # 2 inputs [r, y], 1 output u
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
    $mtd: "step"($self_mut, float64 setpoint_r, float64 measured_y, float64 Ts) -> float64;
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
    $mtd: "step"($self_mut, &$arr[float64] u_k, &$arr[float64] y_k, float64 dt_or_Ts) -> $arr[float64];
    $mtd: "to_observer_ss"($self_ref) -> StateSpaceSystem; # Inputs: [u; y], Output: x_hat
}

$cls: "ReducedOrderObserver" {
    # Gopinath minimum-order (n - p) observer assuming C = [I_p  0] after coordinate permutation T_perm
    $field: Mat[float64] F_dyn; $field: Mat[float64] G_u; $field: Mat[float64] H_y;
    $field: Mat[float64] L_reduced; $field: Mat[float64] T_state_perm;
    $field: $arr[float64] z_hat;
    $mtd: "design_gopinath"(const &StateSpaceSystem sys, &$arr[cmplx-float64] reduced_poles) -> Result[ReducedOrderObserver, ControlDomainError];
    $mtd: "step"($self_mut, &$arr[float64] u_k, &$arr[float64] y_k, float64 dt_or_Ts) -> $arr[float64];
}

$cls: "DisturbanceObserver" {
    # Lumped input/output disturbance augmentation + ADRC Linear Extended State Observer (LESO)
    $field: StateSpaceSystem augmented_sys;
    $field: Mat[float64] L_aug;
    $mtd: "design_dob"(const &StateSpaceSystem sys, const &Mat[float64] B_dist, &$arr[cmplx-float64] aug_poles) -> Result[DisturbanceObserver, ControlDomainError];
    $mtd: "design_adrc_eso"(u32 relative_order_r, float64 observer_bw_wo, float64 input_gain_b0) -> DisturbanceObserver;
    $mtd: "estimate_disturbance"($self_mut, &$arr[float64] u_k, &$arr[float64] y_k, float64 dt) -> ($arr[float64] x_hat, $arr[float64] d_hat);
}

$cls: "KalmanFilterSS" {
    $field: StateSpaceSystem sys;
    $field: Mat[float64] Q_proc_cov; $field: Mat[float64] R_meas_cov;
    $field: Mat[float64] P_cov; $field: $arr[float64] x_hat;
    $mtd: "lqe"(const &Mat[float64] A, const &Mat[float64] G_noise, const &Mat[float64] C, const &Mat[float64] Q, const &Mat[float64] R, Option[&Mat[float64]] N <- None) -> Result[LqeSolution, ControlDomainError];
    $mtd: "dlqe"(const &Mat[float64] A, const &Mat[float64] G_noise, const &Mat[float64] C, const &Mat[float64] Q, const &Mat[float64] R) -> Result[LqeSolution, ControlDomainError];
    $mtd: "predict"($self_mut, &$arr[float64] u_k) -> void;
    $mtd: "update_joseph_form"($self_mut, &$arr[float64] y_k) -> ($arr[float64] x_post, $arr[float64] innovation);
}

$cls: "SeparationPrincipleRegulator" {
    # Dynamic output-feedback compensator K(s) combining state-feedback K_c and observer L_o
    $field: StateSpaceSystem compensator_K; # dx_hat = (A - B*K_c - L_o*C + L_o*D*K_c)*x_hat + L_o*y, u = -K_c*x_hat
    $field: $arr[cmplx-float64] controller_poles;
    $field: $arr[cmplx-float64] observer_poles;
    $mtd: "reg"(const &StateSpaceSystem plant, const &Mat[float64] K_c, const &Mat[float64] L_o) -> SeparationPrincipleRegulator;
    $mtd: "lqg"(const &StateSpaceSystem plant, const &Mat[float64] Q_state, const &Mat[float64] R_ctrl, const &Mat[float64] Q_proc, const &Mat[float64] R_meas) -> Result[SeparationPrincipleRegulator, ControlDomainError];
    $mtd: "lqg_ltr"(const &StateSpaceSystem plant, const &Mat[float64] K_or_L_target, float64 recovery_rho_q, LtrRecoveryChannel side <- LtrRecoveryChannel::PlantInputRecovery) -> Result[SeparationPrincipleRegulator, ControlDomainError];
    $mtd: "verify_separation_principle"($self_ref, const &StateSpaceSystem plant) -> ($arr[cmplx-float64] cl_poles, float64 max_eigen_discrepancy);
}
```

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
    $mtd: "compute_control"($self_mut, &$arr[float64] x_curr, &$arr[float64] u_prev, &Mat[float64] y_ref_window) -> Result[($arr[float64] u_opt0, $arr[float64] opt_traj), ControlDomainError];
}

$cls: "NonlinearMpc" {
    $field: NonlinearStateSpace nl_plant;
    $mtd: "solve_multiple_shooting"($self_mut, &$arr[float64] x0, &Mat[float64] x_ref_traj, u32 Np, float64 dt, Fn[float64(&$arr[float64], &$arr[float64])] stage_cost) -> Result[Mat[float64], ControlDomainError];
}

$cls: "ClfCbfQpSafetyFilter" {
    # Minimizes ||u - u_nom||^2 subject to CBF safety h_dot(x,u) + alpha(h(x)) >= 0 and CLF convergence V_dot <= -gamma*V + delta
    $field: Fn[$arr[float64](&$arr[float64])] lie_Lf_h;
    $field: Fn[Mat[float64](&$arr[float64])] lie_Lg_h;
    $field: Fn[float64(float64)] class_k_alpha;
    $mtd: "filter_control"($self_ref, &$arr[float64] x_curr, &$arr[float64] u_nominal, float64 barrier_h_val) -> Result[($arr[float64] u_safe, bool filter_active), ControlDomainError];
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

---

# 8. FORMAL REAL-TIME CONTROL STATE MACHINE (`$stmac`) & SAMPLED-DATA `$pl` PIPELINES

- **Strict Invariant**: Every individual state inside `RealTimeControlLoopStateMachine` is declared as a dedicated **`$struct: $state_*`**, governing manual/open-loop operation, bumpless tracking initialization, closed-loop PID/LQR/MPC execution, anti-windup clamping, observer transient convergence, CBF safety barrier overrides, and safe watchdog shutdown.

```vetra
$struct: $state_ctrl_uninitialized      { $id: 0; $name: "CTRL_UNINITIALIZED";      $watchdog_armed: bool; }
$struct: $state_ctrl_manual_openloop    { $id: 1; $name: "CTRL_MANUAL_OPENLOOP";    $manual_cmd_u: float64; }
$struct: $state_ctrl_bumpless_tracking  { $id: 2; $name: "CTRL_BUMPLESS_TRACKING";  $integrator_preloaded: float64; }
$struct: $state_ctrl_observer_converging{ $id: 3; $name: "CTRL_OBSERVER_CONVERGING";$est_residual_norm: float64; }
$struct: $state_ctrl_auto_closedloop    { $id: 4; $name: "CTRL_AUTO_CLOSEDLOOP";    $loop_cycle_count: uint64; }
$struct: $state_ctrl_antiwindup_clamped { $id: 5; $name: "CTRL_ANTIWINDUP_CLAMPED"; $saturation_excess_du: float64; }
$struct: $state_ctrl_cbf_safety_override{ $id: 6; $name: "CTRL_CBF_SAFETY_OVERRIDE";$barrier_h_margin: float64; }
$struct: $state_ctrl_fault_safe_shutdown{ $id: 7; $name: "CTRL_FAULT_SAFE_SHUTDOWN";$fault_code: ControlDomainError; }

$stmac: ($name <- "RealTimeControlLoopStateMachine"; $model <- "finite-state-machines") {
    $current_state: &$state_ctrl_uninitialized;

    $transition: ($from <- &$state_ctrl_uninitialized, $to <- &$state_ctrl_manual_openloop, $guard <- (sensors_calibrated == true)) {
        $current_state <- &$state_ctrl_manual_openloop;
    }
    $transition: ($from <- &$state_ctrl_manual_openloop, $to <- &$state_ctrl_bumpless_tracking, $guard <- (auto_enable_req == true)) {
        $current_state <- &$state_ctrl_bumpless_tracking;
    }
    $transition: ($from <- &$state_ctrl_bumpless_tracking, $to <- &$state_ctrl_observer_converging, $guard <- (state_observer_enabled == true)) {
        $current_state <- &$state_ctrl_observer_converging;
    }
    $transition: ($from <- &$state_ctrl_bumpless_tracking, $to <- &$state_ctrl_auto_closedloop, $guard <- (state_observer_enabled == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_observer_converging, $to <- &$state_ctrl_auto_closedloop, $guard <- (innovation_norm < 1e-3)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_antiwindup_clamped, $guard <- (actuator_saturated == true)) {
        $current_state <- &$state_ctrl_antiwindup_clamped;
    }
    $transition: ($from <- &$state_ctrl_antiwindup_clamped, $to <- &$state_ctrl_auto_closedloop, $guard <- (actuator_saturated == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_cbf_safety_override, $guard <- (cbf_barrier_approached == true)) {
        $current_state <- &$state_ctrl_cbf_safety_override;
    }
    $transition: ($from <- &$state_ctrl_cbf_safety_override, $to <- &$state_ctrl_auto_closedloop, $guard <- (cbf_barrier_approached == false)) {
        $current_state <- &$state_ctrl_auto_closedloop;
    }
    $transition: ($from <- &$state_ctrl_auto_closedloop, $to <- &$state_ctrl_fault_safe_shutdown, $guard <- (watchdog_fault == true)) {
        $current_state <- &$state_ctrl_fault_safe_shutdown;
    }
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_sampled_control_pipeline"(
    mut &PidController pid, mut &DisturbanceObserver dob, &ClfCbfQpSafetyFilter cbf,
    &$arr[float64] y_stream, &$arr[float64] r_stream, float64 Ts
) -> $arr[float64] {
    $var: $arr[float64] u_history <- zeros(y_stream.len());
    $pl: (serial, SISE) {
        $stage: "sense_and_estimate_dob" {
            # Estimate state x_hat and lumped disturbance d_hat inside L1-resident pipeline
        }
        $stage: "pid_with_antiwindup" {
            # Compute nominal feedback command subtracting active disturbance estimate
        }
        $stage: "clf_cbf_safety_projection" {
            # Enforce forward invariance h(x) >= 0 before DAC / actuator command write
        }
    }
    $ret u_history;
}
```

---

# 9. COMPLETE `$export` SURFACE & WORKED END-TO-END CONTROL EXAMPLES

## 1. Module `$export` Surface

```vetra
$export: {
    # Dependencies Re-Exported & Bridges ($std::control::deps)
    LaplaceRational, LaplaceSolver, ZRational, ZTransformSolver, DiscretizeMethod, InvLaplaceMethod,
    ConvolveEngine, PartitionedConvolverPl, LinearStateSpace, CanonicalForm, SylvesterLyapunovSolver,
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
    RealTimeControlLoopStateMachine, execute_sampled_control_pipeline
};
```

## 2. Example 1 — Laplace $H(s)$ with Transport Delay $\to$ Padé + `laplace_to_ss` + Routh–Hurwitz + Bode/Nyquist Margins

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
assert(routh.is_strictly_stable && margins.phase_margin_deg > 45.0);
```

## 3. Example 2 — 2-DOF Anti-Windup PID + Smith Predictor + Convolution Disturbance Propagation (`$std::signals`)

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
$var: $arr[float64] d_impulse_resp <- ControlTransformBridge::inverse_laplace_impulse(
    ControlTransformBridge::tf_to_laplace_rational(G0).unwrap(), &t_grid_sec, InvLaplaceMethod::AnalyticPfeResidues
);
$var: $arr[float64] y_disturbed <- ControlConvolutionBridge::impulse_convolve_response(&d_impulse_resp, &disturbance_step, 0.05);
```

## 4. Example 3 — MIMO State-Space Pole Placement (`place_kn`), Reduced-Order Observer, `LQI` & `LQG/LTR`

```vetra
at $env:$path::$default <- "std.control" get .

# 1. Construct 4-state MIMO system, verify Kalman controllability/observability decomposition & transmission zeros
$var: StateSpaceSystem plant <- StateSpaceSystem::create(A_4x4, B_4x2, C_2x4, zeros_mat(2u, 2u), 0.0).unwrap();
$var: KalmanDecompositionResult kdec <- StructuralEngine::kalman_decompose(plant, 1e-9);
assert(kdec.dim_co == 4u);

# 2. Compare robust Kautsky-Nichols pole placement vs. LQI integral servo & Gopinath reduced-order observer
$var: (Mat[float64] K_kn, float64 cond_V) <-- StateFeedbackDesigner::place_kn(A_4x4, B_4x2, [-2.0+1.0j, -2.0-1.0j, -4.5+0.0j, -6.0+0.0j]).unwrap();
$var: LqrSolution lqi_sol <- ServoTrackDesigner::lqi(plant, eye(6), 0.1 * eye(2)).unwrap();
$var: ReducedOrderObserver red_obs <- ReducedOrderObserver::design_gopinath(plant, [-10.0+0.0j, -12.0+0.0j]).unwrap();

# 3. Recover full-state LQR margins at plant input via Doyle-Stein LQG/LTR & verify Separation Principle!
$var: LqeSolution lqe_ref <- KalmanFilterSS::lqe(A_4x4, eye(4), C_2x4, eye(4), 0.05 * eye(2), None).unwrap();
$var: SeparationPrincipleRegulator ltr_reg <- SeparationPrincipleRegulator::lqg_ltr(plant, lqi_sol.K_gain.slice_cols(0u, 4u), 1e4, LtrRecoveryChannel::PlantInputRecovery).unwrap();
$var: ($arr[cmplx-float64] cl_poles, float64 sep_err) <-- ltr_reg.verify_separation_principle(plant);
assert(sep_err < 1e-10);
```

## 5. Example 4 — Constrained MPC, `ADRC` Extended State Observer, `ClfCbfQp` Safety Shield & `N4SID`

```vetra
at $env:$path::$default <- "std.control" get .

# 1. Identify discrete state-space plant directly from PRBS input/output test data via N4SID subspace SVD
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

---

# 12. EDGE CASES, REAL-TIME OWNERSHIP, DETERMINISM & BENCHMARK GUIDANCE

## 1. Edge Cases & Real-Time Guarantees

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| Improper `TransferFunction` (`deg(num) > deg(den)`) | Rejected by `tf2ss` (`ControlError::ImproperTransferFunction`) | Frequency-response (`bode`/`nyquist`) remains valid |
| Unstabilizable `(A, B)` or undetectable `(A, C)` in `lqr`/`lqe` | `Err(ControlError::RiccatiSolutionFailed)` | Audited via `StructuralEngine::kalman_decompose` |
| Infeasible `MpcController` hard constraints | Relaxes output bounds via `soft_slack_rho` penalty | Guarantees bounded control output on real-time plant |
| `PidController::step` / `StateSpaceSystem::step` | `O(1)` / `O(n^2)` deterministic, **zero heap allocation** | Safe inside hard-real-time `$pl` sampled-data loops |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ControlDomainError` -> `@error_band("E12220..E12239")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `TransferFunction` and `StateSpaceSystem` own their coefficient matrices in `$vmem.$tier0_cache` / `$tier2_dram` and are `$sync`-safe when read-only; `PidController` and `MpcController` hold per-loop integrator/horizon state (`&mut self`).

```vetra
$test: "control_routh_and_pid_smoke" {
    $var: RouthHurwitzResult r <- StabilityEngine::routh_hurwitz([1.0, 3.0, 2.0], 1e-7);
    assert_true(r.is_strictly_stable);
    $var: RouthHurwitzResult r_unstable <- StabilityEngine::routh_hurwitz([1.0, -1.0, 2.0], 1e-7);
    assert_true(!r_unstable.is_strictly_stable);
}
```


