# STANDARD COMPUTER GRAPHICS, GEOMETRY, RENDERING & ANIMATION LIBRARY ($std::graphics)

- **NOTE**: This specification defines the complete **Standard Graphics Library** (`$std::graphics`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.graphics" get .` or `$import: $std::graphics;`).
- **NOTE**: `$std::graphics` covers end-to-end 2D/3D graphics math & colorimetry, **Bézier/Hermite/Catmull-Rom/B-Spline/NURBS curves & surfaces**, **2D/3D rasterization (Bresenham, Wu, winding fill, MSDF, Pineda tiled triangle rasterizer, Reverse-Z, Hi-Z, MSAA/FXAA/TAA, anisotropic mipmapping)**, **Marching Squares / Marching Cubes / Dual Contouring (QEF) / Surface Nets & CSG**, **SAH/SIMD Packet BVH ray tracing & SDF sphere tracing**, **Monte Carlo physically based path tracing (GGX VNDF, Disney Principled BSDF, MIS, NEE, BDPT, ReSTIR DI/GI, Sobol-Owen/Blue Noise, Henyey-Greenstein volumetrics, Hero-Wavelength spectral, SVGF À-Trous denoiser, ACES/AgX tone mapping)**, **NVIDIA DLSS (Super Resolution, DLAA, Ray Reconstruction, Transformer & CNN presets, OFA Multi-Frame Gen, Tensor/RT Cores, Reflex 1/2, G-SYNC) & AMD FSR 2/3.1/4 ML (WMMA AI Matrix Cores, Async Compute Optical Flow, AFMF 2, Anti-Lag 2, FreeSync VRR) hardware capabilities + Variable Frame Generation (`VariableFrameGenerator`)**, **keyframe/skeletal/IK/spring/procedural-noise/XPBD animation**, and **mesh processing & `$std::disp` / `$std::$file:media` frame export**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. ARCHITECTURE, `$default` REGISTRATION & SUB-NAMESPACE LAYOUT

`$std::graphics` sits cleanly atop `$std::math` (`Mat4x4`, trig), the [`$std::linalg`](../math/std-matrix-tensor-library.md) package (vectors, $SE(3)$ rigid/projective transforms, Bernstein polynomials, SVD/QR), the [`$std::advmath`](../math/std-advanced-math-library.md) package (`geometry_measure` mesh volume/area, `fields` curl/divergence/streamlines, `Sobol` QMC), [`$std::science`](../science/std-science-library.md) (`kinematics`/`rotational` rigid bodies, `optics` Snell/Fresnel/dispersion/ray-matrices), [`$std::transforms`](../math/std-transforms-library.md) (`FFT`/`DCT`/`MDCT`/`DWT`/Hilbert/Radon), `$std::simd` (`f32x4`..`f32x16`), and `$vmem` (`$tier0_cache` / `$tier1_vram` / `$tier2_dram`), driving tiled `$pl` / `$pipeline` render graphs and outputting directly to `$std::disp` surfaces, [`$std::devtools::gui`](../devtools/std-devtools-gui-library.md) live inspectors/SSIM snapshots, or `$std::$file:media` image/video codecs:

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

## 1. SIMD-Aligned Vectors, Quaternions, Rays & Bounds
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
    $fn:"surface_area"($self_ref) -> float32;
    $fn:"grow"($self_mut, Vec3 pt) -> void;
    $fn:"union_box"(AABB a, AABB b) -> AABB;
}

