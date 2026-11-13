# STANDARD PHYSICAL SCIENCES, ENGINEERING, OPTICS & QUANTUM PACKAGE ($std::science / pkg: std-science)

- **NOTE**: This specification defines the **`std-science` (`$std::science`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.science" get .` or `$import: $std::science;`).
- **NOTE**: **`std-science`** is structured as a modular **7-file Standard Library Package Collection** powered by [`$std::linalg`](../math/std-matrix-tensor-library.md) (`Mat`, `Vec`, `Tensor`, `eigh`, `svd`, `kron`, `solve`) and [`$std::advmath`](../math/std-advanced-math-library.md) (`DormandPrinceRK45`, `RadauIIA5`, `PdeSolver`, `quad_gk`, `fields`, `cma_es`), covering **Kinematics, Rotational Mechanics & Lagrangian/Hamiltonian Dynamics**, **Classical Electrodynamics & Maxwell `FDTD`**, **Thermodynamics & Statistical Mechanics**, **Electrical Machines (Motors/Transformers/Generators), Power Systems & Switchgear/Relays**, **Geometrical/Wave/Gaussian-Beam Optics**, and **Quantum Mechanics, Approximations, Dirac Equation, QED & Qubits**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-science Package ($default Scope -> Linalg/AdvMath Solvers, SIMD/GPU FDTD, $stmac Relay & Physics)   |
|                                                                                                          |
|  [std-science-library.md]                     Umbrella $pkg: "std-science", SI CODATA-2022, $stmac FSM   |
|   ├── std-science-mechanics-kinematics-library.md     ::kinematics, ::rotational, ::lagrangian           |
|   ├── std-science-electrodynamics-library.md          ::electrodynamics (Coulomb/Biot-Savart/Maxwell)    |
|   ├── std-science-thermodynamics-library.md           ::thermodynamics, ::statmech (EOS/G/H/F/Cycles)    |
|   ├── std-science-electrical-powersystems-library.md  ::circuits, ::machines, ::powersystems (Switchgear)|
|   ├── std-science-optics-library.md                   ::optics (Lenses/Mirrors/ABCD/Fresnel/Fabry-Perot) |
|   └── std-science-quantum-library.md                  ::quantum (Uncertainty/TISE/TDSE/Dirac/QED/Qubits) |
+----------------------------------------------------------------------------------------------------------+
```

## 1. Package File Collection Layout (`std-science`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-science-library.md`](std-science-library.md) | Umbrella (`$std::science`), `constants`, `units` | `$pkg: "std-science"`, CODATA-2022 SI constants, compile-time dimensional `Quantity`, `$stmac: science_multiphysics_solver_fsm`, `$export`, 4 multiphysics worked examples |
| **2** | [`std-science-mechanics-kinematics-library.md`](std-science-mechanics-kinematics-library.md) | `kinematics`, `rotational`, `lagrangian` | Distance/displacement/speed/velocity/accel/**jerk**/snap/crackle/pop, `suvat_solve`, drag trajectories, force/impulse/momentum/Tsiolkovsky rocket, collisions, work/power, **kinetic & potential energies**, Kepler orbits, Navier–Stokes, Special Relativity; **angular displacement/velocity/acceleration**, centripetal/Coriolis, Inertia Tensor + Steiner, **Torque**, **Euler Rigid-Body**, Angular Momentum, Euler–Lagrange & Hamiltonian |
| **3** | [`std-science-electrodynamics-library.md`](std-science-electrodynamics-library.md) | `electrodynamics` | Charges/Coulomb/Gauss/Capacitance/Dielectrics ($\mathbf{E},\mathbf{D},\mathbf{P}$), Lorentz force, Biot–Savart/Ampère–Maxwell/Faraday–Lenz/Inductance ($\mathbf{B},\mathbf{H},\mathbf{M},\mathbf{A}$), Maxwell `FDTD`, Poynting, Liénard–Wiechert, Transmission lines (Smith chart/VSWR), `TE`/`TM` Waveguides, EM tensor $F^{\mu\nu}$ |
| **4** | [`std-science-thermodynamics-library.md`](std-science-thermodynamics-library.md) | `thermodynamics`, `statmech` | EOS (`IdealGas`, `VanDerWaals`, `RedlichKwong`, `PengRobinson`, Virial), Heat $Q$, Work $W$, **$U$, Enthalpy $H$, Helmholtz $F$, Gibbs Free Energy $G$**, Maxwell relations, Clausius–Clapeyron, Carnot/Otto/Diesel/Brayton/Rankine cycles, Fourier conduction, convection, Planck/Stefan–Boltzmann radiation, Partition functions, Fermi–Dirac/Bose–Einstein |
| **5** | [`std-science-electrical-powersystems-library.md`](std-science-electrical-powersystems-library.md) | `circuits`, `machines`, `powersystems` | AC phasors, **Fortescue `012`**, **Park `dq0`**, Clarke $\alpha\beta$; **Transformers** (Steinmetz T-model, 3-phase `Y-Δ`, `pu`, Jiles–Atherton inrush); **Motors & Generators** (DC, 3-phase Induction/`DFIG` `dq0`, Synchronous/`PMSM` Swing Eq, `BLDC`/Stepper); **$Y_{\text{bus}}$ Load Flow (`NR`/`FDLF`/`OPF`), Short-Circuit Faults (`SLG`/`LL`/`DLG`), Switchgear (`SF6`/Vacuum Cassie–Mayr arc, `TRV`, IDMT/`87`/`21` protection relays + `$stmac`)** |
| **6** | [`std-science-optics-library.md`](std-science-optics-library.md) | `optics` | Snell/TIR/Dispersion (`Sellmeier`/`Cauchy`), **Lensmaker's eq**, **Thin/Thick Lens & Mirror equations**, **ABCD Ray Matrices** & cavity stability, Seidel/chromatic aberrations, Fresnel ($R_s, R_p$, Brewster), Jones/Mueller polarization, **Fabry–Pérot Étalon**, Fraunhofer/Fresnel `FFT2D` diffraction, Gaussian beam $q$-propagation & lasers |
| **7** | [`std-science-quantum-library.md`](std-science-quantum-library.md) | `quantum` | **Heisenberg–Robertson uncertainty**, **Density matrix** & **Von Neumann entropy**, **`TISE`/`TDSE` (`SplitStepFourier`/Crank–Nicolson/`Lindblad`)**, **Perturbation (`TIPT`/`TDPT`/Fermi Golden Rule), Variational, `WKB`, Hartree–Fock**, **Klein–Gordon, Dirac ($\gamma^\mu$, Foldy–Wouthuysen)**, **QED (`Feynman` propagators, Mandelstam, `Klein–Nishina`, Schwinger $g-2$, running $\alpha$)**, **Qubits**, Gates, `QFT`, `Grover`, `VQE` |

