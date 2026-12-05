# STANDARD SIGNALS, SYSTEMS, FILTERS, STATE-SPACE & MIXED-SIGNAL LIBRARY ($std::signals)

- **NOTE**: This specification defines the complete **Standard Signals, Systems, Filters, Sampling, Convolutions, State-Space, Non-Linear Localization, Mixed-Signal Converters & Spectral Analysis Library** (`$std::signals`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.signals" get .` or `$import: $std::signals;`).
- **NOTE**: `$std::signals` builds directly upon [`$std::transforms`](std-transforms-library.md) (`FFT`/`IFFT`/`STFT`/`CZT`/Laplace/$Z$), [`$std::math`](std-math-library.md) (BLAS/eigen/SVD), [`$std::linalg`](std-matrix-tensor-library.md) (`pinv`/SVD/tensors/polynomials), the [`$std::advmath`](std-advanced-math-library.md) package (`AutoDiff`, `diff_eq`, `roots`/`optimize`, `series_expansions`), the [`$std::science`](../science/std-physics-library.md) package (`machines`/`powersystems` `dq0`, `electrodynamics`, `optics`, `quantum`), and [`state-machines.md`](../../conventions/state-machines.md) (`$stmac` continuous linear & non-linear dynamic systems) to provide exhaustive end-to-end primitives: **Core Continuous/Discrete Signals**, **20+ Spectral Windows & Order Estimators**, **Arbitrary-Order IIR Filters (`Butterworth`, `Chebyshev I/II`, `Elliptic`, `Bessel–Thomson`, `Linkwitz–Riley`, `LP`/`HP`/`BP`/`BS`/`AllPass`/`Notch`/`EQ`/`SOS`/`SVF`)**, **Linear-Phase FIR (`Types I–IV`, `Windowed-Sinc`, `Parks–McClellan Remez`, `CIC`, `Savitzky–Golay`, `Median`)**, **Signal Sampling & Nyquist/Bandpass Theory & Multirate Resampling**, **All Convolution Topologies (`Continuous`, `Linear`, `Circular`, `$pl` `OLS`/`OLA`/`UPOLS`/`NUPOLS`, `Correlation`/`GCC-PHAT`, `Wiener`/`Richardson–Lucy`, `2D`, `Volterra`)**, **Linear State-Space (`CCF`/`OCF`/`Modal`/`Balanced`, `Padé` Discretization, `LQR`/`ARE`)**, **Non-Linear State-Space & Localization/Linearization Methods (`Taylor Jacobian Trim`, `Gain-Scheduled LPV Mesh`, `Lie-Derivative Feedback Linearization`, `EKF`/`UKF`, `Describing Functions`)**, **ADCs & DACs (`SAR`/`Sigma–Delta`/`Pipeline`/`Flash`, `INL`/`DNL`, `Dither`, `Jitter`, `ZOH` Sinc Droop, `ENOB`/`SINAD`/`SFDR`, `$std::bus` DMA)**, **Frequency Spectrum & System Analyzers (`Welch`, `Multitaper`, `Burg`, `THD`, `Bode`/`Nyquist`)**, and **Adaptive Filters (`LMS`/`NLMS`/`RLS`/`Kalman`)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form; no dunder identifiers appear in user-facing examples.
- **NOTE (execution model)**: every DSP kernel (design, filtering, convolution, transform, state-space, analysis, converter *model*) is pure-local `COMPUTE`: no I/O, no scheduling point, no SYNC-GATE. The only `ASYNC` entry points are (a) the hardware-facing DMA bindings `AdcModel::bind_bus_dma_capture` / `DacModel::bind_bus_dma_playback` (they talk to `$std::bus` and complete via `$intr`), (b) `PartitionedConvolverPl::bind_pipeline` and the `$pl` streaming runners (they run as `$pl` stages that yield to the `$tc` at block boundaries), and (c) the `*_async` twins of long batch jobs (`psd_async`, `spectrogram_async`, `remez_async`, `convolve_1d_async` for outputs above 2^26 samples) which return `$handle[Result[T, SignalsError]]`. The library never takes a SYNC-GATE; real-time kernels (`step_sample`, `process_sample`, `nlms_step`) perform no allocation and take no locks.
- **NOTE (dependencies owned elsewhere)**: `WindowKind` (with payload variants `Kaiser(beta)`, `Tukey(alpha)`, `Gaussian(sigma)`, `DolphChebyshev(atten_db)`, `DpssSlepian(nw)`) is declared in [`std-transforms-library.md`](std-transforms-library.md) Section 2 and imported here; `Parzen`, `Welch`, `Sine`, `Taylor`, `Exponential`, `BartlettHann`, `GeneralCosine`, `KaiserBesselDerived` appear in the window table below and require the matching variants in that enum (see gap `R2-D2-01`).
> **PENDING CONVENTION (R2-D2-01)**: `WindowKind` in the transforms doc lacks Parzen/Welch/Sine/Taylor/Exponential/BartlettHann/GeneralCosine/KaiserBesselDerived; this doc uses them as proposed variants.
- `$std::bus` is documented in [`../systems/std-bus-library.md`](../systems/std-bus-library.md).
- **NOTE (numerics)**: coefficients are `float64`; `float32` and Q15/Q31 fixed-point variants of the real-time kernels are specified in Section 10A.7. Filter coefficient arrays are *descending* in `TransferFunctionFilter` (as `scipy.signal.lfilter`) and `[b0 b1 b2 | a1 a2]` normalised in `BiquadSection`.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of Contents

1. Architecture, `$default` Registration & Core Signals
2. Spectral Windows & Filter Order Estimation
3. Arbitrary-Order Analog & Digital IIR Filters
4. Linear-Phase FIR, Multirate & Non-Linear Filters
5. Signal Sampling, Nyquist Theory & Multirate Resampling
6. Convolutions, Correlation & Deconvolution
7. Linear State-Space, Canonical Forms & Control
8. Non-Linear State-Space, Localization / Linearization & State Machines
9. ADCs, DACs & Mixed-Signal Conversion
10. Frequency Spectrum, PSD & System Response Analyzers
10A. Additional Signal-Processing Algorithms (new): LTI simulation, `lfilter`/`sosfilt` with state, analytic signal, peaks, wavelets, waveforms, LPC/cepstrum, parametric spectra, PLL/NCO/AGC, fixed-point
11. Pipeline State Machine (`$stmac`), `$export` & End-to-End Worked Examples
12. Error Model, Execution Classes, Edge Cases, Real-Time Ownership & Benchmark Guidance
13. Upstream Parity Table and Migration (C/C++/Java/Python/Rust -> Vetra)

---

# 1. ARCHITECTURE, `$default` REGISTRATION & CORE SIGNALS (`$std::signals::core`)

```text
+----------------------------------------------------------------------------------------------------------+
|  $std::signals Architecture ($default Scope -> SIMD AVX-512/SVE2, $vmem.$tier0_cache, $pl & $std::bus)    |
|                                                                                                          |
|  [Analog / ADC DMA] ──> Sampling & Nyquist Checker ──> Windows / FIR (Remez) / IIR (Any-Order SOS, SVF)  |
|  [Non-Linear $stmac] ─> Equilibrium Trim & Localization Mesh (Taylor / Lie / LPV / EKF / UKF / DF)       |
|  [Linear State-Space] ─> Canonical Transforms (CCF/OCF/Modal/Balred) ──> Padé Discretize ──> LQR / Pole  |
|  [Convolve / Spectrum] ─> Linear/Circular/OLS/OLA/UPOLS/NUPOLS/Volterra ─> Welch/Burg/THD/Bode ─> [DAC]  |
+----------------------------------------------------------------------------------------------------------+
```

## 1.1 Sub-Namespace Layout Inside `$std::signals`
| Sub-Namespace | Primary Capabilities | Hardware / Memory Affinity |
| :--- | :--- | :--- |
| **`$std::signals::core`** | `ContinuousSignal`, `DiscreteSignal`, deterministic/noise generators, Linearity/Time-Invariance/Causality/BIBO checkers | `$tier0_cache` / FPU |
| **`$std::signals::windows`** | 20+ tapered spectral windows, `CoherentGain`, `ENBW`, `ScallopingLoss`, Kaiser/Bellanger/Hermann filter order estimators | `$tier0_cache` / SIMD |
| **`$std::signals::filters_iir`** | Arbitrary-order $N$ `Butterworth`, `Chebyshev1`/`2`, `Elliptic`, `BesselThomson`, `LinkwitzRiley`, `LP`/`HP`/`BP`/`BS`/`AllPass`/`Notch`/`EQ`, `SOS`, `SVF`, `filtfilt` | `$tier0_cache` / FPU |
| **`$std::signals::filters_fir`** | Linear-phase Types I–IV, `Windowed-Sinc`, `ParksMcClellan`/`Remez`, `firls`, `HalfBand`, `CIC`, `SavitzkyGolay`, `Median`, `Morphological` | `$tier0_cache` / SIMD |
| **`$std::signals::sampling`** | Nyquist rate/frequency, Bandpass sub-sampling zones, Alias folding, `Sinc`/`ZOH`/`FOH`/`Spline` recon, $L/M$ Polyphase, `Farrow`, `Lomb–Scargle` | `$tier0_cache` / SIMD |
| **`$std::signals::convolve`** | Continuous, Linear (`Full`/`Same`/`Valid`), Circular, `$pl` `OLS`/`OLA`/`UPOLS`/`NUPOLS`, Correlation/`GCC-PHAT`, `Wiener`/`RL` Deconv, 2D, `Volterra` | `$pl` / `$worker_pool` |
| **`$std::signals::statespace`** | MIMO `LinearStateSpace`, `Padé` discretization, `tf2ss`/`ss2tf`/`zpk2ss`, `CCF`/`OCF`/`Modal`/`Balred`, Gramians, Lyapunov, `Ackermann`, `LQR`/`ARE`/`DARE` | `$tier0_cache` / BLAS |
| **`$std::signals::linearize`** | `NonlinearStateSpace`, Newton/LM Trim, **Taylor Jacobian**, **LPV Gain-Scheduled Mesh**, **Lie Feedback Linearization**, `EKF`/`UKF`, **Describing Functions**, `$stmac` | `$tier0_cache` / `$stmac` |
| **`$std::signals::converters`** | `AdcModel` (`SAR`/`SigmaDelta`/`Pipeline`/`Flash`), `DacModel` (`R2R`/`Current`/`PWM`), `INL`/`DNL`, TPDF Dither, Jitter, `ZOH` Sinc Pre-emphasis, `ENOB`/`SFDR`, `$std::bus` DMA | `$std::bus` / DMA Rings |
| **`$std::signals::spectrum`** | `freqz`/`freqs`, `Periodogram`/`Welch`/`Bartlett`/`Multitaper`/`Burg`/`MUSIC`, Coherence, Spectrogram, `THD`/`THD+N`/`IP3`, **Bode/Nyquist/Nichols** Margins | `$tier0_cache` / `$tier1_vram` |
| **`$std::signals::adaptive`** | `LMS`, `NLMS`, `RLS`, `KalmanFilter`, `ExtendedKalmanFilter`, `UnscentedKalmanFilter` online tracking & identification | `$tier0_cache` / FPU |

## 1.2 Default Scope Registration & Core Signal Containers
```vetra
at $env:$path::$default <- "std.signals" get .
at $env:$path::$default <- "std.signals.filters_iir" get { "IirDesigner", "SosCascade", "StateVariableFilter" }
at $env:$path::$default <- "std.signals.statespace" get { "LinearStateSpace", "CanonicalForm" }
at $env:$path::$default <- "std.signals.linearize" get { "NonlinearStateSpace", "GainScheduledMesh" }
at $env:$path::$default <- "std.signals.converters" get { "AdcModel", "DacModel", "AdcMetrics" }

$enum: SignalDomain    { ContinuousTime, DiscreteTime, ContinuousFreq, DiscreteFreq }
$enum: PaddingMode     { Zero, ReflectSymmetric, ReflectOdd, ReflectWhole, ReplicateEdge, CircularWrap, GustafssonOdd }
$enum: ComplexMode     { RealOnly, AnalyticComplex, QuadratureIQ }

$struct: ContinuousSignal {
    Fn[cmplx-float64(float64)] eval_fn;
    float64 t_support_min;                  # -f64::INFINITY if unbounded
    float64 t_support_max;
    bool is_causal;                         # x(t) == 0 for t < 0
    bool is_periodic;
    float64 period_T;
}

$struct: DiscreteSignal[T <- float64] {
    $arr[T] samples;
    float64 sample_rate_hz;                 # fs = 1 / Ts
    i64 n_start;                            # Sample index of samples[0] (supports non-causal n < 0)
    $string channel_label;
    $mtd:"duration_sec"() -> float64 { $ret ($cslf.samples.len() as float64) / $cslf.sample_rate_hz; }
    $mtd:"energy"() -> float64;    # E = sum |x[n]|^2
    $mtd:"rms"() -> float64;       # sqrt(1/N sum |x[n]|^2)
    $mtd:"peak_dbfs"() -> float64; # 20 * log10(max |x[n]| / full_scale)
}

$struct: SystemPropertyReport {
    bool is_linear;                         # Superposition: additivity + homogeneity
    bool is_time_invariant;                 # Shift invariance within tol
    bool is_causal;                         # Zero response before excitation
    bool is_memoryless;                     # y[n] depends only on x[n]
    bool is_bibo_stable;                    # Absolute summable impulse sum |h[n]| < inf / Re(poles) < 0
    bool is_invertible;                     # Distinct inputs map to distinct outputs
    float64 nonlinearity_residual;
}

$cls: "SignalGen" {
    $mtd: "unit_impulse"(u64 length, i64 delay_k <- 0, float64 fs <- 1.0) -> DiscreteSignal[float64];
    $mtd: "unit_step"(u64 length, i64 step_k <- 0, float64 fs <- 1.0) -> DiscreteSignal[float64];
    $mtd: "unit_ramp"(u64 length, i64 start_k <- 0, float64 slope <- 1.0, float64 fs <- 1.0) -> DiscreteSignal[float64];
    $mtd: "chirp_linear"(float64 f0_hz, float64 f1_hz, float64 duration_sec, float64 fs, float64 phi0 <- 0.0) -> DiscreteSignal[float64];
    $mtd: "chirp_logarithmic"(float64 f0_hz, float64 f1_hz, float64 duration_sec, float64 fs) -> DiscreteSignal[float64];
    $mtd: "prbs_mls"(u8 lfsr_order_n, u32 seed <- 1, float64 fs <- 1.0) -> DiscreteSignal[float64];
    $mtd: "multisine_low_crest"(&$arr[float64] freqs_hz, float64 duration_sec, float64 fs) -> DiscreteSignal[float64];
    $mtd: "colored_noise"(float64 alpha_exponent, u64 length, float64 fs, u64 seed <- 0) -> DiscreteSignal[float64]; # alpha=0 white, 1 pink, 2 brown
    $mtd: "verify_system_properties"(Fn[DiscreteSignal[float64](&DiscreteSignal[float64])] sys, float64 tol <- 1e-6) -> SystemPropertyReport;
}
```

---

# 2. SPECTRAL WINDOWS & FILTER ORDER ESTIMATION (`$std::signals::windows`)

- Supports both `Symmetric` (filter design: even end-symmetry) and `Periodic` (DFT/FFT spectral analysis: avoids duplicated endpoint sample at $N$) forms, with unified **Amplitude** ($\sum w[n]/N = 1$) or **Energy** ($\sqrt{\sum w[n]^2/N} = 1$) normalization.

| `WindowKind` | Main-Lobe Width ($-3\text{ dB}$ bins) | Peak Side-Lobe ($\text{dB}$) | Roll-Off ($\text{dB/oct}$) | Primary Use Case |
| :--- | :---: | :---: | :---: | :--- |
| **`Rectangular`** | $0.89$ | $-13.3$ | $-6$ | Transients shorter than frame, coherent integer-cycle tones |
| **`Bartlett` / `Triangular`** | $1.28$ | $-26.5$ | $-12$ | Lag windows, triangular correlation tapers |
| **`Hann`** | $1.44$ | $-31.5$ | $-18$ | General-purpose spectral PSD, STFT overlap-add (COLAs at 50%/75%) |
| **`Hamming`** | $1.30$ | $-42.7$ | $-6$ | Narrowband speech/LPC framing, cancels first sidelobe |
| **`Blackman`** | $1.68$ | $-58.1$ | $-18$ | Clean harmonic/audio measurements |
| **`ExactBlackman`** | $1.62$ | $-68.2$ | $-6$ | Nulls 3rd/4th sidelobes explicitly |
| **`BlackmanHarris` (4-term)** | $1.90$ | $-92.0$ | $-6$ | ADC/DAC SFDR & THD dynamic range measurements |
| **`Nuttall` (4-term continuous)** | $2.02$ | $-93.3$ | $-18$ | Ultra-low leakage high-dynamic-range spectrum analysis |
| **`FlatTop` (ISO/5-term)** | $3.72$ | $-93.0$ | $-6$ | Sub-$0.01\text{ dB}$ amplitude calibration of unaligned tones |
| **`Cosine` / `Sine`** | $1.20$ | $-23.0$ | $-12$ | MDCT / Princen–Bradley TDAC lossless synthesis/analysis |
| **`Tukey(alpha)`** | Variable | Variable | $-18$ | Cosine-tapered burst isolation ($\alpha=0$ rect, $\alpha=1$ Hann) |
| **`Kaiser(beta)`** | Param ($\beta$) | Param ($\le -120$) | Param | Flexible FIR windowed-sinc & adjustable mainlobe/sidelobe tradeoff |
| **`Gaussian(sigma)`** | Param ($\sigma$) | Param | $\infty$ | Optimal time-frequency uncertainty product (Gabor/Morlet) |
| **`DolphChebyshev(atten_db)`**| Optimal min width | Exact equal-ripple | $0$ | Equiripple minimum main-lobe width for given sidelobe floor |
| **`DpssSlepian(nw)`** | Optimal energy conc. | Param | — | Thomson multitaper spectral estimation |
| **`Bohman` / `Parzen` / `Lanczos` / `Welch` / `Poisson`** | $1.39$–$1.82$ | $-21$ to $-53$ | $-12$ to $-24$ | Kernel density estimation, continuous resampling & damping |

```vetra
$enum: WindowSymmetry { Symmetric, Periodic }
$enum: WindowNorm     { RawUnityPeak, AmplitudeUnityMean, EnergyUnityRms }

$struct: WindowMetrics {
    float64 coherent_gain;                  # (1/N) sum w[n]
    float64 enbw_bins;                      # N * sum(w[n]^2) / (sum w[n])^2 (Equivalent Noise Bandwidth)
    float64 scalloping_loss_db;             # Worst-case half-bin amplitude droop
    float64 peak_sidelobe_db;
    float64 mainlobe_3db_bins;
    bool satisfies_cola_50pct;              # Constant Overlap-Add check
    bool satisfies_cola_75pct;
}

$cls: "WindowSuite" {
    $mtd: "generate"(WindowKind kind, u32 length, WindowSymmetry sym <- WindowSymmetry::Periodic, WindowNorm norm <- WindowNorm::RawUnityPeak) -> $arr[float64];
    $mtd: "kaiser"(u32 length, float64 beta, WindowSymmetry sym <- WindowSymmetry::Symmetric) -> $arr[float64];
    $mtd: "dolph_chebyshev"(u32 length, float64 atten_db) -> $arr[float64];
    $mtd: "dpss_tapers"(u32 length, float64 time_half_bw_nw, u32 num_tapers_k) -> ($arr[float64] tapers_2d, $arr[float64] eigenvalues);
    $mtd: "analyze"(&$arr[float64] window) -> WindowMetrics;
    $mtd: "kaiser_order"(float64 passband_ripple_db, float64 stopband_atten_db, float64 transition_hz, float64 fs) -> (u32 num_taps, float64 beta);
    $mtd: "bellanger_fir_order"(float64 delta_p, float64 delta_s, float64 transition_hz, float64 fs) -> u32;
    $mtd: "get_window"(WindowKind kind, u32 length, bool fftbins <- true) -> $arr[float64];   # scipy get_window: fftbins true == Periodic
    $mtd: "general_cosine"(u32 length, &$arr[float64] coeffs_a, WindowSymmetry sym <- WindowSymmetry::Symmetric) -> $arr[float64];
    $mtd: "kaiser_bessel_derived"(u32 length_even, float64 beta, WindowSymmetry sym <- WindowSymmetry::Symmetric) -> Result[$arr[float64], SignalsError];   # AAC/Vorbis-style KBD, Princen-Bradley compliant
    $mtd: "taylor"(u32 length, u32 nbar <- 4, float64 sll_db <- 30.0, bool norm <- true) -> $arr[float64];
    $mtd: "check_cola"(&$arr[float64] window, u32 hop) -> Result[bool, SignalsError];       # constant overlap-add (sum), tol 1e-10
    $mtd: "check_nola"(&$arr[float64] window, u32 hop) -> Result[bool, SignalsError];       # nonzero overlap-add (squared window sum), for STFT/ISTFT
    $mtd: "kaiser_atten"(u32 num_taps, float64 transition_norm) -> float64;                    # inverse of kaiser_order: attenuation in dB
    $mtd: "kaiser_beta"(float64 atten_db) -> float64;
}
```

## 2.1 Window formulas, design equations and invariants

| Item | Formula |
| :--- | :--- |
| Generalised cosine window | $w[n]=\sum_{k=0}^{K-1}(-1)^ka_k\cos\frac{2\pi kn}{N}$, symmetric form uses denominator $N-1$, periodic uses $N$ |
| Hann | $a=(0.5,0.5)$; Hamming $a=(0.54,0.46)$ (exact optimum $25/46$, $21/46$ is available as `Hamming{exact:true}`); Blackman $a=(0.42,0.5,0.08)$; ExactBlackman $a=(7938/18608,9240/18608,1430/18608)$ |
| BlackmanHarris 4-term | $a=(0.35875,0.48829,0.14128,0.01168)$; Nuttall 4-term $a=(0.3635819,0.4891775,0.1365995,0.0106411)$ |
| FlatTop (ISO 18431-1 style 5-term) | $a=(0.21557895,0.41663158,0.277263158,0.083578947,0.006947368)$ |
| Kaiser | $w[n]=I_0\bigl(\beta\sqrt{1-(2n/(N-1)-1)^2}\bigr)/I_0(\beta)$; $\beta=0.1102(A-8.7)$ for $A>50$, $0.5842(A-21)^{0.4}+0.07886(A-21)$ for $21\le A\le50$, $0$ for $A<21$; taps $N\approx\frac{A-7.95}{14.36\,\Delta f}+1$ ($\Delta f=\Delta\omega/2\pi$ normalised transition width) |
| Gaussian | $w[n]=\exp(-\tfrac12((n-(N-1)/2)/(\sigma(N-1)/2))^2)$ |
| Dolph–Chebyshev | $w$ = inverse DFT of $T_{N-1}(x_0\cos(\pi k/N))$, $x_0=\cosh(\operatorname{arccosh}(10^{A/20})/(N-1))$ |
| Tukey($\alpha$) | flat top with cosine tapers over the fraction $\alpha/2$ at each side |
| DPSS | eigenvectors of the prolate matrix $\sin(2\pi W(m-n))/\pi(m-n)$ (tridiagonal commuting form, $O(N)$ per taper); $K\le 2NW-1$ well-concentrated tapers |
| ENBW | $\text{ENBW}=N\sum w^2/(\sum w)^2$ bins: rect 1.0, Hann 1.5, Hamming 1.363, Blackman 1.727, BlackmanHarris 2.004, FlatTop 3.770, Kaiser($\beta$=8.6) about 1.8 |
| COLA | periodic Hann and periodic Hamming are exactly COLA (sum) at hop $N/2$, $N/4$, ... (the cosine terms cancel when summed over $M\ge2$ equispaced shifts; constant sums 1.0 and 1.08 respectively); the symmetric forms are not exactly COLA; rect is COLA at any hop dividing $N$; Blackman needs hop $\le N/3$ |

Periodic vs symmetric: spectrum analysis (`psd`, `spectrogram`, STFT) defaults to *periodic* windows; FIR design defaults to *symmetric* (the default argument values above match this). `get_window(kind, N, fftbins <- true)` follows SciPy.

---

# 3. ARBITRARY-ORDER ANALOG & DIGITAL IIR FILTERS (`$std::signals::filters_iir`)

- Synthesizes **any integer order $N \ge 1$** ($N=1, 2, 4, 8, 12, 24, \dots$) safely without polynomial coefficient explosion by factoring analog prototypes in Zero-Pole-Gain (`ZPK`), performing exact $s$-plane spectral transformations (`LP->LP`, `LP->HP`, `LP->BP`, `LP->BS`), discretizing via Bilinear/Tustin (with automatic critical-frequency prewarping) or Impulse Invariance, and pairing complex-conjugate poles/zeros into cascaded **Second-Order Sections (`SOS` biquads)**.

## 3.1 Analog Prototypes & Spectral Characteristics
| Prototype Family (`IirPrototype`) | Passband Behavior | Stopband Behavior | Phase / Group Delay | Key Property |
| :--- | :---: | :---: | :---: | :--- |
| **`Butterworth`** | Maximally flat (at $\Omega=0$) | Monotonic $-20N\text{ dB/dec}$ | Moderately non-linear | All poles on radius $\Omega_c$ circle; $-3.01\text{ dB}$ at $\omega_c$ |
| **`Chebyshev1`** | Equiripple ($\delta_p$ dB) | Monotonic (steeper than Butter) | Higher delay peak near $\omega_c$ | Poles lie on an ellipse; sharper roll-off per order |
| **`Chebyshev2`** (Inverse) | Maximally flat | Equiripple finite transmission zeros ($-A_s$) | Flatter passband phase | Zeros placed directly on $j\omega$ stopband axis |
| **`Elliptic`** (Cauer / Zolotarev) | Equiripple ($\delta_p$ dB) | Equiripple ($A_s$ dB) | Strongly non-linear near edge | **Minimum possible order $N$** for any $(\delta_p, A_s, \Delta\omega)$ spec! |
| **`BesselThomson`** | Smooth Gaussian-like droop | Slow roll-off | **Maximally flat group delay** | Preserves pulse edges without overshoot/ringing |
| **`LegendrePapoulis`** | Monotonic | Optimum monotonic roll-off | Intermediate | Steepest possible cutoff while remaining strictly monotonic |
| **`LinkwitzRiley`** | Flat summed magnitude | $-24\text{ dB/oct}$ per $N=4$ pair | Zero phase difference between LP/HP | Squared Butterworth ($LR\text{-}2N$) for audio speaker crossovers |

## 3.2 Any-Order Filter Synthesis, Topologies, Biquads & Zero-Phase Filtering
```vetra
$enum: FilterBand       { LowPass, HighPass, BandPass, BandStop, AllPass, Notch, CombFeedforward, CombFeedback, PeakingEQ, LowShelf, HighShelf }
$enum: IirPrototype     { Butterworth, Chebyshev1, Chebyshev2, Elliptic, BesselThomson, LegendrePapoulis, LinkwitzRiley }
$enum: DiscretizeDomain { DigitalBilinearPrewarped, DigitalImpulseInvariant, AnalogContinuousS }
$enum: IirTopology      { SosBiquadCascade, TransposedDirectForm2, DirectForm1, DirectForm2, NormalizedLatticeLadder, CytomicStateVariable }

$struct: FilterSpec {
    IirPrototype prototype;
    FilterBand band;
    u32 order;                              # Arbitrary order N >= 1 (0 -> auto-solve minimum order from specs!)
    $arr[float64] cutoff_hz;                # [fc] for LP/HP, [f_low, f_high] for BP/BS
    float64 sample_rate_hz;
    float64 passband_ripple_db;             # Required for Chebyshev1 & Elliptic (e.g. 0.5 dB)
    float64 stopband_atten_db;              # Required for Chebyshev2 & Elliptic (e.g. 60.0 dB)
    float64 q_factor;                       # For Notch / PeakingEQ / BandPass parametric modes
    float64 shelf_gain_db;                  # For PeakingEQ / LowShelf / HighShelf
    DiscretizeDomain domain <- DiscretizeDomain::DigitalBilinearPrewarped;
}

$struct: BiquadSection {
    float64 b0; float64 b1; float64 b2;     # Numerator H_i(z) = (b0 + b1 z^-1 + b2 z^-2) / (1 + a1 z^-1 + a2 z^-2)
    float64 a1; float64 a2;                 # Normalized a0 == 1.0
    float64 z1; float64 z2;                 # TDF-II / DF-II persistent delay states
}

$struct: ZpkFilter {
    $arr[cmplx-float64] zeros;
    $arr[cmplx-float64] poles;
    float64 gain;
    float64 sample_rate_hz;
    bool is_continuous_s;
}

$struct: TransferFunctionFilter {
    $arr[float64] b_coeffs;                 # Descending powers of s or z^-1
    $arr[float64] a_coeffs;
    float64 sample_rate_hz;
    bool is_continuous_s;
}

$cls: "SosCascade" {
    $field: $arr[BiquadSection] sections;   # Length ceil(N/2) for LP/HP or N for BP/BS
    $field: float64 overall_gain;
    $field: IirTopology topology;

    $fn:"reset_states"() -> void;
    $fn:"step_sample"(float64 x) -> float64;
    $fn:"filter"(&$arr[float64] x) -> $arr[float64];
    $fn:"filtfilt"(&$arr[float64] x, PaddingMode pad <- PaddingMode::GustafssonOdd) -> $arr[float64]; # Exact zero-phase 2N order!
    $fn:"is_bibo_stable"() -> bool; # Checks |a2| < 1 and |a1| < 1 + a2 per biquad (Schur-Cohn 2nd-order)
    $fn:"freq_response"(u32 num_points <- 2048) -> ($arr[float64] freqs_hz, $arr[cmplx-float64] H);
    $fn:"to_zpk"() -> ZpkFilter;
    $fn:"to_tf"() -> TransferFunctionFilter;
}

$cls: "StateVariableFilter" {               # Zero-delay feedback Cytomic/Chamberlin SVF (LP + BP + HP + Notch simultaneously!)
    $field: float64 cutoff_hz;
    $field: float64 q_resonance;
    $field: float64 ic1eq;
    $field: float64 ic2eq;
    $fn:"set_params_glitchfree"(float64 cutoff_hz, float64 q, float64 fs) -> void;
    $fn:"process_sample"(float64 x) -> (float64 lowpass, float64 bandpass, float64 highpass, float64 notch);
}

$cls: "IirDesigner" {
    $mtd: "design_sos"(FilterSpec spec) -> SosCascade;
    $mtd: "design_zpk"(FilterSpec spec) -> ZpkFilter;
    $mtd: "design_tf"(FilterSpec spec) -> TransferFunctionFilter;
    $mtd: "minimum_order"(IirPrototype proto, FilterBand band, &$arr[float64] wp_hz, &$arr[float64] ws_hz, float64 rp_db, float64 rs_db, float64 fs) -> (u32 order, $arr[float64] wn_hz);
    $mtd: "audio_eq_biquad"(FilterBand kind, float64 fc_hz, float64 q, float64 gain_db, float64 fs) -> BiquadSection;
    $mtd: "dc_blocker"(float64 pole_r <- 0.995) -> BiquadSection; # y[n] = x[n] - x[n-1] + r*y[n-1]
    $mtd: "comb_iir_notch"(float64 f0_hz, float64 q, float64 fs) -> SosCascade;
    $mtd: "zpk2sos"(ZpkFilter zpk, bool pairing_nearest_unit_circle <- true) -> Result[SosCascade, SignalsError];
    $mtd: "iirfilter"(u32 order, &$arr[float64] wn, float64 rp_db <- 1.0, float64 rs_db <- 40.0, FilterBand band <- FilterBand::LowPass, IirPrototype ftype <- IirPrototype::Butterworth, bool analog <- false, float64 fs <- 2.0) -> Result[TransferFunctionFilter, SignalsError];
    $mtd: "iirdesign"(&$arr[float64] wp, &$arr[float64] ws, float64 gpass_db, float64 gstop_db, bool analog <- false, IirPrototype ftype <- IirPrototype::Elliptic, float64 fs <- 2.0) -> Result[SosCascade, SignalsError];
    $mtd: "iirnotch"(float64 w0_hz, float64 q, float64 fs) -> Result[TransferFunctionFilter, SignalsError];     # H(z) with zeros on the unit circle at w0
    $mtd: "iirpeak"(float64 w0_hz, float64 q, float64 fs) -> Result[TransferFunctionFilter, SignalsError];
    $mtd: "iircomb"(float64 w0_hz, float64 q, FilterBand kind, float64 fs) -> Result[TransferFunctionFilter, SignalsError];   # notch or peak comb
    $mtd: "analog_prototype"(IirPrototype proto, u32 order, float64 rp_db <- 1.0, float64 rs_db <- 40.0) -> ZpkFilter;   # buttap/cheb1ap/cheb2ap/ellipap/besselap
    $mtd: "lp2lp_zpk"(ZpkFilter lp, float64 wo) -> ZpkFilter;
    $mtd: "lp2hp_zpk"(ZpkFilter lp, float64 wo) -> ZpkFilter;
    $mtd: "lp2bp_zpk"(ZpkFilter lp, float64 wo, float64 bw) -> ZpkFilter;
    $mtd: "lp2bs_zpk"(ZpkFilter lp, float64 wo, float64 bw) -> ZpkFilter;
    $mtd: "bilinear_zpk"(ZpkFilter analog, float64 fs) -> ZpkFilter;
    $mtd: "gammatone"(float64 freq_hz, bool iir <- true, u32 order <- 4, float64 fs <- 16000.0) -> Result[TransferFunctionFilter, SignalsError];    # auditory filterbank element (Slaney)
    $mtd: "freqz"(&TransferFunctionFilter tf, u32 worN <- 512, bool whole <- false) -> ($arr[float64] w_rad, $arr[cmplx-float64] h);
    $mtd: "freqs"(&TransferFunctionFilter tf, &$arr[float64] omega) -> $arr[cmplx-float64];
    $mtd: "group_delay"(&TransferFunctionFilter tf, u32 worN <- 512) -> ($arr[float64] w, $arr[float64] gd_samples);
    $mtd: "tf2zpk"(&TransferFunctionFilter tf) -> ZpkFilter;
    $mtd: "zpk2tf"(&ZpkFilter zpk) -> TransferFunctionFilter;
    $mtd: "tf2sos"(&TransferFunctionFilter tf, bool pairing_nearest_unit_circle <- true) -> Result[SosCascade, SignalsError];
    $mtd: "sos2tf"(&SosCascade sos) -> TransferFunctionFilter;
    $mtd: "normalize"(&$arr[float64] b, &$arr[float64] a) -> Result[($arr[float64] b_norm, $arr[float64] a_norm), SignalsError];  # a[0] == 1
}
```

### 3.3 Design algorithms, accuracy and invariants

| Step | Specification |
| :--- | :--- |
| Analog prototype poles | Butterworth: $s_k=\Omega_c e^{j\pi(2k+N+1)/2N}$, $k=0..N-1$. Chebyshev I: $s_k=-\sinh\mu\sin\theta_k+j\cosh\mu\cos\theta_k$ with $\mu=\tfrac1N\operatorname{arcsinh}(1/\varepsilon)$, $\varepsilon=\sqrt{10^{R_p/10}-1}$. Elliptic: Jacobi elliptic functions via the arithmetic–geometric mean (Landen transformation), degree equation solved with nome series; Bessel: roots of the reverse Bessel polynomial normalised to unit group delay (`Phase` / `Delay` / `Mag` normalisation selectable) |
| Order estimation (`minimum_order`) | Butterworth $N=\lceil\log(\frac{10^{A_s/10}-1}{10^{A_p/10}-1})/(2\log(\Omega_s/\Omega_p))\rceil$; Chebyshev $N=\lceil\operatorname{arccosh}(\sqrt{(10^{A_s/10}-1)/(10^{A_p/10}-1)})/\operatorname{arccosh}(\Omega_s/\Omega_p)\rceil$; elliptic via the complete-elliptic-integral ratio $N\ge K(k)K'(\sqrt{1-k_1^2})/(K'(k)K(k_1))$. Digital cases pre-warp: $\Omega=\tan(\pi f/f_s)$ |
| Discretisation | bilinear $s=2f_s\frac{z-1}{z+1}$ with pre-warp of the *critical* frequency (`wn`), so the specified cutoff is exact; impulse invariance only for strictly proper responses with poles well inside the Nyquist band (warns via `aliasing_risk` flag) |
| SOS pairing | poles sorted by distance to the unit circle; each pole is paired with the nearest zero (`pairing_nearest_unit_circle`), real poles combined two at a time, section order by increasing $Q$ (lowest first) to bound intermediate dynamic range; the overall gain is distributed across sections (`L-inf` scaling) |
| Stability | `design_*` always returns poles strictly inside the unit circle (radius $\le 1-10^{-12}$ clamp, otherwise `ERR_SIGNALS_UNSTABLE_IIR_POLE`); high-order narrow-band designs ($N>8$ at $f_c/f_s<10^{-3}$) are only reliable in SOS form -- `design_tf` returns `ERR_SIGNALS_INVALID_FILTER_ORDER` above $N=12$ for that regime |
| filtfilt | forward-backward with Gustafsson odd-extension padding (padlen default $3\max(na,nb)$) and initial conditions chosen to match the start/end values; magnitude response squared, zero phase |

