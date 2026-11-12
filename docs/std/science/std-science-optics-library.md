# SCIENCE PACKAGE MEMBER: LIGHT, GEOMETRICAL & WAVE OPTICS, LENSES, MIRRORS & LASERS ($std::science::optics)

- **NOTE**: Member #6 of the **`std-science`** Standard Library Package ([`std-science-library.md`](std-science-library.md), `$default` scope). Defines `$std::science::optics`, pairing directly with [`$std::transforms`](../math/std-transforms-library.md) (`FFT2D` angular spectrum propagation) and [`$std::graphics`](../graphics-flow/std-graphics-library.md) (ray/path tracing & colorimetry).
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

$export: {
    AbcdRayMatrix, EtalonMetrics, GaussianBeam, GeometricalOptics,
    WaveOptics, SellmeierMaterial, GaussianBeamqParam, FiberOpticChannel,
    ThinFilmMultilayer, NonlinearSusceptibility, ZernikeWavefront, OpticsError,
    $state_optics_source_uninitialized, $state_optics_abcd_ray_tracing, $state_optics_diffraction_propagating, $state_optics_jones_mueller_polarizing,
    $state_optics_thin_film_interfering, $state_optics_focal_plane_converged, $state_optics_tir_evanescent_fault, OpticalPropagationStateMachine,
    trace_coherent_optical_pipeline
};
```

---

# 2. GAUSSIAN BEAMS, THIN-FILM INTERFERENCE, NONLINEAR OPTICS & ZERNIKE ABERRATIONS (`$std::science::optics::photonics`)

## 1. Complex $q$-Parameter Gaussian Beams, Sellmeier Dispersion & Thin-Film Coatings
- **Complex Gaussian Beam Propagation (`GaussianBeamqParam`)**: Complex beam parameter $1/q(z) = 1/R(z) - i \lambda / (\pi n w^2(z))$, Kogelnik $ABCD$ law $q_{\text{out}} = (A q_{\text{in}} + B)/(C q_{\text{in}} + D)$, Gouy phase shift $\zeta(z) = \arctan(z/z_R)$, and Hermite–Gaussian ($\text{HG}_{mn}$) / Laguerre–Gaussian ($\text{LG}_{pl}$ orbital angular momentum) modes.
- **Sellmeier Chromatic Dispersion & Thin-Film Transfer Matrix (`ThinFilmMultilayer`)**: 3-term Sellmeier refractive index $n^2(\lambda) = 1 + \sum_{k=1}^3 \frac{B_k \lambda^2}{\lambda^2 - C_k}$, group velocity dispersion (`GVD` $\beta_2$), and Abeles $2\times 2$ characteristic transfer-matrix method (`TMM`) for multi-layer dielectric Bragg mirrors and anti-reflection (`AR`) coatings.
- **Zernike Wavefront Aberrations & Nonlinear Optics**: Noll/ANSI Zernike polynomials $Z_n^m(\rho, \theta)$, Strehl ratio $S \approx \exp(-\sigma_\phi^2)$, $\chi^{(2)}$ Second-Harmonic Generation (`SHG`) coupled-wave equations, and $\chi^{(3)}$ Kerr self-phase modulation (`SPM`) / Nonlinear Schrödinger Equation (`NLSE`) split-step Fourier solver.

```vetra
$enum: PolarizationBasis { LinearHV, DiagonalAD, CircularRL }
$enum: OpticsError { TotalInternalReflectionTrap, EvanescentModeCutoff, SellmeierResonancePole, SelfFocusingCollapse }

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

# 3. COHERENT WAVE-OPTICS PIPELINE & FORMAL `$stmac` SPECIFICATION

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

$stmac: OpticalPropagationStateMachine {
    $states: {
        $state_optics_source_uninitialized,
        $state_optics_abcd_ray_tracing,
        $state_optics_diffraction_propagating,
        $state_optics_jones_mueller_polarizing,
        $state_optics_thin_film_interfering,
        $state_optics_focal_plane_converged,
        $state_optics_tir_evanescent_fault
    };
    $initial: $state_optics_source_uninitialized;
    $terminal: { $state_optics_focal_plane_converged, $state_optics_tir_evanescent_fault };

    $trans: $state_optics_source_uninitialized -> $state_optics_abcd_ray_tracing : "inject_laser_gaussian_waist";
    $trans: $state_optics_abcd_ray_tracing -> $state_optics_tir_evanescent_fault : "snell_angle_exceeds_critical";
    $trans: $state_optics_abcd_ray_tracing -> $state_optics_thin_film_interfering : "traverse_dielectric_coating_stack";
    $trans: $state_optics_thin_film_interfering -> $state_optics_jones_mueller_polarizing : "apply_birefringent_waveplate";
    $trans: $state_optics_jones_mueller_polarizing -> $state_optics_diffraction_propagating : "launch_angular_spectrum_fft";
    $trans: $state_optics_diffraction_propagating -> $state_optics_focal_plane_converged : "synthesize_psf_and_strehl";
}

$@Hod: "vmem_tier"($tier1_vram)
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

# 4. END-TO-END WORKED EXAMPLE (`.vtra`)

```vetra
$import: {
    GeometricWaveOptics, PhotonicsWavefrontEngine,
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

    # 2. Maréchal Strehl ratio for lambda/14 RMS wavefront aberration (diffraction limit)
    float64 strehl <- PhotonicsWavefrontEngine::marechal_strehl_ratio(1.0 / 14.0);
    $ret 0;
}
```
