# STANDARD SIGNALS, SYSTEMS, FILTERS, STATE-SPACE & MIXED-SIGNAL LIBRARY ($std::signals)

- **NOTE**: This specification defines the complete **Standard Signals, Systems, Filters, Sampling, Convolutions, State-Space, Non-Linear Localization, Mixed-Signal Converters & Spectral Analysis Library** (`$std::signals`), registered natively inside Vetra's **`$default`** standard library prelude (`at $env:$path::$default <- "std.signals" get .` or `$import: $std::signals;`).
- **NOTE**: `$std::signals` builds directly upon [`$std::transforms`](std-transforms-library.md) (`FFT`/`IFFT`/`STFT`/`CZT`/Laplace/$Z$), [`$std::math`](std-math-library.md) (BLAS/eigen/SVD), [`$std::linalg`](std-matrix-tensor-library.md) (`pinv`/SVD/tensors/polynomials), the [`$std::advmath`](std-advanced-math-library.md) package (`AutoDiff`, `diff_eq`, `roots`/`optimize`, `series_expansions`), the [`$std::science`](../science/std-science-library.md) package (`machines`/`powersystems` `dq0`, `electrodynamics`, `optics`, `quantum`), and [`state-machines.md`](../../conventions/state-machines.md) (`$stmac` continuous linear & non-linear dynamic systems) to provide exhaustive end-to-end primitives: **Core Continuous/Discrete Signals**, **20+ Spectral Windows & Order Estimators**, **Arbitrary-Order IIR Filters (`Butterworth`, `Chebyshev I/II`, `Elliptic`, `Bessel–Thomson`, `Linkwitz–Riley`, `LP`/`HP`/`BP`/`BS`/`AllPass`/`Notch`/`EQ`/`SOS`/`SVF`)**, **Linear-Phase FIR (`Types I–IV`, `Windowed-Sinc`, `Parks–McClellan Remez`, `CIC`, `Savitzky–Golay`, `Median`)**, **Signal Sampling & Nyquist/Bandpass Theory & Multirate Resampling**, **All Convolution Topologies (`Continuous`, `Linear`, `Circular`, `$pl` `OLS`/`OLA`/`UPOLS`/`NUPOLS`, `Correlation`/`GCC-PHAT`, `Wiener`/`Richardson–Lucy`, `2D`, `Volterra`)**, **Linear State-Space (`CCF`/`OCF`/`Modal`/`Balanced`, `Padé` Discretization, `LQR`/`ARE`)**, **Non-Linear State-Space & Localization/Linearization Methods (`Taylor Jacobian Trim`, `Gain-Scheduled LPV Mesh`, `Lie-Derivative Feedback Linearization`, `EKF`/`UKF`, `Describing Functions`)**, **ADCs & DACs (`SAR`/`Sigma–Delta`/`Pipeline`/`Flash`, `INL`/`DNL`, `Dither`, `Jitter`, `ZOH` Sinc Droop, `ENOB`/`SINAD`/`SFDR`, `$std::bus` DMA)**, **Frequency Spectrum & System Analyzers (`Welch`, `Multitaper`, `Burg`, `THD`, `Bode`/`Nyquist`)**, and **Adaptive Filters (`LMS`/`NLMS`/`RLS`/`Kalman`)**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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

## 1. Sub-Namespace Layout Inside `$std::signals`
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

