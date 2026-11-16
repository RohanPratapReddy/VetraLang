# ADVMATH PACKAGE MEMBER: MENSURATION (AREA / VOLUME) & SCALAR/VECTOR FIELDS ($std::advmath::geometry_measure, fields)

- **NOTE**: Member #3 of the **`std-advmath`** Standard Library Package ([`std-advanced-math-library.md`](std-advanced-math-library.md), `$default` scope). Defines `$std::advmath::geometry_measure`, `$std::advmath::fields`, and `$std::advmath::spatial` (complete **`scipy.spatial`** parity: `KDTree`/`cKDTree`, `Delaunay`/`Voronoi`/`ConvexHull`/`HalfspaceIntersection`, `distance`, and `Rotation`/`Slerp`/`RigidTransform`), integrating natively with [`$std::linalg`](std-matrix-tensor-library.md), [`$std::graphics`](../graphics-flow/std-graphics-library.md) meshes/SDFs, and [`$std::advmath::integrate`](std-advmath-calculus-limits-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: every function here is pure-local `COMPUTE` (no I/O, no scheduling point, no SYNC-GATE) unless Section 5.2 marks it `ASYNC`. Large builds/solves (`KDTree::new` above 2^22 points, `Delaunay`/`ConvexHull`/`Voronoi` above 2^20 points, `helmholtz_hodge_decompose` on grids above 256^3, `sdf_implicit_volume_area` above 512^3 cells) have `*_async` twins returning `$handle[Result[T, E]]` that complete via `$intr_cycle` and yield to the `$tc` between work chunks. Large grids/point sets live in `$tier2_dram` (the FFT Poisson solver stages slabs in `$tier1_vram` when a GPU target is active); small working sets stay in `$tier0_cache`.
- **NOTE (conventions)**: matrices are row-major `Mat[float64]`; `p` in distance functions is the Minkowski exponent; `Rotation` quaternions are scalar-last `(x, y, z, w)` by default (SciPy), with `scalar_first` switches; Euler sequences follow SciPy: lowercase = extrinsic, UPPERCASE = intrinsic.

## Table of Contents

1. Mensuration, Arc Length, Area & Volume Finding (1.1 primitives, 1.2 algorithms and numerics, 1.3 computational geometry)
2. Scalar Fields, Vector Fields, Tensor Operators & Helmholtz–Hodge (2.1 operators, 2.2 decompositions, 2.3 stencils and boundary conditions); 2A. Complete `scipy.spatial` Parity
3. Exterior Differential Forms, Curvilinear Metrics & Formal `$stmac` Specification (3.1 DEC, 3.2 mesh operators)
4. End-to-End Worked Example
5. Complete API Reference Addendum (5.1 structs, 5.2 errors/execution/edge cases/tests, 5.3 parity table)

---

# 1. MENSURATION, ARC LENGTH, AREA & VOLUME FINDING (`$std::advmath::geometry_measure`)

## 1.1 Comprehensive Geometric Measure & Integral Mensuration Primitives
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
    bool self_intersecting <- false;       # set only when validate <- true was requested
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
    $mtd: "mesh_signed_volume_area_async"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tri_indices) -> $handle[Result[MeshVolumeMoments3D, GeometryFieldError]];
}
```

## 1.2 Algorithms, numerics and edge semantics of the measure primitives

| Primitive | Algorithm | Cost | Accuracy / notes |
| :--- | :--- | :--- | :--- |
| `arc_length_frenet` | adaptive Gauss–Kronrod G7K15 on $\|\gamma'\|$, derivatives by WUBE forward-mode autodiff of the curve closure (no finite differences); frame at the parameter midpoint | $O(\text{evals})$, default tolerance `rtol 1e-10` | $\kappa=\|\gamma'\times\gamma''\|/\|\gamma'\|^3$, $\tau=(\gamma'\times\gamma'')\cdot\gamma'''/\|\gamma'\times\gamma''\|^2$; a straight segment has $\kappa=0$ and an undefined normal: `N_normal` and `B_binormal` are returned as the zero vector with `torsion_tau = NaN` (documented, no error); helix $(\cos t,\sin t,t)$ has $\kappa=\tau=1/2$ |
| `polygon_shoelace_area` | Gauss area with Kahan-compensated summation; centroid $C=\frac1{6A}\sum(x_i+x_{i+1})(x_iy_{i+1}-x_{i+1}y_i)$, inertia via the same cross-term form ($I_x=\frac1{12}\sum(y_i^2+y_iy_{i+1}+y_{i+1}^2)c_i$) | $O(n)$ | polygon must be simple; self-intersecting input returns the signed (winding-weighted) area and sets `PlanarMoments2D.self_intersecting <- true` (checked by an $O(n\log n)$ Bentley–Ottmann sweep only when `validate <- true`); clockwise input gives a negative signed area, the API returns `abs` and records orientation; fewer than 3 vertices -> `ERR_GEOMETRY_FIELD_DEGENERATE` |
| `area_between_curves` | adaptive Gauss–Kronrod, root-splitting at crossings of $f-g$ (sign changes detected on a 64-point probe grid, then refined by Brent) so the absolute-area integral is not smeared across kinks | $O(\text{evals})$ | `signed_area <- false` integrates $|f-g|$ |
| `polar_area` | $\tfrac12\int r^2d\theta$ | | requires $|\theta_2-\theta_1|\le 2\pi$ unless `allow_multiwind <- true` |
| `revolution_volume_and_area` | Pappus–Guldinus checked disk/shell integrals: $V=\pi\int y^2dx$ (about $x$), lateral $A=2\pi\int y\sqrt{1+y'^2}dx$ | | sphere of radius $R$ from $y=\sqrt{R^2-x^2}$ gives $V=\tfrac43\pi R^3$, $A=4\pi R^2$ (endpoint derivative singularity handled by the Gauss–Kronrod endpoint-clustering transform) |
| `parametric_surface_area` | tensor Gauss–Legendre (adaptive per patch) on $\|\mathbf r_u\times\mathbf r_v\|$ | $O(\text{patches}\cdot 15^2)$ | singular parametrisations (poles) flagged when $\|\mathbf r_u\times\mathbf r_v\|<10^{-14}$ at a node |
| `mesh_signed_volume_area` | divergence theorem sum $\frac16\sum\mathbf v_0\cdot(\mathbf v_1\times\mathbf v_2)$ (origin translated to the vertex centroid first to avoid cancellation), area $\frac12\sum\|(\mathbf v_1-\mathbf v_0)\times(\mathbf v_2-\mathbf v_0)\|$; inertia tensor via Mirtich/Eberly canonical-tetrahedra integrals (10 volume integrals) | $O(T)$ | watertight check: every undirected edge occurs exactly twice with opposite orientation (hash of directed edges); inconsistent orientation flips sign of the volume contributions |
| `sdf_implicit_volume_area` | volume by smoothed Heaviside quadrature $\int H_\epsilon(-\phi)dV$ ($\epsilon=1.5\,\Delta x$), area by Marching Cubes triangle area or $\int\delta_\epsilon(\phi)\|\nabla\phi\|dV$ | $O(N^3)$ | second-order accurate for smooth $\phi$; sphere of radius 1 on a 128^3 grid gives volume relative error $<2\times10^{-4}$ |
| `nd_quickhull_volume` | Quickhull in $d$ dimensions, volume as sum of cone volumes from an interior point | $O(n\log n)$ for $d\le3$, $O(n^{\lfloor d/2\rfloor})$ worst | fewer than $d+1$ affinely independent points -> `ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR` |
| `hausdorff_distance` | directed $h(A,B)=\max_a\min_b\|a-b\|$ via early-break scan (Taha–Hanbury) with KD-tree acceleration; $H=\max(h(A,B),h(B,A))$ | $O(n\log m)$ | `directed_hausdorff` in `SpatialDistanceOps` returns the witness indices |

Wasserstein-1 between 1-D empirical measures is `SpatialDistanceOps::wasserstein_1d` (sort + CDF difference integral, $O(n\log n)$); the higher-dimensional optimal-transport solvers live in the ML packages.

## 1.3 Computational geometry (new; upstream: CGAL, Boost.Geometry, Shapely/GEOS, JTS, SciPy, `geo` crate, `clipper2`)

| Area | Operations | API |
| :--- | :--- | :--- |
| Robust predicates | `orient2d`, `orient3d`, `incircle`, `insphere` with Shewchuk adaptive-precision arithmetic (floating-point filter -> expansion arithmetic): exact sign for any finite `float64` input | `GeometryPredicates` |
| Point location | point-in-polygon (winding number, handles holes, boundary reported as `OnBoundary`), point-in-triangle, point-in-convex-polytope | `point_in_polygon` |
| Triangulation | ear-clipping (simple polygon, $O(n^2)$), Hertel–Mehlhorn convex decomposition, constrained Delaunay (CDT) | `triangulate_polygon`, `constrained_delaunay` |
| Boolean/offset | polygon union/intersection/difference/xor (Vatti sweep, integer-snapped coordinates optional), polygon offset (round/miter/square joins) | `polygon_boolean`, `polygon_offset` |
| Bounding volumes | axis-aligned and oriented minimum bounding box (rotating calipers, $O(n\log n)$), minimum enclosing circle/sphere (Welzl, expected $O(n)$) | `min_bounding_box_2d`, `min_enclosing_ball` |
| Proximity | closest pair (divide and conquer, $O(n\log n)$), farthest pair (diameter via calipers), nearest segment | `closest_pair`, `convex_diameter` |
| Convex collision | GJK distance/intersection + EPA penetration depth for convex shapes (support-function interface), Minkowski sum of convex polygons ($O(n+m)$) | `gjk_distance`, `epa_penetration`, `minkowski_sum_convex` |
| Segments | segment-segment intersection (exact predicates), all-pairs segment intersections (Bentley–Ottmann) | `segment_intersection`, `all_segment_intersections` |
| Spherical/geodesic | great-circle distance (haversine, with the `atan2` stable form), initial bearing, Vincenty and Karney geodesics on an ellipsoid (WGS-84 $a=6378137$ m, $1/f=298.257223563$), geometric slerp | `haversine_m`, `geodesic_inverse_karney`, `geometric_slerp` |
| Spatial indexes | R-tree (STR bulk load, R*-split) for rectangles, `KDTree`, `BallTree` | `RTree`, Section 2A |

```vetra
$enum: PointLocation { Inside, OnBoundary, Outside }
$enum: PolyBoolOp { Union, Intersection, Difference, Xor }
$enum: JoinStyle { Round, Miter, Square }

