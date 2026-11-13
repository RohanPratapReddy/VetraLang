# SCIENCE PACKAGE MEMBER: ELECTRICAL MACHINES, TRANSFORMERS, POWER SYSTEMS & SWITCHGEAR ($std::science::circuits, machines, powersystems)

- **NOTE**: Member #5 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::circuits`, `$std::science::machines`, and `$std::science::powersystems`, leveraging complex linear algebra in [`$std::linalg`](../math/std-matrix-tensor-library.md) and stiff/non-stiff ODEs in [`$std::advmath::diff_eq`](../math/std-advmath-diffeq-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2)**: every error is the typed `$enum` [`PowerSystemsError`](#11-error-model-powersystemserror-band-e12440e12459) (`@error_band("E12440..E12459")`, variants `ERR_POWER_SYSTEMS_*`); the earlier bare variant names are retired. `FaultType` is a classification enum (provisional external band, not an error). Receivers keep the dominant `$self_ref` / `$mtd` forms of this file (owner has not chosen the final notation; gap `R2-D4-01`). Units, sign conventions, execution classes and numeric contracts: section 7.

## Table of contents

1. Circuits, phasors & three-phase transformations
2. Transformers, motors & generators
3. Power systems, load flow, faults & switchgear (API and breaker/relay `$stmac`)
4. AC power flow, Fortescue symmetrical components & LTI control (4.1)
5. Newton–Raphson pipeline & formal `$stmac`
6. Missing structs, edge cases & smoke test (6.1, 6.2)
7. Units, conventions, execution model & numeric contracts
8. Circuits & three-phase theory (specification)
9. Machines & transformers (models, formulas, worked numbers)
10. Power-system analysis: formulas, fault solutions, stability & protection
11. Error model
12. Migration table
13. Golden tests & benchmarks
14. Cross-references

---

# 1. CIRCUITS, PHASORS & THREE-PHASE TRANSFORMATIONS (`$std::science::circuits`)

- **Nodal/Mesh Matrix Solvers ($Y V = I$)**: AC steady-state complex phasors, Thevenin/Norton equivalents, resonant RLC, Maximum Power Transfer, Three-Phase Balanced & Unbalanced Analysis.
- **Symmetrical Components (`fortescue_012`)**: Zero-, Positive-, Negative-sequence ($A_{012} = \frac{1}{3}[1, 1, 1; 1, a, a^2; 1, a^2, a]$) extraction for unbalanced grids & faults.
- **Clarke ($\alpha\beta 0$) & Park ($dq0$) Reference-Frame Transformations**: Exact power-invariant and amplitude-invariant transforms powering dynamic AC motors, generators, and grid-tied inverters!

---

# 2. TRANSFORMERS, MOTORS & GENERATORS MODELING (`$std::science::machines`)

