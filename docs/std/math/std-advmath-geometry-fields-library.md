# ADVMATH PACKAGE MEMBER: MENSURATION (AREA / VOLUME) & SCALAR/VECTOR FIELDS ($std::advmath::geometry_measure, fields)

- **NOTE**: Member #3 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::geometry_measure`, `$std::advmath::fields`, and `$std::advmath::spatial` (complete **`scipy.spatial`** parity: `KDTree`/`cKDTree`, `Delaunay`/`Voronoi`/`ConvexHull`/`HalfspaceIntersection`, `distance`, and `Rotation`/`Slerp`/`RigidTransform`), integrating natively with [`$std::linalg`](std-matrix-tensor-library.md), [`$std::graphics`](../graphics-flow/std-graphics-library.md) meshes/SDFs, and [`$std::advmath::integrate`](std-advmath-calculus-limits-library.md).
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
    RevolutionAxis, FrenetFrame3D, PlanarMoments2D, MeshVolumeMoments3D,
    GeometryMeasure, CoordSystem, CriticalPointType, ScalarField,
    VectorField, HelmholtzResult, FieldOperators, CurvilinearMetricTensor,
    KDTree, cKDTree, BallTree, PairwiseKernelOps, Rectangle, Delaunay, Voronoi, SphericalVoronoi, ConvexHull, HalfspaceIntersection,
    SpatialDistanceOps, Rotation, Slerp, RotationSpline, RigidTransform, QhullError,
    DifferentialFormExterior, PoissonHelmholtzEllipticSolver, GeometryFieldError, $state_field_grid_uninitialized,
    $state_field_metric_christoffel_ready, $state_field_stencil_diff_evaluating, $state_field_poisson_fft_solving, $state_field_helmholtz_hodge_split,
    $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault, GeometryAndFieldsStateMachine, execute_helmholtz_hodge_pipeline
};
```

## 2A. Complete `scipy.spatial` Parity (`$std::advmath::spatial`, `distance` & `transform`)

```vetra
@error_band("E12120..E12139")
$enum: QhullError { QhullTopologyError, PointsCollinearOrCoplanar, PrecisionDegeneracy }

$struct: Rectangle {
    $arr[float64] mins; $arr[float64] maxes;
    $mtd: "volume"($self_ref) -> float64;
    $mtd: "min_distance_point"($self_ref, &$arr[float64] x, float64 p <- 2.0) -> float64;
    $mtd: "max_distance_point"($self_ref, &$arr[float64] x, float64 p <- 2.0) -> float64;
}