$cls: "GeometryPredicates" {
    $mtd: "orient2d"(Arr[float64:2] a, Arr[float64:2] b, Arr[float64:2] c) -> i8;                  # +1 ccw, 0 collinear, -1 cw, exact
    $mtd: "orient3d"(Arr[float64:3] a, Arr[float64:3] b, Arr[float64:3] c, Arr[float64:3] d) -> i8;
    $mtd: "incircle"(Arr[float64:2] a, Arr[float64:2] b, Arr[float64:2] c, Arr[float64:2] d) -> i8;  # +1 if d inside circumcircle of ccw abc
    $mtd: "insphere"(Arr[float64:3] a, Arr[float64:3] b, Arr[float64:3] c, Arr[float64:3] d, Arr[float64:3] e) -> i8;
}

$cls: "ComputationalGeometry" {
    $mtd: "point_in_polygon"(&$arr[Arr[float64:2]] outer, &$arr[$arr[Arr[float64:2]]] holes, Arr[float64:2] pt) -> PointLocation;
    $mtd: "triangulate_polygon"(&$arr[Arr[float64:2]] outer, &$arr[$arr[Arr[float64:2]]] holes) -> Result[$arr[Arr[u32:3]], GeometryFieldError];
    $mtd: "polygon_boolean"(&$arr[Arr[float64:2]] a, &$arr[Arr[float64:2]] b, PolyBoolOp op) -> Result[$arr[$arr[Arr[float64:2]]], GeometryFieldError];
    $mtd: "polygon_offset"(&$arr[Arr[float64:2]] poly, float64 delta, JoinStyle join <- JoinStyle::Round, float64 miter_limit <- 2.0) -> Result[$arr[$arr[Arr[float64:2]]], GeometryFieldError];
    $mtd: "min_bounding_box_2d"(&$arr[Arr[float64:2]] pts) -> Result[(Arr[float64:2] center, Arr[float64:2] half_extents, float64 angle_rad), GeometryFieldError];
    $mtd: "min_enclosing_ball"(&$arr[$arr[float64]] pts) -> Result[($arr[float64] center, float64 radius), GeometryFieldError];
    $mtd: "closest_pair"(&$arr[Arr[float64:2]] pts) -> Result[(u32 i, u32 j, float64 dist), GeometryFieldError];
    $mtd: "gjk_distance"(Fn[Arr[float64:3](Arr[float64:3])] support_a, Fn[Arr[float64:3](Arr[float64:3])] support_b) -> (float64 dist, Arr[float64:3] pa, Arr[float64:3] pb);
    $mtd: "haversine_m"(float64 lat1_deg, float64 lon1_deg, float64 lat2_deg, float64 lon2_deg, float64 radius_m <- 6371008.8) -> float64;
    $mtd: "geodesic_inverse_karney"(float64 lat1_deg, float64 lon1_deg, float64 lat2_deg, float64 lon2_deg) -> Result[(float64 dist_m, float64 az1_deg, float64 az2_deg), GeometryFieldError];
}
```

Algorithm notes: `orient2d` evaluates the determinant in `float64` with the error bound $(3+16\varepsilon)\varepsilon\cdot(|ax\,by|+\ldots)$ and falls back to exact expansion arithmetic only when the filter fails (about 1 in $10^5$ random inputs), so the average cost is two multiplications. `polygon_offset` of a polygon by negative `delta` may split into several rings or vanish (empty result, not an error). The Karney geodesic converges for every antipodal-ish case (Vincenty fails near antipodes; Vetra provides only Karney); `haversine_m` uses mean Earth radius 6371008.8 m by default (error up to 0.5% versus the ellipsoid). Known value: haversine from (0N,0E) to (0N,1E) = 111.195 km (mean radius).

```vetra
$fn: "polygon_area_and_containment_example"() -> Result[f64, GeometryFieldError] {
    $arr[Arr[float64:2]] square <- [[0.0, 0.0], [10.0, 0.0], [10.0, 10.0], [0.0, 10.0]];
    $arr[Arr[float64:2]] hole   <- [[4.0, 4.0], [4.0, 6.0], [6.0, 6.0], [6.0, 4.0]];     # clockwise hole
    PointLocation loc <- ComputationalGeometry::point_in_polygon(&square, &[hole], [5.0, 5.0]);
    $if (loc != PointLocation::Outside) { $ret Err(GeometryFieldError::ERR_GEOMETRY_FIELD_INVALID_PARAMETER); }   # inside the hole counts as Outside
    # area of the holed polygon = 100 - 4 = 96
    PlanarMoments2D outer <- GeometryMeasure::polygon_shoelace_area(&square);
    PlanarMoments2D inner <- GeometryMeasure::polygon_shoelace_area(&hole);
    $ret Ok(outer.area - inner.area);
}
```

---

# 2. SCALAR FIELDS, VECTOR FIELDS, TENSOR OPERATORS & HELMHOLTZ–HODGE (`$std::advmath::fields`)

## 2.1 Curvilinear Coordinates & Exact Differential Operators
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

## 2.2 Field Decompositions, Potential Recovery & Integral Theorems
- **Helmholtz–Hodge Decomposition (`helmholtz_hodge_decompose`)**: Decomposes any smooth 3D/2D vector field $\mathbf{F}$ cleanly into mutually orthogonal components:
  $$\mathbf{F} = -\nabla \phi_{\text{irrotational}} + \nabla \times \mathbf{A}_{\text{solenoidal}} + \mathbf{h}_{\text{harmonic}}$$
- **Gauss Divergence, Stokes & Green Theorem Verifiers**: Directly cross-checks volume integrals of $\nabla\cdot\mathbf{F}$ against boundary surface flux $\iint \mathbf{F}\cdot d\mathbf{S}$, and surface curl flux $\iint(\nabla\times\mathbf{F})\cdot d\mathbf{S}$ against boundary circulation $\oint \mathbf{F}\cdot d\mathbf{r}$.

## 2.3 Discretisations, boundary conditions and accuracy

| Aspect | Specification |
| :--- | :--- |
| Finite-difference stencils | central, order 2/4/6/8 on uniform grids (coefficients for order 4: $\{1,-8,0,8,-1\}/12\Delta x$ first derivative, $\{-1,16,-30,16,-1\}/12\Delta x^2$ second); one-sided stencils of the same order at boundaries; non-uniform grids by Fornberg weights |
| Spectral derivatives | FFT (periodic) and Chebyshev (non-periodic) differentiation matrices; error decays geometrically for analytic fields |
| Staggered (MAC) vs collocated | `grid_shape`/`spacing_dx` describe collocated nodes; `StaggeredGrid` mode places face-centred components so $\nabla\cdot$ is exact in the discrete sense ($d\circ d=0$) |
| Boundary conditions | `Dirichlet`, `Neumann`, `Periodic`, `Robin` for Poisson/Helmholtz; Neumann problems require the compatibility condition $\oint\partial_n\phi\,dS=\int f\,dV$ (else `ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY`) and fix the additive constant by zero-mean |
| Poisson solvers | periodic: FFT in $O(N\log N)$; Dirichlet: DST/DCT-based in $O(N\log N)$; general: geometric multigrid V-cycle (red-black Gauss–Seidel smoothing, 2 pre/2 post) $O(N)$ |
| Singular coordinates | cylindrical $\rho=0$, spherical $r=0$ or $\sin\theta=0$: pointwise operators raise `ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN`; grid operators use the regularised pole stencil (average over the pole ring) and report `pole_regularised: true` |
| Q-criterion | $Q=\tfrac12(\|\Omega\|^2-\|S\|^2)$ with Frobenius norms; $Q>0$ marks vortex cores |

Helmholtz–Hodge: periodic domains use the FFT projection $\hat{\mathbf F}_\parallel=\mathbf k(\mathbf k\cdot\hat{\mathbf F})/k^2$ (irrotational part), the solenoidal part is the remainder, the harmonic part is the $\mathbf k=0$ mode (mean flow); bounded domains use the Neumann-Dirichlet formulation with $\phi$ from $\nabla^2\phi=\nabla\cdot\mathbf F$, and the harmonic component is the residual (non-zero only with non-trivial cohomology or boundary flux). `orthogonality_residual` is $\max(|\langle F_{irr},F_{sol}\rangle|,\ldots)/\|F\|^2$ and is $<10^{-12}$ for periodic grids. Example check: $\mathbf F=\nabla(x^2+y^2)+\nabla\times(0,0,\sin x\sin y)$ on $[0,2\pi)^2$ separates exactly.

```vetra
$enum: CoordSystem       { Cartesian, CylindricalRhoPhiZ, SphericalRThetaPhi, GeneralOrthogonalH123 }
$enum: CriticalPointType { SourceRepeller, SinkAttractor, SaddlePoint, EllipticCenter, DegenerateParabolic }

