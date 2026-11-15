Scope: Exhaustive catalog of the discrete Hilbert and Radon families of transforms and their inverses: the discrete Hilbert transform on Z and Z_N (exact kernel 2/(pi*n) for odd n, periodised cot kernels for even and odd N, DFT-based transform with its Nyquist and DC conventions, circulant and Toeplitz algebra), FIR types III/IV and IIR allpass Hilbert transformers (exact coefficients, half-band relation, Gibbs constants, measured window, least-squares and minimax errors, image-rejection formulas), the analytic signal with envelope and instantaneous-frequency estimators and their noise laws, the strict discrete Bedrosian theorem, discrete Kramers-Kronig and minimum-phase folding, discrete conjugate functions, Poisson, Cauchy and Stieltjes kernels and the alternate-point Hilbert quadrature, discrete Hilbert pairs of wavelets (Selesnick, dual-tree), the finite Radon transform on Z_p**2, Z_N**2 and finite-field planes (exact inversion, projection-slice theorem, range, singular values, incidence codes, finite ridgelets), the Mojette transform and Katz criterion, discrete tomography (Ryser, Gale-Ryser, switching components, ghosts, Gardner-Gritzmann, complexity), Beylkin discrete Radon, pseudo-polar FFT, fast slant stack, linogram and fast hierarchical Radon/Hough algorithms, filtered back-projection with exact discrete ramp, Shepp-Logan, cosine, Hamming and Hann kernels, fan-beam and short-scan formulas, Fourier reconstruction and gridding, algebraic reconstruction (Kaczmarz, ART, SIRT, SART, CGLS) with convergence statements, sinogram range conditions, ill-posedness, Tikhonov, truncated SVD and total-variation regularisation, discrete Abel, Mellin-Abel, Hough, ridgelet and curvelet links, Toeplitz, Hankel and circulant views, and a fallback part on fast approximate, gridding, sparse-view, Krylov, splitting and empirical-mode methods. Pairs, identities and counts were machine-checked in pure Python unless marked as textbook statements.

==================== DISCRETE HILBERT TRANSFORM: EXACT KERNELS AND OPERATOR FACTS ====================

Ideal kernel on Z, norms and boundedness:

Kernel values: h[n] = 2/(pi*n) for odd n and 0 for even n (including n = 0) has h[+-1] = +-0.636620, h[+-3] = +-0.212207, h[+-5] = +-0.127324, h[+-7] = +-0.090946, h[+-9] = +-0.070736, h[+-11] = +-0.057875, h[+-13] = +-0.048971, h[+-15] = +-0.042441 (h is odd, h[-n] = -h[n])
Unit l2 norm of the kernel: sum_n h[n]**2 = (8/pi**2)*sum_(n odd, n>0) 1/n**2 = (8/pi**2)*(pi**2/8) = 1, consistent with the unit-modulus response -i*sgn(w) and Parseval
Kernel is not absolutely summable: sum_(odd n, abs(n)<=L) abs(h[n]) = (4/pi)*sum_(odd n<=L) 1/n grows like (2/pi)*ln L, so the ideal transformer is not BIBO stable (bounded input x[n] = sgn(h[-n]) on abs(n) <= L gives output h*x at n = 0 of size (2/pi)*ln L)
Operator is an isometry on the subspace X(0) = X(pi) = 0: on l2(Z) it has norm 1, annihilates exactly the DC and Nyquist spectral lines, and H applied twice gives -I on that subspace
Boundedness on l**p: the discrete Hilbert transform with kernel h is bounded on l**p(Z) for 1 < p < infinity, unbounded on l**1 and on l**infinity, and of weak type (1,1) (discrete Riesz/Calderon-Zygmund theory, textbook statement not machine-checked)
Orthogonality: for real x in l2, sum_n x[n]*(Hx)[n] = 0 because the response -i*sgn(w) is purely imaginary and odd, so <x, Hx> = integral of -i*sgn(w)*abs(X(w))**2 dw/(2*pi) = 0
Commutation: H commutes with every shift and with every LTI system, and anticommutes with modulation by (-1)**n up to the swap w -> w + pi (H{(-1)**n*x} = -(-1)**n*H{x} for kernels of odd support, because h[n]*(-1)**n = -h[n])
Time reversal: H{x[-n]}[n] = -(Hx)[-n] (the output of reversed input is the negative of the reversed output), so H maps even sequences to odd sequences and odd sequences to even sequences

Hilbert-type inequalities and finite sections:

Hilbert matrix norm: the infinite Hilbert matrix (1/(i + j + 1))_(i,j>=0) has operator norm pi on l2 (Hilbert inequality, best constant pi, spectrum [0, pi] purely continuous)
Slow convergence of finite Hilbert matrices: the n x n sections of (1/(i + j + 1)) have spectral norms 1.69594 (n = 8), 1.99843 (n = 32), 2.21686 (n = 128), 2.30381 (n = 256), approaching pi only logarithmically in n (power-iteration values)
Finite Toeplitz section of the ideal transformer: T_n with entries h[j - k] is real skew-symmetric with spectral norm < 1, measured 0.97733 (n = 4), 0.99997 (n = 8), 0.999995 (n = 16 to 64), tending to 1 from below
Avram-Parter singular-value law: since the symbol -i*sgn(w) has constant modulus 1, all but o(n) singular values of T_n(h) tend to 1 (the finite sections are almost orthogonal), and T_n(h) has zero eigenvalue at least for odd n (skew-symmetric of odd order)
Skew-symmetric section: T_n(h)**T = -T_n(h), so eigenvalues come in pairs +-i*s and the Hermitian matrix i*T_n(h) has spectrum symmetric about 0

Z_N Hilbert transform and its DFT multiplier:

Multiplier on Z_N for even N: m[0] = 0, m[k] = -i for 1 <= k < N/2, m[N/2] = 0, m[k] = +i for N/2 < k < N; the Nyquist line is annihilated (sgn(pi) read as 0)
Multiplier on Z_N for odd N: m[0] = 0, m[k] = -i for 1 <= k <= (N-1)/2, m[k] = +i for (N+1)/2 <= k <= N-1 (no Nyquist bin exists)
Even-N circulant kernel: h_N[n] = (2/N)*cot(pi*n/N) for odd n and 0 for even n, the inverse DFT of the multiplier (verified for N = 6, 8, 10, 12); it equals the periodic summation sum_m h[n + m*N] of the ideal kernel
Odd-N circulant kernel: h_N[n] = (1/N)*(cot(pi*n/N) - cos(pi*n)/sin(pi*n/N)) = (cos(pi*n/N) - (-1)**n)/(N*sin(pi*n/N)) for n != 0 and h_N[0] = 0 (verified for N = 5, 7, 9, 11)
N = 8 circulant kernel values: h_8 = [0, 0.603553, 0, 0.103553, 0, -0.103553, 0, -0.603553] with 0.603553 = (1 + sqrt(2))/4 and 0.103553 = (sqrt(2) - 1)/4
N = 7 circulant kernel values: h_7 = [0, 0.625898, -0.068796, 0.179137, -0.179137, 0.068796, -0.625898]
Kernel symmetry: h_N[N - n] = -h_N[n], so the circulant matrix is real skew-symmetric; the even-N kernel vanishes at even n and satisfies h_N[N/2 + j] = -h_N[N/2 - j]
Square of the operator (even N): H**2 x = -x + mean(x) + (X[N/2]/N)*(-1)**n, i.e. H**2 = -(I - P_0 - P_(N/2)) with P_0, P_(N/2) the rank-one projectors onto the constant and the Nyquist vector (verified to 4e-16)
Square of the operator (odd N): H**2 = -(I - P_0), so H is an isometry on the zero-mean subspace of dimension N - 1
Spectrum of the circulant H (even N): eigenvalue -i with multiplicity N/2 - 1, +i with multiplicity N/2 - 1, and 0 with multiplicity 2; (odd N): -i and +i each with multiplicity (N - 1)/2 and 0 with multiplicity 1
Rank and null space: rank H = N - 2 (even N) or N - 1 (odd N); the null space is spanned by the constant vector and, for even N, by (-1)**n
Orthogonality on Z_N: for real x, sum_n x[n]*(Hx)[n] = 0 (H real skew-symmetric) and sum_n abs(Hx[n])**2 = sum_n abs(x[n])**2 - abs(X[0])**2/N - abs(X[N/2])**2/N (even N)
Real-sequence formula: for real x of even length N, (Hx)[n] = (2/N)*sum_(k=1..N/2-1) (Re X[k]*sin(2*pi*k*n/N) + Im X[k]*cos(2*pi*k*n/N)) (verified to 5e-15 for N = 16)
Consistency with conjugate functions: H sends cos(2*pi*k*n/N) to sin(2*pi*k*n/N) and sin(2*pi*k*n/N) to -cos(2*pi*k*n/N) for 0 < k < N/2, the discrete analogue of the conjugate-function rule cos -> sin, sin -> -cos
Cost via FFT: two transforms of length N (one forward, one inverse) and N multiplications by 0, +-i (sign changes and swaps only), O(N*log N) in total; for real input a real-to-complex transform of N/2 + 1 bins halves the work
Direct convolution cost: an M-tap FIR approximation costs about M/4 multiplications per sample for the ideal type III taps (half of the taps vanish and antisymmetry pairs the rest)
Periodic wrap-around error: applying the DFT Hilbert transform to a non-periodic record treats it as periodic; the output is exact only for combinations of whole-bin sinusoids with 0 < k < N/2
Overlap-save use of a length-M FIR approximation h~: with block length N, N - M + 1 output samples per block are valid and M - 1 are discarded, the input blocks overlapping by M - 1 samples
Number-theoretic Hilbert transform (Kak): the discrete Hilbert transform extends to Z_p with p prime by replacing e**(2*pi*i/N) with an element of the finite field, and produces orthogonal discrete sequences (definition level, not machine-checked)