## 2. Declarative `$pkg` Manifest & Prelude Registration
```vetra
$pkg: {
    $name: "std-science",
    $version: "1.0.0",
    $edition: "2026",
    $scope: "$default",
    $authors: ["Core Language, Physics & Engineering Group"],
    $license: "Apache-2.0",

    $workspace: {
        $members: [
            "std-science-mechanics-kinematics-library.md",
            "std-science-electrodynamics-library.md",
            "std-science-thermodynamics-library.md",
            "std-science-electrical-powersystems-library.md",
            "std-science-optics-library.md",
            "std-science-quantum-library.md"
        ]
    },

    $dependencies: {
        "std-math":       "$default",
        "std-linalg":     "$default",
        "std-advmath":    "$default",
        "std-signals":    "$default",
        "std-transforms": "$default",
        "std-graphics":   "$default"
    },

    $features: {
        "default":   ["kinematics", "electrodynamics", "thermodynamics", "powersystems", "optics", "quantum"],
        "gpu_accel": ["$tier1_vram", "fdtd_gpu", "quantum_statevec_gpu"]
    }
}

at $env:$path::$default <- "std.science" get .
at $env:$path::$default <- "std.science.kinematics" get { "KinematicState1D", "RigidBody3D", "suvat_solve", "euler_rigid_step" }
at $env:$path::$default <- "std.science.electrodynamics" get { "PointCharge", "Electrostatics", "MaxwellFdtdSolver" }
at $env:$path::$default <- "std.science.thermodynamics" get { "ThermoState", "EquationOfState", "GibbsHelmholtz" }
at $env:$path::$default <- "std.science.powersystems" get { "Transformer3Phase", "InductionMotorDq0", "PowerGridLoadFlow", "CircuitBreakerArc" }
at $env:$path::$default <- "std.science.optics" get { "LensElement", "AbcdRayMatrix", "GaussianBeam", "ThinFilmStack" }
at $env:$path::$default <- "std.science.quantum" get { "QuantumState", "DensityMatrix", "SchrodingerSolver", "DiracSolver", "QedScattering", "QuantumCircuit" }
```