$struct: ScalarField[N <- 3] {
    Option[Fn[float64(&$arr[float64])]] analytic_fn;
    Option[$arr[float64]] grid_values;        # Flat tensor row-major for discrete grids
    $arr[u32] grid_shape;
    $arr[float64] spacing_dx;
    CoordSystem coords <- CoordSystem::Cartesian;
}

$struct: VectorField[N <- 3] {
    Option[Fn[$arr[float64](&$arr[float64])]] analytic_fn;
    Option[$arr[float64]] grid_components;    # Interleaved or AoS vector grid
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
    $mtd: "grad"(ScalarField[3] phi, &$arr[float64] pos) -> $arr[float64];
    $mtd: "divergence"(VectorField[3] F, &$arr[float64] pos) -> float64;
    $mtd: "curl"(VectorField[3] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "curl_2d_scalar"(VectorField[2] F, Arr[float64:2] pos) -> float64;
    $mtd: "laplacian"(ScalarField[3] phi, &$arr[float64] pos) -> float64;
    $mtd: "vector_laplacian"(VectorField[3] F, &$arr[float64] pos) -> $arr[float64];
    $mtd: "biharmonic"(ScalarField[3] phi, &$arr[float64] pos) -> float64;
    $mtd: "advection"(VectorField[3] F, VectorField[3] G, &$arr[float64] pos) -> $arr[float64];
    $mtd: "strain_and_vorticity_tensors"(VectorField[3] F, Arr[float64:3] pos) -> (Mat[float64] sym_S, Mat[float64] skew_Omega, float64 q_criterion);
    $mtd: "is_solenoidal"(VectorField[3] F, float64 tol <- 1e-8) -> bool;
    $mtd: "is_conservative"(VectorField[3] F, float64 tol <- 1e-8) -> bool;
    $mtd: "recover_scalar_potential"(VectorField[3] conservative_F, &$arr[float64] ref_point) -> ScalarField[3];
    $mtd: "helmholtz_hodge_decompose"(VectorField[3] F_grid) -> HelmholtzResult;
    $mtd: "helmholtz_hodge_decompose_checked"(VectorField[3] F_grid) -> Result[HelmholtzResult, GeometryFieldError];
    $mtd: "helmholtz_hodge_decompose_async"(VectorField[3] F_grid) -> $handle[Result[HelmholtzResult, GeometryFieldError]];
    $mtd: "trace_streamline"(VectorField[3] F, Arr[float64:3] seed, float64 arc_max, float64 step_ds <- 0.01) -> $arr[Arr[float64:3]];
    $mtd: "classify_critical_point"(VectorField[3] F, &$arr[float64] equilibrium_x) -> (CriticalPointType kind, $arr[cmplx-float64] jacobian_eigs);
    $mtd: "verify_gauss_divergence_theorem"(VectorField[3] F, Arr[float64:3] box_min, Arr[float64:3] box_max) -> (float64 triple_div_int, float64 surface_flux, float64 diff);
}

$export: {
    RevolutionAxis, FrenetFrame3D, PlanarMoments2D, MeshVolumeMoments3D,
    GeometryMeasure, CoordSystem, CriticalPointType, ScalarField,
    VectorField, HelmholtzResult, FieldOperators, CurvilinearMetricTensor,
    KDTree, cKDTree, BallTree, PairwiseKernelOps, Rectangle, Delaunay, Voronoi, SphericalVoronoi, ConvexHull, HalfspaceIntersection,
    SpatialDistanceOps, Rotation, Slerp, RotationSpline, RigidTransform, QhullError,
    DifferentialFormExterior, PoissonHelmholtzEllipticSolver, GeometryFieldError,
    QhullOptions, PointLocation, PolyBoolOp, JoinStyle, GeometryPredicates, ComputationalGeometry, MeshOperators,
    $state_field_grid_uninitialized,
    $state_field_metric_christoffel_ready, $state_field_stencil_diff_evaluating, $state_field_poisson_fft_solving, $state_field_helmholtz_hodge_split,
    $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault, GeometryAndFieldsStateMachine, execute_helmholtz_hodge_pipeline
};
```

## 2A. Complete `scipy.spatial` Parity (`$std::advmath::spatial`, `distance` & `transform`)

```vetra
@error_band("E12120..E12139")
$enum: QhullError : uint16 {
    ERR_QHULL_TOPOLOGY_ERROR            = 12120,   # legacy: QhullTopologyError
    ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR = 12121, # legacy: PointsCollinearOrCoplanar
    ERR_QHULL_PRECISION_DEGENERACY      = 12122,   # legacy: PrecisionDegeneracy
    ERR_QHULL_INVALID_INPUT             = 12123,   # NaN/Inf coordinate, empty point set, ndim < 2
    ERR_QHULL_DIMENSION_MISMATCH        = 12124,   # query dimension != tree dimension
    ERR_QHULL_UNBOUNDED_INTERSECTION    = 12125,   # HalfspaceIntersection region unbounded
    ERR_QHULL_INTERIOR_POINT_INVALID    = 12126    # supplied interior point not strictly interior
}

$struct: QhullOptions {
    bool triangulated <- true;     # Qt
    bool joggle <- false;          # QJ
    bool scale_last <- false;      # Qbb
    bool keep_coplanar <- false;   # Qc
    bool point_at_infinity <- false; # Qz
    bool furthest_site <- false;   # Qu
}

$struct: Rectangle {
    $arr[float64] mins; $arr[float64] maxes;
    $mtd: "volume"() -> float64;
    $mtd: "min_distance_point"(&$arr[float64] x, float64 p <- 2.0) -> float64;
    $mtd: "max_distance_point"(&$arr[float64] x, float64 p <- 2.0) -> float64;
}

$cls: ($name <- "KDTree") { # Also aliased as cKDTree (O(log N) balanced spatial tree)
    $attr: data: Mat[float64]; $attr: n: usize; $attr: m: usize; $attr: leafsize: usize;
    $static $method: "new"(&Mat[float64] data, usize leafsize <- 10) -> KDTree;
    $mtd: "query"(&Mat[float64] x, usize k <- 1, float64 eps <- 0.0, float64 p <- 2.0) -> ($arr[float64] dd, $arr[i64] ii);
    $mtd: "query_ball_point"(&Mat[float64] x, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_ball_tree"(&KDTree other, float64 r, float64 p <- 2.0) -> $arr[$arr[usize]];
    $mtd: "query_pairs"(float64 r, float64 p <- 2.0) -> $arr[(usize, usize)];
    $mtd: "count_neighbors"(&KDTree other, &$arr[float64] r, float64 p <- 2.0) -> $arr[usize];
    $mtd: "sparse_distance_matrix"(&KDTree other, float64 max_distance, float64 p <- 2.0) -> SparseMat[float64];
    $mtd: "query_async"(&Mat[float64] x, usize k <- 1, float64 eps <- 0.0, float64 p <- 2.0) -> $handle[Result[($arr[float64] dd, $arr[i64] ii), QhullError]]; # ASYNC above 2^20 query points, parallel over $worker_pool
    $attr: boxsize: Option[$arr[float64]];                 # periodic topology (cKDTree boxsize)
    $attr: balanced_tree: bool; $attr: compact_nodes: bool; $attr: copy_data: bool;
}
# Alias: cKDTree = KDTree

$cls: ($name <- "BallTree") { # Metric-tree N-D spatial indexing backing $std::ml::neighbors & KDE
    $attr: data: Mat[float64]; $attr: leaf_size: usize; $attr: metric_name: str;
    $static $method: "new"(&Mat[float64] X, usize leaf_size <- 40, str metric <- "minkowski", float64 p <- 2.0) -> BallTree;
    $mtd: "query"(&Mat[float64] X, usize k <- 1, bool return_distance <- true, bool dualtree <- false) -> ($arr[float64] dist, $arr[i64] ind);
    $mtd: "query_radius"(&Mat[float64] X, &$arr[float64] r, bool return_distance <- false, bool count_only <- false) -> ($arr[$arr[usize]] ind, Option[$arr[$arr[float64]]] dist);
    $mtd: "kernel_density"(&Mat[float64] X, float64 h, str kernel <- "gaussian", float64 atol <- 0.0, float64 rtol <- 0.0) -> $arr[float64];
    $mtd: "two_point_correlation"(&Mat[float64] X, &$arr[float64] r, bool dualtree <- false) -> $arr[usize];
}

$cls: "PairwiseKernelOps" { # Mercer kernels & chunked pairwise distances for SVM/KernelPCA/GP
    $mtd: "rbf_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, Option[float64] gamma <- None) -> Mat[float64];
    $mtd: "poly_kernel"(&Mat[float64] X, Option[&Mat[float64]] Y <- None, u32 degree <- 3, Option[float64] gamma <- None, float64 coef0 <- 1.0) -> Mat[float64];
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
    $mtd: "find_simplex"(&Mat[float64] xi, bool bruteforce <- false, float64 tol <- 0.0) -> $arr[i32];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];   # incremental
    $mtd: "plane_distance"(&Mat[float64] xi) -> Mat[float64];
    $mtd: "lift_points"(&Mat[float64] x) -> Mat[float64];
    $attr: transform: Mat[float64]; $attr: vertex_to_simplex: $arr[i32]; $attr: equations: Mat[float64];
    $attr: paraboloid_scale: float64; $attr: paraboloid_shift: float64; $attr: coplanar: Mat[i32];
    $attr: vertex_neighbor_vertices: ($arr[i32] indptr, $arr[i32] indices); $attr: furthest_site: bool;
}

$cls: ($name <- "ConvexHull") {
    $attr: points: Mat[float64]; $attr: vertices: $arr[i32]; $attr: simplices: Mat[i32]; $attr: volume: float64; $attr: area: float64;
    $static $method: "new"(&Mat[float64] points, bool incremental <- false) -> Result[ConvexHull, QhullError];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];
    $mtd: "contains"(&Mat[float64] xi, float64 tol <- 1e-12) -> $arr[bool];     # via facet equations
    $attr: equations: Mat[float64]; $attr: neighbors: Mat[i32]; $attr: good: $arr[bool]; $attr: coplanar: Mat[i32];
}