Standard test vectors: Butterworth LP $N=2$, $f_c=f_s/4$ gives the bilinear biquad $b=(0.2929,0.5858,0.2929)$, $a=(1,0,0.1716)$; a 4th-order Butterworth low-pass with normalised cutoff 0.2 (fraction of Nyquist) has -3.01 dB at 0.2 and about -28 dB at 0.4 (pre-warped ratio 2.236, 10 log10(1+2.236^8) = 28.0 dB).

Representation conversions are built in `_base/math/signal/forms.vtra`: cascade to ratio and to poles and zeros, ratio to poles and zeros and back, response and group delay of a ratio, the impulse invariant map (strictly proper, distinct poles; no aliasing warning), comb ratios and the two halves of a crossover. Roots of a ratio that repeat k times are found only to about the k-th root of the working precision; the cascade conversion has no such limit.


---

# 4. LINEAR-PHASE FIR, MULTIRATE & NON-LINEAR FILTERS (`$std::signals::filters_fir`)

- Covers all **4 Exact Linear-Phase FIR Symmetries** (`Type I`: Odd length & symmetric — universal LP/HP/BP/BS; `Type II`: Even length & symmetric — zero forced at Nyquist, LP/BP only; `Type III`: Odd length & antisymmetric — zeros at DC & Nyquist, Differentiator/Hilbert; `Type IV`: Even length & antisymmetric — zero at DC, ideal wideband Differentiator/Hilbert).

