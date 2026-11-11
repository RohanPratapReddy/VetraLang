# SCIENCE PACKAGE MEMBER: LIGHT, GEOMETRICAL & WAVE OPTICS, LENSES, MIRRORS & LASERS ($std::science::optics)

- **NOTE**: Member #6 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::optics`, pairing directly with [`$std::transforms`](std-transforms-library.md) (`FFT2D` angular spectrum propagation) and [`$std::graphics`](std-graphics-library.md) (ray/path tracing & colorimetry).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.

---

# 1. GEOMETRICAL OPTICS: LENSES, MIRRORS, ABCD MATRICES & ABERRATIONS (`$std::science::optics`)

| Optical Component / Law | Equations & Mathematical Formulations | Key Capabilities |
| :--- | :--- | :--- |
| **Refraction, Reflection & Dispersion** | **Snell's Law** $n_1\sin\theta_1 = n_2\sin\theta_2$, Critical angle $\theta_c = \arcsin(n_2/n_1)$, **Sellmeier** $n^2(\lambda)=1+\sum \frac{B_i \lambda^2}{\lambda^2-C_i}$, Abbe number $V_d$ | `snell_refract`, `sellmeier_index`, `prism_minimum_deviation` |
| **Lenses & Mirrors Equations** | **Lensmaker's Eq** $\frac{1}{f}=(n-1)\left(\frac{1}{R_1}-\frac{1}{R_2}+\frac{(n-1)d}{n R_1 R_2}\right)$; **Thin/Thick Lens & Concave/Convex Mirror Eq** $\frac{1}{f}=\frac{1}{d_o}+\frac{1}{d_i}$, Magnification $M = -\frac{d_i}{d_o}$ | `lensmaker_focal_length`, `thin_lens_image`, `spherical_mirror_image`, `achromatic_doublet` |
| **`ABCD` Ray Transfer Matrices** | $2\times 2$ paraxial matrices (`free_space`, `thin_lens`, `curved_mirror`, `dielectric_interface`, `thick_lens`, `grin`) + Cavity stability $0 \le \frac{A+D+2}{4} \le 1$ | `AbcdRayMatrix::chain`, `propagate_ray`, `cavity_is_stable` |
| **Primary Seidel Aberrations** | Third-order Spherical, Coma, Astigmatism, Petzval Field Curvature & Distortion sums | `seidel_aberration_sums` |

# 2. WAVE / PHYSICAL OPTICS: FRESNEL, POLARIZATION, DIFFRACTION & GAUSSIAN BEAMS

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

$export: { AbcdRayMatrix, EtalonMetrics, GaussianBeam, GeometricalOptics, WaveOptics };
```