$struct: OBB    { Vec3 center; Vec3 half_extents; Quat orientation; }
$struct: Sphere { Vec3 center; float32 radius; }
$struct: Frustum{ Arr[Vec4:6] planes; }   # Left, Right, Bottom, Top, Near, Far
```

## 2. Color Spaces & Transform Builders
- **`LinearRgb` / `LinearRgba`**, **`SrgbColor8`** (IEC 61966-2-1 gamma curve), **`Oklab` / `Oklch`** (perceptually uniform interpolation for gradients & animations), **`HsvColor`**, **`SpectralSample`** (hero wavelength `[380nm..780nm]` CIE XYZ conversion).
- **`look_at_rh(Vec3 eye, Vec3 center, Vec3 up) -> Mat4x4`**
- **`perspective_reverse_z(float32 fov_y_rad, float32 aspect, float32 z_near) -> Mat4x4`** (infinite far plane, `near -> 1.0`, `inf -> 0.0`)
- **`orthographic_rh_zo(float32 left, float32 right, float32 bottom, float32 top, float32 z_near, float32 z_far) -> Mat4x4`**

---

# 3. PARAMETRIC CURVES, SPLINES & NURBS SURFACES (`$std::graphics::curves`)

## 1. Bézier Curves (Linear, Quadratic, Cubic & Rational)
- **De Casteljau Recursive Evaluation**: Numerically stable at arbitrary $t \in [0, 1]$ without catastrophic cancellation, plus exact **`split(float32 t) -> (Self, Self)`** at inflection/extrema points.
- **Exact Analytical Calculus**: First derivative $B'(t)$ (tangent), second derivative $B''(t)$ (curvature $\kappa(t)$ & Frenet-Serret / Bishop rotation-minimizing frames), and bounding box via quadratic derivative roots $B'_x(t)=0, B'_y(t)=0$.
- **Arc-Length Parameterization (`ArcLengthTable`)**: Gauss-Legendre 5-point quadrature + binary-search/Newton inversion mapping uniform arc length $s \in [0, L]$ to curve parameter $t(s)$ for constant-speed path animation!
- **Adaptive Flatness Flattening (Wang's Formula & Hain-et-al.)**: Converts cubics directly into piecewise line segments or quadratic segments within sub-pixel Hausdorff error $\epsilon$ (e.g., `0.1px`).

```vetra
$struct: CubicBezier2 {
    Vec2 p0; Vec2 p1; Vec2 p2; Vec2 p3;

    $fn:"eval"($self_ref, float32 t) -> Vec2;                  # Exact De Casteljau
    $fn:"derivative"($self_ref, float32 t) -> Vec2;            # 3*((1-t)^2(p1-p0) + ...)
    $fn:"second_derivative"($self_ref, float32 t) -> Vec2;
    $fn:"curvature"($self_ref, float32 t) -> float32;
    $fn:"split"($self_ref, float32 t) -> (CubicBezier2, CubicBezier2);
    $fn:"tight_aabb"($self_ref) -> AABB;
    $fn:"build_arc_length_lut"($self_ref, u32 steps <- 64) -> ArcLengthTable;
    $fn:"flatten"($self_ref, float32 tolerance_px <- 0.25) -> $list[Vec2];
}