---

# 2. SI / CODATA-2022 PHYSICAL CONSTANTS & DIMENSIONAL ANALYSIS (`constants`, `units`)

```vetra
# Exact & CODATA-2022 Fundamental Physical Constants (SI units)
$const: float64 C_LIGHT          <- 299792458.0;            # m/s exact
$const: float64 H_PLANCK         <- 6.62607015e-34;         # J*s exact
$const: float64 HBAR             <- 1.054571817e-34;        # J*s
$const: float64 E_CHARGE         <- 1.602176634e-19;        # C exact
$const: float64 K_BOLTZMANN      <- 1.380649e-23;           # J/K exact
$const: float64 N_AVOGADRO       <- 6.02214076e23;          # mol^-1 exact
$const: float64 R_GAS            <- 8.31446261815324;       # J/(mol*K) exact
$const: float64 G_GRAV           <- 6.67430e-11;            # m^3/(kg*s^2)
$const: float64 EPS0_VACUUM      <- 8.8541878188e-12;       # F/m
$const: float64 MU0_VACUUM       <- 1.25663706127e-6;       # N/A^2
$const: float64 K_COULOMB        <- 8.9875517923e9;         # N*m^2/C^2
$const: float64 M_ELECTRON       <- 9.1093837139e-31;       # kg
$const: float64 M_PROTON         <- 1.67262192595e-27;      # kg
$const: float64 STEFAN_BOLTZMANN <- 5.670374419e-8;         # W/(m^2*K^4)
$const: float64 ALPHA_FINE_STRUCT<- 7.2973525643e-3;        # ~1/137.035999
$const: float64 IMPEDANCE_VAC_Z0 <- 376.730313412;          # Ohms

# Compile-time SI Dimensional Quantity [L^l M^m T^t I^i Theta^th N^n J^j]
$struct: Quantity[i8 L <- 0, i8 M <- 0, i8 T <- 0, i8 I <- 0, i8 TH <- 0, i8 N <- 0, i8 J <- 0] {
    float64 si_value;
    $fn:"convert_to"($self_ref, float64 unit_scale) -> float64;
}
```

---

# 3. MULTIPHYSICS SOLVER STATE MACHINE (`$stmac`) & UNIFIED `$export`

- **CRITICAL INVARIANT**: Every individual state inside `$stmac` MUST strictly be declared as an individual `$struct: $state_*`.

