# STANDARD SIGNAL, SYSTEM, INTEGRAL & DISCRETE TRANSFORMS LIBRARY ($std::transforms)

- **NOTE**: This specification defines the complete **Standard Integral, Spectral & Discrete Transforms Library** (`$std::transforms`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.transforms" get .` or `$import: $std::transforms;`), and serves as the direct transform kernel backend for [`$std::signals`](std-signals-library.md) (arbitrary-order IIR/FIR filters, Nyquist sampling, convolutions, state-space localization, ADCs/DACs & Welch/Bode spectral analyzers), paired with the [`$std::advmath`](std-advanced-math-library.md) package (Filon/Levin/contour quadrature, Taylor/Laurent series, ODE/PDE spectral solvers) and the [`$std::linalg`](std-matrix-tensor-library.md) package (FFT/`NTT` polynomial multiplication, partial fractions, `t-Product` tensors).
- **NOTE**: `$std::transforms` provides exhaustive continuous and discrete signal/system transformations across the full mathematical hierarchy: **Continuous & Discrete Fourier Series** (with Gibbs smoothing & Parseval power verification), **Continuous-Time Fourier Transform (`CTFT` / `ICTFT`) & `DTFT`**, **Discrete & Fast Fourier Transforms (`DFT` / `IDFT` / `FFT` / `IFFT` / `RFFT` / `FFT2D` / `FFT3D` / `FFTN` / `STFT` / `ISTFT` / Goertzel / `CZT` / `NTT`)**, **Continuous & Discrete Laplace / Inverse Laplace Transforms** (Symbolic rational PFE, Talbot/Gaver–Stehfest/Weeks/Bromwich numerical inversion, Bilinear/Tustin, ZOH, FOH & Impulse-Invariance discretization), **Complex $Z$-Transform & Inverse $Z$-Transform** (Unilateral/Bilateral, Annular `ROC`, Jury & Schur–Cohn BIBO stability, PFE, Power-Series, Cauchy Contour Residue & Bluestein Chirp-$Z$), **Cosine/Sine/Hadamard/Hartley (`DCT-I..IV`, `DST-I..IV`, `MDCT`/`IMDCT`, `FWHT`, `DHT`)**, **Wavelets & Time-Frequency (`DWT`, `SWT`, `WPT`, `CWT`, `WignerVille`)**, **Spatial/Integral (`Hilbert`, `Abel`, `Hankel`, `Mellin`, `Radon`/`IRadon`, `Hough`, `Cepstrum`/`MFCC`)**, **Coordinate / KLT**, and **`$pl` / `$pipeline` partitioned Overlap-Save / Overlap-Add convolution**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. ARCHITECTURE, `$default` REGISTRATION & SCALING CONVENTIONS

```text
+---------------------------------------------------------------------------------------------------+
|  $std::transforms Architecture ($default Scope -> SIMD AVX-512/SVE2, $vmem.$tier1_vram & $pl)    |
|                                                                                                   |
|  [Continuous Signals x(t)] ──> Fourier Series (a_k, b_k, c_k + Lanczos Gibbs) | CTFT / ICTFT      |
|  [Continuous Systems H(s)] ──> Laplace (ROC, ZPK, PFE, Talbot/Stehfest/Weeks) <── Tustin/ZOH ──┐  |
|  [Discrete Signals x[n]]   ──> DFT/IDFT, FFT/IFFT (Radix-2/4/Split/Stockham/6-Step/Bluestein)  │  |
|                            ──> Complex Z / Inv-Z (Annular ROC, Jury, Contour/Power-Series) ◄───┘  |
|                            ──> DCT-I..IV, MDCT, DST, FWHT, DHT, DWT/CWT, Hilbert, Radon, KLT      |
+---------------------------------------------------------------------------------------------------+
```

## 1. Sub-Namespace Layout Inside `$std::transforms`
| Sub-Namespace | Transforms Covered | Hardware / Memory Affinity |
| :--- | :--- | :--- |
| **`$std::transforms::fourier_series`** | Continuous Trigonometric/Polar/Exponential Fourier Series, symmetry, **Gibbs Lanczos/Fejér**, Parseval, 2D FS, **DTFS** | `$tier0_cache` / FPU |
| **`$std::transforms::ctft`** | **CTFT / ICTFT** ($\omega$, $f$, unitary $1/\sqrt{2\pi}$), Filon oscillatory & Gauss–Kronrod quadrature, distribution pairs, **DTFT** ($\omega \in [-\pi,\pi]$) | `$tier0_cache` / SIMD |
| **`$std::transforms::dft_fft`** | `DFT`/`IDFT`, `FFT`/`IFFT` (Cooley-Tukey Radix-2/4/Split/Mixed, Stockham, Six-Step, Bluestein, Rader), `RFFT`, `FFT2D`/`3D`/`N`, `STFT`/`ISTFT`, Goertzel, `NTT`, 20+ Windows | `$tier0_cache` / `$tier1_vram` |
| **`$std::transforms::laplace`** | Continuous Unilateral/Bilateral Laplace & Inv-Laplace (PFE + Talbot/Gaver–Stehfest/Weeks/Bromwich), State-Space & Bilinear/Tustin + ZOH/FOH/Impulse-Inv discretization | `$tier0_cache` / FPU |
| **`$std::transforms::z_transform`** | Unilateral/Bilateral Complex $Z$ & Inv-$Z$, Annular `ROC`, Jury & Schur–Cohn stability, PFE, Power-Series Long Division, Cauchy Contour Residue, Chirp-$Z$ | `$tier0_cache` / SIMD |
| **`$std::transforms::cosine_sine`** | `DCT-I`..`DCT-IV` (ortho JPEG), `DST-I`..`DST-IV`, `MDCT`/`IMDCT` (Princen-Bradley TDAC), `FWHT` (Natural/Dyadic/Sequency), `DHT` | `$tier0_cache` / SIMD |
| **`$std::transforms::wavelet_timefreq`** | `DWT`/`IDWT` (`Haar`, `Daubechies db1..db20`, `Symlet`, `Coiflet`, `Biorthogonal 9/7 & 5/3`), `SWT`, `WPT`, `CWT` (`Morlet`/`Ricker`/`Paul`/`Bump`), `WignerVille` | `$tier2_dram` / `$worker_pool` |
| **`$std::transforms::integral_spatial`** | `Hilbert` (analytic signal & inst. freq), `Abel`/`IAbel`, `Hankel`, `Mellin`, `Radon`/`IRadon` (FBP), `Hough`, `Cepstrum` (Real/Complex/`MFCC`) | `$tier2_dram` / `$tier1_vram` |
| **`$std::transforms::coord_affine`** | Cartesian $\leftrightarrow$ Polar $\leftrightarrow$ Cylindrical $\leftrightarrow$ Spherical $\leftrightarrow$ Barycentric $\leftrightarrow$ Homogeneous, `KLT`/PCA, Givens/Householder | SIMD Regs |
| **`$std::transforms::lti_convolve`** | Partitioned `OverlapSave` & `OverlapAdd` streaming FFT convolution in `$pl`, Cross/Auto-Correlation, Wiener Deconv, Bode/Nyquist, State-Space $\leftrightarrow H(s)/H(z)$ | `$pl` / `$worker_pool` |

### Default Ingestion & Complex Scalar Binding
- Uses native arbitrary-precision complex scalars (`cmplx-float32`, `cmplx-float64`, `cmplx-float128`) with dual imaginary literals `i` / `j`, alongside `$std::math` and `$std::simd`.
```vetra
at $env:$path::$default <- "std.transforms" get .
at $env:$path::$default <- "std.transforms.dft_fft" get { "FftPlan", "StftConfig", "WindowKind" }
at $env:$path::$default <- "std.transforms.laplace" get { "LaplaceRational", "DiscretizeMethod" }
at $env:$path::$default <- "std.transforms.z_transform" get { "ZRational", "ZRegionOfConvergence", "InvZMethod" }
```

---

# 2. FOURIER SERIES, CTFT / INVERSE CTFT & DTFT (`fourier_series`, `ctft`)

## 1. Continuous-Time & Discrete-Time Fourier Series (`FourierSeries`)
Represents any $T$-periodic continuous signal $x(t)$ (fundamental $\omega_0 = \frac{2\pi}{T}$) in all three canonical forms:
- **Trigonometric Form**: $x_N(t) = a_0 + \sum_{k=1}^{N}\left(a_k \cos(k\omega_0 t) + b_k \sin(k\omega_0 t)\right)$
- **Polar / Harmonic Form**: $x_N(t) = c_0 + \sum_{k=1}^{N} A_k \cos(k\omega_0 t + \phi_k)$
- **Complex Exponential Form**: $x_N(t) = \sum_{k=-N}^{N} c_k e^{j k \omega_0 t}$ with $c_k = \frac{1}{T}\int_{t_0}^{t_0+T} x(t) e^{-j k \omega_0 t}\,dt$.
- **Symmetry & Gibbs Stabilization**: Automatic `Even`, `Odd`, and `HalfWave` symmetry acceleration; **Lanczos $\sigma$-factors** ($\text{sinc}(k/(N+1))$) and **Fejér Cesàro weights** ($1 - |k|/N$) eliminating Gibbs ringing near jump discontinuities; **Parseval Power Verification** ($\frac{1}{T}\int_T |x(t)|^2 dt = \sum |c_k|^2$).
- **Discrete-Time Fourier Series (`dtfs_forward`, `dtfs_inverse`)** & **2D Periodic Spatial Fourier Series (`fourier_series_2d`)**.

```vetra
$enum: FourierSymmetry { General, Even, Odd, HalfWaveOdd }
$enum: GibbsFilter     { None, LanczosSigma, FejerCesaro, RaisedCosine }

$struct: FourierSeriesCoeffs {
    float64 period_T;
    float64 omega0;
    float64 a0;
    $list[float64] a_n;             # Cosine harmonics [1..N]
    $list[float64] b_n;             # Sine harmonics [1..N]
    $list[cmplx-float64] c_k;       # Complex exponential harmonics [-N..+N]
    FourierSymmetry symmetry;
    float64 parseval_total_power;
    $fn:"synthesize"($self_ref, float64 t, GibbsFilter filter <- GibbsFilter::None) -> float64;
}

$fn:"compute_fourier_series"(Fn[float64(float64)] x_t, float64 period_T, u32 max_harmonics, float64 t0 <- 0.0) -> FourierSeriesCoeffs;
$fn:"dtfs_forward"(&$arr[cmplx-float64] x_periodic) -> $arr[cmplx-float64];
$fn:"dtfs_inverse"(&$arr[cmplx-float64] a_k) -> $arr[cmplx-float64];
```

## 2. Continuous-Time Fourier Transform (`CTFT` / `ICTFT`) & `DTFT`
- **Normalized Conventions (`CtftNorm`)**: Supports `AngularNonUnitary` ($X(\omega) = \int_{-\infty}^{\infty} x(t)e^{-j\omega t}dt$, $x(t) = \frac{1}{2\pi}\int X(\omega)e^{j\omega t}d\omega$), `OrdinaryFreqHz` ($X(f) = \int x(t)e^{-j 2\pi f t}dt$), and `AngularUnitary` ($1/\sqrt{2\pi}$ symmetric scaling).
- **Hybrid Numerical + Symbolic Evaluators**:
  - **Filon Oscillatory Quadrature & Adaptive Gauss–Kronrod (`GK21`)**: Evaluates $X(\omega)$ and inverse $x(t)$ numerically across arbitrary support intervals without catastrophic high-frequency cancellation.
  - **Analytical Distribution & Closed-Form Pairs**: Native algebraic transform rules for Dirac delta $\delta(t - t_0)$, unit step $u(t)$, signum $\text{sgn}(t)$, $\text{rect}(t/\tau) \leftrightarrow \tau\,\text{sinc}(f\tau)$, $\text{tri}(t/\tau) \leftrightarrow \tau\,\text{sinc}^2(f\tau)$, Gaussian $e^{-\alpha t^2}$, decaying exponential $e^{-\alpha|t|}$, plus Duality, Frequency Shifting, Differentiation ($j\omega$), and Plancherel energy checks!
  - **Continuous LTI System Frequency Response (`ctft_freq_response`)**: Computes magnitude $|H(j\omega)|$, unwrapped phase $\angle H(j\omega)$, and Group Delay $\tau_g(\omega) = -\frac{d\phi}{d\omega}$.
- **Discrete-Time Fourier Transform (`DTFT` / `IDTFT`)**: Evaluates continuous $2\pi$-periodic spectrum $X(e^{j\omega}) = \sum_n x[n]e^{-j\omega n}$ on any dense frequency grid $\omega_m \in [-\pi, \pi]$.

```vetra
$enum: CtftNorm { AngularNonUnitary, OrdinaryFreqHz, AngularUnitary }

$cls: "ContinuousFourier" {
    $mtd: "ctft_eval"(Fn[cmplx-float64(float64)] x_t, float64 t_min, float64 t_max, &$arr[float64] omega_grid, CtftNorm norm <- CtftNorm::AngularNonUnitary) -> $arr[cmplx-float64];
    $mtd: "ictft_eval"(Fn[cmplx-float64(float64)] X_w, float64 w_min, float64 w_max, &$arr[float64] t_grid, CtftNorm norm <- CtftNorm::AngularNonUnitary) -> $arr[cmplx-float64];
    $mtd: "dtft_eval"(&$arr[cmplx-float64] x_n, i64 n_start, &$arr[float64] omega_grid) -> $arr[cmplx-float64];
    $mtd: "group_delay"(&$arr[cmplx-float64] H_w, float64 d_omega) -> $arr[float64];
}
```

---

# 3. DFT, IDFT, FFT, IFFT, STFT, CZT & NTT ENGINE (`$std::transforms::dft_fft`)

## 1. Comprehensive Discrete & Fast Fourier Algorithms
| Transform Routine | Complexity | Underlying Algorithm & Hardware Path |
| :--- | :---: | :--- |
| **`dft` / `idft`** | $O(N^2)$ | Exact Vandermonde summation for verification, prime small-$N$ references & uneven offsets |
| **`fft` / `ifft`** (Power-of-2) | $O(N\log N)$ | **Cooley-Tukey Radix-2 / Radix-4 / Split-Radix**, **Stockham Auto-Sort**, **Six-Step Cache-Blocked** (AVX-512 / SVE2 vectorized butterflies) |
| **`fft` / `ifft`** (Composite / Prime $N$) | $O(N\log N)$ | **Mixed-Radix** ($2, 3, 4, 5, 7$) + **Rader's Prime Permuter** + **Bluestein Chirp-Z Transform (`CZT`)** supporting **any** $N \in \mathbb{N}^+$ in $O(N\log N)$! |
| **`rfft` / `irfft`** | $\approx \frac{1}{2} O(N\log N)$ | Exploits Hermitian symmetry $X[N-k] = X^*[k]$ packing real inputs into $N/2$-point complex FFT ($N/2 + 1$ unique bins) |
| **`fft2d` / `fft3d` / `fftn`** | $O(\prod d_i \sum \log d_i)$ | Row-column cache-transposed SIMD 2D/3D/N-D transforms + `fftshift` / `ifftshift` / `fftfreq` |
| **`stft` / `istft`** | Frame-streamed | Sliding tapered frames, Colab/Overlap-Add (`NOLA` / `COLA` constraint check) + iterative **Griffin-Lim** phase reconstruction |
| **`goertzel` / `sliding_dft`** | $O(N)$ / $O(1)$ per sample | Exact single-frequency DTMF/pilot bin extraction without computing full spectrum |
| **`ntt` / `intt`** | $O(N\log N) \bmod p$ | Exact **Number Theoretic Transform** over prime finite fields (zero rounding error polynomial/big-int multiplication!) |

## 2. Spectral Tapered Window Suite (`WindowKind`)
20+ built-in energy- & amplitude-normalized windows: `Rectangular`, `Bartlett`, `Hann`, `Hamming`, `Blackman`, `ExactBlackman`, `BlackmanHarris`, `Nuttall`, `FlatTop`, `Cosine`, `Tukey(alpha)`, `Kaiser(beta)`, `Gaussian(sigma)`, `Poisson`, `Lanczos`, `DolphChebyshev(atten_db)`, `DpssSlepian(nw)`, `Bohman`.

```vetra
$enum: FftNormMode  { Backward, Forward, Ortho }    # 1/N on IFFT | 1/N on FFT | 1/sqrt(N) symmetric
$enum: FftAlgorithm { AutoOptimal, Radix2DIT, Radix4DIF, SplitRadix, StockhamAutoSort, SixStepBlocked, BluesteinChirpZ, RaderPrime, NaiveDft }

$cls: "FftPlan" {
    $attr: $size_n: usize;
    $attr: $norm: FftNormMode;
    $attr: $algo: FftAlgorithm;
    # Precomputes twiddle factors, bit-reversal / Rader / Bluestein tables in $vmem.$tier0_cache
    $mtd: "create_1d"(usize n, FftNormMode norm <- FftNormMode::Backward, FftAlgorithm algo <- FftAlgorithm::AutoOptimal) -> Result[FftPlan, str];
    $mtd: "create_nd"($list[usize] dims, FftNormMode norm <- FftNormMode::Backward) -> Result[FftPlan, str];
    $mtd: "forward"($self_ref, &$arr[cmplx-float64] inp, &mut $arr[cmplx-float64] out) -> void;
    $mtd: "inverse"($self_ref, &$arr[cmplx-float64] inp, &mut $arr[cmplx-float64] out) -> void;
    $mtd: "forward_real"($self_ref, &$arr[float64] real_inp, &mut $arr[cmplx-float64] half_spec) -> void;
    $mtd: "inverse_real"($self_ref, &$arr[cmplx-float64] half_spec, &mut $arr[float64] real_out) -> void;
}
```

---

# 4. CONTINUOUS & DISCRETE LAPLACE & INVERSE LAPLACE TRANSFORMS (`$std::transforms::laplace`)

## 1. Continuous Unilateral ($\mathcal{L}_+$) & Bilateral ($\mathcal{L}$) Laplace Transforms
- **Symbolic Rational Transfer Functions (`LaplaceRational`)**: $H(s) = \frac{N(s)}{D(s)} = K \frac{\prod (s - z_i)}{\prod (s - p_k)}$ over complex $s = \sigma + j\omega$:
  - **Region of Convergence (`LaplaceRoc`)**: Right half-plane $\text{Re}(s) > \sigma_{\max}$ (causal), Left half-plane $\text{Re}(s) < \sigma_{\min}$ (anticausal), vertical strip $\sigma_1 < \text{Re}(s) < \sigma_2$ (two-sided), or entire $s$-plane. Validates BIBO stability ($\text{ROC}$ contains imaginary axis $j\omega$; causal poles satisfy $\text{Re}(p_k) < 0$).
  - **Initial & Final Value Theorems**: Analytical evaluation of $\lim_{t\to 0^+} f(t) = \lim_{s\to\infty} sF(s)$ and $\lim_{t\to\infty} f(t) = \lim_{s\to 0} sF(s)$.
  - **Partial Fraction Expansion (`partial_fraction_s`)**: Exact **Heaviside residue decomposition** automatically handling distinct real poles, **higher-order repeated poles** ($\frac{A_{k,m}}{(s-p_k)^m}$), improper polynomials ($K_{\text{dirac}}\delta(t)$ direct feedthrough), and **complex conjugate oscillatory pairs** ($\to e^{\alpha t}\cos/\sin(\beta t)$), yielding closed-form `inverse_symbolic(t)`!

## 2. Numerical Inverse Laplace Engines (`InvLaplaceMethod`)
For arbitrary non-rational / transcendental $F(s)$ (e.g., diffusion equations, fractional calculus $s^{-\alpha}$, delay lines $e^{-s\tau}F(s)$, transmission lines):
- **`TalbotContour`**: Deforms Bromwich contour $\sigma + j\omega$ into the left half-plane where $e^{st}$ decays exponentially; machine-precision convergence with tiny quadrature points ($M \approx 16..32$).
- **`GaverStehfest`**: Real-valued $s$-axis sampling avoiding complex arithmetic—ideal for non-oscillatory diffusive/thermal/subsurface PDEs (supports `float128` arbitrary precision to cure Salzer coefficient cancellation!).
- **`WeeksLaguerre`**: Expands $f(t)$ cleanly in orthogonal Laguerre polynomials $e^{\sigma t}\sum a_n L_n(2bt)$ for fast multi-point $t$ evaluation across long time intervals.
- **`BromwichDeHoog`**: FFT-accelerated Bromwich contour integration accelerated with Wynn-Epsilon / Quotient-Difference Padé summation—handles sharp oscillatory/discontinuous responses.

## 3. Continuous-to-Discrete Systems (`DiscretizeMethod` — $s \leftrightarrow z$ Bridge)
Converts continuous Laplace transfer functions $H(s)$ and state-space systems $(\dot{x} = Ax + Bu,\; y = Cx + Du)$ into discrete $H(z)$ / $(A_d, B_d, C_d, D_d)$ at sample period $T_s$:
- **`BilinearTustin(prewarp_hz: Option[float64])`**: Substitutes $s \leftarrow \frac{2}{T_s}\frac{1-z^{-1}}{1+z^{-1}}$ (or pre-warped $\omega_p/\tan(\omega_p T_s / 2)$ matching cutoff frequency $\omega_p$ identically!). Preserves strict left-half-plane $\leftrightarrow$ unit-disk stability mapping!
- **`ZeroOrderHold` (`ZOH`)**: Matrix exponential Padé $[13/13]$ step-invariant discretization $A_d = e^{A T_s}$.
- **`FirstOrderHold` (`FOH`)** & **`ImpulseInvariance`** & **`MatchedPoleZero`** (`z = e^{s T_s}`).
- **Numerical Discrete Laplace (`discrete_laplace_eval`)**: Evaluates unilateral discrete/sampled Laplace sums $\sum_{k=0}^M x(k T_s) e^{-s k T_s} T_s$ directly at complex grid points $s = \sigma + j\omega$.

```vetra
$enum: LaplaceRocKind   { RightHalfPlane, LeftHalfPlane, VerticalStrip, EntireSPlane }
$enum: InvLaplaceMethod { AnalyticPfeResidues, TalbotContour, GaverStehfest, WeeksLaguerre, BromwichDeHoog }
$enum: DiscretizeMethod { BilinearTustin, PrewarpedTustin, ZeroOrderHold, FirstOrderHold, ImpulseInvariance, MatchedPoleZero }

$struct: LaplaceRational {
    $list[float64] num_coeffs;      # Descending powers of s
    $list[float64] den_coeffs;
    LaplaceRocKind roc_kind;
    float64 roc_sigma_min;
    float64 roc_sigma_max;
    $fn:"eval"($self_ref, cmplx-float64 s) -> cmplx-float64;
    $fn:"is_bibo_stable"($self_ref) -> bool;
    $fn:"initial_value"($self_ref) -> Result[float64, str];
    $fn:"final_value"($self_ref) -> Result[float64, str];
    $fn:"to_discrete"($self_ref, float64 Ts, DiscretizeMethod method, float64 prewarp_hz <- 0.0) -> ZRational;
}

$cls: "LaplaceSolver" {
    $mtd: "inverse_symbolic"(&LaplaceRational H_s, &$arr[float64] t_samples) -> $arr[float64];
    $mtd: "inverse_numeric"(Fn[cmplx-float64(cmplx-float64)] F_s, &$arr[float64] t_samples, InvLaplaceMethod method <- InvLaplaceMethod::TalbotContour) -> $arr[float64];
    $mtd: "forward_discrete_sampled"(&$arr[float64] x_k, float64 Ts, cmplx-float64 s) -> cmplx-float64;
}
```

---

# 5. COMPLEX $Z$-TRANSFORM & INVERSE $Z$-TRANSFORM (`$std::transforms::z_transform`)

## 1. Complex $Z$-Plane Signals, Systems & Annular ROC Algebra
For any causal or non-causal discrete sequence $x[n]$, the **Bilateral Complex $Z$-Transform** is:
$$X(z) = \sum_{n=-\infty}^{\infty} x[n] \, z^{-n}, \qquad z = r \, e^{j\omega} \in \mathbb{C}$$
- **Explicit Annular ROC (`ZRegionOfConvergence`)**:
  - `CausalExterior(|z| > r_max)` (Right-sided sequences)
  - `AnticausalInterior(|z| < r_min)` (Left-sided sequences)
  - `AnnulusRing(r_inner < |z| < r_outer)` (Two-sided sequences)
  - `EntireZPlane` / `ExceptOriginAndInf` (Finite-duration FIR sequences)
- **BIBO Stability & Jury / Schur–Cohn Criteria**: Verified via `is_bibo_stable()` (unit circle $|z| = 1$ strictly inside `ROC`), `jury_stability_test()`, `schur_cohn_reflection()`, and phase classification (`MinimumPhase`, `MixedPhase`, `MaximumPhase`, `AllPass`).
- **Complex Transform Calculus**: Time-shift ($z^{-k}$), Z-domain scaling ($X(z/a)$), differentiation ($-z \frac{dX}{dz}$), time reversal ($X(z^{-1})$), convolution ($X_1(z) X_2(z)$ with intersecting ROCs), Initial & Final Value Theorems.

## 2. Four Exact & Numerical Inverse $Z$-Transform Solvers (`InvZMethod`)
1. **`PartialFractionRoc`**: Factors $X(z)/z$ (or $X(z)$ in $z^{-1}$ powers) into distinct, repeated, and complex-conjugate pole residues, then chooses right-sided $a^n u[n]$ vs. left-sided $-a^n u[-n-1]$ termwise strictly according to whether $|p_k|$ sits **inside or outside the declared `ROC`!**
2. **`PowerSeriesLongDivision`**: Polynomial synthetic division extracting exact impulse sequence $x[0], x[1], \dots, x[N-1]$ for causal rational $H(z) = B(z)/A(z)$ (or reverse-power division in $z^n$ for anticausal ROC).
3. **`CauchyContourResidue`**: Evaluates the complex integral $x[n] = \frac{1}{2\pi j}\oint_{|z|=R} X(z) z^{n-1} dz$ along a valid circle radius $R$ chosen inside `ROC` via trapezoidal / FFT evaluation around $z_k = R e^{j 2\pi k/M}$—works for arbitrary irrational/transcendental $X(z)$ (e.g., $\log(1 + a z^{-1})$ or $e^{1/z}$)!
4. **`ChirpZSpiral`**: Evaluates $X(z)$ at arbitrary points along logarithmic spirals $z_k = A W^{-k}$ ($A, W \in \mathbb{C}$) in $O((N+M)\log(N+M))$ time using Bluestein convolution—zooming into high-Q pole resonances near the unit circle!

```vetra
$enum: ZRocKind   { CausalExterior, AnticausalInterior, AnnulusRing, EntireZPlane }
$enum: InvZMethod { PartialFractionRoc, PowerSeriesLongDivision, CauchyContourResidue, ChirpZSpiral }

$struct: ZRegionOfConvergence {
    ZRocKind kind;
    float64 r_inner;
    float64 r_outer;
    $fn:"contains_unit_circle"($self_ref) -> bool;
    $fn:"intersect"($self_ref, &ZRegionOfConvergence other) -> Option[ZRegionOfConvergence];
}

$struct: ZRational {
    $list[cmplx-float64] b_coeffs;   # Numerator in z^-1 (or z)
    $list[cmplx-float64] a_coeffs;   # Denominator in z^-1 (or z)
    ZRegionOfConvergence roc;
    $fn:"eval"($self_ref, cmplx-float64 z) -> cmplx-float64;
    $fn:"freq_response_dtft"($self_ref, &$arr[float64] omega_rad) -> $arr[cmplx-float64];
    $fn:"jury_is_stable"($self_ref) -> bool;
}

$cls: "ZTransformSolver" {
    $mtd: "forward_finite"(&$arr[cmplx-float64] x_n, i64 n_start, cmplx-float64 z) -> cmplx-float64;
    $mtd: "chirp_z"(&$arr[cmplx-float64] x_n, usize m_out, cmplx-float64 A, cmplx-float64 W) -> $arr[cmplx-float64];
    $mtd: "inverse_rational"(&ZRational H_z, i64 n_min, i64 n_max, InvZMethod method <- InvZMethod::PartialFractionRoc) -> $arr[cmplx-float64];
    $mtd: "inverse_contour"(Fn[cmplx-float64(cmplx-float64)] X_z, float64 contour_radius_R, i64 n_min, i64 n_max, usize contour_pts <- 1024) -> $arr[cmplx-float64];
}
```

---

# 6. COSINE, SINE, MDCT, WALSH-HADAMARD, HARTLEY & COORDINATE/KLT (`cosine_sine`, `coord_affine`)

- **Discrete Cosine & Sine Transforms**: **`DCT-I`**, **`DCT-II`** (orthonormal JPEG/HEVC energy compaction), **`DCT-III`** (IDCT), **`DCT-IV`** (self-inverse), **`DST-I`..`DST-IV`** — executed in $O(N\log N)$ via FFT symmetry reduction and SIMD $8\times 8$ block kernels (`dct_2d_8x8`).
- **Modified Discrete Cosine Transform (`MDCT` / `IMDCT`)**: $2N \to N$ overlapped transform obeying Princen–Bradley Time-Domain Aliasing Cancellation (`TDAC`) for MP3/AAC/Opus/Vorbis audio pipelines (`$std::$file:media` interop).
- **Fast Walsh–Hadamard (`FWHT` / `IFWHT`)**: Multiplier-free $\pm 1$ transform in $O(N\log N)$ supporting `Natural`, `Dyadic` (Paley), and `Sequency` (Walsh) orderings.
- **Discrete Hartley (`DHT` / `IDHT`)**: Strictly real-to-real involution transform ($H[k] = \sum x[n] (\cos + \sin)$).
- **Coordinate & Decorrelation Basis (`$std::transforms::coord_affine`)**: Vectorized conversions across `Cartesian2D/3D`, `Polar`, `Cylindrical`, `Spherical`, `Barycentric`, and `Homogeneous`, plus optimal covariance **Karhunen–Loève Transform (`KLT` / PCA basis)** and **Givens / Householder** orthogonal reflectors.

---

# 7. WAVELETS, TIME-FREQUENCY, SPATIAL/INTEGRAL & `$pipeline` CONVOLUTION (`wavelet_timefreq`, `integral_spatial`, `lti_convolve`)

## 1. Wavelet & Bilinear Time-Frequency Analysis (`$std::transforms::wavelet_timefreq`)
- **`DWT` / `IDWT` & `WPT`**: Mallat fast filter-bank pyramid (`1D` and separable `2D` LL/LH/HL/HH) across **Haar**, **Daubechies (`db1`..`db20`)**, **Symlets (`sym2`..`sym12`)**, **Coiflets (`coif1`..`coif5`)**, and **Biorthogonal CDF `5/3` (lossless JPEG2000) & `9/7`**, plus undecimated **Stationary Wavelet Transform (`SWT`)** and full **Wavelet Packet Trees (`WPT`)**.
- **`CWT` & Bilinear TFR**: Continuous Wavelet Scalogram using **`Morlet`**, **`Ricker` (Mexican Hat)**, **`Paul`**, and **`Bump`** wavelets; **Wigner-Ville** & **Choi-Williams** cross-term-suppressed time-frequency distributions.

## 2. Analytical & Spatial Integral Transforms (`$std::transforms::integral_spatial`)
- **`Hilbert`**: Exact $90^\circ$ quadrature phase shifter producing the analytic signal $x_a[n] = x[n] + j\hat{x}[n]$, instantaneous envelope $|x_a[n]|$, unwrapped instantaneous phase & frequency $\frac{1}{2\pi}\frac{d\phi}{dt}$.
- **`Radon` / `IRadon`**: CT Sinogram forward projection across angles $\theta \in [0, \pi)$ and **Filtered Back-Projection (`IRadon`)** using `RamLak`, `SheppLogan`, `Cosine`, or `Hamming` ramp filters!
- **`Hough`**: Classic Line $(\rho, \theta)$, Circle, and Generalized Hough accumulators.
- **`Abel` / `IAbel`**, **`Hankel` (Quasi-Discrete Zero/Order-$\nu$ Fourier-Bessel)**, **`Mellin` (Scale-Invariant)**, and **`Cepstrum` (`RealCepstrum`, `ComplexCepstrum` minimum-phase lifter, `MFCC` Mel-Frequency Cepstral Coefficients)**.

## 3. Streaming FFT Partitioned Convolution in `$pl` / `$pipeline` (`$std::transforms::lti_convolve`)
- **`OverlapSaveConvolver` & `OverlapAddConvolver`** for long FIR/room-impulse-response convolution with near-zero algorithmic latency using uniformly/non-uniformly partitioned `$pl` stage workers, **FFT Cross/Auto-Correlation**, and regularized **Wiener Deconvolution**.

---

```vetra
$cls: "DiscreteCosineSolver" {
    $mtd: "dct_1d"(&$arr[float64] x, u8 dct_type <- 2) -> $arr[float64];
    $mtd: "idct_1d"(&$arr[float64] X, u8 dct_type <- 2) -> $arr[float64];
    $mtd: "mdct_frame"(&$arr[float64] pcm_2n) -> $arr[float64];
    $mtd: "imdct_frame"(&$arr[float64] spec_n) -> $arr[float64];
}

$cls: "WaveletEngine" {
    $mtd: "dwt_1d"(&$arr[float64] x, str wavelet_family, u32 levels) -> $list[$arr[float64]];
    $mtd: "idwt_1d"(&$list[$arr[float64]] coeffs, str wavelet_family) -> $arr[float64];
    $mtd: "cwt_morlet"(&$arr[float64] x, &$arr[float64] scales) -> $arr[$arr[cmplx-float64]];
}

$cls: "RadonHoughEngine" {
    $mtd: "radon_forward"(&$arr[float64] img_2d, &$arr[float64] angles_deg) -> $arr[float64];
    $mtd: "iradon_fbp"(&$arr[float64] sinogram, &$arr[float64] angles_deg, str filter_name) -> $arr[float64];
}

$cls: "OverlapSaveConvolver" {
    $attr: $block_size: usize;
    $mtd: "new"(&$arr[float64] impulse_ir, usize block_size) -> Result[OverlapSaveConvolver, str];
    $mtd: "process_block"($self_mut, &$arr[float64] input_chunk) -> $arr[float64];
}
```

---

# 8. FORMAL TRANSFORM PIPELINE STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state inside **`transform_engine_pipeline_fsm`** MUST strictly be declared as an individual **`$struct: $state_*`**.

```vetra
$struct: $state_xf_uninitialized         { $id: 0; $name: "XF_UNINITIALIZED";         $plan_ready: bool; }
$struct: $state_xf_planning_twiddles     { $id: 1; $name: "XF_PLANNING_TWIDDLES";     $radix_stages: uint16; }
$struct: $state_xf_checking_roc_stability{ $id: 2; $name: "XF_CHECKING_ROC_STABILITY";$is_stable: bool; }
$struct: $state_xf_windowing_padding     { $id: 3; $name: "XF_WINDOWING_PADDING";     $fft_size: uint64; }
$struct: $state_xf_executing_forward     { $id: 4; $name: "XF_EXECUTING_FORWARD";     $butterflies_done: uint64; }
$struct: $state_xf_domain_filtering      { $id: 5; $name: "XF_DOMAIN_FILTERING";      $bins_scaled: uint64; }
$struct: $state_xf_executing_inverse     { $id: 6; $name: "XF_EXECUTING_INVERSE";     $normalized: bool; }
$struct: $state_xf_verified_complete     { $id: 7; $name: "XF_VERIFIED_COMPLETE";     $parseval_err: float64; }

$stmac: ($name <- "transform_engine_pipeline_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_xf_uninitialized;

    $transition: ($from <- &$state_xf_uninitialized, $to <- &$state_xf_planning_twiddles, $guard <- (plan_requested == true)) {
        $current_state <- &$state_xf_planning_twiddles;
    }
    $transition: ($from <- &$state_xf_planning_twiddles, $to <- &$state_xf_checking_roc_stability, $guard <- (has_rational_poles == true)) {
        $current_state <- &$state_xf_checking_roc_stability;
    }
    $transition: ($from <- &$state_xf_planning_twiddles, $to <- &$state_xf_windowing_padding, $guard <- (twiddles_cached == true && has_rational_poles == false)) {
        $current_state <- &$state_xf_windowing_padding;
    }
    $transition: ($from <- &$state_xf_checking_roc_stability, $to <- &$state_xf_windowing_padding, $guard <- (roc_verified == true)) {
        $current_state <- &$state_xf_windowing_padding;
    }
    $transition: ($from <- &$state_xf_windowing_padding, $to <- &$state_xf_executing_forward, $guard <- (input_padded == true)) {
        $current_state <- &$state_xf_executing_forward;
    }
    $transition: ($from <- &$state_xf_executing_forward, $to <- &$state_xf_domain_filtering, $guard <- (apply_spectrum_op == true)) {
        $current_state <- &$state_xf_domain_filtering;
    }
    $transition: ($from <- &$state_xf_executing_forward, $to <- &$state_xf_executing_inverse, $guard <- (invert_directly == true)) {
        $current_state <- &$state_xf_executing_inverse;
    }
    $transition: ($from <- &$state_xf_domain_filtering, $to <- &$state_xf_executing_inverse, $guard <- (spectrum_modified == true)) {
        $current_state <- &$state_xf_executing_inverse;
    }
    $transition: ($from <- &$state_xf_executing_inverse, $to <- &$state_xf_verified_complete, $guard <- (parseval_ok == true)) {
        $current_state <- &$state_xf_verified_complete;
    }
}
```

---

# 9. COMPLETE `$export` SURFACE & END-TO-END WORKED EXAMPLES

## 1. Module `$export` Table
```vetra
$export: {
    $enum: {
        FourierSymmetry, GibbsFilter, CtftNorm, FftNormMode, FftAlgorithm, WindowKind,
        LaplaceRocKind, InvLaplaceMethod, DiscretizeMethod, ZRocKind, InvZMethod
    },
    $struct: {
        FourierSeriesCoeffs, StftConfig, LaplaceRational, ZRegionOfConvergence, ZRational,
        $state_xf_uninitialized, $state_xf_planning_twiddles, $state_xf_checking_roc_stability,
        $state_xf_windowing_padding, $state_xf_executing_forward, $state_xf_domain_filtering,
        $state_xf_executing_inverse, $state_xf_verified_complete
    },
    $cls: {
        ContinuousFourier, FftPlan, LaplaceSolver, ZTransformSolver,
        DiscreteCosineSolver, WaveletEngine, RadonHoughEngine, OverlapSaveConvolver
    },
    $fn: {
        compute_fourier_series, dtfs_forward, dtfs_inverse,
        dft, idft, fft, ifft, rfft, irfft, fft2d, ifft2d, stft, istft, goertzel, ntt, intt,
        dct, idct, mdct, imdct, fwht, ifwht, dht, dwt, idwt, cwt, hilbert_analytic, radon, iradon
    },
    $stmac: { transform_engine_pipeline_fsm }
}
```

## 2. Example 1 — Continuous Fourier Series (Lanczos Gibbs Suppression + Parseval) & Numerical CTFT / ICTFT
```vetra
at $env:$path::$default <- "std.transforms" get .

# Square wave continuous Fourier series on period T = 2.0 with Lanczos Gibbs smoothing
$var: FourierSeriesCoeffs fs <- compute_fourier_series(
    fn(float64 t) -> float64 { $ret (t < 1.0) ? 1.0 : -1.0; },
    period_T <- 2.0, max_harmonics <- 31
);
$var: float64 smoothed <- fs.synthesize(0.02, GibbsFilter::LanczosSigma);

# Continuous-Time Fourier Transform & Inverse round-trip on Gaussian-modulated chirp
$var: $arr[float64] freqs <- linspace(-50.0, 50.0, 512);
$var: $arr[cmplx-float64] X_w <- ContinuousFourier::ctft_eval(chirp_fn, -5.0, 5.0, &freqs, CtftNorm::AngularNonUnitary);
$var: $arr[cmplx-float64] x_reconstructed <- ContinuousFourier::ictft_eval(interp_X, -50.0, 50.0, &t_grid);
```

## 3. Example 2 — Arbitrary-Size Bluestein/Mixed-Radix FFT + Streaming `$pl` Overlap-Save Convolution
```vetra
at $env:$path::$default <- "std.transforms" get .

# Plan works cleanly for non-power-of-2 N = 1500 (auto-selects Mixed-Radix + Bluestein)
$var: FftPlan plan <- FftPlan::create_1d(1500, FftNormMode::Backward, FftAlgorithm::AutoOptimal)?;
plan.forward(&signal_in, &mut spectrum);
plan.inverse(&spectrum, &mut roundtrip_out);

# Real-time streaming FIR room-reverb convolution inside a SIMD $pipeline ($pl)
$var: OverlapSaveConvolver conv <- OverlapSaveConvolver::new(&room_impulse_ir, block_size <- 1024)?;
$pipeline: ($name <- "dsp_fft_filter_pl"; $threading <- SIME; $pipelining <- parallel) {
    $stage: "convolve" <- fn($arr[float64] chunk) -> $arr[float64] { $ret conv.process_block(&chunk); };
}
$var: $arr[float64] wet_audio <- dry_audio_chunk |> dsp_fft_filter_pl;
```

## 4. Example 3 — Continuous Laplace $H(s)$ -> Talbot Inverse + Pre-Warped Tustin to Discrete $H(z)$ -> Complex Inv-$Z$
```vetra
at $env:$path::$default <- "std.transforms" get .

# 2nd-order continuous RLC resonant low-pass filter: H(s) = 1 / (s^2 + 0.4s + 1.0)
$var: LaplaceRational H_s <- LaplaceRational {
    $num_coeffs: [1.0];
    $den_coeffs: [1.0, 0.4, 1.0];
    $roc_kind: LaplaceRocKind::RightHalfPlane;
    $roc_sigma_min: -0.2;
    $roc_sigma_max: f64::INFINITY;
};
assert(H_s.is_bibo_stable() === true);

# 1. Exact continuous step response via Numerical Talbot Contour Inverse Laplace on s^-1 * H(s)
$var: $arr[float64] step_t <- LaplaceSolver::inverse_numeric(
    fn(cmplx-float64 s) -> cmplx-float64 { $ret H_s.eval(s) / s; },
    &t_grid, InvLaplaceMethod::TalbotContour
);

# 2. Pre-warped Bilinear Tustin transform s -> z at Ts = 0.01s, then check Jury stability + Impulse via Contour Inverse Z!
$var: ZRational H_z <- H_s.to_discrete(Ts <- 0.01, DiscretizeMethod::PrewarpedTustin, prewarp_hz <- 0.159);
assert(H_z.roc.contains_unit_circle() && H_z.jury_is_stable());

$var: $arr[cmplx-float64] h_n_residue <- ZTransformSolver::inverse_rational(&H_z, 0, 127, InvZMethod::PartialFractionRoc);
$var: $arr[cmplx-float64] h_n_contour <- ZTransformSolver::inverse_contour(
    fn(cmplx-float64 z) -> cmplx-float64 { $ret H_z.eval(z); }, contour_radius_R <- 1.0, 0, 127
);
```

## 5. Example 4 — Hilbert Analytic Envelope + 2D Daubechies `DWT` + `Radon` / `IRadon` CT Reconstruction
```vetra
at $env:$path::$default <- "std.transforms" get .

$var: $arr[cmplx-float64] analytic <- hilbert_analytic(&am_fm_sensor);
$var: $arr[float64] inst_envelope <- analytic.map(fn(cmplx-float64 v) { $ret v.abs(); });

$var: ($arr[float64] ll, $arr[float64] lh, $arr[float64] hl, $arr[float64] hh) <-- dwt_2d(&img_slab, "db4");
$var: $arr[float64] sinogram <- radon(&phantom_256x256, &theta_180_deg);
$var: $arr[float64] reconstructed_ct <- iradon(&sinogram, &theta_180_deg, "RamLak");
```

---

# 10. COMPLETE API REFERENCE ADDENDUM — `scipy.fft` PARITY, ERROR MODEL & BENCHMARKS

## 1. `TransformError` & `scipy.fft` Functional Parity

```vetra
@error_band("E12400..E12419")
$enum: TransformError {
    EmptyInputSignal,              # N == 0
    NonFiniteInput,                # NaN or Inf in time/frequency domain operand
    InvalidPrewarpFrequency,       # prewarp_hz >= 1.0 / (2.0 * Ts) (exceeds Nyquist)
    RocExcludesUnitCircle,         # Z-transform ROC does not contain |z| = 1
    ContradictoryWaveletFilter,    # unknown wavelet name or signal shorter than filter support
    NolaConstraintViolated         # ISTFT window overlap-add fails NOLA > 0
}

# scipy.fft / numpy.fft typed helpers
$fn:"fftfreq"(u64 n, float64 d <- 1.0) -> $arr[float64];
$fn:"rfftfreq"(u64 n, float64 d <- 1.0) -> $arr[float64];
$fn:"fftshift"[T](&$arr[T] x) -> $arr[T];
$fn:"ifftshift"[T](&$arr[T] x) -> $arr[T];
$fn:"next_fast_len"(u64 target, bool real <- false) -> u64; # 2^a * 3^b * 5^c * 7^d smooth length
$fn:"rfft"(&$arr[float64] x, FftNormMode norm <- FftNormMode::Backward) -> Result[$arr[cmplx-float64], TransformError];
$fn:"irfft"(&$arr[cmplx-float64] X, Option[u64] n <- None, FftNormMode norm <- FftNormMode::Backward) -> Result[$arr[float64], TransformError];
$fn:"hfft"(&$arr[cmplx-float64] x, Option[u64] n <- None) -> Result[$arr[float64], TransformError];
$fn:"ihfft"(&$arr[float64] x, Option[u64] n <- None) -> Result[$arr[cmplx-float64], TransformError];
$fn:"dct"(&$arr[float64] x, u8 type_id <- 2u, bool ortho <- true) -> Result[$arr[float64], TransformError];
$fn:"idct"(&$arr[float64] X, u8 type_id <- 2u, bool ortho <- true) -> Result[$arr[float64], TransformError];
```

## 2. Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `TransformError` | Notes |
| :--- | :--- | :--- |
| `fft` / `rfft` with `N == 0` | `Err(TransformError::EmptyInputSignal)` | `N == 1` returns `[x[0]]` in `O(1)` |
| `NaN` / `Inf` in strict mode | `Err(TransformError::NonFiniteInput)` | Propagates `NaN` in unchecked `fft_raw` |
| `next_fast_len(n)` | `O(log n)` 7-smooth search | Avoids `O(N log N)` Bluestein overhead for large prime `N` |
| `istft` with zero-sum window overlap | `Err(TransformError::NolaConstraintViolated)` | Check NOLA (`Nonzero Overlap Add`) before synthesis |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TransformError` -> `@error_band("E12400..E12419")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

- **Thread-safety & Ownership**: `FftPlan` is immutable after twiddle-factor precomputation and `$sync`-safe; each worker supplies its own scratch buffer or uses thread-local `$vmem.$tier0_cache` arenas. Out-of-place transforms return owned `$arr` buffers; in-place transforms mutate `&mut $arr` with zero heap allocation.

```vetra
$test: "transforms_fft_dct_and_parseval_smoke" {
    $var: $arr[float64] x <- [1.0, 2.0, 3.0, 4.0];
    $var: $arr[cmplx-float64] X <- rfft(&x, FftNormMode::Backward).unwrap();
    $var: $arr[float64] x_rec <- irfft(&X, Some(4u), FftNormMode::Backward).unwrap();
    for (u64 i <- 0u; i < 4u; i <- i + 1u) {
        assert_true(abs(x[i] - x_rec[i]) < 1e-12);
    }
    $var: $arr[float64] c <- dct(&x, 2u, true).unwrap();
    $var: $arr[float64] x_dct <- idct(&c, 2u, true).unwrap();
    assert_true(abs(x[0] - x_dct[0]) < 1e-12);
}
```