## 2. Default Scope Registration & Core Signal Containers
```vetra
at $env:$path::$default <- "std.signals" get .
at $env:$path::$default <- "std.signals.filters_iir" get { "IirDesigner", "SosCascade", "StateVariableFilter" }
at $env:$path::$default <- "std.signals.statespace" get { "LinearStateSpace", "CanonicalForm" }
at $env:$path::$default <- "std.signals.linearize" get { "NonlinearStateSpace", "GainScheduledMesh" }
at $env:$path::$default <- "std.signals.converters" get { "AdcModel", "DacModel", "AdcMetrics" }

$enum: SignalDomain    { ContinuousTime, DiscreteTime, ContinuousFreq, DiscreteFreq }
$enum: PaddingMode     { Zero, ReflectSymmetric, ReflectWhole, ReplicateEdge, CircularWrap, GustafssonOdd }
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
    $mtd:"duration_sec"($self_ref) -> float64 { $ret (self.samples.len() as float64) / self.sample_rate_hz; }
    $mtd:"energy"($self_ref) -> float64;    # E = sum |x[n]|^2
    $mtd:"rms"($self_ref) -> float64;       # sqrt(1/N sum |x[n]|^2)
    $mtd:"peak_dbfs"($self_ref) -> float64; # 20 * log10(max |x[n]| / full_scale)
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
    $mtd: "prbs_mls"(u8 lfsr_order_n, u32 seed <- 1u, float64 fs <- 1.0) -> DiscreteSignal[float64];
    $mtd: "multisine_low_crest"(&$arr[float64] freqs_hz, float64 duration_sec, float64 fs) -> DiscreteSignal[float64];
    $mtd: "colored_noise"(float64 alpha_exponent, u64 length, float64 fs, u64 seed <- 0u) -> DiscreteSignal[float64]; # alpha=0 white, 1 pink, 2 brown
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
}
```

---

# 3. ARBITRARY-ORDER ANALOG & DIGITAL IIR FILTERS (`$std::signals::filters_iir`)

- Synthesizes **any integer order $N \ge 1$** ($N=1, 2, 4, 8, 12, 24, \dots$) safely without polynomial coefficient explosion by factoring analog prototypes in Zero-Pole-Gain (`ZPK`), performing exact $s$-plane spectral transformations (`LP->LP`, `LP->HP`, `LP->BP`, `LP->BS`), discretizing via Bilinear/Tustin (with automatic critical-frequency prewarping) or Impulse Invariance, and pairing complex-conjugate poles/zeros into cascaded **Second-Order Sections (`SOS` biquads)**.

## 1. Analog Prototypes & Spectral Characteristics
| Prototype Family (`IirPrototype`) | Passband Behavior | Stopband Behavior | Phase / Group Delay | Key Property |
| :--- | :---: | :---: | :---: | :--- |
| **`Butterworth`** | Maximally flat (at $\Omega=0$) | Monotonic $-20N\text{ dB/dec}$ | Moderately non-linear | All poles on radius $\Omega_c$ circle; $-3.01\text{ dB}$ at $\omega_c$ |
| **`Chebyshev1`** | Equiripple ($\delta_p$ dB) | Monotonic (steeper than Butter) | Higher delay peak near $\omega_c$ | Poles lie on an ellipse; sharper roll-off per order |
| **`Chebyshev2`** (Inverse) | Maximally flat | Equiripple finite transmission zeros ($-A_s$) | Flatter passband phase | Zeros placed directly on $j\omega$ stopband axis |
| **`Elliptic`** (Cauer / Zolotarev) | Equiripple ($\delta_p$ dB) | Equiripple ($A_s$ dB) | Strongly non-linear near edge | **Minimum possible order $N$** for any $(\delta_p, A_s, \Delta\omega)$ spec! |
| **`BesselThomson`** | Smooth Gaussian-like droop | Slow roll-off | **Maximally flat group delay** | Preserves pulse edges without overshoot/ringing |
| **`LegendrePapoulis`** | Monotonic | Optimum monotonic roll-off | Intermediate | Steepest possible cutoff while remaining strictly monotonic |
| **`LinkwitzRiley`** | Flat summed magnitude | $-24\text{ dB/oct}$ per $N=4$ pair | Zero phase difference between LP/HP | Squared Butterworth ($LR\text{-}2N$) for audio speaker crossovers |