```vetra
$struct: $state_sci_setup_units        { u32 domain_mask; bool dimensions_verified; float64 dt_step; }
$struct: $state_sci_kinematic_step     { float64 t_sim; float64 total_energy_J; float64 angular_mom_norm; }
$struct: $state_sci_field_maxwell      { u64 fdtd_tick; float64 cfl_em; float64 div_b_err; }
$struct: $state_sci_thermo_eq          { float64 temp_K; float64 pressure_Pa; float64 gibbs_G_J; }
$struct: $state_sci_grid_power_flow    { u32 nr_iters; float64 mismatch_mva; bool fault_active; }
$struct: $state_sci_quantum_propagate  { float64 time_fs; float64 norm_trace_err; float64 von_neumann_S; }
$struct: $state_sci_converged          { float64 conserved_residual; bool report_ready; }
$struct: $state_sci_instability_trip   { u32 trip_code; $string relay_or_solver_msg; }

$stmac: ($name <- "science_multiphysics_solver_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_sci_setup_units, $struct:$state_sci_kinematic_step,
        $struct:$state_sci_field_maxwell, $struct:$state_sci_thermo_eq,
        $struct:$state_sci_grid_power_flow, $struct:$state_sci_quantum_propagate,
        $struct:$state_sci_converged, $struct:$state_sci_instability_trip
    ];
    $init: $struct:$state_sci_setup_units;
    $transition: (from: $state_sci_setup_units,        to: $state_sci_kinematic_step,    on: trigger, if: $state_sci_setup_units.dimensions_verified === true);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_field_maxwell,     on: trigger);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_grid_power_flow,   on: trigger);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_quantum_propagate, on: trigger);
    $transition: (from: $state_sci_kinematic_step,     to: $state_sci_thermo_eq,         on: clock);
    $transition: (from: $state_sci_field_maxwell,      to: $state_sci_converged,         on: clock,   if: $state_sci_field_maxwell.cfl_em <= 1.0);
    $transition: (from: $state_sci_thermo_eq,          to: $state_sci_converged,         on: clock);
    $transition: (from: $state_sci_grid_power_flow,    to: $state_sci_converged,         on: clock,   if: $state_sci_grid_power_flow.mismatch_mva <= 1e-4);
    $transition: (from: $state_sci_quantum_propagate,  to: $state_sci_converged,         on: clock,   if: $state_sci_quantum_propagate.norm_trace_err <= 1e-10);
    $transition: (from: *,                             to: $state_sci_instability_trip,  on: fault);
    $transition: (from: $state_sci_instability_trip,   to: $state_sci_setup_units,       on: reset);
}

$export: {
    C_LIGHT, H_PLANCK, HBAR, E_CHARGE,
    K_BOLTZMANN, N_AVOGADRO, R_GAS, G_GRAV,
    EPS0_VACUUM, MU0_VACUUM, K_COULOMB, M_ELECTRON,
    M_PROTON, STEFAN_BOLTZMANN, ALPHA_FINE_STRUCT, IMPEDANCE_VAC_Z0,
    Quantity, science_multiphysics_solver_fsm, $std::science::kinematics, $std::science::rotational,
    $std::science::lagrangian, $std::science::electrodynamics, $std::science::thermodynamics, $std::science::statmech,
    $std::science::circuits, $std::science::machines, $std::science::powersystems, $std::science::optics,
    $std::science::quantum, DimensionedScalar, BuckinghamPiGroup, UncertaintyValue,
    MultiPhysicsCouplingSpec, ScienceSimError, $state_sci_experiment_idle, $state_sci_constants_calibrated,
    $state_sci_dimensional_verified, $state_sci_multiphysics_stepping, $state_sci_conservation_audited, $state_sci_converged_verified,
    $state_sci_dimensional_fault, ScienceSimulationStateMachine, execute_multiphysics_coupled_step
};
```

---

# 4. PACKAGE-WIDE END-TO-END MULTIPHYSICS EXAMPLES