$struct: CubicBezier3   { Vec3 p0; Vec3 p1; Vec3 p2; Vec3 p3; }
$struct: RationalBezier3{ Arr[Vec4:4] homogeneous_ctrl_pts; }  # Exact conics/circles via weights w
$struct: HermiteSpline3 { $list[Vec3] positions; $list[Vec3] tangents; }
$struct: CatmullRomSpline3 { $enum: ParamMode { Uniform, Centripetal, Chordal }; $list[Vec3] points; float32 alpha; }
```

## 2. B-Splines, NURBS & Parametric Surfaces
- **B-Spline & NURBS (`NurbsCurve3`, `NurbsSurface3`)**: Arbitrary degree $p$, non-uniform clamped/periodic knot vector, **Cox–de Boor** recursive basis evaluation, **Boehm knot insertion**, degree elevation, and exact conic representation (`w_i > 0`).
- **Bicubic Bézier & NURBS Surfaces**: Evaluates position $S(u, v)$, partial derivatives $S_u, S_v$, exact surface normal $N = \text{normalize}(S_u \times S_v)$, Gaussian/Mean curvature, and adaptive crack-free GPU/CPU tessellation factors.
- **Euler / Clothoid Spirals (`Clothoid2`)**: Curvature varying linearly with arc length $\kappa(s) = \kappa_0 + \kappa' s$ for G2-continuous highway/rail/motion camera paths via Fresnel $C(s), S(s)$ integrals.

---

# 4. 2D/3D RASTERIZATION, SDF/MSDF & TEXTURE FILTERING (`$std::graphics::raster`)

## 1. 2D Vector, Line & Polygon Rasterization
- **Line Rasterizers**: Exact integer **Bresenham** midpoint line/circle/ellipse algorithm + sub-pixel **Xiaolin Wu** distance-weighted anti-aliased lines + wide rounded/square/butt stroke caps & miter/bevel/round joins.
- **Polygon Scanline Fill (`WindingRule::NonZero | EvenOdd`)**: Active Edge Table (AET) scanline sweep with analytical vertical/horizontal $N\times$ coverage masks (`AnalyticCoverageMask`) for crisp vector shapes and Bézier paths.
- **Analytical SDF & MSDF (Multi-Channel Signed Distance Field)**: Generates resolution-independent GPU/SIMD contour textures using edge-coloring (`red`, `green`, `blue` channels preserving sharp corners under `median(r, g, b)` reconstruction) + screen-space `fwidth` anti-aliasing and outline/glow/drop-shadow effects.

## 2. 3D Software & Tiled GPU Triangle Rasterizer (Pineda / Bin-Tiled)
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

    $mtd: "draw_line_wu"($self_mut, Vec2 a, Vec2 b, LinearRgba color, float32 thickness <- 1.0) -> void;
    $mtd: "fill_bezier_path"($self_mut, $list[CubicBezier2] contours, WindingRule rule, LinearRgba color) -> void;
    $mtd: "blit_msdf_glyph"($self_mut, &Texture2D msdf_atlas, AABB dst, float32 px_range, LinearRgba color) -> void;
    $mtd: "rasterize_mesh_tiled"($self_mut, &IndexedMesh mesh, &Mat4x4 mvp, &ShaderProgram frag, &$worker_pool pool) -> void;
}
```

---

# 5. SCALAR FIELDS, MARCHING SQUARES, MARCHING CUBES & CSG (`$std::graphics::isosurface`)

## 1. 2D Contour Extraction — Marching Squares
- Samples scalar field $f(x, y) - \text{iso}$ on uniform 2D grids.
- Handles all **16 topological bitmask cases** (`0x0..0xF`), resolves ambiguous saddle configurations (**cases `5` and `10`**) using the **Asymptotic Decider** (bilinear center value comparison) so contours never misconnect, and interpolates exact zero-crossing edge vertices linearly (plus optional Newton gradient polish).

## 2. 3D Volume Isosurfaces — Marching Cubes, Dual Contouring & Surface Nets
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

## 1. Binned SAH BVH & SIMD 8-Wide Packet MBVH
- **Top-Down Binned Surface Area Heuristic (SAH) Builder**: 12–16 bins per axis, minimizing SAH cost $C = C_{\text{trav}} + \frac{S_L}{S_P} N_L C_{\text{isect}} + \frac{S_R}{S_P} N_R C_{\text{isect}}$.
- **8-Wide Compressed Wide BVH (MBVH8 / CWBVH)**: Flattens binary BVH into AVX-512 / GPU-friendly 8-child quantized nodes testing 8 AABB slabs in parallel in a single vector instruction!
- **Triangle & Slab Intersection**:
  - Branchless IEEE-754 Kay–Kajiya ray-AABB slab test using precomputed `inv_dir`.
  - **Möller–Trumbore** and **Watertight Woop–Benthin** edge-shear ray-triangle intersection eliminating silhouette cracks on shared edges.