$cls: ($name <- "KDTree") { # Also aliased as cKDTree (O(log N) balanced spatial tree)
    $attr: data: Mat[float64]; $attr: n: usize; $attr: m: usize; $attr: leafsize: usize;
    $static $method: "new"(&Mat[float64] data, usize leafsize <- 10u) -> KDTree;
    $mtd: "query"($self_ref, &Mat[float64] x, usize k <- 1u, float64 eps <- 0.0, float64 p <- 2.0) -> ($arr[float64] dd, $arr[i64] ii);
    $mtd: "query_ball_point"($self_ref, &Mat[float64] x, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_ball_tree"($self_ref, &KDTree other, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_pairs"($self_ref, float64 r, float64 p <- 2.0) -> $arr[(usize, usize)];
    $mtd: "count_neighbors"($self_ref, &KDTree other, &$arr[float64] r, float64 p <- 2.0) -> $arr[usize];
    $mtd: "sparse_distance_matrix"($self_ref, &KDTree other, float64 max_distance, float64 p <- 2.0) -> SparseMat[float64];
}
# Alias: cKDTree = KDTree

$cls: ($name <- "BallTree") { # Metric-tree N-D spatial indexing backing $std::ml::neighbors & KDE
    $attr: data: Mat[float64]; $attr: leaf_size: usize; $attr: metric_name: str;
    $static $method: "new"(&Mat[float64] X, usize leaf_size <- 40u, str metric <- "minkowski", float64 p <- 2.0) -> BallTree;
    $mtd: "query"($self_ref, &Mat[float64] X, usize k <- 1u, bool return_distance <- true, bool dualtree <- false) -> ($arr[float64] dist, $arr[i64] ind);
    $mtd: "query_radius"($self_ref, &Mat[float64] X, &$arr[float64] r, bool return_distance <- false, bool count_only <- false) -> ($arr[$arr[usize]] ind, Option[$arr[$arr[float64]]] dist);
    $mtd: "kernel_density"($self_ref, &Mat[float64] X, float64 h, str kernel <- "gaussian", float64 atol <- 0.0, float64 rtol <- 0.0) -> $arr[float64];
    $mtd: "two_point_correlation"($self_ref, &Mat[float64] X, &$arr[float64] r, bool dualtree <- false) -> $arr[usize];
}

$cls: "PairwiseKernelOps" { # Mercer kernels & chunked pairwise distances for SVM/KernelPCA/GP
    $mtd: "rbf_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None) -> Mat[float64];
    $mtd: "poly_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, u32 degree <- 3u, Option[float64] gamma <- None, float64 coef0 <- 1.0) -> Mat[float64];
    $mtd: "sigmoid_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None, float64 coef0 <- 1.0) -> Mat[float64];
    $mtd: "linear_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "laplacian_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None) -> Mat[float64];
    $mtd: "cosine_similarity"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "chi2_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, float64 gamma <- 1.0) -> Mat[float64];
    $mtd: "additive_chi2_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None) -> Mat[float64];
    $mtd: "pairwise_distances_argmin_min"(&Mat[float64] X, &Mat[float64] Y, str metric <- "euclidean") -> ($arr[usize] argmin, $arr[float64] min_dist);
}

$cls: ($name <- "Delaunay") {
    $attr: points: Mat[float64]; $attr: simplices: Mat[i32]; $attr: neighbors: Mat[i32]; $attr: convex_hull: Mat[i32];
    $static $method: "new"(&Mat[float64] points) -> Result[Delaunay, QhullError];
    $mtd: "find_simplex"($self_ref, &Mat[float64] xi) -> $arr[i32];
}

$cls: ($name <- "ConvexHull") {
    $attr: points: Mat[float64]; $attr: vertices: $arr[i32]; $attr: simplices: Mat[i32]; $attr: volume: float64; $attr: area: float64;
    $static $method: "new"(&Mat[float64] points) -> Result[ConvexHull, QhullError];
}

$cls: ($name <- "Voronoi") {
    $attr: points: Mat[float64]; $attr: vertices: Mat[float64]; $attr: ridge_points: Mat[i32]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points) -> Result[Voronoi, QhullError];
}

$cls: ($name <- "SphericalVoronoi") {
    $attr: points: Mat[float64]; $attr: radius: float64; $attr: vertices: Mat[float64]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points, float64 radius <- 1.0, $arr[float64] center <- [0.0, 0.0, 0.0]) -> Result[SphericalVoronoi, QhullError];
    $mtd: "calculate_areas"($self_ref) -> $arr[float64];
}

$cls: ($name <- "HalfspaceIntersection") {
    $attr: halfspaces: Mat[float64]; $attr: interior_point: $arr[float64]; $attr: intersections: Mat[float64];
    $static $method: "new"(&Mat[float64] halfspaces, &$arr[float64] interior_point) -> Result[HalfspaceIntersection, QhullError];
}

