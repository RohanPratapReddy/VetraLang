# STANDARD SIGNAL, SYSTEM, INTEGRAL & DISCRETE TRANSFORMS LIBRARY ($std::transforms)

- **NOTE**: This specification defines the complete **Standard Integral, Spectral & Discrete Transforms Library** (`$std::transforms`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.transforms" get .` or `$import: $std::transforms;`), and serves as the direct transform kernel backend for [`$std::signals`](std-signals-library.md) (arbitrary-order IIR/FIR filters, Nyquist sampling, convolutions, state-space localization, ADCs/DACs & Welch/Bode spectral analyzers), paired with the [`$std::advmath`](std-advanced-math-library.md) package (Filon/Levin/contour quadrature, Taylor/Laurent series, ODE/PDE spectral solvers) and the [`$std::linalg`](std-matrix-tensor-library.md) package (FFT/`NTT` polynomial multiplication, partial fractions, `t-Product` tensors).
- **NOTE**: `$std::transforms` provides exhaustive continuous and discrete signal/system transformations across the full mathematical hierarchy: **Continuous & Discrete Fourier Series** (with Gibbs smoothing & Parseval power verification), **Continuous-Time Fourier Transform (`CTFT` / `ICTFT`) & `DTFT`**, **Discrete & Fast Fourier Transforms (`DFT` / `IDFT` / `FFT` / `IFFT` / `RFFT` / `FFT2D` / `FFT3D` / `FFTN` / `STFT` / `ISTFT` / Goertzel / `CZT` / `NTT`)**, **Continuous & Discrete Laplace / Inverse Laplace Transforms** (Symbolic rational PFE, Talbot/Gaver–Stehfest/Weeks/Bromwich numerical inversion, Bilinear/Tustin, ZOH, FOH & Impulse-Invariance discretization), **Complex $Z$-Transform & Inverse $Z$-Transform** (Unilateral/Bilateral, Annular `ROC`, Jury & Schur–Cohn BIBO stability, PFE, Power-Series, Cauchy Contour Residue & Bluestein Chirp-$Z$), **Cosine/Sine/Hadamard/Hartley (`DCT-I..IV`, `DST-I..IV`, `MDCT`/`IMDCT`, `FWHT`, `DHT`)**, **Wavelets & Time-Frequency (`DWT`, `SWT`, `WPT`, `CWT`, `WignerVille`)**, **Spatial/Integral (`Hilbert`, `Abel`, `Hankel`, `Mellin`, `Radon`/`IRadon`, `Hough`, `Cepstrum`/`MFCC`)**, **Coordinate / KLT**, and **`$pl` / `$pipeline` partitioned Overlap-Save / Overlap-Add convolution**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`); the machine of Section 8 uses the guarded-block form (Form G) of [`state-machines.md`](../../conventions/state-machines.md) Section 1.6.1.
- **NOTE (execution classes)**: all transforms are pure compute on caller-owned buffers: class `COMPUTE` (neither `ASYNC` nor `SYNC-GATE`). Plan creation, `ntt` table setup and wavelet filter lookup are `COMPUTE` too. Every transform `f` with more than `2^20` points, every GPU-resident (`$tier1_vram`) transform and the `$pl` convolvers have an `f_async(.., &CancelToken) -> $handle[Result[R, TransformError]]` twin completing through `$intr_cycle`; a synchronous call above `blocking_point_budget` (default `2^22` points, about 20 ms) returns `ERR_XFORM_WOULD_BLOCK`. Real-time `process_block` of the streaming convolvers is wait-free and allocation-free after construction. There is no `SYNC-GATE` in this document.
- **NOTE (shared types)**: `SolverTolerance`/`CancelToken` come from [`std-advanced-math-library.md`](std-advanced-math-library.md); window metrics and `get_window` are consumed by [`std-signals-library.md`](std-signals-library.md) (which imports `WindowKind` from Section 3.2 here).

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

## 1.1 Sub-Namespace Layout Inside `$std::transforms`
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

## 2.1 Continuous-Time & Discrete-Time Fourier Series (`FourierSeries`)
Represents any $T$-periodic continuous signal $x(t)$ (fundamental $\omega_0 = \frac{2\pi}{T}$) in all three canonical forms:
- **Trigonometric Form**: $x_N(t) = a_0 + \sum_{k=1}^{N}\left(a_k \cos(k\omega_0 t) + b_k \sin(k\omega_0 t)\right)$
- **Polar / Harmonic Form**: $x_N(t) = c_0 + \sum_{k=1}^{N} A_k \cos(k\omega_0 t + \phi_k)$
- **Complex Exponential Form**: $x_N(t) = \sum_{k=-N}^{N} c_k e^{j k \omega_0 t}$ with $c_k = \frac{1}{T}\int_{t_0}^{t_0+T} x(t) e^{-j k \omega_0 t}\,dt$.
- **Symmetry & Gibbs Stabilization**: Automatic `Even`, `Odd`, and `HalfWave` symmetry acceleration; **Lanczos $\sigma$-factors** ($\text{sinc}(k/(N+1))$) and **Fejér Cesàro weights** ($1 - |k|/(N+1)$) eliminating Gibbs ringing near jump discontinuities; **Parseval Power Verification** ($\frac{1}{T}\int_T |x(t)|^2 dt = \sum |c_k|^2$).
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
    $fn:"synthesize"(float64 t, GibbsFilter filter <- GibbsFilter::None) -> float64;
}

$fn:"compute_fourier_series"(Fn[float64(float64)] x_t, float64 period_T, u32 max_harmonics, float64 t0 <- 0.0) -> FourierSeriesCoeffs;
$fn:"dtfs_forward"(&$arr[cmplx-float64] x_periodic) -> $arr[cmplx-float64];
$fn:"dtfs_inverse"(&$arr[cmplx-float64] a_k) -> $arr[cmplx-float64];
```

## 2.2 Continuous-Time Fourier Transform (`CTFT` / `ICTFT`) & `DTFT`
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

## 3.1 Comprehensive Discrete & Fast Fourier Algorithms
| Transform Routine | Complexity | Underlying Algorithm & Hardware Path |
| :--- | :---: | :--- |
| **`dft` / `idft`** | $O(N^2)$ | Exact Vandermonde summation for verification, prime small-$N$ references & uneven offsets |
| **`fft` / `ifft`** (Power-of-2) | $O(N\log N)$ | **Cooley-Tukey Radix-2 / Radix-4 / Split-Radix**, **Stockham Auto-Sort**, **Six-Step Cache-Blocked** (AVX-512 / SVE2 vectorized butterflies) |
| **`fft` / `ifft`** (Composite / Prime $N$) | $O(N\log N)$ | **Mixed-Radix** ($2, 3, 4, 5, 7$) + **Rader's Prime Permuter** + **Bluestein Chirp-Z Transform (`CZT`)** supporting **any** $N \in \mathbb{N}^+$ in $O(N\log N)$! |
| **`rfft` / `irfft`** | $\approx \frac{1}{2} O(N\log N)$ | Exploits Hermitian symmetry $X[N-k] = X^*[k]$ packing real inputs into $N/2$-point complex FFT ($N/2 + 1$ unique bins) |
| **`fft2d` / `fft3d` / `fftn`** | $O(\prod d_i \sum \log d_i)$ | Row-column cache-transposed SIMD 2D/3D/N-D transforms + `fftshift` / `ifftshift` / `fftfreq` |
| **`stft` / `istft`** | Frame-streamed | Sliding tapered frames, Overlap-Add (`COLA` for analysis-window design, `NOLA` for invertibility) + iterative **Griffin-Lim** phase reconstruction |
| **`goertzel` / `sliding_dft`** | $O(N)$ / $O(1)$ per sample | Exact single-frequency DTMF/pilot bin extraction without computing full spectrum |
| **`ntt` / `intt`** | $O(N\log N) \bmod p$ | Exact **Number Theoretic Transform** over prime finite fields (zero rounding error polynomial/big-int multiplication!) |

## 3.2 Spectral Tapered Window Suite (`WindowKind`)
20+ built-in energy- & amplitude-normalized windows: `Rectangular`, `Bartlett`, `Hann`, `Hamming`, `Blackman`, `ExactBlackman`, `BlackmanHarris`, `Nuttall`, `FlatTop`, `Cosine`, `Tukey(alpha)`, `Kaiser(beta)`, `Gaussian(sigma)`, `Poisson`, `Lanczos`, `DolphChebyshev(atten_db)`, `DpssSlepian(nw)`, `Bohman`.

```vetra
$enum: FftNormMode  { Backward, Forward, Ortho }    # 1/N on IFFT | 1/N on FFT | 1/sqrt(N) symmetric
$enum: FftAlgorithm { AutoOptimal, Radix2DIT, Radix4DIF, SplitRadix, StockhamAutoSort, SixStepBlocked, BluesteinChirpZ, RaderPrime, NaiveDft }

$cls: "FftPlan" {
    $attr: size_n: usize;
    $attr: norm: FftNormMode;
    $attr: algo: FftAlgorithm;
    # Precomputes twiddle factors, bit-reversal / Rader / Bluestein tables in $vmem.$tier0_cache
    $mtd: "create_1d"(usize n, FftNormMode norm <- FftNormMode::Backward, FftAlgorithm algo <- FftAlgorithm::AutoOptimal) -> Result[FftPlan, TransformError];
    $mtd: "create_nd"($list[usize] dims, FftNormMode norm <- FftNormMode::Backward) -> Result[FftPlan, str];
    $mtd: "forward"(&$arr[cmplx-float64] inp, &mut $arr[cmplx-float64] out) -> void;
    $mtd: "inverse"(&$arr[cmplx-float64] inp, &mut $arr[cmplx-float64] out) -> void;
    $mtd: "forward_real"(&$arr[float64] real_inp, &mut $arr[cmplx-float64] half_spec) -> void;
    $mtd: "inverse_real"(&$arr[cmplx-float64] half_spec, &mut $arr[float64] real_out) -> void;
}
```

## 3.3 Window Definitions, `WindowKind` and `StftConfig`

`get_window(kind, n, fftbins)` returns the **periodic** window (length `n`, DFT-even; use for spectral analysis and STFT, `fftbins = true`) or the **symmetric** window (`fftbins = false`; use for FIR design): the periodic window of length `n` is the symmetric window of length `n + 1` with the last sample dropped. With `m = n` (periodic) or `m = n - 1` (symmetric): Hann `w[i] = 0.5 - 0.5 cos(2 pi i / m)`; Hamming `0.54 - 0.46 cos(2 pi i / m)` (exact-optimal `25/46, 21/46`: `ExactHamming`); Blackman `0.42 - 0.5 cos(2 pi i/m) + 0.08 cos(4 pi i/m)`; Blackman-Harris 4-term `0.35875 - 0.48829 cos + 0.14128 cos(2.) - 0.01168 cos(3.)`; Bartlett `1 - |2i/m - 1|`; Kaiser `I_0(beta sqrt(1 - (2i/m - 1)^2)) / I_0(beta)`; Gaussian `exp(-0.5 ((i - m/2)/sigma)^2)`; Tukey = Hann tapers over a fraction `alpha/2` at each end (`alpha = 0` rectangular, `1` Hann); Sine `sin(pi (i + 0.5)/n)`.

| `WindowKind` | Coherent gain `sum w / n` | ENBW (bins) | Peak side-lobe (dB) | Scalloping loss (dB) |
| :--- | :---: | :---: | :---: | :---: |
| `Rectangular` | 1.000 | 1.000 | -13.3 | 3.92 |
| `Bartlett` | 0.500 | 1.333 | -26.5 | 1.82 |
| `Hann` | 0.500 | 1.500 | -31.5 | 1.42 |
| `Hamming` | 0.540 | 1.363 | -42.7 | 1.78 |
| `Blackman` | 0.420 | 1.727 | -58.1 | 1.10 |
| `BlackmanHarris` (4-term) | 0.359 | 2.004 | -92.0 | 0.83 |
| `Nuttall` (4-term, continuous 1st derivative) | 0.364 | 1.977 | -93.3 | 0.85 |
| `FlatTop` (5-term, ISO 18431-2 coefficients) | 0.216 | 3.770 | -93.0 | 0.01 |
| `Kaiser(beta)` | `I_0`-dependent | `beta = 8.6`: about 1.8 | `beta = 8.6`: about -60 | monotone in `beta` |

Rules: amplitude-correct spectra divide by the coherent gain; power-correct spectra divide by `sum w^2` (`ENBW = n sum w^2 / (sum w)^2`). The NOLA constraint for `istft` is `sum_m w^2[n - m H] > 0` for all `n` (`H` = hop); COLA for exact overlap-add of the *analysis* window is `sum_m w[n - m H] = const` (Hann at `H = n/2` or `n/4`; Hamming at `H = n/2`).

```vetra
$enum: WindowSymmetry { Periodic, Symmetric }

# Payload variants follow the signals doc (Kaiser(beta) etc.). Parzen..KaiserBesselDerived close gap R2-D2-01 of the signals member.
$enum: WindowKind {
    Rectangular, Bartlett, Hann, Hamming, ExactHamming, Blackman, ExactBlackman, BlackmanHarris, Nuttall, FlatTop,
    Cosine, Sine, Poisson, Lanczos, Bohman, Parzen, Welch, BartlettHann, Exponential(float64),
    Tukey(float64), Kaiser(float64), Gaussian(float64), GeneralGaussian(float64, float64),
    DolphChebyshev(float64), DpssSlepian(float64), Taylor(u32, float64), GeneralCosine($arr[float64]),
    KaiserBesselDerived(float64)
}

$struct: StftConfig {
    WindowKind window      <- WindowKind::Hann;
    usize n_fft            <- 2048u;
    usize hop              <- 512u;                 # must satisfy 1 <= hop <= n_fft
    usize win_length       <- 0u;                   # 0 = n_fft; shorter windows are zero-padded centred
    bool  center           <- true;                 # reflect-pad n_fft/2 so frame t is centred on t * hop
    $string pad_mode       <- "reflect";            # reflect | constant | edge
    FftNormMode norm       <- FftNormMode::Backward;
    bool  onesided         <- true;                 # real input -> n_fft/2 + 1 bins
}

$cls: "WindowFactory" {
    # COMPUTE, O(n) (DPSS O(n^2) eigenproblem of the tridiagonal matrix, Chebyshev O(n log n) via FFT)
    $mtd: "get_window"(WindowKind kind, usize n, bool fftbins <- true) -> Result[$arr[float64], TransformError];
    $mtd: "enbw"(&$arr[float64] w) -> float64;
    $mtd: "coherent_gain"(&$arr[float64] w) -> float64;
    $mtd: "check_cola"(&$arr[float64] w, usize hop, float64 tol <- 1e-10) -> bool;
    $mtd: "check_nola"(&$arr[float64] w, usize hop, float64 tol <- 1e-10) -> bool;
}
```

## 3.4 Conventions, Accuracy, Cost and the `scipy.fft` / `numpy.fft` Surface

**Sign and scaling.** Forward `X[k] = sum_(n=0..N-1) x[n] e^(-2 pi i k n / N)`, inverse `x[n] = (1/N) sum X[k] e^(+2 pi i k n / N)` (`Backward`); `Forward` moves `1/N` to the forward transform; `Ortho` uses `1/sqrt(N)` both ways (unitary, Parseval `sum |x|^2 = sum |X|^2`; for `Backward` Parseval is `sum |x|^2 = (1/N) sum |X|^2`). Frequencies: `fftfreq(n, d) = [0, 1, ..., (n-1)/2, -n/2 (n even) .., -1] / (d n)`; `rfftfreq = [0, 1, ..., n/2] / (d n)`; `fftshift` rotates by `floor(n/2)`, `ifftshift` by `-floor(n/2)` (they differ for odd `n`). `rfft` of length `n` returns `n/2 + 1` bins, imaginary parts of bin 0 (and bin `n/2` for even `n`) are exactly 0; `irfft` needs the target length `n` because `2(m-1)` and `2(m-1)+1` are both valid.

**Cost.** Complex radix-2 FFT: `5 N log2 N` real flops; split-radix `4 N log2 N - 6 N + 8`; real input about half. Bluestein costs three FFTs of length `M >= 2N - 1` (power of two or 7-smooth) plus `O(N)` chirp multiplications, so `~ 3x` a same-size power-of-two transform; Rader (prime `N`) reduces to a cyclic convolution of length `N - 1`. `next_fast_len(n, real)` returns the smallest `2^a 3^b 5^c 7^d >= n` (`real = true` also allows the 11-factor of the real kernels) and is the recommended padding.

**Accuracy.** With twiddles generated in `float128` and rounded once, the relative RMS error is `O(eps sqrt(log2 N))` (worst case `O(eps log2 N)`); naive recurrence twiddles degrade to `O(eps sqrt(N))` and are forbidden. Bluestein loses about `log2(M)` more bits; `ComplexStep`-style tests: `ifft(fft(x))` round trip error `<= 4 eps log2(N) ||x||_2` is the acceptance bound.

**Plan effort.** `PlanEffort { Estimate, Measure, Patient, Wisdom }` (FFTW flags): `Estimate` picks the algorithm from a cost model, `Measure`/`Patient` time candidate codelet/radix factorizations (`O(10^2)` trial transforms) and store the winner in the process-wide *wisdom cache* keyed by `(n, dtype, layout, norm, isa)`; plans are immutable afterwards (thread-safe, `Wisdom` only reads).

```vetra
$enum: PlanEffort { Estimate, Measure, Patient, Wisdom }

$struct: FftOptions {
    FftNormMode norm   <- FftNormMode::Backward;
    PlanEffort effort  <- PlanEffort::Estimate;
    u32 workers        <- 1u;                   # scipy `workers`; 0 = $worker_pool width; -1 style 'all cores' is workers = 0
    bool overwrite_input <- false;
}

# N-D forms take optional `s` (output shape, zero-pad/crop) and `axes`, as scipy.fft; all COMPUTE (+ _async twin)
$fn:"fft"(&$arr[cmplx-float64] x, Option[usize] n <- None, &FftOptions o <- default) -> Result[$arr[cmplx-float64], TransformError];
$fn:"ifft"(&$arr[cmplx-float64] x, Option[usize] n <- None, &FftOptions o <- default) -> Result[$arr[cmplx-float64], TransformError];
$fn:"fftn"(&NdArray[cmplx-float64] x, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[cmplx-float64], TransformError];
$fn:"ifftn"(&NdArray[cmplx-float64] x, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[cmplx-float64], TransformError];
$fn:"rfftn"(&NdArray[float64] x, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[cmplx-float64], TransformError];
$fn:"irfftn"(&NdArray[cmplx-float64] X, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[float64], TransformError];
$fn:"hfftn"(&NdArray[cmplx-float64] x, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[float64], TransformError];
$fn:"ihfftn"(&NdArray[float64] x, Option[$arr[usize]] s <- None, Option[$arr[i64]] axes <- None, &FftOptions o <- default) -> Result[NdArray[cmplx-float64], TransformError];
# fft2/ifft2/rfft2/irfft2/hfft2/ihfft2 are the axes = [-2, -1] specialisations of the *n forms.
$fn:"dst"(&$arr[float64] x, u8 type_id <- 2u, bool ortho <- true) -> Result[$arr[float64], TransformError];
$fn:"idst"(&$arr[float64] X, u8 type_id <- 2u, bool ortho <- true) -> Result[$arr[float64], TransformError];
$fn:"dctn"(&NdArray[float64] x, u8 type_id <- 2u, Option[$arr[i64]] axes <- None, bool ortho <- true) -> Result[NdArray[float64], TransformError];
$fn:"dstn"(&NdArray[float64] x, u8 type_id <- 2u, Option[$arr[i64]] axes <- None, bool ortho <- true) -> Result[NdArray[float64], TransformError];
$fn:"prev_fast_len"(u64 target, bool real <- false) -> u64;
# scipy.fft.fht: fast Hankel transform on a log grid (FFTLog, Hamilton 2000); offset chosen by fhtoffset for lowest ringing
$fn:"fht"(&$arr[float64] a, float64 dln, float64 mu, float64 offset <- 0.0, bool bias <- false) -> Result[$arr[float64], TransformError];
$fn:"ifht"(&$arr[float64] A, float64 dln, float64 mu, float64 offset <- 0.0, bool bias <- false) -> Result[$arr[float64], TransformError];
$fn:"fhtoffset"(float64 dln, float64 mu, float64 initial <- 0.0, float64 bias <- 0.0) -> float64;
# scipy.signal.czt / zoom_fft: chirp-z on arc of unit circle
$fn:"czt"(&$arr[cmplx-float64] x, Option[usize] m <- None, Option[cmplx-float64] w <- None, cmplx-float64 a <- 1.0+0.0i) -> Result[$arr[cmplx-float64], TransformError];
$fn:"czt_points"(usize m, Option[cmplx-float64] w <- None, cmplx-float64 a <- 1.0+0.0i) -> $arr[cmplx-float64];
$fn:"zoom_fft"(&$arr[cmplx-float64] x, (float64, float64) f_range, Option[usize] m <- None, float64 fs <- 2.0) -> Result[$arr[cmplx-float64], TransformError];
```

**Number-theoretic transform moduli** (`NttModulus`): `998244353 = 119 * 2^23 + 1` (primitive root 3, length up to `2^23`), `469762049 = 7 * 2^26 + 1` (root 3), `167772161 = 5 * 2^25 + 1` (root 3), and the 64-bit Goldilocks prime `2^64 - 2^32 + 1` (root 7, length up to `2^32`, reduction by shifts and adds). Exact convolution of integer sequences whose products can exceed one modulus uses two or three moduli and the Chinese remainder theorem (`ntt_convolve_exact`). Error `ERR_XFORM_NTT_MODULUS_INVALID` if `N` does not divide `p - 1`.

```vetra
$enum: NttModulus { P998244353, P469762049, P167772161, Goldilocks64 }
$fn:"ntt_convolve_exact"(&$arr[u64] a, &$arr[u64] b) -> Result[$arr[u128], TransformError];   # exact integer convolution, CRT over 3 moduli
```

**Algorithm identities** (test oracles): Bluestein `X[k] = w_k sum_n (x[n] w_n) conj(w_(k-n))` with `w_n = e^(-i pi n^2 / N)` (use `n^2 mod 2N` to keep the phase argument small); Goertzel `s[n] = x[n] + 2 cos(2 pi k/N) s[n-1] - s[n-2]`, `|X[k]|^2 = s[N-1]^2 + s[N-2]^2 - 2 cos(2 pi k/N) s[N-1] s[N-2]`; `fft([1, 2, 3, 4]) = [10, -2+2i, -2, -2-2i]`, `rfft([1, 2, 3, 4]) = [10, -2+2i, -2]`; `fft` of a unit impulse is all ones; `fft` of a constant `c` is `[N c, 0, ..., 0]`.

---

# 4. CONTINUOUS & DISCRETE LAPLACE & INVERSE LAPLACE TRANSFORMS (`$std::transforms::laplace`)

## 4.1 Continuous Unilateral ($\mathcal{L}_+$) & Bilateral ($\mathcal{L}$) Laplace Transforms
- **Symbolic Rational Transfer Functions (`LaplaceRational`)**: $H(s) = \frac{N(s)}{D(s)} = K \frac{\prod (s - z_i)}{\prod (s - p_k)}$ over complex $s = \sigma + j\omega$:
  - **Region of Convergence (`LaplaceRoc`)**: Right half-plane $\text{Re}(s) > \sigma_{\max}$ (causal), Left half-plane $\text{Re}(s) < \sigma_{\min}$ (anticausal), vertical strip $\sigma_1 < \text{Re}(s) < \sigma_2$ (two-sided), or entire $s$-plane. Validates BIBO stability ($\text{ROC}$ contains imaginary axis $j\omega$; causal poles satisfy $\text{Re}(p_k) < 0$).
  - **Initial & Final Value Theorems**: Analytical evaluation of $\lim_{t\to 0^+} f(t) = \lim_{s\to\infty} sF(s)$ and $\lim_{t\to\infty} f(t) = \lim_{s\to 0} sF(s)$.
  - **Partial Fraction Expansion (`partial_fraction_s`)**: Exact **Heaviside residue decomposition** automatically handling distinct real poles, **higher-order repeated poles** ($\frac{A_{k,m}}{(s-p_k)^m}$), improper polynomials ($K_{\text{dirac}}\delta(t)$ direct feedthrough), and **complex conjugate oscillatory pairs** ($\to e^{\alpha t}\cos/\sin(\beta t)$), yielding closed-form `inverse_symbolic(t)`!

## 4.2 Numerical Inverse Laplace Engines (`InvLaplaceMethod`)
For arbitrary non-rational / transcendental $F(s)$ (e.g., diffusion equations, fractional calculus $s^{-\alpha}$, delay lines $e^{-s\tau}F(s)$, transmission lines):
- **`TalbotContour`**: Deforms Bromwich contour $\sigma + j\omega$ into the left half-plane where $e^{st}$ decays exponentially; machine-precision convergence with tiny quadrature points ($M \approx 16..32$).
- **`GaverStehfest`**: Real-valued $s$-axis sampling avoiding complex arithmetic—ideal for non-oscillatory diffusive/thermal/subsurface PDEs (supports `float128` arbitrary precision to cure Salzer coefficient cancellation!).
- **`WeeksLaguerre`**: Expands $f(t)$ cleanly in orthogonal Laguerre polynomials $e^{\sigma t}\sum a_n L_n(2bt)$ for fast multi-point $t$ evaluation across long time intervals.
- **`BromwichDeHoog`**: FFT-accelerated Bromwich contour integration accelerated with Wynn-Epsilon / Quotient-Difference Padé summation—handles sharp oscillatory/discontinuous responses.

## 4.3 Continuous-to-Discrete Systems (`DiscretizeMethod` — $s \leftrightarrow z$ Bridge)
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
    $fn:"eval"(cmplx-float64 s) -> cmplx-float64;
    $fn:"is_bibo_stable"() -> bool;
    $fn:"initial_value"() -> Result[float64, TransformError];
    $fn:"final_value"() -> Result[float64, TransformError];
    $fn:"to_discrete"(float64 Ts, DiscretizeMethod method, float64 prewarp_hz <- 0.0) -> ZRational;
}