## 2. Implicit SDF Sphere Tracing & Classical Whitted Ray Tracer
- **Sphere Tracing (Raymarching)**: Advances ray by signed distance step $t \mathrel{+}= 0.98 \cdot d(o + t\vec{d})$ with over-relaxation, cone-trace soft penumbra shadows, and ambient occlusion probes.
- **Whitted Recursive Ray Tracer**: Handles primary rays, hard & area shadow rays, mirror reflection (`reflect`), dielectric refraction (`refract` via Snell's law + Schlick Fresnel $R(\theta)$ + Total Internal Reflection + Beer–Lambert volume absorption $e^{-\sigma_a d}$).

---

# 7. PHYSICALLY BASED MONTE CARLO PATH TRACING, BSDFs, ReSTIR & DENOISING (`$std::graphics::pathtrace`)

Solves the **Rendering Equation** via unbiased & variance-reduced Monte Carlo integration over parallel `$pl` / `$pipeline` worker tiles:
$$L_o(x, \omega_o) = L_e(x, \omega_o) + \int_{\Omega^+} f_r(x, \omega_i, \omega_o) \, L_i(x, \omega_i) \, \cos\theta_i \, d\omega_i$$

## 1. Material & BSDF Library (`MaterialNode`)
- **Microfacet GGX / Trowbridge-Reitz**: Masking-shadowing Smith $G_2$, **Heitz Visible Normal Distribution Function (VNDF)** sampling eliminating grazing-angle fireflies.
- **Disney / OpenPBR Principled BSDF**: Metallic/Dielectric base lobe, Roughness (squared $\alpha = r^2$), Subsurface scattering (**Random-Walk BSSRDF**), Anisotropy, Sheen (velvet), Clearcoat secondary lobe, Transmission (thin-walled & volumetric IOR), Thin-Film interference iridescence.
- **Conductor Fresnel** (complex $\eta + i\kappa$ RGB/spectral metals: Gold, Copper, Aluminum) & **Dielectric Fresnel**.

## 2. Variance Reduction, Samplers, Volumetrics & Denoising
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

## 1. Cross-Vendor GPU Hardware Capability Discovery (`$std::graphics::hwcaps`)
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
    $vram_bytes: u64;                   # Bound to $vmem.$tier1_vram / $tier3_gpuram
    $nvidia: Option[NvidiaGpuCaps];
    $amd: Option[AmdGpuCaps];
    $fn:"select_optimal_upscaler"($self_ref, bool path_traced) -> UpscaleBackend;
    $fn:"select_optimal_vfg"($self_ref) -> OpticalFlowBackend;
}

$cls: "GpuCapsDetector" {
    $mtd: "query_primary"() -> Result[GpuGraphicsCapabilities, str];
    $mtd: "query_by_pu"(&$pu target_gpu) -> Result[GpuGraphicsCapabilities, str];
}
```

## 2. NVIDIA DLSS Suite & AMD FSR Suite (`DlssUpscaler`, `DlssRayReconstruction`, `FsrUpscaler`)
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
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, UpscaleQuality q) -> Result[DlssUpscaler, str];
    $mtd: "render_resolution"($self_ref) -> (u32, u32);
    $mtd: "execute"($self_mut, &TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, str];
}

$cls: "DlssRayReconstruction" {
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, DlssModelPreset preset <- DlssModelPreset::TransformerRayReconK) -> Result[DlssRayReconstruction, str];
    $mtd: "denoise_and_upscale"($self_mut, &TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, str];
}

$cls: "FsrUpscaler" {
    $attr: $quality: UpscaleQuality;
    $attr: $use_fsr4_ml_wmma: bool;
    $attr: $rcas_sharpness: float32;    # [0.0 .. 1.0]
    $mtd: "init"(&GpuGraphicsCapabilities caps, u32 display_w, u32 display_h, UpscaleQuality q) -> Result[FsrUpscaler, str];
    $mtd: "execute"($self_mut, &TemporalUpscaleInputs inp, &mut FrameBufferHdr out_hdr) -> Result[void, str];
}
```