## 2. Any-Order Filter Synthesis, Topologies, Biquads & Zero-Phase Filtering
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

    $fn:"reset_states"($mut self) -> void;
    $fn:"step_sample"($mut self, float64 x) -> float64;
    $fn:"filter"($mut self, &$arr[float64] x) -> $arr[float64];
    $fn:"filtfilt"($self_ref, &$arr[float64] x, PaddingMode pad <- PaddingMode::GustafssonOdd) -> $arr[float64]; # Exact zero-phase 2N order!
    $fn:"is_bibo_stable"($self_ref) -> bool; # Checks |a2| < 1 and |a1| < 1 + a2 per biquad (Schur-Cohn 2nd-order)
    $fn:"freq_response"($self_ref, u32 num_points <- 2048) -> ($arr[float64] freqs_hz, $arr[cmplx-float64] H);
    $fn:"to_zpk"($self_ref) -> ZpkFilter;
    $fn:"to_tf"($self_ref) -> TransferFunctionFilter;
}

$cls: "StateVariableFilter" {               # Zero-delay feedback Cytomic/Chamberlin SVF (LP + BP + HP + Notch simultaneously!)
    $field: float64 cutoff_hz;
    $field: float64 q_resonance;
    $field: float64 ic1eq;
    $field: float64 ic2eq;
    $fn:"set_params_glitchfree"($mut self, float64 cutoff_hz, float64 q, float64 fs) -> void;
    $fn:"process_sample"($mut self, float64 x) -> (float64 lowpass, float64 bandpass, float64 highpass, float64 notch);
}

$cls: "IirDesigner" {
    $mtd: "design_sos"(FilterSpec spec) -> SosCascade;
    $mtd: "design_zpk"(FilterSpec spec) -> ZpkFilter;
    $mtd: "design_tf"(FilterSpec spec) -> TransferFunctionFilter;
    $mtd: "minimum_order"(IirPrototype proto, FilterBand band, &$arr[float64] wp_hz, &$arr[float64] ws_hz, float64 rp_db, float64 rs_db, float64 fs) -> (u32 order, $arr[float64] wn_hz);
    $mtd: "audio_eq_biquad"(FilterBand kind, float64 fc_hz, float64 q, float64 gain_db, float64 fs) -> BiquadSection;
    $mtd: "dc_blocker"(float64 pole_r <- 0.995) -> BiquadSection; # y[n] = x[n] - x[n-1] + r*y[n-1]
    $mtd: "comb_iir_notch"(float64 f0_hz, float64 q, float64 fs) -> SosCascade;
    $mtd: "zpk2sos"(ZpkFilter zpk, bool pairing_nearest_unit_circle <- true) -> SosCascade;
}
```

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

    $fn:"step_sample"($mut self, float64 x) -> float64;
    $fn:"filter"($mut self, &$arr[float64] x) -> $arr[float64];
    $fn:"filtfilt"($self_ref, &$arr[float64] x, PaddingMode pad <- PaddingMode::ReflectOdd) -> $arr[float64];
    $fn:"to_minimum_phase"($self_ref) -> FirFilter; # Root reflection / Hilbert cepstral spectral factorization
    $fn:"group_delay_samples"($self_ref) -> float64; # (N - 1) / 2 exact constant for Types I-IV
}

$cls: "CicFilter" {                         # Cascaded Integrator-Comb (zero multipliers!)
    $field: u32 rate_change_R;
    $field: u32 comb_delay_M;               # Usually 1 or 2
    $field: u32 num_stages_N;
    $fn:"decimate"($mut self, &$arr[i64] x_hi) -> $arr[i64];
    $fn:"interpolate"($mut self, &$arr[i64] x_lo) -> $arr[i64];
    $fn:"design_droop_compensator"($self_ref, u32 fir_taps, float64 passband_edge_norm) -> FirFilter;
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
}
```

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
}
```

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
    $mtd: "tdoa_gcc_phat"(&$arr[float64] sig_a, &$arr[float64] sig_b, float64 fs_hz, u32 interp_factor <- 4u) -> (float64 delay_sec, float64 peak_conf);
    $mtd: "deconvolve"(&$arr[float64] observed_y, &$arr[float64] impulse_h, DeconvMethod method, float64 reg_noise_snr_or_iters) -> $arr[float64];
    $mtd: "convolve_volterra"(&$arr[float64] x, VolterraKernel kernel) -> $arr[float64];
}

$cls: "PartitionedConvolverPl" {            # Streaming UPOLS / NUPOLS & OLS / OLA engine inside $pl
    $field: $arr[u32] partition_block_sizes; # Uniform [B] or Geometric [64, 128, 256, 512, 1024] for NUPOLS!
    $mtd: "from_impulse"(&$arr[float64] ir, &$arr[u32] block_schedule) -> PartitionedConvolverPl;
    $mtd: "process_block"($mut self, &$arr[float64] input_chunk) -> $arr[float64];
    $mtd: "bind_pipeline"($self_ref, $pl sink_stream) -> void;
}
```

