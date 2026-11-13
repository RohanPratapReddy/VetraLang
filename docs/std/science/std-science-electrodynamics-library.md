# SCIENCE PACKAGE MEMBER: ELECTRODYNAMICS, MAXWELL EQUATIONS & WAVEGUIDES ($std::science::electrodynamics)

- **NOTE**: Member #3 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::electrodynamics`, utilizing vector calculus operators from [`$std::advmath::fields`](../math/std-advmath-geometry-fields-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution model)**: closed-form evaluators (fields of point charges, wires and loops, Lorentz force, skin depth, VSWR, waveguide modes, plasma parameters, boosts) are pure computation: **COMPUTE**, allocation-free except where a result is an array. `MaxwellFdtdSolver::step_yee_curl_eh` over a grid of `>= 2^20` cells, `solve_poisson_potential`, `NF2FF`/RCS sweeps and the `FDFD` mode solver are **ASYNC**: they return `$handle[Result[T, ElectrodynamicsError]]`, complete through `$intr`/`$intr_cycle`, and are cancellable. Nothing here is a SYNC-GATE. The per-API table is in 6.3.
- **NOTE (units and conventions)**: SI throughout (`V`, `A`, `T`, `Hz`, `m`); angles in radians; time-harmonic phasors use `exp(+j w t)` (engineering convention; `Z = R + j X`, inductor `+j w L`). Minkowski metric of this document: signature `(-, +, +, +)` with `x0 = c t` (`minkowski_norm_sq = -(c t)^2 + x^2 + y^2 + z^2`); the quantum document uses `(+, -, -, -)` and states it. CODATA-2022 constants, as exported by `$std::science::constants`: `C_LIGHT = 299792458 m/s` (exact), `MU_0 = 1.25663706127e-6 N/A^2` (no longer exact), `EPS_0 = 8.8541878188e-12 F/m`, `Z_0 = sqrt(MU_0/EPS_0) = 376.730313412 ohm`, `E_CHARGE = 1.602176634e-19 C` (exact), `M_ELECTRON = 9.1093837139e-31 kg`, `K_BOLTZMANN = 1.380649e-23 J/K` (exact), `K_COULOMB = 1/(4 pi EPS_0) = 8.9875517862e9 N m^2/C^2`.

## Table of Contents

1. Electrostatics, Magnetostatics & Lorentz–Maxwell Solvers
2. Multipole Expansions, Waveguides, Antennas & Plasma MHD
3. FDTD Yee-Lattice Pipeline, Hardware Tier Bindings & Formal `$stmac`
4. End-to-End Worked Example
5. Errors, Missing Structs & Edge Cases
6. Normative Formulas and Numerics (6.1 closed forms, 6.2 FDTD numerics, 6.3 execution classes, 6.4 verified reference values, 6.5 tests/benches, 6.6 migration, 6.7 not provided)

---

# 1. ELECTROSTATICS, MAGNETOSTATICS & LORENTZ–MAXWELL SOLVERS (`$std::science::electrodynamics`)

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
    $mtd: "step_yee_curl_eh"($mut self) -> void;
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

# 2. MULTIPOLE EXPANSIONS, WAVEGUIDES, ANTENNAS & PLASMA MHD (`$std::science::electrodynamics::waveguides`)

## 2.1 Spherical Multipoles, Rectangular/Cylindrical Waveguides & Phased-Array Antennas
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
    $mtd: "minkowski_norm_sq"($self_ref) -> float64; # -(ct)^2 + x^2 + y^2 + z^2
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

# 3. FDTD YEE-LATTICE PIPELINE, HARDWARE TIER BINDINGS & FORMAL `$stmac` SPECIFICATION

## 3.1 Multi-Scale Routine & Microprocessor Pipeline Integration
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

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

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

# 5. ERRORS, MISSING STRUCTS & EDGE CASES (ANTENNA PATTERN, PLASMA DISPERSION)

