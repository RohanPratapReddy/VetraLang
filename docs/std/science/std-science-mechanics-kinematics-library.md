# SCIENCE PACKAGE MEMBER: KINEMATICS, DYNAMICS, ROTATIONAL MECHANICS & LAGRANGIAN ($std::science::kinematics, rotational, lagrangian)

- **NOTE**: Member #2 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::kinematics`, `$std::science::rotational`, and `$std::science::lagrangian`, using vector/matrix solvers in [`$std::linalg`](../math/std-matrix-tensor-library.md) and adaptive/symplectic ODEs in [`$std::advmath::diff_eq`](../math/std-advmath-diffeq-library.md).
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
- **Inertia Tensor, Torque, Euler Equations & Angular Momentum**: Complete $3\times 3$ **Moment of Inertia Tensor** $I_{ij}$ + Parallel Axis (`steiner_parallel_axis`) + Principal Axes via [`eigh`](../math/std-linalg-decompositions-solvers-library.md), **Torque** $\boldsymbol{\tau} = \mathbf{r}\times\mathbf{F}$, **Euler Rigid-Body Equations** $I\dot{\boldsymbol{\omega}} + \boldsymbol{\omega}\times(I\boldsymbol{\omega}) = \boldsymbol{\tau}_{\text{body}}$, **Angular Momentum** $\mathbf{L} = I\boldsymbol{\omega}$, **Rotational Kinetic Energy** $\frac{1}{2}\boldsymbol{\omega}^T I\boldsymbol{\omega}$, Rolling Without Slipping, Gyroscopic Precession $\Omega_p = \tau / (I_s \omega_s)$.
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

$export: {
    SuvatResult, KinematicState3D, KinematicsEngine, RotationalMechanics,
    AnalyticalMechanics, SymplecticIntegratorType, ContinuumElasticityTensor, NavierStokesSimConfig,
    AerodynamicPolar, FractureMechanicsSpec, MechanicsError, $state_mech_system_uninitialized,
    $state_mech_kinematics_assembled, $state_mech_symplectic_verlet_step, $state_mech_constraint_projection, $state_mech_contact_impulse_resolve,
    $state_mech_energy_conserved_steady, $state_mech_singular_mass_fault, MultibodyDynamicsStateMachine, step_symplectic_multibody_pipeline
};
```

---

# 3. CONTINUUM ELASTICITY, FRACTURE MECHANICS & COMPRESSIBLE AERODYNAMICS (`$std::science::mechanics::continuum`)

## 1. Cauchy Stress, 3D Mohr's Circle, Von Mises Yield & Compressible Gas Dynamics
- **3D Continuum Elasticity & Plasticity (`ContinuumElasticityTensor`)**: $3\times 3$ symmetric Cauchy stress tensor $\boldsymbol{\sigma}$, Green–Lagrange finite strain $\mathbf{E} = \frac{1}{2}(\mathbf{F}^T\mathbf{F} - \mathbf{I})$, Voigt $6\times 6$ anisotropic stiffness matrix $\mathbf{C}$, principal stresses $(\sigma_1 \ge \sigma_2 \ge \sigma_3)$, **Von Mises equivalent stress** $\sigma_v = \sqrt{\frac{3}{2} \mathbf{s}:\mathbf{s}}$, Tresca maximum shear, and Linear Elastic Fracture Mechanics (`LEFM` stress intensity factor $K_{\text{IC}} = Y \sigma \sqrt{\pi a}$, Paris fatigue crack growth $da/dN = C (\Delta K)^m$).
- **Compressible Isentropic Flow, Normal/Oblique Shocks & Prandtl–Meyer Expansion**: Mach number $M$, stagnation pressure/temperature ratios ($P_0/P, T_0/T$), **Rankine–Hugoniot normal shock jump relations**, $\theta\text{–}\beta\text{–}M$ oblique shock equation, and Kutta–Joukowski airfoil circulation lift $L' = \rho_\infty V_\infty \Gamma$.
- **Symplectic Hamiltonian & Multibody Constraint Integrators**: Störmer–Verlet, Ruth–Forest 4th-order symplectic, and Gauss–Legendre implicit Runge–Kutta preserving phase-space volume and bounding long-term Hamiltonian energy drift!

```vetra
$enum: SymplecticIntegratorType { VelocityVerlet2, ForestRuth4, Yoshida6, ImplicitMidpointSymplectic }
@error_band("E12480..E12499")
$enum: MechanicsError           { SingularInertiaMatrix,SubsonicShockDetachment, VonMisesPlasticCollapse, ConstraintJacobianRankDeficient }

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
    $mtd: "analyze_cauchy_stress_3d"(&Mat[float64] sigma_3x3, float64 yield_strength_Pa) -> ContinuumStressState;
    $mtd: "isotropic_lamé_moduli"(float64 youngs_E_Pa, float64 poisson_nu) -> (float64 shear_G_Pa, float64 bulk_K_Pa, float64 lame_lambda_Pa);
    $mtd: "fracture_stress_intensity_KI"(float64 applied_sigma_Pa, float64 crack_half_len_a_m, float64 geom_factor_Y <- 1.0) -> float64;
    $mtd: "normal_shock_jump"(float64 mach_M1, float64 gamma <- 1.4) -> Result[NormalShockRelations, MechanicsError];
    $mtd: "isentropic_flow_ratios"(float64 mach_M, float64 gamma <- 1.4) -> (float64 T0_T, float64 P0_P, float64 rho0_rho, float64 area_A_Astar);
    $mtd: "symplectic_verlet_step"(&$arr[Arr[float64:3]] pos, &$arr[Arr[float64:3]] vel, Fn[$arr[Arr[float64:3]](&$arr[Arr[float64:3]])] accel_fn, float64 dt_s) -> ($arr[Arr[float64:3]] next_pos, $arr[Arr[float64:3]] next_vel);
}
```

---

# 4. SYMPLECTIC MULTIBODY PIPELINE & FORMAL `$stmac` SPECIFICATION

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

$stmac: MultibodyDynamicsStateMachine {
    $states: {
        $state_mech_system_uninitialized,
        $state_mech_kinematics_assembled,
        $state_mech_symplectic_verlet_step,
        $state_mech_constraint_projection,
        $state_mech_contact_impulse_resolve,
        $state_mech_energy_conserved_steady,
        $state_mech_singular_mass_fault
    };
    $initial: $state_mech_system_uninitialized;
    $terminal: { $state_mech_energy_conserved_steady, $state_mech_singular_mass_fault };

    $trans: $state_mech_system_uninitialized -> $state_mech_kinematics_assembled : "assemble_Featherstone_articulated_tree";
    $trans: $state_mech_kinematics_assembled -> $state_mech_singular_mass_fault : "mass_matrix_not_positive_definite";
    $trans: $state_mech_kinematics_assembled -> $state_mech_symplectic_verlet_step : "advance_half_step_momenta";
    $trans: $state_mech_symplectic_verlet_step -> $state_mech_constraint_projection : "project_rattle_holonomic_manifold";
    $trans: $state_mech_constraint_projection -> $state_mech_contact_impulse_resolve : "solve_pgs_complementarity_contacts";
    $trans: $state_mech_contact_impulse_resolve -> $state_mech_symplectic_verlet_step : "continue_time_integration";
    $trans: $state_mech_contact_impulse_resolve -> $state_mech_energy_conserved_steady : "horizon_completed_within_energy_bound";
}

$@Hod: "vmem_tier"($tier0_cache)
$fn: "step_symplectic_multibody_pipeline"(u32 num_bodies, float64 dt_s) -> Result[float64, MechanicsError] {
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

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    KinematicsEngine, ContinuumAndCompressibleSolver, NormalShockRelations
} $from "$std::science::mechanics";

$fn: "entry_mechanics_demo"() -> i32 {
    # 1. Hohmann transfer from Low Earth Orbit (r1 = 6678 km) to Geostationary Orbit (r2 = 42164 km)
    (float64 dv1, float64 dv2, float64 t_trans) <- KinematicsEngine::hohmann_transfer_delta_v(6.678e6, 4.2164e7, 3.986004418e14);

    # 2. Supersonic Mach 2.5 Normal Shock relations in air (gamma = 1.4)
    NormalShockRelations shock <- ContinuumAndCompressibleSolver::normal_shock_jump(2.5, 1.4).unwrap();
    $ret 0;
}
```