## 1. Example 1 — Rigid-Body Kinematics, Jerk Trajectory, Inertia Tensor & Euler Torque + Electrodynamics
```vetra
at $env:$path::$default <- "std.science" get .

$var: SuvatResult traj <- kinematics.suvat_solve(u <- 0.0, a <- 4.5, t <- 6.0);
$var: Mat[float64] I_cyl <- rotational.inertia_solid_cylinder(mass_kg <- 12.0, radius_m <- 0.4, len_m <- 1.2);
$var: Vec[float64] alpha <- rotational.euler_rigid_angular_accel(&I_cyl, omega <- [0.0, 120.0, 2.0], torque_ext <- [15.0, 0.0, 0.0]);
$var: Vec[float64] F_lorentz <- electrodynamics.lorentz_force(q <- E_CHARGE, E_field <- [1e4, 0.0, 0.0], v <- [0.0, 2e6, 0.0], B_field <- [0.0, 0.0, 1.5]);
```

## 2. Example 2 — Gibbs Free Energy Equilibrium + 3-Phase Induction Motor `dq0`, Load Flow & Switchgear Arc
```vetra
at $env:$path::$default <- "std.science" get .

$var: float64 dg_rxn <- thermodynamics.GibbsHelmholtz::delta_g(delta_h_J <- -92200.0, temp_K <- 450.0, delta_s_J_K <- -198.7);
$var: float64 k_eq <- thermodynamics.GibbsHelmholtz::equilibrium_constant_keq(dg_rxn, 450.0);

$var: InductionMotorDq0 motor <- InductionMotorDq0::from_nameplate_kw(75.0, poles <- 4u, v_ll_rms <- 400.0, freq_hz <- 50.0);
$var: LoadFlowResult pf <- powersystems.PowerGridSolver::newton_raphson_load_flow(&ieee_14_bus_grid);
$var: BreakerInterruptReport cb_res <- powersystems.CircuitBreakerArc::simulate_cassie_mayr_trip(&sf6_breaker_145kv, i_fault_ka <- 31.5);
```

## 3. Example 3 — Compound ABCD Lens-Mirror Optical System + Fabry–Pérot Étalon & Fresnel Diffraction
```vetra
at $env:$path::$default <- "std.science.optics" get .

$var: AbcdRayMatrix sys_abcd <- AbcdRayMatrix::chain([
    AbcdRayMatrix::thin_lens(f_m <- 0.15), AbcdRayMatrix::free_space(d_m <- 0.25), AbcdRayMatrix::curved_mirror(R_m <- -0.40)
]);
$var: (float64 di, float64 mag) <-- GeometricalOptics::thin_lens_image(f_m <- 0.10, do_m <- 0.30);
$var: EtalonMetrics fp <- WaveOptics::fabry_perot(reflectivity_R <- 0.96, gap_m <- 5.0e-3, n_gap <- 1.0, lambda_m <- 632.8e-9);
```

## 4. Example 4 — Schrödinger Tunneling `TDSE`, QED Klein–Nishina Cross-Section & Bell-State `VQE` Qubits
```vetra
at $env:$path::$default <- "std.science.quantum" get .

$var: UncertaintyReport unc <- UncertaintyAnalyzer::check_robertson(&psi_state, &X_op, &P_op);
$var: (float64 dE1, float64 dE2) <-- QuantumApprox::perturbation_tipt_2nd(&H0_eig, &V_pert, level_n <- 1u);
$var: float64 sigma_compton <- QedScattering::klein_nishina_total(omega_gamma_mev <- 0.511);
$var: QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
$var: float64 s_entangle <- bell.reduced_density_qubit(0u).von_neumann_entropy(); # log(2) = 1.0 ebit!
```

---

# 4. DIMENSIONAL ANALYSIS, BUCKINGHAM $\Pi$-THEOREM, GUM UNCERTAINTY & MULTIPHYSICS COUPLING (`$std::science::units`)

