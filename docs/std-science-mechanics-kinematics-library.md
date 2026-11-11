# SCIENCE PACKAGE MEMBER: KINEMATICS, DYNAMICS, ROTATIONAL MECHANICS & LAGRANGIAN ($std::science::kinematics, rotational, lagrangian)

- **NOTE**: Member #2 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::kinematics`, `$std::science::rotational`, and `$std::science::lagrangian`, using vector/matrix solvers in [`$std::linalg`](std-matrix-tensor-library.md) and adaptive/symplectic ODEs in [`$std::advmath::diff_eq`](std-advmath-diffeq-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. LINEAR, PROJECTILE, ORBITAL, FLUID & RELATIVISTIC KINEMATICS (`$std::science::kinematics`)

| Physical Quantity | Mathematical Definition / Formula | API Coverage |
| :--- | :--- | :--- |
| **Distance vs. Displacement** | Path integral $s = \int \|\mathbf{v}(t)\|dt$ vs vector $\Delta\mathbf{r} = \mathbf{r}(t_1)-\mathbf{r}(t_0)$ | `path_distance`, `displacement` |
| **Speed vs. Velocity** | Scalar $\|\dot{\mathbf{r}}\|$ vs vector $\mathbf{v} = \frac{d\mathbf{r}}{dt}$ | `average_speed`, `velocity_vec` |
| **Acceleration ($a$), Jerk ($j$), Snap ($s$)** | $\mathbf{a}=\dot{\mathbf{v}}$, **Jerk** $\mathbf{j}=\ddot{\mathbf{v}}$, Snap $\mathbf{s}=\mathbf{r}^{(4)}$, Crackle, Pop | `kinematic_derivatives_chain` (4th-order `SUJAT` & 7-segment S-curve jerk profile!) |
| **1D Constant Acceleration (`SUVAT`)** | $v = u + at$, $s = ut + \frac{1}{2}at^2$, $v^2 = u^2 + 2as$ | `suvat_solve` (solves any 2 unknowns from 3 knowns!) |
| **Force, Impulse & Linear Momentum** | $\mathbf{F} = \frac{d\mathbf{p}}{dt}$, $\mathbf{p} = m\mathbf{v}$, Impulse $\mathbf{J} = \int \mathbf{F}dt = \Delta\mathbf{p}$, Tsiolkovsky Rocket $\Delta v = v_e \ln\frac{m_0}{m_f}$ | `lorentz_or_newton_force`, `impulse_momentum`, `rocket_delta_v`, `collision_1d_3d` (restitution $e$) |
| **Work, Power & Mechanical Energies** | Work $W = \int \mathbf{F}\cdot d\mathbf{r}$, Power $P=\mathbf{F}\cdot\mathbf{v}$, **Kinetic** $K=\frac{1}{2}mv^2$, **Gravitational Pot.** $mgh$ & $-Gm_1m_2/r$, **Elastic Pot.** $\frac{1}{2}kx^2$ | `kinetic_energy`, `potential_energy_gravity`, `potential_energy_spring`, `total_mechanical_energy` |
| **Oscillations, Gravitation & Relativity** | Damped/driven oscillator, **Kepler** ($a, e, i, \Omega, \omega, \nu \leftrightarrow \mathbf{r},\mathbf{v}$), Bernoulli/Navier–Stokes, **Lorentz $\gamma$ & Relativistic Energy $E^2=(pc)^2+(mc^2)^2$** | `kepler_state_convert`, `lorentz_factor`, `relativistic_energy_momentum` |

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
    $mtd: "suvat_solve"($opt[float64] s, $opt[float64] u, $opt[float64] v, $opt[float64] a, $opt[float64] t) -> SuvatResult;
    $mtd: "path_distance_and_displacement"(Fn[Arr[float64:3](float64)] r_t, float64 t0, float64 t1) -> (float64 distance, Arr[float64:3] disp);
    $mtd: "scurve_jerk_limited_profile"(float64 dist, float64 v_max, float64 a_max, float64 j_max, float64 t) -> KinematicState3D;
    $mtd: "projectile_trajectory"(float64 v0, float64 angle_rad, float64 g <- 9.80665, float64 drag_k <- 0.0) -> ($arr[float64] t, $arr[Arr[float64:2]] xy, float64 max_range, float64 apex_h);
    $mtd: "collision_elastic_inelastic"(float64 m1, Arr[float64:3] v1, float64 m2, Arr[float64:3] v2, Arr[float64:3] normal_n, float64 restitution_e <- 1.0) -> (Arr[float64:3] v1_out, Arr[float64:3] v2_out, float64 ke_loss);
    $mtd: "kinetic_energy"(float64 mass_kg, Arr[float64:3] v) -> float64;
    $mtd: "potential_energy_universal_grav"(float64 m1, float64 m2, float64 r_sep) -> float64;
    $mtd: "lorentz_factor"(float64 speed_v) -> float64;
    $mtd: "relativistic_kinematics"(float64 rest_mass_kg, Arr[float64:3] v) -> (float64 total_E_J, float64 kinetic_E_J, Arr[float64:3] mom_p);
}
```

---

# 2. ROTATIONAL MECHANICS, RIGID BODIES & ANALYTICAL MECHANICS (`$std::science::rotational`, `lagrangian`)

- **Rotational Kinematics & Dynamics**: **Angular displacement** ($\Delta\theta$, Axis-Angle, $SO(3)$ Quaternion), **Angular velocity** $\boldsymbol{\omega}$ ($\mathbf{v}_{\text{tang}} = \boldsymbol{\omega}\times\mathbf{r}$), **Angular acceleration** $\boldsymbol{\alpha} = \dot{\boldsymbol{\omega}}$, Centripetal ($\boldsymbol{\omega}\times(\boldsymbol{\omega}\times\mathbf{r})$) & **Coriolis** ($2\boldsymbol{\omega}\times\mathbf{v}_{\text{rel}}$) accelerations.
- **Inertia Tensor, Torque, Euler Equations & Angular Momentum**: Complete $3\times 3$ **Moment of Inertia Tensor** $I_{ij}$ + Parallel Axis (`steiner_parallel_axis`) + Principal Axes via [`eigh`](std-linalg-decompositions-solvers-library.md), **Torque** $\boldsymbol{\tau} = \mathbf{r}\times\mathbf{F}$, **Euler Rigid-Body Equations** $I\dot{\boldsymbol{\omega}} + \boldsymbol{\omega}\times(I\boldsymbol{\omega}) = \boldsymbol{\tau}_{\text{body}}$, **Angular Momentum** $\mathbf{L} = I\boldsymbol{\omega}$, **Rotational Kinetic Energy** $\frac{1}{2}\boldsymbol{\omega}^T I\boldsymbol{\omega}$, Rolling Without Slipping, Gyroscopic Precession $\Omega_p = \tau / (I_s \omega_s)$.
- **Lagrangian & Hamiltonian Analytical Mechanics**: Numeric/Auto-Diff **Euler–Lagrange** solver $\frac{d}{dt}\frac{\partial L}{\partial \dot{q}_i} - \frac{\partial L}{\partial q_i} = Q_i$ and Symplectic **Hamiltonian** integrator ($\dot{q} = \partial H/\partial p$, $\dot{p} = -\partial H/\partial q$, Poisson brackets $\{f, g\}$).

```vetra
$cls: "RotationalMechanics" {
    $mtd: "inertia_parallel_axis"(&Mat[float64] I_cm_3x3, float64 mass_kg, Arr[float64:3] offset_d) -> Mat[float64];
    $mtd: "principal_moments_and_axes"(&Mat[float64] I_3x3) -> (Vec[float64] I_principal, Mat[float64] R_principal);
    $mtd: "inertia_solid_cylinder"(float64 mass_kg, float64 radius_m, float64 len_m) -> Mat[float64];
    $mtd: "inertia_solid_sphere"(float64 mass_kg, float64 radius_m) -> Mat[float64];
    $mtd: "torque"(Arr[float64:3] arm_r, Arr[float64:3] force_F) -> Arr[float64:3];
    $mtd: "angular_momentum_rigid"(&Mat[float64] I_3x3, Arr[float64:3] omega) -> Arr[float64:3];
    $mtd: "rotational_kinetic_energy"(&Mat[float64] I_3x3, Arr[float64:3] omega) -> float64;
    $mtd: "coriolis_and_centripetal"(Arr[float64:3] frame_omega, Arr[float64:3] rel_r, Arr[float64:3] rel_v) -> (Arr[float64:3] a_coriolis, Arr[float64:3] a_centripetal);
    $mtd: "euler_rigid_angular_accel"(&Mat[float64] I_body, Vec[float64] omega, Vec[float64] torque_ext) -> Vec[float64];
}

$cls: "AnalyticalMechanics" {
    $mtd: "euler_lagrange_solve"(Fn[float64(&$arr[float64], &$arr[float64], float64)] lagrangian_L, &$arr[float64] q0, &$arr[float64] qdot0, Arr[float64:2] t_span) -> OdeResult;
    $mtd: "hamiltonian_symplectic_solve"(Fn[float64(&$arr[float64], &$arr[float64])] H_qp, &$arr[float64] q0, &$arr[float64] p0, Arr[float64:2] t_span, float64 dt) -> OdeResult;
    $mtd: "poisson_bracket"(Fn[float64(&$arr[float64], &$arr[float64])] f_qp, Fn[float64(&$arr[float64], &$arr[float64])] g_qp, &$arr[float64] q, &$arr[float64] p) -> float64;
}

$export: { SuvatResult, KinematicState3D, KinematicsEngine, RotationalMechanics, AnalyticalMechanics };
```