| FIR Design Method | Optimality Criterion | Key Routine | Typical Applications |
| :--- | :--- | :--- | :--- |
| **Windowed-Sinc (`firwin`)** | Closed-form truncated ideal $h_d[n]\cdot w[n]$ | `FirDesigner::windowed_sinc` | Fast real-time synthesis of arbitrary LP/HP/BP/BS/multiband masks |
| **Parks–McClellan / Remez** | Minimax $L_\infty$ equiripple Chebyshev approximation | `FirDesigner::parks_mcclellan` | Shortest possible tap count $N$ for fixed ripple/attenuation spec |
| **Least-Squares (`firls`)** | Minimizes weighted $L_2$ integral squared error | `FirDesigner::least_squares` | Energy-optimal multi-band shaping & don't-care transition bands |
| **Frequency Sampling (`fir2`)**| Interpolates arbitrary magnitude curve $H(e^{j\omega})$ | `FirDesigner::freq_sample` | Custom channel equalizers, room/HRTF inverse target curves |
| **CIC (Hogenauer)** | Multiplier-free add/sub + rate change $R$ | `CicFilter` | Hardware/FPGA ultra-high-rate $\Delta\Sigma$ ADC decimation & DAC interp |
| **Savitzky–Golay (`savgol`)** | Sliding polynomial least-squares fitting | `SavitzkyGolayFilter` | Noise reduction preserving peak height/width & smooth derivatives |
| **Median / Morphological** | Order-statistic / Min-Max structuring element | `NonlinearSpatialFilter` | Salt-and-pepper / impulse spike removal without edge blurring |

```vetra
$enum: FirLinearPhaseType { Type1OddSym, Type2EvenSym, Type3OddAntiSym, Type4EvenAntiSym, MinimumPhase, GeneralNonLinear }
$enum: FirExecTopology    { DirectSIMD, TransposedSIMD, SymmetricFolded, FftOverlapSave }

$cls: "FirFilter" {
    $field: $arr[float64] taps;
    $field: FirLinearPhaseType phase_type;
    $field: FirExecTopology exec_topology;
    $field: $arr[float64] delay_line;

    $fn:"step_sample"(float64 x) -> float64;
    $fn:"filter"(&$arr[float64] x) -> $arr[float64];
    $fn:"filtfilt"(&$arr[float64] x, PaddingMode pad <- PaddingMode::ReflectOdd) -> $arr[float64];
    $fn:"to_minimum_phase"() -> FirFilter; # Root reflection / Hilbert cepstral spectral factorization
    $fn:"group_delay_samples"() -> float64; # (N - 1) / 2 exact constant for Types I-IV
}

$cls: "CicFilter" {                         # Cascaded Integrator-Comb (zero multipliers!)
    $field: u32 rate_change_R;
    $field: u32 comb_delay_M;               # Usually 1 or 2
    $field: u32 num_stages_N;
    $fn:"decimate"(&$arr[i64] x_hi) -> $arr[i64];
    $fn:"interpolate"(&$arr[i64] x_lo) -> $arr[i64];
    $fn:"design_droop_compensator"(u32 fir_taps, float64 passband_edge_norm) -> FirFilter;
}

$cls: "FirDesigner" {
    $mtd: "windowed_sinc"(u32 num_taps, FilterBand band, &$arr[float64] cutoff_hz, float64 fs, WindowKind win <- WindowKind::Kaiser(8.6)) -> FirFilter;
    $mtd: "parks_mcclellan"(u32 num_taps, &$arr[float64] band_edges_hz, &$arr[float64] desired, &$arr[float64] weights, float64 fs, FirLinearPhaseType ftype <- FirLinearPhaseType::Type1OddSym) -> FirFilter;
    $mtd: "least_squares"(u32 num_taps, &$arr[float64] bands_hz, &$arr[float64] desired, &$arr[float64] weights, float64 fs) -> FirFilter;
    $mtd: "halfband_fir"(u32 num_taps, float64 transition_norm_bw) -> FirFilter; # Exact zeros at every odd tap except center!
    $mtd: "hilbert_fir"(u32 odd_taps, float64 transition_bw) -> FirFilter;
    $mtd: "differentiator_fir"(u32 taps, float64 max_freq_norm) -> FirFilter;
    $mtd: "savgol_coeffs"(u32 window_len_odd, u32 poly_order, u32 deriv_order <- 0, float64 delta <- 1.0) -> $arr[float64];
    $mtd: "savgol_filter"(&$arr[float64] x, u32 window_len_odd, u32 poly_order, u32 deriv_order <- 0) -> $arr[float64];
    $mtd: "median_filter_1d"(&$arr[float64] x, u32 kernel_size_odd) -> $arr[float64];
    $mtd: "firwin2"(u32 num_taps, &$arr[float64] freq_norm, &$arr[float64] gain, u32 nfreqs <- 0, WindowKind win <- WindowKind::Hamming) -> Result[FirFilter, SignalsError];   # frequency-sampling design (scipy firwin2)
    $mtd: "remez"(u32 num_taps, &$arr[float64] band_edges_hz, &$arr[float64] desired, &$arr[float64] weights, float64 fs, FirLinearPhaseType ftype <- FirLinearPhaseType::Type1OddSym, u32 maxiter <- 25, u32 grid_density <- 16) -> Result[FirFilter, SignalsError];  # alias of parks_mcclellan with explicit iteration controls
    $mtd: "remez_async"(u32 num_taps, &$arr[float64] band_edges_hz, &$arr[float64] desired, &$arr[float64] weights, float64 fs) -> $handle[Result[FirFilter, SignalsError]];
    $mtd: "raised_cosine"(u32 num_taps, float64 beta, u32 samples_per_symbol, bool root <- false) -> Result[FirFilter, SignalsError];   # (root-)raised-cosine pulse shaping, Nyquist ISI-free for beta in [0,1]
    $mtd: "minimum_phase"(&$arr[float64] h, str method <- "homomorphic", u32 n_fft <- 0) -> Result[$arr[float64], SignalsError];       # scipy minimum_phase (homomorphic/hilbert)
    $mtd: "gaussian_fir"(u32 num_taps, float64 bt, u32 samples_per_symbol) -> FirFilter;                                              # GMSK/GFSK
    $mtd: "matched_filter"(&$arr[float64] template_x) -> FirFilter;                                                                    # time-reversed conjugate
    $mtd: "upfirdn"(&$arr[float64] h, &$arr[float64] x, u32 up <- 1, u32 down <- 1, u32 axis <- 0) -> $arr[float64];                  # polyphase upsample-filter-downsample, O(len(x)*len(h)/down)
    $mtd: "order_filter"(&$arr[float64] x, u32 kernel, u32 rank) -> $arr[float64];                                                     # generalises median
}
```

Built beyond the symmetric windowed, equal ripple and least squares designs (`_base/math/signal/shaping.vtra`): the quarter turn and differentiating filters as windowed ideal responses (not equal ripple), the sampled response design, the minimum phase filter through the real cepstrum (same length and magnitude as the input; the half length square root form of `scipy.signal.minimum_phase` is not offered) and integrator comb rate changes on `int64` (gain not removed; no droop compensator).

### 4.1 FIR design equations and facts

- **Windowed-sinc**: ideal low-pass $h_d[n]=\frac{\sin(\omega_c(n-M))}{\pi(n-M)}$, $M=(N-1)/2$, $h_d[M]=\omega_c/\pi$; high-pass $=\delta[n-M]-h_{lp}$ (Types II/IV cannot realise high-pass or band-stop; `windowed_sinc` returns `ERR_SIGNALS_INVALID_FILTER_ORDER` if an even `num_taps` is requested for HP/BS), band-pass is the difference of two low-passes, passband gain normalised to 1 at the passband centre.
- **Parks–McClellan**: Remez exchange on a dense grid (`grid_density` $\times$ number of coefficients, default 16), initial extremals equispaced, iteration on the barycentric Lagrange interpolant of the weighted error; converged when $\max|E_i|-\min|E_i|<10^{-6}\max|E_i|$ (SciPy default `maxiter` 25; failure returns `ERR_SIGNALS_REMEZ_NO_CONVERGENCE`, usually from an infeasible spec with a transition band too narrow for `num_taps`). Number of extremals $=r+1$ where $r=(N+1)/2$ (Type I).
- **Taps estimates**: Kaiser $N\approx(A-7.95)/(14.36\,\Delta f)+1$; Bellanger $N\approx\frac{2}{3}\log_{10}\frac{1}{10\delta_p\delta_s}\,f_s/\Delta f$; Parks–McClellan (Herrmann) rule gives about 20% fewer taps than Kaiser at equal spec.
- **Linear-phase constraint on zeros**: Type II forces $H(\pi)=0$; Type III forces $H(0)=H(\pi)=0$; Type IV forces $H(0)=0$. The `FirDesigner` validates the requested response against these and returns `ERR_SIGNALS_SPEC_INFEASIBLE` when the desired band gain at the forced-zero frequency is non-zero with positive weight.
- **Half-band**: $h[M\pm2k]=0$ for $k\ge1$ and $h[M]=0.5$; reduces multiplies by 50% in decimate-by-2 chains.
- **Raised cosine**: $h(t)=\operatorname{sinc}(t/T)\frac{\cos(\pi\beta t/T)}{1-(2\beta t/T)^2}$, with the $t=\pm T/2\beta$ singularity replaced by its limit $\frac\pi4\operatorname{sinc}(1/2\beta)$.
- **Execution topologies**: `SymmetricFolded` halves multiplies for linear-phase; `FftOverlapSave` chosen automatically when `taps > 128`; `DirectSIMD` uses `fma` over AVX-512/AVX2/NEON/SVE2 lanes with a reversed-coefficient contiguous load (no gather).

---

# 5. SIGNAL SAMPLING, NYQUIST THEORY & MULTIRATE RESAMPLING (`$std::signals::sampling`)

- Provides exact verification of **Baseband Nyquist** ($f_s > 2 B_{\max}$, $f_N = f_s/2$), **Bandpass Sub-Nyquist Sampling Zones** ($2 f_H / k \le f_s \le 2 f_L / (k - 1)$ avoiding cross-zone aliasing and indicating odd-zone spectral inversion), **Aliasing Frequency Folding**, **Whittaker–Shannon Sinc Interpolation**, **Rational $L/M$ Polyphase Resampling**, **Farrow Fractional Delay**, and **Lomb–Scargle** non-uniform sampling spectral analysis.

```vetra
$enum: ReconMethod { WhittakerShannonSinc, ZeroOrderHold, FirstOrderHold, LanczosSinc3, CatmullRomCubic, BSplineCubic }

$struct: NyquistReport {
    float64 nyquist_rate_hz;                # 2 * f_max (baseband) or 2 * BW (bandpass lower bound)
    float64 nyquist_freq_hz;                # fs / 2
    float64 actual_fs_hz;
    bool is_nyquist_satisfied;
    bool is_bandpass_zone_valid;
    u32 nyquist_zone_k;                     # Zone index k >= 1
    bool spectrum_inverted;                 # true if even Nyquist zone folds spectrum backward!
    float64 folded_alias_hz;                # Exact apparent frequency inside [0, fs/2]
    float64 recommended_min_fs_hz;
}

$cls: "SamplingEngine" {
    $mtd: "analyze_baseband"(float64 f_max_hz, float64 fs_hz) -> NyquistReport;
    $mtd: "analyze_bandpass"(float64 f_low_hz, float64 f_high_hz, float64 fs_hz) -> NyquistReport;
    $mtd: "folded_alias_freq"(float64 f_signal_hz, float64 fs_hz) -> (float64 alias_hz, bool inverted);
    $mtd: "sample_continuous"(ContinuousSignal x_t, float64 fs_hz, float64 t_start, float64 duration_sec, FirFilter anti_alias <- default) -> DiscreteSignal[float64];
    $mtd: "reconstruct"(DiscreteSignal[float64] x_n, &$arr[float64] t_query, ReconMethod method <- ReconMethod::WhittakerShannonSinc) -> $arr[float64];
    $mtd: "upsample"(&$arr[float64] x, u32 factor_L, bool zero_phase_filter <- true) -> $arr[float64];
    $mtd: "decimate"(&$arr[float64] x, u32 factor_M, u32 order <- 8, IirPrototype anti_alias <- IirPrototype::Chebyshev1) -> $arr[float64];
    $mtd: "resample_poly"(&$arr[float64] x, u32 up_L, u32 down_M, float64 kaiser_beta <- 5.0) -> $arr[float64];
    $mtd: "farrow_fractional_delay"(&$arr[float64] x, &$arr[float64] delay_samples_t, u32 poly_order <- 3) -> $arr[float64];
    $mtd: "lomb_scargle_periodogram"(&$arr[float64] t_nonuniform, &$arr[float64] x_vals, &$arr[float64] freqs_rad) -> $arr[float64];
    $mtd: "resample_fft"(&$arr[float64] x, u32 num_out, Option[&$arr[float64]] window <- None, bool domain_time <- true) -> Result[$arr[float64], SignalsError];   # scipy.signal.resample (periodic assumption)
    $mtd: "decimate_fir"(&$arr[float64] x, u32 factor_M, u32 taps <- 0, bool zero_phase <- true) -> Result[$arr[float64], SignalsError];
    $mtd: "interp_bandlimited"(&$arr[float64] x, u32 factor_L, u32 half_len <- 8, float64 beta <- 5.0) -> $arr[float64];
    $mtd: "polyphase_bank"(&$arr[float64] prototype_h, u32 num_phases) -> Mat[float64];     # rows = phase sub-filters
    $mtd: "sample_and_hold_jitter"(ContinuousSignal x_t, &$arr[float64] sample_times) -> $arr[float64];   # arbitrary (non-uniform) instants
}
```

### 5.1 Sampling-zone and aliasing rules (exact)

- **Aliasing**: a tone at $f$ sampled at $f_s$ appears at $f_a=|f-f_s\operatorname{round}(f/f_s)|\in[0,f_s/2]$; the spectrum is *inverted* iff the Nyquist zone index $k=\lfloor f/(f_s/2)\rfloor+1$ is even.
- **Valid bandpass sampling rates** for a band $[f_L,f_H]$ with $B=f_H-f_L$: $\frac{2f_H}{k}\le f_s\le\frac{2f_L}{k-1}$ for any integer $1\le k\le\lfloor f_H/B\rfloor$ (with $k=1$ the upper bound is $+\infty$); `analyze_bandpass` returns the *smallest valid* $f_s$ in `recommended_min_fs_hz` and reports `is_bandpass_zone_valid=false` when the supplied $f_s$ falls in a forbidden gap. Example (70 MHz $\pm$5 MHz, $f_s=40$ MHz): $k=4$ is valid ($37.5\le40\le43.33$), the band maps to $10$ MHz center and is spectrum-inverted.
- **Reconstruction kernels**: Whittaker–Shannon sinc is windowed (Kaiser, half-length 32 by default, $\beta=8.6$) for finite records; ZOH introduces $\operatorname{sinc}(f/f_s)$ droop (-3.92 dB at $f_s/2$); FOH has $\operatorname{sinc}^2$ droop with half-sample delay; Catmull–Rom/B-spline cubic have 4/4-tap kernels.
- **Rational resampling** $L/M$: polyphase implementation with a Kaiser prototype of $2\,\text{half\_len}\max(L,M)+1$ taps and cutoff $\pi/\max(L,M)$; `resample_poly` equals `upfirdn(h*L, x, L, M)` with output trimming to `ceil(len(x)*L/M)` samples, delay-compensated (SciPy semantics). Cost $O(N\,T/M)$ multiplies.
- **Farrow**: cubic Lagrange structure with 4 branch FIRs, fractional delay $\mu\in[0,1)$ evaluated by Horner in $\mu$; delay range limited to $[0,1)$ around the centre tap, larger delays are split into integer + fractional.
- **Lomb–Scargle**: $P(\omega)=\frac12\Bigl[\frac{(\sum x\cos\omega(t-\tau))^2}{\sum\cos^2\omega(t-\tau)}+\frac{(\sum x\sin\omega(t-\tau))^2}{\sum\sin^2\omega(t-\tau)}\Bigr]$, $\tan2\omega\tau=\sum\sin2\omega t/\sum\cos2\omega t$; fast $O(N\log N)$ Press–Rybicki extirpolation for $>2^{14}$ points; `freqs_rad` containing 0 returns the mean-square for that bin (no division by zero).