---

# 7. LINEAR STATE-SPACE, CANONICAL FORMS & CONTROL (`$std::signals::statespace`)

- Represents Continuous-Time ($\dot{x}(t) = A x(t) + B u(t)$, $y(t) = C x(t) + D u(t)$) and Discrete-Time ($x[k+1] = A_d x[k] + B_d u[k]$, $y[k] = C_d x[k] + D_d u[k]$) MIMO LTI systems with $n$ states, $m$ inputs, and $p$ outputs.
- Bridges directly to **`$stmac` `non-finite continuous linear state systems`** from [`state-machines.md`](../../conventions/state-machines.md) and **Laplace / $Z$** rational representations in [`$std::transforms`](std-transforms-library.md).

## 1. Similarity Transforms ($x = T \tilde{x}$) & Canonical Realizations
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

    $mtd:"step"($self_ref, &$arr[float64] x, &$arr[float64] u, float64 dt_or_Ts) -> ($arr[float64] x_next, $arr[float64] y);
    $mtd:"to_discrete"($self_ref, float64 Ts, SsDiscretizeMethod method <- SsDiscretizeMethod::ExactZOHPade, float64 prewarp_hz <- 0.0) -> LinearStateSpace;
    $mtd:"transform_similarity"($self_ref, Mat[float64] T) -> LinearStateSpace;
    $mtd:"to_canonical"($self_ref, CanonicalForm form) -> (LinearStateSpace sys_canon, Mat[float64] transform_T);
    $mtd:"balanced_truncate"($self_ref, u32 reduced_order_r) -> (LinearStateSpace reduced, $arr[float64] hankel_singular_values);
    $mtd:"eigenvalues_poles"($self_ref) -> $arr[cmplx-float64];
    $mtd:"is_controllable"($self_ref) -> (bool ok, u32 rank, Mat[float64] C_mat);
    $mtd:"is_observable"($self_ref) -> (bool ok, u32 rank, Mat[float64] O_mat);
    $mtd:"bind_to_stmac"($self_ref, $string sm_name) -> $stmac; # Generates non-finite continuous linear state systems $stmac!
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
    $mtd: "lqr"(LinearStateSpace sys, Mat[float64] Q, Mat[float64] R) -> (Mat[float64] K_gain, Mat[float64] P_riccati, $arr[cmplx-float64] closed_loop_poles);
}
```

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
    $opt[Fn[$arr[float64](&$arr[float64])]] g_control_affine; # Optional g(x) when dx/dt = f(x) + g(x)u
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
    $mtd: "query_interpolated_lti"($self_ref, &$arr[float64] sched_theta) -> (LinearStateSpace blended_lti, $arr[float64] offset_c);
    $mtd: "synthesize_gain_scheduled_lqr"($mut self, Mat[float64] Q, Mat[float64] R) -> $list[Mat[float64]];
    $mtd: "export_hybrid_stmac"($self_ref, $string sm_name) -> $stmac; # Each local cell maps to a switched $state_* struct!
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
}
```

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
    $fn:"quantize_codes"($mut self, &$arr[float64] analog_samples) -> $arr[i32];
    $fn:"quantize_volts"($mut self, &$arr[float64] analog_samples) -> $arr[float64];
    $fn:"sample_continuous_with_jitter"($mut self, ContinuousSignal vin_t, float64 t_start, u64 count) -> $arr[float64];
    $fn:"measure_ieee1241"($self_ref, &$arr[float64] sine_capture, float64 fs_hz) -> ConverterMetrics;
    $fn:"bind_bus_dma_capture"($mut self, $string bus_spi_or_i2s_dev, u32 ring_frames) -> $pl;
}