$cls: ($name <- "SpatialDistanceOps") { # Complete scipy.spatial & scipy.spatial.distance
    $mtd: "distance_matrix"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> Mat[float64];
    $mtd: "minkowski_distance"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> $arr[float64];
    $mtd: "minkowski_distance_p"(&Mat[float64] x, &Mat[float64] y, float64 p <- 2.0) -> $arr[float64];
    $mtd: "procrustes"(&Mat[float64] data1, &Mat[float64] data2) -> (Mat[float64] mtx1, Mat[float64] mtx2, float64 disparity);
    $mtd: "tsearch"(&Delaunay tri, &Mat[float64] xi) -> $arr[i32];
    $mtd: "pdist"(&Mat[float64] X, str metric <- "euclidean", float64 p <- 2.0) -> $arr[float64];
    $mtd: "cdist"(&Mat[float64] XA, &Mat[float64] XB, str metric <- "euclidean", float64 p <- 2.0) -> Mat[float64];
    $mtd: "squareform"(&$arr[float64] X) -> Mat[float64];
    $mtd: "directed_hausdorff"(&Mat[float64] u, &Mat[float64] v) -> (float64 dist, usize idx_u, usize idx_v);
    $mtd: "is_valid_dm"(&Mat[float64] D) -> bool;
    $mtd: "is_valid_y"(&$arr[float64] y) -> bool;
    # Supported distance metrics: euclidean, minkowski, cityblock, sqeuclidean, cosine, correlation,
    # hamming, jaccard, jensenshannon, chebyshev, canberra, braycurtis, mahalanobis, seuclidean,
    # yule, matching, dice, kulczynski1, rogerstanimoto, russellrao, sokalmichener, sokalsneath
}

# $std::advmath::spatial::transform — Rotation, Slerp, RotationSpline & RigidTransform
$cls: ($name <- "Rotation") {
    $static $method: "from_quat"(&$arr[float64] quat, bool scalar_first <- false) -> Rotation;
    $static $method: "from_matrix"(&Mat[float64] matrix) -> Rotation;
    $static $method: "from_rotvec"(&$arr[float64] rotvec) -> Rotation;
    $static $method: "from_euler"(str seq, &$arr[float64] angles, bool degrees <- false) -> Rotation;
    $static $method: "identity"(usize num <- 1u) -> Rotation;
    $static $method: "random"(Option[u64] num <- None) -> Rotation;
    $mtd: "as_quat"($self_ref, bool scalar_first <- false) -> $arr[float64];
    $mtd: "as_matrix"($self_ref) -> Mat[float64];
    $mtd: "as_rotvec"($self_ref) -> $arr[float64];
    $mtd: "as_euler"($self_ref, str seq, bool degrees <- false) -> $arr[float64];
    $mtd: "apply"($self_ref, &Mat[float64] vectors, bool inverse <- false) -> Mat[float64];
    $mtd: "inv"($self_ref) -> Rotation;
    $mtd: "magnitude"($self_ref) -> float64;
    $mtd: "mean"($self_ref) -> Rotation;
}

$cls: ($name <- "Slerp") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> Slerp;
    $mtd: "eval"($self_ref, &$arr[float64] times) -> $arr[Rotation];
}

$cls: ($name <- "RotationSpline") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> RotationSpline;
    $mtd: "eval"($self_ref, &$arr[float64] times, u32 order <- 0u) -> $arr[Rotation];
}

$cls: ($name <- "RigidTransform") {
    $static $method: "from_matrix"(&Mat[float64] matrix_4x4) -> RigidTransform;
    $static $method: "from_components"(&$arr[float64] translation, &Rotation rotation) -> RigidTransform;
    $mtd: "as_matrix"($self_ref) -> Mat[float64];
    $mtd: "inv"($self_ref) -> RigidTransform;
    $mtd: "apply"($self_ref, &Mat[float64] vectors) -> Mat[float64];
}
```

---

# 3. EXTERIOR DIFFERENTIAL FORMS, CURVILINEAR METRICS & FORMAL `$stmac` SPECIFICATION

## 1. Discrete Exterior Calculus (`DEC`) & Curvilinear Scale Factors $(h_1, h_2, h_3)$
- **Curvilinear Metric & Scale Factor Engine (`CurvilinearMetricTensor`)**: Computes orthogonal scale factors $h_i = \|\partial \mathbf{r}/\partial q^i\|$, covariant metric $g_{ij}$, contravariant inverse $g^{ij}$, volume element $dV = \sqrt{\det g}\,dq^1 dq^2 dq^3$, and Levi–Civita permutation density.
- **Discrete Exterior Calculus (`DifferentialFormExterior`)**: Discrete $0$-forms (vertex scalars), $1$-forms (edge circulations), $2$-forms (face fluxes), and $3$-forms (cell volumes) with exact discrete exterior derivative $d$ ($d \circ d \equiv 0$) and Hodge star $\star$ on primal/dual Voronoi–Delaunay meshes!

```vetra
@error_band("E12140..E12159")
$enum: GeometryFieldError { OpenNonWatertightMesh, SingularCoordinateJacobian, NonConservativeCurlNonZero, PoissonNeumannCompatibilityViolated }