---

# 6. CONVOLUTIONS, CORRELATION & DECONVOLUTION (`$std::signals::convolve`)

| Convolution / Correlation Mode | Formula / Domain | Boundary / Length | Engine Path & Complexity |
| :--- | :--- | :---: | :--- |
| **Continuous Linear** | $(x*h)(t)=\int_{-\infty}^{\infty} x(\tau)h(t-\tau)d\tau$ | Gauss-Kronrod grid | `convolve_continuous` ($O(M \cdot Q)$) |
| **Discrete Linear** (`Full`/`Same`/`Valid`) | $y[n] = \sum_k x[k]h[n-k]$ | $L_x+L_h-1$ / $L_x$ / $|L_x-L_h|+1$ | SIMD Direct (small $L_h$) or `RFFT` $O(N\log N)$ |
| **Circular / Cyclic (`cconv`)** | $y[n] = \sum_{k=0}^{N-1} x[k]h[(n-k)\bmod N]$ | Exact length $N$ | `IFFT(FFT(x,N) * FFT(h,N))` |
| **Overlap-Save (`OLS`) & Overlap-Add (`OLA`)** | Sectioned streaming FFT blocks | Arbitrary unbounded stream | `$pl` lock-free ring (`$std::transforms::lti_convolve`) |
| **Uniformly Partitioned (`UPOLS`)** | $K$ uniform sub-block FDL frequency delay line | Low latency = single block $B$ | Real-time `$pl` audio/DSP convolution |
| **Non-Uniformly Partitioned (`NUPOLS`)** | Geometric block sizes $B, 2B, 4B, \dots$ | **Zero/Minimal latency** + high efficiency | GPU/CPU hybrid IR reverb & echo cancellation |
| **Cross / Auto-Correlation** | $(x\star y)[m] = \sum_n x^*[n]y[n+m]$ | `Biased`, `Unbiased`, `Coeff`, `GCC-PHAT` | Time-delay estimation (TDOA), pitch, echo |
| **Deconvolution** | Recover $x$ from $y = x * h + \eta$ | `DirectTikhonov`, `Wiener`, `RichardsonLucy` | Channel equalization, image/sensor deblurring |
| **2D / N-D Spatial Convolution** | Separable SVD rank-k & Im2Col GEMM | `Zero`, `Reflect`, `Replicate`, `Circular` | Image filtering, Sobel/Laplacian/Gaussian |
| **Volterra Non-Linear Convolution** | $h_0 + \sum h_1 x + \sum\sum h_2 xx + \dots$ | Kernel order $P \in \{1,2,3\}$ | Non-linear speaker, amplifier & RF distortion models |

```vetra
$enum: ConvOutputShape   { Full, Same, Valid }
$enum: ConvMethod        { AutoDispatch, DirectSimd, FftFast, CircularModuloN }
$enum: CorrNormMode      { Unnormalized, BiasedByN, UnbiasedByNMinusLag, NormalizedCoeff, GccPhat }
$enum: DeconvMethod      { DirectTikhonovReg, WienerFilter, RichardsonLucyIterative }
$enum: VolterraOrder     { Linear1stOrder = 1, Quadratic2ndOrder = 2, Cubic3rdOrder = 3 }

$struct: VolterraKernel {
    float64 h0_dc;
    $arr[float64] h1_linear;
    $arr[float64] h2_quadratic_flat;        # Memory M x M symmetric kernel
    $arr[float64] h3_cubic_flat;            # Optional M x M x M kernel
    u32 memory_depth_M;
}

$cls: "ConvolutionEngine" {
    $mtd: "convolve_continuous"(ContinuousSignal x, ContinuousSignal h, &$arr[float64] t_grid, float64 tau_min, float64 tau_max) -> $arr[float64];
    $mtd: "convolve_1d"(&$arr[float64] x, &$arr[float64] h, ConvOutputShape shape <- ConvOutputShape::Full, ConvMethod method <- ConvMethod::AutoDispatch) -> $arr[float64];
    $mtd: "circular_convolve_1d"(&$arr[float64] x, &$arr[float64] h, u32 modulo_N) -> $arr[float64];
    $mtd: "convolve_2d"(&$arr[float64] image_2d, &$arr[float64] kernel_2d, ConvOutputShape shape <- ConvOutputShape::Same, PaddingMode border <- PaddingMode::Zero) -> $arr[float64];
    $mtd: "correlate_1d"(&$arr[float64] x, &$arr[float64] y, CorrNormMode norm <- CorrNormMode::Unnormalized) -> ($arr[i64] lags, $arr[float64] corr);
    $mtd: "tdoa_gcc_phat"(&$arr[float64] sig_a, &$arr[float64] sig_b, float64 fs_hz, u32 interp_factor <- 4) -> (float64 delay_sec, float64 peak_conf);
    $mtd: "deconvolve"(&$arr[float64] observed_y, &$arr[float64] impulse_h, DeconvMethod method, float64 reg_noise_snr_or_iters) -> $arr[float64];
    $mtd: "convolve_volterra"(&$arr[float64] x, VolterraKernel kernel) -> $arr[float64];
    $mtd: "fftconvolve"(&$arr[float64] x, &$arr[float64] h, ConvOutputShape shape <- ConvOutputShape::Full) -> $arr[float64];
    $mtd: "oaconvolve"(&$arr[float64] x, &$arr[float64] h, ConvOutputShape shape <- ConvOutputShape::Full) -> $arr[float64];   # overlap-add, memory O(len(h))
    $mtd: "choose_conv_method"(&$arr[float64] x, &$arr[float64] h) -> ConvMethod;     # direct vs FFT by measured cost model (first call may time both)
    $mtd: "convolve_1d_async"(&$arr[float64] x, &$arr[float64] h, ConvOutputShape shape <- ConvOutputShape::Full) -> $handle[Result[$arr[float64], SignalsError]];
    $mtd: "correlation_lags"(u32 in1_len, u32 in2_len, ConvOutputShape mode <- ConvOutputShape::Full) -> $arr[i64];
    $mtd: "correlate_2d"(&$arr[float64] a, &$arr[float64] b, ConvOutputShape shape <- ConvOutputShape::Full, PaddingMode border <- PaddingMode::Zero) -> $arr[float64];
    $mtd: "sepfir2d"(&$arr[float64] image_2d, &$arr[float64] hrow, &$arr[float64] hcol) -> $arr[float64];   # separable 2-D FIR, O(N(h1+h2))
    $mtd: "wiener_adaptive"(&$arr[float64] x, u32 mysize <- 3, Option[float64] noise <- None) -> $arr[float64];    # scipy.signal.wiener local-statistics denoise
    $mtd: "medfilt2d"(&$arr[float64] image_2d, u32 kernel_h <- 3, u32 kernel_w <- 3) -> $arr[float64];
}

$cls: "PartitionedConvolverPl" {            # Streaming UPOLS / NUPOLS & OLS / OLA engine inside $pl
    $field: $arr[u32] partition_block_sizes; # Uniform [B] or Geometric [64, 128, 256, 512, 1024] for NUPOLS!
    $mtd: "from_impulse"(&$arr[float64] ir, &$arr[u32] block_schedule) -> PartitionedConvolverPl;
    $mtd: "process_block"(&$arr[float64] input_chunk) -> $arr[float64];
    $mtd: "bind_pipeline"($pl sink_stream) -> void;      # ASYNC: runs as a $pl stage
}
```

### 6.1 Convolution engine rules

| Rule | Specification |
| :--- | :--- |
| `Full`/`Same`/`Valid` lengths | $L_x+L_h-1$; $L_x$ (centred on `Full`, i.e. offset $\lfloor(L_h-1)/2\rfloor$); $\max(L_x,L_h)-\min(L_x,L_h)+1$ (SciPy `valid` swaps operands when `h` is longer) |
| Auto dispatch cost model | direct when $\min(L_x,L_h)\le 32$ or $L_xL_h<2^{14}$; otherwise FFT size $N=\text{nextfast}(L_x+L_h-1)$ (2,3,5,7-smooth); streaming/very long: `oaconvolve` with block $\approx 8L_h$ |
| Complex and integer inputs | complex inputs convolve with `cmplx-float64` FFTs; exact integer convolution uses direct/NTT (`convolve_exact_i64` via [`std-linalg-polynomials-library.md`](std-linalg-polynomials-library.md) `NTT`) -- float FFT results on integers are *not* guaranteed exact above $2^{53}/N$ |
| Accuracy | FFT path relative error $\approx\varepsilon\log_2N$ of $\|x\|\|h\|$; small outputs near zero lose relative accuracy (compare via `choose_conv_method` when that matters) |
| Correlation | `correlate_1d(x, y)` = `convolve(x, conj(reverse(y)))`; `Coeff` normalisation divides by $\sqrt{\sum|x|^2\sum|y|^2}$ giving values in $[-1,1]$; GCC-PHAT whitens the cross-spectrum $G/|G|$ with floor `eps = 1e-12 * max|G|` and refines the peak by parabolic interpolation (interp_factor up-samples the correlation by zero-padding the spectrum) |
| Deconvolution | Tikhonov: $X=\frac{H^*Y}{|H|^2+\lambda}$; Wiener: $\lambda=1/\text{SNR}$ (parameter `reg_noise_snr_or_iters`); Richardson–Lucy: multiplicative update $x_{k+1}=x_k\cdot\bigl(h^\star\!*\frac{y}{h*x_k}\bigr)$ for non-negative data, `reg_noise_snr_or_iters` = iteration count |
| Volterra | $y[n]=h_0+\sum_ih_1[i]x[n-i]+\sum_{i\le j}h_2[i,j]x[n-i]x[n-j]+\ldots$ with symmetric kernels stored flat; cost $O(N M^P/ P!)$; third order beyond $M=64$ is rejected (`ERR_SIGNALS_INVALID_PARAMETER`) |
| UPOLS/NUPOLS latency | block-size schedule `[B,B,2B,4B,...]`: first stage latency $B$ samples (pass 64 for 1.3 ms at 48 kHz); the sum of partition sizes must cover `len(ir)` or the tail is zero-padded |

---

# 7. LINEAR STATE-SPACE, CANONICAL FORMS & CONTROL (`$std::signals::statespace`)

- Represents Continuous-Time ($\dot{x}(t) = A x(t) + B u(t)$, $y(t) = C x(t) + D u(t)$) and Discrete-Time ($x[k+1] = A_d x[k] + B_d u[k]$, $y[k] = C_d x[k] + D_d u[k]$) MIMO LTI systems with $n$ states, $m$ inputs, and $p$ outputs.
- Bridges directly to **`$stmac` `non-finite continuous linear state systems`** from [`state-machines.md`](../../conventions/state-machines.md) and **Laplace / $Z$** rational representations in [`$std::transforms`](std-transforms-library.md).

## 7.1 Similarity Transforms ($x = T \tilde{x}$) & Canonical Realizations
Every similarity transformation $T \in \mathbb{R}^{n \times n}$ ($\det T \ne 0$) yields an input-output equivalent system $(T^{-1}AT, T^{-1}B, CT, D)$ with identical poles, zeros, and transfer matrix $H(s) = C(sI - A)^{-1}B + D$:
1. **`ControllableCanonical` (`CCF`)**: Last row / companion matrix holds characteristic polynomial $-a_0, \dots, -a_{n-1}$, simplifying pole placement via state feedback.
2. **`ObservableCanonical` (`OCF`)**: Dual companion transpose simplifying observer gain design $L$.
3. **`ModalDiagonal` (`Modal`)**: Eigen-decomposition / real-Schur block-diagonal ($1\times 1$ real modes, $2\times 2$ oscillatory blocks), exposing decoupled physical modes $\lambda_i$.
4. **`BalancedRealization` (`Balanced`)**: Similarity transform $T_{\text{bal}}$ equalizing and descending-ordering Controllability & Observability Gramians ($W_c = W_o = \Sigma = \text{diag}(\sigma_1 \ge \dots \ge \sigma_n)$) for optimal **Hankel Model Order Reduction (`balanced_truncate`)**.

```vetra
$enum: CanonicalForm        { GeneralRealization, ControllableCanonical, ObservableCanonical, ModalDiagonal, JordanForm, BalancedGramian }
$enum: SsDiscretizeMethod   { ExactZOHPade, ExactFOHPade, BilinearTustin, ForwardEuler, BackwardEuler, RK4Explicit }

$struct: LinearStateSpace {
    Mat[float64] A;                         # n x n State Transition / Dynamics Matrix
    Mat[float64] B;                         # n x m Input Matrix
    Mat[float64] C;                         # p x n Output Matrix
    Mat[float64] D;                         # p x m Feedthrough Matrix
    bool is_discrete;
    float64 sample_period_Ts;               # 0.0 if continuous
    u32 num_states_n;
    u32 num_inputs_m;
    u32 num_outputs_p;

    $mtd:"step"(&$arr[float64] x, &$arr[float64] u, float64 dt_or_Ts) -> ($arr[float64] x_next, $arr[float64] y);
    $mtd:"to_discrete"(float64 Ts, SsDiscretizeMethod method <- SsDiscretizeMethod::ExactZOHPade, float64 prewarp_hz <- 0.0) -> LinearStateSpace;
    $mtd:"transform_similarity"(Mat[float64] T) -> LinearStateSpace;
    $mtd:"to_canonical"(CanonicalForm form) -> (LinearStateSpace sys_canon, Mat[float64] transform_T);
    $mtd:"balanced_truncate"(u32 reduced_order_r) -> (LinearStateSpace reduced, $arr[float64] hankel_singular_values);
    $mtd:"eigenvalues_poles"() -> $arr[cmplx-float64];
    $mtd:"is_controllable"() -> (bool ok, u32 rank, Mat[float64] C_mat);
    $mtd:"is_observable"() -> (bool ok, u32 rank, Mat[float64] O_mat);
    $mtd:"bind_to_stmac"($string sm_name) -> $stmac; # Generates non-finite continuous linear state systems $stmac!
}

$cls: "StateSpaceTools" {
    $mtd: "tf2ss"(&$arr[float64] num_b, &$arr[float64] den_a, bool discrete <- false, float64 Ts <- 0.0, CanonicalForm form <- CanonicalForm::ControllableCanonical) -> LinearStateSpace;
    $mtd: "ss2tf"(LinearStateSpace sys, u32 input_idx <- 0) -> (Mat[float64] numerators_p_x_n1, $arr[float64] den_a);
    $mtd: "zpk2ss"(ZpkFilter zpk) -> LinearStateSpace;
    $mtd: "ss2zpk"(LinearStateSpace sys) -> ZpkFilter;
    $mtd: "sos2ss"(SosCascade sos) -> LinearStateSpace;
    $mtd: "series"(LinearStateSpace sys1, LinearStateSpace sys2) -> LinearStateSpace;
    $mtd: "parallel"(LinearStateSpace sys1, LinearStateSpace sys2) -> LinearStateSpace;
    $mtd: "feedback"(LinearStateSpace plant, LinearStateSpace controller, bool negative <- true) -> LinearStateSpace;
    $mtd: "lyap_continuous"(Mat[float64] A, Mat[float64] Q) -> Mat[float64];   # A X + X A^T + Q = 0
    $mtd: "dlyap_discrete"(Mat[float64] A, Mat[float64] Q) -> Mat[float64];    # A X A^T - X + Q = 0
    $mtd: "place_poles"(LinearStateSpace sys, &$arr[cmplx-float64] desired_poles) -> Mat[float64]; # Ackermann / Kautsky-Nichols
    $mtd: "lqr"(LinearStateSpace sys, Mat[float64] Q, Mat[float64] R) -> Result[(Mat[float64] K_gain, Mat[float64] P_riccati, $arr[cmplx-float64] closed_loop_poles), SignalsError];  # CARE if continuous, DARE if sys.is_discrete
    $mtd: "care"(Mat[float64] A, Mat[float64] B, Mat[float64] Q, Mat[float64] R, Option[Mat[float64]] S <- None) -> Result[Mat[float64], SignalsError];   # Schur (Laub) method
    $mtd: "dare"(Mat[float64] A, Mat[float64] B, Mat[float64] Q, Mat[float64] R) -> Result[Mat[float64], SignalsError];
    $mtd: "lqe_kalman_gain"(LinearStateSpace sys, Mat[float64] Qw, Mat[float64] Rv) -> Result[(Mat[float64] L, Mat[float64] P), SignalsError];   # dual of lqr
    $mtd: "cont2discrete"(LinearStateSpace sys, float64 dt, SsDiscretizeMethod method <- SsDiscretizeMethod::ExactZOHPade, float64 alpha <- 0.5) -> LinearStateSpace;  # alpha: generalised bilinear
    $mtd: "lsim"(LinearStateSpace sys, &$arr[$arr[float64]] u, &$arr[float64] t, Option[&$arr[float64]] x0 <- None) -> Result[($arr[float64] t_out, $arr[$arr[float64]] y, $arr[$arr[float64]] x), SignalsError];
    $mtd: "step_response"(LinearStateSpace sys, Option[&$arr[float64]] t <- None, u32 n <- 100) -> ($arr[float64] t_out, $arr[$arr[float64]] y);
    $mtd: "impulse_response"(LinearStateSpace sys, Option[&$arr[float64]] t <- None, u32 n <- 100) -> ($arr[float64] t_out, $arr[$arr[float64]] y);
    $mtd: "gramians"(LinearStateSpace sys) -> Result[(Mat[float64] Wc, Mat[float64] Wo), SignalsError];       # requires stability
    $mtd: "residue"(&$arr[float64] b, &$arr[float64] a, float64 tol <- 1e-3) -> ($arr[cmplx-float64] r, $arr[cmplx-float64] p, $arr[float64] k);     # partial fractions (continuous)
    $mtd: "residuez"(&$arr[float64] b, &$arr[float64] a, float64 tol <- 1e-3) -> ($arr[cmplx-float64] r, $arr[cmplx-float64] p, $arr[float64] k);     # z-domain
    $mtd: "invres"(&$arr[cmplx-float64] r, &$arr[cmplx-float64] p, &$arr[float64] k, float64 tol <- 1e-3) -> ($arr[float64] b, $arr[float64] a);
    $mtd: "place_poles_kn"(LinearStateSpace sys, &$arr[cmplx-float64] desired, str method <- "YT", u32 maxiter <- 30) -> Result[Mat[float64], SignalsError];  # Kautsky-Nichols (KNV0, YT)
    $mtd: "freqresp"(LinearStateSpace sys, &$arr[float64] omega_rad) -> $arr[$arr[cmplx-float64]];
    $mtd: "dbode_response"(LinearStateSpace sys_discrete, &$arr[float64] omega_rad) -> SpectrumResult;
    $mtd: "pole_zero_map"(LinearStateSpace sys) -> ($arr[cmplx-float64] poles, $arr[cmplx-float64] zeros);   # zeros via the Rosenbrock generalised eigenproblem
}
```

