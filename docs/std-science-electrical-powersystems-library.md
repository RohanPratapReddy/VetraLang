# SCIENCE PACKAGE MEMBER: ELECTRICAL MACHINES, TRANSFORMERS, POWER SYSTEMS & SWITCHGEAR ($std::science::circuits, machines, powersystems)

- **NOTE**: Member #5 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::circuits`, `$std::science::machines`, and `$std::science::powersystems`, leveraging complex linear algebra in [`$std::linalg`](std-matrix-tensor-library.md) and stiff/non-stiff ODEs in [`$std::advmath::diff_eq`](std-advmath-diffeq-library.md).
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
    TransformerWinding, FaultType, BreakerMedium, RelayIdmtCurve, PowerTransforms,
    Transformer3Phase, InductionMotorDq0, LoadFlowResult, BreakerInterruptReport,
    PowerGridSolver, CircuitBreakerArc, switchgear_breaker_relay_fsm
};
```