$cls: "LaplaceSolver" {
    $mtd: "inverse_symbolic"(&LaplaceRational H_s, &$arr[float64] t_samples) -> $arr[float64];
    $mtd: "inverse_numeric"(Fn[cmplx-float64(cmplx-float64)] F_s, &$arr[float64] t_samples, InvLaplaceMethod method <- InvLaplaceMethod::TalbotContour) -> $arr[float64];
    $mtd: "forward_discrete_sampled"(&$arr[float64] x_k, float64 Ts, cmplx-float64 s) -> cmplx-float64;
}
```

## 4.4 Transform Pairs, Discretization Variants and Oracles

| `f(t)` (t >= 0) | `F(s)` | ROC |
| :--- | :--- | :--- |
| `delta(t)` | `1` | all `s` |
| `u(t)` | `1/s` | `Re s > 0` |
| `t^n` | `n! / s^(n+1)` | `Re s > 0` |
| `e^(-a t)` | `1/(s + a)` | `Re s > -Re a` |
| `sin(w t)` | `w / (s^2 + w^2)` | `Re s > 0` |
| `cos(w t)` | `s / (s^2 + w^2)` | `Re s > 0` |
| `e^(-a t) sin(w t)` | `w / ((s + a)^2 + w^2)` | `Re s > -a` |
| `t^(-1/2)` | `sqrt(pi / s)` | `Re s > 0` |
| `f(t - T) u(t - T)` | `e^(-s T) F(s)` | unchanged |

Oracles: `inverse_numeric(F = 1/(s+1), t = 1)` equals `e^-1 = 0.36787944117144233` to `1e-12` with Talbot (`M = 24`); Gaver-Stehfest needs `>= 32` digits of working precision (`float128`) for `N = 16` and fails by loss of significance in `float64` above `N = 8`; initial value of `1/(s+1)` is `1`, final value `0`; final value of `1/(s(s+1))` is `1`, but of `1/(s^2 + 1)` is *undefined* (poles on the imaginary axis: `ERR_XFORM_FINAL_VALUE_UNDEFINED`).

`DiscretizeMethod` additions (`scipy.signal.cont2discrete` methods): `ForwardEuler` (`s = (z - 1)/Ts`, may map a stable system to an unstable one), `BackwardEuler` (`s = (1 - z^-1)/Ts`; maps the left half-plane into the disc `|z - 1/2| < 1/2`, so stable systems stay stable, but unstable ones with poles near `s = 1/Ts` can also become stable: damping is added artificially), `GeneralizedBilinear` (`s = (1 - z^-1) / (Ts (alpha + (1 - alpha) z^-1))`, `alpha = 1/2` is Tustin). Tustin of `H(s) = 1/(s + 1)` at `Ts = 2` is `(1 + z^-1)/2` (`b = [0.5, 0.5]`, `a = [1, 0]`); ZOH of the same at `Ts = ln 2` has pole `z = e^(-Ts) = 0.5` and `H(z) = 0.5 z^-1 / (1 - 0.5 z^-1)`. Pre-warping keeps `|H(j w_p)|` exact at `w_p` (`ERR_XFORM_INVALID_PREWARP_FREQUENCY` if `w_p >= pi/Ts`).

```vetra
# Additive variants (declared with the enums above): DiscretizeMethod::{ForwardEuler, BackwardEuler, GeneralizedBilinear}, InvLaplaceMethod::CohenAcceleration
$fn:"residue_s"(&$arr[float64] num, &$arr[float64] den) -> Result[($arr[cmplx-float64] r, $arr[cmplx-float64] p, $arr[float64] k), TransformError];    # scipy.signal.residue
$fn:"residuez"(&$arr[float64] b, &$arr[float64] a) -> Result[($arr[cmplx-float64] r, $arr[cmplx-float64] p, $arr[float64] k), TransformError];       # scipy.signal.residuez
$fn:"cont2discrete"(&LaplaceRational sys, float64 Ts, DiscretizeMethod method, float64 alpha <- 0.5) -> Result[ZRational, TransformError];
```

---

# 5. COMPLEX $Z$-TRANSFORM & INVERSE $Z$-TRANSFORM (`$std::transforms::z_transform`)

## 5.1 Complex $Z$-Plane Signals, Systems & Annular ROC Algebra
For any causal or non-causal discrete sequence $x[n]$, the **Bilateral Complex $Z$-Transform** is:
$$X(z) = \sum_{n=-\infty}^{\infty} x[n] \, z^{-n}, \qquad z = r \, e^{j\omega} \in \mathbb{C}$$
- **Explicit Annular ROC (`ZRegionOfConvergence`)**:
  - `CausalExterior(|z| > r_max)` (Right-sided sequences)
  - `AnticausalInterior(|z| < r_min)` (Left-sided sequences)
  - `AnnulusRing(r_inner < |z| < r_outer)` (Two-sided sequences)
  - `EntireZPlane` / `ExceptOriginAndInf` (Finite-duration FIR sequences)
- **BIBO Stability & Jury / Schur–Cohn Criteria**: Verified via `is_bibo_stable()` (unit circle $|z| = 1$ strictly inside `ROC`), `jury_stability_test()`, `schur_cohn_reflection()`, and phase classification (`MinimumPhase`, `MixedPhase`, `MaximumPhase`, `AllPass`).
- **Complex Transform Calculus**: Time-shift ($z^{-k}$), Z-domain scaling ($X(z/a)$), differentiation ($-z \frac{dX}{dz}$), time reversal ($X(z^{-1})$), convolution ($X_1(z) X_2(z)$ with intersecting ROCs), Initial & Final Value Theorems.

## 5.2 Four Exact & Numerical Inverse $Z$-Transform Solvers (`InvZMethod`)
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
    $fn:"contains_unit_circle"() -> bool;
    $fn:"intersect"(&ZRegionOfConvergence other) -> Option[ZRegionOfConvergence];
}

$struct: ZRational {
    $list[cmplx-float64] b_coeffs;   # Numerator in z^-1 (or z)
    $list[cmplx-float64] a_coeffs;   # Denominator in z^-1 (or z)
    ZRegionOfConvergence roc;
    $fn:"eval"(cmplx-float64 z) -> cmplx-float64;
    $fn:"freq_response_dtft"(&$arr[float64] omega_rad) -> $arr[cmplx-float64];
    $fn:"jury_is_stable"() -> bool;
}

$cls: "ZTransformSolver" {
    $mtd: "forward_finite"(&$arr[cmplx-float64] x_n, i64 n_start, cmplx-float64 z) -> cmplx-float64;
    $mtd: "chirp_z"(&$arr[cmplx-float64] x_n, usize m_out, cmplx-float64 A, cmplx-float64 W) -> $arr[cmplx-float64];
    $mtd: "inverse_rational"(&ZRational H_z, i64 n_min, i64 n_max, InvZMethod method <- InvZMethod::PartialFractionRoc) -> $arr[cmplx-float64];
    $mtd: "inverse_contour"(Fn[cmplx-float64(cmplx-float64)] X_z, float64 contour_radius_R, i64 n_min, i64 n_max, usize contour_pts <- 1024) -> $arr[cmplx-float64];
}
```

