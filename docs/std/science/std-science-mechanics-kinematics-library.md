# SCIENCE PACKAGE MEMBER: KINEMATICS, DYNAMICS, ROTATIONAL MECHANICS & LAGRANGIAN ($std::science::kinematics, rotational, lagrangian)

- **NOTE**: Member #2 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::kinematics`, `$std::science::rotational`, `$std::science::lagrangian` and `$std::science::mechanics::continuum`, using vector/matrix solvers in [`$std::linalg`](../math/std-matrix-tensor-library.md) and adaptive/symplectic ODEs in [`$std::advmath::diff_eq`](../math/std-advmath-diffeq-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: all closed-form functions and single-step integrators are pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE). Multi-step solvers (`euler_lagrange_solve`, `hamiltonian_symplectic_solve`, `MultibodyWorld::run`, `lambert_solve` batches) expose `*_async` twins returning `$handle[Result[T, MechanicsError]]` that yield to the `$tc` every 256 steps. The library takes no SYNC-GATE.
- **NOTE (units/frames)**: SI units; angles in radians; right-handed frames; quaternions are Hamilton convention `(w, x, y, z)`, unit-norm; matrices row-major.

## Table of Contents

1. Linear, Projectile, Orbital, Fluid & Relativistic Kinematics
2. Rotational Mechanics, Rigid Bodies & Analytical Mechanics
3. Continuum Elasticity, Fracture Mechanics & Compressible Aerodynamics
4. Symplectic Multibody Pipeline & Formal `$stmac` Specification
5. End-to-End Worked Example
6. Orbital Mechanics Extensions, Rocket Methods & Remaining Structs
7. Rigid-Body Dynamics Algorithms: RNEA, CRBA, ABA, Quaternions (new)
8. Structures & Aerodynamics Extensions (new)
9. Error Model, Execution Classes, Edge Cases, Thread-Safety & Testing, `$export`
10. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 1. LINEAR, PROJECTILE, ORBITAL, FLUID & RELATIVISTIC KINEMATICS (`$std::science::kinematics`)

| Physical Quantity | Mathematical Definition / Formula | API Coverage |
| :--- | :--- | :--- |
| **Distance vs. Displacement** | Path integral $s = \int \|\mathbf{v}(t)\|dt$ vs vector $\Delta\mathbf{r} = \mathbf{r}(t_1)-\mathbf{r}(t_0)$ | `path_distance`, `displacement` |
| **Speed vs. Velocity** | Scalar $\|\dot{\mathbf{r}}\|$ vs vector $\mathbf{v} = \frac{d\mathbf{r}}{dt}$ | `average_speed`, `velocity_vec` |
| **Acceleration ($a$), Jerk ($j$), Snap ($s$)** | $\mathbf{a}=\dot{\mathbf{v}}$, **Jerk** $\mathbf{j}=\ddot{\mathbf{v}}$, Snap $\mathbf{s}=\mathbf{r}^{(4)}$, Crackle, Pop | `kinematic_derivatives_chain` (4th-order `SUVAT-extended` & 7-segment S-curve jerk profile) |
| **1D Constant Acceleration (`SUVAT`)** | $v = u + at$, $s = ut + \frac{1}{2}at^2$, $v^2 = u^2 + 2as$ | `suvat_solve` (solves any 2 unknowns from 3 knowns) |
| **Force, Impulse & Linear Momentum** | $\mathbf{F} = \frac{d\mathbf{p}}{dt}$, $\mathbf{p} = m\mathbf{v}$, Impulse $\mathbf{J} = \int \mathbf{F}dt = \Delta\mathbf{p}$, Tsiolkovsky Rocket $\Delta v = v_e \ln\frac{m_0}{m_f}$ | `lorentz_or_newton_force`, `impulse_momentum`, `rocket_delta_v`, `collision_1d_3d` (restitution $e$) |
| **Work, Power & Mechanical Energies** | Work $W = \int \mathbf{F}\cdot d\mathbf{r}$, Power $P=\mathbf{F}\cdot\mathbf{v}$, **Kinetic** $K=\frac{1}{2}mv^2$, **Gravitational Pot.** $mgh$ & $-Gm_1m_2/r$, **Elastic Pot.** $\frac{1}{2}kx^2$ | `kinetic_energy`, `potential_energy_gravity`, `potential_energy_spring`, `total_mechanical_energy` |
| **Oscillations, Gravitation & Relativity** | Damped/driven oscillator, **Kepler** ($a, e, i, \Omega, \omega, \nu \leftrightarrow \mathbf{r},\mathbf{v}$), Bernoulli/Navier–Stokes, **Lorentz $\gamma$ & Relativistic Energy $E^2=(pc)^2+(mc^2)^2$** | `kepler_state_convert`, `lorentz_factor`, `relativistic_energy_momentum` |