| Machine / Transformer Type | Steady-State & Dynamic Model | Key Equations & Outputs |
| :--- | :--- | :--- |
| **Transformers (1-$\phi$ & 3-$\phi$)** | Exact **Steinmetz T-Model** (`R1, X1, Rc, Xm, R2', X2'`), `Y-Y`/`Y-Delta`/`Delta-Y` clock phase, Autotransformer, **Jiles–Atherton** core hysteresis & magnetizing inrush ODE | `efficiency_and_regulation`, `open_short_circuit_id`, `inrush_transient_ode` |
| **DC Motors & Generators** | Separately Excited, Shunt, Series, Compound, PMDC ($L_a \dot{i}_a + R_a i_a + K_e\omega = V_a$, $J\dot{\omega} + B\omega = K_t i_a - T_L$) | `step_transient`, `torque_speed_curve` |
| **3-Phase Induction (`IM` / `DFIG`)** | Slip $s$ equivalent circuit + **5th-Order `$dq0$` Flux-Linkage ODE**, Thevenin breakdown torque, `V/f` & **Field-Oriented Control (`FOC`)** | `InductionMotorDq0`, `steady_torque_slip`, `simulate_dq0_startup` |
| **Synchronous Motors & Generators (`SM` / `PMSM`)** | Salient-pole & Cylindrical rotor ($E_f, X_d, X_q, X_d', X_d''$), Power-Angle curve, **Swing Equation** $M\ddot{\delta} + D\dot{\delta} = P_m - P_e$ | `SynchronousGen`, `power_angle_curve`, `solve_swing_equation` |
| **BLDC & Stepper Machines** | Trapezoidal back-EMF commutation + cogging/detent torque ripple | `step_commutation` |

---

# 3. POWER SYSTEMS, LOAD FLOW, FAULTS & SWITCHGEAR / PROTECTION RELAYS (`$std::science::powersystems`)

- **Grid Power Flow & Optimal Dispatch**: Sparse complex **$Y_{\text{bus}}$** builder (`Pi` transmission lines, tap-changing transformers, shunt caps), **Newton–Raphson**, **Fast Decoupled (`FDLF`)**, **Gauss–Seidel**, **`DC-OPF` / `AC-OPF`** (`PQ`, `PV`, `Slack` buses).
- **Short-Circuit Fault Analysis**: Balanced 3-Phase and Unbalanced **Single Line-to-Ground (`SLG`)**, **Line-to-Line (`LL`)**, & **Double Line-to-Ground (`DLG`)** faults using sequence networks ($Z_{\text{bus}}^0, Z_{\text{bus}}^1, Z_{\text{bus}}^2$).
- **Switchgear, Arc Extinction & Protection Relays**: **Circuit Breakers (`SF6`, `Vacuum`, `AirBlast`)** modeled with **Cassie & Mayr Arc Differential Equations**, **Transient Recovery Voltage (`TRV` / `RRRV`)**, asymmetric DC-offset peak interrupting current, **CT/PT** saturation models, and **`50/51` IDMT Overcurrent (`IEC` Standard/Very/Extremely Inverse)**, **`87` Differential**, & **`21` Mho Distance Zones 1–3** relays modeled natively as a `$stmac`!

```vetra
$enum: TransformerWinding { WyeWye0, WyeDelta11, DeltaWye1, DeltaDelta0, ZigZag }
@error_band("E13730..E13749", discr: "external")
$enum: FaultType          { Balanced3Phase, SingleLineToGroundSLG, LineToLineLL, DoubleLineToGroundDLG }
$enum: BreakerMedium      { Sf6Gas, VacuumInterrupter, AirBlast, SolidStateHybrid }
$enum: RelayIdmtCurve     { IecStandardInverse, IecVeryInverse, IecExtremelyInverse, IeeeModeratelyInverse, IecLongTimeInverse }

$cls: "PowerTransforms" {
    $mtd: "fortescue_to_012"(Arr[cmplx-float64:3] Va_Vb_Vc) -> Arr[cmplx-float64:3];
    $mtd: "clarke_abc_to_ab0"(Arr[float64:3] abc) -> Arr[float64:3];
    $mtd: "park_ab0_to_dq0"(Arr[float64:3] ab0, float64 theta_rad) -> Arr[float64:3];
}

$cls: "Transformer3Phase" {
    $field: float64 mva_rating; $field: float64 kv_primary; $field: float64 kv_secondary;
    $field: float64 r_pu; $field: float64 x_pu; $field: float64 rc_pu; $field: float64 xm_pu;
    $field: TransformerWinding vector_group;
    $fn:"efficiency_and_regulation"($self_ref, float64 load_pu, float64 pf, bool lagging <- true) -> (float64 eff, float64 reg_pct);
    $fn:"per_unit_series_z"($self_ref) -> cmplx-float64;
}

$cls: "InductionMotorDq0" {
    $mtd: "from_nameplate_kw"(float64 p_kw, u32 poles, float64 v_ll_rms, float64 freq_hz) -> InductionMotorDq0;
    $mtd: "steady_torque_vs_slip"($self_ref, float64 slip_s) -> (float64 torque_nm, float64 i_stator_a, float64 pf);
    $mtd: "simulate_dq0_startup"($self_ref, float64 load_torque_nm, Arr[float64:2] t_span) -> OdeResult;
}

$struct: LoadFlowResult { Vec[float64] v_mag_pu; Vec[float64] v_ang_rad; Vec[cmplx-float64] bus_injections_s; u32 iters; bool converged; }
$struct: BreakerInterruptReport { bool arc_extinguished_at_zero; float64 peak_trv_kv; float64 rrrv_kv_per_us; float64 arc_energy_kj; }

$cls: "PowerGridSolver" {
    $mtd: "newton_raphson_load_flow"(&PowerGridModel grid, float64 tol <- 1e-6) -> LoadFlowResult;
    $mtd: "short_circuit_fault"(&PowerGridModel grid, u32 fault_bus, FaultType kind, cmplx-float64 z_fault_pu <- 0.0) -> (Arr[cmplx-float64:3] I_fault_abc_pu, $arr[cmplx-float64] bus_v_during);
    $mtd: "equal_area_stability"(float64 Pm_pu, float64 Pmax_pre, float64 Pmax_fault, float64 Pmax_post, float64 H_inertia_s, float64 freq_hz <- 50.0) -> (float64 critical_clearing_angle_rad, float64 cct_sec);   # cct exact for Pmax_fault == 0, see section 10.3
}

$cls: "CircuitBreakerArc" {
    $mtd: "simulate_cassie_mayr_trip"(&BreakerSpec cb, float64 i_fault_ka) -> BreakerInterruptReport;
    $mtd: "idmt_relay_trip_time"(RelayIdmtCurve curve, float64 i_pickup_a, float64 i_fault_a, float64 tms_dial) -> float64;
}

# Switchgear & Protection Relay Trip State Machine ($stmac)
$struct: $state_cb_closed_normal   { bool trip_coil_energized; float64 line_i_rms_a; float64 sf6_pressure_bar; }
$struct: $state_cb_relay_pickup    { float64 pickup_ratio; float64 timer_elapsed_s; float64 target_idmt_s; }
$struct: $state_cb_arc_extinction  { float64 contact_gap_mm; float64 arc_conductance_g; float64 trv_kv; }
$struct: $state_cb_open_isolated   { bool mechanically_latched; bool lock_out; }

$stmac: ($name <- "switchgear_breaker_relay_fsm"; $model <- deterministic-finite-automaton) {
    $states: [$struct:$state_cb_closed_normal, $struct:$state_cb_relay_pickup, $struct:$state_cb_arc_extinction, $struct:$state_cb_open_isolated];
    $init: $struct:$state_cb_closed_normal;
    $transition: (from: $state_cb_closed_normal, to: $state_cb_relay_pickup,   on: trigger, if: $state_cb_closed_normal.line_i_rms_a > 1200.0);
    $transition: (from: $state_cb_relay_pickup,  to: $state_cb_arc_extinction, on: clock,   if: $state_cb_relay_pickup.timer_elapsed_s >= $state_cb_relay_pickup.target_idmt_s);
    $transition: (from: $state_cb_arc_extinction,to: $state_cb_open_isolated,  on: clock,   if: $state_cb_arc_extinction.arc_conductance_g <= 1e-6);
    $transition: (from: $state_cb_open_isolated, to: $state_cb_closed_normal,  on: reset);
}

$export: {
    TransformerWinding, FaultType, BreakerMedium, RelayIdmtCurve,
    PowerTransforms, Transformer3Phase, InductionMotorDq0, LoadFlowResult,
    BreakerInterruptReport, PowerGridSolver, CircuitBreakerArc, switchgear_breaker_relay_fsm,
    SymmetricalComponents3Phase, PowerFlowBusSpec, PowerFlowSolution, ParkDq0Transform,
    BodeFrequencyResponse, StateSpaceLtiSystem, PowerSystemsError, $state_grid_bus_uninitialized,
    $state_grid_ybus_admittance_built, $state_grid_newton_raphson_mismatch, $state_grid_jacobian_factorizing, $state_grid_reactive_q_limit_clamped,
    $state_grid_power_flow_converged, $state_grid_voltage_collapse_fault, GridPowerFlowStateMachine, solve_ac_grid_power_flow_pipeline,
    ClarkeConvention, ThreePhasePower, NodalSolution, TheveninEquivalent, RlcResonance, CircuitTheory,
    TransformerTestData, MachineOperatingPoint, DcMotorParams, SalientPoleParams, InductionParams, MachineModels,
    SequenceNetworks, FaultSolution, StabilityResult, BranchSpec, PowerSystemAnalysis, GridBusType, PowerGridModel, BreakerSpec
};
```

---

# 4. AC POWER FLOW (NEWTON–RAPHSON), FORTESCUE SYMMETRICAL COMPONENTS & LTI CONTROL (`$std::science::electrical::grid`)

## 4.1 Three-Phase Power Grids, Park $dq0$ / Clarke $\alpha\beta 0$ & State-Space Control
- **AC Power Flow & Fault Analysis (`PowerFlowSolution`)**: Nodal admittance matrix $\mathbf{Y}_{\text{bus}}$, Slack / PV / PQ bus formulation, full **Newton–Raphson AC Power Flow** with the $2\times 2$ block Jacobian $\begin{bmatrix} H & N \\ M & L \end{bmatrix}$ of its four sub-matrices ($\partial P/\partial \theta, \partial P/\partial |V|, \partial Q/\partial \theta, \partial Q/\partial |V|$), Fast-Decoupled $XB$ load flow, and **Fortescue Symmetrical Components** (Positive $V_1$, Negative $V_2$, Zero $V_0$ sequence networks for Single-Line-to-Ground `SLG` and Line-to-Line short-circuit fault currents).
- **Motor Drive Reference Frames (`ParkDq0Transform`)**: Power-invariant and amplitude-invariant **Clarke ($\alpha\beta 0$)** and **Park ($dq0$)** synchronous frame transformations for PMSM / induction motor Field-Oriented Control (`FOC`) and grid-tied inverter Phase-Locked Loops (`PLL`).
- **LTI Control Systems (`StateSpaceLtiSystem`)**: Continuous/discrete state-space $(\mathbf{A}, \mathbf{B}, \mathbf{C}, \mathbf{D})$, Kalman controllability & observability Gramians, **LQR Algebraic Riccati Equation (`CARE`/`DARE`)** optimal gain $\mathbf{K}$, and Bode/Nyquist gain & phase margins.

```vetra
$enum: GridBusType       { SlackReference, PvGenerator, PqLoad }
@error_band("E12440..E12459")
$enum: PowerSystemsError : uint16 {
    ERR_POWER_SYSTEMS_JACOBIAN_SINGULAR_VOLTAGE_COLLAPSE = 12440,
    ERR_POWER_SYSTEMS_MAX_POWER_FLOW_ITERATIONS_EXCEEDED = 12441,
    ERR_POWER_SYSTEMS_UNCONTROLLABLE_STATE_SPACE_PAIR = 12442,
    ERR_POWER_SYSTEMS_NON_STABILIZABLE_RICCATI = 12443,
    ERR_POWER_SYSTEMS_NO_SLACK_BUS = 12444,
    ERR_POWER_SYSTEMS_MULTIPLE_SLACK_BUSES = 12445,
    ERR_POWER_SYSTEMS_ISLANDED_NETWORK = 12446,
    ERR_POWER_SYSTEMS_INVALID_PER_UNIT_BASE = 12447,
    ERR_POWER_SYSTEMS_INVALID_PARAMETER = 12448,
    ERR_POWER_SYSTEMS_SINGULAR_SEQUENCE_NETWORK = 12449,
    ERR_POWER_SYSTEMS_ODE_FAILURE = 12450,
    ERR_POWER_SYSTEMS_UNKNOWN_BUS = 12451,
    ERR_POWER_SYSTEMS_TRANSFORMER_VECTOR_GROUP_MISMATCH = 12452,
    ERR_POWER_SYSTEMS_DIMENSION_MISMATCH = 12453,
    ERR_POWER_SYSTEMS_NOT_SYMMETRIC_MATRIX = 12454
}

$struct: PowerFlowBusSpec {
    u32 bus_id;
    GridBusType bus_type;
    float64 p_injected_pu;
    float64 q_injected_pu;
    float64 v_mag_pu <- 1.0;
    float64 v_angle_rad <- 0.0;
    float64 q_min_pu <- -99.0;
    float64 q_max_pu <- 99.0;
}

$struct: PowerFlowSolution {
    $arr[float64] v_magnitudes_pu;
    $arr[float64] v_angles_rad;
    $arr[cmplx-float64] bus_injections_S_pu;
    float64 total_active_loss_pu;
    u32 iterations;
    float64 max_power_mismatch_pu;
}

$struct: SymmetricalComponents3Phase {
    cmplx-float64 zero_seq_v0;
    cmplx-float64 positive_seq_v1;
    cmplx-float64 negative_seq_v2;
    float64 unbalance_factor_pct;
}

$struct: StateSpaceLtiSystem {
    Mat[float64] A_state;
    Mat[float64] B_input;
    Mat[float64] C_output;
    Mat[float64] D_feedthrough;
}

$cls: "GridAndControlSystemsEngine" {
    $mtd: "fortescue_abc_to_012"(Arr[cmplx-float64:3] phase_abc) -> SymmetricalComponents3Phase;
    $mtd: "park_abc_to_dq0"(Arr[float64:3] phase_abc, float64 theta_elec_rad) -> Arr[float64:3];
    $mtd: "park_dq0_to_abc"(Arr[float64:3] dq0, float64 theta_elec_rad) -> Arr[float64:3];
    $mtd: "solve_newton_raphson_power_flow"(&Mat[cmplx-float64] Y_bus, &$arr[PowerFlowBusSpec] buses, float64 tol_pu <- 1e-8, u32 max_iters <- 50u) -> Result[PowerFlowSolution, PowerSystemsError];
    $mtd: "solve_lqr_care"(&StateSpaceLtiSystem sys, &Mat[float64] Q_state_cost, &Mat[float64] R_input_cost) -> Result[(Mat[float64] K_gain, Mat[float64] P_riccati), PowerSystemsError];
    $mtd: "bode_margins"(&$arr[float64] num_s, &$arr[float64] den_s) -> (float64 gain_margin_dB, float64 phase_margin_deg, float64 wg_rad_s, float64 wp_rad_s);
}
```

---

# 5. NEWTON–RAPHSON AC POWER FLOW PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_grid_bus_uninitialized {
    u32 bus_count;
}

