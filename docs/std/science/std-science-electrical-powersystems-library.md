# SCIENCE PACKAGE MEMBER: ELECTRICAL MACHINES, TRANSFORMERS, POWER SYSTEMS & SWITCHGEAR ($std::science::circuits, machines, powersystems)

- **NOTE**: Member #5 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::circuits`, `$std::science::machines`, and `$std::science::powersystems`, leveraging complex linear algebra in [`$std::linalg`](../math/std-matrix-tensor-library.md) and stiff/non-stiff ODEs in [`$std::advmath::diff_eq`](../math/std-advmath-diffeq-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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
$enum: RelayIdmtCurve     { IecStandardInverse, IecVeryInverse, IecExtremelyInverse, IeeeModeratelyInverse }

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
    $mtd: "equal_area_stability"(float64 Pm_pu, float64 Pmax_pre, float64 Pmax_fault, float64 Pmax_post, float64 H_inertia_s) -> (float64 critical_clearing_angle_rad, float64 cct_sec);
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
    $state_grid_power_flow_converged, $state_grid_voltage_collapse_fault, GridPowerFlowStateMachine, solve_ac_grid_power_flow_pipeline
};
```

---

# 3. AC POWER FLOW (NEWTON–RAPHSON), FORTESCUE SYMMETRICAL COMPONENTS & LTI CONTROL (`$std::science::electrical::grid`)

## 1. Three-Phase Power Grids, Park $dq0$ / Clarke $\alpha\beta 0$ & State-Space Control
- **AC Power Flow & Fault Analysis (`PowerFlowSolution`)**: Nodal admittance matrix $\mathbf{Y}_{\text{bus}}$, Slack / PV / PQ bus formulation, full **Newton–Raphson AC Power Flow** with $4\times 4$ block Jacobian ($\partial P/\partial \theta, \partial P/\partial |V|, \partial Q/\partial \theta, \partial Q/\partial |V|$), Fast-Decoupled $XB$ load flow, and **Fortescue Symmetrical Components** (Positive $V_1$, Negative $V_2$, Zero $V_0$ sequence networks for Single-Line-to-Ground `SLG` and Line-to-Line short-circuit fault currents).
- **Motor Drive Reference Frames (`ParkDq0Transform`)**: Power-invariant and amplitude-invariant **Clarke ($\alpha\beta 0$)** and **Park ($dq0$)** synchronous frame transformations for PMSM / induction motor Field-Oriented Control (`FOC`) and grid-tied inverter Phase-Locked Loops (`PLL`).
- **LTI Control Systems (`StateSpaceLtiSystem`)**: Continuous/discrete state-space $(\mathbf{A}, \mathbf{B}, \mathbf{C}, \mathbf{D})$, Kalman controllability & observability Gramians, **LQR Algebraic Riccati Equation (`CARE`/`DARE`)** optimal gain $\mathbf{K}$, and Bode/Nyquist gain & phase margins.

```vetra
$enum: GridBusType       { SlackReference, PvGenerator, PqLoad }
@error_band("E12440..E12459")
$enum: PowerSystemsError { JacobianSingularVoltageCollapse, MaxPowerFlowIterationsExceeded, UncontrollableStateSpacePair, NonStabilizableRiccati }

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

# 4. NEWTON–RAPHSON AC POWER FLOW PIPELINE & FORMAL `$stmac` SPECIFICATION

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

$stmac: GridPowerFlowStateMachine {
    $states: {
        $state_grid_bus_uninitialized,
        $state_grid_ybus_admittance_built,
        $state_grid_newton_raphson_mismatch,
        $state_grid_jacobian_factorizing,
        $state_grid_reactive_q_limit_clamped,
        $state_grid_power_flow_converged,
        $state_grid_voltage_collapse_fault
    };
    $initial: $state_grid_bus_uninitialized;
    $terminal: { $state_grid_power_flow_converged, $state_grid_voltage_collapse_fault };

    $trans: $state_grid_bus_uninitialized -> $state_grid_ybus_admittance_built : "assemble_sparse_nodal_ybus";
    $trans: $state_grid_ybus_admittance_built -> $state_grid_newton_raphson_mismatch : "evaluate_complex_power_injections";
    $trans: $state_grid_newton_raphson_mismatch -> $state_grid_power_flow_converged : "mismatch_inf_norm_below_tolerance";
    $trans: $state_grid_newton_raphson_mismatch -> $state_grid_reactive_q_limit_clamped : "pv_bus_exceeds_q_var_limit";
    $trans: $state_grid_reactive_q_limit_clamped -> $state_grid_jacobian_factorizing : "switch_pv_bus_to_pq_and_rebuild_J";
    $trans: $state_grid_newton_raphson_mismatch -> $state_grid_jacobian_factorizing : "assemble_polar_4block_jacobian";
    $trans: $state_grid_jacobian_factorizing -> $state_grid_voltage_collapse_fault : "jacobian_singular_saddle_node_bifurcation";
    $trans: $state_grid_jacobian_factorizing -> $state_grid_newton_raphson_mismatch : "apply_voltage_angle_magnitude_update";
}

$@Hod: "vmem_tier"($tier2_ram)
$fn: "solve_ac_grid_power_flow_pipeline"(&Mat[cmplx-float64] Y_bus, &$arr[PowerFlowBusSpec] buses) -> Result[PowerFlowSolution, PowerSystemsError] {
    $ret GridAndControlSystemsEngine::solve_newton_raphson_power_flow(Y_bus, buses, 1e-8, 50u);
}
```

---

# 5. COMPLETE API REFERENCE ADDENDUM — MISSING STRUCTS, EDGE CASES & BENCHMARKS

## 1. Missing Structs (`PowerGridModel`, `BreakerSpec`, `ParkDq0Transform`, `BodeFrequencyResponse`)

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

## 2. Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `PowerSystemsError` | Notes |
| :--- | :--- | :--- |
| `solve_newton_raphson_power_flow` at voltage collapse | `Err(PowerSystemsError::JacobianSingularVoltageCollapse)` | Transitions `$stmac` to `$state_grid_voltage_collapse_fault` |
| `idmt_relay_trip_time` with `i_fault_a <= i_pickup_a` | Returns `+Inf` (no trip) | IEC 60255 inverse-time curve asymptotic at `I / Is == 1` |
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