$struct: CurvilinearMetricTensor {
    CoordSystem system;
    Arr[float64:3] scale_factors_h123;
    Mat[float64] metric_g_3x3;
    Mat[float64] inv_metric_g_3x3;
    float64 jacobian_sqrt_det_g;
}

$struct: $state_field_grid_uninitialized {
    u64 field_id;
}

$struct: $state_field_metric_christoffel_ready {
    CoordSystem coords;
    float64 min_jacobian_det;
}

$struct: $state_field_stencil_diff_evaluating {
    u32 stencil_order;
    float64 max_div_magnitude;
    float64 max_curl_magnitude;
}

$struct: $state_field_poisson_fft_solving {
    Arr[u32:3] spectral_grid_dims;
    float64 poisson_residual_l2;
}

$struct: $state_field_helmholtz_hodge_split {
    float64 irrotational_energy_fraction;
    float64 solenoidal_energy_fraction;
    float64 harmonic_energy_fraction;
}

$struct: $state_field_theorem_verified {
    float64 stokes_or_gauss_discrepancy;
    bool integral_identity_satisfied;
}

$struct: $state_field_non_manifold_or_singular_fault {
    GeometryFieldError error_code;
}

$stmac: GeometryAndFieldsStateMachine {
    $states: {
        $state_field_grid_uninitialized,
        $state_field_metric_christoffel_ready,
        $state_field_stencil_diff_evaluating,
        $state_field_poisson_fft_solving,
        $state_field_helmholtz_hodge_split,
        $state_field_theorem_verified,
        $state_field_non_manifold_or_singular_fault
    };
    $initial: $state_field_grid_uninitialized;
    $terminal: { $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault };

    $trans: $state_field_grid_uninitialized -> $state_field_metric_christoffel_ready : "evaluate_curvilinear_scale_factors_h123";
    $trans: $state_field_metric_christoffel_ready -> $state_field_non_manifold_or_singular_fault : "coordinate_jacobian_vanishes_at_pole";
    $trans: $state_field_metric_christoffel_ready -> $state_field_stencil_diff_evaluating : "compute_4th_order_grad_div_curl";
    $trans: $state_field_stencil_diff_evaluating -> $state_field_poisson_fft_solving : "invert_scalar_and_vector_poisson_laplacians";
    $trans: $state_field_poisson_fft_solving -> $state_field_helmholtz_hodge_split : "project_irrotational_and_solenoidal_subspaces";
    $trans: $state_field_helmholtz_hodge_split -> $state_field_theorem_verified : "verify_orthogonality_and_gauss_stokes_flux";
}

$@Hod: "vmem_tier"($tier1_vram)
$fn: "execute_helmholtz_hodge_pipeline"(VectorField[3u] F_grid) -> Result[HelmholtzResult, GeometryFieldError] {
    $pl: (serial, SIME) {
        $stage: "compute_divergence_and_curl_sources" {
            # Evaluate div(F) and curl(F) over 3D grid
        }
        $stage: "spectral_poisson_inversion" {
            # Solve laplacian(phi) = -div(F) and laplacian(A) = -curl(F) via 3D FFT
        }
    }
    $ret Ok(FieldOperators::helmholtz_hodge_decompose(F_grid));
}
```

---

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometryMeasure, PlanarMoments2D, FieldOperators, VectorField, CoordSystem
} $from "$std::advmath::geometry_fields";

$fn: "entry_geometry_fields_demo"() -> i32 {
    # 1. Exact 2D polygon Shoelace area, perimeter, centroid & moments of inertia
    PlanarMoments2D rect <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [4.0, 0.0], [4.0, 3.0], [0.0, 3.0]]);

    # 2. Verify Gauss Divergence Theorem on a 3D radial vector field F(x,y,z) = [x, y, z] (div F == 3)
    VectorField[3u] radial_F <- VectorField {
        analytic_fn: Some(fn(&$arr[float64] p) -> $arr[float64] { $ret [p[0], p[1], p[2]]; }),
        grid_components: None, grid_shape: [], spacing_dx: [], coords: CoordSystem::Cartesian
    };
    (float64 vol_int, float64 surf_flux, float64 err) <- FieldOperators::verify_gauss_divergence_theorem(radial_F, [-1.0, -1.0, -1.0], [1.0, 1.0, 1.0]);
    $ret 0;
}
```