$struct: $state_grid_ybus_admittance_built {
    u32 bus_count;
    u32 branch_nnz;
}

$struct: $state_grid_newton_raphson_mismatch {
    u32 iteration;
    float64 max_dp_pu;
    float64 max_dq_pu;
}

$struct: $state_grid_jacobian_factorizing {
    u32 iteration;
    float64 jacobian_rcond;
}

$struct: $state_grid_reactive_q_limit_clamped {
    u32 converted_pv_to_pq_bus_id;
    float64 clamped_q_pu;
}

$struct: $state_grid_power_flow_converged {
    PowerFlowSolution solution;
}

$struct: $state_grid_voltage_collapse_fault {
    PowerSystemsError error_code;
    u32 weakest_bus_id;
}

$stmac: ($name <- "GridPowerFlowStateMachine"; $model <- finite-state-machines) {
    $states: [$struct:$state_grid_bus_uninitialized, $struct:$state_grid_ybus_admittance_built, $struct:$state_grid_newton_raphson_mismatch, $struct:$state_grid_jacobian_factorizing, $struct:$state_grid_reactive_q_limit_clamped, $struct:$state_grid_power_flow_converged, $struct:$state_grid_voltage_collapse_fault];
    $init: $struct:$state_grid_bus_uninitialized;
    # terminal states (no outgoing transition): $state_grid_power_flow_converged, $state_grid_voltage_collapse_fault

    $transition: (from: $state_grid_bus_uninitialized, to: $state_grid_ybus_admittance_built, on: trigger);   # "assemble_sparse_nodal_ybus"
    $transition: (from: $state_grid_ybus_admittance_built, to: $state_grid_newton_raphson_mismatch, on: trigger);   # "evaluate_complex_power_injections"
    $transition: (from: $state_grid_newton_raphson_mismatch, to: $state_grid_power_flow_converged, on: trigger);   # "mismatch_inf_norm_below_tolerance"
    $transition: (from: $state_grid_newton_raphson_mismatch, to: $state_grid_reactive_q_limit_clamped, on: trigger);   # "pv_bus_exceeds_q_var_limit"
    $transition: (from: $state_grid_reactive_q_limit_clamped, to: $state_grid_jacobian_factorizing, on: trigger);   # "switch_pv_bus_to_pq_and_rebuild_J"
    $transition: (from: $state_grid_newton_raphson_mismatch, to: $state_grid_jacobian_factorizing, on: trigger);   # "assemble_polar_4block_jacobian"
    $transition: (from: $state_grid_jacobian_factorizing, to: $state_grid_voltage_collapse_fault, on: trigger);   # "jacobian_singular_saddle_node_bifurcation"
    $transition: (from: $state_grid_jacobian_factorizing, to: $state_grid_newton_raphson_mismatch, on: trigger);   # "apply_voltage_angle_magnitude_update"
}

# vmem tier placement: $tier2_dram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "solve_ac_grid_power_flow_pipeline"(&Mat[cmplx-float64] Y_bus, &$arr[PowerFlowBusSpec] buses) -> Result[PowerFlowSolution, PowerSystemsError] {
    $ret GridAndControlSystemsEngine::solve_newton_raphson_power_flow(Y_bus, buses, 1e-8, 50u);
}
```

---

# 6. MISSING STRUCTS, EDGE CASES & SMOKE TEST

## 6.1 Missing Structs (`PowerGridModel`, `BreakerSpec`, `ParkDq0Transform`, `BodeFrequencyResponse`)

```vetra
$struct: PowerGridModel {
    Mat[cmplx-float64] y_bus;
    $arr[PowerFlowBusSpec] buses;
    float64 base_mva <- 100.0;
}

$struct: BreakerSpec {
    BreakerMedium medium;
    float64 rated_kv;
    float64 rated_interrupt_ka;
    float64 cassie_tau_s;
    float64 mayr_power_loss_w;
}

$struct: ParkDq0Transform {
    bool power_invariant <- true;
    $mtd: "forward"($self_ref, Arr[float64:3] abc, float64 theta_rad) -> Arr[float64:3];
    $mtd: "inverse"($self_ref, Arr[float64:3] dq0, float64 theta_rad) -> Arr[float64:3];
}

$struct: BodeFrequencyResponse {
    $arr[float64] omega_rad_s;
    $arr[float64] mag_db;
    $arr[float64] phase_deg;
}
```

## 6.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `PowerSystemsError` | Notes |
| :--- | :--- | :--- |
| `solve_newton_raphson_power_flow` at voltage collapse | `Err(PowerSystemsError::ERR_POWER_SYSTEMS_JACOBIAN_SINGULAR_VOLTAGE_COLLAPSE)` (E12440) | Transitions `$stmac` to `$state_grid_voltage_collapse_fault` |
| `idmt_relay_trip_time` with `i_fault_a <= i_pickup_a` | Returns `+inf` (no trip) | IEC 60255 inverse-time curve asymptotic at `I / Is == 1` |
| `PowerTransforms::fortescue_to_012` / `park_abc_to_dq0` | `O(1)` register-only arithmetic | Zero heap allocation; safe for real-time `$pl` motor drives |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `PowerSystemsError` -> `@error_band("E12440..E12459")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `PowerTransforms`, `PowerGridSolver`, and `GridAndControlSystemsEngine` are stateless & `$sync`-safe; `Y_bus` and Jacobian factorizations reside in `$vmem.$tier2_dram`.

```vetra
$test: "science_powersystems_fortescue_and_idmt_smoke" {
    # Balanced positive-sequence 3-phase phasors (1, a^2, a) -> V0=0, V1=1, V2=0
    $var: Arr[cmplx-float64:3] abc <- [1.0 + 0.0j, -0.5 - 0.86602540378j, -0.5 + 0.86602540378j];
    $var: SymmetricalComponents3Phase seq <- GridAndControlSystemsEngine::fortescue_abc_to_012(abc);
    assert_true(seq.positive_seq_v1.abs() > 0.99);
    assert_true(seq.zero_seq_v0.abs() < 1e-9);
    assert_true(seq.negative_seq_v2.abs() < 1e-9);
}
```

---

# 7. UNITS, CONVENTIONS, EXECUTION MODEL & NUMERIC CONTRACTS

