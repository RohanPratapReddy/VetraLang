# ADVMATH PACKAGE MEMBER: MENSURATION (AREA / VOLUME) & SCALAR/VECTOR FIELDS ($std::advmath::geometry_measure, fields)

- **NOTE**: Member #3 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::geometry_measure` and `$std::advmath::fields`, integrating natively with [`$std::graphics`](std-graphics-library.md) meshes/SDFs and [`$std::advmath::integrate`](std-advmath-calculus-limits-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. MENSURATION, ARC LENGTH, AREA & VOLUME FINDING (`$std::advmath::geometry_measure`)

## 1. Comprehensive Geometric Measure & Integral Mensuration Primitives
- **1D Curves & Differential Geometry**: Exact adaptive arc length $L = \int_a^b \|\gamma'(t)\| dt$, signed curvature $\kappa(t)$, torsion $\tau(t)$, and **Frenet–Serret moving frame** $(\mathbf{T}, \mathbf{N}, \mathbf{B})$.
- **2D Planar Areas & Moments**:
  - **Shoelace (Gauss Area)** formula for simple & holed planar polygons ($A = \frac{1}{2}|\sum (x_i y_{i+1} - x_{i+1} y_i)|$),
  - **Green's Theorem boundary area** $\frac{1}{2}\oint_\partial (x\,dy - y\,dx)$,
  - Signed/unsigned area between curves $\int_a^b |f(x) - g(x)|dx$, Polar sector area $\frac{1}{2}\int_{\theta_1}^{\theta_2} r(\theta)^2 d\theta$,
  - 2D Convex Hull area, Polygon Centroid $(C_x, C_y)$, and **Second Moments of Inertia** $(I_x, I_y, I_{xy}, I_{\text{polar}})$.
- **3D Surface Area, Solids & $N$-Dimensional Volumes**:
  - **Surface Area & Volume of Revolution** (Disk/Washer/Cylindrical Shell around any axis, Pappus–Guldinus Centroid theorems),
  - **Parametric Surface Area** $S = \iint \|\mathbf{r}_u \times \mathbf{r}_v\|\,du\,dv$,
  - **Closed 3D Triangle Mesh Signed Volume & Surface Area via Gauss Divergence Theorem** ($V = \frac{1}{6}\sum_i \mathbf{v}_{i0} \cdot (\mathbf{v}_{i1} \times \mathbf{v}_{i2})$) + Inertia Tensor $3\times 3$,
  - **Implicit SDF / Voxel Iso-Surface Volume & Surface Area** (Marching Cubes / Gauss-grid integration),
  - **$N$-D Polytope / Simplex / `QuickHull` Volume** ($\frac{1}{n!}|\det[\mathbf{v}_1-\mathbf{v}_0, \dots, \mathbf{v}_n-\mathbf{v}_0]|$) & **Hausdorff / Wasserstein-1** shape metrics.

```vetra
$enum: RevolutionAxis { AxisX, AxisY, CustomLine2D }

$struct: FrenetFrame3D {
    Arr[float64:3] T_tangent;
    Arr[float64:3] N_normal;
    Arr[float64:3] B_binormal;
    float64 curvature_kappa;
    float64 torsion_tau;
}

$struct: PlanarMoments2D {
    float64 area;
    float64 perimeter;
    Arr[float64:2] centroid;
    float64 Ix; float64 Iy; float64 Ixy;
}

$struct: MeshVolumeMoments3D {
    float64 signed_volume;
    float64 surface_area;
    Arr[float64:3] center_of_mass;
    Mat[float64] inertia_tensor_3x3;
    bool is_watertight_manifold;
}

$cls: "GeometryMeasure" {
    $mtd: "arc_length_frenet"(Fn[$arr[float64](float64)] curve_r, float64 t0, float64 t1) -> (float64 length, FrenetFrame3D mid_frame);
    $mtd: "polygon_shoelace_area"(&$arr[Arr[float64:2]] vertices_ccw) -> PlanarMoments2D;
    $mtd: "area_between_curves"(Fn[float64(float64)] f, Fn[float64(float64)] g, float64 a, float64 b, bool signed_area <- false) -> float64;
    $mtd: "polar_area"(Fn[float64(float64)] r_theta, float64 theta1, float64 theta2) -> float64;
    $mtd: "green_boundary_area"(Fn[Arr[float64:2](float64)] boundary_t, float64 t0, float64 t1) -> float64;
    $mtd: "revolution_volume_and_area"(Fn[float64(float64)] y_x, float64 a, float64 b, RevolutionAxis axis <- RevolutionAxis::AxisX) -> (float64 volume, float64 lateral_area);
    $mtd: "parametric_surface_area"(Fn[Arr[float64:3](float64, float64)] r_uv, float64 u0, float64 u1, float64 v0, float64 v1) -> float64;
    $mtd: "mesh_signed_volume_area"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tri_indices) -> MeshVolumeMoments3D;
    $mtd: "sdf_implicit_volume_area"(Fn[float64(Arr[float64:3])] phi_sdf, Arr[float64:3] box_min, Arr[float64:3] box_max, Arr[u32:3] res) -> (float64 vol, float64 area);
    $mtd: "nd_quickhull_volume"(&$arr[$arr[float64]] points_nd) -> float64;
    $mtd: "hausdorff_distance"(&$arr[Arr[float64:3]] cloud_a, &$arr[Arr[float64:3]] cloud_b) -> float64;
}
```