## 5.3 Pairs, Region-of-Convergence Rules and Oracles

| `x[n]` | `X(z)` | ROC |
| :--- | :--- | :--- |
| `delta[n - k]` | `z^-k` | all `z` (except `0` if `k > 0`, `inf` if `k < 0`) |
| `a^n u[n]` | `1 / (1 - a z^-1)` | `|z| > |a|` |
| `-a^n u[-n-1]` | `1 / (1 - a z^-1)` | `|z| < |a|` |
| `n a^n u[n]` | `a z^-1 / (1 - a z^-1)^2` | `|z| > |a|` |
| `cos(w0 n) u[n]` | `(1 - cos w0 z^-1) / (1 - 2 cos w0 z^-1 + z^-2)` | `|z| > 1` |
| `sin(w0 n) u[n]` | `sin w0 z^-1 / (1 - 2 cos w0 z^-1 + z^-2)` | `|z| > 1` |

Rules: the ROC is an annulus bounded by poles and contains no pole; a right-sided sequence has ROC `|z| > r_max`, a left-sided one `|z| < r_min`; the sum of two sequences has at least the intersection of the ROCs (larger on pole-zero cancellation); stability of a causal system requires all poles `|p| < 1` (Jury: for `A(z) = a0 z^n + .. + an`, `a0 > 0`, `A(1) > 0`, `(-1)^n A(-1) > 0`, `|an| < a0`, plus the `n - 2` Jury-table row conditions). Oracles: inverse of `1/(1 - 0.5 z^-1)` with `|z| > 0.5` is `0.5^n u[n]` (`h[0..3] = 1, 0.5, 0.25, 0.125`) and with `|z| < 0.5` is `-0.5^n u[-n-1]`; the two differ, so the inverse is ambiguous without a declared region of convergence: `inverse_rational` therefore always uses `ZRational.roc` (a mandatory field) to pick right- or left-sided terms. `ZRational::freq_response_dtft` equals `H(e^(j w))` only if the unit circle lies in the ROC.

