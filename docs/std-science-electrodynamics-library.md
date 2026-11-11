# SCIENCE PACKAGE MEMBER: ELECTRODYNAMICS, MAXWELL EQUATIONS & WAVEGUIDES ($std::science::electrodynamics)

- **NOTE**: Member #3 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::electrodynamics`, utilizing vector calculus operators from [`$std::advmath::fields`](std-advmath-geometry-fields-library.md).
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

$export: { PointCharge, Electrostatics, MagnetostaticsAndInduction, MaxwellFdtdSolver };
```

