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
|  [std-science-library.md]                     Umbrella $pkg: "std-science", SI CODATA-2022, $stmac FSM   |
|   ├── std-science-mechanics-kinematics-library.md     ::kinematics, ::rotational, ::lagrangian           |
|   ├── std-science-electrodynamics-library.md          ::electrodynamics (Coulomb/Biot-Savart/Maxwell)    |
|   ├── std-science-thermodynamics-library.md           ::thermodynamics, ::statmech (EOS/G/H/F/Cycles)    |
|   ├── std-science-electrical-powersystems-library.md  ::circuits, ::machines, ::powersystems (Switchgear)|
|   ├── std-science-optics-library.md                   ::optics (Lenses/Mirrors/ABCD/Fresnel/Fabry-Perot) |
|   └── std-science-quantum-library.md                  ::quantum (Uncertainty/TISE/TDSE/Dirac/QED/Qubits) |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Package File Collection Layout (`std-science`)
| # | Member Spec File | Sub-Namespaces Exported | Primary Domain Coverage |
| :-: | :--- | :--- | :--- |
| **1** | [`std-science-library.md`](std-science-library.md) | Umbrella (`$std::science`), `constants`, `units` | `$pkg: "std-science"`, CODATA-2022 SI constants, compile-time dimensional `Quantity`, `$stmac: science_multiphysics_solver_fsm`, `$export`, 4 multiphysics worked examples |
| **2** | [`std-science-mechanics-kinematics-library.md`](std-science-mechanics-kinematics-library.md) | `kinematics`, `rotational`, `lagrangian` | Distance/displacement/speed/velocity/accel/**jerk**/snap/crackle/pop, `suvat_solve`, drag trajectories, force/impulse/momentum/Tsiolkovsky rocket, collisions, work/power, **kinetic & potential energies**, Kepler orbits, Navier–Stokes, Special Relativity; **angular displacement/velocity/acceleration**, centripetal/Coriolis, Inertia Tensor + Steiner, **Torque**, **Euler Rigid-Body**, Angular Momentum, Euler–Lagrange & Hamiltonian |
| **3** | [`std-science-electrodynamics-library.md`](std-science-electrodynamics-library.md) | `electrodynamics` | Charges/Coulomb/Gauss/Capacitance/Dielectrics ($\mathbf{E},\mathbf{D},\mathbf{P}$), Lorentz force, Biot–Savart/Ampère–Maxwell/Faraday–Lenz/Inductance ($\mathbf{B},\mathbf{H},\mathbf{M},\mathbf{A}$), Maxwell `FDTD`, Poynting, Liénard–Wiechert, Transmission lines (Smith chart/VSWR), `TE`/`TM` Waveguides, EM tensor $F^{\mu\nu}$ |
| **4** | [`std-science-thermodynamics-library.md`](std-science-thermodynamics-library.md) | `thermodynamics`, `statmech` | EOS (`IdealGas`, `VanDerWaals`, `RedlichKwong`, `PengRobinson`, Virial), Heat $Q$, Work $W$, **$U$, Enthalpy $H$, Helmholtz $F$, Gibbs Free Energy $G$**, Maxwell relations, Clausius–Clapeyron, Carnot/Otto/Diesel/Brayton/Rankine cycles, Fourier conduction, convection, Planck/Stefan–Boltzmann radiation, Partition functions, Fermi–Dirac/Bose–Einstein |
| **5** | [`std-science-electrical-powersystems-library.md`](std-science-electrical-powersystems-library.md) | `circuits`, `machines`, `powersystems` | AC phasors, **Fortescue `012`**, **Park `dq0`**, Clarke $\alpha\beta$; **Transformers** (Steinmetz T-model, 3-phase `Y-Δ`, `pu`, Jiles–Atherton inrush); **Motors & Generators** (DC, 3-phase Induction/`DFIG` `dq0`, Synchronous/`PMSM` Swing Eq, `BLDC`/Stepper); **$Y_{\text{bus}}$ Load Flow (`NR`/`FDLF`/`OPF`), Short-Circuit Faults (`SLG`/`LL`/`DLG`), Switchgear (`SF6`/Vacuum Cassie–Mayr arc, `TRV`, IDMT/`87`/`21` protection relays + `$stmac`)** |
| **6** | [`std-science-optics-library.md`](std-science-optics-library.md) | `optics` | Snell/TIR/Dispersion (`Sellmeier`/`Cauchy`), **Lensmaker's eq**, **Thin/Thick Lens & Mirror equations**, **ABCD Ray Matrices** & cavity stability, Seidel/chromatic aberrations, Fresnel ($R_s, R_p$, Brewster), Jones/Mueller polarization, **Fabry–Pérot Étalon**, Fraunhofer/Fresnel `FFT2D` diffraction, Gaussian beam $q$-propagation & lasers |
| **7** | [`std-science-quantum-library.md`](std-science-quantum-library.md) | `quantum` | **Heisenberg–Robertson uncertainty**, **Density matrix** & **Von Neumann entropy**, **`TISE`/`TDSE` (`SplitStepFourier`/Crank–Nicolson/`Lindblad`)**, **Perturbation (`TIPT`/`TDPT`/Fermi Golden Rule), Variational, `WKB`, Hartree–Fock**, **Klein–Gordon, Dirac ($\gamma^\mu$, Foldy–Wouthuysen)**, **QED (`Feynman` propagators, Mandelstam, `Klein–Nishina`, Schwinger $g-2$, running $\alpha$)**, **Qubits**, Gates, `QFT`, `Grover`, `VQE` |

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
    $mtd: "parse"($self_ref, &$string expr) -> Result[UnitDef, ScienceSimError];
    $mtd: "convert"($self_ref, float64 value, &$string from_unit, &$string to_unit) -> Result[float64, ScienceSimError];   # ERR_SCI_DIMENSIONAL_MISMATCH_FAULT if dims differ
    $mtd: "to_base_units"($self_ref, &DimensionedScalar q) -> DimensionedScalar;
    $mtd: "with_unit"($self_ref, UnitDef def) -> Result[UnitRegistry, ScienceSimError];
    $mtd: "is_compatible"($self_ref, &$string a, &$string b) -> bool;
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
    $mtd: "ci_bounds"($self_ref) -> (float64 lo, float64 hi);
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
    $var: GumResult r <- GumEngine::propagate(fn(&$arr[float64] x) -> float64 { $ret x[0] * x[1]; }, &in, None, 0.9545, false).unwrap();
    assert_close(r.y, 50.0, 1e-14, 0.0, "y");
    assert_close(r.u_combined, 0.7071067811865476, 1e-12, 0.0, "u_c");
    assert_close(r.coverage_k, 2.0, 1e-2, 0.0, "k at p=0.9545 (infinite dof)");
}

$bench: "gum_monte_carlo_1e6"(iterations: 5, warmup: 1) {
    $var: $arr[GumInput] in <- [GumInput { name: "x", mean: 1.0, std_uncertainty: 0.01 }];
    $var: (float64, float64, float64, float64) mc <- GumEngine::monte_carlo(fn(&$arr[float64] x) -> float64 { $ret x[0] * x[0]; }, &in, 1000000u64, 7u64, 0.9545).unwrap();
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