---

# 6. COSINE, SINE, MDCT, WALSH-HADAMARD, HARTLEY & COORDINATE/KLT (`cosine_sine`, `coord_affine`)

- **Discrete Cosine & Sine Transforms**: **`DCT-I`**, **`DCT-II`** (orthonormal JPEG/HEVC energy compaction), **`DCT-III`** (IDCT), **`DCT-IV`** (self-inverse), **`DST-I`..`DST-IV`** — executed in $O(N\log N)$ via FFT symmetry reduction and SIMD $8\times 8$ block kernels (`dct_2d_8x8`).
- **Modified Discrete Cosine Transform (`MDCT` / `IMDCT`)**: $2N \to N$ overlapped transform obeying Princen–Bradley Time-Domain Aliasing Cancellation (`TDAC`) for MP3/AAC/Opus/Vorbis audio pipelines (`$std::$file:media` interop).
- **Fast Walsh–Hadamard (`FWHT` / `IFWHT`)**: Multiplier-free $\pm 1$ transform in $O(N\log N)$ supporting `Natural`, `Dyadic` (Paley), and `Sequency` (Walsh) orderings.
- **Discrete Hartley (`DHT` / `IDHT`)**: Real-to-real transform $H[k] = \sum_n x[n]\,\text{cas}(2\pi nk/N)$, $\text{cas}=\cos+\sin$; self-inverse up to scale ($H\,H = N\,I$, an involution with the $1/\sqrt N$ ortho scaling) and related to the DFT by $H[k] = \text{Re}X[k] - \text{Im}X[k]$.
- **Coordinate & Decorrelation Basis (`$std::transforms::coord_affine`)**: Vectorized conversions across `Cartesian2D/3D`, `Polar`, `Cylindrical`, `Spherical`, `Barycentric`, and `Homogeneous`, plus optimal covariance **Karhunen–Loève Transform (`KLT` / PCA basis)** and **Givens / Householder** orthogonal reflectors.