## 1.1 Solving SUVAT: determination rules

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

## 1.2 Projectile motion with drag, and the 3D elastic/inelastic collision law

- **No drag** (`drag_k == 0`): $R=v_0^2\sin2\theta/g$, apex $H=v_0^2\sin^2\theta/2g$, flight time $2v_0\sin\theta/g$ (closed form, `COMPUTE` $O(1)$ apart from sampling the arrays).
- **Quadratic drag** $\mathbf a=-g\hat z-k\,\|\mathbf v\|\mathbf v$ ($k$ in 1/m): integrated with RK4, step `dt = min(T/512, 0.01 s)`, event-terminated at $z=0$ with cubic Hermite refinement of the landing instant; `max_range` and `apex_h` come from the refined event data. Maximum range for $k>0$ occurs at $\theta<45^\circ$.
- **Collision** along unit normal $\hat n$: relative normal speed $u_n=(\mathbf v_1-\mathbf v_2)\cdot\hat n$ (approach if $u_n>0$); impulse magnitude $J=-(1+e)\,u_n\,m_1m_2/(m_1+m_2)$ applied as $\mathbf v_1'=\mathbf v_1+(J/m_1)\hat n$, $\mathbf v_2'=\mathbf v_2-(J/m_2)\hat n$; tangential components unchanged (frictionless). `ke_loss` $=\tfrac12\frac{m_1m_2}{m_1+m_2}(1-e^2)u_n^2\ge0$. Bodies already separating ($u_n\le0$) return the inputs unchanged and `ke_loss = 0`. `e` outside `[0,1]` -> `ERR_MECH_INVALID_PARAMETER`.
- Relativistic: $\gamma=(1-v^2/c^2)^{-1/2}$ computed as `1/sqrt(fma(-v/c, v/c, 1))`, and for $v/c<10^{-4}$ the series $1+\tfrac12\beta^2+\tfrac38\beta^4$ to avoid cancellation; kinetic energy $K=(\gamma-1)mc^2$ computed with `expm1`-style form $K=mc^2\,\beta^2/(\sqrt{1-\beta^2}\,(1+\sqrt{1-\beta^2}))$, accurate at small $\beta$.

---

# 2. ROTATIONAL MECHANICS, RIGID BODIES & ANALYTICAL MECHANICS (`$std::science::rotational`, `lagrangian`)