### 7.2 Algorithms and accuracy

| Operation | Method |
| :--- | :--- |
| Exact ZOH discretisation | augmented matrix exponential $\exp\begin{pmatrix}A&B\\0&0\end{pmatrix}T=\begin{pmatrix}A_d&B_d\\0&I\end{pmatrix}$ using Padé[13/13] with scaling-and-squaring (Higham 2005; scaling chosen from $\|A\|_1$ against the $\theta_{13}=5.37$ threshold); error $\lesssim\varepsilon\|A T\|$ |
| FOH | augmented exponential on a 3-block matrix; output equals the triangle-hold equivalent |
| Bilinear | $A_d=(I-\tfrac T2A)^{-1}(I+\tfrac T2A)$ (+ pre-warp when `prewarp_hz > 0`) |
| CARE / DARE | real Schur / generalised Schur with ordered eigenvalue reordering (stable invariant subspace), solution $P=U_{21}U_{11}^{-1}$; refined with 2 Newton–Kleinman steps; requires $(A,B)$ stabilisable and $(Q^{1/2},A)$ detectable, otherwise `ERR_SIGNALS_RICCATI_NO_SOLUTION` |
| Lyapunov | Bartels–Stewart (real Schur) $O(n^3)$; returns `ERR_SIGNALS_SINGULAR_MATRIX` if $\lambda_i+\lambda_j=0$ for some pair |
| Controllability/observability | rank of the Kalman matrices by SVD with tolerance $n\,\sigma_1\varepsilon$ (numerically fragile above $n=10$; use the staircase form or Gramians for large $n$) |
| Balanced truncation | square-root method (Laub), $O(n^3)$; error bound $\|G-G_r\|_\infty\le2\sum_{i>r}\sigma_i$; requires a stable system, else `ERR_SIGNALS_UNSTABLE_IIR_POLE` |
| Pole placement | Ackermann for SISO (fragile for $n>5$), Kautsky–Nichols–Van Dooren robust method for MIMO; conjugate pairs must be supplied in pairs |
| `ss2tf` / `tf2ss` | Leverrier/Faddeev for $n\le10$ else via characteristic polynomial from Hessenberg; transfer functions of order above 20 are numerically unreliable in coefficient form |

### 7.3 Built state

`_base/math/signal/statespace.vtra` builds part of this section in `float64` over flat row major lists. It differs from the table above in method and bounds:

| Operation | As built |
| :--- | :--- |
| Matrix exponential | degree 13 diagonal approximant with scaling and squaring |
| Transfer conversion and poles | controllable companion form; trace recursion, at most 10 states |
| Discretisation | held input, ramp input, blended bilinear rule; no prewarping |
| Lyapunov equations and gramians | one linear system of $n^2$ unknowns, at most 24 states (not the Schur method) |
| Regulator and estimator | doubling iteration (discrete), matrix sign iteration (continuous); no cross weight $S$; an answer with a relative residual above $10^{-8}$ or an unstable closed loop is refused |
| Pole placement | single input only, at most 5 states |
| Rank | orthogonalisation with column pivoting (not singular values) |

Stability margins of section 10 are built for a single input single output loop (`margins.vtra`): crossovers on a logarithmic grid narrowed by bisection (pairs closer than the grid are not seen), infinite margins where there is none, and closed loop stability from the state matrix of the unity feedback loop instead of an encirclement count; no Nyquist contour is returned.

`reduction.vtra` adds partial fraction residues for distinct poles (coefficients highest power first, at most 20 poles), the zeros of one input output pair as roots of the transfer numerator (10 states; not the generalised eigenproblem) and balanced truncation by the square root method through symmetric eigendecompositions, which refuses a kept singular value below $10^{-6}$ of the largest.

Canonical forms other than the controllable one, residues in the delay form and for repeated poles, the zeros of multivariable systems and the `$stmac` bindings are not built.

---

# 8. NON-LINEAR STATE-SPACE, LOCALIZATION / LINEARIZATION & STATE MACHINES (`$std::signals::linearize`)

- Models arbitrary continuous ($\dot{x} = f(x, u, t)$, $y = h(x, u, t)$) and discrete ($x_{k+1} = f_d(x_k, u_k, k)$, $y_k = h_d(x_k, u_k, k)$) non-linear systems natively synchronized with `$stmac` (`non-finite continuous non-linear state systems` and switched `finite-state-machines` / `timed-automata` from [`state-machines.md`](../../conventions/state-machines.md)).
- Implements **5 Exact & Local Linearization ("Localization") Methods** converting non-linear state-space dynamics into linear or piecewise-linear state-space systems:

| Localization / Linearization Method | Mathematical Mechanism | Output Form | Best Domain of Validity |
| :--- | :--- | :--- | :--- |
| **1. Equilibrium Trim + Taylor Jacobian** (`linearize_taylor_jacobian`) | Solve $f(x^*,u^*)=0$; compute first-order partial derivatives $A=\frac{\partial f}{\partial x}, B=\frac{\partial f}{\partial u}, C=\frac{\partial h}{\partial x}, D=\frac{\partial h}{\partial u}$ around operating point $(x^*, u^*)$ via Forward Auto-Diff (`Dual64`) or Richardson Central Difference | `LinearStateSpace` $(\delta x, \delta u, \delta y)$ | Small perturbations $\delta x$ near equilibrium point $(x^*,u^*)$ (LQR/PID/Bode design) |
| **2. Piecewise-Linear / Gain-Scheduled Localization Mesh** (`GainScheduledMesh`) | Partition non-linear state/input operating domain into convex/grid cells $\{ (x_i^*, u_i^*) \}_{i=1}^K$; linearize each vertex into $(A_i, B_i, C_i, D_i)$ and blend continuously via **Takagi–Sugeno / Barycentric / RBF** weights $\sum w_i(\theta)(A_i x + B_i u + c_i)$ | `LinearParameterVarying` (LPV) / Switched `$stmac` | Full-envelope flight/robotics/engine control across wide operating regimes |
| **3. Exact Feedback Linearization via Lie Derivatives** (`feedback_linearize_lie`) | Differentiate $y = h(x)$ repeatedly along drift $f(x)$ & control $g(x)$ until relative degree $r$ ($L_g L_f^{r-1}h(x) \ne 0$); apply diffeomorphism $\zeta = \Phi(x)$ & control law $u = \frac{1}{L_g L_f^{r-1}h}(v - L_f^r h)$ | Exact global linear Brunovsky chain ($\dot{\zeta}_1 = \zeta_2, \dots, \dot{\zeta}_r = v$) | Smooth affine-in-control systems ($\dot{x}=f(x)+g(x)u$) across the *entire* controllable manifold |
| **4. Trajectory & Unscented Statistical Linearization** (`Ekf` / `Ukf`) | Linearize along time-varying trajectory $\hat{x}(t)$ (`EKF` time-varying $F_k, H_k$) or propagate $2n+1$ deterministic Sigma Points (`UKF`) + least-squares statistical linear regression | Time-Varying `LinearStateSpace` $[A(t), B(t), C(t), D(t)]$ | High-rate guidance, SLAM, battery SOC, non-differentiable dynamics (`UKF`) |
| **5. Describing Function Harmonic Linearization** (`DescribingFunction`) | Replace memoryless/hysteretic hard non-linearity $\psi(A\sin\omega t)$ by first-harmonic complex gain $N(A, \omega) = \frac{b_1 + j a_1}{A}$ | Quasi-linear amplitude-dependent block $N(A, \omega)$ | Limit-cycle prediction via $1 + G(j\omega)N(A) = 0$ on saturation/relay/backlash loops |

Built so far in `_base/math/signal/linearize.vtra`, for continuous systems given as two functions of state and input (no time argument): the linear model about a point by central differences with one extrapolation, with the derivative and output there (`linearize_at`); a damped least squares search for an equilibrium under a held input, which does not trim to a wanted output (`find_equilibrium`); the fixed step fourth order rule (`integrate_fixed_steps`); and the describing functions of the ideal relay, saturation, dead zone and relay with hysteresis. Dual number differentiation, meshes, Lie derivative linearisation, trajectory and sigma point filters, backlash and quantiser describing functions, adaptive integration, exponents and the `$stmac` bindings are not built.

```vetra
$enum: JacobianDiffMode      { AutoDiffDualNumber, RichardsonCentralDiff, ComplexStepDeriv, AnalyticalUser }
$enum: MeshBlendKernel       { MultiLinearGrid, BarycentricSimplex, TakagiSugenoGaussian, NearestCellHysteretic }
$enum: HardNonlinearityKind  { Saturation, Deadzone, RelayIdeal, RelayHysteresis, Backlash, UniformQuantizer }

$struct: NonlinearStateSpace {
    Fn[$arr[float64](&$arr[float64], &$arr[float64], float64)] f_dynamics; # dx/dt or x[k+1]
    Fn[$arr[float64](&$arr[float64], &$arr[float64], float64)] h_output;   # y = h(x, u, t)
    u32 num_states_n;
    u32 num_inputs_m;
    u32 num_outputs_p;
    bool is_discrete;
    float64 sample_period_Ts;
    Option[Fn[$arr[float64](&$arr[float64])]] g_control_affine; # Optional g(x) when dx/dt = f(x) + g(x)u
}

$struct: OperatingPoint {
    $arr[float64] x_star;                   # Equilibrium / trim state vector
    $arr[float64] u_star;                   # Trim input vector
    $arr[float64] y_star;                   # Trim output vector
    $arr[float64] f_residual;               # ||f(x*, u*)|| -> ~0
    bool converged;
}

$struct: LocalCellModel {
    $arr[float64] center_sched_param;       # Scheduling vector theta = rho(x, u)
    OperatingPoint op;
    LinearStateSpace lti_delta;             # Delta model (A_i, B_i, C_i, D_i)
    $arr[float64] affine_offset_c;          # f(x*, u*) - A_i x* - B_i u* (non-zero off true equilibrium!)
}

$cls: "GainScheduledMesh" {                 # Multi-model Piecewise-Linear / LPV localization engine
    $field: $list[LocalCellModel] cells;
    $field: MeshBlendKernel blend_kernel;
    $mtd: "build_grid"(NonlinearStateSpace nl, &$arr[$arr[float64]] x_grid_axes, &$arr[float64] u_nominal) -> GainScheduledMesh;
    $mtd: "query_interpolated_lti"(&$arr[float64] sched_theta) -> (LinearStateSpace blended_lti, $arr[float64] offset_c);
    $mtd: "synthesize_gain_scheduled_lqr"(Mat[float64] Q, Mat[float64] R) -> $list[Mat[float64]];
    $mtd: "export_hybrid_stmac"($string sm_name) -> $stmac; # Each local cell maps to a switched $state_* struct!
}

$struct: LieLinearizationResult {
    u32 relative_degree_r;
    bool is_exact_full_state;               # true iff r == num_states_n
    bool involution_holds;                  # Frobenius theorem check on distribution span{g, ad_f g, ...}
    $fn:"to_canonical_zeta"(&$arr[float64] x) -> $arr[float64];
    $fn:"control_law"(&$arr[float64] x, &$arr[float64] virtual_input_v) -> $arr[float64];
}

$cls: "NonlinearLocalizer" {
    $mtd: "find_operating_point"(NonlinearStateSpace nl, &$arr[float64] x_init, &$arr[float64] u_init, float64 t <- 0.0, float64 tol <- 1e-10) -> OperatingPoint;
    $mtd: "linearize_taylor_jacobian"(NonlinearStateSpace nl, OperatingPoint op, float64 t <- 0.0, JacobianDiffMode mode <- JacobianDiffMode::AutoDiffDualNumber) -> LinearStateSpace;
    $mtd: "linearize_along_trajectory"(NonlinearStateSpace nl, &$arr[$arr[float64]] x_traj, &$arr[$arr[float64]] u_traj, float64 dt) -> $list[LinearStateSpace];
    $mtd: "feedback_linearize_lie"(NonlinearStateSpace nl_affine, &$arr[float64] x_point) -> LieLinearizationResult;
    $mtd: "describing_function"(HardNonlinearityKind kind, float64 amplitude_A, float64 param1, float64 param2 <- 0.0) -> cmplx-float64;
    $mtd: "bind_nonlinear_stmac"(NonlinearStateSpace nl, $string sm_name) -> $stmac; # Binds to non-finite continuous non-linear state systems
    $mtd: "simulate"(NonlinearStateSpace nl, &$arr[float64] x0, Fn[$arr[float64](float64, &$arr[float64])] u_of_t, Arr[float64:2] t_span, OdeMethod method <- OdeMethod::Dopri5, float64 rtol <- 1e-8, float64 atol <- 1e-10) -> Result[($arr[float64] t, $arr[$arr[float64]] x), SignalsError];
    $mtd: "lyapunov_exponent_max"(NonlinearStateSpace nl, &$arr[float64] x0, float64 horizon, float64 dt <- 1e-2) -> Result[float64, SignalsError];     # Benettin QR-free two-trajectory estimate
}
```

### 8.1 Algorithm and validity notes

| Method | Details, failure modes and accuracy |
| :--- | :--- |
| Trim (`find_operating_point`) | Levenberg–Marquardt on $F(x,u)=[f(x,u);\,h(x,u)-y_{target}]$ with analytic/dual-number Jacobian; trust-region start $\lambda=10^{-3}$; converged when $\|f\|_\infty<\text{tol}$ and step $<10^{-12}$. Failure -> `ERR_SIGNALS_NONCONVERGENT_TRIM_POINT` (e.g. the upright pendulum from $\theta_0=0$ converges to the *hanging* equilibrium; seed near $\pi$) |
| Taylor Jacobian | Dual-number forward AD is exact to rounding; Richardson central difference uses $h=\varepsilon^{1/3}\max(1,|x|)$ with 2 extrapolation levels (error $O(h^4)$); complex-step requires analytic $f$ in a neighbourhood (no `abs`, no branching) and is $O(\varepsilon)$ accurate |
| LPV mesh | multilinear/barycentric blending preserves the affine terms $c_i$ so the blended model is exact at every vertex; Takagi–Sugeno Gaussian weights are normalised to partition of unity; stability of the interpolated family is *not* guaranteed -- `synthesize_gain_scheduled_lqr` checks each vertex Riccati solution and warns with `lyapunov_common_found: false` when no common quadratic Lyapunov function is found by the LMI test (`$std::advmath::optimize` SDP) |
| Lie feedback linearisation | symbolic-free: iterated Lie derivatives by nested forward AD ($r\le 6$); requires relative degree defined at `x_point` ($L_gL_f^{r-1}h\neq0$, tolerance $10^{-10}$); `involution_holds=false` -> only partial (input-output) linearisation, zero dynamics must be checked by the caller |
| EKF/UKF | EKF: $F_k=\partial f/\partial x$ at $\hat x_{k|k}$, covariance by Joseph form for positive definiteness; UKF: scaled sigma points $\lambda=\alpha^2(n+\kappa)-n$, weights $W_0^m=\lambda/(n+\lambda)$, $W_0^c=W_0^m+1-\alpha^2+\beta$; Cholesky failure on $P$ -> automatic jitter $10^{-9}\operatorname{tr}P$ then `ERR_SIGNALS_SINGULAR_MATRIX` |
| Describing function | closed forms: ideal relay amplitude $M$: $N(A)=4M/(\pi A)$; saturation (slope $k$, limit $\delta$, $A>\delta$): $N(A)=\frac{2k}{\pi}\bigl[\arcsin\frac\delta A+\frac\delta A\sqrt{1-(\delta/A)^2}\bigr]$; dead zone $\pm\delta$: $N(A)=k-\text{saturation form}$; relay with hysteresis $h$: $N(A)=\frac{4M}{\pi A}\bigl(\sqrt{1-(h/A)^2}-j\frac hA\bigr)$; backlash/quantiser by numeric first-harmonic integral (64-point trapezoid on one period, exact for band-limited periodic) |

---

# 9. ADCs, DACs & MIXED-SIGNAL CONVERSION (`$std::signals::converters`)

- Models both **ideal and physically impaired mixed-signal converters** (quantization, RPDF/TPDF dither, ΔΣ noise shaping, DNL/INL transfer tables, offset/gain drift, aperture clock jitter, DAC `ZOH` $\text{sinc}(fT_s)$ roll-off + compensating pre-emphasis FIR, slewing/settling glitches) and bridges live hardware DMA capture/playback through [`$std::bus`](../systems/std-bus-library.md).