$cls: "DacModel" {
    $field: DacArchitecture arch;
    $field: u8 resolution_bits_N;
    $field: float64 v_ref_min;
    $field: float64 v_ref_max;
    $field: float64 sample_rate_hz;
    $field: float64 slew_rate_v_per_us;
    $field: float64 settling_time_ns;

    $fn:"reconstruct_analog"($mut self, &$arr[i32] codes, u32 analog_oversample <- 16u) -> $arr[float64];
    $fn:"design_zoh_sinc_compensator"($self_ref, u32 fir_taps <- 31u, float64 passband_max_ratio <- 0.45) -> FirFilter; # Compensates 1/sinc(f*Ts) droop!
    $fn:"bind_bus_dma_playback"($mut self, $string bus_i2s_or_spi_dev, $pl input_stream) -> void;
}
```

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
    $mtd: "psd"(&$arr[float64] x, float64 fs_hz, PsdMethod method <- PsdMethod::WelchOverlapped, u32 nfft <- 4096u, float64 overlap <- 0.5, WindowKind win <- WindowKind::Hann, PsdScaling scale <- PsdScaling::DbfsLog) -> SpectrumResult;
    $mtd: "csd_and_coherence"(&$arr[float64] x, &$arr[float64] y, float64 fs_hz, u32 nfft <- 2048u) -> ($arr[float64] freqs_hz, $arr[cmplx-float64] Pxy, $arr[float64] coh_sq);
    $mtd: "spectrogram"(&$arr[float64] x, float64 fs_hz, u32 win_len, u32 hop_len, WindowKind win <- WindowKind::Hann) -> ($arr[float64] times, $arr[float64] freqs, Mat[float64] mag_db);
    $mtd: "harmonic_distortion_metrics"(&$arr[float64] x, float64 fs_hz, u32 max_harmonics <- 7u) -> ConverterMetrics;
    $mtd: "bode_sos"(SosCascade sys, &$arr[float64] freqs_hz) -> SpectrumResult;
    $mtd: "bode_statespace"(LinearStateSpace sys, &$arr[float64] omega_rad, u32 in_idx <- 0u, u32 out_idx <- 0u) -> SpectrumResult;
    $mtd: "nyquist_and_margins"(LinearStateSpace open_loop, &$arr[float64] omega_rad) -> ($arr[cmplx-float64] contour, StabilityMargins margins);
}

$cls: "AdaptiveFilterSuite" {
    $mtd: "lms_step"(float64 x_in, float64 d_desired, $mut $arr[float64] weights, $mut $arr[float64] delay_buf, float64 mu_step) -> (float64 y_out, float64 err);
    $mtd: "nlms_step"(float64 x_in, float64 d_desired, $mut $arr[float64] weights, $mut $arr[float64] delay_buf, float64 mu_step, float64 eps <- 1e-6) -> (float64 y_out, float64 err);
    $mtd: "rls_step"(float64 x_in, float64 d_desired, $mut $arr[float64] weights, $mut Mat[float64] P_inv_cov, $mut $arr[float64] delay_buf, float64 lambda_forget <- 0.995) -> (float64 y_out, float64 err);
    $mtd: "ekf_predict_update"($mut $arr[float64] x_hat, $mut Mat[float64] P, NonlinearStateSpace sys, &$arr[float64] u, &$arr[float64] z_meas, Mat[float64] Q, Mat[float64] R) -> void;
    $mtd: "ukf_predict_update"($mut $arr[float64] x_hat, $mut Mat[float64] P, NonlinearStateSpace sys, &$arr[float64] u, &$arr[float64] z_meas, Mat[float64] Q, Mat[float64] R, float64 alpha <- 1e-3, float64 beta <- 2.0) -> void;
}
```