- **Rotational Kinematics & Dynamics**: **Angular displacement** ($\Delta\theta$, Axis-Angle, $SO(3)$ Quaternion), **Angular velocity** $\boldsymbol{\omega}$ ($\mathbf{v}_{\text{tang}} = \boldsymbol{\omega}\times\mathbf{r}$), **Angular acceleration** $\boldsymbol{\alpha} = \dot{\boldsymbol{\omega}}$, Centripetal ($\boldsymbol{\omega}\times(\boldsymbol{\omega}\times\mathbf{r})$) & **Coriolis** ($2\boldsymbol{\omega}\times\mathbf{v}_{\text{rel}}$) accelerations.
- **Inertia Tensor, Torque, Euler Equations & Angular Momentum**: Complete $3\times 3$ **Moment of Inertia Tensor** $I_{ij}$ + Parallel Axis (`steiner_parallel_axis`) + Principal Axes via [`eigh`](../math/std-linalg-decompositions-solvers-library.md), **Torque** $\boldsymbol{\tau} = \mathbf{r}\times\mathbf{F}$, **Euler Rigid-Body Equations** $I\dot{\boldsymbol{\omega}} + \boldsymbol{\omega}\times(I\boldsymbol{\omega}) = \boldsymbol{\tau}_{\text{body}}$, **Angular Momentum** $\mathbf{L} = I\boldsymbol{\omega}$, **Rotational Kinetic Energy** $\frac{1}{2}\boldsymbol{\omega}^T I\boldsymbol{\omega}$, Rolling Without Slipping, Gyroscopic Precession $\Omega_p = \tau / (I_s \omega_s)$.
- **Lagrangian & Hamiltonian Analytical Mechanics**: Numeric/Auto-Diff **Euler–Lagrange** solver $\frac{d}{dt}\frac{\partial L}{\partial \dot{q}_i} - \frac{\partial L}{\partial q_i} = Q_i$ and Symplectic **Hamiltonian** integrator ($\dot{q} = \partial H/\partial p$, $\dot{p} = -\partial H/\partial q$, Poisson brackets $\{f, g\}$).

## 2.1 Standard inertia tensors about the centre of mass (provided constructors)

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

## 2.2 Rigid-body free motion and attitude integration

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

The Euler–Lagrange solver obtains $\partial L/\partial\dot q$, $\partial L/\partial q$ by WUBE reverse-mode autograd on the user closure (no finite-difference), forms the generalised mass matrix $M_{ij}=\partial^2L/\partial\dot q_i\partial\dot q_j$ by forward-over-reverse, and solves $M\ddot q=\ldots$ with Cholesky (non-SPD $M$ -> `ERR_MECH_SINGULAR_INERTIA`). `poisson_bracket` is $\sum_i(\partial_{q_i}f\,\partial_{p_i}g-\partial_{p_i}f\,\partial_{q_i}g)$, also by autograd.

### 2.3 Worked example: double pendulum via Euler-Lagrange and energy-drift check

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

# 3. CONTINUUM ELASTICITY, FRACTURE MECHANICS & COMPRESSIBLE AERODYNAMICS (`$std::science::mechanics::continuum`)

## 3.1 Cauchy Stress, 3D Mohr's Circle, Von Mises Yield & Compressible Gas Dynamics
- **3D Continuum Elasticity & Plasticity (`ContinuumElasticityTensor`)**: $3\times 3$ symmetric Cauchy stress tensor $\boldsymbol{\sigma}$, Green–Lagrange finite strain $\mathbf{E} = \frac{1}{2}(\mathbf{F}^T\mathbf{F} - \mathbf{I})$, Voigt $6\times 6$ anisotropic stiffness matrix $\mathbf{C}$, principal stresses $(\sigma_1 \ge \sigma_2 \ge \sigma_3)$, **Von Mises equivalent stress** $\sigma_v = \sqrt{\frac{3}{2} \mathbf{s}:\mathbf{s}}$, Tresca maximum shear, and Linear Elastic Fracture Mechanics (`LEFM` stress intensity factor $K_{\text{IC}} = Y \sigma \sqrt{\pi a}$, Paris fatigue crack growth $da/dN = C (\Delta K)^m$).
- **Compressible Isentropic Flow, Normal/Oblique Shocks & Prandtl–Meyer Expansion**: Mach number $M$, stagnation pressure/temperature ratios ($P_0/P, T_0/T$), **Rankine–Hugoniot normal shock jump relations**, $\theta\text{–}\beta\text{–}M$ oblique shock equation, and Kutta–Joukowski airfoil circulation lift $L' = \rho_\infty V_\infty \Gamma$.
- **Symplectic Hamiltonian & Multibody Constraint Integrators**: Störmer–Verlet, Ruth–Forest 4th-order symplectic, and Gauss–Legendre implicit Runge–Kutta preserving phase-space volume and bounding long-term Hamiltonian energy drift.