Library conventions for the analytic signal:

DFT analytic-signal weights (even N): h_a = [1, 2, ..., 2, 1, 0, ..., 0] with 1 at k = 0 and k = N/2, 2 for 1 <= k < N/2 and 0 for N/2 < k < N, giving x_a = IFFT(FFT(x)*h_a) with Re x_a = x exactly for real x
DFT analytic-signal weights (odd N): h_a[0] = 1, h_a[k] = 2 for 1 <= k <= (N-1)/2 and 0 otherwise
scipy.signal.hilbert and MATLAB hilbert both return the analytic signal x + i*H{x} with these weights (not the Hilbert transform alone); the Hilbert transform is the imaginary part of the output, and the DC and Nyquist lines stay in the real part
Zero-phase real part: the real part of x_a equals x to rounding error for real input, a useful self-check of an analytic-signal implementation

==================== FIR AND IIR HILBERT TRANSFORMERS: EXACT FORMULAS AND MEASURED ERRORS ====================

Type III (odd length M + 1, M even) exact truncation:

Ideal type III taps: h[n] = 2/(pi*(n - M/2)) for n - M/2 odd and 0 for n - M/2 even (including the centre); M = 6 gives [-0.212207, 0, -0.636620, 0, 0.636620, 0, 0.212207]
Rectangular type III amplitude: H(w) = -i*e**(-i*w*M/2)*A(w) with A(w) = sum_(k odd, 1<=k<=M/2) (4/(pi*k))*sin(k*w), the partial sum of the Fourier series of the unit square wave on (0, pi)
Gibbs limit of the rectangular design: max_w A(w) -> (2/pi)*Si(pi) = 1.178980 as M -> infinity (17.9 percent overshoot) near w = 0 and w = pi, independent of M
Measured peak of A(w) for the rectangular type III design: 1.273240 (M = 2), 1.200422 (M = 6), 1.188357 (M = 10), 1.180284 (M = 30), 1.179113 (M = 100), 1.178988 (M = 402)
Rectangular amplitude at the band centre: A(pi/2) = 1.273240 (M = 2), 0.848826 (M = 6), 1.103474 (M = 10), 0.921583 (M = 14), 1.063054 (M = 18); the error at w = pi/2 alternates in sign and decays like 1/M
Choice of M for the ideal taps: for M = 4m the end taps h[0] = h[M] = 0 and the filter is effectively of length M - 1, so use M = 4m + 2 (length 4m + 3) to have nonzero end taps
Operation count of the ideal design with M = 4m + 2: 2m + 2 nonzero taps, hence m + 1 multiplications per output sample after pairing antisymmetric taps
Chebyshev form of the amplitude: a type III amplitude is A(w) = sin(w)*sum_(k=0..M/2-1) c_k*cos(k*w), a trigonometric polynomial times sin(w), since sin(k*w) = sin(w)*U_(k-1)(cos w) with U the Chebyshev polynomial of the second kind
Forced zeros of type III: A(0) = A(pi) = 0, so the approximation band must be [w1, pi - w1]; no type III filter can have unit amplitude at w = 0 or w = pi

Type IV (even length, M odd) exact truncation:

Ideal type IV taps: h[n] = 1/(pi*(n - M/2)) at half-integer offsets n - M/2 (sin**2 of a half-integer multiple of pi/2 equals 1/2), verified by numerical inverse DTFT: h = 0.636620 at offset +-1/2 and 0.212207 at offset +-3/2
Rectangular type IV amplitude: A(w) = sum_(j=1..(M+1)/2) (2/(pi*(j - 1/2)))*sin((j - 1/2)*w); for M = 9 it equals 0.991777 at w = pi/2 and 0.999026 at w = 0.9*pi
Chebyshev form of type IV: A(w) = sin(w/2)*sum_(k=0..(M-1)/2) b_k*cos(k*w), a forced zero at w = 0 only and a free value at w = pi, so the band [w1, pi] can be approximated
Half-sample delay of type IV: the group delay is M/2 samples (odd multiple of 1/2), so its output is misaligned with a delayed integer-delay copy of the input and the analytic signal needs a fractional-delay branch
No zero at the Nyquist frequency makes type IV the choice for bands reaching pi; its taps h = 1/(pi*(n - M/2)) are all nonzero, costing twice the multiplications of type III for the same length

Half-band relation:

Hilbert transformer from a half-band lowpass: with g[n] = sin(pi*n/2)/(pi*n) the ideal half-band lowpass (G(w) = 1 for abs(w) < pi/2), h[n] = 2*g[n]*sin(pi*n/2) (checked for n = 1..11), i.e. H(w) = -i*(G(w - pi/2) - G(w + pi/2))
Zeros at even offsets: the half-band property g[2m] = 0 for m != 0 is what makes every second tap of the ideal Hilbert transformer vanish
Hilbert transformer as shifted half-band: for any real symmetric half-band lowpass g with G(w) + G(w + pi) = 1 (g[2m] = delta[m]/2), the odd-tap filter 2*g[n]*sin(pi*n/2) has response -i*(2*G(w - pi/2) - 1) on 0 < w < pi, so the Hilbert amplitude error at w is twice the half-band error at w - pi/2

Windowed type III designs (measured max abs(A(w) - 1) on the band, ideal taps times window):

Windowed design table, M = 30 and M = 60, band [0.1*pi, 0.9*pi]: rectangular 0.09982 and 0.06731; Hamming 0.02189 and 0.00268; Hann 0.02226 and 0.00372; Blackman 0.09888 and 0.00035
Windowed design table, M = 60, band [0.05*pi, 0.95*pi]: rectangular 0.09791; Hamming 0.01857; Hann 0.02226; Blackman 0.09888 (the band edge sets the floor: the window transition width must fit inside [0, w1])
Kaiser-window type III designs (measured, band [0.1*pi, 0.9*pi]): beta = 3, M = 30 gives 0.017874; beta = 5, M = 30 gives 0.01446 and M = 60 gives 0.002123; beta = 8, M = 60 gives 0.000151
Kaiser-window type III designs (measured, band [0.05*pi, 0.95*pi]): beta = 5, M = 60 gives 0.013434; beta = 8, M = 60 gives 0.085169 (a larger beta widens the transition into the band)
Window rule for Hilbert transformers: the amplitude error is limited by the window main-lobe width compared with w1, not by sidelobes alone; a window with main-lobe half-width above w1 leaves a ripple of order one near the band edges (rows above)

Optimal (least-squares and minimax) type III and IV designs:

Least-squares type III: the coefficients c solve the normal equations G*c = r with G[j,k] = integral over the band of sin(j*w)*sin(k*w) dw and r[j] = integral of sin(j*w) dw, measured maximum error 0.054269 for M = 20 on [0.1*pi, 0.9*pi]
Minimax type III by Lawson iteration (weights w_i <- w_i*abs(e_i), 300 passes; values are upper bounds on the minimax error): M = 10, 20, 30 give 0.1018, 0.02278, 0.002709 on [0.1*pi, 0.9*pi] and 0.3004, 0.1329, 0.04259 on [0.05*pi, 0.95*pi]
Minimax type IV by Lawson iteration (upper bounds): M = 9, 19, 29 give 0.1329, 0.02059, 0.00355 on [0.1*pi, pi] and 0.3415, 0.1227, 0.04758 on [0.05*pi, pi]
Rapid decay of the minimax error: passing from M = 10 to 20 to 30 at fixed w1 = 0.1*pi reduces the Lawson upper bound by factors 4.5 and 8.4 (values above), i.e. faster than any fixed power of M for fixed w1
Remez exchange for Hilbert transformers: the weighted approximation problem of A(w) = sin(w)*P(cos w) (type III) or sin(w/2)*P(cos w) (type IV) to 1 has a Haar subspace after dividing by the forced-zero factor, so the equiripple solution exists, is unique and has M/2 + 1 alternations (type III, M/2 coefficients) by the alternation theorem

IIR allpass Hilbert pair:

Allpass section of z**-2: A_a(z) = (a**2 - z**-2)/(1 - a**2*z**-2), |a| < 1, realised as y[n] = a**2*(x[n] + y[n-2]) - x[n-2]; poles at z = +-a, zeros at z = +-1/a, magnitude exactly 1 on the unit circle
Eight-pole Hilbert pair (Niemitalo coefficients): path A = z**-1 * prod_i A_(a_i)(z) with a = 0.6923878, 0.9360654322959, 0.9882295226860, 0.9987488452737 and path B = prod_i A_(b_i)(z) with b = 0.4021921162426, 0.8561710882420, 0.9722909545651, 0.9952884791278 (a unit delay precedes the first set)
Phase accuracy of the eight-pole pair: |arg(B(e**(i*w))/A(e**(i*w))) - 90 degrees| <= 0.7032 degrees on [0.002*pi, 0.998*pi] (0.7019 on [0.02*pi, 0.98*pi]), measured on a 10**5-point grid; both branches have unit magnitude exactly
Image rejection of a phase error: if the quadrature branch has gain g and phase error delta, the ratio of the negative-frequency to the positive-frequency component of x_a = path1 + i*path2 is abs((1 - g*e**(-i*delta))/(1 + g*e**(i*delta))); for g = 1 this is tan(delta/2), about delta/2
Image rejection numbers: delta = 0.7032 degrees gives -44.24 dB; a gain error g = 1.01 with delta = 0 gives -46.06 dB (about 20*log10(0.005)); delta = 0.05 rad gives -32.04 dB
Half-band origin of IIR Hilbert pairs: the two allpass branches of an allpass-based half-band IIR filter (Renfors-Saramaki, Schussler-Steffen), frequency-shifted by pi/2, form a Hilbert pair whose phase-difference ripple equals the half-band stopband ripple (textbook construction, not machine-checked)
Order versus bandwidth: for a pair approximating 90 degrees on [w1, pi - w1] the phase error decreases geometrically with the number of sections at fixed w1 and grows as w1 shrinks; an elliptic-function design is optimal in the equiripple sense (textbook)
First-order allpass for fractional delay: A(z) = (a + z**-1)/(1 + a*z**-1) has DC group delay (1 - a)/(1 + a), so a = (1 - tau)/(1 + tau) gives delay tau; tau = 1/2 gives a = 1/3 (used for half-sample delay in Hilbert-pair wavelet design)

