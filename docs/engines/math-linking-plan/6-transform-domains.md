# PART 6: TRANSFORM FOLDERS

## Table of Contents

1. Folder table
2. Worked composite inversions
3. Conventions and regions
4. Bridges between transforms

# 1. FOLDER TABLE

| Folder | Capabilities | Links | Fallback chain | Honest limit |
| :--- | :--- | :--- | :--- | :--- |
| `transforms/laplacian` | forward transform, properties, ODE and system solving, transfer functions, region | R1 to R8, R14; partial fractions, residues, integral, limits, series | documented 20-rung ladder; numeric quadrature, tabulated data, asymptotics, rational and exponential-sum fits (documented) | no transform (growth faster than exponential order); region unknown stays unknown |
| `transforms/inv-laplacian` | inverse with `t`-domain conditions and distributions | R4 to R8; partial fractions, residues, special functions | chain of [part 2](2-linking-architecture.md) Section 2.2; numeric methods of [part 4](4-numeric-fallbacks.md) Section 4 | not a transform (does not tend to a limit of the admissible kind), methods disagree: undetermined |
| `transforms/fourier` | forward transform, series, distributions, uncertainty and Parseval relations | R1 to R3, R6 to R8; laplacian, residues, integral, hankel | documented 18-rung ladder; chirp, non-uniform, asymptotic, Prony type, distributional and noisy-data methods | only distributional or only principal value, stated |
| `transforms/inv-fourier` | inverse, series reconstruction, characteristic functions, deconvolution | fourier duality (one probe), residues, integral | table and duality, rational spectra by partial fractions with half-plane split, contour closing with Jordan conditions, oscillatory quadrature, FFT with aliasing checks, regularised inverse (documented) | ill-posed without noise level; jump values are midpoints; Gibbs not hidden |
| `transforms/z-tranform` (folder spelled this way) | forward, unilateral and bilateral, difference equations, sampling relations | R1, R4 to R8, R14; sequences, series, residues, laplacian | documented 19-rung ladder; truncated sums with tail bound, radius estimate, Prony and Pade fits (documented) | empty region: no transform |
| `transforms/inv-z-transform` | inverse for any region, power series, contour, deconvolution | partial fractions, residues, series | table, shift strip, partial fractions in `z^(-1)` with region side per pole, residues with the `n` regimes, long division or recurrence, circle FFT with two radii, asymptotics | region required; ambiguous input returns the family of regions |
| `transforms/mellin-transform` | forward and inverse with strips, harmonic sums, asymptotics | laplacian and fourier by exponential substitution, residues, series, integral | documented ladder; strip detection, log-substitution FFT, half-line quadrature, continuation, Barnes integrals (documented) | empty strip; inverse depends on the strip |
| `transforms/hankel-transform` | order `nu` forward and inverse, radial Fourier, Bessel operators | fourier, mellin, laplacian, integral, pde | documented ladder; Ogata, Longman, Levin, FFTLog, quasi-discrete transform | slowly decaying kernels need regularisation; order restrictions stated |

# 2. WORKED COMPOSITE INVERSIONS

## 2.1 Delay, repeated pole and complex pair

`F(s) = (s + 3) e^(-2s) / ((s + 1)^2 (s^2 + 4))`, causal.

1. R5: strip `e^(-2s)`, remember delay 2.
2. R4: `(s + 3)/((s + 1)^2 (s^2 + 4)) = A/(s + 1) + B/(s + 1)^2 + (C s + D)/(s^2 + 4)` with `A = 9/25`, `B = 2/5`, `C = -9/25`, `D = -1/25`.
3. Rows per pole, with `u = t - 2`:
   `f(t) = H(u) [ 0.36 e^(-u) + 0.4 u e^(-u) - 0.36 cos 2u - 0.02 sin 2u ]`.
4. Checks: recombination of the fractions; `f` and `f'` vanish at `u = 0+`, consistent with `F` of order `s^(-3)`; independent numeric inversion (Talbot, 32 nodes) of the undelayed part: `u = 0.5`: 0.128318919630; `u = 1`: 0.411215287911; `u = 2`: 0.407436681972; agreement better than `1e-9`.

## 2.2 Further reference inversions (values at `t = 1`)

| `F(s)` | Route | `f(t)` | `f(1)` |
| :--- | :--- | :--- | :--- |
| `1/(s^2 + 1)^2` | repeated complex pair | `(sin t - t cos t)/2` | 0.150584339470 |
| `ln((s + 2)/(s + 1))` | R7: invert `F'`, divide by `-t` | `(e^(-t) - e^(-2t))/t` | 0.232544157935 |
| `e^(-sqrt s)` | special row (branch point; partial fractions do not apply) | `e^(-1/(4t)) / (2 sqrt(pi) t^(3/2))` | 0.219695644734 |
| `1/((s - 1)(s - 2))` | partial fractions; right half-plane poles | `e^(2t) - e^t` | at `t = 0.5`: 1.069560557759 |

## 2.3 One rational `X(z)`, two regions

`X(z) = 1/((1 - 0.5 z^(-1))(1 - 2 z^(-1))) = -(1/3)/(1 - 0.5 z^(-1)) + (4/3)/(1 - 2 z^(-1))`.

| `n` | `\|z\| > 2` (causal) | `0.5 < \|z\| < 2` (contains the unit circle) |
| :-: | :--- | :--- |
| -2 | 0 | -1/3 |
| -1 | 0 | -2/3 |
| 0 | 1 | -1/3 |
| 1 | 5/2 | -1/6 |
| 2 | 21/4 | -1/12 |
| 3 | 85/8 | -1/24 |

The annulus column was confirmed by a 256-point unit-circle sum.

# 3. CONVENTIONS AND REGIONS

- Laplace: the specification distinguishes unilateral `0-`, bilateral, `0+`, the moment generating form and the Carson form (documented). Every row states its convention; conversion is an explicit reduction.
- Fourier: a convention pair `(ca, cb)`; conversion changes **both** the factor and the frequency argument (documented). Replace the scalar `eng_conv_scale` by this.
- Regions are part of the result and are recomputed after cancellation.
- Distributions (impulses, their derivatives, principal value, finite part) are result atoms, not errors.

# 4. BRIDGES BETWEEN TRANSFORMS

| Bridge | Condition |
| :--- | :--- |
| Laplace to Fourier by `s = i w` | imaginary axis strictly inside the region; on the boundary add distributional terms |
| Z to DTFT by `z = e^(iw)` | unit circle inside the region |
| sampled Laplace to Z | stated sampling convention including the value at jumps; aliasing |
| Mellin to bilateral Laplace by `x = e^(-t)` | strip maps to region |
| radial Fourier to Hankel | dimension fixes the order |
| generating function to Z by `w = 1/z` | formal or convergent, stated |

Each bridge costs one sibling hop ([part 2](2-linking-architecture.md) Section 5).