## 3.2 Closed forms implemented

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

## 3.3 Symplectic integrators

| Method | Order | Stages | Notes |
| :--- | :--- | :--- | :--- |
| `VelocityVerlet2` (Störmer–Verlet, kick-drift-kick) | 2 | 1 force eval/step | time-reversible; bounded energy error $O(\Delta t^2)$ with no secular drift for analytic Hamiltonians |
| `ForestRuth4` | 4 | 3 force evals, coefficients $\theta=1/(2-2^{1/3})$ | negative sub-step `1-2theta` |
| `Yoshida6` | 6 | 7 force evals (Yoshida 1990 triple-jump composition, solution A) | |
| `ImplicitMidpointSymplectic` | 2 (symplectic, any $H$ incl. non-separable) | fixed-point/Newton solve per step | for non-separable Hamiltonians |

Step sizes: adaptive step-size control destroys symplecticity unless reversible; the solvers use *fixed* `dt` and expose `dt_suggest = 2*pi/(20*omega_max)` as guidance. The result struct records `hamiltonian_drift_rel`.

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

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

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

# 6. ORBITAL MECHANICS EXTENSIONS, ROCKET METHODS & REMAINING STRUCTS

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

# 7. RIGID-BODY DYNAMICS ALGORITHMS: RNEA, CRBA, ABA, QUATERNIONS (new; upstream: Pinocchio, RBDL, Drake, MuJoCo, Bullet, ODE, Featherstone)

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
    $mtd: "inverse_dynamics_rnea"(&ArticulatedTree self, &$arr[float64] q, &$arr[float64] qd, &$arr[float64] qdd, Arr[float64:3] gravity <- [0.0, 0.0, -9.80665]) -> Result[$arr[float64], MechanicsError];
    $mtd: "mass_matrix_crba"(&ArticulatedTree self, &$arr[float64] q) -> Result[Mat[float64], MechanicsError];
    $mtd: "forward_dynamics_aba"(&ArticulatedTree self, &$arr[float64] q, &$arr[float64] qd, &$arr[float64] tau, Arr[float64:3] gravity <- [0.0, 0.0, -9.80665]) -> Result[$arr[float64], MechanicsError];
    $mtd: "frame_jacobian"(&ArticulatedTree self, &$arr[float64] q, u32 joint_index) -> Result[Mat[float64], MechanicsError];
    $mtd: "total_energy"(&ArticulatedTree self, &$arr[float64] q, &$arr[float64] qd) -> float64;
}