**Units and sign conventions (normative for the whole file).** SI units unless a name ends in `_pu` (per unit). Phasors are **RMS** (peak = `sqrt(2)` times RMS), angles in radians, phase sequence `a-b-c` (counter-clockwise rotation, `b` lags `a` by `120 deg`), `a = exp(j 2 pi / 3)` (the Fortescue operator, `1 + a + a^2 = 0`). Injections use the **generator convention**: `P > 0`, `Q > 0` is power delivered *into* the network, so a load has negative `p_injected_pu`. Per-unit bases: `S_base` (VA, three-phase), `V_base` (line-to-line volts), `Z_base = V_base^2 / S_base`, `I_base = S_base / (sqrt(3) V_base)`; converting a quantity to a new base multiplies the per-unit impedance by `(S_new / S_old) (V_old / V_new)^2`. A non-positive base returns `ERR_POWER_SYSTEMS_INVALID_PER_UNIT_BASE`.

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Reference-frame transforms (`fortescue_*`, `clarke_*`, `park_*`), steady-state formulas (`efficiency_and_regulation`, `steady_torque_vs_slip`, `idmt_relay_trip_time`, `equal_area_stability`, fault currents from sequence networks), `O(1)` | COMPUTE, allocation-free, register-only | Safe on a `$nano_routine` motor-drive loop (typical `20 kHz` FOC period `50 us`); never parks. |
| Dense/sparse network solves (`newton_raphson_load_flow`, `short_circuit_fault`, `Ybus` build, DC power flow) | COMPUTE up to `n_bus <= 2000`, cooperative `$yield` between Newton iterations; `*_async` forms above that | `_async` returns `$handle[Result[T, PowerSystemsError]]`, completion via `$intr_cycle`. |
| Time-domain simulation (`simulate_dq0_startup`, `simulate_cassie_mayr_trip`, `inrush_transient_ode`, `solve_swing_equation`, `step_transient`, multi-machine transient stability) | ASYNC always | Integrate through [`std-advmath-diffeq-library.md`](../math/std-advmath-diffeq-library.md) (stiff `BDF`/`Radau` for machines and arcs); return `$handle[OdeResult]`; a cancelled run returns the last accepted step. |
| SYNC-GATE | none | This library owns no top-half ISR, capability trap or durability fence; gate-drive/PWM interrupts belong to the systems libraries. |

Memory: `Y_bus` is sparse CSR in `$tier2_dram` (`$tier0_cache` for `n_bus <= 64`); Jacobian factorisations are `$tier2_dram`; time-domain state vectors are `$tier0_cache`. Numerics: complex arithmetic of `cmplx-float64`; load flow and fault solves are deterministic for a fixed ordering (sparse LU with AMD ordering and a fixed tie-break), bit-identical on x86-64 and ARM64 under `$fenv: ($round <- FE_TONEAREST)`.

---

# 8. CIRCUITS & THREE-PHASE THEORY (`$std::science::circuits`) — SPECIFICATION

## 8.1 AC steady state, equivalents and resonance

| Topic | Formula | API |
| :--- | :--- | :--- |
| Nodal analysis | `Y V = I` with `Y_ii = sum of admittances at node i`, `Y_ij = -admittance(i, j)`; reference node removed | `solve_nodal_ac` (sparse LU; floating subnetwork -> `ERR_POWER_SYSTEMS_ISLANDED_NETWORK`) |
| Thevenin / Norton | `Z_th = Z_oc / I_sc` seen from the port, `V_th = V_oc`; `I_N = V_th / Z_th` | `thevenin_equivalent` |
| Maximum power transfer | `Z_L = Z_th^*` (complex conjugate match), `P_max = |V_th|^2 / (4 Re Z_th)` | `max_power_transfer` |
| Series RLC | `omega_0 = 1/sqrt(LC)`, `Q = (1/R) sqrt(L/C)`, `BW = omega_0 / Q = R/L` | `rlc_resonance` |
| Parallel RLC | `Q = R sqrt(C/L)`, `BW = 1/(RC)` | |
| Three-phase balanced | `S = sqrt(3) V_LL I_L`, `P = sqrt(3) V_LL I_L cos(phi)`; `V_LL = sqrt(3) V_ph (angle +30 deg)`; `Z_Delta = 3 Z_Y` | `three_phase_power` |
| Complex power | `S = V I^*`, `P = Re S`, `Q = Im S`, `pf = P/|S|`; capacitor for power-factor correction `Q_c = P (tan phi_1 - tan phi_2)` | `power_factor_correction` |

Numeric check used by the tests: series RLC with `L = 1 mH`, `C = 1 uF`, `R = 10 ohm` gives `omega_0 = 31 622.78 rad/s` (`5032.92 Hz`), `Q = 3.1623`, `BW = 10 000 rad/s`.

## 8.2 Fortescue, Clarke and Park (exact matrices)

With `a = exp(j 2 pi / 3)`:

| Transform | Definition |
| :--- | :--- |
| Analysis (`abc -> 012`) | `V0 = (Va + Vb + Vc)/3`, `V1 = (Va + a Vb + a^2 Vc)/3`, `V2 = (Va + a^2 Vb + a Vc)/3` (matrix `(1/3)[[1,1,1],[1,a,a^2],[1,a^2,a]]`) |
| Synthesis (`012 -> abc`) | `Va = V0 + V1 + V2`, `Vb = V0 + a^2 V1 + a V2`, `Vc = V0 + a V1 + a^2 V2` |
| Power in sequence components | `S = 3 (V0 I0^* + V1 I1^* + V2 I2^*)` (note the factor `3`: the sequence matrix is not unitary) |
| Voltage unbalance factor | `VUF = |V2| / |V1| * 100 %`, stored in `unbalance_factor_pct`; zero-sequence factor `|V0|/|V1|` |
| Clarke, amplitude-invariant | `[alpha; beta; gamma0] = (2/3) [[1, -1/2, -1/2],[0, sqrt(3)/2, -sqrt(3)/2],[1/2, 1/2, 1/2]] [a; b; c]` |
| Clarke, power-invariant | `sqrt(2/3) [[1, -1/2, -1/2],[0, sqrt(3)/2, -sqrt(3)/2],[1/sqrt(2), 1/sqrt(2), 1/sqrt(2)]]` (orthogonal: inverse = transpose) |
| Park (rotating frame, `d` aligned to `theta`) | `d = alpha cos(theta) + beta sin(theta)`, `q = -alpha sin(theta) + beta cos(theta)`, `0 = gamma0`; inverse is the transpose rotation |

Check: balanced `abc = [cos th, cos(th - 2 pi/3), cos(th + 2 pi/3)]` transforms (amplitude-invariant Clarke, Park angle `th`) to `d = 1`, `q = 0` to `1e-16` (here `th = 0.7`: `alpha = 0.7648421873`, `beta = 0.6442176872`); with the power-invariant matrices `d = sqrt(3/2) = 1.2247448714`. Frame choice: with `theta = omega t` a *positive-sequence* set is constant in `dq`; a negative-sequence set rotates at `-2 omega` (the ripple a PLL must reject).

```vetra
$enum: ClarkeConvention { AmplitudeInvariant, PowerInvariant }

$struct: ThreePhasePower { float64 p_w; float64 q_var; float64 s_va; float64 power_factor; bool lagging; }
$struct: NodalSolution   { $arr[cmplx-float64] node_voltages; $arr[cmplx-float64] branch_currents; }
$struct: TheveninEquivalent { cmplx-float64 v_th; cmplx-float64 z_th; }
$struct: RlcResonance { float64 omega0_rad_s; float64 f0_hz; float64 q_factor; float64 bandwidth_rad_s; }

$cls: "CircuitTheory" {
    $static $method: "solve_nodal_ac"(&Mat[cmplx-float64] y_nodal, &$arr[cmplx-float64] i_injected) -> Result[NodalSolution, PowerSystemsError];
    $static $method: "thevenin_equivalent"(&Mat[cmplx-float64] y_nodal, u32 port_plus, u32 port_minus) -> Result[TheveninEquivalent, PowerSystemsError];
    $static $method: "max_power_transfer"(&TheveninEquivalent th) -> (cmplx-float64 z_load_opt, float64 p_max_w);
    $static $method: "rlc_resonance"(float64 r_ohm, float64 l_h, float64 c_f, bool series <- true) -> Result[RlcResonance, PowerSystemsError];
    $static $method: "three_phase_power"(float64 v_ll_rms, cmplx-float64 i_line_rms, float64 v_angle_rad <- 0.0) -> ThreePhasePower;
    $static $method: "power_factor_correction"(float64 p_w, float64 pf_from, float64 pf_to) -> Result[float64, PowerSystemsError];        # required capacitor kvar
    $static $method: "clarke"(Arr[float64:3] abc, ClarkeConvention conv <- ClarkeConvention::AmplitudeInvariant) -> Arr[float64:3];
    $static $method: "clarke_inverse"(Arr[float64:3] ab0, ClarkeConvention conv <- ClarkeConvention::AmplitudeInvariant) -> Arr[float64:3];
    $static $method: "fortescue_012_to_abc"(Arr[cmplx-float64:3] seq012) -> Arr[cmplx-float64:3];
    $static $method: "sequence_power"(Arr[cmplx-float64:3] v012, Arr[cmplx-float64:3] i012) -> cmplx-float64;
}
```