---

# 11. PIPELINE STATE MACHINE (`$stmac`), `$export` & END-TO-END WORKED EXAMPLES

## 1. Mixed-Signal & Non-Linear DSP Orchestration State Machine (`signal_acquisition_dsp_pipeline_fsm`)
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
    $transition: (from: $state_adc_capture_dma,         to: $state_antialias_decimate,      on: clock,   if: $state_adc_capture_dma.frame_samples > 0u);
    $transition: (from: $state_antialias_decimate,      to: $state_sos_iir_fir_filter,      on: clock,   if: $state_antialias_decimate.alias_guard_ok === true);
    $transition: (from: $state_sos_iir_fir_filter,      to: $state_nonlinear_trim_linearize,on: clock);
    $transition: (from: $state_nonlinear_trim_linearize,to: $state_spectrum_welch_eval,     on: clock,   if: $state_nonlinear_trim_linearize.jacobian_valid === true);
    $transition: (from: $state_spectrum_welch_eval,     to: $state_dac_sinc_reconstruct,    on: clock,   if: $state_spectrum_welch_eval.measured_enob >= 10.0);
    $transition: (from: $state_dac_sinc_reconstruct,    to: $state_adc_capture_dma,         on: clock);
    $transition: (from: *,                              to: $state_dsp_fault_clip,          on: fault);
    $transition: (from: $state_dsp_fault_clip,          to: $state_adc_idle,                on: reset);
}
```

## 2. Explicit `$export` Manifest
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
    signal_acquisition_dsp_pipeline_fsm
};
```

## 3. Example 1 — 8th-Order Butterworth/Elliptic SOS Bandpass + Zero-Phase `filtfilt` & Remez FIR Comparison
```vetra
at $env:$path::$default <- "std.signals" get .

# 1. Design 8th-order Elliptic & Butterworth Bandpass filters at fs = 48 kHz (2 kHz .. 6 kHz)
$var: SosCascade ellip_bp_sos <- IirDesigner::design_sos(FilterSpec {
    prototype <- IirPrototype::Elliptic, band <- FilterBand::BandPass, order <- 8u,
    cutoff_hz <- [2000.0, 6000.0], sample_rate_hz <- 48000.0,
    passband_ripple_db <- 0.25, stopband_atten_db <- 70.0
});
assert(ellip_bp_sos.is_bibo_stable() === true);

# 2. Apply zero-phase forward-backward IIR filtering (effective 16th-order linear-phase response!)
$var: $arr[float64] clean_bp <- ellip_bp_sos.filtfilt(&noisy_sensor.samples, PaddingMode::GustafssonOdd);

# 3. Equivalent linear-phase Type-I Equiripple FIR via Parks-McClellan Remez exchange + Kaiser estimate
$var: (u32 est_taps, float64 k_beta) <-- WindowSuite::kaiser_order(0.25, 70.0, 500.0, 48000.0);
$var: FirFilter remez_bp <- FirDesigner::parks_mcclellan(
    est_taps | 1u, [0.0, 1500.0, 2000.0, 6000.0, 6500.0, 24000.0],
    [0.0, 1.0, 0.0], [10.0, 1.0, 10.0], 48000.0
);
$var: $arr[float64] fir_out <- remez_bp.filter(&noisy_sensor.samples);
```

