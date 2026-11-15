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
| exp(-n**2/(2*s**2)) (s > 0) | sqrt(2*pi)*s*sum_k exp(-s**2*(w - 2*pi*k)**2/2) (Poisson summation; the k = 0 term is within 2*exp(-2*pi**2*s**2) relative of the whole for s >= 1) |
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
| **Sinc sequences and ideal bandlimited sequences** | |
| sin(w_c*n)/(pi*n) with pi < w_c < 2*pi (oversampled sinc; value w_c/pi at n = 0) | 1 for \|w\| < 2*pi - w_c and 2 for 2*pi - w_c < \|w\| <= pi (the ideal lowpass band wraps around and overlaps: aliasing of the periodised rectangle) |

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
Rational DTFT exists as an ordinary function iff there are no poles on the unit circle (for stable l**1 sequences); poles at e**(i*theta) on the circle correspond to marginally stable sequences and delta lines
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