## 6.1 Definitions Fixed by the Library (unnormalised, `ortho = false`, as `scipy.fft`)

- DCT-I `X_k = x_0 + (-1)^k x_(N-1) + 2 sum_(n=1..N-2) x_n cos(pi k n/(N-1))` (`N >= 2`).
- DCT-II `X_k = 2 sum_(n=0..N-1) x_n cos(pi k (2n+1)/(2N))`; `ortho`: multiply by `sqrt(1/(4N))` for `k = 0`, `sqrt(1/(2N))` otherwise, making the matrix orthogonal. DCT-III is the unnormalised inverse of DCT-II up to the factor `2N`.
- DCT-IV `X_k = 2 sum x_n cos(pi (2k+1)(2n+1)/(4N))`, self-inverse up to `2N`.
- DST-II `X_k = 2 sum x_n sin(pi (k+1)(2n+1)/(2N))`.
- MDCT of a `2N`-sample frame: `X_k = sum_(n=0..2N-1) x_n w_n cos[(pi/N)(n + 1/2 + N/2)(k + 1/2)]`, `k = 0..N-1`; time-domain alias cancellation holds when the window satisfies Princen-Bradley `w_n^2 + w_(n+N)^2 = 1` (sine window, KBD window with `alpha = 4`) and frames overlap by `N`.
- Oracle: `dct([1, 2, 3, 4], type = 2, ortho = true) = [5, -2.2304425, 0, -0.15851267]` (`1e-7`); `idct(dct(x)) = x` to `4 eps log2 N`; `fwht` is its own inverse up to `1/N`; `dht(dht(x))/N = x`.
- **JPEG 8x8**: `dct_2d_8x8` is the separable orthonormal DCT-II used by JPEG/HEVC; the `8 x 8` kernel is 16 one-dimensional transforms (about 2x `N log N` after the AAN factorisation of 5 multiplications/8 points).

---

# 7. WAVELETS, TIME-FREQUENCY, SPATIAL/INTEGRAL & `$pipeline` CONVOLUTION (`wavelet_timefreq`, `integral_spatial`, `lti_convolve`)

## 7.1 Wavelet & Bilinear Time-Frequency Analysis (`$std::transforms::wavelet_timefreq`)
- **`DWT` / `IDWT` & `WPT`**: Mallat fast filter-bank pyramid (`1D` and separable `2D` LL/LH/HL/HH) across **Haar**, **Daubechies (`db1`..`db20`)**, **Symlets (`sym2`..`sym12`)**, **Coiflets (`coif1`..`coif5`)**, and **Biorthogonal CDF `5/3` (lossless JPEG2000) & `9/7`**, plus undecimated **Stationary Wavelet Transform (`SWT`)** and full **Wavelet Packet Trees (`WPT`)**.
- **`CWT` & Bilinear TFR**: Continuous Wavelet Scalogram using **`Morlet`**, **`Ricker` (Mexican Hat)**, **`Paul`**, and **`Bump`** wavelets; **Wigner-Ville** & **Choi-Williams** cross-term-suppressed time-frequency distributions.

## 7.2 Analytical & Spatial Integral Transforms (`$std::transforms::integral_spatial`)
- **`Hilbert`**: Exact $90^\circ$ quadrature phase shifter producing the analytic signal $x_a[n] = x[n] + j\hat{x}[n]$, instantaneous envelope $|x_a[n]|$, unwrapped instantaneous phase & frequency $\frac{1}{2\pi}\frac{d\phi}{dt}$.
- **`Radon` / `IRadon`**: CT Sinogram forward projection across angles $\theta \in [0, \pi)$ and **Filtered Back-Projection (`IRadon`)** using `RamLak`, `SheppLogan`, `Cosine`, or `Hamming` ramp filters!
- **`Hough`**: Classic Line $(\rho, \theta)$, Circle, and Generalized Hough accumulators.
- **`Abel` / `IAbel`**, **`Hankel` (Quasi-Discrete Zero/Order-$\nu$ Fourier-Bessel)**, **`Mellin` (Scale-Invariant)**, and **`Cepstrum` (`RealCepstrum`, `ComplexCepstrum` minimum-phase lifter, `MFCC` Mel-Frequency Cepstral Coefficients)**.

## 7.3 Streaming FFT Partitioned Convolution in `$pl` / `$pipeline` (`$std::transforms::lti_convolve`)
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
    $attr: block_size: usize;
    $mtd: "new"(&$arr[float64] impulse_ir, usize block_size) -> Result[OverlapSaveConvolver, TransformError];
    $mtd: "process_block"(&$arr[float64] input_chunk) -> $arr[float64];
}
```

## 7.4 Wavelet Boundary Modes, Output Sizes and `PyWavelets`/`scikit-image` Surface

`WaveletMode { Zero, Constant, Symmetric, Reflect, Periodic, Smooth, Periodization, Antisymmetric, Antireflect }`. Single-level `dwt` of `N` samples with filter length `L`: output length `floor((N + L - 1)/2)` per band (all modes except `Periodization`), `ceil(N/2)` for `Periodization` (the only mode giving an exactly orthogonal, non-expansive transform); `wavedec` to level `J` requires `N >= 2^J` for `Periodization`, and `J <= floor(log2(N/(L-1)))` otherwise (`dwt_max_level`). Perfect reconstruction `max |idwt(dwt(x)) - x| <= 50 eps ||x||` for orthogonal families; Daubechies `dbK` has `K` vanishing moments, support `2K - 1`, filter length `2K`; Symlets are least asymmetric (`symK`, length `2K`); Coiflets `coifK` have `2K` vanishing moments for psi and `2K - 1` for phi (length `6K`); `Biorthogonal 5/3` is integer-liftable (lossless JPEG2000, `RCT`), `9/7` (CDF) is the lossy irreversible path. Haar `[1/sqrt2, 1/sqrt2]` low-pass is the oracle: `dwt([1,2,3,4], haar) = ([2.1213203, 4.9497475], [-0.7071068, -0.7071068])`.

```vetra
$enum: WaveletMode { Zero, Constant, Symmetric, Reflect, Periodic, Smooth, Periodization, Antisymmetric, Antireflect }
$enum: ThresholdMode { Soft, Hard, Garrote, Greater, Less }

$cls: "WaveletEngineEx" {
    # COMPUTE; O(N L) per level; filters cached per (family, order)
    $mtd: "wavelist"($string kind <- "discrete") -> $arr[$string];       # families: haar, db, sym, coif, bior, rbio, dmey | gaus, mexh, morl, cgau, shan, fbsp, cmor | meyer
    $mtd: "dwt_max_level"(usize data_len, usize filter_len) -> u32;
    $mtd: "wavedec"(&$arr[float64] x, $string wavelet, WaveletMode mode, u32 level) -> Result[$list[$arr[float64]], TransformError];
    $mtd: "waverec"(&$list[$arr[float64]] coeffs, $string wavelet, WaveletMode mode) -> Result[$arr[float64], TransformError];
    $mtd: "swt"(&$arr[float64] x, $string wavelet, u32 level) -> Result[$list[($arr[float64], $arr[float64])], TransformError];   # needs N divisible by 2^level
    $mtd: "iswt"(&$list[($arr[float64], $arr[float64])] coeffs, $string wavelet) -> Result[$arr[float64], TransformError];
    $mtd: "wpt"(&$arr[float64] x, $string wavelet, u32 max_level) -> Result[WaveletPacketTree, TransformError];
    $mtd: "threshold"(&$arr[float64] coeffs, float64 value, ThresholdMode mode, float64 substitute <- 0.0) -> $arr[float64];
    $mtd: "universal_threshold"(&$arr[float64] detail_finest, usize n) -> float64;   # sigma sqrt(2 ln n), sigma = MAD/0.6745
    $mtd: "dwt_2d"(&Mat[float64] img, $string wavelet, WaveletMode mode) -> Result[(Mat[float64] ll, Mat[float64] lh, Mat[float64] hl, Mat[float64] hh), TransformError];
    $mtd: "cwt"(&$arr[float64] x, &$arr[float64] scales, $string wavelet, float64 sampling_period <- 1.0) -> Result[($arr[$arr[cmplx-float64]] coefs, $arr[float64] freqs), TransformError];
}
$struct: WaveletPacketTree { u32 max_level; $list[$arr[float64]] nodes; $fn:"best_basis"($string cost <- "shannon") -> $list[$string]; }

$fn:"dwt_2d"(&Mat[float64] img, $string wavelet) -> Result[(Mat[float64] ll, Mat[float64] lh, Mat[float64] hl, Mat[float64] hh), TransformError];
$fn:"hilbert_analytic"(&$arr[float64] x) -> $arr[cmplx-float64];      # x_a = ifft(fft(x) * h), h[0] = h[N/2] = 1, h[1..N/2) = 2, h[N/2+1..) = 0
$fn:"radon"(&Mat[float64] img, &$arr[float64] theta_deg, bool circle <- true) -> Mat[float64];
$fn:"iradon"(&Mat[float64] sinogram, &$arr[float64] theta_deg, $string filter_name <- "ramp", $string interpolation <- "linear") -> Mat[float64];   # ramp | shepp-logan | cosine | hamming | hann | none
$fn:"hough_line"(&Mat[bool] edges, &$arr[float64] theta_rad) -> (Mat[u32] accum, $arr[float64] angles, $arr[float64] dists);
$fn:"hough_circle"(&Mat[bool] edges, &$arr[u32] radii) -> Mat[u32];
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