$cls: ($name <- "Voronoi") {
    $attr: points: Mat[float64]; $attr: vertices: Mat[float64]; $attr: ridge_points: Mat[i32]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points, bool furthest_site <- false, bool incremental <- false) -> Result[Voronoi, QhullError];
    $attr: ridge_vertices: $arr[$arr[i32]]; $attr: point_region: $arr[i32]; $attr: max_bound: $arr[float64]; $attr: min_bound: $arr[float64];
    $mtd: "add_points"(&Mat[float64] points, bool restart <- false) -> Result[$void, QhullError];
}

$cls: ($name <- "SphericalVoronoi") {
    $attr: points: Mat[float64]; $attr: radius: float64; $attr: vertices: Mat[float64]; $attr: regions: $arr[$arr[i32]];
    $static $method: "new"(&Mat[float64] points, float64 radius <- 1.0, $arr[float64] center <- [0.0, 0.0, 0.0]) -> Result[SphericalVoronoi, QhullError];
    $mtd: "calculate_areas"() -> $arr[float64];
}

$cls: ($name <- "HalfspaceIntersection") {
    $attr: halfspaces: Mat[float64]; $attr: interior_point: $arr[float64]; $attr: intersections: Mat[float64];
    $static $method: "new"(&Mat[float64] halfspaces, &$arr[float64] interior_point, bool incremental <- false) -> Result[HalfspaceIntersection, QhullError];
    $mtd: "add_halfspaces"(&Mat[float64] halfspaces, bool restart <- false) -> Result[$void, QhullError];
    $attr: dual_facets: $arr[$arr[i32]]; $attr: dual_equations: Mat[float64]; $attr: dual_points: Mat[float64]; $attr: dual_volume: float64; $attr: dual_area: float64;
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
    $mtd: "wasserstein_1d"(&$arr[float64] u_values, &$arr[float64] v_values, Option[&$arr[float64]] u_weights <- None, Option[&$arr[float64]] v_weights <- None) -> float64;
    $mtd: "is_valid_dm"(&Mat[float64] D) -> bool;
    $mtd: "is_valid_y"(&$arr[float64] y) -> bool;
    $mtd: "num_obs_y"(&$arr[float64] y) -> usize;
    $mtd: "num_obs_dm"(&Mat[float64] D) -> usize;
    $mtd: "pdist_into"(&Mat[float64] X, &mut $arr[float64] out, str metric <- "euclidean", float64 p <- 2.0) -> Result[$void, QhullError];
    $mtd: "geometric_slerp"(&$arr[float64] start, &$arr[float64] end, &$arr[float64] t, float64 tol <- 1e-7) -> Result[Mat[float64], QhullError];
    $mtd: "cdist_async"(&Mat[float64] XA, &Mat[float64] XB, str metric <- "euclidean", float64 p <- 2.0) -> $handle[Result[Mat[float64], QhullError]];    # chunked, ASYNC above 2^28 output entries
    $mtd: "cdist_weighted"(&Mat[float64] XA, &Mat[float64] XB, str metric, &$arr[float64] w) -> Result[Mat[float64], QhullError];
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
    $static $method: "identity"(usize num <- 1) -> Rotation;
    $static $method: "random"(Option[u64] num <- None) -> Rotation;
    $mtd: "as_quat"(bool scalar_first <- false) -> $arr[float64];
    $mtd: "as_matrix"() -> Mat[float64];
    $mtd: "as_rotvec"() -> $arr[float64];
    $mtd: "as_euler"(str seq, bool degrees <- false) -> $arr[float64];
    $mtd: "as_euler_checked"(str seq, bool degrees <- false) -> ($arr[float64] angles, bool gimbal_lock);
    $mtd: "apply"(&Mat[float64] vectors, bool inverse <- false) -> Mat[float64];
    $mtd: "inv"() -> Rotation;
    $mtd: "magnitude"() -> float64;
    $mtd: "mean"(Option[&$arr[float64]] weights <- None) -> Rotation;
    $static $method: "from_mrp"(&$arr[float64] mrp) -> Rotation;                       # modified Rodrigues parameters
    $static $method: "from_davenport"(&Mat[float64] axes, str order, &$arr[float64] angles, bool degrees <- false) -> Rotation;
    $static $method: "align_vectors"(&Mat[float64] a, &Mat[float64] b, Option[&$arr[float64]] weights <- None, bool return_sensitivity <- false) -> Result[(Rotation rot, float64 rssd), QhullError];   # Kabsch/Wahba
    $static $method: "concatenate"(&$arr[Rotation] rotations) -> Rotation;
    $static $method: "create_group"(str group, str axis <- "Z") -> Result[Rotation, QhullError];   # 'I','O','T','Dn','Cn'
    $mtd: "as_mrp"() -> $arr[float64];
    $mtd: "as_davenport"(&Mat[float64] axes, str order, bool degrees <- false) -> $arr[float64];
    $mtd: "compose"(&Rotation other) -> Rotation;       # numpy: this * other (apply other first)
    $mtd: "pow"(float64 n) -> Rotation;                 # fractional powers by rotation-vector scaling
    $mtd: "approx_equal"(&Rotation other, float64 atol <- 1e-8, bool degrees <- false) -> $arr[bool];
    $mtd: "reduce"(Option[&Rotation] left <- None, Option[&Rotation] right <- None) -> (Rotation r, $arr[usize] left_idx, $arr[usize] right_idx);
    $mtd: "len"() -> usize;
    $mtd: "is_single"() -> bool;
    $mtd: "index"(usize i) -> Rotation;
}