---

# 2. SCALAR FIELDS, VECTOR FIELDS, TENSOR OPERATORS & HELMHOLTZ–HODGE (`$std::advmath::fields`)

## 1. Curvilinear Coordinates & Exact Differential Operators
All field differential operators support **Cartesian** $(x,y,z)$, **Cylindrical** $(\rho,\varphi,z)$ with $(h_1,h_2,h_3)=(1,\rho,1)$, **Spherical** $(r,\theta,\varphi)$ with $(1,r,r\sin\theta)$, and **General Orthogonal Curvilinear Metrics $(h_1,h_2,h_3)$**, evaluated either pointwise analytically (via `AutoDiff`/finite diff) or on discrete staggered/collocated structured grids (`4th-order` central / spectral FFT derivatives):

| Operator | Mathematical Expression (Curvilinear Orthogonal $(h_1,h_2,h_3)$) | Physical / Structural Meaning |
| :--- | :--- | :--- |
| **Gradient (`grad`)** | $\nabla \phi = \sum_{i=1}^3 \frac{1}{h_i}\frac{\partial \phi}{\partial q_i}\hat{\mathbf{e}}_i$ | Direction & rate of steepest ascent of scalar potential $\phi$ |
| **Divergence (`divergence`)** | $\nabla \cdot \mathbf{F} = \frac{1}{h_1 h_2 h_3}\left[\partial_1(h_2 h_3 F_1) + \partial_2(h_1 h_3 F_2) + \partial_3(h_1 h_2 F_3)\right]$ | Local volumetric source/sink flux density ($\nabla\cdot\mathbf{F}=0$ Solenoidal) |
| **Curl (`curl`, 3D & 2D scalar)** | $\nabla \times \mathbf{F} = \frac{1}{h_i h_j}\left[\partial_i(h_j F_j) - \partial_j(h_i F_i)\right]\hat{\mathbf{e}}_k$ | Local circulation / vorticity ($\nabla\times\mathbf{F}=\mathbf{0}$ Irrotational / Conservative) |
| **Scalar Laplacian (`laplacian`)** | $\nabla^2 \phi = \nabla\cdot(\nabla\phi) = \frac{1}{h_1 h_2 h_3}\sum \partial_i\left(\frac{h_j h_k}{h_i}\partial_i \phi\right)$ | Steady-state diffusion / electrostatics ($\nabla^2\phi = 0$ Harmonic) |
| **Vector Laplacian** | $\nabla^2 \mathbf{F} = \nabla(\nabla\cdot\mathbf{F}) - \nabla\times(\nabla\times\mathbf{F})$ | Viscous momentum diffusion (Navier–Stokes / Maxwell waves) |
| **Biharmonic (`biharmonic`)** | $\nabla^4 \phi = \nabla^2(\nabla^2 \phi)$ | Thin elastic plate bending & Stokes creeping flow streamfunctions |
| **Advection / Material Deriv.** | $(\mathbf{F}\cdot\nabla)\mathbf{G}$, $\nabla\mathbf{F}$ Jacobian, Strain $S=\frac{1}{2}(\nabla\mathbf{F}+\nabla\mathbf{F}^T)$, Spin $\Omega$ | Continuum mechanics, fluid kinematics & Q-criterion vortex core detection |

