# SCIENCE PACKAGE MEMBER: LIGHT, GEOMETRICAL & WAVE OPTICS, LENSES, MIRRORS & LASERS ($std::science::optics)

- **NOTE**: Member #6 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::optics`, pairing directly with [`$std::transforms`](../math/std-transforms-library.md) (`FFT2D` angular spectrum propagation) and [`$std::graphics`](../graphics-flow/std-graphics-library.md) (ray/path tracing & colorimetry).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE (execution classes)**: closed-form optics (Snell, Fresnel, lens/mirror equations, ABCD products, Jones/Mueller algebra, transfer-matrix reflectance, Gaussian-beam `q` transforms, Zernike evaluation) is **pure compute**: class `COMPUTE` (neither `ASYNC` nor `SYNC-GATE`), `O(1)`..`O(layers)`. Grid propagation (`fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `nlse_split_step_fourier`, Zernike surface sampling) is `COMPUTE` up to `2^20` samples and otherwise has a `*_async` twin returning `$handle[Result[R, OpticsError]]` (completes via `$intr_cycle`, cancellable; the `$pl` coherent pipeline of Section 4 is `ASYNC`). This document has no `SYNC-GATE`.
- **NOTE (stmac)**: the machine of Section 4 uses the edge-list form (Form E) of [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1 with every state a `$struct: $state_*` (`E4001`).

## Contents
| # | Section | # | Section |
| :-: | :--- | :-: | :--- |
| 1 | Geometrical optics (1.1 table/API; conventions, dispersion catalog, thick lens, aberrations in 2.3) | 5 | Worked examples |
| 2 | Wave optics (2.1 API, 2.2 Fresnel, polarization, thin-film design, Fabry-Perot, diffraction, angular spectrum; 2.3 geometrical supplement) | 6 | Fiber/nonlinear extensions, aliases |
| 3 | Gaussian beams, photonics | 7 | Errors, edge cases, execution classes |
| 4 | Coherent pipeline `$stmac` | 8 | Tests, benchmarks, migration table |

---

# 1. GEOMETRICAL OPTICS: LENSES, MIRRORS, ABCD MATRICES & ABERRATIONS (`$std::science::optics`)

## 1.1 Component Table and API

| Optical Component / Law | Equations & Mathematical Formulations | Key Capabilities |
| :--- | :--- | :--- |
| **Refraction, Reflection & Dispersion** | **Snell's Law** $n_1\sin\theta_1 = n_2\sin\theta_2$, Critical angle $\theta_c = \arcsin(n_2/n_1)$, **Sellmeier** $n^2(\lambda)=1+\sum \frac{B_i \lambda^2}{\lambda^2-C_i}$, Abbe number $V_d$ | `snell_refract`, `sellmeier_index`, `prism_minimum_deviation` |
| **Lenses & Mirrors Equations** | **Lensmaker's Eq** $\frac{1}{f}=(n-1)\left(\frac{1}{R_1}-\frac{1}{R_2}+\frac{(n-1)d}{n R_1 R_2}\right)$; **Thin/Thick Lens & Concave/Convex Mirror Eq** $\frac{1}{f}=\frac{1}{d_o}+\frac{1}{d_i}$, Magnification $M = -\frac{d_i}{d_o}$ | `lensmaker_focal_length`, `thin_lens_image`, `spherical_mirror_image`, `achromatic_doublet` |
| **`ABCD` Ray Transfer Matrices** | $2\times 2$ paraxial matrices (`free_space`, `thin_lens`, `curved_mirror`, `dielectric_interface`, `thick_lens`, `grin`) + Cavity stability $0 \le \frac{A+D+2}{4} \le 1$ | `AbcdRayMatrix::chain`, `propagate_ray`, `cavity_is_stable` |
| **Primary Seidel Aberrations** | Third-order Spherical, Coma, Astigmatism, Petzval Field Curvature & Distortion sums | `seidel_aberration_sums` |

# 2. WAVE / PHYSICAL OPTICS: FRESNEL, POLARIZATION, DIFFRACTION & GAUSSIAN BEAMS

## 2.1 Summary and API

- **Fresnel Reflection & Transmission**: Amplitude/power $(r_s, r_p, R_s, R_p, T_s, T_p)$, **Brewster's Angle** $\theta_B = \arctan(n_2/n_1)$, Total Internal Reflection evanescent phase shift.
- **Polarization Calculus**: $2\times 1$ / $2\times 2$ **Jones** & $4\times 1$ / $4\times 4$ **Mueller–Stokes** matrices (`LinearPolarizer`, `HalfWavePlate`, `QuarterWavePlate`, `FaradayRotator`).
- **Interference & Thin Films**: Young's Double Slit, Characteristic $2\times 2$ **Thin-Film Transfer Matrix (`ThinFilmStack`)** for multi-layer AR/HR dielectric coatings, and **Fabry–Pérot Étalon** (Airy function, Free Spectral Range $\text{FSR}$, Finesse $\mathcal{F}$, Resolving power).
- **Diffraction & Gaussian Laser Beams**: **Fraunhofer** (Slit, Grating, Circular **Airy Disk** $\theta = 1.22\lambda/D$), **Fresnel Angular Spectrum Propagation (`FFT2D`)**, and Complex $q$-Parameter **Gaussian Beam** propagation ($q_2 = \frac{Aq_1+B}{Cq_1+D}$, waist $w_0$, Rayleigh range $z_R$, Gouy phase), plus Fiber $NA$ / $V$-number!

```vetra
$struct: AbcdRayMatrix {
    Mat[float64] m_2x2;
    $mtd: "free_space"(float64 d_m, float64 n <- 1.0) -> AbcdRayMatrix;
    $mtd: "thin_lens"(float64 f_m) -> AbcdRayMatrix;
    $mtd: "curved_mirror"(float64 R_m) -> AbcdRayMatrix;
    $mtd: "dielectric_interface"(float64 n1, float64 n2, float64 R_m <- f64::INFINITY) -> AbcdRayMatrix;
    $mtd: "chain"(&$arr[AbcdRayMatrix] elements) -> AbcdRayMatrix;
    $mtd: "cavity_is_stable"($self_ref) -> bool;
}

$struct: EtalonMetrics { float64 fsr_hz; float64 finesse; float64 fwhm_hz; float64 max_transmission; }
$struct: GaussianBeam  { float64 wavelength_m; cmplx-float64 q_param; float64 waist_w0_m; float64 rayleigh_zr_m; }

$cls: "GeometricalOptics" {
    $mtd: "snell_refract"(float64 n1, float64 n2, float64 theta1_rad) -> (bool tir, float64 theta2_rad);
    $mtd: "lensmaker_focal_length"(float64 n_lens, float64 R1_m, float64 R2_m, float64 thickness_d_m <- 0.0, float64 n_med <- 1.0) -> float64;
    $mtd: "thin_lens_image"(float64 f_m, float64 do_m) -> (float64 di_m, float64 magnification_m);
    $mtd: "spherical_mirror_image"(float64 radius_R_m, float64 do_m) -> (float64 di_m, float64 focal_f_m, float64 magnification_m);
    $mtd: "sellmeier_index"(float64 wavelength_um, Arr[float64:3] B, Arr[float64:3] C) -> float64;
}

$cls: "WaveOptics" {
    $mtd: "fresnel_reflectance"(float64 n1, float64 n2, float64 theta_i_rad) -> (float64 Rs, float64 Rp, float64 brewster_rad);
    $mtd: "fabry_perot"(float64 reflectivity_R, float64 gap_m, float64 n_gap, float64 lambda_m) -> EtalonMetrics;
    $mtd: "thin_film_reflectance"(&$arr[(float64 n, float64 thick_m)] layers, float64 lambda_m, float64 theta0_rad <- 0.0) -> (float64 Rs, float64 Rp);
    $mtd: "fresnel_angular_spectrum_2d"(&Mat[cmplx-float64] field_u0, float64 dx_m, float64 lambda_m, float64 prop_z_m) -> Mat[cmplx-float64];
    $mtd: "propagate_gaussian_beam"(GaussianBeam beam, &AbcdRayMatrix sys) -> GaussianBeam;
}

$export: {
    AbcdRayMatrix, EtalonMetrics, GaussianBeam, GeometricalOptics,
    WaveOptics, SellmeierMaterial, GaussianBeamqParam, FiberOpticChannel,
    ThinFilmMultilayer, NonlinearSusceptibility, ZernikeWavefront, OpticsError,
    $state_optics_source_uninitialized, $state_optics_abcd_ray_tracing, $state_optics_diffraction_propagating, $state_optics_jones_mueller_polarizing,
    $state_optics_thin_film_interfering, $state_optics_focal_plane_converged, $state_optics_tir_evanescent_fault, OpticalPropagationStateMachine,
    trace_coherent_optical_pipeline
};
```


## 2.3 Geometrical Supplement: Conventions, Dispersion Catalog, Thick Lenses and Aberrations

**Sign convention** (Cartesian, "real is positive"): light travels left to right; object distance `do > 0` in front of the element, image distance `di > 0` behind it for a real image; surface radius `R > 0` when the centre of curvature lies to the right of the vertex; thin lens `1/f = 1/do + 1/di`, magnification `M = -di/do` (`M < 0` inverted); mirror `1/f = 1/do + 1/di`, `f = R/2` (concave `R < 0` in this left-to-right convention: use `spherical_mirror_image(R, do)` which takes the *magnitude convention* `R > 0` concave, documented per call); Newton form `x x' = f^2`. Vector refraction (3D Snell) with unit incident direction `d`, unit surface normal `n` (pointing against `d`, `cos(i) = -n . d`), `eta = n1/n2`: `t = eta d + (eta cos(i) - sqrt(1 - eta^2 (1 - cos^2 i))) n`, reflected `r = d + 2 cos(i) n`; a negative radicand means total internal reflection.

**Dispersion models.** Cauchy `n(lambda) = A + B/lambda^2 + C/lambda^4` (visible, normal dispersion only); Sellmeier as above. Catalog oracles (lambda in um): N-BK7 `B = (1.03961212, 0.231792344, 1.01046945)`, `C = (0.00600069867, 0.0200179144, 103.560653)`: `n_d(0.5876) = 1.5168`, Abbe `V_d = (n_d - 1)/(n_F - n_C) = 64.17`; fused silica (Malitson) `B = (0.6961663, 0.4079426, 0.8974794)`, `C = (0.00467914826, 0.0135120631, 97.9340025)`: `n_d = 1.4585`, `V_d = 67.8`. Group index `n_g = n - lambda dn/dlambda`; GVD `beta_2 = lambda^3/(2 pi c^2) d^2n/dlambda^2`. Prism minimum deviation `n = sin((A + delta_min)/2)/sin(A/2)`.

**Thick lens cardinal points.** Focal length `1/f = (n - 1)(1/R1 - 1/R2 + (n - 1) d/(n R1 R2))`; principal-plane offsets from the vertices `h1 = -f (n - 1) d/(R2 n)`, `h2 = -f (n - 1) d/(R1 n)`; back focal distance `bfd = f (1 - (n - 1) d/(n R1))`. In ABCD form the thick lens is `refraction(R1) * translation(d/n) * refraction(R2)` and `f = -1/C`.

**Aberrations.** Third-order (Seidel) sums `S_I` (spherical), `S_II` (coma), `S_III` (astigmatism), `S_IV` (Petzval), `S_V` (distortion) from marginal/chief paraxial ray heights `y, y_bar` and angles; thin-lens longitudinal chromatic aberration `delta f = -f/V`; **achromatic doublet** (two thin lenses in contact): `phi_1 + phi_2 = phi`, `phi_1/V_1 + phi_2/V_2 = 0`, hence `phi_1 = phi V_1/(V_1 - V_2)`, `phi_2 = -phi V_2/(V_1 - V_2)` (crown/flint, `V_1 > V_2`). Diffraction limit: Airy first dark ring radius `r = 1.22 lambda f/D = 1.22 lambda N_f` (`N_f = f/D`), 83.8 % of the energy inside; Rayleigh resolution = that radius; depth of focus `+-2 lambda N_f^2`.

```vetra
$cls: "DispersionCatalog" {
    # COMPUTE; read-only glass table, $sync-safe
    $mtd: "glass"(&$string name) -> Result[SellmeierMaterial, OpticsError];                         # N-BK7, FusedSilica, BAF10, SF11, N-SF6, Sapphire, Si, Ge, CaF2, ...
    $mtd: "cauchy_index"(float64 A, float64 B_um2, float64 C_um4, float64 wavelength_um) -> float64;
    $mtd: "abbe_number"(&SellmeierMaterial m) -> float64;                                           # (n_d - 1)/(n_F - n_C), d 587.56, F 486.13, C 656.27 nm
    $mtd: "prism_minimum_deviation"(float64 apex_rad, float64 n) -> float64;
    $mtd: "gvd_beta2"(&SellmeierMaterial m, float64 wavelength_um) -> float64;                      # s^2/m
}

$struct: ThickLensCardinal { float64 f_m; float64 bfd_m; float64 ffd_m; float64 h1_m; float64 h2_m; }

$cls: "ThickLensEngine" {
    $mtd: "cardinal_points"(float64 n, float64 R1_m, float64 R2_m, float64 thickness_m, float64 n_med <- 1.0) -> Result[ThickLensCardinal, OpticsError];
    $mtd: "achromatic_doublet"(float64 total_power_diopter, float64 V1, float64 V2) -> Result[(float64 phi1, float64 phi2), OpticsError];
    $mtd: "refract_vector"(Arr[float64:3] d, Arr[float64:3] normal, float64 n1, float64 n2) -> (bool tir, Arr[float64:3] t);
    $mtd: "reflect_vector"(Arr[float64:3] d, Arr[float64:3] normal) -> Arr[float64:3];
    $mtd: "seidel_sums"(&$arr[OpticalSurface] surfaces, float64 marginal_h, float64 chief_hbar) -> Arr[float64:5];
    $mtd: "airy_pattern"(float64 x) -> float64;                                                     # (2 J1(x)/x)^2, x = pi D sin(theta)/lambda
}

$struct: OpticalSurface { float64 radius_m; float64 n_after; float64 thickness_to_next_m; float64 conic <- 0.0; }
```

---

## 2.2 Formulas, Conventions and Oracles

- **Fresnel amplitudes** (`theta_t` from Snell): `r_s = (n1 cos(i) - n2 cos(t))/(n1 cos(i) + n2 cos(t))`, `r_p = (n2 cos(i) - n1 cos(t))/(n2 cos(i) + n1 cos(t))`, `t_s = 2 n1 cos(i)/(n1 cos(i) + n2 cos(t))`, `t_p = 2 n1 cos(i)/(n2 cos(i) + n1 cos(t))`; power `R = |r|^2`, `T = (n2 cos(t))/(n1 cos(i)) |t|^2`, `R + T = 1`. Normal incidence `R = ((n1 - n2)/(n1 + n2))^2` (air/glass 1.5: 4.0 %); Brewster `tan(theta_B) = n2/n1` (56.31 deg for 1.5; `R_p = 0` there); critical angle glass-to-air 41.81 deg; beyond it `r_s`, `r_p` have unit modulus and a phase shift (Fresnel rhomb: 45 deg per reflection at the optimum angle for `n = 1.5`).
- **Polarization**: Jones vector `[E_x, E_y]`; Jones matrices: horizontal polarizer `[[1,0],[0,0]]`, half-wave plate (fast axis horizontal) `[[1,0],[0,-1]]`, quarter-wave plate `e^(-i pi/4) [[1,0],[0,i]]`, rotation `J(theta) = R(theta) J R(-theta)`, Faraday rotator `R(beta)`. Malus `I = I_0 cos^2(theta)`. Stokes `S = (I, Q, U, V)`, degree of polarization `sqrt(Q^2 + U^2 + V^2)/I` (1 for pure states); Mueller matrices act on `S`; ideal horizontal polarizer `0.5 [[1,1,0,0],[1,1,0,0],[0,0,0,0],[0,0,0,0]]`. Conversion `Jones -> Mueller` via `M = A (J (x) J*) A^-1`.
- **Thin-film transfer matrix** (Abeles): layer `j` with phase thickness `delta_j = 2 pi n_j d_j cos(theta_j)/lambda` has characteristic matrix `[[cos(delta), i sin(delta)/eta], [i eta sin(delta), cos(delta)]]`, `eta = n cos(theta)` (s/TE) or `n/cos(theta)` (p/TM), complex `n = n + i k` for absorbing films; `[B, C]^T = M_1 .. M_N [1, eta_s]^T`, `r = (eta_0 B - C)/(eta_0 B + C)`, `R = |r|^2`, `T = 4 eta_0 Re(eta_s)/|eta_0 B + C|^2`, `A = 1 - R - T`. Quarter-wave single-layer AR coating is exact (`R = 0`) when `n_f = sqrt(n_0 n_s)`; at design wavelength `R = ((n_0 n_s - n_f^2)/(n_0 n_s + n_f^2))^2` (MgF2 `n_f = 1.38` on N-BK7 `1.518`: 1.275 %). Quarter-wave high-reflector `(HL)^N`: `R = ((n_0 n_L^(2N) - n_s n_H^(2N))/(n_0 n_L^(2N) + n_s n_H^(2N)))^2` and stop-band half-width `delta lambda/lambda = (4/pi) asin((n_H - n_L)/(n_H + n_L))`.
- **Fabry-Perot** (Airy): `T(delta) = 1/(1 + F sin^2(delta/2))`, `delta = 4 pi n L cos(theta)/lambda`, coefficient of finesse `F = 4R/(1 - R)^2`, reflective finesse `N_R = pi sqrt(R)/(1 - R)`, `FSR = c/(2 n L cos(theta))` (frequency), `FWHM = FSR/N_R`, resolving power `lambda/delta lambda = m N_R`, peak transmission `T_max = 1` for lossless identical mirrors (with mirror absorption `A` per surface: `(1 - A/(1 - R))^2`). Oracle: `R = 0.96`, `L = 5 mm`, `n = 1`: `N_R = 76.95`, `FSR = 29.979 GHz`, `FWHM = 0.3896 GHz`.
- **Diffraction**: single slit `I(theta) = I_0 sinc^2(pi a sin(theta)/lambda)` (`sinc(x) = sin(x)/x`, first zero at `a sin(theta) = lambda`); `N`-slit grating `I = I_0 [sinc^2(beta)] [sin(N gamma)/(N sin gamma)]^2`, `beta = pi a sin(theta)/lambda`, `gamma = pi d sin(theta)/lambda`; grating equation `d (sin theta_m - sin theta_i) = m lambda`, resolving power `R = m N`, free spectral range `lambda/m`; Young fringe spacing `lambda L/d`; circular aperture `I = I_0 (2 J1(x)/x)^2`, `x = pi D sin(theta)/lambda`, first zero `x = 3.8317` (`theta = 1.22 lambda/D`); Fresnel number `N_F = a^2/(lambda z)`, Fraunhofer for `N_F << 1`; Talbot distance `z_T = 2 d^2/lambda`.
- **Angular-spectrum propagation** (scalar, exact for the Helmholtz equation): `U(x, y, z) = F^-1{ F{U_0} H }`, `H(f_x, f_y) = exp(i 2 pi z sqrt(1/lambda^2 - f_x^2 - f_y^2))` for `f_x^2 + f_y^2 < 1/lambda^2`, evanescent decay otherwise. Sampling criterion to avoid wrap-around aliasing of the transfer function (Matsushima-Shimobaya band limit): limit the spectrum to `|f| <= 1/(lambda sqrt(1 + (2 z/L)^2))` where `L = N dx`; `propagate` applies this limit when `band_limited = true` (default) and otherwise reports `ERR_OPT_PROPAGATION_SAMPLING_VIOLATION` if `z > N dx^2/lambda` (the Fresnel-ringing threshold). Fraunhofer: `U(x', y') ~ (e^(i k z)/(i lambda z)) e^(i k (x'^2 + y'^2)/(2 z)) F{U_0}(x'/(lambda z), y'/(lambda z))` with output pixel `lambda z/(N dx)`.
- **Gaussian beam relations**: `z_R = pi w_0^2 n/lambda`, `w(z) = w_0 sqrt(1 + (z/z_R)^2)`, `R(z) = z (1 + (z_R/z)^2)`, divergence `theta = lambda/(pi n w_0)`, Gouy `zeta = atan(z/z_R)`, M^2 beams: `w_0 theta = M^2 lambda/pi`. Oracle: `lambda = 632.8 nm`, `w_0 = 0.5 mm`: `z_R = 1.2411 m`, `theta = 0.4029 mrad`, `w(z_R) = sqrt2 w_0`. Cavity eigenmode (two-mirror, stable `0 <= g1 g2 <= 1`): `w_0^2 = (lambda L/pi) sqrt(g1 g2 (1 - g1 g2)/(g1 + g2 - 2 g1 g2)^2)`.
- **Radiometry link**: luminous efficacy `K_m = 683 lm/W` at 555 nm (`V(lambda)` CIE 1931 photopic); irradiance `E = P/A`, Poynting `I = 0.5 c n eps_0 |E|^2`; colorimetry and ray/path-traced transport are in [`std-graphics-library.md`](../graphics-flow/std-graphics-library.md).

```vetra
$struct: JonesVector { cmplx-float64 ex; cmplx-float64 ey; }
$struct: StokesVector { float64 i; float64 q; float64 u; float64 v; $fn:"dop"($self_ref) -> float64; }

$cls: "PolarizationEngine" {
    # All COMPUTE, O(1). Jones matrices are 2x2 Mat[cmplx-float64]; Mueller 4x4 Mat[float64]
    $mtd: "polarizer"(float64 theta_rad) -> Mat[cmplx-float64];
    $mtd: "waveplate"(float64 retardance_rad, float64 fast_axis_rad) -> Mat[cmplx-float64];       # pi = HWP, pi/2 = QWP
    $mtd: "rotator"(float64 angle_rad) -> Mat[cmplx-float64];
    $mtd: "apply_jones"(&Mat[cmplx-float64] J, &JonesVector e) -> JonesVector;
    $mtd: "jones_to_mueller"(&Mat[cmplx-float64] J) -> Mat[float64];
    $mtd: "stokes_of"(&JonesVector e) -> StokesVector;
    $mtd: "apply_mueller"(&Mat[float64] M, &StokesVector s) -> Result[StokesVector, OpticsError];   # ERR_OPT_INVALID_STOKES when the result is unphysical beyond 1e-9
    $mtd: "mueller_polarizer"(float64 theta_rad) -> Mat[float64];
    $mtd: "malus"(float64 i0, float64 theta_rad) -> float64;
}

$cls: "DiffractionEngine" {
    # closed forms COMPUTE O(1); grid methods COMPUTE <= 2^20 samples else _async
    $mtd: "single_slit_intensity"(float64 slit_a_m, float64 lambda_m, float64 theta_rad) -> float64;
    $mtd: "grating_orders"(float64 pitch_d_m, float64 lambda_m, float64 theta_i_rad) -> $arr[(i32 order, float64 theta_rad)];
    $mtd: "circular_aperture_airy"(float64 diameter_m, float64 lambda_m, float64 theta_rad) -> float64;
    $mtd: "fraunhofer_fft"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m) -> Result[(Mat[cmplx-float64] u, float64 dx_out_m), OpticsError];
    $mtd: "propagate"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m, bool band_limited <- true, bool propagating_only <- false) -> Result[Mat[cmplx-float64], OpticsError];
    $async $mtd: "propagate_async"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m, bool band_limited, &CancelToken cancel) -> Result[Mat[cmplx-float64], OpticsError];
    $mtd: "fresnel_number"(float64 aperture_radius_m, float64 lambda_m, float64 z_m) -> float64;
}

$cls: "ThinFilmDesign" {
    $mtd: "quarter_wave_thickness"(float64 lambda_m, float64 n) -> float64;
    $mtd: "ideal_single_layer_index"(float64 n0, float64 ns) -> float64;                           # sqrt(n0 ns)
    $mtd: "bragg_reflectance"(float64 n0, float64 nh, float64 nl, float64 ns, u32 pairs) -> float64;
    $mtd: "bragg_stopband_halfwidth_rel"(float64 nh, float64 nl) -> float64;
    $mtd: "etalon_transmission"(float64 reflectivity_R, float64 delta_rad) -> float64;             # Airy function
}

$cls: "GaussianBeamTools" {
    $mtd: "from_waist"(float64 wavelength_m, float64 w0_m, float64 n <- 1.0) -> GaussianBeamqParam;
    $mtd: "cavity_eigenmode"(&AbcdRayMatrix round_trip, float64 wavelength_m) -> Result[GaussianBeamqParam, OpticsError];     # ERR_OPT_CAVITY_UNSTABLE
    $mtd: "m_squared_waist"(float64 wavelength_m, float64 theta_half_rad, float64 m2) -> float64;
}
```

---

---

# 3. GAUSSIAN BEAMS, THIN-FILM INTERFERENCE, NONLINEAR OPTICS & ZERNIKE ABERRATIONS (`$std::science::optics::photonics`)

## 3.1 Complex $q$-Parameter Gaussian Beams, Sellmeier Dispersion & Thin-Film Coatings
- **Complex Gaussian Beam Propagation (`GaussianBeamqParam`)**: Complex beam parameter $1/q(z) = 1/R(z) - i \lambda / (\pi n w^2(z))$, Kogelnik $ABCD$ law $q_{\text{out}} = (A q_{\text{in}} + B)/(C q_{\text{in}} + D)$, Gouy phase shift $\zeta(z) = \arctan(z/z_R)$, and Hermite–Gaussian ($\text{HG}_{mn}$) / Laguerre–Gaussian ($\text{LG}_{pl}$ orbital angular momentum) modes.
- **Sellmeier Chromatic Dispersion & Thin-Film Transfer Matrix (`ThinFilmMultilayer`)**: 3-term Sellmeier refractive index $n^2(\lambda) = 1 + \sum_{k=1}^3 \frac{B_k \lambda^2}{\lambda^2 - C_k}$, group velocity dispersion (`GVD` $\beta_2$), and Abeles $2\times 2$ characteristic transfer-matrix method (`TMM`) for multi-layer dielectric Bragg mirrors and anti-reflection (`AR`) coatings.
- **Zernike Wavefront Aberrations & Nonlinear Optics**: Noll/ANSI Zernike polynomials $Z_n^m(\rho, \theta)$, Strehl ratio $S \approx \exp(-\sigma_\phi^2)$, $\chi^{(2)}$ Second-Harmonic Generation (`SHG`) coupled-wave equations, and $\chi^{(3)}$ Kerr self-phase modulation (`SPM`) / Nonlinear Schrödinger Equation (`NLSE`) split-step Fourier solver.

```vetra
$enum: PolarizationBasis { LinearHV, DiagonalAD, CircularRL }
@error_band("E12500..E12519")
$enum: OpticsError : u16 {
    ERR_OPT_TOTAL_INTERNAL_REFLECTION_TRAP = 12500,   # legacy TotalInternalReflectionTrap: n1 sin(theta) > n2 where a transmitted ray is required
    ERR_OPT_EVANESCENT_MODE_CUTOFF         = 12501,   # legacy EvanescentModeCutoff: spatial frequency beyond 1/lambda in a propagating-only request
    ERR_OPT_SELLMEIER_RESONANCE_POLE       = 12502,   # legacy SellmeierResonancePole: lambda^2 == C_k
    ERR_OPT_SELF_FOCUSING_COLLAPSE         = 12503,   # legacy SelfFocusingCollapse: peak power above P_cr in NLSE with no saturation
    ERR_OPT_COLLIMATED_OBJECT_AT_FOCUS     = 12504,   # do == f (strict mode); permissive mode returns di = +inf
    ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE = 12505, # wavelength, waist or f-number <= 0
    ERR_OPT_UNKNOWN_GLASS                  = 12506,   # name not in the glass catalog
    ERR_OPT_INVALID_STOKES                 = 12507,   # I < sqrt(Q^2 + U^2 + V^2) beyond 1e-9 relative
    ERR_OPT_THIN_FILM_LAYER_INVALID        = 12508,   # thickness < 0, n <= 0 or k < 0
    ERR_OPT_ANGLE_OUT_OF_RANGE             = 12509,   # incidence angle outside [0, pi/2]
    ERR_OPT_PROPAGATION_SAMPLING_VIOLATION = 12510,   # angular-spectrum aliasing: dx too coarse for z (Section 2.2 criterion)
    ERR_OPT_ZERNIKE_ORDER_INVALID          = 12511,   # (n, m) with |m| > n or n - |m| odd, or order > 36
    ERR_OPT_CAVITY_UNSTABLE                = 12512,   # eigenmode requested for a cavity with |(A + D)/2| > 1
    ERR_OPT_DIMENSION_MISMATCH             = 12513,   # array/grid lengths inconsistent
    ERR_OPT_WOULD_BLOCK                    = 12514,   # synchronous grid call above 2^20 samples; use the _async twin
    ERR_OPT_CANCELLED                      = 12515    # CancelToken fired in an _async twin
}

$struct: SellmeierMaterial {
    $string glass_name;                     # e.g., "N-BK7", "FusedSilica"
    Arr[float64:3] coeff_B;
    Arr[float64:3] coeff_C_um2;
    $mtd: "refractive_index"($self_ref, float64 wavelength_um) -> Result[float64, OpticsError];
    $mtd: "group_index"($self_ref, float64 wavelength_um) -> float64;
}

$struct: GaussianBeamqParam {
    cmplx-float64 q_complex_m;
    float64 wavelength_m;
    float64 waist_w0_m;
    float64 rayleigh_range_zR_m;
    $mtd: "transform_abcd"($self_ref, &Mat[float64] abcd_2x2) -> GaussianBeamqParam;
    $mtd: "spot_radius_at_z"($self_ref, float64 z_m) -> float64;
    $mtd: "gouy_phase_rad"($self_ref, float64 z_m) -> float64;
}

$struct: ThinFilmLayer {
    float64 refractive_index_n;
    float64 extinction_k <- 0.0;
    float64 thickness_m;
}

$struct: ThinFilmMultilayer {
    float64 n_incident;
    float64 n_substrate;
    $arr[ThinFilmLayer] layers;
}

$struct: ZernikeWavefront {
    u32 max_radial_order;
    $arr[float64] zernike_coeffs_waves;
    float64 rms_wavefront_error_waves;
    float64 strehl_ratio;
}

$cls: "PhotonicsWavefrontEngine" {
    $mtd: "thin_film_reflectance_transmittance"(&ThinFilmMultilayer stack, float64 wavelength_m, float64 theta_inc_rad, bool te_s_polarized <- true) -> (float64 R_power, float64 T_power, cmplx-float64 r_amp, cmplx-float64 t_amp);
    $mtd: "evaluate_zernike_wavefront"(&$arr[float64] coeffs_noll, float64 rho_norm, float64 theta_rad) -> float64;
    $mtd: "marechal_strehl_ratio"(float64 rms_opd_waves) -> float64;
    $mtd: "nlse_split_step_fourier"(&$arr[cmplx-float64] pulse_envelope_A, float64 length_m, float64 beta2_s2_m, float64 gamma_W_m, u32 z_steps <- 256u) -> $arr[cmplx-float64];
}
```

---

# 4. COHERENT WAVE-OPTICS PIPELINE & FORMAL `$stmac` SPECIFICATION

```vetra
$struct: $state_optics_source_uninitialized {
    u64 bench_id;
}

$struct: $state_optics_abcd_ray_tracing {
    u32 surface_index;
    GaussianBeamqParam current_beam_q;
}

$struct: $state_optics_diffraction_propagating {
    float64 propagation_z_m;
    float64 fresnel_number_nf;
}

$struct: $state_optics_jones_mueller_polarizing {
    Arr[cmplx-float64:2] jones_state;
    float64 degree_of_polarization;
}

$struct: $state_optics_thin_film_interfering {
    u32 layer_count;
    float64 net_transmittance;
}

$struct: $state_optics_focal_plane_converged {
    float64 airy_disk_radius_m;
    float64 strehl_ratio;
    float64 irradiance_peak_W_m2;
}

$struct: $state_optics_tir_evanescent_fault {
    OpticsError fault_reason;
    float64 incident_angle_rad;
}

# Edge-list form (Form E). ASYNC actor; active-state commit is the single SYNC-GATE CAS.
$stmac: ($name <- "OpticalPropagationStateMachine"; $model <- "finite-state-machines") {
    $states: [
        $struct:$state_optics_source_uninitialized, $struct:$state_optics_abcd_ray_tracing,
        $struct:$state_optics_diffraction_propagating, $struct:$state_optics_jones_mueller_polarizing,
        $struct:$state_optics_thin_film_interfering, $struct:$state_optics_focal_plane_converged,
        $struct:$state_optics_tir_evanescent_fault
    ];
    $init: $struct:$state_optics_source_uninitialized;

    $transition: (from: $state_optics_source_uninitialized,     to: $state_optics_abcd_ray_tracing,          on: trigger);   # inject_laser_gaussian_waist
    $transition: (from: $state_optics_abcd_ray_tracing,         to: $state_optics_tir_evanescent_fault,      on: fault);     # snell_angle_exceeds_critical
    $transition: (from: $state_optics_abcd_ray_tracing,         to: $state_optics_thin_film_interfering,     on: clock);     # traverse_dielectric_coating_stack
    $transition: (from: $state_optics_thin_film_interfering,    to: $state_optics_jones_mueller_polarizing,  on: clock);     # apply_birefringent_waveplate
    $transition: (from: $state_optics_jones_mueller_polarizing, to: $state_optics_diffraction_propagating,   on: clock);     # launch_angular_spectrum_fft
    $transition: (from: $state_optics_diffraction_propagating,  to: $state_optics_focal_plane_converged,     on: clock);     # synthesize_psf_and_strehl
}

# Working set: fields in $vmem.$tier1_vram when the FFT runs on a GPU stream, else $tier2_dram; ABCD stage on the stack.
$pl: ($name <- "coherent_optics_pl"; $threading <- SIME; $pipelining <- serial; $issue_width <- 1) {
    $stage: 1 <- $fn:"paraxial_kogelnik_abcd"(&GaussianBeamqParam beam, &Mat[float64] system_abcd) -> GaussianBeamqParam {
        $ret beam.transform_abcd(system_abcd);          # q_out = (A q + B) / (C q + D)
    };
    $stage: 2 <- $fn:"angular_spectrum_fft_step"(&Mat[cmplx-float64] u0, float64 dx_m, float64 lambda_m, float64 z_m) -> Result[Mat[cmplx-float64], OpticsError] {
        # 2D FFT -> multiply by H(fx, fy) = exp(i 2 pi z sqrt(1/lambda^2 - fx^2 - fy^2)) -> 2D IFFT (Section 2.2)
        $ret WaveOptics::fresnel_angular_spectrum_2d(u0, dx_m, lambda_m, z_m);
    };
}

$fn: "trace_coherent_optical_pipeline"(&GaussianBeamqParam beam, &Mat[float64] system_abcd) -> Result[GaussianBeamqParam, OpticsError] {
    $pl: (serial, SIME) {
        $stage: "paraxial_kogelnik_abcd" {
            # Transform complex beam parameter q through ABCD optical train
        }
        $stage: "angular_spectrum_fft_step" {
            # 2D FFT -> Helmholtz phase screen H(fx,fy) -> 2D IFFT
        }
    }
    $ret Ok(beam.transform_abcd(&system_abcd));
}
```

---

# 5. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometricalOptics, PhotonicsWavefrontEngine,
    ThinFilmMultilayer, ThinFilmLayer
} $from "$std::science::optics";