```vetra
$enum: AdcArchitecture { IdealQuantizer, SuccessiveApproxSAR, SigmaDeltaModulator, PipelineAdc, FlashAdc, DualSlopeAdc }
$enum: DacArchitecture { IdealZOH, R2RLadder, CurrentSteering, SigmaDeltaDac, PwmDac, FirstOrderHoldDac }
$enum: QuantizerMode   { MidTread, MidRise }
$enum: DitherType      { None, RectangularRPDF, TriangularTPDF, HighPassShapedTPDF }

$struct: AdcSpec {
    AdcArchitecture arch;
    u8 resolution_bits_N;                   # 4..32 bits (LSB = (v_max - v_min) / 2^N)
    float64 v_ref_min;
    float64 v_ref_max;
    float64 sample_rate_hz;
    u32 oversampling_ratio_osr;             # > 1 for Sigma-Delta; boosts SQNR by +10*log10(OSR) + 6.02*order*log2(OSR) dB
    u8 sigma_delta_order;                   # 1st..5th order NTF (1 - z^-1)^L noise shaping
    QuantizerMode quantizer;
    DitherType dither;
    float64 offset_lsb;
    float64 gain_error_ppm;
    float64 aperture_jitter_rms_sec;        # Thermal/PLL clock jitter causing SNR_jitter = -20*log10(2*pi*f_in*t_rms)
    $arr[float64] dnl_lsb_lut;              # Differential Non-Linearity code table (empty => ideal)
}

$struct: ConverterMetrics {
    float64 sqnr_ideal_db;                  # 6.02*N + 1.76 dB (+ OSR shaping bonus)
    float64 snr_db;                         # Signal-to-Noise Ratio (excluding harmonics)
    float64 sinad_db;                       # Signal-to-Noise-and-Distortion Ratio
    float64 enob_bits;                      # (SINAD - 1.76) / 6.02
    float64 thd_db;                         # Total Harmonic Distortion
    float64 sfdr_dbc;                       # Spurious-Free Dynamic Range
    float64 max_dnl_lsb;
    float64 max_inl_lsb;
}

$cls: "AdcModel" {
    $field: AdcSpec spec;
    $fn:"quantize_codes"(&$arr[float64] analog_samples) -> $arr[i32];
    $fn:"quantize_volts"(&$arr[float64] analog_samples) -> $arr[float64];
    $fn:"sample_continuous_with_jitter"(ContinuousSignal vin_t, float64 t_start, u64 count) -> $arr[float64];
    $fn:"measure_ieee1241"(&$arr[float64] sine_capture, float64 fs_hz) -> ConverterMetrics;
    $fn:"bind_bus_dma_capture"($string bus_spi_or_i2s_dev, u32 ring_frames) -> $pl;
}

$cls: "DacModel" {
    $field: DacArchitecture arch;
    $field: u8 resolution_bits_N;
    $field: float64 v_ref_min;
    $field: float64 v_ref_max;
    $field: float64 sample_rate_hz;
    $field: float64 slew_rate_v_per_us;
    $field: float64 settling_time_ns;

    $fn:"reconstruct_analog"(&$arr[i32] codes, u32 analog_oversample <- 16) -> $arr[float64];
    $fn:"design_zoh_sinc_compensator"(u32 fir_taps <- 31, float64 passband_max_ratio <- 0.45) -> FirFilter; # Compensates 1/sinc(f*Ts) droop!
    $fn:"bind_bus_dma_playback"($string bus_i2s_or_spi_dev, $pl input_stream) -> void;
}

$cls: "ConverterAnalysis" {
    $mtd: "sigma_delta_modulate"(&$arr[float64] x_norm, u8 order, u32 osr, bool one_bit <- true) -> Result[$arr[float64], SignalsError];       # error-feedback / CIFB, |x| < ~0.7 for stability at order 3+
    $mtd: "ntf_cifb"(u8 order, u32 osr, bool optimised_zeros <- true) -> Result[ZpkFilter, SignalsError];                                       # Schreier toolbox style synthesizeNTF
    $mtd: "inl_dnl_from_histogram"(&$arr[i32] codes_from_sine, u8 bits) -> (Mat[float64] dnl_lsb, Mat[float64] inl_lsb);                       # IEEE 1241 sine-histogram test
    $mtd: "sine_fit_4param"(&$arr[float64] samples, float64 fs, float64 f_guess, u32 maxiter <- 20) -> Result[(float64 amp, float64 freq, float64 phase, float64 offset, float64 rms_residual), SignalsError];   # IEEE 1057/1241
    $mtd: "snr_jitter_db"(float64 f_in_hz, float64 sigma_t_s) -> float64;                      # -20 log10(2 pi f sigma_t)
    $mtd: "sqnr_db"(u8 bits, float64 backoff_db <- 0.0) -> float64;                            # 6.02 N + 1.76 - backoff
    $mtd: "noise_shaping_bonus_db"(u8 order, u32 osr) -> float64;                              # 10 log10((2L+1)/pi^(2L)) + (20L+10) log10(OSR)
    $mtd: "dac_glitch_energy"(&$arr[i32] codes, float64 glitch_pvs_per_msb) -> float64;
}
```

Built (`_base/math/signal/{conversion,measurement}.vtra`): the relations of 9.1, uniform quantisation with and without triangular dither (caller supplied source), step errors from transition levels, sine fits with known and unknown frequency, capture ratios by joint least squares (harmonics 2 to 6; no windowed treatment of non coherent captures beyond the fit), linearity from the code histogram of a sine, one bit noise shaping of order one and two. The converter model classes with their impairments, higher order and optimised noise transfer functions, reconstruction, glitch energy and the bus bindings are not built.

### 9.1 Converter relations (numbers used by tests)

| Quantity | Formula | Example |
| :--- | :--- | :--- |
| Ideal SQNR (full-scale sine) | $6.02N+1.76$ dB | 16-bit: 98.08 dB |
| ENOB | $(\text{SINAD}-1.76)/6.02$ | SINAD 90 dB -> 14.66 bits |
| Jitter-limited SNR | $-20\log_{10}(2\pi f_{in}\sigma_t)$ | 1 kHz, 180 fs: 139.0 dB (no practical limit); 100 MHz, 1 ps: 64.0 dB |
| Oversampling gain (no shaping) | $10\log_{10}OSR$ | OSR 64: +18.06 dB |
| $L$-th order shaping | extra $10\log_{10}\frac{2L+1}{\pi^{2L}}+(20L+10)\log_{10}OSR$ | $L=2$, OSR 64: +85.2 dB total above 1-bit (before the 1.76 term) |
| ZOH droop | $20\log_{10}|\operatorname{sinc}(f/f_s)|$ | -3.92 dB at $f_s/2$; -0.91 dB at $0.25f_s$ |
| Dither | TPDF: $\pm1$ LSB peak, 2 LSB$^2$/12 added variance ($\sigma^2=\text{LSB}^2/4$ total with RPDF component) | removes quantisation-noise modulation (signal-correlated distortion) at +4.77 dB noise |

Quantiser conventions: `MidTread` has a code at zero (odd number of levels around 0 for symmetric ranges; used for audio), `MidRise` has a transition at zero. Codes are two's-complement `i32`; out-of-range input saturates (and sets the `clipped` flag in the capture frame, no error). `measure_ieee1241` requires $\ge 4$ coherent cycles and a sine fit residual-based SINAD: non-coherent captures are windowed with Blackman–Harris and the leakage is reported.

---

# 10. FREQUENCY SPECTRUM, PSD & SYSTEM RESPONSE ANALYZERS (`$std::signals::spectrum` & `adaptive`)

- Completes the end-to-end measurement & adaptive DSP suite: non-parametric and parametric Power Spectral Density (`Periodogram`, `Welch`, `Bartlett`, `Multitaper DPSS`, `Burg`, `Yule–Walker`, `MUSIC`), Cross-Spectral Density & Coherence, STFT Waterfall/Spectrogram, Octave/Bark/Mel perceptual bands, `THD` / `THD+N` / `IP3` nonlinear RF/audio metrics, **Bode / Nyquist / Nichols / Pole-Zero** stability margins (`GainMargin`, `PhaseMargin`, crossover frequencies), and Online Adaptive Filters (`LMS`, `NLMS`, `RLS`, `KalmanFilter`, `ExtendedKalmanFilter`, `UnscentedKalmanFilter`).

```vetra
$enum: PsdMethod      { Periodogram, WelchOverlapped, BartlettAveraged, MultitaperDPSS, BurgAR, YuleWalkerAR, MusicSubspace }
$enum: PsdScaling     { DensityV2PerHz, SpectrumV2Rms, DbfsLog, Dbm50Ohm }

$struct: SpectrumResult {
    $arr[float64] freqs_hz;
    $arr[float64] magnitude;
    $arr[float64] phase_unwrapped_rad;
    $arr[float64] group_delay_sec;
    PsdScaling scaling;
}

$struct: StabilityMargins {
    float64 gain_margin_db;
    float64 phase_margin_deg;
    float64 phase_crossover_hz;             # Frequency where angle(L) == -180 deg
    float64 gain_crossover_hz;              # Frequency where |L| == 0 dB
    float64 delay_margin_sec;
    bool is_closed_loop_stable;             # Nyquist encirclement criterion verified
}

$cls: "SpectrumAnalyzer" {
    $mtd: "psd"(&$arr[float64] x, float64 fs_hz, PsdMethod method <- PsdMethod::WelchOverlapped, u32 nfft <- 4096, float64 overlap <- 0.5, WindowKind win <- WindowKind::Hann, PsdScaling scale <- PsdScaling::DbfsLog) -> SpectrumResult;
    $mtd: "csd_and_coherence"(&$arr[float64] x, &$arr[float64] y, float64 fs_hz, u32 nfft <- 2048) -> ($arr[float64] freqs_hz, $arr[cmplx-float64] Pxy, $arr[float64] coh_sq);
    $mtd: "spectrogram"(&$arr[float64] x, float64 fs_hz, u32 win_len, u32 hop_len, WindowKind win <- WindowKind::Hann) -> ($arr[float64] times, $arr[float64] freqs, Mat[float64] mag_db);
    $mtd: "harmonic_distortion_metrics"(&$arr[float64] x, float64 fs_hz, u32 max_harmonics <- 7) -> ConverterMetrics;
    $mtd: "bode_sos"(SosCascade sys, &$arr[float64] freqs_hz) -> SpectrumResult;
    $mtd: "bode_statespace"(LinearStateSpace sys, &$arr[float64] omega_rad, u32 in_idx <- 0, u32 out_idx <- 0) -> SpectrumResult;
    $mtd: "nyquist_and_margins"(LinearStateSpace open_loop, &$arr[float64] omega_rad) -> ($arr[cmplx-float64] contour, StabilityMargins margins);
}

$cls: "AdaptiveFilterSuite" {
    $mtd: "lms_step"(float64 x_in, float64 d_desired, &mut $arr[float64] weights, &mut $arr[float64] delay_buf, float64 mu_step) -> (float64 y_out, float64 err);
    $mtd: "nlms_step"(float64 x_in, float64 d_desired, &mut $arr[float64] weights, &mut $arr[float64] delay_buf, float64 mu_step, float64 eps <- 1e-6) -> (float64 y_out, float64 err);
    $mtd: "rls_step"(float64 x_in, float64 d_desired, &mut $arr[float64] weights, &mut Mat[float64] P_inv_cov, &mut $arr[float64] delay_buf, float64 lambda_forget <- 0.995) -> (float64 y_out, float64 err);
    $mtd: "ekf_predict_update"(&mut $arr[float64] x_hat, &mut Mat[float64] P, NonlinearStateSpace sys, &$arr[float64] u, &$arr[float64] z_meas, Mat[float64] Q, Mat[float64] R) -> void;
    $mtd: "ukf_predict_update"(&mut $arr[float64] x_hat, &mut Mat[float64] P, NonlinearStateSpace sys, &$arr[float64] u, &$arr[float64] z_meas, Mat[float64] Q, Mat[float64] R, float64 alpha <- 1e-3, float64 beta <- 2.0) -> void;
    $mtd: "kalman_predict_update"(&mut $arr[float64] x_hat, &mut Mat[float64] P, &LinearStateSpace sys, &$arr[float64] u, &$arr[float64] z_meas, &Mat[float64] Q, &Mat[float64] R) -> Result[$void, SignalsError];   # Joseph form
    $mtd: "rls_lattice_step"(float64 x_in, float64 d_desired, &mut $arr[float64] kappa_f, &mut $arr[float64] kappa_b, float64 lambda_forget <- 0.99) -> (float64 y_out, float64 err);
    $mtd: "apa_step"(float64 x_in, float64 d_desired, &mut $arr[float64] weights, &mut Mat[float64] x_hist, float64 mu <- 0.5, u32 order <- 4, float64 delta <- 1e-3) -> (float64 y_out, float64 err);   # affine projection
    $mtd: "pbfdaf_step"(&$arr[float64] far_end_block, &$arr[float64] mic_block, &mut $arr[$arr[cmplx-float64]] W, float64 mu <- 0.5) -> $arr[float64];   # partitioned-block frequency-domain AEC
    $mtd: "psd_async"(&$arr[float64] x, float64 fs_hz, PsdMethod method, u32 nfft, float64 overlap, WindowKind win) -> $handle[Result[SpectrumResult, SignalsError]];
    $mtd: "spectrogram_async"(&$arr[float64] x, float64 fs_hz, u32 win_len, u32 hop_len, WindowKind win) -> $handle[Result[($arr[float64] times, $arr[float64] freqs, Mat[float64] mag_db), SignalsError]];
}

$cls: "ParametricSpectrum" {
    $mtd: "burg"(&$arr[float64] x, u32 order) -> Result[($arr[float64] a, float64 e_var), SignalsError];                   # AR coefficients, a[0] = 1, stable by construction (|k| < 1)
    $mtd: "yule_walker"(&$arr[float64] x, u32 order, bool unbiased <- false) -> Result[($arr[float64] a, float64 e_var), SignalsError];   # Levinson-Durbin
    $mtd: "levinson"(&$arr[float64] r, u32 order) -> Result[($arr[float64] a, float64 e_var, $arr[float64] reflection), SignalsError];
    $mtd: "lpc"(&$arr[float64] x, u32 order) -> Result[$arr[float64], SignalsError];
    $mtd: "ar_psd"(&$arr[float64] a, float64 e_var, u32 nfft, float64 fs_hz) -> SpectrumResult;
    $mtd: "music"(&$arr[float64] x, u32 num_sinusoids, u32 subspace_dim <- 0, u32 nfft <- 4096) -> Result[SpectrumResult, SignalsError];
    $mtd: "root_music"(&$arr[float64] x, u32 num_sinusoids, u32 subspace_dim <- 0, float64 fs_hz <- 1.0) -> Result[$arr[float64], SignalsError];
    $mtd: "esprit"(&$arr[float64] x, u32 num_sinusoids, u32 subspace_dim <- 0, float64 fs_hz <- 1.0) -> Result[$arr[float64], SignalsError];
    $mtd: "multitaper_psd"(&$arr[float64] x, float64 fs_hz, float64 nw <- 4.0, u32 k <- 7, bool adaptive <- false) -> SpectrumResult;          # DPSS tapers with Thomson adaptive weights optional
    $mtd: "cepstrum_real"(&$arr[float64] x) -> $arr[float64];                                                                                  # c = IFFT(log|FFT(x)|)
    $mtd: "cepstrum_complex"(&$arr[float64] x) -> Result[($arr[float64] c, i32 delay_samples), SignalsError];                                  # with unwrapped phase and linear-phase removal
}
```

The multitaper estimate is built in `_base/math/signal/multitaper.vtra`: concentrated tapers from their tridiagonal matrix (bisection and inverse iteration) and the plain average of the tapered periodograms; adaptive weighting, concentration ratios and confidence bounds are not built, and neither is the subspace estimate.

### 10.1 Spectrum estimation conventions

| Quantity | Definition / default |
| :--- | :--- |
| One-sided density scaling | $S_{xx}(f)=\frac{2|X_k|^2}{f_s\sum w^2}$ (V²/Hz), DC and Nyquist bins not doubled; `SpectrumV2Rms` scaling uses $|X_k|^2/(\sum w)^2\cdot 2$ so a full-scale sine of amplitude $A$ reads $A^2/2$ |
| Welch | segments of `nfft` with `overlap` (default 0.5), windowed, detrended (`constant` default), averaged; variance reduction $\approx K_{eff}=K/(1+2\rho^2)$ for Hann at 50% overlap; confidence intervals via $\chi^2_{2K}$ available through `psd_ci` |
| Coherence | $C_{xy}(f)=|P_{xy}|^2/(P_{xx}P_{yy})\in[0,1]$; undefined (returned as 0) when a single segment is available (one segment gives coherence 1 identically; the API requires at least 2 segments) |
| Multitaper | $K\le2NW-1$ tapers; default $NW=4$, $K=7$; frequency resolution $\pm NW/(N\Delta t)$ |
| Burg AR | order selection helpers `aic`, `bic`, `fpe`, `cat`; the AR PSD is $e/(f_s|A(e^{j\omega})|^2)$ |
| MUSIC | pseudospectrum $1/\|E_n^H\mathbf a(\omega)\|^2$; `subspace_dim` 0 -> $\max(3\cdot\text{num_sinusoids},\ \lceil N/3\rceil)$ covariance size |
| Stability margins | gain margin $=-20\log_{10}|L(j\omega_{180})|$, phase margin $=180^\circ+\angle L(j\omega_{gc})$; reported `+Inf` when no crossover exists; closed-loop stability from the Nyquist encirclement count $Z=N+P$ with the contour indented around open-loop $j\omega$ poles |
| Bode phase unwrapping | by tolerance $\pi$ on the dense grid; group delay $-d\phi/d\omega$ by central difference on the unwrapped phase, or analytically from the filter coefficients ($\operatorname{Re}\{(\sum n\,b_ne^{-j\omega n})/(\sum b_ne^{-j\omega n})\}$) |

---

# 10A. ADDITIONAL SIGNAL-PROCESSING ALGORITHMS (new; upstream: `scipy.signal`, MATLAB Signal Processing Toolbox, `liquid-dsp`, CMSIS-DSP, GNU Radio)

## 10A.1 `lfilter`/`sosfilt` with explicit state, LTI simulation and misc. utilities