---

# 5. COMPLETE API REFERENCE ADDENDUM — DEC EXTERIOR FORMS, EDGE CASES & BENCHMARKS

## 1. Missing Structs (`DifferentialFormExterior`, `PoissonHelmholtzEllipticSolver`, `cKDTree`)

```vetra
$type: cKDTree <- KDTree;

$cls: "DifferentialFormExterior" {
    $attr: degree_k: u8;           # 0-form (vertex), 1-form (edge), 2-form (face), 3-form (cell)
    $attr: cochains: $arr[float64];
    $mtd: "exterior_derivative"($self_ref) -> DifferentialFormExterior;  # d(d(omega)) == 0 identically
    $mtd: "hodge_star"($self_ref) -> DifferentialFormExterior;
    $mtd: "wedge"($self_ref, &DifferentialFormExterior rhs) -> DifferentialFormExterior;
}

$cls: "PoissonHelmholtzEllipticSolver" {
    $mtd: "solve_poisson_3d"(&ScalarField[3u] rhs, $string bc <- "Dirichlet") -> Result[ScalarField[3u], GeometryFieldError];
    $mtd: "solve_helmholtz_3d"(&ScalarField[3u] rhs, float64 k_wave) -> Result[ScalarField[3u], GeometryFieldError];
}
```

## 2. Edge Cases, Complexity, Ownership & Testing

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `mesh_signed_volume_area` on open/non-manifold mesh | `is_watertight_manifold = false` (or `GeometryFieldError::OpenNonWatertightMesh`) | Checks every edge has exactly 2 oppositely oriented half-edges |
| `CylindricalRhoPhiZ` at `rho == 0` / `SphericalRThetaPhi` at `sin(theta) == 0` | `GeometryFieldError::SingularCoordinateJacobian` | Guarded via `min_jacobian_det > 1e-15` |
| `Delaunay` / `ConvexHull` on collinear/coplanar points | `Err(QhullError::PointsCollinearOrCoplanar)` | Pass `QJ` joggle option if degenerate input is expected |
| `KDTree::new` / `query` | `O(N log N)` build, `O(log N)` query (low `d`) | Falls back to brute-force SIMD scan for `d > 20` |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QhullError` -> `@error_band("E12120..E12139")`; `GeometryFieldError` -> `@error_band("E12140..E12159")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `KDTree`, `BallTree`, `Delaunay`, `Voronoi`, `ConvexHull`, and `Rotation` are immutable after construction and `$sync`-safe for concurrent queries across `$worker_pool` threads.

```vetra
$test: "advmath_geometry_fields_and_spatial_smoke" {
    $var: PlanarMoments2D sq <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [2.0, 0.0], [2.0, 2.0], [0.0, 2.0]]);
    assert_true(abs(sq.area - 4.0) < 1e-12);
    assert_true(abs(sq.centroid[0] - 1.0) < 1e-12 && abs(sq.centroid[1] - 1.0) < 1e-12);

    $var: Rotation r <- Rotation::from_euler("z", [1.5707963267948966]);
    $var: Mat[float64] v_out <- r.apply(&Mat::from_rows([[1.0, 0.0, 0.0]]));
    assert_true(abs(v_out[0, 1] - 1.0) < 1e-12);
}
```