## 4. Example 2 — Bandpass Nyquist Sub-Sampling + 16-bit SAR ADC Capture -> Welch `ENOB` -> `ZOH` Sinc DAC
```vetra
at $env:$path::$default <- "std.signals" get .

# 1. Verify Bandpass Nyquist zone for a 70 MHz +/- 5 MHz IF signal sampled at fs = 40 MHz
$var: NyquistReport nyq <- SamplingEngine::analyze_bandpass(65.0e6, 75.0e6, 40.0e6);
assert(nyq.is_bandpass_zone_valid && nyq.nyquist_zone_k === 4u && nyq.spectrum_inverted);

# 2. Model 16-bit SAR ADC with 180 fs RMS aperture jitter & TPDF dither
$var: AdcModel sar_adc <- AdcModel {
    spec <- AdcSpec {
        arch <- AdcArchitecture::SuccessiveApproxSAR, resolution_bits_N <- 16u,
        v_ref_min <- -2.5, v_ref_max <- 2.5, sample_rate_hz <- 100000.0,
        oversampling_ratio_osr <- 1u, quantizer <- QuantizerMode::MidTread,
        dither <- DitherType::TriangularTPDF, aperture_jitter_rms_sec <- 180e-15
    }
};
$var: $arr[float64] digitized <- sar_adc.quantize_volts(&test_tone_1khz);
$var: ConverterMetrics iq_metrics <- sar_adc.measure_ieee1241(&digitized, 100000.0);
$var: SpectrumResult welch <- SpectrumAnalyzer::psd(&digitized, 100000.0, PsdMethod::WelchOverlapped, 8192u, 0.5, WindowKind::BlackmanHarris);

# 3. Design ZOH sinc droop compensator for 16-bit Current-Steering DAC playback
$var: DacModel dac <- DacModel { arch <- DacArchitecture::CurrentSteering, resolution_bits_N <- 16u, v_ref_min <- -2.5, v_ref_max <- 2.5, sample_rate_hz <- 100000.0 };
$var: FirFilter sinc_comp <- dac.design_zoh_sinc_compensator(31u, 0.45);
```

## 5. Example 3 — Non-Linear State-Space (`$stmac`) -> Equilibrium Trim + Taylor Jacobian + LPV Mesh + `Padé` LQR
```vetra
at $env:$path::$default <- "std.signals" get .
at $env:$path::$default <- "std.signals.linearize" get .

# Non-linear pendulum state: x = [theta, omega], dx = [omega, -(g/L)*sin(theta) - b*omega + u]
$var: NonlinearStateSpace pendulum_nl <- NonlinearStateSpace {
    f_dynamics <- fn(&$arr[float64] x, &$arr[float64] u, float64 t) -> $arr[float64] {
        $ret [x[1], -9.81 * sin(x[0]) - 0.15 * x[1] + u[0]];
    },
    h_output <- fn(&$arr[float64] x, &$arr[float64] u, float64 t) -> $arr[float64] { $ret [x[0]]; },
    num_states_n <- 2u, num_inputs_m <- 1u, num_outputs_p <- 1u, is_discrete <- false
};

# 1. Trim upright equilibrium (theta* = pi, omega* = 0, u* = 0) & extract Taylor Jacobian LTI
$var: OperatingPoint upright <- NonlinearLocalizer::find_operating_point(pendulum_nl, [3.14159265, 0.0], [0.0]);
$var: LinearStateSpace lti_upright <- NonlinearLocalizer::linearize_taylor_jacobian(pendulum_nl, upright, 0.0, JacobianDiffMode::AutoDiffDualNumber);

# 2. Discretize exact ZOH via Padé[13/13] matrix exp, verify modal/controllable canonical & design LQR
$var: LinearStateSpace lti_disc <- lti_upright.to_discrete(0.01, SsDiscretizeMethod::ExactZOHPade);
$var: (LinearStateSpace ccf_sys, Mat[float64] T_ccf) <-- lti_upright.to_canonical(CanonicalForm::ControllableCanonical);
$var: (Mat[float64] K_lqr, Mat[float64] P_are, $arr[cmplx-float64] cl_poles) <-- StateSpaceTools::lqr(lti_disc, eye(2), [[0.1]]);

# 3. Also build full-envelope Gain-Scheduled LPV Mesh & export hybrid $stmac!
$var: GainScheduledMesh lpv_mesh <- GainScheduledMesh::build_grid(pendulum_nl, [linspace(-3.14, 3.14, 9), linspace(-4.0, 4.0, 5)], [0.0]);
$var: $stmac pendulum_hybrid_fsm <- lpv_mesh.export_hybrid_stmac("pendulum_lpv_controller");
```