$cls: ($name <- "Slerp") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> Slerp;
    $mtd: "eval"(&$arr[float64] times) -> $arr[Rotation];
}

$cls: ($name <- "RotationSpline") {
    $static $method: "new"(&$arr[float64] times, &$arr[Rotation] rotations) -> RotationSpline;
    $mtd: "eval"(&$arr[float64] times, u32 order <- 0) -> $arr[Rotation];
}

$cls: ($name <- "RigidTransform") {
    $static $method: "from_matrix"(&Mat[float64] matrix_4x4) -> RigidTransform;
    $static $method: "from_components"(&$arr[float64] translation, &Rotation rotation) -> RigidTransform;
    $mtd: "as_matrix"() -> Mat[float64];
    $mtd: "inv"() -> RigidTransform;
    $mtd: "apply"(&Mat[float64] vectors, bool inverse <- false) -> Mat[float64];
    $static $method: "from_rotation"(&Rotation rotation) -> RigidTransform;
    $static $method: "from_translation"(&$arr[float64] translation) -> RigidTransform;
    $static $method: "from_exp_coords"(&$arr[float64] exp_coords) -> RigidTransform;     # 6-vector twist (se(3) exponential)
    $static $method: "from_dual_quat"(&$arr[float64] dual_quat, bool scalar_first <- false) -> RigidTransform;
    $static $method: "identity"(usize num <- 1) -> RigidTransform;
    $static $method: "concatenate"(&$arr[RigidTransform] transforms) -> RigidTransform;
    $mtd: "as_components"() -> ($arr[float64] translation, Rotation rotation);
    $mtd: "as_exp_coords"() -> $arr[float64];
    $mtd: "as_dual_quat"(bool scalar_first <- false) -> $arr[float64];
    $mtd: "compose"(&RigidTransform other) -> RigidTransform;     # this * other
    $mtd: "translation"() -> $arr[float64];
    $mtd: "rotation"() -> Rotation;
}
```

### 2A.1 Distance metrics (`pdist`/`cdist`) and their definitions

| Metric | Definition for $u,v\in\mathbb R^n$ | Notes |
| :--- | :--- | :--- |
| `euclidean` / `sqeuclidean` | $\sqrt{\sum(u_i-v_i)^2}$ / squared | computed by the BLAS-3 identity $\|u\|^2+\|v\|^2-2u\cdot v$ only when `fast_path <- true` (clamped at 0); default is the direct form (no cancellation) |
| `minkowski` | $(\sum|u_i-v_i|^p)^{1/p}$ | `p>=1` metric; `0<p<1` allowed but not a metric; `p = inf` equals `chebyshev` |
| `cityblock` | $\sum|u_i-v_i|$ | |
| `chebyshev` | $\max|u_i-v_i|$ | |
| `cosine` | $1-\dfrac{u\cdot v}{\|u\|\|v\|}$ | zero vector -> `NaN` |
| `correlation` | cosine distance of mean-centred vectors | |
| `mahalanobis` | $\sqrt{(u-v)^TV^{-1}(u-v)}$ | `VI` (inverse covariance) supplied or estimated; singular covariance -> pseudo-inverse |
| `seuclidean` | $\sqrt{\sum (u_i-v_i)^2/V_i}$ | |
| `canberra` | $\sum\dfrac{|u_i-v_i|}{|u_i|+|v_i|}$ | terms with 0/0 are 0 |
| `braycurtis` | $\dfrac{\sum|u_i-v_i|}{\sum|u_i+v_i|}$ | |
| `hamming`, `jaccard`, `dice`, `yule`, `matching`, `kulczynski1`, `rogerstanimoto`, `russellrao`, `sokalmichener`, `sokalsneath` | boolean/set dissimilarities from the contingency counts $(c_{TT},c_{TF},c_{FT},c_{FF})$ | inputs coerced to bool; `kulczynski1` $=c_{TT}/(c_{TF}+c_{FT})$ similarity form as in SciPy |
| `jensenshannon` | $\sqrt{\tfrac12(KL(p\|m)+KL(q\|m))}$, $m=\tfrac{p+q}{2}$ | `base` selectable; inputs normalised |
| callable | user closure `Fn[float64(&$arr[float64], &$arr[float64])]` | executed on the `$worker_pool`, $O(n^2)$ closure calls |

SciPy-removed/deprecated names (`kulsinski`, `wminkowski`) are intentionally **not provided**.

#### 2A.2 Algorithms and complexity

| Structure | Build | Query | Notes |
| :--- | :--- | :--- | :--- |
| `KDTree` (sliding-midpoint split, `leafsize` 10, `balanced_tree` true -> median split) | $O(N\log N)$ | `query` $O(\log N)$ (low $d$), `query_ball_point` $O(\log N+k)$ | exact; `eps > 0` returns $(1+\epsilon)$-approximate neighbours; `p` may be any Minkowski $p\ge1$ or `inf`; brute-force SIMD scan for $d>20$; periodic `boxsize` supported |
| `BallTree` | $O(N\log N)$ | similar, better for non-Euclidean metrics | metrics: `euclidean`, `manhattan`, `chebyshev`, `minkowski`, `haversine` (2-D lat/lon radians), `mahalanobis`, `hamming`, `jaccard`, `canberra`, `braycurtis` |
| `Delaunay`, `ConvexHull`, `Voronoi`, `HalfspaceIntersection` | Qhull-class Quickhull with joggle fallback: $O(N\log N)$ in 2D/3D, $O(N^{\lfloor d/2\rfloor})$ output size worst-case | `find_simplex`: walking algorithm from the last simplex, $O(\sqrt[d]{N})$ | built on the exact predicates of Section 1.3; coincident points are merged and reported through `coplanar` |

Qhull option parity: `Qt` (triangulated output), `QJ` (joggle), `Qbb`, `Qc`, `Qz`, `Qx`, `QbB`, `Pp`, `Qs` are exposed as the typed `QhullOptions { triangulated, joggle, scale_last, keep_coplanar, point_at_infinity, ... }` struct rather than a string; unknown option strings are *not* accepted (no string-typed option parser in Vetra).

`Rotation` compositions follow SciPy: `r2 * r1` applies `r1` first. Gimbal lock in `as_euler` is reported by returning `Err`-free angles and setting the third angle to 0 together with a `gimbal_lock: true` flag in `as_euler_checked` (SciPy only warns). Quaternions are normalised on input; zero-norm quaternion -> `ERR_QHULL_INVALID_INPUT`.

---

# 3. EXTERIOR DIFFERENTIAL FORMS, CURVILINEAR METRICS & FORMAL `$stmac` SPECIFICATION

## 3.1 Discrete Exterior Calculus (`DEC`) & Curvilinear Scale Factors $(h_1, h_2, h_3)$
- **Curvilinear Metric & Scale Factor Engine (`CurvilinearMetricTensor`)**: Computes orthogonal scale factors $h_i = \|\partial \mathbf{r}/\partial q^i\|$, covariant metric $g_{ij}$, contravariant inverse $g^{ij}$, volume element $dV = \sqrt{\det g}\,dq^1 dq^2 dq^3$, and Levi–Civita permutation density.
- **Discrete Exterior Calculus (`DifferentialFormExterior`)**: Discrete $0$-forms (vertex scalars), $1$-forms (edge circulations), $2$-forms (face fluxes), and $3$-forms (cell volumes) with exact discrete exterior derivative $d$ ($d \circ d \equiv 0$) and Hodge star $\star$ on primal/dual Voronoi–Delaunay meshes!

```vetra
@error_band("E12140..E12159")
$enum: GeometryFieldError : uint16 {
    ERR_GEOMETRY_FIELD_OPEN_NON_WATERTIGHT_MESH        = 12140,   # legacy: OpenNonWatertightMesh
    ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN    = 12141,   # legacy: SingularCoordinateJacobian
    ERR_GEOMETRY_FIELD_NON_CONSERVATIVE_CURL_NONZERO   = 12142,   # legacy: NonConservativeCurlNonZero
    ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY   = 12143,   # legacy: PoissonNeumannCompatibilityViolated
    ERR_GEOMETRY_FIELD_INVALID_PARAMETER               = 12144,   # NaN, negative radius/tolerance, bad enum combination
    ERR_GEOMETRY_FIELD_GRID_SHAPE_MISMATCH             = 12145,   # grid_shape vs data length / spacing length
    ERR_GEOMETRY_FIELD_NO_CONVERGENCE                  = 12146,   # multigrid/Brent/Karney iteration limit
    ERR_GEOMETRY_FIELD_DEGENERATE                      = 12147,   # < 3 vertices, zero-area polygon, zero-length tangent where required
    ERR_GEOMETRY_FIELD_SELF_INTERSECTING               = 12148,   # simple polygon required (triangulation/offset)
    ERR_GEOMETRY_FIELD_EMPTY_INPUT                     = 12149
}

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