==================== ANALYTIC SIGNAL, ENVELOPE AND INSTANTANEOUS FREQUENCY: ESTIMATORS AND ERRORS ====================

Exactness and leakage of the DFT analytic signal:

Exactness condition: the DFT analytic signal of a length-N record is exact (Im x_a = H x with the continuous-time meaning) only when the record is a combination of whole-bin sinusoids with bins 0 < k < N/2; DC and Nyquist components appear in the real part with zero imaginary part
Non-integer bin tone, centre error: for x[n] = cos(2*pi*3.5*n/N) the error of the DFT-based imaginary part against sin(2*pi*3.5*n/N) is 0.01226 (N = 64), 0.01251 (N = 256), 0.01253 (N = 1024) at the record centre, a constant independent of N
Non-integer bin tone, rms error: for bins 3.5 the rms error over the record is 0.2436 (N = 64), 0.24231 (N = 256), 0.24223 (N = 1024), and for bins 3.25 it is 0.17022, 0.17058, 0.17092, i.e. N-independent: the leakage error does not decay with record length
Non-integer bin tone, end error: the maximum error for bins 3.5 grows like log N: 1.3907 (N = 64), 2.0862 (N = 256), 2.9115 (N = 1024); the error is concentrated at the two record ends (periodic wrap-around of the sin(w*n) discontinuity)
Envelope distortion at leakage: for bins 3.5 and N = 64 the estimated envelope abs(x_a[n]) ranges over [0.6563, 1.5009] instead of the constant 1; for bins 3.25 over [0.3182, 1.1448]; for an integer bin it is 1 to rounding error
Remedies for the end error: taper with a window and discard ends (record the window-normalised envelope), extend the record by symmetric or AR extrapolation, or use an FIR transformer on a longer record (see the fallback part)

Strict discrete Bedrosian theorem:

Strict discrete Bedrosian theorem (DFT form, even N): if a is real with DFT support on bins abs(k) <= b and c is real with DFT support on bins b < abs(k) < N/2 - b, then H{a*c} = a*H{c} exactly (verified to 8e-16 for b = 2, 5, 10, N = 64)
Closed support fails: if c may have a bin exactly at abs(k) = b (or at N/2 - b), the identity can fail; measured error 7.9e-4 for random coefficients with b = 5, N = 64, because the product then has a DC (or Nyquist) component that H deletes while a*Hc keeps
Overlapping spectra: for a on bins 0..10 and c on bins 6..19 (N = 64) the identity fails with error 5.5e-3 (random coefficients), the Bedrosian error being the energy of the product's spectrum on the overlap region
DC edge mechanism: for a = cos(w_m*n + alpha), c = cos(w_m*n + beta) the DC term of a*c is cos(alpha - beta)/2 while the DC term of a*Hc is sin(beta - alpha)/2, so H{a*c} != a*H{c} unless sin(beta - alpha) = 0
AM-FM tone: for x[n] = (1 + m*cos(w_m*n))*cos(w_0*n) with w_m < w_0 and w_0 + w_m < pi (strict, bins on the grid) the analytic signal is (1 + m*cos(w_m*n))*e**(i*w_0*n) exactly and the envelope estimate abs(x_a) = 1 + m*cos(w_m*n) is exact
Carrier-edge condition: for a general a the carrier must satisfy w_0 > w_a (a's cutoff) and w_0 < pi - w_a; amplitude modulation indices m > 1 (phase reversals) violate nothing in the theorem but make arg(x_a) jump by pi, and the instantaneous frequency estimate then contains impulses

Instantaneous frequency estimators:

Phase-difference IF estimator: w_hat[n] = arg(x_a[n+1]*conj(x_a[n])) in (-pi, pi], exact for A*e**(i*(w_0*n + phi)); for A*cos(w_0*n + phi) with the DFT analytic signal it is exact for integer bins
Central-difference IF estimator: w_hat[n] = (1/2)*arg(x_a[n+1]*conj(x_a[n-1])) is unambiguous only for abs(w) < pi/2 and exact for a pure tone; it halves the unambiguous range
Noise law of the lag-1 phase-difference estimator: for a complex tone A*e**(i*w*n) in complex white Gaussian noise of total variance sigma**2 and SNR = A**2/sigma**2 >> 1, var(w_hat - w) = 1/SNR (Monte Carlo 0.00999 at 20 dB and 0.000996 at 30 dB)
Noise law of the lag-2 (central) estimator: var(w_hat - w) = 1/(4*SNR) for complex white noise (Monte Carlo 2.48e-4 against 2.5e-4 at SNR = 1000), at the price of halving the unambiguous band
Phase-noise origin: at high SNR each phase sample has noise variance sigma**2/(2*A**2) = 1/(2*SNR); the lag-L difference has variance 1/SNR and, divided by L**2, gives 1/(L**2*SNR)
Threshold effect: below an SNR of the order of 10 dB the phase-difference estimator develops cycle slips (phase differences wrapped by 2*pi) and the variance law above no longer applies (textbook FM-threshold behaviour, not machine-checked)
Instantaneous frequency of a real record from real noise: when the analytic signal is formed by a Hilbert transform of noisy real data, the noise in the imaginary part is the Hilbert transform of the real noise and is correlated, so the 1/SNR law is not valid; the MC checks above are for independent complex noise
DESA-1 (backward-difference energy separation): with Psi[x][n] = x[n]**2 - x[n-1]*x[n+1] and y[n] = x[n] - x[n-1], Omega = arccos(1 - (Psi[y][n] + Psi[y][n+1])/(4*Psi[x][n])) and abs(a[n]) = sqrt(Psi[x][n]/sin(Omega)**2) are exact for A*cos(w*n + phi) (checked: A = 1.7, w = 0.9 recovered to 1e-15)
Teager energy for AM-FM: for x[n] = a[n]*cos(phi[n]) with slowly varying a and phi the Teager energy is approximately a[n]**2*sin(phi'[n])**2 with an error of the order of the second differences of a and phi

Minimum-phase and cepstral folding:

Folded cepstrum for minimum phase (even N): with c[n] the inverse DFT of log abs(X[k]), the minimum-phase log spectrum is the DFT of c_min[0] = c[0], c_min[n] = 2*c[n] for 1 <= n < N/2, c_min[N/2] = c[N/2], c_min[n] = 0 for N/2 < n < N (verified: exp(DFT(c_min)) reproduces a minimum-phase FIR to 2e-14 for N = 256)
Phase from magnitude on Z_N: for a minimum-phase system the phase is arg X[k] = -(H log abs(X))[k] on Z_N (the discrete Hilbert transform of the log magnitude) when the cepstrum aliasing is negligible; the error is the cepstral tail beyond N/2

==================== DISCRETE KRAMERS-KRONIG, CONJUGATE FUNCTIONS AND KERNEL TRANSFORMS ====================

Discrete Kramers-Kronig relations:

Discrete Kramers-Kronig on Z_N (even N): for a real sequence x with x[n] = 0 for N/2 < n < N (causal with half-length support, x[0] and x[N/2] free) the DFT X = X_R + i*X_I satisfies X_I = -H{X_R} exactly, with H the even-N DFT Hilbert transform on the frequency index (verified for N = 32, 64)
Converse relation: X_R[k] = (H{X_I})[k] + x[0] + (-1)**k*x[N/2] for the same sequences (verified for N = 32), i.e. the real part is recovered from the imaginary part up to the two real constants carried by x[0] and x[N/2]
Zero-padding for FIR responses: a real FIR response of length L is causal with half-length support after zero-padding to N >= 2*L, so the Kramers-Kronig pair holds exactly on the N-point DFT grid; with N < 2*L the relation holds only approximately (time aliasing)
Causality in the time domain: for real causal x the odd part satisfies x_o[n] = sgn[n]*x_e[n] (sgn[0] = 0), so x[n] = x_e[n]*(1 + sgn[n]) - x_e[0]*delta[n], the origin of the frequency-domain Hilbert relation Im X = -H{Re X} on the circle
Maclaurin (Ohta-Ishida) discretisation of the continuous Kramers-Kronig integral: chi_1(w_j) = (2/pi)*(2*dw)*sum over i with i + j odd of w_i*chi_2(w_i)/(w_i**2 - w_j**2) (alternate-point rule, no singular term); for a Lorentz oscillator 1/(1 - w**2 - 0.3*i*w) with dw = 0.01 and range [0, 600] the error is about 3e-10 at w = 0.5, 0.9, 1.3, 2.0
Truncation error of discrete Kramers-Kronig: neglecting chi_2 beyond W changes chi_1 by about (2/pi)*integral from W to infinity of chi_2/w dw, which for chi_2 = O(w**-3) is O(W**-3) (one subtraction, e.g. at w = 0, improves it by a further factor w**2/W**2)
Sum rules on the sampled axis: sum_k X_I[k] = 0 and X_I[0] = X_I[N/2] = 0 for real sequences (Hermitian symmetry), the DFT counterparts of the vanishing of the odd part's DC value

Discrete conjugate function and Poisson kernels:

Conjugate function on the circle: for X(w) = sum_n c_n*e**(i*n*w) the conjugate is X~(w) = sum_n (-i*sgn(n))*c_n*e**(i*n*w) and X + i*X~ = c_0 + 2*sum_(n>0) c_n*e**(i*n*w), the boundary value of the analytic function c_0 + 2*sum_(n>0) c_n*z**n in the unit disc
Discrete (Z_N) conjugate function: the even-N or odd-N DFT Hilbert transform above is the conjugate function of the trigonometric polynomial interpolating the data, with the Nyquist coefficient (even N) set to zero
Poisson extension on Z: u(r*e**(i*w)) = sum_n c_n*r**abs(n)*e**(i*n*w) with Poisson kernel sequence P_r[n] = r**abs(n) (0 <= r < 1), conjugate extension v = sum_n (-i*sgn(n))*c_n*r**abs(n)*e**(i*n*w), and u + i*v analytic in the disc
Periodised discrete Poisson kernel: sum_(m in Z) r**abs(n + m*N) = (r**n + r**(N - n))/(1 - r**N) for 0 <= n < N (verified for r = 0.8, N = 7)
Riesz projection: for X(w) = sum_n c_n*e**(i*n*w) the projection P_+ X = sum_(n>=0) c_n*e**(i*n*w) equals (X + i*X~ + c_0)/2 in terms of the conjugate function, and P_+ is bounded on L**p(T) exactly for 1 < p < infinity (M. Riesz)
Hardy-space characterisation: a real sequence x is the real part of a causal sequence with analytic extension in abs(z) > 1 iff X_I = -H{X_R} on the circle (Titchmarsh/Paley-Wiener type theorem for the circle, textbook)
Cauchy transform of an atomic measure on Z: C(z) = sum_n x[n]/(z - n) has boundary values with Im C(t + i*0) = -pi*sum_n x[n]*delta(t - n) and Re C(t + i*0) = PV sum_n x[n]/(t - n), the Hilbert transform (times pi) of the atomic measure
Cot kernel from periodic images: for x periodic with period N, sum_(n in Z) x[n]/(t - n) = sum_(r=0..N-1) x[r]*(pi/N)*cot(pi*(t - r)/N) (checked at t = 0.37, N = 5, residual 3e-8 from the finite truncation), and sum_(n in Z) 1/(t - n) = pi*cot(pi*t); sampling t at half-integers recovers the circulant kernels (2/N)*cot(pi*n/N)
Stieltjes transform of a discrete measure: S(z) = sum_k w_k/(z - t_k) with weights w_k >= 0 and distinct atoms t_k; it maps the upper half-plane into the lower, and Im S(x + i*y) = -y*sum_k w_k/((x - t_k)**2 + y**2) (Poisson-smoothed measure)
Stieltjes inversion for atoms: w_k = lim_(y -> 0+) i*y*S(t_k + i*y), and for an interval (a, b) without atoms at the endpoints mu((a, b)) = -(1/pi)*lim_(y -> 0+) integral(a..b) Im S(x + i*y) dx (Stieltjes-Perron)
Alternate-point Hilbert quadrature: for f analytic in the strip abs(Im t) < a, (Hf)(j*D) = sum_(n odd) 2*f((j - n)*D)/(pi*n) + O(exp(-pi*a/D)) is exactly the discrete Hilbert transformer applied to the samples (checked for f = 1/(1 + t**2), Hf = t/(1 + t**2): errors 0.04517, 0.001497, 3.35e-6, 1.17e-11 for D = 1, 1/2, 1/4, 1/8 against exp(-pi/D) = 0.0432, 0.00187, 3.49e-6, 1.22e-11)
Exactness for bandlimited data: if the continuous function f is bandlimited to abs(w) < pi/D then the samples of Hf at j*D equal the discrete Hilbert transform of the samples of f (no error), which is why the discrete kernel 2/(pi*n) (not 1/(pi*n)) is the correct sampled kernel
Failure of the naive sampled kernel: the sequence 1/(pi*n) (n != 0, zero at 0) has DTFT -i*(pi - w)/pi on (0, 2*pi), not a Hilbert multiplier; as a quadrature of the principal value it converges only linearly: for f = 1/(1 + t**2) the errors are 0.1573, 0.1019, 0.0489, 0.0244, 0.0126 for D = 1, 1/2, 1/4, 1/8, 1/16 (about 0.2*D), against exponential convergence of the alternate-point rule above

Hilbert pairs of wavelets:

Hilbert partner of a wavelet basis: the Hilbert transform is unitary and commutes with shifts and dilations, so for any orthonormal wavelet basis {psi_(j,k)} the set {H psi_(j,k)} is again an orthonormal basis of L2; the difficulty is that H psi must again come from a finitely supported filter bank
Partner of a scaling function is not a scaling function: H phi has Fourier transform -i*sgn(w)*Phi(w), which jumps at w = 0 where Phi(0) = 1, so H phi can not satisfy the continuity condition of a scaling function; the Hilbert-pair partner psi_g = H psi_h uses a different scaling function phi_g
Selesnick half-sample-delay condition: if the scaling filters of two orthonormal wavelet bases satisfy G_0(w) = e**(-i*w/2)*H_0(w) for abs(w) < pi, then Phi_g(w) = e**(-i*w/2)*Phi_h(w) (the infinite products differ by sum_(j>=1) 2**-(j+1) = 1/2) and the corresponding wavelets form a Hilbert-transform pair psi_g = H psi_h (Selesnick 2001, sufficiency, textbook)
No exact finite-filter pair: H of a nonzero compactly supported function can not be compactly supported (psi + i*H psi is the boundary value of a function analytic in a half-plane, and a nonzero such function cannot vanish on an interval of the boundary), so compactly supported orthonormal wavelets are Hilbert partners only approximately
Allpass realisation of the delay: approximate G_0(z) = A(z)*H_0(z) with A an allpass whose phase approximates e**(-i*w/2) (Thiran maximally flat delay of order L, first order a = 1/3 for tau = 1/2); the Hilbert error is the phase error of A on the support of Psi
Analytic wavelet: psi_c = psi_h + i*psi_g has Fourier transform 2*Psi_h(w) for w > 0 and 0 for w < 0 when psi_g = H psi_h exactly; the complex wavelet transform of a real signal then has no negative-frequency aliasing and a shift-insensitive modulus
Dual-tree complex wavelet transform (Kingsbury): two real DWT trees; the first-level filters of tree b are offset by one sample from tree a and the q-shift filters at later levels by 1/4 sample (so the half-sample offset holds at every level); redundancy 2 in 1D and 4 in 2D, 2D subbands oriented at +-15, +-45 and +-75 degrees (textbook)

==================== FINITE RADON TRANSFORM ON Z_P**2, Z_N**2 AND FINITE-FIELD PLANES ====================

Lines, directions and incidence on Z_p**2 (p prime):

Lines of Z_p**2: L(m, t) = {(x, y): y = m*x + t mod p} for slope m in Z_p and intercept t in Z_p, plus the vertical lines L(inf, t) = {(t, y)}; there are p + 1 directions, p lines per direction, p*(p + 1) lines in all and p points on every line
Incidence structure: every point lies on exactly p + 1 lines (one per direction), two distinct points lie on exactly one common line, two lines of different directions meet in exactly one point and two lines of the same direction are disjoint: Z_p**2 with its lines is the affine plane AG(2, p), a 2-(p**2, p, 1) design
Directions as projective points: the p + 1 directions are the points of the projective line PG(1, p) (slope m or infinity), the lines through the origin of the dual plane in the Fourier domain
Finite Radon transform (FRT): R f(m, t) = sum over (x, y) in L(m, t) of f(x, y), unnormalised (integer data stay integers); the normalised FRAT uses the factor 1/sqrt(p)
Data count: the FRT produces p*(p + 1) numbers from p**2 unknowns, redundancy 1 + 1/p; the range has dimension exactly p**2 (see the range condition below)
Direct cost: each of the p + 1 directions is a shear of the array (a permutation, free) followed by p column sums of p entries, p*(p - 1) additions per direction and p**3 - p additions in all
Equal-sums range condition: sum_t R f(m, t) = S = sum of all f for every direction m, so the p + 1 direction sums are equal
Range characterisation: an array R(m, t) (m in Z_p plus infinity, t in Z_p) is the FRT of some f if and only if all p + 1 direction sums are equal (the constraints are p independent equalities, p*(p + 1) - p = p**2 = dimension of the domain, and R is injective); this is the discrete counterpart of the Helgason-Ludwig range conditions
Back-projection: B R(x, y) = sum over the p + 1 lines through (x, y) of R(line); B is the adjoint of the FRT
Fundamental identity: B R f = p*f + S*1 (every point other than (x, y) lies on exactly one common line), i.e. R**T R = p*I + J with J the all-ones matrix of order p**2 (verified exactly for p = 2, 3, 5, 7, 11 with random integer images)
Exact inversion formula: f(x, y) = (1/p)*(sum over the p + 1 lines through (x, y) of R(line) - S) (Matus-Flusser 1993, Beylkin 1987); verified in exact rational arithmetic for p = 2, 3, 5, 7, 11, so p*f = B R f - S is an integer identity and no filtering is needed
Moore-Penrose inverse: R^+ = (1/p)*(I - J/(p*(p + 1)))*R**T because (p*I + J)**(-1) = (1/p)*(I - J/(p*(p + 1))) (J**2 = p**2*J), and R^+ R = I
Projections onto ridge functions: Q_m = R_m**T R_m/p (R_m the single-direction sums) is the orthogonal projector onto functions constant on the lines of direction m (dimension p), and Q_m Q_n = J/p**2 (the projector onto constants) for m != n, so the p + 1 ranges are mutually orthogonal modulo constants
Resolution of the identity: sum_(m in PG(1, p)) Q_m = I + p*P_0 with P_0 = J/p**2, which is the same identity R**T R = p*Q-sum = p*I + J
Singular values of the full FRT: sqrt(p) with multiplicity p**2 - 1 and sqrt(p*(p + 1)) with multiplicity 1 (the constant vector); condition number sqrt(p + 1); the FRT is perfectly stable, with no analogue of the ill-posedness of the continuous Radon transform
Fourier slice theorem on Z_p**2: sum_t R f(m, t)*w**(nu*t) = F(-m*nu, nu) with w = e**(-2*pi*i/p) and F the 2D DFT, and for vertical lines sum_t R f(inf, t)*w**(nu*t) = F(nu, 0) (verified for p = 7 to 2e-15): the DFT of each projection is the slice of the 2D DFT on the line k = -m*l
Covering property of the slices: the p + 1 slices are the p + 1 lines through the origin of the frequency plane; they cover every nonzero frequency exactly once and the origin p + 1 times, which is why the FRT is invertible and why only the DC coefficient S is shared
Inversion via Fourier slice: F is reassembled from the p + 1 one-dimensional DFTs (each p*log p operations with Rader or direct p**2) and one 2D inverse DFT, O(p**2*log p) operations for the whole inversion
Partial data: if only k directions are used, rank R_S = k*(p - 1) + 1 (verified for p = 3, 5, 7 and k = 1, 2, 3 by exact rank), so even k = p directions give rank p**2 - p + 1 < p**2 and exactly all p + 1 directions are needed for uniqueness
Spectrum with k directions: R_S**T R_S has eigenvalue p with multiplicity k*(p - 1), eigenvalue k*p with multiplicity 1 and eigenvalue 0 with multiplicity p**2 - 1 - k*(p - 1) (verified for p = 5, k = 1, 2, 3, 6, e.g. k = 2 gives 5 (x8), 10 (x1), 0 (x16))
Ghosts of a direction subset: the null space of R_S is spanned by the 2D Fourier modes whose frequency lies on one of the p + 1 - k unused frequency lines through the origin (excluding the origin); each unused direction contributes p - 1 ghosts
Modular inversion: for integer images the formula f = p**(-1)*(B R - S) holds modulo any m with gcd(m, p) = 1, but it cannot be used modulo p itself (the p-rank of the incidence matrix is only p*(p + 1)/2)
Incidence ranks: the incidence matrix of the lines of AG(2, p) has rank p**2 over Q (full column rank) but rank p*(p + 1)/2 over GF(p) (verified p = 2, 3, 5, 7: 3, 6, 15, 28), and the projective plane PG(2, p) has p-rank p*(p + 1)/2 + 1 (verified: 4, 7, 16, 29; Graham-MacWilliams, Hamada)
Hamming code link: the seven lines of the Fano plane PG(2, 2) (rows of its incidence matrix, weight 3) span a binary code of dimension 4 = p*(p + 1)/2 + 1 at p = 2, the [7, 4, 3] Hamming code
Table of conditioning for full FRT (p prime): p = 2: 6 lines, sigma = 2.4495 and 1.4142, cond 1.7321; p = 3: 12 lines, 3.4641 and 1.7321, cond 2; p = 5: 30 lines, 5.4772 and 2.2361, cond 2.4495; p = 7: 56 lines, 7.4833 and 2.6458, cond 2.8284; p = 11: 132 lines, 11.4891 and 3.3166, cond 3.4641; p = 13: 182 lines, 13.4907 and 3.6056, cond 3.7417

Composite sizes Z_N**2 and generalised directions:

Directions of Z_N**2: the cyclic subgroups of order N generated by primitive vectors (a, b) with gcd(a, b, N) = 1; their number is psi(N) = N*prod over primes p | N of (1 + 1/p) (the Dedekind psi function), e.g. psi(4) = 6, psi(6) = 12, psi(8) = 12, psi(9) = 12, psi(10) = 18, psi(12) = 24 (counted by brute force)
Lines of Z_N**2: the psi(N) directions each have N cosets, N*psi(N) lines of N points; for N composite two distinct points may lie on more than one common line, so the simple formula f = (BR - S)/N does not hold
Injectivity for composite N: the line sums over all psi(N) directions determine f on Z_N**2 (exact rank N**2 verified for N = 4 and N = 6), equivalent to c(u) >= 1 for every frequency u (every frequency lies in the annihilator of some direction; verified for N = 2..12)
Normal operator on Z_N**2: R**T R is the convolution with the sum of the line indicators through the origin; its eigenvalue at frequency u is N*c(u) with c(u) the number of directions whose line lies in the annihilator of u (c(0) = psi(N))
Eigenvalue multiplicity data: c(u) takes the values {1, 3} (N = 2), {1, 4} (N = 3), {1, 2, 6} (N = 4), {1, 6} (N = 5), {1, 3, 4, 12} (N = 6), {1, 2, 4, 12} (N = 8), {1, 3, 12} (N = 9), {1, 3, 6, 18} (N = 10), {1, 2, 4, 6, 8, 24} (N = 12); the minimum is 1 in all these cases
Condition number for composite N: cond(R) = sqrt(psi(N)/min c) = sqrt(psi(N)) for N = 2..12 (brute-force verified, e.g. sqrt(6) = 2.4495 for N = 4 and sqrt(24) = 4.8990 for N = 12), reducing to sqrt(p + 1) for primes
Pseudo-inverse for composite N: R^+ = (R**T R)**(-1) R**T is applied by dividing the 2D DFT coefficient at u by N*c(u), a diagonal operation in the Fourier domain
Prime-power sizes: for N = p**k the number of directions is p**(k-1)*(p + 1); the sums over lines of a single direction are shears followed by column sums and need N*(N - 1) additions each

Finite fields and Hadamard lattices:

Planes over F_q (q = p**k): lines y = m*x + t and x = t over the field F_q give q + 1 directions and q**2 + q lines of q points; the inversion f = (1/q)*(B R - S) holds verbatim (verified for q = 4 and q = 8 with GF(2**m) arithmetic; every pair of the q**2 points lies on exactly one line)
Hadamard (Walsh) slice theorem: if the group is F_2**m and L is any additive subgroup, the Walsh-Hadamard transform of the coset-sum projection of f along L equals the Walsh-Hadamard transform of f restricted to the annihilator L^perp = {u: u.l = 0 mod 2 for all l in L} (verified for m = 4 and a subgroup of order 4 with zero error)
Annihilator size: abs(L^perp) = 2**m/abs(L); each line of F_q**2 (q = 2**k) is a subgroup of F_2**(2k) of order q and its annihilator under the dot product has order q as well
Number of points on affine and projective planes: AG(2, q) has q**2 points and q**2 + q lines, PG(2, q) has q**2 + q + 1 points and as many lines (each line q + 1 points), the finite-geometry containers of the FRT with directions at infinity

Finite ridgelets and orthonormal bases:

Energy of the normalised FRAT: with R_n = R/sqrt(p) one has sum_(m,t) R_n f(m, t)**2 = sum_(x,y) f(x, y)**2 for every f with sum f = 0 (energy ratio 1.0000 for p = 7 random zero-mean f): the FRAT is an isometry on the zero-mean subspace
Orthogonality of directions: for zero-mean f the p + 1 direction components are mutually orthogonal, each living in a (p - 1)-dimensional subspace (p lines minus the mean), so the zero-mean subspace of dimension p**2 - 1 = (p + 1)*(p - 1) is their orthogonal direct sum
Finite ridgelet transform (Do-Vetterli): apply the FRAT, remove the mean of every projection, and apply an orthonormal one-dimensional basis of the zero-mean subspace of R**p to each of the p + 1 projections; the result is an orthonormal basis of the zero-mean images with (p + 1)*(p - 1) coefficients plus one DC coefficient
Coefficient count of the finite ridgelet transform: (p + 1)*(p - 1) + 1 = p**2, so the transform is orthonormal and critically sampled, unlike the redundant continuous ridgelet frame
Continuous ridgelet (Candes): psi_(a,b,theta)(x) = a**(-1/2)*psi((x_1*cos(theta) + x_2*sin(theta) - b)/a) and R f(a, b, theta) = integral of Rf(theta, t)*a**(-1/2)*psi((t - b)/a) dt, a one-dimensional wavelet transform of the Radon slices (definition level)

==================== MOJETTE TRANSFORM AND KATZ UNIQUENESS CRITERION ====================

Definition, directions and bins:

Mojette projection: proj(b, p, q) = sum_k sum_l f(k, l)*Delta(b + q*k - p*l) with Delta(0) = 1 and Delta(b) = 0 otherwise; the bin of pixel (k, l) is b = p*l - q*k, so a bin is a digital line of direction vector (p, q)
Admissible directions: (p, q) with gcd(p, q) = 1 and q >= 0 (and p = 1 when q = 0), so that each angle in [0, 180 degrees) has one pair; examples 0 degrees = (1, 0), 45 degrees = (1, 1), 90 degrees = (0, 1), 135 degrees = (-1, 1), with tan(angle) = q/p
Only additions are used: a projection of a P x Q image costs P*Q - (number of nonempty bins) additions and no multiplications, the origin of the name (exact unit counters)
Origin convention: pixel (0, 0) always falls in bin 0 (linearity), and the direction angle increases counterclockwise from 0 to 180 degrees
Bin count: the nonzero bins of the projection (p, q) of a P x Q image (k in [0, P), l in [0, Q)) lie in a window of (P - 1)*abs(q) + (Q - 1)*abs(p) + 1 consecutive indices (verified by enumeration for seven (P, Q, p, q) cases)
Empty interior bins: when abs(p) and abs(q) are both larger than 1 on a small image some interior bins are empty; for 6 x 6 and (p, q) = (3, 2) there are 24 nonempty bins in a window of 26
Total number of bins: sum over the directions of the window sizes; for a 4 x 4 image the directions (1, 0), (0, 1), (1, 1), (-1, 1) give 4 + 4 + 7 + 7 = 22 bins for 16 pixels, yet the image is not determined (nullity 1, see below)
Polynomial form: with F(x, y) = sum f(k, l)*x**k*y**l the projection in direction (p, q) is the Laurent polynomial sum_b proj(b)*z**b = F(z**(-q), z**p), i.e. an ordinary polynomial substitution, and the Mojette transform is a family of such substitutions
Mojette Fourier slice theorem: sum_b proj(b)*exp(-2*pi*i*nu*b/N_b) (N_b at least the number of bins, nu integer) equals the 2D DFT of f at (omega_1, omega_2) = (2*pi/N_b)*(-q*nu, p*nu), a point on the line through the origin spanned by (-q, p) (verified numerically for N_b = 13 and 20 to 4e-15)
Relation with the FRT: periodising the bins modulo a prime p turns the Mojette transform on a p x p image into the finite Radon transform (Fayad-Guedon-Svalbe-Bizais-Normand, textbook statement; the FRT is the periodic special case)

Ghosts (null functions) and the Katz criterion:

Ghost of one direction: shifting along (p, q) leaves all bins unchanged, so f(k, l) - f(k - p, l - q), the polynomial (1 - x**p*y**q), has zero projection in direction (p, q)
Ghost of a direction set: g(x, y) = prod_i (1 - x**(p_i)*y**(q_i)) has zero projections in all directions and bounding box of width sum_i abs(p_i) + 1 and height sum_i abs(q_i) + 1; every null function with finite support is a multiple of g (Hajdu-Tijdeman algebraic description)
Katz criterion: a P x Q image (k in [0, P), l in [0, Q)) is uniquely determined by its Mojette projections in directions (p_i, q_i) (i = 1..I) if and only if sum_i abs(p_i) >= P or sum_i abs(q_i) >= Q (Katz 1978; verified against the exact null-space dimension for 300 random cases)
Dimension of the ambiguity: the null space of the projections has dimension max(0, P - sum_i abs(p_i))*max(0, Q - sum_i abs(q_i)), the number of translates of the ghost that fit in the image (exact rank over the rationals, 300 random P, Q, direction sets: no mismatch)
Two directions: with directions (1, 0) and (0, 1) one has sum abs(p) = sum abs(q) = 1, so a P x Q image is determined only if P = 1 or Q = 1; the null space has dimension (P - 1)*(Q - 1) (for 4 x 4: 9)
Three directions (1, 0), (0, 1), (1, 1): sums 2 and 2, unique only for P <= 2 or Q <= 2 (4 x 4 has nullity 4)
Minimal sets for N x N: the directions (1, 0), (1, 1), ..., (1, N - 1) have sum abs(p) = N and always satisfy Katz; for N = 4 these four projections give 34 bins and a unique image, while (1, 0), (1, 1), (1, 2) leave nullity 1
Katz and bin counts: satisfying Katz needs at least the number of bins to cover P*Q unknowns, but the 22 bins of the four directions (1, 0), (0, 1), (1, 1), (-1, 1) on a 4 x 4 image fall short because sum abs(p) = sum abs(q) = 3 < 4 (the ghost is the 4 x 4 pattern prod (1 - x**p*y**q) of width and height 4)

Reconstruction by corner removal:

Geometry-driven (corner-based) Mojette inversion: repeatedly find a bin that contains exactly one still-unknown pixel (a "corner" bin), set that pixel to the bin value minus the contributions of already known pixels in the bin, and continue (Normand-Kingston-Evenou); exact in integer arithmetic, only additions and subtractions
Success equals Katz: on 400 random cases (P, Q <= 6, one to four directions with abs(p) <= 3, q <= 3) the corner-removal algorithm finishes if and only if the Katz condition holds (zero mismatches), and the recovered integer image equals the original exactly
Complexity of corner removal: O(I*P*Q) bin updates with a work list of bins that have one unknown pixel; no ordering conflicts, and no filtering or interpolation, so the reconstruction is noise-free for exact data (and error-propagating for noisy data)
Noise behaviour: because pixels are recovered by successive subtraction, errors in a bin propagate along the elimination path; the reconstruction is exact but not stable for noisy projections (the minimal-norm least-squares solution of the Mojette system is the stable alternative)
Ghost-based exact inversion: for fewer projections than Katz requires, the set of solutions is parametrised by translates of the ghost and a minimal-norm or constrained (non-negative, binary) member can be selected (Chandra-Svalbe-Guedon, non-iterative inversion using ghosts)
Fast Mojette transform (Kingston-Svalbe, arXiv 1006.1965): an exact, artefact-free reconstruction of an N x N image from projected views with complexity O(n*log2 n), n = N**2, robust in the presence of noise, built on fully discrete Radon transforms
Mojette erasure code: parity data are Mojette projections of a block of data; any set of projections satisfying a Katz-type condition reconstructs the data, and implementations reported coding and decoding speed gains up to a factor 2 over Reed-Solomon libraries ISA-L and Jerasure 2.0 (arXiv 1504.07038)
Applications: distributed storage (erasure coding), multiple-description image transmission, lossless compression via predictive coding of projections, encryption and watermarking in the Mojette domain, and tomographic reconstruction without the missing-wedge artefacts of continuous methods (textbook claims)

==================== DISCRETE TOMOGRAPHY: X-RAYS, RYSER, SWITCHING COMPONENTS AND UNIQUENESS ====================

Two directions (binary matrices):

Discrete X-ray: for a finite set (or function with finite support) F in Z**2 and a lattice direction d, the X-ray is the vector of line sums of f along the lines parallel to d; the discrete tomography problem is to recover f from a few X-rays, usually with values in {0, 1}
Gale-Ryser theorem (1957): a 0-1 matrix with row sums r and column sums c exists if and only if sum r = sum c and c is majorised by the conjugate partition r* (r*_j = number of rows with sum > j); verified by brute force over all margin vectors of 4 x 4 matrices (no mismatch in 65536 matrices)
Ryser's construction: process the rows in any order and put the ones of row i in the r_i columns with the largest remaining column sums; this yields a matrix with the prescribed margins whenever the Gale-Ryser condition holds (verified on all 16145 feasible 4 x 4 margin pairs, for the given row order and for decreasing row sums), the first reconstruction algorithm for a discrete set from two orthogonal projections
Switching component: four positions (i1, j1), (i1, j2), (i2, j1), (i2, j2) holding the pattern [[1, 0], [0, 1]] or [[0, 1], [1, 0]]; interchanging the two patterns preserves all row and column sums
Uniqueness for two directions: a 0-1 matrix is the only matrix with its row and column sums if and only if it contains no switching component (verified on all 65536 binary 4 x 4 matrices: 6902 are unique; for 3 x 3, 230 of 512)
Interchange theorem (Ryser): any two 0-1 matrices with the same margins are connected by a sequence of switchings; the matrices with all row and column sums 1 are the n! permutation matrices (6 for 3 x 3)
Unique binary matrices: a 0-1 matrix has no switching component if and only if the supports of its rows form a chain under inclusion (a Ferrers diagram after permuting rows and columns), the equality case c = r* of the Gale-Ryser majorisation (verified on all 65536 binary 4 x 4 matrices)
Stability: reconstruction from two directions is stable (small perturbations of the X-rays change the reconstruction little), whereas for m >= 3 directions it is highly unstable: a small perturbation of the X-rays may lead to completely different reconstructions
Complexity: reconstructing planar lattice sets from X-rays in m = 2 directions is in P, and NP-hard for m >= 3 directions; colouring a grid with k colours with prescribed colour counts in rows and columns (the (k - 1)-atom problem) is NP-hard for k >= 3
Nonograms: logic puzzles that reconstruct a binary picture from row and column run-lengths are the two-direction discrete tomography problem with run structure as extra data
Algorithms: algebraic reconstruction (DART, discrete ART with segmentation steps), greedy algorithms with approximation guarantees, simulated-annealing and Monte Carlo methods, and network-flow formulations for two directions

More than two directions:

Rényi-Heppes finite sets: a set of at most n points in the plane is determined among all such sets by its X-rays in n + 1 suitable directions (Renyi 1952, Heppes 1956; textbook statement)
Gardner-Gritzmann for convex lattice sets: (i) any set of 7 pairwise non-parallel lattice directions determines every convex lattice set among all convex lattice sets, (ii) three directions never do, and (iii) for four directions the answer is governed by the cross-ratio of the slopes, which must avoid {4/3, 3/2, 2, 3, 4} (Gardner-Gritzmann 1997, textbook statement from memory, not machine-checked)
Hajdu-Tijdeman algebraic theory: in d lattice directions (a_i, b_i) the finite-support null functions over Z (or any integral domain) are the multiples of the Laurent polynomial prod_i (x**(a_i)*y**(b_i) - 1), so ghosts exist for every direction set and uniqueness always requires a priori information (support, positivity, convexity)
Ghosts for d directions: g = prod_(i=1..d) (1 - x**(a_i)*y**(b_i)) expands into at most 2**d terms with coefficients +-1 (fewer after cancellations); for d = 2 and directions (1, 0), (0, 1) it is the 2 x 2 pattern [[1, -1], [-1, 1]], the integer form of the switching component
Linear-time reconstruction (arXiv 2010.07862, 2010.05868): for functions with values in a field or a unique factorisation domain on finite grids of Z**2 and Z**3, all solutions can be parametrised by ghosts and a reconstruction computed in time linear in the grid size
Error correction in discrete tomography (arXiv 2204.12349): the problem of correcting corrupted line sums is studied for functions on finite A in Z**2 with d directions, building on Katz's necessary and sufficient uniqueness condition and the fast reconstruction method of Pagani and Tijdeman
Uniqueness with priors: convexity, hv-convexity, connectedness, or non-negativity and integrality (binary values) restrict the ghost ambiguity; e.g. for binary values the 2 x 2 switching component is the only ambiguity for two directions

==================== BEYLKIN, PSEUDO-POLAR FFT, FAST SLANT STACK, LINOGRAM AND DYADIC FAST RADON ====================

Definitions at the level of the literature:

Slant stack (seismic Radon, tau-p transform): u(tau, p) = integral d(x, tau + p*x) dx sums a gather d(x, t) along lines of slope p (slowness) and intercept tau; the discrete slant stack replaces the integral by a sum over traces with interpolation in t
Beylkin discrete Radon transform (1987): a Cartesian-grid analogue of the Radon transform with an exact inverse and an FFT-based fast algorithm of order N**2*log N for an N x N array (definition level; the prime-size line-sum form coincides with the finite Radon transform above)
Generalised Radon transform (Beylkin): sums or integrals along a family of curves t = phi(x, parameters) in place of straight lines (hyperbolic Radon, parabolic Radon in seismic processing), inverted by a filtered back-projection-type formula or iteratively
Pseudo-polar grid (Averbuch et al.): for an n x n image (n even) the Fourier plane is sampled on two sectors P_1 (basically vertical rays (-2*l*k/n, k)) and P_2 (basically horizontal rays (k, -2*l*k/n)) with l = -n/2..n/2 equally spaced in slope and k = -n..n equally spaced on the other axis; this gives (n + 1) rays per sector, (2n + 1) samples per ray and 2*(n + 1)*(2n + 1) = 4*n**2 + 6*n + 2 samples, an oversampling of about 4 (from memory)
Concentric squares: the rays of the pseudo-polar grid meet the squares of side 2*k at points equispaced in the coordinate along the side, not in angle, which is what makes an exact fast algorithm possible
Pseudo-polar FFT (PPFT) algorithm: for each sector perform a 1D FFT (with zero padding to about twice the length) along one axis and then, for every row, a fractional (chirp-z) Fourier transform along the other axis with fractional parameter proportional to the slope; each fractional transform is a convolution by a chirp done with three FFTs (Bluestein), so the whole PPFT costs O(n**2*log n)
Invertibility of the PPFT: the pseudo-polar Fourier transform can be inverted by a fast and stable algorithm, whereas for other non-equispaced sampling geometries (e.g. a polar grid) the only known inversions are iterative (Averbuch et al.; direct inversion of the 3D PPFT, arXiv 1507.06174)
Fast slant stack: a Radon transform of Cartesian data defined as the PPFT followed by a 1D inverse FFT along each ray (central slice theorem), summing the trigonometrically interpolated image along lines of equispaced slope; it is algebraically exact, geometrically faithful, invertible and rapidly computable in O(n**2*log n) (Averbuch-Coifman-Donoho-Israeli-Walden, SIAM J. Sci. Comput. 2001, definition level)
Linogram (Edholm-Herman 1987): projections are taken so that the Fourier transform of the data falls on rays whose slopes are equispaced and whose samples are equispaced along the coordinate axes (a modified polar grid), so the image is reconstructed with a 2D inverse DFT after chirp-z interpolation and without polar-to-Cartesian interpolation; it is the same sampling geometry as the pseudo-polar grid
Polar versus pseudo-polar: polar grids need a nonuniform FFT (no exact fast inverse), pseudo-polar grids need chirp-z transforms and are exactly invertible; the price is the 4-fold oversampling and non-uniform angular spacing (finer in angle near the diagonals)

Dyadic fast discrete Radon (Gotz-Druckmuller, Brady, Press):

Dyadic line sums (Brady, Gotz-Druckmuller): for an N x N image (N = 2**s, rows r = 0..N - 1) the line of shift s' in 0..N - 1 starting at column x visits column x + shift(N, s', r) in row r, with shift(1, 0, 0) = 0, shift(h, s', r) = shift(h/2, floor(s'/2), r) for r < h/2 and ceil(s'/2) + shift(h/2, floor(s'/2), r - h/2) otherwise
Recursive evaluation: the line sums of height h are I_h(s', x) = I_(h/2)^(top)(floor(s'/2), x) + I_(h/2)^(bottom)(floor(s'/2), x + ceil(s'/2)), so each level costs exactly N**2 additions (N/h blocks times h shifts times N positions) and the whole transform N**2*log2 N additions (verified by an instrumented implementation for N = 4, 8, 16, 32: 32, 192, 1024, 5120 additions, against N**3 = 64, 512, 4096, 32768 for direct summation of the same digital lines)
Line geometry of the dyadic recursion: the digital lines are monotone with steps in {0, 1}, end exactly at shift s' in the last row, and deviate from the straight line x + s'*r/(N - 1) by at most 0.4286, 0.6667, 1.0, 1.3333 pixels for N = 8, 16, 64, 256 (maximum over all s' and r), growing like (log2 N)/6
Equality with explicit sums: the recursive sums equal the explicit sum along the dyadic digital line for every starting column (circular column wrap-around assumed), verified for N = 4, 8, 16, 32 on random integer images
Angular coverage: shifts 0..N - 1 over N rows cover slopes between 0 and 1 (angles up to 45 degrees); the other three quadrants are obtained by transposing and mirroring the image, giving four runs of N**2*log2 N additions for all angles
Hough relation: the dyadic Radon transform of a binary edge image is a Hough accumulator for lines with N slopes and N intercepts computed in N**2*log2 N additions instead of N**3 votes (Gotz-Druckmuller, textbook)
Exact fast inverse of the dyadic transform (Press, PNAS 2006): the discrete Radon transform defined by the recursion has an exact inverse of the same O(N**2*log N) order and generalises to operations other than sums along lines (textbook, not machine-checked)
Hierarchical (Basu-Bresler) back-projection: a back-projection image of size N x N from N views is assembled from four sub-images of half the size computed with half the angular resolution each, with interpolation errors controlled by a tolerance; the cost recurrence T(N) = 4*T(N/2) + c*N**2 gives O(N**2*log N) against O(N**3) for direct back-projection (the recurrence evaluates to c*N**2*log2 N)
Multilevel inversion (Brandt-Mann-Brodski, SIAM J. Appl. Math. 2000): a multigrid-like multilevel scheme computes the inversion of the Radon transform in O(N**2*log N) operations with accuracy comparable to filtered back-projection (textbook, not machine-checked)

==================== FILTERED BACK-PROJECTION: EXACT DISCRETE RAMP, SHEPP-LOGAN, COSINE, HAMMING AND HANN KERNELS ====================

Continuous inversion and the ramp filter:

Radon inversion (n = 2): f(x) = (1/(4*pi))*R^#(H d/ds Rf) with R^# the back-projection over the full circle of directions, equivalently f(x) = (1/(2*pi))*integral(0..pi) (H d/ds p_theta)(x.n(theta)) dtheta for angles in [0, pi)
Ramp-filter form: f(x) = integral(0..pi) (p_theta * h)(x.n(theta)) dtheta with Fourier transform h^(nu) = abs(nu) (nu in cycles per unit length); the operator H d/ds has multiplier (-i*sgn(nu))*(2*pi*i*nu) = 2*pi*abs(nu), so the ramp is the Hilbert transform of the derivative up to the factor 2*pi
Redundancy of the parallel-beam sinogram: p_(theta + pi)(t) = p_theta(-t), so angles in [0, pi) suffice and a full 2*pi scan measures every ray twice
Back-projection alone: R^# R f = f * (1/abs(x)) (a blur with the kernel 1/abs(x) in 2D), which the ramp removes; the FRT analogue is B R f = p*f + S

Exact spatial ramp kernels (detector spacing tau; below tau = 1, restore by h[n] -> h[n]/tau**2 and H(f) in cycles per sample):

Ram-Lak (bandlimited ramp) kernel: h[n] = 1/(4*tau**2) for n = 0, 0 for even n != 0 and -1/(pi**2*n**2*tau**2) for odd n; its DTFT is tau*sum_n h[n]*e**(-2*pi*i*f*n*tau) = abs(f) exactly for abs(f) <= 1/(2*tau) (checked to 5e-7 at the band edge with 2*10**5 terms)
Ram-Lak values (tau = 1): h[0] = 0.25, h[+-1] = -0.101321, h[+-2] = 0, h[+-3] = -0.011258, h[+-5] = -0.004053, h[+-7] = -0.002068
Zero DC response of the Ram-Lak kernel: sum_n h[n] = 1/4 - 2*(1/pi**2)*sum_(n odd>0) 1/n**2 = 1/4 - 2*(1/pi**2)*(pi**2/8) = 0 exactly
Continuous interpolant of the Ram-Lak kernel: h(x) = integral from -1/2 to 1/2 of abs(f)*cos(2*pi*f*x) df = sin(pi*x)/(2*pi*x) + (cos(pi*x) - 1)/(2*pi**2*x**2) = (1/2)*sinc(x) - (1/4)*sinc(x/2)**2 with sinc(x) = sin(pi*x)/(pi*x); h(0) = 1/4 and h(n) = Ram-Lak values at integers (verified by quadrature)
Half-integer values of the interpolant: h(1/2) = 0.115668, h(3/2) = -0.128619, h(5/2) = 0.055556, used for the cosine filter below
Energy (noise gain) of the Ram-Lak filter: sum_n h[n]**2 = integral over the band of abs(f)**2 df = 1/12 = 0.083333 (Parseval, verified), the white-noise variance multiplier of the filtered projection
Sampled-in-frequency ramp: for even N the inverse DFT of the samples abs(k)/N (k = -N/2..N/2 - 1) is the periodisation h_N[n] = sum_m h[n + m*N] of the Ram-Lak kernel, with h_N[0] = 1/4, h_N[n] = 0 for even n != 0 and h_N[n] = -1/(N**2*sin(pi*n/N)**2) for odd n (verified for N = 8, 10, 16)
Aliasing of the frequency-sampled kernel: h_N[n] - h[n] = -(1/pi**2)*sum_(m != 0) 1/(n + m*N)**2 for odd n, about -1/(3*N**2) for small odd n (N = 8: -0.005373 against -0.005208; N = 64: -8.142e-5 against -8.138e-5)
Values of the frequency-sampled kernel: N = 8 gives h_8 = [0.25, -0.106694, 0, -0.018306, 0] for n = 0..4; N = 16 gives h_16[1] = -0.102633 and h_16[3] = -0.012656
Zero padding: filtering a projection of length M with the DFT ramp needs padding to N >= 2*M - 1 so that the circular convolution with h_N equals the linear convolution with h_N (not with h); the error against h is the aliasing term above, and the DC value H[0] = 0 removes the mean of each projection (the "dishing" artefact when padding is too short)
Space-domain versus frequency-domain ramp: convolving with the ideal Ram-Lak taps and DFT filtering with sampled |f| agree for the periodised kernel only; truncating the ideal taps to finite support changes the response near f = 0 (the DC is then not exactly zero)

Windowed ramp filters (H(f) = abs(f)*W(f), abs(f) <= 1/2; every kernel here has zero DC and was checked by direct summation of the DTFT):

| filter | frequency response, exact kernel and values (tau = 1) |
|---|---|
| **Table of discrete ramp kernels** | |
| Ram-Lak | H = abs(f); h[n] as above: 0.25, -0.101321, 0, -0.011258 (n = 0..3); H(1/2) = 0.5; sum h**2 = 0.083333 |
| Shepp-Logan | H = abs(f)*sinc(f) = sin(pi*abs(f))/pi; h[n] = -2/(pi**2*(4*n**2 - 1)): 0.202642, -0.067547, -0.013509, -0.005790 (n = 0..3); H(1/2) = 1/pi = 0.318310; sum h**2 = 1/(2*pi**2) = 0.050661 (0.6079 of Ram-Lak) |
| Cosine | H = abs(f)*cos(pi*f); h[n] = (h(n + 1/2) + h(n - 1/2))/2 with h(x) the continuous Ram-Lak interpolant: 0.115668, -0.006476, -0.036531, 0.002974 (n = 0..3); H(1/2) = 0; sum h**2 = 0.016336 (0.196 of Ram-Lak) |
| Hamming (alpha = 0.54) | H = abs(f)*(0.54 + 0.46*cos(2*pi*f)); h[n] = 0.54*h_RL[n] + 0.23*(h_RL[n + 1] + h_RL[n - 1]): 0.088392, 0.002787, -0.025893, -0.006079, -0.003521 (n = 0..4); H(1/2) = 0.04; sum h**2 = 0.009288 (0.1115 of Ram-Lak) |
| Hann | H = abs(f)*(0.5 + 0.5*cos(2*pi*f)); h[n] = 0.5*h_RL[n] + 0.25*(h_RL[n + 1] + h_RL[n - 1]): 0.074339, 0.011839, -0.028145, -0.005629, -0.003828 (n = 0..4); H(1/2) = 0; sum h**2 = 0.007503 (0.090 of Ram-Lak) |
| Generalised Hamming (0.5 <= a <= 1) | H = abs(f)*(a + (1 - a)*cos(2*pi*f)); h[n] = a*h_RL[n] + ((1 - a)/2)*(h_RL[n + 1] + h_RL[n - 1]); a = 1 is Ram-Lak, a = 0.54 Hamming, a = 0.5 Hann |
| **Spectral values at selected frequencies** | |
| H(0.1) | Ram-Lak 0.1; Shepp-Logan 0.098363 (= sin(0.1*pi)/pi); cosine 0.095106; Hamming 0.091215; Hann 0.090451 |
| H(0.3) | Ram-Lak 0.3; Shepp-Logan 0.257518 (= sin(0.3*pi)/pi); cosine 0.176336; Hamming 0.119356; Hann 0.103647 |
| H(0.5) | Ram-Lak 0.5; Shepp-Logan 0.318310; cosine 0; Hamming 0.04; Hann 0 |

Structure of the Shepp-Logan kernel:

Shepp-Logan as a differenced half-sample Hilbert kernel: with k(m) = 1/(pi*m) the type IV (half-sample) Hilbert kernel, h_SL[n] = (k(n + 1/2) - k(n - 1/2))/(2*pi) (verified for n = 0..3), so the filter is the Hilbert transformer composed with a first difference taken between half-sample points
Response of that composition: abs(H_SL(f)) = (1/(2*pi))*abs(2*sin(w/2)) = sin(pi*abs(f))/pi with w = 2*pi*f, which equals abs(f)*sinc(f) and approaches abs(f) for small f
Partial-fraction form: h_SL[n] = (1/pi**2)*(1/(2*n + 1) - 1/(2*n - 1)), so it decays like 1/(2*pi**2*n**2), with h_SL[0] > 0 and h_SL[n] < 0 for every n != 0
Comparison of kernels: Ram-Lak has zeros at even n and the larger Nyquist value, hence the best resolution and the largest noise gain; Shepp-Logan has nonzero taps at all n (decaying like 1/(2*pi**2*n**2), against 1/(pi**2*n**2) on odd n for Ram-Lak), a reduced Nyquist response and 0.608 times the noise gain
Resolution-noise trade: the noise gain ratios to Ram-Lak are 1, 0.6079, 0.196, 0.1115, 0.090 for Ram-Lak, Shepp-Logan, cosine, Hamming, Hann (Parseval), while the high-frequency gain at Nyquist drops from 0.5 to 0.3183, 0, 0.04, 0

Parallel-beam FBP algorithm and checks:

Discrete FBP formula: f(x, y) ~ (pi/N_theta)*sum_(j=0..N_theta-1) Q_(theta_j)(x*cos(theta_j) + y*sin(theta_j)) with theta_j = j*pi/N_theta, Q_theta(n*tau) = tau*sum_k h[n - k]*p_theta(k*tau), and Q evaluated off the detector grid by interpolation
Check of the normalisation on a disk: for a disk of radius 1 and density 1, p(t) = 2*sqrt(1 - t**2) and f(0, 0) = pi*Q(0) with Ram-Lak gives 1.0505 (tau = 0.2), 0.99469 (0.1), 0.99819 (0.05), 0.99955 (0.02); with Shepp-Logan 1.00605 (tau = 0.1) and 1.00053 (tau = 0.02)
Interpolation in back-projection: linear interpolation of Q convolves it with a triangle, multiplying the spectrum by sinc**2 (droop up to 0.405 at Nyquist), nearest neighbour by sinc (0.637 at Nyquist); upsampling Q by zero padding in the DFT before back-projection reduces the droop
Number of views: for M detector samples across the object the angular Nyquist rule needs N_theta of the order of (pi/2)*M views; fewer views give streak artefacts along the missing directions (textbook rule of thumb)
Sampling relations: the ramp bandwidth is 1/(2*tau), so the detector spacing tau must be at most the reciprocal of twice the highest spatial frequency of the object; a smoother window lowers the effective cutoff below 1/(2*tau)
Cost: filtering costs N_theta*M*log2(M) with FFT, back-projection N_theta*N**2 interpolation-accumulate operations for an N x N image, i.e. O(N**3) for N views and an N x N image; the hierarchical algorithms above reduce it to O(N**2*log N)
Short-scan and half-scan: reconstruction from 180 degrees plus the fan angle is exact for fan beams with the weights below; for parallel beams 180 degrees already suffice

Fan-beam and short-scan geometry:

Fan-beam to parallel rebinning: a ray at gantry angle beta and fan angle gamma has parallel-beam coordinates theta = beta + gamma and t = D*sin(gamma) (D the source-to-origin distance); equiangular fans are rebinned exactly this way, then reconstructed by parallel FBP after interpolation
Equiangular fan-beam FBP (Kak-Slaney): f(r, phi) = integral(0..2*pi) (1/L**2) integral R_beta(gamma)*h(gamma' - gamma)*D*cos(gamma) dgamma dbeta with L the source-to-pixel distance, gamma' the fan angle of the pixel and h(gamma) = (1/2)*(gamma/sin(gamma))**2*q(gamma) with q the parallel-beam ramp kernel (textbook formula, not machine-checked)
Equispaced-detector fan-beam FBP: weight each projection by D/sqrt(D**2 + s**2), filter with the ramp, and back-project with the weight 1/U**2, U = (D + x*sin(beta) - y*cos(beta))/D (textbook formula, not machine-checked)
Fan-beam minimum range: a 2*pi scan is redundant; the minimal complete range is pi + 2*gamma_m for a fan of full angle 2*gamma_m, with redundant rays (beta, gamma) and (beta + pi + 2*gamma, -gamma)
Parker weights: w(beta, gamma) = sin**2(pi*beta/(4*(gamma_m - gamma))) for 0 <= beta <= 2*gamma_m - 2*gamma, 1 for 2*gamma_m - 2*gamma <= beta <= pi - 2*gamma, sin**2(pi*(pi + 2*gamma_m - beta)/(4*(gamma_m + gamma))) for pi - 2*gamma <= beta <= pi + 2*gamma_m, and 0 outside
Redundancy sum of Parker weights: w(beta, gamma) + w(beta + pi + 2*gamma, -gamma) = 1 for every pair of conjugate rays inside the scan range (verified on 31925 random pairs, error 4e-14), which is the condition that each ray pair counts once
Quarter-detector offset: shifting a 360 degree fan-beam detector by a quarter of the sampling interval makes the opposite views interleave and doubles the effective sampling in t (textbook)
Cone-beam (Tuy-Smith) condition: an exact reconstruction needs every plane meeting the object to meet the source trajectory; a circle fails (the Feldkamp-Davis-Kress algorithm is approximate away from the midplane) and a helix with sufficient pitch coverage satisfies it (Katsevich exact algorithm, textbook)