---

# 6. COMPLETE API REFERENCE ADDENDUM — MISSING STRUCTS, ORBITAL/ROCKET APIS, EDGE CASES & BENCHMARKS

## 1. Missing Structs & Orbital / Rocket Methods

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

# Orbital & Rocketry helpers on KinematicsEngine
$fn:"hohmann_transfer_delta_v"(float64 r1_m, float64 r2_m, float64 mu_gm) -> (float64 dv1, float64 dv2, float64 t_transfer_s);
$fn:"rocket_delta_v"(float64 ve_m_s, float64 m0_kg, float64 mf_kg) -> Result[float64, MechanicsError];
```

## 2. Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `MechanicsError` | Notes |
| :--- | :--- | :--- |
| `normal_shock_jump(M1 < 1.0)` | `Err(MechanicsError::SubsonicShockDetachment)` | Normal shocks require supersonic upstream `M1 >= 1.0` |
| `lorentz_factor(v >= C_LIGHT)` | Returns `+Inf` (for `v == c`) or `NaN` (superluminal) | Physical domain is `0 <= v < C_LIGHT` |
| `euler_rigid_angular_accel` with non-SPD `I_body` | `MechanicsError::SingularInertiaMatrix` | Inertia tensor must be symmetric positive-definite |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MechanicsError` -> `@error_band("E12480..E12499")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-Safety & Ownership**: `KinematicsEngine`, `RotationalMechanics`, and `ContinuumAndCompressibleSolver` are stateless & `$sync`-safe; symplectic integration buffers live in `$vmem.$tier0_cache`.

```vetra
$test: "science_mechanics_suvat_and_shock_smoke" {
    $var: SuvatResult s <- KinematicsEngine::suvat_solve(None, Some(0.0), None, Some(2.0), Some(5.0));
    assert_true(abs(s.v_final - 10.0) < 1e-12);
    assert_true(abs(s.s_disp - 25.0) < 1e-12);
    assert_true(ContinuumAndCompressibleSolver::normal_shock_jump(0.8, 1.4).is_err());
}
```