---

# 9. MACHINES & TRANSFORMERS (`$std::science::machines`) — MODELS, FORMULAS & WORKED NUMBERS

## 9.1 Transformers

Per-unit exact T-model: series `r_pu + j x_pu` (referred to one side), shunt branch `rc_pu || j xm_pu` at the primary terminals (approximate/Cantilever model). From the open-circuit test (`V_0`, `I_0`, `P_0` at rated voltage): `R_c = V_0^2 / P_0`, `X_m = 1 / sqrt((I_0/V_0)^2 - (1/R_c)^2)`; from the short-circuit test (`V_sc`, `I_sc`, `P_sc` at rated current): `R_eq = P_sc / I_sc^2`, `Z_eq = V_sc / I_sc`, `X_eq = sqrt(Z_eq^2 - R_eq^2)`. Efficiency at load fraction `k` and power factor `cos(phi)`: `eta = k S cos(phi) / (k S cos(phi) + P_core + k^2 P_cu_rated)`, maximal at `k = sqrt(P_core / P_cu_rated)`. Voltage regulation computed exactly from the phasor `V_1 = V_2 + I (r + j x)` with `I = k (cos(phi) -+ j sin(phi))` (lagging `-`, leading `+`), `reg % = (|V_1| - |V_2|) / |V_2| * 100`; the approximation `reg ~ k (r cos(phi) +- x sin(phi))` is only used for `k (r + x) < 0.1` and always reported with the exact value.

Worked check (per unit, `r = 0.01`, `x = 0.05`, `k = 1`, `pf = 0.8` lagging, `P_core = 0.002`): `|V_1| = 1.038557`, regulation `3.8557 %` (the first-order estimate `0.01*0.8 + 0.05*0.6 = 3.8 %`), efficiency `0.8 / (0.8 + 0.01 + 0.002) = 98.522 %`.

| Vector group | LV displacement against HV (clock convention: LV lags HV by `30 deg` per hour) | Zero-sequence passes? |
| :--- | :--- | :--- |
| `WyeWye0` (Yy0, grounded) | `0 deg` | yes (grounded neutrals, no tertiary) |
| `WyeDelta11` (Yd11) | `+30 deg` (LV leads) | blocked from the delta side (circulates) |
| `DeltaWye1` (Dyn1) | `-30 deg` (LV lags) | provides a zero-sequence path on the wye side |
| `DeltaDelta0` | `0 deg` | blocked |
| `ZigZag` | `0 deg` | acts as a zero-sequence sink (low `Z0`) |

Parallel operation requires equal vector-group phase shift (`ERR_POWER_SYSTEMS_TRANSFORMER_VECTOR_GROUP_MISMATCH`). The Jiles–Atherton core model used by the inrush ODE is `M = M_irr + c (M_an - M_irr)`, effective field `H_e = H + alpha M`, `dM_irr/dH_e = (M_an(H_e) - M_irr) / (k delta - alpha (M_an(H_e) - M_irr))` with `delta = sign(dH/dt)` and the Langevin anhysteretic `M_an = M_s (coth(H_e/a) - a/H_e)`; the inrush peak depends on the residual flux, so `inrush_transient_ode` takes `residual_flux_pu`.

## 9.2 DC machines

Equations (SI, `K_e = K_t = K` in consistent units): `L_a di/dt + R_a i + K omega = V_a`, `J d omega/dt + B omega = K i - T_L`. Steady state: `omega_0 = V/K` (no-load), stall torque `T_s = K V / R_a`, torque-speed line `T = T_s (1 - omega/omega_0)`; maximum mechanical power at `omega = omega_0/2`: `P_max = V^2 / (4 R_a)`. Time constants `tau_e = L_a/R_a`, `tau_m = J R_a / K^2` (valid for `tau_m >> tau_e`; otherwise the second-order poles `s = -(1/(2 tau_e) +- sqrt(1/(4 tau_e^2) - 1/(tau_e tau_m)))`). Check: `R_a = 1`, `K = 0.1`, `V = 100`: `omega_0 = 1000 rad/s`, `T_s = 10 N m`, `P_max = 2500 W`.

## 9.3 Induction machine (per-phase equivalent circuit)

Synchronous speed `n_s = 120 f / p` rpm (`p` poles), `omega_s = 2 pi f / (p/2)` rad/s mechanical, slip `s = (n_s - n)/n_s`. With the Thevenin equivalent seen from the rotor branch (`Z_th = Z_1 || j X_m`, `V_th = V_ph j X_m / (Z_1 + j X_m)`, `Z_1 = R_1 + j X_1`):

`T(s) = (3 / omega_s) |V_th|^2 (R_2'/s) / ((R_th + R_2'/s)^2 + (X_th + X_2')^2)`, breakdown slip `s_max = R_2' / sqrt(R_th^2 + (X_th + X_2')^2)`, `T_max = 3 |V_th|^2 / (2 omega_s (R_th + sqrt(R_th^2 + (X_th + X_2')^2)))`, starting torque `T(1)`. Air-gap power `P_ag = T omega_s`, rotor copper loss `s P_ag`, mechanical power `(1 - s) P_ag`.

Worked check (`400 V` line-line, `50 Hz`, `4` poles, `R_1 = 0.5`, `X_1 = 1.0`, `R_2' = 0.4`, `X_2' = 1.0`, `X_m = 30` ohm per phase, core loss neglected): `n_s = 1500 rpm`, `omega_s = 157.0796 rad/s`, `|V_th| = 223.46 V`, `R_th = 0.4681`, `X_th = 0.9753`; `T(0.03) = 65.417 N m`, stator current `18.029 A` at power factor `0.8617`; `s_max = 0.19704`, `T_max = 190.879 N m`, starting torque `81.94 N m`.

## 9.4 Synchronous machines

Cylindrical rotor: `P = (E_f V / X_s) sin(delta)`; salient pole: `P = (E_f V / X_d) sin(delta) + (V^2 / 2)(1/X_q - 1/X_d) sin(2 delta)`; reactive power `Q = (E_f V cos(delta) - V^2)/X_s` (cylindrical). Swing equation in per unit: `(2H / omega_s) d^2 delta/dt^2 + D d delta/dt = P_m - P_e`, `omega_s = 2 pi f` (electrical), `H` in seconds. Reference-frame speed-voltage equations in `dq0` use the Park transform of section 8.2 with the rotor angle.

## 9.5 BLDC and stepper

BLDC six-step commutation: the back-EMF is a trapezoid with a `120 deg` flat top, electromagnetic torque `T = (e_a i_a + e_b i_b + e_c i_c)/omega`; commutation sector from Hall state `(1..6)`; cogging torque ripple `T_cog = T_0 sin(N_c theta_m)` with `N_c = lcm(slots, poles)`. Stepper: full step `theta_step = 360/(N_r m)` (`N_r` rotor teeth, `m` phases), microstepping sine-cosine current references, holding torque `T_h`, detent torque `T_d`.