```vetra
$cls: "SignalToolbox" {
    $mtd: "lfilter"(&TransferFunctionFilter tf, &$arr[float64] x, Option[&$arr[float64]] zi <- None) -> Result[($arr[float64] y, $arr[float64] zf), SignalsError];   # direct form II transposed, O(N*max(na,nb))
    $mtd: "lfilter_zi"(&TransferFunctionFilter tf) -> Result[$arr[float64], SignalsError];     # steady-state initial conditions for a unit step
    $mtd: "lfiltic"(&$arr[float64] b, &$arr[float64] a, &$arr[float64] y_past, Option[&$arr[float64]] x_past <- None) -> $arr[float64];
    $mtd: "sosfilt"(&SosCascade sos, &$arr[float64] x, Option[&Mat[float64]] zi <- None) -> ($arr[float64] y, Mat[float64] zf);
    $mtd: "sosfilt_zi"(&SosCascade sos) -> Mat[float64];
    $mtd: "sosfiltfilt"(&SosCascade sos, &$arr[float64] x, PaddingMode pad <- PaddingMode::ReflectOdd, Option[u32] padlen <- None) -> Result[$arr[float64], SignalsError];
    $mtd: "hilbert"(&$arr[float64] x, Option[u32] n <- None) -> $arr[cmplx-float64];            # analytic signal via one-sided FFT
    $mtd: "envelope"(&$arr[float64] x, Option[&$arr[float64]] bp_in <- None, bool residual <- false) -> $arr[float64];    # |hilbert(x)| (scipy.signal.envelope)
    $mtd: "instantaneous_frequency"(&$arr[float64] x, float64 fs) -> $arr[float64];            # d(unwrap(angle(hilbert))) / (2 pi dt)
    $mtd: "detrend"(&$arr[float64] x, u8 order <- 1) -> $arr[float64];                          # polynomial least-squares removal (order 0 = mean)
    $mtd: "unwrap_phase"(&$arr[float64] phase, float64 discont <- 3.14159265358979) -> $arr[float64];
    $mtd: "cwt_ricker"(&$arr[float64] x, &$arr[float64] widths) -> Mat[float64];
    $mtd: "cwt_morlet2"(&$arr[float64] x, &$arr[float64] scales, float64 w0 <- 5.0) -> Mat[cmplx-float64];
    $mtd: "ricker"(u32 points, float64 a) -> $arr[float64];                                      # Mexican hat
    $mtd: "morlet2"(u32 m, float64 s, float64 w <- 5.0) -> $arr[cmplx-float64];
    $mtd: "qmf_daub"(u32 p) -> Result[$arr[float64], SignalsError];                              # Daubechies D_p low-pass analysis filter
    $mtd: "dwt"(&$arr[float64] x, &$arr[float64] lo, &$arr[float64] hi, PaddingMode mode <- PaddingMode::ReflectSymmetric) -> ($arr[float64] approx, $arr[float64] detail);
    $mtd: "idwt"(&$arr[float64] approx, &$arr[float64] detail, &$arr[float64] lo, &$arr[float64] hi) -> $arr[float64];
    $mtd: "find_peaks"(&$arr[float64] x, PeakOptions opts <- PeakOptions{}) -> PeakResult;
    $mtd: "peak_prominences"(&$arr[float64] x, &$arr[u32] peaks, Option[u32] wlen <- None) -> ($arr[float64] prom, $arr[u32] left_base, $arr[u32] right_base);
    $mtd: "peak_widths"(&$arr[float64] x, &$arr[u32] peaks, float64 rel_height <- 0.5) -> ($arr[float64] widths, $arr[float64] heights, $arr[float64] left_ips, $arr[float64] right_ips);
    $mtd: "argrelextrema"(&$arr[float64] x, bool maxima <- true, u32 order <- 1) -> $arr[u32];
    $mtd: "vectorstrength"(&$arr[float64] events, float64 period) -> (float64 strength, float64 phase);
}

$struct: PeakOptions {
    Option[float64] height_min; Option[float64] height_max;
    Option[u32] distance;                  # minimum samples between peaks (greedy by height)
    Option[float64] prominence_min;
    Option[float64] width_min;
    Option[float64] threshold_min;
    float64 plateau_size_min <- 1.0;
}
$struct: PeakResult { $arr[u32] peaks; $arr[float64] heights; $arr[float64] prominences; $arr[float64] widths; }
$enum: OdeMethod { Rk4Fixed, Dopri5, Rodas, BdfVariable }    # re-exported selection of $std::advmath::diff_eq integrators
```

Rules: `lfilter` returns the final state `zf` so chunked processing is bit-identical to one-shot processing; `sosfilt` state is `(sections x 2)`. `hilbert` zeroes negative-frequency bins, doubles positive ones, leaves DC/Nyquist; accurate for band-limited periodic signals (edge effects otherwise). `find_peaks` follows SciPy's plateau handling (a flat peak reports the middle sample, left-rounded) and applies conditions in the order height -> threshold -> distance -> prominence -> width. `cwt_ricker` wavelet: $\psi(t)=\frac{2}{\sqrt{3a}\pi^{1/4}}(1-(t/a)^2)e^{-t^2/2a^2}$. Wavelet transforms use direct convolution (`oaconvolve` for width above 64 samples).

## 10A.2 Waveform generators (beyond Section 1)

`SignalGen` additionally provides `square(duty)`, `sawtooth(width)`, `gausspulse(fc, bw, bwr)`, `sweep_poly(coeffs)`, `max_len_seq(nbits, state, length)` (maximal-length LFSR taps from the primitive-polynomial table up to 32 bits; period $2^n-1$), `chirp_quadratic`, `chirp_hyperbolic`, `pulse_train`, `sinc_pulse`, `white_noise_gaussian(seed)` and `brown_noise`. All take an explicit seed (no global RNG state) and are deterministic across targets.

Built (`_base/math/signal/sources.vtra`): square, sawtooth, gaussian pulse (in phase part), polynomial and hyperbolic sweeps, pulse train, sinc pulse, tone sum with quadratic starting phases, normal, walk and coloured noise (power falling with the frequency to an exponent, shaped in the frequency domain) drawn through a caller supplied source of fractions (not a seed argument). The system property report is not built.

## 10A.3 Numerically controlled oscillator, PLL, AGC (liquid-dsp / GNU Radio parity)

```vetra
$cls: "Nco" {
    $field: u32 phase_acc;                  # 32-bit phase accumulator, frequency resolution fs/2^32
    $field: u32 phase_inc;
    $mtd: "new"(float64 freq_hz, float64 fs) -> Result[Nco, SignalsError];
    $mtd: "step"() -> cmplx-float64;                 # one sample of exp(j*phase), 2^12-entry table + linear interpolation (SFDR about 100 dBc), O(1), no allocation
    $mtd: "adjust_frequency"(float64 delta_hz) -> void;
}

$cls: "PllSecondOrder" {                   # type-II loop with proportional + integral filter
    $mtd: "new"(float64 loop_bw_norm, float64 damping <- 0.7071) -> Result[PllSecondOrder, SignalsError];     # alpha = 4*zeta*bw/(1+2*zeta*bw+bw^2) form
    $mtd: "step"(cmplx-float64 sample) -> (cmplx-float64 corrected, float64 phase_error);
    $mtd: "locked"() -> bool;
}

$cls: "Agc" {
    $mtd: "new"(float64 target_rms, float64 attack_tc_samples, float64 decay_tc_samples) -> Agc;
    $mtd: "step"(cmplx-float64 x) -> cmplx-float64;
}
```

PLL linear model: $\omega_n=\text{loop\_bw}\cdot\ldots$; the normalised loop bandwidth must satisfy `0 < bw < 0.5`, else `ERR_SIGNALS_INVALID_PARAMETER`. All three are `COMPUTE`, real-time safe, with state in the object (single owner per channel).

Built (`_base/math/signal/loops.vtra`): the oscillator evaluates the sine directly (no table), the loop takes its bandwidth in radians per sample and reports lock when the smoothed error magnitude stays below 0.1 rad after 100 samples, the gain control limits its gain to $10^6$. Wavelets of 10A.1 (`wavelets.vtra`): both transforms by direct convolution, orthogonal analysis filters up to 10 vanishing moments, one level of split and join with periodic extension only.

## 10A.4 Pulse shaping / digital communications filters

`FirDesigner::raised_cosine` (root or full), `gaussian_fir`, `matched_filter`, and `ZpkFilter`-based `Bessel` are provided; symbol timing recovery (Gardner/Mueller–Müller) and Costas loops are composed from `PllSecondOrder` and `farrow_fractional_delay` and are documented in [`../net/std-net-library.md`](../net/std-net-library.md) where applicable (not duplicated here).

## 10A.5 Spline filters and smoothing (scipy.signal bspline family)

`cspline1d`, `qspline1d` (cubic/quadratic B-spline coefficient filters via the symmetric IIR recursion with pole $z_1=-2+\sqrt3$), `cspline1d_eval`, `gauss_spline`, `bspline(x, n)`, `spline_filter`, `symiirorder1/2`; each is a `COMPUTE` kernel with mirror-symmetric boundary conditions and relative error $\le10^{-12}$ in the interior.

## 10A.6 Short-time Fourier analysis

`stft`/`istft`/`ShortTimeFFT` and `czt`/`zoom_fft` live in [`std-transforms-library.md`](std-transforms-library.md); `WindowSuite::check_cola/check_nola` here validate the window/hop pair that `istft` requires (perfect reconstruction needs NOLA: $\sum_m w^2[n-mH]>10^{-10}$ for all $n$).

## 10A.7 Fixed-point and `float32` kernels (CMSIS-DSP parity)

| Kernel | Types | Notes |
| :--- | :--- | :--- |
| `SosCascadeQ15`, `SosCascadeQ31` | Q15/Q31 coefficients, 64-bit (Q31) or 32-bit (Q15) accumulators, post-shift per cascade | coefficients scaled by $2^{-s}$ so $|b|,|a|<1$ with the shift $s$ stored in the object; saturating arithmetic (no wrap); overflow count readable via `overflow_events()` |
| `FirFilterQ15/Q31/F32` | symmetric-folded | $O(N/2)$ multiplies |
| `NlmsQ31`, `RlsF32` | | step-size in Q31 |
| `FftQ15` (via transforms) | radix-4 with per-stage 1/4 scaling | SQNR about $6.02N-6-\ldots$ dB, consult the transforms doc |
| float32 variants | `*F32` classes share the interface of the `float64` versions | results differ from `float64` beyond $10^{-6}$ relative; designs are always computed in `float64` then rounded |

---

# 11. PIPELINE STATE MACHINE (`$stmac`), `$export` & END-TO-END WORKED EXAMPLES

## 11.1 Mixed-Signal & Non-Linear DSP Orchestration State Machine (`signal_acquisition_dsp_pipeline_fsm`)
- **CRITICAL INVARIANT**: Every individual state inside `$stmac` is explicitly declared as its own `$struct: $state_*`.

```vetra
$struct: $state_adc_idle               { u32 active_channel_mask; float64 sample_rate_hz; bool bus_dma_ready; }
$struct: $state_adc_capture_dma        { u64 ring_seq_id; u32 frame_samples; float64 peak_v_observed; }
$struct: $state_antialias_decimate     { u32 decim_factor_M; u32 nyquist_zone_k; bool alias_guard_ok; }
$struct: $state_sos_iir_fir_filter     { u32 sos_stage_count; u32 fir_tap_count; float64 max_state_mag; }
$struct: $state_nonlinear_trim_linearize { u32 active_mesh_cell; float64 sched_param_theta; bool jacobian_valid; }
$struct: $state_spectrum_welch_eval    { u32 fft_size_N; float64 measured_enob; float64 measured_sfdr_dbc; }
$struct: $state_dac_sinc_reconstruct   { u32 upsample_L; bool sinc_preemph_en; u64 samples_emitted; }
$struct: $state_dsp_fault_clip         { u32 fault_code; bool saturated; $string msg; }

$stmac: ($name <- "signal_acquisition_dsp_pipeline_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_adc_idle, $struct:$state_adc_capture_dma,
        $struct:$state_antialias_decimate, $struct:$state_sos_iir_fir_filter,
        $struct:$state_nonlinear_trim_linearize, $struct:$state_spectrum_welch_eval,
        $struct:$state_dac_sinc_reconstruct, $struct:$state_dsp_fault_clip
    ];
    $init: $struct:$state_adc_idle;
    $transition: (from: $state_adc_idle,                to: $state_adc_capture_dma,         on: trigger, if: $state_adc_idle.bus_dma_ready === true);
    $transition: (from: $state_adc_capture_dma,         to: $state_antialias_decimate,      on: clock,   if: $state_adc_capture_dma.frame_samples > 0);
    $transition: (from: $state_antialias_decimate,      to: $state_sos_iir_fir_filter,      on: clock,   if: $state_antialias_decimate.alias_guard_ok === true);
    $transition: (from: $state_sos_iir_fir_filter,      to: $state_nonlinear_trim_linearize,on: clock);
    $transition: (from: $state_nonlinear_trim_linearize,to: $state_spectrum_welch_eval,     on: clock,   if: $state_nonlinear_trim_linearize.jacobian_valid === true);
    $transition: (from: $state_spectrum_welch_eval,     to: $state_dac_sinc_reconstruct,    on: clock,   if: $state_spectrum_welch_eval.measured_enob >= 10.0);
    $transition: (from: $state_dac_sinc_reconstruct,    to: $state_adc_capture_dma,         on: clock);
    $transition: (from: *,                              to: $state_dsp_fault_clip,          on: fault);
    $transition: (from: $state_dsp_fault_clip,          to: $state_adc_idle,                on: reset);
}
```

## 11.2 Explicit `$export` Manifest
```vetra
$export: {
    # Sub-namespaces
    $std::signals::core, $std::signals::windows, $std::signals::filters_iir, $std::signals::filters_fir,
    $std::signals::sampling, $std::signals::convolve, $std::signals::statespace, $std::signals::linearize,
    $std::signals::converters, $std::signals::spectrum, $std::signals::adaptive,
    # Core & Windows
    ContinuousSignal, DiscreteSignal, SystemPropertyReport, SignalGen, WindowSymmetry, WindowNorm,
    WindowMetrics, WindowSuite, PaddingMode,
    # IIR, FIR & Non-Linear Filters
    FilterBand, IirPrototype, DiscretizeDomain, IirTopology, FilterSpec, BiquadSection, ZpkFilter,
    TransferFunctionFilter, SosCascade, StateVariableFilter, IirDesigner, FirLinearPhaseType,
    FirExecTopology, FirFilter, CicFilter, FirDesigner,
    # Sampling, Convolutions & Adaptive
    ReconMethod, NyquistReport, SamplingEngine, ConvOutputShape, ConvMethod, CorrNormMode, DeconvMethod,
    VolterraOrder, VolterraKernel, ConvolutionEngine, PartitionedConvolverPl, AdaptiveFilterSuite,
    # Linear & Non-Linear State-Space + Localization
    CanonicalForm, SsDiscretizeMethod, LinearStateSpace, StateSpaceTools, JacobianDiffMode,
    MeshBlendKernel, HardNonlinearityKind, NonlinearStateSpace, OperatingPoint, LocalCellModel,
    GainScheduledMesh, LieLinearizationResult, NonlinearLocalizer,
    # Converters, Spectrum & Pipeline FSM
    AdcArchitecture, DacArchitecture, QuantizerMode, DitherType, AdcSpec, ConverterMetrics,
    AdcModel, DacModel, PsdMethod, PsdScaling, SpectrumResult, StabilityMargins, SpectrumAnalyzer,
    $state_adc_idle, $state_adc_capture_dma, $state_antialias_decimate, $state_sos_iir_fir_filter,
    $state_nonlinear_trim_linearize, $state_spectrum_welch_eval, $state_dac_sinc_reconstruct, $state_dsp_fault_clip,
    # Additions (round 2)
    SignalToolbox, PeakOptions, PeakResult, OdeMethod, Nco, PllSecondOrder, Agc, ConverterAnalysis, ParametricSpectrum, SignalsError,
    SosCascadeQ15, SosCascadeQ31, FirFilterQ15, FirFilterQ31, FirFilterF32,
    signal_acquisition_dsp_pipeline_fsm
};
```

## 11.3 Example 1 — 8th-Order Butterworth/Elliptic SOS Bandpass + Zero-Phase `filtfilt` & Remez FIR Comparison
```vetra
at $env:$path::$default <- "std.signals" get .

# 1. Design 8th-order Elliptic & Butterworth Bandpass filters at fs = 48 kHz (2 kHz .. 6 kHz)
$var: SosCascade ellip_bp_sos <- IirDesigner::design_sos(FilterSpec {
    prototype <- IirPrototype::Elliptic, band <- FilterBand::BandPass, order <- 8,
    cutoff_hz <- [2000.0, 6000.0], sample_rate_hz <- 48000.0,
    passband_ripple_db <- 0.25, stopband_atten_db <- 70.0
});
assert(ellip_bp_sos.is_bibo_stable() === true);

# 2. Apply zero-phase forward-backward IIR filtering (effective 16th-order linear-phase response!)
$var: $arr[float64] clean_bp <- ellip_bp_sos.filtfilt(&noisy_sensor.samples, PaddingMode::GustafssonOdd);

# 3. Equivalent linear-phase Type-I Equiripple FIR via Parks-McClellan Remez exchange + Kaiser estimate
$var: (u32 est_taps, float64 k_beta) <- WindowSuite::kaiser_order(0.25, 70.0, 500.0, 48000.0);
$var: FirFilter remez_bp <- FirDesigner::parks_mcclellan(
    est_taps | 1, [0.0, 1500.0, 2000.0, 6000.0, 6500.0, 24000.0],
    [0.0, 1.0, 0.0], [10.0, 1.0, 10.0], 48000.0
);
$var: $arr[float64] fir_out <- remez_bp.filter(&noisy_sensor.samples);
```

## 11.4 Example 2 — Bandpass Nyquist Sub-Sampling + 16-bit SAR ADC Capture -> Welch `ENOB` -> `ZOH` Sinc DAC
```vetra
at $env:$path::$default <- "std.signals" get .

# 1. Verify Bandpass Nyquist zone for a 70 MHz +/- 5 MHz IF signal sampled at fs = 40 MHz
$var: NyquistReport nyq <- SamplingEngine::analyze_bandpass(65.0e6, 75.0e6, 40.0e6);
assert(nyq.is_bandpass_zone_valid && nyq.nyquist_zone_k === 4 && nyq.spectrum_inverted);

# 2. Model 16-bit SAR ADC with 180 fs RMS aperture jitter & TPDF dither
$var: AdcModel sar_adc <- AdcModel {
    spec <- AdcSpec {
        arch <- AdcArchitecture::SuccessiveApproxSAR, resolution_bits_N <- 16,
        v_ref_min <- -2.5, v_ref_max <- 2.5, sample_rate_hz <- 100000.0,
        oversampling_ratio_osr <- 1, quantizer <- QuantizerMode::MidTread,
        dither <- DitherType::TriangularTPDF, aperture_jitter_rms_sec <- 180e-15
    }
};
$var: $arr[float64] digitized <- sar_adc.quantize_volts(&test_tone_1khz);
$var: ConverterMetrics iq_metrics <- sar_adc.measure_ieee1241(&digitized, 100000.0);
$var: SpectrumResult welch <- SpectrumAnalyzer::psd(&digitized, 100000.0, PsdMethod::WelchOverlapped, 8192, 0.5, WindowKind::BlackmanHarris);

# 3. Design ZOH sinc droop compensator for 16-bit Current-Steering DAC playback
$var: DacModel dac <- DacModel { arch <- DacArchitecture::CurrentSteering, resolution_bits_N <- 16, v_ref_min <- -2.5, v_ref_max <- 2.5, sample_rate_hz <- 100000.0 };
$var: FirFilter sinc_comp <- dac.design_zoh_sinc_compensator(31, 0.45);
```