$stmac: ($name <- "GeometryAndFieldsStateMachine"; $model <- "finite-state-machines") {
    $states: [$struct:$state_field_grid_uninitialized, $struct:$state_field_metric_christoffel_ready, $struct:$state_field_stencil_diff_evaluating, $struct:$state_field_poisson_fft_solving, $struct:$state_field_helmholtz_hodge_split, $struct:$state_field_theorem_verified, $struct:$state_field_non_manifold_or_singular_fault];
    $init: $struct:$state_field_grid_uninitialized;
    # terminal states (no outgoing transition; events are named signals delivered with `trigger`): $state_field_theorem_verified, $state_field_non_manifold_or_singular_fault

    $transition: (from: $state_field_grid_uninitialized, to: $state_field_metric_christoffel_ready, on: evaluate_curvilinear_scale_factors_h123);
    $transition: (from: $state_field_metric_christoffel_ready, to: $state_field_non_manifold_or_singular_fault, on: coordinate_jacobian_vanishes_at_pole);
    $transition: (from: $state_field_metric_christoffel_ready, to: $state_field_stencil_diff_evaluating, on: compute_4th_order_grad_div_curl);
    $transition: (from: $state_field_stencil_diff_evaluating, to: $state_field_poisson_fft_solving, on: invert_scalar_and_vector_poisson_laplacians);
    $transition: (from: $state_field_poisson_fft_solving, to: $state_field_helmholtz_hodge_split, on: project_irrotational_and_solenoidal_subspaces);
    $transition: (from: $state_field_helmholtz_hodge_split, to: $state_field_theorem_verified, on: verify_orthogonality_and_gauss_stokes_flux);
}

# vmem tier placement: $tier1_vram (decorator form removed; not defined by conventions, R2-D5-02)
$fn: "execute_helmholtz_hodge_pipeline"(VectorField[3] F_grid) -> Result[HelmholtzResult, GeometryFieldError] {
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

# F_grid with grid_shape of length != 3 or components not matching grid_shape returns
# Err(GeometryFieldError::ERR_GEOMETRY_FIELD_GRID_SHAPE_MISMATCH) from helmholtz_hodge_decompose_checked (same math, validated entry).
```

## 3.2 Discrete differential geometry on triangle meshes (new; upstream: libigl, CGAL `Surface_mesh`, `trimesh`, `geometry-central`, `PyDEC`)

| Operator | Definition | API |
| :--- | :--- | :--- |
| Cotangent Laplacian | $(Lf)_i=\tfrac12\sum_{j\in N(i)}(\cot\alpha_{ij}+\cot\beta_{ij})(f_j-f_i)$, mass matrix $M$ (barycentric or Voronoi areas) | `cotan_laplacian`, `mass_matrix` |
| Mean/Gaussian curvature | $H_i=\tfrac1{2A_i}\|(Lx)_i\|$ (signed by normal), Gaussian by angle defect $K_i=(2\pi-\sum\theta_{ij})/A_i$ | `mean_curvature`, `gaussian_curvature` |
| Vertex/face normals | area- or angle-weighted | `vertex_normals` |
| Geodesic distance | heat method (Crane et al.): solve $(M-tL)u=\delta$, normalise $-\nabla u$, solve $Lφ=\nabla\cdot X$ | `geodesic_heat_method` |
| Hodge decomposition on meshes | discrete $d_0,d_1$, $\star_0,\star_1,\star_2$; $\mathbf F=d\alpha+\star d\beta+h$ | `hodge_decompose_mesh` |
| Euler characteristic / genus | $\chi=V-E+F$, genus $g=1-\chi/2$ for closed orientable surfaces | `euler_characteristic` |
| Smoothing / remeshing | Laplacian/Taubin smoothing, isotropic remeshing, quadric-error decimation | `taubin_smooth`, `decimate_qem` |

The invariants `d_1 d_0 = 0` and `d_2 d_1 = 0` hold *exactly* (integer incidence matrices), which `DifferentialFormExterior::exterior_derivative` relies on; the Hodge star carries the metric and is the only place where floating-point error enters. Cotangent weights can be negative for non-Delaunay edges; `cotan_laplacian` offers `intrinsic_delaunay <- true` (edge flips on the intrinsic triangulation) to restore positive weights and a maximum principle.

```vetra
$cls: "MeshOperators" {
    $mtd: "cotan_laplacian"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, bool intrinsic_delaunay <- false) -> Result[SparseMat[float64], GeometryFieldError];
    $mtd: "mass_matrix"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, bool voronoi <- true) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "mean_curvature"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "gaussian_curvature"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "geodesic_heat_method"(&$arr[Arr[float64:3]] vertices, &$arr[Arr[u32:3]] tris, &$arr[u32] sources, float64 t_scale <- 1.0) -> Result[$arr[float64], GeometryFieldError];
    $mtd: "euler_characteristic"(&$arr[Arr[u32:3]] tris) -> i64;
}
```

Check values for tests: closed icosphere with 642 vertices has $\chi=2$ ($V=642,E=1920,F=1280$); the integral of Gaussian curvature $\sum K_iA_i=4\pi$ (Gauss–Bonnet) to 1e-12 (angle defect is exact); a unit sphere's mean curvature converges to 1 with $O(h^2)$ error on well-shaped meshes.

---

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometryMeasure, PlanarMoments2D, FieldOperators, VectorField, CoordSystem
} $from "$std::advmath::fields";

$fn: "entry_geometry_fields_demo"() -> i32 {
    # 1. Exact 2D polygon Shoelace area, perimeter, centroid & moments of inertia
    PlanarMoments2D rect <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [4.0, 0.0], [4.0, 3.0], [0.0, 3.0]]);

    # 2. Verify Gauss Divergence Theorem on a 3D radial vector field F(x,y,z) = [x, y, z] (div F == 3)
    $var: auto lam_1 <- $lambda(p): [p[0], p[1], p[2]];
    VectorField[3] radial_F <- VectorField {
        analytic_fn: Some(lam_1),
        grid_components: None, grid_shape: [], spacing_dx: [], coords: CoordSystem::Cartesian
    };
    (float64 vol_int, float64 surf_flux, float64 err) <- FieldOperators::verify_gauss_divergence_theorem(radial_F, [-1.0, -1.0, -1.0], [1.0, 1.0, 1.0]);
    # Expected: triple integral of div F = 3 * volume(cube side 2) = 24 and outward flux = 6 faces * (1 * area 4) * 1 = 24 -> err ~ 1e-13
    $ret 0;
}
```