## 9.1 Module `$export` Table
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

## 9.2 Example 1 — Continuous Fourier Series (Lanczos Gibbs Suppression + Parseval) & Numerical CTFT / ICTFT
```vetra
at $env:$path::$default <- "std.transforms" get .

# Square wave continuous Fourier series on period T = 2.0 with Lanczos Gibbs smoothing
$var: auto lam_4 <- $lambda(float64 t): (t < 1.0) ? 1.0 : -1.0;
$var: FourierSeriesCoeffs fs <- compute_fourier_series(
    lam_4,
    period_T <- 2.0, max_harmonics <- 31
);
$var: float64 smoothed <- fs.synthesize(0.02, GibbsFilter::LanczosSigma);

# Continuous-Time Fourier Transform & Inverse round-trip on Gaussian-modulated chirp
$var: $arr[float64] freqs <- linspace(-50.0, 50.0, 512);
$var: $arr[cmplx-float64] X_w <- ContinuousFourier::ctft_eval(chirp_fn, -5.0, 5.0, &freqs, CtftNorm::AngularNonUnitary);
$var: $arr[cmplx-float64] x_reconstructed <- ContinuousFourier::ictft_eval(interp_X, -50.0, 50.0, &t_grid);
```

## 9.3 Example 2 — Arbitrary-Size Bluestein/Mixed-Radix FFT + Streaming `$pl` Overlap-Save Convolution
```vetra
at $env:$path::$default <- "std.transforms" get .

# Plan works cleanly for non-power-of-2 N = 1500 (auto-selects Mixed-Radix + Bluestein)
$var: FftPlan plan <- FftPlan::create_1d(1500, FftNormMode::Backward, FftAlgorithm::AutoOptimal)?;
plan.forward(&signal_in, &mut spectrum);
plan.inverse(&spectrum, &mut roundtrip_out);

# Real-time streaming FIR room-reverb convolution inside a SIMD $pipeline ($pl)
$var: OverlapSaveConvolver conv <- OverlapSaveConvolver::new(&room_impulse_ir, block_size <- 1024)?;
$var: auto lam_1 <- $lambda($arr[float64] chunk): conv.process_block(&chunk);
$pipeline: ($name <- "dsp_fft_filter_pl"; $threading <- SIME; $pipelining <- parallel) {
    $stage: "convolve" <- lam_1;
}
$var: $arr[float64] wet_audio <- dry_audio_chunk |> dsp_fft_filter_pl;
```

## 9.4 Example 3 — Continuous Laplace $H(s)$ -> Talbot Inverse + Pre-Warped Tustin to Discrete $H(z)$ -> Complex Inv-$Z$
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
$var: auto lam_5 <- $lambda(cmplx-float64 s): H_s.eval(s) / s;
$var: $arr[float64] step_t <- LaplaceSolver::inverse_numeric(
    lam_5,
    &t_grid, InvLaplaceMethod::TalbotContour
);

# 2. Pre-warped Bilinear Tustin transform s -> z at Ts = 0.01s, then check Jury stability + Impulse via Contour Inverse Z!
$var: ZRational H_z <- H_s.to_discrete(Ts <- 0.01, DiscretizeMethod::PrewarpedTustin, prewarp_hz <- 0.159);
assert(H_z.roc.contains_unit_circle() && H_z.jury_is_stable());

$var: $arr[cmplx-float64] h_n_residue <- ZTransformSolver::inverse_rational(&H_z, 0, 127, InvZMethod::PartialFractionRoc);
$var: auto lam_6 <- $lambda(cmplx-float64 z): H_z.eval(z);
$var: $arr[cmplx-float64] h_n_contour <- ZTransformSolver::inverse_contour(
    lam_6, contour_radius_R <- 1.0, 0, 127
);
```

## 9.5 Example 4 — Hilbert Analytic Envelope + 2D Daubechies `DWT` + `Radon` / `IRadon` CT Reconstruction
```vetra
at $env:$path::$default <- "std.transforms" get .

$var: $arr[cmplx-float64] analytic <- hilbert_analytic(&am_fm_sensor);
$var: auto lam_2 <- $lambda(cmplx-float64 v): v.abs();
$var: $arr[float64] inst_envelope <- analytic.map(lam_2);