## 3. Variable Frame Generator & Adaptive Pacer (`VariableFrameGenerator`)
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

    $mtd: "init"(&GpuGraphicsCapabilities caps, &Swapchain swapchain, VfgGenerationMode mode) -> Result[VariableFrameGenerator, str];
    $mtd: "begin_native_frame"($self_mut, u64 frame_idx) -> void;   # Emits Reflex / Anti-Lag 2 SimStart sync
    $mtd: "compute_adaptive_count"($self_ref, float32 native_frame_ms, u32 vrr_min_hz, u32 vrr_max_hz) -> VfgFrameDecision;
    $mtd: "generate_and_present"(
        $self_mut,
        &FrameBufferHdr hudless_prev,
        &FrameBufferHdr hudless_curr,
        &TemporalUpscaleInputs motion_depth_pair,
        Option[&Framebuffer] ui_overlay,
        &mut Swapchain swapchain
    ) -> Result[VfgFrameDecision, str];
}
```

---

# 8B. ANIMATION, RIGGING, IK, SPRINGS & PROCEDURAL NOISE (`$std::graphics::anim`)

## 1. Keyframes, F-Curves, Easing Library & Analytical Springs
- **Interpolation**: `Step`, `Linear`, `CubicHermite`, `CubicBezier` (`CSS cubic-bezier(x1,y1,x2,y2)`).
- **30+ Standard Easing Functions (`EasingKind`)**: `Linear`, `In/Out/InOut{Quad, Cubic, Quart, Quint, Sine, Expo, Circ, Back, Elastic, Bounce}`.
- **Physics Springs (`SpringSolver`)**: Damped harmonic oscillator with stiffness $\omega_0$, damping ratio $\zeta$ (underdamped/critically damped/overdamped), solved analytically or via semi-implicit Euler/RK4.

## 2. Skeletal Animation, Skinning & Inverse Kinematics (IK)
- **Quaternions & Rotations**: Shortest-arc **SLERP** and fast SIMD **NLERP**, Swing-Twist constraints for anatomical joint limits.
- **Skinning**: **Linear Blend Skinning (LBS)** and **Dual-Quaternion Skinning (DQS)** (eliminating candy-wrapper joint collapse on shoulders/wrists).
- **Inverse Kinematics Solvers**:
  - **FABRIK** (Forward And Backward Reaching IK) for arbitrary multi-bone chains + hinge/cone constraints.
  - **CCD** (Cyclic Coordinate Descent) for articulated robotic arms.
  - **Two-Bone Analytical IK** (Law of Cosines + knee/elbow pole target vector).
- **Blend Shapes & Layer Trees**: Additive morph targets, 1D/2D directional locomotion blend spaces, cross-fading state transitions driven by `$stmac`.

## 3. Procedural Noise, Particle Systems & XPBD Constraints
- **Noise Generators (`$std::graphics::anim` / `$std::simd` accelerated)**: `Perlin2D/3D`, `Simplex2D/3D`, `OpenSimplex2`, `Worley/Voronoi` (`F1`, `F2-F1`, smooth Voronoi), **FBM**, **Ridged Multifractal**, **Curl Noise** (divergence-free 3D fluid advection).
- **Particle & XPBD Cloth Solver**: Tile-bucketed emitter/force fields (gravity, drag, vortex, curl turbulence) + Extended Position Based Dynamics distance/bending/collision constraints.

---

# 9. MESH PROCESSING, FRAMEBUFFERS & RENDER FSM (`$std::graphics::mesh` & `$stmac`)

## 1. Mesh & Framebuffer Primitives
- **`IndexedMesh` & Half-Edge (`HalfEdgeMesh`)**:
  - **Subdivision**: **Loop** (triangles) and **Catmull-Clark** (quads/n-gons).
  - **Triangulation & Simplification**: **Ear-Clipping** (polygons with holes), **Bowyer-Watson Delaunay**, **Quadric Error Metric (QEM)** iterative edge-collapse LOD decimation, **MikkTSpace** tangent generation, rectangular skybox/UV shelf packing.
  - **Interchange**: `.obj`, `.ply`, `.stl`, and `.gltf`/`.glb` (interfacing `$std:$file:json` and `$std:$file:binaryfmt`).
- **`FrameBuffer` & Tone Mapping (`$std::graphics::render`)**:
  - Linear HDR targets (`RGBA16F` / `RGBA32F`) -> Exposure -> **ACES Filmic** / **AgX** (punchy/preserve hue) / **Reinhard** / **Khronos PBR Neutral** -> Blue-Noise TPDF dither -> `RGBA8` `$std::disp` surface present or `$std::$file:media` MP4/PNG export!

## 2. Formal Graphics Render & Animation FSM (`$stmac`)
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

## 1. Module `$export` Table
```vetra
$export: {
    $enum: {
        WindingRule, StrokeCap, StrokeJoin, DepthCompare, AaMode, FilterMode,
        EasingKind, ToneMapCurve, ParamMode, BsdfLobe, QmcSamplerKind,
        GpuVendor, NvidiaArchGen, AmdArchGen, UpscaleBackend, OpticalFlowBackend,
        LatencySyncMode, UpscaleQuality, DlssModelPreset, VfgGenerationMode
    },
    $struct: {
        Vec2, Vec3, Vec4, Quat, Ray, AABB, OBB, Sphere, Frustum,
        LinearRgb, LinearRgba, SrgbColor8, Oklab, SpectralSample,
        CubicBezier2, CubicBezier3, RationalBezier3, HermiteSpline3,
        CatmullRomSpline3, NurbsCurve3, NurbsSurface3, Clothoid2, ArcLengthTable,
        NvidiaGpuCaps, AmdGpuCaps, GpuGraphicsCapabilities, TemporalUpscaleInputs, VfgFrameDecision,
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
        IndexedMesh, HalfEdgeMesh, FrameBufferHdr
    },
    $fn: { create_swapchain },
    $stmac: { graphics_frame_render_fsm }
}
```

## 2. Example 1 — Cubic Bézier Arc-Length Path + SDF CSG -> Marching Cubes Mesh Extraction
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

## 3. Example 2 — Binned SAH BVH + SIME/MIME `$pipeline` Monte Carlo Path Tracer -> SVGF Denoiser + AgX -> PNG
```vetra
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