## 5.1 Missing Structs & Aliases (`AntennaPattern`, `PlasmaDispersionSolver`, `ElectrostaticsMagnetostatics`, `ElectrodynamicsWaves`)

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

## 5.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `ElectrodynamicsError` | Notes |
| :--- | :--- | :--- |
| `lorentz_boost_four_vector` with `|v| >= C_LIGHT` | `Err(ElectrodynamicsError::SuperluminalBetaError)` | Requires `beta^2 < 1.0` |
| `solve_rectangular_mode` with `freq_Hz < fc` | `Err(ElectrodynamicsError::EvanescentCutoffMode)` | Or returns attenuated `alpha > 0` in `solve_mode_evanescent` |
| `electric_field_and_potential` at `eval_r == q.pos` | Returns `Inf` / `SingularGreenKernel` | Use regularized Plummer/softening radius in particle-in-cell |
| `MaxwellFdtdSolver` memory | `O(Nx * Ny * Nz)` in `$vmem.$tier1_vram` / `$tier2_dram` | 6 field components (`Ex, Ey, Ez, Hx, Hy, Hz`) |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `ElectrodynamicsError` -> `@error_band("E12460..E12479")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `Electrostatics`, `MagnetostaticsAndInduction`, `WaveguideModeSolver`, and `MagnetohydrodynamicsEngine` are stateless & `$sync`-safe; `MaxwellFdtdSolver` owns its Yee lattice arrays (`&mut self` for `step_yee_curl_eh`).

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

# 6. NORMATIVE FORMULAS AND NUMERICS

## 6.1 Closed forms implemented by the evaluators (SI, `exp(+j w t)`)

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

## 6.2 FDTD numerics (Yee scheme, normative)

- **Updates** (lossless, free-space coefficients, `E` at `(i+1/2, j, k)` etc., `H` half a cell and half a step away): `H^{n+1/2} = H^{n-1/2} - (dt/mu) curl E^n` then `E^{n+1} = E^n + (dt/eps) curl H^{n+1/2}`; with conductivity `sigma`: `E^{n+1} = ((1 - sigma dt/(2 eps))/(1 + sigma dt/(2 eps))) E^n + (dt/eps)/(1 + sigma dt/(2 eps)) curl H^{n+1/2}`. Material arrays store the two coefficient fields `Ca`, `Cb` per component (the `+2` arrays counted in the memory estimate).
- **Stability (CFL)**: stable iff `S = c dt sqrt(1/dx^2 + 1/dy^2 + 1/dz^2) <= 1` (`courant_number` is this normalised `S`, so the guard in `run_fdtd_maxwell_pipeline` is exactly `S > 1`). For a cubic cell `dx = dy = dz` this is `c dt/dx <= 1/sqrt(3) = 0.577`, i.e. `dt <= dx/(c sqrt 3)` (`1.926 ps` for `dx = 1 mm`); in 1-D `S = 1` is the "magic" step with zero numerical dispersion. The default `dt` chosen by `MaxwellFdtdSolver::new` is `0.99` of the limit. The limit is set by the fastest wave speed in the grid, which is vacuum `c` whenever any cell is vacuum (physical media have `eps_r mu_r >= 1`); a grid filled entirely with a dielectric may use `c/sqrt(eps_r mu_r)` instead.
- **Resolution**: numerical dispersion error is `O((k dx)^2)`; at least `10` cells per wavelength in the densest dielectric (`dx <= lambda_min/(10 sqrt(eps_r,max))`) gives phase error `~ 1 %` after one wavelength, `20` cells `~ 0.25 %`. `new` returns `ERR_ELECTRODYNAMICS_GRID_TOO_SMALL` if the interior (grid minus two CPML layers) holds fewer than `2` cells per axis.
- **CPML**: polynomial grading `sigma(x) = sigma_max (x/d)^m`, `m = 3..4`, `sigma_max = 0.8 (m + 1)/(eta0 dx sqrt(eps_r mu_r))` (`~8.49 S/m` for `dx = 1 mm` in vacuum), `kappa_max = 1..15`, `alpha_max = 0.05..0.2` for low-frequency stability; theoretical normal-incidence reflection `R(0) = exp(-2 sigma_max d/((m+1) eps0 c))`. 10 cells give `R < 1e-4` for typical settings; late-time growth of the auxiliary `psi` arrays is detected by a running energy monitor and reported as `ERR_ELECTRODYNAMICS_PML_REFLECTION_DIVERGENCE`.
- **Energy check**: for a lossless closed cavity `U = 0.5 sum (eps E^2 + mu H^2) dV` is conserved to `O(eps)` per step (leapfrog is symplectic in the staggered inner product); a drift beyond `1e-9 U` per `1000` steps returns `ERR_ELECTRODYNAMICS_ENERGY_CONSERVATION` when `check_energy` is set.
- **Memory**: `6` field arrays + `3` coefficient arrays per cell `x 4 B` (`f32`) or `8 B` (`f64`); `Nx Ny Nz = 400^3 = 6.4e7` cells need `1.54 GB` at `f32` for the six fields (`+0.77 GB` for the three coefficient arrays), so the grid is tiled across `$tier1_vram` with halo exchange (`$tc` traffic controller) when it exceeds the device memory.

## 6.3 Execution class, errors and ownership by API group

| API | Class | Errors (`ElectrodynamicsError::`) | Memory / tier | Concurrency |
| :--- | :--- | :--- | :--- | :--- |
| `Electrostatics`, `MagnetostaticsAndInduction` closed forms | COMPUTE | `ERR_..._SINGULAR_GREEN_KERNEL` (checked forms), `ERR_..._INVALID_PARAMETER` | none | stateless, `$sync` |
| `solve_poisson_potential` | ASYNC (`$handle`) above `2^20` unknowns | `ERR_..._GRID_TOO_SMALL`, `ERR_..._INVALID_PARAMETER`, `ERR_..._CANCELLED` | `nx*ny*8 B` result in `$tier2_dram`; multigrid scratch `$tier2_dram` | pure |
| `MaxwellFdtdSolver::step_yee_curl_eh` | COMPUTE for `< 2^20` cells, else ASYNC | `ERR_..._NON_FINITE_FIELD`, `ERR_..._PML_REFLECTION_DIVERGENCE`, `ERR_..._CFL_COURANT_VIOLATION` | owns the Yee arrays (`$tier1_vram`/`$tier2_dram`) | `&mut self`; one stepping routine per solver |
| `WaveguideModeSolver` (analytic) | COMPUTE | `ERR_..._EVANESCENT_CUTOFF_MODE`, `ERR_..._INVALID_MODE_INDEX` | none | stateless |
| `WaveguideModeSolver` FDFD / `phased_array_factor` over a grid | ASYNC above `2^22` evaluations | `ERR_..._CANCELLED` | `O(N)` | pure |
| `MagnetohydrodynamicsEngine`, `PlasmaDispersionSolver` | COMPUTE | `ERR_..._SUPERLUMINAL_BETA_ERROR`, `ERR_..._INVALID_PARAMETER` | none | stateless |
| `cascade_s_parameters` | COMPUTE | `ERR_..._DIM_MISMATCH` | `O(n)` | pure |

## 6.4 Verified reference values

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

## 6.5 Additional tests and benchmarks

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

## 6.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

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

## 6.7 Not provided (conscious omissions)

| Upstream feature | Reason |
| :--- | :--- |
| Finite-element and method-of-moments full-wave solvers (HFSS, FEKO) | no mesh generator in scope; `$std::advmath` PDE FEM may be combined by the user |
| QED / quantised-field effects (vacuum polarisation) | in `$std::science::quantum` |
| Lattice/dispersive-material models beyond Debye/Drude/Lorentz auxiliary-differential-equation coefficients | extension point `DispersiveMaterial` (documented in `std-science-optics-library.md`) |