## 1. Compile-Time & Runtime SI Dimensional Analysis (`DimensionedScalar`) & GUM Uncertainty Propagation
- **7-Base SI Dimensional Vector (`[L, M, T, I, \Theta, N, J]`)**: Every physical quantity can carry its exact rational/integer exponent tuple in `[m, kg, s, A, K, mol, cd]`, preventing illegal additions of mismatched units (`m + s` fails dimensional verification!) and synthesizing dimensionless **Buckingham $\Pi$ groups** (`Reynolds`, `Mach`, `Prandtl`, `Nusselt`, `Froude`, `Hartmann`) via rank-revealing nullspace of the dimensional matrix!
- **JCGM GUM Uncertainty Propagation (`UncertaintyValue`)**: First- and second-order Taylor covariance propagation $u_c^2(y) = \sum_i (\frac{\partial f}{\partial x_i})^2 u^2(x_i) + 2 \sum_{i<j} \frac{\partial f}{\partial x_i}\frac{\partial f}{\partial x_j} u(x_i, x_j)$ with coverage factor $k$ (`k = 2` for $95.45\%$ confidence interval).

```vetra
@error_band("E12420..E12439")
$enum: ScienceSimError { DimensionalMismatchFault, ConservationLawViolation, NonPhysicalNegativeQuantity, CoupledFieldDivergence }

$struct: SiDimensionExponents {
    i8 length_m;
    i8 mass_kg;
    i8 time_s;
    i8 current_A;
    i8 temperature_K;
    i8 amount_mol;
    i8 luminous_cd;
}

$struct: DimensionedScalar {
    float64 value_si;
    float64 std_uncertainty_si <- 0.0;
    SiDimensionExponents dims;

    $fn:"mul"($self_ref, &DimensionedScalar rhs) -> DimensionedScalar;
    $fn:"div"($self_ref, &DimensionedScalar rhs) -> DimensionedScalar;
    $fn:"add"($self_ref, &DimensionedScalar rhs) -> Result[DimensionedScalar, ScienceSimError];
    $mtd: "is_dimensionless"($self_ref) -> bool;
}

$struct: BuckinghamPiGroup {
    $string group_name;
    $arr[i32] variable_exponents;
    float64 evaluated_pi_value;
}

$cls: "DimensionalAndUncertaintyEngine" {
    $mtd: "buckingham_pi_theorem"(&$arr[$string] var_names, &$arr[SiDimensionExponents] var_dims, &$arr[float64] values) -> $arr[BuckinghamPiGroup];
    $mtd: "propagate_gum_uncertainty"(Fn[float64(&$arr[float64])] model_fn, &$arr[float64] means, &$arr[float64] std_devs) -> (float64 y_mean, float64 y_std_uncertainty);
}
```

---

# 5. MULTIPHYSICS CONSERVATION-AUDITED STATE MACHINE (`$stmac`)