$cls: "MultibodyWorld" {
    $mtd: "step"(&ArticulatedTree tree, &$arr[float64] q, &$arr[float64] qd, &$arr[float64] tau, float64 dt_s, SymplecticIntegratorType method <- SymplecticIntegratorType::VelocityVerlet2) -> Result[$void, MechanicsError];
    $mtd: "run_async"(&ArticulatedTree tree, &$arr[float64] q0, &$arr[float64] qd0, float64 horizon_s, float64 dt_s) -> $handle[Result[$arr[$arr[float64]], MechanicsError]];
}
```

Worked example: a 2-link planar arm; RNEA and CRBA must agree: `rnea(q, 0, qdd) - rnea(q, 0, 0) == M(q) * qdd` to relative 1e-12, which is the standard consistency test (Section 9.5).

---

# 8. STRUCTURES & AERODYNAMICS EXTENSIONS (new)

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

# 9. ERROR MODEL, EXECUTION CLASSES, EDGE CASES, THREAD-SAFETY & TESTING, `$export`

## 9.1 Error model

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

## 9.2 Execution classes

| API group | Class | Complexity | Memory |
| :--- | :--- | :--- | :--- |
| Closed-form kinematics, inertia constructors, shock/isentropic/Lamé, Hohmann | `COMPUTE` | $O(1)$ | stack |
| `solve_kepler_equation`, `lambert_solve`, `propagate_twobody` | `COMPUTE` | $O(1)$ bounded iterations (<= 8 / 12 / 50) | stack |
| RNEA/CRBA/ABA | `COMPUTE` | as in Section 7 | tree workspace `$tier0_cache`, `O(n^2)` for CRBA |
| `euler_lagrange_solve`, `hamiltonian_symplectic_solve`, `MultibodyWorld::step` | `COMPUTE` (single call) | $O(\text{steps}\cdot n^3)$ worst | `$tier0_cache` for states, `$tier2_dram` for stored trajectories |
| `*_async`, `MultibodyWorld::run_async` | `ASYNC` (`$handle[Result[...]]`, completes via `$intr_cycle`) | as sync twin | yields every 256 steps |
| SYNC-GATE | none | - | - |

## 9.3 Edge cases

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

## 9.4 Thread-safety, determinism and numerics

`KinematicsEngine`, `RotationalMechanics`, `OrbitalMechanics`, `StructuresAndFlow` and `ContinuumAndCompressibleSolver` are stateless & `$sync`-safe; symplectic integration buffers live in `$vmem.$tier0_cache` (spilling to `$tier2_dram` above 256 KiB). `ArticulatedTree` is immutable after `build` and `$sync`-safe for read (RNEA/CRBA/ABA take per-call workspaces); `MultibodyWorld` is single-owner. Symplectic integration is deterministic: fixed step order and fixed-order reductions give bitwise-identical trajectories on x86-64 and ARM64 in strict float mode (FMA contraction disabled across the force summation; enable `$fast_math` only for throughput benchmarks).

## 9.5 Tests and benchmarks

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

## 9.6 Authoritative `$export` manifest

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

# 10. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.integrate` | `solve_ivp`, symplectic (none) | `$std::advmath::diff_eq` + `hamiltonian_symplectic_solve` |
| Python `scipy.spatial.transform` | `Rotation.from_quat`, `as_euler` | `quat_exp_step`, `euler_from_quat`; full rotation API in [`std-advmath-geometry-fields-library.md`](../math/std-advmath-geometry-fields-library.md) |
| Python `astropy`/`poliastro`/`sgp4` | Kepler elements, Lambert, propagation | `OrbitalMechanics` (SGP4/TLE propagation: not provided) |
| Python `sympy.physics.mechanics` | `LagrangesMethod`, `KanesMethod` | `euler_lagrange_solve` (numeric autograd), symbolic derivation: not provided here |
| Python/C++ Pinocchio, RBDL | RNEA/CRBA/ABA | Section 7 `ArticulatedTree` |
| C++ Bullet/ODE/MuJoCo/Box2D | contact solvers, PGS | Section 4 PGS + `MultibodyWorld`; broad-phase/GJK collision detection: not provided (see geometry doc) |
| C++ Eigen `Geometry` | `Quaternion`, `AngleAxis` | quaternion helpers + `$std::linalg` |
| Java Apache Commons Math | `ode.nonstiff`, `geometry.euclidean.threed.Rotation` | `diff_eq`, quaternion helpers |
| Rust `nalgebra` / `rapier` | `UnitQuaternion`, rigid-body physics | quaternion helpers; physics engine: only the dynamics core (not a game engine) |
| Rust `uom` | typed units | `$std::science::units` `Quantity` |
| SPICE (NAIF) | ephemerides, frames | not provided (ephemeris data files out of scope) |
| Not provided | CFD solvers beyond MAC projection step, FEM mesh solvers, SGP4 | out of scope |