## 4. Example 3 — Skeletal Rig, Dual-Quat Skinning, FABRIK IK & Spring-Eased Keyframe Video Export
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

## 5. Example 4 — Adaptive NVIDIA DLSS / AMD FSR 4 + Variable Frame Generator (`VFG`) Locked to Monitor VRR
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

# 11. REFERENCE ADDENDUM: API CONTRACTS, PARITY MAP, EDGE CASES & TEST GUIDANCE

## 11.1 Cross-Language Parity Map

| Capability | C / C++ (GLM / Embree / PBRT / OptiX) | Python (`trimesh` / `taichi` / `mitsuba`) | Rust (`glam` / `parry` / `nannou`) | Java (JOML / LWJGL) | Vetra `$std::graphics` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Graphics math & colorimetry | `glm::vec3`, `quat`, `sRGB` | `numpy`, `colour-science` | `glam`, `palette` | `joml` | `Vec2`..`Vec4`, `Quat`, `Ray`, `AABB`/`OBB`, `LinearRgb`, `Oklab`, `SpectralSample` |
| Curves, splines & NURBS | `tinynurbs` | `geomdl`, `scipy.interpolate` | `kurbo`, `lyon` | `java.awt.geom` | `CubicBezier2/3`, `RationalBezier3`, `NurbsCurve3/Surface3`, `Clothoid2`, `ArcLengthTable` |
| Isosurface & CSG | `libigl`, OpenVDB | `skimage.measure.marching_cubes`, `trimesh` | `isosurface` | custom | `SdfField3D`, `MarchingSquares2D`, `MarchingCubes3D`, `DualContouringQef` |
| BVH & Path Tracing | Intel `Embree`, `pbrt-v4` | `mitsuba3` | `bvh`, `tray_tracer` | `Sunflow` | `BvhTree`, `PacketMbvh8`, `PathTracerPipeline`, `DisneyPrincipledMaterial`, `SvgfDenoiser` |
| Neural upscaling & VFG | NVIDIA Streamline / AMD FidelityFX | custom | custom | custom | `GpuCapsDetector`, `DlssUpscaler`, `DlssRayReconstruction`, `FsrUpscaler`, `VariableFrameGenerator` |
| Rigging, IK & Cloth | `ozz-animation`, PhysX | `pybullet` | `fyrox-animation` | custom | `SkeletonRig` (DQS), `FabrikIkSolver`, `SpringSolver`, `XpbdClothSolver` |

## 11.2 Contract Matrix