```vetra
$struct: TransformerTestData { float64 v_oc; float64 i_oc; float64 p_oc; float64 v_sc; float64 i_sc; float64 p_sc; float64 s_rated_va; }
$struct: MachineOperatingPoint { float64 torque_nm; float64 speed_rpm; float64 current_a; float64 power_factor; float64 efficiency; float64 slip; }
$struct: DcMotorParams { float64 r_a; float64 l_a; float64 k_e; float64 k_t; float64 j_kgm2; float64 b_nms; }
$struct: SalientPoleParams { float64 ef_pu; float64 xd_pu; float64 xq_pu; float64 h_s; float64 d_pu; }
$struct: InductionParams { float64 r1; float64 x1; float64 r2p; float64 x2p; float64 xm; float64 rc; u32 poles; float64 freq_hz; }

$cls: "MachineModels" {
    $static $method: "transformer_from_tests"(&TransformerTestData t) -> Result[Transformer3Phase, PowerSystemsError];
    $static $method: "max_efficiency_load"(&Transformer3Phase t, float64 p_core_pu) -> float64;                   # sqrt(P_core / P_cu)
    $static $method: "dc_torque_speed"(&DcMotorParams m, float64 v_a, float64 omega) -> float64;
    $static $method: "dc_step_transient"(&DcMotorParams m, float64 v_a, float64 t_load_nm, float64 t_end_s) -> $handle[OdeResult];     # ASYNC
    $static $method: "induction_operating_point"(&InductionParams m, float64 v_ll_rms, float64 slip) -> Result[MachineOperatingPoint, PowerSystemsError];
    $static $method: "induction_breakdown"(&InductionParams m, float64 v_ll_rms) -> (float64 s_max, float64 t_max_nm, float64 t_start_nm);
    $static $method: "synchronous_power_angle"(&SalientPoleParams g, float64 v_pu, float64 delta_rad) -> float64;
    $static $method: "swing_equation_step"(&SalientPoleParams g, float64 pm_pu, float64 pmax_pu, float64 delta0_rad, float64 t_end_s, float64 freq_hz <- 50.0) -> $handle[OdeResult];     # ASYNC
    $static $method: "bldc_commutation_sector"(u8 hall_state) -> Result[u8, PowerSystemsError];                   # 1..6, 0/7 invalid
    $static $method: "stepper_step_angle_deg"(u32 rotor_teeth, u32 phases) -> float64;
}
```

---

# 10. POWER-SYSTEM ANALYSIS: FORMULAS, FAULT SOLUTIONS, STABILITY & PROTECTION

## 10.1 `Y_bus` and load flow

> **PENDING CONVENTION (R2-D4-03)**: a continuation power flow / voltage-stability margin API (MATPOWER `runcpf`) is not specified in this revision.

`Y_bus` assembly: for a line `i-k` with series admittance `y = 1/(r + j x)` and total line charging `b_c`: `Y_ii += y + j b_c/2`, `Y_kk += y + j b_c/2`, `Y_ik = Y_ki -= y`. Off-nominal tap `a` (real, on bus `i`): `Y_ii += y/a^2`, `Y_kk += y`, `Y_ik = Y_ki -= y/a` (phase shifter `a = |a| e^{j phi}`: `Y_ik -= y/a^*`, `Y_ki -= y/a`). Shunt `y_sh` adds to `Y_ii`.

Power injections with `theta_ik = theta_i - theta_k`: `P_i = |V_i| sum_k |V_k| (G_ik cos(theta_ik) + B_ik sin(theta_ik))`, `Q_i = |V_i| sum_k |V_k| (G_ik sin(theta_ik) - B_ik cos(theta_ik))`. Newton–Raphson solves `[dP; dQ] = [[H, N],[M, L]] [d theta; d|V|/|V|]` with `H = dP/d theta`, `N = |V| dP/d|V|`, `M = dQ/d theta`, `L = |V| dQ/d|V|`: a **2 x 2 block** Jacobian (four sub-matrices) of dimension `(n - 1) + n_PQ`, quadratic convergence (typically 3-5 iterations at `1e-8 pu`). Fast-decoupled (XB): `B' d theta = dP/|V|`, `B'' d|V| = dQ/|V|` with constant factorised `B'`, `B''` (linear convergence, cheaper per iteration). Gauss–Seidel: `V_i <- (1/Y_ii) ((P_i - j Q_i)/V_i^* - sum_{k != i} Y_ik V_k)`. DC load flow (linearised): `theta = B'^{-1} P` (slack removed), branch flow `P_ik = (theta_i - theta_k)/x_ik`, losses ignored. PV buses whose `Q` leaves `[q_min, q_max]` become PQ at the violated limit (`$state_grid_reactive_q_limit_clamped`).

Worked check (two buses, line `z = 0.02 + j 0.10 pu`, slack `1.0 /_ 0`, load `S_2 = -(0.5 + j 0.2) pu` at bus 2): `V_2 = 0.967874 /_ -2.7241 deg`, line loss `0.006191 + j 0.030957 pu`, slack injection `P_1 = 0.506191 pu`. A network without exactly one slack bus returns `ERR_POWER_SYSTEMS_NO_SLACK_BUS` / `ERR_POWER_SYSTEMS_MULTIPLE_SLACK_BUSES`; a disconnected `Y_bus` returns `ERR_POWER_SYSTEMS_ISLANDED_NETWORK`; no convergence in `max_iters` returns `ERR_POWER_SYSTEMS_MAX_POWER_FLOW_ITERATIONS_EXCEEDED` with the last mismatch in the payload.

## 10.2 Short-circuit solutions from sequence networks

Prefault voltage `V_f` (1.0 pu), fault impedance `Z_f`, sequence Thevenin impedances `Z_1`, `Z_2`, `Z_0` at the faulted bus:

| Fault | Sequence currents | Phase currents |
| :--- | :--- | :--- |
| Balanced 3-phase | `I_1 = V_f / (Z_1 + Z_f)`, `I_0 = I_2 = 0` | `I_a = I_1` |
| Single line-to-ground (a-g) | `I_0 = I_1 = I_2 = V_f / (Z_0 + Z_1 + Z_2 + 3 Z_f)` | `I_a = 3 I_0`, `I_b = I_c = 0` |
| Line-to-line (b-c) | `I_1 = -I_2 = V_f / (Z_1 + Z_2 + Z_f)`, `I_0 = 0` | `I_b = -I_c = -j sqrt(3) I_1` |
| Double line-to-ground (b-c-g) | `I_1 = V_f / (Z_1 + Z_2 || (Z_0 + 3 Z_f))`, `I_2 = -I_1 Z_0e/(Z_2 + Z_0e)`, `I_0 = -I_1 Z_2/(Z_2 + Z_0e)`, `Z_0e = Z_0 + 3 Z_f` | `I_a = 0`, ground current `3 I_0` |

Check (`Z_1 = Z_2 = j0.2`, `Z_0 = j0.1`, `Z_f = 0`): 3-phase `I = -j5.0 pu`; SLG `I_0 = -j2.0`, `I_a = -j6.0 pu`; LL `|I_b| = 4.3301 pu`; DLG `I_1 = -j3.75`, `I_2 = +j1.25`, `I_0 = +j2.5`, `I_a = I_0 + I_1 + I_2 = 0`, ground current `+j7.5 pu`. Bus voltages during the fault use `Z_bus^0, Z_bus^1, Z_bus^2`: `V_k^{(s)} = -Z_{kf}^{(s)} I_f^{(s)}` (+ prefault for sequence 1). Asymmetric peak (IEC 60909): `i_p = kappa sqrt(2) I_k''`, `kappa = 1.02 + 0.98 e^{-3 R/X}`.

## 10.3 Transient stability (equal-area criterion)

Single machine to infinite bus: `P_e = P_max sin(delta)` with `P_max` pre-fault / during-fault / post-fault. Initial angle `delta_0 = asin(P_m / P_max^{pre})`, maximum swing `delta_max = pi - asin(P_m / P_max^{post})`, critical clearing angle `cos(delta_cr) = (P_m (delta_max - delta_0) + P_max^{post} cos(delta_max) - P_max^{fault} cos(delta_0)) / (P_max^{post} - P_max^{fault})`. For a bolted three-phase fault (`P_max^{fault} = 0`) the critical clearing time is exact: `t_cr = sqrt(2 H (delta_cr - delta_0) / (pi f P_m))`; otherwise the swing equation is integrated to find it (`P_e` during the fault is non-zero). The signature of the first draft lacked the system frequency; `equal_area_stability` now takes `freq_hz`.

Worked check (`P_m = 0.8`, `P_max^{pre} = 2.0`, `P_max^{post} = 1.5`, `H = 5 s`, `50 Hz`): with `P_max^{fault} = 0.4`: `delta_0 = 0.41152 rad (23.58 deg)`, `delta_max = 2.57906 rad`, `delta_cr = 1.48107 rad (84.86 deg)`; with a bolted fault (`P_max^{fault} = 0`): `delta_cr = 1.25548 rad (71.93 deg)`, `t_cr = 0.25915 s`.

## 10.4 Protection, breakers and CT/PT

IEC 60255-151 inverse-time characteristic `t = TMS * k / ((I/I_s)^alpha - 1)`:

| `RelayIdmtCurve` | `k` | `alpha` | `t` at `I/I_s = 10`, `TMS = 1` |
| :--- | :--- | :--- | :--- |
| `IecStandardInverse` | `0.14` | `0.02` | `2.9706 s` |
| `IecVeryInverse` | `13.5` | `1.0` | `1.5000 s` |
| `IecExtremelyInverse` | `80.0` | `2.0` | `0.8081 s` |
| `IecLongTimeInverse` (added) | `120.0` | `1.0` | `13.333 s` |
| `IeeeModeratelyInverse` | `t = TD (0.0515/((I/I_s)^{0.02} - 1) + 0.114)` | | `1.2068 s` (`TD = 1`) |

`I <= I_s` never trips (`+inf`); definite-time elements use `t = t_set` for `I > I_s`. ANSI function numbers used by the library: `50` instantaneous overcurrent, `51` time overcurrent, `87` differential (percent-restrained: trip when `|I_1 + I_2| > max(I_min, slope * (|I_1| + |I_2|)/2)`), `21` Mho distance (zone `1` typically `80 %`, zone `2` `120 %`, zone `3` `>= 200 %` of the line impedance; the Mho circle passes through the origin: trip when the apparent impedance lies inside the circle of diameter `Z_reach` at the line angle).

Arc models: Cassie `dg/dt = (1/tau_c)(u^2/U_c^2 - 1) g` (high current, `U_c` constant arc voltage), Mayr `dg/dt = (1/tau_m)(u i/P_0 - 1) g` (near current zero, `P_0` cooling power); the breaker model uses the series combination `1/g = 1/g_C + 1/g_M` (the library parameters `cassie_tau_s`, `mayr_power_loss_w` of `BreakerSpec`). Transient recovery voltage: first-pole-to-clear factor `k_pp = 1.5` for three-phase faults in ungrounded/isolated systems and `1.3` in effectively grounded ones (IEC 62271-100); `RRRV = TRV_peak / t_3`. Successful interruption requires the TRV to stay below the breaker's TRV envelope after current zero. CT saturation: the knee-point voltage `V_k` must exceed `I_f (R_ct + R_b) (1 + X/R)`; PT burden check `S <= S_rated`.

```vetra
$struct: SequenceNetworks { cmplx-float64 z0; cmplx-float64 z1; cmplx-float64 z2; }
$struct: FaultSolution    { Arr[cmplx-float64:3] i_fault_012_pu; Arr[cmplx-float64:3] i_fault_abc_pu; cmplx-float64 i_ground_pu; float64 peak_asymmetric_pu; }
$struct: StabilityResult  { float64 delta0_rad; float64 delta_max_rad; float64 delta_cr_rad; Option[float64] cct_s; }

$cls: "PowerSystemAnalysis" {
    $static $method: "build_ybus"(&$arr[BranchSpec] branches, &$arr[(u32, cmplx-float64)] shunts, u32 n_bus) -> Result[Mat[cmplx-float64], PowerSystemsError];
    $static $method: "dc_power_flow"(&$arr[BranchSpec] branches, &$arr[float64] p_injected_pu, u32 slack_bus) -> Result[(Vec[float64] theta_rad, Vec[float64] branch_flow_pu), PowerSystemsError];
    $static $method: "fast_decoupled_load_flow"(&PowerGridModel grid, float64 tol <- 1e-6, u32 max_iters <- 100u) -> Result[LoadFlowResult, PowerSystemsError];
    $static $method: "gauss_seidel_load_flow"(&PowerGridModel grid, float64 tol <- 1e-6, u32 max_iters <- 1000u, float64 accel <- 1.4) -> Result[LoadFlowResult, PowerSystemsError];
    $static $method: "fault_from_sequence"(FaultType kind, &SequenceNetworks z, cmplx-float64 z_fault <- 0.0, cmplx-float64 v_prefault <- 1.0) -> Result[FaultSolution, PowerSystemsError];
    $static $method: "asymmetric_peak_factor"(float64 r_over_x) -> float64;                                                  # 1.02 + 0.98 exp(-3 R/X)
    $static $method: "equal_area_stability_f"(float64 pm_pu, float64 pmax_pre, float64 pmax_fault, float64 pmax_post, float64 h_s, float64 freq_hz <- 50.0) -> Result[StabilityResult, PowerSystemsError];
    $static $method: "idmt_trip_time"(RelayIdmtCurve curve, float64 i_pickup_a, float64 i_fault_a, float64 tms_or_td) -> float64;
    $static $method: "differential_87_trips"(cmplx-float64 i_primary, cmplx-float64 i_secondary, float64 slope, float64 i_min) -> bool;
    $static $method: "mho_21_trips"(cmplx-float64 z_apparent, cmplx-float64 z_reach) -> bool;
    $static $method: "trv_envelope_ok"(&BreakerSpec cb, float64 trv_peak_kv, float64 rrrv_kv_per_us) -> bool;
}
$struct: BranchSpec { u32 from_bus; u32 to_bus; float64 r_pu; float64 x_pu; float64 b_charging_pu <- 0.0; float64 tap <- 1.0; float64 phase_shift_rad <- 0.0; }
```

Control-system helpers of section 4 follow the standard definitions: controllability matrix `[B, AB, ..., A^{n-1}B]`, observability matrix `[C; CA; ...; CA^{n-1}]`, controllability Gramian `W_c` solving `A W + W A^T = -B B^T`; LQR: `A^T P + P A - P B R^{-1} B^T P + Q = 0`, `K = R^{-1} B^T P` (CARE), discrete `P = A^T P A - A^T P B (R + B^T P B)^{-1} B^T P A + Q` (DARE). The solvers are shared with [`std-control-library.md`](../math/std-control-library.md).

---

# 11. ERROR MODEL (`PowerSystemsError`, band `E12440..E12459`)

Codes `E12440`-`E12443` keep their original numbers (formerly `JacobianSingularVoltageCollapse`, `MaxPowerFlowIterationsExceeded`, `UncontrollableStateSpacePair`, `NonStabilizableRiccati`). `E12444`-`E12454` are new; `E12455`-`E12459` stay free. The classification enum `FaultType` of section 2 is not an error enum and keeps its provisional external band `E13730..E13749` (registry section 8.13).

| Code | Variant | Raised by |
| :--- | :--- | :--- |
| `E12440` | `ERR_POWER_SYSTEMS_JACOBIAN_SINGULAR_VOLTAGE_COLLAPSE` | Newton–Raphson at the saddle-node (loadability limit) |
| `E12441` | `ERR_POWER_SYSTEMS_MAX_POWER_FLOW_ITERATIONS_EXCEEDED` | all iterative load flows |
| `E12442` | `ERR_POWER_SYSTEMS_UNCONTROLLABLE_STATE_SPACE_PAIR` | `(A, B)` not controllable/stabilizable for LQR |
| `E12443` | `ERR_POWER_SYSTEMS_NON_STABILIZABLE_RICCATI` | no stabilising CARE/DARE solution |
| `E12444` | `ERR_POWER_SYSTEMS_NO_SLACK_BUS` | load flow without a slack bus |
| `E12445` | `ERR_POWER_SYSTEMS_MULTIPLE_SLACK_BUSES` | more than one slack bus |
| `E12446` | `ERR_POWER_SYSTEMS_ISLANDED_NETWORK` | disconnected `Y_bus` / floating nodal subnetwork |
| `E12447` | `ERR_POWER_SYSTEMS_INVALID_PER_UNIT_BASE` | non-positive `S_base`/`V_base` |
| `E12448` | `ERR_POWER_SYSTEMS_INVALID_PARAMETER` | negative impedance, bad slip, `pf` outside `(0, 1]`, invalid hall state |
| `E12449` | `ERR_POWER_SYSTEMS_SINGULAR_SEQUENCE_NETWORK` | `Z_0 + Z_1 + Z_2 + 3 Z_f == 0` in a fault solve |
| `E12450` | `ERR_POWER_SYSTEMS_ODE_FAILURE` | wrapped `OdeResult` failure of a time-domain run |
| `E12451` | `ERR_POWER_SYSTEMS_UNKNOWN_BUS` | bus id outside the model |
| `E12452` | `ERR_POWER_SYSTEMS_TRANSFORMER_VECTOR_GROUP_MISMATCH` | paralleling incompatible vector groups |
| `E12453` | `ERR_POWER_SYSTEMS_DIMENSION_MISMATCH` | `Y_bus`/bus-list/state-space dimension conflicts |
| `E12454` | `ERR_POWER_SYSTEMS_NOT_SYMMETRIC_MATRIX` | `Q`, `R` of LQR not symmetric (PSD/PD) |