$fn: "entry_optics_demo"() -> i32 {
    # 1. Quarter-wave MgF2 Anti-Reflection coating on N-BK7 glass at 550 nm
    ThinFilmMultilayer ar_coating <- ThinFilmMultilayer {
        n_incident: 1.0,
        n_substrate: 1.518,
        layers: [ThinFilmLayer { refractive_index_n: 1.38, extinction_k: 0.0, thickness_m: 550.0e-9 / (4.0 * 1.38) }]
    };
    (float64 R, float64 T, cmplx-float64 r, cmplx-float64 t) <- PhotonicsWavefrontEngine::thin_film_reflectance_transmittance(&ar_coating, 550.0e-9, 0.0, true);
    # Single-layer QW coating: R = ((n0 ns - nf^2) / (n0 ns + nf^2))^2 = ((1.518 - 1.9044)/(1.518 + 1.9044))^2 = 0.012746  (bare glass: 0.0422)
    assert_close(R, 0.012746, 1e-3, 0.0, "MgF2 QW AR reflectance");
    assert_close(R + T, 1.0, 1e-12, 0.0, "energy conservation (k = 0)");

    # 2. Maréchal Strehl ratio for lambda/14 RMS wavefront aberration (diffraction limit)
    float64 strehl <- PhotonicsWavefrontEngine::marechal_strehl_ratio(1.0 / 14.0);
    assert_close(strehl, 0.8175, 1e-3, 0.0, "exp(-(2 pi / 14)^2)");
    $ret 0;
}
```

---

# 6. FIBER / NONLINEAR EXTENSIONS, ALIASES & EXPORTS

```vetra
# Optical fiber modal/chromatic dispersion and attenuation channel descriptor
$struct: FiberOpticChannel {
    float64 core_radius_m;
    float64 n_core;
    float64 n_cladding;
    float64 numerical_aperture;
    float64 attenuation_db_per_km;
    float64 chromatic_dispersion_ps_per_nm_km;
    float64 length_m;
}

