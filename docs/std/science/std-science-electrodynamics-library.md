# SCIENCE PACKAGE MEMBER: ELECTRODYNAMICS, MAXWELL EQUATIONS & WAVEGUIDES ($std::science::electrodynamics)

- **NOTE**: Member #3 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::electrodynamics`, utilizing vector calculus operators from [`$std::advmath::fields`](../math/std-advmath-geometry-fields-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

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
    $mtd: "tline_reflection_vswr"(cmplx-float64 Z_load, cmplx-float64 Z0) -> (cmplx-float64 gamma, float64 vswr, float64 return_loss_db);
    $mtd: "waveguide_cutoff_hz"(u32 m, u32 n, float64 broad_a_m, float64 height_b_m, float64 eps_r <- 1.0) -> float64;
    $mtd: "em_tensor_boost"(&Mat[float64] F_munu_4x4, Arr[float64:3] beta_v_over_c) -> Mat[float64];
}

$export: {
    PointCharge, Electrostatics, MagnetostaticsAndInduction, MaxwellFdtdSolver,
    MaxwellFieldTensor, MultipoleExpansion, WaveguideModeSolver, AntennaPattern,
    RelativisticFourVector, LorentzBoostMatrix, PlasmaDispersionSolver, MagnetohydrodynamicsEngine,
    ElectrodynamicsError, FdtdYeeGridConfig, $state_em_grid_uninitialized, $state_em_boundary_configured,
    $state_em_e_field_stepping, $state_em_h_field_stepping, $state_em_pml_absorbing, $state_em_poynting_converged,
    $state_em_cfl_instability_fault, ElectrodynamicsFdtdStateMachine, run_fdtd_maxwell_pipeline
};
```

---

# 2. MULTIPOLE EXPANSIONS, WAVEGUIDES, ANTENNAS & PLASMA MHD (`$std::science::electrodynamics::waveguides`)

## 1. Spherical Multipoles, Rectangular/Cylindrical Waveguides & Phased-Array Antennas
- **Spherical Harmonic Multipole Expansion**: Electric and magnetic multipole moments ($q_{lm}, m_{lm}$), vector spherical harmonics ($\mathbf{X}_{lm}$), near-field to far-field (`NF2FF`) Chu–Stratton radiation transformations, and Radar Cross Section (`RCS` $\sigma_{\text{RCS}}$) bistatic/monostatic solvers.
- **Guided Waves & Cavities (`WaveguideModeSolver`)**: Exact analytical and finite-difference frequency-domain (`FDFD`) mode solvers for $\text{TE}_{mn}$, $\text{TM}_{mn}$, and hybrid $\text{HE}/\text{EH}$ modes in rectangular, circular, coaxial, and microstrip transmission lines; cutoff frequency $f_c$, group velocity $v_g$, impedance $Z_0$, and S-parameter scattering matrices ($S_{ij}$, ABCD, T-matrix).
- **Plasma Physics & Magnetohydrodynamics (`MagnetohydrodynamicsEngine`)**: Debye length $\lambda_D$, plasma frequency $\omega_{pe}$, Appleton–Hartree magnetized cold-plasma dispersion relation, Alfvén wave velocity $v_A = B / \sqrt{\mu_0 \rho}$, and ideal/resistive MHD induction equation solvers ($\partial \mathbf{B}/\partial t = \nabla \times (\mathbf{v} \times \mathbf{B}) + \eta \nabla^2 \mathbf{B}$).

```vetra
$enum: WaveguideGeometry { Rectangular, Circular, Coaxial, Microstrip, DielectricSlab }
$enum: PropagationModeType { TE, TM, TEM, HybridHE, HybridEH }
$enum: ElectrodynamicsError { CflCourantViolation, EvanescentCutoffMode, PmlReflectionDivergence, SuperluminalBetaError, SingularGreenKernel }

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