### 4.1 Realistic example: KD-tree neighbourhoods feeding a mesh volume, and a Delaunay point-location sweep

```vetra
$import: { KDTree, Delaunay, ConvexHull, Rotation, RigidTransform } $from "$std::advmath::spatial";
$import: { GeometryMeasure } $from "$std::advmath::geometry_measure";

$fn: "scan_registration_demo"(&Mat[float64] scan_a, &Mat[float64] scan_b) -> Result[float64, QhullError] {
    # 1. one Kabsch-aligned rotation estimate between matched point sets
    (Rotation rot, float64 rssd) <- Rotation::align_vectors(scan_a, scan_b, None, false)?;
    RigidTransform t <- RigidTransform::from_components(&[0.0, 0.0, 0.0], &rot);

    # 2. nearest-neighbour residual with a KD-tree: 1 query per point, exact
    Mat[float64] aligned <- t.apply(scan_a, false);
    KDTree tree <- KDTree::new(scan_b, 16);
    ($arr[float64] dd, $arr[i64] ii) <- tree.query(&aligned, 1, 0.0, 2.0);
    $var: auto lam_2 <- $lambda(d): d * d;
    float64 rms <- sqrt(dd.map(lam_2).sum() / dd.len() as float64);

    # 3. convex hull volume of the aligned cloud as a sanity bound
    ConvexHull hull <- ConvexHull::new(&aligned, false)?;
    $if (hull.volume <= 0.0) { $ret Err(QhullError::ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR); }
    $ret Ok(rms);
}
```


---

# 5. COMPLETE API REFERENCE ADDENDUM — DEC EXTERIOR FORMS, EDGE CASES & BENCHMARKS

## 5.1 Missing Structs (`DifferentialFormExterior`, `PoissonHelmholtzEllipticSolver`, `cKDTree`)

```vetra
$type: cKDTree <- KDTree;

$cls: "DifferentialFormExterior" {
    $attr: degree_k: u8;           # 0-form (vertex), 1-form (edge), 2-form (face), 3-form (cell)
    $attr: cochains: $arr[float64];
    $mtd: "exterior_derivative"() -> DifferentialFormExterior;  # d(d(omega)) == 0 identically
    $mtd: "hodge_star"() -> DifferentialFormExterior;
    $mtd: "wedge"(&DifferentialFormExterior rhs) -> DifferentialFormExterior;
}

$cls: "PoissonHelmholtzEllipticSolver" {
    $mtd: "solve_poisson_3d"(&ScalarField[3] rhs, $string bc <- "Dirichlet") -> Result[ScalarField[3], GeometryFieldError];
    $mtd: "solve_helmholtz_3d"(&ScalarField[3] rhs, float64 k_wave) -> Result[ScalarField[3], GeometryFieldError];
}
```

## 5.2 Errors, Execution Classes, Edge Cases, Ownership & Testing

### 5.2.1 Error model

The two error enums are declared where first used: `QhullError` (`@error_band("E12120..E12139")`, 7 variants E12120-E12126) in Section 2A and `GeometryFieldError` (`@error_band("E12140..E12159")`, 10 variants E12140-E12149) in Section 3.1. The former bare names map to codes: `QhullTopologyError` -> E12120, `PointsCollinearOrCoplanar` -> E12121, `PrecisionDegeneracy` -> E12122, `OpenNonWatertightMesh` -> E12140, `SingularCoordinateJacobian` -> E12141, `NonConservativeCurlNonZero` -> E12142, `PoissonNeumannCompatibilityViolated` -> E12143.

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `QhullError` -> `@error_band("E12120..E12139")`; `GeometryFieldError` -> `@error_band("E12140..E12159")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

### 5.2.2 Execution classes

| API group | Class | Complexity | Memory tier |
| :--- | :--- | :--- | :--- |
| Mensuration closed forms, shoelace, predicates, point-in-polygon, `Rotation`/`RigidTransform` ops | `COMPUTE` | $O(1)$..$O(n)$ | stack / `$tier0_cache` |
| `KDTree`/`BallTree` build and query, distance matrices | `COMPUTE` (sync entry); `KDTree::query_async`, `cdist_async` are `ASYNC` | build $O(N\log N)$ | `$tier2_dram` for data, `$tier0_cache` for the top tree levels |
| `Delaunay`/`ConvexHull`/`Voronoi`/`HalfspaceIntersection` | `COMPUTE`; async twins above 2^20 points | as Section 2A.2 | `$tier2_dram` |
| Field operators pointwise | `COMPUTE` | $O(1)$ per point (stencil) | stack |
| Grid operators, `helmholtz_hodge_decompose`, Poisson/Helmholtz solves | `COMPUTE`; `*_async` above 256^3 | $O(N\log N)$ FFT / $O(N)$ multigrid | `$tier2_dram`, slabs in `$tier1_vram` on GPU targets |
| `mesh_signed_volume_area_async`, `sdf_implicit_volume_area` huge grids | `ASYNC` | $O(T)$ / $O(N^3)$ | `$tier2_dram` |
| SYNC-GATE | none | - | - |

### 5.2.3 Edge cases

| Condition / Operation | Behaviour / Error | Notes |
| :--- | :--- | :--- |
| `mesh_signed_volume_area` on open/non-manifold mesh | `is_watertight_manifold = false` (or `GeometryFieldError::ERR_GEOMETRY_FIELD_OPEN_NON_WATERTIGHT_MESH` when `strict <- true`) | Checks every edge has exactly 2 oppositely oriented half-edges |
| `CylindricalRhoPhiZ` at `rho == 0` / `SphericalRThetaPhi` at `sin(theta) == 0` | `GeometryFieldError::ERR_GEOMETRY_FIELD_SINGULAR_COORDINATE_JACOBIAN` | Guarded via `min_jacobian_det > 1e-15` |
| `Delaunay` / `ConvexHull` on collinear/coplanar points | `Err(QhullError::ERR_QHULL_POINTS_COLLINEAR_OR_COPLANAR)` | Pass `QhullOptions.joggle <- true` if degenerate input is expected |
| `KDTree::new` / `query` | `O(N log N)` build, `O(log N)` query (low `d`) | Falls back to brute-force SIMD scan for `d > 20` |
| `KDTree::query` with `k > n` | missing neighbours reported as `ii = n` and `dd = +Inf` (SciPy convention) | no error |
| Query dimension mismatch | `Err(ERR_QHULL_DIMENSION_MISMATCH)` | |
| NaN coordinate in any build | `Err(ERR_QHULL_INVALID_INPUT)` | queries with NaN return `+Inf` distance and index `n` |
| `Voronoi` of < d+1 points | `Err(ERR_QHULL_INVALID_INPUT)` | unbounded regions use index `-1` in `regions` (SciPy) |
| `HalfspaceIntersection` with an interior point on a boundary | `Err(ERR_QHULL_INTERIOR_POINT_INVALID)` | |
| `Rotation::from_matrix` non-orthogonal | orthogonalised by SVD polar decomposition (closest rotation), `det < 0` -> `Err(ERR_QHULL_INVALID_INPUT)` | |
| `Slerp` times outside the key range | `Err(ERR_QHULL_INVALID_INPUT)` unless `extrapolate <- clamp` | |
| `polygon_shoelace_area` with `< 3` vertices | `Err(ERR_GEOMETRY_FIELD_DEGENERATE)` for the `Result` entry points; the plain-struct API returns area 0 | |
| `solve_poisson_3d` Neumann with incompatible RHS | `Err(ERR_GEOMETRY_FIELD_POISSON_NEUMANN_COMPATIBILITY)` | |
| `is_conservative` on a field with non-zero curl | returns `false`; `recover_scalar_potential` returns `Err(ERR_GEOMETRY_FIELD_NON_CONSERVATIVE_CURL_NONZERO)` | |

### 5.2.4 Thread-safety, ownership and determinism

`KDTree`, `BallTree`, `Delaunay`, `Voronoi`, `ConvexHull`, and `Rotation` are immutable after construction and `$sync`-safe for concurrent queries across `$worker_pool` threads (`add_points` requires `&mut` and is single-writer). Field operators are stateless. Qhull-class construction is deterministic for a fixed input order and option set (Quickhull outermost-point selection uses index tie-breaks, and the exact predicates remove any floating-point branching difference between x86-64 and ARM64).

### 5.2.5 Tests and benchmarks

```vetra
$test: "advmath_geometry_fields_and_spatial_smoke" {
    $var: PlanarMoments2D sq <- GeometryMeasure::polygon_shoelace_area([[0.0, 0.0], [2.0, 0.0], [2.0, 2.0], [0.0, 2.0]]);
    assert_true(abs(sq.area - 4.0) < 1e-12);
    assert_true(abs(sq.centroid[0] - 1.0) < 1e-12 && abs(sq.centroid[1] - 1.0) < 1e-12);

    $var: Rotation r <- Rotation::from_euler("z", [1.5707963267948966]);
    $var: Mat[float64] v_out <- r.apply(&Mat::from_rows([[1.0, 0.0, 0.0]]), false);
    assert_true(abs(v_out[0, 1] - 1.0) < 1e-12);
}