## 2. Field Decompositions, Potential Recovery & Integral Theorems
- **Helmholtz–Hodge Decomposition (`helmholtz_hodge_decompose`)**: Decomposes any smooth 3D/2D vector field $\mathbf{F}$ cleanly into mutually orthogonal components:
  $$\mathbf{F} = -\nabla \phi_{\text{irrotational}} + \nabla \times \mathbf{A}_{\text{solenoidal}} + \mathbf{h}_{\text{harmonic}}$$
- **Gauss Divergence, Stokes & Green Theorem Verifiers**: Directly cross-checks volume integrals of $\nabla\cdot\mathbf{F}$ against boundary surface flux $\iint \mathbf{F}\cdot d\mathbf{S}$, and surface curl flux $\iint(\nabla\times\mathbf{F})\cdot d\mathbf{S}$ against boundary circulation $\oint \mathbf{F}\cdot d\mathbf{r}$.

```vetra
$enum: CoordSystem       { Cartesian, CylindricalRhoPhiZ, SphericalRThetaPhi, GeneralOrthogonalH123 }
$enum: CriticalPointType { SourceRepeller, SinkAttractor, SaddlePoint, EllipticCenter, DegenerateParabolic }

$struct: ScalarField[N <- 3u] {
    $opt[Fn[float64(&$arr[float64])]] analytic_fn;
    $opt[$arr[float64]] grid_values;        # Flat tensor row-major for discrete grids
    $arr[u32] grid_shape;
    $arr[float64] spacing_dx;
    CoordSystem coords <- CoordSystem::Cartesian;
}

$struct: VectorField[N <- 3u] {
    $opt[Fn[$arr[float64](&$arr[float64])]] analytic_fn;
    $opt[$arr[float64]] grid_components;    # Interleaved or AoS vector grid
    $arr[u32] grid_shape;
    $arr[float64] spacing_dx;
    CoordSystem coords <- CoordSystem::Cartesian;
}

$struct: HelmholtzResult {
    VectorField gradient_component;         # Curl-free: -grad(phi)
    VectorField curl_component;             # Div-free:  +curl(A)
    VectorField harmonic_component;         # Laplace:   grad(h) == 0 & div(h) == 0
    ScalarField scalar_potential_phi;
    VectorField vector_potential_A;
    float64 orthogonality_residual;
}

$cls: "FieldOperators" {
    $mtd: "grad"(ScalarField[3u] phi, &$arr[float64] pos) -> $arr[float64];
    $mtd: "divergence"(VectorField[3u] F, &$arr[float64] pos) -> float64;
    $mtd: "curl"(VectorField[3u] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "curl_2d_scalar"(VectorField[2u] F, Arr[float64:2] pos) -> float64;
    $mtd: "laplacian"(ScalarField[3u] phi, &$arr[float64] pos) -> float64;
    $mtd: "vector_laplacian"(VectorField[3u] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "biharmonic"(ScalarField[3u] phi, &$arr[float64] pos) -> float64;
    $mtd: "advection"(VectorField[3u] F, VectorField[3u] G, &$arr[float64] pos) -> $arr[float64];
    $mtd: "strain_and_vorticity_tensors"(VectorField[3u] F, Arr[float64:3] pos) -> (Mat[float64] sym_S, Mat[float64] skew_Omega, float64 q_criterion);
    $mtd: "is_solenoidal"(VectorField[3u] F, float64 tol <- 1e-8) -> bool;
    $mtd: "is_conservative"(VectorField[3u] F, float64 tol <- 1e-8) -> bool;
    $mtd: "recover_scalar_potential"(VectorField[3u] conservative_F, &$arr[float64] ref_point) -> ScalarField[3u];
    $mtd: "helmholtz_hodge_decompose"(VectorField[3u] F_grid) -> HelmholtzResult;
    $mtd: "trace_streamline"(VectorField[3u] F, Arr[float64:3] seed, float64 arc_max, float64 step_ds <- 0.01) -> $arr[Arr[float64:3]];
    $mtd: "classify_critical_point"(VectorField[3u] F, &$arr[float64] equilibrium_x) -> (CriticalPointType kind, $arr[cmplx-float64] jacobian_eigs);
    $mtd: "verify_gauss_divergence_theorem"(VectorField[3u] F, Arr[float64:3] box_min, Arr[float64:3] box_max) -> (float64 triple_div_int, float64 surface_flux, float64 diff);
}

$export: {
    RevolutionAxis, FrenetFrame3D, PlanarMoments2D, MeshVolumeMoments3D, GeometryMeasure,
    CoordSystem, CriticalPointType, ScalarField, VectorField, HelmholtzResult, FieldOperators
};
```