## 1. Multi-Scale Routine & Microprocessor Pipeline Integration
- **3D Yee-Grid FDTD Pipeline (`$pl: serial, SIME`)**: Leapfrog time-stepping alternates electric field updates ($\mathbf{E}^{n+1/2}$) and magnetic field updates ($\mathbf{H}^{n+1}$) across `$tier1_vram` / `$tier2_ram` tile buffers using `$nano_routine` SIMD curl stencils and Convolutional Perfectly Matched Layer (`CPML`) absorbing boundaries.
- **Courant–Friedrichs–Lewy (`CFL`) Guard**: Enforces $c \Delta t \sqrt{\Delta x^{-2} + \Delta y^{-2} + \Delta z^{-2}} \le 1$ before launching field-stepping stages.

```vetra
$struct: FdtdYeeGridConfig {
    Arr[u32:3] grid_dims;
    Arr[float64:3] cell_size_m;
    float64 dt_s;
    u32 cpml_thickness_cells <- 10u;
    float64 courant_number;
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

$stmac: ElectrodynamicsFdtdStateMachine {
    $states: {
        $state_em_grid_uninitialized,
        $state_em_boundary_configured,
        $state_em_e_field_stepping,
        $state_em_h_field_stepping,
        $state_em_pml_absorbing,
        $state_em_poynting_converged,
        $state_em_cfl_instability_fault
    };
    $initial: $state_em_grid_uninitialized;
    $terminal: { $state_em_poynting_converged, $state_em_cfl_instability_fault };

    $trans: $state_em_grid_uninitialized -> $state_em_boundary_configured : "configure_yee_grid_and_cpml";
    $trans: $state_em_boundary_configured -> $state_em_cfl_instability_fault : "courant_cfl_exceeds_unity";
    $trans: $state_em_boundary_configured -> $state_em_e_field_stepping : "begin_leapfrog_e_update";
    $trans: $state_em_e_field_stepping -> $state_em_h_field_stepping : "advance_half_step_magnetic_curl";
    $trans: $state_em_h_field_stepping -> $state_em_pml_absorbing : "attenuate_cpml_boundary_shells";
    $trans: $state_em_pml_absorbing -> $state_em_e_field_stepping : "next_fdtd_time_step";
    $trans: $state_em_pml_absorbing -> $state_em_poynting_converged : "nf2ff_steady_state_reached";
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "run_fdtd_maxwell_pipeline"(&FdtdYeeGridConfig cfg, u32 num_steps) -> Result[float64, ElectrodynamicsError] {
    $if (cfg.courant_number > 1.0) {
        $ret Err(ElectrodynamicsError::CflCourantViolation);
    }
    $pl: (serial, SIME) {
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
$import: {
    ElectrostaticsMagnetostatics, ElectrodynamicsWaves,
    WaveguideModeSolver, MagnetohydrodynamicsEngine
} $from "$std::science::electrodynamics";

$fn: "entry_electrodynamics_demo"() -> i32 {
    # 1. Biot-Savart magnetic field & skin depth in copper at 10 GHz
    float64 skin_cu <- ElectrodynamicsWaves::skin_depth_m(10.0e9, 1.0, 5.96e7);
    Arr[float64:3] S_poynting <- ElectrodynamicsWaves::poynting_vector([0.0, 100.0, 0.0], [0.0, 0.0, 1.0e-4]);

    # 2. X-band WR-90 Rectangular Waveguide TE10 dominant mode at 10 GHz
    WaveguideModeResult te10 <- WaveguideModeSolver::solve_rectangular_mode(0.02286, 0.01016, 1u, 0u, 10.0e9).unwrap();

    # 3. Relativistic Lorentz boost & covariant Maxwell field tensor F_{\mu\nu}
    MaxwellFieldTensor F_munu <- MagnetohydrodynamicsEngine::construct_maxwell_tensor([0.0, 1.0e5, 0.0], [0.0, 0.0, 0.5]);
    $ret 0;
}
```