## 11.5 Example 3 — Non-Linear State-Space (`$stmac`) -> Equilibrium Trim + Taylor Jacobian + LPV Mesh + `Padé` LQR
```vetra
at $env:$path::$default <- "std.signals" get .
at $env:$path::$default <- "std.signals.linearize" get .

# Non-linear pendulum state: x = [theta, omega], dx = [omega, -(g/L)*sin(theta) - b*omega + u]
$var: auto lam_f <- $lambda(x, u, t): [x[1], -9.81 * sin(x[0]) - 0.15 * x[1] + u[0]];
$var: auto lam_1 <- $lambda(x, u, t): [x[0]];
$var: NonlinearStateSpace pendulum_nl <- NonlinearStateSpace {
    f_dynamics <- lam_f,
    h_output <- lam_1,
    num_states_n <- 2, num_inputs_m <- 1, num_outputs_p <- 1, is_discrete <- false
};

# 1. Trim upright equilibrium (theta* = pi, omega* = 0, u* = 0) & extract Taylor Jacobian LTI
$var: OperatingPoint upright <- NonlinearLocalizer::find_operating_point(pendulum_nl, [3.14159265, 0.0], [0.0]);
$var: LinearStateSpace lti_upright <- NonlinearLocalizer::linearize_taylor_jacobian(pendulum_nl, upright, 0.0, JacobianDiffMode::AutoDiffDualNumber);

# 2. Discretize exact ZOH via Padé[13/13] matrix exp, verify modal/controllable canonical & design LQR
$var: LinearStateSpace lti_disc <- lti_upright.to_discrete(0.01, SsDiscretizeMethod::ExactZOHPade);
$var: (LinearStateSpace ccf_sys, Mat[float64] T_ccf) <- lti_upright.to_canonical(CanonicalForm::ControllableCanonical);
$var: (Mat[float64] K_lqr, Mat[float64] P_are, $arr[cmplx-float64] cl_poles) <- StateSpaceTools::lqr(lti_disc, eye(2), [[0.1]]);

# 3. Also build full-envelope Gain-Scheduled LPV Mesh & export hybrid $stmac!
$var: GainScheduledMesh lpv_mesh <- GainScheduledMesh::build_grid(pendulum_nl, [linspace(-3.14, 3.14, 9), linspace(-4.0, 4.0, 5)], [0.0]);
$var: $stmac pendulum_hybrid_fsm <- lpv_mesh.export_hybrid_stmac("pendulum_lpv_controller");
```

## 11.6 Example 4 — Real-Time `$pl` Streaming `NUPOLS` Convolution + Glitch-Free `SVF` + `NLMS` Echo Canceller
```vetra
at $env:$path::$default <- "std.signals" get .

# Zero-latency geometric Non-Uniformly Partitioned Overlap-Save (NUPOLS) reverb + adaptive NLMS
$var: PartitionedConvolverPl nupols <- PartitionedConvolverPl::from_impulse(&hall_ir_240k_samples, [64, 128, 256, 512, 2048]);
$var: StateVariableFilter eq_svf <- StateVariableFilter { ic1eq <- 0.0, ic2eq <- 0.0 };
eq_svf.set_params_glitchfree(1250.0, 1.414, 48000.0);

$var: $arr[float64] nlms_w <- zeros(256);
$var: $arr[float64] nlms_buf <- zeros(256);

$pipeline: ($name <- "realtime_audio_dsp"; $mode <- streaming) {
    nupols.bind_pipeline($pl_in);
    $for: i in 0..frame.len() {
        $var: (float64 lp, float64 bp, float64 hp, float64 notch) <- eq_svf.process_sample(frame[i]);
        $var: (float64 echo_hat, float64 clean_mic) <- AdaptiveFilterSuite::nlms_step(far_end[i], lp + 0.3 * bp, &mut nlms_w, &mut nlms_buf, 0.25);
        $pl_out.push(clean_mic);
    }
}
```

---

# 12. ERROR MODEL, EDGE CASES, REAL-TIME OWNERSHIP & BENCHMARK GUIDANCE

## 12.1 `SignalsError` & Edge Cases

```vetra
@error_band("E12380..E12399")
$enum: SignalsError : uint16 {
    ERR_SIGNALS_NON_POSITIVE_SAMPLE_RATE = 12380,   # legacy NonPositiveSampleRate; fs <= 0.0
    ERR_SIGNALS_NYQUIST_FREQUENCY_EXCEEDED = 12381, # legacy NyquistFrequencyExceeded; cutoff_hz >= fs / 2.0 or negative cutoff
    ERR_SIGNALS_UNSTABLE_IIR_POLE        = 12382,   # legacy UnstableIirPole; discrete |z| >= 1.0 or continuous Re(s) >= 0.0
    ERR_SIGNALS_INVALID_FILTER_ORDER     = 12383,   # legacy InvalidFilterOrder; order == 0, even taps for HP/BS, TF form above N=12 narrow-band
    ERR_SIGNALS_LENGTH_MISMATCH          = 12384,   # legacy LengthMismatch; input/reference length mismatch in adaptive/convolve
    ERR_SIGNALS_NONCONVERGENT_TRIM_POINT = 12385,   # legacy NonConvergentTrimPoint
    ERR_SIGNALS_INVALID_PARAMETER        = 12386,   # NaN, out-of-range bandwidth/damping/beta, Volterra memory too large
    ERR_SIGNALS_SINGULAR_MATRIX          = 12387,   # Lyapunov/Sylvester singular, UKF covariance not positive definite
    ERR_SIGNALS_NOT_CONTROLLABLE         = 12388,
    ERR_SIGNALS_NOT_OBSERVABLE           = 12389,
    ERR_SIGNALS_RICCATI_NO_SOLUTION      = 12390,   # not stabilisable/detectable
    ERR_SIGNALS_INSUFFICIENT_DATA        = 12391,   # filtfilt len < padlen, psd nfft > len, < 2 Welch segments for coherence
    ERR_SIGNALS_COLA_VIOLATION           = 12392,
    ERR_SIGNALS_SPEC_INFEASIBLE          = 12393,   # Remez/elliptic/linear-phase-type spec cannot be met
    ERR_SIGNALS_REMEZ_NO_CONVERGENCE     = 12394,
    ERR_SIGNALS_BUS_DMA_FAILURE          = 12395,   # $std::bus capture/playback binding failed (completes the $handle with this)
    ERR_SIGNALS_ZPK_PAIRING_FAILED       = 12396    # poles/zeros not closed under conjugation
}
```

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `IirDesigner` with `cutoff >= fs / 2.0` | `Err(SignalsError::ERR_SIGNALS_NYQUIST_FREQUENCY_EXCEEDED)` | Pre-warping `tan(pi * fc / fs)` blows up at `fs/2` |
| `filtfilt` on short signal (`len <= padlen`, default `padlen = 3*max(na,nb)`) | `Err(SignalsError::ERR_SIGNALS_INSUFFICIENT_DATA)` | Gustafsson initial condition requires `len > max(na, nb) * 3` |
| `StateVariableFilter::process_sample` | `O(1)` lock-free, **zero heap allocation** | Safe on hard-real-time `$pl` audio threads |
| `PartitionedConvolverPl` (`NUPOLS`) | `O(log N)` FFT per partition block | Pre-allocates ring buffers in `$vmem.$tier0_cache` on construction |
| `SignalGen::unit_impulse(0, ...)` | empty signal, `energy() == 0`, no error | length 0 is legal everywhere in the library |
| NaN in input of any filter | propagates through IIR states (a NaN poisons the recursion until `reset_states`); FIR clears after `taps` samples | `SosCascade::filter_checked` returns `Err(ERR_SIGNALS_INVALID_PARAMETER)` instead |
| `analyze_bandpass` with `f_low >= f_high` or negative | `Err`-free report with `is_nyquist_satisfied=false` and NaN alias; use `analyze_bandpass_checked` for `Err(ERR_SIGNALS_INVALID_PARAMETER)` | |
| `lqr` on an uncontrollable pair | `Err(ERR_SIGNALS_RICCATI_NO_SOLUTION)` | `place_poles` -> `ERR_SIGNALS_NOT_CONTROLLABLE` |
| `AdcModel::bind_bus_dma_capture` device missing/underrun | the returned `$pl` stage terminates with `ERR_SIGNALS_BUS_DMA_FAILURE` | ASYNC (`$std::bus` completion via `$intr`) |
| Window length 1 | returns `[1.0]` for every window kind (SciPy convention); length 0 returns empty | |
| Even `num_taps` with `Type1OddSym` | `Err(ERR_SIGNALS_INVALID_FILTER_ORDER)` | |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SignalsError` -> `@error_band("E12380..E12399")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

> **Execution classes (summary)**: all rows above are `COMPUTE` except where marked `ASYNC`; see the header note. Complexities: IIR/FIR streaming $O(1)$ per sample per section/tap; windows $O(N)$; `psd` $O(N\log n_{fft})$; `remez` $O(\text{iter}\cdot r\cdot G)$; `care` $O(n^3)$.

## 12.2 Thread-Safety, Memory Ownership & Testing

- **Thread-Safety & Ownership**: `DiscreteSignal[T]` owns its sample `$arr[T]` in `$vmem.$tier0_cache` / `$tier2_dram`. Filter designs (`SosCascade`, `FirFilter`) are immutable and `$sync`-safe; filter *delay states* (`StateVariableFilter`, `nlms_w`) are per-channel mutable state (mutating operations).

```vetra
$test: "signals_filter_and_nyquist_smoke" {
    $var: DiscreteSignal[float64] imp <- SignalGen::unit_impulse(64, 0, 1000.0);
    assert_true(abs(imp.energy() - 1.0) < 1e-12);
    assert_true(abs(imp.duration_sec() - 0.064) < 1e-12);
}

$test: "signals_butterworth_biquad_reference" {
    # 2nd-order Butterworth LP at fs/4 via bilinear: b = (0.2929, 0.5858, 0.2929), a = (1, 0, 0.1716)
    SosCascade lp <- IirDesigner::design_sos(FilterSpec { prototype <- IirPrototype::Butterworth, band <- FilterBand::LowPass,
        order <- 2, cutoff_hz <- [12000.0], sample_rate_hz <- 48000.0 });
    assert_true(abs(lp.sections[0].b0 * lp.overall_gain - 0.29289) < 1e-4);
    assert_true(abs(lp.sections[0].a2 - 0.17157) < 1e-4);
}

$test: "signals_bandpass_sampling_zone" {
    NyquistReport r <- SamplingEngine::analyze_bandpass(65.0e6, 75.0e6, 40.0e6);
    assert_true(r.is_bandpass_zone_valid && r.nyquist_zone_k == 4 && r.spectrum_inverted);
}

$test: "signals_lfilter_chunked_equals_oneshot" {
    TransferFunctionFilter tf <- IirDesigner::design_tf(FilterSpec { prototype <- IirPrototype::Butterworth, band <- FilterBand::LowPass, order <- 4, cutoff_hz <- [4800.0], sample_rate_hz <- 48000.0 });
    ($arr[float64] y_all, $arr[float64] z_all) <- SignalToolbox::lfilter(&tf, &x_1000, None).unwrap();
    ($arr[float64] y1, $arr[float64] z1) <- SignalToolbox::lfilter(&tf, &x_1000[0..400], None).unwrap();
    ($arr[float64] y2, $arr[float64] z2) <- SignalToolbox::lfilter(&tf, &x_1000[400..1000], Some(&z1)).unwrap();
    assert_true(max_abs_diff(&concat(&y1, &y2), &y_all) == 0.0);
}

$test: "signals_enob_from_sinad" {
    assert_true(abs(ConverterAnalysis::sqnr_db(16, 0.0) - 98.08) < 1e-2);
}

$bench: "sos8_filter_1m_samples"(iterations: 200, warmup: 10) {
    black_box(ellip_bp_sos.filter(&x_1m));
}

$bench: "upols_block_128_ir_240k"(iterations: 100_000, warmup: 1_000) {
    black_box(nupols.process_block(&chunk_128));
}
```

---

# 13. UPSTREAM PARITY TABLE AND MIGRATION

| Upstream | Items | Vetra |
| :--- | :--- | :--- |
| `scipy.signal` convolution/filtering | `convolve`, `correlate`, `fftconvolve`, `oaconvolve`, `convolve2d`, `correlate2d`, `correlation_lags`, `choose_conv_method`, `deconvolve`, `lfilter`, `lfiltic`, `lfilter_zi`, `sosfilt`, `sosfilt_zi`, `filtfilt`, `sosfiltfilt`, `medfilt`, `medfilt2d`, `wiener`, `order_filter`, `hilbert`, `hilbert2`, `envelope`, `decimate`, `detrend`, `resample`, `resample_poly`, `upfirdn`, `residue`, `residuez`, `invres`, `vectorstrength` | Sections 4-7, 10A (`hilbert2`: use `hilbert` along both axes; `unique_roots` internal to `residue`) |
| `scipy.signal` design | `butter`, `cheby1`, `cheby2`, `ellip`, `bessel`, `iirfilter`, `iirdesign`, `iirnotch`, `iirpeak`, `iircomb`, `buttord`/`cheb1ord`/`cheb2ord`/`ellipord`, `*ap` prototypes, `lp2*`, `bilinear(_zpk)`, `firwin`, `firwin2`, `firls`, `remez`, `kaiserord`, `kaiser_atten`, `kaiser_beta`, `minimum_phase`, `savgol_coeffs/filter`, `gammatone`, `freqz`, `freqs`, `freqz_zpk`, `sosfreqz`, `group_delay`, `tf2zpk/zpk2tf/tf2sos/sos2tf/zpk2sos/sos2zpk/tf2ss/ss2tf/zpk2ss/ss2zpk`, `normalize`, `cont2discrete`, `place_poles` | Sections 2-4, 7 (`remezord` not in SciPy; `kaiser_order`) |
| `scipy.signal` LTI | `lti`, `dlti`, `lsim`, `dlsim`, `step`, `impulse`, `dstep`, `dimpulse`, `bode`, `dbode`, `freqresp`, `dfreqresp`, `StateSpace`, `TransferFunction`, `ZerosPolesGain` | Section 7 (`LinearStateSpace`, `TransferFunctionFilter`, `ZpkFilter`; `lsim`, `step_response`, `impulse_response`) |
| `scipy.signal` spectral/peaks/waveforms/windows/wavelets | `periodogram`, `welch`, `csd`, `coherence`, `spectrogram`, `lombscargle`, `check_COLA/NOLA`, `stft/istft/ShortTimeFFT`, `find_peaks(_cwt)`, `peak_prominences/widths`, `argrel*`, `chirp`, `gausspulse`, `sawtooth`, `square`, `sweep_poly`, `unit_impulse`, `max_len_seq`, all `windows.*`, `cwt`, `morlet2`, `ricker`, `qmf`, `daub`, `czt`, `zoom_fft`, `cspline1d` family | Sections 1, 2, 5, 10, 10A; `find_peaks_cwt` composed from `cwt_ricker` + ridge tracking (not provided as a single call) |
| MATLAB Signal Processing Toolbox | `pwelch`, `mscohere`, `tfestimate`, `cpsd`, `xcorr`, `designfilt`, `firpm`, `rcosdesign`, `pburg`, `pyulear`, `pmusic`, `rootmusic`, `lpc`, `levinson`, `cceps`/`rceps`, `findpeaks`, `resample`, `medfilt1`, `sgolayfilt`, `envelope`, `snr`, `sinad`, `enob`, `thd`, `sfdr` | mapped one-to-one in Sections 3-10A (`designfilt` -> `FilterSpec`) |
| C `liquid-dsp`, CMSIS-DSP, GNU Radio | NCO, PLL, AGC, Q15/Q31 FIR/IIR/LMS | Sections 10A.3, 10A.7 (GNU Radio flowgraph runtime: not provided; use `$pl`) |
| C++ `Boost.Math`/`Eigen`/`FFTW` | window functions, FFT | `$std::transforms`, Section 2 |
| Java Apache Commons Math / TarsosDSP / JTransforms | `TransformUtils`, `Filter` | Sections 2-6 |
| Rust `dasp`, `biquad`, `rustfft`, `sci-rs` (signal), `fundsp` | biquads, FFT, resampling | `BiquadSection`, `SosCascade`, `$std::transforms`, `resample_poly` |
| Python `librosa` | `stft`, `mel`, `mfcc` | STFT/mel bands in transforms/ML audio docs; not duplicated here |
| Not provided | GNU Radio-style runtime graph scheduler, FPGA HDL generation, Simulink-style block diagram simulation | out of scope |

---

# CATALOG METHODS (`adv-math-calc`, add-only)

- **NOTE**: backends for the catalogs below; rules via `$std::tree::*` (index: [`std-advanced-math-library.md`](std-advanced-math-library.md)). `COMPUTE`; errors `MathError` (tree slots `E12600`..`E12979` PENDING).

| method | inputs | outputs | errors | fallback | catalog |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `dtft_response`, `window_spectrum`, `polyphase_decimate` | filter/window | response | `BadLength` | FFT-sampled | [dtft](../../adv-math-calc/discrete/transformations/dtft/dtft-and-sampling.md) |
| `stft`, `istft` (COLA check) | signal, window, hop | spectrogram | `ColaViolated` | WOLA | [time-frequency](../../adv-math-calc/discrete/transformations/time-frequency/discrete-time-frequency-transforms.md) |
