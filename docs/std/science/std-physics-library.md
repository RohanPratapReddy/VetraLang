# STANDARD PHYSICAL SCIENCES, ENGINEERING, OPTICS & QUANTUM PACKAGE ($std::science / pkg: std-science)

- **NOTE**: This specification defines the **`std-science` (`$std::science`) Standard Library Package**, registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.science" get .` or `$import: $std::science;`).
- **NOTE**: **`std-science`** is structured as a modular **7-file Standard Library Package Collection** powered by [`$std::linalg`](../math/std-matrix-tensor-library.md) (`Mat`, `Vec`, `Tensor`, `eigh`, `svd`, `kron`, `solve`) and [`$std::advmath`](../math/std-advanced-math-library.md) (`DormandPrinceRK45`, `RadauIIA5`, `PdeSolver`, `quad_gk`, `fields`, `cma_es`), covering **Kinematics, Rotational Mechanics & Lagrangian/Hamiltonian Dynamics**, **Classical Electrodynamics & Maxwell `FDTD`**, **Thermodynamics & Statistical Mechanics**, **Electrical Machines (Motors/Transformers/Generators), Power Systems & Switchgear/Relays**, **Geometrical/Wave/Gaussian-Beam Optics**, and **Quantum Mechanics, Approximations, Dirac Equation, QED & Qubits**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); both machines of this document use the edge-list form (Form E) of [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1.
- **NOTE (execution classes)**: constants, `Quantity`, `DimensionedScalar`, unit conversion, Buckingham-Pi and GUM propagation are **pure compute** (`COMPUTE`: neither `ASYNC` nor `SYNC-GATE`). Domain solvers of the six member documents (`FDTD`, load flow, `TDSE`, Monte-Carlo uncertainty with more than `2^16` samples, multiphysics coupling) are `ASYNC`: they return `$handle[Result[..]]` and complete via `$intr_cycle`; blocking-looking entry points are only their `COMPUTE` single-step forms. This umbrella has no `SYNC-GATE`.
- **NOTE (determinism)**: all constants are `$const` (compile-time, bit-identical on x86-64/ARM64); every stochastic routine takes an explicit seed and uses counter-based `Philox4x32-10` streams, so results do not depend on worker count.

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Package manifest, member collection | 5 | Dimensional analysis, Buckingham Pi, GUM uncertainty |
| 2 | SI / CODATA-2022 constants and `Quantity` (2.1 defining constants, 2.2 derived/atomic/astro, 2.3 conversions) | 6 | Conservation-audited `$stmac` |
| 3 | Multiphysics `$stmac`, `$export` | 7 | Addendum: structs, errors, tests, units registry, migration |
| 4 | End-to-end examples | | |

---

# 1. PACKAGE MANIFEST (`$pkg`), MEMBER COLLECTION & `$default` REGISTRATION

```text
+----------------------------------------------------------------------------------------------------------+
|  std-science Package ($default Scope -> Linalg/AdvMath Solvers, SIMD/GPU FDTD, $stmac Relay & Physics)   |
|                                                                                                          |
|  [std-physics-library.md]                     Umbrella $pkg: "std-science", SI CODATA-2022, $stmac FSM   |
|   ├── std-physics-library.md     ::kinematics, ::rotational, ::lagrangian           |
|   ├── std-physics-library.md          ::electrodynamics (Coulomb/Biot-Savart/Maxwell)    |
|   ├── std-physics-library.md           ::thermodynamics, ::statmech (EOS/G/H/F/Cycles)    |
|   ├── std-physics-library.md  ::circuits, ::machines, ::powersystems (Switchgear)|
|   ├── std-physics-library.md                   ::optics (Lenses/Mirrors/ABCD/Fresnel/Fabry-Perot) |
|   └── std-physics-library.md                  ::quantum (Uncertainty/TISE/TDSE/Dirac/QED/Qubits) |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-science`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-physics-library.md`](std-physics-library.md) | Umbrella (`$std::science`), `constants`, `units` | `$pkg: "std-science"`, CODATA-2022 SI constants, compile-time dimensional `Quantity`, `$stmac: science_multiphysics_solver_fsm`, `$export`, 4 multiphysics worked examples |
| **2** | [`std-physics-library.md`](std-physics-library.md) | `kinematics`, `rotational`, `lagrangian` | Distance/displacement/speed/velocity/accel/**jerk**/snap/crackle/pop, `suvat_solve`, drag trajectories, force/impulse/momentum/Tsiolkovsky rocket, collisions, work/power, **kinetic & potential energies**, Kepler orbits, Navier–Stokes, Special Relativity; **angular displacement/velocity/acceleration**, centripetal/Coriolis, Inertia Tensor + Steiner, **Torque**, **Euler Rigid-Body**, Angular Momentum, Euler–Lagrange & Hamiltonian |
| **3** | [`std-physics-library.md`](std-physics-library.md) | `electrodynamics` | Charges/Coulomb/Gauss/Capacitance/Dielectrics ($\mathbf{E},\mathbf{D},\mathbf{P}$), Lorentz force, Biot–Savart/Ampère–Maxwell/Faraday–Lenz/Inductance ($\mathbf{B},\mathbf{H},\mathbf{M},\mathbf{A}$), Maxwell `FDTD`, Poynting, Liénard–Wiechert, Transmission lines (Smith chart/VSWR), `TE`/`TM` Waveguides, EM tensor $F^{\mu\nu}$ |
| **4** | [`std-physics-library.md`](std-physics-library.md) | `thermodynamics`, `statmech` | EOS (`IdealGas`, `VanDerWaals`, `RedlichKwong`, `PengRobinson`, Virial), Heat $Q$, Work $W$, **$U$, Enthalpy $H$, Helmholtz $F$, Gibbs Free Energy $G$**, Maxwell relations, Clausius–Clapeyron, Carnot/Otto/Diesel/Brayton/Rankine cycles, Fourier conduction, convection, Planck/Stefan–Boltzmann radiation, Partition functions, Fermi–Dirac/Bose–Einstein |
| **5** | [`std-physics-library.md`](std-physics-library.md) | `circuits`, `machines`, `powersystems` | AC phasors, **Fortescue `012`**, **Park `dq0`**, Clarke $\alpha\beta$; **Transformers** (Steinmetz T-model, 3-phase `Y-Δ`, `pu`, Jiles–Atherton inrush); **Motors & Generators** (DC, 3-phase Induction/`DFIG` `dq0`, Synchronous/`PMSM` Swing Eq, `BLDC`/Stepper); **$Y_{\text{bus}}$ Load Flow (`NR`/`FDLF`/`OPF`), Short-Circuit Faults (`SLG`/`LL`/`DLG`), Switchgear (`SF6`/Vacuum Cassie–Mayr arc, `TRV`, IDMT/`87`/`21` protection relays + `$stmac`)** |
| **6** | [`std-physics-library.md`](std-physics-library.md) | `optics` | Snell/TIR/Dispersion (`Sellmeier`/`Cauchy`), **Lensmaker's eq**, **Thin/Thick Lens & Mirror equations**, **ABCD Ray Matrices** & cavity stability, Seidel/chromatic aberrations, Fresnel ($R_s, R_p$, Brewster), Jones/Mueller polarization, **Fabry–Pérot Étalon**, Fraunhofer/Fresnel `FFT2D` diffraction, Gaussian beam $q$-propagation & lasers |
| **7** | [`std-physics-library.md`](std-physics-library.md) | `quantum` | **Heisenberg–Robertson uncertainty**, **Density matrix** & **Von Neumann entropy**, **`TISE`/`TDSE` (`SplitStepFourier`/Crank–Nicolson/`Lindblad`)**, **Perturbation (`TIPT`/`TDPT`/Fermi Golden Rule), Variational, `WKB`, Hartree–Fock**, **Klein–Gordon, Dirac ($\gamma^\mu$, Foldy–Wouthuysen)**, **QED (`Feynman` propagators, Mandelstam, `Klein–Nishina`, Schwinger $g-2$, running $\alpha$)**, **Qubits**, Gates, `QFT`, `Grover`, `VQE` |

## 1.2 Declarative `$pkg` Manifest & Prelude Registration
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
            "std-physics-library.md",
            "std-physics-library.md",
            "std-physics-library.md",
            "std-physics-library.md",
            "std-physics-library.md",
            "std-physics-library.md"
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
$const: float64 K_COULOMB        <- 8.9875517862e9;         # N*m^2/C^2
$const: float64 M_ELECTRON       <- 9.1093837139e-31;       # kg
$const: float64 M_PROTON         <- 1.67262192595e-27;      # kg
$const: float64 STEFAN_BOLTZMANN <- 5.670374419e-8;         # W/(m^2*K^4)
$const: float64 ALPHA_FINE_STRUCT<- 7.2973525643e-3;        # ~1/137.035999
$const: float64 IMPEDANCE_VAC_Z0 <- 376.730313412;          # Ohms

# Compile-time SI Dimensional Quantity [L^l M^m T^t I^i Theta^th N^n J^j]
$struct: Quantity[i8 L <- 0, i8 M <- 0, i8 T <- 0, i8 I <- 0, i8 TH <- 0, i8 N <- 0, i8 J <- 0] {
    float64 si_value;
    $fn:"convert_to"(float64 unit_scale) -> float64;
}
```

## 2.1 The Seven SI Defining Constants and Derived Exact Values (SI 2019)

| Constant | Value | Defines |
| :--- | :--- | :--- |
| `DELTA_NU_CS` | `9192631770 Hz` (exact) | second |
| `C_LIGHT` | `299792458 m/s` (exact) | metre |
| `H_PLANCK` | `6.62607015e-34 J s` (exact) | kilogram |
| `E_CHARGE` | `1.602176634e-19 C` (exact) | ampere |
| `K_BOLTZMANN` | `1.380649e-23 J/K` (exact) | kelvin |
| `N_AVOGADRO` | `6.02214076e23 1/mol` (exact) | mole |
| `K_CD` | `683 lm/W` at 540 THz (exact) | candela |

Exact derived: `R_GAS = N_A k = 8.314462618... J/(mol K)`, `FARADAY = N_A e = 96485.33212... C/mol`, `STEFAN_BOLTZMANN = 2 pi^5 k^4 / (15 h^3 c^2)`, `HBAR = h / (2 pi)`, `K_J = 2 e / h = 483597.8484... GHz/V`, `R_K = h / e^2 = 25812.80745... Ohm`, `WIEN_B = 2.897771955e-3 m K`, `C1_RADIATION = 2 pi h c^2 = 3.741771852e-16 W m^2`. Measured (CODATA 2022, relative standard uncertainty in parentheses): `G_GRAV` `6.67430e-11` (2.2e-5), `ALPHA_FINE_STRUCT` `7.2973525643e-3` (1.6e-10), `M_ELECTRON` `9.1093837139e-31 kg` (3.1e-10), `M_PROTON` `1.67262192595e-27 kg` (3.1e-10), `EPS0_VACUUM` `8.8541878188e-12 F/m`, `MU0_VACUUM` `1.25663706127e-6 N/A^2` (neither is exact since 2019: `mu0 = 4 pi alpha hbar / (e^2 c)`).

## 2.2 Additional Constants (`scipy.constants` / `astropy.constants` parity)

```vetra
$const: float64 M_NEUTRON        <- 1.67492750056e-27;     # kg (CODATA 2022)
$const: float64 ATOMIC_MASS_U    <- 1.66053906892e-27;     # kg
$const: float64 RYDBERG_INF      <- 10973731.568157;       # 1/m
$const: float64 BOHR_RADIUS_A0   <- 5.29177210544e-11;     # m
$const: float64 HARTREE_ENERGY   <- 4.3597447222060e-18;   # J
$const: float64 BOHR_MAGNETON    <- 9.2740100657e-24;      # J/T
$const: float64 NUCLEAR_MAGNETON <- 5.0507837393e-27;      # J/T
$const: float64 CLASSICAL_ELECTRON_RADIUS <- 2.8179403205e-15;  # m
$const: float64 COMPTON_WAVELENGTH_E <- 2.42631023538e-12;      # m (h / m_e c)
$const: float64 FARADAY          <- 96485.33212331;        # C/mol  (N_A e, exact product)
$const: float64 WIEN_B           <- 2.897771955e-3;        # m K (exact since 2019)
$const: float64 ASTRONOMICAL_UNIT <- 149597870700.0;       # m (exact, IAU 2012)
$const: float64 LIGHT_YEAR       <- 9460730472580800.0;    # m (exact: 365.25 d * c)
$const: float64 PARSEC           <- 3.0856775814913673e16; # m (648000/pi au)
$const: float64 GM_SUN_NOMINAL   <- 1.3271244e20;          # m^3/s^2 (IAU 2015 nominal)
$const: float64 STANDARD_BAR_PA  <- 100000.0;              # Pa exact
$const: float64 CAL_THERMOCHEM_J <- 4.184;                 # J exact
$const: float64 INCH_M           <- 0.0254;                # exact
$const: float64 POUND_MASS_KG    <- 0.45359237;            # exact
$const: float64 POUND_FORCE_N    <- 4.4482216152605;       # = lb * g0
$const: float64 MMHG_PA          <- 133.322387415;         # = 13595.1 kg/m^3 * g0 * 1 mm
$const: float64 KNOT_MS          <- 0.5144444444444444;    # 1852 m / 3600 s exact
$const: float64 PLANCK_LENGTH    <- 1.616255e-35;          # m (derived from G: uncertainty 1.1e-5)
```

`ConstantsTable::lookup("name", CodataEdition::Codata2022)` returns `Result[Constant, ScienceSimError]` (`value`, `unit`, `std_uncertainty`, `exact: bool`); editions 2014/2018/2022 are selectable for reproducing published results (`ERR_SCI_CONSTANTS_EDITION_MISMATCH` if two editions meet in one `DimensionedScalar` expression). The SI prefixes `quecto 1e-30 .. quetta 1e30` (2022 additions `ronna 1e27`, `quetta 1e30`, `ronto 1e-27`, `quecto 1e-30`) are exact powers of ten.

## 2.3 Unit Registry, Conversions and Affine Units

The registry (`pint.UnitRegistry` / `astropy.units` parity) maps symbols and expressions to an SI scale factor `s`, an optional offset `o`, and a dimension vector `d`: `x_SI = s * x + o`. Linear units have `o = 0`; **affine units** (`degC`: `s = 1`, `o = 273.15`; `degF`: `s = 5/9`, `o = 255.3722...`) allow conversion and *differences* (`delta_degC`) but not addition/multiplication of absolute values (`ERR_SCI_AFFINE_UNIT_OPERATION`). **Logarithmic units** (`dB`, `Np`, `dBm`, `pH`) convert through `10 log10` / `ln` and add as levels; ratios multiply. Parsing grammar: `unit := term ( ('*' | '/') term )*`, `term := symbol ('^' int)?`, `symbol := prefix? base`, case-sensitive, `u` or `mu` for micro, `ohm` for the ohm; ambiguity `m` (metre) vs `min` resolved by longest registered symbol, so `mm` is millimetre and `min` is minute.

```vetra
$enum: CodataEdition { Codata2014, Codata2018, Codata2022 }

$struct: Constant { $string name; float64 value; $string unit; float64 std_uncertainty; bool exact; }

$struct: UnitDef { $string symbol; float64 si_scale; float64 si_offset; SiDimensionExponents dims; bool logarithmic; }

$cls: "UnitRegistry" {
    # COMPUTE, O(length of expression); registry is immutable after construction (`$sync`-safe); custom units via `with_unit`
    $mtd: "default"() -> UnitRegistry;
    $mtd: "parse"(&$string expr) -> Result[UnitDef, ScienceSimError];
    $mtd: "convert"(float64 value, &$string from_unit, &$string to_unit) -> Result[float64, ScienceSimError];   # ERR_SCI_DIMENSIONAL_MISMATCH_FAULT if dims differ
    $mtd: "to_base_units"(&DimensionedScalar q) -> DimensionedScalar;
    $mtd: "with_unit"(UnitDef def) -> Result[UnitRegistry, ScienceSimError];
    $mtd: "is_compatible"(&$string a, &$string b) -> bool;
}

$cls: "ConstantsTable" {
    $mtd: "lookup"(&$string name, CodataEdition edition <- CodataEdition::Codata2022) -> Result[Constant, ScienceSimError];
    $mtd: "all"(CodataEdition edition) -> $arr[Constant];
}
```

Conversion oracles: `convert(100, "degC", "K") = 373.15`; `convert(1, "mile", "m") = 1609.344`; `convert(60, "mph", "m/s") = 26.8224`; `convert(1, "eV", "J") = 1.602176634e-19`; `convert(1, "atm", "Pa") = 101325`; `convert(1, "kg*m/s^2", "N") = 1`; `convert(1, "m", "s")` fails with `ERR_SCI_DIMENSIONAL_MISMATCH_FAULT`.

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

$stmac: ($name <- "science_multiphysics_solver_fsm"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_sci_setup_units, $struct:$state_sci_kinematic_step,
        $struct:$state_sci_field_maxwell, $struct:$state_sci_thermo_eq,
        $struct:$state_sci_grid_power_flow, $struct:$state_sci_quantum_propagate,
        $struct:$state_sci_converged, $struct:$state_sci_instability_trip
    ];
    $init: $struct:$state_sci_setup_units;
    $transition: (from: $state_sci_setup_units,        to: $state_sci_kinematic_step,    on: trigger, if: $state_sci_setup_units.dimensions_verified == true);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_field_maxwell,     on: trigger);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_grid_power_flow,   on: trigger);
    $transition: (from: $state_sci_setup_units,        to: $state_sci_quantum_propagate, on: trigger);
    $transition: (from: $state_sci_kinematic_step,     to: $state_sci_thermo_eq,         on: clock);
    $transition: (from: $state_sci_field_maxwell,      to: $state_sci_converged,         on: clock,   if: $state_sci_field_maxwell.cfl_em <= 1.0);
    $transition: (from: $state_sci_thermo_eq,          to: $state_sci_converged,         on: clock);
    $transition: (from: $state_sci_grid_power_flow,    to: $state_sci_converged,         on: clock,   if: $state_sci_grid_power_flow.mismatch_mva <= 1e-4);
    $transition: (from: $state_sci_quantum_propagate,  to: $state_sci_converged,         on: clock,   if: $state_sci_quantum_propagate.norm_trace_err <= 1e-10);
    $transition: (from: $state_sci_setup_units, to: $state_sci_instability_trip, on: fault);
    $transition: (from: $state_sci_kinematic_step, to: $state_sci_instability_trip, on: fault);
    $transition: (from: $state_sci_field_maxwell, to: $state_sci_instability_trip, on: fault);
    $transition: (from: $state_sci_thermo_eq, to: $state_sci_instability_trip, on: fault);
    $transition: (from: $state_sci_grid_power_flow, to: $state_sci_instability_trip, on: fault);
    $transition: (from: $state_sci_quantum_propagate, to: $state_sci_instability_trip, on: fault);
    # fault edges are listed per source state (a `from: *` wildcard is not defined by the conventions)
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

## 4.1 Example 1 — Rigid-Body Kinematics, Jerk Trajectory, Inertia Tensor & Euler Torque + Electrodynamics
```vetra
at $env:$path::$default <- "std.science" get .

$var: SuvatResult traj <- kinematics.suvat_solve(u <- 0.0, a <- 4.5, t <- 6.0);
$var: Mat[float64] I_cyl <- rotational.inertia_solid_cylinder(mass_kg <- 12.0, radius_m <- 0.4, len_m <- 1.2);
$var: Vec[float64] alpha <- rotational.euler_rigid_angular_accel(&I_cyl, omega <- [0.0, 120.0, 2.0], torque_ext <- [15.0, 0.0, 0.0]);
$var: Vec[float64] F_lorentz <- electrodynamics.lorentz_force(q <- E_CHARGE, E_field <- [1e4, 0.0, 0.0], v <- [0.0, 2e6, 0.0], B_field <- [0.0, 0.0, 1.5]);
```

## 4.2 Example 2 — Gibbs Free Energy Equilibrium + 3-Phase Induction Motor `dq0`, Load Flow & Switchgear Arc
```vetra
at $env:$path::$default <- "std.science" get .

$var: float64 dg_rxn <- thermodynamics.GibbsHelmholtz::delta_g(delta_h_J <- -92200.0, temp_K <- 450.0, delta_s_J_K <- -198.7);
$var: float64 k_eq <- thermodynamics.GibbsHelmholtz::equilibrium_constant_keq(dg_rxn, 450.0);

$var: InductionMotorDq0 motor <- InductionMotorDq0::from_nameplate_kw(75.0, poles <- 4u, v_ll_rms <- 400.0, freq_hz <- 50.0);
$var: LoadFlowResult pf <- powersystems.PowerGridSolver::newton_raphson_load_flow(&ieee_14_bus_grid);
$var: BreakerInterruptReport cb_res <- powersystems.CircuitBreakerArc::simulate_cassie_mayr_trip(&sf6_breaker_145kv, i_fault_ka <- 31.5);
```

## 4.3 Example 3 — Compound ABCD Lens-Mirror Optical System + Fabry–Pérot Étalon & Fresnel Diffraction
```vetra
at $env:$path::$default <- "std.science.optics" get .

$var: AbcdRayMatrix sys_abcd <- AbcdRayMatrix::chain([
    AbcdRayMatrix::thin_lens(f_m <- 0.15), AbcdRayMatrix::free_space(d_m <- 0.25), AbcdRayMatrix::curved_mirror(R_m <- -0.40)
]);
$var: (float64 di, float64 mag) <- GeometricalOptics::thin_lens_image(f_m <- 0.10, do_m <- 0.30);
$var: EtalonMetrics fp <- WaveOptics::fabry_perot(reflectivity_R <- 0.96, gap_m <- 5.0e-3, n_gap <- 1.0, lambda_m <- 632.8e-9);
```

## 4.4 Example 4 — Schrödinger Tunneling `TDSE`, QED Klein–Nishina Cross-Section & Bell-State `VQE` Qubits
```vetra
at $env:$path::$default <- "std.science.quantum" get .

$var: UncertaintyReport unc <- UncertaintyAnalyzer::check_robertson(&psi_state, &X_op, &P_op);
$var: (float64 dE1, float64 dE2) <- QuantumApprox::perturbation_tipt_2nd(&H0_eig, &V_pert, level_n <- 1u);
$var: float64 sigma_compton <- QedScattering::klein_nishina_total(omega_gamma_mev <- 0.511);
$var: QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
$var: float64 s_entangle <- bell.reduced_density_qubit(0u).von_neumann_entropy(); # log(2) = 1.0 ebit!
```

---

# 5. DIMENSIONAL ANALYSIS, BUCKINGHAM $\Pi$-THEOREM, GUM UNCERTAINTY & MULTIPHYSICS COUPLING (`$std::science::units`)

## 5.1 Compile-Time & Runtime SI Dimensional Analysis (`DimensionedScalar`) & GUM Uncertainty Propagation
- **7-Base SI Dimensional Vector (`[L, M, T, I, \Theta, N, J]`)**: Every physical quantity can carry its exact rational/integer exponent tuple in `[m, kg, s, A, K, mol, cd]`, preventing illegal additions of mismatched units (`m + s` fails dimensional verification!) and synthesizing dimensionless **Buckingham $\Pi$ groups** (`Reynolds`, `Mach`, `Prandtl`, `Nusselt`, `Froude`, `Hartmann`) via rank-revealing nullspace of the dimensional matrix!
- **JCGM GUM Uncertainty Propagation (`UncertaintyValue`)**: First- and second-order Taylor covariance propagation $u_c^2(y) = \sum_i (\frac{\partial f}{\partial x_i})^2 u^2(x_i) + 2 \sum_{i<j} \frac{\partial f}{\partial x_i}\frac{\partial f}{\partial x_j} u(x_i, x_j)$ with coverage factor $k$ (`k = 2` for $95.45\%$ confidence interval).

```vetra
@error_band("E12420..E12439")
$enum: ScienceSimError : u16 {
    ERR_SCI_DIMENSIONAL_MISMATCH_FAULT  = 12420,   # legacy DimensionalMismatchFault: add/sub/compare of unequal SI exponent vectors
    ERR_SCI_CONSERVATION_LAW_VIOLATION  = 12421,   # legacy ConservationLawViolation: relative drift > conservation_rel_tol
    ERR_SCI_NON_PHYSICAL_NEGATIVE_QUANTITY = 12422, # legacy NonPhysicalNegativeQuantity: negative mass/absolute temperature/etc. where forbidden
    ERR_SCI_COUPLED_FIELD_DIVERGENCE    = 12423,   # legacy CoupledFieldDivergence: non-finite field or CFL-type blow-up in a coupled step
    ERR_SCI_UNKNOWN_UNIT                = 12424,   # symbol not in the unit registry
    ERR_SCI_UNIT_PARSE                  = 12425,   # malformed unit expression ("m//s", "kg*")
    ERR_SCI_AFFINE_UNIT_OPERATION       = 12426,   # e.g. degC + degC or degC * 2 (only differences / conversions are defined)
    ERR_SCI_DIVISION_BY_ZERO            = 12427,   # div_checked with a zero divisor
    ERR_SCI_SINGULAR_DIMENSION_MATRIX   = 12428,   # Buckingham-Pi: dimensional matrix rank == number of variables (no dimensionless group)
    ERR_SCI_COVARIANCE_NOT_PSD          = 12429,   # GUM input covariance matrix not positive semi-definite
    ERR_SCI_INVALID_COVERAGE            = 12430,   # coverage factor k <= 0 or coverage probability outside (0, 1)
    ERR_SCI_CONSTANT_NOT_FOUND          = 12431,   # name not in the constants table of the requested edition
    ERR_SCI_CONSTANTS_EDITION_MISMATCH  = 12432,   # mixing CODATA editions inside one computation
    ERR_SCI_COUPLING_NOT_CONVERGED      = 12433,   # fixed-point iteration of an implicit coupling hit its limit
    ERR_SCI_DOMAIN_NOT_REGISTERED       = 12434,   # MultiPhysicsCouplingSpec names an unknown domain
    ERR_SCI_DIM_EXPONENT_OVERFLOW       = 12435    # i8 exponent overflow in a product/power of quantities
}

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

    $fn:"mul"(&DimensionedScalar rhs) -> DimensionedScalar;
    $fn:"div"(&DimensionedScalar rhs) -> DimensionedScalar;
    $fn:"add"(&DimensionedScalar rhs) -> Result[DimensionedScalar, ScienceSimError];
    $mtd: "is_dimensionless"() -> bool;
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

## 5.2 GUM Details: Budget, Welch-Satterthwaite, Monte Carlo (JCGM 100:2008 / 101:2008)

- Combined standard uncertainty for `y = f(x_1..x_N)` with correlated inputs: `u_c^2(y) = c^T U c`, `c_i = df/dx_i` (from `$std::advmath::diff` forward AD, exact to rounding), `U` the input covariance matrix (must be PSD: `ERR_SCI_COVARIANCE_NOT_PSD`). The second-order term `1/2 sum_(i,j) (d^2f/dx_i dx_j)^2 u_i^2 u_j^2 + ...` is added when `include_second_order = true` (needed when `f` is strongly non-linear, e.g. `y = x^2` at `x ~ u(x)`).
- Effective degrees of freedom (Welch-Satterthwaite): `nu_eff = u_c^4 / sum_i (c_i u_i)^4 / nu_i`; the coverage factor for probability `p` is the Student-`t` quantile `k_p = t_(p, nu_eff)` (`p = 0.9545`, `nu_eff -> inf` gives `k = 2`; `p = 0.95` gives `1.960`). The expanded uncertainty is `U = k u_c`; `ERR_SCI_INVALID_COVERAGE` if `p` is outside `(0, 1)` or `k <= 0`.
- Type A: `u(x) = s / sqrt(n)` for `n` repeated observations (`nu = n - 1`); Type B: from a rectangular bound `a` (`u = a/sqrt(3)`), triangular (`a/sqrt(6)`), U-shaped (`a/sqrt(2)`), or a certificate with coverage factor.
- Monte Carlo propagation (Supplement 1): draw `M >= 10^6` samples from the input PDFs (`Normal`, `Rectangular`, `Triangular`, `U`, `LogNormal`, user callback), evaluate `f`, report mean, standard deviation and the shortest `p` coverage interval; adaptive stopping when the numerical tolerance (`1e-3 u`) is reached. Deterministic given `seed`.
- Test oracle: `y = x_1 x_2` with `x_1 = 10 +- 0.1`, `x_2 = 5 +- 0.05` independent: `u_c = sqrt((5*0.1)^2 + (10*0.05)^2) = 0.7071`; relative `1.414 %`.

```vetra
$enum: InputPdf { Normal, Rectangular, Triangular, UShaped, LogNormal }

$struct: GumInput { $string name; float64 mean; float64 std_uncertainty; float64 dof <- 1.0e300; InputPdf pdf <- InputPdf::Normal; }

$struct: GumResult {
    float64 y;                  float64 u_combined;      float64 dof_effective;
    float64 coverage_k;         float64 u_expanded;
    $arr[float64] sensitivity;  $arr[float64] contributions;     # (c_i u_i)^2 / u_c^2, sums to 1 for independent inputs
}

$cls: "GumEngine" {
    # COMPUTE (analytic) / ASYNC twin monte_carlo_async for > 2^16 samples
    $mtd: "propagate"(Fn[float64(&$arr[float64])] f, &$arr[GumInput] inputs, Option[&Mat[float64]] correlation <- None, float64 coverage_p <- 0.9545, bool include_second_order <- false) -> Result[GumResult, ScienceSimError];
    $mtd: "monte_carlo"(Fn[float64(&$arr[float64])] f, &$arr[GumInput] inputs, u64 samples <- 1000000u, u64 seed <- 1u, float64 coverage_p <- 0.9545) -> Result[(float64 mean, float64 std, float64 lo, float64 hi), ScienceSimError];
    $async $mtd: "monte_carlo_async"(Fn[float64(&$arr[float64])] f, &$arr[GumInput] inputs, u64 samples, u64 seed, float64 coverage_p, &CancelToken cancel) -> Result[(float64 mean, float64 std, float64 lo, float64 hi), ScienceSimError];
}

$fn:"div_checked"(&DimensionedScalar a, &DimensionedScalar b) -> Result[DimensionedScalar, ScienceSimError];
```

Buckingham-Pi counting: for `n` variables with dimensional matrix `D` (`7 x n`, rows = base-dimension exponents) the number of independent dimensionless groups is `n - rank(D)`; the exponent vectors are an integer basis of `null(D)` (computed in exact rational arithmetic, then scaled to the smallest integers; `ERR_SCI_SINGULAR_DIMENSION_MATRIX` when `null(D) = {0}`). Oracle: `(rho, v, L, mu)` gives the single group `Re = rho v L / mu` (exponents `(1, 1, 1, -1)`); `(F, rho, v, L)` gives `F / (rho v^2 L^2)`.

---

# 6. MULTIPHYSICS CONSERVATION-AUDITED STATE MACHINE (`$stmac`)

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

# Edge-list form (Form E). ASYNC actor; active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "ScienceSimulationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_sci_experiment_idle, $struct:$state_sci_constants_calibrated,
        $struct:$state_sci_dimensional_verified, $struct:$state_sci_multiphysics_stepping,
        $struct:$state_sci_conservation_audited, $struct:$state_sci_converged_verified,
        $struct:$state_sci_dimensional_fault
    ];
    $init: $struct:$state_sci_experiment_idle;

    $transition: (from: $state_sci_experiment_idle,        to: $state_sci_constants_calibrated,   on: trigger);   # load_codata_2022_constants
    $transition: (from: $state_sci_constants_calibrated,   to: $state_sci_dimensional_fault,      on: fault);     # dimensional_exponent_mismatch
    $transition: (from: $state_sci_constants_calibrated,   to: $state_sci_dimensional_verified,   on: trigger);   # verify_si_homogeneity_and_pi_groups
    $transition: (from: $state_sci_dimensional_verified,   to: $state_sci_multiphysics_stepping,  on: clock);     # advance_strang_operator_split_step
    $transition: (from: $state_sci_multiphysics_stepping,  to: $state_sci_conservation_audited,   on: clock);     # audit_noether_invariants
    $transition: (from: $state_sci_conservation_audited,   to: $state_sci_multiphysics_stepping,  on: clock, if: $state_sci_conservation_audited.rel_energy_drift <= 1e-9);   # continue_time_horizon
    $transition: (from: $state_sci_conservation_audited,   to: $state_sci_converged_verified,     on: trigger);   # simulation_horizon_complete
    $transition: (from: $state_sci_conservation_audited,   to: $state_sci_dimensional_fault,      on: fault);     # drift above conservation_rel_tol
}

# Execution class COMPUTE (one conserved-quantity combination); dimensional check is part of `add`.
$fn: "execute_multiphysics_coupled_step"(float64 dt_s, &DimensionedScalar energy_in, &DimensionedScalar energy_out) -> Result[DimensionedScalar, ScienceSimError] {
    $ret energy_in.add(energy_out);
}
```

---

# 7. COMPLETE API REFERENCE ADDENDUM — `UncertaintyValue`, `MultiPhysicsCouplingSpec`, EDGE CASES & BENCHMARKS

## 7.1 Missing Structs & Additional CODATA-2022 / `scipy.constants` Parity

```vetra
$const: float64 STANDARD_GRAVITY_G0 <- 9.80665;          # m/s^2 exact
$const: float64 STANDARD_ATM_PA     <- 101325.0;         # Pa exact
$const: float64 ZERO_CELSIUS_K      <- 273.15;           # K exact
$const: float64 ELECTRON_VOLT_J     <- 1.602176634e-19;  # J exact

$struct: UncertaintyValue {
    float64 nominal;
    float64 std_uncertainty;
    float64 coverage_k <- 2.0;     # k=2 -> ~95.45% confidence interval
    $mtd: "ci_bounds"() -> (float64 lo, float64 hi);
}

$struct: MultiPhysicsCouplingSpec {
    $arr[$string] active_domains;  # e.g. ["electrodynamics", "thermodynamics", "kinematics"]
    float64 coupling_dt_s;
    bool strang_split <- true;
    float64 conservation_rel_tol <- 1e-9;
}
```

## 7.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `ScienceSimError` | Notes |
| :--- | :--- | :--- |
| `DimensionedScalar::add` with `lhs.dims != rhs.dims` | `Err(ScienceSimError::ERR_SCI_DIMENSIONAL_MISMATCH_FAULT)` | Prevents adding incompatible units (e.g. meters + seconds) |
| `DimensionedScalar::div` by `0.0` | IEEE-754 result (`+-inf`/`NaN`), uncertainty propagated as `NaN` | `div_checked` returns `Err(ERR_SCI_DIVISION_BY_ZERO)` instead |
| `Quantity[...]` compile-time mismatch | Compile-time type error | Zero runtime overhead for static SI quantities |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ScienceSimError` -> `@error_band("E12420..E12439")` (16 of 20 codes used: `E12420..E12435`; `E12436..E12439` free). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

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

## 7.3 Tests, Execution Classes and Migration Table

```vetra
$test: "science_units_constants_gum" {
    $var: UnitRegistry reg <- UnitRegistry::default();
    assert_close(reg.convert(100.0, "degC", "K").unwrap(), 373.15, 1e-15, 0.0, "degC->K");
    assert_close(reg.convert(1.0, "mile", "m").unwrap(), 1609.344, 1e-15, 0.0, "mile");
    assert_close(reg.convert(60.0, "mph", "m/s").unwrap(), 26.8224, 1e-14, 0.0, "mph");
    assert_eq(reg.convert(1.0, "m", "s").unwrap_err(), ScienceSimError::ERR_SCI_DIMENSIONAL_MISMATCH_FAULT);
    assert_close(H_PLANCK * C_LIGHT / (1.0e-9 * E_CHARGE), 1239.841984, 1e-9, 0.0, "hc in eV nm");   # photon energy of 1 nm = 1239.84 eV

    # GUM: y = x1 * x2, x1 = 10 +- 0.1, x2 = 5 +- 0.05 -> u_c = 0.7071
    $var: $arr[GumInput] in <- [GumInput { name: "x1", mean: 10.0, std_uncertainty: 0.1 }, GumInput { name: "x2", mean: 5.0, std_uncertainty: 0.05 }];
    $var: auto lam_1 <- $lambda(&$arr[float64] x): x[0] * x[1];
    $var: GumResult r <- GumEngine::propagate(lam_1, &in, None, 0.9545, false).unwrap();
    assert_close(r.y, 50.0, 1e-14, 0.0, "y");
    assert_close(r.u_combined, 0.7071067811865476, 1e-12, 0.0, "u_c");
    assert_close(r.coverage_k, 2.0, 1e-2, 0.0, "k at p=0.9545 (infinite dof)");
}

$bench: "gum_monte_carlo_1e6"(iterations: 5, warmup: 1) {
    $var: $arr[GumInput] in <- [GumInput { name: "x", mean: 1.0, std_uncertainty: 0.01 }];
    $var: auto lam_2 <- $lambda(&$arr[float64] x): x[0] * x[0];
    $var: (float64, float64, float64, float64) mc <- GumEngine::monte_carlo(lam_2, &in, 1000000u64, 7u64, 0.9545).unwrap();
    black_box(&mc);
}
```

| API group | Class | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| constants, `Quantity` ops, `DimensionedScalar` arithmetic, `UnitRegistry::convert/parse`, `ConstantsTable::lookup` | `COMPUTE` | `O(1)` / `O(len)` | registers/stack; registry table in `$tier2_dram` (read-only) |
| `buckingham_pi_theorem` | `COMPUTE` | `O(n^3)` exact rational nullspace | stack |
| `GumEngine::propagate` | `COMPUTE` | `O(N) AD sweeps + O(N^2)` | `$tier2_dram` |
| `GumEngine::monte_carlo` | `COMPUTE` up to `2^16` samples, otherwise `monte_carlo_async` (`ASYNC`) | `O(M)` | `$tier2_dram`, seeded Philox |
| Member-package solvers (FDTD, load flow, TDSE, ...) | `ASYNC` (see member docs) | per member | per member (`$tier1_vram` for GPU fields) |
| `$stmac` machines | `ASYNC` actor; state-pointer commit is the single SYNC-GATE CAS | n/a | state arena `$tier0_cache` |

| Source | Upstream | Vetra |
| :--- | :--- | :--- |
| C / C++ | `<math.h>` `M_PI` macros, Boost.Units (`quantity<si::length>`), `std::ratio`, `std::chrono::duration` | `Quantity[L, M, T, ..]` (compile-time exponents), `DimensionedScalar` (runtime) |
| Java | JSR-385 `javax.measure` (`Quantity<Length>`, `Unit`, `UnitConverter`) | `UnitRegistry`, `DimensionedScalar` |
| Python | `scipy.constants` (`physical_constants`, `value/unit/precision`, `convert_temperature`, `lambda2nu`), `astropy.units`/`astropy.constants`, `pint`, `uncertainties`, `metrology` | Sections 2.1-2.3, 5.2 |
| Rust | `uom`, `dimensioned`, `measurements`, `uncertain` | `Quantity`, `DimensionedScalar`, `GumEngine` |
| Not provided | Python dynamic attribute-style units (`5 * ureg.meter`), NumPy-array-wide implicit unit broadcasting | explicit `DimensionedScalar` arrays via `$arr[DimensionedScalar]`; units are never implicit |

> **PENDING CONVENTION (R2-D5-05)**: const-generic default parameters on structs (`Quantity[i8 L <- 0, ...]`) and the `$async $mtd:` form are used as in the seed text; conventions define const generic parameters and `$async $fn` but not defaulted const-generic parameters. Documented form kept.

```vetra
$export: {
    CodataEdition, Constant, UnitDef, UnitRegistry, ConstantsTable, InputPdf, GumInput, GumResult, GumEngine, div_checked,
    M_NEUTRON, ATOMIC_MASS_U, RYDBERG_INF, BOHR_RADIUS_A0, HARTREE_ENERGY, BOHR_MAGNETON, NUCLEAR_MAGNETON,
    CLASSICAL_ELECTRON_RADIUS, COMPTON_WAVELENGTH_E, FARADAY, WIEN_B, ASTRONOMICAL_UNIT, LIGHT_YEAR, PARSEC,
    GM_SUN_NOMINAL, STANDARD_BAR_PA, CAL_THERMOCHEM_J, INCH_M, POUND_MASS_KG, POUND_FORCE_N, MMHG_PA, KNOT_MS, PLANCK_LENGTH
};
```

---

# 8. SCIENCE PACKAGE MEMBER: KINEMATICS, DYNAMICS, ROTATIONAL MECHANICS & LAGRANGIAN ($std::science::kinematics, rotational, lagrangian)

- **NOTE**: Member #2 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::kinematics`, `$std::science::rotational`, `$std::science::lagrangian` and `$std::science::mechanics::continuum`, using vector/matrix solvers in [`$std::linalg`](../math/std-matrix-tensor-library.md) and adaptive/symplectic ODEs in [`$std::advmath::diff_eq`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: all closed-form functions and single-step integrators are pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE). Multi-step solvers (`euler_lagrange_solve`, `hamiltonian_symplectic_solve`, `MultibodyWorld::run`, `lambert_solve` batches) expose `*_async` twins returning `$handle[Result[T, MechanicsError]]` that yield to the `$tc` every 256 steps. The library takes no SYNC-GATE.
- **NOTE (units/frames)**: SI units; angles in radians; right-handed frames; quaternions are Hamilton convention `(w, x, y, z)`, unit-norm; matrices row-major.

## 8.0 Sub-table of contents

9. Linear, Projectile, Orbital, Fluid & Relativistic Kinematics
10. Rotational Mechanics, Rigid Bodies & Analytical Mechanics
11. Continuum Elasticity, Fracture Mechanics & Compressible Aerodynamics
12. Symplectic Multibody Pipeline & Formal `$stmac` Specification
13. End-to-End Worked Example
14. Orbital Mechanics Extensions, Rocket Methods & Remaining Structs
15. Rigid-Body Dynamics Algorithms: RNEA, CRBA, ABA, Quaternions (new)
16. Structures & Aerodynamics Extensions (new)
17. Error Model, Execution Classes, Edge Cases, Thread-Safety & Testing, `$export`
18. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 9. LINEAR, PROJECTILE, ORBITAL, FLUID & RELATIVISTIC KINEMATICS (`$std::science::kinematics`)

| Physical Quantity | Mathematical Definition / Formula | API Coverage |
| :--- | :--- | :--- |
| **Distance vs. Displacement** | Path integral $s = \int \|\mathbf{v}(t)\|dt$ vs vector $\Delta\mathbf{r} = \mathbf{r}(t_1)-\mathbf{r}(t_0)$ | `path_distance`, `displacement` |
| **Speed vs. Velocity** | Scalar $\|\dot{\mathbf{r}}\|$ vs vector $\mathbf{v} = \frac{d\mathbf{r}}{dt}$ | `average_speed`, `velocity_vec` |
| **Acceleration ($a$), Jerk ($j$), Snap ($s$)** | $\mathbf{a}=\dot{\mathbf{v}}$, **Jerk** $\mathbf{j}=\ddot{\mathbf{v}}$, Snap $\mathbf{s}=\mathbf{r}^{(4)}$, Crackle, Pop | `kinematic_derivatives_chain` (4th-order `SUVAT-extended` & 7-segment S-curve jerk profile) |
| **1D Constant Acceleration (`SUVAT`)** | $v = u + at$, $s = ut + \frac{1}{2}at^2$, $v^2 = u^2 + 2as$ | `suvat_solve` (solves any 2 unknowns from 3 knowns) |
| **Force, Impulse & Linear Momentum** | $\mathbf{F} = \frac{d\mathbf{p}}{dt}$, $\mathbf{p} = m\mathbf{v}$, Impulse $\mathbf{J} = \int \mathbf{F}dt = \Delta\mathbf{p}$, Tsiolkovsky Rocket $\Delta v = v_e \ln\frac{m_0}{m_f}$ | `lorentz_or_newton_force`, `impulse_momentum`, `rocket_delta_v`, `collision_1d_3d` (restitution $e$) |
| **Work, Power & Mechanical Energies** | Work $W = \int \mathbf{F}\cdot d\mathbf{r}$, Power $P=\mathbf{F}\cdot\mathbf{v}$, **Kinetic** $K=\frac{1}{2}mv^2$, **Gravitational Pot.** $mgh$ & $-Gm_1m_2/r$, **Elastic Pot.** $\frac{1}{2}kx^2$ | `kinetic_energy`, `potential_energy_gravity`, `potential_energy_spring`, `total_mechanical_energy` |
| **Oscillations, Gravitation & Relativity** | Damped/driven oscillator, **Kepler** ($a, e, i, \Omega, \omega, \nu \leftrightarrow \mathbf{r},\mathbf{v}$), Bernoulli/Navier–Stokes, **Lorentz $\gamma$ & Relativistic Energy $E^2=(pc)^2+(mc^2)^2$** | `kepler_state_convert`, `lorentz_factor`, `relativistic_energy_momentum` |

## 9.1 Solving SUVAT: determination rules

`suvat_solve` takes five `Option[float64]` arguments `(s, u, v, a, t)`; exactly three must be `Some`, otherwise `Err(ERR_MECH_INVALID_PARAMETER)`. Remaining unknowns are computed from the following closed forms (first applicable):

| Knowns | $s$ | $u$ | $v$ | $a$ | $t$ |
| :--- | :--- | :--- | :--- | :--- | :--- |
| $u,a,t$ | $ut+\tfrac12at^2$ | given | $u+at$ | given | given |
| $u,v,t$ | $\tfrac12(u+v)t$ | given | given | $(v-u)/t$ | given |
| $u,v,a$ | $(v^2-u^2)/2a$ | given | given | given | $(v-u)/a$ |
| $s,u,v$ | given | given | given | $(v^2-u^2)/2s$ | $2s/(u+v)$ |
| $s,u,a$ | given | given | $\pm\sqrt{u^2+2as}$ | given | root of $\tfrac12at^2+ut-s=0$ |
| $s,v,a$ | given | $\pm\sqrt{v^2-2as}$ | given | given | root of $\tfrac12at^2-vt+s=0$ |

Branching: when two roots exist (sign of $v$ or $t$) the physically admissible root is chosen by `SuvatRoot::{Forward, Backward}` (default `Forward`: largest non-negative $t$ with the smaller magnitude of $v$ first only if `Smallest` is requested). Degeneracies: $a=0$ with $t$ unknown from $s,u$: $t=s/u$ (`ERR_MECH_DEGENERATE` if $u=0$ too); negative discriminant -> `ERR_MECH_NO_REAL_SOLUTION`.

```vetra
$struct: SuvatResult { float64 s_disp; float64 u_init; float64 v_final; float64 accel; float64 time_t; }

$struct: KinematicState3D {
    Arr[float64:3] position_r;
    Arr[float64:3] velocity_v;
    Arr[float64:3] accel_a;
    Arr[float64:3] jerk_j;
    Arr[float64:3] snap_s;
    float64 mass_kg;
}

$cls: "KinematicsEngine" {
    $mtd: "suvat_solve"(Option[float64] s, Option[float64] u, Option[float64] v, Option[float64] a, Option[float64] t) -> Result[SuvatResult, MechanicsError];
    $mtd: "path_distance_and_displacement"(Fn[Arr[float64:3](float64)] r_t, float64 t0, float64 t1) -> (float64 distance, Arr[float64:3] disp);
    $mtd: "scurve_jerk_limited_profile"(float64 dist, float64 v_max, float64 a_max, float64 j_max, float64 t) -> KinematicState3D;
    $mtd: "projectile_trajectory"(float64 v0, float64 angle_rad, float64 g <- 9.80665, float64 drag_k <- 0.0) -> ($arr[float64] t, $arr[Arr[float64:2]] xy, float64 max_range, float64 apex_h);
    $mtd: "collision_elastic_inelastic"(float64 m1, Arr[float64:3] v1, float64 m2, Arr[float64:3] v2, Arr[float64:3] normal_n, float64 restitution_e <- 1.0) -> (Arr[float64:3] v1_out, Arr[float64:3] v2_out, float64 ke_loss);
    $mtd: "kinetic_energy"(float64 mass_kg, Arr[float64:3] v) -> float64;
    $mtd: "potential_energy_universal_grav"(float64 m1, float64 m2, float64 r_sep) -> float64;
    $mtd: "lorentz_factor"(float64 speed_v) -> float64;
    $mtd: "relativistic_kinematics"(float64 rest_mass_kg, Arr[float64:3] v) -> (float64 total_E_J, float64 kinetic_E_J, Arr[float64:3] mom_p);
    $mtd: "hohmann_transfer_delta_v"(float64 r1_m, float64 r2_m, float64 mu_gm) -> Result[(float64 dv1, float64 dv2, float64 t_transfer_s), MechanicsError];
    $mtd: "rocket_delta_v"(float64 ve_m_s, float64 m0_kg, float64 mf_kg) -> Result[float64, MechanicsError];
}
```

## 9.2 Projectile motion with drag, and the 3D elastic/inelastic collision law

- **No drag** (`drag_k == 0`): $R=v_0^2\sin2\theta/g$, apex $H=v_0^2\sin^2\theta/2g$, flight time $2v_0\sin\theta/g$ (closed form, `COMPUTE` $O(1)$ apart from sampling the arrays).
- **Quadratic drag** $\mathbf a=-g\hat z-k\,\|\mathbf v\|\mathbf v$ ($k$ in 1/m): integrated with RK4, step `dt = min(T/512, 0.01 s)`, event-terminated at $z=0$ with cubic Hermite refinement of the landing instant; `max_range` and `apex_h` come from the refined event data. Maximum range for $k>0$ occurs at $\theta<45^\circ$.
- **Collision** along unit normal $\hat n$: relative normal speed $u_n=(\mathbf v_1-\mathbf v_2)\cdot\hat n$ (approach if $u_n>0$); impulse magnitude $J=-(1+e)\,u_n\,m_1m_2/(m_1+m_2)$ applied as $\mathbf v_1'=\mathbf v_1+(J/m_1)\hat n$, $\mathbf v_2'=\mathbf v_2-(J/m_2)\hat n$; tangential components unchanged (frictionless). `ke_loss` $=\tfrac12\frac{m_1m_2}{m_1+m_2}(1-e^2)u_n^2\ge0$. Bodies already separating ($u_n\le0$) return the inputs unchanged and `ke_loss = 0`. `e` outside `[0,1]` -> `ERR_MECH_INVALID_PARAMETER`.
- Relativistic: $\gamma=(1-v^2/c^2)^{-1/2}$ computed as `1/sqrt(fma(-v/c, v/c, 1))`, and for $v/c<10^{-4}$ the series $1+\tfrac12\beta^2+\tfrac38\beta^4$ to avoid cancellation; kinetic energy $K=(\gamma-1)mc^2$ computed with `expm1`-style form $K=mc^2\,\beta^2/(\sqrt{1-\beta^2}\,(1+\sqrt{1-\beta^2}))$, accurate at small $\beta$.

---

# 10. ROTATIONAL MECHANICS, RIGID BODIES & ANALYTICAL MECHANICS (`$std::science::rotational`, `lagrangian`)

- **Rotational Kinematics & Dynamics**: **Angular displacement** ($\Delta\theta$, Axis-Angle, $SO(3)$ Quaternion), **Angular velocity** $\boldsymbol{\omega}$ ($\mathbf{v}_{\text{tang}} = \boldsymbol{\omega}\times\mathbf{r}$), **Angular acceleration** $\boldsymbol{\alpha} = \dot{\boldsymbol{\omega}}$, Centripetal ($\boldsymbol{\omega}\times(\boldsymbol{\omega}\times\mathbf{r})$) & **Coriolis** ($2\boldsymbol{\omega}\times\mathbf{v}_{\text{rel}}$) accelerations.
- **Inertia Tensor, Torque, Euler Equations & Angular Momentum**: Complete $3\times 3$ **Moment of Inertia Tensor** $I_{ij}$ + Parallel Axis (`steiner_parallel_axis`) + Principal Axes via [`eigh`](../math/std-linalg-decompositions-solvers-library.md), **Torque** $\boldsymbol{\tau} = \mathbf{r}\times\mathbf{F}$, **Euler Rigid-Body Equations** $I\dot{\boldsymbol{\omega}} + \boldsymbol{\omega}\times(I\boldsymbol{\omega}) = \boldsymbol{\tau}_{\text{body}}$, **Angular Momentum** $\mathbf{L} = I\boldsymbol{\omega}$, **Rotational Kinetic Energy** $\frac{1}{2}\boldsymbol{\omega}^T I\boldsymbol{\omega}$, Rolling Without Slipping, Gyroscopic Precession $\Omega_p = \tau / (I_s \omega_s)$.
- **Lagrangian & Hamiltonian Analytical Mechanics**: Numeric/Auto-Diff **Euler–Lagrange** solver $\frac{d}{dt}\frac{\partial L}{\partial \dot{q}_i} - \frac{\partial L}{\partial q_i} = Q_i$ and Symplectic **Hamiltonian** integrator ($\dot{q} = \partial H/\partial p$, $\dot{p} = -\partial H/\partial q$, Poisson brackets $\{f, g\}$).

## 10.1 Standard inertia tensors about the centre of mass (provided constructors)

| Body | $I_{xx}, I_{yy}, I_{zz}$ (principal axes) |
| :--- | :--- |
| Solid sphere (radius $R$) | $\tfrac25mR^2$ (all three) |
| Hollow thin sphere | $\tfrac23mR^2$ |
| Solid cylinder (axis $z$, radius $R$, length $L$) | $\tfrac1{12}m(3R^2+L^2),\ \tfrac1{12}m(3R^2+L^2),\ \tfrac12mR^2$ |
| Solid cuboid ($a\times b\times c$) | $\tfrac1{12}m(b^2+c^2),\ \tfrac1{12}m(a^2+c^2),\ \tfrac1{12}m(a^2+b^2)$ |
| Thin rod (length $L$, about centre, perpendicular) | $\tfrac1{12}mL^2$ |
| Solid cone (axis $z$, radius $R$, height $h$) about COM | $\tfrac3{80}m(4R^2+h^2)$ (x,y), $\tfrac3{10}mR^2$ (z) |
| Ellipsoid (semi-axes $a,b,c$) | $\tfrac15m(b^2+c^2)$, $\tfrac15m(a^2+c^2)$, $\tfrac15m(a^2+b^2)$ |

Parallel-axis theorem (tensor form): $I=I_{cm}+m\bigl(\|\mathbf d\|^2\mathbf 1-\mathbf d\mathbf d^T\bigr)$. Perpendicular-axis theorem holds for planar laminae only.

## 10.2 Rigid-body free motion and attitude integration

- Torque-free asymmetric top: Euler's equations integrated on $\boldsymbol\omega$ with RK4 or, preferably, the *exact* Jacobi-elliptic solution for the three-axis case (`torque_free_exact`), which conserves $\|\mathbf L\|$ and $T$ to machine precision; intermediate-axis instability (Dzhanibekov/tennis-racket effect) is reproduced by both.
- Attitude as a unit quaternion $\mathbf q$ with $\dot{\mathbf q}=\tfrac12\mathbf q\otimes(0,\boldsymbol\omega)$; propagation uses the exponential map over each step (`quat_exp_step`: $\mathbf q_{k+1}=\mathbf q_k\otimes\exp(\tfrac12\boldsymbol\omega\Delta t)$) with renormalisation every step; never Euler angles for integration (gimbal lock at pitch $\pm90^\circ$ is reported by `euler_from_quat` with `gimbal_lock: bool`).
- Gyroscope: steady precession $\Omega_p=mgr/(I_s\omega_s)$ for a fast symmetric top ($\omega_s\gg\Omega_p$), nutation frequency $\approx I_s\omega_s/I_\perp$.

```vetra
$cls: "RotationalMechanics" {
    $mtd: "inertia_parallel_axis"(&Mat[float64] I_cm_3x3, float64 mass_kg, Arr[float64:3] offset_d) -> Mat[float64];
    $mtd: "principal_moments_and_axes"(&Mat[float64] I_3x3) -> Result[(Vec[float64] I_principal, Mat[float64] R_principal), MechanicsError];
    $mtd: "inertia_solid_cylinder"(float64 mass_kg, float64 radius_m, float64 len_m) -> Mat[float64];
    $mtd: "inertia_solid_sphere"(float64 mass_kg, float64 radius_m) -> Mat[float64];
    $mtd: "inertia_cuboid"(float64 mass_kg, float64 a_m, float64 b_m, float64 c_m) -> Mat[float64];
    $mtd: "inertia_from_point_masses"(&$arr[float64] masses, &$arr[Arr[float64:3]] positions) -> Mat[float64];
    $mtd: "torque"(Arr[float64:3] arm_r, Arr[float64:3] force_F) -> Arr[float64:3];
    $mtd: "angular_momentum_rigid"(&Mat[float64] I_3x3, Arr[float64:3] omega) -> Arr[float64:3];
    $mtd: "rotational_kinetic_energy"(&Mat[float64] I_3x3, Arr[float64:3] omega) -> float64;
    $mtd: "coriolis_and_centripetal"(Arr[float64:3] frame_omega, Arr[float64:3] rel_r, Arr[float64:3] rel_v) -> (Arr[float64:3] a_coriolis, Arr[float64:3] a_centripetal);
    $mtd: "euler_rigid_angular_accel"(&Mat[float64] I_body, Vec[float64] omega, Vec[float64] torque_ext) -> Result[Vec[float64], MechanicsError];
    $mtd: "quat_exp_step"(Arr[float64:4] q, Arr[float64:3] omega_body, float64 dt_s) -> Arr[float64:4];
    $mtd: "euler_from_quat"(Arr[float64:4] q) -> (Arr[float64:3] roll_pitch_yaw, bool gimbal_lock);
    $mtd: "gyroscopic_precession_rate"(float64 torque_Nm, float64 spin_inertia_kgm2, float64 spin_rate_rad_s) -> Result[float64, MechanicsError];
}

$cls: "AnalyticalMechanics" {
    $mtd: "euler_lagrange_solve"(Fn[float64(&$arr[float64], &$arr[float64], float64)] lagrangian_L, &$arr[float64] q0, &$arr[float64] qdot0, Arr[float64:2] t_span) -> Result[OdeResult, MechanicsError];
    $mtd: "euler_lagrange_solve_async"(Fn[float64(&$arr[float64], &$arr[float64], float64)] lagrangian_L, &$arr[float64] q0, &$arr[float64] qdot0, Arr[float64:2] t_span) -> $handle[Result[OdeResult, MechanicsError]];
    $mtd: "hamiltonian_symplectic_solve"(Fn[float64(&$arr[float64], &$arr[float64])] H_qp, &$arr[float64] q0, &$arr[float64] p0, Arr[float64:2] t_span, float64 dt, SymplecticIntegratorType method <- SymplecticIntegratorType::ForestRuth4) -> Result[OdeResult, MechanicsError];
    $mtd: "poisson_bracket"(Fn[float64(&$arr[float64], &$arr[float64])] f_qp, Fn[float64(&$arr[float64], &$arr[float64])] g_qp, &$arr[float64] q, &$arr[float64] p) -> float64;
    $mtd: "noether_conserved_quantity"(Fn[float64(&$arr[float64], &$arr[float64], float64)] lagrangian_L, &$arr[float64] q, &$arr[float64] qdot, &$arr[float64] generator_dq) -> float64;
}
```

The Euler–Lagrange solver obtains $\partial L/\partial\dot q$, $\partial L/\partial q$ by the autograd engine reverse-mode autograd on the user closure (no finite-difference), forms the generalised mass matrix $M_{ij}=\partial^2L/\partial\dot q_i\partial\dot q_j$ by forward-over-reverse, and solves $M\ddot q=\ldots$ with Cholesky (non-SPD $M$ -> `ERR_MECH_SINGULAR_INERTIA`). `poisson_bracket` is $\sum_i(\partial_{q_i}f\,\partial_{p_i}g-\partial_{p_i}f\,\partial_{q_i}g)$, also by autograd.

### 10.3 Worked example: double pendulum via Euler-Lagrange and energy-drift check

```vetra
$import: { AnalyticalMechanics, MechanicsError } $from "$std::science::lagrangian";

$fn: "double_pendulum_energy_drift"() -> Result[float64, MechanicsError] {
    float64 m1 <- 1.0; float64 m2 <- 1.0; float64 l1 <- 1.0; float64 l2 <- 1.0; float64 g <- 9.80665;
    # L = T - V for generalised coordinates q = [theta1, theta2]
    Fn[float64(&$arr[float64], &$arr[float64], float64)] L <- |q, qd, t| {
        float64 c <- cos(q[0] - q[1]);
        float64 T <- 0.5*(m1+m2)*l1*l1*qd[0]*qd[0] + 0.5*m2*l2*l2*qd[1]*qd[1] + m2*l1*l2*qd[0]*qd[1]*c;
        float64 V <- -(m1+m2)*g*l1*cos(q[0]) - m2*g*l2*cos(q[1]);
        $ret T - V;
    };
    $arr[float64] q0 <- [1.2, 0.5];
    $arr[float64] qd0 <- [0.0, 0.0];
    OdeResult sol <- AnalyticalMechanics::euler_lagrange_solve(L, &q0, &qd0, [0.0, 20.0])?;
    # Energy E = T + V must be conserved by the solver within the adaptive tolerance (rtol 1e-10): check relative drift
    float64 e0 <- energy_of(&sol, 0);
    float64 e1 <- energy_of(&sol, sol.t.len() - 1);
    $ret Ok(abs((e1 - e0) / e0));
}
```

---

# 11. CONTINUUM ELASTICITY, FRACTURE MECHANICS & COMPRESSIBLE AERODYNAMICS (`$std::science::mechanics::continuum`)

## 11.1 Cauchy Stress, 3D Mohr's Circle, Von Mises Yield & Compressible Gas Dynamics
- **3D Continuum Elasticity & Plasticity (`ContinuumElasticityTensor`)**: $3\times 3$ symmetric Cauchy stress tensor $\boldsymbol{\sigma}$, Green–Lagrange finite strain $\mathbf{E} = \frac{1}{2}(\mathbf{F}^T\mathbf{F} - \mathbf{I})$, Voigt $6\times 6$ anisotropic stiffness matrix $\mathbf{C}$, principal stresses $(\sigma_1 \ge \sigma_2 \ge \sigma_3)$, **Von Mises equivalent stress** $\sigma_v = \sqrt{\frac{3}{2} \mathbf{s}:\mathbf{s}}$, Tresca maximum shear, and Linear Elastic Fracture Mechanics (`LEFM` stress intensity factor $K_{\text{IC}} = Y \sigma \sqrt{\pi a}$, Paris fatigue crack growth $da/dN = C (\Delta K)^m$).
- **Compressible Isentropic Flow, Normal/Oblique Shocks & Prandtl–Meyer Expansion**: Mach number $M$, stagnation pressure/temperature ratios ($P_0/P, T_0/T$), **Rankine–Hugoniot normal shock jump relations**, $\theta\text{–}\beta\text{–}M$ oblique shock equation, and Kutta–Joukowski airfoil circulation lift $L' = \rho_\infty V_\infty \Gamma$.
- **Symplectic Hamiltonian & Multibody Constraint Integrators**: Störmer–Verlet, Ruth–Forest 4th-order symplectic, and Gauss–Legendre implicit Runge–Kutta preserving phase-space volume and bounding long-term Hamiltonian energy drift.

## 11.2 Closed forms implemented

| Quantity | Formula |
| :--- | :--- |
| Lamé parameters | $\lambda=\dfrac{E\nu}{(1+\nu)(1-2\nu)}$, $G=\mu=\dfrac{E}{2(1+\nu)}$, $K=\dfrac{E}{3(1-2\nu)}$; $\nu\in(-1,0.5)$ |
| Von Mises | $\sigma_v=\sqrt{\tfrac12[(\sigma_1-\sigma_2)^2+(\sigma_2-\sigma_3)^2+(\sigma_3-\sigma_1)^2]}$ (principal form) |
| Tresca | $\tau_{max}=\tfrac12(\sigma_1-\sigma_3)$ |
| Principal stresses | eigenvalues of symmetric $\boldsymbol\sigma$ by the closed-form trigonometric method of the characteristic cubic (invariants $I_1,I_2,I_3$), refined with one Jacobi sweep for repeated roots |
| Safety factor | $n=\sigma_y/\sigma_v$ (von Mises) |
| Isentropic flow | $T_0/T=1+\tfrac{\gamma-1}2M^2$, $P_0/P=(T_0/T)^{\gamma/(\gamma-1)}$, $\rho_0/\rho=(T_0/T)^{1/(\gamma-1)}$, $A/A^*=\tfrac1M\bigl[\tfrac2{\gamma+1}(1+\tfrac{\gamma-1}2M^2)\bigr]^{\frac{\gamma+1}{2(\gamma-1)}}$ |
| Normal shock | $M_2^2=\dfrac{1+\tfrac{\gamma-1}2M_1^2}{\gamma M_1^2-\tfrac{\gamma-1}2}$, $\dfrac{p_2}{p_1}=1+\dfrac{2\gamma}{\gamma+1}(M_1^2-1)$, $\dfrac{\rho_2}{\rho_1}=\dfrac{(\gamma+1)M_1^2}{(\gamma-1)M_1^2+2}$, $\dfrac{T_2}{T_1}=\dfrac{p_2/p_1}{\rho_2/\rho_1}$ |
| Oblique shock ($\theta$-$\beta$-$M$) | $\tan\theta=2\cot\beta\,\dfrac{M_1^2\sin^2\beta-1}{M_1^2(\gamma+\cos2\beta)+2}$; weak/strong branch selectable; detached shock (`ERR_MECH_SHOCK_DETACHED`) when $\theta>\theta_{max}(M_1)$ |
| Prandtl–Meyer | $\nu(M)=\sqrt{\tfrac{\gamma+1}{\gamma-1}}\arctan\sqrt{\tfrac{\gamma-1}{\gamma+1}(M^2-1)}-\arctan\sqrt{M^2-1}$ |
| Fanno / Rayleigh | choked-flow ratios $f L^*/D$ and $T_0/T_0^*$ via closed forms |
| Paris law | $N=\int_{a_i}^{a_f}\dfrac{da}{C(\Delta K)^m}$, closed form for $m\ne2$ and constant $Y$: $N=\dfrac{a_f^{1-m/2}-a_i^{1-m/2}}{C(Y\Delta\sigma\sqrt\pi)^m(1-m/2)}$ |

Numeric check values (air, $\gamma=1.4$): normal shock at $M_1=2$ gives $M_2=0.5774$, $p_2/p_1=4.5$, $\rho_2/\rho_1=2.667$, $T_2/T_1=1.687$, $p_{02}/p_{01}=0.7209$; at $M_1=2.5$: $M_2=0.5130$, $p_2/p_1=7.125$. Isentropic at $M=2$: $T_0/T=1.8$, $P_0/P=7.824$, $A/A^*=1.6875$.

```vetra
$enum: SymplecticIntegratorType { VelocityVerlet2, ForestRuth4, Yoshida6, ImplicitMidpointSymplectic }

$struct: ContinuumStressState {
    Mat[float64] cauchy_stress_3x3;
    Arr[float64:3] principal_stresses;      # sigma_1 >= sigma_2 >= sigma_3
    float64 hydrostatic_pressure_Pa;
    float64 von_mises_stress_Pa;
    float64 max_shear_tresca_Pa;
    float64 safety_factor_yield;
}

$struct: NormalShockRelations {
    float64 mach_upstream_M1;
    float64 mach_downstream_M2;
    float64 pressure_ratio_p2_p1;
    float64 density_ratio_rho2_rho1;
    float64 temperature_ratio_T2_T1;
    float64 stagnation_pressure_ratio_p02_p01;
}

$cls: "ContinuumAndCompressibleSolver" {
    $mtd: "analyze_cauchy_stress_3d"(&Mat[float64] sigma_3x3, float64 yield_strength_Pa) -> Result[ContinuumStressState, MechanicsError];
    $mtd: "isotropic_lame_moduli"(float64 youngs_E_Pa, float64 poisson_nu) -> Result[(float64 shear_G_Pa, float64 bulk_K_Pa, float64 lame_lambda_Pa), MechanicsError];
    $mtd: "fracture_stress_intensity_KI"(float64 applied_sigma_Pa, float64 crack_half_len_a_m, float64 geom_factor_Y <- 1.0) -> float64;
    $mtd: "paris_cycles_to_failure"(&FractureMechanicsSpec spec, float64 a_initial_m, float64 delta_sigma_Pa, float64 geom_factor_Y <- 1.0) -> Result[float64, MechanicsError];
    $mtd: "normal_shock_jump"(float64 mach_M1, float64 gamma <- 1.4) -> Result[NormalShockRelations, MechanicsError];
    $mtd: "oblique_shock_beta"(float64 mach_M1, float64 theta_rad, float64 gamma <- 1.4, bool weak_branch <- true) -> Result[float64, MechanicsError];
    $mtd: "prandtl_meyer_nu"(float64 mach_M, float64 gamma <- 1.4) -> Result[float64, MechanicsError];
    $mtd: "isentropic_flow_ratios"(float64 mach_M, float64 gamma <- 1.4) -> (float64 T0_T, float64 P0_P, float64 rho0_rho, float64 area_A_Astar);
    $mtd: "symplectic_verlet_step"(&$arr[Arr[float64:3]] pos, &$arr[Arr[float64:3]] vel, Fn[$arr[Arr[float64:3]](&$arr[Arr[float64:3]])] accel_fn, float64 dt_s) -> ($arr[Arr[float64:3]] next_pos, $arr[Arr[float64:3]] next_vel);
}
```

## 11.3 Symplectic integrators

| Method | Order | Stages | Notes |
| :--- | :--- | :--- | :--- |
| `VelocityVerlet2` (Störmer–Verlet, kick-drift-kick) | 2 | 1 force eval/step | time-reversible; bounded energy error $O(\Delta t^2)$ with no secular drift for analytic Hamiltonians |
| `ForestRuth4` | 4 | 3 force evals, coefficients $\theta=1/(2-2^{1/3})$ | negative sub-step `1-2theta` |
| `Yoshida6` | 6 | 7 force evals (Yoshida 1990 triple-jump composition, solution A) | |
| `ImplicitMidpointSymplectic` | 2 (symplectic, any $H$ incl. non-separable) | fixed-point/Newton solve per step | for non-separable Hamiltonians |

Step sizes: adaptive step-size control destroys symplecticity unless reversible; the solvers use *fixed* `dt` and expose `dt_suggest = 2*pi/(20*omega_max)` as guidance. The result struct records `hamiltonian_drift_rel`.

---

# 12. SYMPLECTIC MULTIBODY PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_mech_system_uninitialized {
    u64 world_id;
}

$struct: $state_mech_kinematics_assembled {
    u32 body_count;
    u32 holonomic_constraints_m;
}

$struct: $state_mech_symplectic_verlet_step {
    u64 step_index;
    float64 dt_s;
    float64 total_kinetic_energy_J;
}

$struct: $state_mech_constraint_projection {
    u32 shake_rattle_iters;
    float64 max_constraint_violation_m;
}

$struct: $state_mech_contact_impulse_resolve {
    u32 active_contacts;
    float64 max_normal_impulse_Ns;
}

$struct: $state_mech_energy_conserved_steady {
    u64 completed_steps;
    float64 hamiltonian_energy_drift_rel;
}

$struct: $state_mech_singular_mass_fault {
    MechanicsError error_code;
    u32 faulty_body_index;
}

$stmac: ($name <- "MultibodyDynamicsStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_mech_system_uninitialized, $struct:$state_mech_kinematics_assembled, $struct:$state_mech_symplectic_verlet_step, $struct:$state_mech_constraint_projection, $struct:$state_mech_contact_impulse_resolve, $struct:$state_mech_energy_conserved_steady, $struct:$state_mech_singular_mass_fault];
    $init: $struct:$state_mech_system_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_mech_energy_conserved_steady, $state_mech_singular_mass_fault

    $transition: (from: $state_mech_system_uninitialized, to: $state_mech_kinematics_assembled, on: assemble_Featherstone_articulated_tree);
    $transition: (from: $state_mech_kinematics_assembled, to: $state_mech_singular_mass_fault, on: mass_matrix_not_positive_definite);
    $transition: (from: $state_mech_kinematics_assembled, to: $state_mech_symplectic_verlet_step, on: advance_half_step_momenta);
    $transition: (from: $state_mech_symplectic_verlet_step, to: $state_mech_constraint_projection, on: project_rattle_holonomic_manifold);
    $transition: (from: $state_mech_constraint_projection, to: $state_mech_contact_impulse_resolve, on: solve_pgs_complementarity_contacts);
    $transition: (from: $state_mech_contact_impulse_resolve, to: $state_mech_symplectic_verlet_step, on: continue_time_integration);
    $transition: (from: $state_mech_contact_impulse_resolve, to: $state_mech_energy_conserved_steady, on: horizon_completed_within_energy_bound);
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "step_symplectic_multibody_pipeline"(u32 num_bodies, float64 dt_s) -> Result[float64, MechanicsError] {
    $if (num_bodies == 0 || !(dt_s > 0.0)) {
        $ret Err(MechanicsError::ERR_MECH_INVALID_PARAMETER);
    }
    $pl: (serial, SIME) {
        $stage: "kick_half_velocity" {
            # p_{n+1/2} = p_n - (dt/2) * grad V(q_n)
        }
        $stage: "drift_full_position" {
            # q_{n+1} = q_n + dt * M^-1 p_{n+1/2}
        }
        $stage: "rattle_constraint_projection" {
            # Project onto holonomic constraint manifold g(q) = 0
        }
    }
    $ret Ok(dt_s);
}
```

Constraint handling (RATTLE): after the drift, Newton on the Lagrange multipliers $\boldsymbol\lambda$ for $g(\mathbf q)=0$ with tolerance `1e-12` m, max 25 iterations; velocity projection enforces $G(\mathbf q)\mathbf v=0$ (`ERR_MECH_CONSTRAINT_RANK_DEFICIENT` if $GM^{-1}G^T$ is singular, detected through the Cholesky pivot). Contacts: projected Gauss–Seidel (PGS) on the LCP with Coulomb friction cone linearised to 4/8 facets, warm-started from the previous step, max 32 iterations.

---

# 13. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    KinematicsEngine
} $from "$std::science::kinematics";
$import: {
    ContinuumAndCompressibleSolver, NormalShockRelations
} $from "$std::science::mechanics::continuum";

$fn: "entry_mechanics_demo"() -> i32 {
    # 1. Hohmann transfer from Low Earth Orbit (r1 = 6678 km) to Geostationary Orbit (r2 = 42164 km)
    #    Expected: dv1 ~ 2.43 km/s, dv2 ~ 1.47 km/s, transfer time ~ 5.3 h
    (float64 dv1, float64 dv2, float64 t_trans) <- KinematicsEngine::hohmann_transfer_delta_v(6.678e6, 4.2164e7, 3.986004418e14).unwrap();

    # 2. Supersonic Mach 2.5 Normal Shock relations in air (gamma = 1.4)
    NormalShockRelations shock <- ContinuumAndCompressibleSolver::normal_shock_jump(2.5, 1.4).unwrap();
    $ret 0;
}
```

---

# 14. ORBITAL MECHANICS EXTENSIONS, ROCKET METHODS & REMAINING STRUCTS

```vetra
$struct: ContinuumElasticityTensor {
    Mat[float64] stiffness_voigt_6x6;
    float64 density_kg_m3;
}

$struct: NavierStokesSimConfig {
    float64 viscosity_nu;
    float64 density_rho;
    float64 cfl_safety <- 0.5;
    Arr[u32:3] grid_dims;
}

$struct: AerodynamicPolar {
    $arr[float64] alpha_deg;
    $arr[float64] cl_lift;
    $arr[float64] cd_drag;
    $arr[float64] cm_pitch;
}

$struct: FractureMechanicsSpec {
    float64 fracture_toughness_KIc;
    float64 paris_C;
    float64 paris_m;
}

$struct: KeplerElements {
    float64 semi_major_a_m;
    float64 eccentricity_e;
    float64 inclination_i_rad;
    float64 raan_Omega_rad;
    float64 arg_periapsis_omega_rad;
    float64 true_anomaly_nu_rad;
}

$cls: "OrbitalMechanics" {
    $mtd: "kepler_state_convert_to_rv"(&KeplerElements el, float64 mu_gm) -> Result[(Arr[float64:3] r_m, Arr[float64:3] v_m_s), MechanicsError];
    $mtd: "kepler_state_convert_to_elements"(Arr[float64:3] r_m, Arr[float64:3] v_m_s, float64 mu_gm) -> Result[KeplerElements, MechanicsError];
    $mtd: "solve_kepler_equation"(float64 mean_anomaly_M, float64 eccentricity_e) -> Result[float64, MechanicsError];     # E - e sin E = M (elliptic); hyperbolic variant below
    $mtd: "solve_kepler_hyperbolic"(float64 mean_anomaly_M, float64 eccentricity_e) -> Result[float64, MechanicsError];   # e sinh H - H = M
    $mtd: "vis_viva_speed"(float64 r_m, float64 a_m, float64 mu_gm) -> Result[float64, MechanicsError];
    $mtd: "orbital_period_s"(float64 a_m, float64 mu_gm) -> Result[float64, MechanicsError];
    $mtd: "lambert_solve"(Arr[float64:3] r1, Arr[float64:3] r2, float64 tof_s, float64 mu_gm, bool prograde <- true, u32 revolutions <- 0) -> Result[(Arr[float64:3] v1, Arr[float64:3] v2), MechanicsError];
    $mtd: "propagate_twobody"(Arr[float64:3] r0, Arr[float64:3] v0, float64 dt_s, float64 mu_gm) -> Result[(Arr[float64:3] r, Arr[float64:3] v), MechanicsError];   # universal variables
    $mtd: "j2_secular_rates"(&KeplerElements el, float64 mu_gm, float64 j2, float64 r_eq_m) -> (float64 raan_dot, float64 argp_dot);
    $mtd: "hill_clohessy_wiltshire"(Arr[float64:6] rel_state0, float64 mean_motion_n, float64 t_s) -> Arr[float64:6];
    $mtd: "lagrange_points_cr3bp"(float64 mass_ratio_mu) -> Arr[Arr[float64:2]:5];                                         # L1..L5 in rotating frame
    $mtd: "escape_velocity"(float64 r_m, float64 mu_gm) -> float64;
}
```

Algorithms. `solve_kepler_equation`: starter $E_0=M+e\sin M/(1-\sin(M+e)+\sin M)$ (Danby/Markley), then Halley iteration (cubic convergence), tolerance `1e-15` rad, max 8 iterations; $e\in[0,1)$ (for $e\ge1$ -> `ERR_MECH_INVALID_PARAMETER`; use the hyperbolic variant). `lambert_solve`: Izzo (2015) Householder-3 iteration on the Lancaster–Blanchard variable, handles multi-revolution branches (`revolutions >= 1` returns the left branch; `lambert_solve_all` returns both), fails with `ERR_MECH_NO_REAL_SOLUTION` when the requested time of flight is below the parabolic minimum. `propagate_twobody` uses the universal-variable formulation with Stumpff functions $C(z),S(z)$ (no singularity at $e=1$); the Kepler-element conversion handles circular ($e<10^{-11}$: $\omega$ set to 0, true anomaly measured from the ascending node) and equatorial ($i<10^{-11}$: $\Omega=0$) singular cases explicitly rather than returning NaN.

Reference values used by tests (Earth, $\mu=3.986004418\times10^{14}$ m³/s²): LEO 6678 km circular speed 7.726 km/s; Hohmann LEO->GEO $\Delta v_1=2.426$ km/s, $\Delta v_2=1.467$ km/s, transfer time 5.27 h (rounded); escape speed at 6678 km = 10.926 km/s; $J_2=1.08262668\times10^{-3}$, $R_{eq}=6378.137$ km.

---

# 15. RIGID-BODY DYNAMICS ALGORITHMS: RNEA, CRBA, ABA, QUATERNIONS (new; upstream: Pinocchio, RBDL, Drake, MuJoCo, Bullet, ODE, Featherstone)

| Algorithm | Purpose | Complexity | API |
| :--- | :--- | :--- | :--- |
| RNEA (Recursive Newton–Euler) | inverse dynamics $\boldsymbol\tau=M\ddot q+C\dot q+g$ | $O(n)$ | `inverse_dynamics_rnea` |
| CRBA (Composite Rigid Body) | joint-space mass matrix $M(q)$ | $O(n d)$ (depth $d$) | `mass_matrix_crba` |
| ABA (Articulated Body) | forward dynamics $\ddot q=M^{-1}(\tau-h)$ | $O(n)$ | `forward_dynamics_aba` |
| Jacobians & kinematic tree | `frame_jacobian`, `forward_kinematics` | $O(n)$ | `ArticulatedTree` |
| PGS contact solver | LCP with friction | $O(\text{iters}\cdot m)$ | `MultibodyWorld::step` |

The tree is described with Featherstone spatial algebra (6D motion/force vectors, spatial inertia). Joint types: `Revolute`, `Prismatic`, `Spherical` (quaternion), `Fixed`, `Free` (floating base, 7-DoF pose + 6-DoF velocity). `MultibodyWorld` is NOT `$sync`: a world is single-owner, mutated by `step`; distinct worlds are independent and may run on different routines (ownership transfers by `$move`).

```vetra
$enum: JointKind { Revolute, Prismatic, Spherical, Fixed, Free }

$struct: JointSpec {
    JointKind kind;
    Arr[float64:3] axis;                   # for Revolute/Prismatic (unit)
    i32 parent_index;                      # -1 for world
    Arr[float64:3] origin_xyz;
    float64 mass_kg;
    Arr[float64:3] com_m;
    Arr[float64:6] inertia_ixx_iyy_izz_ixy_ixz_iyz;
    float64 damping;
    float64 q_min;
    float64 q_max;
}

$cls: "ArticulatedTree" {
    $mtd: "build"(&$arr[JointSpec] joints) -> Result[ArticulatedTree, MechanicsError];
    $mtd: "inverse_dynamics_rnea"(&$arr[float64] q, &$arr[float64] qd, &$arr[float64] qdd, Arr[float64:3] gravity <- [0.0, 0.0, -9.80665]) -> Result[$arr[float64], MechanicsError];
    $mtd: "mass_matrix_crba"(&$arr[float64] q) -> Result[Mat[float64], MechanicsError];
    $mtd: "forward_dynamics_aba"(&$arr[float64] q, &$arr[float64] qd, &$arr[float64] tau, Arr[float64:3] gravity <- [0.0, 0.0, -9.80665]) -> Result[$arr[float64], MechanicsError];
    $mtd: "frame_jacobian"(&$arr[float64] q, u32 joint_index) -> Result[Mat[float64], MechanicsError];
    $mtd: "total_energy"(&$arr[float64] q, &$arr[float64] qd) -> float64;
}

$cls: "MultibodyWorld" {
    $mtd: "step"(&ArticulatedTree tree, &$arr[float64] q, &$arr[float64] qd, &$arr[float64] tau, float64 dt_s, SymplecticIntegratorType method <- SymplecticIntegratorType::VelocityVerlet2) -> Result[$void, MechanicsError];
    $mtd: "run_async"(&ArticulatedTree tree, &$arr[float64] q0, &$arr[float64] qd0, float64 horizon_s, float64 dt_s) -> $handle[Result[$arr[$arr[float64]], MechanicsError]];
}
```

Worked example: a 2-link planar arm; RNEA and CRBA must agree: `rnea(q, 0, qdd) - rnea(q, 0, 0) == M(q) * qdd` to relative 1e-12, which is the standard consistency test (Section 17.5).

---

# 16. STRUCTURES & AERODYNAMICS EXTENSIONS (new)

| Topic | Formula | API |
| :--- | :--- | :--- |
| Beam bending (Euler–Bernoulli) | cantilever tip deflection $\delta=FL^3/3EI$; simply supported centre load $\delta=FL^3/48EI$; UDL $5wL^4/384EI$ | `beam_deflection` |
| Euler buckling | $P_{cr}=\pi^2EI/(KL)^2$, effective-length factor $K\in\{0.5,0.7,1,2\}$ | `euler_buckling_load` |
| Torsion | $\tau=Tr/J$, $\phi=TL/GJ$ ($J=\pi d^4/32$ solid circle) | `torsion_shear_stress` |
| 2D Mohr | $\sigma_{1,2}=\frac{\sigma_x+\sigma_y}2\pm\sqrt{(\frac{\sigma_x-\sigma_y}2)^2+\tau_{xy}^2}$, $\tan2\theta_p=2\tau_{xy}/(\sigma_x-\sigma_y)$ | `mohr_2d` |
| Generalised Hooke (Voigt) | $\boldsymbol\sigma=C\boldsymbol\varepsilon$, engineering shear strain $\gamma=2\varepsilon_{ij}$ | `hooke_voigt_apply` |
| Thin-airfoil theory | $C_l=2\pi(\alpha-\alpha_{0})$, $C_{m,c/4}=-\pi/2\,(\ldots)$ camber term | `thin_airfoil_cl` |
| Finite wing (Prandtl lifting line) | $C_L=\dfrac{a_0}{1+a_0/(\pi AR\,e)}\alpha$, induced drag $C_{Di}=C_L^2/(\pi AR\,e)$ | `lifting_line_cl`, `induced_drag_cd` |
| Drag | $F_D=\tfrac12\rho v^2C_dA$; sphere $C_d(Re)$ Morrison correlation | `drag_force`, `sphere_drag_coefficient` |
| Bernoulli / Torricelli | $P+\tfrac12\rho v^2+\rho gh=\text{const}$; $v=\sqrt{2gh}$ | `bernoulli_pressure`, `torricelli_speed` |
| Navier–Stokes (config + steps) | incompressible, projection (Chorin) on a staggered MAC grid with CFL step $\Delta t\le\text{cfl\_safety}\cdot\min(\Delta x/|u|_{max},\ \Delta x^2/4\nu)$ | `NavierStokesSimConfig`, `ns2d_step` |

```vetra
$cls: "StructuresAndFlow" {
    $mtd: "beam_deflection"(float64 force_N, float64 length_m, float64 E_Pa, float64 I_m4, BeamCase case) -> Result[float64, MechanicsError];
    $mtd: "euler_buckling_load"(float64 E_Pa, float64 I_m4, float64 length_m, float64 K_factor) -> Result[float64, MechanicsError];
    $mtd: "mohr_2d"(float64 sx, float64 sy, float64 txy) -> (float64 s1, float64 s2, float64 theta_p_rad, float64 tau_max);
    $mtd: "lifting_line_cl"(float64 alpha_rad, float64 a0_per_rad, float64 aspect_ratio, float64 oswald_e) -> Result[float64, MechanicsError];
    $mtd: "drag_force"(float64 rho, float64 speed, float64 cd, float64 area) -> float64;
    $mtd: "ns2d_step"(&NavierStokesSimConfig cfg, &$arr[float64] u, &$arr[float64] v, &$arr[float64] p, float64 dt_s) -> Result[$void, MechanicsError];
}
$enum: BeamCase { CantileverEndLoad, SimplySupportedCenterLoad, SimplySupportedUdl, CantileverUdl }
```

---

# 17. ERROR MODEL, EXECUTION CLASSES, EDGE CASES, THREAD-SAFETY & TESTING, `$export`

## 17.1 Error model

```vetra
@error_band("E12480..E12499")
$enum: MechanicsError : uint16 {
    ERR_MECH_SINGULAR_INERTIA                = 12480,    # legacy SingularInertiaMatrix
    ERR_MECH_SHOCK_DETACHMENT                = 12481,    # legacy SubsonicShockDetachment (M1 < 1)
    ERR_MECH_VON_MISES_PLASTIC_COLLAPSE      = 12482,    # legacy VonMisesPlasticCollapse (sigma_v >= yield)
    ERR_MECH_CONSTRAINT_RANK_DEFICIENT       = 12483,    # legacy ConstraintJacobianRankDeficient
    ERR_MECH_INVALID_PARAMETER               = 12484,    # NaN/negative mass, e outside [0,1], SUVAT with != 3 knowns
    ERR_MECH_NO_REAL_SOLUTION                = 12485,    # negative discriminant, Lambert below minimum TOF
    ERR_MECH_DEGENERATE                      = 12486,    # division by zero velocity/accel in closed form
    ERR_MECH_SHOCK_DETACHED                  = 12487,    # oblique shock: theta > theta_max
    ERR_MECH_NO_CONVERGENCE                  = 12488,    # Kepler/Lambert/RATTLE iteration limit
    ERR_MECH_SUPERLUMINAL                    = 12489,    # |v| >= c in relativistic API with Result
    ERR_MECH_DIMENSION_MISMATCH              = 12490     # q/qd/tau length != DoF
}
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MechanicsError` -> `@error_band("E12480..E12499")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The bare legacy variant names (`SingularInertiaMatrix`, `SubsonicShockDetachment`, ...) are retired in favour of the `ERR_MECH_*` names above (same codes E12480-E12483 in the same order).

## 17.2 Execution classes

| API group | Class | Complexity | Memory |
| :--- | :--- | :--- | :--- |
| Closed-form kinematics, inertia constructors, shock/isentropic/Lamé, Hohmann | `COMPUTE` | $O(1)$ | stack |
| `solve_kepler_equation`, `lambert_solve`, `propagate_twobody` | `COMPUTE` | $O(1)$ bounded iterations (<= 8 / 12 / 50) | stack |
| RNEA/CRBA/ABA | `COMPUTE` | as in Section 15 | tree workspace `$tier0_cache`, `O(n^2)` for CRBA |
| `euler_lagrange_solve`, `hamiltonian_symplectic_solve`, `MultibodyWorld::step` | `COMPUTE` (single call) | $O(\text{steps}\cdot n^3)$ worst | `$tier0_cache` for states, `$tier2_dram` for stored trajectories |
| `*_async`, `MultibodyWorld::run_async` | `ASYNC` (`$handle[Result[...]]`, completes via `$intr_cycle`) | as sync twin | yields every 256 steps |
| SYNC-GATE | none | - | - |

## 17.3 Edge cases

| Condition / Operation | Behaviour / `MechanicsError` | Notes |
| :--- | :--- | :--- |
| `normal_shock_jump(M1 < 1.0)` | `Err(MechanicsError::ERR_MECH_SHOCK_DETACHMENT)` | Normal shocks require supersonic upstream `M1 >= 1.0`; `M1 == 1.0` returns the identity relations (ratios 1) |
| `lorentz_factor(v >= C_LIGHT)` | Returns `+Inf` (for `v == c`) or `NaN` (superluminal); `relativistic_kinematics` returns plain tuple with the same semantics, `Result` variants return `ERR_MECH_SUPERLUMINAL` | Physical domain is `0 <= v < C_LIGHT` |
| `euler_rigid_angular_accel` with non-SPD `I_body` | `Err(ERR_MECH_SINGULAR_INERTIA)` | Inertia tensor must be symmetric positive-definite and satisfy the triangle inequality of principal moments ($I_1+I_2\ge I_3$ etc.) |
| `suvat_solve` with `!= 3` knowns | `Err(ERR_MECH_INVALID_PARAMETER)` | |
| `rocket_delta_v` with `mf <= 0` or `m0 < mf` | `Err(ERR_MECH_INVALID_PARAMETER)` | `m0 == mf` returns 0 |
| `hohmann_transfer_delta_v` with `r1 == r2` | returns `(0,0,pi*sqrt(r^3/mu))` (zero burns) | `r <= 0` -> `ERR_MECH_INVALID_PARAMETER` |
| Quaternion with `|q| != 1` (tolerance 1e-9) | normalised, not rejected | all quaternion APIs normalise inputs and return unit outputs |
| `analyze_cauchy_stress_3d` with asymmetric `sigma` | symmetrised $(\sigma+\sigma^T)/2$ (informational only; no diagnostic code allocated) | |
| `isotropic_lame_moduli` with `nu == 0.5` | `Err(ERR_MECH_DEGENERATE)` (incompressible: $\lambda,K\to\infty$) | |
| `solve_kepler_equation` with $e\to1^-$ | converges via Halley with safeguarded bisection fallback (iterations up to 50) | |
| Oblique shock beyond detachment | `Err(ERR_MECH_SHOCK_DETACHED)` | |

## 17.4 Thread-safety, determinism and numerics

`KinematicsEngine`, `RotationalMechanics`, `OrbitalMechanics`, `StructuresAndFlow` and `ContinuumAndCompressibleSolver` are stateless & `$sync`-safe; symplectic integration buffers live in `$vmem.$tier0_cache` (spilling to `$tier2_dram` above 256 KiB). `ArticulatedTree` is immutable after `build` and `$sync`-safe for read (RNEA/CRBA/ABA take per-call workspaces); `MultibodyWorld` is single-owner. Symplectic integration is deterministic: fixed step order and fixed-order reductions give bitwise-identical trajectories on x86-64 and ARM64 in strict float mode (FMA contraction disabled across the force summation; enable `$fast_math` only for throughput benchmarks).

## 17.5 Tests and benchmarks

```vetra
$test: "science_mechanics_suvat_and_shock_smoke" {
    $var: SuvatResult s <- KinematicsEngine::suvat_solve(None, Some(0.0), None, Some(2.0), Some(5.0)).unwrap();
    assert_true(abs(s.v_final - 10.0) < 1e-12);
    assert_true(abs(s.s_disp - 25.0) < 1e-12);
    assert_true(ContinuumAndCompressibleSolver::normal_shock_jump(0.8, 1.4).is_err());
}

$test: "science_mechanics_normal_shock_mach2_reference" {
    NormalShockRelations r <- ContinuumAndCompressibleSolver::normal_shock_jump(2.0, 1.4).unwrap();
    assert_true(abs(r.mach_downstream_M2 - 0.57735) < 1e-5);
    assert_true(abs(r.pressure_ratio_p2_p1 - 4.5) < 1e-12);
    assert_true(abs(r.density_ratio_rho2_rho1 - 8.0/3.0) < 1e-12);
}

$test: "science_mechanics_hohmann_leo_geo" {
    (float64 dv1, float64 dv2, float64 tt) <- KinematicsEngine::hohmann_transfer_delta_v(6.678e6, 4.2164e7, 3.986004418e14).unwrap();
    assert_true(abs(dv1 - 2426.0) < 5.0);
    assert_true(abs(dv2 - 1467.0) < 5.0);
}

$test: "science_mechanics_kepler_roundtrip" {
    float64 E <- OrbitalMechanics::solve_kepler_equation(1.0, 0.6).unwrap();
    assert_true(abs(E - 0.6 * sin(E) - 1.0) < 1e-14);
}

$test: "science_mechanics_rnea_crba_consistency" {
    # tau(qdd) - tau(0) == M(q) qdd for a random 6-DoF chain
    ArticulatedTree t <- ArticulatedTree::build(&make_chain(6)).unwrap();
    $arr[float64] q <- random_vec(6, 1); $arr[float64] qdd <- random_vec(6, 2); $arr[float64] z <- zeros(6);
    $arr[float64] a <- t.inverse_dynamics_rnea(&q, &z, &qdd).unwrap();
    $arr[float64] b <- t.inverse_dynamics_rnea(&q, &z, &z).unwrap();
    Mat[float64] m <- t.mass_matrix_crba(&q).unwrap();
    assert_true(norm_inf(sub(sub(a, b), matvec(m, &qdd))) < 1e-10);
}

$bench: "kepler_halley_solve"(iterations: 50_000_000, warmup: 200_000) {
    black_box(OrbitalMechanics::solve_kepler_equation(1.0, 0.6));
}

$bench: "verlet_step_1k_bodies"(iterations: 20_000, warmup: 200) {
    black_box(ContinuumAndCompressibleSolver::symplectic_verlet_step(&pos_1k, &vel_1k, accel_1k, 1.0e-3));
}
```

## 17.6 Authoritative `$export` manifest

```vetra
$export: {
    SuvatResult, KinematicState3D, KinematicsEngine, RotationalMechanics, OrbitalMechanics, KeplerElements,
    AnalyticalMechanics, SymplecticIntegratorType, ContinuumElasticityTensor, NavierStokesSimConfig,
    ContinuumStressState, NormalShockRelations, ContinuumAndCompressibleSolver,
    JointKind, JointSpec, ArticulatedTree, MultibodyWorld, StructuresAndFlow, BeamCase,
    AerodynamicPolar, FractureMechanicsSpec, MechanicsError, $state_mech_system_uninitialized,
    $state_mech_kinematics_assembled, $state_mech_symplectic_verlet_step, $state_mech_constraint_projection, $state_mech_contact_impulse_resolve,
    $state_mech_energy_conserved_steady, $state_mech_singular_mass_fault, MultibodyDynamicsStateMachine, step_symplectic_multibody_pipeline
};
```

---

# 18. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.integrate` | `solve_ivp`, symplectic (none) | `$std::advmath::diff_eq` + `hamiltonian_symplectic_solve` |
| Python `scipy.spatial.transform` | `Rotation.from_quat`, `as_euler` | `quat_exp_step`, `euler_from_quat`; full rotation API in [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) |
| Python `astropy`/`poliastro`/`sgp4` | Kepler elements, Lambert, propagation | `OrbitalMechanics` (SGP4/TLE propagation: not provided) |
| Python `sympy.physics.mechanics` | `LagrangesMethod`, `KanesMethod` | `euler_lagrange_solve` (numeric autograd), symbolic derivation: not provided here |
| Python/C++ Pinocchio, RBDL | RNEA/CRBA/ABA | Section 15 `ArticulatedTree` |
| C++ Bullet/ODE/MuJoCo/Box2D | contact solvers, PGS | Section 12 PGS + `MultibodyWorld`; broad-phase/GJK collision detection: not provided (see geometry doc) |
| C++ Eigen `Geometry` | `Quaternion`, `AngleAxis` | quaternion helpers + `$std::linalg` |
| Java Apache Commons Math | `ode.nonstiff`, `geometry.euclidean.threed.Rotation` | `diff_eq`, quaternion helpers |
| Rust `nalgebra` / `rapier` | `UnitQuaternion`, rigid-body physics | quaternion helpers; physics engine: only the dynamics core (not a game engine) |
| Rust `uom` | typed units | `$std::science::units` `Quantity` |
| SPICE (NAIF) | ephemerides, frames | not provided (ephemeris data files out of scope) |
| Not provided | CFD solvers beyond MAC projection step, FEM mesh solvers, SGP4 | out of scope |

---

# 19. SCIENCE PACKAGE MEMBER: LIGHT, GEOMETRICAL & WAVE OPTICS, LENSES, MIRRORS & LASERS ($std::science::optics)

- **NOTE**: Member #6 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::optics`, pairing directly with [`$std::transforms`](../math/std-transforms-library.md) (`FFT2D` angular spectrum propagation) and [`$std::graphics`](../graphics-flow/std-graphics-library.md) (ray/path tracing & colorimetry).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution classes)**: closed-form optics (Snell, Fresnel, lens/mirror equations, ABCD products, Jones/Mueller algebra, transfer-matrix reflectance, Gaussian-beam `q` transforms, Zernike evaluation) is **pure compute**: class `COMPUTE` (neither `ASYNC` nor `SYNC-GATE`), `O(1)`..`O(layers)`. Grid propagation (`fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `nlse_split_step_fourier`, Zernike surface sampling) is `COMPUTE` up to `2^20` samples and otherwise has a `*_async` twin returning `$handle[Result[R, OpticsError]]` (completes via `$intr_cycle`, cancellable; the `$pl` coherent pipeline of Section 23 is `ASYNC`). This document has no `SYNC-GATE`.
- **NOTE (stmac)**: the machine of Section 23 uses the edge-list form (Form E) of [`state-machines.md`](../../conventions/state-machines.md) Section 20.6.1 with every state a `$struct: $state_*` (`E4001`).

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Geometrical optics (1.1 table/API; conventions, dispersion catalog, thick lens, aberrations in 2.3) | 5 | Worked examples |
| 2 | Wave optics (2.1 API, 2.2 Fresnel, polarization, thin-film design, Fabry-Perot, diffraction, angular spectrum; 2.3 geometrical supplement) | 6 | Fiber/nonlinear extensions, aliases |
| 3 | Gaussian beams, photonics | 7 | Errors, edge cases, execution classes |
| 4 | Coherent pipeline `$stmac` | 8 | Tests, benchmarks, migration table |

---

# 20. GEOMETRICAL OPTICS: LENSES, MIRRORS, ABCD MATRICES & ABERRATIONS (`$std::science::optics`)

## 20.1 Component Table and API

| Optical Component / Law | Equations & Mathematical Formulations | Key Capabilities |
| :--- | :--- | :--- |
| **Refraction, Reflection & Dispersion** | **Snell's Law** $n_1\sin\theta_1 = n_2\sin\theta_2$, Critical angle $\theta_c = \arcsin(n_2/n_1)$, **Sellmeier** $n^2(\lambda)=1+\sum \frac{B_i \lambda^2}{\lambda^2-C_i}$, Abbe number $V_d$ | `snell_refract`, `sellmeier_index`, `prism_minimum_deviation` |
| **Lenses & Mirrors Equations** | **Lensmaker's Eq** $\frac{1}{f}=(n-1)\left(\frac{1}{R_1}-\frac{1}{R_2}+\frac{(n-1)d}{n R_1 R_2}\right)$; **Thin/Thick Lens & Concave/Convex Mirror Eq** $\frac{1}{f}=\frac{1}{d_o}+\frac{1}{d_i}$, Magnification $M = -\frac{d_i}{d_o}$ | `lensmaker_focal_length`, `thin_lens_image`, `spherical_mirror_image`, `achromatic_doublet` |
| **`ABCD` Ray Transfer Matrices** | $2\times 2$ paraxial matrices (`free_space`, `thin_lens`, `curved_mirror`, `dielectric_interface`, `thick_lens`, `grin`) + Cavity stability $0 \le \frac{A+D+2}{4} \le 1$ | `AbcdRayMatrix::chain`, `propagate_ray`, `cavity_is_stable` |
| **Primary Seidel Aberrations** | Third-order Spherical, Coma, Astigmatism, Petzval Field Curvature & Distortion sums | `seidel_aberration_sums` |

# 21. WAVE / PHYSICAL OPTICS: FRESNEL, POLARIZATION, DIFFRACTION & GAUSSIAN BEAMS

## 21.1 Summary and API

- **Fresnel Reflection & Transmission**: Amplitude/power $(r_s, r_p, R_s, R_p, T_s, T_p)$, **Brewster's Angle** $\theta_B = \arctan(n_2/n_1)$, Total Internal Reflection evanescent phase shift.
- **Polarization Calculus**: $2\times 1$ / $2\times 2$ **Jones** & $4\times 1$ / $4\times 4$ **Mueller–Stokes** matrices (`LinearPolarizer`, `HalfWavePlate`, `QuarterWavePlate`, `FaradayRotator`).
- **Interference & Thin Films**: Young's Double Slit, Characteristic $2\times 2$ **Thin-Film Transfer Matrix (`ThinFilmStack`)** for multi-layer AR/HR dielectric coatings, and **Fabry–Pérot Étalon** (Airy function, Free Spectral Range $\text{FSR}$, Finesse $\mathcal{F}$, Resolving power).
- **Diffraction & Gaussian Laser Beams**: **Fraunhofer** (Slit, Grating, Circular **Airy Disk** $\theta = 1.22\lambda/D$), **Fresnel Angular Spectrum Propagation (`FFT2D`)**, and Complex $q$-Parameter **Gaussian Beam** propagation ($q_2 = \frac{Aq_1+B}{Cq_1+D}$, waist $w_0$, Rayleigh range $z_R$, Gouy phase), plus Fiber $NA$ / $V$-number!

```vetra
$struct: AbcdRayMatrix {
    Mat[float64] m_2x2;
    $mtd: "free_space"(float64 d_m, float64 n <- 1.0) -> AbcdRayMatrix;
    $mtd: "thin_lens"(float64 f_m) -> AbcdRayMatrix;
    $mtd: "curved_mirror"(float64 R_m) -> AbcdRayMatrix;
    $mtd: "dielectric_interface"(float64 n1, float64 n2, float64 R_m <- f64::INFINITY) -> AbcdRayMatrix;
    $mtd: "chain"(&$arr[AbcdRayMatrix] elements) -> AbcdRayMatrix;
    $mtd: "cavity_is_stable"() -> bool;
}

$struct: EtalonMetrics { float64 fsr_hz; float64 finesse; float64 fwhm_hz; float64 max_transmission; }
$struct: GaussianBeam  { float64 wavelength_m; cmplx-float64 q_param; float64 waist_w0_m; float64 rayleigh_zr_m; }

$cls: "GeometricalOptics" {
    $mtd: "snell_refract"(float64 n1, float64 n2, float64 theta1_rad) -> (bool tir, float64 theta2_rad);
    $mtd: "lensmaker_focal_length"(float64 n_lens, float64 R1_m, float64 R2_m, float64 thickness_d_m <- 0.0, float64 n_med <- 1.0) -> float64;
    $mtd: "thin_lens_image"(float64 f_m, float64 do_m) -> (float64 di_m, float64 magnification_m);
    $mtd: "spherical_mirror_image"(float64 radius_R_m, float64 do_m) -> (float64 di_m, float64 focal_f_m, float64 magnification_m);
    $mtd: "sellmeier_index"(float64 wavelength_um, Arr[float64:3] B, Arr[float64:3] C) -> float64;
}

$cls: "WaveOptics" {
    $mtd: "fresnel_reflectance"(float64 n1, float64 n2, float64 theta_i_rad) -> (float64 Rs, float64 Rp, float64 brewster_rad);
    $mtd: "fabry_perot"(float64 reflectivity_R, float64 gap_m, float64 n_gap, float64 lambda_m) -> EtalonMetrics;
    $mtd: "thin_film_reflectance"(&$arr[(float64 n, float64 thick_m)] layers, float64 lambda_m, float64 theta0_rad <- 0.0) -> (float64 Rs, float64 Rp);
    $mtd: "fresnel_angular_spectrum_2d"(&Mat[cmplx-float64] field_u0, float64 dx_m, float64 lambda_m, float64 prop_z_m) -> Mat[cmplx-float64];
    $mtd: "propagate_gaussian_beam"(GaussianBeam beam, &AbcdRayMatrix sys) -> GaussianBeam;
}

$export: {
    AbcdRayMatrix, EtalonMetrics, GaussianBeam, GeometricalOptics,
    WaveOptics, SellmeierMaterial, GaussianBeamqParam, FiberOpticChannel,
    ThinFilmMultilayer, NonlinearSusceptibility, ZernikeWavefront, OpticsError,
    $state_optics_source_uninitialized, $state_optics_abcd_ray_tracing, $state_optics_diffraction_propagating, $state_optics_jones_mueller_polarizing,
    $state_optics_thin_film_interfering, $state_optics_focal_plane_converged, $state_optics_tir_evanescent_fault, OpticalPropagationStateMachine,
    trace_coherent_optical_pipeline
};
```


## 21.3 Geometrical Supplement: Conventions, Dispersion Catalog, Thick Lenses and Aberrations

**Sign convention** (Cartesian, "real is positive"): light travels left to right; object distance `do > 0` in front of the element, image distance `di > 0` behind it for a real image; surface radius `R > 0` when the centre of curvature lies to the right of the vertex; thin lens `1/f = 1/do + 1/di`, magnification `M = -di/do` (`M < 0` inverted); mirror `1/f = 1/do + 1/di`, `f = R/2` (concave `R < 0` in this left-to-right convention: use `spherical_mirror_image(R, do)` which takes the *magnitude convention* `R > 0` concave, documented per call); Newton form `x x' = f^2`. Vector refraction (3D Snell) with unit incident direction `d`, unit surface normal `n` (pointing against `d`, `cos(i) = -n . d`), `eta = n1/n2`: `t = eta d + (eta cos(i) - sqrt(1 - eta^2 (1 - cos^2 i))) n`, reflected `r = d + 2 cos(i) n`; a negative radicand means total internal reflection.

**Dispersion models.** Cauchy `n(lambda) = A + B/lambda^2 + C/lambda^4` (visible, normal dispersion only); Sellmeier as above. Catalog oracles (lambda in um): N-BK7 `B = (1.03961212, 0.231792344, 1.01046945)`, `C = (0.00600069867, 0.0200179144, 103.560653)`: `n_d(0.5876) = 1.5168`, Abbe `V_d = (n_d - 1)/(n_F - n_C) = 64.17`; fused silica (Malitson) `B = (0.6961663, 0.4079426, 0.8974794)`, `C = (0.00467914826, 0.0135120631, 97.9340025)`: `n_d = 1.4585`, `V_d = 67.8`. Group index `n_g = n - lambda dn/dlambda`; GVD `beta_2 = lambda^3/(2 pi c^2) d^2n/dlambda^2`. Prism minimum deviation `n = sin((A + delta_min)/2)/sin(A/2)`.

**Thick lens cardinal points.** Focal length `1/f = (n - 1)(1/R1 - 1/R2 + (n - 1) d/(n R1 R2))`; principal-plane offsets from the vertices `h1 = -f (n - 1) d/(R2 n)`, `h2 = -f (n - 1) d/(R1 n)`; back focal distance `bfd = f (1 - (n - 1) d/(n R1))`. In ABCD form the thick lens is `refraction(R1) * translation(d/n) * refraction(R2)` and `f = -1/C`.

**Aberrations.** Third-order (Seidel) sums `S_I` (spherical), `S_II` (coma), `S_III` (astigmatism), `S_IV` (Petzval), `S_V` (distortion) from marginal/chief paraxial ray heights `y, y_bar` and angles; thin-lens longitudinal chromatic aberration `delta f = -f/V`; **achromatic doublet** (two thin lenses in contact): `phi_1 + phi_2 = phi`, `phi_1/V_1 + phi_2/V_2 = 0`, hence `phi_1 = phi V_1/(V_1 - V_2)`, `phi_2 = -phi V_2/(V_1 - V_2)` (crown/flint, `V_1 > V_2`). Diffraction limit: Airy first dark ring radius `r = 1.22 lambda f/D = 1.22 lambda N_f` (`N_f = f/D`), 83.8 % of the energy inside; Rayleigh resolution = that radius; depth of focus `+-2 lambda N_f^2`.

```vetra
$cls: "DispersionCatalog" {
    # COMPUTE; read-only glass table, $sync-safe
    $mtd: "glass"(&$string name) -> Result[SellmeierMaterial, OpticsError];                         # N-BK7, FusedSilica, BAF10, SF11, N-SF6, Sapphire, Si, Ge, CaF2, ...
    $mtd: "cauchy_index"(float64 A, float64 B_um2, float64 C_um4, float64 wavelength_um) -> float64;
    $mtd: "abbe_number"(&SellmeierMaterial m) -> float64;                                           # (n_d - 1)/(n_F - n_C), d 587.56, F 486.13, C 656.27 nm
    $mtd: "prism_minimum_deviation"(float64 apex_rad, float64 n) -> float64;
    $mtd: "gvd_beta2"(&SellmeierMaterial m, float64 wavelength_um) -> float64;                      # s^2/m
}

$struct: ThickLensCardinal { float64 f_m; float64 bfd_m; float64 ffd_m; float64 h1_m; float64 h2_m; }

$cls: "ThickLensEngine" {
    $mtd: "cardinal_points"(float64 n, float64 R1_m, float64 R2_m, float64 thickness_m, float64 n_med <- 1.0) -> Result[ThickLensCardinal, OpticsError];
    $mtd: "achromatic_doublet"(float64 total_power_diopter, float64 V1, float64 V2) -> Result[(float64 phi1, float64 phi2), OpticsError];
    $mtd: "refract_vector"(Arr[float64:3] d, Arr[float64:3] normal, float64 n1, float64 n2) -> (bool tir, Arr[float64:3] t);
    $mtd: "reflect_vector"(Arr[float64:3] d, Arr[float64:3] normal) -> Arr[float64:3];
    $mtd: "seidel_sums"(&$arr[OpticalSurface] surfaces, float64 marginal_h, float64 chief_hbar) -> Arr[float64:5];
    $mtd: "airy_pattern"(float64 x) -> float64;                                                     # (2 J1(x)/x)^2, x = pi D sin(theta)/lambda
}

$struct: OpticalSurface { float64 radius_m; float64 n_after; float64 thickness_to_next_m; float64 conic <- 0.0; }
```

---

## 21.2 Formulas, Conventions and Oracles

- **Fresnel amplitudes** (`theta_t` from Snell): `r_s = (n1 cos(i) - n2 cos(t))/(n1 cos(i) + n2 cos(t))`, `r_p = (n2 cos(i) - n1 cos(t))/(n2 cos(i) + n1 cos(t))`, `t_s = 2 n1 cos(i)/(n1 cos(i) + n2 cos(t))`, `t_p = 2 n1 cos(i)/(n2 cos(i) + n1 cos(t))`; power `R = |r|^2`, `T = (n2 cos(t))/(n1 cos(i)) |t|^2`, `R + T = 1`. Normal incidence `R = ((n1 - n2)/(n1 + n2))^2` (air/glass 1.5: 4.0 %); Brewster `tan(theta_B) = n2/n1` (56.31 deg for 1.5; `R_p = 0` there); critical angle glass-to-air 41.81 deg; beyond it `r_s`, `r_p` have unit modulus and a phase shift (Fresnel rhomb: 45 deg per reflection at the optimum angle for `n = 1.5`).
- **Polarization**: Jones vector `[E_x, E_y]`; Jones matrices: horizontal polarizer `[[1,0],[0,0]]`, half-wave plate (fast axis horizontal) `[[1,0],[0,-1]]`, quarter-wave plate `e^(-i pi/4) [[1,0],[0,i]]`, rotation `J(theta) = R(theta) J R(-theta)`, Faraday rotator `R(beta)`. Malus `I = I_0 cos^2(theta)`. Stokes `S = (I, Q, U, V)`, degree of polarization `sqrt(Q^2 + U^2 + V^2)/I` (1 for pure states); Mueller matrices act on `S`; ideal horizontal polarizer `0.5 [[1,1,0,0],[1,1,0,0],[0,0,0,0],[0,0,0,0]]`. Conversion `Jones -> Mueller` via `M = A (J (x) J*) A^-1`.
- **Thin-film transfer matrix** (Abeles): layer `j` with phase thickness `delta_j = 2 pi n_j d_j cos(theta_j)/lambda` has characteristic matrix `[[cos(delta), i sin(delta)/eta], [i eta sin(delta), cos(delta)]]`, `eta = n cos(theta)` (s/TE) or `n/cos(theta)` (p/TM), complex `n = n + i k` for absorbing films; `[B, C]^T = M_1 .. M_N [1, eta_s]^T`, `r = (eta_0 B - C)/(eta_0 B + C)`, `R = |r|^2`, `T = 4 eta_0 Re(eta_s)/|eta_0 B + C|^2`, `A = 1 - R - T`. Quarter-wave single-layer AR coating is exact (`R = 0`) when `n_f = sqrt(n_0 n_s)`; at design wavelength `R = ((n_0 n_s - n_f^2)/(n_0 n_s + n_f^2))^2` (MgF2 `n_f = 1.38` on N-BK7 `1.518`: 1.275 %). Quarter-wave high-reflector `(HL)^N`: `R = ((n_0 n_L^(2N) - n_s n_H^(2N))/(n_0 n_L^(2N) + n_s n_H^(2N)))^2` and stop-band half-width `delta lambda/lambda = (4/pi) asin((n_H - n_L)/(n_H + n_L))`.
- **Fabry-Perot** (Airy): `T(delta) = 1/(1 + F sin^2(delta/2))`, `delta = 4 pi n L cos(theta)/lambda`, coefficient of finesse `F = 4R/(1 - R)^2`, reflective finesse `N_R = pi sqrt(R)/(1 - R)`, `FSR = c/(2 n L cos(theta))` (frequency), `FWHM = FSR/N_R`, resolving power `lambda/delta lambda = m N_R`, peak transmission `T_max = 1` for lossless identical mirrors (with mirror absorption `A` per surface: `(1 - A/(1 - R))^2`). Oracle: `R = 0.96`, `L = 5 mm`, `n = 1`: `N_R = 76.95`, `FSR = 29.979 GHz`, `FWHM = 0.3896 GHz`.
- **Diffraction**: single slit `I(theta) = I_0 sinc^2(pi a sin(theta)/lambda)` (`sinc(x) = sin(x)/x`, first zero at `a sin(theta) = lambda`); `N`-slit grating `I = I_0 [sinc^2(beta)] [sin(N gamma)/(N sin gamma)]^2`, `beta = pi a sin(theta)/lambda`, `gamma = pi d sin(theta)/lambda`; grating equation `d (sin theta_m - sin theta_i) = m lambda`, resolving power `R = m N`, free spectral range `lambda/m`; Young fringe spacing `lambda L/d`; circular aperture `I = I_0 (2 J1(x)/x)^2`, `x = pi D sin(theta)/lambda`, first zero `x = 3.8317` (`theta = 1.22 lambda/D`); Fresnel number `N_F = a^2/(lambda z)`, Fraunhofer for `N_F << 1`; Talbot distance `z_T = 2 d^2/lambda`.
- **Angular-spectrum propagation** (scalar, exact for the Helmholtz equation): `U(x, y, z) = F^-1{ F{U_0} H }`, `H(f_x, f_y) = exp(i 2 pi z sqrt(1/lambda^2 - f_x^2 - f_y^2))` for `f_x^2 + f_y^2 < 1/lambda^2`, evanescent decay otherwise. Sampling criterion to avoid wrap-around aliasing of the transfer function (Matsushima-Shimobaya band limit): limit the spectrum to `|f| <= 1/(lambda sqrt(1 + (2 z/L)^2))` where `L = N dx`; `propagate` applies this limit when `band_limited = true` (default) and otherwise reports `ERR_OPT_PROPAGATION_SAMPLING_VIOLATION` if `z > N dx^2/lambda` (the Fresnel-ringing threshold). Fraunhofer: `U(x', y') ~ (e^(i k z)/(i lambda z)) e^(i k (x'^2 + y'^2)/(2 z)) F{U_0}(x'/(lambda z), y'/(lambda z))` with output pixel `lambda z/(N dx)`.
- **Gaussian beam relations**: `z_R = pi w_0^2 n/lambda`, `w(z) = w_0 sqrt(1 + (z/z_R)^2)`, `R(z) = z (1 + (z_R/z)^2)`, divergence `theta = lambda/(pi n w_0)`, Gouy `zeta = atan(z/z_R)`, M^2 beams: `w_0 theta = M^2 lambda/pi`. Oracle: `lambda = 632.8 nm`, `w_0 = 0.5 mm`: `z_R = 1.2411 m`, `theta = 0.4029 mrad`, `w(z_R) = sqrt2 w_0`. Cavity eigenmode (two-mirror, stable `0 <= g1 g2 <= 1`): `w_0^2 = (lambda L/pi) sqrt(g1 g2 (1 - g1 g2)/(g1 + g2 - 2 g1 g2)^2)`.
- **Radiometry link**: luminous efficacy `K_m = 683 lm/W` at 555 nm (`V(lambda)` CIE 1931 photopic); irradiance `E = P/A`, Poynting `I = 0.5 c n eps_0 |E|^2`; colorimetry and ray/path-traced transport are in [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md).

```vetra
$struct: JonesVector { cmplx-float64 ex; cmplx-float64 ey; }
$struct: StokesVector { float64 i; float64 q; float64 u; float64 v; $fn:"dop"() -> float64; }

$cls: "PolarizationEngine" {
    # All COMPUTE, O(1). Jones matrices are 2x2 Mat[cmplx-float64]; Mueller 4x4 Mat[float64]
    $mtd: "polarizer"(float64 theta_rad) -> Mat[cmplx-float64];
    $mtd: "waveplate"(float64 retardance_rad, float64 fast_axis_rad) -> Mat[cmplx-float64];       # pi = HWP, pi/2 = QWP
    $mtd: "rotator"(float64 angle_rad) -> Mat[cmplx-float64];
    $mtd: "apply_jones"(&Mat[cmplx-float64] J, &JonesVector e) -> JonesVector;
    $mtd: "jones_to_mueller"(&Mat[cmplx-float64] J) -> Mat[float64];
    $mtd: "stokes_of"(&JonesVector e) -> StokesVector;
    $mtd: "apply_mueller"(&Mat[float64] M, &StokesVector s) -> Result[StokesVector, OpticsError];   # ERR_OPT_INVALID_STOKES when the result is unphysical beyond 1e-9
    $mtd: "mueller_polarizer"(float64 theta_rad) -> Mat[float64];
    $mtd: "malus"(float64 i0, float64 theta_rad) -> float64;
}

$cls: "DiffractionEngine" {
    # closed forms COMPUTE O(1); grid methods COMPUTE <= 2^20 samples else _async
    $mtd: "single_slit_intensity"(float64 slit_a_m, float64 lambda_m, float64 theta_rad) -> float64;
    $mtd: "grating_orders"(float64 pitch_d_m, float64 lambda_m, float64 theta_i_rad) -> $arr[(i32 order, float64 theta_rad)];
    $mtd: "circular_aperture_airy"(float64 diameter_m, float64 lambda_m, float64 theta_rad) -> float64;
    $mtd: "fraunhofer_fft"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m) -> Result[(Mat[cmplx-float64] u, float64 dx_out_m), OpticsError];
    $mtd: "propagate"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m, bool band_limited <- true, bool propagating_only <- false) -> Result[Mat[cmplx-float64], OpticsError];
    $async $mtd: "propagate_async"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m, bool band_limited, &CancelToken cancel) -> Result[Mat[cmplx-float64], OpticsError];
    $mtd: "fresnel_number"(float64 aperture_radius_m, float64 lambda_m, float64 z_m) -> float64;
}

$cls: "ThinFilmDesign" {
    $mtd: "quarter_wave_thickness"(float64 lambda_m, float64 n) -> float64;
    $mtd: "ideal_single_layer_index"(float64 n0, float64 ns) -> float64;                           # sqrt(n0 ns)
    $mtd: "bragg_reflectance"(float64 n0, float64 nh, float64 nl, float64 ns, u32 pairs) -> float64;
    $mtd: "bragg_stopband_halfwidth_rel"(float64 nh, float64 nl) -> float64;
    $mtd: "etalon_transmission"(float64 reflectivity_R, float64 delta_rad) -> float64;             # Airy function
}

$cls: "GaussianBeamTools" {
    $mtd: "from_waist"(float64 wavelength_m, float64 w0_m, float64 n <- 1.0) -> GaussianBeamqParam;
    $mtd: "cavity_eigenmode"(&AbcdRayMatrix round_trip, float64 wavelength_m) -> Result[GaussianBeamqParam, OpticsError];     # ERR_OPT_CAVITY_UNSTABLE
    $mtd: "m_squared_waist"(float64 wavelength_m, float64 theta_half_rad, float64 m2) -> float64;
}
```

---

---

# 22. GAUSSIAN BEAMS, THIN-FILM INTERFERENCE, NONLINEAR OPTICS & ZERNIKE ABERRATIONS (`$std::science::optics::photonics`)

## 22.1 Complex $q$-Parameter Gaussian Beams, Sellmeier Dispersion & Thin-Film Coatings
- **Complex Gaussian Beam Propagation (`GaussianBeamqParam`)**: Complex beam parameter $1/q(z) = 1/R(z) - i \lambda / (\pi n w^2(z))$, Kogelnik $ABCD$ law $q_{\text{out}} = (A q_{\text{in}} + B)/(C q_{\text{in}} + D)$, Gouy phase shift $\zeta(z) = \arctan(z/z_R)$, and Hermite–Gaussian ($\text{HG}_{mn}$) / Laguerre–Gaussian ($\text{LG}_{pl}$ orbital angular momentum) modes.
- **Sellmeier Chromatic Dispersion & Thin-Film Transfer Matrix (`ThinFilmMultilayer`)**: 3-term Sellmeier refractive index $n^2(\lambda) = 1 + \sum_{k=1}^3 \frac{B_k \lambda^2}{\lambda^2 - C_k}$, group velocity dispersion (`GVD` $\beta_2$), and Abeles $2\times 2$ characteristic transfer-matrix method (`TMM`) for multi-layer dielectric Bragg mirrors and anti-reflection (`AR`) coatings.
- **Zernike Wavefront Aberrations & Nonlinear Optics**: Noll/ANSI Zernike polynomials $Z_n^m(\rho, \theta)$, Strehl ratio $S \approx \exp(-\sigma_\phi^2)$, $\chi^{(2)}$ Second-Harmonic Generation (`SHG`) coupled-wave equations, and $\chi^{(3)}$ Kerr self-phase modulation (`SPM`) / Nonlinear Schrödinger Equation (`NLSE`) split-step Fourier solver.

```vetra
$enum: PolarizationBasis { LinearHV, DiagonalAD, CircularRL }
@error_band("E12500..E12519")
$enum: OpticsError : u16 {
    ERR_OPT_TOTAL_INTERNAL_REFLECTION_TRAP = 12500,   # legacy TotalInternalReflectionTrap: n1 sin(theta) > n2 where a transmitted ray is required
    ERR_OPT_EVANESCENT_MODE_CUTOFF         = 12501,   # legacy EvanescentModeCutoff: spatial frequency beyond 1/lambda in a propagating-only request
    ERR_OPT_SELLMEIER_RESONANCE_POLE       = 12502,   # legacy SellmeierResonancePole: lambda^2 == C_k
    ERR_OPT_SELF_FOCUSING_COLLAPSE         = 12503,   # legacy SelfFocusingCollapse: peak power above P_cr in NLSE with no saturation
    ERR_OPT_COLLIMATED_OBJECT_AT_FOCUS     = 12504,   # do == f (strict mode); permissive mode returns di = +inf
    ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE = 12505, # wavelength, waist or f-number <= 0
    ERR_OPT_UNKNOWN_GLASS                  = 12506,   # name not in the glass catalog
    ERR_OPT_INVALID_STOKES                 = 12507,   # I < sqrt(Q^2 + U^2 + V^2) beyond 1e-9 relative
    ERR_OPT_THIN_FILM_LAYER_INVALID        = 12508,   # thickness < 0, n <= 0 or k < 0
    ERR_OPT_ANGLE_OUT_OF_RANGE             = 12509,   # incidence angle outside [0, pi/2]
    ERR_OPT_PROPAGATION_SAMPLING_VIOLATION = 12510,   # angular-spectrum aliasing: dx too coarse for z (Section 2.2 criterion)
    ERR_OPT_ZERNIKE_ORDER_INVALID          = 12511,   # (n, m) with |m| > n or n - |m| odd, or order > 36
    ERR_OPT_CAVITY_UNSTABLE                = 12512,   # eigenmode requested for a cavity with |(A + D)/2| > 1
    ERR_OPT_DIMENSION_MISMATCH             = 12513,   # array/grid lengths inconsistent
    ERR_OPT_WOULD_BLOCK                    = 12514,   # synchronous grid call above 2^20 samples; use the _async twin
    ERR_OPT_CANCELLED                      = 12515    # CancelToken fired in an _async twin
}

$struct: SellmeierMaterial {
    $string glass_name;                     # e.g., "N-BK7", "FusedSilica"
    Arr[float64:3] coeff_B;
    Arr[float64:3] coeff_C_um2;
    $mtd: "refractive_index"(float64 wavelength_um) -> Result[float64, OpticsError];
    $mtd: "group_index"(float64 wavelength_um) -> float64;
}

$struct: GaussianBeamqParam {
    cmplx-float64 q_complex_m;
    float64 wavelength_m;
    float64 waist_w0_m;
    float64 rayleigh_range_zR_m;
    $mtd: "transform_abcd"(&Mat[float64] abcd_2x2) -> GaussianBeamqParam;
    $mtd: "spot_radius_at_z"(float64 z_m) -> float64;
    $mtd: "gouy_phase_rad"(float64 z_m) -> float64;
}

$struct: ThinFilmLayer {
    float64 refractive_index_n;
    float64 extinction_k <- 0.0;
    float64 thickness_m;
}

$struct: ThinFilmMultilayer {
    float64 n_incident;
    float64 n_substrate;
    $arr[ThinFilmLayer] layers;
}

$struct: ZernikeWavefront {
    u32 max_radial_order;
    $arr[float64] zernike_coeffs_waves;
    float64 rms_wavefront_error_waves;
    float64 strehl_ratio;
}

$cls: "PhotonicsWavefrontEngine" {
    $mtd: "thin_film_reflectance_transmittance"(&ThinFilmMultilayer stack, float64 wavelength_m, float64 theta_inc_rad, bool te_s_polarized <- true) -> (float64 R_power, float64 T_power, cmplx-float64 r_amp, cmplx-float64 t_amp);
    $mtd: "evaluate_zernike_wavefront"(&$arr[float64] coeffs_noll, float64 rho_norm, float64 theta_rad) -> float64;
    $mtd: "marechal_strehl_ratio"(float64 rms_opd_waves) -> float64;
    $mtd: "nlse_split_step_fourier"(&$arr[cmplx-float64] pulse_envelope_A, float64 length_m, float64 beta2_s2_m, float64 gamma_W_m, u32 z_steps <- 256u) -> $arr[cmplx-float64];
}
```

---

# 23. COHERENT WAVE-OPTICS PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_optics_source_uninitialized {
    u64 bench_id;
}

$struct: $state_optics_abcd_ray_tracing {
    u32 surface_index;
    GaussianBeamqParam current_beam_q;
}

$struct: $state_optics_diffraction_propagating {
    float64 propagation_z_m;
    float64 fresnel_number_nf;
}

$struct: $state_optics_jones_mueller_polarizing {
    Arr[cmplx-float64:2] jones_state;
    float64 degree_of_polarization;
}

$struct: $state_optics_thin_film_interfering {
    u32 layer_count;
    float64 net_transmittance;
}

$struct: $state_optics_focal_plane_converged {
    float64 airy_disk_radius_m;
    float64 strehl_ratio;
    float64 irradiance_peak_W_m2;
}

$struct: $state_optics_tir_evanescent_fault {
    OpticsError fault_reason;
    float64 incident_angle_rad;
}

# Edge-list form (Form E). ASYNC actor; active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "OpticalPropagationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_optics_source_uninitialized, $struct:$state_optics_abcd_ray_tracing,
        $struct:$state_optics_diffraction_propagating, $struct:$state_optics_jones_mueller_polarizing,
        $struct:$state_optics_thin_film_interfering, $struct:$state_optics_focal_plane_converged,
        $struct:$state_optics_tir_evanescent_fault
    ];
    $init: $struct:$state_optics_source_uninitialized;

    $transition: (from: $state_optics_source_uninitialized,     to: $state_optics_abcd_ray_tracing,          on: trigger);   # inject_laser_gaussian_waist
    $transition: (from: $state_optics_abcd_ray_tracing,         to: $state_optics_tir_evanescent_fault,      on: fault);     # snell_angle_exceeds_critical
    $transition: (from: $state_optics_abcd_ray_tracing,         to: $state_optics_thin_film_interfering,     on: clock);     # traverse_dielectric_coating_stack
    $transition: (from: $state_optics_thin_film_interfering,    to: $state_optics_jones_mueller_polarizing,  on: clock);     # apply_birefringent_waveplate
    $transition: (from: $state_optics_jones_mueller_polarizing, to: $state_optics_diffraction_propagating,   on: clock);     # launch_angular_spectrum_fft
    $transition: (from: $state_optics_diffraction_propagating,  to: $state_optics_focal_plane_converged,     on: clock);     # synthesize_psf_and_strehl
}

# Working set: fields in $vmem.$tier1_vram when the FFT runs on a GPU stream, else $tier2_dram; ABCD stage on the stack.
$pl: ($name <- "coherent_optics_pl"; $threading <- SIME; $pipelining <- serial; $issue_width <- 1) {
    $stage: 1 <- $fn:"paraxial_kogelnik_abcd"(&GaussianBeamqParam beam, &Mat[float64] system_abcd) -> GaussianBeamqParam {
        $ret beam.transform_abcd(system_abcd);          # q_out = (A q + B) / (C q + D)
    };
    $stage: 2 <- $fn:"angular_spectrum_fft_step"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m) -> Result[Mat[cmplx-float64], OpticsError] {
        # 2D FFT -> multiply by H(fx, fy) = exp(i 2 pi z sqrt(1/lambda^2 - fx^2 - fy^2)) -> 2D IFFT (Section 2.2)
        $ret WaveOptics::fresnel_angular_spectrum_2d(u0, dx_m, lambda_m, z_m);
    };
}

$fn: "trace_coherent_optical_pipeline"(&GaussianBeamqParam beam, &Mat[float64] system_abcd) -> Result[GaussianBeamqParam, OpticsError] {
    $pl: (serial, SIME) {
        $stage: "paraxial_kogelnik_abcd" {
            # Transform complex beam parameter q through ABCD optical train
        }
        $stage: "angular_spectrum_fft_step" {
            # 2D FFT -> Helmholtz phase screen H(fx,fy) -> 2D IFFT
        }
    }
    $ret Ok(beam.transform_abcd(&system_abcd));
}
```

---

# 24. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometricalOptics, PhotonicsWavefrontEngine,
    ThinFilmMultilayer, ThinFilmLayer
} $from "$std::science::optics";

$fn: "entry_optics_demo"() -> i32 {
    # 1. Quarter-wave MgF2 Anti-Reflection coating on N-BK7 glass at 550 nm
    ThinFilmMultilayer ar_coating <- ThinFilmMultilayer {
        n_incident: 1.0,
        n_substrate: 1.518,
        layers: [ThinFilmLayer { refractive_index_n: 1.38, extinction_k: 0.0, thickness_m: 550.0e-9 / (4.0 * 1.38) }]
    };
    (float64 R, float64 T, cmplx-float64 r, cmplx-float64 t) <- PhotonicsWavefrontEngine::thin_film_reflectance_transmittance(&ar_coating, 550.0e-9, 0.0, true);
    # Single-layer QW coating: R = ((n0 ns - nf^2) / (n0 ns + nf^2))^2 = ((1.518 - 1.9044)/(1.518 + 1.9044))^2 = 0.012746  (bare glass: 0.0422)
    assert_close(R, 0.012746, 1e-3, 0.0, "MgF2 QW AR reflectance");
    assert_close(R + T, 1.0, 1e-12, 0.0, "energy conservation (k = 0)");

    # 2. Maréchal Strehl ratio for lambda/14 RMS wavefront aberration (diffraction limit)
    float64 strehl <- PhotonicsWavefrontEngine::marechal_strehl_ratio(1.0 / 14.0);
    assert_close(strehl, 0.8175, 1e-3, 0.0, "exp(-(2 pi / 14)^2)");
    $ret 0;
}
```

---

# 25. FIBER / NONLINEAR EXTENSIONS, ALIASES & EXPORTS

```vetra
# Optical fiber modal/chromatic dispersion and attenuation channel descriptor
$struct: FiberOpticChannel {
    float64 core_radius_m;
    float64 n_core;
    float64 n_cladding;
    float64 numerical_aperture;
    float64 attenuation_db_per_km;
    float64 chromatic_dispersion_ps_per_nm_km;
    float64 length_m;
}

# Nonlinear optical susceptibility tensor summary (chi^(2), chi^(3), Kerr n2)
$struct: NonlinearSusceptibility {
    float64 chi2_pm_per_v;
    float64 chi3_m2_per_v2;
    float64 kerr_n2_m2_per_w;
    float64 two_photon_beta_m_per_w;
}

$cls: "FiberAndNonlinearOptics" {
    # V-number: V = (2 pi a / lambda) NA; single-mode iff V < 2.4048 (first zero of J0); approximate guided mode count V^2/2 (step index)
    $fn: "v_number"(float64 core_radius_m, float64 na, float64 wavelength_m) -> Result[float64, OpticsError] {
        if (core_radius_m <= 0.0 || na <= 0.0 || wavelength_m <= 0.0) {
            $ret Err(OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
        }
        $ret Ok((2.0 * 3.141592653589793 * core_radius_m / wavelength_m) * na);
    }

    # Self-phase modulation: phi_NL = (2 pi / lambda) n2 I L_eff
    $fn: "spm_nonlinear_phase"(&NonlinearSusceptibility chi, float64 intensity_w_per_m2, float64 effective_length_m, float64 wavelength_m) -> Result[float64, OpticsError] {
        if (wavelength_m <= 0.0 || effective_length_m < 0.0) {
            $ret Err(OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
        }
        $ret Ok((2.0 * 3.141592653589793 / wavelength_m) * chi.kerr_n2_m2_per_w * intensity_w_per_m2 * effective_length_m);
    }

    # Critical power for Kerr self-focusing: P_cr = 3.77 lambda^2 / (8 pi n0 n2)  (Marburger, Gaussian beam); fused silica at 1064 nm (n0 = 1.45, n2 = 2.2e-20 m^2/W): about 5.3 MW
    $fn: "critical_power_self_focusing"(float64 wavelength_m, float64 n0, float64 n2_m2_per_w) -> Result[float64, OpticsError];
    # Marcuse mode-field diameter: w = a (0.65 + 1.619 V^-1.5 + 2.879 V^-6), valid 1.2 < V < 2.4
    $fn: "mode_field_radius_marcuse"(float64 core_radius_m, float64 v) -> Result[float64, OpticsError];
    # Total attenuation in dB and linear transmittance for length L
    $fn: "fiber_transmittance"(&FiberOpticChannel ch) -> float64;
}
```

`GeometricalOptics` is the only class name used for the geometrical API (the earlier alias `GeometricWaveOptics` was removed; it never had a defined alias syntax).

---

# 26. ERRORS, EDGE CASES & EXECUTION CLASSES

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OpticsError` -> `@error_band("E12500..E12519")` (16 of 20 codes used: `E12500..E12515`; `E12516..E12519` free). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

| Condition / Edge Case | Behaviour / Error Variant | Complexity & Notes |
|---|---|---|
| `n1 * sin(theta_i) > n2` in `snell_refract` | returns `(tir = true, theta2 = NaN)`; `thin_film_reflectance_transmittance`/`fresnel_reflectance` report `R = 1`; strict callers get `ERR_OPT_TOTAL_INTERNAL_REFLECTION_TRAP` | `O(1)`; transition into `$state_optics_tir_evanescent_fault` |
| `lambda_um^2 == C_k` in Sellmeier | `ERR_OPT_SELLMEIER_RESONANCE_POLE` | `O(K)`; guards the absorption band pole |
| `do == f` in `thin_lens_image` | `ERR_OPT_COLLIMATED_OBJECT_AT_FOCUS` (strict) or `di = +inf`, `M = +-inf` (permissive) | `O(1)` |
| `wavelength <= 0`, `waist <= 0`, `f_number <= 0` | `ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE` | `O(1)` |
| angle outside `[0, pi/2]` | `ERR_OPT_ANGLE_OUT_OF_RANGE` | |
| angular-spectrum propagation with `dx > lambda z / (N dx)`-type aliasing (criterion in 2.2) | `ERR_OPT_PROPAGATION_SAMPLING_VIOLATION` | check is `O(1)` before the FFTs |
| angular spectrum components with `fx^2 + fy^2 > 1/lambda^2` | evanescent: multiplied by `exp(-2 pi z sqrt(fx^2 + fy^2 - 1/lambda^2))` (default) or `ERR_OPT_EVANESCENT_MODE_CUTOFF` when `propagating_only = true` | |
| `FresnelDiffraction` 2D FFT propagation | `O(N^2 log N)` | scratch in `$vmem.$tier0_cache` (tiles) / `$tier2_dram`, `$tier1_vram` on GPU |
| `eigenmode` of an unstable cavity | `ERR_OPT_CAVITY_UNSTABLE` | stability: `0 <= (A + D + 2)/4 <= 1` |
| Stokes with `I < sqrt(Q^2 + U^2 + V^2)` | `ERR_OPT_INVALID_STOKES` | tolerance `1e-9` relative |
| `critical power` exceeded in NLSE | `ERR_OPT_SELF_FOCUSING_COLLAPSE` when `strict_collapse = true`, otherwise returns the (diverging) field and sets a flag | |

| API group | Class | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| `snell_refract`, `lensmaker_focal_length`, `thin_lens_image`, `spherical_mirror_image`, `sellmeier_index`, `cauchy_index`, `abbe_number`, `prism_minimum_deviation` | `COMPUTE` | `O(1)` | registers |
| `AbcdRayMatrix::*`, `chain`, `cavity_*`, `propagate_gaussian_beam`, `GaussianBeamqParam::*` | `COMPUTE` | `O(1)` / `O(elements)` | stack |
| `fresnel_reflectance`, `thin_film_*`, Jones/Mueller `apply`/`compose`, `fabry_perot`, `slit/grating/airy` closed forms | `COMPUTE` | `O(1)` / `O(layers)` / `O(orders)` | stack |
| `fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `nlse_split_step_fourier`, `zernike_surface` | `COMPUTE` (<= `2^20` samples) / `_async` `ASYNC` | `O(N^2 log N)`, `O(steps N log N)` | `$tier2_dram` / `$tier1_vram` |
| `$stmac` / `$pl` coherent pipeline | `ASYNC`; state commit is the single SYNC-GATE CAS | n/a | state arena `$tier0_cache` |

- **Thread-Safety & Ownership**: `AbcdRayMatrix`, `GaussianBeam`, `SellmeierMaterial`, `FiberOpticChannel`, and `NonlinearSusceptibility` are immutable value structs safe to share across `$pl` threads. `ThinFilmMultilayer.layers` (`$arr[ThinFilmLayer]`) and `ZernikeWavefront.zernike_coeffs_waves` (`$arr[float64]`) are caller-owned; `PhotonicsWavefrontEngine` transfer-matrix and Zernike evaluations do not retain references beyond the call. The glass catalog is a read-only table (`$tier2_dram`, `$sync`-safe).
- **Numerics**: angles in radians, lengths in metres, wavelengths in metres except `sellmeier_index` (micrometres, as in published coefficient tables, so `lambda^2` and `C_k` are in um^2). Transfer matrices are accumulated left-to-right in a fixed order, so results are bit-identical across x86-64 and ARM64 for `Reproducibility::BitExact`; FFT-based propagation inherits the determinism rules of [`std-transforms-library.md`](../math/std-transforms-library.md) Section 22.4.

---

# 27. TESTS, BENCHMARKS & MIGRATION TABLE

```vetra
$import: {
    GeometricalOptics, WaveOptics, PhotonicsWavefrontEngine, FiberAndNonlinearOptics, AbcdRayMatrix,
    FiberOpticChannel, NonlinearSusceptibility, OpticsError
} $from "$std::science::optics";

$test: "test_optics_snell_strehl_and_fiber_v_number" {
    (bool tir, float64 theta_t) <- GeometricalOptics::snell_refract(1.0, 1.5, 0.5);
    assert_false(tir);
    assert_close(theta_t, 0.32519, 1e-4, 0.0, "asin(sin 0.5 / 1.5)");

    # Total internal reflection: n1 = 1.5 -> n2 = 1.0 at 1.0 rad (57.3 deg > critical 41.81 deg)
    (bool tir2, float64 _) <- GeometricalOptics::snell_refract(1.5, 1.0, 1.0);
    assert_true(tir2);

    float64 strehl <- PhotonicsWavefrontEngine::marechal_strehl_ratio(1.0 / 14.0);
    assert_close(strehl, 0.8175, 1e-3, 0.0, "Marechal");

    float64 v <- FiberAndNonlinearOptics::v_number(4.1e-6, 0.14, 1550.0e-9).unwrap();   # 2.327: single-mode (SMF-28 regime)
    assert_true(v > 2.2 && v < 2.4048);
    assert_eq(FiberAndNonlinearOptics::v_number(-1.0, 0.14, 1550.0e-9).unwrap_err(), OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
}

$test: "optics_closed_form_oracles" {
    # Thin lens f = 0.10 m, object at 0.30 m: di = 0.15 m, M = -0.5
    (float64 di, float64 m) <- GeometricalOptics::thin_lens_image(0.10, 0.30);
    assert_close(di, 0.15, 1e-14, 0.0, "di"); assert_close(m, -0.5, 1e-14, 0.0, "M");
    # Fresnel at normal incidence air -> glass(1.5): R = 0.04; Brewster = atan(1.5) = 56.31 deg
    (float64 Rs, float64 Rp, float64 thB) <- WaveOptics::fresnel_reflectance(1.0, 1.5, 0.0);
    assert_close(Rs, 0.04, 1e-12, 0.0, "Rs"); assert_close(Rp, 0.04, 1e-12, 0.0, "Rp");
    (float64 Rs_b, float64 Rp_b, float64 _x) <- WaveOptics::fresnel_reflectance(1.0, 1.5, thB);
    assert_close(Rp_b, 0.0, 0.0, 1e-24, "Rp at Brewster");
    # Fabry-Perot R = 0.96, gap 5 mm, n = 1: finesse = pi sqrt(R)/(1-R) = 76.95, FSR = c/2L = 29.979 GHz, FWHM = 0.3896 GHz
    EtalonMetrics fp <- WaveOptics::fabry_perot(0.96, 5.0e-3, 1.0, 632.8e-9);
    assert_close(fp.finesse, 76.95, 1e-3, 0.0, "finesse"); assert_close(fp.fsr_hz, 2.99792458e10, 1e-9, 0.0, "FSR");
    assert_close(fp.fwhm_hz, fp.fsr_hz / fp.finesse, 1e-12, 0.0, "FWHM");
    # Gaussian beam: lambda = 632.8 nm, w0 = 0.5 mm -> zR = 1.2411 m
    $var: GaussianBeamqParam b <- GaussianBeamTools::from_waist(632.8e-9, 0.5e-3, 1.0);
    assert_close(b.rayleigh_range_zR_m, 1.2411, 1e-4, 0.0, "zR");
    assert_close(b.spot_radius_at_z(b.rayleigh_range_zR_m), 0.5e-3 * 1.4142135623730951, 1e-12, 0.0, "w(zR) = sqrt2 w0");
    # ABCD: two f = 0.1 lenses 0.2 m apart (afocal telescope) -> |A + D|/2 = 1 boundary: marginally stable cavity
    AbcdRayMatrix sys <- AbcdRayMatrix::chain([AbcdRayMatrix::thin_lens(0.1), AbcdRayMatrix::free_space(0.2, 1.0), AbcdRayMatrix::thin_lens(0.1)]);
    assert_close(sys.m_2x2[0, 0], -1.0, 1e-14, 0.0, "A of afocal telescope");
}

$bench: "angular_spectrum_1024sq"(iterations: 20, warmup: 3) {
    $var: Mat[cmplx-float64] u0 <- Mat::full(1024u64, 1024u64, 1.0+0.0i);
    $var: Mat[cmplx-float64] u1 <- WaveOptics::fresnel_angular_spectrum_2d(&u0, 5.0e-6, 633.0e-9, 0.05).unwrap();   # 2 FFT2D of 1024x1024
    black_box(&u1);
}
```

| Source | Upstream | Vetra |
| :--- | :--- | :--- |
| C / C++ | Eigen 2x2/4x4 matrices for ABCD/Jones/Mueller, `<cmath>` Snell by hand, OpenGL/Vulkan `refract()`/`reflect()` shaders (`$std::graphics`) | `AbcdRayMatrix`, `snell_refract`, vector forms in 2.3 |
| C++ (MEEP FDTD, Zemax-style kernels) | rigorous Maxwell solvers | N-A here: `MaxwellFdtdSolver` of [`std-physics-library.md`](std-physics-library.md) |
| Java | none in `java.base`; JOptics-style libraries | `GeometricalOptics`, `WaveOptics` |
| Python (rayoptics, optiland, pyoptica, lightpipes, prysm, poppy) | sequential ray tracing, angular-spectrum/Fresnel/Fraunhofer propagation, Zernike, PSF/MTF | `AbcdRayMatrix` (paraxial), `fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `ZernikeWavefront`; real (non-paraxial) sequential ray tracing is N-A (Not provided: needs surface sag/aspheric solver, planned as `$std::graphics` path tracing) |
| Python (tmm, PyTMM, thin-film libs) | transfer-matrix multilayer R/T/A | `thin_film_reflectance_transmittance` |
| Python (`refractiveindex.info` database, `pyglet` etc.) | tabulated n(lambda) catalogs | `DispersionCatalog` (Sellmeier/Cauchy for N-BK7, fused silica, BAF10, SF11, N-SF6, sapphire, Si, Ge, CaF2) |
| Python (S4, rcwa, grcwa) | rigorous coupled-wave analysis of gratings | N-A (diffractive structures larger than a wavelength use FDTD; scalar grating efficiencies by `grating_orders`) |
| Python (scipy.special/jv, numpy.fft) | Bessel `J1` Airy pattern, `fft2` Fraunhofer | `airy_pattern`, `fraunhofer_fft` |
| Rust | `nalgebra` small matrices, `rayon` tracing crates | same API |

> **PENDING CONVENTION (R2-D5-02)**: seed `$@Hod: "vmem_tier"(...)` removed (not defined by the conventions); tier placement is stated in comments and Section 26.

> **Cross-file note**: the science umbrella and the examples of other members call `GeometricalOptics::snell_refraction`/`GeometricWaveOptics`; the canonical names are `snell_refract` and `GeometricalOptics`.

---

# 28. SCIENCE PACKAGE MEMBER: THERMODYNAMICS, GIBBS FREE ENERGY, HEAT & STATMECH ($std::science::thermodynamics, statmech)

- **NOTE**: Member #4 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::thermodynamics` and `$std::science::statmech`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: every function in this library is pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE) unless Section 37.1 marks it `ASYNC`. Long-running solvers (flash, chemical equilibrium, PDE time stepping, Monte Carlo) expose a `*_async` twin returning `$handle[Result[T, ThermodynamicsError]]` that completes via `$intr_cycle` and yields to the `$tc` between work chunks. Tables in IF97 and NASA-polynomial data are read-only `$tier2_dram` mappings shared by all routines.
- **NOTE (units)**: SI throughout; suffixes in field names carry the unit (`_K`, `_Pa`, `_J_mol`, `_J_kgK`). Molar quantities are per mole, specific quantities per kg. Temperatures are absolute (Kelvin, ITS-90); there is no Celsius entry point except the explicit `celsius_to_K` helper.

## 28.0 Sub-table of contents

29. Equations of State, Heat, Gibbs/Helmholtz Potentials & Cycles
30. Statistical Mechanics & Partition Functions
31. Power Cycles, IAPWS-IF97 Steam Tables, Psychrometrics & Combustion
32. Thermodynamic Cycle Pipeline & Formal `$stmac` Specification
33. End-to-End Worked Example
34. Steam Tables, Heat Equation & Remaining Types
35. Mixtures, Fugacity, Flash, Chemical Equilibrium & NASA Polynomials (new)
36. Heat Transfer Correlations, Exchangers & Radiation (new)
37. Error Model, Execution Classes, Edge Cases, Thread-Safety, Testing & `$export`
38. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 29. EQUATIONS OF STATE, HEAT, GIBBS/HELMHOLTZ POTENTIALS & CYCLES (`$std::science::thermodynamics`)

| Thermodynamic Feature | Governing Equations & Physical Models | Key Functions / Methods |
| :--- | :--- | :--- |
| **Equations of State (`EOS`)** | Ideal Gas ($PV=nRT$), **Van der Waals**, **Redlich–Kwong**, **Peng–Robinson**, Virial + Critical Compressibility $Z_c$ | `solve_eos_pressure`, `solve_eos_molar_volume` |
| **First Law & Thermodynamic Potentials** | Heat $Q$, Work $W=\int PdV$, **Internal Energy $U$**, **Enthalpy $H=U+PV$**, **Helmholtz Free Energy $F=U-TS$**, **Gibbs Free Energy $G=H-TS$**, **Maxwell Relations**, **Gibbs–Helmholtz**, Chemical Potential $\mu_i$, Equilibrium $K_{eq}=e^{-\Delta G^\circ/RT}$ | `GibbsHelmholtz::delta_g`, `chemical_potential`, `equilibrium_constant_keq`, `clausius_clapeyron_vapor_p` |
| **Processes & Heat Engine Cycles** | `Isothermal`, `Isobaric`, `Isochoric`, `Adiabatic` ($PV^\gamma=\text{const}$), `Polytropic`, `Carnot`, `Otto`, `Diesel`, `Brayton`, `Rankine`, Refrigeration `COP` | `process_step`, `cycle_efficiency` |
| **Heat Transfer & Radiation** | **Fourier Conduction** ($\mathbf{q}=-k\nabla T$), **Convection** ($h(T_s-T_\infty)$), **Planck Blackbody** $B_\lambda(T)$, **Stefan–Boltzmann** ($\sigma T^4$), **Wien** ($\lambda_{\max}T=b$) | `solve_heat_conduction_pde`, `planck_spectral_radiance`, `stefan_boltzmann_flux` |

## 29.1 Physical constants used (SI-2019 exact values; same values as `$std::science::constants`, CODATA-2022)

| Symbol | Value | `$std::science::constants` name |
| :--- | :--- | :--- |
| $k_B$ | `1.380649e-23` J/K (exact) | `K_BOLTZMANN` |
| $N_A$ | `6.02214076e23` 1/mol (exact) | `N_AVOGADRO` |
| $R = N_A k_B$ | `8.314462618153...` J/(mol K) | `R_GAS` |
| $\sigma = \pi^2 k_B^4 / (60 \hbar^3 c^2)$ | `5.670374419e-8` W/(m² K⁴) | `SIGMA_SB` |
| $h$ | `6.62607015e-34` J s (exact) | `H_PLANCK` |
| $c$ | `299792458` m/s (exact) | `C_LIGHT` |
| Wien displacement $b$ | `2.897771955e-3` m K | `WIEN_B` |
| Standard pressure | `101325` Pa (atm) / `1e5` Pa (bar, IUPAC standard state) | `P_ATM`, `P_STD_BAR` |
| Triple point of water | `273.16` K, `611.657` Pa | `T_TRIPLE_H2O`, `P_TRIPLE_H2O` |

## 29.2 Cubic EOS parameter table (closed forms implemented by `EquationOfState`)

| Model | $P(T,v)$ | $a$ | $b$ | $\alpha(T_r)$ |
| :--- | :--- | :--- | :--- | :--- |
| Ideal gas | $RT/v$ | - | - | - |
| Van der Waals | $\dfrac{RT}{v-b}-\dfrac{a}{v^2}$ | $\dfrac{27R^2T_c^2}{64P_c}$ | $\dfrac{RT_c}{8P_c}$ | 1 |
| Redlich–Kwong | $\dfrac{RT}{v-b}-\dfrac{a}{\sqrt{T}\,v(v+b)}$ | $0.42748\dfrac{R^2T_c^{2.5}}{P_c}$ | $0.08664\dfrac{RT_c}{P_c}$ | $T_r^{-1/2}$ |
| Soave–Redlich–Kwong | $\dfrac{RT}{v-b}-\dfrac{a\alpha}{v(v+b)}$ | $0.42748\dfrac{R^2T_c^2}{P_c}$ | $0.08664\dfrac{RT_c}{P_c}$ | $[1+m(1-\sqrt{T_r})]^2$, $m=0.480+1.574\omega-0.176\omega^2$ |
| Peng–Robinson (1976) | $\dfrac{RT}{v-b}-\dfrac{a\alpha}{v^2+2bv-b^2}$ | $0.45724\dfrac{R^2T_c^2}{P_c}$ | $0.07780\dfrac{RT_c}{P_c}$ | $[1+\kappa(1-\sqrt{T_r})]^2$, $\kappa=0.37464+1.54226\omega-0.26992\omega^2$ ($\omega>0.49$: $\kappa=0.379642+1.48503\omega-0.164423\omega^2+0.016666\omega^3$) |
| Virial (truncated at $B$) | $\dfrac{RT}{v}\left(1+\dfrac{B}{v}\right)$ | Tsonopoulos $B(T)$ correlation | - | - |

Critical compressibility: ideal $Z_c$ is undefined; VdW $Z_c=3/8=0.375$, RK/SRK $Z_c=1/3$, PR $Z_c=0.3074$. Compressibility roots are the roots of the cubic $Z^3+c_2Z^2+c_1Z+c_0=0$ in $Z=Pv/RT$ solved with the trigonometric/Cardano closed form (`depressed_cubic_roots`): one real root above the critical isotherm or in a single-phase region, three real roots inside the spinodal region (smallest = liquid, largest = vapour, middle = unphysical).

```vetra
$enum: EosKind          { IdealGas, VanDerWaals, RedlichKwong, PengRobinson }
$enum: ThermoProcess    { Isothermal, Isobaric, Isochoric, AdiabaticReversible, Polytropic, IsenthalpicJouleThomson }

$struct: ThermoState {
    float64 pressure_Pa;
    float64 volume_m3;
    float64 temp_K;
    float64 moles_n;
    float64 internal_energy_U_J;
    float64 enthalpy_H_J;
    float64 entropy_S_J_K;
    float64 helmholtz_F_J;
    float64 gibbs_G_J;
}

$cls: "EquationOfState" {
    $mtd: "peng_robinson_pressure"(float64 T_K, float64 v_molar, float64 Tc, float64 Pc, float64 acentric_w) -> float64;
    $mtd: "van_der_waals_pressure"(float64 T_K, float64 v_molar, float64 a, float64 b) -> float64;
    $mtd: "process_work_and_heat"(ThermoState s1, ThermoProcess proc, float64 target_V_or_P, float64 gamma_cp_cv <- 1.4, float64 poly_n <- 1.2) -> (ThermoState s2, float64 Q_heat_J, float64 W_work_J, float64 dS_J_K);
    $mtd: "carnot_efficiency"(float64 T_cold_K, float64 T_hot_K) -> Result[float64, ThermodynamicsError];
    $mtd: "solve_eos_pressure"(EosKind kind, float64 T_K, float64 v_molar, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError];
    $mtd: "solve_eos_molar_volume"(EosKind kind, float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Result[(float64 v_liquid, float64 v_vapour), ThermodynamicsError];
    $mtd: "celsius_to_K"(float64 t_celsius) -> Result[float64, ThermodynamicsError];
}

$cls: "GibbsHelmholtz" {
    $mtd: "delta_g"(float64 delta_h_J, float64 temp_K, float64 delta_s_J_K) -> float64; # dG = dH - T dS
    $mtd: "helmholtz_f"(float64 U_J, float64 temp_K, float64 S_J_K) -> float64;         # F = U - T S
    $mtd: "equilibrium_constant_keq"(float64 delta_g_std_J, float64 temp_K) -> float64;
    $mtd: "clausius_clapeyron_p2"(float64 p1_Pa, float64 T1_K, float64 T2_K, float64 dH_vap_J_mol) -> float64;
    $mtd: "planck_spectral_radiance"(float64 wavelength_m, float64 temp_K) -> float64;
    $mtd: "stefan_boltzmann_flux"(float64 temp_K, float64 emissivity <- 1.0) -> float64;
    $mtd: "chemical_potential"(float64 mu_std_J_mol, float64 temp_K, float64 activity_or_fugacity_ratio) -> float64;  # mu = mu0 + RT ln a
    $mtd: "vant_hoff_keq2"(float64 keq1, float64 T1_K, float64 T2_K, float64 delta_h_std_J_mol) -> float64;          # integrated van 't Hoff, constant dH
    $mtd: "joule_thomson_coefficient"(EosKind kind, float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError]; # (dT/dP)_H, K/Pa
}

$cls: "StatMechEngine" {
    $mtd: "canonical_partition_thermo"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies, float64 T_K) -> (float64 Z, float64 mean_E_J, float64 helmholtz_F_J, float64 entropy_S_J_K);
    $mtd: "fermi_dirac_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
    $mtd: "bose_einstein_occ"(float64 energy_J, float64 chem_pot_mu_J, float64 T_K) -> float64;
}
```

### 29.3 Maxwell relations, thermodynamic potentials and derived response functions

| Potential | Differential | Maxwell relation | Derived functions provided |
| :--- | :--- | :--- | :--- |
| $U(S,V)$ | $dU=TdS-PdV$ | $(\partial T/\partial V)_S=-(\partial P/\partial S)_V$ | `isentropic_bulk_modulus`, `speed_of_sound` |
| $H(S,P)$ | $dH=TdS+VdP$ | $(\partial T/\partial P)_S=(\partial V/\partial S)_P$ | `joule_thomson_coefficient` |
| $F(T,V)$ | $dF=-SdT-PdV$ | $(\partial S/\partial V)_T=(\partial P/\partial T)_V$ | `isothermal_compressibility` $\kappa_T$ |
| $G(T,P)$ | $dG=-SdT+VdP$ | $(\partial S/\partial P)_T=-(\partial V/\partial T)_P$ | `thermal_expansion_beta`, `cp_minus_cv` |

Identity used by `cp_minus_cv`: $C_P-C_V=T V\beta^2/\kappa_T$ (exact for every EOS; for an ideal gas $=R$ per mole). Residual-property route for real fluids (departure functions): $h^R=RT(Z-1)+\int_\infty^v \bigl[T(\partial P/\partial T)_v-P\bigr]dv$, $s^R=\int_\infty^v[(\partial P/\partial T)_v-R/v]dv+R\ln Z$; the cubic EOS closed forms for PR are $h^R=RT(Z-1)+\dfrac{T\,da\alpha/dT-a\alpha}{2\sqrt2\,b}\ln\dfrac{Z+(1+\sqrt2)B}{Z+(1-\sqrt2)B}$ with $B=bP/RT$.

---

# 30. STATISTICAL MECHANICS & PARTITION FUNCTIONS (`$std::science::statmech`)

- **Microcanonical / Canonical / Grand Canonical**: Discrete & continuous partition functions $Z = \sum g_i e^{-E_i/k_B T}$, Free Energy $F = -k_B T \ln Z$, Entropy $S = -k_B \sum p_i \ln p_i$, **Maxwell–Boltzmann** speed distribution, **Fermi–Dirac** & **Bose–Einstein** quantum occupation statistics, and **Debye** phonon heat capacity.

## 30.1 Ensembles and closed forms

| Ensemble | Weight / potential | Fluctuation identity | API |
| :--- | :--- | :--- | :--- |
| Microcanonical $(N,V,E)$ | $S=k_B\ln\Omega$ | - | `microcanonical_entropy(omega_log)` |
| Canonical $(N,V,T)$ | $p_i=g_ie^{-E_i/k_BT}/Z$, $F=-k_BT\ln Z$ | $\langle(\Delta E)^2\rangle=k_BT^2C_V$ | `canonical_partition_thermo` |
| Grand canonical $(\mu,V,T)$ | $\Xi=\sum_N e^{\mu N/k_BT}Z_N$, $\Omega=-k_BT\ln\Xi$ | $\langle(\Delta N)^2\rangle=k_BT(\partial\langle N\rangle/\partial\mu)$ | `grand_canonical_partition` |

Numerics: partition sums are evaluated as $Z=e^{-E_{\min}/k_BT}\sum g_i e^{-(E_i-E_{\min})/k_BT}$ (log-sum-exp shift) so that no term overflows; `ln_z` is returned alongside `Z` because $Z$ itself overflows `float64` for more than ~700 effective states at $\beta E\approx1$.

## 30.2 Closed-form models

| Model | Formula | API |
| :--- | :--- | :--- |
| Maxwell–Boltzmann speeds | $f(v)=4\pi(m/2\pi k_BT)^{3/2}v^2e^{-mv^2/2k_BT}$; $v_{mp}=\sqrt{2k_BT/m}$, $\bar v=\sqrt{8k_BT/\pi m}$, $v_{rms}=\sqrt{3k_BT/m}$ | `mb_speed_pdf`, `mb_characteristic_speeds` |
| Ideal-gas translational entropy (Sackur–Tetrode) | $S/Nk_B=\ln\bigl[\tfrac{V}{N}(2\pi mk_BT/h^2)^{3/2}\bigr]+5/2$ | `sackur_tetrode_entropy` |
| Rigid rotor / harmonic oscillator | $q_{rot}=T/(\sigma\Theta_{rot})$ (high-T), $q_{vib}=[2\sinh(\Theta_v/2T)]^{-1}$ | `rotational_partition_q`, `vibrational_partition_q` |
| Einstein solid | $C_V=3Nk_B(\Theta_E/T)^2e^{\Theta_E/T}/(e^{\Theta_E/T}-1)^2$ | `einstein_heat_capacity_molar` |
| Debye solid | $C_V=9Nk_B(T/\Theta_D)^3\int_0^{\Theta_D/T}x^4e^x/(e^x-1)^2dx$; $T\ll\Theta_D$: $\tfrac{12\pi^4}{5}Nk_B(T/\Theta_D)^3$ | `debye_heat_capacity_molar` |
| Planck oscillator / blackbody | $u(\nu)=\tfrac{8\pi h\nu^3}{c^3}(e^{h\nu/k_BT}-1)^{-1}$ | `planck_spectral_radiance` |
| Ideal Fermi gas | $E_F=\tfrac{\hbar^2}{2m}(3\pi^2 n)^{2/3}$, Sommerfeld $C_V=\tfrac{\pi^2}{2}Nk_B(T/T_F)$ | `fermi_energy_J`, `sommerfeld_heat_capacity` |
| Ideal Bose gas | $T_c=\tfrac{2\pi\hbar^2}{mk_B}\bigl(n/\zeta(3/2)\bigr)^{2/3}$, $\zeta(3/2)\approx2.612$ | `bec_critical_temperature` |
| 2D Ising model (Onsager) | $T_c=2J/(k_B\ln(1+\sqrt2))\approx2.269\,J/k_B$ | `ising2d_onsager_tc`, `IsingMetropolis` (Monte Carlo) |

Debye integral: evaluated by 64-point Gauss–Legendre on $[0,\min(\Theta_D/T,\,25)]$ (integrand decays as $x^4e^{-x}$; tail beyond 25 contributes $<10^{-7}$ relative) with the low-$T$ asymptotic used for $T<\Theta_D/50$. Result is accurate to $<10^{-10}$ relative.

```vetra
$struct: IsingConfig {
    u32 lattice_L;                 # L x L periodic square lattice
    float64 coupling_J;            # J > 0 ferromagnetic (units of energy)
    float64 field_h;               # external field
    float64 temp_K;
    u64 sweeps;
    u64 seed;                      # SplitMix64-seeded xoshiro256**
}

$struct: IsingResult {
    float64 energy_per_spin;
    float64 magnetisation_abs;
    float64 specific_heat;         # from energy variance
    float64 susceptibility;
}

$cls: "IsingMetropolis" {
    $mtd: "run"(&IsingConfig cfg) -> Result[IsingResult, ThermodynamicsError];                                # COMPUTE
    $mtd: "run_async"(&IsingConfig cfg) -> $handle[Result[IsingResult, ThermodynamicsError]];               # ASYNC, 64-sweep chunks
}

$cls: "StatMechTables" {
    $mtd: "mb_characteristic_speeds"(float64 T_K, float64 molar_mass_kg_mol) -> (float64 v_mp, float64 v_mean, float64 v_rms);
    $mtd: "sackur_tetrode_entropy"(float64 T_K, float64 V_m3, float64 N_particles, float64 mass_kg) -> Result[float64, ThermodynamicsError];
    $mtd: "einstein_heat_capacity_molar"(float64 T_K, float64 theta_E_K) -> Result[float64, ThermodynamicsError];
    $mtd: "fermi_energy_J"(float64 number_density_m3, float64 mass_kg) -> float64;
    $mtd: "bec_critical_temperature"(float64 number_density_m3, float64 mass_kg) -> float64;
    $mtd: "ising2d_onsager_tc"(float64 coupling_J) -> float64;
}
```

---

# 31. POWER CYCLES, IAPWS-IF97 STEAM TABLES, PSYCHROMETRICS & COMBUSTION (`$std::science::thermodynamics::cycles`)

## 31.1 Real-Gas Equations of State, Power/Refrigeration Cycles & Psychrometrics

- **Cubic & Multiparameter Equations of State (`EquationOfStateModel`)**: Ideal Gas, Van der Waals, **Redlich–Kwong (`RK`)**, **Soave–Redlich–Kwong (`SRK`)**, **Peng–Robinson (`PR`)** with acentric factor $\omega$, fugacity coefficient $\varphi_i$, compressibility factor $Z$-roots via analytical depressed cubic, and **IAPWS-IF97 Water/Steam Properties** ($h, s, v, c_p, x_{\text{quality}}$ across subcooled, two-phase dome, superheated, and supercritical regions).
- **Thermodynamic Power & Refrigeration Cycles (`ThermodynamicCycleType`)**: **Carnot**, **Otto** ($\eta = 1 - r^{1-\gamma}$), **Diesel**, **Brayton Gas Turbine** (with regeneration, intercooling, and reheat), **Rankine Vapor Power Cycle**, and **Vapor-Compression Refrigeration / Heat Pump** (`COP`), plus **Exergy / Availability Destruction** ($\dot{X}_{\text{dest}} = T_0 \dot{S}_{\text{gen}} \ge 0$).
- **Psychrometrics & Chemical Equilibrium Combustion**: Dry-bulb, wet-bulb, and dew-point temperatures, relative humidity $\phi$, humidity ratio $\omega_{\text{hum}}$, moist-air enthalpy, adiabatic flame temperature ($T_{\text{ad}}$), and Gibbs free energy minimization ($\Delta G^\circ = -R T \ln K_p$).

## 31.2 Cycle efficiency closed forms

| Cycle | Ideal efficiency | Notes |
| :--- | :--- | :--- |
| Carnot | $1-T_C/T_H$ | upper bound for every cycle between two reservoirs; `COP_ref=T_C/(T_H-T_C)`, `COP_hp=T_H/(T_H-T_C)` |
| Otto | $1-r^{1-\gamma}$ | $r=v_1/v_2$ compression ratio |
| Diesel | $1-\dfrac{1}{r^{\gamma-1}}\dfrac{r_c^\gamma-1}{\gamma(r_c-1)}$ | $r_c=v_3/v_2$ cutoff ratio; $r_c\to1$ recovers Otto |
| Dual (Sabathé) | $1-\dfrac{1}{r^{\gamma-1}}\dfrac{\alpha r_c^\gamma-1}{(\alpha-1)+\alpha\gamma(r_c-1)}$ | $\alpha=P_3/P_2$ pressure ratio during constant-volume heat addition |
| Brayton (simple, ideal) | $1-r_p^{-(\gamma-1)/\gamma}$ | heat rejection is **isobaric** (constant pressure), not isochoric |
| Brayton (real) | $\eta=\dfrac{c_p(T_3-T_4)-c_p(T_2-T_1)}{c_p(T_3-T_2)}$ with $T_{2}=T_1\bigl[1+(r_p^{(\gamma-1)/\gamma}-1)/\eta_c\bigr]$, $T_{4}=T_3\bigl[1-\eta_t(1-r_p^{-(\gamma-1)/\gamma})\bigr]$ | back-work ratio $bwr=w_c/w_t$ |
| Brayton regenerative | $\eta=1-\dfrac{T_1}{T_3}r_p^{(\gamma-1)/\gamma}$ (ideal, $\epsilon_{reg}=1$) | effectiveness $\epsilon_{reg}=(h_x-h_2)/(h_4-h_2)$ |
| Rankine | $\eta=\dfrac{(h_3-h_4)-(h_2-h_1)}{h_3-h_2}$ | enthalpies from `SteamTableIapws97`; pump work $w_p\approx v_1(P_2-P_1)$ |

The exergy balance used for `exergy_flow_specific_J_kg` is $\psi=(h-h_0)-T_0(s-s_0)$ (flow exergy neglecting kinetic/potential terms); `exergy_destruction = T_0 * s_gen`.

```vetra
$enum: ThermodynamicCycleType { Carnot, Otto, Diesel, DualCombustion, BraytonSimple, BraytonRegenerative, RankineSuperheat, VaporCompression }
$enum: EquationOfStateModel   { IdealGas, VanDerWaals, RedlichKwong, SoaveRedlichKwong, PengRobinson, IapwsIf97Steam }
```

Error enum: see Section 37 (`ThermodynamicsError`, `@error_band("E12540..E12559")`).

```vetra
$struct: FluidCriticalProps {
    $string substance_name;
    float64 tc_K;
    float64 pc_Pa;
    float64 acentric_omega;
    float64 molar_mass_kg_mol;
}

$struct: PsychrometricState {
    float64 dry_bulb_K;
    float64 wet_bulb_K;
    float64 dew_point_K;
    float64 relative_humidity_0_1;
    float64 humidity_ratio_kg_kgda;
    float64 specific_enthalpy_J_kgda;
}

$struct: CyclePerformanceReport {
    ThermodynamicCycleType cycle_type;
    float64 thermal_efficiency_eta;
    float64 net_specific_work_J_kg;
    float64 back_work_ratio;
    float64 exergy_destruction_J_kg;
}

$cls: "PowerCycleAndEosSolver" {
    $mtd: "peng_robinson_pressure_Pa"(float64 T_K, float64 v_m3_mol, &FluidCriticalProps fluid) -> Result[float64, ThermodynamicsError];
    $mtd: "peng_robinson_compressibility_Z"(float64 T_K, float64 P_Pa, &FluidCriticalProps fluid) -> Arr[float64:3];
    $mtd: "otto_cycle_efficiency"(float64 compression_ratio_r, float64 gamma_cp_cv) -> float64;
    $mtd: "diesel_cycle_efficiency"(float64 compression_ratio_r, float64 cutoff_ratio_rc, float64 gamma_cp_cv) -> float64;
    $mtd: "dual_cycle_efficiency"(float64 compression_ratio_r, float64 cutoff_ratio_rc, float64 pressure_ratio_alpha, float64 gamma_cp_cv) -> float64;
    $mtd: "brayton_cycle_analyze"(float64 t_inlet_K, float64 t_turbine_max_K, float64 pressure_ratio_rp, float64 eta_comp <- 0.88, float64 eta_turb <- 0.92) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "brayton_regenerative_analyze"(float64 t_inlet_K, float64 t_turbine_max_K, float64 pressure_ratio_rp, float64 eta_comp, float64 eta_turb, float64 regen_effectiveness) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "rankine_cycle_analyze"(float64 p_boiler_Pa, float64 t_superheat_K, float64 p_condenser_Pa, float64 eta_pump <- 0.85, float64 eta_turb <- 0.87) -> Result[CyclePerformanceReport, ThermodynamicsError];
    $mtd: "vapor_compression_cop"(float64 t_evap_K, float64 t_cond_K, float64 eta_comp_isentropic <- 0.75) -> Result[float64, ThermodynamicsError];
    $mtd: "psychrometric_chart_point"(float64 dry_bulb_K, float64 rel_humidity_0_1, float64 p_atm_Pa <- 101325.0) -> PsychrometricState;
    $mtd: "exergy_flow_specific_J_kg"(float64 h_J_kg, float64 s_J_kgK, float64 h0_dead_J_kg, float64 s0_dead_J_kgK, float64 T0_dead_K <- 298.15) -> float64;
}

$cls: "StatisticalPartitionEngine" {
    $mtd: "canonical_partition_Z"(&$arr[float64] energy_levels_J, &$arr[u64] degeneracies_g, float64 T_K) -> float64;
    $mtd: "helmholtz_free_energy_from_Z"(float64 Z_partition, float64 T_K) -> float64;
    $mtd: "debye_heat_capacity_molar"(float64 T_K, float64 debye_temp_thetaD_K) -> float64;
}
```

## 31.3 Psychrometric relations

- Saturation vapour pressure of water over liquid: Hyland–Wexler/IAPWS-95 correlation inside `[273.16, 647.096] K` (shared with `SteamTableIapws97::saturation_pressure_t`); over ice below the triple point the Murphy–Koop (2005) form is used. The 7-term Magnus approximation $P_s=611.2\,e^{17.62\,t/(243.12+t)}$ Pa ($t$ in degC) is exposed as `magnus_saturation_pressure` for embedded use (error $<0.3\%$ over $-45..60$ degC).
- Humidity ratio $\omega=0.62198\,P_v/(P-P_v)$, $P_v=\phi P_s(T_{db})$. Enthalpy $h=1.006\,t+\omega(2501+1.86\,t)$ kJ/kg dry air ($t$ in degC; the API returns J/kg).
- Wet-bulb temperature has no closed form: solved by Newton on $\omega(T_{wb})\,\bigl(2501-2.326T_{wb}\bigr)-1.006(T_{db}-T_{wb})=\omega\,(2501+1.86\,T_{db}-4.186\,T_{wb})$ in 6-8 iterations (tolerance `1e-8` K). Dew point: invert $P_s(T_{dp})=P_v$ by Newton on $\ln P_s$.

---

# 32. THERMODYNAMIC CYCLE PIPELINE & FORMAL `$stmac` SPECIFICATION

> **Correction (round 2)**: the Brayton cycle rejects heat at constant *pressure*; the former state `$state_thermo_isochoric_heat_rejection` was a misnomer and is now `$state_thermo_isobaric_heat_rejection`. The Otto/Diesel (reciprocating) pipelines use the same state set with the heat-addition/rejection kinds supplied by the cycle type in the transition payload.

```vetra
$struct: $state_thermo_reservoir_uninitialized {
    u64 cycle_id;
}

$struct: $state_thermo_isentropic_compression {
    float64 p_in_Pa;
    float64 p_out_Pa;
    float64 work_in_J_kg;
}

$struct: $state_thermo_isobaric_heat_addition {
    float64 t_combustor_out_K;
    float64 heat_in_qH_J_kg;
}

$struct: $state_thermo_isentropic_expansion {
    float64 t_turbine_out_K;
    float64 work_out_J_kg;
}

$struct: $state_thermo_isobaric_heat_rejection {
    float64 heat_rejected_qL_J_kg;
    float64 entropy_gen_J_kgK;
}

$struct: $state_thermo_equilibrium_converged {
    CyclePerformanceReport report;
}

$struct: $state_thermo_second_law_violation {
    ThermodynamicsError error_code;
    float64 invalid_entropy_gen;
}

$stmac: ($name <- "ThermodynamicCycleStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_thermo_reservoir_uninitialized, $struct:$state_thermo_isentropic_compression, $struct:$state_thermo_isobaric_heat_addition, $struct:$state_thermo_isentropic_expansion, $struct:$state_thermo_isobaric_heat_rejection, $struct:$state_thermo_equilibrium_converged, $struct:$state_thermo_second_law_violation];
    $init: $struct:$state_thermo_reservoir_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_thermo_equilibrium_converged, $state_thermo_second_law_violation

    $transition: (from: $state_thermo_reservoir_uninitialized, to: $state_thermo_isentropic_compression, on: induct_working_fluid_state_1);
    $transition: (from: $state_thermo_isentropic_compression, to: $state_thermo_isobaric_heat_addition, on: compress_state_1_to_2s);
    $transition: (from: $state_thermo_isobaric_heat_addition, to: $state_thermo_isentropic_expansion, on: combust_isobaric_state_2_to_3);
    $transition: (from: $state_thermo_isentropic_expansion, to: $state_thermo_isobaric_heat_rejection, on: expand_turbine_state_3_to_4s);
    $transition: (from: $state_thermo_isobaric_heat_rejection, to: $state_thermo_second_law_violation, on: clausius_inequality_violated);
    $transition: (from: $state_thermo_isobaric_heat_rejection, to: $state_thermo_equilibrium_converged, on: close_cycle_and_verify_exergy);
}

# vmem tier placement: $tier0_cache (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "simulate_rankine_brayton_cycle"(float64 t_min_K, float64 t_max_K, float64 rp) -> Result[CyclePerformanceReport, ThermodynamicsError] {
    $if (t_min_K <= 0.0 || t_max_K <= t_min_K) {
        $ret Err(ThermodynamicsError::ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE);
    }
    $ret PowerCycleAndEosSolver::brayton_cycle_analyze(t_min_K, t_max_K, rp, 0.88, 0.92);
}
```

Transition guards: `clausius_inequality_violated` fires when the computed $\sigma_{gen}=\oint \delta Q/T<0$ beyond a `1e-9` relative tolerance (numerical noise below that is clamped to 0). The machine holds only `float64` payloads: it is `COMPUTE` and re-entrant (each instance owns its state; no shared mutable state).

---

# 33. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    ThermodynamicsAndHeat, PowerCycleAndEosSolver, StatisticalPartitionEngine
} $from "$std::science::thermodynamics";

$fn: "entry_thermodynamics_demo"() -> i32 {
    # 1. Gas-turbine Brayton cycle with pressure ratio 18:1 and T_max = 1650 K
    CyclePerformanceReport brayton <- PowerCycleAndEosSolver::brayton_cycle_analyze(300.0, 1650.0, 18.0, 0.89, 0.93).unwrap();

    # 2. Debye molar heat capacity of diamond (Theta_D = 2230 K) at room temperature
    #    Debye model gives C_V ~ 6 J/(mol K), well below the Dulong-Petit limit 3R = 24.94 J/(mol K).
    float64 cv_diamond <- StatisticalPartitionEngine::debye_heat_capacity_molar(298.15, 2230.0);

    # 3. 1D transient heat conduction over a 4-node rod. Stability: Fo = alpha*dt/dx^2 = 1.11e-4*0.1/1e-4 = 0.111 <= 0.5 (explicit scheme)
    $arr[float64] T_profile <- ThermodynamicsAndHeat::solve_heat_equation_1d([400.0, 350.0, 300.0, 300.0], 1.11e-4, 0.01, 0.1, 100).unwrap();
    $ret 0;
}
```

### 33.1 Realistic example: PR compressibility at supercritical CO2 and a Rankine cycle sweep

```vetra
$import: { PowerCycleAndEosSolver, FluidCriticalProps, SteamTableIapws97, ThermodynamicsError } $from "$std::science::thermodynamics";

$fn: "co2_density_and_rankine_sweep"() -> Result[$void, ThermodynamicsError] {
    # CO2: Tc = 304.1282 K, Pc = 7.3773 MPa, omega = 0.22394, M = 44.0095e-3 kg/mol
    FluidCriticalProps co2 <- FluidCriticalProps{ substance_name <- "CO2", tc_K <- 304.1282, pc_Pa <- 7.3773e6,
                                                  acentric_omega <- 0.22394, molar_mass_kg_mol <- 44.0095e-3 };
    # 320 K / 10 MPa lies above Tc and Pc: exactly one real root (no ambiguity between liquid and vapour)
    Arr[float64:3] z <- PowerCycleAndEosSolver::peng_robinson_compressibility_Z(320.0, 10.0e6, &co2);
    float64 rho_kg_m3 <- (10.0e6 * co2.molar_mass_kg_mol) / (z[0] * 8.314462618 * 320.0);   # z[0] = the real root; unused slots = NaN

    # Rankine sweep: boiler pressure 4..16 MPa, 823.15 K superheat, 10 kPa condenser
    float64 best_eta <- 0.0;
    $for: pb in [4.0e6, 8.0e6, 12.0e6, 16.0e6] {
        CyclePerformanceReport r <- PowerCycleAndEosSolver::rankine_cycle_analyze(pb, 823.15, 10.0e3, 0.85, 0.87)?;
        $if (r.thermal_efficiency_eta > best_eta) { best_eta <- r.thermal_efficiency_eta; }
    }
    # efficiency rises monotonically with boiler pressure in this range (about 0.33 .. 0.40 for the stated efficiencies)
    assert_true(best_eta > 0.30);
    $ret Ok(());
}
```

---

# 34. STEAM TABLES, HEAT EQUATION & REMAINING TYPES (`SteamTableIapws97`, `CombustionReactionSpec`, `ThermodynamicsAndHeat`)

## 34.1 IAPWS-IF97 region map

| Region | Domain | Basic equation | API |
| :--- | :--- | :--- | :--- |
| 1 | $273.15\,\text{K}\le T\le623.15\,\text{K}$, $P_s(T)\le P\le100$ MPa (compressed liquid) | Gibbs $g(P,T)$, 34 terms | `region_properties_pt` |
| 2 | $273.15\,\text{K}\le T\le1073.15\,\text{K}$, $P\le P_s(T)$ (T up to 623.15 K) / $P\le P_{B23}(T)$ above; up to 100 MPa | Gibbs, ideal + residual | `region_properties_pt` |
| 3 | $T$ between 623.15 K and the B23 line, up to 100 MPa (near-critical) | Helmholtz $f(\rho,T)$, 40 terms | `region_properties_pt` (iterates $\rho$ from $(P,T)$) |
| 4 | saturation line $273.15\,\text{K}\le T\le647.096\,\text{K}$ | $P_s(T)$ quadratic-form equation | `saturation_pressure_t`, `saturation_temperature_p` |
| 5 | $1073.15\,\text{K}\le T\le2273.15\,\text{K}$, $P\le50$ MPa | Gibbs, ideal + residual | `region_properties_pt` |

The B23 boundary is $P_{B23}(T)=n_1+n_2T+n_3T^2$ MPa (and its inverse $T_{B23}(P)$), with $T_{B23}(P=16.529\,\text{MPa})=623.15$ K. Critical point: $T_c=647.096$ K, $P_c=22.064$ MPa, $\rho_c=322$ kg/m³; triple point 273.16 K, 611.657 Pa. Inverse functions `T_ph`, `T_ps`, `h_ps`, `P_hs` (backward equations, region-wise sub-regions 3a-3t) are provided with documented IF97 maximum errors (a few mK); the forward/backward consistency test is in Section 37.5. Values are accurate to the IF97 tolerance (about 1e-5 relative; IF97 is *not* the more precise IAPWS-95, which is exposed as an option `Formulation::Iapws95` using the Helmholtz 56-term equation).

```vetra
$struct: CombustionReactionSpec {
    $arr[$string] reactants;
    $arr[$string] products;
    $arr[float64] stoich_coeffs;
    float64 equivalence_ratio_phi;
    float64 std_enthalpy_comb_J_mol;
}

$cls: "SteamTableIapws97" {
    $mtd: "region_properties_pt"(float64 pressure_Pa, float64 temp_K) -> Result[ThermoState, ThermodynamicsError];
    $mtd: "saturation_pressure_t"(float64 temp_K) -> Result[float64, ThermodynamicsError]; # 273.16 K .. 647.096 K
    $mtd: "saturation_temperature_p"(float64 pressure_Pa) -> Result[float64, ThermodynamicsError];
    $mtd: "two_phase_quality"(float64 pressure_Pa, float64 enthalpy_h_J_kg) -> Result[(float64 quality_x, float64 entropy_s), ThermodynamicsError];
    $mtd: "temperature_ph"(float64 pressure_Pa, float64 enthalpy_h_J_kg) -> Result[float64, ThermodynamicsError];       # backward equation T(p,h)
    $mtd: "properties_ps"(float64 pressure_Pa, float64 entropy_s_J_kgK) -> Result[ThermoState, ThermodynamicsError];   # needed by isentropic turbine
    $mtd: "region_of"(float64 pressure_Pa, float64 temp_K) -> Result[u8, ThermodynamicsError];                        # returns 1,2,3,4,5
}

$cls: "ThermodynamicsAndHeat" {
    $mtd: "solve_heat_equation_1d"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "solve_heat_equation_1d_cn"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> Result[$arr[float64], ThermodynamicsError]; # Crank-Nicolson, unconditionally stable
    $mtd: "solve_heat_equation_1d_async"(&$arr[float64] u0_K, float64 alpha_m2_s, float64 dx_m, float64 dt_s, u32 steps) -> $handle[Result[$arr[float64], ThermodynamicsError]];
    $mtd: "fourier_conduction_flux"(float64 k_W_mK, &$arr[float64] grad_T) -> $arr[float64];
    $mtd: "wien_peak_wavelength_m"(float64 temp_K) -> Result[float64, ThermodynamicsError];
}
```

Boundary conditions of the heat solvers: Dirichlet at both ends (first and last element of `u0_K` are held fixed). The explicit scheme requires $Fo=\alpha\,\Delta t/\Delta x^2\le1/2$; violation returns `Err(ERR_THERMO_UNSTABLE_TIMESTEP)` instead of producing a diverging field. Crank–Nicolson solves a tridiagonal system per step (Thomas algorithm, $O(N)$, no pivoting needed because the matrix is diagonally dominant). Workspace is `2*N` `float64` in `$tier0_cache`; larger grids spill to `$tier2_dram`.

---

# 35. MIXTURES, FUGACITY, FLASH, CHEMICAL EQUILIBRIUM & NASA POLYNOMIALS (new; upstream: Cantera, CoolProp, `thermo`, `chemicals`)

## 35.1 Mixture EOS with one-fluid mixing rules

For component mole fractions $x_i$ and binary interaction parameters $k_{ij}$ (default 0): $a_m=\sum_i\sum_jx_ix_j\sqrt{a_ia_j}(1-k_{ij})$, $b_m=\sum_ix_ib_i$. The fugacity coefficient of component $i$ in a cubic EOS (PR form):
$$\ln\varphi_i=\frac{b_i}{b_m}(Z-1)-\ln(Z-B)-\frac{A}{2\sqrt2B}\Bigl(\frac{2\sum_jx_ja_{ij}}{a_m}-\frac{b_i}{b_m}\Bigr)\ln\frac{Z+(1+\sqrt2)B}{Z+(1-\sqrt2)B}$$
with $A=a_mP/R^2T^2$, $B=b_mP/RT$.

## 35.2 Isothermal flash (Rachford–Rice, successive substitution + Newton)

Given feed $z_i$, $T$, $P$: initial $K_i$ from Wilson, $K_i=\dfrac{P_{c,i}}{P}\exp\bigl[5.373(1+\omega_i)(1-T_{c,i}/T)\bigr]$; solve $\sum_i\dfrac{z_i(K_i-1)}{1+\beta(K_i-1)}=0$ for vapour fraction $\beta\in[\beta_{min},\beta_{max}]$ (Newton with bisection fallback, monotonic in $\beta$), update $K_i=\varphi_i^L/\varphi_i^V$, iterate until $\max|\ln K_i^{new}-\ln K_i^{old}|<10^{-10}$ (max 200 successive-substitution iterations, then switch to a second-order accelerated step). Trivial-solution check: if all $K_i\to1$ the result is `single_phase` and a Michelsen stability test (tangent-plane distance) decides stability. Non-convergence returns `ERR_THERMO_NONCONVERGENT_FLASH`.

## 35.3 Chemical equilibrium by Gibbs minimisation

Minimise $G=\sum_in_i\mu_i$ subject to element balances $\mathbf{A}\mathbf n=\mathbf b$ and $n_i\ge0$ (RAND/Lagrange-multiplier Newton in $\ln n_i$ with step damping; same algorithm class as Cantera `equilibrate('TP'|'HP'|'UV'|'SP')` and NASA CEA). Adiabatic flame temperature = `equilibrate_hp`: solves $H(T,\mathbf n)=H_{reactants}$ at constant $P$ nested with the species distribution. Rule-of-thumb check: stoichiometric methane–air at 1 atm, 298 K reactants gives $T_{ad}\approx2226$ K (equilibrium, dissociation included) versus about 2328 K for the frozen (complete-combustion) estimate.

## 35.4 NASA 7-coefficient polynomials

$c_p/R=a_1+a_2T+a_3T^2+a_4T^3+a_5T^4$; $H/RT=a_1+a_2T/2+a_3T^2/3+a_4T^3/4+a_5T^4/5+a_6/T$; $S/R=a_1\ln T+a_2T+a_3T^2/2+a_4T^3/3+a_5T^4/4+a_7$. Two temperature ranges per species (low $200$-$1000$ K, high $1000$-$6000$ K) joined at $T_{mid}$ (continuous in $c_p$, $H$, $S$ to $<10^{-6}$ relative). Data files in the NASA-7 `.nasa7` text format are read by the `$std::science::thermodynamics::species_db` loader (ASYNC `load`, since it reads a file; once loaded, evaluation is `COMPUTE`).

```vetra
$struct: SpeciesThermo {
    $string name;
    float64 t_low_K;
    float64 t_mid_K;
    float64 t_high_K;
    Arr[float64:7] coeffs_low;
    Arr[float64:7] coeffs_high;
    float64 molar_mass_kg_mol;
    $arr[$string] elements;                # element symbols
    $arr[i32] element_counts;
}

$struct: FlashResult {
    float64 vapour_fraction_beta;
    $arr[float64] x_liquid;
    $arr[float64] y_vapour;
    $arr[float64] k_values;
    u32 iterations;
    bool single_phase;
}

$cls: "MixtureThermo" {
    $mtd: "fugacity_coefficients"(EosKind kind, &$arr[float64] x, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, &$arr[float64] kij_flat) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "flash_tp"(&$arr[float64] z_feed, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, EosKind kind <- EosKind::PengRobinson) -> Result[FlashResult, ThermodynamicsError];
    $mtd: "flash_tp_async"(&$arr[float64] z_feed, float64 T_K, float64 P_Pa, &$arr[FluidCriticalProps] fluids, EosKind kind <- EosKind::PengRobinson) -> $handle[Result[FlashResult, ThermodynamicsError]];
    $mtd: "bubble_point_p"(&$arr[float64] x, float64 T_K, &$arr[FluidCriticalProps] fluids) -> Result[float64, ThermodynamicsError];
    $mtd: "dew_point_p"(&$arr[float64] y, float64 T_K, &$arr[FluidCriticalProps] fluids) -> Result[float64, ThermodynamicsError];
    $mtd: "antoine_vapor_pressure_Pa"(float64 T_K, float64 A, float64 B, float64 C) -> Result[float64, ThermodynamicsError]; # log10(P/Pa) = A - B/(C + T)
}

$cls: "ChemicalEquilibrium" {
    $mtd: "equilibrate_tp"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 T_K, float64 P_Pa) -> Result[$arr[float64], ThermodynamicsError];
    $mtd: "equilibrate_hp"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 H_target_J, float64 P_Pa) -> Result[(float64 T_K, $arr[float64] n_mol), ThermodynamicsError];
    $mtd: "adiabatic_flame_temperature"(&CombustionReactionSpec rxn, &$arr[SpeciesThermo] species, float64 T_reactants_K, float64 P_Pa) -> Result[float64, ThermodynamicsError];
    $mtd: "equilibrate_tp_async"(&$arr[SpeciesThermo] species, &$arr[float64] n0_mol, float64 T_K, float64 P_Pa) -> $handle[Result[$arr[float64], ThermodynamicsError]];
}

$cls: "NasaPolynomials" {
    $mtd: "cp_over_R"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "h_over_RT"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "s_over_R"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
    $mtd: "gibbs_molar_J_mol"(&SpeciesThermo sp, float64 T_K) -> Result[float64, ThermodynamicsError];
}
```

Worked example (binary flash and a methane flame):

```vetra
$fn: "propane_butane_flash"() -> Result[FlashResult, ThermodynamicsError] {
    FluidCriticalProps c3 <- FluidCriticalProps{ substance_name <- "propane", tc_K <- 369.83, pc_Pa <- 4.248e6, acentric_omega <- 0.152, molar_mass_kg_mol <- 44.097e-3 };
    FluidCriticalProps c4 <- FluidCriticalProps{ substance_name <- "n-butane", tc_K <- 425.12, pc_Pa <- 3.796e6, acentric_omega <- 0.200, molar_mass_kg_mol <- 58.123e-3 };
    $arr[FluidCriticalProps] comps <- [c3, c4];
    $arr[float64] z <- [0.5, 0.5];
    # 350 K, 1.2 MPa lies between the bubble and dew pressures of the 50/50 mixture -> two-phase
    $ret MixtureThermo::flash_tp(&z, 350.0, 1.2e6, &comps, EosKind::PengRobinson);
}
```

---

# 36. HEAT TRANSFER CORRELATIONS, EXCHANGERS & RADIATION (new; upstream: `ht`, `fluids`, Incropera/Cengel correlations)

| Group | Relations | API |
| :--- | :--- | :--- |
| Dimensionless numbers | $Re=\rho uL/\mu$, $Pr=c_p\mu/k$, $Nu=hL/k$, $Bi=hL_c/k$, $Fo=\alpha t/L^2$, $Ra=g\beta\Delta TL^3/(\nu\alpha)$ | `reynolds`, `prandtl`, `nusselt`, `biot`, `fourier_number`, `rayleigh` |
| Internal forced convection | Dittus–Boelter $Nu=0.023Re^{0.8}Pr^n$ ($n=0.4$ heating, $0.3$ cooling; $Re>10^4$, $0.6<Pr<160$); Gnielinski $Nu=\dfrac{(f/8)(Re-1000)Pr}{1+12.7\sqrt{f/8}(Pr^{2/3}-1)}$ ($3000<Re<5\times10^6$); laminar fully-developed $Nu=3.66$ (const $T_w$), $4.36$ (const flux) | `nusselt_dittus_boelter`, `nusselt_gnielinski`, `nusselt_laminar_tube` |
| External flow | Churchill–Bernstein cylinder, Whitaker sphere, flat plate $Nu_x=0.332Re_x^{1/2}Pr^{1/3}$ (laminar) | `nusselt_cylinder_cb`, `nusselt_sphere_whitaker`, `nusselt_plate` |
| Natural convection | Churchill–Chu vertical plate $Nu=\Bigl\{0.825+\dfrac{0.387Ra^{1/6}}{[1+(0.492/Pr)^{9/16}]^{8/27}}\Bigr\}^2$ | `nusselt_natural_vertical_plate` |
| Lumped capacitance | $T(t)=T_\infty+(T_0-T_\infty)e^{-t/\tau}$, $\tau=\rho Vc_p/(hA)$, valid for $Bi<0.1$ | `lumped_cooling_temperature` |
| Heat exchangers | LMTD $\Delta T_{lm}=(\Delta T_1-\Delta T_2)/\ln(\Delta T_1/\Delta T_2)$ with $F$-correction; $\varepsilon$-NTU: counterflow $\varepsilon=\dfrac{1-e^{-NTU(1-C_r)}}{1-C_re^{-NTU(1-C_r)}}$ ($C_r<1$), parallel $\varepsilon=\dfrac{1-e^{-NTU(1+C_r)}}{1+C_r}$ | `lmtd`, `effectiveness_ntu`, `ntu_from_effectiveness` |
| Radiation | grey-body exchange $q_{12}=\sigma(T_1^4-T_2^4)/(\frac{1-\epsilon_1}{\epsilon_1A_1}+\frac{1}{A_1F_{12}}+\frac{1-\epsilon_2}{\epsilon_2A_2})$; view-factor reciprocity $A_iF_{ij}=A_jF_{ji}$, summation $\sum_jF_{ij}=1$ | `grey_body_exchange`, `view_factor_parallel_discs`, `radiosity_network_solve` |

Edge cases: LMTD with $\Delta T_1=\Delta T_2$ uses the limit $\Delta T_{lm}=\Delta T_1$ (no division by zero); $C_r=1$ counterflow uses $\varepsilon=NTU/(1+NTU)$; $Bi\ge0.1$ in `lumped_cooling_temperature` returns `Err(ERR_THERMO_OUT_OF_VALIDITY)` unless `allow_invalid <- true`.

```vetra
$cls: "HeatTransfer" {
    $mtd: "nusselt_gnielinski"(float64 Re, float64 Pr, float64 darcy_f) -> Result[float64, ThermodynamicsError];
    $mtd: "nusselt_dittus_boelter"(float64 Re, float64 Pr, bool heating) -> Result[float64, ThermodynamicsError];
    $mtd: "lumped_cooling_temperature"(float64 T0_K, float64 Tinf_K, float64 tau_s, float64 t_s, float64 biot, bool allow_invalid <- false) -> Result[float64, ThermodynamicsError];
    $mtd: "lmtd"(float64 dT1_K, float64 dT2_K) -> Result[float64, ThermodynamicsError];
    $mtd: "effectiveness_ntu"(float64 ntu, float64 c_ratio, bool counterflow) -> Result[float64, ThermodynamicsError];
    $mtd: "grey_body_exchange"(float64 T1_K, float64 T2_K, float64 eps1, float64 eps2, float64 A1_m2, float64 F12, float64 A2_m2) -> Result[float64, ThermodynamicsError];
}
```

---

# 37. ERROR MODEL, EXECUTION CLASSES, EDGE CASES, THREAD-SAFETY & TESTING

## 37.1 Error model and execution classes

```vetra
@error_band("E12540..E12559")
$enum: ThermodynamicsError : uint16 {
    ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE = 12540,    # legacy: NegativeAbsoluteTemperature; T <= 0 K
    ERR_THERMO_SECOND_LAW_ENTROPY_DECREASE   = 12541,    # legacy: SecondLawEntropyDecrease
    ERR_THERMO_SUPERCRITICAL_PHASE_AMBIGUITY = 12542,    # legacy: SupercriticalPhaseAmbiguity; phase label requested above (Tc, Pc)
    ERR_THERMO_NONCONVERGENT_FLASH           = 12543,    # legacy: NonConvergentFlashCalculation
    ERR_THERMO_INVALID_PARAMETER             = 12544,    # non-finite, negative pressure/volume/mole count, bad mole fractions (sum != 1 +- 1e-9)
    ERR_THERMO_OUT_OF_RANGE_IF97             = 12545,    # (P,T) outside IF97 regions 1-5
    ERR_THERMO_NO_REAL_ROOT                  = 12546,    # cubic EOS has no physical (Z > B) root
    ERR_THERMO_UNSTABLE_TIMESTEP             = 12547,    # explicit scheme Fo > 1/2
    ERR_THERMO_UNKNOWN_SUBSTANCE             = 12548,    # species not in the loaded database
    ERR_THERMO_COMPOSITION_INVALID           = 12549,    # element balance infeasible / negative moles
    ERR_THERMO_NOT_IN_TWO_PHASE              = 12550,    # quality requested outside the dome
    ERR_THERMO_OUT_OF_VALIDITY               = 12551,    # correlation validity (Bi, Re, Pr) violated
    ERR_THERMO_NO_CONVERGENCE                = 12552,    # generic iterative solver (equilibrium, wet-bulb, Monte Carlo)
    ERR_THERMO_DIMENSION_MISMATCH            = 12553     # array length mismatch (levels vs degeneracies, species vs n0)
}
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ThermodynamicsError` -> `@error_band("E12540..E12559")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The former bare variant names (`NegativeAbsoluteTemperature`, ...) are retired in favour of the `ERR_THERMO_*` spelling shown above (first four codes unchanged: E12540-E12543).

| API group | Execution class | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| EOS pressure, cycle closed forms, Carnot, Gibbs, radiation | `COMPUTE` | $O(1)$ | stack |
| Cubic roots `peng_robinson_compressibility_Z` | `COMPUTE` | $O(1)$ | stack |
| `SteamTableIapws97::*` (forward) | `COMPUTE` | $O(1)$ (about 40-100 flops) | coefficient tables `$tier2_dram` read-only, hot rows in `$tier0_cache` |
| `SteamTableIapws97::temperature_ph/properties_ps` (backward) | `COMPUTE` | $O(1)$ (regions 1,2) / bounded Newton (region 3) | as above |
| `solve_heat_equation_1d` | `COMPUTE` up to `N*steps <= 2^20`, else use `_async` | $O(N\cdot\text{steps})$ | `2N` float64 workspace |
| `*_async` variants (heat, flash, equilibrium, Ising) | `ASYNC` (`$handle[Result[...]]`) | as sync twin | chunked, yields to `$tc` every 64 sweeps / 256 iterations |
| `species_db::load` | `ASYNC` (file read) | $O(\text{file})$ | `$tier2_dram` |
| SYNC-GATE | none | - | the library never takes a SYNC-GATE |

## 37.2 Edge cases

| Condition / Operation | Behaviour / `ThermodynamicsError` | Notes |
| :--- | :--- | :--- |
| `T_K <= 0.0` in any EOS, Carnot, or statistical function | `Err(ThermodynamicsError::ERR_THERMO_NEGATIVE_ABSOLUTE_TEMPERATURE)` | Third Law / Kelvin scale boundary |
| `carnot_efficiency(T_cold, T_hot)` with `T_cold > T_hot` | `Err(ERR_THERMO_SECOND_LAW_ENTROPY_DECREASE)` (never clamped; resolves the earlier "clamped or Err" ambiguity) | Physical heat engine requires `0 < T_cold < T_hot`; `T_cold == T_hot` returns `Ok(0.0)` |
| `bose_einstein_occ(E, mu, T)` with `E <= mu` | Returns `+Inf` at `E == mu` (BEC onset); `E < mu` returns `NaN` | Boson chemical potential satisfies `mu <= E_ground` |
| `fermi_dirac_occ` with `(E-mu)/kT` > 700 or < -700 | saturates to 0.0 / 1.0 without overflow (uses $1/(1+e^x)$ with sign-split) | |
| `solve_eos_molar_volume` above $T_c$ | returns `(v, v)` (liquid == vapour root) | |
| `region_properties_pt` outside IF97 | `Err(ERR_THERMO_OUT_OF_RANGE_IF97)` | $P>100$ MPa (50 MPa region 5), $T<273.15$ K or $>2273.15$ K |
| `saturation_pressure_t` with `T > 647.096` or `< 273.16` | `Err(ERR_THERMO_OUT_OF_RANGE_IF97)` | |
| `two_phase_quality` with `h` outside $[h_f,h_g]$ | `Err(ERR_THERMO_NOT_IN_TWO_PHASE)` | |
| `NaN` input to any function | `Err(ERR_THERMO_INVALID_PARAMETER)` where a `Result` is returned; plain-`float64` functions propagate `NaN` | |
| `canonical_partition_Z` with empty or mismatched arrays | `Err`/`NaN` per signature: `canonical_partition_thermo` returns `NaN`s; `Result` APIs return `ERR_THERMO_DIMENSION_MISMATCH` | |

## 37.3 Thread-safety and ownership

`EquationOfState`, `GibbsHelmholtz`, `SteamTableIapws97`, `NasaPolynomials`, `HeatTransfer` and `PowerCycleAndEosSolver` are stateless & `$sync`-safe (read-only shared tables); 1D heat equation workspaces reside in `$vmem.$tier0_cache`. `MixtureThermo` and `ChemicalEquilibrium` allocate per-call scratch (`$tier1_vram` is never used; scratch is `$tier2_dram` above 64 KiB). `IsingMetropolis::run` owns its RNG (seeded from `seed`) and is deterministic: identical `IsingConfig` yields bitwise-identical results on x86-64 and ARM64 because all reductions use a fixed summation order (no FMA contraction reordering across targets: the Metropolis acceptance table `exp(-dE/kT)` is precomputed once per call).

## 37.4 Determinism and numerics

- IF97 evaluation uses Horner form with fixed coefficient order; results are bit-reproducible per target but may differ by 1 ulp between x86-64 FMA and ARM64 FMA builds when `$fast_math` is on; with the default strict profile both contract identically (`fma` used in the same places).
- `expm1`/`log1p` are used in Planck and Bose–Einstein forms (`1/(expm1(x))`) to avoid cancellation at small $x$; Planck radiance overflow guard: for $hc/\lambda k_BT>700$ the result is `0.0` exactly.

## 37.5 Testing and benchmarks

```vetra
$test: "science_thermo_carnot_and_gibbs_smoke" {
    assert_true(abs(EquationOfState::carnot_efficiency(300.0, 600.0).unwrap() - 0.5) < 1e-12);
    $var: float64 dg <- GibbsHelmholtz::delta_g(-10000.0, 300.0, -20.0);
    assert_true(abs(dg - (-4000.0)) < 1e-12);
    assert_true(simulate_rankine_brayton_cycle(-10.0, 500.0, 10.0).is_err());
}

$test: "science_thermo_if97_verification_point" {
    # IAPWS-IF97 verification: Region 1, T = 300 K, P = 3 MPa -> v = 0.100215168e-2 m^3/kg, h = 115.331273 kJ/kg
    ThermoState s <- SteamTableIapws97::region_properties_pt(3.0e6, 300.0).unwrap();
    assert_true(abs(s.volume_m3 - 0.100215168e-2) < 1e-11);
}

$test: "science_thermo_saturation_roundtrip" {
    float64 ps <- SteamTableIapws97::saturation_pressure_t(373.15).unwrap();       # about 101.418 kPa (IF97)
    float64 ts <- SteamTableIapws97::saturation_temperature_p(ps).unwrap();
    assert_true(abs(ts - 373.15) < 1e-7);
}

$test: "science_thermo_otto_diesel_limit" {
    # Diesel efficiency tends to Otto as the cutoff ratio tends to 1
    float64 eo <- PowerCycleAndEosSolver::otto_cycle_efficiency(10.0, 1.4);
    float64 ed <- PowerCycleAndEosSolver::diesel_cycle_efficiency(10.0, 1.000001, 1.4);
    assert_true(abs(eo - ed) < 1e-5);
}

$test: "science_thermo_heat_equation_stability_guard" {
    # Fo = 1e-4 * 1.0 / 1e-4 = 1 > 0.5 -> must refuse the explicit scheme
    assert_true(ThermodynamicsAndHeat::solve_heat_equation_1d([300.0, 300.0, 300.0], 1.0e-4, 0.01, 1.0, 10).is_err());
}

$bench: "if97_region1_property_eval"(iterations: 10_000_000, warmup: 100_000) {
    black_box(SteamTableIapws97::region_properties_pt(3.0e6, 300.0));
}

$bench: "pr_compressibility_cubic_roots"(iterations: 20_000_000, warmup: 100_000) {
    black_box(PowerCycleAndEosSolver::peng_robinson_compressibility_Z(320.0, 10.0e6, &co2_props));
}
```

## 37.6 Authoritative `$export` manifest

```vetra
$export: {
    EosKind, ThermoProcess, ThermoState, EquationOfState,
    GibbsHelmholtz, StatMechEngine, StatMechTables, IsingConfig, IsingResult, IsingMetropolis,
    ThermodynamicCycleType, EquationOfStateModel, FluidCriticalProps, CyclePerformanceReport,
    SteamTableIapws97, PsychrometricState, CombustionReactionSpec, StatisticalPartitionEngine,
    ThermodynamicsAndHeat, PowerCycleAndEosSolver, SpeciesThermo, FlashResult,
    MixtureThermo, ChemicalEquilibrium, NasaPolynomials, HeatTransfer,
    ThermodynamicsError, $state_thermo_reservoir_uninitialized, $state_thermo_isentropic_compression, $state_thermo_isobaric_heat_addition,
    $state_thermo_isentropic_expansion, $state_thermo_isobaric_heat_rejection, $state_thermo_equilibrium_converged, $state_thermo_second_law_violation,
    ThermodynamicCycleStateMachine, simulate_rankine_brayton_cycle
};
```

---

# 38. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream (language / library) | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.constants` | `R`, `k`, `N_A`, `sigma`, `Wien`, `convert_temperature` | Section 29.1 constants; `celsius_to_K` |
| Python CoolProp | `PropsSI('H','T',T,'P',P,'Water')` | `SteamTableIapws97::region_properties_pt` (water); other fluids via cubic EOS `solve_eos_*` (Helmholtz multiparameter EOS for non-water fluids: not provided) |
| Python `iapws` | `IAPWS97(T=,P=)`, `IAPWS95` | `SteamTableIapws97` and `Formulation::Iapws95` |
| Python Cantera | `Solution.equilibrate('HP')`, `adiabatic_flame_temperature` | `ChemicalEquilibrium::equilibrate_hp`, `adiabatic_flame_temperature`; reaction kinetics (`ReactorNet`, `Reaction` rates): see [`std-physics-library.md`](std-physics-library.md) for the kinetics scope - not provided here |
| Python `thermo`/`chemicals` | `PR`, `FlashVL`, `Antoine` | `EquationOfState`, `MixtureThermo::flash_tp`, `antoine_vapor_pressure_Pa` |
| Python `ht`/`fluids` | `Nu_conv_internal`, `LMTD`, `effectiveness_NTU` | Section 36 `HeatTransfer` |
| C++ Boost.Math/`<cmath>` | `std::expm1`, `log1p` for Planck | used internally (Section 37.4) |
| C++ `<numbers>` / `std::riemann_zeta` | $\zeta(3/2)$ for BEC | `$std::numerics::riemann_zeta`, used by `bec_critical_temperature` |
| Java Apache Commons Math | `ode`, `analysis.integration` | Debye integral uses `$std::advmath` Gauss-Legendre; heat PDE built in |
| Rust `uom`, `peroxide` | typed units | typed units: `$std::science::units` (see [`std-physics-library.md`](std-physics-library.md)); this library takes raw `float64` SI |
| Fortran NASA CEA / `thermo.inp` | NASA-7/9 polynomials | `NasaPolynomials` (NASA-9 not provided; convert to 7-coefficient form with the `nasa9_to_7` tool) |
| Not provided | Reaction kinetics, CFD, REFPROP-class multiparameter EOS for non-water fluids, GPU-batched property tables | out of scope (separate packages) |

---

# 39. SCIENCE PACKAGE MEMBER: ELECTRODYNAMICS, MAXWELL EQUATIONS & WAVEGUIDES ($std::science::electrodynamics)

- **NOTE**: Member #3 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::electrodynamics`, utilizing vector calculus operators from [`$std::advmath::fields`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: closed-form evaluators (fields of point charges, wires and loops, Lorentz force, skin depth, VSWR, waveguide modes, plasma parameters, boosts) are pure computation: **COMPUTE**, allocation-free except where a result is an array. `MaxwellFdtdSolver::step_yee_curl_eh` over a grid of `>= 2^20` cells, `solve_poisson_potential`, `NF2FF`/RCS sweeps and the `FDFD` mode solver are **ASYNC**: they return `$handle[Result[T, ElectrodynamicsError]]`, complete through `$intr`/`$intr_cycle`, and are cancellable. Nothing here is a SYNC-GATE. The per-API table is in 6.3.
- **NOTE (units and conventions)**: SI throughout (`V`, `A`, `T`, `Hz`, `m`); angles in radians; time-harmonic phasors use `exp(+j w t)` (engineering convention; `Z = R + j X`, inductor `+j w L`). Minkowski metric of this document: signature `(-, +, +, +)` with `x0 = c t` (`minkowski_norm_sq = -(c t)^2 + x^2 + y^2 + z^2`); the quantum document uses `(+, -, -, -)` and states it. CODATA-2022 constants, as exported by `$std::science::constants`: `C_LIGHT = 299792458 m/s` (exact), `MU_0 = 1.25663706127e-6 N/A^2` (no longer exact), `EPS_0 = 8.8541878188e-12 F/m`, `Z_0 = sqrt(MU_0/EPS_0) = 376.730313412 ohm`, `E_CHARGE = 1.602176634e-19 C` (exact), `M_ELECTRON = 9.1093837139e-31 kg`, `K_BOLTZMANN = 1.380649e-23 J/K` (exact), `K_COULOMB = 1/(4 pi EPS_0) = 8.9875517862e9 N m^2/C^2`.

## 39.0 Sub-table of contents

40. Electrostatics, Magnetostatics & Lorentz–Maxwell Solvers
41. Multipole Expansions, Waveguides, Antennas & Plasma MHD
42. FDTD Yee-Lattice Pipeline, Hardware Tier Bindings & Formal `$stmac`
43. End-to-End Worked Example
44. Errors, Missing Structs & Edge Cases
45. Normative Formulas and Numerics (6.1 closed forms, 6.2 FDTD numerics, 6.3 execution classes, 6.4 verified reference values, 6.5 tests/benches, 6.6 migration, 6.7 not provided)

---

# 40. ELECTROSTATICS, MAGNETOSTATICS & LORENTZ–MAXWELL SOLVERS (`$std::science::electrodynamics`)

| Electrodynamic Domain | Fundamental Laws & Equations | Key Solvers & Outputs |
| :--- | :--- | :--- |
| **Electrostatics** | Coulomb $\mathbf{F} = \frac{1}{4\pi\varepsilon_0}\frac{q_1 q_2}{r^2}\hat{\mathbf{r}}$, **Gauss's Law** $\nabla\cdot\mathbf{E}=\rho/\varepsilon_0$, $\mathbf{E}=-\nabla V$, $\nabla^2 V = -\rho/\varepsilon$ | `coulomb_force`, `electric_field_and_potential`, `solve_electrostatic_poisson`, `capacitance_from_geometry`, multipole expansion |
| **Magnetostatics & Induction** | **Lorentz Force** $\mathbf{F}=q(\mathbf{E}+\mathbf{v}\times\mathbf{B})$, **Biot–Savart** $\frac{\mu_0}{4\pi}\int \frac{I d\mathbf{l}\times\hat{\mathbf{r}}}{r^2}$, **Ampère**, **Faraday–Lenz** $\mathcal{E} = -\frac{d\Phi_B}{dt}$, Inductance $M_{12}$ Neumann | `lorentz_force`, `biot_savart_wire`, `neumann_mutual_inductance`, `faraday_emf`, `magnetic_energy_density` |
| **Full Maxwell & FDTD** | $\nabla\times\mathbf{E}=-\partial_t\mathbf{B}$, $\nabla\times\mathbf{H}=\mathbf{J}+\partial_t\mathbf{D}$ on staggered 3D Yee grid + PML absorbing boundaries | `MaxwellFdtdSolver`, **Poynting Vector** $\mathbf{S}=\mathbf{E}\times\mathbf{H}$, skin depth $\delta$, radiation Larmor / Liénard–Wiechert |
| **Transmission Lines & Waveguides** | Telegrapher eqs ($R,L,G,C$), characteristic impedance $Z_0$, Reflection $\Gamma$, **VSWR**, Smith Chart, **`TE_mn`/`TM_mn` Rectangular/Circular Waveguides** | `tline_input_impedance`, `vswr_and_gamma`, `waveguide_cutoff_mode`, `em_field_tensor_lorentz_boost` ($F^{\mu\nu}$) |

```vetra
$struct: PointCharge { float64 q_coulombs; Arr[float64:3] pos_m; Arr[float64:3] vel_mps; }

$cls: "Electrostatics" {
    $mtd: "coulomb_force"(PointCharge q1, PointCharge q2) -> Arr[float64:3];
    $mtd: "electric_field_and_potential"(&$arr[PointCharge] charges, Arr[float64:3] eval_r, float64 eps_r <- 1.0) -> (Arr[float64:3] E_vec, float64 V_volt);
    $mtd: "electric_field_and_potential_checked"(&$arr[PointCharge] charges, Arr[float64:3] eval_r, float64 softening_m <- 0.0, float64 eps_r <- 1.0) -> Result[(Arr[float64:3] E_vec, float64 V_volt), ElectrodynamicsError];   # r == 0 and softening 0 -> ERR_ELECTRODYNAMICS_SINGULAR_GREEN_KERNEL; softening > 0 uses the Plummer kernel 1/(r^2 + eps^2)^(3/2)
    $mtd: "solve_poisson_potential"(Fn[float64(float64, float64)] rho_xy, Arr[float64:2] xlim, Arr[float64:2] ylim, u32 nx, u32 ny, float64 eps_r <- 1.0) -> Mat[float64];
    $mtd: "energy_density"(Arr[float64:3] E_vec, Arr[float64:3] D_vec) -> float64; # 0.5 * E dot D
}

$cls: "MagnetostaticsAndInduction" {
    $mtd: "lorentz_force"(float64 q, Arr[float64:3] E_field, Arr[float64:3] v, Arr[float64:3] B_field) -> Arr[float64:3];
    $mtd: "biot_savart_wire"(&$arr[Arr[float64:3]] wire_segments, float64 current_I, Arr[float64:3] eval_r) -> Arr[float64:3];
    $mtd: "neumann_mutual_inductance"(&$arr[Arr[float64:3]] loop1, &$arr[Arr[float64:3]] loop2) -> float64;
    $mtd: "faraday_emf"(Fn[float64(float64)] flux_phi_t, float64 t) -> float64;
}

$cls: "MaxwellFdtdSolver" {
    $field: Arr[u32:3] yee_dims;
    $field: float64 dx_m; $field: float64 dt_sec;
    $mtd: "new"(Arr[u32:3] dims, float64 dx_m) -> MaxwellFdtdSolver;
    $mtd: "step_yee_curl_eh"() -> void;
    $mtd: "poynting_vector"(Arr[float64:3] E_vec, Arr[float64:3] H_vec) -> Arr[float64:3];
    $mtd: "skin_depth_m"(float64 freq_hz, float64 sigma_s_m, float64 mu_r <- 1.0) -> float64;
    $mtd: "tline_reflection_vswr"(cmplx-float64 Z_load, cmplx-float64 Z0) -> Result[(cmplx-float64 gamma, float64 vswr, float64 return_loss_db), ElectrodynamicsError];   # Gamma = (ZL-Z0)/(ZL+Z0); |Gamma| = 1 -> vswr = +Inf; Gamma = 0 -> return loss = +Inf
    $mtd: "waveguide_cutoff_hz"(u32 m, u32 n, float64 broad_a_m, float64 height_b_m, float64 eps_r <- 1.0) -> float64;
    $mtd: "em_tensor_boost"(&Mat[float64] F_munu_4x4, Arr[float64:3] beta_v_over_c) -> Mat[float64];
}

$export: {
    PointCharge, Electrostatics, MagnetostaticsAndInduction, MaxwellFdtdSolver,
    MaxwellFieldTensor, MultipoleExpansion, WaveguideModeSolver, AntennaPattern,
    RelativisticFourVector, LorentzBoostMatrix, PlasmaDispersionSolver, MagnetohydrodynamicsEngine,
    ElectrodynamicsError, FdtdYeeGridConfig, ElectrostaticsMagnetostatics, ElectrodynamicsWaves, WaveguideModeResult, WaveguideGeometry, PropagationModeType, $state_em_grid_uninitialized, $state_em_boundary_configured,
    $state_em_e_field_stepping, $state_em_h_field_stepping, $state_em_pml_absorbing, $state_em_poynting_converged,
    $state_em_cfl_instability_fault, ElectrodynamicsFdtdStateMachine, run_fdtd_maxwell_pipeline
};
```

---

# 41. MULTIPOLE EXPANSIONS, WAVEGUIDES, ANTENNAS & PLASMA MHD (`$std::science::electrodynamics::waveguides`)

## 41.1 Spherical Multipoles, Rectangular/Cylindrical Waveguides & Phased-Array Antennas
- **Spherical Harmonic Multipole Expansion**: Electric and magnetic multipole moments ($q_{lm}, m_{lm}$), vector spherical harmonics ($\mathbf{X}_{lm}$), near-field to far-field (`NF2FF`) Chu–Stratton radiation transformations, and Radar Cross Section (`RCS` $\sigma_{\text{RCS}}$) bistatic/monostatic solvers.
- **Guided Waves & Cavities (`WaveguideModeSolver`)**: Exact analytical and finite-difference frequency-domain (`FDFD`) mode solvers for $\text{TE}_{mn}$, $\text{TM}_{mn}$, and hybrid $\text{HE}/\text{EH}$ modes in rectangular, circular, coaxial, and microstrip transmission lines; cutoff frequency $f_c$, group velocity $v_g$, impedance $Z_0$, and S-parameter scattering matrices ($S_{ij}$, ABCD, T-matrix).
- **Plasma Physics & Magnetohydrodynamics (`MagnetohydrodynamicsEngine`)**: Debye length $\lambda_D$, plasma frequency $\omega_{pe}$, Appleton–Hartree magnetized cold-plasma dispersion relation, Alfvén wave velocity $v_A = B / \sqrt{\mu_0 \rho}$, and ideal/resistive MHD induction equation solvers ($\partial \mathbf{B}/\partial t = \nabla \times (\mathbf{v} \times \mathbf{B}) + \eta \nabla^2 \mathbf{B}$).

```vetra
$enum: WaveguideGeometry { Rectangular, Circular, Coaxial, Microstrip, DielectricSlab }
$enum: PropagationModeType { TE, TM, TEM, HybridHE, HybridEH }
@error_band("E12460..E12479")
$enum: ElectrodynamicsError : uint16 {
    ERR_ELECTRODYNAMICS_CFL_COURANT_VIOLATION    = 12460,   # courant_number > 1 (normalised, see 6.2) before launching FDTD (legacy CflCourantViolation)
    ERR_ELECTRODYNAMICS_EVANESCENT_CUTOFF_MODE   = 12461,   # operating frequency <= cutoff of the requested mode (legacy EvanescentCutoffMode)
    ERR_ELECTRODYNAMICS_PML_REFLECTION_DIVERGENCE = 12462,  # CPML auxiliary field grew (late-time instability) (legacy PmlReflectionDivergence)
    ERR_ELECTRODYNAMICS_SUPERLUMINAL_BETA_ERROR  = 12463,   # |v| >= C_LIGHT in a boost (legacy SuperluminalBetaError)
    ERR_ELECTRODYNAMICS_SINGULAR_GREEN_KERNEL    = 12464,   # observation point on a source (r = 0) in a checked evaluator (legacy SingularGreenKernel)
    ERR_ELECTRODYNAMICS_INVALID_PARAMETER        = 12465,   # eps_r <= 0, mu_r <= 0, sigma < 0, freq <= 0, dx <= 0, negative length
    ERR_ELECTRODYNAMICS_INVALID_MODE_INDEX       = 12466,   # TE00, or TM with m = 0 or n = 0 (no such mode)
    ERR_ELECTRODYNAMICS_GRID_TOO_SMALL           = 12467,   # fewer than 2 cells per axis, or interior smaller than twice the CPML thickness
    ERR_ELECTRODYNAMICS_NON_FINITE_FIELD         = 12468,   # NaN/Inf appeared in an E/H component during stepping
    ERR_ELECTRODYNAMICS_IMPEDANCE_UNDEFINED      = 12469,   # Z_load + Z0 == 0 or Z0 == 0 in a reflection coefficient
    ERR_ELECTRODYNAMICS_DIM_MISMATCH             = 12470,   # array / matrix shapes incompatible (F must be 4x4, S-matrices 2x2)
    ERR_ELECTRODYNAMICS_SOURCE_OUTSIDE_GRID      = 12471,   # source or probe index outside the Yee lattice
    ERR_ELECTRODYNAMICS_ENERGY_CONSERVATION      = 12472,   # lossless run drifted beyond the energy-conservation tolerance
    ERR_ELECTRODYNAMICS_CANCELLED                = 12473    # CancelToken fired on an _async operation
}

$struct: MaxwellFieldTensor {
    Mat[float64] f_covariant_4x4;           # F_{\mu\nu} antisymmetric electromagnetic tensor
    Mat[float64] f_contravariant_4x4;       # F^{\mu\nu}
    Mat[float64] dual_hodge_4x4;            # *F^{\mu\nu}
    float64 lorentz_invariant_1;            # 2(B^2 - E^2/c^2)
    float64 lorentz_invariant_2;            # E . B / c
}

$struct: MultipoleExpansion {
    u32 max_degree_l;
    $arr[cmplx-float64] electric_qlm;
    $arr[cmplx-float64] magnetic_mlm;
    float64 total_radiated_power_W;
}

$struct: WaveguideModeResult {
    PropagationModeType mode_type;
    u32 index_m;
    u32 index_n;
    float64 cutoff_freq_Hz;
    cmplx-float64 propagation_gamma;        # alpha + j*beta
    float64 phase_velocity_m_s;
    float64 group_velocity_m_s;
    cmplx-float64 wave_impedance_ohm;
}

$struct: RelativisticFourVector {
    float64 ct0;
    Arr[float64:3] spatial_xyz;
    $mtd: "minkowski_norm_sq"() -> float64; # -(ct)^2 + x^2 + y^2 + z^2
}

$struct: LorentzBoostMatrix {
    Mat[float64] lambda_4x4;
    Arr[float64:3] beta_vec;
    float64 gamma_factor;
}

$cls: "WaveguideModeSolver" {
    $mtd: "solve_rectangular_mode"(float64 width_a_m, float64 height_b_m, u32 m, u32 n, float64 freq_Hz, float64 eps_r <- 1.0, float64 mu_r <- 1.0, PropagationModeType mode <- PropagationModeType::TE) -> Result[WaveguideModeResult, ElectrodynamicsError];
    $mtd: "cascade_s_parameters"(&$arr[Mat[cmplx-float64]] s_matrices_2x2) -> Mat[cmplx-float64];
    $mtd: "phased_array_factor"(&$arr[Arr[float64:3]] element_positions_m, &$arr[cmplx-float64] excitations, float64 freq_Hz, float64 theta_rad, float64 phi_rad) -> cmplx-float64;
}

$cls: "MagnetohydrodynamicsEngine" {
    $mtd: "debye_length_m"(float64 temp_e_K, float64 density_ne_m3) -> float64;
    $mtd: "plasma_frequency_rad_s"(float64 density_ne_m3) -> float64;
    $mtd: "alfven_velocity_m_s"(float64 b_mag_T, float64 mass_density_kg_m3) -> float64;
    $mtd: "construct_maxwell_tensor"(Arr[float64:3] E_V_m, Arr[float64:3] B_T) -> MaxwellFieldTensor;
    $mtd: "lorentz_boost_four_vector"(&RelativisticFourVector x4, Arr[float64:3] v_m_s) -> Result[RelativisticFourVector, ElectrodynamicsError];
}
```

---

# 42. FDTD YEE-LATTICE PIPELINE, HARDWARE TIER BINDINGS & FORMAL `$stmac` SPECIFICATION

## 42.1 Multi-Scale Routine & Microprocessor Pipeline Integration
- **3D Yee-Grid FDTD Pipeline (`$pl` with `$threading <- SIME`, `$pipelining <- serial`)**: Leapfrog time-stepping stores $\mathbf{E}$ at integer steps and $\mathbf{H}$ at half steps (staggered in space as well as in time): $\mathbf{H}^{n+1/2}$ is advanced from $\mathbf{E}^{n}$ and then $\mathbf{E}^{n+1}$ from $\mathbf{H}^{n+1/2}$, across `$tier1_vram` / `$tier2_dram` tile buffers using `$nano_routine` SIMD curl stencils and Convolutional Perfectly Matched Layer (`CPML`) absorbing boundaries.
- **Courant–Friedrichs–Lewy (`CFL`) Guard**: Enforces $c \Delta t \sqrt{\Delta x^{-2} + \Delta y^{-2} + \Delta z^{-2}} \le 1$ before launching field-stepping stages.

```vetra
$struct: FdtdYeeGridConfig {
    Arr[u32:3] grid_dims;
    Arr[float64:3] cell_size_m;
    float64 dt_s;
    u32 cpml_thickness_cells <- 10u;
    float64 courant_number;           # normalised: S = c * dt * sqrt(1/dx^2 + 1/dy^2 + 1/dz^2); stable iff S <= 1 (6.2)
}

$struct: $state_em_grid_uninitialized {
    u64 session_id;
}

$struct: $state_em_boundary_configured {
    FdtdYeeGridConfig grid_cfg;
    bool cpml_ready;
}

$struct: $state_em_e_field_stepping {
    u64 step_index;
    float64 peak_electric_V_m;
}

$struct: $state_em_h_field_stepping {
    u64 step_index;
    float64 peak_magnetic_A_m;
}

$struct: $state_em_pml_absorbing {
    u64 step_index;
    float64 boundary_reflected_energy_J;
}

$struct: $state_em_poynting_converged {
    u64 total_steps;
    float64 steady_radiated_power_W;
    float64 energy_conservation_residual;
}

$struct: $state_em_cfl_instability_fault {
    ElectrodynamicsError error_code;
    float64 violated_courant_factor;
}

$stmac: ($name <- "ElectrodynamicsFdtdStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_em_grid_uninitialized,
        $struct:$state_em_boundary_configured,
        $struct:$state_em_e_field_stepping,
        $struct:$state_em_h_field_stepping,
        $struct:$state_em_pml_absorbing,
        $struct:$state_em_poynting_converged,
        $struct:$state_em_cfl_instability_fault
    ];
    $init: $struct:$state_em_grid_uninitialized;
    $terminal: [ $struct:$state_em_poynting_converged, $struct:$state_em_cfl_instability_fault ];

    $transition: (from: $state_em_grid_uninitialized,    to: $state_em_boundary_configured,   on: configure_yee_grid_and_cpml);
    $transition: (from: $state_em_boundary_configured,   to: $state_em_cfl_instability_fault, on: courant_cfl_exceeds_unity);
    $transition: (from: $state_em_boundary_configured,   to: $state_em_e_field_stepping,      on: begin_leapfrog_e_update);
    $transition: (from: $state_em_e_field_stepping,      to: $state_em_h_field_stepping,      on: advance_half_step_magnetic_curl);
    $transition: (from: $state_em_h_field_stepping,      to: $state_em_pml_absorbing,         on: attenuate_cpml_boundary_shells);
    $transition: (from: $state_em_pml_absorbing,         to: $state_em_e_field_stepping,      on: next_fdtd_time_step);
    $transition: (from: $state_em_pml_absorbing,         to: $state_em_poynting_converged,    on: nf2ff_steady_state_reached);
    $transition: (from: $state_em_pml_absorbing,         to: $state_em_cfl_instability_fault, on: non_finite_field_or_pml_divergence);
}

@tier_hint(vram)
$fn: "run_fdtd_maxwell_pipeline"(&FdtdYeeGridConfig cfg, u32 num_steps) -> Result[float64, ElectrodynamicsError] {
    $if (cfg.courant_number > 1.0) {
        $ret Err(ElectrodynamicsError::CflCourantViolation);
    }
    $pl: ($name <- "fdtd_yee_pipeline"; $threading <- SIME; $pipelining <- serial) {
        $stage: "update_electric_yee_curl" {
            # Vectorized curl(H) stencil update in L1/VRAM
        }
        $stage: "update_magnetic_yee_curl" {
            # Vectorized -curl(E) stencil update in L1/VRAM
        }
        $stage: "apply_cpml_auxiliary_psi" {
            # Recursive convolution CPML boundary absorption
        }
    }
    $ret Ok(0.0);
}
```

---

# 43. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: $std::science::electrodynamics::{ElectrostaticsMagnetostatics, ElectrodynamicsWaves, WaveguideModeSolver, WaveguideModeResult, MagnetohydrodynamicsEngine, MaxwellFieldTensor, ElectrodynamicsError};

$fn: "entry_electrodynamics_demo"() -> Result[i32, ElectrodynamicsError] {
    # 1. Skin depth in copper (sigma = 5.96e7 S/m, mu_r = 1) at 10 GHz: delta = 1/sqrt(pi f mu sigma) = 0.652 um
    $var: float64 skin_cu <- ElectrodynamicsWaves::skin_depth_m(10.0e9, 5.96e7, 1.0);
    # Poynting vector of E = 100 V/m along y and H = 1e-4 A/m along z: S = E x H = (0.01, 0, 0) W/m^2
    $var: Arr[float64:3] S_poynting <- ElectrodynamicsWaves::poynting_vector([0.0, 100.0, 0.0], [0.0, 0.0, 1.0e-4]);

    # 2. X-band WR-90 rectangular waveguide, TE10 at 10 GHz: fc = 6.557 GHz, vg = 0.755 c, Z_TE = 498.97 ohm, beta = 158.24 rad/m
    $var: WaveguideModeResult te10 <- WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 1u, 0u, 10.0e9)?;

    # 3. Covariant Maxwell field tensor F_{mu nu} for E = (0, 1e5, 0) V/m, B = (0, 0, 0.5) T
    $var: MaxwellFieldTensor F_munu <- MagnetohydrodynamicsEngine::construct_maxwell_tensor([0.0, 1.0e5, 0.0], [0.0, 0.0, 0.5]);

    # 4. Mismatched line: ZL = 100 ohm on Z0 = 50 ohm -> gamma = 1/3, VSWR = 2, return loss = 9.54 dB
    $var: (cmplx-float64, float64, float64) refl <- ElectrodynamicsWaves::tline_reflection_vswr(100.0 + 0.0j, 50.0 + 0.0j)?;
    $ret Ok(0);
}
```

---

# 44. ERRORS, MISSING STRUCTS & EDGE CASES (ANTENNA PATTERN, PLASMA DISPERSION)

## 44.1 Missing Structs & Aliases (`AntennaPattern`, `PlasmaDispersionSolver`, `ElectrostaticsMagnetostatics`, `ElectrodynamicsWaves`)

```vetra
$type: ElectrostaticsMagnetostatics <- MagnetostaticsAndInduction;
$type: ElectrodynamicsWaves         <- MaxwellFdtdSolver;

$struct: AntennaPattern {
    $arr[float64] theta_rad;
    $arr[float64] phi_rad;
    $arr[float64] gain_dbi;
    float64 directivity_dbi;
    float64 half_power_beamwidth_rad;
}

$cls: "PlasmaDispersionSolver" {
    $mtd: "appleton_hartree_n_sq"(float64 omega_rad_s, float64 omega_pe, float64 omega_ce, float64 nu_coll, float64 theta_B_rad, bool o_mode <- true) -> cmplx-float64;
    $mtd: "fried_conte_z"(cmplx-float64 zeta) -> cmplx-float64;
}
```

## 44.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `ElectrodynamicsError` | Notes |
| :--- | :--- | :--- |
| `lorentz_boost_four_vector` with `|v| >= C_LIGHT` | `Err(ElectrodynamicsError::SuperluminalBetaError)` | Requires `beta^2 < 1.0` |
| `solve_rectangular_mode` with `freq_Hz < fc` | `Err(ElectrodynamicsError::EvanescentCutoffMode)` | Or returns attenuated `alpha > 0` in `solve_mode_evanescent` |
| `electric_field_and_potential` at `eval_r == q.pos` | Returns `Inf` / `SingularGreenKernel` | Use regularized Plummer/softening radius in particle-in-cell |
| `MaxwellFdtdSolver` memory | `O(Nx * Ny * Nz)` in `$vmem.$tier1_vram` / `$tier2_dram` | 6 field components (`Ex, Ey, Ez, Hx, Hy, Hz`) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ElectrodynamicsError` -> `@error_band("E12460..E12479")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `Electrostatics`, `MagnetostaticsAndInduction`, `WaveguideModeSolver`, and `MagnetohydrodynamicsEngine` are stateless & `$sync`-safe; `MaxwellFdtdSolver` owns its Yee lattice arrays (`step_yee_curl_eh` is a mutating operation).

```vetra
$test: "science_electrodynamics_waveguide_and_lorentz_smoke" {
    $var: WaveguideModeResult wr90 <- WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 1u, 0u, 10.0e9).unwrap();
    # WR-90 TE10 cutoff is ~6.557 GHz
    assert_true(abs(wr90.cutoff_freq_Hz - 6.557e9) < 5.0e6);
    assert_true(WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 1u, 0u, 5.0e9).is_err());

    $var: RelativisticFourVector x4 <- RelativisticFourVector { ct0: 10.0, spatial_xyz: [3.0, 4.0, 0.0] };
    assert_true(MagnetohydrodynamicsEngine::lorentz_boost_four_vector(&x4, [C_LIGHT * 1.1, 0.0, 0.0]).is_err());
}
```

---

# 45. NORMATIVE FORMULAS AND NUMERICS

## 45.1 Closed forms implemented by the evaluators (SI, `exp(+j w t)`)

| Evaluator | Definition | Notes / edge behaviour |
| :--- | :--- | :--- |
| `coulomb_force(q1, q2)` | `F_on_2 = K_COULOMB q1 q2 (r2 - r1) / abs(r2 - r1)^3`; with `eps_r`: divide by `eps_r` | coincident charges -> `NaN` components (checked form errors, see 1); two `1 uC` charges `1 m` apart: `8.9876e-3 N` |
| `electric_field_and_potential` | `E = K sum q_i (r - r_i)/abs(r - r_i)^3`, `V = K sum q_i / abs(r - r_i)` (superposition) | `O(N_charges)`; at a charge `E` is `NaN`, `V` is `+-Inf`; Plummer softening available |
| `energy_density(E, D)` | `u = 0.5 E . D` (and `+ 0.5 B . H` for the full field) | linear media |
| `lorentz_force(q, E, v, B)` | `F = q (E + v x B)` | `abs(v) >= C_LIGHT` is not rejected here (non-relativistic force law); use `lorentz_boost_four_vector` for relativistic kinematics |
| `biot_savart_wire(segments, I, r)` | piecewise-straight wire: each segment `(a -> b)` contributes `mu0 I/(4 pi d) (cos t1 - cos t2) * unit(dl x d_vec)` with `d` the perpendicular distance | exact for straight segments (no discretisation error); `d = 0` on the wire -> `ERR_ELECTRODYNAMICS_SINGULAR_GREEN_KERNEL`. Check values: infinite straight wire `B = mu0 I / (2 pi r)` (`I = 1 A`, `r = 1 cm`: `2.0e-5 T`); circular loop centre `B = mu0 I / (2 R)` (`I = 1 A`, `R = 0.1 m`: `6.283e-6 T`); on-axis `B = mu0 I R^2 / (2 (R^2 + z^2)^(3/2))` |
| `neumann_mutual_inductance(loop1, loop2)` | `M = mu0/(4 pi) (closed) (closed) dl1 . dl2 / abs(r1 - r2)` evaluated by Gauss–Legendre on each segment | symmetric `M12 = M21`; overlapping loops -> singular kernel error |
| `faraday_emf(flux_fn, t)` | `emf = - d Phi_B / dt` by 5-point central difference with step `h = (eps)^(1/5) max(1, abs(t))` | `Phi_B` must be smooth near `t` |
| `skin_depth_m(f, sigma, mu_r)` | `delta = 1 / sqrt(pi f mu_r MU_0 sigma)` | copper `5.96e7 S/m` at `10 GHz`: `0.652 um`; `f <= 0` or `sigma <= 0` -> `ERR_ELECTRODYNAMICS_INVALID_PARAMETER` (checked form) else `Inf`/`NaN` |
| `poynting_vector(E, H)` | `S = E x H` (W/m^2); time average for phasors `0.5 Re(E x conj(H))` via `poynting_avg` | `E = 377 V/m` with `H = 1 A/m` is a free-space plane wave of `377 W/m^2` |
| `tline_reflection_vswr(ZL, Z0)` | `Gamma = (ZL - Z0)/(ZL + Z0)`, `VSWR = (1 + abs(Gamma))/(1 - abs(Gamma))`, `RL = -20 log10 abs(Gamma)` dB | `ZL = 100`, `Z0 = 50`: `Gamma = 1/3`, `VSWR = 2`, `RL = 9.542 dB`; `ZL + Z0 = 0` -> `ERR_ELECTRODYNAMICS_IMPEDANCE_UNDEFINED` |
| `tline_input_impedance` | `Zin = Z0 (ZL + j Z0 tan(beta l)) / (Z0 + j ZL tan(beta l))` | quarter-wave `Zin = Z0^2/ZL`; half-wave `Zin = ZL`; lossy line uses `gamma = alpha + j beta` and `tanh(gamma l)` |
| `waveguide_cutoff_hz(m, n, a, b, eps_r)` | `f_c = c / (2 sqrt(eps_r mu_r)) sqrt((m/a)^2 + (n/b)^2)` | TE: `(m, n) != (0, 0)`; TM: `m >= 1` and `n >= 1`, else `ERR_ELECTRODYNAMICS_INVALID_MODE_INDEX` |
| `solve_rectangular_mode` (above cutoff) | `beta = (2 pi f / c) sqrt(1 - (f_c/f)^2)`, `v_p = c/sqrt(1 - (f_c/f)^2)`, `v_g = c sqrt(1 - (f_c/f)^2)` (`v_p v_g = c^2`), `Z_TE = eta/sqrt(1 - (f_c/f)^2)`, `Z_TM = eta sqrt(1 - (f_c/f)^2)` with `eta = sqrt(mu/eps)` | below cutoff: `ERR_ELECTRODYNAMICS_EVANESCENT_CUTOFF_MODE` (`solve_mode_evanescent` returns `alpha = (2 pi f/c) sqrt((f_c/f)^2 - 1)`, `beta = 0`) |
| `debye_length_m(Te, ne)` | `lambda_D = sqrt(EPS_0 K_BOLTZMANN Te / (ne E_CHARGE^2))` | `Te = 1e4 K`, `ne = 1e18 m^-3`: `6.90 um` |
| `plasma_frequency_rad_s(ne)` | `omega_pe = sqrt(ne E_CHARGE^2/(EPS_0 M_ELECTRON))` (`f_pe ~ 8.98 sqrt(ne) Hz`) | `ne = 1e18`: `5.641e10 rad/s` (`8.979 GHz`) |
| `alfven_velocity_m_s(B, rho)` | `v_A = B / sqrt(MU_0 rho)` | `B = 1 T`, `rho = 1e-3 kg/m^3`: `2.82e4 m/s` |
| `construct_maxwell_tensor(E, B)` | `F_{0i} = -E_i/c`, `F_{ij} = -eps_{ijk} B_k` for metric `(-,+,+,+)`; invariants `F_{mu nu}F^{mu nu} = 2(B^2 - E^2/c^2)` and `(1/4) F_{mu nu} *F^{mu nu}` has magnitude `E . B / c` (its sign depends on the Hodge-dual convention `eps^{0123} = +-1`; the library uses `eps^{0123} = -1`) | both are Lorentz-invariant: a boost never changes them |
| `lorentz_boost_four_vector(x4, v)` | `beta = v/c`, `gamma = 1/sqrt(1 - beta^2)`; `ct' = gamma (ct - beta . x)`, `x' = x + ((gamma - 1) (x . bhat) - gamma abs(beta) ct) bhat` | `abs(beta) >= 1` -> `ERR_ELECTRODYNAMICS_SUPERLUMINAL_BETA_ERROR`; `v = 0.6 c`: `gamma = 1.25` |
| `em_tensor_boost(F, beta)` | `F' = Lambda F Lambda^T`; equivalently `E'_par = E_par`, `E'_perp = gamma (E_perp + v x B)`, `B'_par = B_par`, `B'_perp = gamma (B_perp - v x E / c^2)` | `F` not `4 x 4` -> `ERR_ELECTRODYNAMICS_DIM_MISMATCH` |
| Larmor power (`larmor_power_w`) | `P = q^2 a^2 / (6 pi EPS_0 c^3)`; relativistic Liénard `P = q^2 gamma^6 (a^2 - abs(v x a)^2/c^2)/(6 pi EPS_0 c^3)` | non-relativistic form valid for `abs(v) << c` |

## 45.2 FDTD numerics (Yee scheme, normative)

- **Updates** (lossless, free-space coefficients, `E` at `(i+1/2, j, k)` etc., `H` half a cell and half a step away): `H^{n+1/2} = H^{n-1/2} - (dt/mu) curl E^n` then `E^{n+1} = E^n + (dt/eps) curl H^{n+1/2}`; with conductivity `sigma`: `E^{n+1} = ((1 - sigma dt/(2 eps))/(1 + sigma dt/(2 eps))) E^n + (dt/eps)/(1 + sigma dt/(2 eps)) curl H^{n+1/2}`. Material arrays store the two coefficient fields `Ca`, `Cb` per component (the `+2` arrays counted in the memory estimate).
- **Stability (CFL)**: stable iff `S = c dt sqrt(1/dx^2 + 1/dy^2 + 1/dz^2) <= 1` (`courant_number` is this normalised `S`, so the guard in `run_fdtd_maxwell_pipeline` is exactly `S > 1`). For a cubic cell `dx = dy = dz` this is `c dt/dx <= 1/sqrt(3) = 0.577`, i.e. `dt <= dx/(c sqrt 3)` (`1.926 ps` for `dx = 1 mm`); in 1-D `S = 1` is the "magic" step with zero numerical dispersion. The default `dt` chosen by `MaxwellFdtdSolver::new` is `0.99` of the limit. The limit is set by the fastest wave speed in the grid, which is vacuum `c` whenever any cell is vacuum (physical media have `eps_r mu_r >= 1`); a grid filled entirely with a dielectric may use `c/sqrt(eps_r mu_r)` instead.
- **Resolution**: numerical dispersion error is `O((k dx)^2)`; at least `10` cells per wavelength in the densest dielectric (`dx <= lambda_min/(10 sqrt(eps_r,max))`) gives phase error `~ 1 %` after one wavelength, `20` cells `~ 0.25 %`. `new` returns `ERR_ELECTRODYNAMICS_GRID_TOO_SMALL` if the interior (grid minus two CPML layers) holds fewer than `2` cells per axis.
- **CPML**: polynomial grading `sigma(x) = sigma_max (x/d)^m`, `m = 3..4`, `sigma_max = 0.8 (m + 1)/(eta0 dx sqrt(eps_r mu_r))` (`~8.49 S/m` for `dx = 1 mm` in vacuum), `kappa_max = 1..15`, `alpha_max = 0.05..0.2` for low-frequency stability; theoretical normal-incidence reflection `R(0) = exp(-2 sigma_max d/((m+1) eps0 c))`. 10 cells give `R < 1e-4` for typical settings; late-time growth of the auxiliary `psi` arrays is detected by a running energy monitor and reported as `ERR_ELECTRODYNAMICS_PML_REFLECTION_DIVERGENCE`.
- **Energy check**: for a lossless closed cavity `U = 0.5 sum (eps E^2 + mu H^2) dV` is conserved to `O(eps)` per step (leapfrog is symplectic in the staggered inner product); a drift beyond `1e-9 U` per `1000` steps returns `ERR_ELECTRODYNAMICS_ENERGY_CONSERVATION` when `check_energy` is set.
- **Memory**: `6` field arrays + `3` coefficient arrays per cell `x 4 B` (`f32`) or `8 B` (`f64`); `Nx Ny Nz = 400^3 = 6.4e7` cells need `1.54 GB` at `f32` for the six fields (`+0.77 GB` for the three coefficient arrays), so the grid is tiled across `$tier1_vram` with halo exchange (`$tc` traffic controller) when it exceeds the device memory.

## 45.3 Execution class, errors and ownership by API group

| API | Class | Errors (`ElectrodynamicsError::`) | Memory / tier | Concurrency |
| :--- | :--- | :--- | :--- | :--- |
| `Electrostatics`, `MagnetostaticsAndInduction` closed forms | COMPUTE | `ERR_..._SINGULAR_GREEN_KERNEL` (checked forms), `ERR_..._INVALID_PARAMETER` | none | stateless, `$sync` |
| `solve_poisson_potential` | ASYNC (`$handle`) above `2^20` unknowns | `ERR_..._GRID_TOO_SMALL`, `ERR_..._INVALID_PARAMETER`, `ERR_..._CANCELLED` | `nx*ny*8 B` result in `$tier2_dram`; multigrid scratch `$tier2_dram` | pure |
| `MaxwellFdtdSolver::step_yee_curl_eh` | COMPUTE for `< 2^20` cells, else ASYNC | `ERR_..._NON_FINITE_FIELD`, `ERR_..._PML_REFLECTION_DIVERGENCE`, `ERR_..._CFL_COURANT_VIOLATION` | owns the Yee arrays (`$tier1_vram`/`$tier2_dram`) | mutating operation; one stepping routine per solver |
| `WaveguideModeSolver` (analytic) | COMPUTE | `ERR_..._EVANESCENT_CUTOFF_MODE`, `ERR_..._INVALID_MODE_INDEX` | none | stateless |
| `WaveguideModeSolver` FDFD / `phased_array_factor` over a grid | ASYNC above `2^22` evaluations | `ERR_..._CANCELLED` | `O(N)` | pure |
| `MagnetohydrodynamicsEngine`, `PlasmaDispersionSolver` | COMPUTE | `ERR_..._SUPERLUMINAL_BETA_ERROR`, `ERR_..._INVALID_PARAMETER` | none | stateless |
| `cascade_s_parameters` | COMPUTE | `ERR_..._DIM_MISMATCH` | `O(n)` | pure |

## 45.4 Verified reference values

| Quantity | Value |
| :--- | :--- |
| `Z_0 = sqrt(MU_0/EPS_0)` | `376.7303 ohm` |
| `K_COULOMB` | `8.98755e9 N m^2/C^2` (CODATA-2022: `8.9875517862e9`) |
| WR-90 (`a = 22.86 mm`, `b = 10.16 mm`) cutoffs | `TE10 6.5571 GHz`, `TE20 13.1143 GHz`, `TE01 14.7536 GHz`, `TE11/TM11 16.1451 GHz` |
| WR-90 TE10 at `10 GHz` | `f_c/f = 0.65571`, `sqrt(1 - (f_c/f)^2) = 0.75501`, `v_g = 2.2635e8 m/s`, `v_p = 3.9707e8 m/s`, `Z_TE = 498.97 ohm`, `beta = 158.24 rad/m` |
| Copper skin depth at `10 GHz` | `0.6519 um` |
| `omega_pe(ne = 1e18 m^-3)` | `5.6415e10 rad/s` |
| `lambda_D(Te = 1e4 K, ne = 1e18 m^-3)` | `6.9009 um` |
| `dt_max` cubic `dx = 1 mm` | `1.9258 ps` |
| `gamma(0.6 c)` | `1.25` |
| Line `ZL = 100`, `Z0 = 50` | `Gamma = 0.3333`, `VSWR = 2.000`, `RL = 9.542 dB` |

## 45.5 Additional tests and benchmarks

```vetra
$test: "electrodynamics_reference_values" {
    assert_close(ElectrodynamicsWaves::skin_depth_m(10.0e9, 5.96e7, 1.0), 0.6519e-6, 1.0e-4, 0.0, "skin depth Cu 10 GHz");
    assert_close(ElectrodynamicsWaves::waveguide_cutoff_hz(1u, 0u, 0.02286, 0.01016, 1.0), 6.5571e9, 1.0e-4, 0.0, "TE10 cutoff");
    assert_close(ElectrodynamicsWaves::waveguide_cutoff_hz(0u, 1u, 0.02286, 0.01016, 1.0), 14.7536e9, 1.0e-4, 0.0, "TE01 cutoff");
    assert_eq(WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 0u, 0u, 10.0e9).err().unwrap(), ElectrodynamicsError::ERR_ELECTRODYNAMICS_INVALID_MODE_INDEX);
    $var: WaveguideModeResult r <- WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 1u, 0u, 10.0e9).unwrap();
    assert_close(r.group_velocity_m_s * r.phase_velocity_m_s, C_LIGHT * C_LIGHT, 1.0e-12, 0.0, "v_g v_p = c^2");     # v_g v_p = c^2
    assert_close(r.wave_impedance_ohm.re, 498.97, 1.0e-4, 0.0, "Z_TE");
    $var: (cmplx-float64, float64, float64) t <- ElectrodynamicsWaves::tline_reflection_vswr(100.0 + 0.0j, 50.0 + 0.0j).unwrap();
    assert_close(t.1, 2.0, 1.0e-12, 0.0, "VSWR");
    assert_close(t.2, 9.5424, 1.0e-4, 0.0, "return loss dB");
    assert_close(MagnetohydrodynamicsEngine::plasma_frequency_rad_s(1.0e18), 5.6415e10, 1.0e-4, 0.0, "omega_pe");
    assert_close(MagnetohydrodynamicsEngine::debye_length_m(1.0e4, 1.0e18), 6.9009e-6, 1.0e-4, 0.0, "lambda_D");
    assert_eq(run_fdtd_maxwell_pipeline(&FdtdYeeGridConfig { grid_dims: [64u, 64u, 64u], cell_size_m: [1e-3, 1e-3, 1e-3], dt_s: 2.5e-12, cpml_thickness_cells: 10u, courant_number: 1.30 }, 10u).err().unwrap(), ElectrodynamicsError::ERR_ELECTRODYNAMICS_CFL_COURANT_VIOLATION);
}

$bench: "electrodynamics_fdtd_yee_256cubed_f32"(iterations: 20, warmup: 2) { }       # Mcells/s (updates of all six components); expected > 1000 on a mid-range GPU, > 150 per AVX2 core
$bench: "electrodynamics_biot_savart_1e6_segments"(iterations: 10, warmup: 1) { }
$bench: "electrodynamics_poisson_2d_1024_multigrid"(iterations: 10, warmup: 1) { }
```

## 45.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| Meep (`mp.Simulation`, PML, `mp.Source`), openEMS, gprMax, FDTD++ | `MaxwellFdtdSolver`, `FdtdYeeGridConfig`, `run_fdtd_maxwell_pipeline` | CPML, Courant number normalised as in 6.2 |
| scikit-rf (`Network`, `s2z`, `cascade`), Qucs, Keysight ADS S-parameters | `cascade_s_parameters`, `tline_*` | `exp(+j w t)` engineering convention |
| NEC2/4, MMANA, `pyuvsim`/`antenna` pattern tools | `AntennaPattern`, `phased_array_factor` | gain in dBi |
| `scipy.constants` (`mu_0`, `epsilon_0`, `c`, `e`), `astropy.constants` | `$std::science::constants` (`MU_0`, `EPS_0`, `C_LIGHT`, `E_CHARGE`) | CODATA-2022 |
| Python `numpy.cross`, `scipy.integrate.quad` Biot–Savart scripts | `biot_savart_wire`, `neumann_mutual_inductance` | exact straight-segment kernel |
| COMSOL/Ansys HFSS/CST (FEM, FIT) | out of scope (analytic + FDTD/FDFD only) | mesh-based FEM lives in `$std::advmath::pde` |
| Rust `nalgebra` Lorentz boosts, `physical-constants` | `LorentzBoostMatrix`, `em_tensor_boost` | metric `(-,+,+,+)` here |
| Java `Apache Commons Math` complex transmission-line code | `cmplx-float64` + `tline_*` | |

## 45.7 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| Finite-element and method-of-moments full-wave solvers (HFSS, FEKO) | no mesh generator in scope; `$std::advmath` PDE FEM may be combined by the user |
| QED / quantised-field effects (vacuum polarisation) | in `$std::science::quantum` |
| Lattice/dispersive-material models beyond Debye/Drude/Lorentz auxiliary-differential-equation coefficients | extension point `DispersiveMaterial` (documented in `std-physics-library.md`) |

---

# 46. SCIENCE PACKAGE MEMBER: ELECTRICAL MACHINES, TRANSFORMERS, POWER SYSTEMS & SWITCHGEAR ($std::science::circuits, machines, powersystems)

- **NOTE**: Member #5 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::circuits`, `$std::science::machines`, and `$std::science::powersystems`, leveraging complex linear algebra in [`$std::linalg`](../math/std-matrix-tensor-library.md) and stiff/non-stiff ODEs in [`$std::advmath::diff_eq`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (round 2)**: every error is the typed `$enum` [`PowerSystemsError`](#11-error-model-powersystemserror-band-e12440e12459) (`@error_band("E12440..E12459")`, variants `ERR_POWER_SYSTEMS_*`); the earlier bare variant names are retired. `FaultType` is a classification enum (exempt from `@error_band`, not an error). Methods take no explicit receiver parameter (owner decision R3-1); read-only versus mutating behaviour is stated in each method contract. Units, sign conventions, execution classes and numeric contracts: section 53.

## 46.0 Sub-table of contents

47. Circuits, phasors & three-phase transformations
48. Transformers, motors & generators
49. Power systems, load flow, faults & switchgear (API and breaker/relay `$stmac`)
50. AC power flow, Fortescue symmetrical components & LTI control (4.1)
51. Newton–Raphson pipeline & formal `$stmac`
52. Missing structs, edge cases & smoke test (6.1, 6.2)
53. Units, conventions, execution model & numeric contracts
54. Circuits & three-phase theory (specification)
55. Machines & transformers (models, formulas, worked numbers)
56. Power-system analysis: formulas, fault solutions, stability & protection
57. Error model
58. Migration table
59. Golden tests & benchmarks
60. Cross-references

---

# 47. CIRCUITS, PHASORS & THREE-PHASE TRANSFORMATIONS (`$std::science::circuits`)

- **Nodal/Mesh Matrix Solvers ($Y V = I$)**: AC steady-state complex phasors, Thevenin/Norton equivalents, resonant RLC, Maximum Power Transfer, Three-Phase Balanced & Unbalanced Analysis.
- **Symmetrical Components (`fortescue_012`)**: Zero-, Positive-, Negative-sequence ($A_{012} = \frac{1}{3}[1, 1, 1; 1, a, a^2; 1, a^2, a]$) extraction for unbalanced grids & faults.
- **Clarke ($\alpha\beta 0$) & Park ($dq0$) Reference-Frame Transformations**: Exact power-invariant and amplitude-invariant transforms powering dynamic AC motors, generators, and grid-tied inverters!

---

# 48. TRANSFORMERS, MOTORS & GENERATORS MODELING (`$std::science::machines`)

| Machine / Transformer Type | Steady-State & Dynamic Model | Key Equations & Outputs |
| :--- | :--- | :--- |
| **Transformers (1-$\phi$ & 3-$\phi$)** | Exact **Steinmetz T-Model** (`R1, X1, Rc, Xm, R2', X2'`), `Y-Y`/`Y-Delta`/`Delta-Y` clock phase, Autotransformer, **Jiles–Atherton** core hysteresis & magnetizing inrush ODE | `efficiency_and_regulation`, `open_short_circuit_id`, `inrush_transient_ode` |
| **DC Motors & Generators** | Separately Excited, Shunt, Series, Compound, PMDC ($L_a \dot{i}_a + R_a i_a + K_e\omega = V_a$, $J\dot{\omega} + B\omega = K_t i_a - T_L$) | `step_transient`, `torque_speed_curve` |
| **3-Phase Induction (`IM` / `DFIG`)** | Slip $s$ equivalent circuit + **5th-Order `$dq0$` Flux-Linkage ODE**, Thevenin breakdown torque, `V/f` & **Field-Oriented Control (`FOC`)** | `InductionMotorDq0`, `steady_torque_slip`, `simulate_dq0_startup` |
| **Synchronous Motors & Generators (`SM` / `PMSM`)** | Salient-pole & Cylindrical rotor ($E_f, X_d, X_q, X_d', X_d''$), Power-Angle curve, **Swing Equation** $M\ddot{\delta} + D\dot{\delta} = P_m - P_e$ | `SynchronousGen`, `power_angle_curve`, `solve_swing_equation` |
| **BLDC & Stepper Machines** | Trapezoidal back-EMF commutation + cogging/detent torque ripple | `step_commutation` |

---

# 49. POWER SYSTEMS, LOAD FLOW, FAULTS & SWITCHGEAR / PROTECTION RELAYS (`$std::science::powersystems`)

- **Grid Power Flow & Optimal Dispatch**: Sparse complex **$Y_{\text{bus}}$** builder (`Pi` transmission lines, tap-changing transformers, shunt caps), **Newton–Raphson**, **Fast Decoupled (`FDLF`)**, **Gauss–Seidel**, **`DC-OPF` / `AC-OPF`** (`PQ`, `PV`, `Slack` buses).
- **Short-Circuit Fault Analysis**: Balanced 3-Phase and Unbalanced **Single Line-to-Ground (`SLG`)**, **Line-to-Line (`LL`)**, & **Double Line-to-Ground (`DLG`)** faults using sequence networks ($Z_{\text{bus}}^0, Z_{\text{bus}}^1, Z_{\text{bus}}^2$).
- **Switchgear, Arc Extinction & Protection Relays**: **Circuit Breakers (`SF6`, `Vacuum`, `AirBlast`)** modeled with **Cassie & Mayr Arc Differential Equations**, **Transient Recovery Voltage (`TRV` / `RRRV`)**, asymmetric DC-offset peak interrupting current, **CT/PT** saturation models, and **`50/51` IDMT Overcurrent (`IEC` Standard/Very/Extremely Inverse)**, **`87` Differential**, & **`21` Mho Distance Zones 1–3** relays modeled natively as a `$stmac`!

```vetra
$enum: TransformerWinding { WyeWye0, WyeDelta11, DeltaWye1, DeltaDelta0, ZigZag }
# classification enum — exempt from @error_band (registry §8.13)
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
    $fn:"efficiency_and_regulation"(float64 load_pu, float64 pf, bool lagging <- true) -> (float64 eff, float64 reg_pct);
    $fn:"per_unit_series_z"() -> cmplx-float64;
}

$cls: "InductionMotorDq0" {
    $mtd: "from_nameplate_kw"(float64 p_kw, u32 poles, float64 v_ll_rms, float64 freq_hz) -> InductionMotorDq0;
    $mtd: "steady_torque_vs_slip"(float64 slip_s) -> (float64 torque_nm, float64 i_stator_a, float64 pf);
    $mtd: "simulate_dq0_startup"(float64 load_torque_nm, Arr[float64:2] t_span) -> OdeResult;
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

# 50. AC POWER FLOW (NEWTON–RAPHSON), FORTESCUE SYMMETRICAL COMPONENTS & LTI CONTROL (`$std::science::electrical::grid`)

## 50.1 Three-Phase Power Grids, Park $dq0$ / Clarke $\alpha\beta 0$ & State-Space Control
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

# 51. NEWTON–RAPHSON AC POWER FLOW PIPELINE & FORMAL `$stmac` SPECIFICATION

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

# 52. MISSING STRUCTS, EDGE CASES & SMOKE TEST

## 52.1 Missing Structs (`PowerGridModel`, `BreakerSpec`, `ParkDq0Transform`, `BodeFrequencyResponse`)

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
    $mtd: "forward"(Arr[float64:3] abc, float64 theta_rad) -> Arr[float64:3];
    $mtd: "inverse"(Arr[float64:3] dq0, float64 theta_rad) -> Arr[float64:3];
}

$struct: BodeFrequencyResponse {
    $arr[float64] omega_rad_s;
    $arr[float64] mag_db;
    $arr[float64] phase_deg;
}
```

## 52.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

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

# 53. UNITS, CONVENTIONS, EXECUTION MODEL & NUMERIC CONTRACTS

**Units and sign conventions (normative for the whole file).** SI units unless a name ends in `_pu` (per unit). Phasors are **RMS** (peak = `sqrt(2)` times RMS), angles in radians, phase sequence `a-b-c` (counter-clockwise rotation, `b` lags `a` by `120 deg`), `a = exp(j 2 pi / 3)` (the Fortescue operator, `1 + a + a^2 = 0`). Injections use the **generator convention**: `P > 0`, `Q > 0` is power delivered *into* the network, so a load has negative `p_injected_pu`. Per-unit bases: `S_base` (VA, three-phase), `V_base` (line-to-line volts), `Z_base = V_base^2 / S_base`, `I_base = S_base / (sqrt(3) V_base)`; converting a quantity to a new base multiplies the per-unit impedance by `(S_new / S_old) (V_old / V_new)^2`. A non-positive base returns `ERR_POWER_SYSTEMS_INVALID_PER_UNIT_BASE`.

| API group | Execution class | Behaviour |
| :--- | :--- | :--- |
| Reference-frame transforms (`fortescue_*`, `clarke_*`, `park_*`), steady-state formulas (`efficiency_and_regulation`, `steady_torque_vs_slip`, `idmt_relay_trip_time`, `equal_area_stability`, fault currents from sequence networks), `O(1)` | COMPUTE, allocation-free, register-only | Safe on a `$nano_routine` motor-drive loop (typical `20 kHz` FOC period `50 us`); never parks. |
| Dense/sparse network solves (`newton_raphson_load_flow`, `short_circuit_fault`, `Ybus` build, DC power flow) | COMPUTE up to `n_bus <= 2000`, cooperative `$yield` between Newton iterations; `*_async` forms above that | `_async` returns `$handle[Result[T, PowerSystemsError]]`, completion via `$intr_cycle`. |
| Time-domain simulation (`simulate_dq0_startup`, `simulate_cassie_mayr_trip`, `inrush_transient_ode`, `solve_swing_equation`, `step_transient`, multi-machine transient stability) | ASYNC always | Integrate through [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) (stiff `BDF`/`Radau` for machines and arcs); return `$handle[OdeResult]`; a cancelled run returns the last accepted step. |
| SYNC-GATE | none | This library owns no top-half ISR, capability trap or durability fence; gate-drive/PWM interrupts belong to the systems libraries. |

Memory: `Y_bus` is sparse CSR in `$tier2_dram` (`$tier0_cache` for `n_bus <= 64`); Jacobian factorisations are `$tier2_dram`; time-domain state vectors are `$tier0_cache`. Numerics: complex arithmetic of `cmplx-float64`; load flow and fault solves are deterministic for a fixed ordering (sparse LU with AMD ordering and a fixed tie-break), bit-identical on x86-64 and ARM64 under `$fenv: ($round <- FE_TONEAREST)`.

---

# 54. CIRCUITS & THREE-PHASE THEORY (`$std::science::circuits`) — SPECIFICATION

## 54.1 AC steady state, equivalents and resonance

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

## 54.2 Fortescue, Clarke and Park (exact matrices)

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

# 55. MACHINES & TRANSFORMERS (`$std::science::machines`) — MODELS, FORMULAS & WORKED NUMBERS

## 55.1 Transformers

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

## 55.2 DC machines

Equations (SI, `K_e = K_t = K` in consistent units): `L_a di/dt + R_a i + K omega = V_a`, `J d omega/dt + B omega = K i - T_L`. Steady state: `omega_0 = V/K` (no-load), stall torque `T_s = K V / R_a`, torque-speed line `T = T_s (1 - omega/omega_0)`; maximum mechanical power at `omega = omega_0/2`: `P_max = V^2 / (4 R_a)`. Time constants `tau_e = L_a/R_a`, `tau_m = J R_a / K^2` (valid for `tau_m >> tau_e`; otherwise the second-order poles `s = -(1/(2 tau_e) +- sqrt(1/(4 tau_e^2) - 1/(tau_e tau_m)))`). Check: `R_a = 1`, `K = 0.1`, `V = 100`: `omega_0 = 1000 rad/s`, `T_s = 10 N m`, `P_max = 2500 W`.

## 55.3 Induction machine (per-phase equivalent circuit)

Synchronous speed `n_s = 120 f / p` rpm (`p` poles), `omega_s = 2 pi f / (p/2)` rad/s mechanical, slip `s = (n_s - n)/n_s`. With the Thevenin equivalent seen from the rotor branch (`Z_th = Z_1 || j X_m`, `V_th = V_ph j X_m / (Z_1 + j X_m)`, `Z_1 = R_1 + j X_1`):

`T(s) = (3 / omega_s) |V_th|^2 (R_2'/s) / ((R_th + R_2'/s)^2 + (X_th + X_2')^2)`, breakdown slip `s_max = R_2' / sqrt(R_th^2 + (X_th + X_2')^2)`, `T_max = 3 |V_th|^2 / (2 omega_s (R_th + sqrt(R_th^2 + (X_th + X_2')^2)))`, starting torque `T(1)`. Air-gap power `P_ag = T omega_s`, rotor copper loss `s P_ag`, mechanical power `(1 - s) P_ag`.

Worked check (`400 V` line-line, `50 Hz`, `4` poles, `R_1 = 0.5`, `X_1 = 1.0`, `R_2' = 0.4`, `X_2' = 1.0`, `X_m = 30` ohm per phase, core loss neglected): `n_s = 1500 rpm`, `omega_s = 157.0796 rad/s`, `|V_th| = 223.46 V`, `R_th = 0.4681`, `X_th = 0.9753`; `T(0.03) = 65.417 N m`, stator current `18.029 A` at power factor `0.8617`; `s_max = 0.19704`, `T_max = 190.879 N m`, starting torque `81.94 N m`.

## 55.4 Synchronous machines

Cylindrical rotor: `P = (E_f V / X_s) sin(delta)`; salient pole: `P = (E_f V / X_d) sin(delta) + (V^2 / 2)(1/X_q - 1/X_d) sin(2 delta)`; reactive power `Q = (E_f V cos(delta) - V^2)/X_s` (cylindrical). Swing equation in per unit: `(2H / omega_s) d^2 delta/dt^2 + D d delta/dt = P_m - P_e`, `omega_s = 2 pi f` (electrical), `H` in seconds. Reference-frame speed-voltage equations in `dq0` use the Park transform of section 54.2 with the rotor angle.

## 55.5 BLDC and stepper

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

# 56. POWER-SYSTEM ANALYSIS: FORMULAS, FAULT SOLUTIONS, STABILITY & PROTECTION

## 56.1 `Y_bus` and load flow

> **PENDING CONVENTION (R2-D4-03)**: a continuation power flow / voltage-stability margin API (MATPOWER `runcpf`) is not specified in this revision.

`Y_bus` assembly: for a line `i-k` with series admittance `y = 1/(r + j x)` and total line charging `b_c`: `Y_ii += y + j b_c/2`, `Y_kk += y + j b_c/2`, `Y_ik = Y_ki -= y`. Off-nominal tap `a` (real, on bus `i`): `Y_ii += y/a^2`, `Y_kk += y`, `Y_ik = Y_ki -= y/a` (phase shifter `a = |a| e^{j phi}`: `Y_ik -= y/a^*`, `Y_ki -= y/a`). Shunt `y_sh` adds to `Y_ii`.

Power injections with `theta_ik = theta_i - theta_k`: `P_i = |V_i| sum_k |V_k| (G_ik cos(theta_ik) + B_ik sin(theta_ik))`, `Q_i = |V_i| sum_k |V_k| (G_ik sin(theta_ik) - B_ik cos(theta_ik))`. Newton–Raphson solves `[dP; dQ] = [[H, N],[M, L]] [d theta; d|V|/|V|]` with `H = dP/d theta`, `N = |V| dP/d|V|`, `M = dQ/d theta`, `L = |V| dQ/d|V|`: a **2 x 2 block** Jacobian (four sub-matrices) of dimension `(n - 1) + n_PQ`, quadratic convergence (typically 3-5 iterations at `1e-8 pu`). Fast-decoupled (XB): `B' d theta = dP/|V|`, `B'' d|V| = dQ/|V|` with constant factorised `B'`, `B''` (linear convergence, cheaper per iteration). Gauss–Seidel: `V_i <- (1/Y_ii) ((P_i - j Q_i)/V_i^* - sum_{k != i} Y_ik V_k)`. DC load flow (linearised): `theta = B'^{-1} P` (slack removed), branch flow `P_ik = (theta_i - theta_k)/x_ik`, losses ignored. PV buses whose `Q` leaves `[q_min, q_max]` become PQ at the violated limit (`$state_grid_reactive_q_limit_clamped`).

Worked check (two buses, line `z = 0.02 + j 0.10 pu`, slack `1.0 /_ 0`, load `S_2 = -(0.5 + j 0.2) pu` at bus 2): `V_2 = 0.967874 /_ -2.7241 deg`, line loss `0.006191 + j 0.030957 pu`, slack injection `P_1 = 0.506191 pu`. A network without exactly one slack bus returns `ERR_POWER_SYSTEMS_NO_SLACK_BUS` / `ERR_POWER_SYSTEMS_MULTIPLE_SLACK_BUSES`; a disconnected `Y_bus` returns `ERR_POWER_SYSTEMS_ISLANDED_NETWORK`; no convergence in `max_iters` returns `ERR_POWER_SYSTEMS_MAX_POWER_FLOW_ITERATIONS_EXCEEDED` with the last mismatch in the payload.

## 56.2 Short-circuit solutions from sequence networks

Prefault voltage `V_f` (1.0 pu), fault impedance `Z_f`, sequence Thevenin impedances `Z_1`, `Z_2`, `Z_0` at the faulted bus:

| Fault | Sequence currents | Phase currents |
| :--- | :--- | :--- |
| Balanced 3-phase | `I_1 = V_f / (Z_1 + Z_f)`, `I_0 = I_2 = 0` | `I_a = I_1` |
| Single line-to-ground (a-g) | `I_0 = I_1 = I_2 = V_f / (Z_0 + Z_1 + Z_2 + 3 Z_f)` | `I_a = 3 I_0`, `I_b = I_c = 0` |
| Line-to-line (b-c) | `I_1 = -I_2 = V_f / (Z_1 + Z_2 + Z_f)`, `I_0 = 0` | `I_b = -I_c = -j sqrt(3) I_1` |
| Double line-to-ground (b-c-g) | `I_1 = V_f / (Z_1 + Z_2 || (Z_0 + 3 Z_f))`, `I_2 = -I_1 Z_0e/(Z_2 + Z_0e)`, `I_0 = -I_1 Z_2/(Z_2 + Z_0e)`, `Z_0e = Z_0 + 3 Z_f` | `I_a = 0`, ground current `3 I_0` |

Check (`Z_1 = Z_2 = j0.2`, `Z_0 = j0.1`, `Z_f = 0`): 3-phase `I = -j5.0 pu`; SLG `I_0 = -j2.0`, `I_a = -j6.0 pu`; LL `|I_b| = 4.3301 pu`; DLG `I_1 = -j3.75`, `I_2 = +j1.25`, `I_0 = +j2.5`, `I_a = I_0 + I_1 + I_2 = 0`, ground current `+j7.5 pu`. Bus voltages during the fault use `Z_bus^0, Z_bus^1, Z_bus^2`: `V_k^{(s)} = -Z_{kf}^{(s)} I_f^{(s)}` (+ prefault for sequence 1). Asymmetric peak (IEC 60909): `i_p = kappa sqrt(2) I_k''`, `kappa = 1.02 + 0.98 e^{-3 R/X}`.

## 56.3 Transient stability (equal-area criterion)

Single machine to infinite bus: `P_e = P_max sin(delta)` with `P_max` pre-fault / during-fault / post-fault. Initial angle `delta_0 = asin(P_m / P_max^{pre})`, maximum swing `delta_max = pi - asin(P_m / P_max^{post})`, critical clearing angle `cos(delta_cr) = (P_m (delta_max - delta_0) + P_max^{post} cos(delta_max) - P_max^{fault} cos(delta_0)) / (P_max^{post} - P_max^{fault})`. For a bolted three-phase fault (`P_max^{fault} = 0`) the critical clearing time is exact: `t_cr = sqrt(2 H (delta_cr - delta_0) / (pi f P_m))`; otherwise the swing equation is integrated to find it (`P_e` during the fault is non-zero). The signature of the first draft lacked the system frequency; `equal_area_stability` now takes `freq_hz`.

Worked check (`P_m = 0.8`, `P_max^{pre} = 2.0`, `P_max^{post} = 1.5`, `H = 5 s`, `50 Hz`): with `P_max^{fault} = 0.4`: `delta_0 = 0.41152 rad (23.58 deg)`, `delta_max = 2.57906 rad`, `delta_cr = 1.48107 rad (84.86 deg)`; with a bolted fault (`P_max^{fault} = 0`): `delta_cr = 1.25548 rad (71.93 deg)`, `t_cr = 0.25915 s`.

## 56.4 Protection, breakers and CT/PT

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

Control-system helpers of section 50 follow the standard definitions: controllability matrix `[B, AB, ..., A^{n-1}B]`, observability matrix `[C; CA; ...; CA^{n-1}]`, controllability Gramian `W_c` solving `A W + W A^T = -B B^T`; LQR: `A^T P + P A - P B R^{-1} B^T P + Q = 0`, `K = R^{-1} B^T P` (CARE), discrete `P = A^T P A - A^T P B (R + B^T P B)^{-1} B^T P A + Q` (DARE). The solvers are shared with [`std-control-library.md`](../math/std-control-library.md).

---

# 57. ERROR MODEL (`PowerSystemsError`, band `E12440..E12459`)

Codes `E12440`-`E12443` keep their original numbers (formerly `JacobianSingularVoltageCollapse`, `MaxPowerFlowIterationsExceeded`, `UncontrollableStateSpacePair`, `NonStabilizableRiccati`). `E12444`-`E12454` are new; `E12455`-`E12459` stay free. The classification enum `FaultType` of section 48 is not an error enum and is exempt from `@error_band` (registry section 54.13).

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

# 58. MIGRATION TABLE (C / C++ / Java / Python / Rust -> Vetra)

| Upstream | Vetra |
| :--- | :--- |
| MATPOWER `runpf`, `makeYbus`, `rundcpf`, `runopf`, `runcpf` (continuation) | `newton_raphson_load_flow`, `build_ybus`, `dc_power_flow`; OPF/continuation: dispatch solvers over [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) |
| pandapower `runpp`, `rundcpp`, `shortcircuit.calc_sc` | `PowerGridSolver`, `fault_from_sequence` (IEC 60909 peak via `asymmetric_peak_factor`) |
| PyPSA `Network.pf`, `lopf` | `PowerGridSolver`, DC power flow |
| OpenDSS / GridLAB-D distribution solves | `PowerGridSolver` with unbalanced three-phase `Y_bus` (phase-component form) |
| PSS/E, DIgSILENT stability studies | `solve_swing_equation`, `equal_area_stability_f`, multi-machine integration via the ODE library |
| Simulink SimPowerSystems / Simscape Electrical machine blocks | `MachineModels`, `InductionMotorDq0`, `ParkDq0Transform` |
| SPICE `.ac`, `.tran` (RLC, transformers) | `CircuitTheory::solve_nodal_ac`, `rlc_resonance`; transient via ODE |
| MATLAB `lqr`, `dlqr`, `care`, `dare`, `margin`, `ctrb`, `obsv`, `gram` / python-control `lqr`, `margin` | `solve_lqr_care`, `bode_margins`; controllability/observability per section 56.4 and [`std-control-library.md`](../math/std-control-library.md) |
| `scipy.signal.lti`, `scipy.linalg.solve_continuous_are` | `StateSpaceLtiSystem`, CARE/DARE in the decompositions library |
| `scipy.constants` (`mu_0`, `epsilon_0`) for lines | [`std-physics-library.md`](std-physics-library.md) |
| Astropy/Pint units | units live in the physics library [`std-physics-library.md`](std-physics-library.md); here quantities are SI floats or `_pu` |

---

# 59. GOLDEN TESTS & BENCHMARKS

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

# 60. CROSS-REFERENCES

- Package parent: [`std-physics-library.md`](std-physics-library.md); siblings [`std-physics-library.md`](std-physics-library.md) (fields, transmission-line parameters), [`std-physics-library.md`](std-physics-library.md) (rotor dynamics), [`std-physics-library.md`](std-physics-library.md) (thermal limits).
- Mathematics: [`std-matrix-tensor-library.md`](../math/std-matrix-tensor-library.md), [`std-linalg-decompositions-solvers-library.md`](../math/std-linalg-decompositions-solvers-library.md) (sparse LU, Krylov), [`std-linalg-vectors-matrices-library.md`](../math/std-linalg-vectors-matrices-library.md), [`std-advanced-math-library.md`](../math/std-advanced-math-library.md) (`OdeResult`, stiff solvers), [`std-control-library.md`](../math/std-control-library.md) (LTI/Riccati), [`std-numerics-library.md`](../math/std-numerics-library.md) (complex numbers).
- Conventions: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8, [`state-machines.md`](../../conventions/state-machines.md).

---

# 61. SCIENCE PACKAGE MEMBER: QUANTUM MECHANICS, DIRAC, QED, APPROXIMATIONS & QUBITS ($std::science::quantum)

- **NOTE**: Member #7 of the **`std-science`** Standard Library Package ([`std-physics-library.md`](std-physics-library.md), `$default` scope). Defines `$std::science::quantum`, utilizing complex matrix/tensor solvers in [`$std::linalg`](../math/std-matrix-tensor-library.md) and FFT/ODEs in [`$std::transforms`](../math/std-transforms-library.md) & [`$std::advmath`](../math/std-advanced-math-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: operator algebra, small-matrix evolution, closed-form QED/Kerr/hydrogen evaluators and statevector gate application are pure computation: **COMPUTE**. Grid solvers (`solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master`), variational loops (`variational_minimize`, `run_vqe`, QAOA), SCF iterations and any statevector with `n >= 24` qubits are **ASYNC** (`*_async` returning `$handle[Result[T, QuantumPhysicsError]]`, cancellable, completed through `$intr`/`$intr_cycle`). Nothing here is a SYNC-GATE. Table in 7.3.
- **NOTE (units and conventions)**: SI unless a parameter carries a unit suffix (`_gev`, `_mev`: natural units `hbar = c = 1`, energies in GeV/MeV). Minkowski signature of this document is `(+, -, -, -)` with `x0 = c t` and `ds^2 = (c dt)^2 - dx^2 - dy^2 - dz^2` (the electrodynamics document uses `(-, +, +, +)` and states it). Qubit ordering is **little-endian**: qubit `0` is the least-significant bit of the basis-state index (`|q_{n-1} ... q_1 q_0>`), as in Qiskit; `|1>` is the state with `z = -1`. Complex scalars are `cmplx-float64`. CODATA-2022 constants come from `$std::science::constants` (`HBAR = 1.054571817e-34 J s`, `M_ELECTRON`, `ALPHA_FS = 7.2973525643e-3`, `C_LIGHT`, `G_NEWTON = 6.67430e-11`, `K_BOLTZMANN`, `RYDBERG_ENERGY_J = 2.1798723611035e-18`, `M_SUN = 1.98847e30 kg`).

## 61.0 Sub-table of contents

62. Quantum Postulates, Uncertainty, Schrödinger & Approximations
63. Relativistic QM, Dirac Equation, QED & Quantum Computing
64. Open Quantum Systems, Fermionic Many-Body & Kerr General Relativity
65. Quantum Liouville–von Neumann Pipeline & Formal `$stmac`
66. End-to-End Worked Example
67. Exported Specifications, Edge Cases & Smoke Tests (6.1 types, 6.2 errors, 6.3 tests)
68. Normative Formulas and Numerics (7.1 operators/measurement, 7.2 gates & circuits, 7.3 execution classes, 7.4 QED/Dirac/hydrogen, 7.5 Kerr, 7.6 approximation methods, 7.7 verified reference values, 7.8 tests/benches, 7.9 migration, 7.10 not provided)

---

# 62. QUANTUM POSTULATES, UNCERTAINTY PRINCIPLE, SCHRÖDINGER & APPROXIMATIONS (`$std::science::quantum`)

| Quantum Theory Area | Governing Physics & Mathematical Formulation | Solver Primitives |
| :--- | :--- | :--- |
| **Postulates, Uncertainty & Density Matrices** | Bra-Ket $|\psi\rangle$, Hermiticity $\hat{A}=\hat{A}^\dagger$, Commutator $[\hat{A},\hat{B}]$, **Heisenberg–Robertson** $\sigma_A\sigma_B \ge \frac{1}{2}|\langle[\hat{A},\hat{B}]\rangle|$, **Density Matrix** $\rho$, Purity $\text{Tr}(\rho^2)$, **Von Neumann Entropy** $S=-\text{Tr}(\rho\ln\rho)$, Partial Trace | `UncertaintyAnalyzer`, `DensityMatrix` (`partial_trace`, `von_neumann_entropy`, `fidelity`) |
| **Schrödinger `TISE` & `TDSE`** | $\hat{H}\psi = E\psi$ (FDM/Spectral Matrix Eigenvalue) & $i\hbar\partial_t\psi = \hat{H}(t)\psi$ via **Split-Step Fourier (`SplitStepFourier`)**, **Crank–Nicolson**, Chebyshev, & **Lindblad Master Eq** | `SchrodingerSolver::solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master` |
| **Quantum Approximations (`QuantumApprox`)** | **Non-Degenerate & Degenerate Time-Independent Perturbation (`TIPT` 1st/2nd order)**, **Time-Dependent Perturbation (`TDPT` / Dyson / Fermi's Golden Rule / Rabi)**, **Variational Rayleigh–Ritz**, **`WKB` Turning Points & Gamow Tunneling**, **Hartree–Fock `SCF`**, **Born Scattering** | `perturbation_tipt_2nd`, `fermis_golden_rule`, `variational_minimize`, `wkb_tunneling_transmission` |

# 63. RELATIVISTIC QM, DIRAC EQUATION, QED & QUANTUM COMPUTING (QUBITS / VQE)

- **Relativistic QM & Dirac Equation (`DiracSolver`)**:
  - **Klein–Gordon Equation** ($(\Box + m^2c^2/\hbar^2)\phi = 0$),
  - **Dirac Equation** ($(i\hbar\gamma^\mu\partial_\mu - mc)\psi = 0$) with exact $4\times 4$ **Clifford / Dirac $\gamma^0,\gamma^1,\gamma^2,\gamma^3,\gamma^5$ Matrices** (`Dirac-Pauli` & `Weyl Chiral` representations), **Foldy–Wouthuysen** non-relativistic series yielding Spin–Orbit & Darwin relativistic hydrogen shifts, Zitterbewegung & **Klein Paradox** barrier tunneling!
- **Quantum Electrodynamics (`QedScattering`)**:
  - Covariant Lagrangian $-\frac{1}{4}F_{\mu\nu}F^{\mu\nu}+\bar{\psi}(i\gamma^\mu D_\mu - m)\psi$, Feynman slash $\not{p} = \gamma^\mu p_\mu$, **Fermion Propagator** $S_F(p)$ & **Photon Propagator** $D_F^{\mu\nu}(q)$, Gamma-matrix **Spinor Trace Calculator**, **Mandelstam Variables $(s,t,u)$**, Tree-level Cross Sections (**Compton `Klein–Nishina`**, Mott, Møller, Bhabha), **Schwinger 1-loop $(g-2)/2 = \alpha/2\pi$**, Uehling vacuum polarization & Running coupling $\alpha(Q^2)$!
- **Quantum Information, Qubits & Circuits (`QuantumCircuit`)**:
  - Bloch Sphere ($|\psi\rangle = \cos\frac{\theta}{2}|0\rangle + e^{i\phi}\sin\frac{\theta}{2}|1\rangle$), Multi-Qubit Kronecker Statevectors ($|\psi\rangle\in\mathbb{C}^{2^n}$), Universal Gates (`I`, `X`, `Y`, `Z`, `H`, `S`, `T`, `Rx`, `Ry`, `Rz`, `CNOT`, `CZ`, `SWAP`, `CCNOT`, Arbitrary Controlled-$U$), Kraus Noise Channels (`Depolarizing`, `AmplitudeDamping`, `PhaseDamping`), **Quantum Fourier Transform (`qft`)**, **Grover Search**, **Phase Estimation (`qpe`)**, and Variational **`VQE` / `QAOA`**!

```vetra
$struct: UncertaintyReport { float64 sigma_A; float64 sigma_B; float64 product_sigA_sigB; float64 robertson_lower_bound; bool satisfied; }

$cls: "DensityMatrix" {
    $field: Mat[cmplx-float64] rho;
    $mtd: "from_pure_ket"(Vec[cmplx-float64] ket) -> DensityMatrix;
    $mtd: "purity"() -> float64;
    $mtd: "von_neumann_entropy"(float64 log_base <- 2.0) -> float64;
    $mtd: "partial_trace"(&$arr[u32] dims, u32 trace_out_subsys) -> DensityMatrix;
}

$cls: "UncertaintyAnalyzer" {
    $mtd: "commutator"(&Mat[cmplx-float64] A, &Mat[cmplx-float64] B) -> Mat[cmplx-float64];
    $mtd: "anticommutator"(&Mat[cmplx-float64] A, &Mat[cmplx-float64] B) -> Mat[cmplx-float64];
    $mtd: "check_robertson"(Vec[cmplx-float64] psi, &Mat[cmplx-float64] op_A, &Mat[cmplx-float64] op_B) -> UncertaintyReport;
}

$cls: "SchrodingerSolver" {
    $mtd: "solve_tise_1d"(Fn[float64(float64)] V_x, float64 xmin, float64 xmax, u32 grid_n, u32 num_states_k, float64 mass <- M_ELECTRON) -> (Vec[float64] energies_J, Mat[float64] eigenfuncs);
    $mtd: "propagate_tdse_split_step"(Vec[cmplx-float64] psi0, Fn[float64(float64, float64)] V_xt, float64 dx, float64 dt, u32 steps, float64 mass <- M_ELECTRON) -> $arr[Vec[cmplx-float64]];
    $mtd: "solve_lindblad_master"(DensityMatrix rho0, &Mat[cmplx-float64] H, &$arr[(float64 gamma, Mat[cmplx-float64] L_op)] jump_ops, float64 t_end) -> DensityMatrix;
}

$cls: "QuantumApprox" {
    $mtd: "perturbation_tipt_2nd"(EigenResult H0_eig, &Mat[cmplx-float64] V_pert, u32 level_n) -> (float64 delta_E1, float64 delta_E2);
    $mtd: "fermis_golden_rule"(float64 matrix_elem_sq_Vfi, float64 density_of_states_rho_Ef) -> float64;
    $mtd: "variational_minimize"(Fn[Vec[cmplx-float64](&$arr[float64])] ansatz_fn, &Mat[cmplx-float64] H, &$arr[float64] theta0) -> (float64 E_var_upper_bound, $arr[float64] opt_theta);
    $mtd: "wkb_tunneling_transmission"(Fn[float64(float64)] V_x, float64 energy_E, float64 x_turn1, float64 x_turn2, float64 mass <- M_ELECTRON) -> float64;
}

$cls: "DiracSolver" {
    $mtd: "gamma_matrix"(u8 mu_0_to_3, $string repr <- "DiracPauli") -> Mat[cmplx-float64];
    $mtd: "gamma5"($string repr <- "DiracPauli") -> Mat[cmplx-float64];
    $mtd: "feynman_slash"(Arr[float64:4] p_4vec) -> Mat[cmplx-float64];
    $mtd: "foldy_wouthuysen_hydrogen_shift"(u32 n, u32 l, float64 j_half_int) -> float64; # Fine-structure spin-orbit + Darwin + kinetic!
}

$cls: "QedScattering" {
    $mtd: "fermion_propagator"(Arr[float64:4] p_4vec, float64 mass_gev) -> Mat[cmplx-float64];
    $mtd: "photon_propagator_feynman_gauge"(Arr[float64:4] q_4vec) -> Mat[cmplx-float64];
    $mtd: "mandelstam_vars"(Arr[float64:4] p1, Arr[float64:4] p2, Arr[float64:4] p3, Arr[float64:4] p4) -> (float64 s, float64 t, float64 u);
    $mtd: "klein_nishina_differential"(float64 omega_in_mev, float64 theta_rad) -> float64; # d(sigma)/d(Omega)
    $mtd: "klein_nishina_total"(float64 omega_gamma_mev) -> float64;
    $mtd: "running_alpha_em_1loop"(float64 q_sq_gev2) -> float64;
    $mtd: "schwinger_anomalous_g_minus_2"() -> float64; # alpha / (2*pi)
}

$cls: "QuantumCircuit" {
    $field: u32 num_qubits;
    $field: Vec[cmplx-float64] statevec;
    $mtd: "new"(u32 n_qubits) -> QuantumCircuit;
    $fn:"h"(u32 q) -> QuantumCircuit;
    $fn:"rx"(u32 q, float64 theta) -> QuantumCircuit;
    $fn:"cnot"(u32 ctrl, u32 targ) -> QuantumCircuit;
    $fn:"qft"() -> QuantumCircuit;
    $fn:"reduced_density_qubit"(u32 target_q) -> DensityMatrix;
    $fn:"expectation_pauli"($string pauli_str) -> float64;
    $mtd: "run_vqe"(Fn[QuantumCircuit(&$arr[float64])] ansatz, &Mat[cmplx-float64] H_qubit, &$arr[float64] theta0) -> (float64 ground_E, $arr[float64] opt_theta);
}

$export: {
    QuantumWaveEngine, RelativisticMechanics, KerrBlackHoleProps, QuantumCircuitGate,
    UncertaintyReport, DensityMatrix, UncertaintyAnalyzer, SchrodingerSolver,
    QuantumApprox, DiracSolver, QedScattering, QuantumCircuit,
    PauliOperator, LindbladMasterSolver, QuantumCircuitGate, VariationalQaoaAnsatz,
    RelativisticEventCone, KerrMetricSpinningBH, QuantumPhysicsError, $state_qm_hilbert_uninitialized,
    $state_qm_hamiltonian_assembled, $state_qm_unitary_crank_nicolson, $state_qm_lindblad_decohering, $state_qm_projective_measurement,
    $state_qm_expectation_converged, $state_qm_norm_violation_fault, QuantumEvolutionStateMachine, evolve_lindblad_open_quantum_system
};
```

---

# 64. OPEN QUANTUM SYSTEMS (LINDBLAD), FERMIONIC MANY-BODY & KERR GENERAL RELATIVITY (`$std::science::quantum`)

## 64.1 Lindblad Master Equation, Entanglement Entropy, Hartree–Fock & Kerr Spacetime
- **Open Quantum Systems (`LindbladMasterSolver`)**: Gorini–Kossakowski–Sudarshan–Lindblad (`GKSL`) master equation for non-unitary density-matrix evolution with jump operators $L_k$ (spontaneous emission $T_1$, pure dephasing $T_2^*$):
  $$\frac{d\rho}{dt} = -\frac{i}{\hbar}[H, \rho] + \sum_k \gamma_k \left( L_k \rho L_k^\dagger - \frac{1}{2}\{L_k^\dagger L_k, \rho\} \right)$$
- **Quantum Information & Entanglement**: Partial trace $\rho_A = \text{Tr}_B(\rho_{AB})$, **Von Neumann entanglement entropy** $S(\rho_A) = -\text{Tr}(\rho_A \ln \rho_A)$, Rényi-$n$ entropy, Wootters two-qubit **Concurrence**, Quantum Fisher Information (`QFI`), and Jordan–Wigner / Bravyi–Kitaev fermionic-to-qubit mappings.
- **Spinning Black Holes (`KerrMetricSpinningBH`)**: Boyer–Lindquist metric tensor $g_{\mu\nu}(r,\theta; M, a)$, outer/inner event horizons $r_\pm = r_s/2 \pm \sqrt{(r_s/2)^2 - a^2}$ (with $a = J/(Mc)$), static limit ergosphere, ISCO (Innermost Stable Circular Orbit), and Hawking temperature $T_H = \frac{\hbar \kappa}{2\pi c k_B}$ with surface gravity $\kappa = \frac{c^2 (r_+ - r_-)}{2 (r_+^2 + a^2)}$; the familiar $T_H = \frac{\hbar c^3}{8\pi G M k_B}$ is the non-rotating ($a = 0$) special case.

```vetra
$enum: PauliOperator       { IdentityI, PauliX, PauliY, PauliZ, RaisingPlus, LoweringMinus }
@error_band("E12520..E12539")
$enum: QuantumPhysicsError : uint16 {
    ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION             = 12520,   # |Tr(rho) - 1| > tol or negative eigenvalue < -tol (legacy TraceNormDeviation)
    ERR_QUANTUM_PHYSICS_NON_HERMITIAN_HAMILTONIAN        = 12521,   # ||H - H^dagger||_F > eps (legacy NonHermitianHamiltonian)
    ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS = 12522, # |chi| > 1 in a Kerr query (legacy NakedSingularitySpinExceedsMass)
    ERR_QUANTUM_PHYSICS_SPACELIKE_CAUSAL_VIOLATION       = 12523,   # ds^2 < 0 in a query that requires a timelike/lightlike separation (legacy SpacelikeCausalViolation)
    ERR_QUANTUM_PHYSICS_INVALID_PARAMETER                = 12524,   # mass <= 0, n < 1, l >= n, grid_n < 3, dt <= 0, probability outside [0, 1]
    ERR_QUANTUM_PHYSICS_DIM_MISMATCH                     = 12525,   # operator / state / subsystem dimensions disagree (product of dims != d)
    ERR_QUANTUM_PHYSICS_NOT_POSITIVE_SEMIDEFINITE        = 12526,   # density matrix with an eigenvalue < -tol
    ERR_QUANTUM_PHYSICS_NOT_UNITARY                      = 12527,   # user gate U with ||U U^dagger - I||_F > eps
    ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE         = 12528,   # qubit index >= num_qubits, or control == target
    ERR_QUANTUM_PHYSICS_STATEVECTOR_TOO_LARGE            = 12529,   # 2^n * 16 B exceeds the selected tier / n > 62
    ERR_QUANTUM_PHYSICS_NO_CONVERGENCE                   = 12530,   # SCF / variational / eigensolver exhausted max_iter
    ERR_QUANTUM_PHYSICS_ZERO_NORM_STATE                  = 12531,   # normalisation of a zero vector, or measurement outcome of probability 0
    ERR_QUANTUM_PHYSICS_DEGENERATE_LEVEL                 = 12532,   # non-degenerate perturbation theory applied to a (near-)degenerate level (gap < tol)
    ERR_QUANTUM_PHYSICS_NO_TURNING_POINTS                = 12533,   # WKB turning points invalid (E >= V everywhere, or x_turn1 >= x_turn2)
    ERR_QUANTUM_PHYSICS_UNSUPPORTED_REPRESENTATION       = 12534,   # gamma-matrix representation string not DiracPauli / WeylChiral / Majorana
    ERR_QUANTUM_PHYSICS_GRID_UNDERRESOLVED               = 12535,   # k_max^2 dt hbar/(2 m) >= pi (split-step phase aliasing) or dx too coarse for the potential
    ERR_QUANTUM_PHYSICS_CANCELLED                        = 12536    # CancelToken fired on an _async operation
}

$struct: KerrBlackHoleProps {
    float64 mass_kg;
    float64 spin_param_a_m;                 # J / (M * c)
    float64 outer_horizon_r_plus_m;
    float64 ergosphere_equator_m;
    float64 isco_prograde_radius_m;
    float64 hawking_temperature_K;
    float64 bekenstein_hawking_entropy_J_K;
}

$cls: "OpenQuantumAndRelativityEngine" {
    $mtd: "pauli_matrix"(PauliOperator op) -> Mat[cmplx-float64];
    $mtd: "partial_trace_bipartite"(&Mat[cmplx-float64] rho_AB, u32 dim_A, u32 dim_B, bool trace_out_B <- true) -> Mat[cmplx-float64];
    $mtd: "von_neumann_entropy"(&Mat[cmplx-float64] rho) -> float64;
    $mtd: "wootters_concurrence_2qubit"(&Mat[cmplx-float64] rho_4x4) -> float64;
    $mtd: "step_lindblad_rk4"(&Mat[cmplx-float64] rho, &Mat[cmplx-float64] H, &$arr[Mat[cmplx-float64]] jump_ops_L, &$arr[float64] rates_gamma, float64 dt_s) -> Result[Mat[cmplx-float64], QuantumPhysicsError];
    $mtd: "kerr_black_hole_horizons"(float64 mass_kg, float64 dimensionless_spin_chi) -> Result[KerrBlackHoleProps, QuantumPhysicsError];
}
```

---

# 65. QUANTUM LIOUVILLE–VON NEUMANN PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_qm_hilbert_uninitialized {
    u32 hilbert_dim_d;
}

$struct: $state_qm_hamiltonian_assembled {
    u32 hilbert_dim_d;
    float64 spectral_norm_J;
}

$struct: $state_qm_unitary_crank_nicolson {
    u64 step_index;
    float64 trace_rho;
    float64 purity_tr_rho2;
}

$struct: $state_qm_lindblad_decohering {
    u64 step_index;
    float64 von_neumann_entropy;
}

$struct: $state_qm_projective_measurement {
    u32 collapsed_eigenstate_idx;
    float64 born_probability;
}

$struct: $state_qm_expectation_converged {
    float64 observable_expectation_val;
    float64 variance_uncertainty;
}

$struct: $state_qm_norm_violation_fault {
    QuantumPhysicsError error_code;
    float64 trace_drift;
}

$stmac: ($name <- "QuantumEvolutionStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_qm_hilbert_uninitialized,
        $struct:$state_qm_hamiltonian_assembled,
        $struct:$state_qm_unitary_crank_nicolson,
        $struct:$state_qm_lindblad_decohering,
        $struct:$state_qm_projective_measurement,
        $struct:$state_qm_expectation_converged,
        $struct:$state_qm_norm_violation_fault
    ];
    $init: $struct:$state_qm_hilbert_uninitialized;
    $terminal: [ $struct:$state_qm_expectation_converged, $struct:$state_qm_norm_violation_fault ];

    $transition: (from: $state_qm_hilbert_uninitialized,    to: $state_qm_hamiltonian_assembled,    on: construct_hermitian_hamiltonian);
    $transition: (from: $state_qm_hamiltonian_assembled,    to: $state_qm_norm_violation_fault,     on: hamiltonian_not_hermitian);
    $transition: (from: $state_qm_hamiltonian_assembled,    to: $state_qm_unitary_crank_nicolson,   on: apply_cayley_unitary_propagator);
    $transition: (from: $state_qm_unitary_crank_nicolson,   to: $state_qm_lindblad_decohering,      on: evaluate_gksl_dissipator_superoperator);
    $transition: (from: $state_qm_lindblad_decohering,      to: $state_qm_norm_violation_fault,     on: trace_or_positivity_violated);
    $transition: (from: $state_qm_lindblad_decohering,      to: $state_qm_projective_measurement,   on: apply_luders_von_neumann_projection);
    $transition: (from: $state_qm_projective_measurement,   to: $state_qm_expectation_converged,     on: compute_born_expectation_tr_rho_A);
}

@tier_hint(vram)
$fn: "evolve_lindblad_open_quantum_system"(&Mat[cmplx-float64] rho0, &Mat[cmplx-float64] H, &$arr[Mat[cmplx-float64]] L_ops, &$arr[float64] gammas, float64 dt_s, u32 steps) -> Result[Mat[cmplx-float64], QuantumPhysicsError] {
    Mat[cmplx-float64] rho <- rho0;
    $for (s $in 0u..steps) {
        rho <- OpenQuantumAndRelativityEngine::step_lindblad_rk4(&rho, &H, L_ops, gammas, dt_s)?;
    }
    $ret Ok(rho);
}
```

---

# 66. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: $std::science::quantum::{QuantumWaveEngine, RelativisticMechanics, OpenQuantumAndRelativityEngine, KerrBlackHoleProps, QuantumPhysicsError};

$fn: "entry_quantum_relativity_demo"() -> Result[i32, QuantumPhysicsError] {
    # 1. Hydrogen n=1 -> n=2 (Lyman-alpha, Bohr model with infinite nuclear mass): dE = 10.204 eV, lambda = 121.50 nm
    #    (the measured 121.567 nm differs by the reduced-mass factor 1/(1 + m_e/m_p) and the 2p fine structure)
    float64 e1_J <- QuantumWaveEngine::hydrogen_bohr_energy_J(1u, 1u);
    float64 e2_J <- QuantumWaveEngine::hydrogen_bohr_energy_J(2u, 1u);
    float64 lambda_m <- 2.0 * PI * HBAR * C_LIGHT / (e2_J - e1_J);      # 1.2150e-7 m

    # 2. Kerr spinning black hole (10 solar masses, dimensionless spin chi = 0.95):
    #    r_g = 14.767 km, r+ = 19.378 km, r- = 10.156 km, ISCO (prograde) = 28.607 km, T_H = 2.94e-9 K, S_BH = 9.50e55 J/K
    KerrBlackHoleProps kerr_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(10.0 * 1.98847e30, 0.95)?;

    # 3. Bell state entanglement: concurrence 1, reduced-state entropy 1 bit
    QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
    DensityMatrix rho_q0 <- bell.reduced_density_qubit(0u);
    float64 s_bits <- rho_q0.von_neumann_entropy(2.0);                    # 1.0
    $ret Ok(0);
}
```

---

# 67. EXPORTED SPECIFICATIONS, EDGE CASES & SMOKE TESTS

## 67.1 Exported Structs, Enums & Engine Aliases

```vetra
$type: LindbladMasterSolver <- OpenQuantumAndRelativityEngine;
$type: KerrMetricSpinningBH <- KerrBlackHoleProps;

$enum: QuantumCircuitGate {
    GateI, GateX, GateY, GateZ, GateH, GateS, GateT,
    GateRx, GateRy, GateRz, GateCNOT, GateCZ, GateSWAP, GateCCNOT
}

$struct: VariationalQaoaAnsatz {
    u32 num_qubits,
    u32 depth_p,
    $vec[float64] gamma_angles,
    $vec[float64] beta_angles
}

$struct: RelativisticEventCone {
    $arr[float64, 4] origin_ct_xyz,
    $arr[float64, 4] target_ct_xyz,
    float64 minkowski_interval_ds2
}

$cls: "QuantumWaveEngine" {
    # Bohr energy level E_n = -13.605693122994 eV * Z^2 / n^2 in Joules (infinite nuclear mass; multiply by 1/(1 + m_e/M_nucleus) for the reduced mass)
    $mtd: "hydrogen_bohr_energy_J"(u32 n, u32 atomic_number_z) -> float64 {
        $if (n == 0u) { $ret 0.0; }
        float64 rydberg_J <- 2.1798723611035e-18;
        float64 zf <- atomic_number_z as float64;
        float64 nf <- n as float64;
        $ret -rydberg_J * (zf * zf) / (nf * nf);
    }
}

$cls: "RelativisticMechanics" {
    # Minkowski spacetime interval ds^2 = (c*dt)^2 - dx^2 - dy^2 - dz^2 (+--- signature)
    $mtd: "spacetime_interval_sq"($arr[float64, 4] a, $arr[float64, 4] b) -> float64 {
        float64 d0 <- b[0] - a[0];
        float64 d1 <- b[1] - a[1];
        float64 d2 <- b[2] - a[2];
        float64 d3 <- b[3] - a[3];
        $ret d0 * d0 - (d1 * d1 + d2 * d2 + d3 * d3);
    }
}
```

## 67.2 Error Semantics, Edge Cases, Thread-Safety & Memory Ownership

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QuantumPhysicsError` -> `@error_band("E12520..E12539")` (17 of 20 codes used). Variants are `ERR_QUANTUM_PHYSICS_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

| Condition / Edge Case | Behaviour / Error Variant | Complexity & Notes |
|---|---|---|
| `|chi| > 1.0` in `kerr_black_hole_horizons` | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS`; `mass_kg <= 0.0` or NaN -> `ERR_QUANTUM_PHYSICS_INVALID_PARAMETER` | `O(1)`; extremal limit `|chi| == 1.0` returns `r_+ = GM/c^2` |
| `||H - H^\dagger||_F > eps` in Hamiltonian assembly/Lindblad | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NON_HERMITIAN_HAMILTONIAN` | `O(d^2)` check |
| `|Tr(rho) - 1.0| > tol` or negative eigenvalue `< -tol` during Lindblad RK4 | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION` | Transitions to `$state_qm_norm_violation_fault` |
| `ds^2 < 0` for timelike causal query | `QuantumPhysicsError::ERR_QUANTUM_PHYSICS_SPACELIKE_CAUSAL_VIOLATION` | `O(1)` |
| `QuantumCircuit` statevector allocation (`n` qubits) | `2^n * 16` bytes (`cmplx-float64`): `n = 20` is 16 MiB, `n = 28` is 4 GiB, `n = 30` is 16 GiB | `O(2^n)` per gate application; `n >= 28` requires `$vmem.$tier1_vram` or distributed slicing; too large for the tier -> `ERR_QUANTUM_PHYSICS_STATEVECTOR_TOO_LARGE` |

- **Thread-Safety & Ownership**: `QuantumCircuit` owns its `statevec` (`$vec[cmplx-float64]`); gate methods mutate `$cslf` in place and are not concurrently callable without external synchronization. `DensityMatrix` and `OpenQuantumAndRelativityEngine` pure functions are thread-safe over immutable `&Mat[cmplx-float64]` inputs.

## 67.3 Smoke Tests (`$test`)

```vetra
$import: $std::science::quantum::{QuantumWaveEngine, RelativisticMechanics, OpenQuantumAndRelativityEngine, KerrBlackHoleProps, QuantumPhysicsError};

$test: "test_quantum_bohr_and_kerr_limits" {
    float64 e1 <- QuantumWaveEngine::hydrogen_bohr_energy_J(1u, 1u);
    float64 e2 <- QuantumWaveEngine::hydrogen_bohr_energy_J(2u, 1u);
    assert_true(e1 < e2 && e1 < -2.1e-18 && e2 > -6.0e-19);

    # Valid sub-extremal Kerr black hole
    Result[KerrBlackHoleProps, QuantumPhysicsError] ok_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(1.98847e30, 0.9);
    assert_true(ok_bh.is_ok());

    # Super-extremal spin |chi| > 1.0 must fail with NakedSingularitySpinExceedsMass
    Result[KerrBlackHoleProps, QuantumPhysicsError] bad_bh <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(1.98847e30, 1.05);
    assert_eq(bad_bh.err().unwrap(), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_NAKED_SINGULARITY_SPIN_EXCEEDS_MASS);

    $arr[float64, 4] p0 <- [0.0, 0.0, 0.0, 0.0];
    $arr[float64, 4] p1 <- [5.0, 3.0, 4.0, 0.0];
    assert_eq(RelativisticMechanics::spacetime_interval_sq(p0, p1), 0.0); # Null lightlike interval
}
```

---

# 68. NORMATIVE FORMULAS AND NUMERICS

## 68.1 Operators, states and measurement

| Item | Definition | Edge behaviour |
| :--- | :--- | :--- |
| `purity` | `Tr(rho^2)`; pure `= 1`, maximally mixed in dimension `d` is `1/d` | |
| `von_neumann_entropy(base)` | `-sum lambda_i log_base lambda_i` over eigenvalues of `rho` (`0 log 0 = 0`); maximum `log_base d` | eigenvalue `< -tol` -> `ERR_QUANTUM_PHYSICS_NOT_POSITIVE_SEMIDEFINITE` (checked form) |
| `partial_trace(dims, k)` | `(Tr_k rho)_{(i,i'),(j,j')}`: sum over the traced index; `prod(dims)` must equal the matrix size | mismatch -> `ERR_QUANTUM_PHYSICS_DIM_MISMATCH` |
| `check_robertson(psi, A, B)` | `sigma_A sigma_B >= 0.5 abs(<[A, B]>)`, `sigma_X^2 = <X^2> - <X>^2` | state `|0>`, `A = X`, `B = Y`: `sigma_A = sigma_B = 1`, product `1`, bound `0.5 abs(<2iZ>) = 1` (equality, `satisfied = true` within `1e-12`) |
| `fidelity(rho, sigma)` | `(Tr sqrt(sqrt(rho) sigma sqrt(rho)))^2` (Uhlmann); pure `|psi>`: `<psi|sigma|psi>` | `[0, 1]` |
| `wootters_concurrence_2qubit` | `C = max(0, l1 - l2 - l3 - l4)`, `l_i` decreasing square roots of the eigenvalues of `rho rho~`, `rho~ = (Y(x)Y) rho^* (Y(x)Y)` | Bell state: `C = 1`; product state: `0`; reduced-state entropy of a Bell qubit is `ln 2 = 1` bit |
| Born rule / Lüders projection | outcome `i` with `p_i = Tr(P_i rho)`, post-state `P_i rho P_i / p_i` | `p_i = 0` outcome requested -> `ERR_QUANTUM_PHYSICS_ZERO_NORM_STATE` |
| `solve_tise_1d` | finite-difference `H = -hbar^2/(2 m dx^2) (tridiag(1, -2, 1)) + diag(V)` on `grid_n` interior points with Dirichlet ends; lowest `k` eigenpairs by the symmetric tridiagonal solver (`O(N k)`) | error `O(dx^2)`: harmonic oscillator levels `hbar omega (n + 1/2)`, infinite well `n^2 pi^2 hbar^2/(2 m L^2)` reproduced to `(dx/L)^2`; `grid_n < 3` -> `ERR_QUANTUM_PHYSICS_INVALID_PARAMETER` |
| `propagate_tdse_split_step` | Strang splitting: `psi(t+dt) = e^{-i V dt/(2 hbar)} F^-1 e^{-i hbar k^2 dt/(2 m)} F e^{-i V dt/(2 hbar)} psi`; exactly unitary, local error `O(dt^3)`, periodic box | require `hbar k_max^2 dt/(2 m) < pi` with `k_max = pi/dx`, else `ERR_QUANTUM_PHYSICS_GRID_UNDERRESOLVED`; norm drift `> 1e-9` after the run -> `ERR_QUANTUM_PHYSICS_TRACE_NORM_DEVIATION` |
| Crank–Nicolson / Cayley | `(I + i H dt/(2 hbar)) psi' = (I - i H dt/(2 hbar)) psi`; unitary for Hermitian `H`, `O(dt^2)`, one tridiagonal solve per step | |
| `step_lindblad_rk4` | classical RK4 on `d rho/dt = L(rho)` (GKSL form of 3.1) | RK4 is a polynomial in the generator, and `Tr L(.) = 0`, so the trace is preserved to rounding; **complete positivity is not guaranteed** for large `dt` -> choose `dt << 1/max(norm(H)/hbar, gamma_k norm(L_k)^2)`; `step_lindblad_exp` (matrix exponential of the `d^2 x d^2` superoperator) is exactly CP |

## 68.2 Gates and circuits

Standard definitions (basis `|0>, |1>`, little-endian multi-qubit order): `X = [[0,1],[1,0]]`, `Y = [[0,-i],[i,0]]`, `Z = diag(1,-1)`, `H = (1/sqrt 2) [[1,1],[1,-1]]`, `S = diag(1, i)`, `T = diag(1, e^{i pi/4})`, `Rx(t) = exp(-i t X/2) = [[cos(t/2), -i sin(t/2)],[-i sin(t/2), cos(t/2)]]`, `Ry(t) = [[cos(t/2), -sin(t/2)],[sin(t/2), cos(t/2)]]`, `Rz(t) = diag(e^{-i t/2}, e^{i t/2})`. Raising/lowering `sigma_+- = (X +- iY)/2`. `CNOT(c, t)` flips `t` when `c = 1`; `CCNOT` flips on two controls; `SWAP` exchanges two qubits. Single-qubit gate on qubit `q` is a stride-`2^q` loop over amplitude pairs (`O(2^n)`, two FMA per output); `CNOT` swaps `2^(n-2)` amplitude pairs. Index `>= n` or `control == target` -> `ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE`; a user-supplied unitary is checked (`ERR_QUANTUM_PHYSICS_NOT_UNITARY`).

- **`qft`**: `|j> -> (1/sqrt N) sum_k e^{2 pi i j k/N} |k>`, `N = 2^n`; `n` Hadamards, `n(n-1)/2` controlled-phase gates `diag(1,1,1,e^{2 pi i/2^m})`, then `floor(n/2)` swaps (bit reversal). `O(n^2)` gates.
- **Grover**: for `M` marked items among `N`, `theta = asin(sqrt(M/N))`, success probability after `k` iterations `sin^2((2k+1) theta)`, optimum `k = floor(pi/4 sqrt(N/M))`; `N = 1024`, `M = 1`: `k = 25`, `P = 0.99946`.
- **Phase estimation (`qpe`)**: with `t` counting qubits the estimate has resolution `2^-t` and success probability `>= 4/pi^2 = 0.405` for the nearest bin; using `t + ceil(log2(2 + 1/(2 eps)))` qubits makes the failure probability `<= eps`.
- **Kraus channels**: depolarising `rho -> (1-p) rho + (p/3)(X rho X + Y rho Y + Z rho Z)`; amplitude damping `K0 = [[1,0],[0,sqrt(1-g)]]`, `K1 = [[0,sqrt g],[0,0]]` with `g = 1 - e^{-t/T1}`; phase damping `K0 = [[1,0],[0,sqrt(1-l)]]`, `K1 = [[0,0],[0,sqrt l]]`, `1/T2 = 1/(2 T1) + 1/T_phi`. Completeness `sum K^dagger K = I` is checked at construction.
- **VQE/QAOA gradients**: parameter-shift rule `dE/dtheta = (E(theta + pi/2) - E(theta - pi/2))/2` for gates `exp(-i theta P/2)`; `expectation_pauli("XZI")` multiplies per-qubit factors, `O(2^n)`.

## 68.3 Execution class, errors, memory

| API | Class | Errors (`QuantumPhysicsError::`) | Memory / tier |
| :--- | :--- | :--- | :--- |
| operator algebra, `DensityMatrix`, `UncertaintyAnalyzer`, Pauli/gamma matrices | COMPUTE | `ERR_..._DIM_MISMATCH`, `ERR_..._NOT_POSITIVE_SEMIDEFINITE`, `ERR_..._NON_HERMITIAN_HAMILTONIAN` | `O(d^2)` in `$tier0_cache`/`$tier2_dram` |
| `QuantumCircuit` gates, `expectation_pauli`, `reduced_density_qubit` | COMPUTE for `n < 24`, ASYNC above | `ERR_..._QUBIT_INDEX_OUT_OF_RANGE`, `ERR_..._NOT_UNITARY`, `ERR_..._STATEVECTOR_TOO_LARGE` | `2^n * 16 B` statevector (`$tier2_dram`, `$tier1_vram` for `n >= 28`) |
| `solve_tise_1d`, `propagate_tdse_split_step`, `solve_lindblad_master` | ASYNC above `2^20` grid points / `d >= 256`, else COMPUTE | `ERR_..._GRID_UNDERRESOLVED`, `ERR_..._TRACE_NORM_DEVIATION`, `ERR_..._CANCELLED` | `O(N k)` / `O(N)` per step; trajectory `steps * N * 16 B` only if requested |
| `variational_minimize`, `run_vqe`, SCF | ASYNC | `ERR_..._NO_CONVERGENCE`, `ERR_..._CANCELLED` | `O(2^n)` plus optimiser state |
| QED / Dirac / hydrogen / Kerr closed forms | COMPUTE | `ERR_..._INVALID_PARAMETER`, `ERR_..._NAKED_SINGULARITY_SPIN_EXCEEDS_MASS`, `ERR_..._UNSUPPORTED_REPRESENTATION` | none |

Thread-safety: all free/closed-form functions and `OpenQuantumAndRelativityEngine` are pure; `QuantumCircuit` has mutating operations (one routine at a time); batched circuits run one circuit per `$worker_pool` lane.

## 68.4 Dirac, QED and hydrogen

- **Gamma matrices**, `{gamma^mu, gamma^nu} = 2 g^{mu nu}`, `g = diag(+,-,-,-)`. *DiracPauli*: `gamma^0 = diag(1,1,-1,-1)`, `gamma^i = [[0, sigma_i],[-sigma_i, 0]]`, `gamma^5 = i gamma^0 gamma^1 gamma^2 gamma^3 = [[0, I],[I, 0]]`. *WeylChiral*: `gamma^0 = [[0, I],[I, 0]]`, `gamma^i` as above, `gamma^5 = diag(-1,-1,1,1)`. Other strings -> `ERR_QUANTUM_PHYSICS_UNSUPPORTED_REPRESENTATION`. `feynman_slash(p) = gamma^0 p_0 - gamma . p`.
- **Mandelstam**: `s = (p1+p2)^2`, `t = (p1-p3)^2`, `u = (p1-p4)^2`, with `s + t + u = m1^2 + m2^2 + m3^2 + m4^2` (`c = 1`).
- **Klein–Nishina**: `k = E/(m c^2)`, `E'/E = 1/(1 + k(1 - cos theta))`, `d sigma/d Omega = (r_e^2/2) (E'/E)^2 (E'/E + E/E' - sin^2 theta)`; total `sigma = 2 pi r_e^2 { (1+k)/k^2 [ 2(1+k)/(1+2k) - ln(1+2k)/k ] + ln(1+2k)/(2k) - (1+3k)/(1+2k)^2 }`, tending to the Thomson value `8 pi r_e^2/3 = 6.6525e-29 m^2` as `k -> 0`. `r_e = 2.8179403262e-15 m`.
- **Schwinger**: `a_e = (g-2)/2 = alpha/(2 pi) = 1.16141e-3`. **Running coupling (1-loop)**: `alpha(Q^2) = alpha / (1 - (alpha/(3 pi)) sum_f N_c Q_f^2 ln(Q^2/m_f^2))` over charged fermions with `m_f^2 < Q^2`; electron only at `Q = 91.19 GeV` gives `1/alpha = 134.47` (the full Standard-Model fermion sum gives about `128`).
- **Hydrogen**: Bohr `E_n = -RYDBERG_ENERGY_J Z^2/n^2` (`-13.6057 eV` for `n = 1`; with reduced mass `13.5983 eV`). Fine structure (`foldy_wouthuysen_hydrogen_shift`): `Delta E_{nj} = E_n (alpha^2/n^2)(n/(j + 1/2) - 3/4)`; for `n = 2`: `2p_{1/2}`/`2s_{1/2}` shift `-5.660e-5 eV`, `2p_{3/2}` `-1.132e-5 eV`, splitting `4.528e-5 eV` (`10.95 GHz`). Lamb shift and hyperfine structure are not included (needs QED radiative corrections).

## 68.5 Kerr black holes (Boyer–Lindquist, `G = c = 1` scaled by `r_g = G M/c^2`)

`a = chi r_g`; `r_+- = r_g (1 +- sqrt(1 - chi^2))`; static limit (ergosphere) `r_E(theta) = r_g (1 + sqrt(1 - chi^2 cos^2 theta))` (equator `2 r_g`); prograde ISCO `r_isco = r_g {3 + Z2 - sqrt((3 - Z1)(3 + Z1 + 2 Z2))}`, `Z1 = 1 + (1-chi^2)^(1/3) [(1+chi)^(1/3) + (1-chi)^(1/3)]`, `Z2 = sqrt(3 chi^2 + Z1^2)` (`chi = 0`: `6 r_g`; `chi = 1`: `r_g`; retrograde uses `-` before `Z2` and `chi -> -chi` sign flip, `9 r_g` at `chi = 1`); Hawking temperature via `kappa` of 3.1; Bekenstein–Hawking entropy `S = k_B c^3 A/(4 G hbar)` with horizon area `A = 4 pi (r_+^2 + a^2)`. Extremal `chi = 1` gives `T_H = 0`.

## 68.6 Approximation methods

Non-degenerate TIPT: `E_n^(1) = <n|V|n>`, `E_n^(2) = sum_{m != n} abs(<m|V|n>)^2/(E_n^(0) - E_m^(0))` (a gap below `1e-12 * norm(H0)` -> `ERR_QUANTUM_PHYSICS_DEGENERATE_LEVEL`; use degenerate PT by diagonalising `V` within the degenerate subspace). Fermi's golden rule: `Gamma = (2 pi/hbar) abs(V_fi)^2 rho(E_f)` (`fermis_golden_rule` returns this with `hbar = HBAR`). Rabi: `P_2(t) = (Omega^2/Omega_eff^2) sin^2(Omega_eff t/2)`, `Omega_eff = sqrt(Omega^2 + Delta^2)`. WKB tunnelling: `T ~ exp(-(2/hbar) integral_{x1}^{x2} sqrt(2 m (V(x) - E)) dx)` (turning points with `x1 >= x2` or no classically forbidden region -> `ERR_QUANTUM_PHYSICS_NO_TURNING_POINTS`). Variational principle: `E_var = <psi(theta)|H|psi(theta)>/<psi|psi> >= E_0` for every trial state.

## 68.7 Verified reference values

| Quantity | Value |
| :--- | :--- |
| `E_1` hydrogen (infinite mass) | `-2.17987e-18 J = -13.6057 eV` |
| Lyman-alpha (Bohr) | `10.2043 eV`, `121.502 nm` |
| Klein–Nishina total at `k = 0.001 / 1 / 10` | `6.6392e-29 / 2.8654e-29 / 8.1665e-30 m^2` |
| Klein–Nishina forward `d sigma/d Omega` | `r_e^2` for every `k` |
| Kerr `M = 10 M_sun`, `chi = 0.95` | `r_g = 14.7667 km`, `r_+ = 19.3776 km`, `r_- = 10.1558 km`, `r_isco = 28.6066 km`, `T_H = 2.936e-9 K`, `S = 9.502e55 J/K` |
| Hawking `T` Schwarzschild `1 M_sun` | `6.170e-8 K` |
| Grover `N = 1024`, `M = 1` | `k = 25`, `P = 0.99946` |
| `alpha/(2 pi)` | `1.16141e-3` |

## 68.8 Additional tests and benchmarks

```vetra
$test: "quantum_reference_values" {
    $var: Vec[cmplx-float64] zero <- Vec::from([1.0 + 0.0j, 0.0 + 0.0j]);
    $var: UncertaintyReport r <- UncertaintyAnalyzer::check_robertson(zero, &OpenQuantumAndRelativityEngine::pauli_matrix(PauliOperator::PauliX), &OpenQuantumAndRelativityEngine::pauli_matrix(PauliOperator::PauliY));
    assert_close(r.product_sigA_sigB, 1.0, 1.0e-12, 0.0, "sigma_x sigma_y");
    assert_close(r.robertson_lower_bound, 1.0, 1.0e-12, 0.0, "Robertson bound");
    assert_true(r.satisfied);

    $var: QuantumCircuit bell <- QuantumCircuit::new(2u).h(0u).cnot(0u, 1u);
    assert_close(bell.reduced_density_qubit(0u).von_neumann_entropy(2.0), 1.0, 1.0e-12, 0.0, "Bell entropy (bits)");
    assert_close(bell.reduced_density_qubit(0u).purity(), 0.5, 1.0e-12, 0.0, "Bell purity");

    assert_close(QedScattering::klein_nishina_total(0.51099895), 2.8654e-29, 1.0e-4, 0.0, "Klein-Nishina total");   # 511 keV photon (k = 1), m^2
    assert_close(QedScattering::schwinger_anomalous_g_minus_2(), 1.16141e-3, 1.0e-5, 0.0, "Schwinger g-2");

    $var: KerrBlackHoleProps k <- OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(10.0 * 1.98847e30, 0.95).unwrap();
    assert_close(k.outer_horizon_r_plus_m, 19377.6, 3.0e-5, 0.0, "Kerr r_plus");
    assert_close(k.isco_prograde_radius_m, 28606.6, 3.0e-5, 0.0, "Kerr r_isco");
    assert_eq(OpenQuantumAndRelativityEngine::kerr_black_hole_horizons(-1.0, 0.5).err().unwrap(), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_INVALID_PARAMETER);
    assert_eq(QuantumCircuit::new(2u).cnot(1u, 1u).err().unwrap_or(QuantumPhysicsError::ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE), QuantumPhysicsError::ERR_QUANTUM_PHYSICS_QUBIT_INDEX_OUT_OF_RANGE);
}

$bench: "quantum_statevector_h_layer_24q"(iterations: 20, warmup: 2) { }        # GB/s of amplitude traffic; one H on each of 24 qubits
$bench: "quantum_tdse_split_step_4096"(iterations: 100, warmup: 5) { }
$bench: "quantum_lindblad_rk4_d16"(iterations: 1000, warmup: 50) { }
```

## 68.9 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source construct | Vetra equivalent | Notes |
| :--- | :--- | :--- |
| QuTiP (`Qobj`, `mesolve`, `sesolve`, `ptrace`, `entropy_vn`, `concurrence`) | `DensityMatrix`, `solve_lindblad_master`, `propagate_tdse_split_step`, `partial_trace`, `von_neumann_entropy`, `wootters_concurrence_2qubit` | `hbar = HBAR` explicit, not `1` |
| Qiskit (`QuantumCircuit`, `Statevector`, `qft`, `Pauli`, `SparsePauliOp`, `VQE`) / Cirq / PennyLane | `QuantumCircuit`, `qft`, `expectation_pauli`, `run_vqe`, `VariationalQaoaAnsatz` | little-endian qubit order as Qiskit |
| Eigen / Armadillo / SciPy `eigh` for TISE, `scipy.sparse.linalg.eigsh` | `solve_tise_1d` through `$std::linalg` tridiagonal eigensolver | |
| FeynCalc / FORM gamma traces, `sympy.physics.matrices.mgamma` | `DiracSolver::gamma_matrix`, `feynman_slash`, Mandelstam helpers | numeric traces only |
| Einstein Toolkit / `kerrgeodesic_gw`, `astropy` BH formulas, `scipy.constants` | `kerr_black_hole_horizons`, `$std::science::constants` | closed forms |
| PySCF / Psi4 Hartree–Fock | `QuantumApprox` SCF entry points | minimal-basis only; production chemistry out of scope |
| Rust `qsim`/`roqoqo`, Java `Strange`/`Tweedledum`, C++ `QuEST`/`Qulacs` | `QuantumCircuit` | statevector backend |

## 68.10 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| Hardware backends and transpilation (IBMQ, IonQ), pulse-level control | no vendor network clients in std |
| Tensor-network / MPS simulators | not in this member; `$std::linalg::tensors` `tensor_train_svd` is the building block |
| Full-Standard-Model running couplings, loop QED beyond Schwinger/Uehling | needs a dedicated particle-physics package |
| Lamb shift, hyperfine splitting | require radiative QED corrections |