```vetra
$struct: $state_sci_experiment_idle {
    u64 sim_id;
}

$struct: $state_sci_constants_calibrated {
    u32 codata_revision_year;               # 2022 CODATA exact SI
}

$struct: $state_sci_dimensional_verified {
    u32 active_pi_groups;
    bool all_equations_homogeneous;
}

$struct: $state_sci_multiphysics_stepping {
    u64 step_index;
    float64 sim_time_s;
}

$struct: $state_sci_conservation_audited {
    float64 rel_energy_drift;
    float64 rel_momentum_drift;
    float64 rel_charge_drift;
}

$struct: $state_sci_converged_verified {
    u64 total_steps;
    float64 final_sim_time_s;
}

$struct: $state_sci_dimensional_fault {
    ScienceSimError error_code;
    $string offending_expression;
}

$stmac: ScienceSimulationStateMachine {
    $states: {
        $state_sci_experiment_idle,
        $state_sci_constants_calibrated,
        $state_sci_dimensional_verified,
        $state_sci_multiphysics_stepping,
        $state_sci_conservation_audited,
        $state_sci_converged_verified,
        $state_sci_dimensional_fault
    };
    $initial: $state_sci_experiment_idle;
    $terminal: { $state_sci_converged_verified, $state_sci_dimensional_fault };

    $trans: $state_sci_experiment_idle -> $state_sci_constants_calibrated : "load_codata_2022_constants";
    $trans: $state_sci_constants_calibrated -> $state_sci_dimensional_fault : "dimensional_exponent_mismatch";
    $trans: $state_sci_constants_calibrated -> $state_sci_dimensional_verified : "verify_si_homogeneity_and_pi_groups";
    $trans: $state_sci_dimensional_verified -> $state_sci_multiphysics_stepping : "advance_strang_operator_split_step";
    $trans: $state_sci_multiphysics_stepping -> $state_sci_conservation_audited : "audit_noether_invariants";
    $trans: $state_sci_conservation_audited -> $state_sci_multiphysics_stepping : "continue_time_horizon";
    $trans: $state_sci_conservation_audited -> $state_sci_converged_verified : "simulation_horizon_complete";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "execute_multiphysics_coupled_step"(float64 dt_s, &DimensionedScalar energy_in, &DimensionedScalar energy_out) -> Result[DimensionedScalar, ScienceSimError] {
    $ret energy_in.add(energy_out);
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — `UncertaintyValue`, `MultiPhysicsCouplingSpec`, EDGE CASES & BENCHMARKS

## 1. Missing Structs & Additional CODATA-2022 / `scipy.constants` Parity

```vetra
$const: float64 STANDARD_GRAVITY_G0 <- 9.80665;          # m/s^2 exact
$const: float64 STANDARD_ATM_PA     <- 101325.0;         # Pa exact
$const: float64 ZERO_CELSIUS_K      <- 273.15;           # K exact
$const: float64 ELECTRON_VOLT_J     <- 1.602176634e-19;  # J exact

$struct: UncertaintyValue {
    float64 nominal;
    float64 std_uncertainty;
    float64 coverage_k <- 2.0;     # k=2 -> ~95.45% confidence interval
    $mtd: "ci_bounds"($self_ref) -> (float64 lo, float64 hi);
}

$struct: MultiPhysicsCouplingSpec {
    $arr[$string] active_domains;  # e.g. ["electrodynamics", "thermodynamics", "kinematics"]
    float64 coupling_dt_s;
    bool strang_split <- true;
    float64 conservation_rel_tol <- 1e-9;
}
```

## 2. Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `ScienceSimError` | Notes |
| :--- | :--- | :--- |
| `DimensionedScalar::add` with `lhs.dims != rhs.dims` | `Err(ScienceSimError::DimensionalMismatchFault)` | Prevents adding incompatible units (e.g. meters + seconds) |
| `DimensionedScalar::div` by `0.0` | `Err(ScienceSimError::NonPhysicalNegativeQuantity)` or `Inf` | Checked via `div_checked` |
| `Quantity[...]` compile-time mismatch | Compile-time type error | Zero runtime overhead for static SI quantities |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ScienceSimError` -> `@error_band("E12420..E12439")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: All constants, `Quantity`, `DimensionedScalar`, and `UncertaintyValue` are immutable value types (`$sync`-safe).

```vetra
$test: "science_constants_and_dimensional_smoke" {
    $var: SiDimensionExponents len_dim <- SiDimensionExponents { length_m: 1, mass_kg: 0, time_s: 0, current_A: 0, temperature_K: 0, amount_mol: 0, luminous_cd: 0 };
    $var: SiDimensionExponents time_dim <- SiDimensionExponents { length_m: 0, mass_kg: 0, time_s: 1, current_A: 0, temperature_K: 0, amount_mol: 0, luminous_cd: 0 };
    $var: DimensionedScalar d <- DimensionedScalar { value_si: 100.0, std_uncertainty_si: 0.1, dims: len_dim };
    $var: DimensionedScalar t <- DimensionedScalar { value_si: 10.0, std_uncertainty_si: 0.01, dims: time_dim };
    assert_true(d.add(&t).is_err());
    $var: DimensionedScalar v <- d.div(&t);
    assert_true(abs(v.value_si - 10.0) < 1e-12);
    assert_eq(v.dims.length_m, 1);
    assert_eq(v.dims.time_s, -1);
}
```