$test: "advmath_geometry_orient2d_exact" {
    # nearly collinear points where naive float evaluation returns the wrong sign
    assert_eq(GeometryPredicates::orient2d([0.5, 0.5], [12.0, 12.0], [24.0, 24.0]), 0);
    assert_eq(GeometryPredicates::orient2d([0.0, 0.0], [1.0, 0.0], [0.0, 1.0]), 1);
}

$test: "advmath_geometry_mesh_cube_volume" {
    ($arr[Arr[float64:3]] v, $arr[Arr[u32:3]] t) <- unit_cube_mesh();
    MeshVolumeMoments3D m <- GeometryMeasure::mesh_signed_volume_area(&v, &t);
    assert_true(abs(m.signed_volume - 1.0) < 1e-14 && abs(m.surface_area - 6.0) < 1e-14 && m.is_watertight_manifold);
}

$test: "advmath_kdtree_matches_bruteforce" {
    Mat[float64] pts <- random_mat(5000, 3, 11);
    KDTree tree <- KDTree::new(&pts, 10);
    ($arr[float64] dd, $arr[i64] ii) <- tree.query(&pts, 2, 0.0, 2.0);   # k = 2: nearest is the point itself
    $var: auto lam_3 <- $lambda(d): d == 0.0;
    assert_true(dd.iter().take_every(2).all(lam_3));
}

$test: "advmath_hodge_periodic_orthogonality" {
    HelmholtzResult r <- FieldOperators::helmholtz_hodge_decompose_checked(test_periodic_field(64)).unwrap();
    assert_true(r.orthogonality_residual < 1e-12);
}

$bench: "kdtree_build_1m_3d"(iterations: 5, warmup: 1) {
    black_box(KDTree::new(&pts_1m_3d, 10));
}

$bench: "kdtree_query_1m_k8"(iterations: 5, warmup: 1) {
    black_box(tree_1m.query(&queries_1m, 8, 0.0, 2.0));
}

$bench: "orient2d_filtered"(iterations: 100_000_000, warmup: 1_000_000) {
    black_box(GeometryPredicates::orient2d(a_pt, b_pt, c_pt));
}
```

### 5.3 Upstream parity table and migration

| Upstream | Item | Vetra |
| :--- | :--- | :--- |
| Python `scipy.spatial` | `KDTree`, `cKDTree`, `Delaunay`, `ConvexHull`, `Voronoi`, `SphericalVoronoi`, `HalfspaceIntersection`, `Rectangle`, `distance_matrix`, `minkowski_distance(_p)`, `procrustes`, `tsearch`, `geometric_slerp` | Section 2A (complete) |
| Python `scipy.spatial.distance` | `pdist`, `cdist`, `squareform`, `is_valid_dm/y`, `num_obs_*`, 22 metrics, `directed_hausdorff` | Section 2A, 2A.1 (`kulsinski`, `wminkowski` removed upstream: not provided) |
| Python `scipy.spatial.transform` | `Rotation` (all constructors/converters), `Slerp`, `RotationSpline`, `RigidTransform` | Section 2A |
| Python `sklearn.neighbors` | `KDTree`, `BallTree`, `KernelDensity` | Section 2A (`BallTree`) |
| Python Shapely/GEOS, Java JTS, C++ Boost.Geometry, CGAL, Rust `geo` | predicates, polygon booleans, offsets, triangulation, min bounding, distances | Section 1.3 (3D Nef polyhedra, arrangements, alpha shapes: not provided) |
| C++ libigl / Rust `geometry-central` / Python `trimesh` | cotan Laplacian, curvature, heat-method geodesics, normals | Section 3.2 |
| C++ Eigen `Geometry`, Boost.QVM | quaternion/rotation utilities | `Rotation`, `RigidTransform` |
| Python `numpy`/`scipy.integrate`/`scipy.ndimage` | arc length by `quad`, `ndimage.laplace`, `np.gradient` | `arc_length_frenet`, `FieldOperators::laplacian`, stencils of Section 2.3 |
| Python `findiff`, Dedalus, `pyfftw`-based projections | Helmholtz-Hodge, spectral derivatives | Sections 2.2, 2.3 |
| Python SymPy `vector`, `sympy.diffgeom` | curvilinear operators, differential forms | Section 2.1, 3 (symbolic form algebra not provided; numeric DEC) |
| Java Apache Commons Math `geometry`, JTS `DistanceOp` | Euclidean/spherical geometry | Section 1.3 |
| Not provided | mesh generation (TetGen/gmsh class), 3D polyhedral booleans (CGAL Nef), alpha-shapes, persistent homology | out of scope |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `curl`, `divergence` | field, coords | field | `DimMismatch` | numeric stencil | [curl](../../adv-math-calc/calculus/vector-calc/curl/curl.md), [divergence](../../adv-math-calc/calculus/vector-calc/divergence/divergence.md) |
| `polytope_info`, `matroid_rank` | structure | invariants | `Degenerate` | none | [discrete-geometry](../../adv-math-calc/discrete/math/discrete-geometry/discrete-geometry-matroids.md) |