# Nonlinear optical susceptibility tensor summary (chi^(2), chi^(3), Kerr n2)
$struct: NonlinearSusceptibility {
    float64 chi2_pm_per_v;
    float64 chi3_m2_per_v2;
    float64 kerr_n2_m2_per_w;
    float64 two_photon_beta_m_per_w;
}

$cls: "FiberAndNonlinearOptics" {
    # V-number: V = (2 pi a / lambda) NA; single-mode iff V < 2.4048 (first zero of J0); approximate guided mode count V^2/2 (step index)
    $fn: "v_number"(float64 core_radius_m, float64 na, float64 wavelength_m) -> Result[float64, OpticsError] {
        if (core_radius_m <= 0.0 || na <= 0.0 || wavelength_m <= 0.0) {
            $ret Err(OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
        }
        $ret Ok((2.0 * 3.141592653589793 * core_radius_m / wavelength_m) * na);
    }

    # Self-phase modulation: phi_NL = (2 pi / lambda) n2 I L_eff
    $fn: "spm_nonlinear_phase"(&NonlinearSusceptibility chi, float64 intensity_w_per_m2, float64 effective_length_m, float64 wavelength_m) -> Result[float64, OpticsError] {
        if (wavelength_m <= 0.0 || effective_length_m < 0.0) {
            $ret Err(OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
        }
        $ret Ok((2.0 * 3.141592653589793 / wavelength_m) * chi.kerr_n2_m2_per_w * intensity_w_per_m2 * effective_length_m);
    }

    # Critical power for Kerr self-focusing: P_cr = 3.77 lambda^2 / (8 pi n0 n2)  (Marburger, Gaussian beam); fused silica at 1064 nm (n0 = 1.45, n2 = 2.2e-20 m^2/W): about 5.3 MW
    $fn: "critical_power_self_focusing"(float64 wavelength_m, float64 n0, float64 n2_m2_per_w) -> Result[float64, OpticsError];
    # Marcuse mode-field diameter: w = a (0.65 + 1.619 V^-1.5 + 2.879 V^-6), valid 1.2 < V < 2.4
    $fn: "mode_field_radius_marcuse"(float64 core_radius_m, float64 v) -> Result[float64, OpticsError];
    # Total attenuation in dB and linear transmittance for length L
    $fn: "fiber_transmittance"(&FiberOpticChannel ch) -> float64;
}
```

`GeometricalOptics` is the only class name used for the geometrical API (the earlier alias `GeometricWaveOptics` was removed; it never had a defined alias syntax).

---

# 7. ERRORS, EDGE CASES & EXECUTION CLASSES

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `OpticsError` -> `@error_band("E12500..E12519")` (16 of 20 codes used: `E12500..E12515`; `E12516..E12519` free). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

| Condition / Edge Case | Behaviour / Error Variant | Complexity & Notes |
|---|---|---|
| `n1 * sin(theta_i) > n2` in `snell_refract` | returns `(tir = true, theta2 = NaN)`; `thin_film_reflectance_transmittance`/`fresnel_reflectance` report `R = 1`; strict callers get `ERR_OPT_TOTAL_INTERNAL_REFLECTION_TRAP` | `O(1)`; transition into `$state_optics_tir_evanescent_fault` |
| `lambda_um^2 == C_k` in Sellmeier | `ERR_OPT_SELLMEIER_RESONANCE_POLE` | `O(K)`; guards the absorption band pole |
| `do == f` in `thin_lens_image` | `ERR_OPT_COLLIMATED_OBJECT_AT_FOCUS` (strict) or `di = +inf`, `M = +-inf` (permissive) | `O(1)` |
| `wavelength <= 0`, `waist <= 0`, `f_number <= 0` | `ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE` | `O(1)` |
| angle outside `[0, pi/2]` | `ERR_OPT_ANGLE_OUT_OF_RANGE` | |
| angular-spectrum propagation with `dx > lambda z / (N dx)`-type aliasing (criterion in 2.2) | `ERR_OPT_PROPAGATION_SAMPLING_VIOLATION` | check is `O(1)` before the FFTs |
| angular spectrum components with `fx^2 + fy^2 > 1/lambda^2` | evanescent: multiplied by `exp(-2 pi z sqrt(fx^2 + fy^2 - 1/lambda^2))` (default) or `ERR_OPT_EVANESCENT_MODE_CUTOFF` when `propagating_only = true` | |
| `FresnelDiffraction` 2D FFT propagation | `O(N^2 log N)` | scratch in `$vmem.$tier0_cache` (tiles) / `$tier2_dram`, `$tier1_vram` on GPU |
| `eigenmode` of an unstable cavity | `ERR_OPT_CAVITY_UNSTABLE` | stability: `0 <= (A + D + 2)/4 <= 1` |
| Stokes with `I < sqrt(Q^2 + U^2 + V^2)` | `ERR_OPT_INVALID_STOKES` | tolerance `1e-9` relative |
| `critical power` exceeded in NLSE | `ERR_OPT_SELF_FOCUSING_COLLAPSE` when `strict_collapse = true`, otherwise returns the (diverging) field and sets a flag | |

| API group | Class | Complexity | Memory / tier |
| :--- | :--- | :--- | :--- |
| `snell_refract`, `lensmaker_focal_length`, `thin_lens_image`, `spherical_mirror_image`, `sellmeier_index`, `cauchy_index`, `abbe_number`, `prism_minimum_deviation` | `COMPUTE` | `O(1)` | registers |
| `AbcdRayMatrix::*`, `chain`, `cavity_*`, `propagate_gaussian_beam`, `GaussianBeamqParam::*` | `COMPUTE` | `O(1)` / `O(elements)` | stack |
| `fresnel_reflectance`, `thin_film_*`, Jones/Mueller `apply`/`compose`, `fabry_perot`, `slit/grating/airy` closed forms | `COMPUTE` | `O(1)` / `O(layers)` / `O(orders)` | stack |
| `fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `nlse_split_step_fourier`, `zernike_surface` | `COMPUTE` (<= `2^20` samples) / `_async` `ASYNC` | `O(N^2 log N)`, `O(steps N log N)` | `$tier2_dram` / `$tier1_vram` |
| `$stmac` / `$pl` coherent pipeline | `ASYNC`; state commit is the single SYNC-GATE CAS | n/a | state arena `$tier0_cache` |

- **Thread-Safety & Ownership**: `AbcdRayMatrix`, `GaussianBeam`, `SellmeierMaterial`, `FiberOpticChannel`, and `NonlinearSusceptibility` are immutable value structs safe to share across `$pl` threads. `ThinFilmMultilayer.layers` (`$arr[ThinFilmLayer]`) and `ZernikeWavefront.zernike_coeffs_waves` (`$arr[float64]`) are caller-owned; `PhotonicsWavefrontEngine` transfer-matrix and Zernike evaluations do not retain references beyond the call. The glass catalog is a read-only table (`$tier2_dram`, `$sync`-safe).
- **Numerics**: angles in radians, lengths in metres, wavelengths in metres except `sellmeier_index` (micrometres, as in published coefficient tables, so `lambda^2` and `C_k` are in um^2). Transfer matrices are accumulated left-to-right in a fixed order, so results are bit-identical across x86-64 and ARM64 for `Reproducibility::BitExact`; FFT-based propagation inherits the determinism rules of [`std-transforms-library.md`](../math/std-transforms-library.md) Section 3.4.

---

# 8. TESTS, BENCHMARKS & MIGRATION TABLE

```vetra
$import: {
    GeometricalOptics, WaveOptics, PhotonicsWavefrontEngine, FiberAndNonlinearOptics, AbcdRayMatrix,
    FiberOpticChannel, NonlinearSusceptibility, OpticsError
} $from "$std::science::optics";

$test: "test_optics_snell_strehl_and_fiber_v_number" {
    (bool tir, float64 theta_t) <- GeometricalOptics::snell_refract(1.0, 1.5, 0.5);
    assert_false(tir);
    assert_close(theta_t, 0.32519, 1e-4, 0.0, "asin(sin 0.5 / 1.5)");

    # Total internal reflection: n1 = 1.5 -> n2 = 1.0 at 1.0 rad (57.3 deg > critical 41.81 deg)
    (bool tir2, float64 _) <- GeometricalOptics::snell_refract(1.5, 1.0, 1.0);
    assert_true(tir2);

    float64 strehl <- PhotonicsWavefrontEngine::marechal_strehl_ratio(1.0 / 14.0);
    assert_close(strehl, 0.8175, 1e-3, 0.0, "Marechal");

    float64 v <- FiberAndNonlinearOptics::v_number(4.1e-6, 0.14, 1550.0e-9).unwrap();   # 2.327: single-mode (SMF-28 regime)
    assert_true(v > 2.2 && v < 2.4048);
    assert_eq(FiberAndNonlinearOptics::v_number(-1.0, 0.14, 1550.0e-9).unwrap_err(), OpticsError::ERR_OPT_NON_POSITIVE_WAVELENGTH_OR_APERTURE);
}

$test: "optics_closed_form_oracles" {
    # Thin lens f = 0.10 m, object at 0.30 m: di = 0.15 m, M = -0.5
    (float64 di, float64 m) <- GeometricalOptics::thin_lens_image(0.10, 0.30);
    assert_close(di, 0.15, 1e-14, 0.0, "di"); assert_close(m, -0.5, 1e-14, 0.0, "M");
    # Fresnel at normal incidence air -> glass(1.5): R = 0.04; Brewster = atan(1.5) = 56.31 deg
    (float64 Rs, float64 Rp, float64 thB) <- WaveOptics::fresnel_reflectance(1.0, 1.5, 0.0);
    assert_close(Rs, 0.04, 1e-12, 0.0, "Rs"); assert_close(Rp, 0.04, 1e-12, 0.0, "Rp");
    (float64 Rs_b, float64 Rp_b, float64 _x) <- WaveOptics::fresnel_reflectance(1.0, 1.5, thB);
    assert_close(Rp_b, 0.0, 0.0, 1e-24, "Rp at Brewster");
    # Fabry-Perot R = 0.96, gap 5 mm, n = 1: finesse = pi sqrt(R)/(1-R) = 76.95, FSR = c/2L = 29.979 GHz, FWHM = 0.3896 GHz
    EtalonMetrics fp <- WaveOptics::fabry_perot(0.96, 5.0e-3, 1.0, 632.8e-9);
    assert_close(fp.finesse, 76.95, 1e-3, 0.0, "finesse"); assert_close(fp.fsr_hz, 2.99792458e10, 1e-9, 0.0, "FSR");
    assert_close(fp.fwhm_hz, fp.fsr_hz / fp.finesse, 1e-12, 0.0, "FWHM");
    # Gaussian beam: lambda = 632.8 nm, w0 = 0.5 mm -> zR = 1.2411 m
    $var: GaussianBeamqParam b <- GaussianBeamTools::from_waist(632.8e-9, 0.5e-3, 1.0);
    assert_close(b.rayleigh_range_zR_m, 1.2411, 1e-4, 0.0, "zR");
    assert_close(b.spot_radius_at_z(b.rayleigh_range_zR_m), 0.5e-3 * 1.4142135623730951, 1e-12, 0.0, "w(zR) = sqrt2 w0");
    # ABCD: two f = 0.1 lenses 0.2 m apart (afocal telescope) -> |A + D|/2 = 1 boundary: marginally stable cavity
    AbcdRayMatrix sys <- AbcdRayMatrix::chain([AbcdRayMatrix::thin_lens(0.1), AbcdRayMatrix::free_space(0.2, 1.0), AbcdRayMatrix::thin_lens(0.1)]);
    assert_close(sys.m_2x2[0, 0], -1.0, 1e-14, 0.0, "A of afocal telescope");
}

$bench: "angular_spectrum_1024sq"(iterations: 20, warmup: 3) {
    $var: Mat[cmplx-float64] u0 <- Mat::full(1024u64, 1024u64, 1.0+0.0i);
    $var: Mat[cmplx-float64] u1 <- WaveOptics::fresnel_angular_spectrum_2d(&u0, 5.0e-6, 633.0e-9, 0.05).unwrap();   # 2 FFT2D of 1024x1024
    black_box(&u1);
}
```

| Source | Upstream | Vetra |
| :--- | :--- | :--- |
| C / C++ | Eigen 2x2/4x4 matrices for ABCD/Jones/Mueller, `<cmath>` Snell by hand, OpenGL/Vulkan `refract()`/`reflect()` shaders (`$std::graphics`) | `AbcdRayMatrix`, `snell_refract`, vector forms in 2.3 |
| C++ (MEEP FDTD, Zemax-style kernels) | rigorous Maxwell solvers | N-A here: `MaxwellFdtdSolver` of [`std-science-electrodynamics-library.md`](std-science-electrodynamics-library.md) |
| Java | none in `java.base`; JOptics-style libraries | `GeometricalOptics`, `WaveOptics` |
| Python (rayoptics, optiland, pyoptica, lightpipes, prysm, poppy) | sequential ray tracing, angular-spectrum/Fresnel/Fraunhofer propagation, Zernike, PSF/MTF | `AbcdRayMatrix` (paraxial), `fresnel_angular_spectrum_2d`, `fraunhofer_fft`, `ZernikeWavefront`; real (non-paraxial) sequential ray tracing is N-A (Not provided: needs surface sag/aspheric solver, planned as `$std::graphics` path tracing) |
| Python (tmm, PyTMM, thin-film libs) | transfer-matrix multilayer R/T/A | `thin_film_reflectance_transmittance` |
| Python (`refractiveindex.info` database, `pyglet` etc.) | tabulated n(lambda) catalogs | `DispersionCatalog` (Sellmeier/Cauchy for N-BK7, fused silica, BAF10, SF11, N-SF6, sapphire, Si, Ge, CaF2) |
| Python (S4, rcwa, grcwa) | rigorous coupled-wave analysis of gratings | N-A (diffractive structures larger than a wavelength use FDTD; scalar grating efficiencies by `grating_orders`) |
| Python (scipy.special/jv, numpy.fft) | Bessel `J1` Airy pattern, `fft2` Fraunhofer | `airy_pattern`, `fraunhofer_fft` |
| Rust | `nalgebra` small matrices, `rayon` tracing crates | same API |

> **PENDING CONVENTION (R2-D5-02)**: seed `$@Hod: "vmem_tier"(...)` removed (not defined by the conventions); tier placement is stated in comments and Section 7.

> **Cross-file note**: the science umbrella and the examples of other members call `GeometricalOptics::snell_refraction`/`GeometricWaveOptics`; the canonical names are `snell_refract` and `GeometricalOptics`.
