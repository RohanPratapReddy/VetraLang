Scope: Exhaustive catalog of the discrete-time Fourier transform (DTFT) and discrete-time sampling theory: definitions and every normalisation, sign and frequency-unit convention; existence and convergence (l1, l2, Dirichlet and Fejer kernels, Lebesgue constants, Gibbs phenomenon, Cesaro/Abel summation, Wiener algebra, distributional DTFT of non-summable sequences); the full property table; DTFT pairs for every standard sequence (impulses, exponentials, sinusoids, geometric and ramp sequences, rectangular/Dirichlet, triangular/Fejer, sinc sequences, steps and sign sequences, periodic sequences as impulse trains, windows); discrete Fourier series and the DFS-DFT-DTFT relations; Parseval, energy and power relations; the Z-transform on the unit circle, spectral factorisation and Paley-Wiener/Szego; the sampling theorem for discrete-time signals (aliasing formula, reconstruction, bandpass and complex sampling); decimation, interpolation, polyphase and noble identities, multistage design rules, fractional delay; the discrete Hilbert transformer and analytic signal; frequency responses of standard systems (moving average, comb, allpass, FIR types I-IV with exact linear-phase constraints, ideal filters and truncations, Butterworth/Chebyshev/elliptic digital prototypes with bilinear mapping and prewarping); group delay and phase; window functions with their DTFT constants; spectral estimation (periodogram, Bartlett, Welch, Blackman-Tukey, multitaper with Slepian sequences, AR/ARMA/Prony/Capon/MUSIC/ESPRIT with bias, variance and Cramer-Rao results); sampling of random sequences (discrete Wiener-Khinchin); and a final part of fallback and approximation methods (chirp-z zoom DTFT, Goertzel and sliding DFT, NUFFT-based DTFT on irregular grids, Remez and least-squares/IRLS filter design with order estimates, Farrow structures, frequency-domain interpolation, sparse and super-resolution spectral estimation).

==================== DEFINITIONS, CONVENTIONS AND FREQUENCY UNITS ====================

Core definitions and normalisations:

DTFT definition (angular frequency): X(w) = sum_(n=-inf..inf) x[n]*e**(-i*w*n), w real; X(w + 2*pi) = X(w) so only one period of length 2*pi is independent
Inverse DTFT (angular frequency): x[n] = (1/(2*pi)) * integral(-pi..pi) X(w)*e**(i*w*n) dw, n integer; any interval of length 2*pi gives the same value
Cycles-per-sample convention: X_c(f) = sum_n x[n]*e**(-2*pi*i*f*n), period 1 in f; inverse x[n] = integral(-1/2..1/2) X_c(f)*e**(2*pi*i*f*n) df; X_c(f) = X(2*pi*f)
Physical-frequency convention with sampling interval T: X_T(F) = sum_n x[n]*e**(-2*pi*i*F*n*T), period F_s = 1/T; inverse x[n] = T * integral(-F_s/2..F_s/2) X_T(F)*e**(2*pi*i*F*n*T) dF; X_T(F) = X(2*pi*F*T)
Frequency-unit conversions: w = 2*pi*f = 2*pi*F/F_s (radians per sample); the Nyquist frequency is w = pi, f = 1/2, F = F_s/2; the sampling frequency is w = 2*pi, f = 1, F = F_s
Unitary (symmetric) normalisation: X_u(w) = (1/sqrt(2*pi)) * sum_n x[n]*e**(-i*w*n), inverse x[n] = (1/sqrt(2*pi)) * integral(-pi..pi) X_u(w)*e**(i*w*n) dw, so that the map l**2(Z) -> L**2(-pi, pi) is unitary and Parseval has no constant
Opposite-sign convention: X_plus(w) = sum_n x[n]*e**(+i*w*n) = X(-w) (physics and some statistics texts); for real x, X_plus(w) = conj(X(w))
Fourier-series duality: X(w) is the Fourier series on the circle R/(2*pi*Z) whose k-th Fourier coefficient (1/(2*pi)) * integral(-pi..pi) X(w)*e**(-i*k*w) dw equals x[-k]; the DTFT of x is the Fourier series of a periodic function with coefficients x[-n]
Sampled-signal origin: if x_s(t) = sum_n x[n]*delta(t - n) (T = 1) then its continuous Fourier transform integral x_s(t)*e**(-i*w*t) dt equals X(w), so the DTFT is the Fourier transform of the impulse-sampled signal
Polar form: X(w) = \|X(w)\|*e**(i*arg X(w)); magnitude response \|X(w)\|, phase response arg X(w) (principal value in (-pi, pi]), unwrapped phase phi(w) continuous with phi(0) = 0 when X(0) is real positive
Phase delay: tau_p(w) = -phi(w)/w (samples), defined for w != 0; a pure delay x[n - d] has tau_p = d at all w
Group delay: tau_g(w) = -d phi(w)/dw = -Im(X'(w)/X(w)) = Re(Y(w)/X(w)) with Y(w) = sum_n n*x[n]*e**(-i*w*n), defined where X(w) != 0
Frequency response of an LTI system: H(w) = sum_n h[n]*e**(-i*w*n) is the DTFT of the impulse response; for stable h in l**1, y[n] = H(w0)*e**(i*w0*n) when x[n] = e**(i*w0*n)
Eigenfunction property: complex exponentials e**(i*w*n) are eigensequences of every bounded LTI operator (y = h * x) with eigenvalue H(w); they are not in l**2(Z), so they are generalised eigenvectors
Real sinusoid through a real LTI system: x[n] = A*cos(w0*n + phi) gives y[n] = A*\|H(w0)\|*cos(w0*n + phi + arg H(w0)) (h real, stable)
Rational frequency response: for a difference equation sum_(k=0..N) a_k*y[n - k] = sum_(k=0..M) b_k*x[n - k] with a_0 = 1 and no poles on \|z\| = 1, H(w) = (sum_k b_k*e**(-i*k*w)) / (sum_k a_k*e**(-i*k*w))
Sequence spaces and inclusions: l**1 = {sum \|x[n]\| < inf}, l**2 = {sum \|x[n]\|**2 < inf}, c_0 = {x[n] -> 0}, l**inf = bounded sequences; l**1 is a proper subset of l**2, which is a proper subset of c_0, which is a proper subset of l**inf (counterexamples 1/(1+\|n\|), 1/sqrt(1+\|n\|), log-slowly-decaying, (-1)**n)
Support and causality vocabulary: causal x[n] = 0 for n < 0; anti-causal x[n] = 0 for n >= 0; right-sided x[n] = 0 for n < n_0; finite-duration x[n] = 0 outside a finite set; two-sided otherwise
Euler pair for real sequences: X(w) = X_R(w) + i*X_I(w) with X_R(w) = sum x[n]*cos(w*n) and X_I(w) = -sum x[n]*sin(w*n) for real x
Cosine and sine transforms of a real sequence: X_R(w) = x[0] + sum_(n>=1) (x[n] + x[-n])*cos(w*n) and X_I(w) = -sum_(n>=1) (x[n] - x[-n])*sin(w*n)
Even-odd decomposition: x = x_e + x_o with x_e[n] = (x[n] + x[-n])/2, x_o[n] = (x[n] - x[-n])/2; for real x the DTFT of x_e is X_R(w) (real, even) and the DTFT of x_o is i*X_I(w) (imaginary, odd)
Normalised frequency in software: the DTFT variable returned by filter-response routines in the radians-per-sample convention runs over [0, pi) for N points w_k = pi*k/N (half circle, endpoint excluded) or [0, 2*pi) for the whole-circle option; scipy.signal.freqz documents exactly this behaviour
Unit-circle parametrisation: the DTFT is the restriction of the Z-transform X(z) = sum x[n]*z**(-n) to z = e**(i*w); it exists as a function when \|z\| = 1 lies in the region of convergence

==================== EXISTENCE AND CONVERGENCE ====================

Absolutely summable sequences (l1) and the Wiener algebra:

l1 existence theorem: if sum_n \|x[n]\| < inf then the series for X(w) converges absolutely and uniformly on R, X is continuous and 2*pi-periodic, and \|X(w)\| <= \|\|x\|\|_1 with equality at w = 0 for x >= 0
Inversion on l1: for x in l**1 the inverse integral returns x[n] exactly (termwise integration is legitimate by uniform convergence and orthogonality of e**(i*w*n))
l1 is sufficient, not necessary: x[n] = 1/n for n >= 1 (zero otherwise) is not in l**1 but is in l**2, and its series converges for every w not in 2*pi*Z to X(w) = -log(1 - e**(-i*w)) (principal logarithm)
Wiener algebra A(T): the set of functions on the circle with absolutely summable Fourier coefficients is a Banach algebra under pointwise product with norm \|\|x\|\|_1; the DTFT maps convolution in l**1 to this pointwise product
Wiener's lemma (1932): if X in A(T) has no zeros then 1/X in A(T); in filter language a stable (l**1) impulse response has a stable (l**1) inverse filter iff H(w) != 0 for all w
Wiener-Levy theorem: if X in A(T) and F is analytic on a neighbourhood of the range of X then F(X(w)) in A(T); example log X and sqrt(X) for X with positive real part
Bernstein theorem: if X is Holder continuous of order alpha > 1/2 then x in l**1 (sum \|x[n]\| < inf); alpha = 1/2 is sharp
Absolute convergence from smoothness (Bernstein-Cauchy-Schwarz): if X is absolutely continuous with X' in L**2(-pi, pi) then sum_(n != 0) \|x[n]\| <= (pi/sqrt(3)) * sqrt((1/(2*pi)) integral \|X'(w)\|**2 dw), because sum_(n != 0) 1/n**2 = pi**2/3 and sum n**2*\|x[n]\|**2 = (1/(2*pi)) integral \|X'\|**2
Termwise differentiation: if sum \|n\|**k*\|x[n]\| < inf then X in C**k(R) and X**(k)(w) = sum_n (-i*n)**k*x[n]*e**(-i*w*n)
Exponentially decaying sequences: if \|x[n]\| <= C*r**\|n\| for some 0 < r < 1 then X(w) extends analytically to the strip \|Im w\| < ln(1/r); conversely analyticity in the strip \|Im w\| < a implies \|x[n]\| <= C_eps*e**(-(a - eps)*\|n\|) for every eps > 0
Riemann-Lebesgue lemma (inverse direction): if X in L**1(-pi, pi) then x[n] = (1/(2*pi)) integral X(w) e**(i*w*n) dw -> 0 as \|n\| -> inf
Smoothness controls decay: if X in C**k(T) then x[n] = o(\|n\|**(-k)); if X**(k-1) is absolutely continuous with X**(k) of bounded variation then x[n] = O(\|n\|**(-k-1)); a jump in X forces x[n] ~ 1/n
Decay controls smoothness: x[n] = O(\|n\|**(-k-1-eps)) with eps > 0 implies X in C**k(T); \|x[n]\| <= C/(1 + \|n\|)**s with 1 < s < 2 implies X Holder continuous of order s - 1
Gelfand transform: the maximal ideal space of l**1(Z) under convolution is the unit circle, the Gelfand map is the DTFT; the Wiener algebra is a regular semisimple commutative Banach algebra

Square summable sequences (l2) and Plancherel:

l2 existence theorem (Riesz-Fischer): for x in l**2 the symmetric partial sums X_N(w) = sum_(\|n\|<=N) x[n]*e**(-i*w*n) converge in L**2(-pi, pi) to a function X, with (1/(2*pi)) * integral \|X\|**2 = sum \|x[n]\|**2
Plancherel isometry: the DTFT is a unitary operator from l**2(Z) onto L**2((-pi, pi), dw/(2*pi)); the inverse is the Fourier coefficient map; every L**2 function on the circle is the DTFT of a unique l**2 sequence
l2 not in l1 example: x[n] = sin(w_c*n)/(pi*n) is in l**2 (energy w_c/pi) but not in l**1; its DTFT is the discontinuous indicator of \|w\| < w_c, which is not in the Wiener algebra
Carleson-Hunt theorem: for x in l**2, X_N(w) -> X(w) for almost every w (Carleson 1966); the same holds for X in L**p, p > 1 (Hunt 1968); the maximal operator sup_N \|X_N\| is bounded on L**p, 1 < p < inf
Kolmogorov counterexamples: there is X in L**1(T) whose Fourier series diverges almost everywhere (1923) and one that diverges everywhere (1926); L**1 is the right threshold for failure of pointwise convergence
Du Bois-Reymond counterexample: there is a continuous 2*pi-periodic X whose symmetric Fourier partial sums diverge at a given point (the coefficients are in l**2 but not l**1, and the Lebesgue constants L_N ~ (4/pi**2)*ln N make this unavoidable by the uniform boundedness principle)
Hausdorff-Young inequality: for 1 <= p <= 2 and x in l**p, \|\|X\|\|_(L**(p'), dw/(2*pi)) <= \|\|x\|\|_p with 1/p + 1/p' = 1; and for X in L**p(T), \|\|x\|\|_(p') <= \|\|X\|\|_p (normalised measure)
Hardy-Littlewood weighted inequality: for X in L**p(T) with 1 < p <= 2, sum_n \|x[n]\|**p*(1 + \|n\|)**(p - 2) <= C_p*\|\|X\|\|_p**p (a refinement of Hausdorff-Young)
Partial-sum energy error: the L**2 error of the symmetric partial sum is (1/(2*pi)) integral \|X - X_N\|**2 dw = sum_(\|n\| > N) \|x[n]\|**2, which decreases to 0 for every x in l**2

Dirichlet and Fejer kernels, Lebesgue constants:

Dirichlet kernel: D_N(w) = sum_(n=-N..N) e**(-i*w*n) = sin((N + 1/2)*w)/sin(w/2), D_N(0) = 2*N + 1, 2*pi-periodic, (1/(2*pi)) integral D_N dw = 1, zeros at w = 2*pi*k/(2*N + 1) for k not divisible by 2*N + 1
Partial sums as convolution: X_N(w) = (1/(2*pi)) integral(-pi..pi) X(theta)*D_N(w - theta) dtheta, the symmetric partial sum of the Fourier series of x acting on X
Lebesgue constants: L_N = (1/(2*pi)) integral(-pi..pi) \|D_N(w)\| dw = (4/pi**2)*ln N + 1.2703... + o(1) as N -> inf (verified numerically for N = 10..200); L_N = \|\|S_N\|\| as an operator on C(T)
Lebesgue-constant values and bounds: L_0 = 1, L_1 = 1/3 + 2*sqrt(3)/pi = 1.4359...; L_N is increasing in N and (4/pi**2)*ln N < L_N < 1 + ln(2*N + 1) for N >= 1 (checked numerically N = 1..200)
Fejer kernel: F_N(w) = (1/N) * (sin(N*w/2)/sin(w/2))**2 = sum_(\|n\|<N) (1 - \|n\|/N)*e**(-i*w*n) = (1/N) sum_(m=0..N-1) D_m(w), F_N >= 0, (1/(2*pi)) integral F_N dw = 1, F_N(0) = N
Cesaro (Fejer) means: sigma_N X(w) = (1/N) sum_(m=0..N-1) X_m(w) = sum_(\|n\|<N) (1 - \|n\|/N)*x[n]*e**(-i*w*n) = (X * F_N)(w); the DTFT of the Bartlett-weighted sequence
Fejer theorem: for continuous 2*pi-periodic X, sigma_N X -> X uniformly; for X in L**p, 1 <= p < inf, in the L**p norm; for X in L**1 at every Lebesgue point (hence almost everywhere); for a jump point, to (X(w+) + X(w-))/2
Fejer kernel is an approximate identity: F_N >= 0, unit mean, and sup over delta <= \|w\| <= pi of F_N(w) <= 1/(N*sin**2(delta/2)) -> 0; this positivity is why Cesaro means do not show Gibbs overshoot
Jackson kernel (fourth-power Fejer): J_N(w) = lambda_N*(sin(M*w/2)/sin(w/2))**4 with M = floor(N/2) + 1 and lambda_N chosen so the mean is 1; it is a trigonometric polynomial of degree at most N, positive, and gives E_N(X) <= C*omega(X, 1/N) with omega the modulus of continuity
Poisson kernel (Abel means): P_r(w) = sum_n r**\|n\|*e**(-i*w*n) = (1 - r**2)/(1 - 2*r*cos(w) + r**2), 0 <= r < 1; positive, unit mean, P_r -> 2*pi*delta periodic (as a distribution) when r -> 1-
Abel means: A_r X(w) = sum_n r**\|n\|*x[n]*e**(-i*w*n) = (X * P_r)(w)/(2*pi) -> X(w) at every continuity point and at every Lebesgue point of an L**1 function; it is the harmonic extension to the disc
Conjugate Dirichlet kernel: tilde D_N(w) = 2*sum_(n=1..N) sin(w*n) = (cos(w/2) - cos((N + 1/2)*w))/sin(w/2); its limit as N -> inf is the principal value cot(w/2) in the sense of distributions (Abel summation)
Dirichlet-Jordan test: if X is of bounded variation in a neighbourhood of w0 then X_N(w0) -> (X(w0+) + X(w0-))/2; if X is continuous and of bounded variation the convergence is uniform
Dini test: if integral near 0 of \|X(w0 + t) + X(w0 - t) - 2*S\|/t dt < inf for some S then X_N(w0) -> S; implied by a Holder condition at w0
Lebesgue inequality and Lipschitz rate: \|\|X - X_N\|\|_inf <= (1 + L_N)*E_N(X) with E_N the best uniform approximation error by trigonometric polynomials of degree N; if \|X(w) - X(w')\| <= K*\|w - w'\|**alpha (0 < alpha <= 1) then \|\|X - X_N\|\|_inf = O(K*N**(-alpha)*ln N)
Jackson-Bernstein characterisation: E_N(X) = O(N**(-k-alpha)) iff X in C**k with X**(k) Holder of order alpha (0 < alpha < 1), N = polynomial degree

Gibbs phenomenon:

Gibbs overshoot constant: for a jump of height J at w0 the partial sums X_N overshoot by J*(Si(pi)/pi - 1/2) = 0.0894898...*J, i.e. 8.949 percent of the jump, with Si the sine integral; the limit does not decrease with N
Gibbs peak location: for the truncated ideal lowpass impulse response sin(w_c*n)/(pi*n), \|n\| <= N, the extrema of the frequency response near the edge are at w = w_c +- k*pi/(N + 1/2), k = 1, 2, ...; the first overshoot (value 1.0895 for N large) is at w = w_c - pi/(N + 1/2), the first undershoot at w_c + pi/(N + 1/2)
Gibbs width: the overshoot region narrows like 1/N (the first peak moves to the jump as N -> inf) while the height remains 8.949 percent, so the L**2 and the Cesaro convergence hold but uniform convergence of X_N fails near a jump
Gibbs for the sawtooth: x[n] = (-1)**(n+1)/n (n >= 1), x[-n] = -x[n], x[0] = 0 has X(w) = -i*w on (-pi, pi) (periodic sawtooth, jump 2*pi at w = pi); the partial sums overshoot the jump by 0.0895 * 2*pi
Lanczos sigma factors: multiplying x[n], \|n\| <= N, by sin(pi*n/(N + 1))/(pi*n/(N + 1)) (a first-order Cesaro-type smoothing of the partial sum) reduces the Gibbs overshoot from 8.95 percent to about 1.2 percent of the jump at the cost of a wider transition
Fejer weights remove Gibbs: sigma_N X has no overshoot (positive kernel, monotone near a jump of a monotone function) at the price of resolution: transition width 4*pi/N versus 2*pi/N
Window method link: multiplying the truncated impulse response by a smooth window trades transition width against sidelobe level and Gibbs ripple; see the window chapters (Kaiser: ripple set by beta, width by length)

Cesaro/Abel summability and distributions on the circle:

Distributional DTFT: sequences of polynomial growth, \|x[n]\| <= C*(1 + \|n\|)**m, define periodic tempered distributions X(w) = sum_n x[n]*e**(-i*w*n) (convergent in the sense of distributions on the circle); inversion holds by testing against smooth periodic functions
Dirac comb identity: sum_(n=-inf..inf) e**(-i*w*n) = 2*pi*sum_(k=-inf..inf) delta(w - 2*pi*k) (Poisson summation; Abel limit of the Poisson kernel as r -> 1-)
Distributions on the circle are periodic distributions: the space of tempered periodic distributions is isomorphic to sequences of polynomial growth via the DTFT (the dual of the rapidly decaying sequences s and smooth periodic functions C**inf(T))
Delta function periodised: delta_T(w) = sum_k delta(w - 2*pi*k) has Fourier coefficients 1/(2*pi) for every n, hence x[n] = 1 for the transform 2*pi*delta_T(w)
Sign sequence by Abel summation: sgn[n] (sgn[0] = 0) has DTFT -i*cot(w/2) = -2*i*sum_(n>=1) sin(w*n) in the Abel sense (principal value at w = 0 mod 2*pi), verified with r = 0.9999
Cauchy principal value: the distribution pv cot(w/2) acts as <pv cot(w/2), phi> = lim_(eps -> 0) integral_(eps<\|w\|<pi) cot(w/2)*phi(w) dw for smooth periodic phi
Sokhotski-Plemelj on the circle: sum_(n>=0) e**(-i*w*n) = lim_(r->1-) 1/(1 - r*e**(-i*w)) = 1/2 - (i/2)*pv cot(w/2) + pi*delta_T(w), the DTFT of the unit step u[n], with delta_T the 2*pi-periodic delta comb
Polynomial growth sequences: n**k has DTFT 2*pi*i**k*delta_T**(k)(w) (k-th distributional derivative of the periodised delta), because n**k <-> (i*d/dw)**k applied to the transform of 1
Slowly growing but non-tempered counterexample: x[n] = e**(\|n\|) has no DTFT even in the distributional sense on the circle (no tempered distribution); only a two-sided Z-transform in no annulus exists
One-sided exponential growth: x[n] = a**n*u[n] with \|a\| > 1 has no DTFT; its Z-transform converges for \|z\| > \|a\| and the unit circle lies outside the region of convergence
Marginally stable sequence: x[n] = a**n*u[n] with \|a\| = 1 has the DTFT 1/(1 - a*e**(-i*w)) + pi*delta_T(w - arg a) (principal-value part plus a delta at the pole angle)
Wiener atom lemma: if r[n] = integral e**(i*w*n) dmu(w) for a finite measure mu on the circle then mu({w0}) = lim_(N->inf) (1/(2*N + 1)) sum_(n=-N..N) r[n]*e**(-i*w0*n)
Herglotz theorem: a sequence r[n] is positive semi-definite (all Toeplitz matrices [r[j - k]] are positive semi-definite) iff r[n] = (1/(2*pi)) integral e**(i*w*n) dmu(w) for a positive finite measure mu on the circle (Bochner's theorem for Z)
Fejer-Riesz theorem: a trigonometric polynomial P(w) = sum_(n=-N..N) p[n]*e**(-i*w*n) with P(w) >= 0 for all w equals \|q(e**(i*w))\|**2 for a polynomial q of degree N; q can be chosen with all zeros in the closed unit disc
Riemann-Lebesgue failure for singular measures: an absolutely continuous measure has Fourier coefficients r[n] -> 0, so a pure-point or singular spectrum is the only way r[n] can fail to tend to zero (e.g. r[n] = e**(i*w0*n))

==================== PROPERTY TABLE (INTEGER INDEX, 2*PI-PERIODIC FREQUENCY) ====================

Linearity, shifts, reversal, conjugation:

Linearity: a*x[n] + b*y[n] -> a*X(w) + b*Y(w), a, b complex
Time shift: x[n - n0] -> e**(-i*w*n0)*X(w), n0 integer; magnitude unchanged, phase changes by -w*n0, group delay increases by n0
Frequency shift (modulation by a complex exponential): e**(i*w0*n)*x[n] -> X(w - w0), w0 real; the shift is cyclic modulo 2*pi
Modulation by a real cosine: cos(w0*n)*x[n] -> (X(w - w0) + X(w + w0))/2 and sin(w0*n)*x[n] -> (X(w - w0) - X(w + w0))/(2*i)
Modulation by (-1)**n: (-1)**n*x[n] -> X(w - pi) = X(w + pi); lowpass and highpass are exchanged (w -> pi - w for real symmetric responses)
Time reversal: x[-n] -> X(-w); for the one-sided transform in z this is X(1/z)
Complex conjugation: conj(x[n]) -> conj(X(-w))
Conjugate time reversal: conj(x[-n]) -> conj(X(w)); a sequence with x[n] = conj(x[-n]) (conjugate symmetric) has a real DTFT
Even and odd parts of a real sequence: x_e -> Re X(w) = X_R(w) (real, even in w) and x_o -> i*Im X(w) (imaginary, odd in w)
Conjugate-even and conjugate-odd parts of a complex sequence: x_ce[n] = (x[n] + conj(x[-n]))/2 -> Re X(w) and x_co[n] = (x[n] - conj(x[-n]))/2 -> i*Im X(w)
Real part and imaginary part of a sequence: Re x[n] -> (X(w) + conj(X(-w)))/2 and i*Im x[n] -> (X(w) - conj(X(-w)))/2
Real sequence symmetry: x real <=> X(-w) = conj(X(w)); so \|X\| is even and arg X is odd, and one need only tabulate w in [0, pi]
Real even sequence: x[n] = x[-n] real <=> X(w) real and even; X(w) = x[0] + 2*sum_(n>=1) x[n]*cos(w*n)
Real odd sequence: x[n] = -x[-n] real <=> X(w) purely imaginary and odd; X(w) = -2*i*sum_(n>=1) x[n]*sin(w*n)
Imaginary sequence: x[n] = i*g[n] with g real <=> X(-w) = -conj(X(w))
Symmetry table: real & even -> real & even; real & odd -> imaginary & odd; imaginary & even -> imaginary & even; imaginary & odd -> real & odd; (and conversely for the inverse transform)
Causality and the Hilbert pair: a real causal sequence satisfies x[n] = 2*x_e[n]*u[n] - x_e[0]*delta[n] (x_e the even part), so Im X(w) is the discrete Hilbert transform of Re X(w) (see the Hilbert chapter)
Periodicity of the transform: X(w + 2*pi*k) = X(w); a sequence defined only on the integers has no information beyond one period, so any spectrum is a function on the circle
Linear phase shift of a spectrum: X(w)*e**(-i*w*m) (m integer) is the delay x[n - m]; fractional m produces the bandlimited interpolation delay (see the fractional delay chapter), not a shift of the stored samples

Convolution, multiplication, correlation:

Convolution theorem: (x * y)[n] = sum_k x[k]*y[n - k] -> X(w)*Y(w); valid for x, y in l**1, and for x in l**1, y in l**2 (result in l**2), and for x, y in l**2 when the product XY in L**1 is read as the DTFT of an l**inf (c_0) sequence
Product (windowing) theorem: x[n]*y[n] -> (1/(2*pi)) integral(-pi..pi) X(theta)*Y(w - theta) dtheta, the periodic (circular) convolution on the circle; for x, y in l**2 the product sequence is in l**1 (Cauchy-Schwarz), so its DTFT is continuous and the integral converges absolutely
Cross-correlation: r_xy[m] = sum_n x[n + m]*conj(y[n]) -> X(w)*conj(Y(w)) (convention r_xy[m] = sum x[n + m] conj y[n])
Autocorrelation and energy spectral density: r_xx[m] = sum_n x[n + m]*conj(x[n]) -> \|X(w)\|**2, which is real, non-negative and periodic; r_xx[0] = energy
Autocorrelation is conjugate-symmetric: r_xx[-m] = conj(r_xx[m]); for real x, r_xx is real and even and \|X(w)\|**2 is even in w
Deconvolution identity: if Y(w) = H(w)*X(w) and H(w) != 0 everywhere then X = Y/H; stable inversion requires 1/H in the Wiener algebra (Wiener's lemma) when h in l**1
Convolution with a delta comb (periodisation): (x * sum_k delta[. - k*N])[n] = sum_k x[n - k*N] -> (2*pi/N) * sum_(m=0..N-1) X(2*pi*m/N)*delta(w - 2*pi*m/N) (periodic comb of N lines; the spectrum is sampled)
Product of an N-periodic sequence and x: p[n]*x[n] with p[n] = sum_(k=0..N-1) P[k]*e**(2*pi*i*k*n/N)/N -> (1/N) sum_(k=0..N-1) P[k]*X(w - 2*pi*k/N)
Quadrature demodulation: x[n]*e**(-i*w0*n) -> X(w + w0) moves the spectrum at w0 to DC; a lowpass of cutoff w_c applied afterwards retains the original band \|w - w0\| < w_c as a complex baseband signal

Differentiation, moments, summation:

Frequency differentiation: n*x[n] -> i*dX/dw; n**k*x[n] -> i**k*d**k X/dw**k, valid when sum \|n\|**k*\|x[n]\| < inf
Frequency derivative of the transform: dX/dw = -i*sum_n n*x[n]*e**(-i*w*n); X'(0) = -i*sum n*x[n]
Moment theorem: sum_n n**k*x[n] = i**k*X**(k)(0) = (i*d/dw)**k X at w = 0; k = 0: sum x[n] = X(0), k = 1: sum n*x[n] = i*X'(0)
DC and Nyquist values: X(0) = sum_n x[n] and X(pi) = sum_n (-1)**n*x[n]; for real x both are real
Mean value of the spectrum: x[0] = (1/(2*pi)) integral(-pi..pi) X(w) dw; more generally x[n0] = mean of X(w)*e**(i*w*n0)
Centroid of a sequence: sum n*x[n] / sum x[n] = i*X'(0)/X(0) (sum x != 0); for real x it equals the group delay at DC, tau_g(0)
First difference: x[n] - x[n - 1] -> (1 - e**(-i*w))*X(w); magnitude 2*\|sin(w/2)\| (zero at DC, gain 2 at Nyquist)
Central difference: (x[n + 1] - x[n - 1])/2 -> i*sin(w)*X(w) (derivative approximation: i*w*X for small w with relative error w**2/6)
Second difference: x[n + 1] - 2*x[n] + x[n - 1] -> -4*sin(w/2)**2*X(w) = (2*cos(w) - 2)*X(w) (discrete Laplacian symbol)
k-th difference: (1 - e**(-i*w))**k*X(w) is the DTFT of the k-th backward difference; magnitude (2*\|sin(w/2)\|)**k
Accumulation without a delta term: if X(0) = 0 and X(w)/(1 - e**(-i*w)) is the DTFT of an l**2 sequence, the running sum y[n] = sum_(k<=n) x[k] has DTFT X(w)/(1 - e**(-i*w))
Accumulation in general (summation property): sum_(k=-inf..n) x[k] -> X(w)/(1 - e**(-i*w)) + pi*X(0)*sum_k delta(w - 2*pi*k)
Alternating sum: sum_n (-1)**n*x[n] = X(pi); sum over even n of x[n] = (X(0) + X(pi))/2 and over odd n = (X(0) - X(pi))/2
Sum of a product: sum_n x[n]*y[n] = (1/(2*pi)) integral X(w)*Y(-w) dw (no conjugation); with conjugation it is Parseval sum x[n]*conj(y[n]) = (1/(2*pi)) integral X(w)*conj(Y(w)) dw
Finite impulse response spectrum is a trigonometric polynomial: x supported on {0..N-1} gives X(w) = P(e**(-i*w)) with P a polynomial of degree N - 1, at most N - 1 zeros on the circle, and X is entire in w (analytic in the whole complex plane)

Rate change and index maps:

Upsampling (zero stuffing) by L: x_(L)[n] = x[n/L] if L divides n, else 0 -> X(L*w); L - 1 images of the baseband appear in a 2*pi period
Downsampling (decimation) by M: y[n] = x[M*n] -> (1/M) sum_(m=0..M-1) X((w - 2*pi*m)/M); aliasing of M shifted, stretched copies
Sample selection by index pattern: y[n] = x[n] if M divides n else 0 (comb sampling) -> (1/M) sum_(m=0..M-1) X(w - 2*pi*m/M)
Time expansion with hold: y[n] = x[floor(n/L)] -> X(L*w)*(1 - e**(-i*L*w))/(1 - e**(-i*w)) (zero-order-hold interpolator, a Dirichlet kernel factor of length L)
Polyphase component spectra: x_p[n] = x[M*n + p] -> X_p(w) = (1/M) sum_(m=0..M-1) e**(i*(w - 2*pi*m)*p/M)*X((w - 2*pi*m)/M); X(w) = sum_(p=0..M-1) e**(-i*w*p)*X_p(M*w)
Flip about a centre: x[N - n] -> e**(-i*w*N)*X(-w); symmetry about N/2 means x[n] = x[N - n] gives X(w) = e**(-i*w*N/2)*A(w) with A real for real x
Periodic extension and DFT sampling: periodic summation x_N[n] = sum_k x[n - kN] <-> samples X(2*pi*m/N), m = 0..N-1 (DFT of one period of x_N equals X sampled at those frequencies)
Sampling the DTFT: X(2*pi*m/N) for m = 0..N-1 are the DFT of the N-periodic summation of x; for a sequence supported in [0, N - 1] the N DFT values determine x uniquely
Frequency sampling theorem: a sequence supported in an interval of length N is exactly recoverable from X at N or more equispaced points; with fewer points time-domain aliasing x_N occurs
Zero padding in time: padding a length-N sequence to length K > N and taking a K-point DFT samples the same DTFT on a finer grid of spacing 2*pi/K (interpolates, adds no information)

Energy, symmetric forms and uncertainty:

Parseval: sum_n \|x[n]\|**2 = (1/(2*pi)) integral(-pi..pi) \|X(w)\|**2 dw (x in l**2); holds with equal energy in the signal and spectrum under the 1/(2*pi) measure
Generalised Parseval (Plancherel polarisation): sum_n x[n]*conj(y[n]) = (1/(2*pi)) integral X(w)*conj(Y(w)) dw
Energy in a band: for an ideal bandpass projection E_(band) = (1/(2*pi)) integral_band \|X\|**2 dw is the energy of the output of the ideal filter of the band
Slepian concentration problem: among unit-energy sequences supported on {0..N-1} the largest fraction of energy in \|w\| <= W is lambda_0(N, W), the largest eigenvalue of the N x N matrix [sin(W*(m - n))/(pi*(m - n))] (diagonal W/pi); the maximiser is the zeroth discrete prolate spheroidal sequence
Discrete support uncertainty (Donoho-Stark): for a nonzero x of length N, the number of nonzero samples times the number of nonzero DFT bins is at least N, hence their sum is at least 2*sqrt(N); equality for Dirac combs
Time-limited and band-limited are exclusive: a nonzero x of finite support has X entire in w and so cannot vanish on an interval; a nonzero X vanishing on an interval of the circle has x of infinite support
Frequency-derivative Parseval: (1/(2*pi)) integral(-pi..pi) \|X'(w)\|**2 dw = sum_n n**2*\|x[n]\|**2 (both sides finite or both infinite), the sequence-domain second moment

==================== DTFT PAIRS FOR STANDARD SEQUENCES ====================

DTFT pairs of verified sequences (w real; every row checked numerically against the defining sum, truncated sums with error bounds, Fejer-weighted sums for slowly decaying sequences, Abel sums for distributional parts):

| sequence x[n] | DTFT X(w) |
|---|---|
| **Impulses and finite-length sequences** | |
| delta[n - k] (k integer) | e**(-i*k*w) |
| (delta[n + k] + delta[n - k])/2 (k integer) | cos(k*w) |
| (delta[n + k] - delta[n - k])/(2*i) | sin(k*w) |
| rect_M[n] = 1 for \|n\| <= M, else 0 | D_M(w) = sin((M + 1/2)*w)/sin(w/2) (Dirichlet kernel, real and even) |
| 1 for n0 <= n <= n0 + N - 1, else 0 | e**(-i*w*(n0 + (N - 1)/2))*sin(N*w/2)/sin(w/2) (linear phase, group delay n0 + (N - 1)/2) |
| Bartlett (triangle) 1 - \|n\|/M for \|n\| < M, else 0 | F_M(w) = (1/M)*(sin(M*w/2)/sin(w/2))**2 (Fejer kernel, non-negative) |
| C(N, n) for 0 <= n <= N (binomial coefficients) | (1 + e**(-i*w))**N = (2*cos(w/2))**N*e**(-i*N*w/2) |
| (-1)**n*C(N, n) for 0 <= n <= N | (1 - e**(-i*w))**N = (2*sin(w/2))**N*e**(i*N*(pi - w)/2) |
| (-1)**n*rect_M[n] | D_M(w - pi) = sin((M + 1/2)*(w - pi))/sin((w - pi)/2) |
| cos(w0*n)*rect_M[n] | (D_M(w - w0) + D_M(w + w0))/2 |
| cos(w0*n) for 0 <= n <= N - 1 | (1/2)*(Dn_N(w - w0) + Dn_N(w + w0)) with Dn_N(v) = e**(-i*v*(N - 1)/2)*sin(N*v/2)/sin(v/2) |
| n for \|n\| <= M, else 0 | i*D_M'(w) = -2*i*sum_(n=1..M) n*sin(n*w) |
| n for 0 <= n <= N - 1 | sum_(n=0..N-1) n*e**(-i*n*w) = (e**(-i*w) - N*e**(-i*N*w) + (N - 1)*e**(-i*(N + 1)*w))/(1 - e**(-i*w))**2 |
| **Geometric, exponential and rational sequences** | |
| a**n*u[n] (\|a\| < 1) | 1/(1 - a*e**(-i*w)) |
| a**(n - k)*u[n - k] (\|a\| < 1, k integer) | e**(-i*k*w)/(1 - a*e**(-i*w)) |
| -b**n*u[-n - 1] (\|b\| > 1) | 1/(1 - b*e**(-i*w)) (same formula as the causal case, anti-causal region of convergence) |
| a**\|n\| (\|a\| < 1, real a) | (1 - a**2)/(1 - 2*a*cos(w) + a**2) (Poisson kernel; positive for a > 0) |
| e**(-b*\|n\|) (b > 0) | sinh(b)/(cosh(b) - cos(w)) |
| a**\|n\|*cos(w0*n) (\|a\| < 1) | (1/2)*((1 - a**2)/(1 - 2*a*cos(w - w0) + a**2) + (1 - a**2)/(1 - 2*a*cos(w + w0) + a**2)) |
| (n + 1)*a**n*u[n] (\|a\| < 1) | 1/(1 - a*e**(-i*w))**2 |
| n*a**n*u[n] (\|a\| < 1) | a*e**(-i*w)/(1 - a*e**(-i*w))**2 |
| n**2*a**n*u[n] (\|a\| < 1) | a*e**(-i*w)*(1 + a*e**(-i*w))/(1 - a*e**(-i*w))**3 |
| C(n + k - 1, k - 1)*a**n*u[n] (\|a\| < 1, k >= 1 integer) | 1/(1 - a*e**(-i*w))**k (k = 3 verified) |
| complex a: a**n*u[n] with a = r*e**(i*theta), r < 1 | 1/(1 - r*e**(i*(theta - w))), peak 1/(1 - r) at w = theta |
| r**n*cos(w0*n)*u[n] (\|r\| < 1) | (1 - r*cos(w0)*e**(-i*w))/(1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w)) |
| r**n*sin(w0*n)*u[n] (\|r\| < 1) | r*sin(w0)*e**(-i*w)/(1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w)) |
| a**n*u[n] - a**n*u[n - N] = a**n for 0 <= n <= N - 1 (any a) | (1 - a**N*e**(-i*N*w))/(1 - a*e**(-i*w)) (a*e**(-i*w) != 1) |
| 1/n! for n >= 0, a**n/n! (a complex) | exp(a*e**(-i*w)) (entire function of e**(-i*w)) |
| (-1)**(n + 1)/n for n >= 1 (zero otherwise) | log(1 + e**(-i*w)) for w != pi (mod 2*pi), principal branch |
| a**n/n for n >= 1 (\|a\| < 1; also \|a\| = 1, a != 1) | -log(1 - a*e**(-i*w)) (principal branch) |
| 1/(n**2 + b**2) (b > 0), all integers n | (pi/b)*cosh(b*(pi - \|w\|))/sinh(pi*b) for \|w\| <= pi (periodic extension) |
| 1/(n + b) for all integers n (b not an integer) | pi*e**(i*b*(w - pi))/sin(pi*b) for 0 < w < 2*pi (symmetric summation, periodic extension) |
| J_n(z) (Bessel functions of the first kind, integer order n, real z) | e**(-i*z*sin(w)) (Jacobi-Anger) |
| I_n(z) (modified Bessel functions, integer order, z real) | e**(z*cos(w)) (generating function) |
| exp(-n**2/(2*s**2)) (s > 0) | sqrt(2*pi)*s*sum_k exp(-s**2*(w - 2*pi*k)**2/2) (Poisson summation; for \|w\| <= pi the k = 0 term alone has absolute error below 2*sqrt(2*pi)*s*exp(-pi**2*s**2/2)/(1 - exp(-2*pi**2*s**2)), about 4e-7 at w = 0.7 for s = 1) |
| exp(-a*n**2) (a > 0) | sqrt(pi/a)*sum_k exp(-(w - 2*pi*k)**2/(4*a)) |
| **Sinc sequences and ideal bandlimited sequences** | |
| sin(w_c*n)/(pi*n) (value w_c/pi at n = 0; 0 < w_c < pi) | 1 for \|w\| < w_c, 0 for w_c < \|w\| <= pi (ideal lowpass, 2*pi-periodic; value 1/2 at the edges) |
| (sin(w_c*n)/(pi*n))**2 (w_c <= pi/2) | (2*w_c - \|w\|)/(2*pi) for \|w\| < 2*w_c, 0 for 2*w_c <= \|w\| <= pi (triangle) |
| 2*cos(w0*n)*sin(w_c*n)/(pi*n) (ideal bandpass; w0 + w_c <= pi, w0 >= w_c) | 1 for \|\|w\| - w0\| < w_c (two bands), 0 otherwise on (-pi, pi] |
| delta[n] - sin(w_c*n)/(pi*n) (ideal highpass) | 0 for \|w\| < w_c, 1 for w_c < \|w\| <= pi |
| sin(pi*n/2)/(pi*n) (half-band lowpass; value 1/2 at n = 0) | 1 for \|w\| < pi/2, 0 for pi/2 < \|w\| <= pi; zero at all nonzero even n (Nyquist-2 property) |
| sin(pi*(n - d))/(pi*(n - d)) (ideal fractional delay d, non-integer) | e**(-i*w*d) for \|w\| < pi (periodic extension with a jump at w = pi unless d is an integer) |
| (-1)**n/n for n != 0, 0 at n = 0 (ideal discrete differentiator) | i*w for \|w\| < pi (periodic sawtooth, jump 2*pi*i at w = pi) |
| (1 - (-1)**n)/(pi*n) = 2*sin(pi*n/2)**2/(pi*n) for n != 0, 0 at n = 0 (ideal discrete Hilbert transformer) | -i*sgn(w) for \|w\| < pi, 0 at w = 0 and w = pi |
| 2*cos(pi*n/2)*sin(pi*n/4)/(pi*n) (bandpass of centre pi/2 and half-width pi/4; value 1/2 at n = 0) | 1 for pi/4 < \|w\| < 3*pi/4 (centre w0 = pi/2, half-width pi/4) |
| sin(w_c*n)/(pi*n) with pi < w_c < 2*pi (oversampled sinc; value w_c/pi at n = 0) | 1 for \|w\| < 2*pi - w_c and 2 for 2*pi - w_c < \|w\| <= pi (the ideal lowpass band wraps around and overlaps: aliasing of the periodised rectangle) |
| **Steps, signs and ramps (regular part checked by Abel summation; delta terms are delta_T(w - w0) = sum_k delta(w - w0 - 2*pi*k))** | |
| u[n] (unit step) | 1/(1 - e**(-i*w)) + pi*delta_T(w) = 1/2 - (i/2)*cot(w/2) + pi*delta_T(w) |
| u[n - 1] | e**(-i*w)/(1 - e**(-i*w)) + pi*delta_T(w) |
| u[-n] (anti-causal step) | 1/(1 - e**(i*w)) + pi*delta_T(w) |
| sgn[n] (+1 for n > 0, -1 for n < 0, 0 at n = 0) | -i*cot(w/2) (principal value at w = 0 mod 2*pi; no delta term) |
| sgn'[n] = 1 for n >= 0, -1 for n < 0 (sign with sgn'[0] = 1) | 1 - i*cot(w/2) (principal value, no delta; equals 1 + the DTFT of sgn[n]) |
| (-1)**n*u[n] | 1/(1 + e**(-i*w)) + pi*delta_T(w - pi) |
| e**(i*w0*n)*u[n] (w0 real, not a multiple of 2*pi) | 1/(1 - e**(i*w0)*e**(-i*w)) + pi*delta_T(w - w0) |
| cos(w0*n)*u[n] | (1 - cos(w0)*e**(-i*w))/(1 - 2*cos(w0)*e**(-i*w) + e**(-2*i*w)) + (pi/2)*(delta_T(w - w0) + delta_T(w + w0)) |
| sin(w0*n)*u[n] | sin(w0)*e**(-i*w)/(1 - 2*cos(w0)*e**(-i*w) + e**(-2*i*w)) + (pi/(2*i))*(delta_T(w - w0) - delta_T(w + w0)) |
| n*u[n] (unit ramp) | e**(-i*w)/(1 - e**(-i*w))**2 + i*pi*delta_T'(w) = -1/(4*sin(w/2)**2) + i*pi*delta_T'(w) (Hadamard finite part at w = 0) |
| \|n\| | -1/(2*sin(w/2)**2) = -1/(1 - cos(w)) (finite part at w = 0; no delta term) |
| n**2*u[n] | e**(-i*w)*(1 + e**(-i*w))/(1 - e**(-i*w))**3 - pi*delta_T''(w) (finite part at w = 0) |
| u[n] - u[n - N] (rectangle on 0..N - 1; compare the step) | (1 - e**(-i*N*w))/(1 - e**(-i*w)); the two deltas at w = 0 cancel |
| 1/n for n >= 1 (harmonic sequence, zero otherwise) | -log(1 - e**(-i*w)) = -log(2*sin(w/2)) + i*(pi - w)/2 for 0 < w < 2*pi |
| **RC pulse, probability sequences and window-modulated sinusoids** | |
| raised-cosine pulse h[n] = sinc(n/L)*cos(pi*beta*n/L)/(1 - (2*beta*n/L)**2), sinc(t) = sin(pi*t)/(pi*t), L >= 1 + beta, 0 <= beta <= 1 | H(w) = L for \|w\| <= (1 - beta)*pi/L; (L/2)*(1 + cos((L/(2*beta))*(\|w\| - (1 - beta)*pi/L))) for (1 - beta)*pi/L < \|w\| < (1 + beta)*pi/L; 0 up to pi (Nyquist pulse, zero ISI at multiples of L; the value at n = +-L/(2*beta) is (pi/4)*sinc(1/(2*beta))) |
| geometric pmf p*(1 - p)**(n - 1)*u[n - 1] (0 < p <= 1) | p*e**(-i*w)/(1 - (1 - p)*e**(-i*w)) (characteristic function at -w) |
| Poisson pmf e**(-lambda)*lambda**n/n! (n >= 0) | exp(lambda*(e**(-i*w) - 1)) |
| binomial pmf C(N, n)*p**n*(1 - p)**(N - n) (0 <= n <= N) | (1 - p + p*e**(-i*w))**N |
| negative binomial pmf C(n - 1, r - 1)*p**r*(1 - p)**(n - r), n >= r | (p*e**(-i*w)/(1 - (1 - p)*e**(-i*w)))**r |
| discrete uniform pmf 1/N on 0..N - 1 | (1/N)*e**(-i*w*(N - 1)/2)*sin(N*w/2)/sin(w/2) |
| Skellam/Bessel pmf: e**(-(mu1 + mu2))*(mu1/mu2)**(n/2)*I_n(2*sqrt(mu1*mu2)), all integers n | exp(mu1*(e**(-i*w) - 1) + mu2*(e**(i*w) - 1)) (difference of independent Poisson variables) |

Dual pairs (spectrum X(w) given, sequence x[n] obtained by the inverse DTFT; every row checked by numerical integration of the inverse integral):

| spectrum X(w) | sequence x[n] |
|---|---|
| **Closed-form inverse transforms** | |
| w on (-pi, pi), extended periodically (sawtooth) | -i*(-1)**n/n for n != 0, 0 at n = 0 |
| \|w\| on [-pi, pi] (periodic triangle wave) | pi/2 at n = 0, ((-1)**n - 1)/(pi*n**2) for n != 0 (-2/(pi*n**2) for odd n, 0 for even n != 0) |
| w**2 on [-pi, pi] | pi**2/3 at n = 0, 2*(-1)**n/n**2 for n != 0 |
| (pi - w)/2 on (0, 2*pi) | i/(2*n) for n != 0, 0 at n = 0 |
| -log(2*\|sin(w/2)\|) (logarithmic singularity at w = 0) | 1/(2*\|n\|) for n != 0, 0 at n = 0 |
| \|sin(w/2)\| (full-wave rectified sine) | 2/(pi*(1 - 4*n**2)) |
| cos(w/2) on (-pi, pi), extended periodically (half-cosine, period 2*pi, sign flips with each period of w/2) | 2*(-1)**n/(pi*(1 - 4*n**2)) |
| cos(w/2)**(2*m) (m >= 0 integer) | C(2*m, m - n)/4**m for \|n\| <= m, else 0 (m = 3 verified) |
| sin(w/2)**(2*m) (m >= 0 integer) | (-1)**n*C(2*m, m - n)/4**m for \|n\| <= m, else 0 (m = 3 verified) |
| e**(a*cos(w)) (a real) | I_n(a) (modified Bessel function; a = 1.7 verified) |
| 1/(1 - 2*a*cos(w) + a**2) (\|a\| < 1) | a**\|n\|/(1 - a**2) |
| 1/(1 - a*e**(-i*w))**k (\|a\| < 1) | C(n + k - 1, k - 1)*a**n for n >= 0, else 0 (k = 4 verified) |
| cos(a*sin(w)), a real | J_n(a) for even n, 0 for odd n (a = 1.3 verified) |
| exp(i*a*w) on (-pi, pi), a real non-integer (fractional advance symbol) | sin(pi*(n + a))/(pi*(n + a)) (sinc sequence centred at n = -a; for exp(-i*a*w) the centre is n = a) |

DTFT pairs of periodic and non-summable sequences as impulse trains (delta_T(v) = sum_k delta(v - 2*pi*k), distributional sense):

| sequence x[n] | DTFT X(w) |
|---|---|
| **Constants and complex exponentials** | |
| 1 for all n | 2*pi*delta_T(w) |
| e**(i*w0*n) | 2*pi*delta_T(w - w0) |
| A*e**(i*(w0*n + phi)) | 2*pi*A*e**(i*phi)*delta_T(w - w0) |
| sum_(k=1..K) A_k*e**(i*w_k*n) (sum of complex tones) | 2*pi*sum_k A_k*delta_T(w - w_k) |
| (-1)**n = e**(i*pi*n) | 2*pi*delta_T(w - pi) |
| n (linear ramp, all n) | 2*pi*i*delta_T'(w) |
| n**k (k >= 0 integer) | 2*pi*i**k*delta_T**(k)(w) |
| n*e**(i*w0*n) | 2*pi*i*delta_T'(w - w0) |
| **Real sinusoids** | |
| cos(w0*n) | pi*(delta_T(w - w0) + delta_T(w + w0)) |
| sin(w0*n) | -i*pi*(delta_T(w - w0) - delta_T(w + w0)) |
| A*cos(w0*n + phi) | pi*A*(e**(i*phi)*delta_T(w - w0) + e**(-i*phi)*delta_T(w + w0)) |
| cos(w0*n)**2 = (1 + cos(2*w0*n))/2 | pi*delta_T(w) + (pi/2)*(delta_T(w - 2*w0) + delta_T(w + 2*w0)) |
| sin(w0*n)**2 = (1 - cos(2*w0*n))/2 | pi*delta_T(w) - (pi/2)*(delta_T(w - 2*w0) + delta_T(w + 2*w0)) |
| cos(w0*n)*cos(w1*n) | (pi/2)*(delta_T(w - w0 - w1) + delta_T(w + w0 + w1) + delta_T(w - w0 + w1) + delta_T(w + w0 - w1)) |
| (1 + m*cos(w_m*n))*cos(w_c*n) (amplitude modulation, depth m) | pi*(delta_T(w - w_c) + delta_T(w + w_c)) + (pi*m/2)*(delta_T(w - w_c - w_m) + delta_T(w - w_c + w_m) + delta_T(w + w_c - w_m) + delta_T(w + w_c + w_m)) |
| cos(w0*n)*(-1)**n = cos((w0 + pi)*n) | pi*(delta_T(w - w0 - pi) + delta_T(w + w0 + pi)) |
| cos(pi*n/2) (period 4) | pi*(delta_T(w - pi/2) + delta_T(w + pi/2)) |
| cos(2*pi*n/N) (period N) | pi*(delta_T(w - 2*pi/N) + delta_T(w + 2*pi/N)) |
| n*cos(w0*n) | i*pi*(delta_T'(w - w0) + delta_T'(w + w0)) |
| e**(i*b)*e**(i*a*n) (constant phase offset b, frequency a) | 2*pi*e**(i*b)*delta_T(w - a) |
| **Impulse trains and periodic sequences** | |
| sum_k delta[n - k*N] (impulse train of period N) | (2*pi/N)*sum_(m=0..N-1) delta_T(w - 2*pi*m/N) |
| sum_k delta[n - n0 - k*N] | (2*pi/N)*sum_(m=0..N-1) e**(-i*2*pi*m*n0/N)*delta_T(w - 2*pi*m/N) |
| 1 + (-1)**n = 2 for even n, 0 for odd n | 2*pi*delta_T(w) + 2*pi*delta_T(w - pi) |
| general N-periodic x[n] with DFS coefficients X_p[k] = sum_(n=0..N-1) x[n]*e**(-2*pi*i*k*n/N) | (2*pi/N)*sum_(k=0..N-1) X_p[k]*delta_T(w - 2*pi*k/N) |
| sum_(k=-M..M) e**(2*pi*i*k*n/N) = sin((2*M + 1)*pi*n/N)/sin(pi*n/N) (periodic sinc, period N, 2*M + 1 <= N) | 2*pi*sum_(k=-M..M) delta_T(w - 2*pi*k/N) |
| periodic rectangular wave of period N: 1 for 0 <= n mod N < L, else 0 | (2*pi/N)*sum_(k=0..N-1) e**(-i*pi*k*(L - 1)/N)*(sin(pi*k*L/N)/sin(pi*k/N))*delta_T(w - 2*pi*k/N), with the k = 0 line weight (2*pi/N)*L |
| square wave of period 2*N: +1 for 0 <= n mod 2*N < N, -1 for N <= n mod 2*N < 2*N | (2*pi/(2*N))*sum_(k=0..2*N-1, k odd) (4/(1 - e**(-i*pi*k/N)))*delta_T(w - pi*k/N) (DFS coefficient 4/(1 - e**(-i*pi*k/N)) for odd k, 0 for even k; verified for N = 4) |
| sum_(k>=0) a**(k*N)*delta[n - k*N] (decaying impulses on multiples of N) | 1/(1 - a**N*e**(-i*N*w)) (\|a\| < 1) |
| **Sampled continuous signals and aliasing** | |
| sin(w_c*n)/(pi*n) with w_c > pi (oversampled sinc, w_c not a multiple of pi) | the staircase function number of integers k with \|w - 2*pi*k\| < w_c (the ideal-lowpass rectangles of width 2*w_c repeated every 2*pi overlap and add) |
| x[n] = f(n*T) for a continuous f with Fourier transform F(Omega) | (1/T)*sum_k F((w - 2*pi*k)/T) (Poisson summation, T the sampling interval) |


==================== DISCRETE FOURIER SERIES AND THE DFS - DFT - DTFT RELATIONS ====================

Discrete Fourier series (DFS) of periodic sequences:

DFS definition: for an N-periodic sequence x_p[n] = x_p[n + N], X_p[k] = sum_(n=0..N-1) x_p[n]*e**(-2*pi*i*k*n/N), k integer; X_p[k] is itself N-periodic in k
DFS synthesis: x_p[n] = (1/N) * sum_(k=0..N-1) X_p[k]*e**(2*pi*i*k*n/N); the sum may run over any N consecutive integers k
DFS coefficients as Fourier series coefficients: x_p[n] = sum_(k=0..N-1) c_k*e**(2*pi*i*k*n/N) with c_k = X_p[k]/N (unit-height convention)
DFS equals DFT of one period: X_p[k] = DFT_N{x_0}[k] for x_0[n] = x_p[n] on 0 <= n < N; the DFS is the DFT regarded as periodic in both domains
DTFT of a periodic sequence: X(w) = (2*pi/N) * sum_k X_p[k]*delta(w - 2*pi*k/N) = (2*pi/N) * sum_(k=0..N-1) X_p[k]*delta_T(w - 2*pi*k/N)
DFS coefficients as DTFT samples of one period: X_p[k] = X_0(2*pi*k/N) with X_0 the DTFT of the single-period sequence x_0 (any window of exactly one period)
Linearity of the DFS: a*x_p + b*y_p -> a*X_p + b*Y_p for sequences of the same period N (use the common period lcm(N_x, N_y) otherwise)
Period of a sum: a sum of periodic sequences with periods N1 and N2 has period lcm(N1, N2) (e.g. cos(2*pi*n/6) + cos(2*pi*n/10) has period 30)
Period of a sinusoid: cos(w0*n + phi) is periodic iff w0/(2*pi) is rational p/q in lowest terms, with fundamental period q; for irrational w0/(2*pi) it is aperiodic yet almost periodic
Shift property of the DFS: x_p[n - m] -> e**(-2*pi*i*k*m/N)*X_p[k], integer m
Modulation property of the DFS: e**(2*pi*i*l*n/N)*x_p[n] -> X_p[k - l]
Duality of the DFS: if x_p[n] -> X_p[k] then X_p[n] -> N*x_p[-k] (hence DFS pairs come in dual couples)
Periodic convolution: (x_p ~* y_p)[n] = sum_(m=0..N-1) x_p[m]*y_p[n - m] -> X_p[k]*Y_p[k]
Product of periodic sequences: x_p[n]*y_p[n] -> (1/N) * sum_(l=0..N-1) X_p[l]*Y_p[k - l] (periodic convolution of the spectra divided by N)
Parseval for the DFS (average power): (1/N) * sum_(n=0..N-1) \|x_p[n]\|**2 = (1/N**2) * sum_(k=0..N-1) \|X_p[k]\|**2 = sum_k \|c_k\|**2 (power of a periodic signal)
Real periodic sequences: X_p[N - k] = conj(X_p[k]); X_p[0] real, and X_p[N/2] real for even N; N real numbers are represented by floor(N/2) + 1 independent complex values
Period multiplication: regarding an N-periodic x_p as L*N-periodic gives X_(L*N)[k] = L*X_p[k/L] if L divides k and 0 otherwise (lines stay put, relative weights are unchanged in the unit-height c_k convention)
Decimation of a periodic sequence: for M dividing N, y_p[n] = x_p[M*n] has period N/M and Y_p[k] = (1/M) * sum_(m=0..M-1) X_p[k + m*N/M] (aliasing of M lines)
Zero-stuffing a periodic sequence: y_p[n] = x_p[n/L] if L divides n, else 0, has period L*N and Y_p[k] = X_p[k mod N] (the spectrum repeats L times)
Time-reversal in the DFS: x_p[-n] -> X_p[-k] = X_p[N - k]; conjugation x_p*[n] -> X_p*[-k]
Differencing a periodic sequence: x_p[n] - x_p[n - 1] -> (1 - e**(-2*pi*i*k/N))*X_p[k], which annihilates the DC line; the inverse needs X_p[0] = 0 (zero-mean sequences only)
DFS of a periodic impulse train: x_p[n] = sum_k delta[n - k*N] has X_p[k] = 1 for all k (flat spectrum, N lines of equal weight 2*pi/N in the DTFT)
DFS of a complex exponential on the grid: x_p[n] = e**(2*pi*i*l*n/N) has X_p[k] = N*delta_N[k - l] (N times the periodic Kronecker delta); off-grid frequencies leak (Dirichlet kernel samples)
DFS of the periodic rectangular wave (L ones per period N): X_p[k] = e**(-i*pi*k*(L - 1)/N)*sin(pi*k*L/N)/sin(pi*k/N) for k not divisible by N, X_p[0] = L; \|X_p[k]\| has nulls at k = j*N/L
DFS of an alternating pattern: x_p[n] = (-1)**n (N even) has X_p[k] = N*delta_N[k - N/2]
Resolution of the identity on the DFS: (1/N) * sum_(k=0..N-1) e**(2*pi*i*k*(n - m)/N) = delta_N[n - m] (periodic Kronecker delta), the orthogonality of the N DFS basis vectors

DFT and DTFT: sampling, aliasing and interpolation:

DFT samples the DTFT: for x supported on 0 <= n <= N - 1, DFT_N{x}[k] = X(2*pi*k/N), k = 0..N-1 (exact); zero padding to length K > N samples X at 2*pi*k/K
Time aliasing when frequency sampling is too coarse: for arbitrary x in l**1 the N-point IDFT of the samples X(2*pi*k/N) equals the periodic summation sum_m x[n + m*N], n = 0..N-1
Inversion of sampled spectrum (aliasing error bound): if \|x[n]\| <= C*r**\|n\| for some 0 < r < 1 then for \|n\| < N the error of (1/N)*sum_k X(2*pi*k/N)*e**(2*pi*i*k*n/N) as an estimate of x[n] is at most 2*C*r**(N - \|n\|)/(1 - r**N)
Frequency sampling theorem (dual of time sampling): a sequence supported on an interval of length N is exactly determined by X at N equally spaced points; sampling X at fewer points aliases the sequence in time
Dirichlet interpolation of the DTFT from DFT samples: for x supported on 0..N - 1, X(w) = sum_(k=0..N-1) X[k]*(1/N)*e**(-i*(w - 2*pi*k/N)*(N - 1)/2)*sin(N*(w - 2*pi*k/N)/2)/sin((w - 2*pi*k/N)/2), X[k] the N-point DFT (exact)
Barycentric form of the DTFT interpolation: X(w) = ((1 - e**(-i*N*w))/N) * sum_(k=0..N-1) X[k]/(1 - e**(-i*(w - 2*pi*k/N))) for w not on the grid (exact for length-N support); O(N) per evaluation point
Spectral leakage of a tone in a record: x[n] = e**(i*w0*n) on 0 <= n < N has X(w) = e**(-i*(w - w0)*(N - 1)/2)*sin(N*(w - w0)/2)/sin((w - w0)/2), main lobe null-to-null width 4*pi/N, first sidelobe -13.26 dB
On-bin and off-bin tone: if w0 = 2*pi*k0/N the N-point DFT is N*delta[k - k0] (no leakage); for w0 = 2*pi*(k0 + d)/N the bin magnitudes are \|sin(pi*d)/sin(pi*(d - j)/N)\| at k = k0 + j, with ratio to the on-bin value tending to \|sin(pi*d)/(pi*d)\| as N -> inf
Scalloping at half-bin offset: d = 1/2 gives peak magnitude N*(2/pi) (approximately for large N), a loss of 20*log10(pi/2) = 3.922 dB relative to an on-bin tone
Frequency-domain periodic interpolation (time-domain trigonometric interpolation): for odd N = 2*M + 1 the trigonometric polynomial through the samples x[n] is p(t) = sum_n x[n]*sin(pi*(t - n))/(N*sin(pi*(t - n)/N)) (periodic sinc), p(m) = x[m] for integers m
Even-length trigonometric interpolation: for even N the polynomial through x[n] with the Nyquist bin split is p(t) = sum_n x[n]*sin(pi*(t - n))/(N*tan(pi*(t - n)/N)); p(m) = x[m] and the Nyquist term cos(pi*t) carries X[N/2]/N
Zero-padding the spectrum interpolates in time: inserting K - N zeros in the middle of an N-point DFT (splitting the Nyquist bin for even N) and taking the K-point IDFT (scaled by K/N) gives the bandlimited trigonometric interpolation of x on a K-point grid
Fourier-series coefficients from samples (discrete Poisson summation): for an N-periodic-in-t sampling of f with Fourier coefficients c_k, X[k]/N = sum_(m=-inf..inf) c_(k + m*N) (aliasing of coefficients); X[k]/N = c_k exactly iff c_j = 0 for \|j\| >= N/2 (bandlimited to fewer than N/2 harmonics)
Trapezoidal rule as a DFT: for smooth periodic f the N-point average (1/N)*sum f(2*pi*n/N) equals c_0 up to sum_(m != 0) c_(m*N), geometrically accurate (exponentially small for analytic f)
Z-transform on roots of unity: X[k] = X(z) at z = e**(2*pi*i*k/N) for the DFT of a finite-support sequence; the N DFT values are samples of the Z-transform on the unit circle at equispaced angles
Matrix form of DTFT sampling: with F_N[k, n] = e**(-2*pi*i*k*n/N), X = F_N x for x of length N; the sampled DTFT at K points of a length-N sequence is the K x N Vandermonde-type matrix (K >= N full column rank)
DTFT of a finite record from the DFT of a longer padded record: no new information arises; the interpolation is exact only because the support is known to be within the record
Time-domain aliasing in circular convolution: the N-point IDFT of X(2*pi*k/N)*H(2*pi*k/N) equals the circular convolution, a periodic summation of the linear convolution, correct on 0..N-1 iff the linear convolution has length at most N (length L1 + L2 - 1 <= N)
Overlap-add and overlap-save block lengths: with filter length M and FFT length N, blocks of L = N - M + 1 input samples give alias-free linear convolution (detailed algorithms in the FFT catalog)


==================== PARSEVAL, ENERGY, POWER, NORMS AND THE Z-TRANSFORM ON THE UNIT CIRCLE ====================

Energy, power and norm relations:

Energy spectral density: for x in l**2, S_xx(w) = \|X(w)\|**2 with (1/(2*pi)) integral S_xx dw = sum \|x[n]\|**2 and S_xx(w) = sum_m r_xx[m]*e**(-i*w*m); the energy in a band is (1/(2*pi)) integral_band S_xx dw
Power of a sequence with infinite energy: P = lim_(N->inf) (1/(2*N + 1)) * sum_(n=-N..N) \|x[n]\|**2; for x[n] = sum_k A_k*e**(i*w_k*n) with distinct w_k mod 2*pi, P = sum_k \|A_k\|**2
Deterministic power spectrum: for a bounded x with convergent time-averaged autocorrelation r[m] = lim (1/(2*N + 1)) sum x[n + m]*conj(x[n]), the power spectral measure is the Herglotz measure of r with r[m] = (1/(2*pi)) integral e**(i*w*m) dmu(w)
Parseval for finite DFT-sampling: for x supported in 0..N - 1 and any K >= N, (1/K) * sum_(k=0..K-1) \|X(2*pi*k/K)\|**2 = sum_n \|x[n]\|**2 (exact; K < N breaks it through time aliasing)
Sobolev norms on sequences: sum_n (1 + n**2)**s*\|x[n]\|**2 is the H**s(T) norm squared of X; for integer s it equals sum_(j=0..s) C(s, j)*(1/(2*pi)) integral \|X**(j)(w)\|**2 dw (s = 1: \|\|X\|\|_2**2 + \|\|X'\|\|_2**2)
Young's inequality for sequences: \|\|x * y\|\|_r <= \|\|x\|\|_p*\|\|y\|\|_q for 1 <= p, q, r <= inf with 1/p + 1/q = 1 + 1/r; special cases \|\|x * y\|\|_2 <= \|\|x\|\|_1*\|\|y\|\|_2 and \|\|x * y\|\|_inf <= \|\|x\|\|_2*\|\|y\|\|_2
Operator norm of an LTI filter on l2: sup over unit-energy inputs of \|\|h * x\|\|_2 equals \|\|H\|\|_inf = max_w \|H(w)\|, approached by long tones; always \|\|H\|\|_inf <= \|\|h\|\|_1, with equality iff for some w0 all h[n]*e**(-i*w0*n) have a common argument (e.g. h >= 0 with w0 = 0)
H2 norm of a filter: \|\|H\|\|_2**2 = (1/(2*pi)) integral \|H(w)\|**2 dw = sum \|h[n]\|**2 is the output variance gain for unit-variance white noise input; \|\|H\|\|_2 <= \|\|H\|\|_inf <= \|\|h\|\|_1
Noise gain of an FIR filter: sum_n h[n]**2 (white noise variance gain); for an N-point moving average it equals 1/N, for the 1-pole IIR h[n] = a**n u[n] it equals 1/(1 - a**2)
Equivalent noise bandwidth of a filter: ENBW = (1/(2*pi)) integral \|H(w)\|**2 dw / \|H(0)\|**2 = sum_n \|h[n]\|**2 / \|sum_n h[n]\|**2 in cycles per sample (the two-sided width of the ideal rectangular filter with equal DC gain and equal white-noise power)
Jensen's formula on the unit circle: for a polynomial P(z) = sum_(n=0..N) p_n*z**n with p_0 != 0 and zeros z_k, (1/(2*pi)) integral log\|P(e**(i*w))\| dw = log\|p_0\| + sum_(\|z_k\| < 1) log(1/\|z_k\|) = log\|p_N\| + sum_(\|z_k\| > 1) log\|z_k\|
Mean log-magnitude of a minimum-phase filter: for H(z) = B(z)/A(z) with b_0 = 1 = a_0 and all zeros and poles inside the unit circle, (1/(2*pi)) integral log\|H(e**(i*w))\| dw = 0 (so the geometric mean of the magnitude response is 1, h[0] = 1)
Kolmogorov-Szego formula: for a stationary sequence with r[m] = (1/(2*pi)) integral S(w)*e**(i*w*m) dw the one-step prediction error variance is sigma_e**2 = exp((1/(2*pi)) integral log S(w) dw); it is zero (perfectly predictable) iff integral log S = -inf; checks: white noise S = sigma**2 gives sigma**2, AR(1) gives the driving variance
Poisson kernel energy relation: sum_n r**(2*\|n\|) = (1 + r**2)/(1 - r**2) = (1/(2*pi)) integral P_r(w)**2 dw for 0 <= r < 1
Autocorrelation positive definiteness: every Toeplitz matrix T_N = [r_xx[j - k]] built from r[m] = (1/(2*pi)) integral S*e**(i*w*m) dw is positive semi-definite and all its eigenvalues lie in [min S, max S]; Szego: the eigenvalues are asymptotically distributed like S(2*pi*j/N)
Szego limit theorem: (1/N)*log det T_N -> (1/(2*pi)) integral log S(w) dw as N -> inf for a spectral density S with integrable log and (for the rate) smoothness conditions; and (1/N)*trace f(T_N) -> (1/(2*pi)) integral f(S(w)) dw for continuous f

Z-transform on the unit circle and rational spectra:

DTFT as unit-circle trace: X(w) = X(z) at z = e**(i*w), provided the region of convergence of the Z-transform contains \|z\| = 1; otherwise the DTFT may exist only as a distribution or not at all
Rational DTFT existence: Rational DTFT exists as an ordinary function iff there are no poles on the unit circle (for stable l**1 sequences); poles at e**(i*theta) on the circle correspond to marginally stable sequences and delta lines
Geometric magnitude: for H(z) = b_0*prod(1 - z_k*z**(-1))/prod(1 - p_k*z**(-1)), \|H(e**(i*w))\| = \|b_0\|*prod \|e**(i*w) - z_k\| / prod \|e**(i*w) - p_k\| exactly (distances from the point e**(i*w) to the zeros over distances to the poles)
Geometric phase: arg H(e**(i*w)) = arg b_0 + sum_k arg(e**(i*w) - z_k) - sum_k arg(e**(i*w) - p_k) + w*(P - Z), with Z zeros and P poles (finite, in the factorised form above), because 1 - c*e**(-i*w) = e**(-i*w)*(e**(i*w) - c)
Single-pole bandwidth: for the one-pole filter H(w) = 1/(1 - r*e**(i*theta)*e**(-i*w)) (0 < r < 1), the half-power (3 dB) points are at w = theta +- arccos((4*r - 1 - r**2)/(2*r)); for r -> 1- the full 3 dB bandwidth tends to 2*(1 - r) rad/sample, and the peak magnitude is 1/(1 - r) at w = theta
Group delay of a pole or zero: for the factor (1 - c*e**(-i*w)) with c = rho*e**(i*alpha), tau_g(w) = (rho**2 - rho*cos(w - alpha))/(1 - 2*rho*cos(w - alpha) + rho**2) (zero), negative of this for a pole; the delay of a pole at rho = r < 1 is positive and peaks at w = alpha with value r/(1 - r)
Minimum-phase systems: a causal stable rational H with all zeros inside the unit circle; among all causal systems with the same \|H(w)\| it has the smallest group delay and the greatest energy concentration near n = 0 (sum_(n<=m) \|h_min[n]\|**2 >= sum_(n<=m) \|h[n]\|**2 for every m)
Minimum-phase/all-pass factorisation: H(z) = H_min(z)*H_ap(z) where H_ap(z) = prod over the zeros z_k outside the unit circle of (z**(-1) - conj(z_k))/(1 - z_k*z**(-1)) up to scaling, so that \|H\| = \|H_min\| on the circle and the excess phase belongs to H_ap
Reflection of a zero: \|e**(i*w) - 1/conj(z_k)\| = \|e**(i*w) - z_k\|/\|z_k\| for all w, so moving a zero from z_k to 1/conj(z_k) changes the magnitude response only by the constant factor 1/\|z_k\| and changes the phase (minimum-phase versus maximum-phase)
Maximum-phase and mixed-phase: all zeros outside the circle gives maximum phase (largest group delay for the given magnitude); a generic FIR is mixed-phase and has 2**(number of zero pairs) distinct sequences with the same magnitude response (reflect any subset of zeros)
Linear phase and zeros: a real FIR with symmetric or antisymmetric coefficients satisfies z**M*P(1/z) = +-P(z), so its zeros come in reciprocal-conjugate quadruples (z_k, 1/z_k, conj z_k, 1/conj z_k), real reciprocal pairs, unit-circle conjugate pairs, and possibly single zeros at z = 1 or z = -1
Cepstrum definitions: complex cepstrum c[n] = (1/(2*pi)) integral log X(w)*e**(i*w*n) dw with log X(w) = log\|X(w)\| + i*arg X(w) (unwrapped, continuous, odd phase; requires no net linear phase and no zeros on the circle); real cepstrum chat[n] = (1/(2*pi)) integral log\|X(w)\|*e**(i*w*n) dw
Cepstrum-minimum-phase relation: for a minimum-phase sequence c[n] = 0 for n < 0; the even part of c is chat, so c[n] = 2*chat[n] for n > 0, c[0] = chat[0] and c[n] = 0 for n < 0; conversely H_min(w) = exp(sum_(n>=0) c[n]*e**(-i*w*n)) is the unique minimum-phase sequence of a given magnitude (folded-cepstrum spectral factorisation)
Cepstrum of a simple pole and zero: for X(z) = 1 - a*z**(-1) with \|a\| < 1, c[n] = -a**n/n for n >= 1 and c[0] = 0; for X(z) = 1/(1 - a*z**(-1)), c[n] = a**n/n for n >= 1
Log-magnitude and phase of a minimum-phase system form a Hilbert pair on the circle: arg H_min(w) = -(1/(2*pi)) pv integral(-pi..pi) log\|H_min(theta)\|*cot((w - theta)/2) dtheta, the causality of the real cepstrum c[n] expressed in frequency
Spectral factorisation theorem (Fejer-Riesz/Wiener-Hopf): a non-negative spectrum S(w) with integrable log can be written S = \|H(e**(i*w))\|**2 with H(z) analytic in the unit disc (outer function), unique up to a unit-modulus constant; for rational S the factor is the minimum-phase rational function
Rational spectral factorisation: S(w) = sigma**2*\|B(e**(i*w))\|**2/\|A(e**(i*w))\|**2 with A, B monic polynomials with roots in \|z\| < 1 corresponds to the ARMA(p, q) process; every ARMA spectrum has such a minimum-phase factorisation with sigma**2 the innovations variance
Wold decomposition: a wide-sense stationary sequence is the sum of an uncorrelated purely nondeterministic part with spectral density S_ac = \|H\|**2 (H outer, innovations form) and a deterministic part; it is purely nondeterministic iff its spectral measure is absolutely continuous with integral log S > -inf
Paley-Wiener criterion: a magnitude \|H\| in L**2 is the magnitude of a causal l**2 impulse response iff integral log\|H(w)\| dw > -inf (non-causal systems with a band-stop of positive measure cannot have a causal realisation with an exact zero gain on that band)
Causality and the Kramers-Kronig relations: for a real causal h in l**1, Im H(w) = -(1/(2*pi)) pv integral(-pi..pi) Re H(theta)*cot((w - theta)/2) dtheta exactly (from h[n] = sgn[n]*h_e[n] for n != 0 and the pair sgn <-> -i*cot(w/2))
Stability on the circle: a causal rational H(z) is bounded-input bounded-output stable iff all poles satisfy \|p\| < 1, equivalently h in l**1; if poles lie on the circle the DTFT has lines and the system is only marginally stable
Relation to the Laplace transform and sampling: for h[n] = h_c(n*T) sampled from a continuous causal impulse response the unit circle z = e**(i*w) maps from the imaginary axis s = i*Omega via w = Omega*T with aliasing H(w) = sum_k H_c(i*(w + 2*pi*k)/T) (impulse invariance, see sampling chapters)
Z-transform and DTFT of a delayed rational: z**(-d)*B(z)/A(z) has the same magnitude as B/A and phase reduced by w*d; the group delay increases by exactly d samples


==================== SAMPLING THEOREM FOR DISCRETE-TIME SIGNALS: ALIASING, RECONSTRUCTION, BANDPASS AND COMPLEX SAMPLING ====================

Aliasing formula and ideal reconstruction (sampling interval T, F_s = 1/T, X_c(i*Omega) = integral x_c(t)*e**(-i*Omega*t) dt):

Aliasing formula (radians per sample): for x[n] = x_c(n*T), X(e**(i*w)) = (1/T) * sum_(k=-inf..inf) X_c(i*(w - 2*pi*k)/T), valid when x_c is continuous with x_c(t) and X_c decaying like (1 + \|t\|)**(-1-eps) (Poisson summation applies)
Aliasing formula (hertz): with X_c(F) = integral x_c(t)*e**(-2*pi*i*F*t) dt and X_T(F) = sum_n x_c(n*T)*e**(-2*pi*i*F*n*T), X_T(F) = F_s * sum_k X_c(F - k*F_s); the baseband copy has gain F_s = 1/T and is undistorted for \|F\| < F_s/2 if X_c vanishes outside (-F_s/2, F_s/2)
Gaussian check of the aliasing formula: for x_c(t) = exp(-t**2/(2*sigma**2)), X_c(i*Omega) = sigma*sqrt(2*pi)*exp(-sigma**2*Omega**2/2) and X(e**(i*w)) = (sigma*sqrt(2*pi)/T)*sum_k exp(-sigma**2*(w - 2*pi*k)**2/(2*T**2)) (verified against the direct sum)
Shannon-Whittaker-Kotelnikov sampling theorem: if x_c in L**2(R) is bandlimited, X_c(i*Omega) = 0 for \|Omega\| >= pi/T, then x_c(t) = sum_n x_c(n*T)*sinc((t - n*T)/T) with sinc(u) = sin(pi*u)/(pi*u), converging in L**2 and uniformly on R (the sampling series is the orthonormal-basis expansion in the Paley-Wiener space PW_(pi/T))
Orthogonality of shifted sincs: integral sinc(t - m)*sinc(t - n) dt = delta[m - n]; the family {sinc(t - n)} is an orthonormal basis of the Paley-Wiener space of L**2 functions bandlimited to (-pi, pi)
Ideal D/C converter: x_r(t) = sum_n x[n]*sinc((t - n*T)/T) has spectrum X_r(i*Omega) = T*X(e**(i*Omega*T)) for \|Omega\| < pi/T and 0 otherwise; the interpolation filter is H_r(i*Omega) = T*rect(Omega*T/(2*pi)), h_r(t) = sinc(t/T)
Strict inequality at the band edge: the theorem needs X_c with no mass at \|Omega\| = pi/T; x_c(t) = sin(pi*t/T) has samples sin(pi*n) = 0 for all n and is not recovered (a spectral line at the Nyquist frequency is lost); cos(pi*t/T) has samples (-1)**n and is recovered only with phase and amplitude ambiguity
Nyquist rate and Nyquist frequency: a real signal with highest frequency B hertz has Nyquist rate 2*B samples per second; the Nyquist frequency is F_s/2 (digital frequency w = pi); signals strictly below it are uniquely determined by their samples
Aliased frequency of a tone: a tone at F is seen at F_a = F - m*F_s with m = round(F/F_s), \|F_a\| <= F_s/2; digital frequency w_a = w - 2*pi*round(w/(2*pi)); example 7 kHz sampled at 10 kHz appears at -3 kHz, i.e. as a 3 kHz tone with conjugated phase
Phase behaviour of an aliased tone: cos(w*n + phi) with w = 2*pi - w' (0 < w' < pi) equals cos(w'*n - phi) (phase reversed), and sin(w*n + phi) = -sin(w'*n - phi) (the sine changes sign); frequencies in (pi, 2*pi) are mirror images of frequencies in (0, pi)
Folding diagram: apparent frequency = triangle wave of the true frequency with period F_s and peak F_s/2: F_a = \|F - F_s*round(F/F_s)\|; the zones [m*F_s/2, (m + 1)*F_s/2] map alternately to normal (m even) and inverted (m odd) orientation
Alias-free band condition: samples determine a real signal whose spectrum lies in a set S symmetric about 0 iff the translates S + k*F_s (k != 0) are disjoint from S, up to sets of measure zero (uniform sampling theorem in set form)
Anti-aliasing filter requirement: for passband edge F_p and stopband edge F_st, alias into the passband below the stopband attenuation iff F_st <= F_s - F_p; the transition band may therefore be as wide as F_s - 2*F_p, and oversampling relaxes the analogue filter order
Oversampling ratio: OSR = F_s/(2*B) for a signal of bandwidth B; decimating by OSR after digital lowpass trades speed for resolution; for white quantisation noise the in-band noise power falls by 10*log10(OSR) dB (3.01 dB per doubling) without noise shaping
Sampling jitter and clock error: a sinusoid at F sampled with rms timing jitter sigma_t has SNR at most -20*log10(2*pi*F*sigma_t) dB; a sampling-rate offset of delta ppm moves a tone at F by F*delta*1e-6 hertz (rate scaling)
Zero-order-hold reconstruction: H_ZOH(i*Omega) = T*sinc(Omega*T/(2*pi))*e**(-i*Omega*T/2) (sinc droop of 2/pi at Nyquist, i.e. 3.92 dB, and half-sample delay); the images at k*F_s +- F remain attenuated by sinc only
Inverse-sinc droop compensation: a 3-tap symmetric FIR [-a, 1 + 2*a, -a] has response 1 + 2*a - 2*a*cos(w); a = (pi/2 - 1)/4 = 0.1427 gives gain pi/2 at w = pi and cancels the ZOH sinc droop there (approximately in band, error grows at mid frequencies)
Reconstruction with faster-decaying kernels for oversampled signals: if x_c is bandlimited to \|Omega\| <= Omega_b < pi/T, any h with H(i*Omega) = T on \|Omega\| <= Omega_b and H = 0 for \|Omega\| >= 2*pi/T - Omega_b gives x_c(t) = sum x[n]*h(t - n*T); the raised-cosine kernel decays like 1/t**3 instead of the sinc's 1/t (faster truncation convergence)
Sinc truncation and non-absolute summability: sinc is not in l**1(Z), so the sampling series for a merely bounded bandlimited function need not converge absolutely (it converges for L**2 or for decaying samples); truncation to \|n\| <= N has error O(1/N) in the worst case for slowly decaying samples
Trigonometric polynomials: a real trigonometric polynomial of degree K (frequencies up to K cycles per period) is determined by 2*K + 1 equispaced samples; the interpolation kernel is the Dirichlet kernel sin(pi*(2*K + 1)*t/N)/((2*K + 1)*sin(pi*t/N)) (discrete-time sampling in a period)

Discrete-time sampling (downsampling of bandlimited sequences):

Discrete-time sampling theorem: a sequence x[n] with X(w) = 0 for pi/M <= \|w\| <= pi is exactly recoverable from y[m] = x[M*m] by x[n] = sum_m y[m]*sinc((n - M*m)/M), the ideal interpolation filter h[n] = sinc(n/M) with gain M
Alias-free downsampling condition: y[n] = x[M*n] has Y(w) = (1/M) * X(w/M) on (-pi, pi) iff X(w) = 0 on pi/M <= \|w\| <= pi; otherwise the M spectral images fold on top of each other
Lossless downsampling set condition: M-fold downsampling of a sequence with spectral support S is invertible iff the translates S + 2*pi*k/M (k = 1..M - 1) are pairwise disjoint from S (mod 2*pi), a discrete analogue of the set form of the sampling theorem
Integer-band decimation (critical bandpass decimation): a real sequence with spectrum in [k*pi/M, (k + 1)*pi/M] and the mirror band, k = 0..M - 1, downsampled by M has an alias-free spectrum on (-pi, pi), inverted if k is odd (verified by direct computation)
Bandpass sequence decimation condition: a real sequence with positive-frequency band [w1, w2] of width W = w2 - w1 can be downsampled by M without aliasing iff there is an integer k with k*pi/M <= w1 and w2 <= (k + 1)*pi/M; the largest such M is at most floor(pi/W), reached when the band sits on an integer position
Spectral centre after bandpass sampling: for a real signal band centred at F_c in the zone m = floor(2*F_c/F_s), the digital centre frequency is w_c = 2*pi*(F_c mod F_s)/F_s folded into [0, pi]; the spectrum is inverted iff m is odd
Ideal discrete fractional delay by sampling theorem: for x bandlimited to \|w\| < pi, x_d[n] = x(n - d) = sum_m x[m]*sinc(n - d - m) has DTFT e**(-i*w*d)*X(w) on (-pi, pi); the ideal filter is non-causal and decays as 1/n (windowed designs in the fallback part)

Bandpass and multiband sampling (real signals, F_L <= \|F\| <= F_H, B = F_H - F_L):

Real bandpass sampling condition: the sampled spectrum is alias-free iff there is an integer n with 1 <= n <= floor(F_H/B) and 2*F_H/n <= F_s <= 2*F_L/(n - 1) (for n = 1 the upper limit is infinite)
Minimum bandpass sampling rate: F_s,min = 2*F_H/floor(F_H/B) >= 2*B; equals 2*B exactly when F_H/B is an integer (integer-band positioning), and tends to 2*B from above as F_H/B -> inf
Allowed zones example (F_L = 10, F_H = 12 in any unit, B = 2): n = 1: F_s >= 24; n = 2: 12 <= F_s <= 20; n = 3: 8 <= F_s <= 10; n = 4: 6 <= F_s <= 6.667; n = 5: 4.8 <= F_s <= 5; n = 6: F_s = 4 (zone ranges verified by brute-force overlap tests of the translated bands)
Forbidden gaps of bandpass sampling: between consecutive allowed zones n and n - 1 the interval (2*F_L/(n - 1), 2*F_H/(n - 1)) is forbidden; the forbidden widths shrink as n grows and the usable ranges shrink to single points near the minimum rate
Guard bands in bandpass sampling: with guard fraction g (band widened to B*(1 + g) on each side) the same conditions apply to the widened band; practical rates are chosen at the centre of an allowed zone to tolerate clock drift and filter roll-off
Complex (I/Q) baseband sampling: an analytic or complex-baseband signal of bandwidth B is determined by complex samples at rate F_s >= B (two real samples per complex sample, 2*B real samples per second), independent of band position after mixing to baseband
Hilbert-based reduction: the analytic signal x_a(t) = x(t) + i*H{x}(t) has spectrum only on F >= 0 and can be sampled at F_s >= B_a (complex), where B_a is the occupied positive-frequency band, giving the same information rate 2*B_a as real bandpass sampling at the optimum
Kohlenberg second-order (periodically nonuniform) sampling: two interleaved uniform streams at rate B each (average rate 2*B) with relative offset delta reconstruct a real bandpass signal of width B at any carrier position, except at a discrete set of degenerate offsets where the interpolation functions are singular
Landau necessary density: for stable sampling of signals whose spectrum is a set S of two-sided Lebesgue measure mu(S) (hertz), the average sampling density (samples per second) must be at least mu(S); for a real bandpass signal mu = 2*B, for a multiband signal the total of all (positive and negative) bands
Blind multiband sampling (Mishali-Eldar): for N band pairs each of width at most B, the Landau rate is 2*N*B when the carriers are known and 4*N*B when they are unknown (twice Landau is necessary and sufficient for blind recovery); multicoset and modulated-wideband-converter schemes with sparse recovery achieve it
Undersampling and demodulation by aliasing: sampling at F_s intentionally aliases a band at F_c to F_c mod F_s; the aperture bandwidth and jitter of the track-and-hold must support the highest RF frequency, not only F_s/2
Noise folding: the sampled noise sequence has power spectral density S_x(w) = (1/T) * sum_k S_c((w - 2*pi*k)/T) (aliased sum of the continuous density), so the variance of the samples equals the variance of the continuous process and out-of-band noise adds into the baseband in every zone that the anti-alias filter passes


==================== DECIMATION AND INTERPOLATION: SPECTRA, POLYPHASE, NOBLE IDENTITIES AND MULTISTAGE DESIGN ====================

Down-sampling and up-sampling spectra and operator algebra:

Decimator spectrum: y[m] = x[M*m] -> Y(w) = (1/M) * sum_(k=0..M-1) X((w - 2*pi*k)/M), 2*pi-periodic; the M terms are stretched copies shifted by 2*pi*k/M and they overlap unless X vanishes on pi/M <= \|w\| <= pi
Expander spectrum: y[n] = x[n/L] for L dividing n, 0 otherwise -> Y(w) = X(L*w); the spectrum is compressed by L and L - 1 images appear at w = 2*pi*k/L +- (baseband)
Decimate-after-expand identity: (down M)(up M) = identity for every M (decimating the zero-stuffed sequence recovers it); (up M)(down M) is the multiplication of x[n] by the periodic comb 1[M divides n], not the identity
Commutation of rate changers: (down M)(up L) = (up L)(down M) iff gcd(L, M) = 1 (verified for (L, M) = (3, 2), (2, 3), (4, 3); fails for L = M = 2)
Time-variance of rate changers: the decimator and the expander are linear but periodically time-varying (period M or L); shifting the input by one sample does not shift the output by an integer number of output samples unless the shift is a multiple of M
Decimation by M of white noise: S_y(w) = (1/M) * sum_(k=0..M-1) S_x((w - 2*pi*k)/M); for white input variance is preserved (sigma_y**2 = sigma_x**2) and the output is white
Expansion of a stationary sequence: the zero-stuffed sequence is cyclostationary of period L with variance sigma_x**2/L per sample, not wide-sense stationary
Ideal decimation filter: H(w) = 1 for \|w\| < pi/M and 0 elsewhere (unit gain), h[n] = sin(pi*n/M)/(pi*n); the combination (down M) after this filter is the alias-free decimator for any input
Ideal interpolation filter: H(w) = L for \|w\| < pi/L and 0 elsewhere (gain L restores the amplitude after zero-stuffing), h[n] = sin(pi*n/L)/(pi*n/L) = sinc(n/L)
Hold interpolator (zero-order hold) by L: h[n] = 1 for 0 <= n < L, H(w) = e**(-i*w*(L - 1)/2)*sin(L*w/2)/sin(w/2); zeros at w = 2*pi*k/L (k not a multiple of L) but the image bands are attenuated only by the Dirichlet sidelobes, peak -13.26 dB relative to DC for large L
Linear interpolator by L: h[n] = 1 - \|n\|/L for \|n\| < L (DC gain L, the interpolation gain), H(w) = (1/L)*(sin(L*w/2)/sin(w/2))**2 (zero phase); first-image sidelobe about -26.5 dB (twice the hold in dB); relative droop at w = pi/L is 1/(L*sin(pi/(2*L)))**2, tending to (2/pi)**2 = -7.8 dB for large L (verified for L = 4)
Image rejection of an interpolator: the images of a baseband signal bandlimited to w_b are centred at 2*pi*k/L and occupy 2*pi*k/L +- w_b; the interpolation filter must provide stopband attenuation A_s on 2*pi/L - w_b <= \|w\| <= pi, with transition width 2*pi/L - 2*w_b
Image-rejection by hold-order: a hold or linear interpolator of order r (convolution of r + 1 rectangular pulses of length L) has response proportional to sinc**(r + 1) with peak first-image sidelobe (r + 1)*13.26 dB for large L and zeros of multiplicity r + 1 at w = 2*pi*k/L, k not a multiple of L
Rational rate conversion L/M: up by L, lowpass filter with cutoff min(pi/L, pi/M) and gain L, down by M; reduce L/M to lowest terms first (44.1 to 48 kHz uses L/M = 160/147; 48 to 44.1 uses 147/160; 44.1 to 96 kHz uses 320/147; 8 to 48 kHz uses 6/1; 48 to 32 kHz uses 2/3)
Output-to-input index map of the polyphase rate converter: output m uses input floor(m*M/L) and filter phase (m*M) mod L, so only L distinct sub-filters are used, cyclically
Order of rate changers in L/M conversion: interpolation before decimation (up L then filter then down M) is required for a lossless result; the filter between them serves both as anti-image and anti-alias

Noble identities and polyphase decompositions:

First noble identity (decimation): a filter H(z**M) followed by (down M) equals (down M) followed by H(z); exact for any rational H and verified numerically for M = 2, 3, 5
Second noble identity (interpolation): (up L) followed by a filter H(z**L) equals the filter H(z) followed by (up L) (verified for L = 2, 3, 5)
Noble identities need integer rate changers and filters in powers of the rate: they do not hold for H(z) in general, nor for fractional rates, nor across filters H(z**M) with a different M than the decimation factor
Type I polyphase decomposition: H(z) = sum_(k=0..M-1) z**(-k)*E_k(z**M) with E_k(z) = sum_n h[M*n + k]*z**(-n); in the DTFT, H(w) = sum_k e**(-i*k*w)*E_k(e**(i*M*w))
Type II polyphase decomposition: H(z) = sum_(k=0..M-1) z**(-(M - 1 - k))*R_k(z**M) with R_k = E_(M-1-k) (the reversed order used by interpolators)
Two-component polyphase form: H(z) = E_0(z**2) + z**(-1)*E_1(z**2) and H(-z) = E_0(z**2) - z**(-1)*E_1(z**2); so (H(z) + H(-z))/2 = E_0(z**2) and the odd part gives E_1
Polyphase decimator: y[m] = sum_(k=0..M-1) (e_k * x_k)[m] with x_k[m] = x[M*m - k]; all M branch filters run at the output rate, so an N-tap FIR needs N/M multiplications per input sample (total N multiplications per output sample)
Polyphase interpolator: y[L*m + p] = (e_p * x)[m] with e_p[n] = h[L*n + p]; each output sample costs N/L multiplications (N per input sample), and the commutator selects the branch p
Polyphase cost of rate conversion L/M: about N/L multiplications per output sample for N-tap h (only the nonzero contributions are evaluated), independent of M; with symmetric h and the symmetry exploited the cost halves
Polyphase DFT-filter-bank implementation: a uniform M-channel DFT bank with prototype h has analysis H_k(z) = H_0(z*W**k), W = e**(-2*pi*i/M), implemented as the polyphase components of h followed by an M-point DFT: cost O(N + M*log M) per M input samples instead of N*M
Half-band polyphase halves: for a half-band filter h[2*n] = delta[n]/2 one polyphase component is a pure delay and constant, E_0(z) = 1/2, so H(z) + H(-z) = 1 and the decimation by 2 needs only half the multiplications of a generic linear-phase filter
IIR half-band by allpass pair: H(z) = (1/2)*(A_0(z**2) + z**(-1)*A_1(z**2)) with allpass A_0, A_1 satisfies \|H(e**(i*w))\|**2 + \|H(e**(i*(w + pi)))\|**2 = 1 exactly (power complementarity), H(1) = 1 and H(-1) = 0 for suitable sections; verified with first-order sections a_0 = 0.12, a_1 = 0.60
Parallel allpass structure cost: in H(z) = (1/2)*(A_0(z**2) + z**(-1)*A_1(z**2)) each first-order allpass section in z**2 needs one multiplier, so an odd-order half-band IIR of order N uses (N - 1)/2 multipliers, run at the output rate when used as a polyphase decimator by 2

Special multirate filters:

Half-band FIR filter: h[2*n] = 0 for n != 0 and h[0] = 1/2, length 4*K - 1 (odd), zero-phase A(w) + A(pi - w) = 1, equal ripple delta_p = delta_s, transition band symmetric about pi/2; about half of the coefficients vanish (verified for a windowed sin(pi*n/2)/(pi*n) of length 21)
L-th band (Nyquist) filter: h[L*n] = delta[n]/L (equivalently sum_(k=0..L-1) H(w - 2*pi*k/L) = 1), the interpolation filter that keeps the original samples unchanged and zero-stuffs images perfectly; the half-band is L = 2 and the raised-cosine pulse is a Nyquist filter
Root-raised-cosine pair: the raised-cosine Nyquist response is the product of two matched root-raised-cosine responses (transmit and receive); a single root-raised-cosine filter is not itself a Nyquist filter
CIC (cascaded integrator-comb) decimator: H(z) = ((1 - z**(-R*D))/(1 - z**(-1)))**N for decimation R, differential delay D (1 or 2), N stages; \|H(w)\| = \|sin(w*R*D/2)/sin(w/2)\|**N, DC gain (R*D)**N, nulls at w = 2*pi*k/(R*D) (k not multiple of R*D)
CIC register growth (Hogenauer): output word length B_in + ceil(N*log2(R*D)) bits; modular (two's complement) arithmetic wraps harmlessly in the integrators if all registers have this width, because the comb stages subtract the wrap
CIC passband droop and alias rejection: with f in cycles per output sample, \|H\|/\|H(0)\| = (sin(pi*f*D)/(R*D*sin(pi*f/R)))**N, so droop (dB) at the passband edge f_p is N*20*log10 of that ratio, and the worst-case alias into the band (from the band edge 1 - f_p of the first alias zone) is the same ratio evaluated at f = 1 - f_p (for R = 8, D = 1, N = 3, f_p = 0.2: droop -1.71 dB, alias attenuation -37.43 dB, verified)
CIC compensation: a short symmetric FIR of the inverse sinc**N shape at the output rate corrects the passband droop (second-order sharpening or inverse-sinc compensators); CIC decimators have no multipliers and are used for large ratios R followed by half-band or FIR stages
Sharpened CIC (Kwentus): replacing H by 3*H**2 - 2*H**3 on a filter whose magnitude is near 1 in band and near 0 out of band improves both passband flatness and stopband attenuation at the price of tripled cost and delay (amplitude-change function)
Interpolated FIR (IFIR): H(z) = G(z**K)*I(z) with a stretched sparse model filter G(z**K) and an image-suppressor I(z); the sparse part needs about 1/K of the coefficients of a direct design for the narrow transition, with roughly overall saving close to 1/K for narrowband lowpass filters

Multistage design rules:

Multistage decimation: M = M_1*M_2*...*M_J with stage i filtering at its input rate F_(i-1); each stage must remove content that would alias into the final signal band [0, f_p], while the transition region between f_p and the next stopband is left to later stages
Stage stopband edge: stage i has passband f_p, transition width F_i - f_s - f_p (Hz) and stopband edge F_i - f_s with F_i = F/(M_1*...*M_i) the output rate of stage i and f_s the final stopband edge; only aliasing into [0, f_s] needs suppression
Ripple allocation: for J stages the passband ripple per stage is delta_p/J (sum of ripples) and the stopband ripple per stage is delta_s (each stage must keep the final stopband level)
Filter-length model: an equiripple lowpass FIR of normalised transition width Df (relative to its sample rate) has length N ~ D_inf(delta_p, delta_s)/Df - f(delta_p, delta_s)*Df + 1 (Kaiser/Herrmann formula, see FIR order estimates); a simple cost model is N ~ D_inf/Df
Two-stage optimum under the cost model: with C(M_1) = D*F/(F - M_1*(f_s + f_p)) + D*F/(M_1*M*(f_s - f_p)) multiplications per input sample (N proportional to 1/transition width), the real-valued optimum is M_1 = F/((f_s + f_p) + sqrt(M*(f_s + f_p)*(f_s - f_p))); round to a divisor of M (brute-force check for F = 1, f_p = 0.0105, f_s = 0.0125, M = 32 gives M_1 = 16.3, so choose 16)
Ordering of decimation factors: under the cost model the largest ratios belong in the early stages (cheap, wide transition bands) and the narrowest transition goes in the last stage, so the optimal factors typically decrease from stage to stage
Savings of multistage design (cost model N proportional to 1/transition width): for F = 1, f_p = 0.0105, f_s = 0.0125, M = 32 a single-stage polyphase decimator costs 15.6*D multiplications per input sample against 2.56*D for the optimal two-stage cascade (M_1 = 16.3), a 6.1-fold saving (arithmetic of the model)
Cascade of half-band decimators: decimation by 2**J with J half-band stages has early (high-rate) stages with wide transitions and hence short filters, later stages with long filters running at low rates, and the zero coefficients halve the multiplications of each linear-phase stage
Storage and cost of a 160/147 converter: a prototype of N taps decomposes into 160 sub-filters of about N/160 taps (N coefficients in total) and costs about N/160 multiplications per output sample
Coefficient interpolation in a polyphase table: a prototype stored at P phases with linear interpolation of the coefficients between neighbouring phases has an interpolation error amplitude proportional to 1/P**2 (doubling P lowers it by 12 dB); the stopband attenuation is set by the prototype


==================== DISCRETE HILBERT TRANSFORMER AND ANALYTIC SIGNAL ====================

Ideal discrete Hilbert transformer:

Frequency response: H_H(w) = -i*sgn(w) for -pi < w < pi (0 at w = 0 and w = pi), the DTFT of h[n] = (1 - (-1)**n)/(pi*n) = 2*sin(pi*n/2)**2/(pi*n) for n != 0 and h[0] = 0 (nonzero only at odd n, h[n] = 2/(pi*n))
Discrete Hilbert transform of a real sequence: x_h = h * x, X_h(w) = -i*sgn(w)*X(w); it is a 90 degree phase shifter with unit magnitude except at w = 0 and w = pi, where X is annihilated
Hilbert transform of tones: H{cos(w0*n + phi)} = sin(w0*n + phi) and H{sin(w0*n + phi)} = -cos(w0*n + phi) for 0 < w0 < pi (the DC and Nyquist components are removed)
Properties of the discrete Hilbert transform: it commutes with shifts, H{H{x}} = -x for sequences with X(0) = X(pi) = 0, \|\|H x\|\|_2 = \|\|x\|\|_2 under the same condition, and sum_n x[n]*x_h[n] = 0 for real x in l**2 (orthogonality)
Hilbert kernel 1/(pi*n) is not the ideal transformer: the sequence 1/(pi*n) (n != 0) has DTFT -i*(pi - w)/pi for 0 < w < 2*pi (odd, with a jump of 2*i at w = 0, magnitude below 1 away from the jump), and the corresponding operator has norm 1 (Hilbert's inequality \|sum_(m != n) a_m*b_n/(m - n)\| <= pi*\|\|a\|\|_2*\|\|b\|\|_2)
Hilbert transform on the circle (conjugate function): for a function X of w, its conjugate is tilde X(w) = (1/(2*pi)) pv integral X(theta)*cot((w - theta)/2) dtheta, which sends cos(k*w) to sin(k*w) and sin(k*w) to -cos(k*w) (k >= 1)
Analytic signal: x_a[n] = x[n] + i*x_h[n] has X_a(w) = 2*X(w) for 0 < w < pi, X(0) at w = 0, X(pi) at w = pi and 0 for -pi < w < 0 (one-sided spectrum on the half circle); for real x, x_a[n] = (1/pi) integral(0..pi) X(w)*e**(i*w*n) dw plus the DC and Nyquist terms
DFT construction of the analytic signal (Marple): for a record of length N, X_a[0] = X[0], X_a[k] = 2*X[k] for 1 <= k < N/2, X_a[N/2] = X[N/2] (N even), X_a[k] = 0 for N/2 < k < N, then x_a = IDFT(X_a); exact for periodic bandlimited records (verified for cos(2*pi*3*n/16), giving e**(2*pi*i*3*n/16))
Envelope and instantaneous frequency: A[n] = \|x_a[n]\|, phase phi[n] = arg x_a[n] (unwrapped), instantaneous frequency w_i[n] = arg(x_a[n + 1]*conj(x_a[n])) in (-pi, pi]; for x[n] = A*cos(w0*n + phi) these give A, w0 and the phase exactly
Discrete Bedrosian theorem: if x[n] = a[n]*cos(w0*n + phi) where X_a(w) is supported in \|w\| < w_c with w_c < w0 and w0 + w_c < pi, then H{x}[n] = a[n]*sin(w0*n + phi) (verified for a periodic lowpass a and carrier bins k0 = 12 with lowpass lines up to 3 for N = 64)
Single-sideband modulation: x_ssb[n] = x[n]*cos(w_c*n) - x_h[n]*sin(w_c*n) = Re(x_a[n]*e**(i*w_c*n)) has spectrum only on w_c < w < w_c + B (upper sideband) when x is bandlimited to B and w_c + B < pi; the sign change gives the lower sideband
Teager-Kaiser energy operator: Psi[x][n] = x[n]**2 - x[n - 1]*x[n + 1]; for x[n] = A*cos(w0*n + phi), Psi[x][n] = A**2*sin(w0)**2 exactly (constant), approximately A**2*w0**2 for small w0
Discrete energy separation algorithm (DESA-2): with y[n] = x[n + 1] - x[n - 1], w0 = (1/2)*arccos(1 - Psi[y][n]/(2*Psi[x][n])) and A = 2*Psi[x][n]/sqrt(Psi[y][n]) are exact for a pure sinusoid (verified), and approximate for slowly varying AM-FM signals

FIR and IIR Hilbert transformers:

Type III FIR Hilbert transformer: odd length M + 1 (M even), antisymmetric h[n] = -h[M - n], H(w) = i*e**(-i*w*M/2)*sum_(k=1..M/2) c[k]*sin(k*w) with c[k] = 2*h[M/2 - k]; exactly zero at w = 0 and w = pi, delay M/2 an integer number of samples (verified for M = 10)
Type III Hilbert coefficients: h[n] = (2/(pi*(n - M/2)))*sin(pi*(n - M/2)/2)**2 * w[n] for n != M/2 (zero at the centre and at every even offset), with window w[n] of length M + 1; half of the coefficients vanish
Type IV FIR Hilbert transformer: even length (M odd), antisymmetric, H(w) = i*e**(-i*w*M/2)*sum_(k=1..(M+1)/2) d[k]*sin((k - 1/2)*w) with d[k] = 2*h[(M + 1)/2 - k]; zero only at w = 0, so it can cover the band up to pi, at the price of a half-sample delay M/2
Choice between types III and IV: type III has exact integer delay and half-zero coefficients but a zero at pi (passband must end below pi - w1); type IV has no zero at pi but a half-integer delay which is awkward when combined with an integer-delayed real branch
IIR Hilbert pair (phase splitter): two allpass cascades A_1(z) and A_2(z) whose phase difference arg A_1 - arg A_2 approximates pi/2 over [w1, pi - w1] with ripple that decreases geometrically with the order; the pair (A_1 x, A_2 x) is an approximate analytic signal with delay difference, not a true Hilbert transform of one delayed output
Quadrature mixing: x[n]*e**(-i*w0*n) followed by lowpass of cutoff w_c gives complex baseband I/Q components without a Hilbert transformer; the Hilbert method instead forms x_a directly and then x_a*e**(-i*w0*n)


==================== FREQUENCY RESPONSES OF STANDARD DISCRETE SYSTEMS ====================

Moving averages, integrators, differentiators and smoothers:

Causal moving average of length N: h[n] = 1/N for 0 <= n < N, H(w) = (1/N)*e**(-i*w*(N - 1)/2)*sin(N*w/2)/sin(w/2); zeros at w = 2*pi*k/N (k not a multiple of N), group delay (N - 1)/2, white-noise gain 1/N, DC gain 1
Moving-average 3 dB frequency: the solution of \|sin(N*w/2)/(N*sin(w/2))\| = 1/sqrt(2) is w = pi/2 for N = 2 and tends to w*N/(2*pi) = 0.4429 (the sinc 3 dB point) for large N (0.4554 at N = 4, 0.4449 at N = 10, 0.4430 at N = 100)
Moving-average sidelobe: the peak of the first sidelobe relative to DC tends to -13.26 dB (-12.80 dB at N = 8, -13.25 dB at N = 64, -13.26 dB at N = 1024); sidelobes decay at 6 dB per octave
Centered moving average of length 2*M + 1: H(w) = D_M(w)/(2*M + 1) = sin((M + 1/2)*w)/((2*M + 1)*sin(w/2)), real and even (zero phase)
Exponential moving average: y[n] = alpha*x[n] + (1 - alpha)*y[n - 1], 0 < alpha <= 1, H(w) = alpha/(1 - (1 - alpha)*e**(-i*w)); 3 dB frequency cos(w_c) = 1 - alpha**2/(2*(1 - alpha)) (exists for alpha <= 2*sqrt(2) - 2 = 0.828), w_c = alpha for small alpha; noise gain alpha/(2 - alpha)
Accumulator (ideal sum): H(w) = 1/(1 - e**(-i*w)), \|H\| = 1/(2*\|sin(w/2)\|) (pole at DC, infinite DC gain); leaky integrator with pole a < 1 has DC gain 1/(1 - a)
Trapezoidal integrator: y[n] = y[n - 1] + (x[n] + x[n - 1])/2, H(w) = (1 + e**(-i*w))/(2*(1 - e**(-i*w))), ratio to the ideal integrator 1/(i*w) equal to w/(2*tan(w/2)) = 1 - w**2/12 + O(w**4) (verified)
Simpson integrator: y[n] = y[n - 2] + (x[n] + 4*x[n - 1] + x[n - 2])/3, \|H\| = (2 + cos(w))/(3*\|sin(w)\|), ratio to the ideal integrator w*(2 + cos(w))/(3*sin(w)) = 1 + w**4/180 + O(w**6) (verified), singular at w = pi
First difference filter: H(w) = 1 - e**(-i*w), \|H\| = 2*\|sin(w/2)\|, phase (pi - w)/2 for 0 < w < 2*pi; ideal differentiator i*w is approximated to relative error w**2/24
Central difference differentiator: H(w) = i*sin(w) (after the delay), ratio to i*w equal to sin(w)/w = 1 - w**2/6 + ...; useless near w = pi where it vanishes
Five-point differentiator: y = (-x[n + 2] + 8*x[n + 1] - 8*x[n - 1] + x[n - 2])/12, H(w) = i*(8*sin(w) - sin(2*w))/6 = i*(w - w**5/30 + ...), accuracy 4th order (verified)
Savitzky-Golay quadratic/cubic 5-point smoother: h = (-3, 12, 17, 12, -3)/35, zero-phase response (17 + 24*cos(w) - 6*cos(2*w))/35, unit DC gain, flat to O(w**4) at DC
Binomial (Pascal) smoother: (1/4, 1/2, 1/4) applied m times has zero-phase response cos(w/2)**(2*m), 3 dB frequency 2*arccos(2**(-1/(4*m))) (0.8206 for m = 2, 0.5845 for m = 4), approaching a Gaussian of variance m/2; zero at w = pi of order 2*m
Gaussian smoother: h[n] proportional to exp(-n**2/(2*s**2)) has H(w) = sqrt(2*pi)*s*exp(-s**2*w**2/2) (periodised) with 3 dB frequency sqrt(ln 2)/s = 0.8326/s for large s, no ripples and no overshoot (positive and monotone response)

Comb filters, DC blockers and notches:

FIR comb (feed-forward): y[n] = x[n] + a*x[n - D], H(w) = 1 + a*e**(-i*w*D), \|H\|**2 = 1 + 2*a*cos(w*D) + a**2; peaks (1 + a) at w = 2*pi*k/D, nulls \|1 - a\| at w = (2*k + 1)*pi/D; for a = 1 exact nulls and \|H\| = 2*\|cos(w*D/2)\|
IIR comb (feedback): y[n] = x[n] + a*y[n - D], \|a\| < 1, H(w) = 1/(1 - a*e**(-i*w*D)); peaks 1/(1 - a) at w = 2*pi*k/D, valleys 1/(1 + a) at odd multiples of pi/D (a > 0); D poles equispaced on the circle of radius \|a\|**(1/D)
IIR comb bandwidth: each tooth has the half-power width (2/D)*arccos((4*a - 1 - a**2)/(2*a)) rad per sample, approximately 2*(1 - a)/D for a near 1 (single-pole result with w replaced by D*w)
Schroeder allpass comb: H(z) = (-g + z**(-D))/(1 - g*z**(-D)), \|H(e**(i*w))\| = 1 for all w, group delay oscillating between D*(1 - g)/(1 + g) and D*(1 + g)/(1 - g) (\|g\| < 1)
Karplus-Strong string loop: y[n] = x[n] + g*(y[n - D] + y[n - D - 1])/2, H(w) = 1/(1 - g*e**(-i*w*D)*(1 + e**(-i*w))/2); the loop delay is D + 1/2 samples at low frequencies, so the pitch is about F_s/(D + 1/2)
DC blocker: H(z) = (1 - z**(-1))/(1 - R*z**(-1)), 0 < R < 1; zero at DC, peak gain 2/(1 + R) at w = pi, \|H(w)\|**2 = (2 - 2*cos(w))/(1 - 2*R*cos(w) + R**2); the corner at half the peak power is w_c = 1 - R to first order (0.01005 for R = 0.99)
Second-order notch (allpass form): H(z) = (1 + A_2(z))/2 with A_2(z) = (a - b*(1 + a)*z**(-1) + z**(-2))/(1 - b*(1 + a)*z**(-1) + a*z**(-2)), b = cos(w0), a = (1 - tan(B/2))/(1 + tan(B/2)); exact notch at w0 (H = 0), exact 3 dB bandwidth B (verified: B = 0.1, w0 = 1 gives 0.1000), numerator (1 + a)*(1 - 2*b*z**(-1) + z**(-2))/2
Second-order bandpass and peaking sections: H = (1 - A_2(z))/2 with the same A_2 is the resonator with unit gain at w0 and 3 dB bandwidth B; the peaking equaliser H = 1 + (G - 1)*(1 - A_2)/2 has gain G at w0 and 1 elsewhere far from w0
Pole-radius notch (zeros on the circle): H(z) = g*(1 - 2*cos(w0)*z**(-1) + z**(-2))/(1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2)); the half-power bandwidth tends to 2*(1 - r) as r -> 1-, DC gain not unity unless g is chosen as the reciprocal of the DC response

Allpass systems and frequency transformations:

First-order allpass: A(z) = (a + z**(-1))/(1 + a*z**(-1)), \|a\| < 1, \|A(e**(i*w))\| = 1, phase -w + 2*arctan(a*sin(w)/(1 + a*cos(w))), group delay (1 - a**2)/(1 + 2*a*cos(w) + a**2) (verified); DC delay (1 - a)/(1 + a), Nyquist delay (1 + a)/(1 - a)
General allpass group delay: for A(z) = z**(-N)*conj(D(1/conj(z)))/D(z) with poles p_k, tau_g(w) = sum_k (1 - \|p_k\|**2)/\|1 - p_k*e**(-i*w)\|**2 > 0 (positive for every stable allpass; verified for first- and second-order sections)
Allpass phase excursion: for a stable allpass of order N the unwrapped phase falls by N*pi from w = 0 to w = pi, so the mean group delay over (0, pi) is exactly N samples (verified: mean 1.0000 for a first-order section with a = 0.4)
Second-order allpass section: A(z) = (r**2 - 2*r*cos(theta)*z**(-1) + z**(-2))/(1 - 2*r*cos(theta)*z**(-1) + r**2*z**(-2)); the group delay near w = theta is about (1 + r)/(1 - r) (exactly (1 + r)/(1 - r) + (1 - r**2)/\|1 - r*e**(-2*i*theta)\|**2: 9.18 versus 9 for r = 0.8, theta = 0.9)
Thiran allpass fractional delay (maximally flat group delay at DC): A(z) = z**(-N)*D(1/z)/D(z) with D(z) = sum_(k=0..N) a_k*z**(-k), a_k = (-1)**k*C(N, k)*prod_(n=0..N) (D_f - N + n)/(D_f - N + k + n), delay D_f at DC; stable iff D_f > N - 1; N = 1 gives a_1 = (1 - D_f)/(1 + D_f) (all verified for N = 1, 2, 3)
Constantinides lowpass-to-lowpass transformation: replace z**(-1) in a prototype by (z**(-1) - alpha)/(1 - alpha*z**(-1)) with alpha = sin((theta - omega)/2)/sin((theta + omega)/2) to move the prototype cutoff theta to omega (verified)
Constantinides lowpass-to-highpass transformation: replace z**(-1) by -(z**(-1) + alpha)/(1 + alpha*z**(-1)) with alpha = -cos((theta + omega)/2)/cos((theta - omega)/2), mapping the prototype cutoff theta to a highpass cutoff omega (the image frequency is the conjugate point e**(+i*theta), magnitude unchanged; verified)
Allpass frequency warping: the first-order allpass variable maps the unit circle onto itself with phase w_new = w + 2*arctan(alpha*sin(w)/(1 - alpha*cos(w))); alpha > 0 stretches low frequencies (used for Bark-scale warped filters, alpha about 0.76 at 44.1 kHz)
Power-complementary pairs: for allpass A_0, A_1, the sections (A_0 + A_1)/2 and (A_0 - A_1)/2 satisfy \|H_0\|**2 + \|H_1\|**2 = 1 and are lowpass/highpass complementary (the Regalia-Mitra decomposition)

Linear-phase FIR types I to IV (length M + 1, real coefficients, delay M/2):

Generalised linear phase: H(w) = A(w)*e**(-i*(alpha*w - beta)) with real amplitude A(w) and constants alpha, beta; for real h of length M + 1 with h[0] and h[M] nonzero, alpha = M/2 and beta = 0 or pi/2 follows from symmetry h[n] = h[M - n] (beta = 0) or h[n] = -h[M - n] (beta = pi/2)
Type I (M even, symmetric): H(w) = e**(-i*w*M/2)*(h[M/2] + sum_(k=1..M/2) 2*h[M/2 - k]*cos(k*w)); M/2 + 1 free coefficients, no forced zeros (lowpass, highpass, bandpass, bandstop all possible)
Type II (M odd, symmetric): H(w) = e**(-i*w*M/2)*sum_(k=1..(M+1)/2) 2*h[(M + 1)/2 - k]*cos((k - 1/2)*w); a forced zero at w = pi (factor 1 + z**(-1)), so no highpass or bandstop; (M + 1)/2 free coefficients
Type III (M even, antisymmetric): H(w) = i*e**(-i*w*M/2)*sum_(k=1..M/2) 2*h[M/2 - k]*sin(k*w); forced zeros at w = 0 and w = pi (factor 1 - z**(-2)), purely imaginary after delay compensation (bandpass, Hilbert transformer, differentiator of limited bandwidth); M/2 free coefficients
Type IV (M odd, antisymmetric): H(w) = i*e**(-i*w*M/2)*sum_(k=1..(M+1)/2) 2*h[(M + 1)/2 - k]*sin((k - 1/2)*w); a forced zero at w = 0 only (factor 1 - z**(-1)), suited to highpass differentiators and Hilbert transformers up to pi; (M + 1)/2 free coefficients
Verification of the four type formulas: for random coefficients with M = 6 and 7 and the symmetric and antisymmetric patterns, the closed forms above equal the DTFT sum to 1e-9, and the forced zeros are confirmed numerically (type II: H(pi) = 0, type III: H(0) = H(pi) = 0, type IV: H(0) = 0)
Zero structure of linear-phase FIR: z**M*H(1/z) = +-H(z), so zeros appear in reciprocal pairs and, for real h, in reciprocal-conjugate quadruples; type II has a zero at z = -1, type III at z = +1 and z = -1, type IV at z = +1
Ideal differentiator by type: a full-band differentiator i*w for \|w\| < pi needs a type IV filter (type III has H(pi) = 0); with t = n - M/2 the ideal impulse response is h[n] = cos(pi*t)/t - sin(pi*t)/(pi*t**2) (h = 0 at t = 0, (-1)**t/t at integer t), whose DTFT is i*w*e**(-i*w*M/2) on \|w\| < pi (verified for M = 7 with Fejer-weighted sums)
Generalised linear phase and delay: any filter whose phase is exactly linear plus a constant has constant group delay M/2 regardless of the coefficients, but the delay is an integer number of samples only for even M (types I and III)
Linear-phase group delay and centroid: for symmetric h with sum h != 0, tau_g = sum n*h[n]/sum h[n] = M/2 (the centroid of the impulse response equals the delay)

Ideal filters and their truncations:

Ideal lowpass, highpass, bandpass and bandstop impulse responses (cutoffs 0 < w_c < pi, band edges w_1 < w_2): lowpass sin(w_c*n)/(pi*n); highpass delta[n] - sin(w_c*n)/(pi*n); bandpass (sin(w_2*n) - sin(w_1*n))/(pi*n); bandstop delta[n] - (sin(w_2*n) - sin(w_1*n))/(pi*n); all non-causal with 1/n decay, so not absolutely summable
Rectangular truncation of the ideal lowpass to \|n\| <= M: the peak passband and stopband error stays at 0.0895 (Gibbs) for every M, so the minimum stopband attenuation is 20*log10(1/0.0895) = 21 dB regardless of length; only the transition width shrinks (about 4*pi/(2*M + 1) between the extremal points)
Kaiser window design formulas (lowpass FIR order M = N - 1, A = -20*log10(delta) the stopband attenuation in dB, transition width Dw = w_s - w_p in rad): beta = 0.1102*(A - 8.7) for A > 50; 0.5842*(A - 21)**0.4 + 0.07886*(A - 21) for 21 <= A <= 50; 0 for A < 21; M = (A - 7.95)/(2.285*Dw)
Windowed design trade-off: the window sets both the side-lobe level (stopband attenuation, independent of length) and the transition width (about 1/N of the main-lobe width); to meet an attenuation A and a width Dw one picks the window family for A and the length for Dw
Lagrange fractional-delay FIR of order N: h[n] = prod_(k != n, k = 0..N) (D_f - k)/(n - k) for n = 0..N; sum_n h[n] = 1 and the response is maximally flat at DC (the first N derivatives of H(w) - e**(-i*w*D_f) vanish at w = 0), best for D_f near N/2
Ideal half-sample delay: H(w) = e**(-i*w/2) for \|w\| < pi, h[n] = sinc(n - 1/2) = (-1)**n*2/(pi*(1 - 2*n)); at w = pi the phase jump gives a singularity of the periodic extension (the Nyquist component of a half-sample delay is not representable by a real filter)


IIR prototypes in digital form (bilinear map, band edges mapped by Omega = tan(w/2), i.e. sampling parameter T = 2):

Bilinear map for design: s = (1 - z**(-1))/(1 + z**(-1)) (T = 2), z = (1 + s)/(1 - s); the unit circle z = e**(i*w) maps to the imaginary axis s = i*tan(w/2), the left half plane to the interior of the disc, and the whole axis Omega in (-inf, inf) to w in (-pi, pi) once
Prewarping of band edges: digital edges w_p, w_s are replaced by analogue edges Omega_p = tan(w_p/2), Omega_s = tan(w_s/2) before the analogue design; the analogue ripple and stopband levels at the mapped edges are reproduced exactly at w_p, w_s (the response is a frequency-warped copy of the analogue magnitude)
Properties of the bilinear transform: preserves stability, order, passband equiripple and stopband equiripple shapes; maps analogue zeros at infinity to z = -1; does not preserve phase linearity, group-delay flatness (Bessel) or impulse response shape; multiple band edges can be placed exactly only by prewarping each one
Digital Butterworth lowpass magnitude: \|H(w)\|**2 = 1/(1 + (tan(w/2)/tan(w_c/2))**(2*N)), 3 dB at w_c, monotone, maximally flat at w = 0 (2*N - 1 derivatives vanish), N zeros at z = -1; verified against the pole-based product for N = 4, w_c = 0.3*pi
Butterworth digital poles: z_k = (1 + s_k)/(1 - s_k) with s_k = tan(w_c/2)*exp(i*pi*(2*k + N - 1)/(2*N)), k = 1..N, all inside the unit circle (verified)
Second-order digital Butterworth lowpass in closed form: with K = tan(w_c/2), H(z) = K**2*(1 + z**(-1))**2/((1 + sqrt(2)*K + K**2) + 2*(K**2 - 1)*z**(-1) + (1 - sqrt(2)*K + K**2)*z**(-2)), \|H\|**2 = 1/(1 + (tan(w/2)/K)**4) (verified)
Butterworth order from specification (passband loss A_p dB at w_p, stopband attenuation A_s dB at w_s): N >= log10((10**(A_s/10) - 1)/(10**(A_p/10) - 1)) / (2*log10(tan(w_s/2)/tan(w_p/2))), then N is rounded up; the cutoff is tan(w_c/2) = tan(w_p/2)/(10**(A_p/10) - 1)**(1/(2*N)) (to meet the passband exactly)
Digital Chebyshev type I lowpass: \|H(w)\|**2 = 1/(1 + eps**2*T_N(tan(w/2)/tan(w_p/2))**2) with eps = sqrt(10**(A_p/10) - 1); N extrema in the passband (equiripple), monotone stopband, DC gain 1 for odd N and 1/sqrt(1 + eps**2) for even N; N zeros at z = -1
Chebyshev I analogue poles in the Omega = tan(w/2) domain: s_k = -Omega_p*sinh(a)*sin(theta_k) + i*Omega_p*cosh(a)*cos(theta_k), theta_k = (2*k - 1)*pi/(2*N), a = asinh(1/eps)/N (poles on an ellipse; magnitude identity verified for N = 5, A_p = 1 dB)
Chebyshev I order: N >= acosh(sqrt((10**(A_s/10) - 1)/(10**(A_p/10) - 1))) / acosh(tan(w_s/2)/tan(w_p/2)), rounded up; for equal specifications the Chebyshev order is far below the Butterworth order
Digital Chebyshev type II (inverse Chebyshev): \|H(w)\|**2 = 1/(1 + 1/(eps**2*T_N(tan(w_s/2)/tan(w/2))**2)); monotone passband (maximally flat at DC), equiripple stopband with N finite transmission zeros on the unit circle at tan(w/2) = tan(w_s/2)/cos(theta_k), same order formula as type I
Digital elliptic (Cauer) lowpass: \|H(w)\|**2 = 1/(1 + eps**2*R_N(xi, tan(w/2)/tan(w_p/2))**2) with R_N the Chebyshev rational function built from Jacobi elliptic functions, equiripple in both bands, selectivity factor xi = tan(w_s/2)/tan(w_p/2); zeros on the unit circle, minimum order for any specification
Elliptic order (degree equation): N >= K(k)*K'(k_1)/(K'(k)*K(k_1)) with k = tan(w_p/2)/tan(w_s/2), k_1 = sqrt((10**(A_p/10) - 1)/(10**(A_s/10) - 1)), K the complete elliptic integral of the first kind and K'(k) = K(sqrt(1 - k**2)) (computed by the arithmetic-geometric mean)
Order comparison for w_p = 0.2*pi, w_s = 0.3*pi, A_p = 1 dB, A_s = 40 dB (arithmetic of the order formulas): Butterworth 12, Chebyshev (I or II) 6, elliptic 4; for w_p = 0.4*pi, w_s = 0.5*pi, A_p = 0.5 dB, A_s = 60 dB: Butterworth 25, Chebyshev 11, elliptic 7
Ripple parameter conversions: passband loss A_p dB gives the peak linear ripple delta_p = (10**(A_p/20) - 1)/(10**(A_p/20) + 1) (A_p = 1 dB: 0.0575, the FIR convention of ripple about unity gain) or the gain drop 1 - 10**(-A_p/20) (A_p = 1 dB: 0.1087); the stopband ripple is delta_s = 10**(-A_s/20) (40 dB: 0.01)
Highpass, bandpass and bandstop IIR designs: apply the lowpass prototype in s and a spectral transformation s -> (s**2 + Omega_0**2)/(B*s) (bandpass), the dual for bandstop, or z-domain allpass transformations; the digital band edges must be prewarped and the centre Omega_0 = sqrt(Omega_1*Omega_2) in the tan(w/2) domain gives a geometrically symmetric analogue band
Bessel filters through the bilinear map: Bessel (maximally flat group delay) filters mapped by the bilinear transform lose the flat delay because the frequency warp distorts the phase; impulse-invariant mappings keep the delay shape but alias, and allpass equalisation of a Butterworth or Chebyshev design is the usual alternative

Group delay and phase:

Group delay of a rational response: for H = B/A, tau_g(w) = Re(sum_n n*b_n*e**(-i*w*n)/B(e**(-i*w))) - Re(sum_n n*a_n*e**(-i*w*n)/A(e**(-i*w))) (no phase unwrapping needed); equivalently the sum of pole and zero contributions given for single factors above
Group delay without differentiating phase: tau_g(w) = Re(Y(w)/X(w)) with Y the DTFT of n*h[n]; two FFTs of h[n] and n*h[n] give tau_g at all bins, valid where \|X\| is not small (singular near zeros of the response on the circle)
Cascade rule: phases and group delays of cascaded systems add, tau_g = sum_k tau_gk, while magnitudes multiply; the delay of a parallel connection is not additive
Phase delay versus group delay: tau_p(w) = -arg H(w)/w and tau_g = -d arg H/dw; they coincide iff the phase is exactly linear through the origin; they differ by w*dtau_p/dw
Narrowband signal through a filter: x[n] = a[n]*cos(w0*n) with the envelope a slowly varying gives approximately y[n] = \|H(w0)\|*a[n - tau_g(w0)]*cos(w0*(n - tau_p(w0))) (envelope delayed by the group delay, carrier by the phase delay)
Phase unwrapping: the principal phase jumps by 2*pi where the true phase crosses a branch cut; a sampled phase can be unwrapped correctly if \|true phase increment\| < pi between adjacent samples, which fixes the needed grid density: spacing dw < pi/max tau_g (for delays of up to tau_max samples use at least 2*tau_max frequency samples per cycle)
Unwrapped phase by group-delay integration: phi(w) = -integral(0..w) tau_g(v) dv (+ phi(0) = 0 or pi); this is robust near zeros of the magnitude and is the basis of Tribolet-style adaptive unwrapping
Group delay at unit-circle zeros: a zero exactly on the circle at e**(i*alpha) produces a phase jump of pi at alpha, i.e. a delta-function term of weight pi in the group delay at w = alpha; the smooth part of the group delay is unaffected
Group-delay equalisation: appending allpass sections with total delay tau_ap(w) so that tau_g + tau_ap is flat in a band; the allpass sections of order N contribute mean delay N over (0, pi), so the equalised delay is at least the maximum of the original delay over the band
Bound on group delay of stable systems: for a causal stable IIR with poles p_k, the delay of an allpass part is sum (1 - \|p_k\|**2)/\|1 - p_k*e**(-i*w)\|**2 <= sum (1 + \|p_k\|)/(1 - \|p_k\|); minimum-phase magnitude-matching systems minimise delay among all causal systems with the same magnitude


==================== WINDOW FUNCTIONS: DTFT FORMS AND MEASURED CONSTANTS BEYOND THE DFT CATALOG ====================

Window families, DTFT forms and design relations (windows of the DFT catalog: rectangular, Hann, Hamming, Blackman, Blackman-Harris are not repeated):

Cosine-sum window DTFT: w[n] = sum_(k=0..K) (-1)**k*a_k*cos(2*pi*k*n/N), 0 <= n < N, has W(w) = sum_k (-1)**k*(a_k/2)*(D(w - 2*pi*k/N) + D(w + 2*pi*k/N)) for k >= 1 and a_0*D(w) for k = 0, D the length-N Dirichlet kernel with its linear phase
Cosine-sum equivalent noise bandwidth: ENBW = (a_0**2 + (1/2)*sum_(k>=1) a_k**2)/a_0**2 bins for large N (Nuttall 4-term continuous-derivative window: 2.0212, verified against the measured value); coherent gain a_0
Cosine-sum fall-off rule: for w[n] = sum_k (-1)**k*a_k*cos(2*pi*k*n/N) the edge value is sum_k (-1)**k*a_k; if it is 0 the first derivative also vanishes automatically (even symmetry) and the decay is 18 dB per octave; if in addition sum_k (-1)**k*k**2*a_k = 0 the decay is 30 dB per octave; Hamming (edge 0.08) decays at 6 dB per octave, Blackman (edge 0, second sum -0.18) at 18, Hann at 18
B-spline windows: the r-fold convolution of rectangles of width N/r (r = 2 Bartlett, r = 4 Parzen) has DTFT proportional to (sin(w*N/(2*r))/sin(w/2))**r, first null at r bins, sidelobes decaying at 6*r dB per octave (Parzen first null at 4.00 bins, measured)
Kaiser window: w[n] = I_0(beta*sqrt(1 - (2*n/M - 1)**2))/I_0(beta), 0 <= n <= M, with I_0 the modified Bessel function of order zero; the continuous-time transform is proportional to sinh(sqrt(beta**2 - (Omega*L/2)**2))/sqrt(beta**2 - (Omega*L/2)**2) (becomes sin/x beyond the main lobe)
Kaiser first null: the first null of the Kaiser window of length N is at sqrt(1 + (beta/pi)**2) bins (beta = 6: 2.156, measured 2.16; beta = 9: 3.034, measured 3.04); beta = 0 reduces to the rectangular window with first null at 1 bin
Kaiser sidelobe level: the highest sidelobe is 20*log10(0.2172*beta/sinh(beta)) dB relative to the peak (0.2172 the first sidelobe of sin(x)/x): beta = 6 gives -43.8 dB, beta = 9 gives -66.3 dB, beta = 12.566 gives -94.4 dB, all matching the measured values
Kaiser as a Slepian approximation: the Kaiser window with beta = pi*N*W approximates the zeroth discrete prolate spheroidal sequence of time-half-bandwidth NW (beta = 12.57 for NW = 4 predicts about -94 dB sidelobes against -96 dB for the exact DPSS)
Dolph-Chebyshev window: for odd length N and sidelobe level A dB, with M = N - 1 and x_0 = cosh(acosh(10**(A/20))/M), the spectrum samples are W[k] = T_M(x_0*cos(pi*k/N)) (Chebyshev polynomial) and w[n] is their inverse DFT; every sidelobe has exactly the level -A dB (equiripple), the narrowest main lobe for that level
Dolph-Chebyshev measured constants (N = 255): A = 60 dB gives x_0 = 1.000448, first null at 2.48 bins, ENBW 1.522 bins and end sample 0.068 relative to the peak; A = 80 dB gives x_0 = 1.000760, first null at 3.20 bins, ENBW 1.748 bins, end sample 0.0064; the measured sidelobe level is -60.000 dB and -80.000 dB
Dolph-Chebyshev edge impulses: the Dolph-Chebyshev window has nonzero end samples (impulses at the ends in the continuous limit) and its sidelobes do not decay, so for the fall-off it is optimal only in the minimax sense
Gaussian window: w[n] = exp(-(n - N/2)**2/(2*sigma**2)) has DTFT approximately sqrt(2*pi)*sigma*exp(-sigma**2*w**2/2) (periodised), the minimum time-bandwidth product; truncation at +-N/2 sets the sidelobe floor (sigma = 0.1*N, truncation at 5 sigma: -128.7 dB floor)
Tukey (cosine-tapered) window: flat over the central fraction 1 - alpha with raised-cosine tapers; alpha = 0 is rectangular, alpha = 1 is Hann; coherent gain 1 - alpha/2, constant overlap-add at hop R = N*alpha/2 for matching tapers
Discrete prolate spheroidal sequences (DPSS, Slepian): the eigenvectors v_k of the N x N matrix [sin(2*pi*W*(m - n))/(pi*(m - n))] (diagonal 2*W) with eigenvalues 1 > lambda_0 > lambda_1 > ... > 0 are the sequences of length N with the largest energy fraction in \|w\| < 2*pi*W; v_k has k zero crossings and is even for even k
DPSS tridiagonal commuting matrix: the same eigenvectors diagonalise the tridiagonal matrix with diagonal ((N - 1 - 2*n)/2)**2*cos(2*pi*W) and off-diagonals (n + 1)*(N - n - 1)/2 (Slepian), whose eigenvalues are distinct and ordered like lambda_k; this gives a stable O(N) per iteration computation (verified for N = 64, NW = 2 and 4, eigenvector overlaps 1.0000000)
DPSS eigenvalues for N = 64, NW = 2: lambda_0..lambda_4 = 0.9999437, 0.9975857, 0.9595738, 0.7220228, 0.2744418; for NW = 4: lambda_0..lambda_8 = 0.9999999997, 0.9999999754, 0.9999988952, 0.9999696577, 0.9994365497, 0.9927101159, 0.9374686049, 0.6996850774, 0.2986174434 (the eigenvalue near 1/2 occurs at index 2*N*W, and fewer than 2*N*W eigenvalues are close to 1)
DPSS zeroth window constants (N = 64): NW = 2: ENBW 1.465 bins, first null 2.16 bins, highest sidelobe -44.8 dB; NW = 4: ENBW 2.027 bins, first null 4.08 bins, highest sidelobe -96.1 dB (measured)
Window constants for PSD scaling: the power spectral density of a windowed record is estimated by \|DFT(w*x)\|**2/(F_s*sum_n w[n]**2) in units per hertz, and the power of a tone by \|DFT(w*x)[k]\|**2/(sum_n w[n])**2 per two-sided bin pair; ENBW converts between the two

Measured constants of further windows (N = 256 periodic form w[n] = g((n - N/2)/N), u in [-1/2, 1/2); every value measured on the DTFT with a 0.02-bin grid out to 40 bins, so sidelobe levels are accurate to about 0.1 dB):

| window g(u) | measured constants |
|---|---|
| **Triangular, parabolic, sinusoidal and spline windows** | |
| Bartlett (triangular) 1 - 2*\|u\| | CG = 0.5000, ENBW = 1.3334 bins, 3 dB bandwidth 1.2757 bins, first minimum at 2.00 bins, highest sidelobe -26.5 dB, scalloping loss 1.82 dB |
| Welch 1 - (2*u)**2 | CG = 0.6667, ENBW = 1.2000 bins, 3 dB bandwidth 1.1554 bins, first minimum at 1.44 bins, highest sidelobe -21.3 dB, scalloping loss 2.22 dB |
| Cosine (sine) window cos(pi*u) | CG = 0.6366, ENBW = 1.2337 bins, 3 dB bandwidth 1.1890 bins, first minimum at 1.50 bins, highest sidelobe -23.0 dB, scalloping loss 2.10 dB |
| Parzen (cubic B-spline window) | CG = 0.3750, ENBW = 1.9175 bins, 3 dB bandwidth 1.8201 bins, first minimum at 4.00 bins, highest sidelobe -53.0 dB, scalloping loss 0.90 dB |
| Bohman | CG = 0.4053, ENBW = 1.7857 bins, 3 dB bandwidth 1.7020 bins, first minimum at 3.00 bins, highest sidelobe -46.0 dB, scalloping loss 1.02 dB |
| Lanczos sinc(2*u) | CG = 0.5895, ENBW = 1.2991 bins, 3 dB bandwidth 1.2515 bins, first minimum at 1.64 bins, highest sidelobe -26.4 dB, scalloping loss 1.89 dB |
| **Tapered, parametric and Gaussian windows** | |
| Tukey alpha = 0.5 (cosine tapers over the outer half) | CG = 0.7500, ENBW = 1.2222 bins, 3 dB bandwidth 1.1501 bins, first minimum at 1.34 bins, highest sidelobe -15.1 dB, scalloping loss 2.24 dB |
| Gaussian sigma = 0.1*N | CG = 0.2507, ENBW = 2.8210 bins, 3 dB bandwidth 2.6501 bins, first minimum at 9.26 bins, highest sidelobe -128.7 dB, scalloping loss 0.43 dB |
| Kaiser beta = 6 | CG = 0.5000, ENBW = 1.4668 bins, 3 dB bandwidth 1.4023 bins, first minimum at 2.16 bins, highest sidelobe -43.8 dB, scalloping loss 1.51 dB |
| Kaiser beta = 9 | CG = 0.4116, ENBW = 1.7576 bins, 3 dB bandwidth 1.6704 bins, first minimum at 3.04 bins, highest sidelobe -66.3 dB, scalloping loss 1.07 dB |
| Bartlett-Hann 0.62 - 0.48*\|u\| - 0.38*cos(2*pi*(u + 1/2)) | CG = 0.5000, ENBW = 1.4559 bins, 3 dB bandwidth 1.3964 bins, first minimum at 2.00 bins, highest sidelobe -35.9 dB, scalloping loss 1.52 dB |
| **Cosine-sum windows with tuned coefficients** | |
| Hamming optimal equiripple (0.53836, 0.46164) | CG = 0.5384, ENBW = 1.3676 bins, 3 dB bandwidth 1.3077 bins, first minimum at 2.00 bins, highest sidelobe -43.2 dB, scalloping loss 1.74 dB |
| Nuttall 4-term continuous first derivative (0.355768, 0.487396, 0.144232, 0.012604) | CG = 0.3558, ENBW = 2.0212 bins, 3 dB bandwidth 1.9155 bins, first minimum at 4.00 bins, highest sidelobe -93.3 dB, scalloping loss 0.81 dB |
| Blackman-Nuttall (0.3635819, 0.4891775, 0.1365995, 0.0106411) | CG = 0.3636, ENBW = 1.9761 bins, 3 dB bandwidth 1.8719 bins, first minimum at 4.00 bins, highest sidelobe -98.1 dB, scalloping loss 0.85 dB |
| Flat-top 5-term (0.21557895, 0.41663158, 0.277263158, 0.083578947, 0.006947368) | CG = 0.2156, ENBW = 3.7702 bins, 3 dB bandwidth 3.7247 bins, first minimum at 5.00 bins, highest sidelobe -93.3 dB, scalloping loss 0.01 dB |

==================== SPECTRAL ESTIMATION: NONPARAMETRIC, MULTITAPER AND PARAMETRIC ====================

Periodogram and its statistics (N samples of a zero-mean stationary sequence with spectral density S(w), r[m] = (1/(2*pi)) integral S e**(i*w*m) dw):

Periodogram: P(w) = (1/N)*\|sum_(n=0..N-1) x[n]*e**(-i*w*n)\|**2 = sum_(\|m\|<N) r_hat_b[m]*e**(-i*w*m) with the biased autocovariance r_hat_b[m] = (1/N)*sum_n x[n + m]*conj(x[n]); the DFT evaluates it at w = 2*pi*k/N
Periodogram mean: E P(w) = (1/(2*pi)) integral S(theta)*F_N(w - theta) dtheta with the Fejer kernel F_N(w) = (1/N)*(sin(N*w/2)/sin(w/2))**2 (bias from leakage; sidelobes of F_N peak at -26.5 dB; asymptotically unbiased where S is continuous)
Periodogram variance (Gaussian data): Var P(w) -> S(w)**2 for w not in {0, pi} (verified: 1.06 for white noise N = 64) and 2*S(w)**2 at w = 0, pi for real data; P(w)/S(w) tends to an exponential variable (chi-square with 2 degrees of freedom divided by 2), so the periodogram is not consistent
Periodogram covariance: for Gaussian data Cov(P(w_1), P(w_2)) is approximately S(w_1)*S(w_2)*(sin(N*(w_1 - w_2)/2)/(N*sin((w_1 - w_2)/2)))**2 (w_1 != +-w_2), which vanishes at Fourier frequencies 2*pi*k/N for white noise (ordinates independent)
Bias of the biased versus unbiased autocovariance: E r_hat_b[m] = (1 - \|m\|/N)*r[m] (bias, positive semi-definite sequence, so P >= 0) while r_hat_u = N/(N - \|m\|)*r_hat_b is unbiased but can give negative spectral estimates and has variance blowing up for \|m\| near N
Bartlett variance formula for the autocovariance: for Gaussian data Var r_hat[m] is approximately (1/N)*sum_k (r[k]**2 + r[k + m]*r[k - m]) (large N)
Bartlett averaged periodogram: K non-overlapping segments of length L = N/K averaged; variance S**2/K (verified: 0.0655 against 1/16 = 0.0625 for K = 16, Hann), the estimate is approximately S*chi-square(2*K)/(2*K), resolution degrades by a factor K
Welch estimator: S_W(w) = (1/(K*U)) * sum_(j=0..K-1) \|sum_(n=0..L-1) w[n]*x[n + j*D]*e**(-i*w*n)\|**2 with U = sum_n w[n]**2, hop D (overlap L - D); mean S convolved with \|W(w)\|**2/(2*pi*U), a normalised leakage kernel
Welch variance with overlap: Var S_W is approximately (S**2/K)*(1 + 2*sum_(m>=1) rho_m**2) with rho_m = sum_n w[n]*w[n + m*D]/sum_n w[n]**2 (overlapped segment correlation); Hann with 50 percent overlap has rho_1 = 1/6, giving 19/18 times S**2/K (verified by simulation: 0.0331 against the predicted 0.0341 for K = 31); rectangular window at 50 percent has rho_1 = 1/2, factor 3/2
Welch degrees of freedom: equivalent chi-square degrees of freedom nu = 2*K/(1 + 2*sum rho_m**2); Hann at 50 percent overlap: nu = 36*K/19 = 1.89*K with K = 2*N/L - 1 segments; confidence interval at level 1 - alpha is nu*S_hat/chi2(nu; 1 - alpha/2) <= S <= nu*S_hat/chi2(nu; alpha/2)
Confidence interval example: for nu = 2 (a single periodogram ordinate) the 95 percent interval of S is [0.271*S_hat, 39.5*S_hat], so a raw periodogram has a logarithmic uncertainty of more than 20 dB
Welch resolution: the resolution bandwidth is ENBW*F_s/L hertz (ENBW of the window in bins) for segment length L; halving L doubles the resolution bandwidth and (with fixed overlap) roughly doubles the number of segments, halving the variance
COLA and overlap choice: overlap-add consistency requires the window hop to satisfy the constant-overlap-add condition (periodic Hann: hop L/2 gives sum 1, hop L/4 gives sum 2); with a tapered window the samples near segment edges have low weight, so overlaps of 50 percent (Hann) or more recover otherwise discarded data and reduce variance
Blackman-Tukey correlogram: S_BT(w) = sum_(\|m\|<=M) w_lag[m]*r_hat[m]*e**(-i*w*m); mean S convolved with the lag-window spectrum W_lag(w); non-negative when W_lag >= 0 (Bartlett and Parzen lag windows; the Hann and Hamming lag windows can give small negative values)
Blackman-Tukey variance: Var S_BT(w) is approximately S(w)**2*(1/N)*sum_(\|m\|<=M) w_lag[m]**2 (Gaussian data, w not in {0, pi}); with the continuous integrals int w_lag**2 dv over (-1, 1): Bartlett 2/3, Parzen 0.5393, Hann 3/4, so variance is (M/N)*S**2 times 0.667, 0.539 and 0.75 respectively (integrals verified)
Blackman-Tukey degrees of freedom: nu = 2*N/sum_(\|m\|<=M) w_lag[m]**2, equal to 3*N/M for the Bartlett lag window and 3.71*N/M for the Parzen lag window; the resolution is about 1/M (cycles per sample, up to a window constant)
Equivalence of correlogram and windowed periodogram: S_BT is the periodogram convolved with the lag-window spectrum; the Welch method is a data-window (spectral smoothing in segments) version; both trade resolution for variance with the product (variance reduction) x (bandwidth) approximately constant
Fisher's g test for a hidden periodicity: with m = floor((N - 1)/2) periodogram ordinates and g = max_k P_k/sum_k P_k, P(g > z) = sum_(j=1..floor(1/z)) (-1)**(j - 1)*C(m, j)*(1 - j*z)**(m - 1) under the white Gaussian null (checked by simulation: z = 0.25, m = 10 gives 0.6634 against 0.6625)
Spectral flatness measure and prediction gain: SFM = exp((1/(2*pi)) integral log S dw)/((1/(2*pi)) integral S dw) in (0, 1], the ratio of the geometric to the arithmetic mean of the spectrum; the infinite-order prediction gain is 1/SFM (AR(1): SFM = 1 - a**2, gain 1/(1 - a**2), verified)
Single-tone frequency Cramer-Rao bound (complex data): for x[n] = A*e**(i*(w0*n + phi)) + noise of variance sigma**2 (circular complex) var(w0_hat) >= 6*sigma**2/(A**2*N*(N**2 - 1)) (rad per sample squared); follows from sum_n (n - (N - 1)/2)**2 = N*(N**2 - 1)/12 (verified identity); the real-sinusoid bound with real noise is 12*sigma**2/(A**2*N*(N**2 - 1))
Peak interpolation estimators: Jacobsen (rectangular window): delta = Re((X[k - 1] - X[k + 1])/(2*X[k] - X[k - 1] - X[k + 1])) is the fractional bin offset from the peak bin k; Candan's correction multiplies it by tan(pi/N)/(pi/N); for N = 64, true offset 0.3: Jacobsen error 2.2e-4 bins and Candan error 2.2e-5 bins (measured)
Zero padding and resolution: padding to K >= N samples only interpolates the periodogram (Dirichlet interpolation); the resolution of the record remains about 1/N cycles per sample for a rectangular window (Rayleigh), and window main-lobe width scales it to ENBW/N

Multitaper spectral estimation:

Thomson multitaper estimator: S_mt(w) = (1/K)*sum_(k=0..K-1) \|sum_n v_k[n]*x[n]*e**(-i*w*n)\|**2 with the DPSS tapers v_k of the time-half-bandwidth product NW (unit-energy, mutually orthogonal), K <= 2*N*W - 1 tapers used; resolution 2*W (cycles per sample) and variance S**2/K for smooth S, with approximately 2*K degrees of freedom
Multitaper leakage bound: the out-of-band energy fraction of taper k is 1 - lambda_k (Slepian eigenvalue); the broadband bias of a single eigenspectrum is bounded by (1 - lambda_k)*sigma_x**2 (total variance), which is why tapers with lambda_k close to 1 (k < 2*N*W - 1) are used
Adaptive multitaper weights (Thomson): S(w) = sum_k d_k(w)**2*S_k(w)/sum_k d_k(w)**2 with d_k(w) = sqrt(lambda_k)*S(w)/(lambda_k*S(w) + (1 - lambda_k)*sigma**2), iterated from an initial estimate; down-weights high-order tapers where the local spectrum is far below the broadband level (reducing broadband bias)
Thomson harmonic F-test for a line component: with eigencoefficients y_k(w) = sum_n v_k[n]*x[n]*e**(-i*w*n) and U_k(0) = sum_n v_k[n], estimate mu(w) = sum_k U_k(0)*y_k(w)/sum_k U_k(0)**2; F(w) = (K - 1)*\|mu\|**2*sum_k U_k(0)**2/sum_k \|y_k(w) - mu*U_k(0)\|**2 is F-distributed with (2, 2*K - 2) degrees of freedom under the no-line null
Sine multitaper (Riedel-Sidorenko): tapers v_k[n] = sqrt(2/(N + 1))*sin(pi*k*(n + 1)/(N + 1)), k = 1..K, orthonormal (verified), a closed-form approximation to the DPSS family with resolution about (K + 1)/(2*N) and only moderately good sidelobe suppression (no iteration needed)
Multitaper versus Welch: multitaper uses the full record for every taper (no segment shortening, no overlap loss), giving the same variance as K independent segments with resolution 2*W = (K + 1)/N, instead of Welch's resolution of about ENBW*K/N for K non-overlapping segments

Parametric (model-based) estimation:

AR model and spectrum: x[n] + sum_(k=1..p) a_k*x[n - k] = e[n], white e of variance sigma**2, S(w) = sigma**2/\|1 + sum_k a_k*e**(-i*k*w)\|**2; AR(p) spectra of order p are the all-pole minimum-phase rational spectra with p poles
Yule-Walker equations: r[m] + sum_(k=1..p) a_k*r[m - k] = 0 for m = 1..p and sigma**2 = r[0] + sum_k a_k*conj(r[k]); a Hermitian Toeplitz system of order p
Levinson-Durbin recursion: k_m = -(r[m] + sum_(j=1..m-1) a_(m-1,j)*r[m - j])/sigma_(m-1)**2, a_(m,j) = a_(m-1,j) + k_m*conj(a_(m-1,m-j)), a_(m,m) = k_m, sigma_m**2 = sigma_(m-1)**2*(1 - \|k_m\|**2); cost about p**2 multiplications; the polynomial is minimum phase iff all \|k_m\| < 1 (verified against the normal equations for an order-3 fit)
Maximum-entropy property (Burg): among all stationary processes with prescribed autocovariances r[0..p], the Gaussian AR(p) with Yule-Walker coefficients has maximal entropy rate (integral of log S); its spectrum reproduces r[0..p] exactly (verified by numerical integration for p = 3)
AR coefficient estimation accuracy: for AR(p) data sqrt(N)*(a_hat - a) is asymptotically Gaussian with covariance sigma**2*Gamma_p**(-1) (Gamma_p the p x p autocovariance Toeplitz matrix); for AR(1), Var(a_hat) is approximately (1 - a**2)/N (verified: 0.00305 against 0.0032 for a = 0.6, N = 200) and the autocorrelation-method bias is about -(1 + 3*a)/N (measured -0.0118 against -0.0140)
Burg's method: reflection coefficients k_m = -2*sum_n f_(m-1)[n]*conj(b_(m-1)[n - 1])/sum_n (\|f_(m-1)[n]\|**2 + \|b_(m-1)[n - 1]\|**2) minimise the sum of forward and backward prediction error powers; \|k_m\| <= 1 always (stable model), cost O(N*p), good resolution for short records but with frequency bias and line splitting for high orders and sinusoid phases
Covariance and modified covariance methods: least-squares forward (or forward-backward) prediction error over the available samples without zero extension; no Toeplitz structure, stability not guaranteed, but the best resolution for sinusoids in low noise; cost O(N*p**2) or O(N*p) with fast lattice
AR order selection criteria: AIC(p) = N*ln(sigma_p**2) + 2*p, MDL/BIC(p) = N*ln(sigma_p**2) + p*ln(N), FPE(p) = sigma_p**2*(N + p + 1)/(N - p - 1); AIC is not consistent and tends to overfit, MDL is consistent
ARMA estimation by modified Yule-Walker: r[m] + sum_(k=1..p) a_k*r[m - k] = 0 for m > q uses lags beyond the MA order; solved by least squares with more than p equations (high-order Yule-Walker) to improve accuracy; the MA part follows from spectral factorisation or Durbin's method
ARMA spectrum: S(w) = sigma**2*\|B(e**(i*w))\|**2/\|A(e**(i*w))\|**2; zeros of B produce notches (not representable in AR models of low order), poles produce peaks
Prony's method for exponentials: for x[n] = sum_(k=1..K) c_k*z_k**n exact samples of 2*K or more points, the sequence satisfies x[n + K] + p_1*x[n + K - 1] + ... + p_K*x[n] = 0; roots of z**K + p_1*z**(K - 1) + ... + p_K are the z_k and c_k follow from a Vandermonde system (verified for K = 3 noiseless: all three roots recovered to 1e-9)
Prony with noise: the linear-prediction equations are overdetermined with N - K equations; total least squares, SVD rank-K truncation of the Hankel data matrix (Kumaresan-Tufts) and forward-backward prediction reduce the sensitivity; the plain Prony polynomial is ill-conditioned for closely spaced poles
Matrix pencil method (Hua-Sarkar): eigenvalues of the pencil Y_2 - lambda*Y_1 built from the shifted Hankel data matrices give the z_k directly (no polynomial rooting), with noise sensitivity close to the Cramer-Rao bound at moderate signal-to-noise ratio
Covariance model of sinusoids in noise: R = sum_(k=1..K) P_k*a(w_k)*a(w_k)^H + sigma**2*I with a(w) = (1, e**(i*w), ..., e**(i*(M - 1)*w))^T (M > K); the M - K smallest eigenvalues equal sigma**2 and the K principal eigenvectors span the signal subspace span{a(w_k)}
MUSIC: pseudospectrum P(w) = 1/(a(w)^H*E_n*E_n^H*a(w)) with E_n the M x (M - K) noise eigenvectors; peaks at the w_k (exact zeros of the denominator for noiseless covariance); root-MUSIC replaces the search by the roots of the polynomial a(z)^H E_n E_n^H a(z) of degree 2*(M - 1) closest to the unit circle
MUSIC and ESPRIT limits: need M > K and the number of data samples N >= M + K - 1 for a full-rank snapshot matrix; fully correlated (coherent) sources make the source covariance singular and need spatial (subarray) smoothing or forward-backward averaging
ESPRIT: with E_s the M x K signal eigenvector matrix, E_1 and E_2 its first and last M - 1 rows, solve E_1*Psi = E_2 (least squares or total least squares); the eigenvalues of Psi are e**(i*w_k), no spectral search; cost O(M**2*N + M**3)
Single-tone efficiency: the periodogram maximiser is the maximum-likelihood frequency estimate for one tone in white Gaussian noise and attains the Cramer-Rao bound above a threshold signal-to-noise ratio that rises logarithmically with N; below the threshold outliers (wrong peak) dominate the error
Spectral line resolution of AR methods: for a sinusoid in noise the AR peak width shrinks with the signal-to-noise ratio and the peak height is proportional to the square of the amplitude over the noise variance, not to the power; AR estimators are not amplitude-calibrated

Sampling of random sequences (discrete-time Wiener-Khinchin):

Wiener-Khinchin theorem (discrete): for wide-sense stationary x[n] with absolutely summable autocovariance r[m] = E[x[n + m]*conj(x[n])], S(w) = sum_m r[m]*e**(-i*w*m) is non-negative real and r[m] = (1/(2*pi)) integral S(w)*e**(i*w*m) dw; in general S is the Herglotz measure of the positive semi-definite sequence r
Cramer spectral representation: x[n] = integral(-pi..pi) e**(i*w*n) dZ(w) with orthogonal increments (E[dZ(w)*conj(dZ(w'))] = 0 for w != w') and E\|dZ(w)\|**2 = S(w)*dw/(2*pi) when r[m] = (1/(2*pi)) integral S*e**(i*w*m) dw, so frequency components of a stationary sequence are uncorrelated
White noise and linear filtering: white noise has r[m] = sigma**2*delta[m], S = sigma**2; the output of a stable LTI filter has S_y(w) = \|H(w)\|**2*S_x(w) and cross-spectrum S_yx(w) = H(w)*S_x(w); variance of the output is (1/(2*pi)) integral \|H\|**2*S_x dw
Sampled continuous random process: if x[n] = x_c(n*T) with x_c wide-sense stationary and spectral density S_c(Omega), then r[m] = r_c(m*T) and S(w) = (1/T)*sum_k S_c((w - 2*pi*k)/T) (aliasing of the spectral density, variance preserved)
Sampling theorem for random processes: if S_c(Omega) = 0 for \|Omega\| >= pi/T then E\|x_c(t) - sum_n x_c(n*T)*sinc((t - n*T)/T)\|**2 = 0 for every t (mean-square reconstruction)
Quantisation noise model: uniform quantiser step Delta, error uniform on (-Delta/2, Delta/2) with variance Delta**2/12, white (flat S = Delta**2/12 on (-pi, pi)) under the standard conditions of a busy signal; oversampling by OSR lowers the in-band share by 10*log10(OSR) dB
Ergodicity and consistency: for an ergodic stationary sequence the sample autocovariance r_hat[m] converges almost surely to r[m] for each fixed lag; a consistent spectral estimate needs smoothing over a bandwidth that shrinks with N more slowly than 1/N (the raw periodogram does not converge)
Bispectrum of a stationary sequence: B(w_1, w_2) = sum_(m,n) c_3[m, n]*e**(-i*(w_1*m + w_2*n)) with the third-order cumulant c_3[m, n] = E[x[k]*x[k + m]*x[k + n]]; 12-fold symmetry (m, n permutations and sign changes), identically zero for Gaussian sequences, so it detects non-Gaussianity and quadratic phase coupling
Wiener filter (non-causal, frequency domain): to estimate d[n] from x[n] the minimum mean-square-error filter is H_opt(w) = S_dx(w)/S_xx(w) with error spectrum S_dd - \|S_dx\|**2/S_xx; for additive noise x = d + v uncorrelated, H = S_d/(S_d + S_v); the causal version needs spectral factorisation
Cross-correlation by FFT and delay estimation: the generalised cross-correlation with weighting Phi(w) is r(m) = (1/(2*pi)) integral Phi(w)*S_xy(w)*e**(i*w*m) dw; the phase transform (Phi = 1/\|S_xy\|) sharpens the peak (delay estimation by whitening)
Cyclostationary sequences: a sequence with E[x[n + N]*x[m + N]] = E[x[n]*x[m]] has period-N second-order statistics; the spectral correlation (cyclic spectrum) at cycle frequencies 2*pi*k/N replaces S(w); an expanded or periodically modulated stationary sequence is cyclostationary


==================== KERNEL IDENTITIES, SUMMATION FORMULAS AND TRIGONOMETRIC POLYNOMIALS ====================

Further DTFT pairs (all rows checked numerically by direct summation or by numerical inversion):

| sequence or spectrum | transform |
|---|---|
| **Sequence to spectrum** | |
| r**n*cos(w0*n + phi)*u[n] (\|r\| < 1) | (cos(phi) - r*cos(w0 - phi)*e**(-i*w))/(1 - 2*r*cos(w0)*e**(-i*w) + r**2*e**(-2*i*w)) |
| n*a**\|n\| (\|a\| < 1, two-sided, odd in n) | -2*i*a*(1 - a**2)*sin(w)/(1 - 2*a*cos(w) + a**2)**2 |
| a**n for n >= 0 and b**(-n) for n < 0 (\|a\|, \|b\| < 1) | 1/(1 - a*e**(-i*w)) + b*e**(i*w)/(1 - b*e**(i*w)) |
| (-1)**n*a**\|n\| (\|a\| < 1) | (1 - a**2)/(1 + 2*a*cos(w) + a**2) (the Poisson kernel shifted by pi) |
| n/(n**2 + b**2) (b > 0, all integers n) | -i*pi*sinh(b*(pi - w))/sinh(pi*b) for 0 < w < 2*pi (odd, periodic extension) |
| **Spectrum to sequence** | |
| e**(-a*\|w\|) on [-pi, pi], a > 0 | (a/pi)*(1 - (-1)**n*e**(-a*pi))/(a**2 + n**2) |
| 1/(1 + a*cos(w)) (\|a\| < 1) | q**\|n\|/sqrt(1 - a**2) with q = (sqrt(1 - a**2) - 1)/a |

Summation identities obtained by evaluating pairs at special frequencies or by Parseval (each sum checked numerically):

Lorentzian sum: sum_(n=-inf..inf) 1/(n**2 + b**2) = (pi/b)*coth(pi*b) (the pair 1/(n**2 + b**2) at w = 0)
Alternating Lorentzian sum: sum_n (-1)**n/(n**2 + b**2) = pi/(b*sinh(pi*b)) (the same pair at w = pi)
Basel sum from the w**2 pair: the pair w**2 <-> 2*(-1)**n/n**2 (n != 0), pi**2/3 (n = 0) at w = pi gives pi**2 = pi**2/3 + 4*sum_(n>=1) 1/n**2, so sum_(n>=1) 1/n**2 = pi**2/6; at w = 0 it gives sum_(n>=1) (-1)**(n + 1)/n**2 = pi**2/12
Odd-square sum from the \|w\| pair: the pair \|w\| <-> pi/2 (n = 0), -2/(pi*n**2) (odd n) at w = 0 gives sum_(odd n >= 1) 1/n**2 = pi**2/8
Rectified-sine sums: from \|sin(w/2)\| <-> 2/(pi*(1 - 4*n**2)): sum_n 1/(1 - 4*n**2) = 0 (w = 0), sum_n (-1)**n/(1 - 4*n**2) = pi/2 (w = pi), and Parseval gives sum_n 1/(1 - 4*n**2)**2 = pi**2/8
Parseval for the ideal lowpass: sum_n (sin(w_c*n)/(pi*n))**2 = w_c/pi (with the value w_c/pi at n = 0), so sum_(n=-inf..inf) sinc(n/L)**2 = L for integer L >= 1 (oversampled sinc tight-frame sum)
Shifted sinc sums: for real d, sum_n sinc(n + d) = 1 (the pair e**(i*d*w) <-> sinc(n + d) at w = 0, symmetric summation) and sum_n sinc(n + d)**2 = 1 (Parseval; both verified for d = 0.31)
Bessel Parseval sums: sum_n J_n(z)**2 = 1 (Parseval for e**(-i*z*sin(w))) and sum_n I_n(a)**2 = I_0(2*a) (Parseval for e**(a*cos(w))); the Neumann addition theorem sum_n J_n(x)*J_(m - n)(y) = J_m(x + y) follows from the product theorem applied to e**(-i*x*sin(w)) and e**(-i*y*sin(w))
Geometric sums at w = 0 and pi: sum_n a**\|n\| = (1 + a)/(1 - a) and sum_n (-1)**n*a**\|n\| = (1 - a)/(1 + a) for \|a\| < 1 (the Poisson kernel at w = 0 and pi)
Trigonometric series from dual pairs: sum_(n>=1) cos(n*w)/n = -log(2*sin(w/2)) (0 < w < 2*pi), sum_(n>=1) sin(n*w)/n = (pi - w)/2 (0 < w < 2*pi), sum_(n>=1) (-1)**(n + 1)*sin(n*w)/n = w/2 (\|w\| < pi)
Integrated trigonometric series: sum_(n>=1) cos(n*w)/n**2 = pi**2/6 - pi*w/2 + w**2/4 for 0 <= w <= 2*pi (the Fourier series of a parabola; verified at w = 1.1 to 6e-12)

Dirichlet, Fejer and Poisson kernel identities:

Dirichlet recursion: D_N(w) = D_(N-1)(w) + 2*cos(N*w), D_0 = 1; D_N(w) = 1 + 2*sum_(k=1..N) cos(k*w)
Dirichlet as a Chebyshev polynomial of the second kind: D_N(w) = U_(2*N)(cos(w/2)) with U_m(cos(theta)) = sin((m + 1)*theta)/sin(theta); the Fejer kernel is F_N(w) = U_(N-1)(cos(w/2))**2/N
Dirichlet value at the Nyquist frequency: D_N(pi) = (-1)**N (so the sequence rect_M modulated by (-1)**n has DTFT value (-1)**M at w = 0)
Dirichlet kernel energy: (1/(2*pi)) integral D_N(w)**2 dw = 2*N + 1 (Parseval for 2*N + 1 unit samples; verified for N = 6)
Dirichlet kernel sampling identity: sum_(k=0..2*N) D_N(w + 2*pi*k/(2*N + 1)) = 2*N + 1 for every w (the sampling theorem for trigonometric polynomials of degree N)
Dirichlet first sidelobe: for the first sidelobe of D_N relative to its peak 2*N + 1: -12.90 dB for N = 4, -13.23 dB for N = 16, -13.26 dB for N = 64, tending to the sinc value -13.26 dB (the sidelobe lies near w = 3*pi/(2*N + 1))
Fejer kernel zeros and sampling: F_N(2*pi*k/N) = 0 for k not divisible by N, F_N(0) = N, and sum_(k=0..N-1) F_N(w + 2*pi*k/N) = N for every w (verified); (1/(2*pi)) integral F_N dw = 1
Fejer as squared modulus: F_N(w) = (1/N)*\|sum_(n=0..N-1) e**(-i*w*n)\|**2 (a squared-modulus form, hence non-negative); the Fejer-Riesz factorisation of F_N has the root set on the unit circle (N - 1 double zeros at w = 2*pi*k/N)
Poisson kernel as a series: P_r(w) = 1 + 2*sum_(k>=1) r**k*cos(k*w) = Re((1 + r*e**(i*w))/(1 - r*e**(i*w))); it is the harmonic extension (Poisson integral) of a boundary function on the unit circle
Conjugate Poisson kernel: Q_r(w) = 2*sum_(k>=1) r**k*sin(k*w) = 2*r*sin(w)/(1 - 2*r*cos(w) + r**2), and P_r + i*Q_r = (1 + r*e**(i*w))/(1 - r*e**(i*w)) (analytic function of r*e**(i*w))
de la Vallee-Poussin kernel: V_N = 2*F_(2*N) - F_N has coefficient weights 1 for \|n\| <= N falling linearly to 0 at \|n\| = 2*N and L1 norm at most 3, giving a Jackson-type approximation with bounded Lebesgue constants

Trigonometric polynomials and finite-support spectra:

Zeros of trigonometric polynomials: a nonzero real trigonometric polynomial of degree N has at most 2*N zeros per period (counting multiplicity); its coefficients are determined by 2*N + 1 samples
Chebyshev form: a real even trigonometric polynomial A(w) = sum_(k=0..N) a_k*cos(k*w) equals sum_k a_k*T_k(cos(w)) = P(cos(w)) with P an algebraic polynomial of degree N; FIR amplitude design is polynomial design on [-1, 1] in x = cos(w)
Bernstein inequality: for a trigonometric polynomial P of degree N, max \|P'\| <= N*max \|P\| (equality for cos(N*w)); verified for a random degree-7 polynomial (19.6 against the bound 26.7); the L**p version (M. Riesz) holds for every p >= 1
Szego inequality: for a real trigonometric polynomial of degree N, P'(w)**2 + N**2*P(w)**2 <= N**2*max P**2 at every w (a refinement of Bernstein's inequality)
Trapezoid exactness: for a trigonometric polynomial P of degree less than M, (1/M)*sum_(k=0..M-1) P(theta + 2*pi*k/M) = a_0 (the mean) for every shift theta (verified for degree 5 and M = 9)
Fejer-Egervary-Szasz inequality: if A(w) = a_0 + sum_(k=1..N) a_k*cos(k*w) >= 0 with a_0 = 1 then \|a_1\| <= 2*cos(pi/(N + 2)), with equality for A = \|sum_k sin(pi*(k + 1)/(N + 2))*e**(i*k*w)\|**2/normalisation (the golden-ratio value 1.618 for N = 3 and 1.879 for N = 7 are verified)
Wiener algebra norm and sup norm: \|\|X\|\|_inf <= sum \|x[n]\| = \|\|x\|\|_1 with equality at the frequency where all x[n]*e**(-i*w*n) are aligned, and the Wiener algebra norm is submultiplicative: \|\|x * y\|\|_1 <= \|\|x\|\|_1*\|\|y\|\|_1
Rectangle convolution: the convolution of rectangular sequences of lengths N >= M is a trapezoid with ramps of M - 1 samples, a plateau of N - M + 1 samples and height M, whose DTFT is the product of the two Dirichlet-type kernels sin(N*w/2)/sin(w/2) and sin(M*w/2)/sin(w/2)

Relations to real-valued transforms and system structures:

DCT-II from the DTFT: c[k] = sum_(n=0..N-1) x[n]*cos(pi*k*(2*n + 1)/(2*N)) = Re(e**(-i*pi*k/(2*N))*X(pi*k/N)), the DTFT of the length-N sequence at w = pi*k/N with a half-sample phase factor (verified for N = 8)
Discrete Hartley transform from the DTFT: sum_n x[n]*(cos(2*pi*k*n/N) + sin(2*pi*k*n/N)) = Re X(2*pi*k/N) - Im X(2*pi*k/N) (verified), so the DHT is Re - Im of the DFT; the DTFT of a real sequence is recovered from the DHT by X = (H[k] + H[N - k])/2 - i*(H[k] - H[N - k])/2
Oscillators from sinusoidal DTFT pairs: the impulse response of H(z) = sin(w0)*z**(-1)/(1 - 2*cos(w0)*z**(-1) + z**(-2)) is sin(w0*n)*u[n]; the coupled-form oscillator (x, y) <- (cos(w0)*x - sin(w0)*y, sin(w0)*x + cos(w0)*y) preserves unit modulus exactly, error growth 1e-15 after 50 steps
Peak frequency of a two-pole resonator: for H(z) = 1/(1 - 2*r*cos(theta)*z**(-1) + r**2*z**(-2)) the magnitude peaks at cos(w_p) = (1 + r**2)*cos(theta)/(2*r) (w_p = 0.8867 for r = 0.8, theta = 1.0, verified), which tends to theta as r -> 1-
Pre-emphasis filter: H(z) = 1 - alpha*z**(-1) has \|H(pi)\| = 1 + alpha (5.89 dB at alpha = 0.97), \|H(0)\| = 1 - alpha, and its group delay is below one sample for \|alpha\| < 1 (a first-order highpass tilt)
Fractional differentiator and integrator: h[n] = (-1)**n*C(alpha, n) (the binomial series of (1 - z**(-1))**alpha) has H(w) = (2*sin(w/2))**alpha*e**(i*alpha*(pi - w)/2) for 0 < w < 2*pi; \|h[n]\| decays like n**(-alpha - 1) (verified for alpha = 0.5 at w = 1.3 to 1e-8 with 2e5 terms)
DTMF Goertzel bins: at F_s = 8 kHz and block length N = 205 the eight tone frequencies 697, 770, 852, 941, 1209, 1336, 1477, 1633 Hz fall at fractional bins 17.86, 19.73, 21.83, 24.11, 30.98, 34.23, 37.85, 41.85, so the nearest integer bins 18, 20, 22, 24, 31, 34, 38, 42 differ by up to 0.27 bin and the generalised (non-integer) Goertzel frequency 2*pi*f/F_s is usually used

Spectral measurement conventions and amplitude scaling:

Tone amplitude from the DFT: for x[n] = A*cos(2*pi*k_0*n/N + phi) with integer bin k_0 and window w, \|X[k_0]\| = A*sum(w)/2, so A = 2*\|X[k_0]\|/sum(w) (rectangular window: A = 2*\|X[k_0]\|/N); the negative-frequency image carries the other half
White-noise level per bin: for white noise of variance sigma**2, E\|X[k]\|**2 = sigma**2*sum(w**2) (rectangular: N*sigma**2); the one-sided PSD in units per hertz is 2*\|X[k]\|**2/(F_s*sum(w**2)) for k not 0 or N/2
Noise floor of an ideal B-bit converter in an N-point FFT: relative to a full-scale sine the quantisation floor per bin is -(6.02*B + 1.76 + 10*log10(N/2)) dB (B = 12, N = 8192: -110.1 dBFS), because the total noise power spreads over N/2 bins
FFT processing gain: for a tone in white noise the detected bin has SNR improved by 10*log10(N/ENBW) dB over the input SNR (10*log10(N) for the rectangular window, 10*log10(N/1.5) for Hann)
Coherent sampling rule: choose the tone frequency f = J*F_s/N with J and N coprime (J odd for N a power of two) so that every record contains an integer number of cycles and the quantisation error distributes uniformly across bins, without a window
Bias of the logarithmic periodogram average: for chi-square with 2*K degrees of freedom (K averaged periodograms) E[10*log10(S_hat/S)] = (10/ln 10)*(psi(K) - ln K) dB: -2.51 dB for K = 1 (the Euler constant), -1.17 dB for K = 2, -0.45 dB for K = 5, -0.22 dB for K = 10, -0.04 dB for K = 50 (Monte Carlo for K = 1: -2.51 dB)
Resolution bandwidth: RBW = ENBW*F_s/N hertz for a record of N samples (Hann: 1.5 F_s/N); two tones are separated visually when closer than about the 3 dB main-lobe width (1.44 F_s/N for Hann) and fully resolved when closer than the null-to-null half-width (2 F_s/N)
Dynamic range and window sidelobes: a tone 100 dB below the strongest component is visible only if the window sidelobe level at the bin distance is below -100 dB (Blackman-Nuttall -98 dB at its peak, with 6 dB per octave decay beyond; Nuttall continuous-derivative -93 dB with 18 dB per octave)

Oversampling and frames:

Oversampled sinc tight frame: for f in the Paley-Wiener space of functions bandlimited to (-pi, pi) and integer or real r >= 1, sum_n \|f(n/r)\|**2 = r*integral \|f(t)\|**2 dt (Parseval for the oversampled DTFT), so the samples at spacing 1/r form a tight frame with bound r (verified for f = sinc: 1, 2, 3 for r = 1, 2, 3)
Redundant sampling and noise: for white noise added to oversampled samples (rate r times Nyquist), averaging in the sampling series reduces reconstruction noise variance by the factor r (the frame bound), at the cost of r times the data rate


==================== BIQUADS, CROSSOVERS, WINDOW OVERLAP STATISTICS AND SAMPLING-ZONE TABLES ====================

Standard second-order sections (RBJ-style definitions, w0 centre or corner, Q quality factor, alpha = sin(w0)/(2*Q); every response value verified at w0 = 0.9, Q = 2.3):

Biquad denominator: a_0 = 1 + alpha, a_1 = -2*cos(w0), a_2 = 1 - alpha, shared by all of the sections below (poles at radius sqrt((1 - alpha)/(1 + alpha)) and angle arccos(cos(w0)/sqrt(1 - alpha**2)))
Lowpass biquad: b = ((1 - cos(w0))/2, 1 - cos(w0), (1 - cos(w0))/2); DC gain 1, gain Q at w0 (2.30 verified), zero at z = -1 (Nyquist gain 0), 12 dB per octave beyond the corner
Highpass biquad: b = ((1 + cos(w0))/2, -(1 + cos(w0)), (1 + cos(w0))/2); Nyquist gain 1, DC gain 0, gain Q at w0
Constant-0-dB-peak bandpass biquad: b = (alpha, 0, -alpha); gain exactly 1 at w0, zero at DC and at Nyquist; the constant-skirt version has b = (sin(w0)/2, 0, -sin(w0)/2) with peak gain Q
Notch biquad: b = (1, -2*cos(w0), 1); exact zero at w0 (2e-16 verified) and exactly unit gain at DC and at Nyquist (the numerator and denominator sums coincide at w = 0 and pi)
Allpass biquad: b = (1 - alpha, -2*cos(w0), 1 + alpha); magnitude 1 everywhere, phase -pi at w0 (verified), group delay peak about (1 + r)/(1 - r) with r the pole radius, i.e. about 4*Q/sin(w0) for large Q
Bandwidth relation of the bandpass biquad: the cookbook relation 1/Q = 2*sinh((ln 2/2)*BW*w0/sin(w0)) (BW in octaves) is approximate in the digital domain; for Q = 2.3, w0 = 0.9 it predicts 0.5417 octaves between the 3 dB points while the exact digital value is 0.5403 octaves
First-order lowpass and highpass by the bilinear transform: H_L(z) = ((1 - a)/2)*(1 + z**(-1))/(1 - a*z**(-1)) and H_H(z) = ((1 + a)/2)*(1 - z**(-1))/(1 - a*z**(-1)) with a = (1 - tan(w_c/2))/(1 + tan(w_c/2)); both have half power at w_c (verified) and H_L(z) + H_H(z) = 1 exactly (the numerators sum to 1 - a*z**(-1))
Linkwitz-Riley fourth-order crossover: LP and HP each equal the square of a second-order Butterworth section with corner w_c; at w_c each is -6 dB (squared half power 0.5 verified) and their sum is an allpass response of unit modulus at every frequency (verified), so the summed output is flat in magnitude
Complementary allpass-sum property: if H_1 = (A_0 + A_1)/2 and H_2 = (A_0 - A_1)/2 with allpass A_0, A_1, then H_1 + H_2 = A_0 (allpass) and \|H_1\|**2 + \|H_2\|**2 = (\|A_0\|**2 + \|A_1\|**2)/2 = 1

Overlap statistics of Welch windows (overlap-segment correlation rho_m = sum_n w[n]*w[n + m*D]/sum_n w[n]**2 for hop D = L(1 - overlap); Welch variance factor f = 1 + 2*sum_m rho_m**2 times S**2/K; values measured for L = 1024 periodic windows):

| window (periodic, L = 1024) | overlap correlations and variance factors |
|---|---|
| **Rectangular and triangular** | |
| rectangular | rho_50 = 0.5000, f_50 = 1.500; at 75 percent rho = 0.75, 0.50, 0.25, f_75 = 2.750; per-sample variance relative to non-overlapping averaging 0.750 (50 percent) and 0.6875 (75 percent) |
| Bartlett (triangular) | rho_50 = 0.2500, f_50 = 1.125; at 75 percent rho = 0.7187, 0.25, 0.0312, f_75 = 2.160; relative variance 0.5625 and 0.540 |
| **Cosine-sum windows** | |
| Hann | rho_50 = 0.1667, f_50 = 1.0556; at 75 percent rho = 0.6592, 0.1667, 0.0075, f_75 = 1.925; relative variance 0.528 and 0.481 |
| Hamming | rho_50 = 0.2338, f_50 = 1.1093; at 75 percent rho = 0.7069, 0.2338, 0.0269, f_75 = 2.110; relative variance 0.555 and 0.528 |
| Blackman | rho_50 = 0.0896, f_50 = 1.0161; at 75 percent rho = 0.5667, 0.0896, 0.0019, f_75 = 1.658; relative variance 0.508 and 0.415 |
| Blackman-Harris 4-term | rho_50 = 0.0376, f_50 = 1.0028; at 75 percent rho = 0.4600, 0.0376, 0.0002, f_75 = 1.426; relative variance 0.501 and 0.357 |

Interpretation of overlap gain: relative variance is f/(K/K_0) with K_0 = N/L non-overlapping segments and K about K_0/(1 - overlap); a window with strongly tapered ends (Blackman-Harris) gains much more from 75 percent overlap (0.357) than the rectangular window (0.6875) because the shared samples carry less correlated information
Welch effective sample use: the effective number of independent averages is K_eff = K/f, so Hann at 75 percent overlap for N = 8192 and L = 512 (K = 61 segments) has K_eff = 61/1.925 = 31.7 and equivalent chi-square degrees of freedom 2*K_eff = 63

Capon and Bartlett spectral estimators for a tone in white noise:

Bartlett (conventional) beamformer spectrum: P_B(w) = a(w)^H*R*a(w)/M**2 with a(w) = (1, e**(i*w), ..., e**(i*(M - 1)*w))^T; for R = p*a(w0)*a(w0)^H + sigma**2*I it peaks at w0 with value p + sigma**2/M and has the Fejer-kernel main lobe of width 4*pi/M
Capon (minimum variance) spectrum: P_C(w) = 1/(a(w)^H*R**(-1)*a(w)); for R = p*a(w0)*a(w0)^H + sigma**2*I its value at w0 is p + sigma**2/M exactly (the same as the Bartlett peak; verified for M = 6, p = 2, sigma**2 = 0.7: 2.1167) and its peak is narrower than the Bartlett main lobe
Capon bias and resolution: the Capon spectrum estimates local power with unit gain at each probe frequency under the constraint a^H*h = 1 while minimising output power, so it adapts the response to nulls at strong other tones; it requires a well-conditioned covariance estimate (diagonal loading epsilon*I with epsilon of order the noise power, or forward-backward averaging)

Sampling zones and conversion tables:

Nyquist zones: the m-th Nyquist zone is the frequency interval ((m - 1)*F_s/2, m*F_s/2) for m = 1, 2, 3, ...; frequencies in odd zones appear at F mod F_s folded upward (normal spectral orientation), those in even zones appear reversed (spectral inversion); e.g. at F_s = 100 MHz a 130 MHz tone is in zone 3 (odd, normal) and appears at 30 MHz while a 170 MHz tone is in zone 4 (even, inverted) and appears at 30 MHz
Apparent frequency table for F_s = 10 kHz: true frequencies 1, 6, 9, 11, 14, 16, 19, 21 kHz appear at 1, 4, 1, 1, 4, 4, 1, 1 kHz respectively (F_a = \|F - 10*round(F/10)\|); for example 6, 14 and 16 kHz all alias to 4 kHz
Cesaro mean at a jump: the Fejer-weighted partial sums of the ideal lowpass impulse response converge to (X(w_c+) + X(w_c-))/2 = 1/2 at the band edge (measured 0.49995 for N = 2000), so the edge value of a Cesaro-smoothed ideal filter is exactly half its passband gain
Sample-and-hold aperture effect: a hold of width tau (fraction tau/T of the sampling interval) has H(i*Omega) = tau*sinc(Omega*tau/(2*pi))*e**(-i*Omega*tau/2); the zero-order hold (tau = T) droops 3.92 dB at the Nyquist frequency while a track-and-hold with tau = T/4 droops only 0.22 dB there


==================== FIR TRUNCATION MEASUREMENTS, PERIODOGRAM DETECTION AND I/Q IMBALANCE ====================

Measured behaviour of truncated and windowed ideal filters:

Gibbs overshoot of the truncated ideal lowpass (w_c = pi/2, impulse response truncated to \|n\| <= M): the measured peak passband overshoot is 0.0942 (M = 5), 0.0912 (M = 10), 0.0897 (M = 25), 0.08956 (M = 50), 0.08951 (M = 100), converging to the Gibbs constant 0.08949 from above, while the minimum stopband attenuation stays at 20.8 to 21.0 dB for every length
Kaiser window design check (lowpass, transition 0.1*pi around 0.45*pi, even order M from the design formula): A = 40 dB gives beta = 3.395, M = 46 and a measured stopband attenuation of 41.4 dB; A = 60 dB gives beta = 5.653, M = 74 and 59.3 dB; A = 80 dB gives beta = 7.857, M = 102 and 79.9 dB; the formulas meet the targets within 1 dB (passband ripples 0.0086, 0.00099, 0.00011)
Truncation does not help the stopband: halving the passband ripple of a truncated ideal filter requires a window, not a longer rectangular truncation, because the overshoot is length independent; the Kaiser window reduces it exponentially with beta at the cost of a transition width that grows roughly like sqrt(beta**2 + pi**2)/N

Periodogram detection and smoothing:

Periodogram of a tone in noise: for x[n] = A*cos(w0*n + phi) + v[n] with w0 a Fourier frequency and white noise variance sigma**2, E P(w0) = N*A**2/4 + sigma**2 (verified: 17.17 against 17.0 for N = 64, A = 1, sigma = 1) and the bin signal-to-noise ratio is N*A**2/(4*sigma**2) = N*SNR_in/2 with SNR_in = A**2/(2*sigma**2)
Noise-only periodogram law: for white Gaussian noise each periodogram ordinate at a Fourier frequency (not 0 or N/2) is exponential with mean sigma**2, so P(P > T) = exp(-T/sigma**2) (measured 0.0464 against 0.0498 at T = 3*sigma**2, 20000 trials); the sum of all ordinates equals the signal energy, sum_k P[k] = sum_n \|x[n]\|**2 (verified)
Constant false alarm threshold: with N/2 independent noise ordinates the probability that at least one exceeds T is P_FA = 1 - (1 - exp(-T/sigma**2))**(N/2), hence the threshold T = -sigma**2*ln(1 - (1 - P_FA)**(2/N)), approximately sigma**2*ln(N/(2*P_FA)) for small P_FA; a tone is declared when its ordinate exceeds T (Fisher's test normalises sigma**2 away)
Daniell estimator: average of the periodogram over 2*m + 1 adjacent Fourier bins, S_D[k] = (1/(2*m + 1))*sum_(j=-m..m) P[k + j]; variance S**2/(2*m + 1) (measured 0.194 against 0.200 for m = 2 and white noise), resolution (2*m + 1)/N cycles per sample, equivalent chi-square degrees of freedom 2*(2*m + 1)
Frequency smoothing versus lag windows: the Daniell (rectangular spectral window) estimator is the Blackman-Tukey correlogram with a sinc lag window; it has a 3 dB bandwidth about (2*m + 1)/N and the sidelobes of a Dirichlet kernel; a smoother spectral window (triangle, Hann) reduces sidelobe bias at the same variance reduction
Degrees of freedom of a signal (Landau-Pollak): a signal essentially confined to N samples and to a frequency band of half-width W cycles per sample has about 2*N*W + 1 degrees of freedom; the first 2*N*W DPSS eigenvalues are close to 1 and the transition region of the eigenvalue spectrum widens only logarithmically with N*W

Quadrature (I/Q) imbalance:

Image rejection ratio of an imbalanced quadrature signal: for x_c[n] = cos(w*n) + i*g*sin(w*n + phi) with gain g = 1 + eps and phase error phi, the tone splits into a wanted e**(i*w*n) component (1 + g*e**(i*phi))/2 and an image e**(-i*w*n) component (1 - g*e**(i*phi))/2, with IRR = \|1 + g*e**(i*phi)\|**2/\|1 - g*e**(i*phi)\|**2 approximately 4/(eps**2 + phi**2) for small errors
IRR examples: a gain error of 1 percent with a phase error of 1 degree gives IRR 39.96 dB (small-error formula 39.95 dB); 0.1 percent and 0.1 degree give 59.95 dB; each factor 10 in error improves the IRR by 20 dB
Compensation of I/Q imbalance: a blind estimate of the image coefficient uses the circularity statistic E[x_c**2]/E[\|x_c\|**2] (zero for a proper, balanced signal with no frequency-dependent errors); the one-tap correction x_corr = x_c - c*conj(x_c) with c = E[x_c**2]/E[\|x_c\|**2] removes the image to first order


==================== FALLBACK AND APPROXIMATION METHODS: DTFT AND SAMPLING ====================

Diagnosis: which method when the sequence or response matches no catalog pair:

Selection by data type: finite regular record, all bins wanted -> FFT with zero padding; narrow band of M frequencies -> zoom DTFT by chirp-z or heterodyne decimation; a handful of bins -> Goertzel; bins updated every sample -> sliding DFT; irregular frequencies or irregular times -> NUFFT; infinite tails -> closed form, Poisson dual or tail bounds; unknown sparse tones -> subspace or sparse methods
Cost crossover rule for single bins: K bins by Goertzel cost about K*N real multiplications (one per sample per bin for real input) while a full real FFT costs about (N/2)*log2(N) times a small constant of complex butterflies; Goertzel wins roughly when K < c*log2(N) with c of order 1 to 5 depending on the implementation (measure; the crossover is hardware dependent)
Resolution-first versus variance-first decision: if the question is to separate two tones closer than 1/N cycles per sample, nonparametric estimators cannot resolve them (Rayleigh) and model-based methods are required (Prony, matrix pencil, MUSIC, ESPRIT, atomic norm), valid only when the sinusoidal model and the order K are right; if the question is the shape of a smooth broadband spectrum, Welch or multitaper with variance S**2/K is the stable choice
Window choice diagnostic: for amplitude accuracy of isolated tones choose a flat-top window (scalloping loss 0.01 dB, ENBW 3.77 bins); for a dynamic range above 90 dB use Blackman-Nuttall or Dolph-Chebyshev with ripple at or below the required level; for minimal noise bandwidth with moderate sidelobes use Hann (ENBW 1.5); for a prescribed time-bandwidth product use DPSS or Kaiser with beta = pi*N*W
Aliasing diagnostic: compute the spectrum of the record at two sampling rates (or decimate by a factor coprime to the original grid); tones that move when the rate changes are aliases; a tone at w that appears at w' = M*w mod 2*pi after decimation by M identifies the fold number
Diagnostic of non-stationarity: compare the Welch spectra of the first and second halves of the record; differences beyond the chi-square confidence interval with nu = 36*K/19 degrees of freedom (Hann, 50 percent overlap) indicate drifts, and the record needs a time-frequency method (see the time-frequency catalog)
Slowly decaying sequences: if \|x[n]\| decays like 1/n**s with s <= 1 the DTFT is only conditionally or distributionally defined; use Abel or Cesaro regularisation (Fejer weights, error O(1/N) away from jumps) or a window, never the raw truncated sum near the singular frequency

Zoom DTFT and chirp-z evaluation on a frequency arc:

Chirp-z transform on a spiral: X_k = sum_(n=0..N-1) x[n]*z_k**(-n) with z_k = A*W**(-k), k = 0..M - 1; for a unit-circle arc A = e**(i*2*pi*f_1), W = e**(-i*2*pi*(f_2 - f_1)/(M - 1)) gives the DTFT at M equispaced frequencies from f_1 to f_2 (cycles per sample); this is the exact zoom DTFT (see Bluestein (chirp-z) algorithm (FFT) for the length and padding rules)
Bluestein identity for the zoom: with n*k = (n**2 + k**2 - (k - n)**2)/2, X_k = W**(k**2/2) * sum_n [x[n]*A**(-n)*W**(n**2/2)] * W**(-(k - n)**2/2), a convolution of length N with a chirp, evaluated by two FFTs of length at least N + M - 1 (verified against the direct sum to 5e-15 for N = 20, M = 13)
Chirp-z cost: O((N + M)*log2(N + M)) with a constant of about three FFTs of length L >= N + M - 1, versus O(N*M) for the direct sum; it wins over the direct sum once M exceeds a small multiple of log2(N + M) (measure on the target machine) and over zero padding to the same spacing (FFT length N*(1/df)) when the band is narrow
Chirp phase accuracy: form the chirp angle pi*c*m**2/(M - 1) (c = f_2 - f_1) from the exactly computed integer m**2 and round once; an angle built by repeated multiplication of the chirp factor loses about log10(m**2) digits, and when c/(M - 1) = 1/N (the DFT case) reduce m**2 modulo 2*N exactly before scaling
Zoom FFT by heterodyne and decimation: shift the band centre f_c to DC by e**(-i*2*pi*f_c*n), lowpass (cutoff half the band width B, transition B/2), decimate by D = floor(1/B) and take an N/D-point FFT; cost N*(filter taps)/D + (N/D)*log(N/D); preferable to chirp-z when many successive zooms on a streaming signal are needed and a CIC-plus-FIR chain can be used
Resolution of the zoom: zooming does not change the intrinsic resolution 1/N of the record (Rayleigh), it only samples X(w) more densely in the chosen arc; to resolve more, more data or a parametric model is needed
Spiral contours for pole detection: evaluating X(z) at z = A*W**(-k) with \|A\| != 1 or \|W\| != 1 samples the Z-transform on a spiral inside or outside the unit circle, sharpening resonances of a damped sequence (peak height 1/(1 - r) for r < 1); the spiral radius should stay inside the region of convergence
DTFT on a sub-band by pruning: pruned FFT or transform decomposition computes only the needed bins at a cost O(N*log(M_bins)) when the wanted bins are contiguous, versus chirp-z O((N + M)*log); for M below about N/8 the transform-decomposition estimate wins (see Pruned FFT and transform decomposition (FFT))

Single-bin and sliding transforms:

Goertzel recursion: s[n] = x[n] + 2*cos(w)*s[n - 1] - s[n - 2] for n = 0..N - 1 with zero initial conditions; then X(w) = sum_n x[n]*e**(-i*w*n) = e**(-i*w*(N - 1))*(s[N - 1] - e**(-i*w)*s[N - 2]) exactly (verified to 1e-13 for integer and non-integer bin numbers), valid for any real w (generalised Goertzel)
Goertzel power without complex arithmetic: \|X(w)\|**2 = s[N - 1]**2 + s[N - 2]**2 - 2*cos(w)*s[N - 1]*s[N - 2] (verified), N real multiplications and 2*N additions per bin for real input, followed by 2 multiplications per bin at the end
Goertzel numerical behaviour: the resonator pole sits on the unit circle, so rounding errors in s accumulate like a random walk (relative error O(sqrt(N)*eps) in floating point, worse in fixed point); for small w the term 2*cos(w) - 2 loses significance and the Reinsch-type form with differences of the recursion variables should be used
Clenshaw summation for trigonometric sums: sum_(n=0..N-1) c_n*cos(n*w) is evaluated by the backward recurrence b_k = c_k + 2*cos(w)*b_(k+1) - b_(k+2), result c_0 + b_1*cos(w) - b_2; Reinsch's modification stores the differences d_k = b_k - b_(k+1) and uses 2*cos(w) - 2 = -4*sin(w/2)**2 to remain accurate for w near 0
Sliding DFT (SDFT): X_k[n] = (X_k[n - 1] - x[n - N] + x[n])*e**(i*2*pi*k/N) updates the N-point DFT of the window ending at n in O(1) per bin per sample (verified exactly against the window DFT over 44 steps); a full N-bin update costs O(N) per sample compared with O(N*log N) for recomputation
Stability of the SDFT: the recursion has a pole on the unit circle, so rounding error in X_k accumulates without bound (random walk, linear drift for biased rounding); remedies are periodic re-initialisation every few N samples, or the damped modulated SDFT with pole radius r < 1
Damped (modulated) SDFT: X_k[n] = r*e**(i*2*pi*k/N)*X_k[n - 1] + x[n] - r**N*x[n - N] computes sum_(m=0..N-1) r**m*e**(i*2*pi*k*m/N)*x[n - m], exact with an exponentially tapered window; r = 1 - 1e-3 keeps the pole inside the circle with negligible taper change for N of order 1000 (verified for r = 0.999, N = 16)
Frequency-domain window by neighbouring bins: the Hann-weighted DFT equals 0.5*X[k] - 0.25*X[k - 1] - 0.25*X[k + 1] with window phase aligned to the frame start (verified); the same trick applies to every cosine-sum window (Hamming 0.54, -0.23, -0.23; Blackman 0.42, -0.25, -0.25, 0.04, 0.04), turning a rectangular SDFT into a windowed sliding spectrum at a cost of a few additions per bin
Hop-based phase vocoder estimate: from two DFT frames offset by hop H the bin phase advance gives w = (phi_2 - phi_1 + 2*pi*m)/H with the integer m fixed by the coarse bin frequency; unambiguous only while the true frequency lies within pi/H of the bin centre, and the estimate has the tone-frequency variance bound of the phase noise divided by H**2
Sliding computation of narrowband power: a moving-average of \|Goertzel output\|**2 over successive blocks gives band power at one frequency with O(1) per sample, the tone detector used in DTMF decoding (block length N chosen so that the tones fall within 0.5 percent of a bin)

NUFFT-based DTFT on irregular grids:

Type-2 task (regular samples, irregular frequencies): evaluate X(w_j) = sum_(n=-N/2..N/2-1) x[n]*e**(-i*w_j*n) for M arbitrary frequencies w_j; naive cost O(N*M); fast cost O(N*log N + M*w_k) with kernel width w_k grid points (see NUFFT types 1 to 3 (FFT) for the algorithm family)
Exponential-of-semicircle (ES) kernel: phi(z) = exp(beta*(sqrt(1 - z**2) - 1)) for \|z\| < 1 (zero outside), beta = 2.30*w_k for oversampling sigma = 2, width w_k = ceil(log10(1/eps)) + 1 grid points gives relative accuracy about eps (Barnett-Magland); measured on N = 64, 25 random frequencies: w_k = 5: 8e-5; 7: 5.5e-7; 9: 1.1e-8; 11: 1.1e-10; 13: 1.7e-12
Type-2 algorithm in four steps: pre-correct x[n] by h/psi_hat(n) (psi_hat(n) = integral of the kernel times e**(i*u*n), computed by quadrature), zero-pad to the oversampled grid of M_g = sigma*N points, take an M_g-point FFT, then interpolate each w_j from the w_k nearest grid values weighted by the kernel; the cost of the interpolation is M*w_k complex multiplications
Choice of oversampling and kernel: sigma = 2 with w_k = log10(1/eps) + 1 minimises total cost for double-precision targets; sigma = 1.25 with w_k + 1 or 2 more points halves the FFT memory at a small increase in spreading work; Gaussian kernels need about twice the width for the same eps
Type-1 task (irregular times, regular frequencies): sum_j c_j*e**(-i*k*t_j) for k = -N/2..N/2-1 is the adjoint operation, computed by spreading each c_j onto the oversampled grid with the same kernel followed by an FFT and deconvolution; DTFT of irregularly sampled data on a regular frequency grid is exactly this
Lomb-Scargle by NUFFT: the unevenly sampled periodogram needs sums of cos and sin of w*t_j at an equispaced frequency grid, which are two real type-1 NUFFTs; the extirpolation algorithm of Press-Rybicki uses Lagrange extirpolation onto a regular grid with the same O(N log N) cost
Conditioning of non-uniform inversion: recovering x[n] from irregular frequency samples X(w_j) is an inverse NUFFT; the Vandermonde-like matrix has condition number growing exponentially when the frequencies cluster (separation below about 1/N), so use iterative solvers (CG on the Toeplitz normal equations by FFT, density-compensation weights from the Voronoi cell lengths) with Tikhonov regularisation
Toeplitz embedding for normal equations: the product A^H*A for equispaced-in-time, irregular-frequency data is a Toeplitz matrix, applied in O(N log N) by embedding in a circulant of length 2*N and FFT, so CG solves the least-squares spectral problem without forming A

Filter design: Remez, least squares and iteratively reweighted methods:

Chebyshev alternation theorem: the weighted minimax approximation of a desired amplitude by a cosine polynomial A(w) = sum_(k=0..L) a_k*cos(k*w) on a compact set of bands is unique and characterised by at least L + 2 alternation points of the weighted error; the lowpass optimum may have L + 3 extrema (extraripple)
Remez exchange algorithm: given L + 2 reference frequencies solve the levelled-error system for delta (closed form delta = sum b_k*D_k/sum (-1)**k*b_k/W_k with barycentric weights b_k = 1/prod_(j != k)(x_k - x_j), x = cos(w)), interpolate by the barycentric formula, locate the extrema of the weighted error on a dense grid, replace the reference set; converges quadratically in the reference set (6 to 13 iterations in the checks below)
Parks-McClellan implementation facts: dense grid of 16 to 32 points per coefficient, band edges always included as candidate extrema, barycentric Lagrange evaluation in x = cos(w) for stability, convergence test max error over the grid equals the levelled delta to 1e-9; stalls and false convergence appear when the grid is too coarse (ripples between grid points), when the reference set loses an extremum, or for very long filters with bands narrower than 1/N (use higher precision or a better-conditioned basis)
Measured minimal lengths (type I, odd N, passband ripple delta_p, stopband ripple delta_s, my Remez implementation checked against Lawson reweighting to 0.2 percent): w_p = 0.4*pi, w_s = 0.6*pi, delta_p = 0.01, delta_s = 0.001 needs N = 29; w_p = 0.2*pi, w_s = 0.3*pi, 0.01, 0.001 needs N = 57; w_p = 0.1*pi, w_s = 0.15*pi, 0.05, 0.01 needs N = 63; w_p = 0.3*pi, w_s = 0.5*pi, 0.0316, 0.0316 needs N = 15
Kaiser equiripple order estimate: N = (-10*log10(delta_p*delta_s) - 13)/(14.6*Df) + 1 with Df = (w_s - w_p)/(2*pi) gives 26.3, 51.7, 55.8 and 12.6 for the four specifications above, which is 2 to 7 taps below the measured minimal odd lengths, so the estimate is a starting point for the search, not a guarantee
Herrmann-Rabiner-Chan estimate: N = D_inf(delta_p, delta_s)/Df - f(delta_p, delta_s)*Df + 1 with D_inf = (a_1*l_p**2 + a_2*l_p + a_3)*l_s + (a_4*l_p**2 + a_5*l_p + a_6), l_p = log10(delta_p), l_s = log10(delta_s), f = 11.01217 + 0.51244*(l_p - l_s) and (a_1..a_6) = (0.005309, 0.07114, -0.4761, -0.00266, -0.5941, -0.4278); gives 25.3, 51.2, 59.1 and 13.0 for the four specifications, again underestimating by 1 to 6 taps against the measured values
Remez search for the minimal length: starting from the estimate, increase N until the converged delta meets the specification; in the measured runs the achieved ripple fell by about 5 to 20 percent per two added taps with occasional plateaus (for example 0.01154 at N = 51 and 0.01141 at N = 53), so scan every candidate length, odd and even, rather than extrapolating
Lawson algorithm for the Chebyshev (L-infinity) norm: weights lambda_i <- lambda_i*e_i/sum_j lambda_j*e_j (e_i the current absolute weighted error) with a weighted least-squares solve each step converges linearly to the minimax solution (checked: best error 0.02462 against the Remez value 0.02465 for N = 21, w_p = 0.4*pi, w_s = 0.6*pi on a coarser grid); simple but slow compared to Remez, useful when constraints break the alternation structure
IRLS for L_p design (Burrus-Barreto-Selesnick): weights w_i = \|e_i\|**(p - 2) in a weighted least-squares problem, with the exponent homotoped p_(k+1) = min(p_final, K*p_k) (K between 1 and 2) from p = 2 to avoid divergence; p large approximates Chebyshev, 2 < p < inf gives designs between least squares and equiripple, with Newton-type acceleration (Karlovitz) for p > 2
Constrained least squares (Selesnick-Lang-Burrus): minimise the weighted L2 error subject to bounds on the passband and stopband error and no transition-band constraint; solved by a Kuhn-Tucker exchange in the frequency domain, giving a design with ripple bound met exactly in the bands where the bound is active, and the best L2 in between; the remaining free transition bands are unweighted
Least-squares design closed form: minimise integral W(w)*(A(w) - D(w))**2 dw over the passband and stopband; the normal equations are Q*a = b with Q a Toeplitz-plus-Hankel matrix (entries sin and sinc integrals of the band edges) of order L + 1 solved in O(L**2) by Levinson-type recursions or O(L**3) by Cholesky; no transition-band optimisation is needed because the transition band is simply unweighted
Frequency sampling design with optimised transition samples: choose A at N equispaced frequencies and leave a few transition-band samples free; minimising the maximum stopband error over those samples is a linear programme (Rabiner-Gold-McGonegal), and each added optimised transition sample improves the stopband attenuation by a large fixed amount (published tables) at the cost of a wider transition
Minimum-phase FIR from a linear-phase design (Herrmann-Schussler): a nonnegative linear-phase amplitude A(w) of length 2*N - 1 equals \|H(e**(i*w))\|**2 for a minimum-phase H of length N (spectral factorisation, e.g. by root selection or the folded cepstrum), so the minimum-phase filter realises the same squared-magnitude specification with about half the taps and the smallest delay, but without linear phase
Half-band equiripple design: with equal weights and band edges symmetric about pi/2 (w_p + w_s = pi) the Remez optimum satisfies A(pi - w) = 1 - A(w) automatically, so delta_p = delta_s and every second coefficient vanishes except the centre; the number of distinct nonzero multiplications is about N/4 with symmetry
Interpolated FIR design by search: for a narrow transition Df the total cost of G(z**K)*I(z) is a function of the stretch factor K with a single minimum, found by designing the model filter and the image suppressor for each integer K (the optimum grows like 1/sqrt(Df)) and counting multiplications
High-order narrow-transition IIR designs: elliptic and Chebyshev poles approach the unit circle and direct-form coefficients lose all precision; use cascaded second-order sections (or lattice, wave-digital forms) with coefficients computed in extended precision from the poles and zeros, and verify against the closed-form magnitude on a dense grid including the transition band

Farrow structures, fractional delay and arbitrary-rate conversion:

Farrow structure: y(n + mu) = sum_(m=0..M) mu**m*v_m[n] with v_m = (c_m * x) fixed FIR sub-filters, evaluated by Horner's rule, so the fractional delay mu in [0, 1) is a runtime parameter at the cost of M + 1 fixed filters plus M multiplications per output; no table, no phase quantisation
Cubic Lagrange Farrow coefficients: for taps x[n - 1], x[n], x[n + 1], x[n + 2] the sub-filter coefficient matrix (rows m = 0..3) is [0, 1, 0, 0], [-1/3, -1/2, 1, -1/6], [1/2, -1, 1/2, 0], [-1/6, 1/2, -1/2, 1/6]; Horner evaluation equals the Lagrange interpolant (verified to 1e-16)
Cubic Lagrange accuracy at half-sample delay: the taps (-1/16, 9/16, 9/16, -1/16) have gain 0.9915 (-0.074 dB) at w = 0.25*pi, 0.8839 (-1.07 dB) at 0.5*pi and 0.546 (-5.26 dB) at 0.75*pi, so the usable bandwidth is about 0.4*pi for 0.5 dB gain error (verified by the closed form 2*(9/16*cos(w/2) - 1/16*cos(3*w/2)))
Farrow design by least squares or minimax in both w and mu (Vesma-Saramaki): sub-filters c_m chosen so that the response sum mu**m*C_m(w) approximates e**(-i*w*mu) over a band and mu in [0, 1) in the minimax sense; compared with Lagrange of the same order the usable bandwidth increases substantially, at the price of extra design effort and the same run-time cost
Maximally flat versus minimax fractional delay: Lagrange has maximal flatness at DC (first N derivatives of the error vanish) but a narrow band; Thiran allpass keeps unit gain with maximally flat delay and is stable for D > N - 1 but needs recursive state with transients on mu changes; windowed-sinc FIR achieves wideband accuracy at the price of length
Arbitrary sample-rate conversion with a phase accumulator: output instants t_m = m*F_in/F_out are tracked as an integer index plus fractional mu; keep the accumulator exact as a rational p/q (integer arithmetic, or a 64-bit fixed-point fraction) because a floating-point accumulator drifts by about m*eps and slowly detunes the conversion ratio
Time-varying delay modulation: for mu(n) changing, the Farrow structure produces a Doppler-like frequency shift w*dmu/dn and the output is only as clean as the continuity of the coefficient set; at high modulation rates a polyphase table of P phases with cubic coefficient interpolation or a Farrow of order 3 or higher is used
Polyphase table versus Farrow decision: a table of P = 32 to 512 phases with linear coefficient interpolation needs memory P*N and 2*N multiplications per output; Farrow of order M needs (M + 1)*(N/(M + 1)) fixed memory plus M Horner multiplications; Farrow is preferred when memory or runtime-adjustable ratios matter, tables when N is large and the exact windowed-sinc response is needed
Asynchronous rate conversion error budget: for a baseband bandwidth w_b and a target image/alias rejection A dB, the sinc length N and the number of table phases P are chosen so that the window main-lobe covers 2*pi - 2*w_b transition and the interpolation error (about 1/P**2 amplitude) stays below A dB; both limits are verified by direct design and evaluated on a dense grid of mu

Frequency-domain interpolation and tone estimation:

Exact interpolation of the DTFT of a record: for support length N the barycentric form X(w) = ((1 - e**(-i*N*w))/N)*sum_k X[k]/(1 - e**(-i*(w - 2*pi*k/N))) is exact and costs O(N) per evaluation point, versus the Dirichlet form with the same cost and a factor-4 more operations; use it to refine peaks after the FFT without any padding
Zero padding versus peak interpolation: with zero-padding factor F the worst offset is 1/(2*F) bin and the rectangular-window scalloping error is 20*log10(sinc(1/(2*F))): 0.056 dB for F = 8 and 0.014 dB for F = 16, at F times the FFT work; the three-point Jacobsen interpolator on the unpadded spectrum reaches errors of 8e-5 and 2e-4 bins at offsets 0.1 and 0.3 (N = 64) and 8e-7 and 2e-5 bins after the Candan correction
Hann-window interpolation (Grandke): with alpha = \|X[k + 1]\|/\|X[k]\| for the larger neighbour, the fractional offset is delta = (2*alpha - 1)/(alpha + 1) exactly for a Hann-windowed tone (verified for N = 256, offsets 0.1, 0.3, 0.45 and -0.2 to 1e-9); the amplitude then follows from the Hann transform sinc-like formula
Jacobsen and Candan estimators: delta_J = Re((X[k - 1] - X[k + 1])/(2*X[k] - X[k - 1] - X[k + 1])) is biased by O(1/N**2); the Candan factor tan(pi/N)/(pi/N) removes the dominant bias; both use complex bins, so no windowing is applied (rectangular window), and they degrade rapidly when a second tone lies within 3 bins
Image interference of a real tone: the periodogram peak of a real sinusoid is biased by the leakage of its mirror image at -w0, a bias that grows as w0 approaches 0 or pi; remove it by estimating on the analytic signal or by fitting both exponentials jointly
Nonlinear least squares refinement: after coarse peak picking, Newton or Levenberg-Marquardt on sum \|x[n] - a*e**(i*w*n)\|**2 over (a, w) converges quadratically near the solution and attains the Cramer-Rao bound 6*sigma**2/(A**2*N*(N**2 - 1)) above the threshold SNR; started more than one bin away it can lock onto a sidelobe
Variable projection for K tones: eliminate the linear amplitudes (c = pinv(E)*x with E the N x K exponential matrix) and minimise over the frequencies alone; the reduced cost has far fewer local minima, with gradient from the derivative of the projector

Sparse and super-resolution spectral estimation:

Dictionary coherence of off-grid tones: for N samples and an r-times oversampled frequency grid (spacing 2*pi/(r*N)) the coherence of adjacent dictionary columns is about sin(pi/(2*r))/(pi/(2*r)): 0.637 for r = 2, 0.900 for r = 4, 0.974 for r = 8 (verified); coherent dictionaries break the recovery conditions of OMP (k < (1 + 1/mu)/2) and make LASSO support recovery unreliable
LASSO and BPDN for line spectra: minimise 1/2*\|\|x - F*s\|\|_2**2 + lambda*\|\|s\|\|_1 with F a partial or oversampled Fourier dictionary; the standard noise-adapted choice is lambda about sigma*sqrt(2*N*log M) (M grid points, unit-modulus columns of norm sqrt(N)); solved by FISTA (O(1/k**2) objective error) or ADMM, each iteration costing two FFTs; the grid bias is of the order of half the grid spacing
SPICE and IAA: SPICE (Stoica-Babu) minimises the convex covariance-fitting criterion \|\|R**(-1/2)*(y*y^H - R)\|\|_F**2 with R = sum p_k*a_k*a_k^H plus noise terms and has no user parameters (it coincides with a weighted LASSO-type estimate); IAA updates p_k = \|a_k^H*R**(-1)*y\|**2/(a_k^H*R**(-1)*a_k)**2 with R = sum_j p_j*a_j*a_j^H; both give high resolution from a single snapshot at a cost of roughly one N x N solve per iteration
Gridless atomic-norm (total-variation) minimisation: min \|\|s\|\|_A subject to the fitted samples; the problem is a semidefinite programme with a Toeplitz positive semi-definite matrix of size N + 1; exact recovery of K complex tones from N consecutive samples holds when the frequencies are separated by at least 2/f_c with f_c = (N - 1)/2 (Candes-Fernandez-Granda, roughly 4/N) and was improved to 1.26/f_c by Fernandez-Granda; random sub-sampled data with separation 4/N needs O(K*log K*log N) samples (Tang-Bhaskar-Shah-Recht)
Caratheodory-Fejer-Pisarenko decomposition: a positive semi-definite Toeplitz matrix of rank K < M has a unique representation sum_(k=1..K) p_k*a(w_k)*a(w_k)^H with distinct frequencies and positive powers; this is the algebraic basis of subspace methods and of covariance-based gridless estimators (all recovered tones lie on the unit circle)
Model-order estimation (Wax-Kailath): the MDL estimate of the number of sinusoids from the eigenvalues l_1 >= ... >= l_M of the sample covariance minimises -N*(M - k)*log(geometric mean/arithmetic mean of l_(k+1..M)) + (1/2)*k*(2*M - k)*log(N); AIC replaces the penalty by k*(2*M - k); both are used before MUSIC or ESPRIT and are consistent only for MDL
Spatial smoothing and forward-backward averaging: averaging L overlapping sub-covariances of size M_s = M - L + 1 restores rank K for fully coherent sources provided L >= K and M_s > K; forward-backward averaging R_fb = (R + J*conj(R)*J)/2 (J the exchange matrix) doubles the effective snapshots and decorrelates up to two coherent sources
Noise-robust Prony alternatives: Cadzow denoising alternates projections onto rank-K matrices (SVD truncation) and Hankel structure, improving the matrix-pencil estimates close to the Cramer-Rao bound at low SNR; Kumaresan-Tufts uses a long prediction order p > K with SVD truncation to rank K and extraneous-root filtering by modulus
Root selection in high-order AR or Prony fits: extraneous roots appear at order p > K; those with modulus well inside the unit circle (below about 0.9 for tones in moderate noise) are noise roots, so keep the K roots closest to the unit circle; for the AR spectrum use the pole-radius weighted spectrum or the roots only for frequency not for power
Super-resolution scaling: for K tones with spacing much smaller than 1/N the columns of the exponential matrix become nearly collinear, the Fisher information matrix becomes singular, and the frequency Cramer-Rao bounds diverge as an increasing power of 1/(N*spacing) (steeper for larger clusters), so the SNR needed for a given accuracy rises sharply below the Rayleigh limit and noise defeats any super-resolution method
Line-spectrum detection test: after fitting K tones, test the residual periodogram with Fisher's g statistic (white null) or the Thomson F-test (coloured background) at a false-alarm level alpha = 0.01; add a tone only if the test rejects, and refit all frequencies jointly

Certification and error control:

Truncation bound for the DTFT sum (monotone tail): for x[n] >= 0 nonincreasing and w not in 2*pi*Z, \|sum_(n>N) x[n]*e**(-i*w*n)\| <= x[N + 1]/\|sin(w/2)\| (Abel summation); verified for x[n] = 1/n, N = 200, w = 0.5 and 2.0 (tails 0.0030 and 0.0101 against bounds 0.0059 and 0.0201)
Truncation bound for exponentially bounded sequences: \|x[n]\| <= C*r**\|n\| gives \|X(w) - X_N(w)\| <= 2*C*r**(N + 1)/(1 - r) uniformly in w; for algebraic decay C/\|n\|**s (s > 1) the bound is 2*C*N**(1 - s)/(s - 1), too slow to rely on for s near 1
Poisson dual evaluation for slowly decaying sequences: when x[n] = f(n) with f smooth and F rapidly decaying, X(w) = sum_k F(w - 2*pi*k) converges exponentially (Gaussian sequences: terms k = 0 only for \|w\| <= pi up to 4e-7 at s = 1, w = 0.7); for e**(-b*\|n\|) it gives sinh(b)/(cosh(b) - cos(w)) in closed form
Two-method comparison: compute the DTFT at a test frequency by the direct truncated sum and by an independent route (FFT with padding then barycentric interpolation, or chirp-z) and require agreement to a tolerance of a few ulps times sqrt(N) before trusting a long-record result
Backward error of an FFT-based DTFT: the computed X_hat = F*(x + dx) with \|\|dx\|\|_2 <= c*eps*log2(N)*\|\|x\|\|_2 (standard FFT error bound with c of order 1 to 5 for precomputed accurate twiddles); the forward relative error in a bin is bounded by this over the bin's share of the energy, so tones 100 dB below the peak are not reliable in single precision
Compensated accumulation: Kahan or pairwise summation reduces the error of a length-N direct DTFT sum from O(N*eps) to O(eps*log N) (pairwise) or O(eps) (Kahan with exact twiddle), at about 2 to 4 times the operation count; the twiddles themselves must be generated by direct evaluation or high-accuracy recurrence, not by repeated multiplication by e**(-i*w), whose error grows like n*eps
Interval validation of a filter specification: bound the magnitude response of a rational H(e**(i*w)) on a grid cell by interval arithmetic on the polynomial numerator and denominator (Horner with outward rounding); a cell is certified when the interval of \|H\|**2 lies inside the tolerance, and subdivision at the passband and stopband edges gives rigorous verification of ripple specifications
Frequency-response safety margins: after quantising coefficients to B bits, the response deviation of a direct-form FIR is bounded by sum_n \|dh[n]\| <= N*2**(-B-1) in absolute terms; IIR sections near the unit circle (pole radius above 0.99) can be unstable under quantisation, so verify pole radii after rounding and prefer cascade second-order sections or lattice/wave-digital forms