$var: ($arr[float64] ll, $arr[float64] lh, $arr[float64] hl, $arr[float64] hh) <- dwt_2d(&img_slab, "db4").unwrap();
$var: $arr[float64] sinogram <- radon(&phantom_256x256, &theta_180_deg);
$var: $arr[float64] reconstructed_ct <- iradon(&sinogram, &theta_180_deg, "RamLak");
```

---

# 10. COMPLETE API REFERENCE ADDENDUM — `scipy.fft` PARITY, ERROR MODEL & BENCHMARKS

## 10.1 `TransformError` & `scipy.fft` Functional Parity

```vetra
@error_band("E12400..E12419")
$enum: TransformError : u16 {
    ERR_XFORM_EMPTY_INPUT_SIGNAL        = 12400,   # legacy EmptyInputSignal: N == 0
    ERR_XFORM_NON_FINITE_INPUT          = 12401,   # legacy NonFiniteInput: NaN/Inf in a strict-mode operand
    ERR_XFORM_INVALID_PREWARP_FREQUENCY = 12402,   # legacy InvalidPrewarpFrequency: prewarp_hz >= 1/(2 Ts) (Nyquist)
    ERR_XFORM_ROC_EXCLUDES_UNIT_CIRCLE  = 12403,   # legacy RocExcludesUnitCircle
    ERR_XFORM_CONTRADICTORY_WAVELET     = 12404,   # legacy ContradictoryWaveletFilter: unknown wavelet or signal shorter than filter support (mode != periodization)
    ERR_XFORM_NOLA_VIOLATED             = 12405,   # legacy NolaConstraintViolated: sum of w^2 overlap < 1e-10 somewhere
    ERR_XFORM_INVALID_SIZE              = 12406,   # n < 1, n not representable, NTT length not dividing p-1, dct type outside 1..=4
    ERR_XFORM_DIMENSION_MISMATCH        = 12407,   # axes/shape (s) inconsistent with input rank, in/out buffer length mismatch
    ERR_XFORM_PARAM_OUT_OF_RANGE        = 12408,   # window beta/alpha/nw < 0, Gaussian sigma <= 0, hop > window length
    ERR_XFORM_PLAN_MISMATCH             = 12409,   # plan executed with buffers whose length/norm differ from the plan
    ERR_XFORM_NTT_MODULUS_INVALID       = 12410,   # modulus not prime / no primitive 2^k-th root of unity
    ERR_XFORM_UNSTABLE_SYSTEM           = 12411,   # operation needs a BIBO-stable H(s)/H(z) (initial/final value, impulse via ROC)
    ERR_XFORM_FINAL_VALUE_UNDEFINED     = 12412,   # poles on imaginary axis / unit circle other than a single simple pole at s=0 / z=1
    ERR_XFORM_NUMERICAL_INVERSION_FAILED = 12413,  # Talbot/Stehfest/Weeks/de Hoog did not reach tolerance (data in report; error only when strict)
    ERR_XFORM_WOULD_BLOCK               = 12414,   # synchronous call above blocking_point_budget; use the _async twin
    ERR_XFORM_CANCELLED                 = 12415    # CancelToken fired in an _async twin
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

## 10.2 Edge Cases, Thread-Safety, Memory Ownership & Testing

| Condition / Operation | Behaviour / `TransformError` | Notes |
| :--- | :--- | :--- |
| `fft` / `rfft` with `N == 0` | `Err(TransformError::ERR_XFORM_EMPTY_INPUT_SIGNAL)` | `N == 1` returns `[x[0]]` in `O(1)` |
| `NaN` / `Inf` in strict mode | `Err(TransformError::ERR_XFORM_NON_FINITE_INPUT)` | Propagates `NaN` in unchecked `fft_raw` |
| `next_fast_len(n)` | `O(log n)` 7-smooth search | Avoids `O(N log N)` Bluestein overhead for large prime `N` |
| `istft` with zero-sum window overlap | `Err(TransformError::ERR_XFORM_NOLA_VIOLATED)` | Check NOLA (`Nonzero Overlap Add`) before synthesis |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `TransformError` -> `@error_band("E12400..E12419")` (16 of 20 codes used: `E12400..E12415`; `E12416..E12419` free). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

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

---

# 11. EXECUTION CLASSES AND MIGRATION TABLE

## 11.1 Execution Class per API Group

| API group | Class | Complexity | Memory / tier | Notes |
| :--- | :--- | :---: | :--- | :--- |
| `fft`/`ifft`/`rfft`/`irfft`/`hfft`, `fftn` family, `czt`, `zoom_fft`, `goertzel`, `sliding_dft`, `ntt`/`intt`, `dct`/`dst`/`dctn`, `fht`, `fwht`, `dht`, `hilbert_analytic` | `COMPUTE` (`_async` for `> 2^20` points or GPU) | `O(N log N)` (`goertzel` `O(N)`) | in/out in caller buffers; scratch and twiddles `$tier0_cache`/`$tier2_dram` (`$tier1_vram` for GPU plans) | plan reuse is allocation-free |
| `FftPlan::create_*`, window factory, wavelet filter lookup | `COMPUTE` | `O(N)` twiddles; `Measure` `O(10^2)` trial FFTs | plan owns tables; immutable afterwards | wisdom cache is read-only after fill |
| `compute_fourier_series`, `ctft_eval`, `ictft_eval`, `dtft_eval` | `COMPUTE` (callbacks on caller stack) | `O(M * evals)` | stack/`$tier2_dram` | use `quad_gk` of `$std::advmath::integrate` |
| Laplace/Z solvers, `to_discrete`, `residue*`, `cont2discrete` | `COMPUTE` | `O(n^3)` (matrix exp/Pade), `O(n^2)` PFE | stack | |
| `stft`/`istft`, `dwt`/`swt`/`wpt`/`cwt`, `radon`/`iradon`, `hough_*` | `COMPUTE`; `_async` for big images/long signals | `O(frames N log n_fft)` / `O(N L)` / `O(n_theta N^2)` | `$tier2_dram` | `radon` uses `$bulk` over angles when async |
| `OverlapSaveConvolver::process_block`, `OverlapAddConvolver` | `COMPUTE`, wait-free, allocation-free, deterministic latency | `O(B log B)` per block | partition spectra pre-allocated in `$tier0_cache`/`$tier2_dram` | real-time safe; `$pl` stages are `ASYNC` |
| `$stmac` transform FSM | `ASYNC` actor; state-pointer commit is the single SYNC-GATE CAS | n/a | state arena `$tier0_cache` | |

```vetra
$test: "transforms_oracles" {
    $var: $arr[cmplx-float64] X <- fft(&[1.0+0.0i, 2.0+0.0i, 3.0+0.0i, 4.0+0.0i], None, &default).unwrap();
    assert_close(X[0].re, 10.0, 1e-14, 0.0, "X0"); assert_close(X[1].re, -2.0, 1e-14, 0.0, "X1.re"); assert_close(X[1].im, 2.0, 1e-14, 0.0, "X1.im");
    assert_close(X[2].re, -2.0, 1e-14, 0.0, "X2"); assert_close(X[3].im, -2.0, 1e-14, 0.0, "X3.im");
    $var: $arr[float64] c <- dct(&[1.0, 2.0, 3.0, 4.0], 2u, true).unwrap();
    assert_close(c[0], 5.0, 1e-14, 0.0, "dct0"); assert_close(c[1], -2.2304425, 1e-7, 0.0, "dct1");
    assert_close(c[2], 0.0, 0.0, 1e-14, "dct2"); assert_close(c[3], -0.15851267, 1e-7, 0.0, "dct3");
    # Talbot inverse of 1/(s+1) at t = 1 is e^-1
    $var: auto lam_3 <- $lambda(cmplx-float64 s): 1.0+0.0i / (s + 1.0+0.0i);
    $var: $arr[float64] y <- LaplaceSolver::inverse_numeric(lam_3, &[1.0], InvLaplaceMethod::TalbotContour);
    assert_close(y[0], 0.36787944117144233, 1e-12, 0.0, "talbot");
    # Error cases
    assert_eq(fft(&[], None, &default).unwrap_err(), TransformError::ERR_XFORM_EMPTY_INPUT_SIGNAL);
    assert_eq(dct(&[1.0, 2.0], 5u, true).unwrap_err(), TransformError::ERR_XFORM_INVALID_SIZE);
}

$bench: "fft_1d_1m_pow2"(iterations: 50, warmup: 5) {
    $var: FftPlan plan <- FftPlan::create_1d(1048576u64, FftNormMode::Backward, FftAlgorithm::AutoOptimal).unwrap();
    $var: $arr[cmplx-float64] a <- $arr::filled(1048576u64, 1.0+0.0i);
    $var: $arr[cmplx-float64] out <- $arr::filled(1048576u64, 0.0+0.0i);
    plan.forward(&a, &mut out);     # ~ 5 N log2 N = 105 MFlop
    black_box(&out);
}
```

## 11.2 Migration Table

| Source | Upstream | Vetra |
| :--- | :--- | :--- |
| C (FFTW / KissFFT / pocketfft) | `fftw_plan_dft_1d`, `plan_dft_r2c`, `plan_r2r` (REDFT/RODFT), `FFTW_ESTIMATE/MEASURE/PATIENT`, wisdom | `FftPlan::create_1d/_nd`, `rfft`, `dct`/`dst`, `PlanEffort`, wisdom cache |
| C++ (Eigen FFT, Boost.Math, oneMKL DFTI, cuFFT/rocFFT) | `Eigen::FFT`, `boost::math::fft`, `DftiCreateDescriptor`, `cufftPlan1d` | `FftPlan`, `FftNormMode`, `_async` twins on `$tier1_vram` |
| Java (JTransforms, Commons Math) | `DoubleFFT_1D`, `FastFourierTransformer`, `FastCosineTransformer`, `FastSineTransformer`, `FastHadamardTransformer`, `DftNormalization` | `FftPlan`, `dct`, `dst`, `fwht`; `DftNormalization.STANDARD/UNITARY` = `Backward`/`Ortho` |
| Python (NumPy/SciPy fft) | `numpy.fft.*`, `scipy.fft.*` incl. `dct/dst/dctn`, `fht`, `next_fast_len`, `set_workers` | Section 3.4 and Section 10; `workers` is `FftOptions.workers` |
| Python (SciPy signal) | `stft`, `istft`, `spectrogram`, `czt`, `zoom_fft`, `hilbert`, `get_window`, `freqz`, `residue`, `residuez`, `cont2discrete`, `lti.to_discrete` | `StftConfig`, `czt`, `zoom_fft`, `hilbert_analytic`, `WindowFactory::get_window`, `ZRational::freq_response_dtft`, `residue_s`, `residuez`, `cont2discrete` (spectrogram/Welch: signals doc) |
| Python (PyWavelets, scikit-image) | `pywt.dwt/idwt/wavedec/waverec/swt/iswt/WaveletPacket/cwt/threshold`, `skimage.transform.radon/iradon/hough_line/hough_circle` | `WaveletEngineEx`, `radon`, `iradon`, `hough_*` |
| Python (mpmath) | `invertlaplace(method = talbot / stehfest / dehoog / cohen)`, `fourier`, `fourierval` | `InvLaplaceMethod` incl. `CohenAcceleration`, `compute_fourier_series` |
| Python (SymPy) | `laplace_transform`, `inverse_laplace_transform`, `fourier_transform`, `z_transform` (symbolic) | Not provided symbolically; rational `PFE` closed forms and numerical inversion only |
| Rust | `rustfft`, `realfft`, `ndrustfft`, `dct`, `wavelet` crates | same surface; `FftPlanner` = `FftPlan` + wisdom |
| Not provided | `scipy.fft.set_backend` / pluggable `uarray` backends; FFTW `fftw_import_wisdom_from_filename` text format (wisdom is a Vetra `.vsm`-style cache) | single native backend, GPU via tier placement |

> **PENDING CONVENTION (R2-D5-04)**: `WindowKind` payload variants (`Kaiser(float64)`, `Tukey(float64)`, ...) use tagged-union enum syntax already assumed by the signals member; the conventions' enum section defines only unit variants and `discr` modes. Proposed form kept as is.

> **Cross-file note**: `WindowKind` now carries every variant requested by the signals member (gap R2-D2-01: `Parzen`, `Welch`, `Sine`, `Taylor`, `Exponential`, `BartlettHann`, `GeneralCosine`, `KaiserBesselDerived`). Transform entry points that previously returned `Result[.., str]` now return `TransformError`.

```vetra
$export: {
    WindowSymmetry, WindowFactory, StftConfig, PlanEffort, FftOptions, NttModulus, WaveletMode, ThresholdMode,
    WaveletEngineEx, WaveletPacketTree, ntt_convolve_exact, residue_s, residuez, cont2discrete, czt, czt_points,
    zoom_fft, fht, ifht, fhtoffset, dst, idst, dctn, dstn, fftn, ifftn, rfftn, irfftn, hfftn, ihfftn,
    prev_fast_len, dwt_2d, hough_line, hough_circle, TransformError
};
```

---

# 12. VERIFIED KERNEL IDENTITIES: SIMD COMPLEX BUTTERFLY, INVERSE VIA CONJUGATION, DCT-II VIA FFT, LIFTING

This section records identities that were **executed or exactly evaluated** while checking a saved chat on CPU/GPU transform kernels. It adds oracles and corrections; it changes no signature of sections 1 to 11. Method tags: **RUN** (executed on the AVX-512 development host, Intel Xeon Gold 6230R), **EXACT** (Python double or `Fraction` arithmetic), **ASM** (assembled for the stated target, not executed), **DOC** (architecture manual or standard text, not re-checked here: **UNVERIFIED**).

## 12.1 Radix-2 butterfly on interleaved complex `f32` (AVX-512)

With `Even`, `Odd` interleaved `[re0, im0, re1, im1, ...]` and the twiddle supplied as two duplicated vectors `Wr = [wr0, wr0, wr1, wr1, ...]`, `Wi = [wi0, wi0, ...]`:

1. `vpermilps t, Odd, 0xB1` swaps every adjacent pair, so `t = [im0, re0, im1, re1, ...]`;
2. `vmulps t, t, Wi`;
3. `vfmaddsub213ps Odd, Wr, t` computes `Wr * Odd - t` on the **even** lanes and `Wr * Odd + t` on the **odd** lanes, which is `T = Odd * (wr + i wi)`: real `re*wr - im*wi`, imaginary `im*wr + re*wi`;
4. `Top = Even + T`, `Bottom = Even - T` (`vaddps`, `vsubps`).

Replacing step 3 by `vfmsubadd213ps` (add on even lanes, subtract on odd lanes) yields `T = Odd * conj(W)`: the butterfly of the inverse transform with the **same** supplied `W`. **RUN**: `100 000` random butterflies in both modes against double-precision complex arithmetic: worst absolute difference `2.4e-7` (float32 rounding of values in `[-1, 1]`). The duplicated twiddle vectors come from `vmovsldup` (duplicate even-indexed floats) and `vmovshdup` (odd-indexed). The AArch64 counterpart is `fcmla` (two instructions, rotations `#0` and `#90`) plus `fcadd` (FEAT_FCMA): **ASM** (assembled with `-march=armv8.3-a`, not run); RISC-V `V` has no complex instruction. The source's claim "one single clock cycle" is a throughput/latency statement of one microarchitecture: **UNVERIFIED**; the kernel has two dependent multiply stages.

Inverse by conjugation (**EXACT**, `N = 16`): `ifft(X) = conj(fft(conj(X))) / N` to `0.0` difference, so a library needs one butterfly kernel and a sign choice (`fmaddsub` vs `fmsubadd`, or conjugated twiddles) plus one `1/N` scaling pass; the scaling constant for `N = 1024` is `0.0009765625` (`0x3A800000`).

## 12.2 DCT-II through a complex FFT, and `rfft` packing

**EXACT** (`N = 16`, double): the unnormalised `X[k] = sum_n x[n] cos(pi (n + 1/2) k / N)` equals `Re( exp(-i pi k / (2N)) * FFT_N(v)[k] )` with `v = [x0, x2, x4, ..., x_(N-1) ... x5, x3, x1]` (even-indexed samples ascending, then odd-indexed samples descending), maximum difference `1.8e-14`. This is the reorder-then-`N`-point-FFT form; the half-length form that packs the real signal into `N/2` complex values is used for `rfft` (conjugate-symmetric unpacking in the final pass). The source's "run an `N`-point RFFT" wording for DCT-II is the complex `N`-point transform of the real reordered sequence.

## 12.3 Lifting wavelets: the CDF 5/3 (LeGall) predict and update steps

Forward (float form, **EXACT** check): split `e[m] = s[2m]`, `o[m] = s[2m+1]`; predict `d[m] = o[m] - 0.5 * (e[m] + e[m+1])`; update `a[m] = e[m] + 0.25 * (d[m-1] + d[m])`. The inverse runs the same steps in reverse order with negated signs: `e[m] = a[m] - 0.25 * (d[m-1] + d[m])`, `o[m] = d[m] + 0.5 * (e[m] + e[m+1])`. Result: reconstruction error `1.1e-16` in double, but the arrays are **not bit-identical** (`e == e2` is false for random doubles). The source's phrase "guaranteeing bit-exact invertibility" holds only for the **integer** reversible form (JPEG 2000: `d = o - floor((e[m] + e[m+1]) / 2)`, `a = e + floor((d[m-1] + d[m] + 2) / 4)`) (**EXACT**: `2000` random integer signals, edge samples replicated, reconstruct bit for bit) or for floating-point steps that are recomputed from identical operands in identical order (the same inputs to each rounding): a float lifting round trip is reproducible bit for bit **on one platform with one operation order**, and equal to the input only within rounding. Haar is a different lifting pair (`d = o - e`, `a = e + d / 2`), not the 5/3 constants `-0.5` and `0.25`. Boundary samples (`e[m+1]` at the last index, `d[-1]` at the first) follow the `Reflect` (whole-sample symmetric) extension of 7.4; the kernels in the chat leave them undefined (the NEON listing reads 32 bytes beyond the block and uses an uninitialised `v9` for `d[-1]`).

The instruction names used by the listing are valid on AArch64: `ld2 {v0.4s, v1.4s}` (de-interleave even/odd), `ext v.16b, a, b, #4` (shift by one float), `fmla`, `fadd`: **ASM** (assembled). The NVIDIA listing's `shfl.sync.down/up` neighbour exchange is the documented warp-shuffle form: **DOC**, UNVERIFIED (no NVIDIA toolchain on the host).

## 12.4 CWT through the convolution theorem

`W(a, b) = IFFT( X[omega] * conj(Psi(a omega)) )` per scale, with one forward real FFT of the signal and one batched inverse FFT: the identity is the circular-convolution theorem and is exact only for the periodic extension of the signal (wrap-around at the borders); pad to avoid the cone-of-influence artefacts, as the boundary modes of 7.4 do for the DWT. The analytic Morlet spectrum is evaluated on the fly per scale; its normalisation `pi^(-1/4)` and the admissibility correction term at small `omega0` are not verified here (**UNVERIFIED**).

## 12.5 Bailey four-step factorisation, `rfft` unpacking and the SIMD butterfly, executed

Three further identities of the chat's FFT chapter were executed (C, double precision, direct `O(N^2)` DFT in `long double` as the reference; AVX2 intrinsics `_mm256_fmaddsub_ps` / `_mm256_fmsubadd_ps` for the butterfly): **RUN**.

| Identity | Statement checked | Result |
| :--- | :--- | :--- |
| Four-step (Bailey) `N = N1 N2` | with `n = n1 + N1 n2`, `k = N2 k1 + k2`: (1) a length-`N2` DFT over `n2` for every `n1`, (2) multiply by the twiddle `exp(-2 pi i n1 k2 / N)`, (3) a length-`N1` DFT over `n1` for every `k2`; the output index is `k2 + N2 k1`, i.e. the result comes out transposed and needs one transpose or an index remap | `N = 1024 = 32 * 32`: max `abs(error)` `2.0e-14` against the direct DFT (random complex input in the unit square) |
| `rfft` packing | `z[n] = x[2n] + i x[2n+1]`, `Z = FFT_{N/2}(z)`, `X[k] = (Z[k] + conj Z[N/2-k])/2 + exp(-2 pi i k/N) (Z[k] - conj Z[N/2-k])/(2i)` for `k = 0 .. N/2` (indices of `Z` modulo `N/2`) | `N = 1024`: max `abs(error)` `1.0e-14`; `X[N - k] = conj X[k]` supplies the rest |
| Butterfly multiply (12.1) | `Odd * W` by `vpermilps` + `vmulps` + `vfmaddsub213ps`, and `Odd * conj(W)` by `vfmsubadd213ps` | `100 000` random float butterflies in `[-1, 1]`: max `abs(error)` `1.33e-7` / `1.37e-7` |

The SASS names (`BREV`, `LDS.U.64`, `MUFU.SIN`/`MUFU.COS`, `SHFL.*`) are vendor documentation: **DOC**, UNVERIFIED. Two defects of the chat's shared-memory FFT listing are visible without running it: the stage loop uses `%f_angle`, `%r_pair_top`, `%r_pair_bot` and `%r_group` without ever computing them from the thread index and the stride (the butterfly pairing, the part that defines the algorithm, is absent), and the twiddles come from `sin.approx.f32` / `cos.approx.f32`, whose documented maximum absolute error (about `2^-20.9` for `sin`, `cos` on a restricted range, **DOC**) is far above the `2^-24` that a binary32 FFT of `2^10` points can reach with exactly rounded table twiddles (precompute the twiddles in `float128` and round once, as the plan of 3.4 does).

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advmath-catalog-index.md`](std-advmath-catalog-index.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `fourier_rule`, `inv_fourier_rule` | f, convention | pair + ROC | `NoPair` | numeric quadrature / FFT | [fourier](../../adv-math-calc/transforms/fourier/fourier-transforms.md), [inv](../../adv-math-calc/transforms/inv-fourier/inv-fourier-transforms.md) |
| `laplace_rule`, `inv_laplace_rule` | f, s | pair + ROC | `NoPair` | numeric inverse (Talbot) | [laplace](../../adv-math-calc/transforms/laplacian/laplace-transforms.md), [inv](../../adv-math-calc/transforms/inv-laplacian/inv-laplace-transforms.md) |
| `z_rule`, `inv_z_rule` | seq, z | pair + ROC | `NoPair` | series/residue inverse | [z](../../adv-math-calc/transforms/z-tranform/z-transforms.md), [inv](../../adv-math-calc/transforms/inv-z-transform/inv-z-transforms.md) |
| `hankel_rule`, `mellin_rule` | f, order | pair | `NoPair` | `fht`/quadrature | [hankel](../../adv-math-calc/transforms/hankel-transform/hankel-transforms.md), [mellin](../../adv-math-calc/transforms/mellin-transform/mellin-transforms.md) |
| DFT/FFT/NUFFT/DCT/STFT rules | see discrete | - | - | - | [discrete](../../adv-math-calc/discrete/transformations/) ; extras in [discrete-transforms](std-advmath-discrete-transforms-library.md) |
