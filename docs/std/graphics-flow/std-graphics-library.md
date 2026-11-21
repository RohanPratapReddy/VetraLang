# STANDARD COMPUTER GRAPHICS, GEOMETRY, RENDERING & ANIMATION LIBRARY ($std::graphics)

- **NOTE**: This specification defines the complete **Standard Graphics Library** (`$std::graphics`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.graphics" get .` or `$import: $std::graphics;`).
- **NOTE**: `$std::graphics` covers end-to-end 2D/3D graphics math & colorimetry, **Bézier/Hermite/Catmull-Rom/B-Spline/NURBS curves & surfaces**, **2D/3D rasterization (Bresenham, Wu, winding fill, MSDF, Pineda tiled triangle rasterizer, Reverse-Z, Hi-Z, MSAA/FXAA/TAA, anisotropic mipmapping)**, **Marching Squares / Marching Cubes / Dual Contouring (QEF) / Surface Nets & CSG**, **SAH/SIMD Packet BVH ray tracing & SDF sphere tracing**, **Monte Carlo physically based path tracing (GGX VNDF, Disney Principled BSDF, MIS, NEE, BDPT, ReSTIR DI/GI, Sobol-Owen/Blue Noise, Henyey-Greenstein volumetrics, Hero-Wavelength spectral, SVGF À-Trous denoiser, ACES/AgX tone mapping)**, **NVIDIA DLSS (Super Resolution, DLAA, Ray Reconstruction, Transformer & CNN presets, OFA Multi-Frame Gen, Tensor/RT Cores, Reflex 1/2, G-SYNC) & AMD FSR 2/3.1/4 ML (WMMA AI Matrix Cores, Async Compute Optical Flow, AFMF 2, Anti-Lag 2, FreeSync VRR) hardware capabilities + Variable Frame Generation (`VariableFrameGenerator`)**, **keyframe/skeletal/IK/spring/procedural-noise/XPBD animation**, and **mesh processing & `$std::disp` / `$std::$file:media` frame export**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution & errors)**: CPU kernels are `COMPUTE` on `$worker_pool` lanes; GPU submission, readback, presentation, upscalers and file I/O are `ASYNC` (`$handle[Result[T, GraphicsError]]`); there is no `SYNC-GATE` (Section 11.1). All errors are `GraphicsError` (`@error_band("E11040..E11059")`, Section 11.2). Contents: 1-10 original specification; 11 execution & errors; 12 2D canvas & images; 13 GPU RHI & render graph; 14 math/texture/mesh-I/O completion; 15 addendum.

---

# 1. ARCHITECTURE, `$default` REGISTRATION & SUB-NAMESPACE LAYOUT

`$std::graphics` sits cleanly atop `$std::math` (`Mat4x4`, trig), the [`$std::linalg`](../math/std-matrix-tensor-library.md) package (vectors, $SE(3)$ rigid/projective transforms, Bernstein polynomials, SVD/QR), the [`$std::advmath`](../math/std-advanced-math-library.md) package (`geometry_measure` mesh volume/area, `fields` curl/divergence/streamlines, `Sobol` QMC), [`$std::science`](../science/std-physics-library.md) (`kinematics`/`rotational` rigid bodies, `optics` Snell/Fresnel/dispersion/ray-matrices), [`$std::transforms`](../math/std-transforms-library.md) (`FFT`/`DCT`/`MDCT`/`DWT`/Hilbert/Radon), `$std::simd` (`f32x4`..`f32x16`), and `$vmem` (`$tier0_cache` / `$tier1_vram` / `$tier2_dram`), driving tiled `$pl` / `$pipeline` render graphs and outputting directly to `$std::disp` surfaces, [`$std::devtools::gui`](../devtools/base/std-devtools-gui-library.md) live inspectors/SSIM snapshots, or `$std::$file:media` image/video codecs:

```text
+---------------------------------------------------------------------------------------------------+
|  $std::graphics Render & Geometry Pipeline ($default Scope -> CPU $simd / GPU $tier1_vram / $pl)   |
|                                                                                                   |
|  [Curves/Splines/NURBS] ──> [Tessellation / Mesh (Subdiv, QEM, MikkTSpace)]                       |
|  [CSG / Scalar Fields]  ──> [Marching Squares / Marching Cubes / QEF Dual Contouring]             |
|  [Skeletal/IK/Particles]──> [Keyframe F-Curves / DQS Skinning / FABRIK / XPBD Solver]             |
|                                      │                                                            |
|                ┌─────────────────────┴──────────────────────┐                                     |
|                ▼                                            ▼                                     |
|   [Rasterizer Backend]                         [Ray / Path Tracing Backend]                       |
|   • Pineda 2x2 Quad Tiled                      • Binned SAH BVH & 8-Wide SIMD MBVH                |
|   • Reverse-Z + Hi-Z + Stencil                 • GGX VNDF + Disney BSDF + MIS + NEE + ReSTIR      |
|   • MSDF / Bilinear / Anisotropic Mips         • Sobol-Owen + Volumetrics + Hero Spectral         |
|   • MSAA 4x/8x, FXAA, TAA                      • SVGF / À-Trous Wavelet Denoiser                  |
|                └─────────────────────┬──────────────────────┘                                     |
|                                      ▼                                                            |
|       [NVIDIA Tensor/OFA/Reflex | AMD WMMA/AsyncFlow/AntiLag2 -> DLSS / FSR4 + Variable Frame Gen] |
|       [FrameBuffer RGBA16F/32F -> ACES/AgX Tone Map + Paced Flip Metering -> $std::disp / Media]    |
+---------------------------------------------------------------------------------------------------+
```

| Sub-Namespace | Primary Responsibilities | Memory / Compute Binding |
| :--- | :--- | :--- |
| **`$std::graphics::math`** | `Vec2`/`Vec3`/`Vec4`, `Quat`, `Ray`, `AABB`, `OBB`, `Sphere`, `Frustum`, camera matrices, color spaces (`LinearRgb`, `sRGB`, `Oklab`, `HSV`, `Spectral`) | SIMD Regs / L1 Cache |
| **`$std::graphics::curves`** | Linear/Quad/Cubic/Rational **Bézier**, **De Casteljau**, Bernstein basis, curvature/arc-length LUT, **Hermite**, **Catmull-Rom**, **B-Spline & NURBS**, **Euler/Clothoid** | `$tier0_cache` / Stack |
| **`$std::graphics::raster`** | **Bresenham**, **Xiaolin Wu** AA, winding polygon fill, **SDF/MSDF**, tiled **Pineda** triangle rasterizer (top-left rule), perspective barycentrics, **Reverse-Z**, **Hi-Z**, **MSAA/FXAA/TAA**, mipmap anisotropic sampler | `$tier0_cache` / `$tier1_vram` |
| **`$std::graphics::isosurface`** | **Marching Squares** (asymptotic decider), **Marching Cubes** (256-case TriTable + vertex weld), **Dual Contouring (QEF)**, **Surface Nets**, CSG smooth booleans, sparse voxel brick grids | `$tier2_dram` / `$worker_pool` |
| **`$std::graphics::raytrace`** | **Binned SAH BVH**, **SIMD Packet MBVH**, watertight **Möller–Trumbore / Woop** ray-triangle, Kay–Kajiya slab, **SDF Sphere Tracing**, **Whitted Ray Tracer** | `$tier1_vram` / `$tier0_cache` |
| **`$std::graphics::pathtrace`** | **Monte Carlo Rendering Eq**, **GGX VNDF**, **Disney Principled BSDF**, **MIS**, **NEE**, **BDPT**, **ReSTIR DI/GI**, **Russian Roulette**, **Halton/Sobol-Owen/PMJ02/Blue Noise**, **Henyey-Greenstein** media, **Hero Spectral**, **SVGF À-Trous** | `$tier1_vram` / MIME `$pl` |
| **`$std::graphics::anim`** | F-Curves, 30+ Easings, analytical **RK4/Semi-Implicit Spring**, **SLERP/NLERP/DQS/LBS** skinning, **FABRIK / CCD / 2-Bone IK**, Morph Targets, **Perlin/Simplex/Worley/Curl FBM**, Particles & **XPBD Cloth**, `$stmac` blend tree | `$tier0_cache` / `$tier2_dram` |
| **`$std::graphics::mesh`** | `IndexedMesh`, Half-Edge, **Loop / Catmull-Clark** subdivision, Ear-Clipping & **Delaunay** triangulation, **QEM Decimation**, **MikkTSpace** tangents, UV atlas, `.obj`/`.ply`/`.stl`/`.gltf`/`.glb` | `$tier2_dram` / `$vmem` mmap |
| **`$std::graphics::render`** | `FrameBuffer[T]`, G-Buffer, **ACES Filmic / AgX / Reinhard / Neutral** tone mapping, dithered 8-bit export, `$std::disp` swapchain & `$std::$file:media` frame bridge | `$tier1_vram` / DMA |
| **`$std::graphics::hwcaps`** | Runtime/compile-time GPU introspection: **NVIDIA** (Tensor/RT/OFA/FlipMetering/Reflex 1-2/G-SYNC) & **AMD** (WMMA AI Matrix/RayAccel/AsyncCompute/Anti-Lag 2/AFMF 2/FreeSync LFC) | `$pu` / PCIe / Driver Query |
| **`$std::graphics::upscale`** | **DLSS** (SR, DLAA, Transformer/CNN, Ray Reconstruction, OFA MFG), **FSR 2/3.1/4 ML** (`WMMA` + `RCAS`), **Variable Frame Generator** (`N = 0..3` adaptive VRR pacing + HUD composition) | `$tier1_vram` / Async Queue |

### Ingestion & Coordinate Conventions
- **Coordinate System**: Right-handed Y-up world space by default (`+X` right, `+Y` up, `-Z` forward), reverse-Z clip space `[1, 0]` (`PerspectiveProjection::ReverseZInfiniteFar`) for maximum 32-bit float depth precision.
```vetra
at $env:$path::$default <- "std.graphics" get .
at $env:$path::$default <- "std.graphics.curves" get { "CubicBezier2", "CubicBezier3", "NurbsCurve" }
at $env:$path::$default <- "std.graphics.pathtrace" get { "PathTracerPipeline", "DisneyPrincipledMaterial", "SvgfDenoiser" }
```

---

# 2. CORE GRAPHICS MATH, COLORIMETRY & BOUNDING PRIMITIVES (`$std::graphics::math`)

## 2.1 SIMD-Aligned Vectors, Quaternions, Rays & Bounds
```vetra
$struct: Vec2 { float32 x; float32 y; }
$struct: Vec3 { float32 x; float32 y; float32 z; }

@align(16)
$struct: Vec4 { float32 x; float32 y; float32 z; float32 w; }

@align(16)
$struct: Quat { float32 x; float32 y; float32 z; float32 w; }

$struct: Ray {
    Vec3 origin;
    Vec3 dir;                   # Unit vector
    Vec3 inv_dir;               # Precomputed 1.0 / dir for branchless slab intersection
    float32 t_min;
    float32 t_max;
}

@align(16)
$struct: AABB {
    Vec3 min;
    Vec3 max;
    $fn:"surface_area"() -> float32;
    $fn:"grow"(Vec3 pt) -> void;
    $fn:"union_box"(AABB a, AABB b) -> AABB;
}

$struct: OBB    { Vec3 center; Vec3 half_extents; Quat orientation; }
$struct: Sphere { Vec3 center; float32 radius; }
$struct: Frustum{ Arr[Vec4:6] planes; }   # Left, Right, Bottom, Top, Near, Far
```

## 2.2 Color Spaces & Transform Builders
- **`LinearRgb` / `LinearRgba`**, **`SrgbColor8`** (IEC 61966-2-1 gamma curve), **`Oklab` / `Oklch`** (perceptually uniform interpolation for gradients & animations), **`HsvColor`**, **`SpectralSample`** (hero wavelength `[380nm..780nm]` CIE XYZ conversion).
- **`look_at_rh(Vec3 eye, Vec3 center, Vec3 up) -> Mat4x4`**
- **`perspective_reverse_z(float32 fov_y_rad, float32 aspect, float32 z_near) -> Mat4x4`** (infinite far plane, `near -> 1.0`, `inf -> 0.0`)
- **`orthographic_rh_zo(float32 left, float32 right, float32 bottom, float32 top, float32 z_near, float32 z_far) -> Mat4x4`**

---

# 3. PARAMETRIC CURVES, SPLINES & NURBS SURFACES (`$std::graphics::curves`)