| Component | Complexity | Memory Ownership (`$vmem`) | Thread-Safety | Primary Errors |
| :--- | :--- | :--- | :--- | :--- |
| `BvhTree::build_sah_binned` / `pack_mbvh8` | `O(N log N)` build; `O(log N)` 8-wide SIMD ray | Contiguous 64B-aligned `$arr` in `$tier1_vram` / `$tier2_dram` | Concurrent ray queries safe (`&self`) | `Result<..., string>` (empty mesh) |
| `MarchingCubes3D::extract` | `O(V_x · V_y · V_z)` cells | Returns owned `IndexedMesh` (`weld_vertices: true` hashes corners) | Parallel cell evaluation on `$tc` | — |
| `PathTracerPipeline::render_tiles` | `O(pixels · spp · bounces · log N)` | Mutates `&mut FrameBufferHdr` in `$tier3_gpuram` | Tile-parallel (`MIME`) across GPU SMs / CPU SIMD | — |
| `SvgfDenoiser::filter_atrous` | `O(iterations · pixels)` | Ping-pong `$pbuf` / `$tier3_gpuram` history buffers | Single pipeline stream | — |
| `VariableFrameGenerator::generate_and_present` | `O(pixels)` optical flow + synthesis | Reads `prev_hudless` & `upscaled_hdr`; presents to `&mut Swapchain` | Presentation thread | `Result<VfgFrameDecision, string>` |
| `SkeletonRig::solve_ik_fabrik` | `O(iters · chain_len)` | Mutates joint transforms in-place | Exclusive `&mut self` | — |

## 11.3 Edge Cases & Rendering Invariants

1. **Scene-cut bypass in `VariableFrameGenerator`**: when optical-flow motion vectors exceed the disocclusion threshold (hard camera cut), `VFG` sets `N_t = 0` and presents the native frame directly to prevent ghosting artifacts.
2. **Ray-epsilon & self-intersection**: `WhittedRayTracer` and `PathTracerPipeline` offset shadow/bounce ray origins by `1e-4` along the geometric normal to prevent shadow acne on grazing triangles.
3. **Degenerate Bézier / zero-length tangents**: `ArcLengthTable::t_at_fraction` clamps `fraction` to `[0.0, 1.0]` and handles zero-length control polygons without division by zero.
4. **Quaternion antipodal hemisphere in DQS**: `SkeletonRig::skin_mesh_dqs` aligns dual-quaternion signs (`dot(q_0, q_i) >= 0`) before blending to prevent candy-wrapper collapse at `180°` joint twists.
5. **`MarchingCubes3D` empty bounds / too-coarse `voxel_size`**: if no isosurface zero-crossing exists inside `bounds`, `extract` returns an empty `IndexedMesh` (`0` triangles) cleanly.

## 11.4 Performance, Platform & Test Guidance

- **Vendor Backend Dispatch**: `GpuCapsDetector::query_primary()` selects `DlssUpscaler` / `DlssRayReconstruction` on NVIDIA Tensor/RT/OFA hardware and `FsrUpscaler` (WMMA/AsyncFlow) on AMD RDNA3/4, falling back to spatial Lanczos/RCAS on software/CPU targets.
- **Testing & Benchmarks**:
  - **Watertightness & Euler characteristic**: verify `MarchingCubes3D::extract(..., weld_vertices: true)` on a closed `SdfField3D::sphere` yields a manifold `HalfEdgeMesh` with zero boundary edges.
  - **Energy conservation & furnace test**: verify `DisneyPrincipledMaterial` with unit white albedo under a uniform white environment passes the white-furnace energy conservation test within `1e-3`.
  - **Benchmarks**: measure Mrays/s for `PacketMbvh8` traversal, ms/frame for `SvgfDenoiser::filter_atrous(5)`, and frame-pacing jitter (`us`) under `VfgGenerationMode::AdaptiveVrrTarget`.
- **Cross-links**: [`std-disp-library.md`](std-disp-library.md), [`std-flowchart-library.md`](std-flowchart-library.md), [`std-trees-containers-library.md`](../graphs/std-trees-containers-library.md).