---

# 12. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Vetra |
| :--- | :--- |
| MATPOWER `runpf`, `makeYbus`, `rundcpf`, `runopf`, `runcpf` (continuation) | `newton_raphson_load_flow`, `build_ybus`, `dc_power_flow`; OPF/continuation: dispatch solvers over [`std-advmath-roots-optimize-library.md`](../math/std-advmath-roots-optimize-library.md) |
| pandapower `runpp`, `rundcpp`, `shortcircuit.calc_sc` | `PowerGridSolver`, `fault_from_sequence` (IEC 60909 peak via `asymmetric_peak_factor`) |
| PyPSA `Network.pf`, `lopf` | `PowerGridSolver`, DC power flow |
| OpenDSS / GridLAB-D distribution solves | `PowerGridSolver` with unbalanced three-phase `Y_bus` (phase-component form) |
| PSS/E, DIgSILENT stability studies | `solve_swing_equation`, `equal_area_stability_f`, multi-machine integration via the ODE library |
| Simulink SimPowerSystems / Simscape Electrical machine blocks | `MachineModels`, `InductionMotorDq0`, `ParkDq0Transform` |
| SPICE `.ac`, `.tran` (RLC, transformers) | `CircuitTheory::solve_nodal_ac`, `rlc_resonance`; transient via ODE |
| MATLAB `lqr`, `dlqr`, `care`, `dare`, `margin`, `ctrb`, `obsv`, `gram` / python-control `lqr`, `margin` | `solve_lqr_care`, `bode_margins`; controllability/observability per section 10.4 and [`std-control-library.md`](../math/std-control-library.md) |
| `scipy.signal.lti`, `scipy.linalg.solve_continuous_are` | `StateSpaceLtiSystem`, CARE/DARE in the decompositions library |
| `scipy.constants` (`mu_0`, `epsilon_0`) for lines | [`std-science-electrodynamics-library.md`](std-science-electrodynamics-library.md) |
| Astropy/Pint units | units live in the physics library [`std-science-library.md`](std-science-library.md); here quantities are SI floats or `_pu` |

---

# 13. GOLDEN TESTS & BENCHMARKS

```vetra
$test: "science_powersystems_transforms_and_faults" {
    # Park of a balanced set is constant (d = 1, q = 0), Fortescue of the negative-sequence set is pure V2
    $var: float64 th <- 0.7;
    $var: Arr[float64:3] abc <- [cos(th), cos(th - 2.0 * pi_v / 3.0), cos(th + 2.0 * pi_v / 3.0)];
    $var: Arr[float64:3] ab0 <- CircuitTheory::clarke(abc, ClarkeConvention::AmplitudeInvariant);
    assert_true(abs(ab0[0] - 0.7648421873) < 1e-9);
    $var: Arr[float64:3] dq0 <- PowerTransforms::park_ab0_to_dq0(ab0, th);
    assert_true(abs(dq0[0] - 1.0) < 1e-12);
    assert_true(abs(dq0[1]) < 1e-12);
    $var: Arr[float64:3] dq0p <- PowerTransforms::park_ab0_to_dq0(CircuitTheory::clarke(abc, ClarkeConvention::PowerInvariant), th);
    assert_true(abs(dq0p[0] - 1.2247448714) < 1e-9);

    $var: SequenceNetworks z <- SequenceNetworks { z0: 0.0 + 0.1j, z1: 0.0 + 0.2j, z2: 0.0 + 0.2j };
    $var: FaultSolution slg <- PowerSystemAnalysis::fault_from_sequence(FaultType::SingleLineToGroundSLG, &z, 0.0 + 0.0j, 1.0 + 0.0j).unwrap();
    assert_true(abs(slg.i_fault_abc_pu[0].abs() - 6.0) < 1e-12);
    $var: FaultSolution dlg <- PowerSystemAnalysis::fault_from_sequence(FaultType::DoubleLineToGroundDLG, &z, 0.0 + 0.0j, 1.0 + 0.0j).unwrap();
    assert_true(dlg.i_fault_abc_pu[0].abs() < 1e-12);
    assert_true(abs(dlg.i_ground_pu.abs() - 7.5) < 1e-12);
    $var: FaultSolution ll <- PowerSystemAnalysis::fault_from_sequence(FaultType::LineToLineLL, &z, 0.0 + 0.0j, 1.0 + 0.0j).unwrap();
    assert_true(abs(ll.i_fault_abc_pu[1].abs() - 4.3301270189) < 1e-9);
}

$test: "science_powersystems_protection_stability_and_machines" {
    assert_true(abs(PowerSystemAnalysis::idmt_trip_time(RelayIdmtCurve::IecStandardInverse, 100.0, 1000.0, 1.0) - 2.9705986) < 1e-6);
    assert_true(abs(PowerSystemAnalysis::idmt_trip_time(RelayIdmtCurve::IecVeryInverse, 100.0, 1000.0, 1.0) - 1.5) < 1e-12);
    assert_true(abs(PowerSystemAnalysis::idmt_trip_time(RelayIdmtCurve::IecExtremelyInverse, 100.0, 1000.0, 1.0) - 80.0 / 99.0) < 1e-12);
    assert_true(PowerSystemAnalysis::idmt_trip_time(RelayIdmtCurve::IecStandardInverse, 100.0, 100.0, 1.0) == inf);

    $var: StabilityResult st <- PowerSystemAnalysis::equal_area_stability_f(0.8, 2.0, 0.0, 1.5, 5.0, 50.0).unwrap();
    assert_true(abs(st.delta0_rad - 0.41151685) < 1e-8);
    assert_true(abs(st.delta_cr_rad - 1.25548135) < 1e-8);
    assert_true(abs(st.cct_s.unwrap() - 0.25915355) < 1e-8);

    $var: InductionParams im <- InductionParams { r1: 0.5, x1: 1.0, r2p: 0.4, x2p: 1.0, xm: 30.0, rc: 1.0e9, poles: 4u, freq_hz: 50.0 };
    $var: auto bd <- MachineModels::induction_breakdown(&im, 400.0);
    assert_true(abs(bd.s_max - 0.197043) < 1e-5);
    assert_true(abs(bd.t_max_nm - 190.879) < 1e-2);
    assert_true(abs(bd.t_start_nm - 81.94) < 1e-1);
    assert_eq(CircuitTheory::rlc_resonance(10.0, 1.0e-3, 1.0e-6, true).unwrap().q_factor > 3.16, true);
}

$test: "science_powersystems_two_bus_load_flow" {
    $var: PowerGridModel grid <- two_bus_demo_grid();       # line 0.02 + j0.10 pu, load -(0.5 + j0.2) pu at bus 2
    $var: LoadFlowResult r <- PowerGridSolver::newton_raphson_load_flow(&grid, 1e-10).unwrap();
    assert_true(r.converged);
    assert_true(abs(r.v_mag_pu[1] - 0.967874) < 1e-6);
    assert_true(abs(r.v_ang_rad[1] * 180.0 / pi_v + 2.7241) < 1e-3);
}

$bench: "newton_raphson_ieee118_like_sparse"(iterations: 100, warmup: 10) {
    $var: PowerGridModel grid <- synthetic_grid(118u);
    black_box(PowerGridSolver::newton_raphson_load_flow(&grid, 1e-8));
}
```

`two_bus_demo_grid` and `synthetic_grid` are fixtures of the library's test crate (a two-bus network with one `BranchSpec` and a ring-plus-chords generator with a fixed seed).

---

# 14. CROSS-REFERENCES

- Package parent: [`std-science-library.md`](std-science-library.md); siblings [`std-science-electrodynamics-library.md`](std-science-electrodynamics-library.md) (fields, transmission-line parameters), [`std-science-mechanics-kinematics-library.md`](std-science-mechanics-kinematics-library.md) (rotor dynamics), [`std-science-thermodynamics-library.md`](std-science-thermodynamics-library.md) (thermal limits).
- Mathematics: [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md), [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md) (sparse LU, Krylov), [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md), [`std-advmath-diffeq-library.md`](../math/std-advmath-diffeq-library.md) (`OdeResult`, stiff solvers), [`std-control-library.md`](../math/std-control-library.md) (LTI/Riccati), [`std-numerics-library.md`](../math/std-numerics-library.md) (complex numbers).
- Conventions: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8, [`state-machines.md`](../../conventions/state-machines.md).