## 3.1 Bézier Curves (Linear, Quadratic, Cubic & Rational)
- **De Casteljau Recursive Evaluation**: Numerically stable at arbitrary $t \in [0, 1]$ without catastrophic cancellation, plus exact **`split(float32 t) -> (Self, Self)`** at inflection/extrema points.
- **Exact Analytical Calculus**: First derivative $B'(t)$ (tangent), second derivative $B''(t)$ (curvature $\kappa(t)$ & Frenet-Serret / Bishop rotation-minimizing frames), and bounding box via quadratic derivative roots $B'_x(t)=0, B'_y(t)=0$.
- **Arc-Length Parameterization (`ArcLengthTable`)**: Gauss-Legendre 5-point quadrature + binary-search/Newton inversion mapping uniform arc length $s \in [0, L]$ to curve parameter $t(s)$ for constant-speed path animation!
- **Adaptive Flatness Flattening (Wang's Formula & Hain-et-al.)**: Converts cubics directly into piecewise line segments or quadratic segments within sub-pixel Hausdorff error $\epsilon$ (e.g., `0.1px`).

```vetra
$struct: CubicBezier2 {
    Vec2 p0; Vec2 p1; Vec2 p2; Vec2 p3;

    $fn:"eval"(float32 t) -> Vec2;                  # Exact De Casteljau
    $fn:"derivative"(float32 t) -> Vec2;            # 3*((1-t)^2(p1-p0) + ...)
    $fn:"second_derivative"(float32 t) -> Vec2;
    $fn:"curvature"(float32 t) -> float32;
    $fn:"split"(float32 t) -> (CubicBezier2, CubicBezier2);
    $fn:"tight_aabb"() -> AABB;
    $fn:"build_arc_length_lut"(u32 steps <- 64) -> ArcLengthTable;
    $fn:"flatten"(float32 tolerance_px <- 0.25) -> $list[Vec2];
}

$struct: CubicBezier3   { Vec3 p0; Vec3 p1; Vec3 p2; Vec3 p3; }
$struct: RationalBezier3{ Arr[Vec4:4] homogeneous_ctrl_pts; }  # Exact conics/circles via weights w
$struct: HermiteSpline3 { $list[Vec3] positions; $list[Vec3] tangents; }
$struct: CatmullRomSpline3 { $enum: ParamMode { Uniform, Centripetal, Chordal }; $list[Vec3] points; float32 alpha; }
```

## 3.2 B-Splines, NURBS & Parametric Surfaces
- **B-Spline & NURBS (`NurbsCurve3`, `NurbsSurface3`)**: Arbitrary degree $p$, non-uniform clamped/periodic knot vector, **Cox–de Boor** recursive basis evaluation, **Boehm knot insertion**, degree elevation, and exact conic representation (`w_i > 0`).
- **Bicubic Bézier & NURBS Surfaces**: Evaluates position $S(u, v)$, partial derivatives $S_u, S_v$, exact surface normal $N = \text{normalize}(S_u \times S_v)$, Gaussian/Mean curvature, and adaptive crack-free GPU/CPU tessellation factors.
- **Euler / Clothoid Spirals (`Clothoid2`)**: Curvature varying linearly with arc length $\kappa(s) = \kappa_0 + \kappa' s$ for G2-continuous highway/rail/motion camera paths via Fresnel $C(s), S(s)$ integrals.

---

# 4. 2D/3D RASTERIZATION, SDF/MSDF & TEXTURE FILTERING (`$std::graphics::raster`)

## 4.1 2D Vector, Line & Polygon Rasterization
- **Line Rasterizers**: Exact integer **Bresenham** midpoint line/circle/ellipse algorithm + sub-pixel **Xiaolin Wu** distance-weighted anti-aliased lines + wide rounded/square/butt stroke caps & miter/bevel/round joins.
- **Polygon Scanline Fill (`WindingRule::NonZero | EvenOdd`)**: Active Edge Table (AET) scanline sweep with analytical vertical/horizontal $N\times$ coverage masks (`AnalyticCoverageMask`) for crisp vector shapes and Bézier paths.
- **Analytical SDF & MSDF (Multi-Channel Signed Distance Field)**: Generates resolution-independent GPU/SIMD contour textures using edge-coloring (`red`, `green`, `blue` channels preserving sharp corners under `median(r, g, b)` reconstruction) + screen-space `fwidth` anti-aliasing and outline/glow/drop-shadow effects.

## 4.2 3D Software & Tiled GPU Triangle Rasterizer (Pineda / Bin-Tiled)
- **Tile Binning Architecture ($8\times8$ / $16\times16$ pixel tiles, `$worker_pool` parallel)**:
  1. Vertex Stage + **Sutherland-Hodgman** frustum clipping against near/far/side planes + perspective divide ($1/w$).
  2. Screen-space **Half-Space Edge Functions**:
     $$E_{01}(x, y) = (y_0 - y_1)x + (x_1 - x_0)y + x_0 y_1 - x_1 y_0$$
     Evaluated in **$2\times2$ SIMD quads** (`f32x4` step increments $\Delta_x, \Delta_y$) with strict **Top-Left Fill Rule** tie-breaking so shared triangle edges never double-draw or crack!
  3. **Perspective-Correct Barycentric Interpolation**: Interpolates $\alpha/w_0, \beta/w_1, \gamma/w_2$ divided by reconstructed $1/w_{\text{interp}}$ across UV, normals, tangents, and vertex colors.
  4. **Early Depth / Hi-Z & Stencil Pipeline**: Reverse-Z float32 depth buffer + 8-bit stencil operations (`Keep`, `Zero`, `Replace`, `IncrSat`, `DecrSat`) + coarse per-tile **Hi-Z min/max pyramid** rejecting occluded triangles before fragment shading.
  5. **Anti-Aliasing & Texture Sampling**: `MSAA` ($2\times/4\times/8\times$ rotated grid sample masks), `SSAA`, `FXAA 3.11` luma edge filter, `TAA` jitter + history clamp using motion vectors; **Nearest**, **Bilinear**, **Trilinear Mipmap**, and **EWA / Anisotropic $16\times$** texture filtering with `Repeat`, `Mirror`, `ClampToEdge`, `ClampToBorder`.

```vetra
$enum: WindingRule  { NonZero, EvenOdd }
$enum: StrokeCap    { Butt, Round, Square }
$enum: StrokeJoin   { Miter, Bevel, Round }
$enum: DepthCompare { GreaterEqualReverseZ, LessEqualStandardZ, Always, Never }
$enum: AaMode       { None, Msaa2x, Msaa4x, Msaa8x, Fxaa, Taa, Ssaa2x }
$enum: FilterMode   { Nearest, Bilinear, TrilinearMip, Aniso4x, Aniso8x, Aniso16x }

$cls: "TiledRasterizer2D3D" {
    $attr: $width: u32;
    $attr: $height: u32;
    $attr: $tile_size: u8;     # Default 16x16 cache-resident tile
    $attr: $aa_mode: AaMode;

    $mtd: "draw_line_wu"(Vec2 a, Vec2 b, LinearRgba color, float32 thickness <- 1.0) -> void;
    $mtd: "fill_bezier_path"($list[CubicBezier2] contours, WindingRule rule, LinearRgba color) -> void;
    $mtd: "blit_msdf_glyph"(&Texture2D msdf_atlas, AABB dst, float32 px_range, LinearRgba color) -> void;
    $mtd: "rasterize_mesh_tiled"(&IndexedMesh mesh, &Mat4x4 mvp, &ShaderProgram frag, &$worker_pool pool) -> void;
}
```

---

# 5. SCALAR FIELDS, MARCHING SQUARES, MARCHING CUBES & CSG (`$std::graphics::isosurface`)

## 5.1 2D Contour Extraction — Marching Squares
- Samples scalar field $f(x, y) - \text{iso}$ on uniform 2D grids.
- Handles all **16 topological bitmask cases** (`0x0..0xF`), resolves ambiguous saddle configurations (**cases `5` and `10`**) using the **Asymptotic Decider** (bilinear center value comparison) so contours never misconnect, and interpolates exact zero-crossing edge vertices linearly (plus optional Newton gradient polish).

## 5.2 3D Volume Isosurfaces — Marching Cubes, Dual Contouring & Surface Nets
- **Marching Cubes (`MarchingCubes3D`)**:
  - Full canonical **256-case EdgeTable & TriTable** (storing compact 15 symmetry equivalence classes + rotation expansion, zero ambiguous holes via Chernyaev topological lookup).
  - Exact linear interpolation $p = p_1 + \frac{\text{iso} - v_1}{v_2 - v_1}(p_2 - p_1)$ along active edges.
  - **O(1) Spatial-Hash Edge Vertex Welding** (`(edge_axis, gx, gy, gz) -> vertex_idx`) guaranteeing manifold watertight indexed meshes without duplicate vertices!
  - Smooth vertex normals computed directly from central finite differences or analytical SDF gradient $\nabla f(p)$.
- **Dual Contouring (QEF — Quadratic Error Function)**:
  - Places one dual vertex inside each sign-changing voxel by minimizing $\sum_i (n_i \cdot (x - p_i))^2$ via SVD / QR Givens solver—preserving **razor-sharp edges and corners** on mechanical CSG models where Marching Cubes bevels!
- **CSG & Signed Distance Field Primitives (`SdfField3D`)**:
  - Primitives: Sphere, Box, RoundedBox, Torus, Cylinder, Capsule, Cone, Plane, Octahedron.
  - Boolean & Domain Ops: Exact `op_union`, `op_subtract`, `op_intersect`, polynomial/exponential **`op_smooth_union(k)`**, `op_shell`, `op_repeat`, `op_twist`, `op_bend`.
  - Streaming execution across `$worker_pool` chunks (`16x16x16` sparse voxel bricks, skipping empty bricks where $|\text{center\_val}| > \frac{\sqrt{3}}{2}\text{brick\_diag}$).

---

# 6. BVH ACCELERATION, RAY TRACING & IMPLICIT SPHERE TRACING (`$std::graphics::raytrace`)

## 6.1 Binned SAH BVH & SIMD 8-Wide Packet MBVH
- **Top-Down Binned Surface Area Heuristic (SAH) Builder**: 12–16 bins per axis, minimizing SAH cost $C = C_{\text{trav}} + \frac{S_L}{S_P} N_L C_{\text{isect}} + \frac{S_R}{S_P} N_R C_{\text{isect}}$.
- **8-Wide Compressed Wide BVH (MBVH8 / CWBVH)**: Flattens binary BVH into AVX-512 / GPU-friendly 8-child quantized nodes testing 8 AABB slabs in parallel in a single vector instruction!
- **Triangle & Slab Intersection**:
  - Branchless IEEE-754 Kay–Kajiya ray-AABB slab test using precomputed `inv_dir`.
  - **Möller–Trumbore** and **Watertight Woop–Benthin** edge-shear ray-triangle intersection eliminating silhouette cracks on shared edges.

## 6.2 Implicit SDF Sphere Tracing & Classical Whitted Ray Tracer
- **Sphere Tracing (Raymarching)**: Advances ray by signed distance step $t \mathrel{+}= 0.98 \cdot d(o + t\vec{d})$ with over-relaxation, cone-trace soft penumbra shadows, and ambient occlusion probes.
- **Whitted Recursive Ray Tracer**: Handles primary rays, hard & area shadow rays, mirror reflection (`reflect`), dielectric refraction (`refract` via Snell's law + Schlick Fresnel $R(\theta)$ + Total Internal Reflection + Beer–Lambert volume absorption $e^{-\sigma_a d}$).

---

# 7. PHYSICALLY BASED MONTE CARLO PATH TRACING, BSDFs, ReSTIR & DENOISING (`$std::graphics::pathtrace`)

Solves the **Rendering Equation** via unbiased & variance-reduced Monte Carlo integration over parallel `$pl` / `$pipeline` worker tiles:
$$L_o(x, \omega_o) = L_e(x, \omega_o) + \int_{\Omega^+} f_r(x, \omega_i, \omega_o) \, L_i(x, \omega_i) \, \cos\theta_i \, d\omega_i$$

## 7.1 Material & BSDF Library (`MaterialNode`)
- **Microfacet GGX / Trowbridge-Reitz**: Masking-shadowing Smith $G_2$, **Heitz Visible Normal Distribution Function (VNDF)** sampling eliminating grazing-angle fireflies.
- **Disney / OpenPBR Principled BSDF**: Metallic/Dielectric base lobe, Roughness (squared $\alpha = r^2$), Subsurface scattering (**Random-Walk BSSRDF**), Anisotropy, Sheen (velvet), Clearcoat secondary lobe, Transmission (thin-walled & volumetric IOR), Thin-Film interference iridescence.
- **Conductor Fresnel** (complex $\eta + i\kappa$ RGB/spectral metals: Gold, Copper, Aluminum) & **Dielectric Fresnel**.

## 7.2 Variance Reduction, Samplers, Volumetrics & Denoising
- **Multiple Importance Sampling (MIS)**: Combines BSDF sampling + **Next Event Estimation (NEE)** emitter sampling via **Balance** and **Power ($\beta=2$) Heuristics**.
- **Low-Discrepancy Quasi-Monte Carlo Samplers (`QmcSampler`)**: Stratified jitter, **Halton (Permuted)**, **Owen-Scrambled Sobol (DirVectors)**, **PMJ02**, and **Spatiotemporal Blue Noise** masks.
- **Bidirectional Path Tracing (BDPT)** & **ReSTIR DI / GI**: Reservoir-based spatiotemporal importance resampling reusing direct & bounce light reservoirs across adjacent pixels and previous frames (`MotionVectors`) for crisp 1-spp real-time path tracing!
- **Russian Roulette**: Throughput-guided unbiased path termination after bounce $k \ge 3$ ($p = \min(0.95, \max(R, G, B))$).
- **Heterogeneous Volumetric Participating Media**: **Henyey-Greenstein** anisotropic phase function ($g \in (-1, 1)$), Equi-angular sampling, **Delta Tracking / Ratio Tracking** across 3D NanoVDB density grids.
- **Hero-Wavelength Spectral Rendering (`N=4` or `8` wavelengths)**: Models dispersion (prisms, rainbows) and accurate metamerism without color-space bias.
- **SVGF & À-Trous Edge-Avoiding Wavelet Denoiser**: Temporal exponential accumulation clipped by neighborhood AABB + 5-iteration à-trous wavelet filter guided by albedo demodulation, depth, and world-normal edge-stopping weights.

---

# 8. NEURAL UPSCALING (DLSS / FSR), NVIDIA & AMD GPU CAPABILITIES & VARIABLE FRAME GENERATION (`$std::graphics::hwcaps`, `$std::graphics::upscale`)

`$std::graphics::hwcaps` and `$std::graphics::upscale` expose unified hardware-accelerated neural super resolution, ray reconstruction, low-latency input sync, and **adaptive multi-frame Variable Frame Generation (VFG)** across **NVIDIA**, **AMD**, and cross-vendor portable GPU architectures.

## 8.1 Cross-Vendor GPU Hardware Capability Discovery (`$std::graphics::hwcaps`)
```vetra
$enum: GpuVendor          { Nvidia, Amd, Intel, Apple, SoftwareSimd }
$enum: NvidiaArchGen      { Turing, Ampere, AdaLovelace, Blackwell }
$enum: AmdArchGen         { Rdna2, Rdna3, Rdna4 }
$enum: UpscaleBackend     { AutoVendorOptimal, NvidiaDlssSr, NvidiaDlssRayRecon, NvidiaDlaa, AmdFsr4Ml, AmdFsr31Temporal, PortableTaau }
$enum: OpticalFlowBackend { AutoOptimal, NvidiaHardwareOfa, AmdAsyncComputeFlow, AmdAfmf2DriverFlow, CpuSimdOpticalFlow }
$enum: LatencySyncMode    { Disabled, NvidiaReflex1, NvidiaReflex2FrameWarp, AmdAntiLag2, GenericQueueClamp }

$enum: UpscaleQuality {
    Native1x,           # 1.00x (DLAA / FSR Native AA)
    UltraQuality,       # 0.77x internal scale
    Quality,            # 0.67x (1280x720 -> 1920x1080)
    Balanced,           # 0.58x internal scale
    Performance,        # 0.50x (960x540 -> 1920x1080)
    UltraPerformance,   # 0.33x (1280x720 -> 3840x2160)
    DynamicBudget       # Continuous DRS scale [0.33 .. 1.00] tracking frame budget ms
}

$enum: DlssModelPreset { Auto, CnnLegacyE, TransformerSuperResJ, TransformerRayReconK }

$enum: VfgGenerationMode {
    Disabled0x,         # 0 synthetic frames (native only)
    Fixed2xPlus1Gen,    # +1 generated frame per real frame (2x FPS)
    Fixed3xPlus2Gen,    # +2 generated frames per real frame (3x FPS)
    Fixed4xPlus3Gen,    # +3 generated frames per real frame (4x FPS)
    AdaptiveVrrTarget,  # Dynamically varies N_t in [0..3] to lock within monitor VRR [min_hz..max_hz]
    LatencyBudgetCap    # Automatically lowers N_t during high input-velocity bursts
}

$struct: NvidiaGpuCaps {
    $arch: NvidiaArchGen;
    $tensor_core_gen: u8;               # Gen 2 (Turing) .. Gen 5 (Blackwell)
    $tensor_fp16_bf16: bool;
    $tensor_fp8_int8_sparse: bool;
    $tensor_transformer_dlss: bool;     # Supports Transformer SR / RR models
    $rt_core_gen: u8;                   # Hardware BVH + SER + OMM
    $ofa_hardware_gen: u8;              # Optical Flow Accelerator (Ada/Blackwell MFG)
    $hw_flip_metering: bool;            # Hardware Blackwell sub-frame pacing controller
    $reflex_supported: bool;
    $reflex_frame_warp_v2: bool;
    $gsync_vrr_min_hz: u32;
    $gsync_vrr_max_hz: u32;
}

$struct: AmdGpuCaps {
    $arch: AmdArchGen;
    $wmma_ai_matrix_cores: bool;        # RDNA3 / RDNA4 Wave Matrix Multiply Accumulate
    $wmma_fp8_int8: bool;               # RDNA4 FP8/INT8 neural acceleration for FSR 4 ML
    $ray_accel_gen: u8;                 # RDNA2..RDNA4 Ray Accelerators
    $async_compute_queues: u8;          # Dedicated Wave32/Wave64 async compute pipes
    $anti_lag2_supported: bool;         # SDK + Driver in-game frame alignment
    $afmf_supported: bool;              # AMD Fluid Motion Frames (AFMF 2)
    $freesync_min_hz: u32;
    $freesync_max_hz: u32;
    $freesync_lfc_supported: bool;      # Low Framerate Compensation below min_hz
}

$struct: GpuGraphicsCapabilities {
    $vendor: GpuVendor;
    $device_name: str;
    $vram_bytes: u64;                   # Bound to $vmem.$tier1_vram
    $nvidia: Option[NvidiaGpuCaps];
    $amd: Option[AmdGpuCaps];
    $fn:"select_optimal_upscaler"(bool path_traced) -> UpscaleBackend;
    $fn:"select_optimal_vfg"() -> OpticalFlowBackend;
}

$cls: "GpuCapsDetector" {
    $mtd: "query_primary"() -> Result[GpuGraphicsCapabilities, GraphicsError];
    $mtd: "query_by_pu"(&$pu target_gpu) -> Result[GpuGraphicsCapabilities, GraphicsError];
}
```

## 8.2 NVIDIA DLSS Suite & AMD FSR Suite (`DlssUpscaler`, `DlssRayReconstruction`, `FsrUpscaler`)
- **Required Per-Frame Motion & Jitter Contract (`TemporalUpscaleInputs`)**:
  - **`SubpixelJitterSequencer`**: Deterministic Halton $(2, 3)$ / Sobol offset $(j_x, j_y) \in [-0.5, +0.5]$ applied to the projection matrix (`perspective_reverse_z`) per native render frame.
  - **Dilated Motion Vectors (`RG16F`)**: Screen-space pixel velocity $(v_x, v_y)$ covering moving meshes + camera reprojection.
  - **Reactive / Alpha Mask (`R8Unorm`)**: Flags transparent VFX, water, foliage, and particles so temporal history does not ghost across fast motion.
  - **DLSS Ray Reconstruction G-Buffer Extensions**: Optional `diffuse_albedo`, `specular_albedo`, `world_normal_roughness`, and `specular_hit_distance` buffers allowing Tensor Core neural inference to replace multi-pass SVGF denoisers inside `$std::graphics::pathtrace`.
  - **AMD FSR 4 ML & FSR 3.1 + RCAS**: Runs ML temporal super resolution on RDNA3/4 `WMMA` matrix cores (or portable FP16 async compute for FSR 3.1 across RDNA2 / GTX / cross-vendor GPUs) followed by tunable **Robust Contrast-Adaptive Sharpening (`RCAS`)**.

```vetra
$struct: TemporalUpscaleInputs {
    $jittered_hdr_color: &$buf[LinearRgba];
    $reverse_z_depth:    &$buf[float32];
    $motion_vectors_rg:  &$buf[Vec2];
    $exposure_1x1:       float32;
    $reactive_mask:      Option[&$buf[uint8]];
    $jitter_offset_px:   Vec2;
    $reset_history:      bool;          # True on camera cut or scene load
    # Optional G-Buffer channels for NVIDIA DLSS Ray Reconstruction
    $diffuse_albedo:     Option[&$buf[LinearRgb]];
    $specular_albedo:    Option[&$buf[LinearRgb]];
    $normal_roughness:   Option[&$buf[Vec4]];
    $hit_distance:       Option[&$buf[float32]];
}

$cls: "DlssUpscaler" {
    $attr: $quality: UpscaleQuality;
    $attr: $preset: DlssModelPreset;
    $attr: $drs_min_scale: float32;     # e.g. 0.50 when DynamicBudget active
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, UpscaleQuality q) -> Result[DlssUpscaler, GraphicsError];
    $mtd: "render_resolution"() -> (u32, u32);
    $mtd: "execute"(&TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, GraphicsError];
}

$cls: "DlssRayReconstruction" {
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, DlssModelPreset preset <- DlssModelPreset::TransformerRayReconK) -> Result[DlssRayReconstruction, GraphicsError];
    $mtd: "denoise_and_upscale"(&TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, GraphicsError];
}

$cls: "FsrUpscaler" {
    $attr: $quality: UpscaleQuality;
    $attr: $use_fsr4_ml_wmma: bool;
    $attr: $rcas_sharpness: float32;    # [0.0 .. 1.0]
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, UpscaleQuality q) -> Result[FsrUpscaler, GraphicsError];
    $mtd: "execute"(&TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, GraphicsError];
}
```

## 8.3 Variable Frame Generator & Adaptive Pacer (`VariableFrameGenerator`)
The **`VariableFrameGenerator`** synthesizes a dynamically chosen count $N_t \in \{0, 1, 2, 3\}$ of intermediate frames between real native renders `(Frame_k, Frame_{k+1})` using vendor GPU optical-flow & async queues:
1. **Monitor VRR & Target Refresh Adaptation**: Queries `$std::disp::surface::Swapchain` VRR bounds (`[min_hz .. max_hz]`, e.g., `[48..240 Hz]` G-SYNC / FreeSync). When native rate is `65 FPS` on a `240 Hz` panel, it selects $N_t = 2$ (`195 Hz`) or $N_t = 3$ (clamped cleanly under `240 Hz` ceiling); when native rate rises to `180 FPS`, it scales smoothly down to $N_t = 0$ (zero unnecessary synthetic frames!).
2. **Low-Latency Synchronization Guardrail**: Coordinates **`LatencySyncMode::NvidiaReflex2FrameWarp`** / **`NvidiaReflex1`** or **`AmdAntiLag2`** markers (`mark_sim_start`, `mark_render_submit`) with single-frame queue clamping so variable frame generation preserves crisp input responsiveness.
3. **Scene-Cut & Divergence Suppression**: Measures optical-flow block variance and luma histogram distance; whenever a hard cut or UI overlay transition occurs (`scene_cut_score > threshold`), forces $N_t \leftarrow 0$ so torn/warped transition frames are never displayed.
4. **Crisp HUD & Vector UI Preservation**: Accepts `hudless_color` + separate `ui_overlay` (rendered via `$std::graphics::raster` / `$std::disp::canvas`), keeping MSDF HUD text & crosshairs razor-sharp across every synthetic sub-frame $t_m = \frac{m}{N_t + 1}$.
5. **Hardware Flip Metering & Swapchain Pacing**: Schedules Graphics Queue (real frame $k+2$) in parallel with Async Compute Queue (OFA / FSR Optical Flow + synthesis for $k \to k+1$) and presents every sub-frame via `Swapchain::present_frame_paced` at uniform $\Delta t$ timestamps.

```vetra
$struct: VfgFrameDecision {
    $generated_count: u8;               # 0, 1, 2, or 3 synthetic intermediate frames this interval
    $effective_fps: float32;
    $suppressed_by_scene_cut: bool;
    $optical_flow_backend: OpticalFlowBackend;
    $latency_sync_active: LatencySyncMode;
    $pace_interval_ns: u64;             # Uniform nanosecond cadence per presented frame
}

$cls: "VariableFrameGenerator" {
    $attr: $mode: VfgGenerationMode;
    $attr: $flow_backend: OpticalFlowBackend;
    $attr: $latency_mode: LatencySyncMode;
    $attr: $scene_cut_threshold: float32;

    $mtd: "init"(&GpuGraphicsCapabilities caps, &Swapchain swapchain, VfgGenerationMode mode) -> Result[VariableFrameGenerator, GraphicsError];
    $mtd: "begin_native_frame"(u64 frame_idx) -> void;   # Emits Reflex / Anti-Lag 2 SimStart sync
    $mtd: "compute_adaptive_count"(float32 native_frame_ms, u32 vrr_min_hz, u32 vrr_max_hz) -> VfgFrameDecision;
    $mtd: "generate_and_present"(&FrameBufferHdr hudless_prev,
        &FrameBufferHdr hudless_curr,
        &TemporalUpscaleInputs motion_depth_pair,
        Option[&Framebuffer] ui_overlay,
        &mut Swapchain swapchain
    ) -> Result[VfgFrameDecision, GraphicsError];
}
```

---

# 8B. ANIMATION, RIGGING, IK, SPRINGS & PROCEDURAL NOISE (`$std::graphics::anim`)

## 8B.1 Keyframes, F-Curves, Easing Library & Analytical Springs
- **Interpolation**: `Step`, `Linear`, `CubicHermite`, `CubicBezier` (`CSS cubic-bezier(x1,y1,x2,y2)`).
- **30+ Standard Easing Functions (`EasingKind`)**: `Linear`, `In/Out/InOut{Quad, Cubic, Quart, Quint, Sine, Expo, Circ, Back, Elastic, Bounce}`.
- **Physics Springs (`SpringSolver`)**: Damped harmonic oscillator with stiffness $\omega_0$, damping ratio $\zeta$ (underdamped/critically damped/overdamped), solved analytically or via semi-implicit Euler/RK4.

## 8B.2 Skeletal Animation, Skinning & Inverse Kinematics (IK)
- **Quaternions & Rotations**: Shortest-arc **SLERP** and fast SIMD **NLERP**, Swing-Twist constraints for anatomical joint limits.
- **Skinning**: **Linear Blend Skinning (LBS)** and **Dual-Quaternion Skinning (DQS)** (eliminating candy-wrapper joint collapse on shoulders/wrists).
- **Inverse Kinematics Solvers**:
  - **FABRIK** (Forward And Backward Reaching IK) for arbitrary multi-bone chains + hinge/cone constraints.
  - **CCD** (Cyclic Coordinate Descent) for articulated robotic arms.
  - **Two-Bone Analytical IK** (Law of Cosines + knee/elbow pole target vector).
- **Blend Shapes & Layer Trees**: Additive morph targets, 1D/2D directional locomotion blend spaces, cross-fading state transitions driven by `$stmac`.

## 8B.3 Procedural Noise, Particle Systems & XPBD Constraints
- **Noise Generators (`$std::graphics::anim` / `$std::simd` accelerated)**: `Perlin2D/3D`, `Simplex2D/3D`, `OpenSimplex2`, `Worley/Voronoi` (`F1`, `F2-F1`, smooth Voronoi), **FBM**, **Ridged Multifractal**, **Curl Noise** (divergence-free 3D fluid advection).
- **Particle & XPBD Cloth Solver**: Tile-bucketed emitter/force fields (gravity, drag, vortex, curl turbulence) + Extended Position Based Dynamics distance/bending/collision constraints.

---

# 9. MESH PROCESSING, FRAMEBUFFERS & RENDER FSM (`$std::graphics::mesh` & `$stmac`)

## 9.1 Mesh & Framebuffer Primitives
- **`IndexedMesh` & Half-Edge (`HalfEdgeMesh`)**:
  - **Subdivision**: **Loop** (triangles) and **Catmull-Clark** (quads/n-gons).
  - **Triangulation & Simplification**: **Ear-Clipping** (polygons with holes), **Bowyer-Watson Delaunay**, **Quadric Error Metric (QEM)** iterative edge-collapse LOD decimation, **MikkTSpace** tangent generation, rectangular skybox/UV shelf packing.
  - **Interchange**: `.obj`, `.ply`, `.stl`, and `.gltf`/`.glb` (interfacing `$std:$file:json` and `$std:$file:binaryfmt`).
- **`FrameBuffer` & Tone Mapping (`$std::graphics::render`)**:
  - Linear HDR targets (`RGBA16F` / `RGBA32F`) -> Exposure -> **ACES Filmic** / **AgX** (punchy/preserve hue) / **Reinhard** / **Khronos PBR Neutral** -> Blue-Noise TPDF dither -> `RGBA8` `$std::disp` surface present or `$std::$file:media` MP4/PNG export!

## 9.2 Formal Graphics Render & Animation FSM (`$stmac`)
- **Strict Invariant**: Every state inside `graphics_frame_render_fsm` MUST strictly be defined as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_gfx_idle               { $id: 0; $name: "GFX_IDLE";               $frame_idx: uint64; }
$struct: $state_gfx_evaluating_anim    { $id: 1; $name: "GFX_EVALUATING_ANIM";    $dt_sec: float32; }
$struct: $state_gfx_tessellating_curves{ $id: 2; $name: "GFX_TESSELLATING";       $tris_emitted: uint64; }
$struct: $state_gfx_building_bvh       { $id: 3; $name: "GFX_BUILDING_BVH";       $nodes_count: uint32; }
$struct: $state_gfx_raster_pass        { $id: 4; $name: "GFX_RASTER_PASS";        $tiles_done: uint32; }
$struct: $state_gfx_pathtrace_spp      { $id: 5; $name: "GFX_PATHTRACE_SPP";      $spp_done: uint32; }
$struct: $state_gfx_upscale_dlss_fsr   { $id: 6; $name: "GFX_UPSCALE_DLSS_FSR";   $backend_id: uint8; }
$struct: $state_gfx_denoising_tonemap  { $id: 7; $name: "GFX_DENOISING_TONEMAP";  $exposure_ev: float32; }
$struct: $state_gfx_var_frame_gen      { $id: 8; $name: "GFX_VAR_FRAME_GEN";      $generated_n: uint8; }
$struct: $state_gfx_presenting_frame   { $id: 9; $name: "GFX_PRESENTING_FRAME";   $vsync_ok: bool; }

$stmac: ($name <- "graphics_frame_render_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_gfx_idle;

    $transition: ($from <- &$state_gfx_idle, $to <- &$state_gfx_evaluating_anim, $guard <- (begin_frame == true)) {
        $current_state <- &$state_gfx_evaluating_anim;
    }
    $transition: ($from <- &$state_gfx_evaluating_anim, $to <- &$state_gfx_tessellating_curves, $guard <- (anim_solved == true)) {
        $current_state <- &$state_gfx_tessellating_curves;
    }
    $transition: ($from <- &$state_gfx_tessellating_curves, $to <- &$state_gfx_building_bvh, $guard <- (use_raytracing == true)) {
        $current_state <- &$state_gfx_building_bvh;
    }
    $transition: ($from <- &$state_gfx_tessellating_curves, $to <- &$state_gfx_raster_pass, $guard <- (use_raytracing == false)) {
        $current_state <- &$state_gfx_raster_pass;
    }
    $transition: ($from <- &$state_gfx_building_bvh, $to <- &$state_gfx_pathtrace_spp, $guard <- (bvh_ready == true)) {
        $current_state <- &$state_gfx_pathtrace_spp;
    }
    $transition: ($from <- &$state_gfx_raster_pass, $to <- &$state_gfx_upscale_dlss_fsr, $guard <- (raster_complete == true && upscale_enabled == true)) {
        $current_state <- &$state_gfx_upscale_dlss_fsr;
    }
    $transition: ($from <- &$state_gfx_raster_pass, $to <- &$state_gfx_denoising_tonemap, $guard <- (raster_complete == true && upscale_enabled == false)) {
        $current_state <- &$state_gfx_denoising_tonemap;
    }
    $transition: ($from <- &$state_gfx_pathtrace_spp, $to <- &$state_gfx_upscale_dlss_fsr, $guard <- (spp_done >= target_spp && upscale_enabled == true)) {
        $current_state <- &$state_gfx_upscale_dlss_fsr;
    }
    $transition: ($from <- &$state_gfx_pathtrace_spp, $to <- &$state_gfx_denoising_tonemap, $guard <- (spp_done >= target_spp && upscale_enabled == false)) {
        $current_state <- &$state_gfx_denoising_tonemap;
    }
    $transition: ($from <- &$state_gfx_upscale_dlss_fsr, $to <- &$state_gfx_denoising_tonemap, $guard <- (upscale_complete == true)) {
        $current_state <- &$state_gfx_denoising_tonemap;
    }
    $transition: ($from <- &$state_gfx_denoising_tonemap, $to <- &$state_gfx_var_frame_gen, $guard <- (post_fx_done == true && vfg_enabled == true)) {
        $current_state <- &$state_gfx_var_frame_gen;
    }
    $transition: ($from <- &$state_gfx_denoising_tonemap, $to <- &$state_gfx_presenting_frame, $guard <- (post_fx_done == true && vfg_enabled == false)) {
        $current_state <- &$state_gfx_presenting_frame;
    }
    $transition: ($from <- &$state_gfx_var_frame_gen, $to <- &$state_gfx_presenting_frame, $guard <- (vfg_subframes_ready == true)) {
        $current_state <- &$state_gfx_presenting_frame;
    }
    $transition: ($from <- &$state_gfx_presenting_frame, $to <- &$state_gfx_idle, $guard <- (swapchain_retired == true)) {
        $current_state <- &$state_gfx_idle;
    }
}
```

---

# 10. COMPLETE `$export` SURFACE & END-TO-END WORKED EXAMPLES

## 10.1 Module `$export` Table
```vetra
$export: {
    $enum: {
        WindingRule, StrokeCap, StrokeJoin, DepthCompare, AaMode, FilterMode,
        EasingKind, ToneMapCurve, ParamMode, BsdfLobe, QmcSamplerKind,
        GpuVendor, NvidiaArchGen, AmdArchGen, UpscaleBackend, OpticalFlowBackend,
        LatencySyncMode, UpscaleQuality, DlssModelPreset, VfgGenerationMode,
        GraphicsError, PathVerb, FillType, PaintStyle, BlendMode, TileMode, ImageFilter, PathOp, ShaderKind,
        PixelFormat, ResizeFilter, BackendKind, QueueKind, TextureFormat, BufferUsage, LoadOp, StoreOp
    },
    $struct: {
        Vec2, Vec3, Vec4, Quat, Ray, AABB, OBB, Sphere, Frustum,
        LinearRgb, LinearRgba, SrgbColor8, Oklab, SpectralSample,
        CubicBezier2, CubicBezier3, RationalBezier3, HermiteSpline3,
        CatmullRomSpline3, NurbsCurve3, NurbsSurface3, Clothoid2, ArcLengthTable,
        NvidiaGpuCaps, AmdGpuCaps, GpuGraphicsCapabilities, TemporalUpscaleInputs, VfgFrameDecision,
        Path, StrokeStyle, GradientStop, Paint, Image, BufferDesc, TextureDesc, DeviceMemoryStats,
        Mat2x2, Mat3x3, Transform, Plane, Triangle, Capsule, Rect,
        $state_gfx_idle, $state_gfx_evaluating_anim, $state_gfx_tessellating_curves,
        $state_gfx_building_bvh, $state_gfx_raster_pass, $state_gfx_pathtrace_spp,
        $state_gfx_upscale_dlss_fsr, $state_gfx_denoising_tonemap,
        $state_gfx_var_frame_gen, $state_gfx_presenting_frame
    },
    $cls: {
        TiledRasterizer2D3D, MarchingSquares2D, MarchingCubes3D, DualContouringQef,
        SdfField3D, BvhTree, PacketMbvh8, SphereTracer, WhittedRayTracer,
        PathTracerPipeline, DisneyPrincipledMaterial, QmcSampler, SvgfDenoiser,
        GpuCapsDetector, DlssUpscaler, DlssRayReconstruction, FsrUpscaler, VariableFrameGenerator,
        SpringSolver, SkeletonRig, FabrikIkSolver, ProceduralNoise, XpbdClothSolver,
        IndexedMesh, HalfEdgeMesh, FrameBufferHdr,
        Canvas, ImageOps, ColorTransform, TextureCodec, Device, Queue, Fence, CommandEncoder, RenderGraph
    },
    $fn: { create_swapchain },
    $stmac: { graphics_frame_render_fsm }
}
```

## 10.2 Example 1 — Cubic Bézier Arc-Length Path + SDF CSG -> Marching Cubes Mesh Extraction
```vetra
at $env:$path::$default <- "std.graphics" get .

# A. Exact De Casteljau evaluation, split & constant-speed arc-length animation
$var: CubicBezier2 bez <- CubicBezier2 {
    $p0: Vec2(0.0, 0.0); $p1: Vec2(40.0, 120.0);
    $p2: Vec2(160.0, -40.0); $p3: Vec2(200.0, 100.0);
};
$var: ArcLengthTable lut <- bez.build_arc_length_lut(steps <- 128);
$var: Vec2 midpoint_const_speed <- bez.eval(lut.t_at_fraction(0.5));

# B. 3D CSG Implicit Metaball Field -> Watertight Marching Cubes Extraction
$var: SdfField3D scene_sdf <- SdfField3D::op_smooth_union(
    SdfField3D::sphere(Vec3(0.0, 0.0, 0.0), 1.2),
    SdfField3D::rounded_box(Vec3(0.9, 0.3, 0.0), Vec3(0.8, 0.8, 0.8), 0.12),
    smooth_k <- 0.35
);
$var: IndexedMesh iso_mesh <- MarchingCubes3D::extract(
    &scene_sdf, bounds <- AABB(Vec3(-3.0,-3.0,-3.0), Vec3(3.0,3.0,3.0)), voxel_size <- 0.04, weld_vertices <- true
);
iso_mesh.save_gltf("metaball_sculpture.glb")?;
```

## 10.3 Example 2 — Binned SAH BVH + SIME/MIME `$pipeline` Monte Carlo Path Tracer -> SVGF Denoiser + AgX -> PNG
```vetra fragment
at $env:$path::$default <- "std.graphics" get .
at $env:$path::$default <- "std.$file:media" get .

$var: PacketMbvh8 accel <- BvhTree::build_sah_binned(&scene_mesh, bins <- 16).pack_mbvh8();
$var: FrameBufferHdr hdr_fb <- FrameBufferHdr::new(1920, 1080);

$pipeline: ($name <- "pathtrace_render_pl"; $threading <- MIME; $pipelining <- parallel) {
    $stage: "primary_and_pt" <- PathTracerPipeline::render_tiles(
        $fb: &mut hdr_fb, $bvh: &accel, $spp: 64, $max_bounces: 8,
        $bsdf: BsdfLobe::DisneyPrincipled, $sampler: QmcSamplerKind::SobolOwen,
        $use_mis_nee: true, $russian_roulette: true
    );
    $stage: "denoise" <- SvgfDenoiser::filter_atrous(&mut hdr_fb, iterations <- 5);
    $stage: "tonemap" <- hdr_fb.apply_tonemap(ToneMapCurve::AgX, exposure_ev <- 0.5);
}

hdr_fb |> pathtrace_render_pl;
hdr_fb.export_png("render_output.png")?;
```

## 10.4 Example 3 — Skeletal Rig, Dual-Quat Skinning, FABRIK IK & Spring-Eased Keyframe Video Export
```vetra
at $env:$path::$default <- "std.graphics" get .
at $env:$path::$default <- "std.graphics.anim" get .

$var: SkeletonRig hero_rig <- SkeletonRig::load_gltf("character.glb")?;
$var: SpringSolver head_spring <- SpringSolver::new(stiffness <- 180.0, damping <- 0.72);
$var: float32 eased_alpha <- Easing::evaluate(EasingKind::InOutCubic, t_norm <- 0.65);

# Reach left hand cleanly to moving target with FABRIK IK + Dual-Quaternion Skinning
hero_rig.solve_ik_fabrik(chain <- ["shoulder_L", "elbow_L", "wrist_L"], target <- Vec3(0.45, 1.15, 0.30), iters <- 12);
$var: IndexedMesh skinned <- hero_rig.skin_mesh_dqs(&base_character_mesh);
```

## 10.5 Example 4 — Adaptive NVIDIA DLSS / AMD FSR 4 + Variable Frame Generator (`VFG`) Locked to Monitor VRR
```vetra
at $env:$path::$default <- "std.graphics" get .
at $env:$path::$default <- "std.disp" get { "Swapchain", "PresentMode", "ColorFormat" }

# 1. Detect GPU vendor capabilities (NVIDIA Tensor/RT/OFA/Reflex OR AMD WMMA/AsyncFlow/Anti-Lag 2)
$var: GpuGraphicsCapabilities caps <- GpuCapsDetector::query_primary()?;
$var: Swapchain swap <- create_swapchain(main_win, PresentMode::VrrAdaptive, ColorFormat::Rgba16Float, 3)?;
$var: VariableFrameGenerator vfg <- VariableFrameGenerator::init(&caps, &swap, VfgGenerationMode::AdaptiveVrrTarget)?;

$var: UpscaleBackend up_mode <- caps.select_optimal_upscaler(path_traced <- true);
$var: (u32 min_hz, u32 max_hz) <-- swap.query_vrr_bounds();

$pipeline: ($name <- "adaptive_vfg_render_pl"; $threading <- MIME; $pipelining <- parallel) {
    $stage: "sync_latency" <- vfg.begin_native_frame(frame_idx);     # Reflex 2 / Anti-Lag 2 sync

    $stage: "upscale_reconstruct" <- {
        if (up_mode === UpscaleBackend::NvidiaDlssRayRecon) {
            # NVIDIA Tensor Core Transformer DLSS-RR + Super Resolution
            dlss_rr.denoise_and_upscale(&frame_inputs, &mut upscaled_hdr)?;
        } elif (up_mode === UpscaleBackend::AmdFsr4Ml) {
            # AMD RDNA4 WMMA ML Super Resolution + RCAS sharpen
            fsr_upscaler.execute(&frame_inputs, &mut upscaled_hdr)?;
        }
    };

    $stage: "vfg_pace_present" <- {
        # Dynamically synthesizes N_t in [0..3] intermediate frames via OFA / Async Compute Optical Flow,
        # bypasses on hard scene cuts, composites crisp MSDF HUD, and paces Flip Metering / VRR swapchain!
        $var: VfgFrameDecision decision <- vfg.generate_and_present(
            &prev_hudless, &upscaled_hdr, &frame_inputs, Some(&hud_overlay), &mut swap
        )?;
    };
}
```

---

# 11. EXECUTION MODEL & ERRORS (`GraphicsError`, `E11040..E11059`)

## 11.1 Execution classes

| API group | Class | Rationale |
| :--- | :--- | :--- |
| Math, curves, color conversion, mesh algorithms, CPU rasterizer/tracer kernels (`TiledRasterizer2D3D`, `BvhTree::build_*`, `MarchingCubes3D::extract`, `PathTracerPipeline::render_tiles` on CPU) | `COMPUTE` on the calling lane / `$worker_pool`; tile tasks yield to the `$tc` every tile; each also has a `*_async` twin returning `$handle[Result[T, GraphicsError]]` | pure memory + SIMD work |
| GPU command submission, queue waits, readbacks, `Swapchain::present*`, `DlssUpscaler::execute`, `FsrUpscaler::execute`, `VariableFrameGenerator::generate_and_present`, file import/export (`save_gltf`, `export_png`, `load_gltf`) | `ASYNC`: return `$handle[...]`; completion via `$intr`/`$intr_cycle` (GPU fence interrupt, DMA completion, `io_uring` completion); the signatures printed in Sections 8-10 are the `$await`-ed convenience twins | the host never blocks on a device |
| Query of device capabilities (`GpuCapsDetector::*`) | `ASYNC` first call (driver/PCIe query), cached afterwards (`COMPUTE`) | |
| Frame pacing timestamp read for flip metering | `SYNC-GATE`-free: reads a monotonic counter | no gate; the only hardware fence is the GPU fence signalled by the device |

This library takes **no SYNC-GATE**. The single device-side serialization point (queue idle) is expressed as `Fence::wait_async`.

## 11.2 `GraphicsError`

```vetra
@error_band("E11040..E11059")
$enum: GraphicsError : u16 {
    ERR_GFX_DEVICE_LOST           = 11040,   # GPU reset / removal; all device objects invalid
    ERR_GFX_OUT_OF_MEMORY         = 11041,   # $tier1_vram (or staging $tier2_dram) exhausted
    ERR_GFX_UNSUPPORTED_FEATURE   = 11042,   # capability absent (e.g. DLSS on non-NVIDIA, WMMA on RDNA2)
    ERR_GFX_INVALID_DESCRIPTOR    = 11043,   # zero-size texture, mip count > log2(max dim)+1, bad format/usage combo
    ERR_GFX_SHADER_COMPILE        = 11044,   # shader/kernel failed validation or lowering for the target ISA
    ERR_GFX_PIPELINE_STATE        = 11045,   # incompatible render pass / attachment formats / vertex layout
    ERR_GFX_RESOURCE_STATE        = 11046,   # missing barrier / layout transition detected by the validation layer
    ERR_GFX_SURFACE_LOST          = 11047,   # swapchain surface destroyed or out of date; recreate
    ERR_GFX_EMPTY_INPUT           = 11048,   # empty mesh, zero-length control polygon, zero-area canvas
    ERR_GFX_DEGENERATE_GEOMETRY   = 11049,   # non-manifold input to an op requiring manifold, NaN vertices, zero-length tangent
    ERR_GFX_INVALID_PARAMETER     = 11050,   # out-of-range quality/bins/tolerance, voxel_size <= 0, spp == 0
    ERR_GFX_BUFFER_MISMATCH       = 11051,   # TemporalUpscaleInputs buffers of inconsistent size/format
    ERR_GFX_FORMAT_PARSE          = 11052,   # malformed obj/ply/stl/gltf/image/ICC input
    ERR_GFX_IO                    = 11053,   # file / DMA error (errno in payload)
    ERR_GFX_TIMEOUT               = 11054,   # fence wait exceeded the caller's deadline
    ERR_GFX_CANCELLED             = 11055,   # $handle cancelled
    ERR_GFX_BACKEND_UNAVAILABLE   = 11056,   # requested RHI backend not present on this target
    ERR_GFX_NUMERIC               = 11057,   # NaN/Inf escaped into a radiance/depth buffer under strict mode
    ERR_GFX_LIMIT_EXCEEDED        = 11058    # texture/framebuffer/BVH node count above device or format limits
}
```

> **Convention (`ERR-RANGE`)**: `GraphicsError` carries `@error_band("E11040..E11059")` (claimed in `band-claims.txt`, label `E3`); members `11059` is the last free code (`11060..11079` stay reserved for this library). The registry (§8.2) has no row for graphics; the slice sits inside the `E10000`-`E11999` systems/backend/devtools block after `ProfilerError` (`E11000..E11005`, std-profiler) and next to `DevtoolsGuiError` (`E10600..E10619`).

> **Registry note (was R2-E3-05)**: band `E11040..E11059` (`GraphicsError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12. All former `Result[T, str]` / `Result<T, string>` signatures of this document use `GraphicsError`.

---

# 12. 2D VECTOR CANVAS & IMAGE OPERATIONS (`$std::graphics::canvas`, `$std::graphics::image`)

Cairo, Skia (`SkCanvas`/`SkPath`/`SkPaint`), Qt `QPainter`, Java2D, and Pillow `ImageDraw`/`ImageOps` all expose one retained-state immediate-mode 2D API. Vetra's version is deterministic (no hidden global state), runs on the CPU rasterizer of Section 4 or on the GPU backend of Section 13, and renders into `FrameBuffer[T]`.

## 12.1 Path, paint and canvas

```vetra
$enum: PathVerb : u8 { MoveTo = 0, LineTo = 1, QuadTo = 2, CubicTo = 3, ConicTo = 4, Close = 5 }
$enum: FillType : u8 { Winding = 0, EvenOdd = 1, InverseWinding = 2, InverseEvenOdd = 3 }
$enum: PaintStyle : u8 { Fill = 0, Stroke = 1, FillAndStroke = 2 }
$enum: BlendMode : u8 {
    Clear, Src, Dst, SrcOver, DstOver, SrcIn, DstIn, SrcOut, DstOut, SrcAtop, DstAtop, Xor, Plus,           # Porter-Duff (+ Plus)
    Multiply, Screen, Overlay, Darken, Lighten, ColorDodge, ColorBurn, HardLight, SoftLight, Difference, Exclusion,   # separable
    Hue, Saturation, Color, Luminosity                                                                       # non-separable (W3C compositing)
}
$enum: TileMode : u8 { Clamp, Repeat, Mirror, Decal }
$enum: ImageFilter : u8 { Nearest, Bilinear, Bicubic, Mitchell, CatmullRom, Lanczos2, Lanczos3, Box, Hamming, Area }

$struct: Path {
    $list[PathVerb] verbs;
    $list[Vec2] points;
    $list[float32] conic_weights;
    FillType fill;
    $mtd:"move_to"(Vec2 p) -> void;     $mtd:"line_to"(Vec2 p) -> void;
    $mtd:"quad_to"(Vec2 c, Vec2 p) -> void;     $mtd:"cubic_to"(Vec2 c1, Vec2 c2, Vec2 p) -> void;
    $mtd:"arc_to"(Vec2 center, float32 rx, float32 ry, float32 rot, float32 start, float32 sweep) -> void;  # SVG arc -> cubics
    $mtd:"close"() -> void;
    $mtd:"bounds"() -> AABB;                                     # tight (curve extrema), not control-point box
    $mtd:"contains"(Vec2 p) -> bool;                           # per FillType
    $mtd:"transform"(&Mat3x3 m) -> Path;
    $mtd:"flatten"(float32 tolerance_px <- 0.25) -> $list[$list[Vec2]];
    $mtd:"simplify"() -> Path;                                   # resolve self-overlaps into a non-overlapping winding path
    $mtd:"op"(&Path other, PathOp op) -> Result[Path, GraphicsError];   # Union, Intersect, Difference, Xor, ReverseDifference
    $mtd:"stroke_to_path"(&StrokeStyle st) -> Path;
    $static $method: "from_svg_d"(&str d) -> Result[Path, GraphicsError];          # SVG path-data grammar, all 20 commands
}

$enum: PathOp : u8 { Union, Intersect, Difference, Xor, ReverseDifference }

$struct: StrokeStyle { float32 width <- 1.0; StrokeCap cap <- StrokeCap::Butt; StrokeJoin join <- StrokeJoin::Miter; float32 miter_limit <- 4.0; Option[$list[float32]] dash <- None; float32 dash_phase <- 0.0; }

$enum: ShaderKind : u8 { Solid, LinearGradient, RadialGradient, TwoPointConical, SweepGradient, ImagePattern, Noise }
$struct: GradientStop { float32 offset; LinearRgba color; }
$struct: Paint {
    PaintStyle style <- PaintStyle::Fill;
    LinearRgba color <- LinearRgba(0.0, 0.0, 0.0, 1.0);
    Option[Shader] shader <- None;
    BlendMode blend <- BlendMode::SrcOver;
    bool anti_alias <- true;
    float32 alpha <- 1.0;
    StrokeStyle stroke;
    Option[ColorFilter] color_filter <- None;
    Option[MaskFilter] mask_filter <- None;               # blur / emboss
}

$cls: "Canvas" {
    $static $method: "for_framebuffer"(&mut FrameBuffer[LinearRgba] fb, ColorSpace cs <- ColorSpace::LinearSrgb) -> Canvas;
    $mtd:"save"() -> u32;          $mtd:"restore"() -> Result[void, GraphicsError];       # unbalanced restore -> ERR_GFX_INVALID_PARAMETER
    $mtd:"translate"(float32 dx, float32 dy) -> void;   $mtd:"scale"(float32 sx, float32 sy) -> void;
    $mtd:"rotate"(float32 radians) -> void;             $mtd:"concat"(&Mat3x3 m) -> void;
    $mtd:"clip_path"(&Path p, bool aa <- true) -> void; $mtd:"clip_rect"(AABB r) -> void;
    $mtd:"draw_path"(&Path p, &Paint paint) -> void;
    $mtd:"draw_rect"(AABB r, &Paint paint) -> void;     $mtd:"draw_round_rect"(AABB r, float32 rx, float32 ry, &Paint paint) -> void;
    $mtd:"draw_circle"(Vec2 c, float32 r, &Paint paint) -> void;
    $mtd:"draw_line"(Vec2 a, Vec2 b, &Paint paint) -> void;
    $mtd:"draw_image"(&Image img, AABB dst, ImageFilter filter <- ImageFilter::Bilinear, &Paint paint) -> void;
    $mtd:"draw_glyph_run"(&GlyphRun run, Vec2 origin, &Paint paint) -> void;          # glyphs pre-shaped by the text layer
    $mtd:"draw_shadow"(&Path p, float32 blur_sigma, Vec2 offset, LinearRgba color) -> void;
    $mtd:"save_layer"(AABB bounds, &Paint paint) -> u32;                               # group opacity / blend isolation
    $mtd:"flush_async"() -> $handle[Result[void, GraphicsError]];                        # GPU backend: submit recorded display list
}
```

Rules: coverage is analytic with exact area coverage for the CPU path (no supersampling noise: same result on every ISA); blending is in **premultiplied linear** space unless `ColorSpace::Srgb8Blend` is chosen explicitly (legacy-matching, documented as gamma-incorrect); `Path::flatten` uses Wang's bound so the maximum deviation is `<= tolerance_px`; the stroker emits `Miter` joins only while `miter_length / width <= miter_limit` (else `Bevel`), square/round caps extend by `width/2`, and a zero-length subpath with round/square cap renders a dot (SVG/PDF rule). Display lists recorded by the GPU backend are replayable and serializable (`Canvas::record() -> DisplayList`).

## 12.2 Gradients, patterns, image filters

`Shader::linear(p0, p1, &stops, TileMode)`, `radial(center, r, &stops, mode)`, `two_point_conical(c0, r0, c1, r1, ..)`, `sweep(center, start, end, ..)`, `image_pattern(&Image, TileMode, &Mat3x3)`, `perlin_noise(..)`. Gradient interpolation happens in the paint's color space; `interpolation: GradientSpace { Linear, Srgb, Oklab, Oklch }` selects perceptual blending (Oklab recommended for UI). Stops are sorted, `offset` clamped to `[0,1]`, duplicate offsets give hard steps.

`ColorFilter`: `matrix(Mat4x5)`, `lighting`, `blend(color, mode)`, `table(lut)`, `compose`. `MaskFilter`: `blur(sigma, style in {Normal, Solid, Outer, Inner})` implemented as separable Gaussian (`3` box-filter passes when `sigma > 8`, exact kernel `radius = ceil(3 sigma)` below). `ImageFilter` graph (Skia `SkImageFilter` parity): `blur`, `drop_shadow`, `offset`, `morphology(dilate/erode)`, `color_filter`, `merge`, `blend`, `displacement_map`, `convolve_matrix(3x3, 5x5)`.

## 12.3 Images (`$std::graphics::image`, Pillow/`image` crate/`ImageIO` parity)

```vetra
$enum: PixelFormat : u8 { Gray8, GrayAlpha8, Rgb8, Rgba8, Rgba16, Rgba16F, Rgba32F, Gray16, Gray32F, Rgb565, Bgra8, Cmyk8, YCbCr8, Lab32F }
$enum: ResizeFilter : u8 { Nearest, Bilinear, Bicubic, Lanczos3, Mitchell, Box, Area, Hamming }
$enum: ResampleMode : u8 { Separable, Direct }

$struct: Image { u32 width; u32 height; PixelFormat format; $buf[u8] data; ColorSpace cs; Option[IccProfile] icc; Option[ExifBlock] exif; }

$cls: "ImageOps" {
    $static $method: "resize"(&Image src, u32 w, u32 h, ResizeFilter f <- ResizeFilter::Lanczos3, bool premultiply <- true) -> Result[Image, GraphicsError];
    $static $method: "thumbnail"(&Image src, u32 max_w, u32 max_h) -> Result[Image, GraphicsError];     # keeps aspect, Area filter on downscale
    $static $method: "crop"(&Image src, u32 x, u32 y, u32 w, u32 h) -> Result[Image, GraphicsError];
    $static $method: "pad"(&Image src, u32 l, u32 t, u32 r, u32 b, LinearRgba color) -> Image;
    $static $method: "rotate"(&Image src, float32 degrees, bool expand <- true, ImageFilter f <- ImageFilter::Bicubic, LinearRgba fill <- LinearRgba(0.0,0.0,0.0,0.0)) -> Image;
    $static $method: "transpose_flip"(&Image src, FlipOp op) -> Image;                                    # FlipH, FlipV, Rotate90/180/270, Transpose, Transverse
    $static $method: "convert"(&Image src, PixelFormat to, Option[&IccProfile] target) -> Result[Image, GraphicsError];
    $static $method: "composite"(&mut Image dst, &Image src, i32 x, i32 y, BlendMode m <- BlendMode::SrcOver) -> void;
    $static $method: "convolve"(&Image src, &Mat[float32] kernel, float32 scale <- 1.0, float32 offset <- 0.0) -> Image;
    $static $method: "gaussian_blur"(&Image src, float32 sigma) -> Image;
    $static $method: "unsharp_mask"(&Image src, float32 sigma, float32 amount, float32 threshold) -> Image;
    $static $method: "median_filter"(&Image src, u32 radius) -> Image;
    $static $method: "autocontrast"(&Image src, float32 cutoff_pct <- 0.0) -> Image;
    $static $method: "equalize"(&Image src) -> Image;                                                    # histogram equalization (luma)
    $static $method: "posterize"(&Image src, u8 bits) -> Image;   $static $method: "solarize"(&Image src, u8 threshold) -> Image;
    $static $method: "adjust"(&Image src, float32 brightness, float32 contrast, float32 saturation, float32 gamma) -> Image;
    $static $method: "histogram"(&Image src) -> $list[$arr[u32]];                                        # per channel, 256 bins (65536 for 16-bit)
    $static $method: "dither"(&Image src, DitherKind k, u8 bits) -> Image;                               # FloydSteinberg, Bayer4x4, Bayer8x8, BlueNoise, None
    $static $method: "quantize_palette"(&Image src, u16 colors, QuantMethod m) -> (Image, $list[Rgb8]);  # MedianCut, Octree, KMeansOklab
    $static $method: "ssim"(&Image a, &Image b) -> Result[float64, GraphicsError];                       # Gaussian window 11, sigma 1.5
    $static $method: "psnr"(&Image a, &Image b) -> Result[float64, GraphicsError];
}
```

Numerics: resize runs two separable passes with a precomputed per-row/column weight table (support `a` = 1/2/3, scaled by `1/scale` when downscaling so downsizing is band-limited), accumulates in `f32` (`u8`/`u16` inputs linearized via the sRGB LUT when `premultiply` and color space is sRGB), and clamps/rounds-half-even on store. Premultiplied alpha is used for every filter so transparent edges never bleed. `rotate(90.0)` is lossless (exact pixel permutation). Decoders/encoders for PNG/JPEG/WebP/AVIF/TIFF/BMP/GIF/EXR/HDR are in [`std-file-media-formats-library.md`](../file/std-file-media-formats-library.md); `Image` is their common result type.

## 12.4 Color management

`ColorSpace { Srgb, LinearSrgb, DisplayP3, Rec2020, AdobeRgb, ProPhoto, Aces2065_1, AcesCg, Rec709, Oklab, Xyz, Lab }`, `TransferFn { Srgb, Gamma(f32), Pq, Hlg, Linear, Bt1886 }`. `ColorTransform::new(src, dst, intent in {Perceptual, RelativeColorimetric, Saturation, AbsoluteColorimetric}, black_point_comp)` builds a 3x3 matrix + 1D LUT chain (matrix/TRC ICC profiles) or a 3D LUT (`17^3` default, tetrahedral interpolation) for LUT-based ICC (v2/v4 `A2B0`); `ColorTransform::apply_span` is SIMD. Gamut mapping of out-of-gamut results: `GamutMap { Clip, Oklch_Chroma_Reduce (default), RelativeMinDe }`. HDR output: `tone_map_hdr(PqNits <- 203.0 reference white)` and `Rec2100Pq`/`Hlg` swapchain formats.

```vetra
$import: { $std::graphics; }

$fn:"render_badge"(u32 w, u32 h) -> Result[Image, GraphicsError] {
    $var: FrameBuffer[LinearRgba] fb <- FrameBuffer[LinearRgba]::new(w, h);
    $var: Canvas cv <- Canvas::for_framebuffer(&mut fb, ColorSpace::LinearSrgb);
    $var: Path star <- Path::from_svg_d("M50 5 L61 38 L95 38 L67 58 L78 92 L50 71 L22 92 L33 58 L5 38 L39 38 Z")?;
    $var: Paint p <- Paint::default();
    p.shader <- Some(Shader::linear(Vec2(0.0,0.0), Vec2(100.0,100.0),
        [GradientStop{offset: 0.0, color: LinearRgba(1.0,0.8,0.1,1.0)}, GradientStop{offset: 1.0, color: LinearRgba(0.9,0.2,0.1,1.0)}], TileMode::Clamp));
    cv.scale((w as float32) / 100.0, (h as float32) / 100.0);
    cv.draw_shadow(&star, 2.0, Vec2(1.5, 2.0), LinearRgba(0.0,0.0,0.0,0.35));
    cv.draw_path(&star, &p);
    $ret ImageOps::convert(&fb.to_image(), PixelFormat::Rgba8, None);
}

$test: "canvas_even_odd_star_center_is_hole" {
    $var: Path star <- Path::from_svg_d("M50 5 L79 95 L5 38 L95 38 L21 95 Z")?;
    star.fill <- FillType::EvenOdd;
    assert_false(star.contains(Vec2(50.0, 45.0)));          # pentagon core with even-odd
    $var: Path w <- star.simplify();
    assert_true(w.bounds().max.x <= 95.001);
}

$test: "image_resize_rotate90_is_lossless" {
    $var: Image a <- gradient_image(64u, 32u);
    $var: Image r <- ImageOps::transpose_flip(&a, FlipOp::Rotate90);
    $var: Image back <- ImageOps::transpose_flip(&r, FlipOp::Rotate270);
    assert_eq(back.data, a.data);
}

$bench: "resize_lanczos3_4k_to_1080p"(iterations: 20, warmup: 3) {
    black_box(ImageOps::resize(&img4k, 1920u, 1080u, ResizeFilter::Lanczos3, true));
}
```

---

# 13. GPU RENDER HARDWARE INTERFACE & RENDER GRAPH (`$std::graphics::rhi`)

OpenGL, Vulkan, Direct3D 12, Metal and WebGPU differ in ceremony but share one object model. `$std::graphics::rhi` is the portable layer under `$std::disp` swapchains, `PathTracerPipeline` on GPU, the GPU rasterizer and the upscalers. **Every submission is asynchronous**; completion is a `Fence` that raises `$intr` (Section 11.1).

## 13.1 Object model and API mapping

| Vetra object | Vulkan | D3D12 | Metal | WebGPU | OpenGL |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `Device` | `VkDevice` | `ID3D12Device` | `MTLDevice` | `GPUDevice` | context |
| `Queue` (`Graphics`/`Compute`/`Transfer`) | `VkQueue` | command queue | `MTLCommandQueue` | `GPUQueue` | single implicit |
| `Buffer`, `Texture`, `Sampler`, `TextureView` | `VkBuffer`/`VkImage`/`VkSampler`/`VkImageView` | resource + descriptors | `MTLBuffer`/`MTLTexture` | `GPUBuffer`/`GPUTexture` | `glBuffer`/`glTexture` |
| `RenderPipeline`, `ComputePipeline` | `VkPipeline` | PSO | `MTLRenderPipelineState` | `GPURenderPipeline` | program + state |
| `BindGroupLayout`, `BindGroup` | descriptor set (layout) | root signature + tables | argument buffer | `GPUBindGroup` | uniform/texture units |
| `CommandEncoder` -> `CommandBuffer` | `VkCommandBuffer` | command list | `MTLCommandBuffer` | `GPUCommandEncoder` | immediate calls (emulated by recording) |
| `Fence`, `Semaphore` (timeline) | `VkFence`/timeline semaphore | `ID3D12Fence` | `MTLSharedEvent` | `onSubmittedWorkDone` | `glFenceSync` |
| Barriers / resource states | pipeline barriers, layouts | resource barriers | automatic hazard tracking | automatic | memory barriers |
| `Swapchain` (`$std::disp`) | `VkSwapchainKHR` | `IDXGISwapChain` | `CAMetalLayer` | canvas context | default framebuffer |

Backends compiled per target: `Vulkan` (Linux/Windows/Android), `D3d12` (Windows), `Metal` (macOS/iOS), `WebGpu` (browser/WASM), `GlCore45` (legacy), `Software` (the CPU rasterizer of Section 4, always available, bit-exact reference). `BackendKind::Auto` picks the first available in that order; absent backend -> `ERR_GFX_BACKEND_UNAVAILABLE`.

## 13.2 API

```vetra
$enum: BackendKind : u8 { Auto = 0, Vulkan = 1, D3d12 = 2, Metal = 3, WebGpu = 4, GlCore45 = 5, Software = 6 }
$enum: QueueKind : u8 { Graphics = 0, Compute = 1, Transfer = 2 }
$enum: TextureFormat : u8 { R8Unorm, Rg8Unorm, Rgba8Unorm, Rgba8Srgb, Bgra8Unorm, R16Float, Rgba16Float, R32Float, Rgba32Float, Rg11B10Float, Rgb10A2Unorm, Depth32Float, Depth24Stencil8, Bc1, Bc3, Bc4, Bc5, Bc6hUfloat, Bc7, Etc2Rgba8, Astc4x4, Astc6x6, Astc8x8 }
$enum: BufferUsage : u16 { Vertex = 1, Index = 2, Uniform = 4, Storage = 8, CopySrc = 16, CopyDst = 32, Indirect = 64, AccelStruct = 128 }   # bit flags, OR-combinable
$enum: LoadOp : u8 { Load, Clear, DontCare }
$enum: StoreOp : u8 { Store, Discard }

$struct: BufferDesc { u64 size; u32 usage; $vmem_tier tier <- $vmem.$tier1_vram; bool mapped_at_creation <- false; }
$struct: TextureDesc { u32 width; u32 height; u32 depth_or_layers <- 1u; u8 mips <- 1u; u8 samples <- 1u; TextureFormat format; u32 usage; }

$cls: "Device" {
    $static $method: "create_async"(BackendKind kind, Option[&GpuGraphicsCapabilities] caps <- None, bool validation <- false) -> $handle[Result[Device, GraphicsError]];
    $mtd:"create_buffer"(&BufferDesc d) -> Result[Buffer, GraphicsError];
    $mtd:"create_texture"(&TextureDesc d) -> Result[Texture, GraphicsError];
    $mtd:"create_render_pipeline"(&RenderPipelineDesc d) -> Result[RenderPipeline, GraphicsError];
    $mtd:"create_compute_pipeline"(&ComputePipelineDesc d) -> Result[ComputePipeline, GraphicsError];
    $mtd:"create_fence"() -> Fence;
    $mtd:"queue"(QueueKind k) -> Queue;
    $mtd:"write_buffer_async"(&Buffer b, u64 offset, Span[u8] data) -> $handle[Result[void, GraphicsError]];   # via staging $tier2_dram + DMA
    $mtd:"read_buffer_async"(&Buffer b, u64 offset, u64 len) -> $handle[Result[$buf[u8], GraphicsError]];
    $mtd:"memory_stats"() -> DeviceMemoryStats;                 # bytes per tier, fragmentation, residency
}

$cls: "Queue" {
    $mtd:"submit_async"(&$list[CommandBuffer] cmds, &$list[Fence] wait, &$list[Fence] signal) -> $handle[Result[void, GraphicsError]];
}

$cls: "Fence" {
    $mtd:"wait_async"(u64 value, u64 timeout_ns <- 0u64) -> $handle[Result[void, GraphicsError]];   # ERR_GFX_TIMEOUT on expiry
    $mtd:"completed_value"() -> u64;                                                                   # atomic load, non-blocking
}

$cls: "CommandEncoder" {
    $mtd:"begin_render_pass"(&RenderPassDesc d) -> RenderPassEncoder;
    $mtd:"begin_compute_pass"() -> ComputePassEncoder;
    $mtd:"copy_buffer_to_buffer"(&Buffer src, u64 so, &Buffer dst, u64 dof, u64 len) -> void;
    $mtd:"copy_buffer_to_texture"(&Buffer src, &Texture dst, &TextureCopyRegion r) -> void;
    $mtd:"blit_generate_mips"(&Texture t) -> void;
    $mtd:"finish"() -> Result[CommandBuffer, GraphicsError];       # validation layer reports ERR_GFX_RESOURCE_STATE here
}
```

Shaders are Vetra compute/graphics kernels compiled by the backend to SPIR-V / DXIL / MSL / WGSL / PTX / AMDGPU ISA by the Vetra GPU code generators of the bootstrap docs (never through a foreign compiler at run time).

> **PENDING CONVENTION (R2-E3-06)**: shader entry-point marking (`@vertex`, `@fragment`, `@compute` or an attribute `@shader(stage)`), resource-binding attributes (`@group`, `@binding`) and a `$kernel` declaration are not defined by the conventions; C/GLSL use `main` plus layout qualifiers, HLSL semantics, WGSL `@vertex/@group/@binding`, Rust-GPU `#[spirv(..)]`, CUDA `__global__`. Proposed: `@shader(stage: vertex|fragment|compute)` and `@binding(group, index)` on `$fn` parameters; `RenderPipelineDesc` holds `Fn` references until then.

## 13.3 Render graph (frame graph)

`RenderGraph` records passes with declared reads/writes (`TextureHandle`/`BufferHandle`), then **compiles**: (1) culls passes whose outputs are unused, (2) topologically sorts, (3) inserts the minimal barriers/layout transitions, (4) aliases transient textures with disjoint lifetimes into shared `$tier1_vram` heaps (greedy interval coloring; typical saving 40-60% of G-buffer memory), (5) schedules independent passes on the async-compute queue (`QueueKind::Compute`) with timeline-fence waits. Execution returns a `$handle[Result[FrameStats, GraphicsError]]`. The `graphics_frame_render_fsm` of Section 9 drives one `RenderGraph` per frame.

```vetra
$cls: "RenderGraph" {
    $static $method: "new"(&Device dev) -> RenderGraph;
    $mtd:"import_texture"(&Texture t, ResourceState initial) -> TextureHandle;
    $mtd:"create_transient"(&TextureDesc d) -> TextureHandle;                     # lifetime = first..last use
    $mtd:"add_pass"(str name, QueueKind q, &$list[TextureHandle] reads, &$list[TextureHandle] writes, Fn[void(&mut CommandEncoder)] record) -> void;
    $mtd:"compile"() -> Result[CompiledGraph, GraphicsError];
    $mtd:"execute_async"(&CompiledGraph g, &Queue q) -> $handle[Result[FrameStats, GraphicsError]];
}
```

## 13.4 Worked example: GPU compute pass writing a texture, async readback

```vetra
$import: { $std::graphics; $std::graphics::rhi; }

$fn:"gpu_blur_and_read"(&Image src) -> Result[$buf[u8], GraphicsError] {
    $var: Device dev <- $await Device::create_async(BackendKind::Auto, None, false)?;
    $var: TextureDesc td <- TextureDesc { width: src.width, height: src.height, depth_or_layers: 1u, mips: 1u8, samples: 1u8,
                                         format: TextureFormat::Rgba8Unorm, usage: 0x5u32 };      # 0x1 sampled | 0x4 storage
    $var: Texture tex <- dev.create_texture(&td)?;
    $await dev.write_buffer_async(&staging_for(&dev, src)?, 0u64, src.data.as_span())?;
    $var: RenderGraph g <- RenderGraph::new(&dev);
    $var: TextureHandle h <- g.import_texture(&tex, ResourceState::Undefined);
    g.add_pass("blur", QueueKind::Compute, [h], [h], ($lambda(enc): enc.begin_compute_pass().dispatch(blur_pipeline(&dev)?, src.width / 8u, src.height / 8u, 1u)));
    $var: CompiledGraph cg <- g.compile()?;
    $await g.execute_async(&cg, &dev.queue(QueueKind::Compute))?;
    $ret $await dev.read_buffer_async(&readback_of(&tex), 0u64, (src.width * src.height * 4u) as u64);
}
```

---

# 14. MATH, COLOR, TEXTURE-COMPRESSION & MESH-I/O COMPLETION

## 14.1 GLM / DirectXMath / `glam` parity (`$std::graphics::math`)

Types added to Section 2: `Mat2x2`, `Mat3x3`, `Mat4x4` (column-major, `@align(16)` columns), `Vec2i/3i/4i`, `Vec2u/3u/4u`, `Vec2d/3d/4d` (`float64`), `Quatd`, `Transform { Vec3 translation; Quat rotation; Vec3 scale; }`, `Plane { Vec3 n; float32 d; }`, `Triangle`, `Capsule`, `Line3`, `Rect`, `Rgb8`, `Rgba8`, `Half` (`float16`).

| Group | Functions |
| :--- | :--- |
| vectors | `dot`, `cross`, `normalize` (zero vector -> zero, no NaN), `length`, `length_sq`, `distance`, `reflect`, `refract(eta)`, `lerp`, `smoothstep`, `clamp`, `min/max`, `abs`, `floor/ceil/fract`, `mod`, `step`, `faceforward`, `project_on`, `reject_from`, `angle_between`, `barycentric(p,a,b,c)`, `orthonormal_basis(n)` (Duff et al. branchless) |
| matrices | `mul`, `transpose`, `determinant`, `inverse` (closed-form 2/3/4; `Option` on `|det| < eps`), `inverse_affine`, `trs(t, r, s)`, `decompose(&Mat4x4) -> Option[Transform]`, `normal_matrix`, `look_at_lh/rh`, `perspective_rh_zo/rh_no/lh_zo`, `perspective_reverse_z_finite`, `orthographic_lh/rh_no`, `frustum`, `infinite_perspective`, `viewport`, `unproject(winxyz, mvp, viewport)`, `project`, `pick_ray(px, py, inv_vp)` |
| quaternions | `from_axis_angle`, `from_euler(order)`, `to_euler(order)`, `from_rotation_arc(a,b)`, `from_mat3`, `to_mat3`, `slerp`, `nlerp`, `squad`, `conjugate`, `inverse`, `rotate(v)`, `angle`, `axis`, `look_rotation(fwd, up)`, `swing_twist(axis)` |
| conventions | handedness and depth range are explicit in names (`_rh_zo` = right-handed, `[0,1]` depth); no function depends on a global convention flag |
| numerics | all `f32` ops are IEEE-754 round-to-nearest, no fast-math reassociation, so results are identical on x86-64 AVX2/AVX-512 and ARM64 NEON; FMA is **not** contracted unless the function is documented `_fast` (`normalize_fast` uses `rsqrt` + one Newton step, relative error `<= 2^-22`) |

Geometry predicates: `ray_aabb`, `ray_sphere`, `ray_plane`, `ray_triangle_mt`, `ray_triangle_watertight`, `aabb_aabb`, `sphere_sphere`, `obb_obb` (SAT, 15 axes), `frustum_aabb` (p-vertex test), `triangle_triangle` (Moller 1997), `closest_point_triangle` (Ericson), `segment_segment_distance`, `point_in_polygon` (winding), `convex_hull_2d` (Andrew monotone chain, `O(n log n)`), `polygon_area/centroid`, `minimum_bounding_circle` (Welzl, expected `O(n)`), `triangulate_polygon` (ear-clipping with holes, `O(n^2)`, or constrained Delaunay `O(n log n)`).

## 14.2 Texture compression (`$std::graphics::texture`)

| Format | Block | bits/px | Encoder | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `Bc1`/`Bc2`/`Bc3` (DXT1/3/5) | 4x4 / 8 or 16 B | 4 / 8 | range-fit + cluster-fit | `Bc1` punch-through alpha |
| `Bc4`/`Bc5` | 4x4 / 8, 16 B | 4 / 8 | min-max + refinement | single/dual channel (normal maps `Bc5`) |
| `Bc6h` | 4x4 / 16 B | 8 | 14-mode HDR | unsigned/signed half |
| `Bc7` | 4x4 / 16 B | 8 | 8-mode, partition search (quality levels 0..5) | high quality LDR |
| `Etc2Rgba8` | 4x4 / 16 B | 8 | | mobile GL ES 3.0 |
| `Astc4x4..12x12` | variable | 8..0.89 | color-endpoint search, weights quantization | LDR/HDR profiles |

`TextureCodec::encode_async(&Image, TextureFormat, quality, srgb) -> $handle[Result[$buf[u8], GraphicsError]]` runs block-parallel on `$worker_pool`; `decode` is the reference decoder (bit-exact against the format specs). Mip generation: `generate_mips(&Image, MipFilter { Box, Kaiser, Lanczos3 }, normal_map: bool, alpha_coverage_preserve: bool)`; sRGB textures are filtered in linear space; normal maps are renormalized per level.

## 14.3 Mesh and scene I/O completion (`$std::graphics::mesh`)

| Format | Read | Write | Details |
| :--- | :--- | :--- | :--- |
| Wavefront `.obj` + `.mtl` | yes | yes | `v/vt/vn/f`, negative indices, groups/objects/smoothing groups, n-gon faces triangulated by ear clipping, `usemtl` materials; MTL `Kd Ks Ns d map_*` -> PBR via documented mapping |
| `.ply` ASCII / binary LE / BE | yes | yes | arbitrary vertex/face properties preserved as attribute columns, list properties with any count/index type |
| `.stl` ASCII / binary | yes | yes | binary 80 B header + `u32` count validated against file length; vertices welded on request (STL stores none) |
| glTF 2.0 `.gltf`/`.glb` | yes | yes | accessors with `byteStride`, sparse accessors, `KHR_materials_{unlit,clearcoat,sheen,transmission,volume,ior,specular,emissive_strength}`, `KHR_texture_transform`, `KHR_draco_mesh_compression` (decode), `EXT_meshopt_compression` (decode), `KHR_mesh_quantization`, `EXT_texture_webp`; skins, morph targets, animations (`translation/rotation/scale/weights`, `LINEAR/STEP/CUBICSPLINE`) |
| OFF / `.3mf` / `.usd` | OFF yes; `.3mf` yes (zip via archive lib) | OFF, `.3mf` | USD: N-A (full scene description runtime out of scope) |
| FBX / Collada | N-A | N-A | proprietary / legacy; convert to glTF offline |

Mesh operations beyond Section 9: `weld_vertices(eps)`, `compute_normals(angle_weighted: bool, smoothing_angle)`, `compute_tangents_mikktspace`, `flip_winding`, `remove_degenerate_triangles`, `fill_holes` (ear-clipping on boundary loops), `remesh_isotropic(target_edge_len, iterations)`, `unwrap_uv(UvMethod { LSCM, ABF, Xatlas_Charts })`, `bake_ao(rays, max_dist)`, `meshlets(max_verts=64, max_tris=124)` (GPU mesh-shader clusters), `generate_lods(ratios)` via QEM, `boolean(&IndexedMesh, MeshBool)` (exact predicates, `Union/Intersect/Difference`), `closest_point(&BvhTree, p)`, `signed_distance_field(&IndexedMesh, voxel, band)` (fast sweeping), `voxelize(conservative: bool)`.

```vetra
$test: "mesh_stl_binary_length_is_validated" {
    $var: $buf[u8] bad <- stl_bytes_with_declared_triangles(100u32, 10u32);       # header says 100, body holds 10
    $match: IndexedMesh::from_stl_bytes(&bad) {
        Err(e) => assert_eq(e, GraphicsError::ERR_GFX_FORMAT_PARSE),
        Ok(_)  => $fail("length mismatch must be rejected"),
    }
}

$test: "math_inverse_affine_matches_general_inverse" {
    $var: Mat4x4 m <- trs(Vec3(1.0, 2.0, 3.0), Quat::from_axis_angle(Vec3(0.0, 1.0, 0.0), 0.7), Vec3(2.0, 2.0, 2.0));
    $var: Mat4x4 a <- inverse_affine(&m);
    assert_true(max_abs_diff(&mul(&m, &a), &Mat4x4::identity()) < 1.0e-5);
}

$bench: "bvh_sah_build_1m_triangles"(iterations: 3, warmup: 1) {
    black_box(BvhTree::build_sah_binned(&mesh_1m, 16));
}
```

---

# 15. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 15.1 Cross-Language Parity Map

| Capability | C / C++ (GLM / Embree / PBRT / OptiX) | Python (`trimesh` / `taichi` / `mitsuba`) | Rust (`glam` / `parry` / `nannou`) | Java (JOML / LWJGL) | Vetra `$std::graphics` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Graphics math & colorimetry | `glm::vec3`, `quat`, `sRGB` | `numpy`, `colour-science` | `glam`, `palette` | `joml` | `Vec2`..`Vec4`, `Quat`, `Ray`, `AABB`/`OBB`, `LinearRgb`, `Oklab`, `SpectralSample` |
| Curves, splines & NURBS | `tinynurbs` | `geomdl`, `scipy.interpolate` | `kurbo`, `lyon` | `java.awt.geom` | `CubicBezier2/3`, `RationalBezier3`, `NurbsCurve3/Surface3`, `Clothoid2`, `ArcLengthTable` |
| Isosurface & CSG | `libigl`, OpenVDB | `skimage.measure.marching_cubes`, `trimesh` | `isosurface` | custom | `SdfField3D`, `MarchingSquares2D`, `MarchingCubes3D`, `DualContouringQef` |
| BVH & Path Tracing | Intel `Embree`, `pbrt-v4` | `mitsuba3` | `bvh`, `tray_tracer` | `Sunflow` | `BvhTree`, `PacketMbvh8`, `PathTracerPipeline`, `DisneyPrincipledMaterial`, `SvgfDenoiser` |
| Neural upscaling & VFG | NVIDIA Streamline / AMD FidelityFX | custom | custom | custom | `GpuCapsDetector`, `DlssUpscaler`, `DlssRayReconstruction`, `FsrUpscaler`, `VariableFrameGenerator` |
| Rigging, IK & Cloth | `ozz-animation`, PhysX | `pybullet` | `fyrox-animation` | custom | `SkeletonRig` (DQS), `FabrikIkSolver`, `SpringSolver`, `XpbdClothSolver` |
| 2D vector canvas | Cairo `cairo_t`, Skia `SkCanvas`, Qt `QPainter` | `pycairo`, `skia-python`, `Pillow ImageDraw`, `matplotlib` Agg | `tiny-skia`, `vello`, `piet` | Java2D `Graphics2D` | `Canvas`, `Path`, `Paint`, `Shader` (Section 12) |
| Image processing | libvips, stb_image_resize | `Pillow ImageOps/ImageFilter`, `scikit-image` | `image`, `imageproc`, `fast_image_resize` | `BufferedImage`, `ImageIO` | `ImageOps`, `ColorTransform` (Section 12.3-12.4) |
| GPU API | Vulkan / D3D12 / Metal / OpenGL | `wgpu-py`, `moderngl`, `vulkan` | `wgpu`, `ash`, `glow` | LWJGL, JOGL | `rhi::Device`, `Queue`, `Fence`, `RenderGraph` (Section 13) |
| Texture compression | `bc7enc`, `astcenc`, `basis_universal` | `texture2ddecoder` | `texpresso`, `intel_tex` | n/a | `TextureCodec` (Section 14.2) |
| Math library | GLM, DirectXMath | `numpy-quaternion`, `pyrr` | `glam`, `nalgebra` | JOML | Section 2 + 14.1 |
| Graphviz / Mermaid / matplotlib concepts | Graphviz `libcgraph` | `matplotlib`, `graphviz` | `plotters`, `layout` | JFreeChart | diagram layout = [`std-flowchart-library.md`](../core/std-flowchart-library.md); charts = [`std-devtools-gui-library.md`](../devtools/base/std-devtools-gui-library.md) over `Canvas` (N-A as a separate chart API here) |

## 15.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `BvhTree::build_sah_binned` / `pack_mbvh8` | `O(N log N)` build; `O(log N)` 8-wide SIMD ray | Contiguous 64B-aligned `$arr` in `$tier1_vram` / `$tier2_dram` | Concurrent ray queries safe (read-only operation) | `Result[..., GraphicsError]` (`ERR_GFX_EMPTY_INPUT`) |
| `MarchingCubes3D::extract` | `O(V_x · V_y · V_z)` cells | Returns owned `IndexedMesh` (`weld_vertices: true` hashes corners) | Parallel cell evaluation on `$tc` | — |
| `PathTracerPipeline::render_tiles` | `O(pixels · spp · bounces · log N)` | Mutates `&mut FrameBufferHdr` in `$tier1_vram` | Tile-parallel (`MIME`) across GPU SMs / CPU SIMD | — |
| `SvgfDenoiser::filter_atrous` | `O(iterations · pixels)` | Ping-pong `$pbuf` / `$tier1_vram` history buffers | Single pipeline stream | — |
| `VariableFrameGenerator::generate_and_present` | `O(pixels)` optical flow + synthesis | Reads `prev_hudless` & `upscaled_hdr`; presents to `&mut Swapchain` | Presentation thread | `Result[VfgFrameDecision, GraphicsError]` |
| `SkeletonRig::solve_ik_fabrik` | `O(iters · chain_len)` | Mutates joint transforms in-place | Exclusive (mutating operation) | — |

## 15.3 Edge Cases & Rendering Invariants

1. **Scene-cut bypass in `VariableFrameGenerator`**: when optical-flow motion vectors exceed the disocclusion threshold (hard camera cut), `VFG` sets `N_t = 0` and presents the native frame directly to prevent ghosting artifacts.
2. **Ray-epsilon & self-intersection**: `WhittedRayTracer` and `PathTracerPipeline` offset shadow/bounce ray origins by `1e-4` along the geometric normal to prevent shadow acne on grazing triangles.
3. **Degenerate Bézier / zero-length tangents**: `ArcLengthTable::t_at_fraction` clamps `fraction` to `[0.0, 1.0]` and handles zero-length control polygons without division by zero.
4. **Quaternion antipodal hemisphere in DQS**: `SkeletonRig::skin_mesh_dqs` aligns dual-quaternion signs (`dot(q_0, q_i) >= 0`) before blending to prevent candy-wrapper collapse at `180°` joint twists.
5. **`MarchingCubes3D` empty bounds / too-coarse `voxel_size`**: if no isosurface zero-crossing exists inside `bounds`, `extract` returns an empty `IndexedMesh` (`0` triangles) cleanly.
6. **Device loss**: any `*_async` GPU handle may complete with `ERR_GFX_DEVICE_LOST`; the `Device` and every object created from it become invalid (use after loss returns the same error, never UB); the application recreates the device and re-uploads from retained CPU/`$tier2_dram` data.
7. **Out-of-memory fallback**: `create_texture`/`create_buffer` in `$tier1_vram` failing with `ERR_GFX_OUT_OF_MEMORY` may be retried by the caller with a smaller `mips`/format or in `$tier2_dram` (host-visible); the library never silently demotes.
8. **Blend determinism**: CPU compositing uses exact rational rounding (`(a*b + 127) / 255` style with the Blinn correction) so `u8` results are identical on every ISA; GPU results may differ by 1 ULP-level and are compared with tolerance in cross-backend tests.
9. **Path degeneracies**: zero-area closed paths fill nothing; zero-length stroked segments draw caps only for round/square; NaN coordinates make the whole `draw_path` a no-op and return `ERR_GFX_DEGENERATE_GEOMETRY` from the checked `try_draw_path`.
10. **Resize edge**: `resize` to the same size returns a copy; `w == 0 || h == 0` -> `ERR_GFX_INVALID_PARAMETER`; 16-bit and float images are never quantized through 8 bits.
11. **Texture encode**: dimensions need not be multiples of the block size (edge blocks replicate edge texels); `Bc6h` input must be finite (NaN -> `ERR_GFX_NUMERIC`).

## 15.4 Performance, Platform & Test Guidance

- **Vendor Backend Dispatch**: `GpuCapsDetector::query_primary()` selects `DlssUpscaler` / `DlssRayReconstruction` on NVIDIA Tensor/RT/OFA hardware and `FsrUpscaler` (WMMA/AsyncFlow) on AMD RDNA3/4, falling back to spatial Lanczos/RCAS on software/CPU targets.
- **Testing & Benchmarks**:
  - **Watertightness & Euler characteristic**: verify `MarchingCubes3D::extract(..., weld_vertices: true)` on a closed `SdfField3D::sphere` yields a manifold `HalfEdgeMesh` with zero boundary edges.
  - **Energy conservation & furnace test**: verify `DisneyPrincipledMaterial` with unit white albedo under a uniform white environment passes the white-furnace energy conservation test within `1e-3`.
  - **Benchmarks**: measure Mrays/s for `PacketMbvh8` traversal, ms/frame for `SvgfDenoiser::filter_atrous(5)`, and frame-pacing jitter (`us`) under `VfgGenerationMode::AdaptiveVrrTarget`.
- **Cross-backend conformance**: render the same scene on `Software` (reference) and each GPU backend; compare with SSIM `>= 0.995` and mean absolute error `<= 1/255` on `Rgba8`; the `Software` result is the golden image.
- **Not provided**: OpenGL immediate mode (`glBegin/glEnd`), fixed-function pipeline, Vulkan raw `VkStructureType` chains (hidden behind descriptors), CUDA/OptiX-specific APIs (vendor paths are inside `PathTracerPipeline`/upscalers), matplotlib's stateful `pyplot` interface, Pillow's `ImageFont`/text layout (text shaping is the text layer; `Canvas::draw_glyph_run` consumes shaped glyphs), FBX/Collada, USD.

- **Cross-links**: [`std-disp-library.md`](std-disp-library.md), [`std-flowchart-library.md`](../core/std-flowchart-library.md), [`std-data-structures-library.md`](../core/std-data-structures-library.md).


---

# 16. VERIFIED RASTERISATION, CLIPPING, COMPOSITING AND COLOR CONTRACTS

This section turns the classic algorithms of 4.1, 4.2, 12.1 and 12.4 into exact, testable contracts. Everything below was checked by running code on the development host (x86-64 with AVX-512 and BMI2, Intel Xeon Gold 6230R): **EXACT** = Python with `Fraction` or integer arithmetic against a brute-force definition; **RUN** = the listed assembly, assembled with gcc/binutils and executed in a C harness against a reference; **ASM** = assembled for AArch64 (clang 21.1.8), not executed; **DOC** = standard or vendor text not re-checked here (**UNVERIFIED**). The numbers are the `$test` known answers of the `Software` backend; the GPU backends are only required to agree within the tolerances of 15.4.

## 16.1 Lines: Bresenham tie rule, symmetry and the integer error term

| Fact | Checked |
| :--- | :--- |
| Error-term form (`dx = abs(x1-x0)`, `dy = -abs(y1-y0)`, `err = dx + dy`; `e2 = 2*err`; step x when `e2 >= dy`, step y when `e2 <= dx`) in all 8 octants | **EXACT**: all `841` segments from the origin to `|x|,|y| <= 14`: exactly one pixel per major-axis step and the minor coordinate within `1/2` of the exact line |
| The decision-variable loop `D = 2*dy - dx`, "step y when `D >= 0`", `D += 2*dy` or `D += 2*(dy-dx)` (first octant `dx >= dy >= 0`, `dx + 1` pixels) | **RUN** (the listing, assembled): equals **round-half-up** `y = floor(dy*i/dx + 1/2)` for all `2 144` lines with `dx <= 64`; differs from round-half-down in `714` of them (the lines that contain tie pixels; `1 944` tie pixels occur in the set) |
| Direction symmetry | **EXACT**: `line(a, b)` equals the reverse of `line(b, a)` for only `561` of `841` segments: ties resolve by direction. Rule: to make the pixel set independent of the order of the endpoints (caps, closed polygons, retained-mode diffing), order the endpoints canonically (lexicographic `(y, x)`) before rasterising |
| Limits of the assembly listing | handles only the first octant, never clips, pitch is in pixels, writes exactly `dx + 1` pixels (a clipped line must be clipped first, 16.5) |

## 16.2 Circles and ellipses

| Fact | Checked |
| :--- | :--- |
| Midpoint circle, `d = 1 - r`, `d += 2x + 3` or `d += 2(x - y) + 5` (`y` decremented) | **EXACT**: the pixel set equals the nearest-integer circle `y = round(sqrt(r^2 - x^2))` on the first octant for **every** `r` in `1..399` (tie `x^2 + y^2 = (y + 1/2)^2` cannot occur: `4(r^2 - x^2)` is even); largest distance of a plotted pixel centre to the circle `0.4981` px for `r < 200` |
| Two-region midpoint ellipse with the decision variable kept as an exact rational (`1/4` term) | **EXACT**: the outline is 8-connected for all `rx, ry` in `1..29`; distance of every plotted pixel to the true ellipse `<= 0.492` px over the shapes `(8,8) (20,10) (10,20) (40,7) (7,40) (59,59) (5,30)` |
| Same ellipse against "per-axis nearest rounding" (`y = round(ry*sqrt(1 - x^2/rx^2))` per column in region 1, `x = round(...)` per row in region 2) | **EXACT**: differs in `154` of `137 128` pixels for `rx, ry` in `8..59` (and for thin ellipses with `rx` of 1 to 7); therefore the contract of `$std::graphics::raster` ellipses is **the named midpoint algorithm**, never "the nearest pixels" |

## 16.3 Anti-aliased lines (Wu)

At each integer major-axis step the two pixels straddling the line get coverage `1 - f` and `f` (`f` = fractional minor coordinate): the pair sums to `1` exactly. **EXACT** comparison with the true area of a unit-thickness band: maximum deviation `0.149` over random slopes `<= 1` (zero for horizontal lines, growing with slope). Wu is therefore a distance-weighted approximation, not area coverage; the analytic coverage of 12.1 (`AnalyticCoverageMask`) is the reference for paths and the two must not be mixed in one conformance test.

## 16.4 Triangle and polygon rasterisation

- **Scanline polygon fill, even-odd** (edge `[y_min, y_max)` half-open, sample at pixel centres `y + 1/2`, span `x` from `ceil(a - 1/2)` while the centre `x + 1/2 < b`): **EXACT**, `300` random self-intersecting integer polygons: identical to a per-pixel-centre point-in-polygon test (`0` mismatches). Two triangles that split a convex quadrilateral along its diagonal: no pixel drawn twice and the union equals the quad fill in every convex case tested (`0` overlaps, `0` gaps): the half-open rule is what makes shared edges watertight.
- **Pineda edge functions in 16-pixel AVX-512 spans** (`vpternlogd` imm `0xFE` ORs the three sign bits, `vptestnmd` against `0x80000000` gives the coverage mask, `vcmpps ... {k1}` the early-Z mask, masked `vmovaps`/`vmovdqa32` stores, then `E += 16*A`, `Z += 16*dZ`): **RUN**, `20 000` random spans of 16 to 64 pixels (`800 592` lanes, `100 055` covered): `0` mismatches in the z-buffer and colour buffer against a scalar reference. **Defects of the listing**: the mnemonic is `vptestnmd` (the source's `vptestnmdd` does not assemble); the test `E >= 0` counts pixels exactly on an edge as inside for **both** neighbouring triangles, so shared edges are drawn twice: the top-left rule requires biasing each non-top-left edge by `-1` in the fixed-point edge function (snap vertices to a `2^-8` grid, edge values in `i32` as the listing assumes); `count` must be a multiple of 16 or the last span must be masked (the loop writes whole 64-byte lines).
- **Perspective-correct interpolation**: `u = (sum b_i u_i / w_i) / (sum b_i / w_i)` with screen-space barycentrics `b_i` equals the true 3-D barycentric interpolation **exactly** (`Fraction` arithmetic, `500` random triangles); `1/w` and `u/w` are the screen-linear quantities.
- **Morton (Z-order) address**: `pdep(x, 0x55555555) | pdep(y, 0xAAAAAAAA)` (BMI2): **RUN**, identical to the bit-by-bit interleave for all `1024 x 1024` `(x, y)`. `pdep` is a single fast instruction on Intel since Haswell and on AMD from Zen 3, but microcoded (very slow) on earlier AMD cores (**DOC**, UNVERIFIED); a table-driven or magic-number interleave is the portable form. GPUs do not store textures in plain Morton order (vendors use their own tiling: block-linear on NVIDIA, swizzle modes on AMD: **DOC**, UNVERIFIED), so Morton is a CPU-side tiling option of `$std::graphics::texture`, not a model of the GPU.

## 16.5 Clipping

**EXACT** (rational endpoints, window `[0, 10]^2`): Cohen-Sutherland (outcodes, repeated intersection with the violated boundary) and Liang-Barsky (parametric `t0, t1` against the four `p, q` pairs) agree on accept/reject **and** on the clipped end points for all `20 000` random segments, and on the degenerate cases (segment on the border, point, corner diagonal, vertical, horizontal). With binary floating point the two compute the intersections in different orders and differ in the last bits; a conformance test compares them with a tolerance, or runs both in exact or integer arithmetic.

## 16.6 Compositing: exact `x / 255` and Porter-Duff

- **Exact byte division.** For every product `x` in `[0, 65025]` (**EXACT**, all values): `(t + (t >> 8)) >> 8` with `t = x + 128` equals `round(x / 255)`; so do `(x + 127) / 255` (integer division; ties cannot occur because `x/255 = k + 1/2` has no integer solution) and the AArch64 form `urshr v, x, #8` then `raddhn` (`(x + ((x + 128) >> 8) + 128) >> 8`). The truncating form `(x + 1 + (x >> 8)) >> 8` equals `floor(x / 255)` for all `x`. The popular `(x * 257 + 32768) >> 16` is **not** exact: it differs from `round(x / 255)` for `126` of `65 026` inputs. (This confirms the "`(a*b + 127) / 255` with the Blinn correction" statement of 15.3 item 8.)
- **SRC_OVER on premultiplied 8-bit pixels** (`vpmovzxbw`, alpha broadcast with `vpshufhw`/`vpshuflw` imm `0xFF`, `255 - A`, `vpmullw`, the exact division above, `vpaddusw`, `vpmovwb`): **RUN**, `200 000` iterations of 8 random premultiplied pixel pairs: `0` mismatches against `out = src + round(dst * (255 - src.a) / 255)` per channel. The widening `vpmovzxbw zmm, ymm` converts **32 bytes = 8 pixels**, so the kernel handles 8 pixels per call, not 16 as the source claims; 16 pixels per iteration need two such halves (or `vpunpcklbw`/`vpunpckhbw`). The AArch64 mnemonic is `raddhn` (there is no `uraddhn`): `umull`, `urshr`, `raddhn`, `uqadd` assemble (**ASM**).
- **Porter-Duff algebra** (**EXACT**, `Fraction`, `2 000` to `3 000` random premultiplied pairs): `over` is associative; the twelve operators `Src`, `Dst`, `SrcOver`, `DstOver`, `SrcIn`, `DstIn`, `SrcOut`, `DstOut`, `SrcAtop`, `DstAtop`, `Xor`, `Plus` (saturating) of `BlendMode` (`Clear` is the zero pixel) keep `0 <= c <= a <= 1`; identities `over = src + dstOut`, `atop = srcIn + dstOut`, `xor = srcOut + dstOut`; the straight-alpha formula `c = (cs*as + cd*ad*(1 - as)) / a` equals the premultiplied result after premultiplying and un-premultiplying. 8-bit premultiplication is lossy: of the `65 280` straight `(c, a)` pairs with `a >= 1`, `32 385` do not survive `premultiply` then `unpremultiply` unchanged, so compositing must stay premultiplied and convert once at the boundary, as `Canvas` (12.1) does.

## 16.7 sRGB transfer functions (IEC 61966-2-1)

`to_linear(c) = c / 12.92` for `c <= 0.04045`, else `((c + 0.055) / 1.055)^2.4`; `to_srgb(l) = 12.92 l` for `l <= 0.0031308`, else `1.055 l^(1/2.4) - 0.055`. **EXACT** (double): float round trip `3.3e-16`; the two branches are discontinuous only by the rounding of the published constants (`2.85e-8` at `0.0031308`, `2.33e-9` at `0.04045`); all 256 eight-bit codes round-trip through linear and back in double; storing the linear value in 8 bits keeps only `183` distinct values of the 256 sRGB codes (hence 16-bit or float linear formats for blending, 12.4); `x^2.2` deviates from the exact curve by up to `0.0085` (`2.2%` of full scale); `to_linear(0.5) = 0.214041`, `to_srgb(0.5) = 0.735357`, `to_linear(128/255) = 0.21586`.

## 16.8 Traversal loops: grid DDA, sphere tracing, Bezier flattening

- **Amanatides-Woo grid DDA** (`tMax`, `tDelta`, step the axis with the smaller `tMax`): **EXACT**, `2 000` random rays, 12 steps: the cell sequence equals a fine-sampled ray (`0` mismatches). An exact corner crossing (`tMax` equal on both axes) is a tie: the rule must be stated (`tMax[0] < tMax[1]` steps `y` on a tie).
- **Sphere tracing** with the signed distance as the step (Lipschitz-1 field): **EXACT**, `2 000` rays against a circle: agrees with the analytic ray-circle hit in every non-grazing case (`|discriminant| >= 1e-3`); a step must be capped (`s > far`) and the hit tolerance fixed, or grazing rays loop.
- **Bezier flattening, Wang's bound for a cubic**: `n = ceil(sqrt(3 M / (4 tol)))` uniform segments, `M = max(|P0 - 2 P1 + P2|, |P1 - 2 P2 + P3|)`, guarantees every point of the curve within `tol` of the polyline: **RUN**, `20 000` random cubics in a `400 x 400` box with `tol = 0.25`: `0` violations, worst observed deviation `0.976 tol` (the bound is nearly tight). Forward differencing (`B += d1; d1 += d2; d2 += d3`, three additions per point) in **float32** accumulates error with the step count: maximum absolute error `5.9e-4` px at `n = 16`, `2.6e-3` at `64`, `9.2e-3` at `256`, `4.0e-2` at `1024`, `0.165` at `4096` (coordinates up to 1000): use `f64` or a fixed-point accumulator for `n > 256`, or restart the differences per chunk. The initial differences are `d1 = a h^3 + b h^2 + c h`, `d2 = 6 a h^3 + 2 b h^2`, `d3 = 6 a h^3` for `B(t) = a t^3 + b t^2 + c t + d`, `h = 1/n`.

## 16.9 Corrections to the source material (graphics part)

| Claim in the saved chat | Checked statement |
| :--- | :--- |
| `vptestnmdd k1, zmm8, zmm_sign_bit_mask` | no such mnemonic; `vptestnmd` (assembler error otherwise) |
| AVX-512 Porter-Duff "blends 16 RGBA8888 pixels per iteration" | the listing converts 32 bytes: 8 pixels (RUN above) |
| "`UQRSHRN / SRSHR`" heading and `uraddhn` | `urshr` and `raddhn`; `uraddhn` is not an AArch64 mnemonic (assembler rejects it) |
| Edge function `>= 0` "inside" with a "Top-Left Fill Rule" claim | the listing has no top-left bias; shared edges are drawn twice (16.4) |
| Bresenham listing "Zero Branch Mispredicts", general line | first octant only; the loop branch is the only one, taken `dx` times (RUN) |
| `nextafter`-style and other integer tricks outside this file | see `std-numerics-library.md` 18.6 |
| GPU textures "stored in Morton Z-order" | a CPU-side simplification; vendors use proprietary tilings (**DOC**) |
| NVIDIA SASS listings (`IPA.P.PASS`, `FSWZADD`, `TEX.SCR.B`, `OUT.FINAL`, `TTUOPEN`), "ROP does Porter-Duff" | opcode names and operand forms are **UNVERIFIED** (no NVIDIA toolchain on the host); `OUT.FINAL` is, to the best knowledge of this review, a geometry/vertex output opcode, not a fragment export; the SASS set changes per architecture generation, so none of these is normative |
| AMD RT hardware "performs ray-AABB and Moller-Trumbore in silicon" like NVIDIA's RT core | `image_bvh_intersect_ray` instructions test boxes and triangles; BVH **traversal** runs in the shader on AMD RDNA2/3 (**DOC**, UNVERIFIED); RDNA3 interpolation is `v_interp_p10_f32`/`v_interp_p2_f32`, not the GCN `v_interp_p1_f32` of the listing |

---

# 17. VERIFIED FIXED-POINT EDGE FUNCTIONS, BLENDING SPACE, PREMULTIPLICATION AND DISTANCE-FIELD CONTRACTS

This section extends Section 16 with the parts of the saved chat's graphics chapter that 16 does not pin down: the exact top-left rule on a fixed-point grid, what floating-point edge functions may and may not do, the numeric consequence of blending in sRGB versus linear light, the rounding of premultiplication, and the reconstruction formulas of distance-field text. Labels as in Section 16: **RUN** = C program (gcc 15.2.0, x86-64, executed; random inputs from a fixed xorshift64 seed), **EXACT** = integer or rational arithmetic, **DOC** = standard or vendor text, not re-checked (**UNVERIFIED**; the host has no FreeType, HarfBuzz, Wayland or Vulkan headers). Text shaping and glyph rendering are in [`std-disp-library.md`](std-disp-library.md) Section 14.

## 17.1 Edge functions on the 24.8 grid, the top-left rule, and floating-point evaluation

**Definitions (EXACT).** Vertices are snapped to a `1/256` pixel grid and stored as integers `X = round(256 x)`; the sample of pixel `(i, j)` is its centre `(256 i + 128, 256 j + 128)`. For a directed edge `a -> b` with `d = b - a`, the edge value is `E(p) = (p.x - a.x) * d.y - (p.y - a.y) * d.x` (a 16-fractional-bit integer). The triangle is oriented so that all three values are positive in the interior (swap two vertices when the signed area is negative; a zero area is culled before any pixel test). A sample is covered when every edge value is `> 0`, or `== 0` and the edge is a **top or left edge**. In the convention `y` down, interior `E > 0`: an edge is *left* when `d.y > 0` and *top* when `d.y == 0 and d.x < 0`. (The mirror convention, `d.y < 0` and `d.y == 0 and d.x > 0`, is equally watertight; the one in this paragraph is the contract of `$std::graphics::raster`.) The rule is implemented by comparing against zero with the bias `+0` for top-left edges and `+1` for the others: covered iff `E >= bias` with `bias = 0` for a top-left edge and `1` otherwise; integer values make the two formulations identical.

| Check | Result |
| :--- | :--- |
| **RUN/EXACT**: `4 483` random convex quadrilaterals on a `32 x 32` pixel grid (vertices on whole pixels, half pixels and `1/256` units, so exact ties are frequent), split along a diagonal into two triangles that share an edge with opposite directions; every pixel centre tested against both triangles | with the rule above: `0` pixels drawn twice and `0` mismatches against the quadrilateral outline rule (`743 858` covered pixel samples); with the plain `E >= 0` test: `2 699` pixels drawn twice. Shared edges are therefore watertight only with the bias |
| Width of the edge value | `E` has 16 fractional bits, so for coordinates inside a window of `S` pixels `abs(E) <= 2 (256 S)^2`: `2^29` for `S = 64`, `2^31` for `S = 128` (overflows `i32`), `5.5e11` for a `2048` pixel guard band. The `i32` lanes of the AVX-512 listing of 16.4 (`vpaddd`) are valid only for tile-local values (a window of at most `64` pixels around the sample origin, with the tile-origin value computed in `i64` and rebased); a whole-screen edge value needs `i64` (or `f64`, exact below `2^53`) |
| **RUN**: floating-point edge function `(px - ax)*(by - ay) - (py - ay)*(bx - ax)` in `f32` on grid-snapped vertices, `200 000` samples placed exactly on an edge (true ties) on screens of `64`, `512` and `4096` pixels | plain multiply, multiply, subtract: result exactly `0` in all `3 * 200 000` cases (both products round identically because they are equal); **with the product-subtract contracted to an `fma`**: nonzero for `1 346` of `99 448` ties at `64` px, `47 074` of `113 334` at `512` px, `99 609` of `114 218` at `4096` px, because one product is rounded and the other is not. A contracted evaluation turns ties into arbitrary signs, which is exactly the crack or double-draw the top-left rule exists to prevent |
| **RUN**: the same, samples offset by one grid unit (`1/256` px) from the edge | `0` sign errors for plain and for fused `f32` on the three screen sizes (so the failure is confined to ties) |

Rules for `TiledRasterizer2D3D` (4.2, whose text names `f32x4` edge steps with a strict top-left rule): (1) the conformance path evaluates edge functions in integers; (2) a floating-point path is conforming only when the snapped values and the evaluation are non-contracting (`$fp_contract` off for this kernel, [`../systems/std-simd-library.md`](../systems/std-simd-library.md)), the screen is at most `4096` pixels and the grid is `1/256` (the tested envelope); (3) the incremental step `E += A` per pixel and `E += 16 A` per 16-pixel span is exact in integers and accumulates rounding in floats, so `f32` stepping is re-seeded from an exact value per tile. PENDING CONVENTION R5-SPEC-34: the configured subpixel precision (4.2 describes `f32x4`; this section fixes the contract at 8 fractional bits) is not an attribute of `TiledRasterizer2D3D`; until the owner adds `$attr: $subpixel_bits`, the 8-bit grid is the conformance default.

## 17.2 Blending in linear light versus in sRGB

`to_linear` and `to_srgb` are the IEC 61966-2-1 curves of 16.7 (`0.04045` and `12.92` for decoding; `0.0031308` and `12.92` for encoding; exponent `2.4`; the two thresholds are different numbers because they live on opposite sides of the curve). Known answers (**RUN**, double precision, round-half-up to 8 bits):

| Case | sRGB-encoded blend | Linear-light blend, encoded |
| :--- | :-: | :-: |
| black, alpha `128/255`, over white | `127` | `187` (linear `0.498039`) |
| black, alpha exactly `0.5`, over white (or white over black) | `127.5` (`128` or `127` by the rounding rule) | `188` (`187.516`) |

So a half-covered black glyph edge on white is `127` in sRGB blending and `187`/`188` in linear blending: a `60`-code difference, which is why "gamma-correct" text and alpha masks look lighter (thinner) and shaded gradients look different. The contract follows `Canvas` (12.1 and 12.4): blending is on **premultiplied** pixels, in linear light only when the canvas is created for it (`ColorSpace::Srgb8Blend` opts into encoded blending explicitly) and the 2D layer of [`std-disp-library.md`](std-disp-library.md) 4.2 keeps premultiplied sRGB-encoded as its default with `set_blend_in_linear(true)` as the switch (the same trade-off as Skia, Cairo and CSS). Storage rules checked: a linear value kept in 8 bits collapses the dark codes (**RUN**: sRGB codes `0..6` all become `0`, `7..12` become `1`; `183` distinct values survive of `256`), so linear blending needs `f16`, `f32` or 16-bit storage (16.7); the last code on the linear segment of the decoder is `10` (`10/255 = 0.0392 <= 0.04045 < 11/255`); the encoder constants make the curve continuous only up to `2.9e-8` (16.7).

## 17.3 Premultiplication rounding

For 8-bit straight colour `c` and alpha `a`: `premultiply(c, a) = round(c * a / 255)` using the exact division of 16.6; the inverse `unpremultiply(p, a) = min(255, round(p * 255 / a))` for `a > 0`. Both lose information (16.6: `32 385` of `65 280` pairs do not survive the round trip). Known answer (**RUN**): `(c, a) = (200, 100)` gives `p = 78` and back `199`. Compositing stays premultiplied and converts once at the boundary; coverage masks multiply the premultiplied pixel by `coverage / 255` with the same exact division (analytic coverage `0..255`, Section 12.1).

## 17.4 Distance-field text: reconstruction formulas and known answers

| Item | Contract |
| :--- | :--- |
| Single-channel field | the atlas texel stores `d` (distance to the glyph edge, signed, scaled so that the stored range covers `px_range` screen pixels and the edge sits at `0.5`); bilinear filtering of the stored `d` is the reconstruction |
| Anti-aliased alpha | `alpha = smoothstep(0.5 - w, 0.5 + w, d)` with `smoothstep(e0, e1, x) = t*t*(3 - 2t)`, `t = clamp((x - e0)/(e1 - e0), 0, 1)` and `w` half the screen-space width of one pixel in field units (`w = 0.5 * fwidth(d)` or `0.5 / px_range * (screen px per texel)`); **EXACT** values for `e0 = 0.4`, `e1 = 0.6`: `d = 0.3, 0.4, 0.45, 0.5, 0.55, 0.6, 0.7` give `0, 0, 0.15625, 0.5, 0.84375, 1, 1` |
| Multi-channel (MSDF) | `d = median(r, g, b)` with `median(a, b, c) = max(min(a, b), min(max(a, b), c))`, then the alpha formula; `median(0.2, 0.8, 0.6) = 0.6`. Corners are kept sharp because each channel is exact for a different edge subset; below about `10` px (the figure of the GUI library) the reconstruction rounds corners |
| Hinting and LCD | fields have no hinting and no subpixel colour fringes; they are the "scales freely" option, the bitmap path is the "hinted, small size" option |
| Cost | one texture fetch (bilinear), one derivative (`fwidth`), one `smoothstep` per fragment (DOC: the "one cycle" claims of the saved chat are not reproducible on the host) |

## 17.5 Quad derivatives and level of detail

Fragments are shaded in `2 x 2` quads so that a derivative is a difference inside the quad: `dFdx(v) = v(x+1, y) - v(x, y)` of the quad's row, `dFdy` the column difference; the *coarse* form uses one pair per quad, the *fine* form one per row/column (**DOC**, graphics API specifications; neither is bit-defined across vendors). Mip level `lambda = log2(rho)` where `rho` is the larger of the lengths of `(dU/dx, dV/dx)` and `(dU/dy, dV/dy)` in texels: a texture magnified to `4` texels per pixel selects `lambda = 2`, exactly (**EXACT**). Because helper lanes of partially covered quads execute (their results are discarded), derivatives are defined at the quad even on triangle edges: the reason GPUs rasterise in quads, not a property of the edge-function test. The software rasteriser reproduces it by evaluating the quad's four attribute values before masking.

## 17.6 Source claims in the graphics chapter not covered by 16.9

| Claim in the saved chat | Checked statement |
| :--- | :--- |
| "Testing all 3 edges is a bitwise OR of the three edge values then checking bit 31" | correct as a test of `E >= 0` for all three (**RUN** in 16.4), but it is the `>=` form: ties are inside for both neighbours (`2 699` double-drawn pixels above); the top-left bias must be added before the OR |
| "Snapped to a 24.8 fixed-point subpixel grid per Direct3D/Vulkan top-left rules" | the grid width is an API choice (D3D11/Vulkan fix at least 8 bits, hardware often more, **DOC**); the rule itself is as in 17.1; and `24.8` coordinates do not fit an `i32` edge product (17.1 table) |
| Wang's formula "number of segments with no conditional recursion" | correct for a cubic: `n = ceil(sqrt(3 M / (4 tol)))` (16.8, measured `0.976 tol` worst case) |
| Forward differencing "zero multiplications and exact" | additions only, but not exact in floating point: the error grows with the step count (16.8 gives the measured growth); exact in fixed point with enough fractional bits |
| "`TLDS`/`TEX` does bilinear interpolation of the distance in 1 cycle", "3-instruction smoothstep" | opcode names and latencies **UNVERIFIED**; `smoothstep` is `clamp`, one subtract and multiplies, about five FMA-class operations |
| Porter-Duff on the ROP "16 to 64 pixels per clock" | a hardware figure, **UNVERIFIED**; the contract here is the exact arithmetic of 16.6 and 17.2 |
| "UI libraries blend in sRGB by default" (implied: `sRGB <-> Linear Gamma LUT`) | true for the default of most 2D libraries (**DOC**), and the numeric consequence is the table of 17.2; a 256-entry LUT decodes 8-bit sRGB exactly, encoding needs the formula or a table with more than 256 entries (an 8-bit linear intermediate keeps only `183` distinct values) |

## 17.7 Mapping onto the Vetra graphics structure

| Concept | Vetra home | State |
| :--- | :--- | :--- |
| Integer edge functions, top-left rule, tile spans | `TiledRasterizer2D3D::rasterize_mesh_tiled` (4.2) | contract fixed in 17.1; subpixel bits PENDING CONVENTION R5-SPEC-34 |
| Blend space and premultiplied storage | `Canvas`, `ColorSpace`, `BlendMode` (12.1, 12.4) | 17.2 and 17.3 give the known answers (`$test` vectors) |
| SDF and MSDF glyph blit | `TiledRasterizer2D3D::blit_msdf_glyph` (4.2) with `px_range` | formulas in 17.4 |
| Quad derivatives and LOD | `FilterMode::TrilinearMip`, `Aniso*` (4.2) | 17.5 |
| Glyph shaping and rasterisation, atlas | [`std-disp-library.md`](std-disp-library.md) Section 14 | text pipeline |

Test obligations (for `$test` blocks): the quad watertight test of 17.1 (two triangles, no double draw, outline equality) at `0`, `1/2` and `1/256` pixel vertex offsets; the numbers of 17.2 (`127`/`187`/`188`); `(200, 100) -> 78 -> 199`; the `smoothstep` vector of 17.4; `lambda = 2` for `4` texels per pixel.

---

# 18. ADDENDUM: Python `colorsys` PUBLIC NAMES (add-only)

Integer-only conversions are provided as the primary API (fixed-point channels in `0..=65535`, `uint16`); the floating-point forms are available behind the float gate (`$feature float`, same gate as `HsvColor`). All functions are `COMPUTE`, pure, wait-free, and live in `$std::graphics::color`. Python's `colorsys` operates on `0.0..=1.0` floats; the float forms below match its results within 1 ulp-class tolerance.

| Python | Vetra integer form | Vetra float form (float gate) | Notes |
| :--- | :--- | :--- | :--- |
| `rgb_to_yiq(r, g, b)` | `color_rgb_to_yiq(uint16 r, uint16 g, uint16 b) -> (uint16, int32, int32)` | `color_rgb_to_yiq_f(float64 r, float64 g, float64 b) -> (float64, float64, float64)` | `i`, `q` are signed (fixed-point, 16 fractional bits) |
| `yiq_to_rgb(y, i, q)` | `color_yiq_to_rgb(uint16 y, int32 i, int32 q) -> (uint16, uint16, uint16)` | `color_yiq_to_rgb_f(...)` | clamped to `0..=1` as Python does |
| `rgb_to_hls(r, g, b)` | `color_rgb_to_hls(uint16 r, uint16 g, uint16 b) -> (uint16, uint16, uint16)` | `color_rgb_to_hls_f(...)` | tuple order is `(h, l, s)` |
| `hls_to_rgb(h, l, s)` | `color_hls_to_rgb(uint16 h, uint16 l, uint16 s) -> (uint16, uint16, uint16)` | `color_hls_to_rgb_f(...)` | hue wraps modulo one turn |
| `rgb_to_hsv(r, g, b)` | `color_rgb_to_hsv(uint16 r, uint16 g, uint16 b) -> (uint16, uint16, uint16)` | `color_rgb_to_hsv_f(...)` | tuple order `(h, s, v)`; relates to existing `HsvColor` via `HsvColor::from_rgb16` |
| `hsv_to_rgb(h, s, v)` | `color_hsv_to_rgb(uint16 h, uint16 s, uint16 v) -> (uint16, uint16, uint16)` | `color_hsv_to_rgb_f(...)` | |
| `ONE_THIRD`, `ONE_SIXTH`, `TWO_THIRD` | `$const COLOR_ONE_THIRD: uint16 = 21845`, `COLOR_ONE_SIXTH: uint16 = 10923`, `COLOR_TWO_THIRD: uint16 = 43691` | `_f` forms: `float64` constants | |
| `_v(m1, m2, hue)` | not exposed | internal | |
| `__all__` | the six functions above | | |

Decisions: the integer form rounds to nearest, ties away from zero; known-answer tests tolerate one unit; no `colorsys`-specific struct is added (tuples map to existing `LinearRgb`/`SrgbColor8` via explicit conversion helpers `color_from_srgb8`, `color_to_srgb8`).
Tests added: Python reference vectors for the six pairs on the eight corner colors and grays; round trip within one unit over a stride sweep of the 16-bit cube; hue wrap and clamp behaviour; float gate compile-out check.


## Additional source libraries: gui graphics (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `wxWidgets` | native widget toolkit | gui toolkits are decision entries (native gui module of devtools owned elsewhere) |
| `Assimp` | loads many 3d model formats | `model_formats` headers plus mesh loaders (stubs) |