## 6. Example 4 — Real-Time `$pl` Streaming `NUPOLS` Convolution + Glitch-Free `SVF` + `NLMS` Echo Canceller
```vetra
at $env:$path::$default <- "std.signals" get .

# Zero-latency geometric Non-Uniformly Partitioned Overlap-Save (NUPOLS) reverb + adaptive NLMS
$var: PartitionedConvolverPl nupols <- PartitionedConvolverPl::from_impulse(&hall_ir_240k_samples, [64u, 128u, 256u, 512u, 2048u]);
$var: StateVariableFilter eq_svf <- StateVariableFilter { ic1eq <- 0.0, ic2eq <- 0.0 };
eq_svf.set_params_glitchfree(1250.0, 1.414, 48000.0);

$var: $arr[float64] nlms_w <- zeros(256u);
$var: $arr[float64] nlms_buf <- zeros(256u);

$pipeline: ($name <- "realtime_audio_dsp"; $mode <- streaming) {
    nupols.bind_pipeline($pl_in);
    $for: i in 0..frame.len() {
        $var: (float64 lp, float64 bp, float64 hp, float64 notch) <-- eq_svf.process_sample(frame[i]);
        $var: (float64 echo_hat, float64 clean_mic) <-- AdaptiveFilterSuite::nlms_step(far_end[i], lp + 0.3 * bp, $mut nlms_w, $mut nlms_buf, 0.25);
        $pl_out.push(clean_mic);
    }
}
```

---

# 12. ERROR MODEL, EDGE CASES, REAL-TIME OWNERSHIP & BENCHMARK GUIDANCE

## 1. `SignalsError` & Edge Cases

```vetra
@error_band("E12380..E12399")
$enum: SignalsError {
    NonPositiveSampleRate,         # fs <= 0.0
    NyquistFrequencyExceeded,      # cutoff_hz >= fs / 2.0 or negative cutoff
    UnstableIirPole,               # discrete pole |z| >= 1.0 or continuous Re(s) >= 0.0
    InvalidFilterOrder,            # order == 0 or odd order for bandpass/bandstop
    LengthMismatch,                # input/reference signal length mismatch in adaptive/convolve
    NonConvergentTrimPoint         # NonlinearLocalizer::find_operating_point failed to trim
}
```

| Condition / Operation | Behaviour | Notes |
| :--- | :--- | :--- |
| `IirDesigner` with `cutoff >= fs / 2.0` | `Err(SignalsError::NyquistFrequencyExceeded)` | Pre-warping `tan(pi * fc / fs)` blows up at `fs/2` |
| `filtfilt` on short signal (`len < 3 * padlen`) | `Err(SignalsError::LengthMismatch)` | Gustafsson initial condition requires `len > max(na, nb) * 3` |
| `StateVariableFilter::process_sample` | `O(1)` lock-free, **zero heap allocation** | Safe on hard-real-time `$pl` audio threads |
| `PartitionedConvolverPl` (`NUPOLS`) | `O(log N)` FFT per partition block | Pre-allocates ring buffers in `$vmem.$tier0_cache` on construction |

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `SignalsError` -> `@error_band("E12380..E12399")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 2. Thread-Safety, Memory Ownership & Testing

- **Thread-Safety & Ownership**: `DiscreteSignal[T]` owns its sample `$arr[T]` in `$vmem.$tier0_cache` / `$tier2_dram`. Filter designs (`SosCascade`, `FirFilter`) are immutable and `$sync`-safe; filter *delay states* (`StateVariableFilter`, `nlms_w`) are per-channel mutable state (`&mut self`).

```vetra
$test: "signals_filter_and_nyquist_smoke" {
    $var: DiscreteSignal[float64] imp <- SignalGen::unit_impulse(64u, 0, 1000.0);
    assert_true(abs(imp.energy() - 1.0) < 1e-12);
    assert_true(abs(imp.duration_sec() - 0.064) < 1e-12);
}
```


